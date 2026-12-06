import 'dart:ui' show Color;

import '../models/puzzle.dart';
import 'pictures.dart';

const _gridSizes = {Difficulty.easy: 16, Difficulty.medium: 24, Difficulty.hard: 32, Difficulty.extreme: 40};

/// Smallest CIEDE2000 difference between any two drill colors. LEVEL_GAP in
/// tool/art_to_puzzle.py holds the same values (test/pictures_test.dart).
const minColorGap = {
  Difficulty.easy: 18.0,
  Difficulty.medium: 16.0,
  Difficulty.hard: 14.0,
  Difficulty.extreme: 12.0,
};

/// Pictures are keyed by a stable slug, so reordering or adding pictures
/// never moves saved progress onto a different one. [pictures] maps each
/// level's slugs to their titles; every picture comes from its bundled PNG
/// (lib/data/pictures.dart). Throws [StateError] before the pictures are
/// loaded, and for a picture with no PNG or one at the wrong size.
Course buildCourse(
  String id,
  String title,
  String subtitle,
  Color accent,
  Map<Difficulty, Map<String, String>> pictures, {
  bool special = false,
  String? cover,
  CourseTint tint = CourseTint.tan,
}) =>
    Course(
      special: special,
      cover: cover,
      tint: tint,
      id: id,
      title: title,
      subtitle: subtitle,
      accent: accent,
      levels: [
        for (final MapEntry(key: difficulty, value: titles) in pictures.entries)
          Level(
            difficulty: difficulty,
            puzzles: [
              for (final MapEntry(key: slug, value: title) in titles.entries) _picture('$id-$slug', title, difficulty),
            ],
          ),
      ],
    );

Puzzle _picture(String id, String title, Difficulty difficulty) {
  final size = _gridSizes[difficulty]!;
  final png = picturePuzzle(id, title) ??
      (throw StateError('$id has no PNG in ${pictureDirs.join(' or ')}: build it with tool/art_to_puzzle.py --build '
          'and declare its course folder in pubspec.yaml'));
  if (png.width != size || png.height != size) {
    throw StateError('$id: PNG is ${png.width}x${png.height}, its level needs ${size}x$size');
  }
  return png;
}
