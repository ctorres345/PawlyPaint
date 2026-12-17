/// The Dressed up badge (PAP-16): earned the first time she uses a cosmetic she
/// unlocked, such as a reward canvas or photo frame. Later cosmetics (palettes,
/// drill looks, jukebox songs) call [markCosmeticUsed] too.
library;

import 'achievements.dart';
import 'progress_store.dart';

/// Secret added the first time an unlocked cosmetic is used.
const cosmeticUsedSecret = 'cosmetic.used';

final dressedUpBadge = Achievement(
  'dressed.up',
  'Dressed up',
  'Use a canvas, frame or other look you unlocked',
  (f) => f.secrets.contains(cosmeticUsedSecret),
  progress: (f) => BadgeProgress(f.secrets.contains(cosmeticUsedSecret) ? 1 : 0, 1),
);

/// Adds [dressedUpBadge] to the badge engine. Call once at startup, before [baselineBadges].
void registerDressedUpBadge() => registerBadge(dressedUpBadge);

/// Records that she used an unlocked cosmetic. Only the first call saves anything.
Future<void> markCosmeticUsed(ProgressStore store) => store.addSecret(cosmeticUsedSecret);
