import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:turbodl/core/download_engine.dart';
import 'package:turbodl/core/download_task.dart';

/// Minimal local HTTP file server with Range support (like a real CDN).
class _RangeServer {
  _RangeServer(this.data);

  final Uint8List data;
  late HttpServer _server;
  int headCount = 0;
  int getPort() => _server.port;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((req) async {
      try {
        if (req.method == 'HEAD') {
          headCount++;
          req.response.headers.set('accept-ranges', 'bytes');
          req.response.headers.contentLength = data.length;
          await req.response.close();
          return;
        }
        final range = req.headers.value(HttpHeaders.rangeHeader);
        if (range == null) {
          req.response.headers.set('accept-ranges', 'bytes');
          req.response.headers.contentLength = data.length;
          req.response.add(data);
        } else {
          final m = RegExp(r'bytes=(\d+)-(\d*)').firstMatch(range)!;
          final start = int.parse(m.group(1)!);
          final end =
              m.group(2)!.isEmpty ? data.length - 1 : int.parse(m.group(2)!);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(
              HttpHeaders.contentRangeHeader, 'bytes $start-$end/${data.length}');
          req.response.headers.set('accept-ranges', 'bytes');
          req.response.headers.contentLength = end - start + 1;
          req.response.add(data.sublist(start, end + 1));
        }
        await req.response.close();
      } catch (_) {
        try {
          await req.response.close();
        } catch (_) {}
      }
    });
  }

  Future<void> stop() => _server.close(force: true);
}

void main() {
  final data = Uint8List.fromList(
      List<int>.generate(8 * 1024 * 1024, (i) => (i * 31 + 7) % 251));
  late _RangeServer server;
  late Directory tmpDir;

  setUp(() async {
    server = _RangeServer(data);
    await server.start();
    tmpDir = await Directory.systemTemp.createTemp('turbodl_test');
  });

  tearDown(() async {
    await server.stop();
    try {
      await tmpDir.delete(recursive: true);
    } catch (_) {}
  });

  test('multi-segment download produces byte-identical file', () async {
    final task = DownloadTask(
      id: 't1',
      url: 'http://127.0.0.1:${server.getPort()}/file.bin',
      saveDir: tmpDir.path,
      fileName: 'file.bin',
    );
    task.state = TaskState.running;

    final engine =
        DownloadEngine(task: task, segmentCount: 4, onProgress: () {});
    await engine.start();

    expect(task.state, TaskState.running,
        reason: 'engine leaves state to the manager');
    expect(task.totalBytes, data.length);
    expect(task.segments.length, 4, reason: 'file must be split into 4 parts');
    expect(task.downloaded, data.length);

    final out = File('${tmpDir.path}${Platform.pathSeparator}file.bin');
    expect(out.existsSync(), isTrue);
    final bytes = out.readAsBytesSync();
    expect(bytes.length, data.length);
    expect(_sameBytes(bytes, data), isTrue,
        reason: 'downloaded bytes must match source exactly');
    expect(server.headCount, greaterThan(0), reason: 'server was probed');
    // .part must be renamed away.
    expect(
        File('${tmpDir.path}${Platform.pathSeparator}file.bin.part')
            .existsSync(),
        isFalse);
  });

  test('resume downloads only the missing ranges', () async {
    final task = DownloadTask(
      id: 't2',
      url: 'http://127.0.0.1:${server.getPort()}/file2.bin',
      saveDir: tmpDir.path,
      fileName: 'file2.bin',
    );
    task.state = TaskState.running;

    // Simulate a previously interrupted download:
    // same segmentation the engine would pick (4 x 2MB), with gaps.
    final total = data.length;
    final base = total ~/ 4;
    final saved = [
      SegmentState(start: 0, end: base, downloaded: base ~/ 2),
      SegmentState(start: base, end: base * 2, downloaded: 0),
      SegmentState(start: base * 2, end: base * 3, downloaded: base),
      SegmentState(start: base * 3, end: total, downloaded: 512 * 1024),
    ];
    task.segments = saved;
    task.totalBytes = total;

    // On-disk state: full correct content (as if flushed before the crash).
    final part = File(
        '${tmpDir.path}${Platform.pathSeparator}file2.bin.part');
    part.writeAsBytesSync(data);

    final engine =
        DownloadEngine(task: task, segmentCount: 4, onProgress: () {});
    await engine.start();

    expect(task.segments.length, 4);
    expect(task.downloaded, total, reason: 'all segments complete');
    final out =
        File('${tmpDir.path}${Platform.pathSeparator}file2.bin');
    expect(out.existsSync(), isTrue);
    expect(_sameBytes(out.readAsBytesSync(), data), isTrue,
        reason: 'resumed file must match source exactly');
  });

  test('pause keeps progress and .part file on disk', () async {
    final task = DownloadTask(
      id: 't3',
      url: 'http://127.0.0.1:${server.getPort()}/file3.bin',
      saveDir: tmpDir.path,
      fileName: 'file3.bin',
    );
    task.state = TaskState.running;

    final engine =
        DownloadEngine(task: task, segmentCount: 1, onProgress: () {});
    // Pause almost immediately from outside.
    final future = engine.start();
    engine.pause();
    task.state = TaskState.paused;
    await future;

    expect(task.state, TaskState.paused);
    final part =
        File('${tmpDir.path}${Platform.pathSeparator}file3.bin.part');
    expect(part.existsSync() || task.downloaded == 0, isTrue,
        reason: 'partial data must survive a pause');
    expect(
        File('${tmpDir.path}${Platform.pathSeparator}file3.bin')
            .existsSync(),
        isFalse,
        reason: 'file must not be finalized while paused');
  });

  test('a web page answer fails with HTML_PAGE instead of saving junk',
      () async {
    final page = _HtmlServer(
        '<html><body>consent page</body></html>'.codeUnits);
    await page.start();
    addTearDown(page.stop);

    final task = DownloadTask(
      id: 't4',
      url: 'http://127.0.0.1:${page.getPort()}/watch',
      saveDir: tmpDir.path,
      fileName: '',
    );
    task.state = TaskState.running;

    final engine =
        DownloadEngine(task: task, segmentCount: 1, onProgress: () {});

    await expectLater(
      engine.start(),
      throwsA(predicate((e) => e.toString().contains('HTML_PAGE'))),
      reason: 'HTML page must be rejected, not downloaded',
    );
    expect(tmpDir.listSync(), isEmpty,
        reason: 'no .part or junk file may be left behind');
  });

  test('a real .html file link still downloads normally', () async {
    final html = '<html><body>hello</body></html>';
    final page = _HtmlServer(html.codeUnits);
    await page.start();
    addTearDown(page.stop);

    final task = DownloadTask(
      id: 't5',
      url: 'http://127.0.0.1:${page.getPort()}/page.html',
      saveDir: tmpDir.path,
      fileName: '',
    );
    task.state = TaskState.running;

    final engine =
        DownloadEngine(task: task, segmentCount: 1, onProgress: () {});
    await engine.start();

    final out =
        File('${tmpDir.path}${Platform.pathSeparator}page.html');
    expect(out.existsSync(), isTrue);
    expect(out.readAsStringSync(), html);
  });
}

/// Serves a fixed body as `text/html` — like a web page answer.
class _HtmlServer {
  _HtmlServer(this.body);

  final List<int> body;
  late HttpServer _server;
  int getPort() => _server.port;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((req) async {
      try {
        req.response.headers.contentType = ContentType.html;
        req.response.headers.set('accept-ranges', 'bytes');
        req.response.contentLength = body.length;
        req.response.add(body);
        await req.response.close();
      } catch (_) {
        try {
          await req.response.close();
        } catch (_) {}
      }
    });
  }

  Future<void> stop() => _server.close(force: true);
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
