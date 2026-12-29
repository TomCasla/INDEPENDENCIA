extends RefCounted
## Jugadores automáticos para prueba_minijuegos.gd: uno por minijuego, con reflejos de persona.
var t := 0.0
var visto := 0.0
var de := -1
var espera := 0.0


func duelo(j: Object, d: float) -> void:
	espera -= d
	if j.el.estado == "arma":
		if de != j.el.ataque:
			de = j.el.ataque
			visto = 0
		visto += d
		if visto > .27 and j.yo.estado in ["guardia", "defiende"] and j.yo.def != de:
			j.defender(de if randf() < .88 else randi() % 3)
			visto = -9
	else:
		de = -1
		if j.enganado > .2 and j.yo.estado == "guardia" and espera <= 0:
			j.atacar(randi() % 3)
			espera = .4
		elif j.practica and j.clase == 3 and j.yo.estado == "guardia" and j.el.estado == "guardia":
			j.atacar(randi() % 3)
		elif j.yo.estado == "guardia" and j.el.estado == "guardia" and espera <= 0 and randf() < .01:
			j.amagar()
			espera = .5


func fuego(j: Object, _d: float) -> void:
	if j.fase == "viene":
		if de < 0:
			de = randi() % 100
		if j.dist < lerpf(1.6, 6.5, de / 100.0):
			j.fuego()
			de = -1


func persecucion(j: Object, d: float) -> void:
	espera -= d
	var lado := 0
	for e: Dictionary in j.estorbos:
		var falta: float = j.yo.z - e.z
		if falta < 0 or falta > 2.6: continue
		if absf(e.x - j.yo.x) < e.ancho + .2:
			if e.alto < 1:
				if falta < .7: j.saltar()
			else:
				lado = 1 if j.yo.x >= e.x and e.x < 1.9 or e.x < -1.9 else -1
	j._lado = lado
	if lado == 0: j._lado = 0
	j._exige_bot = j.aliento > .3 or j._exige_bot and j.aliento > .05
	if j.distancia() < 3.9 and j.revolea < 0 and espera <= 0:
		j.revolear()
		espera = 1.0
	if j.revolea > .3 and j.circulo() < j.tolerancia() * .8:
		j.soltar()


func canon(j: Object, d: float) -> void:
	if j.estado_ != "apunta": return
	var b: Dictionary = {}
	for x: Dictionary in j.blancos:
		if not x.roto and b.is_empty(): b = x
	if b.is_empty(): return
	var g: float = j.giro_para(b.p)
	var e: float = j.alza_para(b.p, [.2, .2, .4, .9][j.blancos.find(b)])
	if visto <= 0: visto = randf_range(-.9, .9) + 10  # le erra un poco, como cualquiera
	j.giro = move_toward(j.giro, g, 5 * d)
	j.alza = move_toward(j.alza, clampf(e + (visto - 10), 0, 16), 3 * d)
	espera += d
	if espera > 2.5 and absf(j.giro - g) < .1:
		espera = 0; visto = 0
		j.fuego()


func ciudad(j: Object, d: float) -> void:
	# Mira unos segundos por dónde va cada centinela; avanza si el tramo que sigue no lo ve nadie, y si no, espera escondido
	espera -= d
	if espera > 0 or not j.va_a_esconderse.is_empty(): return
	espera = .25
	var meta: Vector3 = j.salida_
	for m: Dictionary in [j.metas[1], j.metas[0], j.metas[2]]:
		if not m.hecha:
			meta = m.p if m.id != "contar" else j._en(7.5, 8.0)
			break
	var yo := Vector3(j.yo.x, 0, j.yo.z)
	var ve := func(p: Vector3, margen: float) -> bool:
		for g: Dictionary in j.guardias:
			var de := Vector3(g.x + sin(g.ang) * .5, 0, g.z + cos(g.ang) * .5)
			var v := Vector2(p.x - g.x, p.z - g.z)
			if v.length() < .8 or v.length() < j.VE[j.nivel] + margen and j._se_ve(Vector3(g.x, 0, g.z), p) and absf(angle_difference(g.ang, atan2(v.x, v.y))) < 1.0: return true
			if v.length() < 2.2 and j._se_ve(de, p) and absf(angle_difference(g.ang, atan2(v.x, v.y))) < 1.6: return true
		return false
	var ruta: Array = j._ruta(yo, meta)
	var sigue := yo
	if ruta: sigue = yo + (ruta[0] - yo).limit_length(1.0)
	if not ve.call(yo, 1.0) and not ve.call(sigue, .8):
		if Vector2(meta.x - yo.x, meta.z - yo.z).length() > .35: j.ir(meta)
		return
	if not j.escondido.is_empty(): return
	var mejor := {}
	var n := 6.0
	for e: Dictionary in j.escondites:
		var x := Vector2(e.p.x - yo.x, e.p.z - yo.z).length() + (3.0 if ve.call(e.p, 0.0) else 0.0)
		if x < n: n = x; mejor = e
	if mejor: j.ir(mejor.p)


func truco(j: Object, d: float) -> void:
	if j.opciones.is_empty(): return
	espera += d
	if espera < .6: return
	espera = 0
	var o: Dictionary = j.opciones
	var t: int = j.tantos(j.repartidas[0])
	var k: Dictionary = j._pensar(0)
	match o.cuando:
		"turno":
			if o.envido and t >= 27: j._elige({que = "envido", canto = "envido"})
			elif o.truco and (k.p > .7 or randf() < .06): j._elige({que = "truco"})
			else: j._elige({que = "carta", carta = k.carta})
		"truco": j._elige({que = "quiero" if k.p > .42 else "no"})
		"envido": j._elige({que = "quiero" if t >= 27 else "no"})


# --- Los del tablero ---

func guardia(j: Object, _d: float) -> void:
	if j.fase != "jugador" or j.ocupado or not j.jugando: return
	var est: Object = j.est
	for u in est.fichas.duplicate():
		if u.bando != 0 or u.ataco or u.movidos >= u.pasos: continue
		j.elegir(u)
		var mejor: Object = null
		var v := 2.5
		for b in est.fichas:
			if b.bando != 1: continue
			var m: Dictionary = est.mejor_ataque(u, b, j.alcanza)
			if m.is_empty(): continue
			var q: Dictionary = est.prevision(u, b, m.modo == "choque", m.desde)
			var x: float = (q.min + q.max) / 2.0 - (q.resp_min + q.resp_max) / 2.0 * .7 + b.pos.y * .4
			if x > v:
				v = x; mejor = b
		if mejor:
			j.clic_en(mejor.pos)
			return
		if j.ZONA.has(u.tipo):
			j.poner_guardia()
			j._apuntar(0)
			j.clic_en(Vector2i(0, 0))
			return
		u.movidos = u.pasos
	j.terminar_turno()


## Va llevando a todos al borde, el que está más cerca primero, y deja a la infantería del medio cubriendo.
func retirada(j: Object, _d: float) -> void:
	if j.ocupado or not j.jugando: return
	if j.fase == "elegir":
		j.clic_en(Vector2i(5, 4))
		return
	if j.fase != "jugador": return
	var l: Array = j.est.fichas.filter(func(f): return f.bando == 0 and f != j.retaguardia and f.movidos < f.pasos)
	l.sort_custom(func(a, b): return a.pos.y > b.pos.y)
	for u in l:
		j.elegir(u)
		var mejor: Vector2i = u.pos
		var v := 99.0
		for c in j.alcanza:
			var x := 99.0
			for i in 12: x = minf(x, j.Reglas.recorrido(c, Vector2i(i, 10)) + absf(i - c.x) * .1)
			if x < v: v = x; mejor = c
		if mejor != u.pos:
			j.clic_en(mejor)
			return
		u.movidos = u.pasos
	# La que cubre retrocede hasta el puente cuando las demás ya pasaron
	var r: Object = j.retaguardia
	if r and r.movidos < r.pasos and not r.ataco:
		j.elegir(r)
		for c in [Vector2i(5, 7), Vector2i(4, 7), Vector2i(5, 6), Vector2i(4, 6), Vector2i(5, 5)]:
			if c != r.pos and j.alcanza.has(c) and c.y > r.pos.y:
				j.clic_en(c)
				return
		r.movidos = r.pasos
	j.terminar_turno()


## Cada partida va a un premio por donde suma menos alarma y vuelve.
func golpe(j: Object, _d: float) -> void:
	if j.fase != "jugador" or j.ocupado or not j.jugando: return
	var l: Array = j.est.fichas.filter(func(f): return f.bando == 0 and not f.ataco and f.movidos < f.pasos)
	for u in l:
		j.elegir(u)
		var lleva: bool = j.premios.any(func(x): return x.quien == u)
		var va: Array = []
		if not lleva and not j.despiertos and (j.alarma < 65 or OS.has_environment("RUIDO")):
			va = j.premios.filter(func(x): return x.quien == null and not x.fuera and x.c.x >= 0)
		var meta := Vector2i(u.pos.x, 10)
		if va:
			va.sort_custom(func(a, b): return Vector2(a.c - u.pos).length() < Vector2(b.c - u.pos).length())
			meta = va[0].c
		var mejor: Vector2i = u.pos
		var v: float = Vector2(u.pos - meta).length() * 6 + 8
		for c in j.alcanza:
			if c == u.pos or c.y == 10 and va: continue
			var x: float = Vector2(c - meta).length() * 6 + (0 if OS.has_environment("RUIDO") else j.cuesta(j.Reglas.camino(j.alcanza, c)))
			if x < v: v = x; mejor = c
		if mejor != u.pos:
			j.clic_en(mejor)
			return
		u.movidos = u.pasos
	j.terminar_turno()
