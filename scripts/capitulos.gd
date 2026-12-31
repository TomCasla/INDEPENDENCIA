extends RefCounted
## Los capítulos de la campaña: la pantalla que los presenta, de qué trata cada uno y el cierre del primero.
## Los mapas de imagenes/capitulos/ los hace herramientas/dibujar_capitulos.py y cierre.webp, herramientas/sacar_historia.gd.
## Lo que se cuenta como historia real es real; el personaje, la toma de Tupiza y Potosí en esos años y la carta de
## San Martín son inventados. Qué ciudades cierran el capítulo está en Campania.OBJETIVO.

const Interfaz := preload("res://scripts/interfaz.gd")
const Paginas := preload("res://scripts/paginas.gd")
const Adornos := preload("res://scripts/adornos.gd")
const Campania := preload("res://scripts/campania.gd")
const FOTOS := "res://imagenes/capitulos/%s.webp"

## listo: se puede jugar. desde: a qué altura del mapa se recorta la foto de la pantalla. paginas: título y texto de cada una; van con el mapa del capítulo.
const TODOS := [
	{nombre = "Campaña del Norte", bajada = "El camino al Alto Perú", epoca = "1816", desde = 40, listo = true,
		corto = "Con [b]Belgrano[/b] y [b]Güemes[/b]. Sin grado y con 30 hombres, rehacé tu tropa y tomá [b]Tupiza[/b] y [b]Potosí[/b].",
		paginas = [
			["De qué trata", "Eras coronel y te quitaron el grado por plantarte cuando la orden era retroceder. Te quedan [b]30 hombres[/b].\n\nEmpezás en Jujuy. Tenés que juntar gente, ponerte al servicio de [b]Güemes[/b] o de [b]Belgrano[/b] y ganarte otra vez los ascensos, mientras los realistas bajan a sitiar las ciudades.\n\n[b]El objetivo:[/b] tener en tus manos [b]Tupiza[/b], el cuartel desde donde atacan la Quebrada, y [b]Potosí[/b], la villa que con su plata paga la guerra del rey. Tarija es optativa."],
			["Lo que pasó de verdad", "En noviembre de 1815 el Ejército del Norte perdió en [b]Sipe-Sipe[/b] y dejó el Alto Perú. En julio de 1816 el Congreso declaró la independencia en Tucumán, y en agosto [b]Belgrano[/b] volvió a mandar el ejército.\n\nLa frontera quedó en manos de [b]Güemes[/b] y sus gauchos. A comienzos de 1817 el general [b]La Serna[/b] entró en Jujuy, pero sin víveres ni descanso tuvo que irse. En abril de ese año, [b]La Madrid[/b] tomó Tarija por unos meses.\n\nPotosí siguió siendo realista hasta [b]1825[/b]. Tomarla antes es la parte inventada de esta historia: la que te toca a vos."],
			["Quiénes pelean", "[b]Manuel Belgrano.[/b] Rehace el ejército en la Ciudadela de Tucumán. Es ordenado y exigente, y cree en las segundas oportunidades.\n\n[b]Martín Miguel de Güemes.[/b] Gobernador de Salta. Con sus gauchos hace una guerra de emboscadas que los realistas no saben pelear.\n\n[b]Pedro Antonio de Olañeta.[/b] Conoce cada camino de la Quebrada y manda la vanguardia del rey.\n\n[b]José de La Serna.[/b] Llega de España a fines de 1816 para mandar el ejército realista del Alto Perú."],
		]},
	{nombre = "El cruce de los Andes", bajada = "La libertad de Chile", epoca = "1817", desde = 210, listo = false,
		corto = "Con [b]San Martín[/b] y [b]O'Higgins[/b]. De Cuyo a Chile por la cordillera, para tomar [b]Santiago[/b] y [b]Valparaíso[/b].",
		paginas = [
			["De qué trata", "San Martín te llama a [b]Cuyo[/b] con tus mejores tropas. Hay que preparar el ejército, elegir el paso y cruzar la cordillera.\n\nDel otro lado esperan los realistas de Chile. [b]El objetivo[/b] va a ser tomar [b]Santiago[/b] y [b]Valparaíso[/b], junto a San Martín y O'Higgins.\n\n" + PROXIMO],
			["Lo que pasó de verdad", "Desde Mendoza, [b]San Martín[/b] armó durante más de dos años el Ejército de los Andes. Cruzó en [b]enero y febrero de 1817[/b], con el grueso de la gente por Los Patos y otra columna por Uspallata.\n\nEl 12 de febrero ganó en [b]Chacabuco[/b] y entró en Santiago. [b]O'Higgins[/b] quedó como Director Supremo. La guerra siguió hasta [b]Maipú[/b], el 5 de abril de 1818.\n\nEn el juego, San Martín te espera para cruzar aunque la campaña del norte te haya llevado más tiempo."],
		]},
	{nombre = "La liberación del Perú", bajada = "Hasta la ciudad de los virreyes", epoca = "1820", desde = 0, listo = false,
		corto = "Con [b]San Martín[/b], por mar. De Valparaíso a la costa peruana, para llegar a [b]Lima[/b], el centro del poder del rey.",
		paginas = [
			["De qué trata", "Con Chile libre, queda el corazón del poder realista en América del Sur. San Martín embarca al ejército rumbo al norte, y vos vas con él.\n\n[b]El objetivo[/b] va a ser liberar el Perú y llegar a [b]Lima[/b].\n\n" + PROXIMO],
			["Lo que pasó de verdad", "La expedición salió de Valparaíso el [b]20 de agosto de 1820[/b], con la escuadra al mando de [b]Cochrane[/b], y desembarcó en la bahía de Paracas, cerca de Pisco.\n\n[b]Arenales[/b] llevó una columna por la sierra mientras San Martín se acercaba a la capital. Los realistas dejaron Lima, y el [b]28 de julio de 1821[/b] San Martín proclamó ahí la independencia del Perú.\n\nLa guerra terminó en 1824, en [b]Ayacucho[/b], con Sucre al mando."],
		]},
]
const PROXIMO := "[i]Este capítulo todavía no se puede jugar. Próximamente.[/i]"

## El cierre: qué cuenta el jefe al que servís y la carta. La carta y los generales tratan de "usted".
const CIERRE := {
	"Güemes": "Tus hombres terminaron mezclados con los gauchos de [b]Güemes[/b], como si siempre hubieran cabalgado juntos. En Salta suenan las campanas, y el gobernador te recibe a caballo.\n\n[i]—A usted lo mandaron castigado y me devolvió el camino al Alto Perú. Acá ya cumplió. Ahora lo reclaman de más lejos.[/i]",
	"Belgrano": "Tu regimiento terminó incorporado al ejército de [b]Belgrano[/b], con bandera propia. En la Ciudadela de Tucumán lo formaron entero para recibirte, y el general salió a la puerta.\n\n[i]—Le di otra oportunidad y usted le dio a la patria dos ciudades. Aquí su deber está cumplido. Ahora lo reclaman de más lejos.[/i]",
}
const CARTA := "Un chasqui llega de [b]Mendoza[/b] con una carta sellada:\n\n[i]«Señor %s: %s me escribe que no hay en el norte oficial más porfiado que usted. Es justo lo que necesito.\n\nPreparo un ejército para pasar los Andes y dar libertad a Chile. Le pido que venga a Cuyo con sus mejores tropas. La cordillera no perdona, pero lo que nos espera del otro lado vale la marcha.\n\nLo aguardo para cruzar.\n\n[b]José de San Martín[/b]»[/i]"

## El menú abre la pantalla de nueva campaña apenas aparece: se eligió empezar otra desde el cierre.
static var al_abrir := false


const NIVELES := [["facil", "Fácil", "Se equivoca seguido"], ["normal", "Normal", "Pelea con criterio"], ["dificil", "Difícil", "No perdona errores"]]

## Lo elegido en la pantalla de nueva campaña, para no perderlo al ir a leer de qué trata.
static var _elige := {cual = 0, nombre = "", nivel = "normal"}


## Todo lo de empezar una campaña en una pantalla. empezar(nombre, nivel) se llama con lo elegido.
static func nueva(ui: Interfaz, empezar: Callable, volver: Callable) -> void:
	var otra := nueva.bind(ui, empezar, volver)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	var izq := ui._columna(18)
	h.add_child(izq)
	for i in TODOS.size():
		izq.add_child(_solapa(ui, i, otra))
	var c: Dictionary = TODOS[_elige.cual]
	var der := ui._columna(24)
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(der)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Adornos.Marco.new(1, 1))
	der.add_child(p)
	var v := ui._columna(0)
	p.add_child(v)
	var foto := TextureRect.new()
	foto.texture = Adornos.foto("puertas") if _elige.cual == 0 else _mapa(_elige.cual)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size.y = 244 if c.listo else 420
	v.add_child(foto)
	var aire := MarginContainer.new()
	for x: Array in [["left", 34], ["right", 34], ["top", 20], ["bottom", 26]]:
		aire.add_theme_constant_override("margin_" + x[0], x[1])
	v.add_child(aire)
	var d := ui._columna(16)
	aire.add_child(d)
	var sobre := HBoxContainer.new()
	sobre.add_theme_constant_override("separation", 24)
	d.add_child(sobre)
	var t := ui._rico(600)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("normal_font_size", 23)
	t.add_theme_font_size_override("bold_font_size", 23)
	t.text = c.corto
	sobre.add_child(t)
	var leer_ := Button.new()
	leer_.text = "De qué trata"
	leer_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	leer_.pressed.connect(leer.bind(ui, _elige.cual, otra))
	ui._animar(leer_)
	sobre.add_child(leer_)
	if not c.listo:
		_mostrar_pronto(ui, d)
		ui.pantalla("Nueva campaña", h, volver)
		return
	var n := LineEdit.new()
	n.name = "Nombre"
	n.text = _elige.nombre
	n.placeholder_text = "Así te van a llamar los generales y tu tropa"
	n.max_length = Campania.NOMBRE_MAX
	n.custom_minimum_size.y = 52
	n.add_theme_font_size_override("font_size", 24)
	n.text_changed.connect(func(x: String): _elige.nombre = x)
	_fila(ui, d, "Tu nombre", n)
	var tres := ui.segmentos(NIVELES.map(func(x: Array): return [x[0], x[1]]), NIVELES.find_custom(func(x: Array): return x[0] == _elige.nivel), 0,
		func(i: int): _elige.nivel = NIVELES[i][0])
	tres.add_theme_constant_override("separation", 10)
	for i in NIVELES.size():
		var b: Button = tres.get_child(i)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 25)
		b.tooltip_text = "Sus tropas valen siempre lo mismo que las tuyas"
		ui._elegible(b, 14, "3a281c", 25)
		b.add_theme_color_override("font_color", Interfaz.DORADO)
		ui._subtitulo(b, NIVELES[i][2])
	_fila(ui, d, "El rival piensa", tres)
	var abajo := HBoxContainer.new()
	abajo.add_theme_constant_override("separation", 40)
	der.add_child(abajo)
	var nota := ui._rico(400)
	nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nota.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nota.add_theme_font_size_override("normal_font_size", 19)
	nota.text = "Reemplaza a la partida automática. Las que guardaste aparte quedan como están." if Campania.hay_guardada() else ""
	abajo.add_child(nota)
	var ya := Button.new()
	ya.text = "Empezar la campaña"
	ya.custom_minimum_size = Vector2(400, 68)
	ya.add_theme_font_size_override("font_size", 30)
	ui._principal(ya)
	ui._animar(ya)
	var listo := func(): empezar.call(_elige.nombre, _elige.nivel)
	ya.pressed.connect(listo)
	n.text_submitted.connect(func(_x: String): listo.call())
	abajo.add_child(ya)
	ui.pantalla("Nueva campaña", h, volver)


static func _mostrar_pronto(ui: Interfaz, d: Control) -> void:
	var l := ui._titulo("Próximamente", 30)
	l.add_theme_color_override("font_color", Interfaz.APAGADO)
	d.add_child(l)


static func _fila(ui: Interfaz, donde: Control, nombre: String, que: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	donde.add_child(h)
	var l := ui._titulo(nombre, 26)
	l.custom_minimum_size.x = 172
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	que.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(que)


## Un capítulo de la lista de la izquierda.
static func _solapa(ui: Interfaz, i: int, otra: Callable) -> Button:
	var c: Dictionary = TODOS[i]
	var b := Button.new()
	b.name = "Capitulo%d" % (i + 1)
	b.custom_minimum_size = Vector2(470, 172)
	var va: bool = i == _elige.cual
	for e: Array in [["normal", "3a281c" if va else "16100c"], ["hover", "4a3222"], ["pressed", "4a3222"]]:
		var s := ui._caja(Color(e[1], .95), 0, 0, Interfaz.DORADO if va else Adornos.FILO)
		s.set_border_width_all(2 if va else 1)
		b.add_theme_stylebox_override(e[0], s)
	b.pressed.connect(func():
		_elige.cual = i
		otra.call())
	ui._animar(b)
	var foto := TextureRect.new()
	foto.texture = _mapa(i)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foto.position = Vector2(2, 2)
	foto.size = Vector2(168, 168)
	if not c.listo:
		foto.modulate = Color(.62, .6, .58)
	b.add_child(foto)
	var v := ui._columna(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	v.position = Vector2(190, 6)
	v.size = Vector2(268, 160)
	for x: Array in [["Capítulo %d · %s" % [i + 1, c.epoca], false], [c.nombre, true], ["" if c.listo else "Próximamente", false]]:
		if x[0] == "":
			continue
		var l: Label = ui._titulo(x[0], 29) if x[1] else Label.new()
		l.text = x[0]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.custom_minimum_size.x = 268
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -4)
		if not x[1]:
			l.add_theme_font_size_override("font_size", 18)
			l.add_theme_color_override("font_color", Interfaz.APAGADO)
		elif not c.listo:
			l.add_theme_color_override("font_color", Interfaz.CLARO)
		v.add_child(l)
	return b


## La parte del mapa del capítulo donde están los objetivos.
static func _mapa(i: int) -> AtlasTexture:
	var parte := AtlasTexture.new()
	parte.atlas = load(FOTOS % str(i + 1))
	parte.region = Rect2(0, TODOS[i].desde, 820, 615)
	return parte


## Los tres, uno al lado del otro, para leer.
static func mostrar(ui: Interfaz, volver: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	for i in TODOS.size():
		h.add_child(_carta(ui, i, volver))
	ui.cartel("Los capítulos", h, [["Volver", volver]])


static func _carta(ui: Interfaz, i: int, volver: Callable) -> Control:
	var c: Dictionary = TODOS[i]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui._caja(Color("3a281c") if c.listo else Color("241a14"), 16, 14, Adornos.FILO if c.listo else Color("6b5636")))
	var v := ui._columna(9)
	p.add_child(v)
	var foto := TextureRect.new()
	foto.texture = _mapa(i)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size = Vector2(400, 300)
	if not c.listo:
		foto.modulate = Color(.72, .7, .68)
	v.add_child(foto)
	var n := Label.new()
	n.text = "Capítulo %d   ·   %s" % [i + 1, c.epoca]
	n.add_theme_color_override("font_color", Interfaz.APAGADO)
	n.add_theme_font_size_override("font_size", 19)
	v.add_child(n)
	v.add_child(ui._titulo(c.nombre, 34))
	var t := ui._rico(400)
	t.text = "[i]%s[/i]\n%s" % [c.bajada, c.corto]
	t.custom_minimum_size.y = 136  # para que los botones queden a la misma altura
	v.add_child(t)
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", 10)
	v.add_child(b)
	var otra := mostrar.bind(ui, volver)
	if not c.listo:
		_boton(ui, b, "Próximamente", Callable())
	_boton(ui, b, "De qué trata", leer.bind(ui, i, otra))
	return p


## Sin acción, el botón queda apagado.
static func _boton(ui: Interfaz, donde: Control, t: String, accion: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.disabled = not accion.is_valid()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if accion.is_valid():
		b.pressed.connect(accion)
		ui._animar(b)
	donde.add_child(b)


## Las páginas de un capítulo: de qué trata, la historia real y quiénes pelean.
static func leer(ui: Interfaz, i: int, volver: Callable, cual := 0) -> void:
	var paginas: Array = TODOS[i].paginas
	var botones := []
	if cual > 0:
		botones.append(["Anterior", leer.bind(ui, i, volver, cual - 1)])
	if cual < paginas.size() - 1:
		botones.append(["Siguiente", leer.bind(ui, i, volver, cual + 1)])
	botones.append(["Volver", volver])
	ui.cartel("Capítulo %d: %s" % [i + 1, TODOS[i].nombre], Paginas.cuerpo(ui, load(FOTOS % str(i + 1)), "[font_size=32][b]%s[/b][/font_size]\n\n%s" % paginas[cual]),
		botones, 960, false, "%d de %d" % [cual + 1, paginas.size()])


# --- El objetivo ---

## Una línea para el mapa: qué falta tomar.
static func resumen() -> String:
	if Campania.e.cerrado:
		return "[b]Capítulo 1.[/b] " + Interfaz._pintar("Cumplido", Interfaz.VERDE)
	var faltan := Campania.OBJETIVO.filter(func(k: String): return not Campania.propia(k)).map(func(k: String): return Campania.LUGARES[k].nombre)
	return "[b]Capítulo 1.[/b] " + ("Tomar " if faltan.size() == Campania.OBJETIVO.size() else "Falta tomar ") + " y ".join(faltan)


## El cartel del objetivo, desde el mapa. ver_cierre vuelve a contar el final.
static func objetivo(ui: Interfaz, ver_cierre: Callable) -> void:
	var otra := objetivo.bind(ui, ver_cierre)
	var t := "[center]" + ("El capítulo está cumplido. Podés seguir peleando en el norte." if Campania.e.cerrado else "El capítulo se cierra cuando las dos ciudades son patriotas al mismo tiempo.")
	for k: String in Campania.OBJETIVO:
		t += "\n\n[b]%s[/b]: %s" % [Campania.LUGARES[k].nombre, Interfaz._pintar("patriota", Interfaz.VERDE) if Campania.propia(k) else Interfaz._pintar("realista", Interfaz.COLORADO)]
	if Campania.e.grado == 0:
		t += "\n\nPara atacar ciudades necesitás un jefe: juntá 50 hombres y presentate ante Güemes, en Salta, o ante Belgrano, en Tucumán."
	var botones := [["De qué trata", leer.bind(ui, 0, otra)], ["Los tres capítulos", mostrar.bind(ui, otra)]]
	if Campania.e.cerrado:
		botones.append(["Ver el final", ver_cierre])
	botones.append(["Volver", func(): pass])
	ui.cartel("Capítulo 1: %s" % TODOS[0].nombre, t + "[/center]", botones, 760)


# --- El cierre ---

## El final del capítulo 1. acciones: guardar, seguir, nueva y menu.
static func cierre(ui: Interfaz, acciones: Dictionary) -> void:
	var e := Campania.e
	ui.cartel("El camino al Alto Perú está abierto", Paginas.cuerpo(ui, load(FOTOS % "cierre"),
		"[b]%s.[/b] Tupiza y Potosí son patriotas. %s" % [Campania.fecha(), CIERRE[e.jefe]]),
		[["Siguiente", _copla.bind(ui, acciones)]], 960, false, "1 de 3")


## La copla que los gauchos fueron armando, y quiénes quedan de los treinta.
static func _copla(ui: Interfaz, acciones: Dictionary) -> void:
	var e := Campania.e
	var c := ScrollContainer.new()
	c.custom_minimum_size = Vector2(900, 470)
	c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var r := ui._rico(880)
	for k in ["normal", "italics"]:
		r.add_theme_font_size_override(k + "_font_size", 25)
	r.text = "[center]En el fogón de Potosí alguien pide la copla entera.\n\n[i]%s[/i][/center]" % "\n\n".join(Campania.Copla.entera(e, true))
	c.add_child(r)
	var volver := _copla.bind(ui, acciones)
	var l := [["Anterior", cierre.bind(ui, acciones)]]
	if e.hechos and acciones.has("recorrer"):
		l.append(["Recorrer la campaña", func(): acciones.recorrer.call(volver)])
	if acciones.has("imagen"):
		l.append(["Guardar como imagen", func():
			await acciones.imagen.call()
			volver.call()])
	ui.cartel("La copla de tu campaña", c, l + [["Siguiente", _llamado.bind(ui, acciones)]], 960, false, "2 de 3")


## Los sargentos de los treinta que siguen con vos.
static func treinta() -> String:
	var e := Campania.e
	var l: Array = e.ejercito.filter(func(f): return f.has("sargento") and f.sargento.leal).map(func(f): return f.sargento.nombre)
	l += e.reserva.filter(func(s): return s.leal).map(func(s): return s.nombre)
	var t := "De los treinta, van con vos [b]%s[/b]." % ", ".join(l) if l else ""
	if e.get("caidos", []):
		t += " No volvieron [b]%s[/b]." % ", ".join(e.caidos)
	return t


static func _llamado(ui: Interfaz, acciones: Dictionary) -> void:
	var e := Campania.e
	ui.cartel("La carta de San Martín", Paginas.cuerpo(ui, load(FOTOS % "2"), CARTA % [Campania.GRADOS[e.grado].nombre.to_lower() + (" " + Campania.nombre() if Campania.nombre() else ""), "el gobernador Güemes" if e.jefe == "Güemes" else "el general Belgrano"]),
		[["Anterior", _copla.bind(ui, acciones)], ["Siguiente", final.bind(ui, acciones)]], 960, false, "3 de 3")


## En lugar de seguir con el capítulo 2, "Próximamente". pie: lo que acaba de pasar.
static func final(ui: Interfaz, acciones: Dictionary, pie := "") -> void:
	var e := Campania.e
	var t := "[center][b]Capítulo 1 cumplido[/b]\n\nLo lograste en [b]%d días[/b], con [b]%d[/b] %s y [b]%d[/b] %s. Tenés el grado de [b]%s[/b] y [b]%d[/b] hombres. %s\n\nLa historia sigue en Cuyo, con San Martín, en el [b]capítulo 2: %s[/b]. Todavía no se puede jugar: guardá la partida para retomarla con tu general y tu tropa cuando esté.[/center]" % [
		e.cerrado, e.victorias, "victoria" if e.victorias == 1 else "victorias", e.derrotas, "derrota" if e.derrotas == 1 else "derrotas",
		Campania.GRADOS[e.grado].nombre.to_lower(), Campania.hombres(), treinta(), TODOS[1].nombre]
	ui.cartel("Continuará en los Andes", t, [["Capítulo 2: próximamente", Callable()], ["Guardar partida", acciones.guardar], ["Seguir en el norte", acciones.seguir],
		["Empezar otra campaña", acciones.nueva], ["Menú principal", acciones.menu]], 820, true, pie if pie else "La partida también se guarda sola")
