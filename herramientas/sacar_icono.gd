extends SceneTree
## Las figuras del ícono del juego, sin fondo: el general de cerca y el jinete encabritado. Después, armar_icono.py.
## godot --path . --script res://herramientas/sacar_icono.gd -- <carpeta>
const Figuras := preload("res://scripts/figuras.gd")
func _init() -> void:
	load("res://scripts/opciones.gd").rico = true
	await process_frame
	for x in [["busto", "J", "quieto", .0, 2, .55, Vector3(.0, .93, 1.0), Vector3(0, .93, 0), 20.0],
			["jinete", "K", "encabrita", .7, 4, 1.35, Vector3(0, 1.0, 5), Vector3(0, .95, 0), 30.0]]:
		var v := SubViewport.new()
		v.size = Vector2i(1024, 1024)
		v.transparent_bg = true
		v.own_world_3d = true
		v.msaa_3d = Viewport.MSAA_8X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0,0,0,0)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("cdd6e0")
		e.ambient_light_energy = .7
		var w := WorldEnvironment.new()
		w.environment = e
		v.add_child(w)
		var s := DirectionalLight3D.new()
		s.rotation_degrees = Vector3(-35, 40, 0)
		s.light_color = Color("ffe2b0")
		s.light_energy = 2.2
		v.add_child(s)
		var r := DirectionalLight3D.new()
		r.rotation_degrees = Vector3(-15, 200, 0)
		r.light_color = Color("ffc860")
		r.light_energy = 2.0
		v.add_child(r)
		var m := MeshInstance3D.new()
		v.add_child(m)
		Figuras.vestir(m, x[1], 0, x[4], 3)
		Figuras.posar(m, x[2], x[3])
		m.rotation.y = x[5]
		var c := Camera3D.new()
		v.add_child(c)
		c.fov = x[8]
		c.look_at_from_position(x[6], x[7])
		c.current = true
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], x[0]])
		v.queue_free()
	quit()
