extends RefCounted
## Qué pasa en cada cinemática. Cada función es una escena; c es la que filma (cinematica.gd).

const Cinematica := preload("res://scripts/cinematica.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Utileria := preload("res://scripts/utileria.gd")
const Campania := preload("res://scripts/campania.gd")
const Charlas := preload("res://scripts/charlas.gd")
const BELGRANO := 10  # lo que se le suma al pelaje para vestir a cada uno (Cuerpos.PERSONAJES)
const GUEMES := 20
const YO := 64  # el jugador: su propia cara y faja, con el caballo de siempre
const REALISTAS := {"Olañeta": 30, "La Serna": 40, "Valdés": 50}

var c: Cinematica


func _init(quien: Cinematica) -> void:
	c = quien


static func persona(general: String) -> int:
	return {"Belgrano": BELGRANO, "Güemes": GUEMES}.get(general, 0)


## El desfile por el ascenso: {tablero, lugar, hora, jefe, grado, ejercito}.
func ascenso(x: Dictionary) -> void:
	c.plaza(x.tablero, x.hora)
	var largo := c.formar(x.ejercito)
	c.vecinos(110)
	# El palco: el general que lo asciende, con su escolta y las banderas
	var jefe := c.poner("J", 0, -1.45, -.8, 90, "quieto", persona(x.jefe), 2, 1.08)
	for i in 4:
		var s := c.poner("I", 0, -1.95 - .05 * (i % 2), -1.5 + i * .46, 90, "quieto", 0, 2)
		s.fase = 0.0
	c.bandera(0, -2.25, -.2, 2.1, .9)
	var yo: Dictionary = c.columna[0]
	c.papelitos(Vector3(0, 2.6, -1))
	c.marcha = Cinematica.ANDA
	# De frente: aparece por el arco, con las campanas y los tambores
	c.cabeza = -5.6
	c.mirar(4.0, Vector3(.55, .42, -1.6), Vector3(-.05, .62, -6.5), Vector3(.75, .55, -1.2), Vector3(-.1, .55, -5.0), 34)
	c.sonar("tambores")
	c.sonar("multitud", -5)
	c.sonar("campanas", -9)
	c.contar("%s salió a la calle para ver pasar a tu tropa" % x.lugar)
	await c.fundir(false)
	await c.esperar(3.4)
	# De costado, entre la gente: pasa la tropa
	c.cabeza = 1.2 + minf(largo * .25, 1.6)
	await c.plano(3.6, Vector3(1.12, .38, .6), Vector3(-.6, .46, -.9), Vector3(1.12, .5, -.2), Vector3(-.6, .42, -1.9), 44)
	# Desde el palco: el saludo
	c.cabeza = -1.9
	c.contar("%s te saluda desde el palco" % x.jefe)
	c.mirar(2.6, Vector3(-2.0, .72, -.35), Vector3(-.2, .6, -1.3), Vector3(-2.05, .74, -.45), Vector3(.05, .6, -.95), 33)
	await c.esperar(.5)
	c.posar(yo, "venia_paso")
	await c.esperar(.5)
	c.posar(jefe, "venia")
	await c.esperar(1.6)
	await c.plano(2.2, Vector3(-.55, .52, .1), Vector3(-1.45, .5, -.85), Vector3(-.65, .52, -.02), Vector3(-1.45, .5, -.84), 32)
	c.posar(yo, "paso")
	# De arriba: todo el desfile, y el grado nuevo
	c.cabeza = minf(largo * .5 + .6, 2.4)
	c.contar("")
	c.mirar(5.4, Vector3(.45, .85, 6.0), Vector3(0, .5, .5), Vector3(.5, 2.7, 7.6), Vector3(-.2, 1.1, -1.5), 42)
	await c.esperar(.9)
	c.cinta(x.grado, ("El grado nuevo de %s" % Campania.nombre() if Campania.nombre() else "Tu nuevo grado") + ", en %s, el %s" % [x.lugar, x.fecha])
	await c.esperar(4.5)


## Tomaste una ciudad: {tablero, lugar, hora, ejercito, aldea, clima}. Entra la columna, queman la bandera del rey y sube la nuestra.
func tomada(x: Dictionary) -> void:
	c.plaza(x.tablero, x.hora, false, x.get("clima", "sol"))
	var largo := c.formar(x.ejercito)
	c.sonar("tambores", -2)
	if not x.aldea:
		c.vecinos(44, -7.5, 5, ["quieto", "aplaude", "saluda", "quieto"])
		c.cabeza = -5.2
		c.marcha = Cinematica.ANDA
		c.mirar(4.0, Vector3(-.9, .4, -2.0), Vector3(.05, .62, -6), Vector3(-1.0, .5, -1.6), Vector3(.1, .55, -4.5), 36)
		c.contar("Tu tropa entra en %s" % x.lugar)
		await c.fundir(false)
		await c.esperar(3.4)
	# La fogata: queman la bandera
	_vaciar(largo)
	c.apagar("tambores", 1.5)
	c.sonar("fuego", 2)
	c.sonar("multitud", -8, 2)
	var en := Vector3(0, 0, -2.2)
	Utileria.fuego(c.campo, c.fx, c.piso(en.x, en.z), 1.1)
	var alferez := c.poner("D", 0, -.8, -2.2, 90, "inclina", 0, 2)
	var realista := Utileria.bandera(1, 2.1, 1.05)
	c.llevar(alferez, realista)
	var ronda := []
	for i in 13:
		var a := PI + PI * (i + .5) / 13 + c.azar.randf_range(-.04, .04)
		var r := 1.5 + (i % 2) * .34
		var g := c.poner(["I", "F", "D", "S"][i % 4], 0, cos(a) * r, en.z + sin(a) * r, 0, "festejo" if i % 4 >= 2 else "quieto", 0, 1 + int(i % 3 == 0))
		g.m.rotation.y = atan2(-cos(a), -sin(a))
		g.vel = c.azar.randf_range(.8, 1.1)
		ronda.append(g)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var g := c.poner("M" if i % 2 else "V", 0, s * (1.75 + i * .25), en.z + .2 + i * .42, -90 * s, ["aplaude", "saluda", "festejo"][i], c.azar.randi() % 24)
			ronda.append(g)
	c.contar("Los soldados queman la bandera del rey")
	c.mirar(5.4, Vector3(.35, .34, -.15), Vector3(-.02, .62, -2.2), Vector3(.75, .5, -.35), Vector3(0, .72, -2.25), 40)
	if x.aldea:
		await c.fundir(false)
	var w := c.create_tween()
	var mat: ShaderMaterial = realista.get_meta("tela").material_override
	w.tween_interval(.7 / Cinematica.prisa)
	w.tween_method(func(k: float): mat.set_shader_parameter("quema", k), .001, 1.0, 4.4 / Cinematica.prisa)
	await c.esperar(3.2)
	for g: Dictionary in ronda:
		if g.tipo in ["S", "D"]:
			c.posar(g, "festejo")
	c.sombreros(5, Vector3(0, 0, -3.3), Vector2(1.3, .4))
	await c.esperar(2.2)
	# Y suben la nuestra
	c.sonar("campanas", -6)
	c.contar("")
	_vaciar()
	c.vecinos(24, -7.5, -3.5)
	var z := -6.4
	var mastil := c.cosa(_palo(), 0, z)
	mastil.scale = Vector3(1.6, 2.65, 1.6)
	var tela := Utileria.tela(0, 1.35)
	c.campo.add_child(tela)
	c._telas.append(tela)
	var suelo := c.piso(0, z)
	tela.position = suelo + Vector3(.03, .55, 0)
	c.create_tween().tween_property(tela, "position:y", suelo.y + 1.98, 3.6 / Cinematica.prisa).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in 10:
		var g := c.poner("I" if i % 2 else "F", 0, -1.35 + i * .3, z + .75, 180, "firme", 0, 2)
		g.fase = 0.0
	c.poner("J", 0, -.32, z + .1, 60, "venia", YO, 2)
	c.papelitos(Vector3(0, 3, z + 1))
	c.mirar(5.6, Vector3(.55, .5, -4.05), Vector3(0, .85, z), Vector3(1.0, .8, -2.7), Vector3(.2, 1.72, z), 46)
	await c.esperar(1.7)
	c.cinta("%s es patriota" % x.lugar, x.fecha)
	await c.esperar(4.2)


func _palo() -> ArrayMesh:
	return Figuras.pedir("mastil", func(p: Figuras.Pieza): p.palo(Vector3.ZERO, Vector3(0, 1, 0), .016, .011, Figuras.MADERA, 8))


## Se lleva a los que desfilaron.
func _vaciar(_largo := 0.0) -> void:
	for g in c.gente:
		g.m.queue_free()
	for g in c.columna:
		if g.has("cosa"):
			g.m.queue_free()
	c.gente.clear()
	c.columna.clear()


## Defendiste una ciudad: {tablero, lugar, hora, ejercito, cerco, clima}. La gente sale a la calle; cerco: llegaste de afuera a romperlo.
func defendida(x: Dictionary) -> void:
	c.plaza(x.tablero, x.hora, false, x.get("clima", "sol"))
	var z := .9
	for i in 5:
		c.cosa(Figuras.barricada(i % 3), -2.0 + i * 1.0, z, 0, Vector3(1.05, 1.1, 1.05))
	c.bandera(0, -1.7, z - .1, 1.75, .85)
	for i in 4:
		c.fx.nube(c.piso(-3 + i * 2.0, z + 2.5 + (i % 2)) + Vector3(0, .3, 0), 10, Color("b9b2a6"), .7, 7.0, Vector3(.05, .12, 0), 25, .3)
	var tropa := []
	var tipos: Array = x.ejercito.filter(func(f): return f.tipo in ["I", "F"]).map(func(f): return [f.tipo, f.cat])
	if tipos.is_empty():
		tipos = [["I", 1]]
	for i in 15:
		var t: Array = tipos[i % tipos.size()]
		var suelto := i % 3 == 0
		var g := c.poner("D" if suelto else t[0], 0, -1.95 + i * .28 + c.azar.randf_range(-.05, .05), z - .42 - (i % 2) * .33, c.azar.randf_range(-25, 25), "festejo" if i % 3 < 2 else "quieto", 0, t[1])
		g.vel = c.azar.randf_range(.8, 1.15)
		tropa.append(g)
	c.sonar("multitud", 0)
	c.sonar("campanas", -5)
	# Desde afuera, sobre la barricada
	c.contar("¡Se retiran!" if not x.cerco else "¡Llegó el socorro!")
	c.mirar(3.6, Vector3(.7, .28, z + 1.75), Vector3(-.1, .62, z - .4), Vector3(.25, .42, z + 1.55), Vector3(-.1, .66, z - .4), 46)
	await c.fundir(false)
	await c.esperar(1.0)
	c.sombreros(9, Vector3(0, 0, z - .5), Vector2(1.7, .3))
	await c.esperar(2.0)
	# Los vecinos salen de las casas y corren a abrazarlos
	c.contar("%s sale a la calle" % x.lugar)
	for i in 30:
		var s := -1.0 if i % 2 else 1.0
		var g := c.poner("M" if c.azar.randf() < .55 else "V", 0, s * c.azar.randf_range(1.8, 2.5), c.azar.randf_range(-7, -2.2), 0, "carga", c.azar.randi() % 24 + (100 if i % 9 == 0 else 0), 1, .68 if i % 9 == 0 else 1.0)
		g.vel = c.azar.randf_range(.9, 1.15)
		c.caminar(g, c.azar.randf_range(-1.7, 1.7), c.azar.randf_range(-1.6, -.2), c.azar.randf_range(.8, 1.15), "carga", ["festejo", "saluda", "aplaude"][i % 3])
	for g: Dictionary in tropa:
		if c.azar.randf() < .6:
			c.girar(g, 180 + c.azar.randf_range(-30, 30))
	await c.plano(3.8, Vector3(-1.15, .5, 1.0), Vector3(.35, .45, -3.2), Vector3(-1.3, .72, .75), Vector3(.35, .4, -2.4), 48)
	# De arriba: la plaza entera y el general con la espada en alto
	c.contar("")
	var yo := c.poner("K", 0, .1, -.95, 20, "quieto", YO, 2)
	for i in 34:
		var a := c.azar.randf() * TAU
		var r := c.azar.randf_range(.85, 2.3)
		var g := c.poner("M" if c.azar.randf() < .5 else "V", 0, clampf(.1 + cos(a) * r, -2.4, 2.4), -.95 + sin(a) * r * .9 - .35, 0, ["festejo", "saluda", "aplaude"][i % 3], c.azar.randi() % 24)
		g.m.rotation.y = atan2(.1 - g.x, -.95 - g.z)
		g.vel = c.azar.randf_range(.85, 1.15)
	c.papelitos(Vector3(0, 2.6, -1))
	c.mirar(5.2, Vector3(.35, 1.0, .75), Vector3(.05, .72, -.95), Vector3(.9, 2.4, 3.4), Vector3(0, .9, -1.6), 44)
	await c.esperar(.5)
	c.posar(yo, "alza")
	c.sombreros(14, Vector3(0, 0, -1), Vector2(1.9, 1.2))
	await c.esperar(.6)
	c.cinta("Rompiste el cerco" if x.cerco else "%s resistió" % x.lugar, "%s, %s" % [x.lugar, x.fecha] if x.cerco else x.fecha)
	await c.esperar(4.0)


## Una charla de charlas.gd entre quien habla y el jugador, con la cámara de uno a otro. datos: lo que va en las llaves.
## En salida queda lo que se decidió (nada, si se salteó): elegida, la primera respuesta, y acepta, si hubo oferta.
func _charla(quien: Dictionary, nombre: String, yo: Dictionary, x: Dictionary, lado := 1.0, datos := {}, salida := {}) -> void:
	var i := await _ida(quien, nombre, yo, x, lado, datos)
	if i >= 0:
		salida.elegida = i
	for paso: Dictionary in x.get("sigue", []):
		await _ida(quien, nombre, yo, paso, lado, datos)
	if x.has("oferta"):
		var o: Dictionary = x.oferta
		var j := await _ida(quien, nombre, yo, {dice = o.dice, respuestas = [o.si, o.no]}, lado, datos)
		if j >= 0:
			salida.acepta = j == 0
	if x.has("cierra"):
		c.sobre_el_hombro(quien, yo, lado, .85)
		await c.habla(quien, nombre, x.cierra.format(datos), [yo])
	c.callar()


## Lo que dice quien habla, lo que puede contestar el jugador y lo que le responden. Devuelve cuál eligió, o -1.
func _ida(quien: Dictionary, nombre: String, yo: Dictionary, x: Dictionary, lado: float, datos: Dictionary) -> int:
	for t: String in x.dice:
		c.sobre_el_hombro(quien, yo, lado)
		await c.habla(quien, nombre, t.format(datos), [yo])
	var i := await c.elige(x.respuestas.map(func(r): return r[0].format(datos)))
	var elegida := -1 if c.saltada else i
	c.de_a_dos(yo, quien)
	await c.habla(yo, Campania.tratamiento(), x.respuestas[i][0].format(datos), [quien])
	c.sobre_el_hombro(quien, yo, lado, 1.05)
	await c.habla(quien, nombre, x.respuestas[i][1].format(datos), [yo])
	return elegida


## El campamento de un general, con el jefe esperando y el jugador que llega. Devuelve [jefe, yo].
func _campamento(x: Dictionary) -> Array:
	var guemes: bool = x.jefe == "Güemes"
	c.lugar("monte" if guemes else "lomas", "tarde" if guemes else "mañana", false)
	var jefe := c.poner("J", 0, .45, -.6, -90, "quieto", persona(x.jefe), 2, 1.04)
	for p: Vector3 in ([Vector3(-1.9, .35, -2.6), Vector3(.2, 0, -3.3), Vector3(2.3, -.4, -2.5)] if guemes else [Vector3(-2.6, .2, -3.4), Vector3(-1.2, 0, -3.6), Vector3(.2, 0, -3.6), Vector3(1.6, 0, -3.6), Vector3(3.0, -.2, -3.4)]):
		c.cosa(Utileria.carpa(), p.x, p.z, p.y, Vector3.ONE * 1.15)
	c.bandera(0, 1.35, -1.5, 2.2, .95)
	if guemes:
		Utileria.fuego(c.campo, c.fx, c.piso(1.25, .35), .65)
		c.cosa(Figuras.carreta(), -2.9, -1.5, .9, Vector3.ONE * Cinematica.TAM)
		c.bicho("buey", -1.9, -.75, 120)
		c.bicho("buey", -2.75, -.35, 60)
		c.bicho("vaca", 3.1, -1.1, -60)
		for i in 4:  # los gauchos en el fogón
			var a := -.6 + i * .75
			var g := c.poner("I", 0, 1.25 + cos(a) * .62, .35 + sin(a) * .62, 0, "quieto", 0, 0)
			g.m.rotation.y = atan2(-cos(a), -sin(a))
		for i in 3:
			c.poner("C", 0, -1.5 + i * .6, -2.0 - i * .12, 90 + i * 25, "quieto", i * 3, 0)
		c.sonar("fuego", 2)
		c.sonar("multitud", -18)
		c.sonar("campo", -6)
	else:
		c.cosa(Utileria.mesa(), .95, -.95, PI / 2, Vector3.ONE * .55)
		c.poner("J", 0, 1.35, -.65, -70, "escucha", 2, 1)
		for fila in 2:  # la tropa haciendo instrucción
			for i in 9:
				var g := c.poner("I", 0, -2.3 + i * .27, -2.35 - fila * .36, 90, "desfila", 0, 1)
				g.va = Vector2(.3, 0)
				g.frena = 60.0
				g.despues = "quieto"
				g.fase = 0.0
		c.sonar("tambores", -8)
		c.sonar("multitud", -16)
		c.sonar("campo", -8)
	for i in 2:
		c.poner("I", 0, 1.75, -1.2 + i * 1.5, -90, "quieto", 0, 2)
	var yo := c.poner("J", 0, -2.1, .15, 90, "quieto", YO, 1)
	c.contar("El campamento de Güemes, en las afueras de %s" % x.lugar if guemes else (
		"La Ciudadela, en Tucumán: los cuarteles de Belgrano" if x.lugar == "Tucumán" else "Los cuarteles de Belgrano, en %s" % x.lugar))
	c.caminar(yo, -.32, -.52, .52, "marcha", "venia")
	c.mirar(4.0, Vector3(.3, .75, 1.9), Vector3(-.4, .5, -.8), Vector3(.1, .6, 1.15), Vector3(0, .45, -.7), 42)
	await c.fundir(false)
	await c.esperar(2.9)
	c.girar(yo, 90, .2)
	c.posar(jefe, "venia")
	await c.esperar(1.0)
	return [jefe, yo]


## Te presentás ante el general: {jefe, cual (primera o cambia), datos, salida}.
func presentarse(x: Dictionary) -> void:
	var quienes := await _campamento(x)
	var jefe: Dictionary = quienes[0]
	var yo: Dictionary = quienes[1]
	var t: Dictionary = Charlas.GENERALES[x.jefe][x.cual]
	if x.cual == "cambia" and x.datos.has("sin"):
		t = t.merged({cierra = (Charlas.SIN_PAGA if x.datos.sin == "paga" else Charlas.SIN_GENTE)[x.jefe]}, true)
	await _charla(jefe, x.jefe, yo, t, 1.0, x.datos, x.salida)
	if x.salida.get("acepta", true):
		c.posar([jefe, yo], "mano")
		yo.x = -.02
	else:
		c.posar(yo, "venia")
	await c.plano(2.0, Vector3(.2, .5, .75), Vector3(.2, .42, -.6), Vector3(.2, .55, 1.1), Vector3(.2, .42, -.6), 40)


## Lo que te cuenta tu general: {jefe, motivo (el grado nuevo, o "contrato"), datos}.
func informe(x: Dictionary) -> void:
	var quienes := await _campamento(x)
	var t: Dictionary = Charlas.INFORMES[x.jefe]
	await _charla(quienes[0], x.jefe, quienes[1], {dice = t[x.motivo], respuestas = t.respuestas}, 1.0, x.datos)
	c.posar(quienes, "venia")
	await c.plano(2.0, Vector3(.2, .5, .75), Vector3(.2, .42, -.6), Vector3(.2, .55, 1.1), Vector3(.2, .42, -.6), 40)


## Venciste a un jefe del rey: {jefe, escapa, terreno, hora, clima}.
func jefe_vencido(x: Dictionary) -> void:
	c.lugar(x.terreno, x.hora, false, x.get("clima", "sol"))
	_restos(8)
	c.sonar("campo", -8)
	if not x.escapa:
		c.sonar("multitud", -16)
		c.sonar("tambores", -12)
	var viste: int = REALISTAS[x.jefe]
	var charla: Dictionary = Charlas.REALISTAS[x.jefe]
	if x.escapa:
		var el := c.poner("K", 1, 0, -.4, 25, "quieto", viste, 2)
		var suyos := []
		for i in 3:
			suyos.append(c.poner("C", 1, -.8 + i * .75, -1.2 - (i % 2) * .4, 150 + i * 20, "quieto", i * 3 + 1, 1))
		for i in 7:
			c.poner("I" if i % 2 else "F", 0, -1.6 + i * .45 + c.azar.randf_range(-.1, .1), 2.0 + (i % 2) * .3, 180, "carga", 0, 1).va = Vector2(0, -.25)
		for g in c.gente:
			if g.va != Vector2.ZERO:
				g.frena = 4.5
				g.despues = "festejo"
		c.mirar(3.9, Vector3(.5, .5, 1.5), Vector3(0, .72, -.4), Vector3(.42, .55, 1.05), Vector3(0, .76, -.4), 38)
		await c.fundir(false, .4)
		c.contar("%s: «%s»" % [x.jefe, charla.huye])
		await c.esperar(1.5)
		c.posar(el, "encabrita")
		await c.esperar(1.15)
		c.sonar("galope", 2, .1)
		for i in 3:
			c.caminar(suyos[i], -1.5 + i * 1.6, -14, 1.9, "marcha")
		c.caminar(el, .5, -14, 1.75, "marcha")
		await c.esperar(1.2)
		c.contar("%s escapó, pero perdió la batalla y buena parte de su gente" % x.jefe)
		c.apagar("galope", 3.5)
		for i in 8:
			c.fx.nube(c.piso(c.azar.randf_range(-1, 1), -1.5 - i * .6) + Vector3(0, .1, 0), 5, Color("a08a68"), .4, 2.6, Vector3(0, .15, .1), 40, .35)
		await c.plano(3.6, Vector3(.75, .8, 2.9), Vector3(.1, .5, -3), Vector3(.9, 1.5, 3.6), Vector3(.3, .5, -8), 36)
		return
	var el := c.poner("J", 1, .3, -.3, -90, "quieto", viste, 2, 1.03)
	var yo := c.poner("J", 0, -.36, -.3, 90, "quieto", YO, 2)
	for i in 9:
		var a := PI + PI * (i + .5) / 9
		var g := c.poner(["I", "F"][i % 2], 0, cos(a) * 1.75, -.3 + sin(a) * 1.35, 0, "quieto", 0, 1 + i % 2)
		g.m.rotation.y = atan2(-cos(a), -sin(a))
	for i in 3:
		c.poner("D", 1, .95 + i * .3, -.75 - (i % 2) * .25, -100, "escucha", 0, 1)
	c.bandera(0, -1.0, -1.3, 1.9, .9)
	c.contar("%s, prisionero" % x.jefe)
	c.mirar(3.2, Vector3(.5, .75, 2.3), Vector3(0, .45, -.4), Vector3(.25, .55, 1.5), Vector3(0, .42, -.35), 40)
	await c.fundir(false)
	await c.esperar(2.4)
	await _charla(el, x.jefe, yo, charla.entrega, -1.0)
	c.posar(el, "entrega")
	c.posar(yo, "mano")
	c.contar("%s queda prisionero hasta el próximo canje" % x.jefe)
	await c.plano(3.2, Vector3(0, .5, .85), Vector3(0, .4, -.3), Vector3(.1, .62, 1.35), Vector3(0, .42, -.3), 38)


## Lo que queda tirado después de una pelea: humo, sombreros y algún cañón.
func _restos(humo := 6) -> void:
	for i in humo:
		c.fx.nube(c.piso(c.azar.randf_range(-4, 4), c.azar.randf_range(-5, -1.5)) + Vector3(0, .3, 0), 8, Color("c2bbb0"), .8, 8.0, Vector3(.06, .08, 0), 25, .28)
	for i in 10:
		var m := c.cosa(Utileria.sombrero(), c.azar.randf_range(-3.5, 3.5), c.azar.randf_range(-3.5, 1.2), c.azar.randf() * TAU, Vector3.ONE * .5)
		m.rotation.z = c.azar.randf_range(-.3, .3)


## El campo después de una batalla importante: {que (canon o heridos), hombres, terreno, hora, clima, ejercito}.
func campo(x: Dictionary) -> void:
	c.lugar(x.terreno, x.hora, false, x.get("clima", "sol"))
	_restos(9)
	var yo := c.poner("K", 0, -1.5, -.9, 55, "quieto", YO, 2)
	c.bandera(0, -2.0, -1.2, 2.0, .95)
	for i in 4:  # de a dos: el que ayuda y el herido
		var z := -1.0 - i * .75
		var de := 1.45 + i * .42
		for k in 2:
			var g := c.poner("D", 1 if i == 2 and k else 0, de + k * .2, z, -90, "herido" if k else "ayuda", 0, 1)
			c.caminar(g, de + k * .2 - 5, z + .3, .2, "herido" if k else "ayuda", "quieto")
			g.fase = 0.0
	c.cosa(Figuras.carreta(true), -1.9, -3.3, 1.9, Vector3.ONE * Cinematica.TAM)
	for i in 3:
		c.poner(["M", "V", "D"][i], 0, -.75 + i * .22, -3.0 - i * .1, 100, ["escucha", "habla", "quieto"][i], i * 7)
	if x.que == "canon":
		for i in 2:
			c.cosa(Figuras.canon(), .2 + i * 1.15, .15 - i * .3, 2.6 + i * .5)
		for i in 6:
			var a := PI + TAU * i / 6
			var g := c.poner(["I", "S", "F", "D", "S", "D"][i], 0, .2 + cos(a) * .62, .15 + sin(a) * .5, 0, "festejo" if i % 2 else "quieto", 0, 1 + i % 2)
			g.m.rotation.y = atan2(-cos(a), -sin(a))
		c.sonar("multitud", -14)
	else:
		Utileria.fuego(c.campo, c.fx, c.piso(.5, -.2), .65)
		for i in 5:
			var a := .4 + TAU * i / 5
			var g := c.poner(["D", "I", "S", "D", "F"][i], 0, .5 + cos(a) * .6, -.2 + sin(a) * .5, 0, "habla" if i == 0 else "quieto", 0, 1)
			g.m.rotation.y = atan2(-cos(a), -sin(a))
		c.sonar("fuego", -3)
	c.contar(["Terminó la batalla. Tu gente junta a los heridos, los propios y los ajenos", "Los cañones del rey cambian de dueño"][int(x.que == "canon")])
	c.mirar(4.6, Vector3(2.3, .5, 1.9), Vector3(.5, .42, -.5), Vector3(1.0, .5, 2.0), Vector3(.1, .45, -.6), 42)
	await c.fundir(false)
	await c.esperar(4.0)
	c.contar("")
	c.mirar(4.6, Vector3(-.95, .62, .35), Vector3(-1.55, .75, -.9), Vector3(-.3, 1.5, 2.6), Vector3(-.6, .5, -1.6), 42)
	await c.esperar(.9)
	c.posar(yo, "venia_alto")
	await c.esperar(3.6)


## Un encuentro en el camino: {charla, terreno, hora, ejercito}.
func camino(x: Dictionary) -> void:
	var t: Dictionary = x.charla
	c.lugar(x.terreno, x.hora, false)
	c.sonar("campo", -2)
	var como: Array = {"vecina": ["M", 0, 5], "vecino": ["V", 0, 8], "gaucho": ["C", 0, 3], "chasqui": ["C", 0, 6], "soldado": ["D", 0, 0], "soldado_rey": ["D", 1, 0], "oficial": ["J", 0, 2],
		"Güemes": ["K", 0, GUEMES + 1], "Belgrano": ["J", 0, BELGRANO]}[t.quien]
	var pelaje: int = como[2] + (absi(hash(t.id)) % 20 if como[0] in ["M", "V"] else 0)
	var quien := c.poner(como[0], como[1], .75, -.3, -90, "quieto", pelaje, 0 if t.quien == "gaucho" else 1)
	var a_pie: bool = not como[0] in ["C", "K"]
	var yo := c.poner("J" if a_pie else "K", 0, -3.0, -.3, 90, "quieto", YO, 1)
	if a_pie:  # el caballo queda atrás, con un soldado
		c.poner("C", 0, -2.2, -1.25, 80, "quieto", 5, 1)
	var tropa: Array = x.ejercito.filter(func(f): return f.tipo in ["I", "F"])
	for i in 8:
		var f: Dictionary = tropa[i % tropa.size()] if tropa else {tipo = "I", cat = 0}
		var g := c.poner(f.tipo, 0, -3.6 - (i / 2) * .3, -.45 + (i % 2) * .26, 90, "quieto", 0, f.cat)
		g.fase = 0.0
		c.caminar(g, g.x + 2.0, g.z, .5, "marcha", "quieto")
	if t.id in ["carretera", "cura"]:
		c.cosa(Figuras.carreta(true), 2.75, -.95, -PI / 2 - .12, Vector3.ONE * Cinematica.TAM)
	elif t.quien in ["vecina", "vecino"]:
		c.cosa(c._casa_de({"quebrada": "quebrada", "monte": "monte"}.get(x.terreno, "valle"), hash(t.id)), 2.1, -1.9, -.5, Vector3.ONE * 1.12, .05)
		c.bicho("llama" if x.terreno in ["quebrada", "puna"] else "vaca", -.95, -2.3, -50)
		c.bicho("mula", 3.3, -.35, -100)
	elif t.quien == "Güemes":
		for i in 2:
			c.poner("C", 0, 1.6 + i * .3, -.75 + i * .8, -90, "quieto", i * 4, 0)
	var tarda := c.caminar(yo, -.05 if a_pie else -.45, -.3, 1.05 if a_pie else .95, "marcha", "quieto")
	c.mirar(3.4, Vector3(.4, .8, 2.7), Vector3(-.6, .5, -.4), Vector3(.45, .62, 1.7), Vector3(.25, .5, -.35), 42)
	c.contar(x.donde)
	await c.fundir(false)
	await c.esperar(tarda - .2)
	await _charla(quien, t.nombre, yo, t, 1.0, {}, x.salida)


## El final del capítulo 1: {jefe, ejercito, tablero, lugar, hora}. Forman las dos tropas, llega la carta de San Martín y la columna sale para Cuyo.
func cierre(x: Dictionary) -> void:
	c.plaza(x.tablero, x.hora)
	var tropa: Array = x.ejercito.filter(func(f): return f.tipo in ["I", "F"])
	for lado: float in [-1.0, 1.0]:  # la tuya a la izquierda; la del general, a la derecha
		for i in 27:
			var f: Dictionary = tropa[(i / 9) % tropa.size()] if lado < 0 and tropa else {tipo = "I", cat = 0 if x.jefe == "Güemes" else 2}
			var g := c.poner(f.tipo, 0, lado * (1.05 + (i % 3) * .27), -6.2 + (i / 3) * .52, -90 * lado, "quieto", 0, f.cat)
			g.fase = 0.0
		for i in 3:
			c.bandera(0, lado * 1.95, -5.8 + i * 2.1, 1.95, .8)
	c.vecinos(40, -1.0, 5.5)
	var yo := c.poner("K", 0, -.36, -.9, 0, "quieto", YO, 2)
	var jefe := c.poner("K", 0, .42, -1.0, 0, "quieto", persona(x.jefe), 2)
	c.sonar("tambores", -3)
	c.contar("Tu tropa y la de %s, formadas en la plaza de %s" % [x.jefe, x.lugar])
	c.mirar(4.2, Vector3(1.5, 2.3, 3.6), Vector3(0, .6, -3), Vector3(.5, 1.0, 2.0), Vector3(0, .65, -1.6), 44)
	await c.fundir(false)
	await c.esperar(3.7)
	# El chasqui
	c.apagar("tambores", .6)
	c.sonar("galope", 3, .2)
	var ch := c.poner("C", 0, .05, 8.5, 180, "marcha", 6, 0)
	var tarda := c.caminar(ch, .05, .55, 2.1, "marcha", "quieto")
	c.contar("Un chasqui, a todo galope, desde Mendoza")
	c.mirar(tarda, Vector3(-.85, .5, -.5), Vector3(.1, .6, 5), Vector3(-1.0, .62, -.3), Vector3(.05, .72, .9), 40)
	await c.esperar(tarda)
	c.apagar("galope", .2)
	c.posar(ch, "venia_alto")
	await c.esperar(.9)
	# La carta, de cerca
	var m := c.cosa(Utileria.carta(), 0, -.2)
	m.position = c.piso(-.15, -.18) + Vector3(0, .78, 0)
	m.rotation = Vector3(-.25, .12, .04)
	m.scale = Vector3.ONE * 1.2
	c.contar("La manda San Martín")
	await c.plano(2.6, m.position + Vector3(.02, .1, .5), m.position, m.position + Vector3(.01, .07, .36), m.position, 34)
	m.queue_free()
	c.sobre_el_hombro(jefe, yo, -1, .9)
	await c.habla(jefe, x.jefe, "Lo pide a usted, y a los mejores que tenga. Vaya. El norte lo cuidamos nosotros." if x.jefe == "Güemes" else "San Martín no pide dos veces. Vaya con él: lo que empezamos acá se termina del otro lado de los Andes.", [yo])
	c.callar()
	# La columna sale para Cuyo
	_vaciar()
	var largo := c.formar(x.ejercito)
	c.vecinos(80, -7.5, 6)
	var queda := c.poner("K", 0, -1.25, 2.2, 60, "quieto", persona(x.jefe), 2)
	c.cabeza = 2.4
	c.marcha = Cinematica.ANDA
	c.sonar("tambores")
	c.sonar("multitud", -5)
	c.sonar("campanas", -9)
	c.papelitos(Vector3(0, 2.6, 0))
	c.contar("Tus mejores hombres marchan a Cuyo")
	c.mirar(3.8, Vector3(-1.9, 1.05, 1.5), Vector3(.1, .6, 2.6), Vector3(-1.95, 1.1, 1.3), Vector3(.1, .55, 3.2), 44)
	await c.esperar(1.2)
	c.posar(queda, "venia_alto")
	await c.esperar(2.6)
	c.cabeza = minf(largo * .5 + 1, 4.5)
	c.contar("")
	c.mirar(5.6, Vector3(.4, 1.0, 6.4), Vector3(0, .6, 0), Vector3(.7, 3.0, 8.0), Vector3(0, 1.0, -2), 42)
	await c.esperar(1.0)
	c.cinta("A los Andes", "Termina el capítulo 1, La Campaña del Norte")
	await c.esperar(4.6)
