extends RefCounted
## El árbol de habilidades del general: diez, en cuatro niveles de 1, 2, 4 y 3. Se aprenden gastando la
## experiencia que dan los combates. Los efectos de batalla están en reglas.gd (ordenar y las pasivas de armar).

const COSTO := [50, 200, 400, 800]  # por nivel
## Experiencia por combate: un punto por cada hombre que tenía el rival, y más si se peleó por una ciudad.
## Si no se gana, la mitad de las bajas que se le hicieron.
const POR_CIUDAD := 1.5
const POR_RESISTIR := .5  # ganar aguantando en posición, igual que el botín
## Lo que reciben las partidas guardadas de antes de las habilidades, por cada victoria.
const POR_VICTORIA_VIEJA := 60

const RADIO_VOZ := 3  # casillas a las que llega el general con Voz de mando
const HUYE_VETERANOS := .15
const CURA := {"gana": .7, "pierde": .4}  # parte de los caídos que se recupera con el cirujano

## desde: alcanza con tener una de esas. orden: si se usa en la batalla; las demás valen siempre.
const TODAS := {
	"arenga": {nombre = "Arenga", nivel = 0, fila = 1.5, desde = [], orden = true, grito = "¡Viva la patria!",
		texto = "Sube un nivel la moral del general y de las unidades a 3 casillas o menos."},
	"voz": {nombre = "Voz de mando", nivel = 1, fila = .5, desde = ["arenga"],
		texto = "El general da su punto a las unidades que tiene hasta 3 casillas, en vez de 2."},
	"cirujano": {nombre = "Cirujano de campaña", nivel = 1, fila = 2.5, desde = ["arenga"],
		texto = "Si ganás se curan 7 de cada 10 caídos, en vez de 5. Si no, 4 en vez de 2 o 3."},
	"descarga": {nombre = "Descarga cerrada", nivel = 2, fila = 0.0, desde = ["voz"], orden = true, grito = "¡Fuego!",
		texto = "Por este turno, fusileros y cañones suman 2 puntos al disparar."},
	"carga": {nombre = "A la carga", nivel = 2, fila = 1.0, desde = ["voz"], orden = true, grito = "¡A la carga!",
		texto = "Por este turno, todas tus unidades suman 2 puntos al cargar."},
	"firmes": {nombre = "Ni un paso atrás", nivel = 2, fila = 2.0, desde = ["cirujano"], orden = true, grito = "¡Ni un paso atrás!",
		texto = "Hasta tu próximo turno, todas tus unidades suman 2 puntos de defensa."},
	"veteranos": {nombre = "Veteranos", nivel = 2, fila = 3.0, desde = ["cirujano"],
		texto = "Tus unidades huyen con menos del 15% de sus hombres, en vez del 25%."},
	"redoblado": {nombre = "Paso redoblado", nivel = 3, fila = .5, desde = ["descarga", "carga"], orden = true, grito = "¡Paso redoblado!",
		texto = "Por este turno, todas tus unidades tienen un movimiento más."},
	"otra": {nombre = "Una vez más", nivel = 3, fila = 1.5, desde = ["carga", "firmes"], orden = true, grito = "¡Una vez más!",
		texto = "La unidad elegida, que ya atacó, puede volver a mover y atacar en este turno."},
	"leyenda": {nombre = "Leyenda del norte", nivel = 3, fila = 2.5, desde = ["firmes", "veteranos"],
		texto = "Vos y tu infantería empiezan con la moral alta, o normal si hay cansancio."},
}


static func costo(cual: String) -> int:
	return COSTO[TODAS[cual].nivel]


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
