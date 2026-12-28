extends Node
## Música y efectos, cada uno con su volumen. Los créditos están en sonidos/CREDITOS.txt.

const EFECTOS := {
	"fusiles": [preload("res://sonidos/fusiles1.ogg"), preload("res://sonidos/fusiles2.ogg"), preload("res://sonidos/fusiles3.ogg")],
	"canon": [preload("res://sonidos/canon1.ogg"), preload("res://sonidos/canon2.ogg")],
	"choque": [preload("res://sonidos/choque1.ogg"), preload("res://sonidos/choque2.ogg"), preload("res://sonidos/choque3.ogg")],
	"clic": [preload("res://sonidos/clic.ogg")],
	"paso": [preload("res://sonidos/paso.ogg")],
	"victoria": [preload("res://sonidos/victoria.ogg")],
	"derrota": [preload("res://sonidos/derrota.ogg")],
	"alarma": [preload("res://sonidos/alarma.ogg")],
	"hacha": [preload("res://sonidos/hacha.ogg")],
	"derrumbe": [preload("res://sonidos/derrumbe.ogg")],
	"barricada": [preload("res://sonidos/barricada.ogg")],
	# Los de las cinemáticas, que se repiten sin corte
	"tambores": [preload("res://sonidos/tambores.ogg")],
	"multitud": [preload("res://sonidos/multitud.ogg")],
	"campanas": [preload("res://sonidos/campanas.ogg")],
	"fuego": [preload("res://sonidos/fuego.ogg")],
	"galope": [preload("res://sonidos/galope.ogg")],
	"campo": [preload("res://sonidos/campo.ogg")],
	"marcha": [preload("res://sonidos/marcha.ogg")],
	"pluma": [preload("res://sonidos/pluma.ogg")],
	"lluvia": [preload("res://sonidos/lluvia.ogg")],
	"viento": [preload("res://sonidos/viento.ogg")],
}
const TEMAS := {
	"menu": [preload("res://sonidos/musica-royal-troops.ogg"), preload("res://sonidos/musica-fearless-sailors.ogg")],
	"batalla": [preload("res://sonidos/musica-combate.ogg")],
}

var lista := "menu"  # qué música suena; se elige antes de agregar el nodo
var _voces: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
var _ambiente: AudioStreamPlayer
var _baja: Tween  # uno solo a la vez: si no, el que sube la música le gana al que la calla
static var _tema := {}
static var _desde := {}  # dónde quedó cada lista, para seguir desde ahí al volver


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nombre in ["Musica", "Efectos"]:
		if AudioServer.get_bus_index(nombre) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nombre)
	for i in 8:
		var a := AudioStreamPlayer.new()
		a.bus = "Efectos"
		add_child(a)
		_voces.append(a)
	_musica = AudioStreamPlayer.new()
	_musica.bus = "Musica"
	add_child(_musica)
	_musica.finished.connect(_siguiente)
	_musica.stream = TEMAS[lista][_tema.get(lista, 0)]
	_musica.play(_desde.get(lista, 0.0) if lista == "menu" else 0.0)


func _exit_tree() -> void:
	_desde[lista] = _musica.get_playback_position()


func _siguiente() -> void:
	_tema[lista] = (_tema.get(lista, 0) + 1) % TEMAS[lista].size()
	_musica.stream = TEMAS[lista][_tema[lista]]
	_musica.play()


## De 0 a 1.
func volumen(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, .0001)))
	AudioServer.set_bus_mute(i, v <= .001)


## Lo que se oye de fondo según el clima: la lluvia, o el viento de la nevada. Con sol, nada.
func ambiente(clima: String) -> void:
	var cual: String = {"lluvia": "lluvia", "nieve": "viento"}.get(clima, "")
	if _ambiente:
		_ambiente.queue_free()
		_ambiente = null
	if cual == "":
		return
	_ambiente = AudioStreamPlayer.new()
	_ambiente.bus = "Efectos"
	_ambiente.stream = EFECTOS[cual][0].duplicate()
	_ambiente.stream.loop = true
	_ambiente.volume_db = -40
	add_child(_ambiente)
	_ambiente.play()
	_ambiente.create_tween().tween_property(_ambiente, "volume_db", 0.0, 2.0)


## Baja la música mientras dura una cinemática.
func callar(si: bool, db := -60.0) -> void:
	if is_inside_tree():
		_mover_musica().tween_property(_musica, "volume_db", db if si else 0.0, .8)


func _mover_musica() -> Tween:
	if _baja:
		_baja.kill()
	_baja = create_tween()
	return _baja


## Un toque entero, con la música más baja mientras suena.
func tocar_uno(cual: String) -> void:
	var libre := _voces.any(func(v: AudioStreamPlayer): return not v.playing)
	if not libre:
		_voces[0].stop()
	tocar(cual, 0.0)
	var t := _mover_musica()
	t.tween_property(_musica, "volume_db", -16.0, .3)
	t.tween_interval(EFECTOS[cual][0].get_length() - .5)
	t.tween_property(_musica, "volume_db", 0.0, 1.5)


func tocar(cual: String, varia := .06) -> void:
	for v in _voces:
		if not v.playing:
			v.stream = EFECTOS[cual].pick_random()
			v.pitch_scale = randf_range(1 - varia, 1 + varia)
			v.play()
			return


## Un sonido de los que se repiten, por un rato: entra y se va de a poco.
func tocar_rato(cual: String, dura: float, db := 0.0) -> void:
	var a := AudioStreamPlayer.new()
	a.bus = "Efectos"
	a.stream = EFECTOS[cual][0].duplicate()
	a.stream.loop = true
	a.volume_db = db - 30
	add_child(a)
	a.play(randf() * a.stream.get_length() if cual in ["marcha", "galope"] else 0.0)
	var entra := minf(.2, dura / 3)
	var sale := minf(1.2, dura / 3)
	var t := a.create_tween()
	t.tween_property(a, "volume_db", db, entra)
	t.tween_interval(dura - entra - sale)
	t.tween_property(a, "volume_db", db - 40, sale)
	t.tween_callback(a.queue_free)
