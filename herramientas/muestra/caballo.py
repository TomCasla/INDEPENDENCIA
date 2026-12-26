"""Arma la muestra del caballo criollo con su recado y la guarda como .glb.

    python herramientas/muestra/caballo.py <salida.glb>
"""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

SALIDA = sys.argv[1]
JUEGO = len(sys.argv) > 2  # lo usa herramientas/armar_modelos.py: pocas mechas y gruesas, y sale en partes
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


# La cabeza se mide sobre su propio eje: s va de la nuca al hocico, v hacia el frente de la cara
CAB_O = Vector((.925, 1.665))
CAB_A = Vector((.646, -.763))
CAB_N = Vector((.763, .646))


def H(s_, v, x=0.0):
    q = CAB_O + CAB_A * s_ + CAB_N * v
    return P(q.x, q.y, x)


def cabeza():
    # s, frente, quijada, medio ancho arriba, medio ancho abajo
    est = [(-.03, .045, -.06, .045, .05), (.02, .08, -.11, .075, .07), (.08, .092, -.165, .098, .072), (.13, .09, -.185, .108, .066),
           (.18, .08, -.175, .09, .062), (.23, .068, -.125, .066, .05), (.29, .058, -.088, .052, .041), (.35, .055, -.074, .046, .039),
           (.41, .06, -.08, .055, .047), (.455, .063, -.086, .066, .052), (.49, .05, -.078, .056, .046), (.515, .022, -.048, .032, .03)]
    fino = []
    for i in range(len(est) - 1):
        for j in range(4):
            fino.append(tuple(est[i][k] + (est[i + 1][k] - est[i][k]) * j / 4 for k in range(5)))
    fino.append(est[-1])
    lados = 40
    vs, fs = [], []
    for s_, f, b, wt, wb in fino:
        for k in range(lados):
            t = math.tau * k / lados
            co, si = math.cos(t), math.sin(t)
            v = (f if si >= 0 else -b) * math.copysign(abs(si) ** .85, si)
            w = wb + (wt - wb) * suave_(-.6, .7, si)
            vs.append(H(s_, v, w * math.copysign(abs(co) ** .78, co)))
    for i in range(len(fino) - 1):
        for k in range(lados):
            a, b_ = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b_, b_ + lados, a + lados])
    fs.append(list(range(lados))[::-1])
    fs.append([(len(fino) - 1) * lados + k for k in range(lados)])
    o = objeto("cabeza", vs, fs, PELAJE)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def suave_(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


# ---------- cuerpo: piezas que después se funden en una sola piel ----------
partes = []
# tronco: (u, centro z, x, alto, ancho)
partes.append(loft([(-.73, 1.17, 0, .10, .09), (-.68, 1.17, 0, .21, .18), (-.52, 1.165, 0, .275, .245), (-.34, 1.14, 0, .27, .245),
                    (-.14, 1.07, 0, .29, .26), (.06, 1.035, 0, .315, .275), (.26, 1.055, 0, .322, .262), (.42, 1.10, 0, .315, .215),
                    (.55, 1.075, 0, .275, .19), (.65, 1.045, 0, .185, .14), (.69, 1.035, 0, .08, .07)], 36))
# cuello corto y fuerte, con cogote
partes.append(loft([(.42, 1.14, 0, .27, .17), (.56, 1.275, 0, .26, .152), (.68, 1.40, 0, .215, .125), (.79, 1.505, 0, .162, .098), (.88, 1.60, 0, .115, .076), (.92, 1.64, 0, .08, .06)]))
partes.append(cabeza())
for s in (1, -1):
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
r.mode, r.voxel_size, r.use_smooth_shade = "VOXEL", .0062, True
s = piel.modifiers.new("s", "SMOOTH")
s.factor, s.iterations = .6, 12
for m in list(piel.modifiers):
    bpy.ops.object.modifier_apply(modifier=m.name)


def arbol(o):
    return BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [list(p.vertices) for p in o.data.polygons])


# Surcos de la anatomía: canaleta del cuello, borde de la paleta, ijar, tendones
def surco(a, b, ancho, hondo, lado_min=.02):
    normales = [v.normal.copy() for v in piel.data.vertices]   # fijas: si no, se recalculan a medida que se hunde
    for i, v in enumerate(piel.data.vertices):
        if abs(v.co.x) < lado_min:
            continue
        p = Vector((-v.co.y, v.co.z))
        ab = Vector(b) - Vector(a)
        t = max(0, min(1, (p - Vector(a)).dot(ab) / ab.length_squared))
        d = (p - Vector(a) - ab * t).length
        if d < ancho * 3:
            v.co -= normales[i] * hondo * math.exp(-(d / ancho) ** 2) * math.sin(math.pi * (.08 + .84 * t))


piel.data.update()
surco((.55, 1.17), (.87, 1.54), .028, .012)        # canaleta yugular
surco((.30, 1.38), (.60, 1.0), .03, .010)          # borde de la paleta
surco((-.30, 1.20), (-.20, .95), .045, .014)       # ijar
surco((-.42, .98), (-.70, .72), .02, .009)
for u0 in (.452, -.69):
    surco((u0, .42), (u0 + .004, .2), .006, .006)  # tendón
def tallar(puntos, ancho, hondo, frente=False):
    """Surco (hondo > 0) o cresta (hondo < 0) por una línea de puntos (s, v) de la cabeza, a los dos lados."""
    piel.data.update()
    normales = [v.normal.copy() for v in piel.data.vertices]
    pts = [Vector(p_) for p_ in puntos]
    for i, v in enumerate(piel.data.vertices):
        u_, z_ = -v.co.y, v.co.z
        q = Vector((u_, z_)) - CAB_O
        p2 = Vector((q.dot(CAB_A), q.dot(CAB_N)))
        if not (-.05 < p2.x < .56 and -.22 < p2.y < .13) or abs(v.co.x) < .012:
            continue
        d, donde = 9.0, .5
        for n_, (a, b) in enumerate(zip(pts, pts[1:] if len(pts) > 1 else pts)):
            ab = b - a
            t = max(0, min(1, (p2 - a).dot(ab) / ab.length_squared)) if ab.length_squared else 0
            dd = (p2 - a - ab * t).length
            if dd < d:
                d, donde = dd, (n_ + t) / max(1, len(pts) - 1)
        if d < ancho * 3:
            punta = math.sin(math.pi * (.12 + .76 * donde)) if len(pts) > 1 else 1
            v.co -= normales[i] * hondo * math.exp(-(d / ancho) ** 2) * punta


tallar([(.085, .066), (.125, .072), (.165, .045)], .014, -.014)    # arco del ojo
tallar([(.055, .05)], .022, .013)                                  # cuenca sobre el ojo
tallar([(.128, .032)], .02, .012)                                  # hueco del ojo
tallar([(.155, -.002), (.22, -.006), (.30, -.012)], .0095, -.0095)  # cresta facial
tallar([(.175, .03), (.25, .026), (.34, .022)], .016, .007)        # hundido sobre la cresta
tallar([(.035, -.075), (.075, -.035), (.15, -.04), (.20, -.085), (.19, -.15), (.13, -.185)], .013, .010)  # borde de la quijada
tallar([(.11, -.11)], .05, -.008)                                  # carrillo lleno
tallar([(.25, -.035), (.36, -.03)], .022, .006)
tallar([(.515, -.035), (.47, -.045), (.415, -.038), (.39, -.046)], .0048, .010)  # la boca
tallar([(.47, -.07), (.43, -.068)], .012, -.006)                   # labio de abajo
tallar([(.44, .04), (.47, .032), (.487, .008), (.475, -.008)], .009, -.012)  # ala del ollar
tallar([(.455, .02), (.468, .006), (.46, -.008)], .0085, .016)     # ollar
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
    q = Vector((u, z)) - CAB_O
    hs, hv = q.dot(CAB_A), q.dot(CAB_N)
    if hs > 0 and -.22 < hv < .13 and u > .82:
        hocico = suave(.34, .46, hs + noise.noise(co * 30) * .03)
        mezcla((.2, .19, .2), hocico)
        k = [c * (1 + .5 * hocico * max(0, noise.noise(co * 90))) for c in k]
        mezcla((.3, .27, .27), math.exp(-((hs - .128) ** 2 + (hv - .032) ** 2) / .032 ** 2))   # contorno del ojo
        for a_, b_, fuerza in (((.035, -.075), (.19, -.15), .28), ((.16, -.022), (.30, -.028), .3), ((.515, -.035), (.39, -.046), .8)):
            a_, b_ = Vector(a_), Vector(b_)
            t_ = max(0, min(1, (Vector((hs, hv)) - a_).dot(b_ - a_) / (b_ - a_).length_squared))
            d_ = (Vector((hs, hv)) - a_ - (b_ - a_) * t_).length
            mezcla((.45, .42, .42), math.exp(-(d_ / (.006 if fuerza > .5 else .018)) ** 2) * fuerza)
        mezcla((1.3, 1.22, 1.15), math.exp(-((hs - .10) ** 2 / .05 ** 2 + (hv + .11) ** 2 / .045 ** 2)) * .45)
    ancho = .022 - (u - 1.0) * .03
    if .08 < hs < .40 and hv > .035 and abs(x) < .02 * (1 - (hs - .08) / .5) + noise.noise(co * 60) * .009 - .006 * suave(.2, .3, hs):
        mezcla((2.3, 3.6, 5.0), 1)                                                # lucero corrido
    return k


pintar(piel, tinte_pelaje)


def liso(o, k=1.0, grano=.0):
    def f(co):
        n = noise.noise(co * 60.0)
        return [k * (1 + grano * n)] * 3
    pintar(o, f)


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


# ---------- ojos, orejas, boca ----------
def en_piel(p, sep=0.0):
    hit, no, _, _ = bvh.find_nearest(p)
    return hit + no * sep


for s in (1, -1):
    centro = H(.128, .032)
    ojo = bvh.ray_cast(centro + Vector((s * .5, 0, 0)), Vector((-s, 0, 0)))[0]
    bulbo = Vector((ojo.x - s * .011, centro.y, centro.z))
    liso(bola(-bulbo.y, bulbo.z, bulbo.x, .030, .022, .019, -.55, OJO))
    eje_o = Vector((0, -CAB_A.x, CAB_A.y)).normalized()     # a lo largo de la cara
    alto_o = Vector((0, -CAB_N.x, CAB_N.y)).normalized()
    # párpados: dos pliegues pegados a la piel, el de arriba más grueso
    def sobre(q, sep):
        hit = bvh.ray_cast(Vector((s * .5, q.y, q.z)), Vector((-s, 0, 0)))[0]
        x = max(s * hit.x, s * bulbo.x + .019 * sep[1]) if hit else s * ojo.x
        return Vector((s * (x + sep[0]), q.y, q.z))
    for signo, abre, grueso, tono in ((1, .0155, .0062, .5), (-1, .0135, .0042, .45), (1, .0255, .0032, .75)):
        pts = []
        for i in range(17):
            t = i / 16 * 2 - 1
            q = bulbo + eje_o * t * .031 + alto_o * signo * abre * (1 - t * t) ** .6
            pts.append(sobre(q, (.001, (1 - t * t) * .75)))
        liso(cano("parpado", pts, [.001] + [grueso * math.sin(math.pi * (i + 1) / 18) ** .5 for i in range(1, 16)] + [.001], PELAJE, 10), tono, .1)
    for i in range(0 if JUEGO else 18):  # pestañas
        t = random.uniform(-.7, .6)
        q = bulbo + eje_o * t * .03 + alto_o * .0155 * (1 - t * t) ** .6
        a_ = sobre(q, (.006, (1 - t * t) * .75))
        cano("pestana", [a_, a_ + Vector((s * .006, 0, -.001)) + eje_o * .003, a_ + Vector((s * .010, 0, -.005)) + eje_o * .006], [.0005, .0003, .0001], CRIN, 3)
    # el hueco del ollar, en coma
    n = H(.461, .006)
    hit = bvh.ray_cast(n + Vector((s * .5, 0, 0)), Vector((-s, 0, 0)))[0]
    liso(bola(-n.y, n.z, hit.x - s * .0035, .019, .010, .0055, -1.25, OJO), .5)
    # oreja
    base = bvh.ray_cast(P(.915, 2.3, s * .052), Vector((0, 0, -1)))[0] + Vector((s * .006, 0, -.026))
    vs, fs = [], []
    filas, lados = 9, 16
    for i in range(filas):
        t = i / (filas - 1)
        c = base + Vector((s * .045 * t, -.012 * t + .022 * t * t * t, .148 * t))
        r = .051 * math.sin(math.pi * (.25 + .75 * t)) ** .75 * (1 - t ** 4) + .0015
        for k in range(lados):
            a = math.tau * k / lados
            hueco = 1 - 1.25 * max(0, math.sin(a)) ** 1.5 * math.sin(math.pi * min(1, t * .95 + .05))
            vs.append(c + Vector((math.cos(a) * r, -math.sin(a) * r * .62 * hueco, 0)))
    for i in range(filas - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    o = objeto("oreja", vs, fs, PELAJE)
    pintar(o, lambda co: [(1 - .78 * suave(base.z + .095, base.z + .16, co.z)) * (1 - .45 * suave(.004, -.014, co.y - (base.y + .0)) * suave(base.z + .02, base.z + .06, co.z))] * 3)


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
    for i in range(1, pasos):
        hit, no, _, _ = bvh.find_nearest(pts[i])
        fuera = (pts[i] - hit).dot(no)
        if fuera < .007:
            pts[i] = hit + no * .007
    cano("pelo", pts, [grueso * (1 - .9 * (i / (pasos - 1)) ** 2) for i in range(pasos)], CRIN, 4, .45, random.uniform(.7, 1.5))


def cresta(t):  # línea de arriba del cuello, de la cruz a la nuca
    u = .42 + t * .48
    hit = bvh.ray_cast(P(u, 2.3), Vector((0, 0, -1)))[0]
    return hit


if JUEGO:  # la crin entera: una capa tupida echada a un lado, con el borde en mechas anchas, y otra corta del otro
    for lado, largo_, sale in ((1, .30, .010), (1, .22, .020), (-1, .21, .010)):
        na, nb = 58, 7
        vs, fs, cols = [], [], []
        for a_ in range(na + 1):
            t = a_ / na
            p = cresta(t)
            mecha_ = .5 + .5 * math.sin(a_ * 1.25 + 1.6 * math.sin(a_ * .47) + lado + sale * 300)
            L = largo_ * (.62 + .38 * math.sin(math.pi * (t * .8 + .1))) * (.72 + .28 * mecha_)
            q = p + Vector((0, 0, .012))
            fila = [q]
            for b_ in range(1, nb + 1):
                w = b_ / nb
                d_ = Vector((lado * (.9 - .55 * min(1, w * 2)), .10 + .22 * w, -.25 - .75 * min(1, w * 1.6))).normalized()
                q = q + d_ * L / nb
                hit, no, _, _ = bvh.find_nearest(q)
                aire = sale + .007 * mecha_ * math.sin(math.pi * min(1, w * 1.1))
                if (q - hit).dot(no) < aire:
                    q = hit + no * aire
                fila.append(q.copy())
            for b_, q in enumerate(fila):
                vs.append(q)
                cols.append((.62 + .75 * mecha_) * (1.15 - .35 * b_ / nb))
        for a_ in range(na):
            for b_ in range(nb):
                k_ = a_ * (nb + 1) + b_
                fs.append([k_, k_ + 1, k_ + nb + 2, k_ + nb + 1] if lado < 0 else [k_, k_ + nb + 1, k_ + nb + 2, k_ + 1])
        o = objeto("pelo", vs, fs, CRIN)
        col = o.data.color_attributes.new("tinte", "FLOAT_COLOR", "POINT")
        for k_, c_ in enumerate(cols):
            col.data[k_].color = (c_, c_, c_, 1)
        m = o.modifiers.new("s", "SOLIDIFY")
        m.thickness, m.offset = .006, 0
for i in range(0 if JUEGO else 1500):
    t = random.random()
    p = cresta(t)
    lado = 1 if random.random() < .82 else -1
    p = p + Vector((lado * random.uniform(0, .022), random.uniform(-.008, .008), -.004))
    mechon(p, Vector((lado * .75, .18, .12 - random.random() * .5)), random.uniform(.16, .36) * (.6 + .4 * math.sin(math.pi * (t * .8 + .1))), .019 if JUEGO else .0045, .016)
for i in range(24 if JUEGO else 420):  # flequillo, entre las orejas y caído hacia un lado
    p = en_piel(H(random.uniform(-.02, .035), .11, random.uniform(-.038, .038)), -.002)
    largo = random.uniform(.11, .24)
    pts = [p]
    lado = random.uniform(.05, .6)
    for j in range(1, 8):
        t = j / 7
        q = H(random.uniform(-.001, .001) + .02 + largo * t * .95, .12, p.x + lado * t * t * .09)
        q = en_piel(q, .004 + .012 * math.sin(math.pi * t) * random.random())
        pts.append(q)
    cano("flequillo", pts, [.0026 * (1 - .9 * (j / 7) ** 2) for j in range(8)], CRIN, 4, .45, random.uniform(.25, .65))
cola_base = bvh.ray_cast(P(-1.3, 1.31), Vector((0, -1, 0)))[0]
for i in range(130 if JUEGO else 1400):
    t = random.random()
    a = random.uniform(0, math.tau)
    r = random.random() ** .5
    tronco = cola_base + Vector((0, .02 + .09 * t, -.20 * t))
    p = tronco + Vector((math.cos(a) * r * .035, math.sin(a) * r * .02, random.uniform(-.02, .02)))
    mechon(p, Vector((math.cos(a) * r * .34, .5 + .25 * math.sin(a), -.45)), random.uniform(.4, .8), .022 if JUEGO else .0046, .045, 6 if JUEGO else 10)
cano("maslo", curva([cola_base + Vector((0, -.04, .02)), cola_base + Vector((0, .05, -.04)), cola_base + Vector((0, .11, -.22))]), [.045, .045, .043, .04, .037, .034, .03, .027, .024, .02, .016, .012, .008], CRIN, 12)
# cernejas en los menudillos
for u, x in ((.47, .131), (.47, -.131), (-.665, .14), (-.665, -.14)):
    for i in range(0 if JUEGO else 28):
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
    pts = [punto_lomo(-.16 + .42 * i / 16, s * .30, .050 + (.034 if i in (0, 1, 15, 16) else 0)) for i in range(17)]
    cano("basto", pts, [.025] + [.034] * 15 + [.025], CUERO, 16)
manta("cojinillo", -.14, .26, .92, .072, .026, VELLON, 46, 80, rugoso=.014)
# vellones sueltos
for i in range(0 if JUEGO else 2600):
    u, a = random.uniform(-.14, .26), random.uniform(-1.12, 1.12)
    p = punto_lomo(u, a, .128)
    fuera = (p - P(u, eje_z(u))).normalized()
    q = p + fuera * .006 + Vector((random.uniform(-.012, .012), random.uniform(-.012, .012), -random.uniform(.004, .02) * abs(a)))
    cano("vellon", [p, p.lerp(q, .5) + fuera * .006, q], [.0042, .0034, .001], VELLON, 3, 1.0, random.uniform(.8, 1.12))
if not JUEGO:  # en el juego lo tapa el jinete, y las puntas le asomaban entre las piernas
    manta("sobrepuesto", -.075, .175, .44, .086, .007, CUERO, 16, 30)


def aro(nombre, u, ancho, sep, material, grueso=.006):
    return manta(nombre, u - ancho / 2, u + ancho / 2, math.pi, sep, grueso, material, 3, 72)


aro("cincha", .22, .085, .013, CUERO)
pts = []
for i in range(73):
    a = -math.pi + math.tau * i / 72
    d = abs(a)
    sep = (.070 if JUEGO else .092) if d < .42 else .092 - (.092 - .046) * min(1, (d - .42) / .25) if d < 1.45 else .046 - .039 * min(1, (d - 1.45) / .3)
    pts.append(punto_lomo(.05, a, sep))
cano("cinchon", pts, [.022], CUERO, 8, .22)
# estribos: estribera de cuero y estribo de madera
# (el estribo está donde Poses.ESTRIBO pone el pie: el arco cruza por encima del empeine y la planta pisa la tabla)
for s in (1, -1):
    pie = Vector((s * .333, -.135, .772))
    pts = [punto_lomo(.10, s * ang, .044) for ang in (.75, 1.0, 1.25, 1.5)]
    arco = pie + Vector((0, 0, .205))
    cano("estribera", curva(pts + [pts[-1].lerp(arco, .5), arco]), [.017], CUERO, 8, .3)
    marco = [pie + Vector((x, 0, z)) for x, z in ((-.068, 0), (-.074, .05), (-.062, .12), (-.032, .175), (0, .195), (.032, .175), (.062, .12), (.074, .05), (.068, 0))]
    cano("estribo", curva(marco, 4), [.0125], MADERA, 8)
    cano("tabla", [pie + Vector((-.074, 0, -.008)), pie + Vector((.074, 0, -.008))], [.026], MADERA, 8, .5)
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


eje_cara = H(.4, 0) - H(0, 0)
def cara(t):
    return H(t, -.01)

correa("muserola", cara(.315), eje_cara, .024)
# de una carrillera a la otra, ceñida a la frente
frontal = [en_piel(H(.042, .085 - .06 * (x / .085) ** 2, x), .011) for x in [-.085 + .17 * i / 24 for i in range(25)]]
cano("frontal", frontal, [.0095], NEGRO, 8, .45)
for s in (1, -1):
    def lateral(sv, sep=.006):
        q = H(sv[0], sv[1])
        hit = bvh.ray_cast(q + Vector((s * .4, 0, 0)), Vector((-s, 0, 0)))[0]
        return Vector(((hit.x if hit else s * .06) + s * sep, q.y, q.z))
    fino = curva([Vector((0, 0, 0))] * 0 + [H(a, b) for a, b in ((.01, .02), (.07, .012), (.13, -.028), (.22, -.04), (.31, -.035), (.40, -.035), (.435, -.038))], 6)
    q2 = [(Vector((-p_.y, p_.z)) - CAB_O) for p_ in fino]
    cano("carrillera", [lateral((q.dot(CAB_A), q.dot(CAB_N))) for q in q2], [.009], NEGRO, 8, .4)
    anilla = lateral((.437, -.045), .014)
    cano("argolla", [anilla + Vector((0, math.cos(a) * .022, math.sin(a) * .022)) for a in [math.tau * i / 16 for i in range(17)]], [.0042], PLATA, 8)
    cano("pata_freno", [anilla + Vector((0, 0, -.02)), anilla + Vector((s * .004, .012, -.085))], [.0055, .0042], PLATA, 8)
    for sv in ((.052, .02), (.315, .005)):
        p = lateral(sv, .013)
        liso(bola(-p.y, p.z, p.x, .012, .012, .005, 0, PLATA))
    pecho_cuello = bvh.ray_cast(P(.70, 1.42, s * .5), Vector((-s, 0, 0)))[0]
    pts_r = curva([anilla + Vector((0, 0, -.02)), P(1.03, 1.19, s * .10), pecho_cuello + Vector((s * .02, 0, -.02)),
                          P(.50, 1.46, s * .09), P(.30, 1.44, s * .05)], 9)
    for i_, p_ in enumerate(pts_r):
        hit, no, _, _ = bvh.find_nearest(p_)
        if (p_ - hit).dot(no) < .012:
            pts_r[i_] = hit + no * .012
    cano("rienda", pts_r, [.0065], CUERO, 8)

# ---------- modo juego ----------
if JUEGO:
    exec(open(__file__.replace("caballo.py", "partes_caballo.py")).read())
    sys.exit(0)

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
