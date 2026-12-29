extends SceneTree
## En Difícil, una pelea con algo del campo a medio usar se cierra y se retoma igual.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_reanudar.gd
const C := preload("res://scripts/campania.gd")
var mal := 0


func ok(b: bool, t: String) -> void:
	if not b:
		mal += 1
		print("FALLA: ", t)


func batalla(quiere: String) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await process_frame
		if current_scene and "fase" in current_scene and current_scene.fase == quiere: break
	return current_scene


func _init() -> void:
	load("res://scripts/opciones.gd").valores.escenas = false
	C.ARCHIVO = "user://reanudar.sav"
	C.nueva("dificil", "Paz"); C.novedad = {}
	var e := C.e
	for x in ["I", "F", "C"]:
		e.ejercito.append({tipo = x, hombres = 40, cat = 1, exp = 3.0})
	C.Leales.repartir(e)
	e.lugar = "humahuaca"
	C.viaje = {desde = "humahuaca", hasta = "humahuaca", dias = 2, terreno = "lomas", evento = {clase = "ejercito", k = 1.0, hombres = 150, jefe = "Olañeta"}}
	C.guardar()
	C.preparar_pelea()
	C.pelea.campo = {terreno = "lomas", escenario = "lomadas", espejo = false, hora = "tarde", clima = "sol", vivos = 3}
	await process_frame
	change_scene_to_file("res://escenas/batalla.tscn")
	var b := await batalla("ubicar")
	ok(b.est.vivos.size() > 0, "hay algo en el campo")
	b._empezar_batalla()
	b = await batalla("jugador")
	b.est.vivos[0].estado = "viene"
	b.est.vivos[0].por = 1
	b.est.fichas[1].hombres = 17
	var vivos: Array = b.est.vivos.duplicate(true)
	var dones: Array = b.est.fichas.map(func(f): return [f.tipo, f.dones, f.sargento, f.cintas, f.hombres])
	b._guardar()
	C.e = {}; C.pelea = {}
	ok(C.cargar(), "abre")
	change_scene_to_file("res://escenas/campania.tscn")
	for i in 3: await process_frame
	b = await batalla("jugador")
	ok(b.scene_file_path.ends_with("batalla.tscn"), "vuelve a la batalla")
	if "est" in b:
		ok(b.est.vivos == vivos, "lo del campo queda igual: %s / %s" % [b.est.vivos, vivos])
		ok(b.est.fichas.map(func(f): return [f.tipo, f.dones, f.sargento, f.cintas, f.hombres]) == dones, "la tropa queda igual")
	print("Reanudar: ", "todo bien" if mal == 0 else "%d fallas" % mal)
	quit(mal)
