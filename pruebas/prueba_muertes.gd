extends SceneTree
## Una fila de regimientos que cae entera, para mirar de cerca las muertes sobre el terreno: -- <archivo.png> [terreno] [escenario]
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	seed(4)
	var campo: Dictionary = (Reglas.campos(a[1] if a.size() > 1 else "lomas", "enorme") + Reglas.campos(a[1] if a.size() > 1 else "lomas", "mediano")).filter(func(c): return c.get("escenario", "") == (a[2] if a.size() > 2 else "lomadas"))[0]
	campo.espejo = false
	campo.hora = "mediodía"
	var tropa := ["I", "C", "F", "G", "A", "I"].map(func(x): return {tipo = x, hombres = Reglas.TIPOS[x].hombres})
	Campania.pelea = {clase = "dispersos", titulo = "Vista", nivel = "normal", cansados = false, campo = campo, propias = tropa, rivales = tropa}
	var b: Node = load("res://escenas/batalla.tscn").instantiate()
	root.add_child.call_deferred(b)
	for i in 3: await process_frame
	b.esc.limpiar_marcas()
	b.ui.raiz.visible = false
	b.distancia = 6.0
	b.pivote = Vector3(0, 0, 3.6)
	b.asentar_camara()
	for f in b.est.fichas:
		if f.bando == 0:
			f.pos.y = 8 if f.pos.x % 2 else 9
			b.regs[f.id].position = b.Escenario.centro(f.pos)
			b.regs[f.id].apoyar()
			b.regs[f.id].quedan(ceili(f.inicial * .4), b.campo, ["tiro", "choque", "canon"][f.id % 3])
	RenderingServer.render_loop_enabled = false  # nada de esto se mira
	await create_timer(3.2).timeout
	b.fx.canon(b.Escenario.centro(Vector2i(7, 8)) + Vector3(0, .4, -.6), Vector3(0, 0, -1))
	b.fx.impacto(b.Escenario.centro(Vector2i(4, 7)))
	await create_timer(.45).timeout
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
