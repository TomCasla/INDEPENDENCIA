extends SceneTree
## Mide los cuadros por segundo en una batalla grande, de lejos y de cerca. Solo sirve con placa de video de verdad.
## godot --path . --resolution 1920x1080 --script res://pruebas/prueba_cuadros.gd
const C := preload("res://scripts/campania.gd")


func _init() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("Placa: ", RenderingServer.get_video_adapter_name(), ", motor: ", RenderingServer.get_current_rendering_method())
	var u := [{tipo = "G", hombres = 24}, {tipo = "I", hombres = 45}, {tipo = "I", hombres = 45}, {tipo = "F", hombres = 40}, {tipo = "F", hombres = 40}, {tipo = "C", hombres = 35}, {tipo = "A", hombres = 15}]
	for x: Array in [["lomas", ""], ["capital", "capital"], ["valle", "valle"]]:
		var campo := {terreno = x[0], medida = "grande", cual = 0, espejo = false, hora = "tarde"}
		if x[1]: campo.merge({ciudad = x[1], barricadas = 1, defiende = 1, plus = 0}, true)
		C.pelea = {suelta = true, titulo = "", nivel = "normal", cansados = false, aguante = 0, campo = campo, propias = u.duplicate(true), rivales = u.duplicate(true)}
		change_scene_to_file("res://escenas/batalla.tscn")
		await process_frame
		while current_scene == null or current_scene.name != "Batalla": await process_frame
		var b := current_scene
		await create_timer(2.0).timeout
		while b._por_armar: await process_frame
		b.ui.cerrar_cartel()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		for d: float in [15.0, 7.0]:
			b.distancia = d
			b.asentar_camara()
			await create_timer(1.0).timeout
			var desde := Time.get_ticks_usec()
			var peor := 0
			var antes := desde
			var n := 0
			while Time.get_ticks_usec() - desde < 5000000:
				await process_frame
				var ya := Time.get_ticks_usec()
				peor = maxi(peor, ya - antes)
				antes = ya
				n += 1
			print("%s, cámara a %d: %.0f cuadros por segundo, el peor tardó %.0f ms" % [x[0], d, n / 5.0, peor / 1000.0])
	quit()
