extends RefCounted
## Lo que le da estilo a los paneles: el marco con esquineros, la cinta patria, las fotos y la barra de fuerzas.

const ORO := Color("b98f45")
const ORO_CLARO := Color("f0cf86")
const CUERO := Color("2a1d15")
const CELESTE := Color("7db4dc")
const FOTOS := "res://imagenes/carteles/%s.webp"


class Marco extends StyleBox:
	## Cuero con doble filete y esquineros de bronce.
	var fondo := Color(CUERO, .95)
	var _base := StyleBoxFlat.new()

	func _init(mx := 18, my := 14, c := Color(CUERO, .95)) -> void:
		fondo = c
		content_margin_left = mx; content_margin_right = mx
		content_margin_top = my; content_margin_bottom = my
		_base.bg_color = c
		_base.border_color = ORO
		_base.set_border_width_all(2)
		_base.set_corner_radius_all(5)
		_base.shadow_color = Color(0, 0, 0, .45)
		_base.shadow_size = 7
		_base.shadow_offset = Vector2(0, 3)

	func _draw(ci: RID, r: Rect2) -> void:
		_base.draw(ci, r)
		# Un poco de luz arriba, como si el cuero tuviera relieve
		var a := r.grow(-2)
		var h := minf(a.size.y, 70)
		var luz := Color(1, .85, .6, .07)
		var nada := Color(1, .85, .6, 0)
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([a.position, Vector2(a.end.x, a.position.y), Vector2(a.end.x, a.position.y + h), Vector2(a.position.x, a.position.y + h)]),
			PackedColorArray([luz, luz, nada, nada]))
		esquineros(ci, r)

	static func _raya(ci: RID, a: Vector2, b: Vector2, c: Color, ancho: float) -> void:
		RenderingServer.canvas_item_add_line(ci, a, b, c, ancho)

	static func esquineros(ci: RID, r: Rect2) -> void:
		var f := r.grow(-6)
		var l := minf(22, minf(f.size.x, f.size.y) * .3)
		for sx: int in [0, 1]:
			for sy: int in [0, 1]:
				var e := f.position + f.size * Vector2(sx, sy)
				var dx := Vector2(1 - 2 * sx, 0)
				var dy := Vector2(0, 1 - 2 * sy)
				_raya(ci, e + dx * 7, e + dx * l, ORO_CLARO, 2)
				_raya(ci, e + dy * 7, e + dy * l, ORO_CLARO, 2)
				var c := e + (dx + dy) * 2.5
				RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), PackedColorArray([ORO_CLARO]))
		# El filete entre los esquineros
		var tenue := Color(ORO, .4)
		for y: float in [f.position.y, f.end.y]:
			_raya(ci, Vector2(f.position.x + l + 5, y), Vector2(f.end.x - l - 5, y), tenue, 1)
		for x: float in [f.position.x, f.end.x]:
			_raya(ci, Vector2(x, f.position.y + l + 5), Vector2(x, f.end.y - l - 5), tenue, 1)


class Cinta extends Control:
	## Celeste, blanca y celeste para los patriotas; blanca y roja para los realistas. Se pierde hacia las puntas.
	var realista := false
	var al_medio := true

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
			if al_medio:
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
		draw_rect(Rect2(0, 0, x, size.y), Color("2f6cb8"))
		draw_rect(Rect2(x, 0, size.x - x, size.y), Color("b0322a"))
		draw_rect(Rect2(0, 0, size.x, size.y * .4), Color(1, 1, 1, .13))
		draw_rect(Rect2(Vector2.ZERO, size), ORO, false, 2)
		if hombres[0] and hombres[1]:
			draw_polygon([Vector2(x, -4), Vector2(x + 7, size.y / 2), Vector2(x, size.y + 4), Vector2(x - 7, size.y / 2)], [ORO_CLARO])
		for i in 2:
			if hombres[i]:
				var p := Vector2(12, size.y / 2 + 7)
				draw_string_outline(fuente, p, str(hombres[i]), [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT][i], size.x - 24, 21, 5, Color(0, 0, 0, .6))
				draw_string(fuente, p, str(hombres[i]), [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT][i], size.x - 24, 21, Color.WHITE)


## La foto de un cartel, o null si no hay.
static func foto(clave: String) -> Texture2D:
	return load(FOTOS % clave) if clave and ResourceLoader.exists(FOTOS % clave) else null


## La del panel de un lugar: según su tablero. Los que comparten tablero salen a distinta hora.
static func foto_de_lugar(id: String, l: Dictionary) -> Texture2D:
	var hora: String = ["manana", "tarde"][absi(id.hash()) % 2]
	return foto("lugar-%s-%s" % [l.get("tablero", "valle"), hora])
