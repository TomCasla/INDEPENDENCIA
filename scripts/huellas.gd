extends Node3D
## Lo que la batalla deja en el suelo: pisadas y surcos en la nieve y el barro, y los fusiles y gorros que tiran los que huyen.
## También el polvo que levanta la infantería al marchar. Mira a los regimientos desde afuera: no los cambia.

const Escenario := preload("res://scripts/escenario.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Opciones := preload("res://scripts/opciones.gd")
const PASO := .17  # cada cuánto apoya un pie, y a caballo
const PASO_CABALLO := .24
## Cuántas marcas y cuántas cosas quedan: pasado el tope, se borran las más viejas.
const TOPE := {"pisada": 2600, "surco": 700, "fusil": 70, "gorro": 70}
const COLOR := {"nieve": Color(.22, .27, .36, .75), "lluvia": Color(.07, .05, .035, .5)}

var fx: Node3D
var _capas := {}  # nombre: [multimalla, la próxima que se pisa]
var _antes := {}  # número de ficha: {quien, polvo, canon}
var _huyen := []  # [regimiento, cuánto falta para que tiren algo, cuántas cosas]


func _init(efectos: Node3D) -> void:
	fx = efectos


func _ready() -> void:
	if COLOR.has(Escenario.clima):
		var forma := PlaneMesh.new()
		forma.size = Vector2.ONE
		forma.material = _huella()
		_capa("pisada", forma)
		_capa("surco", forma)
	_capa("fusil", _fusil())
	_capa("gorro", _gorro())


func _capa(nombre: String, malla: Mesh) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = TOPE[nombre] / (1 if Opciones.rico or TOPE[nombre] < 100 else 2)
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 20, 60))
	if nombre in ["pisada", "surco"]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_capas[nombre] = [mm, 0]


func limpiar() -> void:
	_antes.clear()
	_huyen.clear()
	for c: Array in _capas.values():
		c[0].visible_instance_count = 0
		c[1] = 0


## Una marca más, al ras del suelo. Devuelve si había dónde.
func _marcar(capa: String, en: Vector3, giro: float, medida: Vector3, alza := .026) -> bool:
	var piso := Escenario.altura(en.x, en.z)
	if not is_equal_approx(Escenario.piso(en.x, en.z), piso):
		return false  # azotea o puente
	var c := Escenario.casilla(en)
	if Reglas.adentro(c) and Reglas.terreno(c) in ["W", "V"]:
		return false
	var b := Basis(Quaternion(Vector3.UP, Escenario.pendiente(en.x, en.z)) * Quaternion(Vector3.UP, giro)).scaled_local(medida)
	var x: Array = _capas[capa]
	var mm: MultiMesh = x[0]
	mm.set_instance_transform(x[1], Transform3D(b, Vector3(en.x, piso + alza, en.z)))
	x[1] += 1
	mm.visible_instance_count = maxi(mm.visible_instance_count, x[1])
	x[1] %= mm.instance_count
	return true


## Se llama en cada cuadro con los regimientos que siguen en pie.
func seguir(regs: Dictionary, delta: float) -> void:
	for id: int in _antes.keys():
		var x: Dictionary = _antes[id]
		if regs.has(id) and is_instance_valid(x.quien) and regs[id] == x.quien:
			continue
		# Ya no está entre los de la batalla: si corre, va dejando cosas; si se unió a otra, no
		if is_instance_valid(x.quien) and not x.quien.is_queued_for_deletion() and x.quien._anim == "huida":
			_huyen.append([x.quien, .15, mini(7, x.quien.figuras.size())])
		_antes.erase(id)
	for id: int in regs:
		var r: Node3D = regs[id]
		if not _antes.has(id):
			_antes[id] = {quien = r, polvo = 0.0, canon = r.position}
		_pisar(r, _antes[id], delta)
	for h: Array in _huyen.duplicate():
		if not is_instance_valid(h[0]) or h[2] <= 0:
			_huyen.erase(h)
			continue
		h[1] -= delta
		if h[1] <= 0:
			h[1] = randf_range(.1, .3)
			h[2] -= 1
			_tirar(h[0])


func _pisar(r: Node3D, x: Dictionary, delta: float) -> void:
	var anda := 0
	var quien: Node3D
	for m: Node3D in r.figuras:
		if m.get_meta("vel", 0.0) < .12:
			continue
		anda += 1
		quien = m
		if not _capas.has("pisada"):
			continue
		var paso := int(m.get_meta("pasos", 0.0) / (PASO_CABALLO if r.montados else PASO))
		if paso == m.get_meta("pisada", paso):
			m.set_meta("pisada", paso)
			continue
		m.set_meta("pisada", paso)
		var g := m.global_rotation.y
		var lado := Vector3(cos(g), 0, -sin(g)) * (.027 if paso % 2 else -.027) * (1.4 if r.montados else 1.0)
		_marcar("pisada", m.global_position + lado, g, Vector3(.062, 1, .115) if not r.montados else Vector3(.08, 1, .095))
	# Los surcos de las ruedas del cañón
	if r._canon and _capas.has("surco") and r.position.distance_to(x.canon) > .1:
		if r.position.distance_to(x.canon) < 1:
			var d: Vector3 = r.position - x.canon
			var g := atan2(d.x, d.z)
			for s: float in [-1.0, 1.0]:
				_marcar("surco", r.position + Vector3(cos(g), 0, -sin(g)) * .19 * s, g, Vector3(.045, 1, .14))
		x.canon = r.position
	# El polvo de los de a pie; el de los caballos ya lo avisa el regimiento
	if anda >= 3 and not r.montados and Escenario.clima != "lluvia":
		x.polvo -= delta
		if x.polvo <= 0:
			x.polvo = .2
			fx.nube(quien.global_position + Vector3(randf_range(-.12, .12), .05, randf_range(-.12, .12)), 2, fx.polvo, .26, 1.5, Vector3(0, .25, 0), 70, .2)


## Uno de los que huyen larga el fusil o pierde el gorro.
func _tirar(r: Node3D) -> void:
	if r.figuras.is_empty():
		return
	var en: Vector3 = r.figuras.pick_random().global_position + Vector3(randf_range(-.12, .12), 0, randf_range(-.12, .12))
	if r.tipo in ["I", "F"] and randf() < .6:
		_marcar("fusil", en, randf() * TAU, Vector3.ONE, .012)
	else:
		_marcar("gorro", en, randf() * TAU, Vector3.ONE, .03)


func _huella() -> StandardMaterial3D:
	var g := GradientTexture2D.new()
	g.width = 32; g.height = 32
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(.5, .5)
	g.fill_to = Vector2(.5, 0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	g.gradient.add_point(.6, Color(1, 1, 1, .85))
	var m := StandardMaterial3D.new()
	m.albedo_texture = g
	m.albedo_color = COLOR[Escenario.clima]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = .5 if Escenario.clima == "lluvia" else 1.0
	return m


## Mallas simples: se ven chicas y en el suelo. Las medidas son las de los soldados en el campo.
func _fusil() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var madera := Color("4a2f1b")
	var acero := Color("8d9197")
	for p: Array in [[Vector3(0, 0, -.16), Vector3(.012, .03, .1), madera], [Vector3(0, .004, -.02), Vector3(.012, .016, .2), madera],
			[Vector3(0, .006, .13), Vector3(.01, .012, .14), madera], [Vector3(0, .016, .06), Vector3(.008, .008, .3), acero], [Vector3(.008, .014, .27), Vector3(.005, .005, .12), acero]]:
		_caja(st, p[0], p[1], p[2])
	return _cerrar(st)


func _gorro() -> ArrayMesh:
	# Un morrión caído de costado
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pano := Color("17171b")
	var n := 10
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := Vector3(cos(a), sin(a), 0)
		var pb := Vector3(cos(b), sin(b), 0)
		var z := Vector3(0, 0, .034)
		var q := [pa * .033 - z, pb * .033 - z, pb * .04 + z, pa * .04 + z]
		for v: Array in [[q[0], pa], [q[2], pb], [q[1], pb], [q[0], pa], [q[3], pa], [q[2], pb], [z, Vector3.BACK], [q[2], Vector3.BACK], [q[3], Vector3.BACK]]:
			st.set_color(pano)
			st.set_normal(v[1])
			st.add_vertex(v[0])
	_caja(st, Vector3(0, .036, .008), Vector3(.024, .004, .026), Color("b08d3c"))
	return _cerrar(st)


func _caja(st: SurfaceTool, en: Vector3, lados: Vector3, c: Color) -> void:
	for e in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[e] = s
			var u := Vector3.ZERO
			u[(e + 1) % 3] = 1
			var v := n.cross(u)
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				st.set_color(c)
				st.set_normal(n)
				st.add_vertex(en + (n + u * k.x + v * k.y) * lados / 2)


func _cerrar(st: SurfaceTool) -> ArrayMesh:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = .8
	st.set_material(m)
	return st.commit()
