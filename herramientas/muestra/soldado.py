"""Arma la muestra del soldado (fusilero patriota, hacia 1816) en Blender y la guarda como .glb.

    pip install bpy numpy
    git clone --depth 1 https://github.com/makehumancommunity/mpfb2   (cuerpo base, CC0)
    python herramientas/muestra/soldado.py <carpeta mpfb2> <salida.glb> [variante]

Variantes: patriota (fusilero), realista, miliciano, artillero, tambor, belgrano, guemes,
jefe_realista, jinete_patriota, jinete_realista, jinete_miliciano.
"""
import sys, json, gzip, math, random
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

DATOS = sys.argv[1] + "/src/mpfb/data/"
SALIDA = sys.argv[2]
# ---------- variantes: qué lleva cada uno y de qué colores ----------
AZUL, ROJO, CREMA = (34, 43, 68), (122, 34, 32), (196, 184, 156)
BASE = dict(semilla=7, casaca=AZUL, vivo=ROJO, pantalon=CREMA, pelo=(36, 24, 17), gorro="morrion", poncho=None, banda=None,
    sombrero=(46, 36, 30), mochila=True, correaje=True, arma="fusil", jefe=False, montado=False, barba=.85, bigote=1.0,
    rasgos={}, peinado=None, alzado=False, claro=1.0, iris=(58, 36, 22), faja=None, botas_altas=False, chiripa=False, botas=(34, 29, 27), escarapela=((116, 172, 223), (228, 224, 212)),
    cuerpo=(.6, .15, .25), gordo=0.0, pueblo=False, mujer=False, edad="young", vejez=0.0, melena=0.0, bigote_forma="fino", curtido=.6,
    patillas=.35, roto=False, sufijo="", extras=())
# Los criollos del norte: pómulos altos, nariz fuerte, ojos entornados por el sol
GAUCHO = {"cheek/?-cheek-bones-incr": .55, "cheek/?-cheek-volume-decr": .35, "nose/nose-hump-incr": .35, "nose/nose-scale-depth-incr": .25, "eyes/?-eye-height2-decr": .5,
    "eyebrows/eyebrows-trans-down": .35, "chin/chin-bones-incr": .35, "head/head-rectangular": .25, "mouth/mouth-laugh-lines-in": .5}
# La gente del pueblo (la ropa está en vecinos.py): sin uniforme, con la camisa abierta y alpargatas
PUEBLO = dict(pueblo=True, gorro="sombrero", mochila=False, correaje=False, arma="", botas=(120, 92, 62))
VECINA = dict(PUEBLO, mujer=True, barba=0.0, bigote=0.0)
JEFE = dict(jefe=True, gorro="bicornio", mochila=False, correaje=False, arma="sable", botas_altas=True, barba=.15, bigote=0.0)
JINETE = dict(montado=True, mochila=False, arma="sable", botas_altas=True)
VARIANTES = {
    "patriota": dict(rasgos=dict(GAUCHO, **{"nose/nose-width2-incr": .3}), vejez=.25, cuerpo=(.45, .1, .45), bigote_forma="grueso", patillas=1.0,
        extras=("elite", "gorra", "vincha", "bordado", "banda", "estrella", "medallas")),
    "realista": dict(rasgos=dict(GAUCHO, **{"nose/nose-point-down": .35, "head/head-oval": .3}), vejez=.12, bigote_forma="caido", patillas=1.0, semilla=11, casaca=(126, 38, 34), vivo=(214, 200, 164), pantalon=(190, 186, 172), pelo=(52, 34, 20),
        escarapela=((150, 30, 28), (150, 30, 28)), cuerpo=(.9, 0, .1), barba=.6, bigote=.7),
    "miliciano": dict(rasgos=dict(GAUCHO, **{"nose/nose-scale-vert-incr": .3}), vejez=.35, melena=.075, bigote_forma="grueso", pelo_barba=True, semilla=23, casaca=(150, 138, 112), pantalon=(104, 88, 66), poncho=(70, 108, 140), banda=(206, 190, 150),
        gorro="sombrero", mochila=False, chiripa=True, botas=(112, 82, 54), botas_altas=True, barba=1.0, cuerpo=(.45, .15, .4)),
    "artillero": dict(rasgos={"head/head-square": .4, "cheek/?-cheek-bones-incr": .3, "eyes/?-eye-height2-decr": .35, "nose/nose-flaring-incr": .4}, vejez=.2, claro=.8, bigote_forma="grueso", semilla=31, casaca=(28, 34, 52), pantalon=(30, 36, 54), arma="lanada", mochila=False, pelo=(24, 16, 12),
        cuerpo=(.3, .6, .1), gordo=.35, barba=.9),
    "tambor": dict(rasgos={"head/head-oval": .4, "cheek/?-cheek-bones-incr": .3, "eyes/?-eye-height2-decr": .2}, curtido=.2, patillas=0, extras=("tambor",), semilla=41, casaca=ROJO, vivo=(40, 52, 92), pantalon=(40, 48, 74), arma="tambor", mochila=False,
        barba=0.0, bigote=0.0, cuerpo=(.6, .1, .3)),
    "belgrano": dict(JEFE, semilla=51, casaca=(26, 32, 52), vivo=ROJO, pelo=(96, 62, 36), faja=(116, 172, 223),
        cuerpo=(1.0, 0, 0), barba=0.0, peinado="belgrano", claro=1.07, iris=(62, 80, 94),
        rasgos={"head/head-oval": .7, "nose/nose-scale-vert-incr": .45, "nose/nose-point-down": .35, "nose/nose-hump-incr": .3,
                "nose/nose-width2-decr": .45, "nose/nose-scale-depth-incr": .3, "mouth/mouth-scale-horiz-decr": .35, "mouth/mouth-upperlip-volume-decr": .4,
                "chin/chin-prominent-incr": .25, "chin/chin-width-decr": .2, "forehead/forehead-scale-vert-incr": .4, "cheek/?-cheek-volume-incr": .25,
                "eyes/?-eye-height2-decr": .35, "eyes/?-eye-eyefold-down": .3}),
    "guemes": dict(JEFE, semilla=61, casaca=(30, 36, 58), poncho=(140, 32, 28), banda=(30, 26, 28), gorro="sombrero",
        sombrero=(40, 30, 24), alzado=True, pelo=(22, 15, 11), barba=1.0, bigote=1.0, pelo_barba=True, cuerpo=(.8, 0, .2),
        peinado="guemes", rasgos={"head/head-rectangular": .35, "head/head-oval": .35, "nose/nose-scale-vert-incr": .5, "nose/nose-hump-incr": .5,
                "nose/nose-scale-depth-incr": .25, "cheek/?-cheek-bones-incr": .45, "cheek/?-cheek-volume-decr": .4, "chin/chin-bones-incr": .4,
                "eyebrows/eyebrows-trans-down": .5, "eyes/?-eye-height2-decr": .45, "eyes/?-eye-push1-in": .3, "forehead/forehead-scale-vert-incr": .2}),
    "jefe_realista": dict(JEFE, semilla=71, casaca=(30, 34, 60), vivo=(150, 36, 34), pantalon=(200, 192, 170),
        pelo=(150, 142, 132), faja=(160, 34, 30), escarapela=((150, 30, 28), (150, 30, 28)), cuerpo=(1.0, 0, 0), gordo=.3),
    "jinete_patriota": dict(JINETE, semilla=81, pantalon=(34, 43, 68), cuerpo=(.5, .2, .3)),
    "jinete_realista": dict(JINETE, semilla=91, casaca=(126, 38, 34), vivo=(214, 200, 164), pantalon=(70, 66, 60),
        escarapela=((150, 30, 28), (150, 30, 28)), cuerpo=(.9, 0, .1)),
    "jinete_miliciano": dict(JINETE, semilla=97, casaca=(150, 138, 112), pantalon=(104, 88, 66), poncho=(140, 32, 28),
        banda=(30, 26, 28), gorro="sombrero", chiripa=True, botas=(112, 82, 54), barba=1.0, cuerpo=(.45, .15, .4)),
}
VARIANTES.update({
    # Las otras caras de la tropa
    "gaucho_viejo": dict(semilla=121, rasgos=dict(GAUCHO, **{"nose/nose-point-down": .4, "chin/chin-prominent-incr": .3}), vejez=.85, cuerpo=(.55, 0, .45), melena=.06, barba=.5, bigote_forma="caido", patillas=1.0,
        pelo=(150, 144, 136), curtido=1.0),
    "moreno": dict(semilla=127, rasgos={"cheek/?-cheek-bones-incr": .3, "eyes/?-eye-height2-decr": .3, "head/head-oval": .3, "chin/chin-bones-incr": .3}, vejez=.15, cuerpo=(.05, .95, 0), claro=.5, barba=.3, bigote=.8, pelo=(18, 14, 12)),
    "coya": dict(semilla=131, rasgos={"cheek/?-cheek-bones-incr": .8, "nose/nose-hump-incr": .5, "nose/nose-width2-incr": .3, "eyes/?-eye-height2-decr": .45, "head/head-square": .3, "mouth/mouth-laugh-lines-in": .4},
        vejez=.4, cuerpo=(.05, 0, .95), claro=.86, barba=0.0, bigote=0.0, patillas=0, melena=.085, curtido=.9, pelo=(20, 15, 13)),
    # Los enlistados: el uniforme roto y remendado, sin cuello, y las piernas al aire
    "enlistado": dict(semilla=137, roto=True, sufijo="_roto", vivo=ROJO),
    "jinete": dict(JINETE, semilla=81, sufijo="_jinete"),
    # Los jefes, cada uno con su cara
    "jugador": dict(JEFE, semilla=141, pelo=(40, 27, 19), cuerpo=(.8, 0, .2), peinado="jugador", bigote=.8, barba=.45, bigote_forma="fino", patillas=1.0, vejez=.1,
        rasgos={"cheek/?-cheek-bones-incr": .35, "chin/chin-bones-incr": .5, "head/head-rectangular": .3, "eyes/?-eye-height2-decr": .3, "nose/nose-hump-incr": .2}),
    # Olañeta: comerciante vasco metido a general; macizo, de cuello ancho, cejas y patillas negras
    "olaneta": dict(JEFE, semilla=143, pelo=(34, 25, 20), cuerpo=(1.0, 0, 0), gordo=.55, peinado="olaneta", barba=.8, patillas=1.6, vejez=.45, curtido=.7, iris=(48, 32, 20),
        rasgos={"head/head-square": .7, "head/head-fat-incr": .5, "chin/chin-width-incr": .6, "chin/chin-jaw-drop-incr": .3, "nose/nose-width2-incr": .5, "nose/nose-volume-incr": .3, "eyebrows/eyebrows-trans-down": .7,
                "eyes/?-eye-bag-incr": .5, "neck/neck-double-incr": .6, "mouth/mouth-angles-down": .2, "eyes/?-eye-height2-decr": .4}),
    # La Serna: el virrey, cerca de los cincuenta; cara larga, nariz fina y pelo cano peinado hacia adelante
    "laserna": dict(JEFE, semilla=147, pelo=(186, 180, 172), cuerpo=(1.0, 0, 0), peinado="laserna", barba=0.0, patillas=1.0, vejez=.6, claro=1.06, iris=(84, 98, 104), curtido=.35,
        rasgos={"head/head-oval": .6, "head/head-scale-vert-incr": .4, "nose/nose-scale-vert-incr": .6, "nose/nose-hump-incr": .7, "nose/nose-width2-decr": .4, "cheek/?-cheek-volume-decr": .5, "chin/chin-prominent-incr": .4,
                "forehead/forehead-scale-vert-incr": .5, "mouth/mouth-upperlip-volume-decr": .6, "mouth/mouth-lowerlip-volume-decr": .3, "eyes/?-eye-eyefold-down": .4}),
    # Valdés: joven, flaco y curtido por las marchas; bigote y pelo enrulado
    "valdes": dict(JEFE, semilla=149, pelo=(70, 44, 26), cuerpo=(1.0, 0, 0), peinado="valdes", barba=.7, bigote=1.0, bigote_forma="grueso", patillas=1.3, vejez=.12, curtido=.9, iris=(74, 60, 34), gorro="sombrero",
        rasgos={"head/head-triangular": .5, "cheek/?-cheek-volume-decr": .8, "cheek/?-cheek-bones-incr": .5, "nose/nose-scale-depth-incr": .4, "nose/nose-point-up": .2, "chin/chin-triangle": .5, "eyes/?-eye-scale-incr": .2,
                "eyebrows/eyebrows-angle-up": .4, "head/head-scale-horiz-decr": .3}),
    "vecino": dict(PUEBLO, semilla=101, pelo=(36, 24, 17), cuerpo=(.45, .1, .45)),
    "viejo": dict(PUEBLO, semilla=103, edad="old", pelo=(150, 144, 136), barba=1.0, bigote=1.0, pelo_barba=True, cuerpo=(.6, 0, .4)),
    "vecina": dict(VECINA, semilla=107, cuerpo=(.45, .05, .5), rasgos={"head/head-oval": .5, "mouth/mouth-lowerlip-volume-incr": .3}),
    "vecina2": dict(VECINA, semilla=109, cuerpo=(.8, .1, .1), rasgos={"head/head-round": .4}),
    "vieja": dict(VECINA, semilla=113, edad="old", pelo=(146, 140, 134), cuerpo=(.4, .1, .5), gordo=.4),
})
VARIANTE = sys.argv[3] if len(sys.argv) > 3 else "patriota"
# Modo juego (lo usa herramientas/armar_modelos.py): sin pelo de a uno y con menos detalle; sale en partes
JUEGO = len(sys.argv) > 4
V = dict(BASE, **VARIANTES[VARIANTE])
random.seed(V["semilla"])

# ---------- cuerpo base ----------
verts, caras, grupo = [], {}, None
for l in open(DATOS + "3dobjs/base.obj"):
    p = l.split()
    if not p:
        continue
    if p[0] == "v":
        verts.append([float(x) for x in p[1:4]])
    elif p[0] == "g":
        grupo = p[1]
    elif p[0] == "f":
        caras.setdefault(grupo, []).append([int(x.split("/")[0]) - 1 for x in p[1:]])
verts = np.array(verts)


def target(nombre, peso):
    for l in gzip.open(DATOS + "targets/" + nombre + ".target.gz", "rt"):
        p = l.split()
        if len(p) == 4 and not l.startswith("#"):
            verts[int(p[0])] += peso * np.array([float(x) for x in p[1:]])


# Hombre joven, criollo (mezcla), delgado y curtido
_sexo = "female" if V["mujer"] else "male"
EDADES = [(V["edad"], 1.0 - V["vejez"]), ("old", V["vejez"])]   # la vejez arruga y afloja la cara
for _e, _k in EDADES:
    if not _k:
        continue
    for _n, _w in zip(("caucasian", "african", "asian"), V["cuerpo"]):
        if _w:
            target("macrodetails/%s-%s-%s" % (_n, _sexo, _e), _w * _k)
    target("macrodetails/universal-%s-%s-averagemuscle-averageweight" % (_sexo, _e), (1.0 - V["gordo"]) * _k)
    if V["gordo"]:
        target("macrodetails/universal-%s-%s-averagemuscle-maxweight" % (_sexo, _e), V["gordo"] * _k)
for _n, _w in V["rasgos"].items():
    for _l in (("l", "r") if "?" in _n else ("",)):
        target(_n.replace("?", _l), _w)

def punto(g):
    ids = sorted({i for c in caras[g] for i in c})
    return verts[ids].mean(axis=0)

piso = punto("joint-ground")[1]
def aB(p):  # de MakeHuman (decímetros, Y arriba) a Blender (metros, Z arriba, mira hacia -Y)
    return Vector((p[0] * .1, -p[2] * .1, (p[1] - piso) * .1))

J = {g[6:]: aB(punto(g)) for g in caras if g.startswith("joint-")}

# ---------- escena y esqueleto ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
esc = bpy.context.scene
rig = json.load(open(DATOS + "rigs/standard/rig.game_engine.json"))
pesos = json.load(open(DATOS + "rigs/standard/weights.game_engine.json"))["weights"]

MATS = {}
def mat(nombre, color, rugoso=.85, metal=0.0, veteado=False):
    if nombre not in MATS:
        m = bpy.data.materials.new(nombre)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        lin = [((c / 255) / 12.92 if c / 255 <= .04045 else ((c / 255 + .055) / 1.055) ** 2.4) for c in color]
        b.inputs["Base Color"].default_value = (*lin, 1)
        b.inputs["Roughness"].default_value = rugoso
        b.inputs["Metallic"].default_value = metal
        att = m.node_tree.nodes.new("ShaderNodeVertexColor")
        att.layer_name = "tinte"
        mix = m.node_tree.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1
        mix.inputs[6].default_value = (*lin, 1)
        m.node_tree.links.new(att.outputs["Color"], mix.inputs[7])
        m.node_tree.links.new(mix.outputs[2], b.inputs["Base Color"])
        MATS[nombre] = m
    return MATS[nombre]

PANO_AZUL = mat("pano_azul", (34, 43, 68), .95)
PANO_CASACA = mat("pano_casaca", V["casaca"], .95)
PANO_ROJO = mat("pano_rojo", V["vivo"], .93)
LIENZO = mat("lienzo", V["pantalon"], .92)
PONCHO = mat("poncho", V["poncho"] or (0, 0, 0), .96)
BANDA = mat("poncho_banda", V["banda"] or (0, 0, 0), .96)
SOMBRERO = mat("sombrero", V["sombrero"], .85)
BOTA = mat("cuero_bota", V["botas"], .5)
FAJA = mat("faja", V["faja"] or (228, 224, 212), .9)
ORO = mat("oro", (206, 166, 80), .34, .9)
CUERO_BLANCO = mat("cuero_blanco", (204, 196, 174), .6)
CUERO_NEGRO = mat("cuero_negro", (34, 29, 27), .45)
CUERO_PARDO = mat("cuero_pardo", (96, 62, 38), .55)
FIELTRO = mat("fieltro", (28, 26, 28), .8)
PIEL = mat("piel", (176, 122, 90), .52)
PELO = mat("pelo", V["pelo"], .75)
OJO = mat("ojo", (196, 184, 170), .2)
IRIS = mat("iris", V["iris"], .15)
LABIO = mat("labio", (146, 86, 72), .45)
BRONCE = mat("bronce", (178, 138, 70), .38, .9)
HIERRO = mat("hierro", (118, 116, 112), .34, .95)
MADERA = mat("madera", (78, 48, 30), .5)
CELESTE = mat("celeste", (116, 172, 223), .8)
BLANCO = mat("blanco", (228, 224, 212), .8)
MANTA = mat("manta", (124, 92, 64), .97)


def objeto(nombre, vs, fs, mats, idx=None, suave=True):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    me.update()
    o = bpy.data.objects.new(nombre, me)
    esc.collection.objects.link(o)
    for m in mats:
        me.materials.append(m)
    for i, p in enumerate(me.polygons):
        p.use_smooth = suave
        if idx:
            p.material_index = idx[i]
    return o


# Cuerpo: la piel con sus pesos
cuerpo_ids = sorted({i for c in caras["body"] for i in c})
nuevo = {v: k for k, v in enumerate(cuerpo_ids)}
cuerpo = objeto("cuerpo", [aB(verts[i]) for i in cuerpo_ids], [[nuevo[i] for i in c] for c in caras["body"]], [PIEL])
for hueso, lista in pesos.items():
    g = cuerpo.vertex_groups.new(name=hueso)
    for i, w in lista:
        if i in nuevo:
            g.add([nuevo[i]], w, "REPLACE")

# ---------- cortes para que los bordes de la ropa queden prolijos ----------
cintura = J["pelvis"].z + .085
boca_bota = J["l-knee"].z + (.075 if V["botas_altas"] else -.035) if not V["pueblo"] else J["l-ankle"].z + .055
if V["roto"]:
    boca_bota = J["l-ankle"].z + .15
cuello_z = J["neck"].z + .022
def muneca(lado):
    a, b = J[lado + "-elbow"], J[lado + "-hand"]
    return b.lerp(a, .06), (b - a).normalized()

bm = bmesh.new()
bm.from_mesh(cuerpo.data)
def cortar(co, no, cerca=None):
    geo = [f for f in bm.faces if cerca is None or cerca(f.calc_center_median())]
    es = {e for f in geo for e in f.edges}
    vs = {v for f in geo for v in f.verts}
    bmesh.ops.bisect_plane(bm, geom=list(vs) + list(es) + geo, plane_co=co, plane_no=no)

cortar(Vector((0, 0, cintura)), Vector((0, 0, 1)), lambda c: abs(c.x) < .28)
cortar(Vector((0, 0, boca_bota)), Vector((0, 0, 1)))
escote = cuello_z - (.05 if V["pueblo"] else .024)
cortar(Vector((0, 0, escote)), Vector((0, 0, 1)), lambda c: abs(c.x) < .2)
for lado, s in (("l", 1), ("r", -1)):
    co, no = muneca(lado)
    for d in (0, .075):
        cortar(co - no * d, no, lambda c: c.x * s > .3)
bm.to_mesh(cuerpo.data)
bm.free()


def peso_de(o, v, prefijos):
    return sum(g.weight for g in v.groups if o.vertex_groups[g.group].name.startswith(prefijos))


def rasgado(c, k=1.0):
    """Cuánto entra o sale un borde deshilachado en ese lugar."""
    a = math.atan2(c.y, abs(c.x) - .1)
    return k * (.022 * math.sin(a * 5 + c.x * 9) + .016 * math.sin(a * 11 + 2) + .01 * math.sin(a * 23))


def zona(c, p):
    """Qué prenda tapa esta cara. c es el centro y p el vértice representativo."""
    brazo = abs(c.x) > .17 and c.z > J["pelvis"].z - .1
    if V["pueblo"] and c.z < cintura + .08 and abs(c.x) < .27:  # la cadera, que en las mujeres es más ancha
        brazo = False
    if brazo:
        co, no = muneca("l" if c.x > 0 else "r")
        t = (c - co).dot(no)
        if V["roto"] and c.x < 0 and t > -.13 + rasgado(Vector((c.z * 6, c.y * 6, 0)), 1.2) and abs(c.x) > .3:
            return "piel"   # la manga derecha, arrancada
        if t > 0 and abs(c.x) > .3:
            return "piel"
        return "puno" if t > -.075 and abs(c.x) > .3 else "casaca"
    if c.z > escote:
        return "piel"
    if c.z > cintura:
        return "casaca"
    if c.z > boca_bota:
        return "pantalon"
    return "bota"


def prenda(nombre, material, quiero, grosor, suavizar=0, arrugas=0.0, factor=.5):
    o = cuerpo.copy()
    o.data = cuerpo.data.copy()
    o.name = nombre
    esc.collection.objects.link(o)
    o.data.materials.clear()
    o.data.materials.append(material)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.normal_update()
    fuera = [f for f in bm.faces if not quiero(f.calc_center_median())]
    bmesh.ops.delete(bm, geom=fuera, context="FACES")
    normales = {v: v.normal.copy() for v in bm.verts}
    for v in bm.verts:
        v.co += normales[v] * grosor
    for _ in range(suavizar):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=factor, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    if arrugas:
        for v in bm.verts:
            a = v.co
            r = math.sin(a.z * 95 + a.x * 40) * math.sin(a.x * 70 - a.y * 55 + a.z * 23)
            codo = max(math.exp(-((a - J[l + "-" + j]).length / .09) ** 2) for l in "lr" for j in ("elbow", "knee"))
            v.co += v.normal * arrugas * r * (.35 + 2.2 * codo)
    bm.to_mesh(o.data)
    bm.free()
    return o


casaca = prenda("casaca", PANO_CASACA, lambda c: zona(c, None) in ("casaca", "puno"), (.013 if V["mujer"] else .02) if V["pueblo"] else .012, 3, .0045 if V["pueblo"] else .0028)
punos = prenda("punos", PANO_ROJO, lambda c: zona(c, None) == "puno", .0165, 1)
pantalon = prenda("pantalon", LIENZO, lambda c: c.z < cintura + .02 and c.z > boca_bota - .004 + (rasgado(c, 1.6) + .02 * (c.x > 0) if V["roto"] else 0) and abs(c.x) < .3 and zona(c, None) != "puno" and c.z < cintura + .02, .021 if V["pueblo"] else .0105, 4, .005 if V["pueblo"] else .0032)

if V["roto"]:  # remiendos de otra tela, agujeros y el pecho abierto sobre la camisa
    PARCHES = [mat("parche1", (124, 100, 66), .97), mat("parche2", (88, 84, 78), .97), mat("camisa_sucia", (150, 138, 112), .95), PIEL]
    for o, puntos in ((casaca, ((J["l-elbow"], .055, 0), (J["r-shoulder"] + Vector((.03, -.07, -.05)), .045, 1), (Vector((.09, .1, cintura + .16)), .06, 0), (Vector((.1, -.1, cintura + .08)), .04, 1), (J["r-elbow"] + Vector((0, .03, 0)), .03, 3))),
                      (pantalon, ((J["l-knee"] + Vector((0, -.04, .02)), .06, 1), (J["r-knee"] + Vector((0, -.05, .03)), .042, 3), (J["r-upper-leg"] + Vector((-.03, -.06, -.14)), .05, 0), (J["l-upper-leg"] + Vector((.05, 0, -.2)), .035, 3)))):
        for p in PARCHES:
            o.data.materials.append(p)
        for p in o.data.polygons:
            for en, r, cual in puntos:
                if (p.center - en).length < r * (1 + .25 * math.sin(p.center.x * 170) * math.sin(p.center.z * 190)):
                    p.material_index = cual + 1
            abre = p.center.z - (cintura + .17)
            if o is casaca and p.center.y < J["neck"].y - .02 and abre > 0 and abs(p.center.x + .008) < .012 + .20 * abre:
                p.material_index = 3 if p.center.z < cuello_z - .055 else 4

# Botas: la caña sale de la pierna y el pie se hace aparte, sin dedos
botas = prenda("botas", PIEL if V["roto"] else BOTA, lambda c: .085 < c.z < boca_bota + (.09 if V["roto"] else 0), .003 if V["roto"] else .0165, 2 if V["roto"] else 8)


def pie(l, s_):
    vs_ = [v.co for v in cuerpo.data.vertices if v.co.x * s_ > 0 and v.co.z < .115]
    y0, y1 = min(v.y for v in vs_), max(v.y for v in vs_)
    n, lados = 16, 24
    cortes = []
    for i in range(n):
        y = y0 + (y1 - y0) * i / (n - 1)
        cerca = [v for v in vs_ if abs(v.y - y) < .022] or [min(vs_, key=lambda v: abs(v.y - y))]
        x0, x1 = min(v.x for v in cerca), max(v.x for v in cerca)
        cortes.append(((x0 + x1) / 2, y, (x1 - x0) / 2 + .011, min(.12, max(v.z for v in cerca) + .012)))
    for _ in range(3):
        cortes = [cortes[0]] + [tuple((cortes[i - 1][k] + 2 * cortes[i][k] + cortes[i + 1][k]) / 4 for k in range(4)) for i in range(1, n - 1)] + [cortes[-1]]
    vs, fs = [], []
    for i, (cx, y, rx_, alto) in enumerate(cortes):
        punta = [.45, .78, .93][i] if i < 3 else [.9, .7][i - (n - 2)] if i >= n - 2 else 1
        for k in range(lados):
            a_ = math.tau * k / lados
            co_, si = math.cos(a_), math.sin(a_)
            x = cx + rx_ * punta * math.copysign(abs(co_) ** .7, co_)
            z = max(0, alto * punta * (.42 + .58 * si)) if si > -.72 else 0
            vs.append(Vector((x, y, z)))
    for i in range(n - 1):
        for k in range(lados):
            a_, b_ = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a_, a_ + lados, b_ + lados, b_])
    fs.append(list(range(lados)))
    fs.append([(n - 1) * lados + k for k in range(lados)][::-1])
    o = objeto("pie", vs, fs, [BOTA])
    o.vertex_groups.new(name="foot_" + l).add(range(len(vs)), 1.0, "REPLACE")
    return o


for l, s_ in (("l", 1), ("r", -1)):
    pie(l, s_)

# La piel que queda a la vista: cabeza, cuello y manos
bm = bmesh.new()
bm.from_mesh(cuerpo.data)
def tapada(f):
    c = f.calc_center_median()
    if abs(c.x) > .3 and not V["mujer"]:  # la muñeca, que se ve por la boca de la manga
        co, no = muneca("l" if c.x > 0 else "r")
        if (c - co).dot(no) > (-.22 if c.x < 0 else -.07):
            return False
    return zona(c, None) != "piel" and not (abs(c.x) < .17 and c.z > escote - .035)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if tapada(f)], context="FACES")
# la cabeza más fina, para pintar pelo, cejas y barba
es = list({e for f in bm.faces if f.calc_center_median().z > J["neck"].z + .03 for e in f.edges})
bmesh.ops.subdivide_edges(bm, edges=es, cuts=1 if JUEGO else 3, use_grid_fill=True, smooth=1.0 if V["peinado"] else 0.0)
if V["peinado"]:
    for _ in range(4):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary and v.co.z > J["neck"].z + .03 and abs(v.co.x) < .07], factor=.4, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bm.to_mesh(cuerpo.data)
bm.free()
for p in cuerpo.data.polygons:
    p.use_smooth = True


# ---------- cara ----------
def pintar(o, f):
    me = o.data
    col = me.color_attributes.get("tinte") or me.color_attributes.new("tinte", "FLOAT_COLOR", "POINT")
    me.update()
    normales = [v.normal.copy() for v in me.vertices]
    for i, v in enumerate(me.vertices):
        col.data[i].color = (*f(v.co, normales[i]), 1)


nariz = min((v.co for v in cuerpo.data.vertices if abs(v.co.x) < .006 and J["l-eye"].z - .065 < v.co.z < J["l-eye"].z - .015), key=lambda c: c.y)
boca = Vector((0, nariz.y + .02, nariz.z - .031))
ojo_l, ojo_r = J["l-eye"], J["r-eye"]
def tinte_piel(co, n):
    k = [1.0, 1.0, 1.0]
    def mezcla(c, a):
        for i in range(3):
            k[i] *= 1 + (c[i] - 1) * max(0, min(1, a))
    frente = co.y < boca.y + .055
    mandibula = math.exp(-((co.z - (boca.z - .03)) / .038) ** 2) * (1 if co.y < boca.y + .075 else 0)
    mezcla((.56, .55, .58), mandibula * V["barba"])  # barba de varios días
    bigote = math.exp(-((co.z - (boca.z + .012)) / .0065) ** 2 - (co.x / .028) ** 2) * frente
    mezcla((.14, .11, .09), bigote * 1.3 * V["bigote"])
    mezcla((1.08, .62, .6), math.exp(-((co.z - boca.z) / .0062) ** 2 - (co.x / .022) ** 2) * (co.y < boca.y + .012))  # labios
    for ojo in (ojo_l, ojo_r):
        ceja = math.exp(-((co.z - (ojo.z + .0215 - .12 * abs(co.x - ojo.x))) / .0042) ** 2 - ((co.x - ojo.x) / .023) ** 2)
        mezcla((.17, .12, .09), ceja * frente * (.4 if V["mujer"] else 1.4))
        mezcla((.82, .74, .72), math.exp(-((co - ojo).length / .024) ** 2) * .7)
    for x in (-.038, .038):
        mezcla((1.07, .86, .82), math.exp(-((co.x - x) / .022) ** 2 - ((co.z - boca.z - .035) / .022) ** 2) * frente)
    patilla = abs(co.x) > .058 and boca.z - .005 < co.z < ojo_l.z + .02 and co.y > ojo_l.y + .045
    oreja = abs(co.x) > .064 and boca.z - .01 < co.z < ojo_l.z + .025 and co.y < ojo_l.y + .125
    patilla = patilla or (V["patillas"] and abs(co.x) > .05 and boca.z + .03 - .045 * V["patillas"] < co.z < ojo_l.z + .02 and ojo_l.y + .034 < co.y < ojo_l.y + .075)
    pelo = co.z > ojo_l.z + (.052 if not V["mujer"] else .08 + .45 * max(0, .06 - abs(co.x))) or (co.y > ojo_l.y + .085 and co.z > boca.z - .005) or patilla
    if pelo and not oreja and co.z > cuello_z:
        mezcla((.16, .13, .11) if sum(V["pelo"]) < 120 else (V["pelo"][0] / 190, V["pelo"][1] / 200, V["pelo"][2] / 215), 1)
    mezcla((1.06, .9, .86), math.exp(-((co - nariz).length / .02) ** 2))
    # Lo que curten el sol y los años: surcos de la nariz a la boca, patas de gallo, frente, ojeras y mejillas hundidas
    cur = V["curtido"] * (0 if V["mujer"] else 1) * frente
    if cur and co.z > cuello_z:
        ax = abs(co.x)
        surco = math.exp(-((ax - (.017 + .55 * (nariz.z + .004 - co.z))) / .0035) ** 2) * (boca.z - .012 < co.z < nariz.z + .006)
        mezcla((.58, .48, .44), surco * .8 * cur)
        dz, dx = co.z - ojo_l.z, ax - ojo_l.x
        if dx > .015:
            mezcla((.6, .5, .46), .8 * cur * max(math.exp(-((dz - k_ * (dx - .012) * .55) / .0018) ** 2) for k_ in (-1, 0, 1)) * math.exp(-((dx - .026) / .009) ** 2))
        mezcla((.66, .57, .53), .7 * cur * max(math.exp(-((dz - h_ - 2 * co.x * co.x) / .0022) ** 2) for h_ in (.036, .044)) * (ax < .04))
        mezcla((.66, .56, .55), .75 * cur * math.exp(-((dz + .0155 + 3 * dx * dx) / .004) ** 2 - (dx / .017) ** 2))
        mezcla((.74, .66, .62), .7 * cur * math.exp(-((ax - .046) / .012) ** 2 - ((co.z - boca.z - .017) / .02) ** 2))
        mezcla((1.12, .98, .92), .6 * cur * math.exp(-((ax - .044) / .014) ** 2 - ((dz + .026) / .009) ** 2))
        mezcla((.5, .42, .4), .8 * cur * math.exp(-((co.z - boca.z + .0005) / .0016) ** 2) * (ax < .024))
    ruido = 1 + (.025 if V["peinado"] else .07) * math.sin(co.x * 610) * math.sin(co.z * 540 + co.y * 300) + (.018 if V["peinado"] else .05) * math.sin(co.z * 170 + co.x * 230)
    mezcla((1.05, .93, .9), (co.z < cintura) * 1)  # manos curtidas
    return [c * ruido * V["claro"] for c in k]


# ---------- cejas y bigote ----------
rostro = BVHTree.FromPolygons([v.co.copy() for v in cuerpo.data.vertices], [list(p.vertices) for p in cuerpo.data.polygons])
def en_cara(x, z, sep):
    hit = rostro.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)))[0]
    return Vector((x, (hit.y if hit else boca.y) - sep, z))


def pelos(x0, x1, zf, largo, n, caida, grueso):
    for i in range(0 if JUEGO else n):
        t = random.random()
        x = x0 + (x1 - x0) * t
        z = zf(t) + random.uniform(-grueso, grueso)
        a = en_cara(x, z, .0006)
        b = en_cara(x + math.copysign(largo, x1 - x0), z - caida + random.uniform(-.0015, .0015), .0012)
        pts = [a, a.lerp(b, .5) + Vector((0, -.0008, 0)), b]
        o = objeto_pelo(pts)


def objeto_pelo(pts):
    vs = []
    for i, p in enumerate(pts):
        r_ = (.00065, .00055, .0001)[i]
        vs += [p + Vector((0, 0, r_)), p + Vector((0, -r_, -r_ * .5)), p + Vector((0, r_, -r_ * .5))]
    fs = [[i * 3 + k, i * 3 + (k + 1) % 3, i * 3 + 3 + (k + 1) % 3, i * 3 + 3 + k] for i in range(2) for k in range(3)]
    o = objeto("pelito", vs, fs, [PELO])
    o.vertex_groups.new(name="head").add(range(len(vs)), 1.0, "REPLACE")
    return o


for sx in (1, -1):
    ojo = ojo_l if sx > 0 else ojo_r
    pelos(ojo.x - sx * .017, ojo.x + sx * .02, lambda t: ojo.z + .018 + .006 * math.sin(t * 2.4) - .002 * t, .006, 130, -.0005, .0016)
    if V["bigote"] > .3:
        pelos(sx * .002, sx * .027, lambda t: boca.z + .0125 - .007 * t * t, .006, 170, .0028, .0024)

# ---------- ojos ----------
for g in ("helper-l-eye", "helper-r-eye"):
    ids = sorted({i for c in caras[g] for i in c})
    mapa = {v: k for k, v in enumerate(ids)}
    vs = [aB(verts[i]) for i in ids]
    centro = sum(vs, Vector()) / len(vs)
    o = objeto(g, vs, [[mapa[i] for i in c] for c in caras[g]], [OJO])
    g2 = o.vertex_groups.new(name="head")
    g2.add(range(len(vs)), 1.0, "REPLACE")
    radio = max((v - centro).length for v in vs)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radio * (.5 if V["peinado"] else .5), location=Vector((centro.x, min(v.y for v in vs) + .0006, centro.z)), segments=8 if JUEGO else 16, ring_count=4 if JUEGO else 8)
    iris = bpy.context.object
    iris.scale = (1, .22, 1)
    iris.data.materials.append(IRIS)
    iris.vertex_groups.new(name="head").add(range(len(iris.data.vertices)), 1.0, "REPLACE")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    iris.name = "iris_" + g
    if V["peinado"]:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=radio * .22, location=Vector((centro.x, min(v.y for v in vs) - .0012, centro.z)), segments=12, ring_count=6)
        nina = bpy.context.object
        nina.scale = (1, .2, 1)
        nina.data.materials.append(mat("nina", (14, 10, 9), .1))
        nina.vertex_groups.new(name="head").add(range(len(nina.data.vertices)), 1.0, "REPLACE")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


# ---------- piezas hechas a mano ----------
def rigido(o, hueso):
    o.vertex_groups.new(name=hueso).add(range(len(o.data.vertices)), 1.0, "REPLACE")
    return o


def torno(nombre, anillos, material, lados=36, tapa=True, forma=None):
    """anillos: (centro, radio x, radio y)."""
    vs, fs = [], []
    for c, rx, ry in anillos:
        for k in range(lados):
            a = math.tau * k / lados
            vs.append(Vector(c) + Vector((rx * math.cos(a), ry * math.sin(a), 0)))
    for i in range(len(anillos) - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    if tapa:
        fs.append([(len(anillos) - 1) * lados + k for k in range(lados)])
    return objeto(nombre, vs, fs, [material])


def bisel(o, ancho=.004, seg=2):
    m = o.modifiers.new("b", "BEVEL")
    m.width, m.segments, m.limit_method = ancho, seg, "ANGLE"
    return o


def caja(nombre, centro, tam, material, hueso, giro=(0, 0, 0), ancho=.008):
    R = Matrix.Rotation(giro[2], 3, "Z") @ Matrix.Rotation(giro[1], 3, "Y") @ Matrix.Rotation(giro[0], 3, "X")
    vs = [Vector(centro) + R @ Vector((x * tam[0] / 2, y * tam[1] / 2, z * tam[2] / 2)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    fs = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
    return rigido(bisel(objeto(nombre, vs, fs, [material], suave=True), ancho, 3), hueso)


def cano(nombre, puntos, radios, material, hueso=None, lados=10, plano=None):
    """Tubo a lo largo de puntos; con plano=(alto) es una cinta."""
    vs, fs = [], []
    n = len(puntos)
    for i, p in enumerate(puntos):
        d = (puntos[min(i + 1, n - 1)] - puntos[max(i - 1, 0)]).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        for k in range(lados):
            a = math.tau * k / lados
            vs.append(p + (u * math.cos(a) + w * math.sin(a)) * radios[min(i, len(radios) - 1)])
    for i in range(n - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    fs.append(list(range(lados))[::-1])
    fs.append([(n - 1) * lados + k for k in range(lados)])
    o = objeto(nombre, vs, fs, [material])
    return rigido(o, hueso) if hueso else o


def esfera(nombre, centro, r, material, hueso, escala=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=centro, segments=8 if JUEGO else 14, ring_count=5 if JUEGO else 8)
    o = bpy.context.object
    o.scale = escala
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = nombre
    o.data.materials.append(material)
    for p in o.data.polygons:
        p.use_smooth = True
    return rigido(o, hueso)


# ---------- peinado propio: mechones, patillas y cejas ----------
if V["peinado"]:
    craneo = BVHTree.FromPolygons([v.co.copy() for v in cuerpo.data.vertices], [list(p.vertices) for p in cuerpo.data.polygons])
    ojo_z = ojo_l.z
    centro_c = Vector((0, (nariz.y + max(v.co.y for v in cuerpo.data.vertices if v.co.z > ojo_z)) / 2, ojo_z + .012))
    def mecha(d, caida, largo, grueso, onda):
        hit, no, _, _ = craneo.ray_cast(centro_c + d.normalized() * .4, -d.normalized())
        if not hit:
            return
        pts, p_ = [], hit + no * .0015
        f_ = random.random() * 6
        for i_ in range(6):
            pts.append(p_)
            t_ = i_ / 5
            q = p_ + (caida + Vector((math.sin(f_ + t_ * 7), math.cos(f_ + t_ * 6), math.sin(f_ * 2 + t_ * 5))) * onda) * (largo / 5)
            h2, n2, _, _ = craneo.find_nearest(q)
            if (q - h2).dot(n2) < .003 + .006 * t_:
                q = h2 + n2 * (.003 + .006 * t_)
            p_ = q
        o = cano("mecha", pts, [grueso, grueso, grueso * .9, grueso * .7, grueso * .5, grueso * .15], PELO, "head", 4) if False else None
        vs_, fs_ = [], []
        for i_, c_ in enumerate(pts):
            d_ = (pts[min(i_ + 1, 5)] - pts[max(i_ - 1, 0)]).normalized()
            u_ = d_.orthogonal().normalized(); w_ = d_.cross(u_)
            r_ = grueso * (1 - .85 * (i_ / 5) ** 2)
            vs_ += [c_ + u_ * r_, c_ + (w_ * .87 - u_ * .5) * r_, c_ - (w_ * .87 + u_ * .5) * r_]
        fs_ = [[i_ * 3 + k, i_ * 3 + (k + 1) % 3, i_ * 3 + 3 + (k + 1) % 3, i_ * 3 + 3 + k] for i_ in range(5) for k in range(3)]
        o = objeto("mecha", vs_, fs_, [PELO])
        o.vertex_groups.new(name="head").add(range(len(vs_)), 1.0, "REPLACE")
    largo_p = V["peinado"] == "guemes"
    for i in range(0 if JUEGO else 3200):  # melena: costados y nuca
        a_ = random.uniform(math.radians(68), math.radians(292))
        z_ = random.uniform(-.05 if abs(math.cos(a_)) > .3 and math.cos(a_) < 0 else .25, .9)
        d = Vector((math.sin(a_), -math.cos(a_), z_))
        mecha(d, Vector((math.sin(a_) * .2, -math.cos(a_) * .2 - .25, -1)).normalized(), random.uniform(.025, .07 if largo_p else .045), .00115, .28)
    for i in range(0 if JUEGO else 1100):  # flequillo peinado hacia adelante y al costado
        d = Vector((random.uniform(-.75, .75), -1, random.uniform(.7, 1.15)))
        mecha(d, Vector((math.copysign(.9, d.x), .25, -.3 if largo_p else -.55)).normalized(), random.uniform(.02, .05), .001, .22)
    for sx in (1, -1):
        for i in range(0 if JUEGO else 260):  # patillas largas, hasta la mandíbula
            z_ = random.uniform(boca.z + (.0 if largo_p else .016), ojo_z + .02)
            y_ = ojo_l.y + random.uniform(.052, .078)
            hit = craneo.ray_cast(Vector((sx * .3, y_, z_)), Vector((-sx, 0, 0)))[0]
            if hit:
                cano("patilla", [hit, hit + Vector((sx * .003, -.003, -.007)), hit + Vector((sx * .003, -.004, -.015))], [.0008, .0006, .0001], PELO, "head", 3)
        ojo = ojo_l if sx > 0 else ojo_r
        pelos(ojo.x - sx * .019, ojo.x + sx * .022, lambda t: ojo.z + .019 + .006 * math.sin(t * 2.4) - .002 * t, .007, 260 if largo_p else 130, -.0005, .0022)

# Árboles de rayos sobre la ropa, para apoyar correas, botones y vivos
def arbol(obs):
    vs, fs = [], []
    for o in obs:
        b = len(vs)
        vs += [v.co.copy() for v in o.data.vertices]
        fs += [[b + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(vs, fs)

tronco = arbol([casaca, pantalon])
def sobre(x, z, adelante=True, sep=.006):
    d = Vector((0, 1 if adelante else -1, 0))
    hit = tronco.ray_cast(Vector((x, -d.y * 1.0, z)), d)
    if hit[0] is None:
        hit = tronco.find_nearest(Vector((x, -d.y * .15, z)))
    return hit[0] - d * sep


def cinta(nombre, camino, ancho, material, sep=.007, adelante=True, grueso=.004):
    """camino: puntos (x, z) sobre el frente o la espalda."""
    pts = []
    for (x0, z0), (x1, z1) in zip(camino, camino[1:]):
        for i in range(14):
            pts.append((x0 + (x1 - x0) * i / 14, z0 + (z1 - z0) * i / 14))
    pts.append(camino[-1])
    vs, fs = [], []
    for i, (x, z) in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        d = Vector((b[0] - a[0], b[1] - a[1])).normalized()
        p = Vector((-d.y, d.x))
        for k in (-.5, -.25, 0, .25, .5):
            vs.append(sobre(x + p.x * ancho * k, z + p.y * ancho * k, adelante, sep))
    for i in range(len(pts) - 1):
        for k in range(4):
            a = i * 5 + k
            fs.append([a, a + 1, a + 6, a + 5] if adelante else [a, a + 5, a + 6, a + 1])
    o = objeto(nombre, vs, fs, [material])
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = grueso, 0
    pesar_como(o)
    return o


def pesar_como(o):
    """Copia a cada vértice los pesos del punto más cercano de la ropa."""
    fuente = [casaca, pantalon]
    datos = [(v.co, [(f.vertex_groups[g.group].name, g.weight) for g in v.groups]) for f in fuente for v in f.data.vertices]
    from mathutils.kdtree import KDTree
    kd = KDTree(len(datos))
    for i, (co, _) in enumerate(datos):
        kd.insert(co, i)
    kd.balance()
    grupos = {}
    for v in o.data.vertices:
        _, i, _ = kd.find(v.co)
        for nombre, w in datos[i][1]:
            g = grupos.get(nombre) or grupos.setdefault(nombre, o.vertex_groups.new(name=nombre))
            g.add([v.index], w, "REPLACE")
    return o


pecho = J["spine-2"].z
hombro_z = J["l-shoulder"].z
hx = J["l-shoulder"].x

# Correas cruzadas de cuero blanco (cartuchera y bayoneta)
for s in (() if V["roto"] else (1, -1) if V["correaje"] and not V["poncho"] and not V["montado"] else (-1,) if V["montado"] and not V["poncho"] else ()):
    camino = [(s * hx * (.74 - 1.46 * i / 5), hombro_z + .035 + (cintura + .008 - hombro_z - .035) * i / 5) for i in range(6)]
    cinta("correa%d" % s, camino, .052, CUERO_BLANCO, .0075 + (.004 if s > 0 else 0))
    cinta("correa_atras%d" % s, camino, .052, CUERO_BLANCO, .0075 + (.004 if s > 0 else 0), False)
if V["roto"]:  # una sola correa y la manta enrollada en bandolera
    camino = [(hx * (.74 - 1.46 * i / 5), hombro_z + .035 + (cintura + .008 - hombro_z - .035) * i / 5) for i in range(6)]
    for adelante in (True, False):
        cinta("correa%d" % adelante, camino, .034, CUERO_PARDO, .0085, adelante)
        rollo = [(-hx * .56, hombro_z + .045)] + [(-hx * (.56 - 1.30 * i / 5), hombro_z + .02 + (cintura - hombro_z - .02) * i / 5) for i in range(1, 6)]
        fino_ = [(a[0] + (b[0] - a[0]) * i / 4, a[1] + (b[1] - a[1]) * i / 4) for a, b in zip(rollo, rollo[1:]) for i in range(4)] + [rollo[-1]]
        o = cano("rollo%d" % adelante, [sobre(x, z, adelante, .026) for x, z in fino_], [.030 + .003 * math.sin(i * 1.9) for i in range(len(fino_))], MANTA, None, 9)
        pesar_como(o)
placa = sobre(0, hombro_z + .035 + (cintura - .027 - hombro_z) * .507, sep=.017)
if V["correaje"] and not V["poncho"] and not V["montado"] and not V["roto"]:
    esfera("placa", placa, .024, BRONCE, "spine_03", (1, .22, 1.2))

# Cinturón, vivo del frente, botones
for adelante in (True, False):
    cinta("cinto%d" % adelante, [(-hx * .82, cintura + .012), (0, cintura + .008), (hx * .82, cintura + .012)], .042, CUERO_NEGRO, .0085, adelante)
caja("hebilla", sobre(0, cintura + .009, sep=.016), (.05, .008, .04), BRONCE, "spine_01", ancho=.003)
cinta("vivo", [(0, cintura + .16 if V["roto"] else cuello_z - .045), (0, pecho), (0, cintura + .035)], .008, PANO_ROJO, .004, grueso=.003)
for i in range(7):
    z = cuello_z - .062 - i * (cuello_z - .062 - cintura - .05) / 6
    if V["roto"] and i in (0, 1, 2, 4):  # los que se cayeron
        continue
    for x in (-.043, .043):
        esfera("boton", sobre(x * (1 - i * .055), z, sep=.008), .0082, BRONCE, "spine_03" if z > pecho - .05 else "spine_02", (1, .5, 1))

# Cuello alto rojo y corbatín negro
cz = J["neck"].z
def aro_cuello(nombre, z0, z1, extra, material, abre, tope):
    piel = arbol([cuerpo])
    lados = 40
    vs, fs = [], []
    centro_y = J["neck"].y - .012
    filas = 4
    for j in range(filas):
        z = z0 + (z1 - z0) * j / (filas - 1)
        for k in range(lados):
            a = math.tau * k / lados
            d = Vector((math.sin(a), -math.cos(a), 0))
            hit = piel.ray_cast(Vector((0, centro_y, min(z, cz + .03))) + d * .25, -d)
            r = (Vector((hit[0].x, hit[0].y - centro_y, 0)).length if hit[0] else .065) + extra
            ropa = tronco.ray_cast(Vector((0, centro_y, min(z, escote - .004))) + d * .25, -d)
            if ropa[0] and j == 0:
                r = max(r, Vector((ropa[0].x, ropa[0].y - centro_y, 0)).length + .004)
            r = min(r, tope - .006 * j)
            vs.append(Vector((0, centro_y, z - (abre * math.cos(a) ** 8 if j == filas - 1 and math.cos(a) > 0 else 0))) + d * r)
    for j in range(filas - 1):
        for k in range(lados):
            a, b = j * lados + k, j * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    o = objeto(nombre, vs, fs, [material])
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .005, 0
    return rigido(o, "neck_01")

if V["roto"]:
    aro_cuello("cuello", escote - .034, cuello_z - .004, .022, PANO_ROJO, .05, .104)
else:
    aro_cuello("cuello", escote - .03, cuello_z + .024, .013, PANO_ROJO, .026, .098)
    aro_cuello("corbatin", cuello_z - .012, cuello_z + .03, .003, CUERO_NEGRO, .006, .07)

# Faldones: cuelgan de la cintura, abiertos adelante, con vueltas rojas
def faldon():
    # en el juego, la malla justa: sacarle triángulos después dejaba el ribete dentado
    lados, filas = (22, 7) if JUEGO else (34, 9)
    vs, fs, idx = [], [], []
    for j in range(filas):
        t = (0, .2, .4, .6, .8, .93, 1)[j] if JUEGO else j / (filas - 1)
        z = cintura + .01 - t * .27
        for k in range(lados):
            u = k / (lados - 1)
            a = math.radians(62 - 8 * (1 - t)) + u * math.radians(236 + 16 * (1 - t))  # 0 es el frente
            d = Vector((math.sin(a), -math.cos(a), 0))
            base = tronco.ray_cast(Vector((0, .0, cintura - t * .11)) + d * .5, -d)
            r = (Vector((base[0].x, base[0].y, 0)).length if base[0] else .15) + .012 + t * .02 + .006 * math.sin(a * 9) * t
            zz = z - .045 * t * max(0, -math.cos(a)) + .07 * t * max(0, 1 - min(u, 1 - u) * 6)
            vs.append(Vector((d.x * r, d.y * r, zz)))
    for j in range(filas - 1):
        for k in range(lados - 1):
            a = j * lados + k
            fs.append([a, a + lados, a + lados + 1, a + 1])
            idx.append(1 if k < (1 if JUEGO else 2) or k > lados - (3 if JUEGO else 4) or j == filas - 2 else 0)
    o = objeto("faldon", vs, fs, [PANO_CASACA, PANO_ROJO], idx)
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .006, 0
    g = {n: o.vertex_groups.new(name=n) for n in ("pelvis", "thigh_l", "thigh_r")}
    for v in o.data.vertices:
        t = max(0, min(1, (cintura - v.co.z) / .27))
        t = 0 if V["montado"] else t
        g["pelvis"].add([v.index], 1 - t * .45, "REPLACE")
        g["thigh_l" if v.co.x > 0 else "thigh_r"].add([v.index], t * .45, "REPLACE")

if not V["poncho"]:
    faldon()
if V["chiripa"]:  # paño entre las piernas, hasta arriba de la rodilla
    lados, filas = 48, 10
    vs, fs = [], []
    for j in range(filas):
        t = j / (filas - 1)
        for k in range(lados):
            a = math.tau * k / lados
            z = cintura + .02 - t * (.34 + .06 * math.sin(a) ** 2)
            d = Vector((math.sin(a), -math.cos(a), 0))
            r_ = .17 + .05 * t + .012 * math.sin(a * 7) * t
            vs.append(Vector((d.x * r_ * 1.12, d.y * r_ * .85 + .01, z)))
    for j in range(filas - 1):
        for k in range(lados):
            a, b = j * lados + k, j * lados + (k + 1) % lados
            fs.append([a, a + lados, b + lados, b])
    o = objeto("chiripa", vs, fs, [mat("pano_chiripa", (92, 44, 34), .96)])
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .006, 0
    g = {n: o.vertex_groups.new(name=n) for n in ("pelvis", "thigh_l", "thigh_r")}
    for v in o.data.vertices:
        t = max(0, min(1, (cintura - v.co.z) / .34)) * min(1, abs(v.co.x) / .08) * .75
        g["pelvis"].add([v.index], 1 - t, "REPLACE")
        g["thigh_l" if v.co.x > 0 else "thigh_r"].add([v.index], t, "REPLACE")

# Charreteras: de paño en la tropa, de oro con flecos en los jefes
for l, s in ((("l", 1), ("r", -1)) if not V["poncho"] else ()):
    sh = J[l + "-shoulder"]
    arriba = arbol([casaca]).ray_cast(Vector((sh.x * .86, sh.y, 2.5)), Vector((0, 0, -1)))[0]
    caja("hombrera", arriba + Vector((0, 0, .008)), (.095, .052, .012), ORO if V["jefe"] else PANO_ROJO, "clavicle_" + l, (0, s * .3, 0), .005)
    if V["jefe"]:
        for i in range(34):
            a = math.radians(-105 + 210 * i / 33)
            p0 = arriba + Vector((s * (.035 + .024 * math.cos(a)), .036 * math.sin(a), .006 - .012 * math.cos(a)))
            cano("fleco", [p0, p0 + Vector((s * .012, 0, -.016)), p0 + Vector((s * .015, 0, -.045))], [.0032], ORO, "clavicle_" + l, 5)
    esfera("boton", arriba + Vector((-s * .034, 0, .018)), .008, BRONCE, "clavicle_" + l, (1, 1, .5))

# Botones de los puños
for l, s in (("l", 1), ("r", -1)):
    co, no = muneca(l)
    for d in (.02, .045):
        p = co - no * d
        hit = arbol([punos]).ray_cast(p + Vector((s * .2, 0, 0)), Vector((-s, 0, 0)))
        if hit[0]:
            esfera("boton", hit[0] + Vector((s * .004, 0, 0)), .007, BRONCE, "lowerarm_" + l)

# ---------- morrión ----------
cabeza_ids = [i for i in cuerpo_ids if aB(verts[i]).z > ojo_l.z]
tapa_z = max(aB(verts[i]).z for i in cabeza_ids)
cab_y = (max(aB(verts[i]).y for i in cabeza_ids) + min(aB(verts[i]).y for i in cabeza_ids)) / 2
base_z = ojo_l.z + .043
altos = [(0, .0), (.02, .0), (.105, .004), (.19, .014), (.2, .012)]
rx = max(abs(aB(verts[i]).x) for i in cabeza_ids if aB(verts[i]).z > base_z) + .009
ry = max(abs(aB(verts[i]).y - cab_y) for i in cabeza_ids if aB(verts[i]).z > base_z) + .006
ESC1 = mat("escarapela1", V["escarapela"][0], .7)
ESC2 = mat("escarapela2", V["escarapela"][1], .7)
if V["gorro"] == "morrion":
    M = [((0, cab_y, base_z + h), rx + e, ry + e) for h, e in altos]
    M.append(((0, cab_y, base_z + .203), rx * .55, ry * .55))
    morrion = [torno("morrion", M, FIELTRO),
               torno("morrion_tapa", [((0, cab_y, base_z + .183), rx + .017, ry + .017), ((0, cab_y, base_z + .204), rx + .015, ry + .015)], CUERO_NEGRO, tapa=False),
               torno("morrion_banda", [((0, cab_y, base_z - .002), rx + .004, ry + .004), ((0, cab_y, base_z + .026), rx + .004, ry + .004)], CUERO_NEGRO, tapa=False)]
    for o in morrion:
        rigido(o, "head")
    # Visera
    vs, fs = [], []
    for j, (rr, z) in enumerate(((1.0, base_z + .008), (1.2, base_z - .002), (1.42, base_z - .014))):
        for k in range(25):
            a = math.radians(-68 + 136 * k / 24)
            e = 1 + (rr - 1) * math.cos(a * 1.2)
            vs.append(Vector((math.sin(a) * rx * e, cab_y - math.cos(a) * ry * e, z)))
    for j in range(2):
        for k in range(24):
            a = j * 25 + k
            fs.append([a, a + 25, a + 26, a + 1])
    vis = objeto("visera", vs, fs, [CUERO_NEGRO])
    m = vis.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .005, 0
    rigido(vis, "head")
    frente_y = cab_y - ry - .012
    if not V["roto"]:
        esfera("chapa", Vector((0, frente_y, base_z + .072)), .03, BRONCE, "head", (1, .18, 1.15))
    # Escarapela celeste y blanca, y pompón
    for r, m_, dy in ((.027, ESC1, 0), (.018, ESC2, -.004), (.008, ESC1, -.008)):
        esfera("escarapela", Vector((0, frente_y - .006 + dy, base_z + .148)), r, m_, "head", (1, .25, 1))
    if not V["roto"]:
        esfera("pompon", Vector((0, cab_y - ry + .005, base_z + .232)), .021, PANO_ROJO, "head", (1, 1, 1.45))
    if not V["roto"]:
        cano("pompon_pie", [Vector((0, cab_y - ry + .005, base_z + .19)), Vector((0, cab_y - ry + .005, base_z + .215))], [.008], BRONCE, "head")
    # Cordón blanco y barbijo
    for s in (1, -1):
        pts = []
        for i in range(21):
            a = math.radians(s * 92 * i / 20)
            pts.append(Vector((math.sin(a) * (rx + .02), cab_y - math.cos(a) * (ry + .02), base_z + .165 - .085 * math.sin(math.pi * i / 20))))
        if not V["roto"]:
            cano("cordon", pts, [.0048], BLANCO, "head", 8)
        menton = Vector((0, boca.y + .006, boca.z - .052))
        pts = [Vector((s * (rx + .003), cab_y - .03, base_z)), Vector((s * (rx - .005), cab_y - .045, ojo_l.z - .045)),
               Vector((s * .052, boca.y + .034, boca.z - .02)), Vector((s * .025, menton.y - .002, menton.z + .004)), menton + Vector((0, -.008, 0))]
        fino = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            for i in range(1, 6):
                fino.append(a.lerp(b, i / 5))
        cano("barbijo", fino, [.0032], CUERO_NEGRO, "head", 6)
    if V["roto"]:  # abollado y ladeado
        for o in morrion + [vis]:
            for v in o.data.vertices:
                h_ = max(0, v.co.z - base_z - .03) / .17
                v.co.x += .03 * h_ + .012 * h_ * math.sin(v.co.z * 60)
                v.co.z -= (.03 + .16 * v.co.x) * h_
                v.co.y += .014 * h_ * math.sin(v.co.x * 40 + 1)
elif V["gorro"] == "sombrero":
    z0 = base_z + .012
    for o in [torno("copa", [((0, cab_y, z0 - .006), rx + .01, ry + .012), ((0, cab_y, z0 + .06), rx + .004, ry + .004), ((0, cab_y, z0 + .095), rx * .86, ry * .86), ((0, cab_y, z0 + .108), rx * .5, ry * .5)], SOMBRERO),
              torno("cinta_s", [((0, cab_y, z0 + .002), rx + .006, ry + .006), ((0, cab_y, z0 + .03), rx + .004, ry + .004)], CUERO_NEGRO, tapa=False)]:
        rigido(o, "head")
    lados = 44
    vs, fs = [], []
    if V["alzado"]:  # chambergo de ala ancha, levantada al frente y sujeta con la escarapela
        for j, e in enumerate((0, .034, .068, .092)):
            for k in range(lados):
                a = math.tau * k / lados
                frente_ = max(0, -math.sin(a)) ** 3
                t = j / 3
                sale = e * (1 - .82 * frente_)
                vs.append(Vector((math.cos(a) * (rx + sale), cab_y + math.sin(a) * (ry + sale), z0 - .002 - .02 * t * t * abs(math.cos(a)) + .105 * frente_ * t)))
        for r_, m_, dy in ((.024, ESC1, 0), (.016, ESC2, -.004), (.007, ESC1, -.008)):
            esfera("escarapela", Vector((.028, cab_y - ry - .024 + dy, z0 + .07)), r_, m_, "head", (1, .25, 1))
        for s_ in (1, -1):
            cano("barbijo", [Vector((s_ * rx, cab_y - .02, z0)), Vector((s_ * (rx + .002), cab_y - .04, ojo_l.z - .05)), Vector((s_ * .05, boca.y + .035, boca.z - .045)), Vector((0, boca.y + .012, boca.z - .075))], [.0016], CUERO_NEGRO, "head", 6)
    for j, e in enumerate(() if V["alzado"] else (0, .03, .062, .082)):
        for k in range(lados):
            a = math.tau * k / lados
            vs.append(Vector((math.cos(a) * (rx + e), cab_y + math.sin(a) * (ry + e), z0 - .002 + (.014 if j == 3 else 0) * abs(math.cos(a)) - .012 * (j / 3) * abs(math.sin(a)))))
    for j in range(3):
        for k in range(lados):
            a, b = j * lados + k, j * lados + (k + 1) % lados
            fs.append([a, b, b + lados, a + lados])
    ala = objeto("ala", vs, fs, [SOMBRERO])
    m = ala.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .006, 0
    rigido(ala, "head")
else:  # bicornio atravesado, con galón y escarapela
    n = 30
    for lado_y in (-1, 1):
        vs, fs = [], []
        for i in range(n + 1):
            t = i / n * 2 - 1
            x = t * .2
            fondo = (ry + .016) * max(0, 1 - (x / (rx + .03)) ** 2) ** .5 if abs(x) < rx + .03 else 0
            alto = .045 + .105 * max(0, 1 - t * t) ** .8
            abajo = base_z + .012 - .03 * t * t
            vs.append(Vector((x, cab_y + lado_y * max(.004, fondo), abajo)))
            vs.append(Vector((x, cab_y + lado_y * max(.003, fondo * .45), abajo + alto * (1 if lado_y < 0 else .85))))
        for i in range(n):
            a = i * 2
            fs.append([a, a + 2, a + 3, a + 1])
        o = objeto("bicornio", vs, fs, [FIELTRO])
        m = o.modifiers.new("s", "SOLIDIFY")
        m.thickness, m.offset = .007, 0
        rigido(o, "head")
        cano("galon", vs[1::2], [.0045], ORO, "head", 8)
    frente_y = cab_y - ry - .02
    for r, m_, dy in ((.026, ESC1, 0), (.017, ESC2, -.004), (.007, ESC1, -.008)):
        esfera("escarapela", Vector((.055, frente_y + dy + .006, base_z + .07)), r, m_, "head", (1, .25, 1))
if V.get("pelo_barba") or V["barba"] >= 1:
    rostro2 = arbol([cuerpo])
    for i in range(0 if JUEGO else 1700 if V.get("pelo_barba") else 500):
        x = random.uniform(-.062, .062)
        z = boca.z - random.uniform(.008, .058) + 3.0 * x * x * 2.2
        hit = rostro2.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)))[0]
        if hit and hit.y < boca.y + .07:
            largo = .016 if V.get("pelo_barba") else .006
            cano("barba", [hit, hit + Vector((x * .05, -largo * .5, -largo * .5)), hit + Vector((x * .1, -largo * .6, -largo * 1.3))], [.0011, .0008, .0002], PELO, "head", 3)
# Orejas quedan a la vista; mechón de pelo en la nuca
for i in range(0 if JUEGO else 420):
    a = math.radians(random.uniform(105, 255))
    z = base_z - random.uniform(.0, .055)
    p = Vector((math.sin(a) * rx * .9, cab_y - math.cos(a) * ry * .86, z))
    cano("mechon", [p + Vector((0, 0, .012)), p + Vector((math.sin(a) * .008, -math.cos(a) * .008, -.006)), p + Vector((0, 0, -.022 - random.random() * .012))], [.0028, .0022, .0004], PELO, "head", 4)

# ---------- mochila, manta, cartuchera, vaina y cantimplora ----------
def atras(z):
    return sobre(0, z, False, 0).y

my = atras(pecho) + .066
if V["mochila"]:
    caja("mochila", (0, my, pecho - .015), (.29, .11, .27), CUERO_PARDO, "spine_03", ancho=.03)
    caja("tapa", (0, my + .057, pecho + .032), (.296, .012, .165), CUERO_PARDO, "spine_03", ancho=.004)
    pts = [Vector((-.17 + .34 * i / 16, my + .004, pecho + .172 + .004 * math.sin(i * 2.3))) for i in range(17)]
    cano("manta", pts, [.046] + [.053 + .003 * math.sin(i * 1.7) for i in range(15)] + [.046], MANTA, "spine_03", 14)
    for x in (-.095, .095):
        cano("atadura", [Vector((x - .007, my + .004, pecho + .172)), Vector((x + .007, my + .004, pecho + .172))], [.058], CUERO_NEGRO, "spine_03", 16)
        caja("hebillita", (x, my + .066, pecho - .045), (.02, .006, .02), BRONCE, "spine_03", ancho=.002)
        caja("tirilla", (x, my + .064, pecho + .045), (.02, .006, .17), CUERO_NEGRO, "spine_03", ancho=.002)
if V["arma"] == "fusil" and not V["poncho"]:
    cart_y = atras(cintura - .06) + .046
    caja("cartuchera", (-.085, cart_y, cintura - .085), (.17, .068, .115), CUERO_NEGRO, "pelvis", ancho=.02)
    caja("cartuchera_tapa", (-.085, cart_y + .036, cintura - .066), (.176, .012, .085), CUERO_NEGRO, "pelvis", ancho=.004)
    esfera("cartuchera_escudo", Vector((-.085, cart_y + .044, cintura - .072)), .018, BRONCE, "pelvis", (1, .25, 1))
vx = J["l-shoulder"].x * .93
v0, v1 = Vector((vx + .025, .02, cintura - .04)), Vector((vx + .075, .13, cintura - .43))
cano("vaina", [v0, v0.lerp(v1, .5), v1], [.017, .014, .007], CUERO_NEGRO, "pelvis")
cano("vaina_boca", [v0, v0.lerp(v1, .08)], [.02], BRONCE, "pelvis")
cano("vaina_punta", [v0.lerp(v1, .93), v1 + (v1 - v0) * .012], [.01, .006], BRONCE, "pelvis")
if not V["jefe"] and not V["montado"]:
    cant = Vector((vx + .04, .085, cintura - .085))
    cano("cantimplora", [cant + Vector((0, -.04, 0)), cant + Vector((0, -.032, 0)), cant + Vector((0, .032, 0)), cant + Vector((0, .04, 0))], [.05, .068, .068, .05], MADERA, "pelvis", 20)
    for dy in (-.02, .02):
        cano("zuncho", [cant + Vector((0, dy - .005, 0)), cant + Vector((0, dy + .005, 0))], [.0705], HIERRO, "pelvis", 20)

# ---------- poncho, faja y chiripá ----------
if V["poncho"]:
    # Un paño cuadrado con un tajo: apoya en los hombros y de ahí cae derecho, con pliegues que nacen arriba y se abren
    # abajo. Las puntas quedan adelante y atrás, y a los costados llega al codo.
    ts, listas = [0, .10, .20, .28, .36, .46, .56, .64, .70, .76, .82, .88, .94, 1], (7, 9, 12)
    lados, filas = 52, len(ts)
    vs, fs, idx = [], [], []
    z_alto = cuello_z - .024
    for j in range(filas):
        t = ts[j]
        for k in range(lados):
            a = math.tau * k / lados          # 0 es el frente
            sn, cs = math.sin(a), math.cos(a)
            fin = cintura + .11 - .30 * abs(cs) ** 1.4 + .012 * math.sin(a * 5 + 1)
            forma = (abs(sn) ** 2.6 + abs(cs) ** 2.6) ** (-1 / 2.6)
            hombro_x, hondo = (hx + .062) * forma, (.140 if cs > 0 else .140) * forma
            baja = .052 + .05 * cs * cs            # lo que baja hasta el borde del hombro o del pecho
            if t < .28:
                s = t / .28
                r1, r2 = .066 + (hombro_x - .066) * s, .076 + (hondo - .076) * s
                z, q = z_alto - baja * s ** 1.7, 0
            else:
                q = (t - .28) / .72
                r1, r2 = hombro_x + .035 * q ** .7, hondo + .03 * q
                z = z_alto - baja + (fin - z_alto + baja) * q
            onda = math.sin(a * 9 + .7 + .8 * math.sin(a * 2)) * .6 + math.sin(a * 16 + 2 * math.sin(a * 3)) * .4
            pliegue = 1 + (.035 + .085 * q) * min(1, t / .3) * (onda if onda < 0 else onda ** 1.0 * .75)
            vs.append(Vector((sn * r1 * pliegue, J["neck"].y + .005 - cs * r2 * pliegue, z)))
    for j in range(filas - 1):
        for k in range(lados):
            a, b = j * lados + k, j * lados + (k + 1) % lados
            fs.append([a, a + lados, b + lados, b])
            idx.append(1 if j in listas else 0)
    o = objeto("poncho", vs, fs, [PONCHO, BANDA], idx)
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .006, 0
    a_, b_ = o.vertex_groups.new(name="spine_03"), o.vertex_groups.new(name="spine_01")
    br = {s_: o.vertex_groups.new(name="upperarm_" + l_) for l_, s_ in (("l", 1), ("r", -1))}
    for v in o.data.vertices:
        t = max(0, min(1, (hombro_z - .1 - v.co.z) / (hombro_z - .1 - cintura)))
        # sobre el brazo, el paño lo acompaña
        w = .92 * max(0, min(1, (abs(v.co.x) - hx * .55) / (hx * .42))) * max(0, min(1, (hombro_z + .07 - v.co.z) / .09))
        if w > .02:
            br[1 if v.co.x > 0 else -1].add([v.index], w, "REPLACE")
            a_.add([v.index], 1 - w, "REPLACE")
        else:
            a_.add([v.index], 1 - t * .7, "REPLACE")
            b_.add([v.index], t * .7, "REPLACE")
if V["faja"] or V["chiripa"]:
    for adelante in (True, False):
        cinta("faja%d" % adelante, [(-hx * .8, cintura + .03), (0, cintura + .025), (hx * .8, cintura + .03)], .075, FAJA if V["faja"] else PANO_ROJO, .012, adelante)
    if V["faja"]:
        for x in (-.11, -.085):
            p0 = sobre(x, cintura + .01, sep=.02)
            cano("punta_faja", [p0, p0 + Vector((-.012, -.012, -.1)), p0 + Vector((-.02, -.008, -.23))], [.022, .02, .016], FAJA, "pelvis", 8)

exec(open(__file__.replace("soldado.py", "adornos.py")).read())

# ---------- tinte, barro y desgaste ----------
def desgaste(o):
    n = o.data.materials[0].name if o.data.materials else ""
    if n == "piel":
        return pintar(o, tinte_piel)
    def f(co, _n):
        g = .5 + .5 * math.sin(co.x * 47 + co.z * 31) * math.sin(co.y * 53 - co.z * 61)
        h = .5 + .5 * math.sin(co.x * 193 + co.y * 71) * math.sin(co.z * 211 + co.x * 89)
        k = [1.0 + (g - .5) * .26 + (h - .5) * .14] * 3
        if n == "pelo":  # mechas más claras y más oscuras
            an = math.atan2(co.x, -(co.y - ojo_l.y - .06))
            r_ = .5 + .5 * math.sin(an * 47 + 2.5 * math.sin(co.z * 60 + an * 3))
            return [k[0] * (.62 + .75 * r_ * (.6 + .4 * h))] * 3
        if n == "lienzo":
            mancha = max(0, math.sin(co.x * 23 + co.z * 17 + 1) * math.sin(co.y * 29 - co.z * 37) - .15)
            k = [k[0] * (1 - .12 * mancha), k[1] * (1 - .17 * mancha), k[2] * (1 - .26 * mancha)]
        barro = max(0, min(1, (.46 - co.z) / .34)) * (.45 + .75 * g * h + .3 * h)
        barro += .35 * max(math.exp(-((co - J[l + "-knee"] - Vector((0, -.05, 0))).length / .06) ** 2) for l in "lr") * (n == "lienzo")
        roce = max(math.exp(-((co - J[l + "-" + j]).length / .075) ** 2) for l in "lr" for j in ("elbow", "knee"))
        if n in ("pano_casaca", "lienzo", "poncho"):
            barro += .3 * roce * (.4 + h)
            barro += .22 * max(0, g * h - .35) * 2
        if V["roto"]:  # mugre de meses
            barro = barro * 1.5 + .75 * max(0, .5 * g + .5 * h - .3) + .5 * max(0, min(1, (J["l-knee"].z + .15 - co.z) / .4))
        tono = {"cuero_negro": (2.6, 2.1, 1.6), "pano_casaca": (1.5, 1.25, .95), "poncho": (1.35, 1.2, .95), "lienzo": (.66, .52, .37)}.get(n, (.8, .65, .48))
        if n not in ("piel", "ojo", "iris", "bronce", "hierro", "pelo"):
            k = [k[i] * (1 + (tono[i] - 1) * min(1, barro)) for i in range(3)]
        return k
    pintar(o, f)


mallas = [o for o in esc.collection.all_objects if o.type == "MESH"]
# Aplicar modificadores antes de pintar y de armar el esqueleto
for o in mallas:
    if o.modifiers:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
for o in mallas:
    if o is cuerpo:
        pintar(o, tinte_piel)
    else:
        desgaste(o)

# ---------- modo juego ----------
if JUEGO:
    exec(open(__file__.replace("soldado.py", "partes.py")).read())
    sys.exit(0)

# ---------- esqueleto y pose de descanso con el fusil al pie ----------
def cubo(d):
    return aB(punto(d["cube_name"])) if d.get("strategy") == "CUBE" else None

arm = bpy.data.armatures.new("esqueleto")
ao = bpy.data.objects.new("esqueleto", arm)
esc.collection.objects.link(ao)
bpy.context.view_layer.objects.active = ao
bpy.ops.object.mode_set(mode="EDIT")
for nombre, d in rig.items():
    b = arm.edit_bones.new(nombre)
    b.head = cubo(d["head"]) or Vector((0, 0, 0))
    t = d["tail"]
    if t.get("strategy") == "CUBE":
        b.tail = cubo(t)
    else:
        b.tail = sum((aB(verts[i]) for i in t["vertex_indices"]), Vector()) / len(t["vertex_indices"])
    if (b.tail - b.head).length < .001:
        b.tail = b.head + Vector((0, 0, .05))
for nombre, d in rig.items():
    if d["parent"]:
        arm.edit_bones[nombre].parent = arm.edit_bones[d["parent"]]
bpy.ops.object.mode_set(mode="POSE")


def girar(hueso, R):
    bpy.context.view_layer.update()
    pb = ao.pose.bones[hueso]
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ R.to_4x4() @ Matrix.Translation(-h) @ pb.matrix


def apuntar(hueso, hacia):
    bpy.context.view_layer.update()
    pb = ao.pose.bones[hueso]
    d = (pb.tail - pb.head).normalized()
    girar(hueso, d.rotation_difference(Vector(hacia).normalized()).to_matrix())


def dedos(mano, cerrar):
    for d in ("index", "middle", "ring", "pinky"):
        for i, g in ((1, 55), (2, 70), (3, 45)):
            if mano == "r":
                girar("%s_%02d_r" % (d, i), Matrix.Rotation(math.radians(g * cerrar), 3, "Z"))
            else:
                girar("%s_%02d_l" % (d, i), Matrix.Rotation(math.radians(g * .25), 3, "Y"))

if V["montado"]:  # a caballo: piernas a los lados del recado, riendas en la izquierda, sable al hombro
    for l, s in (("l", 1), ("r", -1)):
        apuntar("thigh_" + l, (s * .52, -.48, -.71))
        apuntar("calf_" + l, (-s * .02, .12, -1))
        apuntar("foot_" + l, (s * .14, -1, -.12))
    apuntar("upperarm_l", (.12, -.2, -1))
    apuntar("lowerarm_l", (-.28, -1, -.05))
    apuntar("hand_l", (-.2, -1, -.2))
    apuntar("upperarm_r", (-.22, .02, -1))
    apuntar("lowerarm_r", (-.08, -1, -.12))
    apuntar("hand_r", (.1, -1, .1))
elif V["arma"] == "tambor":
    for l, s in (("l", 1), ("r", -1)):
        apuntar("upperarm_" + l, (s * .22, -.12, -1))
        apuntar("lowerarm_" + l, (-s * .12, -.9, -.45))
        apuntar("hand_" + l, (-s * .2, -1, -.6))
else:
    for l, s in (("l", 1), ("r", -1)):
        girar("thigh_" + l, Matrix.Rotation(-s * math.radians(3.5 if V["jefe"] else 1.2), 3, "Y"))
        girar("foot_" + l, Matrix.Rotation(s * math.radians(3.5 if V["jefe"] else 1.2), 3, "Y"))
    apuntar("upperarm_l", (.2, .03, -1))
    apuntar("lowerarm_l", (.075, -.08, -1))
    apuntar("hand_l", (-.02, -.07, -1))
    apuntar("upperarm_r", (-.24, .06, -1))
    apuntar("lowerarm_r", (-.06, -.62, -.8))
    apuntar("hand_r", (.2, -1, -.25))
dedos("r", 1.15 if V["arma"] != "tambor" else 1)
dedos("l", 1)
girar("head", Matrix.Rotation(math.radians(-7), 3, "Z"))
girar("thumb_01_r", Matrix.Rotation(math.radians(28), 3, "Z"))
girar("thumb_02_r", Matrix.Rotation(math.radians(35), 3, "Z"))
bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode="OBJECT")

for o in mallas:
    m = o.modifiers.new("e", "ARMATURE")
    m.object = ao
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
for o in mallas:
    nueva = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear()
    o.data = nueva
    o.vertex_groups.clear()

# ---------- fusil de chispa, con bayoneta, apoyado junto al pie derecho ----------
mano = ao.pose.bones["hand_r"]
puntas = [ao.pose.bones[n].head for n in ("index_02_r", "middle_02_r", "ring_02_r")]
medio = sum(puntas, Vector()) / 3
nudillo = medio.lerp((mano.head + mano.tail) / 2, .45)
ao_manos = {}
for n_, k_ in (("hand_l", "l"), ("hand_r", "r")):
    ao_manos[n_] = (ao.pose.bones["middle_01_" + k_].head + ao.pose.bones[n_].head) / 2
eje_base = Vector((nudillo.x - .014, nudillo.y - .006, 0))
tope = Vector((nudillo.x + .016, nudillo.y + .012, 0))
def F(z, dy=0.0):  # punto del fusil a la altura z
    return eje_base.lerp(tope, z / 1.5) + Vector((0, dy, z))


if V["arma"] == "fusil":
    # culata: perfil en (frente-fondo, alto) con espesor
    perfil = [(-.062, .0), (.07, .0), (.066, .03), (.035, .2), (.012, .33), (.018, .4), (.024, .62), (-.02, .62), (-.024, .45), (-.022, .33), (-.038, .22), (-.058, .06)]
    vs, fs = [], []
    n = len(perfil)
    for x in (-.019, .019):
        for y, z in perfil:
            vs.append(F(z, y) + Vector((x * (1 if z < .3 else .85), 0, 0)))
    fs = [list(range(n)), list(range(n, 2 * n))[::-1]] + [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)]
    bisel(objeto("culata", vs, fs, [MADERA]), .009, 3)
    cano("guardamano", [F(.6), F(.9), F(1.22)], [.021, .019, .016], MADERA, lados=14)
    cano("canon", [F(.45, .016), F(1.0, .012), F(1.47, .008)], [.0125, .0115, .0105], HIERRO, lados=14)
    for z in (.68, .93, 1.2):
        cano("abrazadera", [F(z), F(z + .022)], [.023], BRONCE, lados=16)
    cano("baqueta", [F(.7, -.02), F(1.44, -.01)], [.0042], HIERRO)
    caja_llave = [F(.43, .0), F(.54, .002)]
    cano("llave", caja_llave, [.013], HIERRO, lados=8)
    for o in [bpy.data.objects["llave"]]:
        for v in o.data.vertices:
            v.co.x -= .022
    cano("gatillo_aro", [F(.37, -.022), F(.385, -.045), F(.43, -.048), F(.462, -.027)], [.0035], BRONCE, lados=6)
    cano("martillo", [F(.5, .012) + Vector((-.03, 0, 0)), F(.535, .034) + Vector((-.032, 0, 0)), F(.55, .02) + Vector((-.032, 0, 0))], [.007, .005, .003], HIERRO, lados=6)
    cano("cantonera", [F(.004, -.058), F(.004, .066)], [.012], BRONCE, lados=8)
    cano("cubo", [F(1.44, .008), F(1.5, .008)], [.015], HIERRO, lados=12)
    cano("codo", [F(1.49, .012), F(1.515, -.024), F(1.53, -.026)], [.006], HIERRO)
    cano("hoja", [F(1.525, -.026), F(1.7, -.02), F(1.86, -.012)], [.0085, .006, .0005], HIERRO, lados=3)
    # portafusil
    cano("portafusil", [F(1.17, -.02), F(.9, -.052), F(.66, -.052), F(.4, -.05)], [.006], CUERO_BLANCO, lados=6)

elif V["arma"] == "lanada":  # el escobillón del artillero
    cano("asta", [F(.0), F(1.0), F(1.95)], [.018], MADERA, lados=12)
    cano("escobillon", [F(1.93), F(1.96), F(2.12), F(2.16)], [.03, .058, .058, .03], mat("vellon", (150, 132, 104), .98), lados=18)
    cano("atacador", [F(0), F(.02), F(.1), F(.12)], [.02, .045, .045, .02], MADERA, lados=14)
elif V["arma"] == "sable":
    puno = nudillo
    if V["montado"]:
        eje = Vector((-.05, .1, 1)).normalized()
        atras_ = Vector((0, 1, -.1)).normalized()
    else:  # envainado al costado, la mano libre
        eje = None
    if eje:
        cano("puno_sable", [puno - eje * .06, puno + eje * .06], [.015], CUERO_NEGRO, lados=10)
        cano("pomo", [puno - eje * .085, puno - eje * .06], [.012, .019], BRONCE, lados=10)
        guarda = [puno + eje * .065 + atras_ * .045, puno + eje * .06 - atras_ * .05, puno + eje * .01 - atras_ * .06, puno - eje * .06 - atras_ * .022]
        cano("guarda", guarda, [.006], BRONCE, lados=8)
        pts = [puno + eje * (.065 + .78 * i / 14) + atras_ * .1 * (i / 14) ** 2 for i in range(15)]
        cano("hoja_sable", pts, [.012] * 11 + [.011, .009, .006, .001], HIERRO, lados=4)
    else:
        h0 = Vector((J["l-shoulder"].x * .93 + .03, -.02, cintura - .03))
        h1 = h0 + Vector((.07, .16, -.68))
        pts = [h0.lerp(h1, i / 12) + Vector((0, .05, 0)) * math.sin(math.pi * i / 12) for i in range(13)]
        cano("vaina_sable", pts, [.018] * 12 + [.01], HIERRO, lados=10)
        for t_ in (.04, .35, .97):
            a_ = pts[int(t_ * 12)]
            cano("abraz", [a_, a_ + Vector((.002, .006, -.024))], [.022], BRONCE, lados=12)
        arr = (h0 - h1).normalized()
        cano("empunadura", [h0, h0 + arr * .13], [.015], CUERO_NEGRO, lados=10)
        cano("guarda", [h0 + arr * .005 + Vector((0, -.05, 0)), h0 + arr * .07 + Vector((0, -.06, 0)), h0 + arr * .135]  , [.006], BRONCE, lados=8)
elif V["arma"] == "tambor":
    c = Vector((.06, -.3, cintura - .12))
    R = Matrix.Rotation(math.radians(14), 3, "X") @ Matrix.Rotation(math.radians(12), 3, "Y")
    def anillo(z, r):
        return [c + R @ Vector((r * math.cos(math.tau * k / 36), r * math.sin(math.tau * k / 36), z)) for k in range(36)]
    def banda(z0, z1, r, m_):
        vs = anillo(z0, r) + anillo(z1, r)
        fs = [[k, (k + 1) % 36, (k + 1) % 36 + 36, k + 36] for k in range(36)] + [list(range(36))[::-1], list(range(36, 72))]
        objeto("tambor", vs, fs, [m_], suave=False)
    banda(-.13, .13, .17, BRONCE)
    banda(-.15, -.105, .182, PANO_ROJO)
    banda(.105, .15, .182, PANO_ROJO)
    banda(.146, .156, .168, mat("lienzo_parche", (214, 204, 178), .8))
    a0, a1 = anillo(-.108, .186), anillo(.108, .186)
    for k in range(0, 36, 3):
        cano("tensor", [a0[k], a1[(k + 1) % 36], a0[(k + 3) % 36]], [.0045], BLANCO, lados=6)
    for n_ in ("hand_l", "hand_r"):
        m_ = ao_manos[n_]
        cano("baqueta", [m_ + Vector((0, .02, .01)), m_.lerp(c + Vector((0, 0, .17)), .95)], [.008, .006], MADERA, lados=8)
    cinta("banderola", [(hx * .7, hombro_z + .02), (0, pecho - .05), (.02, cintura + .02)], .06, CUERO_BLANCO, .02)

for o in [o for o in esc.collection.all_objects if o.type == "MESH"]:
    if o.modifiers:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    if not o.data.color_attributes.get("tinte"):
        desgaste(o)
    o.data.color_attributes.active_color_index = 0
    o.data.color_attributes.render_color_index = 0

bpy.data.objects.remove(ao)
# Una sola malla, con un material por tela o metal
mallas = [o for o in esc.collection.all_objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in mallas:
    o.select_set(True)
bpy.context.view_layer.objects.active = mallas[0]
bpy.ops.object.join()
bpy.context.object.name = "soldado"
print("cadera:", round(J["pelvis"].z, 3), round(J["pelvis"].y, 3))
print("triángulos:", sum(len(p.vertices) - 2 for p in bpy.context.object.data.polygons))
bpy.ops.export_scene.gltf(filepath=SALIDA, export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True)
