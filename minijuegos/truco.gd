extends "res://minijuegos/base.gd"
## Truco argentino mano a mano, sin flor, en el fogón. El rival miente, y cada uno tiene su maña.

const Naipe := preload("res://minijuegos/naipe.gd")
const Cuerpos_ := preload("res://scripts/cuerpos.gd")
const CANTOS := ["", "Truco", "Quiero retruco", "Quiero vale cuatro"]
const TANTO := {envido = 2, real = 3, falta = 0}
const DICE := {envido = "¡Envido!", real = "¡Real envido!", falta = "¡Falta envido!"}
const RIVALES := [
	{nombre = "El sargento", tipo = "S", pelaje = 0, cat = 0, miente = .13, sube = .0, bien = "t_bigote", mal = "t_costado",
		mana = "Cuando tiene buenas cartas se toca el bigote. Cuando miente mira para el costado.",
		frases_bien = ["Ajá…", "Mirá qué lindo."], frases_mal = ["¿Viste qué noche?", "Hace frío, ¿no?"], nota = "Se le nota todo. Ideal para empezar."},
	{nombre = "Güemes", tipo = "J", pelaje = 20, cat = 2, miente = .22, sube = .04, bien = "t_fijo", mal = "t_rie",
		mana = "Cuando miente se ríe. Si te mira fijo y callado, tiene con qué.",
		frases_bien = ["…", "Pensalo bien, amigo."], frases_mal = ["¡Ja! ¿Se anima?", "¡Mire que esta es mía!"], nota = "Canta seguido y se divierte mintiendo."},
	{nombre = "El forastero", tipo = "V", pelaje = 13, cat = 1, miente = .17, sube = .02, bien = "t_sombrero", mal = "t_piensa",
		mana = "Si se lleva la mano a la frente, tiene buenas cartas. Si se rasca la barba, está inventando.",
		frases_bien = ["Usted dirá.", "No hay apuro."], frases_mal = ["A ver, a ver…", "Déjeme pensar…"], nota = "Habla poco. A veces te engaña hasta con la maña."},
]
const FIRMEZA := [.95, .87, .72]  # cuánto se puede confiar en la maña, según la dificultad

signal _elegida(que: Variant)

var ronda := 0  # cambia en cada partida: lo que quedó esperando de la anterior se abandona
var meta := 15
var puntos := [0, 0]
var mano := 0
var cartas: Array = [[], []]
var repartidas: Array = [[], []]
var jugadas: Array = [[], []]
var bazas: Array = []  # quién ganó cada una; -1 si fue parda
var valor := 1
var sube := -1  # quién puede subir el truco; -1, cualquiera
var hubo_envido := false
var dicho := -1  # los tantos que mostró el jugador
var turno := 0
var opciones := {}  # lo que el jugador puede hacer ahora
var riv: Dictionary
var otro: Dictionary
var mostrador: Control
var _naipes: Array = [[], []]
var _botones_: HBoxContainer
var _globo: PanelContainer
var _globo_dice: Label
var _tuyo: PanelContainer
var _tuyo_dice: Label
var _tabla: RichTextLabel
var _orden: PanelContainer
var _miente := false
var _explico := {}


func _init() -> void:
	titulo = "Truco en el fogón"
	de_que_va = "Truco de siempre, mano a mano y [b]sin flor[/b], a quince. El que tenés enfrente [b]miente[/b], pero cada uno tiene su maña: mirale la cara y las manos cuando canta, que algo se le escapa. Si no sabés jugar, [b]Practicar[/b] te lo explica carta por carta."
	teclas = [["Clic en una carta", "Jugarla. También 1, 2 y 3"], ["Botones de abajo", "Cantar, querer, no querer o irte al mazo"], ["Ayuda", "Muestra tus tantos y qué carta le gana a cuál"]]
	ajustes = [
		{id = "rival", nombre = "Contra", valores = RIVALES.map(func(r): return [r.nombre, r.nota])},
		{id = "ayuda", nombre = "Ayuda", valores = [["Sí", "Te muestra tus tantos y el orden de las cartas."], ["No", "Como en la mesa: de memoria."]]},
		{id = "largo", nombre = "Partida", valores = [["A 15", "La de siempre: unos cinco minutos."], ["Corta, a 7", "Un par de minutos."]]}]


func armar() -> void:
	campo_libre([".............", ".............", ".............", ".............", ".............", ".............", ".............", "............."], "lomas", "tarde")
	_anochecer()
	despejar(Rect2(-1.6, -1.8, 3.2, 3.4), 1)
	Utileria.fuego(campo, fx, piso(-.85, -.75), .42)
	var l := OmniLight3D.new()
	l.light_color = Color("ffae5a")
	l.light_energy = 1.0
	l.omni_range = 3.2
	l.shadow_enabled = true
	campo.add_child(l)
	l.position = piso(-.75, .0) + Vector3(0, .62, .1)
	var f := OmniLight3D.new()  # el reflejo del fuego en la cara, que es lo que hay que mirar
	f.light_color = Color("ffbe7a")
	f.light_energy = 1.2 if Opciones.alta() else .55
	f.omni_range = 1.3
	campo.add_child(f)
	f.position = piso(-.28, -.05) + Vector3(0, .5, 0)
	# El cajón de munición que hace de mesa
	cosa(Figuras.pedir("mini_cajon", func(k: Figuras.Pieza):
		k.caja(.62, .035, .36, Color("7c5a34"), Vector3(0, .232, 0))
		for i in 3:
			k.caja(.60, .062, .33, Color("6b4b2a") if i % 2 else Color("76542f"), Vector3(0, .035 + i * .07, 0))
		for x: float in [-.25, .25]:
			k.caja(.04, .215, .35, Color("543a20"), Vector3(x, .108, 0))), 0, -.05)
	for x: Array in [[-1.35, -1.25, 60, "quieto"], [-1.0, -1.6, 25, "quieto"], [.75, -1.5, -20, "quieto"], [1.15, -1.2, -50, "quieto"], [.3, -2.0, 0, "quieto"]]:
		poner("I" if x[0] < 1 else "V", 0, x[0], x[1], x[2], x[3], 4, 2)
	cosa(Utileria.carpa(), 1.9, -3.0, -.4, Vector3.ONE * .5)
	cosa(Utileria.carpa(), -2.3, -3.2, .5, Vector3.ONE * .5)
	mirar(1, Vector3(.0, .56, .40), Vector3(0, .37, -.62), Vector3.INF, Vector3.INF, 46)
	# La mesa, dibujada
	mostrador = Control.new()
	mostrador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(mostrador)
	mostrador.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.move_child(mostrador, 0)
	_botones_ = HBoxContainer.new()
	_botones_.add_theme_constant_override("separation", 10)
	hud.add_child(_botones_)
	_botones_.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_botones_.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_botones_.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_botones_.offset_bottom = -16
	_globo = _hacer_globo(Color("f3e8cd"))
	_globo_dice = _globo.get_child(0)
	_tuyo = _hacer_globo(Color("cfe0f2"))
	_tuyo_dice = _tuyo.get_child(0)
	_orden = PanelContainer.new()
	_orden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_orden)
	_orden.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_orden.position = Vector2(22, 84)
	_tabla = _rico(262, 18)
	_orden.add_child(_tabla)
	_sargento.offset_bottom = -346


func _hacer_globo(c: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(16)
	s.border_color = Color("3b2a1a")
	s.set_border_width_all(2)
	s.content_margin_left = 20; s.content_margin_right = 20
	s.content_margin_top = 9; s.content_margin_bottom = 11
	p.add_theme_stylebox_override("panel", s)
	p.add_child(_rotulo("", 27, Color("24170e"), Interfaz.NEGRITA))
	hud.add_child(p)
	p.visible = false
	return p


func comenzar() -> void:
	ronda += 1
	riv = RIVALES[ajuste("rival")] if not practica else RIVALES[0]
	meta = 7 if practica or ajuste("largo") == 1 else 15
	puntos = [0, 0]
	mano = 0
	_explico = {}
	if otro:
		sacar(otro)
	otro = poner(riv.tipo, 0, 0, -.62, 0, "quieto", riv.pelaje, riv.cat)
	# De la mesa hacen falta las posturas de los generales; el que no lo es usa las suyas
	otro.m.set_meta("grupo", "J")
	# Sus tres cartas, en la mano izquierda
	var abanico := Node3D.new()
	otro.m.add_child(abanico)
	abanico.position = Vector3(.07, .705, .235)
	for i in 3:
		var q := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(.052, .08, .003)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("5e2219") if i % 2 else Color("6d2a1f")
		b.material = mat
		q.mesh = b
		abanico.add_child(q)
		q.rotation = Vector3(-.25, 0, (1 - i) * .3)
		q.position = Vector3((i - 1) * .026, -absf(i - 1) * .008, i * .004)
	otro.abanico = abanico
	_gesto("t_mano")
	_ayudar()
	_globo.visible = false
	_tuyo.visible = false
	_tablero()
	if practica:
		dice("El truco se juega con tres cartas cada uno. Gana la mano el que gana dos de las tres vueltas. A la izquierda está el orden: la de más arriba le gana a las de abajo.")
	_partida(ronda)


func _gesto(p: String) -> void:
	posar(otro, p)


func _ayudar() -> void:
	_orden.visible = practica or ajuste("ayuda") == 0
	_tabla.text = "[color=#f7e3b0][b]Qué carta gana[/b][/color]\n1 de espada\n1 de basto\n7 de espada\n7 de oro\nlos 3\nlos 2\n1 de oro y de copa\n12, 11 y 10\n7 de basto y de copa\n6, 5 y 4\n\n[color=#f7e3b0][b]Envido[/b][/color]\nDos del mismo palo:\n20 más las dos cartas.\n10, 11 y 12 valen cero."
	_orden.reset_size()


# --- Las cuentas ---

static func fuerza(c: Vector2i) -> int:
	match c:
		Vector2i(0, 1): return 14
		Vector2i(1, 1): return 13
		Vector2i(0, 7): return 12
		Vector2i(2, 7): return 11
	return {3: 10, 2: 9, 1: 8, 12: 7, 11: 6, 10: 5, 7: 4, 6: 3, 5: 2, 4: 1}[c.y]


static func tantos(m: Array) -> int:
	var r := 0
	for i in m.size():
		var a: int = m[i].y if m[i].y < 10 else 0
		r = maxi(r, a)
		for j in i:
			if m[i].x == m[j].x:
				r = maxi(r, 20 + a + (m[j].y if m[j].y < 10 else 0))
	return r


## Quién ganó la mano: 0, 1 o -1 si falta jugar.
static func ganador(b: Array, de_mano: int) -> int:
	var g := [b.count(0), b.count(1)]
	if b.size() >= 2:
		if g[0] == 2 or g[1] == 2:
			return 0 if g[0] == 2 else 1
		if b[0] == -1 and b[1] != -1:
			return b[1]
		if b[1] == -1 and b[0] != -1:
			return b[0]
	if b.size() == 3:
		if b[2] != -1:
			return b[2]
		return b[0] if b[0] != -1 else de_mano
	return -1


static func mazo() -> Array:
	var m := []
	for p in 4:
		for n: int in [1, 2, 3, 4, 5, 6, 7, 10, 11, 12]:
			m.append(Vector2i(p, n))
	return m


## Para el que juega: con qué probabilidad gana y cuál le conviene, probando manos posibles del otro.
func _pensar(quien: int, muestras := 36) -> Dictionary:
	var propias: Array = cartas[quien]
	var ajenas := mazo()
	for c in propias + jugadas[0] + jugadas[1]:
		ajenas.erase(c)
	var n: int = cartas[1 - quien].size()
	var ya := bazas.map(func(x): return x if x == -1 else 0 if x == quien else 1)
	var suma := {}
	var total := 0.0
	var hechas := 0
	for i in muestras * 3:
		if hechas >= muestras:
			break
		ajenas.shuffle()
		var ellas := ajenas.slice(0, n)
		if quien == 1 and dicho >= 0 and i < muestras * 2 and tantos(ellas + jugadas[0]) != dicho and nivel > 0:
			continue
		hechas += 1
		if jugadas[quien].size() > jugadas[1 - quien].size():  # ya jugué: le toca al otro
			var peor := 1.0
			for d in ellas:
				var e := ellas.duplicate()
				e.erase(d)
				peor = minf(peor, _baza(propias, e, ya, jugadas[quien][-1], d, mano == quien))
			total += peor
			continue
		var mesa: Variant = null
		if jugadas[1 - quien].size() > jugadas[quien].size():
			mesa = jugadas[1 - quien][-1]
		var mejor := -1.0
		for c in propias:
			var r := _supone(propias, ellas, ya, c, mesa, mano == quien)
			suma[c] = suma.get(c, 0.0) + r + fuerza(c) * -.0004
			mejor = maxf(mejor, r)
		total += mejor
	var cual: Vector2i = propias[0] if propias else Vector2i(-1, -1)
	for c in propias:
		if suma.get(c, 0.0) > suma.get(cual, 0.0):
			cual = c
	return {p = total / maxi(1, hechas), carta = cual}


## Juego c; mesa es la carta del otro si ya jugó. Devuelve 1 si termino ganando. En las bazas, 0 soy yo.
func _supone(yo_: Array, el: Array, b: Array, c: Vector2i, mesa: Variant, soy_mano: bool) -> float:
	var a := yo_.duplicate()
	a.erase(c)
	if mesa == null:
		var peor := 1.0
		for d in el:
			var e := el.duplicate()
			e.erase(d)
			peor = minf(peor, _baza(a, e, b, c, d, soy_mano))
			if peor <= 0:
				break
		return peor
	return _baza(a, el, b, c, mesa, soy_mano)


func _baza(a: Array, e: Array, ya: Array, c: Vector2i, d: Vector2i, soy_mano: bool) -> float:
	var f := fuerza(c) - fuerza(d)
	var b := ya + [0 if f > 0 else 1 if f < 0 else -1]
	var g := ganador(b, 0 if soy_mano else 1)
	if g >= 0:
		return 1.0 - g
	if a.is_empty() or e.is_empty():
		return .5
	var empiezo := f > 0 or f == 0 and soy_mano
	var mejor := 0.0
	if empiezo:
		for x in a:
			mejor = maxf(mejor, _supone(a, e, b, x, null, soy_mano))
		return mejor
	# Empieza el otro: elige lo peor para mí, y contesto lo mejor
	var peor := 1.0
	for y in e:
		var r := e.duplicate()
		r.erase(y)
		mejor = 0.0
		for x in a:
			mejor = maxf(mejor, _supone(a, r, b, x, y, soy_mano))
		peor = minf(peor, mejor)
	return peor


# --- La partida ---

func _partida(id: int) -> void:
	await _pausa(.5)
	while id == ronda and puntos[0] < meta and puntos[1] < meta:
		await _una_mano(id)
		if id != ronda:
			return
		mano = 1 - mano
		if puntos[0] < meta and puntos[1] < meta:
			await _pausa(1.5)
	if id != ronda:
		return
	var g: bool = puntos[0] >= meta
	_hablar("Bien jugado." if g else "Otra vez será.")
	_gesto("t_mano" if g else "t_rie")
	fin(g, "Ganaste la partida" if g else "Te ganó %s" % riv.nombre, "Terminaron [b]%d a %d[/b].\n\n[b]La maña de %s:[/b] %s" % [puntos[0], puntos[1], riv.nombre, riv.mana],
		"en el fogón se juega por raciones, por un caballo o por un dato del camino. Nunca se pierde nada importante." if g else "perdés lo apostado, que es poco, y la tropa se ríe un rato.", 1.6)


func _pausa(t: float) -> void:
	# Con la pausa puesta, esta espera también se detiene
	await get_tree().create_timer(t, false).timeout


func _una_mano(id: int) -> void:
	var m := mazo()
	m.shuffle()
	cartas = [m.slice(0, 3), m.slice(3, 6)]
	repartidas = [cartas[0].duplicate(), cartas[1].duplicate()]
	jugadas = [[], []]
	bazas = []
	valor = 1
	sube = -1
	hubo_envido = false
	dicho = -1
	turno = mano
	_globo.visible = false
	_tuyo.visible = false
	_gesto("t_mano")
	_repartir()
	_tablero()
	toca("vuelta", -4)
	await _pausa(.8)
	if id != ronda:
		return
	if practica and not _explico.has("envido"):
		_explico.envido = 1
		dice("Antes de tirar la primera carta se puede cantar envido: gana el que tenga más tantos. Tenés %d. De 27 para arriba conviene cantar. Si no, tocá una carta para jugarla." % tantos(cartas[0]))
	while id == ronda:
		await _pedir(turno, "turno")
		if id != ronda:
			return
		match _hecho.que:
			"carta":
				_tirar(turno, _hecho.carta)
				await _pausa(.75)
				if id != ronda:
					return
				if jugadas[0].size() == jugadas[1].size():
					var f: int = fuerza(jugadas[0][-1]) - fuerza(jugadas[1][-1])
					bazas.append(0 if f > 0 else 1 if f < 0 else -1)
					turno = 0 if f > 0 else 1 if f < 0 else mano
					_marcar()
					var g := ganador(bazas, mano)
					if g >= 0:
						await _pausa(.5)
						if id == ronda:
							_sumar(g, valor, "Ganaste la mano" if g == 0 else "Se la lleva %s" % riv.nombre)
							await _pausa(1.2)
						return
					await _pausa(.45)
				else:
					turno = 1 - turno
			"envido":
				if not await _envido(id, turno, _hecho.canto):
					return
			"truco":
				if not await _truco(id, turno):
					return
			"mazo":
				_sumar(1 - turno, valor, "Te fuiste al mazo" if turno == 0 else "%s se va al mazo" % riv.nombre)
				if turno == 1:
					_hablar("Me voy al mazo.")
				await _pausa(1.2)
				return


var _hecho := {}

## Espera lo que hace uno de los dos. cuando: turno, truco (contestar) o envido (contestar).
func _pedir(quien: int, cuando: String, extra := {}) -> void:
	if quien == 0:
		opciones = {cuando = cuando}
		opciones.merge(extra)
		if cuando == "turno":
			opciones.envido = _se_puede_envido(0)
			opciones.truco = valor < 4 and sube != 1
		_poner_botones()
		_hecho = await _elegida
		opciones = {}
		_poner_botones()
	else:
		await _pausa(randf_range(.7, 1.5))
		_hecho = _decide(cuando, extra)


func _se_puede_envido(quien: int) -> bool:
	return not hubo_envido and bazas.is_empty() and jugadas[quien].is_empty() and valor == 1


func _truco(id: int, quien: int) -> bool:
	var pide := valor
	_cantar(quien, "¡%s!" % CANTOS[pide], pide)
	if practica and quien == 1 and not _explico.has("truco"):
		_explico.truco = 1
		dice("Te cantó truco: la mano pasa a valer dos. Si no querés, se lleva uno. Mirame la cara: si me toco el bigote tengo buenas cartas; si miro al costado, estoy mintiendo.")
	await _pedir(1 - quien, "truco", {pide = pide, puede_envido = pide == 1 and _se_puede_envido(1 - quien)})
	if id != ronda:
		return false
	match _hecho.que:
		"quiero":
			_cantar(1 - quien, "¡Quiero!")
			valor = pide + 1
			sube = 1 - quien
			_tablero()
			await _pausa(.8)
			return id == ronda
		"no":
			_cantar(1 - quien, "No quiero")
			_sumar(quien, pide, "No quisiste" if quien == 1 else "%s no quiso" % riv.nombre)
			await _pausa(1.4)
			return false
		"truco":
			valor = pide + 1
			sube = 1 - quien
			_tablero()
			return await _truco(id, 1 - quien)
		"envido":  # el envido está primero
			if not await _envido(id, 1 - quien, _hecho.canto):
				return false
			return await _truco(id, quien)
	return false


func _envido(id: int, quien: int, canto: String) -> bool:
	hubo_envido = true
	var cantos := [canto]
	while true:
		_cantar(quien, DICE[cantos[-1]], -1)
		if practica and quien == 1 and not _explico.has("canto"):
			_explico.canto = 1
			dice("Te cantó envido. Si querés, se comparan los tantos y el que tiene más suma dos. Si no querés, suma uno. Vos tenés %d." % tantos(repartidas[0]))
		await _pedir(1 - quien, "envido", {cantos = cantos, vale = _vale(cantos)})
		if id != ronda:
			return false
		if _hecho.que == "envido":
			cantos.append(_hecho.canto)
			quien = 1 - quien
			continue
		if _hecho.que == "no":
			_cantar(1 - quien, "No quiero")
			_sumar(quien, _vale(cantos.slice(0, -1)) if cantos.size() > 1 else 1, "Envido no querido")
			await _pausa(1.1)
			break
		_cantar(1 - quien, "¡Quiero!")
		await _pausa(.9)
		if id != ronda:
			return false
		var t := [tantos(repartidas[0]), tantos(repartidas[1])]
		var g := mano if t[0] == t[1] else 0 if t[0] > t[1] else 1
		dicho = t[0] if g == 0 or mano == 0 else -1
		_cantar(mano, "%d" % t[mano])
		await _pausa(1.0)
		if id != ronda:
			return false
		_cantar(1 - mano, "%d son mejores" % t[1 - mano] if g != mano else "Son buenas")
		await _pausa(.9)
		if id != ronda:
			return false
		_sumar(g, _vale(cantos), "El envido es tuyo" if g == 0 else "El envido se lo lleva %s" % riv.nombre)
		await _pausa(1.2)
		break
	_gesto("t_mano")
	return id == ronda and puntos[0] < meta and puntos[1] < meta


func _vale(cantos: Array) -> int:
	if "falta" in cantos:
		return meta - maxi(puntos[0], puntos[1])
	var n := 0
	for c: String in cantos:
		n += TANTO[c]
	return n


func _suben(cantos: Array) -> Array:
	if "falta" in cantos: return []
	if "real" in cantos: return ["falta"]
	return ["envido", "real", "falta"] if cantos.size() == 1 else ["real", "falta"]


# --- El rival ---

func _decide(cuando: String, x: Dictionary) -> Dictionary:
	var flojo: float = [.14, .06, .02][nivel]
	var k := _pensar(1)
	var p: float = clampf(k.p + randf_range(-flojo, flojo), 0, 1)
	var t := tantos(repartidas[1])
	var urge := .08 if puntos[0] >= meta - 2 else 0.0
	var miente: float = riv.miente * [.7, 1.0, 1.25][nivel] + urge
	_miente = false
	match cuando:
		"turno":
			if _se_puede_envido(1):
				if t >= 31 and randf() < .45: return {que = "envido", canto = "real"}
				if t >= 27 and randf() < .85 or t >= 25 and randf() < .3: return {que = "envido", canto = "envido"}
				if t < 25 and randf() < miente * .7:
					_miente = true
					return {que = "envido", canto = "envido"}
			if valor < 4 and sube != 0:
				var pide: float = [.66, .76, .86][valor - 1] - riv.sube
				# Con buenas en la primera vuelta a veces se las guarda
				if p > pide and not (bazas.is_empty() and randf() < .4): return {que = "truco"}
				if p < .42 and randf() < miente * [1.0, .45, .15][valor - 1] and (bazas.size() > 0 or jugadas[0].size() > 0 or randf() < .4):
					_miente = true
					return {que = "truco"}
			if nivel == 0 and randf() < .22: return {que = "carta", carta = cartas[1].pick_random()}
			return {que = "carta", carta = k.carta}
		"truco":
			if x.get("puede_envido") and (t >= 28 or t < 24 and randf() < miente * .4):
				_miente = t < 24
				return {que = "envido", canto = "envido"}
			var pide: int = x.pide
			if pide < 3 and p > .84 + .04 * pide and randf() < .7: return {que = "truco"}
			if pide < 3 and p < .3 and randf() < miente * .25:
				_miente = true
				return {que = "truco"}
			var quiere: float = [.42, .5, .56][pide - 1] - urge * 2 - riv.sube
			return {que = "quiero" if p > quiere or puntos[0] + pide >= meta else "no"}
		_:
			var vale: int = x.vale
			var c: Array = x.cantos
			var sube_ := _suben(c)
			if t >= 32 and "falta" in sube_ and randf() < .5: return {que = "envido", canto = "falta"}
			if t >= 30 and "real" in sube_ and randf() < .5: return {que = "envido", canto = "real"}
			if t >= 28 and "envido" in sube_ and randf() < .4: return {que = "envido", canto = "envido"}
			var hace := 26 if vale <= 2 else 28 if vale <= 5 else 30
			return {que = "quiero" if t + randi_range(-1, 1) >= hace else "no"}


# --- Lo que se ve ---

func _cantar(quien: int, t: String, pesa := 0) -> void:
	if quien == 0:
		_tuyo_dice.text = t
		_tuyo.reset_size()
		_tuyo.visible = true
		_tuyo.position = Vector2(hud.size.x * .5 - 311, hud.size.y - 396)
		_globo.visible = false
	else:
		_tuyo.visible = false
		var f := ""
		if pesa != 0:
			# Se le escapa la maña… casi siempre la que corresponde
			var mal := _miente
			if randf() > FIRMEZA[nivel]:
				mal = not mal
			_gesto(riv.mal if mal else riv.bien)
			f = (riv.frases_mal if mal else riv.frases_bien).pick_random()
		_hablar(t + ("\n" + f if f else ""))
	son.tocar("clic")


func _hablar(t: String) -> void:
	_globo_dice.text = t
	_globo.reset_size()
	_globo.visible = true
	_globo.position = Vector2(hud.size.x * .5 + 175, 230)


func _sumar(quien: int, n: int, t: String) -> void:
	puntos[quien] = mini(meta, puntos[quien] + n)
	gritar("%s: %s%d" % [t, "+" if quien == 0 else "+", n], Interfaz.VERDE if quien == 0 else Interfaz.COLORADO, 1.3)
	son.tocar("clic")
	_tablero()


func _palitos(n: int) -> String:
	var r := ""
	for i in n / 5:
		r += "[s]||||[/s]  "
	return r + "|".repeat(n % 5)


func _tablero() -> void:
	estado("[b]Vos: %d[/b]   %s\n[b]%s: %d[/b]   %s\n[color=#b9a37c]A %d. La mano vale %d%s.[/color]\n[color=#b9a37c]Es mano %s.[/color]" % [
		puntos[0], _palitos(puntos[0]), riv.nombre, puntos[1], _palitos(puntos[1]), meta, valor, ["", "", ", truco", ", retruco", ", vale cuatro"][valor], "vos" if mano == 0 else riv.nombre])


func _lugar(quien: int, i: int) -> Vector2:
	var c := hud.size.x / 2
	return Vector2(c - 311 + (i - 1) * 152, hud.size.y - 318) if quien == 0 else Vector2(c - 45 + (i - 1) * 66, 32)


func _repartir() -> void:
	for l in _naipes:
		for n in l:
			n.queue_free()
	_naipes = [[], []]
	for x in otro.abanico.get_children():
		x.visible = true
	for i in 3:
		for q in 2:
			var n := Naipe.new(cartas[q][i], q == 1, 142.0 if q == 0 else 72.0)
			mostrador.add_child(n)
			_naipes[q].append(n)
			n.position = Vector2(hud.size.x / 2, hud.size.y * .42)
			var w := n.create_tween()
			w.tween_interval(i * .1)
			w.tween_property(n, "position", _lugar(q, i), .25).set_ease(Tween.EASE_OUT)
			if q == 0:
				n.gui_input.connect(func(ev: InputEvent):
					if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
						jugar(n))
				n.mouse_entered.connect(func(): _alzar(n, true))
				n.mouse_exited.connect(func(): _alzar(n, false))
			else:
				n.mouse_filter = Control.MOUSE_FILTER_IGNORE
				n.rotation = (i - 1) * .08
	_apagar()


func _alzar(n: Control, si: bool) -> void:
	if n.has_meta("en_la_mesa"):
		return
	n.brilla = si and opciones.get("cuando") == "turno"
	n.queue_redraw()
	n.create_tween().tween_property(n, "position:y", _lugar(0, 0).y - (18 if n.brilla else 0), .1)


func _apagar() -> void:
	for n in _naipes[0]:
		if not n.has_meta("en_la_mesa"):
			n.apagada = opciones.get("cuando") != "turno"
			n.queue_redraw()


## La jugada del que está en la pantalla.
func jugar(n: Control) -> void:
	if opciones.get("cuando") != "turno" or n.has_meta("en_la_mesa"):
		return
	_elige({que = "carta", carta = Vector2i(n.palo, n.numero)})


func _elige(x: Dictionary) -> void:
	if not opciones.is_empty() and jugando and not pausado:
		opciones = {}
		if practica:
			dice("")
		_elegida.emit(x)


func _tirar(quien: int, c: Vector2i) -> void:
	cartas[quien].erase(c)
	jugadas[quien].append(c)
	_globo.visible = false
	_tuyo.visible = false
	var n: Control
	for x in _naipes[quien]:
		if x.palo == c.x and x.numero == c.y:
			n = x
	n.set_meta("en_la_mesa", true)
	n.tapada = false
	n.brilla = false
	n.apagada = false
	n.queue_redraw()
	n.move_to_front()
	var i: int = jugadas[quien].size() - 1
	var a := Vector2(hud.size.x / 2 + 330 + (i - 1) * 150 + (14 if quien == 0 else -14), hud.size.y - (190 if quien == 0 else 262))
	var w := n.create_tween().set_parallel()
	n.pivot_offset = n.size / 2
	var escala_ := 104.0 / n.size.x
	w.tween_property(n, "position", a - n.size / 2, .22).set_ease(Tween.EASE_OUT)
	w.tween_property(n, "scale", Vector2.ONE * escala_, .22)
	w.tween_property(n, "rotation", randf_range(-.12, .12), .22)
	toca("carta", -2)
	if quien == 1:
		otro.abanico.get_child(cartas[1].size()).visible = false
		posar(otro, "t_tira")
		get_tree().create_timer(.6, false).timeout.connect(func():
			if otro.pose == "t_tira": _gesto("t_mano"))
	if practica and bazas.is_empty() and jugadas[0].size() == 1 and not _explico.has("vuelta"):
		_explico.vuelta = 1
		dice("La carta más alta gana la vuelta y el que gana sale en la que sigue. Si empatan es parda, y gana el que gane la otra.")


## Oscurece la carta que perdió la vuelta.
func _marcar() -> void:
	var b: int = bazas[-1]
	for q in 2:
		for n in _naipes[q]:
			if Vector2i(n.palo, n.numero) == jugadas[q][-1]:
				n.apagada = b == 1 - q
				n.brilla = b == q
				n.queue_redraw()
	if b == -1:
		gritar("Parda", Interfaz.CLARO, .7)


func _poner_botones() -> void:
	for b in _botones_.get_children():
		_botones_.remove_child(b)
		b.queue_free()
	_apagar()
	if opciones.is_empty():
		return
	var l := []
	var no := Color("5b2a22")
	var si := Color("2f4a24")
	match opciones.cuando:
		"turno":
			if opciones.envido:
				l += [["Envido", "vale 2", {que = "envido", canto = "envido"}], ["Real envido", "vale 3", {que = "envido", canto = "real"}], ["Falta envido", "vale %d" % _vale(["falta"]), {que = "envido", canto = "falta"}]]
			if opciones.truco:
				l.append([CANTOS[valor].trim_prefix("Quiero ").capitalize(), "vale %d" % (valor + 1), {que = "truco"}, Color("6b4a16")])
			l.append(["Al mazo", "abandonar", {que = "mazo"}, no])
		"truco":
			var pide: int = opciones.pide
			l = [["Quiero", "por %d" % (pide + 1), {que = "quiero"}, si], ["No quiero", "pierdo %d" % pide, {que = "no"}, no]]
			if pide < 3:
				l.append([CANTOS[pide + 1], "por %d" % (pide + 2), {que = "truco"}, Color("6b4a16")])
			if opciones.puede_envido:
				l.append(["Envido", "va primero", {que = "envido", canto = "envido"}])
		"envido":
			var antes: int = _vale(opciones.cantos.slice(0, -1)) if opciones.cantos.size() > 1 else 1
			l = [["Quiero", "por %d" % opciones.vale, {que = "quiero"}, si], ["No quiero", "pierdo %d" % antes, {que = "no"}, no]]
			for c: String in _suben(opciones.cantos):
				l.append([DICE[c].trim_prefix("¡").trim_suffix("!"), "por %d" % _vale(opciones.cantos + [c]), {que = "envido", canto = c}])
	for x: Array in l:
		var b := boton_tecla(x[0], x[1], _elige.bind(x[2]), x[3] if x.size() > 3 else Color("3a281c"))
		_luces.erase(x[0])
		b.get_parent().remove_child(b)
		b.custom_minimum_size.x = 138
		_botones_.add_child(b)
	if practica or ajuste("ayuda") == 0:
		var t := _rotulo("Tus tantos: %d" % tantos(repartidas[0]), 22, Color("ffe08a"), Interfaz.NEGRITA)
		if _se_puede_envido(0) or opciones.cuando == "envido":
			_botones_.add_child(t)
			_botones_.move_child(t, 0)


func tecla(ev: InputEvent) -> void:
	var k := apretada(ev)
	if k >= KEY_1 and k <= KEY_3 and _naipes[0].size() == 3:
		jugar(_naipes[0][k - KEY_1])


func _exit_tree() -> void:
	ronda += 1
	super()
