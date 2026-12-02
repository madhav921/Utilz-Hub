import 'package:shared_preferences/shared_preferences.dart';

/// Single shared [SharedPreferences] instance, loaded once at start-up so the
/// rest of the app can read settings synchronously.
class Prefs {
  static SharedPreferences? _instance;

  static Future<SharedPreferences> init() async {
    return _instance ??= await SharedPreferences.getInstance();
  }

  static SharedPreferences get instance {
    final p = _instance;
    if (p == null) {
      throw StateError('Prefs.init() must be awaited before use');
    }
    return p;
  }

  /// For tests: forget the cached instance.
  static void reset() => _instance = null;
}
