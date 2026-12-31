extends CanvasLayer
## El recorrido de la campaña: la cámara del mapa va de batalla en batalla, en orden, y se lee qué pasó. Se saltea con un clic o una tecla.

signal termino

const Campania := preload("res://scripts/campania.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const TOPE := 14
var _sigue := false
var _fin := false


## Las batallas que se cuentan: todas si entran; si no, primero las ciudades y los jefes.
static func paradas(e: Dictionary) -> Array:
	var l: Array = e.hechos.duplicate()
	if l.size() > TOPE:
		var grandes := l.filter(func(x): return not x.titulo.begins_with("Batalla") or "contra" in x.titulo)
		l = grandes.slice(-TOPE) if grandes.size() >= TOPE else grandes + l.filter(func(x): return not x in grandes).slice(0, TOPE - grandes.size())
		l.sort_custom(func(a, b): return a.dia < b.dia)
	return l


## ir: función que lleva la cámara del mapa a un lugar.
func ver(e: Dictionary, ir: Callable) -> void:
	layer = 4
	var tapa := Control.new()
	tapa.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(tapa)
	tapa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tapa.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_sigue = true)
	var franja := ColorRect.new()
	franja.color = Color(.05, .03, .02, .72)
	franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tapa.add_child(franja)
	franja.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	franja.offset_top = -210
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	franja.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var r: Array[Label] = []
	for x: Array in [[Interfaz.TEXTO, 22, Interfaz.DORADO], [Interfaz.TITULOS, 46, Color.WHITE], [Interfaz.TEXTO, 25, Interfaz.CLARO], [Interfaz.TEXTO, 17, Interfaz.APAGADO]]:
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", x[0])
		l.add_theme_font_size_override("font_size", x[1])
		l.add_theme_color_override("font_color", x[2])
		v.add_child(l)
		r.append(l)
	r[3].text = "Clic para seguir · Esc para terminar"
	for h: Dictionary in paradas(e):
		r[0].text = Campania.fecha(h.dia)
		r[1].text = h.titulo
		var verso: Array = e.copla.filter(func(x): return x.dia == h.dia and x.lugar == h.lugar)
		var renglones: PackedStringArray = verso[0].verso.split("\n") if verso else PackedStringArray(["Fue una victoria" if h.como == "gana" else "Fue una derrota"])
		r[2].text = "\n".join([" / ".join(renglones.slice(0, 2)), " / ".join(renglones.slice(2))]) if verso else renglones[0]
		v.modulate.a = 0
		v.create_tween().tween_property(v, "modulate:a", 1.0, .5).set_delay(.4)
		ir.call(h.lugar)
		_sigue = false
		var t := 0.0
		while t < 4.6 and not _sigue and not _fin:
			await get_tree().process_frame
			t += get_process_delta_time()
		if _fin:
			break
	termino.emit()


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		_fin = _fin or ev.keycode == KEY_ESCAPE
		_sigue = true
		get_viewport().set_input_as_handled()
