extends SceneTree
## Reglas de las formaciones y cuánto las usa el rival: --headless ... -- [batallas]
## Con dibujo: -- pantalla <carpeta> las prueba con clics.
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const Escenario := preload("res://scripts/escenario.gd")
var fallas := 0
var b
var dir := ""


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "pantalla":
		dir = args[1]
		await pantalla()
	else:
		reglas()
		medir(int(args[0]) if args else 12)
	print("Formaciones: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	quit(1 if fallas else 0)


## Al entrar al bosque se deshace la formación: el panel no la tiene que contar. Y un cuadro puede salir a cargar.
func entrando_al_bosque() -> void:
	var antes := Reglas.MAPA
	var con_bosque := antes.duplicate()
	con_bosque[5] = "B".repeat(Reglas.ANCHO)
	Reglas.MAPA = con_bosque
	var e := Reglas.new()
	var i := e.agregar("I", 0, Vector2i(5, 6))
	var r := e.agregar("I", 1, Vector2i(5, 4))
	i.forma = "columna"
	var con := e.prevision(i, r, true, Vector2i(5, 5))
	ok(i.forma == "columna", "mirar no deshace la formación")
	i.forma = ""
	ok(con.puntos == e.prevision(i, r, true, Vector2i(5, 5)).puntos, "en el bosque no cuenta la columna")
	Reglas.MAPA = antes
	r.pos = Vector2i(5, 8); i.pos = Vector2i(5, 6)
	r.forma = "cuadro"
	ok(e.peligros(i, Vector2i(5, 7)).has(r) and r.forma == "cuadro" and r.movidos == 0, "el cuadro puede salir y cargar")


func reglas() -> void:
	Reglas.usar_valle()
	var e := Reglas.new()
	var i := e.agregar("I", 0, Vector2i(5, 9))
	var f := e.agregar("F", 0, Vector2i(1, 9))
	var c := e.agregar("C", 1, Vector2i(5, 1))
	ok(not e.puede_formar(i, "linea") and not e.puede_formar(f, "columna") and not e.puede_formar(c, "cuadro"), "quién puede formar qué")
	# Columna: formar cuesta un movimiento y queda uno
	e.formar(i, "columna")
	ok(e.alcanzables(i).values().all(func(x): return x[0] <= 2) and e.alcanzables(i).has(Vector2i(5, 8)) and not e.alcanzables(i).has(Vector2i(5, 7)), "tras formar queda un movimiento")
	e.empezar_turno(0)
	ok(i.forma == "columna" and e.alcanzables(i).has(Vector2i(5, 7)), "sigue en columna y con sus dos movimientos")
	# Línea
	ok(e.alcanzables(f).has(Vector2i(1, 7)), "los fusileros andan dos")
	e.formar(f, "linea")
	ok(e.alcanzables(f).has(Vector2i(1, 8)) and not e.alcanzables(f).has(Vector2i(1, 7)), "tras formar línea queda uno")
	e.empezar_turno(0)
	ok(e.alcanzables(f).has(Vector2i(1, 8)) and not e.alcanzables(f).has(Vector2i(1, 7)), "en línea anda uno por turno")
	entrando_al_bosque()
	# Cuadro
	e.formar(i, "cuadro")
	ok(e.alcanzables(i).size() == 1, "el cuadro no se mueve")
	ok(e.copia().fichas[0].forma == "cuadro" and e.copia().fichas[0].cambios == 1, "la copia recuerda la formación")
	c.pos = Vector2i(5, 10)
	i.mira = 0; i.movidos = 1
	ok(Reglas.lado(i, c.pos) == "frente" and e.contesta(c, i, true), "sin espalda")
	ok(e.ataque_posible(i, c, i.pos, 0) == "" and e.puede_formar(i, ""), "no carga, pero puede salir")
	var con := e.bajas(c, i, true)
	i.forma = ""
	var sin := e.bajas(c, i, true)
	i.mira = 2
	var frente := e.bajas(c, i, true)
	print("  caballería a infantería: cuadro %.1f/%.1f, de frente %.1f/%.1f, por la espalda %.1f/%.1f" % [con.x, con.y, frente.x, frente.y, sin.x, sin.y])
	ok(con.x < frente.x * .7 and con.y > con.x, "el cuadro frena a la caballería")
	# Contra tiros
	var a := e.agregar("A", 1, Vector2i(5, 5))
	var t0 := e.bajas(a, i, false).x
	i.forma = "cuadro"
	ok(e.bajas(a, i, false).x > t0, "al cuadro los tiros le pegan más")
	# Bosque
	var h := Reglas.new()
	var k := h.agregar("I", 0, Vector2i(2, 9))
	k.forma = "columna"
	k.pos = Vector2i(2, 4)
	h.mover(k, h.alcanzables(k), Vector2i(2, 3))
	ok(k.forma == "" and not h.puede_formar(k, "cuadro"), "en el bosque se deshace")


## Batallas de práctica: el mismo ejército, uno con formaciones y el otro sin.
func medir(n: int) -> void:
	var usos := {}
	var gana := 0
	var sin_fin := 0
	for s in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var e := Reglas.new()
		var con := s % 2
		e.formas = [[], []]
		e.formas[con] = ["linea", "columna", "cuadro"]
		for x in Rival.FORMACIONES[(s / 2) % 3]:
			e.agregar(x[0], 1, Vector2i(x[1], x[2]))
			e.agregar(x[0], 0, Vector2i(11 - x[1], 10 - x[2]))
		var bando := (s / 2) % 2
		while e.ganador() < 0 and e.medio_turno < 200:
			e.empezar_turno(bando)
			var p := Rival.pensar(e, bando, "normal", "equilibrado", rng)
			var q := RandomNumberGenerator.new()
			q.seed = p.semilla
			Rival.jugar_fichas(e, bando, p.plan, q, rng)
			for u in e.fichas:
				if u.bando == bando and u.cambios:
					usos[u.forma] = usos.get(u.forma, 0) + 1
			bando = 1 - bando
		sin_fin += int(e.ganador() < 0)
		gana += int(e.ganador() == con)
	print("  con formaciones gana %d de %d, sin terminar %d; cambios %s" % [gana, n, sin_fin, usos])


# --- Con clics ---

func foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, nombre], .92)
	RenderingServer.render_loop_enabled = false


func clic(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p; m.global_position = p
	Input.parse_input_event(m)
	for k in 2: await process_frame
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = ap
		Input.parse_input_event(e)
		await process_frame
	await process_frame
	while b.ocupado: await process_frame
	for k in 2: await process_frame


func en(c: Vector2i) -> Vector2:
	return root.get_final_transform() * (b.cam.unproject_position(Escenario.centro(c)) - Vector2(0, 8))


func forma(cual: String) -> void:
	var x: Button = b.ui._f.formas.get_node("forma_" + cual)
	ok(x.is_visible_in_tree() and not x.disabled, "botón " + cual)
	await clic(root.get_final_transform() * x.get_global_rect().get_center())


func poner(f, c: Vector2i, mira: int) -> void:
	f.pos = c; f.mira = mira
	b.regs[f.id].position = Escenario.centro(c)
	b.regs[f.id].rotation.y = b.regs[f.id].angulo(mira)
	b.regs[f.id].apoyar()


func pantalla() -> void:
	b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child(b)
	for k in 3: await process_frame
	RenderingServer.render_loop_enabled = false
	b.velocidad = 3.0
	b.azar.seed = 5
	b._ubicar("normal")
	b.ui.cerrar_cartel()
	b._empezar_batalla()
	b.distancia = 9.0
	b.pivote = Vector3(0, 0, 2)
	b.asentar_camara()
	for k in 3: await process_frame
	var u := {}
	for f in b.est.fichas:
		if not u.has(f.tipo + str(f.bando)): u[f.tipo + str(f.bando)] = f
	poner(u.C1, Vector2i(6, 5), 2)
	var i = u.I0; var f = u.F0
	poner(i, Vector2i(7, 8), 0); poner(f, Vector2i(5, 8), 0)
	b._marcar()
	await clic(en(i.pos))
	await foto("1-panel")
	await forma("columna")
	ok(i.forma == "columna" and b.regs[i.id].formacion == "columna" and i.movidos == 1, "forma columna")
	await foto("2-columna")
	b._deshacer()
	ok(i.forma == "" and i.movidos == 0 and b.regs[i.id].formacion == "", "deshacer la formación")
	await create_timer(1.5).timeout
	await forma("cuadro")
	ok(b.alcanza.size() == 1, "el cuadro no muestra a dónde ir")
	await foto("3-cuadro")
	await clic(en(f.pos))
	await forma("linea")
	await foto("4-linea")
	await clic(en(u.C1.pos))
	ok(f.ataco, "los fusileros en línea tiran")
	await foto("5-tiro")
	# La caballería carga contra el cuadro
	b.ocupado = true
	poner(u.C1, Vector2i(7, 7), 2)
	b._atacar(u.C1, i, true)
	await create_timer(.95).timeout
	await foto("6-carga")
	await create_timer(6).timeout
	b.ocupado = false
	b.elegida = null
	b._marcar()
	# Unos turnos enteros con el rival
	b.velocidad = 8.0
	for v in 5:
		if b.fase != "jugador": break
		b._confirmar_fin = true
		b._terminar_turno()
		while b.fase == "rival": await process_frame
		for x in b.est.fichas:
			ok(b.regs[x.id].formacion == x.forma, "se ve la formación de %s%d" % [x.tipo, x.bando])
		print("  ronda %d: %s" % [b._ronda(), b.est.fichas.map(func(x): return "%s%d%s" % [x.tipo, x.bando, ":" + x.forma if x.forma else ""])])
	await foto("7-final")
