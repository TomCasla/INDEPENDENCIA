extends SceneTree
## Recorre con clics de verdad el cuaderno, el fogón, los carteles que preguntan, el recorrido por el mapa y el cierre con la copla.
## xvfb-run godot --path . --fixed-fps 60 --script res://pruebas/prueba_cuaderno.gd -- <carpeta>
const C := preload("res://scripts/campania.gd")
const L := preload("res://scripts/leales.gd")
const Cuaderno := preload("res://scripts/cuaderno.gd")
var a: PackedStringArray
var m: Node
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func foto(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	RenderingServer.render_loop_enabled = false


func clic(p: Vector2) -> void:
	for ap in [null, true, false]:
		var ev: InputEventMouse = InputEventMouseMotion.new() if ap == null else InputEventMouseButton.new()
		ev.position = p
		if ap != null:
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = ap
		root.push_input(ev)
		for i in 3: await process_frame
	for i in 8: await process_frame


## Toca el botón que empieza con ese texto o se llama así.
func toca(t: String) -> bool:
	for b: Button in m.ui.raiz.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.begins_with(t) or b.name == t) and not b.disabled:
			await clic(b.get_global_rect().get_center())
			return true
	ok(false, "no está el botón «%s»" % t)
	return false


func _init() -> void:
	RenderingServer.render_loop_enabled = false
	a = OS.get_cmdline_user_args()
	load("res://scripts/opciones.gd").valores.escenas = false
	C.ARCHIVO = "user://cuaderno.sav"
	C.nueva("normal", "Paz"); C.novedad = {}
	var e := C.e
	e.jefe = "Güemes"; e.grado = 2; e.lugar = "humahuaca"; e.plata = 900; e.dia = 80
	e.contrato = {jefe = "Güemes", victorias = 1, vence = 140}
	for x in [["I", 40], ["F", 40], ["C", 30]]:
		e.ejercito.append({tipo = x[0], hombres = x[1], cat = 1, exp = 3.0})
	L.repartir(e)
	e.red.activa = true; e.red.ofrecida = true
	C.Red.poner(e, "yavi")
	for id in ["mariano", "mulas", "nietos"]:
		C.Promesas.prometer(e, id)
	e.cumplidas.append({id = "recluta", dia = 70, bien = true})
	for i in 5: C.Red._avisar(e, "yavi", e.red.gente.yavi, false)
	e.noticias.clear(); e.red.gente.yavi.bien = 2; e.red.gente.yavi.mal = 1
	for x in [["Salta", 20], ["Jujuy", 41], ["Yavi", 63]]:
		e.ejercito[1].bandera.cintas.append({lugar = x[0], dia = x[1]})
	e.ejercito[1].bandera.ventaja = "golpe"
	e.ejercito[3].bandera.cintas.append({lugar = "Jujuy", dia = 41})
	e.perdidas.append({cintas = [{lugar = "Salta", dia = 20}], ventaja = "", tipo = "F", lugar = "jujuy", dia = 50})
	C.Jefes.anotar(e, "Olañeta", true, "C", "Humahuaca"); C.Jefes.anotar(e, "Valdés", false, "I", "Yavi")
	var k := 0
	for x in [["primera", "jujuy", "gana"], ["batalla", "salta", "gana"], ["perdio_jefe", "yavi", "pierde"], ["defensa", "humahuaca", "gana"], ["cubre", "humahuaca", "gana"]]:
		e.dia = 20 + k * 12; k += 1
		C.Copla.anotar(e, x[0], x[1], {l = C.LUGARES[x[1]].nombre, s = "Funes", j = "Valdés"})
		e.hechos.append({dia = e.dia, lugar = x[1], como = x[2], titulo = "Batalla cerca de %s" % C.LUGARES[x[1]].nombre})
	e.dia = 80
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	while current_scene == null or current_scene.name != "Campania": await process_frame
	m = current_scene
	for i in 60: await process_frame
	await foto("mapa")
	await toca("Cuaderno")
	for h: Array in Cuaderno.HOJAS:
		await toca(h[1])
		await foto("hoja-" + h[0])
		if h[0] == "red":
			await toca("Poner_padcaya")
			ok(e.red.gente.has("padcaya"), "puso una informante")
	await toca("Guardar la copla")
	for i in 20: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6: await process_frame
	RenderingServer.render_loop_enabled = false
	print("imagen: ", m.aviso.text)
	await toca("Recorrer")
	for i in 100: await process_frame
	await foto("recorrido")
	for i in 8: await clic(Vector2(600, 300))
	ok(m.ui.hay_cartel() and m.ui.raiz.visible, "vuelve al cuaderno")
	await toca("Listo")
	# Tu tropa
	m._ver_tropa()
	for i in 10: await process_frame
	await foto("tropa")
	await toca("Listo")
	# El fogón
	m._descansar()
	for i in 20: await process_frame
	while not m.ui.raiz.find_child("Sargento*", true, false):
		if not m.ui.hay_cartel(): break
		await toca("Seguir")
	await foto("fogon")
	var s: Button = m.ui.raiz.find_child("Sargento*", true, false)
	await clic(s.get_global_rect().get_center())
	await foto("sargento")
	await toca("Buenas noches")
	ok(e.ejercito.any(func(f): return f.sargento.conf == 1), "le tiene confianza")
	while m.ui.hay_cartel(): await toca("Seguir")
	# Un cartel que pregunta
	var j := e.ejercito[1].sargento as Dictionary
	C.noticia("Cayó %s" % j.nombre, "Prueba", "derrota", [["Sacarlo como sea", "caido", {id = j.id, nombre = j.nombre, salva = 4, lugar = "jujuy", cubre = false}], ["Dejar que cubra la retirada", "caido", {id = j.id, nombre = j.nombre, salva = 4, lugar = "jujuy", cubre = true}]])
	m._al_dia()
	for i in 10: await process_frame
	await foto("cayo")
	await toca("Dejar que cubra")
	ok(e.caidos == [j.nombre], "cubre la retirada")
	# Una charla escrita, con una promesa
	var ch: Dictionary = load("res://scripts/charlas.gd").CAMINO[0]
	var listo := []
	(func(): listo.append(await m.charla_escrita(ch))).call()
	for i in 10: await process_frame
	await foto("charla")
	await toca("Van a tener uniforme")
	await toca("Seguir viaje")
	ok(listo == [{elegida = 0}], "la charla devuelve lo elegido: %s" % [listo])
	# La batalla contra un jefe que se acuerda
	m._evento({clase = "ejercito", k = 1.0, hombres = 200, avistado = true, jefe = "Olañeta", bandera = 0})
	for i in 10: await process_frame
	await foto("jefe")
	m.ui.cerrar_cartel()
	# El cierre
	e.cerrado = 80
	load("res://scripts/capitulos.gd")._copla(m.ui, {seguir = func(): pass, menu = func(): pass, nueva = func(): pass, guardar = func(): pass, recorrer = func(v): m._recorrer_campania(v), imagen = m._guardar_copla})
	for i in 10: await process_frame
	await foto("cierre")
	await toca("Siguiente"); await toca("Siguiente")
	await foto("final")
	print("CUADERNO: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	quit(fallas)
