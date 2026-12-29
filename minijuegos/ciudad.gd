extends "res://minijuegos/base.gd"
## Entrar a la ciudad de noche: de paisano, entre centinelas, a contar la tropa, hablar con la informante y clavar el cañón.

const Rural := preload("res://scripts/rural.gd")
const MAPA := [
	"HHH.HHHHHHHH.HHH",
	"H....H....H....H",
	"H.HH.H.HH.H.HH.H",
	"H.HH...HH...HH.H",
	"H......HH......H",
	"H.HH........HH.H",
	"H.HH........HH.H",
	"H....HH..HH....H",
	"HH.H.HH..HH.H.HH",
	"H..H........H..H",
	"H.HHHH.HH.HHHH.H",
	"H..............H",
	"HHHHHHH..HHHHHHH"]
const RONDAS := [
	[[1, 1], [4, 1], [4, 4], [1, 4]], [[11, 4], [14, 4], [14, 1], [11, 1]],
	[[4, 5], [4, 9], [11, 9], [11, 5]], [[1, 11], [14, 11]],
	[[6, 1], [9, 1], [9, 4], [9, 1], [6, 1], [6, 4]], [[14, 5], [14, 7], [13, 7], [13, 9], [14, 9], [14, 11]],
	[[1, 4], [1, 7], [2, 7], [2, 9], [1, 9]],
]
const CUANTOS := [4, 6, 7]
const VE := [2.6, 3.1, 3.6]  # hasta dónde ven
const ANGULO := .56
const RAYOS := 22
const ANDA_ := .8
const CORRE := 1.6
const RUIDO := 2.7

var yo := {}
var camino: Array = []
var corre := false
var escondido := {}
var va_a_esconderse := {}
var guardias: Array[Dictionary] = []
var escondites: Array[Dictionary] = []
var metas: Array[Dictionary] = []
var malla := AStarGrid2D.new()
var anillo: MeshInstance3D
var destino: MeshInstance3D
var avance_: ProgressBar
var letrero: Label
var _onda := 0.0
var _apreta := false
var agarrado := 0
var _luna: DirectionalLight3D
var salida_: Vector3
var _piso_ruido := 0.0


func _init() -> void:
	titulo = "Entrar a la ciudad"
	de_que_va = "Es de noche y entrás de paisano. Adentro hay tres cosas para hacer: [b]contar la tropa[/b] del fogón de la plaza, [b]hablar con la informante[/b] de Macacha y [b]clavar el cañón[/b]. Podés irte cuando quieras por donde entraste, pero cuanto más hagas, más ayuda en el asalto. Si te agarran, se terminó."
	teclas = [["Clic", "Caminar hasta ahí. Podés dejar apretado"], ["Shift", "Correr: más rápido, pero te oyen"], ["Clic en un escondite", "Meterte en la parva, la carreta o el zaguán. Ahí no te ven"], ["Luz amarilla", "Lo que ve cada centinela. Si te ve un rato, da la alarma"]]


func armar() -> void:
	Reglas._usar(MAPA.duplicate(), "lomas")
	Reglas.DEFIENDE = 1
	Reglas.CIUDAD = "valle"
	Reglas.LUGAR = "valle"
	Reglas.PLAZA = true
	Escenario.hora = "tarde"
	Escenario.clima = "sol"
	esc = Escenario.new()
	campo.add_child(esc)
	fx = Efectos.new()
	campo.add_child(fx)
	_anochecer()
	malla.region = Rect2i(0, 0, 32, 26)
	malla.cell_size = Vector2(.5, .5)
	malla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	malla.update()
	for y in 26:
		for x in 32:
			if MAPA[y / 2][x / 2] == "H":
				malla.set_point_solid(Vector2i(x, y))
	salida_ = _en(7.5, 12)
	# El fogón de la plaza, con la tropa
	Utileria.fuego(campo, fx, _en(7.5, 5.5), .6)
	# Escondites
	for x: Array in [["parva", 1, 7], ["carreta", 10.4, 8.75], ["zaguan", 4.0, 2.5], ["parva", 11.1, 3.2], ["zaguan", 6.0, 10.0], ["carreta", 5.4, 7.0 - .55], ["parva", 13.0, 11.2], ["zaguan", 1.0, 5.5], ["zaguan", 14.0, 3.0]]:
		_escondite(x[0], _en(x[1], x[2]))
	anillo = _rueda(.42, Color(.5, .8, 1, .8))
	destino = _rueda(.14, Color(1, .9, .5, .9))
	destino.visible = false
	var s := _rueda(.75, Color(.45, 1, .55, .55))
	s.position = salida_ + Vector3(0, .03, 0)
	avance_ = ProgressBar.new()
	avance_.show_percentage = false
	avance_.custom_minimum_size = Vector2(170, 14)
	avance_.size = avance_.custom_minimum_size
	avance_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(avance_)
	letrero = _rotulo("", 20, Color("ffe08a"), Interfaz.NEGRITA)
	letrero.add_theme_color_override("font_outline_color", Color("140d09"))
	letrero.add_theme_constant_override("outline_size", 8)
	hud.add_child(letrero)
	boton_tecla("Clic", "Caminar")
	boton_tecla("Shift", "Correr (te oyen)")
	boton_tecla("E", "Esconderte cerca", esconderse)
	_poblar_todo()
	_camara(1.0)


func _en(x: float, y: float) -> Vector3:
	return piso(x + .5 - 8, y + .5 - 6.5)


## Convierte la tarde en noche de luna.
func _anochecer() -> void:
	for l: DirectionalLight3D in esc.find_children("*", "DirectionalLight3D", true, false):
		l.light_color = Color("9db8ea")
		l.light_energy = .34
		l.rotation_degrees = Vector3(-58, 35, 0)
	for w: WorldEnvironment in esc.find_children("*", "WorldEnvironment", true, false):
		var e := w.environment
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("0b1220")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("5f78ad")
		e.ambient_light_energy = .42
		e.fog_light_color = Color("0e1626")
		e.fog_density = .012
		e.volumetric_fog_enabled = false
		e.adjustment_saturation = .85


func _rueda(r: float, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - .025; t.outer_radius = r + .025
	t.rings = 40; t.ring_segments = 4
	m.mesh = t
	m.scale.y = .2
	m.material_override = _pintura(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	campo.add_child(m)
	return m


func _pintura(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _escondite(que: String, p: Vector3) -> void:
	match que:
		"parva":
			var m := Rural.parva()
			var b := m.get_aabb()
			cosa(m, p.x, p.z, 0, Vector3.ONE * (.75 / maxf(b.size.x, b.size.z)))
		"carreta":
			cosa(Figuras.carreta(false), p.x, p.z, .5, Vector3.ONE * TAM * .95)
		"zaguan":
			# Un portal oscuro contra la pared más cercana
			var d := Vector3.ZERO
			for x: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				if not _libre(p + x * .7):
					d = x
					break
			var q := p + d * .47
			var m := cosa(Figuras.pedir("mini_zaguan", func(k: Figuras.Pieza):
				k.caja(.44, .62, .10, Color("d8c9a8"), Vector3(0, .31, 0))
				k.caja(.30, .52, .06, Color("0d0a09"), Vector3(0, .26, .035))), q.x, q.z, atan2(-d.x, -d.z))
			m.name = "zaguan"
			p += d * .22
	escondites.append({p = p, que = {"parva": "la parva", "carreta": "la carreta", "zaguan": "el zaguán"}[que], abajo = que})


func _poblar_todo() -> void:
	vaciar()
	for g in guardias:
		g.luz.queue_free(); g.cono.queue_free(); g.signo.queue_free()
	guardias.clear()
	metas.clear()
	yo = poner("V", 0, salida_.x, salida_.z, 180, "quieto", 8)
	for i in 9:
		var a := i * TAU / 9 + .2
		var g := poner(["I", "F", "I"][i % 3], 1, _en(7.5, 5.5).x + cos(a) * .72, _en(7.5, 5.5).z + sin(a) * .62, 0, "quieto", 0, 1)
		g.m.rotation.y = atan2(-cos(a), -sin(a))
	var inf := _en(1.8, 9.2)
	poner("M", 0, inf.x, inf.z, 40, "quieto", 5)
	var c := _en(12.9, .92)
	var pieza := campo.get_node_or_null("pieza")
	if pieza == null:
		pieza = Figuras.canon_rodante()
		pieza.name = "pieza"
		campo.add_child(pieza)
		pieza.position = c
		pieza.rotation.y = PI * .75
	metas = [
		{id = "contar", nombre = "Contar la tropa del fogón", p = _en(7.5, 5.5), r = 2.9, tarda = 3.5, va = 0.0, hecha = false, dice = "Contando la tropa…", al_final = "Son unos cuarenta, y nueve en el fogón."},
		{id = "hablar", nombre = "Hablar con la informante", p = inf, r = .6, tarda = 3.5, va = 0.0, hecha = false, dice = "\"La pólvora está en el cabildo…\"", al_final = "Te dijo dónde guardan la pólvora."},
		{id = "clavar", nombre = "Clavar el cañón", p = c, r = .75, tarda = 4.5, va = 0.0, hecha = false, dice = "Clavando el cañón…", al_final = "Ese cañón no tira más."}]
	for i in CUANTOS[nivel]:
		var r: Array = RONDAS[i]
		var p := _en(r[0][0], r[0][1])
		var g := poner("F" if i % 2 else "I", 1, p.x, p.z, 0, "quieto", 0, 2)
		g.ronda = r.map(func(x): return _en(x[0], x[1]))
		g.va_a = 1
		g.camino = []
		g.modo = "ronda"
		g.para = .5 + i * .3
		g.ang = 0.0
		g.mira_ = 0.0
		g.sospecha = 0.0
		g.cono = MeshInstance3D.new()
		g.cono.material_override = _pintura(Color(1, .86, .4, .26))
		g.cono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		campo.add_child(g.cono)
		g.luz = OmniLight3D.new()
		g.luz.light_color = Color("ffbd66")
		g.luz.light_energy = .9
		g.luz.omni_range = 1.5
		campo.add_child(g.luz)
		g.signo = _rotulo("", 44, Color("ffe08a"), Interfaz.NEGRITA)
		g.signo.add_theme_color_override("font_outline_color", Color("140d09"))
		g.signo.add_theme_constant_override("outline_size", 12)
		hud.add_child(g.signo)
		guardias.append(g)


func comenzar() -> void:
	_poblar_todo()
	camino.clear()
	escondido = {}
	va_a_esconderse = {}
	corre = false
	_apreta = false
	agarrado = 0
	destino.visible = false
	_camara(1.0)
	_tablero()
	sonar("campo", -10)
	if practica:
		dice("Entramos por el sur. Hacé clic en la calle para caminar. Fijate por dónde pasa la luz de los centinelas y movete cuando te dan la espalda.")
	else:
		gritar("Sin hacer ruido…", Interfaz.CLARO, 1.4)


# --- Moverse ---

func _libre(p: Vector3) -> bool:
	var c := Vector2i(floori(p.x + 8), floori(p.z + 6.5))
	return c.x >= 0 and c.y >= 0 and c.x < 16 and c.y < 13 and MAPA[c.y][c.x] != "H"


func _punto(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((p.x + 8) * 2), 0, 31), clampi(floori((p.z + 6.5) * 2), 0, 25))


func _se_ve(a: Vector3, b: Vector3, margen := 0.0) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var n := ceili(d.length() / .1)
	var lado := Vector3(-d.y, 0, d.x).normalized() * margen
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxi(1, n))
		if not _libre(p + lado) or margen > 0 and not _libre(p - lado):
			return false
	return true


func _ruta(a: Vector3, b: Vector3) -> Array:
	var x := _punto(a)
	var y := _punto(b)
	if malla.is_point_solid(y):
		var mejor := 1e9
		for j in range(-2, 3):
			for i in range(-2, 3):
				var q := y + Vector2i(i, j)
				if malla.is_in_boundsv(q) and not malla.is_point_solid(q):
					var c := Vector3((q.x + .5) / 2.0 - 8, 0, (q.y + .5) / 2.0 - 6.5)
					var d := Vector2(c.x - b.x, c.z - b.z).length()
					if d < mejor:
						mejor = d; y = q
		if mejor > 1e8:
			return []
		b = Vector3((y.x + .5) / 2.0 - 8, 0, (y.y + .5) / 2.0 - 6.5)
	var l := []
	for q in malla.get_id_path(x, y):
		l.append(Vector3((q.x + .5) / 2.0 - 8, 0, (q.y + .5) / 2.0 - 6.5))
	if l.is_empty():
		return []
	l[-1] = Vector3(b.x, 0, b.z)
	# Se saltean los puntos que sobran
	var r := []
	var de := Vector3(a.x, 0, a.z)
	var i := 0
	while i < l.size():
		var k := l.size() - 1
		while k > i and not _se_ve(de, l[k], .12):
			k -= 1
		r.append(l[k])
		de = l[k]
		i = k + 1
	return r


func ir(p: Vector3) -> void:
	if not escondido.is_empty():
		escondido = {}
		yo.m.visible = true
	va_a_esconderse = {}
	for e in escondites:
		if Vector2(e.p.x - p.x, e.p.z - p.z).length() < .42:
			va_a_esconderse = e
			p = e.p
	camino = _ruta(Vector3(yo.x, 0, yo.z), p)
	if camino:
		destino.visible = true
		destino.position = piso(camino[-1].x, camino[-1].z) + Vector3(0, .03, 0)


func esconderse() -> void:
	if not jugando or not escondido.is_empty():
		return
	var mejor := {}
	var d := 1.6
	for e in escondites:
		var x := Vector2(e.p.x - yo.x, e.p.z - yo.z).length()
		if x < d:
			d = x; mejor = e
	if mejor:
		ir(mejor.p)
	else:
		gritar("No hay dónde esconderse cerca", Interfaz.CLARO, .8)


func tecla(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_apreta = ev.pressed and get_viewport().gui_get_hovered_control() == null
		if _apreta:
			var p := bajo_el_mouse(yo.m.position.y)
			if p != Vector3.INF:
				ir(p)
	elif apretada(ev) == KEY_E:
		esconderse()


# --- Cuadro a cuadro ---

var _repite := 0.0

func paso(delta: float) -> void:
	corre = Input.is_physical_key_pressed(KEY_SHIFT) or _corre_bot
	if _apreta:
		_repite += delta
		if _repite > .25:
			_repite = 0
			var p := bajo_el_mouse(yo.m.position.y)
			if p != Vector3.INF and va_a_esconderse.is_empty():
				ir(p)
	_andar(delta)
	for g in guardias:
		_guardia(g, delta)
		if not jugando:
			return
	_metas(delta)
	_dibujar(delta)
	_camara(delta)


var _corre_bot := false


func _andar(delta: float) -> void:
	if camino.is_empty():
		if yo.pose != "quieto":
			posar(yo, "quieto")
		return
	var vel_ := CORRE if corre else ANDA_
	var a: Vector3 = camino[0]
	var d := Vector2(a.x - yo.x, a.z - yo.z)
	if d.length() <= vel_ * delta:
		yo.x = a.x; yo.z = a.z
		camino.pop_front()
		if camino.is_empty():
			destino.visible = false
			if va_a_esconderse:
				escondido = va_a_esconderse
				va_a_esconderse = {}
				yo.m.visible = false
				gritar("Escondido en %s" % escondido.que, Interfaz.CLARO, .8)
		return
	d = d.normalized()
	yo.x += d.x * vel_ * delta
	yo.z += d.y * vel_ * delta
	yo.m.rotation.y = lerp_angle(yo.m.rotation.y, atan2(d.x, d.y), 1 - exp(-12 * delta))
	posar(yo, "carga" if corre else "marcha")
	if corre:
		_piso_ruido -= delta
		if _piso_ruido <= 0:
			_piso_ruido = .32
			son.tocar("paso")
			_ruido(Vector3(yo.x, 0, yo.z), RUIDO * [.8, 1.0, 1.2][nivel])


func _ruido(p: Vector3, r: float) -> void:
	_onda = 1.0
	anillo.position = piso(p.x, p.z) + Vector3(0, .05, 0)
	anillo.set_meta("r", r)
	for g in guardias:
		if Vector2(g.x - p.x, g.z - p.z).length() < r and g.modo != "busca":
			g.modo = "busca"
			g.para = .5
			g.camino = _ruta(Vector3(g.x, 0, g.z), p)
			g.sospecha = maxf(g.sospecha, .3)


func _guardia(g: Dictionary, delta: float) -> void:
	g.para -= delta
	var anda := false
	var quiere: float = g.ang
	if g.para <= 0:
		if g.camino.is_empty():
			if g.modo == "busca":
				g.modo = "ronda"
				g.para = 1.6
				g.mira_ = 1.6
			else:
				g.va_a = (g.va_a + 1) % g.ronda.size() if g.get("llego", false) else g.va_a
				g.llego = true
				g.camino = _ruta(Vector3(g.x, 0, g.z), g.ronda[g.va_a])
				if Vector2(g.x - g.ronda[g.va_a].x, g.z - g.ronda[g.va_a].z).length() < .1:
					g.camino = []
				g.para = .02
		else:
			var a: Vector3 = g.camino[0]
			var d := Vector2(a.x - g.x, a.z - g.z)
			var v: float = [.42, .52, .6][nivel] * (1.45 if g.modo == "busca" else 1.0) * delta
			quiere = atan2(d.x, d.y)
			if d.length() <= v:
				g.camino.pop_front()
				if g.camino.is_empty() and g.modo == "ronda":
					g.para = [1.6, 1.1, .8][nivel]
					g.mira_ = g.para
			elif absf(angle_difference(g.ang, quiere)) < 1.0:
				d = d.normalized() * v
				g.x += d.x; g.z += d.y
				anda = true
	g.mira_ = maxf(0, g.mira_ - delta)
	var bam := sin(g.mira_ * 3.2) * .7 if g.mira_ > 0 else 0.0
	# Verlo
	var d := Vector2(yo.x - g.x, yo.z - g.z)
	var ve := false
	if escondido.is_empty() and d.length() < VE[nivel] and absf(angle_difference(g.ang + bam, atan2(d.x, d.y))) < ANGULO and _se_ve(Vector3(g.x, 0, g.z), Vector3(yo.x, 0, yo.z)):
		ve = true
	if escondido.is_empty() and d.length() < .45:
		ve = true
	if ve:
		var antes: float = g.sospecha
		g.sospecha += delta * lerpf(2.6, .75, clampf(d.length() / VE[nivel], 0, 1)) * [.6, 1.0, 1.35][nivel]
		quiere = atan2(d.x, d.y)
		if g.sospecha > .35:
			anda = false
			g.para = maxf(g.para, .3)
			if antes <= .35:
				toca("golpe", -8)
				g.camino = _ruta(Vector3(g.x, 0, g.z), Vector3(yo.x, 0, yo.z))
				g.modo = "busca"
	else:
		g.sospecha = maxf(0, g.sospecha - delta * (.22 if g.modo == "busca" else .45))
	g.ang = rotate_toward(g.ang, quiere, delta * 3.4)
	g.m.rotation.y = g.ang + bam * .6
	posar(g, "marcha" if anda else "quieto")
	g.signo.text = "" if g.sospecha < .12 and g.modo == "ronda" else "!" if g.sospecha > .6 else "?"
	g.signo.add_theme_color_override("font_color", Color("ff6a4a") if g.sospecha > .6 else Color("ffe08a"))
	g.signo.position = en_pantalla(piso(g.x, g.z) + Vector3(0, .75, 0)) - g.signo.size / 2
	g.luz.position = piso(g.x, g.z) + Vector3(sin(g.ang) * .35, .5, cos(g.ang) * .35)
	_dibujar_cono(g, bam)
	if g.sospecha >= 1:
		_agarrado(g)


func _dibujar_cono(g: Dictionary, bam: float) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var de := piso(g.x, g.z) + Vector3(0, .05, 0)
	var antes := Vector3.INF
	for i in RAYOS + 1:
		var a: float = g.ang + bam + lerpf(-ANGULO, ANGULO, float(i) / RAYOS)
		var d := Vector3(sin(a), 0, cos(a))
		var l := .3
		while l < VE[nivel] and _libre(de + d * l):
			l += .12
		var p := de + d * minf(l, VE[nivel])
		if antes != Vector3.INF:
			for v: Vector3 in [de, antes, p]:
				s.add_vertex(v)
		antes = p
	g.cono.mesh = s.commit()
	g.cono.material_override.albedo_color = Color(1, lerpf(.86, .25, clampf(g.sospecha, 0, 1)), .3, .26 + .2 * clampf(g.sospecha, 0, 1))


func _agarrado(g: Dictionary) -> void:
	son.tocar("alarma")
	gritar("¡Alto ahí!", Interfaz.COLORADO, 1.4)
	camino.clear()
	if practica:
		dice("Te vio. En el juego en serio ahí se termina. Volvemos a la entrada: probá esperar a que se dé vuelta.")
		yo.x = salida_.x; yo.z = salida_.z
		for x in guardias:
			x.sospecha = 0; x.modo = "ronda"; x.camino = []
		return
	posar(yo, "quieto")
	posar(g, "apunta")
	_dibujar(0)
	var h := metas.filter(func(m): return m.hecha).size()
	fin(false, "Te agarraron", "Habías hecho [b]%d de 3[/b] cosas. Los centinelas quedaron avisados." % h, "tu enviado queda preso hasta que tomes la ciudad o lo cambies por un prisionero, y la guarnición refuerza la guardia.", .8)


# --- Lo que hay que hacer ---

func _metas(delta: float) -> void:
	var haciendo := {}
	var aca := Vector3(yo.x, 0, yo.z)
	for m in metas:
		if m.hecha:
			continue
		var d := Vector2(m.p.x - yo.x, m.p.z - yo.z).length()
		var quieto := camino.is_empty()
		if d < m.r and (m.id == "contar" and _se_ve(aca, m.p) or m.id != "contar" and quieto and escondido.is_empty()):
			haciendo = m
			break
	avance_.visible = not haciendo.is_empty()
	if haciendo:
		haciendo.va += delta
		avance_.value = haciendo.va / haciendo.tarda * 100
		avance_.position = en_pantalla(piso(yo.x, yo.z) + Vector3(0, .72, 0)) - Vector2(85, 0)
		letrero.text = haciendo.dice
		letrero.position = avance_.position + Vector2(85 - letrero.size.x / 2, -30)
		if haciendo.id == "clavar" and fposmod(haciendo.va, .9) < delta:
			toca("acero", -9)
			_ruido(aca, 1.7)
		if haciendo.va >= haciendo.tarda:
			haciendo.hecha = true
			son.tocar("clic")
			gritar(haciendo.al_final, Interfaz.VERDE, 1.6)
			_tablero()
			if practica:
				dice("Bien. Podés seguir con lo que falta o volver al círculo verde de la entrada para salir.")
	else:
		letrero.text = ""
	var h := metas.filter(func(m): return m.hecha).size()
	if h > 0 and Vector2(salida_.x - yo.x, salida_.z - yo.z).length() < .7:
		var l := []
		for m in metas:
			l.append("%s %s" % ["[color=#9be86a]✓[/color]" if m.hecha else "[color=#ff8a6d]✗[/color]", m.nombre])
		fin(true, "Saliste sin que te vieran" if h == 3 else "Saliste con lo que pudiste", "\n".join(l) + "\n\nTardaste [b]%d segundos[/b]." % roundi(reloj),
			"contar la tropa te muestra la guarnición exacta antes del asalto; la informante te marca la calle menos defendida, y el cañón clavado no tira ese día.", .3)


func _tablero() -> void:
	var l := "[b]Adentro[/b]"
	for m in metas:
		l += "\n%s %s" % ["[color=#9be86a]✓[/color]" if m.hecha else "[color=#b9a37c]○[/color]", m.nombre]
	if metas.any(func(m): return m.hecha):
		l += "\n[color=#9be86a]Ya podés salir por el sur[/color]"
	estado(l)


func _dibujar(delta: float) -> void:
	_onda = maxf(0, _onda - delta * 2.2)
	anillo.visible = _onda > 0
	if anillo.visible:
		var r: float = anillo.get_meta("r", 1.0) / .42 * (1 - _onda)
		anillo.scale = Vector3(maxf(.01, r), .2, maxf(.01, r))
		anillo.material_override.albedo_color.a = _onda * .8


func _process(delta: float) -> void:
	super(delta)
	if not jugando or pausado:
		return
	# Qué hay abajo del mouse, y adónde queda lo que falta
	var m := _raiz.get_local_mouse_position()
	if letrero.text == "" and escondites:
		for e in escondites:
			if en_pantalla(e.p + Vector3(0, .2, 0)).distance_to(m) < 46:
				letrero.text = "Esconderte en %s" % e.que
				letrero.position = en_pantalla(e.p) - Vector2(letrero.size.x / 2, 74)
	_flechas.queue_redraw()


var _flechas := Flechas.new(self)

class Flechas extends Control:
	## Los objetivos que faltan: una marca arriba si se ven, o en el borde si están lejos.
	var j: Object

	func _init(de: Object) -> void:
		j = de
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var letra: Font = Interfaz.NEGRITA
		var l := []
		for m: Dictionary in j.metas:
			if not m.hecha:
				l.append([m.p, {"contar": "Tropa", "hablar": "Informante", "clavar": "Cañón"}[m.id], Color("ffe08a")])
		if j.metas.any(func(m): return m.hecha):
			l.append([j.salida_, "Salida", Color("9be86a")])
		for x: Array in l:
			var p: Vector2 = j.en_pantalla(x[0] + Vector3(0, .8, 0))
			var c := size / 2
			var q := p.clamp(Vector2(110, 110), size - Vector2(110, 150))
			if q != p:
				var d := (p - q).normalized()
				draw_polygon([q + d * 46, q + d.orthogonal() * 13 + d * 24, q - d.orthogonal() * 13 + d * 24], [x[2]])
			else:
				draw_polygon([p, p + Vector2(-11, -16), p + Vector2(11, -16)], [x[2]])
				q = p - Vector2(0, 32)
			draw_string_outline(letra, q - Vector2(90, -7), x[1], HORIZONTAL_ALIGNMENT_CENTER, 180, 20, 8, Color("140d09"))
			draw_string(letra, q - Vector2(90, -7), x[1], HORIZONTAL_ALIGNMENT_CENTER, 180, 20, x[2])


func _camara(delta: float) -> void:
	if _flechas.get_parent() == null:
		hud.add_child(_flechas)
		hud.move_child(_flechas, 0)
		_flechas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := Vector3(clampf(yo.x, -4.6, 4.6), 0, clampf(yo.z, -4.4, 4.0))
	var de := c + Vector3(0, 7.6, 3.6)
	var a := c + Vector3(0, 0, .15)
	if _plano.is_empty():
		mirar(1, de, a, Vector3.INF, Vector3.INF, 46)
	var k := 1 - exp(-3.5 * delta) if delta < 1 else 1.0
	_plano.de = _plano.de.lerp(de, k); _plano.de2 = _plano.de
	_plano.a = _plano.a.lerp(a, k); _plano.a2 = _plano.a
