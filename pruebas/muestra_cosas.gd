extends SceneTree
## Lo del pueblo que no es gente, para revisar los modelos: animales, casas, iglesia, cabildo, arco o carreta.
## godot --path . --script res://pruebas/muestra_cosas.gd -- salida.jpg animales|casas|plaza|carreta|menudo [ángulo] [distancia]
const Figuras := preload("res://scripts/figuras.gd")
const Utileria := preload("res://scripts/utileria.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var m := Node3D.new()
	root.add_child.call_deferred(m)
	await process_frame
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("9ab0c4")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b8c0d0"); e.ambient_light_energy = .6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var w := WorldEnvironment.new(); w.environment = e; m.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, -35, 0); l.shadow_enabled = true; m.add_child(l)
	var piso := MeshInstance3D.new(); piso.mesh = PlaneMesh.new(); piso.mesh.size = Vector2(40, 40); m.add_child(piso)
	piso.material_override = StandardMaterial3D.new(); piso.material_override.albedo_color = Color("8a8468")
	var giro := deg_to_rad(float(a[2]) if a.size() > 2 else 0.0)
	var mallas := []  # malla, dónde, si es un animal
	var lejos := 4.2
	match a[1]:
		"animales":
			for i in 4:
				mallas.append([Figuras.bicho(["vaca", "buey", "mula", "llama"][i]), Vector3((i - 1.5) * 1.25, 0, 0), true])
		"casas":
			for i in 3:
				mallas.append([Figuras.casa(i) if i else Figuras.campanario(-1), Vector3((i - 1) * 1.5, 0, 0), false])
		"plaza":
			mallas = [[Utileria.cabildo(), Vector3(-1.6, 0, 0), false], [Utileria.arco(), Vector3(2.7, 0, 0), false]]
			lejos = 8.5
		"menudo":
			for i in 3: mallas.append([Figuras.barricada(i), Vector3((i - 1) * 1.15, 0, 0), false])
			mallas.append([Utileria.sombrero(), Vector3(0, 0, 1.2), false])
			mallas.append([Utileria.carpa(), Vector3(2.4, 0, -.6), false])
			lejos = 3.4
		"carreta":
			mallas = [[Figuras.carreta(true), Vector3(0, 0, 0), false]]
			lejos = 5.5
	for x: Array in mallas:
		var n := MeshInstance3D.new()
		n.mesh = x[0]
		if x[2]: n.material_override = Figuras.animal()
		else: Figuras.curtir(n)
		m.add_child(n)
		n.position = x[1]
		n.rotation.y = giro
		if a[1] == "casas" and x[1].x >= 0: n.rotation.y -= PI / 2 * roundi(x[1].x / 1.5 + 1)
	if a.size() > 3: lejos = float(a[3])
	var c := Camera3D.new(); m.add_child(c); c.current = true; c.fov = 40
	var y := 2.5 if a[1] == "plaza" else .6
	c.look_at_from_position(Vector3(0, y + .5, lejos), Vector3(0, y, 0))
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(a[0], .92)
	quit()
