extends "res://minijuegos/base.gd"
## Apuntar el cañón: dirección, elevación y fuego. La bala vuela de verdad y pega donde cae.

const Pueblo_ := preload("res://scripts/pueblo.gd")
const MAPA := ["..E......E..", ".H..HT.H..H.", "H.H......H.H", "H.H.HH.H.H.H", "HH.H.HXH.H.H", "............", "............", "............", "............", "............", "............"]
const EN_Z := 12.2  # dónde está la pieza
const V0 := 20.0
const G := 9.0
const BALAS := 5
const METROS := 3.5

var canon: Node3D
var giro := 0.0  # en grados; positivo, a la derecha
var alza := 5.0
var balas := BALAS
var estado_ := "apunta"  # apunta, vuela, mira
var falta := 0.0
var bala := {}
var viento := 0.0
var blancos: Array[Dictionary] = []
var vecinos_rotas := 0
var tiros: Array[Dictionary] = []
var marcas: Array[Node3D] = []
var escala: Escala
var aviso_blanco: PanelContainer
var texto_blanco: RichTextLabel
var guia: MeshInstance3D
var artilleros: Array[Dictionary] = []
var enemigos: Array[Dictionary] = []
var otro: Node3D
var clase := 0
var _alto := {}
var _vuelve := 0.0
var _girando := 0
var _alzando := 0


class Escala extends Control:
	## La elevación, con la marca de cada tiro anterior.
	var v := 5.0
	var antes: Array = []
	var letra: Font

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 150, size.y), Color("16100c", .9))
		draw_rect(Rect2(0, 0, 150, size.y), Color("8d6d38"), false, 1)
		draw_string(letra, Vector2(0, 26), "Elevación", HORIZONTAL_ALIGNMENT_CENTER, 150, 19, Color("f7e3b0"))
		for i in 17:
			var y := _y(i)
			draw_line(Vector2(48, y), Vector2(66 if i % 2 else 76, y), Color("b9a37c"), 2)
			if i % 2 == 0:
				draw_string(letra, Vector2(4, y + 6), str(i), HORIZONTAL_ALIGNMENT_RIGHT, 38, 17, Color("e8d9b8"))
		for i in antes.size():
			var y := _y(antes[i])
			draw_circle(Vector2(92, y), 10, Color("7a4b22"))
			draw_string(letra, Vector2(82, y + 6), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 16, Color.WHITE)
		var y := _y(v)
		draw_polygon([Vector2(78, y), Vector2(108, y - 11), Vector2(108, y + 11)], [Color("ffe08a")])
		draw_string(letra, Vector2(108, y + 7), "%.1f" % v, HORIZONTAL_ALIGNMENT_LEFT, 42, 19, Color("ffe08a"))

	func _y(x: float) -> float:
		return size.y - 18 - x / 16.0 * (size.y - 62)


func _init() -> void:
	titulo = "Apuntar el cañón"
	de_que_va = "Antes del asalto, tu cañón tiene [b]cinco balas[/b] para abrirle paso a la tropa. Vos elegís para dónde y cuánto levantar la boca: [b]más alto llega más lejos[/b]. Después de cada tiro queda dibujado por dónde fue la bala y te digo qué corregir. Cuidado con las casas de los vecinos."
	teclas = [["←   →", "Girar el cañón"], ["↑   ↓", "Subir o bajar la boca: más alto, más lejos"], ["Espacio", "¡Fuego!"], ["Shift", "Mover más despacio, para afinar"], ["Mouse", "Pasalo por un blanco para ver de qué sirve"]]


func armar() -> void:
	Reglas._usar(MAPA.duplicate(), "lomas")
	Reglas.DEFIENDE = 1
	Reglas.CIUDAD = "ciudad"
	Reglas.LUGAR = "salta"
	Escenario.hora = "mañana"
	Escenario.clima = "sol"
	esc = Escenario.new()
	campo.add_child(esc)
	fx = Efectos.new()
	campo.add_child(fx)
	despejar(Rect2(-5, 4, 10, 12), 1)
	canon = Figuras.canon_rodante()
	campo.add_child(canon)
	canon.position = piso(0, EN_Z)
	for x: Array in [[-.42, .1, "espera"], [.42, .15, "botafuego"], [-.42, .62, "espera"], [.45, .65, "espera"]]:
		artilleros.append(poner("S", 0, x[0], EN_Z + x[1], 180, x[2], 0, 2))
	for i in 10:  # los que van a entrar
		poner("I" if i % 3 else "F", 0, -3.4 - (i % 2) * .3 - (i / 2) * .1, EN_Z - 1.6 + (i / 2) * .36, 170, "quieto", 0, 1)
		poner("I", 0, 3.0 + (i % 2) * .3 + (i / 2) * .1, EN_Z - 1.4 + (i / 2) * .36, 190, "quieto", 0, 1)
	otro = Figuras.canon_rodante()
	campo.add_child(otro)
	escala = Escala.new()
	escala.letra = Interfaz.NEGRITA
	escala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(escala)
	escala.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	escala.offset_left = 26; escala.offset_right = 176
	escala.offset_top = -210; escala.offset_bottom = 210
	aviso_blanco = PanelContainer.new()
	aviso_blanco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(aviso_blanco)
	texto_blanco = _rico(330, 19)
	aviso_blanco.add_child(texto_blanco)
	aviso_blanco.visible = false
	for x: Array in [["←", "Izquierda", -1, 0], ["→", "Derecha", 1, 0], ["↑", "Más lejos", 0, 1], ["↓", "Más cerca", 0, -1]]:
		var b := boton_tecla(x[0], x[1], func(): _girando += x[2]; _alzando += x[3])
		b.button_up.connect(func(): _girando = 0; _alzando = 0)
	boton_tecla("Espacio", "¡Fuego!", fuego, Color("6a2a1c")).custom_minimum_size.x = 170
	guia = _punteado([], Color("ffe08a"))
	_poner_blancos()
	_camara(1.0)


func _poner_blancos() -> void:
	# Todo vuelve a estar sano
	for y in MAPA.size():
		if Reglas.MAPA[y] != MAPA[y]:
			var vieja: String = Reglas.MAPA[y]
			Reglas.MAPA[y] = MAPA[y]
			for x in 12:
				if vieja[x] != MAPA[y][x]:
					esc.edificar(Vector2i(x, y))
	for g in enemigos:
		if is_instance_valid(g.m):
			sacar(g)
	enemigos.clear()
	for b in blancos:
		b.rotulo.queue_free()
	blancos.clear()
	otro.position = piso(.5, -3.0)
	otro.rotation = Vector3.ZERO
	var en := func(x: int, y: int) -> Vector3: return Vector3(x - 5.5, 0, y - 5.0)
	for x: Array in [
		["Barricada", en.call(6, 4), Vector2i(6, 4), "Corta la calle del medio. Si la volteás, tu tropa entra derecho a la plaza en vez de amontonarse."],
		["Cañón realista", Vector3(.5, 0, -3.0), Vector2i(-1, -1), "Tira metralla por la calle. Si lo desmontás, no te barre la primera línea cuando entrás."],
		["Casa con tiradores", en.call(4, 3), Vector2i(4, 3), "Hay fusileros en la azotea. Si se viene abajo, dejan de tirarte desde arriba."],
		["Campanario", en.call(5, 1), Vector2i(5, 1), "El vigía ve toda tu tropa. Sin él, la guarnición no sabe por dónde entrás."]]:
		var l := _rotulo(x[0], 19, Color("ffe08a"), Interfaz.NEGRITA)
		l.add_theme_color_override("font_outline_color", Color("140d09"))
		l.add_theme_constant_override("outline_size", 8)
		hud.add_child(l)
		hud.move_child(l, 0)
		blancos.append({nombre = x[0], p = x[1], c = x[2], para = x[3], roto = false, rotulo = l})
	for i in 3:
		var g := poner("S", 1, .5 + [-.3, .3, .32][i], -3.0 + [-.1, -.05, -.45][i], 0, "espera", 0, 2)
		g.de = 1
		enemigos.append(g)
	for i in 3:
		var g := poner("F", 1, -1.5 + (i - 1) * .24, -1.85, 0, "apunta", 0, 2)
		g.sube = piso(-1.5, -2.0).y + Figuras.PISO_CASA
		g.de = 2
		enemigos.append(g)
	for i in 3:
		var g := poner("I", 1, .5 + (i - 1) * .27, -1.55, 0, "apunta", 0, 2)
		g.de = 0
		enemigos.append(g)


func comenzar() -> void:
	_poner_blancos()
	for m in marcas:
		m.queue_free()
	marcas.clear()
	tiros.clear()
	fx.limpiar()
	bala = {}
	balas = BALAS
	vecinos_rotas = 0
	giro = 0
	alza = 5
	estado_ = "apunta"
	clase = 0
	viento = 0.0 if nivel < 2 or practica else azar.randf_range(.5, 1.1) * (1 if azar.randf() < .5 else -1)
	escala.antes = []
	_tablero()
	if practica:
		dice("Primero la dirección. Con izquierda y derecha, llevá la línea amarilla hasta la barricada que cierra la calle del medio.")


# --- La puntería ---

func boca() -> Vector3:
	var a := deg_to_rad(giro)
	return canon.position + Vector3(sin(a), 0, -cos(a)) * .55 + Vector3(0, .33, 0)


func salida(g: float, e: float) -> Vector3:
	var a := deg_to_rad(g)
	var b := deg_to_rad(e)
	return Vector3(sin(a) * cos(b), sin(b), -cos(a) * cos(b)) * V0


func tecla(ev: InputEvent) -> void:
	if apretada(ev) in [KEY_SPACE, KEY_ENTER]:
		fuego()


func fuego() -> void:
	if not jugando or estado_ != "apunta" or balas <= 0 or practica and clase < 2:
		return
	estado_ = "vuela"
	if not practica:
		balas -= 1
	var error: float = [0.0, .10, .2][nivel] if not practica else 0.0
	bala = {p = boca(), v = salida(giro + azar.randf_range(-error, error), alza + azar.randf_range(-error, error)), camino = [], t = 0.0}
	son.tocar("canon")
	fx.canon(boca(), (bala.v as Vector3).normalized())
	var m := MeshInstance3D.new()
	m.mesh = Efectos._bala()
	campo.add_child(m)
	m.scale = Vector3.ONE * 1.6
	bala.m = m
	escala.antes.append(alza)
	# El retroceso
	var atras := Vector3(-sin(deg_to_rad(giro)), 0, cos(deg_to_rad(giro)))
	var t := canon.create_tween()
	t.tween_property(canon, "position", piso(0, EN_Z) + atras * .24, .09)
	t.tween_interval(1.2)
	t.tween_property(canon, "position", piso(0, EN_Z), 1.0)
	posar(artilleros, "recarga")
	dice("")
	_tablero()


## Un paso del vuelo. Devuelve true si pegó.
func _vuela(b: Dictionary, delta: float) -> bool:
	b.t += delta
	b.v += Vector3(viento, -G, 0) * delta
	var a: Vector3 = b.p
	b.p += b.v * delta
	b.camino.append(b.p)
	var p: Vector3 = b.p
	if p.y <= Escenario.altura(p.x, p.z):
		return true
	var c := Escenario.casilla(p)
	if Reglas.adentro(c) and Reglas.terreno(c) in ["H", "T", "X"]:
		var alto: float = {"H": .72, "T": 1.75, "X": .42}[Reglas.terreno(c)]
		var o := Vector2(p.x - floorf(p.x) - .5, p.z - floorf(p.z - .5) - 1.0)
		var ancho := .30 if Reglas.terreno(c) == "T" else .47
		if p.y < Escenario.altura(p.x, p.z) + alto and absf(o.x) < ancho:
			return true
	if absf(p.x - .5) < .3 and absf(p.z + 3.0) < .3 and p.y < .45 and not blancos[1].roto:
		return true
	# Las casas de atrás de la ciudad
	return p.z < -7.5 and p.y < .75 or p.z < -40 or a.y < -2


func _pego() -> void:
	var p: Vector3 = bala.p
	bala.m.queue_free()
	estado_ = "mira"
	falta = 2.6
	_dibujar_tiro(bala.camino)
	var c := Escenario.casilla(p)
	var cual := -1
	for i in blancos.size():
		if not blancos[i].roto and (blancos[i].c == c and Reglas.terreno(c) in ["H", "T", "X"]):
			cual = i
	if cual < 0 and not blancos[1].roto and Vector2(p.x - .5, p.z + 3.0).length() < .62:
		cual = 1
	if cual < 0 and not blancos[0].roto and absf(p.x - .5) < .5 and p.z < -.35 and p.z > -1.6:
		cual = 0
	fx.impacto(p, bala.v)
	son.tocar("canon", .2)
	var txt := ""
	if cual >= 0:
		_romper(cual)
		txt = ["¡Voló la barricada! La calle quedó abierta.", "¡Cañón desmontado!", "¡Se vino abajo la casa! No tiran más desde la azotea.", "¡Le diste al campanario!"][cual]
		gritar(["¡Barricada rota!", "¡Cañón desmontado!", "¡Casa volteada!", "¡Campanario!"][cual], Interfaz.VERDE, 1.6)
	elif Reglas.adentro(c) and Reglas.terreno(c) in ["H", "T"] or p.z < -7.0 and absf(p.x) < 10:
		vecinos_rotas += 1
		fx.nube(p + Vector3(0, .2, 0), 14, Color("c9b48c"), .6, 2.6, Vector3(0, 1.2, 0), 70, .8)
		son.tocar("derrumbe")
		gritar("Era la casa de un vecino", Interfaz.COLORADO, 1.6)
		txt = "Le pegaste a la casa de un vecino. " + _que_corregir(p)
	else:
		txt = _que_corregir(p)
	dice(txt)
	tiros.append({p = p, cual = cual})
	if practica and clase >= 2 and cual == 0:
		clase = 4
	_tablero()


func _romper(i: int) -> void:
	var b := blancos[i]
	b.roto = true
	son.tocar("derrumbe" if i != 0 else "barricada")
	if b.c.x >= 0:
		var f: String = Reglas.MAPA[b.c.y]
		Reglas.MAPA[b.c.y] = f.substr(0, b.c.x) + "S" + f.substr(b.c.x + 1)
		esc.edificar(b.c)
		fx.nube(b.p + Vector3(0, .3, 0), 24, Color("c9b48c"), .8, 3.2, Vector3(0, 1.4, 0), 80, .9)
		fx.terrones(b.p + Vector3(0, .4, 0), 30, 3.2, Color("a08a68"))
	else:
		var t := otro.create_tween()
		t.tween_property(otro, "rotation:z", .75, .25)
		t.parallel().tween_property(otro, "position:y", otro.position.y + .1, .25)
		fx.terrones(b.p + Vector3(0, .3, 0), 20, 2.4, Color("5a4030"))
	for g in enemigos:
		if g.de == i:
			if g.has("sube"):
				g.sube = piso(g.x, g.z).y + .15
			posar(g, "muere%d" % (azar.randi() % 4))


## Qué decirle al jugador: compara el tiro con el blanco al que más se parecía.
func _que_corregir(p: Vector3) -> String:
	var de := canon.position
	var mejor := {}
	var cuanto := 1e9
	var a := Vector2(p.x - de.x, p.z - de.z)
	for b in blancos:
		if b.roto:
			continue
		var v := Vector2(b.p.x - de.x, b.p.z - de.z)
		var x := absf(rad_to_deg(v.angle_to(a))) * 1.2 + absf(v.length() - a.length()) * .5
		if x < cuanto:
			cuanto = x
			mejor = b
	if mejor.is_empty():
		return ""
	var v := Vector2(mejor.p.x - de.x, mejor.p.z - de.z)
	var largo := (a.length() - v.length()) * METROS
	var costado := rad_to_deg(v.angle_to(a))
	var l := []
	if largo < -2:
		l.append("corto por %d metros: subí %s la boca." % [roundi(-largo), "un poco" if largo > -10 else "bastante"])
	elif largo > 2:
		l.append("largo por %d metros: bajá %s la boca." % [roundi(largo), "un poco" if largo < 10 else "bastante"])
	if absf(costado) > 1.1:
		l.append("se fue a la %s: girá un poco a la %s." % (["derecha", "izquierda"] if costado > 0 else ["izquierda", "derecha"]))
	if l.is_empty():
		l.append("¡Uh, por nada! Casi igual, apenas corregido.")
	return "Para %s: %s" % [["la barricada", "el cañón realista", "la casa con tiradores", "el campanario"][blancos.find(mejor)], " También ".join(l)]


# --- Lo que se dibuja ---

func _punteado(puntos: Array, color: Color, tam := .035) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	campo.add_child(m)
	_puntear(m, puntos, tam)
	return m


func _puntear(m: MeshInstance3D, puntos: Array, tam := .035) -> void:
	if puntos.is_empty():
		return
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in puntos:
		var v := [Vector3(tam, 0, 0), Vector3(-tam, 0, 0), Vector3(0, tam, 0), Vector3(0, -tam, 0), Vector3(0, 0, tam), Vector3(0, 0, -tam)]
		for k: int in [0, 2, 4, 4, 2, 1, 1, 2, 5, 5, 2, 0, 4, 3, 0, 1, 3, 4, 5, 3, 1, 0, 3, 5]:
			s.add_vertex(p + v[k])
	m.mesh = s.commit()


func _dibujar_tiro(camino: Array) -> void:
	for m in marcas:
		if m is MeshInstance3D and m.material_override is StandardMaterial3D:
			m.material_override.albedo_color.a *= .4
	var l := []
	var cada := 5
	for i in range(0, camino.size(), cada):
		l.append(camino[i])
	marcas.append(_punteado(l, Color(1, .95, .8, .85), .03))
	var fin_: Vector3 = camino[-1]
	var n := Label3D.new()
	n.text = str(escala.antes.size())
	n.font = Interfaz.NEGRITA
	n.font_size = 64
	n.outline_size = 18
	n.modulate = Color("ffe08a")
	n.pixel_size = .006
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	campo.add_child(n)
	n.position = fin_ + Vector3(0, .3, 0)
	marcas.append(n)


func _tablero() -> void:
	var l := ""
	for b in blancos:
		l += "\n%s %s" % ["[color=#9be86a]✓[/color]" if b.roto else "[color=#b9a37c]○[/color]", b.nombre]
	estado("Balas: [b]%s[/b]%s\nCasas de vecinos rotas: [b]%d[/b]%s" % ["● ".repeat(balas) + "○ ".repeat(BALAS - balas) if not practica else "de práctica",
		"" if viento == 0 else "\nViento: [b]%s[/b]" % ("hacia la derecha  →" if viento > 0 else "hacia la izquierda  ←"), vecinos_rotas, l])


func _aprieta(l: Array) -> bool:
	return l.any(func(k): return Input.is_physical_key_pressed(k))


func paso(delta: float) -> void:
	match estado_:
		"apunta":
			var fino := .3 if _aprieta([KEY_SHIFT]) else 1.0
			var x := float(_aprieta([KEY_RIGHT, KEY_D])) - float(_aprieta([KEY_LEFT, KEY_A])) + _girando
			var y := float(_aprieta([KEY_UP, KEY_W])) - float(_aprieta([KEY_DOWN, KEY_S])) + _alzando
			giro = clampf(giro + x * 5.5 * delta * fino, -20, 20)
			alza = clampf(alza + y * 3.2 * delta * fino, 0, 16)
			if practica:
				_ensenar()
		"vuela":
			for i in 2:
				if _vuela(bala, minf(delta, .05) / 2):
					_pego()
					break
			if estado_ == "vuela":
				bala.m.position = bala.p
		"mira":
			falta -= delta
			if falta <= 0:
				estado_ = "apunta"
				posar(artilleros[1], "botafuego")
				for i: int in [0, 2, 3]:
					posar(artilleros[i], "espera")
				_seguir_o_terminar()
	_camara(delta)
	canon.rotation.y = PI - deg_to_rad(giro)
	canon.get_meta("cuna").rotation.x = -deg_to_rad(alza) * .55
	escala.v = alza
	escala.queue_redraw()
	guia.visible = estado_ == "apunta"
	if guia.visible:
		var l := []
		var a := deg_to_rad(giro)
		for i in 46:
			var d := .9 + i * .25
			var p := canon.position + Vector3(sin(a), 0, -cos(a)) * d
			p.y = piso(p.x, p.z).y + .04
			l.append(p)
		if nivel == 0 or practica:  # la primera mitad del vuelo
			var b := {p = boca(), v = salida(giro, alza), camino = [], t = 0.0}
			while not _vuela(b, 1 / 60.0) and b.t < salida(giro, alza).y / G * 1.15:
				if b.camino.size() % 5 == 0:
					l.append(b.p)
		_puntear(guia, l, .022)


func _process(delta: float) -> void:
	super(delta)
	if pausado or blancos.is_empty():
		return
	var señala := -1
	var m := _raiz.get_local_mouse_position()
	for i in blancos.size():
		var b := blancos[i]
		var alto: float = [.5, 1.05, 1.2, 1.9][i]
		var p := en_pantalla(b.p + Vector3(0, alto + .1, 0))
		b.rotulo.visible = jugando and not b.roto and estado_ == "apunta" and not cam.is_position_behind(b.p)
		b.rotulo.position = p - Vector2(b.rotulo.size.x / 2, 26)
		var pie := en_pantalla(b.p)
		if b.rotulo.visible and Rect2(pie.x - 45, p.y - 30, 90, pie.y - p.y + 44).has_point(m):
			señala = i
	aviso_blanco.visible = señala >= 0
	if señala >= 0:
		texto_blanco.text = "[color=#f7e3b0][b]%s[/b][/color]\n%s" % [blancos[señala].nombre, blancos[señala].para]
		aviso_blanco.reset_size()
		aviso_blanco.position = m + Vector2(26, 18)


func _camara(delta: float) -> void:
	var a := deg_to_rad(giro) * .8
	var d := Vector3(sin(a), 0, -cos(a))
	var de := canon.position + -d * 2.25 + Vector3(0, 1.2, 0)
	var mira := canon.position + d * 8 + Vector3(0, .02, 0)
	var fov := 33.0
	if estado_ == "vuela" and bala.t > .12 or estado_ == "mira":
		# Acompaña a la bala hasta donde pega
		var p: Vector3 = bala.p
		var c := Vector3(clampf(p.x, -9, 9), piso(clampf(p.x, -9, 9), maxf(p.z, -7)).y, clampf(p.z, -7, 9))
		de = Vector3(c.x * .8, c.y + 2.0, c.z + 4.6)
		mira = c + Vector3(0, .35, 0)
		fov = 36
	if _plano.is_empty():
		mirar(1, de, mira, Vector3.INF, Vector3.INF, fov)
	var k := 1 - exp(-(3.4 if estado_ != "apunta" else 4.5) * delta) if delta < 1 else 1.0
	_plano.de = _plano.de.lerp(de, k); _plano.de2 = _plano.de
	_plano.a = _plano.a.lerp(mira, k); _plano.a2 = _plano.a
	_plano.fov = lerpf(_plano.fov, fov, k)


func _seguir_o_terminar() -> void:
	if practica:
		if clase == 4:
			dice("Eso es todo: apuntar, tirar, mirar dónde cae y corregir. Ahora en serio, con cinco balas.")
			estado_ = "fin"
			await get_tree().create_timer(3.0, false).timeout
			if jugando and practica:
				largar(false)
		else:
			clase = 3
		return
	var rotos := blancos.filter(func(b): return b.roto).size()
	if balas > 0 and rotos < blancos.size():
		return
	estado_ = "fin"
	var gano := rotos >= 3 or rotos == 2 and vecinos_rotas == 0
	var l := []
	for b in blancos:
		l.append("%s [b]%s[/b]: %s" % ["[color=#9be86a]✓[/color]" if b.roto else "[color=#ff8a6d]✗[/color]", b.nombre, "fuera de combate" if b.roto else "sigue en pie"])
	l.append("Casas de vecinos rotas: [b]%d[/b]" % vecinos_rotas)
	logro = {rotos = blancos.filter(func(b): return b.roto).map(func(b): return b.nombre), casas = vecinos_rotas}
	fin(gano, "Camino abierto" if gano else "La ciudad sigue cerrada", "\n".join(l),
		"cada cosa que rompés cambia el asalto: menos tiros al entrar, una calle libre o el cañón callado. Las casas de vecinos rotas te bajan el apoyo del pueblo.", .4)


## Con qué elevación se le pega a un punto. Lo usa la práctica.
func alza_para(b: Vector3, alto := .2) -> float:
	var e := 0.0
	var d := Vector2(b.x - canon.position.x, b.z - canon.position.z).length() - .55
	while e < 16:
		var v := salida(0, e)
		var t := d / -v.z
		if boca().y + v.y * t - G * t * t / 2 >= piso(b.x, b.z).y + alto:
			return e
		e += .1
	return 16


func giro_para(b: Vector3) -> float:
	return rad_to_deg(atan2(b.x - canon.position.x, canon.position.z - b.z))


func _ensenar() -> void:
	var b: Vector3 = blancos[0].p
	match clase:
		0:
			encender(["←", "→"])
			if absf(giro - giro_para(b)) < .6:
				clase = 1
		1:
			var e := alza_para(b)
			dice("Bien. Ahora la distancia: cuanto más alto apunta la boca, más lejos cae. Para esa barricada, poné la elevación cerca de %.1f." % e)
			encender(["↑", "↓"])
			if absf(alza - e) < .35:
				clase = 2
				dice("Justo. ¡Fuego con Espacio! Y fijate por dónde va la bala.")
		2:
			encender(["Espacio"])
		3:
			encender([])
