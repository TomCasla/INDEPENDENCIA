extends SceneTree
## La marcha en el mapa: que la tropa no salte ni zigzaguee en una expedición, y los carteles de los bandidos.
## godot --fixed-fps 60 --path . --script res://pruebas/prueba_marcha.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
var dir := ""


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	RenderingServer.render_loop_enabled = false


func botones() -> Array:
	return current_scene.ui._cartel.find_children("*", "Button", true, false).map(func(b): return b.text)


func _init() -> void:
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	load("res://scripts/opciones.gd").valores.escenas = false
	dir = OS.get_cmdline_user_args()[0]
	Campania.ARCHIVO = "user://prueba-marcha.sav"
	Campania.nueva("normal")
	var e := Campania.e
	e.lugar = "humahuaca"; e.grado = 1; e.red.ofrecida = true; e.jefe = "Belgrano"; e.contrato = Campania._contrato("Belgrano", 0)
	e.ataque = 99999; e.proxima_ofensiva = 99999
	e.ejercito.append({tipo = "C", hombres = 20, cat = 1, exp = 3.0})
	e.ejercito[1].hombres = 40
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	await create_timer(1).timeout
	while current_scene == null or current_scene.name != "Campania": await process_frame
	var m := current_scene
	m.ui.cerrar_cartel()
	m.ui.elegir(func(): pass)
	for zona in ["alrededores", "territorio"]:
		var donde := func() -> Vector2: return m.maqueta._huella[0] if m.maqueta._huella else Vector2.ZERO
		await create_timer(.5).timeout
		m._salir_expedicion(zona)
		var antes: Vector2 = m._marca + m.maqueta._corrido
		var rumbo := Vector2.ZERO
		var peor := 0.0
		var salto := 0.0
		var t := 0.0
		var sacada := false
		while not m.ui.hay_cartel():
			await process_frame
			var d := root.get_process_delta_time()
			t += d
			var q: Vector2 = m._marca + m.maqueta._corrido
			var v := (q - antes) / d
			salto = maxf(salto, v.length())
			if q.distance_to(antes) > .01:
				if rumbo != Vector2.ZERO: peor = maxf(peor, absf(rumbo.angle_to(v)) / d)
				rumbo = v
			antes = q
			if t > 1.3 and not sacada:
				sacada = true
				await foto("m-" + zona)
				antes = m._marca + m.maqueta._corrido
		print("%s: %.1f s, velocidad máxima %.1f, giro máximo %.1f rad/s" % [zona, t, salto, peor])
		if salto > 20 or peor > 15: push_error("la tropa salta o zigzaguea")
		m.ui.elegir(func(): pass)
		m._volver()
		t = 0
		while m.viajando and t < 10:
			await process_frame
			t += root.get_process_delta_time()
		if m.viajando: push_error("no volvió: %s %s" % [Campania.e.expedicion, Campania.viaje])
	for n in [30, 90]:
		e.ejercito = [{tipo = "G", hombres = n, cat = 1, exp = 3.0}]
		Campania.viaje = {desde = e.lugar, hasta = e.lugar, dias = 1, terreno = "quebrada", evento = {clase = "bandidos", k = .5, hombres = 25}}
		m._evento(Campania.viaje.evento)
		var b := botones()
		print(n, " hombres: ", b)
		if ("Dejarlos ir" in b) != (n >= 80): push_error("bandidos con %d hombres" % n)
		await create_timer(.3).timeout
		await foto("m-bandidos-%d" % n)
	m._pelear()
	await create_timer(.35, true, false, true).timeout
	await foto("m-carga")
	while current_scene == null or current_scene.name != "Batalla": await process_frame
	print("Marcha: listo")
	quit()
