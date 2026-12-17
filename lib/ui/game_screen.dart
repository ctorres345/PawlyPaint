import '../state/secrets.dart';
import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../data/courses.dart' show allCourses;
import '../logic/boosters.dart';
import '../logic/patches.dart';
import '../logic/scoring.dart';
import '../logic/unlocks.dart';
import '../models/puzzle.dart';
import '../state/achievements.dart';
import '../state/display_rate.dart';
import '../state/game_controller.dart';
import '../state/music.dart';
import '../state/progress_store.dart';
import '../state/settings.dart';
import 'board.dart';
import 'booster_bar.dart';
import 'coach.dart';
import 'combo_pop.dart';
import 'completion_sheet.dart';
import 'desk.dart';
import 'effect_clock.dart';
import 'gem_style.dart';
import 'mini_map.dart';
import 'music_sheet.dart';
import 'star_meter.dart';
import 'tray.dart';
import 'unlock_ui.dart';
import 'unlock_celebration.dart';
import 'theme/paw_widgets.dart' show LightPlayTheme;

class GameScreen extends StatelessWidget {
  const GameScreen({
    super.key,
    required this.puzzle,
    required this.store,
    this.daily = false,
    this.tutorial = false,
    this.courseId,
  });

  final Puzzle puzzle;
  final ProgressStore store;

  /// Opened from today's daily picture, so finishing it counts for the streak.
  final bool daily;

  /// The guided first picture: nothing is saved or scored.
  final bool tutorial;

  /// Open course this picture was launched from, for Home's Now painting card.
  final String? courseId;

  // The page sits under the light theme, so the dialogs and sheets it opens
  // from its own context are light too.
  @override
  Widget build(BuildContext context) => LightPlayTheme(builder: (_) => _GamePage(this));
}

class _GamePage extends StatefulWidget {
  const _GamePage(this.screen);

  final GameScreen screen;
  Puzzle get puzzle => screen.puzzle;
  ProgressStore get store => screen.store;
  bool get daily => screen.daily;
  bool get tutorial => screen.tutorial;
  String? get courseId => screen.courseId;

  @override
  State<_GamePage> createState() => _GameScreenState();
}

class _GameScreenState extends State<_GamePage>
    with TickerProviderStateMixin, WidgetsBindingObserver
    implements PlayTimers {
  AppSettings get _settings => SettingsScope.read(context);

  late final GameController game;
  late List<GemPaints> paints;
  final view = BoardView();
  late final EffectClock _effects;
  ValueListenable<double> get shimmer => _effects;

  @override
  EffectClock get effects => _effects;

  @override
  bool get clockTicking => _clockTick != null;

  @override
  bool get lapsePending => _lapse != null;
  final clock = ValueNotifier<int>(0);
  Timer? _clockTick;
  bool _covered = false;

  /// Fires when a miss cross, a pop or another canvas effect's window ends,
  /// so it clears even with no effects running ("remove animations", or a
  /// drag held past the effects' idle time).
  Timer? _lapse;
  DateTime? _lapseAt;
  final _lapsed = ValueNotifier(0);
  int _unsavedPlacements = 0;
  DateTime _lastHaptic = DateTime(0);
  bool highlight = true;
  TraySort sort = TraySort.number;
  bool _finished = false;
  bool _bombArmed = false;
  int _savedVersion = 0;

  /// The combo before the last drill, to spot milestones.
  int _comboBefore = 0;
  int? _pop;
  int _popKey = 0;

  /// The zoom-out after finishing; kept so leaving mid-way can stop it.
  AnimationController? _glide;
  bool _celebrate = false;
  DateTime? _sweepAt;
  late bool _showTips = !widget.store.seenTutorial && !widget.tutorial;

  static const _coachSteps = [
    CoachStep(Icons.touch_app_rounded,
        'Color 1 is picked in the tray below, and its spots glow on the canvas. Tap a glowing spot!'),
    CoachStep(Icons.swipe_rounded, 'Lovely! Now drag your finger across glowing spots to fill several at once.'),
    CoachStep(
        Icons.pinch_rounded, 'Pinch with two fingers to zoom. When a color is done, the next one is picked for you.',
        manual: true),
    CoachStep(Icons.favorite_rounded, 'You can pick any color in the tray anytime. Finish the heart!'),
  ];
  int _coach = 0;
  int _dragPlacements = 0;

  void _endTutorial() {
    widget.store.markTutorialSeen();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void initState() {
    super.initState();
    DisplayRate.hold();
    game = GameController(
      widget.puzzle,
      resume: widget.tutorial ? null : widget.store.savedFor(widget.puzzle),
      clock: EffectClock.wallNow,
    )..addListener(_armLapse);
    paints = GemPaints.forPuzzle(widget.puzzle, _settings.shape);
    _effects = EffectClock()..poke();
    clock.value = game.seconds;
    _startClockTick();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.tutorial) WidgetsBinding.instance.addPostFrameCallback((_) => _introduceBoosters());
  }

  /// The first time a booster is open in a game, Mochi says what it does and
  /// gives one free use. A save that already had it open is never told.
  Future<void> _introduceBoosters() async {
    final store = widget.store;
    final unlocks = store.currentUnlocks;
    for (final b in Booster.values) {
      final id = UnlockTables.boosterId(b);
      if (!mounted || store.isReadOnly || store.introduced.contains(id)) continue;
      if (!unlocks.isBoosterOpen(b)) continue;
      await showMochiDialog(
        context,
        title: 'New: ${b.label}!',
        message: '${b.help} Here is one to try, on me.',
        art: 'mochi/happy.png',
      );
      await store.markIntroduced(id);
    }
  }

  MusicController? _music;
  bool _enteredMusic = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    game.relaxed = SettingsScope.of(context).relaxed;
    final shape = SettingsScope.of(context).shape;
    if (paints.first.shape != shape) paints = GemPaints.forPuzzle(widget.puzzle, shape);
    if (_music == null) {
      final music = _music = MusicScope.read(context);
      Future.microtask(() {
        if (!mounted) return;
        _enteredMusic = true;
        music.enterGame(widget.puzzle.id);
      });
    }
    // Still with "remove animations", resting while another screen covers this one.
    _effects.follow(context);
    // The clock text rests too while covered.
    final covered = !TickerMode.valuesOf(context).enabled;
    if (covered != _covered) {
      _covered = covered;
      covered ? _stopClockTick() : _maybeStartClockTick();
      _armLapse();
    }
  }

  /// Waits for the next moment a canvas effect appears or ends, then
  /// redraws the canvas. Nothing waits in the background or while another
  /// screen covers this one.
  void _armLapse() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (!mounted || _covered || (state != null && state != AppLifecycleState.resumed)) {
      _cancelLapse();
      return;
    }
    final now = EffectClock.wallNow();
    final at = BoardPainter.nextLapse(game, now);
    // A drag notifies on every drill: keep a timer that fires no later.
    final pending = _lapseAt;
    if (_lapse != null && pending != null && at != null && !pending.isAfter(at)) return;
    _cancelLapse();
    if (at == null) return;
    _lapseAt = at;
    _lapse = Timer(at.difference(now), () {
      _lapse = _lapseAt = null;
      // A running effect clock redraws the canvas on its next tick anyway.
      if (!_effects.isRunning) _lapsed.value++;
      _armLapse();
    });
  }

  void _cancelLapse() {
    _lapse?.cancel();
    _lapse = _lapseAt = null;
  }

  /// Only the clock text listens to this, so the canvas never rebuilds for it.
  /// Starts the clock text's timer unless the round is over, the app is in
  /// the background or another screen covers this one.
  void _maybeStartClockTick() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (_finished || _covered || (state != null && state != AppLifecycleState.resumed)) return;
    _startClockTick();
  }

  void _stopClockTick() {
    _clockTick?.cancel();
    _clockTick = null;
  }

  void _startClockTick() {
    _clockTick?.cancel();
    _clockTick = Timer.periodic(const Duration(seconds: 1), (_) => clock.value = game.seconds);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _maybeStartClockTick();
      _armLapse();
      return;
    }
    // Inactive, hidden or paused: nothing ticks in the background.
    _stopClockTick();
    _armLapse();
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      game.pause();
      _save();
    }
  }

  @override
  void dispose() {
    // First, so a throwing dispose below cannot leave the cap on (PAP-59).
    DisplayRate.release();
    WidgetsBinding.instance.removeObserver(this);
    game.pause();
    // The tree is locked during dispose, so the store notifies its listeners afterwards.
    if (!_finished && game.placedCount > 0 && !widget.tutorial && game.saveVersion != _savedVersion) {
      final snapshot = game.snapshot();
      final store = widget.store, id = widget.puzzle.id, courseId = widget.courseId;
      Future.microtask(() => store.saveGame(id, snapshot, courseId: courseId));
    }
    final music = _music;
    if (_enteredMusic && music != null) Future.microtask(music.leaveGame);
    _music = null;
    _glide?.dispose();
    _clockTick?.cancel();
    _cancelLapse();
    _lapsed.dispose();
    clock.dispose();
    _effects.dispose();
    game.dispose();
    view.dispose();
    super.dispose();
  }

  void _save() {
    // Only write when the board changed since the last save.
    if (_finished || game.placedCount == 0 || widget.tutorial || game.saveVersion == _savedVersion) return;
    _savedVersion = game.saveVersion;
    _unsavedPlacements = 0;
    widget.store.saveGame(widget.puzzle.id, game.snapshot(), courseId: widget.courseId);
  }

  /// A tick per drill, thinned out during fast drags. It firms up as the
  /// streak grows.
  void _tick(int level) {
    final now = DateTime.now();
    if (now.difference(_lastHaptic).inMilliseconds < 40) return;
    _lastHaptic = now;
    switch (level) {
      case 0:
        _settings.selection();
      case 1:
        _settings.light();
      default:
        _settings.medium();
    }
  }

  /// A star just dropped on the meter: one firmer buzz, a beat after the
  /// wrong-tap buzz so the two don't merge.
  void _onStarLost() => Future<void>.delayed(const Duration(milliseconds: 150), () {
        if (mounted) _settings.heavy();
      });

  /// Pops a "Combo ×N!" badge when the streak passes 25, 50, 100...
  bool _checkMilestone() {
    final before = _comboBefore;
    _comboBefore = game.combo;
    if (widget.tutorial || game.relaxed) return false;
    final hit = Scoring.paintComboMilestone(before, game.combo);
    if (hit == null) return false;
    setState(() {
      _pop = hit;
      _popKey++;
    });
    return true;
  }

  void _onResult(PlaceResult result, {required bool dragging}) {
    if (widget.tutorial && result != PlaceResult.wrong && result != PlaceResult.ignored) {
      if (_coach == 0) setState(() => _coach = 1);
      if (_coach == 1 && dragging && ++_dragPlacements >= 3) setState(() => _coach = 2);
    }
    final milestone = result != PlaceResult.ignored && _checkMilestone();
    switch (result) {
      case PlaceResult.wrong:
        _settings.medium();
        _music?.play(Sfx.wrong);
      case PlaceResult.placed:
        if (milestone) {
          _settings.heavy();
          _music?.play(Sfx.combo);
        } else {
          final level = Scoring.paintStreakLevel(game.combo);
          _tick(level);
          _music?.play(Sfx.placeAt(level));
        }
        if (++_unsavedPlacements >= 25) _save();
      case PlaceResult.colorComplete:
        _settings.light();
        _music?.play(milestone ? Sfx.combo : Sfx.color);
        _effects.poke();
        _save();
      case PlaceResult.puzzleComplete:
        _settings.heavy();
        _music?.play(Sfx.complete);
        _finish();
      case PlaceResult.ignored:
        break;
    }
  }

  /// Glides back to the whole picture, lets it sparkle, then shows the results.
  Future<void> _finish() async {
    _finished = true;
    _stopClockTick();
    _bombArmed = false;
    view.reserve = EdgeInsets.zero;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (widget.tutorial) {
      setState(() {
        _celebrate = true;
        _coach = _coachSteps.length;
      });
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFC107), size: 40),
          title: const Text("You're ready!"),
          content: const Text('Every picture works just like this one. Have fun painting!'),
          actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text("Let's go"))],
        ),
      );
      _endTutorial();
      return;
    }
    final relaxed = game.relaxed || game.excusedMistakes;
    final stars = relaxed ? 0 : game.stars;
    if (widget.daily) recordDailyIfToday(widget.store, widget.puzzle);
    // Boosters for the first finish of each picture.
    final reward = widget.store.isDone(widget.puzzle.id, PlayMode.paint)
        ? const <Booster, int>{}
        : boosterReward(width: widget.puzzle.width, stars: game.stars, daily: widget.daily);
    if (reward.isNotEmpty) widget.store.addBoosters(reward);
    final best = widget.store.recordCompletion(
      widget.puzzle.id,
      score: relaxed ? 0 : game.score,
      stars: stars,
      seconds: game.seconds,
      courseId: widget.courseId,
    );
    final secrets = takeFinishSecrets(allCourses, widget.store, ProgressStore.clock());
    // Taken now so a gift is never shown on a later finish if this screen closes early.
    final gifts = widget.store.takeDaysPlayedBonus();
    setState(() => _celebrate = true);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final (toScale, toOffset) = view.fitTransform();
    final fromScale = view.scale, fromOffset = view.offset;
    final glide = _glide = AnimationController(vsync: this, duration: Duration(milliseconds: reduceMotion ? 1 : 900));
    final curve = CurvedAnimation(parent: glide, curve: Curves.easeInOutCubic);
    glide.addListener(() => view.setTransform(
          lerpDouble(fromScale, toScale, curve.value)!,
          Offset.lerp(fromOffset, toOffset, curve.value)!,
        ));
    await glide.forward();
    if (!mounted) return;
    // A wide shine sweeps once across the finished picture.
    if (!reduceMotion) {
      _effects.poke();
      setState(() => _sweepAt = EffectClock.wallNow());
    }
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    final isBest = await best;
    if (!mounted) return;
    final badges = takeNewAchievements(allCourses, widget.store);
    await showCompletionSheet(
      context,
      puzzle: widget.puzzle,
      score: game.score,
      stars: stars,
      seconds: game.seconds,
      mistakes: game.mistakes,
      isBest: isBest,
      relaxed: relaxed,
      badges: badges,
      unlocked: takeNewUnlocks(widget.store, allCourses),
      secrets: secrets,
      boosters: reward,
      replayOrder: game.order,
    );
    if (!mounted) return;
    await leaveFinishedPicture(context, widget.store, gifts: gifts);
  }

  bool _boosterActive(Booster b) => switch (b) {
        Booster.bomb => _bombArmed,
        Booster.brush => game.brushActive,
        Booster.wand => false,
      };

  void _note(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1800),
      ));
  }

  void _onBooster(Booster b) {
    if (_finished) return;
    if (b == Booster.bomb && _bombArmed) {
      setState(() => _bombArmed = false);
      return;
    }
    if (b == Booster.brush && game.brushActive) {
      _note('The wide brush is on until color ${widget.puzzle.symbolFor(game.selected)} is done.');
      return;
    }
    if (widget.store.boosters(b) == 0) {
      _note('No ${b.label.toLowerCase()}s left. Finish new pictures to earn more!');
      return;
    }
    _settings.selection();
    switch (b) {
      case Booster.bomb:
        setState(() => _bombArmed = true);
        _note('Tap the canvas where the bomb should go.');
      case Booster.wand:
        final open = [
          for (final i in widget.puzzle.cellsByColor[game.selected])
            if (game.placed[i] == 0) i
        ];
        if (open.isEmpty || !widget.store.useBooster(b)) return;
        _boosterFill(open, origin: _nearestToCenter(open));
      case Booster.brush:
        if (!widget.store.useBooster(b)) return;
        game.startBrush();
        _note('Wide brush on: drag to paint 3 spots wide.');
    }
  }

  void _dropBomb(int cell) {
    final p = widget.puzzle;
    final blast = cellsInBlast(p.width, p.height, cell % p.width, cell ~/ p.width, bombRadius(p.width));
    if (blast.every((i) => game.placed[i] == 1)) {
      _note('Everything there is already painted. Try another spot.');
      return;
    }
    if (!widget.store.useBooster(Booster.bomb)) return;
    setState(() => _bombArmed = false);
    _boosterFill(blast, origin: cell);
  }

  void _boosterFill(List<int> cells, {required int origin}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final result = game.fill(cells, origin: origin);
    _effects.poke();
    _settings.heavy();
    _music?.play(Sfx.boom);
    if (result == PlaceResult.placed) {
      _save();
    } else {
      _onResult(result, dragging: false);
    }
  }

  int _nearestToCenter(List<int> cells) {
    final w = widget.puzzle.width, center = view.centerCell;
    var best = cells.first;
    var bestDist = double.infinity;
    for (final i in cells) {
      final dx = i % w + 0.5 - center.dx, dy = i ~/ w + 0.5 - center.dy;
      final d = dx * dx + dy * dy;
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  /// Jumps to the biggest patch of the selected color still to paint. With
  /// only a few spots left (they pulse on the canvas), goes to the nearest.
  void _findNext() {
    final p = widget.puzzle;
    final open = [
      for (final i in p.cellsByColor[game.selected])
        if (game.placed[i] == 0) i
    ];
    if (open.isEmpty) return;
    _effects.poke();
    var target = _nearestToCenter(open);
    if (open.length > 5) {
      final patch = largestPatch(p.width, p.height, open);
      var cx = 0.0, cy = 0.0;
      for (final i in patch) {
        cx += i % p.width;
        cy += i ~/ p.width;
      }
      cx /= patch.length;
      cy /= patch.length;
      // The patch's own cell nearest its middle, so a ring-shaped patch still lands on paint.
      var bestDist = double.infinity;
      for (final i in patch) {
        final dx = i % p.width - cx, dy = i ~/ p.width - cy;
        if (dx * dx + dy * dy < bestDist) {
          bestDist = dx * dx + dy * dy;
          target = i;
        }
      }
    }
    view.focusCell(target % p.width, target ~/ p.width);
  }

  Future<void> _confirmRestart() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start over?'),
        content: const Text('This clears every drill on this picture.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep going')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Start over')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _finished = true; // stops dispose from saving the old board
    await widget.store.resetPuzzle(widget.puzzle.id);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
          builder: (_) => GameScreen(
                puzzle: widget.puzzle,
                store: widget.store,
                daily: widget.daily,
                tutorial: widget.tutorial,
                courseId: widget.courseId,
              )),
    );
  }

  void _dismissTips() {
    setState(() => _showTips = false);
    widget.store.markTutorialSeen();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Back still works from the app bar and the system back button, but the
    // iOS edge swipe is off so painting near the edge never leaves the picture.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _finished) return;
        _save();
        if (widget.tutorial) widget.store.markTutorialSeen();
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: SettingsScope.of(context).theme.desk,
        appBar: AppBar(
          backgroundColor: scheme.surface,
          title: Text(widget.store.isDone(widget.puzzle.id) || _finished ? widget.puzzle.title : 'Mystery picture'),
          actions: [
            ListenableBuilder(
              listenable: game,
              builder: (context, _) {
                final left = game.remaining[game.selected];
                return IconButton(
                  tooltip: 'Find the next ${widget.puzzle.symbolFor(game.selected)}',
                  icon: Badge(
                    isLabelVisible: !_finished && left > 0 && left <= 5,
                    backgroundColor: scheme.primary,
                    label: Text('$left'),
                    child: const Icon(Icons.center_focus_strong_rounded),
                  ),
                  onPressed: _finished ? null : _findNext,
                );
              },
            ),
            const MusicButton(),
            IconButton(
              tooltip: highlight ? 'Highlighting on' : 'Highlighting off',
              icon: Icon(highlight ? Icons.lightbulb : Icons.lightbulb_outline),
              onPressed: () => setState(() => highlight = !highlight),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'restart') _confirmRestart();
                if (v == 'fit') view.fit(view.viewport, widget.puzzle.width, widget.puzzle.height);
                if (v == 'tips') setState(() => _showTips = true);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'fit', child: Text('Show whole canvas')),
                PopupMenuItem(value: 'tips', child: Text('How to play')),
                PopupMenuItem(value: 'restart', child: Text('Start over')),
              ],
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            // The booster buttons sit beside the fitted canvas, never on it.
            view.reserve = widget.tutorial || _finished
                ? EdgeInsets.zero
                : (landscape ? const EdgeInsets.only(right: 48) : const EdgeInsets.only(bottom: 48));
            final canvas = ClipRect(
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: DeskLayer(),
                  ),
                  Positioned.fill(
                    child: Semantics(
                      label: 'Painting canvas',
                      hint: 'Tap or drag over the cells with the selected number. Pinch to zoom.',
                      child: Listener(
                          onPointerDown: (_) => _effects.poke(),
                          child: RepaintBoundary(
                              child: Board(
                            game: game,
                            view: view,
                            shimmer: shimmer,
                            paints: paints,
                            highlight: highlight,
                            celebrate: _celebrate,
                            sweepAt: _sweepAt,
                            lapse: _lapsed,
                            onResult: _onResult,
                            onBomb: _bombArmed ? _dropBomb : null,
                          ))),
                    ),
                  ),
                  if (!widget.tutorial && !_showTips)
                    Positioned(top: 10, right: 10, child: MiniMap.paint(game: game, view: view, paints: paints)),
                  if (_pop != null && !_finished)
                    Positioned(
                      top: 24,
                      left: 0,
                      right: 0,
                      child: Center(child: ComboPop(key: ValueKey(_popKey), combo: _pop!)),
                    ),
                  if (!widget.tutorial && !_finished)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: ListenableBuilder(
                        listenable: Listenable.merge([game, widget.store]),
                        builder: (context, _) => BoosterBar(
                          axis: landscape ? Axis.vertical : Axis.horizontal,
                          count: widget.store.boosters,
                          active: _boosterActive,
                          isOpen: widget.store.currentUnlocks.isBoosterOpen,
                          onTap: _onBooster,
                        ),
                      ),
                    ),
                  if (_showTips) Positioned(left: 12, right: 12, top: 12, child: _Tips(onDone: _dismissTips)),
                  if (widget.tutorial && _coach < _coachSteps.length)
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 12,
                      child: CoachCard(
                        steps: _coachSteps,
                        step: _coach,
                        onNext: () => setState(() => _coach++),
                        onSkip: _endTutorial,
                      ),
                    ),
                ],
              ),
            );
            final tray = Tray(
              game: game,
              paints: paints,
              sort: sort,
              axis: landscape ? Axis.vertical : Axis.horizontal,
              onSortChanged: (s) => setState(() => sort = s),
            );
            final stats = RepaintBoundary(
                child: ListenableBuilder(
              listenable: SettingsScope.of(context).relaxed ? game : Listenable.merge([game, clock]),
              builder: (context, _) => _StatsBar(
                relaxed: game.relaxed,
                progress: game.progress,
                seconds: clock.value,
                score: game.score,
                combo: game.combo,
                // Relaxed or an excused save finishes with no stars, so there is nothing to count.
                meter: widget.tutorial || game.relaxed || game.excusedMistakes
                    ? null
                    : StarMeterBar(
                        meter: game.meter,
                        fresh: game.placedCount == 0 && game.mistakes == 0,
                        onStarLost: _onStarLost,
                      ),
              ),
            ));
            if (landscape) {
              return Column(
                children: [
                  stats,
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: SafeArea(right: false, top: false, child: canvas)),
                        SafeArea(left: false, top: false, child: tray),
                      ],
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                stats,
                Expanded(child: canvas),
                SafeArea(top: false, child: tray),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget tip(IconData icon, String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: text.bodyMedium)),
            ],
          ),
        );
    return Card(
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('How to play', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            tip(Icons.palette_outlined, 'Pick a color in the tray. Its cells light up on the canvas.'),
            tip(Icons.touch_app_outlined, 'Tap a glowing cell, or drag across them to fill a row.'),
            tip(Icons.pinch_outlined, 'Pinch or use two fingers to zoom and move around.'),
            tip(Icons.center_focus_strong_rounded, 'Lost a cell? The target button jumps to the biggest patch left.'),
            tip(Icons.auto_fix_high_rounded, 'Stuck? The bomb, magic wand and wide brush fill spots for you.'),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onDone, child: const Text('Got it')),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  const _StatsBar({
    required this.relaxed,
    required this.progress,
    required this.seconds,
    required this.score,
    required this.combo,
    this.meter,
  });

  final bool relaxed;

  final double progress;
  final int seconds;
  final int score;
  final int combo;

  /// The star meter row under the progress bar, when stars count.
  final Widget? meter;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final time = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final meter = this.meter;
    return Container(
      color: scheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        _progressRow(scheme, text, time),
        if (meter != null) ...[const SizedBox(height: 6), meter],
      ]),
    );
  }

  Widget _progressRow(ColorScheme scheme, TextTheme text, String time) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: progress, minHeight: 8),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: 0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Text('${(progress * 100).floor()}%', style: text.labelLarge),
                if (relaxed) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.spa_rounded, size: 18, color: scheme.primary, semanticLabel: 'Relaxed mode'),
                ],
                if (!relaxed) ...[
                  const SizedBox(width: 16),
                  const Icon(Icons.timer_outlined, size: 18, semanticLabel: 'Time'),
                  const SizedBox(width: 4),
                  Text(time, style: text.labelLarge),
                  const SizedBox(width: 16),
                  const Icon(Icons.diamond_outlined, size: 18, semanticLabel: 'Score'),
                  const SizedBox(width: 4),
                  Text('$score', style: text.labelLarge),
                  if (combo >= 10) ...[
                    const SizedBox(width: 8),
                    // Grows and warms up as the streak gets longer.
                    AnimatedScale(
                      scale: 1 + 0.12 * Scoring.paintStreakLevel(combo),
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: Row(
                        children: [
                          if (Scoring.paintStreakLevel(combo) > 0)
                            const Icon(Icons.local_fire_department_rounded, size: 18, color: Color(0xFFFF7043)),
                          Text('×$combo',
                              style: text.labelLarge?.copyWith(
                                  color: Scoring.paintStreakLevel(combo) > 1 ? const Color(0xFFF4511E) : scheme.primary,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
