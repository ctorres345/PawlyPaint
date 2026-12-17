import '../logic/unlocks.dart';
import '../models/puzzle.dart';
import 'music.dart';
import 'progress_store.dart';

/// Opens a course's songs once every picture in it has 3 stars, and keeps that in step with the progress.
/// Returns the call that stops listening.
void Function() bindCourseSongs(ProgressStore store, MusicController music, List<Course> courses) {
  final pictures = {
    for (final c in courses)
      if (music.songsOf(c.id).isNotEmpty) c.id: [for (final p in c.puzzles) p.id],
  };
  return _bind(store, () => music.setOpenCourses(masteredCourses(pictures, store.threeStarPictures)));
}

/// Opens the reward songs (the secret song, PAP-45) once their 3-star rewards are unlocked, and keeps that in step.
/// Returns the call that stops listening.
void Function() bindRewardSongs(ProgressStore store, MusicController music) {
  return _bind(
      store,
      () => music.setOpenRewards({
            for (final s in rewardSongs)
              if (store.currentUnlocks.isUnlocked(s.rewardId)) s.rewardId,
          }));
}

/// Opens each café jukebox song (PAP-47) once every picture of its course in [courses] is finished, and keeps
/// that in step. A course this build doesn't ship never opens its song. Returns the call that stops listening.
void Function() bindJukeboxSongs(ProgressStore store, MusicController music, List<Course> courses) {
  final pictures = {
    for (final c in courses)
      if (jukeboxSongOf(c.id) != null) c.id: [for (final p in c.puzzles) p.id],
  };
  return _bind(store, () => music.setFinishedCourses(finishedCourses(pictures, store.finishedPictures)));
}

/// Runs [sync] now and after every store change; returns the call that stops it.
void Function() _bind(ProgressStore store, void Function() sync) {
  store.addListener(sync);
  sync();
  return () => store.removeListener(sync);
}
