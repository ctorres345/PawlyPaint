/// Names, art and words for the 3-star rewards (PAP-38). The rules live in
/// `logic/unlocks.dart`; this only says how each reward looks on the Unlocks
/// screen and in its celebration.
library;

import '../logic/unlocks.dart';

class RewardInfo {
  const RewardInfo(this.name, this.kind, this.art, this.blurb, this.cheer, {this.ready = false});

  final String name;

  /// What sort of thing it is, like "Background".
  final String kind;

  /// The art's path under `assets/art/`.
  final String art;

  /// One sentence for the celebration.
  final String blurb;

  /// What Mochi says when it opens.
  final String cheer;

  /// Whether the build has the reward's content yet. Until then the Unlocks
  /// screen and the celebration say it is on its way. Frames shipped in PAP-43,
  /// canvases in PAP-16, palettes in PAP-44, the secret song and Mochi outfit in PAP-45, drill
  /// looks in PAP-46. A new reward starts at false until its content ships.
  final bool ready;
}

const _info = {
  'reward.bg.sakura': RewardInfo('Sakura canvas', 'Background', 'icons/canvas.png',
      'Soft cherry blossoms behind your pictures.', 'Pretty in pink!',
      ready: true),
  'reward.palette.matcha': RewardInfo('Matcha palette', 'Palette', 'icons/palette_matcha.png',
      'A calm green look for the whole app.', 'Green tea time!',
      ready: true),
  'reward.frame.polaroid': RewardInfo('Polaroid frame', 'Photo frame', 'frames/frame_photo_polaroid.png',
      'Save your pictures to Photos like an instant photo.', 'Say cheese!',
      ready: true),
  'reward.drill.heart': RewardInfo(
      'Heart drills', 'Drill shape', 'icons/gems.png', 'Place your gems as little hearts.', 'So much love!',
      ready: true),
  'reward.drill.glitter': RewardInfo(
      'Glitter drills', 'Drill finish', 'icons/gems.png', 'Gems with an extra sparkle.', 'Sparkle sparkle!',
      ready: true),
  'reward.bg.ocean': RewardInfo(
      'Ocean canvas', 'Background', 'icons/canvas.png', 'Gentle waves behind your pictures.', 'Splish splash!',
      ready: true),
  'reward.palette.midnight': RewardInfo('Midnight Café palette', 'Palette', 'icons/palette_midnight.png',
      'A cozy evening look for the whole app.', 'Night owl mode!',
      ready: true),
  'reward.frame.lace': RewardInfo('Lace frame', 'Photo frame', 'frames/frame_photo_lace.png',
      'A delicate lace border for saved pictures.', 'So fancy!',
      ready: true),
  'reward.secret.song': RewardInfo('Secret song', 'Music', 'mochi/music.png',
      'Moonlight Purr, a new tune to paint along to. Pick it in Music & sounds.', "Let's dance!",
      ready: true),
  'reward.drill.pastel': RewardInfo(
      'Pastel drills', 'Drill finish', 'icons/gems.png', 'Gems in soft candy colors.', 'Sweet as candy!',
      ready: true),
  'reward.bg.starry': RewardInfo('Starry night canvas', 'Background', 'icons/canvas.png',
      'A night sky full of stars behind your pictures.', 'Wish upon a star!',
      ready: true),
  'reward.frame.paw': RewardInfo('Paw print frame', 'Photo frame', 'frames/frame_photo_paw.png',
      'Little paw prints around saved pictures.', 'Paws up!',
      ready: true),
  'reward.mochi.outfit': RewardInfo('Mochi outfit', 'For Mochi', 'mochi/happy.png',
      "A painter's beret for Mochi. Put it on in Settings.", 'Do I look cute?',
      ready: true),
  'reward.drill.holographic': RewardInfo(
      'Holographic drills', 'Drill finish', 'icons/gems.png', 'Gems that shimmer with every color.', 'Shiny!',
      ready: true),
  'reward.palette.strawberry': RewardInfo('Strawberry Milk palette', 'Palette', 'icons/palette_strawberry.png',
      'A sweet pink look for the whole app.', 'Berry nice!',
      ready: true),
  'reward.drill.golden': RewardInfo(
      'Golden shine drills', 'Drill finish', 'icons/gems.png', 'Gold-set gems, for a true master.', "You're a legend!",
      ready: true),
};

/// How [r] looks. Every reward in [UnlockTables.rewards] has an entry (a test checks).
RewardInfo rewardInfo(Reward r) => _info[r.id]!;
