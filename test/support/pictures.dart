import 'dart:io';

import 'package:pawlypaint/data/courses.dart' show sideloadOnlyCourseIds;
import 'package:pawlypaint/data/pictures.dart';

/// Fills the picture cache from the PNGs on disk, as startup does from the
/// asset bundle. `test/flutter_test_config.dart` runs it before every test
/// file, so code that builds the course list at declaration time works.
void preloadPicturesFromDisk() {
  loadPicturesFrom({
    for (final f in pictureFilesOnDisk()) f.path.replaceAll(r'\', '/'): f.readAsBytesSync(),
  });
}

/// Every picture PNG on disk, shared and sideload-only.
List<File> pictureFilesOnDisk() => [
      for (final root in pictureDirs)
        if (Directory(root).existsSync())
          ...Directory(root).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.png')),
    ];

/// Every course folder under the picture roots on disk, with its root and
/// course id.
List<({String root, String course, Directory dir})> pictureCourseDirsOnDisk() => [
      for (final root in pictureDirs)
        if (Directory(root).existsSync())
          for (final dir in Directory(root).listSync().whereType<Directory>())
            (root: root, course: dir.uri.pathSegments.where((s) => s.isNotEmpty).last, dir: dir),
    ];

/// Where a course's picture PNG lives: the sideload folder for a
/// sideload-only course, else the shared one.
String picturePath(String course, String slug) =>
    '${sideloadOnlyCourseIds.contains(course) ? sideloadPicturesDir : picturesDir}$course/$slug.png';
