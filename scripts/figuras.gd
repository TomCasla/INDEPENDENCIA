extends RefCounted
## Cañones, casas y otras cosas quietas, armadas con cajas, cilindros y esferas. Miran hacia +Z.
## Los soldados y caballos están en cuerpos.gd; los árboles y las piedras, en naturaleza.gd.

const Cuerpos := preload("res://scripts/cuerpos.gd")

const BLANCO := Color("ece4d0")
const NEGRO := Color("1d1a1c")
const MADERA := Color("6b4022")
const ORO := Color("d9ae4a")
const BRONCE := Color("8f6b2c")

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


## Se arma una sola vez y se comparte.
static func pedir(clave: String, armar: Callable) -> ArrayMesh:
	if not _hechas.has(clave):
		var p := Pieza.new()
		armar.call(p)
		_hechas[clave] = p.malla()
		_hechas[clave].surface_set_material(0, material())
	return _hechas[clave]


## El cuerpo de cada tipo, con los bandidos de poncho. Las animaciones están en poses.gd y los modelos en cuerpos.gd.
static func vestir(m: MeshInstance3D, tipo: String, bando: int, pelaje := 0, cat := 1) -> void:
	Cuerpos.vestir(m, tipo, 2 if bandidos and bando == 1 else bando, pelaje, cat)


static func posar(m: MeshInstance3D, pose: String, k := 0.0, llega := 1.0) -> void:
	Cuerpos.posar(m, pose, k, llega)


static func correr(m: MeshInstance3D, d: Vector3, apagado := 0.0) -> void:
	Cuerpos.correr(m, d, apagado)


## Todo lo que conviene armar antes de la batalla, para que no se trabe la primera vez que se usa.
static func pendientes() -> Array[Callable]:
	return [canon]


## Cañón de campaña: ruedas de diez rayos, cureña de dos gualderas y tubo de bronce con molduras.
static func canon() -> ArrayMesh:
	return pedir("canon", func(p: Pieza):
		var gris := Color("5d6b5a")
		var hierro := Color("2b292b")
		for s: float in [-1.0, 1.0]:
			var en := Vector3(s * .2, .235, 0)
			var gira := Basis(Vector3.BACK, PI / 2)
			for x: Array in [[.188, .222, gris], [.219, .235, hierro]]:
				var t := TorusMesh.new()
				t.inner_radius = x[0]; t.outer_radius = x[1]; t.rings = 28; t.ring_segments = 8
				p.sumar(t, Transform3D(gira, en), x[2])
			for i in 10:
				var g := i * TAU / 10
				var r := Vector3(0, sin(g), cos(g))
				p.palo(en + r * .03, en + r * .2, .013, .009, gris, 5)
			p.palo(en - Vector3(.032, 0, 0), en + Vector3(.032, 0, 0), .04, .04, gris.darkened(.15), 10)
			p.palo(en + Vector3(s * .03, 0, 0), en + Vector3(s * .045, 0, 0), .022, .018, hierro, 8)
			# Gualderas
			p.caja(.032, .1, .4, gris, Vector3(s * .062, .275, -.02), Vector3(-.12, 0, 0))
			p.caja(.034, .012, .4, hierro, Vector3(s * .062, .328, -.026), Vector3(-.12, 0, 0))
			# Baldes y cajas de munición sobre el eje
			p.caja(.07, .06, .09, gris.darkened(.2), Vector3(s * .125, .3, .0))
		p.palo(Vector3(-.23, .235, 0), Vector3(.23, .235, 0), .02, .02, hierro, 8)
		# La cola apoya en el suelo
		p.palo(Vector3(0, .02, -.72), Vector3(0, .27, -.14), .042, .06, gris, 8)
		p.caja(.09, .03, .1, hierro, Vector3(0, .025, -.72))
		p.palo(Vector3(-.09, .1, -.64), Vector3(.09, .1, -.64), .009, .009, MADERA, 5)
		# El tubo
		var e := Vector3(0, .1, 1).normalized()
		var o := Vector3(0, .335, -.24)
		var a := [[-.06, .012], [-.045, .028], [-.02, .028], [-.012, .018], [0.0, .062], [.02, .078], [.05, .074], [.055, .08], [.075, .08], [.08, .071], [.27, .064], [.275, .07], [.3, .07], [.305, .06], [.56, .048], [.6, .046], [.625, .06], [.66, .062], [.668, .05]]
		for i in range(1, a.size()):
			p.palo(o + e * a[i - 1][0], o + e * a[i][0], a[i - 1][1], a[i][1], BRONCE, 16)
		p.palo(o + e * .655, o + e * .67, .034, .034, Color("120f0e"), 12)
		p.palo(Vector3(-.09, .355, -.02), Vector3(.09, .355, -.02), .02, .02, BRONCE, 8)
		p.caja(.05, .05, .05, MADERA, Vector3(0, .27, -.23)))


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


## Bandera con su asta: celeste y blanca para el bando 0; la cruz de Borgoña para el 1.
static func bandera(bando: int) -> ArrayMesh:
	return pedir("bandera%d" % bando, func(p: Pieza):
		p.palo(Vector3.ZERO, Vector3(0, 1.05, 0), .012, .01, MADERA, 5)
		var franjas := [Color("7db4dc"), Color("f4f1e6"), Color("7db4dc")] if bando == 0 else [Color("f1ead6")]
		for i in franjas.size():
			var h := .3 / franjas.size()
			p.caja(.44, h, .008, franjas[i], Vector3(.23, 1.0 - h * (i + .5), 0))
		if bando == 1:
			for s in [-1, 1]:
				p.caja(.5, .035, .014, Color("b0241f"), Vector3(.23, .85, 0), Vector3(0, 0, s * .58)))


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
