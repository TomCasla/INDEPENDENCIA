"""Prepara lo que usa la estética realista (scripts/paisaje_rico.gd): python herramientas/armar_realista.py <carpeta> imagenes/terreno

- cerros-*.png: cerros de verdad, para el fondo. Alturas de Terrain Tiles (Mapzen; SRTM, dominio público), bajadas de
  s3.amazonaws.com/elevation-tiles-prod. R y G son la altura en 16 bits. cerros-*-relieve.png: hacia dónde mira cada
  ladera (R, G) y cuánto cielo ve (B), para que las quebradas queden en sombra.
- ramas.png, pasto-seco.png: ramas y pastos armados con hojas de Poly Haven (CC0): island_tree_02, searsia_lucida, grass_medium_02.
- lana.webp y lona.webp: relieve de caban y hessian_230 (Poly Haven, CC0).
- cielo-*.webp: table_mountain_1_puresky y kloppenheim_06_puresky (Poly Haven, CC0).
En <carpeta> van las originales en 1k: arb/*.png, mod/grass_medium_02/textures/*, tex/*.jpg.
"""
import io, math, random, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image, ImageFilter

DE, A = sys.argv[1], sys.argv[2]
LADO = 640  # puntos por lado; cada punto son unos 70 m


def loseta(a):
    z, x, y = a
    d = urllib.request.urlopen(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png", timeout=60).read()
    i = np.asarray(Image.open(io.BytesIO(d)).convert("RGB"), float)
    return i[..., 0] * 256 + i[..., 1] + i[..., 2] / 256 - 32768


def cerros(nombre, lat, lon, z=11, n=6):
    s = 2 ** z
    r = math.radians(lat)
    fx, fy = (lon + 180) / 360 * s, (1 - math.asinh(math.tan(r)) / math.pi) / 2 * s
    x0, y0 = int(fx - n / 2 + .5), int(fy - n / 2 + .5)
    with ThreadPoolExecutor(8) as e:
        t = list(e.map(loseta, [(z, x0 + i, y0 + j) for j in range(n) for i in range(n)]))
    h = np.block([[t[j * n + i] for i in range(n)] for j in range(n)])
    cx, cy = int((fx - x0) * 256), int((fy - y0) * 256)
    m = LADO // 2
    h = h[cy - m:cy + m, cx - m:cx + m]
    paso = 156543 * math.cos(r) / s
    base = np.median(h[m - 8:m + 8, m - 8:m + 8])
    print(nombre, h.shape, "piso", base, "de", h.min() - base, "a", h.max() - base, "paso", paso)
    # Lo que cae más abajo que el piso del valle se aplana
    q = h - base
    q = np.where(q < 0, q * .15, q)
    u = np.clip((q + 500) * 8, 0, 65535).astype(np.uint16)
    Image.fromarray(np.dstack([u >> 8, u & 255, u * 0]).astype("uint8")).save(f"{A}/cerros-{nombre}.png")
    gy, gx = np.gradient(q, paso)
    gx, gy = gx * 1.7, gy * 1.7
    largo = np.sqrt(gx ** 2 + gy ** 2 + 1)
    # Cuánto cielo se ve: la altura contra el promedio de alrededor, en tres tamaños
    cielo = np.zeros_like(q)
    for radio, peso in ((2, 60.0), (6, 170.0), (16, 420.0)):
        suave = borra(q, radio)
        cielo += (q - suave) / peso
    cielo = .5 + .5 * np.tanh(cielo * .8)
    Image.fromarray((np.dstack([-gx / largo * .5 + .5, -gy / largo * .5 + .5, cielo]) * 255).astype("uint8")).save(f"{A}/cerros-{nombre}-relieve.png")


def borra(q, radio):
    k = np.exp(-.5 * (np.arange(-3 * radio, 3 * radio + 1) / radio) ** 2)
    k /= k.sum()
    for eje in (0, 1):
        p = np.pad(q, [(3 * radio,) * 2 if e == eje else (0, 0) for e in (0, 1)], mode="edge")
        q = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), eje, p)
    return q


def recortes(diff, alfa, minimo):
    """Cada hoja suelta de la lámina, parada con el cabo abajo."""
    from collections import deque
    d = Image.open(diff).convert("RGB")
    a = Image.open(alfa).convert("L") if alfa else d.convert("L").point(lambda v: 255 if v > 22 else 0)
    a = a.resize(d.size)
    chica = np.asarray(a.resize((256, 256))) > 128
    visto = np.zeros_like(chica)
    r = []
    for y, x in zip(*np.nonzero(chica)):
        if visto[y, x]:
            continue
        cola, pts = deque([(y, x)]), []
        visto[y, x] = True
        while cola:
            q = cola.popleft()
            pts.append(q)
            for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                w = (q[0] + dy, q[1] + dx)
                if 0 <= w[0] < 256 and 0 <= w[1] < 256 and chica[w] and not visto[w]:
                    visto[w] = True
                    cola.append(w)
        if len(pts) < minimo:
            continue
        p = np.array(pts)
        e = d.size[0] / 256
        caja = [int(v * e) for v in (p[:, 1].min() - 1, p[:, 0].min() - 1, p[:, 1].max() + 2, p[:, 0].max() + 2)]
        im = d.crop(caja).convert("RGBA")
        c = np.asarray(im).copy()
        c[..., 3] = np.where(c[..., :3].min(2) > 150, 0, np.asarray(a.crop(caja)))  # sin los cartelitos blancos de la lámina
        im = Image.fromarray(c)
        r.append(im)
    return r


def poner(L, im, base, largo, giro, luz):
    """Pega im con el pie en base, de ese largo, inclinada giro grados."""
    e = largo / im.height
    im = im.resize((max(2, int(im.width * e)), max(2, int(largo))), Image.LANCZOS)
    c = np.asarray(im, float).copy()
    c[..., :3] = np.clip(c[..., :3] * luz, 0, 255)
    im = Image.fromarray(c.astype("uint8"))
    m = Image.new("RGBA", (2 * im.height + im.width,) * 2)
    o = m.width // 2
    m.paste(im, (o - im.width // 2, o - im.height))
    m = m.rotate(giro, Image.BICUBIC)
    pegar(L, m, int(base[0] - o), int(base[1] - o))


def pegar(L, m, x, y):
    a, b = max(0, -x), max(0, -y)
    c, d = min(m.width, L.width - x), min(m.height, L.height - y)
    if c > a and d > b:
        L.alpha_composite(m.crop((a, b, c, d)), (x + a, y + b))


def guardar(L, sal, tam):
    """El color sigue por debajo de lo transparente, para que no quede un borde oscuro."""
    L = L.resize(tam, Image.LANCZOS)
    c = np.asarray(L, float)
    al = c[..., 3:] / 255
    s, w = c[..., :3] * al, al
    for r in (2, 6, 20):
        gs = np.asarray(Image.fromarray(np.clip(s, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r)), float)
        gw = np.asarray(Image.fromarray((w[..., 0] * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r)), float)[..., None] / 255
        lleno = np.where(gw > .02, gs / np.maximum(gw, .02), 0)
        s, w = np.where(w > .5, s, lleno), np.where(w > .5, w, np.where(gw > .02, 1, w))
    media = (c[..., :3] * al).sum((0, 1)) / al.sum()
    fondo = np.where(w > .5, s, media)
    Image.fromarray(np.dstack([np.clip(np.where(al > .9, c[..., :3], fondo), 0, 255), c[..., 3]]).astype("uint8")).save(sal)


def ramas():
    hojas = [h for h in recortes(f"{DE}/arb/island_tree_02_leaves_diff.png", f"{DE}/arb/island_tree_02_leaves_alpha.png", 300)]
    print("hojas", len(hojas))
    r = random.Random(5)
    T = 1024
    L = Image.new("RGBA", (T * 2, T * 2))
    from PIL import ImageDraw
    for k in range(4):
        C = Image.new("RGBA", (T, T))
        d = ImageDraw.Draw(C)
        tallos = []
        for i in range(11):  # tallos que salen del pie y se abren
            g = math.radians(-90 + (i - 5) * 17 + r.uniform(-9, 9))
            p = [T * .5, T * .93]
            largo = T * r.uniform(.62, .84) * (1 - .045 * abs(i - 5))
            pts = [tuple(p)]
            for s in range(12):
                g += r.uniform(-.13, .13)
                p = [p[0] + math.cos(g) * largo / 12, p[1] + math.sin(g) * largo / 12]
                pts.append(tuple(p))
                tallos.append((tuple(p), g, s / 12))
            d.line(pts, fill=(74, 60, 44, 255), width=7)
        r.shuffle(tallos)
        for vuelta in range(3):
            for p, g, s in tallos:
                if s < .16:
                    continue
                for lado in (-1, 1):
                    if r.random() < .22:
                        continue
                    h = r.choice(hojas)
                    a = -math.degrees(g) - 90 + lado * r.uniform(18, 80)
                    luz = (.62 + .24 * vuelta) * r.uniform(.8, 1.15)
                    tono = np.array([r.uniform(.72, 1.0), r.uniform(.9, 1.0), r.uniform(.8, 1.1)])
                    poner(C, h, (p[0] + r.uniform(-14, 14), p[1] + r.uniform(-14, 14)), r.uniform(62, 104), a, luz * tono)
        L.paste(C, (k % 2 * T, k // 2 * T))
    guardar(L, f"{A}/ramas.png", (1024, 1024))


def pastos():
    """Ocho mechones de pasto fino y seco, en fila de a cuatro."""
    r = random.Random(8)
    W, H = 768, 768
    L = Image.new("RGBA", (W * 4, H * 2))
    from PIL import ImageDraw
    for k in range(8):
        C = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(C)
        verde = [.05, .35, .1, .6, .0, .25, .5, .1][k]
        alto = [.95, .8, .62, .75, .9, .5, .6, .85][k]
        cuantas = [80, 90, 110, 95, 60, 120, 110, 85][k]
        for i in range(cuantas):
            f = i / cuantas
            x = W * (.5 + r.gauss(0, .11))
            g = (x / W - .5) * 1.5 + r.gauss(0, .24)
            largo = H * alto * r.uniform(.45, 1.0) * (1 - .3 * abs(g))
            cae = r.uniform(.1, .9) * (1 if g > 0 else -1)
            ancho = r.uniform(3.2, 6.5)
            seco = r.random() > verde
            c = np.array([158, 140, 98]) if seco else np.array([112, 116, 70])
            c = c * r.uniform(.72, 1.18) + np.array([r.uniform(-8, 12), 0, -r.uniform(0, 12)])
            p = [x, H - 2.0]
            izq, der = [], []
            n = 12
            for s in range(n + 1):
                t = s / n
                a = g + cae * t * t
                w = ancho * (1 - t) ** .7 * .5
                izq.append((p[0] - w * math.cos(a), p[1] + w * math.sin(a)))
                der.append((p[0] + w * math.cos(a), p[1] - w * math.sin(a)))
                p = [p[0] + math.sin(a) * largo / n, p[1] - math.cos(a) * largo / n]
            for s in range(n):
                t = s / n
                luz = (.62 + .42 * t) * (.8 + .3 * f)
                q = tuple(int(max(0, min(255, v * luz))) for v in c) + (255,)
                d.polygon([izq[s], der[s], der[s + 1], izq[s + 1]], fill=q)
            if seco and alto > .7 and r.random() < .16:  # una espiga
                for s in range(9):
                    e = (izq[-1][0] + r.uniform(-7, 7), izq[-1][1] + s * 7)
                    d.ellipse([e[0] - 3, e[1] - 7, e[0] + 3, e[1] + 7], fill=(168, 140, 92, 255))
        L.paste(C, (k % 4 * W, k // 4 * H))
    guardar(L, f"{A}/pasto-seco.png", (1536, 768))


def telas():
    for sal, o in (("lana", "caban"), ("lona", "hessian_230")):
        Image.open(f"{DE}/tex/{o}_nor_gl.jpg").convert("RGB").resize((512, 512), Image.LANCZOS).save(f"{A}/{sal}.webp", quality=90)


def cielos():
    """La mitad de arriba de dos cielos fotografiados (HDRI de Poly Haven, CC0), revelada a 8 bits."""
    import cv2
    for sal, o in (("cielo-dia", "table_mountain_1_puresky"), ("cielo-tarde", "kloppenheim_06_puresky")):
        d = urllib.request.urlopen(urllib.request.Request(f"https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/4k/{o}_4k.hdr", headers={"User-Agent": "curl/8"}), timeout=200).read()
        im = cv2.imdecode(np.frombuffer(d, np.uint8), cv2.IMREAD_UNCHANGED)[:1024, :, ::-1]
        im = im * .32 / np.median(im)
        im = im / (1 + im * .62)
        Image.fromarray((np.clip(im, 0, 1) ** (1 / 2.2) * 255).astype("uint8")).save(f"{A}/{sal}.webp", quality=98)


# El valle de Lerma (Salta) para los valles y las lomas, y la Quebrada de Humahuaca
cerros("valle", -24.806, -65.4906)
cerros("quebrada", -23.40, -65.36)
ramas()
pastos()
telas()
cielos()
