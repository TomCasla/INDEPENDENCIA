extends RefCounted
## Opciones del jugador, compartidas por el menú y la batalla.

const ARCHIVO := "user://opciones.cfg"
const Sonidos := preload("res://scripts/sonidos.gd")

static var valores := {musica = .5, efectos = .8, rapido = false, avisar = true, completa = true, detalle = true, escenas = true}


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


## Aplica volumen y pantalla. Lo propio de la batalla lo aplica la batalla.
static func aplicar(k: String, son: Sonidos, w: Window) -> void:
	match k:
		"musica": son.volumen("Musica", valores.musica)
		"efectos": son.volumen("Efectos", valores.efectos)
		"completa":
			var m := Window.MODE_FULLSCREEN if valores.completa else Window.MODE_WINDOWED
			if w.mode != m and not OS.has_feature("editor") and not "--windowed" in OS.get_cmdline_args():
				w.mode = m
