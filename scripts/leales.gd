extends RefCounted
## Los sargentos de cada unidad y el fogón. Los primeros salen de los treinta leales; los demás, de la gente que se suma.
## Los nombres y lo que cuentan son inventados.
## Un sargento es {id, nombre, genio, leal, conf, amigo, cara, fuera}. conf es cuánto confía en vos, de 0 a 3: desde 1 su unidad
## aprovecha lo que sabe. amigo es el id de otro sargento, o -1. fuera es el día en que vuelve, o 0 si está con su unidad.

const Campania := preload("res://scripts/campania.gd")

## don: lo que gana su unidad. sirve: en qué unidades. Los puntos los suma Reglas.puntos().
const GENIOS := {
	"tirador": {nombre = "tirador", don = "+1 al tirar", sirve = ["F", "A"]},
	"bravo": {nombre = "arrojado", don = "+1 al cargar", sirve = ["I", "C", "G"]},
	"porfiado": {nombre = "porfiado", don = "+1 de defensa si no se movió", sirve = ["I", "F", "G"]},
	"baqueano": {nombre = "baqueano", don = "bosques, vados y pircas no la frenan", sirve = ["I", "F", "C", "G"]},
	"sereno": {nombre = "sereno", don = "aguanta más antes de huir", sirve = ["I", "F", "C", "A", "G"]},
	"cebador": {nombre = "buen compañero", don = "nunca empieza con la moral baja", sirve = ["I", "F", "C", "A", "G"]},
}
## Los treinta: nombre, genio y lo que cuentan la primera noche.
const TREINTA := [
	["Funes", "cebador", "Mi coronel, no es que me queje. Pero el guiso de hoy tenía más arena que carne. Mañana cocino yo, y va a ver cómo pelean."],
	["Quiroga", "porfiado", "En Sipe-Sipe me dijeron tres veces que retrocediera. A la cuarta ya no quedaba nadie para decírmelo."],
	["Mamaní", "baqueano", "Yo arreaba llamas por estos cerros antes de saber hablar. Donde usted ve monte, yo veo un camino."],
	["Ledezma", "tirador", "No hay que tirar cuando se ve al hombre. Hay que tirar cuando se le ven los botones. Mañana les enseño a los nuevos."],
	["Burgos", "bravo", "¿Sabe por qué corro adelante? Porque atrás uno tiene tiempo de pensar."],
	["Aramayo", "sereno", "Fui sacristán. Uno se acostumbra a esperar callado a que pase lo peor."],
	["Choque", "baqueano", "Mi padre fue correo entre Tupiza y Jujuy. Me dejó dos cosas: una mula tuerta y todos los atajos."],
	["Vilte", "tirador", "De chico cuidaba cabras con una honda. El fusil es lo mismo, nomás que hace más ruido."],
	["Cardozo", "bravo", "Tenía un facón y ningún patrón. Usted me dio lo segundo y todavía no me sacó lo primero."],
	["Ontiveros", "porfiado", "Aré veinte años la misma piedra. Al final se movió la piedra."],
	["Peralta", "cebador", "El mate se ceba con el agua justa y se convida empezando por el que tiene miedo. Así se le pasa."],
	["Zárate", "sereno", "Me hirieron dos veces en el mismo lugar. Ahora ya sé dónde poner la mano."],
	["Tolaba", "baqueano", "El río avisa. Si hace ruido de piedras, no se cruza. Si hace ruido de agua, sí."],
	["Reynoso", "tirador", "Fui cazador en las yungas. La pólvora es cara: aprendí a no errar."],
	["Barrientos", "bravo", "Mi abuela decía que al miedo hay que correrlo primero. Y ella corría rápido."],
	["Arroyo", "porfiado", "Yo era albañil. Una pared no se discute: se pone y se queda."],
	["Gutiérrez", "sereno", "Los nuevos me miran la cara cuando silban las balas. Así que pongo cara de estar contando ovejas."],
	["Cruz", "cebador", "Toco la guitarra con tres cuerdas, porque las otras dos las usé para atar una bota. Igual cantan todos."],
	["Humacata", "baqueano", "Allá arriba el viento da vuelta a la tarde. El que lo sabe, camina la mitad."],
	["Soria", "tirador", "Le puse nombre al fusil. No se lo digo, porque se va a reír."],
	["Medina", "bravo", "Me quedé con usted porque aquel día en el valle fue el primero que no me mandó: me llevó."],
	["Farfán", "porfiado", "En mi casa éramos once hermanos y una sola silla. De ahí salí yo."],
	["Navarro", "sereno", "Sé leer, mi coronel. De noche les leo las cartas a los otros. Las malas las leo más despacio."],
	["Lamas", "cebador", "Hago reír a la tropa, que no es poco. Un hombre que se rió a la mañana dispara mejor a la tarde."],
	["Cáceres", "bravo", "Domé potros para otros toda la vida. Al que no hay que aflojarle nunca es al primer corcovo."],
	["Tejerina", "tirador", "Con un ojo solo se apunta mejor. El otro lo perdí en Vilcapugio, así que no me distrae."],
	["Alfaro", "porfiado", "Me dieron por muerto en Ayohuma. No le hice caso a nadie."],
	["Condorí", "baqueano", "Las piedras del cerro tienen dueño. Hay que pedir permiso, y después no resbalan."],
	["Ibarra", "sereno", "Fui arriero. Las mulas huelen al que tiene miedo. Los reclutas también."],
	["Luna", "cebador", "Traje la imagen de la Virgen en la mochila. Pesa, pero cada noche alguien me la pide un rato."],
]
const OTROS := ["Aguirre", "Albornoz", "Bravo", "Cabral", "Cisneros", "Coria", "Díaz", "Figueroa", "Gómez", "Guzmán", "Heredia", "Iriarte", "Juárez", "Maidana", "Moreno", "Núñez", "Orellana", "Páez", "Rearte", "Rivero", "Salas", "Tapia", "Torres", "Valdivieso", "Vera", "Villagra", "Yapura", "Zamora"]
const CUENTAN := {
	"tirador": "Me sumé hace poco, pero tiro desde chico. Si me deja, les muestro cómo se aguanta la respiración.",
	"bravo": "A mí no me gusta esperar, jefe. Si hay que ir, que sea corriendo.",
	"porfiado": "Dígame dónde me paro y no me mueve nadie.",
	"baqueano": "Conozco esta zona como mi rancho. El monte no se cruza: se lo rodea por adentro.",
	"sereno": "Los muchachos me siguen porque no grito. Gritar gasta aire.",
	"cebador": "Si la pava está caliente, la tropa está contenta. No hay más secreto que ese.",
}
## Lo que piden la segunda noche: [lo que dice, lo que se le contesta si se acepta, lo que hace después].
const PIDEN := [
	["Hace un año que no veo a los míos. Están a cuatro días de acá. Si me da permiso, voy y vuelvo.", "Andá. Y volvé.", "vuelve"],
	["Mi mujer tuvo un hijo y todavía no lo conozco. Diez días, mi coronel. Le doy mi palabra.", "Andá a conocerlo.", "vuelve"],
	["Mi hermano junta gente en el monte y no sabe que estoy con usted. Déjeme ir a buscarlo.", "Traelo.", "vuelve"],
	["Mi madre está enferma, y no tengo a quién mandar. No se lo pediría si no fuera por eso.", "Andá con ella.", "vuelve"],
]
const PERMISO := 12  # días que falta el que se va con permiso
const HERIDO := 30
const VUELVE_CON := 3  # hombres que trae
const CAE := .4  # chance de que caiga el sargento de una unidad que huyó o perdió más de la mitad
const SALVA := .6  # parte de los perdidos que salva el que cubre la retirada


static func nuevo(e: Dictionary, tipo: String) -> Dictionary:
	var libres := range(TREINTA.size()).filter(func(i: int): return not i in e.leales)
	var van := libres.filter(func(i: int): return tipo in GENIOS[TREINTA[i][1]].sirve)
	var id: int = e.sargentos
	e.sargentos += 1
	var s := {id = id, conf = 0, amigo = -1, cara = randf(), fuera = 0, leal = not van.is_empty()}
	if van:
		var i: int = van[randi() % van.size()]
		e.leales.append(i)
		s.merge({nombre = TREINTA[i][0], genio = TREINTA[i][1]})
	else:
		var g := GENIOS.keys().filter(func(k: String): return tipo in GENIOS[k].sirve)
		s.merge({nombre = OTROS[id % OTROS.size()], genio = g[randi() % g.size()]})
	return s


## Le da un sargento a cada unidad que no tiene: primero, los que quedaron sin unidad.
static func repartir(e: Dictionary) -> void:
	for f: Dictionary in e.ejercito:
		if not f.has("sargento"):
			var sirve: Array = e.reserva.filter(func(s: Dictionary): return f.tipo in GENIOS[s.genio].sirve)
			if sirve:
				f.sargento = sirve[0]
				e.reserva.erase(sirve[0])
			else:
				f.sargento = nuevo(e, f.tipo)
		if not f.has("bandera"):
			f.bandera = {cintas = [], ventaja = ""}


## La unidad f desaparece: su sargento queda esperando otra.
static func soltar(e: Dictionary, f: Dictionary) -> void:
	if f.has("sargento"):
		e.reserva.append(f.sargento)
		f.erase("sargento")


static func esta(s: Dictionary, dia: int) -> bool:
	return s.get("fuera", 0) <= dia


## Lo que lleva la unidad a la batalla por su sargento: los dones que valen ahora.
static func dones(f: Dictionary, dia: int) -> Array:
	var s: Dictionary = f.get("sargento", {})
	if s.is_empty() or s.conf == 0 or not esta(s, dia):
		return []
	return [s.genio] + (["sereno"] if s.conf == 3 else [])


static func cuenta(s: Dictionary) -> String:
	if s.leal:
		for x: Array in TREINTA:
			if x[0] == s.nombre:
				return x[2]
	return CUENTAN[s.genio]


static func de_id(e: Dictionary, id: int) -> Dictionary:
	for f: Dictionary in e.ejercito:
		if f.get("sargento", {}).get("id", -9) == id:
			return f.sargento
	return {}


## Dos que se podrían hacer amigos esta noche: los que más confían y todavía no tienen uno. O vacío.
static func pareja(e: Dictionary) -> Array:
	var l: Array = e.ejercito.map(func(f): return f.sargento).filter(func(s): return s.conf > 0 and (s.amigo < 0 or de_id(e, s.amigo).is_empty()) and esta(s, e.dia))
	l.sort_custom(func(a, b): return a.conf > b.conf)
	return l.slice(0, 2) if l.size() > 1 else []


static func amigar(a: Dictionary, b: Dictionary) -> void:
	a.amigo = b.id
	b.amigo = a.id


## Una noche con él. Devuelve {dice, pide}: pide es [dice, acepta, hace] cuando quiere algo.
static func sentarse(s: Dictionary) -> Dictionary:
	if s.conf == 0:
		s.conf = 1
		return {dice = cuenta(s)}
	if s.conf == 1:
		return {dice = PIDEN[s.id % PIDEN.size()][0], pide = PIDEN[s.id % PIDEN.size()]}
	s.conf = 3
	return {dice = "Usted cumplió conmigo. Mientras yo esté, esta unidad no se le va a desarmar."}


static func dar_permiso(e: Dictionary, s: Dictionary) -> void:
	s.conf = 2
	s.fuera = e.dia + PERMISO
	s.trae = VUELVE_CON


## Los que volvían hoy. Devuelve sus nombres con lo que traen.
static func vuelven(e: Dictionary) -> Array:
	var r := []
	for f: Dictionary in e.ejercito:
		var s: Dictionary = f.get("sargento", {})
		if s.get("fuera", 0) and s.fuera <= e.dia:
			s.fuera = 0
			r.append({nombre = s.nombre, trae = s.get("trae", 0)})
			s.erase("trae")
	return r
