extends RefCounted
## Las páginas de Cómo jugar que explican la campaña: una imagen y un texto corto cada una.
## Las imágenes son del juego y las saca herramientas/sacar_paginas.gd.

const Interfaz := preload("res://scripts/interfaz.gd")
const FOTOS := "res://imagenes/ayuda/%s.webp"
const PAGINAS := [
	["mapa", "Viajar", "Empezás en Jujuy con 30 hombres y sin grado. Hacé [b]clic en un lugar vecino[/b], o en su botón «Viajar»: cada camino lleva unos días y puede pasar algo. Las marcas con sables son enemigos que andan por ahí. Con el mouse sobre un lugar ves de quién es y qué hay. En las primeras peleas conviene buscar bandidos y partidas chicas."],
	["tropa", "Juntar tropa", "En cada lugar hay [b]voluntarios[/b]. En «Tu tropa» sumás hombres y armás unidades. Empezás con [b]milicia[/b]: con las batallas gana experiencia y la ascendés a enlistados, profesionales y [b]élite[/b]. También se recluta ya formada, por mucha plata. Los que caen se llevan su experiencia: cuidá a tus veteranos y [b]descansá[/b] tres días cuando estén cansados."],
	["contrato", "Conseguir un general", "Con [b]50 hombres[/b] presentate ante Güemes, en Salta, o Belgrano, en Tucumán. Te da plata y el grado de capitán, y desde ahí podés sumar caballería y cañones en las ciudades. Cada [b]contrato[/b] pide 3 victorias contra 80 hombres o más en 120 días, y trae un ascenso. El objetivo es volver a ser [b]coronel[/b]."],
	["general", "Mejorar a tu general", "Cada combate da [b]experiencia[/b]: un punto por cada hombre del rival si ganás, y más por una ciudad. Con esos puntos aprendés cinco [b]habilidades[/b] en «Tu general». Dos valen siempre: el séquito a caballo y la voz de mando. Las otras tres son [b]órdenes[/b] que das en la batalla: una por turno, y cada una una vez por batalla."],
	["expedicion", "Salir de expedición", "Desde los lugares con realistas cerca podés salir a [b]buscar pelea[/b]. Después de cada encuentro elegís si seguís o volvés. En territorio realista hay más peligro y mejor botín. Los heridos se reincorporan al volver."],
	["sitio", "Defender ciudades", "Cuando ya tenés jefe, los realistas bajan a [b]sitiar ciudades[/b]. Desde el aviso hay unos 10 días hasta el asalto. Podés atacar a los sitiadores o entrar y defenderla. En «Defensas» se compran barricadas, milicianos, víveres y un cañón. Si caen Salta y Tucumán, perdés la campaña."],
	["ciudad", "Pelear en una ciudad", "El que ataca tiene [b]15 rondas[/b] para vencer a todos o pisar una de las [b]dos entradas[/b], las del arco y la bandera. En las azoteas entran la infantería, los fusileros y el general a pie, y ahí están a cubierto. Los cañones rompen casas y barricadas. Así se conquistan Tupiza y Potosí, que cierran el capítulo 1, y también Tarija."],
	["campo", "El campo también pelea", "En campo abierto hay cosas para usar, una vez cada una: [b]pasto seco, una tropilla, piedras flojas o el puente[/b]. Poné una unidad al lado y tocá su botón, como «Prender el pasto»: gasta su ataque. Pega recién al empezar tu próximo turno, en las casillas fucsias, y le pega a [b]cualquiera[/b] que esté ahí. El rival también las usa: si ves el aviso, corré tu tropa."],
	["fogon", "Tus sargentos", "Cada unidad tiene un [b]sargento con nombre[/b], de los treinta que salieron con vos. Al descansar te sentás en el [b]fogón[/b] con uno: desde esa noche su unidad gana algo propio, y con más noches te pide cosas y te las devuelve. Si perdés, uno puede [b]cubrir la retirada[/b]. El que cae no vuelve."],
	["duelo", "Los momentos difíciles", "Algunas cosas las podés [b]jugar vos mismo[/b]: retar a duelo a un jefe del rey, perseguirlo si se escapa, frenar una carga, retirarte cubriendo, robar en un campamento dormido, cortar un río, entrar de noche a una ciudad, apuntar tus cañones o jugar un truco en el fogón. El botón aparece en el cartel cuando se puede, [b]una vez cada una[/b]. Siempre podés practicar antes o tocar «Resolver solo». Ayudan, pero la batalla la ganás en el campo."],
	["cuaderno", "El cuaderno", "Con la tecla [b]C[/b] o el botón del cuaderno ves las [b]promesas[/b] que hiciste en los caminos y su plazo, la [b]red de informantes[/b] de Macacha, las [b]cintas[/b] que ganan tus banderas, los [b]jefes realistas[/b] que se acuerdan de vos y la [b]copla[/b] que cuenta tu campaña."],
]


## volver se llama al cerrar la última o al salir antes.
static func mostrar(ui: Interfaz, volver: Callable, cual := 0) -> void:
	var p: Array = PAGINAS[cual]
	var botones := []
	if cual > 0:
		botones.append(["Anterior", mostrar.bind(ui, volver, cual - 1)])
	if cual < PAGINAS.size() - 1:
		botones.append(["Siguiente", mostrar.bind(ui, volver, cual + 1)])
	botones.append(["Volver" if cual < PAGINAS.size() - 1 else "Listo", volver])
	ui.cartel(p[1], cuerpo(ui, load(FOTOS % p[0]), p[2]), botones, 960, false, "%d de %d" % [cual + 1, PAGINAS.size()])


## Una imagen con su texto: abajo si es apaisada, al costado si es alta.
static func cuerpo(ui: Interfaz, imagen: Texture2D, texto: String) -> Control:
	var alta := imagen.get_height() > imagen.get_width()
	var v: BoxContainer = HBoxContainer.new() if alta else VBoxContainer.new()
	v.add_theme_constant_override("separation", 34 if alta else 14)
	var foto := TextureRect.new()
	foto.texture = imagen
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size = Vector2(410, 605) if alta else Vector2(960, 440)
	v.add_child(foto)
	var t := ui._rico(516 if alta else 960)
	for k in ["normal", "bold", "italics"]:
		t.add_theme_font_size_override(k + "_font_size", 25 if alta else 23)
	t.custom_minimum_size.y = 125  # para que los botones no salten de una página a otra
	if alta:
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.text = texto
	v.add_child(t)
	return v
