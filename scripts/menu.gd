extends Control
## Menú principal: los dos ejércitos formados antes de la batalla y, abajo, la franja de botones.
## El fondo es una escena del juego (herramientas/sacar_menu.gd) y la bandera flamea encima, sobre el asta.

const Interfaz := preload("res://scripts/interfaz.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Creditos := preload("res://scripts/creditos.gd")
const BANDERA := preload("res://scripts/bandera.gdshader")
const Campania := preload("res://scripts/campania.gd")
const Guia := preload("res://scripts/guia.gd")
const Paginas := preload("res://scripts/paginas.gd")
const Adornos := preload("res://scripts/adornos.gd")
const LIENZO := Vector2(1600, 900)
const BATALLA := "res://escenas/batalla.tscn"
const Partidas := preload("res://scripts/partidas.gd")
const Capitulos := preload("res://scripts/capitulos.gd")
const MAPA := "res://escenas/campania.tscn"
const PERSONALIZADA := "res://escenas/personalizada.tscn"

var ui: Interfaz
var son: Sonidos
var _escena: Control
var _franja: Control
var _nombre: Control
var _t := 0.0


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
		_nueva()


# --- Fondo ---

func _armar_fondo() -> void:
	# Se dibuja en 1600 x 900 y se agranda hasta cubrir la ventana
	_escena = Control.new()
	_escena.size = LIENZO
	_escena.pivot_offset = LIENZO / 2
	_escena.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_escena)
	var f := TextureRect.new()
	f.texture = preload("res://imagenes/menu.jpg")
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.size = LIENZO
	f.mouse_filter = MOUSE_FILTER_IGNORE
	_escena.add_child(f)
	var p := ColorRect.new()
	p.position = Vector2(909, 357)
	p.size = Vector2(168, 184)
	p.modulate = Color(.80, .75, .70)  # la luz de la tarde
	p.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = BANDERA
	p.material = m
	_escena.add_child(p)

	# Oscurece arriba, para el título
	var g := Gradient.new()
	g.offsets = [0.0, .3, .62]
	g.colors = [Color(.05, .035, .025, .86), Color(.05, .035, .025, .5), Color(.05, .035, .025, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	var sombra := TextureRect.new()
	sombra.texture = t
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sombra)
	sombra.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## El fondo respira despacio y se corre apenas con el mouse.
func _process(delta: float) -> void:
	_t += delta
	_nombre.visible = not ui.hay_pantalla()
	_franja.visible = _nombre.visible
	var m := (get_local_mouse_position() / size - Vector2(.5, .5)).clampf(-.5, .5)
	var k := maxf(size.x / LIENZO.x, size.y / LIENZO.y) * (1.035 - .015 * cos(_t * .11))
	_escena.scale = Vector2.ONE * k
	_escena.position = _escena.position.lerp((size - LIENZO) / 2 - m * 18, 1.0 if _t == delta else minf(1, delta * 4))


# --- Menú ---

func _armar_menu() -> void:
	var v := VBoxContainer.new()
	v.theme = ui.tema
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	v.offset_top = 30
	_nombre = v
	var t := ui._titulo("Independencia", 128)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .7))
	t.add_theme_constant_override("shadow_offset_y", 4)
	v.add_child(t)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 22)
	v.add_child(h)
	for i in 3:
		if i == 1:
			var s := ui._titulo("Provincias Unidas, 1816", 30)
			s.add_theme_color_override("font_color", Color("f4f1e6"))
			h.add_child(s)
			continue
		var c := Adornos.Cinta.new(6)
		c.llena = true
		c.custom_minimum_size.x = 190
		c.size_flags_horizontal = 0
		c.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(c)
	_armar_franja()


## Los botones de abajo. Se rehace si cambian las partidas guardadas.
func _armar_franja() -> void:
	if _franja:
		remove_child(_franja)
		_franja.queue_free()
	_franja = VBoxContainer.new()
	_franja.theme = ui.tema
	_franja.add_theme_constant_override("separation", 0)
	add_child(_franja)
	_franja.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_franja.grow_vertical = GROW_DIRECTION_BEGIN
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	_franja.add_child(h)
	var d := Campania.datos(0)
	var l := []
	if d:
		l.append(["Continuar", "%s, %s\n%d hombres" % [Campania.LUGARES[d.lugar].nombre, d.fecha, d.hombres], _continuar])
	l.append_array([
		["Nueva campaña", "Tres capítulos,\ndel norte al Perú", _nueva],
		["Cargar partida", "Tus partidas\nguardadas", _cargar if Campania.hay_para_cargar() else Callable()],
		["Batalla personalizada", "Armá los dos ejércitos\ny elegí el campo", _ir_a.bind(PERSONALIZADA)],
		["Cómo jugar", "Una batalla guiada\nde pocos turnos", _como_jugar],
	])
	for i in l.size():
		var b := Button.new()
		b.text = l[i][0]
		b.custom_minimum_size.y = 132
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 31)
		var azul: bool = i == 0
		for e: Array in [["normal", "1f4e96" if azul else "16100c"], ["hover", "3268b0" if azul else "4a3222"], ["pressed", "1b3d6d" if azul else "3a281c"], ["disabled", "16100c"]]:
			var s := ui._caja(Color(e[1], 1.0 if azul else .92), 8, 10)
			s.border_width_bottom = 0
			s.border_width_right = 0
			s.border_width_left = 1 if i else 0
			b.add_theme_stylebox_override(e[0], s)
		var pie := ui._subtitulo(b, l[i][1], 19, 2)
		pie.offset_top -= 8
		pie.offset_bottom -= 8
		pie.add_theme_color_override("font_color", Color.WHITE if azul else Interfaz.CLARO)
		if azul:
			b.add_theme_color_override("font_color", Color.WHITE)
		b.disabled = not l[i][2].is_valid()
		if b.disabled:
			pie.text = "Todavía no hay\nninguna"
			pie.add_theme_color_override("font_color", Color("8a7a60"))
		else:
			b.pressed.connect(l[i][2])
		ui._animar(b)
		h.add_child(b)
	var p := PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color("0a0705", .96)
	p.add_theme_stylebox_override("panel", e)
	p.custom_minimum_size.y = 56
	_franja.add_child(p)
	var abajo := HBoxContainer.new()
	abajo.alignment = BoxContainer.ALIGNMENT_CENTER
	abajo.add_theme_constant_override("separation", 24)
	p.add_child(abajo)
	for x: Array in [["Opciones", _ver_opciones], ["Créditos", _ver_creditos], ["Salir", get_tree().quit]]:
		var b := Button.new()
		b.text = x[0]
		ui._llano(b, 21, 16)
		b.add_theme_font_override("font", Interfaz.TEXTO)
		b.add_theme_color_override("font_color", Interfaz.CLARO)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.pressed.connect(x[1])
		ui._animar(b)
		abajo.add_child(b)


func _continuar() -> void:
	if Campania.cargar():
		_ir_a(MAPA)


func _cargar() -> void:
	Partidas.cargar(ui, _ir_a.bind(MAPA), func(): pass, false, _armar_franja)


func _nueva() -> void:
	Capitulos.nueva(ui, _prologo, func(): pass)


## La campaña arranca con la batalla del valle, que se puede saltear.
func _prologo(nombre: String, nivel: String) -> void:
	Campania.preparar_prologo(nivel, nombre)
	_ir_a(BATALLA)


## La batalla grande suelta, sin campaña.
func _valle() -> void:
	Campania.pelea = {}
	_ir_a(BATALLA)


func _como_jugar() -> void:
	ui.con("tropa", 170).cartel("Cómo jugar", "[center]La batalla guiada es corta: en unos pocos turnos probás todo.\nLa del valle es entera: la primera de la campaña, suelta.[/center]",
		[["Batalla guiada", _guiada], ["La batalla del valle", _valle], ["Cómo es la campaña", Paginas.mostrar.bind(ui, _como_jugar)], ["Volver", func(): pass]], 640, true)


func _guiada() -> void:
	Campania.pelea = Guia.PELEA.duplicate(true)
	_ir_a(BATALLA)


func _ir_a(escena: String) -> void:
	ui.cartel("Cargando…", "", [])
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(escena)


func _ver_opciones() -> void:
	ui.opciones(Opciones.valores, _opcion, func(): pass)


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
