extends RefCounted
## Las ciudades y los pueblos: las casas de cada región, sus materiales y qué hay alrededor del tablero en un asalto.
## Los modelos salen de herramientas/armar_ciudad.py (modelos/ciudad.bin), en la medida de los hombres.
## Nada de esto cambia las reglas: las casas que se juegan están en Reglas.CIUDADES.

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Naturaleza := preload("res://scripts/naturaleza.gd")
const Utileria := preload("res://scripts/utileria.gd")
const MODELOS := "res://modelos/ciudad.bin"

## Las casas de cada región. jugar: las de una casilla, con azotea (y cuántas hay). fuera: las de alrededor.
const ESTILOS := {
	"cal": {jugar = "j_cal", cuantas = 4, fuera = ["teja", "altos", "casona", "teja"], tapia = "tapia", tonos = ["ffffff", "f3dcae", "ecc9a8", "fff3dc", "e2d3bd"]},
	"valle": {jugar = "j_cal", cuantas = 4, fuera = ["teja", "casona", "teja", "adobe_paja"], tapia = "tapia", tonos = ["ffffff", "fbeccb", "f0dcc0"]},
	"adobe": {jugar = "j_adobe", cuantas = 3, fuera = ["adobe", "adobe_paja", "adobe_patio", "adobe"], tapia = "tapia_adobe", tonos = ["ffffff", "ead6c4", "dcc6b4", "fff0dc"]},
	"palo": {jugar = "j_palo", cuantas = 3, fuera = ["palo_paja", "palo_chica", "palo_paja"], tapia = "tapia_adobe", tonos = ["ffffff", "e6dccb", "d2c7b6"]},
	"potosi": {jugar = "j_potosi", cuantas = 4, fuera = ["altos_p", "altos_p", "teja", "altos"], tapia = "tapia", tonos = ["ffffff", "f2c98f", "e3a585", "ffe7b8", "cfd6d2"]},
}
const DE_TABLERO := {"ciudad": "cal", "valle": "valle", "monte": "palo", "quebrada": "adobe", "capital": "potosi"}
const LARGO := {"teja": 1.5, "altos": 1.7, "altos_p": 1.65, "casona": 2.5, "adobe": 1.55, "adobe_paja": 1.7, "adobe_patio": 1.95, "palo_paja": 1.75, "palo_chica": 1.35}

## Lo propio de cada lugar, detrás del tablero: [modelo, x, cuánto detrás, giro, tamaño, tono]. x va del centro y el resto, en casillas.
## Los dos primeros se ven también al defender, a los costados. cabildo y arbol* no son de ciudad.bin.
const PLAZA_CHICA := [["aljibe", 0.0, 1.9, 0.0, 1.0, "ffffff"], ["puesto", 1.5, 1.5, -.2, 1.0, "ffffff"]]
const TRAZAS := {
	"salta": [["cabildo", -2.5, 5.2, 0.0, .82, "ffffff"], ["iglesia", 2.9, 5.3, 0.0, 1.1, "f0b9a0"], ["fuente", 0.0, 2.1, 0.0, 1.0, "ffffff"],
		["puesto", -1.7, 1.7, .2, 1.0, "ffffff"], ["puesto", 1.6, 1.5, -.25, 1.0, "ffe6c0"], ["iglesia", -8.6, 6.0, .25, .9, "fff3dc"], ["carreta", 2.6, 2.6, 1.9, .55, ""]],
	"jujuy": [["iglesia", -1.7, 5.2, 0.0, 1.12, "fff3dc"], ["cabildo", 3.3, 5.4, 0.0, .66, "fbe3b4"], ["aljibe", -.3, 1.9, 0.0, 1.2, "ffffff"],
		["arbol0", -2.2, 2.0, 0.0, .9, ""], ["arbol2", 1.8, 2.3, 0.0, .9, ""], ["puesto", 1.2, 1.2, 0.1, 1.0, "ffffff"], ["mula", -1.1, 1.3, 2.0, .55, ""], ["mula", -1.5, 1.7, 2.4, .55, ""]],
	"tucuman": [["casona", -2.4, 4.6, 0.0, 1.35, "ffffff"], ["iglesia", 2.4, 5.3, 0.0, 1.0, "ffffff"], ["fuente", .2, 2.1, 0.0, .9, "ffffff"],
		["naranjo", -2.0, 1.3, 0.0, .55, ""], ["naranjo", -2.0, 2.6, 1.0, .6, ""], ["naranjo", 2.1, 1.3, 2.0, .6, ""], ["naranjo", 2.1, 2.7, 3.0, .55, ""], ["naranjo", -1.0, 3.2, 4.0, .55, ""], ["naranjo", 1.1, 3.2, 5.0, .6, ""],
		["carreta", -8.2, 1.2, 1.2, .55, ""], ["carreta", -9.6, 1.6, 1.4, .55, ""]],
	"humahuaca": [["capilla", .6, 4.2, 0.0, 1.25, "ffffff"], ["adobe_patio", -2.6, 3.6, 0.0, 1.1, "ffffff"], ["aljibe", -.4, 1.6, 0.0, 1.0, "ffffff"], ["llama", 1.6, 1.3, 1.9, .55, ""], ["llama", 1.9, 1.7, 2.6, .55, ""], ["llama", 2.4, 1.4, .6, .55, ""], ["horno", -1.6, 1.7, .4, 1.0, "ffffff"]],
	"tilcara": [["capilla", -1.8, 4.0, .12, 1.05, "f3dcb6"], ["adobe_paja", 1.6, 3.8, -.1, 1.1, "ffffff"], ["huerta", 1.0, 1.7, 0.0, 1.0, "ffffff"], ["llama", -1.6, 1.4, .9, .55, ""], ["llama", -2.2, 1.2, 1.7, .55, ""], ["horno", -.4, 1.6, 0.0, 1.0, "ffffff"]],
	"tupiza": [["iglesia", .3, 4.9, 0.0, 1.0, "e8c39c"], ["adobe", -2.7, 3.8, 0.0, 1.25, "e0b79a"], ["aljibe", .2, 1.8, 0.0, 1.1, "ffffff"], ["puesto", -1.6, 1.5, .2, 1.0, "ffffff"], ["mula", 1.7, 1.4, 1.8, .55, ""], ["mula", 2.1, 1.8, 2.3, .55, ""]],
	"oran": [["capilla_palo", .3, 4.0, 0.0, 1.25, "ffffff"], ["palo_paja", -2.6, 3.7, .1, 1.2, "ffffff"], ["aljibe", -.4, 1.6, 0.0, 1.0, "ffffff"], ["puesto", 1.6, 1.5, -.2, 1.0, "ffffff"], ["arbol2", -2.0, 1.6, 0.0, 1.1, ""]],
	"ledesma": [["casona", -.6, 3.9, 0.0, 1.3, "fff0d0"], ["capilla_palo", 3.0, 4.2, -.2, 1.0, "ffffff"], ["huerta", -1.7, 1.6, 0.0, 1.0, "ffffff"], ["huerta", .6, 1.6, 0.0, 1.0, "ffffff"], ["carreta", 2.4, 1.6, 1.5, .55, ""], ["buey", 3.4, 1.6, 1.5, .55, ""]],
	"tarija": [["iglesia", 1.0, 4.9, 0.0, 1.0, "fff3dc"], ["casona", -2.6, 4.1, 0.0, 1.15, "f6dfb4"], ["fuente", 0.0, 1.9, 0.0, .8, "ffffff"], ["puesto", 1.6, 1.5, -.2, 1.0, "ffffff"], ["huerta", -8.6, 1.4, 0.1, 1.1, "ffffff"], ["huerta", 8.4, 1.5, 0.0, 1.1, "ffffff"]],
	"metan": [["casona", .4, 4.0, 0.0, 1.2, "ffffff"], ["capilla", -3.0, 4.2, .1, 1.0, "ffffff"], ["aljibe", 1.2, 1.8, 0.0, 1.0, "ffffff"], ["carreta", -1.0, 1.5, 1.4, .55, ""], ["carreta", -2.4, 1.7, 1.6, .55, ""], ["corral", 3.4, 1.7, 0.0, 1.0, "ffffff"], ["buey", 3.1, 1.7, .5, .55, ""], ["buey", 3.7, 1.6, 2.0, .55, ""]],
	"potosi": [["catedral", 2.7, 5.4, 0.0, 1.15, "ffffff"], ["moneda", -3.2, 5.0, .06, 1.05, "ffffff"], ["fuente", 0.6, 1.9, 0.0, 1.1, "ffffff"], ["puesto", -1.4, 1.6, .2, 1.0, "ffffff"], ["puesto", 2.0, 1.4, -.2, 1.0, "ffd9b0"],
		["iglesia", 8.6, 6.2, -.25, 1.05, "d9b58c"], ["iglesia", -9.4, 6.6, .3, 1.0, "e8c79c"], ["llama", -.5, 1.4, 1.8, .55, ""], ["llama", -.9, 1.7, 2.2, .55, ""]],
	"ciudad": [["iglesia", 1.6, 5.2, 0.0, 1.05, "ffffff"], ["altos", -1.9, 4.4, 0.0, 1.2, "ffffff"], ["fuente", 0.0, 2.0, 0.0, 1.0, "ffffff"]],
	"valle": [["capilla", .4, 4.2, 0.0, 1.05, "ffffff"], ["casona", -2.9, 3.9, 0.0, 1.05, "ffffff"]] + PLAZA_CHICA,
	"monte": [["capilla_palo", .4, 4.0, 0.0, 1.1, "ffffff"], ["palo_paja", -2.2, 3.7, 0.0, 1.15, "ffffff"]] + PLAZA_CHICA,
	"quebrada": [["capilla", .4, 4.1, 0.0, 1.05, "f6e2c0"], ["adobe_patio", -2.6, 3.5, 0.0, 1.05, "ffffff"]] + PLAZA_CHICA,
}
## En los pueblos de los valles, del monte y de la quebrada: huertas y animales alrededor. La gente huyó o se encerró.
const VIDA := {
	"valle": {huertas = 5, corrales = [["vaca", 4], ["vaca", 3], ["buey", 2]], sueltos = [["mula", 3], ["vaca", 4]]},
	"monte": {huertas = 4, corrales = [["buey", 3]], sueltos = [["vaca", 3]]},
	"quebrada": {huertas = 2, corrales = [["llama", 5], ["mula", 3]], sueltos = [["llama", 6]]},
	"ciudad": {huertas = 2, corrales = [["mula", 3]], sueltos = [["vaca", 3]]},
	"capital": {huertas = 0, corrales = [["llama", 5], ["mula", 4]], sueltos = [["llama", 5]]},
}
const CUESTA := .11  # cuánto suben las calles de Potosí por casilla
const CUESTA_LARGO := 13.0

const PINTURA := "
shader_type spatial;
varying vec3 q;
varying vec3 m;
varying float cual;
float az(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(az(i), az(i + vec3(1, 0, 0)), f.x), mix(az(i + vec3(0, 1, 0)), az(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(az(i + vec3(0, 0, 1)), az(i + vec3(1, 0, 1)), f.x), mix(az(i + vec3(0, 1, 1)), az(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// Hileras trabadas: 1 en la junta
float hiladas(vec2 l) {
	l.x += 0.5 * mod(floor(l.y), 2.0);
	vec2 j = abs(fract(l) - 0.5);
	return smoothstep(0.36, 0.47, max(j.x * 0.95, j.y));
}
uniform float escala = 1.0;  // en el mapa las casas van achicadas y con otra luz
uniform float luz = 1.0;
void vertex() { q = VERTEX * escala; m = NORMAL; cual = COLOR.a; }
void fragment() {
	vec3 w = q + MODEL_MATRIX[3].xyz * 1.7;  // que no haya dos casas iguales
	float a = vn(w * 4.0);
	float b = vn(w * 15.0);
	float c = vn(w * 55.0);
	float pared = 1.0 - smoothstep(0.4, 0.8, abs(m.y));
	float largo = abs(m.x) > abs(m.z) ? q.z : q.x;
	float cerca = 1.0 - clamp(fwidth(q.x + q.y + q.z) * 22.0, 0.0, 1.0);
	vec3 col = COLOR.rgb;
	float alto = (b * 0.5 + c * 0.35) * 0.006;
	float pie = pared * smoothstep(0.24, 0.0, q.y + (b - 0.5) * 0.14);
	if (cual > 0.9) {  // cal: chorreada, y donde se cayó asoma el adobe
		col *= vec3(0.78, 0.715, 0.62) * (0.62 + 0.26 * a + 0.18 * b + 0.10 * c);
		col *= 1.0 - pared * 0.26 * smoothstep(0.55, 0.88, vn(vec3((w.x + w.z) * 22.0, w.y * 1.5, 3.0)));
		float falta = a * 0.62 + b * 0.28 + c * 0.10 + 0.12 * smoothstep(0.32, 0.0, q.y) - 0.05 * smoothstep(0.5, 1.4, q.y);
		float roto = pared * smoothstep(0.70, 0.72, falta);
		float junta = hiladas(vec2(largo, q.y) / vec2(0.115, 0.048));
		col = mix(col, mix(vec3(0.27, 0.165, 0.095), vec3(0.15, 0.10, 0.065), junta) * (0.7 + 0.6 * b), roto);
		alto -= roto * (0.006 + junta * 0.003);
	} else if (cual > 0.7) {  // adobe: revocado con barro, con los bloques que se adivinan
		float junta = hiladas(vec2(largo, q.y) / vec2(0.125, 0.052)) * pared * smoothstep(0.50, 0.72, a * 0.65 + b * 0.35);
		col *= (0.52 + 0.42 * a + 0.24 * b + 0.16 * c) * (1.0 - 0.34 * junta * mix(0.35, 1.0, cerca));
		col = mix(col, col * vec3(1.5, 1.42, 1.2), smoothstep(0.80, 0.86, vn(vec3(largo * 90.0, q.y * 26.0, 1.0))) * 0.35 * cerca);
		alto -= junta * 0.006;
	} else if (cual > 0.5) {  // paja: hebras a lo largo de la pendiente, con partes viejas y grises
		float h = vn(vec3((abs(m.x) > 0.62 ? w.z : w.x) * 85.0, w.y * 7.0, w.z * 5.0));
		col *= (0.42 + 0.62 * h) * (0.70 + 0.55 * a);
		col = mix(col, vec3(0.20, 0.175, 0.14) * (0.5 + 0.8 * h), smoothstep(0.45, 0.75, a * 0.6 + b * 0.4) * 0.75);
		alto = h * 0.010;
	} else if (cual > 0.3) {  // piedra en sillares
		float junta = hiladas(vec2(pared > 0.5 ? largo : q.x, pared > 0.5 ? q.y : q.z) / vec2(0.24, 0.115));
		if (pared < 0.5) col = mix(col, vec3(0.20, 0.145, 0.095), 0.35 + 0.4 * smoothstep(0.35, 0.7, a));  // en el piso, tierra juntada
		col *= (0.55 + 0.3 * a + 0.3 * b + 0.1 * c) * (1.0 - 0.45 * junta);
		alto -= junta * 0.006;
	} else if (cual > 0.15) {  // teja: musgo, quemadas y tierra juntada
		col = mix(vec3(dot(col, vec3(0.45, 0.4, 0.15))), col, 0.72) * vec3(0.80, 0.80, 0.74) * (0.50 + 0.46 * b + 0.22 * c);
		col = mix(col, vec3(0.15, 0.12, 0.085) * (0.6 + 0.8 * b), smoothstep(0.50, 0.80, a * 0.75 + b * 0.25) * 0.65);
	} else {  // madera y hierro
		col *= (0.55 + 0.35 * vn(vec3(w.x * 48.0, w.y * 6.0, w.z * 48.0)) + 0.25 * a);
	}
	col = mix(col, vec3(0.19, 0.14, 0.088) * (0.7 + 0.6 * b), 0.62 * pie * step(0.25, cual));
	ALBEDO = col * luz;
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(alto) * r1 + dFdy(alto) * r2) * cerca);
}"
## El Cerro Rico: colorado, con vetas, huellas de mulas en zigzag y desmontes al pie de las bocaminas.
const CERRO := "
shader_type spatial;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
global uniform float nieve;
uniform float escala = 1.0;
uniform float luz = 1.0;
varying vec3 q;
void vertex() { q = VERTEX * escala; }
void fragment() {
	float a = texture(ruido, q.xz * 0.021).r;
	float b = texture(ruido, q.xz * 0.11 + q.y * 0.05).r;
	float c = texture(ruido, vec2(atan(q.x, q.z) * 2.2, q.y * 0.05)).r;
	float k = UV.y;  // 0 al pie, 1 en la punta
	float d = texture(ruido, q.xz * 0.37 + q.y * 0.2).r;
	vec3 col = mix(vec3(0.225, 0.125, 0.08), vec3(0.30, 0.115, 0.065), smoothstep(0.10, 0.6, k + (a - 0.5) * 0.5));
	col = mix(col, vec3(0.335, 0.195, 0.115), smoothstep(0.46, 0.72, b) * 0.4);
	col = mix(col, vec3(0.175, 0.085, 0.06), smoothstep(0.50, 0.72, c) * 0.5);
	col = mix(col, vec3(0.27, 0.215, 0.165), smoothstep(0.84, 1.0, k + (b - 0.5) * 0.2) * 0.6);
	// El camino de los mineros, que sube en zigzag
	float v = k * 7.0 + abs(fract(UV.x * 3.0) - 0.5) * 2.0;
	float huella = smoothstep(0.05, 0.015, abs(fract(v) - 0.5)) * smoothstep(0.08, 0.16, k) * smoothstep(0.80, 0.62, k);
	col = mix(col, vec3(0.37, 0.25, 0.16), huella * 0.45 * smoothstep(0.35, 0.55, d));
	col *= (0.66 + 0.4 * b) * (0.72 + 0.56 * d);
	col = mix(col, vec3(0.47, 0.51, 0.575), nieve * 0.75 * smoothstep(0.35, 0.6, b + k * 0.3));
	ALBEDO = col * luz;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}"

static var _indice := {}  # "nombre/lejos" -> dónde está
static var _datos := PackedByteArray()
static var _mallas := {}
static var _rico: ShaderMaterial


# --- Los modelos ---

## Un edificio o una cosa de modelos/ciudad.bin. lejos: el que tiene pocas caras.
static func malla(nombre: String, lejos := false) -> ArrayMesh:
	var clave := "%s/%s" % [nombre, lejos]
	if not _mallas.has(clave):
		var x := crudo(nombre, lejos)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = x[0]
		a[Mesh.ARRAY_NORMAL] = x[1]
		a[Mesh.ARRAY_COLOR] = x[2]
		a[Mesh.ARRAY_INDEX] = x[3]
		_mallas[clave] = envolver(a)
	return _mallas[clave]


## Arma la malla con el material de siempre y la marca, para que Figuras.curtir le ponga el de acá en calidad Alta.
static func envolver(a: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, Figuras.material())
	m.set_meta("pueblo", true)
	return m


## [vértices, normales, colores, índices]. El alfa del color dice de qué es: ver PINTURA.
static func crudo(nombre: String, lejos := false) -> Array:
	if _indice.is_empty():
		var f := FileAccess.open(MODELOS, FileAccess.READ)
		var largo := f.get_32()
		var total := f.get_32()
		for x: Dictionary in JSON.parse_string(f.get_buffer(largo).get_string_from_utf8()):
			_indice["%s/%s" % [x.n, x.lejos]] = x
		_datos = f.get_buffer(f.get_length() - f.get_position()).decompress(total, FileAccess.COMPRESSION_DEFLATE)
	var x: Dictionary = _indice["%s_mate/%s" % [nombre, lejos]]
	var nv := int(x.v)
	var en := int(x.desde)
	return [_datos.slice(en, en + nv * 12).to_vector3_array(), _datos.slice(en + nv * 12, en + nv * 24).to_vector3_array(),
		_datos.slice(en + nv * 24, en + nv * 40).to_color_array(), _datos.slice(en + nv * 40, en + nv * 40 + int(x.i) * 4).to_int32_array()]


static func pintura() -> ShaderMaterial:
	if not _rico:
		_rico = ShaderMaterial.new()
		_rico.shader = Shader.new()
		_rico.shader.code = PINTURA
	return _rico


## La casa de una casilla que toca en este tablero.
static func de_jugar(v: int) -> ArrayMesh:
	var e: Dictionary = ESTILOS[estilo()]
	return malla(e.jugar + str(v % int(e.cuantas)), not Naturaleza.rico())


## La iglesia de una casilla, con sus torres; null donde va la de siempre (Figuras.campanario).
static func torre() -> ArrayMesh:
	var que: String = {"adobe": "j_torre_adobe", "palo": "j_torre_palo", "potosi": "j_torre_potosi"}.get(estilo(), "")
	return malla(que, not Naturaleza.rico()) if que else null


static func estilo() -> String:
	return DE_TABLERO.get(Reglas.CIUDAD, "cal") if Reglas.DEFIENDE >= 0 else "cal"


# --- El suelo ---

## Potosí está en una ladera: las calles suben desde la entrada hasta más allá de las últimas casas.
static func cuesta(z: float) -> float:
	if Reglas.CIUDAD != "capital" or Reglas.DEFIENDE < 0:
		return 0.0
	var adentro := (Reglas.FILAS_CIUDAD - Reglas.ALTO / 2.0) - z if Reglas.DEFIENDE == 1 else z - (Reglas.ALTO / 2.0 - Reglas.FILAS_CIUDAD)
	return CUESTA * CUESTA_LARGO * smoothstep(-CUESTA_LARGO * .25, CUESTA_LARGO * 1.1, adentro) if adentro > -4 else 0.0


## Cuánto se pisó la tierra en ese punto de afuera del tablero: 1 en las calles, 0 en el campo.
static func calle(x: float, z: float) -> float:
	if Reglas.DEFIENDE < 0:
		return 0.0
	var u := absf(z) - Reglas.ALTO / 2.0 if (z < 0) == (Reglas.DEFIENDE == 1) else -99.0
	if u < -Reglas.FILAS_CIUDAD - .4:
		return 0.0
	var f := maxf(absf(x) / (Reglas.ANCHO / 2.0 + 4.6), u / 6.8)
	return smoothstep(1.12, .92, f)


# --- Alrededor del tablero ---

## Pone el resto de la ciudad: la plaza con lo suyo, las manzanas, las huertas y los animales. esc: el escenario.
static func rodear(esc: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Reglas.LUGAR + Reglas.CIUDAD)
	var e: Dictionary = ESTILOS[estilo()]
	var lejos := not Naturaleza.rico()
	var atras := Reglas.DEFIENDE == 1  # la ciudad está al fondo; si no, del lado de la cámara
	var lado := -1.0 if atras else 1.0
	var medio := Vector2(Reglas.ANCHO, Reglas.ALTO) / 2.0
	var grupos := {}  # malla -> [lugares, tonos]
	var ocupa: Array[Rect2] = []
	var en := func(x: float, u: float, giro: float, k: float) -> Transform3D:
		var z := lado * (medio.y + u)
		return Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * k), Vector3(x, esc.altura(x, z), z))
	var sumar := func(que: String, t: Transform3D, tono := "ffffff"):
		var m := malla(que, lejos)
		if not grupos.has(m):
			grupos[m] = [[] as Array[Transform3D], PackedColorArray()]
		grupos[m][0].append(t)
		grupos[m][1].append(Color(tono).srgb_to_linear())
	var suelto := func(que: String, t: Transform3D):
		_suelto(esc, que, t)
	var reservar := func(x: float, u: float, w: float, d: float):
		ocupa.append(Rect2(x - w / 2, u - d / 2, w, d))
	var libre := func(x: float, u: float, w: float, d: float) -> bool:
		var q := Rect2(x - w / 2, u - d / 2, w, d)
		return not ocupa.any(func(o: Rect2): return o.intersects(q))
	# La plaza y los edificios propios
	var traza: Array = TRAZAS.get(Reglas.LUGAR, TRAZAS.get(Reglas.CIUDAD, []))
	var hondo := {"cabildo": Vector2(5.4, 2.4), "iglesia": Vector2(2.4, 3.2), "capilla": Vector2(2.6, 3.4), "capilla_palo": Vector2(2.4, 2.4), "catedral": Vector2(3.4, 4.2), "moneda": Vector2(5.6, 3.4),
		"huerta": Vector2(2.2, 1.5), "corral": Vector2(2.0, 1.5), "carreta": Vector2(1.2, 1.2)}
	if atras:
		reservar.call(0.0, 1.7, 6.4 if traza.size() > 5 else 5.0, 2.7)
	for i in traza.size():
		var t: Array = traza[i].duplicate()
		if not atras:
			if i > 1 or t[0] == "moneda":
				continue
			# Al defender, a los costados: del lado de la cámara taparían el campo
			t[1] = [-9.3, 9.3][i]
			t[2] = -2.2
			t[3] = [.45, -.45][i]
		var tam: Vector2 = hondo.get(t[0], Vector2(LARGO.get(t[0], .8), 1.5 if LARGO.has(t[0]) else .8)) * t[4]
		if absf(t[2] - 1.7) > 1.4 or absf(t[1]) > 3:
			reservar.call(t[1], t[2], tam.x, tam.y)
		var p: Transform3D = en.call(t[1], t[2], t[3], t[4])
		if t[5] == "" or t[0] == "cabildo":
			suelto.call(t[0], p)
		else:
			sumar.call(t[0], p, t[5])
	# Las calles que salen de las dos entradas siguen derecho
	if atras:
		for x: float in _entradas():
			reservar.call(x, 4.0, 1.0, 9.0)
	# Huertas y corrales en las orillas
	var vida: Dictionary = VIDA[Reglas.CIUDAD]
	var orilla := func(w: float, d: float) -> Vector2:
		for vez in 60:
			var s := -1.0 if r.randf() < .5 else 1.0
			var x: float = s * r.randf_range(medio.x + 1.6, medio.x + 5.2)
			var u: float = r.randf_range(-4.6, 5.0 if atras else -.6)
			if vez > 30 and atras:
				x = r.randf_range(-9, 9)
				u = r.randf_range(5.8, 7.6)
			if libre.call(x, u, w, d):
				reservar.call(x, u, w, d)
				return Vector2(x, u)
		return Vector2.INF
	for i in int(vida.huertas):
		var p: Vector2 = orilla.call(2.3, 1.6)
		if p != Vector2.INF:
			sumar.call("huerta", en.call(p.x, p.y, r.randf_range(-.06, .06), 1.0))
	for x: Array in vida.corrales:
		var p: Vector2 = orilla.call(2.1, 1.6)
		if p != Vector2.INF:
			sumar.call("corral", en.call(p.x, p.y, 0.0, 1.0))
			for i in int(x[1]):
				suelto.call(x[0], en.call(p.x - .6 + 1.2 * i / maxf(1, x[1] - 1), p.y + r.randf_range(-.28, .28), r.randf() * TAU, .52))
	# Las manzanas: hileras de casas a los costados y por atrás
	for u: float in ([-4.2, -2.5, -.8, .9, 2.6, 4.3, 5.9, 7.3] if atras else [-4.2, -2.5, -.8]):
		var x := -medio.x - 5.0 + r.randf() * .8
		while x < medio.x + 5.0:
			var que: String = e.fuera[r.randi() % e.fuera.size()]
			if u < 0 and que == "casona":
				que = e.fuera[0]
			var w: float = LARGO[que]
			x += w / 2
			var orillas := maxf(absf(x) / (medio.x + 5.0), u / 7.6)
			if (u > .4 or absf(x) > medio.x + .25 + w / 2) and r.randf() > smoothstep(.72, 1.15, orillas) * .8 and libre.call(x, u, w, 1.45):
				reservar.call(x, u, w - .1, 1.3)
				var giro := r.randf_range(-.05, .05) + (PI if r.randf() < .15 else 0.0)
				var k := r.randf_range(.92, 1.06)
				var t: Transform3D = en.call(x, u, giro, k)
				t.basis = t.basis * Basis.from_scale(Vector3(1, r.randf_range(.94, 1.08), 1))
				sumar.call(que, t, e.tonos[r.randi() % e.tonos.size()])
				if r.randf() < .35:
					sumar.call(["lena", "tinajas", "horno" if e.tapia == "tapia_adobe" else "lena"][r.randi() % 3], en.call(x + w * .3, u + (.85 if atras else -.85) * -1.0, r.randf() * TAU, 1.0))
			elif r.randf() < .35 and u < 6 and libre.call(x, u, 1.1, .4) and absf(x) > medio.x + 1.2:
				sumar.call(e.tapia, en.call(x, u + .5, 0.0, 1.0))
			x += w / 2 + (r.randf_range(.45, 1.0) if r.randf() < .35 else .06)
	# Animales sueltos por el borde del pueblo
	for x: Array in vida.sueltos:
		var s := -1.0 if r.randf() < .5 else 1.0
		var o := Vector2(s * (medio.x + r.randf_range(2.2, 4.4)), r.randf_range(-8.4, -6.2))
		for i in int(x[1]):
			suelto.call(x[0], en.call(o.x + r.randf_range(-1.3, 1.3), o.y + r.randf_range(-.8, .8), r.randf() * TAU, .52))
	for m: Mesh in grupos:
		esc._nevar(esc._poner(m, grupos[m][0], grupos[m][1]))
	_en_la_calle(esc, r, e, lejos)
	if Reglas.CIUDAD == "capital":
		_cerro_rico(esc)


static func _entradas() -> Array:
	var l := []
	for x in Reglas.ANCHO:
		if Reglas.MAPA[0][x] == "E":
			l.append(x + .5 - Reglas.ANCHO / 2.0)
	return l


static func _suelto(esc: Node3D, que: String, t: Transform3D) -> void:
	var n := MeshInstance3D.new()
	esc.add_child(n)
	n.transform = t
	if que in ["vaca", "buey", "mula", "llama"]:
		n.mesh = Figuras.bicho(que)
		n.material_override = Figuras.animal()
	elif que == "carreta":
		n.mesh = Figuras.carreta()
		esc._nevar(n)
	elif que == "cabildo":
		n.mesh = Utileria.cabildo()
		esc._nevar(n)
	elif que == "naranjo":
		n.mesh = Naturaleza.arbol(0)
		var frutas := MeshInstance3D.new()
		frutas.mesh = Figuras.pedir("naranjas", func(p: Figuras.Pieza):
			var r := RandomNumberGenerator.new()
			r.seed = 9
			for i in 46:
				var a := r.randf() * TAU
				var h := r.randf_range(-.6, .8)
				p.bola(.034, Color("d9822b"), Vector3(cos(a) * .62 * sqrt(1 - h * h), 1.12 + h * .42, sin(a) * .62 * sqrt(1 - h * h)), Vector3.ONE, 5))
		n.add_child(frutas)
	elif que.begins_with("arbol"):
		n.mesh = Naturaleza.arbol(int(que.right(1)))


## Cosas chicas contra las paredes, adentro del tablero. No estorban el paso: la tropa las esquiva.
static func _en_la_calle(esc: Node3D, r: RandomNumberGenerator, e: Dictionary, lejos: bool) -> void:
	var grupos := {"tinajas": [] as Array[Transform3D], "lena": [] as Array[Transform3D], e.tapia: [] as Array[Transform3D]}
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			if not Reglas.en_ciudad(c):
				continue
			var p := Vector2(x + .5 - Reglas.ANCHO / 2.0, y + .5 - Reglas.ALTO / 2.0)
			var t := Reglas.terreno(c)
			if t == "R":
				# Los fondos de las casas: un terreno cercado, por donde no se pasa
				for d: Vector2i in Reglas.DIR:
					if not Reglas.adentro(c + d) or Reglas.terreno(c + d) != "R":
						var q := p + Vector2(d) * .45
						grupos[e.tapia].append(Transform3D(Basis(Vector3.UP, 0.0 if d.x == 0 else PI / 2), Vector3(q.x, esc.altura(q.x, q.y), q.y)))
			elif t == "." and r.randf() < .30:
				for d: Vector2i in Reglas.DIR:
					if Reglas.adentro(c + d) and Reglas.terreno(c + d) == "H":
						var o := p + Vector2(d) * .36 + Vector2(d.y, d.x) * r.randf_range(.18, .36) * (1 if r.randf() < .5 else -1)
						var k := r.randf_range(.65, .85)
						grupos[["tinajas", "lena"][r.randi() % 2]].append(Transform3D(Basis(Vector3.UP, 0.0 if d.x == 0 else PI / 2).scaled(Vector3.ONE * k), Vector3(o.x, esc.altura(o.x, o.y), o.y)))
						esc._estorbo(o.x, o.y, .13)
						break
	for k: String in grupos:
		if grupos[k]:
			esc._nevar(esc._poner(malla(k, lejos), grupos[k]))


static func _cerro_rico(esc: Node3D) -> void:
	var o := Vector2(-7.0, -43.0)
	var n := cerro(27.0, 17.0, esc._ruido)
	n.position = Vector3(o.x, esc.altura(o.x, o.y + 24.0) - 1.0, o.y)
	esc.add_child(n)


## El Cerro Rico, de esa medida. El mapa de campaña usa el mismo, más chico.
static func cerro(ancho: float, alto: float, textura: Texture2D) -> MeshInstance3D:
	const LADOS := 72
	const ALTOS := 26
	var ruido := FastNoiseLite.new()
	ruido.seed = 1545
	ruido.frequency = .09
	ruido.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ALTOS + 1:
		var k := float(j) / ALTOS
		for i in LADOS + 1:
			var a := (i % LADOS) * TAU / LADOS
			# Un cono apenas cóncavo, con cárcavas que bajan de la punta
			var carcava := ruido.get_noise_2d(cos(a) * 26, sin(a) * 26) * (1 - k) * sqrt(k) * .16 * alto
			var radio := ancho * (pow(1 - k, 1.04) + .03 * (1 - k * .5)) * (1 + .10 * ruido.get_noise_3d(cos(a) * 14, k * 22, sin(a) * 14))
			st.set_uv(Vector2(float(i) / LADOS, k))
			st.add_vertex(Vector3(cos(a) * radio, alto * k + carcava + (.02 * alto * ruido.get_noise_2d(a * 20 if i % LADOS else 0.0, k * 80) if j < ALTOS else 0.0), sin(a) * radio))
	for j in ALTOS:
		for i in LADOS:
			var q := j * (LADOS + 1) + i
			for k in [q, q + 1, q + LADOS + 1, q + 1, q + LADOS + 2, q + LADOS + 1]:
				st.add_index(k)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CERRO
	m.set_shader_parameter("ruido", textura)
	m.set_shader_parameter("escala", 27.0 / ancho)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	return n
