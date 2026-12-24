import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:turbodl/core/download_manager.dart';
import 'package:turbodl/core/download_task.dart';

void main() {
  DownloadTask videoTask() => DownloadTask(
        id: 't1',
        url: 'https://www.youtube.com/watch?v=x',
        saveDir: 'C:${Platform.pathSeparator}dl',
        kind: TaskKind.video,
      );

  group('DownloadManager.ytOutputLines', () {
    test('reads a non-UTF-8 byte from yt-dlp without throwing', () async {
      // yt-dlp writes 'ü' (Türkiye) in the Windows locale code page: the
      // single byte 0xFC, which a strict UTF-8 decoder rejects. That
      // rejection used to cancel the pipe subscription and kill yt-dlp
      // mid-download with "[Errno 22] Invalid argument".
      final bytes = <int>[
        ...utf8.encode('[download] Destination: T'),
        0xFC,
        ...utf8.encode('rkiye [abc123].webm\n'),
        ...utf8.encode(
            '[download]   50.7% of   19.48MiB at    9.40MiB/s ETA 00:01\n'),
      ];
      final lines = await DownloadManager.ytOutputLines(
        Stream.fromIterable([bytes]),
      ).toList();

      expect(lines, hasLength(2));
      expect(lines[0], startsWith('[download] Destination: T'));
      expect(lines[0], endsWith('rkiye [abc123].webm'));
      expect(lines[1], contains('50.7%'));
    });

    test('a strict decoder throws on the same bytes (the original bug)',
        () {
      expect(() => utf8.decode([0xFC]), throwsFormatException);
    });
  });

  group('DownloadManager.applyVideoLine', () {
    test('parses percent, total size, bytes so far and speed', () {
      final t = videoTask();
      final err = DownloadManager.applyVideoLine(
        t,
        '[download]   50.7% of   19.48MiB at    9.40MiB/s ETA 00:01',
      );

      expect(err, isNull);
      expect(t.ytdlpPercent, closeTo(50.7, 0.001));
      expect(t.totalBytes, (19.48 * 1024 * 1024).round());
      expect(t.videoDownloaded,
          inInclusiveRange(10_000_000, 11_000_000)); // ~50.7% of 19.48MiB
      expect(t.downloaded, t.videoDownloaded);
      expect(t.speed, closeTo(9.40 * 1024 * 1024, 1));
      expect(t.progress, closeTo(0.507, 0.001));
    });

    test('keeps the last known speed when yt-dlp reports Unknown', () {
      final t = videoTask();
      DownloadManager.applyVideoLine(
          t, '[download]  10.0% of   1.00GiB at 5.00MiB/s ETA 00:01');
      DownloadManager.applyVideoLine(
          t, '[download]  50.8% of   1.00GiB at  Unknown B/s ETA Unknown');

      expect(t.speed, closeTo(5 * 1024 * 1024, 1));
      expect(t.totalBytes, 1024 * 1024 * 1024);
      expect(t.ytdlpPercent, closeTo(50.8, 0.001));
      expect(t.videoDownloaded,
          inInclusiveRange(500 * 1024 * 1024, 560 * 1024 * 1024));
    });

    test('returns the ERROR text for yt-dlp failures', () {
      final t = videoTask();
      final err = DownloadManager.applyVideoLine(
          t, 'ERROR: Unable to download video: [Errno 22] Invalid argument');
      expect(err, 'Unable to download video: [Errno 22] Invalid argument');
    });

    test('captures the destination file name', () {
      final t = videoTask();
      final sep = Platform.pathSeparator;
      DownloadManager.applyVideoLine(
          t, '[download] Destination: C:${sep}dl${sep}clip [x].webm');
      expect(t.fileName, 'clip [x].webm');
    });

    test('ignores blank and unrelated lines', () {
      final t = videoTask();
      expect(DownloadManager.applyVideoLine(t, '   '), isNull);
      expect(DownloadManager.applyVideoLine(t, '[Merger] Merging formats into'),
          isNull);
      expect(t.ytdlpPercent, -1);
      expect(t.totalBytes, -1);
    });
  });
}
