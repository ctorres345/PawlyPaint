import 'dart:typed_data';
import 'dart:ui' show Color;

import '../models/puzzle.dart';

/// A tiny heart used to teach both modes: the one picture drawn in code, on
/// an 8×8 grid sampled at each cell's center.
Puzzle tutorialPuzzle() {
  // The heart comes first so the first color taught is the fun one.
  const red = 0, bg = 1, shine = 2;
  const size = 8;
  final cells = Uint8List(size * size);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      cells[y * size + x] = _inHeart((x + 0.5) / size, (y + 0.5) / size, 0.5, 0.52, 0.42) ? red : bg;
    }
  }
  cells[(0.35 * size).floor() * size + (0.3 * size).floor()] = shine;
  return Puzzle(
    id: 'tutorial-heart',
    title: 'First Heart',
    width: size,
    height: size,
    cells: cells,
    palette: const [Color(0xFFE53950), Color(0xFFFCE4EC), Color(0xFFFFB3C1)],
  );
}

/// Classic implicit heart centered on ([cx], [cy]); [size] is roughly its
/// half width. Coordinates are normalized to 0..1.
bool _inHeart(double x, double y, double cx, double cy, double size) {
  final u = (x - cx) / size * 1.14;
  final v = -(y - cy) / size * 1.14 + 0.12;
  final a = u * u + v * v - 1;
  return a * a * a - u * u * v * v * v <= 0;
}
