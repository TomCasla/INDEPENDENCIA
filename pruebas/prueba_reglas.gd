extends SceneTree
## godot --headless --path . --script res://pruebas/prueba_reglas.gd -- [batallas por nivel] [nivel]
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


## Bajas esperadas [defensor, atacante] de dos fichas completas en terreno abierto.
func pelea(ta: String, tb: String, mira: int, modo_choque := true, donde := Vector2i(5, 1)) -> Array:
	var e := Reglas.new()
	var a := e.agregar(ta, 0, donde + Vector2i(0, 1 if modo_choque else 3))
	var b := e.agregar(tb, 1, donde)
	b.mira = mira
	b.movidos = 1
	var k := e.bajas(a, b, modo_choque)
	return [Reglas.redondear(k.x, b.hombres), Reglas.redondear(k.y, a.hombres) if k.y > 0 else 0]


func _init() -> void:
	# Quién pierde qué
	for x in [["I", "I", 2, true], ["I", "I", 1, true], ["I", "I", 0, true], ["I", "F", 2, true], ["F", "I", 2, true],
			["C", "I", 2, true], ["C", "I", 1, true], ["C", "I", 0, true], ["C", "F", 2, true], ["I", "C", 2, true], ["C", "A", 2, true],
			["F", "F", 2, false], ["F", "F", 0, false], ["F", "I", 2, false], ["A", "F", 2, false], ["A", "I", 2, false]]:
		print("  %s a %s %s %s: %s" % [x[0], x[1], "choque" if x[3] else "fuego", ["espalda", "costado", "frente"][x[2]], pelea(x[0], x[1], x[2], x[3])])
	var parejo := pelea("I", "I", 2)
	ok(parejo[0] > parejo[1] and parejo[1] >= parejo[0] * .8, "atacar primero da una ventaja leve")
	ok(pelea("I", "I", 0)[1] == 0 and pelea("F", "F", 0, false)[1] == 0, "por la espalda no hay respuesta")
	ok(pelea("I", "I", 1)[1] > 0, "de costado sí hay respuesta")
	var ff := pelea("F", "F", 2, false)
	ok(ff[1] > 0 and ff[1] * 2 < ff[0], "los fusileros contestan con mucho menos")
	ok(pelea("F", "A", 2, false)[1] == 0 and pelea("F", "I", 2, false)[1] == 0, "cañones e infantería no contestan el fuego")
	# El ejemplo del usuario: un defensor con bonificadores le gana al que ataca
	var ej := Reglas.new()
	var ea := ej.agregar("I", 0, Vector2i(5, 2))
	var eb := ej.agregar("I", 1, Vector2i(5, 1))
	eb.moral = 2
	ej.agregar("G", 1, Vector2i(5, 0))
	var ek := ej.bajas(ea, eb, true)
	ok(Reglas.sumar(ej.puntos(ea, eb, true).defensa) == 9 and ek.y > ek.x, "gana el defensor con bonificadores")
	for t in {"I": 7, "F": 5, "C": 4, "A": 2, "G": 5}.keys():
		var lim: int = {"I": 7, "F": 5, "C": 4, "A": 2, "G": 5}[t]
		var f := Reglas.new().agregar(t, 0, Vector2i.ZERO)
		ok(Reglas.huiria(f, lim) and not Reglas.huiria(f, lim + 1), "umbral de huida " + t)
	# Grandes y chicas: 20 contra dos de 10, y 30 fusileros contra 10
	var gr := Reglas.new()
	var g1 := gr.agregar("I", 0, Vector2i(5, 2), 10)
	var g2 := gr.agregar("I", 1, Vector2i(5, 1), 20)
	g2.movidos = 1
	var antes := gr.bajas(g1, g2, true)
	ok(is_equal_approx(antes.x, 4.0) and is_equal_approx(antes.y, 5.4), "de la grande contestan 15: %s" % antes)
	g2.recibidos = 1
	ok(is_equal_approx(gr.bajas(g1, g2, true).y, 2.7) and is_equal_approx(gr.bajas(g1, g2, true).x, 4.0), "a la segunda carga contesta la mitad")
	ok(gr.copia().fichas[1].recibidos == 1, "la copia recuerda los ataques recibidos")
	gr.empezar_turno(0)
	ok(g2.recibidos == 0, "en el turno siguiente contesta entera")
	var gf := Reglas.new()
	var f1 := gf.agregar("F", 0, Vector2i(5, 4), 30)
	var f2 := gf.agregar("F", 1, Vector2i(5, 1), 10)
	f2.movidos = 1
	ok(gf.bajas(f1, f2, false).x < 6, "30 fusileros no borran a 10 de una descarga")
	# Azar: entre iguales gana cualquiera; con ventaja clara, casi siempre el mejor
	var dado := RandomNumberGenerator.new()
	dado.seed = 3
	for x in [["I", 2, 1, .25, .5], ["I", 1, 1, 0.0, .05], ["C", 2, 1, .0, .02]]:
		var pierde := 0
		for _i in 2000:
			var z := Reglas.new()
			var za := z.agregar(x[0], 0, Vector2i(5, 2))
			var zb := z.agregar("I", 1, Vector2i(5, 1))
			zb.mira = x[1]; zb.movidos = 1
			var zr := z.atacar(za, zb, true, dado)
			pierde += int(zr.respuesta >= zr.caidos)
		print("  %s a I %s: el que ataca pierde igual o más hombres %.0f %%" % [x[0], ["espalda", "costado", "frente"][x[1]], pierde / 20.0])
		ok(pierde >= x[3] * 2000 and pierde <= x[4] * 2000, "azar de %s" % [x])
	# Diagonales
	var dg := Reglas.new()
	var d1 := dg.agregar("F", 0, Vector2i(6, 2))
	var d2 := dg.agregar("I", 1, Vector2i(5, 1))
	ok(dg.ataque_posible(d1, d2, d1.pos, 0) == "choque", "se choca en diagonal y pegado no se dispara")
	ok(Reglas.lado(d2, d1.pos) == "frente" and Reglas.lado(d2, Vector2i(6, 0)) == "costado" and Reglas.lado(d2, Vector2i(5, 0)) == "espalda", "lados en diagonal")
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
	ok(alc[Vector2i(4, 7)][0] == 2, "la diagonal cuesta un movimiento")
	var cerco := Reglas.new()
	var enc := cerco.agregar("I", 0, Vector2i(5, 9))
	cerco.agregar("I", 1, Vector2i(5, 8)); cerco.agregar("I", 1, Vector2i(6, 9))
	ok(not cerco.alcanzables(enc).has(Vector2i(6, 8)), "no se cuela entre dos fichas en diagonal")
	ok(cerco.alcanzables(enc)[Vector2i(4, 8)][0] == 1, "diagonal libre")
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
	# Mover y atacar de una
	e = Reglas.new()
	var ca := e.agregar("C", 0, Vector2i(5, 9))
	var bl := e.agregar("F", 1, Vector2i(5, 6))
	bl.mira = 0
	var op := e.mejor_ataque(ca, bl, e.alcanzables(ca))
	ok(op.get("desde") == Vector2i(5, 7) and op.modo == "choque", "elige pegar por la espalda")
	ok(e.peligros(bl, bl.pos) == [ca] and e.peligros(bl, Vector2i(5, 1)).is_empty(), "peligro en una casilla")
	print("Reglas: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)

	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		for nivel in ([args[1]] if args.size() > 1 else ["facil", "normal", "dificil"]):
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
