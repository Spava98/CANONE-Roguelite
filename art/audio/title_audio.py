# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm"]
# ///
"""Audio della schermata iniziale: inno bilanciato ed effetto "premi un tasto".

    uv run art/audio/title_audio.py "<percorso del WAV originale dell'inno>"

Senza argomento rigenera solo l'effetto. Esce in godot/assets/audio/:
  title_hymn.ogg   l'inno senza il silenzio iniziale, a HYMN_LUFS (il gioco suona a circa -29 LUFS in uscita)
  title_start.ogg  il colpo di avvio: sub, campana grave e accordo di La che si apre in una navata (La minore, come l'inno)
"""
import sys
from pathlib import Path

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

OUT = Path(__file__).resolve().parents[2] / "godot" / "assets" / "audio"
HYMN_LUFS = -21.0
START_PEAK_DB = -6.5
SR = 48000


def write(name: str, x: np.ndarray, sr: int) -> None:
    # A blocchi: libsndfile va in crash scrivendo un OGG lungo in un colpo solo.
    with sf.SoundFile(OUT / name, "w", sr, 2, format="OGG", subtype="VORBIS", compression_level=0.4) as f:
        for i in range(0, len(x), sr):
            f.write(x[i:i + sr])
    print(name, "LUFS %.1f" % pyln.Meter(sr).integrated_loudness(x), "picco %.1f dB" % (20 * np.log10(np.abs(x).max())), "%.1f s" % (len(x) / sr))


def hymn(path: str) -> None:
    x, sr = sf.read(path, always_2d=True)
    loud = np.flatnonzero(np.abs(x).max(axis=1) > 10 ** (-50 / 20))
    x = x[max(0, loud[0] - sr // 20):loud[-1] + sr // 2]
    x = sosfilt(butter(2, 30, "highpass", fs=sr, output="sos"), x, axis=0)
    x *= 10 ** ((HYMN_LUFS - pyln.Meter(sr).integrated_loudness(x)) / 20)
    n = sr // 50
    x[:n] *= np.linspace(0, 1, n)[:, None]
    n = sr // 2
    x[-n:] *= np.linspace(1, 0, n)[:, None]
    write("title_hymn.ogg", x, sr)


def start() -> None:
    rng = np.random.default_rng(7)
    t = np.arange(int(SR * 6.5)) / SR
    env = lambda attack, decay: np.minimum(1, t / attack) * np.exp(-t / decay)
    # Colpo sub: scende da 95 a 41 Hz.
    f = 41 + 54 * np.exp(-t / 0.05)
    boom = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(0.003, 0.75)
    # Tonfo: rumore cupo.
    thud = sosfilt(butter(2, [60, 420], "bandpass", fs=SR, output="sos"), rng.standard_normal(t.size)) * env(0.002, 0.09)
    # Campana grave in La: parziali di campana vera (hum, prime, terza minore, quinta, nominale...).
    bell = np.zeros(t.size)
    for ratio, amp, dec in [(0.5, .55, 3.2), (1, .8, 2.4), (1.003, .5, 2.2), (1.2, .5, 1.7), (1.5, .3, 1.3), (2, .55, 1.2), (2.51, .2, .7), (3.01, .22, .55), (4.16, .13, .35), (5.43, .08, .2)]:
        bell += amp * np.sin(2 * np.pi * 110 * ratio * t + rng.uniform(0, 6.28)) * env(0.002, dec)
    # Voci: La-Mi-La-Do che si aprono dopo il colpo e svaniscono.
    dry = np.zeros((t.size, 2))
    swell = np.clip(t / 0.55, 0, 1) ** 2 * np.exp(-np.maximum(0, t - 0.55) / 1.3)
    for note, amp in [(110, .5), (164.81, .4), (220, .4), (261.63, .3), (329.63, .22)]:
        for ch in (0, 1):
            for _ in range(4):
                fr = note * (1 + rng.normal(0, 0.0035))
                ph = 2 * np.pi * fr * t + 0.25 * np.sin(2 * np.pi * rng.uniform(4.2, 5.4) * t + rng.uniform(0, 6))
                voice = sum(np.sin(k * ph) * (1 / k) * (1.5 if 500 < k * fr < 900 else 0.7) for k in range(1, 7))
                dry[:, ch] += 0.05 * amp * voice * swell
    mono = 0.85 * boom + 0.9 * thud + 0.32 * bell
    dry += mono[:, None]
    # Riverbero da navata: rumore stereo che decade in 4 s, senza bassi (il sub resta asciutto) e scuro.
    tr = np.arange(int(SR * 4)) / SR
    ir = rng.standard_normal((tr.size, 2)) * (np.exp(-tr / 0.62) * np.minimum(1, tr / 0.02))[:, None]
    ir = sosfilt(butter(1, [140, 2600], "bandpass", fs=SR, output="sos"), ir, axis=0)
    ir /= np.sqrt((ir ** 2).sum(axis=0))
    wet = np.stack([fftconvolve(dry[:, c], ir[:, c])[:t.size] for c in (0, 1)], axis=1)
    x = np.tanh((dry + 0.9 * wet) * 0.8)
    n = int(SR * 1.5)
    x[-n:] *= (np.cos(np.linspace(0, np.pi, n)) * 0.5 + 0.5)[:, None]
    x *= 10 ** (START_PEAK_DB / 20) / np.abs(x).max()
    write("title_start.ogg", x, SR)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    if len(sys.argv) > 1:
        hymn(sys.argv[1])
    start()
