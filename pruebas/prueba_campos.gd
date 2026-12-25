extends SceneTree
## Saca una foto de cada campo de la campaña.
## godot --path . --script res://pruebas/prueba_campos.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")


func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var horas := ["mañana", "mediodía", "tarde"]
	var n := 0
	for t: String in Reglas.ESCARAMUZAS:
		for k in Reglas.ESCARAMUZAS[t].size() + Reglas.BATALLAS[t].size():
			var grande: bool = k >= Reglas.ESCARAMUZAS[t].size()
			var c: int = k - Reglas.ESCARAMUZAS[t].size() if grande else k
			Campania.pelea = {
				clase = "bandidos" if c % 2 else "dispersos", titulo = "Escaramuza", nivel = "normal", cansados = false,
				campo = {terreno = t, cual = c, grande = grande, espejo = false, hora = horas[n % 3]},
				propias = [{tipo = "G", hombres = 10}, {tipo = "I", hombres = 15}, {tipo = "F", hombres = 10}],
				rivales = [{tipo = "I", hombres = 8}, {tipo = "F", hombres = 7}],
			}
			n += 1
			var b: Node = load("res://escenas/batalla.tscn").instantiate()
			root.add_child.call_deferred(b)
			for i in 4: await process_frame
			b.esc.limpiar_marcas()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/campo-%s%s-%d.png" % [dir, t, "-grande" if grande else "", c])
			b.queue_free()
			await process_frame
	print("Campos: listo")
	quit()
