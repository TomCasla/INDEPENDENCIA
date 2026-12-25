extends SceneTree
## Saca una foto de cada campo de la campaña.
## godot --path . --script res://pruebas/prueba_campos.gd -- <carpeta> [medida o escenario]
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const TROPA := ["G", "I", "F", "C", "A", "I", "F"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var horas := ["mañana", "mediodía", "tarde"]
	var n := 0
	for t: String in Reglas.ESCARAMUZAS:
		for m: String in Reglas.MEDIDAS:
			for campo: Dictionary in Reglas.campos(t, m):
				var nombre: String = "%s-%s-%s" % [campo.get("escenario", m), t, campo.get("cual", "")]
				n += 1
				if args.size() > 1 and not args[1] in [m, campo.get("escenario", "")]:
					continue
				campo.espejo = false
				campo.hora = horas[n % 3]
				var tropa: Array = TROPA.slice(0, {"chico": 3, "mediano": 4, "grande": 6, "enorme": 7}[m]).map(func(x): return {tipo = x, hombres = Reglas.TIPOS[x].hombres})
				Campania.pelea = {
					clase = "bandidos" if m == "chico" and n % 2 else "dispersos", titulo = "Escaramuza" if m == "chico" else "Batalla", nivel = "normal", cansados = false,
					campo = campo, propias = tropa, rivales = tropa,
				}
				var b: Node = load("res://escenas/batalla.tscn").instantiate()
				root.add_child.call_deferred(b)
				for i in 4: await process_frame
				b.esc.limpiar_marcas()
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/campo-%s.png" % [args[0], nombre.trim_suffix("-")])
				b.queue_free()
				await process_frame
	print("Campos: listo")
	quit()
