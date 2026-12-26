"""Las casas y edificios de las ciudades, por región (Y arriba, el frente hacia +Z). Usa las piezas de cosas.py.

    python herramientas/muestra/ciudad.py <salida.pkl> [nombre,nombre...]

Todo va en la medida de los hombres (un soldado mide 0,6): puertas de 0,55 a 0,65. Las que empiezan con "j_" ocupan una
casilla y la azotea queda a 0,6 (Figuras.PISO_CASA): ahí se para la tropa, no cambiarlo. Cada modelo sale dos veces: de
cerca y de lejos (BAJO), que es el que usan el mapa y la calidad Baja. En el cuarto número del color va de qué es cada
cosa (CAL, ADOBE_...); lo lee el shader de scripts/pueblo.gd.
"""
import os
AQUI = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(AQUI, "cosas.py")).read().split("# ---------- las casas")[0])
CUALES = sys.argv[2].split(",") if len(sys.argv) > 2 else None
CAL, ADO, PAJA, PIEDRA, TEJ, LISO = 1.0, .8, .6, .4, .2, 0.0
PISO = .60
BAJO = False
AD = [COL("a5835f"), COL("987450"), COL("ad8f6d")]
CALES = [COL("eee4cc"), COL("e2cda2"), COL("e8d6c0"), COL("dcc08e")]
PALO, TABLA = COL("5f4a36"), COL("74604a")
PAJAS = COL("a08a58")
SILLAR = COL("a8957c")
k_ = lambda c, f: tuple(x * f for x in c)
rnd = random.Random(7)


def clase(o, q):
    o["mat"] = q
    return o


def bloque(t, en, col, q=LISO, giro=(0, 0, 0), bisel=0.0):
    return clase(caja(t, en, col, giro, 0 if BAJO else bisel), q)


def pal(a, b, r1, r2, col, lados=6, q=LISO):
    return clase(palo(a, b, r1, r2, col, 4 if BAJO else lados), q)


def guardar2(nombre):
    """Como guardar(), con el material en el cuarto número y la versión de lejos aparte."""
    a = ([], [], [], [], [])
    for o in piezas:
        me = o.data
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=.75)
        me.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
        me.calc_loop_triangles()
        nl = me.corner_normals
        hechos, col, q = {}, V(o["col"]), o.get("mat", LISO)
        for t in me.loop_triangles:
            tri = []
            for l, i in zip(t.loops, t.vertices):
                n = nl[l].vector
                clave = (i, round(n.x, 2), round(n.y, 2), round(n.z, 2))
                if clave not in hechos:
                    p = me.vertices[i].co
                    hechos[clave] = len(a[0])
                    c = col * (.93 + .12 * noise.noise(p * 5))
                    a[0].append(tuple(p)); a[1].append(tuple(n)); a[2].append((*c, q)); a[3].append((0, 0, 0, 0))
                tri.append(hechos[clave])
            a[4].extend((tri[0], tri[2], tri[1]))
    for o in list(piezas):
        bpy.data.objects.remove(o)
    piezas.clear()
    base[0] = Matrix.Identity(4)
    partes[(nombre + "_mate", BAJO)] = a
    print("partes:", nombre, "lejos" if BAJO else "cerca", len(a[4]) // 3)


# --- techos ---
def tejas(x0, x1, za, zb, ya, yb, paso=.075, col=TEJA):
    """Faldón de tejas de la cumbrera (za, ya) al alero (zb, yb), con las puntas algo desparejas."""
    a, b = V((0, ya, za)), V((0, yb, zb))
    d = b - a
    nor = V((0, -d.z, d.y)).normalized()
    nor = -nor if nor.y < 0 else nor
    if BAJO:
        paso *= 2.6
    n = max(2, round((x1 - x0) / paso))
    filas = 1 if BAJO else max(1, round(d.length / .17))
    for i in range(n):
        x = x0 + (x1 - x0) * (i + .5) / n
        r = (x1 - x0) / n * .5
        vs, fs = [], []
        baja = d * (1 + rnd.uniform(-.012, .02))
        for j in range(filas):
            for t, k in ((j / filas, .84), ((j + 1.0) / filas, 1.04)):
                for q in range(4):
                    g = math.pi * q / 3
                    vs.append(a + baja * t + V((x - math.cos(g) * r * k, 0, 0)) + nor * (math.sin(g) * r * k * .85 + .004 + .007 * (k > 1)))
            e = j * 8
            fs += [[e + q, e + q + 1, e + q + 5, e + q + 4] for q in range(3)]
        clase(poner(vs, fs, k_(col, rnd.uniform(.68, 1.15))), TEJ)
    e = nor * .014
    vs = [V((x, 0, 0)) + p + s for x in (x0, x1) for p in (a, b) for s in (V(), -e * 2)]
    clase(poner(vs, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]], k_(PALO, .8)), LISO)


def paja(x0, x1, za, zb, ya, yb, grueso=.075, col=PAJAS):
    """Faldón de paja: grueso, abollado y con el alero deshilachado."""
    a, b = V((0, ya, za)), V((0, yb, zb))
    d = b - a
    nor = V((0, -d.z, d.y)).normalized()
    nor = -nor if nor.y < 0 else nor
    nx, ny = (4, 2) if BAJO else (max(8, round((x1 - x0) / .07)), 6)
    vs = []
    for cara in (1, 0):
        for j in range(ny + 1):
            for i in range(nx + 1):
                x = x0 + (x1 - x0) * i / nx
                f = noise.noise(V((x * 4, j * .9, za * 3)))
                largo = 1.0 + (rnd.uniform(-.05, .07) if j == ny and not BAJO else 0)
                p = a + d * (j / ny * largo) + nor * ((grueso + f * .022 - (.02 if j == ny else 0)) if cara else 0)
                vs.append(V((x + (rnd.uniform(-.008, .008) if not BAJO else 0), 0, 0)) + p)
    m, t = nx + 1, (nx + 1) * (ny + 1)
    fs = [[j * m + i, j * m + i + 1, j * m + i + m + 1, j * m + i + m] for j in range(ny) for i in range(nx)]
    fs += [[t + q for q in f[::-1]] for f in fs]
    borde = [i for i in range(m)] + [j * m + nx for j in range(1, ny + 1)] + [ny * m + i for i in range(nx - 1, -1, -1)] + [j * m for j in range(ny - 1, 0, -1)]
    fs += [[p, q, q + t, p + t] for p, q in zip(borde, borde[1:] + borde[:1])]
    clase(poner(vs, fs, col), PAJA)
    if not BAJO:
        for i in range(round((x1 - x0) / .045)):   # mechones sueltos del alero
            x = x0 + (x1 - x0) * rnd.random()
            p = a + d * rnd.uniform(.9, 1.0) + nor * grueso * .55 + V((x, 0, 0))
            pal(p, p + d.normalized() * rnd.uniform(.07, .14) + V((rnd.uniform(-.02, .02), -.02, 0)), .010, .003, k_(col, rnd.uniform(.7, 1.15)), 4, PAJA)


def dos_aguas(w, d, h, sube, vuela, techo, col_muro, mat_muro, z0=0.0, col=None):
    """Techo a dos aguas con la cumbrera a lo largo de x, y los mojinetes."""
    zf = d / 2 + vuela
    yb = h - sube * vuela / (d / 2)
    x = w / 2 + (.05 if techo is tejas else .09)
    for s in (1, -1):
        techo(-x, x, z0, z0 + s * zf, h + sube, yb, col=col or (TEJA if techo is tejas else PAJAS))
    if techo is tejas:
        pal((-x, h + sube + .015, z0), (x, h + sube + .015, z0), .034, .034, k_(TEJA, .8), 7, TEJ)
    else:
        pal((-x, h + sube + .06, z0), (x, h + sube + .06, z0), .055, .055, k_(PAJAS, .8), 7, PAJA)
    for s in (-1, 1):
        a, b = s * w / 2, s * (w / 2 - .06)
        vs = [(q, y, z0 + z) for q in (a, b) for y, z in ((h - .02, -d / 2), (h - .02, d / 2), (h + sube - .02, 0))]
        clase(poner(vs, [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]], col_muro), mat_muro)


# --- paredes ---
def aberturas(w, d, caras, col_marco=MARCO):
    """Los huecos de cada cara: [(lado, tipo, x, y, ancho, alto)]. lado 0 es el frente (+z), 1 el este, 2 atrás, 3 el oeste."""
    cortes = []
    for lado, tipo, x, y, an, al in caras:
        z = (d if lado % 2 == 0 else w) / 2
        if not BAJO:
            h = hueco(x, y - (.03 if y < .02 else 0), an, al + (.03 if y < .02 else 0), z, .12, "arco" in tipo)
            h.data.transform(GIRO[lado])
            cortes.append(h)
    return cortes


def poner_aberturas(w, d, caras, puerta_col=PUERTA, dintel=MARCO, mat=LISO):
    for lado, tipo, x, y, an, al in caras:
        z = (d if lado % 2 == 0 else w) / 2
        base[0] = GIRO[lado]
        if BAJO:
            bloque((an, al * 1.02, .02), (x, y + al / 2, z), k_(PUERTA, .55) if y < .02 else OSCURO)
        elif y < .02:
            n = len(piezas)
            puerta(x, z - .045, an, al, puerta_col, "arco" in tipo)
            if "arco" in tipo:
                o = clase(hueco(x, al - .01, an, .01, z - .05, .014, True), LISO); o["col"] = k_(puerta_col, .75)
            bloque((an * 1.12, .03, .07), (x, .012, z + .02), COL("8f8069"), PIEDRA, bisel=.006)
        elif "chica" in tipo:   # un agujero con dos palos
            for s in (-.22, .22):
                pal((x + s * an, y, z - .02), (x + s * an, y + al, z - .02), .008, .008, PALO, 5)
            bloque((an, al, .01), (x, y + al / 2, z - .055), OSCURO)
        else:
            ventana(x, y, z, an, al)
        if "arco" not in tipo and not BAJO:
            bloque((an * 1.38, .034, .035), (x, y + al + .016, z), dintel, mat, bisel=.005)
    base[0] = Matrix.Identity(4)


def muros(w, d, h, col, mat, caras, onda=.010, abajo=.25, x=0.0, z=0.0, hueca=None):
    """El cuerpo de la casa, que sigue bajo tierra para las calles en subida."""
    base[0] = Matrix.Identity(4)
    if BAJO:
        o = caja((w, h + abajo, d), (0, (h - abajo) / 2, 0), col)
        if hueca:
            pass
    else:
        o = caja((w, h + abajo, d), (0, (h - abajo) / 2, 0), col, bisel=.018)
        cortes = aberturas(w, d, caras)
        if hueca:
            cortes.append(hueco(0, hueca, w - .11, 1.0, 0, d - .11))
        cortar(o, cortes)
        gastar(o, onda, .2)
    return clase(o, mat)


def zocalo(w, d, col, alto=.07, mat=CAL):
    for i in range(4):
        base[0] = GIRO[i]
        l, z = (w, d) if i % 2 == 0 else (d, w)
        bloque((l + .012, alto, .012), (0, alto / 2, z / 2 + .003), col, mat)
    base[0] = Matrix.Identity(4)


def vigas(w, d, y, lados=(0, 1, 2, 3), cada=.24, vuela=.06, r=.016):
    if BAJO:
        return
    for i in lados:
        base[0] = GIRO[i]
        l, z = (w, d) if i % 2 == 0 else (d, w)
        n = max(2, round(l / cada))
        for q in range(n):
            x = -l / 2 + l * (q + .5) / n + rnd.uniform(-.012, .012)
            pal((x, y, z / 2 - .05), (x, y - .004, z / 2 + vuela * rnd.uniform(.7, 1.2)), r, r * .85, PALO, 6)
    base[0] = Matrix.Identity(4)


def galeria(x0, x1, z0, z1, y0, y1, techo, n, col=PALO, ladrillo=True):
    """Galería al frente: de la pared (z0, y0) a los postes (z1, y1)."""
    techo(x0 - .05, x1 + .05, z0, z1 + .07, y0, y1 - .01)
    for i in range(n):
        x = x0 + .04 + (x1 - x0 - .08) * i / (n - 1)
        pal((x, -.2, z1), (x, y1 - .035, z1), .024, .021, col, 7)
        if not BAJO:
            bloque((.13, .028, .035), (x, y1 - .055, z1), col, bisel=.004)
            bloque((.07, .05, .07), (x, .02, z1), COL("8f8069"), PIEDRA, bisel=.006)
    bloque((x1 - x0 + .06, .035, .04), ((x0 + x1) / 2, y1 - .03, z1), col)
    bloque((x1 - x0 + .1, .05, z1 - z0 + .08), ((x0 + x1) / 2, .005, (z0 + z1) / 2), LADRILLO if ladrillo else COL("7d5f42"), PIEDRA if ladrillo else ADO)


# --- las de jugar: una casilla, azotea a PISO ---
W = .955


def jugar(col, mat, caras, estilo, v):
    muros(W, W, PISO + .10, col, mat, caras, .012 if mat == ADO else .008, hueca=PISO)
    bloque((W - .09, .014, W - .09), (0, PISO, 0), LADRILLO if estilo in "cp" else COL("8a6747"), PIEDRA if estilo in "cp" else ADO)
    poner_aberturas(W, W, caras, [PUERTA, COL("3f4f45"), COL("5d3a22"), COL("3c4a58")][v] if estilo in "cp" else COL("55402c"))
    if estilo == "c":
        zocalo(W, W, k_(col, .45))
        for i in range(4):   # cornisa de tejas en los frentes
            base[0] = GIRO[i]
            if (i + v) % 4 != 2:
                tejas(-.5, .5, .455, .535, PISO + .125, PISO + .062, .062)
            else:
                bloque((.97, .028, .07), (0, PISO + .10, .452), k_(col, .9), CAL, bisel=.008)
        base[0] = Matrix.Identity(4)
    elif estilo == "p":
        zocalo(W, W, SILLAR, .13, PIEDRA)
        for i in range(4):
            base[0] = GIRO[i]
            bloque((.98, .05, .09), (0, PISO + .10, .455), SILLAR, PIEDRA, bisel=.010)
            bloque((.97, .024, .03), (0, PISO - .02, .48), k_(SILLAR, .9), PIEDRA, bisel=.006)
            for s in (-1, 1):
                bloque((.06, PISO + .1, .02), (s * .455, (PISO + .1) / 2, .482), SILLAR, PIEDRA, bisel=.005)
        base[0] = Matrix.Identity(4)
    elif estilo == "a":
        vigas(W, W, PISO - .045)
        for i in range(4):   # torta de barro y paja en el borde
            base[0] = GIRO[i]
            clase(gastar(caja((.99, .045, .085), (0, PISO + .105, .448), k_(col, .92)), .014, .12), PAJA if (i + v) % 2 else ADO)
        base[0] = Matrix.Identity(4)
    else:   # de madera, con alero de paja
        vigas(W, W, PISO - .03, r=.02)
        for i in range(4):
            base[0] = GIRO[i]
            paja(-.52, .52, .44, .545, PISO + .115, PISO + .035, .035)
        base[0] = Matrix.Identity(4)


def tablas(w, d, h, caras, junta=.075):
    """Pared de tablas o palos parados, con las esquinas de horcón."""
    for i in range(4):
        base[0] = GIRO[i]
        l, z = (w, d) if i % 2 == 0 else (d, w)
        n = 5 if BAJO else round(l / junta)
        for q in range(n):
            x = -l / 2 + l * (q + .5) / n
            libre = [(y, y + al) for lado, t, xx, y, an, al in caras if lado == i and abs(x - xx) < an / 2 + junta * .3] if not BAJO else []
            tramos = [(-.25, h)]
            if libre:
                y0, y1 = libre[0]
                tramos = [(-.25, y0 if y0 > .02 else -.24), (y1, h)]
            for a, b in tramos:
                if b - a > .03:
                    bloque((l / n * .97, (b - a) * (1 if BAJO else rnd.uniform(.985, 1.0)), .035), (x, (a + b) / 2, z / 2 - .012 + (0 if BAJO else rnd.uniform(-.005, .005))), k_(TABLA, rnd.uniform(.72, 1.12)), .1, (0, 0, 0 if BAJO else rnd.uniform(-.008, .008)))
        for s in (-1, 1):
            pal((s * l / 2, -.25, z / 2), (s * l / 2, h + .01, z / 2), .032, .028, PALO, 7)
    base[0] = Matrix.Identity(4)


def sombra_adentro(w, d, h, puerta_=None):
    if puerta_ and not BAJO:   # la hoja, de tablas
        x, an, al = puerta_
        bloque((an - .01, al, .02), (x, al / 2, d / 2 - .032), k_(TABLA, .55), .1)
        for y in (.18, .78):
            bloque((an - .02, .035, .015), (x, al * y, d / 2 - .018), k_(PALO, .8))
    bloque((w - .08, h + .2, d - .08), (0, h / 2 - .1, 0), k_(OSCURO, .8))


MODELOS = {}


def modelo(f):
    MODELOS[f.__name__] = f
    return f


CARAS_J = [
    [(0, "p", -.2, 0, .24, .47), (0, "v", .22, .22, .17, .24), (1, "v", 0, .22, .18, .24), (2, "v", -.2, .22, .17, .24), (2, "v", .2, .22, .17, .24), (3, "v", .1, .22, .17, .24)],
    [(0, "v", -.22, .22, .17, .24), (0, "v", .22, .22, .17, .24), (1, "p", .1, 0, .24, .47), (2, "v", 0, .22, .2, .24), (3, "p", -.15, 0, .24, .47)],
    [(0, "p arco", 0, 0, .27, .38), (0, "v", -.31, .24, .13, .22), (0, "v", .31, .24, .13, .22), (1, "v", -.2, .22, .16, .24), (1, "v", .2, .22, .16, .24), (2, "p", 0, 0, .24, .47), (3, "v", 0, .22, .18, .24)],
    [(0, "p", .22, 0, .24, .47), (0, "v", -.18, .20, .24, .27), (1, "v", 0, .22, .17, .24), (2, "v", .2, .22, .17, .24), (3, "v", -.2, .22, .17, .24), (3, "v", .2, .22, .17, .24)],
]
CARAS_A = [
    [(0, "p", -.12, 0, .22, .45), (0, "chica", .24, .30, .10, .12), (1, "chica", 0, .30, .11, .12), (3, "chica", .15, .30, .10, .12)],
    [(0, "chica", -.2, .30, .11, .12), (0, "p", .16, 0, .22, .45), (2, "chica", 0, .30, .11, .12), (1, "p", 0, 0, .22, .45)],
    [(0, "p", 0, 0, .23, .45), (1, "chica", -.2, .3, .11, .12), (1, "chica", .2, .3, .11, .12), (3, "p", .1, 0, .22, .45)],
]
for v in range(4):
    MODELOS["j_cal%d" % v] = lambda v=v: jugar(CALES[v], CAL, CARAS_J[v], "c", v)
    MODELOS["j_potosi%d" % v] = lambda v=v: jugar([COL("e6cf9c"), COL("ddd2be"), COL("d49a72"), COL("dcc389")][v], CAL, CARAS_J[v], "p", v)
for v in range(3):
    MODELOS["j_adobe%d" % v] = lambda v=v: jugar(AD[v], ADO, CARAS_A[v], "a", v)

    def j_palo(v=v):
        caras = CARAS_A[v]
        tablas(W, W, PISO + .08, caras)
        sombra_adentro(W, W, PISO - .06)
        bloque((W - .05, .02, W - .05), (0, PISO - .005, 0), TABLA, .1)
        jugar_techo = [paja(-.54, .54, .44, .56, PISO + .115, PISO + .03, .035) for i in range(4) if not base.__setitem__(0, GIRO[i])]
        base[0] = Matrix.Identity(4)
        if not BAJO:
            for lado, t, x, y, an, al in caras:
                base[0] = GIRO[lado]
                if y < .02:
                    bloque((an - .01, al, .02), (x, al / 2, W / 2 - .035), k_(TABLA, .62), .1)
                bloque((an + .08, .035, .03), (x, y + al + .01, W / 2 + .008), PALO)
            base[0] = Matrix.Identity(4)
    MODELOS["j_palo%d" % v] = j_palo


# --- las de alrededor ---
@modelo
def teja():
    c = CALES[0]
    caras = [(0, "p", -.3, 0, .27, .56), (0, "v", .2, .26, .2, .28), (1, "v", 0, .26, .2, .28), (3, "v", 0, .26, .2, .28), (2, "v", -.2, .26, .2, .28), (2, "v", .25, .26, .2, .28)]
    muros(1.35, 1.0, .80, c, CAL, caras); poner_aberturas(1.35, 1.0, caras); zocalo(1.35, 1.0, k_(c, .45))
    dos_aguas(1.35, 1.0, .80, .30, .10, tejas, c, CAL)
    if not BAJO:
        bloque((.15, .34, .15), (.4, 1.08, -.18), k_(c, .85), CAL, bisel=.01); bloque((.19, .03, .19), (.4, 1.25, -.18), LADRILLO, PIEDRA)


@modelo
def casona():
    c = CALES[0]
    w, d = 2.3, 1.15
    caras = [(0, "p arco", 0, 0, .34, .46), (0, "v", -.55, .22, .2, .32), (0, "v", .55, .22, .2, .32), (0, "v", -.92, .22, .2, .32), (0, "v", .92, .22, .2, .32),
             (1, "v", 0, .25, .2, .3), (3, "v", 0, .25, .2, .3), (2, "p", -.4, 0, .27, .56), (2, "v", .4, .25, .2, .3)]
    muros(w, d, .92, c, CAL, caras); poner_aberturas(w, d, caras); zocalo(w, d, k_(c, .45))
    dos_aguas(w, d, .92, .34, .07, tejas, c, CAL)
    galeria(-w / 2, w / 2, d / 2, d / 2 + .38, .87, .70, tejas, 7)


@modelo
def altos():
    c = CALES[1]
    w, d = 1.55, 1.1
    caras = [(0, "p arco", 0, 0, .32, .44), (0, "v", -.5, .22, .2, .32), (0, "v", .5, .22, .2, .32), (0, "v", 0, .88, .24, .42), (0, "v", -.5, .88, .22, .42), (0, "v", .5, .88, .22, .42),
             (1, "v", -.2, .92, .2, .32), (1, "v", .25, .92, .2, .32), (3, "v", 0, .92, .2, .32), (3, "p", 0, 0, .27, .56), (2, "v", -.4, .92, .2, .32), (2, "v", .4, .92, .2, .32)]
    muros(w, d, 1.52, c, CAL, caras); poner_aberturas(w, d, caras); zocalo(w, d, k_(c, .45), .1)
    bloque((w + .03, .04, d + .03), (0, .80, 0), k_(c, .85), CAL, bisel=.01)
    dos_aguas(w, d, 1.52, .33, .11, tejas, c, CAL)
    balcon(-.72, .72, .84, d / 2, .26, PALO)


def balcon(x0, x1, y, z, vuela, col, techado=False):
    bloque((x1 - x0, .035, vuela), ((x0 + x1) / 2, y, z + vuela / 2), col)
    n = 5 if BAJO else round((x1 - x0) / .07)
    if not BAJO:
        for i in range(n + 1):
            x = x0 + .015 + (x1 - x0 - .03) * i / n
            pal((x, y, z + vuela - .02), (x, y + .24, z + vuela - .02), .008, .008, col, 5)
        for i in range(4):
            x = x0 + .08 + (x1 - x0 - .16) * i / 3
            pal((x, y - .13, z), (x, y - .02, z + vuela * .85), .016, .014, col, 5)
    bloque((x1 - x0, .028, .035), ((x0 + x1) / 2, y + .245, z + vuela - .02), col)
    for s in (x0 + .015, x1 - .015):
        bloque((.025, .025, vuela), (s, y + .245, z + vuela / 2), col)
    if techado:
        bloque((x1 - x0, .24, .02), ((x0 + x1) / 2, y + .12, z + vuela - .025), k_(col, .85), .1)
        for i in range(4):
            x = x0 + .02 + (x1 - x0 - .04) * i / 3
            bloque((.03, .55, .03), (x, y + .27, z + vuela - .02), col)
        tejas(x0 - .04, x1 + .04, z, z + vuela + .06, y + .66, y + .54, .062)


@modelo
def altos_p():
    """Potosí: portada de piedra y balcón cerrado de madera."""
    c = CALES[1]
    w, d = 1.5, 1.15
    caras = [(0, "p arco", -.32, 0, .34, .46), (0, "v", .42, .24, .2, .32), (0, "v", -.3, .92, .24, .40), (0, "v", .3, .92, .24, .40),
             (1, "v", -.25, .94, .2, .32), (1, "v", .25, .94, .2, .32), (3, "v", 0, .94, .2, .32), (3, "v", 0, .28, .2, .3), (2, "v", -.4, .94, .2, .32), (2, "v", .4, .94, .2, .32)]
    muros(w, d, 1.58, c, CAL, caras); poner_aberturas(w, d, caras, COL("4a2f1e")); zocalo(w, d, SILLAR, .2, PIEDRA)
    for s in (-1, 1):
        bloque((.07, .66, .05), (-.32 + s * .225, .33, d / 2 + .015), SILLAR, PIEDRA, bisel=.008)
    bloque((.62, .07, .08), (-.32, .70, d / 2 + .02), SILLAR, PIEDRA, bisel=.012)
    for i in range(4):
        for s in ((w, d), (d, w))[i % 2:i % 2 + 1]:
            base[0] = GIRO[i]
            bloque((.08, 1.58, .02), (s[0] / 2 - .035, .79, s[1] / 2 + .004), SILLAR, PIEDRA)
    base[0] = Matrix.Identity(4)
    dos_aguas(w, d, 1.58, .32, .11, tejas, c, CAL)
    balcon(-.62, .62, .84, d / 2, .24, COL("3f5a52"), True)


@modelo
def adobe():
    c = AD[0]
    w, d = 1.35, 1.0
    caras = [(0, "p", -.25, 0, .24, .52), (0, "chica", .25, .36, .13, .14), (1, "chica", 0, .36, .12, .14), (3, "p", .1, 0, .24, .52)]
    muros(w, d, .74, c, ADO, caras, .018); poner_aberturas(w, d, caras, COL("55402c"), PALO); vigas(w, d, .66)
    clase(gastar(caja((w + .07, .075, d + .07), (0, .765, 0), k_(c, .85)), .02, .13), PAJA)
    bloque((w - .05, .03, d - .05), (0, .80, 0), k_(c, .8), ADO)


@modelo
def adobe_paja():
    c = AD[2]
    w, d = 1.45, .95
    caras = [(0, "p", .2, 0, .24, .52), (0, "chica", -.35, .34, .13, .14), (1, "chica", 0, .36, .12, .14), (2, "chica", .2, .36, .13, .14)]
    muros(w, d, .66, c, ADO, caras, .018); poner_aberturas(w, d, caras, COL("55402c"), PALO)
    dos_aguas(w, d, .66, .32, .12, paja, c, ADO)


@modelo
def adobe_patio():
    """Dos piezas en ele con tapia y horno."""
    c = AD[1]
    base[0] = Matrix.Identity(4)
    caras = [(0, "p", 0, 0, .24, .52), (1, "chica", 0, .36, .12, .14)]
    muros(1.0, .8, .72, c, ADO, caras, .016); poner_aberturas(1.0, .8, caras, COL("55402c"), PALO); vigas(1.0, .8, .64)
    clase(gastar(caja((1.06, .07, .86), (0, .745, 0), k_(c, .85)), .018, .13), PAJA)
    for o in piezas:
        o.matrix_world = Matrix.Translation((-.4, 0, -.35)) @ o.matrix_world
    clase(gastar(caja((.09, .62, 1.1), (.80, .06, .2), c), .014, .13), ADO)
    clase(gastar(caja((.75, .62, .09), (.45, .06, .73), c), .014, .13), ADO)
    horno_en(.42, .1)


def horno_en(x, z):
    clase(torno([(.24, -.05), (.24, .10), (.22, .11)], (x, 0, z), k_(AD[0], .8), 7 if BAJO else 12), ADO)
    clase(torno([(.21, .10), (.215, .18), (.19, .28), (.13, .36), (.05, .40), (.005, .405)], (x, 0, z), AD[2], 7 if BAJO else 14), ADO)
    bloque((.13, .13, .02), (x, .175, z + .215), k_(OSCURO, .6))


@modelo
def palo_paja():
    w, d = 1.45, 1.0
    caras = [(0, "p", 0, 0, .25, .52), (0, "chica", .42, .28, .16, .16), (1, "chica", 0, .28, .16, .16)]
    tablas(w, d, .70, caras); sombra_adentro(w, d, .68, (0, .25, .52))
    dos_aguas(w, d, .70, .46, .16, paja, TABLA, .1)
    galeria(-w / 2, w / 2, d / 2, d / 2 + .36, .69, .56, paja, 4, ladrillo=False)


@modelo
def palo_chica():
    w, d = 1.05, .9
    caras = [(0, "p", -.15, 0, .24, .5)]
    tablas(w, d, .64, caras, .055); sombra_adentro(w, d, .62, (-.15, .24, .5))
    dos_aguas(w, d, .64, .42, .14, paja, TABLA, .1)
    for i in range(3):   # leña contra la pared
        for q in range(4 - i):
            pal((.2 + (q + i * .5) * .065, .035 + i * .055, d / 2 + .04), (.2 + (q + i * .5) * .065, .035 + i * .055, d / 2 + .3), .032, .03, k_(PALO, rnd.uniform(.8, 1.3)), 6)


def torre(x, z, lado, h, col, mat, cupula=TEJA, mc=TEJ, remate=SILLAR):
    """Campanario cuadrado: h es hasta donde empieza el cuerpo de campanas."""
    bloque((lado, h + .25, lado), (x, (h - .25) / 2, z), col, mat, bisel=.012)
    alto = lado * 1.05
    for y, k in ((h * .55, 1.06), (h, 1.16)):
        bloque((lado * k, .05, lado * k), (x, y, z), remate, PIEDRA, bisel=.012)
    camp = caja((lado * .92, alto, lado * .92), (x, h + alto / 2, z), col, bisel=0 if BAJO else .01)
    if not BAJO:
        cortar(camp, [hueco(x, h + alto * .12, lado * .44, alto * .42, z, lado * 1.4, True), hueco(-z if False else z, h + alto * .12, lado * .44, alto * .42, x, lado * 1.4, True, "x")])
        clase(torno([(.01, .13), (.035, .12), (.05, .06), (.075, .0), (.06, .0)], (x, h + alto * .30, z), BRONCE, 10), LISO)
        pal((x - lado * .4, h + alto * .30 + .13, z), (x + lado * .4, h + alto * .30 + .13, z), .012, .012, MARCO)
    else:
        for i in range(4):
            a = i * math.pi / 2
            bloque((lado * .4, alto * .6, .02) if i % 2 == 0 else (.02, alto * .6, lado * .4), (x + math.sin(a) * lado * .46, h + alto * .42, z + math.cos(a) * lado * .46), OSCURO)
    clase(camp, mat)
    y = h + alto
    bloque((lado * 1.12, .05, lado * 1.12), (x, y, z), remate, PIEDRA, bisel=.012)
    r = lado * .5
    clase(torno([(r * .98, .02), (r, r * .18), (r * .92, r * .52), (r * .70, r * .86), (r * .38, r * 1.08), (r * .16, r * 1.16), (r * .17, r * 1.32), (.004, r * 1.5)], (x, y, z), cupula, 8 if BAJO else 16), mc)
    pal((x, y + r * 1.45, z), (x, y + r * 1.45 + .22, z), .010, .008, HIERRO, 5)
    bloque((.11, .014, .014), (x, y + r * 1.45 + .15, z), HIERRO)
    if not BAJO:
        for sx in (-1, 1):
            for sz in (-1, 1):
                clase(torno([(.025, 0), (.018, .03), (.026, .06), (.002, .13)], (x + sx * lado * .48, y + .02, z + sz * lado * .48), remate, 7), PIEDRA)


def frontis(x, y, z, w, col, mat, remate=SILLAR):
    """Remate curvo arriba de la portada."""
    n = 12
    perfil = [(-w / 2, 0)] + [(w / 2 * -math.cos(math.pi * i / n), w * .36 * math.sin(math.pi * i / n) ** .7) for i in range(1, n)] + [(w / 2, 0)]
    m = len(perfil)
    vs = [(x + a, y + b, z + s) for s in (-.05, .05) for a, b in perfil]
    clase(poner(vs, [list(range(m)), list(range(m, 2 * m))[::-1]] + [[i, i + m, (i + 1) % m + m, (i + 1) % m] for i in range(m)], col), mat)
    for (a, b), (c, e) in zip(perfil, perfil[1:]):
        pal((x + a, y + b, z + .03), (x + c, y + e, z + .03), .025, .025, remate, 5, PIEDRA)
    pal((x, y + w * .36, z), (x, y + w * .36 + .26, z), .012, .010, HIERRO, 5)
    bloque((.12, .016, .016), (x, y + w * .36 + .17, z), HIERRO)


@modelo
def iglesia():
    """La de las ciudades: dos torres, frontis y techo de tejas."""
    c = CALES[0]
    w, d, h = 1.25, 2.6, 1.45
    caras = [(0, "p arco", 0, 0, .46, .62), (0, "v", 0, .98, .24, .26)] + [(l, "v", x, .85, .16, .3) for l in (1, 3) for x in (-.8, 0, .8)]
    base[0] = Matrix.Identity(4)
    muros(w, d, h, c, CAL, caras); poner_aberturas(w, d, caras); zocalo(w, d, k_(c, .45), .1)
    base[0] = GIRO[1]
    dos_aguas(d, w, h, .36, .08, tejas, c, CAL)
    base[0] = Matrix.Identity(4)
    bloque((w + .02, .5, .10), (0, h + .16, d / 2 - .03), c, CAL, bisel=.01)
    bloque((w + .1, .05, .16), (0, h + .02, d / 2), SILLAR, PIEDRA, bisel=.012)
    frontis(0, h + .40, d / 2 - .03, .95, c, CAL)
    for s in (-1, 1):
        torre(s * .82, d / 2 - .2, .46, 2.0, c, CAL)
        bloque((.08, 1.35, .05), (s * .36, .68, d / 2 + .02), k_(c, 1.05), CAL, bisel=.01)
    for i in range(3):
        bloque((1.0 + .16 * (2 - i), .045, .12), (0, .02 + i * -.03, d / 2 + .07 + i * .10), SILLAR, PIEDRA)


@modelo
def capilla():
    """La de los pueblos de la Quebrada: adobe encalado, una torre baja y tapia del atrio."""
    c = COL("e6d9bd")
    w, d, h = .95, 2.0, .95
    caras = [(0, "p arco", 0, 0, .34, .46), (0, "chica", 0, .72, .12, .14)] + [(l, "chica", x, .6, .12, .16) for l in (1, 3) for x in (-.5, .3)]
    muros(w, d, h, c, CAL, caras, .018); poner_aberturas(w, d, caras, COL("55402c"), PALO)
    base[0] = GIRO[1]
    dos_aguas(d, w, h, .30, .10, paja, c, CAL)
    base[0] = Matrix.Identity(4)
    frontis(0, h + .06, d / 2 - .02, .9, c, CAL, k_(c, .85))
    torre(-.78, d / 2 - .25, .44, 1.12, c, CAL, k_(c, .9), CAL, k_(c, .82))
    for x in (-1.12, 1.12):
        clase(gastar(caja((.10, .55, 1.0), (x, .05, d / 2 + .42), AD[0]), .014, .16), ADO)
    for x in (-.72, .72):
        clase(gastar(caja((.80, .55, .10), (x, .05, d / 2 + .90), AD[0]), .014, .16), ADO)


@modelo
def capilla_palo():
    """La del monte: tablas, techo alto de paja y la campana en una horqueta."""
    w, d = 1.0, 1.9
    caras = [(0, "p", 0, 0, .34, .56)]
    tablas(w, d, .86, caras); sombra_adentro(w, d, .84, (0, .34, .56))
    base[0] = GIRO[1]
    dos_aguas(d, w, .86, .62, .14, paja, TABLA, .1)
    base[0] = Matrix.Identity(4)
    pal((0, 1.48, d / 2 - .1), (0, 1.95, d / 2 - .1), .022, .018, PALO); bloque((.26, .035, .035), (0, 1.80, d / 2 - .1), PALO)
    for s in (-1, 1):
        pal((.95 + s * .2, -.2, d / 2), (.95 + s * .2, 1.05, d / 2), .03, .026, PALO)
    pal((.70, 1.02, d / 2), (1.20, 1.02, d / 2), .025, .025, PALO)
    clase(torno([(.01, .17), (.045, .16), (.07, .08), (.10, .0), (.08, .0)], (.95, .80, d / 2), BRONCE, 12), LISO)


@modelo
def catedral():
    """Potosí: dos torres altas, cúpula grande y portada de piedra labrada."""
    c = COL("cdb692")
    w, d, h = 1.9, 3.4, 1.95
    caras = [(0, "p arco", 0, 0, .52, .74), (0, "v", 0, 1.32, .28, .30)] + [(l, "v", x, 1.15, .18, .36) for l in (1, 3) for x in (-1.1, -.35, .4, 1.15)]
    muros(w, d, h, c, CAL, caras); poner_aberturas(w, d, caras, COL("4a2f1e")); zocalo(w, d, SILLAR, .22, PIEDRA)
    base[0] = GIRO[1]
    dos_aguas(d, w, h, .42, .08, tejas, c, CAL)
    base[0] = Matrix.Identity(4)
    # la portada en dos cuerpos con columnas
    for y0, alto, xs in ((0, 1.02, (.34, .46, .66)), (1.10, .72, (.28, .52))):
        for x in xs:
            for s in (-1, 1):
                clase(torno([(.052, 0), (.052, .05), (.036, .07), (.036, alto - .08), (.05, alto - .05), (.055, alto)], (s * x, y0, d / 2 + .05), SILLAR, 6 if BAJO else 10), PIEDRA)
        bloque((xs[-1] * 2 + .22, .075, .20), (0, y0 + alto + .035, d / 2 + .04), SILLAR, PIEDRA, bisel=.014)
    bloque((w + .06, .55, .12), (0, h + .14, d / 2 - .03), c, CAL, bisel=.01)
    frontis(0, h + .40, d / 2 - .02, 1.25, c, CAL)
    for s in (-1, 1):
        torre(s * 1.24, d / 2 - .28, .66, 2.75, c, CAL, k_(TEJA, .9))
        for y in (.5, 1.1, 1.9):
            bloque((.12, .26, .02), (s * 1.24, y, d / 2 - .28 + .335), OSCURO)
    y = h + .25
    clase(torno([(.66, 0), (.66, .42), (.72, .44), (.72, .50), (.62, .52)], (0, y, -.7), c, 10 if BAJO else 20), CAL)
    clase(torno([(.64, .52), (.65, .62), (.60, .82), (.46, 1.03), (.25, 1.16), (.12, 1.20), (.12, 1.38), (.15, 1.40), (.02, 1.52)], (0, y, -.7), TEJA, 10 if BAJO else 24), TEJ)
    pal((0, y + 1.5, -.7), (0, y + 1.8, -.7), .014, .010, HIERRO); bloque((.15, .018, .018), (0, y + 1.7, -.7), HIERRO)
    if not BAJO:
        for k in range(8):
            a = math.tau * (k + .5) / 8
            bloque((.12, .24, .02), (math.sin(a) * .66, y + .22, -.7 + math.cos(a) * .66), OSCURO, LISO, (0, a, 0))
            pts = [V((math.sin(a) * r, y + e, -.7 + math.cos(a) * r)) for r, e in ((.655, .62), (.605, .82), (.465, 1.03), (.255, 1.16))]
            for p, q in zip(pts, pts[1:]):
                pal(p, q, .018, .018, COL("c98a62"), 5, TEJ)
    for i in range(4):
        bloque((1.6 + .2 * (3 - i), .05, .14), (0, .03 - i * .035, d / 2 + .15 + i * .12), SILLAR, PIEDRA)


@modelo
def moneda():
    """La Casa de Moneda: una manzana entera de piedra y cal, con contrafuertes, patio y portada."""
    c = COL("d9c6a2")
    w, d, h = 5.2, 2.9, 1.62
    caras = [(0, "p arco", 0, 0, .50, .66)] + [(0, "v", x, .98, .19, .30) for x in (-2.2, -1.65, -1.1, -.55, .55, 1.1, 1.65, 2.2)] + [(0, "v", x, .36, .16, .2) for x in (-2.2, -1.65, -1.1, 1.1, 1.65, 2.2)]
    ala = .95
    base[0] = Matrix.Identity(4)
    muros(w, ala, h, c, CAL, caras); poner_aberturas(w, ala, caras, COL("4a2f1e"))
    dos_aguas(w, ala, h, .34, .10, tejas, c, CAL)
    for o in piezas:
        o.matrix_world = Matrix.Translation((0, 0, d / 2 - ala / 2)) @ o.matrix_world
    hechas = len(piezas)
    dos_aguas(w, ala, h, .34, .10, tejas, c, CAL)
    bloque((w, h + .25, ala), (0, (h - .25) / 2, 0), c, CAL)
    for o in piezas[hechas:]:
        o.matrix_world = Matrix.Translation((0, 0, -d / 2 + ala / 2)) @ o.matrix_world
    for s in (-1, 1):
        n = len(piezas)
        base[0] = GIRO[1]
        dos_aguas(d - ala, ala, h, .30, .06, tejas, c, CAL)
        bloque((d - ala, h + .25, ala), (0, (h - .25) / 2, 0), c, CAL)
        base[0] = Matrix.Identity(4)
        for o in piezas[n:]:
            o.matrix_world = Matrix.Translation((s * (w / 2 - ala / 2), 0, 0)) @ o.matrix_world
    z = d / 2
    for x in (-2.5, -1.92, -1.38, -.82, .82, 1.38, 1.92, 2.5):
        bloque((.15, 1.25, .12), (x, .5, z + .04), SILLAR, PIEDRA, bisel=.02)
    bloque((w + .03, .22, .03), (0, .10, z), SILLAR, PIEDRA)
    bloque((w + .06, .05, .08), (0, .86, z), SILLAR, PIEDRA, bisel=.01)
    for s in (-1, 1):
        for x in (.36, .52):
            clase(torno([(.055, 0), (.055, .06), (.04, .08), (.04, .92), (.055, .95), (.06, 1.0)], (s * x, 0, z + .08), SILLAR, 6 if BAJO else 10), PIEDRA)
    bloque((1.36, .09, .22), (0, 1.03, z + .06), SILLAR, PIEDRA, bisel=.015)
    bloque((1.1, .85, .14), (0, 1.48, z), c, CAL, bisel=.01)
    if not BAJO:
        clase(torno([(.0, .0), (.17, .0), (.17, .03), (.12, .05), (.0, .05)], (0, 1.38, z + .07), SILLAR, 18, "z"), PIEDRA)
    frontis(0, 1.90, z, 1.1, c, CAL)
    torre(0, z - .75, .46, 1.95, c, CAL)


# --- la iglesia de una casilla, para jugar: la azotea a PISO y las torres atrás, como la de cosas.py ---
@modelo
def j_torre_adobe():
    c = COL("e0d3b8")
    jugar(c, CAL, [(0, "p arco", 0, 0, .27, .36), (1, "p", 0, 0, .23, .46), (3, "p", 0, 0, .23, .46), (2, "chica", 0, .3, .11, .12)], "a", 0)
    for x in (-.33, .33):
        torre(x, -.33, .27, 1.02 if x < 0 else .92, c, CAL, k_(c, .88), CAL, k_(c, .78))


@modelo
def j_torre_palo():
    MODELOS["j_palo0"]()
    for sx in (-1, 1):
        for sz in (-.44, -.06):
            pal((sx * .30, 0, sz), (sx * .22, 1.62, -.25 + (sz + .25) * .7), .028, .024, PALO, 7)
    for y in (.95, 1.30):
        bloque((.56, .035, .035), (0, y, -.09), PALO); bloque((.56, .035, .035), (0, y, -.41), PALO)
    clase(torno([(.01, .15), (.04, .14), (.065, .07), (.09, .0), (.075, .0)], (0, 1.30, -.25), BRONCE, 12), LISO)
    pal((0, 1.40, -.25), (0, 1.58, -.25), .008, .008, HIERRO, 5); bloque((.52, .04, .04), (0, 1.58, -.25), PALO)
    for s in (1, -1):
        paja(-.40, .40, -.25, -.25 + s * .36, 1.92, 1.58, .05)
    pal((-.40, 1.96, -.25), (.40, 1.96, -.25), .045, .045, k_(PAJAS, .8), 7, PAJA)
    pal((0, 1.95, -.25), (0, 2.22, -.25), .012, .010, PALO); bloque((.13, .016, .016), (0, 2.13, -.25), PALO)


@modelo
def j_torre_potosi():
    c = COL("cdb692")
    jugar(c, CAL, [(l, "p arco", 0, 0, .27, .36) for l in range(4)], "p", 0)
    for x in (-.33, .33):
        torre(x, -.33, .28, 1.25, c, CAL, k_(TEJA, .9))


# --- cosas de la calle y del campo ---
@modelo
def fuente():
    clase(torno([(.52, -.1), (.52, .16), (.56, .17), (.56, .21), (.46, .21), (.46, .10), (.0, .10)], (0, 0, 0), SILLAR, 8 if BAJO else 16), PIEDRA)
    clase(torno([(.46, .15), (.0, .155)], (0, 0, 0), COL("33413c"), 8 if BAJO else 16), LISO)
    clase(torno([(.09, .1), (.06, .16), (.06, .40), (.10, .43), (.24, .50), (.25, .53), (.08, .53), (.04, .60), (.06, .66), (.01, .74)], (0, 0, 0), SILLAR, 7 if BAJO else 14), PIEDRA)


@modelo
def aljibe():
    clase(torno([(.20, -.1), (.20, .24), (.23, .25), (.23, .29), (.16, .29), (.16, .15), (.0, .15)], (0, 0, 0), k_(CALES[0], .9), 8 if BAJO else 16), CAL)
    for s in (-1, 1):
        pal((s * .20, .2, 0), (s * .20, .74, 0), .016, .014, HIERRO)
    pal((-.22, .74, 0), (.22, .74, 0), .018, .018, PALO)
    pal((0, .74, 0), (0, .42, 0), .005, .005, COL("8a7a5a"), 4)
    clase(torno([(.03, 0), (.045, .09), (.04, .09)], (0, .34, 0), PALO, 8), LISO)


@modelo
def puesto():
    """Un puesto del mercado que quedó armado: toldo, cajones y bolsas."""
    for x, z, y in ((-.42, -.28, .74), (.42, -.28, .74), (-.42, .28, .60), (.42, .28, .60)):
        pal((x, -.15, z), (x, y, z), .017, .014, PALO)
    n = 3 if BAJO else 8
    vs = [(-.5 + i / n, .76 - .17 * j / n - .05 * math.sin(math.pi * i / n) * math.sin(math.pi * j / n), -.34 + .68 * j / n) for j in range(n + 1) for i in range(n + 1)]
    fs = [[j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i] for j in range(n) for i in range(n)]
    vs += [(a, b - .012, c_) for a, b, c_ in vs]
    t = (n + 1) ** 2
    clase(poner(vs, fs + [[q + t for q in f[::-1]] for f in fs], COL("a98f68"), True), PAJA)
    bloque((.80, .03, .36), (0, .30, .05), TABLA, .1)
    for x in (-.34, .34):
        bloque((.03, .32, .30), (x, .14, .05), TABLA, .1)
    for x, z, c, r in ((-.25, .0, "a3522c", .055), (-.13, .06, "a8873c", .05), (.02, .0, "6f7d3a", .05), (.17, .05, "8c4a34", .055), (.29, .0, "b59a54", .05)):
        clase(torno([(r, 0), (r * 1.2, .05), (r * .9, .06), (r * .5, .09), (.004, .10)], (x, .315, z), COL(c), 7 if BAJO else 10), PAJA)
    for x, z in ((.55, .15), (.62, -.08)):
        clase(torno([(.08, -.02), (.11, .06), (.10, .15), (.05, .19), (.06, .22)], (x, 0, z), COL("a08e6c"), 7 if BAJO else 10), PAJA)


@modelo
def tapia():
    """Un tramo de tapia de adobe encalado con tejas arriba, de 1 de largo."""
    c = CALES[1]
    clase(gastar(caja((1.02, .72, .10), (0, .11, 0), c), .010, .16), CAL)
    for s in (1, -1):
        tejas(-.51, .51, 0, s * .10, .53, .48, .075)


@modelo
def tapia_adobe():
    clase(gastar(caja((1.02, .62, .11), (0, .06, 0), AD[0]), .016, .13), ADO)
    clase(gastar(caja((1.02, .05, .15), (0, .385, 0), k_(AD[0], .8)), .012, .13), PAJA)


@modelo
def horno():
    horno_en(0, 0)


@modelo
def lena():
    for i in range(4):
        for q in range(6 - i):
            x = (q + i * .5 - 2.5) * .07
            pal((x, .035 + i * .06, -.17 + rnd.uniform(-.03, .03)), (x, .035 + i * .06, .17 + rnd.uniform(-.03, .03)), .034, .031, k_(PALO, rnd.uniform(.7, 1.35)), 6)


@modelo
def tinajas():
    for x, z, k in ((-.12, 0, 1), (.10, .05, .8), (.02, -.14, .65)):
        clase(torno([(.05 * k, -.01), (.11 * k, .08 * k), (.12 * k, .17 * k), (.07 * k, .27 * k), (.06 * k, .30 * k), (.08 * k, .32 * k), (.05 * k, .31 * k)], (x, 0, z), k_(COL("9c5a38"), rnd.uniform(.8, 1.1)), 8 if BAJO else 14), TEJ)


@modelo
def huerta():
    """Surcos con maíz, zapallos y repollos, de 2 por 1,3, con cerco de ramas."""
    for i in range(6):
        z = -.5 + i * .2
        clase(gastar(caja((1.8, .07, .11), (0, .01, z), COL("4d3826")), .010, .2) if not BAJO else caja((1.8, .07, .11), (0, .01, z), COL("4d3826")), ADO)
        n = 6 if BAJO else 13
        for q in range(n):
            x = -.84 + 1.68 * q / (n - 1) + rnd.uniform(-.03, .03)
            if i in (0, 1, 2):   # maíz
                alto = rnd.uniform(.30, .46)
                v = k_(COL("66753a"), rnd.uniform(.7, 1.15))
                pal((x, .03, z), (x, alto, z), .008, .005, v, 4)
                for k in range(2 if BAJO else 5):
                    a = k * 2.4 + q
                    p = V((x, alto * (.3 + .14 * k), z)); m = p + V((math.cos(a) * .07, .05, math.sin(a) * .07)); f = p + V((math.cos(a) * .13, -.01, math.sin(a) * .13))
                    e = V((-math.sin(a), 0, math.cos(a))) * .012
                    poner([p - e, p + e, m + e, m - e, f], [[0, 1, 2, 3], [3, 2, 4]], v)
            elif i in (3, 4):   # repollos
                for k in range(1 if BAJO else 3):
                    a = k * 2.1 + q
                    clase(torno([(.01, 0), (.055 - k * .012, .02 + k * .01), (.06 - k * .012, .05 + k * .015), (.02, .07 + k * .012)], (x + math.cos(a) * .008, .035, z + math.sin(a) * .008), k_(COL("71804a"), rnd.uniform(.75, 1.2)), 6), PAJA)
            elif q % 2 == 0:
                clase(torno([(.01, 0), (.05, .015), (.055, .04), (.03, .065), (.008, .07)], (x, .035, z), k_(COL("a8662c"), rnd.uniform(.8, 1.1)), 8), LISO)
    if not BAJO:
        cerco([(-1.0, -.65), (1.0, -.65), (1.0, .65), (-1.0, .65)], .25, 1)


def cerco(pts, alto, hilos):
    for a, b in zip(pts, pts[1:] + pts[:1]):
        a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1]))
        n = max(1, round((b - a).length / (.36 if not BAJO else .6)))
        for i in range(n):
            p = a.lerp(b, i / n)
            pal(p + V((0, -.12, 0)), p + V((rnd.uniform(-.02, .02), alto * rnd.uniform(.9, 1.15), rnd.uniform(-.02, .02))), .022, .018, k_(PALO, rnd.uniform(.8, 1.25)), 6)
            for k in range(hilos):
                y = alto * (.45 + .4 * k)
                pal(p + V((0, y + rnd.uniform(-.02, .02), .015)), a.lerp(b, (i + 1.06) / n) + V((0, y + rnd.uniform(-.02, .02), .015)), .014, .012, k_(PALO, rnd.uniform(.8, 1.25)), 5)


@modelo
def corral():
    cerco([(-.9, -.65), (.9, -.65), (.9, .65), (-.9, .65)], .40, 2)


for nombre, f in MODELOS.items():
    if CUALES and nombre not in CUALES:
        continue
    for BAJO in (False, True):
        rnd.seed(nombre)
        random.seed(nombre)
        f()
        guardar2(nombre)
pickle.dump(partes, open(SALIDA, "wb"))
