extends "res://herramientas/muestra/foto_jinetes.gd"
## Muestra de campo y luz: amanecer en la quebrada, con todas las muestras juntas.
##   godot ... --script res://herramientas/muestra/foto_campo.gd -- caballo.glb carpeta texturas cielo.hdr carpeta_glb canon.glb

var azar := RandomNumberGenerator.new()
var lomas := FastNoiseLite.new()
var mancha := FastNoiseLite.new()
var mundo: Node3D
var hechos := {}


func alto(x: float, z: float) -> float:
	var llano := smoothstep(11.0, 34.0, Vector2(x, z + 6).length())  # el centro, casi plano
	var h := lomas.get_noise_2d(x, z) * 4.5 * llano + lomas.get_noise_2d(x * 5, z * 5) * .06
	# las laderas de la quebrada, a los costados y al fondo
	var borde := maxf(absf(x) - 70.0, -z - 130.0)
	if borde > 0:
		h += pow(borde / 45.0, 1.4) * 13.0 * (1.0 + .7 * lomas.get_noise_2d(x * 2.2, z * 2.2) + .25 * lomas.get_noise_2d(x * 9, z * 9))
	return h


func _terreno() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 320
	var lado := 320.0
	for j in n + 1:
		for i in n + 1:
			var x := (float(i) / n - .5) * lado
			var z := (float(j) / n - .5) * lado - 60
			var h := alto(x, z)
			var m := mancha.get_noise_2d(x, z)
			var col := Color(.80, .70, .56).lerp(Color(.62, .55, .34), smoothstep(-.05, .35, m))  # tierra y pasto seco
			if h > 5:  # franjas de colores de los cerros
				var f := sin(h * .55 + m * 3.0)
				col = col.lerp(Color(.72, .40, .28), smoothstep(5.0, 12.0, h)).lerp(Color(.80, .66, .48), maxf(0, f) * .7).lerp(Color(.48, .34, .36), maxf(0, -f) * .5)
			st.set_color(col.srgb_to_linear() * 1.5)
			st.set_uv(Vector2(x, z) / 2.6)
			st.add_vertex(Vector3(x, h, z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	var p := MeshInstance3D.new()
	p.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://imagenes/terreno/tierra.webp")
	m.normal_enabled = true
	m.normal_texture = load("res://imagenes/terreno/tierra-relieve.webp")
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	p.material_override = m
	mundo.add_child(p)


func _sembrar(malla: Mesh, mat: Material, cuantos: int, area: Rect2, lo: float, hi: float, filtro := 0.0, hundir := .0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	var t: Array[Transform3D] = []
	while t.size() < cuantos:
		var x := area.position.x + azar.randf() * area.size.x
		var z := area.position.y + azar.randf() * area.size.y
		if filtro != 0.0 and mancha.get_noise_2d(x * 3, z * 3) < filtro:
			continue
		var s := azar.randf_range(lo, hi)
		t.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, alto(x, z) - hundir * s, z)))
	mm.instance_count = cuantos
	for i in cuantos:
		mm.set_instance_transform(i, t[i])
		var v := azar.randf_range(.75, 1.2)
		mm.set_instance_color(i, Color(v, v * azar.randf_range(.92, 1.04), v * .95))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mundo.add_child(mi)


func _mata(hojas: int, largo: float, abre: float, raiz: Color, punta: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in hojas:
		var a := azar.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var l := Vector3(-d.z, 0, d.x) * .006
		var base := d * azar.randf() * .07
		var fin := largo * azar.randf_range(.55, 1.0)
		var o := azar.randf_range(.2, 1.0) * abre
		var p := [base, base + Vector3(0, fin * .6, 0) + d * o * fin * .3, base + Vector3(0, fin * .95, 0) + d * o * fin * .8]
		var w := [1.0, .7, .05]
		for i in 2:
			var v := [p[i] - l * w[i], p[i] + l * w[i], p[i + 1] + l * w[i + 1], p[i + 1] - l * w[i + 1]]
			var c := [raiz.lerp(punta, i * .5), raiz.lerp(punta, i * .5), raiz.lerp(punta, i * .5 + .5), raiz.lerp(punta, i * .5 + .5)]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_color(c[k])
				st.set_normal((Vector3.UP + d * .5).normalized())
				st.add_vertex(v[k])
	return st.commit()


func _piedra(semilla: int) -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 28
	s.rings = 16
	var a := s.get_mesh_arrays()
	var r := FastNoiseLite.new()
	r.seed = semilla
	r.frequency = .9
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var k := 1.0 + .55 * r.get_noise_3dv(p) + .2 * r.get_noise_3dv(p * 4)
		v[i] = Vector3(p.x * 1.2, p.y * .7, p.z) * k
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in idx:
		st.set_color(Color.WHITE)
		st.add_vertex(v[i])
	st.generate_normals()
	return st.commit()


func _cardon(en: Vector2, h: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("5c6e40")
	m.roughness = .9
	var costillas := func(puntos: Array, r: float) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lados := 48
		for i in puntos.size():
			var d: Vector3 = (puntos[mini(i + 1, puntos.size() - 1)] - puntos[maxi(i - 1, 0)]).normalized()
			var u := d.cross(Vector3.FORWARD).normalized()
			var w := d.cross(u)
			var rr: float = r * (1.0 if i < puntos.size() - 3 else [.85, .6, .1][i - puntos.size() + 3])
			for k in lados + 1:
				var a := TAU * k / lados
				var cr: float = rr * (1.0 + .11 * absf(sin(a * 8)))
				st.add_vertex(puntos[i] + (u * cos(a) + w * sin(a)) * cr)
		for i in puntos.size() - 1:
			for k in lados:
				var b := i * (lados + 1) + k
				for q in [b, b + lados + 1, b + 1, b + 1, b + lados + 1, b + lados + 2]:
					st.add_index(q)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mundo.add_child(mi)
	var o := Vector3(en.x, alto(en.x, en.y) - .1, en.y)
	var tronco := []
	for i in 12:
		tronco.append(o + Vector3(0, h * i / 11.0, 0))
	costillas.call(tronco, h * .055)
	for b in 2:
		var lado := 1.0 if b == 0 else -1.0
		var sale := o + Vector3(0, h * azar.randf_range(.35, .55), 0)
		var codo := sale + Vector3(lado * h * .16, h * .06, 0)
		var brazo := [sale, sale.lerp(codo, .6) + Vector3(0, -h * .01, 0), codo]
		for i in range(1, 7):
			brazo.append(codo + Vector3(lado * h * .02 * minf(i, 2), h * .05 * i * (1.0 - .2 * b), 0))
		costillas.call(brazo, h * .038)


func pieza(clave: String, armar: Callable, en: Vector2, giro: float) -> Node3D:
	if not hechos.has(clave):
		hechos[clave] = armar.call()
	var n: Node3D = hechos[clave].duplicate()
	mundo.add_child(n)
	n.position = Vector3(en.x, alto(en.x, en.y), en.y)
	n.rotation_degrees.y = giro
	return n


func _humo(en: Vector3, cuantos: int, radio: float) -> void:
	var tex: Texture2D = load("res://imagenes/terreno/humo.webp")
	for i in cuantos:
		var q := Sprite3D.new()
		q.texture = tex
		q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		q.shaded = false
		q.pixel_size = radio * azar.randf_range(1.0, 2.2) / tex.get_width()
		q.modulate = Color(.93, .88, .80, azar.randf_range(.10, .28))
		q.position = en + Vector3(azar.randf_range(-1, 1), azar.randf_range(-.2, .7), azar.randf_range(-1, 1)) * radio
		mundo.add_child(q)


func _sacar() -> void:
	var a := OS.get_cmdline_user_args()
	azar.seed = 5
	lomas.seed = 12
	lomas.frequency = .022
	mancha.seed = 3
	mancha.frequency = .07
	var vista := root
	vista.msaa_3d = Viewport.MSAA_4X
	mundo = Node3D.new()
	vista.add_child(mundo)
	var amb := _ambiente(a[3])
	var e := amb.environment
	e.sky_rotation = Vector3(0, deg_to_rad(150), 0)
	e.ambient_light_energy = .42
	e.adjustment_contrast = 1.16
	e.adjustment_saturation = 1.14
	e.ssao_radius = .5
	e.fog_enabled = true
	e.fog_light_color = Color("c9b7a8")
	e.fog_density = .0015
	e.fog_aerial_perspective = .3
	e.fog_sky_affect = .12
	e.fog_sun_scatter = .15
	amb.camera_attributes.dof_blur_far_distance = 45.0
	amb.camera_attributes.dof_blur_far_transition = 60.0
	amb.camera_attributes.dof_blur_amount = .04
	mundo.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-17, -68, 0)  # sol bajo, de costado
	sol.light_color = Color("ffc486")
	sol.light_energy = 3.3
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 110
	sol.light_angular_distance = 1.0
	mundo.add_child(sol)
	var borde := DirectionalLight3D.new()
	borde.rotation_degrees = Vector3(-30, 120, 0)
	borde.light_color = Color("9db8e6")
	borde.light_energy = .45
	mundo.add_child(borde)
	_terreno()

	var pasto := StandardMaterial3D.new()
	pasto.vertex_color_use_as_albedo = true
	pasto.cull_mode = BaseMaterial3D.CULL_DISABLED
	pasto.roughness = 1.0
	pasto.backlight_enabled = true
	pasto.backlight = Color(.35, .25, .08)
	var paja := _mata(46, .42, .9, Color("5d4c22"), Color("d8b974"))
	var corta := _mata(22, .16, 1.0, Color("4f4a22"), Color("a89a55"))
	_sembrar(corta, pasto, 22000, Rect2(-20, -30, 40, 44), .6, 1.3, -.12)
	_sembrar(paja, pasto, 1500, Rect2(-24, -40, 48, 56), .6, 1.25, .12)
	_sembrar(paja, pasto, 4000, Rect2(-45, -75, 90, 60), .8, 1.7, .05)
	var monte := _mata(260, .9, 1.3, Color("2f3418"), Color("7d8446"))
	_sembrar(monte, pasto, 260, Rect2(-50, -100, 100, 70), .7, 1.8, .15)

	var roca := StandardMaterial3D.new()
	roca.albedo_texture = load("res://imagenes/terreno/roca.webp")
	roca.normal_enabled = true
	roca.normal_texture = load("res://imagenes/terreno/roca-relieve.webp")
	roca.uv1_triplanar = true
	roca.uv1_scale = Vector3.ONE * .6
	roca.albedo_color = Color(1.0, .86, .72)
	roca.roughness = .95
	for i in 3:
		var p := _piedra(i + 4)
		_sembrar(p, roca, 350, Rect2(-22, -36, 44, 50), .02, .07, 0.0, .2)
		_sembrar(p, roca, 30, Rect2(-45, -90, 90, 75), .2, .8, 0.0, .25)
		_sembrar(p, roca, 3, Rect2(8 + i * 3, -12 - i * 6, 7, 6), .5, .9, 0.0, .25)
	for c: Array in [[-13, -17, 4.6], [-17, -26, 3.6], [12, -22, 5.2], [19, -34, 4.0], [-8, -44, 4.4], [26, -55, 5.0], [-30, -52, 4.8], [15, -60, 3.4]]:
		_cardon(Vector2(c[0], c[1]), c[2])

	# la tropa
	var suelto := func(v: String) -> Node3D: return _traer("%s/v_%s.glb" % [a[4], v], a[2])
	var tropa := func(v: String, en: Vector2, giro: float) -> Node3D:
		return pieza(v, suelto.bind(v), en + Vector2(azar.randf_range(-.08, .08), azar.randf_range(-.12, .12)), giro + azar.randf_range(-6, 6))
	var jinete := func(v: String, en: Vector2, giro: float) -> Node3D: return pieza("m" + v, montado.bind(a, v), en, giro)
	# línea patriota, que mira hacia la derecha y al fondo
	for i in 7:
		tropa.call("patriota", Vector2(-4.6 + i * .78, -.6 - i * .42), 138)
	for i in 6:
		tropa.call("miliciano" if i % 2 else "patriota", Vector2(-5.6 + i * .78, -1.7 - i * .42), 138)
	tropa.call("tambor", Vector2(-5.6, .3), 120)
	tropa.call("belgrano", Vector2(-2.6, 2.0), 105)
	jinete.call("jinete_patriota", Vector2(-8.6, -3.0), 125)
	jinete.call("jinete_patriota", Vector2(-7.4, -5.0), 132)
	jinete.call("jinete_miliciano", Vector2(-10.4, -6.4), 120)
	tropa.call("guemes", Vector2(-6.2, 1.6), 75)
	var canon := func() -> Node3D: return _traer(a[5], a[2])
	pieza("canon", canon, Vector2(2.6, .6), 142)
	tropa.call("artillero", Vector2(1.5, .9), 80)
	tropa.call("artillero", Vector2(3.6, -.4), 30)
	_humo(Vector3(4.6, 1.0, -1.9), 26, .9)
	# los realistas, del otro lado
	for f in 3:
		for i in 11:
			tropa.call("realista", Vector2(5.0 + i * .7 + f * .5, -20.0 + i * .34 - f * 1.3), -40)
	tropa.call("jefe_realista", Vector2(4.0, -19.0), -30)
	for i in 4:
		jinete.call("jinete_realista", Vector2(-4.0 - i * 1.7, -27.0 - i * .5), -10)
	_humo(Vector3(8.0, 1.3, -18.5), 30, 1.8)

	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	cam.far = 600
	for t: Array in [["campo_general", Vector3(-1.0, 3.6, 12.0), Vector3(-.6, 1.5, -7), 46.0], ["campo_cerca", Vector3(3.6, 1.55, 5.0), Vector3(-2.0, 1.25, -2.4), 42.0]]:
		cam.fov = t[3]
		cam.look_at_from_position(t[1], t[2])
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("%s/%s.png" % [a[1], t[0]])
	quit()
