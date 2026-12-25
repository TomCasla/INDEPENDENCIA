extends SceneTree
## Saca una foto de cada ciudad, atacando y defendiendo.
## godot --path . --script res://pruebas/prueba_ciudades.gd -- <carpeta> [ciudad] [clima]
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var horas := ["mañana", "mediodía", "tarde"]
	var n := 0
	for c: String in [args[1]] if args.size() > 1 else Reglas.CIUDADES.keys():
		for d in 2:
			var propias := [{tipo = "G", hombres = 24}, {tipo = "I", hombres = 40}, {tipo = "F", hombres = 30}, {tipo = "C", hombres = 25}, {tipo = "A", hombres = 12}, {tipo = "F", hombres = 30}]
			if d == 0: propias.append_array([{tipo = "I", hombres = 40}, {tipo = "F", hombres = 40}, {tipo = "I", hombres = 40}, {tipo = "A", hombres = 10}])
			Campania.pelea = {
				clase = "asalto" if d else "defensa", titulo = ("Asalto: " if d else "Defensa: ") + c, nivel = "normal", cansados = false, aguante = 0 if d else 15,
				campo = {ciudad = c, defiende = d, barricadas = 3 - d, plus = 1, espejo = false, hora = horas[n % 3], clima = args[2] if args.size() > 2 else "sol"},
				propias = propias, indices = range(6), rivales = Campania.fichas_rivales("ejercito", 170),
			}
			n += 1
			var b: Node = load("res://escenas/batalla.tscn").instantiate()
			root.add_child.call_deferred(b)
			for i in 4: await process_frame
			b.esc.limpiar_marcas()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/ciudad-%s-%s.png" % [args[0], c, "asalto" if d else "defensa"])
			b.queue_free()
			await process_frame
	print("Ciudades: listo")
	quit()
