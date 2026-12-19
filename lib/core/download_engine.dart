import 'dart:async';
import 'dart:io';

import 'download_task.dart';

/// Result of probing the server before starting a download.
class _Probe {
  _Probe(this.totalBytes, this.acceptRanges, this.finalUrl,
      this.contentDisposition, this.contentType);

  int totalBytes; // -1 = unknown
  bool acceptRanges;
  Uri finalUrl;
  String? contentDisposition;
  String? contentType; // e.g. "text/html"
}

/// Multi-segment download engine (IDM-style acceleration).
///
/// Splits the file into ranges, downloads them in parallel with independent
/// [HttpClient] connections, writes each segment at its offset and supports
/// pause/resume. Speed limiting is applied per task.
class DownloadEngine {
  DownloadEngine({
    required this.task,
    required this.segmentCount,
    required this.onProgress,
  });

  final DownloadTask task;
  final int segmentCount;
  final void Function() onProgress;

  HttpClient? _client;
  final List<RandomAccessFile> _handles = [];
  Timer? _speedTimer;
  int _bytesWindow = 0;
  Stopwatch? _sw;
  int _markUs = 0;
  int _markBytes = 0;
  bool _stopped = false;
  bool _dirty = false;
  String? _partPath;

  Future<void> start() async {
    final uri = Uri.tryParse(task.url);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      throw Exception('INVALID_URL');
    }
    final dir = Directory(task.saveDir);
    if (!dir.existsSync()) {
      try {
        dir.createSync(recursive: true);
      } catch (_) {
        throw Exception('DIR');
      }
    }

    // Resolve file name if we don't have one yet.
    final probe = await _probeServer(uri);

    // The server answered with a web page instead of a file (YouTube,
    // login/consent page, error page...) — fail fast with a clear message
    // instead of saving HTML junk named "host_timestamp".
    if (_isHtml(probe.contentType) && !_looksLikeRealFile(uri, probe)) {
      throw Exception('HTML_PAGE');
    }

    if (task.fileName.isEmpty) {
      task.fileName = _nameFromProbe(uri, probe);
    }
    task.totalBytes = probe.totalBytes;

    _partPath =
        '${task.saveDir}${Platform.pathSeparator}${task.fileName}.part';
    final partFile = File(_partPath!);

    // Decide segmentation strategy.
    final wantSegments = segmentCount.clamp(1, 32);
    final canSegment = probe.acceptRanges &&
        probe.totalBytes > 0 &&
        wantSegments > 1 &&
        probe.totalBytes >= 4 * 1024 * 1024;

    if (canSegment) {
      var n = wantSegments;
      // Keep >= 1MB per segment.
      while (n > 1 && probe.totalBytes ~/ n < 1024 * 1024) {
        n--;
      }
      final segs = <SegmentState>[];
      final base = probe.totalBytes ~/ n;
      for (var i = 0; i < n; i++) {
        final s = i * base;
        final e = i == n - 1 ? probe.totalBytes : s + base;
        segs.add(SegmentState(start: s, end: e, downloaded: 0));
      }
      if (!_prepareResume(partFile, segs, probe.totalBytes)) {
        task.segments = segs;
        try {
          if (partFile.existsSync()) partFile.deleteSync();
        } catch (_) {}
        final raf = partFile.openSync(mode: FileMode.write);
        raf.truncateSync(probe.totalBytes); // pre-allocate
        raf.closeSync();
      }
    } else {
      // Single stream: end = -1 means "read until EOF".
      final segs = [
        SegmentState(start: 0, end: probe.totalBytes > 0 ? probe.totalBytes : -1, downloaded: 0)
      ];
      if (!_prepareResume(partFile, segs, probe.totalBytes)) {
        task.segments = segs;
        try {
          if (partFile.existsSync()) partFile.deleteSync();
        } catch (_) {}
      } else if (task.segments.isNotEmpty) {
        // Trust the actual file length for sequential single-stream downloads.
        final len = partFile.existsSync() ? partFile.lengthSync() : 0;
        task.segments[0].downloaded = len;
      }
    }

    onProgress();

    // Open one handle per segment. Append mode does NOT truncate, so resumed
    // downloads keep the bytes already on disk (verified by tests).
    for (var i = 0; i < task.segments.length; i++) {
      _handles.add(File(_partPath!).openSync(mode: FileMode.append));
    }

    _sw = Stopwatch()..start();
    _speedTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final elapsed = _sw!.elapsedMicroseconds - _markUs;
      if (elapsed > 100000) {
        final delta = _bytesWindow - _markBytes;
        task.speed = delta * 1000000 / elapsed;
        _markUs = _sw!.elapsedMicroseconds;
        _markBytes = _bytesWindow;
        onProgress();
      }
      // Commit buffered writes so persisted progress never exceeds disk.
      if (_dirty) {
        for (final h in _handles) {
          try {
            h.flushSync();
          } catch (_) {}
        }
        _dirty = false;
      }
    });

    try {
      _client = HttpClient()..autoUncompress = false;
      await Future.wait(
        List.generate(task.segments.length, (i) => _runSegment(i)),
      );
      if (_stopped || task.state != TaskState.running) return;

      // Done: close handles and rename .part -> final name.
      for (final h in _handles) {
        try {
          h.flushSync();
        } catch (_) {}
        try {
          h.closeSync();
        } catch (_) {}
      }
      _handles.clear();
      var target =
          File('${task.saveDir}${Platform.pathSeparator}${task.fileName}');
      if (target.existsSync()) {
        task.fileName = unique(task.saveDir, task.fileName);
        target =
            File('${task.saveDir}${Platform.pathSeparator}${task.fileName}');
      }
      partFile.renameSync(target.path);
      task.speed = 0;
    } finally {
      _speedTimer?.cancel();
      try {
        _client?.close(force: true);
      } catch (_) {}
      for (final h in _handles) {
        try {
          h.closeSync();
      } catch (_) {}
      }
      _handles.clear();
      onProgress();
    }
  }

  /// Validates previously saved progress against disk; returns true when the
  /// saved state is reusable.
  bool _prepareResume(
      File partFile, List<SegmentState> fresh, int totalBytes) {
    if (task.segments.isEmpty) return false;
    if (task.segments.length != fresh.length) return false;
    for (var i = 0; i < fresh.length; i++) {
      if (task.segments[i].start != fresh[i].start ||
          task.segments[i].end != fresh[i].end) {
        return false;
      }
    }
    if (!partFile.existsSync()) return false;
    if (totalBytes > 0 && fresh.length > 1) {
      // Pre-allocated file must match exactly.
      if (partFile.lengthSync() != totalBytes) return false;
    }
    // Clamp saved progress to sane values.
    for (var i = 0; i < task.segments.length; i++) {
      final f = fresh[i];
      final maxLen = f.end > 0 ? f.end - f.start : 1 << 62;
      if (task.segments[i].downloaded < 0 ||
          task.segments[i].downloaded > maxLen) {
        return false;
      }
      task.segments[i].end = f.end;
    }
    if (totalBytes > 0 && task.downloaded > totalBytes) return false;
    return true;
  }

  /// Pauses gracefully: cancels in-flight requests, keeps file & progress.
  void pause() {
    _stopped = true;
    try {
      _client?.close(force: true);
    } catch (_) {}
  }

  Future<_Probe> _probeServer(Uri uri) async {
    final client = HttpClient()..autoUncompress = false;
    try {
      HttpClientResponse? head;
      try {
        final req = await client.headUrl(uri);
        req.followRedirects = true;
        head = await req.close();
      } catch (_) {
        head = null;
      }

      HttpClientResponse resp;
      var status = head?.statusCode ?? 0;
      if (status == 405 || status == 501 || status == 0) {
        final req = await client.getUrl(uri);
        req.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');
        try {
          resp = await req.close();
        } catch (_) {
          throw Exception('NETWORK');
        }
        status = resp.statusCode;
      } else {
        resp = head!;
      }

      if (status != 200 && status != 206) {
        try {
          await resp.drain<void>();
        } catch (_) {}
        throw Exception('HTTP:$status');
      }

      var total = resp.contentLength; // -1 when unknown
      var accept = resp.headers
              .value(HttpHeaders.acceptRangesHeader)
              ?.toLowerCase() ==
          'bytes';
      if (status == 206) {
        final cr = resp.headers.value('content-range');
        final totalStr = cr?.split('/').last.trim();
        final parsed = int.tryParse(totalStr ?? '');
        if (parsed != null) total = parsed;
        accept = true;
      }
      final disp = resp.headers.value('content-disposition');
      final ctype = resp.headers.contentType?.mimeType;
      final finalUrl =
          resp.redirects.isNotEmpty ? resp.redirects.last.location : uri;
      // Drain so the connection can be closed cleanly.
      try {
        await resp.drain<void>();
      } catch (_) {}
      return _Probe(total, accept, finalUrl, disp, ctype);
    } finally {
      client.close(force: true);
    }
  }

  static bool _isHtml(String? mime) {
    if (mime == null) return false;
    final m = mime.toLowerCase();
    return m.contains('text/html') || m.contains('application/xhtml');
  }

  /// True when the response still looks like an intentional file even if it
  /// is served as HTML (explicit filename, or an .html path the user asked
  /// for). Otherwise it is a web page, not a download.
  static bool _looksLikeRealFile(Uri uri, _Probe probe) {
    final disp = probe.contentDisposition;
    if (disp != null &&
        RegExp(r'filename\*?\s*=', caseSensitive: false).hasMatch(disp)) {
      return true;
    }
    final p = probe.finalUrl.path.toLowerCase();
    return p.endsWith('.html') || p.endsWith('.htm') || p.endsWith('.xhtml');
  }

  String _nameFromProbe(Uri uri, _Probe probe) {
    // 1) Content-Disposition
    final disp = probe.contentDisposition;
    if (disp != null) {
      final star = RegExp(r"filename\*\s*=\s*UTF-8''([^;]+)", caseSensitive: false)
          .firstMatch(disp);
      if (star != null) {
        try {
          final n = Uri.decodeFull(star.group(1)!.trim().replaceAll('"', ''));
          if (n.isNotEmpty) return sanitize(n);
        } catch (_) {}
      }
      final plain = RegExp(r'filename\s*=\s*"?([^";]+)"?', caseSensitive: false)
          .firstMatch(disp);
      if (plain != null) {
        final n = plain.group(1)!.trim();
        if (n.isNotEmpty) return sanitize(n);
      }
    }
    // 2) URL path
    var path = probe.finalUrl.path;
    try {
      path = Uri.decodeFull(path);
    } catch (_) {}
    final last = path.split('/').where((s) => s.isNotEmpty).lastOrNull;
    if (last != null && last.contains('.')) {
      return sanitize(last);
    }
    // 3) host + timestamp
    final host = probe.finalUrl.host.isNotEmpty ? probe.finalUrl.host : 'file';
    return sanitize('${host}_${DateTime.now().millisecondsSinceEpoch}');
  }

  Future<void> _runSegment(int index) async {
    final seg = task.segments[index];
    final uri = Uri.parse(task.url);
    var retries = 0;
    var lastError = '';

    while (!_stopped && task.state == TaskState.running) {
      try {
        final done = seg.end > 0 && seg.downloaded >= (seg.end - seg.start);
        if (done) return;

        final raf = _handles[index];

        final req = await _client!.getUrl(uri);
        req.followRedirects = true;
        final start = seg.start + seg.downloaded;
        if (seg.end > 0) {
          req.headers
              .set(HttpHeaders.rangeHeader, 'bytes=$start-${seg.end - 1}');
        } else if (seg.downloaded > 0) {
          req.headers.set(HttpHeaders.rangeHeader, 'bytes=$start-');
        }
        final resp = await req.close();

        if (resp.statusCode == 416) {
          // Range not satisfiable: restart this segment.
          seg.downloaded = 0;
          await resp.drain<void>();
          continue;
        }
        if (resp.statusCode != 200 && resp.statusCode != 206) {
          await resp.drain<void>();
          throw Exception('HTTP:${resp.statusCode}');
        }

        await for (final chunk in resp) {
          if (_stopped || task.state != TaskState.running) break;
          raf.setPositionSync(seg.start + seg.downloaded);
          raf.writeFromSync(chunk);
          _dirty = true;
          seg.downloaded += chunk.length;
          _bytesWindow += chunk.length;
          await _throttle(chunk.length);
        }
        try {
          raf.flushSync();
        } catch (_) {}

        if (_stopped || task.state != TaskState.running) return;
        // If the server sent everything for this segment, we are done.
        if (seg.end > 0 && seg.downloaded >= (seg.end - seg.start)) return;
        if (seg.end <= 0) return; // read to EOF: complete
        // Otherwise the connection dropped early -> retry.
        retries = 0;
      } catch (e) {
        if (_stopped || task.state != TaskState.running) return;
        retries++;
        lastError = e.toString();
        if (retries > 5) {
          throw Exception(_friendlyError(lastError));
        }
        await Future.delayed(Duration(milliseconds: 400 * retries));
      }
    }
  }

  String _friendlyError(String raw) {
    if (raw.contains('HTTP:')) return raw.replaceFirst('HTTP:', 'HTTP:');
    if (raw.contains('NETWORK') || raw.contains('SocketException')) {
      return 'NETWORK';
    }
    return raw;
  }

  Future<void> _throttle(int nbytes) async {
    final limit = task.speedLimit;
    if (limit <= 0 || _sw == null) return;
    _markBytesCheck(nbytes, limit);
  }

  int _throttleMarkBytes = 0;

  Future<void> _markBytesCheck(int nbytes, int limit) async {
    // Simple deficit-based limiter.
    _throttleMarkBytes += nbytes;
    final now = _sw!.elapsedMicroseconds;
    final elapsed = now - _markUs;
    if (elapsed <= 0) return;
    final allowed = limit * elapsed / 1e6;
    if (_throttleMarkBytes > allowed) {
      final sleepUs =
          ((_throttleMarkBytes - allowed) / limit * 1e6).round().clamp(0, 2000000);
      await Future.delayed(Duration(microseconds: sleepUs));
      _markUs = _sw!.elapsedMicroseconds;
      _markBytes = _bytesWindow;
      _throttleMarkBytes = 0;
    }
  }
}

String sanitize(String name) {
  final invalid = RegExp(r'[<>:"/\\|?*\x00-\x1f]');
  var n = name.replaceAll(invalid, '_').trim();
  n = n.replaceAll(RegExp(r'[. ]+$'), '');
  if (n.isEmpty) n = 'download';
  if (n.length > 180) n = n.substring(0, 180);
  return n;
}

String unique(String dir, String name) {
  final file = File('$dir${Platform.pathSeparator}$name');
  if (!file.existsSync()) return name;
  final dot = name.lastIndexOf('.');
  final base = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  for (var i = 1; i < 1000; i++) {
    final c = '$base ($i)$ext';
    if (!File('$dir${Platform.pathSeparator}$c').existsSync()) return c;
  }
  return '$base (${DateTime.now().millisecondsSinceEpoch})$ext';
}
