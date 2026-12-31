extends SceneTree
## Abre un minijuego solo, lo juega un jugador automático y saca fotos.
## godot --path . --fixed-fps 60 --script res://pruebas/prueba_minijuegos.gd -- <minijuego> <carpeta> [cada segundos] [nivel] [ajustes 0,1] [practica] [segundos máximos]
const Menu := preload("res://minijuegos/menu.gd")
var j: Node
var t := 0.0
var fotos := 0
var a: PackedStringArray


func _init() -> void:
	a = OS.get_cmdline_user_args()
	var m := Menu.new()
	root.add_child.call_deferred(m)
	for i in 4: await process_frame
	if a[0] == "menu":
		await foto("menu")
		quit()
		return
	var antes := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false
	m.abrir(a[0])
	j = m.juego
	while j.panel == null: await process_frame
	for i in 40: await process_frame
	print("armado en ", Time.get_ticks_msec() - antes, " ms")
	if a.size() > 4 and a[4] != "":
		var l := a[4].split(",")
		for i in l.size(): j.elegido[j.titulo + j.ajustes[i].id] = int(l[i])
	j.nivel = int(a[3]) if a.size() > 3 else 1
	await foto("inicio")
	j.largar(a.size() > 5 and a[5] == "1")
	if a.size() > 7:
		await _muchas(int(a[7]))
		return
	var cada := float(a[2]) if a.size() > 2 else 4.0
	var tope := float(a[6]) if a.size() > 6 else 100.0
	var bot: Object = load("res://pruebas/bots_minijuegos.gd").new()
	var toca := .4
	while t < tope and not (j.panel and not j.jugando and t > 1):
		await process_frame
		var d := 1 / 60.0
		t += d
		if j.jugando: bot.call(a[0], j, d)
		if t >= toca and cada > 0:
			toca += cada
			await foto("%02d" % fotos)
	await foto("final")
	print("fin a los %.1f s" % t)
	quit()


func foto(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s-%s.jpg" % [a[1], a[0], n], .9)
	RenderingServer.render_loop_enabled = false
	fotos += 1


## Juega muchas partidas seguidas, sin fotos, y cuenta cuántas gana y cuánto duran.
func _muchas(n: int) -> void:
	var gana := 0
	var dura := 0.0
	for i in n:
		if i: j.largar(false)
		var bot: Object = load("res://pruebas/bots_minijuegos.gd").new()
		while not (j.panel and not j.jugando) or j.reloj < 1:
			await process_frame
			if j.jugando: bot.call(a[0], j, 1 / 60.0)
			if j.reloj > 400: break
		gana += int(j.gano_)
		dura += j.reloj
	print("%s nivel %s ajustes %s: gana %d de %d, %.0f s cada una" % [a[0], a[3], a[4], gana, n, dura / n])
	quit()
