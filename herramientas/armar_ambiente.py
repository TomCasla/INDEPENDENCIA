"""Arma los sonidos de las cinemáticas: tambores de desfile, gente que festeja, campanas, fuego y galope. Obra propia.
Todos se repiten sin corte. Uso: python3 herramientas/armar_ambiente.py sonidos. Lo mismo que armar_musica.py, más scipy."""
import subprocess
import sys
import tempfile
import wave

import mido
import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

from armar_musica import BANCO, Pista, T, golpe

HZ = 44100
az = np.random.default_rng(1816)


def dar_vuelta(x, n):
    """Lo que sobra del final se suma al principio, así el sonido se repite sin corte."""
    y = np.zeros(n)
    for i in range(0, len(x), n):
        p = x[i:i + n]
        y[:len(p)] += p
    return y


def banda(x, a, b, orden=2):
    return sosfilt(butter(orden, [a, b], "band", fs=HZ, output="sos"), x)


def sala(x, n, tarda=.9, cuanto=.35, brillo=3500):
    k = int(HZ * tarda)
    r = az.normal(size=k) * np.exp(-np.arange(k) / HZ * 6.5 / tarda)
    r = sosfilt(butter(1, brillo, "low", fs=HZ, output="sos"), r)
    r /= np.sqrt((r ** 2).sum())
    return dar_vuelta(np.concatenate([x, np.zeros(k)]) + cuanto * np.append(fftconvolve(x, r), 0), n)


def guardar(capas, salida, db, calidad=3):
    x = np.stack(capas, 1)
    x = np.tanh(x / np.abs(x).max() * 1.4)
    x *= 10 ** (db / 20) / np.sqrt((x ** 2).mean())
    x = np.clip(x, -.97, .97)
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        with wave.open(t.name, "wb") as w:
            w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(HZ)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", t.name, "-c:a", "libvorbis", "-q:a", str(calidad), salida], check=True)


def tambores(salida):
    """Marcha de cajas y bombo, al paso de la tropa: 129,6 por minuto (Cinematica.PASO_VEL)."""
    ppm, compases = 129.6, 8
    caja, caja2, bombo = Pista(48, 9, 120), Pista(48, 9, 96), Pista(48, 9, 122)
    dibujos = ["X..xX.xxX..xx.xx", "X..xX.xxX.xxX...", "X..xX.xxX..xx.xx", "X.xxX.xxXxxxXxxx"]
    for c in range(compases):
        for i, g in enumerate(dibujos[c % 4]):
            if g != ".":
                golpe(caja, c * 4 + i / 4, 104 if g == "X" else 66, g == "X" and i % 8 == 0)
                golpe(caja2, c * 4 + i / 4 + .02, 88 if g == "X" else 52)
        for t in (0, 2):
            bombo.nota(c * 4 + t, 36, .5, 116)
            bombo.nota(c * 4 + t, 41, .5, 92)
    m = mido.MidiFile(ticks_per_beat=T)
    m.tracks += [mido.MidiTrack([mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(ppm))])] + [p.pista() for p in (caja, caja2, bombo)]
    n = round(compases * 4 * 60 / ppm * HZ)
    with tempfile.TemporaryDirectory() as d:
        m.save(f"{d}/a.mid")
        subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", str(HZ), "-T", "raw", "-O", "s16", "-F", f"{d}/a.raw", BANCO, f"{d}/a.mid"], check=True, stdout=subprocess.DEVNULL)
        x = np.fromfile(f"{d}/a.raw", "<i2").reshape(-1, 2) / 32768
    x -= .6 * sosfilt(butter(1, 150, "low", fs=HZ, output="sos"), x, axis=0)  # que el bombo no tape las cajas
    guardar([dar_vuelta(x[:, 0], n), dar_vuelta(x[:, 1], n)], salida, -19)


# Formantes de las vocales: frecuencia y fuerza
VOCALES = {"i": [(300, 1), (2250, .5), (3000, .3)], "a": [(780, 1), (1250, .6), (2600, .25)], "e": [(480, 1), (1950, .5), (2600, .3)], "o": [(480, 1), (900, .6), (2500, .15)]}


def grito(que, tono, dura):
    """Una voz que grita: un zumbido con el tono que sube y baja, pasado por la forma de la boca."""
    n = int(dura * HZ)
    t = np.arange(n) / n
    f = tono * (1 + .22 * np.sin(np.pi * np.minimum(t * 1.25, 1)) - .16 * t ** 2) * (1 + .012 * np.sin(2 * np.pi * 5.5 * t * dura + az.uniform(0, 6)))
    f *= 1 + .01 * np.cumsum(az.normal(size=n)) / np.sqrt(n)
    fase = np.cumsum(f) / HZ
    voz = 2 * (fase % 1) - 1 + .16 * az.normal(size=n)
    voz = np.append(voz[0], np.diff(voz) * .8 + voz[1:] * .25)
    y = np.zeros(n)
    partes = np.linspace(0, 1, len(que) + 1) ** (1.35 if len(que) > 1 else 1)
    for i, v in enumerate(que):
        peso = np.clip((t - partes[i]) / .07 + .5, 0, 1) * np.clip((partes[i + 1] - t) / .07 + .5, 0, 1)
        for (g, k) in VOCALES[v]:
            g *= az.uniform(.93, 1.12) * (1.13 if tono > 230 else 1)
            y += k * peso * banda(voz, g * .88, g * 1.13, 1)
    return y * np.minimum(1, t * dura / .05) * np.minimum(1, (1 - t) * dura / .22)


def multitud(salida, dura=14, voces=150, palmas=26, db=-21):
    n = int(dura * HZ)
    lados = [np.zeros(2 * n), np.zeros(2 * n)]
    for _ in range(voces):
        mujer = az.random() < .5
        que = ["ia", "ia", "e", "a", "o", "ea", "ia"][az.integers(7)]
        g = grito(que, az.uniform(280, 430) if mujer else az.uniform(150, 260), az.uniform(.55, 1.5))
        lejos = az.random() ** .7
        g = sosfilt(butter(1, 5200 - 3600 * lejos, "low", fs=HZ, output="sos"), g) * (1.05 - .85 * lejos) / (np.abs(g).max() + .01)
        i, p = az.integers(n), az.uniform(.15, .85)
        lados[0][i:i + len(g)] += g * np.sqrt(1 - p)
        lados[1][i:i + len(g)] += g * np.sqrt(p)
    for _ in range(palmas):  # cada uno aplaude a su ritmo
        c, p, tono, fuerza = az.uniform(.2, .3), az.uniform(.1, .9), az.uniform(900, 1900), az.uniform(.05, .3)
        t = az.uniform(0, c)
        while t < dura:
            k = int(.03 * HZ)
            y = banda(az.normal(size=k), tono * .7, tono * 1.5, 1) * np.exp(-np.arange(k) / HZ * 190) * fuerza * az.uniform(.7, 1.1)
            i = int(t * HZ)
            lados[0][i:i + k] += y * np.sqrt(1 - p)
            lados[1][i:i + k] += y * np.sqrt(p)
            t += c * az.normal(1, .06)
    guardar([sala(x, n, 1.1, .5) for x in lados], salida, db)


def campanas(salida, dura=9.6):
    n = int(dura * HZ)
    lados = [np.zeros(3 * n), np.zeros(3 * n)]
    parciales = [(.5, .5, 1.0), (1, 1, .85), (1.19, .7, .62), (1.5, .45, .5), (2, .8, .42), (2.51, .35, .28), (2.66, .3, .26), (3.01, .3, .2), (4.1, .2, .12), (5.4, .12, .08)]
    for tono, cada, desde, p in [(392, 1.2, 0, .3), (523, .8, .3, .7), (294, 2.4, .1, .5)]:
        t = desde
        while t < dura - .05:
            k = int(5.5 * HZ)
            s = np.arange(k) / HZ
            y = sum(a * np.sin(2 * np.pi * tono * r * s + az.uniform(0, 6)) * np.exp(-s / (3.4 * d)) for r, a, d in parciales)
            y[:200] *= np.linspace(0, 1, 200)
            i = int((t + az.normal(0, .012)) * HZ) % n
            y *= az.uniform(.75, 1)
            lados[0][i:i + k] += y * np.sqrt(1 - p)
            lados[1][i:i + k] += y * np.sqrt(p)
            t += cada
    guardar([sala(x, n, 1.6, .4, 2500) for x in lados], salida, -24)


def fuego(salida, dura=9):
    n = int(dura * HZ)
    lados = []
    for _ in range(2):
        h = HZ // 2
        r = az.normal(size=n + 2 * h)
        y = (banda(r, 60, 420, 1) * 1.2 + banda(r, 800, 4000, 1) * .12)[h:]
        y *= np.interp(np.arange(n + h), np.linspace(0, n + h, 34), az.uniform(.5, 1, 34))
        borde = np.linspace(0, 1, h)
        y[:h] = y[:h] * borde + y[n:] * (1 - borde)
        y = y[:n]
        for _ in range(110):
            k = int(az.uniform(.002, .016) * HZ)
            i = az.integers(n - k)
            y[i:i + k] += az.normal(size=k) * np.exp(-np.arange(k) / k * 5) * az.pareto(2.2) * .7
        lados.append(sosfilt(butter(1, 7000, "low", fs=HZ, output="sos"), y))
    guardar(lados, salida, -25)


def galope(salida, trancos=6, tranco=.46):
    n = int(trancos * tranco * HZ)
    y = np.zeros(2 * n)
    for t in range(trancos):
        for d, f in [(0, .8), (.115, .7), (.2, 1)]:
            k = int(.09 * HZ)
            s = np.arange(k) / HZ
            g = np.sin(2 * np.pi * (95 * s + 1.6 * (1 - np.exp(-s * 60)))) * np.exp(-s * 48) + banda(az.normal(size=k), 300, 1700, 1) * np.exp(-s * 85) * .5
            i = int((t * tranco + d + az.normal(0, .006) + .02) * HZ)
            y[i:i + k] += g * f * az.uniform(.8, 1.05)
    x = sala(y, n, .35, .25)
    guardar([x, x], salida, -21)


if __name__ == "__main__":
    for f in (tambores, multitud, campanas, fuego, galope):
        if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]:
            f(f"{sys.argv[1]}/{f.__name__}.ogg")
