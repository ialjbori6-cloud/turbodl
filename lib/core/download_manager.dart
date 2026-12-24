import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'download_engine.dart';
import 'download_task.dart';
import 'settings_service.dart';
import 'utils.dart';
import 'ytdlp_service.dart';

/// Orchestrates the download queue: direct multi-segment downloads and
/// yt-dlp video/audio downloads, with persistence and concurrency limits.
class DownloadManager extends ChangeNotifier {
  DownloadManager._(this.settings, this.ytdlp, this.tasks);

  final SettingsService settings;
  final YtDlpService ytdlp;
  final List<DownloadTask> tasks;

  final Map<String, DownloadEngine> _engines = {};
  final Map<String, Process> _procs = {};
  final Map<String, String> _ytErrors = {};
  Timer? _notifyTimer;
  Timer? _saveTimer;
  bool _pumping = false;
  bool _disposed = false;

  static Future<DownloadManager> create(
      SettingsService settings, YtDlpService ytdlp) async {
    final tasks = await _loadTasks();
    final m = DownloadManager._(settings, ytdlp, tasks);
    unawaited(ytdlp.refreshStatus());
    m._pump();
    return m;
  }

  // ---------------------------------------------------------------- queue

  DownloadTask addDirect({
    required String url,
    String fileName = '',
    String? saveDir,
  }) {
    // Paste paths can carry invisible RTL/zero-width marks that break URL
    // parsing — normalize once, here, so every caller benefits.
    url = sanitizeUrl(url);
    // Video sites can't be fetched as plain files — their URLs answer with an
    // HTML page. Convert into a yt-dlp video task (best quality) so the
    // download still works even if a UI path forgets the analyzer.
    if (looksLikeVideoUrl(url)) {
      return addVideo(url: url, formatSpec: 'b', saveDir: saveDir);
    }
    final t = DownloadTask(
      id: _newId(),
      url: url,
      saveDir: saveDir ?? settings.downloadDir,
      fileName: fileName,
      speedLimit: settings.speedLimitBytes,
    );
    tasks.insert(0, t);
    _notify();
    _scheduleSave();
    _pump();
    return t;
  }

  DownloadTask addVideo({
    required String url,
    required String formatSpec,
    String? title,
    String? videoId,
    String? saveDir,
  }) {
    final t = DownloadTask(
      id: _newId(),
      url: sanitizeUrl(url),
      saveDir: saveDir ?? settings.downloadDir,
      kind: TaskKind.video,
      formatId: formatSpec,
      videoTitle: title,
      videoId: videoId,
      speedLimit: 0,
    );
    tasks.insert(0, t);
    _notify();
    _scheduleSave();
    _pump();
    return t;
  }

  void pauseTask(DownloadTask t) {
    if (t.state != TaskState.running && t.state != TaskState.queued) return;
    t.state = TaskState.paused;
    t.speed = 0;
    if (t.kind == TaskKind.direct) {
      _engines[t.id]?.pause();
    } else {
      _procs[t.id]?.kill();
    }
    _notify();
    _scheduleSave();
    _pump();
  }

  void resumeTask(DownloadTask t) {
    if (t.state != TaskState.paused && t.state != TaskState.failed) return;
    t.state = TaskState.queued;
    t.error = null;
    _notify();
    _scheduleSave();
    _pump();
  }

  void retryTask(DownloadTask t) => resumeTask(t);

  void cancelTask(DownloadTask t) {
    if (t.state == TaskState.completed || t.state == TaskState.canceled) return;
    t.state = TaskState.canceled;
    t.speed = 0;
    if (t.kind == TaskKind.direct) {
      _engines[t.id]?.pause();
    } else {
      _procs[t.id]?.kill();
    }
    _notify();
    _scheduleSave();
    _pump();
  }

  void removeTask(DownloadTask t, {bool deleteFile = false}) {
    if (t.state == TaskState.running) cancelTask(t);
    tasks.remove(t);
    if (deleteFile) {
      try {
        final sep = Platform.pathSeparator;
        if (t.kind == TaskKind.direct) {
          final part = File('${t.saveDir}$sep${t.fileName}.part');
          if (part.existsSync()) part.deleteSync();
        }
        if (t.fileName.isNotEmpty) {
          final f = File('${t.saveDir}$sep${t.fileName}');
          if (f.existsSync()) f.deleteSync();
        }
      } catch (_) {}
    }
    _notify();
    _scheduleSave();
  }

  void pauseAll() {
    for (final t in List.of(tasks)) {
      if (t.state == TaskState.running || t.state == TaskState.queued) {
        if (t.state == TaskState.queued) {
          t.state = TaskState.paused;
        } else {
          pauseTask(t);
        }
      }
    }
    _notify();
    _scheduleSave();
  }

  void resumeAll() {
    for (final t in List.of(tasks)) {
      if (t.state == TaskState.paused || t.state == TaskState.failed) {
        t.state = TaskState.queued;
        t.error = null;
      }
    }
    _notify();
    _scheduleSave();
    _pump();
  }

  void clearFinished() {
    tasks.removeWhere((t) =>
        t.state == TaskState.completed ||
        t.state == TaskState.canceled ||
        t.state == TaskState.failed);
    _notify();
    _scheduleSave();
  }

  double get totalSpeed {
    var s = 0.0;
    for (final t in tasks) {
      if (t.state == TaskState.running) s += t.speed;
    }
    return s;
  }

  int get activeCount =>
      tasks.where((t) => t.state == TaskState.running).length;

  // --------------------------------------------------------------- engine

  void _pump() {
    if (_pumping) return;
    _pumping = true;
    try {
      var running = activeCount;
      for (final t in List.of(tasks)) {
        if (running >= settings.maxConcurrent) break;
        if (t.state == TaskState.queued) {
          _start(t);
          running++;
        }
      }
    } finally {
      _pumping = false;
    }
  }

  void _start(DownloadTask t) {
    t.state = TaskState.running;
    t.startedAt = DateTime.now().millisecondsSinceEpoch;
    t.error = null;
    t.speed = 0;
    _notify();
    _scheduleSave();
    _runTask(t);
  }

  Future<void> _runTask(DownloadTask t) async {
    try {
      if (t.kind == TaskKind.direct) {
        final engine = DownloadEngine(
          task: t,
          segmentCount: settings.segments,
          onProgress: _notifyThrottled,
        );
        _engines[t.id] = engine;
        await engine.start();
      } else {
        await _runVideo(t);
      }
      if (t.state == TaskState.running) {
        t.state = TaskState.completed;
        t.speed = 0;
        t.ytdlpPercent = t.kind == TaskKind.video ? 100 : t.ytdlpPercent;
      }
    } catch (e) {
      if (t.state == TaskState.running) {
        t.state = TaskState.failed;
        t.speed = 0;
        t.error = _mapError(t, e);
      }
    } finally {
      _engines.remove(t.id);
      _procs.remove(t.id);
      _ytErrors.remove(t.id);
      _notify();
      _scheduleSave();
      _pump();
    }
  }

  String _mapError(DownloadTask t, Object e) {
    var raw = e.toString().replaceFirst('Exception: ', '');
    if (raw.startsWith('HTTP:')) return raw; // e.g. HTTP:403
    if (raw.startsWith('YTDLP:')) {
      final msg = raw.substring(6).trim();
      return 'YTDLP:$msg';
    }
    switch (raw) {
      case 'NETWORK':
        return 'NETWORK';
      case 'DIR':
        return 'DIR';
      case 'INVALID_URL':
        return 'INVALID_URL';
      case 'HTML_PAGE':
        return 'HTML_PAGE';
      case 'UNSUPPORTED_PLATFORM':
        return 'UNSUPPORTED';
      case 'YTDLP':
        return 'YTDLP_INSTALL';
      default:
        if (t.kind == TaskKind.video) return 'YTDLP:$raw';
        return raw;
    }
  }

  Future<void> _runVideo(DownloadTask t) async {
    await ytdlp.ensureYtDlp();
    // Disk/antivirus/network hiccups make yt-dlp fail transiently (e.g.
    // OSError while opening the .part file). Retry before giving up.
    var attempt = 0;
    while (true) {
      attempt++;
      try {
        await _runVideoAttempt(t, attempt);
        return;
      } catch (e) {
        if (t.state != TaskState.running ||
            attempt >= 3 ||
            !isTransientVideoError(e)) {
          rethrow;
        }
        await Future.delayed(videoRetryDelay(attempt, e));
        if (t.state != TaskState.running) rethrow;
      }
    }
  }

  @visibleForTesting
  static bool isTransientVideoError(Object e) {
    final m = e.toString().toLowerCase();
    const keys = [
      'errno',
      'network',
      'timed out',
      'timeout',
      'temporary',
      'connection',
      'unreachable',
      'reset by peer',
      'broken pipe',
      'name resolution',
      'urlopen',
      'fragment',
      'http error 401',
      'http error 403', // YouTube signs URLs per session: often transient
      'http error 429',
      'http error 5',
      // YouTube's bot challenge comes and goes — a pause usually clears it.
      'sign in to confirm',
      'not a bot',
    ];
    return keys.any(m.contains);
  }

  /// Backoff before a retry: server-side refusals need a longer pause so we
  /// do not hammer the host, local hiccups recover quickly.
  @visibleForTesting
  static Duration videoRetryDelay(int attempt, Object e) {
    final m = e.toString().toLowerCase();
    final serverSide = m.contains('403') ||
        m.contains('401') ||
        m.contains('429') ||
        m.contains('http error 5') ||
        m.contains('sign in to confirm') ||
        m.contains('not a bot');
    return Duration(seconds: serverSide ? 5 * attempt : 2 * attempt);
  }

  Future<void> _runVideoAttempt(DownloadTask t, int attempt) async {
    if (attempt > 1) _ytErrors.remove(t.id);
    final proc = await ytdlp.startDownload(
      url: t.url,
      formatSpec: t.formatId ?? 'b',
      saveDir: t.saveDir,
    );
    _procs[t.id] = proc;

    Future<void> consume(Stream<List<int>> stream) async {
      try {
        await for (final line in ytOutputLines(stream)) {
          try {
            _onVideoLine(t, line);
          } catch (_) {
            // Never abort the read: cancelling the subscription closes the
            // pipe under yt-dlp's feet and it dies mid-download with
            // "[Errno 22] Invalid argument".
          }
        }
      } catch (_) {
        // Stream closed with the process; ignore.
      }
    }

    try {
      await Future.wait([
        consume(proc.stdout),
        consume(proc.stderr),
      ]);
    } catch (_) {
      // Safety net; consume() is designed not to throw.
    }
    final code = await proc.exitCode;

    if (t.state != TaskState.running) return; // paused / canceled via kill

    if (code == 0) {
      final found =
          ytdlp.findResultFile(t.saveDir, videoId: t.videoId);
      if (found != null) t.fileName = found;
      t.ytdlpPercent = 100;
      // Show the real final size: the last progress line may describe only
      // one stream of a merged video+audio download.
      if (t.fileName.isNotEmpty) {
        try {
          final f =
              File('${t.saveDir}${Platform.pathSeparator}${t.fileName}');
          if (f.existsSync()) {
            final len = f.lengthSync();
            if (len > 0) {
              t.totalBytes = len;
              t.videoDownloaded = len;
            }
          }
        } catch (_) {}
      }
    } else {
      final err = _ytErrors[t.id] ?? 'exit $code';
      throw Exception('YTDLP:$err');
    }
  }

  void _onVideoLine(DownloadTask t, String line) {
    if (line.trim().isEmpty) return;
    final err = applyVideoLine(t, line);
    if (err != null) _ytErrors[t.id] = err;
    _notifyThrottled();
  }

  /// Applies one yt-dlp output line to [t] and returns its ERROR text, if
  /// any. Exposed for tests.
  @visibleForTesting
  static String? applyVideoLine(DownloadTask t, String line) {
    if (line.trim().isEmpty) return null;
    double? v;
    final pct = RegExp(r'\[download\]\s+([\d.]+)%').firstMatch(line);
    if (pct != null) v = double.tryParse(pct.group(1)!);
    if (v != null) t.ytdlpPercent = v;

    // "[download]  50.7% of   19.48MiB at ..." — yt-dlp states the total
    // size right next to the percentage; without it video tasks showed 0 B.
    if (v != null) {
      final of =
          RegExp(r'\sof\s+~?\s*([\d.]+)\s*([KMG]i?B)\b').firstMatch(line);
      if (of != null) {
        final n = double.tryParse(of.group(1)!);
        final total = n == null ? -1 : _unitBytes(of.group(2)!, n);
        if (total > 0) {
          t.totalBytes = total;
          t.videoDownloaded = (total * v / 100).round();
        }
      }
    }

    final spd = RegExp(r'at\s+([\d.]+)\s*([KMG]i?B)/s').firstMatch(line);
    if (spd != null) {
      final n = double.tryParse(spd.group(1)!);
      if (n != null) t.speed = _unitBytes(spd.group(2)!, n).toDouble();
    }
    final dest = RegExp(r'Destination:\s+(.+)').firstMatch(line);
    if (dest != null) {
      final p = dest.group(1)!.trim();
      final name = p.split(Platform.pathSeparator).last;
      // Skip locale-mangled names (they contain U+FFFD): the real Unicode
      // name is picked up from disk by findResultFile on completion, and
      // the title shows meanwhile.
      if (!name.contains('\uFFFD')) t.fileName = name;
    }
    final err = RegExp(r'ERROR:\s*(.+)').firstMatch(line);
    if (err != null) return err.group(1)!.trim();
    return null;
  }

  static int _unitBytes(String unit, double n) {
    final u = unit.toUpperCase();
    final mult = u.startsWith('G')
        ? 1024 * 1024 * 1024
        : u.startsWith('M')
            ? 1024 * 1024
            : 1024;
    return (n * mult).round();
  }

  /// One line of yt-dlp's stdout/stderr.
  ///
  /// yt-dlp (Python) writes non-ASCII text in the Windows locale code page,
  /// so its stream is NOT valid UTF-8 — e.g. the `ü` of "Türkiye" arrives as
  /// the single byte 0xFC. A strict decoder throws on it, which cancels the
  /// pipe subscription and kills yt-dlp mid-download with
  /// "[Errno 22] Invalid argument". Decode leniently instead: invalid bytes
  /// become U+FFFD and the stream stays open until EOF.
  @visibleForTesting
  static Stream<String> ytOutputLines(Stream<List<int>> stream) => stream
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter());

  // ----------------------------------------------------------- persistence

  static Future<String> _tasksFilePath() async {
    final d = await getApplicationSupportDirectory();
    return '${d.path}${Platform.pathSeparator}tasks.json';
  }

  static Future<List<DownloadTask>> _loadTasks() async {
    try {
      final path = await _tasksFilePath();
      final f = File(path);
      if (!f.existsSync()) return [];
      final raw = jsonDecode(await f.readAsString()) as List;
      return raw
          .whereType<Map>()
          .map((e) => DownloadTask.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), _saveNow);
  }

  void _saveNow() {
    _tasksFilePath().then((p) {
      final data = jsonEncode(tasks.map((t) => t.toJson()).toList());
      File(p).writeAsStringSync(data);
    }).catchError((_) {});
  }

  // ------------------------------------------------------------- notify

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  void _notifyThrottled() {
    if (_disposed) return;
    if (_notifyTimer != null && _notifyTimer!.isActive) return;
    _notifyTimer = Timer(const Duration(milliseconds: 250), () {
      _notifyTimer = null;
      _notify();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _notifyTimer?.cancel();
    _saveTimer?.cancel();
    _saveNow();
    super.dispose();
  }

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${(1000 + (DateTime.now().microsecondsSinceEpoch % 9000))}';
}
