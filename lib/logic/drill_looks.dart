/// Drill looks (PAP-46): the shape and the finish she picks apart in
/// Settings, and the 3-star rewards that open them. Pure rules, no Flutter;
/// `ui/gem_style.dart` draws them.
library;

import 'unlocks.dart';

/// One half of a drill look, as the Settings pickers show it.
abstract interface class DrillLookPart {
  String get label;

  /// The 3-star reward that opens it, or null when it is free.
  Reward? get reward;

  bool isOpen(UnlockState unlocks);
}

bool _isOpen(String? rewardId, UnlockState unlocks) => rewardId == null || unlocks.isUnlocked(rewardId);

/// The drill's outline: square and round are free, the heart is a 3-star reward (PAP-14, PAP-46).
enum GemShape implements DrillLookPart {
  square('Square'),
  round('Round'),
  heart('Heart', rewardId: 'reward.drill.heart');

  const GemShape(this.label, {this.rewardId});

  @override
  final String label;

  /// The 3-star reward that opens it, or null for a free shape.
  final String? rewardId;

  @override
  Reward? get reward => UnlockTables.rewardById(rewardId);

  @override
  bool isOpen(UnlockState unlocks) => _isOpen(rewardId, unlocks);
}

/// What the drill's surface looks like. Every finish is drawn once into the
/// board's cached layers: none adds an animation of its own (PAP-18).
enum GemFinish implements DrillLookPart {
  classic('Classic'),
  glitter('Glitter', rewardId: 'reward.drill.glitter'),
  pastel('Pastel', rewardId: 'reward.drill.pastel'),
  holographic('Holographic', rewardId: 'reward.drill.holographic'),
  golden('Golden shine', rewardId: 'reward.drill.golden');

  const GemFinish(this.label, {this.rewardId});

  @override
  final String label;

  /// The 3-star reward that opens it, or null for the free Classic finish.
  final String? rewardId;

  @override
  Reward? get reward => UnlockTables.rewardById(rewardId);

  @override
  bool isOpen(UnlockState unlocks) => _isOpen(rewardId, unlocks);
}

/// How a drill looks: its shape and its finish, picked apart in Settings. The
/// one key every painter caches by, so a new look repaints the board.
class DrillLook {
  const DrillLook(this.shape, [this.finish = GemFinish.classic]);

  /// Square, Classic: the look before she picks one.
  static const standard = DrillLook(GemShape.square);

  final GemShape shape;
  final GemFinish finish;

  /// This look with any half that is not open put back to the free default.
  /// A save copied from another phone can hold a look that is not open here.
  DrillLook usable(UnlockState unlocks) => DrillLook(
        shape.isOpen(unlocks) ? shape : GemShape.square,
        finish.isOpen(unlocks) ? finish : GemFinish.classic,
      );

  @override
  bool operator ==(Object other) => other is DrillLook && other.shape == shape && other.finish == finish;

  @override
  int get hashCode => Object.hash(shape, finish);

  @override
  String toString() => 'DrillLook(${shape.name}, ${finish.name})';
}
