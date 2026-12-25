extends RefCounted
## Modelos simples armados con cajas, cilindros y esferas. Miran hacia +Z.
## Cuando haya modelos realistas, se reemplaza este archivo.

const PIEL := Color("c98d62")
const BLANCO := Color("ece4d0")
const NEGRO := Color("1d1a1c")
const MADERA := Color("6b4022")
const ORO := Color("d9ae4a")
const ACERO := Color("c8ccd2")
const BRONCE := Color("8f6b2c")
const CASACA := [Color("2c62b8"), Color("b02a25")]
const VIVO := {"F0": Color("e8c24a"), "I0": Color("c23a2c"), "F1": Color("ecdca8"), "I1": Color("e9e2cf")}

static var _hechas := {}
static var _material: StandardMaterial3D


class Pieza:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	func sumar(m: PrimitiveMesh, t: Transform3D, col: Color) -> void:
		var a := m.get_mesh_arrays()
		var base := v.size()
		col = col.srgb_to_linear()
		var nb := t.basis.inverse().transposed()
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			v.append(t * p)
			c.append(col)
		for p: Vector3 in a[Mesh.ARRAY_NORMAL]:
			n.append((nb * p).normalized())
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(base + i)

	func caja(x: float, y: float, z: float, col: Color, en: Vector3, giro := Vector3.ZERO) -> void:
		var m := BoxMesh.new()
		m.size = Vector3(x, y, z)
		sumar(m, Transform3D(Basis.from_euler(giro), en), col)

	func palo(a: Vector3, b: Vector3, r1: float, r2: float, col: Color, lados := 7) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = r1; m.top_radius = r2; m.height = a.distance_to(b)
		m.radial_segments = lados; m.rings = 0
		m.cap_top = r2 > .03; m.cap_bottom = r1 > .03
		var d := (b - a).normalized()
		var bas := Basis.IDENTITY if d.is_equal_approx(Vector3.UP) else Basis(Quaternion(Vector3.UP, d))
		sumar(m, Transform3D(bas, (a + b) / 2), col)

	func bola(r: float, col: Color, en: Vector3, esc := Vector3.ONE, detalle := 9) -> void:
		var m := SphereMesh.new()
		m.radius = r; m.height = r * 2; m.radial_segments = detalle; m.rings = 3 if detalle < 7 else 4
		sumar(m, Transform3D(Basis.from_scale(esc), en), col)

	func malla() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


static func material() -> StandardMaterial3D:
	if not _material:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.roughness = 0.85
	return _material


## clase: soldado, montado, cañon, arbol, roca. Se arma una sola vez y se comparte.
static func pedir(clave: String, armar: Callable) -> ArrayMesh:
	if not _hechas.has(clave):
		var p := Pieza.new()
		armar.call(p)
		_hechas[clave] = p.malla()
		_hechas[clave].surface_set_material(0, material())
	return _hechas[clave]


static func soldado(tipo: String, bando: int, pose: String) -> ArrayMesh:
	return pedir("s%s%d%s" % [tipo, bando, pose], func(p): _soldado(p, tipo, bando, pose, false))


static func montado(bando: int, pelo: int) -> ArrayMesh:
	return pedir("c%d%d" % [bando, pelo], func(p): _montado(p, bando, pelo))


static func _soldado(p: Pieza, tipo: String, bando: int, pose: String, sin_piernas: bool, alza := 0.0) -> void:
	var casaca: Color = CASACA[bando]
	var vivo: Color = VIVO[("F" if tipo == "F" else "I") + str(bando)]
	var jefe := tipo == "J"
	if jefe:
		casaca = casaca.darkened(0.3)
		vivo = ORO
	var inc := 0.12 if pose == "carga" else 0.0
	var paso: float = {"marcha": 0.09, "carga": 0.17, "apunta": 0.08}.get(pose, 0.01)
	var o := Vector3(0, alza, 0)
	if not sin_piernas:
		for s: float in [-1.0, 1.0]:
			var rod := Vector3(s * .06, .24, s * paso * .75 + .01)
			var pie := Vector3(s * .065, .04, s * paso)
			p.palo(pie, rod, .046, .05, NEGRO)
			p.palo(rod, Vector3(s * .055, .46, 0), .05, .058, BLANCO)
			p.caja(.075, .05, .14, NEGRO, Vector3(pie.x, .025, pie.z + .03))
	p.palo(o + Vector3(0, .43, 0), o + Vector3(0, .8, inc), .095, .125, casaca, 9)
	p.bola(.125, casaca, o + Vector3(0, .79, inc), Vector3(1, .5, .75))
	for s: float in [-1.0, 1.0]:
		p.caja(.035, .38, .02, BLANCO, o + Vector3(0, .64, inc * .55 + .112), Vector3(.1 + inc, 0, s * .5))
		p.bola(.045, vivo, o + Vector3(s * .135, .8, inc), Vector3(1.2, .6, 1), 6)
	p.palo(o + Vector3(0, .48, 0), o + Vector3(0, .515, 0), .108, .108, ORO if jefe else BLANCO, 9)
	if not jefe:
		p.caja(.17, .2, .1, MADERA, o + Vector3(0, .72, inc - .16))
	p.palo(o + Vector3(0, .8, inc), o + Vector3(0, .87, inc), .055, .055, vivo)
	p.bola(.08, PIEL, o + Vector3(0, .925, inc + .01), Vector3(1, 1.12, 1))
	var ch := o + Vector3(0, .975, inc)
	if jefe:
		p.caja(.38, .13, .1, NEGRO, ch + Vector3(0, .07, 0))
		p.caja(.39, .025, .11, ORO, ch + Vector3(0, .13, 0))
		p.palo(ch + Vector3(0, .1, .04), ch + Vector3(0, .27, .04), .025, .02, Color("7db4dc") if bando == 0 else Color("c22"))
	else:
		p.palo(ch, ch + Vector3(0, .17, 0), .085, .1, NEGRO, 10)
		p.caja(.13, .015, .07, NEGRO, ch + Vector3(0, .005, .09))
		p.caja(.06, .06, .02, ORO, ch + Vector3(0, .08, .09))
		p.palo(ch + Vector3(0, .15, .06), ch + Vector3(0, .29, .06), .018, .028, vivo, 6)
	# Brazos y arma
	var g0 := Vector3(-.15, .5, .08); var g1 := Vector3(-.19, 1.24, -.22)
	var m1 := Vector3(-.15, .56, .13); var m2 := Vector3(.15, .45, .05)
	if pose == "apunta":
		g0 = Vector3(-.08, .84, 0); g1 = Vector3(-.02, .87, .78); m1 = Vector3(-.06, .8, .14); m2 = Vector3(-.01, .83, .42)
	elif pose == "carga":
		g0 = Vector3(-.17, .52, -.18); g1 = Vector3(-.03, .74, .66); m1 = Vector3(-.14, .55, 0); m2 = Vector3(-.05, .64, .36)
	if sin_piernas or jefe:
		m2 = Vector3(.24, 1.08, .16)
	for x: Array in [[-1.0, m1], [1.0, m2]]:
		var h := o + Vector3(x[0] * .13, .78, inc)
		var m: Vector3 = o + x[1]
		var codo := h.lerp(m, .5) + Vector3(x[0] * .06, -.06, -.02)
		p.palo(h, codo, .043, .038, casaca, 6)
		p.palo(codo, m, .038, .034, casaca, 6)
		p.bola(.034, PIEL, m, Vector3.ONE, 6)
	if sin_piernas or jefe:
		p.palo(o + m2, o + m2 + Vector3(-.03, .42, .22), .015, .005, Color("eef2f5"), 5)
	elif pose != "nada":
		var d := g1 - g0
		p.palo(g0, g0 + d * .24, .036, .022, MADERA, 5)
		p.palo(g0 + d * .22, g0 + d * .85, .02, .016, MADERA, 5)
		p.palo(g0 + d * .3 + Vector3(0, .014, 0), g1 + Vector3(0, .012, 0), .012, .01, ACERO, 5)
		p.palo(g1, g1 + d * .26, .01, .002, Color("eef2f5"), 4)


static func _montado(p: Pieza, bando: int, pelo: int) -> void:
	var c := Color(["8a5a34", "5c3820", "4a2f1e", "7a4a28"][pelo])
	var crin := Color("2a1a10")
	p.palo(Vector3(0, .67, -.26), Vector3(0, .67, .26), .185, .175, c, 10)
	p.bola(.19, c, Vector3(0, .68, -.25), Vector3(1, 1.05, 1))
	p.bola(.18, c, Vector3(0, .67, .26), Vector3(1, 1.1, 1))
	p.palo(Vector3(0, .72, .3), Vector3(0, 1.05, .56), .13, .075, c, 8)
	p.palo(Vector3(0, 1.08, .52), Vector3(0, .93, .8), .078, .045, c, 8)
	p.bola(.05, crin, Vector3(0, .925, .81), Vector3.ONE, 6)
	for s: float in [-1.0, 1.0]:
		p.palo(Vector3(s * .035, 1.1, .52), Vector3(s * .045, 1.2, .5), .022, .004, c, 4)
		p.palo(Vector3(s * .06, .87, 0), Vector3(s * .21, .68, .12), .06, .048, BLANCO, 6)
		p.palo(Vector3(s * .21, .7, .12), Vector3(s * .21, .42, .03), .05, .038, NEGRO, 6)
		p.caja(.06, .045, .14, NEGRO, Vector3(s * .21, .41, .07))
	for i in 5:
		p.caja(.03, .15, .1, crin, Vector3(0, 1.12 - i * .075, .45 - i * .06), Vector3(-.7, 0, 0))
	p.palo(Vector3(0, .74, -.38), Vector3(0, .62, -.6), .03, .055, crin, 6)
	p.palo(Vector3(0, .62, -.6), Vector3(0, .34, -.68), .055, .012, crin, 6)
	for l: Array in [[-.09, .28, .22, .46, .34, .24], [.09, .28, .06, .34, .04, .04], [-.09, -.27, -.1, .36, -.2, .04], [.09, -.27, -.02, .33, -.12, .04]]:
		var rod := Vector3(l[0], l[3], l[1] + l[2])
		var pie := Vector3(l[0], l[5], l[1] + l[4])
		p.palo(rod, Vector3(l[0], .6, l[1]), .042, .07, c, 6)
		p.palo(pie, rod, .03, .04, c, 6)
		p.palo(pie - Vector3(0, .03, 0), pie + Vector3(0, .03, 0), .042, .036, crin, 6)
	p.caja(.4, .16, .32, Color(CASACA[bando]), Vector3(0, .77, -.04))
	p.caja(.41, .03, .33, ORO, Vector3(0, .69, -.04))
	_soldado(p, "I", bando, "nada", true, .4)


static func canon() -> ArrayMesh:
	return pedir("canon", func(p: Pieza):
		for s: float in [-1.0, 1.0]:
			var t := TorusMesh.new()
			t.inner_radius = .18; t.outer_radius = .23; t.rings = 16; t.ring_segments = 5
			p.sumar(t, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * .17, .23, 0)), MADERA)
			for i in 4:
				var r := Vector3(0, sin(i * PI / 4), cos(i * PI / 4)) * .19
				p.palo(Vector3(s * .17, .23, 0) - r, Vector3(s * .17, .23, 0) + r, .013, .013, MADERA, 4)
		p.palo(Vector3(-.21, .23, 0), Vector3(.21, .23, 0), .027, .027, NEGRO)
		p.palo(Vector3(0, .31, -.26), Vector3(0, .41, .42), .078, .052, BRONCE, 12)
		p.palo(Vector3(0, .405, .4), Vector3(0, .412, .45), .064, .064, BRONCE, 12)
		p.bola(.038, BRONCE, Vector3(0, .305, -.29), Vector3.ONE, 7)
		p.caja(.13, .09, .34, MADERA, Vector3(0, .27, -.06), Vector3(-.1, 0, 0))
		p.palo(Vector3(0, .04, -.7), Vector3(0, .26, -.12), .035, .046, MADERA))


static func arbol(v: int) -> ArrayMesh:
	return pedir("arbol%d" % v, func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 40 + v
		var tonos := [Color("3f5c2a"), Color("547434"), Color("6d8c3c")]
		p.palo(Vector3.ZERO, Vector3(.03, .55, 0), .05, .032, Color("5b3d25"), 6)
		for i in 9:
			var y := r.randf_range(.5, .95)
			var a := r.randf() * TAU
			var rad := r.randf_range(0, .24) * (1.35 - y)
			p.bola(r.randf_range(.13, .2), tonos[2 if y > .8 else (1 if y > .64 else 0)], Vector3(cos(a) * rad, y, sin(a) * rad), Vector3(1, .8, 1), 8))


static func roca(v: int) -> ArrayMesh:
	return pedir("roca%d" % v, func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 7 + v
		var base := Pieza.new()
		base.bola(.42, Color("8d8175"), Vector3.ZERO, Vector3(1, .8, .9), 8)
		var mov := {}
		# Caras planas: cada triángulo con sus propios vértices
		for i in range(0, base.idx.size(), 3):
			var t: Array[Vector3] = []
			for j in 3:
				var q := base.v[base.idx[i + j]]
				var k := Vector3i(q * 1000)
				if not mov.has(k):
					mov[k] = q * r.randf_range(.8, 1.15)
				t.append(mov[k])
			var nor := (t[2] - t[0]).cross(t[1] - t[0]).normalized()
			if nor.length() < .5:
				continue
			var col := Color("8d8175").lerp(Color("6f655c"), r.randf())
			for j in 3:
				p.idx.append(p.v.size())
				p.v.append(t[j]); p.n.append(nor); p.c.append(col.srgb_to_linear()))
