import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/unlocks.dart';
import '../state/progress_store.dart';
import '../state/settings.dart';
import 'theme/paw_widgets.dart';

/// The 3-star reward that opens Mochi's outfit (PAP-14 tables, PAP-45).
const mochiOutfitRewardId = 'reward.mochi.outfit';

/// What the outfit is called in Settings.
const mochiOutfitName = "Painter's beret";

/// Where the beret sits on one Mochi pose, in fractions of the art's own
/// width and height: the middle of its band, its width, and its tilt.
class BeretSpot {
  const BeretSpot({required this.aspect, required this.x, required this.y, required this.width, this.tilt = -0.14});

  /// The art's width over its height, to find it inside a square [Art].
  final double aspect;
  final double x;
  final double y;

  /// The beret's width, as a fraction of the art's width.
  final double width;

  /// Radians; negative leans it to her right ear (our left), at a jaunty angle.
  final double tilt;
}

/// Poses that can wear the beret. The others (the trophy and the light bulb
/// above her head, headphones, sleeping and the rest) keep their own look.
const beretSpots = {
  'mochi/avatar.png': BeretSpot(aspect: 1, x: .50, y: .235, width: .54),
  'mochi/waving.png': BeretSpot(aspect: 400 / 343, x: .455, y: .205, width: .32),
  'mochi/happy.png': BeretSpot(aspect: 400 / 243, x: .46, y: .265, width: .32),
  'mochi/celebrate.png': BeretSpot(aspect: 1, x: .495, y: .262, width: .30, tilt: -.28),
  'mochi/painting.png': BeretSpot(aspect: 448 / 512, x: .50, y: .15, width: .46),
};

/// Whether Mochi wears her outfit: picked in Settings and still open (a save
/// copied from another phone may not have earned it).
bool mochiOutfitWorn(BuildContext context) {
  final settings = SettingsScope.maybeOf(context);
  if (settings == null || !settings.mochiOutfit) return false;
  return ProgressScope.maybeOf(context)?.currentUnlocks.isUnlocked(mochiOutfitRewardId) ?? false;
}

/// Whether [rewards] include the outfit, so its celebration shows her wearing it.
bool celebratesOutfit(Iterable<Reward> rewards) => rewards.any((r) => r.id == mochiOutfitRewardId);

/// Whether the outfit reward is open in [unlocks].
bool mochiOutfitOpen(UnlockState unlocks) => unlocks.isUnlocked(mochiOutfitRewardId);

/// Mochi art from `assets/art/mochi/` that wears the painter's beret once she
/// has earned it and put it on. A pose without a [beretSpots] entry shows as it is.
class MochiArt extends StatelessWidget {
  const MochiArt(this.path, {super.key, required this.size, this.label, this.outfit});

  /// Path under `assets/art/`, like `mochi/waving.png`.
  final String path;
  final double size;
  final String? label;

  /// Forces the beret on or off; null follows [mochiOutfitWorn].
  final bool? outfit;

  @override
  Widget build(BuildContext context) {
    final art = Art(path, size: size, label: label);
    final spot = beretSpots[path];
    if (spot == null || !(outfit ?? mochiOutfitWorn(context))) return art;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        art,
        IgnorePointer(child: CustomPaint(size: Size.square(size), painter: BeretPainter(spot))),
      ],
    );
  }
}

/// Draws a berry beret in the art's style: round shapes with a thick brown outline.
class BeretPainter extends CustomPainter {
  const BeretPainter(this.spot);

  final BeretSpot spot;

  static const _outline = Color(0xFF4A2A20);
  static const _cap = Color(0xFFE85D75);
  static const _band = Color(0xFFC9465E);

  @override
  void paint(Canvas canvas, Size size) {
    final drawn = Alignment.center
        .inscribe(applyBoxFit(BoxFit.contain, Size(spot.aspect, 1), size).destination, Offset.zero & size);
    final drawnW = drawn.width, drawnH = drawn.height, left = drawn.left, top = drawn.top;
    final u = spot.width * drawnW;
    canvas
      ..save()
      ..translate(left + spot.x * drawnW, top + spot.y * drawnH)
      ..rotate(spot.tilt);
    final stroke = Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .045)
      ..strokeJoin = StrokeJoin.round;
    void shape(Path p, Color fill) {
      canvas
        ..drawPath(p, Paint()..color = fill)
        ..drawPath(p, stroke);
    }

    shape(
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(u * .04, -u * .36), width: u * .08, height: u * .12),
            Radius.circular(u * .04))),
      _cap,
    );
    shape(Path()..addOval(Rect.fromCenter(center: Offset(0, -u * .14), width: u, height: u * .42)), _cap);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(-u * .05, -u * .15), width: u * .74, height: u * .26),
      math.pi * 1.08,
      math.pi * .34,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .05
        ..strokeCap = StrokeCap.round,
    );
    shape(
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: u * .78, height: u * .15), Radius.circular(u * .075))),
      _band,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BeretPainter old) => old.spot != spot;
}
