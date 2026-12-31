extends RefCounted
## Las banderas de las unidades: una cinta por cada gran victoria en la que se lucieron y, con tres, una ventaja.
## La bandera de una unidad es {cintas = [{lugar, dia}], ventaja}. Las que se llevó el rey están en e.perdidas.

const Campania := preload("res://scripts/campania.gd")
const CINTAS := 3  # cuántas hacen falta para la ventaja
const SE_LUCEN := 2  # cuántas unidades se ganan la cinta en cada gran victoria
const APARECE := .45  # chance de que un ejército del rey traiga una bandera tuya
const VENTAJAS := {
	"golpe": {nombre = "Primeros en llegar", texto = "+1 al cargar y al tirar"},
	"firme": {nombre = "De acá no se mueve nadie", texto = "+1 de defensa si no se movió"},
	"temple": {nombre = "La bandera no se deja", texto = "aguanta más antes de huir"},
}


static func dones(f: Dictionary) -> Array:
	var v: String = f.get("bandera", {}).get("ventaja", "")
	return ["bandera_" + v] if v else []


## Le pone una cinta. Devuelve si con esa ya puede elegir la ventaja.
static func premiar(e: Dictionary, f: Dictionary, lugar: String) -> bool:
	f.bandera.cintas.append({lugar = lugar, dia = e.dia})
	return f.bandera.cintas.size() >= CINTAS and f.bandera.ventaja == ""


## Dos unidades se juntan: queda una bandera con las cintas de las dos.
static func juntar(queda: Dictionary, va: Dictionary) -> void:
	if queda.has("bandera") and va.has("bandera"):
		queda.bandera.cintas.append_array(va.bandera.cintas)
		if queda.bandera.ventaja == "":
			queda.bandera.ventaja = va.bandera.ventaja


## La unidad perdió la bandera. Solo cuenta si tenía alguna cinta. Devuelve si la perdió.
static func perder(e: Dictionary, f: Dictionary, lugar: String) -> bool:
	var b: Dictionary = f.get("bandera", {})
	if b.is_empty() or b.cintas.is_empty():
		return false
	e.perdidas.append({cintas = b.cintas, ventaja = b.ventaja, tipo = f.tipo, lugar = lugar, dia = e.dia})
	f.bandera = {cintas = [], ventaja = ""}
	return true


## Vuelve a la unidad del mismo tipo con menos cintas o, si no hay, a cualquiera. Devuelve a cuál.
static func recuperar(e: Dictionary, cual: int) -> Dictionary:
	var b: Dictionary = e.perdidas[cual]
	e.perdidas.remove_at(cual)
	var l: Array = e.ejercito.filter(func(f): return f.tipo == b.tipo)
	if l.is_empty():
		l = e.ejercito.duplicate()
	l.sort_custom(func(x, y): return x.bandera.cintas.size() < y.bandera.cintas.size())
	juntar(l[0], {bandera = b})
	return l[0]


static func elegir(e: Dictionary, sargento: int, cual: String) -> void:
	for f: Dictionary in e.ejercito:
		if f.sargento.id == sargento and f.bandera.ventaja == "":
			f.bandera.ventaja = cual
