import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:utilz_hub/app/app.dart';
import 'package:utilz_hub/app/settings_controller.dart';
import 'package:utilz_hub/app/theme.dart';
import 'package:utilz_hub/core/services/cache_service.dart';
import 'package:utilz_hub/core/services/history_service.dart';
import 'package:utilz_hub/core/services/prefs.dart';

/// Fresh, empty local storage for every test.
Future<SettingsController> resetStorage([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  Prefs.reset();
  await Prefs.init();
  await CacheService.init();
  HistoryService.resetCache();
  return SettingsController()..load();
}

/// Phone-sized surface (1080×2340 @ 2.75x ≈ Pixel-class device).
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(WidgetTester tester, SettingsController settings) async {
  await tester.pumpWidget(UtilzHubApp(settings: settings));
  await tester.pumpAndSettle();
}

/// Hosts a single screen with the app's theme and settings.
Widget host(Widget child, SettingsController settings, {bool dark = false}) {
  return SettingsScope(
    controller: settings,
    child: MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: child,
    ),
  );
}
