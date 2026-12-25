"""Dibuja el mapa de la retirada de 1815 y 1816 para la historia, sobre el mapa de la campaña.

python herramientas/dibujar_ruta.py imagenes
"""
import math, sys
from PIL import Image, ImageDraw, ImageFont

DIR = sys.argv[1]
OESTE, NORTE, PPG = -84.0, -9.0, 68  # los de dibujar_mapa.py
CAJA = (-69.6, -16.4, -61.4, -27.6)  # oeste, norte, este, sur
ANCHO = 900
merc = lambda lat: math.degrees(math.asinh(math.tan(math.radians(lat))))
px = lambda lon, lat: ((lon - OESTE) * PPG, (merc(NORTE) - merc(lat)) * PPG)

x0, y0 = px(CAJA[0], CAJA[1])
x1, y1 = px(CAJA[2], CAJA[3])
k = ANCHO / (x1 - x0)
im = Image.open(f"{DIR}/mapa.jpg").convert("RGB").crop(tuple(map(round, (x0, y0, x1, y1)))).resize((ANCHO, round((y1 - y0) * k)), Image.LANCZOS)
d = ImageDraw.Draw(im)
en = lambda lon, lat: ((px(lon, lat)[0] - x0) * k, (px(lon, lat)[1] - y0) * k)
letra = lambda n: ImageFont.truetype("fuentes/titulos.woff2", n)


def texto(p, t, n, color="#2a1d15", borde="#e9d9b4", ancla="lm"):
    d.text(p, t, font=letra(n), fill=color, anchor=ancla, stroke_width=5, stroke_fill=borde)


def linea(puntos, color, ancho, raya=0):
    pts = [en(*p) for p in puntos]
    fino = []
    for a, b in zip(pts, pts[1:]):
        n = max(1, int(math.dist(a, b)))
        fino += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    fino.append(pts[-1])
    for i in range(len(fino) - 1):
        if not raya or i // raya % 2 == 0:
            x, y = fino[i]
            d.ellipse((x - ancho / 2, y - ancho / 2, x + ancho / 2, y + ancho / 2), fill=color)
    (ax, ay), (bx, by) = fino[-22], fino[-1]
    a = math.atan2(by - ay, bx - ax)
    d.polygon([(bx + 20 * math.cos(a), by + 20 * math.sin(a))] + [(bx + 17 * math.cos(a + s), by + 17 * math.sin(a + s)) for s in (2.1, -2.1)], fill=color)


SIPE, POTOSI, TUPIZA = (-66.36, -17.45), (-65.75, -19.58), (-65.72, -21.44)
HUMAHUACA, JUJUY, SALTA, TUCUMAN = (-65.35, -23.21), (-65.30, -24.19), (-65.41, -24.79), (-65.21, -26.82)
linea([SIPE, (-66.3, -18.4), POTOSI, (-65.6, -20.5), TUPIZA, (-65.6, -22.3), HUMAHUACA, (-65.45, -23.8), JUJUY, SALTA, (-65.0, -25.5), (-65.14, -26.5)], "#1f5f94", 8)
linea([(-66.75, -18.3), (-66.25, -19.7), (-66.15, -21.4), (-66.0, -22.4), (-65.72, -23.3), (-65.62, -23.8)], "#a3231b", 7, 13)

for p, t in [(POTOSI, "Potosí"), (TUPIZA, "Tupiza"), (HUMAHUACA, "Humahuaca"), (SALTA, "Salta"), (TUCUMAN, "Tucumán")]:
    x, y = en(*p)
    d.ellipse((x - 9, y - 9, x + 9, y + 9), fill="#e9d9b4", outline="#2a1d15", width=4)
    texto((x + 20, y + (16 if t == "Salta" else 0)), t, 56)
for p, t, s in [(SIPE, "Sipe-Sipe", "Noviembre de 1815"), (JUJUY, "El valle", "Enero de 1816")]:
    x, y = en(*p)
    for s1 in (1, -1):
        d.line((x - 17, y - 17 * s1, x + 17, y + 17 * s1), fill="#e9d9b4", width=15)
    for s1 in (1, -1):
        d.line((x - 15, y - 15 * s1, x + 15, y + 15 * s1), fill="#a3231b", width=8)
    texto((x + 28, y - 18), t, 66, "#a3231b")
    texto((x + 28, y + 34), s, 44)
texto(en(-67.0, -20.6), "Olañeta", 56, "#a3231b", ancla="rm")
texto(en(-64.9, -20.35), "Ejército", 56, "#1f5f94")
texto(en(-64.9, -20.8), "del Norte", 56, "#1f5f94")
im.save(f"{DIR}/historia/retirada.webp", quality=88)
print(im.size)
