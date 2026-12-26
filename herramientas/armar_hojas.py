"""Ramo de hojas sueltas, en gris (el color lo pone cada árbol): imagenes/terreno/copa-rica.png"""
import math, random
from PIL import Image, ImageDraw, ImageFilter

L = 512
random.seed(4)
img = Image.new("LA", (L, L), (105, 0))
d = ImageDraw.Draw(img)
# ramitas
for i in range(9):
    g = i * 2.4
    fin = (L / 2 + math.cos(g) * L * .34, L / 2 + math.sin(g) * L * .34)
    d.line([(L / 2, L / 2), fin], fill=(55, 255), width=4)
for i in range(520):
    r = math.sqrt(random.random()) * L * .44
    g = random.random() * math.tau
    x, y = L / 2 + r * math.cos(g), L / 2 + r * math.sin(g)
    a = g + random.uniform(-1.3, 1.3)
    largo, ancho = random.uniform(22, 40), random.uniform(8, 13)
    e = (math.cos(a), math.sin(a)); n = (-e[1], e[0])
    base = 62 + 80 * (i / 520) + random.uniform(-18, 26)
    pts = [(x + e[0] * largo * t + n[0] * ancho * s * math.sin(math.pi * t) ** .8, y + e[1] * largo * t + n[1] * ancho * s * math.sin(math.pi * t) ** .8)
           for s, ts in ((1, range(0, 9)), (-1, range(8, -1, -1))) for t in (k / 8 for k in ts)]
    d.polygon(pts, fill=(int(base), 255))
    # la mitad que agarra la luz y el nervio
    d.polygon(pts[:9], fill=(int(min(255, base * 1.22)), 255))
    d.line([(x, y), (x + e[0] * largo * .9, y + e[1] * largo * .9)], fill=(int(base * .75), 255), width=2)
img.convert("RGBA").resize((384, 384), Image.LANCZOS).save("imagenes/terreno/copa-rica.png")
