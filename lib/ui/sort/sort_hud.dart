part of '../sort_screen.dart';

class _SortStats extends StatelessWidget {
  const _SortStats({
    required this.relaxed,
    required this.progress,
    required this.seconds,
    required this.left,
    this.countdown = false,
    this.meter,
  });

  final bool relaxed;

  /// Time Attack: [seconds] counts down and turns red near the end.
  final bool countdown;

  final double progress;
  final int seconds;
  final int left;

  /// The star meter row under the progress bar, when stars count.
  final Widget? meter;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final text = Theme.of(context).textTheme;
    final time = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final meter = this.meter;
    // Under 10 seconds the clock turns danger red once and stays still: no pulsing.
    final urgent = countdown && seconds <= 10;
    final Widget clock = countdown
        ? Semantics(
            label: 'Time left $time',
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: PawSpace.md, vertical: PawSpace.xs),
              decoration: BoxDecoration(
                color: urgent ? t.danger : t.soft,
                borderRadius: BorderRadius.circular(PawRadius.pill),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.timer_rounded, size: 22, color: urgent ? t.surface : t.onSoft),
                const SizedBox(width: PawSpace.xs),
                Text(time,
                    style: TextStyle(
                        fontFamily: 'Quicksand',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: urgent ? t.surface : t.onSoft)),
              ]),
            ),
          )
        : HudChip(icon: Icons.hourglass_top_rounded, label: time, semanticLabel: 'Time');
    return Container(
      color: t.bg,
      padding: const EdgeInsets.fromLTRB(PawSpace.md, 0, PawSpace.md, PawSpace.sm),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(
          children: [
            Expanded(child: HudProgress(value: progress)),
            const SizedBox(width: PawSpace.sm),
            Flexible(
              flex: 0,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Text('$left to sort', style: text.labelMedium),
                    if (!relaxed) ...[const SizedBox(width: PawSpace.sm), clock],
                  ],
                ),
              ),
            ),
          ],
        ),
        if (meter != null) ...[const SizedBox(height: PawSpace.sm), meter],
      ]),
    );
  }
}

class _SortTips extends StatelessWidget {
  const _SortTips({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => MochiTipsCard(
        title: 'Sort the beads',
        onDone: onDone,
        tips: const [
          (
            Icons.touch_app_outlined,
            'Tap a misplaced bead to pick it up, together with the misplaced beads of its color touching it.'
          ),
          (Icons.inventory_2_outlined, 'Tap the tray to put them there. That leaves empty spots behind.'),
          (Icons.auto_awesome_rounded, 'Pick up the color an empty spot needs, then tap the glowing spot.'),
          (Icons.bolt_rounded, 'Good drops in a row build a combo for bonus points.'),
          (Icons.tips_and_updates_outlined, 'Stuck? The hint button shows a good next move.'),
        ],
      );
}

/// The live combo: a badge that pops on each good drop, with a bar that
/// drains until the combo lapses.
class _ComboMeter extends StatelessWidget {
  const _ComboMeter({required this.game, required this.tick, required this.drained});

  final SortController game;

  /// Paces the draining bar (about 30 frames a second, not every vsync).
  final Listenable tick;

  /// How much of the bar has drained, 0..1 (1: the combo lapsed).
  final double Function() drained;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([game, tick]),
        builder: (context, _) {
          final combo = game.comboNow();
          final left = 1 - drained();
          final show = combo >= 2 && left > 0;
          final reduceMotion = MediaQuery.disableAnimationsOf(context);
          return AnimatedOpacity(
            opacity: show ? 1 : 0,
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(combo),
              tween: Tween(begin: 1.35, end: 1),
              duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 380),
              curve: Curves.elasticOut,
              builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
              child: Semantics(
                liveRegion: true,
                label: show ? 'Combo $combo' : null,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFF8A65), Color(0xFFFFC107)]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 8, offset: Offset(0, 3))],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Combo ×$combo',
                        style: text.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 84,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: left,
                            minHeight: 5,
                            color: Colors.white,
                            backgroundColor: Colors.white30,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A small preview of the finished picture. Hold it to see the whole
/// finished picture on the canvas.
class _PeekThumb extends StatelessWidget {
  const _PeekThumb({required this.puzzle, required this.onPeek});

  final Puzzle puzzle;
  final ValueChanged<bool> onPeek;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Preview the finished picture',
      hint: 'Press and hold',
      child: Listener(
        onPointerDown: (_) => onPeek(true),
        onPointerUp: (_) => onPeek(false),
        onPointerCancel: (_) => onPeek(false),
        child: Container(
          decoration: BoxDecoration(
            color: context.paw.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.paw.outline),
            boxShadow: context.paw.shadow,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox.square(
                    dimension: 56,
                    child: CustomPaint(painter: PuzzleThumbPainter(puzzle, complete: true)),
                  ),
                ),
                const SizedBox(height: 2),
                Text('Hold to peek', style: text.labelSmall?.copyWith(color: context.paw.ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
