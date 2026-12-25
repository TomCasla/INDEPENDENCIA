"""Prepara las texturas del campo de batalla: python herramientas/armar_texturas.py <carpeta con las originales> imagenes/terreno

Las originales son de Poly Haven (CC0), en 1k: <nombre>_diff_1k.jpg y <nombre>_nor_gl_1k.jpg. Se guardan con el brillo medio en gris,
porque el color de cada terreno lo pone scripts/escenario.gd (PAISAJES). Las hojas y el humo se dibujan acá.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DE, A = sys.argv[1], sys.argv[2]
# nombre en el juego: (original, cuánto color propio conserva)
SUELOS = {"pasto": ("forrest_ground_01", .55), "tierra": ("dry_ground_rocks", .35), "roca": ("rock_face_03", .5), "corteza": ("bark_brown_02", .3), "revoque": ("clay_plaster", .3)}


def suelos():
    for n, (o, color) in SUELOS.items():
        d = np.asarray(Image.open(f"{DE}/{o}_diff_1k.jpg").convert("RGB"), float) / 255
        # Saca las manchas grandes, que se notan al repetir la textura
        chica = Image.fromarray((np.tile(d, (3, 3, 1)) * 255).astype("uint8")).resize((768, 768)).filter(ImageFilter.GaussianBlur(26))
        manchas = np.asarray(chica.resize((3072, 3072)), float)[1024:2048, 1024:2048] / 255
        d = d / np.maximum(manchas, .03) * .5
        gris = d.mean(2, keepdims=True)
        d = gris + (d - gris) * color
        lado = 1024 if n in ("pasto", "tierra", "roca") else 512
        Image.fromarray((np.clip(d, 0, 1) * 255).astype("uint8")).resize((lado, lado), Image.LANCZOS).save(f"{A}/{n}.webp", quality=86)
        if n in ("pasto", "tierra", "roca"):
            Image.open(f"{DE}/{o}_nor_gl_1k.jpg").convert("RGB").resize((lado, lado)).save(f"{A}/{n}-relieve.webp", quality=88)


def hojas(clase, semilla):
    """Un ramo de hojas visto de frente, en gris: el color lo pone el juego."""
    r = random.Random(semilla)
    L = 1024
    im = Image.new("RGBA", (L, L), (110, 110, 110, 0))
    dib = ImageDraw.Draw(im)
    cuantas = {"copa": 2600, "mata": 420}[clase]
    for i in range(cuantas):
        f = i / cuantas  # las de atrás, más oscuras
        a = r.random() * math.tau
        rad = (r.random() ** .55) * L * (.46 if clase == "copa" else .4)
        rad *= .8 + .2 * math.sin(a * 5 + 1) * math.sin(a * 3)
        x, y = L / 2 + math.cos(a) * rad, L / 2 + math.sin(a) * rad * .9
        largo = r.uniform(26, 50) if clase == "copa" else r.uniform(60, 120)
        ancho = largo * (r.uniform(.3, .42) if clase == "copa" else .13)
        g = a + r.uniform(-.9, .9)
        luz = 80 + 110 * f + r.uniform(-22, 22) - 30 * (y / L - .5)
        ej, n = (math.cos(g), math.sin(g)), (-math.sin(g), math.cos(g))
        borde = []
        for k in range(9):
            t = k / 8
            borde.append((x + ej[0] * largo * (t - .5) + n[0] * ancho * math.sin(t * math.pi), y + ej[1] * largo * (t - .5) + n[1] * ancho * math.sin(t * math.pi)))
        otra = [(x + ej[0] * largo * (k / 8 - .5) - n[0] * ancho * math.sin(k / 8 * math.pi), y + ej[1] * largo * (k / 8 - .5) - n[1] * ancho * math.sin(k / 8 * math.pi)) for k in range(8, -1, -1)]
        c = lambda v: tuple(int(max(0, min(255, v * m))) for m in (1.0, 1.0, .92)) + (255,)
        dib.polygon(borde + otra, fill=c(luz))
        dib.polygon(borde + [borde[0]], fill=c(luz * 1.13))
    im = im.resize((512, 512), Image.LANCZOS)
    # El color sigue por debajo de lo transparente, para que no quede un borde gris
    a = np.asarray(im).copy()
    a[a[..., 3] < 8, :3] = 120
    return Image.fromarray(a)


def humo(semilla):
    """Cuatro nubes de humo distintas en una hoja de 2 x 2."""
    rng = np.random.default_rng(semilla)
    L = 256
    hoja = np.zeros((L * 2, L * 2, 4))
    y, x = np.mgrid[0:L, 0:L] / L - .5
    for q in range(4):
        n = np.zeros((L, L))
        for o, peso in ((4, .5), (8, .28), (16, .15), (32, .07)):
            c = Image.fromarray((rng.random((o + 2, o + 2)) * 255).astype("uint8")).resize((L, L), Image.BICUBIC)
            n += np.asarray(c, float) / 255 * peso
        n = (n - n.min()) / np.ptp(n)
        r = np.hypot(x, y) * 2
        alfa = np.clip((1 - r) * 1.7 - (1 - n) * .95, 0, 1) ** .8
        luz = np.clip(.8 + .3 * (n - .5) - .22 * y, 0, 1)
        f, c = divmod(q, 2)
        hoja[f * L:(f + 1) * L, c * L:(c + 1) * L] = np.dstack([luz, luz, luz, alfa])
    return Image.fromarray((hoja * 255).astype("uint8"))


suelos()
hojas("copa", 3).save(f"{A}/copa.webp", lossless=True)
hojas("mata", 5).save(f"{A}/mata.webp", lossless=True)
humo(8).save(f"{A}/humo.webp", quality=90)
