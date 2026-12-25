extends SceneTree
## godot --headless --path . --script res://pruebas/prueba_reglas.gd -- [batallas por nivel]
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func choque(ta: String, tb: String, mira: int, modo_choque := true, donde := Vector2i(5, 1)) -> Array:
	var e := Reglas.new()
	var a := e.agregar(ta, 0, donde + Vector2i(0, 1 if modo_choque else 3))
	var b := e.agregar(tb, 1, donde)
	b.mira = mira
	var k := Reglas.redondear(Reglas.bajas(a, b, a.pos, modo_choque, a.hombres), b.hombres)
	var queda := b.hombres - k
	if not modo_choque or Reglas.huiria(b, queda):
		return [k, 0]
	return [k, Reglas.redondear(Reglas.bajas(b, a, b.pos, true, queda, true), a.hombres)]


func _init() -> void:
	# Tabla de ejemplos del documento de reglas
	ok(choque("F", "I", 2, false) == [6, 0], "fusileros a infantería")
	ok(choque("F", "I", 2, false, Vector2i(2, 3)) == [3, 0], "fusileros a infantería en bosque")
	ok(choque("A", "F", 2, false) == [8, 0], "cañones a fusileros")
	ok(choque("I", "I", 2) == [13, 7], "infantería de frente")
	ok(choque("I", "I", 1) == [20, 4], "infantería de costado")
	ok(choque("I", "F", 2) == [18, 2], "infantería a fusileros")
	ok(choque("C", "I", 2) == [14, 7], "caballería de frente")
	ok(choque("C", "I", 0) == [28, 0], "caballería por la espalda")
	for t in {"I": 7, "F": 5, "C": 4, "A": 2, "G": 5}.keys():
		var lim: int = {"I": 7, "F": 5, "C": 4, "A": 2, "G": 5}[t]
		var f := Reglas.new().agregar(t, 0, Vector2i.ZERO)
		ok(Reglas.huiria(f, lim) and not Reglas.huiria(f, lim + 1), "umbral de huida " + t)
	# Mapa simétrico y vista igual para los dos lados
	for y in 11:
		for x in 12:
			var c := Vector2i(x, y)
			ok(Reglas.terreno(c) == Reglas.terreno(Vector2i(11, 10) - c), "mapa simétrico %s" % c)
			for y2 in 11:
				for x2 in 12:
					var d := Vector2i(x2, y2)
					ok(Reglas.ve(c, d) == Reglas.ve(d, c) and Reglas.ve(c, d) == Reglas.ve(Vector2i(11, 10) - c, Vector2i(11, 10) - d), "vista %s %s" % [c, d])
	# Movimiento
	var e := Reglas.new()
	var cab := e.agregar("C", 0, Vector2i(2, 5))
	var alc := e.alcanzables(cab)
	ok(alc[Vector2i(3, 5)][1] and not alc.has(Vector2i(1, 5)), "bosque frena, roca no se pisa")
	ok(alc.has(Vector2i(2, 8)) and not alc.has(Vector2i(2, 9)), "caballería mueve tres")
	var can := e.agregar("A", 0, Vector2i(5, 9))
	var obj := e.agregar("I", 1, Vector2i(5, 5))
	ok(e.ataque_posible(can, obj, can.pos, 0) == "tiro" and e.ataque_posible(can, obj, can.pos, 1) == "", "cañón mueve o dispara")
	var fus := e.agregar("F", 0, Vector2i(6, 5))
	ok(e.ataque_posible(fus, obj, fus.pos, 1) == "choque" and e.ataque_posible(fus, obj, fus.pos, 2) == "", "mover una vez y atacar")
	var lejos := e.agregar("I", 1, Vector2i(9, 5))
	ok(e.ataque_posible(fus, lejos, fus.pos, 0) == "", "con enemigo pegado no se dispara")
	# Moral del general
	e = Reglas.new()
	var g := e.agregar("G", 1, Vector2i(5, 1)); g.hombres = 7; g.mira = 0
	var i1 := e.agregar("I", 1, Vector2i(9, 1))
	var at := e.agregar("C", 0, Vector2i(5, 2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var r := e.atacar(at, g, true, rng)
	ok(r.huye and at.pos == Vector2i(5, 1) and at.moral == 2 and i1.moral == 0, "huye el general")
	print("Reglas: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)

	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		for nivel in ["facil", "normal", "dificil"]:
			medir(nivel, int(args[0]))
	quit(1 if fallas else 0)


func medir(nivel: String, n: int) -> void:
	var gana := 0; var rondas := []; var ms := 0.0; var peor := 0.0; var veces := 0; var retiros := 0
	for s in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var e := Reglas.new()
		for x in Rival.FORMACIONES[s % 3]:
			e.agregar(x[0], 1, Vector2i(x[1], x[2]))
		for x in Rival.FORMACIONES[(s / 3) % 3]:
			e.agregar(x[0], 0, Vector2i(11 - x[1], 10 - x[2]))
		var fin := -1
		while fin < 0 and e.medio_turno < 200:
			Rival.turno_imaginado(e, 0, Rival.SUPUESTO, rng, rng)
			fin = e.ganador()
			if fin >= 0: break
			if e.rival_perdido():
				retiros += 1; fin = 0; break
			e.empezar_turno(1)
			var t := Time.get_ticks_usec()
			var p := Rival.pensar(e, 1, nivel, "equilibrado", rng)
			t = Time.get_ticks_usec() - t
			ms += t / 1000.0; peor = maxf(peor, t / 1000.0); veces += 1
			var q := RandomNumberGenerator.new()
			q.seed = p.semilla
			Rival.jugar_fichas(e, 1, p.plan, q, rng)
			fin = e.ganador()
		if fin < 0: print("SIN GANADOR semilla ", s)
		gana += int(fin == 1); rondas.append((e.medio_turno + 1) / 2)
	rondas.sort()
	print("%s: gana el rival %d de %d, rondas (mitad) %d, retiradas %d, piensa %.0f ms (peor %.0f)" % [nivel, gana, n, rondas[n / 2], retiros, ms / veces, peor])
