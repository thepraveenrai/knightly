"""Builds Knightly's move sounds (assets/sounds/*.wav) from Kenney's
"Impact Sounds" pack (CC0, https://kenney.nl/assets/impact-sounds).

Usage (needs: pip install soundfile numpy):
    python tool/build_sounds.py <path/to/kenney_impact-sounds/Audio>

Each sound is trimmed to start exactly on the hit, faded out so nothing
rings on, levelled, and written as 44.1 kHz 16-bit mono WAV (plays on both
Android and iOS, unlike the pack's Ogg Vorbis files).
"""
import os
import sys

import numpy as np
import soundfile as sf

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')


def load(src, name):
    x, sr = sf.read(os.path.join(src, name + '.ogg'), always_2d=True)
    x = x.mean(axis=1)
    if sr != RATE:
        raise SystemExit(f'{name}: unexpected sample rate {sr}')
    return x


def shape(x, max_ms, fade_ms, gain_db, floor_db=-50, drive=None):
    """Start on the hit, cut the tail below floor_db, fade out, set level.

    [drive] adds gentle tanh saturation, raising perceived loudness of
    very short sounds on phone speakers while keeping the same peak.
    """
    peak = np.max(np.abs(x)) or 1.0
    env = np.abs(x) / peak
    start = max(0, int(np.argmax(env > 0.02)) - int(0.002 * RATE))
    x = x[start:]
    env = env[start:]
    above = np.where(env > 10 ** (floor_db / 20))[0]
    end = min(len(x), (above[-1] + 1) if len(above) else len(x),
              int(max_ms / 1000 * RATE))
    x = x[:end].copy()
    fade = min(len(x), int(fade_ms / 1000 * RATE))
    if fade:
        x[-fade:] *= np.linspace(1, 0, fade) ** 2
    if drive:
        x = np.tanh(drive * x / (np.max(np.abs(x)) or 1.0))
    x *= 10 ** (gain_db / 20) / (np.max(np.abs(x)) or 1.0)
    return x


def _biquad(x, b, a):
    """Direct-form I biquad filter."""
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    b0, b1, b2 = (v / a[0] for v in b)
    a1, a2 = a[1] / a[0], a[2] / a[0]
    for i, xi in enumerate(x):
        yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, xi, y1, yi
        y[i] = yi
    return y


def highpass(x, fc, q=0.707):
    """Removes the low 'body' so the knock reads as a sharp click."""
    w = 2 * np.pi * fc / RATE
    al = np.sin(w) / (2 * q)
    c = np.cos(w)
    return _biquad(x, [(1 + c) / 2, -(1 + c), (1 + c) / 2],
                   [1 + al, -2 * c, 1 - al])


def presence(x, fc, gain_db, q=0.9):
    """Peaking boost around fc — the bright 'tak' of wood on wood."""
    amp = 10 ** (gain_db / 40)
    w = 2 * np.pi * fc / RATE
    al = np.sin(w) / (2 * q)
    c = np.cos(w)
    return _biquad(x, [1 + al * amp, -2 * c, 1 - al * amp],
                   [1 + al / amp, -2 * c, 1 - al / amp])


def tighten(x, tau_ms):
    """Faster exponential decay after the attack: short and dry."""
    t = np.arange(len(x)) / RATE
    return x * np.exp(-t / (tau_ms / 1000))


def tak(x, hp=420, boost_hz=2600, boost_db=6, tau_ms=18):
    """Wood knock → crisp 'tak': cut the boom, lift the click, dry it up."""
    return tighten(presence(highpass(x, hp), boost_hz, boost_db), tau_ms)


def mix(*parts):
    """Overlay (offset_ms, signal) pairs."""
    n = max(int(o / 1000 * RATE) + len(s) for o, s in parts)
    out = np.zeros(n)
    for o, s in parts:
        i = int(o / 1000 * RATE)
        out[i:i + len(s)] += s
    peak = np.max(np.abs(out))
    return out / peak * 0.89 if peak > 0.89 else out


def write(name, x):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    sf.write(path, np.clip(x, -1, 1), RATE, subtype='PCM_16')
    print(f'{name:14s} {len(x) / RATE * 1000:5.0f} ms  {os.path.getsize(path):6d} B')


def main(src):
    def norm(x):
        return x / np.max(np.abs(x))

    def tak_sound(body_name, edge_weight, body_hp=700, body_boost=8,
                  body_tau=18, edge_name='impactPlank_medium_000'):
        """Crisp 'tak': a wood knock (body) layered with a little plank
        (the bright edge), both dried up."""
        body = norm(tak(load(src, body_name), hp=body_hp, boost_hz=2800,
                        boost_db=body_boost, tau_ms=body_tau))
        edge = norm(tak(load(src, edge_name), hp=500, boost_db=0,
                        tau_ms=12))
        return mix((0, body), (0, edge * edge_weight))

    # Move: a dry, crisp "tak" (energy centred near 1.8 kHz, ~30 ms).
    move = shape(tak_sound('impactWood_light_000', 0.08), 70, 20, -0.5, drive=3.0)
    write('move.wav', move)

    # Capture: a heavier "TAK" — more wooden body, a little longer.
    write('capture.wav', shape(
        tak_sound('impactWood_medium_002', 0.30, body_hp=450, body_boost=6,
                  body_tau=26, edge_name='impactPlank_medium_004'),
        100, 30, -0.3, drive=2.5))

    # Castling: "tak-tak" — king then rook, two different takes.
    write('castle.wav', mix(
        (0, shape(tak_sound('impactWood_light_000', 0.08), 70, 20, -0.5, drive=3.0)),
        (85, shape(tak_sound('impactWood_light_002', 0.08), 70, 20, -1.5, drive=3.0)),
    ))

    # Check: the move knock with a short, quiet bell tail so it stands out.
    bell = shape(load(src, 'impactBell_heavy_003'), 320, 220, -12)
    write('check.wav', mix((0, move), (10, bell)))

    # Game over: a soft bell, well below the move level.
    write('game_end.wav',
          shape(load(src, 'impactBell_heavy_000'), 900, 600, -4))


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
