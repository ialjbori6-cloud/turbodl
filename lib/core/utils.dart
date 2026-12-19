import 'dart:io';

/// Formatting helpers (locale aware: ar / en).
String formatBytes(int bytes, {bool ar = false}) {
  if (bytes <= 0) return ar ? '0 بايت' : '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  const arUnits = ['بايت', 'ك.ب', 'م.ب', 'ج.ب', 'ت.ب'];
  var size = bytes.toDouble();
  var i = 0;
  while (size >= 1024 && i < units.length - 1) {
    size /= 1024;
    i++;
  }
  final v = size >= 100 || size == size.roundToDouble()
      ? size.toStringAsFixed(0)
      : size.toStringAsFixed(size >= 10 ? 1 : 2);
  return '$v ${ar ? arUnits[i] : units[i]}';
}

String formatSpeed(double bytesPerSec, {bool ar = false}) {
  if (bytesPerSec <= 0) return ar ? '0 ${'ك.ب/ث'}' : '0 KB/s';
  return '${formatBytes(bytesPerSec.round(), ar: ar)}${ar ? '/ث' : '/s'}';
}

String formatEta(int seconds, {bool ar = false}) {
  if (seconds < 0 || seconds > 86400 * 10) return ar ? '—' : '—';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  if (h > 0) return '${two(h)}:${two(m)}:${two(s)}';
  return '${two(m)}:${two(s)}';
}

String formatDuration(int seconds, {bool ar = false}) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  if (h > 0) return ar ? '$h س $m د' : '${two(h)}:${two(m)}:${two(s)}';
  return ar ? '$m د $s ث' : '${two(m)}:${two(s)}';
}

final _invalidChars = RegExp(r'[<>:"/\\|?*\x00-\x1f]');

String sanitizeFileName(String name) {
  var n = name.replaceAll(_invalidChars, '_').trim();
  n = n.replaceAll(RegExp(r'\s+'), ' ');
  n = n.replaceAll(RegExp(r'[. ]+$'), '');
  if (n.isEmpty) n = 'download';
  if (n.length > 180) n = n.substring(0, 180);
  return n;
}

/// Returns [name] as-is, or "name (1).ext", "name (2).ext"... if it already
/// exists in [dir].
String uniqueFileName(String dir, String name) {
  final file = File('$dir${Platform.pathSeparator}$name');
  if (!file.existsSync()) return name;
  final dot = name.lastIndexOf('.');
  final base = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  for (var i = 1; i < 1000; i++) {
    final candidate = '$base ($i)$ext';
    if (!File('$dir${Platform.pathSeparator}$candidate').existsSync()) {
      return candidate;
    }
  }
  return '$base (${DateTime.now().millisecondsSinceEpoch})$ext';
}

String hostOf(String url) {
  try {
    return Uri.parse(url).host;
  } catch (_) {
    return url;
  }
}

/// File categories shown in the sidebar (by extension).
enum FileCategory { video, music, documents, programs, compressed, images, other }

const _catExt = <FileCategory, Set<String>>{
  FileCategory.video: {
    'mp4', 'mkv', 'avi', 'mov', 'wmv', 'flv', 'webm', 'm4v', 'mpg', 'mpeg',
    '3gp', 'ts', 'ogv',
  },
  FileCategory.music: {
    'mp3', 'wav', 'flac', 'aac', 'ogg', 'oga', 'm4a', 'wma', 'opus', 'aiff',
  },
  FileCategory.documents: {
    'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv', 'rtf',
    'odt', 'ods', 'odp', 'epub', 'mobi', 'md',
  },
  FileCategory.programs: {
    'exe', 'msi', 'dmg', 'deb', 'rpm', 'apk', 'bat', 'cmd', 'com', 'scr',
    'appimage', 'msix',
  },
  FileCategory.compressed: {
    'zip', 'rar', '7z', 'tar', 'gz', 'bz2', 'xz', 'cab', 'iso', 'tgz', 'zst',
  },
  FileCategory.images: {
    'jpg', 'jpeg', 'png', 'gif', 'bmp', 'svg', 'webp', 'ico', 'tiff', 'tif',
    'avif', 'heic',
  },
};

FileCategory categorizeFileName(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return FileCategory.other;
  final ext = name.substring(dot + 1).toLowerCase();
  for (final entry in _catExt.entries) {
    if (entry.value.contains(ext)) return entry.key;
  }
  return FileCategory.other;
}

bool looksLikeVideoUrl(String url) {
  final u = url.toLowerCase();
  const hosts = [
    'youtube.com',
    'youtu.be',
    'youtube-nocookie.com',
    'facebook.com',
    'fb.watch',
    'twitter.com',
    'x.com',
    'instagram.com',
    'tiktok.com',
    'vimeo.com',
    'dailymotion.com',
    'twitch.tv',
    'soundcloud.com',
    'reddit.com',
    'bing.com',
    'streamable.com',
    'rumble.com',
    'bitchute.com',
    'odnoklassniki.ru',
    'vk.com',
  ];
  try {
    final host = Uri.parse(url).host.toLowerCase();
    return hosts.any((h) => host == h || host.endsWith('.$h'));
  } catch (_) {
    return hosts.any(u.contains);
  }
}
