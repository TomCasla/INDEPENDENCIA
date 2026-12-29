extends Node3D
## La estética realista de las batallas en calidad Alta (Opciones.rico): cerros de verdad al fondo con bruma, pasto seco, luz baja y cálida.
## Las alturas y las texturas las arma herramientas/armar_realista.py. Lo de la tropa está en cuerpos.gd (rico).

const Reglas := preload("res://scripts/reglas.gd")
const Clima := preload("res://scripts/clima.gd")
const Naturaleza := preload("res://scripts/naturaleza.gd")
const TEX := "res://imagenes/terreno/"
const LEJOS := 330.0
const LADO := 680.0  # cuánto miden los cerros en el juego: unos 45 km de verdad
const PUNTOS := 640

## Colores más secos que los de siempre (escenario.gd, PAISAJES). monte: cuánta mata hay en los cerros. franjas: vetas de color.
const PAISAJES := {
	"valle": {pasto1 = Color(.135, .125, .055), pasto2 = Color(.225, .19, .095), tierra = Color(.205, .155, .095), seco = .6, piedra = Color(.23, .185, .14), monte = .19, franjas = .12, cerros = "valle", alto = 2.0},
	"lomas": {pasto1 = Color(.17, .145, .06), pasto2 = Color(.28, .22, .10), tierra = Color(.24, .175, .10), seco = .8, piedra = Color(.25, .20, .15), monte = .02, franjas = .15, cerros = "valle", alto = 1.1},
	"quebrada": {pasto1 = Color(.20, .135, .08), pasto2 = Color(.27, .19, .115), tierra = Color(.235, .14, .09), seco = .9, piedra = Color(.29, .165, .11), pasto = .5, monte = -.10, franjas = .8, cerros = "quebrada", alto = 2.0},
	"monte": {pasto1 = Color(.085, .09, .035), pasto2 = Color(.16, .15, .06), tierra = Color(.15, .11, .06), monte = .2, franjas = .0, cerros = "valle", alto = .8},
	"salina": {pasto1 = Color(.40, .385, .35), pasto2 = Color(.50, .485, .45), monte = -.2, franjas = .4, cerros = "quebrada", alto = 1.0},
	"bañado": {pasto1 = Color(.10, .115, .045), pasto2 = Color(.18, .17, .07), monte = .1, franjas = .0, cerros = "valle", alto = .3},
	"llano": {pasto1 = Color(.20, .165, .075), pasto2 = Color(.31, .245, .12), monte = .0, franjas = .0, cerros = "valle", alto = .25},
}
## La luz a cada hora: el sol siempre bajo. fuerza y cielo ya van con el revelado ACES.
const HORAS := {
	"noche": {sol = Vector3(-40, -60, 0), luz = Color("93b2ff"), fuerza = 2.8, arriba = Color("22334f"), horizonte = Color("3c4f70"), ambiente = 2.2, tono = Color("2a3850")},
	"valle": {sol = Vector3(-30, -56, 0), luz = Color("ffd3a0"), fuerza = 2.5, arriba = Color("5f7f9f"), horizonte = Color("cbbfa8"), ambiente = .62, tono = Color("f6e6cf")},
	"mañana": {sol = Vector3(-24, 52, 0), luz = Color("ffd9b0"), fuerza = 2.3, arriba = Color("6d8aa6"), horizonte = Color("cfc6b6"), ambiente = .62, tono = Color("f8e8d2")},
	"mediodía": {sol = Vector3(-46, -34, 0), luz = Color("ffe9cb"), fuerza = 2.5, arriba = Color("55799f"), horizonte = Color("bfc3bf"), ambiente = .62, tono = Color("f4ece0")},
	"tarde": {sol = Vector3(-19, -62, 0), luz = Color("ffb877"), fuerza = 2.6, arriba = Color("5c6b88"), horizonte = Color("d3ab82"), ambiente = .55, tono = Color("f7dcc0")},
}
## El cielo es una foto; se gira para que el sol quede donde está la luz. sol_en: en qué parte de la foto está.
const CIELOS := {"valle": ["cielo-dia", .632, -1.0], "mañana": ["cielo-dia", .632, -1.0], "mediodía": ["cielo-dia", .632, -1.0], "tarde": ["cielo-tarde", .603, 1.0], "noche": ["cielo-tarde", .603, 1.0]}
const CIELO_USA := "
uniform sampler2D foto : source_color, filter_linear, repeat_enable;
uniform float gira;
uniform float lado;  // -1 da vuelta la foto, para que las nubes queden del lado que se ve
uniform vec3 tono : source_color;
"
const CIELO_FOTO := "
	if (y > -0.02) {
		vec3 f = textureLod(foto, vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU * lado + gira, 1.0 - asin(clamp(y, 0.004, 0.999)) / (PI * 0.5)), 0.0).rgb;
		c = mix(f * tono * 1.35, horizonte, 0.6 * exp(-max(y, 0.0) * 11.0));
	}
"
const USA := "
uniform sampler2D cerros_n : repeat_disable, filter_linear_mipmap_anisotropic;
uniform float cerros_lado;
uniform float monte;
uniform float franjas;
"
const COLOR_LEJOS := "
	float af2 = smoothstep(16.0, 75.0, length(max(abs(p.xz) - medio, vec2(0.0))));
	vec4 ce = texture(cerros_n, p.xz / cerros_lado + 0.5);
	vec3 nc = vec3(ce.rg * 2.0 - 1.0, 0.0).xzy;
	nc.y = sqrt(max(0.02, 1.0 - dot(nc.xz, nc.xz)));
	{
		float e1 = texture(ruido, p.xz * 0.0071 + 0.2).r;
		float e2 = texture(ruido, p.xz * 0.031).r;
		float e3 = texture(ruido, p.xz * 0.17).r;
		float e4 = texture(ruido, p.xz * 0.55 + 0.7).r;
		float ladera = 1.0 - nc.y;
		float pelada = smoothstep(0.10, 0.34, ladera + (e2 - 0.5) * 0.22 + (e3 - 0.5) * 0.12);
		vec3 seca = mix(pasto2, tierra, smoothstep(0.35, 0.65, e2 * 0.6 + e3 * 0.4)) * (0.55 + 0.45 * e4);
		// Las vetas siguen la altura, algo torcidas
		float v = p.y * 0.42 + e1 * 5.0 + e2 * 1.2;
		vec3 veta = mix(vec3(0.27, 0.125, 0.085), vec3(0.33, 0.24, 0.155), 0.5 + 0.5 * sin(v));
		veta = mix(veta, vec3(0.20, 0.17, 0.155), smoothstep(0.55, 0.95, sin(v * 0.37 + 2.0)));
		vec3 rc = mix(piedra, veta, franjas) * mix(color(roca, p.xz * 0.12, 0.4), color(roca, vec2(p.x + p.z, p.y * 1.6) * 0.07, 0.4), 0.5);
		vec3 cf = mix(seca, rc, pelada * 0.85);
		// Matas: en las quebradas húmedas y abajo; arriba, peladas
		float m1 = e1 * 0.3 + e2 * 0.3 + e3 * 0.25 + e4 * 0.15 + (0.5 - ce.b) * 0.35 - max(p.y - 6.0, 0.0) * 0.006 + monte;
		float mata = smoothstep(0.50, 0.57, m1);
		cf = mix(cf, vec3(0.050, 0.055, 0.028) * (0.5 + 1.0 * e4), mata * 0.88);
		cf *= mix(0.30, 1.12, smoothstep(0.12, 0.85, ce.b)) * (0.72 + 0.5 * e3);
		cf *= 1.0 - 0.3 * mojado;
		float hay = nieve * smoothstep(0.30, 0.62, nc.y - 0.42 + (e2 - 0.5) * 0.35 + (e3 - 0.5) * 0.3) * (1.0 - 0.45 * mata);
		cf = mix(cf, vec3(0.47, 0.51, 0.575) * (0.62 + 0.4 * ce.b), hay);
		col = mix(col, cf, af2);
	}
"
const LUZ_LEJOS := "
	nn = normalize(mix(nn, normalize(nc * vec3(1.35, 1.0, 1.35) + (texture(roca_n, p.xz * 0.045).xzy * 2.0 - 1.0) * vec3(0.55, 0.0, -0.55) + (texture(roca_n, p.zx * 0.012).xzy * 2.0 - 1.0) * vec3(0.5, 0.0, -0.5)), af2));
"
const PASTO := "
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D hojas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform float nieve;
global uniform float mojado;
uniform sampler2D claros : hint_default_black, filter_nearest;  // por casilla: 1 si hay tropa o una marca
uniform vec2 tablero = vec2(1.0);
varying vec3 tinte;
void vertex() {
	vec2 en = MODEL_MATRIX[3].xz / tablero + 0.5;
	VERTEX *= 1.0 - 0.72 * (clamp(en, vec2(0.0), vec2(1.0)) == en ? textureLod(claros, en, 0.0).r : 0.0);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.6 + w.x * 0.8 + w.z * 0.6) + 0.4 * sin(TIME * 4.1 + w.x * 3.0);
	VERTEX.xz += vec2(0.13, 0.06) * s * VERTEX.y;
	VERTEX.y *= 1.0 - 0.35 * nieve;
	NORMAL = vec3(0.0, 1.0, 0.0);
	tinte = COLOR.rgb * (1.0 - 0.28 * mojado);
}
void fragment() {
	vec4 t = texture(hojas, UV);
	ALBEDO = mix(t.rgb * tinte, vec3(0.47, 0.51, 0.575), nieve * 0.6);
	ALPHA = t.a * 1.5;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 1.0;
	BACKLIGHT = t.rgb * tinte * 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}"

static var _pastos: Array[ShaderMaterial] = []
static var _alturas := {}
static var _shaders := {}
var esc: Node3D


## Cada shader se arma una sola vez: la placa tarda en prepararlos y se repiten de un campo a otro.
static func shader(codigo: String) -> Shader:
	if not _shaders.has(codigo):
		_shaders[codigo] = Shader.new()
		_shaders[codigo].code = codigo
	return _shaders[codigo]


static func paisaje() -> Dictionary:
	var p: Dictionary = load("res://scripts/escenario.gd").PAISAJES[Reglas.TERRENO].duplicate()
	p.merge(PAISAJES[Reglas.TERRENO], true)
	return p


static func suelo(codigo: String) -> String:
	return codigo.replace("//RICO_USA", USA).replace("//RICO_COLOR", COLOR_LEJOS).replace("//RICO_LUZ", LUZ_LEJOS)


static func preparar(m: ShaderMaterial, clima: String) -> void:
	var p := paisaje()
	m.set_shader_parameter("cerros_n", load(TEX + "cerros-%s-relieve.png" % p.cerros))
	m.set_shader_parameter("cerros_lado", LADO)
	m.set_shader_parameter("monte", p.monte)
	m.set_shader_parameter("franjas", p.franjas)
	m.set_shader_parameter("sombra_nubes", .3 if clima == "sol" else 0.0)


## La altura de los cerros en ese punto, sin contar el suelo cerca del campo.
static func cerro(x: float, z: float) -> float:
	var p: Dictionary = PAISAJES[Reglas.TERRENO]
	if not _alturas.has(p.cerros):
		var b := (load(TEX + "cerros-%s.png" % p.cerros) as Texture2D).get_image()
		b.convert(Image.FORMAT_RGB8)
		var d := b.get_data()
		var h := PackedFloat32Array()
		h.resize(PUNTOS * PUNTOS)
		for i in h.size():
			h[i] = (d[i * 3] * 256 + d[i * 3 + 1]) / 8.0 - 500
		_alturas[p.cerros] = h
	var h: PackedFloat32Array = _alturas[p.cerros]
	var u := clampf((x / LADO + .5) * PUNTOS - .5, 0, PUNTOS - 1.001)
	var v := clampf((z / LADO + .5) * PUNTOS - .5, 0, PUNTOS - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var q := j * PUNTOS + i
	return lerpf(lerpf(h[q], h[q + 1], u), lerpf(h[q + PUNTOS], h[q + PUNTOS + 1], u), v) * LADO / (PUNTOS * 70.0) * p.alto


func _init(escenario: Node3D) -> void:
	esc = escenario


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 17
	_luz()
	_pastos.clear()
	_pasto(r)
	_matas_lejos(r)
	_piedritas(r)


## Dónde se aplasta el pasto; es la misma textura que ralea los árboles.
func aplastar(claros: Texture2D) -> void:
	for m in _pastos:
		m.set_shader_parameter("claros", claros)
		m.set_shader_parameter("tablero", Vector2(Reglas.ANCHO, Reglas.ALTO))


func _luz() -> void:
	var u: Dictionary = HORAS[esc.hora].duplicate()
	var cl: Dictionary = Clima.CLIMAS[esc.clima]
	if cl:
		# Nublado: sol tapado, y la bruma y el horizonte se van al gris
		u.luz = (u.luz as Color).lerp(Color.WHITE, .5)
		u.fuerza *= cl.apaga
		u.horizonte = (u.horizonte as Color).lerp(cl.gris, .8)
		u.arriba = (u.arriba as Color).lerp(cl.gris, .6)
	for c in esc.get_children():
		if c is DirectionalLight3D:
			c.rotation_degrees = u.sol
			c.light_color = u.luz
			c.light_energy = u.fuerza
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			c.shadow_blur = 1.3
			c.directional_shadow_max_distance = 60
		elif c is WorldEnvironment:
			var e: Environment = c.environment
			var cielo: ShaderMaterial = e.sky.sky_material
			cielo.set_shader_parameter("arriba", u.arriba)
			cielo.set_shader_parameter("horizonte", u.horizonte)
			cielo.set_shader_parameter("suelo", (u.horizonte as Color).darkened(.5))
			var foto: Array = CIELOS[esc.hora]
			cielo.shader = shader(cielo.shader.code.replace("//RICO_CIELO", CIELO_USA).replace("//RICO_FOTO", CIELO_FOTO))
			cielo.set_shader_parameter("foto", load(TEX + foto[0] + ".webp"))
			var hacia := Basis.from_euler((u.sol as Vector3) * PI / 180).z
			cielo.set_shader_parameter("gira", foto[1] - atan2(hacia.x, -hacia.z) / TAU * foto[2])
			cielo.set_shader_parameter("lado", foto[2])
			cielo.set_shader_parameter("tono", u.tono)
			e.ambient_light_energy = u.ambiente * cl.get("ambiente", 1.0)
			e.tonemap_mode = Environment.TONE_MAPPER_ACES
			e.tonemap_exposure = .97
			e.tonemap_white = 6.0
			e.adjustment_contrast = 1.04
			e.adjustment_saturation = .82 * cl.get("satura", 1.0)
			# La bruma tapa los cerros de a poco, con el color del horizonte
			e.fog_light_color = (u.horizonte as Color).lerp(u.arriba, .35)
			e.fog_density = .0042 + cl.get("bruma", 0.0)
			e.fog_aerial_perspective = .25
			e.fog_sun_scatter = .18
			e.ssao_radius = .45
			e.ssao_intensity = 2.6
			e.ssao_light_affect = .25
			e.glow_intensity = .3
			e.glow_bloom = 0.0


## Mechones de tres planos cruzados. Hay ocho dibujos.
static func _mechon(k: int) -> ArrayMesh:
	var m := Naturaleza.Malla.new()
	for i in 3:
		var g := i * PI / 3 + k
		var d := Vector3(cos(g), 0, sin(g))
		var f := Vector3(-d.z, 0, d.x)
		var cual := (k + i * 3) % 8
		var o := Vector2(cual % 4, cual / 4)
		var q := m.v.size()
		for e: Vector2 in [Vector2(-.5, 0), Vector2(.5, 0), Vector2(.5, 1), Vector2(-.5, 1)]:
			m.v.append(d * e.x + f * (.42 * e.y * (1 if i % 2 else -1)) + Vector3(0, e.y, 0))
			m.n.append(f)
			m.c.append(Color.WHITE)
			m.u.append((o + Vector2(e.x + .5, 1 - e.y * .99)) / Vector2(4, 2))
		m.idx.append_array([q, q + 1, q + 2, q, q + 2, q + 3])
	var mat := ShaderMaterial.new()
	mat.shader = shader(PASTO)
	mat.set_shader_parameter("hojas", load(TEX + "pasto-seco.png"))
	_pastos.append(mat)
	var a := ArrayMesh.new()
	m.cerrar(a, mat)
	return a


func _pasto(r: RandomNumberGenerator) -> void:
	var p := paisaje()
	var ralo: float = p.get("pasto", 1.0)
	var alto: float = p.get("alto_pasto", 1.0)
	var manchas := FastNoiseLite.new()
	manchas.seed = 23
	manchas.frequency = .11
	var tinte: Color = (p.pasto2 as Color)
	tinte = Color(tinte.r / .235, tinte.g / .185, tinte.b / .085).lerp(Color.WHITE, .45)
	var m: Vector2 = esc.medio()
	# Cerca, bajo y tupido; afuera, matas más grandes y separadas
	for t: Array in [[44000, 5.5, 7.0, .11, .21, 0], [15000, 34.0, 34.0, .2, .42, 1]]:
		for k in 2:
			var lugares: Array[Transform3D] = []
			var tonos := PackedColorArray()
			for i in int(t[0] * ralo / 2):
				var x := r.randf_range(-m.x - t[1], m.x + t[1])
				var z := r.randf_range(-m.y - t[2], m.y + t[2] * (.6 if t[5] else 1.0))
				var n: float = manchas.get_noise_2d(x, z) + .5 * manchas.get_noise_2d(x * 4, z * 4)
				if t[5] and absf(x) < m.x + 4.5 and absf(z) < m.y + 6 or not esc._crece(x, z):
					continue
				if n < r.randf_range(-.75, .02) - (.0 if ralo >= 1 else -.15):
					continue
				var e := r.randf_range(t[3], t[4]) * (.8 + .5 * clampf(n + .3, 0, 1)) * lerpf(1.0, alto, .45)
				lugares.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e * 1.25, e * r.randf_range(.55, .95) * lerpf(1.0, alto, .75), e * 1.25)), Vector3(x, esc.altura(x, z) - .008, z)))
				var luz := r.randf_range(.75, 1.15)
				var verde := clampf(-n * 1.3 + .15, 0, 1) * .5
				tonos.append(Color(tinte.r * (1 - .35 * verde), tinte.g, tinte.b * (1 - .1 * verde)) * luz)
			var nodo: MultiMeshInstance3D = esc._poner(_mechon(k * 3), lugares, tonos)
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Churquis y arbustos sueltos entre el campo y los cerros, en manchones.
func _matas_lejos(r: RandomNumberGenerator) -> void:
	var p := paisaje()
	var ruido := FastNoiseLite.new()
	ruido.seed = 9
	ruido.frequency = .03
	var arboles: Array[Transform3D] = []
	var matas: Array[Transform3D] = []
	var tonos := PackedColorArray()
	var tonos2 := PackedColorArray()
	for i in int(5200 * (1.0 + p.monte * 3) * p.get("arbolado", 1.0)):
		var g := r.randf() * TAU
		var d := 15.0 + pow(r.randf(), 1.4) * 115.0
		var x := cos(g) * d
		var z := sin(g) * d - 4
		if z > 8 and absf(x) < 14 or esc._mojado(x, z) or esc._en_casa(x, z, .5) or esc._en_senda(x, z):
			continue
		var n: float = ruido.get_noise_2d(x, z) + .35 * ruido.get_noise_2d(x * 5, z * 5) + p.monte
		if n < r.randf_range(-.02, .3):
			continue
		var y: float = esc.altura(x, z)
		if y > 5:
			continue  # más arriba las matas las pinta el suelo
		var luz := r.randf_range(.7, 1.05)
		var arbol := r.randf() < (.06 if p.cerros == "quebrada" else .42)
		var t := r.randf_range(.7, 1.45) if arbol else r.randf_range(1.0, 2.6)
		var b := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(t, t * r.randf_range(.75, 1.15), t)), Vector3(x, y - .06, z))
		(arboles if arbol else matas).append(b)
		(tonos if arbol else tonos2).append(Color(luz, luz, luz * .95))
	for x: Array in [[Naturaleza.arbol(3), arboles, tonos], [Naturaleza.mata(), matas, tonos2]]:
		if x[1]:
			esc._poner(x[0], x[1], x[2]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _piedritas(r: RandomNumberGenerator) -> void:
	var m: Vector2 = esc.medio()
	var c: Color = paisaje().get("piedra", Color(.30, .25, .19)).linear_to_srgb()
	for k in 3:
		var lugares: Array[Transform3D] = []
		var tonos := PackedColorArray()
		for i in 900:
			var x := r.randf_range(-m.x - 8, m.x + 8)
			var z := r.randf_range(-m.y - 10, m.y + 6)
			if not esc._crece(x, z):
				continue
			var e := .03 + .11 * pow(r.randf(), 5)
			lugares.append(Transform3D(Basis.from_euler(Vector3(r.randf() * .6, r.randf() * TAU, 0)).scaled(Vector3(e, e * .7, e)), Vector3(x, esc.altura(x, z), z)))
			tonos.append(c * r.randf_range(1.0, 1.7))
		esc._poner(Naturaleza.roca(k), lugares, tonos).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
