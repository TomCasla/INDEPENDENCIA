extends RefCounted
## Las posturas que los minijuegos necesitan y el juego no tiene: el duelo, las boleadoras y la mesa de truco.
## Se calculan igual que las otras (scripts/poses.gd) y se agregan al final de la misma textura, sin tocar esos archivos.

const Poses := preload("res://scripts/poses.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")

## grupo, cuadros, si da la vuelta
const LISTA := {
	d_guardia = ["J", 24, true], f_guardia = ["J", 24, true], d_paso = ["J", 16, true],
	d_prep_0 = ["J", 12, false], d_prep_1 = ["J", 12, false], d_prep_2 = ["J", 12, false],
	d_tajo_0 = ["J", 18, false], d_tajo_1 = ["J", 18, false], d_tajo_2 = ["J", 18, false],
	d_agacha = ["J", 14, false], d_desvia = ["J", 14, false], d_salta = ["J", 18, false],
	d_golpe = ["J", 16, false], d_tierra = ["J", 16, false], d_ciego = ["J", 16, true], d_cede = ["J", 20, false],
	t_mano = ["J", 24, true], t_piensa = ["J", 24, true], t_sombrero = ["J", 24, true], t_costado = ["J", 24, true],
	t_rie = ["J", 20, true], t_tira = ["J", 16, false], t_fijo = ["J", 24, true], t_bigote = ["J", 24, true],
	b_galopa = ["C", 20, true], b_revolea = ["C", 20, true], b_huye = ["C", 20, true], b_tira = ["C", 14, false],
}
static var _listo := false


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
			for t in Poses.huesos(_armar(pose, k), x[0] == "C", false):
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

static func _con_sable(p: Poses.Pose, mano: Vector3, hoja: Vector3) -> Poses.Pose:
	p.md = mano
	p.a0 = mano
	p.a1 = mano + hoja.normalized()
	return p


static func _guardia(facon := false) -> Poses.Pose:
	var p := Poses.Pose.new()
	p.c = Vector3(0, .425, 0)
	p.gc = Vector3(0, .5, 0)
	p.t = Vector3(.1, .12, 0)
	p.cab = Vector3(-.05, -.6, 0)
	p.pd = Vector3(-.05, .05, .17); p.pi = Vector3(.05, .05, -.15)
	p.fi = .2
	p.mi = Vector3(.19, .6, -.14)
	_con_sable(p, Vector3(-.13, .66, .26), Vector3(.02, .62, .72))
	if facon:
		# El poncho en el brazo izquierdo, adelante, y el facón bajo
		p.gc.y = -.1; p.t.y = -.1; p.cab.y = .2
		p.c.y = .4; p.t.x = .22
		p.mi = Vector3(.07, .74, .25)
		p.gi = Vector3(-.6, .6, .2)
		_con_sable(p, Vector3(-.19, .56, .12), Vector3(.1, .25, 1))
	return p


## Cómo se arma cada golpe (0 a la cabeza, 1 estocada, 2 a las piernas): bien distintos, para que se lean de lejos.
static func _prepara(cual: int) -> Poses.Pose:
	var p := _guardia()
	match cual:
		0:
			p.c = Vector3(0, .45, -.05)
			p.t = Vector3(-.14, -.25, 0); p.cab = Vector3(.05, -.25, 0)
			_con_sable(p, Vector3(-.17, 1.04, -.03), Vector3(-.05, .75, -.65))
			p.mi = Vector3(.2, .72, .12)
		1:
			p.c = Vector3(0, .40, -.08)
			p.t = Vector3(.12, -.5, 0); p.cab = Vector3(-.05, .0, 0)
			_con_sable(p, Vector3(-.21, .68, -.13), Vector3(.12, .04, 1))
			p.mi = Vector3(.12, .74, .25)
		2:
			p.c = Vector3(0, .33, -.04)
			p.t = Vector3(.42, -.45, 0); p.cab = Vector3(-.35, -.05, 0)
			_con_sable(p, Vector3(-.27, .42, -.14), Vector3(-.45, -.12, -.8))
			p.mi = Vector3(.2, .5, .14)
	return p


static func _golpea(cual: int) -> Poses.Pose:
	var p := _guardia()
	p.fi = .6
	match cual:
		0:
			p.c = Vector3(0, .40, .07)
			p.pd = Vector3(-.05, .05, .29); p.pi = Vector3(.05, .05, -.17)
			p.t = Vector3(.3, .3, 0); p.cab = Vector3(-.2, -.75, 0)
			_con_sable(p, Vector3(-.07, .83, .39), Vector3(.02, .12, 1))
		1:
			p.c = Vector3(0, .345, .1)
			p.pd = Vector3(-.05, .05, .39); p.pi = Vector3(.05, .05, -.18)
			p.t = Vector3(.26, .35, 0); p.cab = Vector3(-.2, -.8, 0)
			_con_sable(p, Vector3(-.05, .69, .46), Vector3(.02, .0, 1))
			p.mi = Vector3(.22, .66, -.22)
		2:
			p.c = Vector3(0, .31, .06)
			p.pd = Vector3(-.06, .05, .3); p.pi = Vector3(.06, .05, -.2)
			p.t = Vector3(.55, .35, 0); p.cab = Vector3(-.5, -.75, 0)
			_con_sable(p, Vector3(-.03, .37, .41), Vector3(.12, -.28, 1))
	return p


static func _duelo(pose: String, k: float) -> Poses.Pose:
	var g := _guardia()
	var o := sin(k * TAU)
	match pose:
		"d_guardia", "f_guardia":
			g = _guardia(pose == "f_guardia")
			g.c.y += .008 * o
			g.t.x += .015 * o
			_con_sable(g, g.md + Vector3(.006 * cos(k * TAU), .012 * o, 0), g.a1 - g.a0 + Vector3(.03 * o, 0, 0))
		"d_paso":
			g.pd += Vector3(0, .035 * maxf(0, o), .05 * cos(k * TAU))
			g.pi += Vector3(0, .035 * maxf(0, -o), -.05 * cos(k * TAU))
			g.c.y += .008 * cos(k * TAU * 2)
		"d_prep_0", "d_prep_1", "d_prep_2":
			var p := _prepara(int(pose.right(1)))
			var mas := p.con({t = p.t + Vector3(-.03, -.08, 0), c = p.c + Vector3(0, -.01, -.015)})
			g = Poses._claves([[0.0, g], [.5, p, "frena"], [1.0, mas]], k)
		"d_tajo_0", "d_tajo_1", "d_tajo_2":
			var cual := int(pose.right(1))
			var p := _golpea(cual)
			g = Poses._claves([[0.0, _prepara(cual)], [.16, p, "cae"], [.42, p], [1.0, g]], k)
			if cual == 0 and k > 0 and k < .16:  # la hoja pasa por arriba y no por el medio del cuerpo
				var q := k / .16
				_con_sable(g, _prepara(0).md.lerp(p.md, q) + Vector3(0, .05, 0) * sin(q * PI), Vector3(0, .75, -.65).normalized().slerp(Vector3(.02, .12, 1).normalized(), q))
		"d_agacha":
			var p := g.con({c = Vector3(0, .235, -.02), t = Vector3(.55, .1, 0), cab = Vector3(-.45, -.6, 0), pd = Vector3(-.08, .05, .16), pi = Vector3(.08, .05, -.17), fi = .7, mi = Vector3(.2, .36, .02), abre = .3})
			_con_sable(p, Vector3(-.15, .42, .24), Vector3(.05, .35, 1))
			g = Poses._claves([[0.0, g], [.25, p, "frena"], [.7, p], [1.0, g]], k)
		"d_desvia":
			var p := g.con({t = Vector3(.0, -.12, 0), cab = Vector3(-.02, -.35, 0), c = Vector3(0, .42, -.05)})
			_con_sable(p, Vector3(.0, .74, .26), Vector3(.5, .85, .15))
			g = Poses._claves([[0.0, g], [.2, p, "frena"], [.65, p], [1.0, g]], k)
		"d_salta":
			var baja := g.con({c = Vector3(0, .36, 0), t = Vector3(.3, .1, 0)})
			var alto := g.con({c = Vector3(0, .69, 0), pd = Vector3(-.06, .42, .12), pi = Vector3(.06, .40, -.06), t = Vector3(.32, .1, 0), mi = Vector3(.26, .98, -.05), fd = .4, fi = .6})
			for p: Poses.Pose in [baja, alto]:
				_con_sable(p, Vector3(-.17, .66 + p.c.y - .425, .2), Vector3(-.1, .85, .4))
			g = Poses._claves([[0.0, g], [.14, baja], [.38, alto, "frena"], [.62, alto.con({c = Vector3(0, .67, 0)})], [.84, baja, "cae"], [1.0, g]], k)
		"d_golpe":
			var p := g.con({c = Vector3(0, .43, -.09), t = Vector3(-.3, .25, .08), cab = Vector3(-.25, -.5, .1), pi = Vector3(.06, .05, -.29), fi = .5, mi = Vector3(.27, .74, .08)})
			_con_sable(p, Vector3(-.26, .68, .1), Vector3(-.35, .75, .3))
			g = Poses._claves([[0.0, g], [.2, p, "frena"], [.45, p], [1.0, g]], k)
		"d_tierra":
			var p := g.con({c = Vector3(0, .3, 0), t = Vector3(.6, .2, 0), cab = Vector3(-.5, -.7, 0), mi = Vector3(.12, .13, .2), gi = Vector3.ZERO})
			var q := g.con({t = Vector3(.12, -.3, 0), cab = Vector3(-.1, -.2, 0), mi = Vector3(.04, .86, .34), gi = Vector3.ZERO, ai = .1})
			g = Poses._claves([[0.0, g], [.4, p], [.6, q, "cae"], [.75, q], [1.0, g]], k)
		"d_ciego":
			# Se tapa los ojos y tira manotazos con el sable
			g.t = Vector3(.12, -.1 + .12 * o, .04 * o); g.cab = Vector3(.25, -.35, 0)
			g.mi = Vector3(.03, .93, .17); g.ci = Vector3(1, -.2, .2)
			_con_sable(g, Vector3(-.2 + .04 * o, .66, .24), Vector3(.35 * o, .4, .8))
		"d_cede":
			var p := g.con({c = Vector3(0, .43, -.09), t = Vector3(-.2, .2, .08), pi = Vector3(.06, .05, -.29), fi = .5, mi = Vector3(.27, .7, .08)})
			_con_sable(p, Vector3(-.26, .6, .1), Vector3(-.3, .4, .6))
			var q := g.copia()
			Poses._hincar(q)
			q.gc.y = .1; q.t = Vector3(.45, 0, 0); q.cab = Vector3(.5, 0, 0); q.fi = 0
			q.mi = Vector3(.12, .36, .2)
			_con_sable(q, Vector3(-.24, .38, .16), Vector3(-.35, -.32, .85))
			g = Poses._claves([[0.0, g], [.2, p, "frena"], [.35, p], [.8, q], [1.0, q]], k)
	Poses._empunar(g)
	return Poses._agarrar(g)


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
