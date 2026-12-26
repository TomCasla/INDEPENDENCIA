extends "res://herramientas/muestra/foto.gd"
## Fotos del caballo, solo y al lado del soldado de la muestra.
##   godot --path . --rendering-method forward_plus --script res://herramientas/muestra/foto_caballo.gd -- caballo.glb carpeta texturas cielo.hdr soldado.glb


func _sacar() -> void:
	var a := OS.get_cmdline_user_args()
	var vista := root
	vista.msaa_3d = Viewport.MSAA_4X
	var mundo := Node3D.new()
	vista.add_child(mundo)
	mundo.add_child(_ambiente(a[3]))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-30, -35, 0)
	sol.light_color = Color("ffdcae")
	sol.light_energy = 2.1
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 16
	sol.light_angular_distance = 1.0
	mundo.add_child(sol)
	var borde := DirectionalLight3D.new()
	borde.rotation_degrees = Vector3(-18, 150, 0)
	borde.light_color = Color("a8c4ea")
	borde.light_energy = .7
	mundo.add_child(borde)
	mundo.add_child(_suelo())
	var caballo: Node3D
	if a.size() > 5:  # la figura de hoy, para comparar (es un jinete)
		var m := MeshInstance3D.new()
		Figuras.vestir(m, "C", 0, 0, 2)
		mundo.add_child(m)
		await process_frame
		Figuras.posar(m, "firme", 0.0)
		m.scale = Vector3.ONE * (2.35 / m.mesh.get_aabb().size.y)
		caballo = m
	else:
		caballo = _traer(a[0], a[2])
		mundo.add_child(caballo)
	var hombre := _traer(a[4], a[2])
	mundo.add_child(hombre)
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	# nombre, giro del caballo, punto que mira, cámara, abertura, con soldado
	var tomas := [["costado", 90.0, Vector3(0, .98, 0), Vector3(0, 1.3, 7.2), 24.0, false],
		["tres_cuartos", 42.0, Vector3(0, .98, 0), Vector3(0, 1.5, 7.0), 24.0, false],
		["cabeza", 58.0, Vector3(.8, 1.5, .68), Vector3(1.3, 1.62, 3.3), 24.0, false],
		["cara", 80.0, Vector3(1.04, 1.4, .18), Vector3(1.04, 1.45, 2.3), 21.0, false],
		["cara_frente", 24.0, Vector3(.45, 1.4, 1.0), Vector3(.7, 1.55, 3.4), 15.0, false],
		["recado", 112.0, Vector3(0, 1.3, -.05), Vector3(0, 2.1, 3.1), 28.0, false],
		["con_soldado", 62.0, Vector3(.1, 1.02, 0), Vector3(0, 1.5, 7.4), 24.0, true]]
	for t: Array in tomas:
		caballo.rotation_degrees.y = t[1]
		hombre.visible = t[5]
		hombre.position = Vector3(1.05, 0, 1.0)
		hombre.rotation_degrees.y = -8
		cam.fov = t[4]
		cam.look_at_from_position(t[3], t[2])
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("%s/%s.png" % [a[1], t[0]])
	quit()


func _traer(ruta: String, texturas: String) -> Node3D:
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	doc.append_from_file(ruta, estado)
	var n: Node3D = doc.generate_scene(estado)
	_vestir(n, texturas)
	return n
