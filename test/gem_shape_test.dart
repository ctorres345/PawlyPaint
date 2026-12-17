import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/state/achievements.dart';
import 'package:pawlypaint/state/cosmetics.dart';
import 'package:pawlypaint/state/game_controller.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/board.dart';
import 'package:pawlypaint/ui/gem_style.dart';
import 'package:pawlypaint/ui/locked_item_row.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _allLooks = [
  for (final s in GemShape.values)
    for (final f in GemFinish.values) DrillLook(s, f),
];

Future<ProgressStore> _store(int threeStar) async {
  final store = ProgressStore.memory(pictureCount: UnlockTables.basePictureCount);
  for (var i = 0; i < threeStar; i++) {
    await store.recordCompletion('p$i', score: 900, stars: 3, seconds: 60);
  }
  return store;
}

/// The drill look travels with the paints (PAP-24, PAP-46): there is no
/// global, so a painter built with new paints must draw and cache in the new
/// shape and finish. Heart and the four finishes open with 3-star pictures.
void main() {
  final puzzle = allCourses.first.puzzles.first;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('forPuzzle gives every color the requested look', () {
    for (final look in _allLooks) {
      expect(GemPaints.forPuzzle(puzzle, look).every((g) => g.look == look), isTrue, reason: '$look');
    }
  });

  test('the spot paints keep the true color with every finish, so empty spots still say which color goes there', () {
    final classic = GemPaints(Colors.red);
    for (final f in GemFinish.values) {
      final g = GemPaints(Colors.red, look: DrillLook(GemShape.square, f));
      expect(g.pale.color, classic.pale.color, reason: f.name);
      expect(g.dim.color, classic.dim.color, reason: f.name);
    }
  });

  testWidgets('every shape and finish draws its own pixels, the same each time', (tester) async {
    await tester.runAsync(() async {
      Future<Uint8List> draw(DrillLook look) async {
        final rec = ui.PictureRecorder();
        drawGem(Canvas(rec), const Rect.fromLTWH(0, 0, 48, 48), GemPaints(Colors.red, look: look));
        final picture = rec.endRecording();
        final image = await picture.toImage(48, 48);
        final data = await image.toByteData();
        image.dispose();
        picture.dispose();
        return data!.buffer.asUint8List();
      }

      final drawn = {for (final look in _allLooks) look: await draw(look)};
      for (final a in _allLooks) {
        for (final b in _allLooks) {
          if (a != b) expect(listEquals(drawn[a], drawn[b]), isFalse, reason: '$a vs $b');
        }
      }
      const heartGlitter = DrillLook(GemShape.heart, GemFinish.glitter);
      expect(listEquals(drawn[heartGlitter], await draw(heartGlitter)), isTrue, reason: 'drawing is repeatable');
    });
  });

  testWidgets('golden: every shape × finish, on three colors', (tester) async {
    const colors = [Color(0xFFE2445C), Color(0xFF3F7FD6), Color(0xFFF5F0E6)];
    const cell = 40.0;
    await tester.pumpWidget(Center(
      child: RepaintBoundary(
        key: const ValueKey('sheet'),
        child: SizedBox(
          width: cell * GemFinish.values.length,
          height: cell * GemShape.values.length * colors.length,
          child: CustomPaint(painter: _LookSheet(colors, cell)),
        ),
      ),
    ));
    // Recorded on a Mac; CI renders on Linux, where antialiased edges can differ by a few pixels.
    final previous = goldenFileComparator;
    goldenFileComparator =
        _TolerantComparator((previous as LocalFileComparator).basedir.resolve('gem_shape_test.dart'));
    addTearDown(() => goldenFileComparator = previous);
    await expectLater(find.byKey(const ValueKey('sheet')), matchesGoldenFile('goldens/drill_looks.png'));
  });

  group('cache key', () {
    final game = GameController(puzzle);
    const shimmer = AlwaysStoppedAnimation<double>(0);
    BoardPainter painterFor(DrillLook look) => BoardPainter(
          game: game,
          view: BoardView(),
          shimmer: shimmer,
          paints: GemPaints.forPuzzle(puzzle, look),
          highlight: false,
          celebrate: false,
          cache: BoardCache(),
          pixelRatio: 1,
        );

    test('a board painter caches per shape, so a new shape redraws its layers', () {
      final square = painterFor(DrillLook.standard);
      final round = painterFor(const DrillLook(GemShape.round));
      expect(square.look, isNot(round.look));
      expect(square.look, painterFor(DrillLook.standard).look);
      expect(round.shouldRepaint(square), isTrue);
    });

    test('the finish is part of the key: a new finish redraws the board at once', () {
      for (final f in GemFinish.values.skip(1)) {
        final plain = painterFor(const DrillLook(GemShape.heart));
        final finished = painterFor(DrillLook(GemShape.heart, f));
        expect(finished.look, isNot(plain.look), reason: f.name);
        expect(finished.shouldRepaint(plain), isTrue, reason: f.name);
      }
    });
  });

  group('unlocks', () {
    test('square, round and Classic are free; heart and the finishes open at their PAP-14 thresholds', () async {
      final fresh = (await _store(0)).currentUnlocks;
      expect([
        for (final s in GemShape.values)
          if (s.isOpen(fresh)) s
      ], [
        GemShape.square,
        GemShape.round
      ]);
      expect([
        for (final f in GemFinish.values)
          if (f.isOpen(fresh)) f
      ], [
        GemFinish.classic
      ]);
      final needs = <(String, bool Function(UnlockState)), int>{
        ('heart', GemShape.heart.isOpen): 20,
        ('glitter', GemFinish.glitter.isOpen): 25,
        ('pastel', GemFinish.pastel.isOpen): 55,
        ('holographic', GemFinish.holographic.isOpen): 90,
        ('golden', GemFinish.golden.isOpen): 120,
      };
      for (final MapEntry(key: (name, isOpen), value: need) in needs.entries) {
        expect(isOpen((await _store(need - 1)).currentUnlocks), isFalse, reason: '$name at ${need - 1}');
        expect(isOpen((await _store(need)).currentUnlocks), isTrue, reason: '$name at $need');
      }
    });

    test('shape and finish are saved apart', () async {
      final settings = await AppSettings.load();
      await settings.setShape(GemShape.heart);
      await settings.setFinish(GemFinish.golden);
      await settings.setShape(GemShape.round);
      final again = await AppSettings.load();
      expect(again.look, const DrillLook(GemShape.round, GemFinish.golden));
    });

    test('a saved look that is not open falls back half by half, in memory only', () async {
      SharedPreferences.setMockInitialValues({'drill_shape': 'heart', 'drill_finish': 'pastel'});
      final settings = await AppSettings.load();
      settings.dropLockedLook((await _store(30)).currentUnlocks);
      expect(settings.look, const DrillLook(GemShape.heart), reason: 'heart is open at 20, pastel needs 55');
      expect((await AppSettings.load()).look, const DrillLook(GemShape.heart, GemFinish.pastel));
    });
  });

  group('Settings drill pickers', () {
    late AppSettings settings;

    Future<void> pump(WidgetTester tester, ProgressStore store) async {
      tester.view.physicalSize = const Size(360, 2600) * 3;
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

    testWidgets('locked looks list what opens them, with her progress', (tester) async {
      await pump(tester, await _store(22));
      expect(find.text('Heart drills'), findsNothing, reason: 'open at 20');
      expect(find.text('Glitter drills'), findsOneWidget);
      expect(find.text('22/25'), findsOneWidget);
      expect(find.text('Golden shine drills'), findsOneWidget);
      expect(find.text('22/120'), findsOneWidget);
    });

    testWidgets('a locked finish cannot be picked; an open reward can, and earns Dressed up', (tester) async {
      resetRegisteredBadges();
      addTearDown(resetRegisteredBadges);
      registerDressedUpBadge();
      final store = await _store(25);
      await pump(tester, store);

      await tester.tap(find.text('Pastel'));
      await tester.pump();
      expect(settings.finish, GemFinish.classic);

      await tester.tap(find.text('Round'));
      await tester.pump();
      expect(settings.shape, GemShape.round);
      expect(store.secrets, isNot(contains(cosmeticUsedSecret)), reason: 'a free shape is not an unlock');

      await tester.tap(find.text('Glitter'));
      await tester.pump();
      expect(settings.look, const DrillLook(GemShape.round, GemFinish.glitter));
      expect(store.secrets, contains(cosmeticUsedSecret));

      await tester.tap(find.text('Heart'));
      await tester.pump();
      expect(settings.look, const DrillLook(GemShape.heart, GemFinish.glitter));
    });

    testWidgets('every look open: no locked drill rows', (tester) async {
      await pump(tester, await _store(120));
      expect(find.byWidgetPredicate((w) => w is LockedItemRow && w.name.endsWith('drills')), findsNothing);
    });
  });
}

/// Rows of shapes (one block per color), columns of finishes.
class _LookSheet extends CustomPainter {
  _LookSheet(this.colors, this.cell);

  final List<Color> colors;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFBF8F3));
    var row = 0;
    for (final c in colors) {
      for (final s in GemShape.values) {
        for (final (col, f) in GemFinish.values.indexed) {
          drawGem(canvas, Rect.fromLTWH(col * cell, row * cell, cell, cell), GemPaints(c, look: DrillLook(s, f)));
        }
        row++;
      }
    }
  }

  @override
  bool shouldRepaint(_LookSheet old) => false;
}

/// Passes when under 0.1% of the sheet's pixels (about 70) differ: room for antialiasing between macOS and Linux,
/// while the smallest mark, one drill's gold glint or glitter specks, is about 30 pixels a drill and 9 drills a column.
class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(imageBytes, await getGoldenBytes(golden));
    if (result.passed || result.diffPercent < 0.001) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
