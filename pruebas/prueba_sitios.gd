extends SceneTree
## Recorre con clics los sitios, las defensas y las conquistas, y juega un asalto de cada lado.
## godot --path . --script res://pruebas/prueba_sitios.gd -- <carpeta> [mapa|asalto|defensa]
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const Escenario := preload("res://scripts/escenario.gd")
var dir := ""


func foto(nombre: String) -> void:
	var antes := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, nombre])
	RenderingServer.render_loop_enabled = antes


func clic(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p; m.global_position = p
	Input.parse_input_event(m)
	await process_frame
	await process_frame
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = ap
		Input.parse_input_event(e)
		await process_frame
	await create_timer(.2).timeout


func buscar(t: String) -> Button:
	var hay: Button = null
	for x: Button in root.find_children("*", "Button", true, false):
		if x.text.begins_with(t) and x.is_visible_in_tree() and not x.is_queued_for_deletion() and (hay == null or x.text == t):
			hay = x
	return hay


func boton(t: String) -> void:
	await create_timer(.2).timeout
	var espera := 0
	while buscar(t) == null and espera < 300:
		espera += 1
		await process_frame
	var b := buscar(t)
	if b == null or b.disabled:
		push_error("No está el botón %s. Hay: %s" % [t, root.find_children("*", "Button", true, false).filter(func(x): return x.is_visible_in_tree()).map(func(x): return x.text)])
		await foto("falla")
		quit(1)
		await create_timer(9).timeout
	await clic(root.get_final_transform() * b.get_global_rect().get_center())


func revisar(cond: bool, que: String) -> void:
	if not cond: push_error("FALLA: " + que)


func escena(n: String) -> void:
	while current_scene == null or current_scene.name != n: await process_frame
	await create_timer(.4).timeout


func partida(lugar: String) -> Dictionary:
	Campania.nueva("normal")
	var e := Campania.e
	e.jefe = "Güemes"; e.grado = 2; e.lugar = lugar; e.ataque = 99999; e.plata = 2000; e.partidas = []
	e.contrato = {jefe = "Güemes", victorias = 0, vence = 999}
	e.ejercito = [{tipo = "G", hombres = 30}, {tipo = "I", hombres = 45, cat = 1, exp = 3.0}, {tipo = "F", hombres = 40, cat = 1, exp = 3.0}, {tipo = "C", hombres = 35, cat = 1, exp = 3.0}, {tipo = "A", hombres = 15, cat = 1, exp = 3.0}, {tipo = "I", hombres = 45, cat = 1, exp = 3.0}]
	return e


func _init() -> void:
	load("res://scripts/opciones.gd").valores.escenas = false  # las recorre prueba_cinematicas
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	var que := args[1] if args.size() > 1 else ""
	Campania.ARCHIVO = "user://prueba-sitios-%s.sav" % que
	partida("tilcara")
	change_scene_to_file.call_deferred("res://escenas/campania.tscn")
	await escena("Campania")
	root.msaa_3d = Viewport.MSAA_DISABLED
	if que in ["", "mapa"]: await mapa()
	if que in ["", "defensa"]: await defensa()
	if que in ["", "asalto"]: await asalto()
	print("Sitios %s: listo" % que)
	quit()


func recargar() -> void:
	reload_current_scene()
	await create_timer(.6).timeout
	current_scene.velocidad = 6.0


## Llega el aviso, se socorre entrando de noche, y desde una expedición se vuelve a una ciudad sitiada.
func mapa() -> void:
	var e := Campania.e
	await recargar()
	e.ataque = 1
	await boton("Defensas")
	await foto("s-1-defensas")
	await boton("Barricadas")
	await boton("10 milicianos")
	revisar(e.ciudades.tilcara.barricada == 1 and e.ciudades.tilcara.guarnicion == 70, "compró defensas")
	await boton("Listo")
	e.sin_descanso = 4
	current_scene.actualizar()
	await boton("Descansar")
	await foto("s-2-aviso")
	revisar(not e.sitio.is_empty(), "sitio")
	e.sitio.lugar = "humahuaca"
	await boton("Seguir")
	await foto("s-3-mapa-sitiada")
	await clic(root.get_final_transform() * current_scene.a_pantalla(current_scene._lugar("humahuaca")))
	await foto("s-4-socorrer")
	Campania.dado.seed = 12
	await boton("Salir")
	while not current_scene.ui.hay_cartel(): await process_frame
	while not "sitiada" in str(Campania.viaje.get("evento", {}).get("clase", "")) and Campania.viaje.get("evento", {}).get("clase", "") != "sitio":
		await current_scene._seguir()
		await process_frame
	await foto("s-5-ante-el-cerco")
	current_scene.ui.cerrar_cartel()
	current_scene._evento(Campania.viaje.evento)
	await boton("Entrar de noche")
	revisar(e.lugar == "humahuaca" and not current_scene.viajando, "entró")
	await create_timer(.4).timeout
	await foto("s-6-adentro")
	await boton("Salir a romper")
	await boton("Quedarse")
	await boton("Esperar el asalto")
	await foto("s-7-asalto")
	revisar(Campania.asalto_hoy() or Campania.viaje.evento.clase == "defensa", "asalto")
	# Se carga la partida justo ese día
	Campania.e = {}
	Campania.cargar()
	e = Campania.e
	await recargar()
	await foto("s-8-recargada")
	revisar(buscar("A las") != null, "al cargar, el asalto sigue ahí")
	# Una pelea en el camino a la ciudad sitiada termina frente al cerco
	e = partida("tilcara")
	e.sitio = {lugar = "humahuaca", hombres = 160, vence = 9}
	Campania.salir(Campania.caminos_de("tilcara").filter(func(x): return x[1] == "humahuaca")[0][0])
	Campania.viaje.evento = {clase = "bandidos", k = .5, hombres = 15}
	Campania.preparar_pelea()
	Campania.cerrar_pelea("gana", Campania.pelea.propias.map(func(f): return {pie = f.hombres, huidos = 0, caidos = 0}))
	await recargar()
	await foto("s-8b-camino")
	await boton("Seguir")
	await boton("Retirarse")
	await create_timer(1.0).timeout
	revisar(e.lugar == "tilcara" and not current_scene.viajando and Campania.viaje.is_empty(), "del cerco a " + e.lugar)
	# De expedición mientras sitian la ciudad, y después cae
	e = partida("humahuaca")
	Campania.salir_expedicion("territorio")
	e.sitio = {lugar = "humahuaca", hombres = 160, vence = 9}
	e.noticias = [{clase = "sitio", lugar = "humahuaca"}]
	await recargar()
	await boton("Seguir")
	await foto("s-9-expedicion")
	await boton("Volver a Humahuaca")
	await boton("Retirarse")
	await create_timer(1.0).timeout
	revisar(e.lugar == "tilcara" and not current_scene.viajando, "retirada a " + e.lugar)
	Campania._cae("humahuaca", 120)
	await recargar()
	await foto("s-10-cayo")
	await boton("Seguir")
	await foto("s-11-realista")
	# Conquista: marcha, espías, sitio y rendición
	e = partida("suipacha")
	for k in ["yavi", "suipacha"]: e.ciudades[k].bando = 0
	Campania.dado.seed = 3
	await recargar()
	await boton("Conquistar Tupiza")
	await foto("s-12-conquista")
	await boton("Marchar")
	while not current_scene.ui.hay_cartel(): await process_frame
	await foto("s-13-marcha")
	if not e.expedicion.llego:
		current_scene.ui.cerrar_cartel()
		current_scene._seguir()
		await boton("Seguir la marcha")
		while not e.expedicion.llego: await process_frame
	await boton("Mandar espías")
	await foto("s-14-puertas")
	await recargar()
	Campania.dado.seed = 5
	await boton("Sitiar")
	if Campania.viaje.evento:
		await foto("s-15-socorro")
		e.expedicion.erase("socorro")
		current_scene.ui.cerrar_cartel()
		current_scene._preguntar()
		await create_timer(.3).timeout
	e.expedicion.sitiando = 10
	e.ciudades.tupiza.guarnicion = 60
	Campania.dado.seed = 1
	current_scene._frente("prueba")
	await foto("s-16-sitio")
	for s in 20:
		Campania.dado.seed = s
		if Campania.dado.randf() < .5:
			Campania.dado.seed = s
			break
	await boton("Pedir la rendición")
	await foto("s-17-rendicion")
	await boton("Seguir")
	await create_timer(.6).timeout
	await foto("s-18-tupiza")
	revisar(e.lugar == "tupiza" and Campania.propia("tupiza"), "Tupiza patriota")
	Campania._tomar("potosi")
	current_scene._al_dia()
	await foto("s-19-potosi")
	await boton("Seguir")
	current_scene._ayuda(func(): pass)
	await foto("s-20-ayuda")
	await boton("Volver")
	e.perdida = true
	current_scene._al_dia()
	await foto("s-21-perdida")


func defensa() -> void:
	var e := partida("humahuaca")
	e.ciudades.humahuaca.barricada = 3
	e.ciudades.humahuaca.canon = 1
	e.ciudades.humahuaca.guarnicion = 120
	e.sitio = {lugar = "humahuaca", hombres = 170, vence = 1}
	await recargar()
	await boton("Esperar el asalto")
	await boton("A las barricadas")
	await jugar("d")
	revisar(e.sitio.is_empty(), "se resolvió el sitio")
	await foto("d-9-novedad")


func asalto() -> void:
	var e := partida("suipacha")
	for k in ["yavi", "suipacha"]: e.ciudades[k].bando = 0
	Campania.salir_conquista(20)  # a Tupiza
	Campania.plantarse()
	e.ciudades.tupiza.barricada = 2
	await recargar()
	await boton("Asaltar")
	await jugar("a")
	await foto("a-9-novedad")
	print("Tupiza: ", e.ciudades.tupiza, " en ", e.lugar)


## Juega la batalla con los clics que elegiría la computadora y vuelve al mapa.
func jugar(letra: String) -> void:
	await escena("Batalla")
	var b := current_scene
	b.azar.seed = 7
	b.velocidad = 10.0
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	b.opciones.avisar = false
	await foto(letra + "-1-ubicar")
	await boton("Empezar la batalla")
	var q := RandomNumberGenerator.new()
	q.seed = 5
	var rotas := 0
	while b.fase != "fin":
		while b.fase == "rival": await process_frame
		if b.fase == "fin": break
		if b._ronda() in [2, 4]:
			b._elegir(b.est.fichas.filter(func(f): return f.bando == 0 and f.tipo == ("A" if b._ronda() == 2 else "I"))[0] if b.est.fichas.any(func(f): return f.bando == 0 and f.tipo == ("A" if b._ronda() == 2 else "I")) else null)
			await foto("%s-ronda-%d" % [letra, b._ronda()])
			b._elegir(null)
		for u in Rival.orden(b.est, 0, q):
			if b.fase != "jugador" or not b.est.fichas.has(u): continue
			var d: Dictionary = Rival.decidir(b.est, u, Rival.PLANES.avanzar, q)
			b._elegir(u)
			if d.romper.x >= 0:
				if d.hasta != u.pos: await b._clic(d.hasta)
				if b.elegida == null: b._elegir(u)
				var antes := Reglas.terreno(d.romper)
				await b._clic(d.romper)
				revisar(u.ataco, "no rompió %s en %s desde %s" % [antes, d.romper, u.pos])
				rotas += 1
				if rotas == 1: await foto(letra + "-rompe")
				continue
			if d.hasta != u.pos:
				await b._clic(d.hasta)
				revisar(u.pos == d.hasta or b.fase != "jugador", "no llegó a %s" % d.hasta)
			if d.blanco and b.fase == "jugador":
				if b.elegida != u: b._elegir(u)
				await b._clic(d.blanco.pos)
		if b.fase == "jugador": b._terminar_turno()
		await process_frame
	await foto(letra + "-7-fin")
	print("%s: ronda %d, quedan %d contra %d, rotas %d" % [letra, b._ronda(), b.est.hombres_de(0), b.est.hombres_de(1), rotas])
	while not b.ui.hay_cartel(): await process_frame
	await create_timer(.4).timeout
	await foto(letra + "-8-resumen")
	RenderingServer.render_loop_enabled = true
	await boton("Seguir")
	await escena("Campania")
