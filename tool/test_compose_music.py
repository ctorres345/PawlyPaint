"""Tests for tool/compose_music.py loop processing and tool/check_music_loops.py.

Fast: processes short synthetic loops instead of rendering a song. Run by hand:
  python3 -m unittest tool/test_compose_music.py
"""
import array
import math
import os
import sys
import tempfile
import unittest
import wave

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import check_music_loops  # noqa: E402
import compose_music  # noqa: E402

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


if __name__ == '__main__':
    unittest.main()
