extends SceneTree
## Hoja con los cuadros de cada animación: -- <archivo.png> [muertes|retratos|categorias]
const Figuras := preload("res://scripts/figuras.gd")
const Poses := preload("res://scripts/poses.gd")


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var que := a[1] if a.size() > 1 else ""
	var filas := [["I", "quieto"], ["F", "marcha"], ["I", "carga"], ["I", "pelea"], ["F", "dispara"], ["F", "recarga"], ["I", "huida"], ["I", "festejo"],
		["J", "pelea"], ["J", "quieto"], ["S", "quieto"], ["S", "pelea"], ["T", "redobla"], ["I", "clava"], ["F", "rodilla_tira"], ["C", "quieto"], ["C", "marcha"], ["C", "pelea"], ["C", "encabrita"]]
	if que == "muertes":
		filas = [["I", "muere0"], ["F", "muere1"], ["I", "muere2"], ["F", "muere3"], ["I", "muere4"], ["F", "muere5"], ["C", "muere0"], ["C", "muere1"]]
	if que == "retratos":
		filas = [["I", "quieto"], ["F", "quieto"], ["J", "quieto"], ["S", "quieto"], ["T", "quieto"], ["C", "quieto"]]
	if que == "categorias":
		# Una fila por categoría y bando: infante, fusilero, sargento, tambor, jinete y artillero; al final, el general a pie y a caballo
		filas = [["", 0], ["", 0], ["", 1], ["", 1], ["", 2], ["", 2], ["", 3], ["", 3]]
	var t := Time.get_ticks_msec()
	var columnas := 2 if que != "muertes" else 1
	var cuadros := 6
	for i in filas.size():
		for k in cuadros:
			var f: Array = filas[i]
			var m := MeshInstance3D.new()
			root.add_child(m)
			Figuras.bandidos = que == "retratos" and k > 3
			if que != "categorias": Figuras.vestir(m, f[0], k % 2, k % 4)
			if que == "categorias":
				Figuras.vestir(m, ["I", "F", "S", "C", "J", "K"][k], i % 2, k, f[1])
				m.position = Vector3((i % 2) * 8.7 + k * 1.35, 0, (i / 2) * 1.9)
				m.rotation.y = .5
				continue
			var una: bool = f[1] in Poses.UNA_VEZ
			Figuras.posar(m, f[1], k / (5.0 if una else 6.0))
			var ancho := 1.35 if que != "muertes" else 1.9
			m.position = Vector3((i % columnas) * (ancho * 6 + .6) + k * ancho, 0, (i / columnas) * (1.9 if que != "muertes" else 2.2))
			m.rotation.y = .7 if que != "retratos" else [.0, .5, 1.6, 3.14, -.6, .3][k]
	print("%d ms; triángulos de un infante: %d, de un jinete: %d" % [Time.get_ticks_msec() - t, _cuenta("I"), _cuenta("C")])
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(80, 80)
	piso.material_override = StandardMaterial3D.new()
	piso.material_override.albedo_color = Color("7a8a5a")
	root.add_child(piso)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-45, 40, 0)
	s.shadow_enabled = true
	s.light_energy = 1.2
	root.add_child(s)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("8a9a6a")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("dfe6f0")
	e.environment.ambient_light_energy = .6
	root.add_child(e)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	var n := ceili(float(filas.size()) / columnas)
	var paso := 1.9 if que != "muertes" else 2.2
	c.size = n * paso * .62 + 1.5
	var medio := Vector3((columnas * (1.35 if que != "muertes" else 1.9) * 6 + (columnas - 1) * .6 - 1.2) / 2, .5, (n - 1) * paso / 2)
	c.position = medio + Vector3(0, 12, 16)
	root.add_child(c)
	c.look_at(medio)
	c.make_current()
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()


func _cuenta(t: String) -> int:
	var m := MeshInstance3D.new()
	Figuras.vestir(m, t, 0)
	var n: int = m.mesh.surface_get_array_index_len(0) / 3
	m.free()
	return n
