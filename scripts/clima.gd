extends MeshInstance3D
## La lluvia o la nieve que cae sobre el campo. No cambia las reglas: solo cómo se ve.
## Es una sola malla que mueve la placa de video, siempre alrededor de lo que mira la cámara.

## apaga: cuánto del sol queda. nubes: cuánto se tapa el cielo. gris: hacia qué color van la luz, el cielo y la bruma.
## cantidad, cae (velocidad), largo y ancho son de cada gota o copo. caja: el espacio que se llena.
const CLIMAS := {
	"sol": {},
	"lluvia": {apaga = .55, nubes = .92, gris = Color("8d979e"), bruma = .004, sombra = .55, satura = .86, ambiente = 1.35, mojado = 1.0, nieve = 0.0,
		cantidad = 5500, cae = Vector3(1.6, -13, .5), largo = .42, ancho = .011, color = Color(.80, .86, .92, .42), caja = Vector3(26, 14, 26)},
	"nieve": {apaga = .36, nubes = .85, gris = Color("c3cad1"), bruma = .006, sombra = .5, satura = .9, ambiente = .74, mojado = 0.0, nieve = 1.0,
		cantidad = 9000, cae = Vector3(.35, -.95, .15), largo = 0.0, ancho = .055, color = Color(1, 1, 1, .92), caja = Vector3(26, 14, 26)},
}
const CAIDA := "
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
global uniform float reloj;
uniform vec3 caja;
uniform vec3 cae;
uniform float largo;
uniform float ancho;
uniform vec4 color : source_color;
varying float se_ve;
void vertex() {
	// VERTEX trae un lugar al azar de 0 a 1, y COLOR, el azar de cada una
	vec3 foco = CAMERA_POSITION_WORLD - INV_VIEW_MATRIX[2].xyz * caja.x * 0.42;
	vec3 w = VERTEX * caja + cae * reloj * (0.8 + 0.4 * COLOR.r);
	w = mod(w - foco, caja) - caja * 0.5;
	vec3 r = abs(w) / (caja * 0.5);
	se_ve = 1.0 - smoothstep(0.8, 1.0, max(r.x, max(r.y, r.z)));
	w += foco;
	if (largo > 0.0) {
		vec3 dir = normalize(cae);
		w += normalize(cross(dir, w - CAMERA_POSITION_WORLD)) * (UV.x - 0.5) * ancho + dir * (UV.y - 0.5) * largo * (0.6 + 0.8 * COLOR.g);
	} else {
		w.xz += 0.22 * vec2(sin(reloj * (0.7 + COLOR.g) + COLOR.b * 40.0), cos(reloj * (0.5 + COLOR.b) + COLOR.g * 40.0));
		w += (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * ancho * (0.5 + 0.9 * COLOR.r);
	}
	// Las que pasan pegadas a la cámara taparían la vista
	se_ve *= smoothstep(largo > 0.0 ? 1.0 : 2.5, largo > 0.0 ? 3.5 : 7.0, distance(w, CAMERA_POSITION_WORLD));
	VERTEX = w;
}
void fragment() {
	float forma = largo > 0.0 ? smoothstep(0.0, 0.5, UV.y) * (1.0 - smoothstep(0.85, 1.0, UV.y)) : pow(1.0 - smoothstep(0.0, 0.5, length(UV - 0.5)), 1.4);
	ALBEDO = color.rgb;
	ALPHA = color.a * forma * se_ve;
}"
## Nieve sobre techos, pircas y puentes: una capa blanca en lo que mira para arriba.
const CAPA := "
shader_type spatial;
render_mode specular_disabled, depth_draw_never;
varying vec3 n;
void vertex() { n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); VERTEX += NORMAL * 0.002; }
void fragment() {
	ALBEDO = vec3(0.55, 0.59, 0.66);
	ROUGHNESS = 1.0;
	ALPHA = 0.88 * smoothstep(0.35, 0.75, n.y);
}"

const Opciones := preload("res://scripts/opciones.gd")
static var _capa: ShaderMaterial
var _reloj := 0.0


## Deja el suelo y las plantas mojados, nevados o secos.
static func preparar(cual: String) -> void:
	var c: Dictionary = CLIMAS[cual]
	RenderingServer.global_shader_parameter_set("mojado", c.get("mojado", 0.0))
	RenderingServer.global_shader_parameter_set("nieve", c.get("nieve", 0.0))


static func capa() -> ShaderMaterial:
	if not _capa:
		_capa = ShaderMaterial.new()
		_capa.shader = Shader.new()
		_capa.shader.code = CAPA
	return _capa


func _init(cual: String) -> void:
	var c: Dictionary = CLIMAS[cual]
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in int(c.cantidad):
		var en := Vector3(r.randf(), r.randf(), r.randf())
		var suerte := Color(r.randf(), r.randf(), r.randf())
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(en); u.append(e); col.append(suerte)
		idx.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh = malla
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CAIDA
	for k in ["caja", "cae", "largo", "ancho", "color"]:
		m.set_shader_parameter(k, c[k])
	if Opciones.rico and cual == "lluvia":  # más fina: con esta luz encandila
		m.set_shader_parameter("color", Color(.62, .68, .73, .26))
		m.set_shader_parameter("ancho", .008)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 150, 400))  # la malla se mueve sola: que no se descarte


## Al mismo paso aunque se acelere el turno del rival; en la pausa se detiene.
func _process(delta: float) -> void:
	_reloj += delta / maxf(Engine.time_scale, .01)
	RenderingServer.global_shader_parameter_set("reloj", _reloj)
