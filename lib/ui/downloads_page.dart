import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/download_task.dart';
import '../core/utils.dart';
import 'download_tile.dart';
import 'strings_scope.dart';

class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final manager = context.watch<DownloadManager>();
    final tasks = manager.tasks;

    if (tasks.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_download_outlined,
                  size: 88,
                  color: Theme.of(context).colorScheme.outlineVariant),
              const SizedBox(height: 16),
              Text(s.emptyTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(s.emptyHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.outline)),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text(s.addDownload),
              ),
            ],
          ),
        ),
      );
    }

    final active = tasks.where((t) => t.state == TaskState.running).length;
    final queued =
        tasks.where((t) => t.state == TaskState.queued).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.speed_rounded,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${s.totalSpeed}: ${formatSpeed(manager.totalSpeed, ar: s.isAr)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  '$active${queued > 0 ? ' + $queued' : ''} / ${manager.settings.maxConcurrent}',
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.outline),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final t in tasks) ...[
          DownloadTile(task: t),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
