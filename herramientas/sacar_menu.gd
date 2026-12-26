extends SceneTree
## El fondo del menú (los dos ejércitos formados) y las muestras de la calidad de las opciones. Una imagen por corrida:
## godot --path . --windowed --resolution 2560x1440 --script res://herramientas/sacar_menu.gd -- fondo.png alta
## Con "tela" al final, la bandera sale con su paño; sin eso va el asta sola, porque el menú la hace flamear encima.
## Para la muestra de Baja: --rendering-method gl_compatibility y "baja tela". Después, pasar a imagenes/menu.jpg y,
## recortadas a 1240 x 401 desde (180, 270) de 1600 x 900, a imagenes/opciones/alta.webp y baja.webp.
const Escenario := preload("res://scripts/escenario.gd")


func _init() -> void:
	_ir()


func _ir() -> void:
	var a := OS.get_cmdline_user_args()
	Escenario.Opciones.rico = a[1] == "alta"
	seed(5)
	RenderingServer.render_loop_enabled = false
	await process_frame
	var c: CanvasLayer = load("res://scripts/cinematica.gd").new()
	root.add_child(c)
	c.azar.seed = 4
	c.campo = Node3D.new()
	root.add_child(c.campo)
	c.cam = Camera3D.new()
	c.campo.add_child(c.cam)
	c.lugar("valle", "tarde", false)
	c.poner("C", 0, 0, 1.6, 180, "quieto", 4, 3)
	c.poner("C", 0, -.62, 1.75, 172, "quieto", 1, 2)
	c.poner("C", 0, .62, 1.75, 188, "quieto", 0, 2)
	var b: Node3D = c.bandera(0, .3, 1.5, 1.2, .55)
	b.get_meta("tela").visible = a.size() > 2  # en el menú, el paño lo hace flamear bandera.gdshader
	for r in 5:
		for i in 15:
			c.poner("I" if r % 2 else "F", 0, -3.9 + r * 1.7 + (i % 5) * .23, -1.0 - (i / 5) * .26, 180, "quieto", 0, 1 + r % 2)
	for r in 4:
		for i in 15:
			c.poner("I", 1, -3.2 + r * 1.8 + (i % 5) * .23, -5.4 - (i / 5) * .26, 0, "quieto", 0, 1)
	c.cam.fov = 44
	c.cam.look_at_from_position(Vector3(0, 1.35, 4.6), Vector3(0, .32, -4.0))
	for i in 40: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
