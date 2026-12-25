extends Node3D
## Lo que se ve de una ficha: sus hombres en 3D. No decide nada, solo muestra.

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Escenario := preload("res://scripts/escenario.gd")
const ESCALA := 0.5
const POR_FIGURA := {"I": 2.0, "F": 2.0, "C": 4.0, "A": 3.0, "G": 3.0}

static var _apagado: StandardMaterial3D

var tipo := ""
var bando := 0
var inicial := 0
var mostrados := 0
var marchando := false
var figuras: Array[MeshInstance3D] = []
var _flecha: MeshInstance3D
var _fijos: Array[MeshInstance3D] = []
var _t := 0.0


func armar(f: Reglas.Ficha) -> void:
	tipo = f.tipo; bando = f.bando; inicial = f.inicial; mostrados = f.hombres
	position = Escenario.centro(f.pos)
	rotation.y = angulo(f.mira)
	var lugares: Array[Vector2] = []
	match tipo:
		"C": lugares = [Vector2(0, .24), Vector2(-.3, .18), Vector2(.3, .2), Vector2(-.16, -.27), Vector2(.17, -.25)]
		"A":
			lugares = [Vector2(-.33, .08), Vector2(.33, .04), Vector2(-.27, -.32), Vector2(.28, -.34)]
			_fijo(Figuras.canon(), Vector2(0, .06), .95)
		"G":
			lugares = [Vector2(.02, .3)]
			for i in 7:
				lugares.append(Vector2((i % 4 - 1.5) * .22, -.02 - (i / 4) * .24))
			_bandera()
		_:
			var filas := 3
			var por_fila := 5 if tipo == "I" else 4
			for i in ceili(inicial / POR_FIGURA[tipo]):
				lugares.append(Vector2((i % por_fila - (por_fila - 1) / 2.0) * .18, .24 - (i / por_fila) * .24))
			assert(lugares.size() <= filas * por_fila)
	for i in lugares.size():
		var m := MeshInstance3D.new()
		m.mesh = _malla(i, "marcha")
		m.scale = Vector3.ONE * (ESCALA * (1.2 if tipo == "G" and i == 0 else 1.0))
		m.position = Vector3(lugares[i].x + randf_range(-.015, .015), 0, lugares[i].y + randf_range(-.015, .015))
		m.rotation.y = randf_range(-.06, .06)
		add_child(m)
		figuras.append(m)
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


func _malla(i: int, pose: String) -> ArrayMesh:
	match tipo:
		"C": return Figuras.montado(bando, (i + bando * 2) % 4)
		"A": return Figuras.soldado("I", bando, "nada")
		"G": return Figuras.soldado("J" if i == 0 else "I", bando, "nada" if i == 0 else pose)
	return Figuras.soldado(tipo, bando, pose)


func _fijo(malla: Mesh, en: Vector2, esc: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = Vector3(en.x, 0, en.y)
	m.scale = Vector3.ONE * esc
	add_child(m)
	_fijos.append(m)


func _bandera() -> void:
	var p := Figuras.Pieza.new()
	p.palo(Vector3.ZERO, Vector3(0, 1.05, 0), .012, .01, Figuras.MADERA, 5)
	var franjas := [Color("7db4dc"), Color("f4f1e6"), Color("7db4dc")] if bando == 0 else [Color("f1ead6")]
	for i in franjas.size():
		var h := .3 / franjas.size()
		p.caja(.44, h, .008, franjas[i], Vector3(.23, 1.0 - h * (i + .5), 0))
	if bando == 1:
		# Cruz de Borgoña
		for s in [-1, 1]:
			p.caja(.5, .035, .014, Color("b0241f"), Vector3(.23, .85, 0), Vector3(0, 0, s * .58))
	_fijo(p.malla(), Vector2(-.36, .28), 1.0)
	_fijos[-1].material_override = Figuras.material()


static func angulo(mira: int) -> float:
	var d: Vector2i = Reglas.DIR[mira]
	return atan2(d.x, d.y)


func _process(delta: float) -> void:
	if marchando:
		_t += delta
		apoyar()


## Cada figura pisa el terreno donde está parada.
func apoyar() -> void:
	var b := Basis(Vector3.UP, rotation.y)
	for i in figuras.size():
		var m := figuras[i]
		var g := position + b * Vector3(m.position.x, 0, m.position.z)
		m.position.y = Escenario.altura(g.x, g.z) - position.y
		if marchando:
			m.position.y += absf(sin(_t * 11 + i * .8)) * (.05 if tipo == "C" else .025)
	for m in _fijos + [_flecha]:
		var g := position + b * Vector3(m.position.x, 0, m.position.z)
		m.position.y = Escenario.altura(g.x, g.z) - position.y + (.045 if m == _flecha else 0.0)


func pose(nombre: String) -> void:
	for i in figuras.size():
		figuras[i].mesh = _malla(i, nombre)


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
	for c in camino:
		await _girar_a(atan2(c.x - a.x, c.y - a.y), .1)
		await ir(Escenario.centro(c), .24 if tipo == "C" else .32)
		a = c


## Caen figuras hasta representar la cantidad de hombres que queda.
func quedan(hombres: int, campo: Node3D) -> void:
	mostrados = hombres
	var total := {"I": 15, "F": 12, "C": 5, "A": 4, "G": 8}[tipo] as int
	var n := maxi(1, ceili(float(hombres) / inicial * total))
	while figuras.size() > n:
		# El general es la figura 0 y cae último
		var m: MeshInstance3D = figuras.pop_at(randi_range(1, figuras.size() - 1))
		m.reparent(campo)
		var t := m.create_tween().set_parallel()
		# Quedan tendidos de costado y apagados, para que no parezcan tropa en pie
		m.material_override = _caido()
		m.rotation.y = randf_range(-.5, .5)
		t.tween_property(m, "rotation:z", (PI / 2) * [-1, 1].pick_random(), randf_range(.35, .6)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_property(m, "position:y", m.position.y + .05, .5)
		if tipo == "C":
			t.chain().tween_property(m, "scale", Vector3.ONE * .01, .6).set_delay(1.2)
			t.chain().tween_callback(m.queue_free)


static func _caido() -> StandardMaterial3D:
	if not _apagado:
		_apagado = Figuras.material().duplicate()
		_apagado.albedo_color = Color(.5, .48, .45)
	return _apagado


func huir(_campo: Node3D) -> void:
	var lejos := position + Vector3(0, 0, 5 if bando == 0 else -5)
	rotation.y = 0.0 if bando == 0 else PI
	_flecha.visible = false
	marchando = true
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", Escenario.altura(lejos.x, lejos.z) * Vector3.UP + Vector3(lejos.x, 0, lejos.z), 1.3)
	t.tween_property(self, "scale", Vector3.ONE * .05, .5).set_delay(.8)
	await t.finished
	queue_free()
