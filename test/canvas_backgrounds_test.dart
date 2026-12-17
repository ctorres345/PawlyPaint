import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/state/achievements.dart';
import 'package:pawlypaint/state/cosmetics.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/desk.dart';
import 'package:pawlypaint/ui/locked_item_row.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-16: Sakura, Ocean and Starry night open with 3-star pictures, locked
/// cosmetics say what opens them, and using one earns Dressed up.
Future<ProgressStore> _store(int threeStar) async {
  final store = ProgressStore.memory(pictureCount: UnlockTables.basePictureCount);
  for (var i = 0; i < threeStar; i++) {
    await store.recordCompletion('p$i', score: 900, stars: 3, seconds: 60);
  }
  return store;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('canvas rewards', () {
    test('free canvases are open from the start, rewards at their PAP-14 thresholds', () async {
      final fresh = (await _store(0)).currentUnlocks;
      expect([
        for (final c in CanvasTheme.values)
          if (c.isOpen(fresh)) c
      ], [
        CanvasTheme.linen,
        CanvasTheme.wood,
        CanvasTheme.night
      ]);
      for (final (theme, need) in [(CanvasTheme.sakura, 5), (CanvasTheme.ocean, 30), (CanvasTheme.starry, 65)]) {
        expect(theme.reward!.threshold, need, reason: theme.name);
        expect(theme.isOpen((await _store(need - 1)).currentUnlocks), isFalse, reason: '${theme.name} at ${need - 1}');
        expect(theme.isOpen((await _store(need)).currentUnlocks), isTrue, reason: '${theme.name} at $need');
      }
    });

    test('a saved canvas that is not open goes back to Linen', () async {
      final settings = AppSettings.memory();
      await settings.setTheme(CanvasTheme.ocean);
      settings.dropLockedTheme((await _store(29)).currentUnlocks);
      expect(settings.theme, CanvasTheme.linen);
      expect(canvasTheme, CanvasTheme.linen);
      await settings.setTheme(CanvasTheme.sakura);
      settings.dropLockedTheme((await _store(5)).currentUnlocks);
      expect(settings.theme, CanvasTheme.sakura);
    });

    test('the fallback is not saved, so a save that loads later keeps her canvas', () async {
      SharedPreferences.setMockInitialValues({'canvas_theme': 'starry'});
      final settings = await AppSettings.load();
      settings.dropLockedTheme((await _store(0)).currentUnlocks);
      expect(settings.theme, CanvasTheme.linen);
      expect((await AppSettings.load()).theme, CanvasTheme.starry);
    });

    test('every desk draws, still, at any size', () {
      for (final theme in CanvasTheme.values) {
        for (final size in [const Size(44, 44), const Size(430, 932), const Size(1, 1)]) {
          final recorder = ui.PictureRecorder();
          DeskPainter(theme).paint(Canvas(recorder), size);
          recorder.endRecording().dispose();
        }
        // Repaints only when something it draws changes: no animation of its own.
        expect(DeskPainter(theme).shouldRepaint(DeskPainter(theme)), isFalse, reason: theme.name);
      }
    });
  });

  group('locked item row', () {
    testWidgets('shows the number and the progress toward it', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: pawTheme(PawTokens.latte, Brightness.light),
        home: const Scaffold(body: LockedItemRow(name: 'Ocean canvas', need: 30, have: 12)),
      ));
      expect(find.text('Ocean canvas'), findsOneWidget);
      expect(find.text('Unlocks at 30 pictures with 3 stars'), findsOneWidget);
      expect(find.text('12/30'), findsOneWidget);
      expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, closeTo(0.4, 1e-9));
    });

    testWidgets('never shows more than it needs, and says one picture', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: pawTheme(PawTokens.latte, Brightness.light),
        home: const Scaffold(body: LockedItemRow(name: 'Sakura canvas', need: 1, have: 4)),
      ));
      expect(find.text('Unlocks at 1 picture with 3 stars'), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget);
      expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 1);
    });
  });

  group('Settings canvases', () {
    late AppSettings settings;

    Future<void> pump(WidgetTester tester, ProgressStore store) async {
      tester.view.physicalSize = const Size(360, 1600) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      settings = AppSettings.memory();
      await tester.pumpWidget(SettingsScope(
        settings: settings,
        child: ProgressScope(
          store: store,
          child: MaterialApp(theme: pawTheme(PawTokens.latte, Brightness.light), home: const SettingsScreen()),
        ),
      ));
      await tester.pump();
    }

    testWidgets('locked canvases list what opens them, with her progress', (tester) async {
      await pump(tester, await _store(12));
      // Sakura (5) is open; Ocean (30) and Starry night (65) are not.
      expect(find.text('Sakura canvas'), findsNothing);
      expect(find.text('Ocean canvas'), findsOneWidget);
      expect(find.text('Unlocks at 30 pictures with 3 stars'), findsOneWidget);
      expect(find.text('12/30'), findsOneWidget);
      expect(find.text('Starry night canvas'), findsOneWidget);
      expect(find.text('12/65'), findsOneWidget);
    });

    testWidgets('a locked canvas cannot be picked; an open reward can, and earns Dressed up', (tester) async {
      resetRegisteredBadges();
      addTearDown(resetRegisteredBadges);
      registerDressedUpBadge();
      final store = await _store(5);
      await pump(tester, store);

      await tester.tap(find.text('Ocean'));
      await tester.pump();
      expect(settings.theme, CanvasTheme.linen);
      expect(store.secrets, isNot(contains(cosmeticUsedSecret)));

      await tester.tap(find.text('Wooden desk'));
      await tester.pump();
      expect(settings.theme, CanvasTheme.wood);
      expect(store.secrets, isNot(contains(cosmeticUsedSecret)), reason: 'a free canvas is not an unlock');

      await tester.tap(find.text('Sakura'));
      await tester.pump();
      expect(settings.theme, CanvasTheme.sakura);
      expect(store.secrets, contains(cosmeticUsedSecret));
      // Announced at once, and only once.
      expect(find.textContaining('Dressed up'), findsOneWidget);
      expect(takeNewAchievements(allCourses, store), isEmpty, reason: 'already announced');
      ScaffoldMessenger.of(tester.element(find.text('Linen'))).hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Linen'));
      await tester.tap(find.text('Sakura'));
      await tester.pump();
      expect(find.textContaining('Dressed up'), findsNothing);
    });

    testWidgets('every canvas open: no locked canvas rows', (tester) async {
      await pump(tester, await _store(65));
      final lockedCanvasRows = find.byWidgetPredicate((w) => w is LockedItemRow && w.name.endsWith('canvas'));
      expect(lockedCanvasRows, findsNothing, reason: 'palettes have locked rows of their own');
    });
  });
}
