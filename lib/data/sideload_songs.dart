import '../state/music.dart';

/// The special courses' songs (PAP-132, PAP-135), composed by `tool/course_music.py`. Each is an original style tribute:
/// genre only, no melody, lyric or title from a real song. Their files live under `assets/sideload/music/`,
/// which only the sideload build ships, and their course ids are strings, so call this only behind
/// `!isStoreBuild` (`lib/main.dart`): the compiler then drops it and the store binary names no course.
/// The ids are the saved music choice: never rename them.
List<CourseSong> sideloadCourseSongs(Iterable<String> courseIds) => [
      for (final s in _songs)
        if (courseIds.contains(s.courseId)) s,
    ];

const _songs = [
  CourseSong('meadow-hop', 'Meadow Hop', 'Marimba and soft guitar', 'sideload/music/meadow-hop.m4a',
      courseId: 'minecraft'),
  CourseSong('cozy-cabin', 'Cozy Cabin', 'A music box and warm piano', 'sideload/music/cozy-cabin.m4a',
      courseId: 'minecraft'),
  CourseSong('berry-trail', 'Berry Trail', 'Plucked guitar and marimba', 'sideload/music/berry-trail.m4a',
      courseId: 'minecraft'),
  CourseSong('glow-bounce', 'Glow Bounce', 'Bouncy synths and a pumping beat', 'sideload/music/glow-bounce.m4a',
      courseId: 'vocaloid'),
  CourseSong('starlight-swing', 'Starlight Swing', 'Jazzy chords with a swing', 'sideload/music/starlight-swing.m4a',
      courseId: 'vocaloid'),
  CourseSong('skyline-encore', 'Skyline Encore', 'The fastest stage of all', 'sideload/music/skyline-encore.m4a',
      courseId: 'vocaloid'),
  CourseSong('sneaker-club', 'Sneaker Club', 'Bouncy club beat and airy pads', 'sideload/music/sneaker-club.m4a',
      courseId: 'kpop'),
  CourseSong('sugar-bounce', 'Sugar Bounce', 'Sparkly plucks on a house beat', 'sideload/music/sugar-bounce.m4a',
      courseId: 'kpop'),
  CourseSong('summer-snap', 'Summer Snap', 'Funky bass and handclaps', 'sideload/music/summer-snap.m4a',
      courseId: 'kpop'),
];
