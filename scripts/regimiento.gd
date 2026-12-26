extends Node3D
## Lo que se ve de una ficha: sus hombres en 3D. No decide nada, solo muestra.

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Poses := preload("res://scripts/poses.gd")
const ESCALA := 0.5
const PASA := .16  # lo que tarda en pasar de una pose a la otra
const POR_FIGURA := {"I": 2.0, "F": 2.0, "C": 4.0, "A": 3.0, "G": 3.0}
## Jinetes con su caballo entero: los de atrás van en los huecos de los de adelante.
const JINETES := [Vector2(0, .27), Vector2(-.32, .22), Vector2(.32, .22), Vector2(-.16, -.32), Vector2(.17, -.32)]
## El general adelante y despegado; los suyos atrás, en dos filas centradas.
const ESCOLTA_A_CABALLO := [Vector2(0, .28), Vector2(-.33, .02), Vector2(.33, .02), Vector2(-.16, -.38), Vector2(.16, -.38)]
const ESCOLTA := [Vector2(0, .38), Vector2(-.345, .03), Vector2(-.115, .03), Vector2(.115, .03), Vector2(.345, .03), Vector2(-.23, -.24), Vector2(0, -.24), Vector2(.23, -.24)]

## vel: ciclos por segundo (o duración, si es de una sola vez). suelto: cuánto va cada uno a su aire.
const ANIM := {
	"quieto": {vel = .13, suelto = 1.0}, "marcha": {vel = 2.1, suelto = .07}, "carga": {vel = 2.8, suelto = .5}, "pelea": {vel = 1.6, suelto = 1.0},
	"huida": {vel = 3.2, suelto = 1.0}, "festejo": {vel = 1.5, suelto = 1.0}, "recarga": {vel = 1.5, suelto = .6}, "dispara": {vel = .4, una_vez = true},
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
var figuras: Array[MeshInstance3D] = []
var _flecha: MeshInstance3D
var _fijos: Array[MeshInstance3D] = []
var _anim := "quieto"
var _t := 0.0
var _esparce := 0.0
var _recarga := 0.0
var _total := 0
var _polvo := 0.0
var formacion := ""
var _formando := 0.0
var _enfrente := 0.0  # en el cuadro, de qué lado viene el que ataca (ángulo propio)
var _asta: MeshInstance3D
var _viento := 0.0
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
			lugares = [Vector2(-.33, .08), Vector2(.33, .04), Vector2(-.27, -.32), Vector2(.28, -.34)]
			_fijo(Figuras.canon(), Vector2(0, .06), .95)
		"G":
			lugares.assign(ESCOLTA_A_CABALLO if montados else ESCOLTA)
			_bandera()
		_:
			for l: Dictionary in _lugares("", clampi(ceili(inicial / POR_FIGURA[tipo]), 3, 15 if tipo == "I" else 12)):
				lugares.append(l.p)
	for i in lugares.size():
		var m := MeshInstance3D.new()
		match tipo:
			"C": Figuras.vestir(m, "C", bando, (i * 2 + bando + f.id) % 5, f.cat)
			"A": Figuras.vestir(m, "S", bando, 0, f.cat)
			"G":
				if montados:
					Figuras.vestir(m, "K" if i == 0 else "C", bando, 4 if i == 0 else i % 4, 2)
				else:
					Figuras.vestir(m, "J" if i == 0 else "I", bando, 0, 2)
			_: Figuras.vestir(m, tipo, bando, 0, f.cat)
		m.add_to_group("cuerpos")
		m.scale = Vector3.ONE * (ESCALA * (1.15 if tipo == "G" and i == 0 else randf_range(.965, 1.035)))
		m.position = Vector3(lugares[i].x + randf_range(-.015, .015), 0, lugares[i].y + randf_range(-.015, .015))
		m.rotation.y = randf_range(-.06, .06)
		m.set_meta("d", randf())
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


## Dónde va cada figura en una formación: p lugar, r hacia dónde mira, rodilla si se hinca.
func _lugares(cual: String, n: int) -> Array[Dictionary]:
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
				r.append({p = [Vector2(-.33, .08), Vector2(.33, .04), Vector2(-.27, -.32), Vector2(.28, -.34)][i % 4], r = 0.0, rodilla = false})
			_:
				# De a cuatro, con lugar para los codos, y cada fila corrida para asomar entre los de adelante
				var en_fila := mini(4, n - (i / 4) * 4)
				var corre := .045 if (i / 4) % 2 else -.045
				r.append({p = Vector2((i % 4 - (en_fila - 1) / 2.0) * .23 + corre, .27 - (i / 4) * .25), r = 0.0, rodilla = false})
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
	for l in _lugares(cual, figuras.size()):
		var va: MeshInstance3D = libres[0]
		# El general se queda con su puesto, al frente
		for m: MeshInstance3D in (libres if tipo != "G" or not orden.is_empty() else libres.slice(0, 1)):
			if Vector2(m.position.x, m.position.z).distance_squared_to(l.p) < Vector2(va.position.x, va.position.z).distance_squared_to(l.p):
				va = m
		libres.erase(va)
		orden.append(va)
		_correr(va, l)
	figuras.assign(orden)
	if not cambia:
		pass  # solo cierran filas
	elif cual == "cuadro":
		if not _asta:
			_asta = _bandera(Vector2.ZERO)
		_asta.visible = true
		_asta.scale = Vector3(1, .05, 1)
		create_tween().tween_property(_asta, "scale", Vector3.ONE, .5).set_delay(FORMA * .7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _asta:
		_asta.visible = false
	if not cambia:
		pass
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
		m.reparent(self)
		figuras.append(m)
	otro.figuras.clear()
	otro.queue_free()
	var entran: int = {"C": 5, "A": 4, "I": 15}.get(tipo, 12)
	while figuras.size() > entran:
		figuras.pop_back().queue_free()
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
		t.tween_property(m, "rotation:y", m.rotation.y + wrapf(atan2(l.p.x - de.x, l.p.y - de.y) - m.rotation.y, -PI, PI), .1)
	t.parallel().tween_property(m, "position:x", l.p.x, tarda)
	t.parallel().tween_property(m, "position:z", l.p.y, tarda)
	t.tween_callback(func():
		m.set_meta("corre", false)
		m.create_tween().tween_property(m, "rotation:y", m.rotation.y + wrapf(l.r - m.rotation.y, -PI, PI), .15))


func _frenar(m: MeshInstance3D) -> void:
	if m.has_meta("tween") and m.get_meta("tween"):
		m.get_meta("tween").kill()
	m.set_meta("corre", false)


## Lo que hace cada uno según la formación, cuando el regimiento hace "que".
func _segun_formacion(m: MeshInstance3D, que: String) -> String:
	if m.get_meta("corre", false):
		return "carga"
	var rodilla: bool = m.get_meta("rodilla", false)
	if formacion == "cuadro" and que in ["quieto", "pelea"]:
		if que == "pelea" and cos(m.get_meta("r") - _enfrente) > .6:
			return "pelea"
		return "clava" if rodilla else "firme"
	if formacion == "linea" and rodilla:
		return {"apunta": "rodilla", "dispara": "rodilla_tira"}.get(que, que)
	return que


func _fijo(malla: Mesh, en: Vector2, esc: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = Vector3(en.x, 0, en.y)
	m.scale = Vector3.ONE * esc
	add_child(m)
	_fijos.append(m)


func _bandera(en := Vector2(-.36, .28)) -> MeshInstance3D:
	if Figuras.Cuerpos.rico():  # de tela, que flamea
		_fijo(null, en, 1.0)
		_fijos[-1].add_child(load("res://scripts/utileria.gd").bandera(bando, 1.12, .52))
		return _fijos[-1]
	_fijo(Figuras.bandera(bando), en, 1.0)
	return _fijos[-1]


static func angulo(mira: int) -> float:
	var d: Vector2i = Reglas.DIR[mira]
	return atan2(d.x, d.y)


func _process(delta: float) -> void:
	if marchando or _formando > 0:
		apoyar()
	_formando = maxf(0, _formando - delta)
	if _asta:
		_viento += delta
		_asta.rotation.y = .3 * sin(_viento * 2.1 + bando)
	if tipo == "G" and _fijos:
		_fijos[0].rotation.y = .18 * sin(Time.get_ticks_msec() * .0021 + bando)
	_t += delta
	_pintar(delta)
	if montados and marchando:
		_polvo -= delta
		if _polvo <= 0:
			_polvo = .09
			levanta_polvo.emit(to_global(Vector3(randf_range(-.3, .3), .05, -.45)))
	if _recarga > 0:
		_recarga -= delta
		if _recarga <= 0 and _anim == "recarga":
			pose("quieto")


## Pone a cada figura en el cuadro que le toca.
func _pintar(delta := 0.0) -> void:
	var a: Dictionary = ANIM.get(_anim, {})
	for i in figuras.size():
		var m := figuras[i]
		var d: float = m.get_meta("d")
		if formacion == "linea" and _anim == "dispara":
			d = clampf(.5 - m.position.x, 0, 1)
		elif formacion == "columna" and _anim == "marcha":
			d = 0.0  # todos con el mismo pie
		var que := _anim
		var k := 0.0
		if a.has("una_vez"):
			k = (_t - d * _esparce) / a.vel
			if k < 0:
				que = "apunta" if _anim == "dispara" else "quieto"
			elif _anim == "dispara" and tipo != "A" and not m.has_meta("tiro"):
				m.set_meta("tiro", true)
				var alto := .7 if formacion == "linea" and m.get_meta("rodilla", false) else .9
				_fogonazo(m, Vector3(-.03, alto, .95), .16)
				tira.emit(m.to_global(Vector3(-.03, alto, 1.05)), m.global_basis.z.normalized())
			k = clampf(k, 0, .999)
		elif a:
			k = fposmod(_t * a.vel + d * a.suelto, 1)
		if tipo == "A" and que == "recarga":
			que = "quieto"
		if formacion:
			que = _segun_formacion(m, que)
		if _alza >= 0 and i == 0:
			que = "alza"
			k = clampf((_t - _alza) / ANIM.alza.vel, 0, .999)
		if m.get_meta("corre", false):
			que = "carga"
			k = fposmod(_t * ANIM.carga.vel + d, 1)
		_posar(m, que, k, delta)
	if _tambor and _tambor.visible:
		if _anim in ["huida", "festejo"]:
			_posar(_tambor, _anim, fposmod(_t * ANIM[_anim].vel, 1), delta)
		else:
			var anda: bool = _anim in ["marcha", "carga"] or _tambor.get_meta("corre", false)
			_posar(_tambor, "marcha" if anda else "redobla", fposmod(_t * ANIM.marcha.vel * (1.0 if anda else .5), 1), delta)


## Cada uno pasa de a poco de su pose anterior a la nueva. El tiro sale de golpe.
func _posar(m: MeshInstance3D, que: String, k: float, delta: float) -> void:
	var llega: float = m.get_meta("llega", 1.0) + delta / PASA
	if que != m.get_meta("que", "quieto"):
		m.set_meta("que", que)
		llega = 1.0 if que in ["dispara", "rodilla_tira"] else 0.0
	llega = minf(1, llega)
	m.set_meta("llega", llega)
	Figuras.posar(m, que, k, llega)


## Cada figura pisa el terreno donde está parada.
func apoyar() -> void:
	var b := Basis(Vector3.UP, rotation.y)
	for m in figuras + _fijos + [_flecha] + ([_tambor] if _tambor else []):
		var g := position + b * Vector3(m.position.x, 0, m.position.z)
		m.position.y = Escenario.piso(g.x, g.z) - position.y + (.045 if m == _flecha else 0.0)
		if m in _fijos and tipo == "A" or montados and m != _flecha and not m in _fijos:
			# El caballo y el cañón se inclinan con el terreno
			var ade := (b * Basis(Vector3.UP, m.rotation.y)).z * .24
			m.rotation.x = -atan2(Escenario.piso(g.x + ade.x, g.z + ade.z) - Escenario.piso(g.x - ade.x, g.z - ade.z), .48)
		if m.has_meta("cuerpo"):
			# Se dibuja al lado del tronco o la piedra, no adentro
			var q := Escenario.esquivar(g.x, g.z)
			var d := Vector3(q.x - g.x, 0, q.y - g.z)
			if d.length_squared() > 1e-6:
				d.y = Escenario.piso(q.x, q.y) - Escenario.piso(g.x, g.z)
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
		var c := _fijos[0]
		var z := c.position.z
		_fogonazo(c, Vector3(0, .42, .5), .5)
		var t := c.create_tween()
		t.tween_property(c, "position:z", z - .2, .07).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "position:z", z, .7).set_trans(Tween.TRANS_SINE).set_delay(.15)
		await t.finished
		if _anim == "apunta":
			pose("quieto")
		return
	var corrida := TIRA_LINEA if formacion == "linea" else .4
	pose("dispara", corrida)
	await get_tree().create_timer(corrida + .5, false).timeout
	if _anim == "dispara":
		pose("recarga")
		_recarga = 2.6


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
func encarar(p: Vector3, tiempo := .18) -> void:
	if formacion == "cuadro":
		# El cuadro no gira: contesta la cara que da para ese lado
		_enfrente = atan2(p.x - position.x, p.z - position.z) - rotation.y
		return
	await _girar_a(atan2(p.x - position.x, p.z - position.z), tiempo)


## El general levanta la espada mientras los suyos festejan.
func alzar() -> void:
	_alza = _t


## Corre la bandera al otro lado, para que no tape la espada.
func despejar() -> void:
	_fijos[0].position = Vector3(.3, _fijos[0].position.y, -.12)


## La punta de la espada levantada, en el mundo.
func punta() -> Vector3:
	return figuras[0].to_global(Vector3(-.28, 1.92, .12) if montados else Vector3(-.23, 1.58, .12))


func girar_hacia(angulo_: float, tiempo := .7) -> void:
	await _girar_a(angulo_, tiempo)


func girar(mira: int, tiempo := .18) -> void:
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


func marchar(camino: Array[Vector2i], desde: Vector2i) -> void:
	var a := desde
	if camino:
		pose("marcha")
	for c in camino:
		await _girar_a(atan2(c.x - a.x, c.y - a.y), .1)
		await ir(Escenario.centro(c), .6 if montados else .9)
		a = c
	pose("quieto")


## Caen figuras hasta representar la cantidad de hombres que queda. golpe: tiro, choque o canon.
func quedan(hombres: int, campo: Node3D, golpe := "tiro") -> void:
	mostrados = hombres
	var n := maxi(1, ceili(float(hombres) / inicial * _total))
	while figuras.size() > n:
		# El general es la figura 0 y cae último
		var m: MeshInstance3D = figuras.pop_at(randi_range(1, figuras.size() - 1))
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
	var arriba := Escenario.pendiente(m.position.x, m.position.z) if is_equal_approx(Escenario.piso(m.position.x, m.position.z), Escenario.altura(m.position.x, m.position.z)) else Vector3.UP
	var hasta := Quaternion(Vector3.UP, arriba) * Quaternion(Vector3.UP, giro)
	var t := m.create_tween()
	t.tween_interval(maxf(.01, espera))
	t.tween_method(func(k: float):
		Figuras.posar(m, "muere%d" % cual, k, minf(1, k * tarda / .1))
		m.quaternion = desde.slerp(hasta, smoothstep(0, .6, k)), 0.0, 1.0, tarda)
	t.tween_method(func(k: float): Figuras.correr(m, Vector3.ZERO, k), 0.0, 1.0, 2.0)


func huir(_campo: Node3D) -> void:
	var lejos := position + Vector3(randf_range(-1.5, 1.5), 0, 11 if bando == 0 else -11)
	rotation.y = atan2(lejos.x - position.x, lejos.z - position.z)
	_flecha.visible = false
	if _asta:
		_asta.visible = false
	marchando = true
	pose("huida")
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", Escenario.altura(lejos.x, lejos.z) * Vector3.UP + Vector3(lejos.x, 0, lejos.z), 5.0)
	t.tween_property(self, "scale", Vector3.ONE * .05, .3).set_delay(4.7)
	await t.finished
	queue_free()
