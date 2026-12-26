extends SceneTree
## Filma de cerca, con la cámara siguiendo a la tropa: -- <carpeta> <escena> [cada cuántos cuadros guarda uno] [tamaño: 1 es 960x540]
## Escenas: marcha, canon, choque, caballos, tiro, general. Va con --fixed-fps, que marca los cuadros por segundo.
const Escenario := preload("res://scripts/escenario.gd")
var b
var cam: Camera3D
var i := 0
var listo := false
var sigue: Node3D  # a quién sigue la cámara
var desde := Vector3(1.6, .9, 1.6)
var hacia := Vector3(0, .3, 0)
var _en := Vector3.ZERO


func _init() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	var cada := int(a[2]) if a.size() > 2 else 1
	RenderingServer.render_loop_enabled = false  # necesita --fixed-fps; sacarlo si el juego suma partículas de la placa
	b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child(b)
	for k in 5: await process_frame
	b._ubicar("normal")
	b.ui.cerrar_cartel()
	b.fase = "prueba"
	b.ui.raiz.visible = false
	while b._por_armar: await process_frame
	var u := {}
	for f in b.est.fichas:
		if not u.has(f.tipo + str(f.bando)): u[f.tipo + str(f.bando)] = f
		b.regs[f.id].visible = false
		b.regs[f.id].process_mode = Node.PROCESS_MODE_DISABLED
		if b.etqs.has(f.id): b.etqs[f.id].visible = false
	b._de_cerca = true
	b._detallar(get_nodes_in_group("cuerpos"))
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(960, 540) * (float(a[3]) if a.size() > 3 else 1.0)
	cam = Camera3D.new()
	cam.fov = 38
	root.add_child(cam)
	b.esc.limpiar_marcas()
	actuar(a[1], u)
	_en = sigue.position
	var n := 0
	while not listo:
		var dibuja := n % cada == 0
		RenderingServer.render_loop_enabled = dibuja
		cam.make_current()
		b._de_cerca = true
		if is_instance_valid(sigue): _en = _en.lerp(sigue.position, .12)
		cam.look_at_from_position(_en + desde, _en + hacia)
		if dibuja:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s-%04d.jpg" % [a[0], a[1], i], .92)
			i += 1
		else:
			await process_frame
		n += 1
	quit()


func poner(f, c: Vector2i, mira: int):
	f.pos = c; f.mira = mira
	var r = b.regs[f.id]
	r.position = Escenario.centro(c)
	r.rotation.y = r.angulo(mira)
	r.visible = true
	r.process_mode = Node.PROCESS_MODE_INHERIT
	r._flecha.visible = false
	r.apoyar()
	return r


func espera(s: float) -> void:
	await create_timer(s).timeout


func actuar(que: String, u: Dictionary) -> void:
	match que:
		"marcha":
			sigue = poner(u.I0, Vector2i(3, 9), 1)
			desde = Vector3(1.5, .7, 1.9)
			hacia = Vector3(.1, .45, 0)
			await espera(.6)
			var camino: Array[Vector2i] = [Vector2i(4, 9), Vector2i(5, 8), Vector2i(6, 8)]
			await b.regs[u.I0.id].marchar(camino, u.I0.pos)
			await espera(.6)
			await b.regs[u.I0.id].formar("columna")
			await espera(.4)
		"canon":
			sigue = poner(u.A0, Vector2i(5, 7), 0)
			desde = Vector3(1.55, .8, -.9)
			var camino: Array[Vector2i] = [Vector2i(5, 6)]
			await b.regs[u.A0.id].marchar(camino, u.A0.pos)
			await espera(.4)
			b.regs[u.A0.id].pose("apunta")
			await espera(1.2)
			b.regs[u.A0.id].disparar()
			b.fx.canon(sigue.position + Vector3(0, .42, -.6), Vector3(0, 0, -1))
			await espera(5.4)
		"choque":
			sigue = poner(u.I0, Vector2i(5, 6), 0); poner(u.I1, Vector2i(5, 5), 2)
			desde = Vector3(2.0, .7, -.6)
			hacia = Vector3(0, .25, -.5)
			u.I1.hombres = 22
			await b._atacar(u.I0, u.I1, true)
			await espera(.6)
		"tiro":
			sigue = poner(u.I0, Vector2i(5, 6), 0)
			if u.has("F1"): poner(u.F1, Vector2i(5, 3), 2)
			desde = Vector3(1.6, .75, -1.5)
			hacia = Vector3(0, .42, 0)
			var r = b.regs[u.I0.id]
			await espera(.4)
			r.pose("apunta")
			await espera(.8)
			r.disparar()
			await espera(5.0)
		"caballos":
			sigue = poner(u.C0, Vector2i(2, 9), 1)
			desde = Vector3(1.5, .7, 1.9)
			hacia = Vector3(.1, .4, 0)
			var camino: Array[Vector2i] = [Vector2i(3, 9), Vector2i(4, 9), Vector2i(5, 8), Vector2i(6, 8)]
			await b.regs[u.C0.id].marchar(camino, u.C0.pos)
			await espera(1.0)
		"general":
			sigue = poner(u.G0, Vector2i(4, 9), 1)
			desde = Vector3(1.7, .7, 1.2)
			hacia = Vector3(0, .5, 0)
			await espera(.8)
			var camino: Array[Vector2i] = [Vector2i(5, 9), Vector2i(6, 9)]
			await b.regs[u.G0.id].marchar(camino, u.G0.pos)
			b.regs[u.G0.id].pose("festejo")
			b.regs[u.G0.id].alzar()
			await espera(2.2)
	listo = true
