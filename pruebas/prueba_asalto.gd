extends SceneTree
## Prueba las reglas del asalto y mide cuántas veces cae una ciudad, con las dos partes jugadas por la computadora.
## godot --headless --path . --script res://pruebas/prueba_asalto.gd -- [batallas por caso] [semilla inicial]
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const Campania := preload("res://scripts/campania.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func usar(ciudad: String, defiende := 1, barricadas := 0, espejo := false) -> void:
	Reglas.usar_campo({ciudad = ciudad, defiende = defiende, barricadas = barricadas, plus = 1, espejo = espejo})


func _init() -> void:
	for c: String in Reglas.CIUDADES:
		for barr in 4:
			for d in 2:
				for espejo in [false, true]:
					usar(c, d, barr, espejo)
					revisar(c)
	reglas()
	print("Asalto: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	var args := OS.get_cmdline_user_args()
	if args:
		medir(int(args[0]), int(args[1]) if args.size() > 1 else 0)
	quit(1 if fallas else 0)


func revisar(c: String) -> void:
	ok(Reglas.ANCHO == 12 and Reglas.ALTO == 11, "tamaño de " + c)
	for f: String in Reglas.MAPA:
		ok(f.length() == 12, "ancho de " + c)
	var e := Reglas.entradas()
	ok(e.size() == 2, "dos entradas en " + c)
	var lejos := 10 if Reglas.DEFIENDE == 1 else 0
	for x: Array in e:
		# Se llega a pie sin romper nada, y también tapando cualquier calle
		var est := Reglas.new()
		var f := est.agregar("C", 1 - Reglas.DEFIENDE, Vector2i(5, lejos))
		ok(llega(est, f, x[0]), "se llega a la entrada %s de %s" % [x[0], c])
		ok(x[1].get(Vector2i(5, lejos), 99) >= 8, "la entrada está lejos en " + c)
	for tipos in [["G", "I", "F"], ["G", "I", "I", "F", "F", "C", "C", "A", "A", "I"], ["F", "F", "F", "F", "F", "F", "F", "F"]]:
		var l := Reglas._en_la_ciudad(tipos)
		var vistos := {}
		for i in l.size():
			ok(l[i].x >= 0 and Reglas.en_ciudad(l[i]) and Reglas.puede_pisar(tipos[i], l[i]) and not vistos.has(l[i]), "lugar de defensa en %s: %s" % [c, l])
			vistos[l[i]] = true


func llega(est: Reglas, f: Reglas.Ficha, a: Vector2i) -> bool:
	f.pasos = 40
	var r := {f.pos: true}
	var cola := [f.pos]
	while cola:
		f.pos = cola.pop_front()
		for q: Vector2i in est.alcanzables(f):
			if not r.has(q):
				r[q] = true
				cola.append(q)
	return r.has(a)


func reglas() -> void:
	var rng := RandomNumberGenerator.new()
	usar("valle", 1, 3)
	# Fila 1: casa en 1, campanario en 4. Fila 3: barricadas en 2, 4, 7 y 9. Fila 4: barricadas en 3 y 8
	var e := Reglas.new()
	var inf := e.agregar("I", 0, Vector2i(3, 5))
	var gen := e.agregar("G", 0, Vector2i(11, 5))
	ok(not e.alcanzables(inf).has(Vector2i(3, 4)), "la barricada no se pisa")
	ok(e.alcanzables(gen).has(Vector2i(11, 4)), "el general a pie sube a la azotea")
	Reglas.montar(gen)
	ok(not e.alcanzables(gen).has(Vector2i(11, 4)), "a caballo no sube a la azotea")
	gen.montado = false
	inf.pos = Vector2i(1, 4)
	ok(not e.alcanzables(inf).has(Vector2i(0, 4)) or e.alcanzables(inf)[Vector2i(0, 4)][1], "entrar a una casa frena")
	inf.pos = Vector2i(3, 5)
	ok(e.puede_romper(inf, Vector2i(3, 4), inf.pos, 0) and not e.puede_romper(gen, Vector2i(3, 4), Vector2i(3, 5), 0), "desarma la infantería")
	var copia: Reglas = e.copia()
	copia.romper(copia.fichas[0], Vector2i(3, 4))
	ok(Reglas.terreno(Vector2i(3, 4)) == "X", "lo imaginado no rompe nada")
	ok(e.romper(inf, Vector2i(3, 4)) == "barricada" and Reglas.terreno(Vector2i(3, 4)) == "." and inf.ataco, "barricada desarmada")
	# Casas: el doble contra los tiros y sin costado ni espalda
	var can := e.agregar("A", 0, Vector2i(11, 8))
	var fus := e.agregar("F", 1, Vector2i(11, 4))
	fus.mira = 0
	ok(Reglas.lado(fus, Vector2i(11, 5)) == "frente" and not Reglas.por_la_espalda(fus, can.pos, false), "en la azotea no hay espalda")
	var p := e.puntos(can, fus, false)
	ok(Reglas.sumar(p.defensa) == 3 + Reglas.B_CASA_TIRO + 1 + 1, "defensa en la azotea: %s" % [p.defensa])
	ok(not e.puede_romper(can, fus.pos, can.pos, 0), "a la casa ocupada se le dispara")
	gen.pos = Vector2i(0, 10)
	fus.hombres = 200; fus.inicial = 200
	ok(e.atacar(can, fus, false, rng).rompio == "" and e.atacar(can, fus, false, rng).rompio == "casa" and Reglas.terreno(fus.pos) == "S", "dos cañonazos tiran la casa")
	# Tras la barricada
	usar("valle", 1, 3)
	e = Reglas.new()
	var b := e.agregar("I", 1, Vector2i(3, 3))
	ok(Reglas.tras_barricada(b.pos, Vector2i(3, 6)) and not Reglas.tras_barricada(b.pos, Vector2i(3, 0)), "la barricada tapa de un solo lado")
	# Campanario
	var t := e.agregar("F", 1, Vector2i(4, 1))
	ok(Reglas.alcance_de(t, t.pos) == 5 and Reglas.ve(t.pos, Vector2i(5, 5)) and Reglas.ve(Vector2i(5, 5), t.pos), "el campanario ve todo")
	# Entradas
	var a := e.agregar("C", 0, Vector2i(3, 1))
	ok(e.ganador() == -1, "sigue")
	t.pos = Vector2i(3, 0)
	ok(e.ganador() == -1 and not e.alcanzables(a).has(Vector2i(3, 0)), "el defensor en la entrada la tapa")
	t.pos = Vector2i(4, 1)
	a.pos = Vector2i(3, 0)
	ok(e.ganador() == 0, "pisar la entrada gana")
	e.medio_turno = Reglas.ASALTO * 2
	ok(e.no_entro(), "se acaban las rondas")
	usar("valle", 0)
	ok(not e.no_entro() and Reglas.en_ciudad(Vector2i(5, 10)) and not Reglas.en_ciudad(Vector2i(5, 5)), "del otro lado")
	Reglas.usar_valle()
	ok(e.ganador() == -1, "fuera de un asalto no hay entradas")


## Ejército del jugador de n hombres, con la mezcla de una columna.
func tropa(n: int) -> Array:
	return Campania.fichas_rivales("ejercito", n)


func medir(n: int, desde: int) -> void:
	for x: Array in [["ataca", 160, 160], ["ataca", 160, 120], ["ataca", 220, 180], ["ataca", 280, 260], ["defiende", 120, 180], ["defiende", 200, 180]]:
		var gana := 0; var como := {}; var rondas := 0; var quedan := 0; var ms := 0
		for s in range(desde, desde + n):
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			var c: String = Reglas.CIUDADES.keys()[s % 4]
			var defiendo: bool = x[0] == "defiende"
			usar("capital" if x[2] == 260 else c, 0 if defiendo else 1, 1 + s % 2, s % 3 == 0)
			Reglas.PLUS = 2 if x[2] == 260 else 1
			var est := Reglas.new()
			est.armar({cansados = false, propias = tropa(x[1]), rivales = tropa(x[2]), aguante = Reglas.ASALTO if defiendo else 0})
			var fin := ""
			while fin == "":
				for bando in ([1, 0] if defiendo else [0, 1]):
					if bando == 1 and est.rival_perdido(): fin = "se van"
					elif bando == 1 and est.aguanto(): fin = "aguanta"
					elif bando == 0 and est.no_entro(): fin = "no entra"
					if fin: break
					est.empezar_turno(bando)
					var t := Time.get_ticks_msec()
					var d := Rival.pensar(est, bando, "normal", "equilibrado", rng)
					ms = maxi(ms, Time.get_ticks_msec() - t)
					var q := RandomNumberGenerator.new()
					q.seed = d.semilla
					Rival.jugar_fichas(est, bando, d.plan, q, rng)
					if est.ganador() >= 0:
						var pisa := est.fichas.any(func(f): return f.bando != Reglas.DEFIENDE and Reglas.terreno(f.pos) == "E")
						fin = ("entra" if pisa else "vence") + str(est.ganador())
						break
			gana += int(fin in ["se van", "aguanta", "entra0", "vence0"])
			como[fin] = como.get(fin, 0) + 1
			rondas += est.medio_turno / 2
			quedan += est.hombres_de(0)
		print("%s con %d contra %d: gana %d de %d, %d rondas, le quedan %d en pie, %s, peor turno %d ms" % [x[0], x[1], x[2], gana, n, rondas / n, quedan / n, como, ms])
