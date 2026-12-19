import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/download_task.dart';
import '../core/settings_service.dart';
import '../core/utils.dart';
import 'strings_scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Which library view the downloads list shows.
enum LibraryFilter { all, inProgress, unfinished, finished }

/// Optional file-type category filter (sidebar "CATEGORIES").
enum CatFilter { none, video, music, documents, programs, compressed, images, other }

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.filter,
    required this.category,
    required this.onFilter,
    required this.onCategory,
  });

  final LibraryFilter filter;
  final CatFilter category;
  final ValueChanged<LibraryFilter> onFilter;
  final ValueChanged<CatFilter> onCategory;

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final manager = context.watch<DownloadManager>();
    final settings = context.watch<SettingsService>();
    final scheme = Theme.of(context).colorScheme;
    final tasks = manager.tasks;

    int byState(TaskState st) => tasks.where((t) => t.state == st).length;
    final counts = {
      LibraryFilter.all: tasks.length,
      LibraryFilter.inProgress:
          byState(TaskState.running) + byState(TaskState.queued),
      LibraryFilter.unfinished:
          byState(TaskState.running) +
              byState(TaskState.queued) +
              byState(TaskState.paused) +
              byState(TaskState.failed),
      LibraryFilter.finished: byState(TaskState.completed),
    };

    final catCounts = <CatFilter, int>{};
    for (final t in tasks) {
      final c = _categoryOf(t);
      catCounts[c] = (catCounts[c] ?? 0) + 1;
    }

    final speed = manager.totalSpeed;
    var downloadedTotal = 0;
    for (final t in tasks) {
      if (t.state == TaskState.completed && t.totalBytes > 0) {
        downloadedTotal += t.totalBytes;
      } else {
        downloadedTotal += t.downloaded;
      }
    }

    final isDesktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;

    return Container(
      width: 240,
      color: scheme.surfaceContainerLowest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
        children: [
          // ---- Brand ----
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: kGradientOrange,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: kAccentDeep.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.file_download_rounded,
                      color: kOnAccent, size: 24),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                            height: 1.1,
                          ),
                          children: [
                            const TextSpan(text: 'Turbo'),
                            const TextSpan(
                                text: 'DL',
                                style: TextStyle(color: kAccent)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ---- Library ----
          SectionLabel(s.librarySection),
          _SideItem(
            icon: Icons.grid_view_rounded,
            label: s.filterAll,
            count: counts[LibraryFilter.all] ?? 0,
            selected: filter == LibraryFilter.all && category == CatFilter.none,
            onTap: () {
              onCategory(CatFilter.none);
              onFilter(LibraryFilter.all);
            },
          ),
          _SideItem(
            icon: Icons.bolt_rounded,
            label: s.filterInProgress,
            count: counts[LibraryFilter.inProgress] ?? 0,
            selected: filter == LibraryFilter.inProgress && category == CatFilter.none,
            onTap: () {
              onCategory(CatFilter.none);
              onFilter(LibraryFilter.inProgress);
            },
          ),
          _SideItem(
            icon: Icons.schedule_rounded,
            label: s.filterUnfinished,
            count: counts[LibraryFilter.unfinished] ?? 0,
            selected: filter == LibraryFilter.unfinished && category == CatFilter.none,
            onTap: () {
              onCategory(CatFilter.none);
              onFilter(LibraryFilter.unfinished);
            },
          ),
          _SideItem(
            icon: Icons.check_rounded,
            label: s.filterFinished,
            count: counts[LibraryFilter.finished] ?? 0,
            selected: filter == LibraryFilter.finished && category == CatFilter.none,
            onTap: () {
              onCategory(CatFilter.none);
              onFilter(LibraryFilter.finished);
            },
          ),

          // ---- Categories ----
          SectionLabel(s.categoriesSection),
          _SideItem(
            icon: Icons.videocam_rounded,
            label: s.catVideo,
            count: catCounts[CatFilter.video] ?? 0,
            selected: category == CatFilter.video,
            onTap: () => _toggleCat(CatFilter.video),
          ),
          _SideItem(
            icon: Icons.music_note_rounded,
            label: s.catMusic,
            count: catCounts[CatFilter.music] ?? 0,
            selected: category == CatFilter.music,
            onTap: () => _toggleCat(CatFilter.music),
          ),
          _SideItem(
            icon: Icons.description_rounded,
            label: s.catDocuments,
            count: catCounts[CatFilter.documents] ?? 0,
            selected: category == CatFilter.documents,
            onTap: () => _toggleCat(CatFilter.documents),
          ),
          _SideItem(
            icon: Icons.apps_rounded,
            label: s.catPrograms,
            count: catCounts[CatFilter.programs] ?? 0,
            selected: category == CatFilter.programs,
            onTap: () => _toggleCat(CatFilter.programs),
          ),
          _SideItem(
            icon: Icons.folder_zip_rounded,
            label: s.catCompressed,
            count: catCounts[CatFilter.compressed] ?? 0,
            selected: category == CatFilter.compressed,
            onTap: () => _toggleCat(CatFilter.compressed),
          ),
          _SideItem(
            icon: Icons.image_rounded,
            label: s.catImages,
            count: catCounts[CatFilter.images] ?? 0,
            selected: category == CatFilter.images,
            onTap: () => _toggleCat(CatFilter.images),
          ),
          _SideItem(
            icon: Icons.folder_rounded,
            label: s.catOther,
            count: catCounts[CatFilter.other] ?? 0,
            selected: category == CatFilter.other,
            onTap: () => _toggleCat(CatFilter.other),
          ),

          const SizedBox(height: 16),

          // ---- Live throughput ----
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.liveThroughput,
                        style: TextStyle(
                            fontSize: 11, color: scheme.outline),
                      ),
                    ),
                    Text(
                      formatSpeed(speed, ar: s.isAr),
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: kAccent),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: SizedBox(
                    height: 3,
                    child: LinearProgressIndicator(
                      value: speed > 0 ? (speed / (5 * 1024 * 1024)).clamp(0.0, 1.0) : 0,
                      minHeight: 3,
                      backgroundColor: scheme.outlineVariant,
                      color: kAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        speed > 0
                            ? '${manager.activeCount} ${s.activeWord}'
                            : s.idle,
                        style: TextStyle(
                            fontSize: 11, color: scheme.outline),
                      ),
                    ),
                    Text(
                      '${formatBytes(downloadedTotal, ar: s.isAr)} ${s.downloadedWord}',
                      style: TextStyle(
                          fontSize: 11, color: scheme.outline),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ---- Save location ----
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isDesktop ? () => _openFolder(settings.downloadDir) : null,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(Icons.folder_open_rounded,
                      size: 18, color: scheme.outline),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.saveLocation,
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                            color: scheme.outline,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            _shortPath(settings.downloadDir),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                            style: TextStyle(
                                fontSize: 11.5, color: scheme.outline),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleCat(CatFilter c) => onCategory(category == c ? CatFilter.none : c);

  CatFilter _categoryOf(DownloadTask t) {
    if (t.kind == TaskKind.video) return CatFilter.video;
    final name = t.fileName.isNotEmpty ? t.fileName : t.displayFileName;
    switch (categorizeFileName(name)) {
      case FileCategory.video:
        return CatFilter.video;
      case FileCategory.music:
        return CatFilter.music;
      case FileCategory.documents:
        return CatFilter.documents;
      case FileCategory.programs:
        return CatFilter.programs;
      case FileCategory.compressed:
        return CatFilter.compressed;
      case FileCategory.images:
        return CatFilter.images;
      case FileCategory.other:
        return CatFilter.other;
    }
  }

  static String _shortPath(String path) {
    if (path.length <= 36) return path;
    return '...${path.substring(path.length - 33)}';
  }

  static void _openFolder(String dir) {
    try {
      if (Platform.isWindows) {
        Process.run('explorer.exe', [dir]);
      } else if (Platform.isMacOS) {
        Process.run('open', [dir]);
      } else {
        Process.run('xdg-open', [dir]);
      }
    } catch (_) {}
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? kAccent.withValues(alpha: 0.13)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? kAccent.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(icon,
                  size: 18,
                  color: selected ? kAccent : scheme.outline),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? scheme.onSurface : scheme.outline,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              CountBadge(count: count, selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}
