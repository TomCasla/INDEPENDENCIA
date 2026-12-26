extends SceneTree
## Saca las fotos de los campos que se ven en Batalla personalizada. Correrla al cambiar un campo o el paisaje.
## godot --path . --resolution 1280x720 --script res://herramientas/sacar_campos.gd [-- parte del nombre]
const P := preload("res://scripts/personalizada.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Escenario := preload("res://scripts/escenario.gd")


func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://imagenes/campos")
	Escenario.hora = "mañana"
	root.msaa_3d = Viewport.MSAA_DISABLED  # la foto se achica a la mitad: no hace falta
	RenderingServer.render_loop_enabled = false
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	var hechas := {}
	for m: Array in P.MEDIDAS:
		for t: Array in P.TERRENOS:
			for ataca in [true, false]:
				for x: Dictionary in P.lugares({medida = m[0], terreno = t[0], ataca = ataca, barricadas = 2}):
					var clave := P.clave(x.campo)
					if hechas.has(clave) or (args and not args[0] in clave):
						continue
					hechas[clave] = true
					x.campo.espejo = false
					Reglas.usar_campo(x.campo)
					var e := Escenario.new()
					root.add_child(e)
					var lejos: float = {8: 10.5, 10: 12.6, 12: 14.8, 14: 17.0}[Reglas.ANCHO]
					cam.position = Vector3(0, sin(.95), cos(.95)) * lejos + Vector3(0, 0, .3)
					cam.look_at(Vector3(0, 0, .3))
					RenderingServer.render_loop_enabled = false  # sin dibujar mientras tanto: en una máquina sin placa tarda muchísimo
					for i in 6: await process_frame  # el ruido del suelo se arma en otro hilo
					await create_timer(.3).timeout
					RenderingServer.render_loop_enabled = true
					for i in 3: await process_frame
					await RenderingServer.frame_post_draw
					var foto := root.get_texture().get_image()
					foto.resize(640, 360, Image.INTERPOLATE_LANCZOS)
					foto.save_webp("res://imagenes/campos/%s.webp" % clave, true, .8)
					e.free()
	print("Fotos: ", hechas.size())
	quit()
