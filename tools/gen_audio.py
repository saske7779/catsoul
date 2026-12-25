#!/usr/bin/env python3
"""CatSoul — generador procedural de audio (Python puro, sin dependencias).

Sintetiza 3 pistas de música (menú, mundo, mazmorra) y 9 efectos de sonido como
WAV mono 16 bits a 22050 Hz en `assets/audio/_wav/`. El flujo de CI convierte
después cada WAV a OGG Vorbis mono 44.1 kHz con ffmpeg en `assets/audio/music`
y `assets/audio/sfx`. Es determinista: usa semillas fijas.
"""
import array
import math
import os
import random
import sys
import time
import wave

SR = 22050
TAU = math.tau
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WAV_ROOT = os.path.join(ROOT, "assets", "audio", "_wav")
sin = math.sin
exp = math.exp
rnd = random.Random(20241209)


# ------------------------------------------------------------------ utils ----
def midi(n):
    return 440.0 * (2.0 ** ((n - 69) / 12.0))


def new_buf(seconds):
    return [0.0] * int(seconds * SR)


def normalize(buf, peak=0.7):
    m = 0.0
    for v in buf:
        if v > m:
            m = v
        elif -v > m:
            m = -v
    if m < 1e-6:
        return buf
    k = peak / m
    return [v * k for v in buf]


def fade_edges(buf, ms_in=12.0, ms_out=40.0):
    n = len(buf)
    ni = min(n, int(SR * ms_in / 1000.0))
    no = min(n, int(SR * ms_out / 1000.0))
    for i in range(ni):
        buf[i] *= i / float(ni)
    for i in range(no):
        buf[n - 1 - i] *= i / float(no)
    return buf


def write_wav(path, buf):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = array.array("h", (max(-32767, min(32767, int(v * 32767.0))) for v in buf))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


# ------------------------------------------------------------- instrumentos ----
def add_exp(buf, t0, freq, dur, amp, decay, harms=(1.0,), attack=0.004, detune=0.0):
    """Nota con decaimiento exponencial (campana, arpa, bajo pluck, etc.)."""
    n0 = int(t0 * SR)
    n = min(int(dur * SR), len(buf) - n0)
    if n <= 0:
        return
    w = TAU * freq / SR
    w2 = TAU * freq * (1.0 + detune) / SR
    na = max(1, int(attack * SR))
    nh = len(harms)
    dk = decay / SR
    for i in range(n):
        env = amp
        if i < na:
            env *= i / float(na)
        if decay > 0.0:
            env *= exp(-dk * i)
        ph = w * i
        s = harms[0] * sin(ph)
        if nh > 1:
            s += harms[1] * sin(ph * 2.0)
        if nh > 2:
            s += harms[2] * sin(ph * 3.0)
        if detune != 0.0:
            s = 0.55 * s + 0.45 * harms[0] * sin(w2 * i)
        buf[n0 + i] += s * env


def add_pad(buf, t0, freq, dur, amp, attack=0.35, release=0.5, harms=(1.0, 0.18, 0.06), vib=0.0, vib_hz=5.2, detune=0.003):
    """Nota sostenida con ataque/liberación suaves y ligero chorus."""
    n0 = int(t0 * SR)
    n = min(int(dur * SR), len(buf) - n0)
    if n <= 0:
        return
    w = TAU * freq / SR
    w2 = TAU * freq * (1.0 + detune) / SR
    wv = TAU * vib_hz / SR
    na = max(1, int(attack * SR))
    nr = max(1, int(release * SR))
    nh = len(harms)
    h0, h1, h2 = harms[0], harms[1] if nh > 1 else 0.0, harms[2] if nh > 2 else 0.0
    for i in range(n):
        env = 1.0
        if i < na:
            env = i / float(na)
        if i > n - nr:
            env *= (n - i) / float(nr)
        ph = w * i
        if vib > 0.0:
            ph += vib * sin(wv * i)
        s = h0 * (0.55 * sin(ph) + 0.45 * sin(w2 * i))
        if h1 != 0.0:
            s += h1 * sin(2.0 * ph)
        if h2 != 0.0:
            s += h2 * sin(3.0 * ph)
        buf[n0 + i] += s * env * amp


def add_noise(buf, t0, dur, amp, decay, lp=0.35, attack=0.002, rng=None):
    """Ruido con filtro de paso bajo de un polo (shakers, golpes, whooshes)."""
    r = rng if rng is not None else rnd
    n0 = int(t0 * SR)
    n = min(int(dur * SR), len(buf) - n0)
    if n <= 0:
        return
    na = max(1, int(attack * SR))
    dk = decay / SR
    y = 0.0
    for i in range(n):
        y += lp * (r.uniform(-1.0, 1.0) - y)
        env = amp * (i / float(na) if i < na else 1.0) * exp(-dk * i)
        buf[n0 + i] += y * env * 2.2


def add_hat(buf, t0, dur, amp, rng=None):
    """Hi-hat corto: ruido con filtro de paso alto aproximado."""
    r = rng if rng is not None else rnd
    n0 = int(t0 * SR)
    n = min(int(dur * SR), len(buf) - n0)
    if n <= 0:
        return
    prev_x = 0.0
    prev_y = 0.0
    dk = 9.0 / SR
    for i in range(n):
        x = r.uniform(-1.0, 1.0)
        y = 0.72 * (prev_y + x - prev_x)
        prev_x = x
        prev_y = y
        buf[n0 + i] += y * amp * exp(-dk * i)


def add_kick(buf, t0, amp=0.3, f0=118.0, f1=44.0, dur=0.24, decay=15.0, h2=0.25):
    """Bombo con barrido de tono."""
    n0 = int(t0 * SR)
    n = min(int(dur * SR), len(buf) - n0)
    if n <= 0:
        return
    ph = 0.0
    dk = decay / SR
    ratio = f1 / f0
    for i in range(n):
        k = i / float(n)
        f = f0 * (ratio ** (k * 0.6))
        ph += TAU * f / SR
        env = amp * exp(-dk * i)
        if i < 60:
            env *= i / 60.0
        buf[n0 + i] += (sin(ph) + h2 * sin(2.0 * ph)) * env


def add_sweep(buf, t0, dur, f0, f1, amp, decay=0.0, attack=0.006, harms=(1.0,), vib=0.0, vib_hz=6.0, release=0.03):
    """Tono con barrido exponencial de frecuencia (whooshes, portal, daño)."""
    n0 = int(t0 * SR)
    n = min(int(dur * SR), len(buf) - n0)
    if n <= 0:
        return
    ph = 0.0
    lr = math.log(f1 / f0)
    na = max(1, int(attack * SR))
    nr = max(1, int(release * SR))
    dk = decay / SR
    wv = TAU * vib_hz
    h2 = harms[1] if len(harms) > 1 else 0.0
    h3 = harms[2] if len(harms) > 2 else 0.0
    for i in range(n):
        k = i / float(n)
        f = f0 * exp(lr * k)
        ph += TAU * f / SR
        env = amp
        if i < na:
            env *= i / float(na)
        if i > n - nr:
            env *= (n - i) / float(nr)
        if decay > 0.0:
            env *= exp(-dk * i)
        p = ph + vib * sin(wv * i / SR)
        s = harms[0] * sin(p)
        if h2 != 0.0:
            s += h2 * sin(2.0 * p)
        if h3 != 0.0:
            s += h3 * sin(3.0 * p)
        buf[n0 + i] += s * env


# ================================================================== MÚSICA ====
def make_menu():
    """Menú: nana lunar tranquila en Fa mayor / Re menor, 84 BPM, 8 compases (~22.9 s)."""
    bpm = 84.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    bars = 8
    total = bar * bars
    buf = new_buf(total)
    # Progresión: F - C - Dm - Bb - F - C - Bb - C
    prog = [
        (53, 57, 60, 41),  # F  (F3 A3 C4, bajo F2)
        (52, 55, 60, 36),  # C  (E3 G3 C4, bajo C2)
        (50, 53, 57, 38),  # Dm (D3 F3 A3, bajo D2)
        (46, 50, 53, 34),  # Bb (Bb2 D3 F3, bajo Bb1)
        (53, 57, 60, 41),  # F
        (52, 55, 60, 36),  # C
        (46, 50, 53, 34),  # Bb
        (52, 55, 60, 36),  # C
    ]
    arp_pat = [0, 1, 2, 3, 2, 1, 2, 1]
    for b in range(bars):
        t = b * bar
        n1, n2, n3, bass = prog[b]
        # Pad cálido
        for n in (n1, n2, n3):
            add_pad(buf, t, midi(n), bar * 1.02, 0.085, attack=0.45, release=0.7, harms=(1.0, 0.22, 0.07), detune=0.004)
        # Bajo suave en negras 1 y 3
        add_exp(buf, t, midi(bass + 12), beat * 1.9, 0.2, 2.2, harms=(1.0, 0.3, 0.08), attack=0.01)
        add_exp(buf, t + beat * 2.0, midi(bass + 12), beat * 1.8, 0.14, 2.4, harms=(1.0, 0.25, 0.05), attack=0.01)
        # Arpegio de campanitas
        tones = [n1 + 12, n2 + 12, n3 + 12, n1 + 24]
        for k in range(8):
            idx = arp_pat[k]
            note = tones[idx]
            vel = 0.075 if k % 2 == 0 else 0.05
            add_exp(buf, t + k * beat * 0.5, midi(note), 1.6, vel, 4.2, harms=(1.0, 0.32, 0.1), attack=0.003)
        # Destellos agudos ocasionales
        if b % 2 == 1:
            add_exp(buf, t + beat * 3.5, midi(n3 + 24), 1.4, 0.04, 4.8, harms=(1.0, 0.2, 0.0), attack=0.002)
        if b in (3, 7):
            add_exp(buf, t + beat * 1.5, midi(n1 + 24), 1.2, 0.032, 5.0, harms=(1.0, 0.15, 0.0), attack=0.002)
    buf = normalize(buf, 0.62)
    return fade_edges(buf, 20.0, 60.0)


def make_world():
    """Mundo: tema alegre y cálido en Do mayor, 108 BPM, 16 compases (~35.6 s)."""
    bpm = 108.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    bars = 16
    total = bar * bars
    buf = new_buf(total)
    # C - G - Am - F (x4)
    prog = [
        (48, 52, 55, 36),  # C
        (43, 47, 50, 43),  # G
        (45, 48, 52, 45),  # Am
        (41, 45, 48, 41),  # F
    ]
    # Melodía de 4 compases (en tiempo de negra: (nota, duración en negras)); None = silencio
    melody_a = [
        (76, 1.0), (79, 0.5), (76, 0.5), (74, 1.0), (72, 1.0),
        (74, 1.0), (71, 0.5), (74, 0.5), (76, 1.0), (74, 1.0),
        (72, 1.0), (76, 0.5), (79, 0.5), (81, 1.0), (79, 1.0),
        (76, 1.0), (74, 0.5), (72, 0.5), (74, 1.0), (None, 1.0),
    ]
    melody_b = [
        (79, 1.0), (76, 0.5), (74, 0.5), (76, 1.0), (72, 1.0),
        (74, 1.0), (76, 0.5), (79, 0.5), (83, 1.0), (79, 1.0),
        (81, 1.0), (79, 0.5), (76, 0.5), (79, 1.0), (76, 1.0),
        (74, 1.0), (76, 0.5), (74, 0.5), (72, 1.0), (None, 1.0),
    ]
    rng = random.Random(4242)
    for b in range(bars):
        t = b * bar
        n1, n2, n3, bass = prog[b % 4]
        # Pad
        for n in (n1, n2, n3):
            add_pad(buf, t, midi(n + 12), bar * 1.01, 0.058, attack=0.25, release=0.45, harms=(1.0, 0.2, 0.05), detune=0.0035)
        # Bajo saltarín: negras en 1 y 3, corchea en el "y" del 2 y del 4
        for (bt, bn, dur, vol) in ((0.0, bass + 12, 0.9, 0.2), (1.5, bass + 19, 0.42, 0.11), (2.0, bass + 12, 0.9, 0.17), (3.5, bass + 19, 0.42, 0.11)):
            add_exp(buf, t + bt * beat, midi(bn), beat * dur * 1.6, vol, 5.0, harms=(1.0, 0.4, 0.12), attack=0.006)
        # Percusión ligera
        add_kick(buf, t, 0.16, 105.0, 46.0, 0.2, 17.0)
        add_kick(buf, t + 2.0 * beat, 0.13, 100.0, 46.0, 0.2, 18.0)
        for k in range(8):
            add_hat(buf, t + k * beat * 0.5, 0.07, 0.035 if k % 2 == 0 else 0.05, rng)
        # Arpegio interior suave
        arp = (n1 + 12, n2 + 12, n3 + 12, n2 + 24)
        for k in range(8):
            add_exp(buf, t + k * beat * 0.5, midi(arp[(k * 3) % 4]), 0.5, 0.035, 7.0, harms=(1.0, 0.2, 0.0), attack=0.003)
    # Melodía (2 frases x 2 veces, alternando variaciones)
    melody_oct = 0
    for rep in range(4):
        seq = melody_a if rep % 2 == 0 else melody_b
        t = rep * 4 * bar
        for (note, dur) in seq:
            if note is not None:
                d = dur * beat
                add_pad(buf, t, midi(note - 12), d * 0.95, 0.125, attack=0.035, release=0.09, harms=(1.0, 0.38, 0.12), vib=0.35, vib_hz=5.5, detune=0.002)
                add_exp(buf, t, midi(note), d * 1.4, 0.04, 3.0, harms=(1.0, 0.0, 0.0), attack=0.01)
            t += dur * beat
    # Pequeño adorno de flauta al final de cada 8 compases
    add_exp(buf, 8 * bar - beat * 0.5, midi(84), beat * 1.2, 0.045, 4.5, harms=(1.0, 0.25, 0.05), attack=0.01)
    add_exp(buf, 16 * bar - beat * 0.5, midi(84), beat * 1.2, 0.05, 4.0, harms=(1.0, 0.25, 0.05), attack=0.01)
    buf = normalize(buf, 0.62)
    return fade_edges(buf, 18.0, 70.0)


def make_dungeon():
    """Mazmorra: tema oscuro y tenso en Re menor, 132 BPM, 16 compases (~29.1 s)."""
    bpm = 132.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    bars = 16
    total = bar * bars
    buf = new_buf(total)
    # Dm - Bb - Gm - A
    prog = [
        (50, 53, 57, 38),  # Dm
        (46, 50, 53, 34),  # Bb
        (43, 46, 50, 31),  # Gm
        (45, 49, 52, 33),  # A
    ]
    rng = random.Random(9911)
    bass_pat = [0, 0, 12, 0, 0, 7, 0, 12]
    for b in range(bars):
        t = b * bar
        n1, n2, n3, bass = prog[b % 4]
        # Pad frío y disonante (añade la nota de tensión)
        for n in (n1, n2, n3):
            add_pad(buf, t, midi(n), bar * 1.02, 0.075, attack=0.3, release=0.5, harms=(1.0, 0.3, 0.14), detune=0.006)
        add_pad(buf, t, midi(n3 + 1), bar, 0.022, attack=0.5, release=0.6, harms=(1.0, 0.0, 0.0), detune=0.008)
        # Bajo staccato en corcheas
        for k in range(8):
            bn = bass + 12 + bass_pat[k]
            vol = 0.2 if k % 2 == 0 else 0.13
            add_exp(buf, t + k * beat * 0.5, midi(bn), beat * 0.62, vol, 6.5, harms=(1.0, 0.55, 0.32), attack=0.004)
        # Arpegio de 16avos (laúd sombrío)
        arp = (n1 + 12, n2 + 12, n3 + 12, n1 + 24, n3 + 12, n2 + 12, n1 + 24, n3 + 12)
        for k in range(16):
            vol = 0.06 if k % 4 == 0 else 0.04
            add_exp(buf, t + k * beat * 0.25, midi(arp[k % 8]), 0.42, vol, 9.5, harms=(1.0, 0.35, 0.15), attack=0.002)
        # Percusión: bombo en 1 y 3, tambores graves en 2 y 4, hats
        add_kick(buf, t, 0.26, 100.0, 40.0, 0.26, 13.0)
        add_kick(buf, t + 2.0 * beat, 0.22, 96.0, 40.0, 0.26, 14.0)
        add_kick(buf, t + 3.5 * beat, 0.12, 90.0, 44.0, 0.16, 19.0)
        for k in range(8):
            add_hat(buf, t + k * beat * 0.5, 0.055, 0.03 if k % 2 == 0 else 0.042, rng)
        # Tambor metálico en el contratiempo
        add_noise(buf, t + 1.0 * beat, 0.16, 0.09, 24.0, lp=0.55, rng=rng)
        add_noise(buf, t + 3.0 * beat, 0.16, 0.09, 24.0, lp=0.55, rng=rng)
    # Gong grave al inicio de cada mitad
    for gb in (0, 8):
        t = gb * bar
        add_exp(buf, t, midi(26), bar * 1.6, 0.26, 1.6, harms=(1.0, 0.45, 0.22, 0.0)[:3], attack=0.01, detune=0.004)
        add_exp(buf, t, midi(38), bar * 1.3, 0.14, 2.4, harms=(1.0, 0.3, 0.1), attack=0.01)
    # Motivo siniestro de instrumento de viento (compases 4-7 y 12-15)
    motif = [(74, 2.0), (77, 1.0), (76, 1.0), (74, 1.0), (73, 2.0), (69, 1.0), (72, 1.0), (74, 2.0)]
    for start in (4, 12):
        t = start * bar
        for (note, dur) in motif:
            d = dur * beat
            add_pad(buf, t, midi(note - 12), d * 0.96, 0.11, attack=0.05, release=0.14, harms=(1.0, 0.42, 0.3), vib=0.5, vib_hz=6.2, detune=0.004)
            t += d
    buf = normalize(buf, 0.62)
    return fade_edges(buf, 15.0, 60.0)


# ==================================================================== SFX ====
def make_click():
    buf = new_buf(0.085)
    add_sweep(buf, 0.0, 0.07, 1250.0, 880.0, 0.5, decay=42.0, attack=0.001, harms=(1.0, 0.25, 0.0), release=0.02)
    return normalize(fade_edges(buf, 1.0, 10.0), 0.72)


def make_attack():
    buf = new_buf(0.36)
    rng = random.Random(101)
    add_noise(buf, 0.0, 0.3, 0.75, 13.0, lp=0.62, attack=0.012, rng=rng)
    add_sweep(buf, 0.0, 0.3, 2400.0, 520.0, 0.42, decay=8.5, attack=0.006, harms=(1.0, 0.3, 0.12), release=0.04)
    add_sweep(buf, 0.03, 0.22, 3600.0, 1500.0, 0.16, decay=12.0, attack=0.004, harms=(1.0, 0.0, 0.0), release=0.03)
    return normalize(fade_edges(buf, 1.0, 25.0), 0.8)


def make_damage():
    buf = new_buf(0.42)
    rng = random.Random(202)
    add_kick(buf, 0.0, 0.95, 240.0, 52.0, 0.3, 10.0, h2=0.45)
    add_noise(buf, 0.0, 0.2, 0.6, 20.0, lp=0.5, attack=0.001, rng=rng)
    add_sweep(buf, 0.0, 0.26, 420.0, 140.0, 0.35, decay=9.0, attack=0.002, harms=(1.0, 0.5, 0.3), release=0.04)
    return normalize(fade_edges(buf, 1.0, 30.0), 0.85)


def make_buy():
    buf = new_buf(0.8)
    # "Ka-ching": dos campanitas brillantes
    for (t0, f, amp) in ((0.0, 1318.5, 0.5), (0.085, 1760.0, 0.55)):
        add_exp(buf, t0, f, 0.65, amp, 7.5, harms=(1.0, 0.45, 0.16), attack=0.002)
        add_exp(buf, t0, f * 2.76, 0.28, amp * 0.22, 14.0, harms=(1.0, 0.0, 0.0), attack=0.001)
        add_exp(buf, t0, f * 0.5, 0.5, amp * 0.2, 9.0, harms=(1.0, 0.2, 0.0), attack=0.003)
    return normalize(fade_edges(buf, 1.0, 40.0), 0.8)


def make_portal():
    buf = new_buf(1.25)
    rng = random.Random(303)
    add_sweep(buf, 0.0, 1.15, 180.0, 760.0, 0.34, decay=0.6, attack=0.05, harms=(1.0, 0.35, 0.18), vib=0.45, vib_hz=11.0, release=0.25)
    add_sweep(buf, 0.04, 1.1, 270.0, 1140.0, 0.22, decay=0.7, attack=0.06, harms=(1.0, 0.2, 0.1), vib=0.4, vib_hz=14.0, release=0.25)
    add_sweep(buf, 0.12, 1.0, 540.0, 2280.0, 0.1, decay=1.5, attack=0.08, harms=(1.0, 0.0, 0.0), vib=0.3, vib_hz=17.0, release=0.3)
    # Chispas mágicas
    for i in range(9):
        f = rng.uniform(1400.0, 3400.0)
        t0 = 0.08 + i * 0.11
        add_exp(buf, t0, f, 0.35, 0.055, 11.0, harms=(1.0, 0.2, 0.0), attack=0.002)
    add_noise(buf, 0.05, 1.05, 0.16, 1.6, lp=0.8, attack=0.1, rng=rng)
    return normalize(fade_edges(buf, 5.0, 90.0), 0.8)


def make_chest():
    buf = new_buf(1.3)
    rng = random.Random(404)
    # Crujido de madera
    add_sweep(buf, 0.0, 0.16, 150.0, 230.0, 0.3, decay=4.0, attack=0.01, harms=(1.0, 0.6, 0.4), vib=0.2, vib_hz=32.0, release=0.03)
    add_noise(buf, 0.0, 0.14, 0.22, 14.0, lp=0.42, attack=0.004, rng=rng)
    # Arpegio de monedas
    notes = (1046.5, 1318.5, 1568.0, 2093.0, 2637.0)
    for i, f in enumerate(notes):
        t0 = 0.13 + i * 0.062
        add_exp(buf, t0, f, 0.8, 0.42 - i * 0.03, 6.5, harms=(1.0, 0.4, 0.14), attack=0.002)
        add_exp(buf, t0, f * 2.0, 0.2, 0.07, 16.0, harms=(1.0, 0.0, 0.0), attack=0.001)
    return normalize(fade_edges(buf, 1.0, 60.0), 0.8)


def make_dodge():
    buf = new_buf(0.32)
    rng = random.Random(505)
    add_noise(buf, 0.0, 0.27, 0.62, 9.0, lp=0.5, attack=0.02, rng=rng)
    add_sweep(buf, 0.0, 0.27, 280.0, 980.0, 0.36, decay=1.5, attack=0.02, harms=(1.0, 0.25, 0.08), release=0.12)
    add_sweep(buf, 0.0, 0.25, 130.0, 360.0, 0.3, decay=2.0, attack=0.02, harms=(1.0, 0.3, 0.0), release=0.1)
    return normalize(fade_edges(buf, 2.0, 30.0), 0.75)


def make_victory():
    buf = new_buf(1.9)
    beat = 0.135
    seq = (72, 76, 79, 84)
    t = 0.0
    for n in seq:
        add_pad(buf, t, midi(n - 12), beat * 0.95, 0.26, attack=0.012, release=0.05, harms=(1.0, 0.5, 0.24), vib=0.25, vib_hz=6.0, detune=0.002)
        add_exp(buf, t, midi(n), beat * 1.5, 0.1, 4.0, harms=(1.0, 0.3, 0.1), attack=0.004)
        t += beat
    # Acorde final brillante
    for n in (72, 76, 79, 84):
        add_pad(buf, t, midi(n - 12), 1.32, 0.22, attack=0.015, release=0.65, harms=(1.0, 0.5, 0.22), vib=0.4, vib_hz=5.8, detune=0.003)
        add_exp(buf, t, midi(n + 12), 1.25, 0.07, 3.2, harms=(1.0, 0.3, 0.0), attack=0.004)
    add_exp(buf, t, midi(36), 1.3, 0.32, 2.2, harms=(1.0, 0.4, 0.1), attack=0.01)
    # Platillo suave
    rng = random.Random(606)
    add_noise(buf, t, 1.1, 0.22, 3.0, lp=0.85, attack=0.01, rng=rng)
    return normalize(fade_edges(buf, 3.0, 120.0), 0.82)


def make_levelup():
    buf = new_buf(1.5)
    notes = (72, 74, 76, 79, 81, 84)
    t = 0.0
    for i, n in enumerate(notes):
        last = i == len(notes) - 1
        d = 0.75 if last else 0.36
        add_exp(buf, t, midi(n), d, 0.46, 4.2 if last else 8.0, harms=(1.0, 0.42, 0.16), attack=0.002)
        add_exp(buf, t, midi(n + 12), d * 0.8, 0.14, 6.0, harms=(1.0, 0.2, 0.0), attack=0.001)
        t += 0.085
    add_pad(buf, 0.0, midi(60), 0.5, 0.06, attack=0.02, release=0.2, harms=(1.0, 0.3, 0.1))
    return normalize(fade_edges(buf, 2.0, 80.0), 0.8)


def make_jump():
    buf = new_buf(0.34)
    # Salto felino: pequeño "boing" ascendente con aire
    add_sweep(buf, 0.0, 0.22, 240.0, 760.0, 0.55, decay=4.5, attack=0.006, harms=(1.0, 0.35, 0.12), vib=0.25, vib_hz=24.0, release=0.08)
    add_sweep(buf, 0.0, 0.18, 520.0, 1320.0, 0.22, decay=8.0, attack=0.004, harms=(1.0, 0.15, 0.0), release=0.06)
    rng = random.Random(707)
    add_noise(buf, 0.0, 0.2, 0.18, 11.0, lp=0.55, attack=0.01, rng=rng)
    return normalize(fade_edges(buf, 2.0, 45.0), 0.72)


def make_splash():
    buf = new_buf(0.62)
    rng = random.Random(808)
    # Chapoteo: ráfaga de ruido filtrado + burbujas que caen
    add_noise(buf, 0.0, 0.42, 0.8, 6.5, lp=0.55, attack=0.008, rng=rng)
    add_noise(buf, 0.05, 0.35, 0.42, 5.0, lp=0.3, attack=0.02, rng=rng)
    add_sweep(buf, 0.0, 0.26, 620.0, 180.0, 0.34, decay=8.0, attack=0.008, harms=(1.0, 0.3, 0.0), release=0.08)
    for i in range(7):
        t0 = 0.06 + i * 0.05 + rng.uniform(0.0, 0.02)
        f = rng.uniform(900.0, 2200.0)
        add_sweep(buf, t0, 0.09, f, f * 1.7, 0.12, decay=14.0, attack=0.004, harms=(1.0, 0.1, 0.0), release=0.03)
    return normalize(fade_edges(buf, 4.0, 60.0), 0.78)


# =================================================================== MAIN ====
def main():
    only = sys.argv[1] if len(sys.argv) > 1 else "all"
    t_start = time.time()
    jobs = []
    if only in ("all", "music"):
        jobs += [
            ("music", "menu", make_menu),
            ("music", "world", make_world),
            ("music", "dungeon", make_dungeon),
        ]
    if only in ("all", "sfx"):
        jobs += [
            ("sfx", "attack", make_attack),
            ("sfx", "damage", make_damage),
            ("sfx", "buy", make_buy),
            ("sfx", "portal", make_portal),
            ("sfx", "chest", make_chest),
            ("sfx", "click", make_click),
            ("sfx", "dodge", make_dodge),
            ("sfx", "victory", make_victory),
            ("sfx", "levelup", make_levelup),
            ("sfx", "jump", make_jump),
            ("sfx", "splash", make_splash),
        ]
    for kind, name, fn in jobs:
        t0 = time.time()
        buf = fn()
        out = os.path.join(WAV_ROOT, kind, name + ".wav")
        write_wav(out, buf)
        dur = len(buf) / float(SR)
        print("[%s] %-8s %.2f s  %.1f KB  (%.1f s synth)" % (kind, name, dur, os.path.getsize(out) / 1024.0, time.time() - t0), flush=True)
    print("Listo en %.1f s" % (time.time() - t_start))


if __name__ == "__main__":
    main()
