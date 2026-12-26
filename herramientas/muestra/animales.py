"""Vaca, buey, mula y llama, en las medidas de los soldados del juego (un hombre mide 1,06). Miran a +Z, con Y arriba.

    python herramientas/muestra/animales.py <salida.pkl> <vaca|buey|mula|llama>

El cuerpo son caños que se funden en una sola piel; las astas, los cascos, las orejas y la carga van aparte.
"""
import sys, math, pickle, random
import bpy, bmesh
from mathutils import Vector, noise

SALIDA, CUAL = sys.argv[1], sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
esc = bpy.context.scene
random.seed(CUAL)
V = Vector


def suave(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def curva(pts, pasos=5):
    """Pasa suave por los puntos: cada uno es (posición, radio al costado, radio de alto)."""
    r = []
    for i in range(len(pts) - 1):
        p = [pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]]
        p = [(*q[0], q[1], q[2]) for q in p]
        for k in range(pasos):
            t = k / pasos
            r.append([.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p)])
    r.append([*pts[-1][0], pts[-1][1], pts[-1][2]])
    return [(V(q[:3]), max(.002, q[3]), max(.002, q[4])) for q in r]


def cano(pts, lados=14, pasos=5):
    """Caño cerrado. pts: ((x, y, z), radio al costado, radio en la otra dirección)."""
    vs, fs = [], []
    an = curva(pts, pasos)
    for i, (c, rx, ry) in enumerate(an):
        d = (an[min(i + 1, len(an) - 1)][0] - an[max(i - 1, 0)][0]).normalized()
        lado = V((1, 0, 0)) - d * d.x
        lado = lado.normalized() if lado.length > .1 else V((0, 0, 1))
        otro = d.cross(lado)
        for k in range(lados):
            a = math.tau * k / lados
            vs.append(c + lado * math.cos(a) * rx + otro * math.sin(a) * ry)
    n = len(an)
    for i in range(n - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    fs += [list(range(lados))[::-1], [(n - 1) * lados + k for k in range(lados)]]
    return vs, fs


def objeto(nombre, piezas):
    vs, fs = [], []
    for v, f in piezas:
        fs += [[i + len(vs) for i in c] for c in f]
        vs += v
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    o = bpy.data.objects.new(nombre, me)
    esc.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    for p in me.polygons:
        p.use_smooth = True
    return o


def modificar(o, tipo, **k):
    m = o.modifiers.new("m", tipo)
    for a, b in k.items():
        setattr(m, a, b)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)


def dos(f):  # los dos costados
    return [f(-1), f(1)]


piel, duro = [], []      # duro: (piezas, color)
COL = lambda h: tuple(((c / 255) / 12.92 if c / 255 <= .04045 else ((c / 255 + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) for i in (0, 2, 4)))
CASCO, ASTA, NEGRO = COL("2a221c"), COL("cfc3a2"), COL("14100e")

if CUAL in ("vaca", "buey"):
    b = CUAL == "buey"
    g = 1.06 if b else 1.0
    piel += [cano([((0, .70, -.66), .03, .04), ((0, .68, -.62), .12, .11), ((0, .645, -.50), .17, .175), ((0, .60, -.28), .195, .20), ((0, .575, -.02), .215 * g, .215), ((0, .59, .20), .195 * g, .205 * g),
                   ((0, .63, .36), .15 * g, .185 * g), ((0, .66, .50), .10 * g, .15), ((0, .73, .64), .075, .105), ((0, .78, .74), .06, .07)], 18)]
    piel += [cano([((0, .845, .69), .045, .04), ((0, .83, .74), .082, .072), ((0, .775, .80), .078, .078), ((0, .70, .865), .056, .062), ((0, .635, .915), .05, .05), ((0, .60, .935), .046, .036), ((0, .585, .94), .02, .02)], 14)]
    piel += dos(lambda s: cano([((s * .10, .60, .27), .07, .12), ((s * .125, .46, .29), .058, .075), ((s * .122, .32, .295), .038, .044), ((s * .12, .27, .30), .038, .042), ((s * .12, .16, .295), .025, .028), ((s * .12, .075, .30), .031, .034), ((s * .12, .045, .315), .034, .042)], 10))
    piel += dos(lambda s: cano([((s * .105, .62, -.47), .085, .15), ((s * .135, .47, -.46), .065, .115), ((s * .135, .345, -.505), .036, .062), ((s * .13, .28, -.545), .032, .046), ((s * .13, .16, -.525), .026, .031), ((s * .13, .075, -.50), .032, .034), ((s * .13, .045, -.485), .035, .042)], 10))
    piel += [cano([((0, .50, .40), .022, .06), ((0, .485, .50), .018, .07), ((0, .56, .62), .016, .05)], 8)]   # papada
    piel += [cano([((0, .775, .30), .03, .03), ((0, .755 + .02 * b, .22), .07, .05), ((0, .74, .05), .05, .03)], 10)]    # la cruz
    if not b:
        piel += [cano([((0, .43, -.38), .05, .05), ((0, .37, -.33), .075, .055), ((0, .40, -.22), .04, .04)], 10)]
        piel += [cano([((s * .035, .37, z), .012, .012), ((s * .038, .325, z), .009, .009)], 6) for s in (-1, 1) for z in (-.36, -.29)]
    orejas = dos(lambda s: cano([((s * .07, .825, .735), .012, .02), ((s * .125, .82, .72), .012, .036), ((s * .175, .795, .705), .006, .014)], 8))
    largo = 1.35 if b else .8
    duro += [(dos(lambda s: cano([((s * .05, .862, .725), .024, .024), ((s * .115 * largo, .885, .725), .021, .021), ((s * .175 * largo, .915 + .02 * b, .765), .014, .014), ((s * .185 * largo, .985 + .05 * b, .80), .003, .003)], 9, 6)), ASTA)]
    cola = [cano([((0, .775, -.64), .02, .02), ((0, .72, -.705), .016, .016), ((0, .52, -.715), .011, .011), ((0, .36, -.70), .010, .010)], 7)]
    borla = [cano([((0, .37, -.70), .012, .012), ((0, .30, -.705), .026, .026), ((0, .20, -.70), .004, .004)], 8)]
    cascos = [cano([((s * x, .058, z), .036, .045), ((s * x, .02, z + .008), .041, .052), ((s * x, 0, z + .01), .042, .054)], 10, 2) for s in (-1, 1) for x, z in ((.12, .315), (.13, -.485))]
    ojos = dos(lambda s: cano([((s * .066, .785, .80), .012, .014), ((s * .08, .785, .803), .010, .012), ((s * .084, .785, .804), .003, .003)], 7, 2))
    base = COL("a08a68") if b else COL("7a4a30")
    blanco = COL("b7aa92")
    def color(p):
        n = noise.noise(V((p.x * 2.1, p.y * 2.6, p.z * 2.3)) + V((3.7, 1, 5) if not b else (0, 0, 0)))
        c = V(base)
        c = c * (.72 + .45 * suave(.2, .75, p.y))
        if not b:   # overa: manchas blancas en la panza, la cruz y la frente
            m = suave(.06, .10, n + .30 * suave(.55, .36, p.y) - .1 * suave(.35, .6, p.z)) if p.z < .62 else suave(.035, .02, abs(p.x)) * suave(.68, .72, p.y)
            c = c.lerp(V(blanco), m)
        else:       # hosco: más oscuro el cuello y las patas
            c = c * (1 - .5 * suave(.2, .55, p.z) * suave(.95, .7, p.y))
        hocico = suave(.655, .62, p.y) * suave(.84, .88, p.z)
        c = c.lerp(V(COL("3a2a22")), hocico)
        c = c.lerp(V(COL("9a6f5c")), suave(.42, .38, p.y) * suave(.09, .06, abs(p.x)) * (not b) * (p.z < -.15) * (p.z > -.45))
        return c
elif CUAL == "mula":
    piel += [cano([((0, .72, -.56), .04, .05), ((0, .70, -.51), .12, .12), ((0, .665, -.40), .155, .165), ((0, .64, -.20), .16, .165), ((0, .625, .02), .17, .17), ((0, .64, .20), .155, .175), ((0, .68, .33), .115, .16), ((0, .76, .43), .075, .125), ((0, .87, .53), .056, .095), ((0, .965, .60), .048, .07)], 18)]
    piel += [cano([((0, 1.01, .575), .035, .035), ((0, .995, .62), .062, .06), ((0, .94, .69), .06, .072), ((0, .86, .765), .044, .054), ((0, .79, .825), .04, .044), ((0, .755, .845), .036, .032), ((0, .745, .85), .015, .015)], 14)]
    piel += dos(lambda s: cano([((s * .085, .64, .25), .06, .11), ((s * .10, .48, .27), .045, .062), ((s * .10, .335, .275), .031, .036), ((s * .10, .29, .28), .031, .034), ((s * .10, .17, .275), .020, .023), ((s * .10, .08, .28), .026, .028), ((s * .10, .045, .295), .026, .032)], 10))
    piel += dos(lambda s: cano([((s * .09, .66, -.40), .075, .14), ((s * .11, .50, -.40), .055, .095), ((s * .11, .37, -.445), .030, .052), ((s * .105, .305, -.48), .027, .038), ((s * .105, .17, -.465), .021, .025), ((s * .105, .08, -.445), .026, .029), ((s * .105, .045, -.43), .026, .032)], 10))
    orejas = dos(lambda s: cano([((s * .035, 1.02, .60), .012, .014), ((s * .055, 1.10, .585), .013, .028), ((s * .068, 1.18, .585), .010, .020), ((s * .07, 1.235, .595), .002, .003)], 8))
    cola = [cano([((0, .80, -.545), .018, .018), ((0, .73, -.60), .022, .022), ((0, .55, -.62), .03, .03), ((0, .36, -.61), .026, .026), ((0, .26, -.605), .003, .003)], 8)]
    borla = [cano([((0, .815, .325), .010, .03), ((0, .905, .435), .013, .035), ((0, .995, .535), .013, .034), ((0, 1.045, .59), .010, .022), ((0, 1.01, .655), .007, .014)], 7)]   # la crin
    cascos = [cano([((s * x, .058, z), .027, .034), ((s * x, .02, z + .008), .031, .042), ((s * x, 0, z + .01), .033, .045)], 10, 2) for s in (-1, 1) for x, z in ((.10, .295), (.105, -.43))]
    ojos = dos(lambda s: cano([((s * .052, .945, .675), .010, .012), ((s * .062, .945, .678), .009, .010), ((s * .066, .945, .679), .003, .003)], 7, 2))
    # El aparejo: una jerga, dos tercios de carga a cada lado y las sogas
    jerga = cano([((0, .665, -.30), .166, .152), ((0, .66, -.15), .178, .166), ((0, .65, .02), .184, .176), ((0, .655, .16), .172, .182)], 20, 3)
    duro += [([jerga], COL("6e2c23"))]
    duro += [(dos(lambda s: cano([((s * .235, .665, -.34), .05, .09), ((s * .255, .66, -.30), .095, .135), ((s * .262, .655, -.07), .105, .15), ((s * .255, .66, .15), .095, .135), ((s * .235, .665, .19), .05, .09)], 12, 3)) + [cano([((-.02, .875, -.27), .10, .04), ((0, .88, -.06), .125, .055), ((.02, .875, .13), .10, .04)], 10, 3)], COL("7d6a48"))]
    sogas = []
    for z in (-.20, .05):
        aro = []
        for k in range(17):
            a = math.tau * k / 16
            aro.append(((math.sin(a) * .375, .66 + math.cos(a) * (.285 if math.cos(a) > 0 else .185), z), .009, .009))
        sogas.append(cano(aro, 5, 1))
    duro += [(sogas, COL("b49a68"))]
    def color(p):
        c = V(COL("6a5644")) * (.7 + .5 * suave(.25, .8, p.y))
        c = c.lerp(V(COL("a08c74")), suave(.55, .48, p.y) * suave(.4, .5, p.y) * .5 + suave(.82, .77, p.y) * suave(.76, .82, p.z) * .8)
        return c * (1 - .5 * suave(.3, .2, p.y))
else:  # llama
    piel += [cano([((0, .56, -.40), .05, .06), ((0, .55, -.36), .125, .12), ((0, .535, -.25), .155, .16), ((0, .51, -.05), .16, .165), ((0, .52, .12), .145, .165), ((0, .565, .23), .11, .155), ((0, .66, .295), .080, .105), ((0, .80, .325), .062, .072), ((0, .94, .345), .052, .058), ((0, 1.03, .365), .047, .052)], 18)]
    piel += [cano([((0, 1.075, .335), .03, .03), ((0, 1.075, .375), .054, .05), ((0, 1.05, .435), .048, .048), ((0, 1.02, .50), .032, .034), ((0, 1.0, .54), .027, .027), ((0, .995, .555), .012, .014)], 12)]
    piel += dos(lambda s: cano([((s * .075, .49, .15), .062, .085), ((s * .08, .36, .16), .045, .052), ((s * .078, .25, .165), .027, .03), ((s * .078, .13, .16), .018, .02), ((s * .078, .06, .165), .021, .022), ((s * .078, .035, .175), .024, .032)], 10))
    piel += dos(lambda s: cano([((s * .08, .49, -.25), .07, .105), ((s * .085, .36, -.255), .048, .068), ((s * .082, .26, -.285), .027, .036), ((s * .08, .14, -.275), .019, .021), ((s * .08, .06, -.265), .022, .023), ((s * .08, .035, -.255), .024, .032)], 10))
    # vellones que cuelgan
    for i in range(46):
        z = random.uniform(-.34, .20); s = random.choice((-1, 1)); y = random.uniform(.40, .60)
        piel.append(cano([((s * .12, y + .06, z), .035, .045), ((s * .155, y, z), .032, .042), ((s * .145, y - .06, z), .014, .02)], 7, 2))
    orejas = dos(lambda s: cano([((s * .03, 1.10, .36), .010, .012), ((s * .045, 1.155, .355), .011, .020), ((s * .038, 1.215, .365), .003, .004)], 8))
    cola = [cano([((0, .63, -.39), .03, .03), ((0, .63, -.45), .042, .04), ((0, .55, -.49), .035, .032), ((0, .47, -.48), .006, .006)], 8)]
    borla = []
    cascos = [cano([((s * x, .045, z), .021, .028), ((s * x, .016, z + .008), .026, .038), ((s * x, 0, z + .01), .026, .04)], 9, 2) for s in (-1, 1) for x, z in ((.078, .175), (.08, -.255))]
    ojos = dos(lambda s: cano([((s * .043, 1.065, .425), .010, .011), ((s * .052, 1.065, .428), .008, .009), ((s * .055, 1.065, .429), .003, .003)], 7, 2))
    # la borla de lana de colores en la oreja
    duro += [([cano([((s * .062, 1.13, .36), .012, .012), ((s * .072, 1.09, .36), .018, .018), ((s * .072, 1.055, .36), .006, .006)], 7, 2) for s in (-1, 1)], COL("8a2a24"))]
    def color(p):
        n = noise.noise(V((p.x * 3, p.y * 3, p.z * 2.4)) + V((9, 2, 1)))
        c = V(COL("b8a98e")).lerp(V(COL("75583f")), suave(.02, .14, n + .16 * suave(.35, .1, p.y)))
        c *= .82 + .3 * noise.noise(p * 26) + .2 * suave(.3, .6, p.y)
        return c.lerp(V(COL("3a2c22")), suave(.50, .54, p.z) * .7)

cuerpo = objeto("piel", piel)
modificar(cuerpo, "REMESH", mode="VOXEL", voxel_size=.0125)
modificar(cuerpo, "SMOOTH", factor=.5, iterations=5 if CUAL != "llama" else 3)
piel_v = objeto("resto", orejas + cola)

partes = {}
def sumar(o, col, meta, a):
    me = o.data
    t = sum(len(p.vertices) - 2 for p in me.polygons)
    c = o.copy(); c.data = me.copy(); esc.collection.objects.link(c)
    if t > meta:
        modificar(c, "DECIMATE", ratio=meta / t, use_collapse_triangulate=True)
    me = c.data
    me.calc_loop_triangles()
    n0 = len(a[0])
    for v in me.vertices:
        k = col(v.co) if callable(col) else V(col) * (.85 + .3 * noise.noise(v.co * 14))
        a[0].append(tuple(v.co)); a[1].append(tuple(v.normal)); a[2].append((*[max(0, x) for x in k], 0)); a[3].append((0, 0, 0, 0))
    for t in me.loop_triangles:
        a[4].extend((n0 + t.vertices[0], n0 + t.vertices[2], n0 + t.vertices[1]))

for lejos, k in ((False, 1.0), (True, .22)):
    a = ([], [], [], [], [])
    sumar(cuerpo, color, 2600 * k, a)
    sumar(piel_v, color, 520 * k, a)
    if borla:
        sumar(objeto("b", borla), NEGRO if CUAL != "buey" else COL("3a2a1e"), 200 * k, a)
    sumar(objeto("c", cascos), CASCO, 360 * k, a)
    if not lejos:
        sumar(objeto("o", ojos), COL("0c0908"), 160, a)
    for piezas, c in duro:
        sumar(objeto("d", piezas), c, 620 * k, a)
    partes[(CUAL + "_mate", lejos)] = a
pickle.dump(partes, open(SALIDA, "wb"))
print("partes:", {k: len(v[4]) // 3 for k, v in partes.items()})
