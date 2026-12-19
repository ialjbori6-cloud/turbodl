import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/download_task.dart';
import '../core/strings.dart';
import '../core/utils.dart';
import 'strings_scope.dart';
import 'theme.dart';

class DownloadTile extends StatelessWidget {
  const DownloadTile({super.key, required this.task});

  final DownloadTask task;

  bool get _isDesktop =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final manager = context.watch<DownloadManager>();
    final scheme = Theme.of(context).colorScheme;
    final t = task;

    final progress = t.progress;
    final stateText = _stateText(t, s);
    final color = _stateColor(t, scheme);

    final (tint, iconColor, icon) = _iconStyle(t, scheme, color);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.displayFileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress >= 0 ? progress : null,
                    minHeight: 6,
                    backgroundColor: scheme.surfaceContainerHighest,
                    color: color,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 3,
                  children: [
                    Text(stateText,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: color)),
                    if (t.totalBytes > 0)
                      Text(
                        '${formatBytes(t.downloaded, ar: s.isAr)} / ${formatBytes(t.totalBytes, ar: s.isAr)}',
                        style: _metaStyle(scheme),
                      ),
                    if (t.state == TaskState.running)
                      Text(formatSpeed(t.speed, ar: s.isAr),
                          style: _metaStyle(scheme)),
                    if (t.state == TaskState.running && t.etaSeconds > 0)
                      Text(
                        'ETA ${formatEta(t.etaSeconds, ar: s.isAr)}',
                        style: _metaStyle(scheme),
                      ),
                    if (t.kind == TaskKind.direct && t.totalBytes <= 0)
                      Text(hostOf(t.url), style: _metaStyle(scheme)),
                  ],
                ),
                if (t.state == TaskState.failed && t.error != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    s.taskError(t.error!),
                    style: TextStyle(fontSize: 12, color: scheme.error),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (t.state == TaskState.running ||
                  t.state == TaskState.queued)
                IconButton(
                  tooltip: s.actionPause,
                  icon: const Icon(Icons.pause_rounded),
                  onPressed: () => manager.pauseTask(t),
                ),
              if (t.state == TaskState.paused ||
                  t.state == TaskState.failed)
                IconButton(
                  tooltip: t.state == TaskState.failed
                      ? s.retry
                      : s.actionResume,
                  icon: const Icon(Icons.play_arrow_rounded),
                  onPressed: () => manager.resumeTask(t),
                ),
              PopupMenuButton<_MenuAction>(
                tooltip: 'Menu',
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (a) => _handleAction(a, context, manager, s),
                itemBuilder: (_) => _menuItems(context, t, s),
              ),
            ],
          ),
        ],
      ),
    );
  }

  (Color, Color, IconData) _iconStyle(
      DownloadTask t, ColorScheme scheme, Color stateColor) {
    switch (t.state) {
      case TaskState.completed:
        return (kGreen.withValues(alpha: 0.16), kGreen,
            Icons.check_rounded);
      case TaskState.failed:
        return (scheme.error.withValues(alpha: 0.16), scheme.error,
            Icons.error_outline_rounded);
      case TaskState.running:
        return (kAccent.withValues(alpha: 0.16), kAccent,
            t.kind == TaskKind.video
                ? Icons.videocam_rounded
                : Icons.file_download_rounded);
      case TaskState.paused:
        return (kAccentSoft.withValues(alpha: 0.16), kAccentSoft,
            Icons.pause_rounded);
      case TaskState.queued:
      case TaskState.canceled:
        final isVideo = t.kind == TaskKind.video;
        return (
          scheme.surfaceContainerHighest,
          isVideo ? kAccent : scheme.outline,
          isVideo ? Icons.videocam_rounded : Icons.insert_drive_file_rounded,
        );
    }
  }

  TextStyle _metaStyle(ColorScheme scheme) => TextStyle(
        fontSize: 12,
        color: scheme.outline,
      );

  String _stateText(DownloadTask t, Strings s) {
    switch (t.state) {
      case TaskState.queued:
        return s.stateQueued;
      case TaskState.running:
        if (t.kind == TaskKind.video && t.ytdlpPercent >= 0) {
          return '${s.stateRunning} ${t.ytdlpPercent.toStringAsFixed(1)}%';
        }
        return s.stateRunning;
      case TaskState.paused:
        return s.statePaused;
      case TaskState.completed:
        return s.stateCompleted;
      case TaskState.failed:
        return s.stateFailed;
      case TaskState.canceled:
        return s.stateCanceled;
    }
  }

  Color _stateColor(DownloadTask t, ColorScheme scheme) {
    switch (t.state) {
      case TaskState.running:
        return kAccent;
      case TaskState.completed:
        return kGreen;
      case TaskState.failed:
        return scheme.error;
      case TaskState.paused:
        return kAccentSoft;
      case TaskState.queued:
      case TaskState.canceled:
        return scheme.outline;
    }
  }

  List<PopupMenuEntry<_MenuAction>> _menuItems(
      BuildContext context, DownloadTask t, Strings s) {
    final items = <PopupMenuEntry<_MenuAction>>[];
    if (t.state == TaskState.running || t.state == TaskState.queued) {
      items.add(PopupMenuItem(
          value: _MenuAction.pause,
          child: ListTile(
              leading: const Icon(Icons.pause_rounded),
              title: Text(s.actionPause))));
    }
    if (t.state == TaskState.paused || t.state == TaskState.failed) {
      items.add(PopupMenuItem(
          value: _MenuAction.resume,
          child: ListTile(
              leading: const Icon(Icons.play_arrow_rounded),
              title: Text(t.state == TaskState.failed
                  ? s.retry
                  : s.actionResume))));
    }
    if (t.state == TaskState.completed && _isDesktop) {
      items.add(PopupMenuItem(
          value: _MenuAction.openFile,
          child: ListTile(
              leading: const Icon(Icons.open_in_new_rounded),
              title: Text(s.actionOpenFile))));
    }
    if (_isDesktop && t.state != TaskState.running) {
      items.add(PopupMenuItem(
          value: _MenuAction.openFolder,
          child: ListTile(
              leading: const Icon(Icons.folder_open_rounded),
              title: Text(s.actionOpenFolder))));
    }
    items.add(PopupMenuItem(
        value: _MenuAction.copy,
        child: ListTile(
            leading: const Icon(Icons.link_rounded),
            title: Text(s.actionCopyLink))));
    items.add(const PopupMenuDivider());
    items.add(PopupMenuItem(
        value: _MenuAction.remove,
        child: ListTile(
            leading: Icon(Icons.delete_outline_rounded,
                color: Theme.of(context).colorScheme.error),
            title: Text(s.remove))));
    return items;
  }

  void _handleAction(_MenuAction a, BuildContext context,
      DownloadManager manager, Strings s) {
    final t = task;
    switch (a) {
      case _MenuAction.pause:
        manager.pauseTask(t);
      case _MenuAction.resume:
        manager.resumeTask(t);
      case _MenuAction.openFile:
        _openFile(t);
      case _MenuAction.openFolder:
        _openFolder(t.saveDir, select: t.fileName);
      case _MenuAction.copy:
        Clipboard.setData(ClipboardData(text: t.url));
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s.copied)));
      case _MenuAction.remove:
        _confirmRemove(context, manager, s);
    }
  }

  Future<void> _confirmRemove(
      BuildContext context, DownloadManager manager, Strings s) async {
    final t = task;
    final delete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.remove),
        content: Text(s.confirmRemove),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.yes),
          ),
        ],
      ),
    );
    if (delete == null || !context.mounted) return;
    if (delete) {
      final alsoDelete = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.delete),
          content: Text(s.confirmDeleteFile),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.no),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.yes),
            ),
          ],
        ),
      );
      manager.removeTask(t, deleteFile: alsoDelete == true);
    } else {
      manager.removeTask(t);
    }
  }

  void _openFolder(String dir, {String? select}) {
    if (!_isDesktop) return;
    try {
      if (Platform.isWindows) {
        if (select != null && select.isNotEmpty) {
          Process.run('explorer.exe',
              ['/select,', '$dir${Platform.pathSeparator}$select']);
        } else {
          Process.run('explorer.exe', [dir]);
        }
      } else if (Platform.isMacOS) {
        Process.run('open', [dir]);
      } else {
        Process.run('xdg-open', [dir]);
      }
    } catch (_) {}
  }

  void _openFile(DownloadTask t) {
    if (!_isDesktop) return;
    final path = '${t.saveDir}${Platform.pathSeparator}${t.fileName}';
    if (!File(path).existsSync()) {
      _openFolder(t.saveDir, select: t.fileName);
      return;
    }
    try {
      if (Platform.isWindows) {
        Process.run('explorer.exe', [path]);
      } else if (Platform.isMacOS) {
        Process.run('open', [path]);
      } else {
        Process.run('xdg-open', [path]);
      }
    } catch (_) {}
  }
}

enum _MenuAction { pause, resume, openFile, openFolder, copy, remove }
