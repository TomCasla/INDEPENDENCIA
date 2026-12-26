extends RefCounted
## La historia del comienzo: la retirada de Sipe-Sipe, la orden, el castigo y los hombres que se quedaron.
## Sipe-Sipe, la retirada del Ejército del Norte y la persecución de Olañeta son reales; la orden escrita, la
## columna y la batalla del valle son inventadas. En enero de 1816 ya no había Triunvirato (terminó en 1814).
## Las escenas las saca herramientas/sacar_historia.gd y el mapa, herramientas/dibujar_ruta.py.

const Interfaz := preload("res://scripts/interfaz.gd")
const Paginas := preload("res://scripts/paginas.gd")
const FOTOS := "res://imagenes/historia/%s.webp"

## Antes de la batalla: imagen, título y texto.
const PROLOGO := [
	["retirada", "El desastre de Sipe-Sipe", "[b]29 de noviembre de 1815.[/b] El Ejército del Norte, al mando de José Rondeau, había llegado hasta las puertas de Cochabamba. Era la tercera campaña al Alto Perú.\n\nEn la pampa de Sipe-Sipe lo esperaba Pezuela. En un solo día se perdieron más de mil hombres y toda la artillería.\n\nLo que quedó del ejército vuelve hacia el sur por Potosí, Tupiza y la Quebrada, con la gente de [b]Olañeta[/b] pisándole los talones.\n\nVos sos coronel, y de tu regimiento queda poco más de la mitad."],
	["retaguardia", "La retaguardia", "[b]Enero de 1816.[/b] A tu regimiento le toca marchar último, detrás de los heridos y las carretas. De Buenos Aires llega una orden clara: [i]«Retroceder y no combatir. No podemos perder más hombres».[/i]\n\nEl general a cargo está tranquilo: según sus cálculos, los realistas se quedaron en Tupiza, a varios días de marcha."],
	["columna", "La columna", "El general calculó mal. Tus exploradores vuelven al galope: una columna realista bajó por la Quebrada para cazar a los que huyen. Al paso que llevan los heridos, los alcanza mañana.\n\nSi todos siguen de largo, les van a caer por la espalda en pleno camino, y va a ser una matanza."],
]
const DECISION := "Mandás a avisar que el ejército siga y no se detenga. La orden de Buenos Aires era no combatir, pero alguien tiene que cerrarle el paso a esa columna.\n\nHacés formar al regimiento en el valle, a las puertas de Jujuy. Nadie pregunta por la orden."

## Lo que se lee al terminar la batalla, arriba del resumen.
const FINALES := {
	"gana": ["Victoria", "La columna realista se desbandó y el ejército siguió su camino. En Buenos Aires, eso no va a alcanzar."],
	"pierde": ["Derrota", "El regimiento quedó deshecho en el valle, pero la columna perdió el día y no alcanzó a los heridos."],
	"retirada": ["Retirada", "Sacaste a tus hombres a tiempo. La columna perdió medio día, y los heridos ya estaban lejos."],
}

## Después, según cómo terminó la batalla; "" es si se la salteó.
const JUICIO := {
	"gana": "Los heridos llegaron a salvo y en Jujuy te aplaudieron. En Buenos Aires leyeron otra cosa: un coronel que peleó cuando tenía orden de no pelear.",
	"pierde": "Los heridos llegaron a salvo gracias a ese día ganado. Pero en Buenos Aires buscaban un culpable, y había un coronel que perdió su regimiento cuando tenía orden de no pelear.",
	"retirada": "Los heridos llegaron a salvo gracias a esas horas ganadas. En Buenos Aires no les importó: un coronel había peleado cuando tenía orden de no pelear.",
	"": "La columna no alcanzó a los heridos. En Buenos Aires leyeron otra cosa: un coronel que peleó cuando tenía orden de no pelear.",
}
const CASTIGO := "%s\n\n[i]«Por desobedecer lo mandado, queda usted separado de su grado. Su tropa será repartida entre los demás cuerpos».[/i] No hubo lugar para explicaciones."
const LEALES := "Se llevaron el regimiento compañía por compañía. [b]Treinta hombres[/b] no se presentaron a su nuevo destino: a la mañana siguiente estaban en tu puerta, con el fusil al hombro.\n\nPasaron los meses. En julio, el Congreso declaró la independencia en Tucumán, y en agosto Belgrano reemplazó a Rondeau. La guerra sigue, y en el norte faltan oficiales."
const VUELTA := "[b]Septiembre de 1816.[/b] Estás en Jujuy, sin grado, con [b]30 hombres[/b] y [b]20 pesos[/b]. Buenos Aires no te va a devolver nada: el grado te lo vas a tener que ganar peleando junto a los generales del norte.\n\nEnfrentá a las partidas que andan por los caminos, juntá [b]50 hombres[/b] y presentate ante [b]Güemes[/b], en Salta, o ante [b]Belgrano[/b], en Tucumán. Cumplí sus contratos hasta volver a ser [b]coronel[/b] y luchá por la independencia de las Provincias Unidas."


static func prologo(ui: Interfaz, seguir: Callable) -> void:
	_pasar(ui, PROLOGO, seguir)


## como: gana, pierde, retirada o "" si se salteó la batalla.
static func castigo(ui: Interfaz, como: String, seguir: Callable) -> void:
	_pasar(ui, [["castigo", "Buenos Aires no perdona", CASTIGO % JUICIO[como]], ["leales", "Los que se quedaron", LEALES]], seguir)


static func _pasar(ui: Interfaz, paginas: Array, seguir: Callable, cual := 0) -> void:
	var p: Array = paginas[cual]
	var ultima := cual == paginas.size() - 1
	var botones := []
	if cual > 0:
		botones.append(["Anterior", _pasar.bind(ui, paginas, seguir, cual - 1)])
	botones.append(["Siguiente", seguir if ultima else _pasar.bind(ui, paginas, seguir, cual + 1)])
	if not ultima:
		botones.append(["Saltear la historia", seguir])
	ui.cartel(p[1], Paginas.cuerpo(ui, load(FOTOS % p[0]), p[2]), botones, 960, false, "%d de %d" % [cual + 1, paginas.size()])
