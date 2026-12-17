import 'package:flutter/material.dart';

import '../../logic/app_palettes.dart';
import '../../models/puzzle.dart' show CourseTint, Difficulty;
import '../../state/achievements.dart' show BadgeTier;

export '../../logic/app_palettes.dart' show AppPalette;
export '../../models/puzzle.dart' show CourseTint;

/// The redesign tokens (PAP-19 "Tokens" board, approved 2026-11-16).
///
/// Every menu color comes from here, so screens never hard-code one. Light is
/// Latte and dark is Espresso; the other palettes (PAP-44) only swap the
/// twelve palette tokens and keep everything else.
@immutable
class PawTokens extends ThemeExtension<PawTokens> {
  const PawTokens({
    required this.bg,
    required this.surface,
    required this.raised,
    required this.tint,
    required this.outline,
    required this.accent,
    required this.onAccent,
    required this.soft,
    required this.onSoft,
    required this.muted,
    required this.desk,
    required this.deskLine,
    required this.ink,
    required this.star,
    required this.danger,
    required this.success,
    required this.streak,
    required this.scrim,
    required this.board,
    required this.cellE,
    required this.cellEInk,
    required this.cellN,
    required this.cellNInk,
    required this.shadow,
    required this.courseTints,
    required this.tiers,
    this.palette = AppPalette.latte,
  });

  // Palette tokens: a palette swaps these.
  final Color bg;
  final Color surface;

  /// A selected element on a tint track. Latte uses the surface (the shadow lifts it); dark has no shadow, so
  /// Espresso makes it lighter than the track (PAP-106).
  final Color raised;
  final Color tint;
  final Color outline;
  final Color accent;
  final Color onAccent;
  final Color soft;
  final Color onSoft;
  final Color muted;
  final Color desk;
  final Color deskLine;

  // Fixed tokens: a palette keeps these (light and dark still differ).
  final Color ink;
  final Color star;
  final Color danger;
  final Color success;
  final Color streak;
  final Color scrim;

  /// The play board (PAP-22). Dark mode paints the canvas sheet in [board], spots of other colors in [cellE]
  /// with [cellEInk] numbers and spots of the selected color in [cellN] with [cellNInk], so there is no
  /// near-white sheet. Light mode keeps the realistic per-color canvas and uses only [board].
  final Color board;
  final Color cellE;
  final Color cellEInk;
  final Color cellN;
  final Color cellNInk;

  /// The board colors as a value, for painter cache keys: palettes that share them share cached layers.
  Object get boardLook => (board, cellE, cellEInk, cellN, cellNInk);

  /// The one card shadow. Dark themes use the outline only.
  final List<BoxShadow> shadow;

  /// Course backgrounds, in [CourseTint] order.
  final List<Color> courseTints;

  /// Frame, fill and text color per badge tier (rainbow is a placeholder).
  final Map<BadgeTier, TierColors> tiers;

  /// The palette these tokens belong to (PAP-44).
  final AppPalette palette;

  Color courseTint(CourseTint t) => courseTints[t.index];

  static const latte = PawTokens(
    bg: Color(0xFFFBF5EE),
    surface: Color(0xFFFFFDF9),
    raised: Color(0xFFFFFDF9),
    tint: Color(0xFFF3E7DA),
    outline: Color(0xFFE7D7C7),
    accent: Color(0xFFB8496E),
    onAccent: Color(0xFFFFFFFF),
    soft: Color(0xFFF7DCE5),
    onSoft: Color(0xFF7A2B47),
    muted: Color(0xFF7A6258),
    desk: Color(0xFFEFE4D6),
    deskLine: Color(0xFFE4D5C3),
    ink: Color(0xFF3B2A24),
    star: Color(0xFFE0A21B),
    danger: Color(0xFFB3372F),
    success: Color(0xFF3F7F52),
    streak: Color(0xFFD9622B),
    scrim: Color(0x731E1715),
    board: Color(0xFFFBF8F4),
    cellE: Color(0xFFF3ECEA),
    cellEInk: Color(0xFFA8968F),
    cellN: Color(0xFFF6CDD6),
    cellNInk: Color(0xFF9B4A5E),
    shadow: [
      BoxShadow(color: Color(0x0F3B2A24), offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Color(0x123B2A24), offset: Offset(0, 4), blurRadius: 12),
    ],
    courseTints: [
      Color(0xFFF9DCE6),
      Color(0xFFFCE5C8),
      Color(0xFFE1F0DC),
      Color(0xFFF0DFF3),
      Color(0xFFF3E6D8),
      Color(0xFFDCEDF6)
    ],
    tiers: {
      BadgeTier.bronze: TierColors(Color(0xFFB5733A), Color(0xFFF6E3D1), Color(0xFF8A5226)),
      BadgeTier.silver: TierColors(Color(0xFF7C8691), Color(0xFFE7EAEE), Color(0xFF5A636D)),
      BadgeTier.gold: TierColors(Color(0xFFC48F12), Color(0xFFFBEFC8), Color(0xFF7D5A00)),
      BadgeTier.platinum: TierColors(Color(0xFF5B8FA3), Color(0xFFDCEEF3), Color(0xFF2F6A80)),
      BadgeTier.rainbow: TierColors(Color(0xFFE7D7C7), Color(0xFFFFFDF9), Color(0xFF7A6258)),
    },
  );

  static const espresso = PawTokens(
    bg: Color(0xFF1E1715),
    surface: Color(0xFF2A211E),
    raised: Color(0xFF4A3B35),
    tint: Color(0xFF372B26),
    outline: Color(0xFF5E4C44),
    accent: Color(0xFFF08DAE),
    onAccent: Color(0xFF3A1020),
    soft: Color(0xFF4A2A35),
    onSoft: Color(0xFFFFD9E4),
    muted: Color(0xFFC4AEA2),
    desk: Color(0xFF241B18),
    deskLine: Color(0xFF2F2521),
    ink: Color(0xFFF5E9DF),
    star: Color(0xFFF2C14E),
    danger: Color(0xFFFF8A80),
    success: Color(0xFF8FD3A0),
    streak: Color(0xFFFF9A62),
    scrim: Color(0x99000000),
    board: Color(0xFF2E2522),
    cellE: Color(0xFF3A2F2B),
    cellEInk: Color(0xFFB9A79F),
    cellN: Color(0xFF5A3440),
    cellNInk: Color(0xFFF6CDD6),
    shadow: [],
    courseTints: [
      Color(0xFF3A2730),
      Color(0xFF3A2C1E),
      Color(0xFF24302A),
      Color(0xFF33263A),
      Color(0xFF33291F),
      Color(0xFF1F2D36)
    ],
    tiers: {
      BadgeTier.bronze: TierColors(Color(0xFFE0A574), Color(0xFF3A2A1E), Color(0xFFE0A574)),
      BadgeTier.silver: TierColors(Color(0xFFC3CBD4), Color(0xFF2D3136), Color(0xFFC3CBD4)),
      BadgeTier.gold: TierColors(Color(0xFFF2C14E), Color(0xFF3A311A), Color(0xFFF2C14E)),
      BadgeTier.platinum: TierColors(Color(0xFF9DD3E6), Color(0xFF1E3138), Color(0xFF9DD3E6)),
      BadgeTier.rainbow: TierColors(Color(0xFF4A3B35), Color(0xFF2A211E), Color(0xFFC4AEA2)),
    },
  );

  /// The PAP-19 Tokens board's palettes (PAP-44), [matcha] to [strawberryDark]. Each swaps only the palette
  /// tokens. Light palettes keep raised as the surface, like Latte. Dark ones follow Espresso's PAP-106 fix:
  /// raised is the board's outline, and the outline is lifted toward muted until it reads against the card
  /// (1.9:1) and the page (2.1:1).
  static final matcha = latte._swap(
    AppPalette.matcha,
    bg: const Color(0xFFF6F5EC),
    surface: const Color(0xFFFDFDF8),
    raised: const Color(0xFFFDFDF8),
    tint: const Color(0xFFE9ECDC),
    outline: const Color(0xFFD6DCC6),
    accent: const Color(0xFF4A7A43),
    onAccent: const Color(0xFFFFFFFF),
    soft: const Color(0xFFDCEBD3),
    onSoft: const Color(0xFF2E4A29),
    muted: const Color(0xFF655F50),
    desk: const Color(0xFFECEADD),
    deskLine: const Color(0xFFDFDDCB),
  );

  static final matchaDark = espresso._swap(
    AppPalette.matcha,
    bg: const Color(0xFF181A15),
    surface: const Color(0xFF22251E),
    raised: const Color(0xFF3E4537),
    tint: const Color(0xFF2C3027),
    outline: const Color(0xFF4B5243),
    accent: const Color(0xFF9CCB8F),
    onAccent: const Color(0xFF13240F),
    soft: const Color(0xFF2C3A28),
    onSoft: const Color(0xFFD7F0CE),
    muted: const Color(0xFFB5B8A6),
    desk: const Color(0xFF1B1D18),
    deskLine: const Color(0xFF262922),
  );

  static final midnight = latte._swap(
    AppPalette.midnight,
    bg: const Color(0xFFF4F2F7),
    surface: const Color(0xFFFCFBFE),
    raised: const Color(0xFFFCFBFE),
    tint: const Color(0xFFE8E5F0),
    outline: const Color(0xFFD6D2E4),
    accent: const Color(0xFF5650A8),
    onAccent: const Color(0xFFFFFFFF),
    soft: const Color(0xFFE3E1F7),
    onSoft: const Color(0xFF35307A),
    muted: const Color(0xFF625B74),
    desk: const Color(0xFFECE9F2),
    deskLine: const Color(0xFFDEDAE8),
  );

  static final midnightDark = espresso._swap(
    AppPalette.midnight,
    bg: const Color(0xFF16151F),
    surface: const Color(0xFF201E2B),
    raised: const Color(0xFF3D3A52),
    tint: const Color(0xFF2A2838),
    outline: const Color(0xFF4E4A63),
    accent: const Color(0xFFAFA9F5),
    onAccent: const Color(0xFF17153A),
    soft: const Color(0xFF302D50),
    onSoft: const Color(0xFFE3E1FF),
    muted: const Color(0xFFB3AECB),
    desk: const Color(0xFF191823),
    deskLine: const Color(0xFF24222F),
  );

  static final strawberry = latte._swap(
    AppPalette.strawberry,
    bg: const Color(0xFFFFF4F7),
    surface: const Color(0xFFFFFCFD),
    raised: const Color(0xFFFFFCFD),
    tint: const Color(0xFFFBE3EA),
    outline: const Color(0xFFF2D3DC),
    accent: const Color(0xFFC2406E),
    onAccent: const Color(0xFFFFFFFF),
    soft: const Color(0xFFFFD6E3),
    onSoft: const Color(0xFF7E2246),
    muted: const Color(0xFF7A5A63),
    desk: const Color(0xFFF9E8EE),
    deskLine: const Color(0xFFF0D8E0),
  );

  static final strawberryDark = espresso._swap(
    AppPalette.strawberry,
    bg: const Color(0xFF221519),
    surface: const Color(0xFF2D1C21),
    raised: const Color(0xFF55303C),
    tint: const Color(0xFF3A2229),
    outline: const Color(0xFF68444F),
    accent: const Color(0xFFFF94B8),
    onAccent: const Color(0xFF3D0A1E),
    soft: const Color(0xFF55233A),
    onSoft: const Color(0xFFFFD9E6),
    muted: const Color(0xFFCDAAB4),
    desk: const Color(0xFF25171B),
    deskLine: const Color(0xFF311F25),
  );

  /// The tokens of [palette] in [brightness].
  static PawTokens forPalette(AppPalette palette, Brightness brightness) {
    final light = brightness == Brightness.light;
    return switch (palette) {
      AppPalette.latte => light ? latte : espresso,
      AppPalette.matcha => light ? matcha : matchaDark,
      AppPalette.midnight => light ? midnight : midnightDark,
      AppPalette.strawberry => light ? strawberry : strawberryDark,
    };
  }

  PawTokens _swap(
    AppPalette palette, {
    required Color bg,
    required Color surface,
    required Color raised,
    required Color tint,
    required Color outline,
    required Color accent,
    required Color onAccent,
    required Color soft,
    required Color onSoft,
    required Color muted,
    required Color desk,
    required Color deskLine,
  }) =>
      PawTokens(
        bg: bg,
        surface: surface,
        raised: raised,
        tint: tint,
        outline: outline,
        accent: accent,
        onAccent: onAccent,
        soft: soft,
        onSoft: onSoft,
        muted: muted,
        desk: desk,
        deskLine: deskLine,
        ink: ink,
        star: star,
        danger: danger,
        success: success,
        streak: streak,
        scrim: scrim,
        board: board,
        cellE: cellE,
        cellEInk: cellEInk,
        cellN: cellN,
        cellNInk: cellNInk,
        shadow: shadow,
        courseTints: courseTints,
        tiers: tiers,
        palette: palette,
      );

  static PawTokens of(BuildContext context) => Theme.of(context).extension<PawTokens>() ?? latte;

  @override
  PawTokens copyWith() => this;

  @override
  PawTokens lerp(PawTokens? other, double t) => t < 0.5 || other == null ? this : other;
}

/// Colors of one badge tier.
@immutable
class TierColors {
  const TierColors(this.frame, this.fill, this.text);

  final Color frame;
  final Color fill;
  final Color text;
}

/// The rainbow tier's frame (PAP-48), fixed in both themes like the tier colors. The first color
/// repeats at the end so a sweep around the frame has no seam.
const rainbowColors = [
  Color(0xFFFF6B6B),
  Color(0xFFFFB347),
  Color(0xFFFFE066),
  Color(0xFF7ED957),
  Color(0xFF5BC0EB),
  Color(0xFF9B7EDE),
  Color(0xFFFF6B6B),
];

/// Difficulty colors on the Course screen stickers (PAP-20). They don't follow
/// the palette, like the gems, and carry dark ink text.
const difficultyColors = {
  Difficulty.easy: Color(0xFF81C784),
  Difficulty.medium: Color(0xFF64B5F6),
  Difficulty.hard: Color(0xFFBA68C8),
  Difficulty.extreme: Color(0xFFFF8A65),
};

/// Ink on the fixed difficulty colors and the star button, in both themes.
const fixedInk = Color(0xFF3B2A24);

/// The bead color in drill previews (Settings), the same in every theme.
const previewGem = Color(0xFFE2445C);

/// Shape and space (PAP-19 tokens).
abstract final class PawRadius {
  static const chip = 12.0;
  static const tile = 20.0;
  static const hero = 28.0;
  static const pill = 999.0;
}

/// The spacing scale (PAP-127): every gap and padding picks one of these.
abstract final class PawSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

final _paletteThemes = <(AppPalette, Brightness), ThemeData>{};

/// The app theme of [palette] in [brightness], built once and kept, so a rebuild hands Flutter the same theme.
ThemeData paletteTheme(AppPalette palette, Brightness brightness) =>
    _paletteThemes[(palette, brightness)] ??= pawTheme(PawTokens.forPalette(palette, brightness), brightness);

/// Builds the app theme for [t], with Quicksand and the PAP-19 type scale.
ThemeData pawTheme(PawTokens t, Brightness brightness) {
  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.accent,
    onPrimary: t.onAccent,
    primaryContainer: t.soft,
    onPrimaryContainer: t.onSoft,
    secondary: t.accent,
    onSecondary: t.onAccent,
    secondaryContainer: t.soft,
    onSecondaryContainer: t.onSoft,
    tertiary: t.star,
    onTertiary: fixedInk,
    error: t.danger,
    onError: t.surface,
    surface: t.surface,
    onSurface: t.ink,
    onSurfaceVariant: t.muted,
    surfaceContainerLowest: t.surface,
    surfaceContainerLow: t.bg,
    surfaceContainer: t.tint,
    surfaceContainerHigh: t.tint,
    surfaceContainerHighest: t.tint,
    outline: t.muted,
    outlineVariant: t.outline,
    scrim: t.scrim,
    shadow: t.ink,
    inverseSurface: t.ink,
    onInverseSurface: t.bg,
    inversePrimary: t.soft,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Quicksand',
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    extensions: [t],
  );
  final x = base.textTheme;
  TextStyle? w(TextStyle? s, double size, FontWeight weight) =>
      s?.copyWith(fontSize: size, fontWeight: weight, color: t.ink);
  return base.copyWith(
    textTheme: x.copyWith(
      headlineMedium: w(x.headlineMedium, 26, FontWeight.w800),
      headlineSmall: w(x.headlineSmall, 26, FontWeight.w800),
      titleLarge: w(x.titleLarge, 20, FontWeight.w700),
      titleMedium: w(x.titleMedium, 17, FontWeight.w700),
      titleSmall: w(x.titleSmall, 15, FontWeight.w700),
      bodyLarge: w(x.bodyLarge, 15, FontWeight.w600),
      bodyMedium: w(x.bodyMedium, 15, FontWeight.w600),
      bodySmall: x.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: t.muted),
      labelLarge: w(x.labelLarge, 15, FontWeight.w700),
      labelMedium: w(x.labelMedium, 13, FontWeight.w700),
      labelSmall: w(x.labelSmall, 11, FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: t.ink,
      titleTextStyle: TextStyle(fontFamily: 'Quicksand', fontSize: 20, fontWeight: FontWeight.w700, color: t.ink),
    ),
    cardTheme: CardThemeData(
      color: t.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PawRadius.tile),
        side: BorderSide(color: t.outline),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: t.outline,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(PawRadius.hero))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: t.surface, surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(backgroundColor: t.ink, contentTextStyle: TextStyle(color: t.bg)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.onAccent : t.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : t.tint),
      trackOutlineColor:
          WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : t.outline),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: t.accent, inactiveTrackColor: t.tint, thumbColor: t.accent),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.accent, linearTrackColor: t.tint),
    dividerTheme: DividerThemeData(color: t.outline),
  );
}

extension PawTokensContext on BuildContext {
  /// The redesign tokens of the current theme.
  PawTokens get paw => PawTokens.of(this);
}
