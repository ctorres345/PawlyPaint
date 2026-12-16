import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/game_screen.dart';
import 'package:pawlypaint/ui/gem_style.dart';
import 'package:pawlypaint/ui/home_screen.dart';
import 'package:pawlypaint/ui/sort_screen.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:pawlypaint/ui/unlock_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-88: the hero cards on Home at large text, and closing the Fresh paint card.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // The real font, so hero cards and layout metrics match what players see.
    final bytes = File('assets/fonts/Quicksand.ttf').readAsBytesSync();
    await (FontLoader('Quicksand')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  final courses = buildCourses();
  final storeCourses = buildCourses(store: true);
  // Since Gardening (PAP-103) the store build fills 430x932 too, so two rows
  // of courses keep a short home page under test.
  final shortList = storeCourses.take(8).toList();
  final dailyHint = unlockCondition(UnlockTables.modeDaily);
  final raceHint = unlockCondition(UnlockTables.modeTimeAttack);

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
    bool reduceMotion = false,
    int painted = 0,
    int sorted = 0,
    List<Course>? shown,
    bool inProgress = false,
    String? playerName,
    DockItem tab = DockItem.home,
  }) async {
    final store = await ProgressStore.load(pictureCount: courses.fold<int>(0, (n, c) => n + c.puzzles.length));
    await tester.runAsync(() async {
      for (final p in courses.first.puzzles.take(painted)) {
        await store.recordCompletion(PlayMode.paint.key(p.id), score: 100, stars: 3, seconds: 60);
      }
      for (final p in courses.first.puzzles.take(sorted)) {
        await store.recordCompletion(PlayMode.sort.key(p.id), score: 100, stars: 3, seconds: 60);
      }
      if (inProgress) {
        final openPuzzle = courses.first.puzzles.first;
        final half = openPuzzle.cellCount ~/ 2;
        await store.saveGame(
          openPuzzle.id,
          SavedGame(
            signature: openPuzzle.signature,
            placed: '1' * half + '0' * (openPuzzle.cellCount - half),
            score: 100,
            combo: 0,
            mistakes: 0,
            seconds: 30,
          ),
        );
      }
    });
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final tokens = brightness == Brightness.dark ? PawTokens.espresso : PawTokens.latte;
    Widget app = ProgressScope(
      store: store,
      child: MaterialApp(
          theme: pawTheme(tokens, brightness), home: HomeScreen(courses: shown ?? courses, initialTab: tab)),
    );
    if (playerName != null) {
      final settings = AppSettings.memory()..playerName = playerName;
      app = SettingsScope(settings: settings, child: app);
    }
    await tester.pumpWidget(MusicScope(music: music, child: app));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
  }

  const dockClearance = PawDock.clearance;

  const tightest = (Size(320, 640), 2.0);
  const others = [(Size(360, 740), 2.0), (Size(412, 915), 2.0), (Size(360, 740), 1.3)];
  for (final ((size, scale), brightness) in [
    for (final c in [tightest, ...others]) (c, Brightness.light),
    (tightest, Brightness.dark),
  ]) {
    testWidgets('locked hero hints show in full at ${size.width.round()} pt, text ${scale}x ($brightness)',
        (tester) async {
      await launch(tester, size: size, scale: scale, brightness: brightness);
      expect(tester.takeException(), isNull);
      for (final hint in [dailyHint, raceHint]) {
        expect(find.text(hint), findsOneWidget, reason: 'a fresh install has both hero cards locked');
        _expectFullHeight(tester, hint);
        final text = tester.getRect(find.text(hint));
        final card = tester.getRect(_cardAround(hint));
        expect(text.bottom, lessThanOrEqualTo(card.bottom - PawSpace.md + 0.5), reason: '$hint runs out of its card');
      }
      final daily = tester.getRect(_cardAround(dailyHint));
      final race = tester.getRect(_cardAround(raceHint));
      expect(daily.height, closeTo(race.height, 0.5), reason: 'both hero cards share the row height');
      expect(daily.height, greaterThanOrEqualTo(176 - 0.5));
    });
  }

  testWidgets('an open Today\'s picture beside a locked Time Attack grows with it at text 2.0x', (tester) async {
    await launch(tester, size: const Size(360, 740), scale: 2.0, painted: 1);
    expect(tester.takeException(), isNull);
    expect(find.text(dailyHint), findsNothing, reason: "one finished picture opens Today's picture");
    _expectFullHeight(tester, raceHint);
    final text = tester.getRect(find.text(raceHint));
    expect(text.bottom, lessThanOrEqualTo(tester.getRect(_cardAround(raceHint)).bottom - PawSpace.md + 0.5));
    final race = tester.getRect(_cardAround(raceHint));
    final row = tester.getRect(find.ancestor(of: find.text(raceHint), matching: find.byType(IntrinsicHeight)).first);
    expect(race.height, closeTo(row.height, 0.5), reason: 'the open card stretches to the same height');
    expect(race.height, greaterThan(176));
  });

  // PAP-127: Home spacing from the PawSpace scale.
  for (final (size, section) in [(const Size(360, 640), PawSpace.xl), (const Size(390, 844), PawSpace.xxl)]) {
    testWidgets('Home gaps on ${size.width.round()}x${size.height.round()}', (tester) async {
      await launch(tester, size: size, painted: 1);
      expect(tester.takeException(), isNull);
      final nameplate = tester.getRect(find.byType(Nameplate));
      final tag = tester.getRect(find.byType(TagPill).first);
      expect(tag.top - nameplate.bottom, greaterThanOrEqualTo(PawSpace.md), reason: 'the hero tags clear the top bar');
      final hero = tester.getRect(_cardAround(raceHint));
      final header = tester.getRect(find.byType(StickerHeader).first);
      final now = tester.getRect(find.ancestor(of: find.text('Now painting'), matching: find.byType(HeroCard)));
      expect(header.top - hero.bottom, closeTo(section, 0.5), reason: 'hero row to the Courses header');
      expect(now.top - header.bottom, closeTo(PawSpace.xl, 0.5), reason: 'Courses header to its card');
    });
  }

  // PAP-137: every course but Now painting, four to a row, short last row centered.
  for (final (size, storeBuild, scale, extra, mode) in [
    (const Size(360, 640), false, 1.0, 0, ''),
    (const Size(430, 932), false, 1.0, 0, ''),
    (const Size(360, 640), true, 1.0, 0, ''),
    (const Size(430, 932), true, 1.0, 0, ''),
    (const Size(360, 640), false, 1.3, 0, ' (FM1: rows grow at large text)'),
    (const Size(430, 932), false, 1.0, 2, ' (FM3: a third row)'),
  ]) {
    testWidgets(
        'the ${storeBuild ? 'store' : 'sideload'} course grid on ${size.width.round()}x${size.height.round()}, '
        'text ${scale}x, $extra extra$mode', (tester) async {
      final base = buildCourses(store: storeBuild);
      final list = [
        ...base,
        for (var i = 0; i < extra; i++)
          Course(
            id: 'extra$i',
            title: 'Extra $i',
            subtitle: '',
            accent: base[i].accent,
            levels: base[i].levels,
          ),
      ];
      await launch(tester, size: size, scale: scale, shown: list);
      expect(tester.takeException(), isNull);
      final shelf = list.skip(1).toList();
      final cells = [
        for (final c in shelf)
          tester.getRect(find.ancestor(of: find.text(c.title), matching: find.byType(InkWell)).first),
      ];
      for (final (i, r) in cells.indexed) {
        final row = i ~/ 4;
        expect(r.top - cells.first.top, closeTo(row * (cells.first.height + PawSpace.xl), 0.5), reason: 'cell $i row');
      }
      expect(cells.first.left, closeTo(PawSpace.lg, 0.5), reason: 'a row starts at the page margin');
      expect(cells[3].right, closeTo(size.width - PawSpace.lg, 0.5), reason: 'and ends at it');
      final lastRow = cells.sublist((cells.length - 1) ~/ 4 * 4);
      final mid = (lastRow.first.left + lastRow.last.right) / 2;
      expect(mid, closeTo(size.width / 2, 0.5), reason: 'the last row is centered');
      for (final (i, c) in shelf.indexed) {
        final title = tester.renderObject<RenderParagraph>(find.text(c.title));
        expect(title.size.width, closeTo(title.getMaxIntrinsicWidth(double.infinity), 0.5),
            reason: '${c.title} is laid out in full, not clipped');
        expect(tester.getRect(find.text(c.title)).width, lessThanOrEqualTo(cells[i].width + 0.5),
            reason: '${c.title} is drawn inside its cell');
      }
      final captions = [
        for (final c in shelf)
          tester.getRect(find.ancestor(of: find.text(c.title), matching: find.byType(FittedBox)).first).bottom,
      ];
      for (final (i, b) in captions.indexed) {
        expect(b, closeTo(captions[i - i % 4], 0.5), reason: 'titles in a row line up');
      }
      expect(find.byType(ListView), findsNothing, reason: 'no sideways shelf');
    });
  }

  // PAP-137: the unlock strip scrolls with the page and never covers a course.
  for (final (size, label, shown) in [
    (const Size(360, 640), '', courses),
    (const Size(430, 932), '', courses),
    (const Size(430, 932), ' (store build)', storeCourses),
    (const Size(430, 932), ' (two rows of courses)', shortList),
  ]) {
    testWidgets('the unlock strip on ${size.width.round()}x${size.height.round()}$label', (tester) async {
      await launch(tester, size: size, shown: shown);
      final strip = tester.getRect(find.bySemanticsLabel(RegExp(r'^Unlocks\. ')));
      for (final c in shown.skip(1)) {
        final cell = tester.getRect(find.ancestor(of: find.text(c.title), matching: find.byType(InkWell)).first);
        expect(strip.overlaps(cell), isFalse, reason: 'the strip never covers ${c.title}');
        expect(strip.top, greaterThan(cell.bottom), reason: 'the strip follows ${c.title}');
      }
      if (identical(shown, shortList)) {
        expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent, 0,
            reason: 'two rows of courses still fit without scrolling');
        expect(strip.bottom, closeTo(size.height - dockClearance, 0.5),
            reason: 'a short page puts the strip just above the dock');
      } else {
        expect(strip.bottom, greaterThan(size.height - dockClearance),
            reason: 'a long page scrolls the strip below the fold');
      }
    });
  }

  testWidgets('with Keep painting the strip comes last and clears the dock at the end (FM2, FM4)', (tester) async {
    const size = Size(360, 640);
    await launch(tester, size: size, inProgress: true);
    expect(tester.takeException(), isNull);
    expect(find.text('Keep painting'), findsOneWidget);
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    final keep = tester.getRect(find.bySemanticsLabel(RegExp(r'percent painted$')));
    final strip = tester.getRect(find.bySemanticsLabel(RegExp(r'^Unlocks\. ')));
    final dock = tester.getRect(find.byType(PawDock));
    expect(strip.top, greaterThan(keep.bottom), reason: 'the strip follows Keep painting');
    expect(strip.bottom, closeTo(size.height - dockClearance, 0.5), reason: 'scrolled to the end, above the dock');
    expect(strip.bottom, lessThan(dock.top), reason: 'the dock never covers the last item');
  });

  testWidgets('top-bar buttons sit a small gap apart', (tester) async {
    await launch(tester);
    final nameplate = tester.getRect(find.byType(Nameplate));
    final music = tester.getRect(find.byType(SquareButton).at(0));
    final settings = tester.getRect(find.byType(SquareButton).at(1));
    expect(music.left - nameplate.right, closeTo(PawSpace.sm, 0.5));
    expect(settings.left - music.right, closeTo(PawSpace.sm, 0.5));
  });

  Finder wordmarkFinder({String? mode}) => find.byWidgetPredicate((w) {
        if (w is! Image) return false;
        final provider = w.image is ResizeImage ? (w.image as ResizeImage).imageProvider : w.image;
        if (provider is! AssetImage) return false;
        return mode == null
            ? provider.assetName.contains('brand/wordmark_')
            : provider.assetName.endsWith('brand/wordmark_$mode.png');
      });

  // PAP-126: wordmark shows on 360, 390 and 430 pt phones (light & dark),
  // with a 20-char player name, longest title, and 1.3x text scale.
  for (final width in [360.0, 390.0, 430.0]) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final mode = brightness == Brightness.dark ? 'dark' : 'light';
      testWidgets('the wordmark shows at ${width.round()} pt ($mode) without overflow', (tester) async {
        await launch(tester, size: Size(width, 844), brightness: brightness);
        expect(tester.takeException(), isNull);
        final wordmark = wordmarkFinder(mode: mode);
        expect(wordmark, findsOneWidget);
        expect(tester.getSize(wordmark).height, greaterThanOrEqualTo(15.0));
      });
    }

    for (final scale in [1.0, 1.3]) {
      testWidgets('20-char name and longest title fit at ${width.round()} pt, text ${scale}x', (tester) async {
        const longName = 'AlexandriaMontgomery';
        expect(longName.length, 20);
        await launch(tester, size: Size(width, 844), scale: scale, painted: 1, playerName: longName);
        expect(tester.takeException(), isNull);
        final wordmark = wordmarkFinder(mode: 'light');
        expect(wordmark, findsOneWidget);
        expect(tester.getSize(wordmark).height, greaterThanOrEqualTo(15.0));
        final pill = tester.getRect(find.byType(Nameplate));
        final nameText = find.descendant(of: find.byType(Nameplate), matching: find.text(longName));
        final titleText = find.descendant(of: find.byType(Nameplate), matching: find.text('Sparkle Kitten'));
        expect(nameText, findsOneWidget);
        expect(titleText, findsOneWidget);
        expect(tester.renderObject<RenderParagraph>(nameText).didExceedMaxLines, isFalse,
            reason: 'name line stays whole');
        for (final target in [nameText, titleText]) {
          final drawn = tester.getRect(target);
          expect(drawn.right, lessThanOrEqualTo(pill.right - PawSpace.sm + 0.5));
          expect(drawn.bottom, lessThanOrEqualTo(pill.bottom + 0.5));
        }
      });
    }
  }

  testWidgets('the wordmark hides below the minimum bar width (320 pt) without overflow', (tester) async {
    await launch(tester, size: const Size(320, 640));
    expect(tester.takeException(), isNull);
    expect(wordmarkFinder(), findsNothing);
  });

  testWidgets('at normal text the hero row stays 176 pt tall', (tester) async {
    await launch(tester);
    expect(tester.getRect(_cardAround(dailyHint)).height, closeTo(176, 0.5));
    expect(tester.getRect(_cardAround(raceHint)).height, closeTo(176, 0.5));
  });

  final card = find.text('New pictures, fresh start');
  final resetSave = {
    'progress_v1': jsonEncode({'version': 2, 'seenTutorial': true, 'seenSortTutorial2': true}),
  };

  testWidgets('closing the Fresh paint card slides the cards below up over several frames', (tester) async {
    SharedPreferences.setMockInitialValues(resetSave);
    await launch(tester);
    expect(card, findsOneWidget);
    final before = tester.getRect(_cardAround(dailyHint)).top;

    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final midway = tester.getRect(_cardAround(dailyHint)).top;
    expect(midway, lessThan(before), reason: 'the cards below start moving up');

    await tester.pumpAndSettle();
    expect(card, findsNothing);
    final after = tester.getRect(_cardAround(dailyHint)).top;
    expect(midway, greaterThan(after), reason: 'the move is spread over frames, not one jump');
    expect(after, lessThan(before - 26), reason: 'the card and its gap are both gone');
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Fresh paint tag above the card is not clipped', (tester) async {
    SharedPreferences.setMockInitialValues(resetSave);
    await launch(tester);
    final tag = find.text('Fresh paint!');
    final rect = tester.getRect(tag);
    var clips = 0;
    for (RenderObject? o = tester.renderObject(tag); o != null; o = o.parent) {
      if (o is! RenderBox) continue;
      final origin = o.localToGlobal(Offset.zero);
      Rect? clip;
      if (o is RenderClipRect) clip = (o.clipper?.getClip(o.size) ?? Offset.zero & o.size).shift(origin);
      if (o is RenderStack && o.clipBehavior != Clip.none) clip = origin & o.size;
      if (clip == null) continue;
      clips++;
      expect(clip.intersect(rect), rect, reason: '${o.runtimeType} cuts the tag');
    }
    expect(clips, greaterThan(0), reason: 'the walk reached the clips around the card');
  });

  testWidgets('with reduce motion the Fresh paint card closes at once', (tester) async {
    SharedPreferences.setMockInitialValues(resetSave);
    await launch(tester, reduceMotion: true);
    expect(card, findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pump();
    await tester.pump();
    expect(card, findsNothing);
  });

  group('PAP-111 Home polish', () {
    for (final (brightness, tokens) in [
      (Brightness.light, PawTokens.latte),
      (Brightness.dark, PawTokens.espresso),
    ]) {
      for (final tab in [DockItem.home, DockItem.gallery]) {
        testWidgets('active ${tab.label} dock tab wraps its icon in a 44x44 surface circle ($brightness)',
            (tester) async {
          await launch(tester, brightness: brightness, tab: tab);
          expect(tester.takeException(), isNull);
          final backing = find.descendant(
            of: find.byType(PawDock),
            matching: find.byWidgetPredicate((w) {
              if (w is! Container) return false;
              final d = w.decoration;
              return d is BoxDecoration &&
                  d.shape == BoxShape.circle &&
                  d.color == tokens.surface &&
                  w.constraints == BoxConstraints.tight(const Size(44, 44));
            }),
          );
          expect(backing, findsOneWidget, reason: 'only the active dock tab gets the 44x44 circular surface backing');
        });
      }

      testWidgets("Today's picture mystery thumb uses themed checkerboard colors ($brightness)", (tester) async {
        await launch(tester, brightness: brightness, painted: 1);
        expect(tester.takeException(), isNull);
        final painter = tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((w) => w.painter)
            .whereType<PuzzleThumbPainter>()
            .first;
        if (brightness == Brightness.dark) {
          expect(painter.hidden, PawTokens.espresso.tint);
          expect(painter.hiddenAlt, PawTokens.espresso.desk);
        } else {
          expect(painter.hidden, PawTokens.latte.desk);
          expect(painter.hiddenAlt, PawTokens.latte.deskLine);
        }
      });

      testWidgets('locked Time Attack shows 0/3 Sort progress with contrasting track ($brightness)', (tester) async {
        await launch(tester, brightness: brightness);
        expect(tester.takeException(), isNull);
        final lockedCard = _cardAround(raceHint);
        expect(find.descendant(of: lockedCard, matching: find.text('0/3 Sort')), findsOneWidget);
        final bar = tester.widget<PawBar>(find.descendant(of: lockedCard, matching: find.byType(PawBar)));
        expect(bar.value, 0.0);
        expect(bar.track, brightness == Brightness.dark ? PawTokens.espresso.bg : PawTokens.latte.surface);
        expect(find.bySemanticsLabel(RegExp(r'Time Attack, locked\..*0 of 3 Sort finished')), findsOneWidget);
      });
    }

    for (final (sorted, expectedLabel, expectedValue) in [
      (1, '1/3 Sort', 1 / 3),
      (2, '2/3 Sort', 2 / 3),
    ]) {
      testWidgets('locked Time Attack updates to $expectedLabel after $sorted Sort completion(s)', (tester) async {
        await launch(tester, sorted: sorted);
        expect(tester.takeException(), isNull);
        final lockedCard = _cardAround(raceHint);
        expect(find.descendant(of: lockedCard, matching: find.text(expectedLabel)), findsOneWidget);
        final bar = tester.widget<PawBar>(find.descendant(of: lockedCard, matching: find.byType(PawBar)));
        expect(bar.value, closeTo(expectedValue, 1e-6));
        expect(find.bySemanticsLabel(RegExp('Time Attack, locked\\..*$sorted of 3 Sort finished')), findsOneWidget);
      });
    }

    for (final (size, label, shown) in [
      (const Size(430, 932), ' (store build)', storeCourses),
      (const Size(430, 932), ' (two rows of courses)', shortList),
      (const Size(430, 932), '', courses),
      (const Size(360, 640), '', courses)
    ]) {
      testWidgets(
          'unlock strip keeps >= PawSpace.md visual clearance above raised dock button on ${size.width.round()}x${size.height.round()}$label',
          (tester) async {
        await launch(tester, size: size, shown: shown);
        final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        final strip = tester.getRect(find.bySemanticsLabel(RegExp(r'^Unlocks\. ')));
        final raised = tester.getRect(
          find.byWidgetPredicate((w) => w is Container && w.constraints == BoxConstraints.tight(const Size(84, 78))),
        );
        const stripLip = 3.0;
        expect(raised.top - (strip.bottom + stripLip), greaterThanOrEqualTo(PawSpace.md - 0.5));
      });
    }
  });

  group('PAP-141 Now painting and Keep painting (Paint & Sort)', () {
    Map<String, dynamic> sortHalf(Puzzle p) {
      final half = p.cellCount ~/ 2;
      return {
        'signature': p.signature,
        'board': String.fromCharCodes([for (var i = 0; i < p.cellCount; i++) i < half ? 0x41 + p.cells[i] : 0x2E]),
        'tray': String.fromCharCodes([for (var i = half; i < p.cellCount; i++) 0x41 + p.cells[i]]),
        'shakes': 0,
        'mistakes': 0,
        'placed': 4,
        'seconds': 20,
        'relaxed': false,
        'bestCombo': 2,
        'comboBonus': 10,
      };
    }

    Future<ProgressStore> launchWithMixed(
      WidgetTester tester, {
      Size size = const Size(360, 640),
      double scale = 1.0,
      Brightness brightness = Brightness.light,
      bool includeMixed = true,
      String? finishedCourseId,
    }) async {
      final store = await ProgressStore.load(pictureCount: courses.fold<int>(0, (n, c) => n + c.puzzles.length));
      await tester.runAsync(() async {
        if (finishedCourseId != null) {
          final target = courses.firstWhere((c) => c.id == finishedCourseId);
          await store.recordCompletion(
            target.puzzles.first.id,
            score: 120,
            stars: 3,
            seconds: 40,
            courseId: target.id,
          );
        }
        if (includeMixed) {
          final paintPuzzle = courses.first.puzzles.first;
          final sortPuzzle = courses[1].puzzles.first;
          final half = paintPuzzle.cellCount ~/ 2;
          ProgressStore.clock = () => DateTime(2026, 12, 7, 10, 0);
          await store.saveGame(
            paintPuzzle.id,
            SavedGame(
              signature: paintPuzzle.signature,
              placed: '1' * half + '0' * (paintPuzzle.cellCount - half),
              score: 100,
              combo: 0,
              mistakes: 0,
              seconds: 30,
            ),
            courseId: courses.first.id,
          );
          ProgressStore.clock = () => DateTime(2026, 12, 7, 10, 5);
          await store.saveSort(sortPuzzle.id, sortHalf(sortPuzzle), courseId: courses[1].id);
        }
        await store.markCelebrated(catchUpIds(store.unlockState(courses)));
      });
      addTearDown(() => ProgressStore.clock = DateTime.now);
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
            settings: AppSettings.memory(),
            child: ProgressScope(
              store: store,
              child: MaterialApp(theme: pawTheme(tokens, brightness), home: HomeScreen(courses: courses)),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      return store;
    }

    for (final (size, scale, brightness) in [
      (const Size(360, 640), 1.0, Brightness.light),
      (const Size(360, 640), 1.0, Brightness.dark),
      (const Size(360, 640), 2.0, Brightness.light),
      (const Size(360, 640), 2.0, Brightness.dark),
      (const Size(430, 932), 1.0, Brightness.light),
      (const Size(430, 932), 1.0, Brightness.dark),
    ]) {
      testWidgets(
          'Keep painting renders Paint + Sort cards with Sort pill without overflow at '
          '${size.width.round()}x${size.height.round()}, ${scale}x ($brightness)', (tester) async {
        await launchWithMixed(tester, size: size, scale: scale, brightness: brightness);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Keep painting'), findsOneWidget);
        expect(find.text('2 in progress'), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp(r'Sort, \d+ percent sorted$')), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp(r'percent painted$')), findsOneWidget);
        expect(find.text('Sort'), findsOneWidget);
      });
    }

    testWidgets('tapping a Sort Keep painting card opens SortScreen', (tester) async {
      await launchWithMixed(tester, size: const Size(430, 932));
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(RegExp(r'Sort, \d+ percent sorted$')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SortScreen), findsOneWidget);
    });

    testWidgets('tapping a Paint Keep painting card opens GameScreen', (tester) async {
      await launchWithMixed(tester, size: const Size(430, 932));
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(RegExp(r'percent painted$')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('Now painting shows the recently played open course after finishing a picture there', (tester) async {
      await launchWithMixed(tester, size: const Size(430, 932), includeMixed: false, finishedCourseId: courses[1].id);
      expect(find.bySemanticsLabel(RegExp('^Now painting: ${courses[1].title},')), findsOneWidget);
    });
  });
}

/// The visible locked hero card that holds [hint].
Finder _cardAround(String hint) => find.ancestor(of: find.text(hint), matching: find.byType(LockedSurface)).first;

/// Fails when [hint] is laid out shorter than its whole text needs, so it is cut or ellipsized.
void _expectFullHeight(WidgetTester tester, String hint) {
  final p = tester.renderObject<RenderParagraph>(find.text(hint));
  final full = TextPainter(text: p.text, textDirection: p.textDirection, textScaler: p.textScaler)
    ..layout(maxWidth: p.size.width);
  addTearDown(full.dispose);
  expect(p.size.height, greaterThanOrEqualTo(full.height - 0.5), reason: '$hint is cut off');
}
