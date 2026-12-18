import 'package:flutter_test/flutter_test.dart';
import 'package:turbodl/core/strings.dart';
import 'package:turbodl/core/utils.dart';

void main() {
  test('formatBytes produces readable units', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(1024), '1 KB');
    expect(formatBytes(1024 * 1024 * 5), '5 MB');
    expect(formatBytes(1024 * 1536), '1.50 MB');
    expect(formatBytes(2048, ar: true), contains('ك.ب'));
  });

  test('sanitizeFileName strips illegal characters', () {
    expect(sanitizeFileName('a<b>c:d.txt'), 'a_b_c_d.txt');
    expect(sanitizeFileName('   '), 'download');
    expect(sanitizeFileName('report.pdf.'), 'report.pdf');
  });

  test('looksLikeVideoUrl detects video hosts', () {
    expect(looksLikeVideoUrl('https://www.youtube.com/watch?v=abc'), isTrue);
    expect(looksLikeVideoUrl('https://youtu.be/abc'), isTrue);
    expect(looksLikeVideoUrl('https://example.com/file.zip'), isFalse);
  });

  test('strings switch between English and Arabic', () {
    expect(const Strings(false).navDownloads, 'Downloads');
    expect(const Strings(true).navDownloads, 'التحميلات');
    expect(const Strings(true).taskError('HTTP:404'), contains('404'));
    expect(const Strings(false).taskError('NETWORK'),
        'Could not connect to server');
  });
}
