extends SceneTree
## Batalla personalizada. Sin carpeta revisa las cuentas; con carpeta la recorre con clics, pelea y saca capturas.
## godot --headless --path . --script res://pruebas/prueba_personalizada.gd
## godot --path . --script res://pruebas/prueba_personalizada.gd -- <carpeta>
const P := preload("res://scripts/personalizada.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var dir := ""
var fallas := 0


func ver(bien: bool, que: String) -> void:
	if not bien:
		fallas += 1
		push_error(que)


func _init() -> void:
	P.ARCHIVO = "user://prueba-personalizada.sav"
	DirAccess.remove_absolute(P.ARCHIVO)
	if OS.get_cmdline_user_args():
		dir = OS.get_cmdline_user_args()[0]
		await pantalla()
	else:
		cuentas()
	DirAccess.remove_absolute(P.ARCHIVO)
	print("Personalizada: %d fallas" % fallas)
	quit(1 if fallas else 0)


func cuentas() -> void:
	seed(3)
	var a := P._de_entrada()
	ver(P._hombres(a.ejercitos[0]) == 164 and a.ejercitos[1].size() == 7, "de entrada son los 164 de la batalla del valle")
	var l := []
	for i in 12: P.agregar(l, 0, "I", 999)
	ver(l.size() == P.UNIDADES_MAX and l[0].hombres == 50, "topes de unidades y hombres")
	var nombres := {}
	for u in l: nombres[u.nombre] = true
	ver(nombres.size() == l.size(), "nombres sin repetir")
	l = []
	P.agregar(l, 1, "G")
	ver(not P.agregar(l, 1, "G"), "un solo general")
	# Todos los campos, llenos: cada unidad en su casilla y donde puede pisar
	var campos := 0
	for m: Array in P.MEDIDAS:
		for t: Array in P.TERRENOS:
			for ataca in [true, false]:
				if (m[0] == "ciudad" and t[0] != "lomas") or (m[0] != "ciudad" and not ataca):
					continue
				a.medida = m[0]; a.terreno = t[0]; a.ataca = ataca; a.barricadas = 3
				var cuales := P.lugares(a)
				ver(not cuales.is_empty(), "sin campos: %s %s" % [m[0], t[0]])
				for i in cuales.size():
					campos += 1
					a.cual = i
					ver(ResourceLoader.exists(P.FOTOS % P.clave(cuales[i].campo)), "falta la foto " + P.clave(cuales[i].campo))
					for tipos: String in ["GAAAAAAAAA", "GCCCCCCCCC", "FFFFFFFFFF", "GIIIFFCCAA"]:
						a.ejercitos = [[], []]
						for bando in 2:
							for x in tipos: P.agregar(a.ejercitos[bando], bando, x)
						var p := P.preparar(a)
						Reglas.usar_campo(p.campo)
						var est := Reglas.new()
						est.armar(p)
						var van := {}
						for f in est.fichas:
							ver(Reglas.adentro(f.pos) and not van.has(f.pos) and Reglas.puede_pisar(f.tipo, f.pos), "%s: %s en %s" % [p.titulo, f.tipo, f.pos])
							ver(f.nombre != "", "sin nombre")
							van[f.pos] = true
	print("Campos: ", campos)
	# Solo cañones: tiene que terminar aunque queden pegados
	a.medida = "chico"; a.terreno = "quebrada"
	for s in 40:
		a.cual = s % 4
		a.ejercitos = [[], []]
		for bando in 2: P.agregar(a.ejercitos[bando], bando, "A")
		var p := P.preparar(a)
		Reglas.usar_campo(p.campo)
		var est := Reglas.new()
		est.armar(p)
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		while est.ganador() < 0 and est.medio_turno < 160:
			var bando := est.medio_turno % 2
			est.empezar_turno(bando)
			var d := Rival.pensar(est, bando, "facil", "equilibrado", rng)
			var q := RandomNumberGenerator.new()
			q.seed = d.semilla
			Rival.jugar_fichas(est, bando, d.plan, q, rng)
		ver(est.ganador() >= 0, "cañones contra cañones no termina: semilla %d" % s)
	# Guardar y leer
	for i in 200:
		var e := P.al_azar(i % 2)
		ver(e.size() >= 4 and e.size() <= P.UNIDADES_MAX, "al azar de %d" % e.size())
	a = {ejercitos = [P.al_azar(0), P.al_azar(1)], medida = "ciudad", terreno = "monte", cual = 4, hora = "tarde", clima = "nieve", nivel = "dificil", ataca = false, barricadas = 1}
	P.armado = a
	P._guardar()
	ver(P.leer() == a, "leer no devuelve lo guardado")
	P.armado = {ejercitos = [[{tipo = "Z", hombres = 5}, {tipo = "I", hombres = 900, nombre = "x"}], []], medida = 3, cual = 99, hora = "noche", clima = "granizo"}
	P._guardar()
	var b := P.leer()
	ver(b.ejercitos[0].size() == 1 and b.ejercitos[0][0].hombres == 50 and b.medida == "enorme" and b.hora == "mañana" and b.clima == "sol" and b.cual < P.lugares(b).size(), "un guardado roto no se corrige")
	var f := FileAccess.open(P.ARCHIVO, FileAccess.WRITE)
	f.store_string("cualquier cosa que no es un guardado")
	f.close()
	ver(P.leer().medida == "enorme", "un archivo ilegible")


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos


func clic(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p; m.global_position = p
	Input.parse_input_event(m)
	await process_frame
	await process_frame
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = ap
		Input.parse_input_event(e)
		await process_frame
	await create_timer(.25, true, false, true).timeout


func tocar(c: Control) -> void:
	await clic(root.get_final_transform() * c.get_global_rect().get_center())


func boton(t: String, en: Node = null) -> void:
	for x: Button in (en if en else root).find_children("*", "Button", true, false):
		if x.text == t and x.is_visible_in_tree() and not x.is_queued_for_deletion():
			await tocar(x)
			return
	ver(false, "no está el botón " + t)


func escena(nombre: String) -> Node:
	for i in 600:
		if current_scene and current_scene.name == nombre:
			break
		await process_frame
	ver(current_scene != null and current_scene.name == nombre, "no llegó a " + nombre)
	await create_timer(.5, true, false, true).timeout
	return current_scene


func pantalla() -> void:
	change_scene_to_file.call_deferred("res://escenas/menu.tscn")
	await escena("Menu")
	await boton("Batalla personalizada")
	var s := await escena("Personalizada")
	await foto("1-entrada")
	var pat: Node = s.find_child("Patriotas", true, false)
	var rea: Node = s.find_child("Realistas", true, false)
	await boton("Vaciar", pat)
	ver(s._pelear.disabled, "deja pelear sin ejército")
	await foto("2-vacio")
	for t in ["G", "I", "I", "F", "F", "C", "C", "A", "I", "F"]:
		await tocar(pat.find_child("Sumar" + t, true, false))
	ver(s.armado.ejercitos[0].size() == 10 and s._sumar[0].I.disabled, "no sumó diez")
	var barra: HSlider = s._listas[0].get_child(1).get_child(3)
	await clic(root.get_final_transform() * (barra.global_position + Vector2(barra.size.x - 3, barra.size.y / 2)))
	ver(s.armado.ejercitos[0][1].hombres >= 48, "la barra no cambia los hombres")
	await tocar(s._listas[0].get_child(1).get_node("Categoria"))
	ver(s.armado.ejercitos[0][1].cat == 2, "los galones no cambian la categoría")
	await tocar(s._listas[0].get_child(2).get_child(5))
	ver(s.armado.ejercitos[0].size() == 9, "no sacó la unidad")
	await tocar(s._listas[0].get_child(1).get_child(1))
	await foto("3-regimientos")
	s._listas[0].get_child(1).get_child(1).get_popup().hide()
	s._listas[0].get_child(1).get_child(1).select(5)
	s._listas[0].get_child(1).get_child(1).item_selected.emit(5)
	await boton("Igualar", rea)
	ver(s.armado.ejercitos[1].size() == 9, "no igualó")
	await boton("Quebrada")
	await boton("›")
	await boton("›")
	await boton("Tarde")
	await boton("Rival fácil")
	ver(P.lugares(s.armado)[s.armado.cual].nombre == "El abra", "no llegó al abra")
	await foto("4-abra")
	await boton("A la batalla")
	var b := await escena("Batalla")
	b._tarjeta(1)
	await foto("5-batalla")
	ver(b.est.fichas.size() == 18 and b.nivel == "facil", "la batalla no es la elegida")
	b._empezar_batalla()
	var a: Reglas.Ficha = b.est.fichas[0]
	var e: Reglas.Ficha = b.est.fichas[9]
	b.ui.mostrar_ataque(a, e, b.est.prevision(a, e, true, a.pos), "choque", true)
	await process_frame
	await process_frame
	ver(not b.ui.panel_ataque.get_global_rect().intersects(b.ui.tarjetas.get_global_rect()), "las tarjetas tapan el panel del ataque")
	await foto("5-ataque")
	b._pausar()
	await foto("6-pausa")
	await boton("Cambiar los ejércitos")
	s = await escena("Personalizada")
	ver(s.armado.ejercitos[0].size() == 9 and s.armado.ejercitos[0][1].nombre == "Regimiento 6", "no se acordó de lo elegido")
	await boton("Ciudad")
	await boton("Defendés")
	await boton("Muchas")
	await foto("7-ciudad")
	await boton("Vaciar", s.find_child("Realistas", true, false))
	for i in 3: await tocar(s.find_child("Realistas", true, false).find_child("SumarI", true, false))
	await boton("A la batalla")
	b = await escena("Batalla")
	await foto("8-defensa")
	b.azar.seed = 2
	b.opciones.avisar = false
	b.velocidad = 12.0
	RenderingServer.render_loop_enabled = false
	b._empezar_batalla()
	var q := RandomNumberGenerator.new()
	while b.fase != "fin":
		while b.fase == "rival": await process_frame
		if b.fase == "fin": break
		for u in Rival.orden(b.est, 0, q):
			if b.fase != "jugador" or not b.est.fichas.has(u): continue
			var d: Dictionary = Rival.decidir(b.est, u, Rival.PLANES.avanzar, q)
			b._elegir(u)
			if d.hasta != u.pos: await b._clic(d.hasta)
			if d.blanco and b.fase == "jugador":
				if b.elegida != u: b._elegir(u)
				await b._clic(d.blanco.pos)
		if b.fase == "jugador": b._terminar_turno()
		await process_frame
	while not b.ui.hay_cartel(): await process_frame
	await create_timer(.4, true, false, true).timeout
	await foto("9-final")
	await boton("Jugar de nuevo")
	await create_timer(1, true, false, true).timeout
	b = await escena("Batalla")
	ver(b.fase == "ubicar" and b.est.fichas.size() == 12, "no empezó de nuevo")
	b._pausar()
	await create_timer(.3, true, false, true).timeout
	await boton("Menú principal")
	await escena("Menu")
	ver(b.Campania.pelea.is_empty() if is_instance_valid(b) else load("res://scripts/campania.gd").pelea.is_empty(), "quedó la pelea")
