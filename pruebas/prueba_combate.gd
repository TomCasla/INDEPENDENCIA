extends SceneTree
## Lo que se ve de la tropa en combate: atraso al andar, duelos de a pares, tiros recibidos, caídos sin pisar y detalle.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_combate.gd
const Escenario := preload("res://scripts/escenario.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")
const Poses := preload("res://scripts/poses.gd")
var b
var fallas := 0


func _init() -> void:
	seed(5)
	b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child(b)
	for k in 5: await process_frame
	b._ubicar("normal")
	b.ui.cerrar_cartel()
	b.fase = "prueba"
	while b._por_armar: await process_frame
	var u := {}
	for f in b.est.fichas:
		if not u.has(f.tipo + str(f.bando)): u[f.tipo + str(f.bando)] = f
	for f in b.est.fichas:
		if not f in u.values():
			b.regs[f.id].position.y = -50  # lejos de la prueba
	_posturas()
	await _anda(u.I0)
	await _tiro(u.I0)
	await _choque(u.I0, u.I1)
	await _choque(u.C0, u.C1 if u.has("C1") else u.F1)
	await _detalle()
	print("Combate: todo bien" if not fallas else "Combate: %d fallas" % fallas)
	quit(mini(1, fallas))


func ver(bien: bool, que: String) -> void:
	if not bien:
		fallas += 1
	print("  ", "bien  " if bien else "FALLA ", que)


func poner(f, c: Vector2i, mira: int):
	f.pos = c; f.mira = mira
	var r = b.regs[f.id]
	r.position = Escenario.centro(c)
	r.rotation.y = r.angulo(mira)
	return r


func _posturas() -> void:
	for x: Array in [["J", "quieto"], ["J", "carga"], ["J", "pelea"], ["C", "carga"], ["C", "pelea"]]:
		var mal := 0
		for i in 12:
			var h := Poses._esqueleto(Poses.armar(x[0], x[1], i / 12.0), x[0] == "C")[Poses.ARMA].basis
			# Con la hoja echada hacia adelante, el filo no puede quedar para arriba
			mal += int(h.y.z > .5 and h.z.y > .05)
		ver(mal == 0, "filo de %s en %s" % x)
	var f: Basis = Poses._esqueleto(Poses.armar("I", "festejo", 0), false)[Poses.ARMA].basis
	ver(f.z.z < -.9, "fusil del festejo con el caño hacia él")
	var m := MeshInstance3D.new()
	Cuerpos.vestir(m, "I", 0)
	var a := m.mesh.surface_get_arrays(0)
	var suma := 0.0
	var n := 0
	for i in a[0].size():
		if roundi(a[Mesh.ARRAY_CUSTOM0][i * 4]) == Poses.PIE_I:
			suma += a[0][i].x
			n += 1
	ver(absf(suma / n - .06) < .012, "pie modelado a %.3f de la mitad" % (suma / n))
	m.free()


func _anda(f) -> void:
	var r = poner(f, Vector2i(3, 9), 1)
	for i in 30: await process_frame
	var quietos: Array = r.figuras.map(func(m): return r._lugar(m))
	var camino: Array[Vector2i] = [Vector2i(4, 9), Vector2i(5, 9)]
	r.marchar(camino, f.pos)
	var peor := 0.0
	for i in 60:
		await process_frame
		for m in r.figuras:
			peor = maxf(peor, m.get_meta("atraso", Vector2.ZERO).length())
	ver(peor > .05 and peor < .31, "atraso al arrancar: %.2f" % peor)
	for i in 150: await process_frame
	var corrido := 0.0
	for i in r.figuras.size():
		corrido = maxf(corrido, Vector2(r.figuras[i].position.x, r.figuras[i].position.z).distance_to(quietos[i]))
	ver(corrido < .02, "vuelven a su puesto: %.3f" % corrido)
	f.pos = Vector2i(5, 9)


func _tiro(f) -> void:
	var r = b.regs[f.id]
	r.quedan(f.hombres - 6, b.campo, "tiro")
	var cuantos: int = r.figuras.filter(func(m): return m.has_meta("recibe")).size()
	ver(cuantos > 0, "acusan la descarga: %d de %d" % [cuantos, r.figuras.size()])
	for i in 150: await process_frame
	ver(r.figuras.all(func(m): return not m.has_meta("recibe")), "se les pasa")
	f.hombres -= 6


func _choque(a, c) -> void:
	var ra = poner(a, Vector2i(5, 6), 0)
	var rc = poner(c, Vector2i(5, 5), 2)
	b._atacar(a, c, true)
	var pares := 0
	var torcidos := 0
	for i in 400:
		await process_frame
		if i == 62:
			for m in ra.figuras:
				var o = ra._rival(m)
				if o:
					pares += 1
					var d: Vector3 = (o.global_position - m.global_position) * Vector3(1, 0, 1)
					torcidos += int(m.global_basis.z.normalized().dot(d.normalized()) < .8)
	ver(pares >= 2 and torcidos == 0, "%s contra %s: %d pares, %d sin mirarse" % [a.tipo, c.tipo, pares, torcidos])
	for r in [ra, rc]:
		if not is_instance_valid(r) or not r in b.regs.values():
			continue
		var caidos := []
		for m in get_nodes_in_group("caidos"):
			caidos.append_array(m.get_meta("tendido"))
		var antes := 0.0
		var ahora := 0.0
		for m in r.figuras:
			antes += r._pisa(r._en_campo(m.get_meta("casa")), caidos)
			ahora += r._pisa(r._en_campo(r._lugar(m)), caidos)
		ver(ahora < antes * .5 or ahora < .02, "%s: encima de los caídos, %.2f en su puesto y %.2f corridos" % [r.tipo, antes, ahora])
		ver(not r._duelo and r.figuras.all(func(m): return not m.has_meta("rival")), "%s: terminó el duelo" % r.tipo)


func _detalle() -> void:
	for d: float in [8.0, 14.0]:
		b.distancia = d
		for i in 30: await process_frame
		var l := get_nodes_in_group("cuerpos")
		var finos: int = l.filter(func(m): return m.get_meta("fino")).size()
		ver(finos < l.size() if d < 9 else finos == 0, "a %.0f de distancia, %d de %d con el modelo completo" % [d, finos, l.size()])
