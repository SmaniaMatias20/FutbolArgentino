#!/usr/bin/env python3
"""Genera los sonidos de la hinchada (assets/sonidos/*.wav) sintetizando muchas voces.

Cada voz es una onda de diente de sierra (la cuerda vocal) con su altura, vibrato y
desafinación; las voces de cada vocal se suman y pasan por los formantes de esa vocal
(a, e, o, u). Encima va un poco de ruido de estadio y una reverberación corta.

  murmullo.wav  loop de fondo: charla de miles de personas
  canto.wav     loop de 16 tiempos (0,38 s cada uno, el compás de la tribuna dibujada):
                cántico con bombo
  gol.wav       la explosión del gol del local ("¡GOOOL!")
  uh.wav        el "uhhh" de la ocasión errada
  lamento.wav   el "aaah" cuando el gol es del visitante
  silbatina.wav la silbatina al visitante

Uso:  python3 tools/generar_sonidos.py   (necesita numpy y scipy; se corre una sola vez)
"""
import os
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve

SR = 22050
RNG = np.random.default_rng(7)
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sonidos")

VOCALES = {   # formantes (frecuencia, ganancia)
    "a": [(800, 1.0), (1200, 0.5), (2500, 0.15)],
    "e": [(500, 1.0), (1800, 0.45), (2500, 0.15)],
    "o": [(500, 1.0), (900, 0.6), (2400, 0.1)],
    "u": [(350, 1.0), (700, 0.4), (2300, 0.06)],
}


def banda(x, f, ancho=0.35):
    lo, hi = f * (1 - ancho / 2), min(f * (1 + ancho / 2), SR / 2 - 100)
    return sosfilt(butter(2, [lo, hi], btype="band", fs=SR, output="sos"), x)


def pasabajos(x, f):
    return sosfilt(butter(2, f, btype="low", fs=SR, output="sos"), x)


def vocal(fuente, v):
    return sum(g * banda(fuente, f) for f, g in VOCALES[v])


def sierra(f0):
    """f0: altura (Hz) muestra a muestra."""
    fase = np.cumsum(f0 / SR) + RNG.random()
    return 2 * (fase % 1.0) - 1


def suave(x, n):
    k = np.ones(n) / n
    return np.convolve(x, k, mode="same")


def voz_altura(base, n, vibrato=0.012, deriva=0.03):
    """Altura de una voz: base con vibrato y una deriva lenta (nadie canta afinado)."""
    t = np.arange(n) / SR
    vib = 1 + vibrato * np.sin(2 * np.pi * RNG.uniform(4.5, 6.5) * t + RNG.random() * 6)
    der = 1 + deriva * suave(RNG.standard_normal(n // 512 + 2), 3).repeat(512)[:n] * 0.5
    return base * vib * der


def ruido_rosa(n):
    blanco = RNG.standard_normal(n)
    espectro = np.fft.rfft(blanco)
    f = np.fft.rfftfreq(n, 1 / SR)
    espectro /= np.sqrt(np.maximum(f, 20))
    return np.fft.irfft(espectro, n)


def reverb(x, dur=0.7, mezcla=0.35):
    n = int(dur * SR)
    ir = RNG.standard_normal(n) * np.exp(-np.arange(n) / (n / 5))
    ir = pasabajos(ir, 3000)
    mojado = fftconvolve(x, ir)[: len(x)]
    mojado *= np.max(np.abs(x)) / (np.max(np.abs(mojado)) + 1e-9)
    return x * (1 - mezcla) + mojado * mezcla


def loop(x, largo):
    """Hace que x (más largo que `largo`) se repita sin costura: funde la cola en el comienzo."""
    cruce = len(x) - largo
    y = x[:largo].copy()
    rampa = np.linspace(0, 1, cruce)
    y[:cruce] = x[:cruce] * rampa + x[largo:] * (1 - rampa)
    return y


def normalizar(x, pico=0.9):
    return x * pico / (np.max(np.abs(x)) + 1e-9)


def guardar(nombre, x):
    os.makedirs(SALIDA, exist_ok=True)
    wavfile.write(os.path.join(SALIDA, nombre), SR, (np.clip(x, -1, 1) * 32000).astype(np.int16))
    print(nombre, f"{len(x) / SR:.2f} s")


def coro(n, notas, voces, octava=0.2, dispersion=0.04, vibrato=0.012):
    """notas: lista de (inicio s, duración s, altura Hz, vocal, volumen). Devuelve el coro."""
    por_vocal = {v: np.zeros(n) for v in VOCALES}
    for _ in range(voces):
        desafine = 2 ** (RNG.normal(0, 0.25) / 12)
        oct_ = 2.0 if RNG.random() < octava else 1.0
        for ini, dur, alt, v, vol in notas:
            ini += RNG.normal(0, dispersion)
            a, b = int(max(ini, 0) * SR), int(min(ini + dur, n / SR) * SR)
            if b - a < 64:
                continue
            m = b - a
            alt_v = alt if np.ndim(alt) == 0 else np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(alt)), alt)
            f0 = voz_altura(alt_v * desafine * oct_, m, vibrato)
            env = np.minimum(1, np.arange(m) / (0.04 * SR)) * np.minimum(1, (m - np.arange(m)) / (0.06 * SR))
            if np.ndim(vol):
                env = env * np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(vol)), vol)
            else:
                env = env * vol
            por_vocal[v][a:b] += sierra(f0) * env * RNG.uniform(0.6, 1.0)
    return sum(vocal(x, v) for v, x in por_vocal.items() if np.any(x))


def murmullo():
    largo = 6.0
    n = int((largo + 0.6) * SR)
    por_vocal = {v: np.zeros(n) for v in VOCALES}
    for _ in range(90):   # gente charlando: sílabas a 3-5 por segundo, cada una con una vocal
        base = RNG.uniform(95, 150) if RNG.random() < 0.8 else RNG.uniform(180, 250)
        f0 = voz_altura(np.full(n, base), n, 0.004, 0.12)
        silabas = (RNG.random(n // 1000 + 1) < 0.55).astype(float).repeat(1000)[:n]
        env = suave(silabas, 400) * RNG.uniform(0.3, 1.0)
        v = RNG.choice(list(VOCALES))
        por_vocal[v] += sierra(f0) * env
    charla = sum(vocal(x, v) for v, x in por_vocal.items())
    ruido = banda(ruido_rosa(n), 700, 1.6)
    x = normalizar(charla) * 0.7 + normalizar(ruido) * 0.45
    x = reverb(x, 0.9, 0.45)
    return normalizar(loop(x, int(largo * SR)), 0.8)


def bombo(n, golpes, tiempo):
    x = np.zeros(n)
    m = int(0.45 * SR)
    t = np.arange(m) / SR
    golpe = np.sin(2 * np.pi * np.cumsum(55 + 45 * np.exp(-t * 25)) / SR) * np.exp(-t * 9)
    golpe += pasabajos(RNG.standard_normal(m), 900) * np.exp(-t * 60) * 0.6
    for g, fuerte in golpes:
        a = int(g * tiempo * SR)
        b = min(n, a + m)
        x[a:b] += golpe[: b - a] * fuerte
    return x


def canto():
    tiempo = 0.38            # el compás de la tribuna dibujada (partido.gd, periodo normal)
    largo = 16 * tiempo
    n = int((largo + 0.5) * SR)
    re = 147.0
    st = lambda s: re * 2 ** (s / 12)
    # "o-le-le, o-la-la": cuatro compases de cuatro tiempos
    melodia = [(0, "o"), (0, "e"), (2, "e"), (4, "o"), (4, "e"), (2, "e"), (0, "a"), (-1, "a"),
               (0, "o"), (0, "e"), (2, "e"), (4, "o"), (5, "a"), (4, "a"), (2, "a"), (0, "o")]
    notas = []
    for i, (s, v) in enumerate(melodia):
        dur = tiempo * (1.9 if i in (7, 15) else 0.95)
        notas.append((i * tiempo, dur, st(s), v, 1.0 if i % 4 == 0 else 0.8))
    # la cola del último compás se repite al principio para que el loop no corte
    notas += [(largo + i * tiempo, tiempo * 0.95, st(s), v, 0.8) for i, (s, v) in enumerate(melodia[:2])]
    voces = coro(n, notas, 60, dispersion=0.035)
    golpes = []
    for c in range(5):
        golpes += [(c * 4 + 0, 1.0), (c * 4 + 1.5, 0.6), (c * 4 + 2, 0.9), (c * 4 + 3, 0.7), (c * 4 + 3.5, 0.5)]
    golpes = [(g, f) for g, f in golpes if g * tiempo < (largo + 0.5) - 0.01]
    bo = bombo(n, golpes, tiempo)
    x = normalizar(voces) * 0.8 + normalizar(bo) * 0.55 + normalizar(banda(ruido_rosa(n), 700, 1.6)) * 0.12
    x = reverb(x, 0.8, 0.35)
    return normalizar(loop(x, int(largo * SR)), 0.85)


def gol():
    dur = 4.6
    n = int(dur * SR)
    t = np.linspace(0, 1, 50)
    altura = 150 * np.interp(t, [0, 0.08, 0.6, 1], [0.85, 1.35, 1.3, 1.1])
    volumen = np.interp(t, [0, 0.05, 0.6, 1], [0.4, 1.0, 0.85, 0.0])
    voces = coro(n, [(0.05, 3.8, altura, "o", volumen)], 110, octava=0.25, dispersion=0.12, vibrato=0.02)
    # la "G" y el estallido: ruido que sube de golpe y se queda como griterío
    tt = np.arange(n) / SR
    ruido = banda(ruido_rosa(n), 900, 1.7) * np.minimum(1, tt / 0.12) * np.exp(-np.maximum(tt - 0.4, 0) * 0.55)
    x = normalizar(voces) * 0.85 + normalizar(ruido) * 0.6 + normalizar(silbidos(n, 12, 0.3, 3.0)) * 0.15
    x = reverb(x, 1.0, 0.4)
    x *= np.minimum(1, (n - np.arange(n)) / (0.5 * SR))
    return normalizar(x, 0.95)


def uh():
    dur = 1.6
    n = int(dur * SR)
    t = np.linspace(0, 1, 40)
    altura = 140 * np.interp(t, [0, 0.25, 1], [1.0, 1.3, 0.85])
    volumen = np.interp(t, [0, 0.25, 1], [0.3, 1.0, 0.0])
    voces = coro(n, [(0.0, 1.5, altura, "u", volumen)], 80, dispersion=0.05)
    tt = np.arange(n) / SR
    ruido = banda(ruido_rosa(n), 600, 1.4) * np.exp(-tt * 2.5) * np.minimum(1, tt / 0.15)
    x = reverb(normalizar(voces) * 0.85 + normalizar(ruido) * 0.3, 0.8, 0.4)
    return normalizar(x, 0.9)


def lamento():
    dur = 2.4
    n = int(dur * SR)
    t = np.linspace(0, 1, 40)
    altura = 170 * np.interp(t, [0, 0.15, 1], [1.0, 1.05, 0.6])
    volumen = np.interp(t, [0, 0.1, 1], [0.5, 1.0, 0.0])
    voces = coro(n, [(0.0, 2.2, altura, "a", volumen)], 70, dispersion=0.08)
    x = reverb(normalizar(voces) * 0.8 + normalizar(silbidos(n, 10, 0.6, 1.8)) * 0.35, 0.8, 0.4)
    return normalizar(x, 0.8)


def silbidos(n, cuantos, desde, hasta):
    x = np.zeros(n)
    for _ in range(cuantos):
        ini = RNG.uniform(desde * 0.5, desde + 0.3)
        dur = RNG.uniform(0.5, min(1.3, hasta))
        a, b = int(ini * SR), min(n, int((ini + dur) * SR))
        m = b - a
        if m < 100:
            continue
        tt = np.arange(m) / SR
        forma = RNG.integers(3)   # parejo, "fiuuu" que baja o que sube
        f = RNG.uniform(1700, 3100) * (1 + [0, -0.25, 0.15][forma] * tt / dur)
        f *= 1 + 0.012 * np.sin(2 * np.pi * RNG.uniform(5, 8) * tt)
        env = np.minimum(1, tt / 0.03) * np.minimum(1, (dur - tt) / 0.08) * RNG.uniform(0.4, 1.0)
        tono = np.sin(2 * np.pi * np.cumsum(f) / SR)
        aire = banda(RNG.standard_normal(m), float(np.mean(f)), 0.3) * 0.25
        x[a:b] += (tono + aire) * env
    return x


def silbatina():
    n = int(1.5 * SR)
    x = silbidos(n, 22, 0.0, 1.2)
    x += normalizar(banda(ruido_rosa(n), 2600, 0.8)) * 0.08 * np.exp(-np.arange(n) / SR * 1.5)
    x = reverb(x, 0.6, 0.3)
    x *= np.minimum(1, (n - np.arange(n)) / (0.25 * SR))
    return normalizar(x, 0.75)


if __name__ == "__main__":
    guardar("murmullo.wav", murmullo())
    guardar("canto.wav", canto())
    guardar("gol.wav", gol())
    guardar("uh.wav", uh())
    guardar("lamento.wav", lamento())
    guardar("silbatina.wav", silbatina())
