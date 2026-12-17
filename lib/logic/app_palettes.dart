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

  /// 3-star pictures needed in this build, or null for the free default.
  int? threshold(UnlockState unlocks) {
    final r = UnlockTables.rewardById(rewardId);
    return r == null ? null : unlocks.threshold(r);
  }

  /// [chosen] if it is open, or the default. A save can hold a palette that is
  /// not open (a save copied from another phone, or progress reset).
  static AppPalette usable(AppPalette chosen, UnlockState unlocks) => chosen.isOpen(unlocks) ? chosen : latte;
}
