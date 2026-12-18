import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/download_manager.dart';
import 'core/settings_service.dart';
import 'core/strings.dart';
import 'core/ytdlp_service.dart';
import 'ui/home_page.dart';
import 'ui/strings_scope.dart';
import 'ui/theme.dart';

class TurboDlApp extends StatelessWidget {
  const TurboDlApp({
    super.key,
    required this.settings,
    required this.ytdlp,
    required this.manager,
  });

  final SettingsService settings;
  final YtDlpService ytdlp;
  final DownloadManager manager;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<YtDlpService>.value(value: ytdlp),
        ChangeNotifierProvider<DownloadManager>.value(value: manager),
      ],
      child: Consumer<SettingsService>(
        builder: (context, s, _) {
          final sysLang = WidgetsBinding
                  .instance.platformDispatcher.locale.languageCode ==
              'ar';
          final isAr = s.localeCode == 'ar' ||
              (s.localeCode == 'system' && sysLang);
          final themeMode = switch (s.themeMode) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          };
          return StringsScope(
            strings: Strings(isAr),
            child: MaterialApp(
              title: 'TurboDL',
              debugShowCheckedModeBanner: false,
              locale: Locale(isAr ? 'ar' : 'en'),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: buildLightTheme(),
              darkTheme: buildDarkTheme(),
              themeMode: themeMode,
              home: const HomePage(),
            ),
          );
        },
      ),
    );
  }
}
