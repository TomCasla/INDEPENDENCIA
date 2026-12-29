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
	# Va a cada objetivo y se queda quieto o se esconde si un centinela mira para ese lado
	espera -= d
	if espera > 0: return
	espera = .3
	var meta: Vector3 = j.salida_
	for m: Dictionary in [j.metas[1], j.metas[0], j.metas[2]]:
		if not m.hecha:
			meta = m.p if m.id != "contar" else j._en(7.5, 8.3)
			break
	var yo := Vector3(j.yo.x, 0, j.yo.z)
	var peligro := false
	for g: Dictionary in j.guardias:
		var v := Vector2(yo.x - g.x, yo.z - g.z)
		if v.length() < j.VE[j.nivel] + .9 and j._se_ve(Vector3(g.x, 0, g.z), yo) and absf(angle_difference(g.ang, atan2(v.x, v.y))) < 1.3: peligro = true
	if peligro:
		if not j.escondido and j.va_a_esconderse.is_empty():
			var mejor := {}
			var n := 5.0
			for e: Dictionary in j.escondites:
				var x := Vector2(e.p.x - yo.x, e.p.z - yo.z).length()
				if x < n: n = x; mejor = e
			if mejor: j.ir(mejor.p)
		return
	if j.escondido and randf() < .6: return
	if Vector2(meta.x - yo.x, meta.z - yo.z).length() > .4: j.ir(meta)
