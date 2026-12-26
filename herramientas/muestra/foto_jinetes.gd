extends "res://herramientas/muestra/foto_caballo.gd"
## Los tres jinetes montados.
##   godot ... --script res://herramientas/muestra/foto_jinetes.gd -- caballo.glb carpeta texturas cielo.hdr carpeta_glb

const ASIENTO := Vector3(0, .58, .02)


func montado(a: PackedStringArray, quien: String) -> Node3D:
	var n := Node3D.new()
	n.add_child(_traer(a[0], a[2]))
	var h := _traer("%s/v_%s.glb" % [a[4], quien], a[2])
	h.position = ASIENTO
	n.add_child(h)
	return n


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
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	cam.fov = 26.0
	cam.look_at_from_position(Vector3(0, 1.7, 7.6), Vector3(0, 1.22, 0))
	for quien in ["jinete_patriota", "jinete_realista", "jinete_miliciano"]:
		var n := montado(a, quien)
		mundo.add_child(n)
		n.rotation_degrees.y = 62
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("%s/%s.png" % [a[1], quien])
		n.queue_free()
		await process_frame
	quit()
