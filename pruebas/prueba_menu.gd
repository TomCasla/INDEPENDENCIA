extends SceneTree
## Recorre el menú principal con clics, entra a la batalla y vuelve. Guarda capturas.
## godot --path . --script res://pruebas/prueba_menu.gd -- <carpeta>
var dir := ""


func foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])


func buscar(t: String) -> Button:
	for x: Button in root.find_children("*", "Button", true, false):
		if x.text == t and x.is_visible_in_tree() and not x.is_queued_for_deletion():
			return x
	push_error("No está el botón " + t)
	return null


func boton(t: String) -> void:
	var b := buscar(t)
	if b == null: return
	var p := root.get_final_transform() * b.get_global_rect().get_center()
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
	await create_timer(.3).timeout


func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	change_scene_to_file.call_deferred(ProjectSettings.get_setting("application/run/main_scene"))
	await create_timer(1.5).timeout
	var menu := current_scene
	await foto("menu-1")
	for t in ["Batalla personalizada", "Cómo jugar"]:
		if not buscar(t).disabled: push_error(t + " tendría que estar desactivado")
		await boton(t)
		if menu.ui.hay_cartel(): push_error(t + " abrió algo")
	await boton("Opciones")
	if not menu.ui.hay_cartel(): push_error("no abrió Opciones")
	await foto("menu-2-opciones")
	await boton("Volver")
	await boton("Créditos")
	await foto("menu-3-creditos")
	await boton("Volver")
	if menu.ui.hay_cartel(): push_error("no volvió al menú")
	await boton("Campaña")
	await foto("menu-4-campania")
	await boton("Jugar la batalla del valle")
	while current_scene == null or current_scene.name != "Batalla": await process_frame
	await create_timer(.5).timeout
	await foto("menu-5-batalla")
	if current_scene.son._musica.stream.resource_path != "res://sonidos/musica-combate.ogg" or not current_scene.son._musica.playing: push_error("no suena la música de combate")
	await boton("Normal")
	if current_scene.fase != "ubicar": push_error("no arrancó la batalla")
	current_scene._pausar()
	await create_timer(.3).timeout
	if not paused: push_error("no pausó")
	await boton("Menú principal")
	await create_timer(1).timeout
	if paused or current_scene.name != "Menu": push_error("no volvió al menú principal")
	if not "royal" in current_scene.son._musica.stream.resource_path: push_error("no volvió la música del menú")
	print("Menú: listo")
	quit()
