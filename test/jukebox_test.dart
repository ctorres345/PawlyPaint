import 'dart:io';

import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/sideload_songs.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/state/cosmetics.dart';
import 'package:pawlypaint/state/course_song_unlocks.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/ui/locked_item_row.dart';
import 'package:pawlypaint/ui/music_sheet.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-47: the café jukebox, one song for each course both builds ship, opened by finishing the course.
void main() {
  late MusicController music;
  setUp(() async {
    GlobalAudioplayersPlatformInterface.instance = _QuietGlobalAudio();
    SharedPreferences.setMockInitialValues({});
    music = await MusicController.load();
  });
  tearDown(() => music.dispose());

  JukeboxSong song(String courseId) => jukeboxSongOf(courseId)!;

  Future<void> finishInPaintAndSort(ProgressStore store, Iterable<Puzzle> pictures, {int stars = 1}) async {
    for (final (i, p) in pictures.indexed) {
      await store.recordCompletion(i.isEven ? p.id : PlayMode.sort.key(p.id), score: 1, stars: stars, seconds: 1);
    }
  }

  group('the songs', () {
    test('one for each shared course and none for a sideload-only course, each shipped under assets/music/', () {
      final shared = buildCourses(store: true).map((c) => c.id).toList();
      expect([for (final s in jukeboxSongs) s.courseId], shared);
      for (final id in sideloadOnlyCourseIds) {
        expect(jukeboxSongOf(id), isNull, reason: id);
      }
      for (final s in jukeboxSongs) {
        expect(s.asset, 'music/${s.id}.m4a');
        expect(File('assets/${s.asset}').existsSync(), isTrue, reason: s.asset);
      }
      final ids = [
        for (final s in <Song>[
          ...MusicTheme.values,
          ...rewardSongs,
          ...jukeboxSongs,
          ...sideloadCourseSongs(sideloadOnlyCourseIds),
        ])
          s.id,
        'menu',
      ];
      expect(ids.toSet(), hasLength(ids.length), reason: 'ids are the saved choice and the file names');
      final labels = [
        for (final s in <Song>[...rewardSongs, ...jukeboxSongs, ...sideloadCourseSongs(sideloadOnlyCourseIds)]) s.label
      ];
      expect(labels.toSet(), hasLength(labels.length));
    });

    test('the ids never change: they are the saved choice and the asset names', () {
      expect([
        for (final s in jukeboxSongs) s.id
      ], [
        'cozy-corner',
        'paw-parade',
        'petal-breeze',
        'candy-jar',
        'purring-latte',
        'snowy-window',
        'bubble-lagoon',
        'canopy-stroll',
        'pixel-picnic',
        'sunny-seedlings',
        'starlit-cards',
      ]);
    });

    test('finishedCourses wants every picture, and an empty course never counts', () {
      final courses = {
        'a': ['a1', 'a2'],
        'b': ['b1', 'b2'],
        'empty': <String>[],
      };
      expect(finishedCourses(courses, {'a1', 'a2', 'b1'}), {'a'});
      expect(finishedCourses(courses, {'a1', 'a2', 'b1', 'b2'}), {'a', 'b'});
    });
  });

  group('unlocking', () {
    test('finishing every picture opens the song, with any stars; one short keeps it closed', () async {
      final courses = buildCourses();
      final store = ProgressStore.memory(pictureCount: 160);
      final unbind = bindJukeboxSongs(store, music, courses);
      addTearDown(unbind);
      final animals = courses.firstWhere((c) => c.id == 'animals').puzzles;
      final garden = courses.firstWhere((c) => c.id == 'garden').puzzles;
      await finishInPaintAndSort(store, animals);
      await finishInPaintAndSort(store, garden.skip(1));
      expect(music.isOpen(song('animals')), isTrue);
      expect(music.isOpen(song('garden')), isFalse);
      expect(music.isOpen(song('classics')), isFalse);
      expect(music.shufflePool, contains(song('animals')));
      expect(music.shufflePool, isNot(contains(song('garden'))));

      await finishInPaintAndSort(store, [garden.first]);
      expect(music.isOpen(song('garden')), isTrue);
    });

    test('a course this build does not ship never opens its song', () async {
      final store = ProgressStore.memory(pictureCount: 160);
      final courses = buildCourses().where((c) => c.id != 'tarot').toList();
      final unbind = bindJukeboxSongs(store, music, courses);
      addTearDown(unbind);
      await finishInPaintAndSort(store, buildCourses().firstWhere((c) => c.id == 'tarot').puzzles);
      expect(music.isOpen(song('tarot')), isFalse);
    });

    test('a locked song cannot be picked; an open one can, and it survives a restart', () async {
      await music.setChoice(song('retro'));
      expect(music.choice, isNull);
      music.setFinishedCourses({'retro'});
      await music.setChoice(song('retro'));
      expect(music.effectiveChoice, song('retro'));
      music.enterGame('garden-tulip');
      expect(music.current, song('retro'), reason: 'it plays in any course, not just its own');
      music.leaveGame();

      final again = await MusicController.load();
      addTearDown(again.dispose);
      expect(again.choice, song('retro'));
      expect(again.effectiveChoice, isNull, reason: 'Random until the progress opens it again');
      again.setFinishedCourses({'retro'});
      expect(again.effectiveChoice, song('retro'));
    });

    test("a course's own pictures do not play its song before it opens", () {
      for (var i = 0; i < 20; i++) {
        music.enterGame('jungle-pic');
        expect(MusicTheme.values, contains(music.current));
        music.leaveGame();
      }
    });
  });

  group('music sheet', () {
    final courses = buildCourses(store: true);

    Future<ProgressStore> openSheet(WidgetTester tester, ProgressStore store,
        {Brightness brightness = Brightness.light, double textScale = 1, Size size = const Size(430, 932)}) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MusicScope(
        music: music,
        child: ProgressScope(
          store: store,
          child: MaterialApp(
            theme: pawTheme(brightness == Brightness.dark ? PawTokens.espresso : PawTokens.latte, brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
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
      return store;
    }

    Future<void> showRow(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
    }

    testWidgets('locked: one row for the course closest to done, and how many more', (tester) async {
      final store = ProgressStore.memory(pictureCount: 100);
      final garden = courses.firstWhere((c) => c.id == 'garden');
      await tester.runAsync(() => finishInPaintAndSort(store, garden.puzzles.take(3)));
      final unbind = bindJukeboxSongs(store, music, courses);
      addTearDown(unbind);
      await openSheet(tester, store);
      await showRow(tester, find.text('Café jukebox'));
      final row = find.widgetWithText(LockedItemRow, 'Garden song');
      await showRow(tester, row);
      expect(row, findsOneWidget);
      expect(find.text('Finish every picture in Garden'), findsOneWidget);
      expect(find.text('3/${garden.puzzles.length}'), findsOneWidget);
      expect(find.text('${courses.length - 1} more jukebox songs to unlock'), findsOneWidget);
      expect(find.text(song('garden').label), findsNothing, reason: 'its name stays a surprise');
      expect(
        tester.getSemantics(row),
        matchesSemantics(
            label: 'Garden song, locked. Finish every picture in Garden. 3 of ${garden.puzzles.length} done.'),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('open: the song can be picked, and picking it counts for Dressed up', (tester) async {
      final store = ProgressStore.memory(pictureCount: 100);
      final classics = courses.firstWhere((c) => c.id == 'classics');
      await tester.runAsync(() => finishInPaintAndSort(store, classics.puzzles));
      final unbind = bindJukeboxSongs(store, music, courses);
      addTearDown(unbind);
      await openSheet(tester, store);
      final label = song('classics').label;
      await showRow(tester, find.text(label));
      expect(find.text('Cozy Classics · ${song('classics').blurb}'), findsOneWidget);
      expect(find.widgetWithText(LockedItemRow, 'Animal Friends song'), findsOneWidget,
          reason: 'the next course, first in the list on a tie');
      await tester.runAsync(() async {
        await tester.tap(find.text(label));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await tester.pumpAndSettle();
      expect(music.choice, song('classics'));
      expect(store.secrets, contains(cosmeticUsedSecret));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('every song open: no locked row', (tester) async {
      music.setFinishedCourses({for (final c in courses) c.id});
      final store = ProgressStore.memory(pictureCount: 100);
      await openSheet(tester, store);
      for (final c in courses) {
        await showRow(tester, find.text(song(c.id).label));
      }
      expect(find.textContaining('more jukebox song'), findsNothing);
      expect(find.byWidgetPredicate((w) => w is LockedItemRow && w.name.endsWith(' song')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    for (final brightness in Brightness.values) {
      testWidgets('jukebox rows fit a 320 pt phone with text at 200% ($brightness)', (tester) async {
        music.setFinishedCourses({'classics', 'animals'});
        final store = ProgressStore.memory(pictureCount: 100);
        await openSheet(tester, store, brightness: brightness, textScale: 2, size: const Size(320, 640));
        await showRow(tester, find.text(song('animals').label));
        await showRow(tester, find.widgetWithText(LockedItemRow, 'Garden song'));
        await showRow(tester, find.textContaining('more jukebox songs'));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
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
