import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/download_manager.dart';
import 'core/settings_service.dart';
import 'core/ytdlp_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsService.load();
  final ytdlp = YtDlpService(settings);
  final manager = await DownloadManager.create(settings, ytdlp);
  runApp(TurboDlApp(settings: settings, ytdlp: ytdlp, manager: manager));
}
