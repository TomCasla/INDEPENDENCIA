extends "res://minijuegos/base.gd"
## Un tablero chico por turnos para las pruebas que pasan en plena batalla. Usa las reglas y los regimientos del juego
## tal como están; no abre la pantalla de batalla ni la campaña. Cada prueba arma su campo y define qué quiere el rival.

const Regimiento := preload("res://scripts/regimiento.gd")
const Rival := preload("res://scripts/rival.gd")
const Categorias := preload("res://scripts/categorias.gd")

const RAPIDO := 1.5  # el turno del rival pasa más ligero

var est: Reglas
var regs := {}  # id -> Regimiento
var etqs := {}  # id -> etiqueta
var elegida: Reglas.Ficha
var alcanza := {}
var fase := ""  # jugador, rival u otra propia de la prueba
var ocupado := false
var ronda := 0
var partida := 0
var cursor := Vector2i(-1, -1)
var _con_teclas := false
var _puntero: Node3D
var _pinta: Label  # lo que pasaría, al lado del mouse
var _pinta_caja: PanelContainer


# --- Lo que define cada prueba ---

## Se fija antes de lo de siempre si el clic es para otra cosa. true si lo usó.
func clic_propio(_c: Vector2i) -> bool:
	return false


## Dónde lo frenan en el camino: el lugar en la lista, o -1.
func corta(_u: Reglas.Ficha, _camino: Array[Vector2i]) -> int:
	return -1


func al_frenar(_u: Reglas.Ficha) -> void:
	pass


## Después de mover (y antes de atacar, si va a atacar).
func al_mover(_u: Reglas.Ficha, _camino: Array[Vector2i]) -> void:
	pass


func al_atacar(_a: Reglas.Ficha, _b: Reglas.Ficha, _r: Dictionary) -> void:
	pass


## Las casillas a las que quiere llegar una unidad rival que no tiene a quién atacar.
func metas_de(_u: Reglas.Ficha) -> Array:
	return []


## Lo que le interesa pegarle a cada uno, además de las bajas.
func interes(_u: Reglas.Ficha, _b: Reglas.Ficha) -> float:
	return 0.0


## Si la partida terminó, la cierra y devuelve true.
func terminada() -> bool:
	return false


## Lo que pasa al terminar el turno del rival, antes de que juegue el jugador.
func nueva_ronda() -> void:
	pass


func antes_del_rival() -> void:
	pass


func al_elegir() -> void:
	pass


## Lo que se lee al pasar por una casilla.
func pista(_c: Vector2i) -> String:
	return ""


func orden_rival() -> Array:
	return est.fichas.filter(func(f): return f.bando == 1)


# --- Armado ---

func armar_tablero() -> void:
	_pinta_caja = PanelContainer.new()
	_pinta_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pinta_caja.add_theme_stylebox_override("panel", Adornos.Marco.new(12, 7, Color("1b130e", .95)))
	hud.add_child(_pinta_caja)
	_pinta = _rotulo("", 20)
	_pinta_caja.add_child(_pinta)
	_pinta_caja.visible = false
	# El sargento va arriba a la izquierda, para no tapar el tablero
	_sargento.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_sargento.grow_horizontal = Control.GROW_DIRECTION_END
	_sargento.grow_vertical = Control.GROW_DIRECTION_END
	_sargento.position = Vector2(22, 74)
	_sargento_dice.custom_minimum_size.x = 350
	_sargento_dice.add_theme_font_size_override("font_size", 21)


## Vuelve a cero la partida.
func limpiar() -> void:
	partida += 1
	for r in regs.values():
		if is_instance_valid(r): r.queue_free()
	for e in etqs.values():
		e.queue_free()
	regs.clear()
	etqs.clear()
	for n in campo.get_children():
		if n.is_in_group("cuerpos") or n is Regimiento:
			n.queue_free()
	est = Reglas.new()
	elegida = null
	alcanza = {}
	ocupado = false
	ronda = 1
	_quitar_puntero()
	_pinta_caja.visible = false
	esc.limpiar_marcas()


func sumar(tipo: String, bando: int, c: Vector2i, hombres: int, cat := 1, mira := -1) -> Reglas.Ficha:
	var f := est.agregar(tipo, bando, c, hombres, cat)
	if mira >= 0:
		f.mira = mira
	var r := Regimiento.new()
	campo.add_child(r)
	r.armar(f)
	r.levanta_polvo.connect(func(en: Vector3): fx.nube(en, 2, fx.polvo, .3, 1.5, Vector3(0, .35, 0), 70, .3))
	r.tira.connect(func(en: Vector3, hacia: Vector3): fx.fusil(en, hacia))
	regs[f.id] = r
	var e := Interfaz.Etiqueta.new()
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.bando = bando
	e.inicial = f.inicial
	e.cat = cat
	hud.add_child(e)
	hud.move_child(e, 0)
	etqs[f.id] = e
	refrescar()
	return f


## La cámara, quieta, mirando todo el tablero.
func ver_todo(alto := 10.6, atras := 7.6, corre := .5, fov := 40.0) -> void:
	mirar(1, Vector3(0, alto, atras), Vector3(0, 0, corre), Vector3.INF, Vector3.INF, fov)


func refrescar() -> void:
	for f in est.fichas:
		if etqs.has(f.id):
			var e: Interfaz.Etiqueta = etqs[f.id]
			e.hombres = f.hombres
			e.moral = f.moral
			e.usada = f.bando == 0 and fase == "jugador" and (f.ataco or f.movidos >= f.pasos)
			e.elegida = f == elegida
			e.queue_redraw()


## Pinta un grupo de casillas de un color, además de las marcas del tablero.
func zona(celdas: Array, color: Color) -> Node3D:
	var n := Node3D.new()
	for c: Vector2i in celdas:
		var m := MeshInstance3D.new()
		var x := c.x - Escenario.medio().x
		var z := c.y - Escenario.medio().y
		var t: String = Reglas.MAPA[c.y][c.x]
		if t == "U":
			m.mesh = esc._llana(x, z, Escenario.PUENTE_Y + .03)
		elif t in ["V", "W"]:
			m.mesh = esc._llana(x, z, .008)
		else:
			m.mesh = esc._tela(x, z, 1.0, 5, .02, 99.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	campo.add_child(n)
	return n


## Lo que se ve de frente desde una casilla: un abanico hacia donde mira.
static func abanico(de: Vector2i, mira: int, largo: int) -> Dictionary:
	var r := {}
	var m: Vector2i = Reglas.DIR[mira]
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			var d := c - de
			var al_frente := d.x * m.x + d.y * m.y
			var al_costado := absi(d.x * m.y) + absi(d.y * m.x)
			if al_frente > 0 and al_costado <= al_frente and al_frente + al_costado <= largo and not Reglas.MAPA[y][x] in ["R", "W"] and Reglas.ve(de, c):
				r[c] = true
	return r


func _espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func nombre(f: Reglas.Ficha) -> String:
	return Interfaz.NOMBRES[f.tipo]


# --- El turno del jugador ---

func empezar_turno() -> void:
	Engine.time_scale = 1
	est.empezar_turno(0)
	fase = "jugador"
	ocupado = false
	elegir(null)


func elegir(f: Reglas.Ficha) -> void:
	elegida = f if f and est.fichas.has(f) else null
	marcar()
	al_elegir()


func quedan_sin_usar() -> int:
	return est.fichas.filter(func(f): return f.bando == 0 and not f.ataco and f.movidos < f.pasos).size()


func marcar() -> void:
	esc.limpiar_marcas()
	alcanza = {}
	if elegida and fase == "jugador":
		alcanza = est.alcanzables(elegida)
		if elegida.movidos < elegida.pasos:
			for c: Vector2i in alcanza:
				if c != elegida.pos:
					esc.marcar(c, "mover")
		for b in est.fichas:
			if b.bando == 1:
				var m := est.mejor_ataque(elegida, b, alcanza)
				if m:
					esc.marcar(b.pos, "atacar")
		esc.marcar(elegida.pos, "elegida")
	refrescar()


func siguiente() -> void:
	var l := est.fichas.filter(func(f): return f.bando == 0 and not f.ataco and f.movidos < f.pasos)
	if l:
		elegir(l[(l.find(elegida) + 1) % l.size()])


func clic_en(c: Vector2i) -> void:
	if not jugando or ocupado or not Reglas.adentro(c) or clic_propio(c) or fase != "jugador":
		return
	var o := est.en(c)
	if o and o.bando == 0:
		son.tocar("clic")
		elegir(o)
	elif elegida and o:
		var m := est.mejor_ataque(elegida, o, alcanza)
		if m.is_empty():
			gritar("Desde acá no llega", Interfaz.CLARO, .8)
		else:
			_ordenar(elegida, m.desde, o, m.modo == "choque")
	elif elegida and alcanza.has(c) and elegida.movidos < elegida.pasos:
		_ordenar(elegida, c)
	else:
		elegir(null)


func _ordenar(u: Reglas.Ficha, hasta: Vector2i, blanco: Reglas.Ficha = null, choque := false) -> void:
	var p := partida
	ocupado = true
	_quitar_puntero()
	_pinta_caja.visible = false
	var libre := await andar(u, alcanza, hasta)
	if p != partida:
		return
	if libre and blanco and est.fichas.has(u) and est.fichas.has(blanco) and jugando:
		await atacar(u, blanco, choque)
		if p != partida:
			return
	ocupado = false
	if not jugando or terminada():
		return
	elegir(u if est.fichas.has(u) and not u.ataco and u.movidos < u.pasos else null)


## Mueve por el tablero. Devuelve false si lo frenaron en el camino.
func andar(u: Reglas.Ficha, alc: Dictionary, hasta: Vector2i) -> bool:
	var p := partida
	var camino := Reglas.camino(alc, hasta)
	esc.limpiar_marcas()
	var k := corta(u, camino)
	if k >= 0:
		hasta = camino[k]
		camino = camino.slice(0, k + 1)
	var desde := u.pos
	est.mover(u, alc, hasta)
	if camino:
		var r: Regimiento = regs[u.id]
		son.tocar_rato("galope" if r.montados else "marcha", r.tarda_en(camino.size()) + .3, -7.0 if r.montados else -3.0)
		await r.marchar(camino, desde)
		if p != partida:
			return false
	if k >= 0:
		await al_frenar(u)
		if p == partida and est.fichas.has(u):
			u.movidos = u.pasos
			u.frenada = true
		return false
	await al_mover(u, camino)
	if p != partida:
		return false
	if camino and est.fichas.has(u):  # como en la batalla: queda mirando al más cercano
		Rival.mirar_al_mas_cercano(est, u)
		regs[u.id].girar(u.mira)
	return est.fichas.has(u)


## Un ataque completo, con las mismas animaciones de la batalla.
func atacar(a: Reglas.Ficha, b: Reglas.Ficha, choque: bool) -> void:
	var p := partida
	var ra: Regimiento = regs[a.id]
	var rb: Regimiento = regs[b.id]
	var de := Escenario.centro(a.pos)
	var hacia := Escenario.centro(b.pos)
	esc.limpiar_marcas()
	var r := est.atacar(a, b, choque, azar)
	al_atacar(a, b, r)
	await ra.encarar(hacia)
	if p != partida: return
	if choque:
		ra.pose("carga")
		ra.ir(de.lerp(hacia, .27), .5)
		await _espera(.4)
		if p != partida: return
		ra.emparejar(rb, r.respuesta > 0)
		ra.pose("pelea")
		if r.respuesta:
			rb.pose("pelea")
		son.tocar("choque")
		fx.nube(de.lerp(hacia, .6), 10, fx.polvo, .4, 2.0, Vector3(0, .5, 0), 80, .4)
		fx.chispas(de.lerp(hacia, .62) + Vector3(0, .35, 0))
		await _espera(.8)
	else:
		await _tirar(a, hacia)
	if p != partida: return
	_bajas(b, r.caidos, "choque" if choque else ("canon" if a.tipo == "A" else "tiro"))
	if r.respuesta:
		await _espera(.5)
		if p != partida: return
		if not choque:
			await _tirar(b, de)
			if p != partida: return
		_bajas(a, r.respuesta, "choque" if choque else "tiro")
	await _espera(.6)
	if p != partida: return
	if r.atacante_huye:
		echar(a)
	if r.huye:
		echar(b)
	elif choque:
		rb.pose("quieto")
	if choque and not r.atacante_huye:
		ra.pose("marcha")
		await ra.ir(hacia if r.ocupa else de, .6)
		if p != partida: return
		ra.pose("quieto")
	if not r.atacante_huye:
		ra.girar(a.mira)
	if not r.huye:
		rb.girar(b.mira)
	refrescar()
	await _espera(.2)


func _tirar(a: Reglas.Ficha, hacia: Vector3) -> void:
	var p := partida
	var ra: Regimiento = regs[a.id]
	var de := ra.position
	await ra.encarar(hacia, .2)
	if p != partida: return
	ra.pose("apunta")
	await _espera(.55)
	if p != partida: return
	ra.disparar()
	son.tocar("canon" if a.tipo == "A" else "fusiles")
	if a.tipo == "A":
		var dir := (hacia - de).normalized()
		var alto := Vector3(0, .42, 0)
		fx.canon(de + dir * .6 + alto, dir)
		fx.bala(de + dir * .5 + alto, hacia + Vector3(0, .06, 0))
	await _espera(.35)


func _bajas(f: Reglas.Ficha, n: int, golpe: String) -> void:
	regs[f.id].quedan(f.hombres, campo, golpe)
	flota(regs[f.id].position, "-%d" % n, Color("ffb09a"))
	if etqs.has(f.id):
		etqs[f.id].hombres = f.hombres
		etqs[f.id].queue_redraw()


## Un cartelito que sube y se borra.
func flota(en: Vector3, t: String, color: Color) -> void:
	var l := _rotulo(t, 30, color, Interfaz.NEGRITA)
	l.add_theme_color_override("font_outline_color", Color("140d09"))
	l.add_theme_constant_override("outline_size", 10)
	hud.add_child(l)
	l.position = en_pantalla(en + Vector3(0, .75, 0)) - Vector2(l.get_minimum_size().x / 2, 46)
	var w := l.create_tween()
	w.tween_property(l, "position:y", l.position.y - 44, 1.3)
	w.parallel().tween_property(l, "modulate:a", 0.0, .5).set_delay(.8)
	w.tween_callback(l.queue_free)


## Deja el campo corriendo.
func echar(f: Reglas.Ficha) -> void:
	est.fichas.erase(f)
	if regs.has(f.id):
		regs[f.id].huir(campo)
		regs.erase(f.id)
		etqs[f.id].queue_free()
		etqs.erase(f.id)
	if elegida == f:
		elegida = null


## Sale caminando por el borde de abajo.
func salir(f: Reglas.Ficha) -> void:
	est.fichas.erase(f)
	var r: Regimiento = regs[f.id]
	regs.erase(f.id)
	etqs[f.id].queue_free()
	etqs.erase(f.id)
	if elegida == f:
		elegida = null
	await r.encarar(r.position + Vector3(0, 0, 3), .25)
	r.pose("marcha")
	r.ir(r.position + Vector3(0, 0, 4), 2.6)
	await _espera(.5)
	r.create_tween().tween_callback(r.queue_free).set_delay(2.0)


func terminar_turno() -> void:
	if not jugando or ocupado or fase != "jugador":
		return
	son.tocar("clic")
	_turno_rival()


# --- El turno del rival ---

func _turno_rival() -> void:
	var p := partida
	fase = "rival"
	elegida = null
	ocupado = true
	_pinta_caja.visible = false
	_quitar_puntero()
	esc.limpiar_marcas()
	refrescar()
	await antes_del_rival()
	if p != partida or not jugando or terminada(): return
	est.empezar_turno(1)
	Engine.time_scale = RAPIDO
	gritar("Turno realista", Color("ffb4a2"), .7)
	await _espera(.6)
	if p != partida: return
	for u: Reglas.Ficha in orden_rival():
		if not est.fichas.has(u):
			continue
		await juega_rival(u)
		if p != partida or not jugando or terminada(): return
	ronda += 1
	await nueva_ronda()
	if p != partida or not jugando or terminada(): return
	empezar_turno()


func juega_rival(u: Reglas.Ficha) -> void:
	var p := partida
	var alc := est.alcanzables(u)
	var mejor := {}
	var mejor_v: float = [2.5, 1.0, .2][nivel]
	for b in est.fichas:
		if b.bando == 0:
			var m := est.mejor_ataque(u, b, alc)
			if m:
				var q := est.prevision(u, b, m.modo == "choque", m.desde)
				var v: float = (q.min + q.max) / 2.0 - .6 * (q.resp_min + q.resp_max) / 2.0 + (5.0 if q.puede_huir else 0.0) - (4.0 if q.propia_puede_huir else 0.0) + interes(u, b)
				if v > mejor_v:
					mejor_v = v
					mejor = {b = b, desde = m.desde, choque = m.modo == "choque"}
	if mejor:
		var libre := await andar(u, alc, mejor.desde)
		if p == partida and libre and est.fichas.has(mejor.b):
			await atacar(u, mejor.b, mejor.choque)
		return
	var hasta := u.pos
	var menos := 1e9
	var l := metas_de(u)
	for c: Vector2i in alc:
		for g: Vector2i in l:
			var d := Reglas.recorrido(c, g) + Vector2(c - g).length() * .05
			if d < menos:
				menos = d
				hasta = c
	if hasta != u.pos:
		await andar(u, alc, hasta)


# --- El mouse y el teclado ---

func tecla(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_con_teclas = false
	if ev is InputEventMouseButton and ev.pressed and get_viewport().gui_get_hovered_control() == null:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_con_teclas = false
			clic_en(casilla_del_mouse())
		elif ev.button_index == MOUSE_BUTTON_RIGHT and not ocupado:
			cancelar()
	var k := apretada(ev)
	var va: Vector2i = {KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1), KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0)}.get(k, Vector2i.ZERO)
	if va != Vector2i.ZERO:
		if not _con_teclas and elegida:
			cursor = elegida.pos
		_con_teclas = true
		cursor = (cursor + va).clamp(Vector2i.ZERO, Vector2i(Reglas.ANCHO - 1, Reglas.ALTO - 1))
	elif k == KEY_SPACE:
		clic_en(cursor)
	elif k == KEY_TAB and not ocupado and fase == "jugador":
		siguiente()
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		terminar_turno()


func cancelar() -> void:
	elegir(null)


func casilla_del_mouse() -> Vector2i:
	var p := bajo_el_mouse()
	return Vector2i(-1, -1) if p == Vector3.INF else Escenario.casilla(p)


func _quitar_puntero() -> void:
	if is_instance_valid(_puntero):
		_puntero.queue_free()
	_puntero = null


var _apunta_a := Vector2i(-9, -9)

func paso(delta: float) -> void:
	for id: int in etqs:
		if regs.has(id):
			var r: Regimiento = regs[id]
			etqs[id].position = en_pantalla(r.position + Vector3(0, .8, 0))
			etqs[id].visible = r.visible
	esc.ralear(regs.values().map(func(r): return Escenario.casilla(r.position)), Vector2i(0, 1), delta)
	if not _con_teclas:
		cursor = casilla_del_mouse() if get_viewport().gui_get_hovered_control() == null else Vector2i(-1, -1)
	var vale := Reglas.adentro(cursor) and not ocupado
	if not vale:
		_apunta_a = Vector2i(-9, -9)
		_quitar_puntero()
		_pinta_caja.visible = false
		return
	if cursor != _apunta_a or not is_instance_valid(_puntero):
		_apunta_a = cursor
		_quitar_puntero()
		_puntero = zona([cursor], Color(1, .95, .7, .28))
	var t := pista(cursor)
	if t == "":
		t = _que_pasa(cursor)
	_pinta_caja.visible = t != ""
	if t:
		if _pinta.text != t:
			_pinta.text = t
			_pinta_caja.reset_size()
		var q := en_pantalla(Escenario.centro(cursor) + Vector3(0, .3, 0)) + Vector2(44, -30)
		_pinta_caja.position = q.clamp(Vector2(10, 90), hud.size - _pinta_caja.size - Vector2(10, 110))


func _que_pasa(c: Vector2i) -> String:
	var o := est.en(c)
	if o == null:
		return ""
	var t := "%s, %d hombres" % [Reglas.TIPOS[o.tipo].nombre, o.hombres]
	if o.bando == 1 and elegida and fase == "jugador":
		var m := est.mejor_ataque(elegida, o, alcanza)
		if m:
			var q := est.prevision(elegida, o, m.modo == "choque", m.desde)
			t += "\n%s: caen %s" % ["Al choque" if m.modo == "choque" else "Disparo", Interfaz.rango(q.min, q.max)]
			t += "\nPerdés %s" % Interfaz.rango(q.resp_min, q.resp_max) if q.contesta else "\nNo contestan"
			if q.huye: t += "\nHuyen seguro"
			elif q.puede_huir: t += "\nPueden huir"
	return t
