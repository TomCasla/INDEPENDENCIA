extends RefCounted
## La pantalla de las partidas: una tarjeta por cada una, para cargarla, guardar en ella o eliminarla.
## La usan el menú y el mapa. Los archivos los maneja campania.gd.

const Interfaz := preload("res://scripts/interfaz.gd")
const Campania := preload("res://scripts/campania.gd")
const Adornos := preload("res://scripts/adornos.gd")


## al_cargar se llama con la partida ya cargada; al_eliminar, después de borrar una. en_curso: hay una jugándose, que
## es la automática: esa no se elimina, porque se volvería a guardar sola.
static func cargar(ui: Interfaz, al_cargar: Callable, volver: Callable, en_curso := false, al_eliminar := Callable()) -> void:
	var otra := cargar.bind(ui, al_cargar, volver, en_curso, al_eliminar)
	var h := _fila()
	for n in Campania.PARTIDAS_GUARDADAS + 1:
		var d := Campania.datos(n)
		var botones := []
		if d:
			botones.append(["Seguir" if n == 0 and not en_curso else "Cargar", func():
				if Campania.cargar(n):
					al_cargar.call()])
			if n or not en_curso:
				botones.append(["Eliminar", _eliminar.bind(ui, n, otra, al_eliminar)])
		h.add_child(_tarjeta(ui, n, d, botones))
	_mostrar(ui, "Cargar partida", h, "Se deja la partida actual. Si la querés conservar, guardala antes." if en_curso else "La automática es la última que jugaste: se guarda sola en cada lugar.", volver)


## listo recibe lo que pasó al guardar. volver, si se sale sin guardar.
static func guardar(ui: Interfaz, listo: Callable, volver: Callable) -> void:
	var otra := guardar.bind(ui, listo, volver)
	var h := _fila()
	for n in range(1, Campania.PARTIDAS_GUARDADAS + 1):
		var d := Campania.datos(n)
		var aca := func(): listo.call("Partida %d guardada" % n if Campania.guardar(n) else "No se pudo guardar: revisá el espacio del disco")
		var botones := [["Guardar acá", aca]]
		if d:
			botones = [["Reemplazar", func(): ui.con("despacho").cartel("¿Reemplazar la partida %d?" % n, "[center]Se pierde la que estaba guardada: %s.[/center]" % Campania.resumen(n), [["Reemplazar", aca], ["Volver", otra]], 640)],
				["Eliminar", _eliminar.bind(ui, n, otra, Callable())]]
		h.add_child(_tarjeta(ui, n, d, botones))
	_mostrar(ui, "Guardar partida", h, "Elegí dónde guardarla. Además, la partida se guarda sola en cada lugar.", volver)


static func _eliminar(ui: Interfaz, n: int, otra: Callable, al_eliminar: Callable) -> void:
	var borrar := func():
		Campania.borrar(n)
		if al_eliminar.is_valid():
			al_eliminar.call()
		otra.call()
	ui.con("despacho").cartel("¿Eliminar la partida %s?" % ("automática" if n == 0 else str(n)), "[center]Se borra para siempre: %s.[/center]" % Campania.resumen(n), [["Eliminar", borrar], ["Volver", otra]], 640)


static func _mostrar(ui: Interfaz, titulo: String, tarjetas: Control, nota: String, volver: Callable) -> void:
	var v := ui._columna(28)
	v.add_child(tarjetas)
	var l := Label.new()
	l.text = nota
	v.add_child(l)
	ui.pantalla(titulo, v, volver)


static func _fila() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	return h


## botones: [[texto, acción], ...]; el primero es el principal.
static func _tarjeta(ui: Interfaz, n: int, d: Dictionary, botones: Array) -> Control:
	var p := PanelContainer.new()
	p.name = "Partida%d" % n
	p.custom_minimum_size = Vector2(342, 540)
	p.add_theme_stylebox_override("panel", ui._caja(Color("16100c", .93 if d else .6), 1, 1, Interfaz.DORADO if d and n == 0 else Adornos.FILO))
	var v := ui._columna(0)
	p.add_child(v)
	var foto := TextureRect.new()
	if d:
		foto.texture = Adornos.foto_de_lugar(d.lugar, Campania.LUGARES[d.lugar])
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size.y = 200
	v.add_child(foto)
	var aire := MarginContainer.new()
	aire.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for x: Array in [["left", 22], ["right", 22], ["top", 16], ["bottom", 20]]:
		aire.add_theme_constant_override("margin_" + x[0], x[1])
	v.add_child(aire)
	var t := ui._columna(1)
	aire.add_child(t)
	_linea(t, "Automática" if n == 0 else "Partida %d" % n, 18, Interfaz.APAGADO)
	t.add_child(ui._titulo(Campania.LUGARES[d.lugar].nombre if d else "Vacía", 32))
	if d:
		_linea(t, d.fecha, 20, Interfaz.CLARO)
		_linea(t, "%s · %d hombres" % [d.grado, d.hombres], 20, Interfaz.CLARO)
		if d.nombre:
			_linea(t, d.nombre, 18, Interfaz.APAGADO)
		if d.cerrado:
			_linea(t, "Capítulo 1 cumplido", 18, Interfaz.VERDE)
	var medio := Control.new()
	medio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.add_child(medio)
	for i in botones.size():
		var b := Button.new()
		b.text = botones[i][0]
		b.name = "%s%d" % [b.text.get_slice(" ", 0), n]  # para las pruebas: Cargar1, Eliminar2
		b.pressed.connect(ui.elegir.bind(botones[i][1]))
		ui._animar(b)
		if i == 0:
			b.custom_minimum_size.y = 50
			if b.text == "Seguir" or b.text == "Guardar acá":
				ui._principal(b)
		else:
			ui._llano(b, 20)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.add_theme_color_override("font_color", Interfaz.COLORADO)
		t.add_child(b)
	return p


static func _linea(donde: Control, t: String, tam: int, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.clip_text = true
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	donde.add_child(l)
