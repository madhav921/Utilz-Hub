import 'package:flutter/material.dart';

import '../core/logic/expression.dart';
import '../core/services/prefs.dart';

/// App-wide user settings, persisted locally.
class SettingsController extends ChangeNotifier {
  static const _themeKey = 'theme_mode';
  static const _angleKey = 'calc_angle_mode';
  static const _hapticsKey = 'haptics';

  ThemeMode _themeMode = ThemeMode.system;
  AngleMode _angleMode = AngleMode.degrees;
  bool _haptics = true;

  ThemeMode get themeMode => _themeMode;
  AngleMode get angleMode => _angleMode;
  bool get haptics => _haptics;

  /// Reads saved values (call after [Prefs.init]).
  void load() {
    final p = Prefs.instance;
    _themeMode = switch (p.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _angleMode = p.getString(_angleKey) == 'rad' ? AngleMode.radians : AngleMode.degrees;
    _haptics = p.getBool(_hapticsKey) ?? true;
  }

  /// Re-reads stored values and refreshes listeners (e.g. after a reset).
  void reload() {
    load();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await Prefs.instance.setString(_themeKey, mode.name);
  }

  Future<void> setAngleMode(AngleMode mode) async {
    if (mode == _angleMode) return;
    _angleMode = mode;
    notifyListeners();
    await Prefs.instance.setString(_angleKey, mode == AngleMode.radians ? 'rad' : 'deg');
  }

  Future<void> setHaptics(bool on) async {
    _haptics = on;
    notifyListeners();
    await Prefs.instance.setBool(_hapticsKey, on);
  }
}

/// Makes the [SettingsController] available to the widget tree.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static SettingsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found in context');
    return scope!.notifier!;
  }

  /// Read without subscribing to changes.
  static SettingsController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<SettingsScope>();
    return scope!.notifier!;
  }
}
