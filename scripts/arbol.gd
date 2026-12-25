extends Control
## El árbol de habilidades del general: se lee de izquierda a derecha, de la primera a las tres últimas.
## No cambia nada: avisa con elegida cuál se quiere aprender.

signal elegida(cual: String)

const Habilidades := preload("res://scripts/habilidades.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const TARJETA := Vector2(312, 118)
const PASO := Vector2(368, 130)

var tiene: Array = []
var experiencia := 0


static func crear(ui: Interfaz, tiene_: Array, experiencia_: int) -> Control:
	var a: Control = new()
	a.tiene = tiene_
	a.experiencia = experiencia_
	a.custom_minimum_size = Vector2(PASO.x * 3 + TARJETA.x, PASO.y * 3 + TARJETA.y)
	for k: String in Habilidades.TODAS:
		a.add_child(a._tarjeta(ui, k))
	return a


static func _lugar(cual: String) -> Vector2:
	var h: Dictionary = Habilidades.TODAS[cual]
	return Vector2(h.nivel, h.fila) * PASO


func _tarjeta(ui: Interfaz, k: String) -> Button:
	var h: Dictionary = Habilidades.TODAS[k]
	var traba := Habilidades.traba(k, tiene, experiencia)
	var sabida := k in tiene
	var abierta := Habilidades.abierta(k, tiene)
	var b := Button.new()
	b.name = k
	b.position = _lugar(k)
	b.size = TARJETA
	b.disabled = traba != ""
	b.tooltip_text = traba
	var fondo := Color("27446b") if sabida else (Color("4a3222") if traba == "" else Color("2f2118"))
	var borde := Color("8fc1f2") if sabida else (Color("ffe08a") if traba == "" else (Color("b98f45") if abierta else Color("6b5636")))
	b.add_theme_stylebox_override("normal", ui._caja(fondo, 8, 6, borde))
	b.add_theme_stylebox_override("disabled", ui._caja(fondo, 8, 6, borde))
	b.pressed.connect(func(): elegida.emit(k))
	ui._animar(b)
	var apagada := 1.0 if sabida or abierta else .6
	var i := ui._icono(k, 44)
	i.position = Vector2(10, 9)
	i.size = Vector2(44, 44)
	i.modulate.a = apagada
	b.add_child(i)
	var t := ui._titulo(h.nombre, 23)
	t.position = Vector2(64, 3)
	t.modulate.a = apagada
	b.add_child(t)
	var c := ui._rico(int(TARJETA.x) - 74)
	c.add_theme_font_size_override("normal_font_size", 17)
	c.add_theme_font_size_override("bold_font_size", 17)
	c.position = Vector2(64, 31)
	c.modulate.a = apagada
	var costo := "Aprendida" if sabida else "%d puntos" % Habilidades.costo(k)
	c.text = "[b]%s[/b]  ·  %s" % [Interfaz._pintar(costo, Color("a9d3f2") if sabida else (Interfaz.VERDE if traba == "" else Interfaz.APAGADO)), "Orden" if h.has("orden") else "Siempre activa"]
	b.add_child(c)
	var d := ui._rico(int(TARJETA.x) - 20)
	d.add_theme_font_size_override("normal_font_size", 16)
	d.add_theme_constant_override("line_separation", -3)
	d.position = Vector2(12, 55)
	d.modulate.a = apagada
	d.text = h.texto
	b.add_child(d)
	return b


func _draw() -> void:
	_lineas(false)
	_lineas(true)


## Las de lo ya aprendido van encima.
func _lineas(aprendidas: bool) -> void:
	for k: String in Habilidades.TODAS:
		var a := _lugar(k) + Vector2(0, TARJETA.y / 2)
		for de: String in Habilidades.TODAS[k].desde:
			var o := _lugar(de) + Vector2(TARJETA.x, TARJETA.y / 2)
			var m := (o.x + a.x) / 2
			var va: bool = de in tiene
			if va != aprendidas:
				continue
			draw_polyline(PackedVector2Array([o, Vector2(m, o.y), Vector2(m, a.y), a]), Color("8fc1f2") if va and k in tiene else (Color("ffe08a") if va else Color("6b5636")), 4 if va else 2.5)
