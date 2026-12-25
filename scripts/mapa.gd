extends Node2D
## El mapa de la campaña: se mira, se elige adónde ir y se maneja la tropa.
## Las cuentas están en campania.gd; el dibujo de fondo sale de herramientas/dibujar_mapa.py.

const Campania := preload("res://scripts/campania.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Creditos := preload("res://scripts/creditos.gd")
const BATALLA := "res://escenas/batalla.tscn"
const MENU := "res://escenas/menu.tscn"

## Los mismos números que en dibujar_mapa.py: oeste, norte, este, sur, y píxeles por grado.
const OESTE := -84.0
const NORTE := -9.0
const PPG := 68.0
const DETALLE_OESTE := -69.5
const DETALLE_NORTE := -20.6
const PPG_DETALLE := 190.0

const REGIONES := {
	2: {nombre = "Alto Perú", en = Vector2(-65.3, -16.6)}, 3: {nombre = "Perú", en = Vector2(-76.0, -16.4)},
	4: {nombre = "Chile", en = Vector2(-74.2, -31.5)}, 5: {nombre = "Cuyo", en = Vector2(-67.9, -34.6)},
	6: {nombre = "La Rioja y Catamarca", en = Vector2(-67.2, -29.0)},
}
## Ciudades que se ven pero todavía no se pueden visitar.
const LEJANAS := {
	"Tupiza": Vector2(-65.72, -21.44), "Tarija": Vector2(-64.73, -21.53), "Potosí": Vector2(-65.75, -19.58), "Chuquisaca": Vector2(-65.26, -19.04),
	"La Paz": Vector2(-68.13, -16.5), "Cuzco": Vector2(-71.97, -13.52), "Lima": Vector2(-77.04, -12.05), "Catamarca": Vector2(-65.78, -28.47),
	"La Rioja": Vector2(-66.86, -29.41), "San Juan": Vector2(-68.54, -31.54), "Mendoza": Vector2(-68.84, -32.89), "San Luis": Vector2(-66.34, -33.3),
	"Santiago": Vector2(-70.65, -33.45), "Valparaíso": Vector2(-71.62, -33.05), "Copiapó": Vector2(-70.33, -27.37),
}
## Las que llevan nombre cuando se ve el mapa entero.
const GRANDES := ["Potosí", "La Paz", "Cuzco", "Lima", "Mendoza", "Santiago"]
const FUTUROS := [
	["humahuaca", "Tupiza", "Potosí", "Chuquisaca"], ["oran", "Tarija", "Tupiza"], ["Potosí", "La Paz", "Cuzco", "Lima"],
	["tucuman", "Catamarca", "La Rioja", "San Juan", "Mendoza", "Santiago", "Valparaíso"], ["San Luis", "Mendoza"],
]
const ZONAS := {"frontera": ["Frontera", Interfaz.COLORADO], "cercana": ["Zona cercana", Interfaz.NARANJA], "retaguardia": ["Retaguardia", Interfaz.VERDE]}
const ANCHO_PANEL := 408
const AYUDA := "[b]Viajar:[/b] hacé clic en un lugar vecino del mapa, o elegilo en el panel. Cada camino lleva unos días y puede pasar algo.
[b]Partidas:[/b] las marcas con sables son bandidos o realistas que se sabe que andan por ahí. Si tomás ese camino, te los cruzás.
[b]Expediciones:[/b] desde un lugar con realistas cerca podés salir a buscar pelea. Pasan los días hasta que ocurre algo; después de cada pelea, y cada 10 días sin novedad, elegís si seguís o volvés. Los heridos se reincorporan al volver. Con un general podés entrar en territorio realista desde Humahuaca y Orán: hay más peligro y mejor botín.
[b]Pelear:[/b] una victoria paga 2 pesos por cada hombre que tenía el rival, 3 en territorio realista y 6 por una caravana. Las bajas quedan: si ganás se cura la mitad de los caídos; si no, un cuarto.
[b]Reclutar:[/b] en cada lugar hay voluntarios, que se renuevan a los 30 días. En «Tu tropa» sumás hombres y armás unidades. Con un general, en las ciudades también hay caballería, que descubre las emboscadas, y cañones, que se pierden si huyen o perdés la batalla.
[b]Contratos:[/b] al firmar con un general tenés 120 días para ganar 3 batallas contra 80 hombres o más. Al cumplirlo cobrás 300 pesos y ascendés. Después firmás otro con cualquiera de los dos, en su ciudad, y cobrás 600 pesos para la tropa. Si se vence, no ascendés y el siguiente viene sin esos 600, aunque el general te completa la tropa hasta 100 hombres.
[b]Descansar:[/b] con 6 escaramuzas, 3 batallas o 30 días sin descansar, la tropa pelea con la moral baja. Tres días de descanso la recuperan.
[b]El objetivo:[/b] juntar 50 hombres, presentarte ante Güemes, en Salta, o ante Belgrano, en Tucumán, y cumplir tres contratos para volver a ser coronel.
[b]Mapa:[/b] rueda para acercar, arrastrar para moverlo, M para verlo entero. La partida se guarda sola en cada lugar. Además podés guardar hasta 3 partidas aparte, desde el botón de arriba o la pausa."

var ui: Interfaz
var son: Sonidos
var zoom := 2.2
var centro := Vector2.ZERO  # del mapa, en píxeles de la imagen
var viajando := false
var velocidad := 1.0  # la usan las pruebas
var dibujo: Control
var aviso: Label
var _todo: Sprite2D
var _detalle: Sprite2D
var _regiones: Image
var _rutas: Array[PackedVector2Array] = []
var _marca := Vector2.ZERO
var _encima := ""  # lugar bajo el mouse
var _region := 0
var _mouse := Vector2(-1, -1)
var _arrastra := false
var _corrio := 0.0
var _t := 0.0
var _estado := {}
var _panel: PanelContainer
var _tropa: HBoxContainer
var _vuelo: Tween
var _jinete: MeshInstance3D
var _vista: SubViewport
var _al_oeste := false  # hacia dónde mira el jinete


func _ready() -> void:
	if Campania.e.is_empty() and not Campania.cargar():
		Campania.nueva("normal")
	Campania.dado.randomize()
	RenderingServer.set_default_clear_color(Color("1c1712"))
	_todo = Sprite2D.new()
	_todo.texture = preload("res://imagenes/mapa.jpg")
	_todo.centered = false
	add_child(_todo)
	_detalle = Sprite2D.new()
	_detalle.texture = preload("res://imagenes/mapa-norte.webp")
	_detalle.centered = false
	add_child(_detalle)
	_regiones = preload("res://imagenes/regiones.png").get_image()
	var capa := CanvasLayer.new()
	add_child(capa)
	dibujo = Control.new()
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(dibujo)
	dibujo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dibujo.draw.connect(_dibujar)
	son = Sonidos.new()
	add_child(son)
	ui = Interfaz.new()
	ui.solo_carteles = true
	ui.layer = 2
	ui.sonar.connect(son.tocar)
	add_child(ui)
	for k: String in Opciones.valores:
		Opciones.aplicar(k, son, get_window())
	for c: Dictionary in Campania.CAMINOS:
		_rutas.append(_curva(c))
	_armar_jinete()
	_armar_paneles()
	_marca = _lugar(Campania.e.lugar)
	if Campania.e.expedicion:
		# Se vuelve de una pelea, o se cargó una partida en plena expedición
		viajando = true
		_marca = _afuera()
	_encuadrar(false)
	actualizar()
	_novedad()


# --- Dónde está cada cosa ---

## De longitud y latitud a píxeles de la imagen (proyección de Mercator).
static func punto(g: Vector2) -> Vector2:
	return Vector2(g.x - OESTE, _merc(NORTE) - _merc(g.y)) * PPG


static func _merc(lat: float) -> float:
	return rad_to_deg(asinh(tan(deg_to_rad(lat))))


static func _lugar(k: String) -> Vector2:
	var l: Dictionary = Campania.LUGARES[k]
	return punto(Vector2(l.lon, l.lat))


static func _donde(k: String) -> Vector2:
	return _lugar(k) if Campania.LUGARES.has(k) else punto(LEJANAS[k])


func a_pantalla(p: Vector2) -> Vector2:
	return (p - centro) * zoom + _medio()


func a_mapa(p: Vector2) -> Vector2:
	return (p - _medio()) / zoom + centro


## El centro de lo que se ve del mapa, sin contar el panel de la derecha.
func _medio() -> Vector2:
	var v := get_viewport_rect().size
	return Vector2((v.x - ANCHO_PANEL) / 2, v.y / 2)


## El camino como una línea suave que pasa por todos sus puntos.
static func _curva(c: Dictionary) -> PackedVector2Array:
	var p: Array[Vector2] = [_lugar(c.a)]
	for g: Vector2 in c.por:
		p.append(punto(g))
	p.append(_lugar(c.b))
	var r := PackedVector2Array()
	for i in p.size() - 1:
		for k in 10:
			r.append(p[i].cubic_interpolate(p[i + 1], p[maxi(0, i - 1)], p[mini(p.size() - 1, i + 2)], k / 10.0))
	r.append(p[-1])
	return r


## Un punto de la ruta, con t de 0 a 1.
static func sobre(r: PackedVector2Array, t: float) -> Vector2:
	var total := 0.0
	for i in r.size() - 1:
		total += r[i].distance_to(r[i + 1])
	var falta := clampf(t, 0, 1) * total
	for i in r.size() - 1:
		var d := r[i].distance_to(r[i + 1])
		if falta <= d:
			return r[i].lerp(r[i + 1], falta / maxf(d, .0001))
		falta -= d
	return r[-1]


# --- Cámara ---

func _encuadrar(entero: bool) -> void:
	var a := punto(Vector2(-79.5, -10.5)) if entero else punto(Vector2(-67.7, -21.4 if Campania.e.expedicion.get("zona") == "territorio" else -22.7))
	var b := punto(Vector2(-60.5, -37.5)) if entero else punto(Vector2(-63.3, -27.3))
	var v := get_viewport_rect().size - Vector2(ANCHO_PANEL, 0)
	var z := minf(v.x / (b.x - a.x), v.y / (b.y - a.y))
	if _vuelo:
		_vuelo.kill()
	if centro == Vector2.ZERO:
		zoom = z
		centro = (a + b) / 2
		return
	_vuelo = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_vuelo.tween_property(self, "zoom", z, .7)
	_vuelo.tween_property(self, "centro", (a + b) / 2, .7)


func _acercar(k: float, en: Vector2) -> void:
	if _vuelo:
		_vuelo.kill()
	var antes := a_mapa(en)
	zoom = clampf(zoom * k, .42, 5.0)
	centro += antes - a_mapa(en)


func _process(delta: float) -> void:
	_t += delta
	_jinete.mesh = Figuras.montado(0, 1, "marcha" if viajando and not ui.hay_cartel() else "quieto", fmod(_t * 1.7, 1.0))
	var tam := _todo.texture.get_size()
	centro = centro.clamp(Vector2.ZERO, tam)
	_todo.scale = Vector2.ONE * zoom
	_todo.position = a_pantalla(Vector2.ZERO)
	_detalle.scale = Vector2.ONE * zoom * PPG / PPG_DETALLE
	_detalle.position = a_pantalla(punto(Vector2(DETALLE_OESTE, DETALLE_NORTE)))
	_mirar()
	dibujo.queue_redraw()


func _mirar() -> void:
	_encima = ""
	_region = 0
	if viajando or ui.hay_cartel() or get_viewport().gui_get_hovered_control() != null:
		return
	var m := _mouse
	var cerca := 34.0
	for k: String in Campania.LUGARES:
		var d := a_pantalla(_lugar(k)).distance_to(m)
		if d < cerca:
			cerca = d
			_encima = k
	if _encima == "":
		var p := Vector2i(a_mapa(m) / 4)
		if Rect2i(Vector2i.ZERO, _regiones.get_size()).has_point(p):
			_region = roundi(_regiones.get_pixelv(p).r8)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_mouse = ev.position


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_ESCAPE:
				if ui.hay_cartel():
					if not viajando:
						ui.cerrar_cartel()
						_carta()
				else:
					_pausar()
			KEY_M: _ver_todo()
			KEY_F11: _opcion("completa", not Opciones.valores.completa)
	if ui.hay_cartel():
		_arrastra = false
		return
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if ev.pressed: _acercar(1.12, ev.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if ev.pressed: _acercar(1 / 1.12, ev.position)
			MOUSE_BUTTON_LEFT:
				if ev.pressed:
					_arrastra = true
					_corrio = 0
				elif _arrastra:
					_arrastra = false
					if _corrio < 8:
						_mirar()
						_clic()
	elif ev is InputEventMouseMotion and _arrastra:
		_corrio += ev.relative.length()
		if _corrio >= 8:
			if _vuelo:
				_vuelo.kill()
			centro -= ev.relative / zoom


func _clic() -> void:
	if viajando:
		return
	if _encima:
		if _encima == Campania.e.lugar:
			return
		for s: Array in Campania.salidas(Campania.e.lugar):
			if s[1] == _encima:
				_confirmar(s[0])
				return
		avisar("%s no está a un tramo de %s: andá de a un lugar por vez" % [Campania.LUGARES[_encima].nombre, Campania.LUGARES[Campania.e.lugar].nombre])
	elif REGIONES.has(_region):
		son.tocar("clic")
		avisar("%s: región sin desarrollar todavía" % REGIONES[_region].nombre)


func _ver_todo() -> void:
	_encuadrar(zoom > 1.2)


# --- Dibujo ---

func _dibujar() -> void:
	var lejos := zoom < 1.2
	var k := clampf(zoom / 2.4, .45, 1.35)
	_dibujar_lejanas(lejos)
	for i in _rutas.size():
		_dibujar_ruta(i, k)
	for p: Dictionary in Campania.e.partidas:
		if not lejos and not (viajando and Campania.viaje.get("camino", -1) == p.camino):
			_dibujar_partida(p, k)
	var vecinos := {}
	for s: Array in Campania.salidas(Campania.e.lugar):
		vecinos[s[1]] = true
	for q: String in Campania.LUGARES:
		if lejos:
			# De lejos no entran los dibujos: un punto para cada uno
			var c := a_pantalla(_lugar(q))
			dibujo.draw_circle(c, 5 if Campania.LUGARES[q].ciudad else 3.5, Color("2a1c12"))
			dibujo.draw_circle(c, 3.5 if Campania.LUGARES[q].ciudad else 2.2, Color("fff0c4"))
		else:
			_dibujar_lugar(q, k, vecinos.has(q) and not viajando)
	if lejos:
		_texto(a_pantalla(punto(Vector2(-61.0, -24.6))), "Norte", 34, Color("ffe680"), Interfaz.TITULOS)
	_dibujar_marca(k)
	for id: int in REGIONES:
		var r: Dictionary = REGIONES[id]
		var c := Color("f4e3bd") if id == _region else Color("e6d3ab", .92)
		var p := a_pantalla(punto(r.en))
		_texto(p, r.nombre, clampi(int(34 * sqrt(zoom)), 24, 46), c, Interfaz.TITULOS)
		_texto(p + Vector2(0, clampf(24 * sqrt(zoom), 18, 32)), "(sin desarrollar)", clampi(int(20 * sqrt(zoom)), 16, 24), Color(c, c.a * .85), Interfaz.TEXTO)


func _texto(p: Vector2, t: String, tam: int, c: Color, fuente: Font, lado := 0) -> void:
	var a := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var o := p + Vector2([-a / 2, 0.0, -a][lado], tam * .35)  # centrado, a la derecha o a la izquierda del punto
	dibujo.draw_string_outline(fuente, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 7, Color("22160e", c.a * .85))
	dibujo.draw_string(fuente, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)


func _dibujar_lejanas(lejos: bool) -> void:
	for f: Array in FUTUROS:
		for i in f.size() - 1:
			dibujo.draw_dashed_line(a_pantalla(_donde(f[i])), a_pantalla(_donde(f[i + 1])), Color("3b281a", .55), 2.0, 7.0)
	for n: String in LEJANAS:
		var p := a_pantalla(punto(LEJANAS[n]))
		dibujo.draw_circle(p, 5, Color("2a1c12", .8))
		dibujo.draw_circle(p, 3, Color("b7a685"))
		if not lejos or n in GRANDES:
			_texto(p + Vector2(0, 17), n, 16 if lejos else 19, Color("cdbd9b", .85), Interfaz.TEXTO)


func _dibujar_ruta(i: int, k: float) -> void:
	var r := PackedVector2Array()
	for p in _rutas[i]:
		r.append(a_pantalla(p))
	var c: Dictionary = Campania.CAMINOS[i]
	var aca: bool = c.a == Campania.e.lugar or c.b == Campania.e.lugar
	dibujo.draw_polyline(r, Color("2b1a0f", .75), 8 * k, true)
	dibujo.draw_polyline(r, Color("f3dfa8") if aca else Color("cfa972"), 4 * k, true)
	if aca and not viajando:
		var otro: String = c.b if c.a == Campania.e.lugar else c.a
		if otro == _encima:
			dibujo.draw_polyline(r, Color("fff3c4"), 6 * k, true)
		var p := a_pantalla(sobre(_rutas[i], .5))
		if zoom > 1.2 and Campania.partida_en(i).is_empty():
			_texto(p + Vector2(34 * k, 0), _dias(c.dias), 19, Color("fff0c4"), Interfaz.NEGRITA)


static func _dias(n: int) -> String:
	return "1 día" if n == 1 else "%d días" % n


func _dibujar_partida(d: Dictionary, k: float) -> void:
	var c: Dictionary = Campania.CAMINOS[d.camino]
	var p := a_pantalla(sobre(_rutas[d.camino], .52 if c.a == Campania.e.lugar else .48))
	var r := 17 * maxf(k, .7)
	dibujo.draw_circle(p + Vector2(1, 2), r + 2, Color(0, 0, 0, .35))
	dibujo.draw_circle(p, r + 1.5, Color("f0d9a0"))
	dibujo.draw_circle(p, r, Color("6d4a2c") if d.clase == "bandidos" else Interfaz.ROJO)
	dibujo.draw_texture_rect(Interfaz.ICONOS.choque, Rect2(p - Vector2.ONE * r * .72, Vector2.ONE * r * 1.44), false)
	if not viajando and not ui.hay_cartel() and _mouse.distance_to(p) < r + 4:
		_texto(p + Vector2(0, -r - 14), Campania.rumor(d), 20, Color("ffe9b8"), Interfaz.NEGRITA)


func _dibujar_lugar(q: String, k: float, vecino: bool) -> void:
	var l: Dictionary = Campania.LUGARES[q]
	var p := a_pantalla(_lugar(q))
	var aca: bool = q == Campania.e.lugar and not viajando
	var radio := (25.0 if l.ciudad else 18.0) * k
	if aca or vecino:
		var late := 1 + .07 * sin(_t * 3.5) if vecino else 1.0
		var col := Color("ffe680") if aca else (Color("fff6d8") if q == _encima else Color("fff0c4", .65))
		dibujo.draw_set_transform(p + Vector2(0, 3 * k), 0, Vector2(1, .62) * late)
		dibujo.draw_circle(Vector2.ZERO, radio * 1.35, Color(col, .22))
		dibujo.draw_arc(Vector2.ZERO, radio * 1.35, 0, TAU, 40, col, 2.5, true)
		dibujo.draw_set_transform(Vector2.ZERO)
	if l.ciudad:
		_casa(p + Vector2(-17, 1) * k, 13 * k, 8 * k)
		_casa(p + Vector2(15, 0) * k, 14 * k, 8 * k)
		_iglesia(p + Vector2(0, 3) * k, k)
		_casa(p + Vector2(-11, 11) * k, 14 * k, 8 * k)
		_casa(p + Vector2(12, 11) * k, 13 * k, 7 * k)
	else:
		_casa(p + Vector2(-8, 0) * k, 13 * k, 8 * k)
		_casa(p + Vector2(8, 1) * k, 12 * k, 7 * k)
		_casa(p + Vector2(0, 8) * k, 14 * k, 8 * k)
	var tam := int((27 if l.ciudad else 21) * clampf(k, .62, 1.1))
	var lado := p + Vector2((34 if l.ciudad else 24) * k * l.lado, -2 * k)
	_texto(lado, l.nombre, tam, Color("ffe680") if aca else Color("fff4d6"), Interfaz.TITULOS, l.lado)
	if l.has("jefe"):
		_texto(lado + Vector2(0, tam * .9), l.jefe, int(tam * .7), Color("a9d3f2"), Interfaz.NEGRITA, l.lado)


## Una casita: p es el medio de la base, w el ancho y h la pared.
func _casa(p: Vector2, w: float, h: float) -> void:
	var b := Rect2(p.x - w / 2, p.y - h, w, h)
	dibujo.draw_rect(Rect2(b.position + Vector2(w * .12, h * .3), b.size), Color(0, 0, 0, .3))
	dibujo.draw_rect(b, Color("f0e4c8"))
	dibujo.draw_rect(Rect2(b.position.x + w * .6, b.position.y, w * .4, h), Color("cdb994"))
	dibujo.draw_rect(Rect2(p.x - w * .28, p.y - h * .62, w * .17, h * .62), Color("4a2f1c"))
	dibujo.draw_colored_polygon(PackedVector2Array([b.position + Vector2(-w * .1, 0), b.position + Vector2(w * .14, -h * .62), b.position + Vector2(w * .86, -h * .62), b.position + Vector2(w * 1.1, 0)]), Color("b4552f"))
	dibujo.draw_line(b.position + Vector2(-w * .1, 0), b.position + Vector2(w * 1.1, 0), Color("6b2d18"), 1.0)


func _iglesia(p: Vector2, k: float) -> void:
	_casa(p + Vector2(4, 0) * k, 18 * k, 13 * k)
	var t := Rect2(p.x - 10 * k, p.y - 26 * k, 9 * k, 26 * k)
	dibujo.draw_rect(t, Color("f7edd6"))
	dibujo.draw_rect(Rect2(t.position.x + 6 * k, t.position.y, 3 * k, t.size.y), Color("cdb994"))
	dibujo.draw_rect(Rect2(t.position + Vector2(2.6, 4) * k, Vector2(3, 5) * k), Color("4a2f1c"))
	var a := t.position + Vector2(4.5 * k, 0)
	dibujo.draw_colored_polygon(PackedVector2Array([a + Vector2(-5.5, 0) * k, a + Vector2(0, -8) * k, a + Vector2(5.5, 0) * k]), Color("b4552f"))
	dibujo.draw_line(a + Vector2(0, -8) * k, a + Vector2(0, -14) * k, Color("3a2415"), 1.5)
	dibujo.draw_line(a + Vector2(-2, -12) * k, a + Vector2(2, -12) * k, Color("3a2415"), 1.5)


## El jinete es el mismo modelo de la batalla, visto de costado y dibujado sobre el mapa.
func _armar_jinete() -> void:
	_vista = SubViewport.new()
	_vista.size = Vector2i(256, 256)
	_vista.transparent_bg = true
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_4X
	add_child(_vista)
	_jinete = MeshInstance3D.new()
	_jinete.mesh = Figuras.montado(0, 1)
	_vista.add_child(_jinete)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.0
	_vista.add_child(cam)
	cam.look_at_from_position(Vector3(-3, 1.9, 1.1), Vector3(0, .86, 0))
	var luz := DirectionalLight3D.new()
	luz.light_energy = 1.3
	_vista.add_child(luz)
	luz.look_at_from_position(Vector3(-2, 3, 1.5), Vector3.ZERO)
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color(0, 0, 0, 0)
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color("fff0d8")
	a.ambient_light_energy = .7
	cam.environment = a


## La tropa del jugador: su jinete, con una bandera chica celeste, blanca y celeste.
func _dibujar_marca(k: float) -> void:
	k = maxf(k, .6)
	var l: Dictionary = Campania.LUGARES[Campania.e.lugar]
	var p := a_pantalla(_marca) + (Vector2(-36 * l.lado, 14) * k if not viajando else Vector2.ZERO)
	var hacia := -1.0 if _al_oeste else 1.0
	dibujo.draw_set_transform(p, 0, Vector2(1, .4))
	dibujo.draw_circle(Vector2.ZERO, 17 * k, Color(0, 0, 0, .35))
	dibujo.draw_set_transform(p, 0, Vector2(hacia, 1) * k)
	var asta := Vector2(-6, -18)
	dibujo.draw_line(asta, asta + Vector2(0, -38), Color("2a190e"), 3)
	dibujo.draw_line(asta, asta + Vector2(0, -38), Color("a87442"), 1.5)
	for f in 3:
		var arriba := PackedVector2Array()
		var abajo := PackedVector2Array()
		for i in 7:
			var x := i / 6.0
			var onda := sin(_t * 5 - x * 5) * 1.8 * x
			arriba.append(asta + Vector2(-x * 20, -37 + f * 4.5 + onda))
			abajo.append(asta + Vector2(-x * 20, -32.5 + f * 4.5 + onda))
		abajo.reverse()
		dibujo.draw_colored_polygon(arriba + abajo, Color("7db4dc") if f != 1 else Color("fbf8ee"))
	dibujo.draw_texture_rect(_vista.get_texture(), Rect2(-34, -61, 68, 68), false)
	dibujo.draw_set_transform(Vector2.ZERO)


# --- Paneles ---

func _armar_paneles() -> void:
	var arriba := HBoxContainer.new()
	arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arriba.add_theme_constant_override("separation", 8)
	arriba.position = Vector2(24, 20)
	ui.raiz.add_child(arriba)
	var p := ui._panel()
	arriba.add_child(p)
	var v := ui._columna(3)
	p.add_child(v)
	_estado.fecha = ui._titulo("", 26)
	v.add_child(_estado.fecha)
	_estado.datos = ui._rico(385)
	v.add_child(_estado.datos)
	for x: Array in [["pausa", "Pausa y opciones (Esc)", _pausar], ["guardar", "Guardar la partida", _ver_guardar], ["mapa", "Ver todo el mapa o volver al norte (M)", _ver_todo]]:
		var b := Button.new()
		b.icon = Interfaz.ICONOS[x[0]]
		b.tooltip_text = x[1]
		b.pressed.connect(x[2])
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		ui._animar(b)
		arriba.add_child(b)

	_tropa = HBoxContainer.new()
	_tropa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tropa.add_theme_constant_override("separation", 6)
	ui.raiz.add_child(_tropa)
	_tropa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_tropa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tropa.offset_left = 24
	_tropa.offset_bottom = -24

	_panel = PanelContainer.new()
	ui.raiz.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -24
	_panel.offset_top = 20

	aviso = ui._titulo("", 27)
	aviso.add_theme_color_override("font_outline_color", Color("1a1412"))
	aviso.add_theme_constant_override("outline_size", 10)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.raiz.add_child(aviso)
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aviso.offset_left = -ANCHO_PANEL / 2.0
	aviso.offset_right = -ANCHO_PANEL / 2.0
	aviso.offset_bottom = -96


func avisar(t: String) -> void:
	aviso.text = t
	aviso.modulate.a = 1
	var w := aviso.create_tween()
	if aviso.has_meta("w") and aviso.get_meta("w").is_valid():
		aviso.get_meta("w").kill()
	aviso.set_meta("w", w)
	w.tween_property(aviso, "modulate:a", 0.0, .6).set_delay(2.4)


func _boton(donde: Container, t: String, accion: Callable, traba := "", icono := "") -> Button:
	var b := Button.new()
	b.text = t
	b.tooltip_text = traba
	b.disabled = traba != ""
	b.add_theme_font_size_override("font_size", 22)
	if icono:
		b.icon = Interfaz.ICONOS[icono]
	b.pressed.connect(accion)
	ui._animar(b)
	donde.add_child(b)
	return b


func actualizar() -> void:
	var e := Campania.e
	_estado.fecha.text = Campania.fecha()
	var c := Campania.cansancio()
	var t := "[b]%d[/b] pesos   ·   [b]%d[/b] de %d hombres\n" % [e.plata, Campania.hombres(), Campania.tope()]
	t += "Tropa [b]%s[/b]" % Interfaz._pintar(["descansada" if e.peleas == 0 and e.sin_descanso == 0 else "en condiciones", "cansada: pelea con moral baja", "agotada: moral baja y desertores"][c], [Interfaz.VERDE, Interfaz.NARANJA, Interfaz.COLORADO][c])
	if c == 0 and e.sin_descanso > 0:
		t += "   ·   %s sin descansar" % _dias(e.sin_descanso)
	if e.jefe:
		t += "\n[b]%s[/b]   ·   " % Campania.GRADOS[e.grado].nombre
		if e.contrato:
			t += "%d de %d victorias para %s, %s" % [e.contrato.victorias, Campania.CONTRATO.victorias, e.contrato.jefe, _plazo()]
		else:
			t += "sin contrato"
	_estado.datos.text = t
	for x in _tropa.get_children():
		_tropa.remove_child(x)
		x.queue_free()
	for f: Dictionary in e.ejercito:
		var q := Interfaz.Tarjeta.new()
		q.tipo = f.tipo
		q.hombres = f.hombres
		q.inicial = maxi(1, Campania.de_ficha(f))
		q.tooltip_text = "Tu unidad" if f.tipo == "G" else Reglas.TIPOS[f.tipo].nombre
		_tropa.add_child(q)
	_armar_lugar()


func _armar_lugar() -> void:
	for x in _panel.get_children():
		_panel.remove_child(x)
		x.queue_free()
	_panel.visible = not viajando
	var e := Campania.e
	var l: Dictionary = Campania.LUGARES[e.lugar]
	var v := ui._columna(9)
	v.custom_minimum_size.x = ANCHO_PANEL - 80
	_panel.add_child(v)
	v.add_child(ui._titulo(l.nombre, 40))
	var z: Array = ZONAS[l.zona]
	var r := ui._rico(ANCHO_PANEL - 80)
	r.text = "%s   ·   %s   ·   %d voluntarios\n%s" % ["Ciudad" if l.ciudad else "Pueblo", Interfaz._pintar(z[0], z[1]), e.voluntarios[e.lugar], l.texto]
	r.add_theme_font_size_override("normal_font_size", 19)
	v.add_child(r)
	_boton(v, "Tu tropa y reclutar", _ver_tropa, "", "hombres")
	_boton(v, "Descansar %d días" % Campania.DESCANSO, _descansar, "" if e.peleas > 0 or e.sin_descanso > 0 else "La tropa ya está descansada")
	if l.has("jefe") and e.jefe == "":
		var traba := Campania.traba_jefe()
		_boton(v, "Presentarte ante %s" % l.jefe, _presentarse, traba, "G")
		if traba:
			var a := ui._rico(ANCHO_PANEL - 80)
			a.text = Interfaz._pintar("%s para que %s te tome." % [traba, l.jefe], Interfaz.APAGADO)
			a.add_theme_font_size_override("normal_font_size", 18)
			v.add_child(a)
	elif Campania.puede_firmar():
		_boton(v, "Firmar con %s" % l.jefe, _ofrecer, "", "G")
	elif e.jefe and e.contrato.is_empty():
		var a := ui._rico(ANCHO_PANEL - 80)
		a.text = Interfaz._pintar("Para otro contrato, presentate ante Güemes, en Salta, o Belgrano, en Tucumán.", Interfaz.APAGADO)
		a.add_theme_font_size_override("normal_font_size", 18)
		v.add_child(a)
	if Campania.zonas_de_expedicion():
		_boton(v, "Ir de expedición", _elegir_expedicion, "", "batalla").name = "Expedicion"
	v.add_child(ui._titulo("Viajar a", 27))
	for s: Array in Campania.salidas(e.lugar):
		var d: Dictionary = Campania.LUGARES[s[1]]
		var p := Campania.partida_en(s[0])
		_boton(v, "%s, %s" % [d.nombre, _dias(Campania.CAMINOS[s[0]].dias)], _confirmar.bind(s[0]), "", "choque" if p else "").name = "Ir_" + s[1]
		if p:
			var a := ui._rico(ANCHO_PANEL - 80)
			a.text = Interfaz._pintar("En ese camino: %s" % Campania.rumor(p), Interfaz.NARANJA)
			a.add_theme_font_size_override("normal_font_size", 18)
			v.add_child(a)
	_panel.reset_size.call_deferred()


# --- En el lugar ---

func _ver_tropa() -> void:
	var e := Campania.e
	var v := ui._columna(10)
	var r := ui._rico(1010)
	r.text = "[center][b]%d[/b] pesos   ·   [b]%d[/b] voluntarios en %s   ·   [b]%d[/b] de %d hombres[/center]" % [e.plata, e.voluntarios[e.lugar], Campania.LUGARES[e.lugar].nombre, Campania.hombres(), Campania.tope()]
	v.add_child(r)
	for i in e.ejercito.size():
		var f: Dictionary = e.ejercito[i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.name = "Ficha%d" % i
		v.add_child(h)
		h.add_child(ui._icono(f.tipo, 38))
		var n := Label.new()
		n.text = "Tu unidad" if f.tipo == "G" else Reglas.TIPOS[f.tipo].nombre
		n.custom_minimum_size.x = 128
		h.add_child(n)
		var c := ui._titulo(str(f.hombres), 32)
		c.custom_minimum_size.x = 62
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(c)
		for k in [1, 5]:
			_boton(h, "+%d  (%d pesos)" % [k, k * Campania.COSTO[f.tipo]], func(): Campania.reclutar(i, k); _cambio_tropa(), Campania.traba_reclutar(f.tipo, f.hombres, k))
		if f.tipo == "G":
			continue
		_boton(h, "Dividir", func(): Campania.dividir(i); _cambio_tropa(), "" if Campania.puede_dividir(i) else "Hacen falta 10 hombres y lugar para otra unidad")
		_boton(h, "Juntar", func(): Campania.juntar(i); _cambio_tropa(), "" if Campania.puede_juntar(i) else "No hay otra unidad igual con la que sume 50 o menos")
		_boton(h, "Pasar 1", func(): Campania.pasar_uno(i); _cambio_tropa(), "" if Campania.puede_pasar(i) else "No hay otra unidad igual, o quedarían menos de 5")
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 12)
	v.add_child(g)
	var nueva := Label.new()
	nueva.text = "Nueva unidad de 5:"
	g.add_child(nueva)
	for t: String in ["I", "F", "C", "A"] if e.grado else ["I", "F"]:
		_boton(g, "%s, %d pesos" % [Reglas.TIPOS[t].nombre, Campania.costo_formar(t)], func(): Campania.formar(t); _cambio_tropa(), Campania.traba_formar(t), t)
	var pie := ui._rico(1010)
	pie.text = "[center]%s[/center]" % Interfaz._pintar(("%s: hasta %d unidades y %d hombres. " % [Campania.GRADOS[e.grado].nombre, Campania.max_fichas(), Campania.tope()]) + ("Como máximo, 2 de caballería y una batería de 20 artilleros." if e.grado else "Caballería y cañones, recién con un general."), Interfaz.APAGADO)
	v.add_child(pie)
	ui.cartel("Tu tropa", v, [["Listo", func(): pass]])


func _cambio_tropa() -> void:
	Campania.guardar()
	actualizar()
	_ver_tropa()


func _descansar() -> void:
	Campania.descansar()
	Campania.guardar()
	actualizar()
	avisar("La tropa descansó %d días" % Campania.DESCANSO)
	_carta()


func _presentarse() -> void:
	Campania.firmar()
	actualizar()
	var porque: String = {
		"Güemes": "Güemes no olvida que usted defendió Salta cuando la orden era irse.",
		"Belgrano": "Belgrano heredó un ejército golpeado y prefiere recuperarlo antes que perderlo.",
	}[Campania.e.jefe]
	ui.cartel("Capitán, otra vez", "[center][i]%s Lo toma bajo su mando con el grado de capitán.[/i]\n\nLlegaste en [b]%s[/b], con [b]%d[/b] hombres y [b]%d[/b] %s.\n\nTe da [b]%d pesos[/b] para armar la tropa. Ahora podés llevar hasta [b]%d[/b] hombres en [b]%d[/b] unidades, con caballería y cañones, y salir de expedición a territorio realista desde Humahuaca y Orán.\n\n[b]Tu contrato:[/b] %s Con tres contratos cumplidos volvés a ser coronel.[/center]" % [
		porque, _dias(Campania.e.dia), Campania.hombres(), Campania.e.victorias, "victoria" if Campania.e.victorias == 1 else "victorias", Campania.ADELANTO, Campania.tope(), Campania.max_fichas(), _condiciones()], [["Seguir", func(): pass], ["Menú principal", _al_menu]], 800)


func _plazo() -> String:
	var n := Campania.quedan()
	return Interfaz._pintar("queda 1 día" if n == 1 else ("vence hoy" if n <= 0 else "quedan %d días" % n), Interfaz.NARANJA if n <= 30 else Interfaz.VERDE)


func _condiciones() -> String:
	return "ganar [b]%d batallas[/b] contra 80 hombres o más en [b]%d días[/b]. Al cumplirlo cobrás [b]%d pesos[/b]%s." % [Campania.CONTRATO.victorias, Campania.CONTRATO.dias, Campania.CONTRATO.premio,
		" y ascendés a %s" % Campania.GRADOS[Campania.e.grado + 1].nombre.to_lower() if Campania.e.grado < Campania.GRADOS.size() - 1 else ""]


## El contrato que ofrece el general de acá, antes de firmarlo.
func _ofrecer() -> void:
	var e := Campania.e
	var con := Campania.puede_firmar()
	var dice: String
	if e.vencido:
		dice = {"Güemes": "Acá el que no cumple una vez puede cumplir la segunda. Pero la plata, esta vez, la pone usted.", "Belgrano": "El plazo se venció y las cuentas son las cuentas. Le doy otra oportunidad, no otro adelanto."}[con]
	elif con == e.jefe:
		dice = {"Güemes": "Los gauchos ya lo nombran en los fogones. Quédese, que del norte siguen bajando.", "Belgrano": "Ha servido bien. El ejército todavía necesita oficiales como usted."}[con]
	else:
		dice = {"Güemes": "Si peleó para Belgrano, sabe obedecer. Acá, además, va a tener que galopar.", "Belgrano": "Güemes habla bien de usted, y no regala elogios. Sea bienvenido."}[con]
	var t := "[center][i]—%s[/i]\n\n[b]El contrato:[/b] %s\n\n" % [dice, _condiciones()]
	t += "Como el anterior venció, no hay plata por adelantado" + (", pero te suma [b]%d[/b] hombres de infantería." % Campania.refuerzo() if Campania.refuerzo() else ".") if e.vencido else "Al firmar te da [b]%d pesos[/b] para la tropa." % Campania.adelanto()
	if con != e.jefe:
		t += " Pasás a servir a %s y conservás tropa, plata y grado." % con
	ui.cartel("Contrato con %s" % con, t + "[/center]", [["Firmar", _firmar], ["Ahora no", func(): pass]], 800)


func _firmar() -> void:
	Campania.firmar()
	actualizar()
	avisar("Contrato firmado con %s: tenés %d días" % [Campania.e.jefe, Campania.quedan()])


## Muestra, si hay, la noticia del contrato: ascenso, cumplido o vencido. Devuelve si había.
func _carta(luego := func(): pass) -> bool:
	var c := Campania.leer_carta()
	if c == "":
		return false
	var e := Campania.e
	var firma := "Para el próximo contrato, presentate ante Güemes, en Salta, o Belgrano, en Tucumán."
	var premio := "Cobraste [b]%d pesos[/b] por el contrato cumplido." % Campania.CONTRATO.premio
	if c == "vencido":
		ui.cartel("Se venció el contrato", "[center]Pasaron los %d días y no llegaste a las %d victorias: no hay premio ni ascenso. Conservás el grado y la tropa.\n\n%s Esta vez, sin plata por adelantado.[/center]" % [Campania.CONTRATO.dias, Campania.CONTRATO.victorias, firma], [["Seguir", luego]], 760)
	elif c == "cumplido":
		ui.cartel("Contrato cumplido", "[center]%s\n\n%s[/center]" % [premio, firma], [["Seguir", luego]], 760)
	elif e.grado == Campania.GRADOS.size() - 1:
		son.tocar("fusiles")  # salva de honor
		ui.cartel("Coronel", "[center][i]Le devuelven el grado que perdió en el valle. El parte dice que el coronel nunca dejó de serlo para los hombres que lo siguieron.[/i]\n\nLo lograste en [b]%s[/b], con [b]%d[/b] victorias y [b]%d[/b] derrotas.\n\n%s Ahora podés llevar hasta [b]%d[/b] hombres.\n\nLa guerra sigue: podés firmar más contratos, en Salta o en Tucumán, por la paga.[/center]" % [_dias(e.dia), e.victorias, e.derrotas, premio, Campania.tope()], [["Seguir", luego]], 820)
	else:
		var falta: int = Campania.GRADOS.size() - 1 - e.grado
		ui.cartel("Ascenso a %s" % Campania.GRADOS[e.grado].nombre.to_lower(), "[center][i]%s[/i]\n\n%s Ahora podés llevar hasta [b]%d[/b] hombres.\n\nTe %s para volver a ser coronel. %s[/center]" % [
			"%s firma el ascenso: «Empieza a parecerse al coronel que fue»." % e.jefe if falta == 2 else "%s escribe a Buenos Aires: «El hombre del valle ha vuelto»." % e.jefe,
			premio, Campania.tope(), "falta [b]un contrato[/b]" if falta == 1 else "faltan [b]%d contratos[/b]" % falta, firma], [["Seguir", luego]], 780)
	return true


# --- Viajar ---

func _confirmar(camino: int) -> void:
	if viajando:
		return
	var c: Dictionary = Campania.CAMINOS[camino]
	var d: Dictionary = Campania.LUGARES[c.b if c.a == Campania.e.lugar else c.a]
	var p := Campania.partida_en(camino)
	var z := Campania.zona_de(camino)
	var t := "[center]Son [b]%s[/b] de viaje. " % _dias(c.dias)
	if p:
		t += "En ese camino andan [b]%s[/b]: te los vas a cruzar." % Campania.rumor(p).to_lower()
	else:
		t += "%s: hay %d %% de probabilidad de que pase algo." % [ZONAS[z][0], roundi(Campania.EVENTO[z] * 100)]
	if Campania.cansancio():
		t += "\n\n" + Interfaz._pintar("Tu tropa está cansada: si hay pelea, empieza con la moral baja.", Interfaz.NARANJA)
	ui.cartel("Viajar a %s" % d.nombre, t + "[/center]", [["Salir", _viajar.bind(camino)], ["Quedarse", func(): pass]], 620)


func _viajar(camino: int) -> void:
	Campania.salir(camino)
	viajando = true
	actualizar()
	var ev: Dictionary = Campania.viaje.evento
	await _marchar(0, .5 if ev else 1.0)
	if ev:
		_evento(ev)
	else:
		_llegar()


## Mueve la bandera por la ruta, entre dos partes del viaje.
func _marchar(de: float, a: float) -> void:
	var c: Dictionary = Campania.CAMINOS[Campania.viaje.camino]
	var ruta := _rutas[Campania.viaje.camino]
	var al_reves: bool = c.a != Campania.viaje.desde
	var w := create_tween()
	w.tween_method(func(x: float): _mover_marca(sobre(ruta, 1 - x if al_reves else x)), de, a, absf(a - de) * (1.0 + .35 * c.dias) / velocidad)
	await w.finished


func _mover_marca(p: Vector2) -> void:
	if absf(p.x - _marca.x) > .02:
		_al_oeste = p.x < _marca.x
	_marca = p


func _seguir() -> void:
	if Campania.e.expedicion:
		_preguntar()
		return
	await _marchar(.5, 1)
	_llegar()


func _llegar() -> void:
	_terminar_viaje(Campania.llegar())


func _terminar_viaje(se_van: int, vuelve := false) -> void:
	viajando = false
	_marca = _lugar(Campania.e.lugar)
	actualizar()
	if vuelve:
		_encuadrar(false)
	var t := ("Volviste a %s" if vuelve else "Llegaste a %s") % Campania.LUGARES[Campania.e.lugar].nombre
	if se_van:
		t += ". Desertaron %d hombres: la tropa está agotada" % se_van
	avisar(t)
	_carta()


# --- Expediciones ---

func _elegir_expedicion() -> void:
	var l := []
	var t := "[center]Salís a buscar pelea y pasan los días hasta que ocurre algo. Podés volver cuando quieras: son %s." % _dias(Campania.VUELTA)
	for z: String in Campania.zonas_de_expedicion():
		var traba := Campania.traba_expedicion(z)
		t += "\n\n[b]%s:[/b] %s" % [Campania.EXPEDICIONES[z].nombre, {"alrededores": "bandidos, realistas dispersos y saqueadores.", "territorio": "patrullas, caravanas, campamentos, emboscadas y ejércitos."}[z]]
		if traba:
			t += " " + Interfaz._pintar(traba + ".", Interfaz.NARANJA)
		else:
			l.append([Campania.EXPEDICIONES[z].nombre, _salir_expedicion.bind(z)])
	if Campania.cansancio():
		t += "\n\n" + Interfaz._pintar("Tu tropa está cansada: si hay pelea, empieza con la moral baja.", Interfaz.NARANJA)
	l.append(["Quedarse", func(): pass])
	ui.cartel("Salir de expedición", t + "[/center]", l, 760)


## Dónde se dibuja la tropa mientras anda de expedición.
func _afuera() -> Vector2:
	var l: String = Campania.e.lugar
	var d := Vector2(.16, -.09)
	if Campania.e.expedicion.zona == "territorio":
		d = (LEJANAS["Tupiza" if l == "humahuaca" else "Tarija"] - Vector2(Campania.LUGARES[l].lon, Campania.LUGARES[l].lat)) * .3
	return punto(Vector2(Campania.LUGARES[l].lon, Campania.LUGARES[l].lat) + d)


func _andar(hasta: Vector2, tiempo: float) -> void:
	var w := create_tween()
	w.tween_method(_mover_marca, _marca, hasta, tiempo / velocidad)
	await w.finished


func _salir_expedicion(zona: String) -> void:
	Campania.salir_expedicion(zona)
	viajando = true
	actualizar()
	_encuadrar(false)
	await _andar(_afuera(), .8)
	_avanzar()


func _avanzar() -> void:
	var r := Campania.avanzar()
	var c := _afuera()
	for i in 1 + r.dias / 4:
		await _andar(c + Vector2.from_angle(randf() * TAU) * 7, .45)
	actualizar()
	if r.desertores:
		avisar("Desertaron %d hombres: la tropa está agotada" % r.desertores)
	if Campania.viaje:
		_evento(Campania.viaje.evento)
	elif r.desgaste:
		_preguntar("Empieza el desgaste", "Llevan %s sin descansar. Desde ahora la tropa pelea con la moral baja y, si no descansa, van a empezar a desertar." % _dias(Campania.e.sin_descanso))
	else:
		_preguntar("Sin novedad", "Pasaron %s y no encontraste a nadie." % _dias(r.dias))


## Después de cada cosa que pasa: seguir la expedición o volver.
func _preguntar(titulo := "La expedición sigue", antes := "") -> void:
	Campania.viaje = {}
	actualizar()
	if _carta(_preguntar.bind(titulo, antes)):
		return
	var e := Campania.e
	var fuera := Campania.hombres() - Campania.en_pie()
	var t := "[center]%s%sLlevás [b]%s[/b] de expedición y [b]%d[/b] hombres en pie" % [antes, "\n\n" if antes else "", _dias(e.expedicion.dias), Campania.en_pie()]
	t += ", más [b]%d[/b] que se reincorporan al volver." % fuera if fuera else "."
	if Campania.cansancio():
		t += "\n" + Interfaz._pintar("La tropa está %s." % ("cansada" if Campania.cansancio() == 1 else "agotada"), Interfaz.NARANJA)
	ui.cartel(titulo, t + "[/center]", [["Seguir buscando", _avanzar], ["Volver a %s, %s" % [Campania.LUGARES[e.lugar].nombre, _dias(Campania.VUELTA)], _volver], ["Pausa", _pausa_expedicion]], 720)


func _pausa_expedicion() -> void:
	ui.cartel("Pausa", "", [["Seguir", _preguntar], ["Opciones", _ver_opciones.bind(_pausa_expedicion)], ["Cómo se juega", _ayuda.bind(_pausa_expedicion)], ["Menú principal", _al_menu]], 420, true, "La partida se guarda sola")


func _volver() -> void:
	await _andar(_lugar(Campania.e.lugar), .8)
	_terminar_viaje(Campania.volver(), true)


## Media vuelta: solo se puede al avistar un ejército.
func _media_vuelta() -> void:
	if Campania.e.expedicion:
		_volver()
		return
	await _marchar(.5, 0)
	_terminar_viaje(Campania.llegar(Campania.viaje.desde), true)


func _esconderse() -> void:
	var se_van := Campania.esconderse()
	var t := ". Desertaron %d hombres: la tropa está agotada" % se_van if se_van else ""
	actualizar()
	if Campania.viaje.evento.avistado:
		avisar("Pasaron de largo sin verlos" + t)
		_seguir()
	else:
		avisar("Te descubrieron" + t)
		_evento(Campania.viaje.evento)


func _evento(ev: Dictionary) -> void:
	var pelear := ["Pelear", _pelear]
	match ev.clase:
		"bandidos":
			var opciones := [pelear]
			if Campania.e.plata > 0:
				opciones.append(["Pagarles %d pesos" % Campania.rescate(), func(): Campania.pagar_rescate(); _seguir()])
			var sin := "" if Campania.e.plata > 0 else " No tenés ni un peso para darles, así que hay que pelear."
			ui.cartel("Bandidos", "[center]%d hombres armados cortan el camino. Te dejan pasar si les das un quinto de tu plata.%s\n\n%s[/center]" % [ev.hombres, sin, _balance(ev)], opciones, 720)
		"dispersos":
			ui.cartel("Realistas dispersos", "[center]%d soldados realistas perdidos de su columna acampan cerca del camino. Están desanimados y no te vieron.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Atacarlos", _pelear], ["Dejarlos ir", _seguir]], 720)
		"saqueadores":
			ui.cartel("Saqueadores", "[center]%d realistas están saqueando un caserío. Si lo defendés, además del botín se te suman 3 vecinos.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Defender el caserío", _pelear], ["Seguir de largo", _seguir]], 720)
		"voluntarios":
			var n := Campania.sumar_gente(5)
			actualizar()
			ui.cartel("Voluntarios", "[center]%s[/center]" % ("Unos paisanos oyeron que el coronel del valle anda de vuelta. Se te suman [b]%d[/b] hombres de infantería, sin cobrar." % n if n else "Unos paisanos quieren sumarse, pero ya llevás todos los hombres que podés mandar."),
				[["Seguir viaje", _seguir]], 720)
		"patrulla":
			ui.cartel("Una patrulla", "[center]Una patrulla realista de unos [b]%d[/b] hombres recorre la zona. Todavía no te vio.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Atacarla", _pelear], ["Dejarla pasar", _seguir]], 720)
		"caravana":
			ui.cartel("Una caravana", "[center]Mulas cargadas con plata y provisiones para el ejército realista, con [b]%d[/b] hombres de escolta. Paga el doble.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Atacarla", _pelear], ["Dejarla pasar", _seguir]], 720)
		"campamento":
			ui.cartel("Un campamento descuidado", "[center]Unos [b]%d[/b] realistas acampan sin centinelas. Si atacás ahora, los sorprendés desordenados y con la moral baja.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Atacar", _pelear], ["Dejarlos dormir", _seguir]], 720)
		"emboscada":
			if ev.descubierta:
				ui.cartel("Tu caballería los vio", "[center]Unos [b]%d[/b] realistas te esperan escondidos a los lados del camino, pero tus jinetes los descubrieron a tiempo.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
					[["Atacarlos", _pelear], ["Rodearlos y seguir", _seguir]], 720)
			else:
				ui.cartel("¡Emboscada!", "[center]Unos [b]%d[/b] realistas salen de los dos lados del camino. No hay tiempo de formar ni de escapar.\n\n%s[/center]" % [ev.hombres, _balance(ev)], [["Pelear", _pelear]], 720)
		"ejercito":
			_ejercito(ev)
		"mal_tiempo":
			Campania.mal_tiempo()
			ui.cartel("Mal tiempo", "[center]Una tormenta borra el camino y crecen los ríos. Perdés un día.[/center]", [["Seguir viaje", _seguir]], 620)


func _ejercito(ev: Dictionary) -> void:
	var t := "[center]%s\n\n%s" % ["Los exploradores avistan un ejército realista de unos [b]%d[/b] hombres. Todavía no te vieron." % ev.hombres if ev.avistado else "Un ejército realista de unos [b]%d[/b] hombres te encontró y viene hacia vos." % ev.hombres, _balance(ev)]
	var l := []
	if ev.avistado:
		t += "\n\nSi los esperás en posición atacan ellos primero, y ganás también si resistís, con la mitad del botín. Si te escondés perdés un día y te pueden encontrar igual."
		l = [["Atacar", _pelear], ["Esperarlos en posición", _pelear.bind(true)], ["Esconderse un día", _esconderse], ["Dar media vuelta", _media_vuelta]]
	else:
		l = [["Pelear", _pelear]]
		if Campania.puede_escapar():
			t += "\n\nSon tan pocos que todavía pueden escurrirse."
			l.append(["Escapar", _media_vuelta])
	ui.cartel("Un ejército realista", t + "[/center]", l, 900)


func _balance(ev: Dictionary) -> String:
	var t := "Vos llevás [b]%d[/b] hombres. Si ganás, son [b]%d pesos[/b]." % [Campania.en_pie(), Campania.paga(ev)]
	if Campania.cuenta(ev):
		t += " " + Interfaz._pintar("Cuenta para tu contrato.", Interfaz.VERDE)
	elif Campania.e.carta == "vencido":
		t += " " + Interfaz._pintar("Tu contrato venció: ya no cuenta.", Interfaz.NARANJA)
	if Campania.cansancio():
		t += "\n" + Interfaz._pintar("Tu tropa está cansada: empieza con la moral baja.", Interfaz.NARANJA)
	return t


func _pelear(esperar := false) -> void:
	Campania.preparar_pelea(esperar)
	ui.cartel("Cargando…", "", [])
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(BATALLA)


# --- Carteles ---

func _novedad() -> void:
	var n := Campania.novedad
	Campania.novedad = {}
	if n.has("inicio"):
		ui.cartel("La vuelta", "[center][i]Septiembre de 1816. La independencia ya está declarada, pero su nombre sigue manchado: usted desobedeció una orden en el valle, cerca de Salta, y le quitaron el grado.\n\nEn Jujuy, lejos de los que lo juzgaron, lo esperan treinta hombres que no lo abandonaron.[/i]\n\nTenés [b]30 hombres[/b] y [b]20 pesos[/b]. Peleá contra las partidas que andan por los caminos, juntá [b]50 hombres[/b] y presentate ante Güemes, en Salta, o ante Belgrano, en Tucumán.[/center]",
			[["Empezar", func(): pass], ["Cómo se juega", _ayuda.bind(func(): pass)]], 860)
	elif n.has("texto"):
		ui.cartel(n.titulo, "[center]%s[/center]" % n.texto, [["Seguir", _preguntar if Campania.e.expedicion else func(): _carta()]], 720)
	elif Campania.e.expedicion:
		_preguntar()
	else:
		_carta()


func _ayuda(volver: Callable) -> void:
	ui.cartel("La campaña", AYUDA, [["Volver", volver]], 1300)


func _pausar() -> void:
	if viajando:
		return
	ui.cartel("Pausa", "", [["Seguir", func(): pass], ["Guardar partida", _ver_guardar], ["Cargar partida", _ver_cargar], ["Opciones", _ver_opciones.bind(_pausar)], ["Cómo se juega", _ayuda.bind(_pausar)],
		["Créditos", func(): ui.cartel("Créditos", Creditos.TEXTO, [["Volver", _pausar]], 1100)], ["Menú principal", _al_menu]], 420, true, "La partida se guarda sola")


func _ver_guardar() -> void:
	if viajando:
		return
	var l := []
	for n in range(1, Campania.PARTIDAS_GUARDADAS + 1):
		var r := Campania.resumen(n)
		l.append(["%d. %s" % [n, r if r else "Vacía"], _guardar_en.bind(n) if r == "" else _reemplazar.bind(n, r)])
	l.append_array([[], ["Volver", func(): pass]])
	ui.cartel("Guardar partida", "[center]Elegí dónde guardarla.[/center]", l, 640, true)


func _reemplazar(n: int, r: String) -> void:
	ui.cartel("¿Reemplazar la partida %d?" % n, "[center]Se pierde la que estaba guardada: %s.[/center]" % r, [["Reemplazar", _guardar_en.bind(n)], ["Volver", _ver_guardar]], 640)


func _guardar_en(n: int) -> void:
	avisar("Partida %d guardada" % n if Campania.guardar(n) else "No se pudo guardar: revisá el espacio del disco")


func _ver_cargar() -> void:
	ui.cartel_cargar(Campania, func(): get_tree().reload_current_scene.call_deferred(), func(): pass, true)


func _ver_opciones(volver: Callable) -> void:
	ui.cartel("Opciones", ui.cuerpo_opciones(Opciones.valores, _opcion), [["Volver", volver]])


func _opcion(k: String, v: Variant) -> void:
	Opciones.cambiar(k, v)
	Opciones.aplicar(k, son, get_window())


func _al_menu() -> void:
	Campania.guardar()
	get_tree().change_scene_to_file.call_deferred(MENU)
