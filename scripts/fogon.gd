extends RefCounted
## Las noches de descanso: te sentás con un sargento, y con la confianza su unidad aprovecha lo que sabe.

const Campania := preload("res://scripts/campania.gd")
const Leales := preload("res://scripts/leales.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Tropa := preload("res://scripts/tropa.gd")
const Reglas := preload("res://scripts/reglas.gd")
const CONFIANZA := ["Todavía no lo conocés", "Ya te contó lo suyo", "Te debe una", "Va con vos adonde sea"]
const CUANTOS := 4


## Con quiénes hay algo que hablar esta noche: primero los que ya empezaron a confiar.
static func quienes() -> Array:
	var e := Campania.e
	var l: Array = e.ejercito.filter(func(f): return f.has("sargento") and f.sargento.conf < 3 and Leales.esta(f.sargento, e.dia))
	l.sort_custom(func(a, b): return a.sargento.conf * 10 + int(a.sargento.leal) > b.sargento.conf * 10 + int(b.sargento.leal))
	# No siempre los mismos: el último que habló deja el lugar
	var ultimo: int = e.get("fogon", -1)
	l = l.filter(func(f): return f.sargento.id != ultimo) + l.filter(func(f): return f.sargento.id == ultimo)
	return l.slice(0, CUANTOS)


## truco: abre una partida y vuelve acá. Vacío si esta noche ya se jugó.
static func mostrar(ui: Interfaz, luego: Callable, truco := Callable()) -> void:
	var l := quienes()
	var par := Leales.pareja(Campania.e)
	if l.is_empty() and par.is_empty() and not truco.is_valid():
		luego.call()
		return
	var v := ui._columna(16)
	var t := ui._rico(900)
	t.text = "[center]Es la última noche de descanso. Los sargentos hacen rueda alrededor del fuego.%s[/center]" % (" ¿Con quién te sentás?" if l else "")
	v.add_child(t)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	for f: Dictionary in l:
		h.add_child(_carta(ui, f, sentarse.bind(ui, f, luego)))
	var botones := [["Dormir", luego]]
	if truco.is_valid():
		botones.append(["Jugar un truco", truco])
	if par:
		botones.push_front(["Que compartan la guardia %s y %s" % [par[0].nombre, par[1].nombre], _guardia.bind(ui, par, luego)])
	ui.con("campamento-propio", 150).cartel("El fogón", v, botones, 960)


static func _carta(ui: Interfaz, f: Dictionary, accion: Callable) -> Button:
	var s: Dictionary = f.sargento
	var b := Button.new()
	b.name = "Sargento%d" % s.id
	b.custom_minimum_size = Vector2(228, 350)
	for x: Array in [["normal", "16100c"], ["hover", "3a281c"], ["pressed", "4a3423"]]:
		b.add_theme_stylebox_override(x[0], ui._caja(Color(x[1]), 1, 1))
	b.pressed.connect(ui.elegir.bind(accion))
	ui._animar(b)
	var v := ui._columna(2)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	var foto := TextureRect.new()
	foto.texture = Tropa.estampa(f.tipo, f.cat)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size.y = 176
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foto)
	var n := ui._titulo(s.nombre, 28)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	for x: Array in [["Uno de los treinta" if s.leal else "Se sumó en el camino", Interfaz.DORADO if s.leal else Interfaz.APAGADO],
			["Tu escolta" if f.tipo == "G" else Reglas.TIPOS[f.tipo].nombre, Interfaz.CLARO], ["%s: %s" % [Leales.GENIOS[s.genio].nombre.left(1).to_upper() + Leales.GENIOS[s.genio].nombre.substr(1), Leales.GENIOS[s.genio].don], Interfaz.VERDE if s.conf else Interfaz.APAGADO]]:
		var t := Label.new()
		t.text = x[0]
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_theme_font_size_override("font_size", 18)
		t.add_theme_color_override("font_color", x[1])
		v.add_child(t)
	return b


static func sentarse(ui: Interfaz, f: Dictionary, luego: Callable) -> void:
	var s: Dictionary = f.sargento
	var nuevo: bool = s.conf == 0
	var r := Leales.sentarse(s)
	Campania.e.fogon = s.id
	Campania.guardar()
	var t := "[center][i]—%s[/i]" % r.dice
	var don: String = Leales.GENIOS[s.genio].don
	var botones := [["Buenas noches, %s" % s.nombre, luego]]
	if r.has("pide"):
		t += "\n\nSi va, falta %d días y vuelve con %d hombres. Mientras tanto, su unidad pelea sin él." % [Leales.PERMISO, Leales.VUELVE_CON]
		botones = [[r.pide[1], func():
			Leales.dar_permiso(Campania.e, s)
			Campania.guardar()
			luego.call()], ["Ahora no puedo", luego]]
	elif nuevo:
		t += "\n\nTe empieza a tener confianza. Desde ahora, su unidad gana esto: [b]%s[/b]." % don
	else:
		t += "\n\nMientras esté, su unidad aguanta más antes de huir."
	ui.con("campamento-propio", 190).cartel("Con %s" % s.nombre, t + "[/center]", botones, 780)


static func _guardia(ui: Interfaz, par: Array, luego: Callable) -> void:
	Leales.amigar(par[0], par[1])
	Campania.guardar()
	ui.con("campamento-propio", 190).cartel("La guardia", "[center][b]%s[/b] y [b]%s[/b] pasaron la noche contándose mentiras. A la mañana comparten el tabaco.\n\nDesde ahora, si sus unidades pelean una al lado de la otra, las dos se defienden mejor ([b]+1[/b]).[/center]" % [par[0].nombre, par[1].nombre], [["Seguir", luego]], 760)
