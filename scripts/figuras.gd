extends RefCounted
## Cañones, casas y otras cosas quietas, armadas con cajas, cilindros y esferas. Miran hacia +Z.
## Los soldados y caballos están en cuerpos.gd; los árboles y las piedras, en naturaleza.gd.

const Cuerpos := preload("res://scripts/cuerpos.gd")
const Naturaleza := preload("res://scripts/naturaleza.gd")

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
	if malla.has_meta("pueblo"):
		n.material_override = load("res://scripts/pueblo.gd").pintura()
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


## Casa de adobe con techo de paja vieja: capas de manojos grises y pardos, desparejos, que se deshilachan en el alero.
static func rancho() -> ArrayMesh:
	return pedir("rancho", func(p: Pieza):
		var barro := Color("a07d57")
		p.caja(2.0, .85, 1.2, barro, Vector3(0, .42, 0))
		p.caja(.36, .62, .04, Color("33241a"), Vector3(-.3, .31, .6))
		p.caja(.44, .05, .06, Color("5a4632"), Vector3(-.3, .645, .6))
		p.caja(.26, .24, .04, Color("33241a"), Vector3(.5, .5, .6))
		p.caja(.34, .04, .06, Color("5a4632"), Vector3(.5, .64, .6))
		var paja := [Color("877b64"), Color("756a53"), Color("938667"), Color("6b614f"), Color("807664")]
		var r := RandomNumberGenerator.new()
		r.seed = 41
		for i in 9:  # el mojinete, de barro
			for x: float in [-.97, .97]:
				p.caja(.06, .055, 1.16 * (1 - (i + .4) / 9.5), barro, Vector3(x, .87 + i * .053, 0))
		for s: float in [-1.0, 1.0]:
			var baja := Vector3(0, -sin(.55), cos(.55) * s)
			var fuera := Vector3(0, cos(.55), sin(.55) * s)
			var cumbre := Vector3(0, 1.34, 0)
			p.caja(2.3, .05, .93, Color("4d4231"), cumbre + baja * .47, Vector3(s * .55, 0, 0))
			# De abajo para arriba, cada capa tapa el atado de la anterior
			for capa in 6:
				for i in 125:
					var x := -1.2 + i * .0193 + r.randf_range(-.012, .012)
					var arriba := cumbre + baja * (.80 - capa * .16 + r.randf_range(-.02, .02)) + fuera * (.035 + capa * .003)
					var largo := r.randf_range(.17, .31) + (r.randf_range(-.02, .08) if capa == 0 else 0.0)
					var punta := arriba + baja * largo + fuera * r.randf_range(-.002, .02) + Vector3(r.randf_range(-.022, .022), 0, 0)
					var col: Color = (paja[r.randi() % 5] as Color).darkened(r.randf() * .3 + .10 * float(capa % 2))
					p.palo(arriba + Vector3(x, 0, 0), punta + Vector3(x, 0, 0), r.randf_range(.011, .017), .005 if capa == 0 else .009, col, 3)
		for i in 100:  # la cumbrera, atada a los dos lados
			var x := -1.2 + i * .0242
			for s: float in [-1.0, 1.0]:
				p.palo(Vector3(x, 1.40 + r.randf_range(-.01, .015), 0), Vector3(x + r.randf_range(-.03, .03), 1.29, s * r.randf_range(.14, .2)), .015, .007, (paja[r.randi() % 5] as Color).darkened(.1), 4)
		for s: float in [-1.0, 1.0]:
			p.palo(Vector3(-1.2, 1.345, s * .1), Vector3(1.2, 1.345, s * .1), .012, .012, Color("5a4632"), 5)
		for x: float in [-1.05, 0, 1.05]:
			p.palo(Vector3(x, 0, 1.0), Vector3(x + .02, .78, .98), .032, .026, Color("5a4632"), 6)
		p.palo(Vector3(-1.15, .79, .98), Vector3(1.15, .78, .98), .024, .022, Color("5a4632"), 6)
		# La enramada del frente
		for i in 130:
			var x := -1.17 + i * .0181
			p.palo(Vector3(x, .885 + r.randf_range(-.008, .008), .56), Vector3(x + r.randf_range(-.03, .03), .80, r.randf_range(1.05, 1.2)), .012, .005, (paja[r.randi() % 5] as Color).darkened(r.randf() * .3), 4)
		# Corral de palo a pique
		for i in 15:
			p.palo(Vector3(1.3 + i * .1, -.05, .5 + r.randf_range(-.02, .02)), Vector3(1.3 + i * .1 + r.randf_range(-.02, .02), r.randf_range(.3, .4), .5), .024, .015, Color("5a4632").lerp(Color("87786a"), r.randf() * .7), 5)
		p.palo(Vector3(1.25, .24, .5), Vector3(2.75, .25, .5), .011, .011, Color("6d5a45"), 5))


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


## Una piedra de pared: un bloque de cantos gastados, deformado para que ninguna sea igual.
static func _bloque(m: Naturaleza.Malla, en: Vector3, lados: Vector3, giro: float, r: RandomNumberGenerator, col: Color) -> void:
	const N := 3
	var ruido := Vector3(r.randf(), r.randf(), r.randf()) * 90
	var gira := Basis(Vector3.UP, giro) * Basis(Vector3.BACK, r.randf_range(-.2, .2))
	for cara: Array in [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.BACK], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]:
		var f: Vector3 = cara[0]
		var u: Vector3 = cara[1]
		var w := u.cross(f)
		var q := m.v.size()
		for j in N + 1:
			for i in N + 1:
				var c := f + w * (i * 2.0 / N - 1) + u * (j * 2.0 / N - 1)
				var bola := c.normalized()
				var d := c.lerp(bola * 1.3, .38)
				d *= 1 + .22 * sin(bola.x * 3.1 + ruido.x) * sin(bola.y * 2.7 + ruido.y) + .14 * sin(bola.z * 4.3 + ruido.z)
				m.v.append(en + gira * (d * lados / 2))
				m.n.append((gira * ((bola + f * .5) / lados)).normalized())
				m.c.append((col * (1.0 - .35 * clampf(-bola.y, 0, 1))).srgb_to_linear())
		for j in N:
			for i in N:
				var a := q + j * (N + 1) + i
				m.idx.append_array([a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2])


## Pared baja de piedra, del largo de una casilla, sobre el eje x: piedras de todo tamaño, encajadas sin barro.
static func pirca() -> ArrayMesh:
	if not _hechas.has("pirca"):
		var r := RandomNumberGenerator.new()
		r.seed = 33
		var m := Naturaleza.Malla.new()
		var y := -.02
		for fila in 4:
			var alto: float = [.082, .066, .058, .042][fila]
			var hondo: float = [.17, .15, .135, .125][fila]
			var x := -.5 - r.randf_range(0, .05)
			while x < .49:
				var l := minf(r.randf_range(.05, .17) * (1.0 if fila < 3 else 1.15), .53 - x)
				if l < .045:
					break
				var h := alto * r.randf_range(.80, 1.30)
				var col := Color("9a8d7b").lerp(Color("6b6157"), r.randf()).lerp(Color("8d7355"), r.randf() * .35) * r.randf_range(.8, 1.15)
				_bloque(m, Vector3(x + l / 2, y + alto / 2, r.randf_range(-.012, .012)), Vector3(l * 1.08, h * 1.1, hondo * r.randf_range(.88, 1.1)), r.randf_range(-.2, .2), r, col)
				x += l
			y += alto
		for i in 7:  # las que se fueron cayendo
			var e := r.randf_range(.03, .06)
			_bloque(m, Vector3(r.randf_range(-.48, .48), e * .3, (1 if i % 2 else -1) * r.randf_range(.1, .15)), Vector3(e * 1.4, e, e), r.randf() * TAU, r, Color("8d8070") * .95)
		var malla := ArrayMesh.new()
		m.cerrar(malla, Naturaleza._material("roca"))
		_hechas["pirca"] = malla
	return _hechas["pirca"]


const GRIS := [Color("75685a"), Color("85796a"), Color("675a4c"), Color("7d6c58"), Color("5b5046")]


## Una casilla de puente, para cruzar de norte a sur: tablones viejos de distinto largo sobre dos vigas, pilotes en el
## agua y un estribo de piedra en cada orilla. Las barandas van aparte.
static func puente() -> ArrayMesh:
	return pedir("puente", func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 52
		var z := -.70
		while z < .70:
			var l := r.randf_range(.07, .11)
			p.caja(1.0 + r.randf_range(-.02, .05), .024, l - .009, (GRIS[r.randi() % 5] as Color).darkened(r.randf() * .15), Vector3(r.randf_range(-.015, .015), .012 + r.randf_range(-.004, .003), z + l / 2), Vector3(r.randf_range(-.02, .02), r.randf_range(-.025, .025), 0))
			z += l
		for x: float in [-.42, 0, .42]:
			p.caja(.06, .06, 1.36, GRIS[4], Vector3(x, -.03, 0))
		for zz: float in [-.27, .27]:
			for x: float in [-.44, 0, .44]:
				p.palo(Vector3(x * 1.04, -.42, zz), Vector3(x, -.02, zz), .036, .032, (GRIS[4] as Color).darkened(.25), 7)
			p.caja(1.04, .05, .07, GRIS[2], Vector3(0, -.075, zz))
			p.palo(Vector3(-.44, -.30, zz), Vector3(.44, -.10, zz), .014, .014, GRIS[4], 5)
		for s: float in [-1.0, 1.0]:
			for i in 9:
				for k in 2:
					p.caja(r.randf_range(.10, .15), .085, .12, Color("8a7d6c").lerp(Color("5f564b"), r.randf()), Vector3(-.48 + i * .12, -.09 - k * .08, s * (.60 + k * .03)), Vector3(r.randf_range(-.1, .1), r.randf_range(-.15, .15), r.randf_range(-.08, .08))))


static func baranda() -> ArrayMesh:
	return pedir("baranda", func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 15
		for z: float in [-.62, -.2, .22, .63]:
			p.palo(Vector3(0, -.06, z), Vector3(r.randf_range(-.015, .015), r.randf_range(.24, .28), z + r.randf_range(-.01, .01)), .023, .018, GRIS[r.randi() % 5], 6)
		p.palo(Vector3(.006, .235, -.70), Vector3(-.004, .222, .1), .017, .015, GRIS[1], 6)
		p.palo(Vector3(-.008, .218, .02), Vector3(.004, .238, .70), .016, .014, GRIS[3], 6)
		p.palo(Vector3(0, .12, -.66), Vector3(.004, .115, .66), .012, .012, GRIS[0], 5))


## Mata de juncos para las orillas: tallos finos que se abren, algunos con la espiga de la totora.
static func junco() -> ArrayMesh:
	return pedir("junco", func(p: Pieza):
		var r := RandomNumberGenerator.new()
		r.seed = 6
		for i in 17:
			var a := i * 2.4
			var o := Vector3(cos(a), 0, sin(a)) * .021 * sqrt(i)
			var alto := r.randf_range(.17, .38)
			var punta := o * r.randf_range(1.6, 2.6) + Vector3(0, alto, 0)
			var col := Color("44522a").lerp(Color("6b663c"), r.randf() * .8)
			p.palo(o, punta, .0065, .002, col, 3)
			if i % 5 == 0:
				p.palo(punta - Vector3(0, .05, 0), punta, .009, .008, Color("4f3823"), 5))


const ADOBE := [Color("e9dcc0"), Color("dcc7a0"), Color("e3d2c0"), Color("d3b892")]
const PISO_CASA := .6  # altura de la azotea, donde se para la tropa


## Casa de techo plano, del tamaño de una casilla, con un pretil bajo para tirar desde arriba. Cambia según la región:
## de cal y tejas, de adobe, de palo o de las de Potosí (scripts/pueblo.gd).
static func casa(v: int) -> ArrayMesh:
	return load("res://scripts/pueblo.gd").de_jugar(v)


## La iglesia: la misma azotea, con las dos torres de atrás.
static func campanario(atras: int) -> ArrayMesh:
	# Más alta que ancha, para que la azotea quede a la altura de las casas
	return _de_modelo("campanario%d" % atras, [["campanario", Transform3D(Basis(Vector3.UP, PI if atras > 0 else 0.0).scaled(Vector3(1, PISO_CASA / .5, 1)), Vector3.ZERO)]])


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


## Tablones, ruedas de carreta, barriles y bolsas que cortan la calle.
static func barricada(v: int) -> ArrayMesh:
	return _de_modelo("barricada%d" % (v % 3), [["barricada%d" % (v % 3), Transform3D.IDENTITY]])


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
