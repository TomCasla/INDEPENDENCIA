extends CanvasLayer
## El cartel de carga entre una escena y otra: aparece entero, la escena se lee en segundo plano y el cartel se va
## recién cuando lo nuevo ya se dibujó. Vive en la raíz, por encima de las dos escenas.
## Uso: Carga.ir(get_tree(), "res://escenas/batalla.tscn")

const Interfaz := preload("res://scripts/interfaz.gd")
const Adornos := preload("res://scripts/adornos.gd")
const DIBUJOS := 3  # cuadros que se esperan con la escena nueva quieta debajo
static var _en_curso := false
var _todo: Control


## foto: una de imagenes/carteles/, o "".
static func ir(arbol: SceneTree, escena: String, foto := "ejercito") -> void:
	if _en_curso:
		return
	_en_curso = true
	var c: CanvasLayer = new()
	arbol.root.add_child(c)
	c._ir(arbol, escena, foto)


func _ir(arbol: SceneTree, escena: String, foto: String) -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS
	_armar(foto)
	var w := create_tween().set_ignore_time_scale()
	w.tween_property(_todo, "modulate:a", 1.0, .18)
	await w.finished
	# Uno más, para que quede dibujado entero antes de que la escena nueva ocupe a la computadora
	await arbol.process_frame
	await arbol.process_frame
	if arbol.current_scene:
		arbol.current_scene.process_mode = PROCESS_MODE_DISABLED
	arbol.paused = false
	Engine.time_scale = 1.0
	var p: PackedScene
	if ResourceLoader.load_threaded_request(escena) == OK:
		while ResourceLoader.load_threaded_get_status(escena) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await arbol.process_frame
		p = ResourceLoader.load_threaded_get(escena)
	if p == null or arbol.change_scene_to_packed(p) != OK:
		push_error("No se pudo abrir " + escena)
		if arbol.current_scene:
			arbol.current_scene.process_mode = PROCESS_MODE_INHERIT
		_en_curso = false
		queue_free()
		return
	var vieja := arbol.current_scene
	var quieta := 0
	while quieta < DIBUJOS:
		await arbol.process_frame
		# El mapa puede mandar enseguida a una pelea guardada: se espera a la última
		quieta = quieta + 1 if arbol.current_scene and arbol.current_scene == vieja and arbol.current_scene.is_node_ready() else 0
		vieja = arbol.current_scene
	_en_curso = false
	_todo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w = create_tween().set_ignore_time_scale()
	w.tween_property(_todo, "modulate:a", 0.0, .3)
	await w.finished
	queue_free()


func _armar(foto: String) -> void:
	_todo = ColorRect.new()
	_todo.color = Adornos.CUERO
	_todo.modulate.a = 0
	add_child(_todo)
	_todo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t := Adornos.foto(foto)
	if t:
		var f := Adornos.Foto.new(t)
		f.hasta = .8
		_todo.add_child(f)
		f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_todo.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	v.offset_top = -170
	v.offset_bottom = -70
	var l := Label.new()
	l.text = "Cargando…"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Interfaz.TITULOS)
	l.add_theme_font_size_override("font_size", 54)
	l.add_theme_color_override("font_color", Interfaz.DORADO)
	v.add_child(l)
	var c := Adornos.Cinta.new()
	c.custom_minimum_size.x = 300
	v.add_child(c)


## Mientras carga no se toca nada de lo que hay abajo.
func _input(_ev: InputEvent) -> void:
	if _en_curso:
		get_viewport().set_input_as_handled()
