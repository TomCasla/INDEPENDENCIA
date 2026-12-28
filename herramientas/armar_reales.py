"""Arma efectos a partir de grabaciones de 0 A.D. (Wildfire Games) y MegaGlest, las dos CC BY-SA 3.0:
galope, marcha, campo, fuego, lluvia, multitud, hacha, derrumbe y barricada; y compone el toque de alarma.
Uso: python3 herramientas/armar_reales.py <audio de 0 A.D.> <datos de MegaGlest> <sonidos> [cuáles].
Los datos salen de los paquetes 0ad-data y megaglest-data de Ubuntu. Además pide lo mismo que armar_ambiente.py."""
import subprocess
import sys
import zlib

import numpy as np
from scipy.signal import butter, sosfilt

from armar_ambiente import HZ, banda, guardar, multitud as gritos, sala
from armar_musica import Pista, golpe, redoble
from armar_toques import grabar

AD, MG, SALIDA = sys.argv[1:4]
az = np.random.default_rng(1816)


def leer(ruta, canales=1):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-f", "f32le", "-ar", str(HZ), "-ac", str(canales), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(b, "<f4").astype(float)
    return x.reshape(-1, canales) if canales > 1 else x


def corte(x, k, tipo, orden=2):
    return sosfilt(butter(orden, k, tipo, fs=HZ, output="sos"), x, axis=0)


def vuelta(x, n, h):
    """Un tramo de n que se repite: lo que sigue al final se funde con el principio."""
    b = np.sin(np.linspace(0, np.pi / 2, h))
    b = b[:, None] if x.ndim > 1 else b
    y = x[:n].copy()
    y[:h] = y[:h] * b + x[n:n + h] * b[::-1]
    return y


def golpes(x, junta=.05, antes=.012, dura=.11, piso=.22):
    """Separa los golpes sueltos de una grabación, cada uno desde su ataque."""
    e = np.convolve(np.abs(x), np.ones(200) / 200, "same")
    altos = np.flatnonzero(e > e.max() * piso)
    ini = altos[np.insert(np.diff(altos) > junta * HZ, 0, True)]
    k = int(dura * HZ)
    r = []
    for i in ini:
        y = x[max(0, i - int(antes * HZ)):][:k].copy()
        y[-len(y) // 4:] *= np.linspace(1, 0, len(y[-len(y) // 4:]))
        r.append(y / (np.abs(y).max() + 1e-9))
    return r


def poner(lados, y, t, fuerza, p, n):
    i = np.arange(len(y)) + int(t * HZ)
    np.add.at(lados[0], i % n, y * fuerza * np.sqrt(1 - p))
    np.add.at(lados[1], i % n, y * fuerza * np.sqrt(p))


def agudo(y, k):
    return np.interp(np.arange(int(len(y) / k)) * k, np.arange(len(y)), y)


def galope():
    """Cuatro caballos, cada uno con su paso; el de adelante se distingue."""
    cascos = [g for i in range(6) for g in golpes(leer(f"{AD}/actor/mounted/movement/mstep11{i}.ogg"))]
    trancos, tranco = 10, .5
    n = int(trancos * tranco * HZ)
    lados = [np.zeros(n), np.zeros(n)]
    for fuerza, p, corre, tono in [(1, .5, 0, 1), (.5, .25, .17, .93), (.42, .75, .31, 1.06), (.3, .6, .42, .88)]:
        for t in range(trancos):
            for d, f in [(0, .75), (.105, .7), (.2, 1)]:
                y = agudo(cascos[az.integers(len(cascos))], tono * az.uniform(.94, 1.05))
                poner(lados, y, t * tranco + d + corre + az.normal(0, .007), fuerza * f * az.uniform(.75, 1.05), p, n)
    guardar([sala(corte(x, 6500, "low", 1), n, .3, .22) for x in lados], f"{SALIDA}/galope.ogg", -21)


def marcha():
    """Una compañía que camina sobre tierra: muchos pies casi juntos, al paso de Regimiento."""
    pies = [g for a in (11, 13) for g in golpes(leer(f"{AD}/actor/human/movement/hstep_dirt_MN_{a}.ogg"), .2, .06, .3, .3)]
    pasos, cada = 12, .47
    n = int(pasos * cada * HZ)
    lados = [np.zeros(n), np.zeros(n)]
    for i in range(pasos):
        for _ in range(16):
            y = agudo(pies[az.integers(len(pies))], az.uniform(.82, 1.15))
            poner(lados, y, i * cada + az.normal(0, .032), az.uniform(.3, 1), az.uniform(.15, .85), n)
    guardar([corte(corte(x, 5500, "low", 1), 90, "high") for x in lados], f"{SALIDA}/marcha.ogg", -27)


def campo():
    """Pájaros y viento, grabados."""
    x = corte(leer(f"{MG}/tilesets/spring/sounds/day.ogg", 2), 180, "high")
    n = 26 * HZ
    x = vuelta(x[HZ:], n, 2 * HZ)
    guardar([x[:, 0], x[:, 1]], f"{SALIDA}/campo.ogg", -30)


def fuego():
    """Leña que chisporrotea, con el rumor grave de las llamas atrás."""
    n, h = 16 * HZ, HZ // 2
    lados = []
    for lado in range(2):
        y = np.zeros(n + HZ * 6)
        t = 0
        k = 0
        while t < n + h:
            x = leer(f"{AD}/attack/fire/c_{11 + (k * 2 + lado * 3) % 9}.ogg")[int(.5 * HZ):]
            b = np.ones(len(x))
            b[:h] = np.sin(np.linspace(0, np.pi / 2, h))
            b[-h:] = b[:h][::-1]
            fin = min(len(y), t + len(x))
            y[t:fin] += (x * b)[:fin - t]
            t += len(x) - h
            k += 1
        y = np.tanh(y / y.std() * .35)  # que ninguna chispa salte más que el resto
        r = banda(az.normal(size=len(y)), 50, 260, 1)
        r *= np.interp(np.arange(len(y)), np.linspace(0, len(y), 60), az.uniform(.5, 1, 60))
        lados.append(vuelta(y / y.std() + .55 * r / r.std(), n, h))
    guardar(lados, f"{SALIDA}/fuego.ogg", -25)


def lluvia():
    x = corte(leer(f"{AD}/ambient/weather/rain_11.ogg", 2)[10 * HZ:40 * HZ], 7000, "low", 1)
    x = vuelta(x, 24 * HZ, 2 * HZ)
    guardar([x[:, 0], x[:, 1]], f"{SALIDA}/lluvia.ogg", -30)


def multitud():
    """El murmullo es de gente de verdad; los vivas, de armar_ambiente.py, quedan atrás."""
    n = 14 * HZ
    gritos(f"{SALIDA}/multitud.ogg", 14, 170, 40)
    v = corte(leer(f"{SALIDA}/multitud.ogg", 2)[:n], 3200, "low", 1)
    v = np.pad(v, ((0, n - len(v)), (0, 0)))
    lados = []
    for lado, (a, b) in enumerate([(10, 12), (12, 10)]):
        y = 0
        for cual, k in ((a, 1.0), (b, 1.06), (10, .95)):
            x = agudo(leer(f"{AD}/ambient/building/amb_trade_{cual}.ogg"), k)[int((.3 + lado * 1.7) * HZ):]
            x = corte(corte(x, 220, "high"), 4500, "low", 1)
            y = y + vuelta(x, n, HZ) / x.std()
        lados.append(y / y.std() + .75 * v[:, lado] / v.std())
    guardar(lados, f"{SALIDA}/multitud.ogg", -21)


def suelto(x, salida, db):
    x = x.copy()
    k = int(.4 * HZ)
    x[-k:] *= np.linspace(1, 0, k) ** 2
    guardar([x], salida, db)


def hacha():
    """Hachazos y culatazos contra la madera."""
    z = np.zeros(int(1.5 * HZ))
    for i, t in enumerate([.04, .2, .42, .55, .78, .95]):
        x = leer(f"{AD}/resource/lumbering/lumber_tree_{az.integers(1, 27):02d}.ogg")
        x = x / np.abs(x).max()
        x = x[max(0, int(np.argmax(np.abs(x) > .3)) - 60):]
        j = int(t * HZ)
        x = x[:len(z) - j]
        z[j:j + len(x)] += x * az.uniform(.6, 1)
    suelto(z, f"{SALIDA}/hacha.ogg", -19)


def derrumbe():
    x = leer(f"{AD}/attack/destruction/building_collapse_large_02.ogg")
    suelto(x[int(.85 * HZ):int(4.6 * HZ)], f"{SALIDA}/derrumbe.ogg", -18)


def barricada():
    x = leer(f"{AD}/resource/lumbering/lumber_treeexpire_04.ogg")
    suelto(x[int(.02 * HZ):int(2.9 * HZ)], f"{SALIDA}/barricada.ogg", -20)


def alarma():
    """Clarín y caja que llaman a las armas."""
    clarin, eco, caja = Pista(56, 1, 112, 58), Pista(56, 2, 70, 84), Pista(48, 9, 112)
    for t, n, d in [(.5, 62, .2), (.75, 62, .2), (1, 67, .45), (1.5, 62, .2), (1.75, 62, .2), (2, 67, .45), (2.5, 67, .2), (2.75, 71, .2), (3, 74, 1.7)]:
        clarin.nota(t, n, d, 108)
        eco.nota(t + .06, n - 12, d, 84)
        golpe(caja, t, 96, t == int(t))
    redoble(caja, 0, .5, 40, 96)
    redoble(caja, 3, 1.6, 92, 30)
    grabar([clarin, eco, caja], 116, 3.4, f"{SALIDA}/alarma.ogg")


for f in (galope, marcha, campo, fuego, lluvia, multitud, hacha, derrumbe, barricada, alarma):
    if len(sys.argv) < 5 or f.__name__ in sys.argv[4:]:
        az = np.random.default_rng(1816 + zlib.crc32(f.__name__.encode()) % 1000)
        f()
