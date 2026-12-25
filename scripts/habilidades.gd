extends RefCounted
## El árbol de habilidades del general: cinco. Se aprenden gastando la experiencia que dan los combates.
## Los efectos de batalla están en reglas.gd (ordenar, radio y montar).

## Experiencia por combate: un punto por cada hombre que tenía el rival, y más si se peleó por una ciudad.
## Si no se gana, la mitad de las bajas que se le hicieron.
const POR_CIUDAD := 1.5
const POR_RESISTIR := .5  # ganar aguantando en posición, igual que el botín
## Lo que reciben las partidas guardadas de antes de las habilidades, por cada victoria.
const POR_VICTORIA_VIEJA := 60
## Lo que costaban las diez del árbol anterior: se devuelve al cargar una partida de entonces.
const COSTO_VIEJO := {"arenga": 50, "voz": 200, "cirujano": 200, "descarga": 400, "carga": 400, "firmes": 400, "veteranos": 400, "redoblado": 800, "otra": 800, "leyenda": 800}

const RADIO_VOZ := 3  # casillas a las que llega el general con Voz de mando
const MONTADO := {choque = 8, pasos = 3}  # el general con su séquito a caballo

## desde: alcanza con tener una de esas. orden: si se usa en la batalla; las demás valen siempre.
const TODAS := {
	"arenga": {nombre = "Arenga", nivel = 0, fila = .5, costo = 100, desde = [], orden = true, grito = "¡Viva la patria!",
		texto = "Sube un nivel la moral del general y de las unidades a 3 casillas o menos."},
	"sequito": {nombre = "Séquito a caballo", nivel = 1, fila = 0.0, costo = 300, desde = ["arenga"],
		texto = "Tu unidad pasa a ser caballería: más choque y un movimiento más. En el bosque pelea mal."},
	"voz": {nombre = "Voz de mando", nivel = 1, fila = 1.0, costo = 300, desde = ["arenga"],
		texto = "El general da su punto a las unidades que tiene hasta 3 casillas, en vez de 2."},
	"ataque": {nombre = "¡Al ataque!", nivel = 2, fila = .5, costo = 600, desde = ["sequito", "voz"], orden = true, grito = "¡Al ataque!",
		texto = "Por este turno, todas tus unidades suman 2 puntos al disparar y al cargar."},
	"otra": {nombre = "Una vez más", nivel = 3, fila = .5, costo = 1000, desde = ["ataque"], orden = true, grito = "¡Una vez más!",
		texto = "La unidad elegida, que ya atacó, puede volver a mover y atacar en este turno."},
}


static func costo(cual: String) -> int:
	return TODAS[cual].costo


## Las que se usan en la batalla, en el orden del árbol.
static func ordenes(tiene: Array) -> Array:
	return TODAS.keys().filter(func(k: String): return k in tiene and TODAS[k].has("orden"))


static func abierta(cual: String, tiene: Array) -> bool:
	var d: Array = TODAS[cual].desde
	return d.is_empty() or d.any(func(k: String): return k in tiene)


## Por qué no se puede aprender, o "" si se puede.
static func traba(cual: String, tiene: Array, experiencia: int) -> String:
	if cual in tiene:
		return "Ya la aprendiste"
	if not abierta(cual, tiene):
		return "Primero hay que aprender %s" % " o ".join(TODAS[cual].desde.map(func(k: String): return TODAS[k].nombre))
	var falta := costo(cual) - experiencia
	return "Te faltan %d puntos de experiencia" % falta if falta > 0 else ""


static func puede_alguna(tiene: Array, experiencia: int) -> bool:
	return TODAS.keys().any(func(k: String): return traba(k, tiene, experiencia) == "")


## ciudad: se peleó por una ciudad. bajas: la mitad de las que se le hicieron al rival.
static func experiencia(como: String, rivales: int, bajas: int, ciudad := false, aguanto := false) -> int:
	if como != "gana":
		return clampi(bajas, 0, rivales)
	return roundi(rivales * (POR_CIUDAD if ciudad else (POR_RESISTIR if aguanto else 1.0)))
