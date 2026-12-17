import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../logic/drill_looks.dart';
import '../models/puzzle.dart';

export '../logic/drill_looks.dart';
import 'theme/tokens.dart';

/// Pre-built paints for one drill color, so painting a frame allocates nothing.
/// The bead paints carry the [look]'s finish; the spot paints keep the picture's
/// true color, so an empty spot always says which color belongs there.
class GemPaints {
  GemPaints(this.color, {this.look = DrillLook.standard})
      : base = Paint()..color = _bead(color, look.finish),
        light = Paint()..color = _bevel(color, look.finish),
        dark = Paint()..color = _rim(color, look.finish),
        table = Paint()..color = Color.lerp(_bead(color, look.finish), Colors.white, 0.16)!,
        pale = Paint()..color = Color.lerp(color, Colors.white, 0.5)!,
        paleSelected = Paint()..color = Color.lerp(color, Colors.white, 0.3)!,
        dim = Paint()..color = Color.lerp(color, const Color(0xFFEDEAE6), 0.72)!,
        onColor = _bead(color, look.finish).computeLuminance() > 0.5 ? const Color(0xFF3B2F36) : Colors.white;

  final Color color;

  /// The drill shape and finish these paints are drawn in; a new look needs new paints.
  final DrillLook look;

  GemShape get shape => look.shape;
  final Paint base;
  final Paint light;
  final Paint dark;
  final Paint table;

  /// The spot's own color, lightened: an empty spot shows which color
  /// belongs there, so a wrong bead stands out against it.
  final Paint pale;
  final Paint paleSelected;

  /// Cells of other colors while one color is highlighted: grayed but
  /// keeping a hint of their tint, like a printed canvas.
  final Paint dim;
  final Color onColor;

  /// Ink that reads on top of [fill] (one of this color's spot paints).
  static Color inkOn(Paint fill) => fill.color.computeLuminance() > 0.4 ? const Color(0xFF3B2F36) : Colors.white;

  static List<GemPaints> forPuzzle(Puzzle p, DrillLook look) => [for (final c in p.palette) GemPaints(c, look: look)];

  /// The bead's body color. Pastel mutes it and lifts it a little, rather than
  /// mixing in white, so a placed bead stays apart from the pale empty spots.
  static Color _bead(Color c, GemFinish f) {
    if (f != GemFinish.pastel) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withSaturation(hsl.saturation * 0.55)
        .withLightness(math.max(hsl.lightness, math.min(0.9, hsl.lightness + (1 - hsl.lightness) * 0.18)))
        .toColor();
  }

  static Color _bevel(Color c, GemFinish f) => switch (f) {
        GemFinish.golden => _goldLight,
        GemFinish.pastel => Color.lerp(c, Colors.white, 0.55)!,
        _ => Color.lerp(c, Colors.white, 0.38)!,
      };

  static Color _rim(Color c, GemFinish f) => switch (f) {
        GemFinish.golden => _goldDark,
        GemFinish.pastel => Color.lerp(_bead(c, f), Colors.black, 0.27)!,
        _ => Color.lerp(c, Colors.black, 0.28)!,
      };
}

const _goldLight = Color(0xFFF7DC86);
const _goldDark = Color(0xFFB0812A);

final _facetPaint = Paint()
  ..color = const Color(0x1F000000)
  ..strokeWidth = 0.8;
final _glossPaint = Paint()..color = const Color(0x99FFFFFF);
final _shinePaint = Paint();
final _sparklePaint = Paint()
  ..color = Colors.white
  ..strokeCap = StrokeCap.round;

/// Outer rect of a drill inside [cell].
Rect _gemRect(Rect cell, double pop) {
  var r = cell.deflate(cell.width * 0.05);
  if (pop > 0) r = Rect.fromCenter(center: r.center, width: r.width * (1 + pop), height: r.height * (1 + pop));
  return r;
}

Radius _gemRadius(Rect r, GemShape shape) => Radius.circular(r.width * (shape == GemShape.round ? 0.5 : 0.2));

/// A round, domed bead: dark rim, lit upper-left, body, and a soft gloss.
/// Returns the body, where a finish is drawn.
Rect _drawRound(Canvas canvas, Rect r, GemPaints g, double w) {
  final rw = r.width;
  canvas.drawOval(r, g.dark);
  canvas.drawOval(Rect.fromLTRB(r.left, r.top, r.right - rw * 0.08, r.bottom - rw * 0.08), g.light);
  final body = Rect.fromLTRB(r.left + rw * 0.07, r.top + rw * 0.07, r.right - rw * 0.1, r.bottom - rw * 0.1);
  canvas.drawOval(body, g.base);
  canvas.drawOval(body.deflate(rw * 0.16).translate(-rw * 0.03, -rw * 0.03), g.table);
  if (w >= 8) {
    canvas.drawOval(Rect.fromLTWH(body.left + rw * 0.1, body.top + rw * 0.08, rw * 0.24, rw * 0.13), _glossPaint);
  }
  return body;
}

/// A heart in a unit square, point down. Drawn scaled into each drill, so a
/// frame builds no paths.
final Path _unitHeart = Path()
  ..moveTo(0.5, 0.96)
  ..cubicTo(0.2, 0.74, 0.0, 0.55, 0.01, 0.33)
  ..cubicTo(0.02, 0.13, 0.17, 0.03, 0.31, 0.04)
  ..cubicTo(0.41, 0.05, 0.47, 0.11, 0.5, 0.2)
  ..cubicTo(0.53, 0.11, 0.59, 0.05, 0.69, 0.04)
  ..cubicTo(0.83, 0.03, 0.98, 0.13, 0.99, 0.33)
  ..cubicTo(1.0, 0.55, 0.8, 0.74, 0.5, 0.96)
  ..close();

/// [_unitHeart] scaled to each resting drill size (cells are square), so the
/// shimmer and layer rebuilds move a ready path instead of scaling one. Keyed
/// by the width in eighths of a pixel, so float noise makes no new entry.
final _heartBySize = <int, Path>{};

/// Fills a heart in [r]. A popping or flying drill changes size every frame,
/// so it passes [cache] false and is drawn scaled rather than filling the cache.
void _drawHeartIn(Canvas canvas, Rect r, Paint paint, {bool cache = true}) {
  canvas
    ..save()
    ..translate(r.left, r.top);
  if (cache) {
    if (_heartBySize.length > 32) _heartBySize.clear();
    final key = (r.width * 8).round();
    canvas.drawPath(
        _heartBySize[key] ??= _unitHeart.transform((Matrix4.identity()..scaleByDouble(key / 8, key / 8, 1, 1)).storage),
        paint);
  } else {
    canvas
      ..scale(r.width, r.height)
      ..drawPath(_unitHeart, paint);
  }
  canvas.restore();
}

/// A heart bead: dark rim, lit upper-left, body, a raised center and a gloss
/// on the left lobe. Returns the body's inner box, where a finish is drawn.
Rect _drawHeart(Canvas canvas, Rect r, GemPaints g, double w, {bool cache = true}) {
  final rw = r.width;
  _drawHeartIn(canvas, r, g.dark, cache: cache);
  _drawHeartIn(canvas, Rect.fromLTRB(r.left, r.top, r.right - rw * 0.07, r.bottom - rw * 0.07), g.light, cache: cache);
  final body = Rect.fromLTRB(r.left + rw * 0.07, r.top + rw * 0.07, r.right - rw * 0.1, r.bottom - rw * 0.1);
  _drawHeartIn(canvas, body, g.base, cache: cache);
  _drawHeartIn(canvas, body.deflate(rw * 0.17).translate(-rw * 0.02, -rw * 0.03), g.table, cache: cache);
  if (w >= 8) {
    canvas.drawOval(Rect.fromLTWH(body.left + rw * 0.1, body.top + rw * 0.1, rw * 0.2, rw * 0.12), _glossPaint);
  }
  return Rect.fromLTRB(body.left + rw * 0.08, body.top + rw * 0.06, body.right - rw * 0.08, body.bottom - rw * 0.22);
}

/// Draws one drill filling [cell], in its paints' shape and finish. [pop]
/// (0..0.3) enlarges it right after it lands. [marks] false leaves out the
/// finish's specks and glints, for a tray chip whose number sits on top.
/// [moving] is true for a drill whose size and place change every frame (in
/// flight): it is drawn without marks, which follow the drill's place.
void drawGem(Canvas canvas, Rect cell, GemPaints g, {double pop = 0, bool marks = true, bool moving = false}) {
  final w = cell.width;
  final r = _gemRect(cell, pop);
  final face = switch (g.shape) {
    GemShape.round => _drawRound(canvas, r, g, w),
    GemShape.heart => _drawHeart(canvas, r, g, w, cache: pop == 0 && !moving),
    GemShape.square => _drawSquare(canvas, r, g, w),
  };
  if (marks && !moving) _drawFinish(canvas, face, g.look.finish, cell);
}

/// A faceted square drill. Returns its crown, where a finish is drawn.
Rect _drawSquare(Canvas canvas, Rect r, GemPaints g, double w) {
  final radius = _gemRadius(r, g.shape);
  final rw = r.width;
  // Dark rim, a lit top-left bevel, the crown, then a brighter table facet.
  canvas.drawRRect(RRect.fromRectAndRadius(r, radius), g.dark);
  canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTRB(r.left, r.top, r.right - rw * 0.08, r.bottom - rw * 0.08), radius),
    g.light,
  );
  final crown = Rect.fromLTRB(r.left + rw * 0.08, r.top + rw * 0.08, r.right - rw * 0.12, r.bottom - rw * 0.12);
  canvas.drawRRect(RRect.fromRectAndRadius(crown, Radius.circular(rw * 0.14)), g.base);
  final table = crown.deflate(rw * 0.2);
  if (w >= 16) {
    final k = rw * 0.05;
    canvas.drawLine(crown.topLeft.translate(k, k), table.topLeft, _facetPaint);
    canvas.drawLine(crown.topRight.translate(-k, k), table.topRight, _facetPaint);
    canvas.drawLine(crown.bottomLeft.translate(k, -k), table.bottomLeft, _facetPaint);
    canvas.drawLine(crown.bottomRight.translate(-k, -k), table.bottomRight, _facetPaint);
  }
  canvas.drawRRect(RRect.fromRectAndRadius(table, Radius.circular(rw * 0.06)), g.table);
  if (w >= 8) {
    canvas.drawOval(
      Rect.fromLTWH(crown.left + rw * 0.06, crown.top + rw * 0.05, rw * 0.22, rw * 0.12),
      _glossPaint,
    );
  }
  return crown;
}

final _speckPaint = Paint()..color = const Color(0xE6FFFFFF);
final _speckSoftPaint = Paint()..color = const Color(0xB3C9B6FF);
final _holoPink = Paint()..color = const Color(0x47FF8AD8);
final _holoCyan = Paint()..color = const Color(0x4754E0FF);
final _holoLilac = Paint()..color = const Color(0x33B88CFF);
final _goldGlint = Paint()..color = const Color(0xF2FFF4C8);

/// Glitter speck spots in a unit square: four patterns, picked by the drill's
/// place on the board so no neighbour, diagonals included, matches.
const _glitter = [
  [Offset(0.62, 0.3), Offset(0.3, 0.66), Offset(0.74, 0.72)],
  [Offset(0.7, 0.42), Offset(0.42, 0.74), Offset(0.24, 0.5)],
  [Offset(0.56, 0.62), Offset(0.76, 0.26), Offset(0.3, 0.3)],
  [Offset(0.46, 0.4), Offset(0.7, 0.68), Offset(0.26, 0.76)],
];

/// The finish's own marks over [face] (the drill's body), kept inside the
/// circle its box holds so nothing spills past a round or heart body. Classic
/// and Pastel have none: Pastel is in the paints. Everything is still: no animation.
/// [cell] picks the glitter pattern, so a drill keeps its specks while it pops.
void _drawFinish(Canvas canvas, Rect face, GemFinish finish, Rect cell) {
  final w = cell.width;
  if (w < 8) return;
  final fw = face.width;
  switch (finish) {
    case GemFinish.classic || GemFinish.pastel:
      return;
    case GemFinish.glitter:
      final pick = ((cell.left / w).round() + 2 * (cell.top / w).round()) % _glitter.length;
      final dots = _glitter[pick];
      for (var i = 0; i < dots.length; i++) {
        final at = face.topLeft + Offset(dots[i].dx * fw, dots[i].dy * face.height);
        canvas.drawCircle(at, fw * (i == 0 ? 0.09 : 0.06), i == 2 ? _speckSoftPaint : _speckPaint);
      }
    case GemFinish.holographic:
      final c = face.center;
      final fh = face.height;
      canvas
        ..drawOval(
            Rect.fromCenter(center: c.translate(-fw * 0.12, -fh * 0.13), width: fw * 0.5, height: fh * 0.4), _holoPink)
        ..drawOval(
            Rect.fromCenter(center: c.translate(fw * 0.12, fh * 0.13), width: fw * 0.5, height: fh * 0.4), _holoCyan)
        ..drawOval(Rect.fromCenter(center: c, width: fw * 0.44, height: fh * 0.36), _holoLilac);
    case GemFinish.golden:
      final arm = math.max(1.5, fw * 0.07);
      final c = face.topLeft + Offset(fw * 0.74, face.height * 0.28);
      canvas
        ..drawOval(Rect.fromCenter(center: c, width: fw * 0.38, height: arm), _goldGlint)
        ..drawOval(Rect.fromCenter(center: c, width: arm, height: fw * 0.38), _goldGlint);
  }
}

/// Brightens a placed drill as the shimmer band passes; [amount] is 0..1.
void drawGemShine(Canvas canvas, Rect cell, double amount, GemShape shape) {
  final r = _gemRect(cell, 0);
  _shinePaint.color = Colors.white.withValues(alpha: 0.5 * amount);
  if (shape == GemShape.heart) {
    _drawHeartIn(canvas, r, _shinePaint);
  } else {
    canvas.drawRRect(RRect.fromRectAndRadius(r, _gemRadius(r, shape)), _shinePaint);
  }
}

/// A four-point twinkle on a placed drill; [amount] is 0..1.
void drawGemSparkle(Canvas canvas, Rect cell, double amount) {
  final r = _gemRect(cell, 0);
  final rw = r.width;
  final c = Offset(r.left + rw * 0.32, r.top + rw * 0.3);
  final len = rw * 0.45 * amount;
  _sparklePaint.strokeWidth = rw * 0.06;
  canvas.drawLine(c.translate(-len, 0), c.translate(len, 0), _sparklePaint);
  canvas.drawLine(c.translate(0, -len), c.translate(0, len), _sparklePaint);
}

/// A brilliant-cut bead for the tray: an octagon with a flat table and eight
/// crown facets, lit from the top left.
void drawCutGem(Canvas canvas, Rect cell, GemPaints g) {
  final c = cell.center;
  final rad = cell.width * 0.47;
  List<Offset> ring(double k) => [
        for (var i = 0; i < 8; i++) c + Offset.fromDirection(math.pi / 8 + i * math.pi / 4, rad * k),
      ];
  final outer = ring(1), crown = ring(0.88), table = ring(0.5);
  canvas.drawPath(Path()..addPolygon(outer, true), g.dark);
  canvas.drawPath(Path()..addPolygon(crown, true), g.base);
  for (var i = 0; i < 8; i++) {
    final j = (i + 1) % 8;
    // Facets facing the light (up and left) are bright, the rest stay plain.
    final mid = (crown[i] + crown[j]) / 2 - c;
    final lit = (mid.dx + mid.dy) / mid.distance;
    if (lit > 0.3) continue;
    canvas.drawPath(
      Path()..addPolygon([table[i], crown[i], crown[j], table[j]], true),
      lit < -0.5 ? g.light : g.table,
    );
  }
  canvas.drawPath(Path()..addPolygon(table, true), g.table);
  if (cell.width >= 12) {
    for (var i = 0; i < 8; i++) {
      canvas.drawLine(table[i], crown[i], _facetPaint);
    }
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(-rad * 0.22, -rad * 0.24), width: rad * 0.4, height: rad * 0.22),
      _glossPaint,
    );
  }
}

final _sheetShade = Paint();

/// The canvas sheet with a soft shadow under it. The shadow is a few nested
/// translucent shapes rather than a blur filter, which would cost the GPU an
/// offscreen pass every time the layer is drawn.
void drawSheet(Canvas canvas, RRect sheet, Paint sheetPaint) {
  for (var i = 3; i >= 0; i--) {
    _sheetShade.color = Color.fromARGB(0x0C + 0x06 * i, 0, 0, 0);
    canvas.drawRRect(sheet.shift(Offset(0, 2.0 + i * 1.5)).inflate(1.5 + i * 2.5), _sheetShade);
  }
  canvas.drawRRect(sheet, sheetPaint);
}

/// How far the sheet (0.6 of a 24-unit cell) and its shadow reach beyond the
/// board's cells.
const sheetMargin = 24 * 0.6 + 14.0;

final _ringOutline = Paint()..style = PaintingStyle.stroke;
final _ringCore = Paint()..style = PaintingStyle.stroke;

/// Ink for the dark half of a selection ring.
const ringInk = Color(0xFF2E2233);

/// A selection ring that reads on every bead color: a dark outline around a
/// bright core, so it stands out on white beads as well as on dark ones.
/// [width] is the core's stroke width and [alpha] fades the whole ring.
void drawSelectRing(Canvas canvas, Rect r, double width, {double alpha = 1, Color core = Colors.white}) =>
    drawSelectRings(canvas, Path()..addOval(r), width, alpha: alpha, core: core);

/// [drawSelectRing] for many rings at once: [rings] holds their ovals, so
/// the whole set is two draws instead of two per ring.
void drawSelectRings(Canvas canvas, Path rings, double width, {double alpha = 1, Color core = Colors.white}) {
  _ringOutline
    ..color = ringInk.withValues(alpha: 0.85 * alpha)
    ..strokeWidth = width * 2.2;
  _ringCore
    ..color = core.withValues(alpha: alpha)
    ..strokeWidth = width;
  canvas.drawPath(rings, _ringOutline);
  canvas.drawPath(rings, _ringCore);
}

/// How long the finish sweep takes to cross the picture.
const sweepDuration = Duration(milliseconds: 1300);

/// Draws the finish sweep over [board] if one started at [at] and is still
/// running at [now].
void drawSweep(Canvas canvas, DateTime? at, Rect board, DateTime now) {
  if (at == null) return;
  final progress = now.difference(at).inMilliseconds / sweepDuration.inMilliseconds;
  if (progress < 1) drawFinishSweep(canvas, board, progress);
}

final _sweepPaint = Paint();

/// One wide band of light sweeping diagonally across a finished picture
/// covering [board]; [progress] runs 0..1.
void drawFinishSweep(Canvas canvas, Rect board, double progress) {
  final length = (board.width + board.height) / math.sqrt2;
  const dir = Offset(math.sqrt1_2, math.sqrt1_2);
  final center = (-0.25 + 1.5 * progress) * length;
  final half = length * 0.16;
  _sweepPaint.shader = ui.Gradient.linear(
    board.topLeft + dir * (center - half),
    board.topLeft + dir * (center + half),
    const [Color(0x00FFFFFF), Color(0x99FFFFFF), Color(0x00FFFFFF)],
    const [0, 0.5, 1],
  );
  canvas.drawRect(board, _sweepPaint);
  _sweepPaint.shader = null;
}

/// Small preview of a picture. Unfinished pictures stay a mystery, picross
/// style: only the drills already placed show their color.
class PuzzleThumbPainter extends CustomPainter {
  PuzzleThumbPainter(
    this.puzzle, {
    this.placed,
    this.complete = false,
    this.hidden = _defaultHidden,
    this.hiddenAlt = _defaultHiddenAlt,
  });

  /// Theme-matched checkerboard colors for unfinished cells: warm linen in light mode, warm espresso in dark mode.
  factory PuzzleThumbPainter.themed(
    BuildContext context,
    Puzzle puzzle, {
    String? placed,
    bool complete = false,
  }) {
    final t = context.paw;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PuzzleThumbPainter(
      puzzle,
      placed: placed,
      complete: complete,
      hidden: dark ? t.tint : t.desk,
      hiddenAlt: dark ? t.desk : t.deskLine,
    );
  }

  final Puzzle puzzle;

  /// '1'/'0' per cell from a saved game, or null when not started.
  final String? placed;
  final bool complete;
  final Color hidden;
  final Color hiddenAlt;

  static const _defaultHidden = Color(0xFFEDE6EA);
  static const _defaultHiddenAlt = Color(0xFFE4DCE1);

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / puzzle.width;
    final ch = size.height / puzzle.height;
    final paint = Paint()..isAntiAlias = false;
    final cells = puzzle.cells;
    final saved = placed;
    final Uint8List? mask = saved == null ? null : Uint8List.fromList(saved.codeUnits);
    for (var y = 0; y < puzzle.height; y++) {
      for (var x = 0; x < puzzle.width; x++) {
        final i = y * puzzle.width + x;
        final show = complete || (mask != null && mask[i] == 0x31);
        paint.color = show ? puzzle.palette[cells[i]] : ((x + y).isEven ? hidden : hiddenAlt);
        canvas.drawRect(Rect.fromLTWH(x * cw, y * ch, cw + 0.5, ch + 0.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(PuzzleThumbPainter old) =>
      old.puzzle != puzzle ||
      old.placed != placed ||
      old.complete != complete ||
      old.hidden != hidden ||
      old.hiddenAlt != hiddenAlt;
}
