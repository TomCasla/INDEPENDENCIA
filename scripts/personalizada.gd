extends Control
## Batalla personalizada: se eligen los dos ejércitos, el campo, la hora y la dificultad, y se pelea.
## No hay plata ni consecuencias. Los valores para ajustar están arriba de todo.

const Interfaz := preload("res://scripts/interfaz.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Campania := preload("res://scripts/campania.gd")
const Categorias := preload("res://scripts/categorias.gd")
const Carga := preload("res://scripts/carga.gd")
const BATALLA := "res://escenas/batalla.tscn"
const MENU := "res://escenas/menu.tscn"
const FOTOS := "res://imagenes/campos/%s.webp"  # las saca herramientas/sacar_campos.gd

const UNIDADES_MAX := 10  # por lado
const HOMBRES_MIN := 5
const HOMBRES_MAX := {"I": 50, "F": 50, "C": 50, "A": 20, "G": 50}
const TIPOS := ["I", "F", "C", "A", "G"]
const BANDOS := ["Patriotas", "Realistas"]
## Los regimientos de cada bando. Solo cambian el nombre: la unidad vale según su tipo y sus hombres.
## Cuando se acaban, la unidad se llama como su tipo, con un número.
const REGIMIENTOS := [
	{
		"I": ["Regimiento 2", "Regimiento 3", "Regimiento 9", "Regimiento 10", "Regimiento 1", "Regimiento 6", "Regimiento 7", "Regimiento 12", "Granaderos de Infantería"],
		"F": ["Cazadores", "Cívicos de Tucumán", "Cívicos de Salta", "Cívicos de Jujuy"],
		"C": ["Dragones de la Nación", "Húsares de Tucumán", "Infernales de Güemes", "Gauchos de Salta", "Gauchos de Jujuy"],
		"A": [],
		"G": ["Manuel Belgrano", "Martín Miguel de Güemes", "José Rondeau", "Fernández de la Cruz"],
	},
	{
		"I": ["Primer Regimiento", "Segundo Regimiento", "Partidarios", "Gerona", "Extremadura", "Chilotes", "Talaveras", "Granaderos"],
		"F": ["Cazadores", "Chicheños"],
		"C": ["Húsares de Fernando VII", "Dragones de la Unión", "Blandengues"],
		"A": [],
		"G": ["José de la Serna", "Joaquín de la Pezuela", "Pedro de Olañeta", "Juan Ramírez", "José Canterac", "Jerónimo Valdés"],
	},
]
const NUMERADAS := {"I": "Infantería", "F": "Fusileros", "C": "Caballería", "A": "Batería", "G": "General"}
const DE_ENTRADA := ["I", "F", "F", "I", "C", "A", "G"]  # la de la batalla del valle
const MEDIDAS := [["chico", "Chico"], ["mediano", "Mediano"], ["grande", "Grande"], ["enorme", "Enorme"], ["ciudad", "Ciudad"]]
const TERRENOS := [["lomas", "Lomas"], ["quebrada", "Quebrada"], ["monte", "Monte"], ["llano", "Llano"]]
const HORAS := [["mañana", "Mañana"], ["mediodía", "Mediodía"], ["tarde", "Tarde"]]
const CLIMAS := [["sol", "Soleado"], ["lluvia", "Lluvia"], ["nieve", "Nieve"]]
const NIVELES := [["facil", "Rival fácil"], ["normal", "Normal"], ["dificil", "Difícil"]]

static var ARCHIVO := "user://personalizada.sav"  # las pruebas usan otro
static var armado := {}  # lo elegido; ver _de_entrada

var ui: Interfaz
var son: Sonidos
var _listas: Array[VBoxContainer] = []
var _totales: Array[Label] = []
var _sumar: Array[Dictionary] = [{}, {}]  # por bando, tipo -> botón
var _medio: VBoxContainer
var _aviso: Label
var _pelear: Button


func _ready() -> void:
	Campania.pelea = {}
	son = Sonidos.new()
	add_child(son)
	ui = Interfaz.new()
	ui.solo_carteles = true
	ui.sonar.connect(son.tocar)
	add_child(ui)
	Opciones.leer()
	for k: String in Opciones.valores:
		Opciones.aplicar(k, son, get_window())
	if armado.is_empty():
		armado = leer()
	_armar_pantalla()
	for bando in 2:
		_listar(bando)
	_mostrar_campo()


# --- Lo elegido ---

static func _de_entrada() -> Dictionary:
	var a := {ejercitos = [[], []], medida = "enorme", terreno = "lomas", cual = 0, hora = "mañana", clima = "sol", nivel = "normal", ataca = true, barricadas = 2}
	for bando in 2:
		for t: String in DE_ENTRADA:
			agregar(a.ejercitos[bando], bando, t)
	return a


## Lo último que se armó. Lo que falte o no sirva se cambia por lo de entrada.
static func leer() -> Dictionary:
	var a := _de_entrada()
	var f := FileAccess.open(ARCHIVO, FileAccess.READ)
	var g: Variant = f.get_var() if f and f.get_length() >= 8 else null
	if not g is Dictionary:
		return a
	for x: Array in [["medida", MEDIDAS], ["terreno", TERRENOS], ["hora", HORAS], ["clima", CLIMAS], ["nivel", NIVELES]]:
		if x[1].any(func(o): return str(g.get(x[0])) == o[0]):
			a[x[0]] = str(g[x[0]])
	if g.get("ataca") is bool:
		a.ataca = g.ataca
	if g.get("barricadas") is int:
		a.barricadas = clampi(g.barricadas, 0, Reglas.BARRICADAS_MAX)
	if g.get("cual") is int:
		a.cual = clampi(g.cual, 0, lugares(a).size() - 1)
	var e: Variant = g.get("ejercitos")
	if e is Array and e.size() == 2 and e[0] is Array and e[1] is Array:
		for bando in 2:
			var l := []
			for u: Variant in e[bando]:
				if u is Dictionary and u.get("tipo") in TIPOS and u.get("hombres") is int and agregar(l, bando, u.tipo, u.hombres, clampi(u.get("cat") if u.get("cat") is int else Categorias.ENLISTADOS, 0, Categorias.ELITE)):
					if u.get("nombre") in _nombres(bando, u.tipo) and not _usado(l, u.nombre):
						l[-1].nombre = u.nombre
			a.ejercitos[bando] = l
	return a


static func _guardar() -> void:
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f:
		f.store_var(armado)


static func _nombres(bando: int, tipo: String) -> Array:
	var r: Array = REGIMIENTOS[bando][tipo].duplicate()
	if tipo != "G":
		for i in range(r.size(), UNIDADES_MAX):
			r.append("%s %d" % [NUMERADAS[tipo], i + 1])
	return r


static func _usado(l: Array, nombre: String) -> bool:
	return l.any(func(u): return u.nombre == nombre)


static func _entra(l: Array, tipo: String) -> bool:
	return l.size() < UNIDADES_MAX and not (tipo == "G" and l.any(func(u): return u.tipo == "G"))


## Suma una unidad con el primer regimiento libre. Devuelve si había lugar.
static func agregar(l: Array, bando: int, tipo: String, hombres := 0, cat := Categorias.ENLISTADOS) -> bool:
	if not _entra(l, tipo):
		return false
	var nombre: String = _nombres(bando, tipo).filter(func(n): return not _usado(l, n))[0]
	l.append({tipo = tipo, nombre = nombre, hombres = clampi(hombres if hombres else int(Reglas.TIPOS[tipo].hombres), HOMBRES_MIN, HOMBRES_MAX[tipo]), cat = cat})
	return true


static func al_azar(bando: int) -> Array:
	var l := []
	if randf() < .8:
		agregar(l, bando, "G", randi_range(3, 8) * 5)
	var n := randi_range(4, UNIDADES_MAX)
	while l.size() < n:
		var t: String = ["I", "I", "I", "F", "F", "F", "C", "C", "A"].pick_random()
		agregar(l, bando, t, randi_range(8, HOMBRES_MAX.A) if t == "A" else randi_range(3, 10) * 5, [0, 1, 1, 1, 2, 2, 3].pick_random())
	l.sort_custom(func(a, b): return TIPOS.find(a.tipo) < TIPOS.find(b.tipo))
	return l


static func _hombres(l: Array) -> int:
	return l.reduce(func(s, u): return s + u.hombres, 0)


# --- Los campos ---

## Los campos que se pueden elegir con esa medida y ese terreno: {nombre, nota, campo}. A campo le faltan espejo y hora.
static func lugares(a: Dictionary) -> Array:
	var r := []
	if a.medida == "ciudad":
		for k: String in Campania.LUGARES:
			var l: Dictionary = Campania.LUGARES[k]
			r.append({nombre = l.nombre, nota = "Entrá por una de las dos entradas o vencelos a todos, en %d rondas." % Reglas.ASALTO if a.ataca else "Aguantá %d rondas sin que pisen una entrada, o vencelos a todos." % Reglas.ASALTO,
				campo = {ciudad = l.tablero, lugar = k, defiende = 1 if a.ataca else 0, barricadas = a.barricadas, plus = 2 if l.has("capital") else 1}})
		return r
	for c: Dictionary in Reglas.campos(a.terreno, a.medida):
		if c.has("escenario"):
			r.append({nombre = Reglas.ESCENARIOS[c.escenario].nombre, nota = Reglas.ESCENARIOS[c.escenario].nota, campo = c})
		else:
			var t: String = TERRENOS.filter(func(x): return x[0] == a.terreno)[0][1]
			r.append({nombre = "%s, campo %d" % [t, c.cual + 1], campo = c, nota = {
				"lomas": "Las lomas suman para atacar y para defender.", "quebrada": "Tierra pelada entre cerros, con cardones, alguna loma y una o dos peñas.",
				"monte": "Los bosques frenan y cubren de los disparos. La caballería ahí pelea mal.", "llano": "Campo abierto, con poco reparo."}[a.terreno]})
	if a.medida == "grande" and a.terreno == "lomas":
		r.append({nombre = "El valle", nota = "El de la batalla del valle, con lomas en el medio.", campo = {terreno = "valle", valle = true}})
	return r


## Qué foto le toca a un campo.
const CON_FOTO := ["jujuy", "tucuman"]


static func clave(c: Dictionary) -> String:
	if c.has("ciudad"):
		# Los lugares grandes tienen su propia foto; los pueblos, la de su región
		return "ciudad-%s-%s" % [c.lugar if c.get("lugar", "") in CON_FOTO else c.ciudad, "asalto" if c.defiende else "defensa"]
	if c.has("valle"):
		return "valle"
	return ("%s-%s" % [c.escenario, c.terreno] if c.has("escenario") else "%s-%s-%d" % [c.medida, c.terreno, c.cual]).replace("ñ", "n")


## Lo que lee la batalla.
static func preparar(a: Dictionary) -> Dictionary:
	var ciudad: bool = a.medida == "ciudad"
	var lugar: Dictionary = lugares(a)[a.cual]
	var campo: Dictionary = lugar.campo.duplicate()
	campo.espejo = false
	campo.hora = a.hora
	campo.clima = a.get("clima", "sol")
	if not ciudad and not campo.has("valle"):
		campo.vivos = randi()
	# El general al medio y los cañones y la caballería en las puntas
	var filas: Array = a.ejercitos.map(func(l: Array):
		var r := []
		for t: String in ["G", "F", "I", "A", "C"]:
			r.append_array(l.filter(func(u): return u.tipo == t).map(func(u): return u.duplicate()))
		return r)
	return {
		suelta = true, titulo = ("Asalto a %s" if a.ataca else "Defensa de %s") % lugar.nombre if ciudad else lugar.nombre, nivel = a.nivel, cansados = false,
		campo = campo, propias = filas[0], rivales = filas[1], aguante = Reglas.ASALTO if ciudad and not a.ataca else 0,
	}


# --- Pantalla ---

func _armar_pantalla() -> void:
	var fondo := TextureRect.new()
	fondo.texture = preload("res://imagenes/menu.jpg")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.modulate = Color(.42, .38, .36)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	centro.theme = ui.tema
	add_child(centro)
	centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := ui._columna(12)
	centro.add_child(v)
	var t := ui._titulo("Batalla personalizada", 46)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var h := _fila(16)
	v.add_child(h)
	h.add_child(_ejercito(0))
	h.add_child(_campo())
	h.add_child(_ejercito(1))
	var pie := _fila(16)
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(pie)
	pie.add_child(_boton("Volver", _volver, 200))
	_pelear = _boton("A la batalla", _a_la_batalla, 330)
	_pelear.icon = Interfaz.ICONOS.batalla
	_pelear.add_theme_font_size_override("font_size", 29)
	ui._principal(_pelear)
	pie.add_child(_pelear)
	_aviso = Label.new()
	_aviso.add_theme_color_override("font_color", Interfaz.NARANJA)
	_aviso.custom_minimum_size.x = 200
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.size_flags_vertical = SIZE_SHRINK_CENTER
	_aviso.add_theme_font_size_override("font_size", 18)
	pie.add_child(_aviso)


func _fila(sep: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


func _boton(t: String, f: Callable, ancho := 0, tam := 24) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.x = ancho
	b.add_theme_font_size_override("font_size", tam)
	b.pressed.connect(f)
	ui._animar(b)
	return b


func _ejercito(bando: int) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui._caja(Color("2a1d15", .95), 14, 12, [Color("4d8fe0"), Color("d8483c")][bando]))
	p.name = BANDOS[bando]
	var v := ui._columna(9)
	v.custom_minimum_size = Vector2(486, 690)
	p.add_child(v)
	var h := _fila(10)
	v.add_child(h)
	var t := ui._titulo(BANDOS[bando], 32)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	var n := Label.new()
	n.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(n)
	_totales.append(n)
	h = _fila(8)
	v.add_child(h)
	for tipo: String in TIPOS:
		var b := _boton("+", func():
			agregar(armado.ejercitos[bando], bando, tipo)
			_listar(bando))
		b.name = "Sumar" + tipo
		b.icon = Interfaz.ICONOS[tipo]
		var x: Dictionary = Reglas.TIPOS[tipo]
		b.tooltip_text = "Sumar %s\n%sChoque %d · Defensa %d · Movimientos %d" % [Interfaz.NOMBRES[tipo].trim_prefix("la ").trim_prefix("los ").trim_prefix("el "),
			"Tiro %d · Alcance %d · " % [x.tiro, x.alcance] if x.tiro else "", x.choque, x.defensa, x.pasos]
		_sumar[bando][tipo] = b
		var c := ui._columna(1)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.add_child(b)
		var que := Label.new()
		que.text = x.nombre
		que.add_theme_font_size_override("font_size", 16)
		que.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(que)
		h.add_child(c)
	var l := ui._columna(5)
	l.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(l)
	_listas.append(l)
	h = _fila(8)
	v.add_child(h)
	for x: Array in [["Al azar", func(): return al_azar(bando), "Un ejército cualquiera"],
			["Igualar", func(): return _copia(bando), "Las mismas unidades que tiene el otro lado"], ["Vaciar", func(): return [], "Sacar todas las unidades"]]:
		var b := _boton(x[0], func():
			armado.ejercitos[bando] = x[1].call()
			_listar(bando), 0, 21)
		b.tooltip_text = x[2]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
	return p


func _copia(bando: int) -> Array:
	var l := []
	for u: Dictionary in armado.ejercitos[1 - bando]:
		agregar(l, bando, u.tipo, u.hombres, u.cat)
	return l


## Rehace las filas de un ejército.
func _listar(bando: int) -> void:
	var ejercito: Array = armado.ejercitos[bando]
	for x in _listas[bando].get_children():
		_listas[bando].remove_child(x)
		x.queue_free()
	for u: Dictionary in ejercito:
		_listas[bando].add_child(_unidad(bando, u))
	if ejercito.is_empty():
		var l := Label.new()
		l.text = "Sin unidades. Sumalas con los botones de arriba."
		l.add_theme_color_override("font_color", Interfaz.APAGADO)
		_listas[bando].add_child(l)
	for t: String in TIPOS:
		_sumar[bando][t].disabled = not _entra(ejercito, t)
	_contar()


func _unidad(bando: int, u: Dictionary) -> Control:
	var ejercito: Array = armado.ejercitos[bando]
	var h := _fila(7)
	h.custom_minimum_size.y = 42
	var i := ui._icono(u.tipo, 28)
	i.mouse_filter = MOUSE_FILTER_PASS
	i.tooltip_text = Reglas.TIPOS[u.tipo].nombre
	h.add_child(i)
	var o := OptionButton.new()
	o.focus_mode = FOCUS_NONE
	o.fit_to_longest_item = false
	o.clip_text = true
	o.size_flags_horizontal = SIZE_EXPAND_FILL
	o.add_theme_font_override("font", Interfaz.TEXTO)
	o.add_theme_font_size_override("font_size", 19)
	for e: String in ["normal", "hover", "pressed", "hover_pressed"]:
		o.add_theme_stylebox_override(e, ui._caja(Color("3a281c") if e == "normal" else Color("63452e"), 9, 4, Color("6b5636")))
	o.tooltip_text = "Elegir el regimiento. Cambia el nombre, no la fuerza."
	for n: String in _nombres(bando, u.tipo):
		o.add_item(n)
		if n == u.nombre:
			o.select(o.item_count - 1)
	o.pressed.connect(func():
		son.tocar("clic")
		for k in o.item_count:
			o.set_item_disabled(k, o.get_item_text(k) != u.nombre and _usado(ejercito, o.get_item_text(k))))
	o.item_selected.connect(func(k: int): u.nombre = o.get_item_text(k))
	h.add_child(o)
	h.add_child(_categoria(u))
	var s := HSlider.new()
	s.focus_mode = FOCUS_NONE
	s.custom_minimum_size = Vector2(120, 30)
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.min_value = HOMBRES_MIN
	s.max_value = HOMBRES_MAX[u.tipo]
	s.value = u.hombres
	s.tooltip_text = "Hombres"
	h.add_child(s)
	var n := Label.new()
	n.text = str(u.hombres)
	n.custom_minimum_size.x = 30
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.add_theme_font_override("font", Interfaz.NEGRITA)
	h.add_child(n)
	s.value_changed.connect(func(x: float):
		u.hombres = int(x)
		n.text = str(u.hombres)
		_contar())
	var b := _boton("×", func():
		ejercito.remove_at(ejercito.find_custom(func(o2): return is_same(o2, u)))
		_listar(bando), 38, 22)
	for e: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, ui._caja(Color("3a281c") if e == "normal" else Color("7a2b20"), 8, 2, Color("6b5636")))
	b.tooltip_text = "Sacar la unidad"
	h.add_child(b)
	return h


## El botón de los galones: con cada clic, la unidad pasa a la categoría siguiente.
func _categoria(u: Dictionary) -> Button:
	var g := Interfaz.Galones.new(u.cat)
	var b := _boton("", func(): pass, 38, 22)
	b.name = "Categoria"
	for e: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, ui._caja(Color("3a281c") if e == "normal" else Color("63452e"), 4, 2, Color("6b5636")))
	b.add_child(g)
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var decir := func(): b.tooltip_text = "%s. Con un clic cambia de categoría." % Categorias.TODAS[u.cat].nombre
	decir.call()
	b.pressed.connect(func():
		u.cat = (u.cat + 1) % Categorias.TODAS.size()
		g.cat = u.cat
		g.queue_redraw()
		decir.call())
	return b


## Los totales, la medida que conviene y si ya se puede pelear.
func _contar() -> void:
	for bando in 2:
		var l: Array = armado.ejercitos[bando]
		_totales[bando].text = "%d de %d unidades · %d hombres" % [l.size(), UNIDADES_MAX, _hombres(l)]
	var falta: int = armado.ejercitos.find_custom(func(l): return l.is_empty())
	_pelear.disabled = falta >= 0
	_aviso.text = "" if falta < 0 else "Falta armar el ejército %s." % ["patriota", "realista"][falta]
	_sugerir()


func _campo() -> Control:
	var p := PanelContainer.new()
	p.name = "Campo"
	_medio = ui._columna(9)
	_medio.custom_minimum_size.x = 480
	p.add_child(_medio)
	return p


## Rehace el panel del medio con el campo elegido.
func _mostrar_campo() -> void:
	for x in _medio.get_children():
		_medio.remove_child(x)
		x.queue_free()
	var l := lugares(armado)
	armado.cual = clampi(armado.cual, 0, l.size() - 1)
	var lugar: Dictionary = l[armado.cual]
	var h := _fila(8)
	_medio.add_child(h)
	h.add_child(_boton("‹", _pasar.bind(-1), 48, 28))
	var t := ui._titulo(lugar.nombre, 30)
	t.name = "Nombre"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(t)
	h.add_child(_boton("›", _pasar.bind(1), 48, 28))
	var foto := TextureRect.new()
	foto.texture = load(FOTOS % clave(lugar.campo))
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size = Vector2(480, 270)
	_medio.add_child(foto)
	var nota := Label.new()
	nota.text = "Campo %d de %d. %s" % [armado.cual + 1, l.size(), lugar.nota]
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.add_theme_font_size_override("font_size", 18)
	nota.custom_minimum_size = Vector2(480, 52)
	_medio.add_child(nota)
	_medio.add_child(_elegir("medida", MEDIDAS))
	var s := Label.new()
	s.name = "Sugerencia"
	s.add_theme_font_size_override("font_size", 17)
	s.add_theme_color_override("font_color", Interfaz.APAGADO)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medio.add_child(s)
	if armado.medida == "ciudad":
		_medio.add_child(_elegir("ataca", [[true, "Atacás"], [false, "Defendés"]]))
		_medio.add_child(_elegir("barricadas", [[0, "Sin barricadas"], [1, "Pocas"], [2, "Varias"], [3, "Muchas"]]))
	else:
		_medio.add_child(_elegir("terreno", TERRENOS))
	_medio.add_child(_elegir("hora", HORAS))
	_medio.add_child(_elegir("clima", CLIMAS))
	_medio.add_child(_elegir("nivel", NIVELES))
	_sugerir()


func _sugerir() -> void:
	var s: Label = _medio.get_node_or_null("Sugerencia")
	if s == null:
		return
	var todos: Array = armado.ejercitos[0] + armado.ejercitos[1]
	var m: String = Reglas.medida(todos.size(), _hombres(todos))
	s.text = "Para esta cantidad de tropa conviene un campo %s." % m if armado.medida != "ciudad" else "Las ciudades sirven para cualquier cantidad de tropa."


## Una fila de botones de los que queda uno apretado.
func _elegir(que: String, l: Array) -> Control:
	var h := _fila(6)
	for x: Array in l:
		var b := _boton(x[1], func():
			armado[que] = x[0]
			if que in ["medida", "terreno"]:
				armado.cual = 0
			_mostrar_campo(), 0, 19)
		b.toggle_mode = true
		b.set_pressed_no_signal(armado[que] == x[0])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		for e: String in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(e, ui._caja({"normal": Color("3a281c"), "hover": Color("63452e")}.get(e, Interfaz.AZUL), 6, 5, Color("6b5636") if e == "normal" else Interfaz.DORADO))
		h.add_child(b)
	return h


func _pasar(n: int) -> void:
	armado.cual = posmod(armado.cual + n, lugares(armado).size())
	_mostrar_campo()


func _a_la_batalla() -> void:
	_guardar()
	Campania.pelea = preparar(armado)
	_ir_a(BATALLA)


func _volver() -> void:
	_guardar()
	_ir_a(MENU)


func _ir_a(escena: String) -> void:
	Carga.ir(get_tree(), escena)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not ui.hay_cartel():
		match ev.keycode:
			KEY_ESCAPE: _volver()
			KEY_F11:
				Opciones.cambiar("completa", not Opciones.valores.completa)
				Opciones.aplicar("completa", son, get_window())
