extends Node3D
## El valle: suelo, lomas, árboles, rocas, luz y las marcas sobre las casillas.

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Naturaleza := preload("res://scripts/naturaleza.gd")
const Clima := preload("res://scripts/clima.gd")
const Rico := preload("res://scripts/paisaje_rico.gd")
const Utileria := preload("res://scripts/utileria.gd")
const Pueblo := preload("res://scripts/pueblo.gd")
const Rural := preload("res://scripts/rural.gd")
const TEX := "res://imagenes/terreno/"
const ALTURA_LOMA := 0.47  # un soldado mide 0.5: la loma se nota, pero no tapa a la tropa
static var PASO := 0.2  # distancia entre puntos del suelo cerca del tablero; más fina donde hay laderas
const Opciones := preload("res://scripts/opciones.gd")
const MARGEN := 5  # casillas alrededor del tablero con el mismo detalle
const LEJOS := 230.0  # hasta dónde sigue el terreno, para que el campo no termine en el borde
const AGUA_Y := -0.075
const PUENTE_Y := 0.09
const POR_CASILLA := 12  # puntos de la imagen de las huellas

## Los círculos que hacen las gotas al pegar, de 0 a 1.
const GOTAS := "
global uniform float reloj;
float gotas(vec2 q) {
	float s = 0.0;
	for (int i = 0; i < 2; i++) {
		q = q * 1.3 + 3.7;
		vec2 c = floor(q);
		float al = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
		float t = reloj * 1.5 + al * 9.0;
		vec2 en = 0.3 + 0.4 * fract(vec2(al * 17.0, al * 53.0) + floor(t) * vec2(0.37, 0.71));
		float r = length(fract(q) - en);
		t = fract(t);
		s += (1.0 - smoothstep(0.0, 0.035, abs(r - t * 0.26))) * (1.0 - t) * (1.0 - t);
	}
	return s;
}"
const SUELO := "
shader_type spatial;
render_mode specular_disabled;
global uniform float mojado;
global uniform float nieve;
uniform vec3 reflejo;
#GOTAS
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D pasto : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tierra_t : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roca : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pasto_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tierra_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roca_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// Un punto por casilla. Rojo: monte. Verde: tierra pisada. Azul: orilla. Alfa: loma
uniform sampler2D zonas : filter_linear, repeat_disable;
uniform vec2 lados;
uniform vec2 medio;
uniform vec3 pasto1;
uniform vec3 pasto2;
uniform vec3 tierra;
uniform vec3 piedra;
uniform float seco;
uniform float cuadricula = 1.0;
uniform float meandro = 0.0;
uniform float sombra_nubes = 0.0;
uniform float sal = 0.0;
uniform float laderas = 0.0;
// Rojo: lo pisado por la gente. Verde: el surco de las ruedas
uniform sampler2D sendas : filter_linear, repeat_disable;
// Las placas de sal: la distancia al borde de cada una
float placas(vec2 q) {
	vec2 c = floor(q); vec2 f = fract(q);
	vec2 mr = vec2(0.0); float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = fract(sin(vec2(dot(c + g, vec2(127.1, 311.7)), dot(c + g, vec2(269.5, 183.3)))) * 43758.5453) * 0.85;
		vec2 r = g + o - f; float d = dot(r, r);
		if (d < md) { md = d; mr = r; }
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 g = vec2(float(i), float(j)) ;
		vec2 o = fract(sin(vec2(dot(c + g, vec2(127.1, 311.7)), dot(c + g, vec2(269.5, 183.3)))) * 43758.5453) * 0.85;
		vec2 r = g + o - f;
		if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	return md;
}
//RICO_USA
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
vec3 color(sampler2D t, vec2 u, float lejos) {
	// Dos tamaños de la misma textura, para que no se note que se repite
	return mix(texture(t, u * 0.42).rgb, texture(t, u.yx * 0.093 + 0.31).rgb, 0.3 + 0.5 * lejos) * 3.0;
}
void fragment() {
	float d = length(p - CAMERA_POSITION_WORLD);
	float lejos = smoothstep(14.0, 50.0, d);
	float a = texture(ruido, p.xz * 0.021).r;
	float b = texture(ruido, p.xz * 0.11 + 0.4).r;
	float c = texture(ruido, p.xz * 0.6).r;
	float af = max(0.0, abs(p.x) - medio.x);
	vec4 z = texture(zonas, vec2(p.x, p.z - meandro * smoothstep(0.0, 5.0, af) * sin(af * 0.32) * sign(p.x)) / lados + 0.5);
	vec2 borde = step(abs(p.xz), lados * 0.5);
	z *= borde.x * borde.y;
	float mov = (b - 0.5) * 0.5 + (c - 0.5) * 0.5;
	vec3 verde = mix(pasto1, pasto2, smoothstep(0.3, 0.7, a * 0.6 + b * 0.4));
	verde = mix(verde, pasto2 * vec3(1.12, 1.03, 0.85), z.a * 0.55);
	verde *= mix(1.0, 0.62, smoothstep(0.25, 0.8, z.r + mov));
	float t = smoothstep(0.50, 0.66, b * 0.55 + c * 0.25 + a * 0.2 + 0.05) * seco;
	t = max(t, smoothstep(0.35, 0.65, z.g + mov * 0.8));
	t = max(t, 0.45 * smoothstep(0.35, 0.8, z.r + mov));
	t = max(t, smoothstep(0.12, 0.38, z.b + mov * 0.3));
	// Orilla de barro: donde el suelo baja al agua
	float barro = smoothstep(0.004, -0.045, p.y + (c - 0.5) * 0.05) * step(abs(p.x), 60.0);
	vec2 senda = texture(sendas, p.xz / lados + 0.5).rg * borde.x * borde.y;
	float pisado = smoothstep(0.25, 0.75, senda.r + mov * 0.7);
	t = max(t, max(barro, pisado * 0.92));
	float r = smoothstep(0.80, 0.62, n.y + (b - 0.5) * 0.35) + smoothstep(7.0, 16.0, p.y + (b - 0.5) * 9.0) * 0.6;
	r = clamp(r, 0.0, 1.0);
	vec3 col = verde * color(pasto, p.xz, lejos);
	col = mix(col, tierra * color(tierra_t, p.xz, lejos), t);
	vec3 pared = piedra * mix(color(roca, p.xz * 0.6, lejos), color(roca, vec2(p.x + p.z, p.y * 1.4) * 0.25, lejos), 0.6);
	if (laderas > 0.0) {
		// Capas de piedra, algo torcidas, y la tierra que se junta en los escalones
		float alto = p.y + (a - 0.5) * 1.6 + (b - 0.5) * 0.5;
		float capa = texture(ruido, vec2(alto * 0.16, 0.37 + a * 0.10)).r;
		float fina = texture(ruido, vec2(alto * 0.55 + c * 0.04, 0.71 + p.x * 0.006 + p.z * 0.006)).r;
		float grieta = texture(ruido, vec2((p.x + p.z) * 0.55, p.y * 0.10 + 0.2)).r;
		// La piedra, vista de frente en cada cara, para que no se estire en lo parado
		vec3 tri = pow(abs(n), vec3(4.0));
		tri /= tri.x + tri.y + tri.z;
		pared = piedra * (color(roca, p.zy * 1.1, lejos) * tri.x + color(roca, p.xz * 1.1, lejos) * tri.y + color(roca, p.xy * 1.1, lejos) * tri.z);
		pared *= 0.55 + 0.45 * (color(roca, p.zy * 0.4, 0.0) * tri.x + color(roca, p.xz * 0.4, 0.0) * tri.y + color(roca, p.xy * 0.4, 0.0) * tri.z) / 0.8;
		pared = mix(vec3(dot(pared, vec3(0.33))) * vec3(1.12, 0.98, 0.86), pared, 0.72) * 0.86;
		pared *= mix(vec3(0.74, 0.68, 0.66), vec3(1.14, 1.07, 0.98), smoothstep(0.36, 0.64, capa)) * mix(1.0, 0.70 + 0.5 * smoothstep(0.38, 0.62, fina), 0.35 + 0.6 * smoothstep(0.4, 0.6, b));
		pared *= 0.84 + 0.24 * smoothstep(0.30, 0.55, grieta);
		r = max(r, smoothstep(0.90, 0.74, n.y + (c - 0.5) * 0.25) * smoothstep(0.10, 0.30, p.y));
	}
	col = mix(col, pared, r);
	col *= 0.78 + 0.44 * mix(c, b, lejos);
	col *= 1.0 - 0.45 * smoothstep(0.3, 0.62, z.b + mov * 0.2);
	col *= 1.0 - 0.42 * barro;
	col *= 1.0 - (0.10 * pisado + 0.30 * senda.g * smoothstep(0.38, 0.62, c * 0.6 + b * 0.4 + senda.g * 0.12));
	if (sal > 0.0) {
		// Costra blanca partida en placas, con el borde levantado y la grieta oscura
		vec2 q = p.xz * 1.35 + (vec2(b, a) - 0.5) * 0.9;
		float g = placas(q);
		float ve = sal * (1.0 - smoothstep(26.0, 60.0, d));
		float costra = sal * (1.0 - 0.75 * t) * smoothstep(0.26, 0.46, a * 0.5 + b * 0.5) * (1.0 - r);
		col = mix(col, vec3(0.56, 0.55, 0.525) * (0.80 + 0.40 * c), 0.86 * costra);
		float filo = 0.012 + d * 0.0011;
		col *= 1.0 + 0.30 * ve * costra * (1.0 - smoothstep(0.05, 0.13, g));
		col *= 1.0 - 0.52 * ve * (0.35 + 0.65 * costra) * (1.0 - smoothstep(filo, filo * 2.4, g));
	}
	float charco = 0.0;
	if (mojado > 0.0) {
		col *= mix(1.0, mix(0.82, 0.62, t), mojado);
		charco = mojado * smoothstep(0.52, 0.58, b * 0.6 + a * 0.25 + 0.15 * z.g + 0.12 * t) * smoothstep(0.95, 0.99, n.y) * (1.0 - z.b);
	}
	if (nieve > 0.0) {
		// Más fina donde hay tierra pisada, monte u orilla; en lo parado se ve la piedra
		float hay = 0.84 - 0.35 * z.g - 0.25 * z.r - 0.75 * smoothstep(0.1, 0.5, z.b) + (b - 0.5) * 1.1 + (a - 0.5) * 0.5 + (c - 0.5) * 0.6;
		hay *= smoothstep(0.55, 0.85, n.y + (c - 0.5) * 0.2);
		col = mix(col * 0.85, vec3(0.47, 0.51, 0.575) * (0.88 + 0.24 * c), nieve * smoothstep(0.25, 0.75, hay));
	}
	//RICO_COLOR
	// La cuadrícula: apenas una huella, y un poco más marcada en el borde del campo
	vec2 g = p.xz + medio;
	vec2 dentro = step(vec2(-0.03), g) * step(g, medio * 2.0 + 0.03);
	vec2 f = abs(fract(g + 0.5) - 0.5);
	float ancho = 0.012 + d * 0.0007;
	float linea = 1.0 - smoothstep(ancho * 0.6, ancho * 1.6, min(f.x, f.y));
	vec2 orla = min(abs(g), abs(g - medio * 2.0));
	float marco = 1.0 - smoothstep(ancho, ancho * 2.4, min(orla.x, orla.y));
	col *= 1.0 - (0.13 * linea + 0.2 * marco) * dentro.x * dentro.y * cuadricula;
	// La sombra de las nubes, que cruza el campo
	col *= 1.0 - sombra_nubes * smoothstep(0.48, 0.62, texture(ruido, (p.xz + TIME * vec2(0.55, 0.2)) * 0.011).r);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	vec3 rel = mix(texture(pasto_n, p.xz * 0.42).rgb, texture(tierra_n, p.xz * 0.42).rgb, t);
	rel = mix(rel, texture(roca_n, p.xz * 0.25).rgb, r) * 2.0 - 1.0;
	// La luz del suelo, más pareja que la forma: si no, el lado de la sombra queda negro
	vec3 nn = normalize(mix(vec3(0.0, 1.0, 0.0), n, max(0.82 + 0.18 * lejos, r)) + vec3(rel.x, 0.0, -rel.y) * mix(0.75, 0.25, lejos));
	if (laderas > 0.0) {
		vec3 rl = texture(roca_n, vec2(p.x + p.z, p.y) * 0.45).rgb * 2.0 - 1.0;
		vec3 costado = normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0001));
		nn = normalize(nn + r * (1.0 - n.y) * 1.5 * (costado * rl.x + vec3(0.0, 1.0, 0.0) * rl.y));
	}
	//RICO_LUZ
	if (mojado > 0.0) {
		float rasante = pow(1.0 - clamp(normalize(CAMERA_POSITION_WORLD - p).y, 0.0, 1.0), 2.0);
		float cae = d < 24.0 ? gotas(p.xz * 2.2) * (1.0 - smoothstep(12.0, 24.0, d)) : 0.0;
		ALBEDO *= 1.0 - 0.45 * charco;
		EMISSION = reflejo * (charco * (0.20 + 0.80 * rasante) + cae * (0.07 + 0.22 * charco));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}"
const MARCA := "
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec4 color : source_color;
uniform vec4 fondo : source_color;
void fragment() {
	// Un cuadrado de esquinas redondeadas, con el fondo más lleno hacia el borde
	vec2 q = abs(UV - 0.5) - vec2(0.36);
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 0.1;
	float s = fwidth(d) + 0.001;
	float dentro = 1.0 - smoothstep(-s, s, d);
	float filo = smoothstep(-0.045 - s, -0.045 + s, d) * dentro;
	ALBEDO = mix(fondo.rgb, color.rgb, filo);
	ALPHA = max(filo * color.a, dentro * fondo.a * (0.75 + 0.9 * smoothstep(-0.3, 0.0, d)));
}"
## El agua es plana y el terreno baja: lo hondo que está el fondo viene en el color de cada punto.
const AGUA := "
shader_type spatial;
render_mode blend_mix, depth_draw_never;
global uniform float mojado;
#GOTAS
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float hondo = COLOR.r;
	float o1 = texture(ruido, p.xz * 0.16 + vec2(TIME * 0.018, TIME * 0.006)).r;
	float o2 = texture(ruido, p.xz * 0.31 - vec2(TIME * 0.012, -TIME * 0.015)).r;
	float o3 = texture(ruido, p.xz * 1.1 + vec2(TIME * 0.05, 0.0)).r;
	float h = smoothstep(0.0, 0.12, hondo);
	vec3 col = mix(vec3(0.12, 0.15, 0.10), vec3(0.025, 0.10, 0.125), h);
	float espuma = smoothstep(0.022, 0.0, hondo + (o3 - 0.5) * 0.03) * smoothstep(0.4, 0.6, o3);
	col += vec3(0.5) * espuma * 0.6;
	if (mojado > 0.0) col += vec3(0.16) * mojado * gotas(p.xz * 2.2) * (1.0 - smoothstep(12.0, 24.0, distance(p, CAMERA_POSITION_WORLD)));
	ALBEDO = col;
	ALPHA = smoothstep(-0.004, 0.012, hondo) * mix(0.55, 0.93, h);
	vec2 dn = vec2(dFdx(o1 + o2 + o3 * 0.4), dFdy(o1 + o2 + o3 * 0.4));
	NORMAL = normalize(NORMAL + vec3(-dn.x, dn.y, 0.0) * 2.5 * min(1.0, 14.0 / length(VERTEX)));
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}"
const CIELO := "
shader_type sky;
uniform vec3 arriba : source_color;
uniform vec3 horizonte : source_color;
uniform vec3 suelo : source_color;
uniform vec3 gris : source_color;
uniform float nubes = 0.0;
uniform float cumulos = 0.0;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
//RICO_CIELO
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(horizonte, arriba, pow(clamp(y * 1.9, 0.0, 1.0), 0.6));
	if (y > 0.01) {
		vec2 u = EYEDIR.xz / (y + 0.12) * 0.055;
		float n = texture(ruido, u).r * 0.65 + texture(ruido, u * 3.1 + 0.3).r * 0.35;
		float nube = smoothstep(0.50, 0.72, n) * smoothstep(0.01, 0.16, y);
		c = mix(c, mix(vec3(0.96, 0.95, 0.93), horizonte * 0.86, smoothstep(0.6, 0.85, n)), nube * 0.85);
	}
	if (cumulos > 0.0 && y > 0.01) {
		// Nubes gordas, con la panza en sombra, que se mueven
		vec2 u = EYEDIR.xz / (y + 0.16) * 0.16 + TIME * vec2(0.0022, 0.0006);
		float n = texture(ruido, u).r * 0.6 + texture(ruido, u * 2.6 + 0.3).r * 0.28 + texture(ruido, u * 7.0).r * 0.12;
		float arriba_n = texture(ruido, u * 0.985).r * 0.6 + texture(ruido, u * 2.56 + 0.3).r * 0.28 + texture(ruido, u * 6.9).r * 0.12;
		float nube = smoothstep(0.52, 0.64, n) * smoothstep(0.0, 0.09, y);
		vec3 blanco = mix(vec3(0.55, 0.62, 0.74), vec3(1.12, 1.07, 0.98), clamp(0.55 + (n - arriba_n) * 9.0 - (n - 0.64) * 1.6, 0.0, 1.0));
		c = mix(c, blanco, nube);
	}
	//RICO_FOTO
	if (LIGHT0_ENABLED) c += LIGHT0_COLOR * pow(max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0), 350.0) * 0.8;
	if (nubes > 0.0) {
		vec2 v = EYEDIR.xz / (max(y, 0.0) + 0.25) * 0.05;
		float n = texture(ruido, v).r * 0.65 + texture(ruido, v * 2.7 + 0.2).r * 0.35;
		c = mix(c, gris * (0.72 + 0.5 * n), nubes);
	}
	COLOR = mix(suelo, c, smoothstep(-0.03, 0.0, y));
}"
const ORILLA := 15  # casillas que el agua sigue afuera del tablero
const COLORES := {
	"mover": Color(0.75, 1.0, 0.7, 0.75), "elegida": Color(1.0, 0.9, 0.45, 1.0), "atacar": Color(1.0, 0.2, 0.12, 0.95),
	"amenaza": Color(1.0, 0.5, 0.2, 0.6), "ubicar": Color(0.55, 0.8, 1.0, 0.7),
	"tiro": Color(1.0, 0.62, 0.15, 0.7), "mover_tiro": Color(0.75, 1.0, 0.7, 0.9),
	"entrada": Color(1.0, 0.82, 0.25, 0.95), "romper": Color(1.0, 0.45, 0.1, 0.95),
	"vivo": Color(0.15, 1.0, 0.85, 0.9), "viene": Color(1.0, 0.12, 0.62, 0.95),
}
## Las casillas adonde se puede mover y también disparar: borde verde y fondo naranja.
const FONDOS := {"tiro": Color(1.0, 0.6, 0.12, 0.34), "mover_tiro": Color(1.0, 0.6, 0.12, 0.34)}

## Cómo se ve cada terreno: colores del pasto y de la tierra, cuánta tierra asoma, altura de los
## cerros del fondo, cuánta vegetación hay alrededor y cuántas rocas (una cada tantas plantas).
## arbolado: cuánto monte hay a lo lejos. alto_pasto: cuánto más crece el pasto.
const PAISAJES := {
	"valle": {pasto1 = Color(.115, .165, .035), pasto2 = Color(.235, .27, .075), tierra = Color(.33, .25, .12), seco = .55, cerros = 1.0, piedra = Color(.30, .24, .17), plantas = 260, rocas = 9},
	"lomas": {pasto1 = Color(.17, .19, .05), pasto2 = Color(.32, .30, .10), tierra = Color(.36, .27, .13), seco = .6, cerros = .75, hojas = Color(1.08, 1.0, .8), plantas = 200, rocas = 9},
	"quebrada": {pasto1 = Color(.25, .165, .095), pasto2 = Color(.36, .245, .145), tierra = Color(.33, .17, .105), seco = .8, cerros = 1.35, piedra = Color(.40, .21, .125), pasto = .45, hojas = Color(1.1, .95, .75), plantas = 190, rocas = 3},
	"monte": {pasto1 = Color(.06, .115, .03), pasto2 = Color(.13, .20, .05), tierra = Color(.20, .15, .07), seco = .5, cerros = .55, hojas = Color(.8, .95, .75), pasto = 1.3, plantas = 480, rocas = 30},
	"salina": {pasto1 = Color(.36, .34, .295), pasto2 = Color(.46, .445, .40), tierra = Color(.30, .25, .19), seco = .35, cerros = .8, piedra = Color(.33, .28, .25), pasto = .025, plantas = 10, rocas = 3, arbolado = .05, sal = 1.0},
	"bañado": {pasto1 = Color(.09, .16, .04), pasto2 = Color(.19, .27, .07), tierra = Color(.17, .13, .07), seco = .7, cerros = .15, hojas = Color(.9, 1.05, .85), pasto = 1.3, plantas = 210, rocas = 40},
	"llano": {pasto1 = Color(.265, .25, .10), pasto2 = Color(.41, .355, .165), tierra = Color(.40, .30, .15), seco = .4, cerros = .12, hojas = Color(1.1, 1.0, .75), pasto = 1.25, alto_pasto = 1.6, plantas = 22, rocas = 14, arbolado = .3},
}
## Qué árboles salen en cada terreno (los números de Naturaleza.arbol; a la orilla del agua, sauces).
const ESPECIES := {
	"lomas": [0, 1, 2, 0, 1, 2, 0, 5], "quebrada": [2, 2, 5, 0], "monte": [0, 1, 1, 0, 6, 1, 0, 2], "llano": [0, 2, 0, 2, 5, 0], "salina": [2, 5], "bañado": [0, 1, 4, 4, 6, 0],
}
const SAUCE := 4
## Dirección y color del sol, y colores del cielo (arriba, horizonte) y de la bruma.
const HORAS := {
	"noche": {sol = Vector3(-38, -58, 0), luz = Color("9fb8e6"), fuerza = 1.1, cielo = Color("1c2a42"), horizonte = Color("3a4b68"), bruma = Color("1d2a40"), densidad = .008},
	"valle": {sol = Vector3(-46, -38, 0), luz = Color("ffe7c2"), fuerza = 1.5, cielo = Color("5d8fc0"), horizonte = Color("e2d6bd"), bruma = Color("d9c9ab"), densidad = .006},
	"mañana": {sol = Vector3(-34, 48, 0), luz = Color("fff0dc"), fuerza = 1.35, cielo = Color("7fb0d8"), horizonte = Color("e6e6df"), bruma = Color("dfe3e0"), densidad = .007},
	"mediodía": {sol = Vector3(-66, -30, 0), luz = Color("fff8ea"), fuerza = 1.6, cielo = Color("4a86c4"), horizonte = Color("cfdde2"), bruma = Color("cfd6d2"), densidad = .004},
	"tarde": {sol = Vector3(-27, -58, 0), luz = Color("ffd8ab"), fuerza = 1.5, cielo = Color("6a78a8"), horizonte = Color("f0b98a"), bruma = Color("e3b088"), densidad = .009},
}

static var hora := "valle"
static var rico: bool:  # la estética realista; ver opciones.gd
	get: return Opciones.rico
static var clima := "sol"  # uno de Clima.CLIMAS
static var _de: Array = []  # de qué tablero son las alturas
static var _cauces: Array[Vector2] = []  # por dónde sale el río del tablero: el lado (-1 o 1) y la z
static var _alturas := PackedFloat32Array()  # el suelo cerca del tablero, punto por punto
static var _na := 0
static var _nb := 0
static var _afuera := {}  # las casillas de cerro de afuera del tablero
static var _con_puente := false
static var _firme := {}  # casillas que tienen que ser planas
static var _ondas: FastNoiseLite
static var _cumbres: FastNoiseLite
static var _suelo_de := []  # el terreno que tenían esas alturas
static var _huellas: Array[Dictionary] = []  # caminos: por dónde pasan (x), a qué altura del campo cruzan (z), ancho y ruedas
static var _pisado := PackedByteArray()  # los mismos caminos, dibujados: lo que va a la placa
static var _pisado_lados := Vector2i.ONE
static var _ocupa: Array[Vector3] = []  # casas y corrales de afuera del tablero: x, z y radio
static var _estorbos := {}  # casilla -> troncos y piedras: Vector3(x, z, radio)
var _marcas := {}
var _claros: Image
var _claros_tex: ImageTexture
var _edificios := {}  # casilla -> lo que hay dibujado en la ciudad
var _sueltos: Array[Dictionary] = []  # los animales de los corrales: se corren si llega la tropa
var _materiales := {}
var _puente: Array[Node] = []
var _ruido: NoiseTexture2D


## La mitad del tablero, en casillas. El centro del tablero es el origen.
static func medio() -> Vector2:
	return Vector2(Reglas.ANCHO, Reglas.ALTO) / 2


static func centro(c: Vector2i) -> Vector3:
	var p := Vector3(c.x + .5 - Reglas.ANCHO / 2.0, 0, c.y + .5 - Reglas.ALTO / 2.0)
	p.y = altura(p.x, p.z) + azotea(c)
	return p


## Lo que suma la casa que hay en esa casilla: la tropa se para en la azotea.
static func azotea(c: Vector2i) -> float:
	if not Reglas.adentro(c):
		return 0.0
	if Reglas.terreno(c) == "U":
		return PUENTE_Y - altura(c.x + .5 - medio().x, c.y + .5 - medio().y)
	return Figuras.PISO_CASA if Reglas.es_casa(c) else 0.0


## Dónde pisa alguien parado en ese punto: el suelo, la azotea, el puente o la pirca que está pasando.
static func piso(x: float, z: float) -> float:
	var c := casilla(Vector3(x, 0, z))
	if not Reglas.adentro(c):
		return altura(x, z)
	match Reglas.terreno(c):
		"U":
			return PUENTE_Y
		"H", "T":
			return centro(c).y  # la azotea es plana aunque la calle suba
		"P":
			return altura(x, z) + _pared(c, x, z)
	for d: Vector2i in Reglas.DIR:
		if Reglas.adentro(c + d) and Reglas.terreno(c + d) == "P":
			return altura(x, z) + _pared(c + d, x, z)
	return altura(x, z)


## Cuánto hay que levantar los pies para pasar por arriba de la pared de una pirca.
static func _pared(c: Vector2i, x: float, z: float) -> float:
	var o := Vector2(x, z) + medio() - Vector2(c) - Vector2(.5, .5)
	var h := 0.0
	for d: Vector2i in Reglas.DIR:
		if Reglas.adentro(c + d) and Reglas.terreno(c + d) == "P":
			continue
		if absf(o.x * d.y) + absf(o.y * d.x) < .5:
			h = maxf(h, 1 - smoothstep(.05, .16, absf(o.x * d.x + o.y * d.y - .47)))
	return h * .23


## Corre un punto para que nadie quede adentro de un tronco o de una piedra.
static func esquivar(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	if Reglas.CERROS:  # ni trepado a la ladera
		var en := casilla(Vector3(x, 0, z))
		var medio_ := Vector2(en) + Vector2(.5, .5) - medio()
		var y := altura(medio_.x, medio_.y)
		for i in 5:
			if altura(p.x, p.y) < y + .16:
				break
			p = p.lerp(medio_, .3)
	if _estorbos.is_empty():
		return p
	var c := casilla(Vector3(x, 0, z))
	for q in [c, c + Vector2i(1, 0), c - Vector2i(1, 0), c + Vector2i(0, 1), c - Vector2i(0, 1)]:
		for e: Vector3 in _estorbos.get(q, []):
			var d := p - Vector2(e.x, e.y)
			if d.length() < e.z:
				p = Vector2(e.x, e.y) + (d.normalized() if d.length() > .001 else Vector2.RIGHT) * e.z
	return p


static func casilla(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x + Reglas.ANCHO / 2.0), floori(p.z + Reglas.ALTO / 2.0))


## La altura del suelo dibujado en ese punto: sobre el mismo triángulo, para que nada se hunda ni flote.
static func altura(x: float, z: float) -> float:
	if not is_same(_de, Reglas.MAPA):
		_medir()
	var u := (x + medio().x + MARGEN) / PASO
	var v := (z + medio().y + MARGEN) / PASO
	if u < 0 or v < 0 or u >= _na - 1 or v >= _nb - 1:
		return _relieve(x, z)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var q := j * _na + i
	if u + v <= 1:
		return _alturas[q] + (_alturas[q + 1] - _alturas[q]) * u + (_alturas[q + _na] - _alturas[q]) * v
	return _alturas[q + _na + 1] + (_alturas[q + _na] - _alturas[q + _na + 1]) * (1 - u) + (_alturas[q + 1] - _alturas[q + _na + 1]) * (1 - v)


## Hacia dónde mira el suelo.
static func pendiente(x: float, z: float) -> Vector3:
	return Vector3(altura(x - .15, z) - altura(x + .15, z), .3, altura(x, z - .15) - altura(x, z + .15)).normalized()


static func _medir() -> void:
	var antes := _de
	_de = Reglas.MAPA
	# Al caerse una casa o una barricada el tablero cambia, pero el suelo no
	var que := [Reglas.TERRENO, Reglas.CERROS, Reglas.ESCENARIO, rico]
	if que == _suelo_de and antes.size() == _de.size() and _alturas and _mismo_suelo(antes, _de):
		return
	_suelo_de = que
	PASO = .125 if Reglas.CERROS else .2
	_cauces.clear()
	_afuera.clear()
	_con_puente = Reglas.MAPA.any(func(f: String): return "U" in f)
	_firme.clear()
	_estorbos.clear()
	for j in Reglas.ALTO:
		for i in [0, Reglas.ANCHO - 1]:
			if Reglas.MAPA[j][i] in ["W", "V"] and Reglas.TERRENO != "bañado":
				_cauces.append(Vector2(-1 if i == 0 else 1, j + .5 - medio().y))
		for i in Reglas.ANCHO:
			if Reglas.MAPA[j][i] in ["H", "T", "X", "S", "E", "U"] or Reglas.en_ciudad(Vector2i(i, j)):
				_firme[Vector2i(i, j)] = true
	_ondas = FastNoiseLite.new()
	_ondas.seed = hash(Reglas.MAPA) % 1000
	_ondas.frequency = .16
	_cumbres = FastNoiseLite.new()
	_cumbres.seed = 40 + hash(Reglas.TERRENO) % 100
	_cumbres.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_cumbres.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_cumbres.fractal_octaves = 4
	_cumbres.frequency = .011
	_na = roundi((Reglas.ANCHO + MARGEN * 2) / PASO) + 1
	_nb = roundi((Reglas.ALTO + MARGEN * 2) / PASO) + 1
	_alturas.resize(_na * _nb)
	for j in _nb:
		for i in _na:
			_alturas[j * _na + i] = _relieve(i * PASO - medio().x - MARGEN, j * PASO - medio().y - MARGEN)


static func _mismo_suelo(a: Array, b: Array) -> bool:
	for j in a.size():
		if a[j].length() != b[j].length():
			return false
		for i in a[j].length():
			if a[j][i] != b[j][i] and not (a[j][i] in ["H", "T", "X", "S", "."] and b[j][i] in ["H", "T", "X", "S", "."]):
				return false
	return true


## Qué hay en una casilla; afuera del tablero sigue el río y nada más.
static func _letra(c: Vector2i) -> String:
	if Reglas.adentro(c):
		return Reglas.MAPA[c.y][c.x]
	if Reglas.CERROS:
		if not _afuera.has(c):
			_afuera[c] = "R" if _al_cerro(c.x + .5 - medio().x, c.y + .5 - medio().y) > 0 else "."
		return _afuera[c]
	if _cauces and c.y >= 0 and c.y < Reglas.ALTO:
		var t: String = Reglas.MAPA[c.y][clampi(c.x, 0, Reglas.ANCHO - 1)]
		return "W" if t in ["W", "V"] else "."
	return "."


## Afuera del tablero el río hace curvas: cuánto se corre en ese punto. El shader del suelo hace la misma cuenta.
const MEANDRO := 1.5


static func _curva(x: float) -> float:
	var f := maxf(0, absf(x) - medio().x)
	return MEANDRO * smoothstep(0, 5, f) * sin(f * .32) * signf(x) if _cauces else 0.0


## Entre cerros: cuánto falta (negativo) o cuánto se entró en la ladera que cierra el campo por los costados. Para el fondo
## el paso se abre y dobla; para el lado de la cámara se abre enseguida, así no tapa.
static func _al_cerro(x: float, z: float) -> float:
	var atras := maxf(0, -z - medio().y)
	var frente := maxf(0, z - medio().y)
	return absf(x - sin(atras * .16) * minf(atras, 9) * .45) - medio().x - atras * .16 - frente * .75


## Lo que suben las laderas en ese punto. cubre: de 0 a 1, cuántas de las casillas de alrededor son cerro.
static func _ladera(x: float, z: float, cubre: float) -> float:
	var entra := _al_cerro(x, z)
	var k := smoothstep(.41, .74, cubre)  # la casilla de al lado queda llana
	if k <= 0 and entra < 0:
		return 0.0
	var cerca := 1 - smoothstep(3.0, 7.0, entra)  # más lejos el suelo tiene menos puntos: ahí va liso
	var tosco := _ondas.get_noise_2d(x * 5 + 40, z * 5) * cerca
	var h := k * (1.02 + .55 * smoothstep(-2.2, .4, entra) + .45 * _ondas.get_noise_2d(x * 2.4, z * 2.4) + .26 * tosco)
	h += smoothstep(.4, 5.5, entra + tosco * .8) * 2.6 + smoothstep(4, 20, entra) * 5.5
	# Escalones: las capas de piedra más dura quedan salidas
	var alto := .46 + .1 * _ondas.get_noise_2d(x * .7, z * .7)
	var q := h / alto + _ondas.get_noise_2d(x * 1.3 + 7, z * 1.3) * .8
	return maxf(0, h + (smoothstep(.22, .78, q - floorf(q)) - (q - floorf(q))) * alto * .72 * smoothstep(.1, .5, h) * cerca + (1 - cerca) * 1.3 * _ondas.get_noise_2d(x * .9, z * .9))


## La forma del terreno. Las casillas de loma y de agua se mezclan con las de al lado, así salen redondeadas.
static func _relieve(x: float, z: float) -> float:
	var g := Vector2(x, z - _curva(x)) + medio()
	var fuera := Vector2(maxf(0, absf(x) - medio().x), maxf(0, absf(z) - medio().y)).length()
	var loma := 0.0
	var agua := 0.0
	var vado := 0.0
	var firme := 0.0
	var cerro := 0.0
	var rampa := 0.0
	var al_cerro := _al_cerro(x, z) if Reglas.CERROS else 0.0
	var entre_cerros := Reglas.CERROS and fuera < 60 and al_cerro > -2
	if Reglas.CERROS and al_cerro > 2:
		cerro = 1.0
	elif fuera < 1.5 or entre_cerros or (_cauces and absf(z) < medio().y + 1.5 + MEANDRO):
		var c := Vector2i(floori(g.x), floori(g.y))
		var fx := g.x - c.x - .5
		var fy := g.y - c.y - .5
		var px := [.5 * (.5 - fx) * (.5 - fx), .75 - fx * fx, .5 * (.5 + fx) * (.5 + fx)]
		var py := [.5 * (.5 - fy) * (.5 - fy), .75 - fy * fy, .5 * (.5 + fy) * (.5 + fy)]
		for b in 3:
			for a in 3:
				var q := c + Vector2i(a - 1, b - 1)
				var w: float = px[a] * py[b]
				match _letra(q):
					"L": loma += w
					"W", "U": agua += w
					"R": cerro += w
					"V":
						agua += w
						vado += w
				if _firme.has(q):
					firme += w
				elif _con_puente and fuera < 1.5 and (_letra(q + Vector2i(0, 1)) == "U" or _letra(q - Vector2i(0, 1)) == "U"):
					rampa += w  # el terraplén por el que se sube al puente
	var onda := _ondas.get_noise_2d(x, z)
	var h := smoothstep(.04, .72, loma) * ALTURA_LOMA * (1 + .16 * _ondas.get_noise_2d(x * 3, z * 3))
	h += Pueblo.cuesta(z)
	h += .055 * (onda + .35) * (1 - minf(1, agua * 2)) * (1 - minf(1, firme * 1.6))
	h += smoothstep(.05, .6, rampa) * (PUENTE_Y - .01)
	if Reglas.CERROS:
		h += _ladera(x, z, cerro)
	if fuera > 0:
		var cerros: float = PAISAJES[Reglas.TERRENO].cerros
		var al_rio := smoothstep(1.2, 9.0, _al_rio(x, z)) if _cauces else 1.0
		if Reglas.TERRENO == "bañado":
			# El bañado sigue afuera: lagunas y barro
			var laguna := smoothstep(.05, .32, _ondas.get_noise_2d(x * .75 + 31, z * .75)) * smoothstep(.8, 2.2, fuera) * (1 - smoothstep(15, 24, fuera))
			agua = maxf(agua, laguna)
			h *= 1 - laguna
			al_rio = smoothstep(5, 22, fuera) * (1 - laguna)
		elif Reglas.TERRENO == "quebrada" and not Reglas.CERROS and not Reglas.ESCENA and Reglas.DEFIENDE < 0:
			# Las laderas de la quebrada, lejos del campo para no angostarlo
			h += smoothstep(3.5, 17, absf(x) - medio().x + 1.6 * onda) * (3.2 + 1.4 * onda) * al_rio
		# Cerca, ondulado y bajo; lejos, los cerros
		h += smoothstep(1, 14, fuera) * (.5 + 1.1 * cerros) * maxf(0, .35 + _ondas.get_noise_2d(x * .4 + 90, z * .4)) * al_rio
		if rico:
			# Los cerros de verdad (ver paisaje_rico.gd)
			return h + Rico.cerro(x, z) * smoothstep(16, 80, fuera) * al_rio - smoothstep(.28, .8, agua) * (.24 - .13 * minf(1, vado * 1.3))
		var lejos := smoothstep(24, 120, fuera)
		if lejos > 0:
			var cumbre := .5 + .5 * _cumbres.get_noise_2d(x, z)
			h += lejos * cerros * (3 + 30 * cumbre * cumbre) * lerpf(al_rio, 1, smoothstep(90, 170, fuera))
	return h - smoothstep(.28, .8, agua) * (.24 - .13 * minf(1, vado * 1.3))


## Distancia al río afuera del tablero, por donde sigue derecho hacia los costados.
static func _al_rio(x: float, z: float) -> float:
	z -= _curva(x)
	var m := 99.0
	for c in _cauces:
		m = minf(m, Vector2(maxf(0, medio().x - x * c.x), z - c.y).length())
	return m


## Si ahí hay agua, para no plantar nada.
static func _mojado(x: float, z: float) -> bool:
	var c := casilla(Vector3(x, 0, z))
	if Reglas.adentro(c):
		return Reglas.terreno(c) in ["W", "V", "U"]
	if Reglas.TERRENO == "bañado" and altura(x, z) < .01:
		return true
	return _cauces and _al_rio(x, z) < 1.0


func _ready() -> void:
	Clima.preparar(clima)
	if clima != "sol":
		add_child(Clima.new(clima))
	_luz()
	altura(0, 0)
	_poblar()
	_suelo()
	_vegetacion()
	if Reglas.MAPA.any(func(f: String): return "W" in f):
		_agua()
	_casillas()
	_metas()
	_claros = Image.create(Reglas.ANCHO, Reglas.ALTO, false, Image.FORMAT_RF)
	_claros_tex = ImageTexture.create_from_image(_claros)
	Naturaleza.ralear(_claros_tex, Vector2(Reglas.ANCHO, Reglas.ALTO))
	if rico:
		var x := Rico.new(self)
		add_child(x)
		x.aplastar(_claros_tex)
	if Reglas.DEFIENDE >= 0:
		_ciudad()
	else:
		_construcciones()


func _luz() -> void:
	_ruido = NoiseTexture2D.new()
	_ruido.seamless = true
	_ruido.generate_mipmaps = true
	_ruido.noise = FastNoiseLite.new()
	_ruido.noise.frequency = 0.02
	var u: Dictionary = HORAS[hora].duplicate()
	var cl: Dictionary = Clima.CLIMAS[clima]
	if cl:
		# Nublado: queda algo del color de la hora
		u.luz = (u.luz as Color).lerp(Color.WHITE, .5)
		u.fuerza *= cl.apaga
		u.bruma = (u.bruma as Color).lerp(cl.gris, .8)
		u.densidad += cl.bruma
	var s := DirectionalLight3D.new()
	s.rotation_degrees = u.sol
	s.light_color = u.luz
	s.light_energy = u.fuerza
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.directional_shadow_max_distance = 45
	s.shadow_blur = 1.2
	s.shadow_opacity = cl.get("sombra", 1.0)
	if Opciones.alta():
		# Sombras más nítidas, repartidas en cuatro tramos
		s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		s.directional_shadow_blend_splits = true
	add_child(s)
	var cielo := ShaderMaterial.new()
	cielo.shader = Rico.shader(CIELO)
	cielo.set_shader_parameter("arriba", u.cielo)
	cielo.set_shader_parameter("horizonte", u.horizonte)
	cielo.set_shader_parameter("suelo", (u.bruma as Color).darkened(.15))
	cielo.set_shader_parameter("ruido", _ruido)
	cielo.set_shader_parameter("gris", cl.get("gris", Color.WHITE))
	cielo.set_shader_parameter("nubes", cl.get("nubes", 0.0))
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = .95 * cl.get("ambiente", 1.0)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 3.0
	e.fog_enabled = true
	e.fog_light_color = u.bruma
	e.fog_density = u.densidad * .7
	e.fog_sky_affect = 0
	e.adjustment_enabled = true
	e.adjustment_saturation = cl.get("satura", 1.0)
	if Opciones.alta():
		# Sombra de contacto al pie de hombres, matas y piedras, y un resplandor en lo más brillante
		e.ssao_enabled = true
		e.ssao_radius = .35
		e.ssao_intensity = 2.2
		e.ssao_light_affect = .15
		e.glow_enabled = true
		e.glow_intensity = .45
		e.glow_bloom = .02
		e.glow_hdr_threshold = 1.1
		# El motor nuevo lava los colores y espesa la bruma: se compensa para que no quede pálido
		e.ambient_light_energy *= .68
		e.fog_density *= .4
		e.adjustment_contrast = 1.12
		e.adjustment_saturation *= 1.2
		s.light_energy *= 1.08
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	if Opciones.alta() and hora == "mañana" and clima == "sol":
		_amanecer(s, e)


## Niebla baja que se junta en el suelo y deja ver los rayos entre los árboles. Solo en Alta: la calcula la placa.
func _amanecer(s: DirectionalLight3D, e: Environment) -> void:
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = .004
	e.volumetric_fog_albedo = Color("e9e4da")
	e.volumetric_fog_anisotropy = .35  # más brillante mirando hacia el sol
	e.volumetric_fog_length = 48
	e.volumetric_fog_ambient_inject = .25
	e.volumetric_fog_sky_affect = 0
	s.light_volumetric_fog_energy = 1.5
	var m := FogMaterial.new()
	m.density = .05
	m.albedo = Color("e9e4da")
	m.height_falloff = 1.6
	m.edge_fade = .3
	m.density_texture = NoiseTexture3D.new()
	m.density_texture.width = 48; m.density_texture.height = 12; m.density_texture.depth = 48
	m.density_texture.seamless = true
	m.density_texture.noise = FastNoiseLite.new()
	m.density_texture.noise.frequency = .05
	var n := FogVolume.new()
	n.size = Vector3(Reglas.ANCHO + 26, 3.2, Reglas.ALTO + 26)
	n.position.y = .9
	n.material = m
	add_child(n)


## Malla cuadriculada que sigue la altura del terreno.
static func _tela(x0: float, z0: float, lado: float, n: int, alza: float, tope := 99.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var x := x0 + lado * i / n
			var z := z0 + lado * j / n
			st.set_uv(Vector2(i, j) / n)
			st.add_vertex(Vector3(x, minf(altura(x, z), tope) + alza, z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## Las líneas de la malla en un eje: parejas cerca del tablero y cada vez más separadas hasta el fondo.
static func _lineas(media: float) -> PackedFloat32Array:
	var cerca := PackedFloat32Array()
	var n := roundi((media + MARGEN) * 2 / PASO)
	for i in n + 1:
		cerca.append(i * PASO - media - MARGEN)
	var lejos := PackedFloat32Array()
	var x := media + MARGEN
	var paso := PASO
	while x < (Rico.LEJOS if rico else LEJOS):
		paso = minf(paso * (1.07 if rico else 1.13), 3.2 if rico else 6.0)
		x += paso
		lejos.append(x)
	var r := PackedFloat32Array()
	for i in range(lejos.size() - 1, -1, -1):
		r.append(-lejos[i])
	r.append_array(cerca)
	r.append_array(lejos)
	return r


## Una casilla plana a esa altura.
static func _llana(x: float, z: float, y: float) -> PlaneMesh:
	var m := PlaneMesh.new()
	m.center_offset = Vector3(x + .5, y, z + .5)
	m.size = Vector2.ONE
	return m


func _suelo() -> void:
	altura(0, 0)
	var xs := _lineas(medio().x)
	var zs := _lineas(medio().y)
	var ancho := xs.size()
	var v := PackedVector3Array()
	v.resize(ancho * zs.size())
	for j in zs.size():
		for i in ancho:
			v[j * ancho + i] = Vector3(xs[i], altura(xs[i], zs[j]), zs[j])
	var n := PackedVector3Array()
	n.resize(v.size())
	var idx := PackedInt32Array()
	for j in zs.size():
		for i in ancho:
			var q := j * ancho + i
			var i0 := q - 1 if i > 0 else q
			var i1 := q + 1 if i < ancho - 1 else q
			var j0 := q - ancho if j > 0 else q
			var j1 := q + ancho if j < zs.size() - 1 else q
			n[q] = Vector3((v[i0].y - v[i1].y) / (v[i1].x - v[i0].x), 1, (v[j0].y - v[j1].y) / (v[j1].z - v[j0].z)).normalized()
			if i < ancho - 1 and j < zs.size() - 1:
				idx.append_array([q, q + 1, q + ancho, q + 1, q + ancho + 1, q + ancho])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	# Qué hay en cada casilla, para que el suelo cambie de a poco
	var lados := Vector2i(Reglas.ANCHO, Reglas.ALTO) + Vector2i.ONE * ORILLA * 2
	var img := Image.create(lados.x, lados.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in lados.y:
		for x in lados.x:
			var c := Vector2i(x, y) - Vector2i.ONE * ORILLA
			var l := _letra(c)
			var dentro := Reglas.adentro(c)
			var barro := .5 if Reglas.TERRENO == "bañado" and _cerca_del_agua(c) else 0.0  # alrededor de cada laguna
			img.set_pixel(x, y, Color(1.0 if l == "B" else 0.0,
				1.0 if dentro and Reglas.en_ciudad(c) else Pueblo.calle(c.x + .5 - medio().x, c.y + .5 - medio().y) if not dentro and Reglas.DEFIENDE >= 0 else (.55 if l in ["H", "P"] else (.3 if l == "R" else 0.0)),
				1.0 if l in ["W", "V", "U"] else barro, 1.0 if l == "L" else 0.0))
	var paisaje: Dictionary = Rico.paisaje() if rico else PAISAJES[Reglas.TERRENO]
	var m := ShaderMaterial.new()
	var codigo := SUELO.replace("#GOTAS", GOTAS)
	m.shader = Rico.shader(Rico.suelo(codigo) if rico else codigo)
	if rico:
		Rico.preparar(m, clima)
	var gris: Color = Clima.CLIMAS[clima].get("gris", Color.BLACK).srgb_to_linear()
	m.set_shader_parameter("reflejo", Vector3(gris.r, gris.g, gris.b) * (.42 if rico else 1.0))
	m.set_shader_parameter("ruido", _ruido)
	m.set_shader_parameter("zonas", ImageTexture.create_from_image(img))
	m.set_shader_parameter("lados", Vector2(lados))
	m.set_shader_parameter("medio", medio())
	for k: Array in [["pasto", "pasto"], ["tierra_t", "tierra"], ["roca", "roca"], ["pasto_n", "pasto-relieve"], ["tierra_n", "tierra-relieve"], ["roca_n", "roca-relieve"]]:
		m.set_shader_parameter(k[0], load(TEX + k[1] + ".webp"))
	for k in ["pasto1", "pasto2", "tierra", "piedra"]:
		var c: Color = paisaje.get(k, Color(.30, .25, .19))
		m.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("seco", paisaje.seco)
	m.set_shader_parameter("sal", paisaje.get("sal", 0.0))
	m.set_shader_parameter("laderas", float(Reglas.CERROS))
	m.set_shader_parameter("sendas", _dibujar_sendas(lados))
	if Reglas.ESCENA:
		m.set_shader_parameter("cuadricula", 0.0)
	elif paisaje.has("sal"):
		m.set_shader_parameter("cuadricula", .4)  # sobre el blanco se marcaba demasiado
	m.set_shader_parameter("meandro", MEANDRO if _cauces else 0.0)
	var s := MeshInstance3D.new()
	s.mesh = malla
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)


## Los caminos del campo, vistos de arriba: la tierra pisada y el surco de las ruedas.
func _dibujar_sendas(lados: Vector2i) -> ImageTexture:
	var ancho := lados.x * POR_CASILLA if _huellas or _ocupa else 1
	var alto := lados.y * POR_CASILLA if _huellas or _ocupa else 1
	var b := PackedByteArray()
	b.resize(ancho * alto * 2)
	for s in _huellas:
		for j in alto:
			var z := (j + .5) / POR_CASILLA - lados.y / 2.0
			var x := _senda_x(s, z)
			var orilla := 1 - smoothstep(lados.y / 2.0 - 5, lados.y / 2.0, absf(z))
			for i in range(maxi(0, int((x - s.ancho + lados.x / 2.0) * POR_CASILLA)), mini(ancho, int((x + s.ancho + lados.x / 2.0) * POR_CASILLA) + 1)):
				var d := absf((i + .5) / POR_CASILLA - lados.x / 2.0 - x)
				var q := (j * ancho + i) * 2
				b[q] = maxi(b[q], int(255 * (1 - smoothstep(s.ancho * .25, s.ancho, d)) * orilla))
				b[q + 1] = maxi(b[q + 1], int(255 * (1 - smoothstep(.015, .075, absf(d - .15))) * orilla))
	for o in _ocupa:
		for j in range(maxi(0, int((o.y - o.z + lados.y / 2.0) * POR_CASILLA)), mini(alto, int((o.y + o.z + lados.y / 2.0) * POR_CASILLA))):
			for i in range(maxi(0, int((o.x - o.z + lados.x / 2.0) * POR_CASILLA)), mini(ancho, int((o.x + o.z + lados.x / 2.0) * POR_CASILLA))):
				var d := Vector2((i + .5) / POR_CASILLA - lados.x / 2.0 - o.x, (j + .5) / POR_CASILLA - lados.y / 2.0 - o.y).length()
				var q := (j * ancho + i) * 2
				b[q] = maxi(b[q], int(235 * (1 - smoothstep(o.z * .5, o.z, d))))
	_pisado = b
	_pisado_lados = lados
	return ImageTexture.create_from_image(Image.create_from_data(ancho, alto, false, Image.FORMAT_RG8, b))


## Por dónde va un camino a esa altura del campo: derecho donde cruza y con vueltas al alejarse.
static func _senda_x(s: Dictionary, z: float) -> float:
	var d: float = absf(z - s.z)
	return s.x + sin((z - s.z) * .42) * .75 * smoothstep(.8, 6, d) + sin(z * .19 + s.x) * maxf(0, d - 6) * .12


static func _en_senda(x: float, z: float) -> bool:
	if _huellas.is_empty():
		return false
	var i := int((x + _pisado_lados.x / 2.0) * POR_CASILLA)
	var j := int((z + _pisado_lados.y / 2.0) * POR_CASILLA)
	if i < 0 or j < 0 or i >= _pisado_lados.x * POR_CASILLA or j >= _pisado_lados.y * POR_CASILLA:
		return false
	return _pisado[(j * _pisado_lados.x * POR_CASILLA + i) * 2] > 150


static func _en_casa(x: float, z: float, margen := 0.0) -> bool:
	for o in _ocupa:
		if Vector2(x - o.x, z - o.y).length() < o.z + margen:
			return true
	return false


## Lo que hizo la gente: caminos, casas, corrales y animales. Va antes que el suelo y las plantas, que le hacen lugar.
func _poblar() -> void:
	_huellas.clear()
	_ocupa.clear()
	if Reglas.ESCENA or Reglas.DEFIENDE >= 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(Reglas.MAPA) + 5
	var campo := Reglas.ESCENARIO
	var lado := -1.0 if r.randf() < .5 else 1.0
	# El camino baja al vado o al puente
	if Reglas.TERRENO != "bañado":
		for y in Reglas.ALTO:
			var fila: String = Reglas.MAPA[y]
			for l in ["V", "U"]:
				if l in fila:
					_huellas.append({x = (fila.find(l) + fila.rfind(l) + 1) / 2.0 - medio().x, z = y + .5 - medio().y, ancho = .8 if l == "V" else .7})
	if campo == "posta":
		_huellas.append({x = 0.0, z = 0.0, ancho = .75})
	elif campo == "hacienda":
		_huellas.append({x = -1.5, z = 0.0, ancho = .7})
	var pon := func(malla: Mesh, x: float, z: float, giro: float, tam: float, baja := .03) -> MeshInstance3D:
		var n := MeshInstance3D.new()
		n.mesh = malla
		n.position = Vector3(x, altura(x, z) - baja, z)
		n.rotation.y = giro
		n.scale = Vector3.ONE * tam
		_nevar(n)
		add_child(n)
		return n
	var animal := func(que: String, x: float, z: float) -> MeshInstance3D:
		var malla: Mesh = Rural.caballo(r.randi() % 5) if que == "caballo" else Figuras.bicho(que)
		var n: MeshInstance3D = pon.call(malla, x, z, r.randf() * TAU, Rural.TAM * r.randf_range(.94, 1.05), .0)
		n.material_override = Rural.pelo()
		return n
	if campo == "posta" or campo == "hacienda":
		# De un lado la casa grande, del otro el corral
		var gx := lado * (medio().x + 2.3)
		if campo == "hacienda":
			_ocupa.append(Vector3(gx, -4.3, 2.7))
			pon.call(Rural.estancia(), gx, -4.3, -lado * .55, 1.0, .06)
			_ocupa.append(Vector3(gx - lado * .2, -1.6, .8))
			pon.call(Rural.pozo(), gx - lado * .2, -1.6, .3, 1.1)
			var omb := pon.call(Naturaleza.arbol(0), gx + lado * 2.4, -1.3, 1.0, 2.7) as MeshInstance3D
			omb.material_override = null
		else:
			_ocupa.append(Vector3(gx, -2.6, 2.1))
			pon.call(Figuras.rancho(), gx, -2.6, -lado * .5, .9, .06)
			_ocupa.append(Vector3(gx - lado * .5, .6, 1.3))
			pon.call(Figuras.carreta(), gx - lado * .5, .6, -lado * 1.0, Rural.TAM)
		var cx := -lado * (medio().x + 2.7)
		_ocupa.append(Vector3(cx, -2.0, 2.3))
		pon.call(Rural.corral(3.2, 2.4), cx, -2.0, lado * .3, 1.0)
		for i in 7:
			animal.call("vaca" if campo == "hacienda" else "caballo", cx + (i % 3 - 1) * .85 + r.randf_range(-.15, .15), -2.0 + (i / 3 - 1) * .62 + r.randf_range(-.12, .12))
		# Y en los corrales de piedra del campo
		var k := 0
		for y in Reglas.ALTO:
			for x in Reglas.ANCHO:
				if Reglas.MAPA[y][x] == "P":
					k += 1
					if k % 4 == 3:
						continue
					var c := centro(Vector2i(x, y))
					for i in 1:
						var n: MeshInstance3D = animal.call(["vaca", "caballo", "vaca", "mula"][(k + i) % 4] if campo == "hacienda" else ["caballo", "mula"][k % 2], c.x + r.randf_range(-.08, .08), c.z + r.randf_range(-.08, .08))
						_sueltos.append({nodo = n, casa = Vector2i(x, y), va = null})
		# Junto a las casas del campo: el pozo y el palenque con los caballos ensillados
		for y in Reglas.ALTO:
			for x in Reglas.ANCHO:
				if Reglas.MAPA[y][x] != "H" or (campo == "hacienda" and _casco(Vector2i(x, y))):
					continue
				var c := centro(Vector2i(x, y))
				var s := -1.0 if x < medio().x else 1.0
				if s < 0:
					pon.call(Rural.palenque(), c.x + s * .74, c.z + .05, PI / 2, .8)
					for i in 2:
						var n: MeshInstance3D = pon.call(Rural.caballo(1 + i * 2, true), c.x + s * 1.02, c.z - .18 + i * .42, -s * PI / 2 + r.randf_range(-.15, .15), Rural.TAM, 0.0)
						_sueltos.append({nodo = n, casa = Vector2i(x + int(s), y), va = null})
					_estorbo(c.x + s * .74, c.z, .12)
				else:
					pon.call(Rural.pozo(), c.x + s * .78, c.z - .22, .4, .9)
					_estorbo(c.x + s * .78, c.z - .22, .22)
	elif Reglas.TERRENO in ["llano", "lomas"] and _cauces.is_empty() and not Reglas.CERROS and r.randf() < .7:
		var x := (medio().x + r.randf_range(2.4, 3.3)) * lado
		var z := r.randf_range(-4.5, -1.5)
		_ocupa.append(Vector3(x, z, 2.0))
		pon.call(Figuras.rancho(), x, z, r.randf_range(-.6, .6), .9, .06)
	elif Reglas.TERRENO == "salina":
		for i in 7:
			var x := lado * (medio().x + 1.6 + (i % 4) * .95) + r.randf_range(-.15, .15)
			var z := -3.6 + (i / 4) * .9 + r.randf_range(-.15, .15)
			_ocupa.append(Vector3(x, z, .4))
			pon.call(Rural.parva(), x, z, r.randf() * TAU, r.randf_range(.75, 1.15))


## Las dos casillas juntas de La hacienda son una sola casa.
static func _casco(c: Vector2i) -> int:
	if Reglas.ESCENARIO != "hacienda":
		return 0
	for s in [-1, 1]:
		if Reglas.adentro(c + Vector2i(s, 0)) and Reglas.MAPA[c.y][c.x + s] in ["H", "S"]:
			return -s
	return 0


func _poner(malla: Mesh, lugares: Array[Transform3D], colores := PackedColorArray()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colores.is_empty()
	mm.mesh = malla
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
		if colores:
			mm.set_instance_color(i, colores[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	add_child(n)
	return n


func _estorbo(x: float, z: float, radio: float) -> void:
	var c := casilla(Vector3(x, 0, z))
	if not _estorbos.has(c):
		_estorbos[c] = []
	_estorbos[c].append(Vector3(x, z, radio))


func _vegetacion() -> void:
	var r := RandomNumberGenerator.new()
	var paisaje: Dictionary = Rico.paisaje() if rico else PAISAJES[Reglas.TERRENO]
	r.seed = 1816 if Reglas.TERRENO == "valle" else hash(Reglas.MAPA)
	# De 0 a 2 son árboles, 3 los de lejos, de 4 a 6 cardones, 7 yuyos y de 8 en más, los otros árboles
	var plantas: Array = []
	var tonos: Array = []
	for i in 11:
		plantas.append([] as Array[Transform3D])
		tonos.append(PackedColorArray())
	var rocas: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var en := func(x: float, z: float, e: Vector3, hunde := .02) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(e), Vector3(x, altura(x, z) - hunde, z))
	var plantar := func(k: int, x: float, z: float, e: float):
		plantas[k].append(en.call(x, z, Vector3(e, e * r.randf_range(.9, 1.12), e)))
		var t := r.randf_range(.82, 1.12)
		tonos[k].append(Color(t * r.randf_range(.94, 1.1), t, t * r.randf_range(.85, 1.0)) * paisaje.get("hojas", Color.WHITE))
	var especie := func(en_bosque: bool) -> int:
		if Reglas.TERRENO == "quebrada" and r.randf() < (.4 if en_bosque else .75):
			return 4 + r.randi() % 3
		var hay: Array = ESPECIES.get(Reglas.TERRENO, ESPECIES.lomas)
		var k: int = hay[r.randi() % hay.size()]
		return k if k < 4 else k + 4
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := centro(Vector2i(x, y))
			if Reglas.MAPA[y][x] == "B":
				# Contra los bordes, para que la tropa entre en el medio
				for p: Vector2 in [Vector2(-.4, -.4), Vector2(.02, -.43), Vector2(.4, -.38), Vector2(-.42, .02), Vector2(.42, .05), Vector2(-.4, .4), Vector2(.41, .41)]:
					var q := Vector2(c.x + p.x + r.randf_range(-.05, .05), c.z + p.y + r.randf_range(-.05, .05))
					plantar.call(especie.call(true), q.x, q.y, r.randf_range(.72, 1.0))
					_estorbo(q.x, q.y, .1)
				for i in 4:
					plantar.call(7, c.x + r.randf_range(-.48, .48), c.z + r.randf_range(-.48, .48), r.randf_range(.6, 1.0))
			elif Reglas.MAPA[y][x] == "R" and Reglas.CERROS:
				pass  # la ladera es el suelo mismo
			elif Reglas.MAPA[y][x] == "R" and not Reglas.en_ciudad(Vector2i(x, y)):
				for p: Array in [[0.0, 0.0, 1.05], [.27, .22, .55], [-.3, .24, .4], [.1, -.33, .34]]:
					rocas[r.randi() % 3].append(en.call(c.x + p[0], c.z + p[1], Vector3(p[2], p[2] * r.randf_range(.8, 1.1), p[2]), .04))
					_estorbo(c.x + p[0], c.z + p[1], p[2] * .5)
	# Alrededor: tupido cerca y cada vez más ralo hasta los cerros. Van en manchones
	var monte := FastNoiseLite.new()
	monte.seed = 3
	monte.frequency = .06
	var total: int = paisaje.plantas * 3
	for n in total:
		var g := r.randf() * TAU
		var lejos := 1.3 + pow(r.randf(), 1.7) * 95
		var x := clampf(cos(g) * 40, -medio().x, medio().x) + cos(g) * lejos
		var z := clampf(sin(g) * 40, -medio().y, medio().y) + sin(g) * lejos
		if lejos < 30 and monte.get_noise_2d(x, z) < r.randf_range(-.45, .25):
			continue
		if z > medio().y and lejos < 9 and absf(x) < medio().x + 3:
			continue  # ahí taparía la vista
		if Reglas.PLAZA and lejos < 6:
			continue
		if Reglas.DEFIENDE >= 0 and (Pueblo.calle(x, z) > 0 or absf(x) < medio().x + 5 and casilla(Vector3(x, 0, z)).y in (range(-9, 5) if Reglas.DEFIENDE == 1 else range(Reglas.ALTO - 5, Reglas.ALTO + 1))):
			continue  # ahí hay casas
		if _mojado(x, z) or _en_senda(x, z) or _en_casa(x, z, .3):
			continue
		if Reglas.CERROS and lejos < 12 and pendiente(x, z).y < .8:
			continue
		if n % int(paisaje.rocas) == 0:
			rocas[r.randi() % 3].append(en.call(x, z, Vector3.ONE * r.randf_range(.4, 1.3) * (1 + lejos * .02), .08))
		elif altura(x, z) < (4.0 if rico else 11.0):
			var k: int = especie.call(false)
			if _cauces and _al_rio(x, z) < 2.4:
				k = SAUCE + 4
			plantar.call(3 if (k < 4 or k > 7) and lejos > 26 else k, x, z, r.randf_range(1.0, 1.75) * (1 + lejos * .008))
	# Sauces a la orilla del río, afuera del tablero
	for c in _cauces:
		for i in 9:
			var x := c.x * (medio().x + 1.2 + i * 2.1 + r.randf_range(-.7, .7))
			var z := c.y + _curva(x) + (1.35 if r.randf() < .35 else -1.35) * r.randf_range(.9, 1.4)
			if z < medio().y - 1 and Reglas.TERRENO != "quebrada" or i % 4 == 0:
				plantar.call(SAUCE + 4, x, z, r.randf_range(1.0, 1.5))
	if Reglas.CERROS:  # lo que se desprendió de la ladera
		for i in 420:
			var x := r.randf_range(-medio().x - 4, medio().x + 4)
			var z := r.randf_range(-medio().y - 9, medio().y + 2)
			var h := altura(x, z)
			if h > .10 and h < .5 and pendiente(x, z).y > .55 and not (Reglas.adentro(casilla(Vector3(x, 0, z))) and Reglas.terreno(casilla(Vector3(x, 0, z))) != "R"):
				rocas[r.randi() % 3].append(en.call(x, z, Vector3.ONE * (.09 + .34 * pow(r.randf(), 3)), .03))
	if rico:
		_plantar_todo(plantas, tonos, rocas, paisaje, r)
		return  # el pasto lo pone paisaje_rico.gd
	# Yuyos y pasto
	var ralo: float = paisaje.get("pasto", 1.0)
	for i in int(110 * ralo):
		var x := r.randf_range(-medio().x - 6, medio().x + 6)
		var z := r.randf_range(-medio().y - 8, medio().y + 4)
		if _crece(x, z):
			plantar.call(7, x, z, r.randf_range(.5, 1.1))
	var matas: Array[Transform3D] = []
	var verdes := PackedColorArray()
	var c1: Color = paisaje.pasto1
	var c2: Color = paisaje.pasto2
	for i in int((24000 if Opciones.alta() else 12000) * ralo):
		var x := r.randf_range(-medio().x - 5, medio().x + 5)
		var z := r.randf_range(-medio().y - 6, medio().y + 5)
		if not _crece(x, z) or _ondas.get_noise_2d(x * 5, z * 5) < r.randf_range(-.5, .1):
			continue
		var e := r.randf_range(.6, 1.25)
		matas.append(en.call(x, z, Vector3(e, e * paisaje.get("alto_pasto", 1.0) * r.randf_range(.7, 1.1), e), .005))
		var col := c1.lerp(c2, r.randf()) * r.randf_range(1.7, 2.7)
		verdes.append(col if r.randf() < .8 else col.lerp(Color(.62, .5, .24), .6))
	_plantar_todo(plantas, tonos, rocas, paisaje, r)
	if matas:
		_poner(Naturaleza.pasto(), matas, verdes).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _plantar_todo(plantas: Array, tonos: Array, rocas: Array, paisaje: Dictionary, r: RandomNumberGenerator) -> void:
	for k in plantas.size():
		if plantas[k]:
			var malla: Mesh = Naturaleza.arbol(k if k < 4 else k - 4) if k < 4 or k > 7 else (Naturaleza.cardon(k - 4) if k < 7 else Naturaleza.mata())
			var nodo := _poner(malla, plantas[k], tonos[k])
			if k == 7:
				nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var piedra: Color = paisaje.get("piedra", Color(.30, .25, .19)).linear_to_srgb().lerp(Color(.62, .58, .52), .35) * 1.45
	for k in 3:
		if rocas[k]:
			var c := PackedColorArray()
			for i in rocas[k].size():
				c.append(piedra * r.randf_range(.85, 1.1))
			_poner(Naturaleza.roca(k), rocas[k], c)


static func _cerca_del_agua(c: Vector2i) -> bool:
	for j in range(-1, 2):
		for i in range(-1, 2):
			if Reglas.adentro(c + Vector2i(i, j)) and Reglas.terreno(c + Vector2i(i, j)) in ["W", "V"]:
				return true
	return false


## Si ahí puede haber pasto: ni agua, ni calles, ni casas, ni piedra.
static func _crece(x: float, z: float) -> bool:
	var c := casilla(Vector3(x, 0, z))
	if Reglas.TERRENO == "bañado" and altura(x, z) + .07 * _ondas.get_noise_2d(x * 6, z * 6) < .015 + .05 * float(_cerca_del_agua(c)):
		return false  # barro pelado
	if Reglas.adentro(c):
		return not (Reglas.terreno(c) in ["W", "V", "U", "H", "R", "T", "S", "X", "E"] or Reglas.en_ciudad(c) or _en_senda(x, z))
	if Reglas.CERROS and pendiente(x, z).y < .86:
		return false
	return not (_mojado(x, z) or _en_senda(x, z) or _en_casa(x, z, -.4)) and Pueblo.calle(x, z) < .5


## Le pone nieve arriba a una casa, un puente o una pirca, si está nevando, y el desgaste de la estética realista.
func _nevar(n: GeometryInstance3D) -> void:
	Figuras.curtir(n)
	if clima == "nieve":
		n.material_overlay = Clima.capa()


# --- Ríos, casas y pircas en campo abierto ---

func _agua() -> void:
	var xs := _lineas(medio().x)
	var zs := PackedFloat32Array()
	for i in roundi((medio().y + 3) * 2 / PASO) + 1:
		zs.append(i * PASO - medio().y - 3)
	if Reglas.TERRENO == "bañado":  # las lagunas de afuera, con menos puntos
		for i in 42:
			zs.append(zs[-1] + .5)
			zs.insert(0, zs[0] - .5)
		var pocos := PackedFloat32Array()
		for x in xs:
			if absf(x) < 34:
				pocos.append(x)
		xs = pocos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in zs:
		for x in xs:
			st.set_color(Color(clampf(AGUA_Y - altura(x, z), 0, 1), 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, AGUA_Y, z))
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			if absf(xs[i]) > 100 or (altura(xs[i], zs[j]) > 0 and altura(xs[i + 1], zs[j + 1]) > 0 and altura(xs[i + 1], zs[j]) > 0 and altura(xs[i], zs[j + 1]) > 0):
				continue
			var a := j * xs.size() + i
			for k in [a, a + 1, a + xs.size(), a + 1, a + xs.size() + 1, a + xs.size()]:
				st.add_index(k)
	var m := ShaderMaterial.new()
	var codigo := AGUA.replace("#GOTAS", GOTAS)
	if rico:  # agua más oscura y verdosa
		codigo = codigo.replace("vec3(0.12, 0.15, 0.10), vec3(0.025, 0.10, 0.125)", "vec3(0.115, 0.115, 0.075), vec3(0.030, 0.078, 0.085)")
	m.shader = Rico.shader(codigo)
	m.set_shader_parameter("ruido", _ruido)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _construcciones() -> void:
	var pircas: Array[Transform3D] = []
	var tablones: Array[Transform3D] = []
	var barandas: Array[Transform3D] = []
	var juncos: Array[Transform3D] = []
	var piedras: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = hash(Reglas.MAPA)
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			var p := centro(c)
			match Reglas.terreno(c):
				"H", "T":
					edificar(c)
				"P":
					# Una pared en cada borde que no da a otra pirca
					for i in 4:
						var q: Vector2i = c + Reglas.DIR[i]
						if not Reglas.adentro(q) or Reglas.terreno(q) != "P":
							var d := Vector3(Reglas.DIR[i].x, 0, Reglas.DIR[i].y)
							pircas.append(Transform3D(Basis(Vector3.UP, 0.0 if i % 2 == 0 else PI / 2), p + d * .47))
				"U":
					tablones.append(Transform3D(Basis.IDENTITY, p))
					for s in [-1, 1]:
						if Reglas.terreno(c + Vector2i(s, 0)) != "U":
							barandas.append(Transform3D(Basis.IDENTITY, p + Vector3(s * .47, 0, 0)))
				"V":
					# El paso, empedrado: muchas chicas y algunas chatas que asoman
					for i in 22:
						var e := r.randf_range(.05, .13) if i % 4 else r.randf_range(.18, .28)
						var o := Vector2(p.x + r.randf_range(-.45, .45), p.z + r.randf_range(-.45, .45))
						piedras.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * (.7 if i % 4 else .5), e)), Vector3(o.x, altura(o.x, o.y) + (0.0 if i % 4 else .015), o.y)))
				"W":
					for d: Vector2i in Reglas.DIR:
						if Reglas.adentro(c + d) and not Reglas.terreno(c + d) in ["W", "U", "V"]:
							for i in 7 if Reglas.TERRENO == "bañado" else 4:
								var l := r.randf_range(-.4, .4)
								var sale := r.randf_range(.30, .56)
								var o := Vector2(p.x + d.x * sale + d.y * l, p.z + d.y * sale + d.x * l)
								juncos.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.7, 1.2)), Vector3(o.x, altura(o.x, o.y), o.y)))
	# Afuera del tablero siguen los juncos: en las orillas del río y alrededor de las lagunas
	if _cauces or Reglas.TERRENO == "bañado":
		for i in 3600 if Reglas.TERRENO == "bañado" else 2600:
			var x := r.randf_range(-medio().x - 20, medio().x + 20)
			var z := r.randf_range(-medio().y - 18, medio().y + 5) if Reglas.TERRENO == "bañado" else r.randf_range(-medio().y - 2, medio().y + 2)
			if Reglas.adentro(casilla(Vector3(x, 0, z))):
				continue
			var h := altura(x, z)
			if h > -.13 and h < -.02 and _ondas.get_noise_2d(x * 3, z * 3) > -.15:
				juncos.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.8, 1.4)), Vector3(x, h, z)))
	for x: Array in [[pircas, Figuras.pirca], [tablones, Figuras.puente], [barandas, Figuras.baranda], [juncos, Figuras.junco], [piedras, Naturaleza.roca.bind(0)]]:
		if x[0]:
			var n := _poner(x[1].call(), x[0])
			_nevar(n)
			if x[0] == tablones or x[0] == barandas:
				_puente.append(n)


## Lo cortaron: queda el agua.
func sin_puente() -> void:
	for n in _puente:
		n.queue_free()
	_puente.clear()


# --- La ciudad ---

func _ciudad() -> void:
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			edificar(c)
	Pueblo.rodear(self)


## Dibuja lo que hay ahora en la casilla: casa, campanario, barricada, entrada o escombros.
func edificar(c: Vector2i) -> void:
	if _edificios.has(c):
		_edificios[c].queue_free()
		_edificios.erase(c)
	var v := absi(hash(c)) % 4
	var malla: ArrayMesh
	match Reglas.terreno(c):
		"H": malla = Rural.casco(_casco(c)) if _casco(c) else Figuras.casa(v)
		"T": malla = Pueblo.torre() if Reglas.DEFIENDE >= 0 and Pueblo.torre() else Figuras.campanario(-1)
		"X": malla = Figuras.barricada(v)
		"S": malla = Figuras.escombros(v)
		"E": malla = Figuras.entrada(Reglas.DEFIENDE)
	if malla:
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = malla
		_nevar(m)
		n.add_child(m)
		n.position = centro(c) - Vector3(0, azotea(c), 0)
		if Reglas.terreno(c) == "E":
			var brillo := MeshInstance3D.new()
			brillo.mesh = _tela(c.x - medio().x, c.y - medio().y, 1.0, 5, .018)
			brillo.position = -n.position
			brillo.material_override = _materiales["entrada"]
			brillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(brillo)
		elif Reglas.terreno(c) == "X":
			m.scale = Vector3(1.05, 1.35, 1.35)
			m.rotation.y = PI if Reglas.DEFIENDE == 0 else 0.0
		add_child(n)
		_edificios[c] = n
	if _marcas.has(c):
		_marcas[c].position.y = Figuras.PISO_CASA + .012 if Reglas.es_casa(c) else 0.0


## Las casillas que hay que tomar en un desafío: brillan, y tienen la bandera del rey y una carpa atrás.
func _metas() -> void:
	for c: Vector2i in Reglas.METAS:
		var brillo := MeshInstance3D.new()
		brillo.mesh = _tela(c.x - medio().x, c.y - medio().y, 1.0, 5, .018)
		brillo.material_override = _materiales["entrada"]
		brillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(brillo)
		var b := Utileria.bandera(1, 1.9, .9)
		b.position = centro(c) + Vector3(.42 if c == Reglas.METAS[-1] else -.42, 0, -.42)
		add_child(b)
		var m := MeshInstance3D.new()
		m.mesh = Utileria.carpa()
		m.position = centro(c) + Vector3(.35 if c == Reglas.METAS[-1] else -.35, 0, -1.35)
		m.position.y = altura(m.position.x, m.position.z)
		m.rotation.y = .25 if c == Reglas.METAS[-1] else -.2
		add_child(m)


func _casillas() -> void:
	var sh := Rico.shader(MARCA)
	for k: String in COLORES:
		var m := ShaderMaterial.new()
		m.shader = sh
		var borde: Color = COLORES[k]
		var fondo: Color = FONDOS.get(k, Color(borde, borde.a * 0.3))
		if clima == "nieve":
			# Sobre blanco los tonos claros se pierden: más oscuros y más llenos
			borde = Color.from_hsv(borde.h, minf(1, borde.s * 1.6 + .1), borde.v * .8, minf(1, borde.a * 1.25))
			fondo = Color.from_hsv(fondo.h, minf(1, fondo.s * 1.6 + .1), fondo.v * .85, minf(1, fondo.a * 1.7))
		m.set_shader_parameter("color", borde)
		m.set_shader_parameter("fondo", fondo)
		_materiales[k] = m
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var n := MeshInstance3D.new()
			# Entre cerros, la marca no trepa por la ladera
			n.mesh = _tela(x - medio().x, y - medio().y, 1.0, 5, .025, centro(Vector2i(x, y)).y + .1 if Reglas.CERROS and Reglas.MAPA[y][x] != "L" else 99.0)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visible = false
			if Reglas.MAPA[y][x] == "U":
				n.mesh = _llana(x - medio().x, y - medio().y, PUENTE_Y + .035)
			elif Reglas.MAPA[y][x] in ["V", "W"]:
				n.mesh = _llana(x - medio().x, y - medio().y, .01)
			add_child(n)
			_marcas[Vector2i(x, y)] = n


## Los árboles se ralean donde hay tropa o una casilla marcada, y en la casilla de adelante según mira la cámara.
func ralear(tropas: Array, hacia_camara: Vector2i, delta: float) -> void:
	_correr_animales(tropas, delta)
	var quiere := {}
	for c: Vector2i in tropas:
		quiere[c] = 1.0
		quiere[c + hacia_camara] = 1.0
	for c: Vector2i in _marcas:
		if _marcas[c].visible:
			quiere[c] = 1.0
	var cambio := false
	for c: Vector2i in _marcas:
		if Reglas.MAPA[c.y][c.x] != "B" and not rico: continue  # en la realista también se aplasta el pasto
		var hay := _claros.get_pixelv(c).r
		var va := move_toward(hay, quiere.get(c, 0.0), delta * 4)
		if va != hay:
			_claros.set_pixelv(c, Color(va, 0, 0))
			cambio = true
	if cambio:
		_claros_tex.update(_claros)


## Si la tropa entra en un corral, los animales saltan la pirca y se van del campo por el lado más cercano.
func _correr_animales(tropas: Array, delta: float) -> void:
	for a in _sueltos:
		var n: MeshInstance3D = a.nodo
		if a.va == null:
			if a.casa in tropas:
				var s := signf(n.position.x) if absf(n.position.x) > .1 else 1.0
				a.va = Vector2(s * (medio().x + 1.2 + absf(n.position.z) * .35), n.position.z - .8)
			continue
		var p := Vector2(n.position.x, n.position.z)
		var d: Vector2 = a.va - p
		if d.length() < .05:
			continue
		p += d.limit_length(delta * 1.9)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.y), minf(1, delta * 8))
		n.position = Vector3(p.x, piso(p.x, p.y) + .05 * absf(sin(p.length() * 7)), p.y)


func limpiar_marcas() -> void:
	for n: MeshInstance3D in _marcas.values():
		n.visible = false


func marcar(c: Vector2i, clase: String) -> void:
	_marcas[c].material_override = _materiales[clase]
	_marcas[c].visible = true
