import 'dart:async';
import 'dart:math' as math;

import 'package:audio_session/audio_session.dart' as session;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, setEquals, visibleForTesting;
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:shared_preferences/shared_preferences.dart';

/// A song the game can play while painting: a Pixel café theme or a special course's song.
abstract interface class Song {
  /// The saved choice (`MusicController` stores it), so never rename one.
  String get id;
  String get label;
  String get blurb;

  /// Path under `assets/`.
  String get asset;
}

/// The three in-game themes of the Pixel café soundtrack, Dr. Mario style.
/// The ids are the saved choice (`MusicController` stores `name`), so never rename them.
enum MusicTheme implements Song {
  chill('Chill', 'Pixel keys and a lazy beat', 'music/chill.m4a'),
  fever('Fever', 'Sunny tunes and a bouncy beat', 'music/fever.m4a'),
  hip('Hip', 'Retro riffs and a groovy bass', 'music/hip.m4a');

  const MusicTheme(this.label, this.blurb, this.asset);

  @override
  String get id => name;
  @override
  final String label;
  @override
  final String blurb;
  @override
  final String asset;
}

/// One of a special course's songs (PAP-132). They play while one of the course's pictures is played, and can
/// be picked anywhere once every picture of the course has 3 stars. Only the sideload build has any: the list
/// lives in `lib/data/sideload_songs.dart`, so the store binary carries no course id.
class CourseSong implements Song {
  const CourseSong(this.id, this.label, this.blurb, this.asset, {required this.courseId});

  @override
  final String id;
  @override
  final String label;
  @override
  final String blurb;
  @override
  final String asset;

  /// The course whose pictures play it and whose 3 stars unlock it.
  final String courseId;

  /// Whether [pictureId] belongs to this song's course (picture ids start with `<course>-`).
  bool playsFor(String pictureId) => pictureId.startsWith('$courseId-');
}

/// A song a 3-star reward unlocks (PAP-45): both builds ship it, and it can be picked and joins Random once its
/// reward is open.
class RewardSong implements Song {
  const RewardSong(this.id, this.label, this.blurb, this.asset, {required this.rewardId});

  @override
  final String id;
  @override
  final String label;
  @override
  final String blurb;
  @override
  final String asset;

  /// The reward in `UnlockTables` that opens it.
  final String rewardId;
}

/// The secret song, composed by `tool/compose_music.py moonlight-purr`. Its id is the saved choice: never rename it.
const secretSong = RewardSong(
    'moonlight-purr', 'Moonlight Purr', 'A sleepy lullaby for night owls', 'music/moonlight-purr.m4a',
    rewardId: 'reward.secret.song');

/// Every reward song the game has.
const rewardSongs = [secretSong];

/// A café jukebox song (PAP-47): one for each course both builds ship, opened by finishing every picture of the
/// course. It can then be picked and joins Random; it does not take over the course's own pictures.
class JukeboxSong implements Song {
  const JukeboxSong(this.id, this.label, this.blurb, this.asset, {required this.courseId});

  @override
  final String id;
  @override
  final String label;
  @override
  final String blurb;
  @override
  final String asset;

  /// The course whose finished pictures open it.
  final String courseId;
}

/// The café jukebox, composed by `tool/jukebox_music.py` through `tool/compose_music.py`. Only shared courses:
/// the sideload-only courses have their own songs ([CourseSong]). The ids are the saved choice: never rename them.
const jukeboxSongs = [
  JukeboxSong('cozy-corner', 'Cozy Corner', 'Felt piano and warm keys', 'music/cozy-corner.m4a', courseId: 'classics'),
  JukeboxSong('paw-parade', 'Paw Parade', 'Bouncy marimba and guitar', 'music/paw-parade.m4a', courseId: 'animals'),
  JukeboxSong('petal-breeze', 'Petal Breeze', 'A hummed tune and soft guitar', 'music/petal-breeze.m4a',
      courseId: 'garden'),
  JukeboxSong('candy-jar', 'Candy Jar', 'Music box and sugar sparkles', 'music/candy-jar.m4a', courseId: 'sweets'),
  JukeboxSong('purring-latte', 'Purring Latte', 'Jazzy keys and brushes', 'music/purring-latte.m4a',
      courseId: 'catcafe'),
  JukeboxSong('snowy-window', 'Snowy Window', 'Music box by the fire', 'music/snowy-window.m4a', courseId: 'christmas'),
  JukeboxSong('bubble-lagoon', 'Bubble Lagoon', 'Dreamy plucks and ripples', 'music/bubble-lagoon.m4a',
      courseId: 'seaworld'),
  JukeboxSong('canopy-stroll', 'Canopy Stroll', 'Marimba and a tropical shake', 'music/canopy-stroll.m4a',
      courseId: 'jungle'),
  JukeboxSong('pixel-picnic', 'Pixel Picnic', 'A chiptune romp', 'music/pixel-picnic.m4a', courseId: 'retro'),
  JukeboxSong('sunny-seedlings', 'Sunny Seedlings', 'Plucked guitar and piano', 'music/sunny-seedlings.m4a',
      courseId: 'gardening'),
  JukeboxSong('starlit-cards', 'Starlit Cards', 'A music box under the stars', 'music/starlit-cards.m4a',
      courseId: 'tarot'),
];

/// The jukebox song of [courseId], if it has one.
JukeboxSong? jukeboxSongOf(String courseId) => jukeboxSongs.where((s) => s.courseId == courseId).firstOrNull;

/// Picks a random song from [pool] for the next picture: never the one that just played, unless it is the only one.
Song nextShuffle(List<Song> pool, Song? last, math.Random rng) {
  final options = pool.length > 1 ? pool.where((t) => t != last).toList() : pool;
  return options[rng.nextInt(options.length)];
}

const _menuAsset = 'music/menu.m4a';

/// Respect the iPhone's silent switch and mix politely with other audio.
final _iosContext = AudioContextIOS(category: AVAudioSessionCategory.ambient);

/// Sound effects mix in without asking for focus. With the default (gain) each
/// effect took focus from the music player, which Android reported as a
/// permanent loss, so the music paused for good (PAP-53).
final sfxAudioContext = AudioContext(
  iOS: _iosContext,
  android: const AudioContextAndroid(
    usageType: AndroidUsageType.game,
    contentType: AndroidContentType.music,
    audioFocus: AndroidAudioFocus.none,
  ),
);

/// The music asks Android for audio focus (calls and other apps pause it) and
/// respects the iPhone's silent switch.
const musicSession = session.AudioSessionConfiguration(
  avAudioSessionCategory: session.AVAudioSessionCategory.ambient,
  androidAudioAttributes: session.AndroidAudioAttributes(
    contentType: session.AndroidAudioContentType.music,
    usage: session.AndroidAudioUsage.game,
  ),
  androidAudioFocusGainType: session.AndroidAudioFocusGainType.gain,
);

/// Short sound effects, composed by tool/compose_sfx.py.
enum Sfx {
  place('sfx/place.wav'),
  land('sfx/land.wav'),
  color('sfx/color.wav'),
  complete('sfx/complete.wav'),
  wrong('sfx/wrong.wav'),
  shake('sfx/shake.wav'),
  place2('sfx/place2.wav'),
  place3('sfx/place3.wav'),
  land2('sfx/land2.wav'),
  land3('sfx/land3.wav'),
  combo('sfx/combo.wav'),
  boom('sfx/boom.wav');

  /// The drill tick for a streak at [level] (0 to 2): it brightens as it grows.
  static Sfx placeAt(int level) => const [place, place2, place3][level.clamp(0, 2)];

  /// The bead landing chime for a combo at [level] (0 to 2).
  static Sfx landAt(int level) => const [land, land2, land3][level.clamp(0, 2)];

  const Sfx(this.asset);

  final String asset;
}

/// Tracks another app holding the audio (a call, a video). While it does, the
/// music must not start: Android keeps granting focus requests during a
/// transient loss, so asking again would play over the call. Music that wanted
/// to play comes back when the other app lets go, but only while the app is
/// open and not muted; the lifecycle brings it back when the app returns.
class InterruptionGate {
  bool _held = false;
  bool _resumePending = false;

  /// Another app has the audio right now.
  bool get held => _held;

  /// The other app took the audio. [wasPlaying]: the music was going.
  void begin({required bool wasPlaying}) {
    _held = true;
    if (wasPlaying) _resumePending = true;
  }

  /// An interruption that audio_session reports as `unknown`. On Android that is
  /// the focus lost for good: no end event follows, so there is nothing to wait
  /// for. On an iPhone every interruption starts as `unknown` and ends as
  /// `pause`, so it is held like any other.
  void beginUnknown({required bool wasPlaying, required bool ios}) {
    if (ios) {
      begin(wasPlaying: wasPlaying);
    } else {
      clear();
    }
  }

  /// The music wanted to start while the other app has the audio.
  void deferPlay() => _resumePending = true;

  /// Forget everything without resuming.
  void clear() {
    _held = false;
    _resumePending = false;
  }

  /// The other app let go. True when the music should start playing again.
  bool end({required bool appActive, required bool muted}) {
    final resume = _resumePending && appActive && !muted;
    clear();
    return resume;
  }
}

/// Plays the menu song on menus and the chosen (or shuffled) theme while
/// painting. Settings are remembered on the device.
class MusicController extends ChangeNotifier with WidgetsBindingObserver {
  MusicController._(
    this._prefs, {
    required this.muted,
    required this.choice,
    required this.sfxOn,
    required this.musicVolume,
    required this.sfxVolume,
    required this.courseSongs,
  }) {
    WidgetsBinding.instance.addObserver(this);
  }

  static const _mutedKey = 'music_muted';
  static const _choiceKey = 'music_choice';
  static const _sfxKey = 'sfx_on';
  static const _musicVolumeKey = 'music_volume';
  static const _sfxVolumeKey = 'sfx_volume';

  /// [courseSongs]: the special courses' songs this build ships (none in the store build).
  static Future<MusicController> load({List<CourseSong> courseSongs = const []}) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e) {
      // Music still plays; choices just aren't remembered.
      debugPrint('Music settings unavailable: $e');
    }
    String? readString(String k) {
      try {
        return prefs?.getString(k);
      } catch (_) {
        return null;
      }
    }

    bool? readBool(String k) {
      try {
        return prefs?.getBool(k);
      } catch (_) {
        return null;
      }
    }

    double? readDouble(String k) {
      try {
        return prefs?.getDouble(k);
      } catch (_) {
        return null;
      }
    }

    final name = readString(_choiceKey);
    try {
      // Every player starts with this: effects mix in without asking for focus.
      // Only the music player gets its own focus-taking context (see _start).
      await AudioPlayer.global.setAudioContext(sfxAudioContext);
    } catch (e) {
      debugPrint('Audio setup failed: $e');
    }
    return MusicController._(
      prefs,
      muted: readBool(_mutedKey) ?? false,
      // A choice this build doesn't have (a special song in the store build) falls back to Random.
      choice: <Song>[...MusicTheme.values, ...rewardSongs, ...jukeboxSongs, ...courseSongs]
          .where((t) => t.id == name)
          .firstOrNull,
      sfxOn: readBool(_sfxKey) ?? true,
      musicVolume: readDouble(_musicVolumeKey) ?? 0.55,
      sfxVolume: readDouble(_sfxVolumeKey) ?? 0.5,
      courseSongs: courseSongs,
    );
  }

  final SharedPreferences? _prefs;
  // The package's own interruption handling is off: it would resume the music
  // after a call even when the app is in the background, and halve then double
  // the volume on a duck. [_onInterruption] does it with the app's state.
  final _player = ja.AudioPlayer(handleInterruptions: false);
  final _interruptions = InterruptionGate();
  bool _ducked = false;
  StreamSubscription<session.AudioInterruptionEvent>? _interruptionSub;
  final _rng = math.Random();

  bool muted;

  /// The song picked in settings, or null to shuffle. A course, reward or jukebox song stays picked while it is locked
  /// (it can only be picked when open), but then plays as Random: see [effectiveChoice].
  Song? choice;

  /// What is playing (or would be, when muted).
  Song? current;
  Song? _lastGameSong;

  /// The special courses' songs this build ships.
  final List<CourseSong> courseSongs;

  Set<String> _openCourses = const {};

  /// Courses whose songs are unlocked (every picture has 3 stars). The app keeps it in step with the progress.
  Set<String> get openCourses => _openCourses;

  void setOpenCourses(Set<String> courses) {
    if (setEquals(courses, _openCourses)) return;
    _openCourses = Set.unmodifiable(courses);
    notifyListeners();
  }

  List<CourseSong> songsOf(String courseId) => [
        for (final s in courseSongs)
          if (s.courseId == courseId) s
      ];

  Set<String> _openRewards = const {};

  void setOpenRewards(Set<String> rewards) {
    if (setEquals(rewards, _openRewards)) return;
    _openRewards = Set.unmodifiable(rewards);
    notifyListeners();
  }

  Set<String> _finishedCourses = const {};

  /// Courses whose every picture is finished, which opens their jukebox songs. The app keeps it in step.
  void setFinishedCourses(Set<String> courses) {
    if (setEquals(courses, _finishedCourses)) return;
    _finishedCourses = Set.unmodifiable(courses);
    notifyListeners();
  }

  bool isOpen(Song song) => switch (song) {
        CourseSong(:final courseId) => _openCourses.contains(courseId),
        RewardSong(:final rewardId) => _openRewards.contains(rewardId),
        JukeboxSong(:final courseId) => _finishedCourses.contains(courseId),
        _ => true,
      };

  /// The picked song when it can play, else null (Random).
  Song? get effectiveChoice => choice != null && isOpen(choice!) ? choice : null;

  /// What Random shuffles: the Pixel café themes and every unlocked reward, jukebox and course song.
  List<Song> get shufflePool => [
        ...MusicTheme.values,
        for (final s in rewardSongs)
          if (isOpen(s)) s,
        for (final s in jukeboxSongs)
          if (isOpen(s)) s,
        for (final s in courseSongs)
          if (isOpen(s)) s
      ];

  /// The course of the picture being played, when that course has songs.
  String? _gameCourse;

  /// Sound effects on or off, separate from the music.
  bool sfxOn;

  /// 0..1 loudness of the music and of the sound effects.
  double musicVolume;
  double sfxVolume;

  Future<void> setMusicVolume(double v) async {
    musicVolume = v;
    notifyListeners();
    try {
      await _player.setVolume(_volume);
    } catch (e) {
      debugPrint('Music volume failed: $e');
    }
    await _prefs?.setDouble(_musicVolumeKey, v);
  }

  Future<void> setSfxVolume(double v) async {
    sfxVolume = v;
    notifyListeners();
    await _prefs?.setDouble(_sfxVolumeKey, v);
  }

  /// Quick repeating sounds share a small pool of players so rapid taps
  /// don't cut each other off.
  /// A few players per sound, used in turn so quick repeats overlap.
  static const _voices = 3;
  final Map<Sfx, List<AudioPlayer>> _sfxPlayers = {};
  final Map<Sfx, int> _nextVoice = {};
  final Set<AudioPlayer> _stopModeSet = {};

  /// audioplayers redraws the screen every frame while a player plays, to
  /// report its position. Nothing here needs the position, so that is off:
  /// otherwise the music alone keeps the whole app rendering nonstop.
  static AudioPlayer _quietPlayer() => AudioPlayer()..positionUpdater = null;
  final Map<Sfx, DateTime> _lastPlayed = {};
  bool _inGame = false;
  Future<void>? _sessionReady;
  bool _appActive = true;

  /// Whether the app is in front, so music may play (false in the background).
  @visibleForTesting
  bool get inForeground => _appActive;
  int _generation = 0;

  void playMenu() {
    _inGame = false;
    current = null;
    _start();
  }

  int _openGames = 0;

  /// Called when a picture opens; starts a theme. A picture of a special course plays that course's songs
  /// instead of the picked one (PAP-132).
  void enterGame([String? pictureId]) {
    _openGames++;
    _gameCourse = pictureId == null ? null : courseSongs.where((s) => s.playsFor(pictureId)).firstOrNull?.courseId;
    playGame();
  }

  /// Called when a picture closes; back to the menu song once none is open
  /// (a restart replaces the screen, so briefly two are open).
  void leaveGame() {
    _openGames = math.max(0, _openGames - 1);
    if (_openGames == 0) {
      _gameCourse = null;
      playMenu();
    }
  }

  void playGame() {
    _inGame = true;
    final course = _gameCourse;
    current = course != null
        ? nextShuffle(songsOf(course), _lastGameSong, _rng)
        : effectiveChoice ?? nextShuffle(shufflePool, _lastGameSong, _rng);
    _lastGameSong = current;
    _start();
  }

  Future<void> setSfx(bool value) async {
    sfxOn = value;
    notifyListeners();
    await _prefs?.setBool(_sfxKey, value);
  }

  /// Plays a sound effect; very rapid repeats (a fast drag) are thinned out.
  Future<void> play(Sfx sfx) async {
    if (!sfxOn || !_appActive) return;
    final now = DateTime.now();
    final last = _lastPlayed[sfx];
    if (last != null && now.difference(last).inMilliseconds < 45) return;
    _lastPlayed[sfx] = now;
    try {
      final voices = _sfxPlayers[sfx] ??= List.generate(_voices, (_) => _quietPlayer());
      final i = _nextVoice[sfx] = ((_nextVoice[sfx] ?? -1) + 1) % _voices;
      final voice = voices[i];
      // SoundPool never reports that a sound finished, so on Android a voice
      // stays "playing" and ignores every later play. Stopping it first frees
      // it for the next one (PAP-54). Stop, not release, keeps the sound loaded.
      if (!_stopModeSet.contains(voice)) {
        _stopModeSet.add(voice);
        await voice.setReleaseMode(ReleaseMode.stop);
      }
      await voice.stop();
      await voice.play(AssetSource(sfx.asset), volume: sfxVolume, mode: PlayerMode.lowLatency);
    } catch (e) {
      debugPrint('Sound effect failed: $e');
    }
  }

  Future<void> setMuted(bool value) async {
    muted = value;
    notifyListeners();
    await _prefs?.setBool(_mutedKey, value);
    _start();
  }

  /// Picks a song, or null for Random. A locked course, reward or jukebox song can't be picked.
  Future<void> setChoice(Song? value) async {
    if (value == choice || (value != null && !isOpen(value))) return;
    choice = value;
    notifyListeners();
    if (value == null) {
      await _prefs?.remove(_choiceKey);
    } else {
      await _prefs?.setString(_choiceKey, value.id);
    }
    // A special course keeps its own songs whatever is picked.
    if (_inGame && _gameCourse == null) playGame();
  }

  Future<void> _setUpSession() async {
    try {
      final audioSession = await session.AudioSession.instance;
      if (_disposed) return;
      // Listen first: a failed setup must not leave calls unhandled.
      _interruptionSub = audioSession.interruptionEventStream.listen(_onInterruption);
      await audioSession.configure(musicSession);
    } catch (e) {
      debugPrint('Music audio session failed: $e');
    }
  }

  Future<void> _start() async {
    notifyListeners();
    // A newer request may arrive while this one awaits; only the latest plays.
    final generation = ++_generation;
    try {
      await _player.stop();
      if (muted || !_appActive || generation != _generation) return;
      // One theme per level: shuffle picks it when the level starts, and it
      // loops until the level ends or starts over.
      // Once, and never blocking the music: if this fails the music still plays.
      await (_sessionReady ??= _setUpSession());
      if (generation != _generation) return;
      await _player.setAsset('assets/${_inGame ? current!.asset : _menuAsset}');
      if (generation != _generation) return;
      await _player.setLoopMode(ja.LoopMode.one);
      // A newer request (mute, next level) may have come in while this one loaded.
      if (generation != _generation) return;
      _play();
      // The app may have gone to the background while the track loaded.
      if (!_appActive) await _player.pause();
    } catch (e) {
      // Music is a nice-to-have; never let an audio hiccup break the game.
      debugPrint('Music failed: $e');
    }
  }

  /// Half the volume while another app's short sound ducks the music.
  double get _volume => _ducked ? musicVolume / 2 : musicVolume;

  /// Audio calls that nobody waits for: log a failure instead of leaving it
  /// uncaught.
  void _quiet(Future<void> call) => unawaited(call.catchError((Object e) => debugPrint('Music audio call failed: $e')));

  /// Starts the music, unless another app holds the audio: then it starts when
  /// that app lets go (see [InterruptionGate]). No await between the checks and
  /// `play`, so nothing can change in between.
  void _play() {
    if (_interruptions.held) {
      _interruptions.deferPlay();
      return;
    }
    if (!_appActive || muted) return;
    // The channel keeps these in order: the volume is set before play starts.
    _quiet(_player.setVolume(_volume));
    // play() only finishes when playback ends, which a loop never does.
    _quiet(_player.play());
  }

  /// Another app took the audio (a call, a video): pause, and come back when it
  /// ends. A duck (a notification sound) just lowers the volume meanwhile.
  void _onInterruption(session.AudioInterruptionEvent event) {
    if (event.begin) {
      switch (event.type) {
        case session.AudioInterruptionType.duck:
          _ducked = true;
          _quiet(_player.setVolume(_volume));
        case session.AudioInterruptionType.pause:
          _ducked = false;
          _interruptions.begin(wasPlaying: _player.playing);
          if (_player.playing) _quiet(_player.pause());
        case session.AudioInterruptionType.unknown:
          _ducked = false;
          _interruptions.beginUnknown(wasPlaying: _player.playing, ios: defaultTargetPlatform == TargetPlatform.iOS);
          if (_player.playing) _quiet(_player.pause());
      }
    } else {
      switch (event.type) {
        case session.AudioInterruptionType.duck:
          _ducked = false;
          _quiet(_player.setVolume(_volume));
        case session.AudioInterruptionType.pause:
          // A duck can end as a pause (audio_session forgets it on a new focus
          // request), so put the volume back whatever the type.
          _ducked = false;
          _quiet(_player.setVolume(_volume));
          if (_interruptions.end(appActive: _appActive, muted: muted)) _play();
        case session.AudioInterruptionType.unknown:
          _ducked = false;
          _interruptions.clear();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _appActive) return;
    _appActive = active;
    if (active) {
      // An iPhone interruption may end without telling the app: don't wait for it.
      if (defaultTargetPlatform == TargetPlatform.iOS) _interruptions.clear();
      // Pick up where the song left off (pulling down Control Center or a
      // notification shouldn't restart it); start fresh only if it stopped.
      if (_player.processingState == ja.ProcessingState.ready && !_player.playing && !muted) {
        _play();
      } else {
        _start();
      }
    } else {
      _quiet(_player.pause());
    }
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _interruptionSub?.cancel();
    _player.dispose();
    for (final voices in _sfxPlayers.values) {
      for (final p in voices) {
        p.dispose();
      }
    }
    super.dispose();
  }
}

/// Makes the [MusicController] available to the widget tree.
class MusicScope extends InheritedNotifier<MusicController> {
  const MusicScope({super.key, required MusicController music, required super.child}) : super(notifier: music);

  static MusicController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MusicScope>()!.notifier!;

  /// For callbacks that must not subscribe to changes.
  static MusicController read(BuildContext context) => context.getInheritedWidgetOfExactType<MusicScope>()!.notifier!;
}
