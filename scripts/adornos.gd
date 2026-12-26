extends RefCounted
## Lo que le da estilo a los paneles: el marco, la cinta patria, las fotos y la barra de fuerzas.

const ORO := Color("b98f45")
const ORO_CLARO := Color("f0cf86")
const CUERO := Color("16100c")
const CELESTE := Color("7db4dc")
const FILO := Color("8d6d38")
const FOTOS := "res://imagenes/carteles/%s.webp"


## Panel liso y oscuro, con un filete fino.
class Marco extends StyleBoxFlat:
	func _init(mx := 18, my := 14, c := Color(CUERO, .93)) -> void:
		bg_color = c
		border_color = FILO
		set_border_width_all(1)
		content_margin_left = mx; content_margin_right = mx
		content_margin_top = my; content_margin_bottom = my


class Cinta extends Control:
	## Celeste, blanca y celeste para los patriotas; blanca y roja para los realistas. Se pierde hacia las puntas.
	var realista := false
	var al_medio := true
	var llena := false  # sin perderse en las puntas

	func _init(alto := 6, medio := true) -> void:
		custom_minimum_size.y = alto
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		al_medio = medio

	func _draw() -> void:
		var franjas := [Color("b0241f"), Color("f1ead6"), Color("b0241f")] if realista else [CELESTE, Color("f4f1e6"), CELESTE]
		var h := size.y / 3
		for i in 3:
			var c: Color = franjas[i]
			var n := Color(c, 0)
			var y := h * i
			if llena:
				_tramo(0, size.x, y, h, c, c)
			elif al_medio:
				_tramo(0, size.x * .3, y, h, n, c)
				_tramo(size.x * .3, size.x * .7, y, h, c, c)
				_tramo(size.x * .7, size.x, y, h, c, n)
			else:
				_tramo(0, size.x * .45, y, h, c, c)
				_tramo(size.x * .45, size.x, y, h, c, n)

	func _tramo(x0: float, x1: float, y: float, h: float, a: Color, b: Color) -> void:
		draw_polygon([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + h), Vector2(x0, y + h)], [a, b, b, a])


class Foto extends Control:
	## Una imagen que cubre todo el ancho y se funde con el cuero hacia abajo.
	var textura: Texture2D
	var alto := 0.0  # 0 es todo el control
	var desde := .45  # a qué altura empieza a fundirse
	var hasta := 1.0  # a qué altura ya casi no se ve, para que se lea lo que va encima
	var fondo := CUERO

	func _init(t: Texture2D, alto_ := 0.0) -> void:
		textura = t
		alto = alto_
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(0, 0, size.x, minf(alto, size.y) if alto else size.y)
		if textura == null or r.size.x < 1 or r.size.y < 1:
			return
		var t := textura.get_size()
		var k := maxf(r.size.x / t.x, r.size.y / t.y)
		var ve := r.size / k
		draw_texture_rect_region(textura, r, Rect2((t - ve) / 2, ve))
		var y := r.size.y * desde
		var fin := r.size.y + 1
		var m := r.size.y * hasta
		var tapa := Color(fondo, 1.0 if hasta == 1.0 else .74)
		for x: Array in [[y, m, Color(fondo, 0), tapa], [m, fin, tapa, fondo]]:
			draw_polygon([Vector2(0, x[0]), Vector2(r.size.x, x[0]), Vector2(r.size.x, x[1]), Vector2(0, x[1])], [x[2], x[2], x[3], x[3]])


class Fuerzas extends Control:
	## Los hombres de los dos bandos en una sola barra.
	var hombres := [1, 1]
	var fuente: Font

	func _init(f: Font) -> void:
		fuente = f
		custom_minimum_size = Vector2(390, 30)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var total: int = maxi(1, hombres[0] + hombres[1])
		var x: float = size.x * hombres[0] / total
		draw_rect(Rect2(0, 0, x, size.y), Color("2562b4"))
		draw_rect(Rect2(x, 0, size.x - x, size.y), Color("a52d28"))
		for i in 2:
			if hombres[i]:
				var p := Vector2(12, size.y / 2 + 7)
				draw_string_outline(fuente, p, str(hombres[i]), [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT][i], size.x - 24, 21, 5, Color(0, 0, 0, .6))
				draw_string(fuente, p, str(hombres[i]), [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT][i], size.x - 24, 21, Color.WHITE)


## La foto de un cartel, o null si no hay.
static func foto(clave: String) -> Texture2D:
	return load(FOTOS % clave) if clave and ResourceLoader.exists(FOTOS % clave) else null


## Las barritas de "Qué hacer": cuántos pasos hay y cuántos van.
class Pasos extends Control:
	var van := 0
	var son := 1

	func _init(van_: int, son_: int) -> void:
		van = van_
		son = son_
		custom_minimum_size.y = 8
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := (size.x - 6 * (son - 1)) / son
		for i in son:
			draw_rect(Rect2(i * (w + 6), 0, w, size.y), Color("f2b13a") if i < van else Color("4a3a26"))


## La del panel de un lugar: según su tablero. Los que comparten tablero salen a distinta hora.
static func foto_de_lugar(id: String, l: Dictionary) -> Texture2D:
	var hora: String = ["manana", "tarde"][absi(id.hash()) % 2]
	return foto("lugar-%s-%s" % [l.get("tablero", "valle"), hora])
