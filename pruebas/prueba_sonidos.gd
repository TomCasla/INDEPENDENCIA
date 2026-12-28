extends SceneTree
## Los sonidos: que todos carguen, que los que duran un rato se vayan solos y que la música vuelva a su volumen.
## godot --headless --path . --script res://pruebas/prueba_sonidos.gd
const Sonidos := preload("res://scripts/sonidos.gd")
var mal := 0


func ok(si: bool, que: String) -> void:
	print("ok  " if si else "MAL ", que)
	mal += int(not si)


func _init() -> void:
	await process_frame
	var son := Sonidos.new()
	son.lista = "batalla"
	root.add_child(son)
	await process_frame
	for cual: String in Sonidos.EFECTOS:
		ok(Sonidos.EFECTOS[cual].all(func(x: AudioStream): return x and x.get_length() > .05), cual)
	var antes := son.get_child_count()
	son.tocar_rato("galope", .9, -7)
	son.tocar_rato("marcha", .5)
	ok(son.get_child_count() == antes + 2, "suenan los dos")
	await create_timer(.45).timeout
	ok(absf(son.get_child(antes).volume_db + 7) < 1, "el galope llega a su volumen")
	await create_timer(.8).timeout
	ok(son.get_child_count() == antes, "y se van solos")
	for i in 8:
		son.tocar("canon")
	son.tocar_uno("victoria")
	ok(son._voces.any(func(v: AudioStreamPlayer): return v.stream == Sonidos.EFECTOS.victoria[0]), "el toque final suena aunque estén ocupadas todas las voces")
	son.callar(true)
	await create_timer(1.0).timeout
	ok(son._musica.volume_db < -59, "al callar la música, el toque no la sube")
	son.callar(false)
	await create_timer(1.0).timeout
	ok(absf(son._musica.volume_db) < .1, "y vuelve")
	son.queue_free()
	await _batalla()
	print("fallas: ", mal)
	quit(mal)


## En la batalla: la tropa que marcha y la casa que se cae se oyen, y no queda nada sonando.
func _batalla() -> void:
	var b = load("res://escenas/batalla.tscn").instantiate()
	root.add_child(b)
	for k in 5: await process_frame
	b._ubicar("normal")
	b.ui.cerrar_cartel()
	b.fase = "prueba"
	while b._por_armar: await process_frame
	var hijos: int = b.son.get_child_count()
	for f in b.est.fichas:
		if f.bando == 0 and f.tipo in ["I", "C"]:
			var camino: Array[Vector2i] = [f.pos + Vector2i(0, -1)]
			b._marchar(f, camino, f.pos)
			ok(b.son.get_child_count() > hijos, "se oye marchar: " + f.tipo)
			await create_timer(2.0).timeout
	ok(b.son.get_child_count() == hijos, "y después se callan")
	for que in ["barricada", "casa"]:
		b._derrumbe(Vector2i(4, 4), que)
	var suenan: Array = b.son._voces.filter(func(v: AudioStreamPlayer): return v.playing).map(func(v: AudioStreamPlayer): return v.stream)
	ok(b.son.EFECTOS.barricada[0] in suenan and b.son.EFECTOS.derrumbe[0] in suenan, "se oyen los derrumbes")
