extends RefCounted
## Cómo se paran, caminan, pelean y caen los soldados, jinetes y caballos. Cada animación es una función del
## avance k (de 0 a 1) que devuelve una Pose; de ahí sale dónde va cada hueso. Miran hacia +Z y la derecha es -X.
## Todo se calcula una vez y se guarda en una textura: después la placa de video mueve a cada uno (scripts/cuerpos.gd).

## Un soldado tiene 16 huesos y el caballo otros 16; las manos, los dedos y las riendas van al final.
enum {PELVIS, TORSO, CABEZA, BRAZO_D, ANTE_D, BRAZO_I, ANTE_I, MUSLO_D, PIERNA_D, MUSLO_I, PIERNA_I, PIE_D, PIE_I, ARMA, GORRO, BAQUETA,
	LOMO, CUELLO, TESTA, PATA = 19, CANIA = 23, CASCO = 27, COLA = 31,
	MANO_D = 32, MANO_I, DEDOS_D, DEDOS_I, RIENDA}
const HUESOS := 37

const HOMBRO := Vector3(.128, .785, 0)  # como están modelados
const HOMBROS := .117  # al posar van más juntos, que si no quedaban de ropero
const CADERA := Vector3(.056, .465, 0)
const BRAZO := [.165, .16]  # largo del brazo y del antebrazo
const PIERNA := [.215, .205]
const PATAS := [Vector3(-.09, .62, .27), Vector3(.09, .62, .27), Vector3(-.095, .64, -.27), Vector3(.095, .64, -.27)]
const LARGO_PATA := [.30, .285]


class Pose:
	var c := Vector3(0, .47, 0)  # la cadera
	var gc := Vector3.ZERO
	var t := Vector3.ZERO  # cuánto dobla el torso
	var cab := Vector3.ZERO
	var md := Vector3(-.2, .47, .03)
	var mi := Vector3(.2, .47, .03)
	var pd := Vector3(-.062, .05, .01)
	var pi := Vector3(.062, .05, -.01)
	var fd := 0.0  # punta del pie para abajo
	var fi := 0.0
	var rod := Vector3(0, 0, 1)  # hacia dónde doblan las rodillas
	var a0 := Vector3(-.15, .5, .08)
	var a1 := Vector3(-.19, 1.24, -.22)
	var con_arma := 1.0
	## Hacia dónde queda el filo del sable o el caño del fusil, girando el arma sobre su largo.
	var filo := Vector3(0, 1, .25)
	## Lo que agarra cada mano: hacia dónde va el palo (cero: mano libre). Con algo agarrado, md y mi son el
	## centro del puño y no la muñeca.
	var gm := Vector3.ZERO
	var gi := Vector3.ZERO
	## Hacia dónde sale cada codo (cero: solo, según la altura de la mano) y hacia dónde mira cada palma (cero: la muñeca derecha).
	var cd := Vector3.ZERO
	var ci := Vector3.ZERO
	var vd := Vector3.ZERO
	var vi := Vector3.ZERO
	## Cuánto se abren los dedos de la mano que no agarra nada.
	var ad := .55
	var ai := .55
	var abre := .12  # cuánto se abren las rodillas
	var b0 := Vector3.ZERO
	var b1 := Vector3.UP
	var con_baqueta := 0.0
	var gorro := 0.0  # 0 puesto, 1 en el piso
	var g_en := Vector3(.1, .08, -.6)
	var g_giro := Vector3(1.4, .5, 0)
	var suelto := 0.0  # 1: los pies siguen a la pierna, como en un caído
	# El caballo
	var h := Vector3.ZERO
	var gh := Vector3.ZERO
	var cue := 0.0
	var tes := 0.0
	var cola := Vector3.ZERO
	var patas := [Vector3(-.09, .05, .29), Vector3(.09, .05, .29), Vector3(-.095, .05, -.31), Vector3(.095, .05, -.31)]
	var monta := 1.0  # 1: el jinete va pegado al caballo; 0: suelto en el suelo

	func copia() -> Pose:
		return mezcla(self, 0)

	func mezcla(o: Pose, k: float) -> Pose:
		var r := Pose.new()
		for n: String in ["c", "gc", "t", "cab", "md", "mi", "pd", "pi", "fd", "fi", "rod", "gm", "gi", "cd", "ci", "vd", "vi", "ad", "ai", "abre", "a0", "a1", "filo", "con_arma", "b0", "b1", "con_baqueta", "gorro", "g_en", "g_giro", "suelto", "h", "gh", "cue", "tes", "cola", "monta"]:
			r.set(n, lerp(get(n), o.get(n), k))
		for i in 4:
			r.patas[i] = (patas[i] as Vector3).lerp(o.patas[i], k)
		return r

	func con(d: Dictionary) -> Pose:
		var r := copia()
		for n: String in d:
			r.set(n, d[n])
		return r


## Cuántos cuadros tiene cada animación y si vuelve a empezar.
const CUADROS := {
	quieto = 24, marcha = 24, carga = 20, pelea = 22, apunta = 1, dispara = 14, recarga = 72, huida = 18, festejo = 18, firme = 1, clava = 1,
	festejo_gorro = 24, festejo_dos = 20,
	rodilla = 1, rodilla_tira = 14, redobla = 12, encabrita = 24, muere0 = 22, muere1 = 26, muere2 = 22, muere3 = 22, muere4 = 22, muere5 = 24,
	alza = 34, sacude = 16, cubre = 20,
	desfila = 20, paso = 24, venia = 1, escucha = 24, habla = 40, mano = 1, entrega = 1, saluda = 20, aplaude = 14,
	porta = 24, porta_anda = 20, inclina = 24, herido = 20, ayuda = 20,
	quieto_dos = 24, pelea_dos = 26, ataca = 24, prende = 1, empuja = 24, espera = 24, botafuego = 24, anda = 24,
	venia_paso = 24, venia_alto = 24,
}
## Las poses de las cinemáticas, y quiénes las tienen. La gente del pueblo (V) solo tiene lo de GENTE.
const DE_ESCENA := {
	"desfila": ["I", "J", "S", "T"], "paso": ["C"], "venia": ["J", "C"], "escucha": ["J", "V"], "habla": ["J", "V", "C"], "mano": ["J", "V"], "entrega": ["J"],
	"quieto_dos": ["I"], "pelea_dos": ["I"], "ataca": ["S"], "prende": ["S"], "empuja": ["S"], "espera": ["S"], "botafuego": ["S"], "anda": ["S"],
	"saluda": ["V", "J", "C"], "festejo_gorro": ["I"], "festejo_dos": ["I"], "aplaude": ["V"], "porta": ["V"], "porta_anda": ["V"], "inclina": ["V"], "herido": ["V"], "ayuda": ["V"],
	"venia_paso": ["C"], "venia_alto": ["C"],
}
const GENTE := ["quieto", "marcha", "carga", "festejo"]
## Lo que hacen los abanderados: N va a pie y L a caballo.
const CON_BANDERA := ["quieto", "marcha", "carga", "pelea", "huida", "festejo", "firme", "desfila", "paso", "encabrita", "muere0", "muere1", "muere2", "muere3", "muere4", "muere5"]
const UNA_VEZ := ["alza", "sacude", "cubre", "dispara", "recarga", "rodilla_tira", "encabrita", "muere0", "muere1", "muere2", "muere3", "muere4", "muere5"]
const MUERTES := 6
## Lo que tarda en caer con cada muerte, en segundos. La 4 es la del cañonazo.
const TARDA := [.95, 1.7, 1.15, 1.25, 1.1, 1.35]
const TARDA_CABALLO := [1.3, 1.5]


## La suela, vista desde el tobillo: [alto, punta, talón].
const SUELA := [.05, .136, -.054]


## A qué altura queda el tobillo para que la suela apenas toque el piso con el pie inclinado.
static func _tobillo(punta: float) -> float:
	return maxf(SUELA[0] * cos(punta) + SUELA[1] * sin(punta), SUELA[0] * cos(punta) + SUELA[2] * sin(punta))


## Una pierna que camina. Entre 0 y apoya el pie está quieto en el piso (va para atrás al mismo paso que avanza el
## cuerpo): llega con el talón, asienta y despega con la punta. Después vuela hacia adelante. Devuelve alto, avance y punta.
static func _pisada(k: float, largo: float, alto: float, apoya := .5) -> Array:
	k = fposmod(k, 1)
	if k < apoya:
		var u := k / apoya
		var punta := lerpf(-.32, 0, smoothstep(0, .22, u)) + .75 * smoothstep(.55, 1.0, u) * u
		return [_tobillo(punta), largo * (1 - 2 * u), punta]
	var u := (k - apoya) / (1 - apoya)
	# Sale y llega con la velocidad del piso, para que no haya un tirón
	var v := -2 * largo * (1 - apoya) / apoya
	var z := (2 * u * u * u - 3 * u * u + 1) * -largo + (u * u * u - 2 * u * u + u) * v + (-2 * u * u * u + 3 * u * u) * largo + (u * u * u - u * u) * v
	var punta := lerpf(.75, 1.0, smoothstep(0, .25, u)) if u < .25 else lerpf(1.0, -.32, smoothstep(.25, .9, u))
	return [_tobillo(punta) + alto * sin(PI * pow(u, .8)), z, punta]


## El casco: igual, pero apoya entero.
static func _casco(k: float, largo: float, alto: float, apoya: float) -> Vector3:
	k = fposmod(k, 1)
	if k < apoya:
		return Vector3(0, 0, largo * (1 - 2 * k / apoya))
	var u := (k - apoya) / (1 - apoya)
	var v := -2 * largo * (1 - apoya) / apoya
	var z := (2 * u * u * u - 3 * u * u + 1) * -largo + (u * u * u - 2 * u * u + u) * v + (-2 * u * u * u + 3 * u * u) * largo + (u * u * u - u * u) * v
	return Vector3(0, alto * sin(PI * pow(u, .85)), z)


## El largo del paso (hacia adelante y hacia atrás), cuánto levanta el pie y qué parte del tiempo apoya.
const PASO := {marcha = [.2, .06, .4], anda = [.2, .06, .4], empuja = [.15, .05, .5], carga = [.21, .13, .36], huida = [.24, .16, .33], desfila = [.17, .1, .5], porta_anda = [.17, .1, .5],
	herido = [.09, .03, .55], ayuda = [.1, .04, .55]}
const GALOPE := [.31, .17, .27]
const AL_PASO := [.17, .07, .62]


## Cuánto avanza el cuerpo en una vuelta de la animación, en las medidas del modelo. Con esto regimiento.gd mueve las
## piernas según lo que camina cada uno, y los pies no patinan.
static func avance(grupo: String, pose: String) -> float:
	var p: Array = PASO.get(pose, [])
	if grupo in ["C", "L"]:
		p = AL_PASO if pose in ["paso", "venia_paso"] else GALOPE
	return 2 * p[0] / p[2] if p else 0.0


## Estocada: se echa atrás, sale rápido y vuelve. De -0.4 a 1.
static func _golpe(k: float) -> float:
	if k < .3:
		return -.4 * sin(k / .3 * PI / 2)
	if k < .42:
		return lerpf(-.4, 1, (k - .3) / .12)
	return 1 - smoothstep(.55, 1.0, k)


## grupo: I infante con fusil, N abanderado, J general con sable, S artillero, T tambor, C jinete, L jinete con bandera, V sin armas.
static func armar(grupo: String, pose: String, k: float) -> Pose:
	if pose.begins_with("muere"):
		return _muere(grupo, int(pose.right(1)), k)
	if pose in ["sacude", "cubre"]:
		return _recibe(grupo, pose, k)
	if grupo in ["C", "L"]:
		return _agarrar(_jinete(pose, k, grupo == "L"))
	var p := Pose.new()
	var o := sin(k * TAU)
	var g := _golpe(k) if pose == "pelea" else 0.0
	var de_quien := pose
	pose = {"quieto_dos": "quieto", "espera": "quieto", "botafuego": "quieto", "anda": "marcha", "empuja": "marcha", "pelea_dos": "pelea"}.get(pose, pose)
	match pose:
		"quieto":
			# Respira, cambia el peso de pierna y mira para los costados
			p.c += Vector3(.008 * o, -.003 + .002 * cos(k * TAU * 2), 0)
			p.gc.z = -.02 * o
			p.t = Vector3(.015 * sin(k * TAU * 3), .03 * o, .02 * o)
			p.cab = Vector3(.03 * cos(k * TAU), .35 * sin(k * TAU) * absf(sin(k * PI)), 0)
			p.a1 += Vector3(.012 * o, 0, .01 * o)
		"marcha", "carga", "huida":
			var corre := pose != "marcha"
			var x: Array = PASO[de_quien]
			var a := _pisada(k, x[0], x[1], x[2])
			var b := _pisada(k + .5, x[0], x[1], x[2])
			p.pd = Vector3(-.05, a[0], a[1]); p.fd = a[2]
			p.pi = Vector3(.05, b[0], b[1]); p.fi = b[2]
			# El peso pasa de una pierna a la otra: la cadera va hacia el pie que apoya y cae del lado que está en el aire
			var medio: float = x[2] / 2
			var carga_ := cos((k - medio) * TAU)
			var rebote := cos((k - medio) * TAU * 2)
			p.c.y = .43 - .02 * rebote if corre else .436 + .009 * rebote
			p.c.x = -.013 * carga_
			p.gc = Vector3(.05 if corre else 0.0, (.26 if corre else .16) * cos(k * TAU), -.055 * carga_)
			p.t = Vector3({"marcha": .05, "carga": .2, "huida": .3}[pose] + .02 * rebote, (-.55 if corre else -.32) * cos(k * TAU), .05 * carga_)
			p.cab = Vector3(-p.t.x * .7, -(p.gc.y + p.t.y) * .8, 0)
			p.mi = Vector3(.185, .5, .03 + .15 * cos(k * TAU))
			if pose == "huida":
				# Tira el fusil y corre braceando, mirando para atrás de a ratos
				p.con_arma = 0
				p.md = Vector3(-.17, .64 - .06 * cos(k * TAU), .1 - .17 * cos(k * TAU))
				p.mi = Vector3(.17, .64 + .06 * cos(k * TAU), .1 + .17 * cos(k * TAU))
				p.ad = .15; p.ai = .15
				p.cab.y += .3 * sin(k * TAU)
		"apunta", "dispara", "rodilla", "rodilla_tira":
			# El culatazo empuja el hombro y levanta la boca; después vuelve
			var r := 0.0
			if pose in ["dispara", "rodilla_tira"]:
				r = (smoothstep(0, .1, k) * (1 - smoothstep(.12, .8, k)))
			p.pd = Vector3(-.075, .05, -.1); p.pi = Vector3(.05, .05, .1)
			p.c = Vector3(-.01, .455, -.01 * r)
			p.gc.y = -.45
			p.t = Vector3(.02 - .14 * r, -.25, -.03)
			p.cab = Vector3(.1, .62, -.16)
			var at := Vector3(0, .015, -.05) * r
			p.a0 = Vector3(-.085, .8, .045) + at
			p.a1 = Vector3(-.03, .875 + .09 * r, .82) + at
			if pose.begins_with("rodilla"):
				_hincar(p)
				var baja := Vector3(0, -.2, 0)
				p.a0 += baja; p.a1 += baja
		"recarga":
			p.pd = Vector3(-.075, .05, -.04); p.pi = Vector3(.06, .05, .04)
			p.t = Vector3(.1, .06, 0)
			p.cab = Vector3(.25, .0, 0)
		"pelea", "firme":
			p.pd = Vector3(-.07, .05, -.16); p.pi = Vector3(.055, .05 , .1 + maxf(0, g) * .1)
			p.fd = .25
			p.c = Vector3(0, .43 - .02 * maxf(0, g), .02 + .07 * g)
			p.gc.y = -.4
			p.t = Vector3(.16 + g * .12, -.1 + .2 * g, 0)
			p.cab = Vector3(-.08, .42 - .1 * g, 0)
			var va := Vector3(0, .05, .22) * g
			p.a0 = Vector3(-.16, .53, -.16) + va; p.a1 = Vector3(-.03, .76, .62) + va
		"desfila", "porta_anda":
			# Paso de desfile: la rodilla alta, el cuerpo derecho y el brazo que acompaña
			var a := _pisada(k, .17, .1)
			var b := _pisada(k + .5, .17, .1)
			p.pd = Vector3(-.055, a[0], a[1]); p.fd = a[2] * .7
			p.pi = Vector3(.055, b[0], b[1]); p.fi = b[2] * .7
			p.c.y = .444 + .009 * cos((k - .25) * TAU * 2)
			p.c.x = -.01 * sin(k * TAU)
			p.gc.y = .14 * cos(k * TAU)
			p.t = Vector3(-.03, -.24 * cos(k * TAU), 0)
			p.cab = Vector3(.02, .08 * cos(k * TAU), 0)
			p.mi = Vector3(.2, .52, .02 + .16 * cos(k * TAU))
		"herido", "ayuda":
			# Uno renguea colgado del hombro del otro, que lo sostiene por la cintura
			var a := _pisada(k, PASO[pose][0], PASO[pose][1], .55)
			var b := _pisada(k + .5, PASO[pose][0], .06, .55)
			p.pd = Vector3(-.06, a[0], a[1]); p.fd = a[2]
			p.pi = Vector3(.06, b[0], b[1]); p.fi = b[2]
			p.c.y = .445 + .012 * cos(k * TAU * 2)
			if pose == "herido":
				p.c.y -= .03 * maxf(0, cos(k * TAU))
				p.gc.z = .12
				p.t = Vector3(.28, .1, .1)
				p.cab = Vector3(.35, -.2, .1)
				p.md = Vector3(-.4, .8, -.02)
				p.mi = Vector3(.1, .55, .12)
			else:
				p.gc.z = -.05
				p.t = Vector3(.1, 0, -.06)
				p.mi = Vector3(.3, .55, -.06)
				p.md = Vector3(-.16, .62, .14 + .05 * cos(k * TAU))
		"clava":
			_hincar(p)
			p.t.x = .2
			p.a0 = Vector3(-.12, .06, -.02); p.a1 = Vector3(-.05, .72, .52)
		"festejo", "festejo_gorro", "festejo_dos", "redobla":
			var salto := maxf(0, o) * .09 if pose == "festejo" else (maxf(0, sin(k * TAU * 2)) * .025 if pose != "redobla" else 0.0)
			p.c.y = .46 + salto - .02 * maxf(0, -o)
			p.pd = Vector3(-.065, .05 + salto, .02); p.pi = Vector3(.065, .05 + salto * .9, -.02)
			p.fd = salto * 5; p.fi = salto * 5
			if pose != "redobla":
				p.t = Vector3(-.08, .12 * o, 0)
				p.cab.x = -.15
				p.md = Vector3(-.21, 1.0 + .05 * o, .11); p.mi = Vector3(.19, .92 + .1 * maxf(0, o), .16)
				_puno_en_alto(p, o)
	pose = de_quien
	if grupo == "I":
		_fusilero(p, pose, k, g)
		return _agarrar(p)
	if grupo == "N":
		_abanderado(p, pose, k)
		return _agarrar(p)
	if grupo == "J":
		# Sable en la derecha
		p.con_arma = 1
		p.md = Vector3(-.19, .59, .15); p.a0 = p.md; p.a1 = p.md + Vector3(-.03, .9, -.2)
		p.mi = Vector3(.16, .5, -.03) if pose == "quieto" else p.mi
		match pose:
			"desfila": p.md = Vector3(-.18, .6, .16); p.a0 = p.md; p.a1 = p.md + Vector3(.0, .9, -.14)
			"venia": p.md = Vector3(-.06, .84, .2); p.a0 = p.md; p.a1 = p.md + Vector3(0, .9, .04); p.mi = Vector3(.19, .48, .0)
			"entrega":
				p.md = Vector3(-.13, .62, .24); p.mi = Vector3(.15, .62, .24)
				p.a0 = Vector3(-.17, .63, .25); p.a1 = Vector3(.7, .64, .25)
				p.t.x = .14; p.cab.x = .3
			"escucha", "habla", "mano", "saluda": _conversa(p, pose, k)
			"quieto":
				# El brazo suelto y la punta hacia el suelo, adelante
				p.md = Vector3(-.2, .5, .05); p.a0 = p.md; p.a1 = p.md + Vector3(-.04 + .02 * o, -.6, .78)
				p.cd = Vector3(-.5, -.3, -1)
			"carga", "huida": p.md = Vector3(-.22, .86, .28 if pose == "carga" else .33); p.a0 = p.md; p.a1 = p.md + Vector3(.02, .75, .66)
			"festejo": p.md = Vector3(-.25, 1.02 + .03 * o, .16); p.a0 = p.md; p.a1 = p.md + Vector3(-.06 + .12 * o, .9, -.03)
			"alza":
				# Baja la espada, toma impulso y la levanta de un golpe; queda apenas meciéndose
				var baja := smoothstep(0, .3, k)
				var sube := smoothstep(.34, .62, k)
				var pasa := sin(clampf((k - .62) / .38, 0, 1) * PI) * .05
				p.md = Vector3(-.2, .5, .05).lerp(Vector3(-.24, .53, -.04), baja).lerp(Vector3(-.23, 1.04, .15), sube)
				p.md.z += .3 * sin(sube * PI)  # sube por adelante, con el brazo estirado detrás de la hoja
				p.cd = Vector3(-.5, -.3, -1).lerp(Vector3(-.45, -1, -.25), sube)
				var punta := Vector3(-.04, -.6, .78).lerp(Vector3(-.1, -.3, .75), baja).normalized().slerp(Vector3(-.1 + pasa, 1, -.02).normalized(), sube)
				p.a0 = p.md
				p.a1 = p.md + punta * .92
				p.t = Vector3(.1 * baja * (1 - sube) - .13 * sube, .18 * sube, 0)
				p.cab = Vector3(-.2 * sube, -.1 * sube, 0)
				p.c.y = .47 - .025 * baja * (1 - sube)
				p.pi = Vector3(.07, .05, .12 * sube); p.pd = Vector3(-.07, .05, -.09 * sube)
				p.mi = Vector3(.2, .5, .03).lerp(Vector3(.24, .56, .06), sube)
			"firme", "clava":
				# En guardia: el codo pegado y la punta hacia el otro
				p.md = Vector3(-.17, .68, .2); p.a0 = p.md; p.a1 = p.md + Vector3(.08, .72, .62)
				p.mi = Vector3(.2, .6, -.02)
			"pelea":
				# Tajo: la hoja sale de atrás del hombro y la muñeca nunca se quiebra más allá del antebrazo
				var a := lerpf(-.4, 1.9, (g + .4) / 1.4)
				var hoja := lerpf(-.7, 1.3, (g + .4) / 1.4)
				p.t.y = lerpf(-.35, .4, (g + .4) / 1.4)
				p.md = Vector3(-.17, .8 + .23 * cos(a), .08 + .2 * sin(a)); p.a0 = p.md
				p.a1 = p.md + Vector3(.1 + .1 * g, cos(hoja), sin(hoja))
				p.mi = Vector3(.2, .6, -.02)
		if pose != "entrega":
			_empunar(p)
		return _agarrar(p)
	if grupo == "V":
		p.con_arma = 0
		match pose:
			"marcha", "carga": p.md = Vector3(-.2, .5 if pose == "marcha" else .62, .02 - .15 * cos(k * TAU)); p.mi = Vector3(.2, p.md.y, .02 + .15 * cos(k * TAU))
			"escucha", "habla", "mano", "saluda": _conversa(p, pose, k)
			"aplaude":
				var abre := .5 + .5 * o
				p.md = Vector3(-.02 - .12 * abre, .76, .22); p.mi = Vector3(.02 + .12 * abre, .78, .22)
				p.t.x = .04; p.cab = Vector3(-.06, .1 * sin(k * TAU), 0)
			"porta", "porta_anda":
				# El asta parada, adelante
				p.md = Vector3(-.05, .6, .17); p.mi = Vector3(-.03, .84, .18)
				p.gm = Vector3.UP; p.gi = Vector3.UP
			"inclina":
				# El asta echada hacia adelante
				p.md = Vector3(-.12, .56, .02); p.mi = Vector3(-.02, .68, .27)
				p.gm = Vector3(.1, .12, .25); p.gi = p.gm
				p.pd = Vector3(-.07, .05, -.14); p.pi = Vector3(.06, .05, .12)
				p.c.y = .44; p.t = Vector3(.12 + .01 * o, -.15, 0)
		return p
	if grupo == "T":
		p.con_arma = 0
		if not pose in ["huida", "festejo"]:
			var v := 2.0
			var y := p.c.y - .47
			p.con_arma = 1
			p.con_baqueta = 1
			p.md = Vector3(-.12, .6 + y + .08 * maxf(0, sin(k * TAU * v)), .17)
			p.mi = Vector3(.12, .6 + y + .08 * maxf(0, -sin(k * TAU * v)), .17)
			p.a0 = p.md - Vector3(.01, .0, .03); p.a1 = Vector3(-.02, .575 + y + (p.md.y - y - .6) * 1.7, .3)
			p.b0 = p.mi - Vector3(-.01, .0, .03); p.b1 = Vector3(.02, .575 + y + (p.mi.y - y - .6) * 1.7, .3)
			p.t.x = minf(p.t.x, .06)
		return _agarrar(p)
	# Artillero: el atacador del cañón, que también sirve para defenderse
	p.con_arma = 0
	match pose:
		"quieto", "firme":
			p.con_arma = 1
			p.a0 = Vector3(-.2, .03, .1); p.a1 = Vector3(-.2, 1.2, .1 + .01 * o)
			p.md = Vector3(-.195, .66, .1)
		"espera":
			# Descansa con las manos en el cinto
			p.md = Vector3(-.13, .53, .085); p.mi = Vector3(.13, .53, .085)
			p.cd = Vector3(-1, -.2, -.5); p.ci = Vector3(1, -.2, -.5)
		"botafuego":
			# El palo de la mecha, parado al costado
			p.con_baqueta = 1
			p.md = Vector3(-.205, .6, .1)
			p.b0 = Vector3(-.2, .33, .09); p.b1 = p.b0 + Vector3(-.03, 1, .06)
		"prende":
			# Estira el brazo y arrima la mecha al oído del cañón
			p.con_baqueta = 1
			p.pd = Vector3(-.075, .05, .13); p.pi = Vector3(.06, .05, -.1); p.fi = .2
			p.c = Vector3(-.01, .435, .02); p.gc.y = .35
			p.t = Vector3(.22, .3, 0); p.cab = Vector3(-.05, -.5, 0)
			p.md = Vector3(-.06, .66, .36)
			var eje := Vector3(.06, .09, 1).normalized()
			p.b0 = p.md - eje * .05; p.b1 = p.b0 + eje
			p.mi = Vector3(.2, .5, -.06)
		"empuja":
			# Lleva la cola del cañón de la palanca, con el cuerpo echado adelante
			p.c.y -= .02
			p.t = Vector3(.42 + .02 * cos(k * TAU * 2), p.t.y * .3, 0)
			p.cab = Vector3(-.36, 0, 0)
			p.md = Vector3(-.1, .43, .27); p.mi = Vector3(.1, .43, .27)
			p.gm = Vector3.RIGHT; p.gi = Vector3.LEFT
		"ataca":
			# Parado de costado a la boca: mete el escobillón hasta el fondo, dos veces, y lo saca
			var u := fposmod(k * 2, 1)
			var entra := smoothstep(.05, .4, u) - smoothstep(.55, .95, u)
			p.pd = Vector3(-.11, .05, .02); p.pi = Vector3(.11, .05, .04)
			p.c = Vector3(lerpf(-.035, .045, entra), .435, .0)
			p.t = Vector3(.2, lerpf(-.25, .3, entra), lerpf(.1, -.12, entra))
			p.cab = Vector3(.12, .45, 0)
			p.con_arma = 1
			p.md = Vector3(lerpf(-.31, .1, entra), .62, .25); p.mi = p.md + Vector3(.23, 0, 0)
			p.a0 = p.md - Vector3(.12, 0, 0); p.a1 = p.a0 + Vector3.RIGHT
		"marcha", "carga":
			# El atacador al hombro
			p.con_arma = 1
			p.a0 = _con_cuerpo(p, Vector3(-.15, .5, .17)); p.a1 = _con_cuerpo(p, Vector3(-.165, 1.36, -.33))
			p.md = p.a0 + (p.a1 - p.a0).normalized() * .07
		"anda":
			p.md = Vector3(-.185, .5, .03 - .15 * cos(k * TAU))
		"desfila":
			p.md = Vector3(-.12, .6, .22); p.mi = Vector3(.12, .6, .22)
			p.t.x = .2
		"apunta": p.md = Vector3(-.17, .6, .1); p.mi = Vector3(.2, .47, .03); p.t = Vector3(.1, 0, 0)
		"dispara", "recarga":
			# Se tapan los oídos
			p.t.x = .3; p.cab.x = .2; p.c.y = .44
			var cabeza := Transform3D(Basis.from_euler(p.gc), p.c) * Transform3D(Basis.from_euler(p.t), Vector3(0, .04, 0)) * Transform3D(Basis.from_euler(p.cab), Vector3(0, .35, 0))
			p.md = cabeza * Vector3(-.125, .02, .035); p.mi = cabeza * Vector3(.125, .02, .035)
			p.cd = Vector3(-1, -.1, .3); p.ci = Vector3(1, -.1, .3)
			p.ad = .1; p.ai = .1
		"pelea":
			var a := lerpf(-.5, 1.7, (g + .4) / 1.4)
			var eje := Vector3(0, cos(a), sin(a))
			p.con_arma = 1
			p.md = Vector3(-.17, .74 + .15 * cos(a), .1 + .16 * sin(a)); p.mi = p.md + eje * .2 + Vector3(.05, 0, 0)
			p.a0 = p.md - eje * .25; p.a1 = p.md + eje * .8
			p.mi = p.md + eje * .2
	return _agarrar(p)


## Los que quedan en pie cuando les tiran: a uno le sacude el cuerpo una bala que pasó cerca, otro se agacha y se cubre.
static func _recibe(grupo: String, pose: String, k: float) -> Pose:
	var p := armar(grupo, "quieto", 0)
	var golpe := smoothstep(0, .16, k) * (1 - smoothstep(.3, 1, k))
	if grupo in ["C", "L"]:
		# El caballo se asusta: levanta la cabeza y recula sobre las patas de atrás
		p.gh.x = -.07 * golpe
		p.cue = -.22 * golpe
		p.tes = .2 * golpe
		p.cola = Vector3(.3 * golpe, 0, .3 * sin(k * TAU * 2) * golpe)
		p.t += Vector3((.3 if pose == "cubre" else -.12) * golpe, .15 * golpe, 0)
		p.cab.x += .25 * golpe
		return p
	if pose == "sacude":
		p.c += Vector3(.02, -.02, -.035) * golpe
		p.t += Vector3(-.2, .35, .1) * golpe
		p.cab += Vector3(.3, -.4, -.1) * golpe
		p.pi += Vector3(.01, 0, -.05) * golpe
		p.mi = p.mi.lerp(Vector3(.26, .66, .1), golpe) if grupo != "T" else p.mi
	else:
		var baja := smoothstep(0, .2, k) * (1 - smoothstep(.55, 1, k))
		p.c += Vector3(0, -.075, -.02) * baja
		p.t += Vector3(.42, -.15, 0) * baja
		p.cab += Vector3(.4, .2, 0) * baja
		p.pi += Vector3(.01, 0, .06) * baja
		p.mi = p.mi.lerp(Vector3(.03, .84, .25), baja) if grupo != "T" else p.mi
	return p


## Las manos que están cerca del arma o de los palillos se cierran sobre ellos.
static func _agarrar(p: Pose) -> Pose:
	for x: Array in [["md", "gm"], ["mi", "gi"]]:
		var mano: Vector3 = p.get(x[0])
		for palo: Array in [[p.con_arma, p.a0, p.a1], [p.con_baqueta, p.b0, p.b1]]:
			if palo[0] < .5:
				continue
			var eje: Vector3 = (palo[2] - palo[1]).normalized()
			var t: float = (mano - palo[1]).dot(eje)
			var cerca: Vector3 = palo[1] + eje * clampf(t, -.08, 1.0)
			if mano.distance_to(cerca) < .07:
				p.set(x[0], cerca)
				p.set(x[1], eje)
				break
	return p


## El que lleva sable lo tiene por la empuñadura, que queda justo detrás de la guarda.
static func _empunar(p: Pose) -> void:
	if p.con_arma < .5 or p.a0.distance_to(p.md) > .001:
		return
	var eje := (p.a1 - p.a0).normalized()
	p.a0 = p.md + eje * .028
	p.a1 = p.a0 + eje
	# El filo y la guarda van para adelante con el sable parado, y para abajo cuando apunta al frente
	p.filo = Vector3(0, -eje.z, eje.y)
	# Los nudillos van del lado del filo, detrás de la guarda, y el codo cae: así el antebrazo empuja la hoja
	var filo := (p.filo - eje * p.filo.dot(eje)).normalized()
	p.vd = eje.cross(filo)
	if p.cd == Vector3.ZERO:
		p.cd = Vector3(-.45, -1, -.25)


## Pone el fusil: la culata en a0, apuntando hacia hacia, y las manos a tantos tramos de la culata.
static func _con_fusil(p: Pose, culata: Vector3, hacia: Vector3, der := -1.0, izq := -1.0) -> void:
	var eje := hacia.normalized()
	p.a0 = culata
	p.a1 = culata + eje
	if der >= 0:
		p.md = culata + eje * der
	if izq >= 0:
		p.mi = culata + eje * izq


## Cómo lleva el fusil el infante. El arma nunca cruza el cuerpo: va delante del hombro o al costado.
static func _fusilero(p: Pose, pose: String, k: float, g: float) -> void:
	var o := sin(k * TAU)
	var y := p.c.y - .47
	match pose:
		"quieto":
			# Descansen: la culata en el piso, al lado del pie, y la mano en el caño
			_con_fusil(p, Vector3(-.215, .03, .085), Vector3(.005, 1, -.01), .52)
		"quieto_dos":
			# Cansado: el fusil parado adelante y las dos manos en la boca del caño
			p.pd = Vector3(-.085, .05, .02); p.pi = Vector3(.075, .05, -.03)
			p.t.x += .09
			p.cab.x += .06
			_con_fusil(p, Vector3(-.03, .03, .2), Vector3(-.005, 1, -.03), .52, .62)
			p.cd = Vector3(-1, -.45, -.3); p.ci = Vector3(1, -.45, -.3)
		"marcha", "desfila":
			# Al hombro: el fusil derecho delante del hombro, tomado por la culata
			# y se mece con el hombro
			var culata := _con_cuerpo(p, Vector3(-.172, .475, .115))
			_con_fusil(p, culata, _con_cuerpo(p, Vector3(-.172, 1.475, .09)) - culata, .045)
		"carga":
			p.t.y = p.t.y * .5 - .3
			p.cab.y += .15
			var sube := .012 * sin(k * TAU * 2)
			_con_fusil(p, Vector3(-.185, .54 + y + sube, -.1), Vector3(.17, .3 + sube, .7), .2, .44)
		"pelea", "firme":
			var va := Vector3(0, .05, .2) * g
			_con_fusil(p, Vector3(-.2, .54, -.17) + va, Vector3(.15, .22, .7), .2, .46)
			p.t.y -= .15
			p.cab.y += .1
		"pelea_dos":
			# Desvía el golpe con el fusil cruzado, amaga y clava alto
			var para := smoothstep(0, .22, k) - smoothstep(.3, .46, k)
			var va := smoothstep(.42, .54, k) - smoothstep(.66, 1, k)
			var culata := Vector3(-.2, .54, -.17).lerp(Vector3(-.16, .5, .05), para).lerp(Vector3(-.17, .66, .06), va)
			var eje := Vector3(.15, .22, .7).normalized().slerp(Vector3(.42, .72, .4).normalized(), para).slerp(Vector3(.12, .16, .8).normalized(), va)
			_con_fusil(p, culata, eje, .2, .46)
			p.pd = Vector3(-.075, .05, -.16); p.pi = Vector3(.055, .05, .1 + .11 * va)
			p.c = Vector3(.015 * para, .43 - .025 * va, .02 + .08 * va - .03 * para)
			p.t = Vector3(.16 + .1 * va - .06 * para, -.25 + .3 * va - .15 * para, 0)
			p.cab = Vector3(-.08, .5 - .25 * va, 0)
		"clava":
			_con_fusil(p, p.a0, p.a1 - p.a0, .34, .58)
		"apunta", "dispara", "rodilla", "rodilla_tira":
			_con_fusil(p, p.a0, p.a1 - p.a0, .19, .37)
		"recarga":
			_cargar(p, k)
		"festejo":
			# El fusil en alto en una mano, abierto al costado; el otro puño arriba
			var mano := Vector3(-.21, 1.02 + .05 * o, .11)
			var eje := Vector3(-.08 + .05 * o, 1, .05).normalized()
			_con_fusil(p, mano - eje * .2, eje, .2)
			# El caño queda hacia él y el gatillo hacia afuera, del lado de los dedos
			p.filo = Vector3(0, 0, -1)
			p.mi = Vector3(.19, .92 + .1 * maxf(0, o), .16)
			_puno_en_alto(p, o)
		"festejo_gorro":
			# Con el fusil descansando, saluda con el morrión en alto
			_con_fusil(p, Vector3(-.215, .03 + y, .085), Vector3(.005, 1, -.01), .52)
			p.mi = Vector3(.19 + .04 * o, 1.04 + .05 * o, .11)
			p.gorro = 1.0
			p.g_en = p.mi + Vector3(.01, .075, .02)
			p.g_giro = Vector3(.15, .2, -.35 - .25 * o)
		"festejo_dos":
			# El fusil en diagonal delante, con las dos manos, que sube y baja
			var sube := .5 + .5 * o
			var eje := Vector3(.55, .83, .08 * o).normalized()
			var centro := Vector3(-.03, .73 + .14 * sube, .25)
			_con_fusil(p, centro - eje * .33, eje, .19, .48)


## El abanderado: el asta va de a0 hacia a1 (la tela la pone regimiento.gd). Parado, el cuento en el piso; andando, en la
## cuja del cinto; y cuando pelean, la sostiene con las dos manos.
const LARGO_ASTA := 2.1

static func _abanderado(p: Pose, pose: String, k: float) -> void:
	var o := sin(k * TAU)
	match pose:
		"marcha", "desfila":
			var pie := _con_cuerpo(p, Vector3(-.09, .5, .125))
			_con_fusil(p, pie, _con_cuerpo(p, Vector3(-.125, 1.48, .3)) - pie, .25)
			p.cd = Vector3(-1, -.35, -.2)
		"carga":
			var pie := _con_cuerpo(p, Vector3(-.09, .5, .12))
			_con_fusil(p, pie, Vector3(-.03, .84, .42), .3, .09)
			p.cd = Vector3(-1, -.35, -.2)
		"huida":
			_con_fusil(p, _con_cuerpo(p, Vector3(-.13, .5, .2)), Vector3(-.12, .75, -.5 + .06 * o), .12)
			p.con_arma = 1
		"pelea", "firme":
			_con_fusil(p, Vector3(-.13, .03, .2), Vector3(.02 + .03 * o, 1, -.03), .7, .47)
		"festejo":
			# La hace flamear de lado a lado
			_con_fusil(p, Vector3(-.02 - .05 * o, .52 + p.c.y - .46, .2), Vector3(.5 * o, 1, .12), .36, .1)
			p.cab = Vector3(-.2, .2 * o, 0)
		_:
			_con_fusil(p, Vector3(-.2, .03, .1), Vector3(-.01 + .012 * o, 1, -.015), .64)


## La carga completa: baja el fusil, saca el cartucho, lo muerde, lo vuelca en la boca del caño, ataca con la baqueta
## y vuelve a tomar el arma.
const LARGO_BAQUETA := .5

static func _cargar(p: Pose, k: float) -> void:
	var baja := smoothstep(0, .1, k) * (1 - smoothstep(.93, 1, k))
	var eje := Vector3(-.04, 1, .02).lerp(Vector3(-.075, 1, .03), baja).normalized()
	var culata := Vector3(-.05, .2, .2).lerp(Vector3(.02, .015, .2), baja)
	_con_fusil(p, culata, eje)
	p.mi = culata + eje * lerpf(.4, .56, baja)
	# Por dónde pasa el caño: un poco delante de la madera
	var arma := hueso(p.a0, p.a1, Vector3(0, 1, .25))
	var boca := arma * Vector3(0, .79, .018)
	var cartuchera := Vector3(-.17, .5, -.1)
	var boca_suya := Vector3(-.045, .885, .125)
	var vuelca := boca + Vector3(-.035, .045, .0)
	var puntos := [[0.0, culata + eje * .2], [.12, cartuchera], [.2, cartuchera + Vector3(0, .02, 0)], [.29, boca_suya], [.34, boca_suya], [.42, vuelca], [.49, vuelca], [.54, boca + eje * .03], [1.0, culata + eje * .3]]
	for i in range(1, puntos.size()):
		if k <= puntos[i][0]:
			p.md = (puntos[i - 1][1] as Vector3).lerp(puntos[i][1], smoothstep(puntos[i - 1][0], puntos[i][0], k))
			break
	p.ad = .1
	p.cab.x = .25 - .2 * smoothstep(.2, .28, k) * (1 - smoothstep(.34, .42, k))
	if k > .54 and k < .9:
		# Tres golpes de baqueta: sube despacio y baja con fuerza
		var u := fposmod((k - .54) / .12, 1)
		var sube := smoothstep(0, .6, u) if u < .6 else 1 - smoothstep(.6, .95, u)
		p.md = boca + eje * (.035 + .16 * sube)
		p.gm = eje
		p.con_baqueta = 1
		p.b1 = p.md + eje * .045
		p.b0 = p.b1 - eje * LARGO_BAQUETA
		p.b1 = p.b0 + eje
		p.t.x = .12 - .05 * sube
		p.cab.x = .2 - .1 * sube
	elif k >= .9:
		p.md = (boca + eje * .035).lerp(culata + eje * .2, smoothstep(.9, 1, k))


## Lleva un punto pensado con el cuerpo derecho a donde queda con el cuerpo de esta pose.
static func _con_cuerpo(p: Pose, v: Vector3) -> Vector3:
	return Transform3D(Basis.from_euler(p.gc), p.c) * Transform3D(Basis.from_euler(p.t), Vector3(0, .04, 0)) * (v - Vector3(0, .51, 0))


## De pie, sin nada en las manos: escucha, habla con las manos, saluda o da la mano.
static func _conversa(p: Pose, pose: String, k: float) -> void:
	var o := sin(k * TAU)
	p.con_arma = 0
	p.c += Vector3(.006 * o, -.003, 0)
	p.t = Vector3(.01, .02 * o, .01 * o)
	p.cab = Vector3(.03 * sin(k * TAU * 2), .06 * o, 0)
	p.md = Vector3(-.18, .5, .04); p.mi = Vector3(.18, .5, .04)
	match pose:
		"habla":
			# Dos gestos por vuelta: con una mano y después con las dos
			var uno := maxf(0, sin(k * TAU)) * (1 + .15 * sin(k * TAU * 5))
			var dos := maxf(0, -sin(k * TAU)) * (1 + .15 * sin(k * TAU * 4))
			p.md = p.md.lerp(Vector3(-.2, .72, .26), minf(1, uno + dos * .7))
			p.mi = p.mi.lerp(Vector3(.19, .7, .25), minf(1, dos))
			p.cab = Vector3(-.05 + .07 * sin(k * TAU * 4), .12 * sin(k * TAU * 1), 0)
		"mano":
			p.md = Vector3(-.07, .67, .3); p.t.x = .08; p.cab.x = .1
		"saluda":
			p.md = Vector3(-.25 + .08 * sin(k * TAU * 2), 1.1, .08); p.t.z = .04 * o; p.cab.x = -.1


static func _hincar(p: Pose) -> void:
	p.c = Vector3(0, .27, -.02)
	p.gc.y = -.15
	p.pi = Vector3(.06, .05, .19)
	p.pd = Vector3(-.07, .05, -.24); p.fd = 1.1


const ESTRIBO := Vector3(.208, .545, .085)  # dónde queda el tobillo: el estribo de herramientas/muestra/caballo.py está ahí


static func _jinete(pose: String, k: float, bandera := false) -> Pose:
	var p := Pose.new()
	var o := sin(k * TAU)
	p.c = Vector3(0, .872, -.04)
	p.pd = Vector3(-ESTRIBO.x, ESTRIBO.y, ESTRIBO.z); p.pi = ESTRIBO
	p.fd = -.12; p.fi = -.12
	p.rod = Vector3(0, .5, .62)  # el muslo pasa por encima del recado y la rodilla queda por afuera
	p.abre = 1.25
	p.gi = Vector3(-.25, 1, .45)  # el puño cerrado en las riendas, con el pulgar arriba
	p.mi = Vector3(.045, 1.0, .235)
	p.md = Vector3(-.2, 1.0, .16); p.a0 = p.md; p.a1 = p.md + Vector3(-.05, .9, -.2)
	match pose:
		"quieto":
			p.cue = .05 * o
			p.tes = .08 * sin(k * TAU * 2) * maxf(0, o)
			p.cola = Vector3(0, 0, .25 * sin(k * TAU * 2))
			p.cab.y = .3 * sin(k * TAU)
			p.t.y = .06 * o
		"marcha", "huida", "carga":
			# Galope: apoya una pata de atrás, la otra, las dos de adelante y queda un instante en el aire
			for i in 4:
				p.patas[i] += _casco(k - [.50, .37, .13, .0][i], GALOPE[0], GALOPE[1] * (1.15 if i < 2 else .9), GALOPE[2])
			var aire := cos((k - .87) * TAU)  # 1 en el aire
			p.h = Vector3(0, -.005 + .035 * aire, 0)
			p.gh.x = .085 * sin((k - .1) * TAU)  # el anca baja cuando apoya atrás y la cruz cuando apoya adelante
			p.cue = .26 + .13 * sin((k - .3) * TAU)
			p.tes = -.1 - .08 * sin((k - .3) * TAU)
			p.cola = Vector3(.75 + .16 * sin((k - .2) * TAU), 0, .12 * cos(k * TAU))
			# El jinete va parado en los estribos y absorbe el golpe con la cintura
			p.c.y += .022 - .016 * aire
			p.c.z += .012 * sin((k - .1) * TAU)
			p.t.x = .3 - .09 * sin((k - .1) * TAU)
			p.cab.x = -.22 + .05 * sin((k - .1) * TAU)
			p.mi += Vector3(0, .0, .03 + .02 * sin((k - .3) * TAU))
			p.md = Vector3(-.2, 1.22 + .012 * aire, .36); p.a0 = p.md; p.a1 = p.md + Vector3(.03, .72 + .05 * aire, .7)
			if pose == "marcha":
				# Marchando lleva el sable al hombro
				p.md = Vector3(-.2, 1.02 + .01 * aire, .2); p.a0 = p.md; p.a1 = p.md + Vector3(-.06, .9, -.2 + .04 * aire)
				p.t.x -= .1
			if pose == "huida":
				p.t.x = .5
				p.md = Vector3(-.05, 1.0, .27); p.con_arma = 0
		"paso":
			# Al paso: cuatro tiempos, siempre con dos o tres cascos apoyados
			for i in 4:
				p.patas[i] += _casco(k + [.25, .75, 0.0, .5][i], AL_PASO[0], AL_PASO[1], AL_PASO[2])
			p.h = Vector3(.006 * sin(k * TAU), .006 * cos(k * TAU * 2), 0)
			p.gh = Vector3(.012 * sin(k * TAU * 2), 0, .02 * sin(k * TAU))
			p.cue = .06 + .06 * sin(k * TAU * 2 + .5)
			p.tes = -.03 * sin(k * TAU * 2 + .5)
			p.cola = Vector3(.12, 0, .15 * o)
			p.c.x += .008 * o
			p.t = Vector3(-.02 + .03 * sin(k * TAU * 2), 0, .03 * o)
		"venia_paso", "venia_alto":
			# El saludo de un general a caballo: el animal sigue al paso y él se da vuelta hacia la derecha; o espera quieto, respirando
			p = _jinete("paso" if pose == "venia_paso" else "quieto", k)
			if pose == "venia_paso":
				p.t.y = -.3
				p.cab.y = -.45
			p.md = Vector3(-.09, 1.24, .2); p.a0 = p.md; p.a1 = p.md + Vector3(.01, .9, .05)
		"venia":
			p.md = Vector3(-.09, 1.24, .2); p.a0 = p.md; p.a1 = p.md + Vector3(.01, .9, .05)
		"saluda", "habla":
			p.gm = Vector3.ZERO
			p.cue = .04 * o
			p.cola = Vector3(0, 0, .2 * sin(k * TAU))
			p.con_arma = 0
			p.md = Vector3(-.24 + .08 * sin(k * TAU * 2), 1.5, .08) if pose == "saluda" else Vector3(-.2, 1.02 + .12 * maxf(0, o), .22 + .1 * maxf(0, o))
			p.cab.x = -.05 + .05 * sin(k * TAU * 3)
		"pelea", "festejo", "firme", "clava":
			p.gh.x = -.12 - .06 * o
			p.h.y = .02
			for i in 2:
				p.patas[i] = Vector3((i * 2 - 1) * .09, .2 + .09 * sin(k * TAU + i * PI), .42)
			p.cue = -.1 + .1 * o
			p.cola = Vector3(.3, 0, .3 * o)
			if pose == "festejo":
				p.md = Vector3(-.2, 1.39 + .03 * o, .18); p.a0 = p.md; p.a1 = p.md + Vector3(.16 * o, .9, -.03)
			else:
				var g := _golpe(k)
				var a := lerpf(-.5, 2.2, (g + .4) / 1.4)
				p.t = Vector3(.12 + .15 * g, lerpf(.3, -.35, (g + .4) / 1.4), .12 * g)
				p.md = Vector3(-.24, 1.18 + .22 * cos(a), .06 + .22 * sin(a)); p.a0 = p.md
				var hoja := lerpf(-.7, 1.4, (g + .4) / 1.4)
				p.a1 = p.md + Vector3(-.15, cos(hoja), sin(hoja))
		"encabrita":
			var s := sin(k * PI)
			var sube := .8 * s + .06 * sin(k * TAU * 3) * s
			var pivote := Vector3(0, .05, -.31)
			p.gh.x = -sube
			p.h = pivote - Basis(Vector3.RIGHT, -sube) * pivote
			for i in 2:
				p.patas[i] = (p.patas[i] as Vector3).lerp(p.h + Basis(Vector3.RIGHT, -sube) * Vector3((i * 2 - 1) * .09, .23 + .08 * sin(k * TAU * 3 + i * PI), .46), s)
			p.cue = -.15 * s
			p.t.x = .1 + .55 * s
			p.md = Vector3(-.2, 1.24, .2); p.a0 = p.md; p.a1 = p.md + Vector3(0, .8, .3)
		"alza":
			# El general a caballo: el animal se para de manos y, al bajar, la espada queda en alto
			p = _jinete("encabrita", clampf(k / .7, 0, 1), bandera)
			p.gm = Vector3.ZERO
			var sube := smoothstep(.1, .5, k)
			p.t.x *= .6
			p.md = Vector3(-.19, .93, .14).lerp(Vector3(-.2, 1.4, .16), sube)
			p.a0 = p.md
			p.a1 = p.md + Vector3(-.05, .9, -.25).slerp(Vector3(-.1, .9, -.02), sube)
	if bandera:
		# El cuento del asta va en la cuja del estribo derecho y la mano la sostiene a la altura del pecho
		var inclina: float = {"quieto": 0.0, "paso": .04, "festejo": .05}.get(pose, .16)
		var eje := Vector3(-.03 + (.22 * o if pose == "festejo" else 0.0), 1, inclina - p.t.x * .1).normalized()
		p.con_arma = 1
		p.a0 = Vector3(-.215, .5, .15); p.a1 = p.a0 + eje
		p.md = p.a0 + eje * .52
		p.gm = eje
		return p
	_empunar(p)
	return p


## Recorre poses clave: cada una trae el momento en que se llega. acelera: 2 cae cada vez más rápido.
static func _claves(l: Array, k: float) -> Pose:
	for i in range(1, l.size()):
		if k <= l[i][0]:
			var f: float = (k - l[i - 1][0]) / (l[i][0] - l[i - 1][0])
			var modo: String = l[i][2] if l[i].size() > 2 else "suave"
			f = f * f if modo == "cae" else (1 - (1 - f) * (1 - f) if modo == "frena" else smoothstep(0, 1, f))
			return (l[i - 1][1] as Pose).mezcla(l[i][1], f)
	return l[-1][1]


static func _muere(grupo: String, cual: int, k: float) -> Pose:
	if grupo in ["C", "L"]:
		return _muere_jinete(cual, k)
	var p := armar(grupo, "quieto", 0)
	if grupo == "I":
		p = armar("I", "firme", 0)
	p.gm = Vector3.ZERO
	p.gi = Vector3.ZERO
	k = clampf(k, 0, 1)
	var l := []
	# El arma suelta: queda tirada a un costado
	var al_piso := func(x: float, z: float, giro: float) -> Dictionary:
		var d := Vector3(sin(giro), 0, cos(giro)) * .4
		return {a0 = Vector3(x, .03, z) - d, a1 = Vector3(x, .035, z) + d, b0 = Vector3(-x, .03, z), b1 = Vector3(-x, .03, z) + d}
	match cual:
		0:  # Un balazo de frente: se arquea, da un paso atrás y cae de espaldas con los brazos abiertos
			var golpe := p.con({c = Vector3(0, .45, -.06), gc = Vector3(-.18, -.2, 0), t = Vector3(-.35, .2, .1), cab = Vector3(.35, 0, 0), md = Vector3(-.26, .92, .05), mi = Vector3(.28, .86, .02), pd = Vector3(-.07, .05, -.16), pi = Vector3(.06, .07, .08), a0 = Vector3(-.3, .6, .1), a1 = Vector3(-.2, 1.0, .75), gorro = .1})
			var cae := p.con({c = Vector3(0, .22, -.24), gc = Vector3(-1.0, -.1, .05), t = Vector3(-.12, .1, 0), cab = Vector3(-.3, 0, 0), md = Vector3(-.34, .62, -.3), mi = Vector3(.36, .56, -.28), pd = Vector3(-.09, .05, .1), pi = Vector3(.07, .16, .2), suelto = .4, gorro = .6, g_en = Vector3(.12, .5, -.75)}.merged(al_piso.call(-.36, .15, .5)))
			var fin := p.con({c = Vector3(0, .085, -.3), gc = Vector3(-1.55, 0, .05), t = Vector3(.02, .05, .06), cab = Vector3(.05, .6, 0), md = Vector3(-.38, .035, -.58), mi = Vector3(.33, .035, -.78), pd = Vector3(-.12, .045, .12), pi = Vector3(.1, .045, .02), rod = Vector3(.5, 1, .3), suelto = 1.0, gorro = 1.0, g_en = Vector3(.16, .075, -.98), g_giro = Vector3(1.5, .7, 0)}.merged(al_piso.call(-.36, .1, .5)))
			l = [[0, p], [.16, golpe, "frena"], [.62, cae, "cae"], [.78, fin, "cae"], [.88, fin.con({c = Vector3(0, .1, -.3), pi = Vector3(.1, .08, .03)}), "frena"], [1, fin]]
		1:  # Se agarra el pecho, cae de rodillas y se va de cara al suelo
			var toca := p.con({c = Vector3(0, .43, -.02), gc = Vector3(.05, 0, 0), t = Vector3(.45, 0, .1), cab = Vector3(.35, 0, 0), md = Vector3(-.02, .7, .17), mi = Vector3(.05, .64, .18), a0 = Vector3(-.3, .35, .1), a1 = Vector3(-.35, .9, .55)})
			var rodillas := toca.con({c = Vector3(0, .25, -.02), gc = Vector3(.08, 0, 0), t = Vector3(.5, .1, .1), md = Vector3(-.02, .5, .17), mi = Vector3(.05, .44, .17), pd = Vector3(-.07, .05, -.24), pi = Vector3(.07, .05, -.22), fd = 1.2, fi = 1.2}.merged(al_piso.call(-.36, .25, -.4)))
			var tiembla := rodillas.con({t = Vector3(.3, -.1, -.08), cab = Vector3(-.15, .2, 0)})
			var fin := p.con({c = Vector3(.02, .08, .2), gc = Vector3(1.5, .1, 0), t = Vector3(.04, .1, 0), cab = Vector3(-.1, .9, 0), md = Vector3(-.24, .035, .62), mi = Vector3(.1, .035, .36), pd = Vector3(-.09, .05, -.2), pi = Vector3(.1, .05, -.17), fd = 1.3, fi = 1.3, rod = Vector3(-.4, -1, .1), suelto = 1.0, gorro = 1.0, g_en = Vector3(.2, .07, .8), g_giro = Vector3(1.6, -.4, 0)}.merged(al_piso.call(-.36, .25, -.4)))
			l = [[0, p], [.2, toca], [.42, rodillas, "cae"], [.62, tiembla], [.88, fin, "cae"], [.94, fin.con({c = Vector3(.02, .1, .2)}), "frena"], [1, fin]]
		2:  # Le pega en el hombro: gira y cae de costado
			var gira := p.con({c = Vector3(.03, .43, -.03), gc = Vector3(-.1, -1.0, .1), t = Vector3(-.1, -.5, -.15), cab = Vector3(.1, .5, 0), md = Vector3(-.1, .85, -.28), mi = Vector3(.3, .8, .1), pd = Vector3(-.03, .05, -.1), pi = Vector3(.06, .08, .06), a0 = Vector3(-.3, .5, -.1), a1 = Vector3(-.6, .8, .4)})
			var fin := p.con({c = Vector3(.14, .1, -.04), gc = Vector3(0, -1.9, -1.5), t = Vector3(.25, .1, .05), cab = Vector3(.2, .1, -.25), md = Vector3(.44, .035, -.2), mi = Vector3(.6, .035, .16), pd = Vector3(-.16, .05, .12), pi = Vector3(-.2, .045, -.12), rod = Vector3(0, .1, 1), suelto = 1.0, gorro = 1.0, g_en = Vector3(.72, .07, .12), g_giro = Vector3(1.5, 1.4, 0)}.merged(al_piso.call(-.34, .2, 1.3)))
			l = [[0, p], [.3, gira, "frena"], [.78, fin, "cae"], [.88, fin.con({c = Vector3(.14, .12, -.04)}), "frena"], [1, fin]]
		3:  # Se le aflojan las piernas: queda sentado y se vuelca para atrás
			var dobla := p.con({c = Vector3(0, .32, -.08), gc = Vector3(.1, 0, 0), t = Vector3(.5, 0, 0), cab = Vector3(.5, 0, 0), md = Vector3(-.12, .42, .16), mi = Vector3(.16, .4, .14), a0 = Vector3(-.28, .2, .2), a1 = Vector3(-.35, .6, .7)})
			var sentado := p.con({c = Vector3(0, .09, -.16), gc = Vector3(-.35, 0, 0), t = Vector3(.4, .1, .1), cab = Vector3(.6, 0, .1), md = Vector3(-.22, .1, -.1), mi = Vector3(.2, .08, .02), pd = Vector3(-.1, .05, .18), pi = Vector3(.12, .05, .14), rod = Vector3(0, 1, .2), suelto = .5}.merged(al_piso.call(-.34, .3, .1)))
			var fin := p.con({c = Vector3(0, .08, -.18), gc = Vector3(-1.45, 0, .25), t = Vector3(.05, .1, .15), cab = Vector3(.1, -.7, .1), md = Vector3(-.28, .04, -.24), mi = Vector3(.05, .19, -.42), pd = Vector3(-.13, .05, .1), pi = Vector3(.14, .045, .2), rod = Vector3(-.3, 1, .2), suelto = 1.0, gorro = 1.0, g_en = Vector3(-.12, .07, -.85), g_giro = Vector3(1.5, -.6, 0)}.merged(al_piso.call(-.34, .3, .1)))
			l = [[0, p], [.28, dobla, "cae"], [.5, sentado, "cae"], [.62, sentado.con({t = Vector3(.2, .1, .1)})], [.88, fin, "cae"], [1, fin]]
		4:  # El cañonazo: sale despedido, da contra el suelo y rebota
			var vuela := p.con({c = Vector3(.05, .72, -.35), gc = Vector3(-1.0, .5, .3), t = Vector3(.5, .2, 0), cab = Vector3(.5, 0, 0), md = Vector3(-.4, .95, -.1), mi = Vector3(.45, .9, -.15), pd = Vector3(-.2, .62, .05), pi = Vector3(.2, .75, .08), suelto = 1.0, gorro = .5, g_en = Vector3(.3, 1.4, -.6), a0 = Vector3(-.6, .9, -.2), a1 = Vector3(-.9, 1.3, .4)})
			var fin := p.con({c = Vector3(.1, .085, -.8), gc = Vector3(-1.6, .7, .1), t = Vector3(-.05, .2, .2), cab = Vector3(-.1, -.8, 0), md = Vector3(-.36, .035, -.9), mi = Vector3(.12, .035, -1.42), pd = Vector3(-.28, .045, -.46), pi = Vector3(-.02, .045, -.4), rod = Vector3(.8, .6, .3), suelto = 1.0, gorro = 1.0, g_en = Vector3(.5, .07, -1.2), g_giro = Vector3(1.5, 2.0, 0)}.merged(al_piso.call(-.62, -.35, 2.1)))
			l = [[0, p], [.32, vuela, "frena"], [.66, fin, "cae"], [.78, fin.con({c = Vector3(.1, .17, -.86), mi = Vector3(.14, .16, -1.4), pi = Vector3(-.02, .15, -.44)}), "frena"], [.9, fin, "cae"], [1, fin]]
		_:  # Herido en la pierna: se va de lado, se apoya en la mano y se desploma
			var renguea := p.con({c = Vector3(.05, .38, .02), gc = Vector3(.1, 0, -.25), t = Vector3(.25, 0, -.15), cab = Vector3(.2, 0, 0), md = Vector3(-.02, .45, .12), mi = Vector3(.3, .4, .1), a0 = Vector3(-.3, .3, .1), a1 = Vector3(-.4, .8, .6)})
			var apoya := p.con({c = Vector3(.16, .16, 0), gc = Vector3(.1, .2, -.85), t = Vector3(.2, 0, .3), cab = Vector3(.3, 0, .3), md = Vector3(-.0, .26, .16), mi = Vector3(.44, .04, .08), pd = Vector3(-.12, .05, .06), pi = Vector3(-.08, .05, -.16), suelto = .6}.merged(al_piso.call(-.34, .1, .2)))
			var fin := p.con({c = Vector3(.16, .09, 0), gc = Vector3(-.5, .3, -1.5), t = Vector3(.1, -.3, .1), cab = Vector3(0, -.3, -.2), md = Vector3(.24, .05, .24), mi = Vector3(.72, .035, .1), pd = Vector3(-.16, .05, .16), pi = Vector3(-.2, .045, -.08), rod = Vector3(0, .3, 1), suelto = 1.0, gorro = 1.0, g_en = Vector3(.78, .07, -.1), g_giro = Vector3(1.5, 1.0, 0)}.merged(al_piso.call(-.34, .1, .2)))
			l = [[0, p], [.24, renguea, "cae"], [.45, apoya, "cae"], [.7, apoya.con({c = Vector3(.16, .15, 0), cab = Vector3(.5, 0, .2)})], [.9, fin, "cae"], [1, fin]]
	return _claves(l, k)


static func _muere_jinete(cual: int, k: float) -> Pose:
	var p := _jinete("marcha", .1)
	p.gm = Vector3.ZERO
	p.gi = Vector3.ZERO
	var tirado := {monta = 0.0, suelto = 1.0, gorro = 1.0}
	if cual % 2 == 0:
		# El caballo se clava de manos y rueda; el jinete sale por adelante
		var clava := p.con({h = Vector3(0, -.2, .12), gh = Vector3(.5, 0, .1), cue = .5, tes = .2, patas = [Vector3(-.1, .06, .12), Vector3(.09, .06, .05), Vector3(-.1, .1, -.5), Vector3(.1, .07, -.42)], t = Vector3(.7, 0, 0), md = Vector3(-.25, 1.1, .4)})
		var rueda := p.con({h = Vector3(.2, .02, .3), gh = Vector3(.15, .2, -1.0), cue = .3, tes = .1, patas = [Vector3(-.3, .5, .6), Vector3(-.15, .1, .75), Vector3(-.45, .5, -.05), Vector3(-.3, .1, -.2)], cola = Vector3(.3, 0, .3),
			c = Vector3(.25, .5, .95), gc = Vector3(1.9, .2, .3), md = Vector3(.0, .6, 1.4), mi = Vector3(.45, .4, 1.4), pd = Vector3(.15, .8, .7), pi = Vector3(.4, .7, .65), monta = 0.0, suelto = 1.0, gorro = .5, g_en = Vector3(.4, .6, 1.6), a0 = Vector3(-.3, .5, 1.0), a1 = Vector3(-.5, .6, 1.8)})
		var fin := rueda.con({h = Vector3(.55, .15, .25), gh = Vector3(0, .25, -1.5), cue = .15, tes = -.15, patas = [Vector3(-.12, .06, .75), Vector3(-.2, .07, .5), Vector3(-.1, .06, -.42), Vector3(-.2, .07, -.15)], cola = Vector3(.2, 0, 0),
			c = Vector3(.35, .085, 1.25), gc = Vector3(-1.55, 2.6, 0), t = Vector3(0, .1, .1), cab = Vector3(0, .6, 0), md = Vector3(.72, .035, 1.5), mi = Vector3(.0, .035, 1.55), pd = Vector3(.28, .045, .88), pi = Vector3(.14, .045, .92), rod = Vector3(.5, 1, 0), g_en = Vector3(.75, .07, 1.9), g_giro = Vector3(1.5, .4, 0), gorro = 1.0, a0 = Vector3(-.2, .03, 1.2), a1 = Vector3(-.5, .03, 1.7)})
		return _claves([[0, p], [.3, clava, "cae"], [.62, rueda, "frena"], [.85, fin, "cae"], [1, fin]], k)
	# Se para de manos y se desploma de costado; el jinete cae para atrás
	var alto := _jinete("encabrita", .5)
	var vuelca := alto.con({h = Vector3(.25, .1, -.1), gh = Vector3(-.5, .1, -.9), c = Vector3(.45, .7, -.45), gc = Vector3(-.9, 0, -.6), md = Vector3(.2, .9, -.5), mi = Vector3(.75, .8, -.4), pd = Vector3(.2, .7, -.05), pi = Vector3(.45, .6, -.05), a0 = Vector3(-.2, .7, -.4), a1 = Vector3(-.5, 1.1, 0)}.merged(tirado).merged({gorro = .4, g_en = Vector3(.6, .8, -1.1)}, true))
	var fin := vuelca.con({h = Vector3(.55, .15, -.05), gh = Vector3(0, -.2, -1.5), cue = .25, tes = 0.0, cola = Vector3(.3, 0, .2), patas = [Vector3(-.2, .06, .3), Vector3(-.12, .08, .12), Vector3(-.22, .06, -.62), Vector3(-.25, .07, -.38)],
		c = Vector3(.5, .085, -.95), gc = Vector3(-1.55, .3, .1), t = Vector3(0, .1, .1), cab = Vector3(0, -.7, 0), md = Vector3(.06, .035, -1.15), mi = Vector3(.72, .035, -1.4), pd = Vector3(.3, .045, -.56), pi = Vector3(.5, .045, -.55), rod = Vector3(-.5, 1, 0), gorro = 1.0, g_en = Vector3(.3, .07, -1.65), a0 = Vector3(-.15, .03, -.75), a1 = Vector3(-.55, .03, -.45)})
	return _claves([[0, p], [.32, alto, "frena"], [.66, vuelca, "cae"], [.86, fin, "cae"], [1, fin]], k)


# --- De la pose a los huesos ---

## El brazo libre bien estirado, con el puño cerrado.
static func _puno_en_alto(p: Pose, o: float) -> void:
	p.mi = Vector3(.27, 1.07 + .05 * maxf(0, o), .06)
	p.gi = Vector3(1, .1, .25)


## Un hueso de a hasta b, con el eje Y a lo largo y el Z hacia el polo.
static func hueso(a: Vector3, b: Vector3, polo: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var z := polo - y * polo.dot(y)
	if z.length_squared() < 1e-6:
		z = y.cross(Vector3.RIGHT)
	z = z.normalized()
	return Transform3D(Basis(y.cross(z), y, z), a)


## El codo o la rodilla. Si la mano o el pie no llegan, devuelve también hasta dónde llegan.
static func _doblar(a: Vector3, b: Vector3, l1: float, l2: float, polo: Vector3) -> Array:
	var d := b - a
	var largo := clampf(d.length(), absf(l1 - l2) + .01, (l1 + l2) * .998)
	d = d.normalized() if d.length() > .001 else Vector3.DOWN
	b = a + d * largo
	var x := (l1 * l1 - l2 * l2 + largo * largo) / (2 * largo)
	var n := polo - d * polo.dot(d)
	n = n.normalized() if n.length_squared() > 1e-6 else d.cross(Vector3.RIGHT).normalized()
	return [a + d * x + n * sqrt(maxf(0, l1 * l1 - x * x)), b]


static var _reposo: Array[Transform3D] = []


## La mano en la postura en que está modelada (la izquierda; la derecha es su espejo), en las medidas del cuerpo. Sale de
## herramientas/armar_modelos.py, que la escribe al terminar: el hueco del puño, hacia dónde queda el índice, hacia dónde
## mira la palma y el nudillo del medio.
const PUNO := Vector3(.1990, .4112, .0017)
const PUNO_EJE := Vector3(-.0065, -.0023, .0255)
const PALMA := Vector3(-.0127, -.0016, -.0034)
const NUDILLO := Vector3(.2153, .4060, .0130)
const MUNECA := Vector3(.21, .475, 0)

static var _manos := {}


## [hacia el índice, hacia la palma, centro del puño, nudillo], todo visto desde la muñeca. El eje Y va de la muñeca a los dedos.
static func _mano(lado: float) -> Array:
	if _manos.is_empty():
		for s: float in [-1.0, 1.0]:
			var e := Vector3(s, 1, 1)
			var polo := _codo_solo(s, 0)
			var c := _doblar(HOMBRO * e, MUNECA * e, BRAZO[0], BRAZO[1], polo)
			var inv := hueso(c[0], c[1], polo).basis.inverse()
			_manos[s] = [(inv * (PUNO_EJE * e)).normalized(), (inv * (PALMA * e)).normalized(), inv * ((PUNO - MUNECA) * e), inv * ((NUDILLO - MUNECA) * e)]
	return _manos[lado]


## El codo cae para atrás y apenas para afuera; cuando la mano sube, se abre.
static func _codo_solo(lado: float, alza: float) -> Vector3:
	return Vector3(lado * lerpf(.42, 1.0, alza), lerpf(-.5, -.62, alza), lerpf(-.8, -.12, alza))


## Cómo queda la mano que agarra algo que va hacia eje (el índice queda del lado de la punta): los dedos siguen al
## antebrazo todo lo que se puede, y si la pose lo pide, la palma mira hacia palma.
static func _girar_mano(m: Array, eje: Vector3, antebrazo: Vector3, palma: Vector3) -> Basis:
	var y := antebrazo - eje * antebrazo.dot(eje)
	if palma.length() > .1:
		# Con la palma pedida, los dedos salen perpendiculares al eje y a la palma
		var q := (palma - eje * palma.dot(eje)).normalized()
		var de := (m[1] as Vector3).cross(m[0]).dot(Vector3.UP)
		y = q.cross(eje) * signf(de)
	if y.length() < .02:
		y = eje.cross(Vector3.RIGHT)
	y = y.normalized()
	# De la mano modelada (dedos en Y, índice en m[0]) a la pedida
	var yl := Vector3.UP - (m[0] as Vector3) * (m[0] as Vector3).y
	yl = yl.normalized()
	var de_aca := Basis(m[0], yl, (m[0] as Vector3).cross(yl))
	return Basis(eje, y, eje.cross(y)) * de_aca.transposed()


## Los bultos del cuerpo, para que un caído quede apoyado y no metido en la tierra: hueso, lugar en la postura de reposo y radio.
const BULTOS := [[PELVIS, Vector3(-.045, .46, -.01), .078], [PELVIS, Vector3(.045, .46, -.01), .078], [TORSO, Vector3(-.09, .75, 0), .072], [TORSO, Vector3(.09, .75, 0), .072],
	[TORSO, Vector3(0, .6, .0), .085], [CABEZA, Vector3(0, .95, 0), .075], [BRAZO_D, Vector3(-.175, .64, -.01), .038], [BRAZO_I, Vector3(.175, .64, -.01), .038],
	[MUSLO_D, Vector3(-.06, .28, 0), .052], [MUSLO_I, Vector3(.06, .28, 0), .052]]
const MOCHILA := [TORSO, Vector3(0, .66, -.125), .02]


## Los huesos de una pose. Al que cae se lo levanta lo que haga falta para que se apoye en el suelo.
static func _esqueleto(p: Pose, con_caballo: bool, mochila := false) -> Array[Transform3D]:
	if p.suelto <= 0 and p.c.y > .36:
		return _armar_huesos(p, con_caballo)
	p = p.copia()
	var r: Array[Transform3D]
	for vuelta in 3:
		r = _armar_huesos(p, con_caballo)
		var q := reposo()
		var falta := 0.0
		for b: Array in BULTOS + ([MOCHILA] if mochila else []):
			falta = maxf(falta, float(b[2]) - (r[b[0]] * (q[b[0]].affine_inverse() * (b[1] as Vector3))).y)
		if falta < .002:
			break
		p.c.y += falta * (1 - p.monta * float(con_caballo))
	return r


## Los huesos de una pose, sin descontar todavía la postura en que está modelado el cuerpo.
static func _armar_huesos(p: Pose, con_caballo: bool) -> Array[Transform3D]:
	var r: Array[Transform3D] = []
	r.resize(HUESOS)
	r.fill(Transform3D.IDENTITY)
	var pel := Transform3D(Basis.from_euler(p.gc), p.c)
	r[PELVIS] = pel
	var tor := pel * Transform3D(Basis.from_euler(p.t), Vector3(0, .04, 0))
	r[TORSO] = tor
	var cab := tor * Transform3D(Basis.from_euler(p.cab), Vector3(0, .35, 0))
	r[CABEZA] = cab
	for x: Array in [[-1.0, p.md, BRAZO_D, ANTE_D, p.gm, MANO_D, DEDOS_D, p.cd, p.vd, p.ad], [1.0, p.mi, BRAZO_I, ANTE_I, p.gi, MANO_I, DEDOS_I, p.ci, p.vi, p.ai]]:
		var h := tor * (Vector3((HOMBROS if _reposo else HOMBRO.x) * x[0], HOMBRO.y - .51, 0))
		# Como no hay clavícula, el hombro entero sube y se junta un poco cuando la mano va arriba
		var alza := clampf(((x[1] as Vector3).y - h.y - .04) / .2, 0, 1) * (1 - p.suelto)
		h += tor.basis * Vector3(-x[0] * .006, .028, 0) * alza
		var codo: Vector3 = x[7]
		var polo := tor.basis * (codo if codo.length() > .1 else _codo_solo(x[0], alza) * Vector3(.55 if _reposo and alza <= 0 else 1.0, 1, 1))
		var mano := _mano(x[0])
		var eje: Vector3 = x[4]
		var muneca: Vector3 = x[1]
		var agarra := eje.length() > .5
		if p.suelto > .5:
			muneca.y = maxf(muneca.y, .062)  # la mano del caído queda sobre el piso
		var giro := Basis.IDENTITY
		var c := _doblar(h, muneca, BRAZO[0], BRAZO[1], polo)
		if agarra:
			# El centro del puño tiene que caer justo sobre lo que agarra: se corrige la muñeca hasta que asienta
			for paso in 6:
				giro = _girar_mano(mano, eje.normalized(), (c[1] - c[0] as Vector3).normalized(), x[8])
				muneca = (x[1] as Vector3) - giro * (mano[2] as Vector3)
				c = _doblar(h, muneca, BRAZO[0], BRAZO[1], polo)
		r[x[2]] = hueso(h, c[0], polo)
		var ante := hueso(c[0], c[1], polo)
		if agarra:
			# El antebrazo acompaña el giro de la mano; el resto lo hace la muñeca
			var y := ante.basis.y
			var quiere := giro.z - y * giro.z.dot(y)
			if quiere.length() > .1:
				var ang := ante.basis.z.signed_angle_to(quiere.normalized(), y)
				ante.basis = Basis(y, clampf(ang * .7, -1.5, 1.5)) * ante.basis
		else:
			giro = ante.basis
		r[x[3]] = ante
		r[x[5]] = Transform3D(giro, c[1])
		# Con la mano libre los dedos se aflojan desde los nudillos
		var abre := 0.0 if agarra else float(x[9])
		r[x[6]] = r[x[5]] * Transform3D(Basis(mano[0], x[0] * abre), mano[3])
	for x: Array in [[-1.0, p.pd, p.fd, MUSLO_D, PIERNA_D, PIE_D], [1.0, p.pi, p.fi, MUSLO_I, PIERNA_I, PIE_I]]:
		if p.suelto < .01:  # la suela nunca baja del piso
			x[1] = Vector3(x[1].x, maxf(x[1].y, _tobillo(x[2])), x[1].z)
		var h := pel * Vector3(CADERA.x * x[0], -.005, 0)
		var polo := (Basis(Vector3.UP, p.gc.y * (1 - p.suelto)) * p.rod + Vector3(x[0] * p.abre, 0, 0)).normalized()
		var c := _doblar(h, x[1], PIERNA[0], PIERNA[1], polo)
		r[x[3]] = hueso(h, c[0], polo)
		r[x[4]] = hueso(c[0], c[1], polo)
		var plano := Basis(Vector3.UP, p.gc.y * .5 + x[0] * .18) * Basis(Vector3.RIGHT, x[2])
		# En un caído el pie queda en línea con la pierna, con la punta para afuera
		var sigue: Basis = (r[x[4]] as Transform3D).basis * Basis(Vector3.BACK, PI) * Basis(Vector3.UP, x[0] * .35) * Basis(Vector3.RIGHT, .2)
		r[x[5]] = Transform3D(plano.orthonormalized().slerp(sigue.orthonormalized(), p.suelto), c[1])
		if p.suelto > 0:
			# La punta y el talón del caído tampoco se entierran: se levanta la pierna lo que falta
			var pie: Transform3D = r[x[5]]
			var bajo := (pie * Vector3(0, .0, SUELA[1])).y - .02
			for lado: float in [-.036, .036]:
				bajo = minf(bajo, minf((pie * Vector3(lado, -.045, SUELA[1] - .01)).y, (pie * Vector3(lado, -.045, SUELA[2])).y))
			if bajo < 0:
				c = _doblar(h, c[1] + Vector3(0, -bajo, 0), PIERNA[0], PIERNA[1], polo)
				r[x[3]] = hueso(h, c[0], polo)
				r[x[4]] = hueso(c[0], c[1], polo)
				r[x[5]] = Transform3D(pie.basis, c[1])
	r[ARMA] = hueso(p.a0, p.a1, p.filo) if p.con_arma > .5 else Transform3D(Basis.from_scale(Vector3.ONE * .0001), p.c)
	r[BAQUETA] = hueso(p.b0, p.b1, Vector3(0, .1, 1)) if p.con_baqueta > .5 else Transform3D(Basis.from_scale(Vector3.ONE * .0001), p.c)
	var gorro := cab
	if p.gorro > 0:
		gorro = Transform3D(cab.basis.orthonormalized().slerp(Basis.from_euler(p.g_giro), p.gorro), cab.origin.lerp(p.g_en + Vector3(0, .055 * minf(1, p.suelto), 0) - Basis.from_euler(p.g_giro) * Vector3(0, .2, 0), p.gorro))
	r[GORRO] = gorro
	if not con_caballo:
		return r
	var lomo := Transform3D(Basis.from_euler(p.gh), p.h)
	# El jinete va con el caballo hasta que se suelta
	var lleva := lomo.interpolate_with(Transform3D.IDENTITY, 1 - p.monta)
	for i in range(LOMO) + [MANO_D, MANO_I, DEDOS_D, DEDOS_I]:
		r[i] = lleva * r[i]
	r[LOMO] = lomo
	r[CUELLO] = lomo * Transform3D(Basis(Vector3.RIGHT, p.cue), Vector3(0, .74, .27))
	r[TESTA] = r[CUELLO] * Transform3D(Basis(Vector3.RIGHT, p.tes), Vector3(0, .335, .25))
	r[RIENDA] = Transform3D(lomo.basis, (r[MANO_I] * (_mano(1.0)[2] as Vector3)).lerp(lomo * Vector3(.03, .9, .2), 1 - p.monta))
	r[COLA] = lomo * Transform3D(Basis.from_euler(p.cola), Vector3(0, .76, -.42))
	for i in 4:
		var a: Vector3 = lomo * (PATAS[i] as Vector3)
		var polo := lomo.basis * Vector3(0, 0, 1 if i < 2 else -1)
		var c := _doblar(a, p.patas[i], LARGO_PATA[0], LARGO_PATA[1], polo)
		r[PATA + i] = hueso(a, c[0], polo)
		r[CANIA + i] = hueso(c[0], c[1], polo)
		# El casco acompaña: plano si pisa, recogido si va en el aire
		var aire := clampf(((p.patas[i] as Vector3).y - .05) * 6, 0, 1)
		var base: Basis = r[CANIA + i].basis * Basis(Vector3.RIGHT, PI) if i < 2 else r[CANIA + i].basis * Basis(Vector3.FORWARD, PI)
		r[CASCO + i] = Transform3D(Basis(Vector3.UP, p.gh.y).slerp(base.orthonormalized() * Basis(Vector3.RIGHT, .7), aire if p.monta > .5 else 1.0), c[1])
	return r


## La postura en que están modelados los cuerpos: brazos apenas abiertos, piernas derechas, el arma parada en el origen.
static func reposo() -> Array[Transform3D]:
	if _reposo.is_empty():
		var p := Pose.new()
		p.md = Vector3(-.21, .475, .0); p.mi = Vector3(.21, .475, .0)
		p.pd = Vector3(-.06, .05, 0); p.pi = Vector3(.06, .05, 0)
		p.a0 = Vector3.ZERO; p.a1 = Vector3.UP
		p.b0 = Vector3.ZERO; p.b1 = Vector3.UP
		p.ad = 0; p.ai = 0
		p.con_baqueta = 1
		_reposo = _armar_huesos(p, true)
		_reposo[RIENDA].origin = Vector3(.03, .98, .2)
		for h in [ARMA, BAQUETA]:
			_reposo[h] = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	return _reposo


static func huesos(p: Pose, con_caballo: bool, mochila := false) -> Array[Transform3D]:
	var r := _esqueleto(p, con_caballo, mochila)
	var q := reposo()
	for i in HUESOS:
		r[i] = r[i] * q[i].affine_inverse()
	return r
