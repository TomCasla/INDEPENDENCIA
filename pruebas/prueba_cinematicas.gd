extends SceneTree
## Pasa todas las cinemáticas, las saltea y revisa cuándo aparecen en la campaña.
## godot --headless --path . --script res://pruebas/prueba_cinematicas.gd

const Campania := preload("res://scripts/campania.gd")
const Cinematica := preload("res://scripts/cinematica.gd")
const Charlas := preload("res://scripts/charlas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Momentos := preload("res://scripts/momentos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Filmar := preload("res://pruebas/filmar_escena.gd")
const Mapa := preload("res://scripts/mapa.gd")

var fallas := 0


func _init() -> void:
	Campania.ARCHIVO = "user://prueba-cinematicas.sav"
	Opciones.valores.escenas = true
	var n := Node.new()
	root.add_child.call_deferred(n)
	await process_frame
	var son := Sonidos.new()
	n.add_child(son)
	Campania.nueva("normal")
	Campania.e.grado = 1

	# Todas, enteras, contestando los diálogos
	Cinematica.prisa = 12
	for cual: String in Filmar.ESCENAS:
		var fin := [false]
		_ver(n, Filmar.datos(cual), son, fin)
		var t := Time.get_ticks_msec()
		var hablo := false
		while not fin[0] and Time.get_ticks_msec() - t < 60000:
			await process_frame
			var c := _escena(n)
			if c and c.conversa and c._caja and c._caja.visible:
				hablo = true
				c._toque.emit(c._respuestas.get_child_count() - 1 if c._respuestas.visible else -1)
		_ver_que(fin[0], "%s termina" % cual)
		_ver_que(hablo == (cual.begins_with("camino") or cual.begins_with("presentarse") or cual.begins_with("informe") or cual in ["jefe-rinde", "cierre"]), "%s: diálogo %s" % [cual, hablo])
		await process_frame
		_ver_que(_escena(n) == null and not root.disable_3d, "%s deja todo como estaba" % cual)
	# Y salteadas, con Esc y con un clic
	Cinematica.prisa = 1
	for cual: String in ["ascenso", "tomada", "presentarse", "cierre"]:
		var fin := [false]
		_ver(n, Filmar.datos(cual), son, fin)
		while _escena(n) == null or _escena(n)._t < .6:
			await process_frame
		if cual == "tomada":
			var clic := InputEventMouseButton.new()
			clic.button_index = MOUSE_BUTTON_LEFT
			clic.pressed = true
			root.push_input(clic)
		else:
			_tecla(KEY_ESCAPE)
		var t := Time.get_ticks_msec()
		while not fin[0] and Time.get_ticks_msec() - t < 4000:
			await process_frame
		_ver_que(fin[0], "%s se saltea" % cual)
	Opciones.valores.escenas = false
	var fin := [false]
	_ver(n, Filmar.datos("ascenso"), son, fin)
	_ver_que(fin[0], "apagadas no se ven")
	Opciones.valores.escenas = true

	# Las charlas
	for x: Dictionary in Charlas.CAMINO:
		_ver_que(x.dice.size() > 0 and x.respuestas.size() in [2, 3] and x.respuestas.all(func(r): return r.size() in [2, 3]), "charla %s" % x.id)
	Campania.nueva("normal")
	var usadas := []
	for i in 40:
		var x := Charlas.en_el_camino(Campania.e, Campania.LUGARES.jujuy, Campania.LUGARES.tilcara)
		if x.is_empty():
			break
		_ver_que(not x.id in usadas and not x.pide.has("con") and not x.pide.has("victorias") and not x.pide.has("sur"), "le toca %s" % x.id)
		usadas.append(x.id)
		Campania.e.charlas = usadas
	_ver_que(usadas.size() >= 4, "hay %d encuentros para empezar" % usadas.size())

	# Al jefe del rey se le gana dos veces: la primera se escapa
	Campania.nueva("normal")
	for vez in [1, 2]:
		Campania.viaje = {desde = "jujuy", hasta = "jujuy", dias = 0, terreno = "quebrada", evento = {clase = "ejercito", k = 1.0, hombres = 200, jefe = "Valdés", descubierta = false}}
		Campania.preparar_pelea()
		var filas: Array = Campania.pelea.propias.map(func(f): return {pie = f.hombres, caidos = 0, huidos = 0})
		Campania.cerrar_pelea("gana", filas)
		_ver_que(Campania.novedad.jefe == "Valdés" and Campania.novedad.veces == vez, "Valdés, vencido %d" % vez)

	# En el mapa: después de la batalla viene la escena, y después el cartel
	var mapa: Mapa = load("res://escenas/campania.tscn").instantiate()
	root.add_child(mapa)
	var c: Cinematica = null
	var t := Time.get_ticks_msec()
	while c == null and Time.get_ticks_msec() - t < 8000:
		await process_frame
		c = _escena(mapa)
	_ver_que(c != null, "el mapa muestra la escena")
	if c:
		_ver_que(mapa.ui._cartel == null, "el cartel espera")
		while c._t < .6:
			await process_frame
		_tecla(KEY_ESCAPE)
		t = Time.get_ticks_msec()
		while mapa.ui._cartel == null and Time.get_ticks_msec() - t < 5000:
			await process_frame
		_ver_que(mapa.ui._cartel != null and _escena(mapa) == null, "y después muestra el cartel")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Campania.archivo(0)))
	print("Cinemáticas: %s" % ("todo bien" if fallas == 0 else "%d fallas" % fallas))
	quit(int(fallas > 0))


func _ver(donde: Node, x: Dictionary, son: Sonidos, fin: Array) -> void:
	await Cinematica.ver(donde, x, son)
	fin[0] = true


func _escena(donde: Node) -> Cinematica:
	for h in donde.get_children():
		if h is Cinematica and not h.is_queued_for_deletion():
			return h
	return null


func _tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	root.push_input(ev)


func _ver_que(si: bool, que: String) -> void:
	if not si:
		fallas += 1
		printerr("MAL: ", que)
	else:
		print("bien: ", que)
