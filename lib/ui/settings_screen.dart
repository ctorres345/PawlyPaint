import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:url_launcher/url_launcher.dart';

import '../data/build_flavor.dart';
import '../data/courses.dart' show allCourses;
import '../data/rewards.dart';

import '../data/tutorial.dart';
import '../logic/unlocks.dart';
import '../state/achievements.dart';
import '../state/cosmetics.dart';
import '../state/progress_store.dart';
import '../state/settings.dart';
import 'badges.dart' show newBadgeLabel;
import 'badges_screen.dart' show editPlayerName;
import 'desk.dart';
import 'game_screen.dart';
import 'gem_style.dart';
import 'locked_item_row.dart';
import 'mochi_outfit.dart';
import 'music_sheet.dart';
import 'sort_screen.dart';
import 'theme/paw_widgets.dart';
import 'theme/tokens.dart';

/// The developer's Ko-fi page, behind "Buy Mochi a treat" (PAP-34).
final supportUri = Uri.parse('https://ko-fi.com/pandaveloper');

/// Opens [uri] in the phone's browser, outside the app. False when nothing opened it.
Future<bool> openInBrowser(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Exception {
    return false;
  }
}

/// Theme, palette, canvas, drills and Mochi's look, play options, her name and the tutorials
/// (PAP-19 "Settings" board), and the optional Ko-fi link.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.showSupport = !isStoreBuild, this.openLink = openInBrowser});

  /// Shows "Buy Mochi a treat". Off in the Google Play build: Play's Payments
  /// policy doesn't let an app link to a payment method outside Play billing
  /// (PAP-34), so only the sideload and iPhone builds carry the link.
  final bool showSupport;

  /// Opens a link outside the app; tests pass a fake.
  final Future<bool> Function(Uri) openLink;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final t = context.paw;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(PawSpace.lg, PawSpace.xs, PawSpace.lg, PawSpace.xxl),
          children: [
            const _Section(icon: Icons.palette_rounded, text: 'Look'),
            _Card(
              padding: const EdgeInsets.fromLTRB(PawSpace.lg, PawSpace.md, PawSpace.lg, PawSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Label('Theme'),
                  const SizedBox(height: PawSpace.sm),
                  PawSegmented<ThemeMode>(
                    items: const [
                      (ThemeMode.system, 'System', Icons.brightness_auto_rounded),
                      (ThemeMode.light, 'Light', Icons.light_mode_rounded),
                      (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
                    ],
                    selected: settings.themeMode,
                    onSelect: settings.setThemeMode,
                  ),
                  const SizedBox(height: PawSpace.lg),
                  const _Label('Palette'),
                  const SizedBox(height: PawSpace.sm),
                  const _PalettePicker(),
                  const SizedBox(height: PawSpace.lg),
                  const _Label('Canvas'),
                  const SizedBox(height: PawSpace.sm),
                  const _CanvasPicker(),
                  const SizedBox(height: PawSpace.lg),
                  const _Label('Drill shape'),
                  const SizedBox(height: PawSpace.sm),
                  _DrillOptions<GemShape>(
                    values: GemShape.values,
                    pickOf: (l) => l.shape,
                    lookWith: (l, s) => DrillLook(s, l.finish),
                    pick: settings.setShape,
                  ),
                  const SizedBox(height: PawSpace.lg),
                  const _Label('Drill finish'),
                  const SizedBox(height: PawSpace.sm),
                  _DrillOptions<GemFinish>(
                    values: GemFinish.values,
                    pickOf: (l) => l.finish,
                    lookWith: (l, f) => DrillLook(l.shape, f),
                    pick: settings.setFinish,
                  ),
                  const SizedBox(height: PawSpace.lg),
                  const _Label('Mochi'),
                  const SizedBox(height: PawSpace.sm),
                  const _OutfitPicker(),
                ],
              ),
            ),
            const _Section(icon: Icons.sports_esports_rounded, text: 'Play'),
            _Card(
              child: Column(
                children: [
                  _Row(
                    icon: Icons.spa_rounded,
                    title: 'Relaxed mode',
                    caption: 'No timer, no score, and wrong taps are not counted. Just painting.',
                    first: true,
                    value: settings.relaxed,
                    onChanged: settings.setRelaxed,
                  ),
                  _Row(
                    icon: Icons.vibration_rounded,
                    title: 'Vibration',
                    caption: 'Gentle taps as you place beads',
                    value: settings.haptics,
                    onChanged: settings.setHaptics,
                  ),
                  _Row(
                    icon: Icons.music_note_rounded,
                    title: 'Music & sounds',
                    caption: 'Themes, volume and sound effects',
                    onTap: () => showMusicSheet(context),
                  ),
                  _Row(
                    icon: Icons.school_rounded,
                    title: 'How to play',
                    caption: 'Play the Paint or Sort tutorial again',
                    onTap: () => _showHowToPlay(context),
                  ),
                ],
              ),
            ),
            const _Section(icon: Icons.person_rounded, text: 'You'),
            _Card(
              child: _Row(
                icon: Icons.badge_rounded,
                title: 'Your name',
                caption: '${settings.playerName}. It shows on your nameplate.',
                first: true,
                trailing: Icon(Icons.edit_rounded, color: t.muted),
                onTap: () => editPlayerName(context, settings),
              ),
            ),
            if (showSupport) ...[
              const _Section(icon: Icons.favorite_rounded, text: 'Support'),
              _Card(
                child: _Row(
                  icon: Icons.cookie_rounded,
                  title: 'Buy Mochi a treat',
                  caption: 'Tip PawlyPaint on Ko-fi. Nothing to unlock.',
                  first: true,
                  hint: 'Opens Ko-fi in your browser',
                  trailing: Icon(Icons.open_in_new_rounded, color: t.muted),
                  onTap: () => _openSupport(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openSupport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await openLink(supportUri)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: const Text("Couldn't open your browser. The page is ko-fi.com/pandaveloper"),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: 'Copy',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: supportUri.toString()));
              messenger.showSnackBar(const SnackBar(content: Text('Link copied'), duration: Duration(seconds: 2)));
            },
          ),
        ));
    }
  }
}

/// Lets her play the Paint or Sort tutorial again.
void _showHowToPlay(BuildContext context) {
  final store = ProgressScope.read(context);
  void open(Widget Function() screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen()));
  }

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.brush_rounded),
            title: const Text('Paint tutorial'),
            subtitle: const Text('Fill numbered spots with matching drills'),
            onTap: () {
              Navigator.pop(sheet);
              open(() => GameScreen(puzzle: tutorialPuzzle(), store: store, tutorial: true));
            },
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz_rounded),
            title: const Text('Sort tutorial'),
            subtitle: const Text('Unscramble a picture using the tray'),
            onTap: () {
              Navigator.pop(sheet);
              open(() => SortScreen(puzzle: tutorialPuzzle(), store: store, tutorial: true));
            },
          ),
          const SizedBox(height: PawSpace.sm),
        ],
      ),
    ),
  );
}

/// A sticker section title with a Material icon.
class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: PawSpace.lg, bottom: PawSpace.lg),
        child: StickerTitle(icon: icon, text: text),
      );
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.paw.muted));
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(PawRadius.tile),
        border: Border.all(color: t.outline),
        boxShadow: t.shadow,
      ),
      child: child,
    );
  }
}

/// One settings row: a soft icon tile, a title with a caption, and a switch or chevron.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.caption,
    this.first = false,
    this.value,
    this.onChanged,
    this.onTap,
    this.trailing,
    this.hint,
  });

  final IconData icon;
  final String title;
  final String caption;
  final bool first;
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// What a tap does, read by screen readers after the label.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final toggle = value != null;
    final VoidCallback? tap = toggle ? () => onChanged?.call(!value!) : onTap;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: PawSpace.lg, vertical: PawSpace.sm),
      decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: t.outline))),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(PawRadius.chip)),
            child: Icon(icon, size: 20, color: t.accent),
          ),
          const SizedBox(width: PawSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.ink)),
                Text(caption, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: PawSpace.sm),
          if (toggle)
            ExcludeSemantics(child: Switch(value: value!, onChanged: onChanged))
          else
            trailing ?? Icon(Icons.chevron_right_rounded, color: t.muted),
        ],
      ),
    );
    return Semantics(
      button: !toggle,
      toggled: toggle ? value : null,
      label: '$title. $caption',
      hint: hint,
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(onTap: tap, child: row),
      ),
    );
  }
}

/// The canvases, three to a row, and under them a [LockedItemRow] for each
/// reward canvas she has not earned yet (PAP-16).
class _CanvasPicker extends StatelessWidget {
  const _CanvasPicker();

  static const _perRow = 3;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final store = ProgressScope.of(context);
    final unlocks = store.currentUnlocks;
    const all = CanvasTheme.values;
    final locked = [
      for (final c in all)
        if (c.reward case final reward? when !c.isOpen(unlocks)) (c, reward),
    ];
    final outline = context.paw.outline;
    // The outline keeps the dark swatches (Night sky, Starry night) apart from a dark card.
    Widget preview(CanvasTheme c, {double size = 44}) => DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(PawRadius.chip),
            border: Border.all(color: outline),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(PawRadius.chip),
            child: SizedBox.square(dimension: size, child: CustomPaint(painter: DeskPainter(c, tokens: context.paw))),
          ),
        );
    Widget option(CanvasTheme c) {
      final open = c.isOpen(unlocks);
      return _Option(
        label: c.label,
        selected: open && settings.theme == c,
        locked: !open,
        semanticsLabel: open ? null : _lockedLabel(c.label),
        onTap: open
            ? () {
                settings.setTheme(c);
                if (c.isReward) _announceCosmeticUse(context, store);
              }
            : settings.selection,
        child: preview(c),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < all.length; i += _perRow)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = i; j < i + _perRow; j++)
                Expanded(child: j < all.length ? option(all[j]) : const SizedBox.shrink()),
            ],
          ),
        if (locked.isNotEmpty) const SizedBox(height: PawSpace.sm),
        for (final (c, reward) in locked)
          LockedItemRow.forReward(
            reward,
            unlocks,
            name: rewardInfo(reward).name,
            // Full color here: the row shows what she is working toward.
            leading: preview(c, size: 36),
          ),
      ],
    );
  }
}

/// The app palettes in one row, and under it a [LockedItemRow] for each one she
/// has not earned yet (PAP-44). An open palette recolors the app at once.
class _PalettePicker extends StatelessWidget {
  const _PalettePicker();

  /// From this system text scale the palettes go two to a row, so their shrink-to-fit names keep her text size.
  static const _largeTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final store = ProgressScope.of(context);
    final unlocks = store.currentUnlocks;
    final chosen = AppPalette.usable(settings.palette, unlocks);
    Widget option(AppPalette p) => Expanded(
          child: _Option(
            label: p.label,
            selected: p == chosen,
            locked: !p.isOpen(unlocks),
            semanticsLabel: p.isOpen(unlocks) ? null : _lockedLabel(p.label),
            shrinkToFit: true,
            onTap: p.isOpen(unlocks)
                ? () {
                    settings.setPalette(p);
                    if (p.reward != null) _announceCosmeticUse(context, store);
                  }
                : settings.selection,
            child: _PaletteSwatch(p),
          ),
        );
    final perRow = MediaQuery.textScalerOf(context).scale(13) / 13 > _largeTextScale ? 2 : AppPalette.values.length;
    final locked = [
      for (final p in AppPalette.values)
        if (!p.isOpen(unlocks)) p
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < AppPalette.values.length; i += perRow) ...[
          if (i > 0) const SizedBox(height: PawSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final p in AppPalette.values.skip(i).take(perRow)) option(p)],
          ),
        ],
        if (locked.isNotEmpty) const SizedBox(height: PawSpace.sm),
        for (final p in locked)
          LockedItemRow.forReward(p.reward!, unlocks,
              name: rewardInfo(p.reward!).name, leading: _PaletteSwatch(p, size: 36)),
      ],
    );
  }
}

class _OutfitPicker extends StatelessWidget {
  const _OutfitPicker();

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final store = ProgressScope.of(context);
    final unlocks = store.currentUnlocks;
    final reward = UnlockTables.rewardById(mochiOutfitRewardId)!;
    if (!mochiOutfitOpen(unlocks)) {
      return LockedItemRow.forReward(
        reward,
        unlocks,
        name: rewardInfo(reward).name,
        leading: const MochiArt('mochi/avatar.png', size: 36, outfit: true),
      );
    }
    Widget option(String label, bool beret) => Expanded(
          child: _Option(
            label: label,
            selected: settings.mochiOutfit == beret,
            onTap: () {
              settings.setMochiOutfit(beret);
              if (beret) _announceCosmeticUse(context, store);
            },
            child: MochiArt('mochi/avatar.png', size: 44, outfit: beret),
          ),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [option('Classic', false), option(mochiOutfitName, true), const Spacer()],
    );
  }
}

/// A palette's round swatch, as on the PAP-19 "Settings" board: half its page color, half its accent, in the
/// current brightness. Ringed in the outline token, which keeps the pale and dark halves apart from the card in
/// both brightnesses.
class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch(this.palette, {this.size = 44});

  final AppPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = PawTokens.forPalette(palette, Theme.of(context).brightness);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(shape: BoxShape.circle),
      foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: context.paw.outline)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ColoredBox(color: colors.bg)),
          Expanded(child: ColoredBox(color: colors.accent)),
        ],
      ),
    );
  }
}

/// What a screen reader says for a locked option. It leaves out what opens it, because the [LockedItemRow]
/// under the grid reads that out.
String _lockedLabel(String label) => '$label, locked';

/// Records the use of an earned cosmetic and, the first time, says Dressed up is earned right away
/// rather than at the next finished picture. Other unseen badges stay for the completion sheet.
Future<void> _announceCosmeticUse(BuildContext context, ProgressStore store) async {
  // A read-only save keeps nothing, so the "first time" would come back every launch.
  if (store.isReadOnly || store.secrets.contains(cosmeticUsedSecret) || store.hasSeenBadge(dressedUpBadge.id)) return;
  final messenger = ScaffoldMessenger.of(context);
  await markCosmeticUsed(store);
  if (!earnedAchievements(allCourses, store).contains(dressedUpBadge.id)) return;
  await store.markBadgesSeen([dressedUpBadge.id]);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('${newBadgeLabel(dressedUpBadge)}!'), behavior: SnackBarBehavior.floating));
}

/// One word on one line that shrinks rather than break, so on a small phone's four palette columns "Strawberry"
/// stays whole (PAP-44). It keeps a full line's height, so its picture stays level with its neighbours'.
class _ShrinkToFitLabel extends StatelessWidget {
  const _ShrinkToFitLabel(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Stack(
        alignment: Alignment.center,
        children: [
          Text(' ', style: style),
          FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: style)),
        ],
      );
}

/// A picture option (canvas or drill look); the selected one is soft with an
/// accent ring. A locked one is dimmed, with a lock over its picture.
class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    this.locked = false,
    this.semanticsLabel,
    this.shrinkToFit = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final bool locked;

  /// Read by screen readers instead of [label].
  final String? semanticsLabel;

  /// Shrinks [label] to fit rather than break it, for short names in narrow columns (palettes, drill looks).
  final bool shrinkToFit;

  /// Two lines, so "Wooden desk" fits a small phone's three columns.
  Widget _label(TextStyle style) => shrinkToFit
      ? _ShrinkToFitLabel(label, style: style)
      : Text(label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: style);

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PawSpace.xs),
        child: Material(
          color: selected ? t.soft : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: selected ? t.accent : Colors.transparent, width: 2),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 96),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: PawSpace.md, horizontal: PawSpace.xs),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (locked)
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(opacity: 0.4, child: child),
                          Icon(Icons.lock_rounded, size: 20, color: t.ink),
                        ],
                      )
                    else
                      child,
                    const SizedBox(height: PawSpace.sm),
                    _label(TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? t.onSoft : (locked ? t.muted : t.ink),
                    )),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One drill in the given look.
class _DrillPreview extends CustomPainter {
  _DrillPreview(this.look) : _paint = GemPaints(previewGem, look: look);

  final DrillLook look;
  final GemPaints _paint;

  @override
  void paint(Canvas canvas, Size size) {
    const s = 30.0;
    drawGem(canvas, Rect.fromLTWH((size.width - s) / 2, (size.height - s) / 2, s, s), _paint);
  }

  @override
  bool shouldRepaint(_DrillPreview old) => old.look != look;
}

Widget _drillPicture(DrillLook look, {double size = 44}) =>
    SizedBox.square(dimension: size, child: CustomPaint(painter: _DrillPreview(look)));

/// The drill shapes or finishes, three to a row, and under them a [LockedItemRow] for each one she has not
/// earned yet (PAP-46). Each option shows a drill in her other pick, so she sees the look she would get.
class _DrillOptions<T extends DrillLookPart> extends StatelessWidget {
  const _DrillOptions({required this.values, required this.pickOf, required this.lookWith, required this.pick});

  static const _perRow = 3;

  final List<T> values;

  /// The half of [DrillLook] this picker sets.
  final T Function(DrillLook) pickOf;

  /// Her look with [T] swapped in.
  final DrillLook Function(DrillLook, T) lookWith;
  final Future<void> Function(T) pick;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final store = ProgressScope.of(context);
    final unlocks = store.currentUnlocks;
    final look = settings.look.usable(unlocks);
    Widget option(T v) {
      final open = v.isOpen(unlocks);
      return _Option(
        label: v.label,
        selected: v == pickOf(look),
        locked: !open,
        semanticsLabel: open ? null : _lockedLabel(v.label),
        shrinkToFit: true,
        onTap: open
            ? () {
                pick(v);
                if (v.reward != null) _announceCosmeticUse(context, store);
              }
            : settings.selection,
        child: _drillPicture(lookWith(look, v)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < values.length; i += _perRow) ...[
          if (i > 0) const SizedBox(height: PawSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = i; j < i + _perRow; j++)
                Expanded(child: j < values.length ? option(values[j]) : const SizedBox.shrink()),
            ],
          ),
        ],
        for (final v in values)
          if (v.reward case final r? when !v.isOpen(unlocks))
            LockedItemRow.forReward(r, unlocks,
                name: rewardInfo(r).name, leading: _drillPicture(lookWith(look, v), size: 36)),
      ],
    );
  }
}
