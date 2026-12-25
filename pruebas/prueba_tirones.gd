extends SceneTree
## Mide cuánto tarda el cuadro más lento en el primer disparo y en el segundo, con fusiles y con cañón.
## godot --path . --windowed --resolution 480x270 --script res://pruebas/prueba_tirones.gd [-- sin]   ("sin" saltea la preparación, para comparar)
var b


func medir(que: String, hacer: Callable) -> void:
	hacer.call()
	var peor := 0.0
	var antes := Time.get_ticks_usec()
	for i in 14:
		await process_frame
		var ya := Time.get_ticks_usec()
		peor = maxf(peor, (ya - antes) / 1000.0)
		antes = ya
	print("%-22s cuadro más lento: %4d ms" % [que, peor])


func _init() -> void:
	load("res://scripts/campania.gd").pelea = {}
	b = load("res://escenas/batalla.tscn").instantiate()
	if "sin" in OS.get_cmdline_user_args():
		b.set_meta("sin_preparar", true)
	root.add_child.call_deferred(b)
	for i in 3: await process_frame
	b.ui.cerrar_cartel()
	b._ubicar("normal")
	b.esc.limpiar_marcas()
	for i in 20: await process_frame
	var de := Vector3(0, .6, 2)
	await medir("sin tirar", func(): pass)
	for v in ["primer", "segundo"]:
		await medir(v + " tiro de fusil", func(): b.regs.values()[2].disparar(); b.fx.fusil(de, Vector3.FORWARD))
		for i in 10: await process_frame
		await medir(v + " cañonazo", func(): b.fx.canon(de, Vector3.FORWARD); b.fx.bala(de, Vector3(0, 0, -2), .05))
		for i in 10: await process_frame
	quit()
