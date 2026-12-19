import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/settings_service.dart';
import '../core/ytdlp_service.dart';
import 'strings_scope.dart';
import 'widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  double? _toolFrac;
  double? _ffmpegFrac;

  static const _version = '1.0.0';

  Future<void> _pickDir(SettingsService s) async {
    final picked = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select download folder',
      initialDirectory: s.downloadDir,
    );
    if (picked != null) s.setDownloadDir(picked);
  }

  Future<void> _installYtDlp(YtDlpService ytdlp) async {
    try {
      await ytdlp.ensureYtDlp(onProgress: (f) {
        if (mounted) setState(() => _toolFrac = f);
      });
    } catch (e) {
      if (mounted) _snack('${StringsScope.of(context).error}: $e');
    } finally {
      if (mounted) setState(() => _toolFrac = null);
    }
  }

  Future<void> _installFfmpeg(YtDlpService ytdlp) async {
    try {
      await ytdlp.ensureFfmpeg(onProgress: (f) {
        if (mounted) setState(() => _ffmpegFrac = f);
      });
    } catch (e) {
      if (mounted) _snack('${StringsScope.of(context).error}: $e');
    } finally {
      if (mounted) setState(() => _ffmpegFrac = null);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final settings = context.watch<SettingsService>();
    final ytdlp = context.watch<YtDlpService>();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        PageHeader(
          title: s.navSettings,
          subtitle: s.isAr
              ? 'المظهر واللغة وأدوات تحميل الفيديو'
              : 'Appearance, language and video download tools',
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 14),
        ),

        // ---------------- General ----------------
        _sectionTitle(s.general),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.folder_rounded, color: scheme.primary),
                title: Text(s.downloadFolder),
                subtitle: Text(settings.downloadDir,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: TextButton(
                  onPressed: () => _pickDir(settings),
                  child: Text(s.changeFolder),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(s.maxConcurrent,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))),
                        Text('${settings.maxConcurrent}',
                            style: TextStyle(color: scheme.primary)),
                      ],
                    ),
                    Slider(
                      value: settings.maxConcurrent.toDouble(),
                      min: 1,
                      max: 8,
                      divisions: 7,
                      onChanged: (v) =>
                          settings.setMaxConcurrent(v.round()),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(s.segmentsPerDownload,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))),
                        Text('${settings.segments}',
                            style: TextStyle(color: scheme.primary)),
                      ],
                    ),
                    Slider(
                      value: settings.segments.toDouble(),
                      min: 1,
                      max: 16,
                      divisions: 15,
                      onChanged: (v) => settings.setSegments(v.round()),
                    ),
                  ],
                ),
              ),
              ListTile(
                dense: true,
                title: Text(s.speedLimit,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: DropdownButton<int>(
                  value: _limitValue(settings.speedLimitKb),
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(value: 0, child: Text(s.unlimited)),
                    DropdownMenuItem(value: 512, child: const Text('512 KB/s')),
                    DropdownMenuItem(value: 1024, child: const Text('1 MB/s')),
                    DropdownMenuItem(value: 2048, child: const Text('2 MB/s')),
                    DropdownMenuItem(value: 5120, child: const Text('5 MB/s')),
                    DropdownMenuItem(value: 10240, child: const Text('10 MB/s')),
                  ],
                  onChanged: (v) {
                    if (v != null) settings.setSpeedLimitKb(v);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    s.isAr
                        ? 'يُطبق على التحميلات الجديدة من نوع الملفات المباشرة'
                        : 'Applies to new direct file downloads',
                    style: TextStyle(fontSize: 11, color: scheme.outline),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ---------------- Tools ----------------
        _sectionTitle(s.tools),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.video_library_rounded,
                    color: scheme.primary),
                title: Text(s.ytDlpTool),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          ytdlp.ytDlpInstalled
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 14,
                          color: ytdlp.ytDlpInstalled
                              ? scheme.primary
                              : scheme.outline,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          ytdlp.ytDlpInstalled
                              ? s.installed
                              : s.notInstalled,
                          style: TextStyle(
                              fontSize: 12, color: scheme.outline),
                        ),
                      ],
                    ),
                    if (_toolFrac != null) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: _toolFrac),
                      Text(
                        '${s.installing} ${(_toolFrac! * 100).toStringAsFixed(0)}%',
                        style:
                            TextStyle(fontSize: 11, color: scheme.outline),
                      ),
                    ],
                  ],
                ),
                trailing: ytdlp.platformSupported
                    ? (ytdlp.ytDlpInstalled
                        ? IconButton(
                            tooltip: s.update,
                            icon: const Icon(Icons.refresh_rounded),
                            onPressed: ytdlp.busy || _toolFrac != null
                                ? null
                                : () async {
                                    // Force re-download (update).
                                    try {
                                      final p = await ytdlp.ytDlpPath();
                                      await _deleteQuiet(p);
                                    } catch (_) {}
                                    await _installYtDlp(ytdlp);
                                  },
                          )
                        : FilledButton(
                            onPressed: ytdlp.busy || _toolFrac != null
                                ? null
                                : () => _installYtDlp(ytdlp),
                            child: Text(s.install),
                          ))
                    : null,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.merge_rounded, color: scheme.tertiary),
                title: Text(s.ffmpegTool),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          ytdlp.ffmpegInstalled
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 14,
                          color: ytdlp.ffmpegInstalled
                              ? scheme.primary
                              : scheme.outline,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          ytdlp.ffmpegInstalled
                              ? s.installed
                              : s.notInstalled,
                          style: TextStyle(
                              fontSize: 12, color: scheme.outline),
                        ),
                      ],
                    ),
                    if (_ffmpegFrac != null) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: _ffmpegFrac),
                      Text(
                        '${s.installing} ${(_ffmpegFrac! * 100).toStringAsFixed(0)}%',
                        style:
                            TextStyle(fontSize: 11, color: scheme.outline),
                      ),
                    ],
                  ],
                ),
                trailing: ytdlp.platformSupported && !ytdlp.ffmpegInstalled
                    ? FilledButton(
                        onPressed: ytdlp.busy || _ffmpegFrac != null
                            ? null
                            : () => _installFfmpeg(ytdlp),
                        child: Text(s.install),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ---------------- Appearance ----------------
        _sectionTitle(s.theme),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.translate_rounded, color: scheme.primary),
                title: Text(s.language),
                trailing: DropdownButton<String>(
                  value: settings.localeCode,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(
                        value: 'system', child: Text(s.systemLang)),
                    DropdownMenuItem(
                        value: 'en', child: Text(s.english)),
                    DropdownMenuItem(
                        value: 'ar', child: Text(s.arabic)),
                  ],
                  onChanged: (v) {
                    if (v != null) settings.setLocaleCode(v);
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading:
                    Icon(Icons.palette_rounded, color: scheme.primary),
                title: Text(s.theme),
                trailing: DropdownButton<String>(
                  value: settings.themeMode,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(
                        value: 'system', child: Text(s.themeSystem)),
                    DropdownMenuItem(
                        value: 'light', child: Text(s.themeLight)),
                    DropdownMenuItem(
                        value: 'dark', child: Text(s.themeDark)),
                  ],
                  onChanged: (v) {
                    if (v != null) settings.setThemeMode(v);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ---------------- About ----------------
        _sectionTitle(s.about),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.cloud_download_rounded,
                        color: scheme.primary, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.appName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16)),
                          Text('${s.version} $_version',
                              style: TextStyle(
                                  fontSize: 12, color: scheme.outline)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(s.tagline,
                    style: TextStyle(fontSize: 13, color: scheme.outline)),
                const SizedBox(height: 12),
                Text(
                  s.disclaimer,
                  style: TextStyle(fontSize: 12, color: scheme.outline),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  int _limitValue(int kb) {
    const allowed = [0, 512, 1024, 2048, 5120, 10240];
    if (allowed.contains(kb)) return kb;
    // Snap to nearest supported value for the dropdown.
    var best = allowed.first;
    var bestDiff = (kb - best).abs();
    for (final v in allowed) {
      final d = (kb - v).abs();
      if (d < bestDiff) {
        best = v;
        bestDiff = d;
      }
    }
    return best;
  }

  Future<void> _deleteQuiet(String path) async {
    final f = File(path);
    if (f.existsSync()) {
      try {
        f.deleteSync();
      } catch (_) {}
    }
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 6),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
}
