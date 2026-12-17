import 'package:flutter/material.dart';

import 'theme/paw_widgets.dart' show Art;
import 'theme/tokens.dart';

/// A stat chip in the Paint and Sort top bar (PAP-22): an icon and a short
/// value on the tint, like the PAP-19 prototype's HUD chips.
class HudChip extends StatelessWidget {
  const HudChip({
    super.key,
    required this.icon,
    required this.label,
    required this.semanticLabel,
    this.background,
    this.foreground,
    this.iconColor,
  });

  final IconData icon;
  final String label;

  /// What the icon means, read before the value ("Time", "Score").
  final String semanticLabel;
  final Color? background;
  final Color? foreground;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final fg = foreground ?? t.ink;
    return Semantics(
      label: '$semanticLabel $label',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: PawSpace.sm, vertical: PawSpace.xs),
        decoration: BoxDecoration(
          color: background ?? t.tint,
          borderRadius: BorderRadius.circular(PawRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor ?? fg),
            const SizedBox(width: PawSpace.xs),
            Text(
              label,
              style: TextStyle(fontFamily: 'Quicksand', fontSize: 13, fontWeight: FontWeight.w700, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// The slim progress bar of the Paint and Sort top bar: the accent on the tint.
class HudProgress extends StatelessWidget {
  const HudProgress({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return ClipRRect(
      borderRadius: BorderRadius.circular(PawRadius.pill),
      child: LinearProgressIndicator(value: value, minHeight: 8, color: t.accent, backgroundColor: t.tint),
    );
  }
}

/// The "How to play" card over a play canvas, with Mochi thinking (PAP-19
/// hint card): soft fill, soft ink, and a Got it button.
class MochiTipsCard extends StatelessWidget {
  const MochiTipsCard({super.key, required this.title, required this.tips, required this.onDone});

  final String title;
  final List<(IconData, String)> tips;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final text = Theme.of(context).textTheme;
    final body = text.bodyMedium?.copyWith(color: t.onSoft, fontSize: 14, height: 1.4);
    return Container(
      padding: const EdgeInsets.fromLTRB(PawSpace.lg, PawSpace.md, PawSpace.sm, PawSpace.xs),
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(PawRadius.tile),
        boxShadow: t.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            const Art('mochi/thinking.png', size: 48, label: 'Mochi thinking'),
            const SizedBox(width: PawSpace.sm),
            Expanded(child: Text(title, style: text.titleMedium?.copyWith(color: t.onSoft))),
          ]),
          const SizedBox(height: PawSpace.xs),
          for (final (icon, label) in tips)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: PawSpace.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: t.onSoft),
                  const SizedBox(width: PawSpace.sm),
                  Expanded(child: Text(label, style: body)),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: t.onSoft, minimumSize: const Size(48, 48)),
              onPressed: onDone,
              child: const Text('Got it'),
            ),
          ),
        ],
      ),
    );
  }
}
