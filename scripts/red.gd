extends RefCounted
## La red de Macacha: informantes en los pueblos, que mandan avisos. Algunos son viejos o falsos.
## Macacha Güemes y las mujeres que espiaban para Salta existieron; estas informantes y sus avisos son inventados.
## e.red = {ofrecida, gente = {lugar: {nombre, sospecha, proximo, bien, mal}}, avisos = [...], cerradas = {lugar: día}, caravana = {}, sin_leer}
## Un aviso es {dia, de, nombre, clase, texto, lugar, n, cierto, salio}: cierto no se muestra; salio es "" hasta que se sepa.

const Campania := preload("res://scripts/campania.gd")

const COSTO := 40
const TOPE := 4
const CADA := [9, 14]
const FALLA := .12  # chance de un aviso falso, más esto por cada punto de sospecha
const POR_SOSPECHA := .07
const VIEJO := .15
const DESCONFIAN := 3
const LA_AGARRAN := .5
const CERRADA := 60
const ANTES := 14  # con cuántos días se decide un sitio, para que alguien lo pueda averiguar
const NOMBRES := ["la panadera", "la lavandera", "la dueña de la posta", "la costurera", "la que vende empanadas", "la viuda del escribano", "la comadrona", "la hija del sacristán", "la chichera", "la maestra de música", "la que lava en el cuartel", "la del almacén"]


static func vacia() -> Dictionary:
	return {ofrecida = false, activa = false, gente = {}, avisos = [], cerradas = {}, caravana = {}, sin_leer = 0}


static func traba(e: Dictionary, l: String) -> String:
	if e.red.gente.has(l):
		return "Ya hay alguien"
	if e.red.cerradas.get(l, 0) > e.dia:
		return "Todavía vigilan"
	if e.red.gente.size() >= TOPE:
		return "Hasta %d a la vez" % TOPE
	return "No te alcanza la plata" if e.plata < COSTO else ""


static func poner(e: Dictionary, l: String) -> void:
	if traba(e, l) == "":
		e.plata -= COSTO
		var usados: Array = e.red.gente.values().map(func(g): return g.nombre)
		var libres := NOMBRES.filter(func(n: String): return not n in usados)
		e.red.gente[l] = {nombre = libres[randi() % libres.size()], sospecha = 0, proximo = e.dia + Campania.dado.randi_range(3, 7), bien = 0, mal = 0}


static func sacar(e: Dictionary, l: String) -> void:
	e.red.gente.erase(l)


static func pasar_dia(e: Dictionary) -> void:
	for l: String in e.red.gente.keys():
		var g: Dictionary = e.red.gente[l]
		if e.dia < g.proximo:
			continue
		g.proximo = e.dia + Campania.dado.randi_range(CADA[0], CADA[1])
		_avisar(e, l, g, false)
		g.sospecha += 1
		if g.sospecha >= DESCONFIAN:
			Campania.noticia("Sospechan de ella", "En %s un oficial del rey empezó a preguntar quién escribe tanto. Tu informante, %s, sigue ahí.\n\nPodés [b]sacarla hoy[/b], y más adelante poner a otra. O pedirle [b]un aviso más[/b]: ese va a ser seguro, pero hay una chance de cada dos de que la descubran." % [Campania.LUGARES[l].nombre, g.nombre], "viaje",
				[["Sacarla a tiempo", "red_sacar", l], ["Un aviso más", "red_mas", l]])


static func responder(e: Dictionary, que: String, l: String) -> String:
	if que == "red_si":
		e.red.activa = true
		return "La red está en tu cuaderno, arriba a la izquierda"
	if que == "red_no":
		e.red.activa = true
		return "Macacha entiende. La red queda en tu cuaderno, por si cambiás de idea"
	var g: Dictionary = e.red.gente.get(l, {})
	if g.is_empty():
		return ""
	if que == "red_sacar":
		sacar(e, l)
		return "Salió de noche, con lo puesto. Está a salvo"
	_avisar(e, l, g, true)
	if Campania.dado.randf() < LA_AGARRAN:
		sacar(e, l)
		e.red.cerradas[l] = e.dia + CERRADA
		for o: Dictionary in e.red.gente.values():
			o.sospecha = mini(DESCONFIAN - 1, o.sospecha + 1)
		Campania.noticia("La descubrieron", "El aviso llegó, pero a %s la descubrieron. Pudo escapar por los techos, y en %s revisan hasta las canastas del pan: por %d días no se puede poner a nadie.\n\nEn los otros pueblos también miran más." % [g.nombre, Campania.LUGARES[l].nombre, CERRADA], "cayo")
		return "El aviso llegó: está en el cuaderno"
	g.sospecha = 1
	return "El aviso llegó y nadie la vio: está en el cuaderno"


static func _avisar(e: Dictionary, l: String, g: Dictionary, seguro: bool) -> void:
	var d := Campania.dado
	var x := d.randf()
	var falla: float = FALLA + POR_SOSPECHA * g.sospecha
	var como := "cierto" if seguro or x >= falla + VIEJO else ("falso" if x < falla else "viejo")
	var a := {dia = e.dia, de = l, nombre = g.nombre, clase = "", lugar = l, n = 0, cierto = como == "cierto", salio = "", texto = ""}
	var sabe: bool = e.red.avisos.any(func(o): return o.clase == "sitio" and o.de == l and o.salio == "")
	if e.plan and not sabe:
		var p: Dictionary = e.plan
		a.clase = "sitio"
		a.lugar = p.lugar
		a.n = p.hombres
		if como == "falso":
			var otros := Campania.LUGARES.keys().filter(func(k: String): return Campania.propia(k) and k != p.lugar and Campania._es_frente(k))
			if otros:
				a.lugar = otros[d.randi() % otros.size()]
			a.n = roundi(p.hombres * d.randf_range(.5, 1.6))
		elif como == "viejo":
			a.n = roundi(p.hombres * .65)
		var faltan_: int = maxi(1, e.ataque - e.dia)
		a.texto = "Van a sitiar [b]%s[/b]. Son unos [b]%d[/b] y salen en unos %d días.%s" % [Campania.LUGARES[a.lugar].nombre, _redondo(a.n), faltan_, " Los manda [b]%s[/b]%s" % [p.jefe, _como_forma(e, p.jefe)] if p.jefe and como != "viejo" else " Forman como siempre: infantería adelante y los cañones atrás."]
	elif e.grado > 0 and e.red.caravana.is_empty() and d.randf() < .35:
		a.clase = "caravana"
		a.texto = "Sale una caravana con plata para el ejército del rey. Va a andar por el territorio realista hasta el [b]%s[/b]: si salís de expedición antes, te la cruzás." % Campania.fecha(e.dia + 20)
		a.cierto = como != "falso"
		e.red.caravana = {hasta = e.dia + 20, cierto = a.cierto}
	else:
		var realistas := Campania.LUGARES.keys().filter(func(k: String): return not Campania.propia(k))
		if realistas.is_empty():
			return
		a.clase = "guarnicion"
		var ya: bool = e.red.avisos.any(func(o): return o.clase == "guarnicion" and o.lugar == l and e.dia - o.dia < 25)
		a.lugar = l if not Campania.propia(l) and not ya else realistas[d.randi() % realistas.size()]
		var n: int = e.ciudades[a.lugar].guarnicion
		a.n = n if como == "cierto" else roundi(n * (d.randf_range(.4, .6) if d.randf() < .5 else 1.6) if como == "falso" else n * .75)
		var b: int = e.ciudades[a.lugar].barricada
		a.texto = "En [b]%s[/b] hay [b]%d[/b] hombres de guarnición%s." % [Campania.LUGARES[a.lugar].nombre, a.n, " y ninguna barricada" if b == 0 else " y %d %s de barricadas" % [b, "línea" if b == 1 else "líneas"]]
	e.red.avisos.push_front(a)
	e.red.avisos = e.red.avisos.slice(0, 14)
	e.red.sin_leer += 1
	if a.clase != "guarnicion":
		Campania.noticia("Un aviso de la red", "Escribe %s, de %s:\n\n[i]«%s»[/i]\n\n%s" % [g.nombre, Campania.LUGARES[l].nombre, a.texto, historial(g)], "despacho")


static func _como_forma(e: Dictionary, jefe: String) -> String:
	var j := Campania.Jefes
	var m: Dictionary = j.de(e, jefe)
	return ", que trae %s." % j.APRENDE[m.con].dice if j.APRENDE.has(m.con) else ", con tropa de élite."


static func historial(g: Dictionary) -> String:
	if g.bien + g.mal == 0:
		return "Todavía no sabés si sus avisos son buenos."
	return "Hasta ahora acertó [b]%d de %d[/b] avisos que pudiste comprobar." % [g.bien, g.bien + g.mal]


static func _redondo(n: int) -> int:
	return roundi(n / 10.0) * 10


## Se supo si un aviso era bueno.
static func _comprobar(e: Dictionary, a: Dictionary, bien: bool) -> void:
	a.salio = "bien" if bien else "mal"
	var g: Dictionary = e.red.gente.get(a.de, {})
	if g and g.nombre == a.nombre:
		g["bien" if bien else "mal"] += 1


static func al_sitiar(e: Dictionary, l: String, n: int) -> void:
	for a: Dictionary in e.red.avisos:
		if a.clase == "sitio" and a.salio == "":
			_comprobar(e, a, a.lugar == l and absf(a.n - n) <= n * .2)


static func al_ver(e: Dictionary, l: String, n: int) -> void:
	for a: Dictionary in e.red.avisos:
		if a.clase == "guarnicion" and a.salio == "" and a.lugar == l and e.dia - a.dia <= 40:
			_comprobar(e, a, absf(a.n - n) <= maxf(12, n * .2))


## La caravana de la que avisaron: qué te cruzás de verdad, o "" si no hay.
static func al_salir(e: Dictionary) -> String:
	var c: Dictionary = e.red.caravana
	if c.is_empty():
		return ""
	e.red.caravana = {}
	if e.dia > c.hasta:
		return ""
	for a: Dictionary in e.red.avisos:
		if a.clase == "caravana" and a.salio == "":
			_comprobar(e, a, c.cierto)
	return "caravana" if c.cierto else "emboscada"


## Lo último que se sabe de la guarnición de un lugar, o "".
static func sobre(e: Dictionary, l: String) -> String:
	for a: Dictionary in e.red.avisos:
		if a.clase == "guarnicion" and a.lugar == l and e.dia - a.dia <= 60:
			var hace: int = e.dia - a.dia
			return "La red dice: %d hombres (%s)" % [a.n, "hoy" if hace == 0 else ("hace 1 día" if hace == 1 else "hace %d días" % hace)]
	return ""
