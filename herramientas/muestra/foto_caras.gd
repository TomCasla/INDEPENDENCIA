extends "res://herramientas/muestra/foto.gd"
## Retratos de cerca.  -- carpeta_glb carpeta texturas cielo.hdr variante...

func _sacar() -> void:
	var a := OS.get_cmdline_user_args()
	var vista := root
	vista.msaa_3d = Viewport.MSAA_4X
	var mundo := Node3D.new()
	vista.add_child(mundo)
	var amb := _ambiente(a[3])
	amb.environment.ssao_radius = .04
	amb.environment.ssao_intensity = 1.5
	mundo.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-24, -36, 0)
	sol.light_color = Color("ffe0b8")
	sol.light_energy = 1.7
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 5
	sol.light_angular_distance = 2.0
	mundo.add_child(sol)
	var borde := DirectionalLight3D.new()
	borde.rotation_degrees = Vector3(-10, 140, 0)
	borde.light_color = Color("a8c4ea")
	borde.light_energy = .8
	mundo.add_child(borde)
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	cam.fov = 20.0
	for v in a.slice(4):
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		doc.append_from_file("%s/v_%s.glb" % [a[0], v], estado)
		var n: Node3D = doc.generate_scene(estado)
		_vestir(n, a[2])
		mundo.add_child(n)
		n.rotation_degrees.y = -20
		cam.look_at_from_position(Vector3(0, 1.69, 1.55), Vector3(0, 1.66, 0))
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("%s/cara_%s.png" % [a[1], v])
		n.queue_free()
		await process_frame
	quit()
