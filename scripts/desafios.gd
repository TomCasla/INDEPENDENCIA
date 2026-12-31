extends HBoxContainer
## Desafíos históricos: seis peleas de la guerra, sueltas, con las fuerzas y la situación de aquel día en proporción.
## Cada una da hasta tres estrellas y cierra contando qué pasó de verdad. Las fuentes están en creditos.gd.

const Reglas := preload("res://scripts/reglas.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const ARCHIVO := "user://desafios.cfg"
const FOTOS := "res://imagenes/desafios/%s.webp"  # las saca herramientas/sacar_desafios.gd
const NIVELES := [["facil", "Fácil"], ["normal", "Normal"], ["dificil", "Difícil"]]

## corta: la meta en el aviso de la batalla. campo: el de Reglas.usar_campo. extras: las dos estrellas que se suman a la de ganar.
const TODOS := {
	"suipacha": {
		nombre = "Suipacha", fecha = "7 de noviembre de 1810", lugar = "Alto Perú", mandan = "Antonio González Balcarce", rival = "José de Córdoba y Rojas",
		antes = "El río Suipacha separa a los dos ejércitos. Los realistas son más, pero están lejos de su campamento, y tus soldados llegaron de noche: no saben cuántos cañones tenés.",
		corta = "Vencelos o tomá el campamento, el de las banderas",
		meta = "Vencelos a todos o tomá el campamento, el de la bandera del rey, al otro lado del río.",
		campo = {mapa = ["............", "............", "R..........R", "R..L.....L.R", "....B..L....", "............", "WWVWWVVWWVWW", "............", "..L.....B...", "............", "............"], terreno = "quebrada", hora = "mediodía", metas = [Vector2i(5, 0), Vector2i(6, 0)]},
		estilo = "lanzado",
		habilidades = ["arenga"],
		propias = [{tipo = "G", hombres = 24}, {tipo = "I", hombres = 38}, {tipo = "I", hombres = 38}, {tipo = "A", hombres = 16}, {tipo = "A", hombres = 14}, {tipo = "C", hombres = 24}, {tipo = "F", hombres = 26}],
		rivales = [{tipo = "I", hombres = 42, pos = Vector2i(4, 3)}, {tipo = "I", hombres = 42, pos = Vector2i(7, 3)}, {tipo = "F", hombres = 32, pos = Vector2i(5, 4)}, {tipo = "I", hombres = 40, pos = Vector2i(2, 2)}, {tipo = "C", hombres = 34, pos = Vector2i(9, 2)}, {tipo = "A", hombres = 14, pos = Vector2i(3, 1)}, {tipo = "G", hombres = 28, pos = Vector2i(6, 2)}],
		extras = [{t = "Ganá en 10 rondas o menos", rondas = 10}, {t = "No pierdas más de 45 hombres", bajas = 45}],
		historia = "Fue la primera victoria de las armas patriotas, y duró media hora. Los realistas cruzaron a buscar pelea, creyendo que enfrente había poca gente. Cuando retrocedieron, los de Balcarce les cayeron sobre el flanco izquierdo y siguieron hasta el campamento. Los partes de la época cuentan 1 muerto y 12 heridos patriotas, contra 40 muertos y 150 prisioneros realistas."},
	"piedras": {
		nombre = "Las Piedras", fecha = "3 de septiembre de 1812", lugar = "Salta", mandan = "Eustoquio Díaz Vélez", rival = "Agustín Huici",
		antes = "Jujuy entera marcha hacia el sur, con lo que pudo cargar. La vanguardia de Tristán alcanzó a la retaguardia y le viene pisando los talones. Del otro lado del río Las Piedras está tu mejor posición.",
		corta = "Aguantá 8 rondas o vencelos a todos",
		meta = "Aguantá 8 rondas para que se aleje la columna del Éxodo, o vencelos a todos.",
		campo = {mapa = ["............", "............", ".B........B.", "BB...L...BB.", "............", "WVWWWVVWWWVW", "............", "..L..PP..L..", ".B........BB", "............", "............"], terreno = "monte", hora = "tarde"},
		estilo = "lanzado", aguante = 8,
		habilidades = ["arenga"],
		propias = [{tipo = "G", hombres = 24}, {tipo = "I", hombres = 34}, {tipo = "F", hombres = 28}, {tipo = "A", hombres = 12}, {tipo = "C", hombres = 28}, {tipo = "C", hombres = 26}],
		rivales = [{tipo = "C", hombres = 40, pos = Vector2i(3, 3)}, {tipo = "C", hombres = 38, pos = Vector2i(8, 3)}, {tipo = "I", hombres = 45, pos = Vector2i(4, 2)}, {tipo = "I", hombres = 45, pos = Vector2i(7, 2)}, {tipo = "F", hombres = 40, pos = Vector2i(6, 2)}, {tipo = "G", hombres = 30, pos = Vector2i(5, 1)}],
		extras = [{t = "Que no huya ninguna de tus unidades", enteras = true}, {t = "Vencelos: que no quede ninguno en el campo", todos = true}],
		historia = "La retaguardia retrocedió peleando hasta el río, donde esperaba el grueso, y ahí se dio vuelta. Unos seiscientos realistas quedaron frenados, se retiraron y fueron perseguidos. Belgrano informó 60 muertos y 40 prisioneros del otro lado, y 150 fusiles que hacían mucha falta. Los que habían dejado Jujuy pudieron seguir viaje. Tres semanas después, ese mismo ejército ganó en Tucumán."},
	"san_lorenzo": {
		nombre = "San Lorenzo", fecha = "3 de febrero de 1813", lugar = "Santa Fe, a orillas del Paraná", mandan = "José de San Martín", rival = "Juan Antonio Zabala",
		antes = "Los realistas bajaron de los barcos y suben la barranca en columna, con dos cañones, hacia el convento de San Carlos. Los granaderos esperan a caballo detrás de los muros. Son casi la mitad.",
		corta = "Vencelos a todos en 10 rondas",
		meta = "Vencelos a todos antes de que termine la ronda 10: los barcos tienen más gente.",
		campo = {mapa = ["WWWWWWWWWW", "RRR....RRR", "..........", ".....B....", "B.........", ".........B", "..........", "..HTH.....", ".........."], terreno = "llano", hora = "mañana", limite = 10},
		estilo = "equilibrado", habilidades = ["sequito", "ataque"], moral = 0, animo = 1,
		propias = [{tipo = "G", hombres = 40, cat = 3, pos = Vector2i(6, 7)}, {tipo = "C", hombres = 50, cat = 3, pos = Vector2i(8, 7)}, {tipo = "C", hombres = 50, cat = 3, pos = Vector2i(1, 7)}],
		rivales = [{tipo = "I", hombres = 50, cat = 0, pos = Vector2i(4, 3)}, {tipo = "I", hombres = 50, cat = 0, pos = Vector2i(6, 2)}, {tipo = "I", hombres = 50, cat = 0, pos = Vector2i(3, 2)}, {tipo = "F", hombres = 40, cat = 0, pos = Vector2i(7, 3)}, {tipo = "A", hombres = 10, cat = 0, pos = Vector2i(5, 1)}, {tipo = "A", hombres = 10, cat = 0, pos = Vector2i(4, 1)}, {tipo = "G", hombres = 40, cat = 0, pos = Vector2i(5, 2)}],
		extras = [{t = "Sacá del campo los dos cañones", fuera = "A"}, {t = "No pierdas más de 38 hombres: los 16 muertos y 22 heridos de aquel día", bajas = 38}],
		historia = "Fue el bautismo de fuego de los Granaderos a Caballo, y duró un cuarto de hora. San Martín cargó por un lado y Bermúdez por el otro. Le mataron el caballo y quedó apretado debajo: Baigorria y Cabral lo salvaron, y Cabral murió por eso. Hipólito Bouchard ganó la bandera enemiga. Los realistas dejaron dos cañones y 40 muertos."},
	"tambo": {
		nombre = "Tambo Nuevo", fecha = "Octubre de 1813", lugar = "Alto Perú", mandan = "Gregorio Aráoz de Lamadrid", rival = "una compañía de Saturnino Castro",
		antes = "Belgrano mandó a Lamadrid con doce dragones a averiguar por dónde viene el enemigo. En el tambo hay una guardia durmiendo. Todavía no los vieron, pero no van a dormir para siempre.",
		corta = "Vencelos a todos en 7 rondas",
		meta = "Sorprendé a la guardia: vencelos a todos antes de que termine la ronda 7.",
		campo = {mapa = ["..........", "...PPPP...", "R..P..P...", "....HH...R", "..........", ".L......B.", "R...B....R", "..........", ".........."], terreno = "quebrada", hora = "noche", limite = 7},
		estilo = "cauto", descuidados = true, moral = 0,
		propias = [{tipo = "C", hombres = 4, cat = 2}, {tipo = "C", hombres = 4, cat = 2}, {tipo = "C", hombres = 4, cat = 2}],
		rivales = [{tipo = "I", hombres = 5, cat = 0, pos = Vector2i(2, 4)}, {tipo = "I", hombres = 5, cat = 0, pos = Vector2i(7, 4)}, {tipo = "F", hombres = 4, cat = 0, pos = Vector2i(4, 2)}, {tipo = "I", hombres = 5, cat = 0, pos = Vector2i(8, 1)}],
		extras = [{t = "Ganá en 5 rondas o menos", rondas = 5}, {t = "No pierdas más de 3 hombres", bajas = 3}],
		historia = "Tres exploradores se metieron primero, de noche, y volvieron con la guardia prisionera sin perder un hombre. Belgrano los hizo sargentos y desde entonces los llamaron los sargentos de Tambo Nuevo: Gómez, Albarracín y Salazar. Castro creyó que se le venía encima una fuerza grande y se retiró de ahí. Eran trece, contando a Lamadrid."},
	"florida": {
		nombre = "La Florida", fecha = "25 de mayo de 1814", lugar = "Santa Cruz de la Sierra", mandan = "Juan Antonio Álvarez de Arenales e Ignacio Warnes", rival = "José Joaquín Blanco",
		antes = "Blanco viene a buscarlos con más gente. Arenales eligió el lugar: su infantería espera cuerpo a tierra detrás del río Piraí, y la caballería, en los montes de los costados. Las avanzadas ya retroceden, para que crucen confiados.",
		corta = "Vencelos a todos: pegales cuando crucen el río",
		meta = "Vencelos a todos. Conviene pegarles cuando estén cruzando el río.",
		campo = {mapa = ["............", "............", "B....B.....B", "............", "VWWVWWVVWWVW", "............", "BB........BB", "BB.PP..PP.BB", "B..........B", "............", "............"], terreno = "monte", hora = "mediodía"},
		estilo = "lanzado", habilidades = ["ataque", "arenga"],
		propias = [{tipo = "G", hombres = 26}, {tipo = "I", hombres = 45}, {tipo = "I", hombres = 45}, {tipo = "A", hombres = 10}, {tipo = "F", hombres = 30}, {tipo = "C", hombres = 34}, {tipo = "C", hombres = 34}],
		rivales = [{tipo = "I", hombres = 46, pos = Vector2i(4, 3)}, {tipo = "I", hombres = 46, pos = Vector2i(7, 3)}, {tipo = "F", hombres = 38, pos = Vector2i(6, 3)}, {tipo = "I", hombres = 40, pos = Vector2i(2, 2)}, {tipo = "C", hombres = 34, pos = Vector2i(9, 3)}, {tipo = "A", hombres = 10, pos = Vector2i(4, 1)}, {tipo = "G", hombres = 28, pos = Vector2i(6, 1)}],
		extras = [{t = "Que Blanco no termine en pie", fuera = "G"}, {t = "No pierdas más de 60 hombres", bajas = 60}],
		historia = "Los realistas cruzaron el Piraí detrás de las avanzadas y recibieron una descarga desde el suelo; después vinieron la bayoneta y la caballería de Warnes por los costados. Blanco murió ahí: la tradición cuenta que en un duelo a sable con Warnes. Arenales, herido, quedó con la cara marcada para siempre. Santa Cruz siguió siendo patriota hasta fines de 1816. Las cifras de bajas cambian según quién las cuente."},
	"humahuaca": {
		nombre = "Humahuaca", fecha = "1 de marzo de 1817", lugar = "Quebrada de Humahuaca", mandan = "Manuel Eduardo Arias", rival = "la guarnición de La Serna",
		antes = "El ejército de La Serna pasó hacia Jujuy y dejó Humahuaca bien guardada, con sus cañones y su comida. Arias baja de los cerros antes del amanecer con ciento cincuenta gauchos. Nadie los espera.",
		corta = "Vencelos o pisá una entrada en 10 rondas",
		meta = "Pisá una de las entradas del pueblo o vencelos a todos, antes de que termine la ronda 10.",
		campo = {ciudad = "quebrada", lugar = "humahuaca", defiende = 1, barricadas = 1, plus = 1, espejo = false, hora = "noche", limite = 10},
		estilo = "cauto", descuidados = true, moral = 0,
		propias = [{tipo = "G", hombres = 24, cat = 2}, {tipo = "C", hombres = 40, cat = 2}, {tipo = "I", hombres = 32}, {tipo = "I", hombres = 30}, {tipo = "F", hombres = 24}],
		rivales = [{tipo = "I", hombres = 40}, {tipo = "F", hombres = 36}, {tipo = "A", hombres = 12}, {tipo = "I", hombres = 30}, {tipo = "G", hombres = 22}],
		extras = [{t = "Vencelos: que no quede ninguno en el pueblo", todos = true}, {t = "No pierdas más de 35 hombres", bajas = 35}],
		historia = "En una hora y media los gauchos tomaron el pueblo, la bandera del regimiento, la artillería, los fusiles y la comida que La Serna necesitaba para seguir. Se contaron alrededor de cien prisioneros. Con el camino cortado a la espalda, el ejército del rey tuvo que mandar tropa de vuelta a la Quebrada, y en mayo dejó Salta."},
}

signal pelear(id: String)

static var al_abrir := ""  # al volver de uno, cuál se muestra en el menú
static var nivel := "normal"
var ui: Interfaz
var cual := "suipacha"


# --- Las reglas de cada uno ---

## Lo que lee la batalla.
static func preparar(id: String) -> Dictionary:
	var d: Dictionary = TODOS[id]
	var p := {suelta = true, desafio = id, titulo = d.nombre, nivel = nivel, cansados = false, campo = d.campo.duplicate(true),
		propias = d.propias.duplicate(true), rivales = d.rivales.duplicate(true), aguante = d.get("aguante", 0)}
	for k: String in ["estilo", "habilidades", "descuidados", "moral", "animo"]:
		if d.has(k):
			p[k] = d[k]
	return p


## Qué estrellas dio la pelea: [ganar, primer extra, segundo extra]. caidas: los hombres que perdiste.
static func estrellas(id: String, gano: bool, est: Reglas, rondas: int, caidas: int) -> Array:
	var r := [gano]
	for x: Dictionary in TODOS[id].extras:
		r.append(gano and (not x.has("rondas") or rondas <= x.rondas) and (not x.has("bajas") or caidas <= x.bajas)
			and (not x.has("enteras") or est.cantidad(0) == TODOS[id].propias.size())
			and (not x.has("todos") or est.cantidad(1) == 0)
			and (not x.has("fuera") or not est.fichas.any(func(f): return f.bando == 1 and f.tipo == x.fuera)))
	return r


## Las que ya ganaste, sumando todas las veces.
static func ganadas(id: String) -> Array:
	var c := ConfigFile.new()
	c.load(ARCHIVO)
	return c.get_value("estrellas", id, [false, false, false])


static func anotar(id: String, nuevas: Array) -> void:
	var c := ConfigFile.new()
	c.load(ARCHIVO)
	var l := ganadas(id)
	c.set_value("estrellas", id, range(3).map(func(i): return l[i] or nuevas[i]))
	c.save(ARCHIVO)


static func cuantas() -> int:
	return TODOS.keys().reduce(func(s, id): return s + ganadas(id).count(true), 0)


static func pintar(l: Array) -> String:
	return "".join(l.map(func(x): return "[color=#%s]★[/color]" % (Interfaz.DORADO if x else Color("5c4c3c")).to_html(false)))


## Las tres, cada una con lo que pide.
static func lista(id: String, l: Array) -> String:
	var t: Array = ["Ganá la pelea"] + TODOS[id].extras.map(func(x): return x.t)
	return "\n".join(range(3).map(func(i): return "%s  %s" % [pintar([l[i]]), t[i] if l[i] else Interfaz._pintar(t[i], Interfaz.APAGADO)]))


# --- La pantalla ---

func _init(ui_: Interfaz, cual_ := "") -> void:
	ui = ui_
	if cual_:
		cual = cual_
	add_theme_constant_override("separation", 34)
	armar()


func armar() -> void:
	for x in get_children():
		remove_child(x)
		x.queue_free()
	var izq := ui._columna(8)
	izq.custom_minimum_size.x = 400
	add_child(izq)
	for id: String in TODOS:
		var d: Dictionary = TODOS[id]
		var b := Button.new()
		b.name = "D_" + id
		b.toggle_mode = true
		b.button_pressed = id == cual
		b.custom_minimum_size = Vector2(400, 84)
		b.pressed.connect(func():
			ui.sonar.emit("clic")
			cual = id
			armar.call_deferred())
		izq.add_child(b)
		var t := _rico(b, "[b]%s[/b]   %s\n[color=#%s]%s[/color]" % [d.nombre, pintar(ganadas(id)), Interfaz.APAGADO.to_html(false), d.fecha], 370)
		t.position = Vector2(18, 12)
	_rico(izq, "[center]%d de %d estrellas[/center]" % [cuantas(), TODOS.size() * 3], 400)
	var d: Dictionary = TODOS[cual]
	var der := ui._columna(12)
	der.custom_minimum_size.x = 1000
	add_child(der)
	var foto := TextureRect.new()
	foto.texture = load(FOTOS % cual)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size = Vector2(1000, 360)
	der.add_child(foto)
	_rico(der, "[b]%s[/b] contra %s. %s." % [d.mandan, d.rival, d.lugar], 1000)
	_rico(der, d.antes, 1000)
	_rico(der, "%s  %s" % [Interfaz._pintar("Qué hay que hacer.", Interfaz.DORADO), d.meta], 1000)
	_rico(der, lista(cual, ganadas(cual)), 1000)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 24)
	der.add_child(pie)
	pie.add_child(ui.segmentos(NIVELES, NIVELES.map(func(x): return x[0]).find(nivel), 130, func(i: int): nivel = NIVELES[i][0]))
	var aire := Control.new()
	aire.size_flags_horizontal = SIZE_EXPAND_FILL
	pie.add_child(aire)
	var b := Button.new()
	b.name = "Pelear"
	b.text = "A pelear"
	b.custom_minimum_size = Vector2(260, 60)
	b.pressed.connect(func(): pelear.emit(cual))
	pie.add_child(b)


func _rico(donde: Control, t: String, ancho: int) -> RichTextLabel:
	var r := ui._rico(ancho)
	for k in ["normal", "bold", "italics"]:
		r.add_theme_font_size_override(k + "_font_size", 22)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.text = t
	donde.add_child(r)
	return r
