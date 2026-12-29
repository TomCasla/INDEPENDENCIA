extends "res://minijuegos/tablero.gd"
## Golpe de mano nocturno: entrar al campamento dormido, llevarse algo y salir antes de que se junten todos.

const Rural := preload("res://scripts/rural.gd")
const CAMPO := [
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	".B....BB....B.",
	"..............",
	"..............",
	".............."]
const CARPAS := [Vector2i(4, 1), Vector2i(6, 0), Vector2i(9, 1), Vector2i(11, 3), Vector2i(3, 3), Vector2i(8, 3)]
const FUEGOS := [Vector2i(5, 2), Vector2i(10, 2), Vector2i(7, 5)]
const RONDAS := [
	[Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(4, 5)],
	[Vector2i(11, 5), Vector2i(10, 5), Vector2i(9, 5), Vector2i(10, 5)],
	[Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 2)],
	[Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 3)],
	[Vector2i(12, 1), Vector2i(12, 2), Vector2i(12, 3), Vector2i(12, 2)]]
const SALIDA := 10
const LUZ := 8  # alarma por pisar una casilla iluminada por un fogón
const VISTO := 16  # por cada casilla que ve un centinela
const POR_TURNO := 4

var premios: Array[Dictionary] = []
var centinelas := {}  # id -> {ronda, k}
var alarma := 0.0
var despiertos := false
var salieron := 0
var barra: ProgressBar
var _claros := {}  # las casillas que alumbran los fogones
var _vistas: Node3D
var _cosas: Array = []
var _paso_p := 0


func _init() -> void:
	titulo = "Golpe de mano nocturno"
	de_que_va = "El campamento realista duerme. Entrás de noche con [b]tres partidas de gauchos[/b], te llevás algo y salís. Hay cuatro cosas: [b]la bandera, los caballos, los prisioneros y los cañones[/b]. Podés ir por una sola o por todas, pero cada turno adentro suma alarma.\nPasar por la luz de un fogón o por donde mira un centinela también la sube. Si se llena, sale todo el campamento."
	teclas = [["Clic", "Elegir una partida y la casilla adonde va. Antes de mover, se lee cuánta alarma suma"], ["Llegar a un premio", "Lo agarra la partida que llega. Hay que sacarlo por la franja verde"], ["Naranja y amarillo", "Naranja, lo que mira cada centinela. Amarillo, la luz de los fogones. Ellos se mueven después que vos"], ["Atacar", "A un centinela, por la espalda cae sin ruido. De frente, grita"], ["Tab, flechas, Espacio, Enter", "Siguiente, cursor, elegir y terminar el turno"]]


func armar() -> void:
	Reglas._usar(CAMPO.duplicate(), "lomas")
	Reglas.ESCENA = true
	campo_libre(CAMPO.duplicate(), "lomas", "tarde")
	_anochecer(3.0)
	for w: WorldEnvironment in esc.find_children("*", "WorldEnvironment", true, false):
		w.environment.ambient_light_energy = maxf(w.environment.ambient_light_energy, 1.0)  # se tiene que leer el tablero
	for l: DirectionalLight3D in esc.find_children("*", "DirectionalLight3D", true, false):
		l.light_energy = maxf(l.light_energy, .8)
	armar_tablero()
	ver_todo(10.9, 8.0, .45, 42)
	for c: Vector2i in CARPAS:
		var p := Escenario.centro(c)
		cosa(Utileria.carpa_rica() if Opciones.alta() else Utileria.carpa(), p.x, p.z, .15 * (c.x % 3 - 1), Vector3.ONE * _escala_carpa())
		Reglas._cambiar(c, "R")  # no se pasa ni se ve a través
	for c: Vector2i in FUEGOS:
		Utileria.fuego(campo, fx, Escenario.centro(c), .55)
		Reglas._cambiar(c, "W")
		for y in Reglas.ALTO:
			for x in Reglas.ANCHO:
				var q := Vector2i(x, y)
				if absi(q.x - c.x) <= 1 and absi(q.y - c.y) <= 1 and not Reglas.terreno(q) in ["R", "W"]:
					_claros[q] = true
	for c in _claros.keys():
		if Reglas.terreno(c) in ["R", "W"]: _claros.erase(c)
	zona(_claros.keys(), Color(1, .78, .3, .16))
	zona(range(14).map(func(x): return Vector2i(x, SALIDA)), Color(.4, 1, .5, .28))
	barra = ProgressBar.new()
	barra.show_percentage = false
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.custom_minimum_size = Vector2(520, 22)
	for e: Array in [["background", Color("140d09", .85)], ["fill", Color("e8a33a")]]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = e[1]
		caja.set_corner_radius_all(4)
		caja.border_color = Adornos.FILO
		caja.set_border_width_all(2 if e[0] == "background" else 0)
		barra.add_theme_stylebox_override(e[0], caja)
	hud.add_child(barra)
	barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	barra.grow_horizontal = Control.GROW_DIRECTION_BOTH
	barra.offset_top = 52
	var t := _rotulo("Alarma", 22, Interfaz.DORADO, Interfaz.TITULOS)
	hud.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	t.grow_horizontal = Control.GROW_DIRECTION_BOTH
	t.offset_top = 18
	boton_tecla("Tab", "Siguiente", siguiente)
	boton_tecla("Enter", "Terminar turno", terminar_turno, Color("5a3a1c"))
	_poblar()


func _escala_carpa() -> float:
	var b := (Utileria.carpa_rica() if Opciones.alta() else Utileria.carpa()).get_aabb()
	return .95 / maxf(b.size.x, b.size.z)


func _poblar() -> void:
	limpiar()
	vaciar()
	for n in _cosas:
		if is_instance_valid(n): n.queue_free()
	_cosas.clear()
	centinelas.clear()
	alarma = 0
	despiertos = false
	salieron = 0
	sumar("C", 0, Vector2i(4, 9), 14, 0)
	sumar("C", 0, Vector2i(7, 9), 14, 0)
	sumar("I", 0, Vector2i(9, 9), 16, 0)
	for i in [3, 4, 5][nivel]:
		var c: Vector2i = RONDAS[i][0]
		var f := sumar("I", 1, c, 5)
		f.mira = Reglas.rumbo(c, RONDAS[i][1])
		regs[f.id].girar(f.mira, .01)
		centinelas[f.id] = {f = f, ronda = RONDAS[i], k = 0}
	premios.assign([
		{id = "bandera", nombre = "La bandera", c = Vector2i(6, 1), quien = null, fuera = false, efecto = "la bandera del regimiento les baja la moral en la batalla que sigue"},
		{id = "caballos", nombre = "Los caballos", c = Vector2i(2, 2), quien = null, fuera = false, efecto = "los caballos son 20 montados para tu tropa"},
		{id = "prisioneros", nombre = "Los prisioneros", c = Vector2i(12, 4), quien = null, fuera = false, efecto = "los prisioneros vuelven a tu ejército"},
		{id = "canones", nombre = "Los cañones", c = Vector2i(9, 4), quien = null, fuera = false, efecto = "los cañones clavados no tiran en la batalla que sigue"}])
	for x in premios:
		x.cosas = _dibujar_premio(x)
		x.letra = _rotulo(x.nombre, 19, Color("ffe08a"), Interfaz.NEGRITA)
		x.letra.add_theme_color_override("font_outline_color", Color("140d09"))
		x.letra.add_theme_constant_override("outline_size", 8)
		hud.add_child(x.letra)
		hud.move_child(x.letra, 0)
		_cosas.append(x.letra)
	fase = "jugador"
	_mirar_centinelas()
	refrescar()


func _dibujar_premio(x: Dictionary) -> Array:
	var p := Escenario.centro(x.c)
	var l := []
	match x.id:
		"bandera":
			var b := Utileria.bandera(1, 1.1, .5)
			campo.add_child(b)
			b.position = p
			l.append(b)
		"caballos":
			for i in 3:
				var m := cosa(Rural.caballo(i), p.x - .28 + i * .28, p.z + (i % 2) * .2 - .1, .3 * i, Vector3.ONE * TAM)
				m.material_override = Rural.pelo()
				l.append(m)
		"prisioneros":
			for i in 4:
				l.append(poner("V", 0, p.x - .27 + (i % 2) * .5, p.z - .2 + (i / 2) * .38, 180 + i * 25, "quieto", i * 2 + 1).m)
		"canones":
			for i in 2:
				var m := Figuras.canon_rodante()
				m.scale = Vector3.ONE * .5
				campo.add_child(m)
				m.position = p + Vector3(-.24 + i * .48, 0, 0)
				m.rotation.y = .1
				l.append(m)
	_cosas.append_array(l)
	return l


func comenzar() -> void:
	_poblar()
	est.empezar_turno(0)
	_tablero()
	marcar()
	sonar("campo", -10)
	_paso_p = 0
	if practica:
		dice("Elegí una partida y pasá el mouse por las casillas verdes: ahí se lee cuánta alarma suma ir. Buscá un camino por lo oscuro.")
	else:
		gritar("Despacio y en silencio…", Interfaz.CLARO, 1.5)


func _tablero() -> void:
	var t := "[b]Turno %d[/b]" % ronda
	for x in premios:
		var marca := ("[color=#9be86a]✓ %s: clavados[/color]" if x.id == "canones" else "[color=#9be86a]✓ %s: afuera[/color]") if x.fuera else ("[color=#ffe08a]● %s: %s[/color]" if x.quien else "○ %s")
		t += "\n" + (marca % ([x.nombre, "los llevás" if x.id != "bandera" else "la llevás"] if x.quien and not x.fuera else x.nombre))
	estado(t)


# --- La alarma ---

func ve_centinela(c: Vector2i) -> bool:
	return centinelas.values().any(func(g): return est.fichas.has(g.f) and (g.vista.has(c)))


func _mirar_centinelas() -> void:
	if is_instance_valid(_vistas):
		_vistas.queue_free()
	_vistas = null
	if despiertos:
		return
	var todas := {}
	for g in centinelas.values():
		g.vista = abanico(g.f.pos, g.f.mira, [2, 3, 3][nivel])
		if est.fichas.has(g.f): todas.merge(g.vista)
	_vistas = zona(todas.keys(), Color(1, .42, .15, .36))


func cuesta(camino: Array[Vector2i]) -> int:
	var n := 0
	for c in camino:
		n += VISTO if ve_centinela(c) else (LUZ if _claros.has(c) else 0)
	return n


func subir(n: float) -> void:
	if despiertos or n <= 0:
		return
	alarma = minf(100, alarma + n * [.75, 1.0, 1.25][nivel])
	if alarma > 60:
		toca("golpe", -10)
	if alarma >= 100:
		_despertar()


func _despertar() -> void:
	despiertos = true
	son.tocar("alarma")
	gritar("¡A las armas! Sale todo el campamento", Interfaz.COLORADO, 1.8)
	_mirar_centinelas()
	var l := [["I", 24], ["F", 18], ["I", 24], ["C", 16], ["I", 20]].slice(0, [3, 4, 5][nivel])
	for i in l.size():
		var c := _lugar_cerca(CARPAS[i] + Vector2i(0, 1))
		if c.x >= 0:
			sumar(l[i][0], 1, c, l[i][1])
	if practica:
		dice("Se despertaron. Ahora hay que salir ya, aunque sea con lo que tengas. En el juego en serio, así se pierde gente.")


func _lugar_cerca(c: Vector2i) -> Vector2i:
	var mejor := Vector2i(-1, -1)
	var d := 99.0
	for y in 6:
		for x in Reglas.ANCHO:
			var q := Vector2i(x, y)
			if Reglas.puede_pisar("I", q) and est.en(q) == null and Vector2(q - c).length() < d:
				d = Vector2(q - c).length()
				mejor = q
	return mejor


func pista(c: Vector2i) -> String:
	var t := ""
	for x in premios:
		if x.c == c and x.quien == null and not x.fuera:
			t = x.nombre
	if elegida and alcanza.has(c) and c != elegida.pos and est.en(c) == null and elegida.movidos < elegida.pasos:
		if not despiertos:
			var n := roundi(cuesta(Reglas.camino(alcanza, c)) * [.75, 1.0, 1.25][nivel])
			t += ("\n" if t else "") + ("Alarma +%d" % n if n else "Sin ruido")
		if c.y == SALIDA:
			t = "Salir del campamento"
	var o := est.en(c)
	if o and o.bando == 1 and elegida and centinelas.has(o.id) and not despiertos:
		var m := est.mejor_ataque(elegida, o, alcanza)
		if m:
			t = "Por la espalda: cae sin ruido" if Reglas.por_la_espalda(o, m.desde, true) else "De frente: grita, alarma +30"
			t += "\nPara otra casilla, movete antes" if not Reglas.por_la_espalda(o, m.desde, true) else ""
	return t


func clic_en(c: Vector2i) -> void:
	# Al centinela se le entra por atrás, si se puede
	var o := est.en(c)
	if jugando and not ocupado and fase == "jugador" and elegida and o and o.bando == 1 and centinelas.has(o.id) and not elegida.ataco:
		var atras: Vector2i = o.pos - Reglas.DIR[o.mira]
		if alcanza.has(atras) and est.ataque_posible(elegida, o, atras, alcanza[atras][0]) == "choque":
			_ordenar(elegida, atras, o, true)
			return
	super(c)


func al_mover(u: Reglas.Ficha, camino: Array[Vector2i]) -> void:
	if u.bando != 0:
		return
	var n := cuesta(camino)
	if n and not despiertos:
		flota(regs[u.id].position, "Alarma +%d" % roundi(n * [.75, 1.0, 1.25][nivel]), Color("ffb52e"))
		subir(n)
	for x in premios:
		if x.c == u.pos and x.quien == null and not x.fuera and (x.id == "canones" or not premios.any(func(y): return y.quien == u and y.id != "canones")):
			_agarrar(x, u)
	if u.pos.y == SALIDA:
		var saca := false
		for x in premios:
			if x.quien == u and not x.fuera:
				x.fuera = true
				saca = true
		salieron += u.hombres
		flota(regs[u.id].position, "¡Afuera!" if saca else "Sale sin nada", Color("9be86a") if saca else Interfaz.CLARO)
		await salir(u)
		_tablero()


func _agarrar(x: Dictionary, u: Reglas.Ficha) -> void:
	x.quien = u
	son.tocar("clic")
	gritar({bandera = "¡La bandera es nuestra!", caballos = "Los caballos vienen con vos", prisioneros = "¡Son libres!", canones = "Cañones clavados"}[x.id], Interfaz.VERDE, 1.4)
	if x.id == "canones":
		x.fuera = true  # clavarlos ya sirve
		toca("acero", -6)
		subir(10)
		u.movidos = u.pasos
	else:
		var r: Regimiento = regs[u.id]
		for i in x.cosas.size():
			var m: Node3D = x.cosas[i]
			for g in gente.filter(func(g): return g.m == m): gente.erase(g)  # ahora lo lleva la partida
			m.reparent(r)
			m.position = Vector3(-.3 + .3 * i, 0, -.72) if x.id == "caballos" else (Vector3(-.3 + .2 * i, 0, -.6) if x.id == "prisioneros" else Vector3(.32, 0, .1))
			m.rotation.y = 0
	_tablero()
	if practica and _paso_p == 0:
		_paso_p = 1
		dice("¡Bien! Ahora llevalo a la franja verde. O aprovechá las otras partidas para sacar algo más, si la alarma te deja.")


func al_atacar(a: Reglas.Ficha, b: Reglas.Ficha, r: Dictionary) -> void:
	if a.bando != 0 or not centinelas.has(b.id) or despiertos:
		return
	# Un centinela solo no aguanta; lo que importa es si llega a gritar
	est.fichas.erase(b)
	a.hombres += r.respuesta if r.lado == "espalda" else 0
	r.huye = true
	r.atacante_huye = false
	if r.lado == "espalda":
		r.respuesta = 0
		subir(4)
	else:
		flota(Escenario.centro(b.pos), "¡Alarma!", Color("ff8a6d"))
		subir(30)
	_mirar_centinelas()


# --- El turno de ellos ---

func juega_rival(u: Reglas.Ficha) -> void:
	if despiertos:
		await super(u)
		return
	var g: Dictionary = centinelas.get(u.id, {})
	if g.is_empty():
		return
	var sigue: int = (g.k + 1) % g.ronda.size()
	var q: Vector2i = g.ronda[sigue]
	if est.en(q) == null:
		var de := u.pos
		u.pos = q
		g.k = sigue
		regs[u.id].marchar([q] as Array[Vector2i], de)
	var luego: Vector2i = g.ronda[(g.k + 1) % g.ronda.size()]
	u.mira = Reglas.rumbo(u.pos, luego)


func antes_del_rival() -> void:
	if practica and _paso_p == 0 and ronda == 1:
		dice("Ahora se mueven los centinelas. Fijate para dónde quedan mirando: el naranja es lo que ven.")


func nueva_ronda() -> void:
	var p := partida
	if not despiertos:
		await _espera(1.5)
		if p != partida: return
		for g in centinelas.values():
			if est.fichas.has(g.f):
				regs[g.f.id].girar(g.f.mira, .25)
		_mirar_centinelas()
		var n := 0
		for f in est.fichas:
			if f.bando == 0 and ve_centinela(f.pos):
				n += VISTO
				flota(regs[f.id].position, "¿Quién vive?", Color("ffb52e"))
		subir(n + POR_TURNO)
	_tablero()


func metas_de(_u: Reglas.Ficha) -> Array:
	return est.fichas.filter(func(f): return f.bando == 0).map(func(f): return f.pos)


## Persiguen sobre todo al que se lleva algo.
func interes(_u: Reglas.Ficha, b: Reglas.Ficha) -> float:
	return 3.0 if premios.any(func(x): return x.quien == b and not x.fuera) else 1.0


func paso(delta: float) -> void:
	super(delta)
	barra.value = move_toward(barra.value, alarma, delta * 60)
	barra.modulate = Color(1, lerpf(1, .45, alarma / 100), lerpf(1, .35, alarma / 100))
	for x in premios:
		x.letra.visible = x.quien == null and not x.fuera and x.c.x >= 0
		if x.letra.visible:
			x.letra.position = en_pantalla(Escenario.centro(x.c) + Vector3(0, .1, .45)) - Vector2(x.letra.size.x / 2, 0)
		if x.quien and not x.fuera and not est.fichas.has(x.quien):
			x.quien = null  # lo perdieron; no se puede recuperar esa noche
			x.c = Vector2i(-9, -9)
			_tablero()


func terminada() -> bool:
	if not jugando:
		return true
	if est.cantidad(0) > 0:
		return false
	var l := premios.filter(func(x): return x.fuera)
	var t := "Volvieron [b]%d de 44[/b] gauchos en %d turnos.%s" % [salieron, ronda, " Nadie se enteró." if not despiertos else " Se despertó todo el campamento."]
	for x in premios:
		t += "\n%s %s" % ["[color=#9be86a]✓[/color]" if x.fuera else "[color=#ff8a6d]✗[/color]", x.nombre]
	var bien := not l.is_empty() and salieron > 0
	for x in l:
		logro[x.id] = true
	fin(bien, ("Se llevaron todo" if l.size() == 4 else "Golpe dado") if bien else ("Volvieron sin nada" if salieron else "No volvió nadie"), t,
		(", ".join(l.map(func(x): return x.efecto)) if l else "un golpe que falla deja al campamento avisado") + ". Está inspirado en el golpe a Humahuaca de marzo de 1817.", .8)
	return true
