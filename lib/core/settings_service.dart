import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  SettingsService({
    required this.downloadDir,
    required this.maxConcurrent,
    required this.segments,
    required this.speedLimitKb,
    required this.localeCode,
    required this.themeMode,
  });

  String downloadDir;
  int maxConcurrent; // 1..8
  int segments; // 1..16
  int speedLimitKb; // KB/s per task, 0 = unlimited
  String localeCode; // 'system' | 'en' | 'ar'
  String themeMode; // 'system' | 'light' | 'dark'

  static const _kDir = 'downloadDir';
  static const _kMax = 'maxConcurrent';
  static const _kSeg = 'segments';
  static const _kLimit = 'speedLimitKb';
  static const _kLocale = 'localeCode';
  static const _kTheme = 'themeMode';

  static Future<String> defaultDownloadDir() async {
    try {
      if (Platform.isAndroid) {
        // App-specific external dir: no permission needed.
        final ext = await getExternalStorageDirectory();
        if (ext != null) return ext.path;
      } else if (Platform.isWindows) {
        final profile = Platform.environment['USERPROFILE'];
        if (profile != null) return '$profile\\Downloads';
      } else {
        final home = Platform.environment['HOME'];
        if (home != null) return '$home/Downloads';
      }
    } catch (_) {}
    final docs = await getApplicationDocumentsDirectory();
    return '${docs.path}${Platform.pathSeparator}Downloads';
  }

  static Future<SettingsService> load() async {
    final prefs = await SharedPreferences.getInstance();
    final dir = prefs.getString(_kDir) ?? await defaultDownloadDir();
    return SettingsService(
      downloadDir: dir,
      maxConcurrent: (prefs.getInt(_kMax) ?? 3).clamp(1, 8),
      segments: (prefs.getInt(_kSeg) ?? 8).clamp(1, 16),
      speedLimitKb: (prefs.getInt(_kLimit) ?? 0).clamp(0, 100 * 1024),
      localeCode: prefs.getString(_kLocale) ?? 'system',
      themeMode: prefs.getString(_kTheme) ?? 'system',
    );
  }

  void _save() {
    SharedPreferences.getInstance().then((p) {
      p.setString(_kDir, downloadDir);
      p.setInt(_kMax, maxConcurrent);
      p.setInt(_kSeg, segments);
      p.setInt(_kLimit, speedLimitKb);
      p.setString(_kLocale, localeCode);
      p.setString(_kTheme, themeMode);
    }).catchError((_) {});
  }

  void setDownloadDir(String v) {
    downloadDir = v;
    notifyListeners();
    _save();
  }

  void setMaxConcurrent(int v) {
    maxConcurrent = v.clamp(1, 8);
    notifyListeners();
    _save();
  }

  void setSegments(int v) {
    segments = v.clamp(1, 16);
    notifyListeners();
    _save();
  }

  void setSpeedLimitKb(int v) {
    speedLimitKb = v.clamp(0, 100 * 1024);
    notifyListeners();
    _save();
  }

  void setLocaleCode(String v) {
    localeCode = v;
    notifyListeners();
    _save();
  }

  void setThemeMode(String v) {
    themeMode = v;
    notifyListeners();
    _save();
  }

  int get speedLimitBytes =>
      speedLimitKb <= 0 ? 0 : speedLimitKb * 1024;
}
