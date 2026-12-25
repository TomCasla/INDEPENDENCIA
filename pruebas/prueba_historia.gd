extends "res://pruebas/prueba_mapa.gd"
## Pasa la historia del comienzo con clics, con los tres finales de la batalla del valle.
## godot --path . --script res://pruebas/prueba_historia.gd -- <carpeta> [gana|pierde|retirada]
const Historia := preload("res://scripts/historia.gd")


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	await super(nombre)
	RenderingServer.render_loop_enabled = false


func _init() -> void:
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	Campania.ARCHIVO = "user://historia-%s.sav" % "-".join(args.slice(1))
	RenderingServer.render_loop_enabled = false  # solo dibuja para las fotos
	for como: String in args.slice(1) if args.size() > 1 else ["gana", "pierde", "retirada"]:
		Campania.preparar_prologo("normal")
		change_scene_to_file.call_deferred("res://escenas/batalla.tscn")
		await escena("Batalla")
		var b := current_scene
		if como == "gana":
			for i in 3:
				await foto("h-%d" % (i + 1))
				await boton("Siguiente")
			await foto("h-4-decision")
			# Esc y volver no repite la historia
			b._pausar()
			await boton("Volver")
		else:
			await boton("Siguiente")
			await boton("Anterior")
			await boton("Saltear la historia")
		await boton("A la batalla")
		if b.fase != "ubicar": push_error("no arrancó la batalla")
		await boton("Empezar la batalla")
		b.velocidad = 8.0
		b._final(como)
		while not b.ui.hay_cartel(): await process_frame
		await create_timer(.4).timeout
		await foto("h-5-" + como)
		await boton("Seguir la historia")
		await escena("Campania")
		await foto("h-6-" + como)
		if not root.find_children("*", "RichTextLabel", true, false).any(func(t): return Historia.JUICIO[como].substr(0, 40) in t.text): push_error("no cuenta el final " + como)
		await boton("Siguiente")
		if como == "gana": await foto("h-7")
		await boton("Siguiente")
		if como == "gana": await foto("h-8")
		await boton("Cómo se juega")
		await boton("Volver")
		await boton("Empezar")
		if current_scene.ui.hay_cartel() or Campania.hombres() != 30 or Campania.e.plata != 20: push_error("no arrancó con 30 hombres y 20 pesos")
	print("Historia: listo")
	quit()
