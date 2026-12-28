extends CanvasLayer
## Las cinemáticas: escenas cortas hechas con las mismas tropas, casas y campos de las batallas.
## Se ven encima del mapa, en un mundo aparte: await Cinematica.ver(nodo, {clase = "ascenso", ...}, son).
## Qué pasa en cada una está en escenas.gd; acá está con qué se cuentan: planos, gente, desfiles y diálogos.
## Un clic o Esc la saltean; si están hablando, el clic pasa a lo que sigue y Esc la saltea.

signal termino
signal _toque(cual: int)

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Pueblo := preload("res://scripts/pueblo.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")
const Utileria := preload("res://scripts/utileria.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Clima := preload("res://scripts/clima.gd")
const Efectos := preload("res://scripts/efectos.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Adornos := preload("res://scripts/adornos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Cierre := preload("res://scripts/cierre.gd")
const Retrato := preload("res://scripts/retrato.gd")

const TAM := .5  # lo que mide un hombre, igual que en la batalla
const PASO_VEL := 1.08  # pasos completos por segundo en el desfile
const ANDA := .38  # y lo que avanzan
const PASA := .2  # lo que tardan en cambiar de pose
const VIENTO := deg_to_rad(28.0)  # todas las banderas flamean para el mismo lado
const LARGO := 26  # de la plaza
const BORDE := 86.0  # las franjas negras de arriba y abajo
## Ciclos por segundo de cada pose, o lo que dura si es de una sola vez.
const VEL := {"quieto": .13, "marcha": 2.0, "carga": 2.6, "festejo": 1.5, "saluda": .8, "aplaude": 2.4, "desfila": PASO_VEL, "porta_anda": PASO_VEL, "paso": PASO_VEL, "redobla": 1.05,
	"habla": .22, "escucha": .16, "herido": .9, "ayuda": .9, "pelea": 1.6, "huida": 3.0, "porta": .13, "inclina": .3, "alza": 1.1, "encabrita": 1.1, "venia_paso": PASO_VEL, "venia_alto": .13}
const UNA_VEZ := ["alza", "encabrita"]

static var prisa := 1.0  # la usan las pruebas

var mundo: SubViewport
var campo: Node3D
var esc: Escenario
var fx: Efectos
var cam: Camera3D
var son: Sonidos
var azar := RandomNumberGenerator.new()
var gente: Array[Dictionary] = []  # {m, pose, vel, fase, va, mira, desde}
var columna: Array[Dictionary] = []  # los que desfilan: la misma ficha, con atras y x
var cabeza := 0.0  # por dónde va la punta del desfile
var marcha := 0.0  # a qué velocidad avanza
var saltada := false
var conversa := false  # el clic pasa de frase en vez de saltear
var _t := 0.0
var _plano := {}
var _raiz: Control
var _negro: ColorRect
var _texto: Label
var _titulo: Label
var _aviso: Label
var _caja: PanelContainer
var _sonando := {}
var _oculto: Node3D  # el que escucha, cuando la cámara le pasa por encima del hombro
var _pluma: AudioStreamPlayer  # suena mientras se escribe cada frase
var _bandidos := false
var _nombre: Label
var _dice: Label
var _sigue: Label
var _respuestas: VBoxContainer
var _cara: Retrato
var _telas: Array[Node3D] = []  # las que mueve el viento
var _volando: Array[Dictionary] = []  # los sombreros que tiraron al aire


## Muestra una cinemática y espera a que termine. x.clase es la función de escenas.gd.
static func ver(donde: Node, x: Dictionary, son_: Sonidos) -> void:
	if not Opciones.valores.escenas:
		return
	var c := new()
	c.son = son_
	donde.add_child(c)
	c._empezar.call_deferred(x)
	await c.termino
	c.queue_free()


func _empezar(x: Dictionary) -> void:
	layer = 30
	azar.seed = hash(str(x))
	_bandidos = Figuras.bandidos
	Figuras.bandidos = false
	_armar_pantalla()
	_titulo.text = x.get("titulo", "")
	get_viewport().disable_3d = true
	# En las charlas la música queda de fondo; en el resto se calla del todo
	son.callar(true, -14.0 if x.clase in ["presentarse", "informe", "camino", "jefe_vencido"] else -60.0)
	# Que se llegue a leer el título antes de armar todo
	await esperar(.8)
	mundo = SubViewport.new()
	mundo.own_world_3d = true
	mundo.msaa_3d = get_viewport().msaa_3d
	mundo.positional_shadow_atlas_size = 0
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
	mundo.add_child(cam)
	cam.current = true
	if Opciones.alta():
		cam.attributes = CameraAttributesPractical.new()
		cam.attributes.dof_blur_far_enabled = true
	var escenas: Object = load("res://scripts/escenas.gd").new(self)
	await escenas.call(x.clase, x)
	await fundir(true, .5 if not saltada else .2)
	termino.emit()


func _exit_tree() -> void:
	Clima.preparar("sol")
	Figuras.bandidos = _bandidos
	if get_viewport():
		get_viewport().disable_3d = false
	if is_instance_valid(son):
		son.callar(false)


# --- El lugar ---

## Un campo liso para la escena. plaza: con el suelo de tierra de las ciudades.
func lugar(terreno: String, hora: String, plaza: bool, clima := "sol") -> void:
	Reglas.usar_campo({plaza = plaza, terreno = terreno, largo = LARGO if plaza else 12})
	Escenario.hora = hora
	Escenario.clima = clima
	esc = Escenario.new()
	campo.add_child(esc)
	for l: DirectionalLight3D in esc.find_children("*", "DirectionalLight3D", true, false):
		l.light_energy *= .84  # el blanco de las paredes, de cerca, encandila
	fx = Efectos.new()
	campo.add_child(fx)


func piso(x: float, z: float) -> Vector3:
	return Vector3(x, Escenario.altura(x, z), z)


func cosa(malla: Mesh, x: float, z: float, giro := 0.0, tam := Vector3.ONE, baja := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	if malla.surface_get_material(0) == null:
		m.material_override = Figuras.material()
	Figuras.curtir(m)
	campo.add_child(m)
	m.position = piso(x, z) - Vector3(0, baja, 0)
	m.rotation.y = giro
	m.scale = tam
	return m


## Un animal suelto: vaca, buey, mula o llama. Mira como la gente, en grados.
func bicho(cual: String, x: float, z: float, mira := 0.0) -> MeshInstance3D:
	var m := cosa(Figuras.bicho(cual), x, z, deg_to_rad(mira), Vector3.ONE * TAM * azar.randf_range(.96, 1.04))
	m.material_override = Figuras.animal()
	return m


## Una casa de la región, en la medida de la gente: puertas por donde se entra y ladrillos chicos.
var _frente := 1.0  # cuánto mide de ancho la última que se pidió
func _casa_de(tablero: String, k: int) -> ArrayMesh:
	var l: Array = Pueblo.ESTILOS[Pueblo.DE_TABLERO.get(tablero, "cal")].fuera.filter(func(x): return x != "casona")
	var que: String = l[absi(k) % l.size()]
	_frente = {"teja": 1.45, "altos": 1.65, "altos_p": 1.6, "adobe": 1.42, "adobe_paja": 1.63, "adobe_patio": 1.75, "palo_paja": 1.63, "palo_chica": 1.23}[que]
	return Pueblo.malla(que, not Pueblo.Naturaleza.rico())


## La plaza de una ciudad: el cabildo y la iglesia al fondo, casas a los costados y el arco por donde se entra.
func plaza(tablero: String, hora: String, fiesta := true, clima := "sol") -> void:
	lugar(Reglas.PAISAJE_CIUDAD.get(tablero, "lomas"), hora, true, clima)
	var grande := tablero in ["ciudad", "capital"]
	if grande:
		cosa(Utileria.cabildo(), -4.0, -9.3)
	else:
		cosa(_casa_de(tablero, 0), -2.7, -10.2, 0, Vector3.ONE * 1.2)
		cosa(_casa_de(tablero, 1), -5.2, -10.4, 0, Vector3.ONE * 1.2)
	cosa(Figuras.campanario(-1), 3.1, -10.4, 0, Vector3.ONE * (3.2 if grande else 2.7))
	cosa(Utileria.arco(), 0, -9.8)
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var z := -7.4 + i * 2.15
			if absf(z + .95) < 1.0 and s < 0:
				continue  # una calle
			var y := azar.randf_range(1.1, 1.24)
			cosa(_casa_de(tablero, azar.randi()), s * (3.55 + azar.randf_range(-.06, .06)), z, [PI / 2, -PI / 2][int(s > 0)], Vector3(2.02 / _frente, y, 1.15), .05)
			if azar.randf() < .7:
				cosa(_casa_de(tablero, azar.randi()), s * 6.1, z + 1, 0, Vector3.ONE * 1.12 * azar.randf_range(1.0, 1.15), .05)
		for i in 3:
			cosa(_casa_de(tablero, azar.randi()), s * (7 + i * 2.3), -11.5 - azar.randf() * 2, 0, Vector3.ONE * 1.12 * azar.randf_range(1.0, 1.2), .05)
	for i in 5:
		cosa(_casa_de(tablero, azar.randi()), -5.0 + i * 2.5, -14.5, 0, Vector3.ONE * 1.12 * azar.randf_range(1.0, 1.2), .05)
	# En la calle del costado, una carreta con su yunta y las mulas de carga
	cosa(Figuras.carreta(true), -4.75, -1.0, PI / 2, Vector3.ONE * TAM)
	bicho("mula", -3.2, -1.55, 70)
	bicho("mula", -3.45, -.35, 115)
	if fiesta:
		for z: float in [-6.6, -3.4, -.4, 2.6]:
			var g := Utileria.guirnalda(Vector3(-2.75, 1.5, z), Vector3(2.75, 1.45, z + azar.randf_range(-.4, .4)))
			campo.add_child(g)
			g.position.y = Escenario.altura(0, z)
		for i in 4:
			var s := -1.0 if i % 2 else 1.0
			bandera(0, s * 2.62, -5.2 + i * 2.4, 2.2, .75)


func bandera(bando: int, x: float, z: float, alto := 1.7, ancho := .8, giro := 0.0) -> Node3D:
	var b := Utileria.bandera(bando, alto, ancho)
	campo.add_child(b)
	b.position = piso(x, z)
	b.rotation.y = giro
	_telas.append(b.get_meta("tela"))
	return b


# --- La gente ---

## Pone a alguien. mira: hacia dónde, en grados: 0 es hacia la cámara (+Z), 90 al este y -90 al oeste.
func poner(tipo: String, bando: int, x: float, z: float, mira := 0.0, pose := "quieto", pelaje := 0, cat := 1, tam := 1.0) -> Dictionary:
	var m := MeshInstance3D.new()
	Figuras.vestir(m, tipo, bando, pelaje, cat)
	if tipo in ["J", "K"]:
		m.set_meta("propio", .26)  # la misma cara en todas las escenas
	m.scale = Vector3.ONE * TAM * tam * azar.randf_range(.97, 1.03)
	campo.add_child(m)
	var g := {m = m, tipo = tipo, bando = bando, pelaje = pelaje, cat = cat, pose = pose, antes = pose, llega = 1.0, fase = azar.randf(), va = Vector2.ZERO, desde = 0.0, x = x, z = z, vel = 1.0}
	m.position = piso(x, z)
	m.rotation.y = deg_to_rad(mira)
	gente.append(g)
	return g


## Los vecinos a los dos lados de la calle, mirando al medio.
func vecinos(cuantos: int, de := -7.5, a := 5.5, poses := ["saluda", "aplaude", "festejo", "saluda", "quieto"]) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for i in cuantos:
		var s := -1.0 if i % 2 else 1.0
		var fila := (i / 2) % 3
		var z := lerpf(de, a, (i / 2 + azar.randf_range(.1, .9)) / (cuantos / 2.0))
		if s < 0 and z > -1.9 and z < .3:
			continue  # ahí se para el general
		var chico := azar.randf() < .16 and fila == 0
		var g := poner("M" if azar.randf() < .48 else "V", 0, s * (1.32 + fila * .3 + azar.randf_range(-.06, .06)), z, -90 * s + azar.randf_range(-22, 22), poses[azar.randi() % poses.size()], azar.randi() % 24 + (100 if chico else 0), 1, .66 if chico else azar.randf_range(.93, 1.02))
		g.vel = azar.randf_range(.85, 1.15)
		if fila == 2:
			Cuerpos.detallar(g.m, false)
		r.append(g)
	return r


## Cambia la pose de alguien o de varios.
func posar(quienes: Variant, pose: String) -> void:
	for g: Dictionary in quienes if quienes is Array else [quienes]:
		if g.pose != pose:
			g.pose = pose
			g.llega = 0.0
			g.desde = _t


## Camina derecho hasta un lugar. Devuelve cuánto tarda.
func caminar(g: Dictionary, x: float, z: float, vel := .5, pose := "marcha", despues := "quieto") -> float:
	var d := Vector2(x - g.x, z - g.z)
	var tarda := d.length() / vel
	g.va = d / tarda
	g.frena = _t + tarda
	g.despues = despues
	g.m.rotation.y = atan2(d.x, d.y)
	posar(g, pose)
	return tarda


func girar(g: Dictionary, mira: float, tarda := .5) -> void:
	var a: float = g.m.rotation.y
	create_tween().tween_property(g.m, "rotation:y", a + wrapf(deg_to_rad(mira) - a, -PI, PI), tarda)


## Forma la columna del desfile con la tropa de la campaña: el general a caballo, el abanderado y los tambores, y cada
## unidad con los hombres que tiene. ejercito: como en Campania.e.ejercito. Devuelve el largo.
func formar(ejercito: Array) -> float:
	var z := 0.0
	var suma := func(tipo: String, x: float, atras: float, pose: String, pelaje: int, cat: int) -> Dictionary:
		var g := poner(tipo, 0, x, 0, 0, pose, pelaje, cat)
		g.atras = atras
		g.x = x
		columna.append(g)
		return g
	var yo: Dictionary = suma.call("K", 0.0, 0.0, "paso", 64, 2)
	yo.yo = true
	z = .95
	var abandera: Dictionary = suma.call("D", 0.0, z, "porta_anda", 0, 2)
	llevar(abandera, Utileria.bandera(0, 2.7, 1.25))
	for x: float in [-.32, .32]:
		suma.call("T", x, z + .05, "desfila", 0, 2)
	z += .55
	var orden := ["F", "I", "A", "C"]
	var unidades := ejercito.filter(func(f): return f.tipo != "G" and f.hombres > 0)
	unidades.sort_custom(func(a, b): return a.cat > b.cat if a.tipo == b.tipo else orden.find(a.tipo) < orden.find(b.tipo))
	for f: Dictionary in unidades:
		var n := clampi(ceili(f.hombres / {"I": 2.0, "F": 2.0, "C": 4.0, "A": 3.0}[f.tipo]), 2, 16)
		match f.tipo:
			"C":
				for i in n:
					suma.call("C", (i % 2 - .5) * .52 if i < n - n % 2 else 0.0, z + (i / 2) * .76, "paso", i * 2 + f.hombres, f.cat)
				z += ceili(n / 2.0) * .76 + .25
			"A":
				var canon := cosa(Figuras.canon(), 0, 0, 0, Vector3.ONE * .95)
				columna.append({m = canon, x = 0.0, atras = z + .3, cosa = true})
				for i in mini(n, 6):
					suma.call("S", -.34 if i % 2 else .34, z + (i / 2) * .3, "desfila", 0, f.cat)
				z += 1.25
			_:
				for i in n:
					var fila := i / 4
					var en_fila := mini(4, n - fila * 4)
					suma.call(f.tipo, (i % 4 - (en_fila - 1) / 2.0) * .235, z + fila * .3, "desfila", 0, f.cat)
				z += ceili(n / 4.0) * .3 + .3
	return z


## Le da a un hombre algo para llevar parado adelante.
func llevar(g: Dictionary, que: Node3D) -> void:
	g.m.add_child(que)
	que.position = Vector3(-.04, .36, .18)
	_telas.append(que.get_meta("tela"))
	if g.pose == "inclina":  # el asta va casi acostada y la tela cuelga
		_telas.erase(que.get_meta("tela"))
		var y := Vector3(.1, .12, .25).normalized()
		var x := (Vector3.DOWN - y * Vector3.DOWN.dot(y)).normalized()
		que.transform = Transform3D(Basis(x, y, x.cross(y)), Vector3(-.12, .56, .02) - y * .3)
	g.lleva = que


func _process(delta: float) -> void:
	delta *= prisa
	_t += delta
	if saltada:
		return
	cabeza += marcha * delta
	for g in columna:
		g.z = cabeza - g.atras
		if g.has("cosa"):
			g.m.position = piso(g.x, g.z)
			g.m.rotation.x = -.03
	for g in gente:
		if g.va != Vector2.ZERO:
			g.x += g.va.x * delta
			g.z += g.va.y * delta
			if _t >= g.frena:
				g.va = Vector2.ZERO
				posar(g, g.despues)
		if g.has("sube"):
			g.m.position = Vector3(g.x, g.sube, g.z)
		else:
			g.m.position = piso(g.x, g.z)
		g.llega = minf(1, g.llega + delta / PASA)
		# El que camina mueve las piernas según lo que avanzó, así los pies no patinan
		var aca := Vector2(g.x, g.z)
		var avanza := aca.distance_to(g.get("aca", aca))
		g.aca = aca
		var ciclo: float = Cuerpos.Poses.avance(g.m.get_meta("grupo"), g.pose) * (TAM if g.has("atras") else g.m.scale.x)
		var k: float
		if g.pose in UNA_VEZ or g.pose.begins_with("muere"):
			k = clampf((_t - g.desde) / VEL.get(g.pose, 1.2), 0, .999)
			if g.pose == "encabrita" and k >= .99:
				posar(g, "quieto")
		elif ciclo > 0 and avanza > 0 and avanza < .5:
			g.pasos = g.get("pasos", 0.0) + avanza / ciclo
			k = fposmod(g.pasos + (g.fase * .035 if g.has("atras") and not g.pose in ["paso", "venia_paso"] else g.fase), 1)
		elif g.has("atras") and g.pose in ["desfila", "porta_anda", "paso", "venia_paso"]:
			k = fposmod(_t * PASO_VEL + (g.fase if g.pose in ["paso", "venia_paso"] else g.fase * .035), 1)  # la infantería, toda con el mismo pie
		else:
			k = fposmod(_t * VEL.get(g.pose, 1.0) * g.vel + g.fase, 1)
		Figuras.posar(g.m, g.pose, k, g.llega)
	for t in _telas:
		if is_instance_valid(t) and t.is_inside_tree():  # el asta va con quien la lleva; la tela, con el viento
			t.global_basis = Basis(Vector3.UP, VIENTO).scaled(Vector3.ONE * t.global_basis.y.length())
	for v in _volando:
		if v.m.position.y > v.piso or v.vel.y > 0:
			v.vel.y -= 2.6 * delta
			v.m.position += v.vel * delta
			v.m.rotation += v.gira * delta
	if _plano:
		_filmar(delta)


# --- La cámara ---

## Un plano: la cámara va de de a de2 mirando de a a a2 mientras dura. Espera a que termine.
func plano(dura: float, de: Vector3, a: Vector3, de2 := Vector3.INF, a2 := Vector3.INF, fov := 38.0) -> void:
	mirar(dura, de, a, de2, a2, fov)
	await esperar(dura)


## Lo mismo, sin esperar.
func mirar(dura: float, de: Vector3, a: Vector3, de2 := Vector3.INF, a2 := Vector3.INF, fov := 38.0) -> void:
	_plano = {t = 0.0, dura = dura, de = de, a = a, de2 = de if de2 == Vector3.INF else de2, a2 = a if a2 == Vector3.INF else a2, fov = fov}
	_filmar(0)


func _filmar(delta: float) -> void:
	_plano.t += delta
	var k: float = clampf(_plano.t / _plano.dura, 0, 1)
	k = lerpf(k, smoothstep(0, 1, k), .6)
	var de: Vector3 = _plano.de.lerp(_plano.de2, k)
	de.y = maxf(de.y, Escenario.altura(de.x, de.z) + .12)
	# Apenas un temblor, como si alguien la llevara
	de += Vector3(sin(_t * .9), sin(_t * 1.3 + 1), 0) * .006
	cam.fov = _plano.fov
	var mira: Vector3 = _plano.a.lerp(_plano.a2, k)
	cam.look_at_from_position(de, mira)
	enfocar(cam, de.distance_to(mira))


## Desenfoca lo que está detrás de lo que se mira: mucho en los primeros planos y casi nada en los planos abiertos.
static func enfocar(c: Camera3D, lejos: float) -> void:
	var f := c.attributes as CameraAttributesPractical
	if f:
		f.dof_blur_far_distance = lejos * 1.3 + .25
		f.dof_blur_far_transition = lejos * 1.6 + .5
		f.dof_blur_amount = lerpf(.085, .02, smoothstep(1.2, 6.0, lejos))


func esperar(dura: float) -> void:
	var hasta := _t + dura
	while _t < hasta and not saltada:
		await get_tree().process_frame


## Al negro o desde el negro.
func fundir(al_negro: bool, tarda := .6) -> void:
	var w := _negro.create_tween()
	w.tween_property(_negro, "color:a", 1.0 if al_negro else 0.0, tarda / prisa)
	if not al_negro:
		_titulo.create_tween().tween_property(_titulo, "modulate:a", 0.0, tarda / prisa)
		_aviso.create_tween().tween_property(_aviso, "modulate:a", .75, 1.2)
	else:
		for n: String in _sonando.keys():
			apagar(n, tarda)
	if al_negro or not saltada:
		await w.finished


# --- Textos ---

func _armar_pantalla() -> void:
	_raiz = Control.new()
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_raiz)
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for abajo in [false, true]:
		var f := ColorRect.new()
		f.color = Color("0c0806")
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_raiz.add_child(f)
		f.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if abajo else Control.PRESET_TOP_WIDE)
		if abajo:
			f.offset_top = -BORDE
		else:
			f.offset_bottom = BORDE
	_texto = _letrero(27, Color("efe3c4"))
	_texto.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_texto.offset_top = -BORDE + 6
	_texto.offset_bottom = -6
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aviso = _letrero(18, Color("b9a684"))
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_aviso.offset_left = -420
	_aviso.offset_right = -28
	_aviso.offset_top = 28
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aviso.text = "Clic para saltear"
	_aviso.modulate.a = 0
	_negro = ColorRect.new()
	_negro.color = Color("0c0806")
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_negro)
	_negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo = _letrero(44, Interfaz.DORADO)
	_titulo.add_theme_font_override("font", Interfaz.TITULOS)
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _letrero(tam: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Interfaz.TEXTO)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	_raiz.add_child(l)
	return l


## Una frase en la franja de abajo.
func contar(t: String) -> void:
	_texto.text = t
	_texto.modulate.a = 0
	_texto.create_tween().tween_property(_texto, "modulate:a", 1.0, .4)


## La cinta grande del final de las batallas, con otro texto.
func cinta(texto: String, pie: String) -> void:
	if saltada:
		return
	var c := Cierre.Cartel.new()
	c.texto = texto
	c.pie = pie
	_raiz.add_child(c)
	_raiz.move_child(c, _negro.get_index())
	c.position = Vector2((_raiz.size.x - c.size.x) / 2, -230)
	c.create_tween().tween_property(c, "position:y", 118.0, .9 / prisa).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Papelitos y pétalos que caen sobre la calle.
func papelitos(en: Vector3, ancho := Vector3(2.4, .1, 5)) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(.035, .035)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_OBJECT_DITHER
	mat.distance_fade_min_distance = .5
	mat.distance_fade_max_distance = 1.1
	q.material = mat
	for x: Array in [[Color("7db4dc"), 110], [Color("f7f2e4"), 110], [Color("d8645a"), 60], [Color("f0cf86"), 50]]:
		var p := CPUParticles3D.new()
		p.mesh = q
		p.amount = x[1]
		p.lifetime = 5.0
		p.preprocess = 3.5
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = ancho
		p.direction = Vector3.DOWN
		p.spread = 40
		p.gravity = Vector3(.05, -.1, 0)
		p.initial_velocity_min = .15
		p.initial_velocity_max = .45
		p.particle_flag_rotate_y = true
		p.angular_velocity_min = -260
		p.angular_velocity_max = 260
		p.angle_max = 360
		p.color = x[0]
		campo.add_child(p)
		p.position = en


## Tiran los sombreros al aire.
func sombreros(cuantos: int, en: Vector3, ancho := Vector2(1.5, 1.5)) -> void:
	for i in cuantos:
		var x := en.x + azar.randf_range(-ancho.x, ancho.x)
		var z := en.z + azar.randf_range(-ancho.y, ancho.y)
		var m := cosa(Utileria.sombrero(), x, z, 0, Vector3.ONE * TAM)
		var suelo := m.position.y + .01
		m.position.y += .5
		_volando.append({m = m, piso = suelo, vel = Vector3(azar.randf_range(-.25, .25), azar.randf_range(1.25, 2.0), azar.randf_range(-.25, .25)), gira = Vector3(azar.randf_range(-3, 3), 5, azar.randf_range(-3, 3))})


# --- Diálogos ---

func _armar_caja() -> void:
	_caja = PanelContainer.new()
	_caja.theme = tema_de_carteles()
	_caja.add_theme_stylebox_override("panel", Adornos.Marco.new(18, 14, Color("2a1d15", .985)))
	_raiz.add_child(_caja)
	_raiz.move_child(_caja, _negro.get_index())
	_caja.custom_minimum_size = Vector2(1120, 0)
	_caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caja.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caja.offset_bottom = -22
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_caja.add_child(h)
	_cara = Retrato.new(148)
	_cara.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_cara)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	h.add_child(v)
	var arriba := HBoxContainer.new()
	v.add_child(arriba)
	_nombre = Label.new()
	_nombre.add_theme_font_override("font", Interfaz.TITULOS)
	_nombre.add_theme_font_size_override("font_size", 27)
	_nombre.add_theme_color_override("font_color", Interfaz.DORADO)
	_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arriba.add_child(_nombre)
	_sigue = Label.new()
	_sigue.add_theme_font_size_override("font_size", 18)
	_sigue.add_theme_color_override("font_color", Color("b9a684"))
	arriba.add_child(_sigue)
	_dice = Label.new()
	_dice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dice.custom_minimum_size = Vector2(900, 72)
	_dice.add_theme_font_size_override("font_size", 25)
	_dice.add_theme_color_override("font_color", Interfaz.CLARO)
	v.add_child(_dice)
	_respuestas = VBoxContainer.new()
	_respuestas.add_theme_constant_override("separation", 6)
	v.add_child(_respuestas)
	_caja.visible = false


static func tema_de_carteles() -> Theme:
	var i := Interfaz.new()
	i._armar_tema()
	var t := i.tema
	i.free()
	return t


## Alguien dice algo y se espera un clic. g es quien habla en la escena; escuchan, los demás.
func habla(g: Dictionary, nombre: String, texto: String, escuchan: Array = []) -> void:
	if saltada:
		return
	if _caja == null:
		_armar_caja()
	conversa = true
	_aviso.text = "Esc para saltear"
	contar("")
	_caja.visible = true
	_respuestas.visible = false
	_nombre.text = nombre
	_sigue.text = "Clic para seguir"
	_cara.mostrar_a("J" if g.tipo == "K" else g.tipo, g.bando, g.pelaje, g.cat, g.m.get_meta("propio"))
	posar(g, "habla")
	for o: Dictionary in escuchan:
		posar(o, "quieto" if o.tipo in ["K", "C"] else "escucha")
	_dice.text = texto
	_dice.visible_ratio = 0
	_caja.reset_size()
	var w := _dice.create_tween()
	w.tween_property(_dice, "visible_ratio", 1.0, texto.length() / 55.0 / prisa)
	_escribir(true)
	w.tween_callback(_escribir.bind(false))
	await _toque
	if not saltada and _dice.visible_ratio < 1:
		w.kill()
		_dice.visible_ratio = 1
		_escribir(false)
		await _toque
	_escribir(false)
	if saltada:
		_caja.visible = false
	elif not g.tipo in ["K", "C"]:
		posar(g, "escucha")


## Las respuestas que puede dar el jugador. Devuelve cuál eligió; si saltea, la primera.
func elige(opciones: Array) -> int:
	if saltada:
		return 0
	for h in _respuestas.get_children():
		h.free()
	for i in opciones.size():
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, opciones[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Interfaz.TEXTO)
		b.add_theme_font_size_override("font_size", 23)
		b.pressed.connect(_toque.emit.bind(i))
		_respuestas.add_child(b)
	_respuestas.visible = true
	_sigue.text = "Elegí qué contestar"
	_caja.reset_size()
	while true:
		var i: int = await _toque
		if saltada:
			_caja.visible = false
			return 0
		if i >= 0:
			_respuestas.visible = false
			son.tocar("clic")
			return i
	return 0


func callar() -> void:
	conversa = false
	_mostrar_al_que_escucha()
	if _caja:
		_caja.visible = false
	_aviso.text = "Clic para saltear"


## La cámara sobre el hombro de otro, mirando a quien habla.
func sobre_el_hombro(quien: Dictionary, otro: Dictionary, lado := 1.0, cerca := .95) -> void:
	var a := cara_de(quien)
	var b := cara_de(otro)
	# Si no, se le mete el sombrero en el cuadro
	_mostrar_al_que_escucha()
	_oculto = otro.m
	_oculto.visible = false
	var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var p := Vector3(-d.z, 0, d.x) * lado
	a.y -= .1 if quien.tipo in ["K", "C"] else -.05  # más arriba en el cuadro, que abajo va el cartel
	mirar(12, a + d * cerca + p * .56 + Vector3(0, .05, 0), a - Vector3(0, .13, 0) + d * .08, a + d * (cerca - .13) + p * .5 + Vector3(0, .04, 0), Vector3.INF, 36)


## Los dos de perfil, para cuando contesta el jugador.
func de_a_dos(quien: Dictionary, otro: Dictionary) -> void:
	_mostrar_al_que_escucha()
	var a := cara_de(quien)
	var b := cara_de(otro)
	var medio := (a + b) * .5
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var p := Vector3(-d.z, 0, d.x).normalized()
	if p.z < 0:
		p = -p  # del lado de la cámara, sin las carpas en el medio
	var lejos := maxf(1.3, d.length() * 1.55)
	var mira := medio - Vector3(0, .17, 0)  # las caras arriba, que abajo va el cartel
	mirar(12, medio + p * lejos + Vector3(0, .1, 0), mira, medio + p * (lejos - .14) + Vector3(0, .09, 0), Vector3.INF, 36)


func _mostrar_al_que_escucha() -> void:
	if is_instance_valid(_oculto):
		_oculto.visible = true
	_oculto = null


func cara_de(g: Dictionary) -> Vector3:
	return piso(g.x, g.z) + Vector3(0, .8 if g.tipo in ["K", "C"] else .47, 0)


# --- Sonido ---

## Un sonido que sigue hasta que se lo apaga o termina la escena.
func sonar(cual: String, db := 0.0, entra := .8) -> void:
	if _sonando.has(cual) or saltada or not Sonidos.EFECTOS.has(cual):
		return
	var a := AudioStreamPlayer.new()
	a.bus = "Efectos"
	a.stream = Sonidos.EFECTOS[cual][0].duplicate()
	a.stream.loop = true
	a.volume_db = -40
	add_child(a)
	a.play()
	a.create_tween().tween_property(a, "volume_db", db, entra)
	_sonando[cual] = a


func apagar(cual: String, tarda := .8) -> void:
	if _sonando.has(cual):
		var a: AudioStreamPlayer = _sonando[cual]
		_sonando.erase(cual)
		a.create_tween().tween_property(a, "volume_db", -50.0, tarda)


func _escribir(si: bool) -> void:
	if _pluma == null:
		_pluma = AudioStreamPlayer.new()
		_pluma.bus = "Efectos"
		_pluma.stream = Sonidos.EFECTOS.pluma[0].duplicate()
		_pluma.stream.loop = true
		_pluma.volume_db = -5
		add_child(_pluma)
	if si:
		_pluma.play()
	else:
		_pluma.stop()


# --- Teclas ---

func _input(ev: InputEvent) -> void:
	if _caja and _caja.visible and _respuestas.visible and ev is InputEventMouse and _caja.get_global_rect().has_point(_caja.get_global_mouse_position()):
		return  # los botones de las respuestas
	var clic: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
	var tecla: bool = ev is InputEventKey and ev.pressed and not ev.echo
	if ev is InputEventMouseButton or ev is InputEventKey:
		get_viewport().set_input_as_handled()
	if tecla and _respuestas and _respuestas.is_visible_in_tree() and ev.keycode - KEY_1 in range(_respuestas.get_child_count()):
		_toque.emit(ev.keycode - KEY_1)
		return
	if _t < .5:
		return
	if tecla and ev.keycode == KEY_ESCAPE or not conversa and (clic or tecla and ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
		saltear()
	elif clic or tecla and ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_toque.emit(-1)


func saltear() -> void:
	if not saltada:
		saltada = true
		_toque.emit(-2)
