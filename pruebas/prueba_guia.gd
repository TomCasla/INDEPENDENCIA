extends SceneTree
## Entra a Cómo jugar desde el menú, hace la batalla guiada con clics donde señala la flecha y pasa las páginas de la campaña.
## godot --path . --script res://pruebas/prueba_guia.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
const Paginas := preload("res://scripts/paginas.gd")
const Rival := preload("res://scripts/rival.gd")
const Escenario := preload("res://scripts/escenario.gd")
var dir := ""
var fallas := 0


func ver(ok: bool, que: String) -> void:
	if not ok:
		fallas += 1
		push_error("FALLA: " + que)


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true  # solo se dibuja para las fotos, que sin placa de video es lento
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	RenderingServer.render_loop_enabled = false


func clic(p: Vector2) -> void:
	p = root.get_final_transform() * p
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
	await process_frame


func boton(t: String) -> void:
	await create_timer(.3, true, false, true).timeout
	for x: Button in root.find_children("*", "Button", true, false):
		if x.text == t and x.is_visible_in_tree() and not x.is_queued_for_deletion():
			await clic(x.get_global_rect().get_center())
			await create_timer(.3, true, false, true).timeout
			return
	ver(false, "no está el botón " + t)
	await foto("falla")


func escena(nombre: String) -> Node:
	var limite := Time.get_ticks_msec() + 120000  # carga en segundo plano: tarda segundos, no cuadros
	while Time.get_ticks_msec() < limite:
		if current_scene and current_scene.name == nombre: break
		await process_frame
	ver(current_scene != null and current_scene.name == nombre, "no llegó a " + nombre)
	await create_timer(.5, true, false, true).timeout
	return current_scene


func paginas(prefijo := "") -> void:
	for i in Paginas.PAGINAS.size():
		if prefijo: await foto("%s-%d" % [prefijo, i + 1])
		await boton("Siguiente" if i < Paginas.PAGINAS.size() - 1 else "Listo")


func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	change_scene_to_file.call_deferred("res://escenas/menu.tscn")
	var menu := await escena("Menu")
	await boton("Cómo jugar")
	await foto("j-0-menu")
	await boton("Cómo es la campaña")
	await paginas("p")
	ver(menu.ui.hay_cartel(), "las páginas no volvieron a Cómo jugar")
	await boton("Batalla guiada")
	var b := await escena("Batalla")
	b.velocidad = 5.0
	var g: Node = b.guia
	if g == null:
		ver(false, "no hay guía")
		quit(1)
		return
	# Lo que no toca, no se puede
	await clic(b.cam.unproject_position(Escenario.centro(Vector2i(3, 5))))
	ver(b.elegida == null, "deja elegir otra unidad")
	b._empezar_batalla()
	ver(b.fase == "ubicar", "deja empezar antes de tiempo")
	var hechos := {}
	var vueltas := 0
	while not g.libre and vueltas < 200:  # clics, no cuadros
		await process_frame
		if b.ocupado or not g._flecha.visible:
			await process_frame
			continue
		var p: Dictionary = g.pasos[g.actual]
		vueltas += 1
		var falta_elegir: bool = p.has("quien") and b.elegida != g._unidades[p.quien]
		if not falta_elegir and not hechos.has(g.actual):
			hechos[g.actual] = true
			if p.has("meta"):  # con el mouse encima se ve la previsión
				var m := InputEventMouseMotion.new()
				m.position = root.get_final_transform() * b.cam.unproject_position(Escenario.centro(g._meta))
				m.global_position = m.position
				Input.parse_input_event(m)
				for i in 4: await process_frame
				if b.est.en(g._meta): ver(b.ui.panel_ataque.visible and not b.ui.panel_ataque.get_global_rect().intersects(g._panel.get_global_rect()), "la previsión no se ve en el paso %d" % (g.actual + 1))
			await foto("g-%02d" % (g.actual + 1))
		if falta_elegir:
			await clic(b.cam.unproject_position(Escenario.centro(g._unidades[p.quien].pos)))
			ver(b.elegida == g._unidades[p.quien], "no eligió en el paso %d" % (g.actual + 1))
		elif p.has("meta"):
			await clic(b.cam.unproject_position(Escenario.centro(g._meta)))
		else:
			await clic(p.boton.get_global_rect().get_center())
	print("Pasos con acción: %s. Libre en la ronda %d con %d contra %d" % [hechos.keys().map(func(x): return x + 1), b._ronda(), b.est.hombres_de(0), b.est.hombres_de(1)])
	ver(g.libre and hechos.size() == 11, "no se hicieron todos los pasos")
	ver(b.fase == "jugador" and b._ronda() == 3, "la guía no termina al empezar la ronda 3")
	await foto("g-libre")
	b.opciones.avisar = false
	var q := RandomNumberGenerator.new()
	while b.fase != "fin":
		while b.fase == "rival": await process_frame
		if b.fase == "fin": break
		for u in Rival.orden(b.est, 0, q):
			if b.fase != "jugador" or not b.est.fichas.has(u): continue
			var d: Dictionary = Rival.decidir(b.est, u, Rival.PLANES.cargar, q)
			b._elegir(u)
			if d.hasta != u.pos: await b._clic(d.hasta)
			if d.blanco and b.fase == "jugador":
				if b.elegida != u: b._elegir(u)
				await b._clic(d.blanco.pos)
		if b.fase == "jugador": b._terminar_turno()
		await process_frame
	while not b.ui.hay_cartel(): await process_frame
	await foto("j-1-final")
	print("Terminó en la ronda %d con %d contra %d" % [b._ronda(), b.est.hombres_de(0), b.est.hombres_de(1)])
	await boton("Cómo es la campaña")
	await paginas()
	await boton("Jugar de nuevo")
	b = await escena("Batalla")
	ver(b.guia != null and not b.guia.libre and b.fase == "ubicar", "no empezó de nuevo")
	b._pausar()
	await foto("j-2-pausa")
	await boton("Seguir")
	await boton("Saltear la guía")
	ver(b.guia.libre, "no se salteó")
	await boton("Empezar la batalla")
	ver(b.fase == "jugador", "salteada, no empieza")
	b._pausar()
	await boton("Menú principal")
	await escena("Menu")
	ver(Campania.pelea.is_empty(), "quedó la pelea")
	print("Cómo jugar: listo, fallas %d" % fallas)
	quit(int(fallas > 0))
