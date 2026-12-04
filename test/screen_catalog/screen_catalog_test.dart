@Tags(['catalog'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/state/achievements.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/badges_screen.dart';
import 'package:pawlypaint/ui/course_screen.dart';
import 'package:pawlypaint/ui/effect_clock.dart';
import 'package:pawlypaint/ui/gallery_screen.dart';
import 'package:pawlypaint/ui/game_screen.dart';
import 'package:pawlypaint/ui/home_screen.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/sort_screen.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:pawlypaint/ui/time_attack_screen.dart';
import 'package:pawlypaint/ui/unlock_ui.dart';
import 'package:pawlypaint/ui/unlocks_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-122: the screen catalog. Renders every screen, light and dark, on a
/// small and a large phone, into `docs/screens/`. Not part of the default
/// run (`dart_test.yaml`). Regenerate with:
///
///     flutter test --tags catalog --run-skipped --update-goldens
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final courses = buildCourses();
  final all = [for (final c in courses) ...c.puzzles];
  final puzzle = courses.first.puzzles.first;

  /// A fixed day, so the daily picture and daily Time Attack never change.
  final day = DateTime(2026, 12, 1, 10);

  const sizes = {'small': Size(360, 640), 'large': Size(430, 932)};
  const themes = {'light': Brightness.light, 'dark': Brightness.dark};

  final screens = <String, Widget Function(ProgressStore store)>{
    'home': (_) => HomeScreen(courses: courses),
    'course': (_) => CourseScreen(course: courses.first),
    'paint': (store) => GameScreen(puzzle: puzzle, store: store),
    'sort': (store) => SortScreen(puzzle: puzzle, store: store, seed: 1),
    'time-attack': (_) => TimeAttackScreen(courses: courses),
    'gallery': (_) => GalleryScreen(courses: courses),
    'badges': (_) => BadgesScreen(courses: courses),
    'unlocks': (_) => const UnlocksScreen(),
    'settings': (_) => const SettingsScreen(),
  };

  setUpAll(_loadFonts);
  tearDownAll(() => _rewriteReadmeWhenUpdatingGoldens(screens.keys));

  // Loaded outside the test body, as in the other screen tests: the audio
  // plugin is missing under `flutter test`, and its errors must not fail a test.
  late MusicController music;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    music = await MusicController.load();
  });
  tearDown(() => music.dispose());

  final originalClock = ProgressStore.clock;
  final originalElapsed = EffectClock.newElapsed;
  final originalWallNow = EffectClock.wallNow;
  tearDown(() {
    ProgressStore.clock = originalClock;
    EffectClock.newElapsed = originalElapsed;
    EffectClock.wallNow = originalWallNow;
  });

  /// A lived-in save: 12 pictures painted with 3 stars, 3 of them sorted,
  /// a 12 combo and a Time Attack win, all on [day].
  Future<ProgressStore> fixture() async {
    final store = await ProgressStore.load(pictureCount: all.length);
    for (final p in all.take(12)) {
      await store.recordCompletion(p.id, score: 100, stars: 3, seconds: 60);
    }
    for (final p in all.take(3)) {
      await store.recordCompletion(PlayMode.sort.key(p.id), score: 100, stars: 2, seconds: 60);
    }
    await store.noteCombo(12);
    await store.recordTimeAttack(Difficulty.easy, won: true, score: 100, combo: 8, secondsLeft: 10);
    await _asReturningPlayer(store, courses);
    return store;
  }

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final MapEntry(key: sizeName, value: size) in sizes.entries) {
      for (final MapEntry(key: themeName, value: brightness) in themes.entries) {
        final file = '$name-$themeName-$sizeName.png';
        testWidgets(file, timeout: const Timeout(Duration(minutes: 1)), (tester) async {
          ProgressStore.clock = () => day;
          SharedPreferences.setMockInitialValues({
            'progress_v1': jsonEncode({'version': 3, 'seenTutorial': true, 'seenSortTutorial2': true}),
          });
          final (settings, store) = (await tester.runAsync(() async => (
                await AppSettings.load(),
                await fixture(),
              )))!;
          _pinEffectClocksTo(tester, day);

          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          _ignoreDebugMusicScopeAssertion();

          final tokens = brightness == Brightness.dark ? PawTokens.espresso : PawTokens.latte;
          await tester.pumpWidget(RepaintBoundary(
            key: const ValueKey('catalog'),
            child: SettingsScope(
              settings: settings,
              child: MusicScope(
                music: music,
                child: ProgressScope(
                  store: store,
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: pawTheme(tokens, brightness),
                    navigatorObservers: [homeRouteObserver],
                    home: screen(store),
                  ),
                ),
              ),
            ),
          ));
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: '$file renders without errors');
          await expectLater(find.byKey(const ValueKey('catalog')), matchesGoldenFile('../../docs/screens/$file'));
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}

/// Pumps a second at a time, decoding every image, until the screen asks
/// for no more frames: entry animations and shimmer have stopped. Fails if an
/// image did not load (the app would quietly draw Mochi in its place) or if
/// the screen never rests.
Future<void> _settle(WidgetTester tester) async {
  final failed = <String>{};
  Future<void> decodeImages() => tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          final image = (e.widget as Image).image;
          await precacheImage(image, e, onError: (error, _) => failed.add('$image: $error'));
        }
      });
  for (var second = 1; second <= 60; second++) {
    await decodeImages();
    await tester.pump(const Duration(seconds: 1));
    if (second >= 3 && !tester.binding.hasScheduledFrame) break;
    if (second == 60) fail('the screen still asks for frames after 60 s');
  }
  await decodeImages();
  await tester.pump();
  expect(failed, isEmpty, reason: 'every image on the screen loads');
}

/// Sets up [store] as a returning player's device: everything earned so far
/// was already celebrated and introduced, so no catch-up dialog, booster
/// intro or badge toast covers the screen.
Future<void> _asReturningPlayer(ProgressStore store, List<Course> courses) async {
  await store.markCelebrated(catchUpIds(store.currentUnlocks));
  for (final id in store.currentUnlocks.unlocked) {
    if (id.startsWith('mode.') || id.startsWith('booster.')) await store.markIntroduced(id);
  }
  await baselineBadges(courses, store);
}

/// Runs the effect clocks on the test's fake time, with the wall clock
/// starting at [day].
void _pinEffectClocksTo(WidgetTester tester, DateTime day) {
  EffectClock.newElapsed = () {
    final start = tester.binding.clock.now();
    return () => tester.binding.clock.now().difference(start);
  };
  final t0 = tester.binding.clock.now();
  EffectClock.wallNow = () => day.add(tester.binding.clock.now().difference(t0));
}

void _ignoreDebugMusicScopeAssertion() {
  final onError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.context.toString().contains('MusicController')) return;
    onError?.call(details);
  };
  addTearDown(() => FlutterError.onError = onError);
}

void _rewriteReadmeWhenUpdatingGoldens(Iterable<String> screens) {
  if (autoUpdateGoldenFiles) File('docs/screens/README.md').writeAsStringSync(_readme(screens));
}

/// Loads every font in the app's font manifest (Quicksand and the Material
/// icons), so text and icons draw as in the app, not as test boxes.
Future<void> _loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// `docs/screens/README.md`: one row per screen, light and dark, small and large.
String _readme(Iterable<String> screens) {
  const columns = [('light', 'small'), ('dark', 'small'), ('light', 'large'), ('dark', 'large')];
  return [
    '# Screen catalog',
    '',
    'Every screen, light and dark, on a small (360×640) and a large (430×932) phone.',
    'Generated by `test/screen_catalog/` (PAP-122); don\'t edit these files by hand.',
    'Paint, Sort and Time Attack keep the light play theme in dark mode, as in the app.',
    '',
    'Regenerate on a Mac, with any PR that changes `lib/ui/`:',
    '',
    '```bash',
    'flutter test --tags catalog --run-skipped --update-goldens',
    '```',
    '',
    '| Screen | ${[for (final (t, s) in columns) '$t, $s'].join(' | ')} |',
    '| --- |${' --- |' * columns.length}',
    for (final name in screens)
      '| $name | ${[for (final (t, s) in columns) '<img src="$name-$t-$s.png" width="160">'].join(' | ')} |',
    '',
  ].join('\n');
}
