import '../state/secrets.dart';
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
import 'pettable_mochi.dart';
import 'picture_export.dart';
import 'play_hud.dart' show formatClock;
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
  List<SecretInfo> secrets = const [],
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
      final time = formatClock(seconds);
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
                    const PettableMochi('mochi/happy.png', size: 88),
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
                                  child: Padding(
                                    padding: i.isOdd ? const EdgeInsets.only(bottom: PawSpace.md) : EdgeInsets.zero,
                                    child: Icon(
                                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                      size: i == 1 ? 52 : 44,
                                      color: i < stars ? t.star : t.muted,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    if (isBest && !relaxed) ...[
                      const SizedBox(height: PawSpace.sm),
                      PawChip(
                          icon: Icons.emoji_events_rounded,
                          iconColor: t.onSoft,
                          label: 'New best score',
                          color: t.soft),
                    ],
                    const SizedBox(height: PawSpace.md),
                    if (!relaxed)
                      Wrap(
                        spacing: PawSpace.sm,
                        runSpacing: PawSpace.sm,
                        alignment: WrapAlignment.center,
                        children: [
                          if (secondsLeft != null)
                            PawChip(
                              icon: Icons.timer_rounded,
                              iconColor: t.ink,
                              label: '${formatClock(secondsLeft)} left',
                              semanticLabel: 'Time left ${formatClock(secondsLeft)}',
                            )
                          else
                            PawChip(
                                icon: Icons.schedule_rounded,
                                iconColor: t.ink,
                                label: time,
                                semanticLabel: 'Time $time'),
                          if (bestCombo == null || bestCombo <= 1)
                            PawChip(
                              icon: Icons.close_rounded,
                              iconColor: t.ink,
                              label: '$mistakes ${mistakes == 1 ? 'mistake' : 'mistakes'}',
                            ),
                          PawChip(
                              icon: Icons.diamond_rounded,
                              iconColor: t.ink,
                              label: '$score',
                              semanticLabel: 'Score $score'),
                          if (bestCombo != null && bestCombo > 1)
                            PawChip(
                              icon: Icons.local_fire_department_rounded,
                              iconColor: t.streak,
                              label: 'Best ×$bestCombo',
                              semanticLabel: 'Best combo ×$bestCombo',
                            ),
                        ],
                      ),
                    if (boosters.isNotEmpty || unlocked.isNotEmpty) ...[
                      const SizedBox(height: PawSpace.md),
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
                            for (final (i, name) in unlocked.indexed) ...[
                              if (boosters.isNotEmpty || i > 0) const SizedBox(height: PawSpace.sm),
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
                    for (final (i, s) in secrets.indexed) ...[
                      SizedBox(height: i == 0 ? PawSpace.lg : PawSpace.sm),
                      SecretCard(secret: s),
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

/// "Secret found!": what she found and what it gives, on a starry card (PAP-45).
class SecretCard extends StatelessWidget {
  const SecretCard({super.key, required this.secret});

  final SecretInfo secret;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Secret found! ${secret.title}. ${secret.message}',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(PawSpace.md),
        decoration: BoxDecoration(
          color: Color.alphaBlend(t.star.withValues(alpha: 0.16), scheme.surface),
          borderRadius: BorderRadius.circular(PawRadius.tile),
          border: Border.all(color: t.star, width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: t.star.withValues(alpha: 0.28), shape: BoxShape.circle),
              child: Icon(secret.icon, color: scheme.onSurface),
            ),
            const SizedBox(width: PawSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Secret found! ${secret.title}',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: scheme.onSurface)),
                  const SizedBox(height: PawSpace.xs),
                  Text(secret.message, style: TextStyle(fontSize: 13, color: scheme.onSurface)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
