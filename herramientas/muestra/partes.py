"""Se ejecuta al final de soldado.py en modo juego: agrupa las piezas en partes, las acomoda a la postura y las
proporciones de los soldados del juego (scripts/poses.gd), les saca triángulos y las guarda."""
import pickle

PEDIDAS = sys.argv[4].split(",")   # partes que hay que sacar de este hombre
CABEZA_N = next((q for q in PEDIDAS if q.startswith("cabeza_")), "cabeza_x")

PARTE_PUEBLO = {}
if V["pueblo"]:
    exec(open(__file__.replace("soldado.py", "vecinos.py")).read())

# ---- casco de pelo y barba: la piel de esa zona, un poco inflada ----
def cascara(nombre, quiero, grosor):
    o = cuerpo.copy()
    o.data = cuerpo.data.copy()
    o.name = nombre
    esc.collection.objects.link(o)
    o.data.materials.clear()
    o.data.materials.append(PELO)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not quiero(f.calc_center_median())], context="FACES")
    sueltos, vistos = [], set()  # los pedacitos sueltos en la sien, afuera
    for f in bm.faces:
        if f in vistos:
            continue
        isla, cola = [], [f]
        vistos.add(f)
        while cola:
            g = cola.pop()
            isla.append(g)
            for e in g.edges:
                for q in e.link_faces:
                    if q not in vistos:
                        vistos.add(q)
                        cola.append(q)
        if len(isla) < 40:
            sueltos += isla
    bmesh.ops.delete(bm, geom=sueltos, context="FACES")
    if V["pueblo"]:  # el borde del pelo, parejo
        for _ in range(8):
            bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    no = {v: v.normal.copy() for v in bm.verts}
    for v in bm.verts:  # donde aprieta el sombrero, el pelo va chato
        aplasta = 1 if V["mujer"] else 1 - .7 * max(0, min(1, (v.co.z - base_z + .022) / .02))
        v.co += no[v] * (grosor * aplasta * (.35 if v.is_boundary else 1))
    bm.to_mesh(o.data)
    bm.free()
    return o


def es_pelo(co):
    patilla = abs(co.x) > .058 and boca.z - .005 < co.z < ojo_l.z + .02 and co.y > ojo_l.y + .045
    if V["patillas"] and not V["mujer"]:  # patillas de chuleta, delante de la oreja
        patilla = patilla or (abs(co.x) > .05 and boca.z + .03 - .045 * V["patillas"] < co.z < ojo_l.z + .02 and ojo_l.y + .038 < co.y < ojo_l.y + .078)
    oreja = abs(co.x) > (.071 if V["mujer"] else .064) and boca.z - .01 < co.z < ojo_l.z + .025 and co.y < ojo_l.y + .125
    return (co.z > ojo_l.z + (.052 if not V["mujer"] else .05 + .45 * max(0, .06 - abs(co.x))) or (co.y > ojo_l.y + .085 and co.z > boca.z - .005) or patilla or (abs(co.x) > .052 and co.z > ojo_l.z + .012 and co.y > ojo_l.y + .03) or (V["mujer"] and co.z > boca.z + .02 and co.y > ojo_l.y + .045)) and not oreja and co.z > cuello_z


largo_pelo = {"belgrano": .015, "guemes": .019, "valdes": .017, "laserna": .011, "olaneta": .009}.get(V["peinado"], .012 if V["mujer"] else .008)
casco_ = cascara("casco_pelo", es_pelo, largo_pelo)
onda_ = {"valdes": .006, "belgrano": .005, "guemes": .005}.get(V["peinado"], 0 if V["mujer"] else .0025)
casco_.data.update()
for v_, n_ in [(v, v.normal.copy()) for v in casco_.data.vertices]:  # mechas, para que no sea un casco liso
    v_.co += n_ * onda_ * (1 if v_.co.z < base_z - .015 or V["mujer"] else 0) * math.sin(v_.co.x * 260 + 3 * math.sin(v_.co.z * 90)) * math.sin(v_.co.z * 210 + v_.co.y * 170)
if V["barba"] >= 1:
    cascara("casco_barba", lambda c: c.z < boca.z - .006 + max(0, abs(c.x) - .026) * (1.6 if V.get("pelo_barba") else .8) and c.z > boca.z - .075 and c.y < boca.y + .1 and abs(c.x) < .085 and c.z > J["neck"].z - .01, .013 if V["peinado"] else .007)
# cejas y bigote: cintas gruesas apoyadas en la cara (los pelos sueltos de la muestra no llegan al juego)
cejas = {"olaneta": 1.7, "valdes": 1.25, "belgrano": .9, "laserna": 1.0}.get(V["peinado"], .6 if V["mujer"] else 1.3)
for s_, ojo_ in ((1, ojo_l), (-1, ojo_r)):
    pts = [en_cara(ojo_.x + s_ * dx, ojo_.z + dz, .0015) for dx, dz in ((-.019, .0185), (-.006, .0222), (.009, .0252), (.023, .0228))]
    cano("casco_ceja", pts, [.0022 * cejas, .0030 * cejas, .0026 * cejas, .0012], PELO, "head", 5)
BIGOTES = {"fino": (((-.029, .005), (-.013, .0105), (0, .0125), (.013, .0105), (.029, .005)), (.0012, .004, .0036, .004, .0012)),
    "grueso": (((-.036, .001), (-.026, .002), (-.013, .009), (0, .0115), (.013, .009), (.026, .002), (.036, .001)), (.0018, .0058, .0068, .005, .0068, .0058, .0018)),
    "caido": (((-.034, -.030), (-.031, -.012), (-.022, .003), (-.010, .0105), (0, .0115), (.010, .0105), (.022, .003), (.031, -.012), (.034, -.030)), (.001, .0042, .0058, .0058, .004, .0058, .0058, .0042, .001))}
if V["bigote"] > .3:
    pts, radios = BIGOTES[V["bigote_forma"]]
    cano("casco_bigote", [en_cara(dx, boca.z + dz, .001) for dx, dz in pts], radios, PELO, "head", 6)
if V["melena"]:  # el pelo largo de los gauchos, que asoma debajo del sombrero y cae en mechas hasta el cuello
    nuca_ = max(v.co.y for v in cuerpo.data.vertices if v.co.z > ojo_l.z)
    ancho_ = max(abs(v.co.x) for v in cuerpo.data.vertices if v.co.z > ojo_l.z + .02 and v.co.y > ojo_l.y + .06)
    med_ = (nuca_ + ojo_l.y + .03) / 2
    n_, m_ = 34, 7
    vs, fs = [], []
    for j in range(m_):
        t = j / (m_ - 1)
        for k in range(n_):
            u = k / (n_ - 1)
            a = math.radians(84 + 192 * u)
            mecha_ = .5 + .5 * math.sin(k * 2.1 + 1.3 * math.sin(k * .9))
            z = ojo_l.z + .055 - t * (.055 + .062 + V["melena"] + .045 * mecha_)
            infla = -.004 - .1 * ancho_ + .020 * min(1, t * 3) + .008 * math.sin(t * math.pi) + .010 * (mecha_ - .5) * (.4 + t) - .012 * t * t
            vs.append(Vector((math.sin(a) * (ancho_ + infla), med_ - math.cos(a) * (nuca_ - med_ + infla) + .010 * t, z)))
    for j in range(m_ - 1):
        for k in range(n_ - 1):
            a, b = j * n_ + k, j * n_ + k + 1
            fs.append([a, a + n_, b + n_, b])
    o = rigido(objeto("casco_melena", vs, fs, [PELO]), "head")
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .009, 0

for o in [o for o in esc.collection.all_objects if o.type == "MESH"]:
    if o.modifiers:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)

# la piel: cabeza y manos aparte
manos = cuerpo.copy(); manos.data = cuerpo.data.copy(); manos.name = "manos"; esc.collection.objects.link(manos)
for o, quiero in ((manos, lambda c: c.z < escote - .06 and abs(c.x) > .3), (cuerpo, lambda c: c.z > escote - .06 and abs(c.x) < .2)):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not quiero(f.calc_center_median())], context="FACES")
    bm.to_mesh(o.data)
    bm.free()


def parte_de(n):
    n = n.split(".")[0]
    if n == "manos" and V["pueblo"]:
        return "manos_m" if V["mujer"] else "manos_v"
    if V["pueblo"]:
        for pref, p in PARTE_PUEBLO.items():
            if n.startswith(pref):
                return p
        return CABEZA_N if n.startswith(("cuerpo", "helper", "iris", "nina", "casco_")) else None
    for pref, p in (("ad_", n.split("_")[1] if n.startswith("ad_") else ""), ("rollo", "rollo"), ("casaca", "torso"), ("punos", "torso"), ("cuello", "torso"), ("corbatin", "torso"), ("vivo", "torso"), ("boton", "botones"),
                    ("pantalon", "piernas"), ("botas", "piernas"), ("pie", "piernas"), ("manos", "manos"), ("cuerpo", CABEZA_N), ("helper", CABEZA_N),
                    ("iris", CABEZA_N), ("nina", CABEZA_N), ("casco_", CABEZA_N), ("correa", "correaje"), ("placa", "correaje"), ("cinto", "cinturon"),
                    ("hebillita", "mochila"), ("hebilla", "cinturon"), ("faldon", "faldon"), ("chiripa", "chiripa"), ("hombrera", "charreteras"),
                    ("fleco", "flecos"), ("morrion", "morrion"), ("visera", "morrion"), ("chapa", "morrion"), ("pompon", "morrion"), ("cordon", "morrion"),
                    ("escarapela", "gorro"), ("barbijo", "gorro"), ("copa", "sombrero"), ("cinta_s", "sombrero"), ("ala", "sombrero"),
                    ("bicornio", "bicornio"), ("galon", "bicornio"), ("mochila", "mochila"), ("tapa", "mochila"), ("manta", "mochila"), ("atadura", "mochila"),
                    ("tirilla", "mochila"), ("cartuchera", "cartuchera"), ("vaina", "vaina"), ("cantimplora", "cantimplora"), ("zuncho", "cantimplora"),
                    ("poncho", "poncho"), ("faja", "faja"), ("punta_faja", "faja")):
        if n.startswith(pref):
            return p + V["sufijo"] if p + V["sufijo"] in PEDIDAS else p
    return None


# el sombrero que se armó en este hombre
el_gorro = {"morrion": "morrion", "sombrero": "sombrero_alzado" if V["alzado"] else "sombrero", "bicornio": "bicornio"}[V["gorro"]]
grupos = {}
for o in [o for o in esc.collection.all_objects if o.type == "MESH"]:
    p = parte_de(o.name)
    if p in ("gorro", "sombrero", "morrion", "bicornio"):
        p = el_gorro + ("_roto" if V["roto"] else "")
    if p == "botones":
        z = sum((v.co.z for v in o.data.vertices), 0.0) / max(1, len(o.data.vertices))
        x = abs(sum((v.co.x for v in o.data.vertices), 0.0) / max(1, len(o.data.vertices)))
        p = "charreteras" if x > .12 and z > J["l-shoulder"].z - .05 else "torso"
    if p == CABEZA_N and o.name.startswith("casco_"):
        p = CABEZA_N + "+pelo"   # se le sacan triángulos aparte: junto con la piel se la tragaba
    if p and p.split("+")[0] in PEDIDAS:
        desgaste(o) if o.name.split(".")[0] not in ("manos", "cuerpo", "botas" if V["pueblo"] else "manos") else pintar(o, tinte_piel)
        grupos.setdefault(p, []).append(o)

# ---- a las proporciones y la postura del juego (x a un lado, y arriba, z adelante) ----
ALTOS = [(0, 0), (J["l-ankle"].z, .05), (J["l-knee"].z, .253), (J["l-upper-leg"].z, .465), (J["l-shoulder"].z, .785), (J["head"].z, .865), (2.0, .865 + (2.0 - J["head"].z) * .68)]
ANCHOS = [(0, .70), (J["l-knee"].z, .66), (J["l-upper-leg"].z, .62), (J["l-shoulder"].z - .1, .66), (J["l-shoulder"].z, .68), (J["head"].z, .70), (2.0, .70)]
def tramo(t, x):
    if x <= t[0][0]:
        return t[0][1] + (x - t[0][0]) * .5
    for (a, va), (b, vb) in zip(t, t[1:]):
        if x <= b:
            return va + (vb - va) * (x - a) / (b - a)
    return t[-1][1]


def a_juego(v):  # el tronco, la cabeza y las piernas
    k = tramo(ANCHOS, v.z)
    if V["pueblo"] and v.z < J["l-upper-leg"].z:  # las piernas derechas, debajo de la cadera
        cad, rod, tob = J["l-upper-leg"], J["l-knee"], J["l-ankle"]
        a_, b_ = (cad, rod) if v.z > rod.z else (rod, tob)
        jx = a_.x + (b_.x - a_.x) * min(1, (a_.z - v.z) / (a_.z - b_.z))
        corre = max(0, k * jx - .06) * min(1, (cad.z - v.z) / .12) * min(1, abs(v.x) / .04)
        return Vector((v.x * k - math.copysign(corre, v.x), tramo(ALTOS, v.z), -(v.y - J["l-shoulder"].y) * k * .9))
    return Vector((v.x * k, tramo(ALTOS, v.z), -(v.y - J["l-shoulder"].y) * k * (.95 if v.z > 1.0 else .9)))


def en_juego(v):  # un punto de MakeHuman tal cual, para las articulaciones
    return a_juego(v)


BRAZO_JUEGO = {}
for l, s in (("l", 1), ("r", -1)):
    BRAZO_JUEGO[l] = (Vector((s * .128, .785, 0)), Vector((s * .1867, .632, -.0197)), Vector((s * .21, .475, 0)))


def tramo_brazo(v, l, cual):
    a, b = (J[l + "-shoulder"], J[l + "-elbow"]) if cual == 0 else (J[l + "-elbow"], J[l + "-hand"])
    a2, b2 = BRAZO_JUEGO[l][cual], BRAZO_JUEGO[l][cual + 1]
    d, d2 = b - a, b2 - a2
    t = (v - a).dot(d) / d.length_squared
    radial = v - a - d * t
    dj = Vector((d.x, d.z, -d.y)).normalized()      # el hueso de MakeHuman, en los ejes del juego
    rj = Vector((radial.x, radial.z, -radial.y))
    R = dj.rotation_difference(d2.normalized())
    largo = min(t, 1.0) if cual == 0 else t
    extra = 0.0
    if cual == 1 and t > 1:     # la mano no se estira: conserva su largo
        largo, extra = 1.0, (t - 1) * d.length * .66
    return a2 + d2 * largo + d2.normalized() * extra + (R @ rj) * .66


H = {"PELVIS": 0, "TORSO": 1, "CABEZA": 2, "BRAZO_D": 3, "ANTE_D": 4, "BRAZO_I": 5, "ANTE_I": 6, "MUSLO_D": 7, "PIERNA_D": 8,
     "MUSLO_I": 9, "PIERNA_I": 10, "PIE_D": 11, "PIE_I": 12, "ARMA": 13, "GORRO": 14, "MANO_D": 32, "MANO_I": 33, "DEDOS_D": 34, "DEDOS_I": 35}


def hueso_de(g):
    lado = "I" if g.endswith("_l") else "D"
    if g.startswith("pelvis"): return [("PELVIS", 1)]
    if g.startswith("spine_01"): return [("PELVIS", .6), ("TORSO", .4)]
    if g.startswith(("spine", "clavicle", "breast")): return [("TORSO", 1)]
    if g.startswith("neck"): return [("TORSO", .5), ("CABEZA", .5)]
    if g.startswith("head"): return [("CABEZA", 1)]
    if g.startswith("upperarm"): return [("BRAZO_" + lado, 1)]
    if g.startswith("lowerarm"): return [("ANTE_" + lado, 1)]
    if g.startswith(("hand", "thumb")): return [("MANO_" + lado, 1)]
    if g.startswith(("index", "middle", "ring", "pinky")): return [("DEDOS_" + lado, 1)]
    if g.startswith("thigh"): return [("MUSLO_" + lado, 1)]
    if g.startswith("calf"): return [("PIERNA_" + lado, 1)]
    if g.startswith(("foot", "ball", "toe")): return [("PIE_" + lado, 1)]
    return [("PELVIS", 1)]


# ---- los dedos se cierran antes de acomodar, falange por falange, como agarrando un caño ----
DEDOS = {"index": 2, "middle": 3, "ring": 4, "pinky": 5}
CIERRA = (52, 72, 50) if not V["pueblo"] else (16, 24, 16)     # cuánto dobla cada falange, en grados
def cerrar_mano(o):
    nombres = [g.name for g in o.vertex_groups]
    for l, s in (("l", 1), ("r", -1)):
        jt = lambda d, i: J["%s-finger-%d-%d" % (l, d, i)]
        muneca_ = J[l + "-hand"]
        frente = (jt(3, 1) - muneca_).normalized()
        costado = (jt(2, 1) - jt(5, 1)).normalized()            # del meñique al índice
        palma = frente.cross(costado).normalized() * s
        if palma.dot((jt(1, 2) - jt(3, 1))) < 0:                # la palma mira para el lado del pulgar
            palma = -palma
        mats = {}
        for d, n in DEDOS.items():
            m = Matrix.Identity(4)
            for i, g in enumerate(CIERRA):
                p = m @ jt(n, i + 1)
                eje = (m.to_3x3() @ (jt(n, 4) - jt(n, 1)).normalized()).cross(palma if i == 0 else m.to_3x3() @ palma).normalized()
                m = Matrix.Translation(p) @ Matrix.Rotation(math.radians(g), 4, eje) @ Matrix.Translation(-p) @ m
                mats["%s_%02d_%s" % (d, i + 1, l)] = m
        # el pulgar cruza por delante de los dedos
        m = Matrix.Identity(4)
        for i, (hacia, g) in enumerate(((palma, PULGAR[0]), (-costado, PULGAR[1]), (-costado * .8 - frente * .6, PULGAR[2]))):
            p = m @ jt(1, i + 1)
            d_ = (m @ jt(1, i + 2) - p).normalized()
            eje = d_.cross(hacia).normalized()
            m = Matrix.Translation(p) @ Matrix.Rotation(math.radians(g), 4, eje) @ Matrix.Translation(-p) @ m
            mats["thumb_%02d_%s" % (i + 1, l)] = m
        for v in o.data.vertices:
            if v.co.x * s < .3:
                continue
            q, tot = Vector((0, 0, 0)), 0
            for g in v.groups:
                q += (mats[nombres[g.group]] @ v.co if nombres[g.group] in mats else v.co) * g.weight
                tot += g.weight
            if tot:
                v.co = q / tot
        # dónde queda el hueco del puño y hacia dónde va lo que agarra, en las medidas del juego
        if l not in PUNOS:
            pts = [mats["%s_%02d_%s" % (d, i, l)] @ jt(DEDOS[d], i + 1) for d in ("middle", "ring") for i in (1, 2, 3)] + [jt(3, 1), jt(4, 1)]
            c = sum(pts, Vector()) / len(pts)
            PUNOS[l] = [tuple(tramo_brazo(x, l, 1)) for x in (c - costado * .02, c + costado * .02, jt(3, 1) - palma * .0, jt(3, 1) + palma * .02)]
        o.data.update()
PULGAR = (18, 38, 40) if not V["pueblo"] else (6, 10, 10)
PUNOS = {}


SALIDA_PARTES = {}
ROLES = {"pano_casaca": 1, "pano_rojo": 2, "lienzo": 3, "piel": 4, "pelo": 5, "poncho": 6, "poncho_banda": 7, "sombrero": 8, "faja": 9, "pano_chiripa": 14, "cuero_bota": 15, "escarapela1": 10, "escarapela2": 11,
         "p_chaleco": 20, "p_pollera": 21, "p_guarda": 22, "p_rebozo": 23, "p_delantal": 24, "p_faja": 25, "banda_a": 26, "banda_b": 27}
BRILLO = {"bronce": .8, "hierro": .85, "oro": .85, "cuero_negro": .4, "cuero_bota": .35, "ojo": .6, "iris": .6, "nina": .6}
CUAL = {"torso": 1500, "piernas": 900, "manos": 1000, "correaje": 640, "cinturon": 90, "faldon": 520, "chiripa": 220, "charreteras": 140, "flecos": 220, "torso_roto": 1900, "piernas_roto": 1100, "piernas_jinete": 1100, "correaje_roto": 260, "rollo": 420, "morrion_roto": 260, "elite": 760, "gorra": 420, "vincha": 130,
        "bordado": 420, "banda": 520, "estrella": 160, "medallas": 220, "tambor": 760,
        "morrion": 330, "sombrero": 300, "sombrero_alzado": 300, "bicornio": 300, "mochila": 320, "cartuchera": 90, "vaina": 80, "cantimplora": 100,
        "poncho": 4000, "faja": 130, "camisa": 1300, "blusa": 1400, "piernas_v": 800, "piernas_m": 700, "manos_v": 800, "manos_m": 800, "chaleco": 500,
        "corpino": 420, "faja_v": 400, "faja_m": 400, "pollera": 4000, "delantal": 400, "rebozo": 4000, "rebozo_cabeza": 1200, "trenza": 420, "trenzas": 640, "rodete": 200, "panuelo": 160}
LIN = lambda c: ((c / 12.92) if c <= .04045 else ((c + .055) / 1.055) ** 2.4)

for nombre, obs in grupos.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        if not o.data.color_attributes.get("tinte"):
            desgaste(o)
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    junto = bpy.context.object
    meta = CUAL.get(nombre, 2100 if nombre.startswith("cabeza") else 200)
    niveles = [(nombre, False, 1.0), (nombre, True, .26)]
    if nombre.endswith("+pelo"):
        meta = 1300 if V["melena"] else 900
    if nombre.startswith("cabeza") or nombre in ("manos", "manos_v", "manos_m", "bicornio", "sombrero_alzado", "gorra", "medallas", "estrella"):
        niveles.append((nombre + "_fino", False, 4.0))  # la de los primeros planos: generales y diálogos
    for como, lejos, k in niveles:
        o = junto.copy(); o.data = junto.data.copy(); esc.collection.objects.link(o)
        if nombre.startswith("manos"):
            cerrar_mano(o)
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        if tris > meta * k:
            m = o.modifiers.new("d", "DECIMATE")
            m.ratio = meta * k / tris
            m.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="d")
        me = o.data
        me.calc_loop_triangles()
        grupos_v = [g.name for g in o.vertex_groups]
        tinte = me.color_attributes["tinte"].data
        nl = me.corner_normals
        hechos, verts, normales, colores, datos, indices = {}, [], [], [], [], []
        for t in me.loop_triangles:
            mat_ = me.materials[t.material_index] if me.materials else None
            mn = mat_.name if mat_ else "piel"
            tri = []
            for li, vi in zip(t.loops, t.vertices):
                clave = (vi, mn)
                if clave not in hechos:
                    v = me.vertices[vi]
                    peso = {}
                    for g in v.groups:
                        for h, w in hueso_de(grupos_v[g.group]):
                            peso[h] = peso.get(h, 0) + w * g.weight
                    if nombre in ("morrion", "sombrero", "sombrero_alzado", "bicornio", "morrion_roto", "gorra"):
                        peso = {"GORRO": 1}
                    if nombre.startswith("cabeza"):
                        peso = {"CABEZA": 1} if v.co.z > J["neck"].z + .03 else {"CABEZA": .5, "TORSO": .5}
                    if not peso:
                        peso = {"TORSO": 1}
                    orden = sorted(peso.items(), key=lambda x: -x[1])[:2]
                    total = sum(w for _, w in orden)
                    # posición: los huesos del brazo tienen su propia transformación; el resto va con el cuerpo
                    p = Vector((0, 0, 0))
                    for h, w in orden:
                        if h.startswith(("BRAZO", "ANTE", "MANO", "DEDOS")) and not nombre.startswith(("cabeza", "poncho")):
                            l = "l" if h.endswith("_I") else "r"
                            q = tramo_brazo(v.co, l, 0 if h.startswith("BRAZO") else 1)
                        else:
                            q = a_juego(v.co)
                        p += q * (w / total)
                    n = v.normal
                    rol = ROLES.get(mn, 0)
                    c = tinte[vi].color
                    if mat_ and rol == 0:
                        base = next(nd for nd in mat_.node_tree.nodes if nd.type == "MIX").inputs[6].default_value
                        col = (base[0] * c[0], base[1] * c[1], base[2] * c[2])
                    else:
                        col = (c[0], c[1], c[2])
                    hechos[clave] = len(verts)
                    verts.append((p.x, p.y, p.z))
                    normales.append((n.x, n.z, -n.y))
                    colores.append((col[0], col[1], col[2], rol))
                    b = orden[1] if len(orden) > 1 else orden[0]
                    datos.append((H[orden[0][0]], H[b[0]], (orden[1][1] / total) if len(orden) > 1 else 0.0, BRILLO.get(mn, 0.0)))
                tri.append(hechos[clave])
            indices += [tri[0], tri[2], tri[1]]
        SALIDA_PARTES[(como, lejos)] = (verts, normales, colores, datos, indices)
        bpy.data.objects.remove(o)
# el pelo vuelve a su cabeza
for clave in [k for k in SALIDA_PARTES if "+pelo" in k[0]]:
    pelo = SALIDA_PARTES.pop(clave)
    casa = SALIDA_PARTES[(clave[0].replace("+pelo", ""), clave[1])]
    n0 = len(casa[0])
    for i in range(4):
        casa[i].extend(pelo[i])
    casa[4].extend(n0 + j for j in pelo[4])
grupos = {k: v for k, v in grupos.items() if "+pelo" not in k}
with open(SALIDA, "wb") as f:
    pickle.dump(SALIDA_PARTES, f)
print("partes: puños", PUNOS)
print("partes:", " ".join("%s=%d/%d" % (n, len(SALIDA_PARTES[(n, False)][4]) // 3, len(SALIDA_PARTES[(n, True)][4]) // 3) for n in grupos))
