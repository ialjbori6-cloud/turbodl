import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/download_task.dart';
import '../core/strings.dart';
import '../core/utils.dart';
import 'download_tile.dart';
import 'sidebar.dart';
import 'strings_scope.dart';
import 'theme.dart';
import 'widgets.dart';

class DownloadsPage extends StatefulWidget {
  const DownloadsPage({
    super.key,
    required this.filter,
    required this.category,
    required this.onFilter,
    required this.onCategory,
    required this.onOpenVideo,
    required this.onOpenSettings,
    required this.onAdd,
    required this.onPaste,
    required this.onVideoDropped,
  });

  final LibraryFilter filter;
  final CatFilter category;
  final ValueChanged<LibraryFilter> onFilter;
  final ValueChanged<CatFilter> onCategory;
  final VoidCallback onOpenVideo;
  final VoidCallback onOpenSettings;
  final VoidCallback onAdd;
  final VoidCallback onPaste;
  final ValueChanged<String> onVideoDropped;

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  final _search = TextEditingController();
  bool _dragOver = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matchesState(DownloadTask t) {
    switch (widget.filter) {
      case LibraryFilter.all:
        return true;
      case LibraryFilter.inProgress:
        return t.state == TaskState.running || t.state == TaskState.queued;
      case LibraryFilter.unfinished:
        return t.state == TaskState.running ||
            t.state == TaskState.queued ||
            t.state == TaskState.paused ||
            t.state == TaskState.failed;
      case LibraryFilter.finished:
        return t.state == TaskState.completed;
    }
  }

  bool _matchesCategory(DownloadTask t) {
    if (widget.category == CatFilter.none) return true;
    if (t.kind == TaskKind.video) return widget.category == CatFilter.video;
    final name = t.fileName.isNotEmpty ? t.fileName : t.displayFileName;
    return switch (categorizeFileName(name)) {
      FileCategory.video => widget.category == CatFilter.video,
      FileCategory.music => widget.category == CatFilter.music,
      FileCategory.documents => widget.category == CatFilter.documents,
      FileCategory.programs => widget.category == CatFilter.programs,
      FileCategory.compressed => widget.category == CatFilter.compressed,
      FileCategory.images => widget.category == CatFilter.images,
      FileCategory.other => widget.category == CatFilter.other,
    };
  }

  String? _extractUrl(Object? data) {
    String? text;
    if (data is String) {
      text = data;
    } else if (data is List) {
      for (final e in data) {
        if (e is String) {
          text = e;
          break;
        }
      }
    } else if (data != null) {
      try {
        final v = (data as dynamic).data;
        if (v is String) {
          text = v;
        } else if (v is List && v.isNotEmpty && v.first is String) {
          text = v.first as String;
        }
      } catch (_) {}
    }
    if (text == null || text.isEmpty) return null;
    final token = text.trim().split(RegExp(r'\s+')).first;
    if (token.startsWith('http://') || token.startsWith('https://')) {
      return token;
    }
    return null;
  }

  void _acceptDrop(Object? data) {
    final url = _extractUrl(data);
    if (url == null) return;
    final s = StringsScope.of(context);
    if (looksLikeVideoUrl(url)) {
      widget.onVideoDropped(url);
    } else {
      context.read<DownloadManager>().addDirect(url: url);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${s.started}: ${hostOf(url)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final manager = context.watch<DownloadManager>();
    final scheme = Theme.of(context).colorScheme;
    final tasks = manager.tasks;

    final query = _search.text.trim().toLowerCase();
    final visible = tasks.where((t) {
      if (!_matchesState(t)) return false;
      if (!_matchesCategory(t)) return false;
      if (query.isEmpty) return true;
      return t.displayFileName.toLowerCase().contains(query) ||
          t.url.toLowerCase().contains(query);
    }).toList();

    final active = tasks.where((t) => t.state == TaskState.running).length;
    final queued = tasks.where((t) => t.state == TaskState.queued).length;
    final completed = tasks.where((t) => t.state == TaskState.completed).length;
    var totalDownloaded = 0;
    for (final t in tasks) {
      if (t.state == TaskState.completed && t.totalBytes > 0) {
        totalDownloaded += t.totalBytes;
      } else {
        totalDownloaded += t.downloaded;
      }
    }

    // Overall progress of running, size-known downloads (stats bar fill).
    var knownTotal = 0;
    var knownDone = 0;
    for (final t in tasks) {
      if (t.state == TaskState.running && t.totalBytes > 0) {
        knownTotal += t.totalBytes;
        knownDone += t.downloaded;
      }
    }
    final overall = knownTotal > 0 ? (knownDone / knownTotal).clamp(0.0, 1.0) : 0.0;

    final title = widget.category != CatFilter.none
        ? _categoryLabel(s, widget.category)
        : switch (widget.filter) {
            LibraryFilter.all => s.filterAll,
            LibraryFilter.inProgress => s.filterInProgress,
            LibraryFilter.unfinished => s.filterUnfinished,
            LibraryFilter.finished => s.filterFinished,
          };

    final subtitle = tasks.isEmpty
        ? s.nothingHere
        : '${s.downloadsCount(visible.length)}'
            '${active > 0 ? ' · $active ${s.activeWord}' : ''}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ---------------- Top bar ----------------
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5, color: scheme.outline),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                fit: FlexFit.loose,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: SizedBox(
                    height: 42,
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: s.searchHint,
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: s.navVideo,
                      icon: const Icon(Icons.videocam_rounded),
                      onPressed: widget.onOpenVideo,
                    ),
                    IconButton(
                      tooltip: s.paste,
                      icon: const Icon(Icons.content_paste_go_rounded),
                      onPressed: widget.onPaste,
                    ),
                    const SizedBox(width: 4),
                    OutlinedButton.icon(
                      onPressed:
                          manager.activeCount > 0 || queued > 0
                              ? () => manager.pauseAll()
                              : null,
                      icon: const Icon(Icons.pause_rounded, size: 18),
                      label: Text(s.pauseAll),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: s.clearCompleted,
                      icon: const Icon(Icons.delete_sweep_rounded),
                      onPressed: tasks.isEmpty
                          ? null
                          : () => manager.clearFinished(),
                    ),
                    IconButton(
                      tooltip: s.navSettings,
                      icon: const Icon(Icons.settings_rounded),
                      onPressed: widget.onOpenSettings,
                    ),
                    const SizedBox(width: 6),
                    GradientButton(
                      onPressed: widget.onAdd,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text(s.newDownload),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ---------------- Stats card ----------------
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: LayoutBuilder(
              builder: (context, c) {
                final narrow = c.maxWidth < 720;
                final speedBlock = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.totalTransferSpeed.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w800,
                        color: scheme.outline,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          formatSpeed(manager.totalSpeed, ar: s.isAr),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: active > 0
                                ? kAccent.withValues(alpha: 0.16)
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            active > 0 ? s.activeWord : s.idle,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: active > 0 ? kAccent : scheme.outline,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: SizedBox(
                        height: 4,
                        width: double.infinity,
                        child: LinearProgressIndicator(
                          value: overall,
                          minHeight: 4,
                          backgroundColor: scheme.outlineVariant,
                          color: kAccent,
                        ),
                      ),
                    ),
                  ],
                );

                final stats = Wrap(
                  spacing: 26,
                  runSpacing: 12,
                  children: [
                    _Stat(label: s.statActive, value: '$active', highlight: active > 0),
                    _Stat(label: s.statQueued, value: '$queued'),
                    _Stat(label: s.statCompleted, value: '$completed'),
                    _Stat(
                      label: s.statDownloaded,
                      value: formatBytes(totalDownloaded, ar: s.isAr),
                    ),
                  ],
                );

                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      speedBlock,
                      const SizedBox(height: 18),
                      stats,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: speedBlock),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: stats,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),

        const SizedBox(height: 16),

        // ---------------- Content ----------------
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: DragTarget<Object>(
              onWillAcceptWithDetails: (details) {
                final ok = _extractUrl(details.data) != null;
                if (ok != _dragOver) setState(() => _dragOver = ok);
                return ok;
              },
              onLeave: (_) {
                if (_dragOver) setState(() => _dragOver = false);
              },
              onAcceptWithDetails: (details) {
                setState(() => _dragOver = false);
                _acceptDrop(details.data);
              },
              builder: (context, candidates, rejected) {
                final highlight = candidates.isNotEmpty || _dragOver;
                return Container(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: highlight ? kAccent : scheme.outlineVariant,
                      width: highlight ? 1.6 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: visible.isEmpty
                      ? _EmptyState(
                          hasAnyTask: tasks.isNotEmpty,
                          onAdd: widget.onAdd,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(10),
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) => DownloadTile(task: visible[i]),
                        ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  String _categoryLabel(Strings s, CatFilter c) => switch (c) {
        CatFilter.video => s.catVideo,
        CatFilter.music => s.catMusic,
        CatFilter.documents => s.catDocuments,
        CatFilter.programs => s.catPrograms,
        CatFilter.compressed => s.catCompressed,
        CatFilter.images => s.catImages,
        CatFilter.other => s.catOther,
        CatFilter.none => s.filterAll,
      };
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.3,
            fontWeight: FontWeight.w800,
            color: scheme.outline,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: highlight ? kAccent : scheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasAnyTask, required this.onAdd});

  final bool hasAnyTask;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DashedCircle(
              size: 116,
              color: kAccent.withValues(alpha: 0.55),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: kAccent.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: kAccent.withValues(alpha: 0.25),
                      blurRadius: 36,
                    ),
                  ],
                ),
                child: const Icon(Icons.file_download_rounded,
                    size: 40, color: kAccent),
              ),
            ),
            const SizedBox(height: 26),
            Text(
              hasAnyTask ? s.noResults : s.emptyQueueTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Text(
                hasAnyTask ? s.noResultsHint : s.emptyQueueHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: scheme.outline,
                ),
              ),
            ),
            const SizedBox(height: 24),
            GradientButton(
              onPressed: onAdd,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text(hasAnyTask ? s.addDownload : s.addFirstDownload),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.emptyFootnote,
              style: TextStyle(fontSize: 12, color: scheme.outline),
            ),
          ],
        ),
      ),
    );
  }
}
