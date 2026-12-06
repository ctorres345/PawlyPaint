import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/ui/course_screen.dart';
import 'package:pawlypaint/ui/home_screen.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';
import 'package:pawlypaint/ui/unlock_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _save(List<Course> courses, {int version = 3, int paint = 0, int sort = 0, int stars = 3}) {
  final ids = [for (final c in courses) ...c.puzzles.map((p) => p.id)];
  return {
    'version': version,
    'seenTutorial': true,
    'seenSortTutorial2': true,
    'records': {
      for (final id in ids.take(paint)) id: {'score': 900, 'stars': stars, 'seconds': 80},
      for (final id in ids.take(sort)) 'sort:$id': {'score': 700, 'stars': stars, 'seconds': 90},
    },
  };
}

Future<ProgressStore> _load(List<Course> courses, Map<String, dynamic>? save) async {
  SharedPreferences.setMockInitialValues({if (save != null) 'progress_v1': jsonEncode(save)});
  return ProgressStore.load(pictureCount: courses.fold<int>(0, (n, c) => n + c.puzzles.length));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MusicController music;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    music = await MusicController.load();
  });
  tearDown(() => music.dispose());

  Future<void> pumpHome(WidgetTester tester, ProgressStore store, List<Course> courses) async {
    tester.view.physicalSize = const Size(900, 7000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MusicScope(
        music: music,
        child: ProgressScope(store: store, child: MaterialApp(home: HomeScreen(courses: courses))),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
  }

  final builds = {'sideload': buildCourses(), 'store': buildCourses(store: true)};

  for (final MapEntry(key: name, value: courses) in builds.entries) {
    group('$name build', () {
      testWidgets('a fresh install opens only the starting content, with no dialog', (tester) async {
        final store = await _load(courses, null);
        await pumpHome(tester, store, courses);
        final s = store.unlockState(courses);
        expect(s.isCourseOpen('classics'), isTrue);
        expect(s.isCourseOpen('garden'), isFalse);
        expect(find.byType(AlertDialog), findsNothing);
        // Locked cards show their star progress, and Time Attack shows a lock.
        expect(find.text('0/15'), findsOneWidget);
        expect(find.text('0/35'), findsOneWidget);
        // The star is an icon, not a ★ glyph Quicksand can't draw (PAP-127).
        final garden = find.ancestor(of: find.text('0/15'), matching: find.byType(Row)).first;
        expect(find.descendant(of: garden, matching: find.byIcon(Icons.star_rounded)), findsOneWidget);
        expect(find.textContaining('★'), findsNothing);
        expect(find.text('Time Attack'), findsOneWidget);
        expect(find.byIcon(Icons.lock_rounded), findsWidgets);
        // The locked course says what opens it.
        expect(find.bySemanticsLabel(RegExp('15 more stars to open Garden')), findsOneWidget);
      });

      testWidgets('a new player can always start a picture', (tester) async {
        final store = await _load(courses, null);
        final first = courses.first;
        expect(store.unlockState(courses).isCourseOpen(first.id), isTrue);
        expect(store.isLevelUnlocked(first, 0), isTrue);
        expect(store.isPuzzleUnlocked(first.levels.first, 0), isTrue);
        // And the first course card is really there to tap, and opens.
        await pumpHome(tester, store, courses);
        await tester.tap(find.text(first.title));
        await tester.pumpAndSettle();
        expect(find.byType(CourseScreen), findsOneWidget);
      });

      testWidgets('a new player can open Sort, and the course reopens on it (PAP-131)', (tester) async {
        addTearDown(CourseScreen.resetMode);
        final store = await _load(courses, null);
        final first = courses.first;
        Finder tabsOn(PlayMode m) => find.byWidgetPredicate((w) => w is PawSegmented<PlayMode> && w.selected == m);
        Future<void> openCourse() async {
          await tester.tap(find.text(first.title));
          await tester.pumpAndSettle();
        }

        Future<void> selectTab(String label) async {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }

        await pumpHome(tester, store, courses);
        await openCourse();
        await selectTab('Paint');
        expect(tabsOn(PlayMode.paint), findsOneWidget);
        expect(find.descendant(of: tabsOn(PlayMode.paint), matching: find.byIcon(Icons.lock_rounded)), findsNothing);

        await selectTab('Sort');
        expect(find.byType(SnackBar), findsNothing, reason: 'no locked hint');
        expect(tabsOn(PlayMode.sort), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await openCourse();
        expect(tabsOn(PlayMode.sort), findsOneWidget, reason: 'the remembered Sort tab stays open');
        expect(find.text('Play next'), findsOneWidget, reason: 'the first Sort picture is playable');
        await selectTab('Paint');
      });

      testWidgets('every gate opens at its condition and not before', (tester) async {
        // [id, finished Paint, finished Sort, stars per picture]
        final gates = <(String, int, int, int)>[
          (UnlockTables.modeDaily, 1, 0, 0),
          (UnlockTables.modeTimeAttack, 3, 3, 0),
          ('booster.bomb', 1, 0, 0),
          ('booster.wand', 3, 0, 0),
          ('booster.brush', 6, 0, 0),
        ];
        for (final (id, paint, sort, _) in gates) {
          final below =
              await _load(courses, _save(courses, paint: paint > 0 ? paint - 1 : 0, sort: sort > 0 ? sort - 1 : 0));
          expect(below.unlockState(courses).isUnlocked(id), isFalse, reason: '$id below its condition');
          final at = await _load(courses, _save(courses, paint: paint, sort: sort));
          expect(at.unlockState(courses).isUnlocked(id), isTrue, reason: '$id at its condition');
        }
        // Courses open with stars (3 per picture): Garden 15, Sweets 35, Cat Cafe 60.
        for (final (id, stars) in [('garden', 15), ('sweets', 35), ('catcafe', 60)]) {
          final below = await _load(courses, _save(courses, paint: (stars ~/ 3) - 1));
          expect(below.unlockState(courses).isCourseOpen(id), isFalse, reason: '$id below its stars');
          final at = await _load(courses, _save(courses, paint: (stars + 2) ~/ 3));
          expect(at.unlockState(courses).isCourseOpen(id), isTrue, reason: '$id at its stars');
        }
      });

      testWidgets('locked cards turn into open cards as stars arrive', (tester) async {
        var store = await _load(courses, _save(courses, paint: 1));
        await pumpHome(tester, store, courses);
        expect(find.text('3/15'), findsOneWidget);
        expect(find.text('3/35'), findsOneWidget);
        store = await _load(courses, _save(courses, paint: 5));
        await tester.pumpWidget(const SizedBox());
        await pumpHome(tester, store, courses);
        // Garden (15 stars) is open now: its locked card is gone, Sweets still shows progress.
        expect(find.text('15/15'), findsNothing);
        expect(find.text('15/35'), findsOneWidget);
      });

      testWidgets('gates open at their conditions', (tester) async {
        var store = await _load(courses, _save(courses, paint: 1, stars: 3));
        var s = store.unlockState(courses);
        expect(s.isModeOpen(UnlockTables.modeTimeAttack), isFalse);
        expect(s.isCourseOpen('garden'), isFalse);

        store = await _load(courses, _save(courses, paint: 5, sort: 3, stars: 3));
        s = store.unlockState(courses);
        expect(s.isCourseOpen('garden'), isTrue); // 5 pictures x 3 stars = 15
        expect(s.isModeOpen(UnlockTables.modeTimeAttack), isTrue);
      });

      testWidgets('a save with progress and nothing celebrated shows exactly one summary', (tester) async {
        final store = await _load(courses, _save(courses, paint: 20, sort: 3));
        await pumpHome(tester, store, courses);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.textContaining("You've unlocked"), findsOneWidget);
        await tester.tap(find.text("Let's paint"));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(store.unlockState(courses).summary, isEmpty);

        // Coming back later, from the saved file, shows nothing more.
        final reloaded = await ProgressStore.load(pictureCount: courses.fold<int>(0, (n, c) => n + c.puzzles.length));
        await tester.pumpWidget(const SizedBox());
        await pumpHome(tester, reloaded, courses);
        expect(find.byType(AlertDialog), findsNothing);
      });

      testWidgets('a save from the build before the gates keeps everything open', (tester) async {
        final store = await _load(courses, {
          ..._save(courses, paint: 1),
          'keptOpen': UnlockTables.legacyIds.toList(),
        });
        await pumpHome(tester, store, courses);
        expect(store.unlockState(courses).isCourseOpen('catcafe'), isTrue);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.byType(LockedSurface), findsNothing);
        expect(find.textContaining('more stars to open'), findsNothing);
      });

      testWidgets('a version 1 or 2 save starts over with the gates of a fresh install (PAP-78)', (tester) async {
        for (final version in [1, 2]) {
          final store = await _load(courses, _save(courses, version: version, paint: 20, sort: 3));
          final s = store.unlockState(courses);
          expect(s.isCourseOpen('catcafe'), isFalse, reason: 'version $version');
          expect(s.isModeOpen(UnlockTables.modeTimeAttack), isFalse, reason: 'version $version');
          expect(s.summary, isEmpty, reason: 'nothing to announce, version $version');
        }
      });

      testWidgets('courses that are not in the game yet are never announced', (tester) async {
        final store = await _load(courses, _save(courses, paint: 60, stars: 3)); // 180 stars
        final s = store.unlockState(courses);
        expect(s.isUnlocked('course.retro'), isTrue);
        expect(
            s.summary.any((id) => id == 'course.retro' || id == 'course.sea_world' || id == 'course.jungle'), isFalse);
      });

      testWidgets('a save from a newer build shows the notice', (tester) async {
        final store = await _load(courses, _save(courses, version: 9, paint: 1));
        await pumpHome(tester, store, courses);
        expect(find.textContaining('comes from a newer PawlyPaint'), findsOneWidget);
      });
    });
  }

  // PAP-137: the grid keeps the pop-in for a course that opens while Home is up.
  testWidgets('a course that opens while Home is up pops in once', (tester) async {
    final courses = buildCourses();
    final store = await _load(courses, null);
    await pumpHome(tester, store, courses);
    Finder gardenFade() => find.ancestor(
          of: find.descendant(of: find.byType(HomeScreen), matching: find.text('Garden')),
          matching: find.byType(Opacity),
        );
    // A course that is not popping in has no fade layer at all.
    double gardenOpacity() =>
        gardenFade().evaluate().isEmpty ? 1.0 : tester.widget<Opacity>(gardenFade().first).opacity;
    expect(gardenOpacity(), 1.0, reason: 'a locked course sits still');

    await tester.runAsync(() async {
      for (final p in courses.first.puzzles.take(5)) {
        await store.recordCompletion(PlayMode.paint.key(p.id), score: 100, stars: 3, seconds: 60);
      }
    });
    expect(store.unlockState(courses).isCourseOpen('garden'), isTrue, reason: '15 stars open Garden');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(gardenOpacity(), lessThan(1.0), reason: 'Garden pops in');
    await tester.pump(const Duration(milliseconds: 700));
    expect(gardenOpacity(), 1.0, reason: 'and settles');

    store.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(gardenOpacity(), 1.0, reason: 'a later rebuild does not replay it');
    expect(find.byKey(const ValueKey(('garden', false))), findsOneWidget,
        reason: 'Garden is no longer marked to pop in, so a new cell would not replay it');
  });

  testWidgets('with reduce motion a course that opens shows at once, with no pop-in', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final courses = buildCourses();
    final store = await _load(courses, null);
    await pumpHome(tester, store, courses);
    Finder gardenFade() => find.ancestor(
          of: find.descendant(of: find.byType(HomeScreen), matching: find.text('Garden')),
          matching: find.byType(Opacity),
        );
    double gardenOpacity() =>
        gardenFade().evaluate().isEmpty ? 1.0 : tester.widget<Opacity>(gardenFade().first).opacity;

    await tester.runAsync(() async {
      for (final p in courses.first.puzzles.take(5)) {
        await store.recordCompletion(PlayMode.paint.key(p.id), score: 100, stars: 3, seconds: 60);
      }
    });
    await tester.pump();
    expect(store.unlockState(courses).isCourseOpen('garden'), isTrue);
    expect(gardenOpacity(), 1.0, reason: 'no fade or scale with reduce motion, not even its first frame');

    store.notifyListeners();
    await tester.pump();
    expect(find.byKey(const ValueKey(('garden', false))), findsOneWidget,
        reason: 'the pop-in still counts as shown, so it never plays later');
  });

  testWidgets('Home scroll content is its own repaint layer', (tester) async {
    final courses = buildCourses();
    final store = await _load(courses, null);
    await pumpHome(tester, store, courses);
    final scroll = tester.widget<SingleChildScrollView>(
        find.descendant(of: find.byType(HomeScreen), matching: find.byType(SingleChildScrollView)).first);
    expect(scroll.child, isA<ConstrainedBox>());
    expect((scroll.child! as ConstrainedBox).child, isA<RepaintBoundary>(),
        reason: 'without its own layer every card repaints on each scroll frame');
  });

  // PAP-137: a grid cell keeps its locked and open behavior.
  testWidgets('a locked grid course shows its lock and hint; once open it shows stars and opens', (tester) async {
    final courses = buildCourses();
    final garden = courses.firstWhere((c) => c.id == 'garden');
    final store = await _load(courses, null);
    await pumpHome(tester, store, courses);
    Finder gardenCell() => find
        .ancestor(
          of: find.descendant(of: find.byType(HomeScreen), matching: find.text('Garden')),
          matching: find.byType(InkWell),
        )
        .first;

    expect(find.descendant(of: gardenCell(), matching: find.byIcon(Icons.lock_rounded)), findsOneWidget);
    expect(find.descendant(of: gardenCell(), matching: find.text('0/15')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Garden, locked\. 0 of 15 stars\. ')), findsOneWidget);
    await tester.tap(gardenCell());
    await tester.pump();
    expect(find.descendant(of: find.byType(SnackBar), matching: find.textContaining('Garden')), findsOneWidget);

    await tester.runAsync(() async {
      for (final p in courses.first.puzzles.take(5)) {
        await store.recordCompletion(PlayMode.paint.key(p.id), score: 100, stars: 3, seconds: 60);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final max = ProgressStore.maxStarsIn(garden.puzzles);
    expect(find.descendant(of: gardenCell(), matching: find.byIcon(Icons.lock_rounded)), findsNothing);
    expect(find.descendant(of: gardenCell(), matching: find.text('0/$max')), findsOneWidget);
    expect(find.bySemanticsLabel('Garden, 0 of $max stars'), findsOneWidget);
    await tester.tap(gardenCell());
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w is CourseScreen && w.course.id == 'garden'), findsOneWidget);
  });

  // PAP-137: the usual case: the course opens during a game, with Home covered.
  testWidgets('a course that opens while another screen covers Home pops in when she comes back', (tester) async {
    final courses = buildCourses();
    final store = await _load(courses, null);
    tester.view.physicalSize = const Size(900, 7000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MusicScope(
        music: music,
        child: ProgressScope(
          store: store,
          child: MaterialApp(navigatorObservers: [homeRouteObserver], home: HomeScreen(courses: courses)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    Finder gardenFade() => find.ancestor(
          of: find.descendant(of: find.byType(HomeScreen), matching: find.text('Garden')),
          matching: find.byType(Opacity),
        );
    // A course that is not popping in has no fade layer at all.
    double gardenOpacity() =>
        gardenFade().evaluate().isEmpty ? 1.0 : tester.widget<Opacity>(gardenFade().first).opacity;

    final nav = Navigator.of(tester.element(find.byType(HomeScreen)));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Painting'))));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final p in courses.first.puzzles.take(5)) {
        await store.recordCompletion(PlayMode.paint.key(p.id), score: 100, stars: 3, seconds: 60);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(gardenOpacity(), lessThan(1.0), reason: 'Garden pops in once Home is back on top');
    await tester.pumpAndSettle();
    expect(gardenOpacity(), 1.0, reason: 'and settles');
  });
}
