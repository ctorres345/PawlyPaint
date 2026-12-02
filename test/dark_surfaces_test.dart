import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('PAP-106 dark surfaces', () {
    test('raised is the surface in Latte, so light mode is unchanged', () {
      expect(PawTokens.latte.raised, PawTokens.latte.surface);
    });

    test('raised is lighter than the tint track in Espresso and keeps the accent label at AA', () {
      const t = PawTokens.espresso;
      expect(t.raised.computeLuminance(), greaterThan(t.tint.computeLuminance()));
      expect(_contrast(t.accent, t.raised), greaterThanOrEqualTo(4.5));
    });

    test('the Espresso outline reads against the card fill and the page', () {
      const t = PawTokens.espresso;
      expect(_contrast(t.outline, t.surface), greaterThanOrEqualTo(1.8));
      expect(_contrast(t.outline, t.bg), greaterThanOrEqualTo(2.0));
    });

    for (final (theme, brightness) in [(PawTokens.latte, Brightness.light), (PawTokens.espresso, Brightness.dark)]) {
      testWidgets('the selected segment is filled with raised ($brightness)', (tester) async {
        await tester.pumpWidget(MaterialApp(
          theme: pawTheme(theme, brightness),
          home: Scaffold(
            body: PawSegmented<int>(
              items: const [(0, 'Paint', Icons.brush_rounded), (1, 'Sort', Icons.swap_horiz_rounded)],
              selected: 0,
              onSelect: (_) {},
            ),
          ),
        ));
        final fills = tester
            .widgetList<Material>(find.descendant(of: find.byType(PawSegmented<int>), matching: find.byType(Material)))
            .map((m) => m.color)
            .toList();
        expect(fills, [theme.raised, Colors.transparent]);
      });
    }
  });
}
