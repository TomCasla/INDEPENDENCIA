extends "res://scripts/cinematica.gd"
## Lo común a las pruebas de minijuegos: el lugar armado como en las cinemáticas, la pantalla de cómo se juega, los
## carteles, la pausa y el resultado. Cada minijuego define armar(), comenzar(), paso(delta) y tecla(ev).
## No toca nada de la campaña: si lo abre ella (scripts/aventuras.gd), recibe cómo es en `campania` y contesta con `termino_`.

signal volver
signal termino_(gano: bool)

const PosesExtra := preload("res://minijuegos/poses_extra.gd")
const Poses := preload("res://scripts/poses.gd")
const NIVELES := ["Tranquilo", "Normal", "Bravo"]
const SONES := {
	"acero": [preload("res://minijuegos/sonidos/acero1.wav"), preload("res://minijuegos/sonidos/acero2.wav"), preload("res://minijuegos/sonidos/acero3.wav")],
	"silbido": [preload("res://minijuegos/sonidos/silbido.wav")], "golpe": [preload("res://minijuegos/sonidos/golpe.wav")],
	"carta": [preload("res://minijuegos/sonidos/carta.wav")], "vuelta": [preload("res://minijuegos/sonidos/vuelta.wav")],
}
const YO := 64  # el jugador, en PERSONAJES

static var nivel := 1
static var elegido := {}  # lo último que se eligió en cada minijuego

var titulo := ""
var foto := ""
var de_que_va := ""
var teclas: Array = []  # [tecla, qué hace]
var consejos: Array = []
var ajustes: Array = []  # {id, nombre, valores = [[nombre, nota], ...]}
var con_practica := true

static var semilla := 0
## Vacío en las pruebas sueltas. En la campaña: nivel, fijos {ajuste = valor}, intro, solo (chance de ganar), si y no (qué deja).
var campania := {}
var logro := {}  # lo que se consiguió, además de ganar o perder; lo lee la campaña
var solo := false
var practica := false
var jugando := false
var pausado := false
var gano_ := false  # cómo salió la última; lo leen las pruebas
var reloj := 0.0
var hud: Control
var panel: Control
var _tema: Theme
var _grande: Label
var _w_grande: Tween
var _abajo: HBoxContainer
var _estado: RichTextLabel
var _caja_estado: PanelContainer
var _sargento: PanelContainer
var _sargento_dice: Label
var _sargento_quien: Label
var _luces := {}  # tecla -> su botón, para encenderlo


# --- Lo que define cada minijuego ---

func armar() -> void:
	pass


func comenzar() -> void:
	pass


func paso(_delta: float) -> void:
	pass


func tecla(_ev: InputEvent) -> void:
	pass


# --- El armado ---

func empezar() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tema = tema_de_carteles()
	_armar_pantalla()
	get_viewport().disable_3d = true
	son.callar(true)
	for i in 3:
		await get_tree().process_frame
	mundo = SubViewport.new()
	mundo.own_world_3d = true
	mundo.msaa_3d = get_viewport().msaa_3d
	mundo.positional_shadow_atlas_size = 2048
	mundo.process_mode = Node.PROCESS_MODE_PAUSABLE
	mundo.audio_listener_enable_3d = false
	var v := SubViewportContainer.new()
	v.stretch = true
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(mundo)
	_raiz.add_child(v)
	_raiz.move_child(v, 0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	campo = Node3D.new()
	mundo.add_child(campo)
	cam = Camera3D.new()
	cam.near = .03
	mundo.add_child(cam)
	cam.current = true
	PosesExtra.agregar()
	_bandidos = Figuras.bandidos
	Figuras.bandidos = false
	if semilla:  # para filmar dos veces lo mismo
		azar.seed = semilla
	else:
		azar.randomize()
	await armar()
	explicar()
	_titulo.text = ""
	fundir(false, .5)


func _exit_tree() -> void:
	Engine.time_scale = 1
	if get_tree():
		get_tree().paused = false
	super()


func _armar_pantalla() -> void:
	_raiz = Control.new()
	_raiz.theme = _tema
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_raiz)
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.visible = false
	# Arriba a la izquierda, el botón de pausa; a la derecha, el estado
	var b := Button.new()
	b.text = "Pausa (Esc)"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 19)
	b.position = Vector2(22, 18)
	b.pressed.connect(pausar)
	hud.add_child(b)
	_caja_estado = PanelContainer.new()
	_caja_estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_caja_estado)
	_caja_estado.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_caja_estado.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_caja_estado.offset_right = -22
	_caja_estado.offset_top = 18
	_estado = _rico(330)
	_caja_estado.add_child(_estado)
	_caja_estado.visible = false
	_abajo = HBoxContainer.new()
	_abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_abajo.add_theme_constant_override("separation", 10)
	hud.add_child(_abajo)
	_abajo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_abajo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_abajo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_abajo.offset_bottom = -20
	# El sargento que explica
	_sargento = PanelContainer.new()
	_sargento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sargento.add_theme_stylebox_override("panel", Adornos.Marco.new(22, 14, Color("2a1d15", .96)))
	hud.add_child(_sargento)
	_sargento.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_sargento.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sargento.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sargento.offset_bottom = -128
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	_sargento.add_child(c)
	_sargento_quien = _rotulo("El sargento", 21, Interfaz.DORADO, Interfaz.TITULOS)
	c.add_child(_sargento_quien)
	_sargento_dice = _rotulo("", 24)
	_sargento_dice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sargento_dice.custom_minimum_size.x = 860
	c.add_child(_sargento_dice)
	_sargento.visible = false
	_grande = _letrero(58, Interfaz.DORADO)
	_grande.add_theme_font_override("font", Interfaz.TITULOS)
	_grande.add_theme_color_override("font_outline_color", Color("140d09"))
	_grande.add_theme_constant_override("outline_size", 14)
	_grande.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_grande.offset_top = 132
	_grande.modulate.a = 0
	# Los que usa la clase de las cinemáticas
	_texto = _letrero(27, Color("efe3c4"))
	_aviso = _letrero(18, Color("b9a684"))
	_aviso.visible = false
	_negro = ColorRect.new()
	_negro.color = Color("0c0806")
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_negro)
	_negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo = _letrero(44, Interfaz.DORADO)
	_titulo.add_theme_font_override("font", Interfaz.TITULOS)
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.text = titulo


func _rotulo(t: String, tam := 21, color := Interfaz.CLARO, letra: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if letra:
		l.add_theme_font_override("font", letra)
	return l


func _rico(ancho: int, tam := 21) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size.x = ancho
	r.add_theme_font_size_override("normal_font_size", tam)
	r.add_theme_font_size_override("bold_font_size", tam)
	return r


## Una tecla dibujada, con lo que hace al lado. Si trae acción, también anda con el mouse.
func boton_tecla(t: String, que: String, accion := Callable(), color := Color("3a281c")) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = "%s\n%s" % [t, que]
	b.add_theme_font_override("font", Interfaz.NEGRITA)
	b.add_theme_font_size_override("font_size", 19)
	b.custom_minimum_size = Vector2(112, 0)
	for x: Array in [["normal", color, Adornos.FILO], ["hover", color.lightened(.12), Adornos.ORO_CLARO], ["pressed", color.lightened(.22), Adornos.ORO_CLARO], ["disabled", Color(color, .45), Color("6b5636")]]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(x[1], .93)
		s.border_color = x[2]
		s.set_border_width_all(2)
		s.set_corner_radius_all(7)
		s.content_margin_left = 12; s.content_margin_right = 12
		s.content_margin_top = 6; s.content_margin_bottom = 7
		b.add_theme_stylebox_override(x[0], s)
	if accion.is_valid():
		b.button_down.connect(accion)
	else:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_abajo.add_child(b)
	_luces[t] = b
	return b


## Enciende las teclas que hay que usar ahora; las demás quedan como estaban.
func encender(cuales: Array) -> void:
	for t: String in _luces:
		_luces[t].self_modulate = Color(2.1, 1.75, .8) if t in cuales else Color.WHITE


func estado(t: String) -> void:
	_caja_estado.visible = t != ""
	if _estado.text != t:
		_estado.text = t
		_caja_estado.reset_size()


func gritar(t: String, color := Interfaz.DORADO, dura := 1.1) -> void:
	_grande.text = t
	_grande.add_theme_font_size_override("font_size", 58 if t.length() < 22 else 42)
	_grande.add_theme_color_override("font_color", color)
	if _w_grande:
		_w_grande.kill()
	_grande.modulate.a = 1
	_w_grande = _grande.create_tween()
	_w_grande.tween_interval(dura)
	_w_grande.tween_property(_grande, "modulate:a", 0.0, .35)


func dice(t: String, quien := "El sargento") -> void:
	_sargento.visible = t != ""
	if _sargento_dice.text != t:
		_sargento_dice.text = t
		_sargento_quien.text = quien
		_sargento.reset_size()


func toca(cual: String, db := 0.0, varia := .06) -> void:
	var a := AudioStreamPlayer.new()
	a.bus = "Efectos"
	a.stream = SONES[cual].pick_random()
	a.volume_db = db
	a.pitch_scale = randf_range(1 - varia, 1 + varia)
	a.finished.connect(a.queue_free)
	add_child(a)
	a.play()


# --- Cómo se juega, pausa y resultado ---

func _abrir(ancho: int) -> VBoxContainer:
	_cerrar_panel()
	var fondo := ColorRect.new()
	fondo.color = Color("0c0806", .62)
	_raiz.add_child(fondo)
	_raiz.move_child(fondo, _negro.get_index())
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = fondo
	var m := CenterContainer.new()
	fondo.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Adornos.Marco.new(34, 24, Color("1b130e", .97)))
	p.custom_minimum_size.x = ancho
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return v


func _cerrar_panel() -> void:
	if is_instance_valid(panel):
		panel.queue_free()
	panel = null


func _botones(v: Control, l: Array) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	for x: Array in l:
		var b := Button.new()
		b.text = x[0]
		b.custom_minimum_size = Vector2(200, 56)
		b.pressed.connect(func():
			son.tocar("clic")
			x[1].call())
		h.add_child(b)
		if x == l[0]:
			b.grab_focus.call_deferred()


## Una fila de opciones para elegir una. Devuelve el texto que explica la elegida.
func _elegir(v: Control, nombre: String, valores: Array, actual: int, cambia: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var l := _rotulo(nombre, 21, Interfaz.DORADO)
	l.custom_minimum_size.x = 130
	h.add_child(l)
	var nota := _rotulo(valores[actual][1], 19, Interfaz.APAGADO)
	var grupo := ButtonGroup.new()
	for i in valores.size():
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = i == actual
		b.text = valores[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func():
			son.tocar("clic")
			nota.text = valores[i][1]
			cambia.call(i))
		h.add_child(b)
	if valores.any(func(x): return x[1] != ""):
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 138)
		m.add_theme_constant_override("margin_top", -8)
		nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nota.custom_minimum_size = Vector2(760, 0)
		m.add_child(nota)
		v.add_child(m)


func ajuste(id: String) -> int:
	if campania and campania.fijos.has(id):
		return campania.fijos[id]
	return elegido.get(titulo + id, 0)


func explicar() -> void:
	jugando = false
	hud.visible = false
	get_tree().paused = false
	Engine.time_scale = 1
	pausado = false
	var v := _abrir(980)
	var t := _rotulo(titulo, 40, Interfaz.DORADO, Interfaz.TITULOS)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var q := _rico(900, 23)
	q.text = de_que_va if campania.is_empty() else campania.intro + "\n\n" + de_que_va.replace(", a quince", "")
	v.add_child(q)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 5)
	v.add_child(g)
	for x: Array in teclas:
		var a := _rotulo(x[0], 21, Color("ffe08a"), Interfaz.NEGRITA)
		a.custom_minimum_size.x = 210
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(a)
		var b := _rotulo(x[1], 21)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 660
		g.add_child(b)
	v.add_child(HSeparator.new())
	for x: Dictionary in ajustes.filter(func(x): return campania.is_empty() or not campania.fijos.has(x.id)):
		_elegir(v, x.nombre, x.valores, ajuste(x.id), func(i: int): elegido[titulo + x.id] = i)
	if campania.is_empty():
		_elegir(v, "Dificultad", NIVELES.map(func(n): return [n, ""]), nivel, func(i: int): _cambiar_nivel(i))
	var l := [["Jugar", largar.bind(false)]]
	if con_practica:
		l = [["Practicar", largar.bind(true)], ["Jugar", largar.bind(false)]]
	if campania:
		l.reverse()  # primero jugar: practicar es optativo
		_botones(v, l + [["Resolver solo", resolver_solo]])
		return
	_botones(v, l + [["Volver al menú", irse]])


static func _cambiar_nivel(i: int) -> void:
	nivel = i


## La campaña no obliga a jugarlo: lo decide el azar, con la experiencia del general y de la tropa.
func resolver_solo() -> void:
	get_tree().paused = false
	pausado = false
	Engine.time_scale = 1
	jugando = false
	practica = false
	solo = true
	hud.visible = false
	gano_ = randf() < campania.solo
	_resultado(gano_, "Salió bien" if gano_ else "Salió mal", "No lo jugaste: lo decidieron la suerte y tu experiencia.")


func largar(es_practica: bool) -> void:
	_cerrar_panel()
	get_viewport().gui_release_focus()
	practica = es_practica
	Engine.time_scale = 1
	pausado = false
	get_tree().paused = false
	reloj = 0
	hud.visible = true
	dice("")
	encender([])
	_grande.modulate.a = 0
	await comenzar()
	jugando = true


func pausar() -> void:
	if not jugando or pausado:
		return
	pausado = true
	get_tree().paused = true
	var v := _abrir(560)
	var t := _rotulo("Pausa", 36, Interfaz.DORADO, Interfaz.TITULOS)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for x: Array in [["Seguir", seguir], ["Empezar de nuevo", func(): largar(practica)], ["Cómo se juega y opciones", explicar], ["Volver al menú", irse]] if campania.is_empty() or practica else [["Seguir", seguir], ["Resolver solo", resolver_solo]]:
		var b := Button.new()
		b.text = x[0]
		b.custom_minimum_size.y = 54
		b.pressed.connect(x[1])
		v.add_child(b)


func seguir() -> void:
	_cerrar_panel()
	pausado = false
	get_tree().paused = false
	get_viewport().gui_release_focus()


## Termina la partida y muestra cómo salió. efecto: qué daría en el juego grande.
func fin(gano: bool, t: String, texto: String, efecto := "", espera := 1.2) -> void:
	if not jugando:
		return
	jugando = false
	gano_ = gano
	Engine.time_scale = 1
	dice("")
	encender([])
	if gano:
		son.tocar("victoria", 0)
	else:
		son.tocar("derrota", 0)
	await get_tree().create_timer(espera).timeout
	if jugando or panel:
		return
	_resultado(gano, t, texto, efecto)


func _resultado(gano: bool, t: String, texto: String, efecto := "") -> void:
	var v := _abrir(820)
	var l := _rotulo(t, 42, Interfaz.VERDE if gano else Interfaz.COLORADO, Interfaz.TITULOS)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var q := _rico(750, 23)
	if campania:
		efecto = ""
		texto += "\n\n[color=#f7e3b0]" + campania.deja.call(gano, {} if solo else logro) + "[/color]"
	q.text = texto + ("\n\n[color=#f7e3b0][b]En el juego:[/b][/color] " + efecto if efecto else "")
	v.add_child(q)
	if campania:
		_botones(v, [["Seguir", func(): termino_.emit(gano)]])
		return
	_botones(v, [["Jugar otra vez", largar.bind(false)], ["Cambiar opciones", explicar], ["Volver al menú", irse]])


func irse() -> void:
	jugando = false
	get_tree().paused = false
	Engine.time_scale = 1
	volver.emit()


# --- Cuadro a cuadro ---

func _process(delta: float) -> void:
	if mundo == null or pausado:
		return
	delta = minf(delta, .1)
	super(delta)
	if jugando:
		reloj += delta
		paso(delta)


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if pausado:
			seguir()
		elif jugando:
			pausar()
		return
	if jugando and not pausado and panel == null:
		tecla(ev)


## Una tecla que se acaba de apretar, o 0.
func apretada(ev: InputEvent) -> int:
	return ev.keycode if ev is InputEventKey and ev.pressed and not ev.echo else 0


## Dónde toca el suelo lo que señala el mouse.
func bajo_el_mouse(y := 0.0) -> Vector3:
	var m := _raiz.get_local_mouse_position() * Vector2(mundo.size) / _raiz.size
	var de := cam.project_ray_origin(m)
	var va := cam.project_ray_normal(m)
	if va.y > -.01:
		return Vector3.INF
	return de + va * ((y - de.y) / va.y)


## En qué lugar de la pantalla se ve un punto del campo.
func en_pantalla(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * _raiz.size / Vector2(mundo.size)


## Saca a todos para empezar de nuevo.
func vaciar() -> void:
	for g in gente:
		if is_instance_valid(g.m):
			g.m.queue_free()
	gente.clear()


func sacar(g: Dictionary) -> void:
	gente.erase(g)
	if is_instance_valid(g.m):
		g.m.queue_free()


## Las chispas de dos hojas que se cruzan.
func chispazo(en: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(.0022, .011, .0022)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffdf9a")
	b.material = mat
	var p := CPUParticles3D.new()
	p.mesh = b
	p.amount = 16
	p.lifetime = .25
	p.one_shot = true
	p.explosiveness = 1
	p.particle_flag_align_y = true
	p.spread = 180
	p.gravity = Vector3(0, -2, 0)
	p.initial_velocity_min = .3
	p.initial_velocity_max = 1.1
	p.emitting = false
	campo.add_child(p)
	p.position = en
	p.emitting = true
	p.finished.connect(p.queue_free)


## Un campo a medida: el mapa va por renglones, con las letras de Reglas.
func campo_libre(mapa: Array, terreno: String, hora: String, clima := "sol") -> void:
	Reglas._usar(mapa, terreno)
	Reglas.ESCENA = true
	Escenario.hora = hora
	Escenario.clima = clima
	esc = Escenario.new()
	campo.add_child(esc)
	fx = Efectos.new()
	campo.add_child(fx)


## Saca las plantas y las piedras de un rectángulo (x, z). Con solo_altas, deja el pasto.
func despejar(r: Rect2, solo_altas := 0) -> void:
	for n: MultiMeshInstance3D in esc.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := n.multimesh
		if solo_altas and mm.mesh and mm.mesh.get_aabb().size.y < .1:
			continue
		if solo_altas and mm.instance_count > 9000:
			continue
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var p := n.transform * t.origin
			if r.has_point(Vector2(p.x, p.z)):
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .0001), t.origin - Vector3(0, 5, 0)))


## Una franja de color pintada en el suelo, que sigue la pendiente.
func franja(x0: float, x1: float, z0: float, z1: float, color: Color) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(1, ceili((x1 - x0) / .4))
	var nz := maxi(1, ceili((z1 - z0) / .4))
	for j in nz:
		for i in nx:
			var p := []
			for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				p.append(piso(lerpf(x0, x1, q.x / nx), lerpf(z0, z1, q.y / nz)) + Vector3(0, .02, 0))
			for k: int in [0, 1, 2, 0, 2, 3]:
				s.add_vertex(p[k])
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	campo.add_child(m)
	return m


## Un cartel grande y fijo arriba, que cambia mientras se juega.
func cartel_vivo(alto := 96.0) -> Label:
	var l := _rotulo("", 46, Interfaz.DORADO, Interfaz.TITULOS)
	l.add_theme_color_override("font_outline_color", Color("140d09"))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = alto - 60
	return l


## Convierte la tarde en noche de luna.
func _anochecer(claro := 1.0) -> void:
	if not Opciones.alta():
		claro = 1.0
	for l: DirectionalLight3D in esc.find_children("*", "DirectionalLight3D", true, false):
		l.light_color = Color("9db8ea")
		l.light_energy = .34 * claro
		l.rotation_degrees = Vector3(-58, 35, 0)
	for w: WorldEnvironment in esc.find_children("*", "WorldEnvironment", true, false):
		var e := w.environment
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("0b1220")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("5f78ad")
		e.ambient_light_energy = .42 * claro
		e.fog_light_color = Color("0e1626")
		e.fog_density = .012
		e.volumetric_fog_enabled = false
		e.adjustment_saturation = .85
