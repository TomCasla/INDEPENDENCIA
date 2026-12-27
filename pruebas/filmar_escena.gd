extends SceneTree
## Muestra una cinemática suelta. Con --write-movie la graba; con una carpeta y cada cuánto, saca fotos.
## godot --path . --fixed-fps 24 --script res://pruebas/filmar_escena.gd -- <escena> [carpeta segundos]
const Campania := preload("res://scripts/campania.gd")
const Cinematica := preload("res://scripts/cinematica.gd")
const Sonidos := preload("res://scripts/sonidos.gd")
const TROPA := [{tipo = "G", hombres = 24, cat = 1, exp = 3.0}, {tipo = "I", hombres = 30, cat = 2}, {tipo = "F", hombres = 28, cat = 2}, {tipo = "I", hombres = 26, cat = 1},
	{tipo = "A", hombres = 12, cat = 1}, {tipo = "C", hombres = 24, cat = 2}, {tipo = "I", hombres = 20, cat = 0}]
const Charlas := preload("res://scripts/charlas.gd")
const COMUN := {tablero = "ciudad", lugar = "Salta", hora = "mañana", jefe = "Güemes", grado = "Mayor", fecha = "12 de marzo de 1817", ejercito = TROPA, aldea = false, terreno = "quebrada", clima = "sol"}
const ESCENAS := {
	"ascenso": {},
	"ascenso-tucuman": {clase = "ascenso", lugar = "Tucumán", hora = "tarde", jefe = "Belgrano", grado = "Teniente coronel"},
	"tomada": {tablero = "valle", lugar = "Tarija", hora = "tarde"},
	"tomada-aldea": {clase = "tomada", tablero = "quebrada", lugar = "Suipacha", aldea = true},
	"defendida": {lugar = "Jujuy", cerco = false},
	"defendida-cerco": {clase = "defendida", tablero = "monte", lugar = "Orán", cerco = true, hora = "mediodía"},
	"presentarse": {cual = "primera"},
	"presentarse-belgrano": {clase = "presentarse", jefe = "Belgrano", cual = "primera"},
	"presentarse-cambia": {clase = "presentarse", jefe = "Belgrano", lugar = "Tucumán", cual = "cambia"},
	"informe": {motivo = 2},
	"informe-belgrano": {clase = "informe", jefe = "Belgrano", lugar = "Tucumán", motivo = "contrato"},
	"jefe-escapa": {clase = "jefe_vencido", jefe = "Olañeta", escapa = true},
	"jefe-rinde": {clase = "jefe_vencido", jefe = "La Serna", escapa = false, terreno = "lomas", hora = "tarde"},
	"campo-heridos": {clase = "campo", que = "heridos", hora = "tarde"},
	"campo-canon": {clase = "campo", que = "canon", terreno = "lomas", clima = "nieve"},
	"camino": {donde = "Camino de Jujuy a Tilcara", charla = "madre"},
	"camino-chasqui": {clase = "camino", donde = "Camino de Salta a Metán", charla = "azurduy", terreno = "monte"},
	"camino-guemes": {clase = "camino", donde = "Camino de Salta a Jujuy", charla = "guemes", terreno = "lomas", hora = "tarde"},
	"cierre": {tablero = "capital", lugar = "Potosí", jefe = "Belgrano"},
}


static func datos(cual: String) -> Dictionary:
	var x: Dictionary = COMUN.merged(ESCENAS[cual], true)
	x.clase = x.get("clase", cual)
	x.titulo = "%s, %s" % [x.lugar, x.fecha]
	x.salida = {}
	if x.clase in ["presentarse", "informe"]:
		var paga: Dictionary = Campania.PAGA_GENERAL[x.jefe]
		x.datos = {nombre = "Paz", pesos = paga.adelanto, hombres = paga.hombres, guerra = "Mientras Potosí sea del rey, van a seguir bajando.",
			valle = Charlas.DEL_VALLE[x.jefe][0]}
	if x.has("charla"):
		x.charla = Charlas.CAMINO.filter(func(c): return c.id == x.charla)[0]
	return x


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := Node.new()
	root.add_child.call_deferred(n)
	var son := Sonidos.new()
	n.add_child(son)
	await process_frame
	Campania.nueva("normal")
	Campania.e.grado = 1
	_contestar()
	if a.size() > 1:
		_fotos(a[0], a[1], float(a[2]))
	var t := Time.get_ticks_msec()
	await Cinematica.ver(n, datos(a[0]), son)
	print("terminó ", Time.get_ticks_msec() - t)
	quit()


func _fotos(cual: String, carpeta: String, cada: float) -> void:
	var c: Cinematica
	while c == null:
		await process_frame
		for x in root.find_children("*", "CanvasLayer", true, false):
			if x is Cinematica: c = x
	# Se salta el tiempo entre foto y foto: dibujar todos los cuadros acá es lentísimo
	var i := 0
	while c.mundo == null: await process_frame
	RenderingServer.render_loop_enabled = false
	var toca := .7
	while is_instance_valid(c) and c.is_inside_tree():
		if c._t >= toca:
			RenderingServer.render_loop_enabled = true
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s-%02d.jpg" % [carpeta, cual, i], .9)
			i += 1
			toca += cada
			RenderingServer.render_loop_enabled = false
		await process_frame
	RenderingServer.render_loop_enabled = true


## Pasa los diálogos solo: espera a que se lea cada frase y contesta la primera respuesta.
func _contestar() -> void:
	var lleva := 0.0
	while true:
		await process_frame
		for c in root.find_children("*", "CanvasLayer", true, false):
			if c is Cinematica and c._caja and c._caja.visible and c.conversa:
				lleva += 1 / 24.0
				if c._dice.visible_ratio >= 1 and lleva > c._dice.text.length() / 55.0 + (1.6 if c._respuestas.visible else 1.1):
					lleva = 0
					c._toque.emit(0)
