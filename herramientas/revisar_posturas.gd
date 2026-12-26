extends SceneTree
## Primeros planos de cada postura desde varios ángulos, para revisarlas una por una antes de entregar.
## godot --path . --script herramientas/revisar_posturas.gd -- archivo.png tipo pose[@k],pose[@k]... [bando] [cat] [foco] [ángulos]
## Cada fila es una postura; las columnas, los ángulos (por defecto de frente, tres cuartos, de costado y de espaldas).
## foco: cuerpo (todo), manos (del pecho a la cintura), pies o cara. Los ángulos van en grados, separados por comas.
const FOCOS := {"cuerpo": [Vector3(0, .72, 0), 1.75], "manos": [Vector3(0, .68, .1), .72], "pies": [Vector3(0, .16, 0), .7], "cara": [Vector3(0, .93, 0), .45],
	"jinete": [Vector3(0, .85, .05), 2.15], "montado": [Vector3(0, 1.1, .1), 1.0], "bandera": [Vector3(0, 1.2, 0), 2.9], "patas": [Vector3(0, .35, 0), 1.3]}

func _init() -> void:
	_ir()

func _ir() -> void:
	var F = load("res://scripts/figuras.gd")
	var a := OS.get_cmdline_user_args()
	var tipo := a[1]
	var poses := a[2].split(",")
	var bando := int(a[3]) if a.size() > 3 else 0
	var cat := int(a[4]) if a.size() > 4 else 1
	var foco: Array = FOCOS[a[5] if a.size() > 5 else ("jinete" if tipo in ["C", "K", "L"] else "cuerpo")]
	var giros := (a[6] if a.size() > 6 else "0,43,90,145").split(",")
	var cuadro := SubViewport.new()
	const LADO := 520
	cuadro.size = Vector2i(LADO, LADO)
	cuadro.msaa_3d = Viewport.MSAA_4X
	cuadro.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(cuadro)
	var m := Node3D.new(); cuadro.add_child(m)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("9ab0c4")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b8c0d0"); e.ambient_light_energy = .75
	var w := WorldEnvironment.new(); w.environment = e; m.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, -30, 0); l.shadow_enabled = true; m.add_child(l)
	var piso := MeshInstance3D.new(); piso.mesh = PlaneMesh.new(); piso.mesh.size = Vector2(6, 6); m.add_child(piso)
	piso.material_override = StandardMaterial3D.new(); piso.material_override.albedo_color = Color("8a8468")
	var c := Camera3D.new(); m.add_child(c); c.current = true
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = foco[1]
	c.look_at_from_position(foco[0] + Vector3(0, .5, 3), foco[0])
	var f := MeshInstance3D.new(); m.add_child(f)
	F.vestir(f, tipo, bando, 10 if tipo in ["J", "K"] else 0, cat)
	f.extra_cull_margin = 9
	if tipo in ["N", "L"]:
		F.Cuerpos.llevar_asta(f, load("res://scripts/utileria.gd").bandera(bando, 2.1, .84))
	var hoja := Image.create(LADO * giros.size(), LADO * poses.size(), false, Image.FORMAT_RGB8)
	for fila in poses.size():
		var p := poses[fila].split("@")
		for col in giros.size():
			F.posar(f, p[0], float(p[1]) if p.size() > 1 else .25)
			f.rotation.y = deg_to_rad(float(giros[col]))
			for i in 2: await process_frame
			await RenderingServer.frame_post_draw
			var foto := cuadro.get_texture().get_image()
			foto.convert(Image.FORMAT_RGB8)
			hoja.blit_rect(foto, Rect2i(0, 0, LADO, LADO), Vector2i(col, fila) * LADO)
	hoja.save_png(a[0])
	quit()
