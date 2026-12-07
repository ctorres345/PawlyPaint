import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/ui/gem_style.dart';
import 'package:pawlypaint/ui/theme/tokens.dart';

/// Paints a finished one-colour thumbnail of a [grid]x[grid] picture at
/// [size] px and counts the pixels that are not the picture's colour.
Future<int> _gapPixels(int grid, int size) async {
  const red = Color(0xFFFF0000);
  final puzzle = Puzzle(
    id: 't$grid',
    title: 't',
    width: grid,
    height: grid,
    cells: Uint8List(grid * grid),
    palette: const [red],
  );
  final rec = ui.PictureRecorder();
  PuzzleThumbPainter(puzzle, complete: true).paint(Canvas(rec), Size(size.toDouble(), size.toDouble()));
  final image = rec.endRecording().toImageSync(size, size);
  final bytes = (await image.toByteData())!;
  image.dispose();
  var off = 0;
  for (var i = 0; i < bytes.lengthInBytes; i += 4) {
    if (bytes.getUint32(i) != 0xFF0000FF) off++;
  }
  return off;
}

void main() {
  test('finished thumbnails paint cells edge to edge at every grid size', () async {
    const mixedCellWidths = 160, allFractionalCellWidths = 97;
    for (final size in [mixedCellWidths, allFractionalCellWidths]) {
      for (final grid in [16, 24, 32, 40]) {
        expect(await _gapPixels(grid, size), 0, reason: '$grid-cell grid in a $size px thumb');
      }
    }
  });

  test('unfinished thumbnails use custom dark checkerboard colors and repaint on theme change', () async {
    final puzzle = Puzzle(
      id: 'dark_checker',
      title: 't',
      width: 2,
      height: 2,
      cells: Uint8List(4),
      palette: const [Color(0xFFFF0000)],
    );
    final hidden = PawTokens.espresso.tint;
    final hiddenAlt = PawTokens.espresso.desk;
    final darkPainter = PuzzleThumbPainter(puzzle, hidden: hidden, hiddenAlt: hiddenAlt);
    final lightPainter = PuzzleThumbPainter(puzzle, hidden: PawTokens.latte.desk, hiddenAlt: PawTokens.latte.deskLine);
    expect(darkPainter.shouldRepaint(lightPainter), isTrue);
    expect(darkPainter.shouldRepaint(PuzzleThumbPainter(puzzle, hidden: hidden, hiddenAlt: hiddenAlt)), isFalse);

    final rec = ui.PictureRecorder();
    darkPainter.paint(Canvas(rec), const Size(4, 4));
    final image = rec.endRecording().toImageSync(4, 4);
    final bytes = (await image.toByteData())!;
    image.dispose();

    int rgba(Color c) =>
        (((c.r * 255).round() & 0xFF) << 24) |
        (((c.g * 255).round() & 0xFF) << 16) |
        (((c.b * 255).round() & 0xFF) << 8) |
        ((c.a * 255).round() & 0xFF);

    final evenPixel = bytes.getUint32(0); // (0, 0)
    final oddPixel = bytes.getUint32(2 * 4); // (2, 0) -> cell (1, 0)
    expect(evenPixel, rgba(hidden));
    expect(oddPixel, rgba(hiddenAlt));
    expect(hidden.computeLuminance(), lessThan(0.1));
    expect(hiddenAlt.computeLuminance(), lessThan(0.1));
  });
}
