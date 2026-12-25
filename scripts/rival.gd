extends RefCounted
## Cómo piensa el rival: arma turnos completos con varios planes, imagina la respuesta y
## elige el que mejor lo deja. Usa las mismas reglas y el mismo azar que el jugador.

const Reglas := preload("res://scripts/reglas.gd")
const VALOR := {"I": 1.0, "F": 1.2, "C": 1.3, "A": 1.5, "G": 2.0}
const ORDEN := "AFCIG"
## riesgo: cuánto acepta bajas; avance: ganas de acercarse; loma: valor de pisarla; ruido: errores.
const PLANES := {
	"avanzar": {riesgo = 1.0, avance = 0.4, loma = 1.0, ruido = 1.0},
	"firme": {riesgo = 0.6, avance = 0.1, loma = 3.0, ruido = 1.0},
	"cargar": {riesgo = 1.8, avance = 0.8, loma = 0.0, ruido = 1.0},
	"replegar": {riesgo = 0.0, avance = -0.2, loma = 1.0, ruido = 1.0},
}
## Cómo supone que se juega cuando imagina.
const SUPUESTO := {riesgo = 0.8, avance = 0.35, loma = 0.0, ruido = 0.3}
const NIVELES := {
	"facil": {pruebas = 1, hondo = 1, repite = 1, ruido = 6.0},
	"normal": {pruebas = 1, hondo = 3, repite = 1, ruido = 4.0},
	"dificil": {pruebas = 4, hondo = 3, repite = 2, ruido = 1.0},
}
const ESTILOS := {
	"lanzado": ["cargar", "avanzar"],
	"equilibrado": ["avanzar", "firme", "cargar", "replegar"],
	"cauto": ["firme", "replegar"],
}
## Tres formaciones en las filas 0 y 1. Infantería y fusileros adelante, cañones y general atrás.
const FORMACIONES := [
	[["C", 9, 1], ["I", 8, 1], ["F", 7, 1], ["F", 5, 1], ["I", 3, 1], ["G", 6, 0], ["A", 2, 0]],
	[["C", 1, 1], ["I", 4, 1], ["I", 6, 1], ["F", 3, 1], ["F", 7, 1], ["G", 5, 0], ["A", 8, 0]],
	[["C", 10, 1], ["F", 8, 1], ["I", 7, 1], ["I", 5, 1], ["F", 4, 1], ["G", 6, 0], ["A", 9, 0]],
]


static func orden(est: Reglas, bando: int, q: RandomNumberGenerator) -> Array[Reglas.Ficha]:
	var l := []
	for f in est.fichas:
		if f.bando == bando:
			l.append([ORDEN.find(f.tipo) + q.randf(), f])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var r: Array[Reglas.Ficha] = []
	for x in l:
		r.append(x[1])
	return r


## Asaltos: ganas de acercarse a una entrada, de tapar la que está en peligro y de quedarse a cubierto en la ciudad.
const ENTRAR := 1.1
const TAPAR := [60.0, 60.0, 9.0]  # si el atacante puede llegar en 0 o 1 turnos, o en 2
const CIUDAD := 3.0
const REFUGIO := 3.5
const ROMPER := 5.0
const CON_TIRO := 20.0


## Lo que vale en un asalto que u termine en c. puertas: [casilla, turnos en los que puede llegar el atacante].
static func _asalto(est: Reglas, u: Reglas.Ficha, c: Vector2i, puertas: Array) -> float:
	var ter: String = Reglas.MAPA[c.y][c.x]
	if u.bando != Reglas.DEFIENDE:
		if ter == "E":
			return 1000
		return -ENTRAR * est.pasos_a_entrada(c) if u.tipo != "A" else 0.0
	var v := CIUDAD if Reglas.en_ciudad(c) else 0.0
	if Reglas.es_casa(c) and u.tipo == "F":
		v += REFUGIO
	for x: Array in puertas:
		if x[1] < TAPAR.size() and u.tipo != "A":
			if x[0] == c:
				v += TAPAR[x[1]]
			elif Reglas.pegadas(c, x[0]):
				v += 2
	return v


## Las entradas que nadie tapa, y en cuántos turnos puede llegar el atacante más cercano.
static func _puertas(est: Reglas, u: Reglas.Ficha) -> Array:
	var r := []
	for x: Array in Reglas.entradas():
		var o := est.en(x[0])
		if o and o != u:
			continue
		var m := 99
		for f in est.fichas:
			if f.bando != Reglas.DEFIENDE and x[1].has(f.pos):
				m = mini(m, maxi(1, ceili(x[1][f.pos] / float(f.pasos))))
		r.append([x[0], m])
	return r


## Qué hace una ficha: {alcanza, hasta, blanco, choque, romper}. romper es la casilla de una barricada o casa, o (-1, -1).
static func decidir(est: Reglas, u: Reglas.Ficha, plan: Dictionary, q: RandomNumberGenerator) -> Dictionary:
	var riesgo: float = plan.riesgo + 0.02 * est.medio_turno
	var avance: float = plan.avance + 0.012 * est.medio_turno
	var enemigos: Array[Reglas.Ficha] = []
	var decaidas: Array[Vector2i] = []
	for f in est.fichas:
		if f.bando != u.bando:
			enemigos.append(f)
		elif f != u and f.moral == 0:
			decaidas.append(f.pos)
	var vu: float = VALOR[u.tipo]
	var temor := -maxf(0.15, 1 - riesgo * 0.5) * 0.6 * vu * (1.4 if u.tipo == "G" else 1.0)
	var alc := est.alcanzables(u)
	var origen := u.pos
	var movidos := u.movidos
	var mejor := {alcanza = alc, hasta = origen, blanco = null, choque = false, romper = Vector2i(-1, -1)}
	var asalto := Reglas.DEFIENDE >= 0
	var puertas := _puertas(est, u) if asalto and u.bando == Reglas.DEFIENDE else []
	var rompibles: Array[Vector2i] = []
	if asalto and u.bando != Reglas.DEFIENDE and u.tipo in ["I", "A"]:
		for y in Reglas.ALTO:
			for x in Reglas.ANCHO:
				if Reglas.MAPA[y][x] == "X" or (u.tipo == "A" and Reglas.es_casa(Vector2i(x, y))):
					rompibles.append(Vector2i(x, y))
	# Cañones contra cañones: pegados o sin verse no tira ninguno, y si nadie busca lugar la batalla no termina
	var buscar_tiro := u.tipo == "A" and enemigos.all(func(e): return e.tipo == "A")
	var mejor_v := -INF
	for c: Vector2i in alc:
		var pasos: int = alc[c][0]
		var ter: String = Reglas.MAPA[c.y][c.x]
		# Las bajas sobre u dependen de dónde está parada, así que se la prueba en c
		u.pos = c
		u.movidos = pasos
		var cerca := 99
		var peligro := 0.0
		for e in enemigos:
			var d := Reglas.distancia(c, e.pos)
			cerca = mini(cerca, Reglas.recorrido(c, e.pos))
			if e.tiro > 0 and d <= Reglas.alcance_de(e, e.pos) + (0 if e.tipo == "A" else 1):
				peligro += est.bajas(e, u, false).x
			elif e.choque > 1 and Reglas.pasos_para_chocar(c, e.pos) <= e.pasos:
				peligro += Reglas.pelean(e, u) * e.choque * Reglas.FACTOR_CHOQUE / u.defensa
		var base: float = temor * peligro + q.randf() * plan.ruido
		if not (u.tipo == "A" and cerca <= 6):
			base -= avance * cerca
		if asalto:
			base += _asalto(est, u, c, puertas)
		if buscar_tiro and enemigos.any(func(e): return not Reglas.pegadas(c, e.pos) and Reglas.distancia(c, e.pos) <= u.alcance and Reglas.ve(c, e.pos)):
			base += CON_TIRO
		if ter == "L":
			base += plan.loma
		if u.tipo == "G":
			for p in decaidas:
				if Reglas.distancia(c, p) <= Reglas.RADIO_GENERAL:
					base += 1.5
		if base > mejor_v:
			mejor_v = base
			mejor.hasta = c; mejor.blanco = null; mejor.romper = Vector2i(-1, -1)
		for b in rompibles:
			var v := base + (ROMPER if Reglas.MAPA[b.y][b.x] == "X" else 1.0)
			if v > mejor_v and est.puede_romper(u, b, c, pasos):
				mejor_v = v
				mejor.hasta = c; mejor.blanco = null; mejor.romper = b
		for e in enemigos:
			if Reglas.distancia(c, e.pos) > maxi(2, u.alcance + int(asalto)):
				continue
			var modo := est.ataque_posible(u, e, c, pasos)
			if modo == "":
				continue
			var choque := modo == "choque"
			var b := est.bajas(u, e, choque)
			var k := minf(e.hombres, b.x)
			var v: float = k * VALOR[e.tipo]
			if Reglas.huiria(e, int(e.hombres - k)):
				v += 6 * VALOR[e.tipo]
			var r := minf(u.hombres, b.y)
			v -= r * vu * 0.8 * (1 - minf(0.5, riesgo * 0.4))
			if Reglas.huiria(u, int(u.hombres - r)):
				v -= 6 * vu
			if base + v > mejor_v:
				mejor_v = base + v
				mejor.hasta = c; mejor.blanco = e; mejor.choque = choque; mejor.romper = Vector2i(-1, -1)
	u.pos = origen
	u.movidos = movidos
	return mejor


static func mirar_al_mas_cercano(est: Reglas, u: Reglas.Ficha) -> void:
	var m: Reglas.Ficha = null
	for e in est.fichas:
		if e.bando != u.bando and (m == null or Reglas.distancia(u.pos, e.pos) < Reglas.distancia(u.pos, m.pos)):
			m = e
	if m:
		u.mira = Reglas.rumbo(u.pos, m.pos)


## Juega un turno entero sin mostrarlo, para imaginar.
static func turno_imaginado(est: Reglas, bando: int, plan: Dictionary, q: RandomNumberGenerator, dados: RandomNumberGenerator) -> void:
	est.empezar_turno(bando)
	jugar_fichas(est, bando, plan, q, dados)


static func jugar_fichas(est: Reglas, bando: int, plan: Dictionary, q: RandomNumberGenerator, dados: RandomNumberGenerator) -> void:
	for u in orden(est, bando, q):
		if est.ganador() >= 0:
			return
		if not est.fichas.has(u):
			continue
		var d := decidir(est, u, plan, q)
		est.mover(u, d.alcanza, d.hasta)
		if est.ganador() >= 0:
			return
		if d.blanco:
			est.atacar(u, d.blanco, d.choque, dados)
		elif d.romper.x >= 0:
			est.romper(u, d.romper)
		else:
			mirar_al_mas_cercano(est, u)


static func valor(est: Reglas, bando: int) -> float:
	var s := 0.0
	for f in est.fichas:
		s += (1 if f.bando == bando else -1) * VALOR[f.tipo] * (20.0 * f.hombres / f.inicial + 8 + 2 * f.moral)
	if Reglas.DEFIENDE >= 0:
		var g := est.ganador()
		if g >= 0:
			return 1000.0 if g == bando else -1000.0
		var m := 30
		for f in est.fichas:
			if f.bando != Reglas.DEFIENDE:
				m = mini(m, est.pasos_a_entrada(f.pos))
		s += (-1 if bando != Reglas.DEFIENDE else 1) * m * 1.5
	return s


## Se llama con el turno del bando ya empezado. Devuelve {nombre, plan, semilla}.
static func pensar(est: Reglas, bando: int, nivel: String, estilo: String, rng: RandomNumberGenerator) -> Dictionary:
	var n: Dictionary = NIVELES[nivel]
	var mejor := {}
	var mejor_v := -INF
	var q := RandomNumberGenerator.new()
	for nombre: String in ESTILOS[estilo]:
		var plan: Dictionary = PLANES[nombre].duplicate()
		plan.ruido = maxf(plan.ruido, n.ruido)
		for _i in n.pruebas:
			var semilla := rng.randi()
			q.seed = semilla
			var a: Reglas = est.copia()
			jugar_fichas(a, bando, plan, q, rng)
			var v := 0.0
			for _j in n.repite:
				var b: Reglas = a.copia()
				for h in n.hondo:
					if b.ganador() < 0:
						turno_imaginado(b, (bando + 1 + h) % 2, SUPUESTO, rng, rng)
				v += valor(b, bando)
			if v > mejor_v:
				mejor_v = v
				mejor = {nombre = nombre, plan = plan, semilla = semilla}
	return mejor
