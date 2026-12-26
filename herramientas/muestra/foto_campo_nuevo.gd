extends SceneTree
## Tres fotos de un campo: la vista de juego, de cerca a la altura de la tropa y el paisaje de fondo.
## godot --path . --script herramientas/muestra/foto_campo_nuevo.gd -- carpeta antes|despues [toma]
const Escenario := preload("res://scripts/escenario.gd")

func _init() -> void:
	_ir()

func _ir() -> void:
	var a := OS.get_cmdline_user_args()
	Escenario.rico = a[1] == "despues"
	Engine.set_meta("campo_rico", Escenario.rico)
	seed(5)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, false)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	var b: Node = load("res://escenas/batalla.tscn").instantiate()
	root.add_child(b)
	RenderingServer.render_loop_enabled = false  # sin placa de video, dibujar de más tarda
	for i in 30: await process_frame
	b.esc.limpiar_marcas()
	for c in root.find_children("*", "CanvasLayer", true, false): c.visible = false
	var cam := Camera3D.new(); b.add_child(cam)
	var tropa: Array = b.regs.values().filter(func(r): return r.bando == 0 and r.tipo == "I")
	var r: Node3D = tropa[0]
	var tomas := [
		["juego", Vector3(0, 8.6, 11.5), Vector3(0, 0, .3), 40.0],
		["cerca", r.position + Vector3(-1.5, .95, 2.3), r.position + Vector3(.3, .35, -.6), 38.0],
		["fondo", Vector3(-3.5, 2.6, 7.0), Vector3(1.0, .8, -6.0), 55.0],
	]
	for t: Array in tomas:
		if a.size() > 2 and t[0] != a[2]:
			continue
		cam.current = true
		cam.fov = t[3]
		cam.look_at_from_position(t[1], t[2])
		if Escenario.rico:
			var at := CameraAttributesPractical.new()
			if t[0] == "cerca":
				at.dof_blur_far_enabled = true
				at.dof_blur_far_distance = 7.0
				at.dof_blur_far_transition = 8.0
				at.dof_blur_amount = .06
			cam.attributes = at
		for i in 6: await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 6: await process_frame
		cam.current = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [a[0], a[1], t[0]])
		RenderingServer.render_loop_enabled = false
	quit()
