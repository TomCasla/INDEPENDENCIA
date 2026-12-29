extends RefCounted
## Reglas de la pelea, sin nada de dibujo. Las usan el juego y el rival cuando imagina jugadas.
## Los valores para ajustar jugando están todos acá arriba.

const TIPOS := {
	"I": {nombre = "Infantería", hombres = 30, tiro = 0, choque = 5, defensa = 5, alcance = 0, pasos = 2},
	"F": {nombre = "Fusileros", hombres = 24, tiro = 4, choque = 3, defensa = 3, alcance = 4, pasos = 2},
	"C": {nombre = "Caballería", hombres = 20, tiro = 0, choque = 8, defensa = 4, alcance = 0, pasos = 3},
	"A": {nombre = "Cañones", hombres = 12, tiro = 8, choque = 1, defensa = 2, alcance = 6, pasos = 1},
	"G": {nombre = "General", hombres = 24, tiro = 0, choque = 6, defensa = 6, alcance = 0, pasos = 2},
}
## Cómo se llama cada ficha cuando el rival son bandidos.
const BANDIDOS := {"I": "bandidos de a pie", "F": "bandidos con armas", "C": "bandidos a caballo"}
## Bajas = hombres que pelean × (puntos de ataque / puntos de defensa) × factor.
const FACTOR_TIRO := 0.27
const FACTOR_CHOQUE := 0.4
## El atacado contesta a la vez, un poco más flojo en el choque y mucho más en el fuego.
const RESPUESTA_CHOQUE := 0.9
const RESPUESTA_TIRO := 0.35
## Contra una unidad más chica no entran todos a pelear: como mucho, tantas veces los hombres de la otra.
const FRENTE := 1.5
## Lo que queda de la respuesta por cada ataque que ya recibió en el mismo turno.
const RESPUESTA_SEGUIDA := 0.5
## Bonificadores, en puntos. Se suman al ataque o a la defensa de cada ficha.
const B_MORAL := [-1, 0, 2]
const B_GENERAL := 1
const B_LOMA := 1
const B_FIRME := 1
const B_COSTADO := 1
const B_ESPALDA := 5
const B_BOSQUE_TIRO := 3
const B_BOSQUE_CHOQUE := 1
const B_BOSQUE_CABALLERIA := -5
## Asaltos: lo que suma el que defiende la ciudad y lo que tapan las casas y las barricadas.
const B_CASA_TIRO := 5
const B_CASA_CHOQUE := 1
const B_BARRICADA := 4
## Pircas (paredes bajas de piedra) y vados: lo que suman o restan a la defensa del que está ahí.
const B_PIRCA_TIRO := 2
const B_PIRCA_CHOQUE := 1
const B_VADO := -1
## Formaciones: quién las puede usar y cómo se dice. La línea avanza una casilla por turno; el cuadro no se
## mueve ni carga, y no tiene costado ni espalda. Cambiar cuesta un movimiento.
const FORMAS := {
	"linea": {nombre = "Línea", dicho = "en línea", tipos = ["F"]},
	"columna": {nombre = "Columna", dicho = "en columna", tipos = ["I"]},
	"cuadro": {nombre = "Cuadro", dicho = "en cuadro", tipos = ["I", "F"]},
}
const B_LINEA := 2  # al tirar
const B_COLUMNA := 2  # al cargar
const B_CUADRO := 4  # defensa contra la caballería
const B_APINADOS := -1  # defensa del cuadro y la columna contra los tiros
const SIN_FORMAR := ["B", "S", "H", "T"]  # ahí no se puede formar, y al entrar se deshace
const GOLPES_CASA := 2  # cañonazos que aguanta una casa
const ASALTO := 15  # rondas que tiene el atacante para tomar la ciudad
const HUYE := 0.25
const AZAR := 0.3
const RADIO_GENERAL := 2
## Hombres que entran en una unidad.
const UNIDAD_MAX := 50
const BATERIA_MAX := 20
## Habilidades del general (ver habilidades.gd): una orden por turno y cada una una sola vez por batalla.
const Habilidades := preload("res://scripts/habilidades.gd")
const Categorias := preload("res://scripts/categorias.gd")
const B_ORDEN := 2  # puntos de ¡Al ataque!
const RADIO_ARENGA := 3

## Lo que le suman a una unidad su sargento y su bandera, y al rival lo que aprendió de vos (ver leales.gd, banderas.gd y jefes.gd).
const B_DON := 1
const HUYE_MENOS := .05
const DONES := {
	"tirador": "Buen tirador, al tirar", "bravo": "Sargento bravo, al cargar", "porfiado": "Sargento porfiado, sin moverse",
	"bandera_golpe": "Su bandera, al atacar", "bandera_firme": "Su bandera, sin moverse",
	"contra_C": "Te conoce, contra la caballería", "contra_F": "Te conoce, contra los tiros", "contra_I": "Te conoce, contra la infantería",
}

## Lo que hay en el campo y se puede usar una sola vez, contra cualquiera de los dos lados. Lo pone en marcha una unidad pegada,
## que gasta su ataque; pasa recién cuando a ese bando le vuelve a tocar, así que se ve venir. pierden: parte de los hombres.
const VIVOS := {
	"pasto": {nombre = "Pasto seco", hacer = "Prender el pasto", pierden = .22, moral = 1},
	"tropilla": {nombre = "Tropilla", hacer = "Soltar la tropilla", pierden = .25, moral = 1},
	"piedras": {nombre = "Piedras flojas", hacer = "Hacer rodar las piedras", pierden = .3, moral = 1},
	"puente": {nombre = "El puente", hacer = "Cortar el puente", pierden = .4, moral = 2},
}
const VIENTO := Vector2i(1, 0)  # hacia dónde corre el fuego: el mismo lado hacia el que flamean las banderas
const CORRE := 6  # casillas que corre la tropilla

## Los tableros. B bosque, L loma, R roca, W agua, V vado, U puente, P pirca, H casa. El lado realista
## es el patriota dado vuelta.
## El valle es el de la batalla grande.
const VALLE := [
	"............",
	"............",
	"..BB....R...",
	"..B....LL...",
	".......L..B.",
	".R.B....B.R.",
	".B..L.......",
	"...LL....B..",
	"...R....BB..",
	"............",
	"............",
]
## El de la batalla guiada de Cómo jugar: abierto, con una loma del lado patriota.
const GUIADA := [
	"........",
	"........",
	".B....R.",
	"........",
	"..LL....",
	"B.......",
	"........",
]
## Los de las escaramuzas, de 8 x 7, según el terreno. Se escriben la segunda, la tercera y la cuarta
## fila; la primera va vacía y la otra mitad sale de dar vuelta esta. La cuarta tiene que ser capicúa.
const ESCARAMUZAS := {
	"lomas": [
		["........", ".B..LL..", "R......R"],
		["........", "LL....R.", "...LL..."],
		["B.......", "..R..LL.", ".L....L."],
		["........", ".LLL..B.", "R..BB..R"],
	],
	"quebrada": [
		["........", "..LR....", "...BB..."],
		[".B......", ".....LL.", "..R..R.."],
		["B......B", "...R..L.", ".L....L."],
		["........", ".B..R...", "B..LL..B"],
	],
	"monte": [
		[".....B..", "BB..B..B", "..B..B.."],
		["B......B", ".B.BB..B", "B......B"],
		["........", "BBB..BB.", ".B.BB.B."],
		["..B.....", "B...BB.B", "BB....BB"],
	],
	"llano": [
		["........", "..B.....", "R......R"],
		["........", ".....BB.", "B......B"],
		["........", ".L....B.", "...RR..."],
		["........", "B..R....", ".B.LL.B."],
	],
}
## Los de las peleas grandes de la campaña, de 12 x 11. Se escriben de la tercera a la sexta fila.
const BATALLAS := {
	"lomas": [
		[".B..LL......", "....L....BB.", "...........L", "R....LL....R"],
		["..LL....B...", ".......R.LL.", "B..R........", "....B..B...."],
	],
	"quebrada": [
		[".........L..", "...B........", "B.....R.L...", "...L....L..."],
		[".....L....B.", "........B...", "....L.......", "B....RR....B"],
	],
	"monte": [
		["B..B....BB..", ".BB...B...B.", "B....BB..B..", "..BB....BB.."],
		["...BB....B..", "BB....B..BB.", ".B..R.....B.", "B...BLLB...B"],
	],
	"llano": [
		["............", "..BB....L...", "........LL..", "R..........R"],
		["....B.......", ".L.......BB.", "..R.........", ".....BB....."],
	],
}
## Los escenarios con nombre. Se escriben desde la primera fila hasta la del medio, que tiene que ser capicúa;
## el resto sale de dar vuelta eso. En la primera y la segunda se ubica la tropa: sin rocas, agua ni casas.
## cerros: las R no son piedras sueltas sino las laderas de los cerros, que siguen afuera del tablero.
## terrenos: en cuáles puede tocar; el paisaje toma el color del terreno, salvo que tenga uno propio.
const ESCENARIOS := {
	"vado": {nombre = "El vado", medida = "mediano", terrenos = ["lomas", "quebrada", "monte", "llano"],
		nota = "El agua no se cruza, pero no tapa los disparos. En los vados se frena y se defiende peor.",
		filas = ["..........", "..........", "....B..L..", "WVVW.....B", "...WWWW..."]},
	"posta": {nombre = "La posta", medida = "mediano", terrenos = ["lomas", "monte", "llano"],
		nota = "A las azoteas suben la infantería, los fusileros y el general a pie. Las pircas del corral frenan y cubren de los disparos.",
		filas = ["..........", "..........", "L.B....PP.", "........P.", "...H..H..."]},
	"salina": {nombre = "La salina", medida = "mediano", terrenos = ["quebrada", "llano"], paisaje = "salina",
		nota = "Todo a la vista y casi sin reparo: campo para caballería y cañones.",
		filas = ["..........", "..........", "..........", "..L....R..", ".........."]},
	"banado": {nombre = "El bañado", medida = "mediano", terrenos = ["monte", "llano"], paisaje = "bañado",
		nota = "Las lagunas no se cruzan, pero no tapan los disparos. En la parte baja se frena y se defiende peor.",
		filas = ["..........", "..........", ".WW....B..", "..W..W...B", "B...VV...B"]},
	"desfiladero": {nombre = "El desfiladero", medida = "mediano", terrenos = ["lomas", "quebrada"], cerros = true,
		nota = "Un solo paso, al fondo de un cañón, con una loma en el medio.",
		filas = ["..........", "B........B", "RR.....BRR", "RRR....RRR", "RR..LL..RR"]},
	"puente": {nombre = "El puente", medida = "enorme", terrenos = ["lomas", "quebrada", "monte", "llano"],
		nota = "El río se cruza por el puente o por los vados, donde se frena y se defiende peor.",
		filas = ["..............", "..............", "BB........L...", ".........LL...", "........B.....", "WWVVWW...B....", ".....WUUW....."]},
	"lomadas": {nombre = "Las dos lomadas", medida = "enorme", terrenos = ["lomas", "quebrada", "llano"],
		nota = "Cada lado tiene su altura, y la del medio es de quien llegue primero.",
		filas = ["..............", "..............", "..LLL.........", ".LLLL.....B...", "..LL.....BB...", "R.......L.....", "R....LLLL....R"]},
	"hacienda": {nombre = "La hacienda", medida = "enorme", terrenos = ["lomas", "monte", "llano"],
		nota = "A las azoteas suben la infantería, los fusileros y el general a pie. Las pircas frenan y cubren de los disparos.",
		filas = ["..............", "..............", ".BB......PPP..", ".B.......P.P..", "....PP...P....", "..........B...", "....H.HH.H...."]},
	"monte": {nombre = "El monte cerrado", medida = "enorme", terrenos = ["monte"],
		nota = "Entre los árboles se frena y casi no se ve al enemigo. Los claros son los caminos.",
		filas = ["..............", "..............", "BB..BBB...BB.B", "B..BB..B....BB", "..B...BB.B..B.", "BB..W..B..BB..", "B..BB....BB..B"]},
	"abra": {nombre = "El abra", medida = "enorme", terrenos = ["quebrada"], cerros = true,
		nota = "Dos pasos entre los cerros: se puede forzar uno o rodear por el otro.",
		filas = ["..............", "B............B", "RR...L.....RRR", "RRR....B....RR", "RR..RR....L.RR", "R..RRR.B....RR", "R..L..RR..L..R"]},
}
## Ancho y alto de cada medida.
const MEDIDAS := {"chico": Vector2i(8, 7), "mediano": Vector2i(10, 9), "grande": Vector2i(12, 11), "enorme": Vector2i(14, 13)}
## Desde cuántas unidades, sumando los dos lados, toca cada medida; y desde cuántos hombres en total.
const DESDE_UNIDADES := {"enorme": 13, "grande": 10, "mediano": 7}
const DESDE_HOMBRES := {"enorme": 320, "grande": 180, "mediano": 100}
## Las ciudades, de 12 x 11, con el lado defendido arriba. H casa, T campanario, E entrada; 1, 2 y 3 son los
## lugares de las barricadas, según cuántas líneas haya levantadas. Las R de la ciudad son terrenos cercados. La ciudad son las primeras cinco filas.
const CIUDADES := {
	"quebrada": ["RR.E....E.RR", "R..H.T..H..R", "R.H..H.H...R", "R1.2H..H2.1R", "R..3.H..3..R", "............", ".....L.....R", "....LL..B...", "............"],
	"monte": ["..E......E..", ".H..HT.H..H.", "..H......H..", "1.2.H..H.2.1", "..H..33..H..", "............", ".BB...B..BB.", "B...B...BB..", "..B......B.."],
	"valle": ["...E....E...", ".H..T.H...H.", ".H.H....H.H.", "..1.2HH2.1..", "H..3....3..H", "............", "..LL......B.", ".L....B.LL..", "............"],
	"ciudad": ["..E......E..", ".H..HT.H..H.", "H.H......H.H", "H.1.HH.H.1.H", "3.H.2..2.H.3", "............", "....B...L...", ".LL....LL...", "......B....."],
	"capital": ["R.E......E.R", "R..HT.H.H..R", "H.H......H.H", "1.2.HHH..2.1", "H..3.H.3H..H", "............", "..R..L......", ".L..LL..L...", "............"],
}
## Cómo se ve el terreno alrededor de cada una.
const PAISAJE_CIUDAD := {"quebrada": "quebrada", "monte": "monte", "valle": "lomas", "ciudad": "lomas", "capital": "quebrada"}
const FILAS_CIUDAD := 5
const BARRICADAS_MAX := 3
static var MAPA: Array = VALLE
static var ANCHO := 12
static var ALTO := 11
static var TERRENO := "valle"  # solo cambia cómo se ve
static var CASAS := false  # si hay casas, para no buscarlas cuando no
static var RODEOS := false  # si hay que buscar el paso para llegar: el rival cuenta los pasos y no la distancia
static var CERROS := false  # las R son laderas
static var ESCENARIO := ""  # cuál de los que tienen nombre, para vestirlo
static var ESCENA := false  # es el campo liso de una cinemática
static var PLAZA := false  # y entero de tierra pisada, como la plaza de una ciudad
static var CIUDAD := ""  # el tablero de CIUDADES que se está jugando y qué lugar es, para saber cómo se ve
static var LUGAR := ""
static var DEFIENDE := -1  # qué bando defiende la ciudad; -1 si no es un asalto
static var PLUS := 1  # puntos de defensa que da estar en la ciudad
static var METAS: Array = []  # casillas que, si las pisa el jugador, dan por ganada la pelea (ver desafios.gd)
static var LIMITE := 0  # rondas que tiene el jugador para ganar; 0 es sin límite
static var _golpes := {}  # casilla -> cañonazos que recibió esa casa
static var _campos: Array = []  # por cada entrada, [casilla, {casilla: pasos}]
static var _campos_de: Array = []


## Elige el campo de la próxima pelea. Hay que llamarlas antes de armar el escenario.
static func usar_valle() -> void:
	_usar(VALLE, "valle")


static func usar_escaramuza(terreno_: String, cual: int, espejo := false) -> void:
	var t: Array = ESCARAMUZAS[terreno_][cual]
	var m := ["........", t[0], t[1], t[2], t[1].reverse(), t[0].reverse(), "........"]
	_usar(m.map(func(f: String): return f.reverse()) if espejo else m, terreno_)


## Qué medida de campo le toca a una pelea, según las unidades y los hombres de los dos lados.
static func medida(unidades: int, hombres: int) -> String:
	for m: String in DESDE_UNIDADES:
		if unidades >= DESDE_UNIDADES[m] or hombres >= DESDE_HOMBRES[m]:
			return m
	return "chico"


## Los campos de un terreno y una medida: cada uno es {terreno, medida, cual} o {terreno, escenario}.
static func campos(terreno_: String, medida_: String) -> Array:
	var r := []
	var sueltos: Dictionary = {"chico": ESCARAMUZAS, "grande": BATALLAS}.get(medida_, {})
	for i in sueltos.get(terreno_, []).size():
		r.append({terreno = terreno_, medida = medida_, cual = i})
	for k: String in ESCENARIOS:
		if ESCENARIOS[k].medida == medida_ and terreno_ in ESCENARIOS[k].terrenos:
			r.append({terreno = terreno_, escenario = k})
	return r


## campo: uno de campos(), con espejo.
## Con plaza, es el terreno liso para una cinemática: {plaza, terreno, largo}.
## Con ciudad, es un asalto: {ciudad, defiende, barricadas, plus, espejo}.
## Con mapa, sus filas van enteras: {mapa, terreno}. metas y limite, para los desafíos.
static func usar_campo(c: Dictionary) -> void:
	_elegir_campo(c)
	METAS = c.get("metas", [])
	LIMITE = c.get("limite", ASALTO if DEFIENDE == 1 else 0)


static func _elegir_campo(c: Dictionary) -> void:
	if c.has("mapa"):
		_usar(c.mapa, c.terreno)
		return
	if c.has("valle"):
		usar_valle()
		return
	if c.has("plaza"):
		var m := []
		m.resize(c.largo)
		m.fill("..............")
		_usar(m, c.terreno)
		PLAZA = c.plaza
		ESCENA = true
		return
	if c.has("guiada"):
		_usar(GUIADA, "lomas")
		return
	if c.has("ciudad"):
		var f: Array = CIUDADES[c.ciudad].map(func(t: String):
			for k in range(1, BARRICADAS_MAX + 1):
				t = t.replace(str(k), "X" if k <= c.barricadas else ".")
			return t.reverse() if c.espejo else t)
		f.append_array(["............", "............"])
		if c.defiende == 0:
			f.reverse()
		_usar(f, PAISAJE_CIUDAD[c.ciudad])
		DEFIENDE = c.defiende
		CIUDAD = c.ciudad
		LUGAR = c.get("lugar", "")
		PLUS = c.plus
		return
	if c.has("escenario"):
		var x: Dictionary = ESCENARIOS[c.escenario]
		var filas: Array = x.filas.duplicate()
		for i in range(x.filas.size() - 2, -1, -1):
			filas.append(x.filas[i].reverse())
		_usar(filas.map(func(f: String): return f.reverse()) if c.espejo else filas, x.get("paisaje", c.terreno))
		RODEOS = true
		CERROS = x.get("cerros", false)
		ESCENARIO = c.escenario
		return
	if c.medida == "chico":
		usar_escaramuza(c.terreno, c.cual, c.espejo)
		return
	var t: Array = BATALLAS[c.terreno][c.cual]
	var nada := "............"
	var m := [nada, nada, t[0], t[1], t[2], t[3], t[2].reverse(), t[1].reverse(), t[0].reverse(), nada, nada]
	_usar(m.map(func(f: String): return f.reverse()) if c.espejo else m, c.terreno)


static func _usar(m: Array, terreno_: String) -> void:
	MAPA = m
	TERRENO = terreno_
	ALTO = m.size()
	ANCHO = m[0].length()
	DEFIENDE = -1
	METAS = []
	LIMITE = 0
	CIUDAD = ""
	LUGAR = ""
	PLAZA = false
	ESCENA = false
	CERROS = false
	ESCENARIO = ""
	_golpes = {}
	_recorridos = {}
	CASAS = m.any(func(f: String): return "H" in f or "T" in f)
	RODEOS = false


static var _recorridos := {}  # casilla -> {casilla: pasos}


## Pasos entre dos casillas rodeando el agua y las rocas, sin contar a las tropas. En los campos sin nombre, la distancia de siempre.
static func recorrido(a: Vector2i, b: Vector2i) -> int:
	if not RODEOS:
		return distancia(a, b)
	if not _recorridos.has(b):
		var d := {b: 0}
		var cola: Array[Vector2i] = [b]
		var i := 0
		while i < cola.size():
			var c := cola[i]
			i += 1
			for p: Vector2i in DIR:
				var q := c + p
				if adentro(q) and not d.has(q) and not MAPA[q.y][q.x] in ["W", "R"]:
					d[q] = d[c] + 1
					cola.append(q)
		_recorridos[b] = d
	return _recorridos[b].get(a, 99)


# --- Ciudades ---

static func en_ciudad(c: Vector2i) -> bool:
	return PLAZA or DEFIENDE >= 0 and (c.y < FILAS_CIUDAD if DEFIENDE == 1 else c.y >= ALTO - FILAS_CIUDAD)


static func es_casa(c: Vector2i) -> bool:
	return MAPA[c.y][c.x] in ["H", "T"]


static func barricadas() -> int:
	var n := 0
	for f: String in MAPA:
		n += f.count("X")
	return n


static func _cambiar(c: Vector2i, por: String) -> void:
	MAPA = MAPA.duplicate()
	var f: String = MAPA[c.y]
	MAPA[c.y] = f.substr(0, c.x) + por + f.substr(c.x + 1)


## Por cada entrada, cuántos pasos hay desde cada casilla. Una barricada cuesta lo que se tarda en desarmarla.
static func entradas() -> Array:
	if is_same(_campos_de, MAPA):
		return _campos
	_campos_de = MAPA
	_campos = []
	for y in ALTO:
		for x in ANCHO:
			if MAPA[y][x] != "E":
				continue
			var d := {Vector2i(x, y): 0}
			var cola: Array[Vector2i] = [Vector2i(x, y)]
			while cola:
				var c: Vector2i = cola.pop_front()
				for p: Vector2i in PASOS:
					var q := c + p
					if not adentro(q) or MAPA[q.y][q.x] in ["R", "H", "T"]:
						continue
					if p.x != 0 and p.y != 0 and _tapada(Vector2i(q.x, c.y), {}) and _tapada(Vector2i(c.x, q.y), {}):
						continue
					var n: int = d[c] + {"X": 4, "B": 2, "S": 2}.get(MAPA[q.y][q.x], 1)
					if n < d.get(q, 999):
						d[q] = n
						cola.append(q)
			_campos.append([Vector2i(x, y), d])
	return _campos


## Pasos hasta la entrada más cercana que no esté tapada por el que defiende.
func pasos_a_entrada(c: Vector2i) -> int:
	var m := 30
	for x: Array in entradas():
		var o := en(x[0])
		m = mini(m, x[1].get(c, 30) + (6 if o and o.bando == DEFIENDE else 0))
	return m


## Norte, este, sur, oeste.
const DIR := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Para mover valen también las diagonales, y cada una cuesta un movimiento.
const PASOS := [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
	Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1),
]


class Ficha:
	var id := 0
	var tipo := ""
	var nombre := ""  # el del regimiento, si tiene
	var bando := 0
	var pos := Vector2i.ZERO
	var mira := 0
	var hombres := 0
	var inicial := 0
	var tiro := 0
	var choque := 0
	var defensa := 0
	var alcance := 0
	var pasos := 0
	var moral := 1
	# Lo que ya hizo en este turno
	var movidos := 0
	var frenada := false
	var ataco := false
	var cambios := 0  # veces que cambió de formación
	var recibidos := 0  # ataques que le hicieron en el turno que corre, de cualquier bando
	var forma := ""  # la formación, o "" si es la normal
	var huye := HUYE  # con qué parte de sus hombres huye
	var cat := Categorias.ENLISTADOS  # ver categorias.gd
	var montado := false  # el general con su séquito a caballo
	var partes := {}  # si se le unieron otras: id -> hombres de cada una
	var dones: Array = []  # ver DONES; además baqueano, sereno, cebador y bandera_temple
	var sargento := ""  # cómo se llama
	var cintas := 0  # las de su bandera
	var trofeo := false  # es del rey y lleva una bandera tuya
	var amigo := -1  # el id de la unidad de un sargento amigo: juntas se defienden mejor

	func copia() -> Ficha:
		var n := Ficha.new()
		n.id = id; n.tipo = tipo; n.nombre = nombre; n.bando = bando; n.pos = pos; n.mira = mira
		n.hombres = hombres; n.inicial = inicial; n.tiro = tiro; n.choque = choque
		n.defensa = defensa; n.alcance = alcance; n.pasos = pasos; n.moral = moral
		n.movidos = movidos; n.frenada = frenada; n.ataco = ataco; n.recibidos = recibidos; n.huye = huye
		n.forma = forma; n.cambios = cambios; n.cat = cat; n.montado = montado
		n.dones = dones; n.amigo = amigo
		return n


var fichas: Array[Ficha] = []
var medio_turno := 0
var escaramuza := false
var _iniciales: Array[int] = [0, 0]
var aguante := 0  # rondas que tiene que resistir el jugador para ganar; 0 es una pelea común
var imaginada := false  # una copia del rival para pensar: no derrumba nada de verdad
## Qué formaciones tiene cada bando. Los bandidos no usan ninguna.
var formas := [["linea", "columna", "cuadro"], ["linea", "columna", "cuadro"]]
var habilidades: Array = []  # las del general del jugador
var dadas: Array = []  # las órdenes que ya dio en esta batalla
var orden := ""  # la que vale ahora
var dio_orden := false  # en este turno
var unidas := {}  # id de la que se unió -> la ficha donde está ahora
var vivos: Array[Dictionary] = []  # {clase, de, va, por, estado}: casillas donde está, a cuáles les pega, quién lo usó, y listo, viene o usado
var sucesos: Array[Dictionary] = []  # lo que pasó al empezar este turno, para mostrarlo: {cual, golpes = [{ficha, caidos, huye}]}
var cansados := false  # la tropa del jugador empieza con la moral baja y el general no la levanta


static func terreno(c: Vector2i) -> String:
	return MAPA[c.y][c.x]


static func adentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ANCHO and c.y < ALTO


static func distancia(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## Movimientos que hacen falta para chocar con alguien, contando el del choque, sin estorbos.
static func pasos_para_chocar(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Casillas vecinas, también en diagonal: desde ahí se choca y no se puede disparar.
static func pegadas(a: Vector2i, b: Vector2i) -> bool:
	return pasos_para_chocar(a, b) == 1


static func rumbo(desde: Vector2i, hacia: Vector2i) -> int:
	var d := hacia - desde
	if absi(d.y) >= absi(d.x):
		return 2 if d.y > 0 else 0
	return 1 if d.x > 0 else 3


func copia() -> RefCounted:
	var n: RefCounted = get_script().new()
	n.medio_turno = medio_turno
	n.escaramuza = escaramuza
	n.imaginada = true
	n.cansados = cansados
	n.formas = formas
	n.aguante = aguante
	n.habilidades = habilidades
	n.dadas = dadas.duplicate()
	n.orden = orden
	n.dio_orden = dio_orden
	n._iniciales = _iniciales.duplicate()
	n.vivos.assign(vivos.map(func(v): return v.duplicate()))
	for f in fichas:
		n.fichas.append(f.copia())
	return n


func agregar(tipo: String, bando: int, pos: Vector2i, hombres := 0, cat := Categorias.ENLISTADOS) -> Ficha:
	var t: Dictionary = TIPOS[tipo]
	var f := Ficha.new()
	f.id = fichas.size(); f.tipo = tipo; f.bando = bando; f.pos = pos
	f.mira = 0 if bando == 0 else 2
	f.hombres = hombres if hombres else int(t.hombres); f.inicial = f.hombres; f.tiro = t.tiro; f.choque = t.choque
	f.defensa = t.defensa; f.alcance = t.alcance; f.pasos = t.pasos
	_calificar(f, cat)
	fichas.append(f)
	_iniciales[bando] += f.hombres
	return f


## Los puntos que da la categoría. En los cañones solo cambia la puntería.
static func _calificar(f: Ficha, cat: int) -> void:
	var t: Dictionary = TIPOS[f.tipo]
	var p: int = Categorias.TODAS[cat].puntos
	f.cat = cat
	f.huye = Categorias.TODAS[cat].huye - HUYE_MENOS * f.dones.count("sereno") - HUYE_MENOS * f.dones.count("bandera_temple")
	f.tiro = t.tiro + p if t.tiro else 0
	if f.tipo != "A":
		f.choque = t.choque + p
		f.defensa = t.defensa + p


## El general sube a caballo con su escolta.
static func montar(f: Ficha) -> void:
	f.montado = true
	f.choque = Habilidades.MONTADO.choque + Categorias.TODAS[f.cat].puntos
	f.pasos = Habilidades.MONTADO.pasos


static func a_caballo(f: Ficha) -> bool:
	return f.tipo == "C" or f.montado


## Pone las fichas de una pelea de la campaña (ver Campania.preparar_pelea). Las propias van primero.
func armar(p: Dictionary) -> void:
	escaramuza = true
	cansados = p.cansados
	aguante = p.get("aguante", 0)
	habilidades = p.get("habilidades", [])
	var emboscada: bool = p.get("emboscada", false)
	for bando in 2:
		var l: Array = p.propias if bando == 0 else p.rivales
		var lugares: Array[Vector2i] = []
		if emboscada and bando == 0:
			lugares = _en_fila(l.size())
		elif DEFIENDE == bando:
			lugares = _en_la_ciudad(l.map(func(f): return f.tipo))
		for i in l.size():
			# Del medio hacia afuera: 4, 3, 5, 2, 6. En la emboscada, la mitad de los rivales viene de cada lado
			var k: int = i / 2 if emboscada else i % ANCHO
			var atras := 1 if i >= ANCHO and not emboscada else 0  # los que no entran en la fila van detrás
			var x: int = ANCHO / 2 + (k + 1) / 2 * (-1 if k % 2 else 1)
			var abajo: bool = bando == 0 or (emboscada and i % 2 == 1)
			var c := Vector2i(x if abajo else ANCHO - 1 - x, ALTO - 2 + atras if abajo else 1 - atras)
			var f := agregar(l[i].tipo, bando, lugares[i] if lugares else c, l[i].hombres, l[i].get("cat", Categorias.ENLISTADOS))
			f.nombre = l[i].get("nombre", "")
			if l[i].has("dones"):
				f.dones = l[i].dones
				_calificar(f, f.cat)
			f.amigo = l[i].get("camarada", -1)
			f.sargento = l[i].sargento if l[i].get("sargento") is String else ""
			f.cintas = l[i].get("cintas", 0)
			f.trofeo = l[i].get("trofeo", false)
			f.mira = l[i].get("mira", f.mira)
			f.pos = l[i].get("pos", f.pos)
			if bando == 1:
				if p.has("huye"):
					f.huye = p.huye
				f.moral = p.get("moral", 1)
				if p.get("descuidados", false):
					f.mira = i % 4
				elif abajo:
					f.mira = 0
			else:
				f.moral = clampi(1 + p.get("animo", 0), 0, 2)
				if cansados:
					f.moral = 0
				if "cebador" in f.dones:
					f.moral = maxi(1, f.moral)
				if "sequito" in habilidades and f.tipo == "G":
					montar(f)
				if emboscada:
					f.mira = 1  # iban en marcha: los atacan de costado
	if p.get("campo", {}).has("vivos"):
		_sembrar(p.campo.vivos, p.campo.get("clima", "sol"))


# --- Lo que hay en el campo ---

## Pone una o dos cosas que se pueden usar, según el campo. Siempre las mismas para la misma semilla.
func _sembrar(semilla: int, clima: String) -> void:
	if DEFIENDE >= 0 or ESCENA:
		return
	var q := RandomNumberGenerator.new()
	q.seed = semilla
	var bolsa := ["tropilla", "piedras"]
	if clima == "sol" and not TERRENO in ["salina", "quebrada"]:
		bolsa.append_array(["pasto", "pasto"])
	if ESCENARIO == "puente":
		_sumar_vivo("puente", q)
	var intentos := 0
	while vivos.size() < (2 if ANCHO >= 12 else 1) and intentos < 12:
		intentos += 1
		var cual: String = bolsa[q.randi() % bolsa.size()]
		if not vivos.any(func(v): return v.clase == cual):
			_sumar_vivo(cual, q)


func _sumar_vivo(cual: String, q: RandomNumberGenerator) -> void:
	var libres: Array[Vector2i] = []
	var piedras: Array[Vector2i] = []
	var puente: Array[Vector2i] = []
	for y in range(2, ALTO - 2):
		for x in ANCHO:
			var c := Vector2i(x, y)
			match MAPA[y][x]:
				".": libres.append(c)
				"R": piedras.append(c)
				"U": puente.append(c)
	libres = libres.filter(func(c): return en(c) == null and not vivos.any(func(v): return c in v.de or c in v.va))
	var v := {clase = cual, de = [], va = [], por = -1, estado = "listo"}
	match cual:
		"puente":
			v.de = puente
			v.va = puente.duplicate()
		"pasto":
			# Un manchón, y lo que corre el fuego a favor del viento
			var l := libres.filter(func(c): return c.x >= 1 and c.x < ANCHO - 3)
			if l.is_empty():
				return
			var m: Vector2i = l[q.randi() % l.size()]
			for d: Vector2i in [Vector2i.ZERO, Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(1, -1)]:
				if m + d in libres:
					v.de.append(m + d)
			v.va = v.de.duplicate()
			for k in 2:
				for c: Vector2i in v.va.duplicate():
					var n: Vector2i = c + VIENTO
					if adentro(n) and MAPA[n.y][n.x] in [".", "B", "L"] and not n in v.va:
						v.va.append(n)
			if v.de.size() < 3:
				return
		"tropilla":
			var l := libres.filter(func(c): return c.x > 0 and c.x < ANCHO - 1 and DIR.all(func(d): return puede_pisar("C", c + d)))
			if l.is_empty():
				return
			v.de = [l[q.randi() % l.size()]]
		"piedras":
			var l := []
			for c in piedras:
				for d: Vector2i in DIR:
					var baja: Array[Vector2i] = _corre(c, d, 3)
					if baja.size() == 3:
						l.append([c, baja])
			if l.is_empty():
				return
			var x: Array = l[q.randi() % l.size()]
			v.de = [x[0]]
			v.va = x[1]
	vivos.append(v)


## Las casillas por las que sigue algo que corre derecho desde c, hasta que algo lo para.
static func _corre(c: Vector2i, d: Vector2i, cuantas: int) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for k in range(1, cuantas + 1):
		var n := c + d * k
		if not adentro(n) or MAPA[n.y][n.x] in ["R", "H", "T", "X", "W", "P"]:
			break
		r.append(n)
	return r


## Si esa unidad, parada en desde, puede poner en marcha lo que hay. Los cañones no.
func puede_usar(f: Ficha, v: Dictionary, desde: Vector2i, movidos: int) -> bool:
	return v.estado == "listo" and f.tipo != "A" and not f.ataco and movidos < f.pasos and f.forma != "cuadro" and v.de.any(func(c): return pegadas(desde, c))


## Desde dónde le conviene hacerlo en este turno, o (-1, -1): donde está o, si puede, desde afuera de donde va a pegar.
func mejor_usar(f: Ficha, v: Dictionary, alc: Dictionary) -> Vector2i:
	if puede_usar(f, v, f.pos, f.movidos):
		return f.pos
	var mejor := Vector2i(-1, -1)
	var mejor_v := INF
	for c: Vector2i in alc:
		if puede_usar(f, v, c, alc[c][0]):
			var n: float = alc[c][0] + (10 if c in _pega(v, c) else 0)
			if n < mejor_v:
				mejor_v = n
				mejor = c
	return mejor


## A qué casillas les pega si se lo usa desde ahí: la tropilla dispara para el otro lado.
func _pega(v: Dictionary, desde: Vector2i) -> Array:
	return v.va if v.clase != "tropilla" else _corre(v.de[0], DIR[rumbo(desde, v.de[0])], CORRE)


func usar(f: Ficha, v: Dictionary) -> void:
	v.va = _pega(v, f.pos)
	v.por = f.bando
	v.estado = "viene"
	f.ataco = true
	f.mira = rumbo(f.pos, v.de[0]) if v.de[0] != f.pos else f.mira


## Si a esa casilla le va a pegar algo de lo que ya está en marcha.
func viene(c: Vector2i) -> Dictionary:
	for v in vivos:
		if v.estado == "viene" and c in v.va:
			return v
	return {}


## Al bando que lo puso en marcha le volvió a tocar: pasa ahora, y no distingue de quién es la tropa.
func _pasan(bando: int) -> void:
	sucesos.clear()
	for v in vivos:
		if v.estado != "viene" or v.por != bando:
			continue
		v.estado = "usado"
		var g := []
		for c: Vector2i in v.va:
			var f := en(c)
			if f == null:
				continue
			var n := redondear(f.hombres * VIVOS[v.clase].pierden, f.hombres)
			f.moral = maxi(0, f.moral - VIVOS[v.clase].moral)
			f.hombres -= n
			f.forma = ""
			var huye := huiria(f, f.hombres)
			if huye:
				fichas.erase(f)
			g.append({ficha = f, caidos = n, huye = huye})
		if v.clase == "puente" and not imaginada:
			for c: Vector2i in v.de:
				_cambiar(c, "W")
			_recorridos = {}
			for x: Dictionary in g:
				if not x.huye:
					_a_la_orilla(x.ficha)
		sucesos.append({cual = v, golpes = g})


## El que estaba en el puente sale por donde puede.
func _a_la_orilla(f: Ficha) -> void:
	var mejor := f.pos
	var mejor_v := 99
	for y in ALTO:
		for x in ANCHO:
			var c := Vector2i(x, y)
			var d := distancia(c, f.pos) * 2 + int((c.y > f.pos.y) != (f.bando == 0))
			if d < mejor_v and d > 1 and puede_pisar(f.tipo, c, f.montado) and en(c) == null:
				mejor_v = d
				mejor = c
	f.pos = mejor


## Las casillas libres más cercanas al medio, para los emboscados.
static func _en_fila(n: int) -> Array[Vector2i]:
	var m := Vector2i(ANCHO / 2, ALTO / 2)
	var r: Array[Vector2i] = []
	for y in ALTO:
		for x in ANCHO:
			if not MAPA[y][x] in ["R", "W", "H", "T"]:
				r.append(Vector2i(x, y))
	var lejos := func(c: Vector2i): return absi(c.y - m.y) * 100 + absi(c.x - m.x) * 2 + int(c.x > m.x)
	r.sort_custom(func(a, b): return lejos.call(a) < lejos.call(b))
	return r.slice(0, n)


## Dónde espera cada uno al defender: los fusileros en el campanario y las azoteas, los cañones y parte de la
## infantería adelante, el resto cerca de las entradas.
static func _en_la_ciudad(tipos: Array) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	var van := {}
	var puertas := []
	for x: Array in entradas():
		puertas.append(x[0].x)
	for t: String in tipos:
		var n: int = van.get(t, 0)
		van[t] = n + 1
		var meta := Vector2i(ANCHO / 2, 2)
		match t:
			"I": meta = Vector2i(puertas[n % 2], 1) if n < 2 else Vector2i(3 + 5 * (n % 2), 4)
			"A": meta = Vector2i(ANCHO / 2 + 2 * n, 4)
			"F": meta = Vector2i(ANCHO / 2 - 2 + 3 * n, 3)
			"C": meta = Vector2i(ANCHO / 2 + 2 - 3 * n, 1)
		var mejor := Vector2i(-1, -1)
		var mejor_v := INF
		for y in ALTO:
			for x in ANCHO:
				var c := Vector2i(x, y)
				if not en_ciudad(c) or not puede_pisar(t, c) or MAPA[y][x] == "E" or c in r:
					continue
				var fila := y if DEFIENDE == 1 else ALTO - 1 - y
				var v := absf(x - meta.x) + absf(fila - meta.y) * 2 + x * .01
				if t == "F":
					v -= 20 if MAPA[y][x] == "T" else (10 if es_casa(c) else 0)
				elif es_casa(c):
					v += 1000 if t == "G" else 20  # el general espera abajo: puede estar a caballo
				if v < mejor_v:
					mejor_v = v
					mejor = c
		r.append(mejor)
	return r


## A las azoteas suben la infantería, los fusileros y el general si va a pie. Nadie se para sobre una barricada.
static func puede_pisar(tipo: String, c: Vector2i, montado := false) -> bool:
	var t: String = MAPA[c.y][c.x]
	return not t in ["R", "X", "W"] and (tipo in ["I", "F"] or (tipo == "G" and not montado) or not t in ["H", "T"])


## Se terminaron las rondas y el jugador no pudo ganar.
func no_entro() -> bool:
	return LIMITE > 0 and medio_turno >= LIMITE * 2


## Terminó la última ronda que había que resistir.
func aguanto() -> bool:
	return aguante > 0 and medio_turno >= aguante * 2 and cantidad(0) > 0


func en(c: Vector2i) -> Ficha:
	for f in fichas:
		if f.pos == c:
			return f
	return null


func hombres_de(bando: int) -> int:
	var n := 0
	for f in fichas:
		if f.bando == bando:
			n += f.hombres
	return n


## Con cuántos empezó cada bando, contando a los que ya huyeron.
func iniciales_de(bando: int) -> int:
	return _iniciales[bando]


func cantidad(bando: int) -> int:
	var n := 0
	for f in fichas:
		if f.bando == bando:
			n += 1
	return n


func general(bando: int) -> Ficha:
	for f in fichas:
		if f.bando == bando and f.tipo == "G":
			return f
	return null


## -1 si la pelea sigue.
func ganador() -> int:
	if cantidad(1) == 0:
		return 0
	if cantidad(0) == 0:
		return 1
	if DEFIENDE >= 0:
		# Pisar una entrada rinde la ciudad en el acto
		for f in fichas:
			if f.bando != DEFIENDE and MAPA[f.pos.y][f.pos.x] == "E":
				return f.bando
	if METAS and fichas.any(func(f): return f.bando == 0 and f.pos in METAS):
		return 0
	return -1


## El rival deja el campo cuando ya no tiene cómo ganar.
func rival_perdido() -> bool:
	if escaramuza:
		# Son pocos desde el principio: además tienen que haber perdido a la mitad
		return general(1) == null and hombres_de(1) * 2 <= iniciales_de(1) and hombres_de(1) * 3 < hombres_de(0)
	return cantidad(1) <= 2 and general(1) == null and hombres_de(1) * 3 < hombres_de(0)


## Devuelve las fichas a las que el general les levantó el ánimo.
func empezar_turno(bando: int) -> Array[Ficha]:
	medio_turno += 1
	_vence_orden(bando)
	if vivos:
		_pasan(bando)
	var g := general(bando)
	var animadas: Array[Ficha] = []
	for f in fichas:
		f.recibidos = 0
		if f.bando != bando:
			continue
		f.movidos = 0
		f.frenada = false
		f.ataco = false
		f.cambios = 0
		if f.moral == 0 and g and not (cansados and bando == 0) and distancia(f.pos, g.pos) <= radio(bando):
			f.moral = 1
			animadas.append(f)
	return animadas


## Hasta cuántas casillas ayuda el general de ese bando.
func radio(bando: int) -> int:
	return Habilidades.RADIO_VOZ if bando == 0 and "voz" in habilidades else RADIO_GENERAL


## La orden de ataque vale por el turno del jugador.
func _vence_orden(bando: int) -> void:
	if bando == 0:
		dio_orden = false
	orden = ""


## Por qué el general no puede dar esa orden ahora, o "" si puede. f es la unidad elegida.
func traba_orden(cual: String, f: Ficha = null) -> String:
	if cual in dadas:
		return "Ya la usaste en esta batalla"
	if general(0) == null:
		return "Tu general ya no está en el campo"
	if dio_orden:
		return "Solo una orden por turno"
	if cual == "otra" and (f == null or not fichas.has(f) or f.bando != 0 or not f.ataco):
		return "Elegí antes una unidad que ya haya atacado"
	if cual == "arenga" and _al_alcance_de_la_arenga().is_empty():
		return "Los que están cerca ya tienen la moral alta"
	return ""


func _al_alcance_de_la_arenga() -> Array[Ficha]:
	var g := general(0)
	return fichas.filter(func(f: Ficha): return f.bando == 0 and f.moral < 2 and distancia(f.pos, g.pos) <= RADIO_ARENGA)


## El general da una orden. Devuelve las unidades a las que les cambia algo.
func ordenar(cual: String, f: Ficha = null) -> Array[Ficha]:
	var r: Array[Ficha] = []
	if traba_orden(cual, f):
		return r
	dadas.append(cual)
	dio_orden = true
	match cual:
		"arenga":
			r = _al_alcance_de_la_arenga()
			for x in r:
				x.moral += 1
		"otra":
			f.ataco = false
			f.movidos = 0
			f.frenada = false
			f.cambios = 0
			r.append(f)
		_:
			orden = cual
			r = fichas.filter(func(x: Ficha): return x.bando == 0)
	return r


## Casillas a las que llega con lo que le queda: casilla -> [pasos, frena, anterior]. Incluye la propia.
func alcanzables(f: Ficha) -> Dictionary:
	var r := {f.pos: [f.movidos, f.frenada, f.pos]}
	if f.ataco or f.forma == "cuadro":
		return r
	var tope := mini(f.pasos, f.pasos - 1 + f.cambios) if f.forma == "linea" else f.pasos
	var ocupadas := {}
	for o in fichas:
		if o != f:
			ocupadas[o.pos] = true
	for v in vivos:
		if v.clase == "tropilla" and v.estado != "usado":
			ocupadas[v.de[0]] = true
	var baqueano := "baqueano" in f.dones
	var cola: Array[Vector2i] = [f.pos]
	var i := 0
	while i < cola.size():
		var c := cola[i]
		i += 1
		var e: Array = r[c]
		if e[0] >= tope or e[1]:
			continue
		for d: Vector2i in PASOS:
			var q := c + d
			if not adentro(q) or r.has(q) or ocupadas.has(q):
				continue
			var t: String = MAPA[q.y][q.x]
			if not puede_pisar(f.tipo, q, f.montado):
				continue
			# En diagonal no se pasa si las dos casillas de los costados están tapadas
			if d.x != 0 and d.y != 0 and _tapada(Vector2i(q.x, c.y), ocupadas) and _tapada(Vector2i(c.x, q.y), ocupadas):
				continue
			r[q] = [e[0] + 1, t in ["B", "H", "T", "S", "V", "P"] and not (baqueano and t in ["B", "V", "P"]), c]
			cola.append(q)
	return r


static func _tapada(c: Vector2i, ocupadas: Dictionary) -> bool:
	return ocupadas.has(c) or MAPA[c.y][c.x] in ["R", "X", "H", "T", "W"]


static func camino(r: Dictionary, hasta: Vector2i) -> Array[Vector2i]:
	var c: Array[Vector2i] = []
	var q := hasta
	while r[q][2] != q:
		c.push_front(q)
		q = r[q][2]
	return c


## Mueve por un camino ya validado con alcanzables().
func mover(f: Ficha, r: Dictionary, hasta: Vector2i) -> void:
	var e: Array = r[hasta]
	if hasta != f.pos:
		f.mira = rumbo(e[2], hasta)
	f.pos = hasta
	f.movidos = e[0]
	f.frenada = e[1]
	_desarmar(f)


## En el bosque, los escombros y las casas no hay lugar para estar formados.
static func _desarmar(f: Ficha) -> void:
	if terreno(f.pos) in SIN_FORMAR:
		f.forma = ""


## Si puede pasar a esa formación ("" es la normal) ahora mismo.
func puede_formar(f: Ficha, cual: String) -> bool:
	if f.ataco or f.movidos >= f.pasos or f.forma == cual:
		return false
	return cual == "" or (cual in formas[f.bando] and f.tipo in FORMAS[cual].tipos and not terreno(f.pos) in SIN_FORMAR)


func formar(f: Ficha, cual: String) -> void:
	f.forma = cual
	f.movidos += 1
	f.cambios += 1


static func maximo(tipo: String) -> int:
	return BATERIA_MAX if tipo == "A" else UNIDAD_MAX


## Las unidades propias a las que f se puede unir ahora: del mismo tipo, pegadas, sin haber atacado y con lugar.
func puede_unir(f: Ficha) -> Array[Ficha]:
	if f.tipo == "G" or f.ataco or f.movidos >= f.pasos or f.forma == "cuadro":
		return []
	return fichas.filter(func(o: Ficha): return o != f and o.bando == f.bando and o.tipo == f.tipo and not o.ataco and pegadas(f.pos, o.pos) and f.hombres + o.hombres <= maximo(f.tipo))


## f se une a otra, que queda en su lugar con la calidad promedio. A las dos se les termina el turno.
func unir(f: Ficha, otra: Ficha) -> void:
	var total := f.hombres + otra.hombres
	var cat := roundi((f.cat * f.hombres + otra.cat * otra.hombres) / float(total))
	var partes := repartir(otra)
	partes.merge(repartir(f))
	for id: int in partes:
		if id != otra.id:
			unidas[id] = otra
	otra.partes = partes
	otra.moral = (f.moral * f.hombres + otra.moral * otra.hombres) / total
	otra.hombres = total
	otra.inicial += f.inicial
	_calificar(otra, cat)
	otra.recibidos = maxi(otra.recibidos, f.recibidos)
	otra.ataco = true
	otra.movidos = otra.pasos
	fichas.erase(f)


## Cuántos de los que le quedan a f son de cada una de las que se unieron: las bajas se reparten parejo.
static func repartir(f: Ficha) -> Dictionary:
	if f.partes.is_empty():
		return {f.id: f.hombres}
	var antes := 0
	for id: int in f.partes:
		antes += f.partes[id]
	var r := {}
	var faltan := f.hombres
	for id: int in f.partes:
		r[id] = floori(f.partes[id] * f.hombres / float(antes))
		faltan -= r[id]
	for id: int in r:
		if faltan > 0 and r[id] < f.partes[id]:
			r[id] += 1
			faltan -= 1
	return r


## Los hombres que le quedan a una unidad y si sigue en el campo, aunque se haya unido a otra: [hombres, sigue].
## f es la ficha con la que empezó.
func quedan_de(f: Ficha) -> Array:
	var donde: Ficha = unidas.get(f.id, f)
	return [repartir(donde).get(f.id, 0), fichas.has(donde)]


## Línea de vista. Si pasa justo por el borde de dos casillas alcanza con que una deje ver,
## así vale lo mismo para los dos lados.
static func ve(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	if n < 2:
		return true
	if MAPA[a.y][a.x] == "T" or MAPA[b.y][b.x] == "T":
		return true  # el campanario está por encima de todo
	var alto: bool = MAPA[a.y][a.x] == "L" or MAPA[b.y][b.x] == "L"
	for lado in [0.4999, 0.5001]:
		var libre := true
		for i in range(1, n):
			var c: String = MAPA[floori(a.y + (b.y - a.y) * i / float(n) + lado)][floori(a.x + (b.x - a.x) * i / float(n) + lado)]
			if c in ["B", "R", "H", "T", "S"] or (c == "L" and not alto):
				libre = false
				break
		if libre:
			return true
	return false


## Los fusileros tiran una casilla más lejos desde el campanario.
static func alcance_de(f: Ficha, desde: Vector2i) -> int:
	return f.alcance + int(f.tipo == "F" and MAPA[desde.y][desde.x] == "T")


## "" si no puede, "tiro" o "choque". Sirve para probar desde otra casilla.
func ataque_posible(a: Ficha, b: Ficha, desde: Vector2i, movidos: int) -> String:
	if a.ataco or movidos >= a.pasos or (a.tipo == "A" and movidos > 0):
		return ""
	var d := distancia(desde, b.pos)
	if pegadas(desde, b.pos):
		return "" if a.tipo == "A" or a.forma == "cuadro" else "choque"
	if a.tiro == 0 or d > alcance_de(a, desde):
		return ""
	for e in fichas:
		if e.bando != a.bando and pegadas(desde, e.pos):
			return ""
	return "tiro" if ve(desde, b.pos) else ""


## Casillas a las que llegan los disparos de una ficha parada en "desde". Vacío si no puede tirar.
func alcance_de_tiro(a: Ficha, desde: Vector2i, movidos: int) -> Dictionary:
	var r := {}
	if a.tiro == 0 or a.ataco or movidos >= a.pasos or (a.tipo == "A" and movidos > 0):
		return r
	for e in fichas:
		if e.bando != a.bando and pegadas(desde, e.pos):
			return r
	for y in ALTO:
		for x in ANCHO:
			var q := Vector2i(x, y)
			var d := distancia(desde, q)
			if d <= alcance_de(a, desde) and q != desde and not pegadas(desde, q) and not MAPA[y][x] in ["R", "W"] and ve(desde, q):
				r[q] = true
	return r


## Desde dónde golpea alguien parado en "desde": las tres casillas de adelante son frente,
## la de atrás es espalda y el resto, con las diagonales de atrás, es costado.
static func lado(b: Ficha, desde: Vector2i) -> String:
	if es_casa(b.pos) or b.forma == "cuadro":
		return "frente"
	var d := desde - b.pos
	var m: Vector2i = DIR[b.mira]
	if d.x * m.x + d.y * m.y > 0:
		return "frente"
	return "espalda" if d == -m else "costado"


## Lo mismo para los disparos, que pueden venir de lejos.
static func por_la_espalda(b: Ficha, desde: Vector2i, choque: bool) -> bool:
	if es_casa(b.pos) or b.forma == "cuadro":
		return false
	if choque:
		return b.pos - DIR[b.mira] == desde
	var d := desde - b.pos
	var m: Vector2i = DIR[b.mira]
	var atras := -(d.x * m.x + d.y * m.y)
	return atras > absi(d.x * m.y) + absi(d.y * m.x)


func general_cerca(f: Ficha) -> bool:
	var g := general(f.bando)
	return g != null and g != f and distancia(f.pos, g.pos) <= radio(f.bando)


## Puntos de cada lado cuando a ataca a b, como listas de [motivo, puntos]. El primero es el valor propio.
func puntos(a: Ficha, b: Ficha, choque: bool) -> Dictionary:
	var ta: String = MAPA[a.pos.y][a.pos.x]
	var tb: String = MAPA[b.pos.y][b.pos.x]
	var at := [["Choque" if choque else "Tiro", a.choque if choque else a.tiro]]
	var de := [["Defensa", b.defensa]]
	if a.moral != 1:
		at.append(["Moral alta" if a.moral == 2 else "Moral baja", B_MORAL[a.moral]])
	if b.moral != 1:
		de.append(["Moral alta" if b.moral == 2 else "Moral baja", B_MORAL[b.moral]])
	if general_cerca(a):
		at.append(["General cerca", B_GENERAL])
	if general_cerca(b):
		de.append(["General cerca", B_GENERAL])
	if ta == "L" and tb != "L":
		at.append(["Loma", B_LOMA])
	if tb == "L" and ta != "L":
		de.append(["Loma", B_LOMA])
	if a.bando == 0 and orden == "ataque":
		at.append([Habilidades.TODAS[orden].nombre, B_ORDEN])
	if b.movidos == 0:
		de.append(["Mantiene posición", B_FIRME])
	if a.dones:
		if ("tirador" if not choque else "bravo") in a.dones:
			at.append(["Buen tirador" if not choque else "Sargento bravo", B_DON])
		if "bandera_golpe" in a.dones:
			at.append(["Su bandera", B_DON])
	if b.dones:
		if b.movidos == 0 and "porfiado" in b.dones:
			de.append(["Sargento porfiado", B_DON])
		if b.movidos == 0 and "bandera_firme" in b.dones:
			de.append(["Su bandera", B_DON])
		if ("contra_F" if not choque else ("contra_C" if a_caballo(a) else "contra_I")) in b.dones:
			de.append(["Te conoce", B_DON])
	if b.amigo >= 0 and fichas.any(func(o): return o.id == b.amigo and o.bando == b.bando and pegadas(o.pos, b.pos)):
		de.append(["Pelea junto a su amigo", B_DON])
	if choque:
		if a.forma == "columna":
			at.append(["En columna", B_COLUMNA])
		if b.forma == "cuadro" and a_caballo(a):
			de.append(["En cuadro", B_CUADRO])
		if a_caballo(a) and (ta in ["B", "S"] or tb in ["B", "S"]):
			at.append(["Caballería en bosque" if "B" in [ta, tb] else "Caballería en escombros", B_BOSQUE_CABALLERIA])
		elif tb in ["B", "S"]:
			de.append(["Bosque" if tb == "B" else "Escombros", B_BOSQUE_CHOQUE])
		if es_casa(b.pos):
			de.append(["En la azotea", B_CASA_CHOQUE])
		elif tb == "P":
			de.append(["Tras la pirca", B_PIRCA_CHOQUE])
		var l := lado(b, a.pos)
		if l == "espalda":
			at.append(["Por la espalda", B_ESPALDA])
		elif l == "costado":
			at.append(["De costado", B_COSTADO])
	elif tb in ["B", "S"]:
		de.append(["Bosque" if tb == "B" else "Escombros", B_BOSQUE_TIRO])
	elif es_casa(b.pos):
		de.append(["En la azotea", B_CASA_TIRO])
	elif tb == "P":
		de.append(["Tras la pirca", B_PIRCA_TIRO])
	elif tras_barricada(b.pos, a.pos):
		de.append(["Tras la barricada", B_BARRICADA])
	if not choque:
		if a.forma == "linea":
			at.append(["En línea", B_LINEA])
		if b.forma in ["cuadro", "columna"]:
			de.append(["Apiñados", B_APINADOS])
	if tb == "V":
		de.append(["En el vado", B_VADO])
	if b.bando == DEFIENDE and en_ciudad(b.pos):
		de.append(["Defiende la ciudad", PLUS])
	return {ataque = at, defensa = de}


## Si la casilla de adelante, mirando hacia donde vienen los tiros, es una barricada.
static func tras_barricada(c: Vector2i, desde: Vector2i) -> bool:
	var q: Vector2i = c + DIR[rumbo(c, desde)]
	return adentro(q) and MAPA[q.y][q.x] == "X"


## Si puede gastar su ataque en romper lo que hay en c: los cañones, de lejos, barricadas y casas;
## la infantería, pegada, barricadas.
func puede_romper(a: Ficha, c: Vector2i, desde: Vector2i, movidos: int) -> bool:
	if not adentro(c) or a.ataco or movidos >= a.pasos:
		return false
	var t: String = MAPA[c.y][c.x]
	if a.tipo == "I":
		return t == "X" and pegadas(desde, c) and a.forma != "cuadro"
	if a.tipo != "A" or movidos > 0 or not t in ["X", "H", "T"] or distancia(desde, c) > a.alcance or not ve(desde, c):
		return false
	var o := en(c)
	if o:
		return false  # si hay alguien arriba, es un disparo común
	return not fichas.any(func(e): return e.bando != a.bando and pegadas(desde, e.pos))


## Desde dónde conviene romper lo de c en este turno, o (-1, -1).
func mejor_romper(a: Ficha, c: Vector2i, alc: Dictionary) -> Vector2i:
	var mejor := Vector2i(-1, -1)
	for q: Vector2i in alc:
		if puede_romper(a, c, q, alc[q][0]) and (mejor.x < 0 or alc[q][0] < alc[mejor][0]):
			mejor = q
	return mejor


## Gasta el ataque en romper. Devuelve "barricada", "casa" si quedó en escombros o "" si todavía aguanta.
func romper(a: Ficha, c: Vector2i) -> String:
	a.ataco = true
	a.mira = rumbo(a.pos, c)
	return "" if imaginada else _romper(c)


static func _romper(c: Vector2i) -> String:
	if MAPA[c.y][c.x] == "X":
		_cambiar(c, ".")
		return "barricada"
	_golpes[c] = _golpes.get(c, 0) + 1
	if _golpes[c] < GOLPES_CASA:
		return ""
	_cambiar(c, "S")
	return "casa"


static func sumar(l: Array) -> int:
	var n := 0
	for x: Array in l:
		n += x[1]
	return maxi(1, n)


## Si b puede contestar: nunca por la espalda; al fuego solo contestan los fusileros
## que ven al atacante, lo tienen a su alcance y no tienen a otro enemigo pegado.
func contesta(a: Ficha, b: Ficha, choque: bool) -> bool:
	if por_la_espalda(b, a.pos, choque):
		return false
	if choque:
		return true
	if b.tipo != "F" or distancia(a.pos, b.pos) > alcance_de(b, b.pos):
		return false
	for e in fichas:
		if e.bando != b.bando and pegadas(b.pos, e.pos):
			return false
	return true


## Cuántos hombres de f llegan a pelear contra otra.
static func pelean(f: Ficha, otra: Ficha) -> float:
	return minf(f.hombres, otra.hombres * FRENTE)


## Bajas de los dos lados sin azar ni redondeo: x las de b, y las de a.
func bajas(a: Ficha, b: Ficha, choque: bool) -> Vector2:
	var p := puntos(a, b, choque)
	var at := float(sumar(p.ataque))
	var de := float(sumar(p.defensa))
	var r := Vector2(pelean(a, b) * at / de * (FACTOR_CHOQUE if choque else FACTOR_TIRO), 0)
	if contesta(a, b, choque):
		var n := pelean(b, a) * pow(RESPUESTA_SEGUIDA, b.recibidos)
		if choque:
			r.y = n * de / at * FACTOR_CHOQUE * RESPUESTA_CHOQUE
		else:
			var q := puntos(b, a, false)
			r.y = n * float(sumar(q.ataque)) / sumar(q.defensa) * FACTOR_TIRO * RESPUESTA_TIRO
	return r


static func redondear(k: float, tope: int) -> int:
	return mini(tope, maxi(1, floori(k + 0.5)))


static func huiria(f: Ficha, hombres: int) -> bool:
	return hombres < f.huye * f.inicial


## Lo que se muestra antes de confirmar un ataque. Se puede probar desde otra casilla.
func prevision(a: Ficha, b: Ficha, choque: bool, desde: Vector2i) -> Dictionary:
	var antes := a.pos
	var forma := a.forma
	a.pos = desde
	_desarmar(a)
	var k := bajas(a, b, choque)
	var r := {
		min = redondear(k.x * (1 - AZAR), b.hombres), max = redondear(k.x * (1 + AZAR), b.hombres),
		resp_min = 0, resp_max = 0, contesta = k.y > 0, puntos = puntos(a, b, choque),
		espalda = por_la_espalda(b, desde, choque), seguida = b.recibidos > 0,
		pelean = [floori(pelean(a, b)), floori(pelean(b, a))],
	}
	if r.contesta:
		r.resp_min = redondear(k.y * (1 - AZAR), a.hombres)
		r.resp_max = redondear(k.y * (1 + AZAR), a.hombres)
	r.huye = huiria(b, b.hombres - r.min)
	r.puede_huir = huiria(b, b.hombres - r.max)
	r.propia_huye = huiria(a, a.hombres - r.resp_min)
	r.propia_puede_huir = huiria(a, a.hombres - r.resp_max)
	a.pos = antes
	a.forma = forma
	return r


## Desde dónde conviene atacar a b en este turno: {desde, modo}, o vacío si no llega.
## Si ya puede desde donde está, ataca desde ahí. Los fusileros prefieren tirar a chocar.
func mejor_ataque(a: Ficha, b: Ficha, alc: Dictionary) -> Dictionary:
	var modo := ataque_posible(a, b, a.pos, a.movidos)
	if modo != "":
		return {desde = a.pos, modo = modo}
	var antes := a.pos
	var forma := a.forma
	var mejor := {}
	var mejor_v := -INF
	for c: Vector2i in alc:
		modo = ataque_posible(a, b, c, alc[c][0])
		if modo == "":
			continue
		a.pos = c
		a.forma = forma
		_desarmar(a)
		var k := bajas(a, b, modo == "choque")
		var v: float = minf(k.x, b.hombres) - 0.3 * minf(k.y, a.hombres) - 0.01 * alc[c][0]
		if modo == "tiro":
			v += 1000
		if v > mejor_v:
			mejor_v = v
			mejor = {desde = c, modo = modo}
	a.pos = antes
	a.forma = forma
	return mejor


## Enemigos que podrían atacar a f en su próximo turno si queda en c.
func peligros(f: Ficha, c: Vector2i) -> Array[Ficha]:
	var r: Array[Ficha] = []
	var antes := f.pos
	f.pos = c
	for e in fichas:
		if e.bando == f.bando:
			continue
		var g := [e.movidos, e.frenada, e.ataco, e.cambios, e.forma]
		# Como está, o dejando antes la formación, que le gasta un movimiento
		for deja in ([0, 1] if e.forma else [0]):
			e.movidos = deja; e.frenada = false; e.ataco = false; e.cambios = deja
			if deja: e.forma = ""
			var alc := alcanzables(e)
			if alc.keys().any(func(q: Vector2i): return ataque_posible(e, f, q, alc[q][0]) != ""):
				r.append(e)
				break
		e.movidos = g[0]; e.frenada = g[1]; e.ataco = g[2]; e.cambios = g[3]; e.forma = g[4]
	f.pos = antes
	return r


## Saca hombres y ajusta la moral. Devuelve si huyó.
func _golpe(a: Ficha, b: Ficha, n: int) -> bool:
	var antes := b.hombres
	b.hombres -= n
	if huiria(b, b.hombres):
		fichas.erase(b)
		a.moral = mini(2, a.moral + 1)
		if b.tipo == "G":
			for f in fichas:
				if f.bando == b.bando:
					f.moral = maxi(0, f.moral - 1)
		return true
	if antes * 2 > b.inicial and b.hombres * 2 <= b.inicial:
		b.moral = maxi(0, b.moral - 1)
	return false


func atacar(a: Ficha, b: Ficha, choque: bool, rng: RandomNumberGenerator) -> Dictionary:
	var donde := b.pos
	var espalda := por_la_espalda(b, a.pos, choque)
	var k := bajas(a, b, choque)
	var r := {
		caidos = redondear(k.x * rng.randf_range(1 - AZAR, 1 + AZAR), b.hombres), respuesta = 0,
		lado = lado(b, a.pos) if choque else ("espalda" if espalda else ""), ocupa = false, rompio = "",
	}
	if k.y > 0:
		r.respuesta = redondear(k.y * rng.randf_range(1 - AZAR, 1 + AZAR), a.hombres)
	a.mira = rumbo(a.pos, donde)
	a.ataco = true
	b.recibidos += 1
	r.huye = _golpe(a, b, r.caidos)
	r.atacante_huye = r.respuesta > 0 and _golpe(b, a, r.respuesta)
	if choque and espalda and not r.huye:
		b.moral = maxi(0, b.moral - 1)
	if a.tipo == "A" and es_casa(donde) and not imaginada:
		r.rompio = _romper(donde)
	if choque and r.huye and not r.atacante_huye and puede_pisar(a.tipo, donde, a.montado):
		a.pos = donde
		a.movidos = a.pasos
		_desarmar(a)
		r.ocupa = true
	return r
