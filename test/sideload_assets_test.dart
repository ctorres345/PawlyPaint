import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/pictures.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/ui/theme/paw_widgets.dart';

import 'support/pictures.dart';

/// The `assets:` entries of pubspec.yaml's `flutter:` section: path to its
/// flavors (empty for a plain `- path/` line).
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
      for (final (root, sideload) in [(picturesDir, false), (sideloadPicturesDir, true)]) {
        final dir = Directory(root);
        if (!dir.existsSync()) continue;
        for (final course in dir.listSync().whereType<Directory>()) {
          final id = course.uri.pathSegments.where((s) => s.isNotEmpty).last;
          expect(sideloadOnlyCourseIds.contains(id), sideload, reason: '$root$id');
          expect(entries['$root$id/'], sideload ? ['sideload'] : isEmpty, reason: '$root$id/ is not declared');
        }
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

    testWidgets('Art shows a full asset path as it is and an art path under assets/art/', (tester) async {
      await tester.pumpWidget(const Column(children: [
        Art('${sideloadAssetsDir}covers/minecraft.png', size: 10),
        Art('mochi/avatar.png', size: 10),
      ]));
      final names = tester.widgetList<Image>(find.byType(Image)).map((i) => (i.image as AssetImage).assetName).toList();
      expect(names, ['${sideloadAssetsDir}covers/minecraft.png', 'assets/art/mochi/avatar.png']);
      // No sideload cover is bundled yet (Cesar picks it), so that one fails to load.
      expect(tester.takeException(), isNotNull);
    });
  });
}
