extends RefCounted
## Las posturas que los minijuegos necesitan y el juego no tiene: el duelo, las boleadoras y la mesa de truco.
## Se calculan igual que las otras (scripts/poses.gd) y se agregan al final de la misma textura, sin tocar esos archivos.

const Poses := preload("res://scripts/poses.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")

## grupo, cuadros, si da la vuelta
const LISTA := {
	d_guardia = ["J", 56, true], f_guardia = ["J", 56, true], d_paso = ["J", 24, true], f_paso = ["J", 24, true],
	d_prep_0 = ["J", 20, false], d_prep_1 = ["J", 20, false], d_prep_2 = ["J", 20, false],
	d_tajo_0 = ["J", 40, false], d_tajo_1 = ["J", 40, false], d_tajo_2 = ["J", 40, false],
	d_agacha = ["J", 12, false], d_desvia = ["J", 12, false], d_salta = ["J", 12, false],
	d_sube = ["J", 20, false], d_quite = ["J", 26, false], d_vuela = ["J", 34, false],
	d_rebote = ["J", 44, false], d_pasado_0 = ["J", 40, false], d_pasado_2 = ["J", 40, false],
	d_golpe_0 = ["J", 36, false], d_golpe_1 = ["J", 36, false], d_golpe_2 = ["J", 36, false],
	d_tierra = ["J", 24, false], d_ciego = ["J", 32, true], d_cede = ["J", 72, false], d_vence = ["J", 64, false],
	t_mano = ["J", 24, true], t_piensa = ["J", 24, true], t_sombrero = ["J", 24, true], t_costado = ["J", 24, true],
	t_rie = ["J", 20, true], t_tira = ["J", 16, false], t_fijo = ["J", 24, true], t_bigote = ["J", 24, true],
	b_galopa = ["C", 20, true], b_revolea = ["C", 20, true], b_huye = ["C", 20, true], b_tira = ["C", 14, false],
}
static var _listo := false
static var hojas := {}  # fila -> dónde queda el arma, para dibujar la estela


static func agregar() -> void:
	if _listo:
		return
	_listo = true
	var mat := Cuerpos.material()
	var vieja: Image = (mat.get_shader_parameter("poses") as ImageTexture).get_image()
	var datos := vieja.get_data().to_float32_array()
	var fila := vieja.get_height()
	for pose: String in LISTA:
		var x: Array = LISTA[pose]
		Cuerpos._filas[x[0] + pose] = [fila, x[1], x[2]]
		for i: int in x[1]:
			var k: float = float(i) / (x[1] if x[2] else x[1] - 1)
			var huesos := Poses.huesos(_armar(pose, k), x[0] == "C", false)
			if pose.begins_with("d_"):
				hojas[fila] = huesos[Poses.ARMA]
			for t in huesos:
				var b := t.basis
				datos.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z])
			fila += 1
	mat.set_shader_parameter("poses", ImageTexture.create_from_image(Image.create_from_data(vieja.get_width(), fila, false, Image.FORMAT_RGBAF, datos.to_byte_array())))


static func _armar(pose: String, k: float) -> Poses.Pose:
	if pose.begins_with("b_"):
		return _boleador(pose, k)
	if pose.begins_with("t_"):
		return _en_la_mesa(pose, k)
	return _duelo(pose, k)


# --- El duelo: la derecha adelante, el sable entre los dos ---
# Los tiempos: CONTACTO es en qué parte del golpe la hoja llega al otro; todo lo demás se acomoda a eso.

const TAJO := .56  # segundos que dura el golpe entero
const CONTACTO := .10  # segundos hasta que llega
const PASO_LARGO := .16  # lo que avanza cada paso, en medidas del cuerpo
const RECULA := .2  # lo que lo corren con un golpe


static func _con_sable(p: Poses.Pose, mano: Vector3, hoja: Vector3) -> Poses.Pose:
	p.md = mano
	p.a0 = mano
	p.a1 = mano + hoja.normalized()
	return p


## Una postura a partir de otra, con la mano y la hoja donde se pide.
static func _de(g: Poses.Pose, d: Dictionary, mano: Vector3, hoja: Vector3) -> Poses.Pose:
	return _con_sable(g.con(d), mano, hoja)


## Como Poses._claves, pero la hoja gira en arco y nunca se acorta ni pasa por el medio del cuerpo.
static func _tramos(l: Array, k: float) -> Poses.Pose:
	for i in range(1, l.size()):
		if k <= l[i][0]:
			var a: Poses.Pose = l[i - 1][1]
			var b: Poses.Pose = l[i][1]
			var f: float = (k - l[i - 1][0]) / (l[i][0] - l[i - 1][0])
			match l[i][2] if l[i].size() > 2 else "suave":
				"cae": f = f * f
				"frena": f = 1 - (1 - f) * (1 - f)
				"parejo": pass
				_: f = smoothstep(0, 1, f)
			var p := a.mezcla(b, f)
			return _con_sable(p, p.md, (a.a1 - a.a0).normalized().slerp((b.a1 - b.a0).normalized(), f))
	return l[-1][1]


## Un pie que se levanta, avanza y vuelve a pisar entre a y b.
static func _pisada(k: float, a: float, b: float) -> Array:
	var f := clampf((k - a) / (b - a), 0, 1)
	return [smoothstep(0, 1, f), sin(f * PI)]


static func _guardia(facon := false) -> Poses.Pose:
	var p := Poses.Pose.new()
	p.c = Vector3(0, .41, -.005)
	p.gc = Vector3(0, .55, 0)
	p.t = Vector3(.13, .1, 0)
	p.cab = Vector3(-.08, -.62, 0)
	p.pd = Vector3(-.05, .05, .2); p.pi = Vector3(.06, .05, -.17)
	p.fi = .25
	p.abre = .2
	p.mi = Vector3(.24, .62, -.15)
	_con_sable(p, Vector3(-.12, .62, .27), Vector3(.05, .55, .8))
	if facon:
		# El poncho en el brazo izquierdo, adelante, y el facón bajo
		p.gc.y = -.1; p.t.y = -.1; p.cab.y = .2
		p.c.y = .385; p.t.x = .24
		p.mi = Vector3(.07, .74, .25)
		p.gi = Vector3(-.6, .6, .2)
		_con_sable(p, Vector3(-.19, .56, .12), Vector3(.1, .25, 1))
	return p


## Cómo se arma cada golpe (0 a la cabeza, 1 estocada, 2 a las piernas): bien distintos, para que se lean de lejos.
static func _prepara(cual: int) -> Poses.Pose:
	var g := _guardia()
	match cual:
		0:
			return _de(g, {c = Vector3(0, .44, -.07), t = Vector3(-.16, -.4, 0), cab = Vector3(.05, -.12, 0), mi = Vector3(.17, .74, .17), pd = Vector3(-.05, .05, .14), fd = .15},
				Vector3(-.18, 1.04, -.05), Vector3(-.08, .7, -.7))
		1:
			return _de(g, {c = Vector3(0, .375, -.1), t = Vector3(.12, -.6, 0), cab = Vector3(-.05, .08, 0), mi = Vector3(.1, .74, .25), pd = Vector3(-.05, .05, .16), cd = Vector3(-.35, -.25, -1)},
				Vector3(-.2, .63, -.02), Vector3(.1, .1, 1))
	return _de(g, {c = Vector3(0, .31, -.07), t = Vector3(.45, -.55, 0), cab = Vector3(-.35, .02, 0), mi = Vector3(.2, .5, .16), pd = Vector3(-.06, .05, .16), pi = Vector3(.07, .05, -.2)},
		Vector3(-.28, .42, -.16), Vector3(-.45, -.1, -.85))


## La hoja en el momento en que llega.
static func _golpea(cual: int) -> Poses.Pose:
	var g := _guardia()
	g.fi = .75
	match cual:
		0:
			return _de(g, {c = Vector3(0, .385, .09), pd = Vector3(-.05, .05, .33), pi = Vector3(.05, .05, -.2), t = Vector3(.28, .3, 0), cab = Vector3(-.2, -.8, 0), mi = Vector3(.24, .6, -.2)},
				Vector3(-.09, .90, .38), Vector3(-.05, .1, 1))
		1:
			return _de(g, {c = Vector3(0, .33, .13), pd = Vector3(-.05, .05, .42), pi = Vector3(.05, .05, -.2), t = Vector3(.3, .42, 0), cab = Vector3(-.22, -.9, 0), mi = Vector3(.2, .62, -.24)},
				Vector3(-.04, .655, .49), Vector3(.02, -.01, 1))
	return _de(g, {c = Vector3(0, .295, .08), pd = Vector3(-.06, .05, .34), pi = Vector3(.06, .05, -.22), t = Vector3(.6, .3, 0), cab = Vector3(-.5, -.8, 0), mi = Vector3(.26, .5, -.16)},
		Vector3(-.06, .37, .41), Vector3(-.05, -.24, 1))


## Hasta dónde sigue la hoja si nada la frena.
static func _sigue(cual: int) -> Poses.Pose:
	var p := _golpea(cual)
	match cual:
		0:
			return _de(p, {t = Vector3(.36, .62, -.05), c = p.c + Vector3(0, -.02, .015), cab = Vector3(-.25, -1.05, 0)}, Vector3(.1, .74, .35), Vector3(.72, -.12, .68))
		1:
			return _de(p, {t = Vector3(.33, .47, 0), c = p.c + Vector3(0, -.01, .015)}, Vector3(-.03, .635, .505), Vector3(.02, -.05, 1))
	return _de(p, {t = Vector3(.55, .6, 0), c = p.c + Vector3(0, .01, .01), cab = Vector3(-.45, -1.0, 0)}, Vector3(.12, .36, .35), Vector3(.82, -.08, .6))


static func _duelo(pose: String, k: float) -> Poses.Pose:
	var g := _guardia()
	var o := sin(k * TAU)
	var suelta := false
	match pose:
		"d_guardia", "f_guardia":
			# Nunca quietos: el peso va de una pierna a la otra, la punta busca un hueco y cada tanto amenaza
			g = _guardia(pose == "f_guardia")
			var hoja := g.a1 - g.a0
			var tienta := smoothstep(.5, .56, k) * (1 - smoothstep(.6, .72, k))
			g.c += Vector3(.006 * sin(k * TAU * 2), .010 * cos(k * TAU * 3) - .012 * tienta, .022 * o + .025 * tienta)
			g.gc.y += .05 * sin(k * TAU + .6)
			g.t += Vector3(.02 * sin(k * TAU * 3 + .5) + .05 * tienta, .06 * o + .08 * tienta, .015 * o)
			g.cab.y -= .11 * o + .08 * tienta
			g.fd = .0
			g.mi += Vector3(.012 * o, .018 * sin(k * TAU * 3), .015 * cos(k * TAU))
			_con_sable(g, g.md + Vector3(.012 * cos(k * TAU * 2), .016 * sin(k * TAU * 3 + 1.0), .014 * o + .06 * tienta),
				hoja + Vector3(.10 * sin(k * TAU * 2), .11 * cos(k * TAU * 2) - .3 * tienta, 0))
		"d_paso", "f_paso":
			# Pie de adelante, pie de atrás: el que apoya no se mueve del piso
			g = _guardia(pose == "f_paso")
			var a := _pisada(k, .0, .45)
			var b := _pisada(k, .5, .95)
			g.pd += Vector3(0, .035 * a[1], PASO_LARGO * (a[0] - k))
			g.pi += Vector3(0, .03 * b[1], PASO_LARGO * (b[0] - k))
			g.fd = -.18 * a[1]
			g.c += Vector3(0, .012 * cos(k * TAU * 2), .0)
			g.t.x += .03 * o
			_con_sable(g, g.md + Vector3(0, .01 * o, 0), g.a1 - g.a0 + Vector3(0, .06 * o, 0))
		"d_prep_0", "d_prep_1", "d_prep_2":
			# Se carga en la pierna de atrás, y al final levanta el pie de adelante para salir
			var cual := int(pose.right(1))
			var p := _prepara(cual)
			var hoja := p.a1 - p.a0
			var carga := g.con({c = g.c + Vector3(0, -.035, -.03), t = g.t + Vector3(.06, -.12, 0)})
			_con_sable(carga, g.md.lerp(p.md, .3) + Vector3(-.05, 0, .03), (g.a1 - g.a0).slerp(hoja.normalized(), .25))
			var mas := _de(p, {t = p.t + Vector3(-.05, -.12, 0), cab = p.cab + Vector3(.02, .1, 0), c = p.c + Vector3(0, -.015, -.02)}, p.md + Vector3(-.01, .01, -.025), hoja + Vector3(0, 0, -.1) * float(cual != 1))
			var sale := mas.con({c = mas.c + Vector3(0, -.01, .03), pd = p.pd + Vector3(0, .045, .07), fd = -.25})
			g = _tramos([[0.0, g], [.2, carga], [.5, p, "frena"], [.85, mas], [1.0, sale, "cae"]], k)
		"d_tajo_0", "d_tajo_1", "d_tajo_2":
			var cual := int(pose.right(1))
			var de := _duelo("d_prep_%d" % cual, 1.0)
			var p := _golpea(cual)
			var fin := _sigue(cual)
			var en := CONTACTO / TAJO
			# Primero va la cadera, después el brazo y al final la hoja
			var medio := de.mezcla(p, .5)
			match cual:
				0: _con_sable(medio, Vector3(-.2, 1.07, .16), Vector3(-.28, .95, -.05))
				1: _con_sable(medio, Vector3(-.16, .66, .2), Vector3(.05, .05, 1))
				2: _con_sable(medio, Vector3(-.26, .36, .12), Vector3(-.95, -.16, .1))
			medio.pd = Vector3(-.05, .085, .28); medio.fd = -.2
			var vuelve := g.mezcla(fin, .4)
			_con_sable(vuelve, Vector3(-.02, .62, .32) if cual != 1 else Vector3(-.1, .66, .3), Vector3(.35, .5, .75) if cual != 1 else Vector3(0, .3, 1))
			vuelve.pd = Vector3(-.05, .08, .27); vuelve.fd = -.1
			vuelve.pi = Vector3(.06, .05, -.18)
			var para := .52 if cual != 1 else .4  # la estocada se saca enseguida
			g = _tramos([[0.0, de], [en * .55, medio, "parejo"], [en, p, "parejo"], [en + .15, fin, "frena"], [para, fin.con({c = fin.c + Vector3(0, -.008, 0)})], [para + .24, vuelve], [1.0, g]], k)
		"d_agacha":
			g = _tramos([[0.0, g], [.7, _agachado(), "frena"], [1.0, _agachado().con({c = Vector3(0, .222, -.03)})]], k)
		"d_sube":
			var p := _agachado()
			var bien_abajo := _de(p, {c = Vector3(.01, .2, -.045), t = Vector3(.72, .12, .06), cab = Vector3(-.35, -.55, 0)}, Vector3(-.21, .4, .14), Vector3(-.55, .65, .2))
			g = _tramos([[0.0, p], [.18, bien_abajo, "frena"], [.4, p], [1.0, g]], k)
		"d_desvia":
			g = _tramos([[0.0, g], [.7, _para(), "frena"], [1.0, _para()]], k)
		"d_quite":
			# Recibe la hoja con el tercio fuerte, cede un poco y la saca para afuera
			var p := _para()
			var cede := _de(p, {c = p.c + Vector3(0, -.02, -.035), t = Vector3(-.05, -.2, .03)}, Vector3(-.06, .62, .22), Vector3(-.02, .98, .05))
			var saca := _de(p, {c = Vector3(0, .4, .02), t = Vector3(.12, .3, 0), cab = Vector3(-.08, -.8, 0)}, Vector3(.08, .66, .32), Vector3(.75, .6, .35))
			var en := CONTACTO / .46
			g = _tramos([[0.0, p], [en, p], [en + .1, cede, "frena"], [.55, saca, "suave"], [1.0, g]], k)
		"d_salta":
			g = _tramos([[0.0, g], [.6, _agazapado(), "frena"], [1.0, _agazapado().con({c = Vector3(0, .3, -.012)})]], k)
		"d_vuela":
			# Sube rápido, encoge las piernas arriba y cae doblando las rodillas
			var a := _agazapado()
			var estira := _de(a, {c = Vector3(0, .47, .0), t = Vector3(.12, .1, 0), pd = Vector3(-.05, .12, .1), pi = Vector3(.06, .12, -.1), fd = .9, fi = .9, mi = Vector3(.28, .8, -.02)}, Vector3(-.2, .76, .24), Vector3(-.1, .8, .5))
			var alto := _de(a, {c = Vector3(0, .60, .0), t = Vector3(.45, .1, 0), cab = Vector3(-.4, -.62, 0), pd = Vector3(-.07, .37, .15), pi = Vector3(.07, .34, -.08), fd = .35, fi = .75, abre = .45, mi = Vector3(.3, .93, .02)}, Vector3(-.23, .88, .2), Vector3(-.25, .85, .4))
			var baja := _de(a, {c = Vector3(0, .5, .0), t = Vector3(.2, .1, 0), pd = Vector3(-.05, .1, .17), pi = Vector3(.06, .12, -.12), fd = .5, fi = .7, mi = Vector3(.3, .82, -.05)}, Vector3(-.2, .78, .24), Vector3(-.1, .7, .6))
			var cae := _de(a, {c = Vector3(0, .285, .01), t = Vector3(.45, .12, 0), cab = Vector3(-.4, -.6, 0), mi = Vector3(.29, .5, .0)}, Vector3(-.16, .5, .27), Vector3(0, .35, .9))
			g = _tramos([[0.0, a], [.1, estira, "parejo"], [.22, alto, "frena"], [.38, alto.con({c = Vector3(0, .59, .0)})], [.52, baja, "cae"], [.57, a, "parejo"], [.66, cae, "frena"], [1.0, g]], k)
		"d_golpe_0", "d_golpe_1", "d_golpe_2":
			g = _golpeado(int(pose.right(1)), k)
		"d_rebote":
			# Le sacaron la hoja: el brazo se le va para arriba y para afuera, y queda regalado
			var en := _golpea(1)
			var vuela := _de(g, {c = Vector3(.01, .425, -.06), t = Vector3(-.22, -.35, .12), cab = Vector3(-.05, -.15, 0), pd = Vector3(-.05, .06, .15), pi = Vector3(.07, .05, -.25), fi = .5, mi = Vector3(.3, .72, .12)},
				Vector3(-.33, .93, .02), Vector3(-.55, .8, -.15))
			var flojo := _de(g, {c = Vector3(.0, .385, -.045), t = Vector3(.2, -.15, .08), cab = Vector3(-.12, -.35, 0), pd = Vector3(-.05, .05, .14), pi = Vector3(.07, .05, -.24), fi = .4, mi = Vector3(.29, .56, .08)},
				Vector3(-.31, .52, .1), Vector3(-.5, -.12, .85))
			g = _tramos([[0.0, en], [.17, vuela, "frena"], [.3, vuela.con({t = vuela.t + Vector3(-.05, -.05, .03)})], [.52, flojo], [.72, flojo.con({c = Vector3(0, .395, -.04), t = Vector3(.26, -.12, .05)})], [1.0, g]], k)
		"d_pasado_0", "d_pasado_2":
			# Le erró: el envión lo da vuelta y lo deja de costado
			var cual := int(pose.right(1))
			var en := _golpea(cual)
			var fin := _sigue(cual)
			var largo := _de(fin, {c = Vector3(.02, .33 if cual == 0 else .3, .1), t = Vector3(.5, .85, -.12), cab = Vector3(-.3, -1.0, 0), mi = Vector3(.3, .55, -.1), pi = Vector3(.03, .05, -.14)},
				Vector3(.2, .62 if cual == 0 else .45, .24), Vector3(.95, -.25 if cual == 0 else .1, .1))
			var flojo := _de(g, {c = Vector3(.01, .365, .02), t = Vector3(.42, .5, -.05), cab = Vector3(-.28, -.95, 0), pd = Vector3(-.05, .05, .24), mi = Vector3(.3, .56, -.05)}, Vector3(.1, .48, .28), Vector3(.7, -.35, .6))
			g = _tramos([[0.0, en], [.1, fin, "parejo"], [.24, largo, "frena"], [.5, flojo], [.68, flojo.con({c = Vector3(.01, .375, .015)})], [1.0, g]], k)
		"d_tierra":
			var p := g.con({c = Vector3(0, .3, 0), t = Vector3(.6, .2, 0), cab = Vector3(-.5, -.7, 0), mi = Vector3(.12, .13, .2), gi = Vector3.ZERO})
			var atras := g.con({c = Vector3(0, .38, -.04), t = Vector3(.1, .35, 0), cab = Vector3(-.1, -.8, 0), mi = Vector3(.3, .5, -.05), gi = Vector3.ZERO, ai = .1})
			var q := g.con({c = Vector3(0, .4, .04), t = Vector3(.16, -.45, 0), cab = Vector3(-.1, -.1, 0), mi = Vector3(.04, .86, .34), gi = Vector3.ZERO, ai = .0})
			g = Poses._claves([[0.0, g], [.32, p], [.46, atras], [.58, q, "cae"], [.75, q], [1.0, g]], k)
		"d_ciego":
			# Se tapa los ojos y tira manotazos con el sable
			var b := cos(k * TAU)
			g.c += Vector3(.015 * o, -.01, -.03 + .02 * b)
			g.t = Vector3(.2 + .06 * b, -.1 + .3 * o, .07 * o); g.cab = Vector3(.3, -.35 - .2 * o, .1 * b)
			g.mi = Vector3(.03, .93, .17); g.ci = Vector3(1, -.2, .2)
			g.pd.z += .03 * b; g.pi.z -= .03 * b
			_con_sable(g, Vector3(-.16 + .12 * o, .68 + .05 * b, .26), Vector3(.9 * o, .15 + .2 * b, .8))
		"d_cede":
			suelta = true
			g = _rendido(k)
		"d_vence":
			var de := g
			var en := _de(g, {c = Vector3(0, .43, .03), t = Vector3(.1, .3, 0), cab = Vector3(.02, -.8, 0), pd = Vector3(-.05, .05, .2), pi = Vector3(.05, .05, -.15), fi = .15, mi = Vector3(.2, .56, -.15)}, Vector3(-.05, .68, .37), Vector3(.0, -.2, 1))
			var alto := Poses.Pose.new()
			alto.gc = Vector3(0, .15, 0); alto.cab = Vector3(-.06, -.15, 0); alto.mi = Vector3(.19, .47, .0)
			alto.pd = Vector3(-.055, .05, .05); alto.pi = Vector3(.06, .05, -.04)
			var saluda := _de(alto, {}, Vector3(-.07, .74, .19), Vector3(.0, 1, .06))
			var baja := _de(alto, {t = Vector3(.02, .05, 0)}, Vector3(-.25, .47, .16), Vector3(-.35, -.42, .8))
			g = _tramos([[0.0, de], [.2, en], [.52, en.con({c = Vector3(0, .435, .035)})], [.68, saluda], [.82, saluda], [.93, baja], [1.0, baja]], k)
	if not suelta:
		Poses._empunar(g)
	return Poses._agarrar(g)


static func _agachado() -> Poses.Pose:
	return _de(_guardia(), {c = Vector3(0, .235, -.02), t = Vector3(.58, .1, 0), cab = Vector3(-.45, -.6, 0), pd = Vector3(-.08, .05, .17), pi = Vector3(.08, .05, -.17), fi = .7, mi = Vector3(.22, .34, .02), abre = .35},
		Vector3(-.2, .45, .17), Vector3(-.45, .75, .25))


static func _agazapado() -> Poses.Pose:
	return _de(_guardia(), {c = Vector3(0, .31, -.01), t = Vector3(.42, .1, 0), cab = Vector3(-.35, -.6, 0), pd = Vector3(-.05, .05, .13), pi = Vector3(.06, .05, -.13), fi = .35, mi = Vector3(.26, .42, -.16)},
		Vector3(-.18, .52, .2), Vector3(-.05, .6, .75))


static func _para() -> Poses.Pose:
	return _de(_guardia(), {c = Vector3(0, .405, -.05), t = Vector3(.02, -.15, 0), cab = Vector3(-.02, -.4, 0)}, Vector3(-.08, .60, .27), Vector3(.06, .97, .14))


## Los golpes recibidos. El cuerpo entero recula: el pie de atrás sale enseguida a buscar apoyo y el de adelante lo sigue.
static func _golpeado(cual: int, k: float) -> Poses.Pose:
	var g := _guardia()
	var p: Poses.Pose
	var q: Poses.Pose
	match cual:
		0:  # la cabeza se le va y se lleva la mano a la cara
			p = _de(g, {c = Vector3(.01, .43, -.07), t = Vector3(-.34, .3, .14), cab = Vector3(-.5, .1, .38), mi = Vector3(.3, .74, .02)}, Vector3(-.31, .72, .08), Vector3(-.6, .7, .2))
			q = _de(g, {c = Vector3(0, .385, -.05), t = Vector3(.28, .0, .05), cab = Vector3(.25, -.35, .1), mi = Vector3(.05, .84, .19), ci = Vector3(1, -.4, .3)}, Vector3(-.26, .53, .17), Vector3(-.35, .1, .9))
		1:  # se dobla por la panza
			p = _de(g, {c = Vector3(0, .38, -.15), t = Vector3(.4, .1, 0), cab = Vector3(.2, -.55, 0), mi = Vector3(.2, .6, .2)}, Vector3(-.24, .5, .2), Vector3(-.5, .15, .8))
			q = _de(g, {c = Vector3(0, .37, -.08), t = Vector3(.44, .0, .04), cab = Vector3(-.3, -.5, 0), mi = Vector3(.05, .56, .12), ci = Vector3(1, -.3, -.1)}, Vector3(-.22, .52, .2), Vector3(-.2, .25, .9))
		_:  # se le afloja la pierna de adelante
			p = _de(g, {c = Vector3(-.02, .325, -.07), t = Vector3(.45, .1, -.2), cab = Vector3(-.2, -.55, .15), pd = Vector3(-.03, .13, .02), fd = .5, mi = Vector3(.32, .62, .02), abre = .05}, Vector3(-.3, .6, .12), Vector3(-.65, .55, .4))
			q = _de(g, {c = Vector3(.015, .355, -.06), t = Vector3(.4, .1, .05), cab = Vector3(-.25, -.6, 0), pd = Vector3(-.05, .05, .12), fd = .3, mi = Vector3(.12, .42, .08)}, Vector3(-.22, .52, .2), Vector3(-.15, .35, .85))
	var r := _tramos([[0.0, g], [.14, p, "frena"], [.3, p.con({c = p.c + Vector3(0, -.012, -.01)})], [.55, q], [.7, q], [1.0, g]], k)
	# Los pies pisan de verdad mientras el cuerpo va para atrás
	var va := RECULA * (1 - exp(-3.2 * k)) / (1 - exp(-3.2))
	var b := _pisada(k, .02, .3)
	var a := _pisada(k, .24, .56)
	r.pi += Vector3(0, .045 * b[1], va - RECULA * b[0] - .02 * b[0] * (1 - a[0]))
	r.fi = lerpf(r.fi, .1, b[1])
	r.pd += Vector3(0, .035 * a[1], va - RECULA * a[0])
	r.pd.z = minf(r.pd.z, .3)
	return r


## El final del que pierde: trastabilla, el sable se le va por el aire, y cae de rodillas.
static func _rendido(k: float) -> Poses.Pose:
	var g := _guardia()
	var de := _golpeado(0, .12)
	var p := g.con({c = Vector3(.01, .42, -.1), t = Vector3(-.38, .35, .16), cab = Vector3(-.4, .0, .2), mi = Vector3(.32, .8, .05), md = Vector3(-.36, .86, .05), pi = Vector3(.08, .05, -.3), pd = Vector3(-.05, .07, .1), fi = .4})
	var paso := g.con({c = Vector3(-.01, .38, -.06), t = Vector3(.1, .1, -.12), cab = Vector3(.1, -.3, 0), mi = Vector3(.3, .6, .12), md = Vector3(-.3, .6, .1), pd = Vector3(-.06, .05, -.16), pi = Vector3(.07, .05, .06), fi = 0.0, fd = .3})
	var rodilla := g.con({gc = Vector3(0, .15, 0), c = Vector3(0, .25, -.02), t = Vector3(.35, 0, 0), cab = Vector3(.1, -.1, 0), pi = Vector3(.07, .05, .17), pd = Vector3(-.07, .05, -.23), fd = 1.1, fi = 0.0, mi = Vector3(.2, .42, .2), md = Vector3(-.26, .42, .12)})
	var vencido := rodilla.con({c = Vector3(0, .24, -.03), t = Vector3(.55, 0, .03), cab = Vector3(.5, 0, 0), mi = Vector3(.09, .37, .2), md = Vector3(-.2, .24, .1)})
	var r := Poses._claves([[0.0, de], [.1, p, "frena"], [.2, p], [.36, paso], [.46, paso.con({c = Vector3(0, .34, -.03)})], [.6, rodilla, "cae"], [.66, rodilla.con({c = Vector3(0, .235, -.02), t = Vector3(.48, 0, 0)}), "frena"], [.85, vencido], [1.0, vencido]], k)
	r.gm = Vector3.ZERO; r.gi = Vector3.ZERO
	r.ad = .5
	# El sable: sale de la mano dando vueltas, pica y queda en el pasto
	var f := clampf(k / .4, 0, 1)
	var sale := de.a0
	var eje := (de.a1 - de.a0).normalized()
	var en := sale.lerp(Vector3(-.62, .035, -.35), f) + Vector3(0, 2.1 * f * (1 - f), 0)
	var bota := clampf((k - .4) / .1, 0, 1)
	en += Vector3(-.05 * bota, .09 * sin(bota * PI), -.05 * bota)
	var tirado := Vector3(-.75, .0, -.6).normalized()
	var giro := eje.rotated(Vector3(-.3, 0, 1).normalized(), f * TAU * 1.5)
	giro = giro.slerp(tirado, smoothstep(.7, 1, f)) if giro.dot(tirado) > -.98 else giro
	r.a0 = en
	r.a1 = en + giro
	r.filo = r.filo.lerp(Vector3(.4, .15, -.5), smoothstep(.6, 1, f))
	return r


# --- El truco: sentado no hay, así que está de pie detrás de los cajones, con las cartas en la izquierda ---

static func _en_la_mesa(pose: String, k: float) -> Poses.Pose:
	var p := Poses.Pose.new()
	var o := sin(k * TAU)
	p.con_arma = 0
	p.c = Vector3(.004 * o, .465 + .002 * cos(k * TAU * 2), 0)
	p.t = Vector3(.1 + .012 * o, .02 * o, 0)
	p.cab = Vector3(.12, .04 * o, 0)
	p.mi = Vector3(.07, .66, .2)  # las cartas
	p.gi = Vector3(-.2, 1, .15)
	p.md = Vector3(-.16, .55, .16)
	match pose:
		"t_mano":
			p.cab = Vector3(.17, .1 + .05 * o, 0)
		"t_fijo":
			p.cab = Vector3(-.03, 0, 0)
		"t_piensa":
			p.cab = Vector3(.22, .12, .05)
			p.md = Vector3(-.03, .755 + .006 * sin(k * TAU * 3), .17)
			p.cd = Vector3(-.6, -1, .1)
		"t_sombrero":
			p.cab = Vector3(.12, -.12, -.05)
			p.md = Vector3(-.075, .87 + .008 * sin(k * TAU * 2), .15)
			p.cd = Vector3(-1, -.5, .2)
		"t_bigote":
			p.cab = Vector3(.0, .1, .06)
			p.md = Vector3(-.03 - .012 * sin(k * TAU * 3), .755, .17)
			p.cd = Vector3(-.6, -1, .1)
		"t_costado":
			p.cab = Vector3(.1, -.75 + .05 * o, 0)
			p.t.y = -.08
		"t_rie":
			var r := absf(sin(k * TAU * 2))
			p.t = Vector3(-.1 + .05 * r, 0, 0); p.cab = Vector3(-.28 + .08 * r, .05, 0)
			p.c.y += .006 * r
			p.md = Vector3(-.1, .58, .13)
		"t_tira":
			var q := p.con({t = Vector3(.34, .15, 0), cab = Vector3(.05, -.1, 0), md = Vector3(-.03, .62, .37)})
			var alto := p.con({md = Vector3(-.12, .8, .2)})
			return Poses._agarrar(Poses._claves([[0.0, p], [.3, alto], [.5, q, "cae"], [.7, q], [1.0, p]], k))
	return Poses._agarrar(p)


# --- Las boleadoras, al galope ---

static func _boleador(pose: String, k: float) -> Poses.Pose:
	var p := Poses.armar("C", "carga", k if pose != "b_tira" else fposmod(k * 1.0, 1))
	p.con_arma = 0
	p.gm = Vector3.ZERO
	p.vd = Vector3.ZERO
	p.cd = Vector3.ZERO
	var a := k * TAU
	match pose:
		"b_galopa":
			p.md = Vector3(-.2, 1.0, .12)
			p.gm = Vector3(-.2, 1, .3)
		"b_huye":
			p.t = Vector3(.5, .12 * sin(a), 0)
			p.md = Vector3(-.12, 1.02, .28)
			p.gm = Vector3(-.2, 1, .4)
		"b_revolea":
			p.t.x = .14
			p.md = Vector3(-.19 + .045 * cos(a), 1.6, .06 + .045 * sin(a))
			p.gm = Vector3(.25 * cos(a), 1, .25 * sin(a))
		"b_tira":
			var f := smoothstep(0, .4, k) * (1 - smoothstep(.65, 1, k))
			p.t = Vector3(.14 + .25 * f, .3 * f, 0)
			p.md = Vector3(-.19, 1.6, .02).lerp(Vector3(-.1, 1.36, .42), f)
	return p
