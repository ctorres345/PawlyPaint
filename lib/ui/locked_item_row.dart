import 'package:flutter/material.dart';

import '../logic/unlocks.dart';
import 'theme/tokens.dart';
import 'unlock_ui.dart' show picturesWord;

/// "Unlocks at 30 pictures with 3 stars" (no "30 3-star", which reads as one number).
String unlocksAtText(int need) => 'Unlocks at $need ${picturesWord(need)} with 3 stars';

/// A locked cosmetic in Settings: its name, what opens it and how far she is.
/// Shared by canvases (PAP-16) and the palettes, drill looks and jukebox
/// songs that follow (PAP-44, PAP-46, PAP-47).
class LockedItemRow extends StatelessWidget {
  const LockedItemRow({
    super.key,
    required this.name,
    required this.need,
    required this.have,
    this.leading,
    this.hint,
  });

  /// The item, like "Ocean canvas".
  final String name;

  /// 3-star pictures it needs in this build (or what [hint] counts).
  final int need;

  /// 3-star pictures she has (or what [hint] counts). Shown up to [need].
  final int have;

  /// What opens it, when that is not 3-star pictures: like "Finish every Garden picture" for a jukebox song.
  final String? hint;

  /// A small picture of the item, in its true colors.
  final Widget? leading;

  /// The row for [reward], read from [unlocks] so the number is the build's scaled threshold.
  factory LockedItemRow.forReward(
    Reward reward,
    UnlockState unlocks, {
    Key? key,
    required String name,
    Widget? leading,
  }) =>
      LockedItemRow(
        key: key,
        name: name,
        need: unlocks.threshold(reward),
        have: unlocks.threeStars,
        leading: leading,
      );

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final shown = have.clamp(0, need);
    final text = Theme.of(context).textTheme;
    final opens = hint ?? unlocksAtText(need);
    return Semantics(
      label: '$name, locked. $opens. ${hint == null ? 'You have $shown' : '$shown of $need done'}.',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PawSpace.sm),
        child: Row(
          children: [
            if (leading != null) ...[
              SizedBox.square(dimension: 36, child: leading),
              const SizedBox(width: PawSpace.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lock_rounded, size: 14, color: t.muted),
                      const SizedBox(width: PawSpace.xs),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: t.ink,
                          ),
                        ),
                      ),
                      Text('$shown/$need', style: text.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(opens, style: text.bodySmall),
                  const SizedBox(height: PawSpace.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: need == 0 ? 1 : shown / need,
                      minHeight: 6,
                      color: t.accent,
                      backgroundColor: t.soft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
