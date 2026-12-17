import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/logic/boosters.dart';
import 'package:pawlypaint/ui/booster_bar.dart';
import 'package:pawlypaint/ui/desk.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';

/// PAP-22: the play screens' redesign pieces that are not covered by the
/// screen tests.
void main() {
  Widget app(Widget child, {PawTokens tokens = PawTokens.latte, Brightness b = Brightness.light}) =>
      MaterialApp(theme: pawTheme(tokens, b), home: Scaffold(body: Center(child: child)));

  testWidgets('boosters are 56 pt buttons with the illustrated icons', (tester) async {
    await tester.pumpWidget(app(BoosterBar(count: (_) => 2, active: (b) => b == Booster.wand, onTap: (_) {})));
    final assets = [
      for (final i in tester.widgetList<Image>(find.byType(Image)))
        ((i.image as ResizeImage).imageProvider as AssetImage).assetName,
    ];
    expect(assets, ['assets/art/icons/bomb.png', 'assets/art/icons/wand.png', 'assets/art/icons/brush.png']);
    for (final b in Booster.values) {
      final button = find.bySemanticsLabel('${b.label}, 2 left');
      expect(tester.getSize(button).width, greaterThanOrEqualTo(56));
      expect(tester.getSize(button).height, greaterThanOrEqualTo(56));
    }
  });

  test('the linen desk repaints when the theme tokens change', () {
    for (final t in [PawTokens.latte, PawTokens.espresso]) {
      final linen = DeskPainter(CanvasTheme.linen, tokens: t);
      expect(linen.shouldRepaint(DeskPainter(CanvasTheme.linen, tokens: t)), isFalse);
      expect(
          linen.shouldRepaint(
              DeskPainter(CanvasTheme.linen, tokens: t == PawTokens.latte ? PawTokens.espresso : PawTokens.latte)),
          isTrue);
    }
  });

  testWidgets('deskColor follows the light and dark desk tokens for linen', (tester) async {
    final settings = await tester.runAsync(AppSettings.load);
    Color? seen;
    Future<void> pump(PawTokens t, Brightness b) => tester.pumpWidget(SettingsScope(
          settings: settings!,
          child: app(Builder(builder: (context) {
            seen = deskColor(context);
            return const SizedBox();
          }), tokens: t, b: b),
        ));
    await pump(PawTokens.espresso, Brightness.dark);
    expect(seen, PawTokens.espresso.desk);
    await pump(PawTokens.latte, Brightness.light);
    // The theme change animates; let it land.
    await tester.pumpAndSettle();
    expect(seen, PawTokens.latte.desk);
  });
}
