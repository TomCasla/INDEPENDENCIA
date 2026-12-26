extends Control
## Menú principal. El fondo son capas: los Andes, banderas, próceres y chispas.
## De dónde sale cada imagen: imagenes/CREDITOS.txt.

const Interfaz := preload("res://scripts/interfaz.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Creditos := preload("res://scripts/creditos.gd")
const BANDERA := preload("res://scripts/bandera.gdshader")
const Campania := preload("res://scripts/campania.gd")
const Guia := preload("res://scripts/guia.gd")
const Paginas := preload("res://scripts/paginas.gd")
const BATALLA := "res://escenas/batalla.tscn"
const Capitulos := preload("res://scripts/capitulos.gd")
const MAPA := "res://escenas/campania.tscn"
const PERSONALIZADA := "res://escenas/personalizada.tscn"

var ui: Interfaz
var son: Sonidos
var _capas: Array[Array] = []  # [nodo, cuánto se corre con el mouse, posición]
var _escena: Control


func _ready() -> void:
	son = Sonidos.new()
	add_child(son)
	ui = Interfaz.new()
	ui.solo_carteles = true
	ui.sonar.connect(son.tocar)
	add_child(ui)
	Opciones.leer()
	for k: String in Opciones.valores:
		Opciones.aplicar(k, son, get_window())
	_armar_fondo()
	_armar_menu()
	if Capitulos.al_abrir:
		Capitulos.al_abrir = false
		_capitulos()


# --- Fondo ---

func _armar_fondo() -> void:
	var fondo := TextureRect.new()
	fondo.texture = preload("res://imagenes/fondo.jpg")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fondo.pivot_offset_ratio = Vector2(.6, .4)
	var w := fondo.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	w.tween_property(fondo, "scale", Vector2.ONE * 1.07, 28.0).from(Vector2.ONE * 1.01)
	w.tween_property(fondo, "scale", Vector2.ONE * 1.01, 28.0)

	# Todo lo demás se dibuja en 1600 x 900, pegado abajo a la derecha
	_escena = Control.new()
	add_child(_escena)
	_escena.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_bandera_realista(Vector2(1452, 372), Vector2(116, 92))
	_pano(Rect2(697, 71, 312, 272), false, 14.0)  # en el asta que lleva Belgrano
	_imagen(preload("res://imagenes/proceres.png"), Rect2(-50, -30, 1680, 945), 14.0)
	_chispas()

	# Oscurece el lado del menú y los bordes
	var g := Gradient.new()
	g.offsets = [0.0, .3, .52]
	g.colors = [Color(.05, .03, .02, .93), Color(.05, .03, .02, .78), Color(.05, .03, .02, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	var sombra := TextureRect.new()
	sombra.texture = t
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(sombra)
	sombra.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for c in get_children():
		if c is Control:
			_sin_mouse(c)


func _sin_mouse(c: Control) -> void:
	c.mouse_filter = MOUSE_FILTER_IGNORE
	for x in c.get_children():
		if x is Control:
			_sin_mouse(x)


func _imagen(t: Texture2D, r: Rect2, corre: float) -> TextureRect:
	var i := TextureRect.new()
	i.texture = t
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.position = r.position - Vector2(1600, 900)
	i.size = r.size
	_escena.add_child(i)
	_capas.append([i, corre, i.position])
	return i


## El paño de una bandera, que flamea con bandera.gdshader.
func _pano(r: Rect2, realista: bool, corre: float) -> ColorRect:
	var p := ColorRect.new()
	p.position = r.position - Vector2(1600, 900)
	p.size = r.size
	var m := ShaderMaterial.new()
	m.shader = BANDERA
	m.set_shader_parameter("realista", realista)
	p.material = m
	_escena.add_child(p)
	_capas.append([p, corre, p.position])
	return p


## La de la columna realista, a lo lejos.
func _bandera_realista(en: Vector2, tam: Vector2) -> void:
	var p := _pano(Rect2(en, tam), true, 5.0)
	p.modulate = Color(.95, .84, .74)
	var a := ColorRect.new()
	a.color = Color("2e1c12")
	a.position = Vector2(-3, 4)
	a.size = Vector2(3, 330)
	p.add_child(a)


func _chispas() -> void:
	var c := CPUParticles2D.new()
	c.position = Vector2(-450, 20)
	c.amount = 46
	c.lifetime = 7.0
	c.preprocess = 7.0
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.emission_rect_extents = Vector2(620, 10)
	c.direction = Vector2(.35, -1)
	c.spread = 25
	c.gravity = Vector2(6, -9)
	c.initial_velocity_min = 40
	c.initial_velocity_max = 120
	c.scale_amount_min = 1.5
	c.scale_amount_max = 3.5
	var g := Gradient.new()
	g.offsets = [0.0, .15, .6, 1.0]
	g.colors = [Color(1, .8, .4, 0), Color(1, .75, .35, .9), Color(1, .45, .15, .6), Color(.8, .2, .05, 0)]
	c.color_ramp = g
	_escena.add_child(c)


func _process(delta: float) -> void:
	var m := (get_local_mouse_position() / size - Vector2(.5, .5)).clampf(-.5, .5)
	for x in _capas:
		x[0].position = x[0].position.lerp(x[2] - m * x[1], minf(1, delta * 4))


# --- Menú ---

func _armar_menu() -> void:
	var v := VBoxContainer.new()
	v.theme = ui.tema
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	v.grow_vertical = GROW_DIRECTION_BOTH
	v.offset_left = 90
	var e := TextureRect.new()
	e.texture = preload("res://imagenes/armas.png")
	e.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	e.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	e.custom_minimum_size = Vector2(430, 170)
	e.size_flags_horizontal = SIZE_SHRINK_BEGIN
	e.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(e)
	var t := ui._titulo("Independencia", 78)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .8))
	t.add_theme_constant_override("shadow_offset_y", 4)
	v.add_child(t)
	var s := ui._titulo("Provincias Unidas, 1816", 30)
	s.add_theme_color_override("font_color", Interfaz.CLARO)
	v.add_child(s)
	var aire := Control.new()
	aire.custom_minimum_size.y = 6
	v.add_child(aire)
	for x: Array in [
		["Campaña", _campania], ["Batalla personalizada", _ir_a.bind(PERSONALIZADA)], ["Cómo jugar", _como_jugar],
		["Opciones", _ver_opciones], ["Créditos", _ver_creditos], ["Salir", get_tree().quit],
	]:
		var b := Button.new()
		b.text = x[0]
		b.custom_minimum_size = Vector2(430, 58)
		b.size_flags_horizontal = SIZE_SHRINK_BEGIN
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 29)
		v.add_child(b)
		b.pressed.connect(x[1])
		ui._animar(b)


func _campania() -> void:
	var l := []
	if Campania.hay_guardada():
		l.append(["Continuar", _continuar])
	if Campania.hay_para_cargar():
		l.append(["Cargar partida", func(): ui.cartel_cargar(Campania, _ir_a.bind(MAPA), _campania)])
	l.append_array([["Nueva campaña", _capitulos], ["La batalla del valle", _valle], ["Volver", func(): pass]])
	ui.con("marcha", 170).cartel("Campaña", "", l, 640, true)


func _continuar() -> void:
	if Campania.cargar():
		_ir_a(MAPA)


func _capitulos() -> void:
	Capitulos.mostrar(ui, _campania, _nueva)


func _nueva() -> void:
	var t := "¿Qué tan bien piensan los rivales en las peleas?\nSus tropas valen siempre lo mismo que las tuyas."
	if Campania.hay_guardada():
		t += "\n\n[b]Reemplaza a la partida automática.[/b] Las que guardaste aparte quedan como están."
	ui.con("general", 170).cartel("Capítulo 1: Campaña del Norte", "[center]%s[/center]" % t, [["Fácil", _nombrar.bind("facil")], ["Normal", _nombrar.bind("normal")], ["Difícil", _nombrar.bind("dificil")], [], ["Volver", _capitulos]], 640, true)


func _nombrar(nivel: String) -> void:
	ui.pedir_nombre("", Campania.NOMBRE_MAX, _prologo.bind(nivel), _nueva)


## La campaña arranca con la batalla del valle, que se puede saltear.
func _prologo(nombre: String, nivel: String) -> void:
	Campania.preparar_prologo(nivel, nombre)
	_ir_a(BATALLA)


## La batalla grande suelta, sin campaña.
func _valle() -> void:
	Campania.pelea = {}
	_ir_a(BATALLA)


func _como_jugar() -> void:
	ui.con("tropa", 170).cartel("Cómo jugar", "[center]La batalla guiada es corta: en unos pocos turnos probás todo.[/center]",
		[["Batalla guiada", _guiada], ["Cómo es la campaña", Paginas.mostrar.bind(ui, _como_jugar)], ["Volver", func(): pass]], 640, true)


func _guiada() -> void:
	Campania.pelea = Guia.PELEA.duplicate(true)
	_ir_a(BATALLA)


func _ir_a(escena: String) -> void:
	ui.cartel("Cargando…", "", [])
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(escena)


func _ver_opciones() -> void:
	ui.con("pausa", 150).cartel("Opciones", ui.cuerpo_opciones(Opciones.valores, _opcion), [["Volver", func(): pass]])


func _opcion(k: String, v: Variant) -> void:
	Opciones.cambiar(k, v)
	Opciones.aplicar(k, son, get_window())


func _ver_creditos() -> void:
	ui.cartel("Créditos", Creditos.TEXTO, [["Volver", func(): pass]], 1100)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_ESCAPE: ui.cerrar_cartel()
			KEY_F11: _opcion("completa", not Opciones.valores.completa)
