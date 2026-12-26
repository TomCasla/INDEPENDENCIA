extends SceneTree
## Saca las escenas de la historia (imagenes/historia/ y capitulos/cierre.webp). El mapa lo hace dibujar_ruta.py.
## godot --path . --resolution 1600x900 --script res://herramientas/sacar_historia.gd [-- nombre]
const Campania := preload("res://scripts/campania.gd")
const Escenario := preload("res://scripts/escenario.gd")

## campo, cámara (de dónde y a dónde mira) y tropas: tipo, bando, x, y, hacia dónde mira, hombres.
const ESCENAS := {
	"retaguardia": {terreno = "quebrada", cual = 1, hora = "tarde", de = Vector3(1.7, 1.25, 4.1), a = Vector3(-.75, .45, -1.0),
		tropa = [["G", 0, 5, 7, 2, 24], ["F", 0, 5, 6, 2, 26], ["F", 0, 4, 5, 2, 26], ["I", 0, 5, 4, 2, 30], ["C", 0, 4, 3, 2, 20], ["I", 0, 5, 2, 2, 30]]},
	"columna": {terreno = "quebrada", cual = 0, hora = "mañana", de = Vector3(-2.6, 1.3, 3.6), a = Vector3(.6, .4, -1.6),
		tropa = [["C", 1, 4, 6, 2, 20], ["G", 1, 6, 6, 2, 24], ["I", 1, 5, 5, 2, 30], ["F", 1, 6, 5, 2, 26], ["F", 1, 7, 4, 2, 26], ["I", 1, 5, 4, 2, 30], ["A", 1, 6, 3, 2, 8], ["I", 1, 7, 3, 2, 30]]},
	"castigo": {terreno = "lomas", cual = 0, hora = "tarde", de = Vector3(1.7, .95, 2.6), a = Vector3(-.5, .45, -1.5),
		tropa = [["G", 0, 5, 5, 0, 3]]},
	"leales": {terreno = "lomas", cual = 1, hora = "mañana", de = Vector3(1.5, 1.3, 3.6), a = Vector3(-.35, .4, -.4),
		tropa = [["G", 0, 5, 6, 2, 10], ["I", 0, 4, 6, 2, 10], ["F", 0, 6, 6, 2, 10]]},
	"cierre": {terreno = "quebrada", cual = 0, hora = "tarde", de = Vector3(-2.4, 1.35, 3.8), a = Vector3(.5, .45, -1.4),
		tropa = [["G", 0, 5, 6, 0, 24], ["C", 0, 4, 6, 0, 20], ["I", 0, 6, 5, 0, 30], ["F", 0, 5, 5, 0, 26], ["F", 0, 7, 4, 0, 26], ["I", 0, 5, 4, 0, 30], ["A", 0, 6, 3, 0, 8], ["I", 0, 7, 3, 0, 30]]},
}


func _init() -> void:
	var pedidas := OS.get_cmdline_user_args()
	for n: String in ESCENAS:
		if pedidas and not n in pedidas: continue
		var x: Dictionary = ESCENAS[n]
		Campania.pelea = {suelta = true, titulo = "", nivel = "normal", cansados = false, aguante = 0,
			campo = {terreno = x.terreno, medida = "grande", cual = x.cual, espejo = false, hora = x.hora},
			propias = [{tipo = "G", hombres = 10}], rivales = [{tipo = "G", hombres = 10}]}
		RenderingServer.render_loop_enabled = false  # sin dibujar mientras carga
		change_scene_to_file.call_deferred("res://escenas/batalla.tscn")
		await create_timer(.5).timeout
		while current_scene == null or current_scene.name != "Batalla": await process_frame
		var b := current_scene
		b.set_process(false)
		root.mode = Window.MODE_WINDOWED  # el recorte cuenta con 1600x900
		root.size = Vector2i(1600, 900)
		b.ui.raiz.visible = false
		b.ui.cerrar_cartel()
		b.esc.limpiar_marcas()
		for r: Node3D in b.regs.values(): r.visible = false
		b._de_cerca = true
		for t: Array in x.tropa:
			var f = b._poner([t[0], t[2], t[3]], t[1], t[5])
			f.mira = t[4]
			var r = b.regs[f.id]
			r.position = Escenario.centro(f.pos)
			r.rotation.y = r.angulo(f.mira)
			r.apoyar()
			r._flecha.visible = false
		while b._por_armar: b._armar_cuadros()
		b.esc.limpiar_marcas()
		b.cam.position = x.de
		b.cam.look_at(x.a)
		await create_timer(1.0).timeout
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		var i := root.get_texture().get_image()
		i = i.get_region(Rect2i(0, 83, 1600, 733))
		i.resize(1200, 550, Image.INTERPOLATE_LANCZOS)
		i.save_webp("res://imagenes/%s/%s.webp" % ["capitulos" if n == "cierre" else "historia", n], true, .86)
		print(n)
	quit()
