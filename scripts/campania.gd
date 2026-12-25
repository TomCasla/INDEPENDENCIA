extends RefCounted
## La campaña sin nada de dibujo: lugares, caminos, días, plata, hombres, eventos y guardado.
## Los valores para ajustar jugando están todos acá arriba. Las reglas salen del doc del mundo abierto.

const Reglas := preload("res://scripts/reglas.gd")
const VERSION := 1

## lado: de qué lado va el nombre en el mapa (-1 izquierda, 1 derecha).
## zona: frontera, cercana o retaguardia, según qué tan cerca están los realistas.
const LUGARES := {
	"jujuy": {nombre = "Jujuy", lado = -1, ciudad = true, lon = -65.30, lat = -24.19, zona = "cercana", voluntarios = 40,
		texto = "San Salvador de Jujuy, la puerta de la Quebrada. La vaciaron en el éxodo de 1812 y ya la ocuparon varias veces."},
	"salta": {nombre = "Salta", lado = -1, ciudad = true, lon = -65.41, lat = -24.79, zona = "cercana", voluntarios = 100, jefe = "Güemes",
		texto = "La base de Güemes, gobernador de Salta, que sostiene la frontera con sus gauchos."},
	"oran": {nombre = "Orán", lado = 1, ciudad = true, lon = -64.32, lat = -23.13, zona = "frontera", voluntarios = 40,
		texto = "San Ramón de la Nueva Orán, entre el monte y la selva. Del otro lado del río empieza la zona realista de Tarija."},
	"tucuman": {nombre = "Tucumán", lado = 1, ciudad = true, lon = -65.21, lat = -26.82, zona = "retaguardia", voluntarios = 100, jefe = "Belgrano",
		texto = "Acá se declaró la independencia en julio. Belgrano rehace el Ejército del Norte en la Ciudadela."},
	"humahuaca": {nombre = "Humahuaca", lado = -1, ciudad = false, lon = -65.35, lat = -23.21, zona = "frontera", voluntarios = 15,
		texto = "El último pueblo grande antes del Alto Perú. Las avanzadas realistas de Tupiza andan cerca."},
	"tilcara": {nombre = "Tilcara", lado = -1, ciudad = false, lon = -65.39, lat = -23.58, zona = "cercana", voluntarios = 15,
		texto = "Un pueblo de la Quebrada, entre cerros de colores. El camino pasa angosto junto al río."},
	"ledesma": {nombre = "Ledesma", lado = 1, ciudad = false, lon = -64.79, lat = -23.83, zona = "cercana", voluntarios = 15,
		texto = "Un viejo fuerte y una hacienda de caña, al borde de las yungas."},
	"metan": {nombre = "Metán", lado = 1, ciudad = false, lon = -64.97, lat = -25.50, zona = "retaguardia", voluntarios = 15,
		texto = "Posta de carretas en el camino real, a mitad de viaje entre Salta y Tucumán."},
}
## De dónde a dónde, días, terreno de las peleas y por dónde pasa (longitud y latitud).
const CAMINOS := [
	{a = "humahuaca", b = "tilcara", dias = 1, terreno = "quebrada", por = [Vector2(-65.34, -23.34), Vector2(-65.36, -23.46)]},
	{a = "tilcara", b = "jujuy", dias = 2, terreno = "quebrada", por = [Vector2(-65.40, -23.72), Vector2(-65.47, -23.86), Vector2(-65.44, -24.02), Vector2(-65.37, -24.13)]},
	{a = "jujuy", b = "salta", dias = 2, terreno = "lomas", por = [Vector2(-65.29, -24.34), Vector2(-65.37, -24.47), Vector2(-65.35, -24.63)]},
	{a = "jujuy", b = "ledesma", dias = 2, terreno = "monte", por = [Vector2(-65.14, -24.27), Vector2(-64.98, -24.22), Vector2(-64.86, -24.04)]},
	{a = "ledesma", b = "oran", dias = 3, terreno = "monte", por = [Vector2(-64.66, -23.70), Vector2(-64.52, -23.52), Vector2(-64.40, -23.32)]},
	{a = "humahuaca", b = "oran", dias = 4, terreno = "quebrada", por = [Vector2(-65.17, -23.16), Vector2(-65.00, -23.22), Vector2(-64.82, -23.10), Vector2(-64.60, -23.17)]},
	{a = "salta", b = "metan", dias = 3, terreno = "lomas", por = [Vector2(-65.22, -24.80), Vector2(-65.05, -24.94), Vector2(-65.03, -25.18), Vector2(-64.93, -25.34)]},
	{a = "metan", b = "tucuman", dias = 3, terreno = "llano", por = [Vector2(-64.94, -25.80), Vector2(-65.02, -26.15), Vector2(-65.12, -26.48)]},
]
const INICIO := "jujuy"
const PLATA := 20
const FUERZA := 10  # hombres de cada una de las tres fichas del comienzo
## Cuántos hombres y unidades se pueden llevar. e.grado es el lugar en esta lista.
const GRADOS := [
	{nombre = "Sin jefe", tope = 60, fichas = 5},
	{nombre = "Capitán", tope = 170, fichas = 7},
	{nombre = "Mayor", tope = 220, fichas = 7},
	{nombre = "Teniente coronel", tope = 270, fichas = 7},
	{nombre = "Coronel", tope = 320, fichas = 7},
]
## Contratos con un general: ganar unas batallas contra GRANDE hombres o más antes de que venza el plazo.
## Cada uno cumplido es un ascenso, hasta coronel.
const ADELANTO := 600  # pesos al firmar, salvo que el anterior haya vencido
const CONTRATO := {victorias = 3, dias = 120, premio = 300}
const SEGUNDA := 100  # hasta cuántos hombres completa la tropa si el anterior venció: sin plata ni gente no se sale más del pozo
const FICHA_MIN := 5
const FICHA_MAX := 50
const PARA_JEFE := 50
const COSTO := {"I": 5, "F": 8, "C": 12, "A": 5, "G": 5}
## Caballería y cañones: solo con jefe y en las ciudades.
const DE_CIUDAD := ["C", "A"]
const BATERIA := 250  # los cañones, además de los hombres
const CANONES_MAX := 20  # hombres por batería
const CUPO := {"C": 2, "A": 1}  # unidades de cada tipo
const PAGA := 2  # pesos por hombre que tenía el rival; con 4 bastaban dos peleas para llegar a 50
const REPONE := 30  # días hasta que hay voluntarios de nuevo
const PISO := 20  # con cuántos hombres se sigue, como mínimo, después de una derrota
const PISO_JEFE := 80  # lo mismo con jefe, una vez cada REPONE días
const DESCANSO := 3
## Cansancio: batallas o días sin descansar. Una escaramuza cuenta media batalla.
const CANSADA := [3.0, 30]
const AGOTADA := [5.0, 45]
const EVENTO := {"frontera": .6, "cercana": .4, "retaguardia": .2}
const PESOS := {"bandidos": 3.0, "voluntarios": 2.0, "mal_tiempo": 2.0, "dispersos": 2.0, "saqueadores": 1.5}
const SOLO_CERCA := ["dispersos", "saqueadores"]  # no aparecen en la retaguardia
const PESOS_FRONTERA := {"ejercito": 1.5, "emboscada": 1.0}  # se suman en la frontera cuando ya hay jefe
## Cuántos son: entre de y a por cada hombre propio en pie, con piso y tope. crece: lo que sube el tope con cada ascenso.
const RIVALES := {
	"bandidos": {de = .45, a = .8, tope = 40, fichas = ["I", "F", "I"], nombre = "Bandidos", huye = .5},
	"dispersos": {de = .45, a = .8, tope = 40, fichas = ["F", "I", "F"], nombre = "Realistas dispersos", moral = 0},
	"saqueadores": {de = .7, a = 1.1, tope = 60, fichas = ["I", "F", "C"], nombre = "Saqueadores realistas"},
	"patrulla": {de = .65, a = 1.0, piso = 80, tope = 120, crece = 30, nombre = "Patrulla realista", paga = 3},
	"caravana": {de = .25, a = .4, piso = 20, tope = 40, fichas = ["I", "F", "I"], nombre = "Escolta de la caravana", paga = 6},
	"campamento": {de = .7, a = 1.0, piso = 60, tope = 140, crece = 30, nombre = "Campamento realista", paga = 3, moral = 0},
	"emboscada": {de = .7, a = 1.05, piso = 30, tope = 150, crece = 30, nombre = "Emboscada realista", paga = 3},
	"ejercito": {de = .85, a = 1.25, piso = 120, tope = 240, crece = 20, nombre = "Ejército realista", paga = 3},
}
## Unidades de los rivales que no tienen lista propia: las primeras 3 a 7, según cuántos hombres sean.
const COLUMNA := ["I", "F", "C", "I", "G", "A", "F"]
const GRANDE := 80  # desde cuántos rivales cuenta como batalla y no como escaramuza
const AGUANTE := 12  # rondas a resistir si se los espera en posición
## Expediciones: salir a buscar pelea desde una ciudad o un pueblo y volver.
const EXPEDICIONES := {
	"alrededores": {nombre = "Los alrededores", chance = .1, pesos = {"bandidos": 3.0, "dispersos": 2.0, "saqueadores": 1.5, "voluntarios": 1.0}},
	"territorio": {nombre = "Territorio realista", chance = .15, pesos = {"patrulla": 3.0, "caravana": 2.0, "campamento": 1.5, "emboscada": 1.5, "ejercito": 1.0}},
}
const TERRITORIO := {"humahuaca": "quebrada", "oran": "monte"}  # terreno del otro lado de la frontera
const CADA := 10  # días sin novedad hasta preguntar si se sigue
const VUELTA := 2
const HASTA_LA_BASE := 5  # días hasta la base del general después de una derrota
## Desde este día en territorio realista los salen a buscar: suma a la chance y multiplica los ejércitos.
const BUSCADOS := {dia = 20, chance = .05, ejercito = 4.0}
const ENCUENTRAN := .25  # chance de que descubran a la tropa escondida
## Partidas que se sabe que andan en los caminos: si pasás por ahí, te las cruzás.
const PARTIDAS := 3
const NUEVA_PARTIDA := .2  # por día

const MESES := ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]

static var ARCHIVO := "user://campania.sav"  # el guardado automático; las pruebas usan otro
const PARTIDAS_GUARDADAS := 3
static var e := {}  # la partida
static var viaje := {}  # {desde, hasta, camino, dias, evento}
static var pelea := {}  # lo que lee la batalla; vacío es la batalla del valle suelta
static var novedad := {}  # {titulo, texto} para mostrar al volver al mapa
static var dado := RandomNumberGenerator.new()


# --- Partida ---

static func nueva(nivel: String) -> void:
	e = {
		version = VERSION, nivel = nivel, dia = 0, lugar = INICIO, plata = PLATA,
		ejercito = [{tipo = "G", hombres = FUERZA}, {tipo = "I", hombres = FUERZA}, {tipo = "F", hombres = FUERZA}],
		peleas = 0.0, sin_descanso = 0, voluntarios = {}, repone = {}, partidas = [], victorias = 0, derrotas = 0, jefe = "",
		grado = 0, expedicion = {}, ayuda = -REPONE, contrato = {}, cumplidos = 0, vencido = false, carta = "",
	}
	for k: String in LUGARES:
		e.voluntarios[k] = LUGARES[k].voluntarios
	# Las dos primeras quedan a un paso de Jujuy, para que haya pelea desde el comienzo
	e.partidas.append({camino = 3, clase = "bandidos", k = .5})
	e.partidas.append({camino = 1, clase = "dispersos", k = .6})
	viaje = {}
	pelea = {}
	novedad = {}


## El archivo de cada partida: 0 es la automática y de 1 a 3, las que guarda el jugador.
static func archivo(n: int) -> String:
	return ARCHIVO if n == 0 else "%s-%d.sav" % [ARCHIVO.get_basename(), n]


## Devuelve si se pudo guardar.
static func guardar(n := 0) -> bool:
	var f := FileAccess.open(archivo(n), FileAccess.WRITE)
	if f == null:
		return false
	return f.store_var(e)


## Una línea para reconocer la partida, o "" si no hay.
static func resumen(n: int) -> String:
	var d := _leer(n)
	if d.is_empty():
		return ""
	var total := 0
	for f: Dictionary in d.ejercito:
		total += de_ficha(f)
	return "%s, %s, %d hombres" % [LUGARES[d.lugar].nombre, fecha(d.dia), total]


static func hay_guardada() -> bool:
	return not _leer(0).is_empty()


static func hay_para_cargar() -> bool:
	return range(PARTIDAS_GUARDADAS + 1).any(func(n: int): return resumen(n) != "")


static func cargar(n := 0) -> bool:
	var d := _leer(n)
	if d.is_empty():
		return false
	e = d
	viaje = {}
	pelea = {}
	novedad = {}
	if n:
		guardar()  # de acá en más, la automática sigue a esta
	return true


static func _leer(n: int) -> Dictionary:
	if not FileAccess.file_exists(archivo(n)):
		return {}
	var f := FileAccess.open(archivo(n), FileAccess.READ)
	var d: Variant = f.get_var() if f and f.get_length() > 4 else null
	if not (d is Dictionary and d.get("version") == VERSION and LUGARES.has(d.get("lugar"))):
		return {}
	if not d.has("grado"):
		# Partida de la beta anterior: ahí el general no daba plata
		d.merge({grado = 1 if d.jefe else 0, expedicion = {}, ayuda = -REPONE})
		d.plata += ADELANTO if d.jefe else 0
	if not d.has("contrato"):
		# De antes de los contratos: el que ya tenía jefe empieza el primero ahora
		d.merge({contrato = _contrato(d.jefe, d.dia) if d.jefe else {}, cumplidos = 0, vencido = false, carta = ""})
	return d


# --- Cuentas ---

## Los de una ficha, con los heridos y huidos que se reincorporan al terminar la expedición.
static func de_ficha(f: Dictionary) -> int:
	return f.hombres + f.get("fuera", 0)


static func hombres() -> int:
	var n := 0
	for f: Dictionary in e.ejercito:
		n += de_ficha(f)
	return n


## Los que pueden pelear ahora.
static func en_pie() -> int:
	var n := 0
	for f: Dictionary in e.ejercito:
		n += f.hombres
	return n


static func tope() -> int:
	return GRADOS[e.grado].tope


static func max_fichas() -> int:
	return GRADOS[e.grado].fichas


static func cuantas(tipo: String) -> int:
	return e.ejercito.filter(func(f): return f.tipo == tipo).size()


static func fecha(dia: int = e.dia) -> String:
	var t := Time.get_unix_time_from_datetime_dict({year = 1816, month = 9, day = 1, hour = 12, minute = 0, second = 0})
	var d := Time.get_date_dict_from_unix_time(t + dia * 86400)
	return "%d de %s de %d" % [d.day, MESES[d.month - 1], d.year]


## 0 descansada, 1 cansada, 2 agotada
static func cansancio() -> int:
	if e.peleas >= AGOTADA[0] or e.sin_descanso >= AGOTADA[1]:
		return 2
	return 1 if e.peleas >= CANSADA[0] or e.sin_descanso >= CANSADA[1] else 0


## Caminos que salen de un lugar: [[índice, destino], ...]
static func salidas(l: String) -> Array:
	var r := []
	for i in CAMINOS.size():
		if CAMINOS[i].a == l:
			r.append([i, CAMINOS[i].b])
		elif CAMINOS[i].b == l:
			r.append([i, CAMINOS[i].a])
	return r


static func partida_en(camino: int) -> Dictionary:
	for p: Dictionary in e.partidas:
		if p.camino == camino:
			return p
	return {}


## La zona más peligrosa de las dos puntas.
static func zona_de(camino: int) -> String:
	var a: String = LUGARES[CAMINOS[camino].a].zona
	var b: String = LUGARES[CAMINOS[camino].b].zona
	return a if EVENTO[a] >= EVENTO[b] else b


static func cuantos(p: Dictionary) -> int:
	var r: Dictionary = RIVALES[p.clase]
	return clampi(roundi(p.k * en_pie()), r.get("piso", 5), r.tope + r.get("crece", 0) * maxi(0, e.grado - 1))


## Lo que se cuenta en los pueblos, con un margen de error.
static func rumor(p: Dictionary) -> String:
	var n := cuantos(p)
	return "%s, %d a %d hombres" % [RIVALES[p.clase].nombre, maxi(4, floori(n * .8)), ceili(n * 1.2)]


# --- El tiempo ---

## Pasa días de viaje. Devuelve cuántos hombres desertaron.
static func pasar(dias: int, descansando := false) -> int:
	var se_van := 0
	for _i in dias:
		e.dia += 1
		if not descansando:
			e.sin_descanso += 1
			if cansancio() == 2 and int(e.sin_descanso) % 5 == 0:
				se_van += _desertan(ceili(en_pie() * .1))
		for k: String in e.repone.keys():
			if e.dia >= e.repone[k]:
				e.voluntarios[k] = LUGARES[k].voluntarios
				e.repone.erase(k)
		if e.contrato and e.dia > e.contrato.vence:
			e.contrato = {}
			e.vencido = true
			e.carta = "vencido"
		if e.partidas.size() < PARTIDAS and dado.randf() < NUEVA_PARTIDA:
			_nueva_partida()
	return se_van


static func _desertan(n: int) -> int:
	var fueron := 0
	for _i in n:
		var f := _la_mayor()
		if f.hombres <= FICHA_MIN:
			break
		f.hombres -= 1
		fueron += 1
	return fueron


static func _la_mayor() -> Dictionary:
	var m: Dictionary = e.ejercito[0]
	for f: Dictionary in e.ejercito:
		if f.hombres > m.hombres:
			m = f
	return m


static func _nueva_partida() -> void:
	var libres := range(CAMINOS.size()).filter(func(i: int): return partida_en(i).is_empty() and i != viaje.get("camino", -1))
	var c: int = libres[dado.randi() % libres.size()]
	var clase := "bandidos"
	if zona_de(c) != "retaguardia" and dado.randf() < .5:
		clase = "dispersos" if dado.randf() < .6 else "saqueadores"
	var r: Dictionary = RIVALES[clase]
	e.partidas.append({camino = c, clase = clase, k = dado.randf_range(r.de, r.a)})


# --- En el pueblo ---

static func descansar() -> void:
	pasar(DESCANSO, true)
	e.peleas = 0.0
	e.sin_descanso = 0


## Por qué no se pueden sumar n hombres a la ficha i, o "" si se puede.
static func traba_reclutar(tipo: String, tiene: int, n: int) -> String:
	if tipo in DE_CIUDAD and e.grado == 0:
		return "Recién con un general"
	if tipo in DE_CIUDAD and not LUGARES[e.lugar].ciudad:
		return "Solo en las ciudades"
	if hombres() + n > tope():
		return "%s podés llevar hasta %d hombres" % ["Sin jefe" if e.grado == 0 else "Con tu grado", tope()]
	var maximo := _maximo(tipo)
	if tiene + n > maximo:
		return "Hasta %d hombres por unidad" % maximo
	if e.voluntarios[e.lugar] < n:
		return "No quedan voluntarios acá"
	if e.plata < n * COSTO[tipo]:
		return "No te alcanza la plata"
	return ""


static func _pagar(tipo: String, n: int) -> void:
	e.plata -= n * COSTO[tipo]
	e.voluntarios[e.lugar] -= n
	if not e.repone.has(e.lugar):
		e.repone[e.lugar] = e.dia + REPONE


static func reclutar(i: int, n: int) -> void:
	var f: Dictionary = e.ejercito[i]
	if traba_reclutar(f.tipo, f.hombres, n) == "":
		_pagar(f.tipo, n)
		f.hombres += n


static func traba_formar(tipo: String) -> String:
	if e.ejercito.size() >= max_fichas():
		return "%s podés llevar hasta %d unidades" % ["Sin jefe" if e.grado == 0 else "Con tu grado", max_fichas()]
	if cuantas(tipo) >= CUPO.get(tipo, FICHA_MAX):
		return "Ya tenés todas las que podés llevar"
	var t := traba_reclutar(tipo, 0, FICHA_MIN)
	return "No te alcanza la plata" if t == "" and e.plata < costo_formar(tipo) else t


static func costo_formar(tipo: String) -> int:
	return FICHA_MIN * COSTO[tipo] + (BATERIA if tipo == "A" else 0)


static func formar(tipo: String) -> void:
	if traba_formar(tipo) == "":
		_pagar(tipo, FICHA_MIN)
		e.plata -= BATERIA if tipo == "A" else 0
		e.ejercito.append({tipo = tipo, hombres = FICHA_MIN})


## La siguiente ficha del mismo tipo, o -1.
static func par(i: int) -> int:
	var n: int = e.ejercito.size()
	for k in range(1, n):
		if e.ejercito[(i + k) % n].tipo == e.ejercito[i].tipo:
			return (i + k) % n
	return -1


static func puede_dividir(i: int) -> bool:
	var f: Dictionary = e.ejercito[i]
	return f.tipo != "G" and f.hombres >= FICHA_MIN * 2 and e.ejercito.size() < max_fichas() and cuantas(f.tipo) < CUPO.get(f.tipo, FICHA_MAX)


static func dividir(i: int) -> void:
	if puede_dividir(i):
		var f: Dictionary = e.ejercito[i]
		var n: int = f.hombres / 2
		f.hombres -= n
		e.ejercito.insert(i + 1, {tipo = f.tipo, hombres = n})


static func puede_juntar(i: int) -> bool:
	var j := par(i)
	return j >= 0 and e.ejercito[i].hombres + e.ejercito[j].hombres <= FICHA_MAX


static func juntar(i: int) -> void:
	if puede_juntar(i):
		var j := par(i)
		e.ejercito[mini(i, j)].hombres += e.ejercito[maxi(i, j)].hombres
		e.ejercito.remove_at(maxi(i, j))


static func puede_pasar(i: int) -> bool:
	var j := par(i)
	return j >= 0 and e.ejercito[i].hombres > FICHA_MIN and e.ejercito[j].hombres < FICHA_MAX


static func pasar_uno(i: int) -> void:
	if puede_pasar(i):
		e.ejercito[i].hombres -= 1
		e.ejercito[par(i)].hombres += 1


# --- Viajar ---

## Arranca un viaje y sortea qué pasa. viaje.evento queda vacío si no pasa nada.
static func salir(camino: int) -> void:
	var c: Dictionary = CAMINOS[camino]
	viaje = {desde = e.lugar, hasta = c.b if c.a == e.lugar else c.a, camino = camino, dias = c.dias, terreno = c.terreno, evento = {}}
	var p := partida_en(camino)
	if p:
		viaje.evento = {clase = p.clase, k = p.k, hombres = cuantos(p), conocida = true}
		return
	var zona := zona_de(camino)
	if dado.randf() >= EVENTO[zona]:
		return
	var bolsa := {}
	for k: String in PESOS:
		if zona != "retaguardia" or not k in SOLO_CERCA:
			bolsa[k] = PESOS[k]
	if zona == "frontera" and e.grado > 0:
		bolsa.merge(PESOS_FRONTERA)
	viaje.evento = _sortear_evento(bolsa)


static func _sortear_evento(bolsa: Dictionary) -> Dictionary:
	var total := 0.0
	for k: String in bolsa:
		total += bolsa[k]
	var x := dado.randf() * total
	var clase := ""
	for k: String in bolsa:
		clase = k
		x -= bolsa[k]
		if x < 0:
			break
	var ev := {clase = clase}
	if RIVALES.has(clase):
		ev.k = dado.randf_range(RIVALES[clase].de, RIVALES[clase].a)
		ev.hombres = cuantos(ev)
	if clase == "ejercito":
		ev.avistado = dado.randf() < .6
	if clase == "emboscada":
		# La caballería explora y los ve antes
		ev.descubierta = e.ejercito.any(func(f): return f.tipo == "C" and f.hombres > 0)
	return ev


## Lo que piden los bandidos para dejar pasar.
static func rescate() -> int:
	return ceili(e.plata / 5.0)


static func pagar_rescate() -> void:
	e.plata -= rescate()


static func mal_tiempo() -> void:
	viaje.dias += 1


## Suma hombres a la infantería, sin pasarse del tope. Devuelve cuántos entraron.
static func sumar_gente(n: int) -> int:
	n = clampi(n, 0, tope() - hombres())
	for i in n:
		var mejor := _con_lugar(["I"])
		if mejor.is_empty() and e.ejercito.size() < max_fichas() and n - i >= FICHA_MIN:
			mejor = {tipo = "I", hombres = 0}
			e.ejercito.append(mejor)
		if mejor.is_empty():
			mejor = _con_lugar(["G", "F", "C"])
		if mejor.is_empty():
			return i
		mejor.hombres += 1
	return n


## La ficha con menos hombres de esos tipos que todavía tenga lugar, o vacío.
static func _con_lugar(tipos: Array) -> Dictionary:
	var mejor := {}
	for f: Dictionary in e.ejercito:
		if f.tipo in tipos and de_ficha(f) < FICHA_MAX and (mejor.is_empty() or de_ficha(f) < de_ficha(mejor)):
			mejor = f
	return mejor


## Termina el viaje en su destino, o donde empezó. Devuelve los que desertaron en el camino.
static func llegar(donde := "") -> int:
	var se_van := pasar(viaje.dias)
	e.lugar = donde if donde else viaje.hasta
	viaje = {}
	e.expedicion = {}
	_reincorporar()
	guardar()
	return se_van


## Los heridos y los huidos vuelven a sus unidades.
static func _reincorporar() -> void:
	for f: Dictionary in e.ejercito:
		f.hombres = de_ficha(f)
		f.erase("fuera")


# --- Expediciones ---

## Las zonas a las que se puede salir desde acá.
static func zonas_de_expedicion() -> Array:
	match LUGARES[e.lugar].zona:
		"frontera": return ["alrededores", "territorio"]
		"cercana": return ["alrededores"]
	return []


static func traba_expedicion(zona: String) -> String:
	return "Recién con un general" if zona == "territorio" and e.grado == 0 else ""


static func salir_expedicion(zona: String) -> void:
	if zona in zonas_de_expedicion() and traba_expedicion(zona) == "":
		e.expedicion = {zona = zona, dias = 0, avisado = e.sin_descanso >= CANSADA[1]}
		viaje = {}


static func _chance() -> float:
	var x: Dictionary = e.expedicion
	return EXPEDICIONES[x.zona].chance + (BUSCADOS.chance if _buscados() else 0.0)


static func _buscados() -> bool:
	return e.expedicion.zona == "territorio" and e.expedicion.dias >= BUSCADOS.dia


## Pasan los días hasta que ocurre algo, empieza el desgaste o se cumplen diez sin novedad.
## Devuelve {dias, desertores, desgaste}; si hubo un evento queda en viaje.evento.
static func avanzar() -> Dictionary:
	var x: Dictionary = e.expedicion
	var r := {dias = 0, desertores = 0, desgaste = false}
	viaje = {}
	while r.dias < CADA:
		r.desertores += pasar(1)
		r.dias += 1
		x.dias += 1
		if dado.randf() < _chance():
			var bolsa: Dictionary = EXPEDICIONES[x.zona].pesos.duplicate()
			if _buscados():
				bolsa.ejercito *= BUSCADOS.ejercito
			var t: String = TERRITORIO[e.lugar] if x.zona == "territorio" else ""
			if t == "":
				var l := salidas(e.lugar)
				t = CAMINOS[l[dado.randi() % l.size()][0]].terreno
			viaje = {desde = e.lugar, hasta = e.lugar, dias = VUELTA, terreno = t, evento = _sortear_evento(bolsa)}
			break
		if not x.avisado and e.sin_descanso >= CANSADA[1]:
			x.avisado = true
			r.desgaste = true
			break
	return r


## Termina la expedición. Devuelve los que desertaron en la vuelta.
static func volver() -> int:
	viaje = {desde = e.lugar, hasta = e.lugar, dias = VUELTA, evento = {}}
	return llegar()


## Pierde un día escondida. Devuelve los que desertaron; si la descubren, el ejército deja de estar avistado.
static func esconderse() -> int:
	var se_van := pasar(1)
	if not e.expedicion.is_empty():
		e.expedicion.dias += 1
	if dado.randf() < ENCUENTRAN:
		viaje.evento.avistado = false
	return se_van


## Solo una tropa mucho más chica se escurre cuando ya la vieron.
static func puede_escapar() -> bool:
	return en_pie() * 2 < viaje.evento.hombres


static func paga(ev: Dictionary) -> int:
	return RIVALES[ev.clase].get("paga", PAGA) * ev.hombres


# --- Pelear ---

## Reparte n hombres en fichas: parejo entre 1 y 3 los grupos chicos, y según el tipo las columnas.
static func fichas_rivales(clase: String, n: int) -> Array:
	var r := []
	if RIVALES[clase].has("fichas"):
		var c := 1 if n < 10 else (2 if n < 20 else 3)
		for i in c:
			r.append({tipo = RIVALES[clase].fichas[i], hombres = n / c + (1 if i < n % c else 0)})
		return r
	var cuantas_son := 3 if n < 60 else (4 if n < 90 else (5 if n < 120 else (6 if n < 170 else 7)))
	var total := 0.0
	for t: String in COLUMNA.slice(0, cuantas_son):
		total += Reglas.TIPOS[t].hombres
	var faltan := n
	for t: String in COLUMNA.slice(0, cuantas_son):
		r.append({tipo = t, hombres = floori(n * Reglas.TIPOS[t].hombres / total)})
		faltan -= r[-1].hombres
	r[0].hombres += faltan
	# Los que no entran en una unidad pasan a la más chica que tenga lugar
	for f: Dictionary in r:
		while f.hombres > _maximo(f.tipo):
			var libres := r.filter(func(o): return o.hombres < _maximo(o.tipo))
			if libres.is_empty():
				break
			var menor: Dictionary = libres[0]
			for o: Dictionary in libres:
				if o.hombres < menor.hombres:
					menor = o
			f.hombres -= 1
			menor.hombres += 1
	return r


static func _maximo(tipo: String) -> int:
	return CANONES_MAX if tipo == "A" else FICHA_MAX


## Deja lista la pelea del evento para que la lea la batalla. Con esperar, se los recibe en posición:
## ellos juegan primero y alcanza con resistir unas rondas.
static func preparar_pelea(esperar := false) -> void:
	var ev: Dictionary = viaje.evento
	var r: Dictionary = RIVALES[ev.clase]
	var indices := range(e.ejercito.size()).filter(func(i: int): return e.ejercito[i].hombres > 0)
	var propias := indices.map(func(i: int): return {tipo = e.ejercito[i].tipo, hombres = e.ejercito[i].hombres})
	var rivales := fichas_rivales(ev.clase, ev.hombres)
	var grande: bool = propias.size() + rivales.size() > 10 or ev.hombres >= GRANDE
	var emboscada: bool = ev.clase == "emboscada" and not ev.descubierta
	pelea = {
		clase = ev.clase, titulo = "Emboscada" if emboscada else ("Batalla" if ev.hombres >= GRANDE else "Escaramuza"),
		campo = _sortear_campo(viaje.terreno, grande), nivel = e.nivel, cansados = cansancio() > 0,
		propias = propias, rivales = rivales, indices = indices, moral = r.get("moral", 1), huye = r.get("huye", Reglas.HUYE),
		emboscada = emboscada, descuidados = ev.clase == "campamento", aguante = AGUANTE if esperar else 0,
		estilo = "lanzado" if esperar or emboscada else "equilibrado",
	}


## Un campo distinto de los dos últimos de ese terreno, a veces en espejo y a cualquier hora del día.
static func _sortear_campo(terreno: String, grande := false) -> Dictionary:
	if not e.has("campos"):
		e.campos = {}
	var cuales: Array = (Reglas.BATALLAS if grande else Reglas.ESCARAMUZAS)[terreno]
	var clave := terreno + (" grande" if grande else "")
	var usados: Array = e.campos.get(clave, [])
	var libres := range(cuales.size()).filter(func(i: int): return not i in usados)
	var cual: int = libres[dado.randi() % libres.size()]
	e.campos[clave] = (usados + [cual]).slice(-mini(2, cuales.size() - 1))
	return {terreno = terreno, grande = grande, cual = cual, espejo = dado.randf() < .5, hora = ["mañana", "mediodía", "tarde"][dado.randi() % 3]}


static func preparar_prologo(nivel: String) -> void:
	pelea = {prologo = true, nivel = nivel}


## como: gana, pierde o retirada. filas: por cada ficha propia que peleó, en orden, {pie, huidos, caidos}.
## aguanto: ganó por resistir en posición, así que hay menos botín.
static func cerrar_pelea(como: String, filas: Array, aguanto := false) -> void:
	var ev: Dictionary = viaje.evento
	var sigue: bool = not e.expedicion.is_empty() and como == "gana"
	var antes := hombres()
	var peleaban := en_pie()
	var parte := .5 if como == "gana" else .25
	var pie := 0
	var huidos := 0
	var curados := 0
	var artilleros := 0
	var sin_canones := false
	for i in filas.size():
		var x: Dictionary = filas[i]
		var f: Dictionary = e.ejercito[pelea.indices[i]]
		var vuelven := roundi(x.caidos * parte) if como == "gana" else floori(x.caidos * parte)
		pie += x.pie
		huidos += x.huidos
		curados += vuelven
		if f.tipo == "A" and (x.pie == 0 or como == "pierde"):
			# La batería queda en el campo y los artilleros pasan a la infantería
			sin_canones = true
			artilleros = x.pie + x.huidos + vuelven + f.get("fuera", 0)
			f.hombres = 0
			f.erase("fuera")
			continue
		f.hombres = x.pie
		f.fuera = f.get("fuera", 0) + x.huidos + vuelven
	if not sigue:
		_reincorporar()
	_acomodar()
	if artilleros:
		var en_pie_antes: Array = e.ejercito.map(func(f): return f.hombres)
		sumar_gente(artilleros)
		if sigue:
			# Los que se sumaron están heridos o dispersos: pelean recién al volver
			for i: int in e.ejercito.size():
				var f: Dictionary = e.ejercito[i]
				var estaban: int = en_pie_antes[i] if i < en_pie_antes.size() else 0
				f.fuera = f.get("fuera", 0) + f.hombres - estaban
				f.hombres = estaban
	var perdidos := antes - hombres()
	e.peleas += 1.0 if ev.hombres >= GRANDE else .5
	var t := "Quedaron en pie [b]%d[/b] de %d hombres. " % [pie, peleaban]
	if huidos:
		t += "%s [b]%d[/b] que habían huido. " % ["Se juntaron" if sigue else "Volvieron", huidos]
	if curados:
		t += "%s [b]%d[/b] heridos. " % ["Se van a curar" if sigue else "Se curaron", curados]
	t += "Perdiste [b]%d[/b]." % perdidos if perdidos > 0 else "No perdiste a nadie."
	if sigue and huidos + curados:
		t += " Los heridos y los que huyeron pelean de nuevo recién cuando vuelvas de la expedición."
	if sin_canones:
		t += "\n\nPerdiste los cañones: los artilleros que quedan pasan a la infantería."
	var destino: String = viaje.hasta
	if como == "gana":
		e.victorias += 1
		var cobra := paga(ev) / (2 if aguanto else 1)
		e.plata += cobra
		t += "\n\n%s: [b]%d pesos[/b]." % ["Se retiraron y dejaron parte del botín" if aguanto else "Botín", cobra]
		if ev.clase == "saqueadores":
			var n := sumar_gente(3)
			if n:
				t += " Del pueblo que defendiste se te suman [b]%d[/b] voluntarios." % n
		if cuenta(ev):
			t += "\n\n" + _sumar_victoria()
	else:
		destino = viaje.desde
		e.derrotas += int(como == "pierde")
		if como == "pierde" and e.jefe:
			destino = base()
			if destino != viaje.desde:
				viaje.dias = HASTA_LA_BASE
	if como != "retirada" and viaje.has("camino"):
		# Vencidos o vencedores, no se quedan esperando en el mismo camino
		var p := partida_en(viaje.camino)
		e.partidas.erase(p)
	if como == "pierde":
		var ayuda: bool = e.jefe != "" and e.dia - e.ayuda >= REPONE
		var n := sumar_gente((PISO_JEFE if ayuda else PISO) - hombres())
		if n and ayuda:
			e.ayuda = e.dia
			t += "\n\n%s te completa la tropa con [b]%d[/b] hombres de infantería." % [e.jefe, n]
		elif n:
			t += "\n\nTe habían quedado muy pocos: se te suman [b]%d[/b] vecinos, sin cobrar." % n
	if sigue:
		viaje = {}
	else:
		var en_expedicion: bool = not e.expedicion.is_empty()
		var se_van := llegar(destino)
		if se_van:
			t += "\n\nLa tropa está agotada: desertaron [b]%d[/b]." % se_van
		t += "\n\n%s %s%s." % ["Seguiste viaje hasta" if como == "gana" else "Volviste a", LUGARES[destino].nombre, " y terminó la expedición" if en_expedicion else ""]
	novedad = {titulo = _titulo(como, ev, aguanto), texto = t}
	pelea = {}
	guardar()


static func _titulo(como: String, ev: Dictionary, aguanto: bool) -> String:
	if como == "retirada":
		return "Te retiraste"
	if aguanto:
		return "Resististe"
	if como == "gana":
		return {"bandidos": "Venciste a los bandidos", "dispersos": "Venciste a los realistas dispersos", "saqueadores": "Venciste a los saqueadores realistas",
			"patrulla": "Venciste a la patrulla", "caravana": "La caravana es tuya", "campamento": "Tomaste el campamento", "emboscada": "Saliste de la emboscada", "ejercito": "Venciste al ejército realista"}[ev.clase]
	return {"bandidos": "Los bandidos te vencieron", "caravana": "La escolta te venció", "patrulla": "La patrulla te venció"}.get(ev.clase, "Los realistas te vencieron")


## Donde está el general del jugador.
static func base() -> String:
	for k: String in LUGARES:
		if LUGARES[k].get("jefe", "") == e.jefe:
			return k
	return e.lugar


## Saca las fichas vacías y le asegura al jugador una escolta en pie.
static func _acomodar() -> void:
	var g: Dictionary = e.ejercito.filter(func(f): return f.tipo == "G")[0]
	while g.hombres < FICHA_MIN:
		if g.get("fuera", 0) > 0:
			g.fuera -= 1
		else:
			var m := _la_mayor()
			if m.tipo == "G" or m.hombres < 1:
				# Nadie más en pie: se levanta un herido de otra unidad
				var otras: Array = e.ejercito.filter(func(f): return f.get("fuera", 0) > 0)
				if otras.is_empty():
					g.hombres = FICHA_MIN
					break
				otras[0].fuera -= 1
			else:
				m.hombres -= 1
		g.hombres += 1
	e.ejercito = e.ejercito.filter(func(f): return de_ficha(f) > 0)


# --- El general ---

static func traba_jefe() -> String:
	return "" if hombres() >= PARA_JEFE else "Necesitás %d hombres" % PARA_JEFE


static func _contrato(con: String, dia: int) -> Dictionary:
	return {jefe = con, victorias = 0, vence = dia + CONTRATO.dias}


## El general de acá con el que se puede firmar ahora, o "". Mientras corre un contrato no se cambia de jefe.
static func puede_firmar() -> String:
	return LUGARES[e.lugar].get("jefe", "") if e.contrato.is_empty() else ""


## Lo que se cobra al firmar: nada si el contrato anterior venció sin cumplirse.
static func adelanto() -> int:
	return 0 if e.vencido else ADELANTO


## Los hombres de infantería que da el general al firmar de nuevo después de un contrato vencido.
static func refuerzo() -> int:
	return maxi(0, SEGUNDA - hombres()) if e.vencido else 0


## Firma con el general de acá. La primera vez, además, da el grado de capitán.
static func firmar() -> void:
	var con := puede_firmar()
	if con == "" or (e.jefe == "" and traba_jefe()):
		return
	e.jefe = con
	e.grado = maxi(e.grado, 1)
	e.plata += adelanto()
	sumar_gente(refuerzo())
	e.contrato = _contrato(con, e.dia)
	guardar()


static func quedan() -> int:
	return e.contrato.vence - e.dia


## Si ganarle a este rival suma para el contrato.
static func cuenta(ev: Dictionary) -> bool:
	return not e.contrato.is_empty() and ev.get("hombres", 0) >= GRANDE


## Anota una victoria del contrato y, si era la última, da el premio y el ascenso. Devuelve qué decir.
static func _sumar_victoria() -> String:
	var c: Dictionary = e.contrato
	c.victorias += 1
	if c.victorias < CONTRATO.victorias:
		return "Contrato con %s: llevás [b]%d de %d[/b] victorias." % [c.jefe, c.victorias, CONTRATO.victorias]
	e.contrato = {}
	e.vencido = false
	e.cumplidos += 1
	e.plata += CONTRATO.premio
	e.carta = "ascenso" if e.grado < GRADOS.size() - 1 else "cumplido"
	e.grado = mini(e.grado + 1, GRADOS.size() - 1)
	return "[b]Cumpliste el contrato con %s.[/b]" % c.jefe


## La noticia del contrato que falta mostrar: ascenso, cumplido, vencido o "". Se lee una sola vez.
static func leer_carta() -> String:
	var c: String = e.carta
	if c:
		e.carta = ""
		guardar()
	return c
