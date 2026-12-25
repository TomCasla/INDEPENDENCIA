extends SceneTree
## Saca las imágenes de los carteles y de los paneles de los lugares (imagenes/carteles/), con las cosas del campo de batalla.
## godot --path . --resolution 1600x900 --script res://herramientas/sacar_carteles.gd [-- nombre nombre...]
const Campania := preload("res://scripts/campania.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Figuras := preload("res://scripts/figuras.gd")
const DESTINO := "res://imagenes/carteles"

## campo; de y a, la cámara; tropa: tipo, bando, x, y, hacia dónde mira (0 norte, 1 este, 2 sur, 3 oeste), hombres y pose;
## cosas: qué, x, z, giro. El norte es el fondo. gris apaga los colores.
const ESCENAS := {
	"bandidos": {campo = ["monte", 0], hora = "tarde", bandidos = true, de = Vector3(.9, .8, 7.0), a = Vector3(0, .55, 3.6),
		tropa = [["I", 1, 5, 9, 2, 14, "firme"], ["C", 1, 7, 9, 2, 20], ["I", 1, 4, 9, 2, 20]]},
	"dispersos": {campo = ["lomas", 0], hora = "tarde", de = Vector3(1.0, 1.0, 3.9), a = Vector3(0, .35, .4),
		tropa = [["I", 1, 5, 6, 1, 8], ["F", 1, 7, 6, 3, 6]], cosas = [["fuego", .5, 1.2], ["carpa", 1.9, -.3, .5]]},
	"saqueadores": {campo = {ciudad = "valle"}, hora = "tarde", de = Vector3(1.0, 1.15, 8.5), a = Vector3(-.3, .75, 4.0),
		tropa = [["I", 1, 5, 10, 1, 16, "carga"], ["C", 1, 6, 10, 2, 16]], cosas = [["humo", -2.2, 2.6], ["humo", 1.8, 2.0]]},
	"voluntarios": {campo = ["lomas", 1], hora = "mañana", bandidos = true, de = Vector3(-.8, .85, 3.5), a = Vector3(.1, .5, .3),
		tropa = [["I", 1, 5, 6, 2, 20], ["I", 1, 6, 6, 2, 16], ["C", 1, 7, 5, 2, 12]], cosas = [["bandera", -.95, 1.5]]},
	"patrulla": {campo = ["quebrada", 1], hora = "mañana", de = Vector3(2.4, 1.0, 3.3), a = Vector3(0, .5, .2),
		tropa = [["C", 1, 6, 6, 1, 20, "marcha"], ["I", 1, 5, 6, 1, 24, "marcha"], ["I", 1, 4, 6, 1, 24, "marcha"]]},
	"caravana": {campo = ["quebrada", 0], hora = "tarde", de = Vector3(1.6, 1.1, 3.7), a = Vector3(0, .45, .2),
		tropa = [["C", 1, 7, 6, 1, 16, "marcha"], ["I", 1, 4, 5, 1, 20, "marcha"]], cosas = [["carreta", .1, 1.0, 0.0], ["carreta", -1.5, .9, 0.0]]},
	"campamento": {campo = ["lomas", 0], hora = "tarde", de = Vector3(0, 1.35, 4.4), a = Vector3(0, .4, 0),
		tropa = [["I", 1, 5, 6, 2, 8]], cosas = [["carpa", -1.7, .6, .3], ["carpa", -.4, -.6, 0.0], ["carpa", 1.0, -.4, -.2], ["carpa", 2.1, .7, -.4], ["fuego", .5, 1.1]]},
	"campamento-propio": {campo = ["quebrada", 1], hora = "tarde", de = Vector3(-.4, 1.2, 4.2), a = Vector3(0, .45, 0),
		tropa = [["G", 0, 5, 6, 2, 12], ["C", 0, 8, 6, 3, 12]], cosas = [["carpa", -1.9, .4, .3], ["carpa", .5, -.5, -.1], ["fuego", .75, 1.35]]},
	"emboscada": {campo = ["monte", 1], hora = "mañana", de = Vector3(0, .95, 7.4), a = Vector3(0, .5, 3.6),
		tropa = [["F", 1, 4, 9, 1, 20, "apunta"], ["F", 1, 7, 9, 3, 20, "apunta"], ["I", 1, 5, 8, 2, 24, "carga"], ["I", 1, 6, 8, 2, 24, "carga"]], cosas = [["tiros", -.7, 4.2], ["tiros", .8, 4.2]]},
	"ejercito": {campo = ["lomas", 1], hora = "mañana", de = Vector3(-1.6, 1.35, 4.6), a = Vector3(.3, .45, -.8),
		tropa = [["G", 1, 5, 6, 2, 24], ["I", 1, 4, 5, 2, 30], ["I", 1, 5, 5, 2, 30], ["F", 1, 6, 5, 2, 24], ["C", 1, 7, 6, 2, 20], ["I", 1, 6, 4, 2, 30], ["I", 1, 5, 4, 2, 30], ["F", 1, 7, 4, 2, 24], ["A", 1, 8, 5, 2, 8], ["I", 1, 4, 4, 2, 30], ["C", 1, 3, 5, 2, 20]]},
	"sitio": {campo = {ciudad = "ciudad"}, hora = "tarde", de = Vector3(-.5, 1.75, -8.3), a = Vector3(0, .75, -1.0),
		tropa = [["I", 1, 4, 1, 2, 30], ["A", 1, 7, 1, 2, 8], ["I", 1, 6, 1, 2, 30], ["G", 1, 5, 1, 2, 24]], cosas = [["carpa", 3.0, -4.0, 2.8], ["carpa", -2.9, -4.2, 3.5], ["humo", .8, 3.0]]},
	"defensa": {campo = {ciudad = "ciudad", barricadas = 3}, hora = "mañana", de = Vector3(2.0, 1.9, 5.2), a = Vector3(-.2, .7, .9),
		tropa = [["F", 0, 7, 7, 0, 24, "apunta"], ["I", 0, 5, 7, 0, 30, "firme"], ["I", 0, 4, 6, 0, 30, "firme"], ["I", 1, 5, 3, 2, 30, "carga"], ["I", 1, 6, 3, 2, 30, "carga"], ["I", 1, 4, 3, 2, 30, "carga"]], cosas = [["tiros", 1.0, 1.4], ["humo", -2.5, 1.0]]},
	"defensas": {campo = {ciudad = "ciudad", barricadas = 3, defiende = 1}, nuestra = true, hora = "mañana", de = Vector3(1.2, 1.25, 2.6), a = Vector3(-.3, .45, -1.6),
		tropa = [["A", 0, 5, 5, 2, 8], ["I", 0, 7, 5, 2, 20], ["I", 0, 3, 5, 2, 20]]},
	"cayo": {campo = {ciudad = "ciudad"}, hora = "tarde", gris = .4, de = Vector3(1.0, 1.15, 8.7), a = Vector3(-.2, .8, 4.0),
		tropa = [["G", 1, 5, 10, 2, 24], ["I", 1, 6, 10, 2, 30]], cosas = [["humo", -2.0, 2.6], ["humo", 1.9, 2.2], ["humo", .2, 1.0]]},
	"recuperada": {campo = {ciudad = "ciudad"}, hora = "mañana", de = Vector3(-.9, 1.1, 8.6), a = Vector3(0, .8, 4.2),
		tropa = [["C", 0, 5, 10, 2, 20, "festejo"], ["G", 0, 6, 10, 2, 24, "festejo"], ["I", 0, 7, 10, 2, 24, "festejo"]]},
	"potosi": {campo = {ciudad = "capital"}, hora = "mañana", de = Vector3(-1.0, 1.15, 8.7), a = Vector3(0, .85, 4.2),
		tropa = [["G", 0, 5, 10, 2, 24, "festejo"], ["I", 0, 6, 10, 2, 30, "festejo"], ["I", 0, 4, 10, 2, 30, "festejo"]]},
	"puertas": {campo = {ciudad = "quebrada", barricadas = 2, defiende = 1}, hora = "mañana", de = Vector3(.6, 1.75, 8.2), a = Vector3(0, .75, 1.0),
		tropa = [["G", 0, 5, 9, 0, 24], ["I", 0, 4, 9, 0, 30], ["A", 0, 7, 9, 0, 8], ["I", 0, 6, 9, 0, 30]]},
	"marcha": {campo = ["quebrada", 1], hora = "mañana", de = Vector3(-2.3, 1.2, 3.8), a = Vector3(.2, .45, -.4),
		tropa = [["G", 0, 5, 6, 0, 24, "marcha"], ["I", 0, 5, 5, 0, 30, "marcha"], ["F", 0, 6, 4, 0, 24, "marcha"], ["A", 0, 4, 5, 0, 8], ["C", 0, 6, 3, 0, 20, "marcha"], ["I", 0, 5, 3, 0, 30, "marcha"]]},
	"viaje": {campo = ["lomas", 0], hora = "mañana", de = Vector3(2.6, 1.05, 3.4), a = Vector3(0, .45, .2),
		tropa = [["C", 0, 6, 6, 1, 20, "marcha"], ["G", 0, 5, 6, 1, 20, "marcha"], ["I", 0, 4, 6, 1, 24, "marcha"], ["I", 0, 3, 6, 1, 24, "marcha"]]},
	"expedicion": {campo = ["quebrada", 0], hora = "tarde", de = Vector3(1.2, .9, 3.5), a = Vector3(-.1, .55, 0),
		tropa = [["C", 0, 5, 6, 2, 20], ["C", 0, 6, 5, 2, 20], ["G", 0, 7, 6, 2, 12]]},
	"tropa": {campo = ["lomas", 0], hora = "mañana", de = Vector3(0, .85, 3.6), a = Vector3(0, .5, .4),
		tropa = [["I", 0, 4, 6, 2, 30], ["G", 0, 5, 6, 2, 24], ["F", 0, 6, 6, 2, 24], ["C", 0, 7, 6, 2, 20], ["C", 0, 3, 6, 2, 20], ["A", 0, 8, 6, 2, 8]]},
	"general": {campo = ["lomas", 1], hora = "tarde", de = Vector3(.5, .85, 2.7), a = Vector3(-.3, .62, .4),
		tropa = [["G", 0, 5, 6, 2, 24], ["I", 0, 4, 5, 2, 24], ["I", 0, 6, 5, 2, 24]]},
	"ascenso": {campo = {ciudad = "ciudad"}, hora = "mañana", de = Vector3(.5, .95, 7.9), a = Vector3(-.2, .75, 4.6),
		tropa = [["G", 0, 5, 10, 2, 24, "festejo"], ["I", 0, 4, 10, 2, 30, "firme"], ["I", 0, 6, 10, 2, 30, "firme"]]},
	"despacho": {campo = ["lomas", 0], hora = "tarde", de = Vector3(.9, .85, 3.2), a = Vector3(0, .5, .5),
		tropa = [["G", 0, 5, 6, 1, 6], ["G", 0, 6, 6, 3, 6]], cosas = [["carpa", -1.3, -.2, .3], ["carpa", 1.7, -.4, -.3]]},
	"tormenta": {campo = ["monte", 0], hora = "mañana", gris = .6, oscuro = .85, lluvia = true, de = Vector3(1.9, 1.1, 7.3), a = Vector3(0, .5, 3.7),
		tropa = [["C", 0, 6, 9, 1, 20, "marcha"], ["I", 0, 5, 9, 1, 24, "marcha"], ["I", 0, 4, 9, 1, 24, "marcha"]]},
	"derrota": {campo = ["lomas", 0], hora = "tarde", gris = .6, oscuro = .8, de = Vector3(.8, .75, 3.6), a = Vector3(0, .45, 0),
		cosas = [["bandera-caida", -.2, 1.4], ["humo", 1.2, -.5], ["humo", -1.6, -1.0]], tropa = [["I", 0, 5, 5, 0, 16, "huida"], ["I", 0, 7, 4, 0, 16, "huida"]]},
	"victoria": {campo = ["lomas", 1], hora = "mañana", de = Vector3(-.9, .8, 3.5), a = Vector3(0, .58, .4),
		tropa = [["G", 0, 5, 6, 2, 24, "festejo"], ["I", 0, 6, 6, 2, 30, "festejo"], ["F", 0, 4, 6, 2, 24, "festejo"], ["C", 0, 7, 5, 2, 20, "festejo"]]},
	"pausa": {campo = ["quebrada", 1], hora = "tarde", de = Vector3(1.0, .85, 3.3), a = Vector3(0, .5, .4),
		tropa = [["I", 0, 5, 6, 2, 12], ["C", 0, 6, 5, 3, 8]], cosas = [["fuego", .9, 1.5], ["carpa", -1.6, .2, .3], ["carpa", 1.9, -.6, -.3]]},
}
## Los lugares: de dónde se mira cada tablero. Se saca uno a la mañana y otro a la tarde, desde el otro lado.
const LUGARES := {"ciudad": 6.9, "capital": 6.9, "quebrada": 6.6, "monte": 6.8, "valle": 6.8}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DESTINO)
	var pedidas := OS.get_cmdline_user_args()
	var todas := ESCENAS.duplicate()
	for t: String in LUGARES:
		for i in 2:
			var s: float = [1, -1][i]
			todas["lugar-%s-%s" % [t, ["manana", "tarde"][i]]] = {campo = {ciudad = t}, hora = ["mañana", "tarde"][i], lugar = true,
				de = Vector3(s * 2.6, 1.9, LUGARES[t] + 1.6), a = Vector3(s * -.1, .95, 3.4), tropa = [["I", 0 if t != "capital" else 1, 5 + i, 10, 2, 8]]}
	for n: String in todas:
		if pedidas and not n in pedidas: continue
		await _sacar(n, todas[n])
		print(n)
	quit()


func _sacar(n: String, x: Dictionary) -> void:
	var campo := {terreno = "", medida = "grande", cual = 0, espejo = false, hora = x.hora}
	if x.campo is Array:
		campo.terreno = x.campo[0]
		campo.cual = x.campo[1]
	else:
		campo.merge({ciudad = x.campo.ciudad, barricadas = x.campo.get("barricadas", 0), defiende = x.campo.get("defiende", 0), plus = 0}, true)
	Campania.pelea = {suelta = true, titulo = "", nivel = "normal", cansados = false, aguante = 0, campo = campo,
		clase = "bandidos" if x.get("bandidos", false) else "", propias = [{tipo = "G", hombres = 10}], rivales = [{tipo = "G", hombres = 10}]}
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://escenas/batalla.tscn")
	await process_frame
	while current_scene == null or current_scene.name != "Batalla": await process_frame
	await process_frame
	var b := current_scene
	b.set_process(false)
	b.ui.raiz.visible = false
	b.ui.cerrar_cartel()
	b._de_cerca = true
	for r: Node3D in b.regs.values(): r.visible = false
	b.est.fichas.clear()
	seed(n.hash())
	for t: Array in x.tropa:
		var f = b._poner([t[0], t[2], t[3]], t[1], t[5])
		f.mira = t[4]
		var r = b.regs[f.id]
		r.position = Escenario.centro(f.pos)
		r.rotation.y = r.angulo(f.mira)
		r.apoyar()
		r._flecha.visible = false
		if t.size() > 6: r.pose(t[6])
	for m: MeshInstance3D in b.esc.find_children("*", "MeshInstance3D", true, false):  # la reja del tablero
		if m.material_override and m.material_override == b.esc._materiales.get("reja"): m.visible = false
	b.esc.limpiar_marcas()
	if x.get("nuestra", false):  # la bandera de los arcos es la del que defiende
		Escenario.Reglas.DEFIENDE = 0
		for q: Vector2i in b.esc._edificios.keys():
			if Escenario.Reglas.terreno(q) == "E": b.esc.edificar(q)
	for c: Array in x.get("cosas", []):
		_cosa(b, c)
	b.cam.position = x.de
	b.cam.look_at(x.a)
	b.cam.fov = 38
	await create_timer(1.3).timeout
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image()
	if x.get("lugar", false):
		i = i.get_region(Rect2i(150, 40, 1300, 748))
		i.resize(800, 460, Image.INTERPOLATE_LANCZOS)
	else:
		i = i.get_region(Rect2i(0, 130, 1600, 560))
		i.resize(1200, 420, Image.INTERPOLATE_LANCZOS)
	if x.has("gris"):
		i.adjust_bcs(x.get("oscuro", 1.0), 1.0, 1.0 - x.gris)
	if x.get("lluvia", false):
		_llover(i)
	i.save_webp("%s/%s.webp" % [DESTINO, n], true, .84)


func _llover(i: Image) -> void:
	for g in 900:
		var p := Vector2(randf() * i.get_width(), randf() * i.get_height())
		var largo := randi_range(10, 26)
		for k in largo:
			var q := Vector2i(p + Vector2(-.25, 1) * k)
			if Rect2i(Vector2i.ZERO, i.get_size()).has_point(q):
				i.set_pixelv(q, i.get_pixelv(q).lerp(Color(.8, .87, .95), .22))


func _cosa(b: Node, c: Array) -> void:
	var p := Vector3(c[1], Escenario.piso(c[1], c[2]), c[2])
	var m := MeshInstance3D.new()
	match c[0]:
		"humo":
			b.fx.nube(p + Vector3(0, .5, 0), 26, Color("4a443e"), .9, 4.5, Vector3(.1, 1.3, 0), 22, .7)
			return
		"tiros":
			b.fx.nube(p + Vector3(0, .5, 0), 22, Color("eeebe4"), .45, 5.0, Vector3(.6, .3, 0), 80, .5)
			return
		"fuego":
			_fuego(b, p)
			return
		"carpa": m.mesh = _carpa()
		"carreta": m.mesh = _carreta()
		"bandera", "bandera-caida": m.mesh = _bandera()
	m.material_override = Figuras.material()
	b.campo.add_child(m)
	m.position = p
	m.rotation.y = c[3] if c.size() > 3 else 0.0
	if c[0] == "bandera-caida":
		m.rotation = Vector3(.25, .3, -.55)


func _bandera() -> ArrayMesh:
	var p := Figuras.Pieza.new()
	p.palo(Vector3.ZERO, Vector3(0, 1.15, 0), .014, .012, Figuras.MADERA, 5)
	for i in 3:
		p.caja(.5, .11, .008, [Color("7db4dc"), Color("f4f1e6"), Color("7db4dc")][i], Vector3(.26, 1.08 - .11 * i, 0))
	return p.malla()


func _carpa() -> ArrayMesh:
	var p := Figuras.Pieza.new()
	var tela := Color("d9cbaa")
	for s: float in [-1.0, 1.0]:
		p.caja(.03, 1.0, 1.15, tela, Vector3(s * .29, .4, 0), Vector3(0, 0, s * .62))
	for i in 7:  # el fondo, en escalones
		var y := .05 + i * .115
		p.caja((.8 - y) * 1.4, .12, .02, tela.darkened(.12), Vector3(0, y, -.5))
	p.palo(Vector3(0, 0, .56), Vector3(0, .9, .56), .018, .015, Figuras.MADERA, 5)
	p.palo(Vector3(0, .82, .56), Vector3(0, .82, -.56), .014, .014, Figuras.MADERA, 5)
	return p.malla()


func _carreta() -> ArrayMesh:
	var p := Figuras.Pieza.new()
	var m := Figuras.MADERA
	p.caja(.95, .06, .5, m, Vector3(0, .36, 0))
	for s: float in [-1.0, 1.0]:
		p.caja(.95, .2, .03, m.lightened(.1), Vector3(0, .47, s * .25))
		for k in 10:  # la rueda
			var a := k * TAU / 10
			var q := (k + 1) * TAU / 10
			var c := Vector3(0, .3, s * .32)
			p.palo(c + Vector3(cos(a), sin(a), 0) * .3, c + Vector3(cos(q), sin(q), 0) * .3, .022, .022, m.darkened(.3), 5)
			p.palo(c, c + Vector3(cos(a), sin(a), 0) * .3, .012, .012, m, 4)
	for i in 5:
		p.bola(.15, Color("b79a68"), Vector3(-.34 + i * .17, .56 + (i % 2) * .05, (i % 3 - 1) * .09), Vector3(1, .8, 1))
	p.palo(Vector3(.45, .36, 0), Vector3(1.05, .3, 0), .025, .02, m, 5)
	return p.malla()


func _fuego(b: Node, p: Vector3) -> void:
	var l := Figuras.Pieza.new()
	for k in 5:
		var a := k * TAU / 5
		l.palo(Vector3(cos(a), .02, sin(a)) * .17, Vector3(0, .16, 0), .025, .018, Figuras.MADERA.darkened(.4), 5)
	var m := MeshInstance3D.new()
	m.mesh = l.malla()
	m.material_override = Figuras.material()
	b.campo.add_child(m)
	m.position = p
	var llama := StandardMaterial3D.new()
	llama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	llama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	llama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for x: Array in [[.1, .36, Color(1, .45, .1, .55)], [.06, .25, Color(1, .8, .35, .8)]]:
		var c := CylinderMesh.new()
		c.bottom_radius = x[0]; c.top_radius = 0; c.height = x[1]
		var f := MeshInstance3D.new()
		f.mesh = c
		var mat := llama.duplicate()
		mat.albedo_color = x[2]
		f.material_override = mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.campo.add_child(f)
		f.position = p + Vector3(0, x[1] / 2 + .04, 0)
	var luz := OmniLight3D.new()
	luz.light_color = Color("ff9a45")
	luz.light_energy = 2.5
	luz.omni_range = 2.2
	b.campo.add_child(luz)
	luz.position = p + Vector3(0, .4, 0)
	b.fx.nube(p + Vector3(0, .4, 0), 8, Color("8d867c"), .3, 4.0, Vector3(0, .8, 0), 14, .35)
