extends SceneTree
## Mide si cada escenario es parejo, con tropas iguales y las dos partes jugadas por la computadora.
## godot --headless --path . --script res://pruebas/prueba_escenarios.gd -- [batallas por campo] [medida]
## Con «jugar», juega uno en pantalla: godot --path . --script res://pruebas/prueba_escenarios.gd -- jugar <carpeta> <escenario>
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const TROPA := ["G", "I", "F", "C", "A", "I", "F"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args and args[0] == "jugar":
		await jugar(args[1], args[2])
		return
	var n := int(args[0]) if args else 10
	for m: String in Reglas.MEDIDAS:
		if args.size() > 1 and args[1] != m:
			continue
		var tropa: Array = TROPA.slice(0, {"chico": 3, "mediano": 4, "grande": 6, "enorme": 7}[m]).map(func(x): return {tipo = x, hombres = Reglas.TIPOS[x].hombres})
		var hechos := {}
		for t: String in Reglas.ESCARAMUZAS:
			for c: Dictionary in Reglas.campos(t, m):
				var nombre: String = c.get("escenario", "%s %s %d" % [m, t, c.get("cual", 0)])
				if hechos.has(nombre):
					continue
				hechos[nombre] = true
				var gana := [0, 0]
				var rondas := 0
				var largas := 0
				for s in n:
					c.espejo = s % 2 == 1
					Reglas.usar_campo(c)
					var est := Reglas.new()
					est.armar({cansados = false, propias = tropa, rivales = tropa})
					var rng := RandomNumberGenerator.new()
					rng.seed = s
					while est.ganador() < 0 and est.medio_turno < 80:
						for bando in 2:
							if est.ganador() < 0:
								est.empezar_turno(bando)
								var d := Rival.pensar(est, bando, "normal", "equilibrado", rng)
								var q := RandomNumberGenerator.new()
								q.seed = d.semilla
								Rival.jugar_fichas(est, bando, d.plan, q, rng)
					rondas += est.medio_turno / 2
					if est.ganador() < 0:
						largas += 1
					else:
						gana[est.ganador()] += 1
				print("%s: empieza y gana %d, segundo %d, sin terminar en 40 rondas %d; %d rondas en promedio" % [nombre, gana[0], gana[1], largas, rondas / n])
	quit()


## Juega un escenario entero con los clics que elegiría la computadora, y saca fotos.
func jugar(dir: String, escenario: String) -> void:
	var x: Dictionary = Reglas.ESCENARIOS[escenario]
	var tropa: Array = TROPA.slice(0, 4 if x.medida == "mediano" else 7).map(func(t): return {tipo = t, hombres = Reglas.TIPOS[t].hombres})
	Campania.pelea = {clase = "patrulla", titulo = "Batalla", nivel = "normal", cansados = false, campo = {terreno = x.terrenos[0], escenario = escenario, espejo = true, hora = "mañana"},
		propias = tropa, rivales = tropa}
	var b: Node = load("res://escenas/batalla.tscn").instantiate()
	root.add_child.call_deferred(b)
	for i in 4: await process_frame
	b.azar.seed = 7
	b.velocidad = 10.0
	b.opciones.avisar = false
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	b._empezar_batalla()
	var q := RandomNumberGenerator.new()
	q.seed = 5
	var fallas := 0
	var pisados := {}
	while b.fase != "fin":
		while b.fase == "rival": await process_frame
		if b.fase == "fin": break
		for u in Rival.orden(b.est, 0, q):
			if b.fase != "jugador" or not b.est.fichas.has(u): continue
			var d: Dictionary = Rival.decidir(b.est, u, Rival.PLANES.avanzar, q)
			b._elegir(u)
			if d.hasta != u.pos:
				await b._clic(d.hasta)
				if u.pos != d.hasta:
					fallas += 1
			if d.blanco and b.fase == "jugador":
				if b.elegida != u: b._elegir(u)
				await b._clic(d.blanco.pos)
		for f in b.est.fichas:
			var t := Reglas.terreno(f.pos)
			if not pisados.has(t) and t in ["V", "U", "H", "P"]:
				pisados[t] = true
				b._elegir(f if f.bando == 0 and b.fase == "jugador" else null)
				await foto("%s/%s-%s.png" % [dir, escenario, t])
				b._elegir(null)
		if b._ronda() == 4: await foto("%s/%s-ronda-4.png" % [dir, escenario])
		if b.fase == "jugador": b._terminar_turno()
		await process_frame
	print("%s: ronda %d, quedan %d contra %d, pisaron %s, %d fallas" % [escenario, b._ronda(), b.est.hombres_de(0), b.est.hombres_de(1), pisados.keys(), fallas])
	quit(1 if fallas else 0)


func foto(archivo: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(archivo)
	RenderingServer.render_loop_enabled = false
