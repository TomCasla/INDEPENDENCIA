extends Node3D
## Lo que se ve de una ficha: sus hombres en 3D. No decide nada, solo muestra.

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Poses := preload("res://scripts/poses.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")
const Utileria := preload("res://scripts/utileria.gd")
const ESCALA := 0.5
const PASA := .2  # lo que tarda en pasar de una pose a la otra
const POR_FIGURA := {"I": 2.0, "F": 2.0, "C": 4.0, "A": 3.0, "G": 3.0}
## Jinetes con su caballo entero: los de atrás van en los huecos de los de adelante.
const JINETES := [Vector2(0, .27), Vector2(-.32, .22), Vector2(.32, .22), Vector2(-.16, -.32), Vector2(.17, -.32)]
## El general adelante y despegado; los suyos atrás, en dos filas centradas.
const ESCOLTA_A_CABALLO := [Vector2(0, .28), Vector2(-.33, .02), Vector2(.33, .02), Vector2(-.16, -.38), Vector2(.16, -.38)]
const ESCOLTA := [Vector2(0, .38), Vector2(-.345, .03), Vector2(-.115, .03), Vector2(.115, .03), Vector2(.345, .03), Vector2(-.23, -.24), Vector2(0, -.24), Vector2(.23, -.24)]

## Dónde trabajan los artilleros: el lugar, hacia dónde miran y qué hacen. El primero lleva el escobillón; el segundo, la mecha.
const PIEZA := {
	"quieto": [[Vector2(-.36, .1), 0.0, "quieto"], [Vector2(.37, -.02), 0.0, "botafuego"], [Vector2(-.3, -.38), 0.0, "espera"], [Vector2(.3, -.4), 0.0, "espera"]],
	"marcha": [[Vector2(-.38, .1), 0.0, "marcha"], [Vector2(.38, .06), 0.0, "anda"], [Vector2(-.075, -.6), 0.0, "empuja"], [Vector2(.085, -.6), 0.0, "empuja"]],
	"apunta": [[Vector2(-.42, .0), .5, "dispara"], [Vector2(.34, -.27), -.93, "prende"], [Vector2(-.4, -.4), .4, "dispara"], [Vector2(.45, -.5), -.4, "dispara"]],
	"entra": [[Vector2(-.36, .5), .9, "quieto"], [Vector2(.37, -.02), 0.0, "botafuego"], [Vector2(-.075, -.6), 0.0, "empuja"], [Vector2(.085, -.6), 0.0, "empuja"]],
	"carga": [[Vector2(-.125, .665), PI / 2, "ataca"], [Vector2(.37, -.02), 0.0, "botafuego"], [Vector2(-.3, -.38), 0.0, "espera"], [Vector2(.3, -.4), 0.0, "espera"]],
}
const CANON := Vector2(0, .06)
const CANON_ESC := .95
const RETROCEDE := .22

## Las poses que caminan salen de cuánto se movió cada uno de verdad (ver Poses.avance): así los pies no patinan.
const ANDANTES := ["marcha", "carga", "huida", "paso", "anda", "empuja"]
const VIENTO := Vector3(.88, 0, .47)  # las banderas flamean para el mismo lado que en las cinemáticas

## vel: ciclos por segundo (o duración, si es de una sola vez). suelto: cuánto va cada uno a su aire.
const ANIM := {
	"quieto": {vel = .13, suelto = 1.0}, "marcha": {vel = 2.1, suelto = .07}, "carga": {vel = 2.8, suelto = .5}, "pelea": {vel = 1.6, suelto = 1.0},
	"huida": {vel = 3.2, suelto = 1.0}, "festejo": {vel = 1.5, suelto = 1.0}, "recarga": {vel = 3.3, una_vez = true}, "dispara": {vel = .4, una_vez = true},
	"encabrita": {vel = 1.0, una_vez = true}, "alza": {vel = 1.1, una_vez = true},
}
## Formaciones: "" es la normal, de tres filas. La línea tira de una punta a la otra en TIRA_LINEA segundos.
const FORMA := 1.1  # lo que tardan en cambiar
const TIRA_LINEA := 1.1

static var _llama: StandardMaterial3D

signal levanta_polvo(en: Vector3)
signal tira(en: Vector3, hacia: Vector3)

var tipo := ""
var bando := 0
var montados := false  # van a caballo
var inicial := 0
var mostrados := 0
var marchando := false
var posando := false  # para las fotos: camina en el lugar
var figuras: Array[MeshInstance3D] = []
var _flecha: MeshInstance3D
var _canon: Node3D
var _anim := "quieto"
var _t := 0.0
var _esparce := 0.0
var _recarga := 0.0
var _total := 0
var _polvo := 0.0
var formacion := ""
var _formando := 0.0
var _enfrente := 0.0  # en el cuadro, de qué lado viene el que ataca (ángulo propio)
var _ultima := Transform3D()  # dónde estaba en el cuadro anterior
var _servicio := -1.0  # desde cuándo están volviendo a cargar el cañón
var _retro := 0.0  # cuánto está corrido para atrás
var _baja := 0.0  # cuánto lo llevan levantado de la cola
var _canon_en := Vector3.INF
var _rueda := 0.0
var _alza := -1.0  # desde cuándo levanta la espada el general
var _tambor: MeshInstance3D


func armar(f: Reglas.Ficha) -> void:
	tipo = f.tipo; bando = f.bando; montados = Reglas.a_caballo(f); inicial = f.inicial; mostrados = f.hombres
	position = Escenario.centro(f.pos)
	rotation.y = angulo(f.mira)
	var lugares: Array[Vector2] = []
	match tipo:
		"C": lugares.assign(JINETES)
		"A":
			for x: Array in PIEZA.quieto:
				lugares.append(x[0])
			_canon = Figuras.canon_rodante()
			_canon.scale = Vector3.ONE * CANON_ESC
			_canon.position = Vector3(CANON.x, 0, CANON.y)
			add_child(_canon)
		"G":
			lugares.assign(ESCOLTA_A_CABALLO if montados else ESCOLTA)
		_:
			for l: Dictionary in _lugares("", clampi(ceili(inicial / POR_FIGURA[tipo]), 3, 15 if tipo == "I" else 12)):
				lugares.append(l.p)
	var porta := _quien_porta(lugares.size())
	for i in lugares.size():
		var m := MeshInstance3D.new()
		match tipo:
			"C": Figuras.vestir(m, "C", bando, (i * 2 + bando + f.id) % 5, f.cat)
			"A": Figuras.vestir(m, "S", bando, 0, f.cat)
			"G":
				if montados:
					Figuras.vestir(m, "K" if i == 0 else ("L" if i == porta else "C"), bando, 4 if i == 0 else i % 4, 2)
				else:
					Figuras.vestir(m, "J" if i == 0 else ("N" if i == porta else "I"), bando, 0, 2)
			_: Figuras.vestir(m, "N" if i == porta else tipo, bando, 0, f.cat)
		m.add_to_group("cuerpos")
		m.scale = Vector3.ONE * (ESCALA * (1.15 if tipo == "G" and i == 0 else randf_range(.965, 1.035)))
		m.position = Vector3(lugares[i].x + randf_range(-.015, .015), 0, lugares[i].y + randf_range(-.015, .015))
		m.rotation.y = randf_range(-.06, .06)
		m.set_meta("d", randf())
		if i == porta:
			_dar_bandera(m)
		add_child(m)
		figuras.append(m)
	_total = figuras.size()
	# Flecha en el suelo: hacia dónde mira la ficha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0, .13), Vector3(-.17, 0, 0), Vector3(.17, 0, 0)]:
		st.add_vertex(v)
	_flecha = MeshInstance3D.new()
	_flecha.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color("9fd0ff") if bando == 0 else Color("ff9a86")
	_flecha.material_override = mat
	_flecha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flecha.position = Vector3(0, 0, .42)
	add_child(_flecha)
	apoyar()


## Cuál lleva la bandera al armar la unidad: uno de la primera fila, y en la escolta el que va a la izquierda del general.
func _quien_porta(n: int) -> int:
	if tipo == "G":
		return 2 if montados else 4
	return 1 if tipo in ["I", "F"] and n > 1 and not (bando == 1 and Figuras.bandidos) else -1


func _dar_bandera(m: MeshInstance3D) -> void:
	var b := Utileria.bandera(bando, Poses.LARGO_ASTA, .84)
	Cuerpos.llevar_asta(m, b)
	m.set_meta("viento", VIENTO)


func _abanderado() -> MeshInstance3D:
	for m in figuras:
		if m.has_meta("asta"):
			return m
	return null


## Dónde va cada figura en una formación: p lugar, r hacia dónde mira, rodilla si se hinca, porta si es el de la bandera.
func _lugares(cual: String, n: int, porta := false) -> Array[Dictionary]:
	if porta and n > 1 and cual in ["cuadro", "linea"]:
		# La bandera va en el medio del cuadro, o detrás del centro de la línea
		var con := _lugares(cual, n - 1)
		con.append({p = Vector2(0, 0 if cual == "cuadro" else -.32), r = 0.0, rodilla = false, porta = true})
		return con
	var r: Array[Dictionary] = []
	for i in n:
		match cual:
			"linea":
				var por := ceili(n / 2.0)
				var en_fila := por if i < por else n - por
				r.append({p = Vector2((i % por - (en_fila - 1) / 2.0) * .195 + (0.0 if i < por else .045), .14 if i < por else -.11), r = 0.0, rodilla = i < por})
			"columna":
				r.append({p = Vector2((i % 3 - 1) * .22, .34 - (i / 3) * .2), r = 0.0, rodilla = false})
			"cuadro":
				var cara := i % 4
				var en_cara := (n - cara + 3) / 4
				var giro := cara * PI / 2
				r.append({p = Vector2((i / 4 - (en_cara - 1) / 2.0) * .17, .33).rotated(-giro), r = giro, rodilla = (i / 4) % 2 == 0})
			_ when tipo == "G":
				var sitios := ESCOLTA_A_CABALLO if montados else ESCOLTA
				r.append({p = sitios[i % sitios.size()], r = 0.0, rodilla = false})
			_ when montados:
				r.append({p = JINETES[i % 5], r = 0.0, rodilla = false})
			_ when tipo == "A":
				r.append({p = PIEZA.quieto[i % 4][0], r = 0.0, rodilla = false})
			_:
				# De a cuatro, con lugar para los codos, y cada fila corrida para asomar entre los de adelante
				var en_fila := mini(4, n - (i / 4) * 4)
				var corre := .0575 if (i / 4) % 2 else -.0575
				r.append({p = Vector2((i % 4 - (en_fila - 1) / 2.0) * .23 + corre, .27 - (i / 4) * .25), r = 0.0, rodilla = false})
	if porta and r:
		r[mini(1, n - 1)].porta = true
	return r


## Cada soldado corre a su lugar de la formación nueva. También sirve para cerrar filas tras las bajas.
func formar(cual: String) -> void:
	var cambia := cual != formacion
	formacion = cual
	_anim = "quieto"
	var libres := figuras.duplicate()
	var orden := figuras.duplicate()
	orden.clear()
	_formando = FORMA + .3
	var porta := _abanderado() if tipo != "G" else null
	var lugares := _lugares(cual, figuras.size(), porta != null)
	lugares.sort_custom(func(a, b): return a.has("porta") and not b.has("porta"))
	for l in lugares:
		var va: MeshInstance3D = libres[0]
		# El general se queda con su puesto, al frente
		for m: MeshInstance3D in (libres if tipo != "G" or not orden.is_empty() else libres.slice(0, 1)):
			if Vector2(m.position.x, m.position.z).distance_squared_to(l.p) < Vector2(va.position.x, va.position.z).distance_squared_to(l.p):
				va = m
		if l.has("porta"):
			va = porta
		libres.erase(va)
		orden.append(va)
		_correr(va, l)
	figuras.assign(orden)
	if not cambia:
		pass  # solo cierran filas
	elif cual == "columna":
		if not _tambor:
			_tambor = MeshInstance3D.new()
			Figuras.vestir(_tambor, "T", bando)
			_tambor.add_to_group("cuerpos")
			_tambor.scale = Vector3.ONE * ESCALA
			_tambor.set_meta("d", 0.0)
			add_child(_tambor)
		_tambor.position = Vector3(0, 0, -.42)
		_tambor.visible = true
		_correr(_tambor, {p = Vector2(-.34, .3), r = 0.0, rodilla = false})
	elif _tambor:
		_tambor.visible = false
	await get_tree().create_timer(_formando, false).timeout


## Los de otra unidad se suman a esta: corren a su lugar, y sobran los que no entran en el dibujo.
func recibir(otro: Node3D, f: Reglas.Ficha) -> void:
	for m: MeshInstance3D in otro.figuras:
		otro._frenar(m)
		if m.has_meta("asta"):  # queda una sola bandera
			m.get_meta("asta").queue_free()
			m.remove_meta("asta")
			Figuras.vestir(m, tipo, bando, 0, f.cat)
		m.reparent(self)
		figuras.append(m)
	otro.figuras.clear()
	otro.queue_free()
	var entran: int = {"C": 5, "A": 4, "I": 15}.get(tipo, 12)
	while figuras.size() > entran:
		figuras.pop_back().queue_free()
	for m in figuras:
		m.remove_meta("antes")
	inicial = f.inicial
	mostrados = f.hombres
	_total = maxi(figuras.size(), roundi(float(figuras.size()) * inicial / maxi(1, f.hombres)))
	for m in figuras:
		var x: Array = m.get_meta("cuerpo")
		Figuras.vestir(m, x[0], bando, x[2], f.cat)
	await formar(formacion)


func _correr(m: MeshInstance3D, l: Dictionary) -> void:
	var de := Vector2(m.position.x, m.position.z)
	m.set_meta("rodilla", l.rodilla)
	m.set_meta("r", l.r)
	m.set_meta("corre", true)
	var tarda := clampf(.35 + de.distance_to(l.p) * 1.6, .4, FORMA)
	_frenar(m)
	var t := m.create_tween()
	m.set_meta("tween", t)
	t.tween_interval(randf_range(0, .15))
	if de.distance_to(l.p) > .05:
		t.tween_property(m, "rotation:y", m.rotation.y + wrapf(atan2(l.p.x - de.x, l.p.y - de.y) - m.rotation.y, -PI, PI), .16)
	t.parallel().tween_property(m, "position:x", l.p.x, tarda)
	t.parallel().tween_property(m, "position:z", l.p.y, tarda)
	t.tween_callback(func():
		m.set_meta("corre", false)
		m.create_tween().tween_property(m, "rotation:y", m.rotation.y + wrapf(l.r - m.rotation.y, -PI, PI), .22))


func _frenar(m: MeshInstance3D) -> void:
	if m.has_meta("tween") and m.get_meta("tween"):
		m.get_meta("tween").kill()
	m.set_meta("corre", false)


## Lo que hace cada uno según la formación, cuando el regimiento hace "que".
func _segun_formacion(m: MeshInstance3D, que: String) -> String:
	if m.has_meta("asta"):
		return que
	var rodilla: bool = m.get_meta("rodilla", false)
	if formacion == "cuadro" and que in ["quieto", "pelea"]:
		if que == "pelea" and cos(m.get_meta("r") - _enfrente) > .6:
			return "pelea"
		return "clava" if rodilla else "firme"
	if formacion == "linea" and rodilla:
		return {"apunta": "rodilla", "dispara": "rodilla_tira"}.get(que, que)
	return que


static func angulo(mira: int) -> float:
	var d: Vector2i = Reglas.DIR[mira]
	return atan2(d.x, d.y)


func _process(delta: float) -> void:
	var mueve := transform != _ultima or _formando > 0
	_ultima = transform
	_formando = maxf(0, _formando - delta)
	if _canon:
		mueve = _servir(delta) or mueve
	if mueve:
		apoyar()
	_t += delta
	_pintar(delta, mueve)
	if _canon:
		_rodar(delta)
	if montados and marchando:
		_polvo -= delta
		if _polvo <= 0:
			_polvo = .09
			levanta_polvo.emit(to_global(Vector3(randf_range(-.3, .3), .05, -.45)))
	if _recarga > 0:
		_recarga -= delta
		if _recarga <= 0 and _anim == "recarga":
			pose("quieto")


## Cuánto se movió cada uno desde el cuadro anterior: suma sus pasos y devuelve a qué velocidad va.
func _caminar(m: MeshInstance3D, delta: float, mueve: bool) -> float:
	if delta <= 0:
		return m.get_meta("vel", 0.0)
	var vel: float = m.get_meta("vel", 0.0)
	if not mueve and vel == 0.0:
		return 0.0
	var en := m.global_position
	var d: Vector3 = en - m.get_meta("antes", en)
	m.set_meta("antes", en)
	d.y = 0
	var largo := d.length()
	if largo > .8:  # lo pusieron en otro lado
		largo = 0.0
	var atras := d.dot(global_basis * (m.basis.z)) < -largo * m.scale.x * .4
	m.set_meta("pasos", m.get_meta("pasos", 0.0) + (-largo if atras else largo))
	vel = lerpf(vel, largo / delta, 1 - exp(-delta * 16))
	if vel < .02 and largo == 0.0:
		vel = 0.0
	m.set_meta("vel", vel)
	return vel


## Con qué aire se mueve el que está cambiando de lugar, según lo rápido que va.
func _aire(m: MeshInstance3D, que: String, vel: float) -> String:
	if posando:
		return que
	var a_caballo: bool = m.get_meta("grupo") in ["C", "L"]
	if que in ["marcha", "carga", "huida", "paso"]:
		if vel < .07 and que != "huida":
			return "quieto"
		if a_caballo and vel < .75:
			return "paso"
		return que
	if que in ANDANTES:
		return que if vel > .05 else {"anda": "espera"}.get(que, que)
	if vel > .2 and m.get_meta("grupo") == "S" and que in ["ataca", "prende", "dispara"]:
		return "marcha" if m == figuras[0] else "anda"
	if vel > .13 and que in ["quieto", "firme", "clava", "recarga", "botafuego", "espera", "redobla"]:
		if a_caballo:
			return "paso" if vel < .9 else "marcha"
		if m.get_meta("grupo") == "S":
			return "marcha" if m == figuras[0] else "anda"
		return "marcha" if vel < 1.0 or m.get_meta("grupo") == "T" else "carga"
	return que


## Pone a cada figura en el cuadro que le toca.
func _pintar(delta := 0.0, mueve := false) -> void:
	var a: Dictionary = ANIM.get(_anim, {})
	for i in figuras.size():
		var m := figuras[i]
		var d: float = m.get_meta("d")
		var porta := m.has_meta("asta")
		if formacion == "linea" and _anim == "dispara":
			d = clampf(.5 - m.position.x, 0, 1)
		elif formacion == "columna" and _anim == "marcha":
			d = 0.0  # todos con el mismo pie
		var que := _anim
		var k := 0.0
		if a.has("una_vez"):
			k = (_t - d * _esparce) / a.vel
			if porta:
				que = "quieto"
				k = _t * ANIM.quieto.vel + d
			elif k < 0:
				que = "apunta" if _anim in ["dispara", "recarga"] else "quieto"
			elif _anim == "recarga" and k >= 1:
				que = "quieto"
				k = _t * ANIM.quieto.vel + d
			elif _anim == "dispara" and tipo != "A" and not m.has_meta("tiro"):
				m.set_meta("tiro", true)
				var alto := .685 if formacion == "linea" and m.get_meta("rodilla", false) else .885
				_fogonazo(m, Vector3(-.03, alto, .86), .16)
				_fogonazo(m, Vector3(-.09, alto - .06, .32), .045)  # la cazoleta
				tira.emit(m.to_global(Vector3(-.03, alto, .96)), m.global_basis.z.normalized())
			if que == _anim:
				k = clampf(k, 0, .999)
		elif a:
			k = fposmod(_t * a.vel + d * a.suelto, 1)
		if _canon:
			que = _tarea(i, que)
			if que != _anim:
				k = fposmod(_t * {"ataca": .75, "espera": .16, "botafuego": .16, "quieto": .13}.get(que, 1.0) + (0.0 if que == "ataca" else d), 1)
		if formacion:
			que = _segun_formacion(m, que)
		if _alza >= 0 and i == 0:
			que = "alza"
			k = clampf((_t - _alza) / ANIM.alza.vel, 0, .999)
		var vel := _caminar(m, delta, mueve)
		if vel > 0 or que in ANDANTES:
			que = _aire(m, que, vel)
			if que in ANDANTES:
				# Cada pie queda clavado donde apoya: la pierna se mueve lo que avanza el cuerpo
				var suelto: float = ANIM.get(que, ANIM.marcha).suelto
				k = fposmod(m.get_meta("pasos", 0.0) / (Poses.avance(m.get_meta("grupo"), que) * ESCALA) + d * suelto, 1)
		_posar(m, que, k, delta)
		if porta:
			# La tela va con el viento y se atrasa cuando corren
			var g := m.global_basis.z.normalized() * vel * .8
			var aire: Vector3 = m.get_meta("viento", VIENTO)
			aire = aire.lerp((VIENTO - g).rotated(Vector3.UP, .16 * sin(Time.get_ticks_msec() * .0013 + bando)), 1 - exp(-delta * 4))
			m.set_meta("viento", aire)
			Utileria.flamear(m.get_meta("asta").get_meta("tela"), aire)
	if _tambor and _tambor.visible:
		var vel := _caminar(_tambor, delta, mueve)
		if _anim in ["huida", "festejo"]:
			_posar(_tambor, _anim, fposmod(_t * ANIM[_anim].vel, 1), delta)
		elif vel > .1:
			_posar(_tambor, "marcha", fposmod(_tambor.get_meta("pasos", 0.0) / (Poses.avance("T", "marcha") * ESCALA), 1), delta)
		else:
			_posar(_tambor, "redobla", fposmod(_t, 1), delta)


# --- El cañón ---

## En qué andan los artilleros: marchan, apuntan, o vuelven a poner el cañón en su lugar y a cargarlo.
func _momento() -> String:
	if _servicio >= 0:
		return "apunta" if _servicio < .35 else ("entra" if _servicio < 1.75 else "carga")
	if _anim == "marcha":
		return "marcha"
	return "apunta" if _anim in ["apunta", "dispara"] else "quieto"


func _tarea(i: int, que: String) -> String:
	if que in ["pelea", "huida", "festejo", "carga"]:
		return que
	return PIEZA[_momento()][i % 4][2]


## Lleva a cada artillero a su lugar y corre el cañón. Devuelve si algo se movió.
func _servir(delta: float) -> bool:
	var paso := delta * .85
	var mueve := false
	if _servicio >= 0:
		_servicio += delta
		if _servicio > 5.2 or not _anim in ["apunta", "quieto"]:
			_servicio = -1.0
	var va := 0.0
	if _servicio >= 0:
		# Sale de golpe para atrás y lo devuelven a pulso
		va = RETROCEDE * (1 - pow(1 - clampf(_servicio / .16, 0, 1), 2)) * (1 - smoothstep(.95, 1.7, _servicio))
	if va != _retro:
		mueve = true
		_retro = va if _servicio >= 0 else move_toward(_retro, 0, delta)
	var alza := 1.0 if _momento() == "marcha" else (.45 if _momento() == "entra" else 0.0)
	_baja = move_toward(_baja, alza, delta * 4)
	_canon.position.z = CANON.y - _retro
	if _anim in ["huida", "festejo", "pelea"]:
		return mueve
	var puestos: Array = PIEZA[_momento()]
	for i in figuras.size():
		var m := figuras[i]
		if m.get_meta("corre", false):
			continue
		var x: Array = puestos[i % 4]
		var meta: Vector2 = x[0] - Vector2(0, _retro if x[2] == "empuja" else 0.0)
		var d := meta - Vector2(m.position.x, m.position.z)
		var mira: float = x[1]
		if d.length() > .004:
			mueve = true
			var l := minf(d.length(), paso * (1.6 if x[2] == "empuja" else 1.0))
			m.position += Vector3(d.x, 0, d.y).normalized() * l
			if d.length() > .06 and x[2] != "empuja" and _servicio < .35 or d.length() > .12:
				mira = atan2(d.x, d.y)
		var gira := wrapf(mira - m.rotation.y, -PI, PI)
		if absf(gira) > .001:
			m.rotation.y += gira * (1 - exp(-delta * 9))
			mueve = true
	return mueve


## Las ruedas giran lo que avanza cada una, y la cola se levanta para llevarlo.
func _rodar(delta: float) -> void:
	var en := _canon.global_position
	if _canon_en != Vector3.INF:
		var d := (en - _canon_en).dot(_canon.global_basis.z.normalized())
		if absf(d) < .8:
			_rueda += d / (Figuras.RUEDA * CANON_ESC)
	_canon_en = en
	var giro: float = _canon.get_meta("giro", rotation.y)
	var dobla := wrapf(rotation.y - giro, -PI, PI) * Figuras.EJE / Figuras.RUEDA
	_canon.set_meta("giro", rotation.y)
	_canon.set_meta("dobla", _canon.get_meta("dobla", 0.0) + dobla)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var a: float = _rueda - s * _canon.get_meta("dobla")
		(_canon.get_meta("ruedas")[i] as Node3D).basis = Basis(Vector3.RIGHT, a) * Basis(Vector3.UP, 0.0 if i == 0 else PI)
	# El culatazo lo hace cabecear
	var salta := 0.0
	if _servicio >= 0 and _servicio < .5:
		salta = -.13 * sin(clampf(_servicio / .5, 0, 1) * PI) * (1 - _servicio)
	(_canon.get_meta("cuna") as Node3D).rotation.x = .3 * _baja + salta
	(_canon.get_meta("palanca") as Node3D).visible = _baja > .05


## Cada uno pasa de a poco de su pose anterior a la nueva. El tiro sale de golpe.
func _posar(m: MeshInstance3D, que: String, k: float, delta: float) -> void:
	var llega: float = m.get_meta("llega", 1.0) + delta / PASA
	if que != m.get_meta("que", "quieto"):
		m.set_meta("que", que)
		llega = 1.0 if que in ["dispara", "rodilla_tira"] else 0.0
	llega = minf(1, llega)
	m.set_meta("llega", llega)
	Figuras.posar(m, que, k, llega)


## Cada figura pisa el terreno donde está parada, y sus pies siguen la pendiente.
func apoyar() -> void:
	var b := Basis(Vector3.UP, rotation.y)
	for m: Node3D in figuras + [_flecha] + ([_tambor] if _tambor else []) + ([_canon] if _canon else []):
		var g := position + b * Vector3(m.position.x, 0, m.position.z)
		var piso := Escenario.piso(g.x, g.z)
		m.position.y = piso - position.y + (.045 if m == _flecha else 0.0)
		if m == _flecha:
			continue
		# Cuánto sube el suelo hacia los costados y hacia adelante de cada uno; en las azoteas y el puente, nada
		var sube := Vector2.ZERO
		if absf(piso - Escenario.altura(g.x, g.z)) < .01:
			var n := Escenario.pendiente(g.x, g.z)
			var mio := b * Basis(Vector3.UP, m.rotation.y)
			var hacia := Vector3(-n.x / n.y, 0, -n.z / n.y)
			sube = Vector2(clampf(hacia.dot(mio.x), -.7, .7), clampf(hacia.dot(mio.z), -.7, .7))
		if m == _canon:
			m.rotation = Vector3(-atan(sube.y), 0, atan(sube.x))
			continue
		Cuerpos.pisar(m, sube.x, sube.y, montados)
		# Se dibuja al lado del tronco o la piedra, no adentro
		var q := Escenario.esquivar(g.x, g.z)
		var d := Vector3(q.x - g.x, 0, q.y - g.z)
		if d.length_squared() > 1e-6:
			d.y = Escenario.piso(q.x, q.y) - piso
		Figuras.correr(m, m.basis.inverse() * (b.inverse() * d))


## quieto, marcha, carga, apunta, dispara, recarga, pelea, huida, festejo
func pose(nombre: String, esparcir := 0.0) -> void:
	_anim = nombre
	_t = 0
	_esparce = esparcir
	for m in figuras:
		m.remove_meta("tiro")
	_pintar()


## Descarga: los fusiles no salen todos juntos, y después recargan sin frenar el juego.
func disparar() -> void:
	if tipo == "A":
		_servicio = 0.0
		_fogonazo(_canon, Vector3(0, .33, .48), .5)
		_fogonazo(_canon, Vector3(0, .37, -.09), .1)  # el oído
		await get_tree().create_timer(.9, false).timeout
		if _anim == "apunta":
			pose("quieto")
		return
	var corrida := TIRA_LINEA if formacion == "linea" else .4
	pose("dispara", corrida)
	await get_tree().create_timer(corrida + .5, false).timeout
	if _anim == "dispara":
		pose("recarga")
		_esparce = .6
		_recarga = ANIM.recarga.vel + .7


## La llamarada: tres planos cruzados que se abren y se apagan enseguida.
func _fogonazo(de: Node3D, en: Vector3, radio: float) -> void:
	if not _llama:
		_llama = StandardMaterial3D.new()
		_llama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_llama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_llama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_llama.cull_mode = BaseMaterial3D.CULL_DISABLED
		_llama.vertex_color_use_as_albedo = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var g := randf() * TAU
		var fuera := Vector3(cos(g), sin(g), 0)
		var punta := (fuera * randf_range(.1, .55) + Vector3(0, 0, randf_range(.9, 1.7))) * radio
		var l := fuera.cross(Vector3.BACK) * radio * .3
		for x: Array in [[Vector3.ZERO, Color(1, .95, .7)], [punta * .45 + l, Color(1, .6, .18, .8)], [punta, Color(1, .3, .05, 0)], [Vector3.ZERO, Color(1, .95, .7)], [punta, Color(1, .3, .05, 0)], [punta * .45 - l, Color(1, .6, .18, .8)]]:
			st.set_color(x[1])
			st.add_vertex(x[0])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _llama
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = en
	de.add_child(m)
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3(1.5, 1.5, 1.3), .06).from(Vector3.ONE * .5)
	t.tween_property(m, "scale", Vector3(.6, .6, .2), .08)
	t.tween_callback(m.queue_free)


## Una llamarada donde no se ve; la usa Efectos.preparar.
func probar_fogonazo(en: Vector3) -> void:
	_fogonazo(self, to_local(en), .1)


## Gira hacia un punto exacto, también en diagonal.
func encarar(p: Vector3, tiempo := .3) -> void:
	if formacion == "cuadro":
		# El cuadro no gira: contesta la cara que da para ese lado
		_enfrente = atan2(p.x - position.x, p.z - position.z) - rotation.y
		return
	await _girar_a(atan2(p.x - position.x, p.z - position.z), tiempo)


## El general levanta la espada mientras los suyos festejan.
func alzar() -> void:
	_alza = _t


## La punta de la espada levantada, en el mundo.
func punta() -> Vector3:
	var p := Poses.armar(figuras[0].get_meta("grupo"), "alza", clampf((_t - _alza) / ANIM.alza.vel, 0, .999) if _alza >= 0 else 1.0)
	return figuras[0].to_global(p.a0 + (p.a1 - p.a0).normalized() * .5)


func girar_hacia(angulo_: float, tiempo := .7) -> void:
	await _girar_a(angulo_, tiempo)


func girar(mira: int, tiempo := .3) -> void:
	await _girar_a(angulo(mira), tiempo)


func _girar_a(meta: float, tiempo: float) -> void:
	var a := rotation.y + wrapf(meta - rotation.y, -PI, PI)
	if absf(a - rotation.y) < .01:
		return
	var t := create_tween()
	t.tween_property(self, "rotation:y", a, tiempo)
	t.tween_callback(apoyar)
	await t.finished


func ir(p: Vector3, tiempo: float) -> void:
	marchando = true
	var t := create_tween()
	t.tween_property(self, "position", p, tiempo)
	await t.finished
	marchando = false
	apoyar()


## Sigue el camino de corrido: arranca y frena de a poco y dobla en curva, sin parar en cada casilla.
func marchar(camino: Array[Vector2i], desde: Vector2i) -> void:
	if camino.is_empty():
		pose("quieto")
		return
	var paradas: Array[Vector3] = [Escenario.centro(desde)]
	for c in camino:
		paradas.append(Escenario.centro(c))
	var curva := Curve2D.new()
	curva.bake_interval = .04
	for i in paradas.size():
		var p := Vector2(paradas[i].x, paradas[i].z)
		var entra := Vector2.ZERO
		var sale := Vector2.ZERO
		if i > 0 and i < paradas.size() - 1:
			entra = (Vector2(paradas[i - 1].x, paradas[i - 1].z) - p).normalized() * .3
			sale = (Vector2(paradas[i + 1].x, paradas[i + 1].z) - p).normalized() * .3
			var recta := (sale - entra).normalized() * .3
			entra = -recta
			sale = recta
		curva.add_point(p, entra, sale)
	var primero := paradas[1] - paradas[0]
	var falta := absf(wrapf(atan2(primero.x, primero.z) - rotation.y, -PI, PI))
	if falta > .3:
		await _girar_a(atan2(primero.x, primero.z), .12 + falta * .16)
	pose("marcha")
	marchando = true
	var largo := curva.get_baked_length()
	var tarda := largo * (.62 if montados else (1.25 if tipo == "A" else 1.1)) + .2
	var rampa := minf(.3, tarda / 3)
	var maxima := largo / (tarda - rampa)
	var antes := [0.0]
	var t := create_tween()
	t.tween_method(func(x: float):
		var s: float
		if x < rampa:
			s = maxima * x * x / rampa / 2
		elif x < tarda - rampa:
			s = maxima * (x - rampa / 2)
		else:
			s = largo - maxima * (tarda - x) * (tarda - x) / rampa / 2
		var p := curva.sample_baked(s)
		var q := curva.sample_baked(minf(largo, s + .12)) - curva.sample_baked(maxf(0, s - .06))
		var tramo := clampf(s / largo, 0, 1) * camino.size()
		var i := mini(int(tramo), camino.size() - 1)
		position = Vector3(p.x, lerpf(paradas[i].y, paradas[i + 1].y, tramo - i), p.y)
		if q.length() > .01:
			rotation.y = lerp_angle(rotation.y, atan2(q.x, q.y), 1 - exp(-(x - antes[0]) * 14))
		antes[0] = x, 0.0, tarda, tarda)
	await t.finished
	position = paradas[-1]
	marchando = false
	apoyar()
	pose("quieto")


## Caen figuras hasta representar la cantidad de hombres que queda. golpe: tiro, choque o canon.
func quedan(hombres: int, campo: Node3D, golpe := "tiro") -> void:
	mostrados = hombres
	var n := maxi(1, ceili(float(hombres) / inicial * _total))
	while figuras.size() > n:
		# El general es la figura 0 y cae último; la bandera tampoco se deja caer
		var i := randi_range(1, figuras.size() - 1)
		if figuras[i].has_meta("asta") and figuras.size() > (2 if tipo == "G" else 1):
			i = 1 if i > 1 else (0 if tipo != "G" else figuras.size() - 1)
		var m: MeshInstance3D = figuras.pop_at(i)
		_frenar(m)
		m.reparent(campo)
		_caer(m, golpe)


## Una muerte al azar, según qué lo alcanzó. Queda tendido siguiendo la pendiente.
func _caer(m: MeshInstance3D, golpe: String) -> void:
	var cual: int
	var tarda: float
	if montados:
		cual = randi() % 2
		tarda = Poses.TARDA_CABALLO[cual]
	else:
		cual = {"canon": [4, 4, 4, 0, 2], "choque": [1, 3, 5, 5, 0]}.get(golpe, [0, 0, 1, 2, 2, 3, 5]).pick_random()
		tarda = Poses.TARDA[cual]
	tarda *= randf_range(.9, 1.15)
	var espera := randf_range(0, .3)
	var giro := m.rotation.y + randf_range(-.5, .5)
	var desde := m.quaternion
	var ladera: Vector3 = m.get_meta("ladera", Vector3.ZERO)
	var arriba := Escenario.pendiente(m.position.x, m.position.z) if is_equal_approx(Escenario.piso(m.position.x, m.position.z), Escenario.altura(m.position.x, m.position.z)) else Vector3.UP
	var hasta := Quaternion(Vector3.UP, arriba) * Quaternion(Vector3.UP, giro)
	var t := m.create_tween()
	t.tween_interval(maxf(.01, espera))
	t.tween_method(func(k: float):
		Figuras.posar(m, "muere%d" % cual, k, minf(1, k * tarda / .1))
		m.quaternion = desde.slerp(hasta, smoothstep(0, .6, k))
		Cuerpos.pisar(m, ladera.x * (1 - smoothstep(0, .6, k)), ladera.y * (1 - smoothstep(0, .6, k)), montados), 0.0, 1.0, tarda)
	t.tween_method(func(k: float): Figuras.correr(m, Vector3.ZERO, k), 0.0, 1.0, 2.0)


func huir(_campo: Node3D) -> void:
	var lejos := position + Vector3(randf_range(-1.5, 1.5), 0, 11 if bando == 0 else -11)
	rotation.y = atan2(lejos.x - position.x, lejos.z - position.z)
	_flecha.visible = false
	marchando = true
	if _canon:
		# El cañón queda abandonado y al rato se pierde de vista
		var c := _canon
		_canon = null
		c.reparent(_campo)
		var s := c.create_tween()
		s.tween_property(c, "scale", Vector3.ONE * .01, .4).set_delay(4.0)
		s.tween_callback(c.queue_free)
	pose("huida")
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", Escenario.altura(lejos.x, lejos.z) * Vector3.UP + Vector3(lejos.x, 0, lejos.z), 5.0)
	t.tween_property(self, "scale", Vector3.ONE * .05, .3).set_delay(4.7)
	await t.finished
	queue_free()
