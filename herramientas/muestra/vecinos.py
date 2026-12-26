"""Lo ejecuta partes.py para la gente del pueblo: la ropa que no es uniforme. Los nombres de las piezas dicen a qué parte van."""
CHALECO, POLLERA, GUARDA, REBOZO, DELANTAL, FAJA_P = [mat("p_" + n, c, .95) for n, c in
    (("chaleco", (90, 50, 40)), ("pollera", (120, 50, 40)), ("guarda", (200, 170, 90)), ("rebozo", (190, 180, 150)), ("delantal", (200, 190, 170)), ("faja", (150, 40, 34)))]
MUJER = V["mujer"]
PARTE_PUEBLO.update({"casaca": "blusa" if MUJER else "camisa", "pantalon": "piernas_m" if MUJER else "piernas_v", "botas": "piernas_m" if MUJER else "piernas_v",
    "pie": "piernas_m" if MUJER else "piernas_v", "chaleco": "corpino" if MUJER else "chaleco", "faja_p": "faja_m" if MUJER else "faja_v", "pollera": "pollera",
    "delantal": "delantal", "rebozo_cabeza": "rebozo_cabeza", "rebozo": "rebozo", "trenzas": "trenzas", "trenza": "trenza", "rodete": "rodete", "panuelo": "panuelo"})
botas.data.materials.clear(); botas.data.materials.append(PIEL)
if MUJER:  # abajo de la pollera, las piernas
    pantalon.data.materials.clear(); pantalon.data.materials.append(PIEL)
    bm = bmesh.new(); bm.from_mesh(pantalon.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z > J["l-knee"].z - .06], context="FACES")
    bm.to_mesh(pantalon.data); bm.free()
else:  # el calzoncillo ancho de lienzo, que se abre hacia el tobillo
    for v in pantalon.data.vertices:
        s_ = 1 if v.co.x > 0 else -1
        rod, tob = J["l-knee"], J["l-ankle"]
        t = max(0, min(1, (J["l-upper-leg"].z - .1 - v.co.z) / (J["l-upper-leg"].z - .1 - boca_bota)))
        u = max(0, min(1.2, (rod.z - v.co.z) / (rod.z - tob.z)))
        eje = Vector((s_ * (rod.x + (tob.x - rod.x) * u), rod.y + (tob.y - rod.y) * u, v.co.z))
        ang = math.atan2(v.co.y - eje.y, v.co.x - eje.x)
        v.co = eje + (v.co - eje) * (1 + (.16 + .06 * math.sin(ang * 5 + v.co.z * 9)) * t + .42 * u * t)


def de_prenda(base, nombre, material, quiero, grosor, suavizar=2):
    """Otra capa sobre una ropa ya hecha, con sus mismos pesos."""
    o = base.copy(); o.data = base.data.copy(); o.name = nombre
    esc.collection.objects.link(o)
    o.data.materials.clear(); o.data.materials.append(material)
    bm = bmesh.new(); bm.from_mesh(o.data); bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not quiero(f.calc_center_median())], context="FACES")
    no = {v: v.normal.copy() for v in bm.verts}
    for v in bm.verts:
        v.co += no[v] * grosor
    for _ in range(suavizar * 5):  # también el borde, para que no quede dentado
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if v.is_boundary], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(o.data); bm.free()
    m = o.modifiers.new("s", "SOLIDIFY"); m.thickness, m.offset = .006, 0
    return o


def pano(nombre, material, filas, lados, punto_, idx_=None, mats=None, cerrado=True, pesos_=None, grueso=.006):
    """Un paño: punto_(t, a) da cada punto; t baja de 0 a 1 y a da la vuelta (0 es el frente)."""
    vs, fs, idx = [], [], []
    n = lados if cerrado else lados + 1
    for j in range(filas):
        for k in range(n):
            vs.append(punto_(j / (filas - 1), math.tau * k / lados if cerrado else k / lados))
    for j in range(filas - 1):
        for k in range(lados):
            a, b = j * n + k, j * n + (k + 1) % n
            fs.append([a, a + n, b + n, b])
            idx.append(idx_(j, k) if idx_ else 0)
    o = objeto(nombre, vs, fs, mats or [material], idx)
    m = o.modifiers.new("s", "SOLIDIFY"); m.thickness, m.offset = grueso, 0
    gs = {}
    for i, v in enumerate(o.data.vertices):
        for h, w in pesos_(v.co).items():
            if w > 0:
                (gs.get(h) or gs.setdefault(h, o.vertex_groups.new(name=h))).add([i], w, "REPLACE")
    return o


sh = J["l-shoulder"]
nuca_y = max(v.co.y for v in cuerpo.data.vertices if v.co.z > ojo_l.z)
alto_c = max(v.co.z for v in cuerpo.data.vertices)
ancho_c = max(abs(v.co.x) for v in cuerpo.data.vertices if v.co.z > ojo_l.z + .02)
cen_y = (nuca_y + nariz.y + .02) / 2

# La faja de lana, con las puntas colgando a un costado
def faja_(t, a):
    o_ = Vector((0, J["pelvis"].y, cintura + .052 - .075 * t)); d = Vector((math.sin(a), -math.cos(a), 0))
    hit = tronco.ray_cast(o_ + d * .25, -d)[0] or o_ + d * .15
    return o_ + d * ((hit - o_).length + .012 + .004 * math.sin(t * math.pi))
pano("faja_p", FAJA_P, 4, 24, faja_, pesos_=lambda c: {"pelvis": .5, "spine_01": .5})
for x in (.075, .1):
    p0 = sobre(x, cintura, sep=.022)
    cano("faja_p_punta", [p0, p0 + Vector((.01, -.012, -.08)), p0 + Vector((.016, -.004, -.18))], [.013, .015, .012], FAJA_P, "pelvis", 6)

if not MUJER:
    # Chaleco abierto adelante
    de_prenda(casaca, "chaleco", CHALECO, lambda c: abs(c.x) < sh.x * .86 and c.z > cintura + .05 and c.z < escote - .005 and not (c.y < J["neck"].y and abs(c.x) < .028 + .16 * max(0, c.z - pecho)), .009)
    # Pañuelo al cuello
    pano("panuelo", GUARDA, 4, 18, lambda t, a: Vector((math.sin(a) * (.066 + .03 * t), J["neck"].y - .008 - math.cos(a) * (.066 + .036 * t), cuello_z + .014 - .035 * t - .055 * t * max(0, math.cos(a)) ** 6)),
         pesos_=lambda c: {"spine_03": 1})
else:
    # Corpiño sin mangas, hasta abajo del busto
    de_prenda(casaca, "chaleco", CHALECO, lambda c: abs(c.x) < sh.x * .8 and cintura + .02 < c.z < pecho + .02, .008)
    # Pollera de mucho vuelo, con tablas y dos guardas
    largo_p_ = cintura + .02 - J["l-ankle"].z - .05
    cadera = [max(.13, max((abs(v.co.x) for v in pantalon.data.vertices if abs(v.co.z - (cintura - .02 * i)) < .02), default=.13)) for i in range(12)]
    def pollera(t, a):
        z = cintura + .02 - largo_p_ * t
        i = min(11, int(max(0, cintura - z) / .02))
        r = max(cadera[i] + .02, .15 + .20 * t ** .8) if t > .02 else .135
        tabla = 1 + (.012 + .055 * t) * math.sin(a * 13) + .02 * t * math.sin(a * 5 + 1)
        return Vector((math.sin(a) * r * tabla, .012 - math.cos(a) * r * tabla * (.90 + .07 * t), z + .012 * t * math.sin(a * 3)))
    def en_pollera(c):
        t = max(0, min(1, (cintura - c.z) / largo_p_))
        w = .62 * t ** .8 * min(1, abs(c.x) / .09)
        return {"pelvis": 1 - w, "thigh_l" if c.x > 0 else "thigh_r": w}
    pano("pollera", POLLERA, 12, 39, pollera, lambda j, k: 1 if j in (8, 10) else 0, [POLLERA, GUARDA], pesos_=en_pollera)
    def delantal(t, u):
        p = pollera(.03 + .72 * t, (u - .5) * (1.0 + .35 * t))
        return p + Vector((0, -.014 - .012 * t, 0))
    pano("delantal", DELANTAL, 7, 9, delantal, cerrado=False, pesos_=en_pollera)

    # Rebozo sobre los hombros, cruzado adelante
    def rebozo(t, a):
        frente = max(0, math.cos(a))
        fin = pecho - .03 - .13 * abs(math.cos(a)) ** 1.5
        z0 = cuello_z + .014 - .07 * frente ** 2
        z = z0 + (fin - z0) * t
        h = max(0, min(1, (z0 - z) / (z0 - sh.z + .03)))
        rx_ = .075 + (hx + .10 - .075) * h ** .5
        ry_ = .075 + (.165 - .075) * h ** .5 + .012 * t + .03 * frente * t
        pl = 1 + .035 * math.sin(a * 9 + t * 5) * t
        o_ = Vector((0, J["neck"].y + .004, z)); d = Vector((math.sin(a) * rx_, -math.cos(a) * ry_, 0)) * pl
        if z < sh.z - .02 and abs(d.x) < .11:  # siempre por afuera de la blusa
            hit = tronco.ray_cast(o_ + d.normalized() * .5, -d.normalized())[0]
            if hit and (hit - o_).length + .024 > d.length:
                d = d.normalized() * ((hit - o_).length + .024)
        return o_ + d
    def en_rebozo(c):
        w = .3 * max(0, min(1, (abs(c.x) - sh.x * .8) / .07)) * max(0, min(1, (c.z - sh.z + .10) / .08))
        return {"spine_03": 1 - w, "upperarm_l" if c.x > 0 else "upperarm_r": w}
    pano("rebozo", REBOZO, 9, 32, rebozo, lambda j, k: 1 if j == 6 else 0, [REBOZO, GUARDA], pesos_=en_rebozo)
    # El que tapa la cabeza: abierto en la cara, y cae hasta los hombros
    def capucha(t, u):
        a = math.radians(52 + 256 * u)
        if t < .45:  # la bóveda
            q = t / .45 * math.pi / 2
            r, z = math.sin(q), ojo_l.z + .035 + (alto_c - ojo_l.z - .035 + .034) * math.cos(q)
            return Vector((math.sin(a) * (ancho_c + .03) * r, cen_y - math.cos(a) * (nuca_y - cen_y + .034) * r - .012 * (1 - r), z))
        q = (t - .45) / .55
        ab = .02 * math.sin(q * math.pi) * -1 + .055 * q ** 2
        return Vector((math.sin(a) * (ancho_c + .03 + ab), cen_y - math.cos(a) * (nuca_y - cen_y + .034 + ab * .8), ojo_l.z + .035 - (ojo_l.z + .035 - cuello_z + .035) * q))
    def en_cabeza(c):
        w = max(0, min(1, (c.z - cuello_z) / .06))
        return {"head": w, "spine_03": 1 - w}
    pano("rebozo_cabeza", REBOZO, 13, 26, capucha, cerrado=False, pesos_=en_cabeza)

    # Trenzas y rodete
    def trenza(nombre, x0, x1, largo_t):
        n = 13
        for i in range(n):
            t = i / (n - 1)
            z = cuello_z + .055 - largo_t * t
            x = x0 + (x1 - x0) * min(1, t * 1.6)
            y = nuca_y - .012 + .0 * t if z > cuello_z - .01 else 0
            esp = sobre(x, min(z, escote - .01), False, .016).y
            f = max(0, min(1, (cuello_z + .03 - z) / .06))
            r = .0185 * (1 - .55 * t)
            for s_ in (1, -1):
                esfera(nombre, Vector((x + s_ * r * .5 * (1 if i % 2 else .55), (nuca_y - .015) * (1 - f) + esp * f, z)), r, PELO, "head" if z > cuello_z + .005 else "spine_03", (.85, .8, 1.35))
        esfera(nombre, Vector((x1, sobre(x1, cuello_z + .055 - largo_t, False, .016).y, cuello_z + .05 - largo_t)), .012, GUARDA, "spine_03")
    trenza("trenza_", 0, 0, .36)
    trenza("trenzas", .032, .062, .33)
    trenza("trenzas", -.032, -.062, .33)
    for i in range(9):
        a = math.tau * i / 9
        esfera("rodete", Vector((math.sin(a) * .024, nuca_y + .012, ojo_l.z - .0 + math.cos(a) * .024)), .02, PELO, "head", (1, .8, 1))
