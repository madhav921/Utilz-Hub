import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/settings_controller.dart';
import 'core/services/cache_service.dart';
import 'core/services/prefs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  await CacheService.init();
  final settings = SettingsController()..load();
  runApp(UtilzHubApp(settings: settings));
}
