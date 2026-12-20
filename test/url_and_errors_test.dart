import 'package:flutter_test/flutter_test.dart';
import 'package:turbodl/core/download_manager.dart';
import 'package:turbodl/core/strings.dart';
import 'package:turbodl/core/utils.dart';

const _clean = 'https://www.youtube.com/watch?v=IKw_Psk0X-Q';

void main() {
  // ---------------------------------------------------------------- sanitize
  group('sanitizeUrl', () {
    test('leaves an ordinary URL untouched', () {
      expect(sanitizeUrl(_clean), _clean);
      expect(sanitizeUrl('  $_clean  '), _clean);
    });

    test('strips the RTL mark that made a valid link report Invalid URL', () {
      // A single RLM in front of the link makes Uri.tryParse return null,
      // which the analyzer reported as "Invalid URL" for a good link.
      expect(Uri.tryParse('\u200F$_clean'), isNull);
      expect(sanitizeUrl('\u200F$_clean'), _clean);
      expect(sanitizeUrl('https\u200F://www.youtube.com/watch?v=x'),
          'https://www.youtube.com/watch?v=x');
    });

    test('strips marks embedded inside the URL', () {
      expect(sanitizeUrl('\u200B$_clean'), _clean);
      expect(sanitizeUrl('\uFEFF$_clean'), _clean);
      expect(sanitizeUrl('${_clean.substring(0, 30)}\u200E'
          '${_clean.substring(30)}'), _clean);
      expect(sanitizeUrl('${_clean.substring(0, 10)}\u202E'
          '${_clean.substring(10)}'), _clean);
      expect(sanitizeUrl('\u061c$_clean'), _clean); // Arabic letter mark
    });

    test('keeps the URL when the clipboard also carries a title', () {
      final clipboard = 'Rick Astley - Never Gonna Give You Up\n$_clean\n4.1B views';
      expect(sanitizeUrl(clipboard), _clean);
      // Title after the link, and a bare non-URL string.
      expect(sanitizeUrl('$_clean\n4.1B views'), _clean);
      expect(sanitizeUrl('label:'), 'label:');
    });

    test('never fuses a title line into the link', () {
      // Regression: sweeping control characters before splitting erased the
      // newline, producing the single token "Uphttps://..." whose scheme is
      // "uphttps", so no http(s) token was ever found.
      final fused = sanitizeUrl('Up\n$_clean');
      expect(fused, _clean);
      expect(Uri.tryParse(fused)!.host, 'www.youtube.com');
    });

    test('returns empty for blank input', () {
      expect(sanitizeUrl(''), '');
      expect(sanitizeUrl('   \n  '), '');
      expect(sanitizeUrl('\u200F\u200E'), '');
    });
  });

  group('link helpers survive dirty input', () {
    test('looksLikeVideoUrl accepts an RTL-marked YouTube link', () {
      expect(looksLikeVideoUrl(_clean), isTrue);
      expect(looksLikeVideoUrl('\u200F$_clean'), isTrue);
    });

    test('hostOf ignores invisible marks', () {
      expect(hostOf('\u200F$_clean'), 'www.youtube.com');
    });
  });

  // ---------------------------------------------------------------- messages
  group('Strings.errYt', () {
    const ar = Strings(true);
    const en = Strings(false);

    test('explains the YouTube bot challenge in both languages', () {
      const raw = "ERROR: [youtube] IKw_Psk0X-Q: Sign in to confirm you're "
          'not a bot. This helps protect our community. Use '
          '--cookies-from-browser or --cookies for the authentication. See '
          'https://github.com/yt-dlp/yt-dlp/wiki/FAQ#cookies for details';
      final a = ar.errYt(raw);
      final e = en.errYt(raw);
      expect(a, contains('روبوت'));
      expect(a, isNot(contains('http')));
      expect(e.toLowerCase(), contains('not a bot'));
      expect(e, isNot(contains('github.com')));
    });

    test('explains a removed or private video', () {
      const raw = 'ERROR: [youtube] IKw_Psk0X-Q: This video is unavailable';
      expect(ar.errYt(raw), contains('غير متاح'));
      expect(en.errYt(raw), contains('unavailable'));
      expect(ar.errYt('ERROR: [youtube] abc: Private video'),
          contains('غير متاح'));
    });

    test('keeps the specific messages added earlier', () {
      expect(ar.errYt('OSError: [Errno 22] Invalid argument'),
          contains('القرص'));
      expect(en.errYt('HTTP Error 403: Forbidden'), contains('403'));
    });

    test('cleans boilerplate out of an unmapped extractor error', () {
      final out = en.errYt(
          'ERROR: [youtube] abc: Something broke. See https://x.test/a for info');
      expect(out, contains('[youtube] abc: Something broke.'));
      expect(out, isNot(contains('ERROR:')));
      expect(out, isNot(contains('https://')));
      expect(out, isNot(contains('See for')));
    });
  });

  group('Strings.analyzeError', () {
    const ar = Strings(true);
    const en = Strings(false);

    test('maps the platform/tool sentinels', () {
      expect(ar.analyzeError(Exception('UNSUPPORTED_PLATFORM')),
          ar.unsupportedLink);
      expect(en.analyzeError(Exception('YTDLP_INSTALL')), en.ytDlpMissing);
    });

    test('localizes a raw yt-dlp error line', () {
      final e = en.analyzeError(
          Exception("ERROR: [youtube] abc: Sign in to confirm you're not a bot"));
      expect(e.toLowerCase(), contains('not a bot'));
      expect(e, isNot(contains('ERROR:')));
    });

    test('passes an unrelated message through', () {
      expect(ar.analyzeError(Exception('boom')), 'boom');
    });
  });

  // ---------------------------------------------------------------- retries
  group('video retry classification', () {
    test('treats the bot challenge as transient', () {
      final e = Exception("ERROR: [youtube] abc: Sign in to confirm you're "
          'not a bot. This helps protect our community.');
      expect(DownloadManager.isTransientVideoError(e), isTrue);
      // Rate-limit style refusals back off harder than local hiccups.
      expect(DownloadManager.videoRetryDelay(1, e), const Duration(seconds: 5));
      expect(DownloadManager.videoRetryDelay(3, e), const Duration(seconds: 15));
    });

    test('does not retry a genuinely unavailable video', () {
      final e = Exception('ERROR: [youtube] abc: This video is unavailable');
      expect(DownloadManager.isTransientVideoError(e), isFalse);
    });

    test('still retries disk and network hiccups', () {
      expect(
          DownloadManager.isTransientVideoError(
              Exception('OSError: [Errno 22] Invalid argument')),
          isTrue);
      expect(DownloadManager.isTransientVideoError(Exception('HTTP Error 403')),
          isTrue);
      expect(
          DownloadManager.videoRetryDelay(
              1, Exception('OSError: [Errno 22] Invalid argument')),
          const Duration(seconds: 2));
    });
  });
}
