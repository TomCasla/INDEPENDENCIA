extends CanvasLayer
## Paneles, botones, carteles y etiquetas. Avisa con señales; no toca las reglas.

signal batalla
signal fin_turno
signal girar
signal deshacer
signal formar(cual: String)
signal unir
signal retirada
signal pausa
signal rapido
signal saltear
signal tarjeta(id: int)
signal sonar(cual: String)
signal orden(cual: String)

const Reglas := preload("res://scripts/reglas.gd")
const Habilidades := preload("res://scripts/habilidades.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Retrato := preload("res://scripts/retrato.gd")
const Adornos := preload("res://scripts/adornos.gd")
const TITULOS := preload("res://fuentes/titulos.woff2")
const TEXTO := preload("res://fuentes/texto.woff2")
const NEGRITA := preload("res://fuentes/texto-negrita.woff2")
const DORADO := Color("f7e3b0")
const CLARO := Color("e8d9b8")
const APAGADO := Color("b9a37c")
const VERDE := Color("9be86a")
const NARANJA := Color("ffb52e")
const COLORADO := Color("ff8a6d")
const AZUL := Color("1f4e96")
const ROJO := Color("a32520")
const MORAL := ["Moral baja", "Moral normal", "Moral alta"]
const ICONOS := {
	"hombres": preload("res://iconos/hombres.svg"), "tiro": preload("res://iconos/tiro.svg"), "choque": preload("res://iconos/choque.svg"),
	"defensa": preload("res://iconos/defensa.svg"), "alcance": preload("res://iconos/alcance.svg"), "pasos": preload("res://iconos/pasos.svg"),
	"girar": preload("res://iconos/girar.svg"), "deshacer": preload("res://iconos/deshacer.svg"), "retirada": preload("res://iconos/retirada.svg"),
	"fin": preload("res://iconos/fin.svg"), "batalla": preload("res://iconos/batalla.svg"), "pausa": preload("res://iconos/pausa.svg"),
	"normal": preload("res://iconos/normal.svg"), "linea": preload("res://iconos/linea.svg"), "columna": preload("res://iconos/columna.svg"), "cuadro": preload("res://iconos/cuadro.svg"),
	"rapido": preload("res://iconos/rapido.svg"), "guardar": preload("res://iconos/guardar.svg"), "mapa": preload("res://iconos/mapa.svg"), "saltear": preload("res://iconos/saltear.svg"),
	"arenga": preload("res://iconos/arenga.svg"), "voz": preload("res://iconos/voz.svg"), "sequito": preload("res://iconos/C.svg"),
	"leyenda": preload("res://iconos/leyenda.svg"), "ataque": preload("res://iconos/carga.svg"), "otra": preload("res://iconos/otra.svg"),
	"moneda": preload("res://iconos/moneda.svg"), "calendario": preload("res://iconos/calendario.svg"),
	"fogata": preload("res://iconos/fogata.svg"), "grado": preload("res://iconos/grado.svg"),
	"I": preload("res://iconos/I.svg"), "F": preload("res://iconos/F.svg"), "C": preload("res://iconos/C.svg"),
	"A": preload("res://iconos/A.svg"), "G": preload("res://iconos/G.svg"),
}
const AYUDA_FORMAS := {
	"": "Tres filas: sin ventajas ni riesgos",
	"linea": "+2 al tirar. Avanza una sola casilla por turno",
	"columna": "+2 al cargar. Los tiros y los cañones le pegan más",
	"cuadro": "+4 de defensa contra la caballería, sin costado ni espalda. No se mueve ni carga, y los tiros le pegan más",
}
const AYUDA_DATOS := {"tiro": "Tiro", "alcance": "Alcance", "choque": "Choque", "defensa": "Defensa", "pasos": "Pasos"}
const NOMBRES := {"I": "la infantería", "F": "los fusileros", "C": "la caballería", "A": "los cañones", "G": "el general"}


class Galones extends Control:
	## Los galones de la categoría de una unidad: ninguno para la milicia, y de uno a tres para las demás.
	static func pintar(donde: CanvasItem, en: Vector2, cat: int, c := Color("f2c95c"), tam := 1.0) -> void:
		for i in cat:
			var y := en.y - i * 5.5 * tam
			donde.draw_polyline(PackedVector2Array([Vector2(en.x - 7 * tam, y), Vector2(en.x, y - 5 * tam), Vector2(en.x + 7 * tam, y)]), c, 2.6 * tam, true)

	var cat := 0

	func _init(cat_ := 0) -> void:
		cat = cat_
		custom_minimum_size = Vector2(26, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		pintar(self, Vector2(size.x / 2, size.y / 2 + 3 + cat * 3.2), cat, Color("f2c95c"), 1.25)


class Etiqueta extends Control:
	## Cantidad de hombres, barra y moral sobre cada ficha.
	var hombres := 0
	var inicial := 1
	var moral := 1
	var bando := 0
	var cat := 0
	var usada := false
	var elegida := false
	var peligro := false
	var recordar := false

	func _draw() -> void:
		var fondo := AZUL if bando == 0 else ROJO
		if usada:
			fondo = fondo.lerp(Color("55524e"), .75)
		var r := Rect2(-19, -26, 38, 24)
		draw_rect(r.grow(1.5), Color("ffe680") if elegida or recordar else Color("e7cd8c", .9))
		draw_rect(r, fondo)
		draw_string(NEGRITA, Vector2(-19, -7), str(hombres), HORIZONTAL_ALIGNMENT_CENTER, 38, 20, Color.WHITE)
		draw_rect(Rect2(-22, 1, 44, 6), Color("1a1412"))
		var f := float(hombres) / inicial
		draw_rect(Rect2(-21, 2, 42 * f, 4), Color("8fd05e") if f > .5 else (Color("f0b23c") if f > .3 else Color("ea4a35")))
		Galones.pintar(self, Vector2(-29, 5), cat, Color("f2c95c"), .7)
		if moral != 1:
			var s := -1.0 if moral == 2 else 1.0
			var c := Vector2(30, -14)
			var p := PackedVector2Array([c + Vector2(-7, -5 * s), c + Vector2(7, -5 * s), c + Vector2(0, 7 * s)])
			draw_colored_polygon(p, Color("9be86a") if moral == 2 else Color("ff6a4d"))
		if peligro:
			draw_circle(Vector2(-30, -14), 11, Color("1a1412"))
			draw_circle(Vector2(-30, -14), 9.5, Color("ffb52e"))
			draw_string(NEGRITA, Vector2(-40, -7), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 20, Color("1a1412"))


class Barra extends Control:
	## Barra de hombres. "caen" y "quizas" muestran las bajas esperadas.
	var valor := 1.0
	var caen := 0.0
	var quizas := 0.0
	var tono := Color("8fd05e")

	func _init(alto := 14) -> void:
		custom_minimum_size = Vector2(60, alto)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("120d0a"))
		var a := size - Vector2(4, 4)
		draw_rect(Rect2(2, 2, a.x * valor, a.y), Color("d8402c"))
		draw_rect(Rect2(2, 2, a.x * maxf(0, valor - caen), a.y), Color("f0a03c"))
		draw_rect(Rect2(2, 2, a.x * maxf(0, valor - quizas), a.y), tono)
		draw_rect(Rect2(2, 2, a.x * valor, a.y * .35), Color(1, 1, 1, .16))
		draw_rect(Rect2(Vector2.ZERO, size), Color("b98f45"), false, 1.5)


class Tarjeta extends Control:
	## Acceso rápido a una unidad propia.
	var tipo := "I"
	var cat := 0  # la categoría, en galones
	var hombres := 0
	var inicial := 1
	var usada := false
	var elegida := false
	var recordar := false
	var encima := false

	func _init() -> void:
		custom_minimum_size = Vector2(190, 44)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var marcada := elegida or recordar
		draw_rect(Rect2(r.position + Vector2(0, 2), r.size), Color(0, 0, 0, .35))
		draw_rect(r, Color("4a3222") if encima or elegida else Color("2a1d15", .94))
		draw_rect(Rect2(0, 0, size.x, size.y * .45), Color(1, .85, .6, .05))
		draw_rect(Rect2(0, 0, 38, size.y), Color("55524e") if usada else Color("2f5f9f"))
		var c := Color(1, 1, 1, .45 if usada else 1.0)
		draw_texture_rect(ICONOS[tipo], Rect2(6, size.y / 2 - 13, 26, 26), false, c)
		draw_string(TEXTO, Vector2(47, 21), Reglas.TIPOS[tipo].nombre, HORIZONTAL_ALIGNMENT_LEFT, 82, 17, Color(CLARO, c.a))
		draw_string(NEGRITA, Vector2(size.x - 50, 23), str(hombres), HORIZONTAL_ALIGNMENT_RIGHT, 41, 20, Color(DORADO, c.a))
		Galones.pintar(self, Vector2(size.x - 56, 22), cat, Color("f2c95c", c.a), .85)
		var f := float(hombres) / inicial
		draw_rect(Rect2(47, 30, size.x - 56, 6), Color("120d0a"))
		draw_rect(Rect2(48, 31, (size.x - 58) * f, 4), Color("8fd05e") if f > .5 else (Color("f0b23c") if f > .3 else Color("ea4a35")))
		draw_rect(r, Color("ffe680") if marcada else Color("b98f45"), false, 3.0 if marcada else 1.5)


var solo_carteles := false  # el menú principal usa los carteles y el tema, sin los paneles
var raiz: Control
var tema: Theme
var etiquetas: Control
var titulo: Label
var rivales: Label  # cómo se llama el otro bando
var estado: Label
var ronda: Label
var fuerzas: Adornos.Fuerzas
var derecha: VBoxContainer  # los datos de la batalla y, debajo, el ataque o lo último que pasó
var panel_ficha: PanelContainer
var panel_ataque: PanelContainer
var aviso: Label
var registro: Label
var barra: HBoxContainer
var tarjetas: VBoxContainer
var ordenes: HBoxContainer  # las habilidades del general que se usan en la batalla
var b_fin: Button
var b_girar: Button
var b_deshacer: Button
var b_retirada: Button
var b_batalla: Button
var b_rapido: Button
var b_saltear: Button
var b_pausa: Button
var _cartel: Control
var _al_cerrar := Callable()
var _lineas: Array[String] = []
var _foto := ""  # la imagen del próximo cartel; ver con()
var _alto_foto := 210.0
var _f := {}
var _a := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar_tema()
	raiz = Control.new()
	raiz.theme = tema
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if solo_carteles:
		return
	etiquetas = Control.new()
	etiquetas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(etiquetas)
	_armar_estado()
	_armar_ficha()
	_armar_ataque()

	aviso = _titulo("", 34)
	aviso.add_theme_color_override("font_outline_color", Color("1a1412"))
	aviso.add_theme_constant_override("outline_size", 10)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(aviso)
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aviso.offset_top = 26

	tarjetas = VBoxContainer.new()
	tarjetas.add_theme_constant_override("separation", 5)
	tarjetas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(tarjetas)
	tarjetas.position = Vector2(24, 92)

	ordenes = HBoxContainer.new()
	ordenes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ordenes.add_theme_constant_override("separation", 6)
	raiz.add_child(ordenes)
	ordenes.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ordenes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ordenes.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ordenes.offset_right = -24
	ordenes.offset_bottom = -100

	barra = HBoxContainer.new()
	barra.alignment = BoxContainer.ALIGNMENT_END
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_theme_constant_override("separation", 10)
	b_retirada = _boton("Retirada", retirada, "retirada", "Abandonar el campo y salvar a los que quedan")
	b_deshacer = _boton("Deshacer", deshacer, "deshacer", "Volver atrás el último movimiento (Z)")
	b_girar = _boton("Girar", girar, "girar", "Girar la unidad elegida (G, o clic derecho en una casilla)")
	b_fin = _boton("Fin del turno", fin_turno, "fin", "Terminar el turno (Enter)")
	b_batalla = _boton("Empezar la batalla", batalla, "batalla", "")
	b_rapido = _boton("Rápido", rapido, "rapido", "Cámara rápida en el turno del rival (Espacio la acelera un momento)")
	b_rapido.toggle_mode = true
	b_saltear = _boton("Saltear", saltear, "saltear", "Ir directo al final del turno del rival")
	for b: Button in [b_fin, b_batalla]:
		_principal(b)
	for b: Button in [b_retirada, b_deshacer, b_girar, b_fin, b_batalla, b_rapido, b_saltear]:
		barra.add_child(b)
	_esquina(barra, Control.PRESET_BOTTOM_RIGHT)
	modo("nada")


func _armar_tema() -> void:
	tema = Theme.new()
	tema.default_font = TEXTO
	tema.default_font_size = 21
	tema.set_stylebox("panel", "PanelContainer", Adornos.Marco.new())
	tema.set_stylebox("panel", "TooltipPanel", _caja(Color("1a1412", .97), 10, 6))
	tema.set_color("font_color", "TooltipLabel", CLARO)
	tema.set_font_size("font_size", "TooltipLabel", 18)
	tema.set_color("font_color", "Label", CLARO)
	tema.set_color("default_color", "RichTextLabel", CLARO)
	tema.set_font("normal_font", "RichTextLabel", TEXTO)
	tema.set_font("bold_font", "RichTextLabel", NEGRITA)
	tema.set_font_size("normal_font_size", "RichTextLabel", 21)
	tema.set_font_size("bold_font_size", "RichTextLabel", 21)
	tema.set_constant("h_separation", "Button", 9)
	tema.set_constant("icon_max_width", "Button", 26)
	tema.set_font("font", "Button", TITULOS)
	tema.set_font_size("font_size", "Button", 24)
	tema.set_color("font_color", "Button", DORADO)
	tema.set_color("font_hover_color", "Button", Color.WHITE)
	tema.set_color("font_pressed_color", "Button", Color.WHITE)
	tema.set_color("font_disabled_color", "Button", Color("8a7a60"))
	tema.set_color("icon_disabled_color", "Button", Color(1, 1, 1, .35))
	tema.set_stylebox("normal", "Button", _caja(Color("3a281c", .97), 16, 9))
	tema.set_stylebox("hover", "Button", _caja(Color("63452e"), 16, 9, Color("ffe08a")))
	tema.set_stylebox("pressed", "Button", _caja(Color("7a4b22"), 16, 9, Color("ffe08a")))
	tema.set_stylebox("hover_pressed", "Button", _caja(Color("8a5a2c"), 16, 9, Color("ffe08a")))
	tema.set_stylebox("disabled", "Button", _caja(Color("241a14", .85), 16, 9, Color("6b5636")))
	tema.set_font("font", "CheckButton", TEXTO)
	tema.set_font_size("font_size", "CheckButton", 23)
	tema.set_color("font_color", "CheckButton", CLARO)
	tema.set_stylebox("panel", "PopupMenu", _caja(Color("2a1d15", .99), 10, 8))
	tema.set_stylebox("hover", "PopupMenu", _caja(Color("63452e"), 6, 2, Color("ffe08a")))
	tema.set_font_size("font_size", "PopupMenu", 20)
	tema.set_color("font_color", "PopupMenu", CLARO)
	tema.set_color("font_disabled_color", "PopupMenu", Color("8a7a60"))
	for e in ["normal", "hover", "pressed", "hover_pressed"]:
		tema.set_stylebox(e, "CheckButton", StyleBoxEmpty.new())


func _armar_estado() -> void:
	b_pausa = _boton("", pausa, "pausa", "Pausa y opciones (Esc)")
	b_pausa.position = Vector2(24, 20)
	b_pausa.custom_minimum_size = Vector2(58, 58)
	b_pausa.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(b_pausa)

	derecha = _columna(8)
	raiz.add_child(derecha)
	derecha.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	derecha.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	derecha.offset_right = -24
	derecha.offset_top = 20
	var p := _panel()
	derecha.add_child(p)
	var v := _columna(5)
	p.add_child(v)
	var t := HBoxContainer.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	titulo = _titulo("La batalla del valle", 29)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(titulo)
	ronda = _titulo("", 22)
	t.add_child(ronda)
	v.add_child(Adornos.Cinta.new(6, false))
	estado = Label.new()
	estado.add_theme_font_size_override("font_size", 19)
	v.add_child(estado)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	for i in 2:
		var l := Label.new()
		l.text = ["Patriotas", "Realistas"][i]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT][i]
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", [Color("a9d3f2"), Color("ffb4a2")][i])
		h.add_child(l)
		if i == 1:
			rivales = l
	fuerzas = Adornos.Fuerzas.new(NEGRITA)
	v.add_child(fuerzas)
	registro = Label.new()
	registro.add_theme_font_size_override("font_size", 18)
	registro.add_theme_color_override("font_color", Color.WHITE)
	registro.add_theme_color_override("font_outline_color", Color("1a1412"))
	registro.add_theme_constant_override("outline_size", 6)
	registro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	registro.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	registro.custom_minimum_size.x = 400
	derecha.add_child(registro)


func _armar_ficha() -> void:
	panel_ficha = _panel()
	var v := _columna(7)
	panel_ficha.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_f.marco = PanelContainer.new()
	_f.marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_f.marco)
	_f.retrato = Retrato.new(140)
	_f.marco.add_child(_f.retrato)
	var d := _columna(3)
	d.custom_minimum_size.x = 304
	h.add_child(d)
	var arriba := HBoxContainer.new()
	arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(arriba)
	_f.titulo = _titulo("", 31)
	_f.titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arriba.add_child(_f.titulo)
	_f.galones = Galones.new()
	arriba.add_child(_f.galones)
	_f.cinta = Adornos.Cinta.new(6, false)
	d.add_child(_f.cinta)
	var hh := HBoxContainer.new()
	hh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(hh)
	_f.barra = Barra.new(16)
	_f.barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hh.add_child(_f.barra)
	_f.hombres = Label.new()
	_f.hombres.add_theme_font_override("font", NEGRITA)
	hh.add_child(_f.hombres)
	_f.datos = HBoxContainer.new()
	_f.datos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f.datos.add_theme_constant_override("separation", 5)
	_f.datos.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	d.add_child(_f.datos)
	_f.bonos = _rico(464)
	v.add_child(_f.bonos)
	_f.accion = _rico(464)
	v.add_child(_f.accion)
	_f.formas = HBoxContainer.new()
	_f.formas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f.formas.add_theme_constant_override("separation", 8)
	_f.formas.visible = false
	v.add_child(_f.formas)
	for cual: String in AYUDA_FORMAS:
		var b := Button.new()
		b.name = "forma_" + cual
		b.text = Reglas.FORMAS[cual].nombre if cual else "Normal"
		b.icon = ICONOS[cual if cual else "normal"]
		b.tooltip_text = AYUDA_FORMAS[cual]
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_constant_override("icon_max_width", 22)
		# La formación en la que está queda marcada
		b.add_theme_stylebox_override("disabled", _caja(Color("241a14", .85), 11, 6, Color("6b5636")))
		for e: Array in [["normal", "3a281c"], ["hover", "63452e"], ["pressed", "7a4b22"]]:
			b.add_theme_stylebox_override(e[0], _caja(Color(e[1]), 11, 6))
		b.pressed.connect(func(): formar.emit(cual))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_animar(b)
		_f.formas.add_child(b)
	var u := Button.new()
	u.name = "unir"
	u.text = "Unir"
	u.icon = ICONOS.hombres
	u.add_theme_font_size_override("font_size", 20)
	u.add_theme_constant_override("icon_max_width", 22)
	u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u.pressed.connect(func(): unir.emit())
	_animar(u)
	_f.formas.add_child(u)
	_esquina(panel_ficha, Control.PRESET_BOTTOM_LEFT)


## l: formación -> si puede pasar a ella ahora. Vacío no muestra nada.
## traba_unir: por qué no se puede unir a otra, "" si se puede, o "no" para no mostrar el botón.
func mostrar_formas(l: Dictionary, actual: String, traba_unir := "no") -> void:
	_f.formas.visible = not l.is_empty() or traba_unir != "no"
	var u: Button = _f.formas.get_node("unir")
	u.visible = traba_unir != "no"
	u.disabled = traba_unir != ""
	u.tooltip_text = traba_unir if traba_unir else "Se junta con otra unidad igual que tenga al lado.\nA las dos se les termina el turno."
	for b: Button in _f.formas.get_children():
		if b == u:
			continue
		var cual := b.name.trim_prefix("forma_")
		b.visible = l.has(cual)
		b.disabled = not l.get(cual, false)
		var es := cual == actual
		b.add_theme_stylebox_override("disabled", _caja(Color("27446b") if es else Color("241a14", .85), 11, 6, Color("ffe08a") if es else Color("6b5636")))
		b.add_theme_color_override("font_disabled_color", Color.WHITE if es else Color("8a7a60"))
		b.add_theme_color_override("icon_disabled_color", Color.WHITE if es else Color(1, 1, 1, .35))
	_ajustar.call_deferred(panel_ficha)


func _armar_ataque() -> void:
	panel_ataque = _panel()
	var v := _columna(6)
	panel_ataque.add_child(v)
	_a.titulo = _titulo("", 26)
	_a.titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_a.titulo)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for i in 2:
		var c := _columna(4)
		c.custom_minimum_size.x = 196
		h.add_child(c)
		var fila := HBoxContainer.new()
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_theme_constant_override("separation", 10)
		var marco := PanelContainer.new()
		marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marco.add_theme_stylebox_override("panel", _caja(Color("120d0a"), 3, 3, [Color("4d8fe0"), Color("d8483c")][i]))
		var r := Retrato.new(82)
		marco.add_child(r)
		var num := _titulo("", 58)
		num.custom_minimum_size.x = 60
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for x: Control in ([marco, num] if i == 0 else [num, marco]):
			fila.add_child(x)
		if i == 1:
			fila.alignment = BoxContainer.ALIGNMENT_END
		c.add_child(fila)
		var b := Barra.new(14)
		b.tono = [Color("4d8fe0"), Color("d8483c")][i]
		c.add_child(b)
		var pierde := _rico(196)
		c.add_child(pierde)
		var lista := _rico(196)
		lista.add_theme_font_size_override("normal_font_size", 18)
		lista.add_theme_font_size_override("bold_font_size", 18)
		c.add_child(lista)
		_a[i] = {retrato = r, num = num, barra = b, pierde = pierde, lista = lista}
	_a.pie = _rico(408)
	v.add_child(_a.pie)
	derecha.add_child(panel_ataque)
	derecha.move_child(panel_ataque, 1)


# --- Piezas ---

func _caja(c: Color, mx: int, my: int, borde := Color("b98f45")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = borde
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = mx; s.content_margin_right = mx
	s.content_margin_top = my; s.content_margin_bottom = my
	s.shadow_color = Color(0, 0, 0, .4)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 2)
	return s


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _columna(sep: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", sep)
	return v


func _titulo(t: String, tam: int) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


## Un número con su ícono y, abajo, su nombre.
func _casillero(icono: String, n: Variant, nombre: String) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size.x = 56
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _lisa(Color("150e0a", .8), 2, 2))
	var v := _columna(-4)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 3)
	v.add_child(h)
	h.add_child(_icono(icono, 20))
	var l := Label.new()
	l.text = str(n)
	l.add_theme_font_override("font", NEGRITA)
	h.add_child(l)
	var d := Label.new()
	d.text = nombre
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_theme_font_size_override("font_size", 14)
	d.add_theme_color_override("font_color", APAGADO)
	v.add_child(d)
	return p


func _lisa(c: Color, mx: int, my: int) -> StyleBoxFlat:
	var s := _caja(c, mx, my, Color("6b5636"))
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.shadow_size = 0
	return s


## El botón que más se usa de cada grupo, en azul.
func _principal(b: Button) -> void:
	for e: Array in [["normal", "24508c"], ["hover", "3268b0"], ["pressed", "1b3d6d"]]:
		b.add_theme_stylebox_override(e[0], _caja(Color(e[1]), 18, 9, Color("f0cf86")))
	b.add_theme_color_override("font_color", Color.WHITE)


func _icono(cual: String, tam := 24) -> TextureRect:
	var t := TextureRect.new()
	t.texture = ICONOS[cual]
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(tam, tam)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _boton(t: String, s: Signal, icono := "", ayuda := "") -> Button:
	var b := Button.new()
	b.text = t
	if icono:
		b.icon = ICONOS[icono]
	b.tooltip_text = ayuda
	b.pressed.connect(func(): s.emit())
	_animar(b)
	return b


## Los botones crecen al pasar el mouse y suenan.
func _animar(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): sonar.emit("clic"))
	var a := func(k: float):
		b.pivot_offset = b.size / 2
		b.create_tween().tween_property(b, "scale", Vector2.ONE * k, .09)
	b.mouse_entered.connect(func():
		if not b.disabled:
			sonar.emit("paso")
			a.call(1.06))
	b.mouse_exited.connect(a.bind(1.0))
	b.button_down.connect(a.bind(.95))
	b.button_up.connect(a.bind(1.0))


func _esquina(c: Control, donde: Control.LayoutPreset) -> void:
	raiz.add_child(c)
	c.set_anchors_and_offsets_preset(donde, Control.PRESET_MODE_MINSIZE, 24)
	c.grow_horizontal = Control.GROW_DIRECTION_END if donde == Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_BEGIN
	c.grow_vertical = Control.GROW_DIRECTION_END if donde == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_BEGIN


## Deja el panel del tamaño justo de lo que muestra, pegado a su esquina.
func _ajustar(p: Control) -> void:
	p.reset_size()
	p.position.y = raiz.size.y - 24 - p.size.y
	_que_entren_tarjetas()


## Las tarjetas van entre la pausa y el panel de la unidad: si son muchas, se achican.
func _que_entren_tarjetas() -> void:
	tarjetas.reset_size()
	var hay := raiz.size.y - 24 - maxf(330, panel_ficha.size.y) - 10 - tarjetas.position.y
	tarjetas.scale = Vector2.ONE * minf(1, hay / maxf(1, tarjetas.size.y))


# --- Estado general ---

## nada, ubicar, jugador, rival
func modo(m: String) -> void:
	b_batalla.visible = m == "ubicar"
	for b: Button in [b_retirada, b_deshacer, b_girar, b_fin]:
		b.visible = m == "jugador"
	b_rapido.visible = m == "rival"
	b_saltear.visible = m == "rival"
	tarjetas.visible = m != "nada"
	ordenes.visible = m == "jugador"
	b_fin.text = "Fin del turno"
	if m != "jugador":
		mostrar_ataque(null, null, {}, "", false)


func mostrar_fuerzas(est: Reglas) -> void:
	fuerzas.hombres = [est.hombres_de(0), est.hombres_de(1)]
	fuerzas.queue_redraw()


func armar_tarjetas(l: Array) -> void:
	for x in tarjetas.get_children():
		tarjetas.remove_child(x)
		x.queue_free()
	for f: Reglas.Ficha in l:
		var t := Tarjeta.new()
		t.name = "T%d" % f.id
		t.tipo = f.tipo
		t.inicial = f.inicial
		t.cat = 0 if f.tipo == "G" else f.cat
		t.tooltip_text = (f.nombre if f.nombre else Reglas.TIPOS[f.tipo].nombre) + ("" if f.tipo == "G" else ": " + Reglas.Categorias.TODAS[f.cat].nombre.to_lower())
		t.mouse_entered.connect(func(): t.encima = true; t.queue_redraw())
		t.mouse_exited.connect(func(): t.encima = false; t.queue_redraw())
		t.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				sonar.emit("clic")
				tarjeta.emit(f.id))
		tarjetas.add_child(t)
	_que_entren_tarjetas.call_deferred()


## Un botón por cada orden que sabe dar el general.
func armar_ordenes(l: Array) -> void:
	for x in ordenes.get_children():
		ordenes.remove_child(x)
		x.queue_free()
	for k: String in l:
		var b := Button.new()
		b.name = k
		b.icon = ICONOS[k]
		b.text = Habilidades.TODAS[k].nombre
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_constant_override("icon_max_width", 34)
		b.pressed.connect(func(): orden.emit(k))
		_animar(b)
		ordenes.add_child(b)


## trabas: por cada orden, por qué no se puede dar ahora, o "". usadas: las que ya no vuelven en esta batalla.
func mostrar_ordenes(trabas: Dictionary, usadas: Array, vale: String) -> void:
	var i := 0
	for b: Button in ordenes.get_children():
		i += 1
		var k := String(b.name)
		var h: Dictionary = Habilidades.TODAS[k]
		b.disabled = trabas[k] != ""
		b.modulate.a = .45 if k in usadas and k != vale else 1.0
		b.tooltip_text = "%s (tecla %d)\n%s\n%s" % [h.nombre, i, h.texto, "Vale en este momento" if k == vale else (trabas[k] if trabas[k] else "Una vez por batalla")]


func anotar(t: String) -> void:
	_lineas.append(t)
	if _lineas.size() > 4:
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


static func _pintar(t: String, c: Color) -> String:
	return "[color=#%s]%s[/color]" % [c.to_html(false), t]


# --- Panel de la unidad ---

## bonos: lista de [motivo, puntos, "ataque"|"defensa"|"los dos"]. peligro: quiénes pueden atacar la casilla apuntada.
func mostrar_ficha(f: Reglas.Ficha, jugando: bool, bonos := [], peligro := "") -> void:
	panel_ficha.visible = f != null
	if f == null:
		return
	var color: Color = [Color("4d8fe0"), Color("d8483c")][f.bando]
	_f.marco.add_theme_stylebox_override("panel", _caja(Color("120d0a"), 3, 3, color))
	_f.retrato.mostrar(f.tipo, f.bando, f.cat, f.montado)
	_f.galones.cat = 0 if f.tipo == "G" else f.cat
	_f.galones.visible = _f.galones.cat > 0
	_f.galones.queue_redraw()
	_f.cinta.realista = f.bando == 1
	_f.cinta.queue_redraw()
	_f.titulo.text = Reglas.TIPOS[f.tipo].nombre + ("" if f.bando == 0 else (" realistas" if f.tipo in ["F", "A"] else " realista"))
	if f.bando == 1 and Figuras.bandidos:
		_f.titulo.text = Reglas.BANDIDOS[f.tipo].replace("bandidos", "Bandidos")
	if f.nombre:
		_f.titulo.text = f.nombre
	_f.barra.valor = float(f.hombres) / f.inicial
	_f.barra.tono = Color("8fd05e") if _f.barra.valor > .5 else (Color("f0b23c") if _f.barra.valor > .3 else Color("ea4a35"))
	_f.barra.queue_redraw()
	_f.hombres.text = " %d / %d" % [f.hombres, f.inicial]
	for x in _f.datos.get_children():
		_f.datos.remove_child(x)
		x.queue_free()
	var datos := [["choque", f.choque], ["defensa", f.defensa], ["pasos", f.pasos]]
	if f.tiro:
		datos = [["tiro", f.tiro], ["alcance", f.alcance]] + datos
	for x: Array in datos:
		_f.datos.add_child(_casillero(x[0], x[1], AYUDA_DATOS[x[0]]))
	var t: String = (Reglas.TIPOS[f.tipo].nombre + "  ·  " if f.nombre else "") + ("" if f.tipo == "G" else _pintar(Reglas.Categorias.TODAS[f.cat].nombre, DORADO) + "  ·  ") + _pintar(MORAL[f.moral], [COLORADO, CLARO, VERDE][f.moral])
	for x: Array in bonos:
		t += "  ·  " + _pintar("%+d %s" % [x[1], x[0]], VERDE if x[1] > 0 else COLORADO)
	_f.bonos.text = t
	var q := f.pasos - f.movidos
	if peligro:
		t = _pintar("Ahí te pueden atacar: %s" % peligro, NARANJA)
	elif f.bando == 1 or not jugando:
		t = _pintar("Huye con %d hombres o menos" % (ceili(f.inicial * f.huye) - 1), APAGADO)
	elif f.ataco:
		t = _pintar("Ya actuó" if f.partes else "Ya atacó", APAGADO)
	elif q <= 0:
		t = _pintar("Ya no puede moverse ni atacar", APAGADO)
	elif f.forma == "cuadro":
		t = _pintar("En cuadro no se mueve ni carga%s. Para salir, elegí otra formación" % (", pero puede tirar" if f.tiro else ""), DORADO)
	elif f.tipo == "A":
		t = _pintar("Puede mover una casilla o disparar", DORADO)
	elif f.frenada:
		t = _pintar("El bosque la frenó, pero puede atacar", DORADO)
	elif q > 1:
		t = _pintar("Le quedan %d acciones; atacar es lo último" % q, DORADO)
	else:
		t = _pintar("Le queda una acción: mover o atacar", DORADO)
	_f.accion.text = t
	_ajustar.call_deferred(panel_ficha)


# --- Panel del ataque ---

func mostrar_ataque(a: Reglas.Ficha, b: Reglas.Ficha, p: Dictionary, modo_ataque: String, se_mueve: bool) -> void:
	panel_ataque.visible = a != null
	registro.visible = a == null
	if a == null:
		return
	_a.titulo.text = ("Cargar contra " if modo_ataque == "choque" else "Disparar contra ") + (Reglas.BANDIDOS[b.tipo] if Figuras.bandidos else NOMBRES[b.tipo])
	var lados := [
		[a, p.puntos.ataque, p.resp_min, p.resp_max, p.propia_huye, p.propia_puede_huir],
		[b, p.puntos.defensa, p.min, p.max, p.huye, p.puede_huir],
	]
	for i in 2:
		var f: Reglas.Ficha = lados[i][0]
		var u: Dictionary = _a[i]
		u.retrato.mostrar(f.tipo, f.bando, f.cat, f.montado)
		u.num.text = str(Reglas.sumar(lados[i][1]))
		u.barra.valor = float(f.hombres) / f.inicial
		u.barra.caen = float(lados[i][2]) / f.inicial
		u.barra.quizas = float(lados[i][3]) / f.inicial
		u.barra.queue_redraw()
		var t := "[b]%d[/b] hombres\n" % f.hombres
		if p.pelean[i] < f.hombres and (i == 0 or p.contesta):
			t += _pintar("Pelean %d" % p.pelean[i], DORADO) + "\n"
		if i == 1 and p.contesta and p.seguida:
			t += _pintar("Ya la atacaron: contesta menos", VERDE) + "\n"
		t += "%s [b]%s[/b]" % ["Perdés" if i == 0 else "Pierde", rango(lados[i][2], lados[i][3])]
		if lados[i][5]:
			t += "\n" + _pintar("Huye" if lados[i][4] else "Puede huir", COLORADO if i == 0 else VERDE)
		u.pierde.text = t
		t = ""
		for x: Array in lados[i][1]:
			t += ("%s [b]%d[/b]\n" % [x[0], x[1]]) if t == "" else (_pintar("%s [b]%+d[/b]" % [x[0], x[1]], VERDE if x[1] > 0 else COLORADO) + "\n")
		u.lista.text = t.strip_edges()
	var pie := ""
	# Contra una más grande se comparan los hombres que cae cada uno: es la suma de varios ataques la que la vence
	var gana: float = (p.min + p.max) / float(mini(a.hombres, b.hombres))
	var pierde: float = (p.resp_min + p.resp_max) / float(a.hombres)
	if not p.contesta:
		pie = _pintar("Por la espalda no te pueden contestar." if p.espalda else "No pueden contestar.", VERDE)
	elif gana > pierde * 1.5:
		pie = _pintar("Te conviene.", VERDE)
	elif gana < pierde:
		pie = _pintar("No te conviene: buscale la espalda o atacala con varias.", COLORADO)
	else:
		pie = _pintar("Está parejo: puede ganar cualquiera.", DORADO)
	_a.pie.text = "[center]%s\n%s[/center]" % [pie, _pintar("Clic para acercarte y atacar" if se_mueve else "Clic para atacar", APAGADO)]


# --- Carteles ---

func cerrar_cartel() -> void:
	if _cartel:
		_cartel.queue_free()
		_cartel = null
	if _al_cerrar.is_valid():
		var f := _al_cerrar
		_al_cerrar = Callable()
		f.call()


func _unhandled_input(ev: InputEvent) -> void:
	if get_tree().paused and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cerrar_cartel()


func hay_cartel() -> bool:
	return _cartel != null


## La imagen que va a llevar el próximo cartel: ui.con("bandidos").cartel(...). Están en imagenes/carteles/.
func con(foto: String, alto := 210.0) -> Variant:
	_foto = foto
	_alto_foto = alto
	return self


## Pregunta cómo se llama el jugador. listo(nombre) recibe lo escrito, que puede quedar vacío.
func pedir_nombre(actual: String, largo: int, listo: Callable, volver: Callable) -> void:
	var v := _columna(16)
	var r := _rico(560)
	r.text = "[center]Así te van a llamar los generales y tu tropa.[/center]"
	v.add_child(r)
	var n := LineEdit.new()
	n.name = "Nombre"
	n.text = actual
	n.placeholder_text = "Tu nombre o apellido"
	n.max_length = largo
	n.alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 440
	n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	n.add_theme_font_size_override("font_size", 30)
	v.add_child(n)
	con("general", 110).cartel("¿Cómo te llamás?", v, [["Seguir", func(): listo.call(n.text)], ["Volver", volver]], 640)
	n.text_submitted.connect(func(t: String):
		_cartel.queue_free()
		_cartel = null
		listo.call(t))
	n.grab_focus.call_deferred()


## Cartel central. cuerpo: texto o Control. botones: [[texto, acción], ...]; uno vacío separa grupos y uno sin acción válida queda apagado.
func cartel(titulo: String, cuerpo: Variant, botones: Array, ancho := 860, vertical := false, pie := "") -> void:
	if _cartel:
		_cartel.queue_free()
	_cartel = ColorRect.new()
	_cartel.color = Color(0.05, 0.03, 0.02, .55)
	raiz.add_child(_cartel)
	_cartel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	_cartel.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Adornos.Marco.new(4, 4, Color("2a1d15", .985)))
	c.add_child(p)
	var foto := Adornos.foto(_foto)
	_foto = ""
	if foto:
		var f := Adornos.Foto.new(foto, _alto_foto)
		p.add_child(f)
	var aire := MarginContainer.new()
	aire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x: Array in [["left", 38], ["right", 38], ["bottom", 24], ["top", _alto_foto - 66 if foto else 22.0]]:
		aire.add_theme_constant_override("margin_" + x[0], int(x[1]))
	p.add_child(aire)
	var v := _columna(14)
	aire.add_child(v)
	var l := _titulo(titulo, 46)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color("1a1412"))
	l.add_theme_constant_override("outline_size", 10 if foto else 0)
	v.add_child(l)
	var cinta := Adornos.Cinta.new()
	cinta.custom_minimum_size.x = 300
	v.add_child(cinta)
	if cuerpo is Control:
		v.add_child(cuerpo)
	elif cuerpo:
		var r := _rico(ancho)
		r.add_theme_font_size_override("normal_font_size", 23)
		r.add_theme_font_size_override("bold_font_size", 23)
		r.text = cuerpo
		v.add_child(r)
		_que_entre.call_deferred(r, p)
	var h: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var destacado := vertical  # en las listas, ninguno
	for x: Array in botones:
		if x.is_empty():
			var raya := HSeparator.new()
			raya.custom_minimum_size = Vector2(320, 26)
			raya.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var est := StyleBoxLine.new()
			est.color = Color("b98f45", .6)
			raya.add_theme_stylebox_override("separator", est)
			h.add_child(raya)
			continue
		var b := Button.new()
		b.text = x[0]
		if vertical:
			b.custom_minimum_size.x = 320
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.disabled = not x[1].is_valid()
		b.pressed.connect(func():
			_cartel.queue_free()
			_cartel = null
			x[1].call()
			if _cartel == null and _al_cerrar.is_valid():
				cerrar_cartel())
		_animar(b)
		if not destacado and not x[0] in ["Anterior", "Volver"]:
			destacado = true
			_principal(b)
		h.add_child(b)
	if pie:
		var t := Label.new()
		t.text = pie
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 18)
		t.add_theme_color_override("font_color", APAGADO)
		v.add_child(t)
	p.modulate.a = 0
	p.create_tween().tween_property(p, "modulate:a", 1.0, .15)


## Si el texto es tan largo que los botones quedarían fuera de la pantalla, se lo recorre con la rueda.
func _que_entre(r: Variant, p: Variant) -> void:
	await get_tree().process_frame
	if not is_instance_valid(r) or not is_instance_valid(p):
		return
	var sobra: float = p.size.y + 24 - raiz.size.y
	if sobra > 0:
		var alto: float = r.size.y - sobra
		r.fit_content = false
		r.scroll_active = true
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		r.custom_minimum_size.y = alto
		p.reset_size()


## Lista de partidas para cargar; la usan el menú y el mapa. En el mapa avisa que se deja la actual.
func cartel_cargar(campania: GDScript, al_cargar: Callable, volver: Callable, en_curso := false) -> void:
	var l := []
	for n in campania.PARTIDAS_GUARDADAS + 1:
		var r: String = campania.resumen(n)
		if r:
			l.append(["%s. %s" % ["Automática" if n == 0 else str(n), r], func():
				if campania.cargar(n):
					al_cargar.call()])
	var t := "Se deja la partida actual. Si la querés conservar, guardala antes." if en_curso else "Elegí con cuál seguir."
	l.append_array([[], ["Volver", volver]])
	con("despacho", 150).cartel("Cargar partida", "[center]%s[/center]" % t, l, 640, true)


func al_cerrar(f: Callable) -> void:
	_al_cerrar = f


## Controles para las opciones. cambiar(clave, valor) se llama al tocar cada uno.
func cuerpo_opciones(op: Dictionary, cambiar: Callable) -> Control:
	var v := _columna(14)
	v.custom_minimum_size.x = 560
	for x in [["musica", "Música"], ["efectos", "Efectos"]]:
		var h := HBoxContainer.new()
		v.add_child(h)
		var l := Label.new()
		l.text = x[1]
		l.custom_minimum_size.x = 150
		l.add_theme_font_size_override("font_size", 23)
		h.add_child(l)
		var s := HSlider.new()
		s.name = x[0]
		s.min_value = 0; s.max_value = 1; s.step = .05
		s.value = op[x[0]]
		s.focus_mode = Control.FOCUS_NONE
		s.custom_minimum_size = Vector2(380, 30)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.value_changed.connect(func(n: float): cambiar.call(x[0], n))
		if x[0] == "efectos":
			s.drag_ended.connect(func(_c: bool): sonar.emit("fusiles"))
		h.add_child(s)
	for x in [["rapido", "Turno del rival en cámara rápida"], ["avisar", "Avisar si quedan unidades sin usar"], ["completa", "Pantalla completa"], ["detalle", "Mapa de campaña con todo el detalle"], ["escenas", "Cinemáticas en la campaña"], ["calidad", "Gráficos en calidad alta (cambia al reiniciar el juego)"], ["cuadros", "Mostrar los cuadros por segundo"]]:
		var b := CheckButton.new()
		b.text = x[1]
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = op[x[0]]
		b.toggled.connect(func(n: bool):
			sonar.emit("clic")
			cambiar.call(x[0], n))
		v.add_child(b)
	return v


## Tabla del final. filas: [tipo, bando, hombres, inicial, hizo, sufrio, hizo_huir, es_la_mejor, nombre]
func cuerpo_resumen(texto: String, filas: Array) -> Control:
	var v := _columna(12)
	var r := _rico(860)
	r.add_theme_font_size_override("normal_font_size", 22)
	r.add_theme_font_size_override("bold_font_size", 22)
	r.text = texto
	v.add_child(r)
	var g := GridContainer.new()
	g.columns = 6
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 3)
	v.add_child(g)
	var celda := func(t: String, c: Color, centro := true):
		var l := Label.new()
		l.text = t
		l.add_theme_color_override("font_color", c)
		if centro:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(l)
	for t in ["", "Tu unidad", "Hombres", "Bajas que hizo", "Bajas que sufrió", "Hizo huir"]:
		celda.call(t, APAGADO, t != "Tu unidad")
	for x: Array in filas:
		var c := Color("ffe680") if x[7] else (CLARO if x[2] > 0 else Color("8a7a60"))
		var i := _icono(x[0], 24)
		i.modulate.a = 1.0 if x[2] > 0 else .45
		g.add_child(i)
		celda.call((x[8] if x[8] else Reglas.TIPOS[x[0]].nombre) + (" ★ la mejor" if x[7] else ""), c, false)
		celda.call("%d de %d" % [x[2], x[3]] if x[2] > 0 else "huyó", c)
		celda.call(str(x[4]), c)
		celda.call(str(x[5]), c)
		celda.call(str(x[6]), c)
	return v


## Número que sube y se borra: "-6".
func flotar(en: Vector2, t: String, col: Color) -> void:
	var l := _titulo(t, 38)
	l.process_mode = Node.PROCESS_MODE_PAUSABLE
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("1a1412"))
	l.add_theme_constant_override("outline_size", 9)
	l.position = en + Vector2(-20, -50)
	raiz.add_child(l)
	raiz.move_child(l, 1)
	var w := l.create_tween().set_parallel()
	w.tween_property(l, "position:y", l.position.y - 55, 1.3)
	w.tween_property(l, "modulate:a", 0.0, .5).set_delay(.8)
	w.chain().tween_callback(l.queue_free)
