extends CanvasLayer
## El final de la batalla: la cámara va al general, que levanta la espada, y cae el cartel. Con un clic se pasa al resumen.
## Si se perdió, queda la bandera caída en el campo; si hubo retirada, la tropa que se va.

signal termino

const Reglas := preload("res://scripts/reglas.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const TEXTOS := {"gana": "Victoria", "pierde": "Derrota", "retirada": "Retirada"}
const LLEGA := 1.7  # segundos que tarda la cámara
const ALZA := .9  # cuándo empieza a levantar la espada
const CAE := 1.9  # cuándo baja el cartel

var b: Node3D  # la batalla
var como := ""
var gano := false
var _t := 0.0
var _heroe: Node3D  # el regimiento del general, o el más entero que quede
var _general := false
var _foco := Vector3.ZERO  # a dónde mira la cámara
var _yaw := 0.0  # de qué lado se para
var _lejos := 2.4
var _alto := .5
var _mira := .82  # a qué altura apunta la cámara con el general
var _de: Transform3D
var _cartel: Cartel
var _pie: Label
var _destello: Destello
var _ambiente: Environment
var _color := 1.0
var _asta: MeshInstance3D
var _listo := false
var _alzo := false


class Cartel extends Control:
	## La tela con el título. Las puntas se doblan para atrás.
	var texto := ""
	var pie := ""
	var gano := true

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(820, 190)
		pivot_offset = Vector2(410, 0)

	func _paño(p: PackedVector2Array, arriba: Color, abajo: Color) -> void:
		var y0 := INF
		var y1 := -INF
		for q in p:
			y0 = minf(y0, q.y)
			y1 = maxf(y1, q.y)
		var c := PackedColorArray()
		for q in p:
			c.append(arriba.lerp(abajo, (q.y - y0) / (y1 - y0)))
		draw_polygon(p, c)

	func _draw() -> void:
		var oro := Color("e7cd8c") if gano else Color("9c8a68")
		var claro := Color("2f66ab") if gano else Color("4a2320")
		var oscuro := Color("1b3f73") if gano else Color("24100f")
		var tono := 1.0 if gano else .55
		# Las puntas, con la bandera
		for s: float in [-1.0, 1.0]:
			var x := 410 + s * 330
			var fin := 410 + s * 470
			var y := 52.0
			var h := 104.0
			for i in 3:
				var c := [Color("7db4dc"), Color("f4f1e6"), Color("7db4dc")][i] as Color
				c = Color(c.r * tono, c.g * tono, c.b * tono)
				var a := y + h * i / 3
				var e := y + h * (i + 1) / 3
				# La punta va cortada en cola de golondrina
				var corte := func(yy: float) -> float: return fin - s * 46 * (1 - absf((yy - y) / h * 2 - 1))
				var pts := PackedVector2Array([Vector2(x, a), Vector2(corte.call(a), a)])
				if i == 1:
					pts.append(Vector2(corte.call(y + h / 2), y + h / 2))
				pts.append_array([Vector2(corte.call(e), e), Vector2(x, e)])
				draw_colored_polygon(pts, c.darkened(.12))
			draw_colored_polygon(PackedVector2Array([Vector2(410 + s * 380, 140), Vector2(x, 140), Vector2(x, 160)]), Color(0, 0, 0, .55))
		# Sombra, tela y filetes
		draw_rect(Rect2(36, 30, 748, 118), Color(0, 0, 0, .35))
		_paño(PackedVector2Array([Vector2(30, 20), Vector2(790, 20), Vector2(790, 140), Vector2(30, 140)]), claro, oscuro)
		draw_rect(Rect2(30, 20, 760, 120), oro, false, 4)
		draw_rect(Rect2(40, 30, 740, 100), Color(oro, .55), false, 1.5)
		for s: float in [-1.0, 1.0]:
			var c := Vector2(410 + s * 335, 80)
			for r: Array in [[13.0, oro], [7.0, oscuro]]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r[0]), c + Vector2(r[0], 0), c + Vector2(0, r[0]), c + Vector2(-r[0], 0)]), r[1])
		var tam := mini(96, int(96 * 610 / Interfaz.TITULOS.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x))
		var y_texto := 80 + tam / 3.0
		draw_string_outline(Interfaz.TITULOS, Vector2(30, y_texto), texto, HORIZONTAL_ALIGNMENT_CENTER, 760, tam, 12, Color(0, 0, 0, .5))
		draw_string(Interfaz.TITULOS, Vector2(30, y_texto), texto, HORIZONTAL_ALIGNMENT_CENTER, 760, tam, Color.WHITE if gano else Color("d8ccb4"))
		draw_string_outline(Interfaz.TEXTO, Vector2(30, 178), pie, HORIZONTAL_ALIGNMENT_CENTER, 760, 25, 9, Color("1a1412"))
		draw_string(Interfaz.TEXTO, Vector2(30, 178), pie, HORIZONTAL_ALIGNMENT_CENTER, 760, 25, Color("f7e3b0"))


class Destello extends Control:
	## El brillo en la punta de la espada.
	var k := 0.0

	func _draw() -> void:
		if k <= 0:
			return
		var l := 90 * k
		for x: Array in [[Vector2.UP, l], [Vector2.RIGHT, l * .7], [Vector2(.7, .7), l * .32], [Vector2(.7, -.7), l * .32]]:
			var d: Vector2 = x[0] * x[1]
			var n: Vector2 = (x[0] as Vector2).orthogonal() * (2.5 + 3 * k)
			draw_colored_polygon(PackedVector2Array([d, n, -d, -n]), Color(1, .97, .85, .9 * k))
		draw_circle(Vector2.ZERO, 7 * k, Color(1, 1, 1, k))


## donde: el último lugar en que se vio a la tropa propia, para cuando no queda nadie.
func armar(batalla: Node3D, como_: String, pie: String, donde: Vector3) -> void:
	b = batalla
	como = como_
	gano = como == "gana"
	layer = 5
	_de = b.cam.global_transform
	if gano:
		_elegir_heroe()
	if _heroe:
		_foco = _heroe.to_global(_heroe.figuras[0].position if _general else Vector3.ZERO)
		_lejos = 2.6 if _general else 3.0
		if _general and _heroe.montados:
			_lejos = 3.3
			_mira = 1.05
		_elegir_lado()
		_heroe._flecha.visible = false
		if _general:
			_heroe.despejar()
		_heroe.girar_hacia(_yaw + (.35 if _general else 0.0))
	else:
		_campo_vacio(donde)
	_foco.y = Escenario.piso(_foco.x, _foco.z)
	for x: Node in b.esc.get_children():
		if x is WorldEnvironment:
			_ambiente = x.environment
	b._de_cerca = true  # de lejos los modelos no tienen cara ni botones
	b._detallar(b.get_tree().get_nodes_in_group("cuerpos"))
	_armar_pantalla(pie)
	b.son.tocar_uno("victoria" if gano else "derrota")


func _elegir_heroe() -> void:
	var mejor := -1
	for f: Reglas.Ficha in b.est.fichas:
		if f.bando == 0 and b.regs.has(f.id):
			var vale := 9999 if f.tipo == "G" else f.hombres
			if vale > mejor:
				mejor = vale
				_heroe = b.regs[f.id]
				_general = f.tipo == "G"


## El lado con menos cosas en el medio, y de ésos, el que obliga a moverse menos a la cámara.
func _elegir_lado() -> void:
	var menos := INF
	for i in 16:
		var y := i * TAU / 16
		var d := Vector3(sin(y), 0, cos(y))
		var estorba := 0.0
		for k in range(2, 9):
			var c := Escenario.casilla(_foco + d * k * _lejos / 7)
			if c == Escenario.casilla(_foco) or not Reglas.adentro(c):
				continue
			if Reglas.terreno(c) in ["B", "R", "H", "T", "X"] or b.est.en(c):
				estorba += 4.0 if k < 7 else 6.0
		estorba += absf(angle_difference(y, b.giro))
		if estorba < menos:
			menos = estorba
			_yaw = y


## No queda nadie para mirar: la bandera caída, con el campo atrás.
func _campo_vacio(donde: Vector3) -> void:
	var c := Escenario.casilla(donde)
	var mejor := c
	var cerca := INF
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var q := Vector2i(x, y)
			if not Reglas.terreno(q) in [".", "L", "E"] or b.est.en(q):
				continue
			if Vector2(q - c).length() < cerca:
				cerca = Vector2(q - c).length()
				mejor = q
	_foco = Escenario.centro(mejor)
	_lejos = 3.1
	_alto = .75
	# En la derrota se ve a los que ganaron; en la retirada, a los que se van
	_yaw = 0.0 if como == "pierde" else PI
	if como == "pierde":
		_asta = MeshInstance3D.new()
		_asta.mesh = Figuras.bandera(0)
		_asta.material_override = Figuras.material()
		b.campo.add_child(_asta)
		_asta.position = _foco + Vector3(-.25, -.05, .3)
		b.fx.nube(_foco + Vector3(-1.2, .3, -1.4), 18, Color("5a534b"), .8, 7.0, Vector3(.1, .7, 0), 30, .5)
		b.fx.nube(_foco + Vector3(1.5, .3, -1.8), 18, Color("5a534b"), .8, 7.0, Vector3(.1, .7, 0), 30, .5)


func _armar_pantalla(pie: String) -> void:
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Oscurece arriba y abajo, como una película
	var g := Gradient.new()
	var o := Color(.04, .025, .015, .62)
	g.offsets = [0.0, .32, .74, 1.0]
	g.colors = [o, Color(o, 0), Color(o, 0), o]
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_to = Vector2(0, 1)
	var sombra := TextureRect.new()
	sombra.texture = tex
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(sombra)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.modulate.a = 0
	sombra.create_tween().tween_property(sombra, "modulate:a", 1.0, 1.0)
	_destello = Destello.new()
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_destello)
	_cartel = Cartel.new()
	_cartel.texto = TEXTOS[como]
	_cartel.pie = pie
	_cartel.gano = gano
	raiz.add_child(_cartel)
	_cartel.position.y = -260
	_pie = Label.new()
	_pie.text = "Clic para ver el resultado"
	_pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pie.add_theme_font_override("font", Interfaz.TITULOS)
	_pie.add_theme_font_size_override("font_size", 28)
	_pie.add_theme_color_override("font_color", Interfaz.DORADO)
	_pie.add_theme_color_override("font_outline_color", Color("1a1412"))
	_pie.add_theme_constant_override("outline_size", 9)
	raiz.add_child(_pie)
	_pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_pie.offset_top = -76
	_pie.offset_bottom = -30
	_pie.modulate.a = 0
	var t := _cartel.create_tween()
	t.tween_interval(CAE)
	if gano:
		t.tween_callback(_papelitos.bind(raiz))
		t.tween_property(_cartel, "position:y", 48.0, .9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(_cartel, "position:y", 48.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var p := _pie.create_tween()
	p.tween_interval(CAE + 1.6)
	p.tween_callback(func():
		var w := _pie.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		w.tween_property(_pie, "modulate:a", 1.0, .7)
		w.tween_property(_pie, "modulate:a", .45, .9))


## Papelitos celestes, blancos y dorados.
func _papelitos(raiz: Control) -> void:
	for x: Array in [[Color("7db4dc"), 40], [Color("f4f1e6"), 40], [Color("f0cf86"), 26]]:
		var c := CPUParticles2D.new()
		c.color = x[0]
		c.amount = x[1]
		c.lifetime = 5.0
		c.position = Vector2(raiz.size.x / 2, -20)
		c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		c.emission_rect_extents = Vector2(raiz.size.x / 2, 10)
		c.direction = Vector2.DOWN
		c.spread = 25
		c.gravity = Vector2(8, 60)
		c.initial_velocity_min = 60
		c.initial_velocity_max = 190
		c.angular_velocity_min = -260
		c.angular_velocity_max = 260
		c.angle_max = 360
		c.scale_amount_min = 4
		c.scale_amount_max = 9
		raiz.add_child(c)
		raiz.move_child(c, 1)


func _process(delta: float) -> void:
	_t += delta
	_camara()
	_cartel.position.x = (_cartel.get_parent().size.x - _cartel.size.x) / 2
	_cartel.rotation = sin(_t * 1.3) * .006
	if _ambiente:
		_color = move_toward(_color, 1.12 if gano else (.3 if como == "pierde" else .6), delta * .5)
		_ambiente.adjustment_saturation = _color
	if _heroe and _general:
		if not _alzo and _t > ALZA:
			_alzo = true
			_heroe.alzar()
		var d := _t - ALZA - .75
		_destello.k = clampf(1 - absf(d - .25) / .3, 0, 1) if d > 0 else 0.0
		var punta: Vector3 = _heroe.punta()
		if not b.cam.is_position_behind(punta):
			_destello.position = b.cam.unproject_position(punta)
		_destello.rotation = d * .6
		_destello.queue_redraw()
	if _asta:
		# Se va venciendo
		_asta.rotation = Vector3(.2, .35, -lerpf(.1, .95, smoothstep(.6, 2.6, _t)))
	if b.velocidad > 2 and _t > .5:  # las pruebas no esperan el clic
		_salir()


## Va de donde estaba la cámara hasta el lugar elegido y después sigue apenas, para que no quede clavada.
func _camara() -> void:
	var k := smoothstep(0, 1, clampf(_t / LLEGA, 0, 1))
	var sigue := maxf(0, _t - LLEGA * .7)
	var y := _yaw + sigue * (.035 if gano else .02)
	var lejos := _lejos * (1 + (.0 if gano else .03) * sigue)
	var en := _foco + Vector3(sin(y), 0, cos(y)) * lejos
	en.y = maxf(_foco.y + _alto, Escenario.altura(en.x, en.z) + .35)
	# Mira más arriba de la cabeza: ahí va el cartel
	var a := Transform3D(Basis.IDENTITY, en).looking_at(_foco + Vector3(0, _mira if gano and _general else .7, 0))
	b.cam.global_transform = Transform3D(Basis(_de.basis.get_rotation_quaternion().slerp(a.basis.get_rotation_quaternion(), k)), _de.origin.lerp(a.origin, k))


func _input(ev: InputEvent) -> void:
	var toca: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
	toca = toca or ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]
	if toca and _t > .5:  # que no se saltee con el clic que terminó la batalla
		get_viewport().set_input_as_handled()
		_salir()


func _salir() -> void:
	if not _listo:
		_listo = true
		termino.emit()


## Deja los colores como estaban: el mismo campo se puede volver a jugar.
func _exit_tree() -> void:
	if _ambiente:
		_ambiente.adjustment_saturation = 1.0
