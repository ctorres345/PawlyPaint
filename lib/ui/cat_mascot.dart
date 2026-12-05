import 'package:flutter/material.dart';

/// Mochi's name, for greetings.
const mascotName = 'Mochi';

/// A paw print filling [size].
class PawPainter extends CustomPainter {
  const PawPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    canvas.translate((size.width - 100 * s) / 2, (size.height - 100 * s) / 2);
    canvas.scale(s);
    final paint = Paint()..color = color;
    canvas.drawOval(Rect.fromCenter(center: const Offset(50, 66), width: 48, height: 38), paint);
    canvas.drawCircle(const Offset(20, 42), 11, paint);
    canvas.drawCircle(const Offset(40, 26), 12, paint);
    canvas.drawCircle(const Offset(60, 26), 12, paint);
    canvas.drawCircle(const Offset(80, 42), 11, paint);
  }

  @override
  bool shouldRepaint(PawPainter old) => old.color != color;
}

/// A paw print icon.
class PawIcon extends StatelessWidget {
  const PawIcon({super.key, this.size = 16, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: PawPainter(color ?? IconTheme.of(context).color ?? Colors.black)),
        ),
      );
}

/// A faint, tilted pattern of paw prints behind a screen.
class PawPattern extends StatelessWidget {
  const PawPattern({super.key, this.opacity = 0.06});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary.withValues(alpha: opacity);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _PawPatternPainter(color), size: Size.infinite),
      ),
    );
  }
}

class _PawPatternPainter extends CustomPainter {
  const _PawPatternPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 92.0, paw = 30.0;
    final painter = PawPainter(color);
    for (var row = -1; row * step < size.height + step; row++) {
      for (var col = -1; col * step < size.width + step; col++) {
        final x = col * step + (row.isOdd ? step / 2 : 0), y = row * step;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(-0.35 + (col + row) % 3 * 0.25);
        painter.paint(canvas, const Size.square(paw));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_PawPatternPainter old) => old.color != color;
}

/// Wraps a rounded card so a pair of cat ears peeks over its top edge.
class EarsCard extends StatelessWidget {
  const EarsCard({super.key, required this.color, required this.child, this.radius = 24});

  final Color color;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(left: 22, top: -10, child: _Ear(color: color, flip: false)),
            Positioned(right: 22, top: -10, child: _Ear(color: color, flip: true)),
            child,
          ],
        ),
      );
}

class _Ear extends StatelessWidget {
  const _Ear({required this.color, required this.flip});

  final Color color;
  final bool flip;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.rotationZ(flip ? 0.2 : -0.2),
          child: SizedBox(
            width: 32,
            height: 22,
            child: CustomPaint(painter: _EarPainter(color)),
          ),
        ),
      );
}

class _EarPainter extends CustomPainter {
  const _EarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width * 0.3, size.height * 0.1, size.width * 0.5, 0)
      ..quadraticBezierTo(size.width * 0.7, size.height * 0.1, size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_EarPainter old) => old.color != color;
}

/// Cat puns for finished pictures, picked by a stable hash so each picture
/// keeps its own.
String completionPun(String seed) {
  const puns = ['Purr-fect!', 'Meow-velous!', 'Claw-some!', 'Paw-some work!', 'Feline fine!', 'Simply purr-fection!'];
  return puns[seed.hashCode.abs() % puns.length];
}
