import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/logic/unlocks.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/settings.dart';
import 'package:pawlypaint/ui/completion_sheet.dart';
import 'package:pawlypaint/ui/game_screen.dart';
import 'package:pawlypaint/ui/home_screen.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart' show artAssetPath;
import 'package:pawlypaint/ui/unlock_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PAP-124: the Mochi dialog and the finish sheet show Mochi's PNG poses.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final courses = buildCourses();
  final ids = [for (final c in courses) ...c.puzzles.map((p) => p.id)];
  final puzzle = courses.first.puzzles.first;

  /// The asset of the Mochi pose in the dialog (or the sheet, with [sheet]):
  /// its one image whose path is under `mochi/`. Fails if that file is not
  /// in the bundle, since a missing pose would draw an error box.
  String pose(WidgetTester tester, {bool sheet = false}) {
    final images = find.descendant(of: find.byType(sheet ? BottomSheet : AlertDialog), matching: find.byType(Image));
    final names = [
      for (final image in tester.widgetList<Image>(images))
        if ((image.image is ResizeImage ? (image.image as ResizeImage).imageProvider : image.image)
            case final AssetImage a when a.assetName.contains('/mochi/'))
          a.assetName,
    ];
    expect(names, hasLength(1), reason: 'one Mochi pose on screen: $names');
    expect(File(names.single).existsSync(), isTrue, reason: '${names.single} is on disk');
    return names.single;
  }

  late MusicController music;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    music = await MusicController.load();
  });
  tearDown(() => music.dispose());

  /// Saved as the `introduced` list so every intro shows: a save with no
  /// list counts everything open as introduced.
  const nothingIntroducedYet = <String>[];

  /// A store from a save with [paint] Paint and [sort] Sort pictures finished.
  Future<ProgressStore> load(WidgetTester tester, {int paint = 0, int sort = 0}) async {
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'version': 3,
        'seenTutorial': true,
        'seenSortTutorial2': true,
        'introduced': nothingIntroducedYet,
        'records': {
          for (final id in ids.take(paint)) id: {'score': 900, 'stars': 3, 'seconds': 80},
          for (final id in ids.take(sort)) 'sort:$id': {'score': 700, 'stars': 3, 'seconds': 90},
        },
      }),
    });
    return (await tester.runAsync(() => ProgressStore.load(pictureCount: ids.length)))!;
  }

  Future<BuildContext> pumpApp(WidgetTester tester, {ProgressStore? store, Widget home = const Scaffold()}) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final settings = (await tester.runAsync(AppSettings.load))!;
    Widget app = MaterialApp(home: home);
    if (store != null) app = ProgressScope(store: store, child: app);
    await tester.pumpWidget(SettingsScope(settings: settings, child: MusicScope(music: music, child: app)));
    await tester.pump();
    return tester.element(find.byType(MaterialApp));
  }

  BuildContext inside(WidgetTester tester) => tester.element(find.byType(Scaffold).first);

  testWidgets('the Mochi dialog waves by default and shows the pose it is given', (tester) async {
    await pumpApp(tester);
    showMochiDialog(inside(tester), title: 'Hi', message: 'Hello');
    await tester.pumpAndSettle();
    expect(pose(tester), artAssetPath('mochi/waving.png'));
    expect(tester.widget<Image>(find.byType(Image)).width, 72);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    showMochiDialog(inside(tester), title: 'Hi', message: 'Hello', art: 'mochi/happy.png');
    await tester.pumpAndSettle();
    expect(pose(tester), artAssetPath('mochi/happy.png'));
  });

  testWidgets('"Welcome back!" celebrates', (tester) async {
    final store = await load(tester, paint: 20, sort: 3);
    await pumpApp(tester, store: store);
    showCatchUp(inside(tester), store, catchUpIds(store.unlockState(courses)));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back!'), findsOneWidget);
    expect(pose(tester), artAssetPath('mochi/celebrate.png'));
  });

  testWidgets('the Time Attack intro holds the stopwatch', (tester) async {
    final store = await load(tester, paint: 3, sort: 3);
    await tester.runAsync(() async {
      final unlocks = store.unlockState(courses);
      await store.markCelebrated(catchUpIds(unlocks));
      expect(unlocks.isModeOpen(UnlockTables.modeTimeAttack), isTrue);
    });
    await pumpApp(tester, store: store, home: HomeScreen(courses: courses));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Race'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Time Attack!'), findsOneWidget);
    expect(pose(tester), artAssetPath('mochi/stopwatch.png'));
  });

  testWidgets('a new booster is introduced by a thinking Mochi (PAP-22 hint card)', (tester) async {
    final store = await load(tester, paint: 1);
    await pumpApp(tester, store: store);
    Navigator.of(inside(tester)).push(MaterialPageRoute(builder: (_) => GameScreen(puzzle: puzzle, store: store)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('New: '), findsOneWidget);
    expect(pose(tester), artAssetPath('mochi/thinking.png'));
  });

  testWidgets('the finish sheet shows a happy Mochi (PAP-22)', (tester) async {
    await pumpApp(tester, store: await load(tester));
    showCompletionSheet(inside(tester), puzzle: puzzle, score: 900, stars: 3, seconds: 80, mistakes: 0, isBest: true);
    await tester.pumpAndSettle();
    expect(pose(tester, sheet: true), artAssetPath('mochi/happy.png'));
  });
}
