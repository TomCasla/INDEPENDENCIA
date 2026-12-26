"""Arma la muestra del caballo criollo con su recado y la guarda como .glb.

    python herramientas/muestra/caballo.py <salida.glb>
"""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

SALIDA = sys.argv[1]
random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
esc = bpy.context.scene
MATS = {}


def lin(c):
    return [(x / 255) / 12.92 if x / 255 <= .04045 else ((x / 255 + .055) / 1.055) ** 2.4 for x in c]


def mat(nombre, color, rugoso=.85, metal=0.0):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(color), 1)
    b.inputs["Roughness"].default_value = rugoso
    b.inputs["Metallic"].default_value = metal
    att = m.node_tree.nodes.new("ShaderNodeVertexColor")
    att.layer_name = "tinte"
    mix = m.node_tree.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1
    mix.inputs[6].default_value = (*lin(color), 1)
    m.node_tree.links.new(att.outputs["Color"], mix.inputs[7])
    m.node_tree.links.new(mix.outputs[2], b.inputs["Base Color"])
    MATS[nombre] = m
    return m


PELAJE = mat("pelaje", (98, 55, 31), .72)
CRIN = mat("crin", (30, 23, 20), .55)
CASCO = mat("casco", (58, 48, 40), .4)
OJO = mat("ojo", (20, 13, 10), .08)
CUERO = mat("cuero_pardo", (98, 62, 36), .55)
SUELA = mat("cuero_suela", (130, 86, 48), .5)
NEGRO = mat("cuero_negro", (40, 32, 28), .5)
MATRA = mat("matra", (132, 40, 34), .95)
JERGA = mat("jerga", (176, 160, 128), .95)
VELLON = mat("vellon", (206, 196, 176), 1.0)
MADERA = mat("madera", (104, 68, 42), .55)
PLATA = mat("plata", (188, 186, 180), .34, .95)


def objeto(nombre, vs, fs, material, idx=None):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    me.update()
    o = bpy.data.objects.new(nombre, me)
    esc.collection.objects.link(o)
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = True
    return o


def P(u, z, x=0.0):  # u: hacia adelante; el caballo mira hacia -Y
    return Vector((x, -u, z))


def loft(anillos, lados=28):
    """anillos: (u, z, x, radio en el plano del costado, radio de ancho)."""
    cs = [P(a[0], a[1], a[2]) for a in anillos]
    vs, fs = [], []
    n = len(anillos)
    for i, a in enumerate(anillos):
        d = (cs[min(i + 1, n - 1)] - cs[max(i - 1, 0)]).normalized()
        ancho = Vector((1, 0, 0)) - d * d.x
        ancho.normalize()
        alto = d.cross(ancho).normalized()
        for k in range(lados):
            t = math.tau * k / lados
            vs.append(cs[i] + alto * math.sin(t) * a[3] + ancho * math.cos(t) * a[4])
    for i in range(n - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    fs.append(list(range(lados))[::-1])
    fs.append([(n - 1) * lados + k for k in range(lados)])
    o = objeto("t", vs, fs, PELAJE)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def bola(u, z, x, ru, rz, rx, giro=0.0, material=None, nombre="b"):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1)
    me = bpy.data.meshes.new(nombre)
    M = Matrix.Translation(P(u, z, x)) @ Matrix.Rotation(giro, 4, "X") @ Matrix.Diagonal((rx, ru, rz, 1))
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nombre, me)
    esc.collection.objects.link(o)
    me.materials.append(material or PELAJE)
    for p in me.polygons:
        p.use_smooth = True
    return o


def gruesa(anillos, lados):
    """Las patas del criollo, más fuertes de la rodilla para abajo."""
    return loft([(u, z, x, a * (1.13 if z < .75 else 1.04), b * (1.15 if z < .75 else 1.04)) for u, z, x, a, b in anillos], lados)


# ---------- cuerpo: piezas que después se funden en una sola piel ----------
partes = []
# tronco: (u, centro z, x, alto, ancho)
partes.append(loft([(-.73, 1.17, 0, .10, .09), (-.68, 1.17, 0, .21, .18), (-.52, 1.165, 0, .275, .245), (-.34, 1.14, 0, .27, .245),
                    (-.14, 1.07, 0, .29, .26), (.06, 1.035, 0, .315, .275), (.26, 1.055, 0, .322, .262), (.42, 1.10, 0, .315, .215),
                    (.55, 1.075, 0, .275, .19), (.65, 1.045, 0, .185, .14), (.69, 1.035, 0, .08, .07)], 36))
# cuello corto y fuerte, con cogote
partes.append(loft([(.42, 1.14, 0, .27, .17), (.56, 1.275, 0, .26, .152), (.68, 1.40, 0, .215, .125), (.79, 1.505, 0, .162, .098), (.88, 1.60, 0, .115, .076), (.92, 1.64, 0, .08, .06)]))
# cabeza: nuca, quijada, caña de la nariz y hocico
partes.append(loft([(.87, 1.655, 0, .07, .07), (.93, 1.625, 0, .125, .105), (.99, 1.565, 0, .13, .108), (1.05, 1.49, 0, .098, .082),
                    (1.12, 1.415, 0, .074, .062), (1.18, 1.345, 0, .07, .058), (1.225, 1.295, 0, .072, .065), (1.255, 1.262, 0, .045, .048)]))
for s in (1, -1):
    partes.append(bola(.945, 1.545, s * .055, .085, .11, .05, -.6))   # carrillo
    partes.append(bola(1.0, 1.575, s * .082, .035, .03, .025))        # arco del ojo
    partes.append(bola(1.228, 1.292, s * .038, .033, .036, .034))     # ollar
    # paleta y brazo
    partes.append(bola(.44, 1.10, s * .155, .15, .29, .085, -.42))
    partes.append(bola(.52, .93, s * .13, .11, .14, .085, .2))
    # anca y muslo
    partes.append(bola(-.50, 1.16, s * .15, .235, .27, .12))
    partes.append(bola(-.53, .98, s * .15, .17, .23, .10, .25))
    # mano (pata delantera)
    x = s * .135
    partes.append(gruesa([(.47, 1.02, x * .95, .12, .085), (.46, .86, x, .095, .072), (.47, .72, x, .072, .056), (.475, .55, x * .98, .048, .042),
                        (.478, .47, x * .97, .058, .052), (.48, .41, x * .97, .052, .045), (.478, .35, x * .97, .036, .032), (.476, .20, x * .97, .035, .031),
                        (.48, .15, x * .97, .051, .044), (.50, .11, x * .98, .038, .036), (.525, .07, x, .045, .045)], 18))
    partes.append(bola(.455, .165, x * .97, .035, .03, .03))          # menudillo
    partes.append(bola(.505, .465, x * .97, .032, .045, .04))         # rodilla
    # pata trasera
    x = s * .145
    partes.append(gruesa([(-.50, 1.08, x, .20, .10), (-.47, .93, x, .165, .092), (-.54, .80, x, .112, .072), (-.63, .66, x * .98, .072, .048),
                        (-.70, .545, x * .97, .070, .048), (-.705, .46, x * .97, .048, .037), (-.685, .34, x * .97, .038, .032),
                        (-.668, .20, x * .97, .037, .032), (-.664, .15, x * .97, .052, .044), (-.63, .10, x * .98, .039, .037), (-.605, .07, x, .046, .046)], 18))
    partes.append(bola(-.735, .565, x * .97, .042, .058, .03, -.35))  # garrón

bpy.ops.object.select_all(action="DESELECT")
for o in partes:
    o.select_set(True)
bpy.context.view_layer.objects.active = partes[0]
bpy.ops.object.join()
piel = bpy.context.object
piel.name = "piel_caballo"
r = piel.modifiers.new("v", "REMESH")
r.mode, r.voxel_size, r.use_smooth_shade = "VOXEL", .0095, True
s = piel.modifiers.new("s", "SMOOTH")
s.factor, s.iterations = .6, 9
for m in list(piel.modifiers):
    bpy.ops.object.modifier_apply(modifier=m.name)


def arbol(o):
    return BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [list(p.vertices) for p in o.data.polygons])


# Surcos de la anatomía: canaleta del cuello, borde de la paleta, ijar, tendones
def surco(a, b, ancho, hondo, lado_min=.02):
    for v in piel.data.vertices:
        if abs(v.co.x) < lado_min:
            continue
        p = Vector((-v.co.y, v.co.z))
        ab = Vector(b) - Vector(a)
        t = max(0, min(1, (p - Vector(a)).dot(ab) / ab.length_squared))
        d = (p - Vector(a) - ab * t).length
        if d < ancho * 3:
            v.co -= v.normal * hondo * math.exp(-(d / ancho) ** 2) * math.sin(math.pi * (.08 + .84 * t))


piel.data.update()
surco((.55, 1.17), (.87, 1.54), .028, .012)        # canaleta yugular
surco((.30, 1.38), (.60, 1.0), .03, .010)          # borde de la paleta
surco((-.30, 1.20), (-.20, .95), .045, .014)       # ijar
surco((-.42, .98), (-.70, .72), .02, .009)
for u0 in (.452, -.69):
    surco((u0, .42), (u0 + .004, .2), .006, .006)  # tendón
piel.data.update()
bvh = arbol(piel)


# ---------- pelaje: alazán tostado con cabos negros ----------
def pintar(o, f):
    me = o.data
    col = me.color_attributes.get("tinte") or me.color_attributes.new("tinte", "FLOAT_COLOR", "POINT")
    me.update()
    for i, v in enumerate(me.vertices):
        col.data[i].color = (*f(v.co), 1)


def suave(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def tinte_pelaje(co):
    u, z, x = -co.y, co.z, co.x
    k = [1.0, 1.0, 1.0]
    def mezcla(c, a):
        a = max(0, min(1, a))
        for i in range(3):
            k[i] = k[i] * (1 - a) + c[i] * a
    mezcla((.55, .5, .5), suave(1.22, 1.45, z) * (u < .45) * .7)                  # lomo más oscuro
    mezcla((1.35, 1.3, 1.2), suave(.95, .76, z) * (-.4 < u < .35) * .6)           # panza más clara
    n = noise.noise(co * 7.0) * .5 + noise.noise(co * 19.0) * .3 + noise.noise(co * 120.0) * .28
    k = [c * (1 + n * .42) for c in k]
    ruedas = noise.noise(co * 13.0 + Vector((3, 1, 7)))
    k = [c * (1 + .3 * max(0, ruedas) * (z > .9 and u < .45)) for c in k]
    mezcla((1.5, 1.45, 1.35), suave(.3, .06, z) * (.3 + max(0, noise.noise(co * 40))))  # polvo en las patas
    mezcla((.14, .13, .14), suave(.66, .40, z + noise.noise(co * 14) * .06))     # patas negras
    mezcla((.16, .15, .16), suave(1.17, 1.24, u) * suave(1.45, 1.3, z))           # hocico
    ancho = .022 - (u - 1.0) * .03
    if u > .95 and z > 1.3 and abs(x) < ancho + noise.noise(co * 60) * .008 and co.z > 1.68 - (u - .95) * 1.33 + .03:
        mezcla((2.3, 3.6, 5.0), 1)                                                # lucero corrido
    return k


pintar(piel, tinte_pelaje)


def liso(o, k=1.0, grano=.0):
    def f(co):
        n = noise.noise(co * 60.0)
        return [k * (1 + grano * n)] * 3
    pintar(o, f)


# ---------- ojos, orejas, boca ----------
def en_piel(p, sep=0.0):
    hit, no, _, _ = bvh.find_nearest(p)
    return hit + no * sep


for s in (1, -1):
    ojo = bvh.ray_cast(P(1.01, 1.556, s * .5), Vector((-s, 0, 0)))[0]
    liso(bola(1.01, 1.556, ojo.x - s * .008, .021, .016, .015, -.75, OJO))
    for dz, sep in ((.017, .003), (-.015, .001)):   # párpados
        pts = []
        for i in range(9):
            t = i / 8 - .5
            pts.append(en_piel(P(1.01 + t * .05, 1.556 + dz * math.cos(t * 2.6) - t * .035, ojo.x + s * .004), sep))
        vs, fs = [], []
        for i, p in enumerate(pts):
            for k in range(8):
                a = math.tau * k / 8
                vs.append(p + Vector((math.cos(a) * .0045, math.sin(a) * .0045 * .7, math.sin(a) * .0045 * .7)))
        for i in range(8):
            for k in range(8):
                fs.append([i * 8 + k, i * 8 + (k + 1) % 8, i * 8 + 8 + (k + 1) % 8, i * 8 + 8 + k])
        o = objeto("parpado", vs, fs, PELAJE)
        liso(o, .25)
    # ollar y boca
    n = bvh.ray_cast(P(1.243, 1.305, s * .5), Vector((-s, 0, 0)))[0]
    liso(bola(1.243, 1.305, n.x - s * .004, .012, .02, .008, -.7, OJO))
    # oreja
    base = bvh.ray_cast(P(.925, 2.3, s * .05), Vector((0, 0, -1)))[0] + Vector((s * .008, 0, -.022))
    vs, fs = [], []
    filas, lados = 9, 16
    for i in range(filas):
        t = i / (filas - 1)
        c = base + Vector((s * .03 * t, -.015 * t * t, .145 * t))
        r = .037 * math.sin(math.pi * (.22 + .78 * t) ) ** .8 * (1 - t ** 3) + .002
        for k in range(lados):
            a = math.tau * k / lados
            hueco = 1 - .75 * max(0, -math.sin(a)) ** 2 * math.sin(math.pi * t)
            vs.append(c + Vector((math.cos(a) * r, math.sin(a) * r * .65 * hueco, 0)))
    for i in range(filas - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    o = objeto("oreja", vs, fs, PELAJE)
    pintar(o, lambda co: [(1 - .8 * suave(base.z + .085, base.z + .14, co.z))] * 3)


def cano(nombre, pts, radios, material, lados=8, achatar=1.0, tinte=1.0):
    vs, fs = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        r = radios[min(i, len(radios) - 1)]
        for k in range(lados):
            a = math.tau * k / lados
            vs.append(p + u * math.cos(a) * r + w * math.sin(a) * r * achatar)
    for i in range(n - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    fs.append(list(range(lados))[::-1])
    fs.append([(n - 1) * lados + k for k in range(lados)])
    o = objeto(nombre, vs, fs, material)
    liso(o, tinte, .12)
    return o


def curva(puntos, pasos=6):
    """Catmull-Rom por los puntos."""
    out = []
    n = len(puntos)
    for i in range(n - 1):
        p0, p1, p2, p3 = puntos[max(i - 1, 0)], puntos[i], puntos[i + 1], puntos[min(i + 2, n - 1)]
        for j in range(pasos):
            t = j / pasos
            out.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    out.append(puntos[-1])
    return out


# ---------- cascos ----------
for u, x in ((.545, .135), (.545, -.135), (-.585, .145), (-.585, -.145)):
    vs, fs = [], []
    lados = 28
    anillos = [(0.0, 0.0, .068), (.004, 0.0, .07), (.045, -.012, .057), (.082, -.026, .044)]
    for z, atras, r in anillos:
        for k in range(lados):
            a = math.tau * k / lados
            vs.append(P(u + atras + math.cos(a) * r * 1.05, z, x + math.sin(a) * r * .92))
    for i in range(len(anillos) - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    fs.append(list(range(lados))[::-1])
    o = objeto("casco", vs, fs, CASCO)
    pintar(o, lambda co: [1 + .35 * noise.noise(Vector((co.x * 160, co.y * 160, co.z * 8)))] * 3)


# ---------- crines, tusa y cola ----------
def mechon(raiz, caida, largo, grueso, onda=.012, pasos=7):
    pts = [raiz]
    d = caida.normalized()
    f = random.random() * 6
    for i in range(1, pasos):
        t = i / (pasos - 1)
        g = d.lerp(Vector((0, 0, -1)), t * .85).normalized()
        pts.append(pts[-1] + g * largo / (pasos - 1) + Vector((math.sin(f + t * 5), math.cos(f * 2 + t * 4), 0)) * onda * t * .4)
    cano("pelo", pts, [grueso * (1 - .9 * (i / (pasos - 1)) ** 2) for i in range(pasos)], CRIN, 4, .45, random.uniform(.7, 1.5))


def cresta(t):  # línea de arriba del cuello, de la cruz a la nuca
    u = .42 + t * .48
    hit = bvh.ray_cast(P(u, 2.3), Vector((0, 0, -1)))[0]
    return hit


for i in range(1500):
    t = random.random()
    p = cresta(t)
    lado = 1 if random.random() < .82 else -1
    p = p + Vector((lado * random.uniform(0, .022), random.uniform(-.008, .008), -.004))
    mechon(p, Vector((lado * .75, .18, .12 - random.random() * .5)), random.uniform(.16, .36) * (.6 + .4 * math.sin(math.pi * (t * .8 + .1))), .0045, .016)
for i in range(220):  # flequillo
    p = en_piel(P(.915 + random.uniform(-.012, .02), 1.76, random.uniform(-.028, .028)))
    mechon(p, Vector((random.uniform(-.25, .25), -.75, .25)), random.uniform(.12, .25), .0038, .01)
cola_base = bvh.ray_cast(P(-1.3, 1.31), Vector((0, -1, 0)))[0]
for i in range(1400):
    t = random.random()
    a = random.uniform(0, math.tau)
    r = random.random() ** .5
    tronco = cola_base + Vector((0, .02 + .09 * t, -.20 * t))
    p = tronco + Vector((math.cos(a) * r * .035, math.sin(a) * r * .02, random.uniform(-.02, .02)))
    mechon(p, Vector((math.cos(a) * r * .34, .5 + .25 * math.sin(a), -.45)), random.uniform(.4, .8), .0046, .045, 10)
cano("maslo", curva([cola_base + Vector((0, -.04, .02)), cola_base + Vector((0, .05, -.04)), cola_base + Vector((0, .11, -.22))]), [.045, .045, .043, .04, .037, .034, .03, .027, .024, .02, .016, .012, .008], CRIN, 12)
# cernejas en los menudillos
for u, x in ((.47, .131), (.47, -.131), (-.665, .14), (-.665, -.14)):
    for i in range(28):
        a = random.uniform(math.pi * .6, math.pi * 1.4)
        p = P(u + math.cos(a) * .042, .155, x + math.sin(a) * .036)
        mechon(p, Vector((0, .5, -.6)), random.uniform(.03, .065), .0028, .004, 5)


# ---------- recado ----------
def eje_z(u):
    pts = [(-.73, 1.17), (-.52, 1.165), (-.14, 1.08), (.06, 1.05), (.42, 1.10), (.65, 1.045)]
    for (a, za), (b, zb) in zip(pts, pts[1:]):
        if a <= u <= b:
            return za + (zb - za) * (u - a) / (b - a)
    return 1.1


def radio(u, ang, sobre=None):
    """Distancia del eje del lomo a la piel en el ángulo ang (0 arriba)."""
    c = P(u, eje_z(u))
    d = Vector((math.sin(ang), 0, math.cos(ang)))
    hit = (sobre or bvh).ray_cast(c + d * 1.0, -d)[0]
    return (hit - c).length if hit else .25


def punto_lomo(u, ang, sep):
    c = P(u, eje_z(u))
    d = Vector((math.sin(ang), 0, math.cos(ang)))
    return c + d * (radio(u, ang) + sep)


def manta(nombre, u0, u1, ang, sep, grueso, material, nu=26, na=44, rugoso=0.0, cuelga=None, franjas=None):
    vs, fs, cols = [], [], []
    for i in range(nu + 1):
        u = u0 + (u1 - u0) * i / nu
        for j in range(na + 1):
            a = -ang + 2 * ang * j / na
            borde = min(i, nu - i, j, na - j)
            e = sep + (rugoso * (noise.noise(Vector((u * 55, a * 16, sep * 9))) * .7 + noise.noise(Vector((u * 130, a * 40, 1))) * .5) if borde else -grueso * .5)
            p = punto_lomo(u, a, e)
            if borde == 0 and rugoso:
                p += Vector((0, noise.noise(Vector((u * 70, a * 30, 2))) * rugoso * 1.8, noise.noise(Vector((u * 80, a * 25, 3))) * rugoso * 2))
            vs.append(p)
            cols.append(franjas(u, a, i, j) if franjas else 1.0)
    for i in range(nu):
        for j in range(na):
            a = i * (na + 1) + j
            fs.append([a, a + na + 1, a + na + 2, a + 1])
    o = objeto(nombre, vs, fs, material)
    col = o.data.color_attributes.new("tinte", "FLOAT_COLOR", "POINT")
    for k, c in enumerate(cols):
        c3 = c if isinstance(c, (tuple, list)) else (c, c, c)
        n = 1 + .12 * noise.noise(vs[k] * 45)
        col.data[k].color = (c3[0] * n, c3[1] * n, c3[2] * n, 1)
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = grueso, 0
    return o


def rayas(u, a, i, j):
    d = abs(a)
    if d > 1.62:
        return (.35, .5, .7)
    if 1.3 < d < 1.45 or 1.52 < d < 1.56 or 1.18 < d < 1.22:
        return (1.5, 3.2, 3.6)
    return (1, 1, 1)


manta("jerga", -.22, .36, 2.0, .010, .012, JERGA, franjas=lambda u, a, i, j: .55 if i % 6 < 2 else 1.0)
manta("matra", -.19, .33, 1.78, .022, .012, MATRA, franjas=rayas)
manta("carona", -.17, .30, 1.35, .036, .009, SUELA, franjas=lambda u, a, i, j: .6 if i in (2, 24) or j in (2, 42) else 1.0)
# bastos: dos rollos de suela a los lados del espinazo
for s in (1, -1):
    pts = [punto_lomo(-.16 + .42 * i / 16, s * .34, .062 + (.022 if i in (0, 1, 15, 16) else 0)) for i in range(17)]
    cano("basto", pts, [.025] + [.045] * 15 + [.025], CUERO, 16)
manta("cojinillo", -.14, .26, 1.12, .112, .032, VELLON, 46, 80, rugoso=.020)
# vellones sueltos
for i in range(2600):
    u, a = random.uniform(-.14, .26), random.uniform(-1.12, 1.12)
    p = punto_lomo(u, a, .128)
    fuera = (p - P(u, eje_z(u))).normalized()
    q = p + fuera * .006 + Vector((random.uniform(-.012, .012), random.uniform(-.012, .012), -random.uniform(.004, .02) * abs(a)))
    cano("vellon", [p, p.lerp(q, .5) + fuera * .006, q], [.0042, .0034, .001], VELLON, 3, 1.0, random.uniform(.8, 1.12))
manta("sobrepuesto", -.075, .175, .82, .150, .008, CUERO, 16, 30)


def aro(nombre, u, ancho, sep, material, grueso=.006):
    return manta(nombre, u - ancho / 2, u + ancho / 2, math.pi, sep, grueso, material, 3, 72)


aro("cincha", .22, .085, .008, CUERO)
pts = []
for i in range(73):
    a = -math.pi + math.tau * i / 72
    d = abs(a)
    sep = .166 if d < 1.0 else .166 - (.166 - .05) * min(1, (d - 1.0) / .2) if d < 1.45 else .05 - .043 * min(1, (d - 1.45) / .3)
    pts.append(punto_lomo(.05, a, sep))
cano("cinchon", pts, [.022], CUERO, 8, .22)
# estribos: estribera de cuero y estribo de madera
for s in (1, -1):
    a = s * 1.95
    pts = [punto_lomo(.13, s * ang, .045 if ang < 1.4 else .03) for ang in (.55, .8, 1.05, 1.3, 1.55)]
    fin = pts[-1] + Vector((s * .025, 0, -.30))
    cano("estribera", curva(pts + [pts[-1] + Vector((s * .02, 0, -.12)), fin]), [.021], CUERO, 8, .25)
    ancho = [Vector((0, math.sin(t), math.cos(t))) for t in [0]]
    marco = [fin + Vector((0, 0, .01)), fin + Vector((0, -.055, -.05)), fin + Vector((0, -.065, -.11)), fin + Vector((0, 0, -.125)),
             fin + Vector((0, .065, -.11)), fin + Vector((0, .055, -.05)), fin + Vector((0, 0, .01))]
    cano("estribo", curva(marco, 5), [.014], MADERA, 10)
    cano("tabla", [fin + Vector((0, -.062, -.116)), fin + Vector((0, .062, -.116))], [.022], MADERA, 10)
# tientos y lazo enrollado sobre el anca
lazo = []
centro = punto_lomo(-.27, .72, .03)
normal = (centro - P(-.27, eje_z(-.27))).normalized()
e1 = normal.orthogonal().normalized()
e2 = normal.cross(e1)
for i in range(161):
    t = math.tau * 5 * i / 160
    r = .085 + .012 * math.sin(t * .37)
    lazo.append(centro + e1 * math.cos(t) * r + e2 * math.sin(t) * r + normal * (.008 * i / 160 + .006 * math.sin(t * 1.7)))
cano("lazo", lazo, [.0065], SUELA, 6)


# ---------- cabezada, freno y riendas ----------
def correa(nombre, c, eje, ancho=.016, a0=0, a1=math.tau, material=NEGRO, sep=.005):
    """Vuelta de correa alrededor de la cabeza, apoyada en la piel."""
    eje = eje.normalized()
    u = Vector((1, 0, 0)) - eje * eje.x
    u.normalize()
    w = eje.cross(u)
    pts = []
    for i in range(49):
        a = a0 + (a1 - a0) * i / 48
        d = u * math.cos(a) + w * math.sin(a)
        hit = bvh.ray_cast(c + d * .3, -d)[0]
        pts.append((hit + d * sep) if hit else c + d * .08)
    vs, fs = [], []
    for p in pts:
        d = (p - c).normalized()
        for off, alto in ((-.5, 0), (.5, 0), (.5, 1), (-.5, 1)):
            vs.append(p + eje * ancho * off + d * .004 * alto)
    for i in range(48):
        for k in range(4):
            a, b = i * 4 + k, i * 4 + (k + 1) % 4
            fs.append([a, b, b + 4, a + 4])
    o = objeto(nombre, vs, fs, material)
    liso(o, 1.0, .15)
    return pts


eje_cara = P(1.2, 1.32) - P(.93, 1.65)
def cara(t):
    return P(.93, 1.65).lerp(P(1.2, 1.32), t)

correa("muserola", cara(.66), eje_cara, .022)
correa("frontal", cara(.10) + Vector((0, 0, .0)), eje_cara + Vector((0, -.05, .0)), .022)
for s in (1, -1):
    pts = [en_piel(P(u, z, s * .2), .007) for u, z in ((.885, 1.69), (.92, 1.62), (.965, 1.545), (1.02, 1.475), (1.08, 1.41), (1.14, 1.35), (1.19, 1.30))]
    fino = curva(pts, 5)
    fino = [en_piel(p, .006) for p in fino]
    cano("carrillera", fino, [.010], NEGRO, 8, .35)
    anilla = en_piel(P(1.19, 1.27, s * .2), .012)
    cano("argolla", [anilla + Vector((0, math.cos(a) * .022, math.sin(a) * .022)) for a in [math.tau * i / 16 for i in range(17)]], [.0042], PLATA, 8)
    cano("pata_freno", [anilla + Vector((0, 0, -.02)), anilla + Vector((s * .004, .012, -.09))], [.006, .0045], PLATA, 8)
    # rienda hasta la cruz
    pecho_cuello = bvh.ray_cast(P(.70, 1.42, s * .5), Vector((-s, 0, 0)))[0]
    cano("rienda", curva([anilla + Vector((0, 0, -.02)), P(1.02, 1.22, s * .10), pecho_cuello + Vector((s * .02, 0, -.02)),
                          P(.50, 1.46, s * .09), P(.30, 1.44, s * .05)], 9), [.0065], CUERO, 8)
    for t in (.12, .66):
        p = en_piel(cara(t) + Vector((s * .2, 0, 0)), .012)
        liso(bola(-p.y, p.z, p.x, .013, .013, .006, 0, PLATA))

# ---------- cierre ----------
for o in [o for o in esc.collection.all_objects if o.type == "MESH"]:
    if o.modifiers:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    if not o.data.color_attributes.get("tinte"):
        liso(o)
    o.data.color_attributes.active_color_index = 0
    o.data.color_attributes.render_color_index = 0
bpy.ops.object.select_all(action="DESELECT")
mallas = [o for o in esc.collection.all_objects if o.type == "MESH"]
for o in mallas:
    o.select_set(True)
bpy.context.view_layer.objects.active = mallas[0]
bpy.ops.object.join()
bpy.context.object.name = "caballo"
# el criollo es compacto: patas algo más cortas y cuerpo más ancho
for v in bpy.context.object.data.vertices:
    v.co.z = v.co.z * .945 if v.co.z < .8 else v.co.z - .044
    v.co.x *= 1.05
print("triángulos:", sum(len(p.vertices) - 2 for p in bpy.context.object.data.polygons))
bpy.ops.export_scene.gltf(filepath=SALIDA, export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True)
