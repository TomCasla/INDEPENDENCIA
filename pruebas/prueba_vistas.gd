extends SceneTree
## Fotos de un campo desde distintas distancias, sin carteles.
## godot --path . --script res://pruebas/prueba_vistas.gd -- <carpeta> <terreno> <escenario o medida> [hora] [clima]
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
## Nombre: distancia, inclinación que suma, giro y pivote
const VISTAS := {"juego": [0, 0, 0, null], "cerca": [6.0, 0, .5, Vector3(0, 0, 1.5)], "horizonte": [9.0, -16, 0, Vector3(0, 0, 0)], "costado": [15.0, -8, 1.6, Vector3(0, 0, 0)]}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for campo: Dictionary in Reglas.campos(a[1], {"chico": "chico", "grande": "grande"}.get(a[2], "")) if a[2] in ["chico", "grande"] else Reglas.campos(a[1], "mediano") + Reglas.campos(a[1], "enorme"):
		if not a[2] in ["chico", "grande", campo.get("escenario", "")]:
			continue
		campo.espejo = false
		campo.hora = a[3] if a.size() > 3 else "mañana"
		campo.clima = a[4] if a.size() > 4 else "sol"
		var tropa: Array = ["G", "I", "F", "C", "A", "I", "F"].slice(0, 3 if a[2] == "chico" else 7).map(func(x): return {tipo = x, hombres = Reglas.TIPOS[x].hombres})
		Campania.pelea = {clase = "dispersos", titulo = "Vista", nivel = "normal", cansados = false, campo = campo, propias = tropa, rivales = tropa}
		var t := Time.get_ticks_msec()
		var b: Node = load("res://escenas/batalla.tscn").instantiate()
		root.add_child.call_deferred(b)
		await process_frame
		await process_frame
		print("Se armó en %d ms" % (Time.get_ticks_msec() - t))
		b.esc.limpiar_marcas()
		b.ui.raiz.visible = false
		var lejos: float = b.distancia
		var pivote: Vector3 = b.pivote
		for v: String in VISTAS:
			var x: Array = VISTAS[v]
			b.distancia = x[0] if x[0] else lejos
			b.inclinar = x[1]
			b.giro = x[2]
			b.pivote = x[3] if x[3] != null else pivote
			b.asentar_camara()
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s-%s-%s.png" % [a[0], a[1], a[2], v])
		b.queue_free()
		break
	quit()
