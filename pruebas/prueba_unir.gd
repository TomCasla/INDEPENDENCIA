extends SceneTree
## Recorre las categorías con clics: reclutar y ascender en el mapa, y unir dos unidades en una batalla.
## godot --path . --script res://pruebas/prueba_unir.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Escenario := preload("res://scripts/escenario.gd")
var dir := ""


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	RenderingServer.render_loop_enabled = false  # solo se dibuja lo que se guarda; va con --fixed-fps 60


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


## Elige la estampa de una unidad y toca un botón por su nombre.
func de_fila(i: int, n: String) -> void:
	await create_timer(.2).timeout
	for x in ["Ficha%d" % i, n]:
		await clic(root.get_final_transform() * root.find_children(x, "Button", true, false)[-1].get_global_rect().get_center())


func casilla(p: Vector2i) -> void:
	var b := current_scene
	await clic(root.get_final_transform() * b.cam.unproject_position(Escenario.centro(p) + Vector3(0, .1, 0)))


func _init() -> void:
	RenderingServer.render_loop_enabled = false
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	dir = OS.get_cmdline_user_args()[0]
	Campania.ARCHIVO = "user://prueba-unir.sav"
	Campania.nueva("normal")
	var e := Campania.e
	e.red.ofrecida = true; e.jefe = "Güemes"; e.grado = 3; e.ataque = 99999; e.plata = 900
	e.habilidades = ["arenga", "sequito"]
	e.ejercito = [{tipo = "G", hombres = 40, cat = 1, exp = 3.0}, {tipo = "I", hombres = 20, cat = 0, exp = 3.5}, {tipo = "I", hombres = 20, cat = 2, exp = 9.0}, {tipo = "F", hombres = 15, cat = 1, exp = 5.0},
		{tipo = "F", hombres = 10, cat = 1, exp = 8.5}, {tipo = "C", hombres = 25, cat = 3, exp = 17.0}, {tipo = "A", hombres = 15, cat = 1, exp = 3.0}, {tipo = "I", hombres = 10, cat = 0, exp = 0.0}]
	Campania.Leales.repartir(e)
	e.lugar = "salta"
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	await escena("Campania")
	root.msaa_3d = Viewport.MSAA_DISABLED
	await boton("Tu tropa")
	await create_timer(.4).timeout
	await foto("u-1-tropa")
	await de_fila(1, "Ascender")
	revisar(e.ejercito[1].cat == 1 and e.plata == 880, "ascender: %s, %d pesos" % [e.ejercito[1], e.plata])
	await boton("Profesionales")
	await de_fila(3, "Mas5")
	revisar(e.ejercito[3].hombres == 20 and e.plata == 760, "reclutar profesionales")
	await create_timer(.3).timeout
	await foto("u-2-profesionales")
	await boton("Listo")
	e.lugar = "humahuaca"
	Campania.salir_expedicion("territorio")
	Campania.viaje = {desde = e.lugar, hasta = e.lugar, dias = 2, terreno = "quebrada", evento = {clase = "ejercito", k = 1.0, hombres = 180, jefe = "Olañeta"}}
	Campania.preparar_pelea()
	change_scene_to_file("res://escenas/batalla.tscn")
	await escena("Batalla")
	var b := current_scene
	await boton("Empezar la batalla")
	await create_timer(1.5).timeout
	# Las tres infanterías juntas: hay que elegir con cuál
	var l: Array = b.est.fichas.filter(func(f): return f.bando == 0 and f.tipo == "I")
	var libres := []
	for y in range(Reglas.ALTO - 1, 2, -1):
		for x in range(1, Reglas.ANCHO - 1):
			var p := Vector2i(x, y)
			if [p, p + Vector2i(1, 0), p + Vector2i(-1, 0)].all(func(q): return Reglas.terreno(q) == "." and (b.est.en(q) == null or b.est.en(q) in l)): libres = [p, p + Vector2i(1, 0), p + Vector2i(-1, 0)]
		if libres: break
	for i in 3:
		l[i].pos = libres[i]
		b.regs[l[i].id].position = Escenario.centro(l[i].pos)
	b._elegir(b.est.fichas[0])
	await create_timer(1.0).timeout
	await foto("u-3-general")
	b._elegir(l[0])
	await create_timer(.6).timeout
	var cuantas: int = b.est.cantidad(0)
	await boton("Unir")
	revisar(b._uniendo and b.est.cantidad(0) == cuantas, "tiene que preguntar con cuál")
	await create_timer(.4).timeout
	await foto("u-4-elegir")
	await casilla(l[1].pos)
	while b.ocupado: await process_frame
	await create_timer(.8).timeout
	revisar(b.est.cantidad(0) == cuantas - 1 and l[1].hombres == 40 and not b.regs.has(l[0].id) and b.regs[l[1].id].figuras.size() > 0, "unidas: %d hombres" % l[1].hombres)
	revisar(b.ui.tarjetas.get_child_count() == cuantas - 1, "sobra una tarjeta")
	b._elegir(l[1])
	await foto("u-5-unidas")
	# Las bajas vuelven a cada una
	l[1].hombres = 30
	b.velocidad = 8.0  # así el final no espera el clic
	b._final("gana")
	await cartel()
	await foto("u-6-final")
	await boton("Seguir")
	await escena("Campania")
	e = Campania.e
	revisar(e.ejercito.size() == 8 and e.ejercito[1].hombres + e.ejercito[2].hombres <= 40, "vuelven a ser dos")
	await foto("u-7-vuelta")
	print("Unir: listo")
	quit()
