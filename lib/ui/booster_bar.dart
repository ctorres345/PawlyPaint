import 'package:flutter/material.dart';

import '../logic/boosters.dart';
import 'theme/paw_widgets.dart' show Art;
import 'theme/tokens.dart';

IconData boosterIcon(Booster b) => switch (b) {
      Booster.bomb => Icons.flare_rounded,
      Booster.wand => Icons.auto_fix_high_rounded,
      Booster.brush => Icons.brush_rounded,
    };

/// The illustrated booster art under `assets/art/` (PAP-19, PAP-61).
String boosterArt(Booster b) => switch (b) {
      Booster.bomb => 'icons/bomb.png',
      Booster.wand => 'icons/wand.png',
      Booster.brush => 'icons/brush.png',
    };

/// The round booster buttons floating over the canvas corner, each with how
/// many are left. An armed bomb or a running brush glows.
class BoosterBar extends StatelessWidget {
  const BoosterBar({
    super.key,
    required this.count,
    required this.active,
    required this.onTap,
    this.isOpen = _always,
    this.axis = Axis.vertical,
  });

  static bool _always(Booster _) => true;

  /// Boosters that are not open yet are left out of the bar.
  final bool Function(Booster) isOpen;

  final int Function(Booster) count;
  final bool Function(Booster) active;
  final ValueChanged<Booster> onTap;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    return Flex(
      direction: axis,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final b in Booster.values.where(isOpen))
          Padding(
            padding: const EdgeInsets.all(4),
            child: _BoosterButton(booster: b, count: count(b), active: active(b), onTap: () => onTap(b)),
          ),
      ],
    );
  }
}

class _BoosterButton extends StatelessWidget {
  const _BoosterButton({required this.booster, required this.count, required this.active, required this.onTap});

  final Booster booster;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final empty = count == 0 && !active;
    return Tooltip(
      message: '${booster.label}: ${booster.help}',
      child: Semantics(
        button: true,
        toggled: booster == Booster.wand ? null : active,
        label: '${booster.label}, $count left',
        excludeSemantics: true,
        child: Badge(
          isLabelVisible: !active,
          label: Text('$count', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          backgroundColor: empty ? t.muted : t.accent,
          textColor: empty ? t.surface : t.onAccent,
          offset: const Offset(-2, 2),
          // An armed bomb or a running brush is ringed in the accent on the soft fill: one change, no glow loop.
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? t.soft : t.surface,
              border: Border.all(color: active ? t.accent : t.outline, width: active ? 2 : 1),
              boxShadow: t.shadow,
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(
                  child: Opacity(opacity: empty ? 0.45 : 1, child: Art(boosterArt(booster), size: 44)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
