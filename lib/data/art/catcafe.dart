import 'dart:math' as math;

import '../../models/puzzle.dart';
import '../art_canvas.dart';

// The one Cat Café picture still drawn as shape art: Tea Party. The other 19
// are local pixel art PNGs (PAP-82); pixel_gen.py could not yet make a
// cat-free or small-cat scene for this slot.

/// A mascot-style cat head: wide round face, small ears, dot eyes, blush and
/// a tiny nose. [r] is the face half-width; the face is a bit wider than tall.
void catHead(
  ArtCanvas c,
  double cx,
  double cy,
  double r, {
  required int fur,
  required int ear,
  required int eye,
  required int nose,
  int? blush,
  int? whisker,
  int? stripe,
  bool sleepy = false,
}) {
  for (final m in const [false, true]) {
    double fx(double x) => m ? cx - (x - cx) : x;
    c.polygon(
        [(fx(cx - r * 0.82), cy - r * 0.2), (fx(cx - r * 0.7), cy - r * 1.05), (fx(cx - r * 0.25), cy - r * 0.62)],
        fur);
    c.polygon(
        [(fx(cx - r * 0.66), cy - r * 0.32), (fx(cx - r * 0.6), cy - r * 0.82), (fx(cx - r * 0.34), cy - r * 0.55)],
        ear);
  }
  c.ellipse(cx, cy, r, r * 0.78, fur);
  if (stripe != null) {
    c.line(cx, cy - r * 0.78, cx, cy - r * 0.45, r * 0.12, stripe);
    c.line(cx - r * 0.22, cy - r * 0.74, cx - r * 0.3, cy - r * 0.45, r * 0.1, stripe);
    c.line(cx + r * 0.22, cy - r * 0.74, cx + r * 0.3, cy - r * 0.45, r * 0.1, stripe);
  }
  final stroke = math.max(r * 0.08, 1.1 / c.width);
  final cell = 1 / c.width;
  for (final x in [cx - r * 0.38, cx + r * 0.38]) {
    if (sleepy) {
      c.line(x - r * 0.12, cy - r * 0.02, x + r * 0.12, cy - r * 0.02, stroke, eye);
    } else {
      c.ellipse(x, cy - r * 0.02, math.max(r * 0.08, 0.6 / c.width), math.max(r * 0.11, 0.8 / c.width), eye);
    }
    if (blush != null) {
      c.circle(x + (x < cx ? -r * 0.22 : r * 0.22), cy + r * 0.2, math.max(r * 0.1, cell * 0.75), blush);
    }
  }
  c.ellipse(cx, cy + r * 0.24, math.max(r * 0.07, cell * 0.6), math.max(r * 0.05, cell * 0.6), nose);
  if (whisker != null) {
    for (final m in const [false, true]) {
      double fx(double x) => m ? cx - (x - cx) : x;
      c.line(fx(cx - r * 0.62), cy + r * 0.04, fx(cx - r * 1.02), cy - r * 0.02, stroke * 0.7, whisker);
      c.line(fx(cx - r * 0.62), cy + r * 0.22, fx(cx - r * 1.02), cy + r * 0.26, stroke * 0.7, whisker);
    }
  }
}

Puzzle xTeaParty(String id, int n) {
  const bg = 0, bgDot = 1, cloth = 2, clothDark = 3, table = 4, teapot = 5, teapotDark = 6, lid = 7;
  const cup = 8, tea = 9, cake = 10, cakeTop = 11, plate = 12;
  const fur1 = 13, fur2 = 14, ear = 15, eye = 16, nose = 17, blush = 18;
  final c = ArtCanvas(n, n, background: bg);
  c.fill((x, y) => (c.col(x) + c.row(y) * 3) % 9 == 0, bgDot);
  c.ellipse(0.5, 0.72, 0.46, 0.12, table);
  c.ellipse(0.5, 0.68, 0.46, 0.12, cloth);
  c.fill(
      (x, y) => ArtCanvas.inEllipse(0.5, 0.68, 0.46, 0.12)(x, y) && (c.col(x) ~/ 3 + c.row(y) ~/ 3).isEven, clothDark);
  c.rect(0.12, 0.72, 0.18, 0.95, table);
  c.rect(0.82, 0.72, 0.88, 0.95, table);
  // Two cats seated at the table.
  c.ellipse(0.2, 0.62, 0.17, 0.14, fur1);
  catHead(c, 0.2, 0.44, 0.16, fur: fur1, ear: ear, eye: eye, nose: nose, blush: blush);
  c.ellipse(0.8, 0.62, 0.17, 0.14, fur2);
  catHead(c, 0.8, 0.44, 0.16, fur: fur2, ear: ear, eye: eye, nose: nose, blush: blush, sleepy: true);
  // Teapot in the middle, cups, cake.
  c.fillShaded(ArtCanvas.inEllipse(0.5, 0.56, 0.14, 0.11), 0.5, 0.56, 0.14, const [teapotDark, teapot, teapot]);
  c.ellipse(0.5, 0.45, 0.07, 0.025, lid);
  c.circle(0.5, 0.42, 0.02, teapotDark);
  c.line(0.36, 0.55, 0.3, 0.45, 0.03, teapot);
  c.ring(0.66, 0.55, 0.03, 0.055, teapot);
  for (final x in const [0.3, 0.7]) {
    c.ellipse(x, 0.7, 0.07, 0.02, plate);
    c.rect(x - 0.045, 0.63, x + 0.045, 0.69, cup);
    c.ellipse(x, 0.63, 0.045, 0.015, tea);
  }
  c.ellipse(0.5, 0.74, 0.1, 0.03, plate);
  c.rect(0.44, 0.65, 0.56, 0.73, cake);
  c.rect(0.44, 0.64, 0.56, 0.67, cakeTop);
  return c.toPuzzle(id: id, title: 'Tea Party', palette: const [
    0xFFFCE4EC, 0xFFF8BBD0, 0xFFFFFFFF, 0xFFF48FB1, 0xFFA1887F, 0xFF80CBC4, 0xFF4DB6AC, 0xFF26A69A, //
    0xFFFFFFFF, 0xFFD7A86E, 0xFFFFE0B2, 0xFFF48FB1, 0xFFE0E0E0, //
    0xFFFFF8F0, 0xFF90A4AE, 0xFFFFC1D3, 0xFF2E2233, 0xFFF2709A, 0xFFFFAB91,
  ]);
}
