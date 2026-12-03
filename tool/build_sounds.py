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


def shape(x, max_ms, fade_ms, gain_db, floor_db=-50):
    """Start on the hit, cut the tail below floor_db, fade out, set level."""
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
    x *= 10 ** (gain_db / 20) / (np.max(np.abs(x)) or 1.0)
    return x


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
    # Move: a light, dry wooden knock — like a piece set down on a board.
    move = shape(load(src, 'impactWood_light_000'), 120, 30, -3)
    write('move.wav', move)

    # Capture: fuller wooden hit with a little more weight.
    write('capture.wav',
          shape(load(src, 'impactWood_medium_002'), 170, 45, -1))

    # Castling: king then rook — two quick knocks with different takes.
    write('castle.wav', mix(
        (0, shape(load(src, 'impactWood_light_004'), 110, 30, -3)),
        (95, shape(load(src, 'impactWood_light_002'), 120, 30, -4)),
    ))

    # Check: the move knock with a short, quiet bell tail so it stands out.
    bell = shape(load(src, 'impactBell_heavy_003'), 320, 220, -15)
    write('check.wav', mix((0, move), (10, bell)))

    # Game over: a soft bell, well below the move level.
    write('game_end.wav',
          shape(load(src, 'impactBell_heavy_000'), 900, 600, -9))


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
