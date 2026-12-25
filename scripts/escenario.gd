extends Node3D
## El valle: suelo, lomas, árboles, rocas, luz y las marcas sobre las casillas.

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const LADO := 90.0
const ALTURA_LOMA := 0.55

const SUELO := "
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec2 medio;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float a = texture(ruido, p.xz * 0.035).r;
	float b = texture(ruido, p.xz * 0.23).r;
	float c = texture(ruido, p.xz * 1.3).r;
	vec3 col = mix(vec3(0.115, 0.165, 0.035), vec3(0.235, 0.27, 0.075), a);
	col = mix(col, vec3(0.33, 0.25, 0.12), smoothstep(0.52, 0.72, b) * 0.55);
	col *= 0.72 + 0.56 * c;
	float cerro = smoothstep(1.2, 5.0, p.y + (a - 0.5) * 2.0);
	col = mix(col, mix(vec3(0.36, 0.17, 0.09), vec3(0.42, 0.29, 0.17), b) * (0.8 + 0.4 * c), cerro);
	vec2 g = p.xz + medio;
	vec2 dentro = step(vec2(-0.02), g) * step(g, medio * 2.0 + 0.02);
	vec2 f = abs(fract(g + 0.5) - 0.5);
	col = mix(col, vec3(0.42, 0.36, 0.13) * (0.75 + 0.5 * c), smoothstep(0.12, 0.5, p.y) * 0.6 * dentro.x * dentro.y);
	float linea = 1.0 - smoothstep(0.012, 0.03, min(f.x, f.y));
	col *= 1.0 - 0.42 * linea * dentro.x * dentro.y;
	ALBEDO = col;
	ROUGHNESS = 1.0;
}"
const MARCA := "
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec4 color : source_color;
uniform vec4 fondo : source_color;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float b = max(d.x, d.y);
	bool borde = b > 0.84;
	ALBEDO = borde ? color.rgb : fondo.rgb;
	ALPHA = b > 0.93 ? 0.0 : (borde ? color.a : fondo.a);
}"
const COLORES := {
	"mover": Color(0.75, 1.0, 0.7, 0.75), "elegida": Color(1.0, 0.9, 0.45, 1.0), "atacar": Color(1.0, 0.2, 0.12, 0.95),
	"amenaza": Color(1.0, 0.5, 0.2, 0.6), "ubicar": Color(0.55, 0.8, 1.0, 0.7),
	"tiro": Color(1.0, 0.62, 0.15, 0.7), "mover_tiro": Color(0.75, 1.0, 0.7, 0.9),
}
## Las casillas adonde se puede mover y también disparar: borde verde y fondo naranja.
const FONDOS := {"tiro": Color(1.0, 0.6, 0.12, 0.34), "mover_tiro": Color(1.0, 0.6, 0.12, 0.34)}

static var _lomas: Array[Vector2] = []
static var _de: Array = []  # de qué tablero son las lomas
var _marcas := {}
var _materiales := {}


## La mitad del tablero, en casillas. El centro del tablero es el origen.
static func medio() -> Vector2:
	return Vector2(Reglas.ANCHO, Reglas.ALTO) / 2


static func centro(c: Vector2i) -> Vector3:
	var p := Vector3(c.x + .5 - Reglas.ANCHO / 2.0, 0, c.y + .5 - Reglas.ALTO / 2.0)
	p.y = altura(p.x, p.z)
	return p


static func casilla(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x + Reglas.ANCHO / 2.0), floori(p.z + Reglas.ALTO / 2.0))


static func altura(x: float, z: float) -> float:
	if not is_same(_de, Reglas.MAPA):
		_de = Reglas.MAPA
		_lomas.clear()
		for j in Reglas.ALTO:
			for i in Reglas.ANCHO:
				if Reglas.MAPA[j][i] == "L":
					_lomas.append(Vector2(i + .5, j + .5) - medio())
	var m := 0.0
	for l in _lomas:
		var d := Vector2(maxf(0, absf(x - l.x) - .25), maxf(0, absf(z - l.y) - .25)).length()
		m = maxf(m, smoothstep(0, 1, 1 - d / .85))
	var fuera := Vector2(maxf(0, absf(x) - Reglas.ANCHO / 2.0 - 1), maxf(0, absf(z) - Reglas.ALTO / 2.0 - 1)).length()
	var h := m * ALTURA_LOMA
	if fuera > 0:
		h += smoothstep(0, 8, fuera) * .35 * (1 + sin(x * .7) * cos(z * .6))
		# Quebradas a los costados y al fondo; hacia la cámara queda bajo
		var lejos := smoothstep(6, 26, Vector2(maxf(0, absf(x) - Reglas.ANCHO / 2.0 - 3), maxf(0, -z - Reglas.ALTO / 2.0 - 3.5)).length())
		h += lejos * (6.5 + 2.2 * sin(x * .31 + 1) + 1.8 * cos(z * .37) + .8 * sin(x * .9 + z * .7))
	return h


func _ready() -> void:
	_luz()
	_suelo()
	_vegetacion()
	_casillas()


func _luz() -> void:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-46, -38, 0)
	s.light_color = Color("ffe7c2")
	s.light_energy = 1.5
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.directional_shadow_max_distance = 45
	s.shadow_blur = 1.2
	add_child(s)
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color("5d8fc0")
	cielo.sky_horizon_color = Color("e2d6bd")
	cielo.ground_horizon_color = Color("d8c7a6")
	cielo.ground_bottom_color = Color("6e6a4a")
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 3.0
	e.fog_enabled = true
	e.fog_light_color = Color("d9c9ab")
	e.fog_density = 0.006
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.1
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


## Malla cuadriculada que sigue la altura del terreno.
static func _tela(x0: float, z0: float, lado: float, n: int, alza: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var x := x0 + lado * i / n
			var z := z0 + lado * j / n
			st.set_uv(Vector2(i, j) / n)
			st.add_vertex(Vector3(x, altura(x, z) + alza, z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


func _suelo() -> void:
	var r := NoiseTexture2D.new()
	r.seamless = true
	r.generate_mipmaps = true
	r.noise = FastNoiseLite.new()
	r.noise.frequency = 0.02
	var sh := Shader.new()
	sh.code = SUELO
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ruido", r)
	m.set_shader_parameter("medio", medio())
	var s := MeshInstance3D.new()
	s.mesh = _tela(-LADO / 2, -LADO / 2, LADO, 240, 0)
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)


func _poner(malla: Mesh, lugares: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	add_child(n)
	return n


func _vegetacion() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1816
	var arboles: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var rocas: Array[Transform3D] = []
	var poner := func(l: Array, x: float, z: float, e: float):
		l.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * e), Vector3(x, altura(x, z) - .02, z)))
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := centro(Vector2i(x, y))
			if Reglas.MAPA[y][x] == "B":
				# Contra los bordes, para que la tropa entre en el medio
				for p: Vector2 in [Vector2(-.4, -.4), Vector2(.02, -.43), Vector2(.4, -.38), Vector2(-.42, .02), Vector2(.42, .05), Vector2(-.4, .4), Vector2(.41, .41)]:
					poner.call(arboles[r.randi() % 3], c.x + p.x + r.randf_range(-.04, .04), c.z + p.y + r.randf_range(-.04, .04), r.randf_range(.72, .95))
			elif Reglas.MAPA[y][x] == "R":
				poner.call(rocas, c.x, c.z, 1.0)
				poner.call(rocas, c.x + .24, c.z + .2, .55)
	var n := 0
	while n < 260:
		var x := r.randf_range(-24, 24)
		var z := r.randf_range(-26, 12)
		if absf(x) < medio().x + 1.2 and absf(z) < medio().y + 1.1 or z > medio().y + 1.1 and absf(x) < medio().x + 3:
			continue
		n += 1
		if n % 9 == 0:
			poner.call(rocas, x, z, r.randf_range(.4, 1.2))
		elif altura(x, z) < 4.5:
			poner.call(arboles[r.randi() % 3], x, z, r.randf_range(.9, 1.5))
	for v in 3:
		_poner(Figuras.arbol(v), arboles[v])
	_poner(Figuras.roca(0), rocas)
	# Pasto
	var p := Figuras.Pieza.new()
	for i in 5:
		var a := i * 1.3
		p.palo(Vector3(cos(a), 0, sin(a)) * .02, Vector3(cos(a) * .05, .09 + .02 * (i % 3), sin(a) * .05), .008, .001, Color("8a9148"), 3)
	var matas: Array[Transform3D] = []
	for i in 900:
		poner.call(matas, r.randf_range(-13, 13), r.randf_range(-13, 9), r.randf_range(.6, 1.3))
	var malla := p.malla()
	malla.surface_set_material(0, Figuras.material())
	_poner(malla, matas).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _casillas() -> void:
	var sh := Shader.new()
	sh.code = MARCA
	for k: String in COLORES:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("color", COLORES[k])
		m.set_shader_parameter("fondo", FONDOS.get(k, Color(COLORES[k], COLORES[k].a * 0.3)))
		_materiales[k] = m
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var n := MeshInstance3D.new()
			n.mesh = _tela(x - medio().x, y - medio().y, 1.0, 8, .025)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visible = false
			add_child(n)
			_marcas[Vector2i(x, y)] = n


func limpiar_marcas() -> void:
	for n: MeshInstance3D in _marcas.values():
		n.visible = false


func marcar(c: Vector2i, clase: String) -> void:
	_marcas[c].material_override = _materiales[clase]
	_marcas[c].visible = true
