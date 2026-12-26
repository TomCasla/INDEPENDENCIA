extends SceneTree
## Una fila de gente del pueblo, de frente o de espaldas, para revisar los modelos.
## godot --path . --script res://pruebas/muestra_vecinos.gd -- salida.jpg [pose] [ángulo] [alto del cuadro] [desde qué número]
const Figuras := preload("res://scripts/figuras.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var pose := a[1] if a.size() > 1 else "quieto"
	var m := Node3D.new()
	root.add_child.call_deferred(m)
	await process_frame
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("9ab0c4")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b8c0d0"); e.ambient_light_energy = .6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var w := WorldEnvironment.new(); w.environment = e; m.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, -30, 0); l.shadow_enabled = true; m.add_child(l)
	var piso := MeshInstance3D.new(); piso.mesh = PlaneMesh.new(); piso.mesh.size = Vector2(12, 12); m.add_child(piso)
	piso.material_override = StandardMaterial3D.new(); piso.material_override.albedo_color = Color("8a8468")
	var desde := int(a[4]) if a.size() > 4 else 0
	for fila in 2:
		for i in 8:
			var f := MeshInstance3D.new()
			m.add_child(f)
			var n := desde + i + (100 if i == 7 else 0)
			Figuras.vestir(f, "V" if fila else "M", 0, n)
			f.position = Vector3((i - 3.5) * .55, 0, -.9 * fila)
			f.position.y = .75 * fila
			f.rotation.y = deg_to_rad(float(a[2]) if a.size() > 2 else 0.0)
			if i == 7: f.scale = Vector3.ONE * .66
			Figuras.posar(f, pose, i / 8.0)
	var c := Camera3D.new(); m.add_child(c); c.current = true
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = float(a[3]) if a.size() > 3 else 2.4
	var y := .95 if c.size > 2 else 1.0
	c.look_at_from_position(Vector3(0, y + .3, 4), Vector3(0, y, 0))
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(a[0], .92)
	quit()
