extends Node2D
## El mapa de la campaña: se mira, se elige adónde ir y se maneja la tropa.
## Las cuentas están en campania.gd y la maqueta en 3D, en maqueta.gd. Acá, un punto (Vector2) son píxeles de imagenes/mapa.jpg.

const Campania := preload("res://scripts/campania.gd")
const Paginas := preload("res://scripts/paginas.gd")
const Arbol := preload("res://scripts/arbol.gd")
const Habilidades := preload("res://scripts/habilidades.gd")
const Categorias := preload("res://scripts/categorias.gd")
const Carga := preload("res://scripts/carga.gd")
const Tropa := preload("res://scripts/tropa.gd")
const Historia := preload("res://scripts/historia.gd")
const Partidas := preload("res://scripts/partidas.gd")
const Capitulos := preload("res://scripts/capitulos.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Momentos := preload("res://scripts/momentos.gd")
const Maqueta := preload("res://scripts/maqueta.gd")
const Creditos := preload("res://scripts/creditos.gd")
const Cuaderno := preload("res://scripts/cuaderno.gd")
const Fogon := preload("res://scripts/fogon.gd")
const Aventuras := preload("res://scripts/aventuras.gd")
const Recorrido := preload("res://scripts/recorrido.gd")
const Adornos := preload("res://scripts/adornos.gd")
const BATALLA := "res://escenas/batalla.tscn"
const MENU := "res://escenas/menu.tscn"

const ZONAS := {"frontera": ["Frontera", Interfaz.COLORADO], "cercana": ["Zona cercana", Interfaz.NARANJA], "retaguardia": ["Retaguardia", Interfaz.VERDE]}
const DE_LEJOS := 1.7  # con menos zoom que esto no entran los nombres de las aldeas ni los botones para viajar
const ANCHO_PANEL := 408
const ALTO_BARRA := 76
const ALTO_FOTO := 230.0  # la del panel del lugar
const AYUDA := "[b]Viajar:[/b] hacé clic en un lugar vecino del mapa, o tocá su botón «Viajar». Cada camino lleva unos días y puede pasar algo.
[b]Partidas:[/b] las marcas con sables son bandidos o realistas que se sabe que andan por ahí. Si tomás ese camino, te los cruzás.
[b]Expediciones:[/b] desde un lugar con realistas cerca podés salir a buscar pelea. Pasan los días hasta que ocurre algo; después de cada pelea, y cada 10 días sin novedad, elegís si seguís o volvés. Los heridos se reincorporan al volver. Con un general podés entrar en territorio realista desde los lugares de frontera: hay más peligro y mejor botín.
[b]Pelear:[/b] una victoria paga 2 pesos por cada hombre que tenía el rival, 3 en territorio realista y 6 por una caravana. Las bajas quedan: si ganás se cura la mitad de los caídos; si no, un cuarto.
[b]Tu general:[/b] ganar da un punto de experiencia por cada hombre del rival, y más por una ciudad. Con eso aprendés cinco habilidades en «Tu general».
[b]Reclutar:[/b] en cada lugar hay voluntarios, que se renuevan a los 30 días. En «Tu tropa» sumás hombres y armás unidades. Los profesionales se reclutan en las ciudades cuando ya tenés un general, y la élite, desde teniente coronel. Con un general, en las ciudades también hay caballería, que descubre las emboscadas, y cañones, que se pierden si huyen o perdés la batalla.
[b]Categorías:[/b] milicia, enlistados, profesionales y élite. Cada batalla da experiencia a las unidades que pelearon; cuando les alcanza, pagás el ascenso en «Tu tropa», que sale bastante menos que reclutarlas ya formadas. Los que caen se llevan su experiencia, y los novatos bajan el promedio de la unidad.
[b]Contratos:[/b] al firmar con un general tenés 120 días para ganar 3 batallas contra 80 hombres o más. Al cumplirlo cobrás 300 pesos y ascendés. Después firmás otro con cualquiera de los dos, en su ciudad. Güemes da 450 pesos y hasta 20 jinetes; Belgrano, 600 pesos y hasta 30 infantes. Si se vence, no ascendés y el siguiente viene sin esa paga, aunque el general te completa la tropa hasta 100 hombres. También cuentan romper un sitio, y defender o conquistar una ciudad, sean cuantos sean.
[b]Sitios:[/b] cuando ya tenés jefe, los realistas bajan a sitiar ciudades. Desde que llega el aviso hay unos 10 días hasta el asalto. Podés atacar a los sitiadores o entrar y defenderla con sus vecinos. En «Defensas» se gasta plata en barricadas, milicianos, víveres y un cañón.
[b]Conquistas:[/b] con «Conquistar», desde un lugar vecino, marchás sobre una ciudad o un pueblo realista (bandera blanca con la cruz roja). Al llegar podés asaltarla, sitiarla para debilitarla o pedirle la rendición. Las ciudades pagan 500 pesos; los pueblos chicos, 150, y suman al contrato solo si tienen 80 hombres o más. La ciudad cae si vencés a la guarnición o si una unidad tuya pisa una de las dos entradas. Cada tanto un general avisa que va a atacar un pueblo del rey: si marchás a tiempo, sus hombres pelean a tu lado.
[b]El cuaderno:[/b] el botón del libro, arriba a la izquierda (o la tecla C). Ahí están las promesas que hiciste y su plazo, la red de informantes, las banderas, lo que saben de vos los jefes del rey y la copla de la campaña, que se puede recorrer en el mapa o guardar como imagen.
[b]Tu palabra:[/b] en los viajes tranquilos te cruzás con gente, y algunas respuestas son una promesa. Semanas después vuelve, para bien o para mal.
[b]Los sargentos:[/b] cada unidad tiene uno; los primeros son de los treinta que se quedaron con vos. Al terminar un descanso podés sentarte con uno en el fogón: cuando te tiene confianza, su unidad gana algo en la batalla. Si una unidad queda deshecha, su sargento puede caer.
[b]Banderas:[/b] en cada victoria grande, las dos unidades que más se lucieron suman una cinta. Con tres, elegís una ventaja. Si la unidad cae o huye en una derrota, la bandera queda en manos del rey y puede aparecer en otro de sus ejércitos.
[b]Jefes del rey:[/b] Olañeta, La Serna y Valdés se acuerdan. El que perdió vuelve preparado contra lo que lo venció, y el que ganó asciende y trae más gente. La segunda vez que vencés a uno, cae prisionero.
[b]La red de Macacha:[/b] después de firmar con un general, por 40 pesos ponés informantes en los pueblos. Avisan qué ciudad van a sitiar, con cuántos y con qué, cuántos hombres hay en una guarnición o cuándo pasa una caravana. Algunos avisos son viejos o falsos. Si sospechan de una, conviene sacarla.
[b]Descansar:[/b] con 6 escaramuzas, 3 batallas o 30 días sin descansar, la tropa pelea con la moral baja. Tres días de descanso la recuperan.
[b]El objetivo:[/b] juntar 50 hombres, presentarte ante Güemes, en Salta, o ante Belgrano, en Tucumán, y cumplir tres contratos para volver a ser coronel. El capítulo 1 se cierra cuando Tupiza y Potosí son patriotas a la vez; en el camino hay pueblos realistas. Tarija es optativa.
[b]Mapa:[/b] rueda para acercar, arrastrar para moverlo, M para ver toda la campaña. Con el mouse sobre un lugar ves sus datos. La línea roja es el frente. Si el mapa anda lento, en Opciones se le puede bajar el detalle. La partida se guarda sola en cada lugar. Además podés guardar hasta 3 partidas aparte, desde el botón de arriba o la pausa."

var ui: Interfaz
var son: Sonidos
var zoom := 2.2
var centro := Vector2.ZERO  # del mapa, en píxeles de la imagen
var viajando := false
var velocidad := 1.0  # la usan las pruebas
## A qué paso va la tropa en el mapa, en puntos del mapa por segundo (un camino corto tiene 35 y uno largo, 100).
const POR_CAMINO := 20.0
const DE_RONDA := 12.0
const FRENO := .6  # segundos que tarda en tomar el paso y en frenar
const RONDA := 12.0  # radio de la vuelta que da en territorio realista
var dibujo: Control
var aviso: Label
var maqueta: Maqueta
var _rutas: Array[PackedVector2Array] = []
var _marca := Vector2.ZERO
var _encima := ""  # lugar bajo el mouse
var _en_boton := false  # el mouse está en el botón del lugar, no en el lugar
var _mouse := Vector2(-1, -1)
var _arrastra := false
var _corrio := 0.0
var _t := 0.0
var _estado := {}
var _panel: PanelContainer
var _tropa: PanelContainer  # el detalle que se abre al pasar por los hombres
var _vuelo: Tween
var _info: PanelContainer  # los datos del lugar bajo el mouse
var _info_de := ""
var _destinos: Control  # los botones para viajar o conquistar, al lado de cada lugar vecino


func _ready() -> void:
	if Campania.e.is_empty() and not Campania.cargar():
		Campania.nueva("normal")
	if Campania.reanudar():
		# En Difícil quedó una pelea a medias: se sigue esa
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		get_tree().change_scene_to_file.call_deferred("res://escenas/batalla.tscn")
		return
	Campania.dado.randomize()
	RenderingServer.set_default_clear_color(Color("1c1712"))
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
	maqueta = Maqueta.new()
	add_child(maqueta)
	maqueta.armar(_rutas)
	maqueta.detallar(Opciones.valores.detalle)
	_armar_paneles()
	_armar_info()
	_marca = _lugar(Campania.e.lugar)
	if Campania.e.expedicion or Campania.asalto_hoy():
		# Se vuelve de una pelea, o se cargó una partida en plena expedición
		viajando = true
	if Campania.e.expedicion:
		_marca = _afuera()
	elif Campania.viaje:
		# Ganó una pelea en el camino a una ciudad sitiada
		viajando = true
		_marca = _lugar(Campania.viaje.hasta)
	_encuadrar(false)
	actualizar()
	_camara()
	_novedad()


# --- Dónde está cada cosa ---

## De longitud y latitud a píxeles del mapa.
static func punto(g: Vector2) -> Vector2:
	return Maqueta.punto(g)


static func _lugar(k: String) -> Vector2:
	var l: Dictionary = Campania.LUGARES[k]
	return punto(Vector2(l.lon, l.lat))


func a_pantalla(p: Vector2) -> Vector2:
	return maqueta.a_pantalla(p)


func a_mapa(p: Vector2) -> Vector2:
	return maqueta.a_mapa(p)


## El centro de lo que se ve del mapa, sin contar los paneles ni la barra de abajo.
func _medio() -> Vector2:
	var v := get_viewport_rect().size
	return Vector2((v.x - ANCHO_PANEL) / 2 + 50, (v.y - ALTO_BARRA) / 2)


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
	return Maqueta.sobre(r, t)


# --- Cámara ---

## Con qué zoom entran todos los lugares de la campaña. Más lejos no se va: el resto no se juega.
func _zoom_entero() -> float:
	return (get_viewport_rect().size.y - ALTO_BARRA) / Maqueta.caja(Vector2(0, 45)).size.y


## entero: todos los lugares de la campaña. Si no, la tropa con los lugares vecinos y, en una conquista, el objetivo.
func _encuadrar(entero: bool) -> void:
	var todo := Maqueta.caja(Vector2.ZERO)
	var a := todo.position
	var b := todo.end
	var z := _zoom_entero()
	if not entero:
		a = _lugar(Campania.e.lugar)
		b = a
		var l := Campania.caminos_de(Campania.e.lugar).map(func(s): return s[1])
		if Campania.e.expedicion.has("objetivo"):
			l.append(Campania.e.expedicion.objetivo)
		for k: String in l:
			a = a.min(_lugar(k))
			b = b.max(_lugar(k))
		var v := get_viewport_rect().size - Vector2(ANCHO_PANEL + 400, 330)  # para los nombres y los paneles
		z = clampf(minf(v.x / maxf(1, b.x - a.x), v.y / maxf(1, b.y - a.y)), 1.9, 4.2)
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
	zoom = clampf(zoom * k, _zoom_entero(), 9.0)
	_camara()
	centro += antes - a_mapa(en)


func _camara() -> void:
	# Sin salirse de la campaña: cuando algo entra entero en la pantalla, queda en el medio
	var caja := Maqueta.caja(Vector2(230, 90))
	var libre := (caja.size - (get_viewport_rect().size - Vector2(ANCHO_PANEL, ALTO_BARRA)) / zoom).max(Vector2.ZERO) / 2
	centro = centro.clamp(caja.get_center() - libre, caja.get_center() + libre)
	maqueta.mirar(centro, zoom, _medio(), get_viewport_rect().size)


func _process(delta: float) -> void:
	_t += delta
	var anda: bool = viajando and not ui.hay_cartel()
	if anda and not _arrastra and not (_vuelo and _vuelo.is_running()):
		# La cámara acompaña a la tropa si se va del medio
		var d := _marca - centro
		var suelta := get_viewport_rect().size.y * .16 / zoom
		if d.length() > suelta:
			centro += d.normalized() * (d.length() - suelta) * minf(1, delta * 3)
	_camara()
	var l: Dictionary = Campania.LUGARES[Campania.e.lugar]
	maqueta.mover(_marca, viajando, l.lado, Maqueta.radio(Campania.e.lugar), delta)
	_mirar()
	_mover_destinos()
	maqueta.marcar_caminos("" if viajando else Campania.e.lugar, _encima)
	_mostrar_info()
	dibujo.queue_redraw()


func _mirar() -> void:
	_encima = ""
	_en_boton = false
	if viajando or ui.hay_cartel():
		return
	var arriba := get_viewport().gui_get_hovered_control()
	if arriba:
		if arriba.has_meta("lugar"):
			_encima = arriba.get_meta("lugar")
			_en_boton = true
		return
	var m := _mouse
	var cerca := 1.0
	for k: String in Campania.LUGARES:
		var d := a_pantalla(_lugar(k)).distance_to(m) / maxf(30, Maqueta.radio(k) * zoom * 1.25)
		if d < cerca:
			cerca = d
			_encima = k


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
						_al_dia()
				else:
					_pausar()
			KEY_M: _ver_todo()
			KEY_C: _ver_cuaderno()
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
			centro -= ev.relative / zoom / Vector2(1, sin(maqueta.inclinacion()))


func _clic() -> void:
	if viajando:
		return
	if _encima:
		if _encima == Campania.e.lugar:
			return
		if Campania.sitio_en(Campania.e.lugar):
			avisar("Estás sitiado: no se puede salir sin romper el cerco")
			return
		for s: Array in Campania.caminos_de(Campania.e.lugar):
			if s[1] == _encima:
				if Campania.propia(_encima):
					_confirmar(s[0])
				elif Campania.traba_conquista():
					avisar("%s es realista. %s se puede atacar" % [Campania.LUGARES[_encima].nombre, Campania.traba_conquista()])
				else:
					_confirmar_conquista(s[0])
				return
		avisar("%s no está a un tramo de %s: andá de a un lugar por vez" % [Campania.LUGARES[_encima].nombre, Campania.LUGARES[Campania.e.lugar].nombre])


func _ver_todo() -> void:
	_encuadrar(zoom > _zoom_entero() * 1.1)


# --- Dibujo ---

func _dibujar() -> void:
	for p: Dictionary in Campania.e.partidas:
		if not (viajando and Campania.viaje.get("camino", -1) == p.camino):
			_dibujar_partida(p)
	if not viajando and zoom >= DE_LEJOS:
		_dibujar_dias()
	for q: String in Campania.LUGARES:
		if zoom >= DE_LEJOS or not Campania.LUGARES[q].has("aldea") or q in [_encima, Campania.e.lugar]:
			_dibujar_lugar(q)


func _texto(p: Vector2, t: String, tam: int, c: Color, fuente: Font, lado := 0) -> void:
	var a := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var o := p + Vector2([-a / 2, 0.0, -a][lado], tam * .35)  # centrado, a la derecha o a la izquierda del punto
	dibujo.draw_string_outline(fuente, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 7, Color("22160e", c.a * .85))
	dibujo.draw_string(fuente, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)


## Cuántos días lleva cada camino que sale de acá.
func _dibujar_dias() -> void:
	for s: Array in Campania.caminos_de(Campania.e.lugar):
		if Campania.partida_en(s[0]).is_empty():
			_texto(a_pantalla(sobre(_rutas[s[0]], .5)) + Vector2(12, 0), _dias(Campania.CAMINOS[s[0]].dias), 18, Color("fff0c4"), Interfaz.NEGRITA, 1)


static func _dias(n: int) -> String:
	return "1 día" if n == 1 else "%d días" % n


## La marca de los sables, arriba de las figuras de la partida.
func _dibujar_partida(d: Dictionary) -> void:
	var r := clampf(zoom * 4.4, 10, 17)
	var p := maqueta.a_pantalla(sobre(_rutas[d.camino], .5), 1.35) - Vector2(0, r)
	dibujo.draw_circle(p + Vector2(1, 2), r + 2, Color(0, 0, 0, .35))
	dibujo.draw_circle(p, r + 1.5, Color("f0d9a0"))
	dibujo.draw_circle(p, r, Color("6d4a2c") if d.clase == "bandidos" else Interfaz.ROJO)
	dibujo.draw_texture_rect(Interfaz.ICONOS.choque, Rect2(p - Vector2.ONE * r * .72, Vector2.ONE * r * 1.44), false)
	if not viajando and not ui.hay_cartel() and Rect2(p - Vector2(r, r) * 1.3, Vector2(r * 2.6, r * 2.6 + 10 * zoom)).has_point(_mouse) and _encima == "":
		_texto(p + Vector2(0, -r - 14), Campania.rumor(d), 20, Color("ffe9b8"), Interfaz.NEGRITA)


## El nombre y lo más importante. La maqueta del pueblo la pone maqueta.gd.
func _dibujar_lugar(q: String) -> void:
	var l: Dictionary = Campania.LUGARES[q]
	var aca: bool = q == Campania.e.lugar and not viajando
	var tam := int((27.0 if l.ciudad else (19.0 if l.has("aldea") else 21.0)) * clampf(.62 + zoom * .11, .7, 1.12))
	var lado := a_pantalla(_lugar(q)) + Vector2((Maqueta.radio(q) * zoom * 1.12 + 6) * l.lado, -2)
	var mia := Campania.propia(q)
	_texto(lado, l.nombre, tam, Color("ffe680") if aca else (Color("fff4d6") if mia else Color("ffb3a1")), Interfaz.TITULOS, l.lado)
	var general := Campania.general_en(q)
	if Campania.sitio_en(q):
		_texto(lado + Vector2(0, tam * .9), "Sitiada: %s" % _dias(Campania.faltan()), int(tam * .75), Interfaz.NARANJA, Interfaz.NEGRITA, l.lado)
	elif general:
		_texto(lado + Vector2(0, tam * .9), general, int(tam * .7), Color("a9d3f2"), Interfaz.NEGRITA, l.lado)
	elif not mia and l.ciudad:
		_texto(lado + Vector2(0, tam * .9), "Realista", int(tam * .7), Interfaz.COLORADO, Interfaz.NEGRITA, l.lado)


func _armar_info() -> void:
	_info = ui._panel()
	_info.visible = false
	var r := ui._rico(310)
	r.add_theme_font_size_override("normal_font_size", 18)
	r.add_theme_font_size_override("bold_font_size", 18)
	_info.add_child(r)
	ui.raiz.add_child(_info)


## Al pasar el mouse por un lugar: quién lo tiene, cuántos lo defienden, voluntarios y días de viaje.
func _mostrar_info() -> void:
	_info.visible = _encima != "" and not _arrastra and not _en_boton
	if not _info.visible:
		_info_de = ""
		return
	if _info_de != _encima:
		_info_de = _encima
		(_info.get_child(0) as RichTextLabel).text = _datos(_encima)
		_info.reset_size()
	var p := a_pantalla(_lugar(_encima))
	var aire := Maqueta.radio(_encima) * zoom
	var v := get_viewport_rect().size
	var x := p.x - _info.size.x / 2
	var y := p.y + aire + 14
	if y + _info.size.y > v.y - 20:
		y = p.y - aire * 1.5 - 24 - _info.size.y
	_info.position = Vector2(clampf(x, 20, v.x - ANCHO_PANEL - _info.size.x), maxf(20, y))


func _datos(q: String) -> String:
	var l: Dictionary = Campania.LUGARES[q]
	var c: Dictionary = Campania.e.ciudades[q]
	var mia := Campania.propia(q)
	var t := "[b]%s[/b]   ·   %s %s" % [l.nombre, "Ciudad" if l.ciudad else "Pueblo", Interfaz._pintar("patriota", Color("a9d3f2")) if mia else Interfaz._pintar("realista", Interfaz.COLORADO)]
	if mia:
		var z: Array = ZONAS[Campania.zona(q)]
		t += "\n%s   ·   %d vecinos armados" % [Interfaz._pintar(z[0], z[1]), c.guarnicion]
		if c.barricada or c.canon:
			t += "\nDefensas: %s" % " y ".join(([_cuantas(c.barricada, "barricada")] if c.barricada else []) + (["un cañón"] if c.canon else []))
		t += "\n%s" % (_cuantas(Campania.e.voluntarios[q], "voluntario") if Campania.e.voluntarios[q] else "Sin voluntarios por ahora")
	else:
		var i := Campania.informe(q)
		t += "\nGuarnición: [b]%s[/b] hombres\nTomarlo paga %d pesos" % [str(i[0]) if i[0] == i[1] else "%d a %d" % i, Campania.premio(q)]
		var sabe := Campania.Red.sobre(Campania.e, q)
		if sabe:
			t += "\n" + Interfaz._pintar(sabe, Interfaz.DORADO)
	if Campania.e.red.gente.has(q):
		t += "\nTenés una informante: %s" % Campania.e.red.gente[q].nombre
	var general := Campania.general_en(q)
	if general:
		t += "\nAcá está [b]%s[/b]" % general
	if Campania.sitio_en(q):
		t += "\n" + Interfaz._pintar("Sitiada por unos %d realistas" % _redondo(Campania.e.sitio.hombres), Interfaz.NARANJA)
	if q == Campania.e.lugar:
		return t + "\n" + Interfaz._pintar("Estás acá", Interfaz.DORADO)
	for s: Array in Campania.caminos_de(Campania.e.lugar):
		if s[1] == q:
			return t + "\n" + Interfaz._pintar("A %s: clic para %s" % [_dias(Campania.CAMINOS[s[0]].dias), "viajar" if mia else "marchar"], Interfaz.DORADO)
	var d := Campania.distancias(Campania.e.lugar)
	return t + "\n" + Interfaz._pintar("A %s de viaje, de a un tramo por vez" % _dias(d[q]) if d.has(q) else "Hay que abrirse paso entre los realistas", Interfaz.APAGADO)


static func _cuantas(n: int, que: String) -> String:
	return "%d %s%s" % [n, que, "" if n == 1 else "s"]


# --- Paneles ---

func _armar_paneles() -> void:
	_destinos = Control.new()
	_destinos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(_destinos)
	var arriba := HBoxContainer.new()
	arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arriba.add_theme_constant_override("separation", 8)
	arriba.position = Vector2(24, 20)
	ui.raiz.add_child(arriba)
	for x: Array in [["pausa", "Pausa y opciones (Esc)", _pausar], ["guardar", "Guardar la partida", _ver_guardar], ["mapa", "Ver toda la campaña o volver a tu tropa (M)", _ver_todo], ["leyenda", "El capítulo y su objetivo", _ver_capitulo], ["cuaderno", "Cuaderno de campaña: tu palabra, la red, las banderas, los jefes y la copla (C)", _ver_cuaderno]]:
		var b := Button.new()
		b.icon = Interfaz.ICONOS[x[0]]
		b.tooltip_text = x[1]
		b.custom_minimum_size = Vector2(58, 58)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(x[2])
		ui._animar(b)
		arriba.add_child(b)
		if x[0] == "cuaderno":
			b.name = "Cuaderno"
			_estado.cuaderno = b
	# Qué hacer: en qué anda el capítulo y el contrato
	_estado.que = PanelContainer.new()
	_estado.que.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estado.que.add_theme_stylebox_override("panel", Adornos.Marco.new(20, 14))
	_estado.que.position = Vector2(24, 90)
	ui.raiz.add_child(_estado.que)

	_armar_barra()

	# El aviso de una ciudad sitiada, arriba y al medio del mapa
	_estado.sitio = PanelContainer.new()
	_estado.sitio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estado.sitio.add_theme_stylebox_override("panel", Adornos.Marco.new(24, 10, Color("6d1a16", .95)))
	ui.raiz.add_child(_estado.sitio)
	_estado.sitio.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_estado.sitio.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_estado.sitio.offset_left = -ANCHO_PANEL / 2.0
	_estado.sitio.offset_right = -ANCHO_PANEL / 2.0
	_estado.sitio.offset_top = 20
	_estado.cerco = ui._titulo("", 24)
	_estado.cerco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estado.sitio.add_child(_estado.cerco)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Adornos.Marco.new(4, 4))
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
	aviso.offset_bottom = -ALTO_BARRA - 44


## La barra de abajo: fecha, plata, hombres, descanso y grado. Los hombres abren la tropa.
func _armar_barra() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Adornos.Marco.new(20, 8))
	ui.raiz.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_left = 24
	p.offset_top = -24 - ALTO_BARRA
	p.offset_bottom = -24
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	for x: Array in [["fecha", "calendario"], ["plata", "moneda"], ["hombres", "hombres"], ["descanso", "fogata"], ["grado", "grado"]]:
		if x[0] != "fecha":
			var raya := VSeparator.new()
			var e := StyleBoxLine.new()
			e.color = Color(Adornos.FILO, .5)
			e.vertical = true
			raya.add_theme_stylebox_override("separator", e)
			h.add_child(raya)
		var c := HBoxContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("separation", 12)
		if x[0] == "hombres":
			var b := Button.new()
			b.name = "Hombres"
			b.icon = Interfaz.ICONOS.hombres
			b.add_theme_font_size_override("font_size", 22)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(func():
				if not viajando:
					_ver_tropa())
			ui._animar(b)
			b.mouse_entered.connect(_detalle_tropa.bind(true))
			b.mouse_exited.connect(_detalle_tropa.bind(false))
			_estado.hombres = b
			h.add_child(b)
			continue
		c.add_child(ui._icono(x[1], 26))
		var v := ui._columna(-5)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(v)
		var l := ui._titulo("", 22)
		v.add_child(l)
		var a := Label.new()
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.add_theme_font_size_override("font_size", 16)
		a.add_theme_color_override("font_color", Interfaz.APAGADO)
		v.add_child(a)
		_estado[x[0]] = l
		_estado[x[0] + "_pie"] = a
		h.add_child(c)
	_tropa = PanelContainer.new()
	_tropa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tropa.visible = false
	ui.raiz.add_child(_tropa)


## Las unidades, una por una, arriba del botón de los hombres.
func _detalle_tropa(ver: bool) -> void:
	_tropa.visible = ver
	if not ver:
		return
	for x in _tropa.get_children():
		_tropa.remove_child(x)
		x.queue_free()
	var v := ui._columna(6)
	_tropa.add_child(v)
	v.add_child(ui._titulo("Tu tropa", 26))
	for f: Dictionary in Campania.e.ejercito:
		var q := Interfaz.Tarjeta.new()
		q.tipo = f.tipo
		q.cat = f.cat
		q.hombres = f.hombres
		q.inicial = maxi(1, Campania.de_ficha(f))
		q.custom_minimum_size.x = 220
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(q)
	_tropa.reset_size()
	var b: Rect2 = _estado.hombres.get_global_rect()
	_tropa.position = Vector2(b.get_center().x - _tropa.size.x / 2, ui.raiz.size.y - 24 - ALTO_BARRA - 10 - _tropa.size.y)


func avisar(t: String) -> void:
	aviso.text = t
	aviso.modulate.a = 1
	var w := aviso.create_tween()
	if aviso.has_meta("w") and aviso.get_meta("w").is_valid():
		aviso.get_meta("w").kill()
	aviso.set_meta("w", w)
	w.tween_property(aviso, "modulate:a", 0.0, .6).set_delay(2.4)


func _boton(donde: Control, t: String, accion: Callable, traba := "", icono := "") -> Button:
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
	_estado.fecha_pie.text = "Día %d de campaña" % (e.dia + 1)
	_estado.plata.text = str(e.plata)
	_estado.plata_pie.text = "pesos"
	_estado.hombres.text = "%d de %d hombres" % [Campania.hombres(), Campania.tope()]
	var c := Campania.cansancio()
	_estado.descanso.text = ["Descansada" if e.peleas == 0 and e.sin_descanso == 0 else "En condiciones", "Cansada", "Agotada"][c]
	_estado.descanso.add_theme_color_override("font_color", [Interfaz.VERDE, Interfaz.NARANJA, Interfaz.COLORADO][c])
	_estado.descanso_pie.text = ["La tropa" if e.sin_descanso == 0 else "%s sin descansar" % _dias(e.sin_descanso), "Pelea con moral baja", "Se te van hombres"][c]
	_estado.grado.text = Campania.GRADOS[e.grado].nombre if e.jefe else "Sin grado"
	_estado.grado_pie.text = "Con %s" % e.jefe if e.contrato else ("Sin contrato" if e.jefe else "Sin general")
	_estado.sitio.visible = not e.sitio.is_empty()
	if e.sitio:
		_estado.cerco.text = "%s sitiada: %s" % [Campania.LUGARES[e.sitio.lugar].nombre, "hoy es el asalto" if Campania.faltan() == 0 else "el asalto es en %s" % _dias(Campania.faltan())]
		_estado.sitio.reset_size.call_deferred()
	_armar_que_hacer()
	_armar_destinos()
	_armar_lugar()
	# El cuaderno brilla si hay avisos sin leer
	_estado.cuaderno.modulate = Color(1.5, 1.3, .8) if e.red.sin_leer else Color.WHITE
	_info_de = ""
	maqueta.actualizar("" if viajando else e.lugar)


## Arriba a la izquierda: el objetivo del capítulo y el contrato, con lo que llevás cumplido de cada uno.
func _armar_que_hacer() -> void:
	var p: PanelContainer = _estado.que
	for x in p.get_children():
		p.remove_child(x)
		x.queue_free()
	var e := Campania.e
	var v := ui._columna(7)
	p.add_child(v)
	v.add_child(ui._titulo("Qué hacer", 26))
	var l := [[Capitulos.resumen(), Campania.OBJETIVO.filter(func(k: String): return Campania.propia(k)).size(), Campania.OBJETIVO.size()]]
	if e.contrato:
		l.append(["[b]Contrato con %s.[/b] %d de %d victorias, %s" % [e.contrato.jefe, e.contrato.victorias, Campania.CONTRATO.victorias, _plazo()], e.contrato.victorias, Campania.CONTRATO.victorias])
	elif e.jefe:
		l.append(["[b]Contrato.[/b] " + _donde_firmar(), 0, 0])
	else:
		l.append(["[b]Conseguir un general.[/b] Con %d hombres, presentate ante Güemes, en %s, o Belgrano, en %s" % [Campania.PARA_JEFE, Campania.LUGARES[Campania.sede("Güemes")].nombre, Campania.LUGARES[Campania.sede("Belgrano")].nombre], 0, 0])
	for p_: Dictionary in e.palabra.slice(0, 2):
		l.append(["[b]Tu palabra.[/b] %s %s" % [Campania.Promesas.TODAS[p_.id].promesa, Interfaz._pintar(Campania.Promesas.estado(e, p_), Interfaz.APAGADO)], 0, 0])
	if e.palabra.size() > 2:
		l.append([Interfaz._pintar("Y %d más en el cuaderno" % (e.palabra.size() - 2), Interfaz.APAGADO), 0, 0])
	for x: Array in l:
		var r := ui._rico(290)
		r.add_theme_font_size_override("normal_font_size", 19)
		r.add_theme_font_size_override("bold_font_size", 19)
		r.text = x[0]
		v.add_child(r)
		if x[2]:
			v.add_child(Adornos.Pasos.new(x[1], x[2]))
	p.reset_size.call_deferred()


## Un botón al lado de cada lugar al que se puede ir desde acá.
func _armar_destinos() -> void:
	for x in _destinos.get_children():
		_destinos.remove_child(x)
		x.queue_free()
	var e := Campania.e
	if viajando or Campania.sitio_en(e.lugar):
		return
	for s: Array in Campania.caminos_de(e.lugar):
		var mia := Campania.propia(s[1])
		if not mia and not e.jefe:
			continue
		var d: Dictionary = Campania.LUGARES[s[1]]
		var traba := "" if mia else Campania.traba_conquista()
		var con := "" if mia else Campania.ofensiva_en(s[1])
		var p := Campania.partida_en(s[0]) if mia else {}
		var b := _boton(_destinos, ("Viajar" if mia else "Conquistar") + (" con " + con if con else ""), (_confirmar if mia else _confirmar_conquista).bind(s[0]), traba, "pasos" if mia else "batalla")
		b.name = ("Ir_" if mia else "Tomar_") + s[1]
		b.set_meta("lugar", s[1])
		b.set_meta("texto", b.text)
		b.tooltip_text = "%s, %s" % [d.nombre, _dias(Campania.CAMINOS[s[0]].dias)] + ("\n" + traba if traba else "") + ("\nEn ese camino: %s" % Campania.rumor(p) if p else "")
		b.add_theme_font_override("font", Interfaz.TEXTO)
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_constant_override("icon_max_width", 20)
		for c: Array in [["normal", "1f4e96" if mia else "7d211b"], ["hover", "3268b0" if mia else "a32c24"], ["pressed", "1b3d6d" if mia else "5e1712"], ["disabled", "241a14"]]:
			b.add_theme_stylebox_override(c[0], ui._caja(Color(c[1]), 12, 5, Interfaz.NARANJA if p else (Interfaz.DORADO if traba == "" else Color("6b5636"))))
		b.add_theme_color_override("font_color", Color.WHITE)


## Los acompaña con el mapa. Si el lugar quedó fuera de la vista, van contra el borde y dicen cuál es.
func _mover_destinos() -> void:
	_destinos.visible = not viajando and zoom >= DE_LEJOS
	if not _destinos.visible:
		return
	var v := get_viewport_rect().size
	var ve := Rect2(24, 90, v.x - ANCHO_PANEL - 72, v.y - ALTO_BARRA - 130)
	var ocupado: Array[Rect2] = [_estado.que.get_rect().grow(6)]
	for b: Button in _destinos.get_children():
		var k: String = b.get_meta("lugar")
		var c := a_pantalla(_lugar(k))
		var fuera := not ve.grow(10).has_point(c)
		var t: String = b.get_meta("texto") + (" a " + Campania.LUGARES[k].nombre if fuera else "")
		if fuera and not Campania.propia(k):
			t = "%s: %s" % [Campania.LUGARES[k].nombre, b.get_meta("texto").to_lower()]
		if b.text != t:
			b.text = t
			b.reset_size()
		var l: int = Campania.LUGARES[k].lado
		var p := c + Vector2(Maqueta.radio(k) * zoom * 1.12 + 6, 16 if l == 1 else -18)
		if Campania.LUGARES[k].has("jefe") and l == 1:
			p.y += 18  # abajo del nombre va el del general
		var r := Rect2(p.clamp(ve.position, ve.end - b.size), b.size)
		for i in ocupado.size():
			for o in ocupado:
				if o.intersects(r):
					if o == ocupado[0]:
						r.position.x = o.end.x + 2
					else:
						r.position.y = o.end.y + 4
		ocupado.append(r)
		b.position = r.position


func _armar_lugar() -> void:
	for x in _panel.get_children():
		_panel.remove_child(x)
		x.queue_free()
	_panel.visible = not viajando
	var e := Campania.e
	var l: Dictionary = Campania.LUGARES[e.lugar]
	var foto := Adornos.Foto.new(Adornos.foto_de_lugar(e.lugar, l), ALTO_FOTO)
	foto.hasta = .74
	_panel.add_child(foto)
	var aire_ := MarginContainer.new()
	for x: Array in [["left", 24], ["right", 24], ["top", 10], ["bottom", 18]]:
		aire_.add_theme_constant_override("margin_" + x[0], x[1])
	_panel.add_child(aire_)
	var v := ui._columna(8)
	v.custom_minimum_size.x = ANCHO_PANEL - 56
	aire_.add_child(v)
	# Deja ver la foto; se achica si los botones no entran
	var cielo := Control.new()
	cielo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cielo.custom_minimum_size.y = ALTO_FOTO - 78
	v.add_child(cielo)
	_que_entre_lugar.call_deferred(cielo)
	var nombre := ui._titulo(l.nombre, 42)
	nombre.add_theme_color_override("font_outline_color", Color("1a1412"))
	nombre.add_theme_constant_override("outline_size", 10)
	v.add_child(nombre)
	var cinta := Adornos.Cinta.new(6, false)
	cinta.realista = not Campania.propia(e.lugar)
	v.add_child(cinta)
	var z: Array = ZONAS[Campania.zona(e.lugar)]
	var sitio := Campania.sitio_en(e.lugar)
	var general := Campania.general_en(e.lugar)
	var r := ui._rico(ANCHO_PANEL - 56)
	r.text = "%s · %s\n%s" % ["Base de %s" % general if general else "Ciudad" if l.ciudad else "Pueblo", Interfaz._pintar(z[0], z[1]), l.texto]
	if sitio:
		r.text = Interfaz._pintar("[b]Sitiada[/b] por unos %d realistas. El asalto es en %s." % [_redondo(sitio.hombres), _dias(Campania.faltan())], Interfaz.NARANJA) + "\nLa defienden %d vecinos y vos, con %d hombres." % [e.ciudades[e.lugar].guarnicion, Campania.en_pie()]
	r.add_theme_font_size_override("normal_font_size", 19)
	r.name = "Texto"
	# Con la foto achicada, el texto queda sobre el cielo claro
	r.add_theme_color_override("font_outline_color", Color("1a1412"))
	r.add_theme_constant_override("outline_size", 7)
	v.add_child(r)
	_accion(v, "Tu tropa", "%d %s para reclutar" % [e.voluntarios[e.lugar], "voluntario" if e.voluntarios[e.lugar] == 1 else "voluntarios"] if e.voluntarios[e.lugar] else "Sin voluntarios por ahora", "hombres", _ver_tropa)
	var alcanza := Habilidades.puede_alguna(e.habilidades, e.experiencia)
	var tuyo := _accion(v, "Tu general", "Podés aprender una habilidad" if alcanza else "%d puntos de experiencia" % e.experiencia, "G", _ver_general)
	tuyo.name = "General"
	if alcanza:
		tuyo.add_theme_color_override("font_color", Interfaz.VERDE)
	if e.jefe:
		_accion(v, "Defensas", "%d vecinos" % e.ciudades[e.lugar].guarnicion, "defensa", _ver_defensas).name = "Defensas"
	if sitio:
		_accion(v, "Esperar el asalto", "Defenderla con los vecinos", "saltear", _esperar_asalto)
		_accion(v, "Salir a romper el cerco", "Pelear afuera, a campo abierto", "batalla", _romper_cerco, Campania.traba_salida())
	elif general and e.jefe == "":
		var traba := Campania.traba_jefe()
		_accion(v, "Presentarte ante %s" % general, "Te ofrece ser capitán", "grado", _presentarse, traba)
	elif Campania.puede_firmar():
		_accion(v, "Firmar con %s" % general, "Un contrato nuevo", "grado", _ofrecer)
	if not sitio and Campania.zonas_de_expedicion():
		_accion(v, "Ir de expedición", "Buscar pelea en los alrededores", "batalla", _elegir_expedicion).name = "Expedicion"
	_accion(v, "Descansar %d días" % Campania.DESCANSO, "Se recupera el ánimo", "fogata", _descansar, "" if e.peleas > 0 or e.sin_descanso > 0 else "La tropa ya está descansada")
	_panel.reset_size.call_deferred()


## Un renglón del panel: el ícono, qué se hace y, abajo, un dato. Con una traba queda apagado y la dice.
func _accion(donde: Container, t: String, dato: String, icono: String, accion: Callable, traba := "") -> Button:
	var b := Button.new()
	b.text = t
	b.disabled = traba != ""
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 64
	b.add_theme_font_size_override("font_size", 23)
	for e: Array in [["normal", "3a281c"], ["hover", "63452e"], ["pressed", "7a4b22"], ["disabled", "1c1410"]]:
		var s := ui._caja(Color(e[1], .92), 14, 5, Color("6b5636") if e[0] == "disabled" else Adornos.FILO)
		s.content_margin_left = 60
		b.add_theme_stylebox_override(e[0], s)
	var pie := ui._subtitulo(b, traba if traba else dato, 18)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	pie.offset_left = 60
	pie.offset_top += 3
	pie.add_theme_color_override("font_color", Color("8a7a60") if traba else Color("d6c4a0"))
	var i := ui._icono(icono, 28)
	b.add_child(i)
	i.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE)
	i.offset_left += 16
	i.offset_right += 16
	i.modulate.a = .4 if traba else 1.0
	b.pressed.connect(accion)
	ui._animar(b)
	donde.add_child(b)
	return b


## Achica el hueco de la foto lo que haga falta para que el panel no se salga de la pantalla.
## Si no alcanza (Jujuy, con muchos vecinos y avisos), junta los renglones y saca la descripción.
func _que_entre_lugar(cielo: Variant) -> void:
	if not is_instance_valid(cielo) or not cielo.is_inside_tree():
		return
	await get_tree().process_frame
	if not is_instance_valid(cielo):
		return
	var sobra := _panel.get_combined_minimum_size().y + 44 - ui.raiz.size.y
	if sobra > 0:
		var hueco: float = cielo.custom_minimum_size.y
		cielo.custom_minimum_size.y = maxf(0, hueco - sobra)
		sobra -= hueco
	if sobra > 0:
		var v: VBoxContainer = cielo.get_parent()
		v.add_theme_constant_override("separation", 4)
		sobra -= 4 * (v.get_child_count() - 1)
		if sobra > 0 and v.has_node("Texto"):
			var r: RichTextLabel = v.get_node("Texto")
			r.text = r.text.get_slice("\n", 0)
			await get_tree().process_frame
	_panel.reset_size.call_deferred()


# --- En el lugar ---

func _ver_tropa() -> void:
	var t := Tropa.new(ui)
	t.cambio.connect(func():
		Campania.guardar()
		actualizar())
	ui.cartel("Tu tropa", t, [["Listo", func(): pass]], 1250)


## El árbol de habilidades.
func _ver_general() -> void:
	var e := Campania.e
	var v := ui._columna(16)
	var r := ui._rico(1400)
	r.text = "[center]Experiencia: [b]%s[/b] puntos   ·   Habilidades: [b]%d[/b] de %d\n%s[/center]" % [e.experiencia, e.habilidades.size(), Habilidades.TODAS.size(),
		Interfaz._pintar("Cada victoria da un punto por cada hombre del rival. Las órdenes se dan en la batalla: una por turno, y cada una una vez por batalla.", Interfaz.APAGADO)]
	v.add_child(r)
	var a := Arbol.crear(ui, e.habilidades, e.experiencia)
	a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	a.elegida.connect(_aprender)
	v.add_child(a)
	ui.con("general", 110).cartel("Tu general" + (": " + Campania.nombre() if Campania.nombre() else ""), v, [["Listo", actualizar], ["Cambiar nombre", _renombrar]], 1400)


func _renombrar() -> void:
	ui.pedir_nombre(Campania.nombre(), Campania.NOMBRE_MAX, func(n: String):
		Campania.e.nombre = Campania.limpiar_nombre(n)
		Campania.guardar()
		_ver_general(), _ver_general)


func _aprender(cual: String) -> void:
	var h: Dictionary = Habilidades.TODAS[cual]
	ui.cartel(h.nombre, "[center]%s\n\nCuesta [b]%d[/b] de tus %d puntos de experiencia.[/center]" % [h.texto, Habilidades.costo(cual), Campania.e.experiencia],
		[["Aprender", func(): Campania.aprender(cual); actualizar(); _ver_general()], ["Volver", _ver_general]], 640)


func _descansar() -> void:
	Campania.descansar()
	Campania.guardar()
	actualizar()
	if not Campania.asalto_hoy():
		avisar("La tropa descansó %d días" % Campania.DESCANSO)
		_fogon(true)
		return
	_al_dia()


func _fogon(con_truco: bool) -> void:
	var truco := func():
		await Aventuras.truco(self)
		_fogon(false)
	Fogon.mostrar(ui, func():
		actualizar()
		_al_dia(), truco if con_truco else Callable())


func _ver_cuaderno() -> void:
	if viajando or ui.hay_cartel():
		return
	var c := Cuaderno.new(ui)
	c.cambio.connect(func():
		Campania.guardar()
		actualizar())
	c.recorrer.connect(func(): ui.elegir(_recorrer_campania.bind(_ver_cuaderno)))
	c.imagen.connect(_guardar_copla)
	ui.cartel("Cuaderno de campaña", c, [["Listo", actualizar]], 1200)


## Guarda la copla como imagen y dice dónde quedó.
func _guardar_copla() -> void:
	var a := await Cuaderno.guardar_imagen(ui)
	avisar("La copla quedó en %s" % a if a else "No se pudo guardar la imagen")


## La cámara va de batalla en batalla, en orden.
func _recorrer_campania(luego := func(): pass) -> void:
	var antes := viajando
	viajando = true
	ui.raiz.visible = false
	var r := Recorrido.new()
	add_child(r)
	r.ver(Campania.e, func(l: String):
		if _vuelo:
			_vuelo.kill()
		_vuelo = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_vuelo.tween_property(self, "zoom", 3.6, 1.3)
		_vuelo.tween_property(self, "centro", _lugar(l) + Vector2(ANCHO_PANEL / 2.0, 20) / 3.6, 1.3))
	await r.termino
	r.queue_free()
	ui.raiz.visible = true
	viajando = antes
	_encuadrar(false)
	luego.call()


signal _dicho(cual: int)


## Un encuentro en el camino, escrito: cuando las escenas están apagadas.
func charla_escrita(charla: Dictionary) -> Dictionary:
	var botones := range(charla.respuestas.size()).map(func(i: int): return [charla.respuestas[i][0], func(): _dicho.emit.call_deferred(i)])
	ui.con("voluntarios").cartel(charla.nombre, "[center][i]—%s[/i][/center]" % "\n".join(charla.dice), botones, 760, true)
	var i: int = await _dicho
	ui.con("voluntarios").cartel(charla.nombre, "[center][i]—%s[/i][/center]" % charla.respuestas[i][1], [["Seguir viaje", func(): _dicho.emit.call_deferred(-1)]], 760)
	await _dicho
	return {elegida = i}


## Te presentás ante el general de acá: te explica qué ofrece, y se puede aceptar o pensarlo.
func _presentarse() -> void:
	var con := Campania.puede_firmar()
	if con == "":
		return
	if Campania.nombre() == "":
		# Una partida de antes de que se eligiera el nombre
		ui.pedir_nombre("", Campania.NOMBRE_MAX, func(n: String):
			Campania.e.nombre = Campania.limpiar_nombre(n)
			Campania.guardar()
			_charlar(con), func(): pass)
		return
	_charlar(con)


func _charlar(con: String) -> void:
	var salida := await Momentos.presentarse(self, son, "primera", con)
	if salida.has("elegida"):
		# Los generales se acuerdan de lo que dijiste del valle
		Campania.e.valle = salida.elegida
		Campania.e.valle_con = con
		Campania.guardar()
	if not salida.has("acepta"):
		_proponer(con)  # las escenas están apagadas o se salteó
	elif salida.acepta:
		_alistarse()
	else:
		avisar("%s espera tu respuesta" % con)


func _proponer(con: String) -> void:
	ui.con("despacho").cartel("La propuesta de %s" % con, "[center]%s te ofrece el grado de [b]capitán[/b], %s.\n\n[b]Tu contrato:[/b] %s[/center]" % [con, _oferta(con), _condiciones()],
		[["Firmar", _alistarse], ["Ahora no", func(): pass]], 800)


func _oferta(con: String) -> String:
	var p: Dictionary = Campania.PAGA_GENERAL[con]
	return "[b]%d pesos[/b] y hasta [b]%d[/b] %s" % [p.adelanto, p.hombres, "jinetes" if p.tipo == "C" else "infantes"]


## La gente que entró al firmar: " y 20 jinetes", o nada.
func _regalo() -> String:
	var r: Dictionary = Campania.e.get("regalo", {})
	var t := []
	if r.get("C", 0):
		t.append("[b]%d[/b] jinetes" % r.C)
	if r.get("I", 0):
		t.append("[b]%d[/b] infantes" % r.I)
	return "" if t.is_empty() else " y " + " y ".join(t)


func _alistarse() -> void:
	var antes := Campania.hombres()
	Campania.firmar()
	actualizar()
	var e := Campania.e
	var porque: String = {
		"Güemes": "Güemes tampoco se entendió con Rondeau, y no olvida quién frenó a los realistas cuando la orden era irse.",
		"Belgrano": "Belgrano heredó un ejército golpeado y prefiere recuperarte antes que perderte.",
	}[e.jefe]
	ui.con("ascenso").cartel("Capitán, otra vez", "[center][i]%s Te toma bajo su mando con el grado de capitán.[/i]\n\nLlegaste en [b]%s[/b], con [b]%d[/b] hombres y [b]%d[/b] %s.\n\nTe da [b]%d pesos[/b]%s. Ahora podés llevar hasta [b]%d[/b] hombres en [b]%d[/b] unidades, con caballería y cañones, y salir de expedición a territorio realista desde Humahuaca y Orán.\n\n[b]Tu contrato:[/b] %s Con tres contratos cumplidos volvés a ser coronel.[/center]" % [
		porque, _dias(e.dia), antes, e.victorias, "victoria" if e.victorias == 1 else "victorias", Campania.PAGA_GENERAL[e.jefe].adelanto, _regalo(), Campania.tope(), Campania.max_fichas(), _condiciones()], [["Seguir", func(): pass], ["Menú principal", _al_menu]], 800)


func _plazo() -> String:
	var n := Campania.quedan()
	return Interfaz._pintar("queda 1 día" if n == 1 else ("vence hoy" if n <= 0 else "quedan %d días" % n), Interfaz.NARANJA if n <= 30 else Interfaz.VERDE)


func _parte_guerra() -> String:
	var e := Campania.e
	return "[b]%d[/b] %s y [b]%d[/b] %s" % [e.victorias, "victoria" if e.victorias == 1 else "victorias", e.derrotas, "derrota" if e.derrotas == 1 else "derrotas"]


func _condiciones() -> String:
	var grado: int = maxi(Campania.e.grado, 1)
	return "ganar [b]%d batallas[/b] contra 80 hombres o más en [b]%d días[/b]. Al cumplirlo cobrás [b]%d pesos[/b]%s." % [Campania.CONTRATO.victorias, Campania.CONTRATO.dias, Campania.CONTRATO.premio,
		" y ascendés a %s" % Campania.GRADOS[grado + 1].nombre.to_lower() if grado < Campania.GRADOS.size() - 1 else ""]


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
	t += "Como el anterior venció, no hay plata por adelantado" + (", pero te suma [b]%d[/b] hombres de infantería." % Campania.refuerzo() if Campania.refuerzo() else ".") if e.vencido else "Al firmar te da %s." % _oferta(con)
	if con != e.jefe:
		t += " Pasás a servir a %s y conservás tropa, plata y grado." % con
	ui.con("despacho").cartel("Contrato con %s" % con, t + "[/center]", [["Firmar", _firmar], ["Ahora no", func(): pass]], 800)


func _firmar() -> void:
	var antes: String = Campania.e.jefe
	var vencido: bool = Campania.e.vencido
	Campania.firmar()
	actualizar()
	if Campania.e.jefe != antes:
		await Momentos.presentarse(self, son, "cambia", Campania.e.jefe, vencido)
	else:
		await Momentos.informe(self, son, "contrato")
	var entran := _regalo().replace("[b]", "").replace("[/b]", "")
	avisar("Contrato firmado con %s: tenés %d días%s" % [Campania.e.jefe, Campania.quedan(), ". Cobraste la paga" + entran if not vencido else ""])


func _donde_firmar() -> String:
	return "Para otro contrato, presentate ante Güemes, en %s, o Belgrano, en %s." % [Campania.LUGARES[Campania.sede("Güemes")].nombre, Campania.LUGARES[Campania.sede("Belgrano")].nombre]


static func _redondo(n: int) -> int:
	return roundi(n / 10.0) * 10


## Muestra, si hay, la próxima noticia de la guerra. Devuelve si había.
func _noticia(luego: Callable, solo_carteles := false) -> bool:
	var n := Campania.leer_noticia(solo_carteles)
	if n.is_empty():
		if Campania.e.perdida and not solo_carteles:
			son.tocar_uno("derrota")
			ui.con("derrota").cartel("El norte está perdido", "[center]Salta y Tucumán cayeron en manos realistas. Los generales cruzan el río con lo que queda del ejército y ya no hay adónde volver.\n\nLlegaste hasta [b]%s[/b], con %s.[/center]" % [Campania.fecha(), _parte_guerra()],
				[["Cargar una partida", _ver_cargar_o.bind(func(): _noticia(luego))], ["Menú principal", _al_menu]], 760)
			viajando = true
			return true
		return false
	var l: Dictionary = Campania.LUGARES[n.lugar]
	actualizar()
	match n.clase:
		"sitio":
			son.tocar("alarma", 0.0)
			var s := Campania.sitio_en(n.lugar)
			if s.is_empty():
				return _carta(luego)
			var t := "[center]Llega un chasqui a todo galope: una columna de unos [b]%d[/b] realistas rodeó %s. La defienden [b]%d[/b] vecinos.\n\nEl asalto será en [b]%s[/b]. " % [_redondo(s.hombres), l.nombre, Campania.e.ciudades[n.lugar].guarnicion, _dias(Campania.faltan())]
			t += "Estás adentro: podés preparar la defensa o salir a romper el cerco." if Campania.adentro(n.lugar) else "Si nadie va, hay %d %% de probabilidad de que caiga. Se la puede socorrer desde cualquier lugar vecino." % roundi(Campania.chance_de_caer() * 100)
			ui.con("sitio").cartel("¡%s sitiada!" % l.nombre, t + "[/center]", [["Seguir", luego]], 760)
		"cayo":
			ui.con("cayo").cartel("Cayó %s" % l.nombre, "[center]Los realistas entraron en %s y levantaron la bandera del rey. Desde ahí amenazan a los lugares vecinos.\n\nSe la puede reconquistar.[/center]" % l.nombre, [["Seguir", luego]], 700)
		"recuperada":
			ui.con("recuperada").cartel("Recuperaron %s" % l.nombre, "[center]Una partida de gauchos entró de madrugada en %s y los realistas la dejaron. Vuelve a ser patriota, con [b]%d[/b] hombres de guarnición.[/center]" % [l.nombre, Campania.e.ciudades[n.lugar].guarnicion], [["Seguir", luego]], 700)
		"resistio":
			ui.con("defensa").cartel("%s resistió" % l.nombre, "[center]Los vecinos rechazaron el asalto desde las azoteas y la columna se volvió al norte. La guarnición quedó golpeada: [b]%d[/b] hombres.[/center]" % Campania.e.ciudades[n.lugar].guarnicion, [["Seguir", luego]], 700)
		"ofensiva":
			var o: Dictionary = Campania.e.ofensiva
			if o.is_empty() or o.lugar != n.lugar:
				return _carta(luego)
			ui.con("despacho").cartel("%s marcha sobre %s" % [o.jefe, l.nombre], "[center]Llega un chasqui: %s va a atacar %s en [b]%s[/b].\n\nSi marchás sobre el pueblo antes de ese plazo, sus hombres pelean a tu lado en el asalto. Si no vas, lo intenta solo.[/center]" % [o.jefe, l.nombre, _dias(maxi(1, o.vence - Campania.e.dia))], [["Seguir", luego]], 760)
		"ofensiva_gana":
			ui.con("recuperada").cartel("%s tomó %s" % [n.jefe, l.nombre], "[center]La columna de %s entró en %s y levantó la bandera de la patria. El pueblo es patriota.[/center]" % [n.jefe, l.nombre], [["Seguir", luego]], 700)
		"ofensiva_pierde":
			ui.con("cayo").cartel("%s no pudo con %s" % [n.jefe, l.nombre], "[center]La columna de %s se volvió con bajas. La guarnición realista quedó golpeada: [b]%d[/b] hombres.[/center]" % [n.jefe, Campania.e.ciudades[n.lugar].guarnicion], [["Seguir", luego]], 700)
		"potosi":
			son.tocar_rato("campanas", 7.0)
			ui.con("potosi").cartel("Potosí es patriota", "[center][i]Por primera vez en años, las campanas de la Villa Imperial tocan por la patria. La plata del Cerro Rico ya no paga los ejércitos del rey.[/i]\n\nLo lograste en [b]%s[/b], con %s. Es lo más al norte que llega esta campaña.%s\n\nDel otro lado quedan Chuquisaca y La Paz, y desde ahí van a querer recuperarla.[/center]" % [_dias(Campania.e.dia), _parte_guerra(), "" if Campania.propia("tupiza") else " Para cerrar el capítulo falta recuperar [b]Tupiza[/b]."], [["Seguir", luego]], 800)
		"cartel":
			var botones: Array = n.get("opciones", []).map(func(o: Array): return [o[0], func():
				var dice := Campania.responder(o[1], o[2])
				actualizar()
				if dice:
					avisar(dice)
				luego.call()])
			ui.con(n.foto, 190).cartel(n.titulo, "[center]%s[/center]" % n.texto, botones if botones else [["Seguir", luego]], 820, botones.size() > 2)
		"capitulo":
			son.tocar("fusiles")
			_cierre(luego)
	return true


func _ver_capitulo() -> void:
	if not viajando:
		Capitulos.objetivo(ui, _cierre)


## El final del capítulo 1; luego es lo que sigue en el mapa.
func _cierre(luego := func(): pass) -> void:
	await Momentos.cierre(self, son)
	var x := {seguir = luego, menu = _al_menu}
	x.nueva = func():
		Capitulos.al_abrir = true
		_al_menu()
	x.recorrer = func(volver: Callable): _recorrer_campania(volver)
	x.imagen = _guardar_copla
	x.guardar = func(): _elegir_donde(func(pie := ""): Capitulos.final(ui, x, pie))
	Capitulos.cierre(ui, x)


## Muestra lo que falta contar y, si hoy asaltan la ciudad donde está la tropa, el asalto.
func _al_dia() -> void:
	if _carta(_al_dia):
		return
	if Campania.asalto_hoy():
		viajando = true
		actualizar()
		Campania.viaje = {}
		Campania.enfrentar_sitio("defensa")
		_evento(Campania.viaje.evento)


## Muestra, si hay, la noticia del contrato: ascenso, cumplido o vencido. Devuelve si había.
func _carta(luego := func(): pass) -> bool:
	if Campania.e.noticias or Campania.e.perdida or Campania.e.has("decide"):
		return _noticia(luego)
	var c := Campania.leer_carta()
	if c == "":
		return false
	var e := Campania.e
	var firma := _donde_firmar()
	var premio := "Cobraste [b]%d pesos[/b] por el contrato cumplido." % Campania.CONTRATO.premio
	if c == "vencido":
		ui.con("despacho").cartel("Se venció el contrato", "[center]Pasaron los %d días y no llegaste a las %d victorias: no hay premio ni ascenso. Conservás el grado y la tropa.\n\n%s Esta vez, sin plata por adelantado.[/center]" % [Campania.CONTRATO.dias, Campania.CONTRATO.victorias, firma], [["Seguir", luego]], 760)
	elif c == "cumplido":
		ui.con("despacho").cartel("Contrato cumplido", "[center]%s\n\n%s[/center]" % [premio, firma], [["Seguir", luego]], 760)
	else:
		_ascender(luego, premio, firma)
	return true


func _ascender(luego: Callable, premio: String, firma: String) -> void:
	var e := Campania.e
	await Momentos.ascenso(self, son)
	await Momentos.informe(self, son, e.grado)
	if e.grado == Campania.GRADOS.size() - 1:
		son.tocar("fusiles")  # salva de honor
		ui.con("ascenso").cartel("Coronel", "[center][i]Esta vez la carta de Buenos Aires trae otra cosa: te devuelven el grado que te quitaron por lo del valle. Los treinta que se quedaron con vos nunca dejaron de llamarte coronel.[/i]\n\nLo lograste en [b]%s[/b], con %s.\n\n%s Ahora podés llevar hasta [b]%d[/b] hombres.\n\nLa guerra sigue: podés firmar más contratos por la paga.[/center]" % [_dias(e.dia), _parte_guerra(), premio, Campania.tope()], [["Seguir", luego]], 820)
	else:
		var falta: int = Campania.GRADOS.size() - 1 - e.grado
		ui.con("ascenso").cartel("Ascenso a %s" % Campania.GRADOS[e.grado].nombre.to_lower(), "[center][i]%s[/i]\n\n%s Ahora podés llevar hasta [b]%d[/b] hombres.\n\nTe %s para volver a ser coronel. %s[/center]" % [
			"%s firma el ascenso: «Empieza a parecerse al coronel que fue»." % e.jefe if falta == 2 else "%s escribe a Buenos Aires: «El hombre del valle ha vuelto»." % e.jefe,
			premio, Campania.tope(), "falta [b]un contrato[/b]" if falta == 1 else "faltan [b]%d contratos[/b]" % falta, firma], [["Seguir", luego]], 780)


# --- Viajar ---

func _confirmar(camino: int) -> void:
	if viajando:
		return
	var c: Dictionary = Campania.CAMINOS[camino]
	var d_: String = c.b if c.a == Campania.e.lugar else c.a
	var d: Dictionary = Campania.LUGARES[d_]
	var p := Campania.partida_en(camino)
	var z := Campania.zona_de(camino)
	var t := "[center]Son [b]%s[/b] de viaje. " % _dias(c.dias)
	var sitio := Campania.sitio_en(d_)
	if sitio:
		t = "[center]%s está sitiada. Quedan [b]%s[/b] para el asalto y llegás en [b]%s[/b]. Son unos [b]%d[/b] realistas; vos llevás [b]%d[/b] hombres.\n\n" % [d.nombre, _dias(Campania.faltan()), _dias(c.dias), _redondo(sitio.hombres), Campania.en_pie()]
		if c.dias >= Campania.faltan():
			t += Interfaz._pintar("No llegás antes del asalto: si la ciudad cae, vas a tener que volver.", Interfaz.NARANJA) + "\n\n"
	if p:
		t += "En ese camino andan [b]%s[/b]: te los vas a cruzar." % Campania.rumor(p).to_lower()
	else:
		t += "%s: hay %d %% de probabilidad de que pase algo." % [ZONAS[z][0], roundi(Campania.chance_en(camino) * 100)]
	if Campania.cansancio():
		t += "\n\n" + Interfaz._pintar("Tu tropa está cansada: si hay pelea, empieza con la moral baja.", Interfaz.NARANJA)
	ui.con("viaje").cartel(("Socorrer %s" if sitio else "Viajar a %s") % d.nombre, t + "[/center]", [["Salir", _viajar.bind(camino)], ["Quedarse", func(): pass]], 620)


func _viajar(camino: int) -> void:
	Campania.salir(camino)
	viajando = true
	actualizar()
	var ev: Dictionary = Campania.viaje.evento
	var charla := Momentos.encuentro() if ev.is_empty() else {}
	await _marchar(0, .5 if ev or charla else 1.0)
	if charla:
		var salida := await Momentos.en_el_camino(self, son, charla)
		_premiar(charla, salida)
		await _marchar(.5, 1)
	if ev:
		_evento(ev)
	else:
		_llegar()


## Algunas respuestas en el camino traen plata o gente.
func _premiar(charla: Dictionary, salida: Dictionary) -> void:
	if not salida.has("elegida"):
		return
	var r: Array = charla.respuestas[salida.elegida]
	if r.size() > 2:
		avisar(Campania.premiar(r[2]))
		actualizar()


## Mueve la tropa por la ruta, entre dos partes del viaje.
func _marchar(de: float, a: float) -> void:
	var c: Dictionary = Campania.CAMINOS[Campania.viaje.camino]
	var ruta := _rutas[Campania.viaje.camino]
	var al_reves: bool = c.a != Campania.viaje.desde
	await _recorrer(_largo(ruta) * absf(a - de), POR_CAMINO, func(x: float):
		var t := lerpf(de, a, x)
		_mover_marca(sobre(ruta, 1 - t if al_reves else t)))


static func _largo(r: PackedVector2Array) -> float:
	var l := 0.0
	for i in r.size() - 1:
		l += r[i].distance_to(r[i + 1])
	return l


## Un tramo a paso parejo, que arranca y frena de a poco. en recibe qué parte va recorrida.
func _recorrer(largo: float, ritmo: float, en: Callable) -> void:
	if largo < .5:
		en.call(1.0)
		return
	var v := minf(ritmo, largo / FRENO)
	var tarda := largo / v + FRENO
	var w := create_tween()
	w.tween_method(func(t: float):
		var va := v * t * t / (2 * FRENO) if t < FRENO else v * (t - FRENO / 2)
		if t > tarda - FRENO:
			va = largo - v * (tarda - t) ** 2 / (2 * FRENO)
		en.call(va / largo), 0.0, tarda, tarda / velocidad)
	await w.finished


func _mover_marca(p: Vector2) -> void:
	_marca = p


func _seguir() -> void:
	if Campania.e.expedicion:
		_preguntar()
		return
	await _marchar(.5, 1)
	_llegar()


func _llegar() -> void:
	if Campania.sitio_en(Campania.viaje.hasta):
		_ante_el_cerco(Campania.acercarse())
		return
	_terminar_viaje(Campania.llegar())


## La tropa llega a una ciudad patriota sitiada.
func _ante_el_cerco(se_van: int) -> void:
	actualizar()
	var l: String = Campania.viaje.hasta
	if Campania.sitio_en(l).is_empty():
		_terminar_viaje(Campania.llegar() + se_van)  # se resolvió mientras venían
		return
	Campania.enfrentar_sitio("sitio")
	_evento(Campania.viaje.evento)


func _entrar_de_noche() -> void:
	Campania.viaje.evento = {}
	_terminar_viaje(Campania.llegar())


func _dejar_el_cerco() -> void:
	var v: Dictionary = Campania.viaje
	v.dias = v.get("vuelta", 0)
	var a: String = v.desde if v.desde != v.hasta else Campania.refugio(v.hasta, func(k: String): return k != v.hasta)
	if v.has("camino"):
		await _marchar(1, 0)
	_terminar_viaje(Campania.llegar(a), true)


func _romper_cerco() -> void:
	ui.con("sitio").cartel("Salir a romper el cerco", "[center]Peleás en campo abierto, sin los vecinos ni las barricadas, contra unos [b]%d[/b] realistas. Vos llevás [b]%d[/b] hombres.\n\nSi ganás, se levanta el sitio. %s Se puede salir una vez por día.[/center]" % [_redondo(Campania.e.sitio.hombres), Campania.en_pie(), "Si perdés, volvés adentro con los que queden." if Campania.base() == Campania.e.lugar else "Si perdés, la ciudad queda sola."],
		[["Salir", func(): viajando = true; Campania.enfrentar_sitio("sitio"); _pelear()], ["Quedarse", func(): pass]], 700)


func _esperar_asalto() -> void:
	var se_van := Campania.faltan()
	Campania.esperar_asalto()
	Campania.guardar()
	actualizar()
	if se_van:
		avisar("Pasaron %s" % _dias(se_van))
	_al_dia()


func _ver_defensas() -> void:
	var e := Campania.e
	var c: Dictionary = e.ciudades[e.lugar]
	var l: Dictionary = Campania.LUGARES[e.lugar]
	var v := ui._columna(10)
	var r := ui._rico(900)
	r.text = "[center][b]%d[/b] pesos   ·   [b]%d[/b] vecinos armados en %s\n%s[/center]" % [e.plata, c.guarnicion, l.nombre, Interfaz._pintar("Sirven aunque no estés: cuanto mejor defendida, menos se animan a sitiarla y más resiste.", Interfaz.APAGADO)]
	v.add_child(r)
	for k: String in Campania.DEFENSAS:
		var d: Dictionary = Campania.DEFENSAS[k]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		v.add_child(h)
		var b := _boton(h, "%s, %d pesos" % [d.nombre, d.costo], func(): Campania.defender(k); Campania.guardar(); actualizar(); _ver_defensas(), Campania.traba_defensa(k))
		b.custom_minimum_size.x = 300
		b.name = "Def_" + k
		var a := ui._rico(580)
		a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		a.text = {
			"barricada": "Cortan las calles. Hay [b]%d de %d[/b] líneas." % [c.barricada, d.tope],
			"canon": "Un cañón con sus artilleros, que pelea con vos. %s" % ("[b]Ya está.[/b]" if c.canon else "No hay."),
			"viveres": "El sitio dura %d días más antes del asalto. %s" % [Campania.VIVERES_DIAS, "[b]Ya hay.[/b]" if c.viveres else "No hay."],
			"milicia": "Vecinos que pelean a tus órdenes si asaltan la ciudad. Hasta [b]%d[/b]." % int(l.guarnicion * Campania.MILICIA_MAX),
		}[k]
		h.add_child(a)
	ui.con("defensas", 150).cartel("Defensas de %s" % l.nombre, v, [["Listo", func(): pass]])


func _terminar_viaje(se_van: int, vuelve := false) -> void:
	viajando = false
	maqueta.quedar(_marca, _lugar(Campania.e.lugar))
	_marca = _lugar(Campania.e.lugar)
	actualizar()
	_encuadrar(false)
	var t := ("Volviste a %s" if vuelve else "Llegaste a %s") % Campania.LUGARES[Campania.e.lugar].nombre
	if se_van:
		t += ". Desertaron %d hombres: la tropa está agotada" % se_van
	avisar(t)
	_al_dia()


# --- Conquistas ---

func _confirmar_conquista(camino: int) -> void:
	if viajando:
		return
	var c: Dictionary = Campania.CAMINOS[camino]
	var l: String = c.b if c.a == Campania.e.lugar else c.a
	var i := Campania.informe(l)
	var t := "[center]Son [b]%s[/b] de marcha por territorio realista, con %d %% de probabilidad de que pase algo en el camino.\n\nLos espías calculan entre [b]%d y %d[/b] hombres de guarnición. Vos llevás [b]%d[/b]. Tomarla paga [b]%d pesos[/b], además del botín." % [_dias(c.dias), roundi(Campania.chance_en(camino, "frontera") * 100), i[0], i[1], Campania.en_pie(), Campania.premio(l)]
	if Campania.e.contrato:
		t += " " + Interfaz._pintar("Cuenta para tu contrato." if not Campania.LUGARES[l].has("aldea") else "Cuenta para tu contrato si tiene %d hombres o más." % Campania.GRANDE, Interfaz.VERDE)
	var amigo := Campania.ofensiva_en(l)
	if amigo:
		t += "\n\n" + Interfaz._pintar("%s también va: si llegás en %s, sus hombres pelean a tu lado." % [amigo, _dias(maxi(1, Campania.e.ofensiva.vence - Campania.e.dia))], Interfaz.VERDE)
	t += "\n\n" + Interfaz._pintar("Las calles, las azoteas y las barricadas ayudan al que defiende. Conviene llevar cañones y ser más que ellos.", Interfaz.APAGADO)
	if Campania.cansancio():
		t += "\n\n" + Interfaz._pintar("Tu tropa está cansada: empieza con la moral baja.", Interfaz.NARANJA)
	ui.con("marcha").cartel("Marchar sobre %s" % Campania.LUGARES[l].nombre, t + "[/center]", [["Marchar", _salir_conquista.bind(camino)], ["Quedarse", func(): pass]], 760)


func _salir_conquista(camino: int) -> void:
	Campania.salir_conquista(camino)
	viajando = true
	actualizar()
	_encuadrar(false)
	var ev: Dictionary = Campania.viaje.evento
	await _andar_ruta(0, .5 if ev else .85)
	if ev:
		_evento(ev)
	else:
		_a_las_puertas()


## Anda por la ruta de la conquista entre dos partes de la marcha.
func _andar_ruta(de: float, a: float) -> void:
	var x: Dictionary = Campania.e.expedicion
	var al_reves: bool = Campania.CAMINOS[x.camino].a != Campania.e.lugar
	var ruta := _rutas[x.camino]
	await _recorrer(_largo(ruta) * absf(a - de), POR_CAMINO, func(k: float):
		var t := lerpf(de, a, k)
		_mover_marca(sobre(ruta, 1 - t if al_reves else t)))


func _seguir_marcha() -> void:
	if not Campania.e.expedicion.llego:
		await _andar_ruta(.5, .85)
	_a_las_puertas()


func _a_las_puertas() -> void:
	var se_van := Campania.plantarse()
	actualizar()
	if se_van:
		avisar("Desertaron %d hombres: la tropa está agotada" % se_van)
	if Campania.viaje.evento:
		_evento(Campania.viaje.evento)
	else:
		_frente()


## Frente a la ciudad realista: asaltar, sitiar, intimar o volver. antes: lo que acaba de pasar.
func _frente(antes := "") -> void:
	if _carta(_frente.bind(antes)):
		return
	var e := Campania.e
	var x: Dictionary = e.expedicion
	var l: Dictionary = Campania.LUGARES[x.objetivo]
	var i := Campania.informe(x.objetivo)
	var t := "[center]%s%s" % [antes, "\n\n" if antes else ""]
	t += "%s tiene %s hombres de guarnición%s. Vos llevás [b]%d[/b] en pie y [b]%d[/b] pesos." % [l.nombre, "[b]%d[/b]" % i[0] if i[0] == i[1] else "entre [b]%d y %d[/b]" % i,
		{0: " y no hay barricadas", 1: " y una línea de barricadas"}.get(e.ciudades[x.objetivo].barricada, " y %d líneas de barricadas" % e.ciudades[x.objetivo].barricada) if i[0] == i[1] else "", Campania.en_pie(), e.plata]
	if x.sitiando:
		t += "\nLlevás [b]%s[/b] de sitio%s." % [_dias(x.sitiando), ": están con la moral baja" if x.sitiando >= Campania.QUIEBRA else ""]
	if Campania.cansancio():
		t += "\n" + Interfaz._pintar("Tu tropa está %s: pelea con la moral baja." % ("cansada" if Campania.cansancio() == 1 else "agotada"), Interfaz.NARANJA)
	t += "\n\n[b]Asalto:[/b] ganás si vencés a la guarnición o si una unidad pisa una entrada, en %d rondas como mucho.\n[b]Sitio:[/b] cada %d días pierden 1 de cada 10 hombres, y más si tenés cañones, que además voltean barricadas. Tu tropa come %d pesos. Puede llegarles un socorro." % [Campania.Reglas.ASALTO, Campania.TANDA, Campania.costo_tanda()]
	var b := [["Asaltar", _asaltar]]
	if e.plata >= Campania.costo_tanda():
		b.append(["Sitiar %s, %d pesos" % [_dias(Campania.TANDA), Campania.costo_tanda()], _sitiar])
	if i[0] != i[1] and e.plata >= Campania.ESPIAS:
		b.append(["Mandar espías, %d pesos" % Campania.ESPIAS, func(): Campania.pagar_espias(); _frente("Los espías vuelven con el número exacto.")])
	if Campania.traba_intimar() == "":
		b.append(["Pedir la rendición", _intimar])
	b.append_array(Aventuras.de_la_ciudad(self))
	b.append(["Volver", _volver])
	b.append(["Pausa", _pausa_expedicion])
	ui.con("puertas").cartel("A las puertas de %s" % l.nombre, t + Aventuras.explica_ciudad(self) + "[/center]", b, 1060)


func _asaltar() -> void:
	Campania.asaltar()
	_pelear()


func _sitiar() -> void:
	var r := Campania.sitiar()
	actualizar()
	var t := "Pasaron %s. La guarnición perdió [b]%d[/b] hombres entre el hambre y las fugas%s." % [_dias(Campania.TANDA), r.bajas, ", y tus cañones voltearon una línea de barricadas" if r.barricada else ""]
	if r.desertores:
		t += " Desertaron [b]%d[/b] de los tuyos." % r.desertores
	if Campania.viaje.evento:
		_evento(Campania.viaje.evento)
	else:
		_frente(t)


func _intimar() -> void:
	if Campania.intimar():
		viajando = false
		_marca = _lugar(Campania.e.lugar)
		actualizar()
		_encuadrar(false)
		_novedad()
	else:
		_frente("El comandante contesta que solo entrega la plaza por la fuerza.")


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
	ui.con("expedicion").cartel("Salir de expedición", t + "[/center]", l, 760)


## Dónde se dibuja la tropa mientras anda de expedición.
func _afuera() -> Vector2:
	var l: String = Campania.e.lugar
	var d := Vector2(.16, -.09)
	var x: Dictionary = Campania.e.expedicion
	if x.zona == "conquista":
		var t := .85 if x.llego else .5
		return sobre(_rutas[x.camino], t if Campania.CAMINOS[x.camino].a == l else 1 - t)
	if x.zona == "territorio":
		var f := Campania.frentes(l)
		var q: Dictionary = Campania.LUGARES[f[0][1]] if f else {lon = Campania.LUGARES[l].lon, lat = Campania.LUGARES[l].lat + 1.5}
		d = (Vector2(q.lon, q.lat) - Vector2(Campania.LUGARES[l].lon, Campania.LUGARES[l].lat)) * .3
	return punto(Vector2(Campania.LUGARES[l].lon, Campania.LUGARES[l].lat) + d)


func _andar(hasta: Vector2) -> void:
	var desde := _marca
	await _recorrer(desde.distance_to(hasta), DE_RONDA, func(x: float): _mover_marca(desde.lerp(hasta, x)))


## Recorre la zona en una vuelta amplia: alrededor del pueblo o, en territorio realista, de donde está buscando.
func _rondar(largo: float) -> void:
	var medio := _afuera()
	var radio := RONDA
	if Campania.e.expedicion.zona == "alrededores":
		medio = _lugar(Campania.e.lugar)
		radio = Maqueta.radio(Campania.e.lugar) + 6
	var r := ronda(_marca, medio, radio, largo)
	await _recorrer(largo, DE_RONDA, func(x: float): _mover_marca(sobre(r, x)))


## El camino de una ronda: desde donde está se va arrimando al círculo, y sigue siempre para el mismo lado.
static func ronda(desde: Vector2, medio: Vector2, radio: float, largo: float) -> PackedVector2Array:
	var r := PackedVector2Array([desde])
	var p := desde
	var n := ceili(largo)
	for i in n:
		var d := p - medio
		var afuera := d.normalized() if d.length() > .1 else Vector2.RIGHT
		# Cuánto se acerca o se aleja del medio, sin dejar nunca de avanzar
		var hacia := clampf((radio - d.length()) / 8, -.9, .9)
		p += (afuera.orthogonal() * -sqrt(1 - hacia * hacia) + afuera * hacia) * largo / n
		r.append(p)
	return r


func _salir_expedicion(zona: String) -> void:
	Campania.salir_expedicion(zona)
	viajando = true
	actualizar()
	_encuadrar(false)
	_marca = maqueta.arrancar(_marca)
	_avanzar()


func _avanzar() -> void:
	var r := Campania.avanzar()
	await _rondar(18 + r.dias * 1.4)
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
	Campania.e.erase("pendiente")
	actualizar()
	if _carta(_preguntar.bind(titulo, antes)):
		return
	var e := Campania.e
	if e.expedicion.zona == "conquista":
		_preguntar_marcha()
		return
	var fuera := Campania.hombres() - Campania.en_pie()
	var t := "[center]%s%sLlevás [b]%s[/b] de expedición y [b]%d[/b] hombres en pie" % [antes, "\n\n" if antes else "", _dias(e.expedicion.dias), Campania.en_pie()]
	t += ", más [b]%d[/b] que se reincorporan al volver." % fuera if fuera else "."
	if Campania.cansancio():
		t += "\n" + Interfaz._pintar("La tropa está %s." % ("cansada" if Campania.cansancio() == 1 else "agotada"), Interfaz.NARANJA)
	var casa: String = Campania.refugio(e.lugar)
	if casa != e.lugar:
		t += "\n\n" + Interfaz._pintar("%s cayó: la tropa solo puede volver a %s." % [Campania.LUGARES[e.lugar].nombre, Campania.LUGARES[casa].nombre], Interfaz.COLORADO)
	elif Campania.sitio_en(casa):
		t += "\n\n" + Interfaz._pintar("%s está sitiada: el asalto es en %s. Al volver decidís si atacás a los sitiadores o entrás a defenderla." % [Campania.LUGARES[casa].nombre, _dias(Campania.faltan())], Interfaz.COLORADO)
	ui.con("campamento-propio").cartel(titulo, t + "[/center]", [["Seguir buscando", _avanzar], ["Volver a %s, %s" % [Campania.LUGARES[casa].nombre, _dias(Campania.VUELTA)], _volver], ["Pausa", _pausa_expedicion]], 720)


## En el camino a una conquista, después de cada cosa que pasa.
func _preguntar_marcha() -> void:
	var e := Campania.e
	if e.expedicion.llego:
		_a_las_puertas()
		return
	var l: String = Campania.LUGARES[e.expedicion.objetivo].nombre
	var fuera := Campania.hombres() - Campania.en_pie()
	var t := "[center]Te quedan [b]%d[/b] hombres en pie%s para el asalto a %s." % [Campania.en_pie(), ", más [b]%d[/b] que se reincorporan al volver," % fuera if fuera else "", l]
	if Campania.cansancio():
		t += "\n" + Interfaz._pintar("La tropa está cansada: pelea con la moral baja.", Interfaz.NARANJA)
	ui.con("marcha").cartel("La marcha sobre %s" % l, t + "[/center]", [["Seguir la marcha", _seguir_marcha], ["Volver a %s" % Campania.LUGARES[Campania.refugio(e.lugar)].nombre, _volver], ["Pausa", _pausa_expedicion]], 720)


func _pausa_expedicion() -> void:
	ui.pausar("Pausa", _donde_va(), [["Seguir", _preguntar], ["Opciones", _ver_opciones.bind(_pausa_expedicion)], ["Cómo se juega", _ayuda.bind(_pausa_expedicion)], ["Menú principal", _al_menu]])


func _donde_va() -> String:
	return "%s, %s\nLa partida se guarda sola" % [Campania.LUGARES[Campania.e.lugar].nombre, Campania.fecha()]


func _volver() -> void:
	var l: String = Campania.refugio(Campania.e.lugar)
	var x: Dictionary = Campania.e.expedicion
	if x.zona == "conquista" and l == Campania.e.lugar:
		await _andar_ruta(.85 if x.llego else .5, 0)
	else:
		await _andar(_lugar(l) + maqueta.costado(Campania.LUGARES[l].lado, Maqueta.radio(l)))
	Campania.viaje = {desde = l, hasta = l, dias = Campania.dias_de_vuelta(), terreno = "quebrada", evento = {}}
	if Campania.sitio_en(l):
		_ante_el_cerco(Campania.acercarse())
	else:
		_terminar_viaje(Campania.llegar(), true)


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
			if not Campania.piden_peaje():
				ui.con("bandidos").cartel("Bandidos", "[center]Unos [b]%d[/b] bandidos merodean cerca del camino. Al ver tu columna no se animan a pedirte nada, y se escapan si no los perseguís.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
					[["Cazarlos", _pelear], ["Dejarlos ir", _seguir]], 720)
				return
			var opciones := [pelear]
			if Campania.e.plata > 0:
				opciones.append(["Pagarles %d pesos" % Campania.rescate(), func(): Campania.pagar_rescate(); _seguir()])
			var sin := "" if Campania.e.plata > 0 else " No tenés ni un peso para darles, así que hay que pelear."
			ui.con("bandidos").cartel("Bandidos", "[center]%d hombres armados cortan el camino. Te dejan pasar si les das un quinto de tu plata.%s\n\n%s%s[/center]" % [ev.hombres, sin, _balance(ev), Aventuras.explica(self, ev)], opciones + Aventuras.botones(self, ev), 760)
		"dispersos":
			ui.con("dispersos").cartel("Realistas dispersos", "[center]%d soldados realistas perdidos de su columna acampan cerca del camino. Están desanimados y no te vieron.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Atacarlos", _pelear], ["Dejarlos ir", _seguir]], 720)
		"saqueadores":
			ui.con("saqueadores").cartel("Saqueadores", "[center]%d realistas están saqueando un caserío. Si lo defendés, además del botín se te suman 3 vecinos.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Defender el caserío", _pelear], ["Seguir de largo", _seguir]], 720)
		"voluntarios":
			var n := Campania.sumar_gente(5)
			actualizar()
			ui.con("voluntarios").cartel("Voluntarios", "[center]%s[/center]" % ("Unos paisanos oyeron que el coronel del valle anda de vuelta. Se te suman [b]%d[/b] hombres de infantería, sin cobrar." % n if n else "Unos paisanos quieren sumarse, pero ya llevás todos los hombres que podés mandar."),
				[["Seguir viaje", _seguir]], 720)
		"patrulla":
			ui.con("patrulla").cartel("Una patrulla", "[center]Una patrulla realista de unos [b]%d[/b] hombres recorre la zona. Todavía no te vio.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Atacarla", _pelear], ["Dejarla pasar", _seguir]], 720)
		"caravana":
			ui.con("caravana").cartel("Una caravana", "[center]Mulas cargadas con plata y provisiones para el ejército realista, con [b]%d[/b] hombres de escolta. Paga el doble.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
				[["Atacarla", _pelear], ["Dejarla pasar", _seguir]], 720)
		"campamento":
			ui.con("campamento").cartel("Un campamento descuidado", "[center]Unos [b]%d[/b] realistas acampan sin centinelas. %s\n\n%s%s[/center]" % [ev.hombres, "Pero ya sonó la alarma y están formando." if ev.get("despiertos", false) else "Si atacás ahora, los sorprendés desordenados y con la moral baja.", _balance(ev), Aventuras.explica(self, ev)],
				[["Atacar", _pelear], ["Irse" if ev.get("despiertos", false) else "Dejarlos dormir", _seguir]] + Aventuras.botones(self, ev), 760)
		"emboscada":
			if ev.descubierta:
				ui.con("emboscada").cartel("Tu caballería los vio", "[center]Unos [b]%d[/b] realistas te esperan escondidos a los lados del camino, pero tus jinetes los descubrieron a tiempo.\n\n%s[/center]" % [ev.hombres, _balance(ev)],
					[["Atacarlos", _pelear], ["Rodearlos y seguir", _seguir]], 720)
			else:
				ui.con("emboscada").cartel("¡Emboscada!", "[center]Unos [b]%d[/b] realistas salen de los dos lados del camino. No hay tiempo de formar ni de escapar.\n\n%s[/center]" % [ev.hombres, _balance(ev)], [["Pelear", _pelear]], 720)
		"ejercito":
			_ejercito(ev)
		"sitio":
			var c: Dictionary = Campania.LUGARES[Campania.e.sitio.lugar]
			var q := "[center]Desde las lomas se ven las carpas de unos [b]%d[/b] realistas alrededor de %s. %s\n\n%s\n\n" % [_redondo(ev.hombres), c.nombre, "El asalto es en %s." % _dias(Campania.faltan()) if Campania.faltan() else "Están por asaltarla.", _balance(ev)]
			q += "[b]Atacar:[/b] batalla en campo abierto; si ganás se levanta el sitio.\n[b]Entrar de noche:[/b] defendés la ciudad junto a sus [b]%d[/b] vecinos, y ganás también si resistís %d rondas.[/center]" % [Campania.e.ciudades[Campania.e.sitio.lugar].guarnicion, Campania.Reglas.ASALTO]
			ui.con("sitio").cartel("%s sitiada" % c.nombre, q, [["Atacar a los sitiadores", _pelear], ["Entrar de noche", _entrar_de_noche], ["Retirarse", _dejar_el_cerco]], 860)
		"defensa":
			var c: Dictionary = Campania.LUGARES[Campania.e.sitio.lugar]
			var g: Dictionary = Campania.e.ciudades[Campania.e.sitio.lugar]
			son.tocar_rato("campanas", 5.0)
			ui.con("defensa").cartel("¡El asalto!", "[center]Amanece y las campanas de %s tocan a rebato: unos [b]%d[/b] realistas avanzan sobre las calles.\n\nPeleás con tus [b]%d[/b] hombres y [b]%d[/b] vecinos. Atacan ellos primero. Ganás si los vencés o si resistís %d rondas; perdés si pisan una de las dos entradas.[/center]" % [c.nombre, _redondo(ev.hombres), Campania.en_pie(), mini(g.guarnicion, Campania.EN_LINEA), Campania.Reglas.ASALTO],
				[["A las barricadas" if g.barricada else "A las azoteas", _pelear]], 760)
		"mal_tiempo":
			Campania.mal_tiempo()
			ui.con("tormenta").cartel("Mal tiempo", "[center]Una tormenta borra el camino y crecen los ríos. Perdés un día.[/center]", [["Seguir viaje", _seguir]], 620)


func _ejercito(ev: Dictionary) -> void:
	var t := "[center]%s\n\n%s" % ["Los exploradores avistan un ejército realista de unos [b]%d[/b] hombres. Todavía no te vieron." % ev.hombres if ev.avistado else "Un ejército realista de unos [b]%d[/b] hombres te encontró y viene hacia vos." % ev.hombres, _balance(ev)]
	var l := []
	if ev.has("socorro"):
		t = "[center]Viene un ejército realista de unos [b]%d[/b] hombres a romper tu sitio.\n\n%s\n\nSi levantás el sitio, volvés sin pelear." % [ev.hombres, _balance(ev)]
		l = [["Salirles al cruce", _pelear], ["Esperarlos en posición", _pelear.bind(true)], ["Levantar el sitio", _volver]]
	elif ev.avistado:
		t += "\n\nSi los esperás en posición atacan ellos primero, y ganás también si resistís, con la mitad del botín. Si te escondés perdés un día y te pueden encontrar igual."
		l = [["Atacar", _pelear], ["Esperarlos en posición", _pelear.bind(true)], ["Esconderse un día", _esconderse], ["Dar media vuelta", _media_vuelta]]
	else:
		l = [["Pelear", _pelear]]
		if Campania.puede_escapar():
			t += "\n\nSon tan pocos que todavía pueden escurrirse."
			l.append(["Escapar", _media_vuelta])
	ui.con("ejercito").cartel("Un ejército realista", t + Aventuras.explica(self, ev) + "[/center]", l + Aventuras.botones(self, ev), 900)


func _balance(ev: Dictionary) -> String:
	var t := "Traen unidades así: %s.\n" % Categorias.describir(Campania.rivales_de(ev))
	if ev.get("jefe", ""):
		t = "Los manda [b]%s[/b], uno de los jefes principales del rey, con tropa de élite.\n%s\n" % [ev.jefe, Campania.Jefes.aviso(Campania.e, ev.jefe)] + t
	t += "Vos llevás [b]%d[/b] hombres. Si ganás, son [b]%d pesos[/b]." % [Campania.en_pie(), Campania.paga(ev)]
	if ev.has("bandera") and ev.bandera < Campania.e.perdidas.size():
		t += "\n" + Interfaz._pintar("Entre las suyas llevan una bandera tuya, la que perdiste en %s. Si los vencés, vuelve." % Campania.LUGARES[Campania.e.perdidas[ev.bandera].lugar].nombre, Interfaz.DORADO) + "\n"
	if Campania.cuenta(ev):
		t += " " + Interfaz._pintar("Cuenta para tu contrato.", Interfaz.VERDE)
	elif Campania.e.carta == "vencido":
		t += " " + Interfaz._pintar("Tu contrato venció: ya no cuenta.", Interfaz.NARANJA)
	if Campania.cansancio():
		t += "\n" + Interfaz._pintar("Tu tropa está cansada: empieza con la moral baja.", Interfaz.NARANJA)
	return t


func _pelear(esperar := false) -> void:
	Campania.preparar_pelea(esperar)
	Carga.ir(get_tree(), BATALLA)


# --- Carteles ---

func _novedad() -> void:
	var n := Campania.novedad
	Campania.novedad = {}
	if n.has("inicio"):
		Historia.castigo(ui, n.inicio, _la_vuelta)
	elif n.has("texto"):
		await Momentos.tras_la_pelea(self, son, n)
		if n.get("jefe", "") and n.veces % 2 == 1 and not n.has("perseguido"):
			n.perseguido = true
			ui.con("ejercito").cartel("%s se escapa" % n.jefe, "[center]Su ejército se deshizo, pero [b]%s[/b] montó a tiempo y va camino al norte con dos ayudantes. Tenés un caballo descansado.\n\nSi lo alcanzás, es tu prisionero.[/center]" % n.jefe,
				[["Perseguirlo", func(): await Aventuras.perseguir(self, n.jefe); _parte_de_la_pelea(n)], ["Dejarlo ir", _parte_de_la_pelea.bind(n)]], 720)
			return
		_parte_de_la_pelea(n)
	elif Campania.e.expedicion:
		if Campania.retomar():
			_evento(Campania.viaje.evento)
		else:
			_preguntar()
	else:
		_al_dia()


func _parte_de_la_pelea(n: Dictionary) -> void:
	ui.con("campamento-propio").cartel(n.titulo, "[center]%s[/center]" % n.texto, [["Seguir", _lo_de_la_tropa if Campania.e.expedicion else _ante_el_cerco.bind(0) if Campania.viaje else _al_dia]], 720)


## En la expedición: lo que pasó con los propios, y después se elige cómo seguir.
func _lo_de_la_tropa() -> void:
	if not _noticia(_lo_de_la_tropa, true):
		_preguntar()


func _la_vuelta() -> void:
	ui.con("viaje").cartel("La vuelta", "[center]%s[/center]" % Historia.VUELTA, [["Empezar", func(): pass], ["Cómo se juega", _ayuda.bind(_la_vuelta)]], 900)


func _ayuda(volver: Callable) -> void:
	ui.cartel("La campaña", AYUDA, [["Con imágenes", Paginas.mostrar.bind(ui, _ayuda.bind(volver))], ["Volver", volver]], 1440)


func _pausar() -> void:
	if viajando:
		return
	ui.pausar("Pausa", _donde_va(), [["Seguir", func(): pass], ["Guardar partida", _ver_guardar], ["Cargar partida", _ver_cargar], ["Opciones", _ver_opciones.bind(_pausar)], ["Cómo se juega", _ayuda.bind(_pausar)],
		["Créditos", func(): ui.cartel("Créditos", Creditos.TEXTO, [["Volver", _pausar]], 1100)], ["Menú principal", _al_menu]])


func _ver_guardar() -> void:
	if not viajando:
		_elegir_donde(avisar)


## listo recibe lo que pasó al guardar, o nada si se vuelve sin guardar.
func _elegir_donde(listo: Callable) -> void:
	Partidas.guardar(ui, listo, (func(): pass) if listo == avisar else listo)


func _ver_cargar() -> void:
	_ver_cargar_o(func(): pass)


func _ver_cargar_o(volver: Callable) -> void:
	Partidas.cargar(ui, func(): Carga.ir(get_tree(), scene_file_path, "viaje"), volver, true)


func _ver_opciones(volver: Callable) -> void:
	ui.opciones(Opciones.valores, _opcion, volver)


func _opcion(k: String, v: Variant) -> void:
	Opciones.cambiar(k, v)
	Opciones.aplicar(k, son, get_window())
	if k == "detalle":
		maqueta.detallar(v)


func _al_menu() -> void:
	Campania.guardar()
	Carga.ir(get_tree(), MENU)
