@Tags(['catalog'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/sideload_songs.dart';
import 'package:pawlypaint/logic/photo_frames.dart' show secretFrameId;
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/state/achievements.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/secrets.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/completion_sheet.dart';
import 'package:pawlypaint/ui/course_screen.dart';
import 'package:pawlypaint/ui/effect_clock.dart';
import 'package:pawlypaint/ui/gallery_screen.dart';
import 'package:pawlypaint/ui/game_screen.dart';
import 'package:pawlypaint/ui/home_screen.dart';
import 'package:pawlypaint/ui/music_sheet.dart';
import 'package:pawlypaint/ui/pettable_mochi.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/sort_screen.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart' show DockItem;
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:pawlypaint/ui/time_attack_screen.dart';
import 'package:pawlypaint/ui/unlock_celebration.dart';
import 'package:pawlypaint/ui/unlock_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-122: the screen catalog. Renders every screen, and every dialog and
/// sheet over the screen that opens it (PAP-128), light and dark, on a small
/// and a large phone, into `docs/screens/`. Not part of the default
/// run (`dart_test.yaml`). Regenerate with:
///
///     flutter test --flavor sideload --tags catalog --run-skipped --update-goldens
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
    'gallery': (_) => HomeScreen(courses: courses, initialTab: DockItem.gallery),
    'badges': (_) => HomeScreen(courses: courses, initialTab: DockItem.badges),
    'unlocks': (_) => HomeScreen(courses: courses, initialTab: DockItem.unlocks),
    'settings': (_) => const SettingsScreen(),
  };

  void openFinishSheet(WidgetTester tester, {List<SecretInfo> secrets = const []}) => unawaited(showCompletionSheet(
        tester.element(find.byType(GameScreen)),
        puzzle: puzzle,
        score: 1200,
        stars: 3,
        seconds: 95,
        mistakes: 1,
        isBest: true,
        bestCombo: 9,
        replayOrder: _oldSaveReplayOrder(puzzle),
        secrets: secrets,
      ));

  final dialogs = <String, _Dialog>{
    'time-attack-intro': _Dialog(
      shows: 'Time Attack!',
      'home',
      screens['home']!,
      (tester, _) => _tapText(tester, 'Race'),
      notIntroduced: {UnlockTables.modeTimeAttack},
    ),
    'daily-mode-sheet': _Dialog(
        shows: 'How do you want to play today?', 'home', screens['home']!, (tester, _) => _tapText(tester, 'Paint')),
    'music-sheet': _Dialog(shows: 'Music & sounds', 'home', screens['home']!, (tester, _) async {
      showMusicSheet(tester.element(find.byType(HomeScreen)));
    }),
    // PAP-132: Blocky World mastered (its songs open, one picked), the other courses still locked.
    'music-sheet-songs': _Dialog(shows: 'Blocky World songs', 'home', screens['home']!, (tester, _) async {
      final music = MusicScope.read(tester.element(find.byType(HomeScreen)));
      music.setOpenCourses({'minecraft'});
      await tester.runAsync(() => music.setChoice(music.songsOf('minecraft').first));
      showMusicSheet(tester.element(find.byType(HomeScreen)));
      await _settle(tester);
      await tester.ensureVisible(find.text('Blocky World songs'));
    }),
    // PAP-47: Cozy Classics and Animal Friends finished (their jukebox songs open, one picked), the rest locked.
    'music-sheet-jukebox': _Dialog(shows: 'Café jukebox', 'home', screens['home']!, (tester, _) async {
      final music = MusicScope.read(tester.element(find.byType(HomeScreen)));
      music.setFinishedCourses({'classics', 'animals'});
      await tester.runAsync(() => music.setChoice(jukeboxSongOf('animals')));
      showMusicSheet(tester.element(find.byType(HomeScreen)));
      await _settle(tester);
      await tester.ensureVisible(find.text('Café jukebox'));
    }),
    'paint-restart': _Dialog(shows: 'Start over?', 'paint', screens['paint']!, _startOver),
    'finish-sheet':
        _Dialog(shows: 'New best score', 'paint', screens['paint']!, (tester, _) async => openFinishSheet(tester)),
    // PAP-45: a picture finished after midnight that also completes a course's Extreme pictures.
    'finish-sheet-secret': _Dialog(shows: 'Secret found! Night owl', 'paint', screens['paint']!, (tester, store) async {
      await tester.runAsync(() => store.addSecret(secretFrameId));
      openFinishSheet(tester, secrets: [secretInfo(nightOwlSecret), secretInfo(secretFrameId)]);
      await _settle(tester);
      await tester.ensureVisible(find.text('Secret found! Night owl'));
    }),
    'replay': _Dialog(shows: 'How you painted it', 'finish sheet', screens['paint']!, (tester, _) async {
      openFinishSheet(tester);
      await _settle(tester);
      await _tapText(tester, 'Watch replay');
    }),
    'unlock-celebration': _Dialog(shows: 'New unlock', 'paint', screens['paint']!, (tester, store) async {
      await tester.runAsync(() => _paintUntilNextReward(store, all.skip(12)));
      expect(store.currentUnlocks.newRewards, isNotEmpty, reason: 'a reward opened');
      unawaited(celebrateNewRewards(tester.element(find.byType(GameScreen)), store));
    }),
    'sort-restart': _Dialog(shows: 'Start over?', 'sort', screens['sort']!, _startOver),
    'sort-time-up': _Dialog(
      shows: "Time's up!",
      'Time Attack Sort',
      (store) => SortScreen(puzzle: puzzle, store: store, seed: 1, timeAttack: Difficulty.easy),
      (tester, _) async {
        // No sound under `flutter test`; the buzzer would fail the test.
        MusicScope.read(tester.element(find.byType(SortScreen))).sfxOn = false;
        await _pumpUntilTimeUp(tester);
      },
      settleHost: false,
    ),
    'gallery-save-dialog': _Dialog(
      shows: 'PawlyPaint needs permission to add photos. You can allow it in Settings.',
      'gallery picture',
      (_) => PictureViewer(puzzle: puzzle, course: courses.first),
      (tester, _) async {
        // No photo library under `flutter test`: the app asks for access, as on a phone that said no.
        const gal = MethodChannel('gal');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(gal, (_) async => false);
        addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(gal, null));
        await _tapText(tester, 'Save to Photos');
      },
    ),
    'how-to-play-sheet': _Dialog(
        shows: 'Paint tutorial', 'settings', screens['settings']!, (tester, _) => _tapText(tester, 'How to play')),
    // PAP-45: ten pats on the Badges Mochi.
    'mochi-friend-dialog': _Dialog(shows: 'You found a secret!', 'badges', screens['badges']!, (tester, _) async {
      final mochi = find.byType(PettableMochi);
      await tester.ensureVisible(mochi);
      await tester.pump();
      for (var i = 0; i < mochiPatsNeeded; i++) {
        await tester.tap(mochi);
        await tester.pump(const Duration(milliseconds: 100));
      }
    }),
    'name-dialog': _Dialog(shows: 'Your name', 'badges', screens['badges']!, (tester, _) async {
      // EditableText's cursor timer asks for a frame every half second, so the dialog would never rest.
      EditableText.debugDeterministicCursor = true;
      addTearDown(() => EditableText.debugDeterministicCursor = false);
      await _tapText(tester, 'Name');
    }),
  };

  setUpAll(_loadFonts);
  tearDownAll(() => _rewriteReadmeWhenUpdatingGoldens(screens.keys, {
        for (final MapEntry(key: name, value: d) in dialogs.entries) name: d.hostName,
      }));

  // Loaded outside the test body, as in the other screen tests: the audio
  // plugin is missing under `flutter test`, and its errors must not fail a test.
  late MusicController music;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    music = await MusicController.load(courseSongs: sideloadCourseSongs(sideloadOnlyCourseIds));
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
  Future<ProgressStore> fixture({Set<String> notIntroduced = const {}}) async {
    final store = await ProgressStore.load(pictureCount: all.length);
    for (final p in all.take(12)) {
      await store.recordCompletion(p.id, score: 100, stars: 3, seconds: 60);
    }
    for (final p in all.take(3)) {
      await store.recordCompletion(PlayMode.sort.key(p.id), score: 100, stars: 2, seconds: 60);
    }
    await store.noteCombo(12);
    await store.recordTimeAttack(Difficulty.easy, won: true, score: 100, combo: 8, secondsLeft: 10);
    await _asReturningPlayer(store, courses, notIntroduced: notIntroduced);
    return store;
  }

  /// Renders [screen] on [fixture]'s save, opens [open] over it if given,
  /// and compares the result with `docs/screens/<file>`.
  void capture(String file, Widget Function(ProgressStore store) screen, Size size, Brightness brightness,
      {_Open? open, String? shows, bool settleHost = true, Set<String> notIntroduced = const {}}) {
    testWidgets(file, timeout: const Timeout(Duration(minutes: 2)), (tester) async {
      ProgressStore.clock = () => day;
      SharedPreferences.setMockInitialValues({
        'progress_v1': jsonEncode({'version': 3, 'seenTutorial': true, 'seenSortTutorial2': true}),
      });
      final (settings, store) = (await tester.runAsync(() async => (
            await AppSettings.load(),
            await fixture(notIntroduced: notIntroduced),
          )))!;
      _pinEffectClocksTo(tester, day);

      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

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
      if (settleHost) await _settle(tester);
      if (open != null) {
        await open(tester, store);
        await _settle(tester);
        final dialog = find.byWidgetPredicate((w) => w is Dialog || w is BottomSheet);
        expect(dialog, findsWidgets, reason: '$file shows a dialog or sheet');
        expect(find.descendant(of: dialog.last, matching: find.text(shows!)), findsOneWidget,
            reason: '$file shows "$shows" on top');
      }
      expect(tester.takeException(), isNull, reason: '$file renders without errors');
      await expectLater(find.byKey(const ValueKey('catalog')), matchesGoldenFile('../../docs/screens/$file'));
      expect(_pngSize(File('docs/screens/$file')), size, reason: '$file is saved at DPR 1');
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final MapEntry(key: sizeName, value: size) in sizes.entries) {
    for (final MapEntry(key: themeName, value: brightness) in themes.entries) {
      for (final MapEntry(key: name, value: screen) in screens.entries) {
        capture('$name-$themeName-$sizeName.png', screen, size, brightness);
      }
      for (final MapEntry(key: name, value: d) in dialogs.entries) {
        capture('$name-$themeName-$sizeName.png', d.host, size, brightness,
            open: d.open, shows: d.shows, settleHost: d.settleHost, notIntroduced: d.notIntroduced);
      }
    }
  }
}

typedef _Open = Future<void> Function(WidgetTester tester, ProgressStore store);

class _Dialog {
  const _Dialog(this.hostName, this.host, this.open,
      {required this.shows, this.settleHost = true, this.notIntroduced = const {}});

  final String hostName;
  final Widget Function(ProgressStore store) host;
  final _Open open;

  /// Text only this dialog or sheet shows, so a wrong tap fails the test.
  final String shows;

  /// False for a host that never rests, such as a running Time Attack clock.
  final bool settleHost;

  /// Modes and boosters still to be introduced, so their intro opens.
  final Set<String> notIntroduced;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await _scrollIntoBeing(tester, text);
  await tester.ensureVisible(find.text(text).first);
  await tester.pump();
  await tester.tap(find.text(text).first);
}

/// A long list builds its rows lazily, so a row below the fold has no widget until it is scrolled to.
Future<void> _scrollIntoBeing(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isNotEmpty) return;
  await tester.scrollUntilVisible(find.text(text), 300, scrollable: find.byType(Scrollable).first);
}

Future<void> _startOver(WidgetTester tester, ProgressStore _) async {
  await tester.tap(find.byType(PopupMenuButton<String>));
  await _settle(tester);
  await tester.tap(find.text('Start over').last);
}

List<int> _oldSaveReplayOrder(Puzzle puzzle) => [for (final cells in puzzle.cellsByColor) ...cells];

Future<void> _paintUntilNextReward(ProgressStore store, Iterable<Puzzle> unpainted) async {
  for (final p in unpainted) {
    if (store.currentUnlocks.newRewards.isNotEmpty) return;
    await store.recordCompletion(p.id, score: 100, stars: 3, seconds: 60);
  }
}

/// Fails if time has not run out after 900 pumped seconds.
Future<void> _pumpUntilTimeUp(WidgetTester tester) async {
  for (var second = 0; find.text("Time's up!").evaluate().isEmpty; second++) {
    if (second == 900) fail('time never ran out');
    await tester.pump(const Duration(seconds: 1));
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
/// intro or badge toast covers the screen. [notIntroduced] stay new.
Future<void> _asReturningPlayer(ProgressStore store, List<Course> courses,
    {Set<String> notIntroduced = const {}}) async {
  await store.markCelebrated(catchUpIds(store.currentUnlocks));
  for (final id in store.currentUnlocks.unlocked) {
    if (notIntroduced.contains(id)) continue;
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

Size _pngSize(File png) {
  final header = ByteData.sublistView(png.readAsBytesSync(), 16, 24);
  return Size(header.getUint32(0).toDouble(), header.getUint32(4).toDouble());
}

void _rewriteReadmeWhenUpdatingGoldens(Iterable<String> screens, Map<String, String> dialogs) {
  if (autoUpdateGoldenFiles) File('docs/screens/README.md').writeAsStringSync(_readme(screens, dialogs));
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

/// `docs/screens/README.md`: one row per screen, then one per dialog or sheet
/// with the screen it opens over, light and dark, small and large.
String _readme(Iterable<String> screens, Map<String, String> dialogs) {
  const columns = [('light', 'small'), ('dark', 'small'), ('light', 'large'), ('dark', 'large')];
  String images(String name) => [for (final (t, s) in columns) '<img src="$name-$t-$s.png" width="160">'].join(' | ');
  final header = [for (final (t, s) in columns) '$t, $s'].join(' | ');
  return [
    '# Screen catalog',
    '',
    'Every screen, and every dialog and sheet over the screen that opens it, light and dark,',
    'on a small (360×640) and a large (430×932) phone.',
    'Generated by `test/screen_catalog/` (PAP-122, PAP-128); don\'t edit these files by hand.',
    'Paint, Sort and Time Attack keep the light play theme in dark mode, as in the app.',
    '',
    'Regenerate on a Mac, with any PR that changes `lib/ui/`:',
    '',
    '```bash',
    'flutter test --flavor sideload --tags catalog --run-skipped --update-goldens',
    '```',
    '',
    '## Screens',
    '',
    '| Screen | $header |',
    '| --- |${' --- |' * columns.length}',
    for (final name in screens) '| $name | ${images(name)} |',
    '',
    '## Dialogs and sheets',
    '',
    'Left out: the Paint and Sort tutorials\' "You\'re ready!" dialogs, which only open at the end of a played tutorial,',
    'and the new-badge variant of the save dialog (the same dialog with a badge line), which needs a framed save',
    'that earns a badge.',
    '',
    '| Dialog or sheet | Over | $header |',
    '| --- | --- |${' --- |' * columns.length}',
    for (final MapEntry(key: name, value: host) in dialogs.entries) '| $name | $host | ${images(name)} |',
    '',
  ].join('\n');
}
