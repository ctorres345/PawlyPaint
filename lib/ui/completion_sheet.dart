import 'package:flutter/material.dart';

import '../logic/boosters.dart';
import '../logic/photo_frames.dart';
import '../models/puzzle.dart';
import '../state/achievements.dart';
import 'badges.dart';
import 'cat_mascot.dart';
import 'frame_picker.dart';
import 'booster_bar.dart' show boosterArt;
import 'gem_style.dart';
import 'picture_export.dart';
import 'replay.dart';
import 'theme/paw_widgets.dart';
import 'theme/tokens.dart';

Future<void> showCompletionSheet(
  BuildContext context, {
  required Puzzle puzzle,
  required int score,
  required int stars,
  required int seconds,
  required int mistakes,
  required bool isBest,
  bool relaxed = false,
  List<Achievement> badges = const [],
  List<String> unlocked = const [],
  Map<Booster, int> boosters = const {},
  int? bestCombo,
  int? secondsLeft,
  List<int>? replayOrder,
  String title = 'Masterpiece complete!',
  String done = 'Back to the course',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      final t = context.paw;
      final time = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: PawSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PawSpace.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Art('mochi/happy.png', size: 88, label: 'Happy Mochi'),
                    Text(
                      title == 'Masterpiece complete!' ? completionPun(puzzle.id) : title,
                      textAlign: TextAlign.center,
                      style: text.headlineSmall,
                    ),
                    const SizedBox(height: PawSpace.xs),
                    Text(puzzle.title, textAlign: TextAlign.center, style: text.titleMedium?.copyWith(color: t.accent)),
                    const SizedBox(height: PawSpace.lg),
                    Builder(builder: (context) {
                      final frame = usableFrame(context);
                      // One size with or without a frame, so picking one doesn't move the picker.
                      return SizedBox.square(
                        dimension: 180,
                        child: FramedPreview(
                          frame: frame,
                          aspect: puzzle.width / puzzle.height,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(frame == PhotoFrame.none ? 12 : 4),
                            child: CustomPaint(painter: PuzzleThumbPainter(puzzle, complete: true)),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: PawSpace.lg),
                    if (relaxed) Text('Painted at your own pace.', style: text.titleMedium),
                    if (!relaxed && secondsLeft == null)
                      Builder(
                        builder: (context) {
                          final reduceMotion = MediaQuery.disableAnimationsOf(context);
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < 3; i++)
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1),
                                  duration: reduceMotion ? Duration.zero : Duration(milliseconds: 400 + i * 250),
                                  curve: Curves.elasticOut,
                                  builder: (context, v, child) => Transform.scale(scale: v, child: child),
                                  // The middle star sits higher and bigger, like the prototype.
                                  child: Padding(
                                    padding: i.isOdd ? const EdgeInsets.only(bottom: PawSpace.md) : EdgeInsets.zero,
                                    child: Icon(
                                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                      size: i == 1 ? 52 : 44,
                                      color: i < stars ? t.star : t.outline,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    if (isBest && !relaxed) ...[
                      const SizedBox(height: PawSpace.sm),
                      _SheetChip(
                        icon: Icons.emoji_events_rounded,
                        iconColor: t.star,
                        label: 'New best score',
                        background: t.soft,
                        foreground: t.onSoft,
                      ),
                    ],
                    const SizedBox(height: PawSpace.md),
                    if (!relaxed)
                      Wrap(
                        spacing: PawSpace.sm,
                        runSpacing: PawSpace.sm,
                        alignment: WrapAlignment.center,
                        children: [
                          if (secondsLeft != null)
                            _SheetChip(
                                icon: Icons.timer_rounded,
                                label: '${secondsLeft ~/ 60}:${(secondsLeft % 60).toString().padLeft(2, '0')} left',
                                semantic: 'Time left')
                          else
                            _SheetChip(icon: Icons.schedule_rounded, label: time, semantic: 'Time'),
                          if (bestCombo == null || bestCombo <= 1)
                            _SheetChip(
                                icon: Icons.close_rounded,
                                label: '$mistakes ${mistakes == 1 ? 'mistake' : 'mistakes'}'),
                          _SheetChip(icon: Icons.diamond_rounded, label: '$score', semantic: 'Score'),
                          if (bestCombo != null && bestCombo > 1)
                            _SheetChip(
                              icon: Icons.local_fire_department_rounded,
                              iconColor: t.streak,
                              label: 'Best ×$bestCombo',
                              semantic: 'Combo',
                            ),
                        ],
                      ),
                    if (boosters.isNotEmpty || unlocked.isNotEmpty) ...[
                      const SizedBox(height: PawSpace.md),
                      // Rewards with the illustrated icons (PAP-19).
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: PawSpace.lg, vertical: PawSpace.md),
                        decoration: BoxDecoration(color: t.tint, borderRadius: BorderRadius.circular(PawRadius.tile)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (boosters.isNotEmpty)
                              Wrap(
                                spacing: PawSpace.md,
                                runSpacing: PawSpace.xs,
                                children: [
                                  for (final MapEntry(key: b, value: n) in boosters.entries)
                                    Row(mainAxisSize: MainAxisSize.min, children: [
                                      Art(boosterArt(b), size: 32),
                                      const SizedBox(width: PawSpace.xs),
                                      Text('+$n ${b.label}', style: text.labelMedium),
                                    ]),
                                ],
                              ),
                            for (final name in unlocked) ...[
                              if (boosters.isNotEmpty || name != unlocked.first) const SizedBox(height: PawSpace.sm),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: PawSpace.md, vertical: PawSpace.sm),
                                decoration:
                                    BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(PawRadius.chip)),
                                child: Row(children: [
                                  Icon(Icons.auto_awesome_rounded, size: 20, color: t.onSoft),
                                  const SizedBox(width: PawSpace.sm),
                                  Expanded(
                                      child: Text('New! $name unlocked',
                                          style: text.labelMedium?.copyWith(color: t.onSoft))),
                                ]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: PawSpace.lg),
                      Wrap(
                        spacing: PawSpace.sm,
                        runSpacing: PawSpace.sm,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final (b, tier) in [for (final b in badges) (b, context.paw.tiers[b.tier]!)])
                            Chip(
                              avatar: Icon(achievementIcon(b), size: 18, color: tier.frame),
                              label: Text(newBadgeLabel(b)),
                              labelStyle: TextStyle(color: tier.text, fontWeight: FontWeight.w700),
                              backgroundColor: tier.fill,
                              side: BorderSide(color: tier.frame, width: 2),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: PawSpace.lg),
                  ],
                ),
              ),
              // Outside the side padding, so the row runs to the sheet's edges and a frame that
              // doesn't fit peeks out and can be tapped.
              const FramePicker(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PawSpace.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: PawSpace.xs),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: PawSpace.xs,
                      children: [
                        if (replayOrder != null && replayOrder.isNotEmpty)
                          TextButton.icon(
                            onPressed: () => showReplay(context, puzzle: puzzle, order: replayOrder),
                            icon: const Icon(Icons.slow_motion_video_rounded),
                            label: const Text('Watch replay'),
                          ),
                        SavePictureButton(puzzle: puzzle),
                      ],
                    ),
                    const SizedBox(height: PawSpace.sm),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: () => Navigator.pop(context),
                        child: Text(done),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// A stat or reward chip on the sheet: an icon and a short value on the tint (PAP-19).
class _SheetChip extends StatelessWidget {
  const _SheetChip({
    required this.icon,
    required this.label,
    this.semantic,
    this.iconColor,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final String label;

  /// What the value means, read first ("Score 120").
  final String? semantic;
  final Color? iconColor;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final fg = foreground ?? t.ink;
    return Semantics(
      label: semantic == null ? label : '$semantic $label',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: PawSpace.md, vertical: PawSpace.xs),
        decoration: BoxDecoration(color: background ?? t.tint, borderRadius: BorderRadius.circular(PawRadius.chip)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: iconColor ?? fg),
          const SizedBox(width: PawSpace.xs),
          Text(label, style: TextStyle(fontFamily: 'Quicksand', fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
        ]),
      ),
    );
  }
}
