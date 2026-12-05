import 'dart:math' as math;
import 'dart:ui' show Color;

/// sRGB to CIE Lab (D65).
(double, double, double) _lab(Color c) {
  double lin(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = lin(c.r), g = lin(c.g), b = lin(c.b);
  final x = (r * 0.4124 + g * 0.3576 + b * 0.1805) / 0.95047;
  final y = r * 0.2126 + g * 0.7152 + b * 0.0722;
  final z = (r * 0.0193 + g * 0.1192 + b * 0.9505) / 1.08883;
  double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  final fx = f(x), fy = f(y), fz = f(z);
  return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
}

/// CIEDE2000 color difference between two Lab colors. About 2 is the
/// smallest difference people notice side by side; 10 and up reads as a
/// different color at a glance.
double _de2000((double, double, double) x, (double, double, double) y) {
  final (l1, a1, b1) = x;
  final (l2, a2, b2) = y;
  const rad = math.pi / 180;
  final c1 = math.sqrt(a1 * a1 + b1 * b1), c2 = math.sqrt(a2 * a2 + b2 * b2);
  final cm7 = math.pow((c1 + c2) / 2, 7).toDouble();
  final g = 0.5 * (1 - math.sqrt(cm7 / (cm7 + 6103515625.0)));
  final ap1 = a1 * (1 + g), ap2 = a2 * (1 + g);
  final cp1 = math.sqrt(ap1 * ap1 + b1 * b1), cp2 = math.sqrt(ap2 * ap2 + b2 * b2);
  double hue(double b, double a) {
    if (a == 0 && b == 0) return 0;
    final h = math.atan2(b, a) / rad;
    return h < 0 ? h + 360 : h;
  }

  final hp1 = hue(b1, ap1), hp2 = hue(b2, ap2);
  final dl = l2 - l1, dc = cp2 - cp1;
  var dh = 0.0;
  if (cp1 * cp2 != 0) {
    dh = hp2 - hp1;
    if (dh > 180) dh -= 360;
    if (dh < -180) dh += 360;
  }
  final dH = 2 * math.sqrt(cp1 * cp2) * math.sin(dh / 2 * rad);
  final lm = (l1 + l2) / 2, cm = (cp1 + cp2) / 2;
  var hm = hp1 + hp2;
  if (cp1 * cp2 != 0) {
    if ((hp1 - hp2).abs() > 180) hm += hm < 360 ? 360 : -360;
    hm /= 2;
  }
  final t = 1 -
      0.17 * math.cos((hm - 30) * rad) +
      0.24 * math.cos(2 * hm * rad) +
      0.32 * math.cos((3 * hm + 6) * rad) -
      0.20 * math.cos((4 * hm - 63) * rad);
  final dTheta = 30 * math.exp(-math.pow((hm - 275) / 25, 2));
  final cm7p = math.pow(cm, 7).toDouble();
  final rc = 2 * math.sqrt(cm7p / (cm7p + 6103515625.0));
  final sl = 1 + 0.015 * (lm - 50) * (lm - 50) / math.sqrt(20 + (lm - 50) * (lm - 50));
  final sc = 1 + 0.045 * cm, sh = 1 + 0.015 * cm * t;
  final rt = -math.sin(2 * dTheta * rad) * rc;
  final ql = dl / sl, qc = dc / sc, qh = dH / sh;
  return math.sqrt(ql * ql + qc * qc + qh * qh + rt * qc * qh);
}

/// CIEDE2000 difference between two colors.
double colorDistance(Color a, Color b) => _de2000(_lab(a), _lab(b));
