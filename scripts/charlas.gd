extends RefCounted
## Lo que se dice en las cinemáticas. Las respuestas cambian lo que contestan, pero no dan ventajas.
## Una charla: {dice = [frases], respuestas = [[lo que contesta el jugador, lo que le dicen], ...], cierra = última frase}.

## La primera vez que te presentás ante cada general, y cuando te pasás a servir con él.
const GENERALES := {
	"Güemes": {
		"primera": {
			dice = ["Así que usted es el que se plantó en el valle cuando la orden era irse.", "Yo tampoco me entendí con Rondeau. Dígame, ¿por qué lo hizo?"],
			respuestas = [
				["Porque atrás de ese valle estaba Jujuy.", "Jujuy. La vaciamos, la perdimos y la volvimos a ganar. El que la cuida sin que se lo manden, ese me sirve."],
				["Desobedecí, y lo volvería a hacer.", "Tenga cuidado con eso, que acá también se dan órdenes. Pero me gusta que no baje la vista."],
				["Porque mis hombres no quisieron irse.", "Entonces son ellos los que lo eligieron a usted. Es la única manera de mandar gauchos."]],
			cierra = "Lo tomo como capitán. Acá no hay sueldo que alcance ni caballo que sobre. Bienvenido a la frontera."},
		"cambia": {
			dice = ["El oficial de Belgrano. ¿Se cansó de la instrucción y las misas?"],
			respuestas = [
				["Belgrano me enseñó. Ahora hace falta acá.", "Respuesta de hombre derecho. Don Manuel es mi amigo, y no se va a enojar."],
				["Me dijeron que acá se pelea más.", "Todos los días. Y casi nunca cuando uno quiere."]],
			cierra = "Ensille, entonces. Del norte siguen bajando."},
	},
	"Belgrano": {
		"primera": {
			dice = ["Pase, siéntese. Leí el sumario que le hicieron por lo del valle. Lo leí dos veces.", "Desobedeció a su general. ¿Qué tiene para decir?"],
			respuestas = [
				["Que salvé a la columna, señor.", "Eso dicen los que estuvieron. En el sumario no figura, y es una vergüenza."],
				["Que usted tampoco hizo caso en Tucumán.", "Me ordenaron seguir hasta Córdoba y me quedé a pelear. Tiene razón. No lo repita delante de la tropa."],
				["Nada. Estoy a sus órdenes.", "Bien. A un ejército roto lo levanta más el que trabaja que el que se queja."]],
			cierra = "Le devuelvo el grado de capitán. El de coronel se lo va a tener que ganar. Vaya, que hay mucho por hacer."},
		"cambia": {
			dice = ["Güemes me escribió sobre usted. Dice que es porfiado."],
			respuestas = [
				["Viniendo de él, es un elogio.", "Es el único que hace. Guárdelo."],
				["Aprendí a pelear con gauchos. Quiero aprender a pelear en línea.", "Va a aprender las dos cosas. Un ejército necesita al que galopa y al que se queda firme."]],
			cierra = "Mañana a las cinco hay instrucción. No llegue tarde."},
	},
}

## Los jefes del rey. huye: lo que grita la primera vez que lo vencés. entrega: la segunda, cuando rinde la espada.
const REALISTAS := {
	"Olañeta": {huye = "¡Este camino lo conozco desde antes que usted naciera! ¡Ya nos vamos a ver!", entrega = {
		dice = ["Veinte años llevo comerciando por estos caminos. Nunca pensé que en uno iba a dejar la espada."],
		respuestas = [["Guárdela. Peleó bien.", "No me haga favores, señor. Los favores se pagan, y yo no pienso pagarle."], ["Los caminos ya no son del rey.", "Eso está por verse. Al rey le queda mucho camino."], ["Llévenlo, y que nadie lo toque.", "Al menos sabe mandar. Es más de lo que esperaba."]],
		cierra = "Canjéeme pronto. Tengo asuntos pendientes en Tupiza."}},
	"La Serna": {huye = "¡Retirada en orden! ¡No les demos el gusto de vernos correr!", entrega = {
		dice = ["Peleé contra Napoleón, señor. No esperaba terminar así entre estos cerros."],
		respuestas = [["Napoleón no peleaba por su casa.", "No. Los que peleábamos por la nuestra éramos nosotros. Ahora lo entiendo un poco mejor."], ["Su tropa se portó con honor.", "Se lo voy a decir. Les va a importar más viniendo de usted que de mí."], ["Queda prisionero hasta el canje.", "Conozco la costumbre. Le pido un médico para los míos."]],
		cierra = "Tome mi espada. Cuídela, que pienso venir a buscarla."}},
	"Valdés": {huye = "¡Hoy fue de ustedes! ¡Mañana marchamos el doble!", entrega = {
		dice = ["Marché cuarenta leguas para alcanzarlo, y el que me alcanzó fue usted."],
		respuestas = [["Conozco mejor el terreno.", "Eso se arregla con mapas. Ya voy a conseguir uno bueno."], ["Descanse. Se lo ganó.", "Todavía no conozco esa costumbre, pero voy a tener tiempo de aprenderla."], ["¿Por qué sigue peleando?", "Porque di mi palabra. Supongo que usted también."]],
		cierra = "Mi espada. No la use para cortar asado."}},
}

## Encuentros en el camino. quien: vecina, vecino, gaucho, chasqui, soldado, oficial, Güemes o Belgrano.
## pide: qué tiene que pasar para que aparezca: norte (de Jujuy para arriba), sur, con (el general al que servís), sin (todavía sin jefe),
## grado (desde cuál), victorias (desde cuántas), realista (el camino pasa por un pueblo del rey).
const CAMINO := [
	{id = "leales", quien = "soldado", nombre = "Uno de los treinta", pide = {sin = true},
		dice = ["Mi coronel... Ya sé que no quiere que le digamos así. Los muchachos preguntan si nos van a volver a dar uniforme."],
		respuestas = [["Van a tener uniforme. Se lo prometo.", "Les voy a decir. Igual, con el que quedó no nos vamos a ir."], ["¿Se arrepienten de haberse quedado?", "¿Arrepentirnos? El único que se queja es Funes, y es por la comida."], ["No me digan coronel.", "Como mande, mi coronel."]]},
	{id = "madre", quien = "vecina", nombre = "Una madre", pide = {},
		dice = ["Señor, mi hijo se fue con Rondeau y no volvió de Sipe-Sipe. Se llama Mariano. Es alto, y tiene una cicatriz acá."],
		respuestas = [["Voy a preguntar por él en cada pueblo.", "Dios se lo pague. Dígale que la puerta de casa está sin tranca."], ["Hay muchos prisioneros. Puede estar vivo.", "Eso le digo yo a todos. Usted es el primero que me lo dice a mí."]]},
	{id = "exodo", quien = "vecino", nombre = "Un viejo de Jujuy", pide = {norte = true},
		dice = ["En el año doce quemé mi propia cosecha porque lo mandó Belgrano. La casa también. ¿Sabe qué fue lo peor?"],
		respuestas = [["¿Perder la casa?", "No. La casa se levanta. Lo peor fue el perro, que no quería irse."], ["¿La marcha?", "La marcha fue linda, fíjese. Íbamos todos. Nunca estuvimos tan juntos."], ["¿Lo volvería a hacer?", "Mañana mismo. Pero esta vez me llevo las gallinas."]]},
	{id = "baqueano", quien = "gaucho", nombre = "Un baqueano", pide = {norte = true},
		dice = ["Va muy al medio del camino, jefe. Los del rey también miran, ¿sabe? El cerro cuenta todo el que pasa."],
		respuestas = [["¿Y usted por dónde iría?", "Por donde van las cabras. Se tarda más, pero se llega con la misma gente."], ["Que me vean. Así saben que estamos.", "Ja. Eso mismo decía mi hermano. Ahora camina con palo."]]},
	{id = "congreso", quien = "chasqui", nombre = "Un chasqui del Congreso", pide = {sur = true},
		dice = ["Llevo copias del Acta de la Independencia. También en quechua y en aimara, para el Alto Perú. ¿Quiere que se la lea?"],
		respuestas = [["Léala, que la escuche la tropa.", "«...romper los violentos vínculos que los ligaban a los reyes de España...». Esa parte siempre la aplauden."], ["No hace falta. Sabemos por qué peleamos.", "Entonces me ahorra saliva para los que todavía no saben. Buen viaje."], ["Siga, que esa carta vale más que nosotros.", "Pesa menos que un fusil y asusta más. Buen viaje."]]},
	{id = "carretera", quien = "vecina", nombre = "Una carretera", pide = {},
		dice = ["Hace un mes que no pasa una tropa de mulas sin que alguien le saque algo. ¿Usted también viene a sacar?"],
		respuestas = [["No, señora. Pase tranquila.", "Mire usted. Le voy a contar a mi marido y no me lo va a creer."], ["Le compro lo que pueda, a buen precio.", "Trato hecho. Le dejo un queso de yapa, por preguntar."]]},
	{id = "recluta", quien = "vecino", nombre = "Un muchacho", pide = {victorias = 2},
		dice = ["¿Es cierto que ganó sin cañones? En el pueblo no se habla de otra cosa. Yo quiero ir con usted."],
		respuestas = [["¿Cuántos años tenés?", "Dieciséis. Bueno, quince. Catorce, pero cumplo pronto."], ["Cuidá a tu familia. También es servir.", "Eso dijo mi madre. Se pusieron de acuerdo, ¿no?"], ["Volvé cuando sepas ensillar solo.", "¡Ya sé! ¡Espere y va a ver!"]]},
	{id = "azurduy", quien = "chasqui", nombre = "Un chasqui del Alto Perú", pide = {victorias = 3},
		dice = ["Vengo de La Laguna. Mataron al comandante Padilla. Lo mataron cuando volvió a buscar a doña Juana, que estaba herida."],
		respuestas = [["¿Y ella?", "Vive. Y sigue peleando. Dicen que recuperó la cabeza de su marido con lanza en mano."], ["¿Quién manda ahora a su gente?", "Ella, ¿quién va a ser? Belgrano le mandó el despacho de teniente coronel."]]},
	{id = "cura", quien = "vecino", nombre = "El sacristán", pide = {},
		dice = ["El cura dice que matar es pecado, y después reparte la pólvora que guarda abajo del altar. Yo no sé qué pensar."],
		respuestas = [["Piense que Dios entiende.", "Ojalá. Porque la llave de la pólvora la tengo yo."], ["¿Cuánta pólvora tiene?", "Yo no dije nada. ¿Qué pólvora?"]]},
	{id = "desertor", quien = "soldado_rey", nombre = "Un desertor del rey", pide = {norte = true, victorias = 3},
		dice = ["¡No tire! Soy de Cochabamba. Me pusieron este uniforme a la fuerza. Yo solamente quiero volver a mi casa."],
		respuestas = [["Siga su camino, y sáquese esa casaca.", "Gracias. Tengo frío, pero más frío da que lo confundan a uno."], ["¿Cuántos quedan como usted?", "Más de los que cree el general. De noche, en el fogón, nadie habla del rey."]]},
	{id = "copla", quien = "gaucho", nombre = "Un gaucho de Güemes", pide = {con = "Güemes"},
		dice = ["Ya le hicimos una copla, jefe. «El que frenó en el valle / con treinta y un caballo flaco...». Nos falta el final."],
		respuestas = [["«...no le debe nada al rey / ni a la muerte ni al tabaco».", "¡Eso! ¡Vicente, anotá! Bueno, Vicente no sabe escribir. ¡Acordate, Vicente!"], ["El caballo no era tan flaco.", "La copla no miente, jefe. Exagera un poco, nomás."]]},
	{id = "maestro", quien = "oficial", nombre = "Un ayudante de Belgrano", pide = {con = "Belgrano"},
		dice = ["El general donó los cuarenta mil pesos de su premio para fundar cuatro escuelas. Y anda con las botas remendadas."],
		respuestas = [["Alguien tendría que regalarle botas.", "Ya probamos. Las mandó al hospital."], ["Las escuelas van a durar más que las botas.", "Eso mismo dice él. Ojalá las hagan."]]},
	{id = "guemes", quien = "Güemes", nombre = "Güemes", pide = {con = "Güemes", grado = 2},
		dice = ["Lo venía siguiendo hace media legua y no me vio. Si yo fuera realista, usted estaría a pie."],
		respuestas = [["Lo vi hace rato. No quise asustarlo.", "¡Ja! Mentira, pero bien dicha. Así se contesta."], ["No va a volver a pasar.", "Va a volver a pasar. La cosa es que pase una sola vez por camino."]]},
	{id = "belgrano", quien = "Belgrano", nombre = "Belgrano", pide = {con = "Belgrano", grado = 2, sur = true},
		dice = ["Salgo a caminar porque el médico me prohibió cabalgar. No se lo cuente a nadie: tampoco puedo caminar."],
		respuestas = [["Descanse, mi general. Nosotros cuidamos el camino.", "Ya voy a descansar. Primero quiero ver un país."], ["¿Lo acompaño un trecho?", "Hasta aquel algarrobo. Y cuénteme de su gente, no de la guerra."]]},
	{id = "pueblo_rey", quien = "vecina", nombre = "Una vecina", pide = {realista = true},
		dice = ["En la plaza todos gritamos «viva el rey». Es que hay un cañón en la plaza, ¿sabe?"],
		respuestas = [["¿Y en su casa qué gritan?", "En mi casa hablamos bajito. Pero hace tres noches que estoy cosiendo algo celeste."], ["Pronto no va a hacer falta.", "Eso dijeron los del año trece. Pero usted tiene cara de quedarse."]]},
	{id = "sanmartin", quien = "chasqui", nombre = "Un chasqui de Cuyo", pide = {victorias = 6, grado = 2},
		dice = ["Vengo de Mendoza. Allá hasta las campanas las funden para hacer cañones. San Martín quiere cruzar la cordillera."],
		respuestas = [["¿Los Andes? ¿Con un ejército?", "Eso le dijeron todos. Él contesta que lo que no lo deja dormir no son los enemigos, sino esos montes."], ["Dígale que acá le cuidamos la espalda.", "Eso mismo quiere oír. Dice que el norte es la puerta y Güemes, la tranca."]]},
]


## La charla que toca en este viaje, o vacío. e es la partida; desde y hasta, los lugares del camino, como en Campania.LUGARES.
static func en_el_camino(e: Dictionary, desde: Dictionary, hasta: Dictionary) -> Dictionary:
	var vistas: Array = e.get("charlas", [])
	var l := CAMINO.filter(func(x: Dictionary): return not x.id in vistas and _toca(x.pide, e, desde, hasta))
	return l.pick_random() if l else {}


static func _toca(p: Dictionary, e: Dictionary, desde: Dictionary, hasta: Dictionary) -> bool:
	var lat: float = (desde.lat + hasta.lat) / 2
	if p.has("norte") and lat < -24.6 or p.has("sur") and lat > -24.9 or p.has("sin") and e.jefe or p.has("con") and e.jefe != p.con:
		return false
	return e.grado >= p.get("grado", 0) and e.victorias >= p.get("victorias", 0) and (not p.has("realista") or desde.has("realista") or hasta.has("realista"))
