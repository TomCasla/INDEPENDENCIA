extends Node
## La batalla guiada de Cómo jugar: dos turnos paso a paso y después se juega libre.
## Cada paso señala una unidad y una casilla (o un botón), y no deja hacer otra cosa hasta que se cumple.

const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Escenario := preload("res://scripts/escenario.gd")

const ATRAS := Vector2i(4, 6)  # dónde se ubica al general
const LOMA := Vector2i(3, 4)
## La pelea, con el formato de Campania.preparar_pelea. La semilla hace que los turnos guiados salgan siempre iguales.
const PELEA := {
	suelta = true, guiada = true, semilla = 7, titulo = "Batalla guiada", nivel = "facil", estilo = "lanzado", cansados = false,
	campo = {guiada = true, hora = "mañana"},
	propias = [{tipo = "F", hombres = 24}, {tipo = "I", hombres = 30}, {tipo = "A", hombres = 12}, {tipo = "G", hombres = 24, mira = 3}, {tipo = "C", hombres = 20}],
	rivales = [{tipo = "I", hombres = 20, pos = Vector2i(3, 2)}, {tipo = "I", hombres = 20, pos = Vector2i(5, 2)}, {tipo = "F", hombres = 14, pos = Vector2i(2, 1)}, {tipo = "F", hombres = 14, pos = Vector2i(4, 1)}],
}
## Cómo juega el rival acá: se viene encima, para que haya con quién probar las cargas y la pelea sea corta.
const PLAN := {riesgo = 1.8, avance = 5.0, loma = 0.0, ruido = 1.0}
const LIBRE := "[b]Ahora mandás vos.[/b] Terminá la pelea como quieras: gana el que hace huir a todos.
Si te equivocás al mover, está «Deshacer». El signo [b]![/b] marca a los enemigos que te podrían atacar en esa casilla."


class Flecha extends Control:
	## Señala hacia abajo lo que hay que tocar.
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var y := -10 - absf(sin(t * 4)) * 14
		var p := PackedVector2Array([Vector2(-9, y - 48), Vector2(9, y - 48), Vector2(9, y - 24), Vector2(22, y - 24), Vector2(0, y), Vector2(-22, y - 24), Vector2(-9, y - 24)])
		draw_colored_polygon(p, Interfaz.NARANJA)
		p.append(p[0])
		draw_polyline(p, Color("1a1412"), 3.0, true)


var b: Node3D  # la batalla
var pasos: Array[Dictionary] = []
var actual := -1
var libre := false
var _unidades := {}  # tipo -> ficha propia
var _meta := Vector2i(-1, -1)
var _panel: PanelContainer
var _texto: RichTextLabel
var _cuenta: Label
var _saltear: Button
var _flecha: Flecha


func _init(batalla: Node3D) -> void:
	b = batalla


func _ready() -> void:
	for f: Reglas.Ficha in b.est.fichas:
		if f.bando == 0:
			_unidades[f.tipo] = f
	_armar_pasos()
	_flecha = Flecha.new()
	_flecha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.ui.raiz.add_child(_flecha)
	_panel = b.ui._panel()
	b.ui.raiz.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = 20
	var v: VBoxContainer = b.ui._columna(6)
	_panel.add_child(v)
	_texto = b.ui._rico(600)
	v.add_child(_texto)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	_cuenta = Label.new()
	_cuenta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cuenta.add_theme_font_size_override("font_size", 18)
	_cuenta.add_theme_color_override("font_color", Interfaz.APAGADO)
	h.add_child(_cuenta)
	_saltear = Button.new()
	_saltear.text = "Saltear la guía"
	_saltear.add_theme_font_size_override("font_size", 18)
	_saltear.pressed.connect(soltar)
	b.ui._animar(_saltear)
	h.add_child(_saltear)
	b.ui.aviso.offset_top = 190
	_seguir()


## texto; quien: tipo de la unidad que actúa; meta: casilla; boton: el que hay que apretar; girar: si se gira;
## listo: cuándo pasa al siguiente. Si meta devuelve una casilla de afuera, el paso no se puede hacer y se saltea.
func _armar_pasos() -> void:
	var u := _unidades
	pasos = [
		{texto = "[b]Ubicar la tropa.[/b] Antes de pelear podés acomodarla en las casillas celestes. Hacé clic en tu [b]general[/b] y después en la casilla del medio: a las unidades que tiene a 2 casillas o menos les suma un punto.\nLa cámara: rueda para acercar, flechas para mover.",
			quien = "G", meta = func(): return ATRAS, listo = func(): return u.G.pos == ATRAS},
		{texto = "Listo. Cuando estés conforme, apretá [b]Empezar la batalla[/b].", boton = b.ui.b_batalla, listo = func(): return b.fase == "jugador"},
		{texto = "[b]Mover.[/b] Hacé clic en la [b]infantería[/b]: en verde ves hasta dónde llega. Llevala a la [b]loma[/b], que suma un punto para atacar y para defender.",
			quien = "I", meta = func(): return LOMA, listo = func(): return u.I.pos == LOMA},
		{texto = "[b]Girar.[/b] La flecha del suelo es el frente. De costado se recibe apenas más daño, pero por la espalda mucho más. Tu [b]general[/b] mira para otro lado: elegilo y apretá [b]Girar[/b], la tecla G o clic derecho en la casilla de adelante.",
			quien = "G", girar = true, boton = b.ui.b_girar, listo = func(): return u.G.mira == 0},
		{texto = "[b]Disparar.[/b] Elegí a los [b]fusileros[/b]: en naranja ves hasta dónde tiran, y en rojo a quién le podés pegar. Hacé clic en el enemigo marcado. Después de atacar, esa unidad ya no se mueve.",
			quien = "F", meta = _mejor_blanco.bind("F"), listo = func(): return u.F.ataco},
		{texto = "[b]Cañones.[/b] Son los que tiran más lejos y pegan fuerte con pocos hombres, pero en cada turno se mueven una casilla o disparan, no las dos cosas. Dispará al enemigo marcado.",
			quien = "A", meta = _mejor_blanco.bind("A"), listo = func(): return u.A.ataco},
		{texto = "No hace falta usar todas las unidades: la que no se mueve [b]mantiene la posición[/b] y defiende con un punto más. Apretá [b]Fin del turno[/b].",
			boton = b.ui.b_fin, listo = func(): return b.fase != "jugador"},
		{texto = "[b]Juegan ellos.[/b] Fijate cómo se acercan. Tus unidades contestan solas cuando las chocan, salvo por la espalda. A los disparos solo contestan los fusileros.", listo = func(): return b.fase == "jugador"},
		{texto = "[b]Cargar.[/b] La [b]caballería[/b] es la que llega más lejos. Elegila y apuntá al enemigo marcado: arriba a la derecha ves los puntos de cada lado y las bajas que se esperan. Con un clic se acerca y ataca.",
			quien = "C", meta = _mejor_blanco.bind("C"), listo = func(): return u.C.ataco},
		{texto = "[b]Cuerpo a cuerpo.[/b] Ahora la [b]infantería[/b]. Cuando a una unidad le queda menos de un cuarto de sus hombres, huye.",
			quien = "I", meta = _mejor_blanco.bind("I"), listo = func(): return u.I.ataco},
		{texto = "[b]Moral.[/b] Hacer huir al enemigo la sube, y perder a la mitad de los hombres la baja. Tu [b]general[/b] se la levanta a los que tiene cerca. Acercalo a la casilla marcada.",
			quien = "G", meta = _cerca_de_todos, listo = func(): return u.G.movidos > 0},
		{texto = "Muy bien. Usá lo que te quede, si querés, y apretá [b]Fin del turno[/b].", boton = b.ui.b_fin, suelto = true, listo = func(): return b.fase != "jugador"},
		{texto = "[b]Juegan ellos.[/b] Después seguís por tu cuenta.", listo = func(): return b.fase == "jugador"},
	]


## Pasa al siguiente paso que se pueda hacer.
func _seguir() -> void:
	actual += 1
	while actual < pasos.size():
		var p := pasos[actual]
		_meta = p.meta.call() if p.has("meta") and b.est.fichas.has(_unidades[p.quien]) else Vector2i(-1, -1)
		if not p.has("meta") or Reglas.adentro(_meta):
			break
		actual += 1
	if actual >= pasos.size():
		soltar()
		return
	_texto.text = pasos[actual].texto
	_cuenta.text = "Paso %d de %d" % [actual + 1, pasos.size()]
	_panel.reset_size.call_deferred()


## Termina la guía y deja jugar libre.
func soltar() -> void:
	libre = true
	_flecha.visible = false
	_saltear.visible = false
	_cuenta.visible = false
	_texto.text = "Ubicá tu tropa en las casillas celestes y apretá [b]Empezar la batalla[/b].\n" + LIBRE.replace("Ahora mandás vos", "Mandás vos") if b.fase == "ubicar" else LIBRE
	_panel.reset_size.call_deferred()


func _mejor_blanco(tipo: String) -> Vector2i:
	var u: Reglas.Ficha = _unidades[tipo]
	var alc: Dictionary = b.est.alcanzables(u)
	var mejor := Vector2i(-1, -1)
	var mejor_v := -INF
	for e: Reglas.Ficha in b.est.fichas:
		var op: Dictionary = b.est.mejor_ataque(u, e, alc) if e.bando == 1 else {}
		if op.is_empty() or (tipo == "F" and op.modo == "choque"):
			continue
		var p: Dictionary = b.est.prevision(u, e, op.modo == "choque", op.desde)
		var v: float = p.min + p.max - p.resp_min - p.resp_max + (10 if p.huye else 0)
		if v > mejor_v:
			mejor_v = v
			mejor = e.pos
	return mejor


## La casilla con más tropa propia a 2 o menos, entre las que alcanza el general sin quedar pegado a un enemigo.
func _cerca_de_todos() -> Vector2i:
	var g: Reglas.Ficha = _unidades.G
	var alc: Dictionary = b.est.alcanzables(g)
	var mejor := Vector2i(-1, -1)
	var mejor_v := -INF
	for c: Vector2i in alc:
		if c == g.pos or b.est.fichas.any(func(f): return f.bando == 1 and Reglas.pegadas(c, f.pos)):
			continue
		var v: float = -.1 * alc[c][0]
		for f: Reglas.Ficha in b.est.fichas:
			if f.bando == 0 and f != g and Reglas.distancia(c, f.pos) <= Reglas.RADIO_GENERAL:
				v += 2.0 if f.moral == 0 else 1.0
		if v > mejor_v:
			mejor_v = v
			mejor = c
	return mejor


# --- Qué deja hacer ---

func _suelta() -> bool:
	return libre or actual >= pasos.size() or pasos[actual].has("suelto")


func _no() -> bool:
	b.ui.avisar("Por ahora, seguí la flecha", 1.4)
	return false


func deja_clic(c: Vector2i) -> bool:
	if _suelta() or not Reglas.adentro(c):
		return true
	var p := pasos[actual]
	if not p.has("quien"):
		return _no()
	var u: Reglas.Ficha = _unidades[p.quien]
	return c == u.pos or (b.elegida == u and c == _meta) or _no()


func deja_elegir(f: Reglas.Ficha) -> bool:
	return _suelta() or (pasos[actual].has("quien") and _unidades[pasos[actual].quien] == f) or _no()


func deja_girar() -> bool:
	return _suelta() or pasos[actual].has("girar") or _no()


func deja_formar() -> bool:
	return _suelta() or _no()


func deja_boton(cual: Button) -> bool:
	return _suelta() or pasos[actual].get("boton") == cual or _no()


# --- Cuadro a cuadro ---

func _process(_delta: float) -> void:
	_panel.visible = b.fase != "fin" and not b.ui.hay_cartel()
	_flecha.visible = false
	if libre or b.fase == "fin":
		return
	if not b.ocupado and pasos[actual].listo.call():
		if not pasos[actual].has("suelto") and b.fase == "jugador":
			b._elegir(null)
		_seguir()
		if libre:
			return
	if b.ocupado or not _panel.visible:
		return
	var p := pasos[actual]
	if p.has("quien") and b.elegida != _unidades[p.quien]:
		_senialar(_unidades[p.quien].pos)
	elif p.has("meta"):
		_senialar(_meta)
	elif p.has("boton") and p.boton.is_visible_in_tree():
		_flecha.visible = true
		_flecha.position = p.boton.get_global_rect().position + Vector2(p.boton.size.x / 2, 4)


func _senialar(c: Vector2i) -> void:
	_flecha.visible = true
	_flecha.position = b.cam.unproject_position(Escenario.centro(c) + Vector3(0, .8 if b.est.en(c) else .1, 0)) - Vector2(0, 26 if b.est.en(c) else 0)
