extends "res://herramientas/muestra/foto.gd"
## Una foto de cuerpo entero de cada variante.
##   godot ... --script res://herramientas/muestra/foto_tropa.gd -- carpeta_glb carpeta texturas cielo.hdr variante...

func _sacar() -> void:
	var a := OS.get_cmdline_user_args()
	var vista := root
	vista.msaa_3d = Viewport.MSAA_4X
	var mundo := Node3D.new()
	vista.add_child(mundo)
	mundo.add_child(_ambiente(a[3]))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-27, -38, 0)
	sol.light_color = Color("ffdcae")
	sol.light_energy = 2.1
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 14
	sol.light_angular_distance = 1.2
	mundo.add_child(sol)
	var borde := DirectionalLight3D.new()
	borde.rotation_degrees = Vector3(-18, 150, 0)
	borde.light_color = Color("a8c4ea")
	borde.light_energy = .7
	mundo.add_child(borde)
	mundo.add_child(_suelo())
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	cam.fov = 28.0
	cam.look_at_from_position(Vector3(0, 1.35, 4.5), Vector3(0, 1.02, 0))
	for v in a.slice(4):
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		doc.append_from_file("%s/v_%s.glb" % [a[0], v], estado)
		var n: Node3D = doc.generate_scene(estado)
		_vestir(n, a[2])
		mundo.add_child(n)
		n.rotation_degrees.y = -20
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("%s/%s.png" % [a[1], v])
		n.queue_free()
		await process_frame
	quit()
