import '../state/music.dart';

/// The special courses' songs (PAP-132), composed by `tool/course_music.py`. Each is an original style tribute:
/// genre only, no melody, lyric or title from a real song. Their files live under `assets/sideload/music/`,
/// which only the sideload build ships, and their course ids are strings, so call this only behind
/// `!isStoreBuild` (`lib/main.dart`): the compiler then drops it and the store binary names no course.
/// The ids are the saved music choice: never rename them.
List<CourseSong> sideloadCourseSongs(Iterable<String> courseIds) => [
      for (final s in _songs)
        if (courseIds.contains(s.courseId)) s,
    ];

const _songs = [
  CourseSong('moss-morning', 'Moss Morning', 'Soft piano and slow pads', 'sideload/music/moss-morning.m4a',
      courseId: 'minecraft'),
  CourseSong('lantern-path', 'Lantern Path', 'Quiet keys and long rests', 'sideload/music/lantern-path.m4a',
      courseId: 'minecraft'),
  CourseSong('snowy-ridge', 'Snowy Ridge', 'A slow waltz of felt piano', 'sideload/music/snowy-ridge.m4a',
      courseId: 'minecraft'),
  CourseSong('neon-sprint', 'Neon Sprint', 'Fast synths and a key change', 'sideload/music/neon-sprint.m4a',
      courseId: 'vocaloid'),
  CourseSong('pixel-petals', 'Pixel Petals', 'Bright chords and a chirpy lead', 'sideload/music/pixel-petals.m4a',
      courseId: 'vocaloid'),
  CourseSong('skyline-encore', 'Skyline Encore', 'The fastest stage of all', 'sideload/music/skyline-encore.m4a',
      courseId: 'vocaloid'),
  CourseSong('sneaker-club', 'Sneaker Club', 'Bouncy club beat and airy pads', 'sideload/music/sneaker-club.m4a',
      courseId: 'kpop'),
  CourseSong('sugar-bounce', 'Sugar Bounce', 'Sparkly plucks on a house beat', 'sideload/music/sugar-bounce.m4a',
      courseId: 'kpop'),
  CourseSong('chrome-rush', 'Chrome Rush', 'Gritty bass and a big drop', 'sideload/music/chrome-rush.m4a',
      courseId: 'kpop'),
];
