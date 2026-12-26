"""Las casas, la iglesia, el cabildo, el arco y la carreta (Y arriba, el frente hacia +Z).

    python herramientas/muestra/cosas.py <salida.pkl>

Las casas ocupan una casilla (0,96) y la azotea queda a 0,5 (Figuras.PISO_CASA): ahí se para la tropa, no cambiarlo.
La carreta va en las medidas de los hombres (1,06), con el pértigo hacia +Z.
"""
import sys, math, pickle, random
import bpy, bmesh
from mathutils import Vector, Matrix, Euler, noise

SALIDA = sys.argv[1]
V = Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
esc = bpy.context.scene
LIN = lambda c: (c / 255) / 12.92 if c / 255 <= .04045 else ((c / 255 + .055) / 1.055) ** 2.4
COL = lambda h, k=1.0: tuple(LIN(int(h[i:i + 2], 16)) * k for i in (0, 2, 4))
ADOBE = [COL("e9dcc0"), COL("dcc7a0"), COL("e3d2c0"), COL("d3b892")]
TEJA, LADRILLO, PUERTA, MARCO, OSCURO, HIERRO, BRONCE = COL("a4502f"), COL("8f553b"), COL("56351f"), COL("6b4022"), COL("1d1510"), COL("1d1a1c"), COL("8f6b2c")
piezas, base = [], [Matrix.Identity(4)]


def poner(vs, fs, col, suave=False):
    me = bpy.data.meshes.new("p")
    me.from_pydata([tuple(v) for v in vs], [], fs)
    o = bpy.data.objects.new("p", me)
    esc.collection.objects.link(o)
    o["col"] = col
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    for p in me.polygons:
        p.use_smooth = suave
    o.matrix_world = base[0].copy()
    piezas.append(o)
    return o


def modificar(o, tipo, **k):
    m = o.modifiers.new("m", tipo)
    for a, b in k.items():
        setattr(m, a, b)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def caja(t, en, col, giro=(0, 0, 0), bisel=0.0):
    R = Euler(giro).to_matrix()
    vs = [V(en) + R @ V((x * t[0] / 2, y * t[1] / 2, z * t[2] / 2)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    o = poner(vs, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]], col)
    return modificar(o, "BEVEL", width=bisel, segments=2) if bisel else o


def torno(perfil, en, col, lados=16, eje="y"):
    """perfil: (radio, alto). Gira alrededor del eje que pasa por en."""
    vs = []
    for r, h in perfil:
        for k in range(lados):
            a = math.tau * k / lados
            p = {"y": (r * math.sin(a), h, r * math.cos(a)), "z": (r * math.sin(a), r * math.cos(a), h), "x": (h, r * math.sin(a), r * math.cos(a))}[eje]
            vs.append(V(en) + V(p))
    fs = [[i * lados + k, i * lados + (k + 1) % lados, (i + 1) * lados + (k + 1) % lados, (i + 1) * lados + k] for i in range(len(perfil) - 1) for k in range(lados)]
    fs += [list(range(lados))[::-1], [(len(perfil) - 1) * lados + k for k in range(lados)]]
    return poner(vs, fs, col, True)


def palo(a, b, r1, r2, col, lados=7):
    a, b = V(a), V(b)
    d = (b - a).normalized()
    u = d.orthogonal().normalized(); w = d.cross(u)
    vs = [c + (u * math.cos(math.tau * k / lados) + w * math.sin(math.tau * k / lados)) * r for c, r in ((a, r1), (b, r2)) for k in range(lados)]
    return poner(vs, [[k, (k + 1) % lados, (k + 1) % lados + lados, k + lados] for k in range(lados)] + [list(range(lados))[::-1], list(range(lados, 2 * lados))], col, True)


def cortar(o, cuchillos):
    for c in cuchillos:
        modificar(o, "BOOLEAN", operation="DIFFERENCE", object=c, solver="EXACT")
        piezas.remove(c)
        bpy.data.objects.remove(c)
    return o


def hueco(x, y0, ancho, alto, z, hondo, arco=False, eje="z"):
    """Lo que se le saca a una pared: con arco, el medio punto va encima del alto."""
    vs, n = [], 12
    perfil = [(-ancho / 2, 0), (ancho / 2, 0), (ancho / 2, alto)]
    perfil += [(math.cos(math.pi * i / n) * ancho / 2, alto + math.sin(math.pi * i / n) * ancho / 2) for i in range(1, n)] if arco else []
    perfil += [(-ancho / 2, alto)]
    m = len(perfil)
    for s in (-.5, .5):
        for a, b in perfil:
            vs.append((x + a, y0 + b, z + s * hondo) if eje == "z" else (z + s * hondo, y0 + b, x + a))
    return poner(vs, [list(range(m)), list(range(m, 2 * m))[::-1]] + [[i, i + m, (i + 1) % m + m, (i + 1) % m] for i in range(m)], OSCURO)


def tejado(x0, x1, alto_z, bajo_z, alto_y, bajo_y, paso=.07, col=TEJA):
    """Un faldón de tejas de canal, de la cumbrera al alero."""
    n = max(2, round((x1 - x0) / paso))
    a, b = V((0, alto_y, alto_z)), V((0, bajo_y, bajo_z))
    d = b - a
    nor = V((0, -d.z, d.y)).normalized()
    nor = -nor if nor.y < 0 else nor
    filas = max(2, round(d.length / .16))
    random.seed(n)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + .5) / n
        r = (x1 - x0) / n * .5
        vs, fs = [], []
        for j in range(filas):
            for t, k in ((j / filas, .84), ((j + 1.0) / filas, 1.04)):
                for q in range(5):
                    g = math.pi * q / 4
                    vs.append(a + d * t + V((x - math.cos(g) * r * k, 0, 0)) + nor * (math.sin(g) * r * k * .8 + .004 + .006 * (k > 1)))
            e = j * 10
            fs += [[e + q, e + q + 1, e + q + 6, e + q + 5] for q in range(4)]
        poner(vs, fs, tuple(c * random.uniform(.78, 1.12) for c in col))
    # la tabla de abajo
    e = nor * .012
    vs = [V((x, 0, 0)) + p + s for x in (x0, x1) for p in (a, b) for s in (V(), -e * 2)]
    poner(vs, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]], tuple(c * .55 for c in col))


def gastar(o, cuanto=.006, corte=.17):
    """El adobe no queda a escuadra: la pared ondula un poco."""
    bm = bmesh.new(); bm.from_mesh(o.data)
    for eje in range(3):
        lo, hi = min(v.co[eje] for v in bm.verts), max(v.co[eje] for v in bm.verts)
        n = int((hi - lo) / corte)
        for i in range(1, n + 1):
            no = [0, 0, 0]; no[eje] = 1; co = [0, 0, 0]; co[eje] = lo + (hi - lo) * i / (n + 1)
            bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=co, plane_no=no)
    for v in bm.verts:
        p = v.co
        v.co = p + V((noise.noise(p * 3 + V((5, 0, 0))), noise.noise(p * 4) * .25, noise.noise(p * 3 + V((0, 0, 9))))) * cuanto
    bm.to_mesh(o.data); bm.free()
    return o


def puerta(x, z, ancho, alto, col=PUERTA, arco=False):
    """Dos hojas de tablero metidas en la pared, con marco, dintel y clavos."""
    m = ancho * .09
    for s in (-1, 1):
        caja((ancho / 2 - .004, alto, .014), (x + s * ancho / 4, alto / 2, z), col)
        for h in (.26, .70):
            caja((ancho / 2 * .62, alto * .30, .012), (x + s * ancho / 4, alto * h, z + .006), tuple(c * .78 for c in col), bisel=.004)
        if not arco:
            caja((m, alto + m, .03), (x + s * (ancho / 2 - m * .3), (alto + m) / 2, z + .014), MARCO)
    torno([(.0, .0), (.011, .0), (.011, .006), (.002, .012)], (x + ancho * .06, alto * .47, z + .008), HIERRO, 7, "z")


def ventana(x, y, z, ancho, alto):
    """Postigos en el hueco y la reja de hierro volada."""
    for s in (-1, 1):
        caja((ancho / 2 - .003, alto, .01), (x + s * ancho / 4, y + alto / 2, z - .03), COL("4a3a2a"))
        caja((ancho * .32, alto * .34, .008), (x + s * ancho / 4, y + alto * .72, z - .025), COL("2b1f16"))
        caja((ancho * .32, alto * .34, .008), (x + s * ancho / 4, y + alto * .27, z - .025), COL("2b1f16"))
    caja((ancho * 1.22, .022, .05), (x, y - .012, z + .012), COL("cdbb98"), bisel=.005)
    for k in range(5):
        xx = x - ancho * .46 + ancho * .92 * k / 4
        palo((xx, y - .005, z + .022), (xx, y + alto + .004, z + .022), .0036, .0036, HIERRO, 5)
    for h in (.06, .5, .94):
        caja((ancho * .98, .007, .007), (x, y + alto * h, z + .022), HIERRO)


def guardar(nombre):
    a = ([], [], [], [], [])
    for o in piezas:
        me = o.data
        if any(p.use_smooth for p in me.polygons) or True:
            me.shade_smooth() if False else None
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=.75)
        me.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
        me.calc_loop_triangles()
        nl = me.corner_normals
        hechos, col = {}, V(o["col"])
        for t in me.loop_triangles:
            tri = []
            for l, i in zip(t.loops, t.vertices):
                n = nl[l].vector
                clave = (i, round(n.x, 2), round(n.y, 2), round(n.z, 2))
                if clave not in hechos:
                    p = me.vertices[i].co
                    hechos[clave] = len(a[0])
                    k = col * (.90 + .16 * noise.noise(p * 6) + .06 * noise.noise(p * 29))
                    a[0].append(tuple(p)); a[1].append(tuple(n)); a[2].append((*k, 0)); a[3].append((0, 0, 0, 0))
                tri.append(hechos[clave])
            a[4].extend((tri[0], tri[2], tri[1]))
    for o in list(piezas):
        bpy.data.objects.remove(o)
    piezas.clear()
    partes[(nombre + "_mate", False)] = a
    print("partes:", nombre, len(a[4]) // 3)


partes = {}
GIRO = [Matrix.Rotation(i * math.pi / 2, 4, "Y") for i in range(4)]

# ---------- las casas ----------
for v in range(4):
    c = ADOBE[v]
    pared = caja((.955, .607, .955), (0, .3035, 0), c, bisel=.016)
    cortes = [hueco(0, .503, .85, .3, 0, .85)]
    caras = []
    for i in range(4):
        base[0] = GIRO[i]
        if i == v:
            caras.append(("puerta", -.17, .235, .36)); caras_ = [("p", -.17, 0, .225, .355), ("v", .225, .19, .15, .19)]
        elif (i + v) % 3 == 0:
            caras_ = [("v", 0, .19, .17, .19)]
        else:
            caras_ = [("v", -.22, .19, .14, .18), ("v", .22, .19, .14, .18)]
        for q, x, y, an, al in caras_:
            h = hueco(x, y - (.01 if q == "p" else 0), an, al + (.01 if q == "p" else 0), .4775, .11)
            h.data.transform(GIRO[i]); h.matrix_world = Matrix.Identity(4)
            cortes.append(h)
        caras.append((i, caras_))
    base[0] = Matrix.Identity(4)
    cortar(pared, cortes)
    gastar(pared, .009)
    caja((.86, .012, .86), (0, .5, 0), LADRILLO)
    for i, caras_ in [x for x in caras if isinstance(x[0], int)]:
        base[0] = GIRO[i]
        caja((.965, .024, .03), (0, .467, .476), tuple(k * 1.05 for k in c), bisel=.007)      # la moldura
        caja((.95, .026, .066), (0, .611, .449), tuple(k * .92 for k in c), bisel=.008)         # el remate del pretil
        caja((.965, .062, .012), (0, .031, .478), tuple(k * .5 for k in c), bisel=.004)         # el zócalo
        for x in (-.33, .02, .34):
            palo((x, .435, .45), (x, .432, .525), .014, .012, MARCO, 7)
        palo((.17, .515, .44), (.17, .500, .545), .015, .012, TEJA, 7)                           # el caño del agua
        for q, x, y, an, al in caras_:
            if q == "p":
                puerta(x, .44, an, al)
                caja((an * 1.42, .034, .05), (x, al + .017, .470), MARCO, bisel=.005)
                caja((an * 1.1, .022, .05), (x, .011, .487), COL("9c8c74"), bisel=.006)
                tejado(x - an * .78, x + an * .78, .47, .545, al + .085, al + .052, .045)
            else:
                ventana(x, y, .4775, an, al)
                caja((an * 1.25, .020, .03), (x, y + al + .012, .476), MARCO)
    base[0] = Matrix.Identity(4)
    guardar("casa%d" % v)

# ---------- la iglesia ----------
c = COL("efe5cf")
nave = caja((.955, .607, .955), (0, .3035, 0), c, bisel=.014)
cortes = [hueco(0, .503, .85, .3, 0, .85)]
for i in range(4):
    base[0] = GIRO[i]
    h = hueco(0, -.01, .22, .27, .4775, .12, True); h.data.transform(GIRO[i]); h.matrix_world = Matrix.Identity(4)
    cortes.append(h)
base[0] = Matrix.Identity(4)
gastar(cortar(nave, cortes), .006)
caja((.86, .012, .86), (0, .5, 0), LADRILLO)
for i in range(4):
    base[0] = GIRO[i]
    puerta(0, .425, .22, .27, arco=True)
    o = hueco(0, .27, .212, .0, .428, .012, True); o["col"] = tuple(k * .8 for k in PUERTA)
    caja((.965, .024, .034), (0, .467, .476), c, bisel=.007)
    caja((.95, .026, .066), (0, .611, .449), tuple(k * .92 for k in c), bisel=.008)
    caja((.965, .062, .012), (0, .031, .478), tuple(k * .55 for k in c), bisel=.004)
    for s in (-1, 1):   # pilastras a los lados de la puerta
        caja((.045, .40, .03), (s * .165, .20, .482), c, bisel=.005)
        caja((.062, .024, .042), (s * .165, .405, .484), tuple(k * .9 for k in c), bisel=.005)
        caja((.06, .04, .04), (s * .165, .02, .484), tuple(k * .8 for k in c), bisel=.005)
    # la moldura del arco
    n = 14
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
        palo((math.cos(a0) * .125, .27 + math.sin(a0) * .125, .478), (math.cos(a1) * .125, .27 + math.sin(a1) * .125, .478), .010, .010, tuple(k_ * .92 for k_ in c), 6)
    torno([(.0, .0), (.034, .0), (.034, .012), (.024, .012), (.0, .013)], (0, .435, .474), tuple(k * .9 for k in c), 14, "z")
base[0] = Matrix.Identity(4)
for x in (-.36, .36):
    o = (x, 0, -.36)
    torre = caja((.25, 1.2, .25), (x, .6, -.36), c, bisel=.008)
    caja((.27, .03, .27), (x, .86, -.36), tuple(k * .92 for k in c), bisel=.008)
    caja((.30, .035, .30), (x, 1.155, -.36), tuple(k * .88 for k in c), bisel=.010)
    camp = caja((.235, .27, .235), (x, 1.295, -.36), c, bisel=.006)
    cortar(camp, [hueco(x, 1.185, .115, .11, -.36, .4, True), hueco(-.36, 1.185, .115, .11, x, .4, True, "x")])
    for s in (-1, 1):
        for q in (-1, 1):
            palo((x + s * .115, 1.17, -.36 + q * .115), (x + s * .115, 1.42, -.36 + q * .115), .014, .012, tuple(k * .95 for k in c), 8)
    torno([(.002, .10), (.022, .098), (.034, .08), (.038, .045), (.050, .008), (.056, .0), (.048, .0)], (x, 1.235, -.36), BRONCE, 12)
    palo((x - .11, 1.345, -.36), (x + .11, 1.345, -.36), .009, .009, MARCO, 6)
    caja((.29, .035, .29), (x, 1.435, -.36), tuple(k * .88 for k in c), bisel=.010)
    torno([(.120, .0), (.124, .02), (.116, .062), (.092, .108), (.055, .142), (.022, .158), (.024, .175), (.012, .19), (.002, .20)], (x, 1.45, -.36), TEJA, 16)
    for k in range(8):   # las nervaduras de la cúpula
        a = math.tau * (k + .5) / 8
        pts = [(math.sin(a) * r, h, math.cos(a) * r) for r, h in ((.124, .02), (.116, .062), (.092, .108), (.055, .142), (.022, .158))]
        for p, q in zip(pts, pts[1:]):
            palo(V(o) + V((0, 1.45, 0)) + V(p), V(o) + V((0, 1.45, 0)) + V(q), .005, .005, COL("c98a62"), 4)
    for a_, b_ in (((0, 1.64, 0), (0, 1.80, 0)), ((-.04, 1.745, 0), (.04, 1.745, 0))):
        palo(V(o) + V(a_), V(o) + V(b_), .006, .006, HIERRO, 5)
    for i, (h, w, a) in enumerate(((.62, .07, .13), (.96, .06, .09))):   # ventanitas de la torre
        caja((w, a, .01), (x, h, -.36 + .1235), OSCURO)
        caja((w * 1.5, .016, .03), (x, h - a / 2 - .008, -.36 + .13), tuple(k * .85 for k in c), bisel=.004)
        caja((w * 1.5, .016, .03), (x, h + a / 2 + .008, -.36 + .13), tuple(k * .85 for k in c), bisel=.004)
guardar("campanario")

# ---------- el cabildo ----------
c = COL("dccfb0")
claro, sombra = tuple(k * 1.08 for k in c), tuple(k * .84 for k in c)
fondo = caja((5, 2.3, .9), (0, 1.15, -.65), c)
cortes = []
for piso in range(2):
    for i in range(9):
        if i % 2 == 0 or i == 4 and piso == 0:
            cortes.append(hueco(-2.24 + i * .56, piso * 1.2 - (.01 if not piso else -.02), .26, .62, -.2, .14))
        else:
            cortes.append(hueco(-2.24 + i * .56, piso * 1.2 + .26, .22, .36, -.2, .14))
cortar(fondo, cortes)
for piso in range(2):
    y = piso * 1.2
    for i in range(9):
        x = -2.24 + i * .56
        base[0] = Matrix.Translation((x, y + (.01 if piso else 0), -.255))
        if i % 2 == 0:
            puerta(0, 0, .26, .61, PUERTA)
        else:
            base[0] = Matrix.Translation((x, y, -.2))
            ventana(0, .26, 0, .22, .36)
        base[0] = Matrix.Identity(4)
    # la galería: una pared con nueve arcos de verdad
    gal = caja((5.12, 1.14, .16), (0, y + .57, .30), c, bisel=.01)
    cortar(gal, [hueco(-2.24 + i * .56, y - .05, .41, .75, .30, .4, True) for i in range(9)])
    for i in range(10):
        x = -2.52 + i * .56
        caja((.19, .035, .20), (x, y + .70, .30), claro, bisel=.008)
        caja((.18, .09, .19), (x, y + .045, .30), sombra, bisel=.008)
    for i in range(9):
        x = -2.24 + i * .56
        for k in range(12):
            a0, a1 = math.pi * k / 12, math.pi * (k + 1) / 12
            palo((x + math.cos(a0) * .225, y + .70 + math.sin(a0) * .225, .385), (x + math.cos(a1) * .225, y + .70 + math.sin(a1) * .225, .385), .012, .012, claro, 5)
    caja((5.12, .02, .56), (0, y + .01, .0), COL("9a6a4a"))
    caja((5.2, .055, .24), (0, y + 1.165, .30), sombra, bisel=.014)
    caja((5.16, .03, .20), (0, y + 1.115, .30), claro, bisel=.008)
for i in range(9):   # el balcón
    x0 = -2.24 + i * .56 - .2
    for k in range(6):
        torno([(.010, 0), (.010, .04), (.018, .08), (.010, .13), (.013, .20), (.010, .26)], (x0 + .04 + k * .064, 1.215, .33), MARCO, 6)
    caja((.42, .028, .05), (x0 + .2, 1.49, .33), MARCO, bisel=.006)
tejado(-2.62, 2.62, -.75, .48, 2.66, 2.32, .085)
tejado(-2.62, 2.62, -.75, -1.18, 2.66, 2.50, .085)
palo((-2.63, 2.675, -.75), (2.63, 2.675, -.75), .04, .04, tuple(k * .8 for k in TEJA), 8)
for s in (-1, 1):
    poner([(s * 2.5, 2.28, -1.1), (s * 2.5, 2.28, .3), (s * 2.5, 2.36, .3), (s * 2.5, 2.64, -.75), (s * 2.5, 2.48, -1.1), (s * 2.42, 2.28, -1.1), (s * 2.42, 2.28, .3), (s * 2.42, 2.36, .3), (s * 2.42, 2.64, -.75), (s * 2.42, 2.48, -1.1)],
          [[0, 1, 2, 3, 4], [5, 9, 8, 7, 6]] + [[i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5] for i in range(5)], c)
z = -.45
caja((.95, 1.55, .95), (0, 3.05, z), c, bisel=.012)
for h, w in ((2.88, 1.0), (3.80, 1.12)):
    caja((w, .06, w), (0, h, z), sombra, bisel=.016)
    caja((w - .05, .04, w - .05), (0, h - .05, z), claro, bisel=.01)
for s in (-1, 1):
    caja((.10, .86, .05), (s * .42, 3.34, z + .475), claro, bisel=.008)
torno([(.285, 0), (.285, .02), (.255, .03), (.25, .015), (.0, .015)], (0, 3.33, z + .475), BRONCE, 26, "z")
torno([(.248, 0), (.248, .018), (.0, .019)], (0, 3.33, z + .475), COL("efe9da"), 26, "z")
for k in range(12):
    a = math.tau * k / 12
    caja((.012, .04 if k % 3 else .055, .004), (math.sin(a) * .205, 3.33 + math.cos(a) * .205, z + .496), HIERRO, (0, 0, -a))
palo((0, 3.33, z + .498), (0, 3.50, z + .498), .010, .005, HIERRO, 5)
palo((0, 3.33, z + .498), (.10, 3.28, z + .498), .012, .006, HIERRO, 5)
camp = caja((.86, .56, .86), (0, 4.10, z), c, bisel=.01)
cortar(camp, [hueco(0, 3.84, .42, .22, z, 1.4, True), hueco(z, 3.84, .42, .22, 0, 1.4, True, "x")])
torno([(.01, .28), (.06, .275), (.10, .23), (.11, .12), (.14, .03), (.17, .0), (.15, .0)], (0, 3.94, z), BRONCE, 16)
palo((-.42, 4.24, z), (.42, 4.24, z), .025, .025, MARCO, 7)
caja((1.02, .07, 1.02), (0, 4.40, z), sombra, bisel=.018)
torno([(.45, .0), (.46, .06), (.43, .19), (.34, .32), (.20, .41), (.09, .45), (.09, .50), (.05, .54), (.005, .58)], (0, 4.43, z), TEJA, 24)
for k in range(8):
    a = math.tau * (k + .5) / 8
    pts = [V((math.sin(a) * r, h + 4.43, math.cos(a) * r + z)) for r, h in ((.462, .06), (.432, .19), (.342, .32), (.202, .41), (.09, .45))]
    for p, q in zip(pts, pts[1:]):
        palo(p, q, .014, .014, COL("c98a62"), 5)
for sx in (-1, 1):
    for sz in (-1, 1):
        torno([(.045, 0), (.03, .03), (.045, .09), (.012, .17), (.002, .20)], (sx * .45, 4.435, z + sz * .45), claro, 9)
palo((0, 4.98, z), (0, 5.36, z), .014, .008, HIERRO, 6)
palo((-.09, 5.22, z), (.09, 5.22, z), .009, .009, HIERRO, 5)
guardar("cabildo")

# ---------- el arco ----------
c = COL("d8caaa")
claro, sombra = tuple(k * 1.08 for k in c), tuple(k * .84 for k in c)
o = caja((2.42, 2.77, .46), (0, 1.385, 0), c, bisel=.014)
cortar(o, [hueco(0, -.1, 1.52, 1.85, 0, 1.2, True)])
gastar(o, .012, .4)
for s in (-1, 1):
    for f in (-1, 1):
        caja((.24, 1.60, .05), (s * .985, .95, f * .245), claro, bisel=.01)
    caja((.52, .07, .60), (s * .985, 1.77, 0), sombra, bisel=.016)
    caja((.50, .22, .58), (s * .985, .11, 0), sombra, bisel=.016)
    torno([(.07, 0), (.045, .04), (.075, .13), (.02, .25), (.003, .30)], (s * 1.05, 2.97, 0), claro, 10)
for f in (-1, 1):
    for k in range(18):
        a0, a1 = math.pi * k / 18, math.pi * (k + 1) / 18
        palo((math.cos(a0) * .80, 1.75 + math.sin(a0) * .80, f * .235), (math.cos(a1) * .80, 1.75 + math.sin(a1) * .80, f * .235), .034, .034, claro, 6)
    caja((.17, .24, .06), (0, 2.56, f * .235), claro, (0, 0, 0), .012)
caja((2.62, .08, .62), (0, 2.80, 0), sombra, bisel=.018)
tejado(-1.32, 1.32, 0, .34, 2.98, 2.85, .075)
tejado(-1.32, 1.32, 0, -.34, 2.98, 2.85, .075)
palo((-1.33, 2.99, 0), (1.33, 2.99, 0), .034, .034, tuple(k * .8 for k in TEJA), 8)
guardar("arco")

# ---------- la carreta ----------
m, vieja = COL("6b4022"), COL("83603c")
R, EJE = .53, .47
for s in (-1, 1):
    x = s * EJE
    n = 24
    for r0, r1, w, col in ((R - .075, R - .012, .062, m), (R - .014, R, .05, COL("3a332c"))):
        vs = []
        for k in range(n):
            a = math.tau * k / n
            for r in (r0, r1):
                for q in (-.5, .5):
                    vs.append((x + q * w, R + math.sin(a) * r, math.cos(a) * r))
        fs = []
        for k in range(n):
            e, g = k * 4, (k + 1) % n * 4
            fs += [[e, g, g + 1, e + 1], [e + 2, e + 3, g + 3, g + 2], [e, e + 2, g + 2, g], [e + 1, g + 1, g + 3, e + 3]]
        poner(vs, fs, col, True)
    for k in range(10):
        a = math.tau * k / 10
        palo((x, R + math.sin(a) * .06, math.cos(a) * .06), (x, R + math.sin(a) * (R - .06), math.cos(a) * (R - .06)), .024, .017, vieja, 6)
    torno([(.05, -.10), (.075, -.09), (.095, -.03), (.095, .03), (.075, .09), (.05, .10)], (x, R, 0), m, 12, "x")
    torno([(.03, -.02), (.03, .02)], (x + s * .11, R, 0), COL("3a332c"), 8, "x")
palo((-.60, R, 0), (.60, R, 0), .032, .032, m, 8)
random.seed(8)
for s in (-1, 1):
    caja((.05, .07, 1.95), (s * .24, .635, -.05), m, bisel=.008)
for i in range(13):
    caja((.62, .025, .135), (0, .682 + random.uniform(-.003, .003), -.93 + i * .148), tuple(k * random.uniform(.75, 1.1) for k in vieja), (0, random.uniform(-.02, .02), 0))
for s in (-1, 1):   # las barandas de caña, con sus estacas
    for i in range(5):
        palo((s * .305, .66, -.90 + i * .43), (s * .325, 1.12, -.90 + i * .43), .018, .014, m, 6)
    for k in range(9):
        palo((s * .312, .72 + k * .043, -.96), (s * .312, .72 + k * .043 + random.uniform(-.008, .008), .86), .016, .013, tuple(q * random.uniform(.75, 1.1) for q in COL("a48a58")), 5)
# el toldo de cuero sobre arcos de mimbre
filas, lados = 12, 12
vs, fs = [], []
for j in range(filas + 1):
    z = -1.06 + 2.0 * j / filas
    for k in range(lados + 1):
        a = math.pi * k / lados
        hunde = .016 * (1 - abs(math.cos(j * math.pi / 2))) + .012 * noise.noise(V((k * .6, j * .7, 2)))
        vs.append((math.cos(a) * (.365 - hunde), 1.09 + math.sin(a) * (.44 - hunde), z))
for j in range(filas):
    for k in range(lados):
        e = j * (lados + 1) + k
        fs.append([e, e + 1, e + lados + 2, e + lados + 1])
o = poner(vs, fs, COL("a58a62"), True)
modificar(o, "SOLIDIFY", thickness=.016)
for z in (-1.04, -.40, .27, .92):
    pts = [(math.cos(math.pi * k / 10) * .345, 1.09 + math.sin(math.pi * k / 10) * .415, z) for k in range(11)]
    for p, q in zip(pts, pts[1:]):
        palo(p, q, .014, .014, m, 5)
for p, e, col in (((-.12, .82, -.55), (.17, .12, .24), "9a8358"), ((.13, .84, -.45), (.16, .14, .22), "8a744c"), ((.0, .81, .15), (.22, .11, .20), "a08a60"), ((-.10, .98, -.30), (.16, .09, .21), "92794f")):
    o = torno([(.02, -1), (.62, -.85), (.95, -.35), (1, .1), (.8, .7), (.3, .98), (.02, 1)], (0, 0, 0), COL(col), 10, "z")
    for v in o.data.vertices:
        v.co = V((v.co.x * e[0], v.co.y * e[1], v.co.z * e[2])) + V(p)
palo((0, .60, -.20), (0, .60, .95), .042, .042, m, 8)
palo((0, .60, .95), (0, .845, 2.55), .042, .030, m, 8)
palo((0, .56, .98), (0, 0, 1.02), .026, .022, m, 6)     # el muchacho, que la sostiene al desatar
guardar("carreta")
caja((1.02, .05, .06), (0, .895, 2.48), m, bisel=.012)
for s in (-1, 1):
    torno([(.040, -.04), (.048, 0), (.040, .04)], (s * .30, .90, 2.48), COL("b49a68"), 9, "x")
    torno([(.040, -.012), (.040, .012)], (s * .39, .90, 2.48), COL("b49a68"), 9, "x")
guardar("yugo")

# ---------- las barricadas ----------
def barril(p, r, h, acostado=False):
    col = COL("9a7048")
    e = "x" if acostado else "y"
    torno([(r * .82, 0), (r * .94, h * .22), (r, h * .5), (r * .94, h * .78), (r * .82, h), (r * .74, h), (r * .74, h * .96)], p, col, 14, e)
    for t in (.10, .32, .68, .90):
        rr = r * (.82 + .18 * math.sin(math.pi * t)) * 1.035
        torno([(rr, h * t - .008), (rr, h * t + .008)], p, HIERRO, 14, e)


def bolsa(p, t, giro):
    o = torno([(.02, -1), (.45, -.95), (.80, -.70), (.97, -.25), (1, .15), (.90, .6), (.62, .9), (.30, .97), (.02, 1)], (0, 0, 0), tuple(k * random.uniform(.75, 1.1) for k in COL("b8a47c")), 11, "x")
    R = Euler((0, giro, 0)).to_matrix()
    for v in o.data.vertices:
        q = V((v.co.x * t[0], v.co.y * t[1], v.co.z * t[2]))
        q.y *= .75 if q.y < 0 else 1
        q += V((0, noise.noise(q * 9 + V(p) * 5) * .02, 0))
        v.co = R @ q + V(p)


for v in range(3):
    random.seed(90 + v)
    lado = -1 if v % 2 else 1
    # tablones clavados en punta, cada uno a su altura
    x = -.44
    while x < .44:
        w = random.uniform(.055, .095)
        alto = random.uniform(.26, .43)
        caja((w, alto, .022), (x + w / 2, alto / 2 - .01, random.uniform(-.005, .03)), tuple(k * random.uniform(.65, 1.15) for k in COL("a07a50")), (random.uniform(-.16, .10), random.uniform(-.06, .06), random.uniform(-.10, .10)), .004)
        x += w + random.uniform(-.004, .018)
    palo((-.47, .17, .055), (.47, .25, .05), .021, .017, COL("7d5a3a"), 8)
    palo((-.45, .31, -.03), (.46, .24, -.035), .018, .016, COL("7d5a3a"), 8)
    for k in range(3):   # los puntales de atrás
        xx = -.32 + k * .32
        palo((xx, .0, -.24), (xx + random.uniform(-.04, .04), .29, -.03), .017, .014, COL("866440"), 7)
    # una rueda de carreta apoyada
    c0, R = V((lado * .24, .205, .135)), Euler((-.28, .12 * lado, 0)).to_matrix()
    n = 20
    vs = [c0 + R @ V((math.cos(math.tau * k / n) * r, math.sin(math.tau * k / n) * r, q)) for k in range(n) for r in (.165, .205) for q in (-.014, .014)]
    fs = []
    for k in range(n):
        e, g = k * 4, (k + 1) % n * 4
        fs += [[e, g, g + 1, e + 1], [e + 2, e + 3, g + 3, g + 2], [e, e + 2, g + 2, g], [e + 1, g + 1, g + 3, e + 3]]
    poner(vs, fs, COL("7d5a3a"), True)
    for k in range(10):
        d = R @ V((math.cos(math.tau * k / 10), math.sin(math.tau * k / 10), 0))
        palo(c0 + d * .025, c0 + d * .172, .010, .007, COL("a07a50"), 6)
    palo(c0 - R @ V((0, 0, .035)), c0 + R @ V((0, 0, .04)), .034, .026, COL("7d5a3a"), 10)
    # barriles y bolsas
    barril((-lado * .30, 0, .15), .082, .25)
    if v != 1:
        barril((-lado * .12, 0, .19), .074, .22)
    else:
        barril((-lado * .24, .07, .235), .07, .21, True)
    for fila, (cuantas, y) in enumerate(((6, .045), (5, .115), (3, .185))):
        for i in range(cuantas):
            bolsa(((i - (cuantas - 1) / 2) * .150 + random.uniform(-.012, .012), y, -.14 + random.uniform(-.015, .015) - .01 * fila), (.088, .046, .062), random.uniform(-.18, .18))
    guardar("barricada%d" % v)

# ---------- el sombrero de los pobladores ----------
o = torno([(.050, .006), (.074, .008), (.110, .002), (.145, .010), (.158, .020), (.156, .025), (.142, .017), (.108, .010), (.078, .018), (.070, .062), (.066, .092), (.052, .108), (.028, .104), (.002, .098)], (0, 0, 0), COL("54402e"), 22)
for q in o.data.vertices:   # el ala, vencida adelante y atrás
    k = max(0, (V((q.co.x, 0, q.co.z)).length - .08) / .08)
    q.co.y += k * k * .022 * (abs(q.co.x) - abs(q.co.z)) / .158
torno([(.0785, .016), (.0795, .019), (.0775, .036), (.0745, .036)], (0, 0, 0), COL("a8863e"), 22)
guardar("sombrero")
pickle.dump(partes, open(SALIDA, "wb"))
