extends "res://minijuegos/tablero.gd"
## Retirada con retaguardia: la batalla está perdida. Una unidad cubre y las demás tienen tres turnos para llegar al borde.

const CAMPO := [
	"............",
	"...B........",
	"............",
	".........L..",
	"............",
	"B..........B",
	"............",
	"WWWVUUVWWWWW",
	"............",
	"..B......B..",
	"............"]
const TURNOS := 3
const ORILLA := 10

var retaguardia: Reglas.Ficha
var salvados := []  # [nombre, hombres, de cuántos]
var _al_borde: Node3D
var _marca: Label
var _empezaron := 0


func _init() -> void:
	titulo = "Retirada con retaguardia"
	de_que_va = "Esta batalla está perdida: ellos son muchos más. Lo que importa ahora es salvar a la tropa.\nPrimero elegís [b]quién cubre la retirada[/b]. Esa unidad pelea con +1 de defensa, no huye y se va última. Después tenés [b]tres turnos[/b] para llevar a las demás al borde verde. La que llega se salva entera; la que se queda pierde a la mitad de su gente. Al final la retaguardia trata de escapar: cuantos más hombres le queden, más se salvan."
	teclas = [["Clic", "Elegir la retaguardia. Después, elegir una unidad y la casilla adonde va"], ["Franja verde", "La salida. Entrar ahí alcanza para salvarse"], ["El puente", "Es angosto: pensá quién cruza primero y dejá libre el paso"], ["Tab", "Pasar a la siguiente. Con las flechas movés el cursor y con Espacio elegís"], ["Enter", "Terminar el turno"]]


func armar() -> void:
	campo_libre(CAMPO.duplicate(), "lomas", "tarde", "sol")
	Reglas.RODEOS = true
	armar_tablero()
	ver_todo(10.4, 8.4, 1.1)
	boton_tecla("Tab", "Siguiente", siguiente)
	boton_tecla("Enter", "Terminar turno", terminar_turno, Color("5a3a1c"))
	_marca = _rotulo("Retaguardia", 19, Color("ffe08a"), Interfaz.NEGRITA)
	_marca.add_theme_color_override("font_outline_color", Color("140d09"))
	_marca.add_theme_constant_override("outline_size", 8)
	hud.add_child(_marca)
	_al_borde = zona(range(12).map(func(x): return Vector2i(x, ORILLA)), Color(.4, 1, .45, .3))
	_poblar()


func _poblar() -> void:
	limpiar()
	retaguardia = null
	salvados.clear()
	_marca.visible = false
	sumar("I", 0, Vector2i(5, 4), 30, 2)
	sumar("F", 0, Vector2i(3, 5), 24)
	sumar("I", 0, Vector2i(8, 5), 26)
	sumar("F", 0, Vector2i(7, 6), 22)
	sumar("C", 0, Vector2i(9, 4), 18)
	sumar("A", 0, Vector2i(5, 7), 12)
	_empezaron = est.hombres_de(0)
	var l := [["I", 4, 1, 30], ["I", 6, 1, 30], ["C", 1, 2, 20], ["C", 10, 1, 20], ["F", 5, 0, 24], ["I", 8, 2, 26]]
	if nivel > 0: l.append_array([["F", 7, 0, 24], ["I", 2, 0, 28]])
	if nivel > 1: l.append(["C", 2, 1, 20])
	if practica: l = l.slice(0, 5)
	for x: Array in l:
		sumar(x[0], 1, Vector2i(x[1], x[2]), x[3])
	fase = "elegir"
	refrescar()


func comenzar() -> void:
	_poblar()
	est.empezar_turno(0)
	_tablero()
	for f in est.fichas:
		if f.bando == 0 and f.tipo != "A":
			esc.marcar(f.pos, "ubicar")
	gritar("¿Quién cubre la retirada?", Interfaz.DORADO, 2.5)
	if practica:
		dice("Hacé clic en la unidad que se queda. Conviene una fuerte y que ya esté adelante: la infantería del medio, por ejemplo.")


func _tablero() -> void:
	var n := 0
	for x in salvados: n += x[1]
	var t := "[b]Elegí la retaguardia[/b]" if retaguardia == null else "[b]Turno %d de %d[/b]" % [mini(ronda, TURNOS), TURNOS]
	estado(t + "\nHombres a salvo: [b]%d de %d[/b]" % [n, _empezaron])


func clic_propio(c: Vector2i) -> bool:
	if fase != "elegir":
		return false
	var o := est.en(c)
	if o == null or o.bando != 0:
		return true
	if o.tipo == "A":
		gritar("Los cañones no pueden cubrir solos", Interfaz.CLARO, 1.2)
		return true
	son.tocar("clic")
	retaguardia = o
	o.defensa += 1
	o.huye = 0.0
	flota(regs[o.id].position, "¡Acá nos quedamos!", Color("ffe08a"))
	regs[o.id].pose("festejo")
	regs[o.id].create_tween().tween_callback(func(): if regs.has(o.id): regs[o.id].pose("quieto")).set_delay(1.3)
	fase = "jugador"
	ocupado = false
	elegir(null)
	_tablero()
	gritar("Turno %d de %d: al borde" % [ronda, TURNOS], Interfaz.VERDE, 1.2)
	if practica:
		dice("Ahora las demás. Clic en una unidad y clic en una casilla verde, para el lado del puente. Sacá primero a las que tapan el paso. El cañón anda una casilla por turno: que no lo demoren.")
	return true


func paso(delta: float) -> void:
	super(delta)
	_marca.visible = retaguardia != null and regs.has(retaguardia.id)
	if _marca.visible:
		_marca.position = en_pantalla(regs[retaguardia.id].position + Vector3(0, .8, 0)) - Vector2(_marca.size.x / 2, 56)


func pista(c: Vector2i) -> String:
	var o := est.en(c)
	if fase == "elegir":
		if o and o.bando == 0 and o.tipo != "A":
			return "Que cubra %s\n%d hombres, defensa %d" % [nombre(o), o.hombres, o.defensa + 1]
		return ""
	if c.y == ORILLA and o == null:
		if elegida == retaguardia and elegida:
			return "La retaguardia se va última"
		return "Por acá se salvan"
	return ""


func al_mover(u: Reglas.Ficha, _camino: Array[Vector2i]) -> void:
	if u.bando == 0 and u != retaguardia and u.pos.y == ORILLA:
		salvados.append([nombre(u), u.hombres, u.inicial])
		flota(regs[u.id].position, "¡A salvo! %d" % u.hombres, Color("9be86a"))
		await salir(u)
		_tablero()


# --- El rival los persigue ---

func metas_de(_u: Reglas.Ficha) -> Array:
	var l := est.fichas.filter(func(f): return f.bando == 0 and f != retaguardia)
	if l.is_empty() and est.fichas.has(retaguardia): l = [retaguardia]
	return l.map(func(f): return f.pos)


## La retaguardia les corta el paso: los que la tienen encima van contra ella.
func interes(u: Reglas.Ficha, b: Reglas.Ficha) -> float:
	if b == retaguardia:
		if b.recibidos >= [2, 2, 3][nivel]:
			return -99.0  # no hay lugar para que la ataquen todos a la vez: los demás siguen de largo
		return 1.0 if Reglas.pegadas(u.pos, b.pos) else -2.0
	return 1.0


func orden_rival() -> Array:
	var l := super()
	l.sort_custom(func(a, b): return a.pos.y > b.pos.y)
	return l


func nueva_ronda() -> void:
	_tablero()
	if ronda > TURNOS:
		await _final()


func empezar_turno() -> void:
	super()
	_tablero()
	gritar("Último turno" if ronda == TURNOS else "Turno %d de %d" % [ronda, TURNOS], Interfaz.VERDE, 1.0)
	if practica:
		dice("Último turno: lo que no llegue ahora pierde a la mitad. La retaguardia aguanta un poco más y sale." if ronda == TURNOS else "Bien. Si la retaguardia se pone en la boca del puente, les corta el paso a todos los que vienen atrás.")


func terminada() -> bool:
	if jugando and est.cantidad(0) == 0:
		_cerrar(false, 0)
		return true
	if jugando and est.cantidad(0) == 1 and est.fichas.has(retaguardia) and fase == "jugador" and not ocupado:
		_solos()
		return true
	return not jugando


## Salieron todos los demás: la retaguardia no espera más.
func _solos() -> void:
	ocupado = true
	esc.limpiar_marcas()
	await _final()


func _final() -> void:
	var p := partida
	ocupado = true
	esc.limpiar_marcas()
	for f: Reglas.Ficha in est.fichas.filter(func(x): return x.bando == 0 and x != retaguardia):
		var n: int = f.hombres / 2
		salvados.append([nombre(f) + " (no llegó)", n, f.inicial])
		flota(regs[f.id].position, "Se salvan %d" % n, Color("ffb09a"))
		echar(f)
	var queda := est.fichas.has(retaguardia)
	var n := 0
	if queda:
		gritar("La retaguardia se abre paso", Interfaz.DORADO, 1.4)
		await _espera(1.0)
		if p != partida: return
		# Los que le quedan le abren el camino; cada enemigo pegado les cuesta gente
		var pegados := est.fichas.filter(func(f): return f.bando == 1 and Reglas.pegadas(f.pos, retaguardia.pos)).size()
		var parte := clampf(.45 + .55 * retaguardia.hombres / retaguardia.inicial - .1 * pegados, .1, 1)
		n = roundi(retaguardia.hombres * parte)
		if retaguardia.hombres * 4 < retaguardia.inicial:
			n = 0
		if n < retaguardia.hombres:
			_bajas(retaguardia, retaguardia.hombres - n, "choque")
		if n:
			salvados.append(["la retaguardia", n, retaguardia.inicial])
			await salir(retaguardia)
			if p != partida: return
	_cerrar(n > 0, n)


func _cerrar(salio: bool, n: int) -> void:
	_tablero()
	var total := 0
	var t := ""
	for x in salvados:
		total += x[1]
		t += "\n[color=#%s]%s[/color]: %d de %d" % ["9be86a" if not "(" in x[0] else "ffb09a", x[0].left(1).to_upper() + x[0].substr(1), x[1], x[2]]
	if not salio and retaguardia:
		t += "\n[color=#ff8a6d]La retaguardia no volvió[/color]"
	var bien := salio and total * 100 >= _empezaron * 60
	logro = {parte = float(total) / maxi(1, _empezaron)}
	fin(bien, "Perdiste el campo, no el ejército" if bien else ("La retaguardia cayó" if not salio else "Se salvaron pocos"),
		"Salvaste a [b]%d de %d[/b] hombres.%s" % [total, _empezaron, t],
		"seguís la campaña con los que se salvaron. Si la retaguardia vuelve, gana el doble de experiencia; si cae, los que quedaron son prisioneros y se pueden rescatar.", .8)
