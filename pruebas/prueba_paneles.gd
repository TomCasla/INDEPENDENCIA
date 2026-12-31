extends SceneTree
## Mide que el panel de cada lugar entre en la pantalla en el peor caso: dos partidas en los caminos, con y sin contrato, sitiado y sin jefe.
## godot --path . --script res://pruebas/prueba_paneles.gd [-- carpeta]
const Campania := preload("res://scripts/campania.gd")
func _init() -> void:
	RenderingServer.render_loop_enabled = false
	load("res://scripts/opciones.gd").valores.escenas = false
	Campania.ARCHIVO = "user://paneles.sav"
	Campania.nueva("normal"); Campania.novedad = {}
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	while current_scene == null or current_scene.name != "Campania": await process_frame
	for i in 5: await process_frame
	var m := current_scene
	var mal := 0
	for k: String in Campania.LUGARES:
		for caso in ["contrato", "sin contrato", "sitio", "sin jefe"]:
			Campania.nueva("normal")
			var e := Campania.e
			e.lugar = k; e.experiencia = 150; e.peleas = 2
			e.ciudades[k].bando = 0
			if caso != "sin jefe":
				e.red.ofrecida = true; e.jefe = "Güemes"; e.grado = 2
			if caso == "contrato": e.contrato = {jefe = "Güemes", victorias = 1, vence = 96}
			if caso == "sitio": e.sitio = {lugar = k, hombres = 160, vence = 9}
			var p: Dictionary = {}
			for x in e.partidas: p = x
			e.partidas = []
			for s in Campania.salidas(k):
				if e.partidas.size() < 2:
					var q := p.duplicate(true); q.camino = s[0]; e.partidas.append(q)
			m.actualizar()
			for i in 12: await process_frame
			var r: Rect2 = m._panel.get_global_rect()
			if r.end.y > m.ui.raiz.size.y - 8:
				mal += 1
				print("SE SALE ", k, " / ", caso, ": ", r.end.y, " de ", m.ui.raiz.size.y)
			if k in ["jujuy", "humahuaca"] and caso == "contrato" and OS.get_cmdline_user_args():
				RenderingServer.render_loop_enabled = true
				for i in 3: await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/panel-%s.png" % k)
				RenderingServer.render_loop_enabled = false
	print("PANELES que se salen: ", mal)
	quit(int(mal > 0))
