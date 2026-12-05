"""Checks rendered music loops before they are converted to .m4a: level, clipping and the loop seam.

Usage:
    python3 tool/check_music_loops.py <wav-dir>

Prints one line per WAV and exits 1 if any loop peaks above -2.9 dBFS, has a sample at full scale,
or clicks at the seam. The seam measure is the second difference across the loop point (how far the
first sample misses the line through the last two), compared with the median second difference in the
SEAM_WINDOW samples on each side. A loop without its wrap scores 5 to 100 times that local median on
the real songs (bends of 113 to 1637); a wrapped one stays under 2 (bends of 36 or less).
"""
import array
import glob
import math
import os
import statistics
import sys
import wave

PEAK_LIMIT_DB = -2.9
FULL_SCALE = 32760
SEAM_FACTOR = 3.0
SEAM_WINDOW = 512
SEAM_MIN_BEND = 64  # about -54 dBFS: smaller kinks are inaudible, even when a near-pure tone makes the local median tiny


def measure(path):
    """Returns peak dBFS, full-scale sample count, the seam bend and the median bend around it, taken from
    the channel where the seam stands out most, of a 16-bit stereo WAV."""
    with wave.open(path, 'rb') as w:
        if w.getnchannels() != 2 or w.getsampwidth() != 2:
            raise SystemExit(f'{path}: expected 16-bit stereo, got {w.getsampwidth() * 8}-bit '
                             f'with {w.getnchannels()} channel(s)')
        frames = w.getnframes()
        samples = array.array('h', w.readframes(frames))
    if sys.byteorder != 'little':
        samples.byteswap()
    peak = max((abs(x) for x in samples), default=0)
    peak_db = 20 * math.log10(peak / 32768) if peak else float('-inf')
    clipped = sum(1 for x in samples if abs(x) >= FULL_SCALE)
    seams = [_seam_bend(ch) for ch in (samples[0::2], samples[1::2])]
    seam, median = max(seams, key=lambda s: s[0] - _seam_limit(s[1]))
    return peak_db, clipped, seam, median


def _seam_bend(ch):
    """Returns the bend across the loop point of one channel and the median bend around it."""
    n = len(ch)
    if n < 2 * SEAM_WINDOW + 2:
        raise SystemExit(f'loop of {n} samples is too short to check its seam')

    def bend(i):
        return abs(ch[(i + 1) % n] - 2 * ch[i % n] + ch[(i - 1) % n])

    here = max(bend(n - 1), bend(0))
    around = statistics.median(
        [bend(i) for i in range(n - SEAM_WINDOW, n - 1)] + [bend(i) for i in range(1, SEAM_WINDOW)])
    return here, around


def _seam_limit(median):
    return max(SEAM_FACTOR * median, SEAM_MIN_BEND)


def problems(peak_db, clipped, seam, median):
    """Returns the list of reasons a loop fails the check, empty when it passes."""
    out = []
    if peak_db > PEAK_LIMIT_DB:
        out.append(f'peak {peak_db:.1f} dBFS')
    if clipped:
        out.append(f'{clipped} samples at full scale')
    if seam > _seam_limit(median):
        out.append(f'seam bend {seam} vs local median {median}')
    return out


def main(argv):
    if len(argv) != 2:
        raise SystemExit('usage: check_music_loops.py <wav-dir>')
    paths = sorted(glob.glob(os.path.join(argv[1], '*.wav')))
    if not paths:
        raise SystemExit(f'no .wav files in {argv[1]}')
    failed = False
    for path in paths:
        result = measure(path)
        bad = problems(*result)
        failed = failed or bool(bad)
        peak_db, clipped, seam, median = result
        status = 'FAIL ' + '; '.join(bad) if bad else 'ok'
        print(f'{os.path.basename(path)}: peak {peak_db:.1f} dBFS, clipped {clipped}, seam bend {seam} '
              f'(local median {median}) {status}')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
