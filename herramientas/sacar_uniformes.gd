extends SceneTree
## Saca las estampas de cada tipo de unidad y categoría para «Tu tropa» (imagenes/tropa/). Rehacerlas si cambian los uniformes.
## godot --path . --script res://herramientas/sacar_uniformes.gd
const Figuras := preload("res://scripts/figuras.gd")
const Utileria := preload("res://scripts/utileria.gd")
const DESTINO := "res://imagenes/tropa"
const TAM := Vector2i(420, 300)
var _vista: SubViewport
var _grupo: Node3D


func poner(tipo: String, cat: int, en: Vector3, giro := 0.0, pose := "quieto", k := 0.0) -> void:
	var m := MeshInstance3D.new()
	_grupo.add_child(m)
	Figuras.vestir(m, tipo, 0, int(absf(en.x) * 10) % 3, cat)
	Figuras.posar(m, pose, k)
	m.position = en
	m.rotation.y = giro


func cosa(malla: Mesh, en: Vector3, giro := 0.0, escala := 1.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = Figuras.material()
	_grupo.add_child(m)
	m.position = en
	m.rotation.y = giro
	m.scale = Vector3.ONE * escala


func bandera(en: Vector3, alto: float, ancho: float) -> void:
	var b := Utileria.bandera(0, alto, ancho)
	_grupo.add_child(b)
	b.position = en


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DESTINO)
	_vista = SubViewport.new()
	_vista.size = TAM
	_vista.transparent_bg = true
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child.call_deferred(_vista)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cdd6e0")
	e.ambient_light_energy = .95
	var w := WorldEnvironment.new()
	w.environment = e
	_vista.add_child(w)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-35, 35, 0)
	s.light_color = Color("ffe7c2")
	s.light_energy = 1.75
	_vista.add_child(s)
	var cam := Camera3D.new()
	cam.fov = 24
	_vista.add_child(cam)
	for x: Array in [["G", 0], ["GC", 0], ["I", 0], ["I", 1], ["I", 2], ["I", 3], ["F", 0], ["F", 1], ["F", 2], ["F", 3], ["C", 0], ["C", 1], ["C", 2], ["C", 3], ["A", 0], ["A", 1], ["A", 2], ["A", 3]]:
		_grupo = Node3D.new()
		_vista.add_child(_grupo)
		var mira := Vector3(0, 1.0, 0)
		var lejos := 3.3
		var t: String = x[0]
		match t:
			"G":
				bandera(Vector3(.1, 0, -.5), 1.7, .72)
				poner("J", 4, Vector3(-.15, 0, 0), .25)
				mira.y = 1.0
				lejos = 3.0
			"GC":
				bandera(Vector3(.35, 0, -.8), 2.1, .88)
				poner("K", 4, Vector3(-.2, 0, 0), .5)
				mira.y = 1.2
				lejos = 4.2
			"C":
				poner("C", x[1], Vector3(.75, 0, -.9), .45, "quieto", .4)
				poner("C", x[1], Vector3(-.3, 0, 0), .5)
				mira.y = 1.2
				lejos = 4.1
			"A":
				cosa(Figuras.canon(), Vector3(.35, 0, .25), .7, 1.75)
				poner("S", x[1], Vector3(-.5, 0, .1), .25)
				poner("S", x[1], Vector3(.75, 0, -.75), -.1, "quieto", .5)
				mira.y = .85
				lejos = 3.9
			_:
				poner(t, x[1], Vector3(.55, 0, -.6), .15, "quieto", .5)
				poner(t, x[1], Vector3(-.62, 0, -.45), .25, "quieto", .25)
				poner(t, x[1], Vector3(0, 0, .1), .2, "apunta" if t == "F" else "quieto")
		for i in 2: await process_frame
		cam.look_at_from_position(mira + Vector3(0, .1, lejos), mira)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		_vista.get_texture().get_image().save_webp("%s/%s%d.webp" % [DESTINO, t, x[1]], true, .9)
		_grupo.queue_free()
	quit()
