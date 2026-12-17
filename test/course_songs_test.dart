import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/sideload_songs.dart';
import 'package:pawlypaint/state/course_song_unlocks.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/music_sheet.dart';
import 'package:pawlypaint/ui/sort_screen.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-132: the special courses' songs play in their course and open everywhere once the course is mastered.
void main() {
  final songs = sideloadCourseSongs(sideloadOnlyCourseIds);
  CourseSong song(String id) => songs.firstWhere((s) => s.id == id);

  // Loaded outside the test body, as in the other music tests: the audio plugin is missing under
  // `flutter test`, and the controller only logs its errors.
  late MusicController music;
  setUp(() async {
    GlobalAudioplayersPlatformInterface.instance = _QuietGlobalAudio();
    SharedPreferences.setMockInitialValues({});
    music = await MusicController.load(courseSongs: songs);
  });
  tearDown(() => music.dispose());

  group('in-course playback', () {
    test("a course's pictures play only its songs, never the same twice in a row", () {
      final blocky = music.songsOf('minecraft').toSet();
      expect(blocky, hasLength(3));
      Song? last;
      final seen = <Song>{};
      for (var i = 0; i < 40; i++) {
        music.enterGame('minecraft-cow');
        expect(blocky, contains(music.current), reason: 'round $i');
        expect(music.current, isNot(last), reason: 'round $i');
        seen.add(music.current!);
        last = music.current;
        music.leaveGame();
      }
      expect(seen, blocky);
    });

    test('they play while the course is still locked, over the picked theme', () async {
      await music.setChoice(MusicTheme.hip);
      expect(music.openCourses, isEmpty);
      music.enterGame('kpop-encore');
      expect(music.songsOf('kpop'), contains(music.current));
      // Picking a theme in the sheet during the course keeps the course's song.
      final playing = music.current;
      await music.setChoice(MusicTheme.chill);
      expect(music.current, playing);
      music.leaveGame();
    });

    test('leaving the course goes back to the picked theme', () async {
      await music.setChoice(MusicTheme.fever);
      music.enterGame('vocaloid-leek');
      expect(music.songsOf('vocaloid'), contains(music.current));
      music.leaveGame();
      expect(music.current, isNull, reason: 'the menu song');
      music.enterGame('garden-tulip');
      expect(music.current, MusicTheme.fever);
      music.leaveGame();
    });

    test('a restart (two screens open at once) stays in the course', () {
      music.enterGame('minecraft-cow');
      music.enterGame('minecraft-cow');
      music.leaveGame();
      expect(music.songsOf('minecraft'), contains(music.current));
      music.leaveGame();
    });
  });

  group('unlocked songs', () {
    test('Random shuffles the themes, plus the songs of open courses only', () {
      expect(music.shufflePool, MusicTheme.values);
      music.setOpenCourses({'minecraft'});
      expect(music.shufflePool, [...MusicTheme.values, ...music.songsOf('minecraft')]);
      final seen = <Song>{};
      for (var i = 0; i < 80; i++) {
        music.enterGame('garden-tulip');
        seen.add(music.current!);
        music.leaveGame();
      }
      expect(seen, music.shufflePool.toSet());
    });

    test('a locked song cannot be picked; an open one can, and it survives a restart', () async {
      await music.setChoice(song('glow-bounce'));
      expect(music.choice, isNull);
      music.setOpenCourses({'vocaloid'});
      await music.setChoice(song('glow-bounce'));
      expect(music.choice, song('glow-bounce'));
      music.enterGame('garden-tulip');
      expect(music.current, song('glow-bounce'));
      music.leaveGame();

      final again = await MusicController.load(courseSongs: songs);
      addTearDown(again.dispose);
      expect(again.choice, song('glow-bounce'));
    });

    test('a saved song this build does not have falls back to Random', () async {
      SharedPreferences.setMockInitialValues({'music_choice': 'sneaker-club'});
      final store = await MusicController.load();
      addTearDown(store.dispose);
      expect(store.choice, isNull);
      store.enterGame('garden-tulip');
      expect(MusicTheme.values, contains(store.current));
      store.leaveGame();
    });

    test('a picked song whose course is locked again plays as Random', () async {
      SharedPreferences.setMockInitialValues({'music_choice': 'summer-snap'});
      final m = await MusicController.load(courseSongs: songs);
      addTearDown(m.dispose);
      expect(m.choice, song('summer-snap'));
      expect(m.effectiveChoice, isNull);
      m.enterGame('garden-tulip');
      expect(MusicTheme.values, contains(m.current));
      m.leaveGame();
      m.setOpenCourses({'kpop'});
      expect(m.effectiveChoice, song('summer-snap'));
    });
  });

  group('progress binding', () {
    test('3 stars on every picture opens the course, Paint or Sort; one short keeps another closed', () async {
      final courses = buildCourses();
      final store = await ProgressStore.load(pictureCount: 160);
      final unbind = bindCourseSongs(store, music, courses);
      addTearDown(unbind);
      expect(music.openCourses, isEmpty);

      final blocky = courses.firstWhere((c) => c.id == 'minecraft').puzzles;
      for (final (i, p) in blocky.indexed) {
        final key = i.isEven ? p.id : PlayMode.sort.key(p.id);
        await store.recordCompletion(key, score: 1, stars: 3, seconds: 1);
      }
      final stage = courses.firstWhere((c) => c.id == 'vocaloid').puzzles;
      for (final (i, p) in stage.indexed) {
        await store.recordCompletion(p.id, score: 1, stars: i == 0 ? 2 : 3, seconds: 1);
      }
      expect(music.openCourses, {'minecraft'});

      await store.recordCompletion(PlayMode.sort.key(stage.first.id), score: 1, stars: 3, seconds: 1);
      expect(music.openCourses, {'minecraft', 'vocaloid'});
    });
  });

  group('music sheet', () {
    final courses = buildCourses();

    Future<void> openSheet(WidgetTester tester, ProgressStore store) async {
      tester.view.physicalSize = const Size(430, 932) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MusicScope(
        music: music,
        child: ProgressScope(
          store: store,
          child: MaterialApp(
            theme: pawTheme(PawTokens.latte, Brightness.light),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showMusicSheet(context, courses: courses),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> showRow(WidgetTester tester, String text) async {
      await tester.scrollUntilVisible(find.text(text), 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
    }

    testWidgets('a locked course shows one card with its songs and what it needs; open songs can be picked',
        (tester) async {
      final store = (await tester.runAsync(() => ProgressStore.load(pictureCount: 160)))!;
      await openSheet(tester, store);
      for (final title in ['Blocky World', 'Virtual Stage', 'K-Pop Stage']) {
        await showRow(tester, '$title songs');
      }
      const blocky = 'Meadow Hop, Cozy Cabin, Berry Trail';
      await showRow(tester, blocky);
      final total = courses.firstWhere((c) => c.id == 'minecraft').puzzles.length;
      expect(find.text('Get 3 stars on every picture · 0 of $total'), findsNWidgets(3));
      expect(find.text('Meadow Hop'), findsNothing);
      await tester.tap(find.text(blocky));
      await tester.pumpAndSettle();
      expect(music.choice, isNull);

      music.setOpenCourses({'minecraft'});
      await tester.pumpAndSettle();
      expect(find.text(blocky), findsNothing);
      expect(find.text('Get 3 stars on every picture · 0 of $total'), findsNWidgets(2));
      expect(find.text('Marimba and soft guitar'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.text('Meadow Hop'));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await tester.pumpAndSettle();
      expect(music.choice, song('meadow-hop'));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Meadow Hop, Marimba and soft guitar')),
        isSemantics(isSelected: true, isButton: true, isEnabled: true),
      );
      // Still locked: Virtual Stage, read out with its course and songs.
      await showRow(tester, 'Glow Bounce, Starlight Swing, Skyline Encore');
      expect(
        tester.getSemantics(
            find.bySemanticsLabel('Virtual Stage songs, locked: Glow Bounce, Starlight Swing, Skyline Encore. '
                'Get 3 stars on every Virtual Stage picture, 0 of $total')),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a locked course counts her 3-star pictures', (tester) async {
      final store = (await tester.runAsync(() async {
        final s = await ProgressStore.load(pictureCount: 160);
        final kpop = courses.firstWhere((c) => c.id == 'kpop').puzzles;
        for (final p in kpop.take(4)) {
          await s.recordCompletion(PlayMode.sort.key(p.id), score: 1, stars: 3, seconds: 1);
        }
        return s;
      }))!;
      await openSheet(tester, store);
      final total = courses.firstWhere((c) => c.id == 'kpop').puzzles.length;
      await showRow(tester, 'Sneaker Club, Sugar Bounce, Summer Snap');
      expect(find.text('Get 3 stars on every picture · 4 of $total'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a picked song whose course is locked again shows Random as the selected row', (tester) async {
      await tester.runAsync(() async {
        music.setOpenCourses({'kpop'});
        await music.setChoice(song('summer-snap'));
      });
      music.setOpenCourses({});
      final store = (await tester.runAsync(() => ProgressStore.load(pictureCount: 160)))!;
      await openSheet(tester, store);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Random, A random song for each picture')),
        isSemantics(isSelected: true, isButton: true),
      );
      await tester.pumpWidget(const SizedBox());
    });

    for (final brightness in Brightness.values) {
      testWidgets('course rows fit a 320 pt phone with text at 200% ($brightness)', (tester) async {
        final store = (await tester.runAsync(() => ProgressStore.load(pictureCount: 160)))!;
        music.setOpenCourses({'kpop'});
        tester.view.physicalSize = const Size(320, 640) * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(MusicScope(
          music: music,
          child: ProgressScope(
            store: store,
            child: MaterialApp(
              theme: pawTheme(brightness == Brightness.dark ? PawTokens.espresso : PawTokens.latte, brightness),
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showMusicSheet(context, courses: courses),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        for (final text in ['Glow Bounce, Starlight Swing, Skyline Encore', 'Summer Snap', 'Sound effects']) {
          await showRow(tester, text);
          expect(tester.takeException(), isNull, reason: text);
        }
        for (final label in ['Music', 'Effects', 'Sound effects']) {
          final finder = find.text(label);
          final text = tester.widget<Text>(finder);
          final renderText = tester.renderObject<RenderParagraph>(finder);
          expect(renderText.didExceedMaxLines, isFalse, reason: '$label must not clip lines at 2.0x scale');
          final box = renderText.constraints.biggest;
          expect(renderText.size.height, lessThanOrEqualTo(box.height + 0.01),
              reason: '$label must not clip vertically at 2.0x scale');
          expect(text.data, label);
        }
        final sliders = find.byType(Slider);
        expect(sliders, findsNWidgets(2));
        expect(tester.getTopLeft(sliders.at(0)).dx, closeTo(tester.getTopLeft(sliders.at(1)).dx, 0.5),
            reason: 'Music and Effects slider tracks stay aligned');
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('a build without course songs shows no course rows', (tester) async {
      final plain = (await tester.runAsync(() => MusicController.load()))!;
      addTearDown(plain.dispose);
      final store = (await tester.runAsync(() => ProgressStore.load(pictureCount: 160)))!;
      tester.view.physicalSize = const Size(430, 932) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MusicScope(
        music: plain,
        child: ProgressScope(
          store: store,
          child: MaterialApp(
            theme: pawTheme(PawTokens.latte, Brightness.light),
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showMusicSheet(context, courses: courses),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Hip'), findsOneWidget);
      // The café jukebox (PAP-47) is in every build; the special courses' rows are not.
      for (final c in courses.where((c) => sideloadOnlyCourseIds.contains(c.id))) {
        expect(find.text('${c.title} songs'), findsNothing);
      }
      expect(find.textContaining('Get 3 stars on every picture'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('opening SortScreen from HomeScreen triggers no debug MusicScope assertion', (tester) async {
      final store = (await tester.runAsync(() => ProgressStore.load(pictureCount: 160)))!;
      final settings = AppSettings.memory();
      tester.view.physicalSize = const Size(430, 932) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(SettingsScope(
        settings: settings,
        child: MusicScope(
          music: music,
          child: ProgressScope(
            store: store,
            child: MaterialApp(
              theme: pawTheme(PawTokens.latte, Brightness.light),
              home: Builder(
                builder: (context) => Scaffold(
                  appBar: AppBar(actions: const [MusicButton()]),
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SortScreen(puzzle: courses.first.puzzles.first, store: store),
                      ),
                    ),
                    child: const Text('open sort'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open sort'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });
}

/// No audio plugin under `flutter test`: this stands in for the global audio setup, so loading the music
/// controller leaves no error behind for a later test.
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
