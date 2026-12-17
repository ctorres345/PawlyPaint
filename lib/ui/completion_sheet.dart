import '../state/secrets.dart';
import 'package:flutter/material.dart';

import '../logic/boosters.dart';
import '../logic/photo_frames.dart';
import '../models/puzzle.dart';
import '../state/achievements.dart';
import 'badges.dart';
import 'cat_mascot.dart';
import 'frame_picker.dart';
import 'booster_bar.dart' show boosterIcon;
import 'gem_style.dart';
import 'pettable_mochi.dart';
import 'picture_export.dart';
import 'replay.dart';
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
      final scheme = Theme.of(context).colorScheme;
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
                    const PettableMochi('mochi/trophy.png', size: 72),
                    const SizedBox(height: PawSpace.sm),
                    Text(
                      title == 'Masterpiece complete!' ? completionPun(puzzle.id) : title,
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: PawSpace.xs),
                    Text(puzzle.title,
                        textAlign: TextAlign.center, style: text.titleMedium?.copyWith(color: scheme.primary)),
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
                            children: [
                              for (var i = 0; i < 3; i++)
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1),
                                  duration: reduceMotion ? Duration.zero : Duration(milliseconds: 400 + i * 250),
                                  curve: Curves.elasticOut,
                                  builder: (context, v, child) => Transform.scale(scale: v, child: child),
                                  child: Icon(
                                    i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                    size: 48,
                                    color: i < stars ? const Color(0xFFFFC107) : scheme.outlineVariant,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    if (isBest && !relaxed) ...[
                      const SizedBox(height: PawSpace.sm),
                      Chip(
                        avatar: Icon(Icons.emoji_events_rounded, size: 18, color: scheme.onSurface),
                        label: const Text('New best score'),
                        labelStyle: TextStyle(color: scheme.onSurface),
                        backgroundColor: scheme.tertiaryContainer,
                      ),
                    ],
                    const SizedBox(height: PawSpace.lg),
                    if (!relaxed)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _Stat(label: 'Score', value: '$score'),
                          if (secondsLeft != null)
                            _Stat(
                                label: 'Time left',
                                value: '${secondsLeft ~/ 60}:${(secondsLeft % 60).toString().padLeft(2, '0')}')
                          else
                            _Stat(label: 'Time', value: time),
                          if (bestCombo != null && bestCombo > 1)
                            _Stat(label: 'Best combo', value: '×$bestCombo')
                          else
                            _Stat(label: 'Mistakes', value: '$mistakes'),
                        ],
                      ),
                    if (boosters.isNotEmpty) ...[
                      const SizedBox(height: PawSpace.lg),
                      Wrap(
                        spacing: PawSpace.sm,
                        runSpacing: PawSpace.sm,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final MapEntry(key: b, value: n) in boosters.entries)
                            Chip(
                              avatar: Icon(boosterIcon(b), size: 18, color: scheme.primary),
                              label: Text('+$n ${b.label}'),
                              backgroundColor: scheme.primaryContainer,
                            ),
                        ],
                      ),
                    ],
                    if (unlocked.isNotEmpty) ...[
                      const SizedBox(height: PawSpace.lg),
                      Wrap(
                        spacing: PawSpace.sm,
                        runSpacing: PawSpace.sm,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final name in unlocked)
                            Chip(
                              avatar: Icon(Icons.lock_open_rounded, size: 18, color: scheme.primary),
                              label: Text('New! $name'),
                              backgroundColor: scheme.secondaryContainer,
                            ),
                        ],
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

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(value, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: text.labelMedium),
      ],
    );
  }
}
