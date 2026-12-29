extends "res://minijuegos/base.gd"
## Fuego a la orden: la caballería se viene encima y una sola tecla decide la descarga. Cuanto más cerca, más bajas.

const TROPAS := [
	{nombre = "Milicia", cat = 0, sola = .5, roja = 0.0, punteria = .85},
	{nombre = "Enlistados", cat = 1, sola = .14, roja = 0.0, punteria = 1.0},
	{nombre = "Élite", cat = 3, sola = 0.0, roja = 1.2, punteria = 1.12},
]
const LEJOS_ := 15.0
const MEDIA := 9.0
const CERCA := 4.6
const TARDE := 1.15
const DESDE := 23.0
const JINETES := 14
const CARGAS := 3
const VELOCIDAD := [3.5, 4.4, 5.3]

var fila: Array[Dictionary] = []
var jinetes: Array[Dictionary] = []
var tropa := {}
var dist := DESDE
var vel := 4.0
var fase := "espera"  # espera, viene, tiro, choque
var falta := 0.0
var carga := 0
var hombres := 30
var frenadas := 0
var bajas_total := 0
var sola_en := -1.0  # a qué distancia se les escapa el tiro
var cartel: Label
var franjas: Array[MeshInstance3D] = []
var _polvo := 0.0
var _sacude := 0.0
var _galope: AudioStreamPlayer


func _init() -> void:
	titulo = "Fuego a la orden"
	de_que_va = "La caballería carga contra tu línea y tenés [b]una sola descarga[/b]. Si tirás lejos, caen pocos y los demás llegan. Si aguantás hasta verles la cara, caen el doble y la carga se frena. Si aguantás de más, no llegan a tirar. Son tres cargas."
	teclas = [["Espacio o clic", "¡Fuego!"], ["Franja amarilla", "Lejos: pocas bajas"], ["Franja verde", "A media distancia: bajas normales"], ["Franja roja", "Se les ve la cara: el doble de bajas"]]
	ajustes = [{id = "tropa", nombre = "Tu tropa", valores = [["Milicia", "Con miedo: a veces se les escapa el tiro antes de la orden."], ["Enlistados", "Casi siempre esperan la orden."], ["Élite", "No tiran hasta que lo digas, y la franja roja es más larga."]]}]


func armar() -> void:
	lugar("lomas", "mañana", false)
	despejar(Rect2(-4.5, -11, 9, 13), 1)
	if Opciones.alta():  # el pasto alto taparía las franjas
		despejar(Rect2(-3.55, -11, 7.1, 10.95))
	cartel = cartel_vivo(150)
	boton_tecla("Espacio", "¡Fuego!", fuego, Color("6a2a1c")).custom_minimum_size.x = 260
	bandera(0, -2.1, .35, 1.25, .6)
	_galope = AudioStreamPlayer.new()
	_galope.bus = "Efectos"
	_galope.stream = Sonidos.EFECTOS.galope[0].duplicate()
	_galope.stream.loop = true
	add_child(_galope)
	mirar(1, Vector3(.35, .92, 1.6), Vector3(0, .36, -3.5), Vector3.INF, Vector3.INF, 52)
	if ajuste("tropa") == 0 and not elegido.has(titulo + "tropa"):
		elegido[titulo + "tropa"] = 1
	_formar()


func _formar() -> void:
	vaciar()
	fila.clear()
	jinetes.clear()
	tropa = TROPAS[ajuste("tropa")]
	for i in 18:
		var atras := i % 2
		var g := poner("F", 0, (i / 2 - 4) * .3 + atras * .15, atras * .26, 180, "rodilla" if not atras else "apunta", 0, tropa.cat)
		g.atras_ = atras
		fila.append(g)


func comenzar() -> void:
	_formar()
	for f in franjas:
		f.queue_free()
	franjas.clear()
	if nivel < 2 or practica:
		var roja: float = CERCA + tropa.roja
		for x: Array in [[LEJOS_, MEDIA, Color(1, .85, .1, .34)], [MEDIA, roja, Color(.15, 1, .35, .34)], [roja, TARDE, Color(1, .12, .08, .38)]]:
			franjas.append(franja(-3.4, 3.4, -x[0], -x[1] - .06, x[2]))
			franjas.append(franja(-3.4, 3.4, -x[0], -x[0] + .07, Color(1, 1, 1, .75)))
	carga = 0
	hombres = 30
	frenadas = 0
	bajas_total = 0
	falta = 1.6
	fase = "espera"
	cartel.text = ""
	if practica:
		dice("Se nos vienen. Tenemos un solo tiro por carga: no te apures. Yo te aviso.")
		falta = 3.0
	_contar()


func _contar() -> void:
	estado("[b]Carga %d de %d[/b]\nTus hombres en pie: [b]%d[/b] de 30\nCargas frenadas: [b]%d[/b]" % [maxi(1, carga), CARGAS, hombres, frenadas])


func _sale_la_carga() -> void:
	carga += 1
	dist = DESDE
	vel = VELOCIDAD[nivel] * azar.randf_range(.88, 1.14)
	if practica:
		vel = VELOCIDAD[0]
	fase = "viene"
	sola_en = -1.0
	if not practica and azar.randf() < tropa.sola * [.6, 1.0, 1.25][nivel]:
		sola_en = azar.randf_range(CERCA + 1, LEJOS_ - 1)
	for i in JINETES:
		var atras := i / 7
		var g := poner("C", 1, (i % 7 - 3) * .62 + azar.randf_range(-.12, .12), -DESDE - atras * 1.1 - azar.randf_range(0, .5), 0, "carga", i, 2)
		g.va = Vector2(0, vel)
		g.frena = _t + 99
		g.despues = "quieto"
		jinetes.append(g)
	_galope.volume_db = -22
	_galope.play()
	if fila.all(func(g): return g.pose != "apunta"):
		pass
	for g in fila:
		if g.pose != "caido":
			posar(g, "rodilla" if g.atras_ == 0 else "apunta")
	_contar()


func tecla(ev: InputEvent) -> void:
	if apretada(ev) in [KEY_SPACE, KEY_ENTER] or ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and get_viewport().gui_get_hovered_control() == null:
		fuego()


func fuego(solos := false) -> void:
	if fase != "viene" or dist > LEJOS_ + 4:
		return
	Engine.time_scale = 1
	fase = "tiro"
	falta = 2.6
	son.tocar("fusiles")
	son.tocar("fusiles")
	for i in fila.size():
		var g := fila[i]
		if g.get("muerto", false):
			continue
		posar(g, "rodilla_tira" if g.atras_ == 0 else "dispara")
		if i % 2 == 0 or i % 5 == 0:
			fx.fusil(piso(g.x, g.z) + Vector3(0, .32 if g.atras_ == 0 else .43, -.42), Vector3(0, 0, -1))
	_sacude = .5
	var roja: float = CERCA + tropa.roja
	var caen: float
	var que: String
	if dist > MEDIA:
		caen = lerpf(3.4, 1.0, clampf((dist - MEDIA) / (LEJOS_ - MEDIA), 0, 1))
		que = "Lejos: cayeron %d. Los demás siguen."
	elif dist > roja:
		caen = lerpf(6.6, 4.0, (dist - roja) / (MEDIA - roja))
		que = "Descarga normal: cayeron %d."
	else:
		caen = lerpf(13, 10, clampf((dist - TARDE) / (roja - TARDE), 0, 1))
		que = "¡Les viste la cara! Cayeron %d."
	var n := clampi(roundi(caen * tropa.punteria + azar.randf_range(-.4, .4)), 0, JINETES)
	if solos:
		que = "Se les escapó el tiro: cayeron %d."
	gritar(que % n, Interfaz.VERDE if dist <= roja else Interfaz.DORADO, 1.6)
	bajas_total += n
	jinetes.sort_custom(func(a, b): return a.z > b.z)
	for i in n:
		_cae(jinetes[i], azar.randf_range(.02, .28))
	var quedan := JINETES - n
	if quedan <= 5:
		# La carga se frena: los que quedan dan la vuelta
		frenadas += 1
		for i in range(n, JINETES):
			var g := jinetes[i]
			_vuelve(g, azar.randf_range(.1, .45))
		if practica:
			dice("¡Así! De tan cerca no se pierde un tiro. La carga se frenó.")
		else:
			create_tween().tween_callback(func(): gritar("¡Se frenó la carga!", Interfaz.VERDE, 1.4)).set_delay(1.5)
	else:
		fase = "choque"
		if practica:
			dice("Pocas bajas. Los demás llegan igual. La próxima, aguantá hasta la franja roja." if dist > MEDIA else "Está bien, pero siguen siendo muchos. Aguantá un poco más.")
	cartel.text = ""


func _cae(g: Dictionary, tarda: float) -> void:
	g.muerto = true
	await get_tree().create_timer(tarda, false).timeout
	if not is_instance_valid(g.m):
		return
	posar(g, "muere%d" % (azar.randi() % 2))
	g.va *= .45
	g.frena = _t + .75
	g.despues = g.pose
	fx.nube(piso(g.x, g.z) + Vector3(0, .1, 0), 6, fx.polvo, .4, 1.6, Vector3(0, .4, .5), 60, .5)


func _vuelve(g: Dictionary, tarda: float) -> void:
	g.muerto = true
	await get_tree().create_timer(tarda, false).timeout
	if not is_instance_valid(g.m):
		return
	posar(g, "encabrita")
	g.va = Vector2.ZERO
	await get_tree().create_timer(.75, false).timeout
	if not is_instance_valid(g.m):
		return
	var a := azar.randf_range(-.5, .5)
	girar(g, 180 - rad_to_deg(a), .45)
	posar(g, "huida")
	g.va = Vector2(sin(a), -cos(a)) * vel
	g.frena = _t + 99


## Los que no cayeron llegan a la línea y la atraviesan.
func _chocan(cuantos: int, sin_tirar: bool) -> void:
	son.tocar("choque")
	_sacude = 1.0
	var pierden := mini(hombres, roundi(cuantos * (.95 if sin_tirar else .72)))
	hombres -= pierden
	var en_pie := fila.filter(func(g): return not g.get("muerto", false))
	en_pie.shuffle()
	for i in mini(en_pie.size(), ceili(pierden * .6)):
		var g: Dictionary = en_pie[i]
		g.muerto = true
		posar(g, "muere%d" % (azar.randi() % 4))
	for g in fila:
		if not g.get("muerto", false):
			posar(g, "cubre")
	gritar("¡No llegaron a tirar! Perdés %d hombres" % pierden if sin_tirar else "Llegaron %d: perdés %d hombres" % [cuantos, pierden], Interfaz.COLORADO, 1.8)
	if practica and sin_tirar:
		dice("Demasiado. Hay que dar la orden antes de que lleguen al final de la franja roja.")
	fase = "tiro"
	falta = 2.4
	_contar()


func paso(delta: float) -> void:
	_sacude = maxf(0, _sacude - delta * 2.4)
	_plano.de = Vector3(.35 + azar.randf_range(-.02, .02) * _sacude, .92 + azar.randf_range(-.025, .025) * _sacude, 1.6)
	_plano.de2 = _plano.de
	_polvo -= delta
	if _polvo <= 0:
		_polvo = .16
		for i in 2:
			var vivos := jinetes.filter(func(g): return is_instance_valid(g.m) and g.va.length() > 1)
			if vivos:
				var g: Dictionary = vivos.pick_random()
				fx.nube(piso(g.x, g.z) + Vector3(0, .06, -.2), 3, fx.polvo, .45, 1.8, Vector3(0, .35, -.3), 70, .35)
	match fase:
		"espera":
			falta -= delta
			if falta <= 0:
				if carga >= CARGAS or hombres <= 6:
					_terminar()
				else:
					_sale_la_carga()
		"viene", "choque":
			dist -= vel * delta
			_galope.volume_db = lerpf(3, -20, clampf(dist / DESDE, 0, 1))
			if fase == "viene":
				_leer()
				if sola_en > 0 and dist <= sola_en:
					fuego(true)
				elif dist <= TARDE * .75:
					Engine.time_scale = 1
					cartel.text = ""
					_chocan(JINETES, true)
			elif dist <= .2:
				_chocan(jinetes.filter(func(g): return not g.get("muerto", false)).size(), false)
		"tiro":
			falta -= delta
			_galope.volume_db -= delta * 9
			if falta <= 0:
				_galope.stop()
				for g in jinetes:
					g.va = Vector2.ZERO
					sacar(g)
				jinetes.clear()
				for g in fila:
					if g.get("muerto", false):
						if hombres > 12:  # los de atrás tapan el hueco
							g.muerto = false
							posar(g, "quieto")
					if not g.get("muerto", false):
						posar(g, "recarga")
						g.vel = .32
				fase = "espera"
				falta = 2.4
				_contar()


## El cartel que dice qué pasaría si se tira ahora.
func _leer() -> void:
	var roja: float = CERCA + tropa.roja
	var m := " (%d m)" % roundi(dist * 3.5)
	if dist > LEJOS_:
		cartel.text = "Ahí vienen" + m
		cartel.add_theme_color_override("font_color", Interfaz.CLARO)
	elif dist > MEDIA:
		cartel.text = "Pocas bajas" + m
		cartel.add_theme_color_override("font_color", Color("ffd75a"))
	elif dist > roja:
		cartel.text = "Bajas normales" + m
		cartel.add_theme_color_override("font_color", Color("9be86a"))
	else:
		cartel.text = "¡AHORA!"
		cartel.add_theme_color_override("font_color", Color("ff6a4a"))
	if nivel == 2 and not practica:
		cartel.text = ""
	encender(["Espacio"] if dist <= roja and (practica or nivel == 0) else [])
	if practica:
		if dist > LEJOS_:
			dice("Ahí vienen. Todavía están lejos: nadie tira.")
		elif dist > MEDIA:
			dice("Franja amarilla. Si tiramos ahora caen dos o tres. Quietos…")
			Engine.time_scale = .75
		elif dist > roja:
			dice("Franja verde. Ya se puede, pero todavía llegan muchos. Aguanten…")
			Engine.time_scale = .6
		else:
			dice("¡Franja roja, ya se les ve la cara! ¡Dale la orden, Espacio!")
			Engine.time_scale = .32


func _terminar() -> void:
	cartel.text = ""
	if practica:
		dice("Ya le agarraste la mano. Ahora sin ayuda.")
		practica = false
		await get_tree().create_timer(2.2, false).timeout
		if jugando:
			largar(false)
		return
	var gano := hombres >= 15
	for g in fila:
		if not g.get("muerto", false):
			posar(g, "festejo" if gano else "quieto")
	logro = {quedan = hombres / 30.0, frenadas = float(frenadas) / CARGAS}
	fin(gano, "La línea aguantó" if gano else "Rompieron la línea", "Te quedaron [b]%d de 30[/b] hombres. Bajaste a [b]%d[/b] jinetes y frenaste [b]%d de %d[/b] cargas." % [hombres, bajas_total, frenadas, CARGAS],
		"una descarga a tiempo puede frenar la carga antes del choque; si tirás lejos, se resuelve como hasta ahora. Aparecería solo cuando te cargan de frente.")


func _process(delta: float) -> void:
	super(delta)
	if pausado and _galope and _galope.playing:
		_galope.stream_paused = true
	elif _galope:
		_galope.stream_paused = false
