extends RefCounted
## Reglas de la pelea, sin nada de dibujo. Las usan el juego y el rival cuando imagina jugadas.
## Los valores para ajustar jugando están todos acá arriba.

const TIPOS := {
	"I": {nombre = "Infantería", hombres = 30, tiro = 0, choque = 5, defensa = 4, alcance = 0, pasos = 2},
	"F": {nombre = "Fusileros", hombres = 24, tiro = 4, choque = 3, defensa = 3, alcance = 4, pasos = 2},
	"C": {nombre = "Caballería", hombres = 20, tiro = 0, choque = 8, defensa = 4, alcance = 0, pasos = 3},
	"A": {nombre = "Cañones", hombres = 12, tiro = 8, choque = 1, defensa = 2, alcance = 6, pasos = 1},
	"G": {nombre = "General", hombres = 24, tiro = 0, choque = 6, defensa = 5, alcance = 0, pasos = 2},
}
const FACTOR_TIRO := 0.25
const FACTOR_CHOQUE := 0.35
const COSTADO := 1.5
const ESPALDA := 2.0
const LOMA := 1.25
const BOSQUE_TIRO := 0.5
const BOSQUE_CABALLERIA := 1.0 / 3.0
const HUYE := 0.25
const AZAR := 0.1
const MORAL := [0.75, 1.0, 1.25]
const RADIO_GENERAL := 2

const ANCHO := 12
const ALTO := 11
## B bosque, L loma, R roca. El lado realista es el patriota dado vuelta.
const MAPA := [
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
## Norte, este, sur, oeste.
const DIR := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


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

	func copia() -> Ficha:
		var n := Ficha.new()
		n.id = id; n.tipo = tipo; n.bando = bando; n.pos = pos; n.mira = mira
		n.hombres = hombres; n.inicial = inicial; n.tiro = tiro; n.choque = choque
		n.defensa = defensa; n.alcance = alcance; n.pasos = pasos; n.moral = moral
		n.movidos = movidos; n.frenada = frenada; n.ataco = ataco
		return n


var fichas: Array[Ficha] = []
var medio_turno := 0


static func terreno(c: Vector2i) -> String:
	return MAPA[c.y][c.x]


static func adentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ANCHO and c.y < ALTO


static func distancia(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func rumbo(desde: Vector2i, hacia: Vector2i) -> int:
	var d := hacia - desde
	if absi(d.y) >= absi(d.x):
		return 2 if d.y > 0 else 0
	return 1 if d.x > 0 else 3


func copia() -> RefCounted:
	var n: RefCounted = get_script().new()
	n.medio_turno = medio_turno
	for f in fichas:
		n.fichas.append(f.copia())
	return n


func agregar(tipo: String, bando: int, pos: Vector2i) -> Ficha:
	var t: Dictionary = TIPOS[tipo]
	var f := Ficha.new()
	f.id = fichas.size(); f.tipo = tipo; f.bando = bando; f.pos = pos
	f.mira = 0 if bando == 0 else 2
	f.hombres = t.hombres; f.inicial = t.hombres; f.tiro = t.tiro; f.choque = t.choque
	f.defensa = t.defensa; f.alcance = t.alcance; f.pasos = t.pasos
	fichas.append(f)
	return f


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
		if f.moral == 0 and g and distancia(f.pos, g.pos) <= RADIO_GENERAL:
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
		for d: Vector2i in DIR:
			var q := c + d
			if not adentro(q) or r.has(q) or ocupadas.has(q):
				continue
			var t: String = MAPA[q.y][q.x]
			if t == "R":
				continue
			r[q] = [e[0] + 1, t == "B", c]
			cola.append(q)
	return r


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
	if d == 1:
		return "" if a.tipo == "A" else "choque"
	if a.tiro == 0 or d > a.alcance:
		return ""
	for e in fichas:
		if e.bando != a.bando and distancia(desde, e.pos) == 1:
			return ""
	return "tiro" if ve(desde, b.pos) else ""


## Desde dónde golpea alguien parado en "desde": frente, costado o espalda.
static func lado(b: Ficha, desde: Vector2i) -> String:
	if b.pos + DIR[b.mira] == desde:
		return "frente"
	if b.pos - DIR[b.mira] == desde:
		return "espalda"
	return "costado"


## Bajas sin azar ni redondeo. La respuesta del defensor no suma costado ni espalda.
static func bajas(a: Ficha, b: Ficha, desde: Vector2i, choque: bool, hombres: int, respuesta := false) -> float:
	var k: float = hombres * (a.choque * FACTOR_CHOQUE if choque else a.tiro * FACTOR_TIRO) / b.defensa * MORAL[a.moral]
	var ta: String = MAPA[desde.y][desde.x]
	var tb: String = MAPA[b.pos.y][b.pos.x]
	if ta == "L" and tb != "L":
		k *= LOMA
	if choque:
		if a.tipo == "C" and (ta == "B" or tb == "B"):
			k *= BOSQUE_CABALLERIA
		if not respuesta:
			if b.pos - DIR[b.mira] == desde:
				k *= ESPALDA
			elif b.pos + DIR[b.mira] != desde:
				k *= COSTADO
	elif tb == "B":
		k *= BOSQUE_TIRO
	return k


static func redondear(k: float, tope: int) -> int:
	return mini(tope, maxi(1, floori(k + 0.5)))


static func huiria(f: Ficha, hombres: int) -> bool:
	return hombres < HUYE * f.inicial


## Lo que se muestra antes de confirmar un ataque.
func prevision(a: Ficha, b: Ficha, choque: bool) -> Dictionary:
	var k := bajas(a, b, a.pos, choque, a.hombres)
	var lo := redondear(k * (1 - AZAR), b.hombres)
	var hi := redondear(k * (1 + AZAR), b.hombres)
	var r := {
		min = lo, max = hi, huye = huiria(b, b.hombres - lo), puede_huir = huiria(b, b.hombres - hi),
		resp_min = 0, resp_max = 0, lado = lado(b, a.pos) if choque else "",
	}
	if choque and not r.huye:
		r.resp_max = redondear(bajas(b, a, b.pos, true, b.hombres - lo, true) * (1 + AZAR), a.hombres)
		if not r.puede_huir:
			r.resp_min = redondear(bajas(b, a, b.pos, true, b.hombres - hi, true) * (1 - AZAR), a.hombres)
	return r


## Saca hombres y ajusta la moral. Devuelve [caídos, huyó].
func _golpe(a: Ficha, b: Ficha, k: float, rng: RandomNumberGenerator) -> Array:
	var n := redondear(k * rng.randf_range(1 - AZAR, 1 + AZAR), b.hombres)
	var antes := b.hombres
	b.hombres -= n
	if huiria(b, b.hombres):
		fichas.erase(b)
		a.moral = mini(2, a.moral + 1)
		if b.tipo == "G":
			for f in fichas:
				if f.bando == b.bando:
					f.moral = maxi(0, f.moral - 1)
		return [n, true]
	if antes * 2 > b.inicial and b.hombres * 2 <= b.inicial:
		b.moral = maxi(0, b.moral - 1)
	return [n, false]


func atacar(a: Ficha, b: Ficha, choque: bool, rng: RandomNumberGenerator) -> Dictionary:
	var donde := b.pos
	var desde_lado := lado(b, a.pos) if choque else ""
	a.mira = rumbo(a.pos, donde)
	a.ataco = true
	var g := _golpe(a, b, bajas(a, b, a.pos, choque, a.hombres), rng)
	var r := {caidos = g[0], huye = g[1], respuesta = 0, atacante_huye = false, lado = desde_lado, ocupa = false}
	if not choque:
		return r
	if r.huye:
		a.pos = donde
		r.ocupa = true
		return r
	if desde_lado == "espalda":
		b.moral = maxi(0, b.moral - 1)
	var h := _golpe(b, a, bajas(b, a, donde, true, b.hombres, true), rng)
	r.respuesta = h[0]
	r.atacante_huye = h[1]
	return r
