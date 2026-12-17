import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/build_flavor.dart';
import 'data/courses.dart';
import 'data/pictures.dart';
import 'data/sideload_songs.dart';
import 'state/achievements.dart';
import 'state/cosmetics.dart';
import 'state/course_song_unlocks.dart';
import 'state/music.dart';
import 'state/progress_store.dart';
import 'state/settings.dart';
import 'ui/frame_picker.dart';
import 'ui/home_screen.dart';
import 'ui/theme/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // The course list needs the pictures, and the music needs the course list.
  final pictures = loadPictures();
  final (store, music, settings) = await (
    pictures.then((_) => ProgressStore.load()),
    pictures.then((_) => MusicController.load(courseSongs: _courseSongs())),
    AppSettings.load(),
  ).wait;
  registerFrameBadge();
  registerDressedUpBadge();
  settings.dropLockedTheme(store.currentUnlocks);
  await baselineBadges(allCourses, store);
  bindCourseSongs(store, music, allCourses);
  runApp(PawlyPaintApp(store: store, music: music, settings: settings));
  music.playMenu();
}

/// The special courses' songs. Behind the const store check, so the store binary carries none of their ids.
List<CourseSong> _courseSongs() => isStoreBuild ? const [] : sideloadCourseSongs([for (final c in allCourses) c.id]);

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
            builder: (context, _) {
              // Rebuilt on settings changes only: a palette is picked only once it is open, and an earned one
              // never locks again, so a finished picture needs no theme rebuild.
              final palette = AppPalette.usable(settings.palette, store.currentUnlocks);
              return MaterialApp(
                title: 'PawlyPaint',
                debugShowCheckedModeBanner: false,
                theme: paletteTheme(palette, Brightness.light),
                darkTheme: paletteTheme(palette, Brightness.dark),
                themeMode: settings.themeMode,
                navigatorObservers: [homeRouteObserver],
                home: HomeScreen(courses: courses),
              );
            },
          ),
        ),
      ),
    );
  }
}
