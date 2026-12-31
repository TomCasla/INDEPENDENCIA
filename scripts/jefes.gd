extends RefCounted
## La memoria de los jefes del rey. e.rencor guarda, por cada uno: {perdio, gano, con, lugar, dia, canje, libre}.
## perdio: veces que lo venciste. gano: veces que te venció. con: con qué lo venciste la última vez (I, F, C, A o G).
## ultima: "perdio" o "gano". canje: si lo devolviste a cambio de algo. libre: desde qué día puede volver a mandar.

const POR_VICTORIA := 20  # hombres que suma por cada vez que te venció
const GRADOS := ["brigadier", "mariscal de campo", "teniente general"]
const DINERO := 350
const SOLDADOS := 20
const VUELVE := 30  # días hasta que manda de nuevo, si lo canjeaste
const PRESO := 150
## Cómo se prepara contra lo que lo venció. cambia: [un tipo de unidad, por cuál]. contra: el don de sus unidades (ver Reglas.puntos).
const APRENDE := {
	"C": {cambia = ["C", "I"], contra = "contra_C", dice = "más infantería, que sabe esperar a la caballería (+1 de defensa contra ella)"},
	"G": {cambia = ["C", "I"], contra = "contra_C", dice = "más infantería, que sabe esperar a la caballería (+1 de defensa contra ella)"},
	"F": {cambia = ["F", "C"], contra = "contra_F", dice = "más caballería, y su gente se cubre mejor de los tiros (+1 de defensa)"},
	"A": {cambia = ["F", "C"], contra = "contra_F", dice = "más caballería, y su gente se cubre mejor de los tiros (+1 de defensa)"},
	"I": {cambia = ["C", "F"], contra = "contra_I", dice = "más fusileros, y su gente espera firme a la infantería (+1 de defensa contra ella)"},
}
const FRASES := {
	"nuevo": {"Olañeta": "¿Ese es el del valle? Pensé que era más alto.", "La Serna": "Me hablaron de usted en Lima. Espero que exageraran.", "Valdés": "Marchamos toda la noche para conocerlo. No nos haga perder el viaje."},
	"C": {"Olañeta": "En {l} me corrió con caballos. Hoy traje bayonetas para todos.", "La Serna": "Sus jinetes de {l} fueron admirables. No van a serlo dos veces.", "Valdés": "Desde lo de {l} mi infantería practica el cuadro hasta dormida."},
	"F": {"Olañeta": "En {l} me fusiló de lejos. Hoy no le voy a dar tiempo de cargar.", "La Serna": "Buena puntería, la de {l}. Esta vez llegamos antes del segundo tiro.", "Valdés": "Todavía tengo el sombrero agujereado de {l}. Traje caballería para agradecérselo."},
	"I": {"Olañeta": "En {l} se me vinieron encima a pie. Hoy los espero con fusiles.", "La Serna": "Su infantería de {l} empuja como la francesa. Aprendí a no dejarla llegar.", "Valdés": "En {l} me empujaron cuesta abajo. Hoy elegí yo la cuesta."},
	"gano": {"Olañeta": "¿Otra vez usted? Creí que en {l} le había quedado claro.", "La Serna": "Lo de {l} me valió un ascenso. Le debo un agradecimiento.", "Valdés": "En {l} lo dejé ir. Fue un descuido, y no los repito."},
	"canje": {"Olañeta": "Me vendió como a una mula. Vengo a discutir el precio.", "La Serna": "Le dije que cuidara mi espada, que iba a venir a buscarla.", "Valdés": "Aproveché el encierro para estudiar sus mapas. Gracias por eso."},
}


static func de(e: Dictionary, jefe: String) -> Dictionary:
	return e.rencor.get(jefe, {perdio = 0, gano = 0, con = "", lugar = "", dia = 0, canje = false, libre = 0, ultima = ""})


static func disponibles(e: Dictionary, todos: Array) -> Array:
	return todos.filter(func(j: String): return de(e, j).libre <= e.dia)


## Los hombres que suma por las veces que te ganó.
static func de_mas(e: Dictionary, jefe: String) -> int:
	return POR_VICTORIA * mini(3, de(e, jefe).gano)


## Prepara a sus fichas para lo que lo venció la última vez.
static func preparar(e: Dictionary, jefe: String, fichas: Array) -> void:
	var m := de(e, jefe)
	if not APRENDE.has(m.con):
		return
	var a: Dictionary = APRENDE[m.con]
	for f: Dictionary in fichas:
		if f.tipo == a.cambia[0]:
			f.tipo = a.cambia[1]
			break
	for f: Dictionary in fichas:
		f.dones = [a.contra]


static func grado(e: Dictionary, jefe: String) -> String:
	return GRADOS[mini(de(e, jefe).gano, 2)]


static func frase(e: Dictionary, jefe: String) -> String:
	var m := de(e, jefe)
	var cual := "nuevo"
	if m.canje:
		cual = "canje"
	elif m.ultima == "gano":
		cual = "gano"
	elif m.con:
		cual = {"G": "C", "A": "F"}.get(m.con, m.con)
	return FRASES[cual][jefe].format({l = m.lugar})


## Lo que se sabe de él antes de pelear.
static func aviso(e: Dictionary, jefe: String) -> String:
	var m := de(e, jefe)
	var t := "[i]«%s»[/i]" % frase(e, jefe)
	if m.gano:
		t += " Desde que te venció es %s y trae %d hombres más." % [grado(e, jefe), de_mas(e, jefe)]
	if APRENDE.has(m.con):
		t += " Aprendió de la última: trae %s." % APRENDE[m.con].dice
	return t


## Después de una pelea contra él. con: el tipo de tus unidades que más daño le hizo.
static func anotar(e: Dictionary, jefe: String, gane: bool, con: String, lugar: String) -> void:
	var m := de(e, jefe)
	m.canje = false
	m.lugar = lugar
	m.dia = e.dia
	if gane:
		m.perdio += 1
		m.con = con
		m.ultima = "perdio"
	else:
		m.gano += 1
		m.ultima = "gano"
	e.rencor[jefe] = m
