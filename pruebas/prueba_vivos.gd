extends SceneTree
## Prueba lo que se puede usar en el campo (pasto, tropilla, piedras y puente) y los dones de los sargentos y las banderas.
## godot --headless --path . --script res://pruebas/prueba_vivos.gd
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func _init() -> void:
	var hay := {}
	var usa := {}
	var t0 := Time.get_ticks_msec()
	for vuelta in 60:
		var m: String = ["chico", "mediano", "grande", "enorme"][vuelta % 4]
		var l := Reglas.campos(["lomas", "quebrada", "monte", "llano"][vuelta / 4 % 4], m)
		var c: Dictionary = l[vuelta % l.size()].duplicate()
		c.merge({espejo = vuelta % 2 == 0, vivos = vuelta * 77 + 5, clima = "sol"})
		Reglas.usar_campo(c)
		var est := Reglas.new()
		var ej := ["G", "I", "F", "C", "A"].map(func(t): return {tipo = t, hombres = 20 if t != "A" else 10, cat = 1})
		est.armar({campo = c, cansados = false, propias = ej, rivales = ej.duplicate(true)})
		for v in est.vivos:
			hay[v.clase] = hay.get(v.clase, 0) + 1
			ok(v.de.all(func(x): return Reglas.adentro(x)) and v.va.all(func(x): return Reglas.adentro(x)), "adentro del campo")
			ok(not est.fichas.any(func(f): return f.pos in v.de), "%s con tropa encima" % v.clase)
		if vuelta < 16:
			var q := RandomNumberGenerator.new()
			q.seed = vuelta
			for turno in 16:
				if est.ganador() >= 0: break
				est.empezar_turno(turno % 2)
				if est.ganador() >= 0: break
				var antes: Array = est.vivos.map(func(v): return v.estado)
				var d := Rival.pensar(est, turno % 2, "facil", "equilibrado", q)
				Rival.jugar_fichas(est, turno % 2, d.plan, q, q)
				for i in antes.size():
					if est.vivos[i].estado != antes[i]:
						usa[est.vivos[i].clase] = usa.get(est.vivos[i].clase, 0) + 1
	print("Aparecen: ", hay, "  los usa la computadora en 16 peleas: ", usa, "  ", Time.get_ticks_msec() - t0, " ms")
	ok(hay.size() == 4, "salen los cuatro")
	# El puente, paso a paso
	Reglas.usar_campo({escenario = "puente", terreno = "llano", espejo = false})
	var est := Reglas.new()
	est.vivos = [{clase = "puente", de = [Vector2i(6, 6), Vector2i(7, 6)], va = [Vector2i(6, 6), Vector2i(7, 6)], por = -1, estado = "listo"}]
	var a := est.agregar("I", 0, Vector2i(6, 7), 30)
	var b := est.agregar("I", 1, Vector2i(6, 6), 30)
	est.agregar("I", 1, Vector2i(6, 1), 30)
	est.medio_turno = 1
	ok(est.puede_usar(a, est.vivos[0], a.pos, 0), "se puede cortar")
	est.usar(a, est.vivos[0])
	est.empezar_turno(1)
	ok(b.hombres == 30 and Reglas.terreno(b.pos) == "U", "avisa un turno antes")
	est.empezar_turno(0)
	ok(b.hombres == 18 and Reglas.terreno(Vector2i(6, 6)) == "W" and Reglas.terreno(b.pos) != "W" and est.sucesos.size() == 1, "cae el puente: %d en %s" % [b.hombres, b.pos])
	# Dones
	Reglas.usar_valle()
	est = Reglas.new()
	a = est.agregar("F", 0, Vector2i(3, 5), 20)
	b = est.agregar("I", 1, Vector2i(5, 5), 20)
	var sin := est.bajas(a, b, false).x
	a.dones = ["tirador", "bandera_golpe"]
	ok(est.bajas(a, b, false).x > sin, "el tirador pega más")
	b.dones = ["contra_F"]
	ok(est.puntos(a, b, false).defensa.any(func(x): return x[0] == "Te conoce"), "el que te conoce se cubre")
	print("Vivos: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	quit(fallas)
