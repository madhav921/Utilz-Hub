import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:utilz_hub/app/app.dart';
import 'package:utilz_hub/app/settings_controller.dart';
import 'package:utilz_hub/core/models/tool_category.dart';
import 'package:utilz_hub/core/services/cache_service.dart';
import 'package:utilz_hub/core/services/history_service.dart';
import 'package:utilz_hub/core/services/prefs.dart';
import 'package:utilz_hub/features/home/home_screen.dart';
import 'package:utilz_hub/features/home/tool_router.dart';

/// End-to-end test on a real Android device / emulator.
/// Also produces the Play Store screenshots (see test_driver/).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var convertedInThisTest = false;
  setUp(() => convertedInThisTest = false);

  Future<void> shot(WidgetTester tester, String name) async {
    // Close the keyboard so the screenshot shows the whole screen.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    if (Platform.isAndroid && !convertedInThisTest) {
      await binding.convertFlutterSurfaceToImage();
      convertedInThisTest = true;
    }
    await tester.pumpAndSettle();
    await binding.takeScreenshot(name);
  }

  Future<SettingsController> boot(WidgetTester tester, {ThemeMode theme = ThemeMode.light}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Prefs.reset();
    await Prefs.init();
    await CacheService.init();
    HistoryService.resetCache();
    final settings = SettingsController()..load();
    await settings.setThemeMode(theme);
    await tester.pumpWidget(UtilzHubApp(settings: settings));
    await tester.pumpAndSettle();
    return settings;
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('student journey + store screenshots', (tester) async {
    await boot(tester);

    // Seed a little history / favourites so Home looks lived-in.
    await CacheService.saveFavourites(['periodic_table', 'gpa_cgpa', 'length']);
    await tester.pumpAndSettle();
    await shot(tester, '01_home');

    // ── Calculator ─────────────────────────────────────────
    await tapKey(tester, 'nav_calculator');
    for (final k in ['sin', '3', '0', 'rparen', 'add', '√', '1', '6', 'rparen', 'mul', '2', 'pow', '3']) {
      await tester.tap(find.byKey(Key('key_$k')));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tapKey(tester, 'key_equals');
    expect(find.text('= 32.5'), findsOneWidget);
    await shot(tester, '02_calculator');

    // ── Attendance ─────────────────────────────────────────
    await tapKey(tester, 'nav_home');
    await tapKey(tester, 'quick_attendance');
    for (final (name, a, h) in [('Physics', '34', '40'), ('Mathematics', '27', '38'), ('Chemistry', '30', '41')]) {
      await tapKey(tester, 'add_subject');
      await tester.enterText(find.byKey(const Key('subject_name')), name);
      await tester.enterText(find.widgetWithText(TextField, 'Attended'), a);
      await tester.enterText(find.widgetWithText(TextField, 'Held'), h);
      await tapKey(tester, 'subject_save');
    }
    expect(find.text('Physics'), findsOneWidget);
    await shot(tester, '03_attendance');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // ── Marks: score needed in final ───────────────────────
    await tapKey(tester, 'quick_marks_grades');
    await tester.tap(find.text('Score needed in final'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('final_current')), '72');
    await tester.enterText(find.byKey(const Key('final_target')), '80');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('92.0%'), findsOneWidget);
    await shot(tester, '04_marks');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // ── Equation solver ────────────────────────────────────
    await tapKey(tester, 'quick_equation_solver');
    await tester.enterText(find.byKey(const Key('quad_0')), '1');
    await tester.enterText(find.byKey(const Key('quad_1')), '-5');
    await tester.enterText(find.byKey(const Key('quad_2')), '6');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('Two real roots'), findsOneWidget);
    await shot(tester, '05_equations');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // ── Periodic table (via search) ────────────────────────
    final ctx = tester.element(find.byType(HomeScreen));
    ToolRouter.openById(ctx, 'periodic_table');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('element_search')), 'iron');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iron'));
    await tester.pumpAndSettle();
    expect(find.text('[Ar] 3d⁶ 4s²'), findsOneWidget);
    await shot(tester, '06_periodic_table');
    await tester.tapAt(const Offset(20, 80)); // dismiss sheet
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // ── Statistics (adds history) ──────────────────────────
    ToolRouter.openById(tester.element(find.byType(HomeScreen)), 'statistics');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stats_input')), '67, 72, 85, 91, 58, 77, 85, 69');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await shot(tester, '07_statistics');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // ── History tab ───────────────────────────────────────
    await tapKey(tester, 'nav_history');
    expect(HistoryService.all, isNotEmpty);
    await shot(tester, '08_history');
    await tapKey(tester, 'nav_home');
  });

  testWidgets('dark mode home + calculator', (tester) async {
    await boot(tester, theme: ThemeMode.dark);
    await shot(tester, '09_home_dark');
    await tapKey(tester, 'nav_calculator');
    for (final k in ['1', '2', 'mul', '3', 'pow', '2']) {
      await tester.tap(find.byKey(Key('key_$k')));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tapKey(tester, 'key_equals');
    expect(find.text('= 108'), findsOneWidget);
    await shot(tester, '10_calculator_dark');
  });

  testWidgets('every tool opens on device without errors', (tester) async {
    await boot(tester);
    final failures = <String>[];
    for (final tool in allToolsById.values) {
      final ctx = tester.element(find.byType(HomeScreen));
      ToolRouter.open(ctx, tool);
      await tester.pumpAndSettle();
      final fields = find.byType(EditableText);
      if (fields.evaluate().isNotEmpty) {
        await tester.enterText(fields.first, '42');
        await tester.pump(const Duration(milliseconds: 300));
      }
      final error = tester.takeException();
      if (error != null) failures.add('${tool.id}: $error');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final nav = Navigator.of(tester.element(find.byType(Scaffold).last));
      nav.popUntil((r) => r.isFirst);
      await tester.pumpAndSettle();
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
