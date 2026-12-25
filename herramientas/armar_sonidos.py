"""Arma los efectos del juego a partir de muestras de Freedoom (licencia BSD de 3 cláusulas)
y de las espadas de MegaGlest (CC BY-SA 3.0).
Uso: python3 armar_sonidos.py <carpeta con los DS*.dmx> <carpeta con swordman_attack*.wav> <carpeta de salida>. Necesita numpy y ffmpeg."""
import struct
import subprocess
import sys

import numpy as np

HZ = 44100
azar = np.random.default_rng(1816)
entrada, espadas, salida = sys.argv[1:4]


def muestra(nombre):
    b = open(f"{entrada}/{nombre}.dmx", "rb").read()
    _, hz, n = struct.unpack("<HHI", b[:8])
    y = np.frombuffer(b[8:8 + n], np.uint8).astype(float)[16:-16] / 128 - 1
    return y - y.mean(), hz


def tono(par, k):
    """La misma muestra a 44100 Hz, más grave si k < 1."""
    y, hz = par
    n = int(len(y) * HZ / hz / k)
    return np.interp(np.arange(n) * hz * k / HZ, np.arange(len(y)), y)


def filtro(y, bajo=0, alto=HZ / 2):
    f = np.fft.rfft(y, len(y) * 2)
    w = np.fft.rfftfreq(len(y) * 2, 1 / HZ)
    f *= 1 / np.sqrt(1 + (w / alto) ** 4)
    if bajo:
        f *= (w / bajo) ** 2 / np.sqrt(1 + (w / bajo) ** 4)
    return np.fft.irfft(f)[:len(y)]


def campo(y, largo, cae, mezcla, tope):
    """Eco de campo abierto: cola de ruido apagada y dos rebotes en los cerros."""
    n = int(largo * HZ)
    t = np.arange(n) / HZ
    r = filtro(azar.normal(size=n) * np.exp(-t * cae), 60, tope)
    r /= np.sqrt((r ** 2).sum())
    seco = np.concatenate([y, np.zeros(n)])
    f = np.fft.irfft(np.fft.rfft(y, len(seco)) * np.fft.rfft(r, len(seco)), len(seco))
    z = seco + f * mezcla
    for d, g in [(.33, .16), (.61, .09)]:
        k = int(d * HZ)
        z[k:] += filtro(seco, 0, 900)[:-k] * g
    return z


def poner(z, y, en, g=1.0):
    k = int(en * HZ)
    y = y[:len(z) - k]
    z[k:k + len(y)] += y * g


def guardar(nombre, y, pico=.9):
    y = np.tanh(y / np.abs(y).max() * 1.6)
    y *= pico / np.abs(y).max()
    c = min(len(y), int(.15 * HZ))
    y[-c:] *= np.linspace(1, 0, c)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(HZ), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", f"{salida}/{nombre}.ogg"],
                   input=(y * 32767).astype("<i2").tobytes(), check=True)


tiros = [muestra("DSSHOTGN"), muestra("DSPISTOL"), muestra("DSDSHTGN")]
for v in range(3):  # tres descargas distintas, para que no se repita siempre la misma
    z = np.zeros(int(1.3 * HZ))
    for i in range(10):
        en = 0 if i == 0 else abs(azar.normal(.16, .12))
        poner(z, tono(tiros[azar.integers(3)], azar.uniform(.72, 1.0)), en, azar.uniform(.35, 1))
    guardar(f"fusiles{v + 1}", campo(filtro(z, 90, 7500), 1.4, 4.5, .55, 2600))

for v in range(2):
    z = np.zeros(int(2.0 * HZ))
    t = np.arange(len(z)) / HZ
    poner(z, tono(muestra("DSBAREXP"), .62 + .06 * v), 0, 1)
    poner(z, tono(muestra("DSRXPLOD"), .8), .015, .6)
    poner(z, tono(muestra("DSSHOTGN"), .6), 0, .5)
    z += np.sin(2 * np.pi * (34 * t + 5 * (1 - np.exp(-t * 9)))) * np.exp(-t * 4.5) * .8
    z *= np.clip((len(z) - np.arange(len(z))) / (.9 * HZ), 0, 1)
    guardar(f"canon{v + 1}", campo(filtro(z, 28, 4200), 2.4, 2.4, .7, 1100), .95)



def grabacion(ruta):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-f", "s16le", "-ar", str(HZ), "-ac", "1", "-"],
                       capture_output=True, check=True).stdout
    return np.frombuffer(b, "<i2") / 32768


# Espadas: choques de acero grabados para MegaGlest. Cada uno arranca justo en el golpe.
aceros, enteros = [], []
for n in ("swordman_attack2", "swordman_attack3", "swordman_attack6", "swordman_attack8", "swordman_attack10",
          "swordman_attack12", "guard_attack2", "guard_attack8"):
    y = grabacion(f"{espadas}/{n}.wav")
    agudo = filtro(filtro(y, 2600), 2600)
    golpe = int(np.argmax(np.convolve(agudo ** 2, np.ones(400), "same")))
    aceros.append(filtro(filtro(y, 1500), 1500)[max(0, golpe - 500):])
    aceros[-1] /= np.abs(aceros[-1]).max()
    enteros.append(y / np.abs(y).max())
for v in range(3):
    z = np.zeros(int(2.1 * HZ))
    en = .02
    while en < 1.75:
        y = tono((aceros[azar.integers(len(aceros))], HZ), azar.uniform(.84, 1.12))
        poner(z, y, en, azar.uniform(.55, 1))
        en += azar.choice([.11, .17, .24, .3])
    for k in range(4):  # esfuerzo de los que pelean, más atrás
        poner(z, filtro(tono((enteros[azar.integers(len(enteros))], HZ), azar.uniform(.85, 1)), 90, 2500), .1 + k * .42, .3)
    guardar(f"choque{v + 1}", campo(z, .7, 8, .22, 5000), .75)

t = np.arange(int(.09 * HZ)) / HZ  # toque seco, como madera
guardar("clic", (np.sin(2 * np.pi * 880 * t) + .6 * np.sin(2 * np.pi * 2130 * t)) * np.exp(-t * 85)
        + azar.normal(size=len(t)) * np.exp(-t * 600) * .4, .45)
guardar("paso", (np.sin(2 * np.pi * 620 * t)) * np.exp(-t * 110), .16)
