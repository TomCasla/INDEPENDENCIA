extends RefCounted
## Los minijuegos dentro de la campaña: cuándo se ofrecen, qué dejan si salen bien o mal, y cómo se abren sobre el mapa.
## Son siempre optativos: se pueden jugar, practicar o dejar que se resuelvan solos. Ayudan, pero no deciden una batalla.
## Lo que ya se intentó se anota en el encuentro (ev.hecho) o en la marcha (expedicion.hecho): cada cosa, una sola vez.

const Campania := preload("res://scripts/campania.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Opciones := preload("res://scripts/opciones.gd")

const NIVEL := {"facil": 0, "normal": 1, "dificil": 2}
const JEFES := {"Olañeta": 0, "La Serna": 1, "Valdés": 2}
const CABECILLA := 3
const GANA_TRUCO := 25
const PIERDE_TRUCO := 10
const MULTA := 10  # por cada casa de vecinos que rompe el cañón
const REFUERZAN := 10  # los que suman a la guardia si te agarran adentro
const TIRADORES := 8
const LIBERADOS := 6
const CABALLOS := 60


# --- Abrirlos ---

## Abre un minijuego sobre el mapa y espera. x: {fijos, intro, solo, deja}. deja(gano, logro) aplica lo que pasó y
## devuelve qué contar. Al volver, la partida ya está guardada.
static func jugar(mapa: Node, cual: String, x: Dictionary) -> bool:
	var j: Node = load("res://minijuegos/%s.gd" % cual).new()
	j.campania = {fijos = {}, solo = chance()}.merged(x, true)
	j.son = mapa.son
	j.nivel = NIVEL.get(Campania.e.nivel, 1)
	# El mapa queda quieto y sin botones debajo
	var capas := mapa.get_children().filter(func(n): return n is CanvasLayer and n.visible)
	for c: CanvasLayer in capas:
		c.visible = false
	mapa.process_mode = Node.PROCESS_MODE_DISABLED
	mapa.son.process_mode = Node.PROCESS_MODE_ALWAYS
	mapa.get_tree().root.add_child(j)
	j.empezar.call_deferred()
	var gano: bool = await j.termino_
	Campania.guardar()
	j.queue_free()
	await j.tree_exited
	for c: CanvasLayer in capas:
		c.visible = true
	mapa.process_mode = Node.PROCESS_MODE_INHERIT
	mapa.son.process_mode = Node.PROCESS_MODE_INHERIT
	mapa.actualizar()
	return gano


## Cuánto se puede confiar en que salga bien sin jugarlo: mejora con lo que aprendió el general.
static func chance() -> float:
	return minf(.7, .45 + .04 * Campania.e.habilidades.size())


static func _hecho(d: Dictionary, que: String) -> bool:
	return que in d.get("hecho", [])


static func _anotar(d: Dictionary, que: String) -> void:
	d.hecho = d.get("hecho", []) + [que]
	# El encuentro de una expedición se guarda aparte, por si se cierra el juego
	if Campania.e.has("pendiente") and Campania.viaje.get("evento", {}) == d:
		Campania.e.pendiente.evento = d.duplicate(true)
	Campania.guardar()


static func _tiene(tipos: Array) -> bool:
	return Campania.e.ejercito.any(func(f): return f.tipo in tipos and f.hombres > 0)


static func _desanima() -> void:
	Campania.e.animo = maxi(-1, Campania.e.animo - 1)


## Hombres propios que quedan heridos: vuelven a pelear al terminar la expedición o el viaje.
static func _heridos(n: int, tipos: Array) -> int:
	var l: Array = Campania.e.ejercito.filter(func(f): return f.tipo in tipos and f.hombres > 10)
	if l.is_empty():
		return 0
	l.sort_custom(func(a, b): return a.hombres > b.hombres)
	n = mini(n, l[0].hombres - 10)
	l[0].hombres -= n
	l[0].fuera = l[0].get("fuera", 0) + n
	return n


# --- En un encuentro ---

## Los botones que se suman al cartel de un encuentro. luego: vuelve a mostrarlo.
static func botones(mapa: Node, ev: Dictionary) -> Array:
	var r := []
	var otra: Callable = func(): mapa._evento(ev)
	var jefe: String = ev.get("jefe", "")
	if JEFES.has(jefe) and not _hecho(ev, "duelo"):
		r.append(["Retarlo a duelo", func(): await _duelo(mapa, ev); otra.call()])
	match ev.clase:
		"bandidos":
			if Campania.piden_peaje() and not _hecho(ev, "duelo"):
				r.append(["Retar al cabecilla", func():
					if await _cabecilla(mapa, ev):
						mapa._seguir()
					else:
						otra.call()])
		"campamento":
			if not _hecho(ev, "golpe"):
				r.append(["Golpe de mano de noche", func(): await _golpe(mapa, ev); otra.call()])
		"ejercito":
			if ev.has("socorro"):
				if _tiene(["F", "A"]) and not _hecho(ev, "guardia"):
					r.append(["Cortarles el río", func(): await _guardia(mapa, ev); otra.call()])
			elif not ev.avistado:
				if _tiene(["I", "F"]) and _jinetes(ev) >= 8 and not _hecho(ev, "fuego"):
					r.append(["Esperar la carga", func(): await _fuego(mapa, ev); otra.call()])
				if not Campania.puede_escapar() and ev.hombres >= Campania.en_pie() * .8 and Campania.en_pie() >= 40:
					r.append(["Retirarse cubriendo", func(): await _retirada(mapa, ev); mapa._media_vuelta()])
	return r


## Lo que hay que saber de esos botones, para el cartel.
static func explica(mapa: Node, ev: Dictionary) -> String:
	var t := ""
	for b: Array in botones(mapa, ev):
		t += "\n[b]%s:[/b] %s" % [b[0], {
			"Retarlo a duelo": "si lo vencés, su tropa empieza con la moral baja; si perdés, la tuya.",
			"Retar al cabecilla": "si lo vencés, se van y te dejan la mitad de su botín; si perdés, tu tropa empieza con la moral baja.",
			"Golpe de mano de noche": "unos pocos entran a robar caballos, liberar presos o clavar cañones. Si los descubren, el campamento se despierta.",
			"Cortarles el río": "tus fusiles los esperan en el puente y los vados: si no los dejan pasar, llegan menos.",
			"Esperar la carga": "su caballería viene adelante: si la frenás a tiros, la batalla empieza sin ella.",
			"Retirarse cubriendo": "una unidad aguanta mientras las demás se van. Los que no llegan se pierden."}[b[0]]]
	return "\n" + t if t else ""


static func _jinetes(ev: Dictionary) -> int:
	var n := 0
	for f: Dictionary in Campania.rivales_de(ev):
		if f.tipo == "C":
			n += f.hombres
	return n


static func _duelo(mapa: Node, ev: Dictionary) -> void:
	_anotar(ev, "duelo")
	await jugar(mapa, "duelo", {fijos = {rival = JEFES[ev.jefe]}, intro = "[b]%s[/b] acepta. Las dos tropas hacen rueda y nadie tira un tiro hasta que termine." % ev.jefe,
		deja = func(gano: bool, _l: Dictionary) -> String:
			if gano:
				ev.desanimados = true
				_anotar(ev, "gano_duelo")
				return "%s se salva porque los suyos se meten en el medio, pero todos lo vieron de rodillas: su tropa empieza la batalla con la moral baja." % ev.jefe
			_desanima()
			return "Tu tropa lo vio todo: empieza la batalla con la moral baja."})


static func _cabecilla(mapa: Node, ev: Dictionary) -> bool:
	_anotar(ev, "duelo")
	return await jugar(mapa, "duelo", {fijos = {rival = CABECILLA}, intro = "El cabecilla se ríe, tira el sombrero y saca el facón. Si gana, se queda con todo.",
		deja = func(gano: bool, _l: Dictionary) -> String:
			if gano:
				var n: int = Campania.paga(ev) / 2
				Campania.e.plata += n
				return "Los demás no quieren probar suerte. Dejan [b]%d pesos[/b] en el camino y se van al monte." % n
			_desanima()
			return "Los bandidos festejan y ahora piden más fuerte. Tu tropa empieza la pelea con la moral baja."})


static func _golpe(mapa: Node, ev: Dictionary) -> void:
	_anotar(ev, "golpe")
	await jugar(mapa, "golpe", {intro = "Entran unos pocos gauchos, a pie y con los cuchillos envueltos en trapo.",
		deja = func(gano: bool, l: Dictionary) -> String:
			if not gano:
				ev.despiertos = true
				_anotar(ev, "despiertos")
				return "Sonó la alarma: el campamento está formado y ya no los vas a sorprender."
			if l.is_empty():
				l = {caballos = true, bandera = true}
			var t := []
			if l.has("caballos"):
				Campania.e.plata += CABALLOS
				t.append("Los caballos se venden en [b]%d pesos[/b]." % CABALLOS)
			if l.has("prisioneros"):
				var n := Campania.sumar_gente(LIBERADOS, 1)
				t.append("Los prisioneros se suman a tu tropa: [b]%d[/b] hombres." % n if n else "Los prisioneros vuelven a sus casas: ya llevás todos los que podés mandar.")
			if l.has("canones"):
				ev.sin_canones = true
				t.append("Si los atacás, sus cañones no tiran.")
			if l.has("bandera"):
				# Ya están desanimados por el clase de encuentro: la bandera se cobra
				Campania.e.plata += CABALLOS / 2
				t.append("Por la bandera del regimiento el gobierno paga [b]%d pesos[/b]." % (CABALLOS / 2))
			_anotar(ev, "robado")
			return "\n".join(t)})


static func _guardia(mapa: Node, ev: Dictionary) -> void:
	_anotar(ev, "guardia")
	await jugar(mapa, "guardia", {intro = "El socorro tiene que cruzar el río para llegar a la ciudad. Tus tiradores llegan primero.",
		deja = func(gano: bool, _l: Dictionary) -> String:
			if gano:
				var n: int = ev.hombres / 4
				ev.hombres -= n
				_anotar(ev, "cortado")
				return "Cruzan más arriba, con [b]%d[/b] hombres menos." % n
			var h := _heridos(6, ["F", "I"])
			return "Pasaron igual, y dejaron [b]%d[/b] heridos entre los tuyos." % h if h else "Pasaron igual."})


static func _fuego(mapa: Node, ev: Dictionary) -> void:
	_anotar(ev, "fuego")
	var mejor := 0
	for f: Dictionary in Campania.e.ejercito:
		if f.tipo in ["I", "F"] and f.hombres > 0:
			mejor = maxi(mejor, mini(2, f.cat))
	await jugar(mapa, "fuego", {fijos = {tropa = mejor}, intro = "Su caballería se adelanta para romperte antes de que formes. Hay tiempo de armar una sola línea.",
		deja = func(gano: bool, l: Dictionary) -> String:
			if gano:
				var n := maxi(4, roundi(_jinetes(ev) * .8 * l.get("frenadas", .7)))
				ev.hombres -= n
				_anotar(ev, "frenada")
				return "La caballería vuelve deshecha. El ejército que se acerca tiene [b]%d[/b] hombres menos." % n
			var h := _heridos(8, ["I", "F"])
			return "Quedaron [b]%d[/b] heridos, que vuelven a pelear cuando termine esto. El grueso ya está encima." % h})


static func _retirada(mapa: Node, ev: Dictionary) -> void:
	_anotar(ev, "retirada")
	await jugar(mapa, "retirada", {intro = "Son demasiados. Alguien tiene que quedarse a aguantarlos mientras el resto se va.",
		deja = func(gano: bool, l: Dictionary) -> String:
			var parte: float = clampf(l.get("parte", .85 if gano else .5), 0, 1)
			var perdidos := 0
			for f: Dictionary in Campania.e.ejercito:
				var n := floori(f.hombres * (1 - parte) * .5)
				if f.tipo == "G" or f.hombres - n < 5:
					continue
				f.hombres -= n
				perdidos += n
			return "El ejército se salvó. Quedaron en el campo [b]%d[/b] hombres." % perdidos if perdidos else "El ejército se salvó entero."})


# --- Un jefe que se escapa ---

static func perseguir(mapa: Node, jefe: String) -> void:
	await jugar(mapa, "persecucion", {jefe = jefe, intro = "[b]%s[/b] salió al galope con lo puesto. Un gaucho te alcanza las boleadoras." % jefe,
		deja = func(gano: bool, _l: Dictionary) -> String:
			if gano:
				Campania.capturar(jefe)
				return "%s es tu prisionero: ahora decidís qué hacer con él." % jefe
			return "Se perdió en las quebradas. Va a volver con otro ejército."})


# --- A las puertas de una ciudad ---

static func de_la_ciudad(mapa: Node) -> Array:
	var x: Dictionary = Campania.e.expedicion
	var r := []
	if not _hecho(x, "adentro"):
		r.append(["Entrar a espiar", func(): await _adentro(mapa); mapa._frente()])
	if _tiene(["A"]) and not _hecho(x, "canon"):
		r.append(["Apuntar los cañones", func(): await _canon(mapa); mapa._frente()])
	return r


static func explica_ciudad(mapa: Node) -> String:
	var t := ""
	for b: Array in de_la_ciudad(mapa):
		t += "\n[b]%s:[/b] %s" % [b[0], {
			"Entrar a espiar": "vas de noche a contar la guarnición, hablar con una informante y clavar un cañón. Si te ven, refuerzan la guardia.",
			"Apuntar los cañones": "cinco balas para romper barricadas o callar su cañón. Las casas rotas se pagan."}[b[0]]]
	return t


static func _adentro(mapa: Node) -> void:
	var x: Dictionary = Campania.e.expedicion
	_anotar(x, "adentro")
	await jugar(mapa, "ciudad", {intro = "Esta noche entrás vos, de poncho y sin escolta.",
		deja = func(gano: bool, l: Dictionary) -> String:
			var c: Dictionary = Campania.e.ciudades[x.objetivo]
			if not gano:
				c.guarnicion += REFUERZAN
				return "Te escapaste por los techos, pero ya saben que estás cerca: los vecinos realistas suman [b]%d[/b] hombres a la guardia." % REFUERZAN
			if l.is_empty():
				l = {contar = true, hablar = true, clavar = false}
			var t := []
			if l.contar:
				x.espias = true
				t.append("Ya sabés cuántos son: [b]%d[/b] hombres." % c.guarnicion)
			if l.hablar:
				t.append(_menos_barricada(c, "La informante te mostró una calle sin defensa"))
			if l.clavar:
				x.clavado = true
				t.append("Sus cañones no tiran en el asalto.")
			return "\n".join(t)})


## Una línea de barricadas menos o, si no hay, unos defensores menos.
static func _menos_barricada(c: Dictionary, por: String) -> String:
	if c.barricada > 0:
		c.barricada -= 1
		return por + ": hay una línea de barricadas menos."
	var n: int = mini(TIRADORES, maxi(0, c.guarnicion - 20))
	c.guarnicion -= n
	return por + ": van a tener [b]%d[/b] hombres menos para cubrirla." % n


static func _canon(mapa: Node) -> void:
	var x: Dictionary = Campania.e.expedicion
	_anotar(x, "canon")
	await jugar(mapa, "canon", {intro = "Antes de mandar a nadie, cinco balas bien puestas.",
		deja = func(gano: bool, l: Dictionary) -> String:
			var c: Dictionary = Campania.e.ciudades[x.objetivo]
			if l.is_empty():
				l = {rotos = ["Barricada", "Casa con tiradores"] if gano else [], casas = 0 if gano else 1}
			var t := []
			if "Barricada" in l.rotos:
				t.append(_menos_barricada(c, "La calle quedó abierta"))
			if "Cañón realista" in l.rotos:
				x.clavado = true
				t.append("Sus cañones no tiran en el asalto.")
			if "Casa con tiradores" in l.rotos:
				var n: int = mini(TIRADORES, maxi(0, c.guarnicion - 20))
				c.guarnicion -= n
				t.append("La azotea se vino abajo: [b]%d[/b] defensores menos." % n)
			if "Campanario" in l.rotos:
				x.sin_vigia = true
				t.append("Sin vigía, tu tropa entra al asalto con más moral.")
			if l.casas:
				var n: int = mini(Campania.e.plata, MULTA * l.casas)
				Campania.e.plata -= n
				t.append("Les pagás a los vecinos las casas rotas: [b]%d pesos[/b]." % n)
			return "\n".join(t) if t else "No cambió nada: la ciudad sigue como estaba."})


# --- En el fogón ---

static func truco(mapa: Node) -> void:
	var e := Campania.e
	var rival := 1 if e.lugar == Campania.base() and e.jefe == "Güemes" else (2 if e.dia % 2 else 0)
	await jugar(mapa, "truco", {fijos = {rival = rival, largo = 1}, solo = .5, intro = "Una partida corta, a siete. Se juega por unos pesos.",
		deja = func(gano: bool, _l: Dictionary) -> String:
			if gano:
				e.plata += GANA_TRUCO
				return "Ganaste [b]%d pesos[/b]." % GANA_TRUCO
			var n: int = mini(e.plata, PIERDE_TRUCO)
			e.plata -= n
			return "Pagás [b]%d pesos[/b] y la tropa se ríe un rato." % n if n else "No tenés ni para pagar: la tropa se ríe un rato."})
