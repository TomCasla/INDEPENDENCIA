extends "res://minijuegos/base.gd"
## El duelo: tres ataques y tres defensas, y el rival avisa con el cuerpo por dónde va a tirar.
## Gana el que hace recular al otro hasta su bandera.

enum {CABEZA, MEDIO, PIERNAS}
const HUECO := .60  # entre los dos
const PASO_X := .27  # lo que se corren por cada punto de ventaja
const TOPE := 5.0
const DEFENSAS := ["d_agacha", "d_desvia", "d_salta"]
const TECLA_DEF := ["S", "A", "W"]
const TECLA_ATQ := ["↑", "→", "↓"]
const NOMBRE_ATQ := ["a la cabeza", "la estocada", "a las piernas"]
const NOMBRE_DEF := ["agachate", "desviá", "saltá"]
## prep: lo que tarda en salir el golpe. empuje: cuánto hace recular. abre: cuánto queda regalado el rival si te defendés bien.
const ARMAS := [
	{nombre = "Sable liviano", prep = .23, empuje = 1.0, abre = .85, doble = true},
	{nombre = "Sable pesado", prep = .40, empuje = 1.7, abre = 1.35},
	{nombre = "Facón y poncho", prep = .29, empuje = 1.1, abre = 1.1, tierra = true},
]
## amaga: cuántas veces cambia el golpe a mitad de camino. defiende: cuánto para. cree: cuánto se come tus amagos.
const RIVALES := [
	{nombre = "Olañeta", persona = 3, amaga = .5, defiende = .42, cree = .45, pausa = [.8, 1.5], sigue = .15, contra = .4},
	{nombre = "La Serna", persona = 4, amaga = .08, defiende = .75, cree = .85, pausa = [1.9, 3.0], sigue = .0, contra = .95},
	{nombre = "Valdés", persona = 5, amaga = .1, defiende = .25, cree = .5, pausa = [.3, .8], sigue = .55, contra = .3},
	{nombre = "El cabecilla", persona = -1, amaga = .25, defiende = .4, cree = .65, pausa = [.7, 1.5], sigue = .2, contra = .4},
]
const PREP := [.95, .66, .47]

var yo := {}
var el := {}
var arma := {}
var riv := {}
var ventaja := 0.0
var _x := 0.0
var espera := 1.0
var ultimo := -1
var repite := 0
var enganado := 0.0
var fichado := 0.0  # cuántos amagos te vio: cada vez se los cree menos
var tierra := false
var barra: Barra
var pista: Label
var clase := 0  # en qué parte de la práctica va
var bien := 0
var _gente: Array[Dictionary] = []


class Barra extends Control:
	var v := 0.0
	var de := ["Vos", ""]
	var letra: Font

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r.grow(3), Color("0c0806", .9))
		var x := size.x * (.5 + v / 10.0)
		draw_rect(Rect2(0, 0, x, size.y), Color("2562b4"))
		draw_rect(Rect2(x, 0, size.x - x, size.y), Color("a52d28"))
		for i in range(1, 10):
			draw_line(Vector2(size.x * i / 10, 0), Vector2(size.x * i / 10, size.y), Color(0, 0, 0, .28), 1)
		draw_line(Vector2(size.x / 2, -4), Vector2(size.x / 2, size.y + 4), Color("f7e3b0", .8), 2)
		draw_rect(Rect2(x - 3, -5, 6, size.y + 10), Color("ffe08a"))
		draw_string(letra, Vector2(12, size.y - 9), de[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
		draw_string(letra, Vector2(0, size.y - 9), de[1], HORIZONTAL_ALIGNMENT_RIGHT, size.x - 12, 21, Color.WHITE)


func _init() -> void:
	titulo = "Duelo"
	de_que_va = "Hacé recular al rival hasta su bandera. [b]Mirale el cuerpo[/b]: antes de cada golpe se arma, y ahí tenés que elegir la defensa justa. Si te defendés bien queda abierto un instante: ese es tu momento. Si atacás sin que esté abierto, puede pararte."
	teclas = [["W   A   S", "Defenderte: saltar (piernas), desviar (estocada), agacharte (cabeza)"], ["↑   →   ↓", "Atacar: a la cabeza, estocada, a las piernas"],
		["Espacio", "Amagar: si se lo cree, tu próximo golpe entra seguro. Si repetís mucho, deja de creerte"], ["E", "Con el facón: tirarle tierra a los ojos, una sola vez"], ["Mouse", "También podés tocar los botones de abajo"]]
	ajustes = [
		{id = "rival", nombre = "Rival", valores = [["Olañeta", "Amaga mucho: empieza un golpe y termina con otro. No te apures."], ["La Serna", "Espera y contesta. Atacarlo de frente no sirve: amagale."], ["Valdés", "No para de atacar. Defendete y contestá."], ["El cabecilla", "Un bandido con facón. Hace de todo un poco."]]},
		{id = "arma", nombre = "Tu arma", valores = [["Sable liviano", "Rápido. La estocada pega dos veces. El rival se recupera antes."], ["Sable pesado", "Lento, pero hace recular casi el doble y tu defensa lo deja más abierto."], ["Facón y poncho", "Parejo, y una vez por duelo le tirás tierra a los ojos."]]},
	]


func armar() -> void:
	lugar("lomas", "tarde", false)
	for lado: float in [-1.0, 1.0]:
		var b := bandera(int(lado > 0), lado * (TOPE * PASO_X + .62), -.42, 1.02, .44)
		b.name = "bandera"
	Utileria.fuego(campo, fx, piso(-2.6, -1.9), .6)
	for i in 3:
		cosa(Utileria.carpa(), -3.2 + i * 3.1, -4.4 - (i % 2) * .5, .1 * (i - 1), Vector3.ONE * 1.1)
	barra = Barra.new()
	barra.letra = Interfaz.NEGRITA
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(barra)
	barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	barra.offset_left = -330; barra.offset_right = 330
	barra.offset_top = 40; barra.offset_bottom = 74
	pista = _rotulo("", 58, Color("ffe08a"), Interfaz.NEGRITA)
	pista.add_theme_color_override("font_outline_color", Color("140d09"))
	pista.add_theme_constant_override("outline_size", 12)
	pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(pista)
	boton_tecla("W", "Saltar", defender.bind(PIERNAS), Color("22405f"))
	boton_tecla("A", "Desviar", defender.bind(MEDIO), Color("22405f"))
	boton_tecla("S", "Agacharte", defender.bind(CABEZA), Color("22405f"))
	boton_tecla("Espacio", "Amagar", amagar)
	boton_tecla("↑", "A la cabeza", atacar.bind(CABEZA), Color("5f2a22"))
	boton_tecla("→", "Estocada", atacar.bind(MEDIO), Color("5f2a22"))
	boton_tecla("↓", "A las piernas", atacar.bind(PIERNAS), Color("5f2a22"))
	boton_tecla("E", "Tirar tierra", echar_tierra)
	mirar(1, Vector3(0, .56, 1.95), Vector3(0, .25, 0), Vector3.INF, Vector3.INF, 34)
	_publico()
	despejar(Rect2(-2.2, -.55, 4.4, 2.2), 1)


func _publico() -> void:
	for i in 26:
		var lado := -1.0 if i % 2 else 1.0
		var x := lado * (.22 + (i / 2) * .235) + azar.randf_range(-.04, .04)
		var bando := int(lado > 0)
		var g := poner("F" if i % 5 == 0 else "I", bando, x, -1.35 - (i % 3) * .24, azar.randf_range(-14, 14) - x * 9, "quieto", 0, 1 + i % 2)
		_gente.append(g)


## Un duelista: su cuerpo, el arma que lleva y en qué anda.
func _luchador(persona: int, bando: int, que_arma: int, lado: float) -> Dictionary:
	var m := MeshInstance3D.new()
	var p := Cuerpos.Cuerpo.new()
	p.fino = true
	if persona < 0:
		Cuerpos._bandido(p, "V", 1, 1)
	else:
		p.primer_plano = true
		Cuerpos._quien = Cuerpos.PERSONAJES[persona]
		Cuerpos._hombre(p, "J", bando, 2)
		Cuerpos._quien = {}
	_armar_de(p, que_arma, persona < 0)
	m.mesh = p.malla()
	m.material_override = Cuerpos.material()
	m.set_meta("cuerpo", ["J", bando, 0, 2, 0])
	m.set_meta("grupo", "J")
	m.set_meta("propio", .26)
	m.set_meta("fila", 0)
	campo.add_child(m)
	# El rival va espejado, para que siempre se le vea el brazo que pega
	m.scale = Vector3(-TAM if lado > 0 else TAM, TAM, TAM)
	m.rotation.y = -PI / 2 * lado
	var l := {m = m, lado = lado, facon = que_arma == 2, estado = "guardia", pose = "", t = 0.0, dura = 1.0, llega = 1.0, va = 0.0, va_a = 0.0, ataque = -1, def = -1, hasta = 0.0, sale = 0.0}
	poner_pose(l, "f_guardia" if l.facon else "d_guardia", 2.6)
	return l


## Le saca el sable que trae el modelo y le da el que corresponde, colgado del hueso del arma.
func _armar_de(p: Cuerpos.Cuerpo, cual: int, sin_sable: bool) -> void:
	const A := Poses.ARMA
	if not sin_sable:
		for i in p.v.size():
			if roundi(p.h[i * 4]) == A:
				if cual == 2:
					p.v[i] = Vector3.ZERO
				elif cual == 1:
					p.v[i] *= Vector3(1.4, 1.1 if p.v[i].y > 0 else 1.0, 1.55)
	if cual == 2:
		p.filo = .9
		p.tubo([[Vector3(0, .03, 0), .005, .014, Cuerpos.ACERO.lightened(.15), A], [Vector3(0, .2, 0), .005, .015, Cuerpos.ACERO.lightened(.15), A], [Vector3(0, .30, -.004), .001, .003, Cuerpos.ACERO.lightened(.15), A]], 6, false)
		p.filo = .2
		p.tubo([[Vector3(0, -.075, 0), .013, .015, Cuerpos.MADERA, A], [Vector3(0, .03, 0), .011, .013, Cuerpos.MADERA, A]], 7)
		p.filo = 0
		# El poncho enrollado en el antebrazo izquierdo, con un pedazo que cuelga
		var ante := Poses.reposo()[Poses.ANTE_I]
		var rojo := Color("8e2f27")
		var pts := []
		for i in 6:
			var g := .058 + .008 * float(i % 2)
			pts.append([ante * Vector3(0, .0 + i * .028, 0), g, g, rojo if i % 2 else rojo.darkened(.25), Poses.ANTE_I])
		p.tubo(pts, 9)
		p.tubo([[ante * Vector3(.0, .07, .05), .05, .018, rojo, Poses.ANTE_I], [ante * Vector3(.02, .05, .17), .06, .012, rojo.darkened(.12), Poses.ANTE_I], [ante * Vector3(.03, .03, .27), .05, .008, rojo.darkened(.25), Poses.ANTE_I]], 7)


func comenzar() -> void:
	for l in [yo, el]:
		if l:
			l.m.queue_free()
	arma = ARMAS[ajuste("arma")]
	riv = RIVALES[ajuste("rival")]
	yo = _luchador(6, 0, ajuste("arma"), -1.0)
	el = _luchador(riv.persona, 1, 2 if riv.persona < 0 else 0, 1.0)
	barra.de = ["Vos", riv.nombre]
	ventaja = 0
	_x = 0
	espera = 1.6
	ultimo = -1
	enganado = 0
	fichado = 0
	tierra = arma.has("tierra")
	_luces["E"].visible = tierra
	clase = 0
	bien = 0
	pista.text = ""
	for g in _gente:
		posar(g, "quieto")
	if practica:
		espera = .8
		dice("Mirale el sable. Cuando lo levanta te va a tirar a la cabeza: agachate con S. Vamos despacio.")
	else:
		gritar("¡En guardia!", Interfaz.DORADO, .9)


# --- Las posturas ---

func poner_pose(l: Dictionary, pose: String, dura: float, llega := 0.0) -> void:
	l.pose = pose
	l.t = 0.0
	l.dura = dura
	l.llega = llega


func _mover(l: Dictionary, delta: float) -> void:
	l.t += delta
	l.va = move_toward(l.va, l.va_a, delta * (1.0 if l.va_a > 0 else .35))
	l.llega = minf(1, l.llega + delta / .09)
	var k: float = l.t / l.dura
	if l.pose in ["d_guardia", "f_guardia", "d_paso", "d_ciego", "festejo"]:
		k = fposmod(k, 1)
	else:
		k = minf(k, .999)
	Figuras.posar(l.m, l.pose, k, l.llega)
	var hacia: float = _x + l.lado * (.50 if yo.facon else HUECO) / 2 - l.lado * l.va
	var antes: float = l.m.position.x
	l.m.position = piso(hacia, 0)
	if l.estado == "guardia" and l.pose in ["d_guardia", "f_guardia"] and absf(hacia - antes) > .15 * delta and not l.facon:
		poner_pose(l, "d_paso", .5)
	elif l.pose == "d_paso" and absf(hacia - antes) < .02 * delta:
		_a_guardia(l)


func _a_guardia(l: Dictionary) -> void:
	l.estado = "guardia"
	l.ataque = -1
	l.def = -1
	poner_pose(l, "f_guardia" if l.facon else "d_guardia", 2.6)


# --- Lo que hace el jugador ---

func tecla(ev: InputEvent) -> void:
	match apretada(ev):
		KEY_W: defender(PIERNAS)
		KEY_A, KEY_D: defender(MEDIO)
		KEY_S: defender(CABEZA)
		KEY_UP: atacar(CABEZA)
		KEY_RIGHT, KEY_LEFT: atacar(MEDIO)
		KEY_DOWN: atacar(PIERNAS)
		KEY_SPACE: amagar()
		KEY_E: echar_tierra()


func defender(cual: int) -> void:
	if not jugando or not yo.estado in ["guardia", "defiende"] or yo.estado == "defiende" and (yo.t < .16 or yo.def == cual):
		return
	yo.estado = "defiende"
	yo.def = cual
	var dura := .55
	if el.estado == "arma":
		dura = maxf(dura, el.dura - el.t + .28)
	yo.hasta = dura
	poner_pose(yo, DEFENSAS[cual], dura)


func atacar(cual: int) -> void:
	if not jugando or yo.estado != "guardia":
		return
	if practica and clase < 3:
		return
	repite = repite + 1 if cual == ultimo else 0
	ultimo = cual
	_tirar(yo, cual, arma.prep)
	# El rival decide si la para
	if el.estado == "guardia" and enganado <= 0 and not practica:
		var p: float = riv.defiende * [.7, 1.0, 1.2][nivel] + repite * .2
		if azar.randf() < minf(p, .93):
			el.estado = "defiende"
			el.def = cual
			el.hasta = arma.prep + .3
			poner_pose.call_deferred(el, DEFENSAS[cual], arma.prep + .35)


func amagar() -> void:
	if not jugando or yo.estado != "guardia" or practica and clase < 4:
		return
	var cual := azar.randi() % 3
	yo.estado = "amaga"
	yo.hasta = .3
	poner_pose(yo, "d_prep_%d" % cual, .3)
	if not el.estado in ["guardia", "defiende"]:
		return
	if practica or azar.randf() < riv.cree * [1.1, 1.0, .85][nivel] * pow(.55, fichado):
		el.estado = "defiende"
		el.def = cual
		el.hasta = .62
		poner_pose(el, DEFENSAS[cual], .75)
		enganado = 1.35
		gritar("¡Se lo creyó!", Interfaz.VERDE, .5)
	else:
		espera = minf(espera, .12)
	fichado += 1


func echar_tierra() -> void:
	if not jugando or not tierra or not yo.estado in ["guardia"]:
		return
	tierra = false
	_luces["E"].visible = false
	yo.estado = "amaga"
	yo.hasta = .75
	poner_pose(yo, "d_tierra", .75)
	await get_tree().create_timer(.42, false).timeout
	if not jugando:
		return
	fx.nube(yo.m.position + Vector3(.22, .42, .02), 14, Color("a58a60"), .16, .9, Vector3(1.5, .1, 0), 16, .85)
	el.estado = "ciego"
	el.hasta = 2.6
	poner_pose(el, "d_ciego", .9)
	espera = 3.0
	enganado = 2.6
	gritar("¡Tierra a los ojos!", Interfaz.VERDE, .8)


# --- Los golpes ---

func _tirar(l: Dictionary, cual: int, prep: float) -> void:
	l.estado = "arma"
	l.ataque = cual
	l.sale = prep
	poner_pose(l, "d_prep_%d" % cual, prep)


func _pega(a: Dictionary, d: Dictionary) -> void:
	var mio: bool = a.lado < 0
	poner_pose(a, "d_tajo_%d" % a.ataque, .5, .6)
	a.estado = "tajo"
	a.hasta = .5
	toca("silbido", -6)
	a.va_a = .07
	if d.estado == "defiende" and d.def == a.ataque:
		if a.ataque == MEDIO:
			toca("acero", -2)
			chispazo(Vector3(_x, piso(_x, 0).y + .38, .05))
		else:
			toca("silbido", 0, .2)
		a.estado = "abierto"
		a.hasta = (arma.abre if not mio else .75) * [1.25, 1.0, .85][nivel]
		d.hasta = minf(d.hasta, d.t + .1)
		if mio:
			gritar("Te la paró", Interfaz.CLARO, .5)
			if azar.randf() < riv.contra:
				espera = .16
		else:
			enganado = maxf(enganado, a.hasta)
			gritar("¡Bien! Ahora vos", Interfaz.VERDE, .5)
			espera = a.hasta + .25
			if practica:
				_aprendio()
		return
	# Entró
	toca("golpe", -1)
	var fuerza: float = 1.0
	if mio:
		fuerza = arma.empuje * .85
		if d.estado == "arma":
			fuerza *= .6
		elif d.estado == "abierto":
			fuerza *= 1.35
		if arma.has("doble") and a.ataque == MEDIO:
			fuerza += .5
	elif nivel == 0:
		fuerza = .8
	d.estado = "golpeado"
	d.hasta = .55
	poner_pose(d, "d_golpe", .55)
	_empujar(fuerza if mio else -fuerza)
	if mio:
		if not practica:
			gritar(["¡A la cabeza!", "¡Estocada!", "¡A las piernas!"][a.ataque], Interfaz.VERDE, .45)
		espera = maxf(espera, .7)
		enganado = 0
		if practica:
			_aprendio()
	elif not practica:
		gritar("¡Te dio! Era %s" % TECLA_DEF[a.ataque], Interfaz.COLORADO, .7)
	else:
		dice("Te dio. Esa venía %s: %s con %s. Otra vez." % [NOMBRE_ATQ[a.ataque], NOMBRE_DEF[a.ataque], TECLA_DEF[a.ataque]])
	if azar.randf() < .5 and not practica:
		for g in _gente:
			if (g.bando == 0) == mio and azar.randf() < .3:
				posar(g, "festejo")


func _empujar(cuanto: float) -> void:
	if practica:
		return
	ventaja = clampf(ventaja + cuanto * .36, -TOPE, TOPE)
	if absf(ventaja) >= TOPE - .01:
		var gano := ventaja > 0
		var pierde := el if gano else yo
		var gana := yo if gano else el
		poner_pose(pierde, "d_cede", 1.3)
		pierde.estado = "cede"
		gana.estado = "gana"
		_a_festejar(gana)
		for g in _gente:
			posar(g, "festejo" if (g.bando == 0) == gano else "quieto")
		son.tocar_rato("multitud", 3.0, -2)
		if gano:
			fin(true, "%s se rindió" % riv.nombre, "Lo hiciste recular hasta su bandera en [b]%d segundos[/b]." % roundi(reloj),
				"el jefe queda prisionero o pide tregua, y sus hombres bajan la moral. Si no querés pelearlo, el botón \"Resolver solo\" lo decide con tu experiencia.", 2.2)
		else:
			fin(false, "Te ganó %s" % riv.nombre, "Te hizo recular hasta tu bandera. Acordate: primero la defensa, y recién cuando queda abierto el golpe.",
				"perdés el duelo pero no la batalla: tu tropa queda con la moral baja un rato.", 2.2)


func _a_festejar(l: Dictionary) -> void:
	await get_tree().create_timer(.6, false).timeout
	if is_instance_valid(l.m):
		poner_pose(l, "festejo", .8)


# --- Cuadro a cuadro ---

func _process(delta: float) -> void:
	super(delta)
	if pausado or yo.is_empty() or not is_instance_valid(yo.m):
		return
	delta = minf(delta, .1)
	_x = lerpf(_x, ventaja * PASO_X, 1 - exp(-5 * delta))
	for l: Dictionary in [yo, el]:
		_mover(l, delta)
	barra.v = lerpf(barra.v, ventaja, 1 - exp(-6 * delta))
	barra.queue_redraw()
	# La cámara los sigue de costado, apenas más cerca cuando uno se arma
	var x := _x * .85
	_plano.de = _plano.de.lerp(Vector3(x, .54, 1.75 if el.estado == "arma" else 1.9), 1 - exp(-4 * delta))
	_plano.de2 = _plano.de
	_plano.a = _plano.a.lerp(Vector3(x, .23, 0), 1 - exp(-4 * delta))
	_plano.a2 = _plano.a


func paso(delta: float) -> void:
	enganado = maxf(0, enganado - delta)
	fichado = maxf(0, fichado - delta / 7)
	for par: Array in [[yo, el], [el, yo]]:
		var l: Dictionary = par[0]
		match l.estado:
			"arma":
				if l.t >= l.sale:
					_pega(l, par[1])
					if not jugando:
						return
			"tajo", "golpeado", "amaga", "defiende", "abierto", "ciego":
				if l.t >= .3:
					l.va_a = 0.0
				l.hasta -= delta
				if l.hasta <= 0:
					l.va_a = 0.0
					_a_guardia(l)
	if practica:
		_ensenar()
	else:
		_rival(delta)
	_pistas()


## Qué hace el rival cuando no está ocupado.
func _rival(delta: float) -> void:
	if el.estado == "arma" and el.get("cambia", -1) >= 0 and el.t >= el.sale * .45:
		# El amague: cambia de golpe a mitad de camino
		var otro: int = el.cambia
		el.cambia = -1
		el.ataque = otro
		poner_pose(el, "d_prep_%d" % otro, el.sale * .72)
		el.sale *= .72
		return
	if el.estado != "guardia" or not yo.estado in ["guardia", "defiende", "abierto", "amaga", "golpeado"]:
		return
	espera -= delta
	if espera > 0:
		return
	var prep: float = PREP[nivel]
	if yo.estado == "abierto":
		prep *= .8  # la contestación
	var cual := azar.randi() % 3
	_tirar(el, cual, prep)
	el.cambia = -1
	if azar.randf() < riv.amaga * [.6, 1.0, 1.2][nivel]:
		el.cambia = (cual + 1 + azar.randi() % 2) % 3
	espera = azar.randf_range(riv.pausa[0], riv.pausa[1]) * [1.35, 1.0, .8][nivel]
	if azar.randf() < riv.sigue:
		espera = .3


## La tecla que corresponde: en la práctica y en Tranquilo.
func _pistas() -> void:
	var t := ""
	if el.estado == "arma" and (practica or nivel == 0) and el.get("cambia", -1) < 0:
		t = TECLA_DEF[el.ataque]
	pista.text = t
	if t:
		var p := en_pantalla(Vector3(_x, piso(_x, 0).y + .56, 0))
		pista.position = p - pista.size / 2
		encender([t])
	elif enganado > 0 and (el.estado in ["abierto", "ciego", "defiende"] or practica) and (clase >= 3 if practica else nivel == 0):
		encender(TECLA_ATQ)
	elif practica and clase == 4 and yo.estado == "guardia" and el.estado == "guardia":
		encender(["Espacio"])
	else:
		encender([])


# --- La práctica: una cosa por vez, sin perder nada ---

func _ensenar() -> void:
	if clase == 5:
		return
	if el.estado != "guardia" or yo.estado != "guardia":
		return
	if clase < 3:
		espera -= get_process_delta_time()
		if espera <= 0:
			_tirar(el, [CABEZA, MEDIO, PIERNAS][clase], 1.5)
			el.cambia = -1
			espera = 1.0


func _aprendio() -> void:
	bien += 1
	match clase:
		0:
			clase = 1; dice("¡Eso! Ahora fijate: si lleva el sable atrás, derecho y a la altura del pecho, viene la estocada. Desviala con A.")
		1:
			clase = 2; dice("Muy bien. Cuando se agacha y esconde el sable abajo, va a las piernas. Saltá con W.")
		2:
			clase = 3; bien = 0
			dice("Quedó abierto. Ahora pegale vos: flecha arriba, derecha o abajo. Probá dos golpes.")
		3:
			if bien >= 2:
				clase = 4
				dice("Bien. Contra uno que se defiende mucho, amagá primero con Espacio y, cuando se cubra, pegale enseguida.")
		4:
			if ultimo >= 0 and enganado <= 0:
				clase = 5
				dice("Ya sabés todo lo que hay que saber. Ahora en serio.")
				await get_tree().create_timer(2.6, false).timeout
				if jugando and practica:
					largar(false)
