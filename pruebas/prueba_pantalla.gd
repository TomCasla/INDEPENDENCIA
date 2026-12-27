extends SceneTree
## Juega una batalla entera con clics de verdad y guarda capturas.
## godot --path . --script res://pruebas/prueba_pantalla.gd -- <carpeta> <semilla> [fotos|rapida]
## "fotos" juega 5 rondas con el dibujo completo; "rapida" la batalla entera sin dibujar el valle.
const Rival := preload("res://scripts/rival.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Escenario := preload("res://scripts/escenario.gd")
var b
var dir := ""
var rapida := false
var n := 0


func foto(nombre: String) -> void:
	if rapida: return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	if nombre == "3-mover":
		print("Triángulos ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " llamadas ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	RenderingServer.render_loop_enabled = false


func mover_mouse(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p; m.global_position = p
	Input.parse_input_event(m)
	await process_frame
	await process_frame


func clic(p: Vector2, boton := MOUSE_BUTTON_LEFT) -> void:
	await mover_mouse(p)
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p; e.global_position = p; e.button_index = boton; e.pressed = ap
		Input.parse_input_event(e)
		await process_frame
	await process_frame


func en(c: Vector2i) -> Vector2:
	# Del espacio del juego al de la ventana
	return root.get_final_transform() * b.cam.unproject_position(Escenario.centro(c))


func tecla(k: Key) -> void:
	for v in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = v
		root.push_input(e)
	await process_frame
	await process_frame


## Apunta a una casilla donde te pueden atacar.
func peligro() -> void:
	for u in b.est.fichas.duplicate():
		if u.bando == 1 or u.ataco: continue
		b._elegir(u)
		for c in b.alcanza:
			if c != u.pos and not b.est.peligros(u, c).is_empty():
				await mover_mouse(en(c))
				await foto("5-peligro")
				b._elegir(null)
				return
	b._elegir(null)


func boton(t: String) -> void:
	for x: Button in b.ui.raiz.find_children("*", "Button", true, false):
		if x.text == t and x.is_visible_in_tree():
			await clic(root.get_final_transform() * x.get_global_rect().get_center())
			return
	push_error("No está el botón " + t)


func libre() -> void:
	while b.ocupado:
		await process_frame
	b.asentar_camara()  # si la cámara sigue volviendo del ataque, el clic calculado antes cae en otro lado
	await process_frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	rapida = args[2] == "rapida"
	b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child.call_deferred(b)
	await process_frame
	await process_frame
	b.azar.seed = int(args[1]) if args.size() > 1 else 3
	RenderingServer.render_loop_enabled = false
	b.velocidad = 2.0
	if rapida:
		b.esc.visible = false
		b.velocidad = 8.0
		root.msaa_3d = Viewport.MSAA_DISABLED
	for i in 5: await process_frame
	await foto("1-inicio")
	await tecla(KEY_ESCAPE)
	await create_timer(.3).timeout
	await foto("1-menu")
	await boton("Créditos")
	await create_timer(.3).timeout
	await foto("1-creditos")
	await boton("Volver")
	if not b._menu_abierto: push_error("no volvió al menú")
	await tecla(KEY_ESCAPE)
	if b._menu_abierto or not b.ui.hay_cartel(): push_error("Esc no volvió al inicio")
	await boton("Normal")
	await clic(en(Vector2i(1, 9)))
	await foto("2-ubicar")
	await clic(en(Vector2i(10, 9)))
	if b.est.en(Vector2i(10, 9)) == null: push_error("no ubicó")
	await boton("Empezar la batalla")
	# Deshacer deja todo como estaba
	await clic(en(Vector2i(4, 9)))
	await clic(en(Vector2i(4, 8)))
	await libre()
	if b.est.en(Vector2i(4, 8)) == null: push_error("no movió")
	await clic(en(Vector2i(8, 8)), MOUSE_BUTTON_RIGHT)
	if b.elegida.mira != 1: push_error("clic derecho no gira")
	await foto("3-mover")
	await mover_mouse(en(Vector2i(5, 7)))
	await foto("3-alcance")
	await boton("Deshacer")
	if b.est.en(Vector2i(4, 9)) == null: push_error("no deshizo")
	# Aviso de unidades sin usar, pausa y opciones
	await clic(en(Vector2i(4, 9)))
	b.opciones.avisar = true
	await boton(b.ui.b_fin.text)
	if b.fase != "jugador" or b.ui.b_fin.text != "¿Terminar igual?": push_error("no avisó")
	b.opciones.avisar = false
	b._pausar()
	await process_frame
	await foto("8-pausa")
	if not paused: push_error("no pausó")
	await boton("Opciones")
	await foto("9-opciones")
	await boton("Volver")
	await boton("Seguir")
	if paused or b.ui.hay_cartel(): push_error("no siguió")
	if b.elegida == null: await clic(en(Vector2i(4, 9)))
	var q := RandomNumberGenerator.new()
	q.seed = 5
	var fotos := 0
	var tiros := 0
	var choques := 0
	var de_unas := 0
	while b.fase != "fin" and b._ronda() < (60 if rapida else 16):
		for u in Rival.orden(b.est, 0, q):
			if b.fase != "jugador" or not b.est.fichas.has(u): continue
			var d: Dictionary = Rival.decidir(b.est, u, Rival.PLANES.avanzar, q)
			if b.elegida: await clic(en(b.elegida.pos))
			await clic(en(u.pos))
			if b.elegida != u:
				push_error("no eligió %s en %s" % [u.tipo, u.pos]); continue
			var op: Dictionary = b.est.mejor_ataque(u, d.blanco, b.alcanza) if d.blanco else {}
			var de_una: bool = d.blanco != null and d.hasta != u.pos and op.get("desde") == d.hasta
			if d.hasta != u.pos and not de_una:
				await clic(en(d.hasta))
				await libre()
				if u.pos != d.hasta: push_error("no llegó a %s, apuntó %s" % [d.hasta, b._apuntada])
			if d.blanco:
				await mover_mouse(en(d.blanco.pos))
				if not b.ui.panel_ataque.visible: push_error("sin previsión de %s, apuntó %s" % [d.blanco.pos, b._apuntada])
				if fotos < 3 and b._ronda() > 2 and (d.choque or fotos > 0):
					fotos += 1
					await foto("4-atacar-%d" % fotos)
				var antes: int = d.blanco.hombres
				await clic(en(d.blanco.pos))
				await process_frame
				if not d.choque and tiros < 1 and b._ronda() > 2:
					tiros += 1
					while b.campo.find_children("*", "CPUParticles3D", false, false).is_empty() and b.ocupado: await process_frame
					for k in 4: await process_frame
					await foto("7-humo")
				if d.choque and choques < 2 and not rapida:
					choques += 1
					while b.ocupado and b.regs.has(u.id) and b.regs[u.id]._anim != "pelea": await process_frame
					for k in 7: await process_frame
					await foto("10-choque-%d" % choques)
				await libre()
				de_unas += int(de_una)
				if d.blanco.hombres >= antes: push_error("el ataque no pegó")
				await libre()
		if b._ronda() == 3 and not rapida: await peligro()
		if b.fase == "jugador": await boton(b.ui.b_fin.text)
		if b.fase == "rival" and n == 1:
			await foto("5-rival")
			await tecla(KEY_ESCAPE)
			if not paused: push_error("Esc no pausó")
			await tecla(KEY_ESCAPE)
			if paused or b.ui.hay_cartel(): push_error("Esc no siguió")
			await boton("Saltear")
		while b.fase == "rival": await process_frame
		n += 1
	if not rapida:
		await foto("6-ronda5")
		b.est.fichas.filter(func(f): return f.bando == 1)
		b._final("gana")
		for k in 12: await process_frame
		await foto("11-festejo")
		b._cierre._salir()
		while not b.ui.hay_cartel(): await process_frame
	while not b.ui.hay_cartel(): await process_frame
	await create_timer(.5).timeout
	RenderingServer.render_loop_enabled = true
	await foto("6-final")
	print("Ataques de un clic: ", de_unas)
	print("Terminó en ronda ", b._ronda(), " con ", b.est.cantidad(0), " contra ", b.est.cantidad(1))
	await boton("Jugar de nuevo")
	for i in 5: await process_frame
	print("De nuevo: ", b.fase, " fichas ", b.est.fichas.size(), " etiquetas ", b.etqs.size())
	quit()
