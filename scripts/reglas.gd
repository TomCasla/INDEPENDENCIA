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
## Bajas = hombres × (puntos de ataque / puntos de defensa) × factor.
const FACTOR_TIRO := 0.27
const FACTOR_CHOQUE := 0.4
## El atacado contesta a la vez, un poco más flojo en el choque y mucho más en el fuego.
const RESPUESTA_CHOQUE := 0.9
const RESPUESTA_TIRO := 0.35
## Bonificadores, en puntos. Se suman al ataque o a la defensa de cada ficha.
const B_MORAL := [-1, 0, 2]
const B_GENERAL := 1
const B_LOMA := 1
const B_FIRME := 1
const B_COSTADO := 2
const B_ESPALDA := 5
const B_BOSQUE_TIRO := 3
const B_BOSQUE_CHOQUE := 1
const B_BOSQUE_CABALLERIA := -5
const HUYE := 0.25
const AZAR := 0.3
const RADIO_GENERAL := 2

## Los tableros. B bosque, L loma, R roca. El lado realista es el patriota dado vuelta.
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
		["........", "R.LR...R", "R..BB..R"],
		["........", "RR...L.R", "R.R..R.R"],
		["B......B", "R..R..LR", "RL....LR"],
		["........", "RB..R..R", "R..LL..R"],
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
		["RR.......LRR", "R..B.......R", "R.....R.L..R", "R..L....L..R"],
		["R....L....RR", "RR......B..R", "R..RL......R", "R....RR....R"],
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
static var MAPA: Array = VALLE
static var ANCHO := 12
static var ALTO := 11
static var TERRENO := "valle"  # solo cambia cómo se ve


## Elige el campo de la próxima pelea. Hay que llamarlas antes de armar el escenario.
static func usar_valle() -> void:
	_usar(VALLE, "valle")


static func usar_escaramuza(terreno_: String, cual: int, espejo := false) -> void:
	var t: Array = ESCARAMUZAS[terreno_][cual]
	var m := ["........", t[0], t[1], t[2], t[1].reverse(), t[0].reverse(), "........"]
	_usar(m.map(func(f: String): return f.reverse()) if espejo else m, terreno_)


## campo: {terreno, cual, espejo, grande}. Los grandes son de 12 x 11.
static func usar_campo(c: Dictionary) -> void:
	if not c.get("grande", false):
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
	var huye := HUYE  # con qué parte de sus hombres huye

	func copia() -> Ficha:
		var n := Ficha.new()
		n.id = id; n.tipo = tipo; n.bando = bando; n.pos = pos; n.mira = mira
		n.hombres = hombres; n.inicial = inicial; n.tiro = tiro; n.choque = choque
		n.defensa = defensa; n.alcance = alcance; n.pasos = pasos; n.moral = moral
		n.movidos = movidos; n.frenada = frenada; n.ataco = ataco; n.huye = huye
		return n


var fichas: Array[Ficha] = []
var medio_turno := 0
var escaramuza := false
var _iniciales: Array[int] = [0, 0]
var aguante := 0  # rondas que tiene que resistir el jugador para ganar; 0 es una pelea común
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
	n.cansados = cansados
	n.aguante = aguante
	n._iniciales = _iniciales.duplicate()
	for f in fichas:
		n.fichas.append(f.copia())
	return n


func agregar(tipo: String, bando: int, pos: Vector2i, hombres := 0) -> Ficha:
	var t: Dictionary = TIPOS[tipo]
	var f := Ficha.new()
	f.id = fichas.size(); f.tipo = tipo; f.bando = bando; f.pos = pos
	f.mira = 0 if bando == 0 else 2
	f.hombres = hombres if hombres else int(t.hombres); f.inicial = f.hombres; f.tiro = t.tiro; f.choque = t.choque
	f.defensa = t.defensa; f.alcance = t.alcance; f.pasos = t.pasos
	fichas.append(f)
	_iniciales[bando] += f.hombres
	return f


## Pone las fichas de una pelea de la campaña (ver Campania.preparar_pelea). Las propias van primero.
func armar(p: Dictionary) -> void:
	escaramuza = true
	cansados = p.cansados
	aguante = p.get("aguante", 0)
	var emboscada: bool = p.get("emboscada", false)
	for bando in 2:
		var l: Array = p.propias if bando == 0 else p.rivales
		var lugares: Array[Vector2i] = []
		if emboscada and bando == 0:
			lugares = _en_fila(l.size())
		for i in l.size():
			# Del medio hacia afuera: 4, 3, 5, 2, 6. En la emboscada, la mitad de los rivales viene de cada lado
			var k: int = i / 2 if emboscada else i
			var x: int = ANCHO / 2 + (k + 1) / 2 * (-1 if k % 2 else 1)
			var abajo: bool = bando == 0 or (emboscada and i % 2 == 1)
			var c := Vector2i(x if abajo else ANCHO - 1 - x, ALTO - 2 if abajo else 1)
			var f := agregar(l[i].tipo, bando, lugares[i] if lugares else c, l[i].hombres)
			if bando == 1:
				f.huye = p.get("huye", HUYE)
				f.moral = p.get("moral", 1)
				if p.get("descuidados", false):
					f.mira = i % 4
				elif abajo:
					f.mira = 0
			else:
				if cansados:
					f.moral = 0
				if emboscada:
					f.mira = 1  # iban en marcha: los atacan de costado


## Las casillas libres más cercanas al medio, para los emboscados.
static func _en_fila(n: int) -> Array[Vector2i]:
	var m := Vector2i(ANCHO / 2, ALTO / 2)
	var r: Array[Vector2i] = []
	for y in ALTO:
		for x in ANCHO:
			if MAPA[y][x] != "R":
				r.append(Vector2i(x, y))
	var lejos := func(c: Vector2i): return absi(c.y - m.y) * 100 + absi(c.x - m.x) * 2 + int(c.x > m.x)
	r.sort_custom(func(a, b): return lejos.call(a) < lejos.call(b))
	return r.slice(0, n)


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
	var g := general(bando)
	var animadas: Array[Ficha] = []
	for f in fichas:
		if f.bando != bando:
			continue
		f.movidos = 0
		f.frenada = false
		f.ataco = false
		if f.moral == 0 and g and not (cansados and bando == 0) and distancia(f.pos, g.pos) <= RADIO_GENERAL:
			f.moral = 1
			animadas.append(f)
	return animadas


## Casillas a las que llega con lo que le queda: casilla -> [pasos, frena, anterior]. Incluye la propia.
func alcanzables(f: Ficha) -> Dictionary:
	var r := {f.pos: [f.movidos, f.frenada, f.pos]}
	if f.ataco:
		return r
	var ocupadas := {}
	for o in fichas:
		if o != f:
			ocupadas[o.pos] = true
	var cola: Array[Vector2i] = [f.pos]
	var i := 0
	while i < cola.size():
		var c := cola[i]
		i += 1
		var e: Array = r[c]
		if e[0] >= f.pasos or e[1]:
			continue
		for d: Vector2i in PASOS:
			var q := c + d
			if not adentro(q) or r.has(q) or ocupadas.has(q):
				continue
			var t: String = MAPA[q.y][q.x]
			if t == "R":
				continue
			# En diagonal no se pasa si las dos casillas de los costados están tapadas
			if d.x != 0 and d.y != 0 and _tapada(Vector2i(q.x, c.y), ocupadas) and _tapada(Vector2i(c.x, q.y), ocupadas):
				continue
			r[q] = [e[0] + 1, t == "B", c]
			cola.append(q)
	return r


static func _tapada(c: Vector2i, ocupadas: Dictionary) -> bool:
	return ocupadas.has(c) or MAPA[c.y][c.x] == "R"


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


## Línea de vista. Si pasa justo por el borde de dos casillas alcanza con que una deje ver,
## así vale lo mismo para los dos lados.
static func ve(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	if n < 2:
		return true
	var alto: bool = MAPA[a.y][a.x] == "L" or MAPA[b.y][b.x] == "L"
	for lado in [0.4999, 0.5001]:
		var libre := true
		for i in range(1, n):
			var c: String = MAPA[floori(a.y + (b.y - a.y) * i / float(n) + lado)][floori(a.x + (b.x - a.x) * i / float(n) + lado)]
			if c == "B" or c == "R" or (c == "L" and not alto):
				libre = false
				break
		if libre:
			return true
	return false


## "" si no puede, "tiro" o "choque". Sirve para probar desde otra casilla.
func ataque_posible(a: Ficha, b: Ficha, desde: Vector2i, movidos: int) -> String:
	if a.ataco or movidos >= a.pasos or (a.tipo == "A" and movidos > 0):
		return ""
	var d := distancia(desde, b.pos)
	if pegadas(desde, b.pos):
		return "" if a.tipo == "A" else "choque"
	if a.tiro == 0 or d > a.alcance:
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
			if d <= a.alcance and q != desde and not pegadas(desde, q) and MAPA[y][x] != "R" and ve(desde, q):
				r[q] = true
	return r


## Desde dónde golpea alguien parado en "desde": las tres casillas de adelante son frente,
## la de atrás es espalda y el resto, con las diagonales de atrás, es costado.
static func lado(b: Ficha, desde: Vector2i) -> String:
	var d := desde - b.pos
	var m: Vector2i = DIR[b.mira]
	if d.x * m.x + d.y * m.y > 0:
		return "frente"
	return "espalda" if d == -m else "costado"


## Lo mismo para los disparos, que pueden venir de lejos.
static func por_la_espalda(b: Ficha, desde: Vector2i, choque: bool) -> bool:
	if choque:
		return b.pos - DIR[b.mira] == desde
	var d := desde - b.pos
	var m: Vector2i = DIR[b.mira]
	var atras := -(d.x * m.x + d.y * m.y)
	return atras > absi(d.x * m.y) + absi(d.y * m.x)


func general_cerca(f: Ficha) -> bool:
	var g := general(f.bando)
	return g != null and g != f and distancia(f.pos, g.pos) <= RADIO_GENERAL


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
	if b.movidos == 0:
		de.append(["Mantiene posición", B_FIRME])
	if choque:
		if a.tipo == "C" and (ta == "B" or tb == "B"):
			at.append(["Caballería en bosque", B_BOSQUE_CABALLERIA])
		elif tb == "B":
			de.append(["Bosque", B_BOSQUE_CHOQUE])
		var l := lado(b, a.pos)
		if l == "espalda":
			at.append(["Por la espalda", B_ESPALDA])
		elif l == "costado":
			at.append(["De costado", B_COSTADO])
	elif tb == "B":
		de.append(["Bosque", B_BOSQUE_TIRO])
	return {ataque = at, defensa = de}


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
	if b.tipo != "F" or distancia(a.pos, b.pos) > b.alcance:
		return false
	for e in fichas:
		if e.bando != b.bando and pegadas(b.pos, e.pos):
			return false
	return true


## Bajas de los dos lados sin azar ni redondeo: x las de b, y las de a.
func bajas(a: Ficha, b: Ficha, choque: bool) -> Vector2:
	var p := puntos(a, b, choque)
	var at := float(sumar(p.ataque))
	var de := float(sumar(p.defensa))
	var r := Vector2(a.hombres * at / de * (FACTOR_CHOQUE if choque else FACTOR_TIRO), 0)
	if contesta(a, b, choque):
		if choque:
			r.y = b.hombres * de / at * FACTOR_CHOQUE * RESPUESTA_CHOQUE
		else:
			var q := puntos(b, a, false)
			r.y = b.hombres * float(sumar(q.ataque)) / sumar(q.defensa) * FACTOR_TIRO * RESPUESTA_TIRO
	return r


static func redondear(k: float, tope: int) -> int:
	return mini(tope, maxi(1, floori(k + 0.5)))


static func huiria(f: Ficha, hombres: int) -> bool:
	return hombres < f.huye * f.inicial


## Lo que se muestra antes de confirmar un ataque. Se puede probar desde otra casilla.
func prevision(a: Ficha, b: Ficha, choque: bool, desde: Vector2i) -> Dictionary:
	var antes := a.pos
	a.pos = desde
	var k := bajas(a, b, choque)
	var r := {
		min = redondear(k.x * (1 - AZAR), b.hombres), max = redondear(k.x * (1 + AZAR), b.hombres),
		resp_min = 0, resp_max = 0, contesta = k.y > 0, puntos = puntos(a, b, choque),
		espalda = por_la_espalda(b, desde, choque),
	}
	if r.contesta:
		r.resp_min = redondear(k.y * (1 - AZAR), a.hombres)
		r.resp_max = redondear(k.y * (1 + AZAR), a.hombres)
	r.huye = huiria(b, b.hombres - r.min)
	r.puede_huir = huiria(b, b.hombres - r.max)
	r.propia_huye = huiria(a, a.hombres - r.resp_min)
	r.propia_puede_huir = huiria(a, a.hombres - r.resp_max)
	a.pos = antes
	return r


## Desde dónde conviene atacar a b en este turno: {desde, modo}, o vacío si no llega.
## Si ya puede desde donde está, ataca desde ahí. Los fusileros prefieren tirar a chocar.
func mejor_ataque(a: Ficha, b: Ficha, alc: Dictionary) -> Dictionary:
	var modo := ataque_posible(a, b, a.pos, a.movidos)
	if modo != "":
		return {desde = a.pos, modo = modo}
	var antes := a.pos
	var mejor := {}
	var mejor_v := -INF
	for c: Vector2i in alc:
		modo = ataque_posible(a, b, c, alc[c][0])
		if modo == "":
			continue
		a.pos = c
		var k := bajas(a, b, modo == "choque")
		var v: float = minf(k.x, b.hombres) - 0.3 * minf(k.y, a.hombres) - 0.01 * alc[c][0]
		if modo == "tiro":
			v += 1000
		if v > mejor_v:
			mejor_v = v
			mejor = {desde = c, modo = modo}
	a.pos = antes
	return mejor


## Enemigos que podrían atacar a f en su próximo turno si queda en c.
func peligros(f: Ficha, c: Vector2i) -> Array[Ficha]:
	var r: Array[Ficha] = []
	var antes := f.pos
	f.pos = c
	for e in fichas:
		if e.bando == f.bando:
			continue
		var g := [e.movidos, e.frenada, e.ataco]
		e.movidos = 0; e.frenada = false; e.ataco = false
		var alc := alcanzables(e)
		for q: Vector2i in alc:
			if ataque_posible(e, f, q, alc[q][0]) != "":
				r.append(e)
				break
		e.movidos = g[0]; e.frenada = g[1]; e.ataco = g[2]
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
		lado = lado(b, a.pos) if choque else ("espalda" if espalda else ""), ocupa = false,
	}
	if k.y > 0:
		r.respuesta = redondear(k.y * rng.randf_range(1 - AZAR, 1 + AZAR), a.hombres)
	a.mira = rumbo(a.pos, donde)
	a.ataco = true
	r.huye = _golpe(a, b, r.caidos)
	r.atacante_huye = r.respuesta > 0 and _golpe(b, a, r.respuesta)
	if choque and espalda and not r.huye:
		b.moral = maxi(0, b.moral - 1)
	if choque and r.huye and not r.atacante_huye:
		a.pos = donde
		a.movidos = a.pasos
		r.ocupa = true
	return r
