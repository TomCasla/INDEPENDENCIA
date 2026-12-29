extends SceneTree
## Recorre los contratos con clics: firma, victorias que cuentan, ascensos hasta coronel, cambio de jefe, vencimiento y carga.
## godot --path . --script res://pruebas/prueba_contratos.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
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


func en(k: String) -> Vector2:
	return root.get_final_transform() * current_scene.a_pantalla(current_scene._donde(k))


func cartel() -> void:
	while not current_scene.ui.hay_cartel(): await process_frame
	await create_timer(.3).timeout


## Gana una pelea sin bajas y vuelve al mapa, como al terminar la batalla.
func ganar(n: int) -> void:
	var e := Campania.e
	e.peleas = 0.0
	if e.expedicion.is_empty():
		e.lugar = "humahuaca"
		Campania.salir_expedicion("territorio")
	Campania.viaje = {desde = e.lugar, hasta = e.lugar, dias = 2, terreno = "quebrada", evento = {clase = "patrulla", k = 1.0, hombres = n}}
	Campania.preparar_pelea()
	Campania.cerrar_pelea("gana", Campania.pelea.propias.map(func(f): return {pie = f.hombres, huidos = 0, caidos = 0}))
	await recargar()


func recargar() -> void:
	reload_current_scene()
	await create_timer(.6).timeout


## Lleva la tropa de golpe a otro lugar.
func llevar(l: String) -> void:
	Campania.e.lugar = l
	current_scene._marca = current_scene._lugar(l)
	current_scene.actualizar()
	await create_timer(.2).timeout


func revisar(cond: bool, que: String) -> void:
	if not cond: push_error("FALLA: " + que)


func _init() -> void:
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	dir = OS.get_cmdline_user_args()[0]
	Campania.ARCHIVO = "user://prueba-con.sav"
	Campania.nueva("normal")
	var e := Campania.e
	e.lugar = "salta"
	e.ejercito[1].hombres = 40
	e.red.ofrecida = true  # Macacha tiene su propia prueba
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	await escena("Campania")
	root.msaa_3d = Viewport.MSAA_DISABLED
	await boton("Presentarte")
	await boton("Seguir")  # el nombre, que esta partida no tenía
	await boton("Firmar")
	Campania.e.ataque = 99999  # los sitios tienen su propia prueba
	Campania.e.proxima_ofensiva = 99999  # y las ofensivas
	await foto("k-1-capitan")
	await boton("Seguir")
	await foto("k-2-panel")
	revisar(buscar("Firmar") == null, "ofrece firmar con un contrato en curso")
	await ganar(100)
	await foto("k-3-una")
	await boton("Seguir")
	current_scene._evento({clase = "patrulla", k = 1.0, hombres = 90})
	await foto("k-4-cuenta")
	for i in 2:
		await ganar(100)
		if i == 0: await boton("Seguir")
	await foto("k-5-cumplido")
	await boton("Seguir")
	await foto("k-6-mayor")
	await boton("Seguir")
	await boton("Volver a")
	while current_scene.viajando: await process_frame
	await foto("k-7-sin-contrato")
	# Cambio de jefe
	await llevar("tucuman")
	await boton("Firmar con")
	await foto("k-8-oferta")
	await boton("Firmar")
	await foto("k-9-firmado")
	revisar(Campania.e.jefe == "Belgrano" and Campania.e.contrato.jefe == "Belgrano", "cambio de jefe")
	# Se vence descansando
	Campania.e.dia = Campania.e.contrato.vence - 1
	Campania.e.sin_descanso = 5
	current_scene.actualizar()
	await foto("k-10-por-vencer")
	await boton("Descansar")
	await boton("Dormir")  # el fogón
	await foto("k-11-vencido")
	await boton("Seguir")
	Campania.e.ejercito = [{tipo = "G", hombres = 20, cat = 1, exp = 3.0}, {tipo = "I", hombres = 5, cat = 0, exp = 0.0}]  # sin lo que regalaron los generales
	Campania.Leales.repartir(Campania.e)
	await llevar("salta")
	await boton("Firmar con")
	await foto("k-12-segunda")
	await boton("Firmar")
	revisar(Campania.hombres() == 100, "refuerzo")
	Campania.e.carta = "vencido"
	revisar("venció" in current_scene._balance({clase = "bandidos", hombres = 30}), "aviso de vencido en el encuentro")
	Campania.e.carta = ""
	# Teniente coronel: la noticia sigue ahí si se corta y se carga la partida
	Campania.e.contrato.victorias = 2
	await ganar(100)
	Campania.e = {}
	Campania.cargar()
	await recargar()
	await foto("k-13-teniente")
	await boton("Seguir")
	await boton("Volver a")
	while current_scene.viajando: await process_frame
	await llevar("salta")
	await boton("Firmar con")
	await boton("Firmar")
	# Victoria en un viaje, con el resultado cerrado con Esc
	Campania.e.contrato.victorias = 2
	Campania.viaje = {desde = "salta", hasta = "jujuy", camino = 2, dias = 2, terreno = "lomas", evento = {clase = "ejercito", k = 1.0, hombres = 150}}
	Campania.preparar_pelea()
	Campania.cerrar_pelea("gana", Campania.pelea.propias.map(func(f): return {pie = f.hombres, huidos = 0, caidos = 0}))
	await recargar()
	for ap in [true, false]:
		var t := InputEventKey.new()
		t.keycode = KEY_ESCAPE; t.pressed = ap
		Input.parse_input_event(t)
		await process_frame
	await foto("k-14-coronel")
	await boton("Seguir")
	revisar(Campania.e.grado == 4 and Campania.e.carta == "", "coronel")
	await foto("k-15-final")
	current_scene._ayuda(func(): pass)
	await foto("k-16-ayuda")
	print("Contratos: listo, ", Campania.e)
	quit()
