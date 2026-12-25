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
const CASACA := [Color("2c62b8"), Color("b02a25"), Color("5a4632")]
const VIVO := {"F0": Color("e8c24a"), "I0": Color("c23a2c"), "F1": Color("ecdca8"), "I1": Color("e9e2cf"), "F2": Color("8c5a34"), "I2": Color("7a2f22")}

static var _hechas := {}
## Si está en true, el bando 1 se dibuja como bandidos (ponchos en lugar de uniformes).
static var bandidos := false
static var _material: StandardMaterial3D


class Pieza:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var base := Transform3D.IDENTITY

	func sumar(m: PrimitiveMesh, t: Transform3D, col: Color) -> void:
		var a := m.get_mesh_arrays()
		var primero := v.size()
		t = base * t
		col = col.srgb_to_linear()
		var nb := t.basis.inverse().transposed()
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			v.append(t * p)
			c.append(col)
		for p: Vector3 in a[Mesh.ARRAY_NORMAL]:
			n.append((nb * p).normalized())
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(primero + i)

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


## Cuántos cuadros tiene cada animación. Las que no están tienen uno solo.
const CUADROS := {marcha = 12, carga = 12, dispara = 5, recarga = 8, pelea = 10, huida = 12, festejo = 10, rodilla_tira = 5, redobla = 8, encabrita = 12}


static func _cuadro(pose: String, k: float) -> int:
	return clampi(int(k * CUADROS.get(pose, 1)), 0, CUADROS.get(pose, 1) - 1)


## tipo: I infantería, F fusilero, J general, S artillero sin fusil, T tambor. k: avance de la animación, de 0 a 1.
static func soldado(tipo: String, bando: int, pose: String, k := 0.0) -> ArrayMesh:
	var n := _cuadro(pose, k)
	if bandidos and bando == 1:
		bando = 2
	return pedir("s%s%d%s%d" % [tipo, bando, pose, n], func(p): _soldado(p, tipo, bando, pose, float(n) / CUADROS.get(pose, 1)))


static func montado(bando: int, pelo: int, pose := "quieto", k := 0.0) -> ArrayMesh:
	var n := _cuadro(pose, k)
	if bandidos and bando == 1:
		bando = 2
	return pedir("c%d%d%s%d" % [bando, pelo, pose, n], func(p): _montado(p, bando, pelo, pose, float(n) / CUADROS.get(pose, 1)))


## Todo lo que conviene armar antes de la batalla, para que no se trabe la primera vez que se usa.
static func pendientes() -> Array[Callable]:
	var l: Array[Callable] = []
	for pose: String in ["marcha", "carga", "pelea", "dispara", "recarga", "huida", "festejo"]:
		for n in CUADROS[pose]:
			var k: float = (n + .5) / CUADROS[pose]
			for b in 2:
				for t: String in ["I", "F", "J", "S"]:
					if (pose in ["dispara", "recarga"] and t != "F") or (t == "S" and pose == "carga"):
						continue
					l.append(soldado.bind(t, b, pose, k))
				if pose in ["marcha", "pelea", "huida", "festejo"]:
					for pelo in 4:
						l.append(montado.bind(b, pelo, pose, k))
	# Las de las formaciones
	for b in 2:
		for n in 12:
			var k := (n + .5) / 12
			l.append(soldado.bind("T", b, "marcha", k))
			for pelo in 4:
				l.append(montado.bind(b, pelo, "encabrita", k))
		for n in CUADROS.rodilla_tira:
			l.append(soldado.bind("F", b, "rodilla_tira", (n + .5) / CUADROS.rodilla_tira))
		for n in CUADROS.redobla:
			l.append(soldado.bind("T", b, "redobla", (n + .5) / CUADROS.redobla))
		for t: String in ["I", "F"]:
			for pose: String in ["firme", "clava"]:
				l.append(soldado.bind(t, b, pose))
	return l


## Rodilla (o corva) entre la cadera y el pie. dobla: 1 hacia adelante, -1 hacia atrás.
static func _rodilla(cadera: Vector3, pie: Vector3, hueso: float, dobla: float) -> Vector3:
	var d := pie - cadera
	var sale := sqrt(maxf(0.0004, hueso * hueso - d.length_squared() / 4))
	return (cadera + pie) / 2 + Vector3(0, d.z, -d.y).normalized() * sale * dobla


## Pie que va y viene: apoyado al ir hacia atrás, en el aire al ir hacia adelante. Devuelve (y, z).
static func _pisada(k: float, largo: float, alto: float) -> Vector2:
	return Vector2(.04 + maxf(0, -sin(k * TAU)) * alto, cos(k * TAU) * largo)


## Estocada: se echa atrás, sale rápido y vuelve. De -0.4 a 1.
static func _golpe(k: float) -> float:
	if k < .3:
		return -.4 * sin(k / .3 * PI / 2)
	if k < .45:
		return lerpf(-.4, 1, (k - .3) / .15)
	return 1 - smoothstep(.55, 1.0, k)


static func _soldado(p: Pieza, tipo: String, bando: int, pose: String, k: float, montado := false) -> void:
	var casaca: Color = CASACA[bando]
	var vivo: Color = VIVO[("F" if tipo == "F" else "I") + str(bando)]
	var jefe := tipo == "J"
	var poncho := bando == 2
	var pantalon := Color("6e6250") if poncho else BLANCO
	if jefe:
		casaca = casaca.darkened(0.3)
		vivo = ORO
	var tambor := tipo == "T"
	if tambor and not poncho:
		# Los tambores llevaban los colores del regimiento al revés
		var c := casaca
		casaca = vivo; vivo = c
	var hincado := pose in ["rodilla", "rodilla_tira", "clava"]
	var g := _golpe(k) if pose == "pelea" else 0.0
	var inc: float = {"carga": .12, "pelea": .09 + g * .07, "dispara": -.05 * (1 - k) if tipo != "S" else .06, "huida": .16, "festejo": -.03, "firme": .08, "clava": .05, "rodilla_tira": -.04 * (1 - k)}.get(pose, 0.0)
	var o := Vector3(0, .4 if montado else 0.0, 0)
	if hincado:
		# Una rodilla en tierra y el otro pie adelante
		o.y = -.2
		for s: float in [-1.0, 1.0]:
			var cadera := o + Vector3(s * .055, .46, 0)
			var pie := Vector3(s * .065, .04, .19) if s < 0 else Vector3(s * .065, .06, -.23)
			var rod := _rodilla(cadera, pie, .216, 1) if s < 0 else Vector3(s * .06, .05, -.03)
			p.palo(pie, rod, .046, .05, NEGRO)
			p.palo(rod, cadera, .05, .058, pantalon)
			p.caja(.075, .05, .14, NEGRO, pie + Vector3(0, -.015, .03 if s < 0 else -.02))
	elif not montado:
		var pies := [Vector2(.04, .01), Vector2(.04, -.01)]
		match pose:
			"marcha": pies = [_pisada(k, .15, .1), _pisada(k + .5, .15, .1)]
			"carga", "huida": pies = [_pisada(k, .25, .2), _pisada(k + .5, .25, .2)]
			"apunta", "dispara", "firme": pies = [Vector2(.04, -.1), Vector2(.04, .1)]
			"pelea": pies = [Vector2(.04, -.17), Vector2(.04, .1 + maxf(0, g) * .1)]
		var salto := maxf(0, sin(k * TAU)) * .13
		if pose == "festejo":
			pies = [Vector2(.04 + salto, .03), Vector2(.04 + salto * .8, -.03)]
			o.y = salto - .01
		elif pose in ["marcha", "carga", "pelea", "huida"]:
			o.y = -.02
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var cadera := o + Vector3(s * .055, .46, 0)
			var pie := Vector3(s * .065, pies[i].x, pies[i].y)
			var rod := _rodilla(cadera, pie, .216, 1)
			p.palo(pie, rod, .046, .05, NEGRO)
			p.palo(rod, cadera, .05, .058, pantalon)
			p.caja(.075, .05, .14, NEGRO, pie + Vector3(0, -.015, .03))
	p.palo(o + Vector3(0, .43, 0), o + Vector3(0, .8, inc), .095, .125, casaca, 9)
	p.bola(.125, casaca, o + Vector3(0, .79, inc), Vector3(1, .5, .75))
	if poncho:
		p.palo(o + Vector3(0, .5, inc * .3), o + Vector3(0, .84, inc), .2, .07, vivo, 8)
		p.palo(o + Vector3(0, .56, inc * .4), o + Vector3(0, .6, inc * .5), .187, .175, Color("d8c9a4"), 8)
	for s: float in ([] if poncho else [-1.0, 1.0]):
		p.caja(.035, .38, .02, BLANCO, o + Vector3(0, .64, inc * .55 + .112), Vector3(.1 + inc, 0, s * .5))
		p.bola(.045, vivo, o + Vector3(s * .135, .8, inc), Vector3(1.2, .6, 1), 6)
	p.palo(o + Vector3(0, .48, 0), o + Vector3(0, .515, 0), .108, .108, ORO if jefe else BLANCO, 9)
	if not jefe and not poncho:
		p.caja(.17, .2, .1, MADERA, o + Vector3(0, .72, inc - .16))
	p.palo(o + Vector3(0, .8, inc), o + Vector3(0, .87, inc), .055, .055, vivo)
	p.bola(.08, PIEL, o + Vector3(0, .925, inc + .01), Vector3(1, 1.12, 1))
	var ch := o + Vector3(0, .975, inc)
	if jefe:
		p.caja(.38, .13, .1, NEGRO, ch + Vector3(0, .07, 0))
		p.caja(.39, .025, .11, ORO, ch + Vector3(0, .13, 0))
		p.palo(ch + Vector3(0, .1, .04), ch + Vector3(0, .27, .04), .025, .02, Color("7db4dc") if bando == 0 else Color("c22"))
	elif poncho:
		p.palo(ch + Vector3(0, .01, 0), ch + Vector3(0, .03, 0), .17, .165, Color("3a2a1c"), 10)
		p.palo(ch + Vector3(0, .03, 0), ch + Vector3(0, .13, 0), .085, .07, Color("3a2a1c"), 8)
	else:
		p.palo(ch, ch + Vector3(0, .17, 0), .085, .1, NEGRO, 10)
		p.caja(.13, .015, .07, NEGRO, ch + Vector3(0, .005, .09))
		p.caja(.06, .06, .02, ORO, ch + Vector3(0, .08, .09))
		p.palo(ch + Vector3(0, .15, .06), ch + Vector3(0, .29, .06), .018, .028, vivo, 6)
	# Brazos y arma: g0 culata, g1 boca, m1 y m2 las manos
	var g0 := Vector3(-.15, .5, .08); var g1 := Vector3(-.19, 1.24, -.22)
	var m1 := Vector3(-.15, .56, .13); var m2 := Vector3(.15, .45, .05)
	var sable := Vector3(.02, .42, -.12)
	match pose:
		"marcha":
			m2 += Vector3(0, .02, .13 * cos(k * TAU))
		"apunta", "dispara", "rodilla", "rodilla_tira":
			var r := (1 - k) if pose in ["dispara", "rodilla_tira"] else 0.0
			var atras := Vector3(0, .02, -.07) * r
			g0 = Vector3(-.08, .84, 0) + atras; g1 = Vector3(-.02, .87 + .1 * r, .78) + atras
			m1 = Vector3(-.06, .8, .14) + atras; m2 = Vector3(-.01, .83 + .04 * r, .42) + atras
		"recarga":
			g0 = Vector3(-.02, .06, .2); g1 = Vector3(-.02, .8, .22)
			m1 = Vector3(-.04, .66, .2); m2 = Vector3(.02, .98 + .13 * sin(k * TAU), .24)
			p.palo(g1, m2 + Vector3(-.03, .1, 0), .007, .007, ACERO, 4)
		"clava":
			# Culata contra el suelo y bayoneta a la altura del pecho del caballo
			g0 = Vector3(-.12, .26, .02); g1 = Vector3(-.05, .74, .6)
			m1 = g0.lerp(g1, .3); m2 = g0.lerp(g1, .6)
		"carga", "pelea", "firme":
			var va := Vector3(0, .05, .24) * g
			g0 = Vector3(-.17, .52, -.18) + va; g1 = Vector3(-.03, .74, .66) + va
			m1 = Vector3(-.14, .55, 0) + va; m2 = Vector3(-.05, .64, .36) + va
		"huida":
			# Tira el fusil y corre braceando
			m1 = Vector3(-.17, .68, .1 + .17 * cos(k * TAU + PI)); m2 = Vector3(.17, .68, .1 + .17 * cos(k * TAU))
		"festejo":
			var sube := .05 * sin(k * TAU)
			g0 = Vector3(-.2, .92 + sube, .1); g1 = Vector3(-.26, 1.64 + sube, .02)
			m1 = Vector3(-.21, 1.08 + sube, .09); m2 = Vector3(.24, 1.14 + sube * 2, .08)
	var con_sable := montado or jefe
	if con_sable:
		m1 = Vector3(-.1, .55, .2) if montado else Vector3(-.16, .5, .05)
		m2 = Vector3(.2, .57, .15)
		if pose == "carga" or (montado and pose == "marcha"):
			m2 = Vector3(.22, 1.0, .2)
			sable = Vector3(-.02, .3, .36)
		elif pose == "festejo":
			m2 = Vector3(.2, 1.14 + .05 * sin(k * TAU), .08)
			sable = Vector3(.12 * sin(k * TAU), .46, .04)
		elif pose == "pelea":
			var a := lerpf(-.1, 2.0, (g + .4) / 1.4)
			m2 = Vector3(.2, .8 + .26 * cos(a), .06 + .26 * sin(a))
			sable = Vector3(-.03, cos(a), sin(a)) * .47
	elif tambor:
		if not pose in ["huida", "festejo"]:
			# Dos golpes por paso, una mano y la otra
			m1 = Vector3(-.13, .66 + .09 * maxf(0, sin(k * TAU * 2)), .16)
			m2 = Vector3(.13, .66 + .09 * maxf(0, -sin(k * TAU * 2)), .16)
			p.palo(o + m1, o + Vector3(-.03, .61 + (m1.y - .66) * 1.6, .3), .011, .008, MADERA, 4)
			p.palo(o + m2, o + Vector3(.03, .61 + (m2.y - .66) * 1.6, .3), .011, .008, MADERA, 4)
		p.palo(o + Vector3(0, .36, .24), o + Vector3(0, .57, .27), .115, .115, vivo, 12)
		p.palo(o + Vector3(0, .34, .237), o + Vector3(0, .37, .241), .125, .125, ORO, 12)
		p.palo(o + Vector3(0, .56, .269), o + Vector3(0, .59, .273), .125, .125, ORO, 12)
		p.palo(o + Vector3(0, .585, .272), o + Vector3(0, .597, .274), .112, .112, BLANCO, 12)
	elif tipo == "S":
		if pose == "pelea":
			# Se defienden a golpes con la baqueta del cañón
			var a := lerpf(-.5, 1.7, (g + .4) / 1.4)
			m1 = Vector3(-.05, .82 + .2 * cos(a), .1 + .2 * sin(a)); m2 = m1 + Vector3(.1, -.05, 0)
			var largo := Vector3(0, cos(a), sin(a))
			p.palo(o + m1 - largo * .12, o + m1 + largo * .52, .016, .016, MADERA, 5)
			p.palo(o + m1 + largo * .5, o + m1 + largo * .64, .038, .038, NEGRO, 6)
		elif pose == "dispara":
			m1 = Vector3(-.1, .94, .1); m2 = Vector3(.1, .94, .1)
		elif not pose in ["huida", "festejo"]:
			m1 = Vector3(-.12, .62, .22) if pose == "marcha" else Vector3(-.15, .47, .06)
			m2 = m1 * Vector3(-1, 1, 1)
	for x: Array in [[-1.0, m1], [1.0, m2]]:
		var h := o + Vector3(x[0] * .13, .78, inc)
		var m: Vector3 = o + x[1]
		var codo := h.lerp(m, .5) + Vector3(x[0] * .06, -.06, -.02)
		p.palo(h, codo, .043, .038, casaca, 6)
		p.palo(codo, m, .038, .034, casaca, 6)
		p.bola(.034, PIEL, m, Vector3.ONE, 6)
	if con_sable:
		p.palo(o + m2, o + m2 + sable, .015, .005, Color("eef2f5"), 5)
	elif tipo != "S" and not tambor and pose != "huida":
		g0 += o; g1 += o
		var d := g1 - g0
		p.palo(g0, g0 + d * .24, .036, .022, MADERA, 5)
		p.palo(g0 + d * .22, g0 + d * .85, .02, .016, MADERA, 5)
		p.palo(g0 + d * .3 + Vector3(0, .014, 0), g1 + Vector3(0, .012, 0), .012, .01, ACERO, 5)
		p.palo(g1, g1 + d * .26, .01, .002, Color("eef2f5"), 4)


static func _montado(p: Pieza, bando: int, pelo: int, pose: String, k: float) -> void:
	# Galopa subiendo y bajando; al pelear levanta las manos
	if pose in ["marcha", "huida"]:
		p.base = Transform3D(Basis(Vector3.RIGHT, .08 * sin(k * TAU)), Vector3(0, .03 + .035 * cos(k * TAU), 0))
	elif pose in ["pelea", "festejo"]:
		p.base = Transform3D(Basis(Vector3.RIGHT, -.1 - .07 * sin(k * TAU)), Vector3(0, .03, 0))
	elif pose == "encabrita":
		# Se para sobre las patas de atrás
		var sube := .75 * sin(k * PI) + .06 * sin(k * TAU * 3) * sin(k * PI)
		p.base = Transform3D(Basis.IDENTITY, Vector3(0, .04, -.3)) * Transform3D(Basis(Vector3.RIGHT, -sube), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, .3))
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
	for i in 4:
		var delante := i < 2
		var x := -.09 if i % 2 == 0 else .09
		var cadera := Vector3(x, .62, .28 if delante else -.27)
		var pie := Vector3(x, .04, cadera.z + (.02 if delante else -.04))
		if pose in ["marcha", "huida"]:
			var q := _pisada(k + (0.0 if delante else .5) + (i % 2) * .14, .3, .24)
			pie = Vector3(x, q.x, cadera.z + q.y)
		elif pose in ["pelea", "festejo"] and delante:
			pie = Vector3(x, .2 + .08 * sin(k * TAU + i * PI), cadera.z + .16)
		elif pose == "encabrita":
			if delante:
				pie = Vector3(x, .3 + .1 * sin(k * TAU * 3 + i * PI), cadera.z + .22).lerp(pie, 1 - sin(k * PI))
			else:
				pie = p.base.affine_inverse() * Vector3(x, .04, -.3)
		var rod := _rodilla(cadera, pie, .3, 1 if delante else -1)
		p.palo(rod, cadera, .042, .07, c, 6)
		p.palo(pie, rod, .03, .04, c, 6)
		p.palo(pie - Vector3(0, .03, 0), pie + Vector3(0, .03, 0), .042, .036, crin, 6)
	p.caja(.4, .16, .32, Color(CASACA[bando]), Vector3(0, .77, -.04))
	p.caja(.41, .03, .33, ORO, Vector3(0, .69, -.04))
	_soldado(p, "I", bando, "carga" if pose == "encabrita" else pose, k, true)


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


## Cactus de la Quebrada.
static func cardon(v: int) -> ArrayMesh:
	return pedir("cardon%d" % v, func(p: Pieza):
		var c: Color = [Color("5f7440"), Color("6b7d48"), Color("566b3c")][v]
		var alto: float = [.95, .75, 1.15][v]
		p.palo(Vector3.ZERO, Vector3(0, alto, 0), .065, .06, c, 8)
		p.bola(.06, c, Vector3(0, alto, 0), Vector3.ONE, 8)
		for i in [2, 1, 3][v]:
			var a: float = i * 2.3 + v
			var codo := Vector3(cos(a) * .17, alto * (.42 + .09 * i), sin(a) * .17)
			var punta := codo + Vector3(0, alto * .34, 0)
			p.palo(Vector3(0, codo.y - .07, 0), codo, .045, .045, c, 7)
			p.palo(codo, punta, .046, .042, c, 7)
			p.bola(.046, c, codo, Vector3.ONE, 7)
			p.bola(.042, c, punta, Vector3.ONE, 7))


## Casa de adobe con techo de paja.
static func rancho() -> ArrayMesh:
	return pedir("rancho", func(p: Pieza):
		p.caja(2.0, .85, 1.2, Color("b08a5e"), Vector3(0, .42, 0))
		p.caja(.36, .62, .04, Color("3c2818"), Vector3(-.3, .31, .6))
		p.caja(.26, .24, .04, Color("3c2818"), Vector3(.5, .5, .6))
		for s: float in [-1.0, 1.0]:
			p.caja(2.4, .09, .95, Color("a88d4e"), Vector3(0, 1.05, s * .37), Vector3(s * .55, 0, 0))
		p.caja(1.96, .4, .5, Color("b08a5e"), Vector3(0, .9, 0))
		for x: float in [-1.05, 1.05]:
			p.palo(Vector3(x, 0, 1.0), Vector3(x, .78, 1.0), .035, .03, MADERA, 5)
		p.caja(2.4, .05, .5, Color("9c8247"), Vector3(0, .79, .85), Vector3(.12, 0, 0))
		# Corral de palo a pique
		for i in 9:
			p.palo(Vector3(1.4 + i * .16, 0, .5), Vector3(1.4 + i * .16, .36, .5), .025, .02, MADERA, 4))


## Pared baja de piedra, del largo de una casilla, sobre el eje x.
static func pirca() -> ArrayMesh:
	return pedir("pirca", func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 33
		for fila in 3:
			for i in 8 - fila % 2:
				p.bola(r.randf_range(.065, .08), Color("9a8b78").lerp(Color("6f6358"), r.randf()), Vector3(-.44 + (i + .5 * (fila % 2)) * .125, .04 + fila * .075, r.randf_range(-.015, .015)), Vector3(1.05, .72, .9), 5))


## Una casilla de puente de tablones, para cruzar de norte a sur. Las barandas van aparte.
static func puente() -> ArrayMesh:
	return pedir("puente", func(p: Pieza):
		for i in 9:
			p.caja(1.0, .03, .105, MADERA.lerp(Color("9a7248"), .35 + .35 * (i * 7 % 5) / 4.0), Vector3(0, .012, -.6 + i * .15)))


static func baranda() -> ArrayMesh:
	return pedir("baranda", func(p: Pieza):
		for z: float in [-.6, -.2, .2, .6]:
			p.palo(Vector3(0, 0, z), Vector3(0, .24, z), .028, .025, MADERA, 5)
		p.palo(Vector3(0, .22, -.64), Vector3(0, .22, .64), .022, .022, Color("7a5533"), 5))


## Mata de juncos para las orillas.
static func junco() -> ArrayMesh:
	return pedir("junco", func(p: Pieza):
		for i in 9:
			var a := i * 2.4
			var o := Vector3(cos(a), 0, sin(a)) * .02 * sqrt(i)
			p.palo(o, o * 2.2 + Vector3(0, .24 + .05 * (i % 4), 0), .009, .003, Color("7d8c43") if i % 3 else Color("a89a55"), 3))


const ADOBE := [Color("e9dcc0"), Color("dcc7a0"), Color("e3d2c0"), Color("d3b892")]
const PISO_CASA := .5  # altura de la azotea, donde se para la tropa


## Casa colonial de techo plano, del tamaño de una casilla, con un pretil bajo para tirar desde arriba.
static func casa(v: int) -> ArrayMesh:
	return pedir("casa%d" % v, func(p: Pieza):
		var c: Color = ADOBE[v % 4]
		var h := PISO_CASA
		p.caja(.96, h, .96, c, Vector3(0, h / 2, 0))
		p.caja(.98, .06, .98, c.darkened(.35), Vector3(0, .03, 0))
		p.caja(.88, .012, .88, Color("8f553b"), Vector3(0, h + .002, 0))
		for i in 4:
			var b := Basis(Vector3.UP, i * PI / 2)
			p.base = Transform3D(b)
			p.caja(1.0, .11, .06, c.lightened(.12), Vector3(0, h + .05, .47))
			# Una puerta al frente y ventanas con reja a los costados
			if i == v % 4:
				p.caja(.2, .34, .02, Color("4b2d1a"), Vector3(-.16, .17, .485))
				p.caja(.26, .03, .03, c.darkened(.25), Vector3(-.16, .355, .485))
				p.caja(.14, .16, .02, Color("33241a"), Vector3(.24, .28, .485))
			else:
				for x: float in [-.22, .22]:
					p.caja(.13, .17, .02, Color("33241a"), Vector3(x, .28, .485))
					for k in 3:
						p.caja(.008, .17, .01, Color("1d1a1c"), Vector3(x - .04 + k * .04, .28, .5))
			for x: float in [-.3, 0.0, .3]:
				p.palo(Vector3(x, h - .04, .47), Vector3(x, h - .05, .55), .016, .016, MADERA, 4)
		p.base = Transform3D.IDENTITY)


## La iglesia: la misma azotea, con la torre de la campana en la esquina de atrás.
static func campanario(atras: int) -> ArrayMesh:
	return pedir("campanario%d" % atras, func(p: Pieza):
		var c := Color("f3ead6")
		var h := PISO_CASA
		p.caja(.96, h, .96, c, Vector3(0, h / 2, 0))
		p.caja(.88, .012, .88, Color("8f553b"), Vector3(0, h + .002, 0))
		for i in 4:
			p.base = Transform3D(Basis(Vector3.UP, i * PI / 2))
			p.caja(1.0, .1, .06, c.darkened(.06), Vector3(0, h + .05, .47))
			p.caja(.22, .36, .02, Color("4b2d1a"), Vector3(0, .18, .485))
			p.palo(Vector3(0, .36, .47), Vector3(0, .36, .5), .11, .11, Color("4b2d1a"), 10)
		p.base = Transform3D.IDENTITY
		for x: float in [-.36, .36]:
			var o := Vector3(x, 0, .36 * atras)
			p.caja(.25, 1.15, .25, c, o + Vector3(0, .57, 0))
			p.caja(.29, .04, .29, c.darkened(.15), o + Vector3(0, 1.15, 0))
			for sx: float in [-.095, .095]:
				for sz: float in [-.095, .095]:
					p.caja(.05, .22, .05, c, o + Vector3(sx, 1.28, sz))
			p.bola(.06, BRONCE, o + Vector3(0, 1.27, 0), Vector3(1, 1.1, 1), 8)
			p.caja(.28, .04, .28, c.darkened(.15), o + Vector3(0, 1.4, 0))
			p.bola(.13, Color("a9502f"), o + Vector3(0, 1.42, 0), Vector3(1, 1.1, 1), 10)
			p.palo(o + Vector3(0, 1.54, 0), o + Vector3(0, 1.74, 0), .009, .009, NEGRO, 4)
			p.palo(o + Vector3(-.05, 1.67, 0), o + Vector3(.05, 1.67, 0), .009, .009, NEGRO, 4))


## Carretas volcadas, barriles y bolsas que cortan la calle.
static func barricada(v: int) -> ArrayMesh:
	return pedir("barricada%d" % v, func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 90 + v
		for i in 9:
			var x := -.4 + i * .1
			p.caja(.09, r.randf_range(.26, .42), .035, MADERA.lerp(Color("8a6238"), r.randf()), Vector3(x, .19, .02), Vector3(r.randf_range(-.25, .25), 0, r.randf_range(-.18, .18)))
		p.palo(Vector3(-.46, .2, .06), Vector3(.46, .27, .06), .022, .022, Color("4d2f19"), 5)
		var t := TorusMesh.new()
		t.inner_radius = .15; t.outer_radius = .19; t.rings = 14; t.ring_segments = 5
		var lado_ := -.24 if v % 2 else .24
		p.sumar(t, Transform3D(Basis.from_euler(Vector3(1.25, 0, .15)), Vector3(lado_, .22, .16)), Color("4d2f19"))
		for i in 4:
			var a := i * PI / 4 + .2
			p.palo(Vector3(lado_ - cos(a) * .17, .22 - sin(a) * .17, .16), Vector3(lado_ + cos(a) * .17, .22 + sin(a) * .17, .16), .012, .012, MADERA, 4)
		for i in 7:
			p.bola(.1, Color("b7a077").darkened(r.randf() * .15), Vector3(-.36 + i * .12, .05 + .08 * (i % 2), -.14), Vector3(1.1, .6, .8), 7)
		for z: float in [.1, -.02]:
			p.palo(Vector3(-lado_, 0, z + .1), Vector3(-lado_, .24, z + .1), .075, .075, Color("7a4f2b"), 9))


static func escombros(v: int) -> ArrayMesh:
	return pedir("escombros%d" % v, func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 60 + v
		for s: Array in [[Vector3(-.44, .16, -.2), .32, .5], [Vector3(.44, .11, .15), .22, .45], [Vector3(.1, .1, -.45), .2, .6]]:
			var acostado: bool = absf(s[0].z) > .4
			p.caja(s[2] if acostado else .08, s[1], .08 if acostado else s[2], ADOBE[v % 4].darkened(.1), s[0])
		for i in 26:
			var a := r.randf() * TAU
			var d := r.randf_range(.2, .47)
			var l := r.randf_range(.05, .13)
			p.caja(l, l * .7, l * 1.2, ADOBE[i % 4].darkened(r.randf() * .4) if i % 3 else Color("a9502f"), Vector3(cos(a) * d, l * .3, sin(a) * d), Vector3(r.randf(), r.randf() * TAU, r.randf()))
		p.palo(Vector3(-.4, .03, .3), Vector3(.2, .22, -.38), .025, .025, MADERA, 5))


## Dos pilares con un arco y la bandera del que defiende: la entrada de la ciudad.
static func entrada(bando: int) -> ArrayMesh:
	return pedir("entrada%d" % bando, func(p: Pieza):
		var c := Color("f0e6cf")
		for x: float in [-.45, .45]:
			p.caja(.12, .95, .16, c, Vector3(x, .47, 0))
			p.caja(.17, .05, .21, c.darkened(.15), Vector3(x, .96, 0))
		p.caja(1.02, .1, .14, c, Vector3(0, 1.03, 0))
		p.caja(1.08, .04, .19, Color("a9502f"), Vector3(0, 1.1, 0))
		p.palo(Vector3(0, 1.1, 0), Vector3(0, 1.75, 0), .014, .011, MADERA, 5)
		var franjas := [Color("7db4dc"), Color("f4f1e6"), Color("7db4dc")] if bando == 0 else [Color("f1ead6")]
		for i in franjas.size():
			var h: float = .28 / franjas.size()
			p.caja(.42, h, .01, franjas[i], Vector3(.22, 1.73 - h * (i + .5), 0))
		if bando == 1:
			for s in [-1, 1]:
				p.caja(.47, .035, .016, Color("b0241f"), Vector3(.22, 1.59, 0), Vector3(0, 0, s * .56)))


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
