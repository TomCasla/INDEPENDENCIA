"""Lo ejecuta soldado.py: lo que distingue a la élite, los fusileros, el tambor y los generales. Cada pieza se llama
ad_<parte>, y partes.py la guarda en esa parte."""
BANDA_A, BANDA_B = mat("banda_a", (150, 30, 28), .9), mat("banda_b", (228, 224, 212), .9)


def aro_manga(nombre, l, lejos, alto, material, hueso="lowerarm_", sale=.004, huesos=("elbow", "hand")):
    """Una vuelta de galón alrededor de la manga, a cierta parte del hueso."""
    a, b = J[l + "-" + huesos[0]], J[l + "-" + huesos[1]]
    d = (b - a).normalized()
    c = a.lerp(b, lejos)
    u = d.orthogonal().normalized()
    w = d.cross(u)
    ropa = arbol([casaca, punos])
    vs, fs = [], []
    n = 16
    for e in (-alto / 2, alto / 2):
        for k in range(n):
            q = u * math.cos(math.tau * k / n) + w * math.sin(math.tau * k / n)
            hit = ropa.ray_cast(c + d * e + q * .14, -q)[0]
            r = (hit - c - d * e).length if hit else .05
            vs.append(c + d * e + q * (r + sale))
    for k in range(n):
        fs.append([k, (k + 1) % n, (k + 1) % n + n, k + n])
    o = rigido(objeto(nombre, vs, fs, [material]), hueso + l)
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .003, 0
    return o


def cordon(nombre, puntos, r, material, sep=.012):
    fino = []
    for (x0, z0), (x1, z1) in zip(puntos, puntos[1:]):
        fino += [(x0 + (x1 - x0) * i / 4, z0 + (z1 - z0) * i / 4) for i in range(4)]
    fino.append(puntos[-1])
    return pesar_como(cano(nombre, [sobre(x, z, True, sep) for x, z in fino], [r], material, None, 6))


if "elite" in V["extras"]:
    # Alamares: trencillas doradas de botón a botón, cordones del hombro al pecho, medalla y galones en las mangas
    for i in range(6):
        z = cuello_z - .072 - i * (cuello_z - .072 - cintura - .06) / 5.4
        for dz in (-.0055, .0055):
            cinta("ad_elite", [(-.092 + .006 * i, z + dz + .006), (0, z + dz), (.092 - .006 * i, z + dz + .006)], .0055, ORO, .0062, grueso=.003)
    for baja in (0, .035):
        cordon("ad_elite_c", [(-hx * .86, hombro_z + .02), (-hx * .80, hombro_z - .06 - baja), (-hx * .58, pecho + .02 - baja * 1.3), (-hx * .28, pecho + .035 - baja), (-.02, pecho + .085)], .0052, ORO, .016)
    for dx in (0, .012):  # los herretes
        p0 = sobre(-hx * .82 + dx, hombro_z - .08, sep=.02)
        pesar_como(cano("ad_elite_h", [p0, p0 + Vector((0, -.004, -.075)), p0 + Vector((0, -.002, -.11))], [.004, .005, .002], ORO, None, 5))
    m_ = sobre(.075, pecho + .02, sep=.02)
    pesar_como(cano("ad_elite_m", [m_ + Vector((0, 0, .032)), m_], [.010, .008], CELESTE, None, 4))
    pesar_como(esfera("ad_elite_m", m_ + Vector((0, -.002, -.014)), .015, ORO, "spine_03", (1, .3, 1)))
    for l in "lr":
        aro_manga("ad_elite_g", l, .70, .010, ORO)
        aro_manga("ad_elite_g", l, .64, .010, ORO)

if "tambor" in V["extras"]:
    # La pechera blanca, vueltas blancas en las mangas y hombreras de nido de golondrina
    o = prenda("ad_tambor", BLANCO, lambda c: c.y < J["neck"].y and abs(c.x) < .052 + .30 * max(0, c.z - cintura - .05) and abs(c.x) < .125 and cintura + .035 < c.z < cuello_z - .035, .0165, 1)
    for l in "lr":
        for k in (.30, .52, .74):
            aro_manga("ad_tambor_v", l, k, .020, BLANCO, "upperarm_", .004, ("shoulder", "elbow"))
        aro_manga("ad_tambor_v", l, .62, .016, BLANCO)
        s_ = 1 if l == "l" else -1
        sh = J[l + "-shoulder"]
        arriba = arbol([casaca]).ray_cast(Vector((sh.x * .95, sh.y, 2.5)), Vector((0, 0, -1)))[0]
        pesar_como(esfera("ad_tambor_n", arriba + Vector((s_ * .012, 0, -.010)), .058, BLANCO, "clavicle_" + l, (.75, 1.0, .42)))

if "gorra" in V["extras"]:
    # Gorra de cuartel: vincha de paño, copa blanda volcada hacia un lado con su borla, y visera corta
    vuelta = [(0, 0, .002), (.034, .0, .004), (.036, .0, -.001), (.085, .008, .004), (.120, .022, -.002), (.142, .040, -.022), (.150, .056, -.05)]
    for desde_, hasta, material in ((0, 2, PANO_ROJO), (2, 7, PANO_CASACA)):
        rigido(torno("ad_gorra", [((dx, cab_y + .004 * h / .1, base_z + h - dx * .5), rx + e, ry + e) for h, dx, e in vuelta[desde_:hasta]], material, 28), "head")
    p0 = Vector((.056 + rx - .055, cab_y - .01, base_z + .125))
    cano("ad_gorra_b", [p0 + Vector((-.03, 0, .012)), p0 + Vector((.012, -.004, -.004)), p0 + Vector((.026, -.006, -.035))], [.004], PANO_ROJO, "head", 5)
    cano("ad_gorra_b", [p0 + Vector((.026, -.006, -.033)), p0 + Vector((.028, -.006, -.045)), p0 + Vector((.029, -.006, -.082))], [.006, .011, .013], PANO_ROJO, "head", 7)
    for z_ in (.034,):
        pts = [Vector((math.cos(math.tau * k / 24) * (rx + .006), cab_y + math.sin(math.tau * k / 24) * (ry + .006), base_z + z_)) for k in range(25)]
        cano("ad_gorra_g", pts, [.0032], BRONCE, "head", 5)
    vs, fs = [], []
    for j, (rr, z) in enumerate(((1.0, base_z + .008), (1.17, base_z - .003), (1.33, base_z - .015))):
        for k in range(17):
            a = math.radians(-60 + 120 * k / 16)
            e = 1 + (rr - 1) * math.cos(a * 1.35)
            vs.append(Vector((math.sin(a) * rx * e, cab_y - math.cos(a) * ry * e, z)))
    for j in range(2):
        for k in range(16):
            a = j * 17 + k
            fs.append([a, a + 17, a + 18, a + 1])
    o = rigido(objeto("ad_gorra_v", vs, fs, [CUERO_NEGRO]), "head")
    m = o.modifiers.new("s", "SOLIDIFY")
    m.thickness, m.offset = .005, 0
    for r_, m_, dy in ((.022, ESC1, 0), (.015, ESC2, -.004), (.007, ESC1, -.008)):
        esfera("ad_gorra_e", Vector((0, cab_y - ry - .008 + dy, base_z + .066)), r_, m_, "head", (1, .25, 1))

if "vincha" in V["extras"]:
    for z_, e in ((.020, 0),):
        rigido(torno("ad_vincha", [((0, cab_y + .004, base_z + z_ - .014), rx + .006, ry + .006), ((0, cab_y + .004, base_z + z_), rx + .008, ry + .008), ((0, cab_y + .004, base_z + z_ + .016), rx + .004, ry + .004)], FAJA, 22, False), "head")
    n_ = Vector((.012, cab_y + ry + .008, base_z + .018))
    esfera("ad_vincha_n", n_, .012, FAJA, "head")
    for dx in (-.012, .016):
        cano("ad_vincha_p", [n_, n_ + Vector((dx, .012, -.03)), n_ + Vector((dx * 1.6, .010, -.075))], [.004, .009, .006], FAJA, "head", 5)

if "bordado" in V["extras"]:
    # El oro de los generales: bordes del cuello y los puños, y ramos bordados en el pecho
    for l in "lr":
        for k in (.70, .755, .92):
            aro_manga("ad_bordado", l, k, .009, ORO, sale=.006)
    for s_ in (1, -1):
        for i in range(7):
            z = cuello_z - .066 - i * .034
            cinta("ad_bordado", [(s_ * .010, z), (s_ * (.034 + .004 * math.sin(i * 2)), z + .012), (s_ * (.066 - .004 * i), z + .006)], .0085, ORO, .0065, grueso=.003)

if "banda" in V["extras"]:
    # La banda de una orden, del hombro derecho a la cadera izquierda
    for sep_, ancho_, m_ in ((.0105, .066, BANDA_A), (.0125, .026, BANDA_B)):
        camino = [(-hx * (.70 - 1.40 * i / 5), hombro_z + .035 + (cintura + .008 - hombro_z - .035) * i / 5) for i in range(6)]
        for adelante in (True, False):
            cinta("ad_banda", camino, ancho_, m_, sep_, adelante, .003)

if "estrella" in V["extras"]:
    # La placa de la orden, en el lado del corazón
    c_ = sobre(.092, pecho + .005, sep=.014)
    vs = [c_ + Vector((0, -.008, 0))]
    for k in range(16):
        r_ = .031 if k % 2 == 0 else .014
        vs.append(c_ + Vector((math.sin(math.tau * k / 16) * r_, 0, math.cos(math.tau * k / 16) * r_)))
    pesar_como(objeto("ad_estrella", vs, [[0, 1 + (k + 1) % 16, 1 + k] for k in range(16)] + [list(range(1, 17))], [HIERRO], suave=False))
    pesar_como(esfera("ad_estrella_c", c_ + Vector((0, -.006, 0)), .010, CELESTE, "spine_03", (1, .4, 1)))

if "medallas" in V["extras"]:
    for i, m_ in enumerate((PANO_ROJO, BLANCO, CELESTE)):
        c_ = sobre(.062 + .028 * i, pecho + .035, sep=.014)
        pesar_como(caja("ad_medallas", c_, (.018, .005, .03), m_, "spine_03", ancho=.001))
        pesar_como(esfera("ad_medallas_m", c_ + Vector((0, -.003, -.027)), .0125, ORO, "spine_03", (1, .3, 1)))
