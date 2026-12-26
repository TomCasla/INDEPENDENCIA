extends RefCounted
## Los soldados y los caballos: una malla por uniforme, que la placa de video mueve según la textura de poses.
## vestir() prepara un nodo y posar() lo pone en un momento de una animación.

const Poses := preload("res://scripts/poses.gd")

const PIEL := Color("c8946c")
const BLANCO := Color("e6decb")
const NEGRO := Color("242023")
const CUERO := Color("4a2f1d")
const MADERA := Color("6d4426")
const ORO := Color("cda04a")
const ACERO := Color("a9adb3")
const PELO_COMUN := Color("33241a")
const CASACA := [Color("2c5491"), Color("a3302a"), Color("5a4632")]
const VIVO := {"F0": Color("e2be46"), "I0": Color("bf3a2c"), "F1": Color("e8d79c"), "I1": Color("e4dcc8"), "F2": Color("8c5a34"), "I2": Color("7a2f22")}
## El poncho de los milicianos, según el bando y el arma.
const PONCHO := {"F0": Color("6f9cc4"), "I0": Color("34588c"), "F1": Color("b0633f"), "I1": Color("8e2f27")}
const PELAJES := [Color("7d4d2b"), Color("4d2f1c"), Color("33231a"), Color("8a5a3c"), Color("a39a90")]

## Alfa del color del vértice: qué es, para que cada hombre salga un poco distinto.
const FIJO := 1.0
const DE_PIEL := .75
const DE_TELA := .5
const DE_PELO_COMUN := .25

const HUESOS_GPU := "
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D poses : filter_nearest, repeat_disable;
// Fila de una pose, fila de la otra, cuánto de la segunda y un número propio de cada hombre
instance uniform vec4 cuadro = vec4(0.0);
// Cuánto se corre (x, y, z) sin mover el nodo, y qué tan apagado está
instance uniform vec4 corrido = vec4(0.0);
varying vec4 col;
varying float brillo;
mat4 hueso(int fila, int h) {
	vec4 a = texelFetch(poses, ivec2(h * 3, fila), 0);
	vec4 b = texelFetch(poses, ivec2(h * 3 + 1, fila), 0);
	vec4 c = texelFetch(poses, ivec2(h * 3 + 2, fila), 0);
	return mat4(vec4(a.x, b.x, c.x, 0.0), vec4(a.y, b.y, c.y, 0.0), vec4(a.z, b.z, c.z, 0.0), vec4(a.w, b.w, c.w, 1.0));
}
mat4 mover(int h) {
	mat4 a = hueso(int(cuadro.x), h);
	mat4 b = hueso(int(cuadro.y), h);
	return a * (1.0 - cuadro.z) + b * cuadro.z;
}
void vertex() {
	mat4 m = mover(int(CUSTOM0.x + 0.5));
	if (CUSTOM0.z > 0.001) m = m * (1.0 - CUSTOM0.z) + mover(int(CUSTOM0.y + 0.5)) * CUSTOM0.z;
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz + corrido.xyz;
	NORMAL = normalize(mat3(m) * NORMAL + vec3(0.0, 1e-5, 0.0));
	float s = cuadro.w;
	col = COLOR;
	float k = COLOR.a;
	if (k > 0.65 && k < 0.85) col.rgb *= mix(vec3(0.62, 0.52, 0.46), vec3(1.12, 1.1, 1.08), fract(s * 7.31));
	else if (k > 0.4 && k < 0.6) col.rgb *= 0.84 + 0.26 * fract(s * 3.77);
	else if (k < 0.35) col.rgb = mix(col.rgb, col.rgb * vec3(2.6, 1.9, 1.3), step(0.6, fract(s * 5.13)));
	brillo = CUSTOM0.w;
	col.rgb *= 1.0 - 0.3 * corrido.w;
}
void fragment() {
	ALBEDO = col.rgb;
	ROUGHNESS = mix(0.92, 0.38, brillo);
	METALLIC = 0.0;
	SPECULAR = mix(0.15, 0.7, brillo);
}"

static var _mallas := {}
static var _material: ShaderMaterial
static var _filas := {}  # grupo/pose -> [primera fila, cuadros, si da la vuelta]
static var _azar := 0


class Cuerpo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var h := PackedFloat32Array()
	var idx := PackedInt32Array()
	var filo := 0.0  # brillo de lo que se está agregando
	var fino := true  # el de lejos lleva menos lados y se saltea lo chico

	## Tubo de secciones: cada anillo es [centro, radio en x, radio en z, color, hueso, otro hueso, cuánto del otro, qué es].
	## Con eje, los anillos se inclinan para seguir la línea de los centros. forma: 2 es una elipse, más es más cuadrado.
	func tubo(anillos: Array, lados := 10, eje := true, tapas := true, forma := 2.0, girado := 0.0) -> void:
		if not fino:
			lados = maxi(4, roundi(lados * .55))
		var primero := v.size()
		var m := anillos.size()
		for i in m:
			var a: Array = anillos[i]
			var d := Vector3.UP
			if eje:
				d = ((anillos[mini(i + 1, m - 1)][0] as Vector3) - (anillos[maxi(i - 1, 0)][0] as Vector3)).normalized()
			var z := Vector3(0, 0, 1) - d * d.z
			z = z.normalized() if z.length() > .05 else Vector3.UP
			var x := d.cross(z)
			var baja := 1.0 if (anillos[-1][0] - anillos[0][0]).dot(Vector3.UP) >= -.001 or eje else -1.0
			for k in lados:
				var g := TAU * k / lados + girado
				var s := sin(g)
				var co := cos(g)
				var f := pow(pow(absf(s), forma) + pow(absf(co), forma), -1 / forma)
				_punto(a[0] + (x * s * a[1] + z * co * a[2]) * f, a)
			if i > 0:
				for k in lados:
					var q := primero + i * lados + k
					var w := primero + i * lados + (k + 1) % lados
					if baja > 0:
						idx.append_array([q, w, q - lados, w, w - lados, q - lados])
					else:
						idx.append_array([q, q - lados, w, w, q - lados, w - lados])
		if tapas:
			for e in [0, m - 1]:
				var a: Array = anillos[e]
				var q := v.size()
				_punto(a[0], a)
				for k in lados:
					var x: int = primero + e * lados + k
					var y: int = primero + e * lados + (k + 1) % lados
					idx.append_array([q, x, y] if e == 0 else [q, y, x])
		_alisar(primero)

	func _punto(p: Vector3, a: Array) -> void:
		v.append(p)
		n.append(Vector3.ZERO)
		var col := (a[3] as Color).srgb_to_linear()
		col.a = a[7] if a.size() > 7 else FIJO
		c.append(col)
		h.append_array([a[4], a[5] if a.size() > 5 else a[4], a[6] if a.size() > 6 else 0.0, filo])

	func _alisar(desde: int) -> void:
		# Las normales salen de las caras; se busca el sentido correcto mirando desde el centro de la pieza
		var medio := Vector3.ZERO
		for i in range(desde, v.size()):
			medio += v[i]
		medio /= v.size() - desde
		var i := idx.size() - 1
		while i >= 0 and idx[i] >= desde:
			i -= 3
		for j in range(i + 1, idx.size(), 3):
			var a := v[idx[j]]
			var nor := (v[idx[j + 2]] - a).cross(v[idx[j + 1]] - a)
			for l in 3:
				n[idx[j + l]] += nor
		for q in range(desde, v.size()):
			n[q] = n[q].normalized() if n[q].length_squared() > 1e-16 else (v[q] - medio).normalized()

	## Bola deformada.
	func bola(en: Vector3, r: Vector3, col: Color, hueso: int, que := FIJO, lados := 8, filas := 5) -> void:
		if not fino:
			if maxf(r.x, r.y) < .012:
				return
			filas = maxi(3, filas - 2)
		var l := []
		for i in filas + 1:
			var g := PI * i / filas
			var s := maxf(.02, sin(g))
			l.append([en - Vector3(0, cos(g) * r.y, 0), r.x * s, r.z * s, col, hueso, hueso, 0.0, que])
		tubo(l, lados, false, false)

	func caja(t: Vector3, en: Vector3, col: Color, hueso: int, giro := Vector3.ZERO, que := FIJO, otro := -1, cuanto := 0.0) -> void:
		if not fino and maxf(t.x, maxf(t.y, t.z)) < .03:
			return
		var b := Basis.from_euler(giro)
		for e in 3:
			for s in [-1.0, 1.0]:
				var nor := Vector3.ZERO
				nor[e] = s
				var u := Vector3.ZERO
				u[(e + 1) % 3] = 1
				var w := nor.cross(u)
				var q := v.size()
				for x: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					_punto(en + b * ((nor + u * x.x + w * x.y) * t / 2), [0, 0, 0, col, hueso, otro if otro >= 0 else hueso, cuanto, que])
					n[-1] = b * nor
				idx.append_array([q, q + 2, q + 1, q, q + 3, q + 2])

	## Cinta pegada al cuerpo: pasa por puntos y mira hacia afuera.
	func cinta(pts: Array, afuera: Array, ancho: float, col: Color, huesos: Array) -> void:
		var q := v.size()
		for i in pts.size():
			var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var l := d.cross(afuera[i]).normalized() * ancho / 2
			for s in [-1.0, 1.0]:
				_punto(pts[i] + l * s, [0, 0, 0, col, huesos[i][0], huesos[i][1], huesos[i][2]])
				n[-1] = afuera[i]
			if i > 0:
				var e := q + i * 2
				idx.append_array([e - 2, e - 1, e, e - 1, e + 1, e])
				idx.append_array([e - 2, e, e - 1, e - 1, e, e + 1])

	func malla() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_CUSTOM0] = h
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb = AABB(Vector3(-1.6, -.4, -2.0), Vector3(3.2, 3.0, 4.2))
		return m


# --- Lo que usa el resto del juego ---

static func _grupo(tipo: String) -> String:
	return {"F": "I", "B": "I", "K": "C", "D": "V", "M": "V"}.get(tipo, tipo)


## Le pone el cuerpo a un nodo. tipo: I infantería, F fusilero, J general, S artillero, T tambor, C jinete, K general a caballo,
## y para las cinemáticas, D soldado sin fusil, V vecino y M vecina (pelaje: cómo van vestidos).
## pelaje: el del caballo; en J y K, sumarle 10 por cada lugar en PERSONAJES.
## cat: la categoría (ver categorias.gd). La milicia va de poncho y sombrero; los enlistados, de uniforme sin adornos;
## los profesionales suman charreteras y pompón, y la élite, un penacho alto y adornos dorados.
static func vestir(m: MeshInstance3D, tipo: String, bando: int, pelaje := 0, cat := 1) -> void:
	m.set_meta("cuerpo", [tipo, bando, pelaje, cat])
	detallar(m, true)
	m.material_override = material()
	m.set_meta("grupo", _grupo(tipo))
	_azar += 1
	m.set_meta("propio", fmod(_azar * .618034, 1.0))
	m.set_meta("fila", 0)
	posar(m, "quieto", 0)


## Cambia entre el modelo de cerca y el de lejos, que tiene la tercera parte de los triángulos.
static func detallar(m: MeshInstance3D, fino: bool) -> void:
	var x: Array = m.get_meta("cuerpo")
	var clave := "%s%d%d%d%s" % [x[0], x[1], x[2], x[3], fino]
	if not _mallas.has(clave):
		_mallas[clave] = _armar(x[0], x[1], x[2], x[3], fino)
	m.mesh = _mallas[clave]


## Pone a un hombre en un momento (de 0 a 1) de una animación. llega: cuánto terminó de pasar desde la pose anterior.
static func posar(m: MeshInstance3D, pose: String, k := 0.0, llega := 1.0) -> void:
	var f: Array = _filas.get(m.get_meta("grupo") + pose, [])
	if f.is_empty():
		f = _filas[m.get_meta("grupo") + "quieto"]
	var a: int
	var b: int
	var x: float
	if f[2]:
		var q: float = fposmod(k, 1) * f[1]
		a = int(q); x = q - a; b = (a + 1) % int(f[1])
	else:
		var q: float = clampf(k, 0, 1) * (f[1] - 1)
		a = int(q); x = q - a; b = mini(a + 1, f[1] - 1)
	if llega < 1:
		b = f[0] + (b if x > .5 else a)
		a = m.get_meta("fila") - f[0]
		b -= f[0]
		x = smoothstep(0, 1, llega)
	else:
		m.set_meta("fila", f[0] + (b if x > .5 else a))
	m.set_instance_shader_parameter("cuadro", Vector4(f[0] + a, f[0] + b, x, m.get_meta("propio")))


## Corre el dibujo sin mover el nodo, y lo apaga si está caído.
static func correr(m: MeshInstance3D, d: Vector3, apagado := 0.0) -> void:
	m.set_instance_shader_parameter("corrido", Vector4(d.x, d.y, d.z, apagado))


static func material() -> ShaderMaterial:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = HUESOS_GPU
		_material.set_shader_parameter("poses", _textura())
	return _material


static func _textura() -> ImageTexture:
	var datos := PackedFloat32Array()
	var fila := 0
	for g: String in ["I", "J", "S", "T", "C", "V"]:
		for pose: String in Poses.CUADROS:
			if pose == "alza" and not g in ["J", "C"]:
				continue
			if Poses.DE_ESCENA.has(pose):
				if not g in Poses.DE_ESCENA[pose]:
					continue
			elif g == "V" and not pose in Poses.GENTE:
				continue
			if (pose == "encabrita") != (g == "C") and pose == "encabrita" or (pose == "redobla" and g != "T") or (g == "C" and pose in ["muere2", "muere3", "muere4", "muere5", "recarga", "rodilla", "rodilla_tira"]):
				continue
			var cuadros: int = Poses.CUADROS[pose]
			var vuelta := not pose in Poses.UNA_VEZ
			_filas[g + pose] = [fila, cuadros, vuelta]
			for i in cuadros:
				var k := float(i) / (cuadros if vuelta else maxi(1, cuadros - 1))
				for t in Poses.huesos(Poses.armar(g, pose, k), g == "C"):
					var b := t.basis
					datos.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z])
				fila += 1
	return ImageTexture.create_from_image(Image.create_from_data(Poses.HUESOS * 3, fila, false, Image.FORMAT_RGBAF, datos.to_byte_array()))


# --- Los modelos ---

static func _armar(tipo: String, bando: int, pelaje: int, cat: int, fino: bool) -> ArrayMesh:
	var p := Cuerpo.new()
	p.fino = fino
	if tipo in ["C", "K"]:
		_caballo(p, bando, PELAJES[pelaje % 10 % PELAJES.size()])
	_quien = PERSONAJES[pelaje / 10] if tipo in ["J", "K"] else {}
	if tipo in ["V", "M"]:
		_vecino(p, tipo == "M", pelaje)
	else:
		_hombre(p, tipo, bando, cat)
	_quien = {}
	return p.malla()


## Medidas del torso a cada altura: [y, radio en x, radio en z, corrimiento en z]
const TALLE := [[.482, .094, .079, -.004], [.5, .092, .077, -.004], [.53, .086, .07, 0], [.58, .09, .072, .004], [.65, .108, .08, .008], [.72, .12, .084, .008], [.765, .124, .076, .002], [.795, .104, .062, -.004], [.82, .06, .05, -.006]]


## Un punto sobre la ropa, a esa altura y ese ángulo (0 es el frente).
static func _sobre(y: float, g: float, sale := .004) -> Vector3:
	for i in range(1, TALLE.size()):
		if y <= TALLE[i][0] or i == TALLE.size() - 1:
			var f: float = clampf((y - TALLE[i - 1][0]) / (TALLE[i][0] - TALLE[i - 1][0]), 0, 1)
			var rx := lerpf(TALLE[i - 1][1], TALLE[i][1], f) + sale
			var rz := lerpf(TALLE[i - 1][2], TALLE[i][2], f) + sale
			return Vector3(sin(g) * rx, y, cos(g) * rz + lerpf(TALLE[i - 1][3], TALLE[i][3], f))
	return Vector3.ZERO


static func _dobla(y: float) -> float:
	return smoothstep(.47, .56, y)


## Los que tienen nombre: color de pelo, si llevan barba, si van sin bigote, el poncho y el sombrero.
const PERSONAJES := [
	{}, {pelo = Color("7d5a38"), afeitado = true},  # Belgrano
	{pelo = Color("17110e"), barba = true, poncho = Color("8e1f1c"), banda = Color("1c1718"), sombrero = Color("8cc0e6")},  # Güemes
	{pelo = Color("1c1512"), patillas = true},  # Olañeta
	{pelo = Color("9a948c"), afeitado = true},  # La Serna
	{pelo = Color("5a3a22"), barba = true},  # Valdés
	{pelo = Color("2c1d14"), patillas = true, afeitado = true, faja = Color("b0241f")},  # el jugador
]
static var _quien := {}


static func _hombre(p: Cuerpo, tipo: String, bando: int, cat: int) -> void:
	const P := Poses.PELVIS
	const T := Poses.TORSO
	const H := Poses.CABEZA
	const G := Poses.GORRO
	var jefe := tipo in ["J", "K"]
	var poncho := bando == 2 or (cat == 0 and not jefe)
	var montado := tipo in ["C", "K"]
	var elite := cat == 3 and not poncho and not jefe
	var casaca: Color = CASACA[bando]
	var vivo: Color = VIVO[("F" if tipo == "F" else "I") + str(bando)]
	if jefe:
		casaca = casaca.darkened(.35); vivo = ORO
	elif tipo == "S":
		casaca = casaca.darkened(.3)
	elif tipo == "T" and not poncho:
		var x := casaca
		casaca = vivo; vivo = x  # los tambores llevaban los colores del regimiento al revés
	var pantalon := Color("6e6250") if poncho else (Color("d9d0ba") if tipo != "S" else casaca.darkened(.1))
	var oscuro := casaca.darkened(.28)
	# Piernas: calzón, polaina o bota, y zapato
	var alta := jefe or montado
	var cana := NEGRO
	for s: float in [-1.0, 1.0]:
		var ms := Poses.MUSLO_D if s < 0 else Poses.MUSLO_I
		var pr := Poses.PIERNA_D if s < 0 else Poses.PIERNA_I
		var pie := Poses.PIE_D if s < 0 else Poses.PIE_I
		var x0 := .056 * s
		var x1 := .06 * s
		p.tubo([[Vector3(x0 * .9, .5, 0), .05, .06, pantalon, P, ms, .1, DE_TELA], [Vector3(x0, .455, -.004), .059, .066, pantalon, P, ms, .55, DE_TELA], [Vector3(x0, .40, .002), .056, .061, pantalon, ms, ms, 0.0, DE_TELA], [Vector3(x0, .32, .006), .047, .05, pantalon, ms, ms, 0.0, DE_TELA],
			[Vector3(x1, .27, .006), .041, .045, pantalon, ms, pr, .3, DE_TELA], [Vector3(x1, .245, .004), .04, .043, pantalon, ms, pr, .7, DE_TELA], [Vector3(x1, .225 if not alta else .26, .0), .041, .042, pantalon, ms, pr, 1.0, DE_TELA]], 10, false, false)
		var arriba := .275 if alta else .232
		p.filo = .5 if alta else .15
		p.tubo([[Vector3(x1, arriba, .002), .048, .05, cana, ms, pr, .35 if alta else 1.0], [Vector3(x1, .215, -.004), .044, .046, cana, pr], [Vector3(x1, .165, -.01), .044, .048, cana, pr], [Vector3(x1, .10, -.004), .034, .036, cana, pr], [Vector3(x1, .055, .0), .032, .036, cana, pr, pie, .6], [Vector3(x1, .03, .004), .032, .038, cana, pie]], 10, false)
		p.tubo([[Vector3(x1, .024, -.036), .024, .024, cana, pie], [Vector3(x1, .028, .0), .032, .028, cana, pie], [Vector3(x1 + s * .004, .024, .05), .035, .023, cana, pie], [Vector3(x1 + s * .006, .018, .088), .024, .015, cana, pie]], 8, true, true, 2.6)
		p.filo = 0
	p.tubo([[Vector3(0, .425, -.004), .045, .045, pantalon, P, P, 0.0, DE_TELA], [Vector3(0, .45, -.004), .08, .068, pantalon, P, P, 0.0, DE_TELA], [Vector3(0, .495, -.004), .09, .075, pantalon, P, P, 0.0, DE_TELA]], 12, false, false)
	# Torso
	var l := []
	for x: Array in TALLE:
		l.append([Vector3(0, x[0], x[3]), x[1], x[2], casaca, P, T, _dobla(x[0]), DE_TELA])
	p.tubo(l, 16, false, false, 2.3)
	# Hombros
	for s: float in [-1.0, 1.0]:
		p.bola(Vector3(s * .115, .775, -.002), Vector3(.05, .042, .05), casaca, T, DE_TELA)
	if poncho:
		if bando < 2:
			vivo = PONCHO[("F" if tipo == "F" else "I") + str(bando)]
		_poncho(p, vivo)
	else:
		if _quien.has("poncho"):
			_poncho(p, _quien.poncho, _quien.banda)
		# Faldones de la casaca, con el forro del color del regimiento
		for s: float in [-1.0, 1.0]:
			var ms := Poses.MUSLO_D if s < 0 else Poses.MUSLO_I
			p.tubo([[Vector3(s * .045, .5, -.055), .05, .03, casaca, P, P, 0.0, DE_TELA], [Vector3(s * .05, .43, -.075), .052, .022, casaca, P, ms, .15, DE_TELA], [Vector3(s * .05, .34, -.085), .046, .014, casaca, P, ms, .35, DE_TELA], [Vector3(s * .048, .27 if not jefe else .22, -.088), .036, .008, vivo, P, ms, .45, DE_TELA]], 8, false)
		# Solapas y botones
		for s: float in [-1.0, 1.0]:
			var pts := []
			var af := []
			var hu := []
			for i in 5:
				var y := .56 + i * .052
				var g := s * (.18 + .1 * i / 4.0)
				pts.append(_sobre(y, g, .005)); af.append(Vector3(sin(g), 0, cos(g))); hu.append([P, T, _dobla(y)])
			if not jefe and tipo != "S":
				p.cinta(pts, af, .042, vivo.lerp(casaca, .15) if tipo != "T" else vivo, hu)
			p.filo = .8
			for i in 5:
				p.bola(_sobre(.57 + i * .046, s * .36, .004), Vector3(.007, .007, .006), ORO, T if i else P, FIJO, 5, 3)
			p.filo = 0
	# Cuello, cinturón
	p.tubo([[Vector3(0, .805, -.004), .058, .05, vivo, T], [Vector3(0, .85, .0), .05, .048, vivo, T], [Vector3(0, .855, .0), .044, .042, NEGRO, T]], 10, false, false)
	p.tubo([[Vector3(0, .84, 0), .038, .038, PIEL, T, H, .3, DE_PIEL], [Vector3(0, .88, .004), .037, .04, PIEL, H, H, 0.0, DE_PIEL]], 8, false, false)
	if not poncho:
		var faja: Color = _quien.get("faja", Color("7db4dc") if jefe and bando == 0 else (Color("b0241f") if jefe else BLANCO))
		p.tubo([[Vector3(0, .505, -.002), .095, .079, faja, P, T, .1], [Vector3(0, .53, 0), .091, .076, faja, P, T, .5]], 16, false, false, 2.3)
	if not jefe and not poncho:
		# Correaje cruzado, por adelante y por atrás
		for s: float in [-1.0, 1.0]:
			if montado and s > 0:
				continue
			var pts := []
			var af := []
			var hu := []
			for i in 13:
				var f := i / 12.0
				var g := s * lerpf(-.75, 1.35, f / .5) if f <= .5 else s * lerpf(1.75, 3.14 + .75, (f - .5) / .5)
				var y := lerpf(.79, .5, f / .5) if f <= .5 else lerpf(.5, .79, (f - .5) / .5)
				pts.append(_sobre(y, g, .009)); af.append(Vector3(sin(g), .1, cos(g)).normalized()); hu.append([P, T, _dobla(y)])
			p.cinta(pts, af, .026, BLANCO, hu)
		p.filo = .7
		p.caja(Vector3(.026, .032, .008), _sobre(.665, 0, .014), ORO, T)
		p.filo = .3
		# Cartuchera, mochila con la manta enrollada y caramañola
		p.caja(Vector3(.095, .065, .035), Vector3(-.075, .465, -.095), NEGRO, P, Vector3(.1, .35, 0))
		p.filo = 0
	if tipo in ["I", "F"] and not poncho:
		p.tubo([[Vector3(0, .585, -.128), .078, .038, CUERO, T], [Vector3(0, .6, -.13), .083, .044, CUERO, T], [Vector3(0, .735, -.128), .083, .044, CUERO, T], [Vector3(0, .75, -.126), .076, .036, CUERO, T]], 12, false, true, 5.0)
		p.tubo([[Vector3(-.105, .778, -.12), .034, .034, Color("85806f"), T], [Vector3(-.1, .778, -.12), .036, .036, Color("85806f"), T], [Vector3(.1, .778, -.12), .036, .036, Color("85806f"), T], [Vector3(.105, .778, -.12), .034, .034, Color("85806f"), T]], 9)
		for x: float in [-.05, .05]:
			p.caja(Vector3(.013, .19, .012), Vector3(x, .67, -.172), BLANCO.darkened(.1), T)
		p.tubo([[Vector3(.108, .47, -.05), .012, .034, Color("6b7a80"), P], [Vector3(.13, .47, -.05), .012, .034, Color("6b7a80"), P]], 8)
	# Charreteras
	if not poncho and (jefe or cat > 1):
		var de: Color = ORO if elite else vivo
		for s: float in [-1.0, 1.0]:
			p.filo = .6 if jefe or elite else 0.0
			p.tubo([[Vector3(s * .075, .805, 0), .016, .02, de, T], [Vector3(s * .13, .8, 0), .02, .026, de, T]], 6)
			p.tubo([[Vector3(s * .142, .806, 0), .036, .043, de, T], [Vector3(s * .15, .785, 0), .042, .047, de.darkened(.2), T]], 9, false)
			p.filo = 0
	# Brazos
	for s: float in [-1.0, 1.0]:
		var br := Poses.BRAZO_D if s < 0 else Poses.BRAZO_I
		var an := Poses.ANTE_D if s < 0 else Poses.ANTE_I
		var q := Poses.reposo()
		var h: Vector3 = q[br].origin
		var codo: Vector3 = q[an].origin
		var mano: Vector3 = codo + q[an].basis.y * Poses.BRAZO[1]
		var manga := casaca if not poncho else Color("cfc4a8")
		p.tubo([[h + Vector3(-s * .01, .012, 0), .038, .042, manga, br, T, .4, DE_TELA], [h.lerp(codo, .25), .044, .046, manga, br, br, 0.0, DE_TELA], [h.lerp(codo, .7), .038, .04, manga, br, br, 0.0, DE_TELA], [h.lerp(codo, .93), .035, .037, manga, br, an, .3, DE_TELA], [codo.lerp(mano, .08), .035, .037, manga, br, an, .75, DE_TELA], [codo.lerp(mano, .4), .034, .036, manga, an, an, 0.0, DE_TELA], [codo.lerp(mano, .66), .03, .032, manga, an, an, 0.0, DE_TELA]], 9, true, false)
		p.tubo([[codo.lerp(mano, .6), .036, .038, vivo if not poncho else manga, an], [codo.lerp(mano, .84), .034, .036, vivo if not poncho else manga, an], [codo.lerp(mano, .85), .026, .028, BLANCO, an]], 9, true, false)
		var d := (mano - codo).normalized()
		p.tubo([[mano - d * .022, .017, .02, PIEL, an, an, 0.0, DE_PIEL], [mano + d * .008, .022, .03, PIEL, an, an, 0.0, DE_PIEL], [mano + d * .035, .018, .026, PIEL, an, an, 0.0, DE_PIEL], [mano + d * .052, .009, .014, PIEL, an, an, 0.0, DE_PIEL]], 8)
	if p.fino:
		_cabeza(p)
	else:
		p.tubo([[Vector3(0, .87, .02), .03, .035, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .91, .01), .056, .066, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .97, .0), .061, .071, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, 1.02, -.006), .045, .055, PELO_COMUN, H, H, 0.0, DE_PELO_COMUN]], 12, false)
		p.tubo([[Vector3(0, .89, -.03), .045, .036, PELO_COMUN, H, H, 0.0, DE_PELO_COMUN], [Vector3(0, .97, -.018), .064, .062, PELO_COMUN, H, H, 0.0, DE_PELO_COMUN], [Vector3(0, 1.02, -.012), .045, .055, PELO_COMUN, H, H, 0.0, DE_PELO_COMUN]], 9, false)
	if _quien.has("sombrero"):
		_sombrero(p, _quien.sombrero)
	elif jefe:
		_bicornio(p, bando)
	elif poncho:
		_sombrero(p, Color("7a2f22") if bando == 2 else (Color("8cc0e6") if bando == 0 else Color("c43a2e")))
	else:
		_morrion(p, tipo, bando, vivo, cat)
	# Lo que lleva en la mano
	if tipo in ["I", "F"]:
		_fusil(p)
	elif jefe or montado:
		_sable(p)
		p.filo = .4
		if not poncho:
			p.tubo([[Vector3(.1, .47, -.02), .012, .016, NEGRO, P, Poses.MUSLO_I, .2], [Vector3(.13, .2, -.16), .009, .012, NEGRO, P, Poses.MUSLO_I, .4]], 6)
		p.filo = 0
	elif tipo == "S":
		p.tubo([[Vector3(0, 0, 0), .011, .011, MADERA, Poses.ARMA], [Vector3(0, .95, 0), .011, .011, MADERA, Poses.ARMA]], 6)
		p.tubo([[Vector3(0, .93, 0), .02, .02, Color("7a6d58"), Poses.ARMA], [Vector3(0, .95, 0), .036, .036, Color("7a6d58"), Poses.ARMA], [Vector3(0, 1.05, 0), .036, .036, Color("7a6d58"), Poses.ARMA], [Vector3(0, 1.065, 0), .02, .02, Color("7a6d58"), Poses.ARMA]], 8)
	elif tipo == "T":
		_tambor(p, vivo)
	if tipo in ["I", "F", "T"]:
		p.filo = .8 if tipo != "T" else 0.0
		var col := ACERO if tipo != "T" else MADERA
		p.tubo([[Vector3(0, 0, 0), .006, .006, col, Poses.BAQUETA], [Vector3(0, .4 if tipo != "T" else .2, 0), .005, .005, col, Poses.BAQUETA], [Vector3(0, .42 if tipo != "T" else .215, 0), .009, .009, col, Poses.BAQUETA]], 5)
		if tipo == "T":
			p.tubo([[Vector3(0, 0, 0), .006, .006, col, Poses.ARMA], [Vector3(0, .2, 0), .005, .005, col, Poses.ARMA], [Vector3(0, .215, 0), .009, .009, col, Poses.ARMA]], 5)
		p.filo = 0


static func _cabeza(p: Cuerpo) -> void:
	const H := Poses.CABEZA
	var pelo: Color = _quien.get("pelo", PELO_COMUN)
	var de_pelo := FIJO if _quien.has("pelo") else DE_PELO_COMUN
	if _quien.has("barba"):
		p.tubo([[Vector3(0, .848, .03), .014, .018, pelo, H, H, 0.0, de_pelo], [Vector3(0, .866, .026), .036, .044, pelo, H, H, 0.0, de_pelo], [Vector3(0, .892, .016), .054, .063, pelo, H, H, 0.0, de_pelo], [Vector3(0, .915, .004), .06, .062, pelo, H, H, 0.0, de_pelo], [Vector3(0, .94, -.01), .062, .05, pelo, H, H, 0.0, de_pelo]], 12, false)
	if _quien.has("patillas"):
		for s: float in [-1.0, 1.0]:
			p.bola(Vector3(s * .05, .912, .03), Vector3(.014, .035, .03), pelo, H, de_pelo, 6, 4)
	# Del mentón a la coronilla
	p.tubo([[Vector3(0, .868, .03), .018, .022, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .88, .022), .038, .045, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .905, .012), .052, .062, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .935, .006), .058, .068, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .965, .002), .06, .07, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, 1.0, -.002), .056, .066, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, 1.025, -.004), .035, .042, pelo, H, H, 0.0, de_pelo]], 14, false)
	# Pelo: la nuca y las patillas
	p.tubo([[Vector3(0, .885, -.022), .042, .042, pelo, H, H, 0.0, de_pelo], [Vector3(0, .92, -.02), .058, .056, pelo, H, H, 0.0, de_pelo], [Vector3(0, .97, -.014), .064, .062, pelo, H, H, 0.0, de_pelo], [Vector3(0, 1.01, -.008), .058, .062, pelo, H, H, 0.0, de_pelo], [Vector3(0, 1.03, -.006), .03, .034, pelo, H, H, 0.0, de_pelo]], 12, false)
	# Nariz, bigote, cejas, ojos y orejas
	p.tubo([[Vector3(0, .955, .068), .007, .006, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .935, .077), .009, .012, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .925, .078), .013, .012, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .92, .07), .009, .008, PIEL, H, H, 0.0, DE_PIEL]], 7, false)
	for s: float in [-1.0, 1.0]:
		if not _quien.has("afeitado"):
			p.caja(Vector3(.024, .008, .009), Vector3(s * .013, .912, .07), pelo, H, Vector3(0, s * .3, -s * .25), de_pelo)
		p.caja(Vector3(.022, .006, .006), Vector3(s * .025, .963, .066), pelo, H, Vector3(0, s * .35, -s * .08), de_pelo)
		p.bola(Vector3(s * .024, .95, .0635), Vector3(.009, .006, .005), Color("eee6da"), H, FIJO, 6, 3)
		p.bola(Vector3(s * .024, .95, .068), Vector3(.0045, .005, .003), Color("1d1512"), H, FIJO, 5, 3)
		p.bola(Vector3(s * .06, .94, .0), Vector3(.008, .018, .012), PIEL, H, DE_PIEL, 6, 4)
		p.caja(Vector3(.008, .04, .02), Vector3(s * .056, .925, .022), pelo, H, Vector3.ZERO, de_pelo)
	p.caja(Vector3(.026, .004, .004), Vector3(0, .899, .0705), Color("8f5444"), H)


## Morrión: más ancho arriba, con chapa, cordón, escarapela y pompón.
static func _morrion(p: Cuerpo, tipo: String, bando: int, vivo: Color, cat: int) -> void:
	const G := Poses.GORRO
	p.filo = .2
	p.tubo([[Vector3(0, .978, -.002), .068, .078, NEGRO, G], [Vector3(0, .995, -.003), .069, .079, NEGRO, G], [Vector3(0, 1.12, -.008), .079, .087, NEGRO, G], [Vector3(0, 1.14, -.009), .081, .089, vivo.lerp(NEGRO, .2), G], [Vector3(0, 1.156, -.009), .08, .088, NEGRO, G], [Vector3(0, 1.158, -.009), .06, .066, NEGRO, G]], 14, false)
	# Visera
	p.filo = .6
	p.tubo([[Vector3(0, .986, .04), .064, .05, NEGRO, G], [Vector3(0, .978, .048), .066, .062, NEGRO, G], [Vector3(0, .973, .049), .06, .056, NEGRO, G]], 12, false)
	p.filo = .8
	p.tubo([[Vector3(0, 1.012, .081), .02, .006, ORO, G], [Vector3(0, 1.035, .083), .03, .006, ORO, G], [Vector3(0, 1.06, .085), .024, .006, ORO, G], [Vector3(0, 1.075, .086), .006, .004, ORO, G]], 8, false)
	p.filo = 0
	# Barbijo
	for s: float in [-1.0, 1.0]:
		p.caja(Vector3(.006, .1, .014), Vector3(s * .06, .93, .03), NEGRO, G, Vector3(.35, 0, -s * .25))
	# Cordón que cae adelante
	var pts := []
	var af := []
	var hu := []
	for i in 9:
		var g := lerpf(-1.5, 1.5, i / 8.0)
		pts.append(Vector3(sin(g) * .08, 1.125 - .045 * cos(g), cos(g) * .092 - .008)); af.append(Vector3(sin(g), 0, cos(g))); hu.append([G, G, 0.0])
	if tipo != "S" and cat > 1:
		p.cinta(pts, af, .011 if cat < 3 else .016, BLANCO if cat < 3 else ORO, hu)
	var esc: Array = [[Color("6fa8d6"), .017], [Color("f0ece0"), .009]] if bando == 0 else [[Color("b0241f"), .017]]
	for i in esc.size():
		p.bola(Vector3(0, 1.125, .083 + i * .004), Vector3(esc[i][1], esc[i][1], .006), esc[i][0], G, FIJO, 8, 4)
	if cat == 3:
		# Penacho alto, de dos colores
		var abajo := BLANCO if bando == 0 else Color("b0241f")
		var punta := Color("6fa8d6") if bando == 0 else Color("e8c34a")
		p.tubo([[Vector3(0, 1.14, .072), .011, .011, abajo, G], [Vector3(0, 1.19, .074), .026, .026, abajo, G], [Vector3(0, 1.27, .074), .03, .03, abajo, G], [Vector3(0, 1.28, .074), .031, .031, punta, G], [Vector3(0, 1.38, .066), .028, .028, punta, G], [Vector3(0, 1.45, .05), .009, .009, punta, G]], 8, false)
		return
	if cat < 2:
		return
	p.tubo([[Vector3(0, 1.14, .072), .01, .01, vivo, G], [Vector3(0, 1.17, .072), .019, .019, vivo, G], [Vector3(0, 1.22, .07), .021, .021, vivo, G], [Vector3(0, 1.255, .066), .008, .008, vivo, G]] if tipo != "S" else [[Vector3(0, 1.14, .072), .01, .01, vivo, G], [Vector3(0, 1.165, .072), .022, .022, vivo, G], [Vector3(0, 1.19, .072), .01, .01, vivo, G]], 7, false)


static func _bicornio(p: Cuerpo, bando: int) -> void:
	const G := Poses.GORRO
	var l := []
	var borde := []
	for i in 11:
		var f := i / 10.0 * 2 - 1
		var alto := .052 + .058 * (1 - f * f)
		l.append([Vector3(f * .185, 1.0 + alto * .5 - .035 * f * f, -.004), alto * .62, .014 + .062 * sqrt(maxf(0, 1 - f * f * .96)), NEGRO, G])
		borde.append([Vector3(f * .186, 1.0 + alto * 1.13 - .035 * f * f, -.004 + .02 * (1 - f * f)), .008, .008, ORO, G])
	p.tubo(l, 10)
	p.filo = .6
	p.tubo(borde, 5)
	p.filo = 0
	p.bola(Vector3(-.07, 1.055, .068), Vector3(.022, .022, .008), Color("6fa8d6") if bando == 0 else Color("b0241f"), G)
	p.bola(Vector3(-.07, 1.055, .073), Vector3(.012, .012, .008), Color("f0ece0") if bando == 0 else Color("b0241f"), G)
	p.tubo([[Vector3(-.07, 1.06, .055), .008, .008, Color("e9e6dc"), G], [Vector3(-.085, 1.14, .05), .02, .02, Color("7db4dc") if bando == 0 else Color("e9e2cf"), G], [Vector3(-.11, 1.21, .045), .017, .017, Color("e9e6dc") if bando == 0 else Color("b0241f"), G], [Vector3(-.14, 1.235, .04), .006, .006, Color("e9e6dc") if bando == 0 else Color("b0241f"), G]], 7)


static func _sombrero(p: Cuerpo, cinta: Color) -> void:
	const G := Poses.GORRO
	var c := Color("3d2c1e")
	p.tubo([[Vector3(0, .992, 0), .064, .07, c, G], [Vector3(0, .985, 0), .15, .155, c, G], [Vector3(0, .994, 0), .152, .157, c, G], [Vector3(0, 1.0, 0), .072, .08, c, G], [Vector3(0, 1.015, 0), .07, .078, cinta, G], [Vector3(0, 1.03, 0), .069, .076, c, G], [Vector3(0, 1.085, 0), .06, .066, c, G], [Vector3(0, 1.1, 0), .035, .04, c, G]], 14, false)


static func _poncho(p: Cuerpo, vivo: Color, claro := Color("cdbd96")) -> void:
	const P := Poses.PELVIS
	const T := Poses.TORSO
	p.tubo([[Vector3(0, .45, 0), .185, .15, vivo, P, T, .35, DE_TELA], [Vector3(0, .5, 0), .18, .143, vivo, P, T, .5, DE_TELA], [Vector3(0, .505, 0), .179, .142, claro, P, T, .5, DE_TELA], [Vector3(0, .54, 0), .176, .138, claro, P, T, .7, DE_TELA], [Vector3(0, .545, 0), .176, .138, vivo, P, T, .7, DE_TELA], [Vector3(0, .66, 0), .172, .124, vivo, T, T, 0.0, DE_TELA], [Vector3(0, .77, 0), .155, .1, vivo, T, T, 0.0, DE_TELA], [Vector3(0, .815, 0), .1, .072, vivo, T, T, 0.0, DE_TELA], [Vector3(0, .84, 0), .052, .05, vivo.darkened(.2), T, T, 0.0, DE_TELA]], 16, false, false, 2.2)


## La gente del pueblo. cual cambia los colores y lo que llevan en la cabeza.
static func _vecino(p: Cuerpo, mujer: bool, cual: int) -> void:
	const P := Poses.PELVIS
	const T := Poses.TORSO
	const H := Poses.CABEZA
	const G := Poses.GORRO
	var telas := [Color("8c3b2e"), Color("c9a34a"), Color("4f6b8f"), Color("6d7f4a"), Color("a7683c"), Color("7b4a6b"), Color("d8cdb4"), Color("35586b")]
	var tela: Color = telas[cual % 8]
	var otra: Color = telas[(cual * 3 + 2) % 8]
	var camisa := Color("e2d8c2")
	var pantalon := Color("cfc3a5") if cual % 2 else Color("5b4d3c")
	for s: float in [-1.0, 1.0]:
		var ms := Poses.MUSLO_D if s < 0 else Poses.MUSLO_I
		var pr := Poses.PIERNA_D if s < 0 else Poses.PIERNA_I
		var pie := Poses.PIE_D if s < 0 else Poses.PIE_I
		var x := .058 * s
		var de := pantalon if not mujer else PIEL
		var que := DE_TELA if not mujer else DE_PIEL
		p.tubo([[Vector3(x * .9, .5, 0), .05, .06, de, P, ms, .1, que], [Vector3(x, .44, -.002), .058, .064, de, P, ms, .7, que], [Vector3(x, .32, .006), .049, .052, de, ms, ms, 0.0, que], [Vector3(x, .25, .004), .045, .047, de, ms, pr, .6, que], [Vector3(x, .14, -.004), .042, .045, de, pr, pr, 0.0, que], [Vector3(x, .09, -.004), .036, .038, PIEL, pr, pr, 0.0, DE_PIEL], [Vector3(x, .035, .0), .03, .034, PIEL, pr, pie, .6, DE_PIEL]], 9, false)
		p.tubo([[Vector3(x, .022, -.036), .023, .022, CUERO, pie], [Vector3(x, .024, .0), .031, .024, CUERO, pie], [Vector3(x, .02, .05), .032, .02, CUERO, pie], [Vector3(x, .016, .085), .022, .013, CUERO, pie]], 8, true, true, 2.6)
	var l := []
	for x: Array in TALLE:
		var ancho := .93 if mujer else 1.0
		l.append([Vector3(0, x[0], x[3]), x[1] * ancho, x[2] * ancho, otra if mujer else camisa, P, T, _dobla(x[0]), DE_TELA])
	p.tubo(l, 14, false, false, 2.3)
	for s: float in [-1.0, 1.0]:
		p.bola(Vector3(s * .11, .775, -.002), Vector3(.047, .04, .046), otra if mujer else camisa, T, DE_TELA)
	if mujer:
		# Pollera larga que acompaña a las piernas, con una guarda abajo
		p.tubo([[Vector3(0, .57, 0), .084, .07, tela, P, T, .5, DE_TELA], [Vector3(0, .5, -.004), .115, .1, tela, P, P, 0.0, DE_TELA], [Vector3(0, .38, -.004), .15, .14, tela, P, P, 0.0, DE_TELA], [Vector3(0, .2, 0), .18, .175, tela, P, P, 0.0, DE_TELA], [Vector3(0, .12, 0), .193, .19, tela, P, P, 0.0, DE_TELA], [Vector3(0, .115, 0), .195, .192, otra, P, P, 0.0, DE_TELA], [Vector3(0, .07, 0), .2, .198, otra, P, P, 0.0, DE_TELA]], 16, false, false)
		if cual % 3 != 1:
			# Rebozo cruzado
			p.tubo([[Vector3(0, .62, .0), .125, .105, camisa, T, T, 0.0, DE_TELA], [Vector3(0, .7, .0), .148, .108, camisa, T, T, 0.0, DE_TELA], [Vector3(0, .78, -.002), .14, .088, camisa, T, T, 0.0, DE_TELA], [Vector3(0, .83, -.004), .07, .06, camisa, T, T, 0.0, DE_TELA]], 14, false, false)
	elif cual % 3 == 0:
		_poncho(p, tela, telas[(cual + 3) % 8])
	else:
		# Chaleco y faja
		p.tubo([[Vector3(0, .535, 0), .092, .076, tela, P, T, .6, DE_TELA], [Vector3(0, .65, .006), .113, .085, tela, T, T, 0.0, DE_TELA], [Vector3(0, .77, .0), .127, .08, tela, T, T, 0.0, DE_TELA]], 14, false, false, 2.3)
		p.tubo([[Vector3(0, .49, -.002), .098, .082, otra, P, T, .1, DE_TELA], [Vector3(0, .535, 0), .094, .078, otra, P, T, .5, DE_TELA]], 14, false, false, 2.3)
	p.tubo([[Vector3(0, .82, 0), .04, .04, PIEL, T, H, .2, DE_PIEL], [Vector3(0, .88, .004), .036, .039, PIEL, H, H, 0.0, DE_PIEL]], 8, false, false)
	for s: float in [-1.0, 1.0]:
		var br := Poses.BRAZO_D if s < 0 else Poses.BRAZO_I
		var an := Poses.ANTE_D if s < 0 else Poses.ANTE_I
		var q := Poses.reposo()
		var h: Vector3 = q[br].origin
		var codo: Vector3 = q[an].origin
		var mano: Vector3 = codo + q[an].basis.y * Poses.BRAZO[1]
		var manga := otra if mujer else camisa
		p.tubo([[h + Vector3(-s * .01, .012, 0), .036, .04, manga, br, T, .4, DE_TELA], [h.lerp(codo, .4), .041, .043, manga, br, br, 0.0, DE_TELA], [h.lerp(codo, .93), .034, .036, manga, br, an, .3, DE_TELA], [codo.lerp(mano, .1), .034, .036, manga, br, an, .75, DE_TELA], [codo.lerp(mano, .5), .033, .035, manga, an, an, 0.0, DE_TELA], [codo.lerp(mano, .55), .024, .026, PIEL, an, an, 0.0, DE_PIEL], [codo.lerp(mano, .85), .021, .023, PIEL, an, an, 0.0, DE_PIEL]], 8, true, false)
		var d := (mano - codo).normalized()
		p.tubo([[mano - d * .022, .017, .02, PIEL, an, an, 0.0, DE_PIEL], [mano + d * .008, .021, .028, PIEL, an, an, 0.0, DE_PIEL], [mano + d * .05, .009, .014, PIEL, an, an, 0.0, DE_PIEL]], 7)
	if mujer or cual % 4 == 1:
		_quien = {afeitado = true}
	_cabeza(p)
	if mujer:
		if cual % 3 == 0:
			# El rebozo le cubre la cabeza
			p.tubo([[Vector3(0, .84, -.03), .085, .06, camisa, H, T, .5, DE_TELA], [Vector3(0, .92, -.03), .077, .07, camisa, H, H, 0.0, DE_TELA], [Vector3(0, 1.0, -.018), .073, .076, camisa, H, H, 0.0, DE_TELA], [Vector3(0, 1.045, -.008), .045, .05, camisa, H, H, 0.0, DE_TELA]], 12, false)
		else:
			# Trenza
			p.tubo([[Vector3(0, .97, -.07), .03, .03, PELO_COMUN, H, H, 0.0, DE_PELO_COMUN], [Vector3(0, .87, -.085), .025, .022, PELO_COMUN, H, T, .4, DE_PELO_COMUN], [Vector3(0, .74, -.1), .022, .02, PELO_COMUN, T, T, 0.0, DE_PELO_COMUN], [Vector3(0, .62, -.1), .008, .008, otra, T]], 7, false)
	elif cual % 4 != 1:
		_sombrero(p, otra)


## Fusil de chispa con bayoneta, parado sobre el eje Y desde la culata.
static func _fusil(p: Cuerpo) -> void:
	const A := Poses.ARMA
	p.tubo([[Vector3(0, 0, -.022), .013, .03, MADERA, A], [Vector3(0, .02, -.022), .015, .034, MADERA, A], [Vector3(0, .12, -.012), .014, .024, MADERA, A], [Vector3(0, .19, .0), .013, .015, MADERA, A], [Vector3(0, .25, .003), .016, .02, MADERA, A], [Vector3(0, .36, .003), .015, .018, MADERA, A], [Vector3(0, .70, .004), .012, .014, MADERA, A]], 8, false)
	p.filo = .9
	p.tubo([[Vector3(0, .24, .018), .0105, .0105, ACERO, A], [Vector3(0, .78, .018), .009, .009, ACERO, A]], 7, false)
	for y: float in [.42, .56, .69]:
		p.tubo([[Vector3(0, y, .01), .0165, .021, ORO, A], [Vector3(0, y + .014, .01), .0165, .021, ORO, A]], 8, false, false)
	p.caja(Vector3(.008, .05, .022), Vector3(-.018, .27, .012), ACERO, A)
	p.caja(Vector3(.008, .02, .024), Vector3(-.02, .262, .034), ACERO, A, Vector3(.5, 0, 0))
	p.caja(Vector3(.006, .05, .006), Vector3(0, .225, -.022), ORO, A)
	# Bayoneta
	p.tubo([[Vector3(0, .745, .018), .013, .013, ACERO, A], [Vector3(0, .785, .018), .013, .013, ACERO, A], [Vector3(.016, .8, .018), .007, .007, ACERO, A], [Vector3(.018, 1.0, .018), .0015, .0015, ACERO.lightened(.2), A]], 5, false)
	p.filo = 0


static func _sable(p: Cuerpo) -> void:
	const A := Poses.ARMA
	p.filo = .9
	p.tubo([[Vector3(0, .03, 0), .005, .016, ACERO.lightened(.15), A], [Vector3(0, .2, -.004), .005, .015, ACERO.lightened(.15), A], [Vector3(0, .36, -.02), .004, .014, ACERO.lightened(.15), A], [Vector3(0, .5, -.05), .001, .003, ACERO.lightened(.15), A]], 6, false)
	p.tubo([[Vector3(0, .022, 0), .02, .026, ORO, A], [Vector3(0, .032, 0), .02, .026, ORO, A]], 8, false)
	var pts := []
	for i in 6:
		var g := PI * i / 5
		pts.append([Vector3(0, -.03 - .055 * cos(g) + .005, .03 * sin(g) + .01), .005, .005, ORO, A])
	p.tubo(pts, 5)
	p.filo = 0
	p.tubo([[Vector3(0, -.075, -.002), .011, .012, NEGRO, A], [Vector3(0, .025, 0), .01, .011, NEGRO, A]], 6, false)


static func _tambor(p: Cuerpo, vivo: Color) -> void:
	const P := Poses.PELVIS
	var o := Vector3(.0, .45, .215)
	var e := Vector3(0, .98, -.18).normalized()
	p.tubo([[o - e * .085, .1, .1, vivo, P], [o + e * .085, .1, .1, vivo, P]], 14)
	p.tubo([[o - e * .095, .107, .107, ORO, P], [o - e * .068, .107, .107, ORO, P]], 14)
	p.tubo([[o + e * .068, .107, .107, ORO, P], [o + e * .095, .107, .107, ORO, P], [o + e * .097, .096, .096, BLANCO, P]], 14)
	for i in 10:
		var g := i * TAU / 10
		p.caja(Vector3(.005, .15, .005), o + Vector3(sin(g) * .103, 0, cos(g) * .103), BLANCO, P, Vector3(-.18, 0, .28 if i % 2 else -.28))


static func _caballo(p: Cuerpo, bando: int, c: Color) -> void:
	const L := Poses.LOMO
	const N := Poses.CUELLO
	const K := Poses.TESTA
	const Q := DE_TELA
	var crin := Color("1f1712") if c.get_luminance() < .5 else Color("8f877d")
	var cana := c.darkened(.45)
	p.filo = .35
	# Cuerpo, de la grupa al pecho
	p.tubo([[Vector3(0, .70, -.45), .035, .05, c, L, L, 0.0, Q], [Vector3(0, .71, -.42), .09, .1, c, L, L, 0.0, Q], [Vector3(0, .70, -.34), .13, .145, c, L, L, 0.0, Q], [Vector3(0, .69, -.24), .148, .165, c, L, L, 0.0, Q], [Vector3(0, .672, -.1), .146, .158, c, L, L, 0.0, Q], [Vector3(0, .655, .04), .15, .165, c, L, L, 0.0, Q], [Vector3(0, .66, .17), .142, .172, c, L, L, 0.0, Q], [Vector3(0, .68, .28), .12, .16, c, L, N, .12, Q], [Vector3(0, .69, .36), .08, .11, c, L, N, .2, Q], [Vector3(0, .69, .395), .03, .05, c, L, N, .2, Q]], 16)
	# Cuello y cabeza
	p.tubo([[Vector3(0, .72, .22), .09, .17, c, L, N, .3, Q], [Vector3(0, .80, .315), .075, .135, c, L, N, .75, Q], [Vector3(0, .90, .39), .058, .105, c, N, N, 0.0, Q], [Vector3(0, 1.0, .455), .048, .086, c, N, N, 0.0, Q], [Vector3(0, 1.08, .515), .042, .066, c, N, K, .5, Q], [Vector3(0, 1.12, .55), .03, .04, c, K, K, 0.0, Q]], 12)
	p.tubo([[Vector3(0, 1.11, .515), .03, .035, c, K, K, 0.0, Q], [Vector3(0, 1.085, .565), .05, .068, c, K, K, 0.0, Q], [Vector3(0, 1.035, .625), .046, .062, c, K, K, 0.0, Q], [Vector3(0, .975, .69), .034, .043, c, K, K, 0.0, Q], [Vector3(0, .925, .745), .031, .036, c.darkened(.25), K, K, 0.0, Q], [Vector3(0, .89, .775), .028, .031, cana, K, K, 0.0, Q], [Vector3(0, .875, .785), .012, .016, cana, K, K, 0.0, Q]], 10)
	for s: float in [-1.0, 1.0]:
		p.tubo([[Vector3(s * .028, 1.125, .535), .013, .009, c, K, K, 0.0, Q], [Vector3(s * .034, 1.165, .53), .012, .007, c, K, K, 0.0, Q], [Vector3(s * .034, 1.2, .54), .002, .002, c.darkened(.3), K, K, 0.0, Q]], 6)
		p.bola(Vector3(s * .043, 1.065, .605), Vector3(.007, .01, .011), Color("120d0b"), K, FIJO, 6, 4)
		p.bola(Vector3(s * .022, .9, .782), Vector3(.007, .008, .008), Color("120d0b"), K, FIJO, 5, 3)
	p.filo = .1
	# Crines, tuse y cola
	for i in 9:
		var f := i / 8.0
		p.caja(Vector3(.024, .075, .062), Vector3(.012 * (1 if i % 2 else -1), lerpf(1.125, .86, f), lerpf(.49, .235, f)), crin, K if i == 0 else N, Vector3(-.75, 0, .12 * (1 if i % 2 else -1)), DE_PELO_COMUN if c.get_luminance() < .01 else FIJO)
	p.caja(Vector3(.03, .07, .02), Vector3(0, 1.105, .6), crin, K, Vector3(-.75, 0, 0))
	p.tubo([[Vector3(0, .765, -.42), .022, .022, crin, Poses.COLA], [Vector3(0, .74, -.49), .032, .032, crin, Poses.COLA], [Vector3(0, .62, -.54), .045, .04, crin, Poses.COLA], [Vector3(0, .46, -.56), .042, .036, crin, Poses.COLA], [Vector3(0, .32, -.565), .01, .01, crin, Poses.COLA]], 8)
	# Patas
	p.filo = .3
	var q := Poses.reposo()
	for i in 4:
		var a: int = Poses.PATA + i
		var b: int = Poses.CANIA + i
		var e: int = Poses.CASCO + i
		var h: Vector3 = q[a].origin
		var r: Vector3 = q[b].origin
		var f: Vector3 = q[e].origin
		var gordo := 1.0 if i < 2 else 1.3
		p.tubo([[h + Vector3(0, .07, 0), .06, .085 * gordo, c, L, a, .3, Q], [h - Vector3(0, .02, 0), .062, .085 * gordo, c, L, a, .75, Q], [h.lerp(r, .45), .045, .055 * gordo, c, a, a, 0.0, Q], [h.lerp(r, .88), .032, .036, c, a, b, .2, Q], [r - Vector3(0, .015, 0), .032, .036, c.darkened(.2), a, b, .7, Q], [r.lerp(f, .3), .023, .026, cana, b, b, 0.0, Q], [r.lerp(f, .8), .021, .024, cana, b, b, 0.0, Q], [f + Vector3(0, .01, 0), .026, .03, cana if i != 2 else BLANCO, b, e, .5, Q]], 9)
		p.tubo([[f + Vector3(0, .005, .0), .026, .03, cana if i != 2 else BLANCO, e], [f + Vector3(0, -.02, .01), .03, .036, Color("2b211b"), e], [f + Vector3(0, -.05, .016), .036, .044, Color("2b211b"), e]], 9, false)
	# Mandil, silla y riendas
	p.filo = 0
	var pano: Color = CASACA[bando]
	var oro := ORO if bando < 2 else Color("cdbd96")
	for x: Array in [[.0, oro, 0.0], [.012, pano, .006]]:
		var l := []
		for i in 9:
			var g := lerpf(-1.75, 1.75, i / 8.0)
			l.append(g)
		for lado in 1:
			var n0 := p.v.size()
			for z: float in [-.3 + x[0], -.03, .12 - x[0]]:
				for g: float in l:
					var y: float = cos(g) * .172 + .685 if absf(g) < 1.2 else .685 + .172 * cos(1.2) - (absf(g) - 1.2) * (.24 - x[0])
					var xx: float = sin(g) * .163 if absf(g) < 1.2 else signf(g) * (.163 * sin(1.2) + .012)
					p._punto(Vector3(xx * (1 + x[2]), y + x[2], z), [0, 0, 0, x[1], L, L, 0.0, Q])
			for j in 2:
				for i in 8:
					var o := n0 + j * 9 + i
					p.idx.append_array([o, o + 9, o + 1, o + 1, o + 9, o + 10])
			p._alisar(n0)
	p.filo = .3
	p.tubo([[Vector3(0, .855, -.17), .07, .02, CUERO, L], [Vector3(0, .862, -.12), .1, .03, CUERO, L], [Vector3(0, .848, -.02), .085, .028, CUERO, L], [Vector3(0, .87, .07), .055, .03, CUERO, L], [Vector3(0, .885, .1), .03, .02, CUERO, L]], 10)
	p.tubo([[Vector3(-.09, .87, .1), .036, .036, Color("85806f"), L], [Vector3(.09, .87, .1), .036, .036, Color("85806f"), L]], 8)
	for s: float in [-1.0, 1.0]:
		p.caja(Vector3(.006, .012, .14), Vector3(s * .046, .99, .67), NEGRO, K, Vector3(.82, 0, 0))
		p.caja(Vector3(.006, .15, .012), Vector3(s * .052, 1.04, .575), NEGRO, K, Vector3(.3, 0, 0))
		p.cinta([Vector3(s * .036, .93, .735), Vector3(s * .06, .93, .5), Vector3(s * .05, .96, .28)], [Vector3(s, .2, 0).normalized(), Vector3(s, .2, 0).normalized(), Vector3(s, .2, 0).normalized()], .012, NEGRO, [[K, K, 0.0], [N, N, 0.0], [L, L, 0.0]])
		p.caja(Vector3(.006, .3, .012), Vector3(s * .185, .62, .03), CUERO, L)
	p.filo = 0
