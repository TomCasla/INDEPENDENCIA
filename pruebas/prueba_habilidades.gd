extends SceneTree
## Prueba las habilidades del general: el árbol, la experiencia, el guardado y lo que hace cada una en la batalla.
## godot --headless --path . --script res://pruebas/prueba_habilidades.gd -- [batallas] [habilidades separadas por comas]
## Con un número, mide cuánto se gana en batallas parejas 7 contra 7 sin habilidades o con las que se digan.
const Campania := preload("res://scripts/campania.gd")
const Habilidades := preload("res://scripts/habilidades.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


## Una pelea en campo abierto con esas habilidades: general, infantería, fusileros y cañones contra infantería y fusileros.
func pelea(habilidades: Array, cansados := false) -> Reglas:
	Reglas.usar_campo({guiada = true})
	var e := Reglas.new()
	e.armar({cansados = cansados, habilidades = habilidades, propias = [{tipo = "G", hombres = 20, pos = Vector2i(3, 5)}, {tipo = "I", hombres = 30, pos = Vector2i(4, 3)},
		{tipo = "F", hombres = 24, pos = Vector2i(6, 5)}, {tipo = "A", hombres = 12, pos = Vector2i(1, 6)}],
		rivales = [{tipo = "I", hombres = 30, pos = Vector2i(4, 2)}, {tipo = "F", hombres = 24, pos = Vector2i(6, 2)}]})
	e.empezar_turno(0)
	return e


func total(l: Array) -> int:
	return Reglas.sumar(l)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args:
		medir(int(args[0]), args[1].split(",") if args.size() > 1 and args[1] else [])
		quit()
		return
	arbol()
	campania()
	batalla()
	print("Habilidades: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	quit(1 if fallas else 0)


func arbol() -> void:
	var por_nivel := [0, 0, 0, 0]
	for k: String in Habilidades.TODAS:
		var h: Dictionary = Habilidades.TODAS[k]
		por_nivel[h.nivel] += 1
		for d: String in h.desde:
			ok(Habilidades.TODAS[d].nivel == h.nivel - 1, "%s sale del nivel anterior" % k)
	ok(por_nivel == [1, 2, 4, 3], "niveles %s" % [por_nivel])
	ok(Habilidades.traba("voz", [], 9999) != "" and Habilidades.traba("arenga", [], 49) != "" and Habilidades.traba("arenga", [], 50) == "", "trabas")
	ok(not Habilidades.puede_alguna([], 49) and Habilidades.puede_alguna([], 50) and not Habilidades.puede_alguna(["arenga"], 50), "avisa cuando alcanza")
	# Gastando siempre en la más barata se aprenden todas
	var tiene := []
	while tiene.size() < 10:
		var l := Habilidades.TODAS.keys().filter(func(k): return Habilidades.traba(k, tiene, 9999) == "")
		if l.is_empty(): break
		tiene.append(l[0])
	ok(tiene.size() == 10, "se pueden aprender todas")
	ok(Habilidades.experiencia("gana", 100, 60) == 100 and Habilidades.experiencia("gana", 100, 60, true, true) == 150 and Habilidades.experiencia("gana", 100, 60, false, true) == 50, "experiencia al ganar")
	ok(Habilidades.experiencia("pierde", 100, 30) == 30 and Habilidades.experiencia("retirada", 100, 0) == 0 and Habilidades.experiencia("retirada", 100, -5) == 0, "experiencia al perder")


func pelear_campania(caidos: int, como := "gana", quedan := 0) -> void:
	Campania.viaje = {desde = "jujuy", hasta = "jujuy", dias = 0, terreno = "lomas", evento = {clase = "bandidos", k = 1.0, hombres = 30}}
	Campania.preparar_pelea()
	Campania.cerrar_pelea(como, Campania.pelea.propias.map(func(f): return {pie = f.hombres - caidos, huidos = 0, caidos = caidos}), false, quedan)


func campania() -> void:
	Campania.ARCHIVO = "user://prueba-hab-%d.sav" % OS.get_process_id()
	Campania.nueva("normal")
	var e := Campania.e
	pelear_campania(0)
	ok(e.experiencia == 30 and "30" in Campania.novedad.texto and Campania.pelea.is_empty(), "suma al ganar")
	pelear_campania(0, "retirada", 20)
	ok(e.experiencia == 40, "retirarse suma solo por las bajas")
	pelear_campania(0, "retirada", 30)
	ok(e.experiencia == 40 and not "experiencia" in Campania.novedad.texto, "retirarse sin pelear no suma")
	Campania.aprender("arenga")
	ok(e.experiencia == 40 and e.habilidades.is_empty(), "no alcanza")
	pelear_campania(0)
	ok("le alcanza" in Campania.novedad.texto, "avisa")
	Campania.aprender("arenga")
	ok(e.experiencia == 20 and e.habilidades == ["arenga"], "aprende")
	ok(Campania.cargar() and Campania.e.habilidades == ["arenga"] and Campania.e.experiencia == 20, "se guarda")
	e = Campania.e
	Campania.preparar_prologo("normal")
	ok(not Campania.pelea.has("habilidades"), "el prólogo va sin habilidades")
	# Cirujano: con 10 caídos por unidad vuelven 7 en vez de 5
	for x: Array in [[[], 45], [["arenga", "cirujano"], 51]]:
		e.habilidades = x[0]
		e.ejercito = [{tipo = "G", hombres = 20}, {tipo = "I", hombres = 20}, {tipo = "F", hombres = 20}]
		pelear_campania(10)
		ok(Campania.hombres() == x[1], "cirujano %s: %d" % [x[0], Campania.hombres()])
	# Una partida de antes de las habilidades
	e.victorias = 5
	e.erase("experiencia"); e.erase("habilidades")
	Campania.guardar()
	ok(Campania.cargar() and Campania.e.experiencia == 300 and Campania.e.habilidades == [], "partida anterior")


func batalla() -> void:
	var todas: Array = Habilidades.TODAS.keys()
	# Sin habilidades nada cambia
	var e := pelea([])
	ok(e.fichas.all(func(f): return f.moral == 1 and f.huye == Reglas.HUYE) and e.radio(0) == 2, "sin habilidades")
	# Las que valen siempre, solo para el jugador
	e = pelea(["voz", "veteranos", "leyenda"])
	ok(e.radio(0) == 3 and e.radio(1) == 2, "voz de mando")
	ok(e.general_cerca(e.fichas[2]) and not pelea([]).general_cerca(pelea([]).fichas[2]), "voz de mando a 3 casillas")
	for f in e.fichas:
		ok(f.moral == (2 if f.bando == 0 and f.tipo in ["G", "I"] else 1) and f.huye == (.15 if f.bando == 0 else .25), "leyenda y veteranos en %s" % f.tipo)
	ok(pelea(["leyenda"], true).fichas[0].moral == 1 and pelea([], true).fichas[0].moral == 0, "leyenda con la tropa cansada")
	# Una orden por turno y cada una una vez
	e = pelea(todas)
	var inf := e.fichas[1]; var fus := e.fichas[2]; var can := e.fichas[3]; var r_inf := e.fichas[4]; var r_fus := e.fichas[5]
	var antes := total(e.puntos(inf, r_inf, true).ataque)
	var de_tiro := total(e.puntos(fus, r_fus, false).ataque)
	ok(e.ordenar("carga").size() == 3 and total(e.puntos(inf, r_inf, true).ataque) == antes + 2 and total(e.puntos(fus, r_fus, false).ataque) == de_tiro, "a la carga")
	ok(total(e.puntos(r_inf, inf, true).ataque) == total(pelea(todas).puntos(r_inf, inf, true).ataque), "la carga no ayuda al rival")
	ok(e.ordenar("descarga").is_empty() and e.traba_orden("descarga") != "", "una orden por turno")
	var c: Reglas = e.copia()
	ok(c.orden == "carga" and total(c.puntos(c.fichas[1], c.fichas[4], true).ataque) == antes + 2, "la copia del rival sabe de la orden")
	e.empezar_turno(1)
	ok(e.orden == "", "la carga vence en el turno del rival")
	e.empezar_turno(0)
	ok(e.traba_orden("carga") != "" and e.traba_orden("descarga") == "", "cada una una sola vez")
	ok(e.ordenar("descarga").size() == 2 and total(e.puntos(fus, r_fus, false).ataque) == de_tiro + 2, "descarga cerrada")
	# Ni un paso atrás dura todo el turno del rival
	e.empezar_turno(1); e.empezar_turno(0)
	var defiende := total(e.puntos(r_inf, inf, true).defensa)
	e.ordenar("firmes")
	e.empezar_turno(1)
	ok(total(e.puntos(r_inf, inf, true).defensa) == defiende + 2, "ni un paso atrás")
	e.empezar_turno(0)
	ok(total(e.puntos(r_inf, inf, true).defensa) == defiende, "vence en el turno propio")
	# Paso redoblado suma un paso y después lo saca
	ok(e.ordenar("redoblado").size() == 4 and inf.pasos == 3 and can.pasos == 2 and r_inf.pasos == 2, "paso redoblado")
	e.empezar_turno(1)
	ok(inf.pasos == 2 and can.pasos == 1, "el paso de más dura un turno")
	e.empezar_turno(0)
	# Una vez más
	ok(e.traba_orden("otra", inf) != "" and e.traba_orden("otra") != "" and e.traba_orden("otra", r_inf) != "", "una vez más pide una que ya atacó")
	inf.ataco = true; inf.movidos = 2
	ok(e.ordenar("otra", inf) == [inf] and not inf.ataco and e.alcanzables(inf).size() > 1, "una vez más")
	# Arenga: a tres casillas y sin pasarse
	e = pelea(["arenga"])
	e.fichas[1].moral = 0
	ok(e.ordenar("arenga").size() == 4 and e.fichas[1].moral == 1 and e.fichas[2].moral == 2, "arenga")
	e = pelea(["arenga"])
	for f in e.fichas: f.moral = 2
	ok(e.traba_orden("arenga") != "" and not "arenga" in e.dadas, "la arenga no se gasta si no sirve")
	# Sin general no hay órdenes
	e = pelea(todas)
	e.fichas.remove_at(0)
	ok(Habilidades.ordenes(todas).all(func(k): return e.traba_orden(k, e.fichas[0]) != ""), "sin general no hay órdenes")
	ok(Habilidades.ordenes(todas) == ["arenga", "descarga", "carga", "firmes", "redoblado", "otra"], "órdenes")


## Juega el turno propio dando la orden que más sirva, con un criterio simple.
func turno(e: Reglas, rng: RandomNumberGenerator) -> void:
	e.empezar_turno(0)
	var llegan := {"tiro": 0, "choque": 0}
	for f in e.fichas:
		if f.bando: continue
		var alc := e.alcanzables(f)
		for b in e.fichas:
			var op := e.mejor_ataque(f, b, alc) if b.bando == 1 else {}
			if op:
				llegan[op.modo] += 1
				break
	for x: Array in [["arenga", llegan.tiro + llegan.choque >= 2], ["carga", llegan.choque >= 3], ["descarga", llegan.tiro >= 2], ["redoblado", llegan.choque in [1, 2]]]:
		if x[0] in e.habilidades and x[1] and e.traba_orden(x[0]) == "": e.ordenar(x[0])
	for u in Rival.orden(e, 0, rng):
		if e.ganador() >= 0: return
		if not e.fichas.has(u): continue
		for vez in 2:
			var d := Rival.decidir(e, u, Rival.SUPUESTO, rng)
			e.mover(u, d.alcanza, d.hasta)
			if not d.blanco:
				Rival.mirar_al_mas_cercano(e, u)
				break
			e.atacar(u, d.blanco, d.choque, rng)
			if not e.fichas.has(u) or not u.tipo in ["C", "A", "F"] or not "otra" in e.habilidades or e.traba_orden("otra", u): break
			e.ordenar("otra", u)
	if "firmes" in e.habilidades and e.traba_orden("firmes") == "" and llegan.tiro + llegan.choque >= 2: e.ordenar("firmes")


func medir(n: int, habilidades: Array) -> void:
	Reglas.usar_valle()
	var gana := 0
	var quedan := 0
	for s in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var e := Reglas.new()
		e.armar({cansados = false, habilidades = habilidades,
			propias = Rival.FORMACIONES[(s / 3) % 3].map(func(x): return {tipo = x[0], hombres = Reglas.TIPOS[x[0]].hombres, pos = Vector2i(11 - x[1], 10 - x[2])}),
			rivales = Rival.FORMACIONES[s % 3].map(func(x): return {tipo = x[0], hombres = Reglas.TIPOS[x[0]].hombres, pos = Vector2i(x[1], x[2])})})
		while e.ganador() < 0 and e.medio_turno < 200:
			turno(e, rng)
			if e.ganador() >= 0 or e.rival_perdido(): break
			e.empezar_turno(1)
			var p := Rival.pensar(e, 1, "normal", "equilibrado", rng)
			var q := RandomNumberGenerator.new()
			q.seed = p.semilla
			Rival.jugar_fichas(e, 1, p.plan, q, rng)
		gana += int(e.ganador() == 0 or e.rival_perdido())
		quedan += e.hombres_de(0)
	print("%-60s gana %3d de %d, le quedan %d hombres" % [",".join(habilidades) if habilidades else "ninguna", gana, n, quedan / n])
