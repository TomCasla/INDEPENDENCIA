extends VBoxContainer
## El cuaderno de campaña: la palabra empeñada, la red de Macacha, las banderas, los jefes del rey y la copla.

const Campania := preload("res://scripts/campania.gd")
const Promesas := preload("res://scripts/promesas.gd")
const Red := preload("res://scripts/red.gd")
const Banderas := preload("res://scripts/banderas.gd")
const Jefes := preload("res://scripts/jefes.gd")
const Copla := preload("res://scripts/copla.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Utileria := preload("res://scripts/utileria.gd")
const HOJAS := [["palabra", "Tu palabra"], ["red", "La red"], ["banderas", "Banderas"], ["jefes", "Jefes del rey"], ["copla", "La copla"]]
const ANCHO := 1160
const ALTO := 520

signal cambio
signal recorrer
signal imagen

static var hoja := 0
var ui: Interfaz


func _init(ui_: Interfaz) -> void:
	ui = ui_
	add_theme_constant_override("separation", 16)
	armar()


func armar() -> void:
	for x in get_children():
		remove_child(x)
		x.queue_free()
	var s := ui.segmentos(HOJAS, hoja, 196, func(i: int):
		hoja = i
		armar.call_deferred())
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(s)
	var c := ScrollContainer.new()
	c.custom_minimum_size = Vector2(ANCHO, ALTO)
	c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(c)
	var v := ui._columna(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(v)
	call("_" + HOJAS[hoja][0], v)


func _texto(v: Control, t: String, ancho := ANCHO - 20, tam := 21) -> RichTextLabel:
	var r := ui._rico(ancho)
	for k in ["normal", "bold", "italics"]:
		r.add_theme_font_size_override(k + "_font_size", tam)
	r.text = t
	v.add_child(r)
	return r


## Un renglón con fondo. Devuelve dónde poner lo de adentro.
func _tarjeta(v: Control) -> HBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", ui._lisa(Color("150e0a", .75), 18, 10))
	v.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	return h


func _boton(h: Control, nombre: String, t: String, hace: Callable, traba := "") -> void:
	var b := Button.new()
	b.name = nombre
	b.text = t
	b.disabled = traba != ""
	b.tooltip_text = traba
	b.add_theme_font_size_override("font_size", 19)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		ui.sonar.emit("clic")
		hace.call()
		cambio.emit()
		armar.call_deferred())
	h.add_child(b)


# --- Las hojas ---

func _palabra(v: Control) -> void:
	var e := Campania.e
	if e.palabra.is_empty() and e.cumplidas.is_empty():
		_texto(v, "[center]\n\nTodavía no le prometiste nada a nadie.\n\nEn los viajes tranquilos te cruzás con gente. Algunas respuestas son una promesa: quedan anotadas acá, con su plazo. Semanas después vuelven, para bien o para mal.[/center]")
		return
	for p: Dictionary in e.palabra:
		var x: Dictionary = Promesas.TODAS[p.id]
		_texto(_tarjeta(v), "%s   [b][i]«%s»[/i][/b]\n%s\n%s" % [Interfaz._pintar(x.a, Interfaz.DORADO), x.promesa, x.pide, Interfaz._pintar(Promesas.estado(e, p), Interfaz.NARANJA if p.vence - e.dia < 15 and not x.has("solo") else Interfaz.APAGADO)], ANCHO - 60)
	if e.cumplidas:
		v.add_child(ui._titulo("Lo que ya pasó", 25))
		for p: Dictionary in e.cumplidas:
			var x: Dictionary = Promesas.TODAS[p.id]
			_texto(v, "%s   %s: [i]«%s»[/i]   %s" % [Interfaz._pintar("Cumplida" if p.bien else "Sin cumplir", Interfaz.VERDE if p.bien else Interfaz.COLORADO), x.a, x.promesa, Interfaz._pintar(Campania.fecha(p.dia), Interfaz.APAGADO)])


func _red(v: Control) -> void:
	var e := Campania.e
	if not e.red.activa:
		_texto(v, "[center]\n\nMacacha Güemes tiene ojos en todos los pueblos. Cuando firmes con un general, va a venir a ofrecértelos.[/center]")
		return
	e.red.sin_leer = 0
	_texto(v, "Cada informante cuesta [b]%d pesos[/b], y podés tener hasta [b]%d[/b] a la vez. Mandan un aviso cada diez días, más o menos. Con cada aviso las miran más, y sus noticias se vuelven menos seguras. Tenés [b]%d pesos[/b]." % [Red.COSTO, Red.TOPE, e.plata])
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	v.add_child(h)
	var izq := ui._columna(6)
	izq.custom_minimum_size.x = 470
	h.add_child(izq)
	izq.add_child(ui._titulo("Los pueblos", 25))
	var lugares := Campania.LUGARES.keys()
	lugares.sort_custom(func(a, b): return [int(not e.red.gente.has(a)), int(Campania.propia(a))] < [int(not e.red.gente.has(b)), int(Campania.propia(b))])
	for l: String in lugares:
		var f := _tarjeta(izq)
		var g: Dictionary = e.red.gente.get(l, {})
		var t := "[b]%s[/b]  %s" % [Campania.LUGARES[l].nombre, Interfaz._pintar("patriota", Color("a9d3f2")) if Campania.propia(l) else Interfaz._pintar("realista", Interfaz.COLORADO)]
		if g:
			t += "\n%s. %s" % [g.nombre[0].to_upper() + g.nombre.substr(1), ["Nadie la mira", "Alguien la mira", "La vigilan"][mini(g.sospecha, 2)]]
			if g.bien + g.mal:
				t += ". Acertó %d de %d" % [g.bien, g.bien + g.mal]
		var r := _texto(f, t, 280, 19)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if g:
			_boton(f, "Sacar_" + l, "Sacarla", Red.sacar.bind(e, l))
		else:
			_boton(f, "Poner_" + l, "%d pesos" % Red.COSTO, Red.poner.bind(e, l), Red.traba(e, l))
	var der := ui._columna(6)
	h.add_child(der)
	der.add_child(ui._titulo("Los avisos", 25))
	if e.red.avisos.is_empty():
		_texto(der, Interfaz._pintar("Todavía no llegó ninguno.", Interfaz.APAGADO), 620, 19)
	for a: Dictionary in e.red.avisos:
		var marca: String = {"": "", "bien": "   " + Interfaz._pintar("Era cierto", Interfaz.VERDE), "mal": "   " + Interfaz._pintar("Era falso o viejo", Interfaz.COLORADO)}[a.salio]
		_texto(_tarjeta(der), "%s%s\n%s" % [Interfaz._pintar("%s, de %s · %s" % [a.nombre[0].to_upper() + a.nombre.substr(1), Campania.LUGARES[a.de].nombre, Campania.fecha(a.dia)], Interfaz.APAGADO), marca, a.texto], 580, 19)


class Cintas extends Control:
	var cuantas := 0

	func _init(n: int) -> void:
		cuantas = n
		custom_minimum_size = Vector2(108, 58)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_line(Vector2(6, 2), Vector2(6, 58), Color("8a6a42"), 4)
		for i in 3:
			draw_rect(Rect2(8, 4 + i * 11, 58, 11), Color("8cc4ea") if i != 1 else Color.WHITE)
		for i in mini(cuantas, Utileria.CINTAS.size()):
			var c: Color = Utileria.CINTAS[i]
			draw_colored_polygon([Vector2(8 + i * 8, 38), Vector2(14 + i * 8, 38), Vector2(16 + i * 11, 57), Vector2(9 + i * 11, 57)], c)


func _banderas(v: Control) -> void:
	var e := Campania.e
	_texto(v, "En cada batalla grande que ganás, las %d unidades que más se lucieron le atan una cinta a su bandera. Con [b]%d[/b] cintas, la tropa le pone un lema, que da una ventaja. Si la unidad cae o huye en una derrota, el rey se lleva la bandera con sus cintas." % [Banderas.SE_LUCEN, Banderas.CINTAS])
	for f: Dictionary in e.ejercito:
		var h := _tarjeta(v)
		h.add_child(Cintas.new(f.bandera.cintas.size()))
		var t := "[b]%s[/b], de %s" % ["Tu escolta" if f.tipo == "G" else Reglas.TIPOS[f.tipo].nombre, f.sargento.nombre]
		if f.bandera.ventaja:
			var x: Dictionary = Banderas.VENTAJAS[f.bandera.ventaja]
			t += "   [i]«%s»[/i]: %s" % [x.nombre, Interfaz._pintar(x.texto, Interfaz.VERDE)]
		t += "\n" + (", ".join(f.bandera.cintas.map(func(c): return "%s (%s)" % [c.lugar, Campania.fecha(c.dia)])) if f.bandera.cintas else Interfaz._pintar("Todavía sin cintas", Interfaz.APAGADO))
		_texto(h, t, ANCHO - 200, 20)
	if e.perdidas:
		v.add_child(ui._titulo("En manos del rey", 25))
		for b: Dictionary in e.perdidas:
			_texto(v, "La de %s, perdida en %s el %s, con %d %s. Si un ejército la trae, lo vas a ver antes de pelear." % [Reglas.TIPOS[b.tipo].nombre.to_lower(), Campania.LUGARES[b.lugar].nombre, Campania.fecha(b.dia), b.cintas.size(), "cinta" if b.cintas.size() == 1 else "cintas"], ANCHO - 20, 20)


func _jefes(v: Control) -> void:
	var e := Campania.e
	_texto(v, "Los jefes del rey se acuerdan de vos. Si los vencés, vuelven preparados contra las unidades que más daño les hicieron. Si te vencen, ascienden y traen más gente. La segunda vez que vencés a uno, cae prisionero y elegís qué hacer.")
	for j: String in Campania.JEFES:
		var m := Jefes.de(e, j)
		var t := "[b]%s[/b]   %s" % [j, Interfaz._pintar(Jefes.grado(e, j) if m.gano else "Todavía no se conocen" if m.perdio == 0 else "", Interfaz.DORADO)]
		if m.gano + m.perdio:
			t += "\n%s y %s. La última fue en %s, el %s." % ["Lo venciste [b]%s[/b]" % _veces(m.perdio) if m.perdio else "Nunca lo venciste", "te venció [b]%s[/b]" % _veces(m.gano) if m.gano else "nunca te ganó", m.lugar, Campania.fecha(m.dia)]
			if m.gano:
				t += "\nTrae [b]%d hombres[/b] más que antes." % Jefes.de_mas(e, j)
			if Jefes.APRENDE.has(m.con):
				t += "\nContra vos trae %s." % Jefes.APRENDE[m.con].dice
			if m.libre > e.dia:
				t += "\n" + Interfaz._pintar("%s hasta el %s" % ["Se repone del canje" if m.canje else "Está preso", Campania.fecha(m.libre)], Interfaz.VERDE)
		_texto(_tarjeta(v), t, ANCHO - 60)


static func _veces(n: int) -> String:
	return {1: "una vez"}.get(n, "%d veces" % n)


func _copla(v: Control) -> void:
	var e := Campania.e
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for x: Array in [["Recorrer", "Recorrer la campaña en el mapa", recorrer, "" if e.hechos else "Todavía no hubo batallas grandes"], ["Imagen", "Guardar la copla como imagen", imagen, ""]]:
		var b := Button.new()
		b.name = x[0]
		b.text = x[1]
		b.disabled = x[3] != ""
		b.tooltip_text = x[3]
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(): (x[2] as Signal).emit())
		h.add_child(b)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	g.add_theme_constant_override("v_separation", 24)
	v.add_child(g)
	_texto(g, "[center][i]%s[/i][/center]" % Copla.PRIMERA, 550, 22)
	for x: Dictionary in e.copla:
		_texto(g, "[center][i]%s[/i]\n%s[/center]" % [x.verso, Interfaz._pintar("%s, %s" % [Campania.LUGARES[x.lugar].nombre, Campania.fecha(x.dia)], Interfaz.APAGADO)], 550, 22)
	if e.copla.is_empty():
		_texto(g, "[center]%s[/center]" % Interfaz._pintar("Los gauchos le van sumando una estrofa por cada cosa grande que pasa: una batalla, una ciudad, una derrota, una promesa.", Interfaz.APAGADO), 550, 20)


# --- La copla entera ---

## Las estrofas que entran en la imagen: la primera y las que cuentan las cosas más grandes, en orden.
static func elegidas(e: Dictionary) -> Array:
	var l: Array = e.copla.duplicate()
	for clase in ["batalla", "fallo", "cumplio", "derrota", "toma", "huye_jefe", "cayo", "defensa"]:
		while l.size() > Copla.MUCHAS - 2 and l.filter(func(x): return x.clase == clase).size() > 1:
			for i in range(l.size() - 1, -1, -1):
				if l[i].clase == clase:
					l.remove_at(i)
					break
	return [Copla.PRIMERA] + l.slice(0, Copla.MUCHAS - 2).map(func(x): return x.verso) + ([Copla.VERSOS.final[0]] if e.cerrado else [])


## Guarda la copla en Imágenes. Devuelve dónde, o "" si no pudo.
static func guardar_imagen(ui_: Interfaz) -> String:
	var e := Campania.e
	var l := elegidas(e)
	var sv := SubViewport.new()
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	ui_.add_child(sv)
	var hoja_ := PanelContainer.new()
	hoja_.theme = ui_.tema
	var papel := StyleBoxFlat.new()
	papel.bg_color = Color("ead9b4")
	papel.border_color = Color("7a5a34")
	papel.set_border_width_all(6)
	for lado in ["left", "right", "top", "bottom"]:
		papel.set("content_margin_" + lado, 70)
	hoja_.add_theme_stylebox_override("panel", papel)
	sv.add_child(hoja_)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	hoja_.add_child(v)
	var tinta := Color("33200f")
	var renglon := func(donde: Control, t: String, tam: int, fuente: Font, ancho: int) -> void:
		var x := Label.new()
		x.text = t
		x.custom_minimum_size.x = ancho
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.add_theme_font_override("font", fuente)
		x.add_theme_font_size_override("font_size", tam)
		x.add_theme_color_override("font_color", tinta)
		donde.add_child(x)
	var quien := Campania.nombre()
	renglon.call(v, "La copla de %s" % (quien if quien else "el del valle"), 62, Interfaz.TITULOS, 940)
	renglon.call(v, "Del %s al %s" % [Campania.fecha(0), Campania.fecha(e.cerrado if e.cerrado else e.dia)], 26, Interfaz.TEXTO, 940)
	var g := GridContainer.new()
	g.columns = 1 if l.size() < 5 else 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 34)
	v.add_child(g)
	for x: String in l:
		renglon.call(g, x, 27, Interfaz.TEXTO, 940 if g.columns == 1 else 450)
	renglon.call(v, "Independencia · la guerra en el norte", 22, Interfaz.TEXTO, 940)
	await ui_.get_tree().process_frame
	hoja_.reset_size()
	sv.size = Vector2i(hoja_.size.ceil())
	await ui_.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var foto := sv.get_texture().get_image()
	sv.queue_free()
	var base := "Copla de %s" % (quien.validate_filename() if quien else "el del valle")
	for d: String in [OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), ProjectSettings.globalize_path("user://")]:
		if d and DirAccess.dir_exists_absolute(d):
			var n := 1
			var a := d.path_join(base + ".png")
			while FileAccess.file_exists(a):
				n += 1
				a = d.path_join("%s %d.png" % [base, n])
			if foto.save_png(a) == OK:
				return a
	return ""
