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
  void sync() => music.setOpenCourses(masteredCourses(pictures, store.threeStarPictures));
  store.addListener(sync);
  sync();
  return () => store.removeListener(sync);
}
