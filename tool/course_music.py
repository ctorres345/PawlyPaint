"""The special courses' soundtracks (PAP-132, second pass PAP-135): 3 style-tribute loops each for Blocky World,
Virtual Stage and the K-pop course, composed from scratch with compose_music.py's synth and mastering.

Each song borrows only a genre's style: tempo, chord progression, instruments, groove and structure. Its melody
comes from a seeded motif generator (make_motif and realize), not from any real song, so a melody that ever comes
too close to a real one is fixed by a new seed. Fixed seeds: a re-run gives identical files.

Presets: felt piano, airy pad, supersaw, voice-like formant leads (choppy, breathy, sweet), sparkle pluck,
marimba, music box, soft and muted guitar, synth brass, pulse stab, club kick, clap and shaker.

Rendered through compose_music.py:
    python3 tool/compose_music.py <out-dir> meadow-hop cozy-cabin ...
"""

import math
import os
import random

import compose_music as cm
from compose_music import SR, Track, get_named_table, render_wavetable_note, build_wavetable, _max_safe_harmonic

_TABLES = {}

# ---------------------------------------------------------------------------------------------------------------
# Wavetables


def _table(key, make):
    if key not in _TABLES:
        _TABLES[key] = make()
    return _TABLES[key]


def felt_tables(freq):
    """A felt piano: a round body and a short hammer of upper partials."""
    k_body = _max_safe_harmonic(freq, 3000.0, hard_cap=7)
    k_hammer = _max_safe_harmonic(freq, 5200.0, hard_cap=9)
    body_amps = [1.0, 0.36, 0.15, 0.07, 0.035, 0.018, 0.009]
    body = _table(('felt_body', k_body), lambda: build_wavetable(
        [(k, body_amps[k - 1], 0.0) for k in range(1, k_body + 1)]))
    raw = [(2, 0.55, 0.1), (3, 0.42, 0.3), (4, 0.30, 0.0), (5, 0.22, 0.6), (6, 0.15, 0.2), (8, 0.08, 0.4),
           (9, 0.05, 0.0)]
    hammer = _table(('felt_hammer', k_hammer), lambda: build_wavetable(
        [(k, a, p) for k, a, p in raw if k <= k_hammer] or [(1, 1.0, 0.0)]))
    return body, hammer


def saw_table(freq, cutoff_hz=5200.0):
    """A bandlimited sawtooth with its top rolled off, so a stack of them stays smooth on a phone speaker."""
    k_max = _max_safe_harmonic(freq, cutoff_hz, hard_cap=40)

    def make():
        hs = []
        for k in range(1, k_max + 1):
            roll = 1.0 / (1.0 + (k * freq / cutoff_hz) ** 4)
            hs.append((k, roll / k, 0.0))
        return build_wavetable(hs)

    return _table(('saw', k_max, int(cutoff_hz)), make)


# Vowel formants (Hz, relative gain, width): a lead shaped by these sounds like a sung vowel, with no words.
VOWELS = {
    'ah': [(730.0, 1.0, 110.0), (1090.0, 0.55, 140.0), (2440.0, 0.22, 220.0)],
    'ee': [(300.0, 0.8, 90.0), (2300.0, 0.50, 200.0), (3000.0, 0.28, 260.0)],
    'oo': [(320.0, 1.0, 90.0), (880.0, 0.40, 120.0), (2250.0, 0.10, 220.0)],
    'eh': [(530.0, 1.0, 100.0), (1840.0, 0.50, 180.0), (2480.0, 0.25, 220.0)],
}


def vowel_table(freq, vowel):
    """A harmonic table whose partials follow the vowel's formants at this pitch."""
    k_max = _max_safe_harmonic(freq, 4200.0, hard_cap=30)
    key = ('vowel', vowel, k_max, round(freq, 1))

    def make():
        hs = []
        for k in range(1, k_max + 1):
            f = k * freq
            shape = 0.35
            for fc, g, w in VOWELS[vowel]:
                shape += 2.4 * g * math.exp(-0.5 * ((f - fc) / w) ** 2)
            hs.append((k, shape / (k ** 0.9), 0.0))
        return build_wavetable(hs)

    return _table(key, make)


def pluck_table(freq):
    k_max = _max_safe_harmonic(freq, 6000.0, hard_cap=16)
    return _table(('pluck', k_max), lambda: build_wavetable(
        [(k, 1.0 / (k ** 1.15), 0.21 * k) for k in range(1, k_max + 1)]))


def air_pad_table(freq):
    k_max = _max_safe_harmonic(freq, 3400.0, hard_cap=8)
    amps = [1.0, 0.45, 0.30, 0.16, 0.10, 0.06, 0.035, 0.02]
    return _table(('air_pad', k_max), lambda: build_wavetable(
        [(k, amps[k - 1], 0.0) for k in range(1, k_max + 1)]))


# ---------------------------------------------------------------------------------------------------------------
# Voices: (freq, dur_sec, **options) -> mono list, the same shape as compose_music's voices


def voice_felt_piano(freq, dur_sec, soft=1.0):
    """Muted felt piano: quick soft hammer, long natural decay, almost no sustain."""
    body, hammer = felt_tables(freq)
    decay = 2.1 - min(1.2, max(0.0, (freq - 200.0) / 900.0))
    return render_wavetable_note(
        freq, dur_sec, body_table=body, bright_table=hammer,
        bright_mix=0.30 * soft, bright_tau=0.028, attack_sec=0.005, decay_tau=decay, sustain=0.04,
        release_sec=0.55, detune_cents=1.6,
    )


def voice_air_pad(freq, dur_sec, attack=0.9):
    """Airy, wide, slow pad: brighter and more detuned than compose_music's lullaby pad."""
    return render_wavetable_note(
        freq, dur_sec, body_table=air_pad_table(freq), attack_sec=attack, decay_tau=2.6, sustain=0.82,
        release_sec=1.1, detune_cents=13.0, vib_rate=0.35, vib_depth_cents=4.0, vib_delay_sec=0.0,
    )


def voice_supersaw(freq, dur_sec, cutoff_hz=4600.0, release_sec=0.12):
    """Bright supersaw chord voice: three detuned pairs of saws summed."""
    table = saw_table(freq, cutoff_hz)
    out = None
    for cents, weight in ((5.0, 0.42), (13.0, 0.33), (24.0, 0.25)):
        part = render_wavetable_note(
            freq, dur_sec, body_table=table, attack_sec=0.008, decay_tau=0.9, sustain=0.72,
            release_sec=release_sec, detune_cents=cents,
        )
        if out is None:
            out = [v * weight for v in part]
        else:
            for i, v in enumerate(part):
                out[i] += v * weight
    return out


def voice_vocal_lead(freq, dur_sec, vowel='ah', gate=0.72, vib_cents=14.0):
    """Choppy, voice-like synth lead: a formant table, quick attack and a short gate."""
    return render_wavetable_note(
        freq, max(0.04, dur_sec * gate), body_table=vowel_table(freq, vowel), attack_sec=0.006, decay_tau=0.35,
        sustain=0.70, release_sec=0.045, detune_cents=4.0, vib_rate=5.8, vib_depth_cents=vib_cents,
        vib_delay_sec=0.09,
    )


def voice_breathy_lead(freq, dur_sec, vowel='oo'):
    """Soft, breathy voice-like lead: slow attack, gentle vibrato and a little filtered breath."""
    out = render_wavetable_note(
        freq, dur_sec, body_table=vowel_table(freq, vowel), attack_sec=0.045, decay_tau=0.9, sustain=0.75,
        release_sec=0.16, detune_cents=3.0, vib_rate=5.0, vib_depth_cents=10.0, vib_delay_sec=0.16,
    )
    rng = random.Random(int(freq * 100) * 7919 + len(out))
    lp = 0.0
    a = (2 * math.pi * 2600.0 / SR) / (1.0 + 2 * math.pi * 2600.0 / SR)
    n_att = int(0.06 * SR)
    for i in range(len(out)):
        lp += a * (rng.uniform(-1.0, 1.0) - lp)
        env = min(1.0, i / n_att) * (1.0 - i / len(out))
        out[i] += 0.10 * lp * env
    return out


def voice_sparkle_pluck(freq, dur_sec):
    """Bright plucked synth: a glassy partial stack with a fast decay."""
    return render_wavetable_note(
        freq, dur_sec, body_table=pluck_table(freq), bright_table=get_named_table('rhodes_tine', freq),
        bright_mix=0.35, bright_tau=0.03, attack_sec=0.003, decay_tau=0.16, sustain=0.0, release_sec=0.12,
        detune_cents=6.0,
    )


def _partials(key, freq, max_hz, cap, raw):
    """A cached table of the (harmonic, amp, phase) partials in `raw` that fit under `max_hz` at this pitch."""
    k_max = _max_safe_harmonic(freq, max_hz, hard_cap=cap)
    return _table((key, k_max), lambda: build_wavetable([p for p in raw if p[0] <= k_max] or [(1, 1.0, 0.0)]))


def voice_marimba(freq, dur_sec):
    """Marimba: a round fundamental with the bar's tuned 4th partial, and a quick wooden knock."""
    body = _partials('marimba_body', freq, 7000.0, 4, [(1, 1.0, 0.0), (4, 0.10, 0.0)])
    knock = _partials('marimba_knock', freq, 9000.0, 10, [(3, 0.25, 0.0), (4, 0.70, 0.2), (10, 0.30, 0.5)])
    decay = 0.62 - min(0.40, max(0.0, (freq - 200.0) / 1800.0))
    return render_wavetable_note(
        freq, dur_sec, body_table=body, bright_table=knock, bright_mix=0.55, bright_tau=0.016,
        attack_sec=0.002, decay_tau=decay, sustain=0.0, release_sec=0.20,
    )


def voice_music_box(freq, dur_sec):
    """Music box: a pure tine with a glassy ring of high partials that fades first."""
    body = _partials('box_body', freq, 8000.0, 3, [(1, 1.0, 0.0), (2, 0.10, 0.0), (3, 0.06, 0.0)])
    ring = _partials('box_ring', freq, 9500.0, 11, [(5, 0.45, 0.3), (8, 0.25, 0.0), (11, 0.12, 0.6)])
    return render_wavetable_note(
        freq, dur_sec, body_table=body, bright_table=ring, bright_mix=0.55, bright_tau=0.06,
        attack_sec=0.002, decay_tau=1.1, sustain=0.0, release_sec=0.35, detune_cents=1.2,
    )


def voice_soft_guitar(freq, dur_sec, mute=False):
    """Soft plucked nylon guitar; `mute` gives the short palm-muted chop of a funk rhythm guitar."""
    body = _partials('guitar_body', freq, 3800.0, 14, [(k, 1.0 / (k ** 1.5), 0.3 * k) for k in range(1, 15)])
    pick = _partials('guitar_pick', freq, 6000.0, 8, [(k, 1.0 / k, 0.0) for k in range(2, 9)])
    decay = 0.07 if mute else 1.0 - min(0.5, max(0.0, (freq - 150.0) / 1200.0))
    return render_wavetable_note(
        freq, dur_sec, body_table=body, bright_table=pick, bright_mix=0.45, bright_tau=0.015 if mute else 0.03,
        attack_sec=0.003, decay_tau=decay, sustain=0.0, release_sec=0.06 if mute else 0.25, detune_cents=2.0,
    )


def voice_brass(freq, dur_sec):
    """Synth brass stab: a darker saw with a soft swell and a little late vibrato."""
    return render_wavetable_note(
        freq, dur_sec, body_table=saw_table(freq, 2600.0), attack_sec=0.025, decay_tau=0.35, sustain=0.55,
        release_sec=0.08, detune_cents=6.0, vib_rate=5.5, vib_depth_cents=6.0, vib_delay_sec=0.12,
    )


def voice_pulse_stab(freq, dur_sec, duty=0.30):
    """Short electro-pop chord stab from a pulse wave."""
    return render_wavetable_note(
        freq, dur_sec, body_table=cm.get_pulse_table(duty, freq, cutoff_hz=3600.0), attack_sec=0.004,
        decay_tau=0.18, sustain=0.30, release_sec=0.06, detune_cents=8.0,
    )


# ---------------------------------------------------------------------------------------------------------------
# Drums


def make_club_kick():
    """Punchy club kick: a fast pitch sweep with a click."""
    return cm.make_kick(start_hz=170.0, end_hz=50.0, dur_sec=0.20, punch=0.30)


def make_clap(rng, lp_hz=5200.0):
    """Clap: three quick noise bursts and a short tail."""
    n = int(0.22 * SR)
    out = [0.0] * n
    for k, start_ms in enumerate((0.0, 9.0, 19.0)):
        burst = cm._filtered_noise_burst(rng, 0.20 if k == 2 else 0.03, 0.002, 0.050 if k == 2 else 0.008,
                                         900.0, lp_hz)
        s = int(start_ms * SR / 1000.0)
        for i, v in enumerate(burst):
            if s + i < n:
                out[s + i] += v * (1.0 if k == 2 else 0.7)
    peak = max(abs(v) for v in out)
    return [v / peak for v in out]


def make_shaker(rng):
    """Soft shaker: a short, high, airy noise grain."""
    return cm._filtered_noise_burst(rng, 0.07, 0.012, 0.025, 5000.0, 9500.0)


# ---------------------------------------------------------------------------------------------------------------
# Harmony and the seeded melody generator

MODES = {
    'major': [0, 2, 4, 5, 7, 9, 11],
    'minor': [0, 2, 3, 5, 7, 8, 10],
    'dorian': [0, 2, 3, 5, 7, 9, 10],
    'lydian': [0, 2, 4, 6, 7, 9, 11],
}

_QUALITIES = {
    '': [0, 4, 7], 'm': [0, 3, 7], '7': [0, 4, 7, 10], 'maj7': [0, 4, 7, 11], 'm7': [0, 3, 7, 10],
    '9': [0, 4, 7, 10, 14], 'maj9': [0, 4, 7, 11, 14], 'm9': [0, 3, 7, 10, 14], 'add9': [0, 4, 7, 14],
    'madd9': [0, 3, 7, 14], 'sus2': [0, 2, 7], 'sus4': [0, 5, 7], '6': [0, 4, 7, 9], 'm11': [0, 3, 7, 10, 17],
    'maj7#11': [0, 4, 7, 11, 18], '13': [0, 4, 10, 14, 21],
}

_PCS = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def parse_chord(symbol):
    """'F#m7' -> (6, [0, 3, 7, 10])."""
    root = _PCS[symbol[0]]
    rest = symbol[1:]
    if rest[:1] == '#':
        root, rest = root + 1, rest[1:]
    elif rest[:1] == 'b':
        root, rest = root - 1, rest[1:]
    return root % 12, _QUALITIES[rest]


def voicing(symbol, low=55, shift=0):
    """Close voicing of a chord with its root at or above MIDI `low`, transposed by `shift` semitones."""
    root, ints = parse_chord(symbol)
    root = (root + shift) % 12
    base = low + ((root - low) % 12)
    return [base + i for i in ints]


def chord_pcs(symbol, shift=0):
    root, ints = parse_chord(symbol)
    return {(root + shift + i) % 12 for i in ints}


def bass_midi(symbol, low=33, shift=0):
    root, _ = parse_chord(symbol)
    root = (root + shift) % 12
    return low + ((root - low) % 12)


def make_motif(rng, rhythm, span=4, moves=(-2, -1, -1, 0, 1, 1, 2)):
    """A bar-long motif: the rhythm with a scale-step contour drawn from the seeded rng."""
    out, cur = [], 0
    for k, (off, dur) in enumerate(rhythm):
        if k:
            cur = max(-span, min(span, cur + rng.choice(moves)))
        out.append((off, dur, cur))
    return out


def realize(motif, chord, key_pc, mode, anchor, lo, hi, shift=0, offset=0):
    """Pitches for a motif over one chord: start on the chord tone nearest `anchor`, walk the scale by the
    motif's steps (plus `offset`), and land strong beats on chord tones. `shift` transposes key and chord."""
    scale = {(key_pc + shift + i) % 12 for i in MODES[mode]}
    pcs = chord_pcs(chord, shift)
    pool = [m for m in range(lo, hi + 1) if m % 12 in scale]
    tones = [m for m in pool if m % 12 in pcs]
    start = min(tones, key=lambda m: (abs(m - anchor), m))
    i0 = pool.index(start)
    notes = []
    for off, dur, step in motif:
        m = pool[max(0, min(len(pool) - 1, i0 + step + offset))]
        if off == int(off) and int(off) % 2 == 0 and m % 12 not in pcs:
            m = min(tones, key=lambda t: (abs(t - m), t))
        notes.append((off, dur, m))
    return notes


def melody(rng, bars, form, rhythms, key_pc, mode, lo, hi, shift_at=None, start=None, beats_per_bar=4,
           moves=(-2, -1, -1, 0, 1, 1, 2)):
    """A melody over `bars` (one chord symbol per bar) following `form` (one letter per bar, '-' rests).
    Each letter gets one motif and one rhythm; a repeat lands on its new chord, so phrases come back as
    sequences. `shift_at(bar)` gives the key change in semitones. Rhythms are written in 4/4: in a shorter
    bar, notes past its end are dropped and the last one is cut at the bar line, so every note stays over
    its own chord. Returns [(beat, dur_beats, midi)]."""
    motifs = {}
    out = []
    anchor = start if start is not None else (lo + hi) // 2
    for b, (chord, letter) in enumerate(zip(bars, form)):
        if letter == '-':
            continue
        if letter not in motifs:
            motifs[letter] = make_motif(rng, rng.choice(rhythms), moves=moves)
        shift = shift_at(b) if shift_at else 0
        offset = 1 if letter.isupper() and form[:b].count(letter) % 2 == 1 else 0
        notes = realize(motifs[letter], chord, key_pc, mode, anchor, lo, hi, shift=shift, offset=offset)
        notes = [(off, min(dur, beats_per_bar - off), m) for off, dur, m in notes if off < beats_per_bar]
        for off, dur, m in notes:
            out.append((bar_beats(b, beats_per_bar) + off, dur, m))
        anchor = notes[-1][2]
    return out


def bar_beats(bar, beats_per_bar=4):
    return bar * float(beats_per_bar)


# ---------------------------------------------------------------------------------------------------------------
# Virtual Stage (skyline-encore): in the style of fast synth-pop vocal-synth songs. Supersaw chords, a choppy
# voice-like lead, four-on-the-floor drums and a surprise key change.

_CHOPPY_RHYTHMS = [
    [(0.0, 0.5), (0.5, 0.25), (0.75, 0.25), (1.0, 0.5), (1.5, 0.5), (2.0, 0.5), (2.5, 0.5), (3.0, 1.0)],
    [(0.0, 0.25), (0.25, 0.25), (0.5, 0.5), (1.0, 0.25), (1.25, 0.25), (1.5, 0.5), (2.5, 0.5), (3.0, 0.5),
     (3.5, 0.5)],
    [(0.0, 0.75), (0.75, 0.75), (1.5, 0.5), (2.0, 0.25), (2.25, 0.25), (2.5, 0.25), (2.75, 0.25), (3.0, 1.0)],
    [(0.5, 0.5), (1.0, 0.5), (1.5, 0.25), (1.75, 0.25), (2.0, 1.0), (3.0, 0.5), (3.5, 0.5)],
]


def _stage(out_dir, name, seed, bpm, key, mode, bars, form, change_bar, change, vowel, lo, hi):
    track = Track(bpm=bpm, bars=len(bars), seed=seed)
    rng = random.Random(seed)

    def shift_at(b):
        return change if b >= change_bar else 0

    kick = make_club_kick()
    clap = make_clap(track.rng)
    hat = cm.make_hihat(track.rng, dur_sec=0.035, lp_hz=8200.0)
    open_hat = cm.make_hihat(track.rng, dur_sec=0.12, lp_hz=8000.0)
    for b, chord in enumerate(bars):
        s = b * 4.0
        sh = shift_at(b)
        pre_change = b == change_bar - 1
        saw = voicing(chord, low=57, shift=sh)
        # Supersaw stabs on the off-beats, held through the bar before the key change.
        if pre_change:
            track.add_chord(voice_supersaw, saw, s, 3.6, gain=0.060, strum_sec=0.0, pan_spread=0.8)
        else:
            for off in (0.0, 1.5, 2.5, 3.5):
                track.add_chord(voice_supersaw, saw, s + off, 0.42, gain=0.052, strum_sec=0.0, pan_spread=0.8)
        root = bass_midi(chord, low=33, shift=sh)
        for k in range(8):
            if pre_change and k >= 6:
                continue
            track.add_note(cm.voice_warm_bass, root + (12 if k % 2 else 0), s + k * 0.5, 0.40,
                           gain=0.21 if k % 2 == 0 else 0.15, style='pop')
        for q in range(4):
            if not (pre_change and q == 3):
                track.add_hit(kick, s + q, gain=0.30)
            track.add_hit(open_hat if q % 2 else hat, s + q + 0.5, gain=0.06 if q % 2 else 0.05, pan=0.2)
            track.add_hit(hat, s + q + 0.25, gain=0.03, pan=-0.2)
            track.add_hit(hat, s + q + 0.75, gain=0.03, pan=-0.2)
        track.add_hit(clap, s + 1.0, gain=0.15, pan=-0.05)
        track.add_hit(clap, s + 3.0, gain=0.16, pan=-0.05)
        if pre_change:
            for k in range(8):
                track.add_hit(clap, s + 2.0 + k * 0.25, gain=0.05 + 0.012 * k)
    for beat, dur, m in melody(rng, bars, form, _CHOPPY_RHYTHMS, key, mode, lo, hi, shift_at=shift_at):
        track.add_note(voice_vocal_lead, m, beat, dur, gain=0.150, pan=0.0, vowel=vowel)
        track.add_note(voice_vocal_lead, m + 12, beat, dur, gain=0.035, pan=0.25, vowel='ee')
    track.add_delay(delay_beats=0.75, feedback=0.22, wet=0.08, damp=0.45)
    track.add_reverb(feedback=0.72, damp=0.40, wet=0.18)
    return track.save(os.path.join(out_dir, name + '.wav'), lpf_hz=9800.0)


def skyline_encore(out_dir):
    """Skyline Encore. E minor, 168 BPM, 24 bars (34.3 s), up a semitone from bar 17.
    C | D | Bm | Em (x2), Am | D | G | B7, C | D | Bm | Em (x2), then the change over the same loop.
    The fastest of the three, 'ee' lead."""
    bars = ['C', 'D', 'Bm', 'Em', 'C', 'D', 'Bm', 'Em', 'Am', 'D', 'G', 'B7',
            'C', 'D', 'Bm', 'Em', 'C', 'D', 'Bm', 'Em', 'C', 'D', 'Bm', 'Em']
    return _stage(out_dir, 'skyline-encore', 6303, 168.0, 4, 'minor', bars, 'ABCDABCEFGHIABCDABCEABCE', 16, 1,
                  'ee', 64, 81)


# ---------------------------------------------------------------------------------------------------------------
# K-pop course: girl-group styles (summer-snap is in the second pass below).

_BREATHY_RHYTHMS = [
    [(0.5, 0.5), (1.0, 0.5), (1.75, 0.75), (2.5, 1.0), (3.5, 0.5)],
    [(0.0, 0.75), (0.75, 0.75), (1.5, 1.0), (3.0, 0.5), (3.5, 0.5)],
    [(0.5, 1.0), (1.5, 0.5), (2.0, 0.5), (2.75, 1.25)],
    [(0.0, 0.5), (0.5, 0.5), (1.0, 1.5), (3.0, 1.0)],
]

# Jersey club kick: sixteenths 0, 4, 8, 11 and 14 of every bar, the bouncing run at the end.
_JERSEY_KICKS = (0.0, 1.0, 2.0, 2.75, 3.5)


def sneaker_club(out_dir):
    """Sneaker Club. Jersey and Baltimore club drums under light 2000s R&B chords. C major, 136 BPM, 16 bars
    (28.2 s). Dm9 | G13 | Cmaj9 | Am9, then Fmaj9 | Em7 | Dm9 | G13 for the second half.
    Bouncing club kick run, claps on 2 and 4, off-beat hats, airy pad, Rhodes chords, a soft breathy 'oo' lead."""
    seed = 7101
    track = Track(bpm=136.0, bars=16, seed=seed)
    rng = random.Random(seed)
    first = ['Dm9', 'G13', 'Cmaj9', 'Am9']
    second = ['Fmaj9', 'Em7', 'Dm9', 'G13']
    bars = first * 2 + second + first
    kick = make_club_kick()
    clap = make_clap(track.rng)
    hat = cm.make_hihat(track.rng, dur_sec=0.03, lp_hz=8000.0)
    for b, chord in enumerate(bars):
        s = b * 4.0
        pad = voicing(chord, low=55)
        track.add_chord(voice_air_pad, pad[:4], s, 3.8, gain=0.040, strum_sec=0.0, pan_spread=0.8, attack=0.25)
        track.add_chord(cm.voice_rhodes, pad, s + 0.0, 1.2, gain=0.060, strum_sec=0.010, pan_spread=0.4)
        track.add_chord(cm.voice_rhodes, pad, s + 2.5, 0.9, gain=0.048, strum_sec=0.010, pan_spread=0.4)
        root = bass_midi(chord, low=33)
        track.add_note(cm.voice_warm_bass, root, s, 1.6, gain=0.23, style='pop')
        track.add_note(cm.voice_warm_bass, root, s + 2.75, 0.6, gain=0.17, style='pop')
        track.add_note(cm.voice_warm_bass, root + 12, s + 3.5, 0.4, gain=0.13, style='pop')
        intro = b < 2
        for k, off in enumerate(_JERSEY_KICKS):
            if not intro or k == 0:
                track.add_hit(kick, s + off, gain=0.30 if k in (0, 2) else 0.24)
        track.add_hit(clap, s + 1.0, gain=0.15)
        track.add_hit(clap, s + 3.0, gain=0.15)
        for q in range(4):
            track.add_hit(hat, s + q + 0.5, gain=0.055, pan=0.22)
        if b % 4 == 3:
            for off in (3.25, 3.5, 3.75):
                track.add_hit(clap, s + off, gain=0.07, pan=0.1)
    form = '--ABAC--ABDEABAC'
    for beat, dur, m in melody(rng, bars, form, _BREATHY_RHYTHMS, 0, 'major', 67, 81):
        track.add_note(voice_breathy_lead, m, beat, dur, gain=0.150, pan=-0.05, vowel='oo')
    track.add_delay(delay_beats=0.75, feedback=0.26, wet=0.10, damp=0.5)
    track.add_reverb(feedback=0.76, damp=0.42, wet=0.24)
    return track.save(os.path.join(out_dir, 'sneaker-club.wav'), lpf_hz=9400.0)


def sugar_bounce(out_dir):
    """Sugar Bounce. Minimal bouncy house. G major, 125 BPM, 16 bars (30.7 s).
    Cmaj7 | D | Bm7 | Em7 (x4, the last pass with Am7 | D).
    Four-on-the-floor kick, off-beat open hats, clap on 2 and 4, sparkly plucked 16th arps, bouncing bass and
    a sweet 'ee' voice-like lead."""
    seed = 7202
    track = Track(bpm=125.0, bars=16, seed=seed)
    rng = random.Random(seed)
    loop = ['Cmaj7', 'D', 'Bm7', 'Em7']
    bars = loop * 3 + ['Cmaj7', 'D', 'Am7', 'D']
    kick = make_club_kick()
    clap = make_clap(track.rng, lp_hz=6000.0)
    open_hat = cm.make_hihat(track.rng, dur_sec=0.10, lp_hz=8200.0)
    for b, chord in enumerate(bars):
        s = b * 4.0
        tones = voicing(chord, low=67)
        pattern = [0, 1, 2, 3, 2, 1, 3, 2, 0, 2, 1, 3, 2, 3, 1, 2]
        for k, idx in enumerate(pattern):
            if (k + b) % 7 == 6:
                continue
            track.add_note(voice_sparkle_pluck, tones[idx % len(tones)], s + k * 0.25, 0.22,
                           gain=0.050 if k % 2 else 0.062, pan=-0.3 if k % 2 else 0.3)
        track.add_chord(voice_air_pad, voicing(chord, low=55)[:3], s, 3.8, gain=0.032, strum_sec=0.0,
                        pan_spread=0.7, attack=0.3)
        root = bass_midi(chord, low=35)
        for off, g in ((0.5, 0.22), (1.5, 0.20), (2.5, 0.22), (3.25, 0.12), (3.5, 0.18)):
            track.add_note(cm.voice_warm_bass, root, s + off, 0.35, gain=g, style='pop')
        for q in range(4):
            track.add_hit(kick, s + q, gain=0.29)
            track.add_hit(open_hat, s + q + 0.5, gain=0.06, pan=0.2)
        track.add_hit(clap, s + 1.0, gain=0.14)
        track.add_hit(clap, s + 3.0, gain=0.14)
    form = 'AB-CAB-D' + 'AB-CAE--'
    for beat, dur, m in melody(rng, bars, form, _BREATHY_RHYTHMS, 7, 'major', 71, 86):
        track.add_note(voice_vocal_lead, m, beat, dur, gain=0.140, pan=0.0, vowel='ee', gate=0.85, vib_cents=9.0)
    track.add_delay(delay_beats=0.75, feedback=0.24, wet=0.09, damp=0.48)
    track.add_reverb(feedback=0.72, damp=0.42, wet=0.20)
    return track.save(os.path.join(out_dir, 'sugar-bounce.wav'), lpf_hz=9800.0)


# ---------------------------------------------------------------------------------------------------------------
# Blocky World, second pass (PAP-135): happy and chill. Major keys, 80-95 BPM, bright soft instruments, a
# hummable stepwise melody with few rests, a light shaker and rim groove.

_HUM_RHYTHMS = [
    [(0.0, 1.0), (1.0, 1.0), (2.0, 1.5), (3.5, 0.5)],
    [(0.0, 0.5), (0.5, 0.5), (1.0, 1.0), (2.0, 0.5), (2.5, 0.5), (3.0, 1.0)],
    [(0.0, 1.5), (1.5, 0.5), (2.0, 1.0), (3.0, 1.0)],
    [(0.0, 0.5), (0.5, 0.5), (1.0, 0.5), (1.5, 0.5), (2.0, 2.0)],
    [(0.5, 0.5), (1.0, 1.0), (2.0, 1.0), (3.0, 0.5), (3.5, 0.5)],
]
_HUM_MOVES = (-1, -1, 0, 1, 1, 2, -2, 1, -1)
_HUM_FORM = 'ABACABAD' + 'EFEGABAD'

_MEADOW_LEADS = {
    'marimba': (voice_marimba, 0.24, 0.8),
    'music_box': (voice_music_box, 0.20, 1.0),
    'guitar': (voice_soft_guitar, 0.24, 0.6),
}


def _meadow(out_dir, name, seed, bpm, key, bars, form, lead, comp, lo, hi, beats=4, swing=None):
    """A happy, chill game tune: `lead` is marimba, music_box or guitar; `comp` is guitar, piano or marimba."""
    track = Track(bpm=bpm, bars=len(bars), beats_per_bar=beats, seed=seed)
    rng = random.Random(seed)

    def at(beat):
        return cm.swing_beat(beat, swing) if swing else beat

    kick = cm.make_kick()
    rim = cm.make_rimshot(track.rng)
    shaker = make_shaker(track.rng)
    eighths = [0, 1, 2, 1, 3, 1, 2, 1][:beats * 2]
    for b, chord in enumerate(bars):
        s = b * float(beats)
        root = bass_midi(chord, low=36)
        track.add_note(cm.voice_warm_bass, root, s, 1.5, gain=0.20, style='acoustic')
        if beats == 4:
            track.add_note(cm.voice_warm_bass, root + 7, s + 2.0, 1.2, gain=0.15, style='acoustic')
        track.add_hit(kick, s, gain=0.16)
        for q in range(1, beats):
            if beats == 3 or q % 2:
                track.add_hit(rim, s + q, gain=0.055, pan=0.15)
        for e in range(beats * 2):
            track.add_hit(shaker, at(s + e * 0.5), gain=0.030 if e % 2 else 0.042, pan=-0.25)
        if comp == 'guitar':
            strums = [(0.0, 1.4, 0.075), (1.5, 0.9, 0.05), (2.5, 1.4, 0.06), (3.5, 0.5, 0.045)]
            if beats == 3:
                strums = [(1.0, 0.9, 0.06), (2.0, 0.9, 0.055)]
            for off, dur, g in strums:
                track.add_chord(voice_soft_guitar, voicing(chord, low=55)[:4], at(s + off), dur, gain=g,
                                strum_sec=0.022, pan_spread=0.5, pan=-0.15)
        else:
            voice, g = (voice_felt_piano, 0.075) if comp == 'piano' else (voice_marimba, 0.07)
            tones = voicing(chord, low=60)
            for e, idx in enumerate(eighths):
                track.add_note(voice, tones[idx % len(tones)], at(s + e * 0.5), 1.0,
                               gain=g if e % 2 == 0 else g * 0.75, pan=-0.2 + 0.05 * (e % 3))
        track.add_chord(voice_air_pad, voicing(chord, low=52)[:3], s, beats - 0.2, gain=0.028, strum_sec=0.0,
                        pan_spread=0.7, attack=0.5)
    voice, gain, tail = _MEADOW_LEADS[lead]
    for beat, dur, m in melody(rng, bars, form, _HUM_RHYTHMS, key, 'major', lo, hi, beats_per_bar=beats,
                               moves=_HUM_MOVES):
        track.add_note(voice, m, at(beat), dur + tail, gain=gain, pan=0.08)
    track.add_delay(delay_beats=0.75, feedback=0.24, wet=0.09, damp=0.55)
    track.add_reverb(feedback=0.78, damp=0.45, wet=0.26)
    return track.save(os.path.join(out_dir, name + '.wav'), lpf_hz=8800.0)


def meadow_hop(out_dir):
    """Meadow Hop. G major, 84 BPM, 16 bars (45.7 s). Marimba melody over soft guitar strums.
    G | C | G | D | Em | C | D | G | C | D | Bm | Em | C | Am | D | G"""
    bars = ['G', 'C', 'G', 'D', 'Em', 'C', 'D', 'G', 'C', 'D', 'Bm', 'Em', 'C', 'Am', 'D', 'G']
    return _meadow(out_dir, 'meadow-hop', 8102, 84.0, 7, bars, _HUM_FORM, 'marimba', 'guitar', 67, 86)


def cozy_cabin(out_dir):
    """Cozy Cabin. Bb major, 86 BPM, 16 bars (44.7 s). Music box melody over felt piano broken chords.
    Bb | F | Gm | Eb | Bb | Eb | F | Bb | Eb | F | Dm | Gm | Eb | Cm | F | Bb"""
    bars = ['Bb', 'F', 'Gm', 'Eb', 'Bb', 'Eb', 'F', 'Bb', 'Eb', 'F', 'Dm', 'Gm', 'Eb', 'Cm', 'F', 'Bb']
    return _meadow(out_dir, 'cozy-cabin', 8203, 86.0, 10, bars, _HUM_FORM, 'music_box', 'piano', 74, 91)


def berry_trail(out_dir):
    """Berry Trail. A major, 86 BPM, 16 bars (44.7 s). Plucked guitar melody over marimba broken chords.
    A | D | E | A | F#m | D | E | A | D | E | C#m | F#m | Bm | D | E | A"""
    bars = ['A', 'D', 'E', 'A', 'F#m', 'D', 'E', 'A', 'D', 'E', 'C#m', 'F#m', 'Bm', 'D', 'E', 'A']
    return _meadow(out_dir, 'berry-trail', 8303, 86.0, 9, bars, _HUM_FORM, 'guitar', 'marimba', 64, 81)


# ---------------------------------------------------------------------------------------------------------------
# Virtual Stage, second pass (PAP-135): two songs apart from skyline-encore's fast supersaw. A bouncy mid-tempo
# electro-pop song, and a swing song with jazzy chords and a playful lead.

_POP_RHYTHMS = [
    [(0.0, 0.5), (0.5, 0.5), (1.0, 1.0), (2.5, 0.5), (3.0, 1.0)],
    [(0.5, 0.5), (1.0, 0.5), (1.5, 1.0), (3.0, 0.5), (3.5, 0.5)],
    [(0.0, 1.5), (1.5, 0.5), (2.0, 0.5), (2.5, 1.5)],
    [(0.0, 0.25), (0.25, 0.25), (0.5, 0.5), (1.0, 0.5), (2.0, 1.0), (3.0, 1.0)],
]


def _electro(out_dir, name, seed, bpm, key, mode, bars, form, vowel, lo, hi):
    """Bouncy electro-pop: pulse-wave stabs, an off-beat octave bass, a pad that swells after every kick, a
    voice-like lead and a chiptune arp in the second half."""
    track = Track(bpm=bpm, bars=len(bars), seed=seed)
    rng = random.Random(seed)
    kick = make_club_kick()
    clap = make_clap(track.rng, lp_hz=6000.0)
    hat = cm.make_hihat(track.rng, dur_sec=0.03, lp_hz=8200.0)
    open_hat = cm.make_hihat(track.rng, dur_sec=0.10, lp_hz=8200.0)
    for b, chord in enumerate(bars):
        s = b * 4.0
        intro = b < 2
        tones = voicing(chord, low=60)
        for off in (0.0, 0.5, 1.25, 2.0, 2.75, 3.5):
            track.add_chord(voice_pulse_stab, tones, s + off, 0.3, gain=0.040, strum_sec=0.0, pan_spread=0.6)
        for q in range(4):
            track.add_chord(voice_air_pad, voicing(chord, low=52)[:3], s + q + 0.15, 0.75, gain=0.016,
                            strum_sec=0.0, pan_spread=0.8, attack=0.18)
            track.add_hit(kick, s + q, gain=0.28)
            track.add_hit(open_hat, s + q + 0.5, gain=0.050, pan=0.2)
            track.add_hit(hat, s + q + 0.25, gain=0.022, pan=-0.2)
            track.add_hit(hat, s + q + 0.75, gain=0.022, pan=-0.2)
        if not intro:
            track.add_hit(clap, s + 1.0, gain=0.14)
            track.add_hit(clap, s + 3.0, gain=0.14)
        root = bass_midi(chord, low=33)
        for q in range(4):
            track.add_note(cm.voice_warm_bass, root + (12 if q % 2 else 0), s + q + 0.5, 0.4, gain=0.21,
                           style='pop')
        if b >= len(bars) // 2:
            arp = [tones[i % len(tones)] + 12 for i in (0, 1, 2, 1, 0, 2, 1, 2)]
            for k, m in enumerate(arp):
                track.add_note(cm.voice_pulse_arp, m, s + k * 0.5, 0.22, gain=0.030, pan=-0.3 if k % 2 else 0.3)
    for beat, dur, m in melody(rng, bars, form, _POP_RHYTHMS, key, mode, lo, hi):
        track.add_note(voice_vocal_lead, m, beat, dur, gain=0.150, pan=0.0, vowel=vowel, gate=0.82,
                       vib_cents=10.0)
    track.add_delay(delay_beats=0.75, feedback=0.24, wet=0.09, damp=0.45)
    track.add_reverb(feedback=0.72, damp=0.40, wet=0.20)
    return track.save(os.path.join(out_dir, name + '.wav'), lpf_hz=9600.0)


def glow_bounce(out_dir):
    """Glow Bounce. E major, 128 BPM, 16 bars (30.0 s). Amaj7 | B | G#m7 | C#m (x4).
    Off-beat pulse stabs, a pad that swells after each kick, octave bass, a soft 'oo' lead, chiptune arp."""
    return _electro(out_dir, 'glow-bounce', 6401, 128.0, 4, 'major', ['Amaj7', 'B', 'G#m7', 'C#m'] * 4,
                    '--ABACABDEDFABAC', 'oo', 66, 83)


_PLAY_RHYTHMS = [
    [(0.0, 0.5), (0.5, 0.5), (1.5, 0.5), (2.0, 1.0), (3.5, 0.5)],
    [(0.5, 0.5), (1.0, 0.5), (1.5, 0.5), (2.0, 0.5), (2.5, 1.5)],
    [(0.0, 1.0), (1.5, 0.5), (2.5, 0.5), (3.0, 1.0)],
    [(0.0, 0.5), (0.5, 0.5), (1.0, 0.5), (1.5, 0.5), (2.0, 0.5), (3.0, 0.5), (3.5, 0.5)],
]

_SWING_LEADS = {
    'voice': (voice_vocal_lead, 0.150, {'vowel': 'ee', 'gate': 0.55, 'vib_cents': 8.0}),
    'pulse': (cm.voice_pulse_lead, 0.130, {}),
    'vibes': (voice_marimba, 0.220, {}),
}


def _swing(out_dir, name, seed, bpm, key, bars, form, lead, lo, hi, amount=0.62):
    """Swing pop: Rhodes chords on the Charleston rhythm, a walking bass, ride and brushes, a playful lead."""
    track = Track(bpm=bpm, bars=len(bars), seed=seed)
    rng = random.Random(seed)

    def at(beat):
        return cm.swing_beat(beat, amount)

    kick = cm.make_kick()
    snare = cm.make_brushed_snare(track.rng)
    ride = cm.make_hihat(track.rng, dur_sec=0.09, lp_hz=8000.0)
    rim = cm.make_rimshot(track.rng)
    for b, chord in enumerate(bars):
        s = b * 4.0
        tones = voicing(chord, low=55)
        track.add_chord(cm.voice_rhodes, tones, s, 0.9, gain=0.065, strum_sec=0.008, pan_spread=0.4)
        track.add_chord(cm.voice_rhodes, tones, at(s + 1.5), 0.45, gain=0.055, strum_sec=0.008, pan_spread=0.4)
        if b % 2:
            track.add_chord(cm.voice_rhodes, tones, at(s + 3.5), 0.4, gain=0.045, strum_sec=0.008, pan_spread=0.4)
        root = bass_midi(chord, low=36)
        nxt = bass_midi(bars[(b + 1) % len(bars)], low=36)
        _, ints = parse_chord(chord)
        walk = [root, root + ints[1], root + ints[2], nxt + (1 if nxt < root + ints[2] else -1)]
        for q, m in enumerate(walk):
            track.add_note(cm.voice_warm_bass, m, s + q, 0.9, gain=0.22 if q == 0 else 0.18, style='upright')
        for off in (0.0, 1.0, 1.5, 2.0, 3.0, 3.5):
            track.add_hit(ride, at(s + off), gain=0.045 if off == int(off) else 0.030, pan=0.25)
        track.add_hit(kick, s, gain=0.17)
        track.add_hit(kick, s + 2.0, gain=0.12)
        track.add_hit(snare, s + 1.0, gain=0.10, pan=-0.1)
        track.add_hit(snare, s + 3.0, gain=0.11, pan=-0.1)
        if b % 4 == 3:
            track.add_hit(rim, at(s + 3.5), gain=0.035, pan=0.1)
    voice, gain, opts = _SWING_LEADS[lead]
    for beat, dur, m in melody(rng, bars, form, _PLAY_RHYTHMS, key, 'major', lo, hi):
        track.add_note(voice, m, at(beat), dur * (0.6 if lead == 'pulse' else 1.0), gain=gain, pan=0.05, **opts)
    track.add_delay(delay_beats=1.0, feedback=0.18, wet=0.07, damp=0.5)
    track.add_reverb(feedback=0.74, damp=0.44, wet=0.22)
    return track.save(os.path.join(out_dir, name + '.wav'), lpf_hz=9200.0)


def starlight_swing(out_dir):
    """Starlight Swing. D major, 106 BPM swung, 16 bars (36.2 s).
    Em9 | A13 | Dmaj9 | Bm7 (x3), Gmaj9 | A13 | Dmaj9 | A13. Rhodes on the Charleston, walking bass, mallet lead."""
    bars = ['Em9', 'A13', 'Dmaj9', 'Bm7'] * 3 + ['Gmaj9', 'A13', 'Dmaj9', 'A13']
    return _swing(out_dir, 'starlight-swing', 6503, 106.0, 2, bars, 'ABACABAD' + 'EFEGABAD', 'vibes', 69, 86)


# ---------------------------------------------------------------------------------------------------------------
# K-pop course, second pass (PAP-135): a bright summery funk-pop girl-group groove.

_FUNK_RHYTHMS = [
    [(0.0, 0.5), (0.75, 0.25), (1.0, 0.5), (1.5, 1.0), (3.0, 0.5), (3.5, 0.5)],
    [(0.5, 0.5), (1.0, 0.25), (1.25, 0.75), (2.0, 0.5), (2.75, 1.25)],
    [(0.0, 0.75), (0.75, 0.75), (1.5, 0.5), (2.5, 0.5), (3.0, 1.0)],
    [(0.25, 0.25), (0.5, 0.5), (1.0, 1.0), (2.0, 0.25), (2.25, 0.25), (2.5, 1.5)],
]
_FUNK_KICKS = ((0.0, 0.30), (1.75, 0.20), (2.5, 0.26))
_FUNK_BASS = [(0.0, 0, 0.45), (0.75, 0, 0.2), (1.0, 12, 0.2), (1.75, 0, 0.2), (2.5, 7, 0.3), (3.0, 12, 0.2),
              (3.5, 7, 0.3)]


def _funk(out_dir, name, seed, bpm, key, bars, form, vowel, lo, hi):
    """Funk-pop: a syncopated slap-style bass, muted guitar chops, handclaps, brass stabs every other bar,
    16th hats with a shaker, and a bright voice-like lead doubled an octave up."""
    track = Track(bpm=bpm, bars=len(bars), seed=seed)
    rng = random.Random(seed)
    kick = make_club_kick()
    clap = make_clap(track.rng, lp_hz=6200.0)
    snare = cm.make_brushed_snare(track.rng, lp_hz=5200.0)
    hat = cm.make_hihat(track.rng, dur_sec=0.03, lp_hz=8400.0)
    shaker = make_shaker(track.rng)
    for b, chord in enumerate(bars):
        s = b * 4.0
        for off, g in _FUNK_KICKS:
            track.add_hit(kick, s + off, gain=g)
        for q in (1.0, 3.0):
            track.add_hit(clap, s + q, gain=0.15, pan=-0.05)
            track.add_hit(snare, s + q, gain=0.08)
        if b % 2:
            track.add_hit(clap, s + 3.75, gain=0.08, pan=0.15)
        for k in range(16):
            track.add_hit(hat, s + k * 0.25, gain=0.040 if k % 2 == 0 else 0.022, pan=0.2)
            if k % 4 == 2:
                track.add_hit(shaker, s + k * 0.25, gain=0.035, pan=-0.3)
        root = bass_midi(chord, low=33)
        for off, interval, dur in _FUNK_BASS:
            track.add_note(cm.voice_warm_bass, root + interval, s + off, dur, gain=0.20, style='pop')
        chop = voicing(chord, low=62)
        for off in (0.5, 1.25, 1.5, 2.5, 3.25, 3.5):
            track.add_chord(voice_soft_guitar, chop, s + off, 0.15, gain=0.045, strum_sec=0.006, pan_spread=0.3,
                            pan=0.3, mute=True)
        track.add_chord(voice_air_pad, voicing(chord, low=55)[:4], s, 3.8, gain=0.022, strum_sec=0.0,
                        pan_spread=0.8, attack=0.3)
        if b % 2:
            for off in (0.0, 2.75):
                track.add_chord(voice_brass, voicing(chord, low=60)[:3], s + off, 0.3, gain=0.045, strum_sec=0.0,
                                pan_spread=0.6)
    for beat, dur, m in melody(rng, bars, form, _FUNK_RHYTHMS, key, 'major', lo, hi):
        track.add_note(voice_vocal_lead, m, beat, dur, gain=0.150, pan=0.0, vowel=vowel, gate=0.82,
                       vib_cents=9.0)
        track.add_note(voice_vocal_lead, m + 12, beat, dur, gain=0.030, pan=0.25, vowel='ee', gate=0.82,
                       vib_cents=9.0)
    track.add_delay(delay_beats=0.75, feedback=0.22, wet=0.08, damp=0.48)
    track.add_reverb(feedback=0.72, damp=0.42, wet=0.18)
    return track.save(os.path.join(out_dir, name + '.wav'), lpf_hz=9800.0)



def summer_snap(out_dir):
    """Summer Snap. D major, 115 BPM, 16 bars (33.4 s). Gmaj7 | F#m7 | Em7 | A (x4).
    Slap-style bass, muted guitar chops, handclaps, brass stabs and a bright 'ah' lead."""
    return _funk(out_dir, 'summer-snap', 7401, 115.0, 2, ['Gmaj7', 'F#m7', 'Em7', 'A'] * 4,
                 '--ABACABDEDFABAC', 'ah', 69, 84)

# The ids are the asset names (assets/sideload/music/<id>.m4a) and the saved music choice: never rename them.
SONGS = [
    ('meadow-hop', meadow_hop),
    ('cozy-cabin', cozy_cabin),
    ('berry-trail', berry_trail),
    ('glow-bounce', glow_bounce),
    ('starlight-swing', starlight_swing),
    ('skyline-encore', skyline_encore),
    ('sneaker-club', sneaker_club),
    ('sugar-bounce', sugar_bounce),
    ('summer-snap', summer_snap),
]
