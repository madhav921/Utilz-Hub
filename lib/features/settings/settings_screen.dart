import 'package:flutter/material.dart';

import '../../app/app_info.dart';
import '../../app/settings_controller.dart';
import '../../core/logic/expression.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/history_service.dart';
import '../../core/services/prefs.dart';
import '../../core/services/saved_results_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final theme = Theme.of(context);

    Widget header(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
          child: Text(text,
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          header('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              key: const Key('theme_selector'),
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto)),
                ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
          ),
          header('Calculator'),
          SwitchListTile(
            title: const Text('Angles in degrees'),
            subtitle: const Text('Turn off to use radians for sin, cos and tan'),
            value: settings.angleMode == AngleMode.degrees,
            onChanged: (v) => settings.setAngleMode(v ? AngleMode.degrees : AngleMode.radians),
          ),
          SwitchListTile(
            title: const Text('Vibrate on key press'),
            value: settings.haptics,
            onChanged: settings.setHaptics,
          ),
          header('Your data'),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Clear history'),
            subtitle: Text('${HistoryService.all.length} results stored on this phone'),
            onTap: () => _confirm(
              context,
              'Clear all history?',
              () async {
                await HistoryService.clear();
                await RecentToolsService.clear();
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.restart_alt),
            title: const Text('Reset everything'),
            subtitle: const Text('History, saved results, favourites, attendance, formulas and settings'),
            onTap: () => _confirm(
              context,
              'Erase all app data?',
              () async {
                await Prefs.instance.clear();
                HistoryService.resetCache();
                HistoryService.revision.value++;
                RecentToolsService.revision.value++;
                CacheService.favouritesRevision.value++;
                SavedResultsService.revision.value++;
                settings.load();
                settings.setThemeMode(ThemeMode.system);
              },
            ),
          ),
          header('About'),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Privacy'),
            subtitle: const Text('Works offline. Nothing leaves your phone.'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrivacyScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Open-source licences'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: AppInfo.name,
              applicationVersion: AppInfo.version,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text(AppInfo.name),
            subtitle: const Text('Version ${AppInfo.version}'),
          ),
        ],
      ),
    );
  }

  static Future<void> _confirm(BuildContext context, String title, Future<void> Function() action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: const Text('This can’t be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Erase')),
        ],
      ),
    );
    if (ok == true) {
      await action();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Done')));
      }
    }
  }
}

/// In-app copy of the privacy policy (also published with the store listing).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(AppInfo.privacyPolicy, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
