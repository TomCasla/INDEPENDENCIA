extends "res://minijuegos/tablero.gd"
## Fuego de guardia: una unidad se queda apuntando a una zona y le tira al primero que entra, en el turno del rival.

const CAMPO := [
	"............",
	"...B....B...",
	"............",
	"B..........B",
	"WWVWWUWWWVWW",
	"............",
	"..P......P..",
	"......L.....",
	".B..........",
	"............"]
const FLOJO := .8  # el tiro de guardia pega algo menos
const ZONA := {"F": 4, "A": 6}
const AGUANTA := 6

var guardias := {}  # id -> {f, mira, celdas, nodo}
var apuntando := false
var _mira := 0
var _abanico: Node3D
var _de_meta: Node3D
var frenados := 0
var _paso_p := 0


func _init() -> void:
	titulo = "Fuego de guardia"
	de_que_va = "Los realistas quieren cruzar el río por el puente y los dos vados. Aguantá [b]6 rondas[/b] sin que ninguno llegue al camino que tenés atrás.\nLos fusileros y los cañones pueden quedarse [b]de guardia[/b]: en vez de atacar, vigilan un pedazo de campo. En el turno rival, el primero que entra ahí recibe la descarga y [b]se frena en el lugar[/b]. La guardia sirve una sola vez, pega un poco menos que un tiro común y no mira para atrás."
	teclas = [["Clic", "Elegir una unidad; después, una casilla verde para mover o un enemigo para atacar"], ["G", "Poner de guardia a la elegida. Con el mouse o las flechas elegís hacia dónde y hacés clic (o Espacio)"], ["Tab", "Pasar a la siguiente unidad. También podés mover el cursor con las flechas y usar Espacio"], ["Enter", "Terminar el turno"], ["Abanico celeste", "Lo que vigilás vos. El colorado, lo que vigilan ellos: mandá primero a alguien fuerte"]]


func armar() -> void:
	campo_libre(CAMPO.duplicate(), "lomas", "tarde")
	Reglas.RODEOS = true
	armar_tablero()
	ver_todo(9.6, 7.9, .75)
	boton_tecla("G", "Guardia", poner_guardia, Color("24435a"))
	boton_tecla("Tab", "Siguiente", siguiente)
	boton_tecla("Enter", "Terminar turno", terminar_turno, Color("5a3a1c"))
	_de_meta = zona(range(12).map(func(x): return Vector2i(x, 9)), Color(1, .55, .3, .22))
	_poblar()


func _poblar() -> void:
	limpiar()
	for g in guardias.values():
		g.nodo.queue_free()
	guardias.clear()
	_sacar_abanico()
	apuntando = false
	frenados = 0
	sumar("F", 0, Vector2i(4, 6), 24)
	sumar("F", 0, Vector2i(8, 6), 24)
	sumar("A", 0, Vector2i(6, 7), 12)
	sumar("I", 0, Vector2i(3, 7), 30)
	sumar("I", 0, Vector2i(9, 7), 30)
	var l := [["I", 5, 1, 26], ["C", 2, 0, 18], ["C", 9, 0, 18], ["I", 7, 1, 26], ["F", 4, 2, 20], ["I", 8, 2, 12]]
	if nivel > 0: l.append(["I", 2, 2, 24])
	if nivel > 1: l.append(["C", 6, 0, 14])
	if practica: l = l.slice(0, 4)
	for x: Array in l:
		sumar(x[0], 1, Vector2i(x[1], x[2]), x[3] if nivel else int(x[3] * .8))
	fase = "jugador"
	refrescar()


func comenzar() -> void:
	_poblar()
	est.empezar_turno(0)
	_tablero()
	marcar()
	_paso_p = 0
	if practica:
		dice("Hacé clic en unos fusileros (F) y apretá G. Van a quedar apuntando a una zona.")
		encender(["G"])
	else:
		gritar("Que no pase ninguno", Interfaz.CLARO, 1.3)


func _tablero() -> void:
	estado("[b]Ronda %d de %d[/b]\nRealistas en pie: [b]%d[/b]\nFrenados por la guardia: [b]%d[/b]" % [mini(ronda, AGUANTA), AGUANTA, est.cantidad(1), frenados])


# --- Poner la guardia ---

func poner_guardia() -> void:
	if not jugando or ocupado or fase != "jugador":
		return
	if apuntando:
		cancelar()
		return
	if elegida == null or not ZONA.has(elegida.tipo):
		gritar("Elegí primero fusileros o cañones", Interfaz.CLARO, 1.0)
		return
	if elegida.ataco or elegida.movidos >= elegida.pasos or elegida.tipo == "A" and elegida.movidos > 0:
		gritar("A esa unidad ya no le queda tiro", Interfaz.CLARO, 1.0)
		return
	apuntando = true
	esc.limpiar_marcas()
	esc.marcar(elegida.pos, "elegida")
	_mira = -1
	_apuntar(elegida.mira)
	if practica and _paso_p == 0:
		_paso_p = 1
		dice("El abanico es lo que van a vigilar. Apuntalo al puente o a un vado y hacé clic. Donde hay pirca o loma no se ve igual.")


func _apuntar(m: int) -> void:
	if m == _mira:
		return
	_mira = m
	_sacar_abanico()
	_abanico = zona(abanico(elegida.pos, m, ZONA[elegida.tipo]).keys(), Color(.45, .8, 1, .5))
	regs[elegida.id].girar(m, .15)


func _sacar_abanico() -> void:
	if is_instance_valid(_abanico):
		_abanico.queue_free()
	_abanico = null


func cancelar() -> void:
	if apuntando:
		apuntando = false
		_sacar_abanico()
		if elegida: regs[elegida.id].girar(elegida.mira)
	super()


func siguiente() -> void:
	if not apuntando:
		super()


func terminar_turno() -> void:
	if apuntando:
		cancelar()
	super()


func clic_propio(_c: Vector2i) -> bool:
	if not apuntando:
		return false
	apuntando = false
	_sacar_abanico()
	dejar_de_guardia(elegida, _mira)
	son.tocar("clic")
	if practica and _paso_p <= 1:
		_paso_p = 2
		dice("Listo: ese ya no ataca este turno, pero le tira al primero que entre. Poné otro de guardia, acomodá a la infantería y terminá el turno con Enter.")
		encender(["Enter"])
	elegir(null)
	return true


func dejar_de_guardia(f: Reglas.Ficha, m: int) -> void:
	quitar_guardia(f)
	f.mira = m
	f.ataco = true
	var c := abanico(f.pos, m, ZONA[f.tipo])
	guardias[f.id] = {f = f, celdas = c, nodo = zona(c.keys(), Color(.4, .75, 1, .3) if f.bando == 0 else Color(1, .3, .2, .3))}
	regs[f.id].girar(m)
	regs[f.id].pose("apunta")
	flota(regs[f.id].position, "De guardia", Color("a9d3f2") if f.bando == 0 else Color("ffb4a2"))


func quitar_guardia(f: Reglas.Ficha) -> void:
	if guardias.has(f.id):
		guardias[f.id].nodo.queue_free()
		guardias.erase(f.id)
		if regs.has(f.id): regs[f.id].pose("quieto")


func paso(delta: float) -> void:
	super(delta)
	if apuntando and elegida and Reglas.adentro(cursor) and cursor != elegida.pos:
		_apuntar(Reglas.rumbo(elegida.pos, cursor))


func pista(c: Vector2i) -> String:
	if apuntando:
		return "Clic para vigilar hacia acá"
	if est.en(c) == null and guardias.values().any(func(g): return g.f.bando == 1 and g.celdas.has(c)) and elegida:
		return "Si pasás por acá te tiran y te frenás"
	if est.en(c) == null and elegida == null:
		return {"V": "Vado: se cruza, pero ahí se defienden peor", "U": "El puente", "P": "Pirca: cubre de los tiros"}.get(Reglas.terreno(c), "El camino: si llegan acá, perdés" if c.y == 9 else "")
	return ""


# --- El que entra ---

func _quien_vigila(u: Reglas.Ficha, c: Vector2i) -> Dictionary:
	for g in guardias.values():
		if g.f.bando != u.bando and g.celdas.has(c) and est.fichas.has(g.f):
			return g
	return {}


func corta(u: Reglas.Ficha, camino: Array[Vector2i]) -> int:
	if camino: quitar_guardia(u)
	for i in camino.size():
		if _quien_vigila(u, camino[i]):
			return i
	return -1


func al_frenar(u: Reglas.Ficha) -> void:
	var p := partida
	var g := _quien_vigila(u, u.pos)
	var f: Reglas.Ficha = g.f
	gritar("¡Fuego!", Interfaz.DORADO if f.bando == 0 else Interfaz.COLORADO, .9)
	regs[u.id].pose("quieto")
	await _tirar(f, Escenario.centro(u.pos))
	if p != partida: return
	quitar_guardia(f)
	var k := est.bajas(f, u, false).x * FLOJO
	var n := Reglas.redondear(k * azar.randf_range(1 - Reglas.AZAR, 1 + Reglas.AZAR), u.hombres)
	var huye := est._golpe(f, u, n)
	_bajas(u, n, "canon" if f.tipo == "A" else "tiro")
	await _espera(.35)
	if p != partida: return
	if f.bando == 0: frenados += 1
	if huye:
		echar(u)
	else:
		flota(regs[u.id].position - Vector3(0, .35, 0), "Frenado", Color("ffe08a"))
	refrescar()
	_tablero()
	await _espera(.4)
	if practica and _paso_p == 2 and f.bando == 0:
		_paso_p = 3
		dice("¡Ahí está! Entró, recibió la descarga y se quedó clavado. Ojo: la guardia ya se gastó, el que viene atrás pasa. En tu turno, volvé a ponerla.")


func al_atacar(_a: Reglas.Ficha, b: Reglas.Ficha, _r: Dictionary) -> void:
	quitar_guardia(b)  # si se les van encima, dejan de apuntar


# --- El rival ---

## En Tranquilo mandan adelante a los más fuertes; si no, primero va uno chico, a gastar la guardia.
func orden_rival() -> Array:
	var l := super()
	l.sort_custom(func(a, b): return a.hombres > b.hombres if nivel == 0 else (a.pos.y > b.pos.y if absi(a.hombres - b.hombres) < 7 else a.hombres < b.hombres))
	return l


func metas_de(_u: Reglas.Ficha) -> Array:
	return range(12).map(func(x): return Vector2i(x, 9))


func juega_rival(u: Reglas.Ficha) -> void:
	quitar_guardia(u)
	# Los fusileros de ellos también saben hacer guardia
	if u.tipo == "F" and nivel > 0 and not practica and u.pos.y >= 2 and u.pos.y < 5 and not guardias.has(u.id):
		var alc := est.alcanzables(u)
		if not est.fichas.any(func(b): return b.bando == 0 and not est.mejor_ataque(u, b, alc).is_empty()) and ronda % 2 == 0:
			dejar_de_guardia(u, 2)
			await _espera(.6)
			return
	await super(u)
	_tablero()


func nueva_ronda() -> void:
	for g in guardias.values().duplicate():
		if g.f.bando == 0: quitar_guardia(g.f)
	_tablero()


func empezar_turno() -> void:
	super()
	_tablero()
	encender([])
	if practica and _paso_p >= 3:
		dice("Seguí así hasta que se cansen. Truco: poné la guardia un poco atrás del río, para que se frenen adentro del vado, donde se defienden peor.")


func terminada() -> bool:
	if not jugando:
		return true
	var paso_ := est.fichas.filter(func(f): return f.bando == 1 and f.pos.y == 9)
	var t := "La guardia frenó a [b]%d[/b]. Te quedan [b]%d[/b] de 120 hombres." % [frenados, est.hombres_de(0)]
	if paso_ or est.cantidad(0) == 0:
		fin(false, "Pasaron", "%s llegaron al camino en la ronda %d.\n%s" % [nombre(paso_[0]).capitalize() if paso_ else "Los realistas", ronda, t], _efecto(), .8)
		return true
	if ronda > AGUANTA or est.cantidad(1) <= 1:
		fin(true, "No pasó nadie" , t, _efecto(), .6)
		return true
	return false


func _efecto() -> String:
	return "la guardia es una orden más de cualquier batalla, para los fusileros y los cañones de los dos bandos. Se nota sobre todo en puentes, vados, quebradas y calles."


func tecla(ev: InputEvent) -> void:
	if apretada(ev) == KEY_G:
		poner_guardia()
	else:
		super(ev)
