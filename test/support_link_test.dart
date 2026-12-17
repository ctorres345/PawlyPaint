import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/settings_screen.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-34: the optional "Buy Mochi a treat" row opens Ko-fi outside the app,
/// unlocks nothing, and is left out of the Google Play build.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpSettings(WidgetTester tester, SettingsScreen screen) async {
    tester.view.physicalSize = const Size(360, 1600) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final settings = await AppSettings.load();
    final store = await ProgressStore.load(pictureCount: 160);
    await tester.pumpWidget(SettingsScope(
      settings: settings,
      child: ProgressScope(
        store: store,
        child: MaterialApp(theme: pawTheme(PawTokens.latte, Brightness.light), home: screen),
      ),
    ));
    await tester.pump();
  }

  testWidgets('the row opens ko-fi.com/pandaveloper and changes no setting', (tester) async {
    final opened = <Uri>[];
    await pumpSettings(
      tester,
      SettingsScreen(
          showSupport: true,
          openLink: (uri) async {
            opened.add(uri);
            return true;
          }),
    );
    final prefsBefore = (await SharedPreferences.getInstance()).getKeys().length;
    await tester.tap(find.text('Buy Mochi a treat'));
    await tester.pump();
    expect(opened, [Uri.parse('https://ko-fi.com/pandaveloper')]);
    expect(find.byType(SnackBar), findsNothing);
    expect((await SharedPreferences.getInstance()).getKeys().length, prefsBefore);
  });

  testWidgets('a browser that does not open shows the address instead', (tester) async {
    await pumpSettings(tester, SettingsScreen(showSupport: true, openLink: (_) async => false));
    await tester.tap(find.text('Buy Mochi a treat'));
    await tester.pump();
    expect(find.textContaining('ko-fi.com/pandaveloper'), findsOneWidget);
  });

  testWidgets('the Google Play build has no support row', (tester) async {
    await pumpSettings(tester, const SettingsScreen(showSupport: false));
    expect(find.text('Buy Mochi a treat'), findsNothing);
    expect(find.text('Support'), findsNothing);
  });

  test('the row is on unless the build is the store flavor', () {
    // flutter test runs with no flavor, like the sideload and iPhone builds here.
    expect(const SettingsScreen().showSupport, isTrue);
  });
}
