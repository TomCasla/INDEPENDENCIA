extends Node
## Sonidos hechos por programa, provisorios hasta tener grabaciones.

const HZ := 22050
var _s := {}
var _voces: Array[AudioStreamPlayer] = []
var mudo := false


func _ready() -> void:
	_s["fusiles"] = _hacer(1.1, func(t: float) -> float:
		var v := 0.0
		for k in 7:
			var u := t - k * .035 - (k % 3) * .02
			if u > 0:
				v += randf_range(-1, 1) * exp(-u * 26) * .5
		return v, .45)
	_s["canon"] = _hacer(1.8, func(t: float) -> float:
		return randf_range(-1, 1) * exp(-t * 5) * .8 + sin(TAU * (48 - 12 * t) * t) * exp(-t * 3.5), .12)
	_s["choque"] = _hacer(.8, func(t: float) -> float:
		var v := randf_range(-1, 1) * exp(-t * 9) * .3
		for k in 4:
			var u := t - k * .13
			if u > 0:
				v += sin(TAU * (1700 + k * 410) * u) * exp(-u * 22) * .16
		return v, .6)
	for i in 5:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_voces.append(a)


## suave: cuánto pasa de cada muestra nueva (menos es más grave).
func _hacer(largo: float, f: Callable, suave: float) -> AudioStreamWAV:
	var n := int(largo * HZ)
	var d := PackedByteArray()
	d.resize(n * 2)
	var y := 0.0
	for i in n:
		y = lerpf(y, f.call(float(i) / HZ), suave)
		d.encode_s16(i * 2, int(clampf(y * 1.3, -1, 1) * 30000 * minf(1, (n - i) / 800.0)))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = d
	return w


func tocar(cual: String) -> void:
	if mudo:
		return
	for v in _voces:
		if not v.playing:
			v.stream = _s[cual]
			v.volume_db = -8
			v.pitch_scale = randf_range(.92, 1.08)
			v.play()
			return
