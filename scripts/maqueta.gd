extends Node3D
## La maqueta de la campaña: el terreno en 3D con sus pueblos, caminos, ríos, árboles, gente y animales.
## mapa.gd maneja la campaña y le dice a esto qué mostrar. Los puntos (Vector2) son píxeles de imagenes/mapa.jpg;
## acá adentro, una unidad son 10 de esos píxeles, unos 15 km. Las alturas salen de herramientas/dibujar_mapa.py.

const Campania := preload("res://scripts/campania.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")
const Poses := preload("res://scripts/poses.gd")
const Naturaleza := preload("res://scripts/naturaleza.gd")
const TEX := "res://imagenes/terreno/"

## Los mismos números que en dibujar_mapa.py.
const OESTE := -84.0
const NORTE := -9.0
const PPG := 68.0
const DETALLE := Vector4(-69.5, -18.4, -61.0, -28.6)  # oeste, norte, este, sur
const PASO := 8.0
const PASO_NORTE := 2.0
const E := .1  # unidades por píxel
const V := .00050  # unidades por metro de altura: unas 7 veces lo real, para que se note
const FOV := 28.0
const TAM := .78  # tamaño de los pueblos
const JINETE := .88  # el general, apenas más grande que su tropa
const SOLDADO := .68
const LEJOS := 1.2  # con menos zoom que esto se ve el mapa entero y los pueblos son puntos

const SUELO := "
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D alturas : filter_linear, repeat_disable;
uniform vec2 esquina;  // de la grilla, en unidades
uniform vec2 puntos;
uniform float paso;
uniform vec4 hueco = vec4(0.0);  // lo que tapa la otra malla
uniform sampler2D todo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detalle : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 tam_todo;
uniform vec4 caja;  // la del detalle: esquina y tamaño
uniform sampler2D bandos : filter_linear, repeat_disable;  // rojo: 0 patriota, 1 realista. Verde: si se juega
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D pasto : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tierra : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D roca : source_color, repeat_enable, filter_linear_mipmap;
uniform float cerca = 1.0;
varying vec3 p;
float alto(vec2 w) { return textureLod(alturas, ((w - esquina) / paso + 0.5) / puntos, 0.0).r; }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w.y = alto(w.xz);
	VERTEX.y = w.y;
	p = w;
}
void fragment() {
	if (p.x > hueco.x && p.x < hueco.z && p.z > hueco.y && p.z < hueco.w) discard;
	vec3 col = texture(todo, p.xz / tam_todo).rgb;
	vec2 u = (p.xz - caja.xy) / caja.zw;
	vec4 d = texture(detalle, u) * step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0);
	col = mix(col, d.rgb, d.a);
	float x = paso * 0.5;
	vec3 n = normalize(vec3(alto(p.xz - vec2(x, 0.0)) - alto(p.xz + vec2(x, 0.0)), 2.0 * x, alto(p.xz - vec2(0.0, x)) - alto(p.xz + vec2(0.0, x))));
	// De cerca, el grano del campo de batalla: pasto donde es verde, tierra donde no y roca en las laderas
	float verde = smoothstep(-0.01, 0.06, col.g - col.r * 0.92);
	vec3 g = mix(texture(tierra, p.xz * 0.55).rgb, texture(pasto, p.xz * 0.6).rgb, verde);
	g = mix(g, texture(roca, vec2(p.x + p.z * 0.3, p.z + p.y * 1.5) * 0.4).rgb, smoothstep(0.88, 0.7, n.y));
	float grano = dot(g, vec3(0.33)) * 3.0;
	float mancha = texture(ruido, p.xz * 0.13).r * 0.6 + texture(ruido, p.xz * 0.6).r * 0.4;
	float tierra_firme = smoothstep(0.004, 0.012, p.y);
	col *= mix(1.0, mix(0.72, 1.28, clamp(grano * 0.5, 0.0, 1.0)) * (0.8 + 0.4 * mancha), cerca * tierra_firme);
	// De quién es cada zona, con el frente marcado
	vec4 b = texture(bandos, u) * step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0);
	col = mix(col, col * mix(vec3(0.93, 1.0, 1.10), vec3(0.97, 0.82, 0.82), smoothstep(0.35, 0.65, b.r)), b.g * 0.75);
	float f = abs(b.r - 0.5) / max(fwidth(b.r), 1e-5);
	float corte = step(0.42, fract((p.x + p.z * 0.6) * 1.6));
	col = mix(col, vec3(0.42, 0.035, 0.02), smoothstep(2.4, 1.2, f) * corte * smoothstep(0.6, 0.95, b.g) * 0.75);
	ALBEDO = col * vec3(0.84, 0.85, 0.9);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}"
## Caminos y ríos: cintas apoyadas en el suelo. La normal guarda hacia dónde se ensanchan.
const CINTA := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float ancho = 0.1;
uniform vec3 borde : source_color = vec3(0.2, 0.12, 0.07);
uniform vec3 color : source_color = vec3(0.8, 0.65, 0.42);
uniform float brillo = 0.0;  // el camino que se está por elegir
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void vertex() {
	vec3 w = VERTEX + NORMAL * UV.x * ancho;
	vec4 v = MODELVIEW_MATRIX * vec4(w, 1.0);
	// Se acerca un pelo a la cámara, para que el suelo no la tape
	POSITION = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - 0.16 / max(-v.z, 1.0)), 1.0);
}
void fragment() {
	float x = abs(UV.x) + (texture(ruido, UV * vec2(0.1, 0.35)).r - 0.5) * 0.35;
	vec3 c = mix(color, borde, smoothstep(0.52, 0.74, x));
	c *= 0.86 + 0.28 * texture(ruido, UV * vec2(0.3, 0.9)).r;
	c *= 1.0 - 0.18 * smoothstep(0.1, 0.0, abs(abs(UV.x) - 0.28));  // las huellas de las carretas
	c = mix(c, vec3(1.0, 0.93, 0.68), brillo * (0.55 + 0.45 * smoothstep(0.35, 0.65, abs(fract(UV.y * 0.9 - TIME * 0.9) - 0.5) * 2.0)));
	ALBEDO = c;
	ALPHA = smoothstep(1.02, 0.84, x) * mix(0.85, 0.96, brillo);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * brillo * 0.35;
}"
const AGUA := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float ancho = 0.1;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void vertex() {
	vec3 w = VERTEX + NORMAL * UV.x * ancho;
	vec4 v = MODELVIEW_MATRIX * vec4(w, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - 0.3 / max(-v.z, 1.0)), 1.0);
}
void fragment() {
	float x = abs(UV.x) + (texture(ruido, UV * vec2(0.08, 0.22)).r - 0.5) * 0.5;
	float o = texture(ruido, vec2(UV.x * 0.22, UV.y * 0.32 - TIME * 0.11)).r * 0.6 + texture(ruido, vec2(UV.x * 0.4 + 0.3, UV.y * 0.75 - TIME * 0.2)).r * 0.4;
	vec3 c = mix(vec3(0.24, 0.38, 0.40), vec3(0.10, 0.29, 0.40), smoothstep(0.7, 0.1, x));
	c += vec3(0.42, 0.5, 0.5) * smoothstep(0.55, 0.68, o) * 0.55;
	ALBEDO = c;
	ALPHA = smoothstep(1.0, 0.8, x) * 0.92;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.25;
	SPECULAR = 0.4;
}"
const BANDERA := "
shader_type spatial;
render_mode cull_disabled;
uniform bool realista = false;
void vertex() {
	float a = UV.x * 6.5 - TIME * 4.2 + UV.y * 1.2 + MODEL_MATRIX[3].x * 3.0;
	VERTEX.z += sin(a) * 0.09 * UV.x;
	VERTEX.y += sin(a * 0.7 + 1.0) * 0.03 * UV.x - UV.x * UV.x * 0.05;
	NORMAL = normalize(vec3(-cos(a) * 0.55 * UV.x, 0.0, 1.0));
}
void fragment() {
	vec3 c;
	if (realista) {
		c = vec3(0.86, 0.80, 0.66);
		vec2 q = vec2((UV.x - 0.5) * 1.5, UV.y - 0.5);
		vec2 d = normalize(vec2(1.5, 1.0));
		for (int i = 0; i < 2; i++) {
			vec2 e = i == 0 ? d : vec2(d.x, -d.y);
			float l = dot(q, e), n = dot(q, vec2(-e.y, e.x));
			float ancho = 0.055 + 0.035 * step(0.6, fract(l * 7.0 + (n > 0.0 ? 0.0 : 0.5)));
			c = mix(c, vec3(0.52, 0.03, 0.02), step(abs(n), ancho) * step(abs(l), 0.78));
		}
	} else {
		c = abs(UV.y - 0.5) > 0.167 ? vec3(0.19, 0.46, 0.78) : vec3(0.92, 0.90, 0.84);
	}
	ALBEDO = c;
	EMISSION = c * 0.18;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}"
const ANILLO := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.95, 0.75);
uniform float fuerte = 1.0;
uniform float late = 0.0;
void vertex() {
	VERTEX *= 1.0 + late * 0.05 * sin(TIME * 3.5);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - 0.3 / max(-v.z, 1.0)), 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = color;
	ALPHA = (smoothstep(0.08, 0.03, abs(r - 0.9)) + 0.2 * smoothstep(0.9, 0.4, r)) * fuerte;
}"
const PISO := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform vec3 color : source_color;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec2 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - 0.06 / max(-v.z, 1.0)), 1.0);
}
void fragment() {
	float m = texture(ruido, w * 0.35).r;
	float r = length(UV - 0.5) * 2.0 + (m - 0.5) * 0.7;
	ALBEDO = color * (0.78 + 0.4 * texture(ruido, w * 1.3).r);
	ALPHA = smoothstep(0.95, 0.55, r) * 0.85;
}"
const HUMO := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled;
uniform sampler2D humo : source_color, filter_linear_mipmap;
varying float k;
varying flat float cual;
void vertex() {
	k = fract(TIME * 0.13 + INSTANCE_CUSTOM.x);
	cual = floor(INSTANCE_CUSTOM.y * 3.99);
	vec3 o = MODEL_MATRIX[3].xyz + vec3(k * k * 0.55 + 0.05 * sin(k * 9.0 + INSTANCE_CUSTOM.y * 20.0), k * 0.95, -k * 0.12);
	vec4 v = VIEW_MATRIX * vec4(o, 1.0);
	v.xy += VERTEX.xy * (0.10 + 0.34 * k);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec4 t = texture(humo, (UV + vec2(mod(cual, 2.0), floor(cual / 2.0))) * 0.5);
	ALBEDO = vec3(0.86, 0.84, 0.80);
	ALPHA = t.a * smoothstep(0.0, 0.12, k) * smoothstep(1.0, 0.45, k) * 0.5;
}"
## Vacas, llamas y mulas sueltas: caminan apenas, cada una a su ritmo.
const ANIMAL := "
shader_type spatial;
varying vec3 c;
void vertex() {
	float s = INSTANCE_CUSTOM.x * 40.0;
	float t = TIME * 0.12 + s;
	VERTEX.z += 0.22 * sin(t) / max(length(MODEL_MATRIX[2].xyz), 0.01) * 0.6;
	if (VERTEX.z > 0.36) VERTEX.y -= 0.16 * smoothstep(0.0, 0.5, sin(TIME * 0.35 + s * 1.7)) * smoothstep(0.36, 0.6, VERTEX.z);
	c = COLOR.rgb * (0.75 + 0.5 * fract(INSTANCE_CUSTOM.y * 7.0));
}
void fragment() {
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}"

## Los trajes de cada tipo de pueblo: paredes, techos y qué hay alrededor.
const ESTILOS := {
	"ciudad": {pared = ["efe5cf", "e8d8b8", "f3ecda"], techo = ["a9502f", "b55d38", "96472b"], piso = "b99f77"},
	"valle": {pared = ["ece0c6", "dfcca6", "efe5cf"], techo = ["a9502f", "b0603a", "a58a4c"], piso = "b49a6c"},
	"monte": {pared = ["d9c49c", "c9b084", "e6d8b8"], techo = ["a08a4b", "927b40", "a9502f"], piso = "a08a5c"},
	"quebrada": {pared = ["bf8f62", "b18055", "cda074"], techo = ["96683f", "8a5f3b", "a3764a"], piso = "c39a6c"},
	"capital": {pared = ["f0e6d2", "e5d3b3", "dcc4a0"], techo = ["a04a2c", "8e4128", "ad5533"], piso = "b0936e"},
}

static var _alto_n := PackedFloat32Array()
static var _alto_t := PackedFloat32Array()
static var _tam_n := Vector2i.ZERO
static var _tam_t := Vector2i.ZERO
static var _monte := PackedByteArray()  # del norte: cuánto verde hay
static var _ocupado := PackedByteArray()  # del norte: pueblos, caminos y ríos, donde no crece nada
static var _tex_n: ImageTexture
static var _tex_t: ImageTexture
static var _regiones: Image

var cam := Camera3D.new()
var zoom := 2.2
var _sol: DirectionalLight3D
var _ruido: NoiseTexture2D
var _suelos: Array[ShaderMaterial] = []
var _caminos: Array[ShaderMaterial] = []
var _rios: Array[ShaderMaterial] = []
var _rutas: Array[PackedVector2Array] = []
var _pueblos := {}  # lugar -> {nodo, bandera, anillo, cerco, jefe}
var _de_cerca: Node3D  # todo lo que se esconde al ver el mapa entero
var _plantas: Array[MultiMeshInstance3D] = []
var _vida: Node3D
var _viajeros := []  # carretas y arrieros: {nodo, ruta, t, va}
var _condores: Array[Node3D] = []
var _general: MeshInstance3D
var _estandarte: Node3D
var _columna: Array[MeshInstance3D] = []
var _huella: Array[Vector2] = []  # por dónde vino la tropa
var _tropa: Node3D
var _corrido := Vector2.ZERO
var _antes := Vector2.INF  # dónde estaba en el cuadro anterior
var _va := 0.0  # a qué velocidad anda
var _gira := 1.0  # cuánto gira cada figura en este cuadro
var _galopa := false
var _pasos := {"I": 0.0, "C": 0.0}  # cuántos pasos lleva la infantería y cuántos los caballos
var _partidas: Node3D
var _hechas := ""  # las partidas que están armadas
var _filas := ""
var _tira := 0.0
var _t := 0.0


# --- Dónde está cada cosa ---

static func _merc(lat: float) -> float:
	return rad_to_deg(asinh(tan(deg_to_rad(lat))))


## De longitud y latitud a píxeles del mapa.
static func punto(g: Vector2) -> Vector2:
	return Vector2(g.x - OESTE, _merc(NORTE) - _merc(g.y)) * PPG


static func _esquina_n() -> Vector2:
	return punto(Vector2(DETALLE.x, DETALLE.y))


## La altura del suelo en un píxel del mapa, en unidades.
static func alto(p: Vector2) -> float:
	var q := (p - _esquina_n()) / PASO_NORTE
	if q.x > 1 and q.y > 1 and q.x < _tam_n.x - 2 and q.y < _tam_n.y - 2:
		return _leer(_alto_n, _tam_n, q)
	return _leer(_alto_t, _tam_t, p / PASO)


static func _leer(a: PackedFloat32Array, t: Vector2i, q: Vector2) -> float:
	q = q.clamp(Vector2.ZERO, Vector2(t) - Vector2(1.01, 1.01))
	var i := int(q.x) + int(q.y) * t.x
	var fx := q.x - int(q.x)
	return lerpf(lerpf(a[i], a[i + 1], fx), lerpf(a[i + t.x], a[i + t.x + 1], fx), q.y - int(q.y))


static func en(p: Vector2, sube := 0.0) -> Vector3:
	return Vector3(p.x * E, alto(p) + sube, p.y * E)


static func radio(l: String) -> float:
	var d: Dictionary = Campania.LUGARES[l]
	return TAM * (15.0 if d.has("capital") else (13.0 if d.ciudad else (7.5 if d.has("aldea") else 9.0)))


func a_pantalla(p: Vector2, sube := 0.0) -> Vector2:
	var w := en(p, sube)
	if (w - cam.global_position).dot(-cam.global_basis.z) < cam.near:
		return Vector2(-99999, -99999)
	return cam.unproject_position(w)


## El punto del suelo que se ve en ese lugar de la pantalla.
func a_mapa(p: Vector2) -> Vector2:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	d.y = minf(d.y, -.05)
	# Baja por el rayo hasta tocar el suelo: así una sierra tapa lo que tiene atrás
	var t := (3.6 - o.y) / d.y
	var fin := -o.y / d.y
	var salto := (fin - t) / 40
	var w := o
	for i in 41:
		w = o + d * t
		if w.y <= alto(Vector2(w.x, w.z) / E):
			break
		t += salto
	return Vector2(w.x, w.z) / E


## Pone la cámara para que centro caiga en ese punto de la pantalla, con zoom píxeles por píxel del mapa.
func mirar(centro: Vector2, z: float, donde: Vector2, pantalla: Vector2) -> void:
	zoom = z
	var ppu := z / E
	var lejos := pantalla.y / 2 / tan(deg_to_rad(FOV / 2)) / ppu
	var cabeceo := inclinacion()
	var o := Vector3(centro.x * E, lerpf(1.2, alto(centro), clampf((z - 2) / 3, 0, .8)), centro.y * E)
	var b := Basis(Vector3.RIGHT, -cabeceo)
	var corre := (donde - pantalla / 2) / ppu
	cam.transform = Transform3D(b, o + b.z * lejos - b.x * corre.x + b.y * corre.y)
	cam.near = maxf(.1, lejos * .1)
	cam.far = lejos * 3 + 40
	_sol.directional_shadow_max_distance = lejos * 1.9
	var fino := maxf(.075, .22 / maxf(z, 1.0)) if z > LEJOS else .12 / z
	for m in _caminos:
		m.set_shader_parameter("ancho", fino * 1.25)
	for m in _rios:
		m.set_shader_parameter("ancho", fino * float(m.get_meta("ancho")))
	for m in _suelos:
		m.set_shader_parameter("cerca", smoothstep(.8, 3.0, z))
	_de_cerca.visible = z >= LEJOS


## Desde arriba al ver el mapa entero, más acostada cuanto más cerca.
func inclinacion() -> float:
	return deg_to_rad(lerpf(lerpf(88, 56, smoothstep(.6, 1.9, zoom)), 44, smoothstep(2.4, 7.0, zoom)))


# --- El terreno ---

static func _preparar(rutas: Array[PackedVector2Array], cauces: Array) -> void:
	if not _alto_n.is_empty():
		return
	var i := (load("res://imagenes/alturas.png") as Texture2D).get_image()
	_tam_t = i.get_size()
	_alto_t = _descifrar(i, PackedByteArray())
	i = (load("res://imagenes/alturas-norte.png") as Texture2D).get_image()
	_tam_n = i.get_size()
	_monte.resize(_tam_n.x * _tam_n.y)
	_ocupado.resize(_monte.size())
	_alto_n = _descifrar(i, _monte)
	_regiones = (load("res://imagenes/regiones.png") as Texture2D).get_image()
	var esq := _esquina_n()
	# En los bordes, el norte termina a la misma altura que el resto
	for y in _tam_n.y:
		for x in _tam_n.x:
			var b := mini(mini(x, _tam_n.x - 1 - x), mini(y, _tam_n.y - 1 - y))
			if b < 14:
				var j := y * _tam_n.x + x
				_alto_n[j] = lerpf(_leer(_alto_t, _tam_t, (esq + Vector2(x, y) * PASO_NORTE) / PASO), _alto_n[j], smoothstep(2, 14, b))
	# Los caminos van por un faldeo parejo y los pueblos, en un llano
	for r in rutas:
		var h: Array[float] = []
		for p in r:
			h.append(alto(p))
		for vez in 3:
			for k in range(1, h.size() - 1):
				h[k] = (h[k - 1] + h[k] * 2 + h[k + 1]) / 4
		for k in r.size():
			_aplanar(r[k], h[k], 2.0, 5.0, 1)
	for c: PackedVector2Array in cauces:
		for p in c:
			_aplanar(p, 0, 1.6, 1.6, 2)
	for l: String in Campania.LUGARES:
		var p := punto(Vector2(Campania.LUGARES[l].lon, Campania.LUGARES[l].lat))
		var suma := 0.0
		for k in 12:
			suma += alto(p + Vector2.from_angle(k * TAU / 12) * radio(l) * .6)
		_aplanar(p, suma / 12, radio(l) * 1.12, radio(l) * 1.9, 3)
	_tex_t = _a_textura(_alto_t, _tam_t)
	_tex_n = _a_textura(_alto_n, _tam_n)


static func _descifrar(i: Image, monte: PackedByteArray) -> PackedFloat32Array:
	i.convert(Image.FORMAT_RGB8)
	var b := i.get_data()
	var r := PackedFloat32Array()
	r.resize(b.size() / 3)
	for k in r.size():
		r[k] = maxf(0, b[k * 3] * 256 + b[k * 3 + 1] - 1000) * V
	if monte.size() == r.size():
		for k in r.size():
			monte[k] = b[k * 3 + 2]
	return r


static func _a_textura(a: PackedFloat32Array, t: Vector2i) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(t.x, t.y, false, Image.FORMAT_RF, a.to_byte_array()))


## Lleva el suelo a la altura h alrededor de un punto. clase 1 camino, 2 río (solo marca), 3 pueblo.
static func _aplanar(p: Vector2, h: float, r1: float, r2: float, clase: int) -> void:
	var q := (p - _esquina_n()) / PASO_NORTE
	var n := ceili(r2 / PASO_NORTE)
	for y in range(maxi(0, int(q.y) - n), mini(_tam_n.y, int(q.y) + n + 2)):
		for x in range(maxi(0, int(q.x) - n), mini(_tam_n.x, int(q.x) + n + 2)):
			var d := Vector2(x, y).distance_to(q) * PASO_NORTE
			if d > r2:
				continue
			var j := y * _tam_n.x + x
			if clase != 2:
				_alto_n[j] = lerpf(h, _alto_n[j], smoothstep(r1, r2, d) if r2 > r1 else 0.0)
			if d <= r1 * (1.15 if clase == 3 else 1.0) + 1:
				_ocupado[j] = clase


func _suelo() -> void:
	var tam := Vector2(_tam_n - Vector2i.ONE) * PASO_NORTE * E
	var esq := _esquina_n() * E
	for x: Array in [[_tex_t, _tam_t, PASO, Vector2.ZERO], [_tex_n, _tam_n, PASO_NORTE, esq]]:
		var m := PlaneMesh.new()
		var cel: Vector2i = x[1] - Vector2i.ONE
		m.size = Vector2(cel) * x[2] * E
		m.subdivide_width = cel.x - 1
		m.subdivide_depth = cel.y - 1
		var mat := _mat(SUELO)
		mat.set_shader_parameter("alturas", x[0])
		mat.set_shader_parameter("esquina", x[3])
		mat.set_shader_parameter("puntos", Vector2(x[1]))
		mat.set_shader_parameter("paso", x[2] * E)
		mat.set_shader_parameter("todo", preload("res://imagenes/mapa.jpg"))
		mat.set_shader_parameter("detalle", preload("res://imagenes/mapa-norte.webp"))
		mat.set_shader_parameter("tam_todo", Vector2(2040, 2270) * E)
		mat.set_shader_parameter("caja", Vector4(esq.x, esq.y, tam.x, tam.y))
		for t in ["pasto", "tierra", "roca"]:
			mat.set_shader_parameter(t, load(TEX + t + ".webp"))
		if x[2] == PASO:
			mat.set_shader_parameter("hueco", Vector4(esq.x + .1, esq.y + .1, esq.x + tam.x - .1, esq.y + tam.y - .1))
		_suelos.append(mat)
		var n := MeshInstance3D.new()
		n.mesh = m
		n.material_override = mat
		n.position = Vector3(x[3].x + m.size.x / 2, 0, x[3].y + m.size.y / 2)
		n.custom_aabb = AABB(Vector3(-m.size.x / 2, -.1, -m.size.y / 2), Vector3(m.size.x, 4, m.size.y))
		n.extra_cull_margin = 2
		add_child(n)


func _mat(codigo: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if not has_meta(codigo.md5_text().insert(0, "s")):
		var s := Shader.new()
		s.code = codigo
		set_meta(codigo.md5_text().insert(0, "s"), s)
	m.shader = get_meta(codigo.md5_text().insert(0, "s"))
	m.set_shader_parameter("ruido", _ruido)
	return m


## Una cinta por esos puntos, apoyada en el suelo.
func _cinta(r: PackedVector2Array, mat: ShaderMaterial) -> MeshInstance3D:
	var pts := PackedVector2Array()
	for i in r.size() - 1:
		var n := maxi(1, ceili(r[i].distance_to(r[i + 1]) / 1.0))
		for k in n:
			pts.append(r[i].lerp(r[i + 1], float(k) / n))
	pts.append(r[-1])
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	var largo := 0.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i:
			largo += pts[i].distance_to(pts[i - 1]) * E
		for s: float in [-1.0, 0.0, 1.0]:
			v.append(en(pts[i], .015))
			nor.append(Vector3(-d.y, 0, d.x))
			u.append(Vector2(s, largo))
		if i:
			var q := i * 3
			for k in 2:
				idx.append_array([q + k - 3, q + k - 2, q + k, q + k - 2, q + k + 1, q + k])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


# --- Armar todo ---

## rutas: los caminos de la campaña, en píxeles.
func armar(rutas: Array[PackedVector2Array]) -> void:
	_rutas = rutas
	_ruido = NoiseTexture2D.new()
	_ruido.seamless = true
	_ruido.generate_mipmaps = true
	_ruido.noise = FastNoiseLite.new()
	_ruido.noise.frequency = .02
	var cauces := []
	for r: Array in (load("res://imagenes/rios.json") as JSON).data:
		var c := PackedVector2Array()
		for g: Array in r.slice(1):
			c.append(punto(Vector2(g[0], g[1])))
		cauces.append(_suavizar(c))
	_preparar(rutas, cauces)
	_luz()
	_suelo()
	var datos: Array = (load("res://imagenes/rios.json") as JSON).data
	for i in cauces.size():
		var m := _mat(AGUA)
		m.set_meta("ancho", .75 + .16 * datos[i][0])
		m.render_priority = -2
		_rios.append(m)
		_cinta(cauces[i], m)
	for r in rutas:
		var m := _mat(CINTA)
		m.render_priority = -1
		_caminos.append(m)
		_cinta(r, m)
	_de_cerca = Node3D.new()
	add_child(_de_cerca)
	for l: String in Campania.LUGARES:
		_pueblo(l)
	_humos()
	_naturaleza()
	_animar_vida()
	_partidas = Node3D.new()
	_de_cerca.add_child(_partidas)
	_tropa = Node3D.new()
	add_child(_tropa)
	_general = _figura("C", 0, JINETE, 4)
	_general.reparent(_tropa)
	_estandarte = _asta(false, 1.55, .5)
	_tropa.add_child(_estandarte)
	add_child(cam)
	cam.fov = FOV


## Redondea las esquinas de una línea.
static func _suavizar(c: PackedVector2Array) -> PackedVector2Array:
	for vez in 2:
		var r := PackedVector2Array([c[0]])
		for i in c.size() - 1:
			r.append(c[i].lerp(c[i + 1], .25))
			r.append(c[i].lerp(c[i + 1], .75))
		r.append(c[-1])
		c = r
	return c


func _luz() -> void:
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-44, -58, 0)  # del suroeste, como la sombra pintada en el mapa: así se ve la cara de las casas
	_sol.light_color = Color("fff0d6")
	_sol.light_energy = .88
	_sol.shadow_enabled = true
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sol.shadow_blur = 1.2
	_sol.shadow_bias = .04
	add_child(_sol)
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color("1c1712")
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color("dfe6f0")
	a.ambient_light_energy = .42
	a.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	a.adjustment_enabled = true
	a.adjustment_saturation = 1.0
	var w := WorldEnvironment.new()
	w.environment = a
	add_child(w)


## Menos sombras, plantas y animales para las computadoras que lo necesiten.
func detallar(todo: bool) -> void:
	_sol.shadow_enabled = todo
	_sol.light_energy = .88 if todo else 1.45  # sin sombras, la misma luz sale más apagada
	for m in _plantas:
		m.multimesh.visible_instance_count = -1 if todo else m.multimesh.instance_count / 3
	_vida.visible = todo


# --- Los pueblos ---

static func _color(l: Array, r: RandomNumberGenerator) -> Color:
	var c := Color(l[r.randi() % l.size()] as String)
	return c.darkened(r.randf() * .12)


## Casa con techo a dos aguas (o de barro, plano, en la Quebrada). c es el medio de la base; w ancho, l largo, h pared.
static func _casa(p: Figuras.Pieza, c: Vector3, giro: float, w: float, l: float, h: float, pared: Color, techo: Color, plano: bool) -> void:
	p.base = Transform3D(Basis(Vector3.UP, giro), c)
	p.caja(w, h + .1, l, pared, Vector3(0, h / 2 - .05, 0))
	if plano:
		p.caja(w * 1.08, .025, l * 1.06, techo, Vector3(0, h + .01, 0), Vector3(.05, 0, 0))
	else:
		var m := PrismMesh.new()
		m.size = Vector3(w * 1.2, h * .55, l * 1.08)
		p.sumar(m, Transform3D(Basis.IDENTITY, Vector3(0, h * 1.26, 0)), techo)
	var oscuro := Color("3a2416")
	for s: float in [-1.0, 1.0]:
		p.caja(.01, h * .62, .05, oscuro, Vector3(s * w * .5, h * .31, l * .08))
		p.caja(.01, h * .3, .035, oscuro, Vector3(s * w * .5, h * .55, -l * .25))
	p.base = Transform3D.IDENTITY


## Iglesia mirando a la cámara. torres: una o dos. k: tamaño.
static func _iglesia(p: Figuras.Pieza, c: Vector3, k: float, torres: int, pared: Color, techo: Color) -> void:
	p.base = Transform3D(Basis.from_scale(Vector3.ONE * k), c)
	p.caja(.34, .42, .8, pared, Vector3(0, .16, -.35))
	var m := PrismMesh.new()
	m.size = Vector3(.4, .17, .84)
	p.sumar(m, Transform3D(Basis.IDENTITY, Vector3(0, .455, -.35)), techo)
	p.caja(.36, .5, .05, pared.lightened(.1), Vector3(0, .24, .06))
	p.caja(.11, .2, .02, Color("4b2d1a"), Vector3(0, .1, .09))
	p.palo(Vector3(0, .36, .08), Vector3(0, .36, .1), .04, .04, Color("33241a"), 8)
	if torres == 2:
		p.bola(.15, techo, Vector3(0, .5, -.62), Vector3(1, .8, 1), 10)
	for x: float in ([-.25, .25] if torres == 2 else [-.25]):
		p.caja(.15, .72, .15, pared.lightened(.06), Vector3(x, .31, 0))
		p.caja(.18, .025, .18, pared.darkened(.18), Vector3(x, .67, 0))
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.caja(.035, .14, .035, pared, Vector3(x + e.x * .055, .75, e.y * .055))
		p.bola(.04, Color("8f6b2c"), Vector3(x, .74, 0), Vector3.ONE, 6)
		p.caja(.17, .02, .17, pared.darkened(.18), Vector3(x, .83, 0))
		p.bola(.08, techo, Vector3(x, .84, 0), Vector3(1, 1.25, 1), 9)
		p.palo(Vector3(x, .92, 0), Vector3(x, 1.08, 0), .01, .01, Color("1d1a1c"), 4)
		p.caja(.07, .014, .014, Color("1d1a1c"), Vector3(x, 1.03, 0))
	p.base = Transform3D.IDENTITY


## Las casas de un lugar en una sola malla. Devuelve también dónde hay cocinas prendidas.
static func _malla(l: String) -> Array:
	var d: Dictionary = Campania.LUGARES[l]
	var e: Dictionary = ESTILOS[d.tablero]
	var r := RandomNumberGenerator.new()
	r.seed = hash(l)
	var fogones: Array[Vector3] = []
	var quebrada: bool = d.tablero == "quebrada"
	var malla := Figuras.pedir("lugar-" + l, func(p: Figuras.Pieza):
		var grande: bool = d.ciudad
		var paso := .37 if grande else .34
		var n := 3 if d.has("capital") or d.voluntarios >= 100 else (2 if grande else 1)
		var blanco := Color("f4ecd9") if not quebrada or grande else Color("ead9b8")
		var teja := Color("a9502f") if not quebrada else Color("94603b")
		_iglesia(p, Vector3(0, 0, -.14 if grande else -.1), .86 if n == 3 else (.74 if grande else (.52 if d.has("aldea") else .6)), 2 if n >= 3 else 1, blanco, teja)
		# Manzanas alrededor de la plaza, que queda adelante de la iglesia
		for fila in range(-n, n + 1):
			for col in range(-n, n + 1):
				if absi(col) <= (1 if grande else 0) and fila <= 0 and fila >= (-2 if grande else -1) or (col == 0 and fila == 1 and grande):
					continue
				var lejos := Vector2(col, fila).length() / n
				if (lejos > 1.25 and n > 1) or r.randf() < (lejos - .7) * .5 * int(n > 1) or (d.has("aldea") and r.randf() < .15):
					continue
				var c := Vector3(col * paso * 1.12 + r.randf_range(-.03, .03), 0, fila * paso + r.randf_range(-.03, .03))
				var w := r.randf_range(.19, .23)
				var largo := r.randf_range(.26, .33)
				var h := r.randf_range(.15, .18) * (1.25 if grande and r.randf() < .3 else 1.0)
				_casa(p, c, (PI / 2 if r.randf() < .5 else 0.0) + r.randf_range(-.08, .08), w, largo, h, _color(e.pared, r), _color(e.techo, r), quebrada and r.randf() < .75)
				if r.randf() < .3:
					# Una pieza más o un patio con tapia
					p.caja(.12, .06, .1, _color(e.pared, r).darkened(.1), c + Vector3(.14, .02, .1))
		if grande:
			# El aljibe de la plaza
			p.palo(Vector3(0, -.02, .42), Vector3(0, .07, .42), .05, .05, Color("cfc0a0"), 9)
			for x: float in [-.05, .05]:
				p.palo(Vector3(x, .05, .42), Vector3(x, .17, .42), .008, .008, Color("4b2d1a"), 4)
			p.palo(Vector3(-.06, .17, .42), Vector3(.06, .17, .42), .008, .008, Color("4b2d1a"), 4)
		else:
			# Corral
			for i in 14:
				var a := i * TAU / 14
				var c := Vector3(.52 * -float(d.lado), 0, .34) + Vector3(cos(a), 0, sin(a)) * .15
				p.palo(c, c + Vector3(0, .08, 0), .012, .01, Color("6b4a2c"), 4)
		# Sembrados: caña en el monte, trigo y viñas en los valles
		if d.tablero in ["monte", "valle"]:
			for q in 2:
				var o := Vector3((n * paso + .42) * (1 if q else -1), 0, .12 + .3 * q)
				var verde := Color("71823c") if d.tablero == "monte" else ([Color("a8964a"), Color("64743a")][q] as Color)
				for i in 6:
					p.caja(.4, .07 if d.tablero == "monte" else .045, .03, verde.darkened(.12 * (i % 2)), o + Vector3(0, .01, i * .06 - .15))
		if d.has("capital"):
			_cerro_rico(p, Vector3(.55, 0, -2.05)))
	for i in (4 if d.ciudad else 2):
		fogones.append(Vector3(r.randf_range(-.75, .75) * radio(l) * .07, .2, r.randf_range(-.2, .8) * radio(l) * .06))
	return [malla, fogones]


static func _cerro_rico(p: Figuras.Pieza, c: Vector3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1545
	var antes := []
	for j in 7:
		var k := j / 6.0
		var fila := []
		for i in 18:
			var a := i * TAU / 18
			fila.append(c + Vector3(cos(a), 0, sin(a)) * (1.25 * pow(1 - k, 1.1) + .05) * r.randf_range(.88, 1.1) + Vector3(0, 2.0 * k - (.4 if j else 1.6), 0))
		if j:
			for i in 18:
				var i2 := (i + 1) % 18
				var tono := Color("9c5a3c").lerp(Color("c08a5e"), r.randf() * .7).lerp(Color("7d4a3a"), k * .4).srgb_to_linear()
				for t: Array in [[antes[i], fila[i], antes[i2]], [antes[i2], fila[i], fila[i2]]]:
					var nor: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
					if nor.y < 0:
						nor = -nor
					for v: Vector3 in t:
						p.idx.append(p.v.size())
						p.v.append(v); p.n.append(nor); p.c.append(tono)
		antes = fila


func _pueblo(l: String) -> void:
	var d: Dictionary = Campania.LUGARES[l]
	var p := punto(Vector2(d.lon, d.lat))
	var r := radio(l) * E
	var n := Node3D.new()
	n.position = en(p)
	_de_cerca.add_child(n)
	var piso := _plano(r * 2.5, _mat(PISO))
	(piso.material_override as ShaderMaterial).set_shader_parameter("color", Color(ESTILOS[d.tablero].piso as String))
	piso.position.y = .01
	n.add_child(piso)
	var anillo := _plano(r * 2.75, _mat(ANILLO))
	anillo.position.y = .02
	(anillo.material_override as ShaderMaterial).render_priority = 1
	n.add_child(anillo)
	var x := _malla(l)
	var casas := MeshInstance3D.new()
	casas.mesh = x[0]
	casas.scale = Vector3(TAM, .95, TAM)  # casi tan altas como antes, para que se vean de lejos
	n.add_child(casas)
	_pueblos[l] = {nodo = n, anillo = anillo, bandera = null, bando = -1, cerco = null, jefe = null, fogones = x[1]}


func _plano(lado: float, mat: ShaderMaterial) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.size = Vector2.ONE * lado
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Un asta con su bandera.
func _asta(realista: bool, alto_ := 1.5, largo := .72) -> Node3D:
	var n := Node3D.new()
	var palo := MeshInstance3D.new()
	palo.mesh = Figuras.pedir("asta", func(p: Figuras.Pieza):
		p.palo(Vector3.ZERO, Vector3.UP, .016, .012, Color("5a3a20"), 6)
		p.bola(.026, Color("d9ae4a"), Vector3.UP, Vector3.ONE, 7))
	palo.scale = Vector3(1, alto_, 1)
	n.add_child(palo)
	var clave := "bandera%d" % int(realista)
	if not has_meta(clave):
		var mat := _mat(BANDERA)
		mat.set_shader_parameter("realista", realista)
		set_meta(clave, mat)
	var m := PlaneMesh.new()
	m.orientation = PlaneMesh.FACE_Z
	m.size = Vector2(largo, largo / 1.5)
	m.subdivide_width = 10
	m.subdivide_depth = 2
	m.center_offset = Vector3(largo / 2, 0, 0)
	var tela := MeshInstance3D.new()
	tela.mesh = m
	tela.material_override = get_meta(clave)
	tela.position.y = alto_ - largo / 3 - .03
	n.add_child(tela)
	return n


func _figura(tipo: String, bando: int, tam: float, pelaje := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	Cuerpos.vestir(m, tipo, bando, pelaje)
	m.scale = Vector3.ONE * tam
	add_child(m)
	return m


static func _carpa() -> ArrayMesh:
	return Figuras.pedir("carpa", func(p: Figuras.Pieza):
		var m := PrismMesh.new()
		m.size = Vector3(.26, .22, .34)
		p.sumar(m, Transform3D(Basis.IDENTITY, Vector3(0, .1, 0)), Color("e9dfc6"))
		m = PrismMesh.new()
		m.size = Vector3(.1, .15, .345)
		p.sumar(m, Transform3D(Basis.IDENTITY, Vector3(0, .066, 0)), Color("5a4630")))


func _campamento(bando: int, cuantas: int, r: float, padre: Node3D) -> Node3D:
	var n := Node3D.new()
	padre.add_child(n)
	for i in cuantas:
		var a := i * TAU / cuantas + .35
		var c := MeshInstance3D.new()
		c.mesh = _carpa()
		c.position = Vector3(cos(a) * r, 0, sin(a) * r)
		c.rotation.y = -a + PI / 2
		n.add_child(c)
		if i % 2 == 0:
			var f := _figura(["I", "F"][i / 2 % 2], bando, .62)
			f.reparent(n, false)
			f.position = Vector3(cos(a + .25) * r * .9, 0, sin(a + .25) * r * .9)
			f.rotation.y = PI / 2 - a + (PI if cuantas > 3 else 0.0)
			Cuerpos.detallar(f, false)
			Cuerpos.posar(f, "firme")
	return n


## Pone al día las banderas, los anillos, los sitios y las partidas. lugar: donde está la tropa; "" si anda de viaje.
func actualizar(lugar: String) -> void:
	var vecinos := {}
	if lugar:
		for s: Array in Campania.caminos_de(lugar):
			vecinos[s[1]] = true
	var cambio := false
	var sedes := {}
	for k: String in Campania.LUGARES:
		if Campania.LUGARES[k].has("jefe"):
			sedes[Campania.sede(Campania.LUGARES[k].jefe)] = true
	for l: String in _pueblos:
		var x: Dictionary = _pueblos[l]
		var bando := 0 if Campania.propia(l) else 1
		var lado: int = Campania.LUGARES[l].lado
		var r := radio(l) * E
		if x.bando != bando:
			cambio = true
			x.bando = bando
			if x.bandera:
				x.bandera.queue_free()
			var ciudad: bool = Campania.LUGARES[l].ciudad
			x.bandera = _asta(bando == 1, 1.4 if ciudad else 1.0, .66 if ciudad else .48)
			x.bandera.position = Vector3(r * .62, 0, r * .3) if ciudad else Vector3(r * .55, 0, r * .1)
			x.nodo.add_child(x.bandera)
		var aca := l == lugar
		x.anillo.visible = aca or vecinos.has(l)
		var m: ShaderMaterial = x.anillo.material_override
		m.set_shader_parameter("color", Color("ffe680") if aca else (Color("fff0c4") if bando == 0 else Color("ff8a70")))
		m.set_shader_parameter("late", 0.0 if aca else 1.0)
		var sitiado: bool = not Campania.sitio_en(l).is_empty()
		if sitiado and x.cerco == null:
			x.cerco = _campamento(1, 8, r * 1.3, x.nodo)
			var b := _asta(true, 1.1, .5)
			b.position = Vector3(-r * 1.25, 0, r * .3)
			x.cerco.add_child(b)
		elif not sitiado and x.cerco:
			x.cerco.queue_free()
			x.cerco = null
		# El general acampa a un costado de su base
		var hay: bool = sedes.has(l) and bando == 0
		if hay and x.jefe == null:
			x.jefe = _campamento(0, 3, .32, x.nodo)
			x.jefe.position = Vector3(r * 1.15 * lado, 0, -r * .75)
			x.jefe.position.y = alto(punto(Vector2(Campania.LUGARES[l].lon, Campania.LUGARES[l].lat)) + Vector2(x.jefe.position.x, x.jefe.position.z) / E) - x.nodo.position.y
			var f := _figura("J", 0, .7)
			f.reparent(x.jefe, false)
			f.position = Vector3(0, 0, .1)
			Cuerpos.posar(f, "firme")
		elif not hay and x.jefe:
			x.jefe.queue_free()
			x.jefe = null
	if cambio:
		_teñir()
	var firma := str(Campania.e.partidas.map(func(p): return [p.camino, p.clase]))
	if firma != _hechas:
		_hechas = firma
		for h in _partidas.get_children():
			h.queue_free()
		for p: Dictionary in Campania.e.partidas:
			_partida(p)
	_formar()


func _partida(d: Dictionary) -> void:
	var r := _rutas[d.camino]
	var i := r.size() / 2
	var n := Node3D.new()
	n.position = en(sobre(r, .5))
	n.name = "Partida_%d" % d.camino
	var dir := (r[i + 1] - r[i - 1]).normalized()
	_partidas.add_child(n)
	var bando := 2 if d.clase == "bandidos" else 1
	for k in 3:
		var f := _figura("C" if k == 0 and bando == 2 else ["I", "F", "I"][k], bando, .7, 3)
		f.reparent(n, false)
		var a := Vector2(-dir.y, dir.x) * (k - 1) * 2.8 + dir * absf(k - 1) * -2.2
		f.position = Vector3(a.x * E, alto(sobre(r, .5) + a) - n.position.y, a.y * E)
		f.rotation.y = PI * .06 * (k - 1)
		f.set_meta("fase", k * .31)
	if bando == 1:
		var b := _asta(true, 1.05, .42)
		b.position = Vector3(-.12, 0, -.12)
		n.add_child(b)


## Un punto de la ruta, con t de 0 a 1.
static func sobre(r: PackedVector2Array, t: float) -> Vector2:
	var total := 0.0
	for i in r.size() - 1:
		total += r[i].distance_to(r[i + 1])
	var falta := clampf(t, 0, 1) * total
	for i in r.size() - 1:
		var d := r[i].distance_to(r[i + 1])
		if falta <= d:
			return r[i].lerp(r[i + 1], falta / maxf(d, .0001))
		falta -= d
	return r[-1]


## Resalta los caminos que salen de donde está la tropa y, más, el que está por elegir.
func marcar_caminos(lugar: String, elegido: String) -> void:
	for i in _caminos.size():
		var c: Dictionary = Campania.CAMINOS[i]
		var sale: bool = lugar != "" and lugar in [c.a, c.b]
		_caminos[i].set_shader_parameter("color", Color("f6e2ae") if sale else Color("c9a26c"))
		_caminos[i].set_shader_parameter("brillo", 1.0 if sale and elegido != "" and elegido in [c.a, c.b] else 0.0)


## El color de cada zona según de quién es el pueblo más cercano.
func _teñir() -> void:
	const N := Vector2i(72, 92)
	var esq := _esquina_n()
	var tam := Vector2(_tam_n - Vector2i.ONE) * PASO_NORTE
	var pts := [[], []]
	for l: String in Campania.LUGARES:
		pts[0 if Campania.propia(l) else 1].append(punto(Vector2(Campania.LUGARES[l].lon, Campania.LUGARES[l].lat)))
	var b := PackedByteArray()
	b.resize(N.x * N.y * 2)
	for y in N.y:
		for x in N.x:
			var p := esq + (Vector2(x, y) + Vector2(.5, .5)) / Vector2(N) * tam
			var d := [900.0, 900.0]
			for k in 2:
				for q: Vector2 in pts[k]:
					d[k] = minf(d[k], p.distance_to(q))
			var i := (y * N.x + x) * 2
			b[i] = int(clampf(.5 + (d[0] - d[1]) / 90, 0, 1) * 255)
			b[i + 1] = 255 if _se_juega(p) else 0
	var t := ImageTexture.create_from_image(Image.create_from_data(N.x, N.y, false, Image.FORMAT_RG8, b))
	for m in _suelos:
		m.set_shader_parameter("bandos", t)


static func _se_juega(p: Vector2) -> bool:
	var q := Vector2i(p / 4)
	return Rect2i(Vector2i.ZERO, _regiones.get_size()).has_point(q) and roundi(_regiones.get_pixelv(q).r8) in [1, 7]


# --- Árboles, animales y gente ---

func _multi(malla: Mesh, lugares: Array[Transform3D], colores := PackedColorArray(), datos := PackedColorArray(), mat: Material = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colores.is_empty()
	mm.use_custom_data = not datos.is_empty()
	mm.mesh = malla
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
		if colores:
			mm.set_instance_color(i, colores[i])
		if datos:
			mm.set_instance_custom_data(i, datos[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	if mat:
		n.material_override = mat
	return n


static func _celda(p: Vector2) -> int:
	var q := Vector2i(((p - _esquina_n()) / PASO_NORTE).round())
	return q.y * _tam_n.x + q.x if Rect2i(Vector2i.ZERO, _tam_n).has_point(q) else -1


func _naturaleza() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1816
	var tam := Vector2(_tam_n) * PASO_NORTE
	var esq := _esquina_n()
	var grupos := {}  # malla -> lugares
	var colores := {}
	var poner := func(m: Mesh, p: Vector2, k: float, tinte: float):
		if not grupos.has(m):
			grupos[m] = [] as Array[Transform3D]
			colores[m] = PackedColorArray()
		grupos[m].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * k), en(p, -.02)))
		tinte *= 1.35
		colores[m].append(Color(tinte * r.randf_range(.85, 1.1), tinte, tinte * .9))
	var manchas := FastNoiseLite.new()
	manchas.seed = 7
	manchas.frequency = .03
	for i in 15000:
		var p := esq + Vector2(r.randf(), r.randf()) * tam
		var c := _celda(p)
		if c < 0 or _ocupado[c] or not _se_juega(p):
			continue
		var verde := _monte[c] / 255.0
		var h := _alto_n[c] / V
		var mancha := manchas.get_noise_2dv(p)
		if verde > .5 and h < 2300:
			# La yunga es tupida; el llano tiene montes sueltos
			var tupido := smoothstep(450, 800, h) * .75 + .16 + mancha * .9
			if r.randf() < tupido:
				poner.call(Naturaleza.arbol(3), p, r.randf_range(.42, .66), r.randf_range(.75, 1.1))
		elif h > 1500 and h < 3700 and verde < .5 and p.x > punto(Vector2(-66.4, -20)).x and p.x < punto(Vector2(-64.9, -20)).x:
			if r.randf() < .3 + mancha:
				poner.call(Naturaleza.cardon(r.randi() % 3), p, r.randf_range(.24, .38), 1.0)
		elif r.randf() < .1:
			poner.call(Naturaleza.roca(r.randi() % 3), p, r.randf_range(.12, .3), 1.0)
	# Y siempre algo cerca de cada pueblo
	for l: String in Campania.LUGARES:
		var d: Dictionary = Campania.LUGARES[l]
		var o := punto(Vector2(d.lon, d.lat))
		for i in 26:
			var p := o + Vector2.from_angle(r.randf() * TAU) * radio(l) * r.randf_range(1.0, 1.9)
			var c := _celda(p)
			if c < 0 or _ocupado[c] in [1, 2]:
				continue
			if d.tablero == "quebrada":
				if i < 11: poner.call(Naturaleza.cardon(i % 3), p, r.randf_range(.26, .4), 1.0)
				elif i < 14: poner.call(Naturaleza.arbol(3), p, r.randf_range(.3, .4), .95)
			elif d.tablero != "capital":
				poner.call(Naturaleza.arbol(3), p, r.randf_range(.36, .56), r.randf_range(.8, 1.1))
	for m: Mesh in grupos:
		var n := _multi(m, grupos[m], colores[m])
		_plantas.append(n)
		_de_cerca.add_child(n)


## Un cuadrúpedo de juguete, mirando a +Z: vaca, mula o llama.
static func _bicho(cual: String) -> ArrayMesh:
	return Figuras.pedir("bicho-" + cual, func(p: Figuras.Pieza):
		var col: Color = {"vaca": Color("7a4a2c"), "mula": Color("5b4636"), "llama": Color("d8c7a4"), "buey": Color("b59a78")}[cual]
		var a := .5 if cual != "llama" else .55
		p.bola(.2, col, Vector3(0, a, 0), Vector3(.85, .9, 1.65), 8)
		for x: float in [-.1, .1]:
			for z: float in [-.22, .22]:
				p.palo(Vector3(x, 0, z), Vector3(x, a, z), .03, .045, col.darkened(.25), 5)
		var cuello := Vector3(0, a + .5, .42) if cual == "llama" else (Vector3(0, a + .28, .52) if cual == "mula" else Vector3(0, a + .1, .5))
		p.palo(Vector3(0, a + .06, .22), cuello, .1, .07, col, 6)
		p.bola(.09, col.darkened(.1), cuello + Vector3(0, .02, .07), Vector3(.8, .85, 1.5), 7)
		for x: float in [-.05, .05]:
			if cual in ["vaca", "buey"]:
				p.palo(cuello + Vector3(x, .07, .02), cuello + Vector3(x * 3.6, .15, .04), .018, .008, Color("e6dcc4"), 4)
			else:
				p.palo(cuello + Vector3(x, .06, -.01), cuello + Vector3(x * 1.3, .18, -.02), .025, .008, col.darkened(.15), 4)
		p.palo(Vector3(0, a + .1, -.31), Vector3(0, a - .25, -.38), .018, .02, col.darkened(.3), 4)
		if cual == "vaca":
			p.bola(.12, Color("ece4d2"), Vector3(.08, a + .04, -.08), Vector3(.9, .9, 1.1), 6)
		if cual == "mula":
			for x: float in [-.2, .2]:
				p.bola(.13, Color("a5895c"), Vector3(x, a + .08, 0), Vector3(.7, 1, 1.4), 7)
			p.caja(.3, .04, .3, Color("8f3a2a"), Vector3(0, a + .2, 0)))


## Carreta tucumana: dos ruedas enormes, techo de cuero y una yunta de bueyes.
static func _carreta() -> ArrayMesh:
	return Figuras.pedir("carreta", func(p: Figuras.Pieza):
		var madera := Color("70492a")
		p.caja(.5, .05, 1.0, madera, Vector3(0, .46, -.4))
		for s: float in [-1.0, 1.0]:
			p.caja(.03, .2, 1.0, madera.lightened(.08), Vector3(s * .25, .57, -.4))
			var t := TorusMesh.new()
			t.inner_radius = .34; t.outer_radius = .41; t.rings = 16; t.ring_segments = 5
			p.sumar(t, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * .33, .41, -.4)), madera.darkened(.25))
			for i in 6:
				var g := i * PI / 6
				p.palo(Vector3(s * .33, .41 - cos(g) * .36, -.4 - sin(g) * .36), Vector3(s * .33, .41 + cos(g) * .36, -.4 + sin(g) * .36), .018, .018, madera, 4)
		for i in 8:
			var g := PI * (i + .5) / 8
			p.caja(.11, .03, 1.1, Color("d2bd8e").darkened(.08 * (i % 2)), Vector3(cos(g) * .27, .66 + sin(g) * .27, -.4), Vector3(0, 0, g + PI / 2))
		p.palo(Vector3(0, .46, .1), Vector3(0, .55, 1.15), .025, .02, madera, 5)
		p.caja(.62, .04, .05, madera, Vector3(0, .62, 1.12))
		var buey := _bicho("buey")
		var a := buey.surface_get_arrays(0)
		for x: float in [-.2, .2]:
			var primero := p.v.size()
			for q: Vector3 in a[Mesh.ARRAY_VERTEX]: p.v.append(q * .95 + Vector3(x, 0, .85))
			p.n.append_array(a[Mesh.ARRAY_NORMAL])
			p.c.append_array(a[Mesh.ARRAY_COLOR])
			for q: int in a[Mesh.ARRAY_INDEX]: p.idx.append(primero + q))


func _animar_vida() -> void:
	_vida = Node3D.new()
	_de_cerca.add_child(_vida)
	var r := RandomNumberGenerator.new()
	r.seed = 22
	# Rodeos en el llano y llamas en la Puna
	var tropas := {"vaca": [] as Array[Transform3D], "llama": [] as Array[Transform3D]}
	var datos := {"vaca": PackedColorArray(), "llama": PackedColorArray()}
	var esq := _esquina_n()
	var intentos := 0
	while intentos < 900 and (tropas.vaca.size() < 130 or tropas.llama.size() < 90):
		intentos += 1
		# Cerca de algún pueblo, que es donde se mira
		var d: Dictionary = Campania.LUGARES.values()[r.randi() % Campania.LUGARES.size()]
		var o := punto(Vector2(d.lon, d.lat)) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(18, 60)
		var c := _celda(o)
		if c < 0 or not _se_juega(o):
			continue
		var h := _alto_n[c] / V
		var cual := "vaca" if h < 1700 and _monte[c] > 80 else ("llama" if h > 3000 else "")
		if cual == "" or tropas[cual].size() >= (130 if cual == "vaca" else 90):
			continue
		for i in r.randi_range(4, 7):
			var p := o + Vector2(r.randf_range(-5, 5), r.randf_range(-4, 4))
			var j := _celda(p)
			if j < 0 or _ocupado[j]:
				continue
			tropas[cual].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.24, .3)), en(p)))
			datos[cual].append(Color(r.randf(), r.randf(), 0))
	for cual: String in tropas:
		var blancos := PackedColorArray()
		blancos.resize(tropas[cual].size())
		blancos.fill(Color.WHITE)
		_vida.add_child(_multi(_bicho(cual), tropas[cual], blancos, datos[cual], _mat(ANIMAL)))
	# Carretas en el llano y recuas de mulas en la sierra
	for i in 11:
		var ruta := (i * 5 + 1) % _rutas.size()
		var n := Node3D.new()
		_vida.add_child(n)
		if Campania.CAMINOS[ruta].terreno in ["llano", "monte", "lomas"]:
			var c := MeshInstance3D.new()
			c.mesh = _carreta()
			c.scale = Vector3.ONE * .32
			n.add_child(c)
		else:
			for k in 3:
				var m := MeshInstance3D.new()
				m.mesh = _bicho("mula")
				m.scale = Vector3.ONE * .3
				m.set_meta("atras", k * 3.2 + 2.4)
				n.add_child(m)
			var f := _figura("I", 2, .48)
			f.reparent(n, false)
			f.set_meta("atras", 0.0)
			Cuerpos.detallar(f, false)
		_viajeros.append({nodo = n, ruta = ruta, t = r.randf(), va = 1 if i % 2 else -1})
	for i in 4:
		var c := MeshInstance3D.new()
		c.mesh = Figuras.pedir("condor", func(p: Figuras.Pieza):
			var negro := Color("1c1a1d")
			p.bola(.09, negro, Vector3.ZERO, Vector3(.7, .6, 2.0), 7)
			p.bola(.05, Color("e8e0d0"), Vector3(0, .02, .2), Vector3.ONE, 6)
			for s: float in [-1.0, 1.0]:
				p.caja(.36, .015, .24, negro, Vector3(s * .2, .04, .02), Vector3(0, 0, s * .1))
				p.caja(.34, .012, .16, Color("8d8880"), Vector3(s * .2, .055, -.02), Vector3(0, 0, s * .1))
				p.caja(.34, .015, .15, negro, Vector3(s * .5, .1, -.05), Vector3(0, s * .35, s * .25)))
		c.scale = Vector3.ONE * .4
		c.set_meta("centro", punto([Vector2(-65.75, -23.45), Vector2(-65.95, -24.9), Vector2(-65.35, -21.6), Vector2(-66.1, -20.4)][i]))
		_vida.add_child(c)
		_condores.append(c)


func _humos() -> void:
	var l: Array[Transform3D] = []
	var datos := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for k: String in _pueblos:
		for f: Vector3 in _pueblos[k].fogones:
			for i in 6:
				l.append(Transform3D(Basis.IDENTITY, _pueblos[k].nodo.position + f))
				datos.append(Color(i / 6.0 + r.randf() * .08, r.randf(), 0))
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := _mat(HUMO)
	m.set_shader_parameter("humo", load(TEX + "humo.webp"))
	m.render_priority = 2
	var n := _multi(q, l, PackedColorArray(), datos, m)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 3
	_de_cerca.add_child(n)


# --- La tropa del jugador ---

## Una figura cada tantos hombres, con los tipos que lleva.
func _formar() -> void:
	var l := []
	for f: Dictionary in Campania.e.ejercito:
		for i in clampi(roundi(f.hombres / 13.0), 1, 4):
			l.append({"G": "I", "A": "S"}.get(f.tipo, f.tipo))
	l = l.slice(0, 18)
	l.sort_custom(func(a, b): return a == "C" and b != "C")
	if str(l) == _filas:
		return
	_filas = str(l)
	for m in _columna:
		m.queue_free()
	_columna.clear()
	for i in l.size():
		var m := _figura(l[i], 0, SOLDADO, i % 5)
		m.reparent(_tropa)
		Cuerpos.detallar(m, false)
		_columna.append(m)
	if _huella:
		_acomodar(false)


## Mueve la tropa. p: el lugar o el punto del camino; lado: hacia qué costado del pueblo se para cuando no anda.
func mover(p: Vector2, anda: bool, lado: int, r: float, delta: float) -> void:
	var para := Vector2.ZERO if anda else costado(lado, r)
	_corrido = _corrido.move_toward(para, delta * 14) if _huella else para
	var q := p + _corrido
	if _huella.is_empty() or _huella[0].distance_to(q) > 14:
		# Recién llega: la columna queda formada atrás, del lado de afuera
		_huella = [q]
		for i in 55:
			_huella.append(q + Vector2(-lado * .95, .14) * (i + 1) * 2)
	elif _huella[0].distance_to(q) > .6:
		_huella.push_front(q)
		if _huella.size() > 160:
			_huella.resize(160)
	# Las patas y los pies van según lo que camina de verdad, y se quedan quietos cuando frena
	var va := minf(_antes.distance_to(q) / maxf(delta, .001), 60.0) if _antes != Vector2.INF else 0.0
	_antes = q
	_va = lerpf(_va, va, 1 - exp(-delta * 12))
	_gira = 1 - exp(-delta * 9)
	if _va > 20:
		_galopa = true
	elif _va < 14:
		_galopa = false
	for g: String in _pasos:
		var largo := Poses.avance(g, _pose(g)) * (JINETE if g == "C" else SOLDADO) / E * maxf(1.0, 2.6 / zoom)
		_pasos[g] += minf(_va / largo, 2.2) * delta
	_acomodar(_va > 1.2, q)


## Dónde espera la tropa cuando está en un lugar: del lado de afuera.
static func costado(lado: int, r: float) -> Vector2:
	return Vector2(-lado * (r * 1.2 + 4), r * .8)


## La tropa sale desde donde está parada. Devuelve ese punto.
func arrancar(p: Vector2) -> Vector2:
	p += _corrido
	_corrido = Vector2.ZERO
	return p


## La marca pasa de un punto a otro y la tropa va caminando, sin saltar.
func quedar(antes: Vector2, ahora: Vector2) -> void:
	_corrido += antes - ahora


func _pose(grupo: String) -> String:
	return "paso" if grupo == "C" and not _galopa else "marcha"


func _animar(m: MeshInstance3D, anda: bool, fase: float) -> void:
	var g: String = m.get_meta("grupo")
	if anda:
		Cuerpos.posar(m, _pose(g), _pasos.get(g, _pasos.I) + fase)
	else:
		Cuerpos.posar(m, "quieto", _t * .15 + fase)


func _acomodar(anda: bool, q := Vector2.INF) -> void:
	if q == Vector2.INF:
		q = _huella[0]
	# De lejos las figuras crecen, para no perder de vista a la tropa
	var k := maxf(1.0, 2.6 / zoom)
	_tropa.visible = zoom >= LEJOS
	if not _tropa.visible:
		return
	_poner_figura(_general, q, _atras(1.5, q), JINETE * k)
	_estandarte.position = _general.position + _general.basis.orthonormalized() * Vector3(-.1, 0, -.3) * k
	_estandarte.scale = Vector3.ONE * k
	_animar(_general, anda, 0)
	for i in _columna.size():
		var m := _columna[i]
		m.visible = zoom >= LEJOS
		if not m.visible:
			continue
		var d := (9.0 + (i / 2) * 3.6) * k
		var a := _atras(d, q)
		var b := _atras(d + 1.5 * k, q)
		var dir := (a - b).normalized()
		a += Vector2(-dir.y, dir.x) * (1.2 if i % 2 else -1.2) * k
		_poner_figura(m, a, a - dir, SOLDADO * k)
		_animar(m, anda, i * .13)


func _poner_figura(m: MeshInstance3D, p: Vector2, atras: Vector2, tam: float) -> void:
	m.position = en(p)
	var d := p - atras
	if d.length() > .01:
		m.basis = Basis(Vector3.UP, lerp_angle(m.rotation.y, atan2(d.x, d.y), _gira)).scaled(Vector3.ONE * tam)


## El punto que quedó a esa distancia por detrás de la tropa.
func _atras(d: float, q: Vector2) -> Vector2:
	var antes := q
	for p in _huella:
		var l := antes.distance_to(p)
		if l >= d and l > 0:
			return antes.lerp(p, d / l)
		d -= l
		antes = p
	return antes


func _process(delta: float) -> void:
	_t += delta
	if not _de_cerca or not _de_cerca.visible:
		return
	for n in _partidas.get_children():
		for f in n.get_children():
			if f.has_meta("fase"):
				Cuerpos.posar(f, "quieto", _t * .16 + f.get_meta("fase"))
	if not _vida.visible:
		return
	for v: Dictionary in _viajeros:
		var r := _rutas[v.ruta]
		var largo := 0.0
		for i in r.size() - 1:
			largo += r[i].distance_to(r[i + 1])
		v.t += v.va * delta * 1.1 / largo
		if v.t < 0 or v.t > 1:
			# Llegó: sigue por otro camino del mismo pueblo
			var c: Dictionary = Campania.CAMINOS[v.ruta]
			var l: String = c.b if v.t > 1 else c.a
			var s := Campania.caminos_de(l)
			v.ruta = s[randi() % s.size()][0]
			v.va = 1 if Campania.CAMINOS[v.ruta].a == l else -1
			v.t = 0.0 if v.va == 1 else 1.0
			continue
		# Adentro del pueblo no se los ve: recién aparecen al salir
		var c0: Dictionary = Campania.CAMINOS[v.ruta]
		var desde := radio(c0.a) + 4
		var hasta := largo - radio(c0.b) - 4
		for m: Node3D in v.nodo.get_children():
			var atras: float = m.get_meta("atras", 0.0)
			var t: float = v.t - v.va * atras / largo
			var p := sobre(r, t)
			var q := sobre(r, t + v.va * 1.2 / largo)
			m.visible = t * largo > desde and t * largo < hasta
			if not m.visible:
				continue
			m.position = en(p, .012 * absf(sin(_t * 5 + atras)))
			if p.distance_to(q) > .01:
				m.rotation.y = atan2(q.x - p.x, q.y - p.y)
			if m.has_meta("grupo"):
				Cuerpos.posar(m, "marcha", _t * .8)
	for i in _condores.size():
		var c := _condores[i]
		var a := _t * .16 + i * 2
		var o: Vector2 = c.get_meta("centro")
		c.position = en(o) + Vector3(cos(a) * 1.7, 1.3 + .2 * sin(_t * .3 + i), sin(a) * 1.3)
		c.rotation = Vector3(0, -a, -.22)
