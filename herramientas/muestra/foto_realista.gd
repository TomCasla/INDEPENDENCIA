extends SceneTree
## Las tres escenas de la estética realista (el festejo, el campamento y la batalla con su interfaz),
## la tropa de cerca, una plaza y el fondo desde el campo.
## godot --path . --script herramientas/muestra/foto_realista.gd -- carpeta antes|despues festejo|campamento|batalla|tropa|plaza|fondo[,...] [escala]
const Escenario := preload("res://scripts/escenario.gd")


func _init() -> void:
	_ir()


func _ir() -> void:
	var a := OS.get_cmdline_user_args()
	Escenario.Opciones.rico = a[1] == "despues"
	seed(5)
	for cual in a[2].split(","):
		RenderingServer.render_loop_enabled = false  # sin placa de video, dibujar de más tarda
		if cual == "batalla":
			await _batalla()
		else:
			await _escena(cual)
		if a.size() > 3:
			root.scaling_3d_scale = float(a[3])
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [a[0], a[1], cual])
		RenderingServer.render_loop_enabled = false
		for c in root.get_children():
			c.queue_free()
		await process_frame
	quit()


func _batalla() -> void:
	var b: Node = load("res://escenas/batalla.tscn").instantiate()
	root.add_child(b)
	for i in 10: await process_frame
	b.ui.cerrar_cartel()
	b._ubicar("normal")
	for i in 40: await process_frame
	for i in 10: await process_frame


func _escena(cual: String) -> void:
	var c: CanvasLayer = load("res://scripts/cinematica.gd").new()
	root.add_child(c)
	c.azar.seed = 4
	c.campo = Node3D.new()
	root.add_child(c.campo)
	c.cam = Camera3D.new()
	c.campo.add_child(c.cam)
	var U := load("res://scripts/utileria.gd")
	if cual == "campamento":
		c.lugar("quebrada", "tarde", false)
		for p: Array in [[-2.0, -1.05, 1.2, 1.5], [2.6, -1.0, -1.15, 1.5], [-3.9, -2.6, .3, 1.4], [3.6, -3.2, -.2, 1.4]]:
			c.cosa(U.carpa(), p[0], p[1], p[2], Vector3.ONE * p[3])
		for i in 6:
			c.poner("I", 0, -1.72 + i * .27 + (i % 2) * .02, .28 - (i % 2) * .22, 12, "quieto", 0, 1)
		for x: Array in [[-.05, -.35, 75, 0], [-.35, -1.25, 100, 1], [.55, -1.1, 60, 2], [1.2, -.1, -70, 4]]:
			c.poner("C", 0, x[0] + .2, x[1], x[2], "quieto", x[3], 1)
		c.poner("S", 0, 1.95, .1, -60, "quieto", 0, 1)
		c.cam.fov = 36
		c.cam.look_at_from_position(Vector3(.15, .78, 2.75), Vector3(.05, .52, -1.0))
	elif cual == "plaza":
		c.plaza("ciudad", "tarde", false)
		for i in 16:
			c.poner("I", 0, -.9 + (i % 8) * .26, -1.2 - (i / 8) * .35, 0, "firme", 0, 1 + i % 2)
		c.poner("J", 0, 0, -.3, 0, "quieto", 64, 2, 1.05)
		c.cam.fov = 42
		c.cam.look_at_from_position(Vector3(.5, .95, 3.2), Vector3(-.2, 1.15, -3))
	elif cual == "tropa":
		c.lugar("valle", "valle", false)
		for i in 10:
			c.poner("I" if i % 5 < 3 else "F", 0, -.72 + (i % 5) * .3 + (i / 5) * .13, .5 - (i / 5) * .4, 14, "quieto", 0, 1 + i % 2)
		c.poner("C", 0, 1.35, -.1, -38, "quieto", 0, 2)
		c.poner("C", 0, -1.5, -.6, 32, "quieto", 4, 2)
		c.cam.fov = 28
		c.cam.look_at_from_position(Vector3(.1, .62, 2.6), Vector3(.02, .44, 0))
	elif cual == "fondo":
		c.lugar("valle", "valle", false)
		for r in 4:
			for i in 15:
				c.poner("I" if r % 2 else "F", 0, -3.6 + r * 1.9 + (i % 5) * .23, 1.6 - (i / 5) * .26 - r * .7, 180, "quieto", 0, 1 + r % 2)
		for r in 3:
			for i in 15:
				c.poner("I", 1, -2.4 + r * 1.9 + (i % 5) * .23, -5.2 - (i / 5) * .26, 0, "quieto", 0, 1)
		for i in 5:
			c.poner("C", 0, 3.4 + (i % 3) * .42, .3 - (i / 3) * .7, 180, "quieto", i, 1)
		c.bandera(0, -.6, 1.2, 1.3, .6)
		c.cam.fov = 48
		c.cam.look_at_from_position(Vector3(-.6, 2.3, 6.4), Vector3(-1.4, 1.35, -4.0))
	else:
		c.lugar("valle", "valle", false)
		c.poner("J", 0, -.18, .75, 0, "festejo", 64, 2, 1.08)
		for i in 7:
			c.poner("F", 0, -2.05 + (i % 4) * .27 + (i / 4) * .12, .45 - (i / 4) * .32, 14, "festejo" if i % 3 else "quieto", 0, 1 + i % 2)
		for i in 22:
			var fila := i / 9
			c.poner("I", 0, -.95 + (i % 9) * .33 + fila * .15 + c.azar.randf_range(-.03, .03), .2 - fila * .36, c.azar.randf_range(-16, 10), "festejo", 0, 1 + i % 2)
		c.poner("C", 0, 2.2, -.75, -30, "quieto", 1, 1)
		c.bandera(0, -.80, .25, 1.45, .66)
		c.cam.fov = 35
		c.cam.look_at_from_position(Vector3(.05, .74, 2.6), Vector3(.05, .80, 0))
	for i in 40: await process_frame
