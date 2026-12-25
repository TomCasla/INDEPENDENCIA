extends CanvasLayer
## Carteles, botones y etiquetas. Avisa con señales; no toca las reglas.

signal nivel_elegido(nivel: String)
signal batalla
signal fin_turno
signal girar
signal deshacer
signal retirada
signal otra

const Reglas := preload("res://scripts/reglas.gd")
const TITULOS := preload("res://fuentes/titulos.woff2")
const TEXTO := preload("res://fuentes/texto.woff2")
const NEGRITA := preload("res://fuentes/texto-negrita.woff2")
const DORADO := Color("f7e3b0")
const CLARO := Color("e8d9b8")
const MORAL := ["Moral baja", "Moral normal", "Moral alta"]
const AZUL := Color("1f4e96")
const ROJO := Color("a32520")


class Etiqueta extends Control:
	## Cantidad de hombres, barra y moral sobre cada ficha.
	var hombres := 0
	var inicial := 1
	var moral := 1
	var bando := 0
	var usada := false
	var elegida := false

	func _draw() -> void:
		var fondo := AZUL if bando == 0 else ROJO
		if usada:
			fondo = fondo.lerp(Color("55524e"), .75)
		var r := Rect2(-19, -26, 38, 24)
		draw_rect(r.grow(1.5), Color("ffe680") if elegida else Color("e7cd8c", .9))
		draw_rect(r, fondo)
		draw_string(NEGRITA, Vector2(-19, -7), str(hombres), HORIZONTAL_ALIGNMENT_CENTER, 38, 20, Color.WHITE)
		draw_rect(Rect2(-22, 1, 44, 6), Color("1a1412"))
		var f := float(hombres) / inicial
		draw_rect(Rect2(-21, 2, 42 * f, 4), Color("8fd05e") if f > .5 else (Color("f0b23c") if f > .3 else Color("ea4a35")))
		if moral != 1:
			var s := -1.0 if moral == 2 else 1.0
			var c := Vector2(30, -14)
			var p := PackedVector2Array([c + Vector2(-7, -5 * s), c + Vector2(7, -5 * s), c + Vector2(0, 7 * s)])
			draw_colored_polygon(p, Color("9be86a") if moral == 2 else Color("ff6a4d"))


var raiz: Control
var tema: Theme
var etiquetas: Control
var titulo_estado: Label
var estado: Label
var panel_ficha: PanelContainer
var texto_ficha: RichTextLabel
var panel_ataque: PanelContainer
var texto_ataque: RichTextLabel
var aviso: Label
var registro: Label
var barra: HBoxContainer
var b_fin: Button
var b_girar: Button
var b_deshacer: Button
var b_retirada: Button
var b_batalla: Button
var _cartel: Control
var _lineas: Array[String] = []


func _ready() -> void:
	tema = Theme.new()
	tema.default_font = TEXTO
	tema.default_font_size = 21
	tema.set_stylebox("panel", "PanelContainer", _caja(Color("2a1d15", .93), 18, 12))
	tema.set_color("font_color", "Label", CLARO)
	tema.set_color("default_color", "RichTextLabel", CLARO)
	tema.set_font("normal_font", "RichTextLabel", TEXTO)
	tema.set_font("bold_font", "RichTextLabel", NEGRITA)
	tema.set_font_size("normal_font_size", "RichTextLabel", 21)
	tema.set_font_size("bold_font_size", "RichTextLabel", 21)
	tema.set_font("font", "Button", TITULOS)
	tema.set_font_size("font_size", "Button", 25)
	tema.set_color("font_color", "Button", DORADO)
	tema.set_color("font_hover_color", "Button", Color.WHITE)
	tema.set_color("font_disabled_color", "Button", Color("8a7a60"))
	tema.set_stylebox("normal", "Button", _caja(Color("2a1d15", .95), 20, 8))
	tema.set_stylebox("hover", "Button", _caja(Color("4a3222", .97), 20, 8))
	tema.set_stylebox("pressed", "Button", _caja(Color("5d3f2a"), 20, 8))
	tema.set_stylebox("disabled", "Button", _caja(Color("241a14", .8), 20, 8, Color("6b5636")))
	raiz = Control.new()
	raiz.theme = tema
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	etiquetas = Control.new()
	etiquetas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(etiquetas)

	var izq := VBoxContainer.new()
	izq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	izq.position = Vector2(24, 20)
	raiz.add_child(izq)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	izq.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	titulo_estado = _titulo("La batalla del valle", 31)
	v.add_child(titulo_estado)
	estado = Label.new()
	v.add_child(estado)
	registro = Label.new()
	registro.add_theme_font_size_override("font_size", 19)
	registro.add_theme_color_override("font_color", Color.WHITE)
	registro.add_theme_color_override("font_outline_color", Color("1a1412"))
	registro.add_theme_constant_override("outline_size", 6)
	izq.add_child(registro)

	panel_ficha = PanelContainer.new()
	panel_ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto_ficha = _rico(380)
	panel_ficha.add_child(texto_ficha)
	_esquina(panel_ficha, Control.PRESET_BOTTOM_LEFT)
	panel_ataque = PanelContainer.new()
	panel_ataque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto_ataque = _rico(330)
	panel_ataque.add_child(texto_ataque)
	_esquina(panel_ataque, Control.PRESET_TOP_RIGHT)

	aviso = _titulo("", 34)
	aviso.add_theme_color_override("font_outline_color", Color("1a1412"))
	aviso.add_theme_constant_override("outline_size", 10)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(aviso)
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aviso.offset_top = 26

	barra = HBoxContainer.new()
	barra.alignment = BoxContainer.ALIGNMENT_END
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_theme_constant_override("separation", 10)
	b_retirada = _boton("Retirada", retirada)
	b_deshacer = _boton("Deshacer", deshacer)
	b_girar = _boton("Girar", girar)
	b_fin = _boton("Fin del turno", fin_turno)
	b_batalla = _boton("Empezar la batalla", batalla)
	for b: Button in [b_retirada, b_deshacer, b_girar, b_fin, b_batalla]:
		barra.add_child(b)
	_esquina(barra, Control.PRESET_BOTTOM_RIGHT)
	modo("nada")


func _caja(c: Color, mx: int, my: int, borde := Color("b98f45")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = borde
	s.set_border_width_all(2)
	s.set_corner_radius_all(5)
	s.content_margin_left = mx; s.content_margin_right = mx
	s.content_margin_top = my; s.content_margin_bottom = my
	s.shadow_color = Color(0, 0, 0, .35)
	s.shadow_size = 5
	return s


func _titulo(t: String, tam: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", TITULOS)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", DORADO)
	return l


func _rico(ancho: int) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.custom_minimum_size.x = ancho
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _boton(t: String, s: Signal) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): s.emit())
	return b


func _esquina(c: Control, donde: Control.LayoutPreset) -> void:
	raiz.add_child(c)
	c.set_anchors_and_offsets_preset(donde, Control.PRESET_MODE_MINSIZE, 24)
	c.grow_horizontal = Control.GROW_DIRECTION_END if donde == Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_BEGIN
	c.grow_vertical = Control.GROW_DIRECTION_END if donde == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_BEGIN


## nada, ubicar, jugador, rival
func modo(m: String) -> void:
	barra.visible = m == "ubicar" or m == "jugador"
	b_batalla.visible = m == "ubicar"
	for b: Button in [b_retirada, b_deshacer, b_girar, b_fin]:
		b.visible = m == "jugador"
	if m != "jugador":
		mostrar_ataque(null, null, {}, "")


func anotar(t: String) -> void:
	_lineas.append(t)
	if _lineas.size() > 5:
		_lineas.pop_front()
	registro.text = "\n".join(_lineas)


func borrar_registro() -> void:
	_lineas.clear()
	registro.text = ""


func avisar(t: String, dura := 0.0) -> void:
	aviso.text = t
	aviso.modulate.a = 1
	if dura > 0:
		var w := create_tween()
		w.tween_property(aviso, "modulate:a", 0.0, .5).set_delay(dura)


static func rango(a: int, b: int) -> String:
	return str(a) if a == b else "%d a %d" % [a, b]


static func titulo_bb(t: String) -> String:
	return "[font=res://fuentes/titulos.woff2][font_size=28][color=#f7e3b0]%s[/color][/font_size][/font]\n" % t


func mostrar_ficha(f: Reglas.Ficha, jugando: bool) -> void:
	panel_ficha.visible = f != null
	if f == null:
		return
	var t := titulo_bb(Reglas.TIPOS[f.tipo].nombre + ("" if f.bando == 0 else (" realistas" if f.tipo in ["F", "A"] else " realista")))
	t += "Hombres [b]%d[/b] de %d · %s\n" % [f.hombres, f.inicial, MORAL[f.moral]]
	t += ("Tiro %d (alcance %d) · " % [f.tiro, f.alcance] if f.tiro else "") + "Choque %d · Defensa %d\n" % [f.choque, f.defensa]
	var ter := Reglas.terreno(f.pos)
	if ter == "L":
		t += "[color=#bfe08a]En una loma: +25 % de bajas contra el que está abajo[/color]\n"
	elif ter == "B":
		t += "[color=#bfe08a]En el bosque: recibe la mitad de los disparos[/color]\n"
	if f.bando == 0 and jugando:
		var q := f.pasos - f.movidos
		if f.ataco:
			t += "[color=#b9a37c]Ya atacó[/color]"
		elif q <= 0:
			t += "[color=#b9a37c]Ya no puede moverse ni atacar[/color]"
		elif f.tipo == "A":
			t += "[color=#f0cf7a]Puede mover una casilla o disparar[/color]"
		elif f.frenada:
			t += "[color=#f0cf7a]El bosque la frenó, pero puede atacar[/color]"
		else:
			t += "[color=#f0cf7a]Le quedan %d acciones; atacar usa una y es lo último[/color]" % q if q > 1 else "[color=#f0cf7a]Le queda una acción: mover o atacar[/color]"
	else:
		t += "Huye con %d hombres o menos" % (ceili(f.inicial * Reglas.HUYE) - 1)
	texto_ficha.text = t


func mostrar_ataque(a: Reglas.Ficha, b: Reglas.Ficha, p: Dictionary, modo_ataque: String) -> void:
	panel_ataque.visible = a != null
	if a == null:
		return
	var t := titulo_bb(("Cargar contra " if modo_ataque == "choque" else "Disparar contra ") + {"I": "la infantería", "F": "los fusileros", "C": "la caballería", "A": "los cañones", "G": "el general"}[b.tipo])
	if p.lado in ["costado", "espalda"]:
		t += "[color=#f0cf7a]%s[/color]\n" % ("De costado: +50 % de bajas" if p.lado == "costado" else "Por la espalda: el doble de bajas")
	t += "Bajas del rival: [b]%s[/b]%s\n" % [rango(p.min, p.max), "" if not p.puede_huir else ("  [color=#9be86a]huye[/color]" if p.huye else "  [color=#9be86a]puede huir[/color]")]
	t += "Bajas propias: [b]%s[/b]\n" % rango(p.resp_min, p.resp_max)
	t += "[color=#b9a37c]Clic para atacar[/color]"
	texto_ataque.text = t


func cerrar_cartel() -> void:
	if _cartel:
		_cartel.queue_free()
		_cartel = null


## Cartel central. botones: [[texto, acción], ...]
func cartel(titulo: String, texto: String, botones: Array, ancho := 860) -> void:
	cerrar_cartel()
	_cartel = ColorRect.new()
	_cartel.color = Color(0.05, 0.03, 0.02, .5)
	raiz.add_child(_cartel)
	_cartel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	_cartel.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _caja(Color("2a1d15", .97), 40, 28))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	var l := _titulo(titulo, 46)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var r := _rico(ancho)
	r.add_theme_font_size_override("normal_font_size", 23)
	r.add_theme_font_size_override("bold_font_size", 23)
	r.text = texto
	v.add_child(r)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	for x: Array in botones:
		var b := Button.new()
		b.text = x[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func():
			cerrar_cartel()
			x[1].call())
		h.add_child(b)


func hay_cartel() -> bool:
	return _cartel != null


## Número que sube y se borra: "-6".
func flotar(en: Vector2, t: String, col: Color) -> void:
	var l := _titulo(t, 38)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("1a1412"))
	l.add_theme_constant_override("outline_size", 9)
	l.position = en + Vector2(-20, -50)
	raiz.add_child(l)
	var w := create_tween().set_parallel()
	w.tween_property(l, "position:y", l.position.y - 55, 1.3)
	w.tween_property(l, "modulate:a", 0.0, .5).set_delay(.8)
	w.chain().tween_callback(l.queue_free)
