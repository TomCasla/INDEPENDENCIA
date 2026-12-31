extends RefCounted
## La palabra empeñada: lo que prometés en los encuentros del camino vuelve semanas después.
## Una promesa abierta en e.palabra es {id, dia, vence, lugar, van}. Las cerradas quedan en e.cumplidas: {id, dia, bien}.

const Campania := preload("res://scripts/campania.gd")
const Copla := preload("res://scripts/copla.gd")
const Leales := preload("res://scripts/leales.gd")

const UNIFORMES := 90  # pesos
const MULAS := 2  # bandas que hay que vencer
## a: a quién. dias: el plazo. pide: qué hay que hacer. bien y mal: título y texto de cuando se cumple o se vence.
const TODAS := {
	"uniformes": {a = "A los treinta", dias = 60, promesa = "Van a tener uniforme.",
		pide = "Pagar los uniformes: %d pesos." % UNIFORMES},
	"mariano": {a = "A una madre", dias = 200, promesa = "Voy a preguntar por él en cada pueblo.",
		pide = "Tomar un pueblo del rey y buscar a Mariano entre los presos."},
	"nietos": {a = "Al viejo del éxodo", dias = 50, promesa = "Se los devuelvo enteros.",
		pide = "No perder ninguna batalla hasta que se cumpla el plazo.", solo = true,
		bien = ["Los nietos del viejo", "El viejo del éxodo te espera en el camino. Cuenta a sus nietos con el dedo, dos veces, y están todos.\n\n[i]—Yo no tengo mucho, pero en Jujuy saben quién es usted. Se lo cuento a todos.[/i]\n\nTe da [b]60 pesos[/b] que juntaron los vecinos, y en Jujuy hay más voluntarios."],
		mal = ["Los nietos del viejo", "El viejo del éxodo se enteró de la derrota antes que nadie. Cuando pasás, no te reprocha nada: mira a los que volvieron y busca a los que faltan.\n\nEn Jujuy, por un tiempo, van a querer sumarse menos."]},
	"mulas": {a = "A la carretera", dias = 50, promesa = "Este camino va a quedar limpio.",
		pide = "Vencer a %d bandas de bandidos o saqueadores." % MULAS,
		bien = ["El camino limpio", "La carretera pasa con veinte mulas y ni un solo guardia. Al verte levanta el rebenque a modo de saludo.\n\n[i]—Hacía dos años que no llegaba con todo. Tome, y no me lo devuelva.[/i]\n\nTe da [b]100 pesos[/b]."],
		mal = ["Otra vez las mulas", "A la carretera la asaltaron de nuevo. Te lo manda a decir con un muchacho, sin insultos, que es peor.\n\nEn los pueblos se comenta: tu tropa perdió un poco de ánimo."]},
	"pueblo": {a = "A la vecina que cose", dias = 130, promesa = "Pronto no va a hacer falta hablar bajito.",
		pide = "Tomar cualquier pueblo del rey.",
		bien = ["La bandera celeste", "Alguien colgó una tela celeste en el balcón más alto de %s. La costura está torcida, y abajo hay una vecina que ya no habla bajito.\n\nSe te suman [b]%d[/b] vecinos, y el pueblo pone [b]20[/b] hombres más para defenderse."],
		mal = ["La tela celeste", "Pasaron los meses y en ese pueblo siguen gritando «viva el rey». Cuentan que una vecina quemó una tela celeste en el brasero.\n\nTu tropa se enteró, y perdió un poco de ánimo."]},
	"espalda": {a = "A San Martín", dias = 100, promesa = "Acá le cuidamos la espalda.",
		pide = "Que no caiga ninguna ciudad patriota hasta que se cumpla el plazo.", solo = true,
		bien = ["Una carta de Mendoza", "El chasqui de Cuyo vuelve con una carta de tres renglones: [i]«El norte aguantó. Con eso me alcanza para dormir unas horas. Le mando lo que puedo, que es poco».[/i]\n\nSon [b]150 pesos[/b]."],
		mal = ["Una carta de Mendoza", "El chasqui de Cuyo vuelve con una carta corta: [i]«Supe lo de %s. No le reprocho nada, pero ahora duermo menos».[/i]\n\nTu tropa perdió un poco de ánimo."]},
	"recluta": {a = "Al muchacho", dias = 40, promesa = "Volvé cuando sepas ensillar solo.",
		pide = "Esperar. Él dijo que ya sabía.", solo = true,
		bien = ["¡Ya sé ensillar!", "El muchacho aparece montado, con el recado bien puesto y cinco amigos atrás.\n\n[i]—¿Vio? Le dije que esperara. Cumplo dieciséis el martes.[/i]\n\nTe acordabas de otra edad, pero no decís nada. Se te suman [b]%d[/b]."], mal = []},
}


static func tiene(e: Dictionary, id: String) -> Dictionary:
	for p: Dictionary in e.palabra:
		if p.id == id:
			return p
	return {}


## Devuelve lo que se dice en pantalla.
static func prometer(e: Dictionary, id: String) -> String:
	if not tiene(e, id):
		e.palabra.append({id = id, dia = e.dia, vence = e.dia + TODAS[id].dias, lugar = e.lugar, van = 0})
	return "Diste tu palabra: queda anotada en el cuaderno"


static func _cerrar(e: Dictionary, p: Dictionary, bien: bool, datos := []) -> void:
	e.palabra.erase(p)
	e.cumplidas.append({id = p.id, dia = e.dia, bien = bien})
	var x: Dictionary = TODAS[p.id]
	var t: Array = x.get("bien" if bien else "mal", [])
	if t:
		Campania.noticia(t[0], t[1] % datos if datos else t[1], "voluntarios" if bien else "campamento-propio")
	if p.id == "recluta":
		return
	Copla.anotar(e, "cumplio" if bien else "fallo", e.lugar)
	if bien:
		for f: Dictionary in e.ejercito:
			f.sargento.conf = maxi(1, f.sargento.conf)  # lo comentan en los fogones
	else:
		e.animo = -1


## Cada día: las que vencen.
static func pasar_dia(e: Dictionary) -> void:
	for p: Dictionary in e.palabra.duplicate():
		if e.dia < p.vence:
			continue
		match p.id:
			"nietos":
				e.plata += 60
				e.voluntarios.jujuy += 15
				_cerrar(e, p, true)
			"espalda":
				e.plata += 150
				_cerrar(e, p, true)
			"recluta":
				_cerrar(e, p, true, [Campania.sumar_gente(6)])
			"uniformes":
				p.vence = e.dia + 20
				Campania.noticia("Los uniformes", "[b]%s[/b] se para adelante de todos, con la casaca hecha jirones.\n\n[i]—Mi coronel, usted dijo que nos iba a dar uniforme. No es por el frío. Es por saber si seguimos siendo un regimiento.[/i]\n\nVestirlos cuesta [b]%d pesos[/b]. Tenés [b]%d[/b]." % [e.ejercito[-1].sargento.nombre, UNIFORMES, e.plata], "campamento-propio",
					([["Pagar los uniformes", "uniformes", true]] if e.plata >= UNIFORMES else []) + ([["Pedirles 20 días más", "uniformes_espera", 0]] if p.van == 0 else []) + [["No hay plata para eso", "uniformes", false]])
			"mariano":
				_cerrar(e, p, false)
				Campania.noticia("Mariano", "La madre de Mariano vuelve a cruzarse con vos. No pregunta nada: te mira y sigue caminando.\n\nEn los pueblos se cuenta que ya no buscás a nadie. Tu tropa perdió un poco de ánimo.", "campamento-propio")
			_:
				_cerrar(e, p, false)


static func al_ganar(e: Dictionary, clase: String) -> void:
	var p := tiene(e, "mulas")
	if p and clase in ["bandidos", "saqueadores"]:
		p.van += 1
		if p.van >= MULAS:
			e.plata += 100
			_cerrar(e, p, true)


static func al_perder(e: Dictionary) -> void:
	var p := tiene(e, "nietos")
	if p:
		e.voluntarios.jujuy = int(e.voluntarios.jujuy / 2)
		_cerrar(e, p, false)


static func al_caer(e: Dictionary, l: String) -> void:
	var p := tiene(e, "espalda")
	if p:
		_cerrar(e, p, false, [Campania.LUGARES[l].nombre])


static func al_tomar(e: Dictionary, l: String) -> void:
	var p := tiene(e, "pueblo")
	if p:
		e.ciudades[l].guarnicion += 20
		_cerrar(e, p, true, [Campania.LUGARES[l].nombre, Campania.sumar_gente(6)])
	p = tiene(e, "mariano")
	if p:
		p.van += 1
		if p.van > 1 or Campania.dado.randf() < .5:
			Campania.noticia("Mariano", "Abren la cárcel de %s. Entre los presos hay uno alto, flaco, con una cicatriz. Cuando le decís el nombre tarda en contestar, como si fuera de otro.\n\n[i]—¿Y mi madre?[/i]" % Campania.LUGARES[l].nombre, "recuperada",
				[["Mandarlo con su madre", "mariano", true], ["Ofrecerle un lugar en la tropa", "mariano", false]])
		else:
			Campania.noticia("Los presos de %s" % Campania.LUGARES[l].nombre, "Preguntás por Mariano en la cárcel. Un viejo lo conoce: [i]«Se lo llevaron hace un mes, con otros, a un pueblo de más arriba. Vivo, eso sí».[/i]", "cayo")


## Lo que se elige en los carteles de estas promesas. Devuelve lo que se dice después.
static func responder(e: Dictionary, que: String, dato: Variant) -> String:
	match que:
		"uniformes":
			var p := tiene(e, "uniformes")
			if p.is_empty():
				return ""
			if dato and e.plata >= UNIFORMES:
				e.plata -= UNIFORMES
				_cerrar(e, p, true)
				e.animo = 1
				for f: Dictionary in e.ejercito:
					f.exp = minf(Campania.Categorias.TOPE, f.exp + 1)
				return "Con uniforme nuevo: la tropa gana experiencia y buen ánimo"
			_cerrar(e, p, false)
			return "La tropa perdió un poco de ánimo"
		"uniformes_espera":
			var p := tiene(e, "uniformes")
			if p:
				p.van = 1
				p.vence = e.dia + 20
			return "Te esperan 20 días más"
		"mariano":
			var p := tiene(e, "mariano")
			if p.is_empty():
				return ""
			e.palabra.erase(p)
			e.cumplidas.append({id = "mariano", dia = e.dia, bien = true})
			Copla.anotar(e, "mariano", e.lugar)
			if dato:
				e.voluntarios.jujuy += 25
				var n := Campania.sumar_gente(8)
				e.plata += 40
				return "La madre te manda 40 pesos y %d parientes; en Jujuy hay más voluntarios" % n
			e.reserva.push_front({id = e.sargentos, nombre = "Mariano", genio = "sereno", leal = false, conf = 2, amigo = -1, cara = .3, fuera = 0})
			e.sargentos += 1
			# Entra ya: reemplaza al sargento que menos te conoce
			var menos: Dictionary = {}
			for f: Dictionary in e.ejercito:
				if f.sargento.conf < 2 and (menos.is_empty() or f.sargento.conf * 2 + int(f.sargento.leal) < menos.sargento.conf * 2 + int(menos.sargento.leal)):
					menos = f
			if menos:
				Leales.soltar(e, menos)
				menos.sargento = e.reserva.pop_front()
				return "Mariano es ahora sargento de una de tus unidades"
			return "Mariano se queda: va a ser sargento de la próxima unidad que armes"
	return ""


## Cuánto lleva, para el cuaderno.
static func estado(e: Dictionary, p: Dictionary) -> String:
	var faltan: int = p.vence - e.dia
	var t := "Queda 1 día" if faltan == 1 else "Quedan %d días" % faltan
	if p.id == "mulas":
		t += ". Van %d de %d" % [p.van, MULAS]
	return t
