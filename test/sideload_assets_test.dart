import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/pictures.dart';
import 'package:pawlypaint/data/sideload_courses.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';

import 'support/pictures.dart';

/// The `assets:` entries of pubspec.yaml's `flutter:` section: path to its
/// flavors (empty for a plain `- path/` line). Any other line form (a
/// block-style flavor list, keys in another order) throws, so the tests below
/// never pass on a line they did not read.
Map<String, List<String>> _assetEntries(String pubspec) {
  final lines = pubspec.split('\n');
  final start = lines.indexWhere((l) => l == '  assets:');
  final entries = <String, List<String>>{};
  String? last;
  for (final line in lines.skip(start + 1)) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith('    ')) break;
    final plain = RegExp(r'^    - (?!path:)(\S+)$').firstMatch(line);
    final path = RegExp(r'^    - path: (\S+)$').firstMatch(line);
    final flavors = RegExp(r'^      flavors: \[(.*)\]$').firstMatch(line);
    if (plain != null || path != null) {
      last = (plain ?? path)!.group(1)!;
      entries[last] = [];
    } else if (flavors != null && last != null) {
      entries[last] = flavors.group(1)!.split(',').map((f) => f.trim()).toList();
    } else {
      throw FormatException('pubspec.yaml assets: unexpected line', line);
    }
  }
  return entries;
}

void main() {
  group('sideload assets (PAP-83)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final entries = _assetEntries(pubspec);

    test('the pubspec parser sees the shared picture folders', () {
      expect(entries, containsPair('${picturesDir}classics/', isEmpty));
      expect(entries.length, greaterThan(10));
      expect(() => _assetEntries('  assets:\n    - path: a/\n      flavors:\n        - sideload\n'),
          throwsFormatException);
    });

    test('everything under assets/sideload/ ships in the sideload flavor only, nothing else is flavored', () {
      for (final MapEntry(key: path, value: flavors) in entries.entries) {
        if (path.startsWith(sideloadAssetsDir)) {
          expect(flavors, ['sideload'], reason: '$path must be flavors: [sideload]');
        } else {
          expect(flavors, isEmpty, reason: '$path is shared, so it must not name a flavor');
        }
      }
    });

    test('sideload picture folders hold only sideload courses, shared folders none', () {
      for (final (:root, :course, dir: _) in pictureCourseDirsOnDisk()) {
        final sideload = root == sideloadPicturesDir;
        expect(sideloadOnlyCourseIds.contains(course), sideload, reason: '$root$course');
        expect(entries['$root$course/'], sideload ? ['sideload'] : isEmpty, reason: '$root$course/ is not declared');
      }
    });

    test('the iPhone build, which has no flavor, still takes the sideload assets', () {
      // Flutter drops a flavored asset from a build with no flavor, and the
      // iPhone build has none, so its xcconfigs name the sideload flavor.
      for (final config in ['Debug', 'Release']) {
        final lines = File('ios/Flutter/$config.xcconfig').readAsLinesSync();
        final include = lines.indexOf('#include "Generated.xcconfig"');
        expect(include, isNot(-1), reason: config);
        expect(lines.indexOf('FLAVOR=sideload'), greaterThan(include), reason: '$config must set it after the include');
      }
    });

    test('a picture under the sideload folder loads with its course and slug as id', () {
      final png = File('${picturesDir}classics/heart.png').readAsBytesSync();
      loadPicturesFrom({'${sideloadPicturesDir}minecraft/torch.png': Uint8List.fromList(png)});
      addTearDown(preloadPicturesFromDisk);
      expect(picturePuzzle('minecraft-torch', 'Torch')?.id, 'minecraft-torch');
      expect(() => loadPicturesFrom({'assets/sideload/other/torch.png': png}), throwsArgumentError);
    });

    test('a course cover comes from its course definition, others from the shared lookup', () {
      Course course(String id, {String? cover}) =>
          Course(id: id, title: id, subtitle: '', accent: Colors.green, levels: const [], cover: cover);
      expect(courseArt(course('minecraft', cover: '${sideloadAssetsDir}covers/minecraft.png')),
          '${sideloadAssetsDir}covers/minecraft.png');
      expect(courseArt(course('classics')), 'courses/classics.png');
      expect(courseArt(course('kpop')), 'mochi/avatar.png');
    });

    test('every course has its own cover on disk, and sideload covers sit under the sideload folder (PAP-119)', () {
      for (final c in buildCourses()) {
        final art = courseArt(c);
        expect(art, isNot('mochi/avatar.png'), reason: '${c.id} falls back to the Mochi cover');
        final path = art.startsWith('assets/') ? art : 'assets/art/$art';
        expect(File(path).existsSync(), isTrue, reason: '${c.id}: $path is missing');
        expect(path.startsWith(sideloadAssetsDir), sideloadOnlyCourseIds.contains(c.id), reason: '${c.id}: $path');
      }
    });

    testWidgets('Art shows a full asset path as it is and an art path under assets/art/', (tester) async {
      await tester.pumpWidget(const Column(children: [
        Art('${picturesDir}classics/heart.png', size: 10),
        Art('mochi/avatar.png', size: 10),
      ]));
      final names = tester.widgetList<Image>(find.byType(Image)).map((i) => (i.image as AssetImage).assetName).toList();
      expect(names, ['${picturesDir}classics/heart.png', 'assets/art/mochi/avatar.png']);
    });

    testWidgets('art that is not in the bundle (a sideload cover without its flavor) shows Mochi instead', (
      tester,
    ) async {
      await tester.pumpWidget(const Art('${sideloadAssetsDir}covers/minecraft.png', size: 10));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final names = tester.widgetList<Image>(find.byType(Image)).map((i) => (i.image as AssetImage).assetName);
      expect(names, contains('assets/art/$fallbackArt'));
    });

    test('a build without the sideload PNGs leaves Blocky World, K-Pop Stage and Virtual Stage out instead of failing',
        () {
      final shared = {
        for (final f in pictureFilesOnDisk().where((f) => !f.path.startsWith(sideloadPicturesDir)))
          f.path.replaceAll(r'\', '/'): f.readAsBytesSync(),
      };
      loadPicturesFrom(shared);
      addTearDown(preloadPicturesFromDisk);
      for (final id in sideloadOnlyCourseIds) {
        expect(hasPicturesOf(id), isFalse, reason: id);
        expect(sideloadOnlyCourses().map((c) => c.id), isNot(contains(id)));
      }
      preloadPicturesFromDisk();
      expect(sideloadOnlyCourses().map((c) => c.id), containsAll(sideloadOnlyCourseIds));
    });
  });
}
