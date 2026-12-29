extends SceneTree
## Recorre las habilidades con clics: el árbol en el mapa, aprender una y dar las órdenes en una batalla.
## godot --path . --script res://pruebas/prueba_general.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
const Habilidades := preload("res://scripts/habilidades.gd")
const Escenario := preload("res://scripts/escenario.gd")
var dir := ""


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	RenderingServer.render_loop_enabled = false


func mouse(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p; m.global_position = p
	Input.parse_input_event(m)
	await process_frame
	await process_frame


func clic(p: Vector2) -> void:
	await mouse(p)
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = ap
		Input.parse_input_event(e)
		await process_frame
	await create_timer(.25).timeout


func buscar(t: String) -> Button:
	var hay: Button = null
	for x: Button in root.find_children("*", "Button", true, false):
		if x.text.begins_with(t) and x.is_visible_in_tree() and not x.is_queued_for_deletion() and (hay == null or x.text == t):
			hay = x
	return hay


func boton(t: String) -> void:
	await create_timer(.2).timeout  # que se acomoden los paneles recién armados
	var b := buscar(t)
	if b == null:
		push_error("No está el botón " + t)
		await foto("falla")
		quit(1)
		await create_timer(9).timeout
	await clic(root.get_final_transform() * b.get_global_rect().get_center())


func escena(n: String) -> void:
	while current_scene == null or current_scene.name != n: await process_frame
	await create_timer(.4).timeout


func cartel() -> void:
	while not current_scene.ui.hay_cartel(): await process_frame
	await create_timer(.3).timeout


func revisar(cond: bool, que: String) -> void:
	if not cond: push_error("FALLA: " + que)


func orden(k: String) -> void:
	await clic(root.get_final_transform() * current_scene.ui.ordenes.get_node(k).get_global_rect().get_center())


func tarjeta(k: String) -> void:
	await create_timer(.3).timeout
	await clic(root.get_final_transform() * root.find_children(k, "Button", true, false)[-1].get_global_rect().get_center())


func _init() -> void:
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	dir = OS.get_cmdline_user_args()[0]
	Campania.ARCHIVO = "user://prueba-gen.sav"
	Campania.nueva("normal")
	var e := Campania.e
	e.red.ofrecida = true; e.jefe = "Güemes"; e.grado = 4; e.ataque = 99999; e.plata = 640; e.contrato = {jefe = "Güemes", victorias = 1, vence = 96}
	e.ejercito = [{tipo = "G", hombres = 40, cat = 1, exp = 3.0}, {tipo = "I", hombres = 45, cat = 1, exp = 3.0}, {tipo = "F", hombres = 40, cat = 1, exp = 3.0}, {tipo = "C", hombres = 35, cat = 1, exp = 3.0}, {tipo = "A", hombres = 15, cat = 1, exp = 3.0}, {tipo = "I", hombres = 45, cat = 1, exp = 3.0}, {tipo = "F", hombres = 40, cat = 1, exp = 3.0}]
	e.lugar = "humahuaca"
	e.experiencia = 30
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	await escena("Campania")
	root.msaa_3d = Viewport.MSAA_DISABLED
	await boton("Tu general")
	await foto("g-1-vacio")
	await tarjeta("arenga")
	revisar(e.habilidades.is_empty(), "aprendió sin puntos")
	await boton("Listo")
	e.experiencia = 1000
	current_scene.actualizar()
	await foto("g-2-mapa")
	await boton("Tu general")
	await tarjeta("arenga")
	await foto("g-3-confirmar")
	await boton("Aprender")
	revisar(e.habilidades == ["arenga"] and e.experiencia == 900, "aprender")
	for k in ["sequito", "ataque"]:
		await tarjeta(k)
		await boton("Aprender")
	await foto("g-4-arbol")
	e.habilidades = Habilidades.TODAS.keys()
	await boton("Listo")
	Campania.salir_expedicion("territorio")
	Campania.viaje = {desde = e.lugar, hasta = e.lugar, dias = 2, terreno = "quebrada", evento = {clase = "patrulla", k = 1.0, hombres = 150}}
	Campania.preparar_pelea()
	change_scene_to_file("res://escenas/batalla.tscn")
	await escena("Batalla")
	var b := current_scene
	await foto("g-5-ubicar")
	await boton("Empezar la batalla")
	await create_timer(1.5).timeout
	b._elegir(b.est.fichas[1])
	await mouse(root.get_final_transform() * b.ui.ordenes.get_node("ataque").get_global_rect().get_center())
	await create_timer(.8).timeout
	await foto("g-6-ordenes")
	revisar(b.ui.ordenes.get_node("otra").disabled, "una vez más sin atacar")
	await orden("ataque")
	revisar(b.est.orden == "ataque", "al ataque")
	await foto("g-7-ataque")
	await orden("arenga")
	revisar(b.est.dadas == ["ataque"], "dos órdenes en un turno")
	# Con el teclado, en el turno siguiente
	b.opciones.avisar = false
	b.velocidad = 8.0
	await boton("Fin del turno")
	while b.fase == "rival": await process_frame
	b.velocidad = 1.0
	revisar(b.est.orden == "", "la orden venció")
	var u = b.est.fichas[1]
	u.ataco = true
	b._elegir(u)
	var t := InputEventKey.new()
	t.keycode = KEY_3; t.pressed = true
	Input.parse_input_event(t)
	await create_timer(.3).timeout
	await foto("g-8-otra")
	revisar(b.est.dadas == ["ataque", "otra"] and not u.ataco, "una vez más con la tecla 3")
	# Al terminar, la experiencia
	b.velocidad = 8.0  # así el final no espera el clic
	b._final("gana")
	await cartel()
	await boton("Seguir")
	await escena("Campania")
	await foto("g-9-experiencia")
	revisar(Campania.e.experiencia > 0, "experiencia")
	print("General: listo")
	quit()
