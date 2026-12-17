import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/app_palettes.dart';
import '../logic/drill_looks.dart';
import '../logic/photo_frames.dart';
import '../logic/unlocks.dart';

/// The table the canvas sits on, and the sheet itself. Linen, Wooden desk and
/// Night sky are free; the others are 3-star rewards (PAP-14 tables, PAP-16).
enum CanvasTheme {
  linen('Linen', Color(0xFFF1E7E1), Color(0xFFFBF8F3), Color(0x14000000)),
  wood('Wooden desk', Color(0xFF9C7457), Color(0xFFFBF5EC), Color(0x22000000)),
  night('Night sky', Color(0xFF221D3B), Color(0xFFF4F0FA), Color(0x33FFFFFF)),
  sakura('Sakura', Color(0xFFF7DCE3), Color(0xFFFFFAFB), Color(0x59E07F9C), rewardId: 'reward.bg.sakura'),
  ocean('Ocean', Color(0xFF5FA8C4), Color(0xFFF5FAFC), Color(0x40FFFFFF), rewardId: 'reward.bg.ocean'),
  starry('Starry night', Color(0xFF12203F), Color(0xFFF5F3FA), Color(0xD9FFE9A8), rewardId: 'reward.bg.starry');

  const CanvasTheme(this.label, this.desk, this.sheet, this.pattern, {this.rewardId});

  final String label;
  final Color desk;
  final Color sheet;

  /// Colour of the desk's texture (linen weave, wood grain, stars, petals or waves).
  final Color pattern;

  /// The 3-star reward that opens it, or null for a free canvas.
  final String? rewardId;

  /// Earned with 3 stars rather than free, so using it earns Dressed up.
  bool get isReward => rewardId != null;

  Reward? get reward => UnlockTables.rewardById(rewardId);

  /// Once open it stays open: earned rewards are kept (`keptOpen`), however the build grows.
  bool isOpen(UnlockState unlocks) {
    final r = rewardId;
    return r == null || unlocks.isUnlocked(r);
  }
}

/// The canvas theme everything is drawn with; set from the player's settings.
CanvasTheme canvasTheme = CanvasTheme.linen;

/// Player preferences that change how the game looks and feels.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs,
      {required this.relaxed,
      required this.haptics,
      required this.theme,
      required GemShape shape,
      GemFinish finish = GemFinish.classic,
      this.frame = PhotoFrame.none,
      this.themeMode = ThemeMode.system,
      this.palette = AppPalette.latte,
      this.playerName = defaultPlayerName,
      this.playerTitle,
      this.mochiOutfit = false})
      : _look = DrillLook(shape, finish) {
    canvasTheme = theme;
  }

  static const _relaxedKey = 'relaxed_mode';
  static const _hapticsKey = 'haptics_on';
  static const _themeKey = 'canvas_theme';
  static const _shapeKey = 'drill_shape';
  static const _finishKey = 'drill_finish';
  static const _frameKey = 'photo_frame';
  static const _themeModeKey = 'theme_mode';
  static const _paletteKey = 'app_palette';
  static const _nameKey = 'player_name';
  static const _titleKey = 'player_title';
  static const _outfitKey = 'mochi_outfit';

  /// The name on the nameplate until she picks one.
  static const defaultPlayerName = 'Painter';

  /// The longest name the nameplate shows whole (PAP-20).
  static const maxNameLength = 12;

  static Future<AppSettings> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      prefs = null;
    }
    T pick<T extends Enum>(List<T> values, String? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    bool? readBool(String k) {
      try {
        return prefs?.getBool(k);
      } catch (_) {
        return null;
      }
    }

    String? readString(String k) {
      try {
        return prefs?.getString(k);
      } catch (_) {
        return null;
      }
    }

    return AppSettings._(
      prefs,
      relaxed: readBool(_relaxedKey) ?? false,
      haptics: readBool(_hapticsKey) ?? true,
      theme: pick(CanvasTheme.values, readString(_themeKey), CanvasTheme.linen),
      shape: pick(GemShape.values, readString(_shapeKey), GemShape.square),
      finish: pick(GemFinish.values, readString(_finishKey), GemFinish.classic),
      frame: pick(PhotoFrame.values, readString(_frameKey), PhotoFrame.none),
      themeMode: pick(ThemeMode.values, readString(_themeModeKey), ThemeMode.system),
      palette: pick(AppPalette.values, readString(_paletteKey), AppPalette.latte),
      playerName: cleanName(readString(_nameKey)),
      playerTitle: readString(_titleKey),
      mochiOutfit: readBool(_outfitKey) ?? false,
    );
  }

  /// In-memory settings for tests.
  factory AppSettings.memory() =>
      AppSettings._(null, relaxed: false, haptics: true, theme: CanvasTheme.linen, shape: GemShape.square);

  final SharedPreferences? _prefs;

  /// No timer, score or counted mistakes: just painting.
  bool relaxed;
  bool haptics;
  CanvasTheme theme;
  DrillLook _look;

  /// The drill shape and finish she picked (PAP-46). Painters cache by it, so a change repaints the board.
  DrillLook get look => _look;
  GemShape get shape => _look.shape;
  GemFinish get finish => _look.finish;

  /// The frame last picked for Save to Photos. It may not be open: use [PhotoFrame.usable].
  PhotoFrame frame;

  /// Light, dark or follow the phone (the default).
  ThemeMode themeMode;

  /// The app palette she picked (PAP-44). It may not be open: use [AppPalette.usable].
  AppPalette palette;

  /// Her name on the nameplate, at most [maxNameLength] characters.
  String playerName;

  /// The Mochi title she picked in Badges, or null to wear her best one. Badges checks it is still earned.
  String? playerTitle;

  /// Mochi wears her painter's beret (PAP-45). Only shown while the reward is open: see `mochiOutfitWorn`.
  bool mochiOutfit;

  /// [raw] trimmed and cut to [maxNameLength], or the default when empty.
  static String cleanName(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return defaultPlayerName;
    final chars = s.characters;
    return chars.length <= maxNameLength ? s : chars.take(maxNameLength).toString().trimRight();
  }

  Future<void> setRelaxed(bool v) => _set(() => relaxed = v, (p) => p.setBool(_relaxedKey, v));
  Future<void> setHaptics(bool v) => _set(() => haptics = v, (p) => p.setBool(_hapticsKey, v));
  Future<void> setTheme(CanvasTheme v) => _set(() {
        theme = v;
        canvasTheme = v;
      }, (p) => p.setString(_themeKey, v.name));

  /// Shows [CanvasTheme.linen] while the saved canvas is not open, as a save
  /// copied from another phone can hold. Only in memory: a progress read that
  /// failed for now (a read-only session) must not cost her the canvas she picked.
  void dropLockedTheme(UnlockState unlocks) {
    if (theme.isOpen(unlocks)) return;
    theme = canvasTheme = CanvasTheme.linen;
    notifyListeners();
  }

  /// Shows the free square, Classic drills in place of any half of the saved
  /// look that is not open, as for [dropLockedTheme]. Only in memory.
  void dropLockedLook(UnlockState unlocks) {
    final usable = _look.usable(unlocks);
    if (usable == _look) return;
    _look = usable;
    notifyListeners();
  }

  Future<void> setShape(GemShape v) =>
      _set(() => _look = DrillLook(v, _look.finish), (p) => p.setString(_shapeKey, v.name));

  Future<void> setFinish(GemFinish v) =>
      _set(() => _look = DrillLook(_look.shape, v), (p) => p.setString(_finishKey, v.name));

  Future<void> setThemeMode(ThemeMode v) => _set(() => themeMode = v, (p) => p.setString(_themeModeKey, v.name));

  Future<void> setPalette(AppPalette v) => _set(() => palette = v, (p) => p.setString(_paletteKey, v.name));

  Future<void> setPlayerName(String v) {
    final name = cleanName(v);
    return _set(() => playerName = name, (p) => p.setString(_nameKey, name));
  }

  /// Saves the title she picked; null goes back to her best title.
  Future<void> setPlayerTitle(String? v) => _set(
        () => playerTitle = v,
        (p) => v == null ? p.remove(_titleKey) : p.setString(_titleKey, v),
      );

  Future<void> setMochiOutfit(bool v) => _set(() => mochiOutfit = v, (p) => p.setBool(_outfitKey, v));

  Future<void> setFrame(PhotoFrame v) => _set(() => frame = v, (p) => p.setString(_frameKey, v.name));

  Future<void> _set(VoidCallback change, Future<bool> Function(SharedPreferences) save) async {
    change();
    notifyListeners();
    final prefs = _prefs;
    if (prefs != null) await save(prefs);
  }

  /// Vibration feedback, when it is turned on.
  void selection() {
    if (haptics) HapticFeedback.selectionClick();
  }

  void light() {
    if (haptics) HapticFeedback.lightImpact();
  }

  void medium() {
    if (haptics) HapticFeedback.mediumImpact();
  }

  void heavy() {
    if (haptics) HapticFeedback.heavyImpact();
  }
}

/// Makes [AppSettings] available to the widget tree.
class SettingsScope extends InheritedNotifier<AppSettings> {
  const SettingsScope({super.key, required AppSettings settings, required super.child}) : super(notifier: settings);

  static AppSettings of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;

  /// The settings, or null when the tree has none (some widget tests).
  static AppSettings? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()?.notifier;

  static AppSettings read(BuildContext context) => context.getInheritedWidgetOfExactType<SettingsScope>()!.notifier!;
}
