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
		# Un grano sobre todo lo quieto (adobe, paja, madera, piedra), para que no parezca plástico
		var ruido := FastNoiseLite.new()
		ruido.frequency = .06
		ruido.fractal_octaves = 4
		var tinte := Gradient.new()
		tinte.set_color(0, Color(.66, .66, .66))
		tinte.set_color(1, Color.WHITE)
		var grano := NoiseTexture2D.new()
		grano.seamless = true
		grano.generate_mipmaps = true
		grano.noise = ruido
		grano.color_ramp = tinte
		_material.albedo_texture = grano
		_material.albedo_color = Color(1.18, 1.18, 1.18)
		_material.uv1_triplanar = true
		_material.uv1_scale = Vector3.ONE * 2.2
	return _material


## Lo mismo en la estética realista: cal gastada que deja ver el adobe, chorreaduras y barro al pie.
const CURTIDO := "
shader_type spatial;
varying vec3 q;
varying vec3 m;
float az(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(az(i), az(i + vec3(1, 0, 0)), f.x), mix(az(i + vec3(0, 1, 0)), az(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(az(i + vec3(0, 0, 1)), az(i + vec3(1, 0, 1)), f.x), mix(az(i + vec3(0, 1, 1)), az(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { q = VERTEX; m = NORMAL; }
void fragment() {
	vec3 w = q + (MODEL_MATRIX[3].xyz) * 1.7;  // que no haya dos casas iguales
	float a = vn(w * 5.0);
	float b = vn(w * 17.0);
	float c = vn(w * 61.0);
	float pared = 1.0 - smoothstep(0.4, 0.8, abs(m.y));
	float cal = smoothstep(0.38, 0.55, dot(COLOR.rgb, vec3(0.3, 0.5, 0.2)));
	vec3 col = COLOR.rgb * mix(vec3(0.80, 0.715, 0.60), vec3(0.72), step(COLOR.r, COLOR.b)) * (0.60 + 0.28 * a + 0.20 * b + 0.12 * c);
	float chorrea = vn(vec3((w.x + w.z) * 24.0, w.y * 1.6, 3.0));
	col *= 1.0 - pared * cal * 0.30 * smoothstep(0.52, 0.85, chorrea);
	// Donde se cayó el revoque asoman los adobes
	float falta = a * 0.62 + b * 0.28 + c * 0.10 + 0.13 * smoothstep(0.30, 0.0, q.y) - 0.12 * smoothstep(0.5, 1.2, q.y);
	float roto = pared * cal * smoothstep(0.655, 0.675, falta) * step(q.y, 1.35);
	vec2 l = vec2(abs(m.x) > 0.5 ? q.z : q.x, q.y) / vec2(0.11, 0.045);
	l.x += 0.5 * mod(floor(l.y), 2.0);
	vec2 junta = abs(fract(l) - 0.5);
	float barro = smoothstep(0.36, 0.46, max(junta.x * 0.95, junta.y));
	col = mix(col, mix(vec3(0.27, 0.165, 0.095), vec3(0.15, 0.10, 0.065), barro) * (0.7 + 0.6 * b), roto);
	col = mix(col, vec3(0.20, 0.145, 0.09) * (0.7 + 0.6 * b), 0.75 * pared * smoothstep(0.17, 0.0, q.y + (b - 0.5) * 0.12));
	// En los techos, tierra juntada
	col = mix(col, vec3(0.21, 0.155, 0.10), (1.0 - pared) * smoothstep(0.42, 0.75, a * 0.7 + b * 0.3) * 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
	float alto = (b * 0.5 + c * 0.35) * 0.006 - roto * (0.006 + barro * 0.003);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	float cerca = 1.0 - clamp(fwidth(q.x + q.y + q.z) * 40.0, 0.0, 1.0);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(alto) * r1 + dFdy(alto) * r2) * cerca);
}"
static var _curtido: ShaderMaterial


## Cambia el material común por el curtido, si va.
static func curtir(n: GeometryInstance3D) -> void:
	var malla: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D else (n as MeshInstance3D).mesh
	if not Cuerpos.rico() or malla == null or malla.get_surface_count() != 1 or not malla.surface_get_material(0) in [null, _material]:
		return
	if not _curtido:
		_curtido = ShaderMaterial.new()
		_curtido.shader = Shader.new()
		_curtido.shader.code = CURTIDO
	n.material_override = _curtido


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
	return [canon, canon_rodante]


## Cañón de campaña de a 4: el modelo está en modelos/tropa.bin (lo arma herramientas/armar_modelos.py), en partes para
## que el bronce y el hierro brillen y la madera no, y para que las ruedas giren. Este va entero, para los que no se mueven.
static func canon() -> ArrayMesh:
	return _de_modelo("canon", [["canon", Transform3D.IDENTITY], ["rueda", _eje(1)], ["rueda", _eje(-1)]])


const RUEDA := .235  # el radio
const EJE := .212  # de la mitad del cañón a cada rueda


static func _eje(lado: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.0 if lado > 0 else PI), Vector3(lado * EJE, RUEDA, 0))


## El cañón que rueda: un nodo con la cureña (meta "cuna", que cabecea sobre el eje) y las dos ruedas (meta "ruedas").
static func canon_rodante() -> Node3D:
	var n := Node3D.new()
	var cuna := MeshInstance3D.new()
	cuna.mesh = _de_modelo("cuna", [["canon", Transform3D(Basis.IDENTITY, Vector3(0, -RUEDA, 0))]])
	cuna.position.y = RUEDA
	n.add_child(cuna)
	# La palanca que se cruza en la cola para llevarlo
	var palanca := MeshInstance3D.new()
	palanca.mesh = pedir("palanca", func(p: Pieza): p.palo(Vector3(-.19, 0, 0), Vector3(.19, 0, 0), .011, .009, MADERA, 7))
	palanca.position = Vector3(0, .045 - RUEDA, -.605)
	palanca.visible = false
	cuna.add_child(palanca)
	var ruedas := []
	for lado: float in [1.0, -1.0]:
		var r := MeshInstance3D.new()
		r.mesh = _de_modelo("rueda", [["rueda", Transform3D.IDENTITY]])
		r.transform = _eje(lado)
		n.add_child(r)
		ruedas.append(r)
	n.set_meta("cuna", cuna)
	n.set_meta("palanca", palanca)
	n.set_meta("ruedas", ruedas)
	return n


## Junta partes del modelo, cada una en su lugar, en una malla con lo mate y lo que brilla por separado.
static func _de_modelo(clave: String, partes: Array, lejos := false) -> ArrayMesh:
	if not _hechas.has(clave):
		var malla := ArrayMesh.new()
		for metal: bool in [false, true]:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var colores := PackedColorArray()
			var idx := PackedInt32Array()
			for parte: Array in partes:
				var nombre: String = parte[0] + ("_metal" if metal else "_mate")
				var x: Array = Cuerpos.Cuerpo._parte(nombre, lejos)
				if x.is_empty():
					x = Cuerpos.Cuerpo._parte(nombre, false)
				if x.is_empty():
					continue
				var t: Transform3D = parte[1]
				var cols: PackedFloat32Array = x[2]
				for i: int in x[4]:
					idx.append(i + v.size())
				for i in x[0].size():
					colores.append(Color(cols[i * 4], cols[i * 4 + 1], cols[i * 4 + 2]))
				v.append_array(t * (x[0] as PackedVector3Array))
				n.append_array(Transform3D(t.basis) * (x[1] as PackedVector3Array))
			if v.is_empty():
				continue
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_COLOR] = colores
			a[Mesh.ARRAY_INDEX] = idx
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var mat := material()
			if metal:
				mat = mat.duplicate()
				mat.metallic = 0.45
				mat.roughness = 0.45
			malla.surface_set_material(int(metal), mat)
		_hechas[clave] = malla
	return _hechas[clave]


## Casa de adobe con techo de paja.
static func rancho() -> ArrayMesh:
	return pedir("rancho", func(p: Pieza):
		p.caja(2.0, .85, 1.2, Color("b08a5e"), Vector3(0, .42, 0))
		p.caja(.36, .62, .04, Color("3c2818"), Vector3(-.3, .31, .6))
		p.caja(.26, .24, .04, Color("3c2818"), Vector3(.5, .5, .6))
		for s: float in [-1.0, 1.0]:
			p.caja(2.4, .09, .95, Color("a88d4e"), Vector3(0, 1.05, s * .37), Vector3(s * .55, 0, 0))
			# La paja en manojos, con las puntas desparejas sobre el alero
			var r := RandomNumberGenerator.new()
			r.seed = 41 + int(s)
			var baja := Vector3(0, -sin(.55), cos(.55) * s)
			var fuera := Vector3(0, cos(.55), sin(.55) * s)
			for i in 40:
				var x := -1.17 + i * .06
				var de := Vector3(x, 1.05, s * .37) - baja * .44 + fuera * .055
				p.palo(de, de + baja * r.randf_range(.86, 1.0) + Vector3(r.randf_range(-.015, .015), 0, 0), .019, .023, Color("b89c58").lerp(Color("8d733c"), r.randf()), 4)
		p.palo(Vector3(-1.22, 1.35, 0), Vector3(1.22, 1.35, 0), .06, .06, Color("8d733c"), 6)
		p.caja(1.96, .4, .5, Color("b08a5e"), Vector3(0, .9, 0))
		for x: float in [-1.05, 1.05]:
			p.palo(Vector3(x, 0, 1.0), Vector3(x, .78, 1.0), .035, .03, MADERA, 5)
		p.caja(2.4, .05, .5, Color("9c8247"), Vector3(0, .79, .85), Vector3(.12, 0, 0))
		# Corral de palo a pique
		for i in 9:
			p.palo(Vector3(1.4 + i * .16, 0, .5), Vector3(1.4 + i * .16, .36, .5), .025, .02, MADERA, 4))


## Bandera con su asta: celeste y blanca para el bando 0; la cruz de Borgoña para el 1.
static func bandera(bando: int) -> ArrayMesh:
	var malla := pedir("bandera%d" % bando, func(p: Pieza):
		p.palo(Vector3.ZERO, Vector3(0, 1.05, 0), .012, .01, MADERA, 5)
		var franjas := [Color("7db4dc"), Color("f4f1e6"), Color("7db4dc")] if bando == 0 else [Color("f1ead6")]
		for i in franjas.size():
			var h := .3 / franjas.size()
			p.caja(.44, h, .008, franjas[i], Vector3(.23, 1.0 - h * (i + .5), 0))
		if bando == 1:
			for s in [-1, 1]:
				p.caja(.5, .035, .014, Color("b0241f"), Vector3(.23, .85, 0), Vector3(0, 0, s * .58)))
	if malla.surface_get_material(0) == _material:  # el paño sin el grano, que de cerca parecía manchado
		var lisa: StandardMaterial3D = _material.duplicate()
		lisa.albedo_texture = null
		lisa.albedo_color = Color.WHITE
		malla.surface_set_material(0, lisa)
	return malla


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


## Casa colonial de techo plano, del tamaño de una casilla, con un pretil bajo para tirar desde arriba. La puerta va del
## lado v. El modelo sale de herramientas/muestra/cosas.py.
static func casa(v: int) -> ArrayMesh:
	return _de_modelo("casa%d" % (v % 4), [["casa%d" % (v % 4), Transform3D.IDENTITY]])


## La iglesia: la misma azotea, con las dos torres de atrás.
static func campanario(atras: int) -> ArrayMesh:
	return _de_modelo("campanario%d" % atras, [["campanario", Transform3D(Basis(Vector3.UP, PI if atras > 0 else 0.0), Vector3.ZERO)]])


## Vaca, buey, mula cargada o llama, en la medida de los hombres. Van con el material que les mueve la cabeza (animal()).
static func bicho(cual: String, lejos := false) -> ArrayMesh:
	return _de_modelo("bicho-%s-%s" % [cual, lejos], [[cual, Transform3D.IDENTITY]], lejos)


## Carreta de ruedas altas y toldo de cuero, con el pértigo hacia +Z. uncida: con la yunta de bueyes puesta.
static func carreta(uncida := false, lejos := false) -> ArrayMesh:
	var partes := [["carreta", Transform3D.IDENTITY]]
	if uncida:
		partes.append(["yugo", Transform3D.IDENTITY])
		for x: float in [-.30, .30]:
			partes.append(["buey", Transform3D(Basis.IDENTITY, Vector3(x, 0, YUNTA))])
	return _de_modelo("carreta-%s-%s" % [uncida, lejos], partes, lejos)


const YUNTA := 2.02  # a qué distancia del eje van los bueyes
## Los animales sueltos: respiran, giran un poco la cabeza y cada tanto la bajan a pastar.
const ANIMAL := "
shader_type spatial;
uniform float camina = 0.0;
varying vec3 c;
void vertex() {
	float s = INSTANCE_CUSTOM.x * 40.0 + dot(MODEL_MATRIX[3].xz, vec2(3.7, 5.3)) * (1.0 - camina);
	VERTEX.z += camina * 0.13 * sin(TIME * 0.12 + s) / max(length(MODEL_MATRIX[2].xyz), 0.01);
	VERTEX.x *= 1.0 + 0.02 * sin(TIME * 1.6 + s) * smoothstep(0.35, 0.6, VERTEX.y);
	// La cabeza y el cuello giran desde la cruz
	float w = smoothstep(0.26, 0.68, VERTEX.z) * smoothstep(0.42, 0.62, VERTEX.y);
	float baja = w * (0.92 * smoothstep(0.25, 0.7, sin(TIME * 0.35 + s * 1.7)) + 0.05 * sin(TIME * 0.9 + s));
	vec2 q = VERTEX.zy - vec2(0.36, 0.72);
	float co = cos(baja), se = sin(baja);
	VERTEX.zy = vec2(0.36, 0.72) + vec2(q.x * co + q.y * se, q.y * co - q.x * se);
	NORMAL.zy = vec2(NORMAL.z * co + NORMAL.y * se, NORMAL.y * co - NORMAL.z * se);
	c = COLOR.rgb * mix(1.0, 0.75 + 0.5 * fract(INSTANCE_CUSTOM.y * 7.0), camina);
}
void fragment() {
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
}"
static var _animal: ShaderMaterial


static func animal() -> ShaderMaterial:
	if not _animal:
		_animal = ShaderMaterial.new()
		_animal.shader = Shader.new()
		_animal.shader.code = ANIMAL
	return _animal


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
