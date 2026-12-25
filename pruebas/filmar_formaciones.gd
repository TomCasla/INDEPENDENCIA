extends SceneTree
## Muestra de cerca una formación, para usar con --write-movie: -- <linea|cuadro|columna>
const Escenario := preload("res://scripts/escenario.gd")
var b
var u := {}
var rotulo: Label
var pie: Label
var velo: ColorRect


func _init() -> void:
	b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child(b)
	for k in 3: await process_frame
	b._ubicar("normal")
	b.ui.cerrar_cartel()
	b.fase = "prueba"
	b.ui.raiz.visible = false
	b.son.volumen("Musica", 0)
	while b._por_armar: b._por_armar.pop_front().call()
	for f in b.est.fichas:
		if not u.has(f.tipo + str(f.bando)): u[f.tipo + str(f.bando)] = b.regs[f.id]
		b.regs[f.id].visible = false
	for id in b.etqs: b.etqs[id].visible = false
	_carteles()
	b.esc.limpiar_marcas()
	await call(OS.get_cmdline_user_args()[0])
	quit()


func _carteles() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	root.add_child(capa)
	velo = ColorRect.new()
	velo.color = Color.BLACK
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(velo)
	rotulo = _texto(capa, 64, "res://fuentes/titulos.woff2", 40)
	pie = _texto(capa, 34, "res://fuentes/texto.woff2", 118)


func _texto(capa: Node, tam: int, fuente: String, y: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", load(fuente))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_outline_color", Color("1d1a1c"))
	l.add_theme_constant_override("outline_size", 12)
	l.position = Vector2(60, y)
	capa.add_child(l)
	return l


func seg(s: float) -> void:
	await create_timer(s).timeout


func poner(r, c: Vector2i, mira: int) -> void:
	r.position = Escenario.centro(c)
	r.rotation.y = r.angulo(mira)
	r.visible = true
	r.apoyar()


func abrir(titulo: String, que: String, donde: Vector3, lejos: float, giro: float) -> void:
	rotulo.text = titulo; pie.text = que
	b.pivote = donde; b.distancia = lejos; b.giro = giro
	await create_tween().tween_property(velo, "modulate:a", 0.0, .5).finished


func cerrar() -> void:
	await create_tween().tween_property(velo, "modulate:a", 1.0, .4).finished
	for k in u: u[k].visible = false


func camara(giro: float, lejos: float, tiempo: float) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(b, "giro", giro, tiempo)
	t.tween_property(b, "distancia", lejos, tiempo)


func linea() -> void:
	var f = u.F0; var i = u.I1
	poner(f, Vector2i(5, 8), 0); poner(i, Vector2i(5, 5), 2)
	await abrir("Línea", "Más fuego: +2 al tiro", f.position + Vector3(0, .2, -.5), 4.0, 2.55)
	await seg(.4)
	await f.formar("linea")
	await seg(.4)
	camara(2.1, 3.5, 3.5)
	for vez in 2:
		f.pose("apunta")
		await seg(.9)
		f.disparar()
		b.son.tocar("fusiles")
		# El humo corre con la descarga
		for k in 6:
			b._humear(f.position + Vector3(.42 - k * .165, .4, -.55).rotated(Vector3.UP, f.rotation.y + PI), 6, Color("f2efe8"), .26)
			if k == 3: b.son.tocar("fusiles")
			if k == 4: i.quedan(i.mostrados - 8, b.campo)
			await seg(.18)
		await seg(1.8 if vez == 0 else 1.2)
	await cerrar()


func cuadro() -> void:
	var i = u.I0; var c = u.C1
	poner(i, Vector2i(5, 8), 0); poner(c, Vector2i(5, 5), 2)
	await abrir("Cuadro", "Frena a la caballería: +4 de defensa, sin costado ni espalda", i.position + Vector3(0, .2, -.3), 4.2, -.5)
	await seg(.3)
	await i.formar("cuadro")
	await seg(.5)
	camara(-1.1, 3.9, 2.6)
	c.pose("marcha")
	await c.ir(i.position + Vector3(0, 0, -.95), 1.5)
	await i.encarar(c.position)
	i.pose("pelea")
	b.son.tocar("choque")
	b._humear(c.position + Vector3(0, .1, .3), 10, Color("b89a70"), .3)
	c.pose("encabrita", .25)
	await seg(.7)
	c.quedan(12, b.campo)
	await seg(.7)
	c.pose("encabrita", .2)
	b.son.tocar("choque")
	await seg(1.2)
	i.pose("quieto")
	c.pose("marcha")
	await c._girar_a(PI, .35)
	await c.ir(i.position + Vector3(.3, 0, -3.6), 1.7)
	await cerrar()


func columna() -> void:
	var i = u.I0; var e = u.F1
	poner(i, Vector2i(5, 9), 0); poner(e, Vector2i(5, 6), 2)
	await abrir("Columna", "Más empuje: +2 al cargar", i.position + Vector3(0, .2, -.4), 4.2, .7)
	await seg(.3)
	await i.formar("columna")
	await seg(.5)
	i.pose("marcha")
	camara(1.35, 3.8, 3.5)
	create_tween().tween_property(b, "pivote:z", b.pivote.z - 1.3, 3.0)
	await i.ir(i.position + Vector3(0, 0, -1.3), 2.6)
	i.pose("carga")
	await i.ir(e.position + Vector3(0, 0, .62), .75)
	i.pose("pelea"); e.pose("pelea")
	b.son.tocar("choque")
	b._humear(e.position + Vector3(0, .1, .3), 10, Color("b89a70"), .3)
	await seg(.8)
	e.quedan(5, b.campo)
	await seg(.7)
	for id in b.etqs.keys():
		if b.regs[id] == e: b.etqs.erase(id)
	u.erase("F1")
	e.huir(b.campo)
	i.pose("festejo")
	await seg(1.8)
	await cerrar()
