"""Dibuja el suelo del mapa de la campaña y saca sus alturas reales.

python herramientas/dibujar_mapa.py <datos> imagenes

<datos> lleva los .geojson de Natural Earth (ne_10m_admin_0_countries, ne_10m_admin_1_states_provinces,
ne_10m_rivers_lake_centerlines, ne_10m_lakes) y dem/, con los cuadros de altura "terrarium" z_x_y.png de
https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png : zoom 7 para todo y zoom 9 para el norte.
Los límites (maqueta.gd usa los mismos números): MAPA y NORTE, en grados.

Salen mapa.jpg y mapa-norte.webp (los colores), regiones.png, y alturas.png y alturas-norte.png: en rojo y verde,
la altura en metros más 1000 (rojo * 256 + verde), y en azul cuánto monte hay. Un punto cada PASO píxeles del mapa.
Los ríos del norte van aparte, a rios.json, porque el agua se mueve.
"""
import json, math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DATOS, SALIDA = sys.argv[1], sys.argv[2]
MAPA = (-84.0, -9.0, -54.0, -39.0)      # oeste, norte, este, sur
NORTE = (-69.5, -18.4, -61.0, -28.6)
PPG, PPG_NORTE = 68, 260                # píxeles por grado de longitud
PASO, PASO_NORTE = 8, 2                 # cada cuántos píxeles de mapa.jpg hay una altura

merc = lambda lat: math.degrees(math.asinh(math.tan(math.radians(lat))))


def altura(caja, ppg, z):
    o, n, e, s = caja
    N = 2 ** z * 256 / 360
    x0, x1 = (o + 180) * N, (e + 180) * N
    y0, y1 = (180 - merc(n)) * N, (180 - merc(s)) * N
    tx0, ty0 = int(x0 // 256), int(y0 // 256)
    tx1, ty1 = int(x1 // 256), int(y1 // 256)
    a = np.zeros(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.float32)
    for tx in range(tx0, tx1 + 1):
        for ty in range(ty0, ty1 + 1):
            p = np.asarray(Image.open(f"{DATOS}/dem/{z}_{tx}_{ty}.png").convert("RGB"), np.float32)
            a[(ty - ty0) * 256:(ty - ty0 + 1) * 256, (tx - tx0) * 256:(tx - tx0 + 1) * 256] = p[..., 0] * 256 + p[..., 1] + p[..., 2] / 256 - 32768
    w, h = round((e - o) * ppg), round((merc(n) - merc(s)) * ppg)
    im = Image.fromarray(a).resize((w, h), Image.BICUBIC, box=(x0 - tx0 * 256, y0 - ty0 * 256, x1 - tx0 * 256, y1 - ty0 * 256))
    return np.asarray(im)


def anillos(g):
    ps = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    return [r for p in ps for r in p]


def cargar(n):
    return json.load(open(f"{DATOS}/ne_10m_{n}.geojson"))["features"]


PAISES, PROV = cargar("admin_0_countries"), cargar("admin_1_states_provinces")
RIOS, LAGOS = cargar("rivers_lake_centerlines"), cargar("lakes")


def region(p):
    """0 nada, 1 norte, 2 Alto Perú, 3 Perú, 4 Chile, 5 Cuyo, 6 La Rioja y Catamarca,
    7 el sur del Alto Perú, que se juega. Aproximada a 1816."""
    pais, n = p["adm0_a3"], p["name"] or ""
    if pais == "ARG":
        return {"Jujuy": 1, "Salta": 1, "Tucumán": 1, "Mendoza": 5, "San Juan": 5, "San Luis": 5, "La Rioja": 6, "Catamarca": 6}.get(n, 0)
    if pais == "BOL":
        return 7 if n in ("Potosí", "Tarija", "Chuquisaca") else 2
    if pais == "PER":
        return 3
    if pais == "CHL":
        return 2 if "Antofagasta" in n else 3 if ("Arica" in n or "Tarapac" in n) else 4
    return 0


def suave(a, r):
    # PIL desenfoca en 8 bits; así alcanza para máscaras de 0 a 1
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im, np.float32) / 255


def rampa(v, xs, cs):
    cs = np.array(cs, np.float32)
    return np.stack([np.interp(v, xs, cs[:, i]) for i in range(3)], -1)


def ruido(h, w, celda, rng):
    a = rng.random((int(h / celda) + 3, int(w / celda) + 3)).astype(np.float32)
    return np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC))


def dibujar(caja, ppg, z, con_rios=True):
    o, n, e, s = caja
    alt = altura(caja, ppg, z)
    h, w = alt.shape
    k = ppg / 68
    pt = lambda c: ((c[0] - o) * ppg, (merc(n) - merc(max(-85, min(85, c[1])))) * ppg)

    def mascara(rs, poner=1, modo="L"):
        im = Image.new(modo, (w * 2, h * 2), 0)
        d = ImageDraw.Draw(im)
        for r, v in rs:
            d.polygon([(x * 2, y * 2) for x, y in map(pt, r)], fill=v)
        return im
    tierra = np.asarray(mascara([(r, 255) for f in PAISES for r in anillos(f["geometry"])[:]]).resize((w, h), Image.LANCZOS), np.float32) / 255
    lag = np.asarray(mascara([(r, 255) for f in LAGOS for r in anillos(f["geometry"])[:1]]).resize((w, h), Image.LANCZOS), np.float32) / 255
    reg_im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(reg_im)
    for f in PROV:
        v = region(f["properties"])
        if v:
            for r in anillos(f["geometry"]):
                d.polygon(list(map(pt, r)), fill=v)
    reg = np.asarray(reg_im)

    lon = np.linspace(o, e, w)[None, :].repeat(h, 0)
    my = np.linspace(merc(n), merc(s), h)[:, None].repeat(w, 1)
    lat = np.degrees(np.arctan(np.sinh(np.radians(my))))
    # Humedad a ojo: costa seca, yungas y selva verdes, Cuyo árido, Chile central y la pampa verdes
    cordon = np.interp(lat, [-39, -33, -28, -24, -20, -17, -13, -9], [-71, -69.8, -66.4, -65.6, -65.2, -66, -71.5, -76])
    este = np.clip((lon - cordon) / 1.2, 0, 1)
    hum = este * np.interp(lat, [-39, -34, -31, -28, -25, -18, -9], [.35, .45, .45, .62, .8, .9, 1])
    hum *= 1 - .75 * np.exp(-((lon + 67.5) / 1.9) ** 2 - ((lat + 32) / 4.2) ** 2)
    hum = np.maximum(hum, (1 - este) * np.interp(lat, [-39, -36, -33, -31, -29], [1, .85, .5, .2, 0]))
    hum *= np.interp(alt, [0, 2200, 3300], [1, 1, .15])
    rng = np.random.default_rng(1816)
    hum = np.clip(hum + (ruido(h, w, 14 * k, rng) - .5) * .22 + (ruido(h, w, 4 * k, rng) - .5) * .14, 0, 1)[..., None]
    seco = rampa(alt, [0, 600, 1800, 3000, 4000, 4900, 5700], [(214, 189, 136), (205, 172, 116), (186, 141, 92), (169, 121, 82), (190, 153, 112), (176, 150, 122), (240, 236, 226)])
    verde = rampa(alt, [0, 400, 1200, 2400, 3600, 5700], [(150, 148, 92), (133, 138, 80), (98, 114, 62), (120, 116, 66), (170, 130, 88), (240, 236, 226)])
    col = seco * (1 - hum) + verde * hum

    # Luz del suroeste, la misma que el sol de maqueta.gd, a dos escalas para que se lean los cordones
    metros = 111320 / ppg
    luz = 0
    for r, peso, exa in ((0, .6, 3.2 * (68 / ppg) ** .35), (3 * k, .4, 6.5)):
        a = alt
        if r:
            c = max(1, int(r))
            a = np.asarray(Image.fromarray(alt).resize((w // c, h // c), Image.BOX).resize((w, h), Image.BICUBIC))
        gy, gx = np.gradient(a / metros * exa)
        nz = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1)
        luz = luz + peso * (gx * .6 - gy * .37 + .707) * nz
    luz = np.clip(luz / .707, .3, 1.5)[..., None]
    col = col * (.62 + .38 * luz)  # suave: el resto de la sombra la da el relieve en 3D

    # Mar con líneas de costa
    cerca = suave(tierra, 9 * k)
    mar = np.array([92, 124, 134], np.float32) * (1 - .25 * np.clip(1 - cerca * 2, 0, 1))[..., None]
    for c in (.38, .2, .08):
        mar += (np.exp(-((cerca - c) / .022) ** 2) * 26)[..., None]
    t = (tierra * (1 - lag))[..., None]
    col = col * t + mar * (1 - t)

    im = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8))
    # Ríos y costa, a doble tamaño para que salgan suaves
    capa = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(capa)
    for f in RIOS if con_rios else []:
        g = f["geometry"]
        if not g:
            continue
        ancho = max(1, round((1.1 + .28 * max(0, 7 - f["properties"]["scalerank"])) * 1.5 * k ** .6))
        for l in g["coordinates"] if g["type"] == "MultiLineString" else [g["coordinates"]]:
            d.line([(x * 2, y * 2) for x, y in map(pt, l)], fill=235, width=ancho, joint="curve")
    im.paste((74, 112, 130), mask=capa.resize((w, h), Image.LANCZOS))
    borde = Image.fromarray((np.clip(1 - np.abs(suave(tierra * (1 - lag), .9 * k) - .5) * 2.6, 0, 1) * 200).astype(np.uint8))
    im.paste((58, 40, 27), mask=borde)
    col = np.asarray(im, np.float32)

    # Lo que no se juega todavía queda apagado, como papel viejo; el norte, a todo color
    juega = suave(np.isin(reg, (1, 7)).astype(np.float32), 2.5 * k)[..., None]
    gris = col.mean(-1, keepdims=True)
    papel = (gris * .72 + 62) * np.array([1.0, .9, .74], np.float32)
    zona = suave(((reg > 1) & (reg < 7)).astype(np.float32), 1.5 * k)[..., None]
    apagado = col * .32 + papel * .68
    apagado = apagado * (1 - .2 * zona)
    yy, xx = np.mgrid[0:h, 0:w]
    raya = (np.sin((xx + yy) / (2.6 * k)) > .55)[..., None] * zona
    apagado = apagado * (1 - .09 * raya)
    apagado = apagado * t + (col * .85 + 8) * (1 - t)  # el mar sigue siendo mar
    col = apagado * (1 - juega) + col * juega

    # Límites de cada región
    lim = np.zeros((h, w), np.float32)
    lim[:, 1:] = np.maximum(lim[:, 1:], (reg[:, 1:] != reg[:, :-1]))
    lim[1:] = np.maximum(lim[1:], (reg[1:] != reg[:-1]))
    lim = np.clip(suave(lim, 1.0 * k) * 3.2, 0, 1) * tierra
    del_norte = suave(np.isin(reg, (1, 7)).astype(np.float32), 1.2 * k)
    del_norte = np.clip(del_norte * (1 - del_norte) * 4, 0, 1)
    col = col * (1 - .5 * lim[..., None]) + np.array([70, 44, 28], np.float32) * .5 * lim[..., None]
    halo = np.clip(suave(np.isin(reg, (1, 7)).astype(np.float32), 5 * k), 0, 1)
    halo = (halo * (1 - halo) * 4)[..., None]
    col = col + halo * np.array([46, 32, 6], np.float32) * .45
    col = col * (1 - .75 * del_norte[..., None]) + np.array([120, 34, 20], np.float32) * .75 * del_norte[..., None]
    col *= (1 + (ruido(h, w, 2, rng) - .5) * .06 + (ruido(h, w, 60 * k, rng) - .5) * .08)[..., None]
    return np.clip(col, 0, 255).astype(np.uint8), reg, hum[..., 0], tierra


def rios(caja):
    """Los ríos que pasan por la caja, cortados en tramos: [[ancho, [lon, lat], ...], ...]."""
    o, n, e, s = caja
    r = []
    for f in RIOS:
        g = f["geometry"]
        if not g:
            continue
        ancho = max(1, 8 - f["properties"]["scalerank"])
        for l in g["coordinates"] if g["type"] == "MultiLineString" else [g["coordinates"]]:
            tramo = []
            for x, y in [p[:2] for p in l] + [(999, 999)]:
                if o + .3 < x < e - .3 and s + .3 < y < n - .3:
                    if not tramo or math.dist(tramo[-1], (x, y)) > .02:
                        tramo.append([round(x, 4), round(y, 4)])
                else:
                    if len(tramo) > 3:
                        r.append([ancho] + tramo)
                    tramo = []
    return r


def alturas(caja, paso, z, hum, tierra, cauces=()):
    """Un punto cada paso píxeles de mapa.jpg, empezando justo en el borde."""
    o, n, e, s = caja
    fino = 4 if paso > 2 else 2
    a = altura(caja, PPG / paso * fino, z)
    w, h = round((e - o) * PPG / paso) + 1, round((merc(n) - merc(s)) * PPG / paso) + 1
    a = np.asarray(Image.fromarray(a).resize((w, h), Image.LANCZOS), np.float32).copy()
    achicar = lambda v: np.asarray(Image.fromarray(v.astype(np.float32)).resize((w, h), Image.BOX), np.float32)
    mar = achicar(tierra) < .5
    a[mar] = 0
    a = np.maximum(a, np.where(mar, 0, 15))
    # Los ríos dibujados no caen justo en su valle: se les abre un cauce
    if cauces:
        m = Image.new("L", (w * 4, h * 4), 0)
        d = ImageDraw.Draw(m)
        for c in cauces:
            d.line([((x - o) * PPG / paso * 4, (merc(n) - merc(y)) * PPG / paso * 4) for x, y in c[1:]], fill=255, width=9, joint="curve")
        m = np.asarray(m.resize((w, h), Image.BOX).filter(ImageFilter.GaussianBlur(1.3)), np.float32) / 255
        m = np.clip(m * 2.2, 0, 1)
        bajo = minimo(a, 3)
        a = a * (1 - m) + bajo * m
    v = np.round(np.clip(a + 1000, 0, 65535)).astype(np.uint16)
    return np.dstack([v >> 8, v & 255, np.round(achicar(hum) * 255 * ~mar).astype(np.uint16)]).astype(np.uint8)


def minimo(a, r):
    b = a.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r:
                b = np.minimum(b, np.roll(a, (dy, dx), (0, 1)))
    # y suavizado, para que el fondo no haga escalones
    for _ in range(4):
        b = (b + np.roll(b, 1, 0) + np.roll(b, -1, 0) + np.roll(b, 1, 1) + np.roll(b, -1, 1)) / 5
    return b


todo, reg, hum, tierra = dibujar(MAPA, PPG, 7)
Image.fromarray(todo).save(f"{SALIDA}/mapa.jpg", quality=90)
Image.fromarray(reg).resize((reg.shape[1] // 4, reg.shape[0] // 4), Image.NEAREST).save(f"{SALIDA}/regiones.png")
Image.fromarray(alturas(MAPA, PASO, 7, hum, tierra)).save(f"{SALIDA}/alturas.png")
norte, _, hum, tierra = dibujar(NORTE, PPG_NORTE, 9, False)
h, w = norte.shape[:2]
yy, xx = np.mgrid[0:h, 0:w]
b = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
a = (np.clip(b / 130, 0, 1) * 255).astype(np.uint8)
Image.fromarray(np.dstack([norte, a])).save(f"{SALIDA}/mapa-norte.webp", quality=90)
cauces = rios(NORTE)
json.dump(cauces, open(f"{SALIDA}/rios.json", "w"), separators=(",", ":"))
Image.fromarray(alturas(NORTE, PASO_NORTE, 9, hum, tierra, cauces)).save(f"{SALIDA}/alturas-norte.png")
print(todo.shape, norte.shape, len(cauces), "ríos")
