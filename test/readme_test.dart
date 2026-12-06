import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/state/achievements.dart';

void main() {
  final readme = File('README.md').readAsStringSync();

  test('every local image the README shows exists (PAP-136)', () {
    final links = [
      for (final m in RegExp(r'src="([^"]+)"').allMatches(readme)) m.group(1)!,
      for (final m in RegExp(r'!\[[^\]]*\]\(([^)\s]+)\)').allMatches(readme)) m.group(1)!,
    ].where((link) => !link.startsWith('http')).toList();
    expect(
        links,
        containsAll([
          for (final s in ['home', 'paint', 'sort', 'time-attack', 'unlocks']) 'docs/screens/$s-light-large.png'
        ]));
    for (final link in links) {
      expect(File(link).existsSync(), isTrue, reason: link);
    }
  });

  test('the README drops the October claims and the old screenshots folder is gone (PAP-136)', () {
    for (final stale in ['15 badges', 'vector shapes', 'no image assets', 'hand-coded', 'docs/screenshots']) {
      expect(readme, isNot(contains(stale)), reason: stale);
    }
    expect(Directory('docs/screenshots').existsSync(), isFalse);
  });

  test('the README badge counts match the badge list (PAP-136)', () {
    final sideload = achievementsFor(store: false, courses: buildCourses()).length;
    final store = achievementsFor(store: true, courses: buildCourses(store: true)).length;
    expect(readme, contains('$sideload to earn ($store in the store build)'));
  });
}
