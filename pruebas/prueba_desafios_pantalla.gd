extends SceneTree
## Entra a los desafíos desde el menú con clics, abre uno, lo gana a la fuerza y vuelve a la lista. Saca fotos.
## xvfb-run godot --path . --script res://pruebas/prueba_desafios_pantalla.gd -- <carpeta> <desafío>
const Desafios := preload("res://scripts/desafios.gd")
var a: PackedStringArray
var mal := 0


func ok(b: bool, t: String) -> void:
	if not b:
		mal += 1
		print("FALLA: ", t)


func foto(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [a[0], a[1], n])
	RenderingServer.render_loop_enabled = false


func espera(s: float) -> void:
	await create_timer(s).timeout


func boton(t: String) -> void:
	var l := root.find_children("*", "Button", true, false).filter(func(b): return (b.text == t or b.name == t) and b.is_visible_in_tree())
	ok(l.size() > 0, "botón " + t)
	if not l:
		return
	var p: Vector2 = l[-1].get_global_transform_with_canvas() * (l[-1].size / 2)
	for ap in [null, true, false]:
		var ev: InputEventMouse = InputEventMouseMotion.new() if ap == null else InputEventMouseButton.new()
		ev.position = p
		if ap != null:
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = ap
		root.push_input(ev)
		for i in 3: await process_frame
	await espera(.4)


func _init() -> void:
	RenderingServer.render_loop_enabled = false
	a = OS.get_cmdline_user_args()
	await process_frame
	change_scene_to_file("res://escenas/menu.tscn")
	await espera(.5)
	await foto("0menu")
	await boton("Desafíos históricos")
	await boton("D_" + a[1])
	await foto("1lista")
	await boton("Pelear")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:  # la escena se lee en otro hilo: vale el tiempo real
		await process_frame
		if current_scene and "fase" in current_scene and current_scene.fase == "ubicar": break
	var b := current_scene
	ok(b.pelea.get("desafio", "") == a[1], "abre la pelea")
	await espera(3)
	await foto("2ubicar")
	b._empezar_batalla()
	for i in 6000:
		await process_frame
		if b.fase == "jugador" and not b.ocupado: break
	ok(b.fase == "jugador", "arranca")
	await espera(1)
	await foto("3turno")
	b._final("gana")
	for i in 3000:
		await process_frame
		if b.ui.hay_cartel(): break
		if b._cierre and i % 200 == 199:
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE; ev.pressed = true
			root.push_input(ev)
	await espera(.5)
	await foto("4final")
	ok(Desafios.ganadas(a[1])[0], "guarda la estrella")
	await boton("Otros desafíos")
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000 and (current_scene == null or current_scene.scene_file_path != "res://escenas/menu.tscn"):
		await process_frame
	await espera(1)
	await foto("5vuelta")
	print("todo bien" if mal == 0 else "%d fallas" % mal)
	quit(mal)
