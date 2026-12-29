extends SceneTree
## Recorre la campaña con clics: menú, prólogo salteado, mapa, tropa, viaje, una escaramuza entera y la vuelta.
## godot --path . --script res://pruebas/prueba_mapa.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
const Rival := preload("res://scripts/rival.gd")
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
	for x: Button in root.find_children("*", "Button", true, false):
		if (x.text.begins_with(t) or x.name == t) and x.is_visible_in_tree() and not x.is_queued_for_deletion():
			return x
	return null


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


func en(k: String) -> Vector2:
	return root.get_final_transform() * current_scene.a_pantalla(current_scene._lugar(k))


func _init() -> void:
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	dir = OS.get_cmdline_user_args()[0]
	Campania.ARCHIVO = "user://prueba.sav"
	for n in 4: DirAccess.remove_absolute(ProjectSettings.globalize_path(Campania.archivo(n)))
	change_scene_to_file.call_deferred("res://escenas/menu.tscn")
	await escena("Menu")
	if buscar("Continuar") or not buscar("Cargar partida").disabled: push_error("ofrece continuar o cargar sin partida")
	await foto("c-1-menu")
	await boton("Nueva campaña")
	await foto("c-2-nivel")
	await boton("Difícil")
	await boton("Normal")
	await boton("Empezar la campaña")
	await escena("Batalla")
	await foto("c-3-prologo")
	await boton("Saltear la historia")
	await boton("Saltear la batalla")
	await escena("Campania")
	await boton("Saltear la historia")
	await foto("c-4-inicio")
	await boton("Empezar")
	await mouse(Vector2(700, 60))
	await foto("c-5-mapa")
	var m := current_scene
	await clic(en("salta"))
	if not m.ui.hay_cartel(): push_error("clic en Salta no abre el viaje: %s %s %s %s" % [m._encima, m._corrio, m.viajando, root.gui_get_hovered_control()])
	await foto("c-6-viaje")
	await boton("Quedarse")
	m._ver_todo()
	await create_timer(.9).timeout
	for k: String in Campania.LUGARES:
		if not Rect2(0, 0, 1192, 824).has_point(m.a_pantalla(m._lugar(k))): push_error("al ver toda la campaña no entra " + k)
	var z: float = m.zoom
	m._acercar(.5, Vector2(600, 400))
	if m.zoom < z - .01: push_error("se aleja más que la campaña")
	await foto("c-7-entero")
	m._ver_todo()
	await create_timer(.9).timeout
	Campania.e.plata = 75
	m.actualizar()
	await boton("Tu tropa")
	await boton("+5")
	if Campania.hombres() != 35: push_error("no reclutó")
	await foto("c-8-tropa")
	await boton("Listo")
	# Guardar, cambiar algo y cargar
	m._pausar()
	await foto("c-8b-pausa")
	await boton("Guardar partida")
	await boton("Guardar1")
	if not "guardada" in m.aviso.text: push_error("no avisó que guardó")
	Campania.e.plata = 7
	m._ver_guardar()
	await boton("Reemplazar1")
	await foto("c-8c-reemplazar")
	await boton("Volver")
	await foto("c-8d-guardar")
	await boton("Volver")
	m._pausar()
	await boton("Cargar partida")
	await foto("c-8e-cargar")
	if buscar("Eliminar0"): push_error("deja eliminar la partida que se está jugando")
	await boton("Cargar1")
	await escena("Campania")
	m = current_scene
	if Campania.e.plata != 60: push_error("no cargó: %d" % Campania.e.plata)
	m.velocidad = 1.0
	await boton("Ir_ledesma")
	await boton("Salir")
	await create_timer(.35).timeout
	await foto("c-9-marcha")
	while not m.ui.hay_cartel(): await process_frame
	await create_timer(.3).timeout
	await foto("c-10-bandidos")
	await boton("Pelear")
	await escena("Batalla")
	var b := current_scene
	await foto("c-11-ubicar")
	b.opciones.avisar = false
	b.velocidad = 6.0
	root.msaa_3d = Viewport.MSAA_DISABLED
	await boton("Empezar la batalla")
	var q := RandomNumberGenerator.new()
	q.seed = 5
	var fotos := 0
	while b.fase != "fin" and b._ronda() < 40:
		for u in Rival.orden(b.est, 0, q):
			if b.fase != "jugador" or not b.est.fichas.has(u): continue
			var d: Dictionary = Rival.decidir(b.est, u, Rival.PLANES.avanzar, q)
			b._elegir(u)
			if d.hasta != u.pos:
				await b._clic(d.hasta)
			if d.blanco:
				b._elegir(u)
				if fotos == 0:
					fotos = 1
					await mouse(root.get_final_transform() * b.cam.unproject_position(Escenario.centro(d.blanco.pos)))
					await foto("c-12-pelea")
				await b._clic(d.blanco.pos)
		if b.fase == "jugador": b._terminar_turno()
		while b.fase == "rival": await process_frame
	while not b.ui.hay_cartel(): await process_frame
	await create_timer(.4).timeout
	await foto("c-13-final")
	print("Escaramuza en %d rondas" % b._ronda())
	await boton("Seguir")
	await escena("Campania")
	await foto("c-14-vuelta")
	print("En ", Campania.e.lugar, " con ", Campania.hombres(), " hombres y ", Campania.e.plata, " pesos")
	await boton("Seguir")
	Campania.e.lugar = "salta"
	Campania.e.ejercito[1].hombres = 40
	current_scene._marca = current_scene._lugar("salta")
	current_scene.actualizar()
	await boton("Presentarte")
	await boton("Seguir")  # el nombre
	await boton("Firmar")
	await foto("c-15-jefe")
	await boton("Menú principal")
	await escena("Menu")
	# Eliminar pide confirmación y borra solo esa
	await boton("Cargar partida")
	await boton("Eliminar1")
	await foto("c-16-eliminar")
	await boton("Volver")
	if Campania.resumen(1) == "": push_error("eliminó sin confirmar")
	await boton("Eliminar1")
	await boton("Eliminar")
	if FileAccess.file_exists(Campania.archivo(1)) or Campania.resumen(0) == "": push_error("no eliminó la 1, o borró otra")
	if buscar("Cargar1"): push_error("la eliminada sigue en la pantalla")
	await foto("c-17-eliminada")
	await boton("Volver")
	await boton("Continuar")
	await escena("Campania")
	if Campania.e.lugar != "salta" or Campania.e.jefe != "Güemes": push_error("no guardó")
	print("Mapa: listo")
	quit()
