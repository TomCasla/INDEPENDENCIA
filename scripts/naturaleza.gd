extends RefCounted
## Árboles, cardones, piedras, yuyos y pasto del campo de batalla. Se arman una sola vez y se comparten.

const Opciones := preload("res://scripts/opciones.gd")
const TEX := "res://imagenes/terreno/"
## Se mueven con el viento. El color de cada planta sale del color del vértice por el de la planta.
const HOJA := "
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D hojas : source_color, filter_linear_mipmap;
uniform float viento = 1.0;
global uniform float nieve;
global uniform float mojado;
uniform sampler2D claros : hint_default_black, filter_nearest;  // por casilla: 1 si hay algo que ver debajo
uniform vec2 tablero = vec2(1.0);
varying vec3 tinte;
varying flat float ralea;
void vertex() {
	vec2 en = MODEL_MATRIX[3].xz / tablero + 0.5;
	ralea = clamp(en, vec2(0.0), vec2(1.0)) == en ? textureLod(claros, en, 0.0).r : 0.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.3 + w.x * 0.7 + w.z * 0.5) + 0.5 * sin(TIME * 3.1 + w.x * 2.3 + w.y * 3.0);
	VERTEX.xz += vec2(0.012, 0.007) * s * VERTEX.y * viento;
	tinte = COLOR.rgb * (1.0 - 0.28 * mojado);
	// La nieve queda arriba de las copas
	tinte = mix(tinte, vec3(0.31, 0.34, 0.385), nieve * 0.85 * smoothstep(0.15, 0.8, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y));
}
void fragment() {
	vec4 t = texture(hojas, UV);
	if (ralea > 0.01 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < ralea * 0.72) discard;
	ALBEDO = tinte * (0.12 + 2.3 * t.r);
	ALPHA = t.a * 1.25;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	BACKLIGHT = tinte * 0.22;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}"
const PASTO := "
shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float nieve;
global uniform float mojado;
varying vec3 tinte;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.7 + w.x * 0.9 + w.z * 0.6) + 0.4 * sin(TIME * 4.3 + w.x * 3.0);
	VERTEX.xz += vec2(0.16, 0.08) * s * VERTEX.y * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
	VERTEX.y *= 1.0 - 0.35 * nieve;
	tinte = COLOR.rgb * (0.5 + 0.75 * UV.y) * (1.0 - 0.28 * mojado);
	tinte = mix(tinte, vec3(0.47, 0.51, 0.575), nieve * (0.45 + 0.4 * UV.y));
}
void fragment() {
	ALBEDO = tinte;
	ROUGHNESS = 1.0;
	BACKLIGHT = tinte * 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}"
const PIEDRA := "
shader_type spatial;
uniform sampler2D roca : source_color, repeat_enable, filter_linear_mipmap;
global uniform float nieve;
global uniform float mojado;
varying vec3 p;
varying vec3 n;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 m = pow(abs(n), vec3(4.0));
	m /= m.x + m.y + m.z;
	vec3 t = texture(roca, p.zy * 0.8).rgb * m.x + texture(roca, p.xz * 0.8).rgb * m.y + texture(roca, p.xy * 0.8).rgb * m.z;
	ALBEDO = COLOR.rgb * t * 3.6 * (1.0 - 0.35 * mojado);
	ALBEDO = mix(ALBEDO, vec3(0.48, 0.52, 0.585), nieve * smoothstep(0.45, 0.8, n.y + (t.r - 0.2) * 0.4));
	ROUGHNESS = 0.95 - 0.5 * mojado;
	SPECULAR = 0.2 + 0.3 * mojado;
}"

static var _hechas := {}
static var _mat := {}


static func rico() -> bool:
	return Opciones.rico


static func _material(cual: String) -> Material:
	if not _mat.has(cual):
		if cual == "corteza":
			var c := StandardMaterial3D.new()
			c.vertex_color_use_as_albedo = true
			c.albedo_texture = load(TEX + "corteza.webp")
			c.albedo_color = Color(1.0, .92, .84) if rico() else Color(2, 2, 2)
			c.roughness = 1
			_mat[cual] = c
		else:
			var m := ShaderMaterial.new()
			m.shader = Shader.new()
			m.shader.code = {"copa": HOJA, "mata": HOJA, "pasto": PASTO, "roca": PIEDRA}[cual]
			if cual in ["copa", "mata"]:
				if rico():
					m.shader.code = HOJA.replace("varying vec3 tinte;", "varying vec3 tinte;\nvarying float blanca;").replace("tinte = mix(tinte, vec3(0.31, 0.34, 0.385), nieve * 0.85 * ", "blanca = (nieve * 0.8 * ").replace("	BACKLIGHT", "	ALBEDO = mix(ALBEDO, vec3(0.40, 0.44, 0.50) * (0.6 + 0.8 * t.g), blanca);\n	BACKLIGHT").replace("tinte * (0.12 + 2.3 * t.r)", "mix(vec3(dot(t.rgb, vec3(0.3, 0.6, 0.1))), t.rgb, 0.72) * vec3(1.02, 0.93, 0.80) * tinte * 0.9").replace("BACKLIGHT = tinte * 0.22", "BACKLIGHT = t.rgb * tinte * 0.5")
				m.set_shader_parameter("hojas", load(TEX + ("ramas.png" if rico() else cual + ".webp")))
			elif cual == "roca":
				m.set_shader_parameter("roca", load(TEX + "roca.webp"))
			_mat[cual] = m
	return _mat[cual]


## Las copas de esas casillas se ven a través; un punto por casilla.
static func ralear(claros: Texture2D, tablero: Vector2) -> void:
	_material("copa").set_shader_parameter("claros", claros)
	_material("copa").set_shader_parameter("tablero", tablero)


class Malla:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()

	## Tubo que pasa por los puntos, con un radio en cada uno.
	func rama(pts: Array, radios: Array, col: Color, lados := 7) -> void:
		var largo := 0.0
		for i in pts.size():
			var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var a := d.cross(Vector3.FORWARD if absf(d.z) < .9 else Vector3.RIGHT).normalized()
			var b := d.cross(a)
			if i > 0:
				largo += (pts[i] as Vector3).distance_to(pts[i - 1])
			for k in lados + 1:
				var g := TAU * k / lados
				var r := a * cos(g) + b * sin(g)
				v.append(pts[i] + r * radios[i]); n.append(r); c.append(col.srgb_to_linear()); u.append(Vector2(float(k) / lados, largo * 1.6))
				if i > 0 and k > 0:
					var q := v.size() - 1
					var w := lados + 1
					idx.append_array([q - 1, q, q - w, q - 1, q - w, q - w - 1])

	## Un ramo de hojas: un plano con la luz de la copa entera, así no se nota que es plano.
	func ramo(en: Vector3, lado: float, giro: Basis, normal: Vector3, col: Color) -> void:
		var q := v.size()
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(en + giro * Vector3(e.x, e.y, 0) * lado)
			n.append((normal + giro * Vector3(e.x, e.y, 0) * .5).normalized())
			c.append(col.srgb_to_linear())
			u.append(e / 2 + Vector2(.5, .5))
		idx.append_array([q, q + 1, q + 2, q, q + 2, q + 3])

	## Una rama con hojas de verdad (ramas.png, cuatro dibujos), que sale de un punto hacia un lado.
	func gajo(en: Vector3, hacia: Vector3, lado: float, gira: float, normal: Vector3, col: Color, cual: int) -> void:
		var d := hacia.normalized()
		var x := d.cross(Vector3.FORWARD if absf(d.z) < .9 else Vector3.RIGHT).normalized().rotated(d, gira)
		var f := x.cross(d)
		var q := v.size()
		for e: Vector2 in [Vector2(-1, -.12), Vector2(1, -.12), Vector2(1, 1.88), Vector2(-1, 1.88)]:
			v.append(en + (x * e.x + d * e.y - f * .22 * e.y * e.y * .3) * lado)
			n.append((normal + (x * e.x * .5 + d * .3)).normalized())
			c.append(Color(col, 1).srgb_to_linear())
			u.append((Vector2(cual % 2, cual / 2) + Vector2(e.x / 2 + .5, 1 - (e.y + .12) / 2)) / 2)
		idx.append_array([q, q + 1, q + 2, q, q + 2, q + 3])

	func cerrar(m: ArrayMesh, mat: Material) -> void:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		if u:
			a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, mat)


static func _pedir(clave: String, armar: Callable) -> ArrayMesh:
	if not _hechas.has(clave):
		_hechas[clave] = armar.call()
	return _hechas[clave]


const VERDES := [Color("5b6b3a"), Color("4c5f30"), Color("6c7142"), Color("5f6f3b")]


## 0 algarrobo de copa ancha, 1 árbol alto, 2 churqui bajo, 3 el de lejos, con pocos ramos.
static func arbol(k: int) -> ArrayMesh:
	return _pedir("arbol%d" % k, func():
		var r := RandomNumberGenerator.new()
		r.seed = 71 + k
		var t := Malla.new()
		var h := Malla.new()
		var alto: float = [.62, .74, .34, .6][k]
		var ancho: float = [.46, .33, .34, .38][k]
		var chato: float = [.5, .95, .62, .8][k]
		var madera := Color("7a6450")
		var tuerce := Vector3(r.randf_range(-.07, .07), 0, r.randf_range(-.07, .07))
		var cruz := Vector3(0, alto * .55, 0) + tuerce
		t.rama([Vector3(0, -.08, 0), Vector3(0, .02, 0), cruz * .5 + tuerce * .3, cruz], [.075, .05, .038, .032], madera)
		var centro := Vector3(0, alto + ancho * chato * .35, 0) + tuerce
		if rico() and k == 3:  # que el tronco llegue a la copa
			t.rama([cruz, centro], [.032, .014], madera, 5)
		var bolas: int = [9, 9, 7, 5][k]
		for i in bolas:
			var g := i * 2.4 + r.randf() * .5
			var rad := sqrt((i + .3) / bolas) * ancho * .78
			var p := centro + Vector3(cos(g) * rad, (r.randf_range(-.3, .35) + .45 * (1 - rad / ancho)) * ancho * chato, sin(g) * rad)
			if k != 3:
				t.rama([cruz - Vector3(0, .05, 0), cruz.lerp(p, .5) + Vector3(0, -.02, 0), p], [.024, .015, .006], madera, 5)
			if rico():
				# Copa despareja: cada bola tira gajos para afuera y deja huecos
				var radio := ancho * r.randf_range(.36, .6)
				for j in [17, 17, 13, 7][k]:
					var d := Vector3(r.randfn(), r.randfn() * .75 + .25, r.randfn()).normalized()
					var fuera := (p - centro) * Vector3(1, 1.0 / chato, 1)
					d = (d + fuera.normalized() * .45).normalized()
					var en := p + d * radio * r.randf_range(0, .5) * Vector3(1, chato + .2, 1)
					var luz := clampf(.66 + .55 * (en.y + d.y * radio * .5 - centro.y) / (ancho * chato), .38, 1.12)
					h.gajo(en, d, radio * r.randf_range(.42, .62) * (1.5 if k == 3 else 1.0), r.randf() * TAU, (fuera.normalized() * .6 + d + Vector3(0, .35, 0)).normalized(), Color(luz, luz, luz * .95), r.randi() % 4)
				continue
			for j in [12, 12, 10, 6][k]:
				var d := Vector3(r.randf_range(-1, 1), r.randf_range(-.8, 1), r.randf_range(-1, 1))
				var en := p + d * ancho * .27
				var normal := ((en - centro) * Vector3(1, 1.0 / chato, 1)).normalized() + Vector3(0, .35, 0)
				# Los de abajo y los de adentro quedan en sombra
				var luz := clampf(.62 + .5 * (en.y - centro.y) / (ancho * chato) + .25 * d.length() - .1, .42, 1.12)
				var col: Color = VERDES[k].lerp(VERDES[(k + 2) % 4], r.randf() * .6)
				var giro := Basis.from_euler(Vector3(r.randf_range(-1.3, .5), r.randf() * TAU, r.randf() * TAU))
				h.ramo(en, ancho * r.randf_range(.24, .36) * (1.35 if k == 3 else 1.0), giro, normal, Color(col.r * luz, col.g * luz, col.b * luz))
		var m := ArrayMesh.new()
		t.cerrar(m, _material("corteza"))
		h.cerrar(m, _material("copa"))
		return m)


## Yuyos y matas bajas.
static func mata() -> ArrayMesh:
	return _pedir("mata", func():
		var r := RandomNumberGenerator.new()
		r.seed = 12
		var h := Malla.new()
		if rico():
			for i in 11:
				var g := i * 2.4 + r.randf()
				var d := Vector3(cos(g), r.randf_range(.5, 1.9), sin(g)).normalized()
				var luz := r.randf_range(.55, .95)
				h.gajo(Vector3(cos(g), 0, sin(g)) * .02, d, r.randf_range(.055, .1), r.randf() * TAU, (d + Vector3.UP * .6).normalized(), Color(luz, luz * .97, luz * .85), r.randi() % 4)
			var m2 := ArrayMesh.new()
			h.cerrar(m2, _material("mata"))
			return m2
		for i in 9:
			var g := i * 2.4
			var en := Vector3(cos(g) * .06, .07 + .03 * (i % 3), sin(g) * .06)
			h.ramo(en, .11, Basis.from_euler(Vector3(r.randf_range(-.9, .2), g, r.randf() * TAU)), Vector3(en.x * 5, 1, en.z * 5).normalized(), Color("5d6540").lerp(Color("7d754c"), r.randf()))
		var m := ArrayMesh.new()
		h.cerrar(m, _material("mata"))
		return m)


## Cactus de la Quebrada, con sus costillas.
static func cardon(k: int) -> ArrayMesh:
	return _pedir("cardon%d" % k, func():
		var p := Malla.new()
		var alto: float = [.95, .72, 1.15][k]
		var tubo := func(pts: Array, radio: float):
			var lados := 22
			var arriba: Vector3 = pts[-1]
			var hacia: Vector3 = (arriba - (pts[-2] as Vector3)).normalized()
			var todos := pts.duplicate()
			var radios: Array = pts.map(func(_x): return radio)
			for x: Array in [[.55, .86], [.85, .55], [1.0, .05]]:
				todos.append(arriba + hacia * radio * x[0])
				radios.append(radio * x[1])
			for i in todos.size():
				var d: Vector3 = ((todos[mini(i + 1, todos.size() - 1)] as Vector3) - (todos[maxi(i - 1, 0)] as Vector3)).normalized()
				var a := d.cross(Vector3.FORWARD).normalized()
				var b := d.cross(a)
				for j in lados + 1:
					var g := TAU * j / lados
					var costilla := j % 2 == 0
					var fuera := a * cos(g) + b * sin(g)
					p.v.append(todos[i] + fuera * radios[i] * (1.0 if costilla else .8))
					p.n.append((fuera + d * (float(i) / todos.size() if i >= pts.size() else 0.0)).normalized())
					p.c.append((Color("83945c") if costilla else Color("46562f")).srgb_to_linear())
					if i > 0 and j > 0:
						var q := p.v.size() - 1
						var w := lados + 1
						p.idx.append_array([q - 1, q, q - w, q - 1, q - w, q - w - 1])
		tubo.call([Vector3(0, -.05, 0), Vector3(0, alto * .5, 0), Vector3(0, alto, 0)], .062)
		for i in [2, 1, 3][k]:
			var a: float = i * 2.3 + k
			var f := Vector3(cos(a), 0, sin(a))
			var y: float = alto * (.38 + .1 * i)
			tubo.call([Vector3(0, y, 0), f * .1 + Vector3(0, y + .01, 0), f * .16 + Vector3(0, y + .05, 0), f * .175 + Vector3(0, y + .13, 0), f * .175 + Vector3(0, y + alto * .38, 0)], .043)
		var m := ArrayMesh.new()
		p.cerrar(m, _liso())
		return m)


static func _liso() -> Material:
	if not _mat.has("liso"):
		var c := StandardMaterial3D.new()
		c.vertex_color_use_as_albedo = true
		c.roughness = .9
		if rico():
			c.albedo_color = Color(.50, .56, .50)
		_mat["liso"] = c
	return _mat["liso"]


## Piedra gastada, medio enterrada.
static func roca(k: int) -> ArrayMesh:
	return _pedir("roca%d" % k, func():
		var ruido := FastNoiseLite.new()
		ruido.seed = 20 + k
		ruido.frequency = 1.1
		var r := RandomNumberGenerator.new()
		r.seed = 5 + k
		# Unos cortes planos le sacan la forma de pelota
		var cortes: Array[Plane] = []
		for i in 9:
			cortes.append(Plane(Vector3(r.randf_range(-1, 1), r.randf_range(-.2, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(.24, .36)))
		var p := Malla.new()
		var nx := 22
		var ny := 13
		for j in ny + 1:
			for i in nx + 1:
				var g := TAU * (i % nx) / nx
				var y := cos(PI * j / ny)
				var d := Vector3(sin(PI * j / ny) * cos(g), y, sin(PI * j / ny) * sin(g))
				var q := d * .44
				for c in cortes:
					var s := c.distance_to(q)
					if s > 0:
						q -= c.normal * s * .92
				q *= 1 + .2 * ruido.get_noise_3dv(d * 1.6) + .07 * ruido.get_noise_3dv(d * 5)
				q.y *= .85
				p.v.append(q)
				p.n.append(Vector3.ZERO)
				p.c.append(Color("9d9184").darkened(clampf(.3 - q.y, 0, .4)).srgb_to_linear())
				if i < nx and j < ny:
					var a := j * (nx + 1) + i
					p.idx.append_array([a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2])
		for i in range(0, p.idx.size(), 3):
			var a := p.v[p.idx[i]]
			var nor := (p.v[p.idx[i + 2]] - a).cross(p.v[p.idx[i + 1]] - a)
			for l in 3:
				p.n[p.idx[i + l]] += nor
		for j in ny + 1:
			var a := j * (nx + 1)
			var s := p.n[a] + p.n[a + nx]
			p.n[a] = s; p.n[a + nx] = s
		for i in p.n.size():
			p.n[i] = p.n[i].normalized() if p.n[i].length() > 1e-9 else Vector3.UP * signf(p.v[i].y)
		var m := ArrayMesh.new()
		p.cerrar(m, _material("roca"))
		return m)


## Mechón de pasto: hojas finas que se doblan. El color lo pone cada mechón.
static func pasto() -> ArrayMesh:
	return _pedir("pasto", func():
		var r := RandomNumberGenerator.new()
		r.seed = 9
		var p := Malla.new()
		for i in 8:
			var g := i * 2.4 + r.randf()
			var f := Vector3(cos(g), 0, sin(g))
			var l := Vector3(-f.z, 0, f.x) * r.randf_range(.005, .008)
			var o := f * r.randf_range(0, .045)
			var alto := r.randf_range(.045, .09)
			var q := p.v.size()
			var medio := o + f * alto * .18 + Vector3(0, alto * .6, 0)
			p.v.append_array([o - l, o + l, medio - l * .75, medio + l * .75, o + f * alto * .6 + Vector3(0, alto, 0)])
			p.u.append_array([Vector2.ZERO, Vector2.ZERO, Vector2(0, .6), Vector2(0, .6), Vector2(0, 1)])
			for k in 5:
				p.n.append(Vector3.UP); p.c.append(Color.WHITE)
			p.idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2, q + 2, q + 3, q + 4])
		var m := ArrayMesh.new()
		p.cerrar(m, _material("pasto"))
		return m)
