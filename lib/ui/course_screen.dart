import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/courses.dart' show unlockAfter;
import '../data/tutorial.dart';
import '../models/puzzle.dart';
import '../state/progress_store.dart';
import 'game_screen.dart';
import 'coach.dart';
import 'gem_style.dart';
import 'sort_screen.dart';
import 'theme/paw_widgets.dart';
import 'theme/tokens.dart';
import 'unlock_ui.dart';

/// Height of the footer line under a picture tile.
const _tileFooterHeight = 18.0;

class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key, required this.course});

  final Course course;

  @override
  State<CourseScreen> createState() => _CourseScreenState();

  /// Puts the remembered Paint/Sort tab back to Paint, for tests that switch to Sort.
  @visibleForTesting
  static void resetMode() => _CourseScreenState._lastMode = PlayMode.paint;
}

class _CourseScreenState extends State<CourseScreen> {
  /// Remembered while the app is open, so going back keeps the same mode.
  static PlayMode _lastMode = PlayMode.paint;
  PlayMode mode = _lastMode;
  bool _scrolled = false;

  Course get course => widget.course;

  void _updateScrolled(ScrollMetrics metrics) {
    final scrolled = metrics.pixels > 0;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    _updateScrolled(n.metrics);
    return false;
  }

  bool _onScrollMetrics(ScrollMetricsNotification n) {
    if (n.depth != 0) return false;
    _updateScrolled(n.metrics);
    return false;
  }

  static double? _sortProgress(Map<String, dynamic>? save, Puzzle p) {
    final board = save?['board'];
    if (save?['signature'] != p.signature || board is! String || board.length != p.cellCount) return null;
    var right = 0;
    for (var i = 0; i < p.cellCount; i++) {
      if (board.codeUnitAt(i) - 0x41 == p.cells[i]) right++;
    }
    return right / p.cellCount;
  }

  @override
  Widget build(BuildContext context) {
    final store = ProgressScope.of(context);
    final t = context.paw;
    final tint = t.courseTint(courseTintOf(course));
    final stars = store.starsIn(course.puzzles);
    final maxStars = ProgressStore.maxStarsIn(course.puzzles);
    return Scaffold(
      body: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tint,
              border: Border(bottom: BorderSide(color: _scrolled ? t.outline : Colors.transparent)),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  PawSpace.xs, MediaQuery.paddingOf(context).top + PawSpace.xs, PawSpace.xs, PawSpace.xs),
              child: Row(
                children: [
                  const BackButton(),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(course.title, maxLines: 1, style: Theme.of(context).textTheme.titleLarge),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: PawSpace.sm),
                  Padding(
                    padding: const EdgeInsets.only(right: PawSpace.md),
                    child: PawChip(
                      color: t.surface,
                      icon: Icons.star_rounded,
                      label: '$stars / $maxStars',
                      semanticLabel: '$stars of $maxStars stars',
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: _onScrollMetrics,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Container(
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(PawRadius.hero)),
                          ),
                          padding: const EdgeInsets.fromLTRB(PawSpace.lg, PawSpace.xs, PawSpace.lg, PawSpace.lg),
                          child: PawSegmented<PlayMode>(
                            items: [
                              (PlayMode.paint, 'Paint', Icons.brush_rounded),
                              (PlayMode.sort, 'Sort', Icons.swap_horiz_rounded),
                            ],
                            selected: mode,
                            onSelect: (m) => setState(() => mode = _lastMode = m),
                          ),
                        ),
                      ),
                      for (var l = 0; l < course.levels.length; l++) ..._level(context, store, l),
                      const SliverToBoxAdapter(child: SizedBox(height: PawSpace.xxl)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _level(BuildContext context, ProgressStore store, int l) {
    final sorting = mode == PlayMode.sort;
    final level = course.levels[l];
    final open = store.isLevelUnlocked(course, l, mode);
    final previous = l == 0 ? null : course.levels[l - 1];
    final header = SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(PawSpace.lg, l == 0 ? PawSpace.lg : PawSpace.xl, PawSpace.lg, PawSpace.lg),
        child: _LevelHeader(
          level: level,
          open: open,
          completed: store.completedIn(level.puzzles, mode),
          stars: [for (final p in level.puzzles) store.record(mode.key(p.id))?.bestStars ?? 0].fold(0, (a, b) => a + b),
        ),
      ),
    );
    if (!open) {
      final have = store.completedIn(previous!.puzzles, mode).clamp(0, unlockAfter);
      return [
        header,
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PawSpace.lg),
            child: _LockedLevel(
              message:
                  'Finish $unlockAfter ${previous.difficulty.label} ${mode.label} pictures to open ${level.difficulty.label}',
              have: have,
              need: unlockAfter,
            ),
          ),
        ),
      ];
    }
    // The first open picture not finished yet is the one to play next.
    final next = [
      for (var i = 0; i < level.puzzles.length; i++)
        if (!store.isCompleted(mode.key(level.puzzles[i].id)) && store.isPuzzleUnlocked(level, i, mode)) i,
    ].firstOrNull;
    return [
      header,
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: PawSpace.lg),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: PawSpace.md,
            crossAxisSpacing: PawSpace.md,
            childAspectRatio: .8,
          ),
          itemCount: level.puzzles.length,
          itemBuilder: (context, i) {
            final puzzle = level.puzzles[i];
            return _PuzzleTile(
              index: i,
              puzzle: puzzle,
              // A picture already played (say, as the daily picture) stays open.
              unlocked: store.isPuzzleUnlocked(level, i, mode) || store.isCompleted(mode.key(puzzle.id)),
              next: i == next,
              lockedHint: 'Finish the picture before this one to unlock it.',
              record: store.record(mode.key(puzzle.id)),
              saved: sorting ? null : store.savedFor(puzzle),
              sortProgress: sorting ? _sortProgress(store.sortSaved(puzzle.id), puzzle) : null,
              onOpen: () => openWithTutorial(
                context,
                mode: mode,
                store: store,
                tutorial: () => sorting
                    ? SortScreen(puzzle: tutorialPuzzle(), store: store, tutorial: true)
                    : GameScreen(puzzle: tutorialPuzzle(), store: store, tutorial: true),
                open: () => sorting
                    ? SortScreen(puzzle: puzzle, store: store, courseId: course.id)
                    : GameScreen(puzzle: puzzle, store: store, courseId: course.id),
              ),
            );
          },
        ),
      ),
    ];
  }
}

/// A difficulty as a colored sticker with Mochi, and how far she is in it.
class _LevelHeader extends StatelessWidget {
  const _LevelHeader({required this.level, required this.open, required this.completed, required this.stars});

  final Level level;
  final bool open;
  final int completed;
  final int stars;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final total = level.puzzles.length;
    final d = level.difficulty;
    return LayoutBuilder(
      builder: (context, box) {
        final title = StickerTitle(
          art: difficultyArt(d),
          text: d.label,
          artSize: 34,
          fontSize: 19,
          color: open ? difficultyColors[d] : t.tint,
          foreground: open ? fixedInk : t.muted,
          gray: !open,
        );
        final trailing = open
            ? MiniChip(
                label: stars > 0 ? '$completed / $total · $stars of ${total * 3} stars' : '$completed / $total',
                semanticLabel: '$completed of $total finished, $stars of ${total * 3} stars',
              )
            : PawChip(icon: Icons.lock_rounded, iconColor: t.ink, label: 'Locked');
        return Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: math.max(0, box.maxWidth - 96)),
              child: title,
            ),
            const SizedBox(width: PawSpace.sm),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: trailing),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// What a locked difficulty needs, with a bar.
class _LockedLevel extends StatelessWidget {
  const _LockedLevel({required this.message, required this.have, required this.need});

  final String message;
  final int have;
  final int need;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return Semantics(
      label: '$message. $have of $need',
      excludeSemantics: true,
      child: CustomPaint(
        foregroundPainter: DashedBorder(t.outline, PawRadius.tile, width: 2),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: PawSpace.md, vertical: PawSpace.md),
          decoration: BoxDecoration(color: t.tint, borderRadius: BorderRadius.circular(PawRadius.tile)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.ink)),
              const SizedBox(height: PawSpace.sm),
              Row(
                children: [
                  Expanded(child: PawBar(value: have / need, track: t.muted.withValues(alpha: .4))),
                  const SizedBox(width: PawSpace.sm),
                  Text('$have / $need', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PuzzleTile extends StatelessWidget {
  const _PuzzleTile({
    required this.index,
    required this.puzzle,
    required this.unlocked,
    required this.next,
    required this.lockedHint,
    required this.record,
    required this.saved,
    this.sortProgress,
    required this.onOpen,
  });

  final int index;
  final Puzzle puzzle;
  final bool unlocked;

  /// The picture to play next: an accent ring and "Play next".
  final bool next;
  final String lockedHint;
  final PuzzleRecord? record;
  final SavedGame? saved;

  /// Share of beads already in place for a Sort game in progress.
  final double? sortProgress;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final done = record != null;
    final progress = sortProgress ?? (saved == null ? 0.0 : saved!.placedCount / puzzle.cellCount);
    final started = !done && (saved != null || sortProgress != null);
    final label = done
        ? '${puzzle.title}, ${record!.bestStars} of 3 stars, best score ${record!.bestScore}'
        : !unlocked
            ? 'Picture ${index + 1}, locked'
            : started
                ? 'Picture ${index + 1}, ${(progress * 100).floor()} percent done'
                : 'Picture ${index + 1}${next ? ', play next' : ''}, ${puzzle.width} by ${puzzle.height}, ${puzzle.colorCount} colors';
    final Widget foot;
    if (done && record!.bestStars == 0) {
      foot = Icon(Icons.check_circle_rounded, size: 16, color: t.success);
    } else if (done) {
      foot = StarRow(stars: record!.bestStars);
    } else if (started) {
      foot = Text('${(progress * 100).floor()}%', style: _foot(t.ink));
    } else if (unlocked && next) {
      foot = Text('Play next', style: _foot(t.accent));
    } else if (unlocked) {
      foot = Text('Open', style: _foot(t.ink));
    } else {
      foot = Text('Mystery', style: _foot(t.muted, FontWeight.w600));
    }
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        // PAP-133: locked cards are empty slots (no fill, no shadow), quieter than open cards in both themes.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(PawRadius.tile),
          boxShadow: unlocked ? t.shadow : null,
        ),
        child: Material(
          color: unlocked ? t.surface : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PawRadius.tile),
            side: BorderSide(color: next ? t.accent : t.outline, width: next ? 2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: unlocked ? onOpen : () => showLockedHint(context, lockedHint),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(PawSpace.sm, PawSpace.sm, PawSpace.sm, PawSpace.sm),
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: done || started
                          ? CustomPaint(
                              painter:
                                  PuzzleThumbPainter.themed(context, puzzle, placed: saved?.placed, complete: done),
                              child: const SizedBox.expand(),
                            )
                          : ColoredBox(
                              color: t.tint,
                              child: Center(
                                child: unlocked
                                    ? Icon(Icons.help_rounded, size: 36, color: t.muted)
                                    : Icon(Icons.lock_rounded, size: 32, color: t.muted),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: PawSpace.xs),
                  SizedBox(height: _tileFooterHeight, child: FittedBox(fit: BoxFit.scaleDown, child: foot)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static TextStyle _foot(Color c, [FontWeight w = FontWeight.w700]) => TextStyle(fontSize: 13, fontWeight: w, color: c);
}
