import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/rewards.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/state/cosmetics.dart';
import 'package:pawlypaint/state/game_controller.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/board.dart';
import 'package:pawlypaint/ui/effect_clock.dart';
import 'package:pawlypaint/ui/gem_style.dart';
import 'package:pawlypaint/ui/locked_item_row.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

UnlockState _unlocks(int threeStars) => Unlocks.evaluate(UnlockInput(
      threeStarPictures: {for (var i = 0; i < threeStars; i++) 'p$i'},
      pictureCount: UnlockTables.basePictureCount,
    ));

const _rewardOf = {
  AppPalette.matcha: 'reward.palette.matcha',
  AppPalette.midnight: 'reward.palette.midnight',
  AppPalette.strawberry: 'reward.palette.strawberry',
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('PAP-44 unlocking', () {
    test('Latte is free and the others use their PAP-14 rewards (10, 40 and 100 3-star pictures)', () {
      expect(AppPalette.latte.rewardId, isNull);
      expect(AppPalette.latte.isOpen(_unlocks(0)), isTrue);
      for (final MapEntry(key: p, value: id) in _rewardOf.entries) {
        expect(p.rewardId, id);
        expect(rewardInfo(UnlockTables.rewardById(id)!).ready, isTrue, reason: '${p.name} ships now');
      }
      for (final (p, need) in [(AppPalette.matcha, 10), (AppPalette.midnight, 40), (AppPalette.strawberry, 100)]) {
        expect(_unlocks(0).threshold(p.reward!), need);
        expect(p.isOpen(_unlocks(need - 1)), isFalse, reason: '${p.name} at ${need - 1}');
        expect(p.isOpen(_unlocks(need)), isTrue, reason: '${p.name} at $need');
      }
    });

    test('a saved palette that is not open falls back to Latte', () {
      expect(AppPalette.usable(AppPalette.midnight, _unlocks(39)), AppPalette.latte);
      expect(AppPalette.usable(AppPalette.midnight, _unlocks(40)), AppPalette.midnight);
    });

    test('the picked palette survives a restart', () async {
      final settings = await AppSettings.load();
      expect(settings.palette, AppPalette.latte);
      await settings.setPalette(AppPalette.strawberry);
      expect((await AppSettings.load()).palette, AppPalette.strawberry);
    });

    test('an unknown saved palette loads as Latte', () async {
      SharedPreferences.setMockInitialValues({'app_palette': 'mango'});
      expect((await AppSettings.load()).palette, AppPalette.latte);
    });
  });

  group('PAP-44 tokens', () {
    for (final p in AppPalette.values) {
      for (final b in Brightness.values) {
        final t = PawTokens.forPalette(p, b);
        final base = b == Brightness.light ? PawTokens.latte : PawTokens.espresso;

        test('${p.name} $b keeps every fixed token', () {
          expect([
            t.ink,
            t.star,
            t.danger,
            t.success,
            t.streak,
            t.scrim
          ], [
            base.ink,
            base.star,
            base.danger,
            base.success,
            base.streak,
            base.scrim,
          ]);
          expect(t.shadow, base.shadow);
          expect(t.courseTints, base.courseTints);
          expect(t.tiers, base.tiers);
          expect(t.palette, p);
        });

        test('${p.name} $b text is AA on every surface it sits on', () {
          final pairs = {
            'ink on bg': (t.ink, t.bg),
            'ink on surface': (t.ink, t.surface),
            'ink on tint': (t.ink, t.tint),
            'muted on bg': (t.muted, t.bg),
            'muted on surface': (t.muted, t.surface),
            'muted on tint': (t.muted, t.tint),
            'accent on bg': (t.accent, t.bg),
            'accent on surface': (t.accent, t.surface),
            'accent on raised': (t.accent, t.raised),
            'onAccent on accent': (t.onAccent, t.accent),
            'onSoft on soft': (t.onSoft, t.soft),
          };
          for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
            expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
          }
        });

        if (b == Brightness.dark) {
          test('${p.name} dark follows the PAP-106 surfaces', () {
            expect(t.raised.computeLuminance(), greaterThan(t.tint.computeLuminance()));
            expect(_contrast(t.outline, t.surface), greaterThanOrEqualTo(1.8));
            expect(_contrast(t.outline, t.bg), greaterThanOrEqualTo(2.0));
          });
        } else {
          test('${p.name} light keeps raised as the surface', () => expect(t.raised, t.surface));
        }
      }
    }

    test('each theme is built once', () {
      expect(
          identical(paletteTheme(AppPalette.matcha, Brightness.dark), paletteTheme(AppPalette.matcha, Brightness.dark)),
          isTrue);
    });
  });

  group('PAP-44 Settings', () {
    Future<(AppSettings, ProgressStore)> pump(WidgetTester tester, {int threeStars = 0}) async {
      tester.view.physicalSize = const Size(390, 1600) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final settings = await AppSettings.load();
      final store = await ProgressStore.load(pictureCount: 160);
      final puzzles = [for (final c in allCourses) ...c.puzzles];
      for (final p in puzzles.take(threeStars)) {
        await store.recordCompletion(PlayMode.paint.key(p.id), score: 100, stars: 3, seconds: 60);
      }
      await tester.pumpWidget(SettingsScope(
        settings: settings,
        child: ProgressScope(
          store: store,
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => MaterialApp(
              theme: paletteTheme(AppPalette.usable(settings.palette, store.currentUnlocks), Brightness.light),
              home: const SettingsScreen(showSupport: false),
            ),
          ),
        ),
      ));
      await tester.pump();
      return (settings, store);
    }

    testWidgets('locked palettes show the shared locked row with their threshold and progress', (tester) async {
      final (settings, _) = await pump(tester, threeStars: 4);
      for (final (name, need) in [
        ('Matcha palette', 10),
        ('Midnight Café palette', 40),
        ('Strawberry Milk palette', 100)
      ]) {
        final row = find.ancestor(of: find.text(name), matching: find.byType(LockedItemRow));
        expect(row, findsOneWidget, reason: name);
        expect(find.descendant(of: row, matching: find.text(unlocksAtText(need))), findsOneWidget, reason: name);
        expect(find.descendant(of: row, matching: find.text('4/$need')), findsOneWidget, reason: name);
      }
      expect(find.bySemanticsLabel('Midnight, locked'), findsOneWidget);
      for (final c in [PawTokens.midnight.bg, PawTokens.midnight.accent]) {
        final halves = find.byWidgetPredicate((w) => w is ColoredBox && w.color == c);
        expect(halves, findsNWidgets(2), reason: 'in the option and in its locked row');
        expect(tester.getSize(halves.first), const Size(22, 44), reason: 'half page color, half accent, both full');
      }

      await tester.tap(find.text('Midnight'));
      await tester.pumpAndSettle();
      expect(settings.palette, AppPalette.latte);
    });

    testWidgets('on a small phone every palette label stays whole and the swatches line up', (tester) async {
      await pump(tester, threeStars: 100);
      tester.view.physicalSize = const Size(360, 1600) * 3;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final tops = {
        for (final p in AppPalette.values)
          tester
              .getTopLeft(find
                  .byWidgetPredicate((w) => w is ColoredBox && w.color == PawTokens.forPalette(p, Brightness.light).bg))
              .dy,
      };
      expect(tops, hasLength(1), reason: 'all swatches at the same height');
      expect(find.text('Strawberry'), findsOneWidget);
    });

    testWidgets('at a large system text size the palettes go two to a row', (tester) async {
      await pump(tester, threeStars: 100);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      double top(AppPalette p) => tester
          .getTopLeft(
              find.byWidgetPredicate((w) => w is ColoredBox && w.color == PawTokens.forPalette(p, Brightness.light).bg))
          .dy;
      expect(top(AppPalette.matcha), top(AppPalette.latte));
      expect(top(AppPalette.strawberry), top(AppPalette.midnight));
      expect(top(AppPalette.midnight), greaterThan(top(AppPalette.latte)));
    });

    testWidgets('an open palette applies to the whole app at once', (tester) async {
      final (settings, store) = await pump(tester, threeStars: 10);
      expect(find.text('Matcha palette'), findsNothing, reason: 'no locked row once it is open');
      await tester.tap(find.text('Matcha'));
      await tester.pumpAndSettle();
      expect(settings.palette, AppPalette.matcha);
      final context = tester.element(find.byType(SettingsScreen));
      expect(identical(context.paw, PawTokens.matcha), isTrue);
      expect(Theme.of(context).colorScheme.primary, PawTokens.matcha.accent);
      expect(store.secrets, contains(cosmeticUsedSecret), reason: 'an earned palette counts for Dressed up');
    });
  });

  group('PAP-44 play screens', () {
    testWidgets('take the light tokens of her palette in either brightness', (tester) async {
      for (final p in AppPalette.values) {
        for (final b in Brightness.values) {
          late PawTokens seen;
          await tester.pumpWidget(MaterialApp(
            theme: paletteTheme(p, b),
            home: LightPlayTheme(builder: (context) {
              seen = context.paw;
              return const SizedBox();
            }),
          ));
          await _pastThemeAnimation(tester);
          expect(identical(seen, PawTokens.forPalette(p, Brightness.light)), isTrue, reason: '${p.name} $b');
        }
      }
    });

    testWidgets('a half-painted picture renders pixel for pixel like this run\'s Latte render under every palette',
        (tester) async {
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final puzzle = allCourses.first.puzzles.first;
      final game = GameController(puzzle);
      final first = puzzle.cells.first;
      game.select(first);
      for (var i = 0; i < puzzle.cells.length; i++) {
        if (puzzle.cells[i] == first) game.place(i);
      }
      final afterEveryPop = DateTime.now().add(const Duration(hours: 1));
      EffectClock.wallNow = () => afterEveryPop;
      addTearDown(() => EffectClock.wallNow = DateTime.now);
      final boundary = GlobalKey();
      final view = BoardView();

      Future<Uint8List> render(AppPalette p, Brightness b) async {
        await tester.pumpWidget(MaterialApp(
          theme: paletteTheme(p, b),
          home: LightPlayTheme(
            builder: (_) => RepaintBoundary(
              key: boundary,
              child: SizedBox.square(
                dimension: 400,
                child: Board(
                  game: game,
                  view: view,
                  shimmer: const AlwaysStoppedAnimation<double>(0),
                  paints: GemPaints.forPuzzle(puzzle, DrillLook.standard),
                  highlight: true,
                  celebrate: false,
                  onResult: (_, {required dragging}) {},
                ),
              ),
            ),
          ),
        ));
        await _pastThemeAnimation(tester);
        final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await render.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          image.dispose();
          return data!.buffer.asUint8List();
        });
        return bytes!;
      }

      final latteReference = await render(AppPalette.latte, Brightness.light);
      expect(latteReference.any((v) => v != 0), isTrue, reason: 'the board drew something');
      for (final p in AppPalette.values) {
        for (final b in Brightness.values) {
          final x = await render(p, b);
          expect(listEquals(x, latteReference), isTrue, reason: '${p.name} $b');
        }
      }
    });
  });
}

Future<void> _pastThemeAnimation(WidgetTester tester) => tester.pumpAndSettle();
