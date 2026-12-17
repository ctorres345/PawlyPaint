import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/settings.dart';
import 'layer_raster.dart';
import 'theme/tokens.dart';

/// The desk color behind a play screen. The linen desk takes the café desk
/// tokens, so it follows light and dark (PAP-22); wood and the night sky stay
/// as the player picked them.
Color deskColor(BuildContext context) {
  final theme = SettingsScope.of(context).theme;
  return theme == CanvasTheme.linen ? context.paw.desk : theme.desk;
}

/// The desk behind a play screen's canvas, drawn once into an image. Impeller
/// keeps no raster cache, so a vector desk would be drawn again with every
/// frame of the screen's effects.
class DeskLayer extends StatefulWidget {
  const DeskLayer({super.key});

  @override
  State<DeskLayer> createState() => _DeskLayerState();
}

class _DeskLayerState extends State<DeskLayer> {
  final _raster = LayerRaster();

  @override
  void dispose() {
    _raster.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: DeskPainter(
            SettingsScope.of(context).theme,
            tokens: context.paw,
            raster: _raster,
            pixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
        ),
      );
}

/// The surface behind the canvas: a linen weave, wood grain, a starry sky,
/// cherry blossoms, waves or a moonlit night. Every desk is still: it is drawn
/// once into an image, so no theme adds an animation (PAP-18).
class DeskPainter extends CustomPainter {
  DeskPainter(this.theme, {this.tokens, this.raster, this.pixelRatio = 1});

  final CanvasTheme theme;

  /// The theme's tokens: the linen desk is a café grid in their desk colors.
  final PawTokens? tokens;

  /// Keeps the desk as an image at [pixelRatio], when given.
  final LayerRaster? raster;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final r = raster;
    // An empty area (a tiny split-screen window) has no image to make.
    if (r == null || size.isEmpty) return _paintDesk(canvas, size);
    r.draw(
      canvas,
      key: (theme, tokens, size),
      bounds: Offset.zero & size,
      pixelsPerUnit: pixelRatio,
      paintLayer: (c) => _paintDesk(c, size),
    );
  }

  void _paintDesk(Canvas canvas, Size size) {
    final t = tokens;
    final cafe = theme == CanvasTheme.linen && t != null;
    canvas.drawRect(Offset.zero & size, Paint()..color = cafe ? t.desk : theme.desk);
    final p = Paint()
      ..color = cafe ? t.deskLine : theme.pattern
      ..strokeWidth = 1;
    switch (theme) {
      case CanvasTheme.linen:
        // Two paths instead of hundreds of lines. Warp and weft stay separate
        // draws, so the crossings still darken.
        p.style = PaintingStyle.stroke;
        final step = cafe ? 12.0 : 6.0;
        final warp = Path(), weft = Path();
        for (var x = 0.0; x < size.width; x += step) {
          warp
            ..moveTo(x, 0)
            ..lineTo(x, size.height);
        }
        for (var y = 0.0; y < size.height; y += step) {
          weft
            ..moveTo(0, y)
            ..lineTo(size.width, y);
        }
        canvas
          ..drawPath(warp, p)
          ..drawPath(weft, p);
      case CanvasTheme.wood:
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        final grain = Path();
        for (var y = 0.0; y < size.height; y += 14) {
          grain.moveTo(0, y);
          for (var x = 0.0; x <= size.width; x += 12) {
            grain.lineTo(x, y + 3 * math.sin(x / 70 + y / 31));
          }
        }
        canvas.drawPath(grain, p);
      case CanvasTheme.night:
        final rng = math.Random(7);
        final stars = Path();
        for (var i = 0; i < (size.width * size.height / 2500).round(); i++) {
          stars.addOval(Rect.fromCircle(
            center: Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
            radius: rng.nextDouble() * 1.4 + 0.4,
          ));
        }
        canvas.drawPath(stars, p);
      case CanvasTheme.sakura:
        _blossoms(canvas, size, p);
      case CanvasTheme.ocean:
        _waves(canvas, size, p);
      case CanvasTheme.starry:
        _starryNight(canvas, size, p);
    }
  }

  /// Five-petal blossoms and a few loose petals, scattered the same way every time.
  static void _blossoms(Canvas canvas, Size size, Paint p) {
    final rng = math.Random(11);
    final petals = Path();
    // At least a handful, so the small Settings preview still reads as blossoms.
    final count = math.max(6, (size.width * size.height / 2600).round());
    for (var i = 0; i < count; i++) {
      final c = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
      final turn = rng.nextDouble() * math.pi;
      if (i % 3 == 0) {
        petals.addPath(_petal(2.6 + rng.nextDouble() * 1.4), Offset.zero,
            matrix4: (Matrix4.translationValues(c.dx, c.dy, 0)..rotateZ(turn)).storage);
        continue;
      }
      final r = 3.2 + rng.nextDouble() * 2.2;
      for (var k = 0; k < 5; k++) {
        final a = turn + k * 2 * math.pi / 5;
        final at = Matrix4.translationValues(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r, 0)
          ..rotateZ(a + math.pi / 2);
        petals.addPath(_petal(r), Offset.zero, matrix4: at.storage);
      }
    }
    canvas.drawPath(petals, p..style = PaintingStyle.fill);
  }

  static Path _petal(double r) =>
      Path()..addOval(Rect.fromCenter(center: Offset.zero, width: r * 0.9, height: r * 1.5));

  /// Rows of waves, every other row a quarter wave along, so the crests don't line up in columns.
  static void _waves(Canvas canvas, Size size, Paint p) {
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final waves = Path();
    var row = 0;
    for (var y = 6.0; y < size.height + 8; y += 16, row++) {
      final shift = row.isEven ? 0.0 : 18.0;
      waves.moveTo(-2, y);
      for (var x = -2.0; x <= size.width + 6; x += 4) {
        waves.lineTo(x, y + 3.2 * math.sin((x + shift) / 36 * math.pi));
      }
    }
    canvas.drawPath(waves, p);
  }

  /// Faint dust, bright four-point stars and a crescent moon: busier and
  /// warmer than [CanvasTheme.night]'s plain dots.
  void _starryNight(Canvas canvas, Size size, Paint p) {
    final rng = math.Random(23);
    final dust = Path();
    for (var i = 0; i < (size.width * size.height / 900).round(); i++) {
      dust.addOval(Rect.fromCircle(
        center: Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        radius: rng.nextDouble() * 0.7 + 0.3,
      ));
    }
    canvas.drawPath(dust, Paint()..color = theme.pattern.withValues(alpha: 0.5));
    final sparkles = Path();
    for (var i = 0; i < math.max(3, (size.width * size.height / 4500).round()); i++) {
      final c = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
      final r = 2.4 + rng.nextDouble() * 2.6;
      final w = r * 0.28;
      sparkles
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx + w, c.dy - w, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx + w, c.dy + w, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx - w, c.dy + w, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx - w, c.dy - w, c.dx, c.dy - r)
        ..close();
    }
    canvas.drawPath(sparkles, p..style = PaintingStyle.fill);
    // The moon: a disc with a bite taken out. Low on the left, where the canvas
    // and the booster buttons leave the desk open on a play screen.
    final r = math.max(6.0, math.min(size.shortestSide * 0.07, 22.0));
    final moon = Offset(r * 2, size.height - r * 2.6);
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moon, radius: r)),
      Path()..addOval(Rect.fromCircle(center: moon + Offset(r * 0.45, -r * 0.3), radius: r * 0.85)),
    );
    canvas.drawPath(crescent, p);
  }

  @override
  bool shouldRepaint(DeskPainter old) =>
      old.theme != theme || old.tokens != tokens || old.raster != raster || old.pixelRatio != pixelRatio;
}
