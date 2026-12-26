extends SceneTree
## Muestra el final de la batalla del valle y saca fotos de la animación, o la filma.
## godot --path . --script res://pruebas/prueba_cierre.gd -- carpeta gana|pierde|retirada
## godot --path . --fixed-fps 30 --write-movie final.avi --script res://pruebas/prueba_cierre.gd -- filmar gana
var b


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var como: String = args[1]
	RenderingServer.render_loop_enabled = false
	load("res://scripts/campania.gd").pelea = {}
	b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child.call_deferred(b)
	for i in 4: await process_frame
	b.ui.cerrar_cartel()
	b.ui.modo("nada")
	b.azar.seed = 4
	b._ubicar("normal")
	b._turno_jugador()
	for i in 4: await process_frame
	# Como si hubiera habido una pelea: caídos de los dos lados
	for f in b.est.fichas.duplicate():
		if f.bando == (1 if como == "gana" else 0):
			b.regs[f.id].quedan(int(f.hombres * .4), b.campo, "canon")
		elif f.tipo != "G":
			b.regs[f.id].position += Vector3(0, 0, -2.5 if f.bando == 0 else 3.5)
			b.regs[f.id].apoyar()
	await create_timer(1.5).timeout
	RenderingServer.render_loop_enabled = true
	b._final(como)
	if args[0] == "filmar":
		await create_timer(8.0).timeout
		quit()
		return
	for t: float in [.6, 1.3, 1.75, 2.1, 2.6, 4.5]:
		RenderingServer.render_loop_enabled = false  # solo se dibuja lo que se guarda; va con --fixed-fps 60
		while b._cierre._t < t: await process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%.1f.png" % [args[0], como, t])
	if b.ui.raiz.visible: push_error("los paneles tapan la animación")
	for v in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = Vector2(500, 500); e.global_position = e.position; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = v
		Input.parse_input_event(e)
		await process_frame
	await create_timer(.5).timeout
	if b._cierre or not b.ui.hay_cartel(): push_error("el clic no pasa al resultado")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s-resumen.png" % [args[0], como])
	quit()
