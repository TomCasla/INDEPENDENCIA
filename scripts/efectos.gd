extends Node3D
## Humo de pólvora, polvo, tierra que salta y chispas. Todo se borra solo, menos los pozos de los cañonazos.

const Escenario := preload("res://scripts/escenario.gd")
const HUMO := preload("res://imagenes/terreno/humo.webp")
const VIENTO := Vector3(.16, .05, .05)
## Lo que levantan los pasos: tierra seca, barro o nieve.
const POLVO := {"sol": Color("b39a74"), "lluvia": Color("7d7263"), "nieve": Color("eef1f5")}

static var _mallas := {}
var _luz := Color.WHITE  # el humo toma algo del color de la hora
var polvo: Color = POLVO[Escenario.clima]
var _pozo: StandardMaterial3D


func _init() -> void:
	_luz = (Escenario.HORAS[Escenario.hora].luz as Color).lerp(Color.WHITE, .35)


static func _nube(tam: float) -> QuadMesh:
	if not _mallas.has(tam):
		var mat := StandardMaterial3D.new()
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		# Sin esto, las que todavía no salieron se ven como manchas negras
		mat.billboard_keep_scale = true
		mat.particles_anim_h_frames = 2
		mat.particles_anim_v_frames = 2
		mat.particles_anim_loop = false
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = HUMO
		mat.disable_receive_shadows = true
		if Escenario.rico:  # que no se corte contra el suelo ni contra la tropa
			mat.proximity_fade_enabled = true
			mat.proximity_fade_distance = .22
		var m := QuadMesh.new()
		m.size = Vector2.ONE * tam
		m.material = mat
		_mallas[tam] = m
	return _mallas[tam]


## Una bocanada. empuje: hacia dónde sale y con qué fuerza. dura: segundos que tarda en irse.
func nube(en: Vector3, cuantas: int, col: Color, tam: float, dura := 2.2, empuje := Vector3(0, .4, 0), abre := 60.0, fuerte := .6) -> void:
	if Escenario.rico:  # más denso y tarda más en irse
		cuantas = ceili(cuantas * 1.35)
		dura *= 1.4
		col = col.darkened(.1)
	var p := CPUParticles3D.new()
	p.mesh = _nube(tam)
	p.amount = cuantas
	p.lifetime = dura
	p.one_shot = true
	p.explosiveness = .94
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = tam * .22
	p.direction = empuje.normalized()
	p.spread = abre
	p.gravity = VIENTO
	p.initial_velocity_min = empuje.length() * .25
	p.initial_velocity_max = empuje.length()
	p.damping_min = empuje.length() * .9
	p.damping_max = empuje.length() * 1.4
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -14
	p.angular_velocity_max = 14
	p.anim_offset_max = 1
	p.scale_amount_min = .7
	p.scale_amount_max = 1.5
	var crece := Curve.new()
	crece.add_point(Vector2(0, .3), 0, 4)
	crece.add_point(Vector2(.2, .75))
	crece.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = crece
	p.color = Color(col.r * _luz.r, col.g * _luz.g, col.b * _luz.b, fuerte)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(.3, Color(1, 1, 1, .7))
	p.color_ramp = g
	add_child(p)
	p.global_position = en
	p.emitting = true
	p.finished.connect(p.queue_free)


## El tiro de un fusil: humo blanco que sale para adelante y queda flotando.
func fusil(en: Vector3, hacia: Vector3) -> void:
	_llama(en + hacia * .05, hacia)
	nube(en, 7, Color("eeebe4"), .26, 3.4, hacia * .95 + Vector3(0, .12, 0), 16, .5)


## El fogonazo: una lengua de fuego que dura un parpadeo. El resplandor de Alta la hace encandilar.
func _llama(en: Vector3, hacia: Vector3, largo := .13) -> void:
	if not _mallas.has("llama"):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(2.6, 1.6, .6, .9)
		var e := SphereMesh.new()
		e.radius = .5; e.height = 1; e.radial_segments = 8; e.rings = 4
		e.material = mat
		_mallas["llama"] = e
	var m := MeshInstance3D.new()
	m.mesh = _mallas["llama"]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var d := hacia.normalized()
	m.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < .99 else Vector3.RIGHT).scaled_local(Vector3(largo * .35, largo * .35, largo)), en + d * largo * .4)
	var t := m.create_tween()
	t.tween_interval(.07)
	t.tween_callback(m.queue_free)


func canon(en: Vector3, hacia: Vector3) -> void:
	_llama(en, hacia, .55)
	nube(en, 26, Color("eeebe4"), .55, 5.0, hacia * 2.2 + Vector3(0, .2, 0), 22, .62)
	nube(en - hacia * .5, 8, Color("ddd8cf"), .4, 3.5, Vector3(0, .5, 0), 80, .4)
	nube(Vector3(en.x, Escenario.piso(en.x, en.z) + .05, en.z), 9, polvo, .4, 2.4, hacia * .8, 80, .4)
	var l := OmniLight3D.new()
	l.light_color = Color("ffb45e")
	l.light_energy = 5
	l.omni_range = 3.2
	add_child(l)
	l.global_position = en
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, .16)
	t.tween_callback(l.queue_free)


static func _bala() -> SphereMesh:
	if not _mallas.has("bala"):
		var e := SphereMesh.new()
		e.radius = .045; e.height = .09; e.radial_segments = 8; e.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("1b1a1c")
		e.material = mat
		_mallas["bala"] = e
	return _mallas["bala"]


## La bala va de la boca al blanco y levanta la tierra donde pega.
func bala(de: Vector3, a: Vector3, tarda := .26) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _bala()
	add_child(m)
	var t := m.create_tween()
	t.tween_method(func(k: float): m.global_position = de.lerp(a, k) + Vector3(0, sin(k * PI) * .035 * de.distance_to(a), 0), 0.0, 1.0, tarda)
	t.tween_callback(m.queue_free)
	t.tween_callback(impacto.bind(a))


func impacto(en: Vector3) -> void:
	nube(en + Vector3(0, .1, 0), 16, Color("8a7352"), .42, 2.6, Vector3(0, 1.5, 0), 38, .7)
	terrones(en, 26, 2.6)
	if is_equal_approx(Escenario.piso(en.x, en.z), Escenario.altura(en.x, en.z)):
		_marcar_pozo(en)


## Pedazos de tierra o de pared que saltan y caen.
func terrones(en: Vector3, cuantos: int, fuerza: float, col := Color("55422c")) -> void:
	if not _mallas.has("terron"):
		var b := BoxMesh.new()
		b.size = Vector3(.045, .03, .04)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 1
		b.material = mat
		_mallas["terron"] = b
	var p := CPUParticles3D.new()
	p.mesh = _mallas["terron"]
	p.amount = cuantos
	p.lifetime = 1.0
	p.one_shot = true
	p.explosiveness = 1
	p.direction = Vector3.UP
	p.spread = 42
	p.gravity = Vector3(0, -6.5, 0)
	p.initial_velocity_min = fuerza * .4
	p.initial_velocity_max = fuerza * 1.2
	p.particle_flag_rotate_y = true
	p.angular_velocity_max = 400
	p.scale_amount_min = .4
	p.scale_amount_max = 1.5
	p.color = col
	add_child(p)
	p.global_position = en
	p.emitting = true
	p.finished.connect(p.queue_free)


func chispas(en: Vector3) -> void:
	if not _mallas.has("chispa"):
		var b := BoxMesh.new()
		b.size = Vector3(.008, .008, .05)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("ffe2a0")
		b.material = mat
		_mallas["chispa"] = b
	for i in 3:
		var p := CPUParticles3D.new()
		p.mesh = _mallas["chispa"]
		p.amount = 7
		p.lifetime = .28
		p.one_shot = true
		p.explosiveness = 1
		p.particle_flag_align_y = true
		p.spread = 180
		p.gravity = Vector3(0, -4, 0)
		p.initial_velocity_min = .5
		p.initial_velocity_max = 1.4
		add_child(p)
		p.global_position = en + Vector3(randf_range(-.3, .3), randf_range(-.05, .1), randf_range(-.2, .2))
		p.emitting = false
		var t := p.create_tween()
		t.tween_interval(maxf(.01, i * .22))
		t.tween_callback(p.set_emitting.bind(true))
		t.tween_interval(.6)
		t.tween_callback(p.queue_free)


## Dibuja una vez cada efecto debajo del suelo, donde no se ve. La placa de video arma cada dibujo la primera
## vez que aparece, y sin esto se trababa en el primer disparo y en el primer cañonazo.
func preparar(en: Vector3, alguien: Node3D) -> void:
	var antes := get_children()
	for tam: float in [.26, .3, .4, .42, .45, .55, .6]:
		_nube(tam)
	nube(en, 2, polvo, .26, .6)
	terrones(en, 2, .1)
	chispas(en)
	_marcar_pozo(en)
	get_child(-1).global_position = en
	alguien.probar_fogonazo(en)
	var bola := MeshInstance3D.new()
	bola.mesh = _bala()
	add_child(bola)
	bola.global_position = en
	# El resplandor del cañón obliga a rehacer el dibujo de todo lo que ilumina: que alcance a todo, pero casi apagado
	var l := OmniLight3D.new()
	l.light_energy = .002
	l.omni_range = 60
	add_child(l)
	l.global_position = en + Vector3(0, 6, 0)
	for i in 6:
		await get_tree().process_frame
	for x in get_children():
		if not x in antes and is_instance_valid(x):
			x.queue_free()


## Para empezar de nuevo en el mismo campo.
func limpiar() -> void:
	for m in get_children():
		if m.is_in_group("pozos"):
			m.queue_free()


## La tierra quemada que deja un cañonazo.
func _marcar_pozo(en: Vector3) -> void:
	if not _pozo:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(.5, .5)
		g.fill_to = Vector2(.5, 0)
		g.gradient = Gradient.new()
		g.gradient.set_color(0, Color(.09, .065, .04, .85))
		g.gradient.set_color(1, Color(.2, .15, .09, 0))
		g.gradient.add_point(.45, Color(.14, .1, .06, .6))
		_pozo = StandardMaterial3D.new()
		_pozo.albedo_texture = g
		_pozo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pozo.roughness = 1
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * randf_range(.4, .6)
	m.mesh = q
	m.material_override = _pozo
	m.add_to_group("pozos")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = Vector3(en.x, Escenario.altura(en.x, en.z) + .022, en.z)
	m.quaternion = Quaternion(Vector3.UP, Escenario.pendiente(en.x, en.z)) * Quaternion(Vector3.UP, randf() * TAU)
