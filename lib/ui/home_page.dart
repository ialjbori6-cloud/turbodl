import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/utils.dart';
import 'add_download_dialog.dart';
import 'downloads_page.dart';
import 'settings_page.dart';
import 'sidebar.dart';
import 'strings_scope.dart';
import 'video_page.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  LibraryFilter _filter = LibraryFilter.all;
  CatFilter _category = CatFilter.none;

  /// Lets the downloads page hand a pasted/dropped video URL to the video tab.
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
    final scheme = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final pages = [
      DownloadsPage(
        filter: _filter,
        category: _category,
        onFilter: (f) => setState(() {
          _filter = f;
          _index = 0;
        }),
        onCategory: (c) => setState(() {
          _category = c;
          _index = 0;
        }),
        onOpenVideo: () => _goTo(1),
        onOpenSettings: () => _goTo(2),
        onAdd: _showAddDialog,
        onPaste: _pasteAction,
        onVideoDropped: (url) {
          pendingUrl.value = url;
          _goTo(1);
        },
      ),
      VideoPage(pendingUrl: pendingUrl),
      const SettingsPage(),
    ];

    final destinations = [
      NavigationDestination(
          icon: const Icon(Icons.download_rounded), label: s.navDownloads),
      NavigationDestination(
          icon: const Icon(Icons.video_library_rounded), label: s.navVideo),
      NavigationDestination(
          icon: const Icon(Icons.settings_rounded), label: s.navSettings),
    ];

    final body = wide
        ? Row(
            children: [
              Sidebar(
                filter: _filter,
                category: _category,
                onFilter: (f) => setState(() {
                  _filter = f;
                  _index = 0;
                }),
                onCategory: (c) => setState(() {
                  _category = c;
                  _index = 0;
                }),
              ),
              VerticalDivider(width: 1, thickness: 1, color: scheme.outlineVariant),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                        child: IndexedStack(index: _index, children: pages)),
                    const EngineStatusBar(),
                  ],
                ),
              ),
            ],
          )
        : Column(
            children: [
              Expanded(child: IndexedStack(index: _index, children: pages)),
              const EngineStatusBar(),
            ],
          );

    return Scaffold(
      backgroundColor: scheme.surface,
      body: body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _goTo,
              destinations: destinations,
            ),
    );
  }

  Future<void> _showAddDialog() async {
    final manager = context.read<DownloadManager>();
    final s = StringsScope.of(context);
    final result = await showAddDownloadDialog(context);
    if (result == null || !mounted) return;

    // Video sites can't be fetched as plain files — route them to the
    // yt-dlp analyzer instead of downloading the HTML page.
    if (result.isVideo) {
      pendingUrl.value = result.url;
      _goTo(1);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.openedVideoAnalyzer)));
      return;
    }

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

  @override
  void dispose() {
    pendingUrl.dispose();
    super.dispose();
  }
}
