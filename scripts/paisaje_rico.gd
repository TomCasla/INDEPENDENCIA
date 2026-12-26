extends Node3D
## Lo que se le suma a un campo para que se vea vivo: nubes que pasan, sol bajo con rayos, cerros con
## bosque, flores, piedritas y ramas en el suelo, pájaros, humo a lo lejos y polen en el aire.

const Naturaleza := preload("res://scripts/naturaleza.gd")

var esc: Node3D


func _init(escenario: Node3D) -> void:
	esc = escenario


func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 17
	_luz()
	_bosque_lejano(r)
	_suelo(r)
	_pajaros(r)
	_humo(r)
	_polen()


func _luz() -> void:
	for c in esc.get_children():
		if c is DirectionalLight3D:
			# Sol más bajo: sombras largas y el relieve marcado
			c.rotation_degrees = Vector3(-29, -52, 0)
			c.light_color = Color("ffdfae")
			c.light_energy = 1.95
			c.light_angular_distance = 1.2
			c.directional_shadow_max_distance = 60
		elif c is WorldEnvironment:
			var e: Environment = c.environment
			var cielo: ShaderMaterial = e.sky.sky_material
			cielo.set_shader_parameter("arriba", Color("2f68ad"))
			cielo.set_shader_parameter("horizonte", Color("d9dfe0"))
			cielo.set_shader_parameter("cumulos", 1.0)
			e.ambient_light_energy = .62
			e.tonemap_mode = Environment.TONE_MAPPER_AGX
			e.tonemap_exposure = 1.22
			e.adjustment_contrast = 1.16
			e.adjustment_saturation = 1.34
			# Lo lejano se vuelve azulado
			e.fog_light_color = Color("a9bfd6")
			e.fog_density = .0062
			e.fog_aerial_perspective = .35
			e.fog_sun_scatter = .25
			e.ssao_radius = .5
			e.ssao_intensity = 2.8
			e.ssil_enabled = true
			e.ssil_radius = 1.5
			e.ssil_intensity = .8
			e.volumetric_fog_enabled = true
			e.volumetric_fog_density = .008
			e.volumetric_fog_albedo = Color("fff1d8")
			e.volumetric_fog_anisotropy = .65
			e.volumetric_fog_length = 45
			e.glow_intensity = .6


## Manchones de monte en las laderas, para que los cerros no sean pelados.
func _bosque_lejano(r: RandomNumberGenerator) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 9
	ruido.frequency = .045
	var lugares: Array[Transform3D] = []
	var tonos := PackedColorArray()
	for i in 26000:
		var g := r.randf() * TAU
		var d := 22.0 + pow(r.randf(), 1.2) * 90.0
		var x := cos(g) * d
		var z := sin(g) * d * .9 - 6
		var y: float = esc.altura(x, z)
		if ruido.get_noise_2d(x, z) < .08 or y > 17 or y < -.05 or (z > 8 and absf(x) < 14):
			continue
		var t := r.randf_range(.55, 1.15)
		lugares.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(t, t * r.randf_range(.8, 1.3), t)), Vector3(x, y - .1, z)))
		var v := r.randf_range(.55, .9)
		tonos.append(Color(v, v * 1.05, v * .8))
	esc._poner(Naturaleza.arbol(3), lugares, tonos).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _material(rugoso := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rugoso
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Flores sueltas, cardos secos, piedritas y ramas caídas, entre el pasto.
func _suelo(r: RandomNumberGenerator) -> void:
	var flor := SurfaceTool.new()
	flor.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var en := Vector3(cos(k * 2.4) * .045, .05 + .014 * (k % 3), sin(k * 2.4) * .045)
		flor.set_color(Color("49602c")); flor.set_normal(Vector3.UP)
		for v in [Vector3(en.x * .4 - .002, 0, en.z * .4), Vector3(en.x * .4 + .002, 0, en.z * .4), en]:
			flor.add_vertex(v)
		flor.set_color(Color.WHITE); flor.set_normal(Vector3.UP)
		for p in 6:
			for v in [en, en + Vector3(cos(p * TAU / 6), .25, sin(p * TAU / 6)) * .014, en + Vector3(cos((p + .7) * TAU / 6), .25, sin((p + .7) * TAU / 6)) * .014]:
				flor.add_vertex(v)
	var espiga := SurfaceTool.new()
	espiga.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 11:
		var g := k * 2.4
		var punta := Vector3(cos(g) * .06, .17 + .05 * (k % 4) / 3.0, sin(g) * .06)
		var lado := Vector3(-sin(g), 0, cos(g)) * .004
		espiga.set_normal(Vector3.UP)
		espiga.set_color(Color("5f6a2e")); espiga.add_vertex(-lado); espiga.add_vertex(lado)
		espiga.set_color(Color("8d7a3e")); espiga.add_vertex(punta)
		for v in [punta + Vector3(0, .018, 0), punta - lado * 1.5, punta + lado * 1.5]:
			espiga.set_color(Color("a68c4c")); espiga.add_vertex(v)
	var rama := Naturaleza.Malla.new()
	rama.rama([Vector3(-.11, .006, 0), Vector3(-.02, .012, .015), Vector3(.1, .006, -.01)], [.007, .006, .003], Color("5b4634"), 5)
	rama.rama([Vector3(-.02, .012, .015), Vector3(.035, .02, .065)], [.004, .001], Color("5b4634"), 4)
	var palo := ArrayMesh.new()
	rama.cerrar(palo, _material())
	var piedra := SphereMesh.new()
	piedra.radius = .02; piedra.height = .026; piedra.radial_segments = 6; piedra.rings = 3
	piedra.material = _material(.85)
	flor.set_material(_material()); espiga.set_material(_material())
	var manchas := FastNoiseLite.new()
	manchas.seed = 23
	manchas.frequency = .28
	_sembrar(r, flor.commit(), 5200, manchas, .18, [Color("d8b82e"), Color("cfcabc"), Color("b0527f"), Color("6f58a8")])
	_sembrar(r, espiga.commit(), 2600, manchas, -.05, [Color.WHITE, Color(.9, .85, .75)], true)
	_sembrar(r, palo, 420, null, 0, [Color.WHITE])
	_sembrar(r, piedra, 2600, null, 0, [Color("6d665c"), Color("7d7260"), Color("555048")])


func _sembrar(r: RandomNumberGenerator, malla: Mesh, cuantos: int, manchas: FastNoiseLite, desde: float, colores: Array, al_reves := false) -> void:
	var lugares: Array[Transform3D] = []
	var tonos := PackedColorArray()
	for i in cuantos * 2:
		if lugares.size() >= cuantos:
			break
		var x := r.randf_range(-11, 11)
		var z := r.randf_range(-12, 9)
		if manchas and (manchas.get_noise_2d(x, z) * (-1 if al_reves else 1)) < desde:
			continue
		if not esc._crece(x, z):
			continue
		var t := r.randf_range(.7, 1.35)
		lugares.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * t), Vector3(x, esc.altura(x, z) + .004, z)))
		# Cada manchón, de un solo color
		tonos.append(colores[int(absf(floor(x * .7) + floor(z * .5) * 3)) % colores.size()])
	esc._poner(malla, lugares, tonos).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pajaros(r: RandomNumberGenerator) -> void:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() {
	float f = float(INSTANCE_ID);
	VERTEX.y += abs(VERTEX.x) * sin(TIME * 7.0 + f * 2.1) * 0.6;
	float g = TIME * 0.11 + f * 0.09;
	VERTEX += vec3(sin(g) * 9.0, sin(g * 3.0 + f) * 0.4, cos(g) * 4.0);
}
void fragment() { ALBEDO = vec3(0.03, 0.028, 0.025); }"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		st.add_vertex(Vector3(0, 0, .07)); st.add_vertex(Vector3(.26 * s, 0, -.02)); st.add_vertex(Vector3(0, 0, -.05))
	st.set_material(m)
	var lugares: Array[Transform3D] = []
	for i in 14:
		lugares.append(Transform3D(Basis(), Vector3(-4 + r.randf_range(-2.5, 2.5), 7.5 + r.randf_range(-.8, .8), -20 + r.randf_range(-2, 2))))
	esc._poner(st.commit(), lugares).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Humaredas de un campamento, lejos.
func _humo(r: RandomNumberGenerator) -> void:
	var tex: Texture2D = load("res://imagenes/terreno/humo.webp")
	for en: Vector2 in [Vector2(-15, -27), Vector2(-13, -29), Vector2(19, -36)]:
		for i in 16:
			var s := Sprite3D.new()
			s.texture = tex
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.shaded = false
			var alto := i * .42
			s.pixel_size = (.5 + i * .13) / tex.get_width()
			s.modulate = Color(.62, .62, .64, .5 * (1 - i / 17.0))
			s.position = Vector3(en.x + i * i * .012 + r.randf_range(-.15, .15), esc.altura(en.x, en.y) + .4 + alto, en.y)
			add_child(s)


func _polen() -> void:
	var p := CPUParticles3D.new()
	p.amount = 180
	p.lifetime = 9
	p.preprocess = 9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, .9, 8)
	p.position.y = .9
	p.direction = Vector3(1, .1, .3)
	p.initial_velocity_min = .05
	p.initial_velocity_max = .2
	p.gravity = Vector3.ZERO
	var q := QuadMesh.new()
	q.size = Vector2(.006, .006)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, .9, .6, .5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	add_child(p)
