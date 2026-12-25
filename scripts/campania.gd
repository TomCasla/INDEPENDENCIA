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
const TOPE := 60  # hombres que se pueden llevar sin jefe
const FICHAS := 5
const FICHA_MIN := 5
const FICHA_MAX := 50
const PARA_JEFE := 50
const COSTO := {"I": 5, "F": 8, "G": 5}
const PAGA := 2  # pesos por hombre que tenía el rival; con 4 bastaban dos peleas para llegar a 50
const REPONE := 30  # días hasta que hay voluntarios de nuevo
const PISO := 20  # con cuántos hombres se sigue, como mínimo, después de una derrota
const DESCANSO := 3
## Cansancio: batallas o días sin descansar. Una escaramuza cuenta media batalla.
const CANSADA := [3.0, 30]
const AGOTADA := [5.0, 45]
const EVENTO := {"frontera": .6, "cercana": .4, "retaguardia": .2}
const PESOS := {"bandidos": 3.0, "voluntarios": 2.0, "mal_tiempo": 2.0, "dispersos": 2.0, "saqueadores": 1.5}
const SOLO_CERCA := ["dispersos", "saqueadores"]  # no aparecen en la retaguardia
const RIVALES := {
	"bandidos": {de = .45, a = .8, tope = 40, fichas = ["I", "F", "I"], nombre = "Bandidos"},
	"dispersos": {de = .45, a = .8, tope = 40, fichas = ["F", "I", "F"], nombre = "Realistas dispersos"},
	"saqueadores": {de = .7, a = 1.1, tope = 60, fichas = ["I", "F", "C"], nombre = "Saqueadores realistas"},
}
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
		total += f.hombres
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
	return d if d is Dictionary and d.get("version") == VERSION and LUGARES.has(d.get("lugar")) else {}


# --- Cuentas ---

static func hombres() -> int:
	var n := 0
	for f: Dictionary in e.ejercito:
		n += f.hombres
	return n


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
	return clampi(roundi(p.k * hombres()), 5, RIVALES[p.clase].tope)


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
				se_van += _desertan(ceili(hombres() * .1))
		for k: String in e.repone.keys():
			if e.dia >= e.repone[k]:
				e.voluntarios[k] = LUGARES[k].voluntarios
				e.repone.erase(k)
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
	if hombres() + n > TOPE:
		return "Sin jefe podés llevar hasta %d hombres" % TOPE
	if tiene + n > FICHA_MAX:
		return "Hasta %d hombres por unidad" % FICHA_MAX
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
	if e.ejercito.size() >= FICHAS:
		return "Sin jefe podés llevar hasta %d unidades" % FICHAS
	return traba_reclutar(tipo, 0, FICHA_MIN)


static func formar(tipo: String) -> void:
	if traba_formar(tipo) == "":
		_pagar(tipo, FICHA_MIN)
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
	return f.tipo != "G" and f.hombres >= FICHA_MIN * 2 and e.ejercito.size() < FICHAS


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
	viaje = {desde = e.lugar, hasta = c.b if c.a == e.lugar else c.a, camino = camino, dias = c.dias, evento = {}}
	var p := partida_en(camino)
	if p:
		viaje.evento = {clase = p.clase, k = p.k, hombres = cuantos(p), conocida = true}
		return
	var zona := zona_de(camino)
	if dado.randf() >= EVENTO[zona]:
		return
	var bolsa := {}
	var total := 0.0
	for k: String in PESOS:
		if zona != "retaguardia" or not k in SOLO_CERCA:
			bolsa[k] = PESOS[k]
			total += PESOS[k]
	var x := dado.randf() * total
	var clase := ""
	for k: String in bolsa:
		clase = k
		x -= bolsa[k]
		if x < 0:
			break
	viaje.evento = {clase = clase}
	if RIVALES.has(clase):
		viaje.evento.k = dado.randf_range(RIVALES[clase].de, RIVALES[clase].a)
		viaje.evento.hombres = cuantos(viaje.evento)


## Lo que piden los bandidos para dejar pasar.
static func rescate() -> int:
	return ceili(e.plata / 5.0)


static func pagar_rescate() -> void:
	e.plata -= rescate()


static func mal_tiempo() -> void:
	viaje.dias += 1


## Suma voluntarios a la infantería, sin pasarse del tope. Devuelve cuántos entraron.
static func sumar_gente(n: int) -> int:
	n = clampi(n, 0, TOPE - hombres())
	var mejor := {}
	for f: Dictionary in e.ejercito:
		if f.tipo == "I" and f.hombres + n <= FICHA_MAX and (mejor.is_empty() or f.hombres < mejor.hombres):
			mejor = f
	if n == 0:
		return 0
	if mejor.is_empty():
		if e.ejercito.size() >= FICHAS or n < FICHA_MIN:
			mejor = e.ejercito[0]
		else:
			mejor = {tipo = "I", hombres = 0}
			e.ejercito.append(mejor)
	mejor.hombres += n
	return n


## Termina el viaje en su destino, o donde empezó. Devuelve los que desertaron en el camino.
static func llegar(donde := "") -> int:
	var se_van := pasar(viaje.dias)
	e.lugar = donde if donde else viaje.hasta
	viaje = {}
	guardar()
	return se_van


# --- Pelear ---

## Reparte n hombres en 1 a 3 fichas.
static func fichas_rivales(clase: String, n: int) -> Array:
	var c := 1 if n < 10 else (2 if n < 20 else 3)
	var r := []
	for i in c:
		r.append({tipo = RIVALES[clase].fichas[i], hombres = n / c + (1 if i < n % c else 0)})
	return r


## Deja lista la escaramuza del evento para que la lea la batalla.
static func preparar_pelea() -> void:
	var ev: Dictionary = viaje.evento
	pelea = {
		clase = ev.clase, titulo = "Escaramuza", campo = _sortear_campo(CAMINOS[viaje.camino].terreno), nivel = e.nivel, cansados = cansancio() > 0,
		propias = e.ejercito.duplicate(true), rivales = fichas_rivales(ev.clase, ev.hombres),
	}


## Un campo distinto de los dos últimos de ese terreno, a veces en espejo y a cualquier hora del día.
static func _sortear_campo(terreno: String) -> Dictionary:
	if not e.has("campos"):
		e.campos = {}
	var usados: Array = e.campos.get(terreno, [])
	var libres := range(Reglas.ESCARAMUZAS[terreno].size()).filter(func(i: int): return not i in usados)
	var cual: int = libres[dado.randi() % libres.size()]
	e.campos[terreno] = (usados + [cual]).slice(-2)
	return {terreno = terreno, cual = cual, espejo = dado.randf() < .5, hora = ["mañana", "mediodía", "tarde"][dado.randi() % 3]}


static func preparar_prologo(nivel: String) -> void:
	pelea = {prologo = true, nivel = nivel}


## como: gana, pierde o retirada. filas: por cada ficha propia, en orden, {pie, huidos, caidos}.
static func cerrar_pelea(como: String, filas: Array) -> void:
	var antes := hombres()
	var parte := .5 if como == "gana" else .25
	var pie := 0
	var huidos := 0
	var curados := 0
	for i in filas.size():
		var x: Dictionary = filas[i]
		var vuelven := roundi(x.caidos * parte) if como == "gana" else floori(x.caidos * parte)
		e.ejercito[i].hombres = x.pie + x.huidos + vuelven
		pie += x.pie
		huidos += x.huidos
		curados += vuelven
	var perdidos := antes - hombres()
	e.peleas += .5
	var ev: Dictionary = viaje.evento
	var ellos: String = RIVALES[ev.clase].nombre.to_lower()
	var t := "Quedaron en pie [b]%d[/b] de %d hombres. " % [pie, antes]
	if huidos:
		t += "Volvieron [b]%d[/b] que habían huido. " % huidos
	if curados:
		t += "Se curaron [b]%d[/b] heridos. " % curados
	t += "Perdiste [b]%d[/b]." % perdidos if perdidos else "No perdiste a nadie."
	var destino: String = viaje.hasta
	if como == "gana":
		e.victorias += 1
		var paga: int = PAGA * ev.hombres
		e.plata += paga
		t += "\n\nBotín: [b]%d pesos[/b]." % paga
		if ev.clase == "saqueadores":
			var n := sumar_gente(3)
			if n:
				t += " Del pueblo que defendiste se te suman [b]%d[/b] voluntarios." % n
	else:
		destino = viaje.desde
		e.derrotas += int(como == "pierde")
	if como != "retirada":
		# Vencidos o vencedores, no se quedan esperando en el mismo camino
		var p := partida_en(viaje.camino)
		e.partidas.erase(p)
	_acomodar()
	if como == "pierde" and hombres() < PISO:
		var n := PISO - hombres()
		sumar_gente(n)
		t += "\n\nTe habían quedado muy pocos: se te suman [b]%d[/b] vecinos, sin cobrar." % n
	var se_van := llegar(destino)
	if se_van:
		t += "\n\nLa tropa está agotada: desertaron [b]%d[/b]." % se_van
	t += "\n\n%s %s." % ["Seguiste viaje hasta" if como == "gana" else "Volviste a", LUGARES[destino].nombre]
	novedad = {titulo = {"gana": "Venciste a los " + ellos, "pierde": "Los " + ellos + " te vencieron", "retirada": "Te retiraste"}[como], texto = t}
	pelea = {}
	guardar()


## Saca las fichas vacías y le asegura al jugador una escolta.
static func _acomodar() -> void:
	var g: Dictionary = e.ejercito.filter(func(f): return f.tipo == "G")[0]
	while g.hombres < FICHA_MIN:
		var m := _la_mayor()
		if m == g or m.hombres < 1:
			g.hombres = FICHA_MIN
			break
		m.hombres -= 1
		g.hombres += 1
	e.ejercito = e.ejercito.filter(func(f): return f.hombres > 0)


# --- El general ---

static func traba_jefe() -> String:
	return "" if hombres() >= PARA_JEFE else "Necesitás %d hombres" % PARA_JEFE


static func presentarse() -> void:
	e.jefe = LUGARES[e.lugar].jefe
	guardar()
