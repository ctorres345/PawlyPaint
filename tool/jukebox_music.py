"""The café jukebox (PAP-47): one song for each course both builds ship, unlocked by finishing every picture of
the course. Composed from scratch with compose_music.py's synth and course_music.py's presets and seeded motif
generator, so every melody is original; a melody that ever comes too close to a real one is fixed by a new seed.
Fixed seeds: a re-run gives identical files.

Each song is a 16-bar loop in the course's mood: a lead, a comp pattern, a groove and a mode, picked from the
small sets in `_tune`.

Rendered through compose_music.py:
    python3 tool/compose_music.py <out-dir> cozy-corner paw-parade ...
"""

import os
import random
from typing import NamedTuple

import compose_music as cm
import course_music as crs

class _Lead(NamedTuple):
    voice: object
    gain: float
    tail_beats: float
    kwargs: dict


_LEADS = {
    'marimba': _Lead(crs.voice_marimba, 0.24, 0.8, {}),
    'music_box': _Lead(crs.voice_music_box, 0.20, 1.0, {}),
    'guitar': _Lead(crs.voice_soft_guitar, 0.24, 0.6, {}),
    'felt': _Lead(crs.voice_felt_piano, 0.20, 0.8, {}),
    'pluck': _Lead(crs.voice_sparkle_pluck, 0.17, 0.6, {}),
    'breathy': _Lead(crs.voice_breathy_lead, 0.16, 0.2, {'vowel': 'oo'}),
    'triangle': _Lead(cm.voice_triangle_lead, 0.17, 0.1, {'sustain': 0.60, 'release_sec': 0.13}),
    'pulse': _Lead(cm.voice_pulse_lead, 0.14, 0.0, {'duty': 0.25, 'cutoff_hz': 2800.0, 'vib_cents': 6.0}),
}


def _comp_bar(track, comp, chord, s):
    if comp == 'guitar':
        for off, dur, g in ((0.0, 1.4, 0.075), (1.5, 0.9, 0.05), (2.5, 1.4, 0.06), (3.5, 0.5, 0.045)):
            track.add_chord(crs.voice_soft_guitar, crs.voicing(chord, low=55)[:4], s + off, dur, gain=g,
                            strum_sec=0.022, pan_spread=0.5, pan=-0.15)
    elif comp == 'rhodes':
        tones = crs.voicing(chord, low=55)[:4]
        track.add_chord(cm.voice_rhodes, tones, s, 2.2, gain=0.090, strum_sec=0.024, pan_spread=0.44, warm=True)
        track.add_chord(cm.voice_rhodes, tones, s + 2.5, 1.3, gain=0.070, strum_sec=0.020, pan_spread=0.40,
                        warm=True)
    elif comp == 'chip':
        tones = crs.voicing(chord, low=60)
        for e in range(8):
            track.add_note(cm.voice_pulse_arp, tones[e % len(tones)], s + e * 0.5, 0.4,
                           gain=0.050 if e % 2 else 0.060, pan=-0.25 if e % 2 else 0.25, duty=0.5, cutoff_hz=2800.0)
    else:
        voice, g = {'piano': (crs.voice_felt_piano, 0.075), 'marimba': (crs.voice_marimba, 0.07),
                    'harp': (crs.voice_sparkle_pluck, 0.06)}[comp]
        tones = crs.voicing(chord, low=60)
        for e, idx in enumerate([0, 1, 2, 1, 3, 1, 2, 1]):
            track.add_note(voice, tones[idx % len(tones)], s + e * 0.5, 1.0,
                           gain=g if e % 2 == 0 else g * 0.75, pan=-0.2 + 0.05 * (e % 3))


def _drum_bar(track, groove, kit, s):
    kick, rim, shaker, snare, hat = kit
    if groove == 'soft':
        track.add_hit(kick, s, gain=0.16)
        for q in (1, 3):
            track.add_hit(rim, s + q, gain=0.055, pan=0.15)
        for e in range(8):
            track.add_hit(shaker, s + e * 0.5, gain=0.030 if e % 2 else 0.042, pan=-0.25)
    elif groove == 'brush':
        track.add_hit(kick, s, gain=0.16)
        track.add_hit(kick, s + 2.5, gain=0.09)
        for q in (1, 3):
            track.add_hit(snare, s + q, gain=0.085, pan=-0.08)
        for q in range(4):
            track.add_hit(hat, s + q, gain=0.032, pan=0.18)
    elif groove == 'tropical':
        for off, g in ((0.0, 0.17), (1.5, 0.10), (2.0, 0.15)):
            track.add_hit(kick, s + off, gain=g)
        for off in (0.75, 2.5, 3.25):
            track.add_hit(rim, s + off, gain=0.055, pan=0.2)
        for e in range(16):
            track.add_hit(shaker, s + e * 0.25, gain=0.026 if e % 2 else 0.036, pan=-0.3)
    elif groove == 'chip':
        track.add_hit(kick, s, gain=0.17)
        track.add_hit(kick, s + 2.0, gain=0.14)
        for q in (1, 3):
            track.add_hit(snare, s + q, gain=0.090, pan=-0.05)
        for e in range(8):
            track.add_hit(hat, s + e * 0.5, gain=0.030 if e % 2 else 0.038, pan=0.2)
    elif groove == 'hush':
        for e in range(8):
            track.add_hit(shaker, s + e * 0.5, gain=0.024 if e % 2 else 0.032, pan=-0.25)


def _tune(out_dir, name, seed, bpm, key, mode, bars, lead, comp, groove, lo, hi, form=crs._HUM_FORM,
          twinkle=False, lpf_hz=8800.0):
    """A 16-bar café loop: a bass on the roots and fifths, `comp` (guitar, rhodes, chip, piano, marimba or harp),
    a soft pad, the `groove` (soft, brush, tropical, chip or hush) and a hummable `lead` melody from the seed.
    `twinkle` adds music-box sparkles at the end of every other bar."""
    track = cm.Track(bpm=bpm, bars=len(bars), seed=seed)
    rng = random.Random(seed)
    kit = (cm.make_kick(), cm.make_rimshot(track.rng), crs.make_shaker(track.rng),
           cm.make_brushed_snare(track.rng, dur_sec=0.13, lp_hz=3600.0), cm.make_hihat(track.rng, dur_sec=0.045))
    for b, chord in enumerate(bars):
        s = b * 4.0
        root = crs.bass_midi(chord, low=36)
        track.add_note(cm.voice_warm_bass, root, s, 1.5, gain=0.20, style='acoustic')
        track.add_note(cm.voice_warm_bass, root + 7, s + 2.0, 1.2, gain=0.15, style='acoustic')
        _comp_bar(track, comp, chord, s)
        _drum_bar(track, groove, kit, s)
        track.add_chord(crs.voice_air_pad, crs.voicing(chord, low=52)[:3], s, 3.8, gain=0.028, strum_sec=0.0,
                        pan_spread=0.7, attack=0.5)
        if twinkle and b % 2 == 1:
            tones = crs.voicing(chord, low=72)[:3]
            for i, m in enumerate(tones):
                track.add_note(crs.voice_music_box, m, s + 3.0 + i * 0.25, 0.8, gain=0.05,
                               pan=-0.25 if i % 2 == 0 else 0.25)
    voice, gain, tail, kwargs = _LEADS[lead]
    for beat, dur, m in crs.melody(rng, bars, form, crs._HUM_RHYTHMS, key, mode, lo, hi, moves=crs._HUM_MOVES):
        track.add_note(voice, m, beat, dur + tail, gain=gain, pan=0.08, **kwargs)
    track.add_delay(delay_beats=0.75, feedback=0.24, wet=0.09, damp=0.55)
    track.add_reverb(feedback=0.78, damp=0.45, wet=0.26)
    return track.save(os.path.join(out_dir, name + '.wav'), lpf_hz=lpf_hz)


def cozy_corner(out_dir):
    """Cozy Classics: Cozy Corner. F major, 88 BPM. Felt piano melody over warm Rhodes and brushes.
    F | Dm | Bb | C | F | Am | Bb | C | Dm | Am | Bb | F | Gm | C | Bb | C"""
    bars = ['Fmaj7', 'Dm7', 'Bbmaj7', 'C', 'Fmaj7', 'Am7', 'Bbmaj7', 'C', 'Dm7', 'Am7', 'Bbmaj7', 'Fmaj7',
            'Gm7', 'C', 'Bbmaj7', 'C']
    return _tune(out_dir, 'cozy-corner', 4701, 88.0, 5, 'major', bars, 'felt', 'rhodes', 'brush', 65, 84)


def paw_parade(out_dir):
    """Animal Friends: Paw Parade. C major, 100 BPM. Bouncy marimba melody over soft guitar strums.
    C | G | Am | F | C | G | F | G | Am | Em | F | C | Dm | G | F | G"""
    bars = ['C', 'G', 'Am', 'F', 'C', 'G', 'F', 'G', 'Am', 'Em', 'F', 'C', 'Dm', 'G', 'F', 'G']
    return _tune(out_dir, 'paw-parade', 4702, 100.0, 0, 'major', bars, 'marimba', 'guitar', 'soft', 67, 86)


def petal_breeze(out_dir):
    """Garden: Petal Breeze. D major, 90 BPM. An airy hummed melody over plucked guitar.
    D | G | Bm | A | D | G | Em | A | G | A | F#m | Bm | G | Em | A | D"""
    bars = ['D', 'G', 'Bm', 'A', 'D', 'G', 'Em', 'A', 'G', 'A', 'F#m', 'Bm', 'G', 'Em', 'A', 'D']
    return _tune(out_dir, 'petal-breeze', 4703, 90.0, 2, 'major', bars, 'breathy', 'guitar', 'hush', 66, 81)


def candy_jar(out_dir):
    """Sweet Treats: Candy Jar. Eb major, 104 BPM. Music box melody over marimba with sugar sparkles.
    Eb | Cm | Ab | Bb | Eb | Gm | Ab | Bb | Cm | Gm | Ab | Eb | Fm | Bb | Ab | Bb"""
    bars = ['Eb', 'Cm', 'Ab', 'Bb', 'Eb', 'Gm', 'Ab', 'Bb', 'Cm', 'Gm', 'Ab', 'Eb', 'Fm', 'Bb', 'Ab', 'Bb']
    return _tune(out_dir, 'candy-jar', 4704, 104.0, 3, 'major', bars, 'music_box', 'marimba', 'soft', 75, 92,
                 twinkle=True)


def purring_latte(out_dir):
    """Cat Café: Purring Latte. Bb major, 84 BPM. A mellow triangle melody over jazzy Rhodes and brushes.
    Bbmaj7 | Gm7 | Cm7 | F7 | Dm7 | Gm7 | Cm7 | F7 | Ebmaj7 | Dm7 | Cm7 | F7 | Bbmaj7 | Gm7 | Cm7 | F9"""
    bars = ['Bbmaj7', 'Gm7', 'Cm7', 'F7', 'Dm7', 'Gm7', 'Cm7', 'F7', 'Ebmaj7', 'Dm7', 'Cm7', 'F7', 'Bbmaj7',
            'Gm7', 'Cm7', 'F9']
    return _tune(out_dir, 'purring-latte', 4705, 84.0, 10, 'major', bars, 'triangle', 'rhodes', 'brush', 65, 82)


def snowy_window(out_dir):
    """Christmas: Snowy Window. G major, 92 BPM. Music box melody over felt piano, brushes and twinkles.
    G | Em | C | D | G | Bm | C | D | Em | Bm | C | G | Am | D | C | D"""
    bars = ['G', 'Em', 'C', 'D', 'G', 'Bm', 'C', 'D', 'Em', 'Bm', 'C', 'G', 'Am', 'D', 'C', 'D']
    return _tune(out_dir, 'snowy-window', 4706, 92.0, 7, 'major', bars, 'music_box', 'piano', 'brush', 74, 91,
                 twinkle=True)


def bubble_lagoon(out_dir):
    """Sea World: Bubble Lagoon. E lydian, 88 BPM. Sparkly plucks drifting over harp ripples and a hush beat.
    Emaj7 | F# | Emaj7 | F# | C#m7 | B | Emaj7 | F# | Amaj7 | B | G#m | C#m7 | Amaj7 | F# | B | F#"""
    bars = ['Emaj7', 'F#', 'Emaj7', 'F#', 'C#m7', 'B', 'Emaj7', 'F#', 'Amaj7', 'B', 'G#m', 'C#m7', 'Amaj7', 'F#',
            'B', 'F#']
    return _tune(out_dir, 'bubble-lagoon', 4707, 88.0, 4, 'lydian', bars, 'pluck', 'harp', 'hush', 68, 85)


def canopy_stroll(out_dir):
    """Jungle: Canopy Stroll. A dorian, 96 BPM. Marimba melody over guitar and a tropical shaker groove.
    Am7 | D | Am7 | D | G | Em7 | Am7 | D | Fmaj7 | G | Em7 | Am7 | Fmaj7 | G | D | Esus4"""
    bars = ['Am7', 'D', 'Am7', 'D', 'G', 'Em7', 'Am7', 'D', 'Fmaj7', 'G', 'Em7', 'Am7', 'Fmaj7', 'G', 'D', 'Esus4']
    return _tune(out_dir, 'canopy-stroll', 4708, 96.0, 9, 'dorian', bars, 'marimba', 'guitar', 'tropical', 67, 86)


def pixel_picnic(out_dir):
    """Retro Games: Pixel Picnic. C major, 120 BPM. A chiptune pulse melody over pulse arpeggios and a chip beat.
    C | Am | F | G | C | Am | Dm | G | F | G | Em | Am | F | G | C | G"""
    bars = ['C', 'Am', 'F', 'G', 'C', 'Am', 'Dm', 'G', 'F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'G']
    return _tune(out_dir, 'pixel-picnic', 4709, 120.0, 0, 'major', bars, 'pulse', 'chip', 'chip', 67, 86)


def sunny_seedlings(out_dir):
    """Gardening: Sunny Seedlings. G major, 94 BPM. Plucked guitar melody over felt piano and a soft beat.
    G | D | Em | C | G | D | C | D | Em | C | G | D | C | Am | D | D"""
    bars = ['G', 'D', 'Em', 'C', 'G', 'D', 'C', 'D', 'Em', 'C', 'G', 'D', 'C', 'Am', 'Dsus4', 'D']
    return _tune(out_dir, 'sunny-seedlings', 4710, 94.0, 7, 'major', bars, 'guitar', 'piano', 'soft', 64, 81)


def starlit_cards(out_dir):
    """Tarot: Starlit Cards. D minor, 78 BPM. A music box melody over Rhodes and a hushed shaker, a little mysterious.
    Dm | Bb | C | Am | Dm | Gm | A | Dm | Bb | F | C | Dm | Gm | Bb | Asus4 | A"""
    bars = ['Dm', 'Bbmaj7', 'C', 'Am7', 'Dm', 'Gm7', 'A', 'Dm', 'Bbmaj7', 'F', 'C', 'Dm', 'Gm7', 'Bbmaj7', 'Asus4',
            'A']
    return _tune(out_dir, 'starlit-cards', 4711, 78.0, 2, 'minor', bars, 'music_box', 'rhodes', 'hush', 74, 89,
                 twinkle=True)


# Ids are the asset names and the saved music choice; test/jukebox_test.dart pins them. Course ids: jukeboxSongs in
# lib/state/music.dart.
SONGS = [
    ('cozy-corner', cozy_corner),
    ('paw-parade', paw_parade),
    ('petal-breeze', petal_breeze),
    ('candy-jar', candy_jar),
    ('purring-latte', purring_latte),
    ('snowy-window', snowy_window),
    ('bubble-lagoon', bubble_lagoon),
    ('canopy-stroll', canopy_stroll),
    ('pixel-picnic', pixel_picnic),
    ('sunny-seedlings', sunny_seedlings),
    ('starlit-cards', starlit_cards),
]
