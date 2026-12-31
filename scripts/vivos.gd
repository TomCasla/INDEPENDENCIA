extends Node3D
## Dibuja lo que se puede usar en el campo: el pasto seco, la tropilla, las piedras flojas y el puente. Las reglas están en reglas.gd.

const Reglas := preload("res://scripts/reglas.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Naturaleza := preload("res://scripts/naturaleza.gd")
const Utileria := preload("res://scripts/utileria.gd")
const Rural := preload("res://scripts/rural.gd")
const Efectos := preload("res://scripts/efectos.gd")
const Sonidos := preload("res://scripts/sonidos.gd")

var fx: Efectos
var son: Sonidos
var _grupos: Array[Node3D] = []  # uno por cada cosa, en el orden de est.vivos


func armar(vivos: Array[Dictionary], esc: Escenario) -> void:
	for n in _grupos:
		n.queue_free()
	_grupos.clear()
	var r := RandomNumberGenerator.new()
	for v in vivos:
		r.seed = hash(v.de)
		var g := Node3D.new()
		add_child(g)
		_grupos.append(g)
		if v.estado == "usado":
			if v.clase == "pasto":
				_quemado(g, v)
			continue
		match v.clase:
			"pasto":
				for c: Vector2i in v.de:
					for i in 44:
						var m := MeshInstance3D.new()
						m.mesh = _mata()
						var p := _en(c, r)
						m.position = p
						m.rotation.y = r.randf() * TAU
						m.scale = Vector3(1, r.randf_range(.9, 1.4), 1) * r.randf_range(1.0, 1.5)
						m.add_to_group("vivo_pasto")
						g.add_child(m)
			"tropilla":
				var p := Escenario.centro(v.de[0])
				for i in 5:
					var m := MeshInstance3D.new()
					m.mesh = Rural.caballo(i)
					m.material_override = Rural.pelo()
					var o := Vector2.from_angle(i * TAU / 5 + r.randf()) * (.3 if i else .02)
					m.position = Vector3(p.x + o.x, Escenario.piso(p.x + o.x, p.z + o.y), p.z + o.y)
					m.rotation.y = r.randf() * TAU
					m.scale = Vector3.ONE * Rural.TAM * r.randf_range(.92, 1.04)
					g.add_child(m)
			"piedras":
				var p := Escenario.centro(v.de[0])
				var baja := Escenario.centro(v.va[0]) - p
				for i in 6:
					var m := MeshInstance3D.new()
					m.mesh = Naturaleza.roca(i % 3)
					var o := baja * .34 + Vector3(baja.z, 0, -baja.x) * ((i % 3) - 1) * .27
					var q := p + o
					m.position = Vector3(q.x, Escenario.altura(q.x, q.z) + .1 + .17 * (i / 3), q.z)
					m.rotation = Vector3(r.randf(), r.randf() * TAU, r.randf())
					m.scale = Vector3.ONE * r.randf_range(.24, .33)
					g.add_child(m)
		if v.estado == "viene":
			empieza(vivos.find(v), v)


static func _mata() -> ArrayMesh:
	if not Escenario.Figuras._hechas.has("pasto-seco"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for i in 16:
			var a := r.randf() * TAU
			var b := Vector3(cos(a), 0, sin(a)) * r.randf_range(0, .05)
			var alto := r.randf_range(.16, .3)
			var punta := b * 3.2 + Vector3(0, alto, 0)
			var lado := Vector3(-sin(a), 0, cos(a)) * .008
			var c := Color("a08a45").lerp(Color("d6bd72"), r.randf()).srgb_to_linear()
			for v: Vector3 in [b - lado, b + lado, punta]:
				st.set_color(c * (.55 if v.y == 0 else 1.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		var malla := st.commit()
		malla.surface_set_material(0, m)
		Escenario.Figuras._hechas["pasto-seco"] = malla
	return Escenario.Figuras._hechas["pasto-seco"]


func _en(c: Vector2i, r: RandomNumberGenerator, abre := .48) -> Vector3:
	var p := Escenario.centro(c)
	var x := p.x + r.randf_range(-abre, abre)
	var z := p.z + r.randf_range(-abre, abre)
	return Vector3(x, Escenario.altura(x, z), z)


## Alguien lo puso en marcha: se ve lo que viene.
func empieza(i: int, v: Dictionary) -> void:
	var g := _grupos[i]
	var r := RandomNumberGenerator.new()
	r.seed = hash(v.va)
	match v.clase:
		"pasto":
			for c: Vector2i in v.de:
				for k in 3:
					_llamas(g, _en(c, r, .4), r.randf_range(.75, 1.05))
			_humear(g, v.de)
		"tropilla":
			for m: Node3D in g.get_children():
				var t := m.create_tween().set_loops()
				t.tween_property(m, "position:y", m.position.y + .035, .16 + r.randf() * .05)
				t.tween_property(m, "position:y", m.position.y, .16)
				m.rotation.y = atan2((v.va[0] - v.de[0]).x, (v.va[0] - v.de[0]).y) + r.randf_range(-.4, .4) if v.va else m.rotation.y
		"piedras":
			for m: Node3D in g.get_children():
				var t := m.create_tween().set_loops()
				t.tween_property(m, "rotation:x", m.rotation.x + .09, .3)
				t.tween_property(m, "rotation:x", m.rotation.x, .4)
		"puente":
			for c: Vector2i in v.de:
				_llamas(g, Escenario.centro(c) + Vector3(.3, .02, .25 * (1 if c.x % 2 else -1)), .8)
			_humear(g, v.de)


func _llamas(g: Node3D, p: Vector3, alto: float) -> void:
	for x: Array in [[.62, .78, 0.0], [.42, .5, .37]]:
		var f := Utileria.llama(x[0] * alto, x[1] * alto, x[2] + p.x)
		g.add_child(f)
		f.position = p + Vector3(0, x[1] * alto * .42, 0)


## Humo mientras arda.
func _humear(g: Node3D, donde: Array) -> void:
	var t := g.create_tween().set_loops()
	t.tween_callback(func():
		var c: Vector2i = donde.pick_random()
		fx.nube(Escenario.centro(c) + Vector3(0, .3, 0), 4, Color("8d867c"), .5, 3.0, Vector3(.35, .7, .12), 20, .32))
	t.tween_interval(.55)


## Pasa ahora. Espera hasta que se vio.
func pasa(i: int, v: Dictionary, esc: Escenario) -> void:
	var g := _grupos[i]
	var r := RandomNumberGenerator.new()
	r.seed = hash(v.va)
	match v.clase:
		"pasto":
			son.tocar_rato("fuego", 2.6, 2.0)
			# Corre a favor del viento, de una punta a la otra
			var va: Array = v.va.duplicate()
			va.sort_custom(func(a, b): return a.x < b.x)
			var nuevas: Array[Node] = []
			for c: Vector2i in va:
				for k in 3:
					var antes := g.get_child_count()
					_llamas(g, _en(c, r, .38), r.randf_range(.9, 1.4))
					nuevas.append_array(g.get_children().slice(antes))
				fx.nube(Escenario.centro(c) + Vector3(0, .35, 0), 9, Color("5d564d"), .75, 3.4, Vector3(.6, .9, .2), 25, .5)
				await get_tree().create_timer(.12, false).timeout
			await get_tree().create_timer(1.1, false).timeout
			for n in g.get_children():
				n.queue_free()
			g.queue_free()
			_grupos[i] = Node3D.new()
			add_child(_grupos[i])
			_quemado(_grupos[i], v)
		"tropilla":
			if v.va:
				son.tocar_rato("galope", 2.2, 2.0)
				var de := Escenario.centro(v.de[0])
				var a := Escenario.centro(v.va[-1])
				var d := (a - de).normalized()
				a += d * 4.5
				var tarda := de.distance_to(a) / 4.2
				for m: Node3D in g.get_children():
					var q := MeshInstance3D.new()
					q.mesh = (m as MeshInstance3D).mesh
					q.material_override = Rural.pelo()
					q.transform = m.transform
					q.rotation.y = atan2(d.x, d.z)
					var o := m.position - de
					g.add_child(q)
					m.queue_free()
					var sale := r.randf() * .25
					var t := q.create_tween()
					t.tween_interval(sale)
					t.tween_method(func(k: float):
						var p := de.lerp(a, k) + o
						q.position = Vector3(p.x, Escenario.piso(p.x, p.z) + .09 * absf(sin(k * tarda * 11 + o.x * 9)), p.z)
						q.rotation.x = .12 * sin(k * tarda * 11 + o.x * 9), 0.0, 1.0, tarda)
					t.tween_callback(q.queue_free)
				var polvo := create_tween()
				for k in 9:
					polvo.tween_callback(func(): fx.nube(de.lerp(a, k / 9.0) + Vector3(0, .15, 0), 8, fx.polvo, .5, 2.2, Vector3(0, .45, 0), 70, .4))
					polvo.tween_interval(tarda / 9)
				await get_tree().create_timer(tarda * .75, false).timeout
			else:
				for m in g.get_children():
					m.queue_free()
		"piedras":
			son.tocar("derrumbe")
			var fin := Escenario.centro(v.va[-1])
			var de := Escenario.centro(v.de[0])
			var k := 0
			for m: Node3D in g.get_children():
				var q := MeshInstance3D.new()
				q.mesh = (m as MeshInstance3D).mesh
				q.transform = m.transform
				g.add_child(q)
				m.queue_free()
				var meta := de.lerp(fin, r.randf_range(.45, 1.1)) + Vector3(r.randf_range(-.4, .4), 0, r.randf_range(-.4, .4))
				var desde := q.position
				var giro := Vector3(r.randf_range(9, 16), 0, r.randf_range(-5, 5))
				var t := q.create_tween()
				t.tween_interval(k * .09)
				t.tween_method(func(x: float):
					var p := desde.lerp(meta, x)
					q.position = Vector3(p.x, maxf(Escenario.altura(p.x, p.z), lerpf(desde.y, 0, x * 1.4)) + .06 + .22 * absf(sin(x * 8)) * (1 - x), p.z)
					q.rotation = giro * x, 0.0, 1.0, 1.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				k += 1
			for c: Vector2i in v.va:
				await get_tree().create_timer(.28, false).timeout
				fx.nube(Escenario.centro(c) + Vector3(0, .15, 0), 12, fx.polvo, .55, 2.6, Vector3(0, .5, 0), 75, .5)
				fx.terrones(Escenario.centro(c) + Vector3(0, .1, 0), 10, 1.6)
			await get_tree().create_timer(.4, false).timeout
		"puente":
			son.tocar("derrumbe")
			for c: Vector2i in v.de:
				var p := Escenario.centro(c)
				fx.nube(p + Vector3(0, .3, 0), 16, Color("6b5d4c"), .6, 3.0, Vector3(0, .8, 0), 70, .55)
				fx.terrones(p + Vector3(0, .3, 0), 30, 2.4, Color("5a4632"))
			esc.sin_puente()
			for n in g.get_children():
				n.queue_free()
			await get_tree().create_timer(1.0, false).timeout


## La tierra negra que queda.
func _quemado(g: Node3D, v: Dictionary) -> void:
	for c: Vector2i in v.va:
		var m := MeshInstance3D.new()
		m.mesh = Escenario._tela(c.x - Escenario.medio().x - .2, c.y - Escenario.medio().y - .2, 1.4, 6, .012)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _mancha()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 1.0
		m.material_override = mat
		g.add_child(m)


static var _negro: GradientTexture2D


static func _mancha() -> GradientTexture2D:
	if not _negro:
		_negro = GradientTexture2D.new()
		_negro.fill = GradientTexture2D.FILL_RADIAL
		_negro.fill_from = Vector2(.5, .5)
		_negro.fill_to = Vector2(1.0, .5)
		var g := Gradient.new()
		g.set_color(0, Color(.035, .03, .025, .85))
		g.set_color(1, Color(.05, .04, .03, 0))
		g.add_point(.6, Color(.04, .034, .028, .7))
		_negro.gradient = g
	return _negro
