extends Control
## Una carta española dibujada: palo 0 espada, 1 basto, 2 oro, 3 copa.

const Interfaz := preload("res://scripts/interfaz.gd")
const NOMBRES := ["espada", "basto", "oro", "copa"]
const COLORES := [Color("2b5c8f"), Color("3f6b2c"), Color("c98a12"), Color("a92b22")]
const LUGARES := {
	1: [[.5, .5]], 2: [[.5, .27], [.5, .73]], 3: [[.5, .2], [.5, .5], [.5, .8]],
	4: [[.3, .27], [.7, .27], [.3, .73], [.7, .73]], 5: [[.3, .23], [.7, .23], [.5, .5], [.3, .77], [.7, .77]],
	6: [[.3, .2], [.7, .2], [.3, .5], [.7, .5], [.3, .8], [.7, .8]],
	7: [[.3, .2], [.7, .2], [.5, .35], [.3, .5], [.7, .5], [.3, .8], [.7, .8]]}
var palo := 0
var numero := 1
var tapada := false
var brilla := false
var apagada := false


func _init(c: Vector2i = Vector2i(0, 1), dorso := false, ancho := 142.0) -> void:
	palo = c.x; numero = c.y; tapada = dorso
	custom_minimum_size = Vector2(ancho, ancho * 1.55)
	size = custom_minimum_size
	pivot_offset = size / 2


func _draw() -> void:
	var w := size.x
	var h := size.y
	var s := StyleBoxFlat.new()
	s.bg_color = Color("7a231c") if tapada else Color("f3e8cd")
	s.set_corner_radius_all(int(w * .07))
	s.set_border_width_all(3 if brilla else 1)
	s.border_color = Color("ffd45e") if brilla else Color("4a3724")
	s.shadow_color = Color(0, 0, 0, .5); s.shadow_size = 7; s.shadow_offset = Vector2(2, 4)
	draw_style_box(s, Rect2(Vector2.ZERO, size))
	if tapada:
		draw_rect(Rect2(w * .07, w * .07, w * .86, h - w * .14), Color("e2c9a0"), false, 2)
		for i in range(1, 9):
			for j in range(1, 14):
				if (i + j) % 2:
					var p := Vector2(w * (.05 + i * .1), h * (.04 + j * .0655))
					draw_colored_polygon([p + Vector2(0, -6), p + Vector2(5, 0), p + Vector2(0, 6), p + Vector2(-5, 0)], Color("d3a56a", .8))
		return
	# El recuadro, con los cortes de la pinta
	var c := Color("5b4630")
	var m := w * .07
	draw_rect(Rect2(m, m, w - 2 * m, h - 2 * m), c, false, 1.5)
	var cortes: int = [2, 3, 0, 1][palo]
	for i in cortes:
		for y: float in [m, h - m]:
			var x := w * .5 + (i - (cortes - 1) / 2.0) * w * .13
			draw_line(Vector2(x - 5, y), Vector2(x + 5, y), Color("f3e8cd"), 4)
	var letra: Font = Interfaz.NEGRITA
	var t := int(w * .2)
	draw_string(letra, Vector2(m + 5, m + t * .92), str(numero), HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color("2a1c12"))
	draw_set_transform(size, PI)
	draw_string(letra, Vector2(m + 5, m + t * .92), str(numero), HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color("2a1c12"))
	draw_set_transform(Vector2.ZERO)
	if numero >= 10:
		_figura(Vector2(w * .5, h * .54), w)
		_palo(Vector2(w * .76, h * .24), w * .27)
	else:
		var tam: float = w * [.8, .4, .36, .34, .3, .29, .28][numero - 1]
		for x: Array in LUGARES[numero]:
			_palo(Vector2(w * lerpf(.1, .9, x[0]), h * lerpf(.06, .94, x[1])), tam)
	if apagada:
		var o := StyleBoxFlat.new()
		o.bg_color = Color(.08, .05, .03, .45)
		o.set_corner_radius_all(int(w * .07))
		draw_style_box(o, Rect2(Vector2.ZERO, size))


func _pol(c: Vector2, k: float, l: Array, color: Color, giro := 0.0) -> void:
	var p := PackedVector2Array()
	for x: Array in l:
		p.append(c + (Vector2(x[0], x[1]) * k).rotated(giro))
	draw_colored_polygon(p, color)
	p.append(p[0])
	draw_polyline(p, Color("2a1c12"), maxf(1.0, k * .025), true)


func _palo(c: Vector2, k: float) -> void:
	match palo:
		2:
			draw_circle(c, k * .46, Color("2a1c12"), true, -1, true)
			draw_circle(c, k * .43, Color("e0a422"), true, -1, true)
			draw_circle(c, k * .32, Color("a5421f"), true, -1, true)
			draw_circle(c, k * .28, Color("f3c94c"), true, -1, true)
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8)
				_pol(c, k, [[0, 0], [d.x * .24 + d.y * .05, d.y * .24 - d.x * .05], [d.x * .24 - d.y * .05, d.y * .24 + d.x * .05]], Color("a5421f"))
			draw_circle(c, k * .08, Color("e0a422"), true, -1, true)
		3:
			_pol(c, k, [[-.2, .46], [.2, .46], [.14, .36], [.05, .32], [.05, .14], [-.05, .14], [-.05, .32], [-.14, .36]], Color("d9a02a"))
			_pol(c, k, [[-.34, -.4], [.34, -.4], [.32, -.1], [.2, .1], [0, .17], [-.2, .1], [-.32, -.1]], Color("c03a2c"))
			_pol(c, k, [[-.36, -.46], [.36, -.46], [.36, -.34], [-.36, -.34]], Color("e6b53c"))
			_pol(c, k, [[-.31, -.14], [.31, -.14], [.28, -.05], [-.28, -.05]], Color("e6b53c"))
		0:
			var g := .5 if numero < 10 else .3
			_pol(c, k, [[0, -.56], [.075, -.42], [.06, .2], [-.06, .2], [-.075, -.42]], Color("8fb6d6"), g)
			_pol(c, k, [[-.2, .18], [.2, .18], [.2, .25], [-.2, .25]], Color("e0a422"), g)
			_pol(c, k, [[-.045, .25], [.045, .25], [.045, .44], [-.045, .44]], Color("a92b22"), g)
			_pol(c, k, [[-.07, .43], [.07, .43], [.05, .52], [-.05, .52]], Color("e0a422"), g)
		1:
			var g := .5 if numero < 10 else .3
			_pol(c, k, [[-.1, -.5], [.05, -.55], [.17, -.42], [.15, -.2], [.12, .1], [.07, .5], [-.06, .5], [-.08, .1], [-.15, -.15], [-.17, -.36]], Color("5f8b34"), g)
			for x: Array in [[-.03, -.35], [.05, -.1], [-.02, .18]]:
				_pol(c + (Vector2(x[0], x[1]) * k).rotated(g), k, [[-.05, 0], [0, -.05], [.05, 0], [0, .05]], Color("a92b22"))


## La sota, el caballo y el rey.
func _figura(c: Vector2, k: float) -> void:
	var ropa: Color = COLORES[palo]
	var otra := Color("e0b040") if palo != 2 else Color("a92b22")
	var piel := Color("e3b48c")
	if numero == 11:
		_pol(c, k, [[-.3, .5], [-.26, .2], [-.3, 0], [-.05, .02], [.2, .0], [.24, -.16], [.33, -.2], [.42, -.02], [.36, .05], [.3, .02], [.3, .25], [.26, .5], [.18, .5], [.17, .3], [-.12, .32], [-.18, .5]], Color("d8cbb4"))
		_pol(c, k, [[-.12, .02], [.12, .0], [.14, .16], [-.12, .18]], otra)
		c += Vector2(-.02, -.12) * k
		k *= .8
	else:
		_pol(c, k, [[-.26, .5], [-.2, .02], [.2, .02], [.26, .5]], ropa if numero == 12 else otra)
		_pol(c, k, [[-.05, .02], [.05, .02], [.08, .5], [-.08, .5]], otra if numero == 12 else ropa)
	_pol(c, k, [[-.2, -.18], [.2, -.18], [.24, .16], [-.24, .16]], ropa)
	_pol(c, k, [[-.23, .1], [.23, .1], [.23, .16], [-.23, .16]], otra)
	_pol(c, k, [[-.2, -.18], [-.32, .1], [-.22, .13], [-.14, -.08]], ropa.darkened(.2))
	_pol(c, k, [[.2, -.18], [.3, -.36], [.36, -.32], [.28, -.02], [.17, .02]], ropa.darkened(.2))
	_pol(c, k, [[-.1, -.2], [.1, -.2], [.12, -.42], [-.12, -.42]], piel)
	var oscuro := Color("2a1c12")
	for x: float in [-.045, .045]:
		draw_circle(c + Vector2(x, -.33) * k, k * .012, oscuro)
	if numero == 12:
		_pol(c, k, [[-.12, -.29], [.12, -.29], [.09, -.12], [0, -.06], [-.09, -.12]], Color("8a7a66"))
		_pol(c, k, [[-.15, -.4], [-.17, -.56], [-.08, -.49], [0, -.6], [.08, -.49], [.17, -.56], [.15, -.4]], Color("e6b53c"))
	else:
		draw_line(c + Vector2(-.03, -.25) * k, c + Vector2(.03, -.25) * k, Color("a2543c"), 1.5)
		_pol(c, k, [[-.15, -.4], [.16, -.4], [.12, -.48], [-.1, -.5]], ropa.darkened(.25))
		_pol(c, k, [[.08, -.48], [.2, -.56], [.24, -.46], [.13, -.42]], otra)
