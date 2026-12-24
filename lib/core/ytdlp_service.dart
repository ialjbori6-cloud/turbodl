import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'settings_service.dart';

class FormatItem {
  FormatItem({
    required this.id,
    this.ext,
    this.width,
    this.height,
    this.vcodec,
    this.acodec,
    this.filesize,
    this.tbr,
    this.note,
    this.fps,
  });

  final String id;
  final String? ext;
  final int? width;
  final int? height;
  final String? vcodec;
  final int? filesize;
  final double? tbr;
  final String? note;
  final int? fps;

  // acodec is a String in yt-dlp JSON
  final String? acodec;

  factory FormatItem.fromJson(Map<String, dynamic> j) => FormatItem(
        id: j['format_id']?.toString() ?? '',
        ext: j['ext'] as String?,
        width: j['width'] as int?,
        height: j['height'] as int?,
        vcodec: j['vcodec'] as String?,
        acodec: j['acodec'] as String?,
        filesize: (j['filesize'] ?? j['filesize_approx']) as int?,
        tbr: (j['tbr'] as num?)?.toDouble(),
        note: j['format_note'] as String?,
        fps: (j['fps'] as num?)?.round(),
      );

  bool get hasVideo => vcodec != null && vcodec != 'none' && vcodec!.isNotEmpty;
  bool get hasAudio => acodec != null && acodec != 'none' && acodec!.isNotEmpty;
  bool get isProgressive => hasVideo && hasAudio;

  String label(bool ar) {
    if (hasVideo && hasAudio) {
      final h = height != null ? '${height}p' : (note ?? ext ?? '');
      final fpsTxt = fps != null && fps! > 30 ? ' ${fps}fps' : '';
      return '$h$fpsTxt • MP4';
    }
    if (hasVideo) {
      final h = height != null ? '${height}p' : (note ?? '');
      return '$h • ${ext ?? ''}';
    }
    // audio only
    final kbps = tbr != null ? ' ${(tbr!.round())}kbps' : '';
    return '${ext ?? ''}$kbps';
  }
}

class VideoInfo {
  VideoInfo({
    required this.id,
    required this.title,
    this.thumbnail,
    this.duration,
    required this.formats,
  });

  final String id;
  final String title;
  final String? thumbnail;
  final int? duration;
  final List<FormatItem> formats;

  List<FormatItem> get videoFormats =>
      formats.where((f) => f.isProgressive || f.hasVideo).toList();
  List<FormatItem> get audioFormats =>
      formats.where((f) => !f.hasVideo && f.hasAudio).toList();

  factory VideoInfo.fromJson(Map<String, dynamic> j) {
    final rawFormats = (j['formats'] as List? ?? [])
        .whereType<Map>()
        .map((e) => FormatItem.fromJson(Map<String, dynamic>.from(e)))
        .where((f) => f.id.isNotEmpty)
        .toList();
    return VideoInfo(
      id: j['id']?.toString() ?? '',
      title: (j['title'] as String?) ?? (j['fulltitle'] as String?) ?? '',
      thumbnail: j['thumbnail'] as String?,
      duration: (j['duration'] as num?)?.round(),
      formats: rawFormats,
    );
  }
}

/// Wraps the yt-dlp CLI (and optionally ffmpeg) for video/audio downloads.
class YtDlpService extends ChangeNotifier {
  YtDlpService(this.settings);

  final SettingsService settings;

  bool ytDlpInstalled = false;
  bool ffmpegInstalled = false;
  bool busy = false; // true while installing a tool

  static const _windowsFfmpegZip =
      'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip';

  bool get platformSupported =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<String> supportDir() async {
    final d = await getApplicationSupportDirectory();
    return d.path;
  }

  String get _ytDlpName {
    if (Platform.isWindows) return 'yt-dlp.exe';
    if (Platform.isMacOS) return 'yt-dlp_macos';
    if (Platform.isLinux) return 'yt-dlp_linux';
    return 'yt-dlp';
  }

  String get _ffmpegName => Platform.isWindows ? 'ffmpeg.exe' : 'ffmpeg';

  Future<String> ytDlpPath() async =>
      '${await supportDir()}${Platform.pathSeparator}$_ytDlpName';

  Future<String?> ffmpegPath() async {
    final p = '${await supportDir()}${Platform.pathSeparator}$_ffmpegName';
    if (File(p).existsSync()) return p;
    return null;
  }

  Future<void> refreshStatus() async {
    if (!platformSupported) {
      ytDlpInstalled = false;
      ffmpegInstalled = false;
      notifyListeners();
      return;
    }
    ytDlpInstalled = File(await ytDlpPath()).existsSync();
    ffmpegInstalled = (await ffmpegPath()) != null;
    notifyListeners();
  }

  /// Downloads yt-dlp binary if missing. Throws on failure.
  Future<void> ensureYtDlp({void Function(double frac)? onProgress}) async {
    if (!platformSupported) throw Exception('UNSUPPORTED_PLATFORM');
    final path = await ytDlpPath();
    if (File(path).existsSync()) return;
    final url = Platform.isWindows
        ? 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe'
        : 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/$_ytDlpName';
    busy = true;
    notifyListeners();
    try {
      await _downloadTo(url, path, onProgress);
      ytDlpInstalled = true;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Downloads + extracts ffmpeg if missing (needed for merging formats).
  Future<void> ensureFfmpeg({void Function(double frac)? onProgress}) async {
    if (!platformSupported) throw Exception('UNSUPPORTED_PLATFORM');
    if (await ffmpegPath() != null) return;
    if (!Platform.isWindows) {
      // Linux/macOS: expect a system ffmpeg for now.
      throw Exception('NO_FFMPEG_SOURCE');
    }
    busy = true;
    notifyListeners();
    try {
      final tmp = '${await supportDir()}${Platform.pathSeparator}ffmpeg.zip';
      await _downloadTo(_windowsFfmpegZip, tmp, onProgress, resetProgress: true);
      final bytes = File(tmp).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);
      var foundFfmpeg = false;
      for (final f in archive.files) {
        // Zip entries always use '/' separators.
        final baseName = f.name.split('/').last;
        if (f.isFile &&
            (baseName == 'ffmpeg.exe' || baseName == 'ffprobe.exe')) {
          final out = '${await supportDir()}${Platform.pathSeparator}$baseName';
          final data = f.content as List<int>;
          File(out).writeAsBytesSync(data);
          if (baseName == 'ffmpeg.exe') foundFfmpeg = true;
        }
      }
      try {
        File(tmp).deleteSync();
      } catch (_) {}
      if (!foundFfmpeg) throw Exception('EXTRACT_FAILED');
      ffmpegInstalled = (await ffmpegPath()) != null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _downloadTo(
    String url,
    String destPath,
    void Function(double frac)? onProgress, {
    bool resetProgress = false,
  }) async {
    final client = HttpClient()..autoUncompress = false;
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.followRedirects = true;
      final resp = await req.close();
      if (resp.statusCode != 200 && resp.statusCode != 302) {
        throw Exception('HTTP:${resp.statusCode}');
      }
      final total = resp.contentLength;
      final tmp = '$destPath.dl';
      final raf = File(tmp).openSync(mode: FileMode.write);
      var got = 0;
      var lastEmit = DateTime.now();
      try {
        await for (final chunk in resp) {
          raf.writeFromSync(chunk);
          got += chunk.length;
          final now = DateTime.now();
          if (onProgress != null &&
              total > 0 &&
              now.difference(lastEmit).inMilliseconds > 200) {
            onProgress((got / total).clamp(0.0, 1.0));
            lastEmit = now;
          }
        }
        raf.flushSync();
      } finally {
        raf.closeSync();
      }
      if (File(destPath).existsSync()) {
        try {
          File(destPath).deleteSync();
        } catch (_) {}
      }
      File(tmp).renameSync(destPath);
      if (!Platform.isWindows) {
        try {
          await Process.run('chmod', ['+x', destPath]);
        } catch (_) {}
      }
      onProgress?.call(resetProgress ? 0 : 1.0);
    } finally {
      client.close(force: true);
    }
  }

  /// Fetches metadata + available formats for a video URL.
  Future<VideoInfo> fetchInfo(String url) async {
    if (!platformSupported) throw Exception('UNSUPPORTED_PLATFORM');
    await ensureYtDlp();
    final path = await ytDlpPath();
    final result = await Process.run(path, [
      '--dump-single-json',
      '--no-playlist',
      '--no-warnings',
      '--no-check-certificates',
      url,
    ]);
    if (result.exitCode != 0) {
      final errText = (result.stderr as String).trim();
      final line = errText.isEmpty
          ? (result.stdout as String).trim()
          : errText.split('\n').last;
      throw Exception(line);
    }
    final json = jsonDecode(result.stdout as String) as Map<String, dynamic>;
    return VideoInfo.fromJson(json);
  }

  /// Starts a yt-dlp download. Returns the live process.
  ///
  /// [formatSpec] conventions:
  ///  - plain expression        -> passed to -f
  ///  - `expr|mp3`              -> also extract to mp3 (requires ffmpeg)
  ///  - `expr|merge`            -> merge video+audio (requires ffmpeg)
  Future<Process> startDownload({
    required String url,
    required String formatSpec,
    required String saveDir,
    bool continuePartial = true,
  }) async {
    final path = await ytDlpPath();
    final sep = Platform.pathSeparator;
    var format = formatSpec;
    var extractMp3 = false;
    if (format.contains('|')) {
      final parts = format.split('|');
      format = parts.first;
      extractMp3 = parts.length > 1 && parts[1] == 'mp3';
    }
    final args = <String>[
      '--newline',
      '--no-warnings',
      '--no-check-certificates',
      if (continuePartial) '--continue',
      // Resilience: retry extractor/file-access/fragment failures before
      // giving up (transient disk and CDN hiccups are common).
      '--extractor-retries',
      '3',
      '--file-access-retries',
      '3',
      '--fragment-retries',
      '10',
      '-f',
      format,
      '-o',
      '$saveDir$sep%(title).150B [%(id)s].%(ext)s',
    ];
    final ff = await ffmpegPath();
    if (ff != null) {
      args.addAll(['--ffmpeg-location', ff]);
      if (extractMp3) {
        args.addAll(['--extract-audio', '--audio-format', 'mp3']);
      }
    }
    args.add(url);
    return Process.start(
      path,
      args,
      workingDirectory: saveDir,
      environment: {
        ...Platform.environment,
        // Ask Python for UTF-8 output. The reader also tolerates the raw
        // locale encoding as a fallback (see DownloadManager.ytOutputLines),
        // so the pipe stays open either way.
        'PYTHONUTF8': '1',
        'PYTHONIOENCODING': 'utf-8',
      },
    );
  }

  /// Locates the final file produced by yt-dlp (post-merge name can differ
  /// from the intermediate Destination name).
  String? findResultFile(String dir, {String? videoId}) {
    if (videoId == null || videoId.isEmpty) return null;
    try {
      final d = Directory(dir);
      if (!d.existsSync()) return null;
      File? best;
      for (final e in d.listSync()) {
        if (e is! File) continue;
        final name = e.path.split(Platform.pathSeparator).last;
        if (name.endsWith('.part') || name.endsWith('.ytdl')) continue;
        if (!name.contains('[$videoId]')) continue;
        if (best == null ||
            e.lastModifiedSync().isAfter(best.lastModifiedSync())) {
          best = e;
        }
      }
      return best?.path.split(Platform.pathSeparator).last;
    } catch (_) {
      return null;
    }
  }
}
