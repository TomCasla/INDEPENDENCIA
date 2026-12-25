extends Node
## Música y efectos, cada uno con su volumen. Los créditos están en sonidos/CREDITOS.txt.

const EFECTOS := {
	"fusiles": [preload("res://sonidos/fusiles1.ogg"), preload("res://sonidos/fusiles2.ogg"), preload("res://sonidos/fusiles3.ogg")],
	"canon": [preload("res://sonidos/canon1.ogg"), preload("res://sonidos/canon2.ogg")],
	"choque": [preload("res://sonidos/choque1.ogg"), preload("res://sonidos/choque2.ogg"), preload("res://sonidos/choque3.ogg")],
	"clic": [preload("res://sonidos/clic.ogg")],
	"paso": [preload("res://sonidos/paso.ogg")],
}
const TEMAS := {
	"menu": [preload("res://sonidos/musica-royal-troops.ogg"), preload("res://sonidos/musica-fearless-sailors.ogg")],
	"batalla": [preload("res://sonidos/musica-combate.ogg")],
}

var lista := "menu"  # qué música suena; se elige antes de agregar el nodo
var _voces: Array[AudioStreamPlayer] = []
var _musica: AudioStreamPlayer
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


func tocar(cual: String) -> void:
	for v in _voces:
		if not v.playing:
			v.stream = EFECTOS[cual].pick_random()
			v.pitch_scale = randf_range(.94, 1.06)
			v.play()
			return
