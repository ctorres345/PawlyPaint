import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/rewards.dart';
import 'package:pawlypaint/logic/photo_frames.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/state/achievements.dart';
import 'package:pawlypaint/state/cosmetics.dart';
import 'package:pawlypaint/state/course_song_unlocks.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/secrets.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/completion_sheet.dart';
import 'package:pawlypaint/ui/locked_item_row.dart';
import 'package:pawlypaint/ui/mochi_outfit.dart';
import 'package:pawlypaint/ui/music_sheet.dart';
import 'package:pawlypaint/ui/pettable_mochi.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProgressStore> _store(int threeStar) async {
  final store = ProgressStore.memory(pictureCount: UnlockTables.basePictureCount);
  for (var i = 0; i < threeStar; i++) {
    await store.recordCompletion('p$i', score: 900, stars: 3, seconds: 60);
  }
  return store;
}

Future<ProgressStore> _readOnly() async {
  SharedPreferences.setMockInitialValues({'progress_v1': '{"version":999}'});
  final store = await ProgressStore.load();
  expect(store.isReadOnly, isTrue);
  return store;
}

Course get _extremeCourse =>
    allCourses.firstWhere((c) => c.levels.any((l) => l.difficulty == Difficulty.extreme && l.puzzles.isNotEmpty));

List<Puzzle> _extremeOf(Course c) => [
      for (final l in c.levels)
        if (l.difficulty == Difficulty.extreme) ...l.puzzles,
    ];

Widget _app(Widget home, {ProgressStore? store, AppSettings? settings, Brightness brightness = Brightness.light}) =>
    SettingsScope(
      settings: settings ?? AppSettings.memory(),
      child: ProgressScope(
        store: store ?? ProgressStore.memory(),
        child: MaterialApp(
          theme: pawTheme(brightness == Brightness.dark ? PawTokens.espresso : PawTokens.latte, brightness),
          home: home,
        ),
      ),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProgressStore.clock = DateTime.now;
  });
  tearDown(() => ProgressStore.clock = DateTime.now);

  group('finish secrets', () {
    test('a picture finished between midnight and 1 am finds Night owl, once', () async {
      final store = ProgressStore.memory();
      expect(takeFinishSecrets(allCourses, store, DateTime(2026, 12, 16, 23, 59)), isEmpty);
      expect(takeFinishSecrets(allCourses, store, DateTime(2026, 12, 17, 1)), isEmpty);
      final found = takeFinishSecrets(allCourses, store, DateTime(2026, 12, 17, 0, 30));
      expect(found.map((s) => s.id), [nightOwlSecret]);
      expect(store.secrets, {nightOwlSecret});
      expect(takeFinishSecrets(allCourses, store, DateTime(2026, 12, 18, 0, 5)), isEmpty, reason: 'found once');
    });

    test('3 stars on every Extreme picture of a course reveals the hidden frame', () async {
      final store = ProgressStore.memory();
      final extreme = _extremeOf(_extremeCourse);
      expect(PhotoFrame.secret.isVisible(store.secrets), isFalse);
      for (final p in extreme.skip(1)) {
        await store.recordCompletion(p.id, score: 1, stars: 3, seconds: 1);
      }
      await store.recordCompletion(extreme.first.id, score: 1, stars: 2, seconds: 1);
      final noon = DateTime(2026, 12, 17, 12);
      expect(takeFinishSecrets(allCourses, store, noon), isEmpty);
      await store.recordCompletion(PlayMode.sort.key(extreme.first.id), score: 1, stars: 3, seconds: 1);
      expect(takeFinishSecrets(allCourses, store, noon).map((s) => s.id), [secretFrameId]);
      expect(PhotoFrame.secret.isVisible(store.secrets), isTrue);
      expect(PhotoFrame.secret.isOpen(store.currentUnlocks, store.secrets), isTrue);
      expect(takeFinishSecrets(allCourses, store, noon), isEmpty, reason: 'found once');
    });

    test('a read-only save finds nothing, so the reveal never repeats', () async {
      final store = await _readOnly();
      expect(takeFinishSecrets(allCourses, store, DateTime(2026, 12, 17, 0, 30)), isEmpty);
      expect(store.secrets, isEmpty);
    });

    test('secrets ride in the save, so they survive a copy to another phone', () async {
      final store = await ProgressStore.load();
      takeFinishSecrets(allCourses, store, DateTime(2026, 12, 17, 0, 30));
      await store.addSecret(mochiPatSecret);
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('progress_v1')!;
      expect((jsonDecode(raw) as Map)['secrets'], containsAll([nightOwlSecret, mochiPatSecret]));
      SharedPreferences.setMockInitialValues({'progress_v1': raw});
      final copy = await ProgressStore.load();
      expect(copy.secrets, containsAll([nightOwlSecret, mochiPatSecret]));
    });
  });

  group('secret badges', () {
    setUp(() {
      resetRegisteredBadges();
      registerSecretBadges();
    });
    tearDown(resetRegisteredBadges);

    test('Night owl is silver and Mochi\'s friend bronze, with their PAP-42 titles', () {
      expect(nightOwlBadge.tier, BadgeTier.silver);
      expect(nightOwlBadge.mochiTitle, 'Night Owl');
      expect(mochisFriendBadge.tier, BadgeTier.bronze);
      expect(mochisFriendBadge.mochiTitle, "Mochi's Bestie");
      final ids = achievementsFor(store: false, courses: allCourses).map((a) => a.id);
      expect(ids, containsAll(['night.owl', 'mochi.friend']));
      expect(achievementsFor(store: true, courses: allCourses).map((a) => a.id),
          containsAll(['night.owl', 'mochi.friend']));
    });

    test('each is awarded by its secret, and announced once', () async {
      final store = ProgressStore.memory();
      expect(earnedAchievements(allCourses, store), isNot(contains('night.owl')));
      takeFinishSecrets(allCourses, store, DateTime(2026, 12, 17, 0, 10));
      expect(takeNewAchievements(allCourses, store).map((a) => a.id), contains('night.owl'));
      await store.addSecret(mochiPatSecret);
      expect(takeNewAchievements(allCourses, store).map((a) => a.id), ['mochi.friend']);
      expect(takeNewAchievements(allCourses, store), isEmpty);
    });

    testWidgets('ten quick pats find the secret and announce the badge', (tester) async {
      var now = DateTime(2026, 12, 17, 15);
      ProgressStore.clock = () => now;
      final store = ProgressStore.memory();
      await tester.pumpWidget(
          _app(const Scaffold(body: Center(child: PettableMochi('mochi/waving.png', size: 64))), store: store));
      for (var i = 0; i < mochiPatsNeeded - 1; i++) {
        await tester.tap(find.byType(PettableMochi));
        now = now.add(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(store.secrets, isEmpty);
      await tester.tap(find.byType(PettableMochi));
      await tester.pumpAndSettle();
      expect(store.secrets, {mochiPatSecret});
      expect(find.text('You found a secret!'), findsOneWidget);
      expect(find.textContaining("New bronze badge: Mochi's friend"), findsOneWidget);
      expect(store.hasSeenBadge('mochi.friend'), isTrue, reason: 'not repeated on the next finished picture');
      await tester.tap(find.text('Purr!'));
      await tester.pumpAndSettle();

      for (var i = 0; i < mochiPatsNeeded; i++) {
        await tester.tap(find.byType(PettableMochi));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pumpAndSettle();
      expect(find.text('You found a secret!'), findsNothing);
    });

    testWidgets('slow taps start over', (tester) async {
      var now = DateTime(2026, 12, 17, 15);
      ProgressStore.clock = () => now;
      final store = ProgressStore.memory();
      await tester.pumpWidget(
          _app(const Scaffold(body: Center(child: PettableMochi('mochi/trophy.png', size: 72))), store: store));
      for (var i = 0; i < mochiPatsNeeded * 2; i++) {
        await tester.tap(find.byType(PettableMochi));
        now = now.add(i == 6 ? const Duration(seconds: 3) : const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 300));
        if (i == mochiPatsNeeded - 1) expect(store.secrets, isEmpty, reason: 'the pause broke the run');
      }
      await tester.pumpAndSettle();
      expect(store.secrets, {mochiPatSecret});
    });

    testWidgets('a read-only save keeps no secret and shows nothing', (tester) async {
      final store = (await tester.runAsync(_readOnly))!;
      await tester.pumpWidget(
          _app(const Scaffold(body: Center(child: PettableMochi('mochi/waving.png', size: 64))), store: store));
      for (var i = 0; i < mochiPatsNeeded; i++) {
        await tester.tap(find.byType(PettableMochi));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(store.secrets, isEmpty);
      expect(find.text('You found a secret!'), findsNothing);
    });

    testWidgets('screen readers find no unlabeled tap on Mochi', (tester) async {
      final handle = tester.ensureSemantics();
      final store = (await tester.runAsync(() => _store(0)))!;
      await tester.pumpWidget(
          _app(const Scaffold(body: Center(child: PettableMochi('mochi/waving.png', size: 64))), store: store));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('completion sheet', () {
    for (final brightness in Brightness.values) {
      testWidgets('a found secret shows on the sheet ($brightness)', (tester) async {
        tester.view.physicalSize = const Size(360, 800) * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final puzzle = _extremeCourse.puzzles.first;
        await tester.pumpWidget(_app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showCompletionSheet(context,
                  puzzle: puzzle,
                  score: 100,
                  stars: 3,
                  seconds: 60,
                  mistakes: 0,
                  isBest: true,
                  secrets: [secretInfo(nightOwlSecret)]),
              child: const Text('finish'),
            ),
          ),
          brightness: brightness,
        ));
        await tester.tap(find.text('finish'));
        await tester.pumpAndSettle();
        expect(find.text('Secret found! Night owl'), findsOneWidget);
        expect(find.byType(PettableMochi), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('secret song', () {
    late MusicController music;
    setUp(() async {
      GlobalAudioplayersPlatformInterface.instance = _QuietGlobalAudio();
      music = await MusicController.load();
    });
    tearDown(() => music.dispose());

    test('it ships under assets/music/ and its reward is in the PAP-14 tables at 50', () {
      for (final s in rewardSongs) {
        expect(File('assets/${s.asset}').existsSync(), isTrue, reason: s.asset);
        expect(UnlockTables.rewardById(s.rewardId), isNotNull, reason: s.rewardId);
      }
      expect(UnlockTables.rewardById(secretSong.rewardId)!.threshold, 50);
      expect(rewardInfo(UnlockTables.rewardById(secretSong.rewardId)!).ready, isTrue);
    });

    test('locked until 50 three-star pictures, then it can be picked and joins Random', () async {
      final store = await _store(49);
      final stop = bindRewardSongs(store, music);
      addTearDown(stop);
      expect(music.isOpen(secretSong), isFalse);
      expect(music.shufflePool, isNot(contains(secretSong)));
      await music.setChoice(secretSong);
      expect(music.choice, isNull, reason: 'a locked song cannot be picked');

      await store.recordCompletion('p49', score: 900, stars: 3, seconds: 60);
      expect(music.isOpen(secretSong), isTrue);
      expect(music.shufflePool, contains(secretSong));
      await music.setChoice(secretSong);
      expect(music.effectiveChoice, secretSong);
      final again = await MusicController.load();
      addTearDown(again.dispose);
      expect(again.choice, secretSong);
    });

    for (final brightness in Brightness.values) {
      testWidgets('the sheet keeps its name a secret until it opens ($brightness)', (tester) async {
        tester.view.physicalSize = const Size(360, 1400) * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final store = (await tester.runAsync(() => _store(12)))!;
        Future<void> open() async {
          await tester.pumpWidget(MusicScope(
            music: music,
            child: _app(
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => showMusicSheet(context, courses: const []),
                  child: const Text('open'),
                ),
              ),
              store: store,
              brightness: brightness,
            ),
          ));
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
        }

        await open();
        expect(find.text('Secret song'), findsOneWidget, reason: 'the header');
        expect(find.widgetWithText(LockedItemRow, 'Mystery tune'), findsOneWidget);
        expect(find.text('Unlocks at 50 pictures with 3 stars'), findsOneWidget);
        expect(find.text('Moonlight Purr'), findsNothing);

        music.setOpenRewards({secretSong.rewardId});
        await tester.pumpWidget(const SizedBox());
        await open();
        expect(find.byType(LockedItemRow), findsNothing);
        await tester.tap(find.text('Moonlight Purr'));
        await tester.pump();
        expect(music.choice, secretSong);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });

  group("Mochi's outfit", () {
    test('it opens at 80 three-star pictures and is worn only once picked', () async {
      final reward = UnlockTables.rewardById(mochiOutfitRewardId)!;
      expect(reward.threshold, 80);
      expect(rewardInfo(reward).ready, isTrue);
      expect(mochiOutfitOpen((await _store(79)).currentUnlocks), isFalse);
      expect(mochiOutfitOpen((await _store(80)).currentUnlocks), isTrue);
    });

    testWidgets('Mochi wears the beret only when picked and open', (tester) async {
      Future<bool> worn(ProgressStore store, bool picked) async {
        final settings = AppSettings.memory();
        await settings.setMochiOutfit(picked);
        await tester.pumpWidget(_app(const MochiArt('mochi/avatar.png', size: 64), store: store, settings: settings));
        return find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BeretPainter).evaluate().isNotEmpty;
      }

      final locked = (await tester.runAsync(() => _store(79)))!;
      final open = (await tester.runAsync(() => _store(80)))!;
      expect(await worn(open, false), isFalse);
      expect(await worn(locked, true), isFalse, reason: 'a copied save that never earned it');
      expect(await worn(open, true), isTrue);
    });

    testWidgets('the beret stays on her head when a parent forces a wide box', (tester) async {
      final settings = AppSettings.memory();
      await settings.setMochiOutfit(true);
      final store = (await tester.runAsync(() => _store(80)))!;
      await tester.pumpWidget(_app(
        const Center(child: SizedBox(width: 300, height: 72, child: MochiArt('mochi/celebrate.png', size: 72))),
        store: store,
        settings: settings,
      ));
      final beret = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BeretPainter);
      final image = find.byType(Image);
      expect(tester.getSize(beret), const Size.square(72));
      expect(tester.getCenter(beret), tester.getCenter(image));
    });

    test('poses without a spot never wear it, and the beret draws at any size', () {
      for (final path in ['mochi/trophy.png', 'mochi/thinking.png', 'mochi/music.png', 'mochi/sleeping.png']) {
        expect(beretSpots, isNot(contains(path)), reason: path);
      }
      for (final spot in beretSpots.values) {
        for (final size in [const Size(1, 1), const Size(36, 36), const Size(200, 200)]) {
          final recorder = ui.PictureRecorder();
          BeretPainter(spot).paint(Canvas(recorder), size);
          recorder.endRecording().dispose();
        }
      }
      for (final path in beretSpots.keys) {
        expect(File('assets/art/$path').existsSync(), isTrue, reason: path);
      }
    });

    test('the pick is saved', () async {
      final settings = await AppSettings.load();
      expect(settings.mochiOutfit, isFalse);
      await settings.setMochiOutfit(true);
      expect((await AppSettings.load()).mochiOutfit, isTrue);
    });

    group('Settings', () {
      late AppSettings settings;
      Future<void> pump(WidgetTester tester, ProgressStore store, {Brightness brightness = Brightness.light}) async {
        tester.view.physicalSize = const Size(360, 2600) * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        settings = AppSettings.memory();
        await tester.pumpWidget(_app(const SettingsScreen(), store: store, settings: settings, brightness: brightness));
        await tester.pump();
      }

      testWidgets('locked, it says what opens it', (tester) async {
        await pump(tester, (await tester.runAsync(() => _store(30)))!);
        expect(find.widgetWithText(LockedItemRow, 'Mochi outfit'), findsOneWidget);
        expect(find.text('Unlocks at 80 pictures with 3 stars'), findsOneWidget);
        expect(find.text(mochiOutfitName), findsNothing);
      });

      for (final brightness in Brightness.values) {
        testWidgets('open, picking the beret puts it on and earns Dressed up ($brightness)', (tester) async {
          resetRegisteredBadges();
          addTearDown(resetRegisteredBadges);
          registerDressedUpBadge();
          final store = (await tester.runAsync(() => _store(80)))!;
          await pump(tester, store, brightness: brightness);
          expect(find.text('Mochi outfit'), findsNothing);
          // Drill finishes have a Classic too; this is Mochi's.
          final classic = find.descendant(
              of: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_OutfitPicker'),
              matching: find.text('Classic'));
          expect(classic, findsOneWidget);
          await tester.tap(find.text(mochiOutfitName));
          await tester.pump();
          expect(settings.mochiOutfit, isTrue);
          expect(store.secrets, contains(cosmeticUsedSecret));
          await tester.tap(classic);
          await tester.pump();
          expect(settings.mochiOutfit, isFalse);
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}

class _QuietGlobalAudio extends GlobalAudioplayersPlatformInterface {
  @override
  Future<void> init() async {}

  @override
  Future<void> setGlobalAudioContext(AudioContext ctx) async {}

  @override
  Future<void> emitGlobalLog(String message) async {}

  @override
  Future<void> emitGlobalError(String code, String message) async {}

  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();
}
