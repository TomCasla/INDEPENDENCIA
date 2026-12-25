"""Dibuja el mapa de cada capítulo (imagenes/capitulos/), sobre el mapa de la campaña.

python herramientas/dibujar_capitulos.py imagenes
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFont

DIR = sys.argv[1]
OESTE, NORTE, PPG = -84.0, -9.0, 68  # los de dibujar_mapa.py
ANCHO, ALTO = 820, 1210
AZUL, ROJO, TINTA, PAPEL = "#1f5f94", "#a3231b", "#2a1d15", "#e9d9b4"
merc = lambda lat: math.degrees(math.asinh(math.tan(math.radians(lat))))
px = lambda lon, lat: ((lon - OESTE) * PPG, (merc(NORTE) - merc(lat)) * PPG)

## medio (longitud), norte y sur del recorte; rutas; objetivos y otros lugares con el lado del nombre; textos sueltos.
CAPITULOS = {
    1: dict(medio=-65.0, norte=-18.6, sur=-27.7,
            rutas=[[(-65.21, -26.82), (-64.97, -25.5), (-65.41, -24.79), (-65.30, -24.19), (-65.39, -23.58), (-65.35, -23.21), (-65.6, -22.05), (-65.72, -21.44), (-65.62, -20.45), (-65.74, -19.8)]],
            objetivos=[("Potosí", -65.75, -19.58, 1), ("Tupiza", -65.72, -21.44, 1)],
            lugares=[("Humahuaca", -65.35, -23.21, 1), ("Jujuy", -65.30, -24.19, 1), ("Salta", -65.41, -24.79, 1), ("Tucumán", -65.21, -26.82, 1)],
            textos=[("Alto Perú", -67.2, -20.5, 62, ROJO)]),
    2: dict(medio=-70.2, norte=-30.3, sur=-35.6,
            rutas=[[(-68.84, -32.89), (-69.35, -32.59), (-70.05, -32.82), (-70.6, -32.83), (-70.68, -33.3)], [(-68.84, -32.89), (-68.95, -32.2), (-69.6, -31.75), (-70.3, -32.1), (-70.66, -32.7)]],
            objetivos=[("Santiago", -70.65, -33.45, 1), ("Valparaíso", -71.62, -33.05, 0)],
            lugares=[("Mendoza", -68.84, -32.89, 2), ("San Juan", -68.54, -31.54, -1)],
            textos=[("Chile", -71.15, -34.6, 62, ROJO), ("Cuyo", -68.75, -34.2, 62, AZUL)]),
    3: dict(medio=-72.6, norte=-9.6, sur=-34.6,
            rutas=[[(-71.62, -33.05), (-73.6, -30.5), (-74.6, -25.0), (-76.9, -18.5), (-77.0, -14.9), (-76.35, -13.8)], [(-76.2, -13.7), (-76.4, -13.1), (-76.95, -12.3)]],
            objetivos=[("Lima", -77.04, -12.05, 1)],
            lugares=[("Pisco", -76.2, -13.71, 1), ("Cuzco", -71.97, -13.52, 1), ("Valparaíso", -71.62, -33.05, 1)],
            textos=[("Perú", -72.6, -10.9, 66, ROJO), ("La escuadra", -78.0, -24.5, 50, PAPEL)]),
}


def capitulo(n, c):
    y0, y1 = px(0, c["norte"])[1], px(0, c["sur"])[1]
    k = ALTO / (y1 - y0)
    x0 = px(c["medio"], 0)[0] - ANCHO / k / 2
    im = Image.open(f"{DIR}/mapa.jpg").convert("RGB")
    im = im.transform((ANCHO, ALTO), Image.AFFINE, (1 / k, 0, x0, 0, 1 / k, y0), Image.BICUBIC)
    im = ImageEnhance.Brightness(im).enhance(1.12)
    d = ImageDraw.Draw(im)
    en = lambda lon, lat: ((px(lon, lat)[0] - x0) * k, (px(lon, lat)[1] - y0) * k)

    def texto(p, t, tam, color=TINTA, ancla="lm"):
        d.text(p, t, font=ImageFont.truetype("fuentes/titulos.woff2", tam), fill=color, anchor=ancla, stroke_width=5, stroke_fill=TINTA if color == PAPEL else PAPEL)

    def ruta(puntos):
        p = [en(*x) for x in puntos]
        fino = []
        for i in range(len(p) - 1):  # curva suave por todos los puntos
            a, b, e, f = p[max(0, i - 1)], p[i], p[i + 1], p[min(len(p) - 1, i + 2)]
            m = max(2, int(math.dist(b, e)))
            for j in range(m):
                t = j / m
                fino.append(tuple(.5 * (2 * b[q] + (e[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * e[q] - f[q]) * t * t + (3 * b[q] - a[q] - 3 * e[q] + f[q]) * t ** 3) for q in (0, 1)))
        for r, color in [(7, PAPEL), (4.5, AZUL)]:
            for x, y in fino:
                d.ellipse((x - r, y - r, x + r, y + r), fill=color)
        (ax, ay), (bx, by) = fino[-20], fino[-1]
        g = math.atan2(by - ay, bx - ax)
        d.polygon([(bx + 20 * math.cos(g + s), by + 20 * math.sin(g + s)) for s in (0, 2.2, -2.2)], fill=AZUL, outline=PAPEL)

    for r in c["rutas"]:
        ruta(r)
    for t, lon, lat, lado in c["lugares"] + c["objetivos"]:
        x, y = en(lon, lat)
        meta = (t, lon, lat, lado) in c["objetivos"]
        r = 17 if meta else 10
        d.ellipse((x - r, y - r, x + r, y + r), fill=ROJO if meta else PAPEL, outline=PAPEL if meta else TINTA, width=4)
        donde = {1: ((x + r + 12, y), "lm"), -1: ((x - r - 12, y), "rm"), 0: ((x, y - r - 8), "mb"), 2: ((x, y + r + 8), "mt")}[lado]
        texto(donde[0], t, 58 if meta else 46, ROJO if meta else TINTA, donde[1])
    for t, lon, lat, tam, color in c["textos"]:
        texto(en(lon, lat), t, tam, color, "mm")
    os.makedirs(f"{DIR}/capitulos", exist_ok=True)
    im.save(f"{DIR}/capitulos/{n}.webp", quality=88)
    return im


if __name__ == "__main__":
    hojas = [capitulo(n, c) for n, c in CAPITULOS.items()]
    if len(sys.argv) > 2:  # una hoja con los tres, para mirarlos
        h = Image.new("RGB", (ANCHO * 3, ALTO))
        for i, x in enumerate(hojas):
            h.paste(x, (i * ANCHO, 0))
        h.save(sys.argv[2])
