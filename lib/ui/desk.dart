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

/// The surface behind the canvas: a linen weave, wood grain or a starry sky.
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
        // The café desk is the prototype's 12 pt grid; the old weave was 6.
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
    }
  }

  @override
  bool shouldRepaint(DeskPainter old) =>
      old.theme != theme || old.tokens != tokens || old.raster != raster || old.pixelRatio != pixelRatio;
}
