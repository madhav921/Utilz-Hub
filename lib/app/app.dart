import 'package:flutter/material.dart';

import '../features/home/app_shell.dart';
import 'app_info.dart';
import 'settings_controller.dart';
import 'theme.dart';

/// Root widget: themes + settings scope.
class UtilzHubApp extends StatelessWidget {
  final SettingsController settings;
  const UtilzHubApp({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      controller: settings,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          title: AppInfo.name,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          home: const AppShell(),
        ),
      ),
    );
  }
}
