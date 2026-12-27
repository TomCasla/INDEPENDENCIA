extends SceneTree
## Saca las imágenes de las páginas de Cómo jugar (imagenes/ayuda/). Correrla si cambia mucho el mapa o las ciudades.
## godot --path . --resolution 1600x900 --script res://herramientas/sacar_paginas.gd
const Campania := preload("res://scripts/campania.gd")


func foto(nombre: String, r: Rect2i) -> void:
	await create_timer(.6).timeout
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image().get_region(r)
	i.resize(1200, 550, Image.INTERPOLATE_LANCZOS)
	i.save_webp("res://imagenes/ayuda/%s.webp" % nombre, true, .85)


func escena(n: String) -> Node:
	while current_scene == null or current_scene.name != n: await process_frame
	await create_timer(.8).timeout
	return current_scene


func recargar() -> Node:
	reload_current_scene()
	await create_timer(.3).timeout
	return await escena("Campania")


func partida(lugar: String) -> Dictionary:
	Campania.nueva("normal")
	var e := Campania.e
	e.jefe = "Güemes"; e.grado = 2; e.lugar = lugar; e.ataque = 99999; e.plata = 640
	e.contrato = {jefe = "Güemes", victorias = 1, vence = 96}
	e.ejercito = [{tipo = "G", hombres = 30, cat = 1, exp = 3.0}, {tipo = "I", hombres = 45, cat = 1, exp = 3.0}, {tipo = "F", hombres = 40, cat = 1, exp = 3.0}, {tipo = "C", hombres = 35, cat = 1, exp = 3.0}, {tipo = "A", hombres = 15, cat = 1, exp = 3.0}, {tipo = "I", hombres = 45, cat = 1, exp = 3.0}]
	return e


func _init() -> void:
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	Campania.ARCHIVO = "user://paginas.sav"
	DirAccess.make_dir_recursive_absolute("res://imagenes/ayuda")
	Campania.nueva("normal")
	Campania.novedad = {}
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	var m := await escena("Campania")
	var medio := Rect2i(160, 156, 1280, 587)  # de cerca, para que se lean los carteles
	await foto("mapa", Rect2i(0, 0, 1600, 733))
	m._ver_tropa()
	await foto("tropa", Rect2i(60, 110, 1480, 678))
	Campania.e.lugar = "salta"
	Campania.e.nombre = "Pérez"  # sin nombre, primero lo pregunta
	Campania.e.ejercito[1].hombres = 40
	m = await recargar()
	m._presentarse()
	await foto("contrato", medio)
	partida("humahuaca")
	Campania.e.experiencia = 450
	Campania.e.habilidades = ["arenga", "sequito", "voz"]
	m = await recargar()
	m._ver_general()
	await foto("general", Rect2i(80, 100, 1440, 660))  # el árbol
	Campania.salir_expedicion("territorio")
	m = await recargar()
	Campania.viaje.evento = {clase = "patrulla", k = 1.0, hombres = 95}
	m._evento(Campania.viaje.evento)
	await foto("expedicion", medio)
	var e := partida("tilcara")
	e.sitio = {lugar = "humahuaca", hombres = 160, vence = 9}
	m = await recargar()
	m._ver_defensas()
	await foto("sitio", medio)
	Campania.pelea = {suelta = true, titulo = "Asalto a Tupiza", nivel = "normal", cansados = false, aguante = 0,
		campo = {ciudad = "quebrada", defiende = 1, barricadas = 2, plus = 1, espejo = false, hora = "mañana"},
		propias = [{tipo = "G", hombres = 30}, {tipo = "F", hombres = 40}, {tipo = "I", hombres = 45}, {tipo = "I", hombres = 45}, {tipo = "A", hombres = 15}, {tipo = "C", hombres = 35}],
		rivales = [{tipo = "G", hombres = 24}, {tipo = "I", hombres = 40}, {tipo = "I", hombres = 40}, {tipo = "F", hombres = 30}, {tipo = "F", hombres = 30}]}
	change_scene_to_file("res://escenas/batalla.tscn")
	var b := await escena("Batalla")
	b.ui.raiz.visible = false
	b.esc.limpiar_marcas()
	b.distancia = 15.5
	b.asentar_camara()
	b.pivote.z = -.5
	await foto("ciudad", Rect2i(0, 110, 1600, 733))
	quit()
