/// App palettes (PAP-44): the free Latte look and three that 3-star rewards
/// open. Pure rules, no Flutter; the colors live in `ui/theme/tokens.dart`.
library;

import 'unlocks.dart';

enum AppPalette {
  latte('Latte'),
  matcha('Matcha', rewardId: 'reward.palette.matcha'),
  midnight('Midnight', rewardId: 'reward.palette.midnight'),
  strawberry('Strawberry', rewardId: 'reward.palette.strawberry');

  const AppPalette(this.label, {this.rewardId});

  /// The short name under its swatch in Settings (PAP-19 "Settings" board).
  final String label;

  /// The 3-star reward that opens it, from the PAP-14 tables. Null for the free default.
  final String? rewardId;

  bool isOpen(UnlockState unlocks) {
    final r = rewardId;
    return r == null || unlocks.isUnlocked(r);
  }

  /// The reward that opens it, or null for the free default.
  Reward? get reward => UnlockTables.rewardById(rewardId);

  /// [chosen] if it is open, or the default. A save can hold a palette that is
  /// not open (a save copied from another phone, or progress reset).
  ///
  /// An earned palette never locks again (ProgressStore keeps earned rewards
  /// open), so the app theme only needs to follow the settings, not progress.
  static AppPalette usable(AppPalette chosen, UnlockState unlocks) => chosen.isOpen(unlocks) ? chosen : latte;
}
