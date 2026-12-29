extends SceneTree
## Recorre las expediciones con clics: ascenso, caballería y cañones, salida, eventos, emboscada, espera en posición y vuelta.
## godot --path . --script res://pruebas/prueba_expedicion.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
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
	return root.get_final_transform() * current_scene.a_pantalla(current_scene._donde(k))


func cartel() -> void:
	while not current_scene.ui.hay_cartel(): await process_frame
	await create_timer(.3).timeout


## Pone un evento a mano y muestra su cartel.
func evento(ev: Dictionary) -> void:
	var l: String = Campania.e.lugar
	Campania.viaje = {desde = l, hasta = l, dias = 2, terreno = Campania.terreno_realista(l), evento = ev}
	current_scene._evento(ev)
	await cartel()


## Juega sola la batalla hasta el cartel final.
func pelear(foto_en := "") -> void:
	var b := current_scene
	b.opciones.avisar = false
	b.velocidad = 8.0
	var q := RandomNumberGenerator.new()
	q.seed = 5
	while b.fase != "fin":
		while b.fase == "rival": await process_frame
		if b.fase == "fin": break
		if foto_en:
			await foto(foto_en)
			foto_en = ""
		for u in Rival.orden(b.est, 0, q):
			if b.fase != "jugador" or not b.est.fichas.has(u): continue
			var d: Dictionary = Rival.decidir(b.est, u, Rival.PLANES.firme, q)
			b._elegir(u)
			if d.hasta != u.pos: await b._clic(d.hasta)
			if d.blanco:
				b._elegir(u)
				await b._clic(d.blanco.pos)
		if b.fase == "jugador": b._terminar_turno()
	await cartel()
	print(b.pelea.titulo, " en ", b._ronda(), " rondas: ", b.ui.raiz.find_children("*", "Label", true, false)[-1].text)


func _init() -> void:
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	dir = OS.get_cmdline_user_args()[0]
	Campania.ARCHIVO = "user://prueba-exp.sav"
	Campania.nueva("normal")
	var e := Campania.e
	e.lugar = "salta"; e.red.ofrecida = true
	e.ejercito[1].hombres = 40
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	await escena("Campania")
	root.msaa_3d = Viewport.MSAA_DISABLED
	await boton("Presentarte")
	await boton("Seguir")  # el nombre
	await boton("Firmar")
	await foto("x-1-capitan")
	await boton("Seguir")
	# Para las cuentas que siguen, sin los jinetes que regala Güemes y con 600 pesos más
	Campania.e.ejercito = Campania.e.ejercito.filter(func(f): return f.tipo != "C")
	Campania.e.plata = 620
	Campania.e.proxima_ofensiva = 99999
	current_scene.actualizar()
	await boton("Tu tropa")
	for t in ["TipoC", "TipoA"]:
		for n in ["Nueva", t, "Formar"]:
			await create_timer(.2).timeout
			await clic(root.get_final_transform() * root.find_children(n, "Button", true, false)[-1].get_global_rect().get_center())
	await foto("x-2-tropa")
	await boton("Listo")
	if Campania.cuantas("C") != 1 or Campania.cuantas("A") != 1: push_error("no formó caballería y cañones")
	e.lugar = "humahuaca"
	e.ejercito[2].hombres = 30; e.ejercito[3].hombres = 20; e.ejercito[4].hombres = 12
	current_scene._marca = current_scene._lugar("humahuaca")
	current_scene.actualizar()
	await foto("x-3-humahuaca")
	await boton("Expedicion")
	await foto("x-4-zonas")
	await boton("Territorio realista")
	await cartel()
	await foto("x-5-suceso")
	for c: Array in [["patrulla", 100], ["caravana", 30], ["campamento", 90], ["ejercito", 180]]:
		await evento({clase = c[0], k = .8, hombres = c[1], avistado = true})
		await foto("x-6-" + c[0])
	await evento({clase = "ejercito", k = 1.0, hombres = 230, avistado = false})
	await foto("x-6-contacto")
	await evento({clase = "emboscada", k = .5, hombres = 80, descubierta = true})
	await foto("x-6-descubierta")
	await boton("Rodearlos")
	await boton("Pausa")
	await foto("x-7-pausa")
	await boton("Seguir")
	await foto("x-7-seguir")
	await evento({clase = "emboscada", k = .5, hombres = 60, descubierta = false})
	await boton("Pelear")
	await escena("Batalla")
	await foto("x-8-emboscada")
	await boton("¡A las armas!")
	await pelear("x-9-emboscada")
	await boton("Seguir")
	await escena("Campania")
	await foto("x-10-resultado")
	await boton("Seguir")
	if Campania.e.expedicion:
		await foto("x-11-seguir")
	else:
		await boton("Expedicion")
		await boton("Territorio realista")
		await cartel()
	Campania.e.ejercito[0].hombres = 30
	await evento({clase = "ejercito", k = 1.0, hombres = 180, avistado = true})
	await boton("Esperarlos")
	await escena("Batalla")
	var b := current_scene
	b._elegir(b.est.fichas[0])
	await foto("x-12-posicion")
	b._elegir(null)
	await boton("Empezar la batalla")
	await pelear("x-13-posicion")
	await foto("x-14-final")
	await boton("Seguir")
	await escena("Campania")
	await foto("x-15-resultado")
	await boton("Seguir")
	if Campania.e.expedicion:
		current_scene.get_tree().reload_current_scene()
		await create_timer(.5).timeout
		await cartel()
		await boton("Volver a")
		while current_scene.viajando: await process_frame
	await foto("x-16-vuelta")
	if Campania.e.expedicion: push_error("no terminó la expedición")
	print("Expediciones: listo, en ", Campania.e.lugar, " con ", Campania.e)
	quit()
