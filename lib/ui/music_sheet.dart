import 'package:flutter/material.dart';

import '../data/courses.dart';
import '../data/rewards.dart';
import '../logic/unlocks.dart';
import '../models/puzzle.dart';
import '../state/cosmetics.dart';
import '../state/music.dart';
import '../state/progress_store.dart';
import 'locked_item_row.dart';
import 'pettable_mochi.dart';
import 'theme/paw_widgets.dart';
import 'theme/tokens.dart';
import 'unlock_ui.dart';

/// Opens the music and sound settings. [courses] is the build's course list (tests pass their own).
void showMusicSheet(BuildContext context, {List<Course>? courses}) {
  final music = MusicScope.read(context);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    // The course songs make the sheet tall: keep it under the status bar and notch.
    useSafeArea: true,
    builder: (_) => MusicScope(music: music, child: _MusicSheet(courses ?? allCourses)),
  );
}

/// The icon of a special course's songs, from its tint (no course id here: this file is in the store build).
IconData _songIcon(CourseTint tint) => switch (tint) {
      CourseTint.green => Icons.grass_rounded,
      CourseTint.purple => Icons.mic_rounded,
      CourseTint.pink => Icons.auto_awesome_rounded,
      _ => Icons.album_rounded,
    };

/// App bar button that opens the music settings.
class MusicButton extends StatelessWidget {
  const MusicButton({super.key, this.sticker = false});

  /// The menu look from the redesign; play screens keep the plain icon until PAP-22.
  final bool sticker;

  @override
  Widget build(BuildContext context) {
    final music = MusicScope.of(context);
    final tooltip = music.muted ? 'Music off' : 'Music and sounds';
    final icon = music.muted ? Icons.music_off_rounded : Icons.music_note_rounded;
    if (sticker) return SquareButton(tooltip: tooltip, icon: icon, onPressed: () => showMusicSheet(context));
    return IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: () => showMusicSheet(context));
  }
}

class _MusicSheet extends StatelessWidget {
  const _MusicSheet(this.courses);

  final List<Course> courses;

  @override
  Widget build(BuildContext context) {
    final music = MusicScope.of(context);
    final t = context.paw;
    // Read once for all locked rows, and only when there is one: a build without course songs needs no progress.
    late final threeStar = ProgressScope.of(context).threeStarPictures;
    final text = Theme.of(context).textTheme;
    Widget header(String label) => Semantics(
          header: true,
          child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.muted)),
        );
    Widget option(Song? theme, IconData icon, String title, String subtitle, {Color? background}) {
      final selected = music.effectiveChoice == theme;
      final fg = selected ? t.onSoft : t.ink;
      return Padding(
        padding: const EdgeInsets.only(bottom: PawSpace.sm),
        child: Semantics(
          selected: selected,
          button: true,
          enabled: !music.muted,
          label: '$title, $subtitle',
          excludeSemantics: true,
          child: Material(
            color: selected ? t.soft : background ?? t.tint,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: selected ? BorderSide(color: t.accent, width: 2) : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: music.muted
                  ? null
                  : () {
                      music.setChoice(theme);
                      // A jukebox song is a cosmetic she earned: picking one counts for Dressed up.
                      if (theme is JukeboxSong && music.isOpen(theme)) {
                        if (ProgressScope.maybeOf(context) case final store? when !store.isReadOnly) {
                          markCosmeticUsed(store);
                        }
                      }
                    },
              child: Opacity(
                opacity: music.muted ? .5 : 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: PawSpace.md, vertical: PawSpace.sm),
                    child: Row(
                      children: [
                        Icon(icon, size: 22, color: fg),
                        const SizedBox(width: PawSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600)),
                              Text(subtitle, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        if (selected) Icon(Icons.check_rounded, size: 22, color: fg),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(PawSpace.lg, 0, PawSpace.lg, PawSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PettableMochi('mochi/music.png', size: 52),
                  const SizedBox(width: PawSpace.md),
                  Expanded(child: Text('Music & sounds', style: text.titleLarge)),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: PawSpace.sm),
              // PAP-19 "Music" board: the theme first, then the volumes, then the switches.
              header('Theme'),
              const SizedBox(height: PawSpace.sm),
              option(null, Icons.shuffle_rounded, 'Random', 'A random song for each picture'),
              for (final m in MusicTheme.values)
                option(
                  m,
                  switch (m) {
                    MusicTheme.chill => Icons.spa_rounded,
                    MusicTheme.fever => Icons.local_fire_department_rounded,
                    MusicTheme.hip => Icons.headphones_rounded,
                  },
                  m.label,
                  m.blurb,
                ),
              // PAP-45: the secret song, a 3-star reward; until then a locked row keeps its name a secret.
              for (final song in rewardSongs)
                if (UnlockTables.rewardById(song.rewardId) case final reward?) ...[
                  const SizedBox(height: PawSpace.sm),
                  header(rewardInfo(reward).name),
                  const SizedBox(height: PawSpace.sm),
                  if (music.isOpen(song))
                    option(song, Icons.nightlight_round, song.label, song.blurb)
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: PawSpace.sm),
                      child: LockedSurface(
                        radius: 16,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: PawSpace.md),
                          child: LockedItemRow.forReward(reward, ProgressScope.of(context).currentUnlocks,
                              name: 'Mystery tune'),
                        ),
                      ),
                    ),
                ],
              // PAP-47: the café jukebox, a song for each course, on the course's tint once every picture is
              // finished; until then one locked row for the course closest to done, so the sheet stays short.
              ..._jukebox(context, music, courses, option, header),
              // PAP-132: each special course's songs, on the course's tint once every picture has 3 stars;
              // until then one locked card per course, so the sheet stays short.
              for (final course in courses)
                if (music.songsOf(course.id) case final songs when songs.isNotEmpty) ...[
                  const SizedBox(height: PawSpace.sm),
                  header('${course.title} songs'),
                  const SizedBox(height: PawSpace.sm),
                  if (music.openCourses.contains(course.id))
                    for (final song in songs)
                      option(song, _songIcon(courseTintOf(course)), song.label, song.blurb,
                          background: t.courseTint(courseTintOf(course)))
                  else
                    _LockedCourse(
                      course: course,
                      songs: songs,
                      done: course.puzzles.where((p) => threeStar.contains(p.id)).length,
                      muted: music.muted,
                    ),
                ],
              const SizedBox(height: PawSpace.sm),
              header('Sound'),
              _VolumeSlider(
                icon: Icons.music_note_rounded,
                label: 'Music',
                value: music.musicVolume,
                enabled: !music.muted,
                onChanged: music.setMusicVolume,
              ),
              _VolumeSlider(
                icon: Icons.volume_up_rounded,
                label: 'Effects',
                value: music.sfxVolume,
                enabled: music.sfxOn,
                onChanged: (v) {
                  music.setSfxVolume(v);
                  music.play(Sfx.place);
                },
              ),
              _SwitchRow(
                icon: Icons.queue_music_rounded,
                label: 'Play music',
                value: !music.muted,
                onChanged: (on) => music.setMuted(!on),
              ),
              _SwitchRow(
                  icon: Icons.graphic_eq_rounded, label: 'Sound effects', value: music.sfxOn, onChanged: music.setSfx),
            ],
          ),
        ),
      ),
    );
  }
}

/// The café jukebox rows: the open songs, then one locked row for the nearest course and how many more there are.
List<Widget> _jukebox(
  BuildContext context,
  MusicController music,
  List<Course> buildCourses,
  Widget Function(Song?, IconData, String, String, {Color? background}) option,
  Widget Function(String) header,
) {
  final courses = [
    for (final c in buildCourses)
      if (jukeboxSongOf(c.id) case final song?) (course: c, song: song),
  ];
  if (courses.isEmpty) return const [];
  final t = context.paw;
  final open = [
    for (final e in courses)
      if (music.isOpen(e.song)) e
  ];
  final locked = [
    for (final e in courses)
      if (!music.isOpen(e.song)) e
  ];
  final finished = ProgressScope.maybeOf(context)?.finishedPictures ?? const <String>{};
  int done(Course c) => c.puzzles.where((p) => finished.contains(p.id)).length;
  // The locked course she is closest to finishing; the first in the list on a tie.
  final next = locked.isEmpty
      ? null
      : locked.reduce(
          (a, b) => done(b.course) * a.course.puzzles.length > done(a.course) * b.course.puzzles.length ? b : a);
  final more = locked.length - 1;
  return [
    const SizedBox(height: PawSpace.sm),
    header('Café jukebox'),
    const SizedBox(height: PawSpace.sm),
    for (final e in open)
      option(e.song, Icons.album_rounded, e.song.label, '${e.course.title} · ${e.song.blurb}',
          background: t.courseTint(courseTintOf(e.course))),
    if (next != null)
      Padding(
        padding: const EdgeInsets.only(bottom: PawSpace.sm),
        child: Opacity(
          opacity: music.muted ? .5 : 1,
          child: LockedSurface(
            radius: 16,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PawSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LockedItemRow(
                    name: '${next.course.title} song',
                    need: next.course.puzzles.length,
                    have: done(next.course),
                    hint: 'Finish every ${next.course.title} picture',
                  ),
                  if (more > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: PawSpace.sm),
                      child: Text(
                        more == 1
                            ? '1 more song: finish its course to hear it'
                            : '$more more songs: finish a course to hear its song',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
  ];
}

/// A special course's songs before the course is mastered: one lock card naming them, and what it needs.
class _LockedCourse extends StatelessWidget {
  const _LockedCourse({required this.course, required this.songs, required this.done, required this.muted});

  final Course course;
  final List<CourseSong> songs;

  /// How many of the course's pictures have 3 stars.
  final int done;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    final names = songs.map((s) => s.label).join(', ');
    final progress = '$done of ${course.puzzles.length}';
    return Padding(
      padding: const EdgeInsets.only(bottom: PawSpace.sm),
      child: Semantics(
        button: true,
        enabled: false,
        label: '${course.title} songs, locked: $names. Get 3 stars on every ${course.title} picture, $progress',
        excludeSemantics: true,
        child: Opacity(
          opacity: muted ? .5 : 1,
          child: LockedSurface(
            radius: 16,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: PawSpace.md, vertical: PawSpace.sm),
                child: Row(
                  children: [
                    Icon(Icons.lock_rounded, size: 22, color: t.muted),
                    const SizedBox(width: PawSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(names, style: TextStyle(color: t.muted, fontSize: 15, fontWeight: FontWeight.w600)),
                          Text('Get 3 stars on every picture · $progress',
                              style: TextStyle(color: t.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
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

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.icon, required this.label, required this.value, required this.onChanged});

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Icon(icon, color: t.ink),
            const SizedBox(width: PawSpace.md),
            Expanded(child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.ink))),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({
    required this.icon,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.paw;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Icon(icon, size: 22, color: enabled ? t.ink : t.muted),
          const SizedBox(width: PawSpace.md),
          SizedBox(
            width: 64,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: enabled ? t.ink : t.muted),
              ),
            ),
          ),
          Expanded(
            child: Slider(
              value: value,
              onChanged: enabled ? onChanged : null,
              label: '${(value * 100).round()}%',
              divisions: 10,
              semanticFormatterCallback: (v) => '$label volume ${(v * 100).round()} percent',
            ),
          ),
        ],
      ),
    );
  }
}
