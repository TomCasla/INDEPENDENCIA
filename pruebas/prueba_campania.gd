extends SceneTree
## Prueba las cuentas de la campaña y mide cómo avanza, con las dos partes jugadas por la computadora.
## godot --headless --path . --script res://pruebas/prueba_campania.gd -- [campañas simuladas]
## Con dos números, desde y hasta qué semilla simula los contratos hasta ser coronel.
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


## Que estén todas, cada una en una casilla suya que pueda pisar.
func entran(est: Reglas, n: int, donde: String) -> void:
	var usadas := {}
	for f in est.fichas:
		if f.pos.x >= 0 and f.pos.x < Reglas.ANCHO and f.pos.y >= 0 and f.pos.y < Reglas.ALTO and Reglas.puede_pisar(f.tipo, f.pos): usadas[f.pos] = true
	ok(usadas.size() == n, "%s: %d de %d ubicadas" % [donde, usadas.size(), n])


func revisar_climas() -> void:
	Campania.nueva("normal")
	var salen := {}
	for dia in 365:
		Campania.e.dia = dia
		var mes: int = Time.get_date_dict_from_unix_time(Campania._unix(dia)).month
		for t: String in Campania.CLIMAS:
			for azar in [0.0, .2, .3, .6, .99]:
				var c := Campania.clima(t, azar)
				ok(c in ["sol", "lluvia", "nieve"], "clima conocido: " + c)
				ok(c != "nieve" or t == "puna", "nieva solo cerca de la cordillera")
				salen["%s %s %s" % [t, "invierno" if mes in [6, 7, 8] else "verano" if mes in [12, 1, 2] else "", c]] = true
	for k in ["puna invierno nieve", "monte verano lluvia", "lomas verano lluvia", "llano verano lluvia", "llano verano sol"]:
		ok(salen.has(k), "falta el clima " + k)
	for l: String in Campania.LUGARES:
		ok(Campania._campo_ciudad(l).clima in (["sol", "lluvia", "nieve"] if l == "potosi" else ["sol", "lluvia"]), "clima en " + l)


func _init() -> void:
	Campania.dado.seed = 5
	Campania.ARCHIVO = "user://prueba-%d.sav" % OS.get_process_id()
	revisar_climas()
	Campania.dado.seed = 5
	var a_mano := {}
	for t: String in Reglas.ESCARAMUZAS:
		for m: String in Reglas.MEDIDAS:
			var l := Reglas.campos(t, m)
			ok(l.size() >= 2, "hay de donde elegir: %s %s" % [t, m])
			for c: Dictionary in l:
				revisar_campo(c, Reglas.MEDIDAS[m])
				if c.has("escenario"): a_mano[c.escenario] = true
			for i in 20:
				Campania.nueva("normal")
				var antes: Dictionary = Campania._sortear_campo(t, m)
				var luego: Dictionary = Campania._sortear_campo(t, m)
				ok([luego.get("cual"), luego.get("escenario")] != [antes.get("cual"), antes.get("escenario")], "no repite el campo")
				Reglas.usar_campo(Campania._sortear_campo(t, m, true))
				ok(not "W" in "".join(Reglas.MAPA), "emboscada sin ríos")
	ok(a_mano.size() == Reglas.ESCENARIOS.size(), "todos los escenarios pueden tocar")
	for x: Array in [[2, 20, "chico"], [6, 99, "chico"], [6, 100, "mediano"], [9, 90, "mediano"], [10, 90, "grande"], [12, 200, "grande"], [14, 250, "enorme"], [11, 330, "enorme"]]:
		ok(Reglas.medida(x[0], x[1]) == x[2], "medida: %s" % [x])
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
	ok(vistos.size() == 13 and Campania.LUGARES.size() == 23, "todos los lugares patriotas están conectados")
	# Reclutar
	Campania.reclutar(1, 7)
	ok(Campania.hombres() == 30, "sin plata no se recluta")
	e.plata = 1000
	Campania.reclutar(1, 5)
	ok(e.ejercito[1].hombres == 15 and e.plata == 985 and e.voluntarios.jujuy == 35, "reclutar")
	Campania.formar("F")
	ok(e.ejercito.size() == 4 and e.plata == 960, "formar")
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
	expediciones()
	contratos()
	print("Campaña: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		# Solo los contratos, de una semilla a otra: así se reparte en varios procesos
		medir_contratos(int(args[0]), int(args[1]))
	elif args:
		medir(int(args[0]))
		medir_expedicion(int(args[0]))
	quit(1 if fallas else 0)


## Cada campo es parejo para los dos bandos y no se puede tapar con una sola unidad.
func revisar_campo(campo: Dictionary, lados: Vector2i) -> void:
	for espejo in [false, true]:
		campo.espejo = espejo
		Reglas.usar_campo(campo)
		var que := str(campo)
		ok(Vector2i(Reglas.ANCHO, Reglas.ALTO) == lados, "tamaño " + que)
		for y in Reglas.ALTO:
			ok(Reglas.MAPA[y].length() == Reglas.ANCHO, "ancho " + que)
			for x in Reglas.ANCHO:
				ok(Reglas.MAPA[y][x] == Reglas.MAPA[Reglas.ALTO - 1 - y][Reglas.ANCHO - 1 - x], "campo simétrico " + que)
		for t in ["R", "W", "H"]:
			ok(not t in Reglas.MAPA[0] + Reglas.MAPA[1] + Reglas.MAPA[Reglas.ALTO - 2] + Reglas.MAPA[Reglas.ALTO - 1], "sin rocas donde se ubica la tropa " + que)
		# De un lado al otro hay al menos dos pasos: tapando cualquier casilla se sigue llegando
		for k in Reglas.ANCHO * (Reglas.ALTO - 4):
			var tapon := Vector2i(k % Reglas.ANCHO, 2 + k / Reglas.ANCHO)
			var tapado := {tapon: true}
			var r := {Vector2i(3, Reglas.ALTO - 1): true}
			var cola := r.keys()
			while cola:
				var p: Vector2i = cola.pop_back()
				for d: Vector2i in Reglas.PASOS:
					var q := p + d
					if not Reglas.adentro(q) or r.has(q) or q == tapon or not Reglas.puede_pisar("C", q):
						continue
					if d.x != 0 and d.y != 0 and Reglas._tapada(Vector2i(q.x, p.y), tapado) and Reglas._tapada(Vector2i(p.x, q.y), tapado):
						continue
					r[q] = true
					cola.append(q)
			ok(r.has(Vector2i(4, 0)), "hay dos pasos en " + que)


## Una tropa de capitán para probar: n hombres repartidos, con jefe.
func capitan(lugar := "humahuaca") -> Dictionary:
	Campania.nueva("normal")
	var e := Campania.e
	e.jefe = "Güemes"; e.grado = 1; e.lugar = lugar; e.ataque = 99999
	e.ejercito = [{tipo = "G", hombres = 20, cat = 1, exp = 3.0}, {tipo = "I", hombres = 40, cat = 1, exp = 3.0}, {tipo = "F", hombres = 25, cat = 1, exp = 3.0}, {tipo = "C", hombres = 25, cat = 1, exp = 3.0}, {tipo = "A", hombres = 10, cat = 1, exp = 3.0}]
	return e


func expediciones() -> void:
	# Al presentarse: plata, grado, caballería y cañones
	Campania.nueva("normal")
	var e := Campania.e
	ok(Campania.traba_formar("C") == "Recién con un general", "sin jefe no hay caballería")
	ok(Campania.zonas_de_expedicion() == ["alrededores"], "desde Jujuy, los alrededores")
	e.lugar = "salta"
	e.ejercito[1].hombres = 30
	Campania.firmar()
	ok(e.grado == 1 and e.plata == 470 and Campania.tope() == 170 and e.regalo.C == 20, "ascenso a capitán")
	# Para las cuentas que siguen, sin los jinetes que regala Güemes y con 600 pesos
	e.ejercito = e.ejercito.filter(func(f): return f.tipo != "C")
	e.plata = 620
	Campania.formar("A")
	ok(e.plata == 350 and e.ejercito[-1].tipo == "A", "batería: %d" % e.plata)
	ok(Campania.traba_formar("A") != "" and not Campania.puede_dividir(3), "una sola batería")
	Campania.formar("C"); Campania.formar("C")
	ok(e.plata == 270 and Campania.traba_formar("C") != "", "dos de caballería")
	e.plata = 1000
	Campania.reclutar(3, 20)
	ok(e.ejercito[3].hombres == 5, "tope de artilleros")
	e.lugar = "metan"
	ok(Campania.traba_reclutar("C", 5, 1) == "Solo en las ciudades" and Campania.zonas_de_expedicion() == [], "Metán")
	# Días, preguntas y desgaste
	e = capitan()
	Campania.dado.seed = 9
	var eventos := {}
	var dias := 0
	for i in 120:
		e = capitan()
		Campania.salir_expedicion("territorio")
		var r := Campania.avanzar()
		dias += r.dias
		ok(r.dias <= 10 and e.dia == r.dias and e.expedicion.dias == r.dias, "días")
		var c: String = Campania.viaje.evento.clase if Campania.viaje else "nada"
		eventos[c] = eventos.get(c, 0) + 1
		if c != "nada":
			var ev: Dictionary = Campania.viaje.evento
			ok(ev.hombres >= Campania.RIVALES[c].piso and ev.hombres <= Campania.RIVALES[c].tope, "tamaño de " + c)
			ok(c != "emboscada" or ev.descubierta, "la caballería descubre la emboscada")
			for esperar in [false, true]:
				Campania.preparar_pelea(esperar)
				var n := 0
				for f: Dictionary in Campania.pelea.rivales:
					n += f.hombres
					ok(f.hombres > 0 and f.hombres <= 50 and (f.tipo != "A" or f.hombres <= 20), "ficha rival de %s: %s" % [c, f])
				ok(n == ev.hombres, "suma de rivales")
				Reglas.usar_campo(Campania.pelea.campo)
				for emb in [false, true]:
					Campania.pelea.emboscada = emb
					var est := Reglas.new()
					est.armar(Campania.pelea)
					var donde := {}
					for f in est.fichas:
						ok(Reglas.adentro(f.pos) and Reglas.terreno(f.pos) != "R" and not donde.has(f.pos), "lugar de " + c)
						donde[f.pos] = true
	print("Primeros 10 días en territorio realista: ", eventos)
	e = capitan()
	e.sin_descanso = 29
	e.red.ofrecida = true  # si no, corta antes el cartel de Macacha
	Campania.salir_expedicion("alrededores")
	Campania.dado.seed = 3
	var r := Campania.avanzar()
	ok(r.desgaste or Campania.viaje, "aviso de desgaste")
	# Una victoria no termina la expedición: los heridos quedan afuera hasta volver, y se puede guardar en el medio
	e = capitan()
	Campania.salir_expedicion("territorio")
	Campania.viaje = {desde = "humahuaca", hasta = "humahuaca", dias = 2, terreno = "quebrada", evento = {clase = "patrulla", k = .8, hombres = 100}}
	Campania.preparar_pelea()
	ok(Campania.pelea.campo.get("medida") == "grande" and Campania.pelea.titulo == "Batalla", "campo grande")
	Campania.cerrar_pelea("gana", [{pie = 0, huidos = 4, caidos = 16}, {pie = 20, huidos = 0, caidos = 20}, {pie = 25, huidos = 0, caidos = 0}, {pie = 0, huidos = 5, caidos = 20}, {pie = 0, huidos = 2, caidos = 8}])
	e = Campania.e
	ok(Campania.en_pie() == 50 and Campania.hombres() == 88 and e.plata == 320, "en pie %d de %d, plata %d" % [Campania.en_pie(), Campania.hombres(), e.plata])
	ok(Campania.cuantas("A") == 0 and e.peleas == 1.0 and e.expedicion.zona == "territorio", "perdió los cañones y sigue")
	ok(Campania.cargar() and not Campania.e.expedicion.is_empty(), "guardado en plena expedición")
	e = Campania.e
	Campania.viaje = {desde = "humahuaca", hasta = "humahuaca", dias = 2, terreno = "quebrada", evento = {clase = "caravana", k = .3, hombres = 30}}
	Campania.preparar_pelea()
	ok(Campania.pelea.propias.size() == 3 and Campania.pelea.indices == [0, 1, 2], "la caballería deshecha no pelea: %s" % [Campania.pelea.indices])
	var enteras := func(): return Campania.pelea.propias.map(func(f): return {pie = f.hombres, huidos = 0, caidos = 0})
	Campania.cerrar_pelea("gana", enteras.call())
	ok(e.plata == 500 and Campania.hombres() == 88, "caravana")
	Campania.volver()
	ok(Campania.en_pie() == 88 and e.expedicion.is_empty() and e.lugar == "humahuaca" and e.dia == 2, "vuelta")
	# Resistir paga la mitad; retirarse y perder terminan la expedición
	Campania.salir_expedicion("territorio")
	Campania.viaje = {desde = "humahuaca", hasta = "humahuaca", dias = 2, terreno = "quebrada", evento = {clase = "ejercito", k = 1.0, hombres = 200, avistado = true}}
	Campania.preparar_pelea(true)
	ok(Campania.pelea.aguante == 12, "aguante")
	Campania.cerrar_pelea("gana", enteras.call(), true)
	ok(e.plata == 800 and Campania.novedad.titulo == "Resististe", "aguantar: %d" % e.plata)
	Campania.viaje = {desde = "humahuaca", hasta = "humahuaca", dias = 2, terreno = "quebrada", evento = {clase = "patrulla", k = 1.0, hombres = 90}}
	Campania.preparar_pelea()
	Campania.cerrar_pelea("retirada", enteras.call())
	ok(e.expedicion.is_empty() and e.lugar == "humahuaca" and Campania.hombres() == 88, "retirada")
	for vez in 2:
		e.peleas = 0.0
		Campania.salir_expedicion("territorio")
		Campania.viaje = {desde = e.lugar, hasta = e.lugar, dias = 2, terreno = "quebrada", evento = {clase = "patrulla", k = 1.0, hombres = 90}}
		Campania.preparar_pelea()
		Campania.cerrar_pelea("pierde", Campania.pelea.propias.map(func(f): return {pie = 0, huidos = 0, caidos = f.hombres}))
		ok(e.lugar == "salta" and Campania.hombres() == [80, 20][vez], "derrota %d con jefe: %d en %s" % [vez, Campania.hombres(), e.lugar])
		e.lugar = "humahuaca"
	# Sin nadie en pie, la escolta sale de los heridos y no de la nada
	e = capitan()
	Campania.salir_expedicion("territorio")
	e.ejercito = [{tipo = "G", hombres = 1, cat = 1, exp = 3.0}, {tipo = "I", hombres = 0, fuera = 9, cat = 1, exp = 3.0}]
	Campania._acomodar()
	ok(Campania.hombres() == 10 and Campania.en_pie() == 5, "escolta sin inventar hombres")
	# Escondidos y agotados: se informa a los que desertan
	e = capitan()
	e.sin_descanso = 49
	Campania.viaje = {evento = {clase = "ejercito", hombres = 150, avistado = true}}
	ok(Campania.esconderse() == 12, "desertores al esconderse")
	# Las partidas de la beta anterior siguen sirviendo
	for k in ["grado", "expedicion", "ayuda", "contrato", "cumplidos", "vencido", "carta"]: e.erase(k)
	e.plata = 10
	Campania.guardar()
	ok(Campania.cargar() and Campania.e.grado == 1 and Campania.e.plata == 610 and Campania.e.expedicion.is_empty(), "partida de la beta anterior")


## Juega una escaramuza sola y devuelve [resultado, filas].
func pelear(semilla: int) -> Array:
	var p := Campania.pelea
	Reglas.usar_campo(p.campo)
	var est := Reglas.new()
	est.armar(p)
	var todas := est.fichas.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	while est.ganador() < 0 and est.medio_turno < 120:
		if est.no_entro(): break
		for bando in [1, 0] if p.emboscada or p.aguante else [0, 1]:
			if bando == 1 and (est.rival_perdido() or est.aguanto()):
				return ["gana", filas(est, todas, p), not est.rival_perdido(), est.medio_turno / 2]
			est.empezar_turno(bando)
			if bando == 0: dar_orden(est)
			var d := Rival.pensar(est, bando, "normal", p.estilo if bando == 1 else "equilibrado", rng)
			var q := RandomNumberGenerator.new()
			q.seed = d.semilla
			Rival.jugar_fichas(est, bando, d.plan, q, rng)
			if est.ganador() >= 0: break
	return ["gana" if est.ganador() == 0 else ("pierde" if est.ganador() == 1 else "retirada"), filas(est, todas, p), false, est.medio_turno / 2]


## Cuántas unidades de ese bando llegan a disparar (x) y a cargar (y) en este turno.
func a_tiro(est: Reglas, bando: int) -> Vector2i:
	var r := Vector2i.ZERO
	for f in est.fichas:
		if f.bando != bando: continue
		var alc := est.alcanzables(f)
		for b in est.fichas:
			var op := est.mejor_ataque(f, b, alc) if b.bando != bando else {}
			if op:
				r[int(op.modo == "choque")] += 1
				break
	return r


## La orden del general que más sirva, con un criterio simple. "Una vez más" no la usa.
func dar_orden(est: Reglas) -> void:
	if est.habilidades.is_empty(): return
	var n := a_tiro(est, 0)
	for x: Array in [["arenga", n.x + n.y >= 2], ["ataque", n.x + n.y >= 3]]:
		if x[0] in est.habilidades and x[1] and est.traba_orden(x[0]) == "": est.ordenar(x[0])


## Aprende las habilidades en un orden razonable, apenas le alcanza.
func aprender() -> void:
	for k in ["arenga", "sequito", "voz", "ataque", "otra"]:
		if not k in Campania.e.habilidades:
			if Campania.traba_aprender(k): return
			Campania.aprender(k)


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


## Peleas de una expedición, cada una con la misma tropa de capitán.
func medir_expedicion(n: int) -> void:
	for x: Array in [["patrulla", false], ["campamento", false], ["emboscada", false], ["ejercito", false], ["ejercito", true]]:
		var ganadas := 0; var perdidos := 0; var plata := 0; var rondas := 0
		for s in n:
			var e := capitan(["humahuaca", "oran"][s % 2])
			Campania.dado.seed = s
			Campania.salir_expedicion("territorio")
			var ev := Campania._sortear_evento({x[0]: 1.0})
			ev.descubierta = false
			Campania.viaje = {desde = e.lugar, hasta = e.lugar, dias = 2, terreno = Campania.terreno_realista(e.lugar), evento = ev}
			Campania.preparar_pelea(x[1])
			var r := pelear(s)
			ganadas += int(r[0] == "gana"); rondas += r[3]
			Campania.cerrar_pelea(r[0], r[1], r[2])
			plata += e.plata - 20
			perdidos += 120 - (Campania.hombres() if r[0] != "pierde" else 0)
		print("%s%s: ganadas %d de %d, %d hombres perdidos y %d pesos por pelea, %d rondas" % [x[0], " esperando" if x[1] else "", ganadas, n, perdidos / n, plata / n, rondas / n])


## Gana sin bajas la pelea contra n rivales de esa clase, en expedición.
func ganar(clase: String, n: int, aguanto := false) -> void:
	var e := Campania.e
	e.peleas = 0.0
	e.sitio = {}  # que un sitio de los que caen por azar no trabe la salida
	if e.expedicion.is_empty(): Campania.salir_expedicion("territorio")
	Campania.viaje = {desde = e.lugar, hasta = e.lugar, dias = 2, terreno = "quebrada", evento = {clase = clase, k = 1.0, hombres = n}}
	Campania.preparar_pelea(aguanto)
	Campania.cerrar_pelea("gana", Campania.pelea.propias.map(func(f): return {pie = f.hombres, huidos = 0, caidos = 0}), aguanto)


func contratos() -> void:
	Campania.nueva("normal")
	var e := Campania.e
	e.lugar = "salta"
	Campania.firmar()
	ok(e.jefe == "" and e.plata == 20 and e.contrato.is_empty(), "con 30 hombres no te toman")
	e.ejercito[1].hombres = 40
	Campania.firmar()
	e.ataque = 99999  # sin sitios, que se prueban en prueba_guerra
	e.proxima_ofensiva = 99999  # ni ofensivas, que corren la frontera
	ok(e.contrato == {jefe = "Güemes", victorias = 0, vence = 120} and e.grado == 1 and e.plata == 470, "primer contrato: %s" % e.contrato)
	Campania.firmar()
	ok(e.plata == 470 and Campania.puede_firmar() == "", "no se firma dos veces")
	e.lugar = "tucuman"
	ok(Campania.puede_firmar() == "", "no se cambia de jefe con un contrato en curso")
	# Solo cuentan las victorias contra 80 o más, también las de resistir
	e.lugar = "humahuaca"
	ganar("patrulla", 79)
	ok(e.contrato.victorias == 0, "79 no cuenta")
	ganar("patrulla", 80)
	ganar("ejercito", 200, true)
	ok(e.contrato.victorias == 2 and Campania.leer_carta() == "", "cuentan 80 y resistir")
	var antes: int = e.plata
	ganar("patrulla", 100)
	ok(e.contrato.is_empty() and e.grado == 2 and e.cumplidos == 1 and e.plata == antes + 600 and Campania.tope() == 220, "mayor")
	ok(Campania.cargar(), "guardado con la noticia pendiente")
	e = Campania.e
	ok(Campania.leer_carta() == "ascenso" and Campania.leer_carta() == "", "la noticia se lee una vez")
	ganar("patrulla", 100)
	ok(e.grado == 2 and e.contrato.is_empty(), "sin contrato no se asciende")
	Campania.volver()
	# Cambio de jefe y contrato vencido
	e.lugar = "tucuman"
	antes = e.plata
	Campania.firmar()
	ok(e.jefe == "Belgrano" and e.grado == 2 and e.plata == antes + 600 and Campania.base() == "tucuman", "cambio de jefe")
	Campania.pasar(120, true)
	ok(not e.contrato.is_empty() and Campania.quedan() == 0, "el último día todavía vale")
	Campania.pasar(1, true)
	ok(e.contrato.is_empty() and e.grado == 2 and Campania.leer_carta() == "vencido", "vencido")
	antes = e.plata
	# Sin lo que regalaron los generales, que quedan menos de 100 hombres
	e.ejercito = [{tipo = "G", hombres = 20, cat = 1, exp = 3.0}, {tipo = "I", hombres = 40, cat = 0, exp = 0.0}, {tipo = "F", hombres = 30, cat = 0, exp = 0.0}]
	Campania.firmar()
	ok(e.plata == antes and not e.contrato.is_empty() and Campania.hombres() == 100, "después de vencido no hay adelanto, pero sí gente")
	for vez in 3:
		e.lugar = "humahuaca"
		for i in 3: ganar("patrulla", 90)
		ok(e.grado == [3, 4, 4][vez] and Campania.leer_carta() == ["ascenso", "ascenso", "cumplido"][vez], "contrato %d" % vez)
		Campania.volver()
		e.lugar = "salta"
		antes = e.plata
		Campania.firmar()
		ok(e.plata == antes + 450, "cumplir devuelve el adelanto")
	ok(Campania.GRADOS[e.grado].nombre == "Coronel" and Campania.tope() == 320, "coronel")
	# Los rivales crecen con el grado y entran en sus unidades
	e.ejercito = [{tipo = "G", hombres = 50, cat = 1, exp = 3.0}, {tipo = "I", hombres = 50, cat = 1, exp = 3.0}, {tipo = "I", hombres = 50, cat = 1, exp = 3.0}, {tipo = "F", hombres = 50, cat = 1, exp = 3.0}, {tipo = "C", hombres = 50, cat = 1, exp = 3.0}, {tipo = "C", hombres = 50, cat = 1, exp = 3.0}, {tipo = "A", hombres = 20, cat = 1, exp = 3.0}]
	ok(Campania.cuantos({clase = "patrulla", k = 1.0}) == 273 and Campania.cuantos({clase = "ejercito", k = 1.25}) == 320 and Campania.cuantos({clase = "bandidos", k = .8}) == 40, "topes de coronel")
	for n in range(60, 321):
		var suma := 0
		for f: Dictionary in Campania.fichas_rivales("ejercito", n):
			suma += f.hombres
			ok(f.hombres > 0 and f.hombres <= (20 if f.tipo == "A" else 50), "ficha rival con %d: %s" % [n, f])
		ok(suma == n, "suma de %d rivales" % n)
	ok([170, 219, 220, 320].map(func(n): return Campania.fichas_rivales("ejercito", n).size()) == [7, 7, 8, 8], "los rivales llegan a 8 unidades con 220 hombres")
	# Se arman 8 unidades, ni una más, y entran en todos los campos
	ok(Campania.puede_dividir(1), "con 7 unidades se puede armar otra")
	Campania.dividir(1)
	ok(e.ejercito.size() == 8 and Campania.max_fichas() == 8 and "8 unidades" in Campania.traba_formar("I") and not Campania.puede_dividir(1), "tope de 8 unidades")
	for t: String in Reglas.ESCARAMUZAS:
		for m: String in Reglas.MEDIDAS:
			for c: Dictionary in Reglas.campos(t, m):
				for emboscada in [false, true]:
					Reglas.usar_campo(c.merged({espejo = false, hora = "mañana"}))
					if emboscada and "W" in "".join(Reglas.MAPA): continue
					var est := Reglas.new()
					est.armar({cansados = false, propias = e.ejercito, rivales = Campania.fichas_rivales("ejercito", 320), emboscada = emboscada})
					entran(est, 16, "8 contra 8 en %s %s" % [t, c])
	# En una defensa se suman hasta 4 unidades de vecinos
	for ciudad: String in Reglas.CIUDADES:
		for defiende in 2:
			Reglas.usar_campo({ciudad = ciudad, defiende = defiende, barricadas = 2, plus = 1, espejo = false, hora = "mañana"})
			var est := Reglas.new()
			var vecinos := ["I", "F", "I", "A"].map(func(k): return {tipo = k, hombres = 10}) if defiende == 0 else []
			est.armar({cansados = false, propias = e.ejercito + vecinos, rivales = Campania.fichas_rivales("ejercito", 320)})
			entran(est, 16 + vecinos.size(), "8 contra 8 en la ciudad %s, defiende %d" % [ciudad, defiende])
	# Una partida de antes de los contratos empieza el primero al cargarla
	e = capitan()
	e.dia = 40
	for k in ["contrato", "cumplidos", "vencido", "carta"]: e.erase(k)
	Campania.guardar()
	ok(Campania.cargar() and Campania.e.contrato == {jefe = "Güemes", victorias = 0, vence = 160} and Campania.e.plata == 20, "partida anterior a los contratos")


## Viaja por el camino más corto en tramos, peleando lo que aparezca, hasta un lugar.
func ir(hasta: String, semilla: Array) -> void:
	var e := Campania.e
	while e.lugar != hasta:
		atender()
		if not Campania.propia(hasta): hasta = Campania.refugio(hasta)
		if e.lugar == hasta: return
		var de := {hasta: ""}
		var cola := [hasta]
		while cola:
			var l: String = cola.pop_front()
			for s: Array in Campania.salidas(l):
				if not de.has(s[1]):
					de[s[1]] = l
					cola.append(s[1])
		if not de.has(e.lugar):
			Campania.descansar()  # quedó aislada: espera
			atender()
			return
		var sigue: String = de[e.lugar]
		Campania.salir(Campania.salidas(e.lugar).filter(func(s): return s[1] == sigue)[0][0])
		var ev: Dictionary = Campania.viaje.evento
		if ev.has("hombres"):
			Campania.preparar_pelea(ev.get("avistado", false))
			semilla[0] += 1
			resolver(semilla[0])
		else:
			if ev.get("clase") == "voluntarios": Campania.sumar_gente(5)
			if Campania.sitio_en(Campania.viaje.hasta):
				Campania.acercarse()
				if Campania.sitio_en(Campania.viaje.hasta) and Campania.en_pie() > e.sitio.hombres * .8:
					Campania.enfrentar_sitio("sitio")
					Campania.preparar_pelea()
					cuenta.sitio = cuenta.get("sitio", 0) + 1
					resolver(e.dia)
					continue
				elif Campania.sitio_en(Campania.viaje.hasta):
					Campania.viaje.dias = Campania.viaje.vuelta
					Campania.llegar(Campania.viaje.desde)
					Campania.descansar()
					return
			Campania.llegar()
		atender()


var cuenta := {}


func resolver(semilla: int) -> void:
	var clase: String = Campania.pelea.clase
	var r := pelear(semilla)
	Campania.cerrar_pelea(r[0], r[1], r[2])
	if clase in ["sitio", "defensa", "asalto"]: cuenta[clase + " " + r[0]] = cuenta.get(clase + " " + r[0], 0) + 1


## Pelea el asalto si la tropa está adentro de una ciudad sitiada.
func atender() -> void:
	var e := Campania.e
	if Campania.sitio_en(e.lugar) and Campania.adentro(e.lugar):
		while Campania.traba_defensa("barricada") == "": Campania.defender("barricada")
		Campania.esperar_asalto()
	if Campania.asalto_hoy():
		Campania.enfrentar_sitio("defensa")
		Campania.preparar_pelea()
		resolver(e.dia)


## Marcha sobre la primera ciudad realista vecina, la sitia si puede pagar y la asalta.
func conquistar() -> void:
	var e := Campania.e
	Campania.salir_conquista(Campania.frentes(e.lugar)[0][0])
	var ev: Dictionary = Campania.viaje.evento
	if ev.has("hombres"):
		Campania.preparar_pelea(ev.get("avistado", false))
		resolver(e.dia)
		if e.expedicion.is_empty(): return
	Campania.plantarse()
	while e.expedicion.sitiando < 10 and e.plata > Campania.costo_tanda() * 2:
		Campania.sitiar()
		if Campania.viaje.evento:
			Campania.preparar_pelea(true)
			resolver(e.dia)
			if e.expedicion.is_empty(): return
			Campania._frente_a_la_ciudad()
	if Campania.en_pie() < e.ciudades[e.expedicion.objetivo].guarnicion:
		Campania.volver()
		return
	Campania.asaltar()
	Campania.preparar_pelea()
	resolver(e.dia)


## Las categorías de la tropa, sin el general.
func tropa() -> String:
	return "".join(Campania.e.ejercito.filter(func(f): return f.tipo != "G").map(func(f): return "%s%d" % [f.tipo, f.cat]))


func comprar() -> void:
	var e := Campania.e
	aprender()
	for i: int in e.ejercito.size():
		if Campania.traba_ascender(i) == "" and e.plata - Campania.costo_ascender(i) > 150: Campania.ascender(i)
	var cat := 1 if e.plata > 250 else 0
	for t: String in ["A", "C", "F", "C", "I", "F"]:
		if Campania.cuantas(t) < (2 if t in ["C", "F"] else 1): Campania.formar(t, cat)
	for paso in 400:
		var mejor := -1
		for i: int in e.ejercito.size():
			var f: Dictionary = e.ejercito[i]
			if Campania.traba_reclutar(f.tipo, f.hombres, 1, cat) == "" and (mejor < 0 or f.hombres < e.ejercito[mejor].hombres): mejor = i
		if mejor < 0: break
		Campania.reclutar(mejor, 1, cat)


## De capitán a coronel: recluta en Salta y Jujuy, y pelea en territorio realista desde Humahuaca.
func medir_contratos(de: int, a: int) -> void:
	for s in range(de, a):
		Campania.nueva("normal")
		Campania.dado.seed = s
		var e := Campania.e
		e.lugar = "salta"
		e.ejercito[1].hombres = 40
		var semilla := [s * 1000]
		var t := "Semilla %d:" % s
		var vencidos := 0
		cuenta = {}
		while e.grado < 4 and e.dia < 500 and not e.perdida:
			Campania.pasar(1)
			ir(Campania.base() if e.jefe else "salta", semilla)
			var g: int = e.grado
			if Campania.puede_firmar():
				if e.vencido: vencidos += 1
				Campania.firmar()
				t += " | %s día %d, %d hombres, %d pesos" % [Campania.GRADOS[e.grado].nombre, e.dia, Campania.hombres(), e.plata] + " (%d exp., %s)" % [e.experiencia, tropa()]
				g = e.grado
			comprar()
			Campania.descansar(); atender()
			ir("jujuy", semilla); comprar()
			var norte := Campania.refugio("humahuaca", func(k): return Campania.zona(k) == "frontera")
			ir(norte, semilla)
			if e.lugar == norte and e.contrato and Campania.frentes(norte) and Campania.en_pie() > 150 and e.plata > 300: conquistar()
			while e.lugar == norte and Campania.zona(norte) == "frontera" and e.contrato and Campania.hombres() > Campania.tope() * .45:
				Campania.descansar(); atender()
				if e.lugar != norte or not e.contrato: break
				Campania.salir_expedicion("territorio")
				while e.expedicion and e.contrato and Campania.en_pie() > Campania.tope() * .4 and Campania.cansancio() == 0:
					e.noticias = []  # sin leerlas, la expedición se frena todos los días
					Campania.avanzar()
					if not Campania.viaje: continue
					var ev: Dictionary = Campania.viaje.evento
					Campania.preparar_pelea(ev.get("avistado", false))
					semilla[0] += 1
					var r := pelear(semilla[0])
					Campania.cerrar_pelea(r[0], r[1], r[2])
				if e.expedicion: Campania.volver()
		print(t, " | %s día %d, %d hombres, %d pesos; %d ganadas, %d perdidas, %d de experiencia, %s, %d vencidos; ciudades %s, patriotas %d" % [Campania.GRADOS[e.grado].nombre, e.dia, Campania.hombres(), e.plata, e.victorias, e.derrotas, e.experiencia, tropa(), vencidos, cuenta, Campania.LUGARES.keys().filter(func(k): return Campania.propia(k)).size()])
