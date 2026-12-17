"""Composes PawlyPaint's four Pixel café music loops and its secret song from scratch (no samples, no
third-party material), so they are free of copyright concerns.

Soft chiptune blended with warm keys: rounded pulse and triangle leads, pulse twinkle
arpeggios, Rhodes chords, a warm bass with a 2nd harmonic and light brushed drums.
Writes 16-bit stereo WAV files at 32000 Hz with the Python standard library only. Each
loop is a whole number of bars and its delay and reverb tails wrap to the start, so it
loops seamlessly. Fixed seeds: a re-run gives identical files.

Usage:
    python3 tool/compose_music.py <out-dir> [menu chill fever hip]
    python3 tool/compose_music.py <out-dir> moonlight-purr   # the secret song, a 3-star reward (PAP-45)
    python3 tool/compose_music.py <out-dir> <special course song ids from tool/course_music.py>
    python3 tool/compose_music.py <out-dir> <café jukebox song ids from tool/jukebox_music.py>   # PAP-47
"""

import array
import math
import os
import random
import sys
import wave

SR = 32000
TABLE_SIZE = 2048
TWO_PI = 2.0 * math.pi
TARGET_PEAK = 10.0 ** (-3.0 / 20.0)
TARGET_RMS = 10.0 ** (-15.0 / 20.0)  # every song is driven toward this, so switching themes keeps the volume

_NOTE_OFFSETS = {
    "C": 0,
    "D": 2,
    "E": 4,
    "F": 5,
    "G": 7,
    "A": 9,
    "B": 11,
}

_WAVETABLE_CACHE = {}


def note_to_midi(name):
    """Convert a pitch name such as 'C4', 'Bb3', or 'F#5' to a MIDI number."""
    if isinstance(name, (int, float)):
        return float(name)
    text = name.strip()
    letter = text[0].upper()
    idx = 1
    accidental = 0
    if idx < len(text) and text[idx] == "#":
        accidental = 1
        idx += 1
    elif idx < len(text) and text[idx] == "b":
        accidental = -1
        idx += 1
    octave = int(text[idx:])
    return float((octave + 1) * 12 + _NOTE_OFFSETS[letter] + accidental)


def midi_to_freq(midi):
    """Convert a MIDI note number to frequency in Hz."""
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def swing_beat(beat, amount=0.60):
    """Apply eighth-note swing within each beat (0.50 = straight, 0.60 = warm swing)."""
    whole = math.floor(beat)
    frac = beat - whole
    if frac < 0.5:
        return whole + frac * (amount / 0.5)
    return whole + amount + (frac - 0.5) * ((1.0 - amount) / 0.5)


def _max_safe_harmonic(freq, max_hz, hard_cap=24):
    """Return the highest harmonic at or below min(max_hz, 0.42 * SR), capped at hard_cap, and at least 1."""
    nyquist_limit = 0.42 * SR
    limit = max_hz if max_hz < nyquist_limit else nyquist_limit
    if freq <= 0.0:
        return 1
    k_max = int(limit // freq)
    if k_max < 1:
        return 1
    return k_max if k_max < hard_cap else hard_cap


def build_wavetable(harmonics):
    """Build a normalized 2049-sample single-cycle wavetable (guard sample for interpolation)."""
    table = [0.0] * (TABLE_SIZE + 1)
    scale = TWO_PI / TABLE_SIZE
    sin_fn = math.sin
    for k, amp, phase in harmonics:
        if amp == 0.0:
            continue
        step = scale * k
        for i in range(TABLE_SIZE):
            table[i] += amp * sin_fn(step * i + phase)
    peak = max(abs(min(table[:TABLE_SIZE])), abs(max(table[:TABLE_SIZE])))
    if peak > 1e-9:
        inv = 1.0 / peak
        for i in range(TABLE_SIZE):
            table[i] *= inv
    table[TABLE_SIZE] = table[0]
    return table


def get_pulse_table(duty, freq, cutoff_hz=3600.0):
    """Bandlimited rounded pulse wavetable (soft chiptune tone, no harsh aliasing)."""
    k_max = _max_safe_harmonic(freq, cutoff_hz, hard_cap=16)
    key = ("pulse", round(duty, 2), k_max, int(cutoff_hz))
    table = _WAVETABLE_CACHE.get(key)
    if table is None:
        harmonics = []
        for k in range(1, k_max + 1):
            base = math.sin(math.pi * k * duty) / k
            rolloff = 1.0 / (1.0 + (k / 5.5) ** 2)
            harmonics.append((k, base * rolloff, 0.0))
        table = build_wavetable(harmonics)
        _WAVETABLE_CACHE[key] = table
    return table


def get_triangle_table(freq, cutoff_hz=4500.0):
    """Soft bandlimited triangle wavetable."""
    k_max = _max_safe_harmonic(freq, cutoff_hz, hard_cap=15)
    key = ("tri", k_max)
    table = _WAVETABLE_CACHE.get(key)
    if table is None:
        harmonics = []
        sign = 1.0
        for k in range(1, k_max + 1, 2):
            harmonics.append((k, sign / (k * k), 0.0))
            sign = -sign
        table = build_wavetable(harmonics)
        _WAVETABLE_CACHE[key] = table
    return table


def get_named_table(kind, freq):
    """Return a cached bandlimited wavetable for a given timbre and pitch range."""
    if kind == "sine":
        key = ("sine",)
        if key not in _WAVETABLE_CACHE:
            _WAVETABLE_CACHE[key] = build_wavetable([(1, 1.0, 0.0)])
        return _WAVETABLE_CACHE[key]

    if kind == "rhodes_body":
        k_max = _max_safe_harmonic(freq, 2600.0, hard_cap=6)
        key = ("rhodes_body", k_max)
        if key not in _WAVETABLE_CACHE:
            amps = [1.0, 0.24, 0.08, 0.03, 0.015, 0.008]
            _WAVETABLE_CACHE[key] = build_wavetable(
                [(k, amps[k - 1], 0.0) for k in range(1, k_max + 1)]
            )
        return _WAVETABLE_CACHE[key]

    if kind == "rhodes_tine":
        k_max = _max_safe_harmonic(freq, 6200.0, hard_cap=8)
        key = ("rhodes_tine", k_max)
        if key not in _WAVETABLE_CACHE:
            raw = [(2, 0.45, 0.2), (3, 0.35, 0.0), (4, 0.28, 0.5), (6, 0.16, 0.0), (7, 0.12, 0.3)]
            hs = [(k, a, p) for k, a, p in raw if k <= k_max]
            if not hs:
                hs = [(1, 1.0, 0.0)]
            _WAVETABLE_CACHE[key] = build_wavetable(hs)
        return _WAVETABLE_CACHE[key]

    if kind == "warm_bass_body":
        # Strong 2nd harmonic so bass notes remain clearly audible on phone speakers
        k_max = _max_safe_harmonic(freq, 1800.0, hard_cap=6)
        key = ("warm_bass_body", k_max)
        if key not in _WAVETABLE_CACHE:
            amps = [1.0, 0.54, 0.19, 0.07, 0.03, 0.01]
            _WAVETABLE_CACHE[key] = build_wavetable(
                [(k, amps[k - 1], 0.0) for k in range(1, k_max + 1)]
            )
        return _WAVETABLE_CACHE[key]

    if kind == "pluck_bass_bright":
        k_max = _max_safe_harmonic(freq, 3200.0, hard_cap=10)
        key = ("pluck_bass_bright", k_max)
        if key not in _WAVETABLE_CACHE:
            hs = []
            for k in range(1, k_max + 1):
                amp = (1.0 / (k ** 0.85)) * (1.25 if k == 2 else 1.0)
                hs.append((k, amp, 0.15 * k))
            _WAVETABLE_CACHE[key] = build_wavetable(hs)
        return _WAVETABLE_CACHE[key]

    if kind == "upright_attack":
        k_max = _max_safe_harmonic(freq, 1600.0, hard_cap=7)
        key = ("upright_attack", k_max)
        if key not in _WAVETABLE_CACHE:
            amps = [0.6, 0.85, 0.48, 0.24, 0.12, 0.06, 0.03]
            _WAVETABLE_CACHE[key] = build_wavetable(
                [(k, amps[k - 1], 0.2 * k) for k in range(1, k_max + 1)]
            )
        return _WAVETABLE_CACHE[key]

    if kind == "pad_soft":
        k_max = _max_safe_harmonic(freq, 2100.0, hard_cap=6)
        key = ("pad_soft", k_max)
        if key not in _WAVETABLE_CACHE:
            amps = [1.0, 0.30, 0.15, 0.06, 0.025, 0.01]
            _WAVETABLE_CACHE[key] = build_wavetable(
                [(k, amps[k - 1], 0.0) for k in range(1, k_max + 1)]
            )
        return _WAVETABLE_CACHE[key]

    return get_named_table("sine", freq)


def render_wavetable_note(
    freq,
    dur_sec,
    body_table,
    bright_table=None,
    bright_mix=0.0,
    bright_tau=0.08,
    attack_sec=0.01,
    decay_tau=0.5,
    sustain=0.3,
    release_sec=0.06,
    detune_cents=0.0,
    vib_rate=0.0,
    vib_depth_cents=0.0,
    vib_delay_sec=0.12,
):
    """Synthesize a click-free mono note with dual-timbre decay, optional detune and vibrato."""
    n_gate = max(128, int(round(dur_sec * SR)))
    n_att = max(96, min(int(round(attack_sec * SR)), n_gate))
    n_rel = max(320, int(round(release_sec * SR)))
    n_total = n_gate + n_rel
    out = [0.0] * n_total

    tsize = float(TABLE_SIZE)
    base_step = freq * (tsize / SR)
    use_detune = detune_cents > 0.01
    if use_detune:
        det_ratio = 2.0 ** (detune_cents / 1200.0)
        step_a = base_step * det_ratio
        step_b = base_step / det_ratio
    else:
        step_a = base_step
        step_b = base_step

    use_bright = bright_table is not None and bright_mix > 0.001
    b_mul = math.exp(-1.0 / (max(0.005, bright_tau) * SR)) if use_bright else 0.0
    b_env = bright_mix

    d_mul = math.exp(-1.0 / (max(0.01, decay_tau) * SR))
    d_state = 1.0
    sus = sustain
    one_minus_sus = 1.0 - sus

    use_vib = vib_rate > 0.0 and vib_depth_cents > 0.0
    vib_step = TWO_PI * vib_rate / SR if use_vib else 0.0
    vib_delay = int(vib_delay_sec * SR) if use_vib else 0
    inv_vib_ramp = 1.0 / max(1, int(0.15 * SR))
    vib_scale = (2.0 ** (vib_depth_cents / 1200.0) - 1.0) if use_vib else 0.0

    phase_a = 0.0
    phase_b = 0.37 * tsize
    inv_att = 1.0 / n_att
    inv_rel = 1.0 / n_rel
    last_env = 1.0
    sin_fn = math.sin
    int_fn = int
    bt = body_table
    br = bright_table

    for i in range(n_total):
        if i < n_att:
            env = i * inv_att
            last_env = env
        elif i < n_gate:
            env = sus + one_minus_sus * d_state
            d_state *= d_mul
            last_env = env
        else:
            frac = 1.0 - (i - n_gate + 1) * inv_rel
            env = last_env * frac * frac

        ia = int_fn(phase_a)
        fa = phase_a - ia
        s0 = bt[ia]
        sig = s0 + (bt[ia + 1] - s0) * fa

        if use_detune:
            ib = int_fn(phase_b)
            fb = phase_b - ib
            sb0 = bt[ib]
            sig = 0.55 * sig + 0.45 * (sb0 + (bt[ib + 1] - sb0) * fb)

        if use_bright and b_env > 1e-4:
            bt0 = br[ia]
            sig += (bt0 + (br[ia + 1] - bt0) * fa) * b_env
            b_env *= b_mul

        out[i] = sig * env

        if use_vib and i > vib_delay:
            vr = (i - vib_delay) * inv_vib_ramp
            if vr > 1.0:
                vr = 1.0
            mod = 1.0 + vib_scale * vr * sin_fn(vib_step * (i - vib_delay))
            phase_a += step_a * mod
            if use_detune:
                phase_b += step_b * mod
        else:
            phase_a += step_a
            if use_detune:
                phase_b += step_b

        if phase_a >= tsize:
            phase_a -= tsize
        if use_detune and phase_b >= tsize:
            phase_b -= tsize

    return out


def voice_pulse_lead(
    freq,
    dur_sec,
    duty=0.25,
    cutoff_hz=3100.0,
    attack_sec=0.012,
    decay_tau=0.45,
    sustain=0.62,
    release_sec=0.075,
    vib_cents=8.0,
):
    """Warm, rounded chiptune pulse lead."""
    table = get_pulse_table(duty, freq, cutoff_hz=cutoff_hz)
    return render_wavetable_note(
        freq,
        dur_sec,
        body_table=table,
        attack_sec=attack_sec,
        decay_tau=decay_tau,
        sustain=sustain,
        release_sec=release_sec,
        vib_rate=4.8,
        vib_depth_cents=vib_cents if dur_sec >= 0.45 else 0.0,
        vib_delay_sec=0.18,
    )


def voice_pulse_arp(freq, dur_sec, duty=0.50, cutoff_hz=3000.0):
    """Crisp yet rounded pixel-art pulse arpeggio / twinkle voice."""
    table = get_pulse_table(duty, freq, cutoff_hz=cutoff_hz)
    return render_wavetable_note(
        freq,
        dur_sec,
        body_table=table,
        attack_sec=0.006,
        decay_tau=0.16,
        sustain=0.14,
        release_sec=0.055,
    )


def voice_triangle_lead(freq, dur_sec, attack_sec=0.015, sustain=0.58, release_sec=0.095):
    """Soft mellow triangle melody, counter-lead, or echo."""
    table = get_triangle_table(freq, cutoff_hz=3600.0)
    return render_wavetable_note(
        freq,
        dur_sec,
        body_table=table,
        attack_sec=attack_sec,
        decay_tau=0.55,
        sustain=sustain,
        release_sec=release_sec,
        vib_rate=4.4,
        vib_depth_cents=5.0 if dur_sec >= 0.65 else 0.0,
        vib_delay_sec=0.22,
    )


def voice_rhodes(freq, dur_sec, warm=True):
    """Electric piano with soft bell-like tine attack and warm body."""
    body = get_named_table("rhodes_body", freq)
    tine = get_named_table("rhodes_tine", freq)
    return render_wavetable_note(
        freq,
        dur_sec,
        body_table=body,
        bright_table=tine,
        bright_mix=0.20 if warm else 0.29,
        bright_tau=0.055 if warm else 0.072,
        attack_sec=0.008,
        decay_tau=1.18 if warm else 0.95,
        sustain=0.19,
        release_sec=0.15,
        detune_cents=3.5 if warm else 2.5,
    )


def voice_warm_bass(freq, dur_sec, style="cafe"):
    """Phone-speaker-friendly bass with soft 2nd harmonic and tailored pluck."""
    body = get_named_table("warm_bass_body", freq)
    if style == "upright":
        bright = get_named_table("upright_attack", freq)
        return render_wavetable_note(
            freq,
            dur_sec,
            body_table=body,
            bright_table=bright,
            bright_mix=0.42,
            bright_tau=0.072,
            attack_sec=0.010,
            decay_tau=0.45,
            sustain=0.15,
            release_sec=0.09,
        )
    if style == "pop":
        bright = get_named_table("pluck_bass_bright", freq)
        return render_wavetable_note(
            freq,
            dur_sec,
            body_table=body,
            bright_table=bright,
            bright_mix=0.50,
            bright_tau=0.060,
            attack_sec=0.005,
            decay_tau=0.28,
            sustain=0.22,
            release_sec=0.055,
        )
    if style == "acoustic":
        bright = get_named_table("upright_attack", freq)
        return render_wavetable_note(
            freq,
            dur_sec,
            body_table=body,
            bright_table=bright,
            bright_mix=0.20,
            bright_tau=0.06,
            attack_sec=0.015,
            decay_tau=0.90,
            sustain=0.28,
            release_sec=0.16,
        )
    bright = get_named_table("upright_attack", freq)
    return render_wavetable_note(
        freq,
        dur_sec,
        body_table=body,
        bright_table=bright,
        bright_mix=0.28,
        bright_tau=0.065,
        attack_sec=0.008,
        decay_tau=0.55,
        sustain=0.35,
        release_sec=0.08,
    )


def voice_soft_pad(freq, dur_sec):
    """Cozy slow-attack lullaby pad."""
    body = get_named_table("pad_soft", freq)
    return render_wavetable_note(
        freq,
        dur_sec,
        body_table=body,
        attack_sec=0.45,
        decay_tau=1.9,
        sustain=0.78,
        release_sec=0.80,
        detune_cents=8.5,
    )


def make_kick(start_hz=118.0, end_hz=52.0, dur_sec=0.17, punch=0.20):
    """Soft pitch-swept kick with subtle 2nd harmonic for phone-speaker warmth."""
    n = int(dur_sec * SR)
    out = [0.0] * n
    n_att = max(64, int(0.0035 * SR))
    n_rel = int(0.025 * SR)
    pitch_mul = math.exp(-1.0 / (0.026 * SR))
    amp_mul = math.exp(-1.0 / (0.068 * SR))
    phase = 0.0
    p_env = 1.0
    a_env = 1.0
    sin_fn = math.sin
    for i in range(n):
        freq = end_hz + (start_hz - end_hz) * p_env
        phase += TWO_PI * freq / SR
        sig = sin_fn(phase) + punch * sin_fn(2.0 * phase) * p_env
        att = (i / n_att) if i < n_att else 1.0
        rel = ((n - 1 - i) / n_rel) if i >= n - n_rel else 1.0
        out[i] = sig * a_env * att * rel
        p_env *= pitch_mul
        a_env *= amp_mul
    return out


def _filtered_noise_burst(rng, dur_sec, attack_sec, decay_tau, hp_hz, lp_hz):
    """Generate a bandpass-filtered noise burst with a smooth envelope."""
    n = int(dur_sec * SR)
    out = [0.0] * n
    n_att = max(64, int(attack_sec * SR))
    n_rel = max(160, int(0.02 * SR))
    hp_a = 1.0 / (1.0 + TWO_PI * hp_hz / SR)
    lp_a = (TWO_PI * lp_hz / SR) / (1.0 + TWO_PI * lp_hz / SR)
    decay_mul = math.exp(-1.0 / (decay_tau * SR))
    hp_y = 0.0
    hp_x_prev = 0.0
    lp_y = 0.0
    env = 1.0
    uni = rng.uniform
    for i in range(n):
        x = uni(-1.0, 1.0)
        hp_y = hp_a * (hp_y + x - hp_x_prev)
        hp_x_prev = x
        lp_y += lp_a * (hp_y - lp_y)
        att = (i / n_att) if i < n_att else 1.0
        rel = ((n - 1 - i) / n_rel) if i >= n - n_rel else 1.0
        out[i] = lp_y * env * att * rel
        env *= decay_mul
    peak = max(abs(min(out)), abs(max(out))) if out else 1.0
    if peak > 1e-9:
        inv = 1.0 / peak
        for i in range(n):
            out[i] *= inv
    return out


def make_brushed_snare(rng, dur_sec=0.14, lp_hz=3900.0):
    """Soft brushed snare with quiet warm body."""
    noise = _filtered_noise_burst(rng, dur_sec, 0.010, 0.055, 850.0, lp_hz)
    n = len(noise)
    body_mul = math.exp(-1.0 / (0.032 * SR))
    n_att = max(64, int(0.004 * SR))
    n_rel = max(160, int(0.015 * SR))
    b_env = 1.0
    w = TWO_PI * 195.0 / SR
    sin_fn = math.sin
    for i in range(n):
        att = (i / n_att) if i < n_att else 1.0
        rel = ((n - 1 - i) / n_rel) if i >= n - n_rel else 1.0
        noise[i] = 0.82 * noise[i] + 0.25 * sin_fn(w * i) * b_env * att * rel
        b_env *= body_mul
    return noise


def make_rimshot(rng):
    """Warm woody lo-fi rimshot / cross-stick."""
    dur_sec = 0.085
    n = int(dur_sec * SR)
    out = [0.0] * n
    brush = _filtered_noise_burst(rng, dur_sec, 0.003, 0.022, 1100.0, 3600.0)
    n_att = max(48, int(0.0025 * SR))
    n_rel = int(0.015 * SR)
    m1 = math.exp(-1.0 / (0.014 * SR))
    m2 = math.exp(-1.0 / (0.009 * SR))
    w1 = TWO_PI * 410.0 / SR
    w2 = TWO_PI * 860.0 / SR
    e1 = 1.0
    e2 = 1.0
    sin_fn = math.sin
    for i in range(n):
        att = (i / n_att) if i < n_att else 1.0
        rel = ((n - 1 - i) / n_rel) if i >= n - n_rel else 1.0
        wood = 0.65 * sin_fn(w1 * i) * e1 + 0.40 * sin_fn(w2 * i) * e2
        out[i] = (wood + 0.32 * brush[i]) * att * rel
        e1 *= m1
        e2 *= m2
    return out


def make_hihat(rng, dur_sec=0.050, lp_hz=6800.0):
    """Soft airy brushed hi-hat without harsh upper-treble hiss."""
    return _filtered_noise_burst(rng, dur_sec, 0.003, 0.018, 3600.0, lp_hz)


def dc_block_loop(buf, cutoff_hz=25.0):
    """Remove DC offset and sub-25 Hz rumble seamlessly across the loop boundary."""
    n = len(buf)
    if n == 0:
        return
    a = 1.0 / (1.0 + TWO_PI * cutoff_hz / SR)
    pre = min(n, 4096)
    y = 0.0
    x_prev = buf[n - pre]
    for i in range(n - pre, n):
        x = buf[i]
        y = a * (y + x - x_prev)
        x_prev = x
    for i in range(n):
        x = buf[i]
        y = a * (y + x - x_prev)
        x_prev = x
        buf[i] = y


def one_pole_lowpass_loop(buf, cutoff_hz):
    """Apply a gentle 1-pole warmth lowpass filter seamlessly across the loop boundary."""
    n = len(buf)
    if n == 0:
        return
    a = (TWO_PI * cutoff_hz / SR) / (1.0 + TWO_PI * cutoff_hz / SR)
    pre = min(n, 2048)
    y = buf[n - pre]
    for i in range(n - pre, n):
        y += a * (buf[i] - y)
    for i in range(n):
        y += a * (buf[i] - y)
        buf[i] = y


def apply_ping_pong_delay(left, right, delay_samples, feedback=0.22, wet=0.085, damp=0.46):
    """Stereo ping-pong delay with damped feedback and seamless tail wrap."""
    n = len(left)
    d = max(1, int(delay_samples))
    tail = min(n, max(d * 6, int(2.0 * SR)))
    total = n + tail

    buf_l = [0.0] * d
    buf_r = [0.0] * d
    out_l = [0.0] * total
    out_r = [0.0] * total

    d1 = 1.0 - damp
    d2 = damp
    fl = 0.0
    fr = 0.0
    idx = 0

    for i in range(n):
        dl = buf_l[idx]
        dr = buf_r[idx]
        fl = dl * d1 + fl * d2
        fr = dr * d1 + fr * d2
        buf_l[idx] = left[i] + fr * feedback
        buf_r[idx] = right[i] + fl * feedback
        out_l[i] = fl
        out_r[i] = fr
        idx += 1
        if idx == d:
            idx = 0

    for i in range(n, total):
        dl = buf_l[idx]
        dr = buf_r[idx]
        fl = dl * d1 + fl * d2
        fr = dr * d1 + fr * d2
        buf_l[idx] = fr * feedback
        buf_r[idx] = fl * feedback
        out_l[i] = fl
        out_r[i] = fr
        idx += 1
        if idx == d:
            idx = 0

    for i in range(tail):
        t = i % n
        out_l[t] += out_l[n + i]
        out_r[t] += out_r[n + i]

    for i in range(n):
        left[i] += out_l[i] * wet
        right[i] += out_r[i] * wet


def _run_damped_comb(src, out, delay_len, feedback, damp):
    """Adds the comb output to out (never overwrites it); out must be at least len(src) long."""
    buf = [0.0] * delay_len
    d1 = 1.0 - damp
    d2 = damp
    filt = 0.0
    idx = 0
    for i in range(len(src)):
        y = buf[idx]
        filt = y * d1 + filt * d2
        buf[idx] = src[i] + filt * feedback
        out[i] += y
        idx += 1
        if idx == delay_len:
            idx = 0


def _run_allpass_inplace(sig, delay_len, g=0.5):
    buf = [0.0] * delay_len
    idx = 0
    for i in range(len(sig)):
        x = sig[i]
        delayed = buf[idx]
        w = x + delayed * g
        buf[idx] = w
        sig[i] = delayed - w * g
        idx += 1
        if idx == delay_len:
            idx = 0


def apply_room_reverb(left, right, feedback=0.75, damp=0.42, wet=0.24):
    """Warm stereo room reverb (4 damped combs + 2 allpasses per channel) with wrapped tail."""
    n = len(left)
    tail = int(2.5 * SR)
    total = n + tail

    in_l = [0.0] * total
    in_r = [0.0] * total
    for i in range(n):
        l_val = left[i]
        r_val = right[i]
        in_l[i] = 0.75 * l_val + 0.25 * r_val
        in_r[i] = 0.75 * r_val + 0.25 * l_val

    wet_l = [0.0] * total
    wet_r = [0.0] * total

    for d_len in (911, 1063, 1187, 1327):
        _run_damped_comb(in_l, wet_l, d_len, feedback, damp)
    for d_len in (937, 1087, 1213, 1361):
        _run_damped_comb(in_r, wet_r, d_len, feedback, damp)

    for d_len in (163, 353):
        _run_allpass_inplace(wet_l, d_len, 0.5)
    for d_len in (179, 373):
        _run_allpass_inplace(wet_r, d_len, 0.5)

    for i in range(tail):
        t = i % n
        wet_l[t] += wet_l[n + i]
        wet_r[t] += wet_r[n + i]

    # Fold the 0.25 comb-averaging scale into wet_gain (allpass is linear)
    wet_gain = wet * 0.25
    for i in range(n):
        left[i] += wet_l[i] * wet_gain
        right[i] += wet_r[i] * wet_gain


def _choose_warm_drive(left, right, peak, default_drive=1.18):
    """Pick a gentle soft-clip drive in [1.05, 1.65] so the loops share similar loudness.

    The loudness is estimated on every 8th sample."""
    if peak <= 1e-9:
        return default_drive
    stride = 8
    sl = left[::stride]
    sr = right[::stride]
    sq_sum = 0.0
    for v in sl:
        sq_sum += v * v
    for v in sr:
        sq_sum += v * v
    count = len(sl) + len(sr)
    if count == 0:
        return default_drive
    rms_raw = math.sqrt(sq_sum / count)
    if rms_raw <= 1e-9:
        return default_drive

    lo = 1.05
    hi = 1.65
    tanh_fn = math.tanh
    best_drive = default_drive
    best_err = 1e9
    for step in range(9):
        d = lo + (hi - lo) * (step / 8.0)
        in_sc = d / peak
        out_sc = TARGET_PEAK / tanh_fn(d)
        ss = 0.0
        for v in sl:
            y = tanh_fn(v * in_sc) * out_sc
            ss += y * y
        for v in sr:
            y = tanh_fn(v * in_sc) * out_sc
            ss += y * y
        rms_est = math.sqrt(ss / count)
        err = abs(rms_est - TARGET_RMS)
        if err < best_err:
            best_err = err
            best_drive = d
    return best_drive


def master_and_save_wav(path, left, right, lpf_hz=9400.0):
    """Apply DC block, warm lowpass, gentle soft-clip (drive picked by _choose_warm_drive), -3 dBFS normalize,
    and write stereo WAV."""
    n = len(left)
    dc_block_loop(left, 25.0)
    dc_block_loop(right, 25.0)
    if lpf_hz is not None and lpf_hz < 14000.0:
        one_pole_lowpass_loop(left, lpf_hz)
        one_pole_lowpass_loop(right, lpf_hz)

    peak = max(abs(min(left)), abs(max(left)), abs(min(right)), abs(max(right))) if n > 0 else 0.0

    if peak > 1e-9:
        chosen_drive = _choose_warm_drive(left, right, peak)
        in_scale = chosen_drive / peak
        out_scale = TARGET_PEAK / math.tanh(chosen_drive)
        tanh_fn = math.tanh
        for i in range(n):
            left[i] = tanh_fn(left[i] * in_scale) * out_scale
            right[i] = tanh_fn(right[i] * in_scale) * out_scale

    pcm = array.array("h", [0]) * (n * 2)
    round_fn = round
    int_fn = int
    for i in range(n):
        lv = left[i]
        rv = right[i]
        if lv > 1.0:
            lv = 1.0
        elif lv < -1.0:
            lv = -1.0
        if rv > 1.0:
            rv = 1.0
        elif rv < -1.0:
            rv = -1.0
        idx = i * 2
        pcm[idx] = int_fn(round_fn(lv * 32767.0))
        pcm[idx + 1] = int_fn(round_fn(rv * 32767.0))

    if sys.byteorder != "little":
        pcm.byteswap()

    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())

    return n / float(SR)


class Track:
    """Seamless-looping stereo track that mixes cached notes and drums at beat positions."""

    def __init__(self, bpm, bars, beats_per_bar=4, seed=42):
        self.bpm = float(bpm)
        self.bars = int(bars)
        self.beats_per_bar = int(beats_per_bar)
        self.total_beats = self.bars * self.beats_per_bar
        self.sec_per_beat = 60.0 / self.bpm
        self.n_samples = int(round(self.total_beats * self.sec_per_beat * SR))
        self.left = [0.0] * self.n_samples
        self.right = [0.0] * self.n_samples
        self.rng = random.Random(seed)
        self._cache = {}

    def beat_to_sample(self, beat):
        return int(round(beat * self.sec_per_beat * SR))

    def mix_mono(self, samples, start_sample, gain=1.0, pan=0.0):
        """Mix a mono buffer into the stereo track with wrap-around at the loop boundary."""
        if not samples or gain == 0.0:
            return
        pan_clamped = max(-1.0, min(1.0, pan))
        angle = (pan_clamped + 1.0) * (math.pi * 0.25)
        gl = math.cos(angle) * gain
        gr = math.sin(angle) * gain

        n = self.n_samples
        left = self.left
        right = self.right
        total = len(samples)
        offset = 0
        pos = start_sample % n

        while offset < total:
            chunk = n - pos
            rem = total - offset
            if chunk > rem:
                chunk = rem
            for k in range(chunk):
                s = samples[offset + k]
                idx = pos + k
                left[idx] += s * gl
                right[idx] += s * gr
            offset += chunk
            pos = 0

    def add_note(self, voice_fn, pitch, beat, dur_beats, gain=0.2, pan=0.0, **kwargs):
        """Render (with caching) and mix a musical note at the given beat."""
        midi = note_to_midi(pitch)
        freq = midi_to_freq(midi)
        dur_sec = max(0.03, dur_beats * self.sec_per_beat)
        key = (
            voice_fn.__name__,
            round(freq, 2),
            int(round(dur_sec * SR)),
            tuple(sorted(kwargs.items())),
        )
        wave_buf = self._cache.get(key)
        if wave_buf is None:
            wave_buf = voice_fn(freq, dur_sec, **kwargs)
            self._cache[key] = wave_buf
        self.mix_mono(wave_buf, self.beat_to_sample(beat), gain=gain, pan=pan)

    def add_chord(
        self,
        voice_fn,
        pitches,
        beat,
        dur_beats,
        gain=0.1,
        pan=0.0,
        strum_sec=0.012,
        pan_spread=0.20,
        **kwargs,
    ):
        """Mix a chord with optional strum stagger and gentle stereo spread."""
        ordered = list(pitches)
        count = len(ordered)
        for idx, pitch in enumerate(ordered):
            frac = (idx / (count - 1) - 0.5) if count > 1 else 0.0
            note_pan = pan + frac * pan_spread
            start_beat = beat + (idx * strum_sec) / self.sec_per_beat
            note_dur = max(0.08, dur_beats - (idx * strum_sec) / self.sec_per_beat)
            self.add_note(voice_fn, pitch, start_beat, note_dur, gain=gain, pan=note_pan, **kwargs)

    def add_hit(self, drum_samples, beat, gain=0.25, pan=0.0):
        """Mix a precomputed drum/percussion sample at the given beat."""
        self.mix_mono(drum_samples, self.beat_to_sample(beat), gain=gain, pan=pan)

    def add_delay(self, delay_beats=0.75, feedback=0.22, wet=0.08, damp=0.46):
        delay_samples = int(round(delay_beats * self.sec_per_beat * SR))
        apply_ping_pong_delay(self.left, self.right, delay_samples, feedback=feedback, wet=wet, damp=damp)

    def add_reverb(self, feedback=0.75, damp=0.42, wet=0.24):
        apply_room_reverb(self.left, self.right, feedback=feedback, damp=damp, wet=wet)

    def save(self, path, lpf_hz=9400.0):
        return master_and_save_wav(path, self.left, self.right, lpf_hz=lpf_hz)


def add_twinkles(track, twinkles, step_beats=0.25, dur_beats=0.22, gain=0.060,
                 duty=0.50, cutoff_hz=2850.0, pan_width=0.28, swing_amt=None):
    """Add stereo-alternating pixel-art pulse twinkle arpeggios."""
    for base_beat, notes in twinkles:
        for i, pitch in enumerate(notes):
            pos = base_beat + i * step_beats
            if swing_amt is not None:
                pos = swing_beat(pos, amount=swing_amt)
            pan = -pan_width if (i % 2 == 0) else pan_width
            track.add_note(
                voice_pulse_arp, pitch, pos, dur_beats,
                gain=gain, pan=pan, duty=duty, cutoff_hz=cutoff_hz,
            )


def menu(out_dir):
    """Menu C (Pixel lullaby, call-and-response duet arrangement).
    Key: Ab major | BPM: 84 (16 bars, 45.71s)
    Progression:
      A:  Abmaj7 | Fm9 | Dbmaj7 | Eb9sus4 | Cm7 | Fm9 | Bbm9 | Eb13
      A': Abmaj7 | Cm7 | Dbmaj7 | Bbm7 - Eb9 | Abmaj7 - Fm9 | Dbmaj7 - Eb6 | Bbm9 | Eb9sus4
    Instruments: Rounded 25% pulse lead (left-center), mellow triangle lead (right-center),
      50% pulse twinkles, warm Rhodes chords, soft pad (bars 9-16), warm acoustic bass. No drums.
    Arrangement idea: Call-and-response lullaby duet where pulse poses a gentle bar-long phrase
      and triangle answers across the stereo field, before both join in warm 3rds/6ths in A'.
    """
    track = Track(bpm=84.0, bars=16, seed=1103)

    chords = [
        # Section A (bars 1-8)
        (0.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], ["Ab3", "Eb4", "C4"], "Ab2", "Eb3"),
        (4.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], ["F3", "C4", "Ab4"], "F2", "C3"),
        (8.0, 4.0, ["F3", "Ab3", "C4", "Eb4"], ["Db3", "Ab3", "F4"], "Db2", "Ab2"),
        (12.0, 4.0, ["F3", "Ab3", "Bb3", "Db4"], ["Eb3", "Bb3", "Ab4"], "Eb2", "Bb2"),
        (16.0, 4.0, ["G3", "Bb3", "C4", "Eb4"], ["C3", "G3", "Eb4"], "C2", "G2"),
        (20.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], ["F3", "C4", "Ab4"], "F2", "C3"),
        (24.0, 4.0, ["F3", "Ab3", "C4", "Db4"], ["Bb3", "F4", "Db4"], "Bb2", "F3"),
        (28.0, 4.0, ["G3", "Bb3", "C4", "F4"], ["Eb3", "Bb3", "G4"], "Eb2", "Bb2"),
        # Section A' (bars 9-16)
        (32.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], ["Ab3", "Eb4", "C4"], "Ab2", "Eb3"),
        (36.0, 4.0, ["G3", "Bb3", "C4", "Eb4"], ["C3", "G3", "Eb4"], "C2", "G2"),
        (40.0, 4.0, ["F3", "Ab3", "C4", "Eb4"], ["Db3", "Ab3", "F4"], "Db2", "Ab2"),
        (44.0, 2.0, ["F3", "Ab3", "Bb3", "Db4"], ["Bb3", "F4", "Db4"], "Bb2", "F3"),
        (46.0, 2.0, ["G3", "Bb3", "Db4", "F4"], ["Eb3", "Bb3", "G4"], "Eb2", "Bb2"),
        (48.0, 2.0, ["G3", "Ab3", "C4", "Eb4"], ["Ab3", "Eb4", "C4"], "Ab2", "Eb3"),
        (50.0, 2.0, ["G3", "Ab3", "C4", "Eb4"], ["F3", "C4", "Ab4"], "F2", "C3"),
        (52.0, 2.0, ["F3", "Ab3", "C4", "Eb4"], ["Db3", "Ab3", "F4"], "Db2", "Ab2"),
        (54.0, 2.0, ["G3", "Bb3", "C4", "Eb4"], ["Eb3", "Bb3", "G4"], "Eb2", "Bb2"),
        (56.0, 4.0, ["F3", "Ab3", "C4", "Db4"], ["Bb3", "F4", "Db4"], "Bb2", "F3"),
        (60.0, 4.0, ["F3", "Ab3", "Bb3", "Db4"], ["Eb3", "Bb3", "Ab4"], "Eb2", "Bb2"),
    ]

    for start, dur, rhodes_p, pad_p, root, fifth in chords:
        if dur >= 4.0:
            track.add_chord(
                voice_rhodes, rhodes_p, start, 3.10, gain=0.102, pan=0.0,
                strum_sec=0.024, pan_spread=0.42, warm=True,
            )
            track.add_note(voice_warm_bass, root, start, 2.10, gain=0.22, style="acoustic")
            track.add_note(voice_warm_bass, fifth, start + 2.5, 1.10, gain=0.14, style="acoustic")
        else:
            track.add_chord(
                voice_rhodes, rhodes_p, start, 1.80, gain=0.095, pan=0.0,
                strum_sec=0.018, pan_spread=0.38, warm=True,
            )
            track.add_note(voice_warm_bass, root, start, 1.60, gain=0.21, style="acoustic")
        if start >= 32.0:
            track.add_chord(
                voice_soft_pad, pad_p, start, max(1.5, dur - 0.30),
                gain=0.064, pan=0.0, strum_sec=0.0, pan_spread=0.66,
            )

    # Pulse voice (calls in A, leads duet harmony in A')
    pulse_part = [
        # Bar 1 (Abmaj7) - call
        ("Eb5", 0.0, 0.90), ("C5", 1.0, 0.45), ("Bb4", 1.5, 0.45), ("C5", 2.0, 1.40),
        # Bar 3 (Dbmaj7) - call
        ("F5", 8.0, 0.90), ("Eb5", 9.0, 0.45), ("C5", 9.5, 0.45), ("Ab4", 10.0, 1.40),
        # Bar 5 (Cm7) - call
        ("Eb5", 16.0, 0.90), ("F5", 17.0, 0.45), ("Eb5", 17.5, 0.45), ("Bb4", 18.0, 1.40),
        # Bar 7-8 (Bbm9 -> Eb13) - phrase closes together
        ("C5", 24.0, 0.90), ("Db5", 25.0, 0.90), ("F5", 26.0, 1.40),
        ("Eb5", 28.0, 1.40), ("C5", 29.5, 0.45), ("Bb4", 30.0, 1.35),
        # Bar 9 (Abmaj7) - A' brighter call
        ("Eb5", 32.0, 0.45), ("F5", 32.5, 0.45), ("G5", 33.0, 1.40),
        ("Eb5", 34.5, 0.45), ("C5", 35.0, 0.90),
        # Bar 11-15 - duet bloom in 3rds/6ths
        ("F5", 40.0, 0.90), ("Eb5", 41.0, 0.90), ("C5", 42.0, 1.40),
        ("Db5", 44.0, 0.90), ("C5", 45.0, 0.90), ("Bb4", 46.0, 1.40),
        ("C5", 48.0, 0.90), ("Eb5", 49.0, 0.90), ("F5", 50.0, 0.90), ("Eb5", 51.0, 0.85),
        ("F5", 52.0, 0.90), ("Eb5", 53.0, 0.90), ("C5", 54.0, 1.40),
        ("Db5", 56.0, 0.90), ("C5", 57.0, 0.90), ("Ab4", 58.0, 1.40),
    ]
    for pitch, beat, dur in pulse_part:
        track.add_note(
            voice_pulse_lead, pitch, beat, dur, gain=0.160, pan=-0.18,
            duty=0.25, cutoff_hz=2800.0, attack_sec=0.016, release_sec=0.11, vib_cents=6.0,
        )

    # Triangle voice (answers in A, harmonizes duet in A' and closes bar 16)
    tri_part = [
        # Bar 2 (Fm9) - answer
        ("G4", 4.0, 0.90), ("Ab4", 5.0, 0.45), ("C5", 5.5, 0.45), ("Eb5", 6.0, 1.40),
        # Bar 4 (Eb9sus4) - answer
        ("Bb4", 12.0, 0.90), ("C5", 13.0, 0.90), ("Bb4", 14.0, 1.45),
        # Bar 6 (Fm9) - answer
        ("C5", 20.0, 0.90), ("Eb5", 21.0, 0.45), ("C5", 21.5, 0.45), ("Ab4", 22.0, 1.40),
        # Bar 8 (Eb13) - joins pulse in warm 6th/3rd
        ("G4", 28.0, 1.40), ("Ab4", 29.5, 0.45), ("G4", 30.0, 1.35),
        # Bar 10 (Cm7) - high echo
        ("Bb4", 36.0, 0.45), ("C5", 36.5, 0.45), ("Eb5", 37.0, 1.40),
        ("C5", 38.5, 0.45), ("Bb4", 39.0, 0.90),
        # Bar 11-14 - sweet lower harmony to pulse
        ("Ab4", 40.0, 0.90), ("C5", 41.0, 0.90), ("Ab4", 42.0, 1.40),
        ("F4", 44.0, 0.90), ("Ab4", 45.0, 0.90), ("G4", 46.0, 1.40),
        ("Ab4", 48.0, 0.90), ("C5", 49.0, 0.90), ("C5", 50.0, 0.90), ("Ab4", 51.0, 0.85),
        ("Ab4", 52.0, 0.90), ("C5", 53.0, 0.90), ("G4", 54.0, 1.40),
        # Bar 16 (Eb9sus4) - gentle solo close back to bar 1
        ("Bb4", 60.0, 1.40), ("Ab4", 61.5, 0.45), ("Bb4", 62.0, 1.30),
    ]
    for pitch, beat, dur in tri_part:
        track.add_note(
            voice_triangle_lead, pitch, beat, dur, gain=0.165, pan=0.20,
            attack_sec=0.018, sustain=0.60, release_sec=0.12,
        )

    twinkles = [
        (14.5, ["Ab4", "Bb4", "Eb5"]),
        (30.5, ["G4", "Bb4", "C5", "Eb5"]),
        (46.5, ["G4", "Bb4", "Eb5"]),
        (62.25, ["Ab4", "C5", "Eb5"]),
    ]
    add_twinkles(track, twinkles, step_beats=0.33, dur_beats=0.26, gain=0.050, cutoff_hz=2650.0)

    track.add_delay(delay_beats=0.75, feedback=0.18, wet=0.07, damp=0.52)
    track.add_reverb(feedback=0.79, damp=0.43, wet=0.29)
    return track.save(os.path.join(out_dir, "menu.wav"), lpf_hz=9100.0)


def chill(out_dir):
    """Mellow C (Lazy cozy cafe, stop-time breaks + counter-melody arrangement).
    Key: Eb major | BPM: 88 (16 bars, 43.64s)
    Progression:
      A:  Ebmaj7 | Gm7 | Abmaj7 | Bb9sus4 | Cm9 | Gm7 | Fm9 | Bb9 (stop-time)
      A': Abmaj7 | Bb6 | Gm7 | Cm9 | Fm9 | Gm7 - Cm7 | Abmaj7 | Bb9sus4 (stop-time)
    Instruments: Rounded 25% pulse lead, singing triangle counter-melody, 50% pulse twinkles,
      warm Rhodes chords, 2nd-harmonic cafe bass, soft brushed kit (pausing on bars 8 & 16).
    Arrangement idea: Cozy Eb-major cafe stroll with airy 1-bar stop-time breaks on bars 8
      and 16 where drums and bass hold out on beat 1 while triangle and pulse twinkles sparkle.
    """
    track = Track(bpm=88.0, bars=16, seed=2103)

    chords = [
        # Section A (bars 1-8)
        (0.0, 4.0, ["G3", "Bb3", "D4", "F4"], "Eb2", "Bb2", False),
        (4.0, 4.0, ["F3", "G3", "Bb3", "D4"], "G2", "D3", False),
        (8.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], "Ab2", "Eb3", False),
        (12.0, 4.0, ["F3", "Ab3", "Bb3", "C4"], "Bb2", "F3", False),
        (16.0, 4.0, ["G3", "Bb3", "D4", "Eb4"], "C2", "G2", False),
        (20.0, 4.0, ["F3", "G3", "Bb3", "D4"], "G2", "D3", False),
        (24.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], "F2", "C3", False),
        (28.0, 4.0, ["Ab3", "C4", "D4", "F4"], "Bb2", "F3", True),
        # Section A' (bars 9-16)
        (32.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], "Ab2", "Eb3", False),
        (36.0, 4.0, ["F3", "G3", "Bb3", "D4"], "Bb2", "F3", False),
        (40.0, 4.0, ["F3", "G3", "Bb3", "D4"], "G2", "D3", False),
        (44.0, 4.0, ["G3", "Bb3", "D4", "Eb4"], "C2", "G2", False),
        (48.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], "F2", "C3", False),
        (52.0, 2.0, ["F3", "G3", "Bb3", "D4"], "G2", "D3", False),
        (54.0, 2.0, ["G3", "Bb3", "C4", "Eb4"], "C2", "G2", False),
        (56.0, 4.0, ["G3", "Ab3", "C4", "Eb4"], "Ab2", "Eb3", False),
        (60.0, 4.0, ["F3", "Ab3", "Bb3", "C4"], "Bb2", "F3", True),
    ]

    for start, dur, pitches, root, fifth, is_stop in chords:
        if is_stop:
            # Stop-time bar: warm sustained Rhodes chord + single bass hit on beat 1
            track.add_chord(
                voice_rhodes, pitches, start, 3.20, gain=0.105, pan=-0.06,
                strum_sec=0.022, pan_spread=0.40, warm=True,
            )
            track.add_note(voice_warm_bass, root, start, 1.50, gain=0.25, style="cafe")
        elif dur >= 4.0:
            track.add_chord(
                voice_rhodes, pitches, start, 2.30, gain=0.095, pan=-0.06,
                strum_sec=0.013, pan_spread=0.36, warm=True,
            )
            track.add_chord(
                voice_rhodes, pitches, start + 2.5, 1.30, gain=0.070, pan=-0.06,
                strum_sec=0.010, pan_spread=0.36, warm=True,
            )
            track.add_note(voice_warm_bass, root, start, 1.40, gain=0.25, style="cafe")
            track.add_note(voice_warm_bass, fifth, start + 1.5, 0.45, gain=0.18, style="cafe")
            track.add_note(voice_warm_bass, root, start + 2.0, 1.35, gain=0.23, style="cafe")
            track.add_note(voice_warm_bass, fifth, start + 3.5, 0.45, gain=0.17, style="cafe")
        else:
            track.add_chord(
                voice_rhodes, pitches, start, 1.80, gain=0.090, pan=-0.06,
                strum_sec=0.012, pan_spread=0.34, warm=True,
            )
            track.add_note(voice_warm_bass, root, start, 1.35, gain=0.24, style="cafe")
            track.add_note(voice_warm_bass, fifth, start + 1.5, 0.45, gain=0.17, style="cafe")

    melody = [
        # Bar 1 (Ebmaj7)
        ("G4", 0.0, 0.45), ("Bb4", 0.5, 0.45), ("D5", 1.0, 0.90),
        ("C5", 2.0, 0.90), ("Bb4", 3.0, 0.90),
        # Bar 2 (Gm7)
        ("Bb4", 4.0, 0.90), ("G4", 5.0, 0.90), ("F4", 6.0, 1.45),
        # Bar 3 (Abmaj7)
        ("G4", 8.0, 0.45), ("Ab4", 8.5, 0.45), ("C5", 9.0, 0.90),
        ("Bb4", 10.0, 0.90), ("Ab4", 11.0, 0.90),
        # Bar 4 (Bb9sus4)
        ("G4", 12.0, 0.90), ("F4", 13.0, 1.60), ("G4", 15.0, 0.45), ("Bb4", 15.5, 0.45),
        # Bar 5 (Cm9)
        ("D5", 16.0, 0.90), ("Eb5", 17.0, 0.45), ("D5", 17.5, 0.45),
        ("C5", 18.0, 0.90), ("Bb4", 19.0, 0.90),
        # Bar 6 (Gm7)
        ("D5", 20.0, 0.90), ("Bb4", 21.0, 0.90), ("G4", 22.0, 1.45),
        # Bar 7 (Fm9)
        ("Ab4", 24.0, 0.45), ("Bb4", 24.5, 0.45), ("C5", 25.0, 0.90),
        ("Eb5", 26.0, 0.90), ("C5", 27.0, 0.90),
        # Bar 8 (Bb9, stop-time): the lead rests after beat 2 so the triangle answers
        ("Bb4", 28.0, 1.25),
        # Bar 9 (Abmaj7) - A' warm re-entry
        ("Eb5", 32.0, 0.90), ("C5", 33.0, 0.45), ("Bb4", 33.5, 0.45),
        ("C5", 34.0, 0.90), ("Eb5", 35.0, 0.90),
        # Bar 10 (Bb6)
        ("F5", 36.0, 0.90), ("D5", 37.0, 0.90), ("Bb4", 38.0, 1.45),
        # Bar 11 (Gm7)
        ("D5", 40.0, 0.45), ("Eb5", 40.5, 0.45), ("F5", 41.0, 0.90),
        ("D5", 42.0, 0.90), ("Bb4", 43.0, 0.90),
        # Bar 12 (Cm9)
        ("C5", 44.0, 0.90), ("Bb4", 45.0, 0.90), ("G4", 46.0, 1.45),
        # Bar 13 (Fm9)
        ("Ab4", 48.0, 0.90), ("C5", 49.0, 0.90), ("Eb5", 50.0, 0.90), ("D5", 51.0, 0.90),
        # Bar 14 (Gm7 -> Cm7)
        ("Bb4", 52.0, 0.90), ("D5", 53.0, 0.90), ("Eb5", 54.0, 0.90), ("C5", 55.0, 0.90),
        # Bar 15 (Abmaj7)
        ("Bb4", 56.0, 0.45), ("C5", 56.5, 0.45), ("Eb5", 57.0, 0.90),
        ("C5", 58.0, 0.90), ("Bb4", 59.0, 0.90),
        # Bar 16 (Bb9sus4 - stop-time close)
        ("Ab4", 60.0, 0.90), ("G4", 61.0, 0.95),
    ]
    for pitch, beat, dur in melody:
        track.add_note(
            voice_pulse_lead, pitch, beat, dur, gain=0.180, pan=0.12,
            duty=0.25, cutoff_hz=3050.0,
        )

    # Singing triangle counter-melody (fills stop-time breaks & weaves through A')
    tri_counter = [
        # Echoes in A
        ("D5", 6.25, 0.70), ("Bb4", 7.0, 0.70),
        ("C5", 13.5, 0.65), ("Bb4", 14.25, 0.65),
        ("Bb4", 22.0, 0.90), ("G4", 23.0, 0.80),
        # Stop-time bar 8: triangle answer
        ("D5", 29.5, 0.45), ("Eb5", 30.0, 0.45), ("F5", 30.5, 0.95), ("D5", 31.5, 0.45),
        # Counter-melody weaving through A'
        ("G4", 32.0, 1.40), ("Ab4", 34.0, 1.40),
        ("D5", 36.0, 0.90), ("Bb4", 37.0, 0.90), ("G4", 38.0, 1.40),
        ("Bb4", 41.0, 0.90), ("G4", 42.0, 1.40),
        ("G4", 44.0, 0.90), ("Eb4", 46.0, 1.40),
        ("C5", 48.0, 0.90), ("Ab4", 49.0, 0.90), ("G4", 50.0, 1.40),
        ("G4", 52.0, 0.90), ("Bb4", 53.0, 0.90), ("G4", 54.0, 1.40),
        ("G4", 57.0, 0.90), ("Ab4", 58.0, 1.40),
        # Stop-time bar 16 tender float back to bar 1
        ("C5", 62.0, 0.65), ("Bb4", 62.75, 0.85),
    ]
    for pitch, beat, dur in tri_counter:
        track.add_note(voice_triangle_lead, pitch, beat, dur, gain=0.135, pan=-0.22)

    twinkles = [
        (14.5, ["Ab4", "Bb4", "C5"]),
        (29.75, ["Ab4", "C5", "D5", "F5"]),
        (46.25, ["G4", "Bb4", "D5"]),
        (61.75, ["F4", "Ab4", "Bb4", "D5"]),
    ]
    add_twinkles(track, twinkles, step_beats=0.25, dur_beats=0.24, gain=0.060, cutoff_hz=2850.0)

    kick = make_kick(start_hz=116.0, end_hz=51.0, dur_sec=0.17, punch=0.20)
    snare = make_brushed_snare(track.rng, dur_sec=0.14, lp_hz=3850.0)
    hat = make_hihat(track.rng, dur_sec=0.048, lp_hz=6600.0)

    for bar in range(track.bars):
        b = bar * 4.0
        if bar in (7, 15):
            # Stop-time break: one soft kick and hat on beat 1, then rest
            track.add_hit(kick, b + 0.0, gain=0.26, pan=0.0)
            track.add_hit(hat, b + 0.0, gain=0.055, pan=0.16)
            continue
        track.add_hit(kick, b + 0.0, gain=0.28, pan=0.0)
        track.add_hit(kick, b + 2.0, gain=0.24, pan=0.0)
        if bar % 2 == 1:
            track.add_hit(kick, b + 2.5, gain=0.13, pan=0.0)
        track.add_hit(snare, b + 1.0, gain=0.13, pan=-0.08)
        track.add_hit(snare, b + 3.0, gain=0.14, pan=-0.08)
        for step in range(8):
            pos = swing_beat(b + step * 0.5, amount=0.55)
            h_gain = 0.054 if step % 2 == 0 else 0.034
            track.add_hit(hat, pos, gain=h_gain, pan=0.16)

    track.add_delay(delay_beats=0.75, feedback=0.20, wet=0.075, damp=0.50)
    track.add_reverb(feedback=0.75, damp=0.42, wet=0.25)
    return track.save(os.path.join(out_dir, "chill.wav"), lpf_hz=9200.0)


def fever(out_dir):
    """Bouncy C (Bright upbeat Pixel cafe, call-and-response + 2-bar arp breakdown).
    Key: Bb major | BPM: 114 (16 bars, 33.68s)
    Progression:
      A:  Bbmaj7 | Gm7 | Ebmaj7 | F9 | Dm7 | Gm7 | Cm9 | F9sus4
      A': Ebmaj7 | F6 | Dm7 | Gm7 | Cm9 | Dm7 - Gm7 | Ebmaj7 - F9 | Bbmaj7 - F9sus4
    Instruments: Bright 25% pulse lead (right), triangle reply lead (left), sparkling 50% pulse
      arps, warm Rhodes comping, plucky octave bass, light four-on-the-floor kick & brushed kit.
    Arrangement idea: Playful stereo call-and-response between pulse and triangle in Section A,
      dropping into a bouncy 2-bar hi-hat/rimshot/arp/bass breakdown at bars 9-10 before the
      full beat pops joyfully back in at bar 11.
    """
    track = Track(bpm=114.0, bars=16, seed=3103)

    chords = [
        # Section A (bars 1-8)
        (0.0, 4.0, ["F3", "A3", "Bb3", "D4"], ["Bb4", "D5", "F5", "A5"], "Bb2", "Bb3", "F2"),
        (4.0, 4.0, ["F3", "G3", "Bb3", "D4"], ["G4", "Bb4", "D5", "F5"], "G2", "G3", "D3"),
        (8.0, 4.0, ["G3", "Bb3", "D4", "Eb4"], ["Eb4", "G4", "Bb4", "D5"], "Eb2", "Eb3", "Bb2"),
        (12.0, 4.0, ["Eb3", "G3", "A3", "C4"], ["F4", "A4", "C5", "G5"], "F2", "F3", "C3"),
        (16.0, 4.0, ["F3", "A3", "C4", "D4"], ["D4", "F4", "A4", "C5"], "D2", "D3", "A2"),
        (20.0, 4.0, ["F3", "G3", "Bb3", "D4"], ["G4", "Bb4", "D5", "F5"], "G2", "G3", "D3"),
        (24.0, 4.0, ["G3", "Bb3", "D4", "Eb4"], ["C5", "Eb5", "G5", "Bb5"], "C2", "C3", "G2"),
        (28.0, 4.0, ["Eb3", "G3", "Bb3", "C4"], ["F4", "Bb4", "C5", "G5"], "F2", "F3", "C3"),
        # Section A' (bars 9-16; bars 9-10 are the arp and bass breakdown)
        (32.0, 4.0, ["G3", "Bb3", "D4", "Eb4"], ["Eb5", "G5", "Bb5", "D6"], "Eb2", "Eb3", "Bb2"),
        (36.0, 4.0, ["F3", "A3", "C4", "D4"], ["F4", "A4", "C5", "D5"], "F2", "F3", "C3"),
        (40.0, 4.0, ["F3", "A3", "C4", "D4"], ["D5", "F5", "A5", "C6"], "D2", "D3", "A2"),
        (44.0, 4.0, ["F3", "G3", "Bb3", "D4"], ["G4", "Bb4", "D5", "F5"], "G2", "G3", "D3"),
        (48.0, 4.0, ["G3", "Bb3", "D4", "Eb4"], ["C5", "Eb5", "G5", "Bb5"], "C2", "C3", "G2"),
        (52.0, 2.0, ["F3", "A3", "C4", "D4"], ["D5", "F5", "A5", "C6"], "D2", "D3", "A2"),
        (54.0, 2.0, ["F3", "G3", "Bb3", "D4"], ["G4", "Bb4", "D5", "F5"], "G2", "G3", "D3"),
        (56.0, 2.0, ["G3", "Bb3", "D4", "Eb4"], ["Eb5", "G5", "Bb5", "D6"], "Eb2", "Eb3", "Bb2"),
        (58.0, 2.0, ["Eb3", "G3", "A3", "C4"], ["F4", "A4", "C5", "G5"], "F2", "F3", "C3"),
        (60.0, 2.0, ["F3", "A3", "Bb3", "D4"], ["Bb4", "D5", "F5", "A5"], "Bb2", "Bb3", "F2"),
        (62.0, 2.0, ["Eb3", "G3", "Bb3", "C4"], ["F4", "Bb4", "C5", "G5"], "F2", "F3", "C3"),
    ]

    for start, dur, rhodes_p, arp_p, root, oct_up, fifth in chords:
        in_breakdown = 32.0 <= start < 40.0
        if dur >= 4.0:
            if in_breakdown:
                # Airy beat-1 Rhodes bell chord in breakdown
                track.add_chord(
                    voice_rhodes, rhodes_p, start + 0.0, 2.40, gain=0.088, pan=-0.04,
                    strum_sec=0.014, pan_spread=0.40, warm=True,
                )
            else:
                track.add_chord(
                    voice_rhodes, rhodes_p, start + 0.0, 1.10, gain=0.086, pan=-0.04,
                    strum_sec=0.008, pan_spread=0.38, warm=False,
                )
                track.add_chord(
                    voice_rhodes, rhodes_p, start + 1.5, 1.05, gain=0.072, pan=-0.04,
                    strum_sec=0.008, pan_spread=0.38, warm=False,
                )
                track.add_chord(
                    voice_rhodes, rhodes_p, start + 3.0, 0.70, gain=0.066, pan=-0.04,
                    strum_sec=0.006, pan_spread=0.38, warm=False,
                )
            # Plucky octave bass stays groovy right through the breakdown
            track.add_note(voice_warm_bass, root, start + 0.0, 0.42, gain=0.26, style="pop")
            track.add_note(voice_warm_bass, oct_up, start + 0.5, 0.35, gain=0.19, style="pop")
            track.add_note(voice_warm_bass, root, start + 1.5, 0.42, gain=0.24, style="pop")
            track.add_note(voice_warm_bass, fifth, start + 2.0, 0.42, gain=0.22, style="pop")
            track.add_note(voice_warm_bass, oct_up, start + 2.5, 0.35, gain=0.18, style="pop")
            track.add_note(voice_warm_bass, fifth, start + 3.5, 0.38, gain=0.20, style="pop")
        else:
            track.add_chord(
                voice_rhodes, rhodes_p, start + 0.0, 1.45, gain=0.084, pan=-0.04,
                strum_sec=0.008, pan_spread=0.36, warm=False,
            )
            track.add_note(voice_warm_bass, root, start + 0.0, 0.42, gain=0.25, style="pop")
            track.add_note(voice_warm_bass, oct_up, start + 0.5, 0.35, gain=0.18, style="pop")
            track.add_note(voice_warm_bass, fifth, start + 1.5, 0.38, gain=0.21, style="pop")

        # Bubbling arps come forward in the 2-bar breakdown and sparkle through A'
        if in_breakdown or start >= 40.0 or start in (16.0, 20.0, 24.0):
            arp_gain = 0.064 if in_breakdown else 0.046
            steps = int(dur * 4) if in_breakdown else int(dur * 2)
            step_len = 0.25 if in_breakdown else 0.50
            for s in range(steps):
                p = arp_p[s % len(arp_p)]
                pan = -0.28 if (s % 2 == 0) else 0.28
                track.add_note(
                    voice_pulse_arp, p, start + s * step_len, 0.20,
                    gain=arp_gain, pan=pan, duty=0.50, cutoff_hz=3400.0,
                )

    # Pulse lead (calls in odd bars of A, breakdown bar 9, leads bars 11-16)
    pulse_notes = [
        # Bar 1 (Bbmaj7) - call
        ("D5", 0.0, 0.42), ("F5", 0.5, 0.42), ("D5", 1.0, 0.42),
        ("Bb4", 1.5, 0.42), ("C5", 2.0, 0.85),
        # Bar 3 (Ebmaj7) - call
        ("G5", 8.0, 0.42), ("F5", 8.5, 0.42), ("Eb5", 9.0, 0.85),
        ("D5", 10.0, 0.42), ("C5", 10.5, 0.42), ("Bb4", 11.0, 0.85),
        # Bar 5 (Dm7) - call
        ("F5", 16.0, 0.42), ("G5", 16.5, 0.42), ("A5", 17.0, 0.85),
        ("F5", 18.0, 0.42), ("D5", 18.5, 0.85),
        # Bar 7-8 (Cm9 -> F9sus4) - together
        ("Eb5", 24.0, 0.42), ("F5", 24.5, 0.42), ("G5", 25.0, 0.85),
        ("F5", 26.0, 0.42), ("Eb5", 26.5, 0.42), ("D5", 27.0, 0.85),
        ("C5", 28.0, 1.35), ("Bb4", 29.5, 0.42), ("C5", 30.0, 0.85),
        # Bar 9 (Ebmaj7) - breakdown call
        ("Bb4", 32.0, 0.42), ("D5", 32.5, 0.42), ("G5", 33.0, 0.85),
        ("F5", 34.0, 0.42), ("Eb5", 34.5, 0.85),
        # Bar 11 (Dm7): full beat returns
        ("A5", 40.0, 0.42), ("G5", 40.5, 0.42), ("F5", 41.0, 0.85),
        ("D5", 42.0, 0.42), ("F5", 42.5, 0.42), ("G5", 43.0, 0.85),
        # Bar 12 (Gm7)
        ("F5", 44.0, 0.42), ("D5", 44.5, 0.42), ("Bb4", 45.0, 1.35), ("D5", 47.0, 0.85),
        # Bar 13 (Cm9)
        ("Eb5", 48.0, 0.42), ("F5", 48.5, 0.42), ("G5", 49.0, 0.85),
        ("Bb5", 50.0, 0.42), ("G5", 50.5, 0.42), ("F5", 51.0, 0.85),
        # Bar 14 (Dm7 -> Gm7)
        ("F5", 52.0, 0.42), ("D5", 52.5, 0.42), ("C5", 53.0, 0.85),
        ("D5", 54.0, 0.42), ("F5", 54.5, 0.42), ("G5", 55.0, 0.85),
        # Bar 15 (Ebmaj7 -> F9)
        ("G5", 56.0, 0.42), ("F5", 56.5, 0.42), ("Eb5", 57.0, 0.85),
        ("D5", 58.0, 0.42), ("C5", 58.5, 0.42), ("D5", 59.0, 0.85),
        # Bar 16 (Bbmaj7 -> F9sus4)
        ("Bb4", 60.0, 0.85), ("D5", 61.0, 0.85), ("C5", 62.0, 0.85), ("Bb4", 63.0, 0.75),
    ]
    for pitch, beat, dur in pulse_notes:
        track.add_note(
            voice_pulse_lead, pitch, beat, dur, gain=0.175, pan=0.18,
            duty=0.25, cutoff_hz=4150.0, decay_tau=0.34, sustain=0.52, release_sec=0.06,
        )

    # Triangle reply lead (answers even bars of A, breakdown bar 10, harmonizes bars 11-16)
    tri_notes = [
        # Bar 2 (Gm7) - reply
        ("D5", 4.0, 0.42), ("F5", 4.5, 0.42), ("G5", 5.0, 0.85),
        ("F5", 6.0, 0.42), ("D5", 6.5, 0.85),
        # Bar 4 (F9) - reply
        ("C5", 12.0, 0.42), ("D5", 12.5, 0.42), ("Eb5", 13.0, 0.85), ("C5", 14.0, 1.25),
        # Bar 6 (Gm7) - reply
        ("Bb4", 20.0, 0.42), ("C5", 20.5, 0.42), ("D5", 21.0, 0.85),
        ("F5", 22.0, 0.42), ("D5", 22.5, 0.85),
        # Bar 7-8 harmony
        ("Bb4", 25.0, 0.85), ("G4", 28.0, 1.35),
        # Bar 10 (F6): breakdown reply
        ("D5", 36.0, 0.42), ("C5", 36.5, 0.42), ("D5", 37.0, 0.85),
        ("F5", 38.0, 0.85), ("G5", 39.0, 0.75),
        # Bars 11-16 warm harmony
        ("C5", 41.0, 0.85), ("Bb4", 43.0, 0.85), ("G4", 45.0, 1.20),
        ("G4", 49.0, 0.85), ("D5", 51.0, 0.85), ("A4", 53.0, 0.85), ("Bb4", 55.0, 0.85),
        ("Bb4", 57.0, 0.85), ("A4", 59.0, 0.85), ("F4", 60.0, 0.85), ("G4", 62.0, 0.85),
    ]
    for pitch, beat, dur in tri_notes:
        track.add_note(voice_triangle_lead, pitch, beat, dur, gain=0.155, pan=-0.20)

    twinkles = [
        (30.75, ["G4", "Bb4", "C5", "Eb5"]),
        (63.0, ["F4", "Bb4", "C5", "D5"]),
    ]
    add_twinkles(track, twinkles, step_beats=0.25, dur_beats=0.20, gain=0.055, cutoff_hz=3400.0)

    kick = make_kick(start_hz=140.0, end_hz=55.0, dur_sec=0.14, punch=0.21)
    snare = make_brushed_snare(track.rng, dur_sec=0.13, lp_hz=4500.0)
    rim = make_rimshot(track.rng)
    hat = make_hihat(track.rng, dur_sec=0.042, lp_hz=7400.0)

    for bar in range(track.bars):
        b = bar * 4.0
        if bar in (8, 9):
            # 2-bar breakdown: rimshot + airy hi-hat only
            track.add_hit(rim, b + 1.0, gain=0.12, pan=-0.12)
            track.add_hit(rim, b + 3.0, gain=0.13, pan=-0.12)
            if bar == 9:
                track.add_hit(snare, b + 3.5, gain=0.11, pan=-0.06)
            for step in range(8):
                h_gain = 0.052 if step % 2 == 0 else 0.032
                track.add_hit(hat, b + step * 0.5, gain=h_gain, pan=0.18)
            continue
        track.add_hit(kick, b + 0.0, gain=0.27, pan=0.0)
        track.add_hit(kick, b + 1.0, gain=0.17, pan=0.0)
        track.add_hit(kick, b + 2.0, gain=0.25, pan=0.0)
        track.add_hit(kick, b + 3.0, gain=0.17, pan=0.0)
        track.add_hit(snare, b + 1.0, gain=0.15, pan=-0.06)
        track.add_hit(snare, b + 3.0, gain=0.16, pan=-0.06)
        for step in range(8):
            h_gain = 0.056 if step % 2 == 0 else 0.038
            track.add_hit(hat, b + step * 0.5, gain=h_gain, pan=0.18)

    track.add_delay(delay_beats=0.75, feedback=0.22, wet=0.075, damp=0.42)
    track.add_reverb(feedback=0.73, damp=0.38, wet=0.22)
    return track.save(os.path.join(out_dir, "fever.wav"), lpf_hz=9750.0)


def hip(out_dir):
    """Groovy C (Swung Pixel cafe, 2-bar trading licks + bass-and-brushes pocket break).
    Key: A major | BPM: 100, swing 0.59 (16 bars, 38.40s)
    Progression:
      A:  Amaj7 | F#m7 | Bm9 | E13 | C#m7 | F#m7 | Bm9 | E9
      A': Dmaj7 | C#m7 | Bm9 | E13 | Amaj7 - F#m7 | Dmaj7 - C#m7 | Bm9 | E9sus4
    Instruments: Chippy 25% pulse lead with ping-pong echoes, mellow triangle lead trading
      2-bar licks, 50% pulse twinkles, swung Rhodes stabs, walking upright bass, swung brushes.
    Arrangement idea: Upbeat swung strut in A major where pulse and triangle trade 2-bar licks
      in A, drop into a cheeky 2-bar walking-bass & brushes spotlight pocket at bars 11-12,
      then unite in bright 3rd/6th harmony for the final 4 bars.
    """
    track = Track(bpm=100.0, bars=16, seed=4103)
    sw = lambda b: swing_beat(b, amount=0.59)

    chords = [
        # Section A (bars 1-8)
        (0.0, 4.0, ["G#3", "A3", "C#4", "E4"], ["A2", "C#3", "E3", "G#2"]),
        (4.0, 4.0, ["E3", "F#3", "A3", "C#4"], ["F#2", "A2", "C#3", "A2"]),
        (8.0, 4.0, ["A3", "B3", "C#4", "D4"], ["B2", "D3", "F#2", "A2"]),
        (12.0, 4.0, ["G#3", "C#4", "D4", "F#4"], ["E2", "G#2", "B2", "D3"]),
        (16.0, 4.0, ["G#3", "B3", "C#4", "E4"], ["C#2", "E2", "G#2", "B2"]),
        (20.0, 4.0, ["E3", "F#3", "A3", "C#4"], ["F#2", "A2", "C#3", "A2"]),
        (24.0, 4.0, ["A3", "B3", "C#4", "D4"], ["B2", "D3", "F#2", "A2"]),
        (28.0, 4.0, ["G#3", "B3", "D4", "F#4"], ["E2", "G#2", "B2", "C#3"]),
        # Section A' (bars 9-16; bars 11-12 are the bass and brushes break)
        (32.0, 4.0, ["F#3", "A3", "C#4", "E4"], ["D2", "F#2", "A2", "B2"]),
        (36.0, 4.0, ["G#3", "B3", "C#4", "E4"], ["C#2", "E2", "G#2", "A2"]),
        (40.0, 4.0, ["A3", "B3", "C#4", "D4"], ["B2", "D3", "F#2", "A2"]),
        (44.0, 4.0, ["G#3", "C#4", "D4", "F#4"], ["E2", "G#2", "B2", "D3"]),
        (48.0, 2.0, ["G#3", "A3", "C#4", "E4"], ["A2", "C#3"]),
        (50.0, 2.0, ["E3", "F#3", "A3", "C#4"], ["F#2", "A2"]),
        (52.0, 2.0, ["F#3", "A3", "C#4", "E4"], ["D2", "F#2"]),
        (54.0, 2.0, ["G#3", "B3", "C#4", "E4"], ["C#2", "E2"]),
        (56.0, 4.0, ["A3", "B3", "C#4", "D4"], ["B2", "D3", "F#2", "A2"]),
        (60.0, 4.0, ["A3", "B3", "D4", "F#4"], ["E2", "A2", "B2", "G#2"]),
    ]

    for start, dur, pitches, walk in chords:
        in_pocket_break = 40.0 <= start < 48.0
        if in_pocket_break:
            # Sparse beat-1 Rhodes tap so walking bass & swung brushes take the spotlight
            track.add_chord(
                voice_rhodes, pitches, start, 0.70, gain=0.075, pan=-0.06,
                strum_sec=0.010, pan_spread=0.34, warm=True,
            )
        elif dur >= 4.0:
            track.add_chord(
                voice_rhodes, pitches, start, 1.75, gain=0.092, pan=-0.06,
                strum_sec=0.014, pan_spread=0.36, warm=True,
            )
            track.add_chord(
                voice_rhodes, pitches, sw(start + 2.5), 1.10, gain=0.070, pan=-0.06,
                strum_sec=0.011, pan_spread=0.36, warm=True,
            )
        else:
            track.add_chord(
                voice_rhodes, pitches, start, 1.60, gain=0.090, pan=-0.06,
                strum_sec=0.012, pan_spread=0.34, warm=True,
            )
        for step, b_pitch in enumerate(walk):
            b_gain = 0.28 if in_pocket_break else (0.26 if step == 0 else 0.22)
            track.add_note(
                voice_warm_bass, b_pitch, start + step, 0.88, gain=b_gain, pan=0.0, style="upright"
            )

    # Chippy 25% pulse lead: bars 1-2, 5-6, 9-10, bar 11 wink, bars 13-16 lead
    pulse_notes = [
        # Bars 1-2 (Amaj7 | F#m7) - Pulse lick
        ("C#5", 0.0, 0.40), ("E5", 0.5, 0.40), ("F#5", 1.0, 0.85),
        ("E5", 2.0, 0.40), ("C#5", 2.5, 0.85),
        ("B4", 4.0, 0.40), ("C#5", 4.5, 0.40), ("E5", 5.0, 0.85), ("C#5", 6.0, 0.95),
        # Bars 5-6 (C#m7 | F#m7) - Pulse lick
        ("G#4", 16.0, 0.40), ("B4", 16.5, 0.40), ("E5", 17.0, 0.85),
        ("C#5", 18.0, 0.40), ("B4", 18.5, 0.85),
        ("A4", 20.0, 0.40), ("C#5", 20.5, 0.40), ("E5", 21.0, 0.85), ("F#5", 22.0, 0.95),
        # Bar 8 join
        ("E5", 28.0, 0.40), ("F#5", 28.5, 0.40), ("E5", 29.0, 0.85), ("B4", 30.0, 1.05),
        # Bars 9-10 (Dmaj7 | C#m7) - A' bright climb
        ("F#5", 32.0, 0.40), ("E5", 32.5, 0.40), ("D5", 33.0, 0.40),
        ("E5", 33.5, 0.40), ("F#5", 34.0, 0.85), ("A5", 35.0, 0.45),
        ("G#5", 36.0, 0.40), ("F#5", 36.5, 0.40), ("E5", 37.0, 0.85), ("C#5", 38.0, 1.05),
        # Bar 11 (Bm9): pocket break
        ("D5", 40.0, 0.35), ("F#5", 40.5, 0.42),
        # Bars 13-16
        ("E5", 48.0, 0.40), ("F#5", 48.5, 0.40), ("A5", 49.0, 0.85),
        ("F#5", 50.0, 0.40), ("E5", 50.5, 0.85),
        ("F#5", 52.0, 0.40), ("E5", 52.5, 0.40), ("D5", 53.0, 0.85),
        ("E5", 54.0, 0.40), ("C#5", 54.5, 0.85),
        ("D5", 56.0, 0.40), ("C#5", 56.5, 0.40), ("B4", 57.0, 0.85),
        ("D5", 58.0, 0.40), ("F#5", 58.5, 0.85),
        ("E5", 60.0, 0.40), ("D5", 60.5, 0.40), ("B4", 61.0, 1.25),
    ]
    for pitch, beat, dur in pulse_notes:
        track.add_note(
            voice_pulse_lead, pitch, sw(beat), dur, gain=0.175, pan=0.18,
            duty=0.25, cutoff_hz=3700.0, decay_tau=0.31, sustain=0.48, release_sec=0.065,
        )

    # Triangle trades 2-bar licks (bars 3-4, 7-8), winks in bar 12, harmonizes finale bars 13-16
    tri_notes = [
        # Bars 3-4 (Bm9 | E13) - Triangle reply lick
        ("D5", 8.0, 0.40), ("E5", 8.5, 0.40), ("F#5", 9.0, 0.85),
        ("A5", 10.0, 0.40), ("F#5", 10.5, 0.85),
        ("E5", 12.0, 0.40), ("D5", 12.5, 0.40), ("C#5", 13.0, 0.85), ("B4", 14.0, 0.95),
        # Bars 7-8 (Bm9 | E9) - Triangle reply
        ("D5", 24.0, 0.40), ("F#5", 24.5, 0.40), ("A5", 25.0, 0.85),
        ("F#5", 26.0, 0.40), ("D5", 26.5, 0.85),
        ("B4", 28.0, 0.40), ("D5", 28.5, 0.40), ("B4", 29.0, 0.85), ("G#4", 30.0, 1.05),
        # Bar 12 (E13): pocket break, pickup into bar 13
        ("E5", 44.0, 0.35), ("G#5", 44.5, 0.42),
        ("B4", 47.0, 0.40), ("C#5", 47.5, 0.40),
        # Bars 13-16 - sweet lower 3rd/6th harmony with pulse
        ("C#5", 48.0, 0.40), ("D5", 48.5, 0.40), ("E5", 49.0, 0.85),
        ("C#5", 50.0, 0.40), ("A4", 50.5, 0.85),
        ("D5", 52.0, 0.40), ("C#5", 52.5, 0.40), ("A4", 53.0, 0.85),
        ("B4", 54.0, 0.40), ("G#4", 54.5, 0.85),
        ("B4", 56.0, 0.40), ("A4", 56.5, 0.40), ("F#4", 57.0, 0.85),
        ("A4", 58.0, 0.40), ("D5", 58.5, 0.85),
        ("B4", 60.0, 0.40), ("A4", 60.5, 0.40), ("G#4", 61.0, 1.25),
    ]
    for pitch, beat, dur in tri_notes:
        track.add_note(voice_triangle_lead, pitch, sw(beat), dur, gain=0.155, pan=-0.20)

    twinkles = [
        (14.5, ["B4", "C#5", "F#5"]),
        (30.5, ["B4", "D5", "F#5"]),
        (42.5, ["A4", "B4", "D5", "F#5"]),
        (45.5, ["G#4", "B4", "C#5", "F#5"]),
        (62.5, ["A4", "B4", "E5"]),
    ]
    add_twinkles(track, twinkles, step_beats=0.25, dur_beats=0.20, gain=0.056, cutoff_hz=3200.0, swing_amt=0.59)

    kick = make_kick(start_hz=118.0, end_hz=50.0, dur_sec=0.16, punch=0.21)
    snare = make_brushed_snare(track.rng, dur_sec=0.14, lp_hz=4200.0)
    rim = make_rimshot(track.rng)
    hat = make_hihat(track.rng, dur_sec=0.050, lp_hz=6800.0)

    for bar in range(track.bars):
        b = bar * 4.0
        track.add_hit(kick, b + 0.0, gain=0.27, pan=0.0)
        track.add_hit(kick, sw(b + 1.5), gain=0.14, pan=0.0)
        if bar % 2 == 0:
            track.add_hit(kick, sw(b + 2.5), gain=0.20, pan=0.0)
        else:
            track.add_hit(kick, b + 2.0, gain=0.21, pan=0.0)
            track.add_hit(kick, sw(b + 3.5), gain=0.13, pan=0.0)
        if bar in (10, 11):
            # Extra-crisp brushed pocket during bass-and-drums spotlight
            track.add_hit(rim, b + 1.0, gain=0.14, pan=-0.10)
            track.add_hit(snare, b + 3.0, gain=0.16, pan=-0.06)
            track.add_hit(snare, sw(b + 3.5), gain=0.08, pan=-0.06)
        else:
            track.add_hit(snare, b + 1.0, gain=0.15, pan=-0.08)
            track.add_hit(snare, b + 3.0, gain=0.16, pan=-0.08)
        for h_beat, h_gain in (
            (0.0, 0.056), (1.0, 0.064), (1.5, 0.044),
            (2.0, 0.052), (3.0, 0.066), (3.5, 0.046),
        ):
            track.add_hit(hat, sw(b + h_beat), gain=h_gain, pan=0.18)

    track.add_delay(delay_beats=0.75, feedback=0.24, wet=0.10, damp=0.44)
    track.add_reverb(feedback=0.74, damp=0.41, wet=0.24)
    return track.save(os.path.join(out_dir, "hip.wav"), lpf_hz=9500.0)


def moonlight_purr(out_dir):
    """Secret song (PAP-45, the 3-star reward at 50 pictures): Moonlight Purr, a pixel lullaby for night owls.
    Key: F major | BPM: 80 (16 bars, 48.00s)
    Progression:
      A:  Fmaj7 | Dm9 | Bbmaj7 | C9sus4 | Am7 | Dm7 | Gm9 | C13
      A': Bbmaj7 | Am7 | Gm7 | C9 | Fmaj7 - Dm7 | Bbmaj7 - C7 | Gm9 | C9sus4
    Instruments: mellow triangle lead (A), rounded 25% pulse lead with the triangle a third or sixth below (A'),
      music-box pulse twinkles, warm Rhodes, soft pad, acoustic bass, and from bar 5 the lightest brushes.
    Arrangement idea: the triangle hums a slow lullaby alone over Rhodes, then the pulse takes the tune an
      octave of brightness higher while the triangle sings under it, and both settle back on C9sus4 to loop.
    """
    track = Track(bpm=80.0, bars=16, seed=4507)

    chords = [
        (0.0, 4.0, ["E3", "F3", "A3", "C4"], ["F3", "C4", "A4"], "F2", "C3"),
        (4.0, 4.0, ["F3", "A3", "C4", "E4"], ["D3", "A3", "F4"], "D2", "A2"),
        (8.0, 4.0, ["F3", "A3", "Bb3", "D4"], ["Bb2", "F3", "D4"], "Bb2", "F3"),
        (12.0, 4.0, ["F3", "G3", "Bb3", "D4"], ["C3", "G3", "F4"], "C2", "G2"),
        (16.0, 4.0, ["G3", "A3", "C4", "E4"], ["A3", "E4", "C5"], "A2", "E3"),
        (20.0, 4.0, ["F3", "A3", "C4", "D4"], ["D3", "A3", "F4"], "D2", "A2"),
        (24.0, 4.0, ["F3", "A3", "Bb3", "D4"], ["G3", "D4", "Bb4"], "G2", "D3"),
        (28.0, 4.0, ["E3", "A3", "Bb3", "D4"], ["C3", "G3", "E4"], "C2", "G2"),
        (32.0, 4.0, ["F3", "A3", "Bb3", "D4"], ["Bb2", "F3", "D4"], "Bb2", "F3"),
        (36.0, 4.0, ["G3", "A3", "C4", "E4"], ["A3", "E4", "C5"], "A2", "E3"),
        (40.0, 4.0, ["F3", "G3", "Bb3", "D4"], ["G3", "D4", "Bb4"], "G2", "D3"),
        (44.0, 4.0, ["E3", "G3", "Bb3", "D4"], ["C3", "G3", "E4"], "C2", "G2"),
        (48.0, 2.0, ["E3", "F3", "A3", "C4"], ["F3", "C4", "A4"], "F2", "C3"),
        (50.0, 2.0, ["F3", "A3", "C4", "D4"], ["D3", "A3", "F4"], "D2", "A2"),
        (52.0, 2.0, ["F3", "A3", "Bb3", "D4"], ["Bb2", "F3", "D4"], "Bb2", "F3"),
        (54.0, 2.0, ["E3", "G3", "Bb3", "C4"], ["C3", "G3", "E4"], "C2", "G2"),
        (56.0, 4.0, ["F3", "A3", "Bb3", "D4"], ["G3", "D4", "Bb4"], "G2", "D3"),
        (60.0, 4.0, ["F3", "G3", "Bb3", "D4"], ["C3", "G3", "F4"], "C2", "G2"),
    ]

    for start, dur, rhodes_p, pad_p, root, fifth in chords:
        if dur >= 4.0:
            track.add_chord(
                voice_rhodes, rhodes_p, start, 3.20, gain=0.100, pan=0.0,
                strum_sec=0.026, pan_spread=0.44, warm=True,
            )
            track.add_note(voice_warm_bass, root, start, 2.20, gain=0.21, style="acoustic")
            track.add_note(voice_warm_bass, fifth, start + 2.5, 1.20, gain=0.13, style="acoustic")
        else:
            track.add_chord(
                voice_rhodes, rhodes_p, start, 1.85, gain=0.094, pan=0.0,
                strum_sec=0.020, pan_spread=0.40, warm=True,
            )
            track.add_note(voice_warm_bass, root, start, 1.65, gain=0.20, style="acoustic")
        track.add_chord(
            voice_soft_pad, pad_p, start, max(1.5, dur - 0.25),
            gain=0.050 if start < 32.0 else 0.066, pan=0.0, strum_sec=0.0, pan_spread=0.70,
        )

    tri_tune = [
        ("C5", 0.0, 1.40), ("A4", 1.5, 0.45), ("G4", 2.0, 0.45), ("A4", 2.5, 1.40),
        ("F4", 4.0, 0.90), ("A4", 5.0, 0.90), ("E5", 6.0, 1.80),
        ("D5", 8.0, 0.90), ("C5", 9.0, 0.45), ("Bb4", 9.5, 0.45), ("A4", 10.0, 1.80),
        ("G4", 12.0, 0.90), ("Bb4", 13.0, 0.90), ("C5", 14.0, 1.80),
        ("E5", 16.0, 1.40), ("D5", 17.5, 0.45), ("C5", 18.0, 0.90), ("G4", 19.0, 0.90),
        ("A4", 20.0, 1.40), ("C5", 21.5, 0.45), ("D5", 22.0, 1.80),
        ("Bb4", 24.0, 0.90), ("D5", 25.0, 0.90), ("F5", 26.0, 1.40), ("D5", 27.5, 0.45),
        ("E5", 28.0, 1.80), ("C5", 30.0, 0.90), ("G4", 31.0, 0.90),
    ]
    tri_harmony = [
        ("D5", 32.0, 0.90), ("Bb4", 33.0, 0.45), ("A4", 33.5, 0.45), ("Bb4", 34.0, 1.80),
        ("C5", 36.0, 0.90), ("A4", 37.0, 0.45), ("E4", 37.5, 0.45), ("A4", 38.0, 1.80),
        ("Bb4", 40.0, 0.90), ("G4", 41.0, 0.90), ("D4", 42.0, 0.90), ("F4", 43.0, 0.90),
        ("G4", 44.0, 0.90), ("G4", 45.0, 0.90), ("Bb4", 46.0, 0.90), ("C5", 47.0, 0.90),
        ("C5", 48.0, 0.90), ("C5", 49.0, 0.90), ("A4", 50.0, 0.90), ("A4", 51.0, 0.90),
        ("Bb4", 52.0, 0.90), ("A4", 53.0, 0.90), ("F4", 54.0, 0.90), ("E4", 55.0, 0.90),
        ("F4", 56.0, 0.90), ("G4", 57.0, 0.90), ("Bb4", 58.0, 1.80),
    ]
    for part, gain in ((tri_tune, 0.170), (tri_harmony, 0.120)):
        for pitch, beat, dur in part:
            track.add_note(
                voice_triangle_lead, pitch, beat, dur, gain=gain, pan=0.18,
                attack_sec=0.020, sustain=0.60, release_sec=0.13,
            )

    pulse_tune = [
        ("F5", 32.0, 0.90), ("D5", 33.0, 0.45), ("C5", 33.5, 0.45), ("D5", 34.0, 1.80),
        ("E5", 36.0, 0.90), ("C5", 37.0, 0.45), ("A4", 37.5, 0.45), ("C5", 38.0, 1.80),
        ("D5", 40.0, 0.90), ("Bb4", 41.0, 0.90), ("G4", 42.0, 0.90), ("A4", 43.0, 0.90),
        ("Bb4", 44.0, 0.90), ("C5", 45.0, 0.90), ("D5", 46.0, 0.90), ("E5", 47.0, 0.90),
        ("F5", 48.0, 0.90), ("E5", 49.0, 0.90), ("D5", 50.0, 0.90), ("C5", 51.0, 0.90),
        ("D5", 52.0, 0.90), ("C5", 53.0, 0.90), ("Bb4", 54.0, 0.90), ("G4", 55.0, 0.90),
        ("A4", 56.0, 0.90), ("Bb4", 57.0, 0.90), ("D5", 58.0, 1.80),
        ("C5", 60.0, 1.40), ("Bb4", 61.5, 0.45), ("G4", 62.0, 1.70),
    ]
    for pitch, beat, dur in pulse_tune:
        track.add_note(
            voice_pulse_lead, pitch, beat, dur, gain=0.150, pan=-0.18,
            duty=0.25, cutoff_hz=2700.0, attack_sec=0.018, release_sec=0.12, vib_cents=6.0,
        )

    twinkles = [
        (6.5, ["A4", "C5", "E5"]),
        (14.5, ["G4", "Bb4", "C5", "F5"]),
        (22.5, ["F4", "A4", "D5"]),
        (30.5, ["E4", "G4", "Bb4", "C5"]),
        (38.5, ["E4", "A4", "C5"]),
        (46.5, ["G4", "Bb4", "E5"]),
        (54.5, ["F4", "Bb4", "D5"]),
        (62.25, ["F4", "G4", "Bb4", "D5"]),
    ]
    add_twinkles(track, twinkles, step_beats=0.33, dur_beats=0.28, gain=0.048, cutoff_hz=2600.0)

    kick = make_kick(start_hz=110.0, end_hz=50.0, dur_sec=0.15, punch=0.16)
    snare = make_brushed_snare(track.rng, dur_sec=0.13, lp_hz=3600.0)
    hat = make_hihat(track.rng, dur_sec=0.045, lp_hz=6200.0)
    for bar in range(4, track.bars):
        b = bar * 4.0
        track.add_hit(kick, b + 0.0, gain=0.17, pan=0.0)
        track.add_hit(kick, b + 2.5, gain=0.09, pan=0.0)
        track.add_hit(snare, b + 1.0, gain=0.085, pan=-0.08)
        track.add_hit(snare, b + 3.0, gain=0.095, pan=-0.08)
        for h_beat in (0.0, 1.0, 2.0, 3.0):
            track.add_hit(hat, b + h_beat, gain=0.032, pan=0.18)

    track.add_delay(delay_beats=0.75, feedback=0.20, wet=0.08, damp=0.52)
    track.add_reverb(feedback=0.80, damp=0.44, wet=0.30)
    return track.save(os.path.join(out_dir, "moonlight-purr.wav"), lpf_hz=9000.0)


SONGS = [('menu', menu), ('chill', chill), ('fever', fever), ('hip', hip)]

# Songs a reward unlocks (PAP-45). Not rendered by default: name them, like the course songs.
SECRET_SONGS = [('moonlight-purr', moonlight_purr)]


def all_songs():
    """The Pixel café loops, the secret song (PAP-45), the special courses' loops from course_music.py (PAP-132), then
    the café jukebox's course songs from jukebox_music.py (PAP-47)."""
    here = os.path.dirname(os.path.abspath(__file__))
    if here not in sys.path:
        sys.path.insert(0, here)  # python3 -I leaves the script's folder off the path
    import course_music
    import jukebox_music
    return SONGS + SECRET_SONGS + course_music.SONGS + jukebox_music.SONGS


if __name__ == '__main__':
    if len(sys.argv) < 2:
        raise SystemExit('usage: compose_music.py <out-dir> [song ids; default: the four Pixel café loops]')
    out = sys.argv[1]
    songs = all_songs()
    names = [name for name, _ in songs]
    wanted = sys.argv[2:] or [name for name, _ in SONGS]
    unknown = [w for w in wanted if w not in names]
    if unknown:
        raise SystemExit(f"unknown song {', '.join(unknown)}; choose from {', '.join(names)}")
    os.makedirs(out, exist_ok=True)
    for name, fn in songs:
        if name not in wanted:
            continue
        seconds = fn(out)
        print(name, round(seconds, 1), 's', flush=True)
