"""Se ejecuta al final de caballo.py en modo juego: reparte el caballo en sus partes, lo lleva a las proporciones del
caballo del juego (scripts/poses.gd), le da huesos según dónde cae cada punto, le saca triángulos y lo guarda."""
import pickle

mallas = [o for o in esc.collection.all_objects if o.type == "MESH"]
for o in mallas:
    if o.modifiers:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    if not o.data.color_attributes.get("tinte"):
        liso(o)


def parte_de(n):
    n = n.split(".")[0]
    if n in ("muserola", "frontal", "carrillera", "argolla", "pata_freno", "rienda"):
        return "cabezada"
    if n in ("jerga", "matra", "carona", "basto", "cojinillo", "sobrepuesto", "cincha", "cinchon", "estribera", "estribo", "tabla", "lazo", "t"):
        return "recado"
    if n in ("pelo", "flequillo", "maslo"):
        return "crines"
    return "caballo"


grupos = {}
for o in mallas:
    if o.name.split(".")[0] == "rienda":   # las riendas las arma cuerpos.gd, hasta la mano del jinete
        continue
    p = parte_de(o.name)
    # los botones de plata son bolas: los de la cara van con la cabezada
    if o.name.split(".")[0] == "b" and o.data.materials[0].name == "plata":
        p = "cabezada"
    grupos.setdefault(p, []).append(o)


def tramo(t, x):
    if x <= t[0][0]:
        return t[0][1] + (x - t[0][0]) * .6
    for (a, va), (b, vb) in zip(t, t[1:]):
        if x <= b:
            return va + (vb - va) * (x - a) / (b - a)
    return t[-1][1] + (x - t[-1][0]) * .6


ALTOS = [(0, 0), (.085, .05), (.444, .33), (.906, .60), (1.31, .83), (1.63, 1.135)]


def a_juego(v):
    z = v.z * .945 if v.z < .8 else v.z - .044   # el criollo es compacto
    return Vector((v.x * 1.05 * .60, tramo(ALTOS, z), -v.y * .532 + .025))


H = {"LOMO": 16, "CUELLO": 17, "TESTA": 18, "PATA": 19, "CANIA": 23, "CASCO": 27, "COLA": 31}


def suave(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


for o in mallas:
    if o.name.split(".")[0] in ("argolla", "pata_freno", "estribo"):
        c = sum((a_juego(v.co) for v in o.data.vertices), Vector()) / len(o.data.vertices)
        print("partes:", o.name, [round(x, 3) for x in c])


def huesos_de(p, parte):
    """p ya está en las medidas del juego. Devuelve (hueso, otro hueso, cuánto del otro)."""
    x, y, z = p
    if parte == "recado":
        return H["LOMO"], H["LOMO"], 0.0
    cerca_pata = y < .62 and abs(x) > .02 and (abs(z - .29) < .14 or abs(z + .29) < .16)
    if parte == "caballo" and cerca_pata:
        i = (0 if x < 0 else 1) if z > 0 else (2 if x < 0 else 3)
        if y > .50:
            return H["LOMO"], H["PATA"] + i, 1 - suave(.50, .62, y)
        if y > .29:
            return H["PATA"] + i, H["CANIA"] + i, 1 - suave(.29, .38, y)
        if y > .05:
            return H["CANIA"] + i, H["CASCO"] + i, 1 - suave(.05, .11, y)
        return H["CASCO"] + i, H["CASCO"] + i, 0.0
    if z < -.40 and (parte == "crines" or z < -.52):
        return H["LOMO"], H["COLA"], suave(-.40, -.47, z) if False else max(0, min(1, (-.40 - z) / .07))
    t = ((z - .27) * .6 + (y - .74) * .8) / .42     # a lo largo del cuello
    if (z > .50 and y > .76) or t > .98:
        return H["CUELLO"], H["TESTA"], 1.0 if (z > .54 or t > 1.06) else .7
    if z > .10 and y > .62 and t > -.1:
        w = suave(-.1, .45, t)
        return H["LOMO"], H["CUELLO"], w
    return H["LOMO"], H["LOMO"], 0.0


ROLES = {"pelaje": 12, "crin": 13, "matra": 16}
BRILLO = {"plata": .85, "ojo": .7, "casco": .35, "cuero_suela": .35, "cuero_pardo": .35, "cuero_negro": .35, "pelaje": .1}
CUAL = {"caballo": 3200, "crines": 1900, "recado": 1500, "cabezada": 320}
SALIDA_PARTES = {}
for nombre, obs in grupos.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    junto = bpy.context.object
    for lejos, k in ((False, 1.0), (True, .25)):
        o = junto.copy(); o.data = junto.data.copy(); esc.collection.objects.link(o)
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        if tris > CUAL[nombre] * k:
            m = o.modifiers.new("d", "DECIMATE")
            m.ratio = CUAL[nombre] * k / tris
            m.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="d")
        me = o.data
        me.calc_loop_triangles()
        tinte = me.color_attributes["tinte"].data
        hechos, verts, normales, colores, datos, indices = {}, [], [], [], [], []
        for t in me.loop_triangles:
            mat_ = me.materials[t.material_index]
            mn = mat_.name
            tri = []
            for vi in t.vertices:
                clave = (vi, mn)
                if clave not in hechos:
                    v = me.vertices[vi]
                    p = a_juego(v.co)
                    n = v.normal
                    rol = ROLES.get(mn, 0)
                    c = tinte[vi].color
                    if rol == 0:
                        base = next(nd for nd in mat_.node_tree.nodes if nd.type == "MIX").inputs[6].default_value
                        col = (base[0] * c[0], base[1] * c[1], base[2] * c[2])
                    else:
                        col = (c[0], c[1], c[2])
                    a, b, w = huesos_de(p, nombre)
                    hechos[clave] = len(verts)
                    verts.append((p.x, p.y, p.z))
                    normales.append((n.x, n.z, -n.y))
                    colores.append((col[0], col[1], col[2], rol))
                    datos.append((a, b, w, BRILLO.get(mn, 0.0)))
                tri.append(hechos[clave])
            indices += [tri[0], tri[2], tri[1]]
        SALIDA_PARTES[(nombre, lejos)] = (verts, normales, colores, datos, indices)
        bpy.data.objects.remove(o)
with open(SALIDA, "wb") as f:
    pickle.dump(SALIDA_PARTES, f)
print("partes:", " ".join("%s=%d/%d" % (n, len(SALIDA_PARTES[(n, False)][4]) // 3, len(SALIDA_PARTES[(n, True)][4]) // 3) for n in grupos))
