extends RefCounted
## La copla de la campaña: una estrofa por cada cosa grande que pasó de verdad. Los versos son del juego.
## Cada hecho queda en e.copla como {clase, dia, lugar, verso}. {l} es el lugar, {s} un sargento, {j} un jefe del rey, {t} una unidad.

const PRIMERA := "El que frenó en el valle\ncon treinta y un caballo flaco\nno le debe nada al rey,\nni a la muerte ni al tabaco."
const VERSOS := {
	"primera": ["La primera fue chiquita,\nla primera fue de a pie,\npero ya andaban diciendo:\n«Ese coronel, ¿quién es?»", "Salió con treinta y volvieron\ncantando por el camino:\nque no hay ejército chico\nsi va derecho al destino."],
	"batalla": ["Allá por {l}, señores,\nse oyó tronar sin tormenta:\neran los del rey corriendo\ny nosotros con la cuenta.", "Preguntale al que pasaba\npor {l} aquella tarde:\nel que vino de valiente\nse volvió por ser cobarde.", "Cerca de {l} quedaron\nlos tambores del virrey:\nahora tocan zambas nuestras\ny ya no marchan por ley."],
	"toma": ["En {l} abrieron la puerta\ny salió a mirar la gente:\nel que cosía celeste\nlo colgó, por fin, al frente.", "Tenía {l} una plaza\ny en la plaza un cañón;\nhoy la plaza tiene feria\ny el cañón cambió de patrón.", "Entramos en {l} al alba,\ncon barro hasta la rodilla;\nnos dieron pan las mujeres\ny los viejos, una silla."],
	"potosi": ["Potosí, cerro de plata,\nque pagaste tanta guerra,\nhoy te cobramos la deuda:\nla plata queda en la tierra."],
	"tupiza": ["Tupiza, la colorada,\ncuartel de tanto soldado,\nhoy sos puerta de los nuestros\ny quedó el rey del otro lado."],
	"defensa": ["Quiso entrar el rey en {l}\ny le contestó un tejado;\nel que vino con corona\nse fue despeinado.", "No cayó {l}, no cayó,\naunque la noche fue larga;\nuna vieja con aceite\nvalió más que una descarga.", "Ay, {l}, la bien plantada,\ntoda rodeada de fuego:\ncontaron diez rondas ellos\ny se cansaron primero."],
	"cayo": ["Lloran las campanas de {l},\nque otra vez tiene otro dueño;\nduerma con un ojo abierto\nel que le robó ese sueño.", "Perdimos {l}, no lo niego,\nque la copla no se calla;\npero el que canta la cuenta\ntodavía no se halla."],
	"derrota": ["También se canta lo malo,\nque si no, no es verdadera:\nen {l} nos dieron palo\ny quedó roja la acequia.", "En {l} nos fue tan mal\nque ni el perro nos seguía;\npero volvimos andando,\nque es otra valentía.", "Perdió el jefe, perdió el mozo,\nperdió el que tocaba el bombo:\nen {l} quedó la siesta\ny un sombrero sobre un tronco."],
	"huye_jefe": ["{j} se fue al galope\nsin despedirse siquiera:\n¡dejó la cena servida\ny la bota en la escalera!", "Se nos escapó {j},\nmás ligero que la bala:\nel que tiene buen caballo\nno precisa buena espada."],
	"entrega_jefe": ["{j} entregó la espada\nsin bajar una pestaña;\nal que pelea derecho\nla copla no lo regaña.", "Mirá quién viene caminando,\nmirá quién perdió el caballo:\nes {j}, que se entrega\nantes que cante el gallo."],
	"perdio_jefe": ["{j} nos ganó aquel día,\nhay que decirlo cantando;\nque se cuide, que la copla\ntambién lo queda esperando."],
	"cubre": ["Se quedó atrás {s}\npara que salieran todos.\nCuando preguntan por él\ncontestamos de este modo:\n«Presente», y seguimos todos.", "No busquen a {s} en la lista\nni pregunten dónde está:\nestá en cada compañero\nque ese día pudo pasar."],
	"herido": ["A {s} lo trajeron a pulso\ncon la pierna hecha un madero;\nél venía preguntando\nquién le cuidaba el sombrero."],
	"pierde_bandera": ["Se llevaron la bandera\nque tenía tantas cintas;\nla tela será la misma,\nla vergüenza es la distinta."],
	"trae_bandera": ["Volvió la bandera a casa,\nrota, sucia y sin apuro:\ntrajo una cinta de menos\ny un regimiento más duro."],
	"cumplio": ["Lo que prometió, lo hizo,\nque no es poco en esta guerra:\nla palabra que se cumple\nvale más que mucha tierra."],
	"fallo": ["También prometió una cosa\ny se la llevó el camino;\nla copla no la perdona:\nla deja anotada en vino."],
	"grado": ["Le sacaron los galones\npor plantarse aquella vez;\nhoy se los cose la tropa\ny le quedan al revés."],
	"mariano": ["Mariano, el de la cicatriz,\nel que su madre lloraba,\nsalió de la cárcel del rey\ny hoy la vieja lo abrazaba."],
	"final": ["Acá se acaba la copla,\npero no se acaba el viento:\ndel otro lado del cerro\nya están llamando de nuevo."],
}
const MUCHAS := 14  # las que entran en la imagen


## Anota un hecho con su estrofa. La que salga no se repite hasta haber usado las otras.
static func anotar(e: Dictionary, clase: String, lugar: String, datos := {}) -> void:
	var l: Array = VERSOS[clase]
	var van: int = e.copla.filter(func(x): return x.clase == clase).size()
	if van >= l.size() and clase in ["batalla", "derrota", "defensa", "toma", "cayo", "cumplio", "fallo", "huye_jefe", "entrega_jefe", "perdio_jefe", "herido"] and van >= l.size() * 2:
		return  # ya se cantó dos veces cada una
	var v: String = l[van % l.size()]
	e.copla.append({clase = clase, dia = e.dia, lugar = lugar, verso = v.format({l = datos.get("l", ""), s = datos.get("s", ""), j = datos.get("j", ""), t = datos.get("t", "")})})


static func entera(e: Dictionary, con_final := false) -> Array:
	return [PRIMERA] + e.copla.map(func(x): return x.verso) + ([VERSOS.final[0]] if con_final else [])
