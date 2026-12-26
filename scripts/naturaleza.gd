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
varying float flor;
varying flat float ralea;
void vertex() {
	vec2 en = MODEL_MATRIX[3].xz / tablero + 0.5;
	ralea = clamp(en, vec2(0.0), vec2(1.0)) == en ? textureLod(claros, en, 0.0).r : 0.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.3 + w.x * 0.7 + w.z * 0.5) + 0.5 * sin(TIME * 3.1 + w.x * 2.3 + w.y * 3.0);
	VERTEX.xz += vec2(0.012, 0.007) * s * VERTEX.y * viento;
	tinte = COLOR.rgb * (1.0 - 0.28 * mojado);
	// La nieve queda arriba de las copas
	flor = 1.0 - COLOR.a;
	tinte = mix(tinte, vec3(0.31, 0.34, 0.385), nieve * 0.85 * smoothstep(0.15, 0.8, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y));
}
void fragment() {
	vec4 t = texture(hojas, UV);
	if (ralea > 0.01 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < ralea * 0.72) discard;
	ALBEDO = tinte * (0.12 + 2.3 * t.r);
	if (flor > 0.5) ALBEDO = vec3(0.42, 0.035, 0.025) * (0.35 + 2.2 * t.g) * tinte;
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

const CARDON := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ruido : source_color, repeat_enable, filter_linear_mipmap;
uniform float rico = 0.0;
global uniform float nieve;
global uniform float mojado;
varying vec3 q;
varying vec3 w;
varying vec3 nw;
void vertex() { q = VERTEX; w = MODEL_MATRIX[3].xyz; nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float a = texture(ruido, vec2(q.x + q.z, q.y) * 0.9 + w.xz * 0.37).g;
	float b = texture(ruido, vec2(q.x - q.z, q.y * 0.6) * 4.0 + w.zx * 0.21).g;
	float seco = 1.0 - COLOR.a;
	// De un cardón a otro cambia el verde, y hay manchas amarillas y pardas
	vec3 col = COLOR.rgb * mix(vec3(0.95, 0.92, 0.80), vec3(0.78, 0.95, 0.86), fract(w.x * 3.7 + w.z * 1.9)) * (0.55 + 2.2 * b);
	col = mix(col, vec3(0.30, 0.25, 0.10) * (0.5 + 2.0 * b), 0.75 * smoothstep(0.24, 0.36, a));
	// El pie se hace leña, y los brazos muertos también
	float pie = smoothstep(0.30, 0.04, q.y + (a - 0.2) * 0.8);
	vec3 lena = vec3(0.23, 0.175, 0.12) * (0.45 + 2.4 * b);
	col = mix(col, lena, max(pie * 0.85, seco));
	// Una fila de espinas sobre cada costilla
	float filo = 1.0 - smoothstep(0.10, 0.20, abs(fract(UV.x + 0.5) - 0.5));
	float punto = 1.0 - smoothstep(0.16, 0.34, abs(fract(UV.y * 34.0) - 0.5));
	float cerca = 1.0 - smoothstep(0.25, 0.7, fwidth(UV.y * 34.0));
	float espina = filo * mix(0.42, punto, cerca) * smoothstep(0.10, 0.26, b + 0.05);
	col = mix(col, vec3(0.42, 0.38, 0.27), espina * 0.62);
	// De canto se ve el borde claro, erizado
	col = mix(col, vec3(0.42, 0.40, 0.27), 0.45 * pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0));
	col *= mix(1.0, 0.62, rico) * (1.0 - 0.25 * mojado);
	// La nieve se junta arriba de los brazos y pegada del lado del viento
	float arriba = smoothstep(0.25, 0.6, nw.y + (b - 0.2) * 0.5);
	float lado = smoothstep(0.25, 0.75, -nw.x * 0.8 - nw.z * 0.35 + (a - 0.2) * 1.6 + (b - 0.2) * 1.2) * 0.85;
	ALBEDO = mix(col, vec3(0.47, 0.51, 0.575), nieve * max(arriba, lado));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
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
			m.shader.code = {"copa": HOJA, "mata": HOJA, "pasto": PASTO, "roca": PIEDRA, "cardon": CARDON}[cual]
			if cual in ["copa", "mata"]:
				if rico():
					m.shader.code = HOJA.replace("varying vec3 tinte;", "varying vec3 tinte;\nvarying float blanca;").replace("tinte = mix(tinte, vec3(0.31, 0.34, 0.385), nieve * 0.85 * ", "blanca = (nieve * 0.8 * ").replace("	BACKLIGHT", "	ALBEDO = mix(ALBEDO, vec3(0.40, 0.44, 0.50) * (0.6 + 0.8 * t.g), blanca);\n	BACKLIGHT").replace("tinte * (0.12 + 2.3 * t.r)", "mix(vec3(dot(t.rgb, vec3(0.3, 0.6, 0.1))), t.rgb, 0.72) * vec3(1.02, 0.93, 0.80) * tinte * 0.9").replace("BACKLIGHT = tinte * 0.22", "BACKLIGHT = t.rgb * tinte * 0.85")
				m.set_shader_parameter("hojas", load(TEX + ("ramas.png" if rico() else cual + ".webp")))
			elif cual == "cardon":
				m.set_shader_parameter("ruido", load(TEX + "roca.webp"))
				m.set_shader_parameter("rico", 1.0 if rico() else 0.0)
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


## Cómo crece cada árbol. cruz: a qué altura se abre el tronco. copa: el centro. ancho y chato: su forma. brazos: ramas gruesas;
## puntas: ramitas que salen de ellas, y las hojas nacen a lo largo de cada una. tono: el color de las hojas.
## 0 algarrobo de copa ancha, 1 árbol alto, 2 churqui bajo, 3 el de lejos, 4 sauce, 5 seco, 6 ceibo en flor.
const FORMAS := [
	{cruz = .27, copa = .68, ancho = .52, chato = .48, tronco = .062, brazos = 5, puntas = 30, tono = Color(.98, 1.0, .84)},
	{cruz = .40, copa = .86, ancho = .33, chato = 1.0, tronco = .046, brazos = 5, puntas = 28, tono = Color(.86, .97, .78)},
	{cruz = .07, copa = .36, ancho = .36, chato = .68, tronco = .036, brazos = 6, puntas = 22, tono = Color(1.0, .95, .74)},
	{cruz = .34, copa = .70, ancho = .38, chato = .72, tronco = .045, brazos = 3, puntas = 9, tono = Color(.95, .98, .82)},
	{cruz = .40, copa = .84, ancho = .40, chato = .62, tronco = .055, brazos = 5, puntas = 26, tono = Color(1.0, 1.0, .72)},
	{cruz = .30, copa = .70, ancho = .40, chato = .85, tronco = .048, brazos = 5, puntas = 20, tono = Color.WHITE},
	{cruz = .24, copa = .60, ancho = .40, chato = .66, tronco = .058, brazos = 5, puntas = 24, tono = Color(.92, 1.0, .80)},
]


static func arbol(k: int) -> ArrayMesh:
	return _pedir("arbol%d" % k, func():
		var r := RandomNumberGenerator.new()
		r.seed = 71 + k
		var t := Malla.new()
		var h := Malla.new()
		var f: Dictionary = FORMAS[k]
		var lejos := k == 3
		var ancho: float = f.ancho
		var e := Vector3(ancho, ancho * f.chato, ancho)
		var madera := Color("9c9384") if k == 5 else Color("7d7060")
		var tuerce := Vector3(r.randf_range(-.06, .06), 0, r.randf_range(-.06, .06))
		var cruz := Vector3(0, f.cruz, 0) + tuerce
		var centro := Vector3(0, f.copa, 0) + tuerce * 1.4
		var g0: float = f.tronco
		# El tronco se ensancha en las raíces y se tuerce un poco
		if lejos:
			t.rama([Vector3(0, -.08, 0), cruz], [g0 * 1.3, g0 * .8], madera, 5)
		else:
			t.rama([Vector3(0, -.08, 0), Vector3(0, .0, 0), Vector3(0, .05, 0) + tuerce * .1, cruz * .55 - tuerce * .25, cruz], [g0 * 1.9, g0 * 1.55, g0 * 1.1, g0 * .92, g0 * .88], madera, 8)
		# Las puntas, repartidas por la copa; de cada una se sabe de qué brazo sale
		var puntas: Array[Vector3] = []
		for i in int(f.puntas):
			var y := lerpf(1.0, -.5, (i + .5) / f.puntas)
			var g := i * 2.39996 + r.randf() * .6
			var d := Vector3(cos(g) * sqrt(1 - y * y), y, sin(g) * sqrt(1 - y * y))
			puntas.append(centro + d * e * r.randf_range(.62, .95))
		var brazos: Array = []
		for i in int(f.brazos):
			var g: float = TAU * i / f.brazos + r.randf_range(-.35, .35) + k
			var fin := centro + Vector3(cos(g) * .50, r.randf_range(-.30, .22), sin(g) * .50) * e
			if i == 0 and not lejos:
				fin = centro + Vector3(r.randf_range(-.1, .1), .38, r.randf_range(-.1, .1)) * e
			var medio := cruz.lerp(fin, .5) + Vector3(0, -.12 * ancho if i else 0.0, 0) + Vector3(r.randf_range(-.02, .02), 0, r.randf_range(-.02, .02))
			var gr := g0 * r.randf_range(.5, .66)
			if lejos:
				t.rama([cruz - Vector3(0, .02, 0), fin], [gr, gr * .4], madera, 3)
			else:
				t.rama([cruz - Vector3(0, .035, 0), medio, fin], [gr, gr * .72, gr * .42], madera, 5)
			brazos.append([medio, fin, gr])
		for p in puntas:
			var b: Array = brazos[0]
			for x: Array in brazos:
				if (x[1] as Vector3).distance_to(p) < (b[1] as Vector3).distance_to(p):
					b = x
			var de: Vector3 = (b[0] as Vector3).lerp(b[1], 1.0 if lejos else r.randf_range(.45, 1.0))
			var gr: float = b[2]
			var codo := de.lerp(p, .5) + Vector3(0, r.randf_range(.0, .05) * (-1 if k == 0 else 1), 0)
			if lejos:
				t.rama([de, p], [gr * .35, .004], madera, 3)
			else:
				t.rama([de, codo, p], [gr * .40, gr * .24, .0035], madera, 4 if k == 5 else 3)
			if k == 5:  # el seco: ramitas peladas
				for j in 3:
					var q := codo.lerp(p, r.randf())
					t.rama([q, q + ((p - de).normalized() + Vector3(r.randfn(), r.randfn() * .6 + .3, r.randfn()) * .6).normalized() * r.randf_range(.06, .13)], [.006, .002], madera, 3)
				continue
			var va := (p - codo).normalized()
			# Las hojas nacen de la ramita: a los costados mientras avanza y una más en la punta
			var cuantas := 3 if lejos else 6
			for j in cuantas:
				var s := 1.0 if j == cuantas - 1 else lerpf(-.35, .9, float(j) / maxi(1, cuantas - 1))
				var en := de.lerp(codo, 1 + s) if s < 0 else codo.lerp(p, s)
				var abre := Vector3(r.randfn(), r.randfn() * .7 + .2, r.randfn()).normalized()
				var d := (va + abre * (.25 if s == 1.0 else .95)).normalized()
				var fuera := (en + d * .06 - centro) / e
				var luz := clampf(.62 + .34 * fuera.y + .22 * (fuera.length() - .6), .34, 1.12)
				var normal := (fuera.normalized() * .8 + d * .6 + Vector3(0, .35, 0)).normalized()
				var lado := ancho * r.randf_range(.17, .27) * (1.9 if lejos else 1.0)
				var tono: Color = f.tono
				if rico():
					if k == 4:
						h.gajo(en, (d * .5 + Vector3.DOWN).normalized(), lado * 1.25, r.randf() * TAU, normal, Color(luz, luz, luz) * tono, r.randi() % 4)
						if s > .4:  # el sauce llora: ramos largos que cuelgan
							h.gajo(en + Vector3(0, -.12, 0) + d * .02, Vector3(d.x * .12, -1, d.z * .12), lado * 1.35, r.randf() * TAU, normal, Color(luz, luz, luz) * tono * .92, r.randi() % 4)
					else:
						h.gajo(en, d, lado, r.randf() * TAU, normal, Color(luz * tono.r, luz * tono.g, luz * tono.b), r.randi() % 4)
						if k == 6 and s > .5 and fuera.y > -.2:  # la flor del ceibo; el alfa en cero le avisa al shader
							h.gajo(en + d * .05, d, lado * .62, r.randf() * TAU, normal, Color(luz, luz, luz), r.randi() % 4)
							for q in 4:
								h.c[h.c.size() - 1 - q].a = 0.0
				else:
					var col: Color = VERDES[k % 4].lerp(VERDES[(k + 2) % 4], r.randf() * .6)
					h.ramo(en + d * lado * .5, lado * .95, Basis.from_euler(Vector3(r.randf_range(-1.3, .5), r.randf() * TAU, r.randf() * TAU)), normal, Color(col.r * luz, col.g * luz, col.b * luz))
		var m := ArrayMesh.new()
		t.cerrar(m, _material("corteza"))
		if h.v:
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


## Cactus de la Quebrada: costillas con espinas, el pie leñoso, manchas y algún brazo seco (el alfa del color).
static func cardon(k: int) -> ArrayMesh:
	return _pedir("cardon%d" % k, func():
		var r := RandomNumberGenerator.new()
		r.seed = 90 + k
		var p := Malla.new()
		var alto: float = [.95, .72, 1.15][k]
		var tubo := func(pts: Array, radio: float, seco: float):
			var lados := 26
			var arriba: Vector3 = pts[-1]
			var hacia: Vector3 = (arriba - (pts[-2] as Vector3)).normalized()
			var todos := pts.duplicate()
			var radios: Array = []
			for i in pts.size():  # más fino al pie y con cinturas, como crecen de verdad
				radios.append(radio * ((.80 if i < 2 else 1.0) + r.randf_range(-.07, .07)))
			for x: Array in [[.5, .9], [.9, .62], [1.1, .28], [1.13, .02]]:
				todos.append(arriba + hacia * radio * x[0])
				radios.append(radio * x[1])
			var largo := 0.0
			for i in todos.size():
				if i > 0:
					largo += (todos[i] as Vector3).distance_to(todos[i - 1])
				var d: Vector3 = ((todos[mini(i + 1, todos.size() - 1)] as Vector3) - (todos[maxi(i - 1, 0)] as Vector3)).normalized()
				var a := d.cross(Vector3.FORWARD).normalized()
				var b := d.cross(a)
				for j in lados + 1:
					var g := TAU * j / lados
					var costilla := j % 2 == 0
					var fuera := a * cos(g) + b * sin(g)
					p.v.append(todos[i] + fuera * radios[i] * (1.0 if costilla else .76))
					p.n.append((fuera + d * (float(i) / todos.size() if i >= pts.size() else 0.0)).normalized())
					p.c.append(Color((Color("7c8263") if costilla else Color("414932")).srgb_to_linear(), 1.0 - seco))
					p.u.append(Vector2(j * .5, largo))
					if i > 0 and j > 0:
						var q := p.v.size() - 1
						var w := lados + 1
						p.idx.append_array([q - 1, q, q - w, q - 1, q - w, q - w - 1])
		var tuerce := Vector3(r.randf_range(-.04, .04), 0, r.randf_range(-.04, .04))
		tubo.call([Vector3(0, -.05, 0), Vector3(0, .1, 0), Vector3(0, alto * .35, 0) + tuerce, Vector3(0, alto * .7, 0) + tuerce * .4, Vector3(0, alto, 0) + tuerce], .064, 0.0)
		var n: int = [3, 2, 3][k]
		for i in n:
			var a: float = i * 2.3 + k
			var f := Vector3(cos(a), 0, sin(a))
			var y: float = alto * (.30 + .08 * i)
			var sube: float = alto * r.randf_range(.14, .36)
			var sale := r.randf_range(.13, .18)
			tubo.call([Vector3(0, y, 0), f * sale * .6 + Vector3(0, y + .0, 0), f * sale * .92 + Vector3(0, y + .045, 0), f * sale + Vector3(0, y + .12, 0), f * sale * 1.06 + Vector3(0, y + .12 + sube, 0)], r.randf_range(.036, .046), 1.0 if i == n - 1 and k != 0 else 0.0)
		var m := ArrayMesh.new()
		p.cerrar(m, _material("cardon"))
		return m)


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
