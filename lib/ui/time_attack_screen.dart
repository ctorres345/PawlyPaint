import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/tutorial.dart';
import '../logic/time_attack.dart';
import '../models/puzzle.dart';
import '../state/progress_store.dart';
import 'coach.dart';
import 'sort_screen.dart';
import 'theme/paw_widgets.dart' show Art, StickerTitle;
import 'theme/tokens.dart';
import 'unlock_ui.dart' show DashedBorder;

/// Time Attack: pick a difficulty, then sort a random picture of that size
/// before the clock runs out.
class TimeAttackScreen extends StatelessWidget {
  const TimeAttackScreen({super.key, required this.courses});

  final List<Course> courses;

  static final _rng = math.Random();

  void _play(BuildContext context, ProgressStore store, Difficulty d) {
    final pool = [
      for (final c in courses)
        for (final l in c.levels)
          if (l.difficulty == d) ...l.puzzles
    ];
    if (pool.isEmpty) return;
    final puzzle = pool[_rng.nextInt(pool.length)];
    _open(context, store, () => SortScreen(puzzle: puzzle, store: store, timeAttack: d, seed: _rng.nextInt(1 << 30)));
  }

  void _playDaily(BuildContext context, ProgressStore store) {
    final today = TimeAttack.daily(ProgressStore.clock(), courses);
    _open(
      context,
      store,
      () => SortScreen(
        puzzle: today.puzzle,
        store: store,
        timeAttack: today.difficulty,
        seed: today.seed,
        dailyChallenge: true,
      ),
    );
  }

  void _open(BuildContext context, ProgressStore store, Widget Function() open) => openWithTutorial(
        context,
        mode: PlayMode.sort,
        store: store,
        tutorial: () => SortScreen(puzzle: tutorialPuzzle(), store: store, tutorial: true),
        open: open,
      );

  // Follows the app's light or dark theme like the menus (PAP-22).
  @override
  Widget build(BuildContext context) {
    final store = ProgressScope.of(context);
    final t = context.paw;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Time Attack')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(PawSpace.lg, PawSpace.xs, PawSpace.lg, PawSpace.xl),
        children: [
          Text(
            'Sort a surprise picture before the clock runs out. Every good drop adds a second, '
            'big combos add two. Hints and shakes cost ${TimeAttack.helpCost} seconds.',
            style: text.bodyMedium?.copyWith(color: t.muted, fontSize: 14, height: 1.45),
          ),
          // Room for the card's ears above it.
          const SizedBox(height: PawSpace.xl),
          _DailyChallengeCard(
            difficulty: TimeAttack.daily(ProgressStore.clock(), courses).difficulty,
            record: store.dailyTimeAttack(ProgressStore.clock()),
            onPlay: () => _playDaily(context, store),
          ),
          const SizedBox(height: PawSpace.xl),
          const StickerTitle(art: 'icons/hourglass.png', text: 'Free play', artSize: 30),
          const SizedBox(height: PawSpace.lg),
          for (final d in Difficulty.values) ...[
            _DifficultyCard(
              difficulty: d,
              record: store.timeAttack(d),
              unlocked: store.isTimeAttackUnlocked(d),
              onPlay: () => _play(context, store, d),
            ),
            const SizedBox(height: PawSpace.md),
          ],
        ],
      ),
    );
  }
}

String _clock(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({required this.difficulty, required this.record, required this.unlocked, required this.onPlay});

  final Difficulty difficulty;
  final TimeAttackRecord record;
  final bool unlocked;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final text = Theme.of(context).textTheme;
    final previous = difficulty.index > 0 ? Difficulty.values[difficulty.index - 1] : null;
    final caption = text.bodySmall?.copyWith(color: t.muted);
    final lines = unlocked
        ? [
            record.plays == 0
                ? 'Not played yet'
                : '${record.wins > 0 ? 'Best ${record.bestScore} · ' : ''}${record.wins}/${record.plays} won'
                    '${record.bestCombo > 1 ? ' · combo ×${record.bestCombo}' : ''}',
            if (record.wins > 0) 'Most time left: ${_clock(record.bestLeft)}',
          ]
        : ['Win a ${previous!.label} round to unlock'];
    final row = Row(
      children: [
        unlocked
            ? const Art('mochi/stopwatch.png', size: 48)
            : Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: t.surface, borderRadius: BorderRadius.circular(16)),
                child: Icon(Icons.lock_rounded, color: t.muted),
              ),
        const SizedBox(width: PawSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(difficulty.label, style: text.titleMedium?.copyWith(color: unlocked ? t.ink : t.muted)),
              for (final l in lines) Text(l, style: caption),
            ],
          ),
        ),
        if (unlocked) Icon(Icons.chevron_right_rounded, color: t.muted),
      ],
    );
    final radius = BorderRadius.circular(PawRadius.tile);
    return Semantics(
      button: true,
      label: unlocked
          ? '${difficulty.label}, best score ${record.bestScore}, ${record.wins} wins'
          : '${difficulty.label}, locked',
      excludeSemantics: true,
      child: CustomPaint(
        foregroundPainter: unlocked ? null : DashedBorder(t.outline, PawRadius.tile, width: 2),
        child: Container(
          decoration: BoxDecoration(
            color: unlocked ? t.surface : t.tint,
            borderRadius: radius,
            border: unlocked ? Border.all(color: t.outline) : null,
            boxShadow: unlocked ? t.shadow : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: unlocked
                  ? onPlay
                  : () => ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(
                      content: Text('Win a ${previous!.label} round to unlock ${difficulty.label}.'),
                      behavior: SnackBarBehavior.floating,
                    )),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: PawSpace.lg, vertical: PawSpace.md),
                  child: row,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Today's challenge: the same surprise board all day, so every try is a
/// shot at a better score. The screen's one card with cat ears (PAP-19).
class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({required this.difficulty, required this.record, required this.onPlay});

  final Difficulty difficulty;
  final TimeAttackRecord record;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final text = Theme.of(context).textTheme;
    final tries = '${record.plays} ${record.plays == 1 ? 'try' : 'tries'}';
    final status = record.plays == 0
        ? 'Not played yet'
        : record.wins == 0
            ? 'Not beaten yet · $tries'
            : 'Best today ${record.bestScore} · $tries';
    Widget ear({double? left, double? right}) => Positioned(
          top: -7,
          left: left,
          right: right,
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(6)),
            ),
          ),
        );
    final radius = BorderRadius.circular(PawRadius.hero);
    return Semantics(
      button: true,
      label: "Today's challenge, ${difficulty.label}. $status",
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ear(left: 30),
          ear(right: 30),
          Material(
            color: t.soft,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPlay,
              child: Padding(
                padding: const EdgeInsets.all(PawSpace.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Art('mochi/stopwatch.png', size: 40),
                      const SizedBox(width: PawSpace.sm),
                      Expanded(
                        child: Text("Today's challenge · ${difficulty.label}",
                            style: text.titleMedium?.copyWith(color: t.onSoft)),
                      ),
                    ]),
                    const SizedBox(height: PawSpace.sm),
                    Text('A new board every day. Same picture on every try.',
                        style: text.bodyMedium?.copyWith(color: t.onSoft, fontSize: 14)),
                    const SizedBox(height: PawSpace.md),
                    Row(
                      children: [
                        Expanded(child: Text(status, style: text.labelMedium?.copyWith(color: t.onSoft))),
                        const SizedBox(width: PawSpace.sm),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                          onPressed: onPlay,
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: const Text('Play'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
