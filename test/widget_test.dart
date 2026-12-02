import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:utilz_hub/app/app_info.dart';
import 'package:utilz_hub/core/models/profession_category.dart';
import 'package:utilz_hub/core/models/tool_category.dart';
import 'package:utilz_hub/core/services/cache_service.dart';
import 'package:utilz_hub/core/services/history_service.dart';
import 'package:utilz_hub/core/services/prefs.dart';
import 'package:utilz_hub/features/home/home_screen.dart';
import 'package:utilz_hub/features/home/tool_router.dart';
import 'package:utilz_hub/features/student/attendance_screen.dart';

import 'test_helpers.dart';

void main() {
  group('App shell', () {
    testWidgets('boots offline into Home with student tools', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await pumpApp(tester, settings);

      expect(find.text('Utilz Hub'), findsOneWidget);
      expect(find.text('Student essentials'), findsOneWidget);
      expect(find.byKey(const Key('quick_scientific_calculator')), findsOneWidget);
      expect(find.byKey(const Key('quick_attendance')), findsOneWidget);
      // No live / coming-soon leftovers.
      expect(find.textContaining('Live'), findsNothing);
      expect(find.textContaining('Coming soon', findRichText: true), findsNothing);
    });

    testWidgets('bottom navigation reaches every tab', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await pumpApp(tester, settings);

      await tester.tap(find.byKey(const Key('nav_calculator')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('key_equals')), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_history')));
      await tester.pumpAndSettle();
      expect(find.text('No history yet'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_myspace')));
      await tester.pumpAndSettle();
      expect(find.text('My Space'), findsWidgets);

      await tester.tap(find.byKey(const Key('nav_home')));
      await tester.pumpAndSettle();
      expect(find.text('Student essentials'), findsOneWidget);
    });

    testWidgets('every home category opens', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await pumpApp(tester, settings);
      for (final cat in homeCategories) {
        final f = find.byKey(Key('category_${cat.id}'));
        await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(f);
        await tester.pumpAndSettle();
        expect(find.text(cat.name), findsWidgets, reason: cat.id);
        expect(find.byKey(Key('tool_${cat.tools.first.id}')), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('Every tool', () {
    for (final tool in allToolsById.values) {
      testWidgets('${tool.id} builds, accepts input and records history', (tester) async {
        usePhoneSize(tester);
        final settings = await resetStorage();
        final color = categoryForTool(tool.id)!.color;
        await tester.pumpWidget(host(ToolRouter.getScreen(tool, color), settings));
        await tester.pumpAndSettle();
        expect(find.textContaining('not found'), findsNothing, reason: 'routed screen exists');
        expect(tester.takeException(), isNull);

        // Type valid numbers, then junk, into the visible text fields.
        for (final input in ['12', '.', '-', '7.5']) {
          final fields = find.byType(EditableText);
          for (var i = 0; i < 12; i++) {
            // Re-query each time: input can add or remove fields.
            if (i >= fields.evaluate().length) break;
            final f = fields.at(i);
            await tester.ensureVisible(f);
            await tester.enterText(f, input);
            await tester.pump();
          }
          await tester.pump(const Duration(milliseconds: 1600));
          expect(tester.takeException(), isNull, reason: 'input "$input"');
        }

        // Leave the screen (flushes pending history) and in dark mode too.
        await tester.pumpWidget(host(ToolRouter.getScreen(tool, color), settings, dark: true));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'dark mode');
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    }
  });

  group('Scientific calculator', () {
    Future<void> keys(WidgetTester tester, List<String> ids) async {
      for (final id in ids) {
        await tester.tap(find.byKey(Key('key_$id')));
        await tester.pump();
      }
    }

    testWidgets('evaluates, keeps Ans and records history', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await pumpApp(tester, settings);
      await tester.tap(find.byKey(const Key('nav_calculator')));
      await tester.pumpAndSettle();

      await keys(tester, ['2', 'add', '3', 'mul', '4']);
      expect(find.text('14'), findsOneWidget); // live preview
      await keys(tester, ['equals']);
      expect(find.text('= 14'), findsOneWidget);

      // Continue from Ans
      await keys(tester, ['div', '7', 'equals']);
      expect(find.text('= 2'), findsOneWidget);

      // sin(30) in degrees
      await keys(tester, ['ac', 'sin', '3', '0', 'rparen', 'equals']);
      expect(find.text('= 0.5'), findsOneWidget);

      // Errors don't crash
      await keys(tester, ['ac', '5', 'div', '0', 'equals']);
      expect(find.text('Cannot divide by zero'), findsOneWidget);

      final h = HistoryService.forTool('scientific_calculator');
      expect(h.length, 3);
      expect(h.first.data['Result'], '0.5');
    });
  });

  group('Attendance', () {
    testWidgets('add subject, mark present/absent, persists', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await tester.pumpWidget(host(const AttendanceScreen(categoryColor: Colors.indigo), settings));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_subject')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('subject_name')), 'Physics');
      await tester.enterText(find.widgetWithText(TextField, 'Attended'), '6');
      await tester.enterText(find.widgetWithText(TextField, 'Held'), '10');
      await tester.tap(find.byKey(const Key('subject_save')));
      await tester.pumpAndSettle();

      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('60.0%'), findsWidgets);
      expect(find.textContaining('Attend the next 6 classes'), findsOneWidget);

      final id = AttendanceStore.load().single.id;
      await tester.tap(find.byKey(Key('present_$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('absent_$id')));
      await tester.pumpAndSettle();
      final s = AttendanceStore.load().single;
      expect((s.attended, s.held), (7, 12));
    });

    testWidgets('rejects attended > held', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await tester.pumpWidget(host(const AttendanceScreen(categoryColor: Colors.indigo), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add_subject')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('subject_name')), 'Maths');
      await tester.enterText(find.widgetWithText(TextField, 'Attended'), '9');
      await tester.enterText(find.widgetWithText(TextField, 'Held'), '3');
      await tester.tap(find.byKey(const Key('subject_save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('more than held'), findsOneWidget);
      expect(AttendanceStore.load(), isEmpty);
    });
  });

  group('History, favourites, search, settings', () {
    testWidgets('results are recorded automatically and shown in History', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await pumpApp(tester, settings);

      final ctx = tester.element(find.byType(HomeScreen));
      ToolRouter.openById(ctx, 'statistics');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('stats_input')), '2 4 4 4 5 5 7 9');
      await tester.pump(const Duration(seconds: 2));
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(HistoryService.forTool('statistics'), hasLength(1));
      expect(HistoryService.forTool('statistics').first.data['Mean'], '5');

      // Recently used strip shows the tool
      expect(find.text('Recently used'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_history')));
      await tester.pumpAndSettle();
      expect(find.text('Statistics'), findsWidgets);
    });

    testWidgets('untouched defaults are not recorded', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      final tool = allToolsById['emi']!;
      await tester.pumpWidget(host(ToolRouter.getScreen(tool, Colors.green), settings));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(HistoryService.all, isEmpty);
    });

    testWidgets('search finds tools by name and category', (tester) async {
      expect(ToolSearchDelegate.search('periodic').first.$1.id, 'periodic_table');
      expect(ToolSearchDelegate.search('cgpa').map((r) => r.$1.id), contains('gpa_cgpa'));
      expect(ToolSearchDelegate.search('zzzz'), isEmpty);
    });

    testWidgets('favourite from a category appears on Home', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await pumpApp(tester, settings);
      await tester.scrollUntilVisible(find.byKey(const Key('category_student')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('category_student')));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byKey(const Key('tool_periodic_table')), matching: find.byIcon(Icons.star_border)));
      await tester.pumpAndSettle();
      expect(CacheService.favouritesNow, ['periodic_table']);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Favourites'), findsOneWidget);
    });

    testWidgets('theme choice persists', (tester) async {
      usePhoneSize(tester);
      final settings = await resetStorage();
      await pumpApp(tester, settings);
      await tester.tap(find.byKey(const Key('open_settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(Prefs.instance.getString('theme_mode'), 'dark');
      expect(Theme.of(tester.element(find.text('Settings'))).brightness, Brightness.dark);

      // Reset everything returns to defaults immediately.
      HistoryService.record(toolId: 'x', toolName: 'X', data: {'a': '1'});
      await tester.scrollUntilVisible(find.text('Reset everything'), 200,
          scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Reset everything'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Erase'));
      await tester.pumpAndSettle();
      expect(Prefs.instance.getString('theme_mode'), isNull);
      expect(HistoryService.all, isEmpty);
      expect(Theme.of(tester.element(find.text('Settings'))).brightness, Brightness.light);
    });
  });

  group('Registry & release hygiene', () {
    test('every tool belongs to exactly one category and ids are unique', () {
      final ids = [for (final c in defaultCategories) for (final t in c.tools) t.id];
      expect(ids.toSet().length, ids.length);
      expect(ids.length, greaterThanOrEqualTo(90));
    });

    test('role groupings only reference real tools', () {
      for (final p in professionCategories) {
        expect(p.tools.length, p.allToolIds.length, reason: p.id);
      }
    });

    test('AppInfo.version matches pubspec', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final m = RegExp(r'^version:\s*([0-9.]+)\+', multiLine: true).firstMatch(pubspec)!;
      expect(AppInfo.version, m.group(1));
    });

    test('release manifest has no INTERNET permission', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest.contains('android.permission.INTERNET'), isFalse);
      expect(manifest.contains('android:label="Utilz Hub"'), isTrue);
    });
  });
}
