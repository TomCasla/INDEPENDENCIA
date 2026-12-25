extends SceneTree
## Filma de cerca las animaciones, cuadro por cuadro: -- <carpeta> <tiro|choque> [distancia]
const Escenario := preload("res://scripts/escenario.gd")
var b
var i := 0
var listo := false


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	b = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(b)
	for k in 5: await process_frame
	b._ubicar("normal")
	b.ui.cerrar_cartel()
	b.fase = "prueba"
	b.ui.raiz.visible = false
	b.distancia = float(a[2]) if a.size() > 2 else 5.0
	b.pivote = Vector3(0, 0, .2)
	while b._por_armar: await process_frame
	var u := {}
	for f in b.est.fichas:
		if not u.has(f.tipo + str(f.bando)): u[f.tipo + str(f.bando)] = f
		b.regs[f.id].visible = false
	RenderingServer.render_loop_enabled = true
	actuar(a[1], u)
	while not listo:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s-%03d.jpg" % [a[0], a[1], i], .9)
		i += 1
	quit()


func poner(f, c: Vector2i, mira: int) -> void:
	f.pos = c; f.mira = mira
	var r = b.regs[f.id]
	r.position = Escenario.centro(c)
	r.rotation.y = r.angulo(mira)
	r.visible = true
	r.apoyar()


func actuar(que: String, u: Dictionary) -> void:
	if que == "tiro":
		poner(u.F0, Vector2i(5, 7), 0); poner(u.F1, Vector2i(6, 4), 2); poner(u.A0, Vector2i(7, 6), 0)
		var camino: Array[Vector2i] = [Vector2i(5, 6)]
		await b.regs[u.F0.id].marchar(camino, u.F0.pos)
		u.F0.pos = camino[0]
		await b._atacar(u.F0, u.F1, false)
		await b._atacar(u.A0, u.F1, false)
	else:
		poner(u.C0, Vector2i(4, 7), 0); poner(u.I0, Vector2i(6, 6), 0); poner(u.I1, Vector2i(5, 5), 2)
		u.I1.hombres = 22
		await b._atacar(u.I0, u.I1, true)
		var camino: Array[Vector2i] = [Vector2i(5, 6)]
		await b.regs[u.C0.id].marchar(camino, u.C0.pos)
		u.C0.pos = camino[0]
		u.I1.hombres = 9
		await b._atacar(u.C0, u.I1, true)
	await create_timer(.5).timeout
	listo = true
