extends RefCounted
## La campaña sin nada de dibujo: lugares, caminos, días, plata, hombres, eventos y guardado.
## Los valores para ajustar jugando están todos acá arriba. Las reglas salen del doc del mundo abierto.

const Reglas := preload("res://scripts/reglas.gd")
const Habilidades := preload("res://scripts/habilidades.gd")
const Categorias := preload("res://scripts/categorias.gd")
const Leales := preload("res://scripts/leales.gd")
const Promesas := preload("res://scripts/promesas.gd")
const Jefes := preload("res://scripts/jefes.gd")
const Red := preload("res://scripts/red.gd")
const Banderas := preload("res://scripts/banderas.gd")
const Copla := preload("res://scripts/copla.gd")
const VERSION := 1

## lado: de qué lado va el nombre en el mapa (-1 izquierda, 1 derecha).
## guarnicion: con cuántos defensores empieza. tablero: cómo es la ciudad en un asalto (Reglas.CIUDADES).
## realista: empieza en manos del rey. capital: ahí se defiende mejor y se cobra el doble.
const LUGARES := {
	"jujuy": {nombre = "Jujuy", guarnicion = 120, tablero = "ciudad", lado = -1, ciudad = true, lon = -65.28, lat = -24.22, voluntarios = 40,
		texto = "San Salvador de Jujuy, la puerta de la Quebrada. La vaciaron en el éxodo de 1812 y ya la ocuparon varias veces."},
	"salta": {nombre = "Salta", guarnicion = 240, tablero = "ciudad", lado = -1, ciudad = true, lon = -65.41, lat = -24.86, voluntarios = 100, jefe = "Güemes",
		texto = "La base de Güemes, gobernador de Salta, que sostiene la frontera con sus gauchos."},
	"oran": {nombre = "Orán", guarnicion = 100, tablero = "monte", lado = 1, ciudad = true, lon = -64.32, lat = -23.13, voluntarios = 40,
		texto = "San Ramón de la Nueva Orán, entre el monte y la selva. Del otro lado del río empieza la zona realista de Tarija."},
	"tucuman": {nombre = "Tucumán", guarnicion = 240, tablero = "ciudad", lado = 1, ciudad = true, lon = -65.21, lat = -26.92, voluntarios = 100, jefe = "Belgrano",
		texto = "Acá se declaró la independencia en julio. Belgrano rehace el Ejército del Norte en la Ciudadela."},
	"humahuaca": {nombre = "Humahuaca", guarnicion = 80, tablero = "quebrada", lado = -1, ciudad = false, lon = -65.30, lat = -22.98, voluntarios = 15,
		texto = "El último pueblo grande antes del Alto Perú. Las avanzadas realistas de Tupiza andan cerca."},
	"tilcara": {nombre = "Tilcara", guarnicion = 60, tablero = "quebrada", lado = -1, ciudad = false, lon = -65.36, lat = -23.42, voluntarios = 15,
		texto = "Un pueblo de la Quebrada, entre cerros de colores. El camino pasa angosto junto al río."},
	"ledesma": {nombre = "Ledesma", guarnicion = 60, tablero = "monte", lado = 1, ciudad = false, lon = -64.79, lat = -23.83, voluntarios = 15,
		texto = "Un viejo fuerte y una hacienda de caña, al borde de las yungas."},
	"metan": {nombre = "Metán", guarnicion = 60, tablero = "valle", lado = 1, ciudad = false, lon = -64.97, lat = -25.50, voluntarios = 15,
		texto = "Posta de carretas en el camino real, a mitad de viaje entre Salta y Tucumán."},
	"tupiza": {nombre = "Tupiza", guarnicion = 170, tablero = "quebrada", realista = true, lado = -1, ciudad = true, lon = -65.78, lat = -21.38, voluntarios = 40,
		texto = "Entre cerros colorados, el cuartel desde donde los realistas bajan a la Quebrada."},
	"tarija": {nombre = "Tarija", guarnicion = 150, tablero = "valle", realista = true, lado = 1, ciudad = true, lon = -64.73, lat = -21.53, voluntarios = 40,
		texto = "Un valle templado de viñas y montoneros. Sus paisanos pelean por la patria desde el primer día."},
	"potosi": {nombre = "Potosí", guarnicion = 260, tablero = "capital", realista = true, capital = true, lado = -1, ciudad = true, lon = -65.75, lat = -19.58, voluntarios = 60,
		texto = "La Villa Imperial, al pie del Cerro Rico. Con su plata el rey paga la guerra."},
	# Aldeas: pueblos chicos sobre los caminos. Los que quedaban muy juntos están algo corridos, para que se lean.
	# sigue: de qué lugar dependen, para saber su bando en una partida de antes de que existieran.
	"purmamarca": {nombre = "Purmamarca", guarnicion = 40, tablero = "quebrada", aldea = true, sigue = "jujuy", lado = -1, ciudad = false, lon = -65.72, lat = -23.80, voluntarios = 8,
		texto = "Casas de adobe y una capilla vieja al pie de un cerro de siete colores."},
	"camposanto": {nombre = "Campo Santo", guarnicion = 40, tablero = "monte", aldea = true, sigue = "salta", lado = 1, ciudad = false, lon = -64.86, lat = -24.62, voluntarios = 8,
		texto = "Cañaverales junto al fuerte de Cobos, en el camino de las carretas."},
	"sancarlos": {nombre = "San Carlos", guarnicion = 40, tablero = "valle", aldea = true, sigue = "salta", lado = -1, ciudad = false, lon = -65.94, lat = -25.89, voluntarios = 8,
		texto = "Un pueblo de los valles Calchaquíes donde muchos vecinos tiraban para el rey. Por acá se baja a Tucumán sin pasar por el camino real."},
	"rosario": {nombre = "Rosario de la Frontera", guarnicion = 40, tablero = "valle", aldea = true, sigue = "metan", lado = 1, ciudad = false, lon = -64.95, lat = -25.98, voluntarios = 8,
		texto = "Creció junto a un viejo fuerte de la frontera con el Chaco. Tiene baños de agua caliente."},
	"trancas": {nombre = "Trancas", guarnicion = 40, tablero = "valle", aldea = true, sigue = "tucuman", lado = -1, ciudad = false, lon = -65.30, lat = -26.38, voluntarios = 8,
		texto = "Posta y villa de estancieros, la última parada antes de Tucumán."},
	"yavi": {nombre = "Yavi", guarnicion = 60, tablero = "quebrada", realista = true, aldea = true, sigue = "tupiza", lado = -1, ciudad = false, lon = -65.50, lat = -22.30, voluntarios = 8,
		texto = "El pueblo del marqués de Yavi, que se pasó a los patriotas, en plena Puna. Quien lo tiene vigila la entrada a la Quebrada."},
	"suipacha": {nombre = "Suipacha", guarnicion = 50, tablero = "quebrada", realista = true, aldea = true, sigue = "tupiza", lado = 1, ciudad = false, lon = -65.50, lat = -21.86, voluntarios = 8,
		texto = "Acá, junto al río, el Ejército del Norte ganó su primera batalla, en noviembre de 1810."},
	"cotagaita": {nombre = "Cotagaita", guarnicion = 90, tablero = "quebrada", realista = true, aldea = true, sigue = "potosi", lado = -1, ciudad = false, lon = -65.66, lat = -20.82, voluntarios = 8,
		texto = "Los realistas la fortificaron en 1810 y frenaron ahí a los patriotas. Es la llave del camino a Potosí."},
	"vitichi": {nombre = "Vitichi", guarnicion = 60, tablero = "quebrada", realista = true, aldea = true, sigue = "potosi", lado = 1, ciudad = false, lon = -65.49, lat = -20.22, voluntarios = 8,
		texto = "Un pueblo de arrieros y huertas, donde descansan las tropas que van y vienen de Potosí."},
	"sanlorenzo": {nombre = "San Lorenzo", guarnicion = 60, tablero = "valle", realista = true, aldea = true, sigue = "tarija", lado = -1, ciudad = false, lon = -65.02, lat = -21.14, voluntarios = 12,
		texto = "El pago del Moto Méndez, que junta montoneros en el valle aunque los realistas ocupen el pueblo."},
	"concepcion": {nombre = "Concepción", guarnicion = 50, tablero = "valle", realista = true, aldea = true, sigue = "tarija", lado = 1, ciudad = false, lon = -64.20, lat = -21.70, voluntarios = 8,
		texto = "Viñas y molinos en un valle templado, al sur de Tarija."},
	"padcaya": {nombre = "Padcaya", guarnicion = 60, tablero = "monte", realista = true, aldea = true, sigue = "tarija", lado = -1, ciudad = false, lon = -64.74, lat = -22.10, voluntarios = 8,
		texto = "Donde el camino de Orán sale del monte y empieza a subir hacia Tarija."},
}
## De dónde a dónde, días, terreno de las peleas y por dónde pasa (longitud y latitud).
## parte: qué parte es de un camino largo cortado por una aldea; reparte la chance de que pase algo.
## Las partidas guardadas usan el número de cada camino: los nuevos van al final.
const CAMINOS := [
	{a = "humahuaca", b = "tilcara", dias = 1, terreno = "quebrada", por = [Vector2(-65.30, -23.12), Vector2(-65.34, -23.28)]},
	{a = "purmamarca", b = "jujuy", dias = 1, parte = .5, terreno = "quebrada", por = [Vector2(-65.62, -23.93), Vector2(-65.48, -24.04), Vector2(-65.36, -24.13)]},
	{a = "jujuy", b = "salta", dias = 2, terreno = "lomas", por = [Vector2(-65.29, -24.36), Vector2(-65.37, -24.50), Vector2(-65.35, -24.68)]},
	{a = "jujuy", b = "ledesma", dias = 2, terreno = "monte", por = [Vector2(-65.14, -24.27), Vector2(-64.98, -24.22), Vector2(-64.86, -24.04)]},
	{a = "ledesma", b = "oran", dias = 3, terreno = "monte", por = [Vector2(-64.66, -23.70), Vector2(-64.52, -23.52), Vector2(-64.40, -23.32)]},
	{a = "humahuaca", b = "oran", dias = 4, terreno = "quebrada", por = [Vector2(-65.15, -22.99), Vector2(-65.00, -23.10), Vector2(-64.82, -23.06), Vector2(-64.60, -23.15)]},
	{a = "camposanto", b = "metan", dias = 2, parte = .67, terreno = "lomas", por = [Vector2(-64.88, -24.86), Vector2(-64.98, -25.14), Vector2(-64.93, -25.32)]},
	{a = "metan", b = "rosario", dias = 1, parte = .33, terreno = "llano", por = [Vector2(-64.94, -25.72)]},
	{a = "humahuaca", b = "yavi", dias = 2, parte = .5, terreno = "quebrada", por = [Vector2(-65.36, -22.80), Vector2(-65.44, -22.62), Vector2(-65.54, -22.46)]},
	{a = "oran", b = "padcaya", dias = 3, parte = .75, terreno = "monte", por = [Vector2(-64.36, -22.80), Vector2(-64.48, -22.50), Vector2(-64.62, -22.28)]},
	{a = "tupiza", b = "sanlorenzo", dias = 2, parte = .67, terreno = "quebrada", por = [Vector2(-65.50, -21.30), Vector2(-65.24, -21.28)]},
	{a = "tupiza", b = "cotagaita", dias = 2, parte = .4, terreno = "quebrada", por = [Vector2(-65.78, -21.15)]},
	{a = "tilcara", b = "purmamarca", dias = 1, parte = .5, terreno = "quebrada", por = [Vector2(-65.42, -23.55), Vector2(-65.56, -23.70)]},
	{a = "salta", b = "camposanto", dias = 1, parte = .33, terreno = "lomas", por = [Vector2(-65.22, -24.84), Vector2(-65.04, -24.72)]},
	{a = "jujuy", b = "camposanto", dias = 2, terreno = "monte", por = [Vector2(-65.14, -24.34), Vector2(-65.00, -24.50)]},
	{a = "salta", b = "sancarlos", dias = 3, terreno = "quebrada", por = [Vector2(-65.50, -25.05), Vector2(-65.63, -25.35), Vector2(-65.78, -25.66)]},
	{a = "sancarlos", b = "tucuman", dias = 4, terreno = "lomas", por = [Vector2(-65.90, -26.20), Vector2(-65.76, -26.55), Vector2(-65.55, -26.84), Vector2(-65.36, -26.90)]},
	{a = "rosario", b = "trancas", dias = 1, parte = .33, terreno = "llano", por = [Vector2(-65.05, -26.12), Vector2(-65.18, -26.26)]},
	{a = "trancas", b = "tucuman", dias = 1, parte = .33, terreno = "llano", por = [Vector2(-65.22, -26.62)]},
	{a = "yavi", b = "suipacha", dias = 1, parte = .25, terreno = "quebrada", por = [Vector2(-65.46, -22.12), Vector2(-65.52, -22.00)]},
	{a = "suipacha", b = "tupiza", dias = 1, parte = .25, terreno = "quebrada", por = [Vector2(-65.60, -21.70), Vector2(-65.70, -21.54)]},
	{a = "padcaya", b = "tarija", dias = 1, parte = .25, terreno = "lomas", por = [Vector2(-64.79, -21.88), Vector2(-64.70, -21.70)]},
	{a = "sanlorenzo", b = "tarija", dias = 1, parte = .33, terreno = "lomas", por = [Vector2(-64.90, -21.30), Vector2(-64.80, -21.42)]},
	{a = "concepcion", b = "tarija", dias = 1, terreno = "lomas", por = [Vector2(-64.46, -21.58)]},
	{a = "concepcion", b = "padcaya", dias = 1, terreno = "monte", por = [Vector2(-64.36, -21.88), Vector2(-64.56, -22.00)]},
	{a = "cotagaita", b = "vitichi", dias = 1, parte = .2, terreno = "quebrada", por = [Vector2(-65.52, -20.55)]},
	{a = "vitichi", b = "potosi", dias = 2, parte = .4, terreno = "quebrada", por = [Vector2(-65.56, -20.00), Vector2(-65.70, -19.80)]},
]
const INICIO := "jujuy"
## El capítulo 1 se cierra cuando todas estas son patriotas a la vez.
const OBJETIVO := ["tupiza", "potosi"]
const PLATA := 20
const FUERZA := 10  # hombres de cada una de las tres fichas del comienzo
## Cuántos hombres y unidades se pueden llevar. e.grado es el lugar en esta lista.
const GRADOS := [
	{nombre = "Sin jefe", tope = 60, fichas = 5},
	{nombre = "Capitán", tope = 170, fichas = 8},
	{nombre = "Mayor", tope = 220, fichas = 8},
	{nombre = "Teniente coronel", tope = 270, fichas = 8},
	{nombre = "Coronel", tope = 320, fichas = 8},
]
## Contratos con un general: ganar unas batallas contra GRANDE hombres o más antes de que venza el plazo.
## Cada uno cumplido es un ascenso, hasta coronel.
## Lo que da cada general al firmar, salvo que el contrato anterior haya vencido: pesos y gente (C caballería, I infantería).
const PAGA_GENERAL := {"Güemes": {adelanto = 450, tipo = "C", hombres = 20}, "Belgrano": {adelanto = 600, tipo = "I", hombres = 30}}
const ADELANTO := 600  # lo que daban todos en las partidas viejas
const NOMBRE_MAX := 24
## Ofensivas patriotas: cada tanto un general ataca un pueblo del rey (nunca los del objetivo). Se puede ir con él:
## hay que marchar sobre el pueblo antes de que venza el plazo, y sus hombres pelean en el asalto.
const PRIMERA_OFENSIVA := 50  # días desde que firmás por primera vez
const ENTRE_OFENSIVAS := [60, 90]
const PLAZO_OFENSIVA := 15
const CHANCE_OFENSIVA := .45  # de que lo tomen sin vos
const ALIADOS := {
	"Güemes": [{tipo = "C", hombres = 24, cat = 1, nombre = "Infernales de Güemes"}, {tipo = "I", hombres = 24, cat = 0, nombre = "Gauchos de Salta"}],
	"Belgrano": [{tipo = "I", hombres = 30, cat = 1, nombre = "Cazadores de Belgrano"}, {tipo = "F", hombres = 20, cat = 1, nombre = "Pardos y Morenos"}],
}
const CONTRATO := {victorias = 3, dias = 120, premio = 300}
const SEGUNDA := 100  # hasta cuántos hombres completa la tropa si el anterior venció: sin plata ni gente no se sale más del pozo
const FICHA_MIN := 5
const FICHA_MAX := Reglas.UNIDAD_MAX
const PARA_JEFE := 50
const GRADO_ELITE := 3  # desde teniente coronel se puede reclutar élite ya formada
## Caballería y cañones: solo con jefe y en las ciudades.
const DE_CIUDAD := ["C", "A"]
const BATERIA := 250  # los cañones, además de los hombres
const CANONES_MAX := Reglas.BATERIA_MAX  # hombres por batería
const CUPO := {"C": 2, "A": 1}  # unidades de cada tipo
const PAGA := 2  # pesos por hombre que tenía el rival; con 4 bastaban dos peleas para llegar a 50
const REPONE := 30  # días hasta que hay voluntarios de nuevo
## Con tantos hombres en pie, o más, los bandidos no se animan a pedir plata: se los puede cazar o dejar ir.
const RESPETO := 80
const PISO := 20  # con cuántos hombres se sigue, como mínimo, después de una derrota
const PISO_JEFE := 80  # lo mismo con jefe, una vez cada REPONE días
const DESCANSO := 3
## Cansancio: batallas o días sin descansar. Una escaramuza cuenta media batalla.
const CANSADA := [3.0, 30]
const AGOTADA := [5.0, 45]
const EVENTO := {"frontera": .6, "cercana": .4, "retaguardia": .2}
const PESOS := {"bandidos": 3.0, "voluntarios": 2.0, "mal_tiempo": 2.0, "dispersos": 2.0, "saqueadores": 1.5}
const SOLO_CERCA := ["dispersos", "saqueadores"]  # no aparecen en la retaguardia
const PESOS_FRONTERA := {"ejercito": 1.5, "emboscada": 1.0}  # se suman en la frontera cuando ya hay jefe
## Cuántos son: entre de y a por cada hombre propio en pie, con piso y tope. crece: lo que sube el tope con cada ascenso.
const RIVALES := {
	"sitio": {de = 1.0, a = 1.0, tope = 400, nombre = "Columna realista", paga = 3},
	"defensa": {de = 1.0, a = 1.0, tope = 400, nombre = "Columna realista", paga = 3},
	"asalto": {de = 1.0, a = 1.0, tope = 400, nombre = "Guarnición realista", paga = 3},
	"bandidos": {de = .45, a = .8, tope = 40, fichas = ["I", "F", "I"], nombre = "Bandidos", huye = .5},
	"dispersos": {de = .45, a = .8, tope = 40, fichas = ["F", "I", "F"], nombre = "Realistas dispersos", moral = 0},
	"saqueadores": {de = .7, a = 1.1, tope = 60, fichas = ["I", "F", "C"], nombre = "Saqueadores realistas"},
	"patrulla": {de = .65, a = 1.0, piso = 80, tope = 120, crece = 30, nombre = "Patrulla realista", paga = 3},
	"caravana": {de = .25, a = .4, piso = 20, tope = 40, fichas = ["I", "F", "I"], nombre = "Escolta de la caravana", paga = 6},
	"campamento": {de = .7, a = 1.0, piso = 60, tope = 140, crece = 30, nombre = "Campamento realista", paga = 3, moral = 0},
	"emboscada": {de = .7, a = 1.05, piso = 30, tope = 150, crece = 30, nombre = "Emboscada realista", paga = 3},
	"ejercito": {de = .85, a = 1.25, piso = 120, tope = 240, crece = 20, nombre = "Ejército realista", paga = 3},
}
## Unidades de los rivales que no tienen lista propia: las primeras 3 a 8, según cuántos hombres sean.
const COLUMNA := ["I", "F", "C", "I", "G", "A", "F", "I"]
## Qué categoría tiene cada unidad de los rivales, en el orden de sus fichas y sin contar al general.
## Una lista por grado del jugador; la última vale para los que siguen.
const CALIDAD := {
	"bandidos": [[0]],
	"dispersos": [[0, 1, 0]],
	"saqueadores": [[0, 1, 0]],
	"patrulla": [[1, 0, 1, 0], [1, 1, 0, 1], [1, 1, 1], [1, 2, 1, 1], [2, 1, 1, 1]],
	"caravana": [[1, 0, 1], [1]],
	"campamento": [[1, 0, 0], [1, 0, 1], [1, 1, 0], [1, 1, 1]],
	"emboscada": [[1, 0, 1], [1, 0, 1], [1, 1, 2, 1], [2, 1, 1]],
	"ejercito": [[1, 1, 0], [1, 1, 0], [1, 2, 1, 0], [2, 1, 1, 2, 0], [2, 1, 2, 1, 0]],
}
## Los ejércitos de los jefes principales del rey: mezclados también, con una o dos unidades de élite.
const CALIDAD_JEFE := [[1, 2, 1, 0], [1, 2, 1, 0], [2, 1, 2, 0, 1, 3, 1], [2, 1, 3, 1, 2, 0, 1], [3, 2, 1, 2, 1, 0, 3]]
const JEFES := ["Olañeta", "La Serna", "Valdés"]
const CON_JEFE := .3  # chance de que un ejército o una columna lo mande uno de ellos
## Cuanto más alto tu grado, más gente mandan contra vos: parte de más por cada ascenso, tope incluido.
const POR_GRADO := .1
const GRANDE := 80  # desde cuántos rivales cuenta como batalla y no como escaramuza
const AGUANTE := 12  # rondas a resistir si se los espera en posición
## Expediciones: salir a buscar pelea desde una ciudad o un pueblo y volver.
const EXPEDICIONES := {
	"alrededores": {nombre = "Los alrededores", chance = .1, pesos = {"bandidos": 3.0, "dispersos": 2.0, "saqueadores": 1.5, "voluntarios": 1.0}},
	"territorio": {nombre = "Territorio realista", chance = .15, pesos = {"patrulla": 3.0, "caravana": 2.0, "campamento": 1.5, "emboscada": 1.5, "ejercito": 1.0}},
}
const CADA := 10  # días sin novedad hasta preguntar si se sigue
const VUELTA := 2
const HASTA_LA_BASE := 5  # días hasta la base del general después de una derrota
## Desde este día en territorio realista los salen a buscar: suma a la chance y multiplica los ejércitos.
const BUSCADOS := {dia = 20, chance = .05, ejercito = 4.0}
const ENCUENTRAN := .25  # chance de que descubran a la tropa escondida
## Partidas que se sabe que andan en los caminos: si pasás por ahí, te las cruzás.
const PARTIDAS := 3
const NUEVA_PARTIDA := .2  # por día

## La guerra por las ciudades. Empieza cuando ya hay jefe: cada tanto una columna sitia una ciudad patriota.
const PRIMER_SITIO := 40  # días desde que firmás por primera vez
const ENTRE_SITIOS := [60, 90]
const REINTENTA := 15  # si ninguna ciudad les conviene, refuerzan y vuelven a mirar
const PLAZO_SITIO := 10  # días hasta el asalto
const COLUMNA_REALISTA := {de = 110, a = 160, crece = 30, tope = 320}
## Si nadie la ayuda, chance de que caiga según cuántos realistas haya por defensor.
const CAE := [[1.0, .2], [1.25, .35], [1.5, .5], [2.0, .6], [99.0, .7]]
## Cuántos lugares patriotas llegan a ocupar antes de frenar para no quedar estirados, según la dificultad.
const AVANZAN := {"facil": 2, "normal": 4, "dificil": 99}
const RECUPERAN := 1 / 80.0  # chance por día de que los gauchos recuperen solos un lugar ocupado
const CRECE := {0: 2, 1: 5}  # hombres por día que recupera una guarnición, patriota y realista
const RECIEN_TOMADA := 60
const PREMIO_CIUDAD := 500
const PREMIO_CAPITAL := 1000
const PREMIO_ALDEA := 150
const CODICIA := .3  # qué tanto tienta a los sitiadores una aldea, por floja que esté
const CERCANA := 6  # hasta a cuántos días de la frontera es zona cercana
## En qué se puede gastar para defender una ciudad propia.
const DEFENSAS := {
	"barricada": {nombre = "Barricadas", costo = 60, tope = Reglas.BARRICADAS_MAX},
	"canon": {nombre = "Cañón de plaza", costo = 250, tope = 1},
	"viveres": {nombre = "Víveres", costo = 80, tope = 1},
	"milicia": {nombre = "10 milicianos", costo = 40, tope = 99},
}
const ARTILLEROS_PLAZA := 10
const EN_LINEA := 150  # vecinos que salen a pelear con el jugador; los demás cuidan las casas
const VIVERES_DIAS := 5  # cuánto más resiste el sitio con víveres
const MILICIA_MAX := 2.0  # hasta cuántas veces la guarnición original
## Cuando el que sitia es el jugador.
const TANDA := 5  # días
const RACION := 5  # hombres que comen con un peso por día
const HAMBRE := .1  # parte de la guarnición que se pierde por tanda
const BOMBARDEO := .06  # y la que suman los cañones, que además voltean una barricada
const SOCORRO_REALISTA := .2  # chance por tanda de que llegue una columna a romper el sitio
const QUIEBRA := 10  # días de sitio para que tengan la moral baja y se los pueda intimar
const SE_RINDEN := .6
const ESPIAS := 60
const ERROR_ESPIAS := .25

## Probabilidad de lluvia y de nieve según la zona: [en la época, el resto del año]. Llueve sobre todo de noviembre a
## marzo. En el norte no nieva: solo en «puna», lo que está pegado a la cordillera, de junio a septiembre. El clima no
## cambia las reglas.
const CLIMAS := {
	"quebrada": {lluvia = [.15, .05]}, "puna": {lluvia = [.15, .05], nieve = [.4, .1]}, "monte": {lluvia = [.5, .2]},
	"lomas": {lluvia = [.4, .12]}, "llano": {lluvia = [.35, .1]},
}
const CON_NIEVE := ["potosi"]  # los lugares de la puna; al sumar los Andes, van acá
const MESES := ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]

static var ARCHIVO := "user://campania.sav"  # el guardado automático; las pruebas usan otro
const PARTIDAS_GUARDADAS := 3
static var e := {}  # la partida
static var viaje := {}  # {desde, hasta, camino, dias, evento}
static var pelea := {}  # lo que lee la batalla; vacío es la batalla del valle suelta
static var novedad := {}  # {titulo, texto} para mostrar al volver al mapa
static var dado := RandomNumberGenerator.new()


# --- Partida ---

static func nueva(nivel: String, nombre_ := "") -> void:
	e = {
		version = VERSION, nivel = nivel, nombre = limpiar_nombre(nombre_), ofensiva = {}, proxima_ofensiva = PRIMERA_OFENSIVA, dia = 0, lugar = INICIO, plata = PLATA,
		ejercito = [{tipo = "G", hombres = FUERZA, cat = Categorias.ENLISTADOS, exp = Categorias.DESDE[Categorias.ENLISTADOS]}, {tipo = "I", hombres = FUERZA, cat = 0, exp = 0.0}, {tipo = "F", hombres = FUERZA, cat = 0, exp = 0.0}],
		peleas = 0.0, sin_descanso = 0, voluntarios = {}, repone = {}, partidas = [], victorias = 0, derrotas = 0, jefe = "",
		grado = 0, expedicion = {}, ayuda = -REPONE, contrato = {}, cumplidos = 0, vencido = false, carta = "",
		ciudades = {}, sitio = {}, ataque = 0, noticias = [], espiado = -99, perdida = false, columna = 0,
		experiencia = 0, habilidades = [], cerrado = 0,
	}
	_con_memoria(e)
	_fundar(e)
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


## Lo que muestra la tarjeta de una partida, o vacío si no hay.
static func datos(n: int) -> Dictionary:
	var d := _leer(n)
	if d.is_empty():
		return {}
	var total := 0
	for f: Dictionary in d.ejercito:
		total += de_ficha(f)
	return {nombre = d.get("nombre", ""), lugar = d.lugar, fecha = fecha(d.dia), hombres = total, grado = GRADOS[d.grado].nombre if d.jefe else "Sin grado", cerrado = d.cerrado > 0}


## Una línea para reconocer la partida, o "" si no hay.
static func resumen(n: int) -> String:
	var d := datos(n)
	if d.is_empty():
		return ""
	return "%s%s, %s, %d hombres%s" % [d.nombre + ": " if d.nombre else "", LUGARES[d.lugar].nombre, d.fecha, d.hombres, ", capítulo 1 cumplido" if d.cerrado else ""]


## Borra el archivo de una partida. Devuelve si ya no está.
static func borrar(n: int) -> bool:
	if FileAccess.file_exists(archivo(n)):
		DirAccess.remove_absolute(archivo(n))
	return not FileAccess.file_exists(archivo(n))


static func hay_guardada() -> bool:
	return not _leer(0).is_empty()


static func hay_para_cargar() -> bool:
	return range(PARTIDAS_GUARDADAS + 1).any(func(n: int): return not _leer(n).is_empty())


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
	if not (d is Dictionary and d.get("version") == VERSION and LUGARES.has(d.get("lugar"))):
		return {}
	if not d.has("grado"):
		# Partida de la beta anterior: ahí el general no daba plata
		d.merge({grado = 1 if d.jefe else 0, expedicion = {}, ayuda = -REPONE})
		d.plata += ADELANTO if d.jefe else 0
	if not d.has("contrato"):
		# De antes de los contratos: el que ya tenía jefe empieza el primero ahora
		d.merge({contrato = _contrato(d.jefe, d.dia) if d.jefe else {}, cumplidos = 0, vencido = false, carta = ""})
	if not d.has("ciudades"):
		# De antes de los asedios
		d.merge({ciudades = {}, sitio = {}, ataque = d.dia + PRIMER_SITIO, noticias = [], espiado = -99, perdida = false, columna = 0})
	_fundar(d)  # los lugares que no estaban cuando se guardó
	if not d.has("ofensiva"):
		d.merge({ofensiva = {}, proxima_ofensiva = d.dia + PRIMERA_OFENSIVA})
	if not d.has("experiencia"):
		# De antes de las habilidades: algo por lo que ya peleó
		d.merge({experiencia = d.victorias * Habilidades.POR_VICTORIA_VIEJA, habilidades = []})
	if d.ejercito.any(func(x): return x.tipo != "G" and not x.has("cat")):
		# De antes de las categorías: la tropa vale lo que valía, y se devuelve lo gastado en el árbol de diez
		for x: Dictionary in d.ejercito:
			if x.tipo != "G":
				x.merge({cat = Categorias.ENLISTADOS, exp = Categorias.DESDE[Categorias.ENLISTADOS]})
		for k: String in d.habilidades:
			d.experiencia += Habilidades.COSTO_VIEJO.get(k, 0)
		d.habilidades = []
	for x: Dictionary in d.ejercito:
		if not x.has("cat"):
			# De cuando la unidad del general no tenía categoría: valía lo que una de enlistados
			x.merge({cat = Categorias.ENLISTADOS, exp = Categorias.DESDE[Categorias.ENLISTADOS]})
	if not d.has("cerrado"):
		# De antes de los capítulos: si ya tenía las ciudades, el cierre se cuenta ahora
		d.cerrado = 0
		_cerrar_capitulo(d)
	_con_memoria(d)
	return d


## Lo que sumó la 0.9.8: sargentos, banderas, promesas, la memoria de los jefes, la red y la copla.
## animo: con qué moral de más o de menos empieza la próxima pelea. hechos: las batallas, para el recorrido del final.
static func _con_memoria(d: Dictionary) -> void:
	d.merge({sargentos = 0, leales = [], reserva = [], perdidas = [], palabra = [], cumplidas = [], rencor = {}, red = Red.vacia(), plan = {}, copla = [], hechos = [], animo = 0})
	Leales.repartir(d)


## cerrado es el día en que se cumplió el capítulo, o 0. Se cuenta una sola vez, aunque después caiga una ciudad.
static func _cerrar_capitulo(d: Dictionary) -> void:
	if not d.cerrado and d.jefe and OBJETIVO.all(func(k: String): return d.ciudades[k].bando == 0):
		d.cerrado = maxi(1, d.dia)
		d.noticias.append({clase = "capitulo", lugar = OBJETIVO[-1]})


## Los lugares que la partida todavía no conoce, con su bando y su guarnición.
static func _fundar(d: Dictionary) -> void:
	for k: String in LUGARES:
		if not d.voluntarios.has(k):
			d.voluntarios[k] = LUGARES[k].voluntarios
		if not d.ciudades.has(k):
			# Una aldea que no existía cuando se guardó es del bando que tenga el lugar del que depende
			var de: String = LUGARES[k].get("sigue", "")
			d.ciudades[k] = {bando = int(d.ciudades[de].bando if d.ciudades.has(de) else LUGARES[k].has("realista")), guarnicion = LUGARES[k].guarnicion, barricada = 1 if LUGARES[k].has("realista") else 0, canon = 0, viveres = 0}


# --- El nombre ---

static func limpiar_nombre(t: String) -> String:
	return t.replace("[", "").replace("]", "").strip_edges().left(NOMBRE_MAX)


## El nombre que eligió el jugador, o "".
static func nombre() -> String:
	return e.get("nombre", "")


## Cómo se lo nombra: "Capitán Paz", "Paz" si todavía no tiene grado, o "Vos".
static func tratamiento() -> String:
	var g: String = GRADOS[e.grado].nombre if e.get("grado", 0) else ""
	return " ".join([g, nombre()].filter(func(x: String): return x != "")) if g or nombre() else "Vos"


# --- La pelea guardada (en Difícil no se la puede deshacer saliendo) ---

static func guardar_pelea(estado: Dictionary) -> void:
	var p := pelea.duplicate()
	p.erase("reanudar")
	e.batalla = {pelea = p, viaje = viaje, estado = estado}
	guardar()


## Deja lista la pelea que quedó a medias. Devuelve si había.
static func reanudar() -> bool:
	if not e.has("batalla"):
		return false
	pelea = e.batalla.pelea.duplicate(true)
	viaje = e.batalla.viaje.duplicate(true)
	pelea.reanudar = e.batalla.estado
	return true


# --- Cuentas ---

## Los de una ficha, con los heridos y huidos que se reincorporan al terminar la expedición.
static func de_ficha(f: Dictionary) -> int:
	return f.hombres + f.get("fuera", 0)


static func hombres() -> int:
	var n := 0
	for f: Dictionary in e.ejercito:
		n += de_ficha(f)
	return n


## Los que pueden pelear ahora.
static func en_pie() -> int:
	var n := 0
	for f: Dictionary in e.ejercito:
		n += f.hombres
	return n


static func tope() -> int:
	return GRADOS[e.grado].tope


static func max_fichas() -> int:
	return GRADOS[e.grado].fichas


static func cuantas(tipo: String) -> int:
	return e.ejercito.filter(func(f): return f.tipo == tipo).size()


static func _unix(dia: int) -> int:
	return Time.get_unix_time_from_datetime_dict({year = 1816, month = 9, day = 1, hour = 12, minute = 0, second = 0}) + dia * 86400


static func fecha(dia: int = e.dia) -> String:
	var d := Time.get_date_dict_from_unix_time(_unix(dia))
	return "%d de %s de %d" % [d.day, MESES[d.month - 1], d.year]


## 0 descansada, 1 cansada, 2 agotada
static func cansancio() -> int:
	if e.peleas >= AGOTADA[0] or e.sin_descanso >= AGOTADA[1]:
		return 2
	return 1 if e.peleas >= CANSADA[0] or e.sin_descanso >= CANSADA[1] else 0


## Todos los caminos que salen de un lugar: [[índice, destino], ...]
static func caminos_de(l: String) -> Array:
	var r := []
	for i in CAMINOS.size():
		if CAMINOS[i].a == l:
			r.append([i, CAMINOS[i].b])
		elif CAMINOS[i].b == l:
			r.append([i, CAMINOS[i].a])
	return r


## Los que llevan a un lugar patriota.
static func salidas(l: String) -> Array:
	return caminos_de(l).filter(func(s): return propia(s[1]))


## Los que llevan a una ciudad realista, que se puede conquistar.
static func frentes(l: String) -> Array:
	return caminos_de(l).filter(func(s): return not propia(s[1]))


static func partida_en(camino: int) -> Dictionary:
	for p: Dictionary in e.partidas:
		if p.camino == camino:
			return p
	return {}


## La zona más peligrosa de las dos puntas.
static func zona_de(camino: int) -> String:
	var a := zona(CAMINOS[camino].a)
	var b := zona(CAMINOS[camino].b)
	return a if EVENTO[a] >= EVENTO[b] else b


## La chance de que pase algo en un camino. La de un camino largo se reparte entre sus partes.
static func chance_en(camino: int, zona := "") -> float:
	return 1 - pow(1 - EVENTO[zona if zona else zona_de(camino)], CAMINOS[camino].get("parte", 1.0))


static func cuantos(p: Dictionary) -> int:
	var r: Dictionary = RIVALES[p.clase]
	var sube := maxi(0, e.grado - 1)
	var mas: float = 1 + POR_GRADO * sube if r.has("crece") else 1.0
	return mini(clampi(roundi(p.k * en_pie() * mas), r.get("piso", 5), roundi((r.tope + r.get("crece", 0) * sube) * mas)), COLUMNA_REALISTA.tope)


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
				se_van += _desertan(ceili(en_pie() * .1))
		for k: String in e.repone.keys():
			if e.dia >= e.repone[k]:
				e.voluntarios[k] = LUGARES[k].voluntarios
				e.repone.erase(k)
		if e.contrato and e.dia > e.contrato.vence:
			e.contrato = {}
			e.vencido = true
			e.carta = "vencido"
		if e.partidas.size() < PARTIDAS and dado.randf() < NUEVA_PARTIDA:
			_nueva_partida()
		_guerra()
		Promesas.pasar_dia(e)
		if e.jefe:
			_presenta_macacha()  # las partidas de antes de que ella estuviera
		if e.red.gente:
			Red.pasar_dia(e)
		_vuelven_sargentos()
		if asalto_hoy():
			break
	return se_van


## Los sargentos que estaban con permiso o heridos.
static func _vuelven_sargentos() -> void:
	for x: Dictionary in Leales.vuelven(e):
		var n: int = sumar_gente(x.trae) if x.trae else 0
		noticia("Volvió %s" % x.nombre, "[b]%s[/b] está de vuelta con su unidad%s." % [x.nombre, " y trae [b]%d[/b] hombres que quieren pelear" % n if n else ", todavía flaco, pero en pie"], "voluntarios")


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
	var libres := range(CAMINOS.size()).filter(func(i: int): return propia(CAMINOS[i].a) and propia(CAMINOS[i].b) and partida_en(i).is_empty() and i != viaje.get("camino", -1))
	if libres.is_empty():
		return
	var c: int = libres[dado.randi() % libres.size()]
	var clase := "bandidos"
	if zona_de(c) != "retaguardia" and dado.randf() < .5:
		clase = "dispersos" if dado.randf() < .6 else "saqueadores"
	var r: Dictionary = RIVALES[clase]
	e.partidas.append({camino = c, clase = clase, k = dado.randf_range(r.de, r.a)})


# --- En el pueblo ---

static func descansar() -> void:
	var antes: int = e.dia
	pasar(DESCANSO, true)
	if e.dia - antes >= DESCANSO:  # un asalto puede cortar el descanso
		e.peleas = 0.0
		e.sin_descanso = 0


## Pesos por hombre.
static func costo(tipo: String, cat := Categorias.MILICIA) -> int:
	return Categorias.PRECIO[tipo][cat]


## Por qué no se pueden sumar n hombres de esa categoría a una ficha, o "" si se puede.
static func traba_reclutar(tipo: String, tiene: int, n: int, cat := Categorias.MILICIA) -> String:
	if tipo in DE_CIUDAD and e.grado == 0:
		return "Recién con un general"
	if tipo in DE_CIUDAD and not LUGARES[e.lugar].ciudad:
		return "Solo en las ciudades"
	if cat >= Categorias.PROFESIONALES:
		if e.grado == 0:
			return "Profesionales, recién con un general"
		if not LUGARES[e.lugar].ciudad:
			return "Profesionales y élite, solo en las ciudades"
		if cat == Categorias.ELITE and e.grado < GRADO_ELITE:
			return "Élite, desde el grado de %s" % GRADOS[GRADO_ELITE].nombre.to_lower()
	if hombres() + n > tope():
		return "%s podés llevar hasta %d hombres" % ["Sin jefe" if e.grado == 0 else "Con tu grado", tope()]
	var maximo := _maximo(tipo)
	if tiene + n > maximo:
		return "Hasta %d hombres por unidad" % maximo
	if e.voluntarios[e.lugar] < n:
		return "No quedan voluntarios acá"
	if e.plata < n * costo(tipo, cat):
		return "No te alcanza la plata"
	return ""


static func _pagar(tipo: String, n: int, cat: int) -> void:
	e.plata -= n * costo(tipo, cat)
	e.voluntarios[e.lugar] -= n
	if not e.repone.has(e.lugar):
		e.repone[e.lugar] = e.dia + REPONE


static func reclutar(i: int, n: int, cat := Categorias.MILICIA) -> void:
	var f: Dictionary = e.ejercito[i]
	if traba_reclutar(f.tipo, f.hombres, n, cat) == "":
		_pagar(f.tipo, n, cat)
		_sumar(f, n, cat, Categorias.DESDE[cat])


## Le entran n hombres a una ficha, y su experiencia y su categoría pasan a ser el promedio.
static func _sumar(f: Dictionary, n: int, cat: int, exp: float) -> void:
	Categorias.mezclar(f, de_ficha(f), n, cat, exp)
	f.hombres += n


## Por qué la unidad i no puede subir de categoría, o "" si puede.
static func traba_ascender(i: int) -> String:
	var f: Dictionary = e.ejercito[i]
	if f.cat == Categorias.ELITE:
		return "Ya es de élite"
	if f.exp < Categorias.DESDE[f.cat + 1]:
		return "Le falta experiencia: tiene %s de %d" % [decimal(f.exp), int(Categorias.DESDE[f.cat + 1])]
	return "No te alcanza la plata" if e.plata < costo_ascender(i) else ""


static func costo_ascender(i: int) -> int:
	var f: Dictionary = e.ejercito[i]
	return de_ficha(f) * Categorias.ascenso(f.tipo, f.cat)


static func ascender(i: int) -> void:
	if traba_ascender(i) == "":
		e.plata -= costo_ascender(i)
		e.ejercito[i].cat += 1


static func decimal(x: float) -> String:
	return ("%.1f" % (floorf(x * 10) / 10)).replace(".0", "").replace(".", ",")


static func traba_formar(tipo: String, cat := Categorias.MILICIA) -> String:
	if e.ejercito.size() >= max_fichas():
		return "%s podés llevar hasta %d unidades" % ["Sin jefe" if e.grado == 0 else "Con tu grado", max_fichas()]
	if cuantas(tipo) >= CUPO.get(tipo, FICHA_MAX):
		return "Ya tenés todas las que podés llevar"
	var t := traba_reclutar(tipo, 0, FICHA_MIN, cat)
	return "No te alcanza la plata" if t == "" and e.plata < costo_formar(tipo, cat) else t


static func costo_formar(tipo: String, cat := Categorias.MILICIA) -> int:
	return FICHA_MIN * costo(tipo, cat) + (BATERIA if tipo == "A" else 0)


static func formar(tipo: String, cat := Categorias.MILICIA) -> void:
	if traba_formar(tipo, cat) == "":
		_pagar(tipo, FICHA_MIN, cat)
		e.plata -= BATERIA if tipo == "A" else 0
		e.ejercito.append({tipo = tipo, hombres = FICHA_MIN, cat = cat, exp = Categorias.DESDE[cat]})
		Leales.repartir(e)


## La siguiente ficha del mismo tipo, o -1.
static func par(i: int) -> int:
	var n: int = e.ejercito.size()
	for k in range(1, n):
		if e.ejercito[(i + k) % n].tipo == e.ejercito[i].tipo:
			return (i + k) % n
	return -1


static func puede_dividir(i: int) -> bool:
	var f: Dictionary = e.ejercito[i]
	return f.tipo != "G" and f.hombres >= FICHA_MIN * 2 and e.ejercito.size() < max_fichas() and cuantas(f.tipo) < CUPO.get(f.tipo, FICHA_MAX)


static func dividir(i: int) -> void:
	if puede_dividir(i):
		var f: Dictionary = e.ejercito[i]
		var n: int = f.hombres / 2
		f.hombres -= n
		e.ejercito.insert(i + 1, {tipo = f.tipo, hombres = n, cat = f.cat, exp = f.exp})
		Leales.repartir(e)


static func puede_juntar(i: int) -> bool:
	var j := par(i)
	return j >= 0 and e.ejercito[i].hombres + e.ejercito[j].hombres <= FICHA_MAX


static func juntar(i: int) -> void:
	if puede_juntar(i):
		var j := par(i)
		var va: Dictionary = e.ejercito[maxi(i, j)]
		_sumar(e.ejercito[mini(i, j)], va.hombres, va.cat, va.exp)
		Banderas.juntar(e.ejercito[mini(i, j)], va)
		Leales.soltar(e, va)
		e.ejercito.remove_at(maxi(i, j))


static func puede_pasar(i: int) -> bool:
	var j := par(i)
	return j >= 0 and e.ejercito[i].hombres > FICHA_MIN and e.ejercito[j].hombres < FICHA_MAX


static func pasar_uno(i: int) -> void:
	if puede_pasar(i):
		var f: Dictionary = e.ejercito[i]
		f.hombres -= 1
		_sumar(e.ejercito[par(i)], 1, f.cat, f.exp)


# --- Viajar ---

## Arranca un viaje y sortea qué pasa. viaje.evento queda vacío si no pasa nada.
static func salir(camino: int) -> void:
	var c: Dictionary = CAMINOS[camino]
	viaje = {desde = e.lugar, hasta = c.b if c.a == e.lugar else c.a, camino = camino, dias = c.dias, terreno = c.terreno, evento = {}}
	var p := partida_en(camino)
	if p:
		viaje.evento = {clase = p.clase, k = p.k, hombres = cuantos(p), conocida = true}
		return
	var zona := zona_de(camino)
	if dado.randf() >= chance_en(camino):
		return
	var bolsa := {}
	for k: String in PESOS:
		if zona != "retaguardia" or not k in SOLO_CERCA:
			bolsa[k] = PESOS[k]
	if zona == "frontera" and e.grado > 0:
		bolsa.merge(PESOS_FRONTERA)
	viaje.evento = _sortear_evento(bolsa)


static func _sortear_evento(bolsa: Dictionary) -> Dictionary:
	var total := 0.0
	for k: String in bolsa:
		total += bolsa[k]
	var x := dado.randf() * total
	var clase := ""
	for k: String in bolsa:
		clase = k
		x -= bolsa[k]
		if x < 0:
			break
	var ev := {clase = clase}
	if RIVALES.has(clase):
		ev.k = dado.randf_range(RIVALES[clase].de, RIVALES[clase].a)
		ev.hombres = cuantos(ev)
	if clase == "ejercito":
		ev.jefe = _jefe_rival()
		if ev.jefe:
			ev.hombres = mini(COLUMNA_REALISTA.tope, ev.hombres + Jefes.de_mas(e, ev.jefe))
		ev.avistado = dado.randf() < .6
	if clase == "emboscada":
		# La caballería explora y los ve antes
		ev.descubierta = e.ejercito.any(func(f): return f.tipo == "C" and f.hombres > 0)
	_con_bandera(ev)
	return ev


## Un ejército del rey puede traer una bandera que te sacó: ev.bandera es cuál de e.perdidas.
static func _con_bandera(ev: Dictionary) -> void:
	if e.perdidas and ev.get("hombres", 0) >= GRANDE and dado.randf() < Banderas.APARECE:
		ev.bandera = dado.randi() % e.perdidas.size()


## El jefe principal del rey que manda un ejército, o "" si es un oficial cualquiera. Recién aparecen desde mayor.
static func _jefe_rival() -> String:
	var l := Jefes.disponibles(e, JEFES)
	return l[dado.randi() % l.size()] if l and e.grado > 1 and dado.randf() < CON_JEFE else ""


## Si los bandidos exigen un pago para dejar pasar, o la tropa ya los asusta.
static func piden_peaje() -> bool:
	return en_pie() < RESPETO


## Lo que piden los bandidos para dejar pasar.
static func rescate() -> int:
	return ceili(e.plata / 5.0)


static func pagar_rescate() -> void:
	e.plata -= rescate()


static func mal_tiempo() -> void:
	if e.expedicion.get("zona") == "conquista":
		pasar(1)
	else:
		viaje.dias += 1


## Suma hombres a la infantería, sin pasarse del tope. Van a la unidad menos fogueada, para no aguar a los veteranos.
## Devuelve cuántos entraron.
static func sumar_gente(n: int, cat := Categorias.MILICIA) -> int:
	n = clampi(n, 0, tope() - hombres())
	for i in n:
		var mejor := _con_lugar(["I"])
		if mejor.is_empty() and e.ejercito.size() < max_fichas() and n - i >= FICHA_MIN:
			mejor = {tipo = "I", hombres = 0, cat = cat, exp = Categorias.DESDE[cat]}
			e.ejercito.append(mejor)
			Leales.repartir(e)
		if mejor.is_empty():
			mejor = _con_lugar(["G", "F", "C"])
		if mejor.is_empty():
			return i
		_sumar(mejor, 1, cat, Categorias.DESDE[cat])
	return n


## De esos tipos, la ficha de menor categoría que todavía tenga lugar y, si empatan, la de menos hombres. O vacío.
static func _con_lugar(tipos: Array) -> Dictionary:
	var mejor := {}
	for f: Dictionary in e.ejercito:
		if f.tipo in tipos and de_ficha(f) < FICHA_MAX and (mejor.is_empty() or [f.get("cat", 0), de_ficha(f)] < [mejor.get("cat", 0), de_ficha(mejor)]):
			mejor = f
	return mejor


## Termina el viaje en su destino, o donde empezó. Devuelve los que desertaron en el camino.
static func llegar(donde := "") -> int:
	e.expedicion.erase("objetivo")
	e.erase("pendiente")
	var se_van := pasar(viaje.dias)
	e.lugar = refugio(donde if donde else viaje.hasta)
	viaje = {}
	e.expedicion = {}
	_reincorporar()
	guardar()
	return se_van


## Los heridos y los huidos vuelven a sus unidades.
static func _reincorporar() -> void:
	for f: Dictionary in e.ejercito:
		f.hombres = de_ficha(f)
		f.erase("fuera")


# --- Expediciones ---

## Las zonas a las que se puede salir desde acá.
static func zonas_de_expedicion() -> Array:
	if not sitio_en(e.lugar).is_empty():
		return []
	match zona(e.lugar):
		"frontera": return ["alrededores", "territorio"]
		"cercana": return ["alrededores"]
	return []


static func traba_expedicion(zona: String) -> String:
	return "Recién con un general" if zona == "territorio" and e.grado == 0 else ""


static func salir_expedicion(zona: String) -> void:
	if zona in zonas_de_expedicion() and traba_expedicion(zona) == "":
		e.expedicion = {zona = zona, dias = 0, avisado = e.sin_descanso >= CANSADA[1]}
		viaje = {}


static func _chance() -> float:
	var x: Dictionary = e.expedicion
	return EXPEDICIONES[x.zona].chance + (BUSCADOS.chance if _buscados() else 0.0)


static func _buscados() -> bool:
	return e.expedicion.zona == "territorio" and e.expedicion.dias >= BUSCADOS.dia


## Pasan los días hasta que ocurre algo, empieza el desgaste o se cumplen diez sin novedad.
## Devuelve {dias, desertores, desgaste}; si hubo un evento queda en viaje.evento.
static func avanzar() -> Dictionary:
	var x: Dictionary = e.expedicion
	var r := {dias = 0, desertores = 0, desgaste = false}
	if x.zona == "territorio":
		e.espiado = e.dia
	viaje = {}
	while r.dias < CADA:
		r.desertores += pasar(1)
		r.dias += 1
		x.dias += 1
		if e.noticias:
			break  # llega un chasqui: hay que decidir si se vuelve
		var avisada := Red.al_salir(e) if x.zona == "territorio" and r.dias >= 2 else ""
		if avisada:
			viaje = {desde = e.lugar, hasta = e.lugar, dias = VUELTA, terreno = terreno_realista(e.lugar), evento = _sortear_evento({avisada: 1.0})}
			break
		if dado.randf() < _chance():
			var bolsa: Dictionary = EXPEDICIONES[x.zona].pesos.duplicate()
			if _buscados():
				bolsa.ejercito *= BUSCADOS.ejercito
			var t: String = terreno_realista(e.lugar) if x.zona == "territorio" else ""
			if t == "":
				var l := caminos_de(e.lugar)
				t = CAMINOS[l[dado.randi() % l.size()][0]].terreno
			viaje = {desde = e.lugar, hasta = e.lugar, dias = VUELTA, terreno = t, evento = _sortear_evento(bolsa)}
			break
		if not x.avisado and e.sin_descanso >= CANSADA[1]:
			x.avisado = true
			r.desgaste = true
			break
	# Se guarda con lo que apareció: al volver a abrir la partida, el encuentro sigue ahí
	if viaje:
		e.pendiente = viaje.duplicate(true)
	guardar()
	return r


## Al cargar una partida en plena expedición: vuelve al encuentro que quedó sin resolver. Devuelve si había.
static func retomar() -> bool:
	if not e.has("pendiente"):
		return false
	viaje = e.pendiente.duplicate(true)
	return true


## De la expedición se vuelve en dos días; de una conquista, en lo que lleva el camino hecho.
static func dias_de_vuelta() -> int:
	if e.expedicion.zona != "conquista":
		return VUELTA
	return CAMINOS[e.expedicion.camino].dias if e.expedicion.llego else VUELTA


## Termina la expedición. Devuelve los que desertaron en la vuelta.
static func volver() -> int:
	viaje = {desde = e.lugar, hasta = e.lugar, dias = dias_de_vuelta(), evento = {}}
	return llegar()


## Pierde un día escondida. Devuelve los que desertaron; si la descubren, el ejército deja de estar avistado.
static func esconderse() -> int:
	var se_van := pasar(1)
	if not e.expedicion.is_empty():
		e.expedicion.dias += 1
	if dado.randf() < ENCUENTRAN:
		viaje.evento.avistado = false
	return se_van


## Solo una tropa mucho más chica se escurre cuando ya la vieron.
static func puede_escapar() -> bool:
	return en_pie() * 2 < viaje.evento.hombres


static func paga(ev: Dictionary) -> int:
	return RIVALES[ev.clase].get("paga", PAGA) * ev.hombres + (premio(e.expedicion.objetivo) if ev.clase == "asalto" else 0)


# --- La guerra por las ciudades ---

static func propia(l: String) -> bool:
	return e.ciudades[l].bando == 0


## Los realistas de más al norte siguen ahí aunque Potosí sea patriota.
static func _es_frente(l: String) -> bool:
	return LUGARES[l].has("capital") or not frentes(l).is_empty()


## Días de viaje de un lugar a todos los que se llega sin pisar tierra realista.
static func distancias(l: String) -> Dictionary:
	var r := {l: 0}
	var faltan_ := [l]
	while faltan_:
		faltan_.sort_custom(func(a, b): return r[a] < r[b])
		var c: String = faltan_.pop_front()
		for s: Array in salidas(c):
			var n: int = r[c] + CAMINOS[s[0]].dias
			if not r.has(s[1]) or n < r[s[1]]:
				r[s[1]] = n
				if not s[1] in faltan_:
					faltan_.append(s[1])
	return r


## Días hasta la frontera: 0 si está pegado a los realistas o es de ellos.
static func lejania(l: String) -> int:
	var n := 99
	if not propia(l):
		return 0
	var d := distancias(l)
	for k: String in d:
		if d[k] < n and _es_frente(k):
			n = d[k]
	return n


## frontera, cercana o retaguardia, según qué tan cerca están los realistas. Cambia cuando cambia de manos una ciudad.
static func zona(l: String) -> String:
	var n := lejania(l)
	return "frontera" if n == 0 else ("cercana" if n <= CERCANA else "retaguardia")


static func terreno_realista(l: String) -> String:
	var f := frentes(l)
	return CAMINOS[f[0][0]].terreno if f else "quebrada"


## El lugar patriota más cercano a l, que puede ser l. Sin ninguno, l.
static func refugio(l: String, sirve := func(_k: String): return true) -> String:
	var vistos := {l: true}
	var cola := [l]
	while cola:
		var c: String = cola.pop_front()
		if propia(c) and sirve.call(c):
			return c
		for s: Array in caminos_de(c):
			if not vistos.has(s[1]):
				vistos[s[1]] = true
				cola.append(s[1])
	return l


## Dónde está cada general: en su base o, si cayó, en la ciudad patriota más cercana que no sea la base del otro.
static func sede(general: String) -> String:
	for k: String in LUGARES:
		if LUGARES[k].get("jefe", "") == general:
			if propia(k):
				return k
			for sirve: Callable in [func(q: String): return LUGARES[q].ciudad and not LUGARES[q].has("jefe"), func(q: String): return not LUGARES[q].has("jefe")]:
				var r := refugio(k, sirve)
				if propia(r):
					return r
			return refugio(k)
	return e.lugar


static func general_en(l: String) -> String:
	if LUGARES[l].has("jefe") and propia(l):
		return LUGARES[l].jefe
	for k: String in LUGARES:
		if LUGARES[k].has("jefe") and sede(LUGARES[k].jefe) == l and propia(l):
			return LUGARES[k].jefe
	return ""


static func premio(l: String) -> int:
	return PREMIO_CAPITAL if LUGARES[l].has("capital") else (PREMIO_ALDEA if LUGARES[l].has("aldea") else PREMIO_CIUDAD)


## El sitio de ese lugar, o vacío.
static func sitio_en(l: String) -> Dictionary:
	return e.sitio if e.sitio and e.sitio.lugar == l else {}


static func faltan() -> int:
	return maxi(0, e.sitio.vence - e.dia)


## El jugador está adentro de ese lugar, no de viaje ni de expedición.
static func adentro(l: String) -> bool:
	return e.lugar == l and viaje.is_empty() and e.expedicion.is_empty()


## Hoy asaltan la ciudad donde está el jugador: hay que pelear antes de seguir.
static func asalto_hoy() -> bool:
	return not e.sitio.is_empty() and e.dia >= e.sitio.vence and adentro(e.sitio.lugar)


## Cuánto vale la defensa sin contar al jugador.
static func defensores(l: String) -> int:
	var c: Dictionary = e.ciudades[l]
	return c.guarnicion + (30 if c.canon else 0) + 10 * c.barricada


## Lo que pasa cada día en la guerra.
static func _guerra() -> void:
	for k: String in LUGARES:
		var c: Dictionary = e.ciudades[k]
		var base_: int = 100 if c.has("tomada") else LUGARES[k].guarnicion
		if c.guarnicion < base_ and sitio_en(k).is_empty() and e.expedicion.get("objetivo") != k:
			c.guarnicion = mini(base_, c.guarnicion + CRECE[c.bando])
	if e.grado == 0 or e.perdida:
		return
	for k: String in ocupados():
		if e.expedicion.get("objetivo") != k and salidas(k) and dado.randf() < RECUPERAN:
			_tomar(k)
			e.noticias.append({clase = "recuperada", lugar = k})
	if e.sitio:
		if e.dia >= e.sitio.vence and not adentro(e.sitio.lugar):
			_resolver_solo()
	elif e.dia >= e.ataque:
		_empezar_sitio()
	elif e.red.gente and e.plan.is_empty() and e.dia >= e.ataque - Red.ANTES:
		e.plan = _planear_sitio()  # con alguien adentro, se puede saber antes
	if e.ofensiva:
		# Si vas en camino, te esperan
		if e.dia >= e.ofensiva.vence and e.expedicion.get("objetivo") != e.ofensiva.lugar:
			_resolver_ofensiva()
	elif e.dia >= e.proxima_ofensiva:
		_empezar_ofensiva()


# --- Las ofensivas patriotas ---

static func blancos_de_ofensiva() -> Array:
	return LUGARES.keys().filter(func(k: String): return not propia(k) and not k in OBJETIVO and e.expedicion.get("objetivo") != k and caminos_de(k).any(func(s): return propia(s[1])))


static func _empezar_ofensiva() -> void:
	var l := blancos_de_ofensiva()
	if l.is_empty():
		e.proxima_ofensiva = e.dia + REINTENTA
		return
	var otro: String = "Belgrano" if e.jefe == "Güemes" else "Güemes"
	var cual: String = l[dado.randi() % l.size()]
	e.ofensiva = {jefe = e.jefe if dado.randf() < .65 else otro, lugar = cual, vence = e.dia + PLAZO_OFENSIVA}
	e.noticias.append({clase = "ofensiva", lugar = cual})


static func _terminar_ofensiva() -> void:
	e.ofensiva = {}
	e.proxima_ofensiva = e.dia + dado.randi_range(ENTRE_OFENSIVAS[0], ENTRE_OFENSIVAS[1])


## El asalto del general sin el jugador.
static func _resolver_ofensiva() -> void:
	var l: String = e.ofensiva.lugar
	var jefe: String = e.ofensiva.jefe
	_terminar_ofensiva()
	if propia(l):
		return
	if dado.randf() < CHANCE_OFENSIVA:
		_tomar(l)
		e.noticias.append({clase = "ofensiva_gana", lugar = l, jefe = jefe})
	else:
		e.ciudades[l].guarnicion = maxi(20, roundi(e.ciudades[l].guarnicion * .7))
		e.noticias.append({clase = "ofensiva_pierde", lugar = l, jefe = jefe})


## Qué general está atacando ese pueblo ahora, o "".
static func ofensiva_en(l: String) -> String:
	var o: Dictionary = e.get("ofensiva", {})
	return o.jefe if o and o.lugar == l else ""


## Los lugares que empezaron patriotas y ahora son realistas, sin contar las aldeas.
static func ocupados() -> Array:
	return LUGARES.keys().filter(func(k: String): return not propia(k) and not LUGARES[k].has("realista") and not LUGARES[k].has("aldea"))


## Empieza el sitio que estaba planeado o, si no había o ya no se puede, elige uno en el momento.
static func _empezar_sitio() -> void:
	var p: Dictionary = e.plan
	e.plan = {}
	if p.is_empty() or not propia(p.lugar) or not _es_frente(p.lugar):
		p = _planear_sitio()
	if p.is_empty():
		e.ataque = e.dia + REINTENTA
		return
	var cual: String = p.lugar
	e.columna = 0
	e.sitio = {lugar = cual, hombres = p.hombres, vence = e.dia + PLAZO_SITIO + VIVERES_DIAS * int(e.ciudades[cual].viveres), jefe = p.jefe}
	_con_bandera(e.sitio)
	Red.al_sitiar(e, cual, p.hombres)
	e.noticias.append({clase = "sitio", lugar = cual})


## Elige a quién sitiar: un lugar patriota pegado a los realistas donde los superen, más probable cuanto más flojo.
## Devuelve {lugar, hombres, jefe}, o vacío.
static func _planear_sitio() -> Dictionary:
	var c := COLUMNA_REALISTA
	var n: int = mini(c.tope, dado.randi_range(c.de, c.a) + c.crece * maxi(0, e.grado - 1) + e.columna)
	var bolsa := {}
	var total := 0.0
	for k: String in LUGARES:
		if propia(k) and _es_frente(k):
			var ventaja := n / float(maxi(1, defensores(k) + (en_pie() if adentro(k) else 0))) - 1
			if LUGARES[k].has("aldea"):
				ventaja = minf(ventaja, CODICIA)
			if ventaja > 0:
				bolsa[k] = ventaja
				total += ventaja
	if ocupados().size() >= AVANZAN[e.nivel]:
		return {}
	if bolsa.is_empty():
		e.columna += 20
		return {}
	var x := dado.randf() * total
	var cual := ""
	for k: String in bolsa:
		cual = k
		x -= bolsa[k]
		if x < 0:
			break
	var jefe := _jefe_rival()
	return {lugar = cual, hombres = mini(400, n + (Jefes.de_mas(e, jefe) if jefe else 0)), jefe = jefe}


static func _levantar_sitio() -> void:
	e.ciudades[e.sitio.lugar].viveres = 0
	e.sitio = {}
	e.ataque = e.dia + dado.randi_range(ENTRE_SITIOS[0], ENTRE_SITIOS[1])


static func chance_de_caer() -> float:
	var r: float = e.sitio.hombres / float(maxi(1, defensores(e.sitio.lugar)))
	for x: Array in CAE:
		if r <= x[0]:
			return x[1]
	return .9


## El asalto a una ciudad donde el jugador no está.
static func _resolver_solo() -> void:
	var l: String = e.sitio.lugar
	var n: int = e.sitio.hombres
	if dado.randf() < chance_de_caer():
		_cae(l, roundi(n * .75))
	else:
		e.ciudades[l].guarnicion = maxi(10, roundi(e.ciudades[l].guarnicion * .6))
		e.ciudades[l].barricada = 0
		_levantar_sitio()
		e.noticias.append({clase = "resistio", lugar = l})


## Una ciudad patriota pasa a manos realistas.
static func _cae(l: String, quedan_: int) -> void:
	if not sitio_en(l).is_empty():
		_levantar_sitio()
	e.ciudades[l] = {bando = 1, guarnicion = clampi(quedan_, 40, 200), barricada = 1, canon = 0, viveres = 0}
	if not LUGARES[l].has("realista"):
		e.ciudades[l].tomada = true
	e.partidas = e.partidas.filter(func(p): return CAMINOS[p.camino].a != l and CAMINOS[p.camino].b != l)
	e.noticias.append({clase = "cayo", lugar = l})
	Red.sacar(e, l)
	if not LUGARES[l].has("aldea"):
		Copla.anotar(e, "cayo", l, {l = LUGARES[l].nombre})
		Promesas.al_caer(e, l)
	# Sin ninguna base patriota se termina la campaña
	e.perdida = not LUGARES.keys().any(func(k: String): return LUGARES[k].has("jefe") and propia(k))


## Una ciudad realista pasa a manos patriotas.
static func _tomar(l: String) -> void:
	if ofensiva_en(l):
		_terminar_ofensiva()
	e.ciudades[l] = {bando = 0, guarnicion = RECIEN_TOMADA, barricada = 0, canon = 0, viveres = 0}
	if LUGARES[l].has("realista"):
		e.ciudades[l].tomada = true
	e.voluntarios[l] = LUGARES[l].voluntarios
	e.repone.erase(l)
	e.partidas = e.partidas.filter(func(p): return CAMINOS[p.camino].a != l and CAMINOS[p.camino].b != l)
	if LUGARES[l].has("capital"):
		e.noticias.append({clase = "potosi", lugar = l})
	_cerrar_capitulo(e)


## La primera noticia que falta mostrar, o vacío. Se lee una sola vez.
## solo_carteles: en plena expedición se cuenta lo de la propia tropa; lo de la guerra espera a la vuelta.
static func leer_noticia(solo_carteles := false) -> Dictionary:
	if e.has("decide"):
		return e.decide  # se cerró sin elegir
	var cual := 0
	if solo_carteles:
		cual = e.noticias.find_custom(func(x): return x.clase == "cartel")
	if e.noticias.is_empty() or cual < 0:
		return {}
	var n: Dictionary = e.noticias.pop_at(cual)
	if n.has("opciones"):
		e.decide = n
	guardar()
	return n


## Un cartel para mostrar en el mapa. opciones: [[botón, qué responde, dato], ...]; sin ellas, solo «Seguir».
static func noticia(titulo: String, texto: String, foto := "campamento-propio", opciones := []) -> void:
	var n := {clase = "cartel", lugar = e.lugar, titulo = titulo, texto = texto, foto = foto}
	if opciones:
		n.opciones = opciones
	e.noticias.append(n)


## Lo que se eligió en un cartel con opciones. Devuelve lo que se dice después, o "".
static func responder(que: String, dato: Variant) -> String:
	e.erase("decide")
	var t := ""
	match que:
		"red_si", "red_no", "red_sacar", "red_mas":
			t = Red.responder(e, que, str(dato))
		"ventaja":
			Banderas.elegir(e, dato[0], dato[1])
			t = "%s: %s" % [Banderas.VENTAJAS[dato[1]].nombre, Banderas.VENTAJAS[dato[1]].texto]
		"caido":
			t = _cubre_la_retirada(dato) if dato.cubre else "%s vuelve en %d días" % [dato.nombre, Leales.HERIDO]
		"jefe":
			t = _canjear(dato[0], dato[1])
		_:
			t = Promesas.responder(e, que, dato)
	guardar()
	return t


## Qué se hace con un jefe del rey que se rindió.
static func _canjear(jefe: String, por: String) -> String:
	var m := Jefes.de(e, jefe)
	if por == "preso":
		return "%s queda preso en Tucumán. No vuelve a mandar por %d días" % [jefe, Jefes.PRESO]
	m.libre = e.dia + Jefes.VUELVE
	m.canje = true
	e.rencor[jefe] = m
	if por == "plata":
		e.plata += Jefes.DINERO
		return "Pagaron %d pesos. %s se va a acordar" % [Jefes.DINERO, jefe]
	return "Volvieron %d de los tuyos. %s se va a acordar" % [sumar_gente(Jefes.SOLDADOS, Categorias.PROFESIONALES), jefe]


## El sargento se queda para que se salven los demás.
static func _cubre_la_retirada(d: Dictionary) -> String:
	for f: Dictionary in e.ejercito:
		if f.sargento.id == d.id:
			f.erase("sargento")
			var n: int = clampi(d.salva, 0, mini(FICHA_MAX - de_ficha(f), tope() - hombres()))
			f.hombres += n
			Copla.anotar(e, "cubre", d.lugar, {s = d.nombre})
			Leales.repartir(e)
			e.caidos = e.get("caidos", []) + [d.nombre]
			return "%s no volvió. Se salvaron %d hombres" % [d.nombre, n]
	return ""


# --- Defender una ciudad ---

static func traba_defensa(que: String) -> String:
	var c: Dictionary = e.ciudades[e.lugar]
	if que == "milicia":
		if c.guarnicion + 10 > LUGARES[e.lugar].guarnicion * MILICIA_MAX:
			return "No quedan vecinos para armar"
	elif c[que] >= DEFENSAS[que].tope:
		return "Ya está hecho"
	if que == "viveres" and sitio_en(e.lugar):
		return "Con la ciudad sitiada no entra nada"
	return "" if e.plata >= DEFENSAS[que].costo else "No te alcanza la plata"


static func defender(que: String) -> void:
	if traba_defensa(que) == "":
		e.plata -= DEFENSAS[que].costo
		if que == "milicia":
			e.ciudades[e.lugar].guarnicion += 10
		else:
			e.ciudades[e.lugar][que] += 1


## Espera adentro hasta el día del asalto.
static func esperar_asalto() -> void:
	if sitio_en(e.lugar):
		if faltan() >= DESCANSO:
			e.peleas = 0.0
			e.sin_descanso = 0
		pasar(faltan(), true)


static func traba_salida() -> String:
	return "La tropa ya salió hoy" if e.sitio.get("salio", -1) == e.dia else ""


## Deja listo el asalto a la ciudad donde está el jugador, o la salida para romper el cerco.
static func enfrentar_sitio(clase: String) -> void:
	var l: String = e.sitio.lugar
	var t: String = CAMINOS[caminos_de(l)[0][0]].terreno
	if viaje.is_empty():
		viaje = {desde = l, hasta = l, dias = 0, terreno = t}
		if clase == "sitio":
			e.sitio.salio = e.dia
	viaje.evento = {clase = clase, k = 1.0, hombres = e.sitio.hombres, jefe = e.sitio.get("jefe", "")}
	if e.sitio.has("bandera"):
		viaje.evento.bandera = e.sitio.bandera


## Los días del camino pasan antes de llegar a una ciudad sitiada. Devuelve los desertores.
static func acercarse() -> int:
	var se_van := pasar(viaje.dias)
	viaje.vuelta = viaje.dias
	viaje.dias = 0
	return se_van


# --- Conquistar una ciudad ---

static func traba_conquista() -> String:
	if e.grado == 0:
		return "Recién con un general"
	return "Con la ciudad sitiada no se puede salir" if sitio_en(e.lugar) else ""


## La marcha es una expedición con destino: los heridos se reincorporan al terminar.
static func salir_conquista(camino: int) -> void:
	var c: Dictionary = CAMINOS[camino]
	var l: String = c.b if c.a == e.lugar else c.a
	e.expedicion = {zona = "conquista", dias = 0, avisado = true, camino = camino, objetivo = l, sitiando = 0, intimada = false, espias = false, error = dado.randf_range(-1, 1), llego = false}
	viaje = {desde = e.lugar, hasta = e.lugar, dias = c.dias, terreno = c.terreno, evento = {}}
	if dado.randf() < chance_en(camino, "frontera"):
		viaje.evento = _sortear_evento({"patrulla": 2.0, "emboscada": 1.5, "caravana": 1.0, "mal_tiempo": 1.5, "voluntarios": 1.0, "ejercito": .7})


## Termina la marcha: a las puertas de la ciudad. Devuelve los desertores.
static func plantarse() -> int:
	var x: Dictionary = e.expedicion
	var se_van := 0
	if not x.llego:
		x.llego = true
		se_van = pasar(CAMINOS[x.camino].dias)
		x.dias += CAMINOS[x.camino].dias
	_frente_a_la_ciudad()
	if x.has("socorro"):
		viaje.evento = x.socorro
	Red.al_ver(e, x.objetivo, e.ciudades[x.objetivo].guarnicion)
	guardar()
	return se_van


static func _frente_a_la_ciudad() -> void:
	var x: Dictionary = e.expedicion
	viaje = {desde = e.lugar, hasta = e.lugar, dias = CAMINOS[x.camino].dias, terreno = CAMINOS[x.camino].terreno, evento = {}}


## Lo que se sabe de la guarnición: [mínimo, máximo].
static func informe(l: String) -> Array:
	var n: int = e.ciudades[l].guarnicion
	var x: Dictionary = e.expedicion
	if x.get("espias", false) or x.get("sitiando", 0) > 0:
		return [n, n]
	var error: float = ERROR_ESPIAS * (.5 if e.dia - e.espiado <= 30 else 1.0)
	return [floori(n * (1 - error) / 10) * 10, ceili(n * (1 + error) / 10) * 10]


static func pagar_espias() -> void:
	if e.plata >= ESPIAS:
		e.plata -= ESPIAS
		e.expedicion.espias = true


static func costo_tanda() -> int:
	return ceili(hombres() / float(RACION)) * TANDA


## Unos días de sitio: la ciudad pasa hambre y la tropa come. Devuelve {bajas, barricada, desertores}.
## Si llega una columna a socorrerla, queda en viaje.evento.
static func sitiar() -> Dictionary:
	var x: Dictionary = e.expedicion
	var c: Dictionary = e.ciudades[x.objetivo]
	var r := {bajas = 0, barricada = false, desertores = 0}
	if e.plata < costo_tanda():
		return r
	e.plata -= costo_tanda()
	r.desertores = pasar(TANDA)
	x.dias += TANDA
	x.sitiando += TANDA
	var con_canones: bool = e.ejercito.any(func(f): return f.tipo == "A" and f.hombres > 0)
	r.bajas = mini(c.guarnicion - 20, roundi(c.guarnicion * (HAMBRE + (BOMBARDEO if con_canones else 0.0)))) if c.guarnicion > 20 else 0
	c.guarnicion -= r.bajas
	if con_canones and c.barricada > 0:
		c.barricada -= 1
		r.barricada = true
	_frente_a_la_ciudad()
	if dado.randf() < SOCORRO_REALISTA:
		viaje.evento = {clase = "ejercito", k = dado.randf_range(.7, 1.0), avistado = true, socorro = true, jefe = _jefe_rival()}
		viaje.evento.hombres = cuantos(viaje.evento)
		x.socorro = viaje.evento  # sigue viniendo aunque se corte y se cargue la partida
	guardar()
	return r


static func traba_intimar() -> String:
	var x: Dictionary = e.expedicion
	if x.sitiando < QUIEBRA:
		return "Recién a los %d días de sitio" % QUIEBRA
	if en_pie() < e.ciudades[x.objetivo].guarnicion * 2:
		return "Hace falta tener el doble de hombres"
	return "Ya dijeron que no" if x.intimada else ""


## Les pide la rendición. Si aceptan, la ciudad se toma sin pelear.
static func intimar() -> bool:
	if traba_intimar() != "":
		return false
	e.expedicion.intimada = true
	if dado.randf() >= SE_RINDEN:
		guardar()
		return false
	var l: String = e.expedicion.objetivo
	e.plata += premio(l)
	e.victorias += 1
	var t := "La guarnición entrega las armas y sale con sus banderas. [b]%s es patriota[/b] y no perdiste a nadie.\n\nLa junta te da [b]%d pesos[/b]." % [LUGARES[l].nombre, premio(l)]
	if e.contrato and (not LUGARES[l].has("aldea") or e.ciudades[l].guarnicion >= GRANDE):
		t += "\n\n" + _sumar_victoria()
	_tomar(l)
	_canta_toma(l)
	viaje = {desde = l, hasta = l, dias = 0, evento = {}}
	llegar(l)
	novedad = {titulo = "%s se rindió" % LUGARES[l].nombre, texto = t, como = "gana", ev = {clase = "asalto", hombres = 0}, ciudad = l}
	return true


## La toma de una ciudad por el jugador, sin pelea o con ella.
static func _canta_toma(l: String) -> void:
	Copla.anotar(e, l if l in OBJETIVO else "toma", l, {l = LUGARES[l].nombre})
	e.hechos.append({dia = e.dia, lugar = l, como = "gana", titulo = "Toma de %s" % LUGARES[l].nombre})
	Red.sacar(e, l)
	Promesas.al_tomar(e, l)


static func asaltar() -> void:
	viaje.evento = {sin_canones = e.expedicion.get("clavado", false), clase = "asalto", k = 1.0, hombres = e.ciudades[e.expedicion.objetivo].guarnicion, aldea = LUGARES[e.expedicion.objetivo].has("aldea")}


# --- Pelear ---

## Los rivales de un evento, con la categoría de cada unidad.
static func rivales_de(ev: Dictionary) -> Array:
	var r := fichas_rivales(ev.clase, ev.hombres)
	var jefe: String = ev.get("jefe", "")
	var listas: Array = CALIDAD_JEFE if jefe or (ev.clase == "asalto" and LUGARES[e.expedicion.objetivo].has("capital")) else CALIDAD.get(ev.clase, CALIDAD.ejercito)
	var l: Array = listas[mini(e.grado, listas.size() - 1)]
	var i := 0
	for f: Dictionary in r:
		if f.tipo != "G":
			f.cat = l[i % l.size()]
			i += 1
	if jefe:
		Jefes.preparar(e, jefe, r)
	if ev.get("sin_canones", false):
		for f: Dictionary in r:
			if f.tipo == "A":
				f.tipo = "I"  # los artilleros pelean a pie
	if ev.has("bandera") and ev.bandera < e.perdidas.size():
		r[0].trofeo = true
		r[0].nombre = "La que lleva tu bandera"
	return r


## Reparte n hombres en fichas: parejo entre 1 y 3 los grupos chicos, y según el tipo las columnas.
static func fichas_rivales(clase: String, n: int) -> Array:
	var r := []
	if RIVALES[clase].has("fichas"):
		var c := 1 if n < 10 else (2 if n < 20 else 3)
		for i in c:
			r.append({tipo = RIVALES[clase].fichas[i], hombres = n / c + (1 if i < n % c else 0)})
		return r
	var cuantas_son := 3 if n < 60 else (4 if n < 90 else (5 if n < 120 else (6 if n < 170 else (7 if n < 220 else 8))))
	var total := 0.0
	for t: String in COLUMNA.slice(0, cuantas_son):
		total += Reglas.TIPOS[t].hombres
	var faltan := n
	for t: String in COLUMNA.slice(0, cuantas_son):
		r.append({tipo = t, hombres = floori(n * Reglas.TIPOS[t].hombres / total)})
		faltan -= r[-1].hombres
	r[0].hombres += faltan
	# Los que no entran en una unidad pasan a la más chica que tenga lugar
	for f: Dictionary in r:
		while f.hombres > _maximo(f.tipo):
			var libres := r.filter(func(o): return o.hombres < _maximo(o.tipo))
			if libres.is_empty():
				break
			var menor: Dictionary = libres[0]
			for o: Dictionary in libres:
				if o.hombres < menor.hombres:
					menor = o
			f.hombres -= 1
			menor.hombres += 1
	return r


static func _maximo(tipo: String) -> int:
	return CANONES_MAX if tipo == "A" else FICHA_MAX


## Deja lista la pelea del evento para que la lea la batalla. Con esperar, se los recibe en posición:
## ellos juegan primero y alcanza con resistir unas rondas.
static func preparar_pelea(esperar := false) -> void:
	var ev: Dictionary = viaje.evento
	var r: Dictionary = RIVALES[ev.clase]
	var indices := range(e.ejercito.size()).filter(func(i: int): return e.ejercito[i].hombres > 0)
	Leales.repartir(e)
	var propias := indices.map(func(i: int): return _a_la_batalla(e.ejercito[i]))
	for i in propias.size():
		# Los amigos, por su lugar en la lista
		var de: int = e.ejercito[indices[i]].sargento.amigo
		for k in propias.size():
			if k != i and e.ejercito[indices[k]].sargento.id == de and Leales.esta(e.ejercito[indices[k]].sargento, e.dia) and Leales.esta(e.ejercito[indices[i]].sargento, e.dia):
				propias[i].camarada = k
	var rivales := rivales_de(ev)
	var cuantos := 0
	for f: Dictionary in propias + rivales:
		cuantos += f.hombres
	var medida: String = Reglas.medida(propias.size() + rivales.size(), cuantos)
	var emboscada: bool = ev.clase == "emboscada" and not ev.descubierta
	var ciudad := ""
	if ev.clase == "defensa":
		ciudad = e.sitio.lugar
		propias.append_array(_guarnicion_en_fichas(ciudad))
	elif ev.clase == "asalto":
		ciudad = e.expedicion.objetivo
		var jefe_amigo := ofensiva_en(ciudad)
		if jefe_amigo:
			for f: Dictionary in ALIADOS[jefe_amigo]:
				propias.append(f.merged({aliado = true}))
	var moral: int = r.get("moral", 1)
	if ev.clase == "asalto" and e.expedicion.sitiando >= QUIEBRA:
		moral = 0
	if ev.get("desanimados", false):
		moral = 0
	if ev.get("despiertos", false):
		moral = 1
	if ev.clase == "asalto" and e.expedicion.get("sin_vigia", false):
		e.animo = mini(1, e.animo + 1)
		e.expedicion.erase("sin_vigia")
	pelea = {
		clase = ev.clase, titulo = {"defensa": "Defensa de %s", "asalto": "Asalto a %s"}[ev.clase] % LUGARES[ciudad].nombre if ciudad else "Emboscada" if emboscada else ("Batalla" if ev.hombres >= GRANDE else "Escaramuza"),
		campo = _campo_ciudad(ciudad) if ciudad else _sortear_campo(viaje.terreno, medida, emboscada), nivel = e.nivel, cansados = cansancio() > 0,
		propias = propias, rivales = rivales, indices = indices, moral = moral, jefe = ev.get("jefe", ""),
		emboscada = emboscada, descuidados = ev.clase == "campamento" and not ev.get("despiertos", false), aguante = Reglas.ASALTO if ev.clase == "defensa" else (AGUANTE if esperar else 0),
		estilo = "lanzado" if esperar or emboscada else "equilibrado", habilidades = e.habilidades.duplicate(), animo = e.animo,
	}
	if r.has("huye"):
		pelea.huye = r.huye


## Una unidad propia tal como la lee la batalla, con lo que le dan su sargento y su bandera.
static func _a_la_batalla(f: Dictionary) -> Dictionary:
	var r := {tipo = f.tipo, hombres = f.hombres, cat = f.get("cat", Categorias.ENLISTADOS), dones = Leales.dones(f, e.dia) + Banderas.dones(f), cintas = f.bandera.cintas.size()}
	if Leales.esta(f.sargento, e.dia):
		r.sargento = f.sargento.nombre
	return r


## Los vecinos que pelean al lado del jugador: hasta 50 por unidad, y los artilleros del cañón de plaza.
static func _guarnicion_en_fichas(l: String) -> Array:
	var c: Dictionary = e.ciudades[l]
	var n: int = mini(c.guarnicion, EN_LINEA)
	var r := []
	var cuantas_ := clampi(ceili(n / 40.0), 1, 3)
	for i in cuantas_:
		r.append({tipo = "F" if i == 1 else "I", hombres = n / cuantas_ + int(i < n % cuantas_), cat = Categorias.MILICIA, milicia = true})
	r = r.filter(func(f): return f.hombres > 0)
	if c.canon:
		r.append({tipo = "A", hombres = ARTILLEROS_PLAZA, cat = Categorias.MILICIA, milicia = true, plaza = true})
	return r


## El clima de hoy en un terreno, al azar según la zona y el mes. No usa el dado de la campaña, así no cambia lo demás.
static func clima(terreno: String, azar := randf()) -> String:
	var mes: int = Time.get_date_dict_from_unix_time(_unix(e.dia)).month
	var c: Dictionary = CLIMAS[terreno]
	var nieva: float = c.get("nieve", [0.0, 0.0])[0 if mes >= 6 and mes <= 9 else 1]
	if azar < nieva:
		return "nieve"
	return "lluvia" if azar < nieva + c.lluvia[0 if mes >= 11 or mes <= 3 else 1] else "sol"


static func _campo_ciudad(l: String) -> Dictionary:
	return {ciudad = LUGARES[l].tablero, lugar = l, defiende = e.ciudades[l].bando, barricadas = e.ciudades[l].barricada, plus = 2 if LUGARES[l].has("capital") else 1,
		espejo = dado.randf() < .5, hora = ["mañana", "mediodía", "tarde"][dado.randi() % 3],
		clima = clima("puna" if l in CON_NIEVE else {"quebrada": "quebrada", "capital": "quebrada", "monte": "monte"}.get(LUGARES[l].tablero, "lomas"))}


## Un campo distinto de los dos últimos de ese terreno, a veces en espejo y a cualquier hora del día.
## En las emboscadas la tropa va por el medio del campo, así que no hay ríos.
static func _sortear_campo(terreno: String, medida := "chico", seco := false) -> Dictionary:
	if not e.has("campos"):
		e.campos = {}
	var cuales := Reglas.campos(terreno, medida)
	var usados: Array = e.campos.get(terreno, []).map(func(x): return str(x))  # antes eran números
	var nombre := func(c: Dictionary) -> String: return c.get("escenario", "%s %d" % [medida, c.get("cual", 0)])
	var secos := cuales.filter(func(c): return not (seco and c.has("escenario") and "W" in "".join(Reglas.ESCENARIOS[c.escenario].filas)))
	var libres := secos.filter(func(c): return not nombre.call(c) in usados)
	if libres.is_empty():
		libres = secos.filter(func(c): return nombre.call(c) != usados[-1])
	if libres.is_empty():
		libres = secos
	var campo: Dictionary = libres[dado.randi() % libres.size()]
	e.campos[terreno] = (usados + [nombre.call(campo)]).slice(-2)
	campo.espejo = dado.randf() < .5
	campo.hora = ["mañana", "mediodía", "tarde"][dado.randi() % 3]
	campo.clima = clima("puna" if viaje.get("hasta", "") in CON_NIEVE and terreno == "quebrada" else terreno)
	campo.vivos = randi()
	return campo


static func preparar_prologo(nivel: String, nombre_ := "") -> void:
	pelea = {prologo = true, nivel = nivel, nombre = nombre_}


## como: gana, pierde o retirada. filas: por cada ficha propia que peleó, en orden, {pie, huidos, caidos}.
## aguanto: ganó por resistir en posición, así que hay menos botín. quedan_rival: con cuántos sigue el rival, contando
## a los que huyeron y a los heridos; -1 si no se sabe.
static func cerrar_pelea(como: String, filas: Array, aguanto := false, quedan_rival := -1) -> void:
	e.erase("pendiente")
	var ev: Dictionary = viaje.evento
	var ciudad: String = {"defensa": e.sitio.get("lugar", ""), "sitio": e.sitio.get("lugar", ""), "asalto": e.expedicion.get("objetivo", "")}.get(ev.clase, "")
	if quedan_rival < 0:
		quedan_rival = ev.hombres
	var sigue: bool = not e.expedicion.is_empty() and como == "gana" and ciudad == ""
	var antes := hombres()
	var peleaban := en_pie()
	var donde: String = ciudad if ciudad else (viaje.hasta if viaje.get("hasta", "") else e.lugar)
	e.animo = 0
	var tras := _tras_la_batalla(como, filas, ev, donde)
	var parte := .5 if como == "gana" else .25
	var aprenden := Categorias.gana(como, peleaban, ev.hombres, ev.hombres - quedan_rival, ev.hombres >= GRANDE)
	var pie := 0
	var huidos := 0
	var curados := 0
	var artilleros := 0
	var de_los_canones := 0  # su categoría
	var sin_canones := false
	var milicia := 0
	for i in range(pelea.indices.size(), filas.size()):
		var x: Dictionary = filas[i]
		if not pelea.propias[i].has("plaza"):
			milicia += x.pie + x.huidos + roundi(x.caidos * parte)
	for i in pelea.indices.size():
		var x: Dictionary = filas[i]
		var f: Dictionary = e.ejercito[pelea.indices[i]]
		var vuelven := roundi(x.caidos * parte) if como == "gana" else floori(x.caidos * parte)
		pie += x.pie
		huidos += x.huidos
		curados += vuelven
		if f.tipo == "A" and (x.pie == 0 or como == "pierde"):
			# La batería queda en el campo y los artilleros pasan a la infantería
			sin_canones = true
			artilleros = x.pie + x.huidos + vuelven + f.get("fuera", 0)
			de_los_canones = f.cat
			f.hombres = 0
			f.erase("fuera")
			continue
		f.hombres = x.pie
		f.fuera = f.get("fuera", 0) + x.huidos + vuelven
		f.exp = minf(Categorias.TOPE, f.exp + aprenden)
	if not sigue:
		_reincorporar()
	for i: int in pelea.indices:
		if de_ficha(e.ejercito[i]) <= 0 and Banderas.perder(e, e.ejercito[i], donde):
			tras.append("Se llevaron una de tus banderas, con todas sus cintas.")
			Copla.anotar(e, "pierde_bandera", donde)
	_acomodar()
	if artilleros:
		var en_pie_antes: Array = e.ejercito.map(func(f): return f.hombres)
		sumar_gente(artilleros, de_los_canones)
		if sigue:
			# Los que se sumaron están heridos o dispersos: pelean recién al volver
			for i: int in e.ejercito.size():
				var f: Dictionary = e.ejercito[i]
				var estaban: int = en_pie_antes[i] if i < en_pie_antes.size() else 0
				f.fuera = f.get("fuera", 0) + f.hombres - estaban
				f.hombres = estaban
	var perdidos := antes - hombres()
	e.peleas += 1.0 if ev.hombres >= GRANDE else .5
	var t := "Quedaron en pie [b]%d[/b] de %d hombres. " % [pie, peleaban]
	if huidos:
		t += "%s [b]%d[/b] que habían huido. " % ["Se juntaron" if sigue else "Volvieron", huidos]
	if curados:
		t += "%s [b]%d[/b] heridos. " % ["Se van a curar" if sigue else "Se curaron", curados]
	t += "Perdiste [b]%d[/b]." % perdidos if perdidos > 0 else "No perdiste a nadie."
	if sigue and huidos + curados:
		t += " Los heridos y los que huyeron pelean de nuevo recién cuando vuelvas de la expedición."
	if sin_canones:
		t += "\n\nPerdiste los cañones: los artilleros que quedan pasan a la infantería."
	for x: String in tras:
		t += "\n\n" + x
	var aprende := Habilidades.experiencia(como, ev.hombres, ev.hombres - quedan_rival, ciudad != "", aguanto)
	e.experiencia += aprende
	var destino: String = viaje.hasta
	if como == "gana":
		e.victorias += 1
		var cobra := paga(ev) / (2 if aguanto else 1)
		e.plata += cobra
		t += "\n\n%s: [b]%d pesos[/b]." % ["Se retiraron y dejaron parte del botín" if aguanto else "Botín", cobra]
		if ev.clase == "saqueadores":
			var n := sumar_gente(3)
			if n:
				t += " Del pueblo que defendiste se te suman [b]%d[/b] voluntarios." % n
		if ev.clase == "asalto":
			t += " Incluye [b]%d[/b] por tomar la ciudad." % premio(ciudad)
		if cuenta(ev):
			t += "\n\n" + _sumar_victoria()
		if ev.has("bandera") and ev.bandera < e.perdidas.size():
			var f := Banderas.recuperar(e, ev.bandera)
			Copla.anotar(e, "trae_bandera", donde)
			t += "\n\n[b]Recuperaste tu bandera[/b], con sus cintas. La lleva ahora la unidad de %s." % f.get("sargento", {nombre = "tu tropa"}).nombre
		if e.victorias == 1:
			Copla.anotar(e, "primera", donde)
		Promesas.al_ganar(e, ev.clase)
	else:
		destino = viaje.desde
		e.derrotas += 1  # la retirada también cuenta
		if como == "pierde" and e.jefe:
			destino = base()
			if destino != viaje.desde:
				viaje.dias = HASTA_LA_BASE
			elif viaje.has("vuelta"):
				viaje.dias = viaje.vuelta
	if como != "retirada" and viaje.has("camino"):
		# Vencidos o vencedores, no se quedan esperando en el mismo camino
		var p := partida_en(viaje.camino)
		e.partidas.erase(p)
	var listas := range(e.ejercito.size()).filter(func(i: int): return e.ejercito[i].cat < Categorias.ELITE and e.ejercito[i].exp >= Categorias.DESDE[e.ejercito[i].cat + 1])
	if listas:
		t += "\n\n%s para ascender en «Tu tropa»." % ("Una unidad tiene experiencia" if listas.size() == 1 else "[b]%d[/b] unidades tienen experiencia" % listas.size())
	_cantar(como, ev, ciudad, donde)
	if como == "pierde":
		Promesas.al_perder(e)
		var ayuda: bool = e.jefe != "" and e.dia - e.ayuda >= REPONE
		var n := sumar_gente((PISO_JEFE if ayuda else PISO) - hombres(), Categorias.ENLISTADOS if ayuda else Categorias.MILICIA)
		if n and ayuda:
			e.ayuda = e.dia
			t += "\n\n%s te completa la tropa con [b]%d[/b] hombres de infantería." % [e.jefe, n]
		elif n:
			t += "\n\nTe habían quedado muy pocos: se te suman [b]%d[/b] vecinos, sin cobrar." % n
	if ciudad:
		destino = _cerrar_ciudad(como, ev.clase, ciudad, quedan_rival, milicia, destino)
	e.expedicion.erase("socorro")
	e.erase("batalla")
	# En el camino a una ciudad sitiada: al volver al mapa se elige cómo entrar
	var cerco := como == "gana" and ciudad == "" and viaje.has("camino") and not sitio_en(destino).is_empty()
	if cerco:
		var se_van := acercarse()
		viaje.evento = {}
		if se_van:
			t += "\n\nLa tropa está agotada: desertaron [b]%d[/b]." % se_van
		t += "\n\nSeguiste viaje hasta %s." % LUGARES[destino].nombre
	elif sigue:
		viaje = {}
	else:
		var en_expedicion: bool = not e.expedicion.is_empty()
		var se_van := llegar(destino)
		if se_van:
			t += "\n\nLa tropa está agotada: desertaron [b]%d[/b]." % se_van
		if ev.clase == "asalto" and como == "gana":
			t += "\n\n[b]%s es patriota.[/b] Quedan %d hombres de guarnición: si querés conservarla, reforzala antes de irte." % [LUGARES[ciudad].nombre, RECIEN_TOMADA]
		elif ciudad and como == "gana":
			t += "\n\n[b]%s está a salvo[/b] y los realistas se vuelven al norte." % LUGARES[ciudad].nombre
		else:
			t += "\n\n%s %s%s." % ["Seguiste viaje hasta" if como == "gana" else "Volviste a", LUGARES[e.lugar].nombre, " y terminó la expedición" if en_expedicion else ""]
	if aprende:
		t += "\n\nTu general gana [b]%d[/b] de experiencia." % aprende
		if Habilidades.puede_alguna(e.habilidades, e.experiencia):
			t += " Tiene [b]%d[/b]: le alcanza para una habilidad nueva." % e.experiencia
	novedad = {titulo = _titulo(como, ev, aguanto), texto = t, como = como, ev = ev, ciudad = ciudad, peleada = true, jefe = "", canones = pelea.rivales.any(func(f): return f.tipo == "A")}
	if como == "gana" and ev.get("jefe", ""):
		# Cuántas veces venció a cada jefe del rey: la primera se le escapa
		var veces: Dictionary = e.get_or_add("jefes", {})
		veces[ev.jefe] = veces.get(ev.jefe, 0) + 1
		novedad.merge({jefe = ev.jefe, veces = veces[ev.jefe]}, true)
		if veces[ev.jefe] % 2 == 0:
			_preso(ev.jefe)
	pelea = {}
	guardar()


## Un jefe del rey cae prisionero: se avisa y se elige qué hacer con él.
static func _preso(jefe: String) -> void:
	e.rencor[jefe].libre = e.dia + Jefes.PRESO
	noticia("%s, prisionero" % jefe, "[b]%s[/b] espera en tu campamento, sentado muy derecho. Los del rey ya mandaron un parlamentario.\n\n[b]Canjearlo[/b] te da plata o a tus soldados presos, pero en %d días vuelve a mandar, y se va a acordar de vos. [b]Preso[/b] en Tucumán no te da nada, pero no manda por %d días." % [jefe, Jefes.VUELVE, Jefes.PRESO], "ejercito",
		[["Por %d pesos" % Jefes.DINERO, "jefe", [jefe, "plata"]], ["Por %d soldados tuyos" % Jefes.SOLDADOS, "jefe", [jefe, "soldados"]], ["Que quede preso", "jefe", [jefe, "preso"]]])


## El que se escapaba y lo agarraste. La próxima vez que lo venzas, se escapa de nuevo.
static func capturar(jefe: String) -> void:
	e.jefes[jefe] += 1
	_preso(jefe)


## Lo que la batalla deja en la memoria: el jefe del rey, las cintas de las banderas, las que se perdieron y el sargento
## que cayó. Se llama con la tropa como estaba antes de contar las bajas. Devuelve frases para el cartel.
static func _tras_la_batalla(como: String, filas: Array, ev: Dictionary, donde: String) -> Array:
	var r := []
	var mejor := ""
	var hizo := {}
	for i in filas.size():
		var t: String = pelea.propias[i].tipo
		hizo[t] = hizo.get(t, 0) + filas[i].get("hizo", 0) + 5 * filas[i].get("huyeron", 0)
		if mejor == "" or hizo[t] > hizo[mejor]:
			mejor = t
	if ev.get("jefe", "") and como != "retirada":
		Jefes.anotar(e, ev.jefe, como == "gana", mejor, LUGARES[donde].nombre)
		if como == "pierde":
			r.append("[b]%s[/b] te venció: lo van a ascender, y la próxima vez va a traer más gente." % ev.jefe)
	var orden := range(pelea.indices.size()).filter(func(i: int): return filas[i].pie > 0 and filas[i].has("hizo") and filas[i].hizo + filas[i].huyeron > 0)
	orden.sort_custom(func(a, b): return filas[a].hizo + 5 * filas[a].huyeron > filas[b].hizo + 5 * filas[b].huyeron)
	if como == "gana" and (ev.hombres >= GRANDE or ev.clase in ["defensa", "sitio", "asalto"]):
		var quienes := []
		for i: int in orden.slice(0, Banderas.SE_LUCEN):
			var f: Dictionary = e.ejercito[pelea.indices[i]]
			quienes.append("la %s de %s" % [{"I": "infantería", "F": "de fusileros", "C": "caballería", "A": "batería", "G": "escolta"}[f.tipo], f.sargento.nombre])
			if Banderas.premiar(e, f, LUGARES[donde].nombre):
				noticia("Tres cintas en la bandera", "La unidad de [b]%s[/b] ya lleva tres cintas: %s. La tropa le puso un lema a su bandera.\n\n¿Cuál?" % [f.sargento.nombre, ", ".join(f.bandera.cintas.map(func(c): return c.lugar))], "ascenso",
					Banderas.VENTAJAS.keys().map(func(k: String): return ["%s (%s)" % [Banderas.VENTAJAS[k].nombre, Banderas.VENTAJAS[k].texto], "ventaja", [f.sargento.id, k]]))
		if quienes:
			r.append("Se lució %s: su bandera lleva una cinta de %s." % [" y ".join(quienes).replace("la de fusileros", "la de los fusileros"), LUGARES[donde].nombre])
	for i in pelea.indices.size():
		var f: Dictionary = e.ejercito[pelea.indices[i]]
		if como == "pierde" and filas[i].pie == 0 and Banderas.perder(e, f, donde):
			r.append("Los del rey se llevaron la bandera de la unidad de [b]%s[/b], con sus cintas. Puede aparecer en otro ejército: si lo vencés, vuelve." % f.sargento.nombre)
			Copla.anotar(e, "pierde_bandera", donde)
	# Como mucho, un sargento por batalla
	var golpeadas := range(pelea.indices.size()).filter(func(i: int): return ev.hombres >= 20 and (filas[i].pie == 0 or filas[i].caidos * 2 > filas[i].pie + filas[i].huidos + filas[i].caidos) and filas[i].caidos >= 5 and Leales.esta(e.ejercito[pelea.indices[i]].sargento, e.dia))
	if golpeadas and filas[golpeadas[0]].has("hizo") and dado.randf() < Leales.CAE:
		var i: int = golpeadas[dado.randi() % golpeadas.size()]
		var s: Dictionary = e.ejercito[pelea.indices[i]].sargento
		var salva := maxi(2, roundi(filas[i].caidos * .5 * Leales.SALVA))
		s.fuera = e.dia + Leales.HERIDO  # si no se elige nada, lo sacaron
		s.erase("trae")
		var d := {id = s.id, nombre = s.nombre, salva = salva, lugar = donde}
		noticia("Cayó %s" % s.nombre, "En lo peor de la pelea, [b]%s[/b]%s queda en el suelo con una pierna rota. Grita que lo dejen: él puede cubrir la retirada de los suyos.\n\n[b]Sacarlo[/b] cuesta tiempo: se salva, pero falta %d días. Si [b]cubre la retirada[/b], no vuelve, y se salvan [b]%d[/b] hombres de su unidad." % [s.nombre, ", uno de los treinta," if s.leal else ",", Leales.HERIDO, salva], "derrota",
			[["Sacarlo como sea", "caido", d.merged({cubre = false})], ["Dejar que cubra la retirada", "caido", d.merged({cubre = true})]])
	return r


## La estrofa y el lugar en el recorrido.
static func _cantar(como: String, ev: Dictionary, ciudad: String, donde: String) -> void:
	var l := {l = LUGARES[donde].nombre, j = ev.get("jefe", "")}
	if ev.clase == "asalto" and como == "gana":
		_canta_toma(ciudad)
		return
	if ev.hombres < GRANDE and ciudad == "" and l.j == "":
		return
	if como != "retirada":
		e.hechos.append({dia = e.dia, lugar = donde, como = como, titulo = ("Defensa de %s" if ciudad else "Batalla cerca de %s") % l.l + (", contra %s" % l.j if l.j else "")})
	if como == "gana":
		if ciudad:
			Copla.anotar(e, "defensa", donde, l)
		if l.j:
			Copla.anotar(e, "entrega_jefe" if e.get("jefes", {}).get(l.j, 0) % 2 == 1 else "huye_jefe", donde, l)
		elif ciudad == "":
			Copla.anotar(e, "batalla", donde, l)
	elif como == "pierde":
		Copla.anotar(e, "perdio_jefe" if l.j else "derrota", donde, l)


## Qué pasa con la ciudad por la que se peleó. Devuelve adónde va la tropa.
static func _cerrar_ciudad(como: String, clase: String, l: String, quedan_rival: int, milicia: int, destino: String) -> String:
	if clase == "asalto":
		if como == "gana":
			_tomar(l)
			viaje.dias = 0
			return l
		if ofensiva_en(l):
			_terminar_ofensiva()
		e.ciudades[l].guarnicion = clampi(quedan_rival, 20, 320)
		return destino
	if como == "gana":
		if clase == "defensa":
			e.ciudades[l].guarnicion = maxi(10, milicia + maxi(0, e.ciudades[l].guarnicion - EN_LINEA))
			e.ciudades[l].barricada = mini(e.ciudades[l].barricada, Reglas.barricadas() / 2)
		_levantar_sitio()
		return l
	if clase == "defensa":
		_cae(l, quedan_rival)
		viaje.dias = HASTA_LA_BASE if como == "pierde" else VUELTA
		return base() if como == "pierde" else l  # llegar() busca el refugio más cercano
	e.sitio.hombres = maxi(40, quedan_rival)
	if viaje.has("vuelta"):
		if como == "retirada":
			viaje.dias = viaje.vuelta
		if destino == l:  # venía de afuera: no entra sin pasar por el cerco
			return refugio(l, func(k: String): return k != l)
	return destino


static func _titulo(como: String, ev: Dictionary, aguanto: bool) -> String:
	if ev.clase == "defensa" and como != "gana":
		return "Cayó la ciudad"
	if como == "retirada":
		return "Te retiraste"
	if ev.clase in ["defensa", "sitio", "asalto"] and como == "gana":
		return {"defensa": "La ciudad resistió", "sitio": "Rompiste el cerco", "asalto": "La ciudad es tuya"}[ev.clase]
	if aguanto:
		return "Resististe"
	if como == "gana":
		return {"bandidos": "Venciste a los bandidos", "dispersos": "Venciste a los realistas dispersos", "saqueadores": "Venciste a los saqueadores realistas",
			"patrulla": "Venciste a la patrulla", "caravana": "La caravana es tuya", "campamento": "Tomaste el campamento", "emboscada": "Saliste de la emboscada", "ejercito": "Venciste al ejército realista"}[ev.clase]
	return {"bandidos": "Los bandidos te vencieron", "caravana": "La escolta te venció", "patrulla": "La patrulla te venció"}.get(ev.clase, "Los realistas te vencieron")


## Donde está el general del jugador.
static func base() -> String:
	return sede(e.jefe)


## Saca las fichas vacías y le asegura al jugador una escolta en pie.
static func _acomodar() -> void:
	var g: Dictionary = e.ejercito.filter(func(f): return f.tipo == "G")[0]
	while g.hombres < FICHA_MIN:
		if g.get("fuera", 0) > 0:
			g.fuera -= 1
			g.hombres += 1
		else:
			var m := _la_mayor()
			if m.tipo == "G" or m.hombres < 1:
				# Nadie más en pie: se levanta un herido de otra unidad
				var otras: Array = e.ejercito.filter(func(f): return f.get("fuera", 0) > 0)
				if otras.is_empty():
					g.hombres = FICHA_MIN
					break
				m = otras[0]
				m.fuera -= 1
			else:
				m.hombres -= 1
			_sumar(g, 1, m.cat, m.exp)
	for f: Dictionary in e.ejercito:
		if de_ficha(f) <= 0:
			Leales.soltar(e, f)
	e.ejercito = e.ejercito.filter(func(f): return de_ficha(f) > 0)


# --- El general ---

static func traba_aprender(cual: String) -> String:
	return Habilidades.traba(cual, e.habilidades, e.experiencia)


static func aprender(cual: String) -> void:
	if traba_aprender(cual) == "":
		e.experiencia -= Habilidades.costo(cual)
		e.habilidades.append(cual)
		guardar()


static func traba_jefe() -> String:
	return "" if hombres() >= PARA_JEFE else "Necesitás %d hombres" % PARA_JEFE


static func _contrato(con: String, dia: int) -> Dictionary:
	return {jefe = con, victorias = 0, vence = dia + CONTRATO.dias}


## El general de acá con el que se puede firmar ahora, o "". Mientras corre un contrato no se cambia de jefe.
static func puede_firmar() -> String:
	return general_en(e.lugar) if e.contrato.is_empty() else ""


## Lo que se cobra al firmar: nada si el contrato anterior venció sin cumplirse.
static func adelanto(con: String) -> int:
	return 0 if e.vencido else PAGA_GENERAL[con].adelanto


## La gente que regala un general al firmar: {C, I} con cuántos entraron de cada tipo.
static func regalar(tipo: String, n: int) -> Dictionary:
	var r := {C = 0, I = 0}
	n = clampi(n, 0, tope() - hombres())
	if tipo == "C" and n:
		for f: Dictionary in e.ejercito:
			var entran := mini(n, FICHA_MAX - de_ficha(f)) if f.tipo == "C" else 0
			if entran > 0:
				_sumar(f, entran, Categorias.ENLISTADOS, Categorias.DESDE[Categorias.ENLISTADOS])
				r.C += entran
				n -= entran
		if n >= FICHA_MIN and e.ejercito.size() < max_fichas() and cuantas("C") < CUPO.C:
			e.ejercito.append({tipo = "C", hombres = n, cat = Categorias.ENLISTADOS, exp = Categorias.DESDE[Categorias.ENLISTADOS]})
			Leales.repartir(e)
			r.C += n
			n = 0
	r.I = sumar_gente(n, Categorias.ENLISTADOS)
	return r


## Los hombres de infantería que da el general al firmar de nuevo después de un contrato vencido.
static func refuerzo() -> int:
	return maxi(0, SEGUNDA - hombres()) if e.vencido else 0


## Firma con el general de acá. La primera vez, además, da el grado de capitán.
static func firmar() -> void:
	var con := puede_firmar()
	if con == "" or (e.jefe == "" and traba_jefe()):
		return
	if e.grado == 0:
		e.ataque = e.dia + PRIMER_SITIO
		e.proxima_ofensiva = e.dia + PRIMERA_OFENSIVA
	e.jefe = con
	e.grado = maxi(e.grado, 1)
	e.plata += adelanto(con)
	sumar_gente(refuerzo(), Categorias.ENLISTADOS)
	e.regalo = {} if e.vencido else regalar(PAGA_GENERAL[con].tipo, PAGA_GENERAL[con].hombres)
	e.contrato = _contrato(con, e.dia)
	_presenta_macacha()
	guardar()


## Una sola vez, cuando ya tenés jefe.
static func _presenta_macacha() -> void:
	if not e.red.ofrecida:
		e.red.ofrecida = true
		noticia("Macacha", "Una mujer se te acerca, sin escolta. Es [b]Macacha Güemes[/b], la hermana del gobernador.\n\n[i]—Los oficiales del rey hablan delante de las mujeres como si fuéramos muebles. En cada pueblo tengo a alguien que lava, cose o sirve la mesa. ¿Quiere saber lo que ellas saben?[/i]\n\nPor [b]%d pesos[/b] ponés a una informante en un pueblo. Cada tanto manda avisos: qué ciudad van a sitiar, cuántos son, qué traen. Algunos llegan viejos o equivocados: vos decidís a quién creerle." % Red.COSTO, "recuperada",
			[["Quiero saberlo todo", "red_si", ""], ["Por ahora no", "red_no", ""]])


static func quedan() -> int:
	return e.contrato.vence - e.dia


## Si ganarle a este rival suma para el contrato: las batallas grandes, y siempre los socorros, las defensas y las
## conquistas, salvo las de aldeas con poca guarnición.
static func cuenta(ev: Dictionary) -> bool:
	return not e.contrato.is_empty() and (ev.get("hombres", 0) >= GRANDE or ev.clase in ["sitio", "defensa"] or (ev.clase == "asalto" and not ev.get("aldea", false)))


## Lo que se gana en un encuentro del camino: {plata} o {hombres}. Devuelve qué decir, o "".
static func premiar(p: Dictionary) -> String:
	if p.has("plata"):
		e.plata += p.plata
		return "Recibís %d pesos" % p.plata
	if not p.has("hombres"):
		return Promesas.prometer(e, p.palabra)
	if p.has("palabra"):
		Promesas.prometer(e, p.palabra)
	var n := sumar_gente(p.hombres)
	return ("Se te suma 1 hombre" if n == 1 else "Se te suman %d hombres" % n) if n else "Ya llevás todos los hombres que podés mandar"


## Una línea sobre cómo va la guerra, para lo que cuentan los generales.
static func parte_de_guerra() -> String:
	if e.sitio:
		return "Los del rey tienen rodeada %s. Si no llega nadie, la perdemos." % LUGARES[e.sitio.lugar].nombre
	var perdidos := ocupados()
	if perdidos:
		return "%s sigue en manos del rey, y la gente de ahí nos escribe todas las semanas." % LUGARES[perdidos[0]].nombre
	var faltan := OBJETIVO.filter(func(k: String): return not propia(k))
	if faltan.size() == 2:
		return "Mientras Tupiza y Potosí sean del rey, van a seguir bajando por la Quebrada."
	if faltan:
		return "Ya falta poco: queda %s. Con esa ciudad, el camino al Alto Perú es nuestro." % LUGARES[faltan[0]].nombre
	return "El camino al Alto Perú está abierto. Ahora hay que cuidarlo."


## Anota una victoria del contrato y, si era la última, da el premio y el ascenso. Devuelve qué decir.
static func _sumar_victoria() -> String:
	var c: Dictionary = e.contrato
	c.victorias += 1
	if c.victorias < CONTRATO.victorias:
		return "Contrato con %s: llevás [b]%d de %d[/b] victorias." % [c.jefe, c.victorias, CONTRATO.victorias]
	e.contrato = {}
	e.vencido = false
	e.cumplidos += 1
	e.plata += CONTRATO.premio
	e.carta = "ascenso" if e.grado < GRADOS.size() - 1 else "cumplido"
	if e.grado == GRADOS.size() - 2:
		Copla.anotar(e, "grado", e.lugar)
	e.grado = mini(e.grado + 1, GRADOS.size() - 1)
	return "[b]Cumpliste el contrato con %s.[/b]" % c.jefe


## La noticia del contrato que falta mostrar: ascenso, cumplido, vencido o "". Se lee una sola vez.
static func leer_carta() -> String:
	var c: String = e.carta
	if c:
		e.carta = ""
		guardar()
	return c
