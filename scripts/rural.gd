extends RefCounted
## Lo que hay en el campo donde vive gente: la estancia, el pozo, el palenque, los corrales, los caballos atados y los animales.
## Miran hacia +Z, en la medida de la batalla (un hombre mide medio metro del juego).

const Figuras := preload("res://scripts/figuras.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")
const TAM := .5
const PARED := Color("e3d6bb")
const VIGA := Color("5a4632")
const TEJA := [Color("70493a"), Color("7a5546"), Color("5f4338"), Color("856150")]
const HUECO := Color("241a13")


## Un faldón de tejas de canal: baja desde a (la cumbrera) hasta b (el alero), a lo largo de x.
static func _tejas(p: Figuras.Pieza, x0: float, x1: float, a: Vector2, b: Vector2, r: RandomNumberGenerator) -> void:
	var medio := (a + b) / 2
	var d := b - a
	p.caja(x1 - x0, .03, d.length(), TEJA[2].darkened(.35), Vector3((x0 + x1) / 2, medio.y, medio.x), Vector3(-atan2(d.y, d.x) if d.x > 0 else PI - atan2(d.y, d.x), 0, 0))
	var n := roundi((x1 - x0) / .062)
	var filas := maxi(3, roundi(d.length() / .15))
	for i in n:
		var x := x0 + (i + .5) * (x1 - x0) / n
		for j in filas:
			var de := a + d * (float(j) / filas)
			var hasta := a + d * ((j + 1.12) / filas)
			var sube := .018 + r.randf_range(0, .005)
			p.palo(Vector3(x + r.randf_range(-.003, .003), de.y + sube, de.x), Vector3(x, hasta.y + sube + .006, hasta.x), .023, .028, (TEJA[r.randi() % 4] as Color).darkened(r.randf() * .22), 5)


static func _ventana(p: Figuras.Pieza, x: float, y: float, z: float, ancho := .15, alto := .22) -> void:
	p.caja(ancho, alto, .012, HUECO, Vector3(x, y, z))
	for s: float in [-1.0, 1.0]:
		p.caja(.018, alto + .03, .026, VIGA, Vector3(x + s * ancho / 2, y, z + .004))
	p.caja(ancho + .05, .02, .03, VIGA, Vector3(x, y + alto / 2, z + .004))
	for i in 4:
		p.palo(Vector3(x + (i - 1.5) * ancho / 4, y - alto / 2, z + .016), Vector3(x + (i - 1.5) * ancho / 4, y + alto / 2, z + .016), .0035, .0035, HUECO.lightened(.1), 4)


static func _puerta(p: Figuras.Pieza, x: float, z: float, ancho := .19, alto := .36) -> void:
	p.caja(ancho, alto, .014, VIGA.darkened(.25), Vector3(x, alto / 2, z))
	for i in 4:
		p.caja(ancho / 4 - .006, alto - .02, .012, VIGA.darkened(.08 * (i % 2)), Vector3(x + (i - 1.5) * ancho / 4, alto / 2, z + .006))
	p.caja(ancho + .07, .03, .035, VIGA, Vector3(x, alto + .015, z + .005))


## Media casa principal de La hacienda: ocupa una casilla y con la de al lado (la otra mitad) hace una sola, de galería
## corrida. La tropa sube a la azotea, que está a la altura de siempre. lado: -1 la de la izquierda, 1 la de la derecha.
static func casco(lado: int) -> ArrayMesh:
	return Figuras.pedir("casco%d" % lado, func(p: Figuras.Pieza):
		var alto := Figuras.PISO_CASA
		var s := float(lado)
		p.caja(.98, alto, .66, PARED, Vector3(-s * .01, alto / 2, -.14))
		p.caja(1.0, .03, .5, Color("8f7d64"), Vector3(0, .012, .25))  # el piso de ladrillo de la galería
		p.caja(.99, .012, .94, Color("7c5a43"), Vector3(-s * .005, alto - .004, 0))
		# Pretil atrás y en la punta; adelante, un cordón de tejas sobre los pilares
		p.caja(1.0, .09, .045, PARED, Vector3(0, alto + .045, -.45))
		p.caja(.045, .09, .72, PARED, Vector3(s * .475, alto + .045, -.11))
		p.caja(1.0, .045, .05, VIGA, Vector3(0, alto - .03, .455))
		for i in 16:
			var x := -.47 + i * .0627
			p.palo(Vector3(x, alto + .012, .40), Vector3(x, alto - .012, .50), .021, .025, (TEJA[i * 7 % 4] as Color).darkened(.05 * (i % 3)), 5)
		for x: float in [-s * .48, -s * .16, s * .16, s * .455]:
			p.palo(Vector3(x, 0, .44), Vector3(x, alto - .05, .44), .022, .018, VIGA.lightened(.08), 7)
			p.caja(.11, .022, .035, VIGA, Vector3(x, alto - .062, .44))
		_puerta(p, -s * .30, .19)
		_ventana(p, -s * .02, .26, .19)
		_ventana(p, s * .28, .26, .19)
		_ventana(p, 0, .27, -.476)
		p.caja(.012, .2, .13, HUECO, Vector3(s * .482, .27, -.14)))


## La casa grande de la estancia, al costado del campo: dos aguas de teja, galería al frente y una chimenea.
static func estancia() -> ArrayMesh:
	return Figuras.pedir("estancia", func(p: Figuras.Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 18
		p.caja(3.3, .82, 1.25, PARED, Vector3(0, .41, 0))
		p.caja(3.34, .1, 1.29, Color("9b8a72"), Vector3(0, .05, 0))
		p.caja(3.7, .05, .62, Color("8f7d64"), Vector3(0, .02, .93))
		# Los mojinetes, en escalones finos
		for i in 12:
			var y := .82 + i * .042
			var z := 1.25 * (1 - (i + .5) / 12.6)
			for x: float in [-1.62, 1.62]:
				p.caja(.07, .043, z, PARED, Vector3(x, y + .02, 0))
		_tejas(p, -1.78, 1.78, Vector2(0, 1.36), Vector2(.72, .78), r)
		_tejas(p, -1.78, 1.78, Vector2(0, 1.36), Vector2(-.76, .75), r)
		_tejas(p, -1.85, 1.85, Vector2(.66, .80), Vector2(1.27, .58), r)
		for i in 28:
			p.palo(Vector3(-1.72 + i * .127, 1.39, 0), Vector3(-1.72 + i * .127 + .14, 1.385, 0), .04, .045, TEJA[i % 4], 6)
		for i in 8:
			var x := -1.75 + i * .5
			p.palo(Vector3(x, 0, 1.2), Vector3(x, .6, 1.2), .032, .026, VIGA, 7)
			p.caja(.2, .035, .05, VIGA, Vector3(x, .57, 1.2))
		p.caja(3.62, .04, .05, VIGA, Vector3(0, .6, 1.2))
		_puerta(p, 0, .632, .26, .5)
		_puerta(p, 1.15, .632, .2, .46)
		for x: float in [-1.25, -.6, .6]:
			_ventana(p, x, .4, .632, .2, .3)
		p.caja(.22, .75, .22, PARED.darkened(.12), Vector3(-1.2, 1.25, -.3))
		p.caja(.27, .05, .27, TEJA[1], Vector3(-1.2, 1.64, -.3))
		p.caja(.7, .035, .14, VIGA, Vector3(.6, .2, .78))
		for x: float in [.32, .88]:
			p.caja(.04, .19, .12, VIGA, Vector3(x, .1, .78)))


## Pozo de agua con brocal de piedra, su roldana y el balde.
static func pozo() -> ArrayMesh:
	return Figuras.pedir("pozo", func(p: Figuras.Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for fila in 4:
			for i in 11:
				var g := TAU * (i + .5 * (fila % 2)) / 11
				p.caja(.085, .05, .055, Color("8a7d6c").lerp(Color("5f564b"), r.randf()), Vector3(sin(g) * .135, .025 + fila * .047, cos(g) * .135), Vector3(r.randf_range(-.08, .08), g + r.randf_range(-.1, .1), r.randf_range(-.08, .08)))
		p.palo(Vector3(0, .12, 0), Vector3(0, .125, 0), .11, .11, Color("0d1012"), 12)
		for s: float in [-1.0, 1.0]:
			p.palo(Vector3(s * .16, 0, 0), Vector3(s * .15, .47, 0), .017, .014, VIGA, 6)
		p.palo(Vector3(-.2, .46, 0), Vector3(.2, .47, 0), .015, .015, VIGA, 6)
		p.palo(Vector3(0, .46, 0), Vector3(0, .27, 0), .004, .004, Color("a08c62"), 4)
		p.palo(Vector3(0, .20, 0), Vector3(0, .27, 0), .028, .036, VIGA.lightened(.12), 8))


## Palenque: el palo donde se atan los caballos, con un abrevadero de tronco.
static func palenque() -> ArrayMesh:
	return Figuras.pedir("palenque", func(p: Figuras.Pieza):
		for x: float in [-.42, 0, .42]:
			p.palo(Vector3(x, -.05, 0), Vector3(x * 1.01, .3, .005), .022, .018, VIGA, 6)
		p.palo(Vector3(-.5, .27, 0), Vector3(.5, .285, .004), .018, .015, VIGA.lightened(.1), 6)
		p.caja(.5, .1, .13, VIGA.darkened(.1), Vector3(-.12, .05, .2))
		p.caja(.43, .012, .075, Color("2b3a3c"), Vector3(-.12, .099, .2)))


## Corral de palo a pique, de afuera del tablero, con la tranquera del lado +Z.
static func corral(ancho: float, hondo: float) -> ArrayMesh:
	return Figuras.pedir("corral%.1fx%.1f" % [ancho, hondo], func(p: Figuras.Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 77
		var v := Vector2(ancho, hondo) / 2
		for lado: Array in [[Vector2(-v.x, -v.y), Vector2(v.x, -v.y)], [Vector2(-v.x, -v.y), Vector2(-v.x, v.y)], [Vector2(v.x, -v.y), Vector2(v.x, v.y)], [Vector2(-v.x, v.y), Vector2(-.3, v.y)], [Vector2(.3, v.y), Vector2(v.x, v.y)]]:
			var a: Vector2 = lado[0]
			var b: Vector2 = lado[1]
			var n := roundi(a.distance_to(b) / .075)
			for i in n + 1:
				var q := a.lerp(b, float(i) / n) + Vector2(r.randf_range(-.012, .012), r.randf_range(-.012, .012))
				p.palo(Vector3(q.x, -.1, q.y), Vector3(q.x + r.randf_range(-.02, .02), r.randf_range(.3, .4), q.y + r.randf_range(-.02, .02)), .022, .015, VIGA.lerp(Color("87786a"), r.randf() * .7), 5)
			p.palo(Vector3(a.x, .24, a.y), Vector3(b.x, .25, b.y), .011, .011, Color("6d5a45"), 5)
		for y: float in [.09, .18, .27]:
			p.palo(Vector3(-.3, y, v.y), Vector3(.3, y + .01, v.y), .012, .012, VIGA.lightened(.15), 5))


## Un caballo quieto, con recado o en pelo.
static func caballo(pelaje: int, ensillado := false) -> ArrayMesh:
	var clave := "caballo-quieto-%d-%s" % [pelaje % 5, ensillado]
	if not Figuras._hechas.has(clave):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tono: Color = Cuerpos.PELAJES[pelaje % 5].srgb_to_linear()
		var crin := Color("1f1712").srgb_to_linear()
		var van := 0
		for nombre: String in ["caballo", "crines"] + (["recado", "cabezada"] if ensillado else []):
			var x: Array = Cuerpos.Cuerpo._parte(nombre, false)
			var cols: PackedFloat32Array = x[2]
			for i in x[0].size():
				var c := Color(cols[i * 4], cols[i * 4 + 1], cols[i * 4 + 2])
				match roundi(cols[i * 4 + 3]):
					12: c *= tono
					13: c *= crin
					16: c *= Color("6e3426").srgb_to_linear()
				c.a = 1
				st.set_color(c)
				st.set_normal(x[1][i])
				st.add_vertex(x[0][i])
			for i: int in x[4]:
				st.add_index(van + i)
			van += x[0].size()
		var m := st.commit()
		m.surface_set_material(0, Figuras.material())
		Figuras._hechas[clave] = m
	return Figuras._hechas[clave]


## El material de los animales del campo: el mismo que les mueve la cabeza, con los colores apagados de las batallas.
static var _pelo: ShaderMaterial


static func pelo() -> ShaderMaterial:
	if not _pelo:
		_pelo = Figuras.animal().duplicate()
		if Cuerpos.rico():
			_pelo.shader = Shader.new()
			_pelo.shader.code = Figuras.ANIMAL.replace("ALBEDO = c;", "ALBEDO = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.06, 1.0, 0.92), c, 0.55) * 0.62;")
	return _pelo


## Sal juntada en montones, como la dejan los salineros.
static func parva() -> ArrayMesh:
	return Figuras.pedir("parva", func(p: Figuras.Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 8
		p.palo(Vector3(0, -.03, 0), Vector3(0, .3, 0), .3, .03, Color("e9e6df"), 14)
		for i in 22:
			var g := r.randf() * TAU
			var d := r.randf_range(.2, .4)
			p.bola(r.randf_range(.02, .05), Color("e2ded5"), Vector3(cos(g) * d, .01, sin(g) * d), Vector3(1, .6, 1), 5))
