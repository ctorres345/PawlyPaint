import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/sideload_courses.dart';
import 'package:pawlypaint/data/sideload_songs.dart';
import 'package:pawlypaint/state/music.dart';

void main() {
  test('every music loop ships and stays small', () {
    // AAC at 128 kbps is about 16 KB a second, so a 30-65 s loop is 0.5-1.05 MB. A bigger file means a much
    // longer loop or a lossless export slipped in (a 40 s 16-bit stereo WAV is about 5 MB), which bloats the app.
    const maxBytes = 1100 * 1024;
    final assets = [
      for (final t in MusicTheme.values) t.asset,
      'music/menu.m4a',
      for (final s in sideloadCourseSongs(sideloadOnlyCourseIds)) s.asset,
    ];
    for (final asset in assets) {
      final file = File('assets/$asset');
      expect(file.existsSync(), isTrue, reason: asset);
      expect(file.lengthSync(), lessThan(maxBytes), reason: asset);
    }
  });

  test('each special course has 3 songs, under assets/sideload/music/, with ids apart from the themes (PAP-132)', () {
    final songs = sideloadCourseSongs(sideloadOnlyCourseIds);
    expect(songs, hasLength(9));
    for (final course in sideloadOnlyCourseIds) {
      expect(songs.where((s) => s.courseId == course), hasLength(3), reason: course);
    }
    final ids = [for (final s in songs) s.id, for (final t in MusicTheme.values) t.id];
    expect(ids.toSet(), hasLength(ids.length));
    for (final s in songs) {
      expect(s.asset, 'sideload/music/${s.id}.m4a');
    }
    // Every file in the folder is a listed song: nothing ships that the app never plays.
    final files = Directory('assets/sideload/music').listSync().map((f) => f.uri.pathSegments.last).toSet();
    expect(files, {for (final s in songs) '${s.id}.m4a'});
  });
}
