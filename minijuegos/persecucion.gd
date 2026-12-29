extends "res://minijuegos/base.gd"
## La persecución: el jefe se escapa a caballo y hay que alcanzarlo, esquivando, y voltearlo con las boleadoras.

const LARGO_ := 236
const ANCHO := 2.7  # hasta dónde se puede ir a los costados
const TROTE := 3.7
const TIRO := 4.3  # desde dónde llegan las boleadoras
const LEJOS_ := 17.0
const TIEMPO := 62.0

var yo := {}
var el := {}
var vel := TROTE
var vy := 0.0
var alto := 0.0
var el_alto := 0.0
var el_vy := 0.0
var el_vel := TROTE
var aliento := 1.0
var tiros := 3
var revolea := -1.0  # hace cuánto las está revoleando; -1 si no
var descansa := 0.0
var golpeado := 0.0
var prox := 0.0  # dónde va el próximo estorbo
var estorbos: Array[Dictionary] = []
var bola: Node3D
var vuela := {}
var mira: Mira
var _troncos: Array[ArrayMesh] = []
var _polvo := 0.0
var _lado := 0
var _llego := false
var _aviso_tiro := false
var _galope: AudioStreamPlayer
var caido := 0.0


class Mira extends Control:
	var en := Vector2.ZERO
	var r := -1.0
	var bien := .3

	func _draw() -> void:
		if r < 0:
			return
		var ok := r <= bien
		draw_arc(en, 26 + 26 * bien * 2.6, 0, TAU, 40, Color(1, 1, 1, .55), 3, true)
		draw_arc(en, 26 + 120 * r, 0, TAU, 48, Color("9be86a") if ok else Color("ffb52e"), 7, true)


func _init() -> void:
	titulo = "Persecución"
	de_que_va = "Ganaste la batalla y el jefe se escapa. Acercate a menos de 15 metros sin llevarte nada por delante y volteale el caballo con las boleadoras: [b]mantené apretado para revolearlas y soltá cuando el círculo está más chico[/b]. Tenés tres tiros y un minuto."
	teclas = [["←   →  (o A, D)", "Ir a los costados"], ["↑  (o W)", "Saltar troncos y pircas"], ["Shift", "Exigir al caballo: gasta el aliento"], ["Clic o Espacio", "Mantener apretado: revolear. Soltar: tirar"]]


func armar() -> void:
	var m := []
	m.resize(LARGO_)
	m.fill("..............")
	campo_libre(m, "lomas", "valle")
	despejar(Rect2(-3.6, -LARGO_ / 2.0 - 4, 7.2, LARGO_ + 8), 1)
	for v in 3:
		_troncos.append(Figuras.pedir("mini_tronco%d" % v, func(p: Figuras.Pieza):
			p.palo(Vector3(-.62, .07, .02 * v), Vector3(.6, .085, -.03 * v), .075, .06, Color("5a4432"), 9)
			p.palo(Vector3(.1, .1, 0), Vector3(.28, .27, .08), .022, .012, Color("5a4432"), 5)
			p.palo(Vector3(-.3, .1, 0), Vector3(-.42, .24, -.1), .02, .01, Color("5a4432"), 5)))
	mira = Mira.new()
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(mira)
	mira.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boton_tecla("← →", "Esquivar")
	boton_tecla("↑", "Saltar")
	boton_tecla("Shift", "Exigir")
	boton_tecla("Clic", "Boleadoras")
	_galope = AudioStreamPlayer.new()
	_galope.bus = "Efectos"
	_galope.stream = Sonidos.EFECTOS.galope[0].duplicate()
	_galope.stream.loop = true
	_galope.volume_db = -3
	add_child(_galope)
	_poner_a_los_dos()


func _poner_a_los_dos() -> void:
	vaciar()
	for e in estorbos:
		e.m.queue_free()
	estorbos.clear()
	yo = poner("K", 0, 0, LARGO_ / 2.0 - 8, 180, "b_galopa", YO, 2)
	el = poner("K", 1, .4, yo.z - 10.5, 180, "b_huye", {"Olañeta": 32, "La Serna": 42}.get(campania.get("jefe", ""), 52), 2)
	yo.sube = piso(0, yo.z).y
	el.sube = piso(0, el.z).y
	if is_instance_valid(bola):
		bola.queue_free()
	bola = _boleadoras()
	yo.m.add_child(bola)
	bola.visible = false
	_camara(1.0)


## Tres bolas atadas al medio. En las medidas del modelo.
func _boleadoras() -> Node3D:
	var n := Node3D.new()
	for i in 3:
		var a := i * TAU / 3
		var m := MeshInstance3D.new()
		m.mesh = Figuras.pedir("mini_bola%d" % i, func(p: Figuras.Pieza):
			var d := Vector3(cos(a), -.12, sin(a)) * .62
			p.palo(Vector3.ZERO, d, .008, .008, Color("3a2a1c"), 4)
			p.palo(d - d.normalized() * .045, d + d.normalized() * .045, .05, .05, Color("5b3a24"), 8))
		m.material_override = Figuras.material()
		n.add_child(m)
	n.position = Vector3(-.19, 1.68, .06)
	return n


func comenzar() -> void:
	_poner_a_los_dos()
	vel = TROTE; vy = 0; alto = 0; el_alto = 0; el_vy = 0
	el_vel = TROTE
	aliento = 1; tiros = 3; revolea = -1; descansa = 0; golpeado = 0; caido = 0
	vuela = {}
	mira.r = -1
	_llego = false
	_aviso_tiro = false
	prox = yo.z - 14
	_galope.play()
	if practica:
		dice("Seguilo. Esquivá con las flechas y saltá con la de arriba. Si chocás no te caés, pero se te va.")


func distancia() -> float:
	return yo.z - el.z


func _aprieta(l: Array) -> bool:
	return l.any(func(k): return Input.is_physical_key_pressed(k) or Input.is_key_pressed(k))


func tecla(ev: InputEvent) -> void:
	var k := apretada(ev)
	if k in [KEY_UP, KEY_W]:
		saltar()
	var clic: bool = ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT
	if clic and ev.pressed or k == KEY_SPACE:
		revolear()
	elif clic and not ev.pressed or ev is InputEventKey and not ev.pressed and ev.keycode == KEY_SPACE:
		soltar()


func saltar() -> void:
	if alto <= 0 and caido <= 0:
		vy = 1.95


func revolear() -> void:
	if tiros > 0 and descansa <= 0 and revolea < 0 and vuela.is_empty() and caido <= 0:
		revolea = 0
		bola.visible = true
		posar(yo, "b_revolea")
		toca("vuelta", -4)


## De 1 (abierto) a 0 (justo). Se achica, queda un instante y vuelve a empezar.
func circulo() -> float:
	var ciclo: float = [1.5, 1.2, .95][nivel]
	var f := fposmod(revolea, ciclo) / ciclo
	return 1 - smoothstep(0, .78, f) if f < .92 else (f - .92) / .08


func tolerancia() -> float:
	return [.34, .24, .16][nivel]


func soltar() -> void:
	if revolea < 0:
		return
	var r := circulo()
	var d := distancia()
	revolea = -1
	mira.r = -1
	bola.visible = false
	posar(yo, "b_galopa")
	tiros -= 1
	descansa = 1.0
	toca("silbido", -2)
	var pega := r <= tolerancia() and d <= TIRO + .3 and alto < .25
	var b := _boleadoras()
	campo.add_child(b)
	b.scale = Vector3.ONE * TAM
	b.position = yo.m.position + Vector3(.1, .85, -.1)
	vuela = {m = b, t = 0.0, de = b.position, pega = pega, r = r, d = d, dx = 0.0 if pega else (azar.randf_range(.5, .9) * (1 if azar.randf() < .5 else -1))}


func paso(delta: float) -> void:
	if caido > 0:
		_cayendo(delta)
		_camara(delta)
		return
	golpeado = maxf(0, golpeado - delta)
	descansa = maxf(0, descansa - delta)
	# El caballo de uno
	var lado := float(_aprieta([KEY_RIGHT, KEY_D])) - float(_aprieta([KEY_LEFT, KEY_A])) if _lado == 0 else float(_lado)
	var exige := (_aprieta([KEY_SHIFT]) or _exige_bot) and aliento > .02 and revolea < 0
	aliento = clampf(aliento + (-.18 if exige else .13) * delta, 0, 1)
	var quiere := TROTE + (1.05 if exige else 0.0)
	if golpeado > 0:
		quiere = 2.1
	vel = move_toward(vel, quiere, delta * (9.0 if golpeado > .7 else 2.4))
	yo.x = clampf(yo.x + lado * 2.3 * delta * (.35 if alto > 0 else 1.0), -ANCHO, ANCHO)
	yo.z -= vel * delta
	yo.m.rotation.y = lerp_angle(yo.m.rotation.y, PI - lado * .28, 1 - exp(-8 * delta))
	var s := _saltar(yo, alto, vy, delta)
	alto = s[0]; vy = s[1]
	# El que escapa: apura si lo tienen cerca, y algo se cansa
	var suyo: float = TROTE + [-.13, -.03, .05][nivel] + .22 * sin(reloj * .55)
	if distancia() < 2.4:
		suyo += .75
	el_vel = move_toward(el_vel, suyo, delta * 1.5)
	el.z -= el_vel * delta
	_esquiva_el(delta)
	s = _saltar(el, el_alto, el_vy, delta)
	el_alto = s[0]; el_vy = s[1]
	_sembrar()
	_choques()
	_tiro(delta)
	_polvo -= delta
	if _polvo <= 0:
		_polvo = .13
		for g: Dictionary in [yo, el]:
			if (alto if g == yo else el_alto) <= 0:
				fx.nube(piso(g.x, g.z) + Vector3(0, .05, .35), 3, fx.polvo, .3, 1.2, Vector3(0, .3, .5), 60, .4)
	_camara(delta)
	_tablero()
	if practica:
		_ensenar()
	var d := distancia()
	if d > LEJOS_:
		_se_fue("Se te fue de la vista. Los golpes contra las piedras cuestan caro: es mejor soltar el Shift y esquivar.")
	elif tiros <= 0 and vuela.is_empty() and revolea < 0:
		_se_fue("Te quedaste sin boleadoras.")
	elif reloj > TIEMPO and not practica and vuela.is_empty() or yo.z < -LARGO_ / 2.0 + 14:
		_se_fue("Llegó al monte y lo perdiste entre los árboles.")


var _exige_bot := false


func _saltar(g: Dictionary, h: float, v: float, delta: float) -> Array:
	if h > 0 or v > 0:
		v -= 5.6 * delta
		h = maxf(0, h + v * delta)
		if h <= 0:
			v = 0
	g.sube = piso(g.x, g.z).y + h
	g.m.rotation.x = lerpf(g.m.rotation.x, -clampf(v, -1.6, 1.6) * .16 if h > 0 else 0.0, 1 - exp(-12 * delta))
	return [h, v]


## Piedras y matas para esquivar, troncos para saltar o esquivar, y pircas de lado a lado que hay que saltar.
func _sembrar() -> void:
	while prox > yo.z - 30 and prox > -LARGO_ / 2.0 + 4:
		var q := azar.randf()
		if q < .17:
			for i in 7:
				_estorbo(Figuras.pirca(), (i - 3) * .98, prox, .5, .19, 0.0, Vector3(1, .72, 1))
			prox -= 2.0
		else:
			var usados := []
			for i in azar.randi_range(1, 2 + nivel):
				var x := azar.randf_range(-ANCHO, ANCHO)
				if usados.any(func(u): return absf(u - x) < 1.25):
					continue
				usados.append(x)
				if q < .45:
					_estorbo(_troncos.pick_random(), x, prox + azar.randf_range(-.4, .4), .62, .17, azar.randf_range(-.25, .25), Vector3.ONE)
				elif q < .8:
					_estorbo(Naturaleza_.roca(azar.randi() % 3), x, prox + azar.randf_range(-.4, .4), .38, 9.0, azar.randf() * TAU, Vector3.ONE * azar.randf_range(.5, .7))
				else:
					_estorbo(Naturaleza_.cardon(azar.randi() % 3), x, prox + azar.randf_range(-.4, .4), .24, 9.0, azar.randf() * TAU, Vector3.ONE * azar.randf_range(.8, 1.0))
		prox -= azar.randf_range(3.6, 5.6) * [1.35, 1.0, .85][nivel]
	for e in estorbos.duplicate():
		if e.z > yo.z + 5:
			e.m.queue_free()
			estorbos.erase(e)


const Naturaleza_ := preload("res://scripts/naturaleza.gd")


func _estorbo(malla: ArrayMesh, x: float, z: float, ancho: float, alto_: float, giro: float, tam: Vector3) -> void:
	var m := cosa(malla, x, z, giro, tam)
	if malla.surface_get_material(0) != null:
		m.material_override = null
	estorbos.append({m = m, x = x, z = z, ancho = ancho, alto = alto_, dado = false})


func _choques() -> void:
	for e in estorbos:
		if e.dado or absf(e.z - yo.z + .15) > .22 or absf(e.x - yo.x) > e.ancho + .08 or alto > e.alto:
			continue
		e.dado = true
		golpeado = .95
		toca("golpe", 2)
		fx.terrones(piso(yo.x, yo.z) + Vector3(0, .1, 0), 10, 1.4)
		gritar("¡Cuidado!", Interfaz.COLORADO, .5)
		if revolea >= 0:
			revolea = -1; mira.r = -1; bola.visible = false
			posar(yo, "b_galopa")


func _esquiva_el(delta: float) -> void:
	var quiere: float = el.x
	for e in estorbos:
		var falta: float = el.z - e.z
		if falta < 0 or falta > 3.2:
			continue
		if e.alto < 1:
			if falta < .72 and absf(e.x - el.x) < e.ancho + .1 and el_alto <= 0:
				el_vy = 1.95
		elif absf(e.x - el.x) < e.ancho + .35:
			quiere = e.x + (e.ancho + .5) * (1 if el.x >= e.x and e.x < ANCHO - .9 or e.x < -ANCHO + .9 else -1)
	var va := clampf(quiere - el.x, -1, 1)
	el.x = clampf(el.x + signf(va) * minf(absf(quiere - el.x), 1.9 * delta), -ANCHO, ANCHO)
	el.m.rotation.y = lerp_angle(el.m.rotation.y, PI - va * .3, 1 - exp(-6 * delta))


func _tiro(delta: float) -> void:
	if revolea >= 0:
		revolea += delta
		bola.rotation.y += delta * 17
		mira.r = circulo()
		mira.bien = tolerancia()
		mira.en = en_pantalla(el.m.position + Vector3(0, .32, 0))
		if fposmod(revolea, .5) < delta:
			toca("vuelta", -5)
	mira.queue_redraw()
	if vuela:
		vuela.t += delta / .5
		var k: float = minf(1, vuela.t)
		var a: Vector3 = el.m.position + Vector3(vuela.dx, .16, .1)
		if vuela.d > TIRO + .3:
			a = vuela.de + (a - vuela.de) * (TIRO / vuela.d)
			a.y = piso(a.x, a.z).y
		vuela.m.position = vuela.de.lerp(a, k) + Vector3(0, sin(k * PI) * .35, 0)
		vuela.m.rotation.y += delta * 20
		if k >= 1:
			var v := vuela
			vuela = {}
			if v.pega:
				_voltear(v.m)
			else:
				v.m.queue_free()
				gritar("Muy lejos: acercate más" if v.d > TIRO + .3 else "Soltaste antes de tiempo" if v.r > tolerancia() else "¡Errado!", Interfaz.COLORADO, .9)


func _voltear(b: Node3D) -> void:
	caido = .01
	b.reparent(el.m)
	b.position = Vector3(0, .25, .2)
	b.scale = Vector3.ONE * .55
	posar(el, "muere0")
	toca("golpe", 3)
	gritar("¡Lo boleaste!", Interfaz.VERDE, 1.6)
	fx.nube(el.m.position + Vector3(0, .1, 0), 12, fx.polvo, .5, 1.8, Vector3(0, .5, -.6), 70, .6)
	son.tocar_rato("multitud", 2.5, -6)


func _cayendo(delta: float) -> void:
	caido += delta
	el_vel = maxf(0, el_vel - 5 * delta)
	el.z -= el_vel * delta
	el.sube = piso(el.x, el.z).y
	vel = maxf(0.0, vel - 2.9 * delta) if distancia() > 1.1 else 0.0
	yo.z -= vel * delta
	yo.sube = piso(yo.x, yo.z).y
	if vel < .3 and yo.pose != "quieto":
		posar(yo, "quieto")
		_galope.stop()
	if caido > 1.9:
		_galope.stop()
		if practica:
			dice("¡Muy bien! Ahora va en serio: un minuto y tres tiros.")
			practica = false
			jugando = false
			await get_tree().create_timer(2.4, false).timeout
			if not panel:
				largar(false)
			return
		fin(true, "¡Lo agarraste!", "Volteaste a %s a los [b]%d segundos[/b], con [b]%d[/b] tiros de sobra." % [campania.get("jefe", "Valdés"), roundi(reloj), tiros],
			"el jefe queda prisionero en vez de escaparse: hoy se escapa siempre que le quedan hombres.", .6)


func _se_fue(por_que: String) -> void:
	_galope.stop()
	posar(yo, "quieto")
	mira.r = -1
	bola.visible = false
	if practica:
		jugando = false
		dice("Se nos fue. No pasa nada, probemos de nuevo.")
		await get_tree().create_timer(2.0, false).timeout
		if not panel:
			largar(true)
		return
	fin(false, "Se escapó", por_que, "el jefe se escapa y vuelve a aparecer más adelante, como ahora.", .8)


func _camara(delta: float) -> void:
	var exige := vel > TROTE + .3
	var p := Vector3(yo.x * .82, piso(yo.x, yo.z).y + .98, yo.z + 1.55)
	var a := Vector3(yo.x * .7 + el.x * .2 * float(distancia() < 8), piso(0, yo.z - 3).y + .5, yo.z - 3.2)
	if caido > 0:
		a = a.lerp(el.m.position + Vector3(0, .2, 0), minf(1, caido))
	var k := 1.0 if delta >= 1 else 1 - exp(-10 * delta)
	if _plano.is_empty():
		mirar(1, p, a, Vector3.INF, Vector3.INF, 58)
	_plano.de = Vector3(lerpf(_plano.de.x, p.x, k), lerpf(_plano.de.y, p.y, k), p.z)
	_plano.de2 = _plano.de
	_plano.a = Vector3(lerpf(_plano.a.x, a.x, k), lerpf(_plano.a.y, a.y, k), a.z)
	_plano.a2 = _plano.a
	_plano.fov = lerpf(_plano.fov, 64.0 if exige else 57.0, minf(1, delta * 3))


func _tablero() -> void:
	var d := distancia()
	var barra := ""
	for i in 12:
		barra += "[color=%s]█[/color]" % ("#9be86a" if aliento * 12 > i else "#4a3a26")
	estado("Distancia: [b]%d m[/b]%s\nAliento  %s\nBoleadoras: [b]%s[/b]\nTiempo: [b]%d s[/b]" % [roundi(d * 3.5), "  [color=#9be86a]¡A tiro![/color]" if d <= TIRO else "", barra, "● ".repeat(tiros) + "○ ".repeat(3 - tiros), maxi(0, roundi(TIEMPO - reloj))])
	encender(["Clic"] if d <= TIRO and descansa <= 0 and revolea < 0 and (nivel == 0 or practica) else [])


func _ensenar() -> void:
	var d := distancia()
	if reloj > 7 and d > TIRO:
		dice("Para acercarte apretá Shift. Mirá el aliento: cuando se gasta, soltá y dejalo recuperar.")
	elif d <= TIRO and revolea < 0 and vuela.is_empty():
		dice("¡A tiro! Mantené apretado el clic o Espacio para revolear las boleadoras.")
	elif revolea >= 0:
		dice("El círculo se achica. Soltá cuando se ponga verde.")
