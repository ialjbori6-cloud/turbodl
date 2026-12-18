import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/utils.dart';
import 'add_download_dialog.dart';
import 'downloads_page.dart';
import 'settings_page.dart';
import 'strings_scope.dart';
import 'video_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  /// Lets the AppBar hand a pasted video URL to the video tab.
  final ValueNotifier<String?> pendingUrl = ValueNotifier<String?>(null);

  void _goTo(int i) => setState(() => _index = i);

  Future<void> _pasteAction() async {
    final s = StringsScope.of(context);
    final manager = context.read<DownloadManager>();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      _snack(s.isAr ? 'الحافظة فارغة' : 'Clipboard is empty');
      return;
    }
    if (!text.startsWith('http://') && !text.startsWith('https://')) {
      _snack(s.invalidUrl);
      return;
    }
    if (looksLikeVideoUrl(text)) {
      pendingUrl.value = text;
      _goTo(1);
    } else {
      manager.addDirect(url: text);
      _goTo(0);
      _snack('${s.started}: ${hostOf(text)}');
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
    final manager = context.watch<DownloadManager>();
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final pages = [
      DownloadsPage(onAdd: () => _showAddDialog()),
      VideoPage(pendingUrl: pendingUrl),
      const SettingsPage(),
    ];

    final destinations = [
      _dest(s.navDownloads, Icons.download_rounded),
      _dest(s.navVideo, Icons.video_library_rounded),
      _dest(s.navSettings, Icons.settings_rounded),
    ];
    final railDestinations = [
      NavigationRailDestination(
          icon: const Icon(Icons.download_rounded),
          label: Text(s.navDownloads)),
      NavigationRailDestination(
          icon: const Icon(Icons.video_library_rounded),
          label: Text(s.navVideo)),
      NavigationRailDestination(
          icon: const Icon(Icons.settings_rounded),
          label: Text(s.navSettings)),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.appName,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            Text(
              '${s.tagline} • ${formatSpeed(manager.totalSpeed, ar: s.isAr)}',
              style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.outline),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.paste,
            icon: const Icon(Icons.content_paste_go_rounded),
            onPressed: _pasteAction,
          ),
          if (_index == 0) ...[
            IconButton(
              tooltip: s.pauseAll,
              icon: const Icon(Icons.pause_circle_outline_rounded),
              onPressed:
                  manager.activeCount > 0 ? () => manager.pauseAll() : null,
            ),
            IconButton(
              tooltip: s.resumeAll,
              icon: const Icon(Icons.play_circle_outline_rounded),
              onPressed: () => manager.resumeAll(),
            ),
            IconButton(
              tooltip: s.clearCompleted,
              icon: const Icon(Icons.cleaning_services_rounded),
              onPressed: () => manager.clearFinished(),
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _goTo,
                  labelType: NavigationRailLabelType.all,
                  destinations: railDestinations,
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(child: IndexedStack(index: _index, children: pages)),
              ],
            )
          : IndexedStack(index: _index, children: pages),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _goTo,
              destinations: destinations,
            ),
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _showAddDialog(),
              icon: const Icon(Icons.add),
              label: Text(s.addDownload),
            )
          : null,
    );
  }

  NavigationDestination _dest(String label, IconData icon) =>
      NavigationDestination(icon: Icon(icon), label: label);

  Future<void> _showAddDialog() async {
    final manager = context.read<DownloadManager>();
    final s = StringsScope.of(context);
    final result = await showAddDownloadDialog(context);
    if (result != null) {
      manager.addDirect(
        url: result.url,
        fileName: result.fileName,
        saveDir: result.saveDir,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('${s.started}: ${result.url}')));
      }
    }
  }

  @override
  void dispose() {
    pendingUrl.dispose();
    super.dispose();
  }
}
