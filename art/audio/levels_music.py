# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm"]
# ///
"""La musica dei cinque livelli, composta e suonata qui (nessun campione registrato).

    uv run art/audio/levels_music.py [livello] [prova=<cartella>]

Il gioco va a battiti (mezzo secondo l'uno), ma i colpi lo fermano per qualche istante: una traccia intera andrebbe fuori
tempo. Perciò ogni brano (16 misure) è tagliato a battiti: ogni pezzo contiene le note che cominciano in quel battito, con
tutta la loro coda, e view/music.gd lo fa partire col battito del gioco. A tempo pieno la somma dei pezzi è il brano intero.

Nel Silenzio non c'è musica: solo il cuore di chi gioca.

Tre strati: `fondo` (sempre), `lotta` (nemici in stanza), `boss`. Il canone è nel gioco e nella musica: la melodia sta nei primi
due battiti della misura e la seconda voce la ripete due battiti dopo, più piano e dall'altro lato, come fanno le Voci.

Esce in godot/assets/audio/music_<livello>.bank (tanti piccoli OGG in fila: cominciare da metà di un OGG lungo non è preciso, e i
pezzi andrebbero fuori tempo) e godot/data/json/music_gd.json (accordi, dove sta ogni pezzo nel file, quale suona a ogni battito).
Con `prova=` scrive anche i brani montati, da ascoltare: 16 misure di fondo, 16 con la lotta, 16 col boss.
"""
import io
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

ROOT = Path(__file__).resolve().parents[2] / "godot"
SR = 44100
BEAT = 0.5
BARS = 16
LAYERS = ["fondo", "lotta", "boss"]
FONDO_LUFS = -29.0   # un sottofondo: in gioco sta appena sopra gli effetti. Gli altri strati si sommano coi rapporti scritti nei brani
HEART_PEAK = .2      # il cuore del Silenzio, da solo
TAU = 2 * np.pi

m2f = lambda m: 440.0 * 2 ** ((m - 69) / 12)
filt = lambda x, f, kind, order=2: sosfilt(butter(order, f, kind, fs=SR, output="sos"), x)


def tt(sec):
    return np.arange(int(SR * sec)) / SR


def adsr(t, dur, a, r, sustain_decay=0.0):
    """Attacco e rilascio morbidi (coseno); il rilascio comincia a `dur`."""
    up = 0.5 - 0.5 * np.cos(np.pi * np.clip(t / a, 0, 1))
    down = 0.5 + 0.5 * np.cos(np.pi * np.clip((t - dur) / r, 0, 1))
    return up * down * np.exp(-t * sustain_decay)


# ─── Strumenti: (frequenza, durata, caso) → mono ────────────────────────

def partials(f, t, amps, rng, detune=0.0, vib=0.0, vib_rate=5.0):
    x = np.zeros(t.size)
    ph = TAU * f * (1 + rng.normal(0, detune) if detune else 1) * t
    if vib:
        ph = ph + f * vib / vib_rate * np.sin(TAU * vib_rate * t + rng.uniform(0, 6)) * np.clip(t / 0.5, 0, 1)
    for k, a in amps:
        if f * k < SR * 0.42:
            x += a * np.sin(k * ph + rng.uniform(0, TAU))
    return x


def choir(f, d, rng):
    """Coro lontano sulla «u»: più voci vicine, formanti bassi."""
    t = tt(d + 1.5)
    amps = [(k, (1 / k) * (0.25 + np.exp(-((f * k - 420) / 260) ** 2) + 0.45 * np.exp(-((f * k - 900) / 260) ** 2) + 0.12 * np.exp(-((f * k - 2700) / 500) ** 2))) for k in range(1, 13)]
    x = sum(partials(f, t, amps, rng, 0.0035, 0.005, rng.uniform(4.3, 5.4)) for _ in range(5)) / 5
    breath = filt(rng.standard_normal(t.size), [500, 2200], "bandpass") * 0.03
    return (x + breath) * adsr(t, d, 0.45, 1.4)


def organ(f, d, rng):
    """Canne d'organo: registri di 8', 4', 2⅔', 2', con il soffio dell'attacco."""
    t = tt(d + 0.7)
    x = partials(f, t, [(1, 1), (2, .5), (3, .22), (4, .2), (6, .07), (8, .06)], rng, 0.0006) + 0.5 * partials(f * 1.0016, t, [(1, 1), (2, .4)], rng)
    chiff = filt(rng.standard_normal(t.size), [min(f * 2, 6000), min(f * 5, 12000)], "bandpass") * np.exp(-t / .04) * 0.25
    return (0.6 * x + chiff) * adsr(t, d, 0.06, 0.6)


def sub(f, d, rng):
    t = tt(d + 0.9)
    return partials(f, t, [(1, 1), (2, .35), (3, .1)], rng) * adsr(t, d, 0.05, 0.8, 0.25)


def drone(f, d, rng):
    """Bordone d'archi bassi, scuro."""
    t = tt(d + 1.6)
    x = sum(partials(f, t, [(k, 1 / k ** 1.4) for k in range(1, 12)], rng, 0.0025, 0.003, rng.uniform(3.8, 5)) for _ in range(4)) / 4
    return filt(x, 700, "lowpass") * adsr(t, d, 0.5, 1.5)


def strings(f, d, rng):
    t = tt(d + 0.5)
    x = sum(partials(f, t, [(k, 1 / k) for k in range(1, 18)], rng, 0.002, 0.004, rng.uniform(5, 6)) for _ in range(4)) / 4
    return filt(x, 2200, "lowpass") * adsr(t, d, 0.05, 0.4)


def pizz(f, d, rng):
    """Corda pizzicata (Karplus-Strong)."""
    n = int(SR / f)
    t = tt(1.4)
    buf = filt(rng.uniform(-1, 1, n), min(9000, f * 9), "lowpass", 1) if n > 12 else rng.uniform(-1, 1, n)
    out = np.empty(t.size)
    loss = 0.5 * (0.9955 if f < 200 else 0.993)
    for i in range(0, t.size, n):
        k = min(n, t.size - i)
        out[i:i + k] = buf[:k]
        buf = loss * (buf + np.roll(buf, 1))
    return out * np.exp(-t / .45) * 1.6


def harp(f, d, rng):
    t = tt(2.4)
    x = sum(a * np.sin(TAU * f * k * t) * np.exp(-t * (1.6 + 1.3 * k)) for k, a in [(1, 1), (2, .5), (3, .22), (4, .12), (5, .05)])
    return x * np.minimum(1, t / .003)


def celesta(f, d, rng):
    t = tt(2.6)
    x = np.sin(TAU * f * t) * np.exp(-t / .75) + .28 * np.sin(TAU * f * 3.99 * t) * np.exp(-t / .16) + .1 * np.sin(TAU * f * 9.2 * t) * np.exp(-t / .05)
    return x * np.minimum(1, t / .002)


def musicbox(f, d, rng):
    t = tt(2.2)
    x = np.sin(TAU * f * t) * np.exp(-t / .6) + .35 * np.sin(TAU * f * 5.4 * t) * np.exp(-t / .1) + .12 * np.sin(TAU * f * 2.001 * t) * np.exp(-t / .4)
    return x * np.minimum(1, t / .0015)


def bell(f, d, rng):
    """Campana: hum, prima, terza minore, quinta, nominale (come quella del Sagrato). `f` è la nota che si sente."""
    t = tt(4.2)
    x = np.zeros(t.size)
    for r, a, dec in [(.5, .4, 2.2), (1, .8, 1.7), (1.004, .4, 1.6), (1.19, .2, 1.1), (1.5, .16, .8), (2, .5, .9), (2.52, .12, .5), (3.01, .14, .4), (4.17, .08, .2), (5.44, .05, .1)]:
        x += a * np.sin(TAU * f * r * t + rng.uniform(0, TAU)) * np.exp(-t / dec)
    return x * np.minimum(1, t / .002) * adsr(t, 3.2, .001, 1.0)


def drop(f, d, rng):
    """Goccia che cade nell'acqua: un tono che sale di colpo."""
    t = tt(.5)
    fr = f * (1 + .35 * (1 - np.exp(-t / .02)))
    return np.sin(TAU * np.cumsum(fr) / SR) * np.exp(-t / .07) * np.minimum(1, t / .002)


def reed(f, d, rng):
    """Ancia di clarinetto: armoniche dispari."""
    t = tt(d + 0.25)
    x = partials(f, t, [(1, 1), (2, .06), (3, .55), (4, .05), (5, .28), (7, .16), (9, .08), (11, .04)], rng, 0.0008, 0.004, 5.2)
    return filt(x, 3500, "lowpass") * adsr(t, d, 0.03, 0.2) * 0.8


def brass(f, d, rng):
    """Ottone: più forte è, più è brillante; si apre dopo l'attacco."""
    t = tt(d + 0.25)
    env = adsr(t, d, 0.045, 0.2) * (0.75 + 0.25 * np.exp(-t / .12))
    x = np.zeros(t.size)
    ph = TAU * f * t * (1 + rng.normal(0, .0008)) + f * .003 / 5 * np.sin(TAU * 5 * t) * np.clip(t / .4, 0, 1)
    for k in range(1, 13):
        if f * k < 9000:
            x += k ** -0.75 * env ** (1 + k * .22) * np.sin(k * ph)
    return x * .5


def tuba(f, d, rng):
    t = tt(d + 0.3)
    return partials(f, t, [(1, 1), (2, .7), (3, .4), (4, .2), (5, .1), (6, .05)], rng, 0.0005) * adsr(t, d, 0.03, 0.22, 0.8) * .8


# ─── Percussioni e rumori: la «nota» è l'intonazione, dove serve ────────

def hit(kind):
    def play(f, d, rng):
        if kind == "timpano":
            t = tt(1.3)
            return sum(a * np.sin(TAU * f * r * t * (1 + .02 * np.exp(-t / .03))) * np.exp(-t / dec) for r, a, dec in [(1, 1, .42), (1.5, .5, .26), (1.99, .3, .18), (2.44, .15, .1)]) + filt(rng.standard_normal(t.size), 900, "lowpass") * np.exp(-t / .02) * .8
        if kind == "tamburo":
            t = tt(.5)
            return np.sin(TAU * np.cumsum(95 + 60 * np.exp(-t / .025)) / SR) * np.exp(-t / .13) + filt(rng.standard_normal(t.size), [300, 2600], "bandpass") * np.exp(-t / .035) * .5
        if kind == "rullante":
            t = tt(.35)
            return .4 * np.sin(TAU * 190 * t) * np.exp(-t / .05) + filt(rng.standard_normal(t.size), [1200, 8000], "bandpass") * np.exp(-t / .07)
        if kind == "piatti":
            t = tt(1.0)
            return filt(rng.standard_normal(t.size), 4500, "highpass") * np.exp(-t / .22) * np.minimum(1, t / .004)
        if kind == "sonaglio":
            t = tt(.14)
            return filt(rng.standard_normal(t.size), 6000, "highpass") * np.sin(np.pi * np.clip(t / .11, 0, 1)) ** 2
        if kind == "legno":
            t = tt(.16)
            return (np.sin(TAU * f * t) + .5 * np.sin(TAU * f * 2.7 * t)) * np.exp(-t / .025)
        if kind == "tic":
            t = tt(.09)
            return filt(rng.standard_normal(t.size), [min(f * 2, 8000), min(f * 4, 14000)], "bandpass") * np.exp(-t / .008) * 2 + .5 * np.sin(TAU * f * 2 * t) * np.exp(-t / .012)
        if kind == "pagina":
            t = tt(.5)
            n = filt(rng.standard_normal(t.size), [1800, 7500], "bandpass")
            return n * (np.sin(np.pi * np.clip(t / .42, 0, 1)) ** 3 * (.6 + .4 * np.sin(TAU * 23 * t)))
        if kind == "sussurro":
            t = tt(d + .4)
            n = filt(rng.standard_normal(t.size), [1500, 4200], "bandpass")
            syl = np.clip(np.sin(TAU * 3.4 * t + rng.uniform(0, 6)) + .3 * np.sin(TAU * 7.7 * t), 0, 1)
            return n * syl * adsr(t, d, .2, .35)
        if kind == "vento":
            t = tt(d + 2.0)
            n = rng.standard_normal(t.size)
            a = filt(n, [260, 520], "bandpass")
            b = filt(n, [600, 1100], "bandpass")
            sweep = .5 + .5 * np.sin(TAU * t / (d + 1.5) + rng.uniform(0, 6))
            return (a * (1 - sweep) + .7 * b * sweep) * adsr(t, d, 1.0, 1.9) * 1.5
        if kind == "onda":
            t = tt(d + 2.0)
            n = filt(rng.standard_normal(t.size), [120, 700], "bandpass")
            return n * adsr(t, d * .6, d * .5, d * .6 + 1.2) * 1.8
        if kind == "cuore":
            # Due tonfi, il secondo più corto e più alto; le armoniche lo fanno sentire anche dalle casse piccole.
            t = tt(.6)

            def thump(at, fr, amp):
                u = np.maximum(0, t - at)
                x = sum(a * np.sin(k * TAU * np.cumsum(fr * (1 + .5 * np.exp(-u / .02))) / SR) for k, a in [(1, 1), (2, .5), (3, .22)])
                return amp * x * np.exp(-u / .055) * np.clip(u / .006, 0, 1)
            return thump(0, 50, 1) + thump(.19, 62, .55)
        if kind == "catena":
            t = tt(.4)
            return sum(np.sin(TAU * fr * t + rng.uniform(0, 6)) * np.exp(-t / dc) for fr, dc in [(1870, .05), (2930, .08), (4210, .06), (5480, .04)]) * .4
        raise KeyError(kind)
    return play


INST = {f.__name__: f for f in [choir, organ, sub, drone, strings, pizz, harp, celesta, musicbox, bell, drop, reed, brass, tuba]}
for k in ["timpano", "tamburo", "rullante", "piatti", "sonaglio", "legno", "tic", "pagina", "sussurro", "vento", "onda", "cuore", "catena"]:
    INST[k] = hit(k)


# ─── Scrittura ──────────────────────────────────────────────────────────

NAMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "Eb": 3, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "Ab": 8, "G#": 8, "A": 9, "Bb": 10, "B": 11}


def chord(name, low):
    """«Dm» → fondamentale fra `low` e `low`+11 e terzina."""
    minor = name.endswith("m")
    pc = NAMES[name.rstrip("m")]
    return low + (pc - low) % 12, [0, 3, 7] if minor else [0, 4, 7]


class Score:
    def __init__(self, chords, low):
        self.chords = [chord(c, low) for c in chords.split()]
        assert len(self.chords) == BARS
        self.notes = []

    def add(self, layer, inst, beat, dur, midi, vol, pan=0.0):
        self.notes.append((layer, inst, float(beat), float(dur), midi, vol, pan))

    def tone(self, bar, i, octave=0):
        """La nota i dell'accordo della misura (0 fondamentale, 3 = ottava sopra…)."""
        root, triad = self.chords[bar]
        return root + triad[i % 3] + 12 * (i // 3 + octave)

    def voicing(self, bar, lo, hi):
        """Le note dell'accordo fra lo e hi: la stessa zona per tutti, così gli accordi si legano da soli."""
        root, triad = self.chords[bar]
        pcs = {(root + x) % 12 for x in triad}
        return [m for m in range(lo, hi + 1) if m % 12 in pcs]

    def canon(self, layer, inst, bars, vol, pan=.35, answer=None, answer_vol=.5, octave=0, start=0):
        """Una stringa per misura, «nota/inizio/durata …» nei primi due battiti; la risposta ripete due battiti dopo."""
        for b, text in enumerate(bars):
            for tok in text.split():
                name, at, dur = tok.split("/")
                pc = name.rstrip("0123456789")
                midi = 12 * (int(name[len(pc):]) + 1) + NAMES[pc] + 12 * octave
                at, dur = float(at), float(dur)
                assert at < 2, text
                self.add(layer, inst, (start + b) * 4 + at, dur, midi, vol, -pan)
                self.add(layer, answer or inst, (start + b) * 4 + at + 2, min(dur, 2 - at if dur > 2 else dur), midi, vol * answer_vol, pan)


def navata():
    """Cattedrale sommersa: organo e coro sott'acqua, gocce, un'onda che respira ogni quattro misure. Re minore, lento."""
    s = Score("Dm Bb F C Dm Bb Gm A Dm C Bb F Gm Dm A A", 45)
    for b in range(BARS):
        for i, m in enumerate(s.voicing(b, 55, 70)):
            s.add("fondo", "choir", b * 4, 4, m, .34, [-.5, .45, -.2, .2, 0][i % 5])
        s.add("fondo", "organ", b * 4, 3.8, s.tone(b, 0), .2)
        s.add("fondo", "organ", b * 4, 3.8, s.tone(b, 2), .1, .2)
        s.add("fondo", "sub", b * 4, 3.4, s.tone(b, 0, -1), .34)
        # Gocce: mai sullo stesso punto, sempre su una nota dell'accordo.
        for at, i, p in [(1.5, 7, .6), (2.75, 8, -.6)] if b % 2 else [(3.25, 6, -.4)]:
            s.add("fondo", "drop", b * 4 + at, .3, s.tone(b, i), .12, p)
        if b % 4 == 0:
            s.add("fondo", "onda", b * 4, 7, 60, .13)
    theme = ["D5/0/1.5 F5/1.5/.5", "F5/0/1 D5/1/1", "C5/0/1.5 A4/1.5/.5", "G4/0/2", "A4/0/1 D5/1/1", "F5/0/1.5 D5/1.5/.5", "Bb4/0/1 D5/1/1", "C#5/0/2",
             "A5/0/1.5 F5/1.5/.5", "G5/0/1 E5/1/1", "F5/0/1.5 D5/1.5/.5", "C5/0/2", "D5/0/1 G5/1/1", "F5/0/1.5 D5/1.5/.5", "E5/0/1 C#5/1/1", "A4/0/2"]
    s.canon("fondo", "organ", theme, .15, answer="choir", answer_vol=1.3)
    for b in range(BARS):
        # La lotta: arpa che scorre come la corrente, tamburo e timpano.
        for k, i in enumerate([0, 2, 3, 4, 5, 4, 3, 2]):
            s.add("lotta", "harp", b * 4 + k / 2, .5, s.tone(b, i, 0 if s.chords[b][0] > 48 else 1), .2 if k % 4 else .27, -.5 + k / 7)
        s.add("lotta", "timpano", b * 4, 1, s.tone(b, 0), .3)
        s.add("lotta", "tamburo", b * 4 + 1, 1, 60, .2, .15)
        s.add("lotta", "tamburo", b * 4 + 3, 1, 60, .24, .15)
        if b % 2:
            s.add("lotta", "tamburo", b * 4 + 3.5, 1, 60, .13, -.2)
        for k in range(4):
            s.add("lotta", "sonaglio", b * 4 + k + .5, .1, 60, .07, .4)
        # Il boss: organo pieno e ottavi gravi.
        for m in s.voicing(b, 50, 64):
            s.add("boss", "organ", b * 4, 3.8, m, .13, (m - 57) / 14)
        for k in range(8):
            s.add("boss", "strings", b * 4 + k / 2, .32, s.tone(b, 0) + (12 if k in (3, 6) else 0), .26, -.15)
        s.add("boss", "timpano", b * 4 + 2.5, 1, s.tone(b, 0), .22)
        s.add("boss", "timpano", b * 4 + 3, 1, s.tone(b, 2, -1 if s.tone(b, 2) > 55 else 0), .26)
    return s, dict(wet=.42, tail=2.8, dark=2600)


def canneto():
    """La banda che ha dimenticato dove andava: marcia di ottoni e ance, basso e controtempo. Sol maggiore, un po' storta."""
    s = Score("G F C G G F D D Em C G D C G F D", 47)
    for b in range(BARS):
        s.add("fondo", "tuba", b * 4, .8, s.tone(b, 0, -1), .34)
        s.add("fondo", "tuba", b * 4 + 2, .8, s.tone(b, 2, -1), .28)
        # Controtempo: le ance basse rispondono al basso.
        for k in (1, 3):
            for i, m in enumerate(s.voicing(b, 57, 67)[:3]):
                s.add("fondo", "reed", b * 4 + k, .38, m, .085, -.35 + i * .3)
        for i, m in enumerate(s.voicing(b, 52, 62)[:3]):
            s.add("fondo", "brass", b * 4, 3.6, m, .055, .4 - i * .35)
        s.add("fondo", "sonaglio", b * 4 + 1.5, .1, 60, .05, .5)
        s.add("fondo", "sonaglio", b * 4 + 3.5, .1, 60, .05, .5)
    theme = ["D5/0/.75 B4/.75/.25 D5/1/1", "C5/0/.75 A4/.75/.25 C5/1/1", "E5/0/1 G5/1/1", "D5/0/2", "G5/0/.75 D5/.75/.25 B4/1/1", "A5/0/1 F5/1/1", "F#5/0/.75 E5/.75/.25 D5/1/1", "A4/0/2",
             "B4/0/.75 E5/.75/.25 G5/1/1", "G5/0/.75 E5/.75/.25 C5/1/1", "D5/0/1 B4/1/1", "A4/0/2", "E5/0/.75 G5/.75/.25 C6/1/1", "B5/0/1 G5/1/1", "A5/0/.75 F5/.75/.25 C5/1/1", "D5/0/1 F#5/1/1"]
    s.canon("fondo", "reed", theme, .16, answer="brass", answer_vol=.62)
    for b in range(BARS):
        # La lotta: tamburo da parata e ottoni in piedi.
        for at, v in [(0, .1), (.5, .06), (1, .2), (1.5, .07), (1.75, .07), (2, .1), (2.5, .06), (3, .2), (3.5, .1), (3.75, .1)]:
            s.add("lotta", "rullante", b * 4 + at, .2, 60, v, .2)
        s.add("lotta", "tamburo", b * 4, 1, 60, .26)
        s.add("lotta", "tamburo", b * 4 + 2, 1, 60, .22)
        if b % 4 == 0:
            s.add("lotta", "piatti", b * 4, 1, 60, .12, -.3)
        for at in ([0, .75, 1] if b % 2 == 0 else [2, 2.75, 3]):
            for i, m in enumerate(s.voicing(b, 62, 72)[:3]):
                s.add("lotta", "brass", b * 4 + at, .3, m, .1, -.4 + i * .4)
        # Il boss: tromboni gravi, timpano su ogni passo.
        for i, m in enumerate(s.voicing(b, 43, 57)):
            s.add("boss", "brass", b * 4, 1.6, m, .13, -.5 + i * .25)
            s.add("boss", "brass", b * 4 + 2.5, 1.2, m, .11, -.5 + i * .25)
        for k in range(4):
            s.add("boss", "timpano", b * 4 + k, 1, s.tone(b, 0) - (12 if s.tone(b, 0) > 52 else 0), .24 if k % 2 == 0 else .15)
        s.add("boss", "tuba", b * 4 + 3.5, .4, s.tone(b, 2, -1), .25)
    return s, dict(wet=.2, tail=1.4, dark=4200)


def biblioteca():
    """La biblioteca muta: celesta e pizzicati in punta di piedi, un orologio, pagine, bisbigli. La minore."""
    s = Score("Am Dm E Am F Dm E E Am G F E Dm Am E Am", 50)
    for b in range(BARS):
        s.add("fondo", "pizz", b * 4, 1, s.tone(b, 0, -1), .42, -.1)
        s.add("fondo", "pizz", b * 4 + 2.5, 1, s.tone(b, 2, -1), .28, -.1)
        for i, m in enumerate(s.voicing(b, 57, 69)):
            s.add("fondo", "drone", b * 4, 4, m, .1, -.5 + i * .33)
        # Tic, tac.
        for k in range(4):
            s.add("fondo", "tic", b * 4 + k, .1, 84 if k % 2 == 0 else 79, .075, .55 if k % 2 else -.55)
        if b % 4 == 2:
            s.add("fondo", "pagina", b * 4 + 3, .5, 60, .09, .5)
        if b % 8 == 5:
            s.add("fondo", "sussurro", b * 4, 3, 60, .05, -.6)
    theme = ["A5/0/.5 C6/.5/.5 E6/1/1", "D6/0/1 A5/1/1", "B5/0/.5 G#5/.5/.5 B5/1/1", "A5/0/2", "C6/0/.5 A5/.5/.5 F5/1/1", "F5/0/1 A5/1/1", "G#5/0/.5 B5/.5/.5 E6/1/1", "B5/0/2",
             "E6/0/.5 C6/.5/.5 A5/1/1", "D6/0/.5 B5/.5/.5 G5/1/1", "C6/0/.5 A5/.5/.5 F5/1/1", "E5/0/.5 G#5/.5/.5 B5/1/1", "D6/0/1 F6/1/1", "E6/0/.5 C6/.5/.5 A5/1/1", "G#5/0/1 B5/1/1", "A5/0/2"]
    s.canon("fondo", "celesta", theme, .15, pan=.45, answer_vol=.5)
    for b in range(BARS):
        # La lotta: pizzicati fitti e legni, come qualcuno che cerca in fretta fra le schede.
        for k, i in enumerate([0, 1, 2, 3, 2, 1, 2, 1]):
            s.add("lotta", "pizz", b * 4 + k / 2, .4, s.tone(b, i), .3 if k % 4 == 0 else .2, .4 - k * .1)
        for at, n, v in [(.5, 84, .1), (1, 77, .16), (1.75, 84, .08), (2.5, 84, .1), (3, 77, .16), (3.5, 81, .1)]:
            s.add("lotta", "legno", b * 4 + at, .1, n, v, .35 if n > 80 else -.35)
        s.add("lotta", "tamburo", b * 4, 1, 60, .16)
        s.add("lotta", "tamburo", b * 4 + 2, 1, 60, .13)
        # Il boss: archi bassi che insistono, bisbigli.
        for k in range(8):
            s.add("boss", "strings", b * 4 + k / 2, .26, s.tone(b, 0, -1) + (1 if k == 7 and s.chords[b][1][1] == 3 else 0), .3 if k % 2 == 0 else .18, -.2)
        for i, m in enumerate(s.voicing(b, 62, 72)[:3]):
            s.add("boss", "strings", b * 4, 1.7, m, .1, -.4 + i * .4)
            s.add("boss", "strings", b * 4 + 2, 1.7, m, .07, -.4 + i * .4)
        s.add("boss", "timpano", b * 4 + 3, 1, s.tone(b, 0, -1), .26)
        if b % 2:
            s.add("boss", "sussurro", b * 4, 1.6, 60, .08, .6)
    return s, dict(wet=.24, tail=1.6, dark=3400)


def campanile():
    """Il campanile: campane a cambio (ogni misura l'ordine scala di un posto), ingranaggi, vento in alto. Mi frigio."""
    s = Score("Em F Em D Em F G D C D Em Em Am Em F Em", 48)
    ring = [0, 1, 2, 3]
    for b in range(BARS):
        s.add("fondo", "drone", b * 4, 4, s.tone(b, 0), .26)
        s.add("fondo", "drone", b * 4, 4, s.tone(b, 2), .14, .3)
        s.add("fondo", "sub", b * 4, 3.4, s.tone(b, 0, -1), .26)
        # Quattro campane, una per battito, dall'alto in basso; ogni misura due vicine si scambiano di posto.
        for k, i in enumerate(ring):
            s.add("fondo", "bell", b * 4 + k, 1, s.tone(b, 5 - i, 1 if s.chords[b][0] < 52 else 0), .085 if k else .12, -.6 + .4 * i)
        j = b % 3
        ring[j], ring[j + 1] = ring[j + 1], ring[j]
        s.add("fondo", "tic", b * 4 + .5, .1, 76, .05, .5)
        s.add("fondo", "tic", b * 4 + 2.5, .1, 72, .05, .5)
        if b % 4 == 0:
            s.add("fondo", "vento", b * 4, 7, 60, .11)
        if b % 8 == 0:
            s.add("fondo", "bell", b * 4, 1, s.tone(b, 0), .3)
    theme = ["B4/0/1.5 G4/1.5/.5", "A4/0/1 C5/1/1", "B4/0/2", "F#4/0/1 A4/1/1", "E5/0/1.5 B4/1.5/.5", "C5/0/1 A4/1/1", "D5/0/1 B4/1/1", "A4/0/2",
             "E5/0/1.5 G5/1.5/.5", "F#5/0/1 D5/1/1", "E5/0/1.5 B4/1.5/.5", "G4/0/2", "C5/0/1 E5/1/1", "B4/0/1.5 G4/1.5/.5", "A4/0/1 F4/1/1", "E4/0/2"]
    s.canon("fondo", "choir", theme, .24, answer="strings", answer_vol=.32)
    for b in range(BARS):
        # La lotta: ingranaggi e corde che tirano, sempre in moto.
        for k in range(8):
            s.add("lotta", "strings", b * 4 + k / 2, .24, s.tone(b, [0, 3, 2, 3, 0, 3, 1, 2][k]), .2 if k % 2 else .27, .25)
            s.add("lotta", "tic", b * 4 + k / 2, .1, 88 if k % 2 else 81, .09, -.4)
        s.add("lotta", "tamburo", b * 4, 1, 60, .28)
        s.add("lotta", "tamburo", b * 4 + 1.5, 1, 60, .17, .2)
        s.add("lotta", "tamburo", b * 4 + 2, 1, 60, .24)
        s.add("lotta", "catena", b * 4 + 1, .3, 60, .1, .5)
        s.add("lotta", "catena", b * 4 + 3, .3, 60, .12, .5)
        # Il boss: il campanone in fondo e ottoni gravi.
        if b % 2 == 0:
            s.add("boss", "bell", b * 4, 1, s.tone(b, 0, -1) if s.tone(b, 0) > 50 else s.tone(b, 0), .5)
        for i, m in enumerate(s.voicing(b, 43, 57)):
            s.add("boss", "brass", b * 4, 2.6, m, .12, -.5 + i * .3)
        s.add("boss", "timpano", b * 4 + 2, 1, s.tone(b, 0), .26)
        s.add("boss", "timpano", b * 4 + 2.75, 1, s.tone(b, 0), .18)
        s.add("boss", "timpano", b * 4 + 3.5, 1, s.tone(b, 2) - 12, .24)
    return s, dict(wet=.36, tail=2.6, dark=3200)


def silenzio():
    """Nessuna musica: il Silenzio se l'è presa. Resta il cuore di chi gioca, asciutto e vicino: un battito ogni due a stanza vuota,
    uno per battito in pericolo. Gli accordi servono solo a intonare i colpi del giocatore e gli Accordi con le Voci."""
    s = Score("Cm Ab Fm G Cm Ab Eb G Cm Fm Ab Eb Fm Cm G Cm", 43)
    for beat in range(BARS * 4):
        s.add("fondo" if beat % 2 == 0 else "lotta", "cuore", beat, 1, 60, 1)
    return s, dict(wet=.04, tail=.6, dark=900, silent=True)


THEMES = {f.__name__: f for f in [navata, canneto, biblioteca, campanile, silenzio]}


# ─── Resa ───────────────────────────────────────────────────────────────

def reverb(room, rng):
    t = tt(room["tail"])
    ir = rng.standard_normal((t.size, 2)) * (np.exp(-t / (room["tail"] / 5)) * np.minimum(1, t / .015))[:, None]
    ir = sosfilt(butter(1, [180, room["dark"]], "bandpass", fs=SR, output="sos"), ir, axis=0)
    return ir / np.sqrt((ir ** 2).sum(axis=0))


def render(name):
    s, room = THEMES[name]()
    rng = np.random.default_rng(sum(map(ord, name)))
    ir = reverb(room, rng)
    cache = {}
    clips = {}
    for layer in LAYERS:
        for beat in range(BARS * 4):
            group = [n for n in s.notes if n[0] == layer and int(n[2]) == beat]
            if not group:
                continue
            # Battiti con le stesse note: un pezzo solo.
            key = (layer, tuple(sorted((n[1], round(n[2] - beat, 3), n[3], n[4], n[5], n[6]) for n in group)))
            if key in clips:
                clips[key][1].append(beat)
                continue
            parts = []
            for _, inst, at, dur, midi, vol, pan in group:
                k = (inst, dur, midi, len(cache) if inst in ("onda", "vento", "sussurro") else 0)
                if k not in cache:
                    cache[k] = INST[inst](m2f(midi), dur * BEAT, rng)
                parts.append((int((at - beat) * BEAT * SR), cache[k], vol, pan))
            n = max(p + x.size for p, x, _, _ in parts)
            dry = np.zeros((n, 2))
            for p, x, vol, pan in parts:
                dry[p:p + x.size, 0] += x * vol * np.cos((pan + 1) * np.pi / 4)
                dry[p:p + x.size, 1] += x * vol * np.sin((pan + 1) * np.pi / 4)
            wet = np.stack([fftconvolve(dry[:, c], ir[:, c]) for c in (0, 1)], axis=1)
            out = wet * room["wet"]
            out[:n] += dry * (1 - room["wet"] * .4)
            # La coda finisce dove non si sente più.
            loud = np.flatnonzero(np.abs(out).max(axis=1) > np.abs(out).max() * 10 ** (-46 / 20))
            out = out[:loud[-1] + 1]
            f = min(out.shape[0], int(.12 * SR))
            out[-f:] *= np.linspace(1, 0, f)[:, None]
            clips[key] = [out, [beat]]
    return s, clips


def mount(clips, layers, loops=1):
    """Il brano intero: la somma dei pezzi, ognuno al suo battito."""
    n = int((BARS * 4 * loops * BEAT + 6) * SR)
    x = np.zeros((n, 2))
    for (layer, _), (c, beats) in clips.items():
        if layer in layers:
            for lp in range(loops):
                for b in beats:
                    p = int((b + lp * BARS * 4) * BEAT * SR)
                    x[p:p + len(c)] += c[:n - p]
    return x


def write(path, x, quality):
    with sf.SoundFile(path, "w", SR, 2, format="OGG", subtype="VORBIS", compression_level=quality) as f:
        for i in range(0, len(x), SR):
            f.write(x[i:i + SR])


def room_of(name):
    return THEMES[name]()[1]


def make(name, trial):
    s, clips = render(name)
    meter = pyln.Meter(SR)
    lufs = lambda layers: meter.integrated_loudness(mount(clips, layers, 1)[:int(BARS * 4 * BEAT * SR)])
    silent = room_of(name).get("silent", False)
    gain = 10 ** ((FONDO_LUFS - lufs(LAYERS[:1])) / 20)
    if silent:
        gain = HEART_PEAK / max(np.abs(c).max() for c, _ in clips.values())
    # I pezzi stanno più alti (meno rumore di compressione); `gain` li riporta al loro posto nel gioco.
    peak = max(np.abs(c).max() for c, _ in clips.values())
    up = .8 / peak
    table = {k: [None] * (BARS * 4) for k in LAYERS}
    bank, spans = b"", []
    for i, ((layer, _), (c, beats)) in enumerate(clips.items()):
        for b in beats:
            table[layer][b] = i
        f = io.BytesIO()
        write(f, c * up, .75)
        spans.append([len(bank), f.tell()])
        bank += f.getvalue()
    out = ROOT / "assets" / "audio" / f"music_{name}.bank"
    out.write_bytes(bank)
    levels = [round(lufs(LAYERS[:i]) + 20 * np.log10(gain), 1) for i in (1, 2, 3)]
    top = np.abs(mount(clips, LAYERS)).max() * gain
    print(f"{name:11} pezzi {len(clips):3}  {out.stat().st_size / 1e6:.1f} MB  LUFS fondo/lotta/boss {levels}  picco col boss {20 * np.log10(top):.1f} dB", flush=True)
    if trial:
        x = np.concatenate([mount(clips, LAYERS[:i])[:int(BARS * 4 * BEAT * SR)] for i in (1, 2, 3)]) * gain * 3.5
        write(Path(trial) / f"{name}.ogg", np.tanh(x), .4)
    return name, {"gain": round(gain / up, 5), "silent": silent, "progression": [{"root": r, "triad": t} for r, t in s.chords], "spans": spans, "clips": table}


if __name__ == "__main__":
    trial = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("prova=")), "")
    only = [a for a in sys.argv[1:] if a in THEMES] or list(THEMES)
    path = ROOT / "data" / "json" / "music_gd.json"
    data = json.loads(path.read_text("utf8")) if path.exists() else {"_doc": "", "TRACKS": {}}
    data["_doc"] = "Generato da art/audio/levels_music.py: accordi dei brani dei livelli, posizione [inizio, lunghezza] in byte di ogni pezzo nel suo .bank, e per ogni strato quale pezzo parte a ogni battito."
    with ProcessPoolExecutor(5) as ex:
        for name, d in ex.map(make, only, [trial] * len(only)):
            data["TRACKS"][name] = d
    data["TRACKS"] = {k: data["TRACKS"][k] for k in THEMES if k in data["TRACKS"]}
    path.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n", "utf8")
