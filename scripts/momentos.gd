extends RefCounted
## Cuándo se ve cada cinemática en la campaña, y con qué lugar, tropa y hora.

const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Charlas := preload("res://scripts/charlas.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Opciones := preload("res://scripts/opciones.gd")
const HORAS := ["mañana", "mediodía", "tarde"]
const IMPORTANTE := 130  # desde cuántos rivales una batalla de campo se cierra con una escena
const CADA := 12  # días entre una y otra, y entre encuentros en el camino
const ENCUENTRO := .35  # la probabilidad de cruzarse con alguien en un viaje tranquilo


static func _ver(donde: Node, x: Dictionary, son: Node) -> void:
	# Se carga recién acá: el mapa no lo necesita si las escenas están apagadas
	await load("res://scripts/cinematica.gd").ver(donde, x, son)


static func _comun(clase: String, l: String) -> Dictionary:
	var d: Dictionary = Campania.LUGARES[l]
	return {clase = clase, lugar = d.nombre, tablero = d.tablero, fecha = Campania.fecha(), titulo = "%s, %s" % [d.nombre, Campania.fecha()], ejercito = Campania.e.ejercito.duplicate(true),
		aldea = d.has("aldea"), hora = HORAS[absi(hash(l) + Campania.e.dia) % 3]}


## Después de una pelea: n es la novedad que dejó la campaña.
static func tras_la_pelea(donde: Node, son: Node, n: Dictionary) -> void:
	if not Opciones.valores.escenas or not n.has("ev") or n.como != "gana":
		return
	var ev: Dictionary = n.ev
	var paso := false
	if n.get("jefe", ""):
		var x := _del_campo("jefe_vencido", n)
		x.merge({jefe = n.jefe, escapa = n.veces % 2 == 1, titulo = "%s, derrotado" % n.jefe})
		await _ver(donde, x, son)
		paso = true
	if n.ciudad:
		var x := _comun("tomada" if ev.clase == "asalto" else "defendida", n.ciudad)
		x.cerco = ev.clase == "sitio"
		x.hora = Escenario.hora if n.has("peleada") else x.hora
		await _ver(donde, x, son)
	elif not paso and (ev.clase == "campamento" or ev.hombres >= IMPORTANTE) and Campania.e.dia - Campania.e.get("escena_dia", -99) >= CADA:
		Campania.e.escena_dia = Campania.e.dia
		var x := _del_campo("campo", n)
		x.merge({que = "canon" if n.canones else "heridos", titulo = "Después de la batalla"})
		await _ver(donde, x, son)


static func _del_campo(clase: String, n: Dictionary) -> Dictionary:
	var x := _comun(clase, Campania.e.lugar)
	x.terreno = Reglas.TERRENO if n.has("peleada") else Reglas.PAISAJE_CIUDAD.get(x.tablero, "lomas")
	if n.has("peleada"):
		x.hora = Escenario.hora
		x.clima = Escenario.clima
	return x


## El desfile por el ascenso, en la ciudad del general.
static func ascenso(donde: Node, son: Node) -> void:
	var x := _comun("ascenso", Campania.base())
	x.merge({jefe = Campania.e.jefe, grado = Campania.GRADOS[Campania.e.grado].nombre})
	await _ver(donde, x, son)


## La charla con un general al presentarte (primera) o al pasarte a servir con él (cambia). Devuelve lo decidido
## (ver Escenas._charla): vacío si las escenas están apagadas o se salteó.
static func presentarse(donde: Node, son: Node, cual: String, general: String, sin_paga := false) -> Dictionary:
	var x := _comun("presentarse", Campania.e.lugar)
	x.merge({jefe = general, cual = cual, datos = _datos(general), salida = {}})
	if cual == "cambia":
		# Ya firmaste: se dice lo que de verdad entró
		var r: Dictionary = Campania.e.get("regalo", {})
		x.datos.hombres = r.get("C", 0) + r.get("I", 0)
		if sin_paga:
			x.datos.sin = "paga"
		elif x.datos.hombres == 0:
			x.datos.sin = "gente"
	await _ver(donde, x, son)
	return x.salida


## Lo que te cuenta tu general al ascender (motivo: el grado) o al firmar otra vez con él ("contrato").
static func informe(donde: Node, son: Node, motivo: Variant) -> void:
	var x := _comun("informe", Campania.base())
	x.merge({jefe = Campania.e.jefe, motivo = motivo, datos = _datos(Campania.e.jefe), titulo = "Con %s" % Campania.e.jefe}, true)
	await _ver(donde, x, son)


## Lo que va entre llaves en lo que dicen los generales.
static func _datos(general: String) -> Dictionary:
	var paga: Dictionary = Campania.PAGA_GENERAL[general]
	var valle := "ya venía con fama de porfiado."
	if Campania.e.get("valle_con", "") == general:
		valle = Charlas.DEL_VALLE[general][Campania.e.valle]
	var quien := Campania.nombre()
	return {nombre = quien if quien else "el del valle", pesos = paga.adelanto, hombres = paga.hombres, guerra = Campania.parte_de_guerra(), valle = valle}


static func cierre(donde: Node, son: Node) -> void:
	var x := _comun("cierre", "potosi")
	x.fecha = Campania.fecha(Campania.e.cerrado if Campania.e.cerrado else Campania.e.dia)
	x.merge({jefe = Campania.e.jefe, titulo = "Potosí, %s" % x.fecha}, true)
	await _ver(donde, x, son)


## En un viaje sin novedades: con quién se cruza la tropa, o vacío.
static func encuentro() -> Dictionary:
	var e: Dictionary = Campania.e
	if e.dia - e.get("charla_dia", -99) < CADA or randf() > ENCUENTRO:
		return {}
	return Charlas.en_el_camino(e, Campania.LUGARES[Campania.viaje.desde], Campania.LUGARES[Campania.viaje.hasta])


static func en_el_camino(donde: Node, son: Node, charla: Dictionary) -> Dictionary:
	var e: Dictionary = Campania.e
	e.charlas = e.get("charlas", []) + [charla.id]
	e.charla_dia = e.dia
	if not Opciones.valores.escenas:
		return await donde.charla_escrita(charla)
	var a: Dictionary = Campania.LUGARES[Campania.viaje.desde]
	var b: Dictionary = Campania.LUGARES[Campania.viaje.hasta]
	var x := _comun("camino", Campania.viaje.hasta)
	x.merge({salida = {}, charla = charla, terreno = Reglas.PAISAJE_CIUDAD.get(b.tablero, "lomas"), donde = "Camino de %s a %s" % [a.nombre, b.nombre], titulo = "En el camino a %s" % b.nombre}, true)
	await _ver(donde, x, son)
	return x.salida
