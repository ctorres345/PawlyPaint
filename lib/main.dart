import 'package:flutter/material.dart';

import 'data/build_flavor.dart';
import 'data/courses.dart';
import 'data/pictures.dart';
import 'data/sideload_songs.dart';
import 'logic/unlocks.dart';
import 'state/achievements.dart';
import 'state/music.dart';
import 'state/progress_store.dart';
import 'state/settings.dart';
import 'ui/frame_picker.dart';
import 'ui/home_screen.dart';
import 'ui/theme/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The course list needs the pictures, and the music needs the course list.
  final pictures = loadPictures();
  final (store, music, settings) = await (
    pictures.then((_) => ProgressStore.load()),
    pictures.then((_) => MusicController.load(courseSongs: _courseSongs())),
    AppSettings.load(),
  ).wait;
  registerFrameBadge();
  await baselineBadges(allCourses, store);
  _keepCourseSongsInStep(store, music);
  runApp(PawlyPaintApp(store: store, music: music, settings: settings));
  music.playMenu();
}

/// The special courses' songs. Behind the const store check, so the store binary carries none of their ids.
List<CourseSong> _courseSongs() => isStoreBuild ? const [] : sideloadCourseSongs([for (final c in allCourses) c.id]);

/// Opens a course's songs once every picture in it has 3 stars, and keeps that in step with the progress.
void _keepCourseSongsInStep(ProgressStore store, MusicController music) {
  final pictures = {
    for (final c in allCourses)
      if (music.songCourses.contains(c.id)) c.id: [for (final p in c.puzzles) p.id],
  };
  void sync() => music.setOpenCourses(masteredCourses(pictures, store.threeStarPictures));
  store.addListener(sync);
  sync();
}

class PawlyPaintApp extends StatelessWidget {
  PawlyPaintApp({super.key, required this.store, required this.music, required this.settings});

  final ProgressStore store;
  final MusicController music;
  final AppSettings settings;
  final courses = allCourses;

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      settings: settings,
      child: MusicScope(
        music: music,
        child: ProgressScope(
          store: store,
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => MaterialApp(
              title: 'PawlyPaint',
              debugShowCheckedModeBanner: false,
              theme: pawTheme(PawTokens.latte, Brightness.light),
              darkTheme: pawTheme(PawTokens.espresso, Brightness.dark),
              themeMode: settings.themeMode,
              navigatorObservers: [homeRouteObserver],
              home: HomeScreen(courses: courses),
            ),
          ),
        ),
      ),
    );
  }
}
