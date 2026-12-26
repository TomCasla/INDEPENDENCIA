extends RefCounted
## Lo que arma las escenas de las cinemáticas y de los carteles: carpas, fuegos, banderas de tela, el cabildo, guirnaldas.

const Figuras := preload("res://scripts/figuras.gd")
const MADERA := Figuras.MADERA

## La tela que flamea. quema: de 0 a 1, cuánto se la comió el fuego, desde abajo y desde la punta.
const TELA := "
shader_type spatial;
render_mode cull_disabled;
uniform bool realista = false;
uniform float quema = 0.0;
uniform float viento = 1.0;
uniform vec2 tam = vec2(0.8, 0.53);
varying vec2 u;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Dónde está cada punto de la tela: una onda larga que nace en el asta y crece hacia la punta, otra más corta que la
// cruza, y el peso del paño. Sin viento se cae y se junta contra el asta.
vec3 pano(vec2 q) {
	float a = q.x * 7.0 - TIME * 5.0 * viento + q.y * 1.3;
	float b = q.x * 11.5 - TIME * 7.1 * viento - q.y * 3.4 + 1.7;
	float s = smoothstep(0.0, 0.4, q.x);
	float cae = (1.0 - viento) * q.x;
	vec3 p = vec3(q.x * tam.x * (1.0 - 0.6 * cae - 0.05 * q.x * viento), (0.5 - q.y) * tam.y, 0.0);
	p.z = (sin(a) * 0.055 * q.x + sin(b) * 0.016 * s + sin(q.y * 4.6 - q.x * 3.0 + TIME * 1.7) * 0.014 * s) * viento + sin(q.x * 16.0) * 0.03 * cae;
	p.y += (sin(a * 0.7 + 1.0) * 0.018 * viento - 0.055 * q.x) * q.x - cae * 0.34;
	return p;
}
void vertex() {
	u = UV;
	VERTEX = pano(UV);
	NORMAL = normalize(cross(pano(UV + vec2(0.01, 0.0)) - VERTEX, pano(UV - vec2(0.0, 0.01)) - VERTEX));
}
void fragment() {
	vec3 c;
	if (realista) {
		// La cruz de Borgoña: dos ramas nudosas
		vec2 q = (u - 0.5) * vec2(1.5, 1.0);
		float a = abs(q.x * 0.555 - q.y * 0.832);
		float b = abs(q.x * 0.555 + q.y * 0.832);
		float l1 = q.x * 0.832 + q.y * 0.555;
		float l2 = q.x * 0.832 - q.y * 0.555;
		float n1 = 0.034 + 0.026 * step(0.72, fract(l1 * 6.0));
		float n2 = 0.034 + 0.026 * step(0.72, fract(l2 * 6.0));
		float cruz = max(step(a, n1) * step(abs(l1), 0.8), step(b, n2) * step(abs(l2), 0.8));
		c = mix(vec3(0.86, 0.80, 0.66), vec3(0.44, 0.02, 0.014), cruz);
	} else {
		c = abs(u.y - 0.5) < 0.1667 ? vec3(0.90, 0.88, 0.80) : vec3(0.19, 0.45, 0.72);
	}
	c *= 0.86 + 0.16 * ruido(u * vec2(60.0, 40.0));
	//RICO
	float x = (1.0 - u.y) * 0.62 + (1.0 - u.x) * 0.2 + ruido(u * 7.0) * 0.26 + ruido(u * 23.0) * 0.1;
	float d = x - quema * 1.3 + 0.0001;
	if (quema > 0.0) {
		if (d < 0.0) discard;
		c *= smoothstep(0.02, 0.2, d);
		EMISSION = vec3(3.2, 0.9, 0.12) * smoothstep(0.045, 0.0, d) + vec3(0.5, 0.1, 0.0) * smoothstep(0.12, 0.03, d);
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}"
const TELA_RICA := "
	if (realista) c = mix(c, vec3(0.62, 0.55, 0.42) * c.r, 0.25);
	else c = abs(u.y - 0.5) < 0.1667 ? vec3(0.74, 0.70, 0.60) : vec3(0.20, 0.40, 0.60);
	c *= 0.72 + 0.34 * ruido(vec2(u.x * 4.0 + u.y * 2.1, u.y * 3.0 - u.x * 1.6)) + 0.14 * ruido(vec2(u.x * 17.0 + u.y * 9.0, u.y * 13.0 - u.x * 8.0));
	c = mix(c, vec3(0.30, 0.24, 0.16), 0.22 * smoothstep(0.55, 0.95, ruido(u * vec2(9.0, 3.0) + 4.0)) + 0.25 * smoothstep(0.85, 1.0, u.x));
	if (!realista) c *= 1.0 - 0.25 * smoothstep(0.006, 0.0, abs(abs(u.y - 0.5) - 0.1667));
	c *= 0.80 + 0.28 * sin(u.x * 7.0 - TIME * 5.0 * viento + u.y * 1.3 + 1.2) * u.x;
	if (u.x > 0.99 - 0.014 * ruido(vec2(u.y * 90.0, 2.0)) || min(u.y, 1.0 - u.y) < 0.012 * ruido(vec2(u.x * 60.0, 5.0)) * u.x) discard;
	BACKLIGHT = c * 0.5;
"
## Una llama que mira siempre a la cámara.
const LLAMA := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float propio = 0.0;
uniform float fuerza = 1.0;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	vec3 x = vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(x), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(x, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 1.9 + propio * 17.0;
	float n = ruido(vec2(UV.x * 5.0 + propio * 9.0, y * 3.2 - t)) * 0.65 + ruido(vec2(UV.x * 11.0, y * 7.0 - t * 1.8)) * 0.35;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 0.9 * y;
	float ancho = 0.72 * pow(1.0 - y, 0.7) * smoothstep(-0.08, 0.16, y);
	float d = smoothstep(ancho, ancho * 0.25, abs(x)) * smoothstep(0.02, 0.45, n + 0.55 - y * 0.75);
	vec3 c = mix(vec3(1.0, 0.16, 0.01), vec3(1.0, 0.72, 0.24), smoothstep(0.3, 1.0, d * (1.2 - y)));
	ALBEDO = c * 1.1;
	ALPHA = clamp(d, 0.0, 1.0) * 0.85 * fuerza;
}"
static var _tela: Shader
static var _llama: Shader


static func llama(ancho: float, alto: float, propio := 0.0) -> MeshInstance3D:
	if not _llama:
		_llama = Shader.new()
		_llama.code = LLAMA
	var q := QuadMesh.new()
	q.size = Vector2(ancho, alto)
	var m := MeshInstance3D.new()
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = _llama
	mat.set_shader_parameter("propio", propio)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Un asta con su tela, de alto h. Devuelve el nodo; la tela queda en el meta "tela".
static func bandera(bando: int, h := 1.6, ancho := .8) -> Node3D:
	var n := Node3D.new()
	var asta := MeshInstance3D.new()
	asta.mesh = Figuras.pedir("asta", func(p: Figuras.Pieza):
		p.palo(Vector3.ZERO, Vector3(0, 1, 0), .013, .011, MADERA, 7))
	asta.scale = Vector3(1, h, 1)
	n.add_child(asta)
	var punta := MeshInstance3D.new()
	punta.mesh = Figuras.pedir("punta_asta", func(p: Figuras.Pieza): p.bola(.017 if Figuras.Cuerpos.rico() else .024, Figuras.ORO, Vector3.ZERO, Vector3(1, 1.5, 1), 8))
	punta.position.y = h
	n.add_child(punta)
	var t := tela(bando, ancho)
	t.position = Vector3(.012, h - .03 - ancho * .333, 0)
	n.add_child(t)
	n.set_meta("tela", t)
	return n


## Solo la tela, agarrada del lado izquierdo.
static func tela(bando: int, ancho := .8) -> MeshInstance3D:
	if not _tela:
		_tela = Shader.new()
		_tela.code = TELA
		if Figuras.Cuerpos.rico():  # paño de lana: manchas, trama fina, costuras entre franjas y el borde deshilachado
			_tela.code = TELA.replace("//RICO", TELA_RICA).replace("ruido(u * vec2(60.0, 40.0))", "ruido(u * vec2(420.0, 280.0))")
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(ancho, ancho * .667)
	q.subdivide_width = 30
	q.subdivide_depth = 10
	q.center_offset = Vector3(ancho / 2, 0, 0)
	var m := MeshInstance3D.new()
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = _tela
	mat.set_shader_parameter("realista", bando == 1)
	mat.set_shader_parameter("tam", q.size)
	m.material_override = mat
	return m


## Acomoda la tela al asta, que puede ir inclinada, y al viento que le llega.
static func flamear(t: Node3D, viento: Vector3) -> void:
	var asta := (t.get_parent() as Node3D).global_basis
	var y := asta.y.normalized()
	var x := viento - y * viento.dot(y)
	x = x.normalized() if x.length() > .05 else asta.x.normalized()
	t.global_basis = Basis(x, y, x.cross(y)).scaled_local(Vector3.ONE * asta.y.length())


## El cabildo: dos plantas de arcos y la torre en el medio. Mira hacia +Z y mide 5 de ancho.
static func cabildo() -> ArrayMesh:
	return Figuras.pedir("cabildo", func(p: Figuras.Pieza):
		var c := Color("dccfb0")
		var o := Color("4a372a")
		var teja := Color("a9502f")
		p.caja(5, 2.3, 1.1, c, Vector3(0, 1.15, -.55))
		p.caja(5.12, .09, 1.5, c.darkened(.12), Vector3(0, 1.16, -.35))
		p.caja(5.2, .08, 1.6, teja, Vector3(0, 2.34, -.35), Vector3(.05, 0, 0))
		for piso in 2:
			var y := piso * 1.2
			for i in 9:
				var x := -2.24 + i * .56
				# El arco: un hueco oscuro atrás y los pilares adelante
				p.caja(.4, .72, .02, o, Vector3(x, y + .36, .01))
				p.palo(Vector3(x, y + .72, .0), Vector3(x, y + .72, .02), .2, .2, o, 16)
			for i in 10:
				p.caja(.15, .98, .16, c, Vector3(-2.52 + i * .56, y + .49, .3))
				p.caja(.2, .05, .2, c.darkened(.1), Vector3(-2.52 + i * .56, y + .8, .3))
			for i in 9:
				var x := -2.24 + i * .56
				for k in 5:
					var a := PI * (k + .5) / 5
					p.caja(.14, .1, .14, c, Vector3(x + cos(a) * .22, y + .8 + sin(a) * .2, .3), Vector3(0, 0, a + PI / 2))
			p.caja(5.12, .16, .2, c, Vector3(0, y + 1.09, .3))
		p.palo(Vector3(-2.5, 1.5, .34), Vector3(2.5, 1.5, .34), .02, .02, o, 5)
		for i in 46:
			p.palo(Vector3(-2.5 + i * .111, 1.2, .34), Vector3(-2.5 + i * .111, 1.5, .34), .009, .009, o, 4)
		# La torre
		p.caja(.95, 1.5, .95, c, Vector3(0, 3.05, -.45))
		p.caja(1.1, .09, 1.1, c.darkened(.12), Vector3(0, 3.8, -.45))
		p.palo(Vector3(0, 3.25, .02), Vector3(0, 3.25, .05), .25, .25, Color("efe9da"), 20)
		p.palo(Vector3(0, 3.25, .05), Vector3(0, 3.42, .055), .012, .008, Figuras.NEGRO, 4)
		p.palo(Vector3(0, 3.25, .05), Vector3(.1, 3.2, .055), .012, .008, Figuras.NEGRO, 4)
		p.caja(.3, .4, .02, o, Vector3(0, 2.65, .03))
		for sx: float in [-.36, .36]:
			for sz: float in [-.36, .36]:
				p.caja(.16, .5, .16, c, Vector3(sx, 4.1, -.45 + sz))
		p.bola(.17, Figuras.BRONCE, Vector3(0, 4.1, -.45), Vector3(1, 1.15, 1), 10)
		p.caja(1.02, .08, 1.02, c.darkened(.12), Vector3(0, 4.38, -.45))
		p.bola(.46, teja, Vector3(0, 4.42, -.45), Vector3(1, .95, 1), 16)
		p.palo(Vector3(0, 4.8, -.45), Vector3(0, 5.2, -.45), .02, .012, Figuras.NEGRO, 5))


## El arco de entrada a la plaza, sin bandera.
static func arco() -> ArrayMesh:
	return Figuras.pedir("arco", func(p: Figuras.Pieza):
		var c := Color("d8caaa")
		for s: float in [-1.0, 1.0]:
			p.caja(.42, 1.75, .5, c, Vector3(s * 1.0, .87, 0))
			p.caja(.52, .08, .6, c.darkened(.13), Vector3(s * 1.0, 1.78, 0))
			p.caja(.5, .2, .58, c.darkened(.25), Vector3(s * 1.0, .1, 0))
		for k in 9:
			var a := PI * (k + .5) / 9
			p.caja(.36, .3, .46, c, Vector3(cos(a) * .92, 1.75 + sin(a) * .62, 0), Vector3(0, 0, a + PI / 2))
		p.caja(2.4, .38, .46, c, Vector3(0, 2.58, 0))
		p.caja(2.6, .1, .62, Color("a9502f"), Vector3(0, 2.82, 0)))


## Banderines celestes y blancos entre dos puntos, con la panza que les da el peso.
static func guirnalda(a: Vector3, b: Vector3, cae := .45) -> MeshInstance3D:
	var p := Figuras.Pieza.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(a.distance_to(b) / .2)
	var en := func(k: float) -> Vector3: return a.lerp(b, k) - Vector3(0, cae * 4 * k * (1 - k), 0)
	for i in n:
		var q: Vector3 = en.call(i / float(n))
		var w: Vector3 = en.call((i + 1) / float(n))
		p.palo(q, w, .006, .006, MADERA, 3)
		var col := (Color("7db4dc") if i % 2 else Color("f4f1e6")).srgb_to_linear()
		for v: Vector3 in [q.lerp(w, .12), q.lerp(w, .88), q.lerp(w, .5) - Vector3(0, .2, 0)]:
			st.set_color(col)
			st.set_normal(Vector3(0, .3, 1).normalized())
			st.add_vertex(v)
	var m := MeshInstance3D.new()
	m.mesh = p.malla()
	st.commit(m.mesh)
	m.mesh.surface_set_material(0, Figuras.material())
	var mat := Figuras.material().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.mesh.surface_set_material(1, mat)
	return m


## La mesa de campaña, con el mapa, el tintero y el candelero.
static func mesa() -> ArrayMesh:
	return Figuras.pedir("mesa", func(p: Figuras.Pieza):
		p.caja(1.2, .05, .7, MADERA, Vector3(0, .62, 0))
		for sx: float in [-1.0, 1.0]:
			p.palo(Vector3(sx * .5, 0, -.28), Vector3(sx * .5, .6, .28), .025, .025, MADERA.darkened(.2), 5)
			p.palo(Vector3(sx * .5, 0, .28), Vector3(sx * .5, .6, -.28), .025, .025, MADERA.darkened(.2), 5)
		p.caja(.7, .008, .5, Color("e2d3a8"), Vector3(-.1, .65, .02), Vector3(0, .1, 0))
		for i in 6:
			p.caja(.09 + .05 * (i % 3), .003, .012, Color("7d5a38"), Vector3(-.32 + i * .09, .656, -.1 + .07 * ((i * 5) % 4)), Vector3(0, .6 * i, 0))
		p.palo(Vector3(.42, .64, .1), Vector3(.42, .72, .1), .03, .025, Figuras.NEGRO, 8)
		p.palo(Vector3(.42, .7, .1), Vector3(.47, .86, .08), .005, .012, Color("f4f1e6"), 4)
		p.palo(Vector3(.4, .64, -.18), Vector3(.4, .8, -.18), .018, .018, Color("efe4c6"), 8)
		p.palo(Vector3(.4, .64, -.18), Vector3(.4, .67, -.18), .05, .04, Figuras.BRONCE, 10))


static func sombrero() -> ArrayMesh:
	return Figuras.pedir("sombrero", func(p: Figuras.Pieza):
		var c := Color("3d2c1e")
		p.palo(Vector3.ZERO, Vector3(0, .012, 0), .155, .15, c, 14)
		p.palo(Vector3(0, .01, 0), Vector3(0, .1, 0), .072, .058, c, 12)
		p.palo(Vector3(0, .012, 0), Vector3(0, .035, 0), .074, .071, Color("c9a34a"), 12))


## Papel doblado con su lacre.
static func carta() -> ArrayMesh:
	return Figuras.pedir("carta", func(p: Figuras.Pieza):
		p.caja(.15, .105, .008, Color("c4ae7a"), Vector3.ZERO)
		p.caja(.15, .05, .004, Color("d6c290"), Vector3(0, .027, .006), Vector3(.05, 0, 0))
		p.caja(.15, .002, .003, Color("8a7345"), Vector3(0, .001, .008))
		for i in 3:
			p.caja(.075 - i * .014, .0025, .002, Color("4a3524"), Vector3(-.025 - i * .006, -.017 - i * .011, .005))
		p.bola(.013, Color("9c1c16"), Vector3(0, .003, .008), Vector3(1, 1, .45), 12))


## Carpa de lona a dos aguas, vencida por el peso, con la entrada abierta y las estacas.
static func carpa_rica() -> ArrayMesh:
	var a := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ruido := FastNoiseLite.new()
	ruido.seed = 4
	ruido.frequency = 1.6
	const NX := 22
	const NY := 16
	# Los dos paños: x a lo largo de la cumbrera, y de la cumbrera al suelo
	for s: float in [-1.0, 1.0]:
		var q := 0 if s < 0 else (NX + 1) * (NY + 1)
		for j in NY + 1:
			for i in NX + 1:
				var u := float(i) / NX
				var w := float(j) / NY
				var z := lerpf(.6, -.6, u)
				var comba := sin(u * PI) * .045 * (1 - w)  # la cumbrera cede en el medio
				var panza := sin(w * PI) * .05 * (.6 + .4 * absf(cos(u * PI * 3)))
				var p := Vector3(s * (.62 * w + .008), .92 * (1 - w) - comba, z)
				p += Vector3(-s * .8, -.6, 0) * panza + Vector3(s * .7, .7, 0) * ruido.get_noise_2d(u * 3 + s, w * 2.4) * .035 * sin(w * PI)
				p.z += (.5 - u) * .10 * w
				st.set_uv(Vector2(u * 1.2, w * 1.1))
				st.add_vertex(p)
		for j in NY:
			for i in NX:
				var e := q + j * (NX + 1) + i
				for k in ([e, e + 1, e + NX + 1, e + 1, e + NX + 2, e + NX + 1] if s > 0 else [e, e + NX + 1, e + 1, e + 1, e + NX + 1, e + NX + 2]):
					st.add_index(k)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = LONA
	m.set_shader_parameter("trama", load("res://imagenes/terreno/lona.webp"))
	a = st.commit()
	a.surface_set_material(0, m)
	# El fondo y las dos hojas de la entrada, recogidas
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Array in [[Vector3(-.6, 0, -.6), Vector3(.6, 0, -.6), Vector3(0, .88, -.58)],
			[Vector3(-.62, 0, .6), Vector3(-.36, 0, .52), Vector3(-.01, .9, .59)], [Vector3(.62, 0, .6), Vector3(.01, .9, .59), Vector3(.36, 0, .52)]]:
		for v: Vector3 in t:
			st.set_uv(Vector2(v.x, 1 - v.y))
			st.add_vertex(v)
	st.generate_normals()
	st.set_material(m)
	st.commit(a)
	var p := Figuras.Pieza.new()
	for z: float in [-.6, .6]:
		p.palo(Vector3(0, 0, z), Vector3(0, .95, z), .011, .009, Color("5a3d24"), 7)
		p.palo(Vector3(0, .93, z), Vector3(0, .02, z * 1.75), .0035, .0035, Color("8d7a58"), 4)
		for s: float in [-1.0, 1.0]:
			p.palo(Vector3(s * .6, .03, z), Vector3(s * .74, 0, z * 1.08), .0035, .0035, Color("8d7a58"), 4)
			p.palo(Vector3(s * .72, -.03, z * 1.08), Vector3(s * .76, .06, z * 1.1), .012, .009, Color("5a3d24"), 5)
	a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.malla().surface_get_arrays(0))
	a.surface_set_material(a.get_surface_count() - 1, Figuras.material())
	return a


const LONA := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D trama : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
varying float y;
void vertex() { y = VERTEX.y; }
void fragment() {
	float a = ruido(UV * 4.0) * 0.5 + ruido(UV * 11.0) * 0.3 + ruido(UV * 37.0) * 0.2;
	float chorrea = ruido(vec2(UV.x * 26.0, UV.y * 2.0));
	vec3 c = mix(vec3(0.27, 0.225, 0.15), vec3(0.44, 0.39, 0.29), a);
	c *= 0.8 + 0.26 * chorrea;
	// Costuras cada tanto y barro abajo
	float costura = abs(fract(UV.x * 3.4) - 0.5);
	c *= 1.0 - 0.4 * smoothstep(0.018, 0.006, costura);
	c = mix(c, vec3(0.17, 0.115, 0.07), smoothstep(0.30, 0.0, y + (a - 0.5) * 0.35) * 0.75);
	ALBEDO = c;
	ROUGHNESS = 0.96;
	SPECULAR = 0.1;
	BACKLIGHT = c * 0.8;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec2 t = texture(trama, UV * 7.0).rg * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + vec3(t, 0.0) * 0.35);
}"


static func carpa() -> ArrayMesh:
	if Figuras.Cuerpos.rico():
		if not Figuras._hechas.has("carpa_rica"):
			Figuras._hechas["carpa_rica"] = carpa_rica()
		return Figuras._hechas["carpa_rica"]
	return Figuras.pedir("carpa", func(p: Figuras.Pieza):
		var tela := Color("d9cbaa")
		for s: float in [-1.0, 1.0]:
			p.caja(.03, 1.0, 1.15, tela, Vector3(s * .29, .4, 0), Vector3(0, 0, s * .62))
		for i in 7:  # el fondo, en escalones
			var y := .05 + i * .115
			p.caja((.8 - y) * 1.4, .12, .02, tela.darkened(.12), Vector3(0, y, -.5))
		p.palo(Vector3(0, 0, .56), Vector3(0, .9, .56), .018, .015, MADERA, 5)
		p.palo(Vector3(0, .82, .56), Vector3(0, .82, -.56), .014, .014, MADERA, 5))


static func carreta() -> ArrayMesh:
	return Figuras.pedir("carreta", func(p: Figuras.Pieza):
		var m := MADERA
		p.caja(.95, .06, .5, m, Vector3(0, .36, 0))
		for s: float in [-1.0, 1.0]:
			p.caja(.95, .2, .03, m.lightened(.1), Vector3(0, .47, s * .25))
			for k in 10:  # la rueda
				var a := k * TAU / 10
				var q := (k + 1) * TAU / 10
				var c := Vector3(0, .3, s * .32)
				p.palo(c + Vector3(cos(a), sin(a), 0) * .3, c + Vector3(cos(q), sin(q), 0) * .3, .022, .022, m.darkened(.3), 5)
				p.palo(c, c + Vector3(cos(a), sin(a), 0) * .3, .012, .012, m, 4)
		for i in 5:
			p.bola(.15, Color("b79a68"), Vector3(-.34 + i * .17, .56 + (i % 2) * .05, (i % 3 - 1) * .09), Vector3(1, .8, 1))
		p.palo(Vector3(.45, .36, 0), Vector3(1.05, .3, 0), .025, .02, m, 5))


## Una fogata encendida, con su luz y su humo.
static func fuego(donde: Node, fx: Node, p: Vector3, alto := 1.0) -> void:
	var l := Figuras.Pieza.new()
	for k in 5:
		var a := k * TAU / 5
		l.palo(Vector3(cos(a), .02, sin(a)) * .17, Vector3(0, .16, 0), .025, .018, Figuras.MADERA.darkened(.4), 5)
	var m := MeshInstance3D.new()
	m.mesh = l.malla()
	m.material_override = Figuras.material()
	donde.add_child(m)
	m.position = p
	for x: Array in [[.62, .78, 0.0], [.42, .5, .37]]:
		var f := llama(x[0] * alto, x[1] * alto, x[2])
		donde.add_child(f)
		f.position = p + Vector3(0, x[1] * alto * .42, 0)
	var luz := OmniLight3D.new()
	luz.light_color = Color("ff9a45")
	luz.light_energy = 2.5
	luz.omni_range = 2.2
	donde.add_child(luz)
	luz.position = p + Vector3(0, .4 * alto, 0)
	var w := luz.create_tween().set_loops()
	for k: float in [2.9, 2.1, 3.1, 2.4]:
		w.tween_property(luz, "light_energy", k, .11)
	fx.nube(p + Vector3(0, .4, 0), 8, Color("8d867c"), .3, 4.0, Vector3(0, .8, 0), 14, .35)
