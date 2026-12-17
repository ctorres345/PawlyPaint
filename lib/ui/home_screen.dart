import 'dart:math' as math;

import 'mochi_outfit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../data/rewards.dart';
import '../data/tutorial.dart';
import '../logic/unlocks.dart';
import '../models/puzzle.dart';
import '../state/achievements.dart';
import '../state/progress_store.dart';
import '../state/settings.dart';
import 'badges_screen.dart';
import 'cat_mascot.dart';
import 'coach.dart';
import 'course_screen.dart';
import 'gallery_screen.dart';
import 'game_screen.dart';
import 'gem_style.dart';
import 'music_sheet.dart';
import 'settings_screen.dart';
import 'sort_screen.dart';
import 'theme/paw_widgets.dart';
import 'theme/tokens.dart';
import 'time_attack_screen.dart';
import 'unlock_ui.dart';
import 'unlocks_screen.dart';

/// Home C from the PAP-19 canvas: top bar with the nameplate, today's picture
/// and Time Attack, the courses, Keep painting, the unlock strip and the dock.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.courses, this.initialTab = DockItem.home});

  final List<Course> courses;

  /// The tab shown first.
  final DockItem initialTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Tells Home when another screen opens over it. Register it in the app's `navigatorObservers`.
final homeRouteObserver = RouteObserver<PageRoute<dynamic>>();

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  List<Course> get courses => widget.courses;

  late DockItem _tab = widget.initialTab;

  /// Courses that were open at the last build, to spot one that just opened.
  Set<String>? _open;

  /// Courses to pop in on the shelf; each leaves once its pop-in has played.
  /// Never holds the Now painting course: its card stands in for the pop-in.
  final Set<String> _justOpened = {};

  /// Courses that opened while another screen or dialog covered Home. Its
  /// tickers may be muted then (also during a cancelled back swipe), so a
  /// pop-in would run out unseen; they join [_justOpened] once Home is the
  /// current route with tickers on, and both changes rebuild Home.
  final Set<String> _openedUnseen = {};
  bool _caughtUp = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) homeRouteObserver.subscribe(this, route);
    if (_caughtUp) return;
    _caughtUp = true;
    // One summary for everything open and never celebrated, after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final store = ProgressScope.of(context);
      final ids = catchUpIds(store.unlockState(courses));
      if (ids.isNotEmpty && !store.isReadOnly) await showCatchUp(context, store, ids);
      // Badges she already qualified for when they reached the app (an update adds a course or a badge):
      // one note now, not a pile on the next completion sheet.
      // A read-only save can't remember the note was shown, so it would repeat on every launch.
      if (!mounted || store.isReadOnly) return;
      final badges = takeNewAchievements(courses, store);
      if (badges.isEmpty) return;
      final summary = _summary = showEarnedBadgesSummary(context, badges, onOpen: () => _go(DockItem.badges));
      // Once it has left by itself, closing it again would hide some other note.
      summary.closed.whenComplete(() {
        if (identical(_summary, summary)) _summary = null;
      });
    });
  }

  Future<void> _openTimeAttack(ProgressStore store) async {
    final nav = Navigator.of(context);
    if (!store.introduced.contains(UnlockTables.modeTimeAttack)) {
      await showMochiDialog(
        context,
        title: 'Time Attack!',
        message: 'Race the clock: finish a picture before time runs out. Every second counts, so be speedy!',
        button: "I'm ready",
        art: 'mochi/stopwatch.png',
      );
      await store.markIntroduced(UnlockTables.modeTimeAttack);
    }
    if (!mounted) return;
    await nav.push(MaterialPageRoute(builder: (_) => TimeAttackScreen(courses: courses)));
  }

  /// The badge summary while it is up. It is about Home, so it closes when another screen opens.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _summary;

  @override
  void didPushNext() {
    _summary?.close();
    _summary = null;
  }

  @override
  void dispose() {
    homeRouteObserver.unsubscribe(this);
    super.dispose();
  }

  void _go(DockItem item) {
    if (item == _tab) return;
    _summary?.close();
    _summary = null;
    setState(() => _tab = item);
  }

  Widget _tabBody() => switch (_tab) {
        DockItem.home => const SizedBox.shrink(),
        DockItem.gallery => GalleryScreen(courses: courses, embedded: true),
        DockItem.unlocks => const UnlocksScreen(embedded: true),
        DockItem.badges => BadgesScreen(courses: courses, embedded: true),
      };

  @override
  Widget build(BuildContext context) {
    final store = ProgressScope.of(context);
    final unlocks = store.unlockState(courses);
    final openNow = {
      for (final c in courses)
        if (unlocks.isCourseOpen(c.id)) c.id,
    };
    _openedUnseen.addAll(openNow.difference(_open ?? openNow));
    _open = openNow;
    if (_tab == DockItem.home && TickerMode.valuesOf(context).enabled && (ModalRoute.of(context)?.isCurrent ?? true)) {
      _justOpened.addAll(_openedUnseen);
      _openedUnseen.clear();
    }
    final totalStars = courses.fold(0, (s, c) => s + store.starsIn(c.puzzles));
    final maxStars = courses.fold(0, (s, c) => s + ProgressStore.maxStarsIn(c.puzzles));
    final dailyId = store.dailyPuzzleId(ProgressStore.clock(), [for (final c in courses) ...c.puzzles]);
    final inProgress = keepPainting(store, courses, unlocks, dailyId: dailyId);
    final now = nowPainting(inProgress, store, courses, unlocks);
    _justOpened.remove(now?.id);
    final settings = SettingsScope.maybeOf(context);
    final dailyOpen = unlocks.isModeOpen(UnlockTables.modeDaily);
    final timeAttackOpen = unlocks.isModeOpen(UnlockTables.modeTimeAttack);
    final sectionGapHeight = MediaQuery.sizeOf(context).height >= _tallPhone ? PawSpace.xxl : PawSpace.xl;
    final sectionGap = SizedBox(height: sectionGapHeight);
    return PopScope(
      canPop: _tab == DockItem.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = DockItem.home);
      },
      child: Scaffold(
        body: Stack(
          children: [
            if (_tab != DockItem.home)
              Positioned.fill(child: _tabBody())
            else ...[
              const Positioned.fill(child: PawPattern()),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _TopBar(
                      name: settings?.playerName ?? AppSettings.defaultPlayerName,
                      title: currentTitleChoice(courses, store, chosen: settings?.playerTitle),
                      onNameplate: () => _go(DockItem.badges),
                    ),
                    Expanded(
                      child: _FooterScroll(
                        padding: EdgeInsets.fromLTRB(
                          PawSpace.lg,
                          _heroTagRoom,
                          PawSpace.lg,
                          PawDock.clearance + MediaQuery.paddingOf(context).bottom,
                        ),
                        footer: Padding(
                          padding: const EdgeInsets.only(top: PawSpace.xl),
                          child: _UnlockStrip(unlocks: unlocks, onTap: () => _go(DockItem.unlocks)),
                        ),
                        children: [
                          if (store.isReadOnly) ...[const _ReadOnlyBanner(), const SizedBox(height: PawSpace.xl)],
                          _Collapse(
                            child: store.freshPaintPending
                                ? Column(
                                    key: const ValueKey('freshPaint'),
                                    children: [_FreshPaintCard(onClose: store.dismissFreshPaint), _gapAboveTaggedCard],
                                  )
                                : const SizedBox.shrink(),
                          ),
                          _HeroRow(
                            daily: _DailyCard(courses: courses, store: store, unlocks: unlocks),
                            timeAttack: _TimeAttackCard(
                              store: store,
                              open: timeAttackOpen,
                              sortDone: unlocks.finishedSort,
                              onRace: () => _openTimeAttack(store),
                            ),
                            dailyOpen: dailyOpen,
                            timeAttackOpen: timeAttackOpen,
                          ),
                          sectionGap,
                          StickerHeader(
                            title: const StickerTitle(art: 'icons/gem_paw.png', text: 'Courses', artSize: 30),
                            trailing: MiniChip(
                              icon: Icons.star_rounded,
                              label: '$totalStars / $maxStars',
                              semanticLabel: '$totalStars of $maxStars stars',
                            ),
                          ),
                          const SizedBox(height: PawSpace.xl),
                          if (now != null) ...[
                            _NowPaintingCard(course: now, store: store),
                            const SizedBox(height: PawSpace.xl)
                          ],
                          _CourseShelf(
                            courses: [
                              for (final c in courses)
                                if (c != now) c,
                            ],
                            store: store,
                            unlocks: unlocks,
                            justOpened: _justOpened,
                            onCelebrated: _justOpened.remove,
                          ),
                          if (inProgress.isNotEmpty) ...[
                            sectionGap,
                            StickerHeader(
                              title: const StickerTitle(art: 'icons/brush.png', text: 'Keep painting', artSize: 30),
                              trailing: MiniChip(label: '${inProgress.length} in progress'),
                            ),
                            const SizedBox(height: PawSpace.xl),
                            _KeepPaintingRow(
                              items: inProgress.take(3).toList(),
                              store: store,
                              unlocks: unlocks,
                              dailyId: dailyId,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Positioned(
              left: PawSpace.md,
              right: PawSpace.md,
              bottom: PawSpace.md + MediaQuery.paddingOf(context).bottom,
              child: PawDock(
                onSelect: _go,
                selected: _tab,
                dots: {if (unlocks.newRewards.isNotEmpty) DockItem.unlocks},
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A picture she started and left: where it lives, which mode, and how far she got.
class InProgress {
  const InProgress({
    required this.course,
    required this.level,
    required this.puzzle,
    required this.mode,
    required this.placed,
    required this.progress,
    this.savedAt,
  });

  final Course course;
  final Level level;
  final Puzzle puzzle;
  final PlayMode mode;

  /// '1'/'0' per cell for [PuzzleThumbPainter]: placed drills (Paint) or correctly sorted beads (Sort).
  final String placed;
  final double progress;
  final DateTime? savedAt;
}

({String placed, double progress, DateTime? savedAt})? _sortInProgress(Map<String, dynamic>? save, Puzzle p) {
  if (save == null || save['signature'] != p.signature) return null;
  final board = save['board'];
  if (board is! String || board.length != p.cellCount) return null;
  final moves =
      (save['placed'] is int ? save['placed'] as int : 0) + (save['shakes'] is int ? save['shakes'] as int : 0);
  if (moves <= 0) return null;
  final codes = List<int>.filled(p.cellCount, 0x30);
  var right = 0;
  for (var i = 0; i < p.cellCount; i++) {
    if (board.codeUnitAt(i) - 0x41 == p.cells[i]) {
      codes[i] = 0x31;
      right++;
    }
  }
  final at = save['at'] is int ? DateTime.fromMillisecondsSinceEpoch(save['at'] as int) : null;
  return (
    placed: String.fromCharCodes(codes),
    progress: p.cellCount == 0 ? 0.0 : right / p.cellCount,
    savedAt: at,
  );
}

/// Every started Paint or Sort picture she can open, newest save first; saves
/// without a time keep course order after them (PAP-20, PAP-141). A picture in
/// a locked course or level (say, an old daily) is left out, except [dailyId],
/// today's picture, which opens as the daily.
List<InProgress> keepPainting(ProgressStore store, List<Course> courses, UnlockState unlocks, {String? dailyId}) {
  bool canOpen(Course c, int li, Puzzle p, PlayMode mode) =>
      p.id == dailyId ||
      (unlocks.isCourseOpen(c.id) && (store.isLevelUnlocked(c, li, mode) || store.isCompleted(mode.key(p.id))));

  final list = <InProgress>[];
  for (final c in courses) {
    for (final (li, l) in c.levels.indexed) {
      for (final p in l.puzzles) {
        if (store.savedFor(p) case final g? when g.placedCount > 0) {
          if (canOpen(c, li, p, PlayMode.paint)) {
            list.add(InProgress(
              course: c,
              level: l,
              puzzle: p,
              mode: PlayMode.paint,
              placed: g.placed,
              progress: p.cellCount == 0 ? 0.0 : g.placedCount / p.cellCount,
              savedAt: g.savedAt,
            ));
          }
        }
        if (_sortInProgress(store.sortSaved(p.id), p) case final s?) {
          if (canOpen(c, li, p, PlayMode.sort)) {
            list.add(InProgress(
              course: c,
              level: l,
              puzzle: p,
              mode: PlayMode.sort,
              placed: s.placed,
              progress: s.progress,
              savedAt: s.savedAt,
            ));
          }
        }
      }
    }
  }
  final order = {for (var i = 0; i < list.length; i++) list[i]: i};
  list.sort((a, b) {
    final ta = a.savedAt, tb = b.savedAt;
    if (ta != null && tb != null && ta != tb) return tb.compareTo(ta);
    if (ta != null && tb == null) return -1;
    if (ta == null && tb != null) return 1;
    return order[a]!.compareTo(order[b]!);
  });
  return list;
}

/// The course for the "Now painting" card: the last open course she played,
/// else the latest picture she left, else the first open course with pictures
/// left, else the first open course.
Course? nowPainting(List<InProgress> inProgress, ProgressStore store, List<Course> courses, UnlockState unlocks) {
  final lastId = store.lastCourse;
  if (lastId != null && unlocks.isCourseOpen(lastId)) {
    for (final c in courses) {
      if (c.id == lastId) return c;
    }
  }
  // Today's picture can come from a locked course; the card must not open one.
  final latest = inProgress.where((i) => unlocks.isCourseOpen(i.course.id)).firstOrNull;
  if (latest != null) return latest.course;
  final open = courses.where((c) => unlocks.isCourseOpen(c.id));
  return open.where((c) => store.completedIn(c.puzzles) < c.puzzles.length).firstOrNull ?? open.firstOrNull;
}

/// Scrolls [children] with [footer] after them. When they are shorter than
/// the screen the footer sits at the bottom, just above the dock; when longer
/// it follows the last child (PAP-137).
class _FooterScroll extends StatelessWidget {
  const _FooterScroll({required this.padding, required this.footer, required this.children});

  final EdgeInsets padding;
  final Widget footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, constraints.maxHeight - padding.vertical)),
          child: RepaintBoundary(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                footer,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.name, required this.title, required this.onNameplate});

  final String name;

  /// Her chosen or best title, with the tier that colors the medal.
  final TitleChoice title;
  final VoidCallback onNameplate;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mode = dark ? 'dark' : 'light';
    final dpr = math.max(2.0, MediaQuery.devicePixelRatioOf(context));
    return Padding(
      padding: const EdgeInsets.fromLTRB(PawSpace.md, PawSpace.sm, PawSpace.sm, PawSpace.md),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Semantics(
              header: true,
              label: 'PawlyPaint',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/art/brand/mark_$mode.png',
                    width: _markWidth,
                    height: 32,
                    cacheWidth: math.max(1, (_markWidth * dpr).round()),
                    fit: BoxFit.contain,
                  ),
                  if (box.maxWidth >= _wordmarkMinBarWidth) ...[
                    const SizedBox(width: PawSpace.xs),
                    Padding(
                      padding: const EdgeInsets.only(top: PawSpace.xs),
                      child: Image.asset(
                        'assets/art/brand/wordmark_$mode.png',
                        width: _wordmarkWidth,
                        height: 15,
                        cacheWidth: math.max(1, (_wordmarkWidth * dpr).round()),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: PawSpace.sm),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Nameplate(name: name, title: title.title, tier: title.tier, onTap: onNameplate),
              ),
            ),
            const SizedBox(width: PawSpace.sm),
            const MusicButton(sticker: true),
            const SizedBox(width: PawSpace.sm),
            SquareButton(
              icon: Icons.settings_rounded,
              tooltip: 'Settings',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
            ),
          ],
        ),
      ),
    );
  }
}

/// A save from a newer build is shown but never written over.
class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner();

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(PawSpace.md),
        decoration: BoxDecoration(
          color: t.soft,
          borderRadius: BorderRadius.circular(PawRadius.tile),
          border: Border.all(color: t.outline, width: 2),
        ),
        child: Row(
          children: [
            Icon(Icons.info_rounded, color: t.onSoft),
            const SizedBox(width: PawSpace.sm),
            Expanded(
              child: Text(
                'This progress comes from a newer PawlyPaint, so changes are not saved. '
                'Update the app to keep your progress safe.',
                style: TextStyle(color: t.onSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _gapAboveTaggedCard = SizedBox(height: PawSpace.xl);

const _tallPhone = 800.0;
const _heroTagRoom = PawSpace.xl;

const _wrapRoundingSlack = 0.01;

const _markWidth = 34.0;
const _wordmarkWidth = 82.0;
const _wordmarkMinBarWidth = _markWidth +
    PawSpace.xs +
    _wordmarkWidth +
    PawSpace.sm +
    Nameplate.minWidth +
    2 * (PawSpace.sm + SquareButton.size);

/// Shrinks and fades out a child that leaves, so the cards below glide up
/// instead of jumping. Closes at once with reduce motion. Each child
/// needs its own key or type.
class _Collapse extends StatelessWidget {
  const _Collapse({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeOut,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) => ClipRect(
        clipper: const _OpenTopClipper(),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) =>
              Align(alignment: Alignment.topCenter, heightFactor: animation.value, child: child),
          child: FadeTransition(opacity: animation, child: child),
        ),
      ),
      child: child,
    );
  }
}

/// Clips only the bottom edge, so a tag that pokes out above a card stays whole.
class _OpenTopClipper extends CustomClipper<Rect> {
  const _OpenTopClipper();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-size.width, -size.height - 100, size.width * 2, size.height);

  @override
  bool shouldReclip(_OpenTopClipper oldClipper) => false;
}

/// Says why her progress is empty after the Fresh paint reset, until she closes it (PAP-78).
class _FreshPaintCard extends StatelessWidget {
  const _FreshPaintCard({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return HeroCard(
      color: t.soft,
      tag: TagPill(icon: Icons.auto_awesome_rounded, label: 'Fresh paint!', color: t.accent, foreground: t.onAccent),
      padding: const EdgeInsets.fromLTRB(PawSpace.lg, PawSpace.xl, PawSpace.md, PawSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              liveRegion: true,
              label: 'Fresh paint! New pictures, fresh start',
              excludeSemantics: true,
              child: Text(
                'New pictures, fresh start',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: t.ink),
              ),
            ),
          ),
          const SizedBox(width: PawSpace.sm),
          Semantics(
            container: true,
            child: SquareButton(icon: Icons.close_rounded, tooltip: 'Dismiss', onPressed: onClose),
          ),
        ],
      ),
    );
  }
}

/// Today's surprise picture and the daily streak.
class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.courses, required this.store, required this.unlocks});

  final List<Course> courses;
  final ProgressStore store;
  final UnlockState unlocks;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final today = ProgressStore.clock();
    final all = [for (final c in courses) ...c.puzzles];
    final id = store.dailyPuzzleId(today, all);
    final puzzle = all.firstWhere((p) => p.id == id);
    final done = store.dailyDoneToday(today);
    final streak = store.streak(today);
    if (!unlocks.isModeOpen(UnlockTables.modeDaily)) return const _LockedHero.daily();
    void play() => _pickDailyMode(context, store, puzzle);
    return Semantics(
      container: true,
      label: done ? "Today's picture is done. Streak: $streak days" : "Today's surprise picture. Streak: $streak days",
      child: HeroCard(
        color: t.soft,
        tag: TagPill(
          icon: Icons.calendar_today_rounded,
          label: "Today's picture",
          color: t.accent,
          foreground: t.onAccent,
        ),
        onTap: play,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final thumb = (box.maxWidth * .46).clamp(44.0, 66.0);
                  return Row(
                    children: [
                      _TiltedThumb(puzzle: puzzle, done: done, placed: store.savedFor(puzzle)?.placed, size: thumb),
                      const SizedBox(width: PawSpace.sm),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: MiniChip(
                            icon: Icons.local_fire_department_rounded,
                            iconColor: t.streak,
                            label: streak == 1 ? '1 day' : '$streak days',
                            semanticLabel: '$streak day streak',
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: PawSpace.sm),
            ChunkyButton(
              label: done ? 'Done' : 'Paint',
              icon: done ? Icons.check_rounded : Icons.brush_rounded,
              color: t.accent,
              foreground: t.onAccent,
              onPressed: play,
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's picture as a tilted photo with a sparkle.
class _TiltedThumb extends StatelessWidget {
  const _TiltedThumb({required this.puzzle, required this.done, required this.placed, required this.size});

  final Puzzle puzzle;
  final bool done;
  final String? placed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return Transform.rotate(
      angle: -0.07,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(PawSpace.xs),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.outline, width: 2),
              boxShadow: lip(t, 3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: SizedBox.square(
                dimension: size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: PuzzleThumbPainter.themed(context, puzzle, complete: done, placed: placed)),
                    if (!done) Center(child: Icon(Icons.card_giftcard_rounded, color: t.accent, size: size * .45)),
                  ],
                ),
              ),
            ),
          ),
          Positioned(top: -12, right: -12, child: Icon(Icons.auto_awesome_rounded, size: 22, color: t.star)),
        ],
      ),
    );
  }
}

class _TimeAttackCard extends StatelessWidget {
  const _TimeAttackCard({required this.store, required this.open, required this.sortDone, required this.onRace});

  final ProgressStore store;
  final bool open;
  final int sortDone;
  final VoidCallback onRace;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    if (!open) return _LockedHero.timeAttack(sortDone: sortDone);
    final best = Difficulty.values.map((d) => store.timeAttack(d)).where((r) => r.wins > 0).fold(0, (m, r) {
      return r.bestLeft > m ? r.bestLeft : m;
    });
    final bestText = best > 0 ? '${best ~/ 60}:${(best % 60).toString().padLeft(2, '0')}' : '--';
    return Semantics(
      container: true,
      label: best > 0 ? 'Time Attack. Best: $bestText left' : 'Time Attack',
      child: HeroCard(
        color: t.courseTint(CourseTint.purple),
        tag: TagPill(icon: Icons.bolt_rounded, label: 'Time Attack', color: t.surface, foreground: t.ink),
        onTap: onRace,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Transform.rotate(angle: .17, child: const Art('mochi/stopwatch.png', size: 52)),
                  const SizedBox(width: PawSpace.sm),
                  // Shrinks on narrow phones and big text instead of overflowing.
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: ExcludeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Best', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.ink)),
                            Text(bestText, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: t.ink)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PawSpace.sm),
            ChunkyButton(
              label: 'Race',
              icon: Icons.play_arrow_rounded,
              color: t.star,
              foreground: fixedInk,
              onPressed: onRace,
            ),
          ],
        ),
      ),
    );
  }
}

const _heroMinHeight = 176.0;

/// Today's picture beside Time Attack, both the same height: [_heroMinHeight],
/// or taller when a locked card needs room for its whole hint at large text.
class _HeroRow extends StatelessWidget {
  const _HeroRow({
    required this.daily,
    required this.timeAttack,
    required this.dailyOpen,
    required this.timeAttackOpen,
  });

  final Widget daily;
  final Widget timeAttack;
  final bool dailyOpen;
  final bool timeAttackOpen;

  @override
  Widget build(BuildContext context) {
    Widget sized(Widget card, bool open) => open ? _OpenHeroHeight(child: card) : card;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 12, child: sized(daily, dailyOpen)),
        const SizedBox(width: PawSpace.lg),
        Expanded(flex: 10, child: sized(timeAttack, timeAttackOpen)),
      ],
    );
    if (dailyOpen && timeAttackOpen) return SizedBox(height: _heroMinHeight, child: row);
    return IntrinsicHeight(
      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: _heroMinHeight), child: row),
    );
  }
}

/// Answers intrinsic height queries for an open hero card with
/// [_heroMinHeight]: its thumb uses a LayoutBuilder, which can't answer them,
/// and only a locked card should make the row taller.
class _OpenHeroHeight extends SingleChildRenderObjectWidget {
  const _OpenHeroHeight({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOpenHeroHeight();
}

class _RenderOpenHeroHeight extends RenderProxyBox {
  @override
  double computeMinIntrinsicHeight(double width) => _heroMinHeight;

  @override
  double computeMaxIntrinsicHeight(double width) => _heroMinHeight;
}

/// A hero card that is not open yet: dashed, with what it needs.
class _LockedHero extends StatelessWidget {
  const _LockedHero.daily()
      : icon = Icons.calendar_today_rounded,
        title = "Today's picture",
        unlockMode = UnlockTables.modeDaily,
        progress = null;
  const _LockedHero.timeAttack({required int sortDone})
      : icon = Icons.bolt_rounded,
        title = 'Time Attack',
        unlockMode = UnlockTables.modeTimeAttack,
        progress = (sortDone, UnlockTables.timeAttackAfterSort, 'Sort');

  final IconData icon;
  final String title;
  final String unlockMode;
  final (int done, int goal, String unit)? progress;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final condition = unlockCondition(unlockMode);
    final headerAndHint = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Icon(Icons.lock_rounded, size: 20, color: t.muted),
            const SizedBox(width: PawSpace.sm),
            Flexible(
              child: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: t.ink)),
            ),
          ],
        ),
        const SizedBox(height: PawSpace.sm),
        Text(condition, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
    final label = switch (progress) {
      (final done, final goal, final unit) =>
        '$title, locked. $condition. ${done.clamp(0, goal)} of $goal $unit finished',
      null => '$title, locked. $condition',
    };
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: LockedSurface(
        child: InkWell(
          onTap: () => showLockedHint(context, condition),
          child: Padding(
            padding: const EdgeInsets.all(PawSpace.md),
            // The hero row grows to fit this, so nothing here is cut.
            child: switch (progress) {
              (final done, final goal, final unit) => Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    headerAndHint,
                    const SizedBox(height: PawSpace.md),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${done.clamp(0, goal)}/$goal $unit',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.ink),
                        ),
                        const SizedBox(height: PawSpace.xs),
                        PawBar(
                          value: goal == 0 ? 0 : done.clamp(0, goal) / goal,
                          track: dark ? t.bg : t.surface,
                        ),
                      ],
                    ),
                  ],
                ),
              null => headerAndHint,
            },
          ),
        ),
      ),
    );
  }
}

class _NowPaintingCard extends StatelessWidget {
  const _NowPaintingCard({required this.course, required this.store});

  final Course course;
  final ProgressStore store;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final stars = store.starsIn(course.puzzles);
    final max = ProgressStore.maxStarsIn(course.puzzles);
    return Semantics(
      button: true,
      label: 'Now painting: ${course.title}, $stars of $max stars',
      excludeSemantics: true,
      child: HeroCard(
        color: t.courseTint(courseTintOf(course)),
        padding: const EdgeInsets.all(PawSpace.md),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CourseScreen(course: course))),
        child: Row(
          children: [
            Art(courseArt(course), size: 84),
            const SizedBox(width: PawSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Now painting', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.onSoft)),
                  const SizedBox(height: PawSpace.xs),
                  Text(
                    course.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: t.ink),
                  ),
                  const SizedBox(height: PawSpace.sm),
                  PawBar(value: max == 0 ? 0 : stars / max, track: t.surface, height: 7),
                  const SizedBox(height: PawSpace.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, size: 15, color: t.star),
                        const SizedBox(width: PawSpace.xs),
                        Text('$stars/$max', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.ink)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 28, color: t.accent),
          ],
        ),
      ),
    );
  }
}

/// Every course but the Now painting one, four to a row, so none hides past
/// the screen edge (PAP-137). A short last row is centered.
class _CourseShelf extends StatelessWidget {
  const _CourseShelf({
    required this.courses,
    required this.store,
    required this.unlocks,
    required this.justOpened,
    required this.onCelebrated,
  });

  final List<Course> courses;
  final ProgressStore store;
  final UnlockState unlocks;
  final Set<String> justOpened;

  /// Called once a course's pop-in has played, so it never plays again.
  ///
  /// With Reduce motion the pop-in has no duration, so this runs during build:
  /// it must not call `setState` or anything else that marks a widget dirty.
  final void Function(String courseId) onCelebrated;

  static const columns = 4;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = math.max(0.0, (constraints.maxWidth - (columns - 1) * PawSpace.md) / columns - _wrapRoundingSlack);
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: PawSpace.md,
          runSpacing: PawSpace.xl,
          children: [
            for (final c in courses)
              _ShelfCourse(
                // TweenAnimationBuilder ignores a new begin value, so an opened course needs a new element to pop in.
                key: ValueKey((c.id, justOpened.contains(c.id))),
                course: c,
                store: store,
                unlocks: unlocks,
                width: cell,
                celebrate: justOpened.contains(c.id),
                onCelebrated: () => onCelebrated(c.id),
              ),
          ],
        );
      },
    );
  }
}

class _ShelfCourse extends StatelessWidget {
  const _ShelfCourse({
    super.key,
    required this.course,
    required this.store,
    required this.unlocks,
    required this.width,
    required this.celebrate,
    required this.onCelebrated,
  });

  final Course course;
  final ProgressStore store;
  final UnlockState unlocks;
  final double width;

  /// True when the course opened while she was playing: it pops in once.
  final bool celebrate;

  /// Called when the pop-in ends. It can run during build (Reduce motion
  /// makes the pop-in instant), so it must not call `setState`.
  final VoidCallback onCelebrated;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final open = unlocks.isCourseOpen(course.id);
    final String caption;
    final String label;
    final VoidCallback onTap;
    if (open) {
      final stars = store.starsIn(course.puzzles);
      final max = ProgressStore.maxStarsIn(course.puzzles);
      caption = '$stars/$max';
      label = '${course.title}, $stars of $max stars';
      onTap = () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CourseScreen(course: course)));
    } else {
      final need = UnlockTables.courseStars[course.id] ?? 0;
      final have = unlocks.gateStars.clamp(0, need);
      final condition = '${unlockCondition(UnlockTables.courseId(course.id), starsLeft: need - have)} ${course.title}';
      caption = '$have/$need';
      label = '${course.title}, locked. $have of $need stars. $condition';
      onTap = () => showLockedHint(context, condition);
    }
    final item = Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(PawRadius.tile),
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.courseTint(courseTintOf(course)),
                        shape: BoxShape.circle,
                        border: Border.all(color: t.outline, width: 3),
                      ),
                      child: Art(courseArt(course), size: 52, gray: !open),
                    ),
                    if (!open)
                      Positioned(
                        right: -6,
                        bottom: -8,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: t.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: t.outline, width: 2),
                          ),
                          child: Icon(Icons.lock_rounded, size: 15, color: t.ink),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: PawSpace.sm),
              _FitTitle(course.title,
                  width: width, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.ink)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // An icon, not a text star: Quicksand has no star glyph.
                    if (!open) ...[
                      Icon(Icons.star_rounded, size: 13, color: t.muted),
                      const SizedBox(width: PawSpace.xs),
                    ],
                    Text(
                      caption,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!celebrate) return item;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      onEnd: onCelebrated,
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.9 + 0.1 * v, child: child),
      ),
      child: item,
    );
  }
}

/// A course name on one line, in full: it scales down as a whole when a
/// narrow cell needs it, inside a box of the 11 pt line's height, so every
/// caption in a grid row lines up (PAP-137).
class _FitTitle extends StatelessWidget {
  const _FitTitle(this.text, {required this.width, required this.style});

  final String text;
  final double width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final line = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final height = line.height;
    line.dispose();
    return SizedBox(
      width: width,
      height: height,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1, softWrap: false, style: style),
      ),
    );
  }
}

/// Up to three pictures she left half done.
class _KeepPaintingRow extends StatelessWidget {
  const _KeepPaintingRow({
    required this.items,
    required this.store,
    required this.unlocks,
    required this.dailyId,
  });

  final List<InProgress> items;
  final ProgressStore store;
  final UnlockState unlocks;

  /// Today's picture: resuming it here still counts for the streak.
  final String dailyId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 2 * PawSpace.sm) / 3;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: PawSpace.sm),
              SizedBox(
                width: w,
                child: _KeepPaintingCard(
                  item: items[i],
                  store: store,
                  daily: items[i].puzzle.id == dailyId,
                  courseOpen: unlocks.isCourseOpen(items[i].course.id),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _KeepPaintingCard extends StatelessWidget {
  const _KeepPaintingCard({
    required this.item,
    required this.store,
    required this.daily,
    required this.courseOpen,
  });

  static const _sortBadgeTop = 6.0;

  final InProgress item;
  final ProgressStore store;
  final bool daily;
  final bool courseOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final pct = (item.progress * 100).round();
    final level = item.level.difficulty.label;
    final sorting = item.mode == PlayMode.sort;
    final modeLabel = sorting ? 'Sort, $pct percent sorted' : '$pct percent painted';
    final courseId = courseOpen ? item.course.id : null;
    return Semantics(
      button: true,
      label: '${item.puzzle.title}, ${item.course.title}, $level, $modeLabel',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(PawRadius.tile), boxShadow: lip(t)),
            child: Material(
              color: t.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(PawRadius.tile),
                side: BorderSide(color: t.outline, width: 3),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => sorting
                        ? SortScreen(puzzle: item.puzzle, store: store, daily: daily, courseId: courseId)
                        : GameScreen(puzzle: item.puzzle, store: store, daily: daily, courseId: courseId),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(PawSpace.sm),
                  child: Column(
                    children: [
                      LayoutBuilder(
                        builder: (context, box) {
                          final side = box.maxWidth.clamp(0.0, 78.0);
                          return Container(
                            width: side,
                            height: side,
                            padding: const EdgeInsets.all(PawSpace.xs),
                            decoration: BoxDecoration(
                              color: t.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: t.outline, width: 2),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CustomPaint(
                                painter: PuzzleThumbPainter.themed(context, item.puzzle, placed: item.placed),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: PawSpace.sm),
                      PawBar(value: item.progress),
                      const SizedBox(height: PawSpace.xs),
                      Text(
                        item.course.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.ink),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(left: -8, top: -10, child: Art(difficultyArt(item.level.difficulty), size: 30)),
          if (sorting)
            Positioned(
              right: PawSpace.xs,
              top: -_sortBadgeTop,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: t.accent,
                  borderRadius: BorderRadius.circular(PawRadius.pill),
                  border: Border.all(color: t.surface, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: PawSpace.sm, vertical: PawSpace.xs),
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: Text(
                      'Sort',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.onAccent, height: 1.0),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Asks whether to play today's picture in Paint or Sort mode.
void _pickDailyMode(BuildContext context, ProgressStore store, Puzzle puzzle) {
  void play(PlayMode mode) => openWithTutorial(
        context,
        mode: mode,
        store: store,
        tutorial: () => mode == PlayMode.sort
            ? SortScreen(puzzle: tutorialPuzzle(), store: store, tutorial: true)
            : GameScreen(puzzle: tutorialPuzzle(), store: store, tutorial: true),
        open: () => mode == PlayMode.sort
            ? SortScreen(puzzle: puzzle, store: store, daily: true)
            : GameScreen(puzzle: puzzle, store: store, daily: true),
      );
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(PawSpace.xl, 0, PawSpace.xl, PawSpace.sm),
            child: Text('How do you want to play today?', style: Theme.of(sheet).textTheme.titleMedium),
          ),
          ListTile(
            leading: const Icon(Icons.brush_rounded),
            title: const Text('Paint'),
            subtitle: const Text('Fill numbered spots with matching drills'),
            onTap: () {
              Navigator.pop(sheet);
              play(PlayMode.paint);
            },
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz_rounded),
            title: const Text('Sort'),
            subtitle: const Text('Unscramble the picture using the tray'),
            onTap: () {
              Navigator.pop(sheet);
              play(PlayMode.sort);
            },
          ),
          const SizedBox(height: PawSpace.sm),
        ],
      ),
    ),
  );
}

/// The next 3-star reward and how close it is; opens Unlocks (PAP-38).
class _UnlockStrip extends StatelessWidget {
  const _UnlockStrip({required this.unlocks, required this.onTap});

  final UnlockState unlocks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final next = unlocks.nextReward;
    final reward = UnlockTables.rewardById(next?.id);
    final line = reward == null
        ? 'Every reward is yours!'
        : '${next!.remaining} more 3-star ${picturesWord(next.remaining)}: ${rewardInfo(reward).name}';
    final value = reward == null ? 1.0 : unlocks.threeStars / unlocks.threshold(reward);
    return Semantics(
      button: true,
      label: 'Unlocks. $line',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(PawRadius.pill), boxShadow: lip(t, 3)),
        child: Material(
          color: t.surface,
          shape: StadiumBorder(side: BorderSide(color: t.outline, width: 2)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(PawSpace.sm, PawSpace.sm, PawSpace.md, PawSpace.sm),
              child: Row(
                children: [
                  const MochiArt('mochi/avatar.png', size: 40),
                  const SizedBox(width: PawSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          line,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.ink),
                        ),
                        const SizedBox(height: PawSpace.xs),
                        PawBar(value: value),
                      ],
                    ),
                  ),
                  const SizedBox(width: PawSpace.sm),
                  Icon(Icons.chevron_right_rounded, color: t.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
