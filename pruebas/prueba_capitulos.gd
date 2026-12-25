extends "res://pruebas/prueba_mapa.gd"
## Los capítulos: cuándo se cierra el primero y, con carpeta, la pantalla, el cierre y el guardado con clics.
## godot --headless --path . --script res://pruebas/prueba_capitulos.gd
## godot --path . --script res://pruebas/prueba_capitulos.gd -- <carpeta>


func ok(cond: bool, que: String) -> void:
	if not cond: push_error("FALLA: " + que)


func partida(jefe: String) -> Dictionary:
	Campania.nueva("normal")
	var e := Campania.e
	e.jefe = jefe; e.grado = 3; e.lugar = "tupiza"; e.ataque = 99999; e.dia = 200; e.victorias = 14; e.derrotas = 2
	e.contrato = {jefe = jefe, victorias = 0, vence = 9999}
	e.ejercito = [{tipo = "G", hombres = 20}, {tipo = "I", hombres = 60}, {tipo = "F", hombres = 40}, {tipo = "C", hombres = 25}]
	return e


func cierres(e: Dictionary) -> int:
	return e.noticias.filter(func(n): return n.clase == "capitulo").size()


func cuentas() -> void:
	var e := partida("Güemes")
	Campania._tomar("tupiza"); Campania._tomar("tarija")
	ok(cierres(e) == 0 and not e.cerrado, "Tarija no cierra")
	Campania._cae("tupiza", 100); Campania._tomar("potosi")
	ok(cierres(e) == 0, "tienen que ser las dos a la vez")
	Campania._tomar("tupiza")
	ok(cierres(e) == 1 and e.cerrado == 200, "cierra con las dos")
	Campania._cae("potosi", 100); Campania._tomar("potosi")
	ok(cierres(e) == 1, "se cuenta una sola vez")
	# Partidas de antes de los capítulos, con y sin las ciudades
	for con in [true, false]:
		e = partida("Belgrano")
		if con:
			for k in ["tupiza", "potosi"]: e.ciudades[k].bando = 0
		e.erase("cerrado")
		Campania.guardar()
		ok(Campania.cargar() and cierres(Campania.e) == int(con) and Campania.e.cerrado == (200 if con else 0), "partida anterior")
	ok(not "cumplido" in Campania.resumen(0), "resumen sin cumplir")


func dice(t: String) -> bool:
	return root.find_children("*", "RichTextLabel", true, false).any(func(x): return x.is_visible_in_tree() and not x.is_queued_for_deletion() and t in x.get_parsed_text())


func _init() -> void:
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	Campania.ARCHIVO = "user://prueba-capitulos.sav"
	for n in 4: DirAccess.remove_absolute(ProjectSettings.globalize_path(Campania.archivo(n)))
	cuentas()
	var args := OS.get_cmdline_user_args()
	if args:
		dir = args[0]
		await pantalla()
	print("Capítulos: listo")
	quit()


func pantalla() -> void:
	for n in 4: DirAccess.remove_absolute(ProjectSettings.globalize_path(Campania.archivo(n)))
	change_scene_to_file.call_deferred("res://escenas/menu.tscn")
	await escena("Menu")
	await boton("Campaña")
	await boton("Nueva campaña")
	await foto("k-1-capitulos")
	ok(buscar("Próximamente").disabled, "el 2 no se juega")
	for i in 3:
		var b: Array = root.find_children("*", "Button", true, false).filter(func(x): return x.text == "De qué trata" and not x.is_queued_for_deletion())
		await clic(root.get_final_transform() * b[i].get_global_rect().get_center())
		await foto("k-2-%d" % (i + 1))
		while buscar("Siguiente"):
			await boton("Siguiente")
			await foto("k-2-%d-%d" % [i + 1, 2 if buscar("Siguiente") or i else 3])
		await boton("Volver")
		await create_timer(.2).timeout
	await boton("Jugar")
	ok(buscar("Normal") != null, "Jugar pide la dificultad")
	await boton("Volver")
	await boton("Volver")
	ok(buscar("Nueva campaña") != null, "vuelve al cartel de la campaña")
	for jefe in ["Güemes", "Belgrano"]:
		var e := partida(jefe)
		Campania._tomar("tupiza")
		change_scene_to_file.call_deferred("res://escenas/campania.tscn")
		await escena("Campania")
		ok(dice("falta tomar Potosí"), "dice qué falta")
		var m := current_scene
		if jefe == "Güemes":
			m._ver_capitulo()
			await create_timer(.3).timeout
			await foto("k-3-objetivo")
			await boton("Los tres capítulos")
			ok(buscar("Jugar") == null, "desde el mapa solo se leen")
			await boton("Volver")
			await boton("Volver")
		Campania._tomar("potosi")
		m._al_dia()
		await create_timer(.3).timeout
		await boton("Seguir")
		await foto("k-4-cierre-" + jefe)
		ok(dice(jefe), "nombra a " + jefe)
		await boton("Siguiente")
		await foto("k-5-carta-" + jefe)
		await boton("Siguiente")
		await foto("k-6-final")
		ok(buscar("Capítulo 2").disabled, "próximamente")
		await boton("Guardar partida")
		await boton("Volver")
		await boton("Guardar partida")
		await boton("2. " if jefe == "Güemes" else "3. ")
		await foto("k-7-guardada")
		ok("capítulo 1 cumplido" in Campania.resumen(2), "guardada")
		if jefe == "Güemes":
			await boton("Seguir en el norte")
			ok(not m.ui.hay_cartel() and dice("cumplido"), "sigue en el norte")
			await foto("k-8-mapa")
			m._ver_capitulo()
			await boton("Ver el final")
			ok(m.ui.hay_cartel(), "se puede volver a ver")
		else:
			await boton("Empezar otra campaña")
			await escena("Menu")
			ok(buscar("Jugar") != null, "abre los capítulos")
	await boton("Volver")
	await boton("Cargar partida")
	await foto("k-9-cargar")
	await boton("2. ")
	await escena("Campania")
	ok(not current_scene.ui.hay_cartel() and Campania.e.cerrado == 200 and Campania.hombres() == 145, "retoma la partida")
