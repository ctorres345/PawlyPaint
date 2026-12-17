"""Tests for tool/compose_music.py loop processing and tool/check_music_loops.py.

Mostly short synthetic loops. CourseSongsTest renders the 9 course songs once with compose_music.py (about
25 s), checks each loop and, on macOS, compares it with the shipped file. Run by hand:
  python3 -m unittest tool/test_compose_music.py
"""
import array
import hashlib
import math
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import check_music_loops  # noqa: E402
import compose_music  # noqa: E402
import course_music  # noqa: E402
import jukebox_music  # noqa: E402

N = 16000  # half a second at 32 kHz


def _loop(n=N, phase=0.0):
    """One loop period that is not seamless by accident: a DC offset, a sine off its zero crossing
    and a decaying burst in the last 50 ms, so a filter or effect without its wrap jumps at the seam."""
    cycles = 11
    burst_start = n - int(0.05 * compose_music.SR)
    out = []
    for i in range(n):
        v = 0.3 + 0.4 * math.cos(2 * math.pi * cycles * i / n + phase)
        if i >= burst_start:
            k = i - burst_start
            v += 0.5 * math.exp(-k / 300.0) * math.sin(2 * math.pi * 900 * k / compose_music.SR)
        out.append(v)
    return out


def _settled(process, reps, period):
    """Runs a stereo process on the loop repeated `reps` times and returns one later period, by then
    free of start-up effects: what a looping player hears once the song has wrapped a few times."""
    left = _loop() * reps
    right = _loop(phase=1.0) * reps
    process(left, right)
    return left[period * N:(period + 1) * N], right[period * N:(period + 1) * N]


def _once(process):
    left, right = _loop(), _loop(phase=1.0)
    process(left, right)
    return left, right


def _max_diff(a, b):
    return max(abs(x - y) for x, y in zip(a, b))


class LoopWrapTest(unittest.TestCase):
    """Each loop process must give a single period exactly what it gives a period of the repeating loop.
    Without its wrap (filter pre-roll, wrapped tail) the start of the loop differs and the seam clicks."""

    def assertSeamless(self, process, reps, period, tol):
        once = _once(process)
        settled = _settled(process, reps, period)
        for got, want in zip(once, settled):
            self.assertLess(_max_diff(got, want), tol)

    def test_dc_block(self):
        def run(left, right):
            compose_music.dc_block_loop(left)
            compose_music.dc_block_loop(right)
        self.assertSeamless(run, reps=3, period=2, tol=1e-6)

    def test_lowpass(self):
        def run(left, right):
            compose_music.one_pole_lowpass_loop(left, 2000.0)
            compose_music.one_pole_lowpass_loop(right, 2000.0)
        self.assertSeamless(run, reps=3, period=2, tol=1e-6)

    def test_ping_pong_delay(self):
        def run(left, right):
            compose_music.apply_ping_pong_delay(left, right, 1000, feedback=0.22, wet=0.5)
        self.assertSeamless(run, reps=4, period=2, tol=1e-6)

    def test_room_reverb(self):
        def run(left, right):
            compose_music.apply_room_reverb(left, right, wet=0.5)
        self.assertSeamless(run, reps=6, period=4, tol=1e-5)

    def test_notes_wrap_past_the_loop_end(self):
        track = compose_music.Track(bpm=120.0, bars=1)
        n = track.n_samples
        track.mix_mono([1.0] * 100, n - 40, gain=1.0, pan=-1.0)
        self.assertEqual(sum(1 for v in track.left if v), 100)
        self.assertAlmostEqual(track.left[0], 1.0)
        self.assertAlmostEqual(track.left[59], 1.0)
        self.assertEqual(track.left[60], 0.0)


class MasteringTest(unittest.TestCase):
    def test_mastered_loop_passes_the_level_and_seam_check(self):
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, 'loop.wav')
            left = [1.4 * v for v in _loop()]
            right = [1.4 * v for v in _loop(phase=1.0)]
            compose_music.master_and_save_wav(path, left, right, lpf_hz=9400.0)
            result = check_music_loops.measure(path)
        self.assertEqual(check_music_loops.problems(*result), [], result)
        self.assertLess(result[0], -2.9)

    def test_check_catches_a_note_cut_at_the_loop_end(self):
        def master(cut):
            track = compose_music.Track(bpm=120.0, bars=1)
            note = compose_music.voice_rhodes(compose_music.midi_to_freq(60), 1.0)
            start = track.n_samples - 6000
            track.mix_mono(note[:6000] if cut else note, start, gain=0.5)
            with tempfile.TemporaryDirectory() as d:
                path = os.path.join(d, 'loop.wav')
                track.save(path)
                return check_music_loops.problems(*check_music_loops.measure(path))

        self.assertEqual(master(cut=False), [])
        self.assertEqual(len(master(cut=True)), 1)

    def test_check_catches_a_click_in_one_channel(self):
        # Left: a busy channel (local median bend 44) with a seam bend of 156, over 3 x 44, so it fails.
        # Right: a smooth channel (median 0) with a seam bend of 59, under the 64 floor, so it passes.
        # Ranked by bend minus 3 x median alone, the right channel (59) would beat the left (24) and hide the click.
        n = 4000
        left = [round(3000 * math.sin(2 * math.pi * 3 * i / n)) + (11 if i % 2 else -11) for i in range(n)]
        left[0] += 100
        right = [round(3000 * math.sin(2 * math.pi * 3 * i / n + 1)) for i in range(n)]
        right[0] += 30
        pcm = array.array('h', [v for pair in zip(left, right) for v in pair])
        if sys.byteorder != 'little':
            pcm.byteswap()
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, 'click.wav')
            with wave.open(path, 'wb') as w:
                w.setnchannels(2)
                w.setsampwidth(2)
                w.setframerate(compose_music.SR)
                w.writeframes(pcm.tobytes())
            result = check_music_loops.measure(path)
        self.assertEqual(len(check_music_loops.problems(*result)), 1, result)

    def test_check_flags_a_seam_jump_and_full_scale(self):
        self.assertEqual(len(check_music_loops.problems(-3.0, 0, 5000, 100)), 1)
        self.assertEqual(len(check_music_loops.problems(-0.1, 4, 0, 100)), 2)


class CoursePresetTest(unittest.TestCase):
    """PAP-132: the new instrument presets give clean, repeatable notes."""

    VOICES = [
        (course_music.voice_felt_piano, {}),
        (course_music.voice_air_pad, {}),
        (course_music.voice_supersaw, {}),
        (course_music.voice_vocal_lead, {'vowel': 'ah'}),
        (course_music.voice_vocal_lead, {'vowel': 'ee'}),
        (course_music.voice_breathy_lead, {}),
        (course_music.voice_sparkle_pluck, {}),
        (course_music.voice_marimba, {}),
        (course_music.voice_music_box, {}),
        (course_music.voice_soft_guitar, {}),
        (course_music.voice_soft_guitar, {'mute': True}),
        (course_music.voice_brass, {}),
        (course_music.voice_pulse_stab, {}),
    ]

    def test_every_course_voice_is_in_the_list(self):
        voices = {name for name in dir(course_music) if name.startswith('voice_')}
        self.assertEqual(voices, {voice.__name__ for voice, _ in self.VOICES})

    def test_every_voice_is_finite_audible_and_repeatable(self):
        for voice, opts in self.VOICES:
            with self.subTest(voice=voice.__name__, **opts):
                a = voice(compose_music.midi_to_freq(64), 0.3, **opts)
                b = voice(compose_music.midi_to_freq(64), 0.3, **opts)
                self.assertEqual(a, b)
                self.assertTrue(all(math.isfinite(v) for v in a))
                peak = max(abs(v) for v in a)
                self.assertGreater(peak, 0.05)
                self.assertLess(peak, 4.0)
                # Fades out: no click when the note ends.
                self.assertLess(abs(a[-1]), 0.01 * peak + 1e-6)

    def test_vowels_shape_the_lead(self):
        ah = course_music.vowel_table(compose_music.midi_to_freq(67), 'ah')
        ee = course_music.vowel_table(compose_music.midi_to_freq(67), 'ee')
        self.assertGreater(_max_diff(ah, ee), 0.1)

    def test_a_muted_guitar_chop_dies_faster_than_an_open_pluck(self):
        f = compose_music.midi_to_freq(64)
        open_, muted = (course_music.voice_soft_guitar(f, 0.5, mute=m) for m in (False, True))
        late = int(0.25 * compose_music.SR)

        def tail(x):
            return max(abs(v) for v in x[late:late + 400])

        self.assertLess(tail(muted), 0.05 * tail(open_))

    def test_mallets_and_plucks_ring_out_without_sustain(self):
        f = compose_music.midi_to_freq(72)
        for voice in (course_music.voice_marimba, course_music.voice_music_box, course_music.voice_soft_guitar):
            with self.subTest(voice=voice.__name__):
                note = voice(f, 3.0)
                peak = max(abs(v) for v in note)
                self.assertLess(max(abs(v) for v in note[int(2.5 * compose_music.SR):][:2000]), 0.2 * peak)

    def test_drums_are_normalized(self):
        rng = compose_music.random.Random(1)
        drums = {'make_clap': course_music.make_clap(rng), 'make_shaker': course_music.make_shaker(rng),
                 'make_club_kick': course_music.make_club_kick()}
        self.assertEqual(set(drums), {name for name in dir(course_music) if name.startswith('make_')} - {'make_motif'})
        for hit in drums.values():
            self.assertAlmostEqual(max(abs(v) for v in hit), 1.0, delta=0.35)


class CourseMelodyTest(unittest.TestCase):
    """The seeded motif generator that writes the course songs' melodies."""

    def test_chords_parse(self):
        self.assertEqual(course_music.parse_chord('F#m7'), (6, [0, 3, 7, 10]))
        self.assertEqual(course_music.parse_chord('Bbmaj7'), (10, [0, 4, 7, 11]))
        self.assertEqual(course_music.voicing('C', low=60), [60, 64, 67])
        self.assertEqual(course_music.voicing('C', low=60, shift=2), [62, 66, 69])

    def test_strong_beats_land_on_chord_tones_and_stay_in_range(self):
        rng = compose_music.random.Random(3)
        bars = ['C', 'Am', 'F', 'G'] * 2
        notes = course_music.melody(rng, bars, 'ABACABAD', course_music._CHOPPY_RHYTHMS, 0, 'major', 64, 81)
        self.assertTrue(notes)
        for beat, _, midi in notes:
            self.assertTrue(64 <= midi <= 81)
            if beat == int(beat) and int(beat) % 2 == 0:
                bar = int(beat // 4)
                self.assertIn(midi % 12, course_music.chord_pcs(bars[bar]), (beat, midi))

    def test_a_key_change_moves_the_melody(self):
        bars = ['C', 'G'] * 4

        def tune(shift_at):
            rng = compose_music.random.Random(9)
            return course_music.melody(rng, bars, 'ABABABAB', course_music._CHOPPY_RHYTHMS, 0, 'major', 60, 84,
                                       shift_at=shift_at)

        plain, changed = tune(None), tune(lambda b: 2 if b >= 4 else 0)
        first = [n for n in plain if n[0] < 16]
        self.assertEqual(first, [n for n in changed if n[0] < 16])
        self.assertTrue(all((m - 2) % 12 in {0, 2, 4, 5, 7, 9, 11} for b, _, m in changed if b >= 16))

    def test_a_three_four_melody_stays_inside_its_bars(self):
        bars = ['Fmaj7', 'G', 'Am7', 'Csus2'] * 2
        notes = course_music.melody(compose_music.random.Random(5), bars, 'ABACABAC', course_music._HUM_RHYTHMS,
                                    5, 'lydian', 65, 84, beats_per_bar=3)
        self.assertTrue(notes)
        for beat, dur, midi in notes:
            bar = int(beat // 3)
            self.assertLess(bar, len(bars), (beat, midi))
            self.assertLessEqual(beat + dur, (bar + 1) * 3 + 1e-9, (beat, dur))
            if beat - bar * 3 in (0.0, 2.0):
                self.assertIn(midi % 12, course_music.chord_pcs(bars[bar]), (beat, midi))

    def test_the_same_seed_gives_the_same_melody(self):
        def tune(seed):
            return course_music.melody(compose_music.random.Random(seed), ['Dm9', 'G13'] * 2, 'ABAC',
                                       course_music._BREATHY_RHYTHMS, 0, 'major', 67, 81)
        self.assertEqual(tune(1), tune(1))
        self.assertNotEqual(tune(1), tune(2))

    def test_the_hummable_melody_moves_by_small_steps(self):
        bars = ['G', 'C', 'G', 'D'] * 4
        notes = course_music.melody(compose_music.random.Random(3), bars, course_music._HUM_FORM,
                                    course_music._HUM_RHYTHMS, 7, 'major', 67, 86, moves=course_music._HUM_MOVES)
        leaps = [abs(b[2] - a[2]) for a, b in zip(notes, notes[1:])]
        self.assertGreater(len(notes), 40, 'a hummable melody has few rests')
        self.assertLessEqual(sum(1 for d in leaps if d > 5) / len(leaps), 0.2, leaps)


def _decoded(path, tmp, tag):
    """The 16-bit PCM of `path` after an AAC 128 kbps round trip (a .m4a is only decoded), as the README makes it."""
    m4a = path
    if path.endswith('.wav'):
        m4a = os.path.join(tmp, f'{tag}.m4a')
        subprocess.run(['afconvert', '-f', 'm4af', '-d', 'aac', '-b', '128000', path, m4a], check=True)
    out = os.path.join(tmp, f'{tag}.pcm.wav')
    subprocess.run(['afconvert', '-f', 'WAVE', '-d', 'LEI16', m4a, out], check=True)
    with open(out, 'rb') as f:
        return f.read()


class CourseSongsTest(unittest.TestCase):
    def test_nine_songs_three_per_course_with_their_own_seed(self):
        ids = [name for name, _ in course_music.SONGS]
        self.assertEqual(len(ids), 9)
        self.assertEqual(len(set(ids)), 9)
        self.assertEqual([n for n, _ in compose_music.all_songs()],
                         ['menu', 'chill', 'fever', 'hip', 'moonlight-purr'] + ids
                         + [n for n, _ in jukebox_music.SONGS])

    @classmethod
    def setUpClass(cls):
        cls._dir = tempfile.TemporaryDirectory()
        cls.renders = cls._dir.name
        ids = [name for name, _ in course_music.SONGS]
        subprocess.run([sys.executable, '-B', os.path.join(HERE, 'compose_music.py'), cls.renders, *ids],
                       check=True, stdout=subprocess.DEVNULL)

    @classmethod
    def tearDownClass(cls):
        cls._dir.cleanup()

    def test_every_song_is_a_passing_loop(self):
        for name, _ in course_music.SONGS:
            with self.subTest(song=name):
                result = check_music_loops.measure(os.path.join(self.renders, name + '.wav'))
                self.assertEqual(check_music_loops.problems(*result), [], result)

    KEPT_M4A_SHA256 = {
        'skyline-encore': '69accfeccf87fcb99d5226ebf39cc71bf6da50ceee38c9b80b4ba30d2a3a65fd',
        'sneaker-club': '9753049b598232fd003b966fc208907e5c104ad8a01cede87ab66d0c6872c1cf',
        'sugar-bounce': 'b9585804a194be8417755fa3aa04b941ef23d109d43baad9e9abc7eaf71f8c6b',
    }

    def test_the_kept_song_files_are_the_ones_pap_132_shipped(self):
        music = os.path.join(os.path.dirname(HERE), 'assets', 'sideload', 'music')
        for name, digest in self.KEPT_M4A_SHA256.items():
            with open(os.path.join(music, name + '.m4a'), 'rb') as f:
                self.assertEqual(hashlib.sha256(f.read()).hexdigest(), digest, name)

    @unittest.skipUnless(sys.platform == 'darwin' and shutil.which('afconvert'),
                         'the assets were rendered with macOS libm and encoded with macOS afconvert')
    def test_every_shipped_song_is_the_render_of_its_code(self):
        music = os.path.join(os.path.dirname(HERE), 'assets', 'sideload', 'music')
        for name, _ in course_music.SONGS:
            with self.subTest(song=name), tempfile.TemporaryDirectory() as d:
                rendered = _decoded(os.path.join(self.renders, name + '.wav'), d, 'render')
                self.assertEqual(rendered, _decoded(os.path.join(music, name + '.m4a'), d, 'ship'))

class SecretSongTest(unittest.TestCase):
    """The secret song (PAP-45), a 3-star reward the app plays from assets/music/."""

    @classmethod
    def setUpClass(cls):
        cls._dir = tempfile.TemporaryDirectory()
        cls.wav = os.path.join(cls._dir.name, 'moonlight-purr.wav')
        subprocess.run([sys.executable, '-B', os.path.join(HERE, 'compose_music.py'), cls._dir.name, 'moonlight-purr'],
                       check=True, stdout=subprocess.DEVNULL)

    @classmethod
    def tearDownClass(cls):
        cls._dir.cleanup()

    def test_it_is_not_rendered_by_default(self):
        self.assertNotIn('moonlight-purr', [n for n, _ in compose_music.SONGS])

    def test_it_is_a_passing_loop(self):
        result = check_music_loops.measure(self.wav)
        self.assertEqual(check_music_loops.problems(*result), [], result)

    @unittest.skipUnless(sys.platform == 'darwin' and shutil.which('afconvert'),
                         'the asset was rendered with macOS libm and encoded with macOS afconvert')
    def test_the_shipped_file_is_the_render_of_its_code(self):
        shipped = os.path.join(os.path.dirname(HERE), 'assets', 'music', 'moonlight-purr.m4a')
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(_decoded(self.wav, d, 'render'), _decoded(shipped, d, 'ship'))


class JukeboxSongsTest(unittest.TestCase):
    """The café jukebox (PAP-47): one loop per shared course, played from assets/music/."""

    @classmethod
    def setUpClass(cls):
        cls._dir = tempfile.TemporaryDirectory()
        ids = [name for name, _ in jukebox_music.SONGS]
        subprocess.run([sys.executable, '-B', os.path.join(HERE, 'compose_music.py'), cls._dir.name, *ids],
                       check=True, stdout=subprocess.DEVNULL)

    @classmethod
    def tearDownClass(cls):
        cls._dir.cleanup()

    def test_eleven_songs_with_their_own_ids(self):
        ids = [name for name, _ in jukebox_music.SONGS]
        self.assertEqual(len(ids), 11)
        self.assertEqual(len(set(ids)), 11)
        others = [n for n, _ in compose_music.SONGS + compose_music.SECRET_SONGS + course_music.SONGS]
        self.assertFalse(set(ids) & set(others))

    def test_they_are_not_rendered_by_default(self):
        self.assertFalse({n for n, _ in jukebox_music.SONGS} & {n for n, _ in compose_music.SONGS})

    def test_every_song_is_a_passing_loop(self):
        for name, _ in jukebox_music.SONGS:
            with self.subTest(song=name):
                result = check_music_loops.measure(os.path.join(self._dir.name, name + '.wav'))
                self.assertEqual(check_music_loops.problems(*result), [], result)

    @unittest.skipUnless(sys.platform == 'darwin' and shutil.which('afconvert'),
                         'the assets were rendered with macOS libm and encoded with macOS afconvert')
    def test_every_shipped_song_is_the_render_of_its_code(self):
        music = os.path.join(os.path.dirname(HERE), 'assets', 'music')
        for name, _ in jukebox_music.SONGS:
            with self.subTest(song=name), tempfile.TemporaryDirectory() as d:
                rendered = _decoded(os.path.join(self._dir.name, name + '.wav'), d, 'render')
                self.assertEqual(rendered, _decoded(os.path.join(music, name + '.m4a'), d, 'ship'))


if __name__ == '__main__':
    unittest.main()
