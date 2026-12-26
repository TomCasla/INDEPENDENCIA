extends RefCounted
## Opciones del jugador, compartidas por el menú y la batalla.

const ARCHIVO := "user://opciones.cfg"
const Sonidos := preload("res://scripts/sonidos.gd")

## La estética realista (paisaje_rico.gd, y lo de rico() en cuerpos.gd, naturaleza.gd y utileria.gd) va con el motor de Alta.
## Se decide al abrir el juego: si se cambia la calidad, vale desde el próximo arranque.
static var rico := RenderingServer.get_current_rendering_method() == "forward_plus"
static var valores := {musica = .5, efectos = .8, rapido = false, avisar = true, completa = true, detalle = true, escenas = true, seguir = true, calidad = true, cuadros = false}
## Godot lo lee antes de abrir la ventana (project.godot, project_settings_override): así Baja cambia de motor de dibujo.
const MOTOR := "user://calidad.cfg"


static func leer() -> void:
	var c := ConfigFile.new()
	if c.load(ARCHIVO) == OK:
		for k: String in valores:
			valores[k] = c.get_value("juego", k, valores[k])


static func cambiar(k: String, v: Variant) -> void:
	valores[k] = v
	var c := ConfigFile.new()
	for x: String in valores:
		c.set_value("juego", x, valores[x])
	c.save(ARCHIVO)
	if k == "calidad":
		_elegir_motor()


static func _elegir_motor() -> void:
	if valores.calidad:
		if FileAccess.file_exists(MOTOR):
			DirAccess.remove_absolute(MOTOR)
	else:
		var f := FileAccess.open(MOTOR, FileAccess.WRITE)
		f.store_string('[rendering]\n\nrenderer/rendering_method="gl_compatibility"\n')


## Alta solo rinde sus efectos si el motor nuevo está en marcha (hace falta reiniciar, o la placa no lo soporta).
static func alta() -> bool:
	return valores.calidad and RenderingServer.get_current_rendering_method() == "forward_plus"


## Contador de cuadros por segundo, arriba a la izquierda, para saber cómo anda en cada máquina.
class Cuadros extends CanvasLayer:
	var l := Label.new()

	func _init() -> void:
		name = "Cuadros"
		layer = 100
		l.position = Vector2(8, 4)
		l.add_theme_font_size_override("font_size", 20)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 5)
		add_child(l)

	func _process(_d: float) -> void:
		l.text = "%d cuadros por segundo" % Engine.get_frames_per_second()


## Aplica volumen y pantalla. Lo propio de la batalla lo aplica la batalla.
static func aplicar(k: String, son: Sonidos, w: Window) -> void:
	match k:
		"calidad":
			w.msaa_3d = Viewport.MSAA_4X if valores.calidad else Viewport.MSAA_2X
			w.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(4096 if valores.calidad else 2048, true)
		"cuadros":
			var hay := w.get_node_or_null("Cuadros")
			if valores.cuadros and not hay:
				w.add_child.call_deferred(Cuadros.new())
			elif not valores.cuadros and hay:
				hay.queue_free()
		"musica": son.volumen("Musica", valores.musica)
		"efectos": son.volumen("Efectos", valores.efectos)
		"completa":
			var m := Window.MODE_FULLSCREEN if valores.completa else Window.MODE_WINDOWED
			if w.mode != m and not OS.has_feature("editor") and not "--windowed" in OS.get_cmdline_args():
				w.mode = m
