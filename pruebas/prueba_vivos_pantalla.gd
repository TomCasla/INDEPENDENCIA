extends SceneTree
## Usa con clics de verdad lo que hay en el campo y saca fotos.
## xvfb-run godot --path . --script res://pruebas/prueba_vivos_pantalla.gd -- <carpeta> <pasto|tropilla|piedras|puente>
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Escenario := preload("res://scripts/escenario.gd")
var b: Node
var a: PackedStringArray


func foto(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [a[0], a[1], n])
	RenderingServer.render_loop_enabled = false


func clic(p: Vector2) -> void:
	for ap in [null, true, false]:
		var ev: InputEventMouse = InputEventMouseMotion.new() if ap == null else InputEventMouseButton.new()
		ev.position = p
		if ap != null:
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = ap
		root.push_input(ev)
		for i in 3: await process_frame


func _init() -> void:
	RenderingServer.render_loop_enabled = false
	a = OS.get_cmdline_user_args()
	var campo := {escenario = {"puente": "puente"}.get(a[1], "lomadas"), terreno = "lomas", espejo = false, hora = "tarde", clima = "sol"}
	for k in 400:
		campo.vivos = k
		Reglas.usar_campo(campo)
		var e := Reglas.new()
		e._sembrar(k, "sol")
		if e.vivos.any(func(v): return v.clase == a[1]):
			break
	var tropa: Array = ["G", "I", "F", "C"].map(func(x): return {tipo = x, hombres = 30, dones = ["bravo"], cintas = 3, sargento = "Cruz"})
	var ellos: Array = tropa.map(func(x): return {tipo = x.tipo, hombres = 30})
	ellos[0].trofeo = true
	Campania.pelea = {suelta = true, titulo = "Prueba", nivel = "normal", cansados = false, campo = campo, propias = tropa, rivales = ellos}
	b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child.call_deferred(b)
	await process_frame
	await process_frame
	var v: Dictionary = b.est.vivos.filter(func(x): return x.clase == a[1])[0]
	# Una propia al lado, y un rival donde va a pegar
	var u: Reglas.Ficha = b.est.fichas[1]
	var al := Vector2i(-1, -1)
	for y in range(Reglas.ALTO - 1, 0, -1):
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			if al.x < 0 and b.est.en(c) == null and not c in v.de and not c in v.va and Reglas.puede_pisar("I", c) and v.de.any(func(d): return Reglas.pegadas(c, d)):
				al = c
	u.pos = al
	var va: Array = b.est._pega(v, al)
	b.est.fichas[5].pos = va[-1]
	b.est.fichas[6].pos = va[0]
	for f in b.est.fichas:
		b.regs[f.id].position = Escenario.centro(f.pos)
		b.regs[f.id].apoyar()
	b.velocidad = 4.0
	b._empezar_batalla()
	for i in 20: await process_frame
	await clic(b.cam.unproject_position(Escenario.centro(u.pos)))
	await foto("1-elegida")
	var bot: Button = b.ui._f.usar
	print("botón: ", bot.visible, " ", bot.text)
	if not bot.visible:
		quit(1)
		return
	await clic(bot.get_global_rect().get_center())
	for i in 60: await process_frame
	await foto("2-viene")
	print("estado: ", v.estado, " atacó: ", u.ataco)
	# Le vuelve a tocar
	b.partida += 0
	b.est.medio_turno += 1
	b._turno_jugador()
	for i in int(a[2]) if a.size() > 2 else 22: await process_frame
	await foto("3-pasa")
	for i in 400:
		await process_frame
		if b.fase == "jugador" and not b.ocupado: break
	print("ahora: ", v.estado, " quedan ", b.est.fichas.map(func(f): return "%s%d" % [f.tipo, f.hombres]))
	b.ui.avisar("")
	for i in 60: await process_frame
	await foto("4-despues")
	quit()
