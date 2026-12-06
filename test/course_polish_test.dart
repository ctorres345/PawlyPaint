import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/ui/course_screen.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-133: course screen polish (VIA-course findings).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final courses = buildCourses();
  final course = courses.first;
  final easy = course.levels[0];
  final medium = course.levels[1];

  tearDown(CourseScreen.resetMode);

  Future<ProgressStore> load({int paint = 0}) async {
    final ids = course.puzzles.map((p) => p.id).take(paint);
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'version': 3,
        'seenTutorial': true,
        'seenSortTutorial2': true,
        'records': {
          for (final id in ids) id: {'score': 900, 'stars': 3, 'seconds': 80}
        },
      }),
    });
    return ProgressStore.load(pictureCount: courses.fold<int>(0, (n, c) => n + c.puzzles.length));
  }

  Future<void> pumpCourse(WidgetTester tester, ProgressStore store, {bool dark = false}) async {
    tester.view.physicalSize = const Size(900, 7000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProgressScope(
      store: store,
      child: MaterialApp(
        theme: dark ? pawTheme(PawTokens.espresso, Brightness.dark) : pawTheme(PawTokens.latte, Brightness.light),
        home: CourseScreen(course: course),
      ),
    ));
    await tester.pump();
  }

  Color? textColor(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style?.color;
  Icon pillIcon(WidgetTester tester, String text) => tester.widget<Icon>(find.descendant(
      of: find.ancestor(of: find.text(text), matching: find.byType(Row)).first, matching: find.byType(Icon)));

  BorderSide pillSide(WidgetTester tester, String text) {
    final m = tester.widget<Material>(find.ancestor(of: find.text(text), matching: find.byType(Material)).first);
    return (m.shape! as StadiumBorder).side;
  }

  Finder lockedLevel(String message) => find.bySemanticsLabel(RegExp(RegExp.escape(message)));

  for (final (name, dark, t) in [('light', false, PawTokens.latte), ('dark', true, PawTokens.espresso)]) {
    testWidgets('segmented: unselected label is muted, selected accent ($name)', (tester) async {
      await pumpCourse(tester, await load(), dark: dark);
      expect(textColor(tester, 'Paint'), t.accent);
      expect(textColor(tester, 'Sort'), t.muted);
      expect(pillIcon(tester, 'Paint').color, t.accent);
      expect(pillIcon(tester, 'Sort').color, t.muted);
      expect(pillSide(tester, 'Paint'), dark ? BorderSide(color: t.accent, width: 1.5) : BorderSide.none);
      expect(pillSide(tester, 'Sort'), BorderSide.none);
      final track = tester.widget<Container>(
          find.descendant(of: find.byType(PawSegmented<PlayMode>), matching: find.byType(Container)).first);
      expect((track.decoration! as BoxDecoration).border, dark ? Border.all(color: t.outline) : null);
    });

    testWidgets('segmented: muted labels keep 4.5:1 on the track ($name)', (tester) async {
      double contrast(Color a, Color b) {
        final (la, lb) = (a.computeLuminance(), b.computeLuminance());
        return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
      }

      expect(contrast(t.muted, t.tint), greaterThanOrEqualTo(4.5));
      expect(contrast(t.accent, t.raised), greaterThanOrEqualTo(4.5));
    });

    testWidgets('track: the locked level bar shows on its card ($name)', (tester) async {
      await pumpCourse(tester, await load(), dark: dark);
      final bars = tester.widgetList<PawBar>(find.byType(PawBar));
      expect(bars, isNotEmpty);
      for (final bar in bars) {
        expect(bar.track, t.muted.withValues(alpha: .4));
      }
    });
  }

  testWidgets('locked card: shows a lock and sits flat, open cards keep the "?"', (tester) async {
    await pumpCourse(tester, await load());
    final first = find.bySemanticsLabel(RegExp(r'^Picture 1, play next'));
    final second = find.bySemanticsLabel('Picture 2, locked');
    expect(first, findsOneWidget);
    expect(second, findsOneWidget);
    expect(find.descendant(of: first, matching: find.byIcon(Icons.help_rounded)), findsOneWidget);
    expect(find.descendant(of: first, matching: find.byIcon(Icons.lock_rounded)), findsNothing);
    expect(find.descendant(of: second, matching: find.byIcon(Icons.lock_rounded)), findsOneWidget);
    expect(find.descendant(of: second, matching: find.byIcon(Icons.help_rounded)), findsNothing);
    expect(find.descendant(of: second, matching: find.text('Mystery')), findsOneWidget);
    await tester.tap(second);
    await tester.pump();
    expect(find.text('Finish the picture before this one to unlock it.'), findsOneWidget);
    BoxDecoration card(Finder f) =>
        tester.widget<Container>(find.descendant(of: f, matching: find.byType(Container)).first).decoration!
            as BoxDecoration;
    expect(card(first).boxShadow, PawTokens.latte.shadow);
    expect(card(second).boxShadow, isNull);
    expect(
      tester.widget<Material>(find.descendant(of: second, matching: find.byType(Material)).first).color,
      Colors.transparent,
    );
  });

  testWidgets('mode: the locked level message names Paint or Sort', (tester) async {
    await pumpCourse(tester, await load(paint: 1));
    final paint = 'Finish $unlockAfter ${easy.difficulty.label} Paint pictures to open ${medium.difficulty.label}';
    expect(lockedLevel(paint), findsOneWidget);
    await tester.tap(find.text('Sort'));
    await tester.pump();
    final sort = 'Finish $unlockAfter ${easy.difficulty.label} Sort pictures to open ${medium.difficulty.label}';
    expect(lockedLevel(sort), findsOneWidget);
    expect(lockedLevel(paint), findsNothing);
  });

  testWidgets('mode reset: a new course screen opens on Paint after a test that tapped Sort', (tester) async {
    await pumpCourse(tester, await load());
    expect(textColor(tester, 'Paint'), PawTokens.latte.accent);
    expect(textColor(tester, 'Sort'), PawTokens.latte.muted);
  });

  testWidgets('one lock: a locked level shows only the header chip lock', (tester) async {
    await pumpCourse(tester, await load());
    final message = 'Finish $unlockAfter ${easy.difficulty.label} Paint pictures to open ${medium.difficulty.label}';
    final card = lockedLevel(message);
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.byIcon(Icons.lock_rounded)), findsNothing);
    final chips = find.widgetWithText(PawChip, 'Locked');
    expect(chips, findsNWidgets(course.levels.length - 1));
    expect(tester.widget<PawChip>(chips.first).icon, Icons.lock_rounded);
  });

  testWidgets('fraction: the level chip uses the spaced "a / b" like the other counters', (tester) async {
    await pumpCourse(tester, await load());
    final total = easy.puzzles.length;
    expect(find.text('0 / $total'), findsOneWidget);
    expect(find.text('0/$total'), findsNothing);
    expect(find.textContaining(RegExp(r'\d/\d')), findsNothing);
  });

  testWidgets('narrow phone at 1.3x text scale keeps level titles untruncated when stars > 0', (tester) async {
    final font = FontLoader('Quicksand')
      ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Quicksand.ttf').readAsBytesSync())));
    await font.load();
    tester.view.physicalSize = const Size(360, 800) * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await load(paint: course.puzzles.length);
    await tester.pumpWidget(ProgressScope(
      store: store,
      child: MaterialApp(
        theme: pawTheme(PawTokens.latte, Brightness.light),
        home: CourseScreen(course: course),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    void checkUntruncated(String label) {
      final finder = find.text(label);
      expect(finder, findsOneWidget, reason: '$label should be visible');
      final text = tester.widget<Text>(finder);
      final renderText = tester.renderObject<RenderParagraph>(finder);
      expect(text.maxLines, 1);
      expect(renderText.didExceedMaxLines, isFalse, reason: '$label must not truncate on 360px at 1.3x scale');
    }

    checkUntruncated('Easy');
    await tester.scrollUntilVisible(find.text('Extreme'), 300);
    await tester.pump();
    expect(tester.takeException(), isNull);
    checkUntruncated('Extreme');
  });
}
