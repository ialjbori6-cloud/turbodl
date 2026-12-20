import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/strings.dart';
import '../core/utils.dart';
import '../core/ytdlp_service.dart';
import 'strings_scope.dart';
import 'widgets.dart';

class _FormatOption {
  _FormatOption({
    required this.label,
    required this.spec,
    required this.needsFfmpeg,
    required this.isAudio,
    this.subtitle,
  });

  final String label;
  final String spec;
  final bool needsFfmpeg;
  final bool isAudio;
  final String? subtitle;
}

class VideoPage extends StatefulWidget {
  const VideoPage({super.key, this.pendingUrl});

  final ValueNotifier<String?>? pendingUrl;

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  final _urlCtrl = TextEditingController();
  bool _loading = false;
  double? _toolFrac; // yt-dlp install progress
  double? _ffmpegFrac;
  String? _error;
  VideoInfo? _info;
  String? _selectedSpec;
  bool _selectedNeedsFfmpeg = false;
  bool _ffmpegBusy = false;

  @override
  void initState() {
    super.initState();
    widget.pendingUrl?.addListener(_onPending);
  }

  void _onPending() {
    final url = sanitizeUrl(widget.pendingUrl?.value ?? '');
    if (url.isEmpty) return;
    _urlCtrl.text = url;
    _analyze();
  }

  @override
  void dispose() {
    widget.pendingUrl?.removeListener(_onPending);
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = sanitizeUrl(data?.text ?? '');
    if (text.isNotEmpty && mounted) {
      setState(() {
        _urlCtrl.text = text;
        _info = null;
        _error = null;
      });
    }
  }

  Future<void> _installTool() async {
    final ytdlp = context.read<YtDlpService>();
    setState(() {
      _error = null;
      _toolFrac = 0;
    });
    try {
      await ytdlp.ensureYtDlp(onProgress: (f) {
        if (mounted) setState(() => _toolFrac = f);
      });
    } catch (e) {
      if (mounted) {
        setState(() =>
            _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _toolFrac = null);
    }
  }

  Future<void> _analyze() async {
    final s = StringsScope.of(context);
    // Drop invisible RTL/zero-width marks before validating: a single RLM
    // makes Uri.tryParse fail and report "Invalid URL" for a good link.
    final url = sanitizeUrl(_urlCtrl.text);
    if (_urlCtrl.text != url) _urlCtrl.text = url;
    if (url.isEmpty) {
      setState(() {
        _error = s.pasteLinkFirst;
        _info = null;
      });
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      setState(() {
        _error = s.invalidUrl;
        _info = null;
      });
      return;
    }
    final ytdlp = context.read<YtDlpService>();
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
      _toolFrac = ytdlp.ytDlpInstalled ? null : 0;
    });
    try {
      if (!ytdlp.ytDlpInstalled) {
        await ytdlp.ensureYtDlp(onProgress: (f) {
          if (mounted) setState(() => _toolFrac = f);
        });
      }
      final info = await ytdlp.fetchInfo(url);
      if (!mounted) return;
      final options = _buildOptions(info);
      setState(() {
        _info = info;
        if (options.isNotEmpty) {
          _select(options.first);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = s.analyzeError(e));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _toolFrac = null;
        });
      }
    }
  }

  void _select(_FormatOption o) {
    setState(() {
      _selectedSpec = o.spec;
      _selectedNeedsFfmpeg = o.needsFfmpeg;
    });
  }

  List<_FormatOption> _buildOptions(VideoInfo info) {
    final s = StringsScope.of(context);
    final opts = <_FormatOption>[];
    final seenHeights = <int>{};

    // Progressive (video+audio in one file): no ffmpeg needed.
    final prog = info.formats
        .where((f) => f.isProgressive && f.height != null)
        .toList()
      ..sort((a, b) {
        final ha = a.height ?? 0, hb = b.height ?? 0;
        if (ha != hb) return hb - ha;
        return ((b.tbr ?? 0) - (a.tbr ?? 0)).round();
      });
    for (final f in prog) {
      final h = f.height!;
      if (seenHeights.contains(h)) continue;
      seenHeights.add(h);
      opts.add(_FormatOption(
        label: '${h}p',
        spec: f.id,
        needsFfmpeg: false,
        isAudio: false,
        subtitle: 'MP4 • ${f.ext ?? ''}',
      ));
    }

    // Video-only streams above the best progressive height need merging.
    final videoOnly = info.formats
        .where((f) => f.hasVideo && !f.hasAudio && f.height != null)
        .toList()
      ..sort((a, b) => (b.height ?? 0) - (a.height ?? 0));
    for (final f in videoOnly) {
      final h = f.height!;
      if (seenHeights.contains(h)) continue;
      if (opts.isNotEmpty && h <= seenHeights.reduce((a, b) => a > b ? a : b)) {
        continue;
      }
      seenHeights.add(h);
      opts.add(_FormatOption(
        label: '${h}p HD',
        spec: 'bv*[height<=$h]+ba/b[height<=$h]/b',
        needsFfmpeg: true,
        isAudio: false,
        subtitle: s.needsFfmpeg,
      ));
    }

    // Best possible quality.
    opts.add(_FormatOption(
      label: s.bestQuality,
      spec: 'bv*+ba/b',
      needsFfmpeg: true,
      isAudio: false,
      subtitle: s.needsFfmpeg,
    ));

    // Audio only.
    opts.add(_FormatOption(
      label: s.isAr ? 'صوت فقط (أفضل جودة)' : 'Audio only (best)',
      spec: 'ba',
      needsFfmpeg: false,
      isAudio: true,
    ));
    opts.add(_FormatOption(
      label: 'MP3',
      spec: 'ba|mp3',
      needsFfmpeg: true,
      isAudio: true,
      subtitle: s.needsFfmpeg,
    ));
    return opts;
  }

  Future<void> _startDownload() async {
    final s = StringsScope.of(context);
    final manager = context.read<DownloadManager>();
    final ytdlp = context.read<YtDlpService>();
    final info = _info;
    final spec = _selectedSpec;
    if (info == null || spec == null) return;

    if (_selectedNeedsFfmpeg && !ytdlp.ffmpegInstalled) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.ffmpegTool),
          content: Text(s.needsFfmpeg),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.installFfmpeg)),
          ],
        ),
      );
      if (go != true || !mounted) return;
      setState(() => _ffmpegBusy = true);
      try {
        await ytdlp.ensureFfmpeg(onProgress: (f) {
          if (mounted) setState(() => _ffmpegFrac = f);
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  '${s.error}: ${e.toString().replaceFirst('Exception: ', '')}')));
        }
        return;
      } finally {
        if (mounted) {
          setState(() {
            _ffmpegBusy = false;
            _ffmpegFrac = null;
          });
        }
      }
      if (!mounted || !ytdlp.ffmpegInstalled) return;
    }

    manager.addVideo(
      url: sanitizeUrl(_urlCtrl.text),
      formatSpec: spec,
      title: info.title,
      videoId: info.id,
    );
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${s.started}: ${info.title}')));
      setState(() {
        // Keep the URL so a failed download can be re-analyzed with Retry.
        _info = null;
        _selectedSpec = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final ytdlp = context.watch<YtDlpService>();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
      children: [
        PageHeader(
          title: s.navVideo,
          subtitle: s.isAr
              ? 'حلّل رابط يوتيوب أو أي موقع فيديو واختر الجودة للتحميل'
              : 'Analyze a YouTube or any video site link and pick a quality',
        ),

        // ---- URL input ----
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _urlCtrl,
                          decoration: InputDecoration(
                            labelText: s.navVideo,
                            hintText: s.videoPasteHint,
                            prefixIcon: const Icon(Icons.link_rounded),
                            suffixIcon: IconButton(
                              tooltip: s.paste,
                              icon: const Icon(Icons.content_paste_rounded),
                              onPressed: _paste,
                            ),
                          ),
                          onSubmitted: (_) => _analyze(),
                          // Editing the field invalidates whatever the card
                          // below is showing — otherwise a stale "Invalid
                          // URL" survives a fresh paste and looks like a
                          // rejection of the new link.
                          onChanged: (_) {
                            if (_error != null || _info != null) {
                              setState(() {
                                _error = null;
                                _info = null;
                                _selectedSpec = null;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _loading ? null : _analyze,
                        icon: _loading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.search_rounded),
                        label: Text(s.analyze),
                      ),
                    ],
                  ),
                  if (_toolFrac != null) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: _toolFrac),
                    const SizedBox(height: 6),
                    Text(
                      '${s.installing} ${(_toolFrac! * 100).toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 12, color: scheme.outline),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---- Unsupported platform ----
              if (!ytdlp.platformSupported)
                _infoCard(
                  icon: Icons.info_outline_rounded,
                  color: scheme.tertiary,
                  title: s.unsupportedLink,
                  body: s.isAr
                      ? 'تحميل الملفات المباشر يعمل بالكامل على هذا الجهاز، أما تحميل الفيديو من يوتيوب فيحتاج نسخة سطح المكتب (ويندوز/ماك/لينكس).'
                      : 'Direct file downloads work fully on this device. YouTube/video downloading requires the desktop version (Windows/macOS/Linux).',
                ),

              // ---- Tool install prompt ----
              if (ytdlp.platformSupported && !ytdlp.ytDlpInstalled && !_loading)
                Card(
                  child: ListTile(
                    leading: Icon(Icons.downloading_rounded,
                        color: scheme.primary),
                    title: Text(s.ytDlpMissing),
                    subtitle: Text(s.installYtDlpHint),
                    trailing: FilledButton(
                      onPressed: ytdlp.busy ? null : _installTool,
                      child: Text(s.installYtDlp),
                    ),
                  ),
                ),

              // ---- Loading ----
              if (_loading && _toolFrac == null)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),

              // ---- Error ----
              if (_error != null && !_loading)
                _infoCard(
                  icon: Icons.error_outline_rounded,
                  color: scheme.error,
                  title: s.error,
                  body: _error!,
                  action: TextButton.icon(
                    onPressed: _analyze,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(s.retry),
                  ),
                ),

              // ---- Video info ----
              if (_info != null) ...[
                _buildInfoCard(s, scheme),
                const SizedBox(height: 12),
                _buildFormatsCard(s, scheme),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
    Widget? action,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(body,
                      style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context)
                              .colorScheme
                              .outline)),
                  if (action != null) ...[
                    const SizedBox(height: 8),
                    action,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(Strings s, ColorScheme scheme) {
    final info = _info!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 148,
                height: 84,
                child: info.thumbnail != null
                    ? Image.network(
                        info.thumbnail!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _thumbFallback(scheme),
                        loadingBuilder: (ctx, child, progress) =>
                            progress == null
                                ? child
                                : Center(
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        value: progress
                                                    .expectedTotalBytes !=
                                                null
                                            ? progress
                                                    .cumulativeBytesLoaded /
                                                progress.expectedTotalBytes!
                                            : null),
                                  ),
                      )
                    : _thumbFallback(scheme),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.title.isEmpty ? s.unknown : info.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    children: [
                      if (info.duration != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.schedule_rounded,
                                size: 14, color: scheme.outline),
                            const SizedBox(width: 4),
                            Text(formatDuration(info.duration!, ar: s.isAr),
                                style: TextStyle(
                                    fontSize: 12, color: scheme.outline)),
                          ],
                        ),
                      Text('${info.formats.length} ${s.isAr ? 'صيغة' : 'formats'}',
                          style:
                              TextStyle(fontSize: 12, color: scheme.outline)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbFallback(ColorScheme scheme) => Container(
        color: scheme.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(Icons.movie_rounded, color: scheme.outline),
      );

  Widget _buildFormatsCard(Strings s, ColorScheme scheme) {
    final options = _buildOptions(_info!);
    if (options.isEmpty) {
      return _infoCard(
        icon: Icons.info_outline_rounded,
        color: scheme.tertiary,
        title: s.noFormats,
        body: '',
      );
    }

    final videoOpts = options.where((o) => !o.isAudio).toList();
    final audioOpts = options.where((o) => o.isAudio).toList();

    Widget optionTile(_FormatOption o) {
      final selected = _selectedSpec == o.spec;
      return ListTile(
        dense: true,
        onTap: () => _select(o),
        leading: Icon(
          selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_off_rounded,
          color: selected ? scheme.primary : scheme.outline,
          size: 22,
        ),
        title: Text(o.label,
            style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
        subtitle: o.subtitle != null
            ? Text(o.subtitle!,
                style: TextStyle(fontSize: 11, color: scheme.outline))
            : null,
        trailing: o.needsFfmpeg
            ? Icon(Icons.merge_rounded, size: 18, color: scheme.tertiary)
            : Icon(Icons.check_circle_rounded,
                size: 18, color: scheme.primary),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(s.pickFormat,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
            if (videoOpts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
                child: Text(s.videoFormats.toUpperCase(),
                    style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary)),
              ),
              for (final o in videoOpts) optionTile(o),
            ],
            if (audioOpts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
                child: Text(s.audioFormats.toUpperCase(),
                    style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary)),
              ),
              for (final o in audioOpts) optionTile(o),
            ],
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _ffmpegBusy ? null : _startDownload,
                  icon: _ffmpegBusy
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            value: _ffmpegFrac,
                          ),
                        )
                      : const Icon(Icons.download_rounded),
                  label: Text(_ffmpegBusy
                      ? '${s.installing} ${((_ffmpegFrac ?? 0) * 100).toStringAsFixed(0)}%'
                      : s.download),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
