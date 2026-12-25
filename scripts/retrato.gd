extends SubViewportContainer
## Retrato en vivo de una unidad: la misma figura del campo, de cerca.

const Figuras := preload("res://scripts/figuras.gd")
var _vista: SubViewport
var _eje: Node3D
var _figura: MeshInstance3D
var _extra: MeshInstance3D
var _cam: Camera3D
var _t := 0.0
var pose := "quieto"
var _de := ""  # a quién muestra, para no cambiarle la cara cada vez que se refresca el panel


func _init(lado := 118) -> void:
	custom_minimum_size = Vector2(lado, lado)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista = SubViewport.new()
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vista)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("54603a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c9d4e0")
	e.ambient_light_energy = .6
	var w := WorldEnvironment.new()
	w.environment = e
	_vista.add_child(w)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-35, -40, 0)
	s.light_color = Color("ffe7c2")
	s.light_energy = 1.4
	_vista.add_child(s)
	_eje = Node3D.new()
	_vista.add_child(_eje)
	_figura = MeshInstance3D.new()
	_eje.add_child(_figura)
	_extra = MeshInstance3D.new()
	_eje.add_child(_extra)
	_cam = Camera3D.new()
	_cam.fov = 30
	_vista.add_child(_cam)


func mostrar(tipo: String, bando: int) -> void:
	var de := "%s%d%s" % [tipo, bando, Figuras.bandidos]
	if de == _de:
		return
	_de = de
	_extra.mesh = null
	pose = "quieto"
	_figura.position = Vector3.ZERO
	var mira := Vector3(0, .88, 0)
	var lejos := 1.5
	match tipo:
		"C":
			Figuras.vestir(_figura, "C", bando)
			mira.y = 1.0
			lejos = 2.9
		"A":
			Figuras.vestir(_figura, "S", bando)
			_figura.position = Vector3(-.42, 0, -.1)
			_extra.mesh = Figuras.canon()
			_extra.scale = Vector3.ONE * 1.6
			_extra.position = Vector3(.15, 0, 0)
			mira.y = .6
			lejos = 2.7
		"G": Figuras.vestir(_figura, "J", bando)
		"F":
			Figuras.vestir(_figura, "F", bando)
			pose = "apunta"
		_: Figuras.vestir(_figura, tipo, bando)
	_cam.position = mira + Vector3(0, .12, lejos)
	_cam.look_at_from_position(_cam.position, mira)


func _process(d: float) -> void:
	if is_visible_in_tree():
		_t += d
		if _figura.mesh:
			Figuras.posar(_figura, pose, _t * .16)
		_eje.rotation.y = -.45 + sin(_t * .8) * .22
