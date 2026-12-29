extends VBoxContainer
## La pantalla «Tu tropa»: una estampa por unidad y, a la derecha, lo que se puede hacer con la elegida.
## Se rearma sola después de cada cambio y avisa con la señal cambio.

const Campania := preload("res://scripts/campania.gd")
const Categorias := preload("res://scripts/categorias.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Adornos := preload("res://scripts/adornos.gd")
const TIPOS := ["I", "F", "C", "A"]
const ESTAMPA := Vector2(190, 212)
const ALTO := 440  # dos filas de estampas
const DERECHA := 430

signal cambio

static var elegida := 1  # qué estampa; si es la que sigue a la última unidad, se arma una nueva
static var nivel := 0  # la categoría que se recluta
static var _tipo := "I"  # de qué se arma la unidad nueva
var ui: Interfaz


class Estampa extends Button:
	## La figura de una unidad con su nombre, sus hombres, sus galones y su experiencia.
	var figura: Texture2D
	var nombre := ""
	var hombres := ""
	var cat := 0
	var lleva := -1.0  # cuánto le falta para el ascenso, de 0 a 1; -1 no se muestra
	var lista := false  # ya puede ascender
	var suya := false

	func _init(tam: Vector2) -> void:
		custom_minimum_size = tam
		for x in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(x, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var pie := 0.0 if nombre == "" else (52.0 if lleva >= 0 else 42.0)
		var arriba := Rect2(0, 0, size.x, size.y - pie)
		var brillo := 1.12 if is_hovered() and not disabled else 1.0
		var cielo := Color("a9b7ae") * brillo
		var pasto := Color("6d7748") * brillo
		if suya:
			cielo = Color("d9cfa4")
			pasto = Color("8a8a4c")
		draw_polygon([r.position, Vector2(r.end.x, 0), Vector2(r.end.x, arriba.end.y), Vector2(0, arriba.end.y)], [cielo, cielo, pasto, pasto])
		if figura:
			var t := figura.get_size()
			var k := maxf(arriba.size.x / t.x, arriba.size.y / t.y)
			var ve := arriba.size / k
			draw_texture_rect_region(figura, arriba, Rect2(Vector2((t.x - ve.x) / 2, t.y - ve.y), ve), Color(.55, .55, .55) if disabled else Color.WHITE)
		draw_rect(Rect2(0, arriba.end.y, size.x, pie), Color("1f4e96") if suya else Color("20150f"))
		var y := arriba.end.y + 29
		draw_string(Interfaz.TITULOS, Vector2(10, y), nombre, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 21, Color.WHITE if suya else Interfaz.CLARO)
		draw_string(Interfaz.NEGRITA, Vector2(10, y), hombres, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 20, 22, Interfaz.DORADO)
		if lleva >= 0:
			var b := Rect2(10, size.y - 13, size.x - 20, 5)
			draw_rect(b, Color(0, 0, 0, .5))
			b.size.x *= clampf(lleva, 0, 1)
			draw_rect(b, Interfaz.VERDE if lista else Color("f2c95c"))
		if cat:
			draw_circle(Vector2(size.x - 21, 22), 16, Color("20150f", .85), true, -1, true)
			Interfaz.Galones.pintar(self, Vector2(size.x - 21, 24 + cat * 2.8), cat)
		if lista:
			draw_circle(Vector2(21, 22), 14, Color("2f7a2c"), true, -1, true)
			draw_colored_polygon(PackedVector2Array([Vector2(21, 14), Vector2(29, 23), Vector2(13, 23)]), Color.WHITE)
			draw_rect(Rect2(18, 22, 6, 7), Color.WHITE)
		draw_rect(r.grow(-1), Interfaz.DORADO if suya else (Color("ffe08a") if is_hovered() and not disabled else Color("8a6c3a")), false, 3 if suya else 2)


class Hueco extends Button:
	## El lugar libre para una unidad más.
	var suya := false

	func _init(tam: Vector2) -> void:
		custom_minimum_size = tam
		for x in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(x, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var c := Interfaz.DORADO if suya or is_hovered() else Color("8a6c3a")
		draw_rect(Rect2(Vector2.ZERO, size), Color("1f4e96", .35) if suya else Color(0, 0, 0, .18))
		var e := [Vector2(1, 1), Vector2(size.x - 1, 1), size - Vector2.ONE, Vector2(1, size.y - 1)]
		for i in 4:
			draw_dashed_line(e[i], e[(i + 1) % 4], c, 2, 9)
		var m := size / 2 - Vector2(0, 14)
		draw_rect(Rect2(m - Vector2(16, 2), Vector2(32, 4)), c)
		draw_rect(Rect2(m - Vector2(2, 16), Vector2(4, 32)), c)
		draw_string(Interfaz.TITULOS, Vector2(0, m.y + 50), "Unidad nueva", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, c)


class Medidor extends Control:
	## La experiencia que tiene y la que pide el ascenso.
	var lleva := 0.0

	func _init(x: float) -> void:
		lleva = x
		custom_minimum_size = Vector2(0, 10)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .5))
		draw_rect(Rect2(0, 0, size.x * clampf(lleva, 0, 1), size.y), Interfaz.VERDE if lleva >= 1 else Color("f2c95c"))


func _init(ui_: Interfaz) -> void:
	ui = ui_
	add_theme_constant_override("separation", 14)
	armar()


static func estampa(tipo: String, cat: int) -> Texture2D:
	if tipo == "G":
		return load("res://imagenes/tropa/%s0.webp" % ("GC" if "sequito" in Campania.e.habilidades else "G"))
	return load("res://imagenes/tropa/%s%d.webp" % [tipo, cat])


func armar() -> void:
	for x in get_children():
		remove_child(x)
		x.queue_free()
	var e := Campania.e
	var cuantas: int = e.ejercito.size()
	elegida = clampi(elegida, 0, cuantas if cuantas < Campania.max_fichas() else cuantas - 1)
	_armar_datos()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	add_child(h)
	var g := GridContainer.new()
	g.columns = 4
	g.custom_minimum_size = Vector2(ESTAMPA.x * 4 + 36, ALTO)
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 14)
	h.add_child(g)
	for i in cuantas:
		g.add_child(_de_unidad(i))
	if cuantas < Campania.max_fichas():
		var b := Hueco.new(ESTAMPA)
		b.name = "Nueva"
		b.suya = elegida == cuantas
		_al_tocar(b, func(): elegida = cuantas)
		g.add_child(b)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(DERECHA, ALTO)
	p.add_theme_stylebox_override("panel", ui._lisa(Color("150e0a", .75), 20, 16))
	h.add_child(p)
	var v := ui._columna(10)
	p.add_child(v)
	if elegida == cuantas:
		_armar_nueva(v)
	else:
		_armar_unidad(v, elegida)


func _al_tocar(b: Button, hace: Callable) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		ui.sonar.emit("clic")
		hace.call()
		armar())


## La plata, los voluntarios y cuánto lugar queda.
func _armar_datos() -> void:
	var e := Campania.e
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 34)
	add_child(h)
	for x: Array in [["moneda", "[b]%d[/b] pesos" % e.plata], ["voz", "[b]%d[/b] voluntarios en %s" % [e.voluntarios[e.lugar], Campania.LUGARES[e.lugar].nombre]],
			["hombres", "[b]%d[/b] de %d hombres" % [Campania.hombres(), Campania.tope()]], ["batalla", "[b]%d[/b] de %d unidades" % [e.ejercito.size(), Campania.max_fichas()]]]:
		var c := HBoxContainer.new()
		c.add_theme_constant_override("separation", 8)
		c.add_child(ui._icono(x[0], 24))
		var t := ui._rico(0)
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
		t.text = x[1]
		c.add_child(t)
		h.add_child(c)


func _de_unidad(i: int) -> Button:
	var f: Dictionary = Campania.e.ejercito[i]
	var b := Estampa.new(ESTAMPA)
	b.name = "Ficha%d" % i
	b.suya = i == elegida
	b.hombres = str(f.hombres)
	b.nombre = "Tu unidad" if f.tipo == "G" else Reglas.TIPOS[f.tipo].nombre
	b.figura = estampa(f.tipo, f.get("cat", 0))
	b.cat = f.cat
	b.lleva = _lleva(f)
	b.lista = f.cat < Categorias.ELITE and b.lleva >= 1
	b.tooltip_text = "%s, %s" % [b.nombre, Categorias.TODAS[f.cat].nombre.to_lower()] + (". Ya puede ascender" if b.lista else "")
	_al_tocar(b, func(): elegida = i)
	return b


static func _lleva(f: Dictionary) -> float:
	return 1.0 if f.cat == Categorias.ELITE else f.exp / Categorias.DESDE[f.cat + 1]


func _texto(v: Container, t: String, c := Interfaz.APAGADO, tam := 19) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = DERECHA - 42
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	v.add_child(l)
	return l


func _aire(v: Container) -> void:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)


## hace cambia la tropa; traba es por qué no se puede, o "".
func _boton(donde: Container, nombre: String, t: String, hace: Callable, traba := "", tam := 21) -> Button:
	var b := Button.new()
	b.name = nombre
	b.text = t
	b.disabled = traba != ""
	b.tooltip_text = traba
	b.add_theme_font_size_override("font_size", tam)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui._animar(b)
	b.pressed.connect(func():
		hace.call()
		cambio.emit()
		armar())
	donde.add_child(b)
	return b


func _fila(v: Container) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	return h


## Las cuatro categorías que se pueden reclutar, con sus galones.
func _categorias(v: Container, tipo: String) -> void:
	var h := _fila(v)
	h.add_theme_constant_override("separation", 6)
	for c in Categorias.TODAS.size():
		var b := Button.new()
		b.name = "Nivel%d" % c
		b.text = Categorias.TODAS[c].nombre
		b.toggle_mode = true
		b.set_pressed_no_signal(c == nivel)
		b.add_theme_font_size_override("font_size", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for x: Array in [["normal", "20150f"], ["hover", "4a3423"], ["pressed", "1f4e96"], ["hover_pressed", "2a5fae"]]:
			b.add_theme_stylebox_override(x[0], ui._lisa(Color(x[1]), 6, 5))
		b.tooltip_text = "%d pesos por hombre" % Campania.costo(tipo, c)
		_al_tocar(b, func(): nivel = c)
		h.add_child(b)


func _armar_unidad(v: Container, i: int) -> void:
	var f: Dictionary = Campania.e.ejercito[i]
	var general: bool = f.tipo == "G"
	var cabeza := _fila(v)
	var n := ui._titulo("Tu unidad" if general else Reglas.TIPOS[f.tipo].nombre, 32)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabeza.add_child(n)
	cabeza.add_child(ui._titulo("%d hombres" % f.hombres, 26))
	var c := _fila(v)
	if f.cat:
		c.add_child(Interfaz.Galones.new(f.cat))
	var cual := Label.new()
	cual.text = Categorias.TODAS[f.cat].nombre
	cual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cual.add_theme_color_override("font_color", Interfaz.DORADO)
	c.add_child(cual)
	var s: Dictionary = f.sargento
	var g := Campania.Leales.GENIOS[s.genio] as Dictionary
	var como: String = "vuelve en %d días" % (s.fuera - Campania.e.dia) if s.fuera > Campania.e.dia else (g.don if s.conf else "todavía no te conoce: sentate con él en el fogón, al descansar")
	_texto(v, "Sargento %s%s, %s: %s" % [s.nombre, ", de los treinta" if s.leal else "", g.nombre, como], Interfaz.VERDE if s.conf and s.fuera <= Campania.e.dia else Interfaz.APAGADO, 18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if f.bandera.cintas:
		_texto(v, "Bandera: %d %s%s" % [f.bandera.cintas.size(), "cinta" if f.bandera.cintas.size() == 1 else "cintas", ". " + Campania.Banderas.VENTAJAS[f.bandera.ventaja].texto if f.bandera.ventaja else ""], Interfaz.DORADO, 18)
	var tope: bool = f.cat == Categorias.ELITE
	var lleva := Label.new()
	lleva.text = "La mejor categoría" if tope else "Experiencia %s de %d" % [Campania.decimal(f.exp), int(Categorias.DESDE[f.cat + 1])]
	lleva.add_theme_font_size_override("font_size", 18)
	lleva.add_theme_color_override("font_color", Interfaz.APAGADO)
	c.add_child(lleva)
	v.add_child(Medidor.new(_lleva(f)))
	if not tope:
		var sigue: String = Categorias.TODAS[f.cat + 1].nombre.to_lower()
		if f.exp >= Categorias.DESDE[f.cat + 1]:
			var b := _boton(v, "Ascender", "Ascender a %s  ·  %d pesos" % [sigue, Campania.costo_ascender(i)], Campania.ascender.bind(i), Campania.traba_ascender(i))
			if not b.disabled:
				ui._principal(b)
		else:
			_texto(v, "Peleando gana experiencia para ascender a %s." % sigue, Interfaz.APAGADO, 18)
	_aire(v)
	v.add_child(ui._titulo("Sumar hombres", 23))
	_categorias(v, f.tipo)
	var h := _fila(v)
	var traba := Campania.traba_reclutar(f.tipo, f.hombres, 1, nivel)
	for k in [1, 5]:
		_boton(h, "Mas%d" % k, "+%d  ·  %s" % [k, _pesos(k * Campania.costo(f.tipo, nivel))], Campania.reclutar.bind(i, k, nivel), Campania.traba_reclutar(f.tipo, f.hombres, k, nivel))
	if traba:
		_texto(v, traba, Interfaz.APAGADO, 18)
	else:
		var luego := f.duplicate()
		Categorias.mezclar(luego, Campania.de_ficha(f), 5, nivel, Categorias.DESDE[nivel])
		if luego.cat < f.cat:
			_texto(v, "Con 5 así, la unidad baja a %s." % Categorias.TODAS[luego.cat].nombre.to_lower(), Interfaz.NARANJA, 18)
	if general:
		return
	_aire(v)
	v.add_child(ui._titulo("Reordenar", 23))
	var o := _fila(v)
	for x: Array in [["Dividir", Campania.dividir, Campania.puede_dividir(i), "La parte en dos", "Hacen falta 10 hombres y lugar para otra unidad"],
			["Juntar", Campania.juntar, Campania.puede_juntar(i), "La une con la siguiente del mismo tipo", "No hay otra del mismo tipo con la que sume 50 o menos"],
			["Pasar 1", Campania.pasar_uno, Campania.puede_pasar(i), "Le pasa un hombre a la siguiente del mismo tipo", "No hay otra del mismo tipo con lugar, o quedarían menos de 5"]]:
		var b := _boton(o, x[0].replace(" ", ""), x[0], x[1].bind(i), "" if x[2] else x[4], 18)
		for z: Array in [["normal", "20150f"], ["hover", "4a3423"], ["pressed", "63452e"], ["disabled", "17100b"]]:
			b.add_theme_stylebox_override(z[0], ui._lisa(Color(z[1]), 8, 5))
		if x[2]:
			b.tooltip_text = x[3]


static func _pesos(n: int) -> String:
	return "1 peso" if n == 1 else "%d pesos" % n


func _armar_nueva(v: Container) -> void:
	v.add_child(ui._titulo("Unidad nueva", 32))
	var tipos: Array = TIPOS if Campania.e.grado else TIPOS.slice(0, 2)
	if not _tipo in tipos:
		_tipo = "I"
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6)
	v.add_child(g)
	for t: String in tipos:
		var b := Estampa.new(Vector2(92, 100))
		b.name = "Tipo" + t
		b.figura = estampa(t, nivel)
		b.suya = t == _tipo
		b.tooltip_text = Reglas.TIPOS[t].nombre
		_al_tocar(b, func(): _tipo = t)
		g.add_child(b)
	_texto(v, "%s: empieza con 5 hombres%s." % [Reglas.TIPOS[_tipo].nombre, " y un cañón" if _tipo == "A" else ""], Interfaz.CLARO, 20)
	_aire(v)
	_categorias(v, _tipo)
	var traba := Campania.traba_formar(_tipo, nivel)
	var f := _boton(v, "Formar", "Formar  ·  %s" % _pesos(Campania.costo_formar(_tipo, nivel)), Campania.formar.bind(_tipo, nivel), traba)
	if traba:
		_texto(v, traba, Interfaz.APAGADO, 18)
	else:
		ui._principal(f)
	if not Campania.e.grado and nivel < Categorias.PROFESIONALES:
		_texto(v, "Caballería, cañones y profesionales, recién con un general.", Interfaz.APAGADO, 18)
