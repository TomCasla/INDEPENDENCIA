extends Control
## Menú principal: los dos ejércitos formados antes de la batalla y, a la izquierda, el título y los botones.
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
const IZQUIERDA := 90  # dónde empieza la columna
const BATALLA := "res://escenas/batalla.tscn"
const Desafios := preload("res://scripts/desafios.gd")
const Partidas := preload("res://scripts/partidas.gd")
const Carga := preload("res://scripts/carga.gd")
const Capitulos := preload("res://scripts/capitulos.gd")
const MAPA := "res://escenas/campania.tscn"
const PERSONALIZADA := "res://escenas/personalizada.tscn"

var ui: Interfaz
var son: Sonidos
var _escena: Control
var _menu: Control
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
	elif Desafios.al_abrir:
		_desafios()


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

	# Oscurece a la izquierda, para que se lean el título y los botones
	var g := Gradient.new()
	g.offsets = [0.0, .22, .58]
	g.colors = [Color(.05, .035, .025, .95), Color(.05, .035, .025, .8), Color(.05, .035, .025, 0)]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(1, 0)
	var sombra := TextureRect.new()
	sombra.texture = t
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sombra)
	sombra.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


## El fondo respira despacio y se corre apenas con el mouse.
func _process(delta: float) -> void:
	_t += delta
	_menu.visible = not ui.hay_pantalla()
	var m := (get_local_mouse_position() / size - Vector2(.5, .5)).clampf(-.5, .5)
	var k := maxf(size.x / LIENZO.x, size.y / LIENZO.y) * (1.035 - .015 * cos(_t * .11))
	_escena.scale = Vector2.ONE * k
	_escena.position = _escena.position.lerp((size - LIENZO) / 2 - m * 18, 1.0 if _t == delta else minf(1, delta * 4))


# --- Menú ---

## La columna de la izquierda. Se rehace si cambian las partidas guardadas.
func _armar_menu() -> void:
	if _menu:
		remove_child(_menu)
		_menu.queue_free()
	_menu = Control.new()
	_menu.theme = ui.tema
	_menu.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_menu)
	_menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := ui._columna(6)
	_menu.add_child(v)
	v.position = Vector2(IZQUIERDA, 52)
	var t := ui._titulo("Independencia", 104)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .7))
	t.add_theme_constant_override("shadow_offset_y", 4)
	v.add_child(t)
	var s := ui._titulo("Provincias Unidas, 1816", 30)
	s.add_theme_color_override("font_color", Color("f4f1e6"))
	v.add_child(s)
	v.add_child(_aire(26))
	var d := Campania.datos(0)
	if d:
		v.add_child(_destacado("Continuar", "%s, %s\n%s · %d hombres" % [Campania.LUGARES[d.lugar].nombre, d.fecha, d.grado, d.hombres], Adornos.foto_de_lugar(d.lugar, Campania.LUGARES[d.lugar]), _continuar))
	else:
		v.add_child(_destacado("Nueva campaña", "Tres capítulos,\ndel norte al Perú", Adornos.foto("ejercito"), _nueva))
	v.add_child(_aire(18))
	var l := [["Cargar partida", _cargar if Campania.hay_para_cargar() else Callable()], ["Desafíos históricos", _desafios], ["Batalla personalizada", _ir_a.bind(PERSONALIZADA)], ["Cómo jugar", _como_jugar]]
	if d:
		l.push_front(["Nueva campaña", _nueva])
	for x: Array in l:
		var b := _renglon(x[0], 38, x[1])
		b.disabled = not x[1].is_valid()
		if b.disabled:
			b.tooltip_text = "Todavía no hay ninguna partida guardada"
			b.add_theme_color_override("font_disabled_color", Color("8a7a60"))
		v.add_child(b)
	var abajo := HBoxContainer.new()
	abajo.add_theme_constant_override("separation", 34)
	_menu.add_child(abajo)
	abajo.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	abajo.grow_vertical = GROW_DIRECTION_BEGIN
	abajo.position.x = IZQUIERDA
	abajo.offset_bottom = -52
	for x: Array in [["Opciones", _ver_opciones], ["Créditos", _ver_creditos], ["Salir", get_tree().quit]]:
		var b := _renglon(x[0], 23, x[1])
		b.add_theme_font_override("font", Interfaz.TEXTO)
		b.add_theme_color_override("font_color", Interfaz.CLARO)
		abajo.add_child(b)


func _aire(alto: int) -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.custom_minimum_size.y = alto
	return c


## Un botón de solo texto, en línea con el título.
func _renglon(texto: String, tam: int, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	ui._llano(b, tam)
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	if accion.is_valid():
		b.pressed.connect(accion)
	ui._animar(b)
	return b


## El botón principal: una foto a la izquierda y, sobre azul, qué hace y un detalle.
func _destacado(texto: String, detalle: String, foto: Texture2D, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(500, 142)
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_contents = true
	b.add_theme_font_size_override("font_size", 38)
	b.add_theme_color_override("font_color", Color.WHITE)
	for e: Array in [["normal", "1f4e96"], ["hover", "3268b0"], ["pressed", "1b3d6d"]]:
		var s := ui._caja(Color(e[1]), 200, 12, Interfaz.DORADO)
		s.content_margin_right = 20
		b.add_theme_stylebox_override(e[0], s)
	var pie := ui._subtitulo(b, detalle, 20, 2)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pie.offset_left = 200
	pie.offset_top -= 10
	pie.offset_bottom -= 10
	pie.add_theme_color_override("font_color", Color("e9eefa"))
	var f := TextureRect.new()
	f.texture = foto
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	f.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(f)
	f.position = Vector2(1, 1)
	f.size = Vector2(178, 140)
	b.pressed.connect(accion)
	ui._animar(b)
	return b


func _continuar() -> void:
	if Campania.cargar():
		_ir_a(MAPA)


func _cargar() -> void:
	Partidas.cargar(ui, _ir_a.bind(MAPA), func(): pass, false, _armar_menu)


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


func _desafios() -> void:
	var d := Desafios.new(ui, Desafios.al_abrir)
	Desafios.al_abrir = ""
	d.pelear.connect(func(id: String):
		Campania.pelea = Desafios.preparar(id)
		_ir_a(BATALLA))
	ui.pantalla("Desafíos históricos", d, func(): pass)


func _como_jugar() -> void:
	ui.con("tropa", 170).cartel("Cómo jugar", "[center]La batalla guiada es corta: en unos pocos turnos probás todo.\nLa del valle es entera: la primera de la campaña, suelta.[/center]",
		[["Batalla guiada", _guiada], ["La batalla del valle", _valle], ["Cómo es la campaña", Paginas.mostrar.bind(ui, _como_jugar)], ["Volver", func(): pass]], 640, true)


func _guiada() -> void:
	Campania.pelea = Guia.PELEA.duplicate(true)
	_ir_a(BATALLA)


func _ir_a(escena: String) -> void:
	Carga.ir(get_tree(), escena, "ejercito" if escena == BATALLA else "viaje")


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
