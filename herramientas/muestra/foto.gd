extends SceneTree
## Saca las fotos de la muestra con la luz de la calidad Alta (Forward+).
##   godot --path . --rendering-method forward_plus --script res://herramientas/muestra/foto.gd -- soldado.glb carpeta texturas cielo.hdr
## "actual" como quinto argumento pone en su lugar la figura de hoy.

const Figuras := preload("res://scripts/figuras.gd")
# [nombre, textura de Poly Haven, repeticiones por metro, fuerza del relieve]
const TELAS := {
	pano_azul = ["wool_boucle", 13.0, .4], pano_rojo = ["wool_boucle", 13.0, .4], fieltro = ["wool_boucle", 16.0, .25],
	manta = ["wool_boucle", 4.0, 1.0], lienzo = ["rough_linen", 5.0, .8], cuero_blanco = ["brown_leather", 5.0, .5],
	cuero_negro = ["brown_leather", 4.0, .45], cuero_pardo = ["brown_leather", 3.5, .9], madera = ["dark_wood", 1.6, .5],
	pano_casaca = ["wool_boucle", 13.0, .4], poncho = ["rough_linen", 4.0, 1.0], poncho_banda = ["rough_linen", 4.0, 1.0],
	pano_chiripa = ["rough_linen", 4.0, 1.0], sombrero = ["wool_boucle", 16.0, .25], cuero_bota = ["brown_leather", 4.0, .45], faja = ["rough_linen", 9.0, .8],
	madera_pintada = ["dark_wood", 1.4, .5],
	pelaje = ["brown_leather", 2.2, .3], cuero_suela = ["brown_leather", 3.0, .8], matra = ["rough_linen", 7.0, 1.0],
	jerga = ["rough_linen", 6.0, 1.0], vellon = ["wool_boucle", 8.0, 1.2],
}


func _init() -> void:
	_sacar()


func _sacar() -> void:
	var a := OS.get_cmdline_user_args()
	var vista := root
	vista.msaa_3d = Viewport.MSAA_4X
	var mundo := Node3D.new()
	vista.add_child(mundo)
	mundo.add_child(_ambiente(a[3]))

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-27, -38, 0)
	sol.light_color = Color("ffdcae")
	sol.light_energy = 2.1
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 14
	sol.light_angular_distance = 1.2
	mundo.add_child(sol)
	var borde := DirectionalLight3D.new()
	borde.rotation_degrees = Vector3(-18, 150, 0)
	borde.light_color = Color("a8c4ea")
	borde.light_energy = .7
	mundo.add_child(borde)
	mundo.add_child(_suelo())

	var figura: Node3D
	if a.size() > 4:
		var m := MeshInstance3D.new()
		Figuras.vestir(m, "F", 0, 0, 2)
		mundo.add_child(m)
		await process_frame
		Figuras.posar(m, "firme", 0.0)
		var caja := m.mesh.get_aabb()
		m.scale = Vector3.ONE * (1.95 / caja.size.y)
		figura = m
	else:
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		doc.append_from_file(a[0], estado)
		figura = doc.generate_scene(estado)
		mundo.add_child(figura)
		_vestir(figura, a[2])

	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	# nombre, giro de la figura, punto que mira, distancia, altura de la cámara, abertura
	var tomas := [["frente", -22.0, Vector3(0, .98, 0), 4.6, 1.35, 28.0], ["espalda", 155.0, Vector3(0, .98, 0), 4.6, 1.45, 28.0],
		["cara", -18.0, Vector3(0, 1.64, 0), 1.55, 1.66, 24.0], ["pecho", 24.0, Vector3(0, 1.22, 0), 2.1, 1.35, 28.0]]
	for t: Array in tomas:
		figura.rotation_degrees.y = t[1]
		cam.fov = t[5]
		cam.look_at_from_position(Vector3(0, t[4], t[3]), t[2])
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("%s/%s.png" % [a[1], t[0]])
		if a.size() > 4:
			break
	quit()


func _ambiente(cielo: String) -> WorldEnvironment:
	var e := Environment.new()
	var mat := PanoramaSkyMaterial.new()
	mat.panorama = ImageTexture.create_from_image(Image.load_from_file(cielo))
	e.sky = Sky.new()
	e.sky.sky_material = mat
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = .75
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_white = 6.0
	e.ssao_enabled = true
	e.ssao_radius = .18
	e.ssao_intensity = 3.0
	e.ssil_enabled = true
	e.glow_enabled = true
	e.glow_intensity = .25
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.1
	var w := WorldEnvironment.new()
	w.environment = e
	var c := CameraAttributesPractical.new()
	c.dof_blur_far_enabled = true
	c.dof_blur_far_distance = 7.0
	c.dof_blur_far_transition = 6.0
	c.dof_blur_amount = .08
	w.camera_attributes = c
	return w


func _textura(ruta: String) -> ImageTexture:
	var i := Image.load_from_file(ruta)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _vestir(n: Node, texturas: String) -> void:
	if n is MeshInstance3D:
		for s in n.mesh.get_surface_count():
			var m: StandardMaterial3D = n.mesh.surface_get_material(s)
			var nombre := m.resource_name
			m.vertex_color_use_as_albedo = true
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if TELAS.has(nombre):
				var t: Array = TELAS[nombre]
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * t[1]
				m.normal_enabled = true
				m.normal_texture = _textura("%s/%s_nor_gl.jpg" % [texturas, t[0]])
				m.normal_scale = t[2]
				# la trama de la tela o el cuero, en grises, sobre el color propio
				m.albedo_texture = _textura("%s/%s_gris.jpg" % [texturas, t[0]])
			if nombre in ["bronce", "hierro", "plata", "oro"]:
				m.roughness = .48
			if nombre in ["pano_casaca", "poncho", "poncho_banda", "pano_chiripa", "sombrero", "pano_azul", "pano_rojo", "fieltro", "manta", "matra", "jerga", "vellon"]:
				m.rim_enabled = true
				m.rim = .18
			if nombre == "pelaje":
				m.albedo_texture = _textura("%s/pelo_gris.jpg" % texturas)  # pelo corto
				m.normal_texture = _textura("%s/pelo_nor.jpg" % texturas)
				m.normal_scale = .45
				m.uv1_scale = Vector3.ONE * 3.2
				m.rim_enabled = true
				m.rim = .22
				m.rim_tint = .7
			if nombre == "piel":
				m.subsurf_scatter_enabled = true
				m.subsurf_scatter_strength = .12
				m.subsurf_scatter_skin_mode = true
	for h in n.get_children():
		_vestir(h, texturas)


func _suelo() -> Node3D:
	var todo := Node3D.new()
	var p := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(80, 80)
	p.mesh = plano
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://imagenes/terreno/tierra.webp")
	m.normal_enabled = true
	m.normal_texture = load("res://imagenes/terreno/tierra-relieve.webp")
	m.uv1_scale = Vector3.ONE * 34
	m.albedo_color = Color(.86, .8, .7)
	m.roughness = 1.0
	p.material_override = m
	todo.add_child(p)
	return todo
