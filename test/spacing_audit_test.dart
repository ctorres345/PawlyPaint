import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/badges_screen.dart';
import 'package:pawlypaint/ui/course_screen.dart';
import 'package:pawlypaint/ui/gallery_screen.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/home_screen.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:pawlypaint/ui/unlock_ui.dart';
import 'package:pawlypaint/ui/unlocks_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-140: every menu gap comes from the [PawSpace] scale, a lipped sticker
/// keeps clear space below its lip, course badges are true circles, the dock
/// stays on every tab, and iPhone scrolls at its full refresh rate.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PawSpace scale', () {
    test('every step is a multiple of 4', () {
      for (final v in [
        PawSpace.xs,
        PawSpace.sm,
        PawSpace.md,
        PawSpace.lg,
        PawSpace.xl,
        PawSpace.xxl,
      ]) {
        expect(v % 4, 0);
      }
    });

    const audited = [
      'lib/ui/home_screen.dart',
      'lib/ui/badges_screen.dart',
      'lib/ui/unlocks_screen.dart',
      'lib/ui/settings_screen.dart',
      'lib/ui/course_screen.dart',
      'lib/ui/gallery_screen.dart',
      'lib/ui/music_sheet.dart',
      'lib/ui/time_attack_screen.dart',
      'lib/ui/unlock_celebration.dart',
      'lib/ui/completion_sheet.dart',
      'lib/ui/frame_picker.dart',
      'lib/ui/theme/paw_widgets.dart',
    ];
    for (final path in audited) {
      test('$path has no raw spacing number', () {
        final bad = _rawSpacing(File(path).readAsStringSync());
        expect(bad, isEmpty, reason: 'use PawSpace.* or a named constant: ${bad.join(' | ')}');
      });
    }
  });

  group('refresh rate', () {
    test('iPhone runs Home at its full refresh rate', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
        RegExp(r'<key>CADisableMinimumFrameDurationOnPhone</key>\s*<true/>').hasMatch(plist),
        isTrue,
      );
    });

    testWidgets('a locked picture dims in one layer', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Art('courses/garden.png', size: 52, gray: true)));
      expect(find.descendant(of: find.byType(Art), matching: find.byType(ColorFiltered)), findsOneWidget);
      expect(find.descendant(of: find.byType(Art), matching: find.byType(Opacity)), findsNothing);
    });
  });

  group('Home', () {
    final courses = buildCourses();
    late MusicController music;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      music = await MusicController.load();
    });
    tearDown(() => music.dispose());

    Future<void> launch(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      double scale = 1.0,
      Brightness brightness = Brightness.light,
      int painted = 0,
      DockItem tab = DockItem.home,
      Widget? page,
    }) async {
      final (settings, store) = (await tester.runAsync(() async {
        final store = await ProgressStore.load(pictureCount: courses.fold<int>(0, (n, c) => n + c.puzzles.length));
        for (final p in courses.first.puzzles.take(painted)) {
          await store.recordCompletion(PlayMode.paint.key(p.id), score: 100, stars: 3, seconds: 60);
        }
        // Rewards she has seen, so no catch-up dialog covers the screen.
        await store.markCelebrated(catchUpIds(store.unlockState(courses)));
        return (await AppSettings.load(), store);
      }))!;
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final tokens = brightness == Brightness.dark ? PawTokens.espresso : PawTokens.latte;
      await tester.pumpWidget(
        MusicScope(
          music: music,
          child: SettingsScope(
            settings: settings,
            child: ProgressScope(
              store: store,
              child: MaterialApp(
                theme: pawTheme(tokens, brightness),
                home: page ?? HomeScreen(courses: courses, initialTab: tab),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
    }

    PawDock dock(WidgetTester tester) => tester.widget<PawDock>(find.byType(PawDock));

    Future<void> tapDock(WidgetTester tester, String label) async {
      await tester.tap(find.descendant(of: find.byType(PawDock), matching: find.text(label)));
      await tester.pumpAndSettle();
    }

    final circle = find.byWidgetPredicate((w) {
      if (w is! Container) return false;
      final d = w.decoration;
      return d is BoxDecoration && d.shape == BoxShape.circle && w.constraints?.maxWidth == 68;
    });

    for (final size in [const Size(360, 640), const Size(430, 932)]) {
      testWidgets('Now painting clears its lip above the course grid on ${size.width.round()}x${size.height.round()}',
          (tester) async {
        await launch(tester, size: size);
        expect(tester.takeException(), isNull);
        final now = tester.getRect(find.ancestor(of: find.text('Now painting'), matching: find.byType(HeroCard)));
        final cell =
            tester.getRect(find.ancestor(of: find.text(courses[1].title), matching: find.byType(InkWell)).first);
        const lip = 4.0;
        expect(cell.top - (now.bottom + lip), greaterThanOrEqualTo(PawSpace.lg - 0.5));
      });

      testWidgets('course badges are true circles on ${size.width.round()}x${size.height.round()}', (tester) async {
        await launch(tester, size: size);
        expect(circle, findsWidgets);
        for (final e in circle.evaluate()) {
          final box = e.renderObject! as RenderBox;
          expect(box.size.width, box.size.height);
          final deco = (e.widget as Container).decoration! as BoxDecoration;
          expect(deco.boxShadow ?? const [], isEmpty, reason: 'a solid lip would stretch the silhouette');
        }
      });
    }

    testWidgets('shelf items add no animation layers once opened', (tester) async {
      await launch(tester);
      expect(
          find.descendant(of: find.byType(Wrap), matching: find.byType(TweenAnimationBuilder<double>)), findsNothing);
    });

    for (final size in [const Size(360, 640), const Size(430, 932)]) {
      testWidgets('the dock stays on every tab on ${size.width.round()}x${size.height.round()}', (tester) async {
        await launch(tester, size: size, painted: 3);
        expect(dock(tester).selected, DockItem.home);
        for (final (label, item, screen) in [
          ('Gallery', DockItem.gallery, find.byType(GalleryScreen)),
          ('Unlocks', DockItem.unlocks, find.byType(UnlocksScreen)),
          ('Badges', DockItem.badges, find.byType(BadgesScreen)),
        ]) {
          await tapDock(tester, label);
          expect(screen, findsOneWidget);
          expect(dock(tester).selected, item);
          expect(find.byType(BackButton), findsNothing, reason: '$label is a tab, not a pushed page');
          expect(tester.takeException(), isNull);
        }
        await tapDock(tester, 'Home');
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(dock(tester).selected, DockItem.home);
        expect(find.byType(GalleryScreen), findsNothing);
      });
    }

    for (final (item, tabName) in [(DockItem.unlocks, 'Unlocks'), (DockItem.badges, 'Badges')]) {
      testWidgets('$tabName scroll content clears the dock', (tester) async {
        await launch(tester, size: const Size(360, 640), tab: item);
        expect(tester.takeException(), isNull);
        final list = tester.widget<ListView>(find.byType(ListView).first);
        final bottom = (list.padding! as EdgeInsets).bottom;
        expect(bottom, greaterThanOrEqualTo(PawDock.clearance));
      });
    }

    testWidgets('Gallery scrolls its last caption above the dock', (tester) async {
      await launch(tester, size: const Size(360, 640), painted: 3, tab: DockItem.gallery);
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final caption = tester.getRect(find.textContaining('The ? tile'));
      expect(caption.bottom, lessThan(tester.getRect(find.byType(PawDock)).top));
    });

    testWidgets('the unlock strip opens the Unlocks tab with the dock', (tester) async {
      await launch(tester);
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Unlocks\. ')));
      await tester.pumpAndSettle();
      expect(find.byType(UnlocksScreen), findsOneWidget);
      expect(dock(tester).selected, DockItem.unlocks);
    });

    testWidgets('back from a tab returns to Home', (tester) async {
      await launch(tester, tab: DockItem.badges);
      expect(dock(tester).selected, DockItem.badges);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettleOrPump();
      expect(dock(tester).selected, DockItem.home);
      expect(find.byType(BadgesScreen), findsNothing);
    });

    testWidgets('a course page covers the dock and closing it brings it back', (tester) async {
      await launch(tester, tab: DockItem.home);
      await tester.tap(find.ancestor(of: find.text(courses[1].title), matching: find.byType(InkWell)).first);
      await tester.pumpAndSettle();
      expect(find.byType(CourseScreen), findsOneWidget);
      expect(find.byType(PawDock), findsNothing);
      Navigator.of(tester.element(find.byType(CourseScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(PawDock), findsOneWidget);
      expect(dock(tester).selected, DockItem.home);
    });

    testWidgets('tapping the nameplate opens the Badges tab with the dock', (tester) async {
      await launch(tester);
      await tester.tap(find.byType(Nameplate));
      await tester.pumpAndSettle();
      expect(find.byType(BadgesScreen), findsOneWidget);
      expect(dock(tester).selected, DockItem.badges);
    });

    // A sticker title or header has a 3 pt lip: the nearest box under it keeps PawSpace.md clear below the lip.
    for (final (name, tab, page) in [
      ('Gallery', DockItem.gallery, null),
      ('Badges', DockItem.badges, null),
      ('Unlocks', DockItem.unlocks, null),
      ('Course', DockItem.home, CourseScreen(course: courses.first)),
      ('Settings', DockItem.home, const SettingsScreen()),
    ]) {
      for (final size in [const Size(360, 640), const Size(430, 932)]) {
        testWidgets('$name keeps sticker titles clear of what follows on ${size.width.round()}x${size.height.round()}',
            (tester) async {
          await launch(tester, size: size, painted: 3, tab: tab, page: page);
          // A long list builds its titles only near the screen.
          final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
          while (find.byType(StickerTitle).evaluate().isEmpty && position.pixels < position.maxScrollExtent) {
            position.jumpTo((position.pixels + 300).clamp(0.0, position.maxScrollExtent));
            await tester.pump();
          }
          const lip = 3.0;
          final boxes = [
            for (final finder in [find.byType(DecoratedBox), find.byType(InkWell), find.byType(Card)])
              for (final e in finder.evaluate()) e.renderObject! as RenderBox,
          ];
          var checked = 0;
          for (final title in find.byType(StickerTitle).evaluate()) {
            final box = title.renderObject! as RenderBox;
            final topLeft = box.localToGlobal(Offset.zero);
            final bottom = topLeft.dy + box.size.height + lip;
            final gaps = [
              for (final b in boxes)
                if (!identical(b, box) && b.attached)
                  if (b.localToGlobal(Offset.zero) case final o
                      when o.dy >= bottom - lip + 0.5 &&
                          o.dx < topLeft.dx + box.size.width &&
                          o.dx + b.size.width > topLeft.dx &&
                          o.dy < bottom + PawSpace.xxl)
                    o.dy - bottom,
            ];
            if (gaps.isEmpty) continue;
            checked++;
            expect(gaps.reduce((a, b) => a < b ? a : b), greaterThanOrEqualTo(PawSpace.md - 0.5),
                reason: 'a title sits too close to what follows');
          }
          expect(checked, greaterThan(0), reason: 'no title with content below it was measured');
        });
      }
    }
  });
}

extension on WidgetTester {
  Future<void> pumpAndSettleOrPump() async {
    await pump();
    await pumpAndSettle();
  }
}

/// Raw numbers inside spacing arguments of [source], like `EdgeInsets.all(12)` or `SizedBox(height: 8)`.
List<String> _rawSpacing(String source) {
  final code = source.split('\n').where((l) => !l.trimLeft().startsWith('//')).join('\n');
  final found = <String>[];
  final number = RegExp(r'(?<![\w.$])[1-9]\d*(?:\.\d+)?(?![\w.])');
  bool hasRaw(String args) => number.hasMatch(args.replaceAll(RegExp(r'/\s*\d+(?:\.\d+)?'), ''));
  for (final m in RegExp(r'EdgeInsets\.(?:all|symmetric|only|fromLTRB)\(').allMatches(code)) {
    final args = _balanced(code, m.end - 1);
    if (hasRaw(args)) found.add('${m.group(0)}$args');
  }
  for (final m in RegExp(r'(?:width|height):\s*(\d+(?:\.\d+)?)(?![\w.])').allMatches(code)) {
    final line = code.substring(code.lastIndexOf('\n', m.start) + 1, code.indexOf('\n', m.start));
    if (line.contains('SizedBox(') && m.group(1) != '0') found.add(m.group(0)!);
  }
  for (final m in RegExp(r'(?:[rR]un|mainAxis|crossAxis)?[sS]pacing:\s*(\d+(?:\.\d+)?)(?![\w.])').allMatches(code)) {
    if (m.group(1) != '0') found.add(m.group(0)!);
  }
  return found;
}

/// The text from the `(` at [open] to its matching `)`.
String _balanced(String s, int open) {
  var depth = 0;
  for (var i = open; i < s.length; i++) {
    if (s[i] == '(') depth++;
    if (s[i] == ')' && --depth == 0) return s.substring(open, i + 1);
  }
  return s.substring(open);
}
