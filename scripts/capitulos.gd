extends RefCounted
## Los capítulos de la campaña: la pantalla que los presenta, de qué trata cada uno y el cierre del primero.
## Los mapas de imagenes/capitulos/ los hace herramientas/dibujar_capitulos.py y cierre.webp, herramientas/sacar_historia.gd.
## Lo que se cuenta como historia real es real; el personaje, la toma de Tupiza y Potosí en esos años y la carta de
## San Martín son inventados. Qué ciudades cierran el capítulo está en Campania.OBJETIVO.

const Interfaz := preload("res://scripts/interfaz.gd")
const Paginas := preload("res://scripts/paginas.gd")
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

## El menú abre los capítulos apenas aparece: se eligió empezar otra desde el cierre.
static var al_abrir := false


## Los tres, uno al lado del otro. jugar se llama al elegir el primero; sin ella, solo se leen.
static func mostrar(ui: Interfaz, volver: Callable, jugar := Callable()) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	for i in TODOS.size():
		h.add_child(_carta(ui, i, volver, jugar))
	ui.cartel("Los capítulos", h, [["Volver", volver]])


static func _carta(ui: Interfaz, i: int, volver: Callable, jugar: Callable) -> Control:
	var c: Dictionary = TODOS[i]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui._caja(Color("3a281c") if c.listo else Color("241a14"), 16, 14, Color("b98f45") if c.listo else Color("6b5636")))
	var v := ui._columna(9)
	p.add_child(v)
	var foto := TextureRect.new()
	var parte := AtlasTexture.new()  # la parte del mapa donde están los objetivos
	parte.atlas = load(FOTOS % str(i + 1))
	parte.region = Rect2(0, c.desde, 820, 615)
	foto.texture = parte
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
	var otra := mostrar.bind(ui, volver, jugar)
	if not c.listo:
		_boton(ui, b, "Próximamente", Callable())
	elif jugar.is_valid():
		_boton(ui, b, "Jugar", jugar)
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
		return "[b]Capítulo 1[/b]   ·   " + Interfaz._pintar("cumplido", Interfaz.VERDE)
	var faltan := Campania.OBJETIVO.filter(func(k: String): return not Campania.propia(k)).map(func(k: String): return Campania.LUGARES[k].nombre)
	return "[b]Capítulo 1[/b]   ·   falta tomar " + " y ".join(faltan)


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
		[["Siguiente", _llamado.bind(ui, acciones)]], 960, false, "1 de 2")


static func _llamado(ui: Interfaz, acciones: Dictionary) -> void:
	var e := Campania.e
	ui.cartel("La carta de San Martín", Paginas.cuerpo(ui, load(FOTOS % "2"), CARTA % [Campania.GRADOS[e.grado].nombre.to_lower() + (" " + Campania.nombre() if Campania.nombre() else ""), "el gobernador Güemes" if e.jefe == "Güemes" else "el general Belgrano"]),
		[["Anterior", cierre.bind(ui, acciones)], ["Siguiente", final.bind(ui, acciones)]], 960, false, "2 de 2")


## En lugar de seguir con el capítulo 2, "Próximamente". pie: lo que acaba de pasar.
static func final(ui: Interfaz, acciones: Dictionary, pie := "") -> void:
	var e := Campania.e
	var t := "[center][b]Capítulo 1 cumplido[/b]\n\nLo lograste en [b]%d días[/b], con [b]%d[/b] %s y [b]%d[/b] %s. Tenés el grado de [b]%s[/b] y [b]%d[/b] hombres.\n\nLa historia sigue en Cuyo, con San Martín, en el [b]capítulo 2: %s[/b]. Todavía no se puede jugar: guardá la partida para retomarla con tu general y tu tropa cuando esté.[/center]" % [
		e.cerrado, e.victorias, "victoria" if e.victorias == 1 else "victorias", e.derrotas, "derrota" if e.derrotas == 1 else "derrotas",
		Campania.GRADOS[e.grado].nombre.to_lower(), Campania.hombres(), TODOS[1].nombre]
	ui.cartel("Continuará en los Andes", t, [["Capítulo 2: próximamente", Callable()], ["Guardar partida", acciones.guardar], ["Seguir en el norte", acciones.seguir],
		["Empezar otra campaña", acciones.nueva], ["Menú principal", acciones.menu]], 820, true, pie if pie else "La partida también se guarda sola")
