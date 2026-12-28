"""Arma el sonido de fondo de las batallas con nieve. Obra propia; se repite sin corte. La lluvia la arma armar_reales.py.
Uso: python3 herramientas/armar_clima.py sonidos. Pide lo mismo que armar_ambiente.py."""
import sys

import numpy as np
from scipy.signal import butter, sosfilt

from armar_ambiente import HZ, az, banda, guardar


def unir(y, n, h):
    """El final se funde con el principio."""
    b = np.sin(np.linspace(0, np.pi / 2, h))
    y = y.copy()
    y[:h] = y[:h] * b + y[n:n + h] * b[::-1]
    return y[:n]


def vaiven(n, puntos, a, b):
    """Una curva lenta al azar que termina donde empieza."""
    v = az.uniform(a, b, puntos)
    v = np.append(v, v[:2])
    x = np.arange(n) / n * puntos
    i = x.astype(int)
    k = (1 - np.cos((x - i) * np.pi)) / 2
    return v[i] * (1 - k) + v[i + 1] * k


def ruido(n, a, b):
    h = HZ
    return unir(banda(az.normal(size=n + 2 * h), a, b, 1)[h:], n, h)


def soplo(n):
    """Viento: tres franjas de ruido que suben y bajan cada una por su lado."""
    return sum(f * ruido(n, a, b) / np.sqrt(b - a) * vaiven(n, 9, .15, 1) ** 1.6 for a, b, f in [(90, 260, 1.0), (260, 620, .8), (620, 1300, .35)])


def viento(salida, dura=20):
    n = int(dura * HZ)
    comun = soplo(n)
    lados = []
    for _ in range(2):
        y = comun + .5 * soplo(n)
        lados.append(sosfilt(butter(1, 2500, "low", fs=HZ, output="sos"), y))
    guardar(lados, salida, -28)


if __name__ == "__main__":
    viento(sys.argv[1] + "/viento.ogg")
