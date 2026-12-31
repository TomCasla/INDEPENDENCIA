extends SceneTree
## Recorre «Tu tropa» con clics: elegir, ascender, sumar, dividir, juntar, pasar, armar una unidad y los topes.
## godot --path . --script res://pruebas/prueba_tropa.gd -- <carpeta>
const Campania := preload("res://scripts/campania.gd")
const Tropa := preload("res://scripts/tropa.gd")
var dir := ""


func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	RenderingServer.render_loop_enabled = false  # solo se dibuja lo que se guarda; va con --fixed-fps 60


func mouse(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p; m.global_position = p
	Input.parse_input_event(m)
	await process_frame
	await process_frame


func clic(p: Vector2) -> void:
	await mouse(p)
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = ap
		Input.parse_input_event(e)
		await process_frame
	await create_timer(.25).timeout


## Toca un botón de la pantalla por su nombre.
func toca(n: String) -> void:
	var l := root.find_children(n, "Button", true, false).filter(func(x): return x.is_visible_in_tree() and not x.is_queued_for_deletion())
	if l.is_empty():
		push_error("No está " + n)
		return
	await clic(root.get_final_transform() * l[-1].get_global_rect().get_center())


func ver(bien: bool, que: String) -> void:
	if not bien: push_error("FALLA: %s: %s, %d pesos" % [que, Campania.e.ejercito, Campania.e.plata])


func _init() -> void:
	RenderingServer.render_loop_enabled = false
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	Campania.ARCHIVO = "user://prueba-tropa.sav"
	Campania.nueva("normal")
	Campania.novedad = {}
	var e := Campania.e
	e.red.ofrecida = true; e.jefe = "Güemes"; e.grado = 3; e.ataque = 99999; e.plata = 900; e.lugar = "salta"
	e.ejercito = [{tipo = "G", hombres = 40, cat = 1, exp = 3.0}, {tipo = "I", hombres = 20, cat = 0, exp = 3.5}, {tipo = "I", hombres = 20, cat = 2, exp = 9.0}, {tipo = "F", hombres = 15, cat = 1, exp = 5.0},
		{tipo = "F", hombres = 10, cat = 1, exp = 8.5}, {tipo = "C", hombres = 25, cat = 3, exp = 17.0}, {tipo = "A", hombres = 15, cat = 1, exp = 3.0}, {tipo = "I", hombres = 10, cat = 0, exp = 0.0}]
	Campania.Leales.repartir(e)
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	while current_scene == null: await process_frame
	await create_timer(.5).timeout
	var l: Array = e.ejercito
	current_scene._ver_tropa()
	await create_timer(.3).timeout
	await toca("Ficha1")
	await foto("1-ocho")
	await toca("Ascender")
	ver(l[1].cat == 1 and e.plata == 880, "ascender")
	await toca("Nivel1")
	await toca("Mas5")
	ver(l[1].hombres == 25 and e.plata == 855, "sumar 5 enlistados")
	await toca("Ficha2")
	await toca("Nivel0")
	await toca("Mas1")
	ver(l[2].hombres == 21 and l[2].cat == 2 and e.plata == 852, "sumar un miliciano a los profesionales")
	await foto("2-profesionales")
	await toca("Dividir")
	ver(l.size() == 8, "con 8 no se divide")
	await toca("Ficha7")
	await toca("Pasar1")
	ver(l[7].hombres == 9 and l[1].hombres == 26, "pasar uno")
	await toca("Juntar")
	ver(l.size() == 7 and l[1].hombres == 35, "juntar")
	await foto("3-siete")
	await toca("Ficha1")
	await toca("Dividir")
	ver(l.size() == 8 and l[1].hombres == 18 and l[2].hombres == 17, "dividir")
	await toca("Juntar")
	await toca("Nueva")
	await toca("Nivel2")
	await toca("TipoF")
	await foto("4-nueva")
	await toca("Formar")
	ver(l.size() == 8 and l[7].tipo == "F" and l[7].hombres == 5 and l[7].cat == 2 and e.plata == 732, "armar fusileros profesionales")
	await foto("5-armada")
	await toca("Ficha0")
	await toca("Mas1")
	ver(l[0].hombres == 41, "sumar a la escolta")
	e.habilidades = ["arenga", "sequito"]
	current_scene.ui.cerrar_cartel()
	e.grado = 0; e.jefe = ""; e.lugar = "jujuy"; e.plata = 20
	e.ejercito = [{tipo = "G", hombres = 10, cat = 1, exp = 3.0}, {tipo = "I", hombres = 10, cat = 0, exp = 0.0}, {tipo = "F", hombres = 10, cat = 0, exp = 1.0}]
	Campania.Leales.repartir(e)
	current_scene.actualizar()
	current_scene._ver_tropa()
	await create_timer(.3).timeout
	await foto("6-al-empezar")
	await toca("Nueva")
	await foto("7-al-empezar-nueva")
	ver(root.find_children("TipoC", "Button", true, false).is_empty(), "sin general no hay caballería")
	print("Tropa: listo")
	quit()
