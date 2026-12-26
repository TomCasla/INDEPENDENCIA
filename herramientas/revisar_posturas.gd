extends SceneTree
## Primeros planos de cada postura desde varios ángulos, para revisarlas una por una antes de entregar.
## godot --path . --script herramientas/revisar_posturas.gd -- carpeta tipo pose[@k],pose[@k]... [bando] [cat]
## Cada fila es una postura; las columnas, de frente, tres cuartos, de costado y de espaldas.
const GIROS := [0.0, .75, PI / 2, PI * .8]

func _init() -> void:
	_ir()

func _ir() -> void:
	var F = load("res://scripts/figuras.gd")
	var a := OS.get_cmdline_user_args()
	var tipo := a[1]
	var poses := a[2].split(",")
	var bando := int(a[3]) if a.size() > 3 else 0
	var cat := int(a[4]) if a.size() > 4 else 1
	var alto := 2.2 if tipo in ["C", "K"] else 1.75
	var ancho := 1.7 if tipo in ["C", "K"] else 1.1
	var m := Node3D.new(); root.add_child(m)
	root.msaa_3d = Viewport.MSAA_4X
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("9ab0c4")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b8c0d0"); e.ambient_light_energy = .75
	var w := WorldEnvironment.new(); w.environment = e; m.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, -30, 0); l.shadow_enabled = true; m.add_child(l)
	for fila in poses.size():
		var p := poses[fila].split("@")
		for col in GIROS.size():
			var f := MeshInstance3D.new(); m.add_child(f)
			seed(1)
			F.vestir(f, tipo, bando, 10 if tipo == "J" else 0, cat)
			F.posar(f, p[0], float(p[1]) if p.size() > 1 else .25)
			f.position = Vector3((col - 1.5) * ancho, -fila * alto, 0)
			f.rotation.y = GIROS[col]
	var c := Camera3D.new(); m.add_child(c); c.current = true
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	var total := Vector2(ancho * GIROS.size(), alto * poses.size())
	var px := 330.0 / ancho
	root.size = Vector2i(total * px)
	c.size = total.y
	c.position = Vector3(0, -total.y / 2 + alto * .92, 8)
	c.rotation.x = -.0
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d_%s.png" % [a[0], tipo, bando, poses[0].split("@")[0]])
	quit()
