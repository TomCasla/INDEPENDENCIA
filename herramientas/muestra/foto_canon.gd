extends "res://herramientas/muestra/foto_caballo.gd"
## El cañón con su artillero.
##   godot ... --script res://herramientas/muestra/foto_canon.gd -- canon.glb carpeta texturas cielo.hdr artillero.glb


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
	mundo.add_child(sol)
	var borde := DirectionalLight3D.new()
	borde.rotation_degrees = Vector3(-18, 150, 0)
	borde.light_color = Color("a8c4ea")
	borde.light_energy = .7
	mundo.add_child(borde)
	mundo.add_child(_suelo())
	var grupo := Node3D.new()
	mundo.add_child(grupo)
	grupo.add_child(_traer(a[0], a[2]))
	var h := _traer(a[4], a[2])
	h.position = Vector3(-1.35, 0, -.25)
	grupo.add_child(h)
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	for t: Array in [["canon", 52.0, Vector3(1.6, 2.0, 5.0), Vector3(0, .72, 0), 30.0], ["canon_detalle", 120.0, Vector3(1.0, 1.7, 3.0), Vector3(0, .66, 0), 30.0]]:
		grupo.rotation_degrees.y = t[1]
		cam.fov = t[4]
		cam.look_at_from_position(t[2], t[3])
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("%s/%s.png" % [a[1], t[0]])
	quit()
