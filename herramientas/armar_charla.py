"""Arma el sonido de las charlas: la pluma que acompaña cada frase. Obra propia.
Se repite sin corte. Uso: python3 herramientas/armar_charla.py sonidos. Necesita numpy y ffmpeg."""
import subprocess
import sys
import tempfile
import wave

import numpy as np

HZ = 44100
az = np.random.default_rng(1816)


def banda(x, a, b):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / HZ)
    f[(hz < a) | (hz > b)] = 0
    return np.fft.irfft(f, len(x))


def guardar(x, salida, pico):
    x = x / np.abs(x).max() * 10 ** (pico / 20)
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        with wave.open(t.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", t.name, "-c:a", "libvorbis", "-q:a", "3", salida], check=True)


def poner(x, en, y):
    i = int(en * HZ)
    idx = (i + np.arange(len(y))) % len(x)  # lo que sobra vuelve al principio
    np.add.at(x, idx, y)


def pluma(salida):
    """Rasguidos cortos sobre el papel, parejos pero no iguales."""
    x = np.zeros(int(HZ * 1.6))
    t = .02
    while t < 1.58:
        n = int(HZ * az.uniform(.018, .045))
        r = banda(az.normal(size=n), 1800, 6500) * np.sin(np.linspace(0, np.pi, n)) ** 2
        poner(x, t, r * az.uniform(.5, 1.0))
        t += az.uniform(.055, .11)
    guardar(x, salida, -9)


pluma(sys.argv[1] + "/pluma.ogg")
