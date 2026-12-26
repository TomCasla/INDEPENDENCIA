"""Muestra del cañón de campaña de a 4 (hacia 1810): tubo de bronce, cureña pintada con herrajes,
ruedas de doce rayos y la dotación de balas, cajón y balde.   python canon.py <salida.glb>"""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise

SALIDA = sys.argv[1]
JUEGO = len(sys.argv) > 2  # versión liviana para el juego (ver herramientas/armar_modelos.py)
random.seed(3)
bpy.ops.wm.read_factory_settings(use_empty=True)
esc = bpy.context.scene


def mat(nombre, color, rugoso=.8, metal=0.0):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = [((c / 255) / 12.92 if c / 255 <= .04045 else ((c / 255 + .055) / 1.055) ** 2.4) for c in color]
    b.inputs["Roughness"].default_value = rugoso
    b.inputs["Metallic"].default_value = metal
    att = m.node_tree.nodes.new("ShaderNodeVertexColor")
    att.layer_name = "tinte"
    mix = m.node_tree.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs[0].default_value = 1
    mix.inputs[6].default_value = (*lin, 1)
    m.node_tree.links.new(att.outputs["Color"], mix.inputs[7])
    m.node_tree.links.new(mix.outputs[2], b.inputs["Base Color"])
    return m


PINTURA = mat("madera_pintada", (96, 106, 82), .62)
MADERA = mat("madera", (96, 62, 38), .6)
BRONCE = mat("bronce", (138, 100, 54), .44, .9)
HIERRO = mat("hierro", (52, 50, 50), .45, .9)
NEGRO = mat("hueco", (8, 7, 6), 1.0)
CUERDA = mat("lienzo", (168, 146, 108), .95)


def objeto(nombre, vs, fs, material, ancho_bisel=0.0, suave=True):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    me.update()
    o = bpy.data.objects.new(nombre, me)
    esc.collection.objects.link(o)
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = suave
    if ancho_bisel and not JUEGO:
        m = o.modifiers.new("b", "BEVEL")
        m.width, m.segments, m.limit_method = ancho_bisel, 2, "ANGLE"
    return o


def torno(nombre, perfil, material, origen, eje, lados=48):
    """perfil: (distancia a lo largo del eje, radio)."""
    e = eje.normalized()
    if JUEGO:
        lados = max(6, lados // 3) if lados < 40 else 24
    u = e.orthogonal().normalized()
    w = e.cross(u)
    vs, fs = [], []
    for d, r in perfil:
        for k in range(lados):
            a = math.tau * k / lados
            vs.append(origen + e * d + (u * math.cos(a) + w * math.sin(a)) * r)
    for i in range(len(perfil) - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    fs.append(list(range(lados))[::-1])
    fs.append([(len(perfil) - 1) * lados + k for k in range(lados)])
    return objeto(nombre, vs, fs, material, .0025)


def palo(a, b, r, material, lados=16):
    return torno("palo", [(0, r), ((b - a).length, r)], material, a, b - a, lados)


def prisma(nombre, perfil, x0, x1, material):
    """perfil en (y, z), extruido de x0 a x1."""
    n = len(perfil)
    vs = [Vector((x, y, z)) for x in (x0, x1) for y, z in perfil]
    fs = [list(range(n))[::-1], list(range(n, 2 * n))] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    return objeto(nombre, vs, fs, material, .006, False)


# El cañón mira hacia -Y (adelante). Eje de las ruedas en y=0.
R = .62
for s in (1, -1):
    x = s * .56
    c = Vector((x, 0, R))
    # llanta de madera en seis pinas y aro de hierro
    for k in range(6):
        vs, fs = [], []
        n = 6 if JUEGO else 12
        for i in range(n + 1):
            a = math.tau * (k + .012 + .976 * i / n) / 6
            for dx, rr in ((-.042, R - .085), (.042, R - .085), (.042, R - .012), (-.042, R - .012)):
                vs.append(c + Vector((dx, math.sin(a) * rr, math.cos(a) * rr)))
        for i in range(n):
            for j in range(4):
                p, q = i * 4 + j, i * 4 + (j + 1) % 4
                fs.append([p, q, q + 4, p + 4])
        fs += [[0, 3, 2, 1], [n * 4 + j for j in range(4)]]
        objeto("pina", vs, fs, PINTURA, .006, False)
    vs, fs = [], []
    n = 36 if JUEGO else 96
    for i in range(n):
        a = math.tau * i / n
        for dx, rr in ((-.047, R - .014), (.047, R - .014), (.047, R), (-.047, R)):
            vs.append(c + Vector((dx, math.sin(a) * rr, math.cos(a) * rr)))
    for i in range(n):
        for j in range(4):
            p, q = i * 4 + j, i * 4 + (j + 1) % 4
            r_ = (i + 1) % n * 4
            fs.append([p, q, r_ + (j + 1) % 4, r_ + j])
    objeto("aro", vs, fs, HIERRO, .004, False)
    for i in range(0 if JUEGO else 36):
        a = math.tau * (i + .5) / 36
        torno("clavo", [(0, .012), (.006, .008)], HIERRO, c + Vector((0, math.sin(a) * R, math.cos(a) * R)), Vector((0, math.sin(a), math.cos(a))), 8)
    for i in range(12):
        a = math.tau * (i + .5) / 12
        d = Vector((0, math.sin(a), math.cos(a)))
        torno("rayo", [(.07, .034), (.14, .026), (R - .11, .021), (R - .075, .03)], PINTURA, c, d, 10)
    eje = Vector((s, 0, 0))
    torno("maza", [(-.12, .075), (-.09, .098), (0, .108), (.09, .088), (.13, .062)], PINTURA, c, eje)
    for d in (-.1, -.05, .06, .11):
        torno("suncho", [(d - .011, .101 if d < .08 else .075), (d + .011, .1 if d < .08 else .072)], HIERRO, c, eje)
    torno("punta_eje", [(.13, .042), (.17, .036), (.19, .018)], HIERRO, c, eje, 20)
    # gualdera: el costado de la cureña, del frente a la cola
    perfil = [(-.42, .78), (-.20, .80), (-.05, .765), (.05, .765), (.22, .70), (.62, .54), (1.30, .17), (1.52, .10), (1.54, .02), (1.30, .015), (.62, .33), (.12, .55), (-.40, .57)]
    g = prisma("gualdera", perfil, s * .135, s * .215, PINTURA)
    for a, b in zip(perfil[:7], perfil[1:8]):
        prisma("planchuela", [(a[0], a[1] + .002), (b[0], b[1] + .002), (b[0], b[1] + .016), (a[0], a[1] + .016)], s * .14, s * .21, HIERRO)
    for y, z in ((-.34, .68), (-.12, .68), (.2, .62), (.62, .44), (1.0, .25), (1.35, .1)):
        for dz in (-.055, .055):
            torno("perno", [(0, .017), (.012, .012)], HIERRO, Vector((s * .215, y, z + dz)), eje, 10)
    prisma("cejilla", [(-.07, .80), (.07, .80), (.07, .815), (-.07, .815)], s * .13, s * .22, HIERRO)
palo(Vector((-.62, 0, R)), Vector((.62, 0, R)), .045, HIERRO)
prisma("cubre_eje", [(-.09, .555), (.09, .555), (.09, .66), (-.09, .66)], -.5, .5, PINTURA)
for y, z in ((-.34, .62), (.42, .50), (1.38, .09)):
    prisma("teleron", [(y - .07, z - .05), (y + .07, z - .07), (y + .07, z + .05), (y - .07, z + .07)], -.136, .136, PINTURA)
# palancas para mover la cola, a los costados, y el balde colgado del eje
for s in (1, -1):
    palo(Vector((s * .245, .16, .66)), Vector((s * .245, 1.12, .25)), .02, MADERA, 18)
    for y in (.34, .92):
        prisma("grampa", [(y - .02, .56 - (y - .3) * .43 - .035), (y + .02, .56 - (y - .3) * .43 - .035), (y + .02, .56 - (y - .3) * .43 + .05), (y - .02, .56 - (y - .3) * .43 + .05)], s * .21, s * .27, HIERRO)
cb_ = Vector((.36, .10, .25))
torno("balde_colgado", [(0, .085), (.02, .09), (.19, .108), (.2, .1)], MADERA, cb_, Vector((0, 0, 1)), 30)
torno("zuncho_colgado", [(.15, .107), (.175, .11)], HIERRO, cb_, Vector((0, 0, 1)), 30)
for t in (-1, 1):
    palo(cb_ + Vector((0, t * .1, .19)), cb_ + Vector((0, 0, .36)), .007, HIERRO, 15)
# argolla y contera de la cola
vs = [Vector((math.cos(a) * .085, 1.60 + math.sin(a) * .07, .07)) for a in [math.tau * i / (8 if JUEGO else 24) for i in range(9 if JUEGO else 25)]]
for a, b in zip(vs, vs[1:]):
    palo(a, b, .016, HIERRO, 8)
prisma("contera", [(1.42, .0), (1.56, .0), (1.56, .12), (1.45, .13)], -.22, .22, HIERRO)

# El tubo de bronce, apenas levantado
e = Vector((0, -1, .045)).normalized()
o = Vector((0, .34, .80))
perfil = [(-.10, .012), (-.085, .045), (-.055, .05), (-.035, .03), (-.015, .038), (0, .098), (.012, .14), (.05, .14), (.06, .128), (.34, .122),
          (.35, .134), (.38, .134), (.39, .118), (.66, .112), (.67, .122), (.70, .122), (.71, .104), (1.22, .082), (1.23, .092), (1.25, .092),
          (1.26, .08), (1.33, .08), (1.37, .108), (1.41, .112), (1.43, .098), (1.445, .09)]
torno("tubo", perfil, BRONCE, o, e, 64)
torno("anima", [(1.40, .047), (1.447, .047)], NEGRO, o, e, 40)
m_ = o + e * .56
palo(Vector((-.23, m_.y, m_.z - .02)), Vector((.23, m_.y, m_.z - .02)), .042, BRONCE, 24)
for s in (1, -1):  # asas
    pts = [o + e * d + Vector((s * .035, 0, .108 + h)) for d, h in ((.52, 0), (.55, .055), (.62, .06), (.66, 0))]
    for a, b in zip(pts, pts[1:]):
        palo(a, b, .016, BRONCE, 12)
torno("oido", [(0, .018), (.012, .014)], HIERRO, o + e * .09 + Vector((0, 0, .122)), Vector((0, 0, 1)), 12)
# tornillo de puntería y cuña
palo(Vector((0, .27, .50)), Vector((0, .27, .69)), .022, HIERRO)
palo(Vector((-.11, .27, .56)), Vector((.11, .27, .56)), .011, HIERRO, 10)

# Balas apiladas, cajón de cartuchos, balde y escobillón apoyado
def bala(p, r=.062):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=p, segments=20, ring_count=12)
    b = bpy.context.object
    b.data.materials.append(HIERRO)
    for q in b.data.polygons:
        q.use_smooth = True

base = Vector((-.98, .30, .062))
for capa, n in enumerate(() if JUEGO else (3, 2, 1)):
    for i in range(n):
        for j in range(n):
            bala(base + Vector(((i + capa * .5) * .126, (j + capa * .5) * .126, capa * .098)))
if not JUEGO:  # en el juego la dotación no va: la pieza se mueve sola
    prisma("cajon", [(.95, .0), (1.33, .0), (1.33, .27), (.95, .27)], -1.05, -.48, PINTURA)
    prisma("tapa_cajon", [(.93, .27), (1.35, .27), (1.33, .33), (.95, .33)], -1.07, -.46, PINTURA)
    for x in (-.98, -.55):
        prisma("fleje", [(.925, -.001), (1.355, -.001), (1.355, .333), (.925, .333)], x - .018, x + .018, HIERRO)
    cb = Vector((.92, .62, 0))
    torno("balde", [(0, .12), (.02, .125), (.28, .15), (.30, .148)], MADERA, cb, Vector((0, 0, 1)), 24)
    torno("agua", [(.295, .135), (.301, .134)], NEGRO, cb, Vector((0, 0, 1)), 24)
    for z, r_ in ((.05, .131), (.24, .148)):
        torno("zuncho", [(z - .012, r_), (z + .012, r_ + .002)], HIERRO, cb, Vector((0, 0, 1)), 24)
    a, b = Vector((.80, -.35, .03)), Vector((.98, .85, .05))
    palo(a, b, .019, MADERA, 12)
    torno("lana", [(0, .02), (.02, .055), (.17, .055), (.19, .02)], CUERDA, a + Vector((-.03, -.19, 0)), b - a, 20)
    torno("atacador", [(0, .05), (.11, .05)], MADERA, b, b - a, 20)

# veteado, barro abajo y modificadores
for ob in [ob for ob in esc.collection.all_objects if ob.type == "MESH"]:
    if ob.modifiers:
        bpy.context.view_layer.objects.active = ob
        for m in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    me = ob.data
    col = me.color_attributes.new("tinte", "FLOAT_COLOR", "POINT")
    nom = me.materials[0].name
    mw = ob.matrix_world
    for i, v in enumerate(me.vertices):
        p = mw @ v.co
        g = 1 + .2 * noise.noise(p * 9) + .1 * noise.noise(p * 41)
        k = [g, g, g]
        if nom != "hueco":
            barro = max(0, min(1, (.3 - p.z) / .3)) * (.5 + noise.noise(p * 14))
            barro = max(0, min(.85, barro))
            k = [k[j] * (1 + ((1.5, 1.25, .95)[j] - 1) * barro) for j in range(3)]
        if nom == "bronce":  # pátina verdosa en los rincones
            v_ = max(0, noise.noise(p * 17) - .12) * 1.3
            k = [k[0] * (1 - .5 * v_), k[1] * (1 - .05 * v_), k[2] * (1 + .1 * v_)]
        col.data[i].color = (*k, 1)
    me.color_attributes.active_color_index = 0
    me.color_attributes.render_color_index = 0

if JUEGO:
    import pickle
    partes = {}
    for ob in [ob for ob in esc.collection.all_objects if ob.type == "MESH"]:
        me = ob.data
        me.calc_loop_triangles()
        m_ = me.materials[0]
        base = next(nd for nd in m_.node_tree.nodes if nd.type == "MIX").inputs[6].default_value
        metal = m_.name in ("bronce", "hierro")
        # Las ruedas van aparte, para que giren: alcanza con una, centrada en su eje
        es_rueda = ob.name.split(".")[0] in ("pina", "aro", "rayo", "maza", "suncho")
        if es_rueda and ob.matrix_world.translation.x + sum(v.co.x for v in me.vertices) < 0:
            continue
        lista = partes.setdefault((("rueda" if es_rueda else "canon") + ("_metal" if metal else "_mate"), False), ([], [], [], [], []))
        verts, normales, colores, datos, indices = lista
        mw = ob.matrix_world
        nm = mw.to_3x3().inverted().transposed()
        tinte = me.color_attributes["tinte"].data
        hechos = {}
        for t in me.loop_triangles:
            tri = []
            for j, vi in enumerate(t.vertices):
                n = (nm @ (Vector(t.split_normals[j]))).normalized()
                clave = (vi, round(n.x, 2), round(n.y, 2), round(n.z, 2))
                if clave not in hechos:
                    p = mw @ me.vertices[vi].co
                    c = tinte[vi].color
                    hechos[clave] = len(verts)
                    if es_rueda:
                        p = p - Vector((.56, 0, R))
                    verts.append((p.x * .379, p.z * .379, -p.y * .379))
                    normales.append((n.x, n.z, -n.y))
                    colores.append((base[0] * c[0], base[1] * c[1], base[2] * c[2], 0))
                    datos.append((0, 0, 0, 0))
                tri.append(hechos[clave])
            indices += [tri[0], tri[2], tri[1]]
    with open(SALIDA, "wb") as f:
        pickle.dump(partes, f)
    print("cañón:", {k[0]: len(v[4]) // 3 for k, v in partes.items()})
    sys.exit(0)

bpy.ops.object.select_all(action="DESELECT")
mallas = [ob for ob in esc.collection.all_objects if ob.type == "MESH"]
for ob in mallas:
    ob.select_set(True)
bpy.context.view_layer.objects.active = mallas[0]
bpy.ops.object.join()
print("triángulos:", sum(len(p.vertices) - 2 for p in bpy.context.object.data.polygons))
bpy.ops.export_scene.gltf(filepath=SALIDA, export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True)
