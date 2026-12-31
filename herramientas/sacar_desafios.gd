extends SceneTree
## Saca las fotos de los campos de los desafíos históricos. Correrla al cambiar uno de sus campos o el paisaje.
## godot --path . --resolution 1500x600 --script res://herramientas/sacar_desafios.gd [-- cuál]
const Desafios := preload("res://scripts/desafios.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Escenario := preload("res://scripts/escenario.gd")


func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	root.msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	for id: String in Desafios.TODOS:
		if args and not id in args:
			continue
		var c: Dictionary = Desafios.TODOS[id].campo
		Escenario.hora = c.hora
		Reglas.usar_campo(c)
		var e := Escenario.new()
		root.add_child(e)
		cam.position = Vector3(0, sin(.62), cos(.62)) * (Reglas.ANCHO * .98)
		cam.look_at(Vector3(0, 0, -.6))
		for i in 6: await process_frame
		await create_timer(.3).timeout
		RenderingServer.render_loop_enabled = true
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		var foto := root.get_texture().get_image()
		foto.resize(1000, 400, Image.INTERPOLATE_LANCZOS)
		foto.save_webp("res://imagenes/desafios/%s.webp" % id, true, .85)
		RenderingServer.render_loop_enabled = false
		e.free()
		print("Foto: ", id)
	quit()
