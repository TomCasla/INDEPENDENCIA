extends SceneTree
## Hoja con los cuadros de cada animación: -- <archivo.png>
const Figuras := preload("res://scripts/figuras.gd")


func _init() -> void:
	await process_frame
	var t := Time.get_ticks_msec()
	var l := Figuras.pendientes()
	for c in l: c.call()
	print("%d mallas en %d ms" % [l.size(), Time.get_ticks_msec() - t])
	var filas := [["F", "marcha"], ["I", "carga"], ["I", "pelea"], ["F", "dispara"], ["F", "recarga"], ["I", "huida"], ["I", "festejo"],
		["J", "pelea"], ["J", "festejo"], ["S", "pelea"], ["S", "dispara"], ["C", "marcha"], ["C", "pelea"], ["C", "festejo"]]
	for i in filas.size():
		for k in 6:
			var m := MeshInstance3D.new()
			var f: Array = filas[i]
			m.mesh = Figuras.montado(k % 2, k % 4, f[1], k / 6.0) if f[0] == "C" else Figuras.soldado(f[0], k % 2, f[1], k / 6.0)
			m.position = Vector3((i % 7) * 7.2 + k * 1.05, -(i / 7) * 2.0, 0)
			if i % 7 > 3: m.position += Vector3(-28.8, -4.2, 0)
			m.rotation.y = 1.0
			root.add_child(m)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-40, 20, 0)
	root.add_child(s)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("8a9a6a")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = .5
	root.add_child(e)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 9
	c.position = Vector3(13.6, -2.4, 10)
	root.add_child(c)
	c.make_current()
	for i in 3: await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
