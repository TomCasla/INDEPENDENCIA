extends SceneTree
## Prueba las cuentas de la campaña y mide cómo avanza, con las dos partes jugadas por la computadora.
## godot --headless --path . --script res://pruebas/prueba_campania.gd -- [campañas simuladas]
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func _init() -> void:
	Campania.dado.seed = 5
	Campania.ARCHIVO = "user://prueba.sav"
	for t: String in Reglas.ESCARAMUZAS:
		for c in Reglas.ESCARAMUZAS[t].size():
			for espejo in [false, true]:
				Reglas.usar_escaramuza(t, c, espejo)
				var que := "%s %d" % [t, c]
				for y in Reglas.ALTO:
					ok(Reglas.MAPA[y].length() == 8, "ancho " + que)
					for x in Reglas.ANCHO:
						ok(Reglas.MAPA[y][x] == Reglas.MAPA[Reglas.ALTO - 1 - y][Reglas.ANCHO - 1 - x], "campo simétrico " + que)
				ok(not "R" in Reglas.MAPA[1] + Reglas.MAPA[5], "sin rocas donde se ubica la tropa " + que)
				# De un lado al otro hay al menos dos pasos: tapando cualquier casilla del medio se sigue llegando
				for tapon in 8:
					var est := Reglas.new()
					if Reglas.MAPA[3][tapon] != "R": est.agregar("I", 1, Vector2i(tapon, 3))
					var f := est.agregar("I", 0, Vector2i(3, 6))
					f.pasos = 40
					var r := {f.pos: true}
					var cola := [f.pos]
					while cola:
						f.pos = cola.pop_front()
						for q: Vector2i in est.alcanzables(f):
							if not r.has(q):
								r[q] = true
								cola.append(q)
					ok(r.has(Vector2i(4, 0)), "hay dos pasos en " + que)
	for i in 40:
		Campania.nueva("normal")
		var antes: Dictionary = Campania._sortear_campo("monte")
		ok(Campania._sortear_campo("monte").cual != antes.cual, "no repite el campo")
	Campania.nueva("normal")
	var e := Campania.e
	ok(Campania.hombres() == 30 and e.plata == 20 and Campania.fecha() == "1 de septiembre de 1816", "comienzo: " + Campania.fecha())
	# Se llega a todos lados
	var vistos := {"jujuy": true}
	var cola := ["jujuy"]
	while cola:
		for s: Array in Campania.salidas(cola.pop_front()):
			if not vistos.has(s[1]):
				vistos[s[1]] = true
				cola.append(s[1])
	ok(vistos.size() == Campania.LUGARES.size(), "todos los lugares están conectados")
	# Reclutar
	Campania.reclutar(1, 5)
	ok(Campania.hombres() == 30, "sin plata no se recluta")
	e.plata = 1000
	Campania.reclutar(1, 5)
	ok(e.ejercito[1].hombres == 15 and e.plata == 975 and e.voluntarios.jujuy == 35, "reclutar")
	Campania.formar("F")
	ok(e.ejercito.size() == 4 and e.plata == 935, "formar")
	Campania.pasar_uno(2)
	ok(e.ejercito[2].hombres == 9 and e.ejercito[3].hombres == 6, "pasar")
	Campania.juntar(3)
	ok(e.ejercito.size() == 3 and e.ejercito[2].hombres == 15, "juntar")
	Campania.dividir(2)
	ok(e.ejercito.size() == 4 and e.ejercito[2].hombres + e.ejercito[3].hombres == 15, "dividir")
	while Campania.traba_reclutar("I", e.ejercito[1].hombres, 1) == "": Campania.reclutar(1, 1)
	ok(Campania.hombres() == 60, "tope de 60")
	ok(Campania.sumar_gente(5) == 0, "los voluntarios respetan el tope")
	# Cansancio, voluntarios que vuelven y descanso
	Campania.pasar(30)
	ok(Campania.cansancio() == 1 and e.voluntarios.jujuy == 40, "cansada a los 30 días y voluntarios repuestos")
	ok(Campania.pasar(20) > 0 and Campania.cansancio() == 2, "agotada, desertan")
	Campania.descansar()
	ok(Campania.cansancio() == 0, "descansar")
	# Pelea perdida: vuelve al origen con 20 como mínimo
	Campania.nueva("normal")
	e = Campania.e
	Campania.salir(3)
	ok(Campania.viaje.evento.clase == "bandidos" and Campania.viaje.hasta == "ledesma", "la partida conocida aparece")
	Campania.preparar_pelea()
	Campania.cerrar_pelea("pierde", [{pie = 0, huidos = 2, caidos = 8}, {pie = 0, huidos = 1, caidos = 9}, {pie = 0, huidos = 2, caidos = 8}])
	ok(e.lugar == "jujuy" and Campania.hombres() == 20 and e.dia == 2, "derrota: %d hombres en %s" % [Campania.hombres(), e.lugar])
	# Pelea ganada
	Campania.nueva("normal")
	e = Campania.e
	Campania.salir(3)
	var n: int = Campania.viaje.evento.hombres
	Campania.preparar_pelea()
	Campania.cerrar_pelea("gana", [{pie = 10, huidos = 0, caidos = 0}, {pie = 4, huidos = 0, caidos = 6}, {pie = 0, huidos = 2, caidos = 8}])
	ok(e.lugar == "ledesma" and Campania.hombres() == 23 and e.plata == 20 + Campania.PAGA * n and Campania.partida_en(3).is_empty(), "victoria")
	# Guardado
	Campania.guardar()
	var antes := e.duplicate(true)
	Campania.e = {}
	ok(Campania.cargar() and Campania.e == antes, "guardar y cargar")
	Campania.guardar(2)
	Campania.e.plata = 999
	Campania.guardar()
	ok(Campania.resumen(2) == "Ledesma, 3 de septiembre de 1816, 23 hombres", "resumen: " + Campania.resumen(2))
	ok(Campania.cargar(2) and Campania.e.plata != 999 and Campania.cargar() and Campania.e.plata != 999, "cargar otra partida la vuelve la actual")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campania.archivo(2)))
	ok(Campania.resumen(2) == "" and not Campania.cargar(2), "partida vacía")
	print("Campaña: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	var args := OS.get_cmdline_user_args()
	if args:
		medir(int(args[0]))
	quit(1 if fallas else 0)


## Juega una escaramuza sola y devuelve [resultado, filas].
func pelear(semilla: int) -> Array:
	var p := Campania.pelea
	Reglas.usar_escaramuza(p.campo.terreno, p.campo.cual, p.campo.espejo)
	var est := Reglas.new()
	est.escaramuza = true
	est.cansados = p.cansados
	for bando in 2:
		var l: Array = p.propias if bando == 0 else p.rivales
		for i in l.size():
			var x: int = Reglas.ANCHO / 2 + (i + 1) / 2 * (-1 if i % 2 else 1)
			var f := est.agregar(l[i].tipo, bando, Vector2i(x if bando == 0 else Reglas.ANCHO - 1 - x, Reglas.ALTO - 2 if bando == 0 else 1), l[i].hombres)
			if bando == 1 and p.clase == "bandidos": f.huye = .5
			if (bando == 0 and est.cansados) or (bando == 1 and p.clase == "dispersos"): f.moral = 0
	var todas := est.fichas.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	while est.ganador() < 0 and est.medio_turno < 120:
		for bando in 2:
			if bando == 1 and est.rival_perdido():
				return ["gana", filas(est, todas, p)]
			est.empezar_turno(bando)
			var d := Rival.pensar(est, bando, "normal", "equilibrado", rng)
			var q := RandomNumberGenerator.new()
			q.seed = d.semilla
			Rival.jugar_fichas(est, bando, d.plan, q, rng)
			if est.ganador() >= 0: break
	return ["gana" if est.ganador() == 0 else ("pierde" if est.ganador() == 1 else "retirada"), filas(est, todas, p)]


func filas(est: Reglas, todas: Array, p: Dictionary) -> Array:
	var r := []
	for i in p.propias.size():
		var f: Reglas.Ficha = todas[i]
		var vive := est.fichas.has(f)
		r.append({pie = f.hombres if vive else 0, huidos = 0 if vive else f.hombres, caidos = f.inicial - f.hombres})
	return r


func medir(n: int) -> void:
	var dias := []; var peleas := 0; var ganadas := 0; var rondas := 0; var llegaron := 0
	for s in n:
		Campania.nueva("normal")
		Campania.dado.seed = s
		var e := Campania.e
		var mias := 0
		while mias < 25 and Campania.hombres() < 50:
			if Campania.cansancio(): Campania.descansar()
			# Va adonde se sabe que hay pelea y, si no, a cualquier lado
			var l := Campania.salidas(e.lugar)
			var con := l.filter(func(x): return not Campania.partida_en(x[0]).is_empty())
			if con: l = con
			Campania.salir(l[Campania.dado.randi() % l.size()][0])
			var ev: Dictionary = Campania.viaje.evento
			if ev.has("hombres"):
				Campania.preparar_pelea()
				var r := pelear(s * 100 + mias)
				mias += 1; peleas += 1; ganadas += int(r[0] == "gana")
				Campania.cerrar_pelea(r[0], r[1])
			else:
				if ev.get("clase") == "voluntarios": Campania.sumar_gente(5)
				Campania.llegar()
			var vueltas := 0
			while vueltas < 60 and Campania.traba_reclutar("I", 0, 1) == "":
				vueltas += 1
				Campania.reclutar(1 + vueltas % (e.ejercito.size() - 1), 1)
		if Campania.hombres() >= 50:
			llegaron += 1
			dias.append([mias, int(e.dia)])
	dias.sort()
	print("%d campañas: llegan a 50 hombres %d. Peleas ganadas %d de %d. [peleas, días]: %s" % [n, llegaron, ganadas, peleas, dias])
