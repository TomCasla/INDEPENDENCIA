extends Control
## El menú de las pruebas de minijuegos. Es un programa aparte: no abre la campaña ni guarda partidas.

const Interfaz := preload("res://scripts/interfaz.gd")
const Adornos := preload("res://scripts/adornos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Base := preload("res://minijuegos/base.gd")
const JUEGOS := [
	["duelo", "Duelo", "Uno contra uno, a sable o a facón, contra Olañeta, La Serna, Valdés o un cabecilla."],
	["fuego", "Fuego a la orden", "Aguantá la carga de la caballería y elegí cuándo gritar fuego."],
	["persecucion", "Persecución", "A caballo detrás del jefe que se escapa, con las boleadoras."],
	["canon", "Apuntar el cañón", "Cinco balas para abrirle paso a tu tropa en una ciudad."],
	["ciudad", "Entrar a la ciudad", "De noche, entre centinelas, a espiar y a clavar un cañón."],
	["truco", "Truco en el fogón", "A 15 puntos, contra alguien que miente con la cara."],
	["guardia", "Fuego de guardia", "Vigilá el puente y los vados: el primero que entra recibe la descarga."],
	["retirada", "Retirada con retaguardia", "Una unidad cubre y las demás tienen tres turnos para salvarse."],
	["golpe", "Golpe de mano nocturno", "Entrá al campamento dormido, llevate algo y salí antes de la alarma."],
]
var son: Sonidos
var juego: Node


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Base.tema_de_carteles()
	son = Sonidos.new()
	add_child(son)
	Opciones.leer()
	for k: String in ["calidad", "musica", "efectos", "completa"]:
		Opciones.aplicar(k, son, get_window())
	var foto := TextureRect.new()
	foto.texture = load("res://imagenes/menu.jpg")
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.modulate = Color(.42, .4, .38)
	add_child(foto)
	foto.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var m := CenterContainer.new()
	add_child(m)
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	m.add_child(v)
	v.add_child(_texto("Pruebas de minijuegos", 52, Interfaz.DORADO, Interfaz.TITULOS))
	v.add_child(_texto("Nueve pruebas sueltas. No tocan tu campaña ni tus partidas guardadas.", 22, Interfaz.CLARO))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	v.add_child(g)
	for x: Array in JUEGOS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(410, 158)
		b.pressed.connect(abrir.bind(x[0]))
		g.add_child(b)
		var c := VBoxContainer.new()
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.add_theme_constant_override("separation", 5)
		b.add_child(c)
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 12)
		c.add_child(_texto(x[1], 29, Interfaz.DORADO, Interfaz.TITULOS))
		var q := _texto(x[2], 20, Interfaz.CLARO)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.custom_minimum_size.x = 360
		c.add_child(q)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var cal := Button.new()
	cal.text = "Calidad: " + ("Alta" if Opciones.valores.calidad else "Baja")
	cal.pressed.connect(func():
		Opciones.cambiar("calidad", not Opciones.valores.calidad)
		cal.text = "Calidad: %s (cerrá y volvé a abrir)" % ("Alta" if Opciones.valores.calidad else "Baja"))
	h.add_child(cal)
	var pan := Button.new()
	pan.text = "Pantalla completa o ventana"
	pan.pressed.connect(func():
		Opciones.cambiar("completa", not Opciones.valores.completa)
		Opciones.aplicar("completa", son, get_window()))
	h.add_child(pan)
	var s := Button.new()
	s.text = "Salir"
	s.pressed.connect(func(): get_tree().quit())
	h.add_child(s)


func _texto(t: String, tam: int, color: Color, letra: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if letra:
		l.add_theme_font_override("font", letra)
	return l


func abrir(cual: String) -> void:
	if juego:
		return
	son.tocar("clic")
	juego = load("res://minijuegos/%s.gd" % cual).new()
	juego.son = son
	juego.volver.connect(_volver)
	add_child(juego)
	_ver(false)  # si no, los botones del menú siguen atajando el mouse debajo del juego
	juego.empezar.call_deferred()


func _volver() -> void:
	juego.queue_free()
	juego = null
	_ver(true)


func _ver(si: bool) -> void:
	for n in get_children():
		if n is Control:
			n.visible = si
