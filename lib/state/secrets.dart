/// The hidden secrets (PAP-14 section 4, PAP-45): pat Mochi 10 times, finish a
/// picture between midnight and 1 am, and 3 stars on every Extreme picture of a
/// course. Each is kept once in the store's `secrets` key, so it survives
/// export and import, and two of them earn the secret badges.
library;

import 'package:flutter/material.dart';

import '../logic/photo_frames.dart' show secretFrameId;
import '../logic/unlocks.dart' show masteredCourses;
import '../models/puzzle.dart';
import 'achievements.dart';
import 'progress_store.dart';

/// Secret added after 10 quick taps on Mochi; it earns Mochi's friend.
const mochiPatSecret = 'mochi.pats';

/// Secret added by a picture finished between midnight and 1 am; it earns Night owl.
const nightOwlSecret = 'night.owl';

/// Taps on one Mochi that find the secret.
const mochiPatsNeeded = 10;

/// What the reveal says about a secret she just found.
class SecretInfo {
  const SecretInfo(this.id, this.title, this.message, this.icon);

  final String id;
  final String title;
  final String message;
  final IconData icon;
}

const _info = {
  nightOwlSecret: SecretInfo(
    nightOwlSecret,
    'Night owl',
    'You finished a picture after midnight. Mochi stayed up to paint with you!',
    Icons.nights_stay_rounded,
  ),
  secretFrameId: SecretInfo(
    secretFrameId,
    'A hidden frame',
    'Every Extreme picture of a course has 3 stars. The Secret frame is yours, at the end of the frames below.',
    Icons.auto_awesome_rounded,
  ),
  mochiPatSecret: SecretInfo(
    mochiPatSecret,
    "Mochi's friend",
    'Mochi loves head pats! You two are best friends now.',
    Icons.pets_rounded,
  ),
};

/// How [id] is revealed. Every secret above has an entry.
SecretInfo secretInfo(String id) => _info[id]!;

final nightOwlBadge = Achievement(
  'night.owl',
  'Night owl',
  'Finish a picture after midnight',
  (f) => f.secrets.contains(nightOwlSecret),
  tier: BadgeTier.silver,
  mochiTitle: 'Night Owl',
  progress: (f) => BadgeProgress(f.secrets.contains(nightOwlSecret) ? 1 : 0, 1),
);

final mochisFriendBadge = Achievement(
  'mochi.friend',
  "Mochi's friend",
  'Give Mochi lots of pats',
  (f) => f.secrets.contains(mochiPatSecret),
  mochiTitle: "Mochi's Bestie",
  progress: (f) => BadgeProgress(f.secrets.contains(mochiPatSecret) ? 1 : 0, 1),
);

/// Adds Night owl and Mochi's friend to the badge engine. Call once at startup, before [baselineBadges].
void registerSecretBadges() {
  registerBadge(nightOwlBadge);
  registerBadge(mochisFriendBadge);
}

/// Whether [at] falls between midnight and 1 am, on the phone's own clock.
bool isNightOwlHour(DateTime at) => at.hour == 0;

/// Whether some course of [courses] has 3 stars (Paint or Sort) on every one of its Extreme pictures.
bool hasExtremeCourse(List<Course> courses, ProgressStore store) {
  final extremeByCourse = {
    for (final c in courses)
      c.id: [
        for (final level in c.levels)
          if (level.difficulty == Difficulty.extreme) ...level.puzzles.map((p) => p.id),
      ],
  };
  return masteredCourses(extremeByCourse, store.threeStarPictures).isNotEmpty;
}

/// After a finished picture (already recorded, at [finishedAt]): adds the
/// secrets it found and returns them in reveal order. A secret
/// found before is not returned again. A read-only save keeps nothing, so it
/// finds nothing: the reveal would come back every launch.
List<SecretInfo> takeFinishSecrets(List<Course> courses, ProgressStore store, DateTime finishedAt) {
  if (store.isReadOnly) return const [];
  bool isNew(String id) => !store.secrets.contains(id);
  final found = [
    if (isNew(nightOwlSecret) && isNightOwlHour(finishedAt)) nightOwlSecret,
    if (isNew(secretFrameId) && hasExtremeCourse(courses, store)) secretFrameId,
  ];
  for (final id in found) {
    store.addSecret(id);
  }
  return [for (final id in found) secretInfo(id)];
}
