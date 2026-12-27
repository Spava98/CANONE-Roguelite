# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile"]
# ///
"""Il rintocco della Campanara nel Sagrato: una campana grande in La (come l'inno del titolo), con la coda della navata.

    uv run art/audio/sagrato_audio.py

Esce in godot/assets/audio/sagrato_bell.ogg. Il volume in gioco dipende dalla distanza (view/sagrato_view.gd).
"""
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

OUT = Path(__file__).resolve().parents[2] / "godot" / "assets" / "audio" / "sagrato_bell.ogg"
SR = 48000
rng = np.random.default_rng(3)
t = np.arange(int(SR * 7)) / SR
bell = np.zeros(t.size)
# Parziali di campana vera: hum, prima, terza minore, quinta, nominale e superiori; coppie vicine per il battimento.
for ratio, amp, dec in [(.5, .5, 3.6), (1, .7, 2.6), (1.004, .45, 2.4), (1.19, .5, 1.9), (1.193, .25, 1.8), (1.5, .22, 1.3),
                        (2, .6, 1.4), (2.006, .3, 1.2), (2.52, .2, .7), (3.01, .2, .55), (4.17, .12, .32), (5.44, .07, .18)]:
    bell += amp * np.sin(2 * np.pi * 220 * ratio * t + rng.uniform(0, 6.28)) * np.minimum(1, t / .003) * np.exp(-t / dec)
# Il batacchio: un tocco di metallo breve.
clap = sosfilt(butter(2, [900, 4200], "bandpass", fs=SR, output="sos"), rng.standard_normal(t.size)) * np.exp(-t / .018)
dry = .3 * bell + .35 * clap
tr = np.arange(int(SR * 4)) / SR
ir = rng.standard_normal((tr.size, 2)) * (np.exp(-tr / .8) * np.minimum(1, tr / .02))[:, None]
ir = sosfilt(butter(1, [160, 2400], "bandpass", fs=SR, output="sos"), ir, axis=0)
ir /= np.sqrt((ir ** 2).sum(axis=0))
x = np.stack([dry + .8 * fftconvolve(dry, ir[:, c])[:t.size] for c in (0, 1)], axis=1)
x *= 10 ** (-7 / 20) / np.abs(x).max()
n = SR * 2
x[-n:] *= np.linspace(1, 0, n)[:, None] ** 2
with sf.SoundFile(OUT, "w", SR, 2, format="OGG", subtype="VORBIS", compression_level=.4) as f:
    for i in range(0, len(x), SR):
        f.write(x[i:i + SR])
print(OUT.name, "%.1f s, picco %.1f dB" % (len(x) / SR, 20 * np.log10(np.abs(x).max())))
