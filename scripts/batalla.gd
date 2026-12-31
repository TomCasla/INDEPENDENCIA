extends Node3D
## Lleva la batalla: ubicar, turno del jugador, turno del rival y final.

const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const Figuras := preload("res://scripts/figuras.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Efectos := preload("res://scripts/efectos.gd")
const Vivos := preload("res://scripts/vivos.gd")
const Desafios := preload("res://scripts/desafios.gd")
const Huellas := preload("res://scripts/huellas.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")
const Regimiento := preload("res://scripts/regimiento.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const Opciones := preload("res://scripts/opciones.gd")
const Creditos := preload("res://scripts/creditos.gd")
const Campania := preload("res://scripts/campania.gd")
const Guia := preload("res://scripts/guia.gd")
const Habilidades := preload("res://scripts/habilidades.gd")
const Paginas := preload("res://scripts/paginas.gd")
const Historia := preload("res://scripts/historia.gd")
const Cierre := preload("res://scripts/cierre.gd")
const Carga := preload("res://scripts/carga.gd")

const FORMACION := [["C", 1, 9], ["I", 3, 9], ["F", 4, 9], ["F", 6, 9], ["I", 8, 9], ["G", 5, 10], ["A", 7, 10]]
const AYUDA := "[b]Tu turno:[/b] clic en una unidad tuya y clic en una casilla verde para moverla, también en diagonal. En naranja se ve hasta dónde dispara. Los enemigos en rojo están a tu alcance: con un clic se acerca y ataca. El cuerpo a cuerpo también vale en diagonal.
[b]Peligro:[/b] al apuntar a una casilla verde, un signo de exclamación marca a los enemigos que te podrían atacar ahí.
[b]Puntos:[/b] antes de atacar se ven los puntos de cada lado. Suman la moral, el general a 2 casillas o menos, la loma, el bosque y mantener la posición (no moverse en el turno). Además hay azar: entre parejos puede ganar cualquiera.
[b]Hacia dónde mira:[/b] la flecha del suelo es el frente. De costado se pega apenas más fuerte; por la espalda, mucho más y sin respuesta. Con clic derecho en una casilla, la unidad elegida mira hacia ahí.
[b]Grandes y chicas:[/b] contra una unidad chica no entran todos a pelear: como mucho, una vez y media los hombres de la otra. Y cada ataque que una unidad ya recibió en el turno le baja la respuesta a la mitad: a una grande conviene atacarla con varias seguidas.
[b]Formaciones:[/b] se eligen en el panel de la unidad y cambiar cuesta un movimiento. [b]Línea[/b] (fusileros): tira más fuerte, pero avanza de a una casilla por turno. [b]Columna[/b] (infantería): carga más fuerte. [b]Cuadro[/b] (las dos): frena a la caballería y no tiene costado ni espalda, pero no se mueve ni carga. En columna y en cuadro van apiñados: los tiros les pegan más. En los bosques, los escombros y las casas no se puede formar.
[b]Categorías:[/b] los galones dicen qué tan buena es la unidad: ninguno es milicia; uno, enlistados; dos, profesionales; tres, élite. Cada escalón suma un punto y hace que aguante más antes de huir.
[b]Unir:[/b] dos unidades iguales que estén pegadas se pueden juntar con el botón «Unir», hasta 50 hombres. A las dos se les termina el turno. Después de la batalla, cada una vuelve a ser la de antes con sus bajas.
[b]Terreno:[/b] los bosques, los vados y las pircas frenan. El bosque y la pirca cubren; en el vado se defiende peor. El agua no se cruza, pero se dispara por encima. Con más tropa, el campo es más grande.
[b]El campo:[/b] casi todos traen algo que se puede usar una sola vez, con el borde turquesa: pasto seco para prender, una tropilla para soltar, piedras para hacer rodar o un puente para cortar. Elegí una unidad que llegue al lado (los cañones no) y usá el botón de su panel: gasta su ataque. Pasa recién al empezar tu próximo turno. Las casillas donde va a pegar quedan en fucsia y le pega a cualquiera que siga ahí, tuyo o de ellos. El rival también los puede usar. Con lluvia o nieve el pasto no prende.
[b]Sargentos y banderas:[/b] en la campaña, los sargentos que te tienen confianza y las banderas con tres cintas le suman algo a su unidad. Se ve entre los puntos del ataque.
[b]Ciudades:[/b] el que ataca gana si vence a todos o si pisa una de las dos entradas, que tienen un arco y una bandera. En las azoteas entran la infantería, los fusileros y el general a pie: casi no les llegan los disparos y no tienen espalda. Desde la iglesia se tira más lejos y se ve todo. Las barricadas tapan la calle: las rompen un cañonazo o la infantería pegada, gastando su ataque. Dos cañonazos tiran una casa.
[b]Tu general:[/b] en la campaña aprende habilidades. Las que son órdenes tienen su botón abajo a la derecha: una sola por turno, y cada una una vez por batalla. Si tu general huye, no puede dar más.
[b]Cámara:[/b] rueda para acercar, flechas o WASD para mover, botón del medio para girar e inclinar.
[b]Teclas:[/b] Tab pasa a la siguiente unidad sin usar, G gira, Z deshace, Enter termina el turno, Espacio acelera al rival, Esc pausa."
const MENU := "res://escenas/menu.tscn"
const MAPA := "res://escenas/campania.tscn"
const PERSONALIZADA := "res://escenas/personalizada.tscn"
## Lo que se guarda de cada ficha cuando se guarda la pelea.
const CAMPOS := ["nombre", "pos", "mira", "hombres", "inicial", "tiro", "choque", "defensa", "alcance", "pasos", "moral", "movidos",
	"frenada", "ataco", "cambios", "recibidos", "forma", "huye", "cat", "montado", "partes"]
const FINALES_ESCARAMUZA := {"gana": "Victoria", "pierde": "Derrota", "retirada": "Retirada"}

var est: Reglas
var pelea := Campania.pelea  # vacía es la batalla del valle suelta; ver Campania.preparar_pelea
var escaramuza := false
var suelta := false  # batalla personalizada: con las reglas de las de campaña, pero sin campaña
var guia: Guia  # solo en la batalla guiada
var ellos := "los realistas"
var fase := "menu"  # menu, ubicar, jugador, rival, fin
var ocupado := false
var nivel := "normal"
var elegida: Reglas.Ficha
var alcanza := {}
var deshacer: Array[Dictionary] = []
var regs := {}
var etqs := {}
var azar := RandomNumberGenerator.new()
var partida := 0
var ui: Interfaz
var esc: Escenario
var son: Sonidos
var cam: Camera3D
var campo: Node3D
var pivote := Vector3(0, 0, .75)
var distancia := 14.8
var giro := 0.0
var inclinar := 0.0  # grados que suma el jugador con el botón del medio
var velocidad := 1.0  # la usan las pruebas
var _mouse := Vector2(-1, -1)
var _apuntada := Vector2i(-1, -1)
var fx: Efectos
var huellas: Huellas
var vivos: Vivos
## Lo que se ve: persigue a pivote, distancia, giro e inclinar, que es lo que pide el jugador.
var _vista := {}
var _paseo := Vector3.ZERO  # a qué velocidad lleva la cámara el jugador
var _toma := {}  # el ataque que acompaña la cámara: foco y cerca (cuánto se acerca)
var _k_toma := 0.0
var _foco := Vector3.ZERO
var _cerca := 1.0
var _temblor := 0.0
var _de_cerca := true
var opciones := Opciones.valores
var cuentas := {}
var _fichas := {}  # id -> la ficha con la que empezó
var _uniendo := false  # falta elegir a cuál se une la elegida
var salteando := false
var _confirmar_fin := false
var _menu_abierto := false
var _cierre: Cierre  # mientras dura el final, la cámara es suya
var _ultimo := Vector3.ZERO  # dónde se vio por última vez a una unidad propia
var _contada := false  # si ya se leyó la historia de antes de la batalla
var _por_armar: Array[Callable] = Figuras.pendientes()


func _ready() -> void:
	azar.randomize()
	if pelea.has("semilla"):
		azar.seed = pelea.semilla
	escaramuza = pelea.has("rivales")
	suelta = pelea.get("suelta", false)
	Figuras.bandidos = pelea.get("clase", "") == "bandidos"
	if escaramuza:
		Reglas.usar_campo(pelea.campo)
		if pelea.has("reanudar"):
			# Como había quedado, con las casas y barricadas rotas
			Reglas.MAPA = pelea.reanudar.mapa.duplicate()
			Reglas._golpes = pelea.reanudar.golpes.duplicate()
		Escenario.hora = pelea.campo.hora
		Escenario.clima = pelea.campo.get("clima", "sol")
	else:
		Reglas.usar_valle()
		Escenario.hora = "valle"
		Escenario.clima = "sol"
	if escaramuza:
		distancia = {8: 11.5, 10: 13.2, 14: 17.2}.get(Reglas.ANCHO, distancia)
		pivote.z = .4 if Reglas.ANCHO < 12 else .75
		if Figuras.bandidos:
			ellos = "los bandidos"
	distancia *= .94  # la cámara mira más de costado que de arriba
	esc = Escenario.new()
	add_child(esc)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	son = Sonidos.new()
	son.lista = "batalla"
	add_child(son)
	ui = Interfaz.new()
	add_child(ui)
	ui.batalla.connect(_empezar_batalla)
	ui.fin_turno.connect(_terminar_turno)
	ui.girar.connect(_girar_elegida)
	ui.deshacer.connect(_deshacer)
	ui.formar.connect(_formar_elegida)
	ui.unir.connect(_unir_elegida)
	ui.usar.connect(_usar_elegida)
	ui.retirada.connect(_pedir_retirada)
	ui.pausa.connect(_pausar)
	ui.rapido.connect(func(): _opcion("rapido", ui.b_rapido.button_pressed))
	ui.saltear.connect(func(): salteando = fase == "rival")
	ui.tarjeta.connect(_tarjeta)
	ui.sonar.connect(son.tocar)
	ui.orden.connect(_ordenar)
	_leer_opciones()
	fx = Efectos.new()
	add_child(fx)
	fx.pego.connect(func(_en: Vector3): _temblor = 1.0 if _acompaña() else 0.0)
	huellas = Huellas.new(fx)
	add_child(huellas)
	vivos = Vivos.new()
	vivos.fx = fx
	vivos.son = son
	add_child(vivos)
	son.ambiente(Escenario.clima)
	_nueva()
	if not has_meta("sin_preparar"):  # solo prueba_tirones
		fx.preparar(pivote - Vector3(0, 2, 0), regs.values()[0])


# --- Preparación ---

func _nueva() -> void:
	partida += 1
	fase = "menu"
	fx.limpiar()
	huellas.limpiar()
	_toma = {}
	ocupado = false
	elegida = null
	deshacer.clear()
	if campo:
		campo.queue_free()
	campo = Node3D.new()
	add_child(campo)
	for e: Node in etqs.values():
		e.queue_free()
	regs.clear()
	etqs.clear()
	est = Reglas.new()
	cuentas.clear()
	_fichas.clear()
	salteando = false
	if escaramuza:
		est.armar(pelea)
		var s: Dictionary = pelea.get("reanudar", {})
		for f in est.fichas:
			if s:
				for k: String in CAMPOS:
					f.set(k, s.fichas[f.id][k])
			_vestir(f)
		if s:
			_reponer(s)
		vivos.armar(est.vivos, esc)
	else:
		for x: Array in FORMACION:
			_poner(x, 0)
		for x: Array in Rival.FORMACIONES[azar.randi() % 3]:
			_poner(x, 1)
	if Figuras.bandidos or pelea.has("guiada"):
		est.formas[1] = []
	esc.limpiar_marcas()
	ui.borrar_registro()
	ui.modo("nada")
	ui.avisar("")
	ui.mostrar_ficha(null, false)
	ui.titulo.text = pelea.titulo if escaramuza else "La batalla del valle"
	ui.rivales.text = "Bandidos" if Figuras.bandidos else "Realistas"
	ui.estado.text = "" if suelta else Campania.fecha() if escaramuza and Campania.e else "Enero de 1816"
	ui.explicar("")
	ui.ronda.text = ""
	ui.armar_tarjetas(est.fichas.filter(func(f): return f.bando == 0))
	ui.armar_ordenes(Habilidades.ordenes(est.habilidades))
	_refrescar_todas()
	if pelea.has("reanudar"):
		_seguir_pelea(pelea.reanudar)
	elif escaramuza and pelea.get("emboscada", false):
		nivel = pelea.nivel
		_emboscada()
	elif escaramuza:
		if Reglas.DEFIENDE >= 0:
			ui.anotar("Las entradas tienen un arco y una bandera.")
		elif pelea.campo.has("escenario"):
			var x: Dictionary = Reglas.ESCENARIOS[pelea.campo.escenario]
			ui.anotar("%s. %s" % [x.nombre, x.nota])
		if est.vivos:
			ui.anotar("En este campo hay algo para usar: %s." % " y ".join(est.vivos.map(func(v): return Reglas.VIVOS[v.clase].nombre.to_lower())))
		_ubicar(pelea.nivel)
		if pelea.has("guiada"):
			ui.avisar("")
			pivote.z = -.3  # más abajo, que arriba va el panel de la guía
			guia = Guia.new(self)
			add_child(guia)
	else:
		_inicio()


func _emboscada() -> void:
	fase = "ubicar"
	_guardar()
	ui.con("emboscada").cartel("¡Emboscada!", "[center]Los realistas salen de los dos lados del camino. Juegan primero.[/center]", [["¡A las armas!", _turno_rival]], 560)


# --- La pelea guardada ---

## En Difícil la pelea de la campaña se guarda a cada paso: salir no sirve para deshacerla. El azar también se
## guarda, así que al volver todo sale igual.
func _se_guarda() -> bool:
	return escaramuza and not suelta and not pelea.has("guiada") and pelea.get("nivel", "") == "dificil" and not Campania.e.is_empty()


func _guardar(en_fase := "", como := "") -> void:
	if not _se_guarda():
		return
	var fichas := {}
	for id: int in _fichas:
		var d := {}
		for k: String in CAMPOS:
			d[k] = _fichas[id].get(k)
		fichas[id] = d
	var unidas := {}
	for id: int in est.unidas:
		unidas[id] = est.unidas[id].id
	Campania.guardar_pelea({fase = en_fase if en_fase else fase, como = como, nivel = nivel, azar = azar.state,
		mapa = Reglas.MAPA.duplicate(), golpes = Reglas._golpes.duplicate(), fichas = fichas.duplicate(true), vivas = est.fichas.map(func(f): return f.id),
		cuentas = cuentas.duplicate(true), medio_turno = est.medio_turno, dadas = est.dadas.duplicate(), orden = est.orden,
		dio_orden = est.dio_orden, unidas = unidas, iniciales = est._iniciales.duplicate(), aguante = est.aguante, vivos = est.vivos.duplicate(true)})


## Saca las que ya no estaban y devuelve las cuentas y lo de las reglas.
func _reponer(s: Dictionary) -> void:
	cuentas.merge(s.cuentas.duplicate(true), true)
	var por_id := {}
	for f in est.fichas:
		por_id[f.id] = f
		if not f.id in s.vivas:
			regs[f.id].queue_free()
			regs.erase(f.id)
			etqs[f.id].queue_free()
			etqs.erase(f.id)
	est.fichas.assign(s.vivas.map(func(id): return por_id[id]))
	for id: int in s.unidas:
		est.unidas[id] = por_id[s.unidas[id]]
	est.medio_turno = s.medio_turno
	est.dadas = s.dadas.duplicate()
	est.orden = s.orden
	est.dio_orden = s.dio_orden
	est._iniciales.assign(s.iniciales)
	est.aguante = s.aguante
	if s.has("vivos"):
		est.vivos.assign(s.vivos.duplicate(true))


func _seguir_pelea(s: Dictionary) -> void:
	pelea.erase("reanudar")
	nivel = s.nivel
	azar.state = s.azar
	match s.fase:
		"ubicar":
			if pelea.get("emboscada", false):
				_emboscada()
				return
			_ubicar(nivel)
		"jugador":
			fase = "jugador"
			ocupado = false
			ui.modo("jugador")
			_mostrar_ronda()
			ui.estado.text = "Tu turno"
			_refrescar_todas()
			_marcar()
			_terminada.call_deferred()
		"rival":
			_turno_rival.call_deferred()
		"final":
			_final.call_deferred(s.como)
			return
	ui.avisar("La pelea sigue donde la dejaste", 2.4)


## como: cómo terminó la batalla, o "" si se la salteó.
func _a_la_campania(como: String) -> void:
	Campania.nueva(pelea.nivel, pelea.get("nombre", ""))
	Campania.guardar()
	Campania.novedad = {inicio = como}
	_ir_a(MAPA)


func _ir_a(escena: String) -> void:
	Carga.ir(get_tree(), escena, "viaje")


func _inicio() -> void:
	_menu_abierto = false
	if pelea.has("prologo"):
		if not _contada:
			Historia.prologo(ui, func():
				_contada = true
				_inicio())
			return
		ui.con("general", 190).cartel("La decisión", "[center]%s[/center]" % Historia.DECISION, [["A la batalla", _ubicar.bind(pelea.nivel)],
			["Cómo se juega", _ayuda.bind(_inicio)], ["Saltear la batalla", _a_la_campania.bind("")]], 900, true, "Esc: opciones y créditos")
		return
	ui.con("ejercito", 150).cartel("La batalla del valle", "[center]%s\n\n¿Qué tan bien piensa el comandante realista?\nSus tropas valen siempre lo mismo que las tuyas.[/center]" % Historia.DECISION,
		[["Fácil", _ubicar.bind("facil")], ["Normal", _ubicar.bind("normal")], ["Difícil", _ubicar.bind("dificil")],
		[], ["Cómo se juega", _ayuda.bind(_inicio)], ["Menú principal", _al_menu]], 900, true, "Esc: opciones y créditos")


## El menú de Esc antes de empezar la batalla.
func _menu() -> void:
	_menu_abierto = true
	ui.pausar("Menú", ui.titulo.text, [["Volver", _inicio], ["Opciones", _ver_opciones.bind(_menu)], ["Créditos", _creditos.bind(_menu)], ["Menú principal", _al_menu]])


func _ayuda(volver: Callable) -> void:
	ui.cartel("Cómo se juega", AYUDA, [["Volver", volver]], 1050)


func _creditos(volver: Callable) -> void:
	ui.cartel("Créditos", Creditos.TEXTO, [["Volver", volver]], 900)


# --- Pausa y opciones ---

func _pausar() -> void:
	if fase == "menu":
		if _menu_abierto:
			_inicio()
		else:
			_menu()
		return
	if fase == "fin" or (ui.hay_cartel() and not get_tree().paused):
		return
	get_tree().paused = true
	ui.al_cerrar(func(): get_tree().paused = false)
	var l := [["Seguir", func(): pass], ["Opciones", _ver_opciones.bind(_pausar)], ["Cómo se juega", _ayuda.bind(_pausar)],
		["Créditos", _creditos.bind(_pausar)], ["Empezar de nuevo", _otra_vez if suelta else func(): get_tree().paused = false; _nueva()], ["Menú principal", _al_menu]]
	if pelea.has("desafio"):
		l.insert(5, ["Otros desafíos", _a_los_desafios])
	elif suelta and guia == null:
		l.insert(5, ["Cambiar los ejércitos", _ir_a.bind(PERSONALIZADA)])
	elif escaramuza and not suelta:
		l.remove_at(4)
	var pie := "%s, ronda %d" % [ui.titulo.text, _ronda()]
	if _se_guarda():
		pie += "\nEn Difícil la pelea queda guardada: al volver sigue donde la dejaste"
	elif escaramuza and not suelta:
		pie += "\nSi salís ahora, la campaña sigue desde antes de esta pelea o de este viaje"
	ui.pausar("Pausa", pie, l)


func _ver_opciones(volver: Callable) -> void:
	ui.opciones(opciones, _opcion, volver)


func _leer_opciones() -> void:
	Opciones.leer()
	for k: String in opciones:
		_aplicar(k)


func _opcion(k: String, v: Variant) -> void:
	Opciones.cambiar(k, v)
	_aplicar(k)


func _aplicar(k: String) -> void:
	Opciones.aplicar(k, son, get_window())
	if k == "rapido":
		ui.b_rapido.set_pressed_no_signal(opciones.rapido)


func _al_menu() -> void:
	Campania.pelea = {}
	_ir_a(MENU)


func _poner(x: Array, bando: int, hombres := 0) -> Reglas.Ficha:
	return _vestir(est.agregar(x[0], bando, Vector2i(x[1], x[2]), hombres))


## Le pone figuras, etiqueta y cuentas a una ficha.
func _vestir(f: Reglas.Ficha) -> Reglas.Ficha:
	var bando := f.bando
	var r := Regimiento.new()
	campo.add_child(r)
	r.armar(f)
	r.levanta_polvo.connect(func(en: Vector3): fx.nube(en, 2, fx.polvo, .3, 1.5, Vector3(0, .35, 0), 70, .3))
	r.tira.connect(func(en: Vector3, hacia: Vector3): fx.fusil(en, hacia))
	_detallar(r.figuras)
	regs[f.id] = r
	_fichas[f.id] = f
	cuentas[f.id] = {tipo = f.tipo, bando = bando, inicial = f.inicial, hizo = 0, sufrio = 0, huyeron = 0}
	var e := Interfaz.Etiqueta.new()
	e.bando = bando
	e.inicial = f.inicial
	e.cat = f.cat
	e.cintas = f.cintas
	e.trofeo = f.trofeo
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.etiquetas.add_child(e)
	etqs[f.id] = e
	return f


func _ubicar(n: String) -> void:
	nivel = n
	fase = "ubicar"
	ui.modo("ubicar")
	if Reglas.DEFIENDE == 0:
		ui.avisar("Defendé las entradas durante %d rondas" % est.aguante)
	elif Reglas.DEFIENDE == 1:
		ui.avisar("Vencelos o pisá una entrada antes de %d rondas" % Reglas.LIMITE)
	elif pelea.has("desafio"):
		ui.avisar(Desafios.TODOS[pelea.desafio].corta)
	else:
		ui.avisar("Ellos atacan primero: ganás si resistís %d rondas" % est.aguante if est.aguante else "Ubicá tus unidades en las dos primeras filas")
	ui.estado.text = ""
	ui.explicar("Clic en una unidad y en una casilla celeste")
	_marcar()
	_guardar()


func _empezar_batalla() -> void:
	if fase != "ubicar" or ui.hay_cartel() or (guia and not guia.deja_boton(ui.b_batalla)):
		return
	if est.aguante:
		_turno_rival()
	else:
		_turno_jugador()


## Dónde se puede ubicar la tropa: dos filas, tres si se espera al enemigo en posición, o la ciudad si se la defiende.
func _se_ubica(c: Vector2i, quien: Reglas.Ficha = null) -> bool:
	if quien and Reglas.adentro(c) and not Reglas.puede_pisar(quien.tipo, c, quien.montado):
		return false
	if Reglas.DEFIENDE == 0:
		return Reglas.adentro(c) and Reglas.en_ciudad(c) and not Reglas.terreno(c) in ["R", "X"]
	return Reglas.adentro(c) and c.y >= Reglas.ALTO - (3 if est.aguante else 2) and not Reglas.terreno(c) in ["R", "W"]


# --- Turno del jugador ---

func _ronda() -> int:
	return (est.medio_turno + 1) / 2


func _turno_jugador() -> void:
	if est.no_entro():
		ui.anotar("Se acabó el tiempo: la ciudad resistió." if Reglas.DEFIENDE == 1 else "Se acabó el tiempo.")
		_final("retirada")
		return
	var animadas := est.empezar_turno(0)
	if est.sucesos and not await _pasan_cosas():
		return
	fase = "jugador"
	ocupado = false
	elegida = null
	deshacer.clear()
	ui.modo("jugador")
	salteando = false
	_confirmar_fin = false
	_mostrar_ronda()
	ui.estado.text = "Tu turno"
	ui.avisar("Tu turno", 1.2)
	for f in animadas:
		ui.anotar("Tu general levanta el ánimo de %s." % _nombre(f))
	_refrescar_todas()
	_marcar()
	_guardar()


## Muestra lo que hicieron el fuego, la tropilla, las piedras o el puente. Devuelve false si con eso terminó la batalla.
func _pasan_cosas() -> bool:
	var p := partida
	ocupado = true
	esc.limpiar_marcas()
	for s: Dictionary in est.sucesos.duplicate():
		var v: Dictionary = s.cual
		ui.avisar({"pasto": "¡El fuego!", "tropilla": "¡La tropilla!", "piedras": "¡Las piedras!", "puente": "¡Cae el puente!"}[v.clase], 1.6)
		var medio := Vector3.ZERO
		for c: Vector2i in v.va:
			medio += Escenario.centro(c) / v.va.size()
		if v.va:
			_acompañar(medio, .75)
		await vivos.pasa(est.vivos.find(v), v, esc)
		if p != partida:
			return false
		var linea: Array[String] = []
		for g: Dictionary in s.golpes:
			var f: Reglas.Ficha = g.ficha
			cuentas[f.id].sufrio += g.caidos
			regs[f.id].quedan(f.hombres, campo, "canon")
			_numero(regs[f.id].position, g.caidos)
			linea.append("%s pierde%s %d%s" % [_nombre(f), "n" if f.tipo in ["F", "A"] else "", g.caidos, " y huye" + ("n" if f.tipo in ["F", "A"] else "") if g.huye else ""])
			if g.huye:
				_sacar(f)
			elif Escenario.casilla(regs[f.id].position) != f.pos:
				await regs[f.id].ir(Escenario.centro(f.pos), .8)
				regs[f.id].apoyar()
		ui.anotar("%s: %s." % [{"pasto": "El fuego corre por el pasto", "tropilla": "Pasa la tropilla", "piedras": "Ruedan las piedras", "puente": "Se cae el puente"}[v.clase], ", ".join(linea) if linea else "no quedaba nadie"])
		_toma = {}
		await _espera(.7)
		if p != partida:
			return false
	_refrescar_todas()
	ocupado = false
	return not _terminada()


## Lo del campo que la elegida puede usar en este turno, o vacío.
func _usable() -> Dictionary:
	if fase == "jugador" and not ocupado and elegida and guia == null:
		for v in est.vivos:
			if est.mejor_usar(elegida, v, alcanza).x >= 0:
				return v
	return {}


func _usar_elegida() -> void:
	var v := _usable()
	if v.is_empty() or ui.hay_cartel():
		return
	var u := elegida
	var desde := est.mejor_usar(u, v, alcanza)
	var p := partida
	ocupado = true
	if desde != u.pos and not await _mover(u, desde):
		return
	deshacer.clear()
	await _usar(u, v)
	if p != partida:
		return
	ocupado = false
	elegida = null
	if not _terminada():
		_marcar()


## Una unidad gasta su ataque en ponerlo en marcha.
func _usar(u: Reglas.Ficha, v: Dictionary) -> void:
	est.usar(u, v)
	if fase == "jugador":
		_guardar()
	esc.limpiar_marcas()
	var r: Regimiento = regs[u.id]
	await r.encarar(Escenario.centro(v.de[0]))
	r.pose("festejo" if v.clase == "tropilla" else "pelea")
	son.tocar({"pasto": "fuego", "puente": "hacha", "tropilla": "multitud"}.get(v.clase, "barricada"))
	await _espera(.9)
	if not is_instance_valid(r):
		return
	r.pose("quieto")
	r.girar(u.mira)
	vivos.empieza(est.vivos.find(v), v)
	for c: Vector2i in v.va:
		esc.marcar(c, "viene")
	ui.anotar("%s: %s. Pasa al empezar %s." % [_mayus(_nombre(u)), {"pasto": "prende el pasto", "tropilla": "suelta la tropilla", "piedras": "afloja las piedras", "puente": "corta el puente"}[v.clase], "tu próximo turno" if u.bando == 0 else "el próximo turno de ellos"])
	ui.avisar("¡Salí de las casillas fucsias!" if u.bando == 1 else "En tu próximo turno", 1.8)
	_refrescar(u)
	await _espera(.6 if u.bando == 0 else 1.0)


## Las habilidades del general que se pueden usar ahora.
func _mostrar_ordenes() -> void:
	var trabas := {}
	for k in Habilidades.ordenes(est.habilidades):
		trabas[k] = est.traba_orden(k, elegida)
	ui.mostrar_ordenes(trabas, est.dadas, est.orden)


func _ordenar(cual: String) -> void:
	if fase != "jugador" or ocupado or ui.hay_cartel():
		return
	var traba := est.traba_orden(cual, elegida)
	if traba:
		ui.avisar(traba, 1.6)
		return
	var h: Dictionary = Habilidades.TODAS[cual]
	var quienes := est.ordenar(cual, elegida)
	_guardar()
	deshacer.clear()  # si no, se podría acercar al general, dar la orden y volver
	ui.avisar(h.grito, 1.8)
	ui.anotar("Tu general da una orden: %s." % h.nombre)
	if cual == "ataque":
		son.tocar("alarma", 0.0)
	for f in quienes:
		_texto(regs[f.id].position, {"arenga": "Moral ↑", "ataque": "+2", "otra": "¡De nuevo!"}[cual], Color("9be86a"))
	_refrescar_todas()
	_marcar()
	var g: Regimiento = regs[est.general(0).id]
	g.pose("festejo")
	await _espera(1.2)
	if is_instance_valid(g) and g._anim == "festejo" and fase != "fin":
		g.pose("quieto")


func _mostrar_ronda() -> void:
	var tope: int = Reglas.LIMITE if Reglas.LIMITE else est.aguante
	ui.ronda.text = "Ronda %d" % _ronda() + (" de %d" % tope if tope else "")


func _elegir(f: Reglas.Ficha) -> void:
	elegida = f
	_uniendo = false
	_marcar()


## Pinta casillas y paneles según lo elegido y lo que está bajo el mouse.
func _marcar() -> void:
	esc.limpiar_marcas()
	alcanza = {}
	for id: int in etqs:
		etqs[id].elegida = elegida != null and elegida.id == id
		etqs[id].peligro = false
		etqs[id].queue_redraw()
	for t in ui.tarjetas.get_children():
		t.elegida = elegida != null and t.name == "T%d" % elegida.id
		t.queue_redraw()
	var sobre := est.en(_apuntada)
	_explicar_casilla()
	ui.mostrar_ataque(null, null, {}, "", false)
	ui.b_girar.disabled = elegida == null or elegida.ataco
	ui.b_deshacer.disabled = deshacer.is_empty()
	_mostrar_ordenes()
	var vista := elegida if elegida else sobre
	ui.mostrar_ficha(vista, fase == "jugador", _bonos(vista, vista.pos, vista.movidos) if vista else [])
	_ver_formas()
	if elegida and fase == "jugador":
		alcanza = est.alcanzables(elegida)
	var usable := _usable()
	ui.mostrar_usar(Reglas.VIVOS[usable.clase].hacer if usable else "", "Gasta el ataque de esta unidad. Pasa al empezar tu próximo turno, y le pega a cualquiera que esté ahí.")
	if fase == "menu" or fase == "fin":
		return
	for v in est.vivos:
		if v.estado == "viene":
			for c: Vector2i in v.va:
				esc.marcar(c, "viene")
		elif v.estado == "listo":
			for c: Vector2i in v.de:
				esc.marcar(c, "vivo")
			if _apuntada in v.de:
				for c: Vector2i in v.va:
					if not c in v.de:
						esc.marcar(c, "amenaza")
	if ocupado:
		return
	if fase == "ubicar":
		for y in Reglas.ALTO:
			for x in Reglas.ANCHO:
				if _se_ubica(Vector2i(x, y), elegida):
					esc.marcar(Vector2i(x, y), "ubicar")
		if elegida:
			esc.marcar(elegida.pos, "elegida")
		return
	if fase != "jugador":
		return
	if elegida:
		# El alcance se ve desde donde está o, si se apunta a una casilla verde, desde ahí
		var desde := _apuntada if alcanza.has(_apuntada) else elegida.pos
		var tiro := est.alcance_de_tiro(elegida, desde, alcanza[desde][0])
		for c: Vector2i in tiro:
			esc.marcar(c, "tiro")
		for c: Vector2i in alcanza:
			esc.marcar(c, "mover_tiro" if tiro.has(c) else "mover")
		esc.marcar(elegida.pos, "elegida")
		for e in est.fichas:
			if e.bando == 1 and not est.mejor_ataque(elegida, e, alcanza).is_empty():
				esc.marcar(e.pos, "atacar")
		for c in _rompibles(elegida):
			esc.marcar(c, "romper")
		if usable:
			for c: Vector2i in usable.de:
				esc.marcar(c, "vivo")
		for x in est.vivos:
			if x.estado == "viene":
				for c: Vector2i in x.va:
					esc.marcar(c, "viene")
		if _uniendo:
			for o in est.puede_unir(elegida):
				esc.marcar(o.pos, "ubicar")
		if sobre and sobre.bando == 1:
			var op := est.mejor_ataque(elegida, sobre, alcanza)
			if not op.is_empty():
				esc.marcar(op.desde, "elegida")
				ui.mostrar_ataque(elegida, sobre, est.prevision(elegida, sobre, op.modo == "choque", op.desde), op.modo, op.desde != elegida.pos)
			ui.mostrar_ficha(sobre, true, _bonos(sobre, sobre.pos, sobre.movidos))
			ui.mostrar_formas({}, "")  # el panel muestra al rival: los botones son de la elegida
		elif desde != elegida.pos:
			var quienes: Array[String] = []
			for e in est.peligros(elegida, desde):
				etqs[e.id].peligro = true
				quienes.append(Interfaz.NOMBRES[e.tipo])
			ui.mostrar_ficha(elegida, true, _bonos(elegida, desde, alcanza[desde][0]), ", ".join(quienes))
	elif sobre and sobre.bando == 1:
		# Hasta dónde puede pegar ese enemigo en su próximo turno
		for c: Vector2i in _amenaza(sobre):
			esc.marcar(c, "amenaza")


## Barricadas y casas vacías que la unidad puede romper en este turno.
func _rompibles(f: Reglas.Ficha) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	if Reglas.DEFIENDE == 0 or not f.tipo in ["I", "A"]:
		return r
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			if Reglas.terreno(c) in ["X", "H", "T"] and not alcanza.has(c) and est.mejor_romper(f, c, alcanza).x >= 0:
				r.append(c)
	return r


## Dice qué es la casilla que se está apuntando.
func _explicar_casilla() -> void:
	if not fase in ["ubicar", "jugador"]:
		return
	var t := "Clic en una unidad y en una casilla celeste" if fase == "ubicar" else ""
	if Reglas.adentro(_apuntada):
		t = {
			"H": "Casa: a cubierto, sin costado ni espalda", "T": "Iglesia: a cubierto, ve todo y tira más lejos",
			"X": "Barricada: la rompe un cañón o la infantería", "E": "Entrada: si la pisa el atacante, cae la ciudad", "S": "Escombros: cubren como el bosque",
			"W": "Agua: no se cruza, pero no tapa los disparos", "V": "Vado: frena y ahí se defiende peor", "U": "Puente: se cruza sin frenar",
			"P": "Pirca: frena y cubre de los disparos",
		}.get(Reglas.terreno(_apuntada), t)
		for v in est.vivos:
			if v.estado == "listo" and _apuntada in v.de:
				t = {"pasto": "Pasto seco: si se prende, el fuego corre con el viento", "tropilla": "Tropilla: se la puede espantar contra una línea",
					"piedras": "Piedras flojas: se pueden hacer rodar", "puente": "Puente: se lo puede cortar"}[v.clase]
		if est.viene(_apuntada):
			t = {"pasto": "Acá llega el fuego", "tropilla": "Por acá pasa la tropilla", "piedras": "Acá caen las piedras", "puente": "Este puente se cae"}[est.viene(_apuntada).clase]
	ui.explicar(t)


## Bonificadores que tendría la unidad parada en c, para el panel.
func _bonos(f: Reglas.Ficha, c: Vector2i, movidos: int) -> Array:
	var r := []
	var antes := f.pos
	f.pos = c
	if f.moral != 1:
		r.append(["moral", Reglas.B_MORAL[f.moral]])
	if est.general_cerca(f):
		r.append(["general cerca", Reglas.B_GENERAL])
	f.pos = antes
	match Reglas.terreno(c):
		"L": r.append(["loma", Reglas.B_LOMA])
		"B":
			if Reglas.a_caballo(f):
				r.append(["en bosque", Reglas.B_BOSQUE_CABALLERIA])
			r.append(["contra disparos", Reglas.B_BOSQUE_TIRO])
		"S":
			if Reglas.a_caballo(f):
				r.append(["en escombros", Reglas.B_BOSQUE_CABALLERIA])
			r.append(["contra disparos", Reglas.B_BOSQUE_TIRO])
		"H", "T": r.append(["contra disparos", Reglas.B_CASA_TIRO])
		"P": r.append(["contra disparos", Reglas.B_PIRCA_TIRO])
		"V": r.append(["en el vado", Reglas.B_VADO])
	if f.bando == Reglas.DEFIENDE and Reglas.en_ciudad(c):
		r.append(["defiende la ciudad", Reglas.PLUS])
	if f.forma and not Reglas.terreno(c) in Reglas.SIN_FORMAR:
		match f.forma:
			"linea": r.append(["en línea, al tirar", Reglas.B_LINEA])
			"columna": r.append(["en columna, al cargar", Reglas.B_COLUMNA])
			"cuadro": r.append(["en cuadro, contra caballería", Reglas.B_CUADRO])
		if f.forma != "linea":
			r.append(["apiñados, contra disparos", Reglas.B_APINADOS])
	if movidos == 0:
		r.append(["mantiene posición", Reglas.B_FIRME])
	for k: String in f.dones:
		if Reglas.DONES.has(k):
			r.append([Reglas.DONES[k].to_lower() if f.bando == 0 else Reglas.DONES[k].replace("Te conoce, ", "te conoce "), Reglas.B_DON])
	if f.bando == 0 and est.orden == "ataque":
		r.append(["al atacar", Reglas.B_ORDEN])
	return r


func _amenaza(f: Reglas.Ficha) -> Dictionary:
	var r := _amenaza_asi(f, 0)
	if f.forma:
		# También puede dejar la formación, que le gasta un movimiento
		var forma := f.forma
		f.forma = ""
		r.merge(_amenaza_asi(f, 1))
		f.forma = forma
	return r


func _amenaza_asi(f: Reglas.Ficha, gastados: int) -> Dictionary:
	var r := {}
	var a := _alcance_nuevo(f, gastados)
	for c: Vector2i in a:
		if a[c][0] >= f.pasos or (f.tipo == "A" and a[c][0] > 0):
			continue
		for y in Reglas.ALTO:
			for x in Reglas.ANCHO:
				var q := Vector2i(x, y)
				var d := Reglas.distancia(c, q)
				if Reglas.MAPA[y][x] in ["R", "X", "W"] or d == 0:
					continue
				var pegado := Reglas.pegadas(c, q)
				if (pegado and f.tipo != "A" and f.forma != "cuadro") or (not pegado and d <= (Reglas.alcance_de(f, c) if f.tiro else 0) and Reglas.ve(c, q)):
					r[q] = true
	return r


func _alcance_nuevo(f: Reglas.Ficha, gastados := 0) -> Dictionary:
	var antes := [f.movidos, f.frenada, f.ataco, f.cambios]
	f.movidos = gastados; f.frenada = false; f.ataco = false; f.cambios = gastados
	var a := est.alcanzables(f)
	f.movidos = antes[0]; f.frenada = antes[1]; f.ataco = antes[2]; f.cambios = antes[3]
	return a


func _clic(c: Vector2i) -> void:
	if guia and fase in ["ubicar", "jugador"] and not guia.deja_clic(c):
		return
	var f := est.en(c)
	if fase == "ubicar":
		if elegida and _se_ubica(c, elegida):
			if f and f.bando == 0 and f != elegida and not _se_ubica(elegida.pos, f):
				ui.avisar("Esa unidad no puede subir a la azotea", 1.6)
				return
			if f and f != elegida:
				f.pos = elegida.pos
				regs[f.id].position = Escenario.centro(f.pos)
				regs[f.id].apoyar()
			if f != elegida:
				elegida.pos = c
				regs[elegida.id].position = Escenario.centro(c)
				regs[elegida.id].apoyar()
			_elegir(null)
			_guardar()
		elif f and f.bando == 0:
			_elegir(f)
		return
	if fase != "jugador":
		return
	if _uniendo and f and f in est.puede_unir(elegida):
		_unir(elegida, f)
	elif f and f.bando == 0:
		_elegir(null if f == elegida else f)
	elif elegida and f:
		var op := est.mejor_ataque(elegida, f, alcanza)
		if op.is_empty():
			ui.avisar(_por_que_no(elegida, f), 1.6)
			return
		var a := elegida
		var p := partida
		ocupado = true
		if op.desde != a.pos and not await _mover(a, op.desde):
			return
		if _terminada():  # pisó una entrada
			return
		deshacer.clear()
		await _atacar(a, f, op.modo == "choque")
		if p != partida:
			return
		ocupado = false
		elegida = null
		if not _terminada():
			_marcar()
	elif elegida and not alcanza.has(c) and est.mejor_romper(elegida, c, alcanza).x >= 0 and Reglas.DEFIENDE != 0:
		var u := elegida
		var desde := est.mejor_romper(u, c, alcanza)
		var p := partida
		ocupado = true
		if desde != u.pos and not await _mover(u, desde):
			return
		if _terminada():
			return
		deshacer.clear()
		await _romper(u, c)
		if p != partida:
			return
		ocupado = false
		elegida = null
		if not _terminada():
			_marcar()
	elif elegida and not alcanza.has(c) and _usable() and c in _usable().de:
		_usar_elegida()
	elif elegida and alcanza.has(c):
		var u := elegida
		_recordar(u)
		ocupado = true
		if not await _mover(u, c):
			return
		var p := partida
		await regs[u.id].girar(u.mira)
		if p != partida:
			return
		ocupado = false
		_refrescar(u)
		if not _terminada():
			_marcar()
	else:
		_elegir(null)


## Marcha con ruido de pasos o de cascos.
func _marchar(u: Reglas.Ficha, camino: Array[Vector2i], desde: Vector2i) -> void:
	var r: Regimiento = regs[u.id]
	if camino:
		son.tocar_rato("galope" if r.montados else "marcha", r.tarda_en(camino.size()) + .3, -7.0 if r.montados else 0.0)
	await r.marchar(camino, desde)


## Mueve y espera. Devuelve false si mientras tanto se empezó otra partida.
func _mover(u: Reglas.Ficha, c: Vector2i) -> bool:
	var p := partida
	var camino := Reglas.camino(alcanza, c)
	var desde := u.pos
	est.mover(u, alcanza, c)
	Rival.mirar_al_mas_cercano(est, u)
	_guardar()
	esc.limpiar_marcas()
	ui.mostrar_ataque(null, null, {}, "", false)
	await _marchar(u, camino, desde)
	if p != partida:
		return false
	if regs[u.id].formacion != u.forma:
		await regs[u.id].formar(u.forma)
	return p == partida


func _recordar(u: Reglas.Ficha) -> void:
	deshacer.append({ficha = u, pos = u.pos, mira = u.mira, movidos = u.movidos, frenada = u.frenada, forma = u.forma, cambios = u.cambios})


## Los botones de formación del panel, solo para la unidad propia elegida.
func _ver_formas() -> void:
	var l := {}
	if fase == "jugador" and not ocupado and elegida and elegida.tipo in ["I", "F"] and est.formas[0]:
		l[""] = est.puede_formar(elegida, "")
		for cual: String in est.formas[0]:
			if elegida.tipo in Reglas.FORMAS[cual].tipos:
				l[cual] = est.puede_formar(elegida, cual)
	ui.mostrar_formas(l, elegida.forma if elegida else "", _traba_unir())


## Por qué la elegida no se puede unir a otra, "" si puede, o "no" si no viene al caso.
func _traba_unir() -> String:
	if fase != "jugador" or ocupado or elegida == null or guia or elegida.tipo == "G":
		return "no"
	if not est.fichas.any(func(o): return o != elegida and o.bando == 0 and o.tipo == elegida.tipo):
		return "no"
	if est.puede_unir(elegida):
		return ""
	if elegida.ataco or elegida.movidos >= elegida.pasos:
		return "Ya no le quedan acciones"
	return "Hace falta una unidad igual al lado, que no haya atacado, y sumar %d hombres o menos" % Reglas.maximo(elegida.tipo)


func _unir_elegida() -> void:
	if ui.hay_cartel() or _traba_unir() != "":
		return
	var l := est.puede_unir(elegida)
	if l.size() == 1:
		_unir(elegida, l[0])
		return
	_uniendo = true
	ui.avisar("Elegí con cuál se une", 1.8)
	_marcar()


func _unir(u: Reglas.Ficha, otra: Reglas.Ficha) -> void:
	var p := partida
	var nombre := _nombre(u)
	est.unir(u, otra)
	_guardar()
	deshacer.clear()
	_uniendo = false
	ocupado = true
	esc.limpiar_marcas()
	_ver_formas()
	var r: Regimiento = regs[u.id]
	regs.erase(u.id)
	etqs[u.id].queue_free()
	etqs.erase(u.id)
	var t := ui.tarjetas.get_node("T%d" % u.id)
	ui.tarjetas.remove_child(t)
	t.queue_free()
	ui.tarjetas.get_node("T%d" % otra.id).inicial = otra.inicial
	ui.tarjetas.get_node("T%d" % otra.id).cat = otra.cat
	etqs[otra.id].inicial = otra.inicial
	etqs[otra.id].cat = otra.cat
	ui.anotar("%s se %s: ahora son %d." % [_mayus(nombre), "unen" if u.tipo in ["F", "A"] else "une", otra.hombres])
	await regs[otra.id].recibir(r, otra)
	if p != partida:
		return
	_detallar(regs[otra.id].figuras)
	ocupado = false
	elegida = null
	_refrescar_todas()
	_marcar()


func _formar_elegida(cual: String) -> void:
	if fase != "jugador" or ocupado or elegida == null or ui.hay_cartel() or not est.puede_formar(elegida, cual):
		return
	if guia and not guia.deja_formar():
		return
	var u := elegida
	var p := partida
	_recordar(u)
	est.formar(u, cual)
	_guardar()
	ocupado = true
	esc.limpiar_marcas()
	_ver_formas()
	await regs[u.id].formar(cual)
	if p != partida:
		return
	ocupado = false
	_refrescar(u)
	_marcar()


func _sin_usar() -> Array[Reglas.Ficha]:
	var r: Array[Reglas.Ficha] = []
	for f in est.fichas:
		if f.bando == 0 and f.movidos == 0 and not f.ataco and f.forma != "cuadro":
			r.append(f)
	return r


func _siguiente() -> void:
	var l := _sin_usar()
	if fase == "jugador" and not ocupado and l and (guia == null or guia.deja_elegir(null)):
		_elegir(l[(l.find(elegida) + 1) % l.size()])


func _tarjeta(id: int) -> void:
	if ocupado or not fase in ["jugador", "ubicar"]:
		return
	for f in est.fichas:
		if f.id == id and (guia == null or guia.deja_elegir(f)):
			_elegir(null if f == elegida else f)


func _por_que_no(a: Reglas.Ficha, b: Reglas.Ficha) -> String:
	var d := Reglas.distancia(a.pos, b.pos)
	var pegado := Reglas.pegadas(a.pos, b.pos)
	if a.ataco:
		return "Esa unidad ya atacó"
	if a.movidos >= a.pasos or (a.tipo == "A" and a.movidos > 0):
		return "Ya no le quedan acciones"
	if a.forma == "cuadro" and (a.tiro == 0 or pegado):
		return "En cuadro no puede cargar"
	if a.tipo == "A" and pegado:
		return "Los cañones no pueden cargar"
	if a.tiro == 0 or d > Reglas.alcance_de(a, a.pos):
		return "Está demasiado lejos"
	if not Reglas.ve(a.pos, b.pos):
		return "El terreno tapa la vista"
	return "Con un enemigo pegado no se puede disparar"


func _girar_elegida() -> void:
	if fase == "jugador" and not ocupado and elegida and not elegida.ataco:
		_mirar(elegida, (elegida.mira + 1) % 4)


func _mirar(f: Reglas.Ficha, mira: int) -> void:
	if guia and not guia.deja_girar():
		return
	f.mira = mira
	_guardar()
	regs[f.id].girar(mira)


func _deshacer() -> void:
	if fase != "jugador" or ocupado or deshacer.is_empty() or (guia and not guia.deja_boton(ui.b_deshacer)):
		return
	var d: Dictionary = deshacer.pop_back()
	var f: Reglas.Ficha = d.ficha
	f.pos = d.pos; f.mira = d.mira; f.movidos = d.movidos; f.frenada = d.frenada; f.forma = d.forma; f.cambios = d.cambios
	var r: Regimiento = regs[f.id]
	r.position = Escenario.centro(f.pos)
	r.rotation.y = Regimiento.angulo(f.mira)
	r.apoyar()
	if r.formacion != f.forma:
		r.formar(f.forma)
	_refrescar(f)
	_elegir(f)
	_guardar()


func _pedir_retirada() -> void:
	if fase == "jugador" and not ocupado and (guia == null or guia.deja_boton(ui.b_retirada)):
		ui.cartel("¿Ordenar la retirada?", "[center]%s salvás a los %d hombres que te quedan.[/center]" % ["Los realistas se quedan con la ciudad, pero" if Reglas.DEFIENDE == 0 else "Cuenta como derrota, pero", est.hombres_de(0)],
			[["Seguir peleando", func(): pass], ["Retirarse", _final.bind("retirada")]], 620)


func _terminar_turno() -> void:
	if fase != "jugador" or ocupado or ui.hay_cartel() or (guia and not guia.deja_boton(ui.b_fin)):
		return
	var l := _sin_usar()
	if opciones.avisar and l and not _confirmar_fin and (guia == null or guia.libre):
		# La primera vez se marcan; la segunda termina el turno igual
		_confirmar_fin = true
		ui.b_fin.text = "¿Terminar igual?"
		ui.avisar("Te queda una unidad sin usar" if l.size() == 1 else "Te quedan %d unidades sin usar" % l.size(), 2.2)
		for f in l:
			etqs[f.id].recordar = true
			etqs[f.id].queue_redraw()
			var t := ui.tarjetas.get_node("T%d" % f.id)
			t.recordar = true
			t.queue_redraw()
		return
	_turno_rival()


# --- Turno del rival ---

func _turno_rival() -> void:
	var p := partida
	fase = "rival"
	elegida = null
	ui.modo("rival")
	_guardar()  # si salís durante su turno, lo vuelve a jugar igual
	if (est.rival_perdido() and (guia == null or guia.libre)) or est.aguanto():
		ui.anotar(("%s no pudieron pasar y se retiran." if est.aguanto() else "%s abandonan el campo.") % _mayus(ellos))
		await _espera(.4)
		if p == partida:
			_final("gana")
		return
	var animadas := est.empezar_turno(1)
	if est.sucesos and not await _pasan_cosas():
		return
	_mostrar_ronda()
	for f in animadas:
		ui.anotar("El general realista levanta el ánimo de %s." % _nombre(f))
	_refrescar_todas()
	_marcar()
	ui.estado.text = "Turno rival"
	ui.explicar("")
	ui.avisar("Turno de %s" % ellos, 1.0)
	await _espera(.6)
	if p != partida:
		return
	var d := Rival.pensar(est, 1, nivel, pelea.get("estilo", "equilibrado"), azar)
	if guia:
		d.plan = Guia.PLAN
	var q := RandomNumberGenerator.new()
	q.seed = d.semilla
	for u in Rival.orden(est, 1, q):
		if not est.fichas.has(u):
			continue
		var j := Rival.decidir(est, u, d.plan, q, true)
		if j.antes != Rival.IGUAL:
			est.formar(u, j.antes)
			await _forma_rival(u)
			if p != partida:
				return
		var camino := Reglas.camino(j.alcanza, j.hasta)
		var desde := u.pos
		est.mover(u, j.alcanza, j.hasta)
		if camino:
			await _marchar(u, camino, desde)
			if p != partida or _terminada():
				return
		if j.despues != Rival.IGUAL:
			est.formar(u, j.despues)
		if regs[u.id].formacion != u.forma:
			await _forma_rival(u)
			if p != partida:
				return
		if j.blanco:
			esc.marcar(u.pos, "elegida")
			esc.marcar(j.blanco.pos, "atacar")
			await _espera(.55)
			if p != partida:
				return
			await _atacar(u, j.blanco, j.choque)
			if p != partida:
				return
			esc.limpiar_marcas()
			if _terminada():
				return
		elif j.usar >= 0:
			await _usar(u, est.vivos[j.usar])
			if p != partida:
				return
		elif j.romper.x >= 0:
			await _romper(u, j.romper)
			if p != partida:
				return
		else:
			Rival.mirar_al_mas_cercano(est, u)
			await regs[u.id].girar(u.mira)
			if p != partida:
				return
			if _terminada():
				return
	_turno_jugador()


func _forma_rival(u: Reglas.Ficha) -> void:
	if u.forma:
		ui.anotar("%s %s %s." % [_mayus(_nombre(u)), "forman" if u.tipo == "F" else "forma", Reglas.FORMAS[u.forma].dicho])
	await regs[u.id].formar(u.forma)


# --- Ataques ---

## Si la unidad tiene regimiento, también lo dice: puede haber dos iguales.
func _nombre(f: Reglas.Ficha) -> String:
	return _que_es(f) + (" (%s)" % f.nombre if f.nombre else "")


func _que_es(f: Reglas.Ficha) -> String:
	if f.bando == 0:
		return {"I": "tu infantería", "F": "tus fusileros", "C": "tu caballería", "A": "tus cañones", "G": "tu general"}[f.tipo]
	if Figuras.bandidos:
		return "los " + Reglas.BANDIDOS[f.tipo]
	return {"I": "la infantería realista", "F": "los fusileros realistas", "C": "la caballería realista", "A": "los cañones realistas", "G": "el general realista"}[f.tipo]


func _atacar(a: Reglas.Ficha, b: Reglas.Ficha, choque: bool) -> void:
	var ra: Regimiento = regs[a.id]
	var rb: Regimiento = regs[b.id]
	var de := Escenario.centro(a.pos)
	var hacia := Escenario.centro(b.pos)
	var donde := b.pos
	var moral := {}
	for f in est.fichas:
		moral[f] = f.moral
	esc.limpiar_marcas()
	ui.mostrar_ataque(null, null, {}, "", false)
	var r := est.atacar(a, b, choque, azar)
	cuentas[a.id].hizo += r.caidos
	cuentas[b.id].sufrio += r.caidos
	cuentas[b.id].hizo += r.respuesta
	cuentas[a.id].sufrio += r.respuesta
	cuentas[a.id].huyeron += int(r.huye)
	cuentas[b.id].huyeron += int(r.atacante_huye)
	if fase == "jugador":
		_guardar()
	if choque or a.tipo == "A":
		_acompañar(de.lerp(hacia, .55 if choque else .3), .66)
	await ra.encarar(hacia)
	if choque:
		ra.pose("carga")
		# Frenan con las bayonetas entre los de enfrente, sin meterse unos adentro de los otros
		ra.ir(de.lerp(hacia, .2 if b.forma == "cuadro" else .27), .5)
		if r.respuesta:
			await rb.encarar(de, .2)
		await _espera(.56 if not r.respuesta else .36)
		if Reglas.a_caballo(a) and b.forma == "cuadro":
			ra.pose("encabrita", .25)
		else:
			ra.emparejar(rb, r.respuesta > 0)
			ra.pose("pelea")
		if r.respuesta:
			rb.pose("pelea")
		son.tocar("choque")
		fx.nube(de.lerp(hacia, .6), 12, fx.polvo, .4, 2.2, Vector3(0, .5, 0), 80, .4)
		fx.chispas(de.lerp(hacia, .62) + Vector3(0, .35, 0))
		await _espera(.8)
	else:
		ra.pose("apunta")
		await _espera(.75)
		ra.disparar()
		son.tocar("canon" if a.tipo == "A" else "fusiles")
		var dir := (hacia - de).normalized()
		var alto := Vector3(0, .42, 0)
		if a.tipo == "A":
			fx.canon(de + dir * .6 + alto, dir)
			fx.bala(de + dir * .5 + alto, hacia + Vector3(azar_vista(), .06, azar_vista()))
			_acompañar(de.lerp(hacia, .85), .66)
		elif ra.formacion == "linea":
			await _descarga()
		await _espera(.3 if a.tipo == "A" else .45)  # los del cañonazo caen cuando pega la bala
	if r.rompio:
		ui.anotar("La casa se viene abajo.")
		_derrumbe(donde, r.rompio)
	rb.quedan(b.hombres, campo, "choque" if choque else ("canon" if a.tipo == "A" else "tiro"))
	_numero(rb.position, r.caidos)
	_refrescar(b)
	var linea := "%s %s a %s: caen %d." % [_mayus(_nombre(a)), _verbo(a, choque), _nombre(b), r.caidos]
	linea = linea.replace(" a el ", " al ")
	if r.lado == "espalda":
		linea = linea.replace(": caen", " por la espalda: caen")
	elif r.lado == "costado":
		linea = linea.replace(": caen", " de costado: caen")
	if r.huye:
		linea += " ¡Huye!" if b.tipo in ["I", "C", "G"] and not (b.bando == 1 and Figuras.bandidos) else " ¡Huyen!"
	if r.respuesta:
		linea += " Al contestar, caen %d." % r.respuesta
	ui.anotar(linea)
	if r.respuesta:
		if choque:
			await _espera(.5)
		else:
			await _espera(.6)
			rb.pose("apunta")
			await rb.encarar(de)
			await _espera(.55)
			rb.disparar()
			son.tocar("fusiles")
			if rb.formacion == "linea":
				await _descarga()
			await _espera(.45)
		ra.quedan(a.hombres, campo, "choque" if choque else "tiro")
		_numero(ra.position, r.respuesta)
		_refrescar(a)
	if choque:
		await _espera(.75 if r.respuesta else 1.0)
	elif not r.respuesta:
		await _espera(.4)
	if r.atacante_huye:
		ui.anotar(("%s se desbanda." if a.tipo in ["I", "C", "G"] and not (a.bando == 1 and Figuras.bandidos) else "%s se desbandan.") % _mayus(_nombre(a)))
		_sacar(a)
	if r.huye:
		_sacar(b)
	elif choque:
		rb.pose("quieto")
	if r.ocupa or (choque and not r.atacante_huye):
		ra.pose("marcha")
		await ra.ir(hacia if r.ocupa else de, .65)
		ra.pose("quieto")
	# El que hace huir a otro festeja un momento
	var gano: Regimiento = null if r.huye == r.atacante_huye else (ra if r.huye else rb)
	if gano:
		gano.pose("festejo")
		await _espera(1.2)
		gano.pose("quieto")
	if not r.huye and r.respuesta:
		if not choque:
			await _espera(.35)
		rb.girar(b.mira)
	if not r.atacante_huye:
		ra.girar(a.mira)
	if (r.huye and b.tipo == "G") or (r.atacante_huye and a.tipo == "G"):
		var caido := b if r.huye and b.tipo == "G" else a
		ui.avisar("El general realista huye herido" if caido.bando == 1 else "Tu general huye herido", 2.2)
	for f in est.fichas:
		if moral.has(f) and f.moral != moral[f]:
			_texto(regs[f.id].position - Vector3(0, .55, 0), "Moral ↑" if f.moral > moral[f] else "Moral ↓", Color("9be86a") if f.moral > moral[f] else Color("ff8a6d"))
	_refrescar_todas()
	# Cierran filas los que quedaron formados
	for f: Reglas.Ficha in [a, b]:
		if est.fichas.has(f) and (f.forma or regs[f.id].formacion):
			regs[f.id].formar(f.forma)
	_toma = {}
	await _espera(.35)


## La línea tira de una punta a la otra: el ruido la acompaña hasta el final.
func _descarga() -> void:
	await _espera(Regimiento.TIRA_LINEA / 2)
	son.tocar("fusiles")
	await _espera(Regimiento.TIRA_LINEA / 2)


## Gasta el ataque de una unidad en voltear una barricada o una casa vacía.
func _romper(a: Reglas.Ficha, c: Vector2i) -> void:
	var ra: Regimiento = regs[a.id]
	var de := Escenario.centro(a.pos)
	var hacia := Escenario.centro(c)
	var que := "la barricada" if Reglas.terreno(c) == "X" else ("la iglesia" if Reglas.terreno(c) == "T" else "la casa")
	esc.limpiar_marcas()
	if a.tipo == "A":
		_acompañar(de.lerp(hacia, .5), .7)
	await ra.encarar(hacia)
	if a.tipo == "A":
		ra.pose("apunta")
		await _espera(.6)
		ra.disparar()
		son.tocar("canon")
		var dir := (hacia - de).normalized()
		fx.canon(de + dir * .6 + Vector3(0, .42, 0), dir)
		fx.bala(de + dir * .5 + Vector3(0, .42, 0), hacia + Vector3(0, .2, 0), .3)
		await _espera(.35)
	else:
		ra.pose("pelea")
		son.tocar("hacha")
		await _espera(1.0)
	var r := est.romper(a, c)
	if fase == "jugador":
		_guardar()
	_derrumbe(c, r)
	ui.anotar("%s %s %s." % [_mayus(_nombre(a)), ("desarman" if a.tipo == "F" else "desarma") if a.tipo != "A" else ("voltean" if r else "agujerean"), que])
	await _espera(.6)
	_toma = {}
	ra.pose("quieto")
	ra.girar(a.mira)
	_refrescar(a)


## Polvo donde pegó y, si se vino abajo, los escombros. El que estaba arriba queda en el suelo.
func _derrumbe(c: Vector2i, que: String) -> void:
	var p := Escenario.centro(c)
	fx.nube(p + Vector3(0, .25, 0), 30 if que else 12, Color("c2ad8a"), .6, 3.5 if que else 2.0, Vector3(0, .9, 0), 80, .65)
	fx.terrones(p + Vector3(0, .3, 0), 40 if que else 14, 2.2, Color("cbb488"))
	if que == "":
		return
	son.tocar("barricada" if que == "barricada" else "derrumbe")
	esc.edificar(c)
	var f := est.en(c)
	if f and regs.has(f.id):
		regs[f.id].position = Escenario.centro(c)
		regs[f.id].apoyar()


func _verbo(a: Reglas.Ficha, choque: bool) -> String:
	if choque:
		return "cargan" if a.tipo == "F" or (a.bando == 1 and Figuras.bandidos) else "carga"
	return "disparan"


func _mayus(t: String) -> String:
	return t[0].to_upper() + t.substr(1)


func _sacar(f: Reglas.Ficha) -> void:
	if f.bando == 0:
		_ultimo = regs[f.id].position
	regs[f.id].huir(campo)
	regs.erase(f.id)
	etqs[f.id].queue_free()
	etqs.erase(f.id)
	if ui.tarjetas.has_node("T%d" % f.id):
		var t := ui.tarjetas.get_node("T%d" % f.id)
		ui.tarjetas.remove_child(t)
		t.queue_free()


## Para que las balas no peguen todas en el mismo punto. No usa el azar de la partida.
func azar_vista() -> float:
	return randf_range(-.22, .22)


## De lejos alcanza con el modelo simple; al acercar la cámara se pone el completo, también en los caídos.
func _detallar(cuerpos: Array) -> void:
	for m: MeshInstance3D in cuerpos:
		Cuerpos.detallar(m, _de_cerca)


## Con la cámara cerca, solo llevan el modelo completo los que están cerca de ella; el resto, que apenas se distingue, el simple.
func _ajustar_detalle() -> void:
	var cerca: bool = _vista.get("distancia", distancia) < 9.5  # la que se ve: también la acerca la cámara que acompaña
	if cerca == _de_cerca and (not cerca or Engine.get_process_frames() % 12):
		return
	_de_cerca = cerca
	for m: MeshInstance3D in get_tree().get_nodes_in_group("cuerpos"):
		var fino: bool = m.get_meta("fino", true)
		# El margen evita que uno que está en el borde cambie a cada rato
		var va := cerca and cam.global_position.distance_to(m.global_position) < (10.2 if fino else 9.5)
		if va != fino:
			Cuerpos.detallar(m, va)


func _numero(p: Vector3, n: int) -> void:
	_texto(p, "-%d" % n, Color("ffd0b8"))


func _texto(p: Vector3, t: String, c: Color) -> void:
	ui.flotar(cam.unproject_position(p + Vector3(0, .7, 0)), t, c)


# --- Final ---

func _terminada() -> bool:
	var g := est.ganador()
	if g < 0:
		return false
	_final("gana" if g == 0 else "pierde")
	return true


func _final(como: String) -> void:
	fase = "fin"
	_guardar("final", como)
	elegida = null
	ui.modo("nada")
	_marcar()
	# Los que perdieron se van y los que ganaron festejan
	for f in est.fichas:
		if not regs.has(f.id):
			continue
		if (f.bando == 0) == (como == "gana"):
			regs[f.id].pose("festejo")
		else:
			_sacar(f)
	var p := partida
	_cierre = Cierre.new()
	add_child(_cierre)
	_cierre.armar(self, como, "%s · %d %s" % [ui.titulo.text, _ronda(), "ronda" if _ronda() == 1 else "rondas"], _ultimo)
	ui.raiz.visible = false
	await _cierre.termino
	_cierre.queue_free()
	_cierre = null
	ui.raiz.visible = true
	if p != partida:
		return
	# Las que se unieron en la batalla vuelven a ser las de antes, cada una con sus bajas
	for id: int in cuentas:
		cuentas[id].sufrio = cuentas[id].inicial - est.quedan_de(_fichas[id])[0]
	var filas := []
	var mejor := 0
	for c: Dictionary in cuentas.values():
		if c.bando == 0:
			mejor = maxi(mejor, c.hizo + 5 * c.huyeron)
	for id: int in cuentas:
		var c: Dictionary = cuentas[id]
		if c.bando == 0:
			var vive: bool = est.quedan_de(_fichas[id])[1]
			var puntos: int = c.hizo + 5 * c.huyeron
			filas.append([c.tipo, 0, c.inicial - c.sufrio if vive else 0, c.inicial, c.hizo, c.sufrio, c.huyeron, puntos == mejor and mejor > 0,
				pelea.propias[id].get("nombre", "") if escaramuza else ""])
			if puntos == mejor:
				mejor = -1
	if guia:
		_final_guia(como)
		return
	if pelea.has("desafio"):
		_final_desafio(como)
		return
	if escaramuza:
		ui.con("victoria" if como == "gana" else "derrota", 140).cartel("La ciudad resistió" if Reglas.DEFIENDE == 1 and como == "retirada" else FINALES_ESCARAMUZA[como], ui.cuerpo_resumen("[center][b]%d[/b] rondas · Te quedan en pie [b]%d[/b] de %d hombres · A %s, [b]%d[/b] de %d[/center]" % [
			_ronda(), est.hombres_de(0), est.iniciales_de(0), ellos, est.hombres_de(1), est.iniciales_de(1)], filas),
			[["Jugar de nuevo", _otra_vez], ["Cambiar los ejércitos", _ir_a.bind(PERSONALIZADA)], ["Menú principal", _al_menu]] if suelta else [["Seguir", _cerrar_escaramuza.bind(como)]])
		return
	var botones := [["Jugar de nuevo", _nueva], ["Menú principal", _al_menu]]
	if pelea.has("prologo"):
		botones = [["Seguir la historia", _a_la_campania.bind(como)], ["Jugar de nuevo", _nueva]]
	ui.con("victoria" if como == "gana" else "derrota", 140).cartel(Historia.FINALES[como][0], ui.cuerpo_resumen("[center]%s\n\n[b]%d[/b] rondas · Te quedan [b]%d[/b] de 164 hombres · A los realistas les quedan [b]%d[/b][/center]" % [Historia.FINALES[como][1], _ronda(), est.hombres_de(0), est.hombres_de(1)], filas),
		botones)


func _final_guia(como: String) -> void:
	var t := "Moviste, disparaste, cargaste y usaste a tu general: con eso ya podés dar cualquier batalla." if como == "gana" else "Esta no salió, pero acá no se pierde nada. Probá de nuevo: conviene tirar primero y cargar con varias al mismo enemigo."
	ui.con("victoria" if como == "gana" else "derrota", 170).cartel("Ya sabés pelear" if como == "gana" else FINALES_ESCARAMUZA[como], "[center]%s\n\n%d rondas · Te quedan [b]%d[/b] de %d hombres[/center]" % [t, _ronda(), est.hombres_de(0), est.iniciales_de(0)],
		[["Cómo es la campaña", Paginas.mostrar.bind(ui, _final_guia.bind(como))], ["Jugar de nuevo", _otra_vez], ["Menú principal", _al_menu]], 760, true)


## Las estrellas de esta vez y lo que pasó de verdad aquel día.
func _final_desafio(como: String) -> void:
	var id: String = pelea.desafio
	var caidas := 0
	for c: Dictionary in cuentas.values():
		if c.bando == 0:
			caidas += c.sufrio
	var nuevas := Desafios.estrellas(id, como == "gana", est, _ronda(), caidas)
	Desafios.anotar(id, nuevas)
	var d: Dictionary = Desafios.TODOS[id]
	var gano := como == "gana"
	ui.con("victoria" if gano else "derrota", 130).cartel("%s: %s" % [d.nombre, "victoria" if gano else "esta vez no"], "[center]%d %s · Perdiste [b]%d[/b] de %d hombres\n%s[/center]\n\n%s  %s" % [
		_ronda(), "ronda" if _ronda() == 1 else "rondas", caidas, est.iniciales_de(0), Desafios.lista(id, nuevas), Interfaz._pintar("Lo que pasó de verdad.", Interfaz.DORADO), d.historia],
		[["Jugar de nuevo", _otra_vez], ["Otros desafíos", _a_los_desafios], ["Menú principal", _al_menu]], 980)


func _a_los_desafios() -> void:
	Desafios.al_abrir = pelea.desafio
	_al_menu()


## Vuelve a cargar la escena, porque en una ciudad pueden haber quedado casas y barricadas rotas.
func _otra_vez() -> void:
	_ir_a("res://escenas/batalla.tscn")


## Le pasa a la campaña cómo quedó cada ficha propia y vuelve al mapa.
func _cerrar_escaramuza(como: String) -> void:
	var filas := []
	for id: int in pelea.propias.size():  # las propias se ponen primero, así que el id es su lugar en la lista
		var c: Dictionary = cuentas[id]
		var queda: int = c.inicial - c.sufrio
		var vive: bool = est.quedan_de(_fichas[id])[1]
		filas.append({pie = queda if vive else 0, huidos = 0 if vive else queda, caidos = c.sufrio, hizo = c.hizo, huyeron = c.huyeron})
	# Con cuántos siguen los realistas: los que quedaron en pie, los que huyeron y una parte de los heridos
	var quedan := 0.0
	for c: Dictionary in cuentas.values():
		if c.bando == 1:
			quedan += c.inicial - c.sufrio + c.sufrio * (.25 if como == "gana" else .5)
	Campania.cerrar_pelea(como, filas, como == "gana" and est.aguanto() and not est.rival_perdido() and est.cantidad(1) > 0, int(quedan))
	_ir_a(MAPA)


# --- Pantalla, cámara y teclas ---

func _espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _refrescar(f: Reglas.Ficha) -> void:
	if not etqs.has(f.id):
		return
	var e: Interfaz.Etiqueta = etqs[f.id]
	e.hombres = f.hombres
	e.moral = f.moral
	e.usada = fase == "jugador" and f.bando == 0 and (f.ataco or f.movidos >= f.pasos)
	e.recordar = false
	e.queue_redraw()
	ui.mostrar_sin_usar(_sin_usar().size())
	if f.bando == 0 and ui.tarjetas.has_node("T%d" % f.id):
		var t := ui.tarjetas.get_node("T%d" % f.id)
		t.hombres = f.hombres
		t.usada = e.usada
		t.recordar = false
		t.queue_redraw()


func _refrescar_todas() -> void:
	for f in est.fichas:
		_refrescar(f)
	ui.mostrar_fuerzas(est)


## Arma de a poco los cuadros de las animaciones mientras se mira el menú.
func _armar_cuadros() -> void:
	var t := Time.get_ticks_msec()
	while _por_armar and Time.get_ticks_msec() - t < 8:
		_por_armar.pop_front().call()


func _ritmo() -> float:
	if fase != "rival":
		return 1.0
	if salteando:
		return 40.0
	return 3.0 if opciones.rapido or Input.is_key_pressed(KEY_SPACE) else 1.0


## La cámara acompaña cargas y cañonazos si está la opción puesta y el turno no va acelerado.
func _acompaña() -> bool:
	return opciones.seguir and _ritmo() == 1.0


func _acompañar(foco: Vector3, cerca: float) -> void:
	if not _acompaña() or _toma.get("suelta", false):
		return
	_toma = {foco = foco, cerca = cerca}
	if _k_toma < .02:
		_foco = foco
		_cerca = cerca


## El jugador movió la cámara: se la deja donde está y ese ataque ya no se acompaña.
func _soltar_toma() -> void:
	if _k_toma > 0:
		pivote = _vista.pivote
		distancia = _vista.distancia
		_k_toma = 0.0
	if _toma:
		_toma = {suelta = true}


## Pone la cámara en su lugar sin esperar a que llegue (al empezar, y para las fotos).
func asentar_camara() -> void:
	_vista = {pivote = pivote, distancia = distancia, giro = giro, inclinar = inclinar}
	_k_toma = 0.0


## Arranca y frena de a poco. t: segundos de verdad, aunque el turno vaya acelerado.
func _mover_camara(t: float) -> void:
	if _vista.is_empty():
		asentar_camara()
	var sigue: bool = _toma.has("foco") and _acompaña()
	_k_toma = move_toward(_k_toma, float(sigue), t / (.7 if sigue else 1.0))
	if sigue:
		_foco = _foco.lerp(_toma.foco, 1 - exp(-t * 6))
		_cerca = lerpf(_cerca, _toma.cerca, 1 - exp(-t * 6))
	var k := smoothstep(0, 1, _k_toma)
	var meta := pivote.lerp(Vector3(_foco.x, pivote.y, _foco.z), k * .8)
	_vista.pivote = (_vista.pivote as Vector3).lerp(meta, 1 - exp(-t * 14))
	_vista.distancia = lerpf(_vista.distancia, lerpf(distancia, maxf(minf(distancia, 6.5), distancia * _cerca), k), 1 - exp(-t * 9))
	_vista.giro = lerpf(_vista.giro, giro, 1 - exp(-t * 18))
	_vista.inclinar = lerpf(_vista.inclinar, inclinar, 1 - exp(-t * 18))
	var lejos: float = _vista.distancia
	var en: Vector3 = _vista.pivote
	var inclina := deg_to_rad(clampf(lerpf(26, 43, clampf((lejos - 6) / 9, 0, 1)) + _vista.inclinar, 12, 72))
	cam.position = en + Vector3(0, sin(inclina), cos(inclina)).rotated(Vector3.UP, _vista.giro) * lejos
	cam.position.y = maxf(cam.position.y, Escenario.altura(cam.position.x, cam.position.z) + .6)
	cam.look_at(en)
	if _temblor > 0:  # el golpe de la bala, apenas
		_temblor = maxf(0, _temblor - t / .4)
		var f := _temblor * _temblor * .035
		var s := Time.get_ticks_msec() * .001
		cam.position += cam.basis.x * sin(s * 71) * f + cam.basis.y * sin(s * 93) * f


func _process(delta: float) -> void:
	_armar_cuadros()
	var t := minf(delta / maxf(Engine.time_scale, .01), .25)
	Engine.time_scale = velocidad * _ritmo()
	huellas.seguir(regs, delta)
	var v := Vector3.ZERO
	if not ui.hay_cartel():
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.z -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.z += 1
	if v != Vector3.ZERO:
		_soltar_toma()
	_paseo = _paseo.lerp(v * 7, 1 - exp(-t * 9))
	if _paseo.length() > .01:
		pivote += _paseo.rotated(Vector3.UP, giro) * t
		pivote = pivote.clamp(Vector3(-Reglas.ANCHO / 2.0, 0, -Reglas.ALTO / 2.0), Vector3(Reglas.ANCHO / 2.0, 0, Reglas.ALTO / 2.0))
	if _cierre:
		esc.ralear([], Vector2i.ZERO, delta / Engine.time_scale)
		return
	_mover_camara(t)
	_ajustar_detalle()
	esc.ralear(regs.values().map(func(r: Regimiento): return Escenario.casilla(r.position)), Vector2i(Vector2(sin(giro), cos(giro)).round()), delta / Engine.time_scale)
	for id: int in etqs:
		var r: Regimiento = regs[id]
		var alto: float = 1.05 if r.tipo == "C" else (1.15 if r.tipo == "G" else .8)
		etqs[id].position = cam.unproject_position(r.position + Vector3(0, alto, 0)).round()
	var c := _bajo_mouse()
	if c != _apuntada:
		_apuntada = c
		if not ocupado:
			_marcar()


## Casilla bajo el mouse. Las tropas tapan lo que tienen detrás, salvo que una propia
## esté tapando una casilla o un enemigo sobre el que la ficha elegida puede actuar.
func _bajo_mouse() -> Vector2i:
	var c := _buscar(true)
	var f := est.en(c)
	if elegida and f and f.bando == 0:
		var s := _buscar(false)
		var e := est.en(s)
		if alcanza.has(s) and e == null or e and e.bando == 1 and not est.mejor_ataque(elegida, e, alcanza).is_empty():
			return s
	return c


func _buscar(con_tropas: bool) -> Vector2i:
	var m := _mouse
	if ui.hay_cartel() or get_viewport().gui_get_hovered_control() != null:
		return Vector2i(-1, -1)
	var o := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if d.y > -.05:
		return Vector2i(-1, -1)
	var t := (1.0 - o.y) / d.y
	while t < 80:
		var p := o + d * t
		var c := Escenario.casilla(p)
		if Reglas.adentro(c):
			var h := Escenario.piso(p.x, p.z)
			if con_tropas and est.en(c):
				var q := Escenario.centro(c)
				if absf(p.x - q.x) < .4 and absf(p.z - q.z) < .3:
					h += .25
			if p.y <= h:
				return c
		elif p.y < 0:
			break
		t += .04
	return Vector2i(-1, -1)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_mouse = ev.position


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and (not ui.hay_cartel() or ev.keycode in [KEY_ESCAPE, KEY_F11]):
		match ev.keycode:
			KEY_G: _girar_elegida()
			KEY_Z: _deshacer()
			KEY_ENTER, KEY_KP_ENTER: _terminar_turno()
			KEY_TAB: _siguiente()
			KEY_1, KEY_2, KEY_3:
				var l := Habilidades.ordenes(est.habilidades)
				if ev.keycode - KEY_1 < l.size():
					_ordenar(l[ev.keycode - KEY_1])
			KEY_F11: _opcion("completa", not opciones.completa)
			KEY_ESCAPE: _pausar()
	if ui.hay_cartel():
		return
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_soltar_toma()
		giro -= ev.relative.x * .006
		inclinar = clampf(inclinar + ev.relative.y * .15, -22, 30)
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_soltar_toma()
		match ev.button_index:
			MOUSE_BUTTON_WHEEL_UP: distancia = maxf(6, distancia * .92)
			MOUSE_BUTTON_WHEEL_DOWN: distancia = minf(maxf(19, 7 + Reglas.ANCHO), distancia * 1.08)
			MOUSE_BUTTON_LEFT:
				if not ocupado:
					_apuntada = _bajo_mouse()
					_clic(_apuntada)
			MOUSE_BUTTON_RIGHT:
				var c := _bajo_mouse()
				if fase == "jugador" and not ocupado and elegida and not elegida.ataco and Reglas.adentro(c) and c != elegida.pos:
					_mirar(elegida, Reglas.rumbo(elegida.pos, c))
