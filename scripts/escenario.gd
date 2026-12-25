extends Node3D
## El valle: suelo, lomas, árboles, rocas, luz y las marcas sobre las casillas.

const Reglas := preload("res://scripts/reglas.gd")
const Figuras := preload("res://scripts/figuras.gd")
const LADO := 90.0
const ALTURA_LOMA := 0.55

const SUELO := "
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec2 medio;
uniform vec3 pasto1;
uniform vec3 pasto2;
uniform vec3 tierra;
uniform float seco;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float a = texture(ruido, p.xz * 0.035).r;
	float b = texture(ruido, p.xz * 0.23).r;
	float c = texture(ruido, p.xz * 1.3).r;
	vec3 col = mix(pasto1, pasto2, a);
	col = mix(col, tierra, smoothstep(0.52, 0.72, b) * seco);
	col *= 0.72 + 0.56 * c;
	float cerro = smoothstep(1.2, 5.0, p.y + (a - 0.5) * 2.0);
	col = mix(col, mix(vec3(0.36, 0.17, 0.09), vec3(0.42, 0.29, 0.17), b) * (0.8 + 0.4 * c), cerro);
	vec2 g = p.xz + medio;
	vec2 dentro = step(vec2(-0.02), g) * step(g, medio * 2.0 + 0.02);
	vec2 f = abs(fract(g + 0.5) - 0.5);
	col = mix(col, vec3(0.42, 0.36, 0.13) * (0.75 + 0.5 * c), smoothstep(0.12, 0.5, p.y) * 0.6 * dentro.x * dentro.y);
	float linea = 1.0 - smoothstep(0.012, 0.03, min(f.x, f.y));
	col *= 1.0 - 0.42 * linea * dentro.x * dentro.y;
	ALBEDO = col;
	ROUGHNESS = 1.0;
}"
const MARCA := "
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec4 color : source_color;
uniform vec4 fondo : source_color;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float b = max(d.x, d.y);
	bool borde = b > 0.84;
	ALBEDO = borde ? color.rgb : fondo.rgb;
	ALPHA = b > 0.93 ? 0.0 : (borde ? color.a : fondo.a);
}"
## El agua sale de una máscara con un punto por casilla: rojo, agua; verde, vado. Así la orilla queda redondeada.
const AGUA := "
shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec2 lados;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec4 m = texture(mascara, p.xz / lados + 0.5);
	float borde = m.r + (texture(ruido, p.xz * 0.11).r - 0.5) * 0.45;
	if (borde < 0.44) discard;
	float hondo = smoothstep(0.5, 0.95, borde) * (1.0 - 0.75 * m.g);
	float o1 = texture(ruido, p.xz * 0.16 + vec2(TIME * 0.018, TIME * 0.006)).r;
	float o2 = texture(ruido, p.xz * 0.31 - vec2(TIME * 0.012, -TIME * 0.015)).r;
	vec3 col = mix(vec3(0.30, 0.27, 0.17), vec3(0.055, 0.15, 0.17), hondo);
	col += vec3(0.35, 0.38, 0.36) * smoothstep(0.58, 0.75, (o1 + o2) * 0.5 + 0.10 * m.g) * 0.28;
	ALBEDO = mix(vec3(0.27, 0.20, 0.11), col, smoothstep(0.46, 0.52, borde));
	ALPHA = smoothstep(0.44, 0.48, borde) * mix(0.9, 0.97, hondo);
	ROUGHNESS = 0.18;
	SPECULAR = 0.5;
}"
const ORILLA := 15  # casillas que el agua sigue afuera del tablero
const COLORES := {
	"mover": Color(0.75, 1.0, 0.7, 0.75), "elegida": Color(1.0, 0.9, 0.45, 1.0), "atacar": Color(1.0, 0.2, 0.12, 0.95),
	"amenaza": Color(1.0, 0.5, 0.2, 0.6), "ubicar": Color(0.55, 0.8, 1.0, 0.7),
	"tiro": Color(1.0, 0.62, 0.15, 0.7), "mover_tiro": Color(0.75, 1.0, 0.7, 0.9),
	"entrada": Color(1.0, 0.82, 0.25, 0.95), "romper": Color(1.0, 0.45, 0.1, 0.95),
}
## Las casillas adonde se puede mover y también disparar: borde verde y fondo naranja.
const FONDOS := {"tiro": Color(1.0, 0.6, 0.12, 0.34), "mover_tiro": Color(1.0, 0.6, 0.12, 0.34)}

## Cómo se ve cada terreno: colores del pasto y de la tierra, cuánta tierra asoma, altura de los
## cerros del fondo, cuánta vegetación hay alrededor y cuántas rocas (una cada tantas plantas).
const PAISAJES := {
	"valle": {pasto1 = Color(.115, .165, .035), pasto2 = Color(.235, .27, .075), tierra = Color(.33, .25, .12), seco = .55, cerros = 1.0, plantas = 260, rocas = 9},
	"lomas": {pasto1 = Color(.17, .19, .05), pasto2 = Color(.32, .30, .10), tierra = Color(.36, .27, .13), seco = .6, cerros = .75, plantas = 200, rocas = 9},
	"quebrada": {pasto1 = Color(.25, .165, .095), pasto2 = Color(.36, .245, .145), tierra = Color(.33, .17, .105), seco = .8, cerros = 1.35, plantas = 190, rocas = 3},
	"monte": {pasto1 = Color(.06, .115, .03), pasto2 = Color(.13, .20, .05), tierra = Color(.20, .15, .07), seco = .5, cerros = .55, plantas = 480, rocas = 30},
	"salina": {pasto1 = Color(.36, .34, .295), pasto2 = Color(.46, .445, .40), tierra = Color(.30, .25, .19), seco = .35, cerros = .8, plantas = 26, rocas = 2},
	"bañado": {pasto1 = Color(.09, .16, .04), pasto2 = Color(.19, .27, .07), tierra = Color(.17, .13, .07), seco = .7, cerros = .15, plantas = 210, rocas = 40},
	"llano": {pasto1 = Color(.30, .27, .09), pasto2 = Color(.46, .38, .15), tierra = Color(.40, .30, .15), seco = .4, cerros = .12, plantas = 60, rocas = 14},
}
## Dirección y color del sol, y colores del cielo (arriba, horizonte) y de la bruma.
const HORAS := {
	"valle": {sol = Vector3(-46, -38, 0), luz = Color("ffe7c2"), fuerza = 1.5, cielo = Color("5d8fc0"), horizonte = Color("e2d6bd"), bruma = Color("d9c9ab"), densidad = .006},
	"mañana": {sol = Vector3(-34, 48, 0), luz = Color("fff0dc"), fuerza = 1.35, cielo = Color("7fb0d8"), horizonte = Color("e6e6df"), bruma = Color("dfe3e0"), densidad = .007},
	"mediodía": {sol = Vector3(-66, -30, 0), luz = Color("fff8ea"), fuerza = 1.6, cielo = Color("4a86c4"), horizonte = Color("cfdde2"), bruma = Color("cfd6d2"), densidad = .004},
	"tarde": {sol = Vector3(-27, -58, 0), luz = Color("ffd8ab"), fuerza = 1.5, cielo = Color("6a78a8"), horizonte = Color("f0b98a"), bruma = Color("e3b088"), densidad = .009},
}

static var hora := "valle"
static var _lomas: Array[Vector2] = []
static var _de: Array = []  # de qué tablero son las lomas
static var _cauces: Array[Vector2] = []  # por dónde sale el río del tablero: el lado (-1 o 1) y la z
var _marcas := {}
var _edificios := {}  # casilla -> lo que hay dibujado en la ciudad
var _materiales := {}


## La mitad del tablero, en casillas. El centro del tablero es el origen.
static func medio() -> Vector2:
	return Vector2(Reglas.ANCHO, Reglas.ALTO) / 2


static func centro(c: Vector2i) -> Vector3:
	var p := Vector3(c.x + .5 - Reglas.ANCHO / 2.0, 0, c.y + .5 - Reglas.ALTO / 2.0)
	p.y = altura(p.x, p.z) + azotea(c)
	return p


## Lo que suma la casa que hay en esa casilla: la tropa se para en la azotea.
static func azotea(c: Vector2i) -> float:
	return Figuras.PISO_CASA if Reglas.adentro(c) and Reglas.es_casa(c) else 0.0


## Dónde pisa alguien parado en ese punto.
static func piso(x: float, z: float) -> float:
	return altura(x, z) + (azotea(casilla(Vector3(x, 0, z))) if Reglas.CASAS else 0.0)


static func casilla(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x + Reglas.ANCHO / 2.0), floori(p.z + Reglas.ALTO / 2.0))


static func altura(x: float, z: float) -> float:
	if not is_same(_de, Reglas.MAPA):
		_de = Reglas.MAPA
		_lomas.clear()
		_cauces.clear()
		for j in Reglas.ALTO:
			for i in [0, Reglas.ANCHO - 1]:
				if Reglas.MAPA[j][i] in ["W", "V"] and Reglas.TERRENO != "bañado":
					_cauces.append(Vector2(-1 if i == 0 else 1, j + .5 - medio().y))
		for j in Reglas.ALTO:
			for i in Reglas.ANCHO:
				if Reglas.MAPA[j][i] == "L":
					_lomas.append(Vector2(i + .5, j + .5) - medio())
	var m := 0.0
	for l in _lomas:
		var d := Vector2(maxf(0, absf(x - l.x) - .25), maxf(0, absf(z - l.y) - .25)).length()
		m = maxf(m, smoothstep(0, 1, 1 - d / .85))
	var fuera := Vector2(maxf(0, absf(x) - Reglas.ANCHO / 2.0 - 1), maxf(0, absf(z) - Reglas.ALTO / 2.0 - 1)).length()
	var h := m * ALTURA_LOMA
	if fuera > 0:
		h += smoothstep(0, 8, fuera) * .35 * (1 + sin(x * .7) * cos(z * .6))
		# Quebradas a los costados y al fondo; hacia la cámara queda bajo
		var lejos := smoothstep(6, 26, Vector2(maxf(0, absf(x) - Reglas.ANCHO / 2.0 - 3), maxf(0, -z - Reglas.ALTO / 2.0 - 3.5)).length())
		h += lejos * PAISAJES[Reglas.TERRENO].cerros * (6.5 + 2.2 * sin(x * .31 + 1) + 1.8 * cos(z * .37) + .8 * sin(x * .9 + z * .7))
		if h > 0 and _cauces:
			h *= smoothstep(1.0, 7.0, _al_rio(x, z))
	return h


## Distancia al río afuera del tablero, por donde sigue derecho hacia los costados.
static func _al_rio(x: float, z: float) -> float:
	var m := 99.0
	for c in _cauces:
		m = minf(m, Vector2(maxf(0, medio().x - x * c.x), z - c.y).length())
	return m


## Si ahí hay agua, para no plantar nada.
static func _mojado(x: float, z: float) -> bool:
	var c := casilla(Vector3(x, 0, z))
	if Reglas.adentro(c):
		return Reglas.terreno(c) in ["W", "V", "U"]
	return _cauces and _al_rio(x, z) < 1.0


func _ready() -> void:
	_luz()
	_suelo()
	_vegetacion()
	if Reglas.MAPA.any(func(f: String): return "W" in f):
		_agua()
	_casillas()
	if Reglas.DEFIENDE >= 0:
		_ciudad()
	else:
		_construcciones()


func _luz() -> void:
	var u: Dictionary = HORAS[hora]
	var s := DirectionalLight3D.new()
	s.rotation_degrees = u.sol
	s.light_color = u.luz
	s.light_energy = u.fuerza
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.directional_shadow_max_distance = 45
	s.shadow_blur = 1.2
	add_child(s)
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = u.cielo
	cielo.sky_horizon_color = u.horizonte
	cielo.ground_horizon_color = Color("d8c7a6")
	cielo.ground_bottom_color = Color("6e6a4a")
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 3.0
	e.fog_enabled = true
	e.fog_light_color = u.bruma
	e.fog_density = u.densidad
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.1
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


## Malla cuadriculada que sigue la altura del terreno.
static func _tela(x0: float, z0: float, lado: float, n: int, alza: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var x := x0 + lado * i / n
			var z := z0 + lado * j / n
			st.set_uv(Vector2(i, j) / n)
			st.add_vertex(Vector3(x, altura(x, z) + alza, z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


func _suelo() -> void:
	var r := NoiseTexture2D.new()
	r.seamless = true
	r.generate_mipmaps = true
	r.noise = FastNoiseLite.new()
	r.noise.frequency = 0.02
	var sh := Shader.new()
	sh.code = SUELO
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ruido", r)
	m.set_shader_parameter("medio", medio())
	for k in ["pasto1", "pasto2", "tierra"]:
		var c: Color = PAISAJES[Reglas.TERRENO][k]
		m.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("seco", PAISAJES[Reglas.TERRENO].seco)
	var s := MeshInstance3D.new()
	s.mesh = _tela(-LADO / 2, -LADO / 2, LADO, 240, 0)
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)


func _poner(malla: Mesh, lugares: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	add_child(n)
	return n


func _vegetacion() -> void:
	var r := RandomNumberGenerator.new()
	var paisaje: Dictionary = PAISAJES[Reglas.TERRENO]
	var valle := Reglas.TERRENO == "valle"
	r.seed = 1816 if valle else hash(Reglas.MAPA)
	# De 0 a 2 son árboles y de 3 a 5, cardones
	var arboles: Array = []
	for i in 6:
		arboles.append([] as Array[Transform3D])
	var planta := func(en_bosque: bool) -> int:
		var cardon: bool = Reglas.TERRENO == "quebrada" and r.randf() < (.45 if en_bosque else .8)
		return r.randi() % 3 + (3 if cardon else 0)
	var rocas: Array[Transform3D] = []
	var poner := func(l: Array, x: float, z: float, e: float):
		l.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * e), Vector3(x, altura(x, z) - .02, z)))
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := centro(Vector2i(x, y))
			if Reglas.MAPA[y][x] == "B":
				# Contra los bordes, para que la tropa entre en el medio
				for p: Vector2 in [Vector2(-.4, -.4), Vector2(.02, -.43), Vector2(.4, -.38), Vector2(-.42, .02), Vector2(.42, .05), Vector2(-.4, .4), Vector2(.41, .41)]:
					poner.call(arboles[planta.call(true)], c.x + p.x + r.randf_range(-.04, .04), c.z + p.y + r.randf_range(-.04, .04), r.randf_range(.72, .95))
			elif Reglas.MAPA[y][x] == "R":
				poner.call(rocas, c.x, c.z, 1.0)
				poner.call(rocas, c.x + .24, c.z + .2, .55)
	var n := 0
	while n < paisaje.plantas:
		var x := r.randf_range(-24, 24)
		var z := r.randf_range(-26, 12)
		if absf(x) < medio().x + 1.2 and absf(z) < medio().y + 1.1 or z > medio().y + 1.1 and absf(x) < medio().x + 3:
			continue
		n += 1
		if Reglas.DEFIENDE >= 0 and absf(x) < medio().x + 4.5 and casilla(Vector3(x, 0, z)).y in (range(-5, 5) if Reglas.DEFIENDE == 1 else range(Reglas.ALTO - 5, Reglas.ALTO + 1)):
			continue  # ahí hay casas
		if _mojado(x, z):
			continue
		if n % int(paisaje.rocas) == 0:
			poner.call(rocas, x, z, r.randf_range(.4, 1.2))
		elif altura(x, z) < 4.5:
			poner.call(arboles[planta.call(false)], x, z, r.randf_range(.9, 1.5))
	for v in 6:
		if arboles[v]:
			_poner(Figuras.arbol(v) if v < 3 else Figuras.cardon(v - 3), arboles[v])
	# Un rancho al costado, en los terrenos donde vive gente
	if Reglas.DEFIENDE < 0 and Reglas.TERRENO in ["llano", "lomas"] and r.randf() < .7:
		var casa := MeshInstance3D.new()
		casa.mesh = Figuras.rancho()
		var x := (medio().x + r.randf_range(2.2, 3.2)) * (-1 if r.randf() < .5 else 1)
		var z := r.randf_range(-4.5, -1.5)
		casa.visible = _cauces.is_empty()
		casa.position = Vector3(x, altura(x, z) - .05, z)
		casa.rotation.y = r.randf_range(-.6, .6)
		add_child(casa)
	_poner(Figuras.roca(0), rocas)
	# Pasto
	var p := Figuras.Pieza.new()
	for i in 5:
		var a := i * 1.3
		p.palo(Vector3(cos(a), 0, sin(a)) * .02, Vector3(cos(a) * .05, .09 + .02 * (i % 3), sin(a) * .05), .008, .001, Color("8a9148") if Reglas.TERRENO in ["valle", "monte", "bañado"] else Color("b59a55"), 3)
	var matas: Array[Transform3D] = []
	for i in 60 if Reglas.TERRENO == "salina" else 900:
		var x := r.randf_range(-13, 13)
		var z := r.randf_range(-13, 9)
		if not _mojado(x, z):
			poner.call(matas, x, z, r.randf_range(.6, 1.3))
	var malla := p.malla()
	malla.surface_set_material(0, Figuras.material())
	_poner(malla, matas).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Ríos, casas y pircas en campo abierto ---

func _agua() -> void:
	var lados := Vector2i(Reglas.ANCHO, Reglas.ALTO) + Vector2i.ONE * ORILLA * 2
	var img := Image.create(lados.x, lados.y, false, Image.FORMAT_RGB8)
	for y in lados.y:
		for x in lados.x:
			var c := Vector2i(x, y) - Vector2i.ONE * ORILLA
			if c.y < 0 or c.y >= Reglas.ALTO or (not Reglas.adentro(c) and _cauces.is_empty()):
				continue
			# Afuera sigue lo que haya en el borde
			var t := Reglas.terreno(Vector2i(clampi(c.x, 0, Reglas.ANCHO - 1), c.y))
			if t in ["W", "V", "U"]:
				img.set_pixel(x, y, Color(1, 1 if t == "V" else 0, 0))
	var r := NoiseTexture2D.new()
	r.seamless = true
	r.generate_mipmaps = true
	r.noise = FastNoiseLite.new()
	r.noise.frequency = 0.02
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = AGUA
	m.set_shader_parameter("mascara", ImageTexture.create_from_image(img))
	m.set_shader_parameter("ruido", r)
	m.set_shader_parameter("lados", Vector2(lados))
	var n := MeshInstance3D.new()
	n.mesh = _tela(-21, -21, 42, 112, .012)  # los mismos puntos que el suelo, para que no se crucen
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _construcciones() -> void:
	var pircas: Array[Transform3D] = []
	var tablones: Array[Transform3D] = []
	var barandas: Array[Transform3D] = []
	var juncos: Array[Transform3D] = []
	var piedras: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = hash(Reglas.MAPA)
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			var p := centro(c)
			match Reglas.terreno(c):
				"H":
					edificar(c)
				"P":
					# Una pared en cada borde que no da a otra pirca
					for i in 4:
						var q: Vector2i = c + Reglas.DIR[i]
						if not Reglas.adentro(q) or Reglas.terreno(q) != "P":
							var d := Vector3(Reglas.DIR[i].x, 0, Reglas.DIR[i].y)
							pircas.append(Transform3D(Basis(Vector3.UP, 0.0 if i % 2 == 0 else PI / 2), p + d * .47))
				"U":
					tablones.append(Transform3D(Basis.IDENTITY, p))
					for s in [-1, 1]:
						if Reglas.terreno(c + Vector2i(s, 0)) != "U":
							barandas.append(Transform3D(Basis.IDENTITY, p + Vector3(s * .47, 0, 0)))
				"V":
					for i in 7:
						var e := r.randf_range(.12, .26)
						piedras.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * .5, e)), p + Vector3(r.randf_range(-.45, .45), 0, r.randf_range(-.45, .45))))
				"W":
					for d: Vector2i in Reglas.DIR:
						if Reglas.adentro(c + d) and Reglas.terreno(c + d) != "W" and Reglas.terreno(c + d) != "U":
							for i in 3:
								var l := r.randf_range(-.4, .4)
								juncos.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.7, 1.2)), p + Vector3(d.x * .43 + d.y * l, 0, d.y * .43 + d.x * l)))
	for x: Array in [[pircas, Figuras.pirca], [tablones, Figuras.puente], [barandas, Figuras.baranda], [juncos, Figuras.junco], [piedras, Figuras.roca.bind(0)]]:
		if x[0]:
			_poner(x[1].call(), x[0])


# --- La ciudad ---

func _ciudad() -> void:
	# Calles de tierra apisonada
	var tierra := StandardMaterial3D.new()
	tierra.albedo_color = Color(.44, .33, .2, .78)
	tierra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tierra.roughness = 1
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var c := Vector2i(x, y)
			if Reglas.en_ciudad(c):
				var n := MeshInstance3D.new()
				n.mesh = _tela(x - medio().x, y - medio().y, 1.0, 4, .012)
				n.material_override = tierra
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(n)
			edificar(c)
	# El resto del pueblo: detrás cuando la ciudad está al fondo, y a los costados
	var r := RandomNumberGenerator.new()
	r.seed = hash(Reglas.MAPA)
	var filas := range(-4, 5) if Reglas.DEFIENDE == 1 else range(Reglas.ALTO - 5, Reglas.ALTO)
	for y: int in filas:
		for x in range(-4, Reglas.ANCHO + 4):
			if (x >= -1 and x <= Reglas.ANCHO and y >= -1) or r.randf() < .62:
				continue
			var p := centro(Vector2i(x, y))
			if p.y > 1.2:
				continue
			var n := MeshInstance3D.new()
			n.mesh = Figuras.casa(r.randi() % 4)
			n.position = p + Vector3(0, -.06, 0)
			n.scale = Vector3(1, r.randf_range(.9, 1.35), 1)
			add_child(n)


## Dibuja lo que hay ahora en la casilla: casa, campanario, barricada, entrada o escombros.
func edificar(c: Vector2i) -> void:
	if _edificios.has(c):
		_edificios[c].queue_free()
		_edificios.erase(c)
	var v := absi(hash(c)) % 4
	var malla: ArrayMesh
	match Reglas.terreno(c):
		"H": malla = Figuras.casa(v)
		"T": malla = Figuras.campanario(-1)
		"X": malla = Figuras.barricada(v)
		"S": malla = Figuras.escombros(v)
		"E": malla = Figuras.entrada(Reglas.DEFIENDE)
	if malla:
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = malla
		n.add_child(m)
		n.position = centro(c) - Vector3(0, azotea(c), 0)
		if Reglas.terreno(c) == "E":
			var brillo := MeshInstance3D.new()
			brillo.mesh = _tela(c.x - medio().x, c.y - medio().y, 1.0, 4, .018)
			brillo.position = -n.position
			brillo.material_override = _materiales["entrada"]
			brillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(brillo)
		elif Reglas.terreno(c) == "X":
			m.scale = Vector3(1.05, 1.35, 1.35)
			m.rotation.y = PI if Reglas.DEFIENDE == 0 else 0.0
		add_child(n)
		_edificios[c] = n
	if _marcas.has(c):
		_marcas[c].position.y = azotea(c) + (.012 if Reglas.en_ciudad(c) else 0.0)


func _casillas() -> void:
	var sh := Shader.new()
	sh.code = MARCA
	for k: String in COLORES:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("color", COLORES[k])
		m.set_shader_parameter("fondo", FONDOS.get(k, Color(COLORES[k], COLORES[k].a * 0.3)))
		_materiales[k] = m
	for y in Reglas.ALTO:
		for x in Reglas.ANCHO:
			var n := MeshInstance3D.new()
			n.mesh = _tela(x - medio().x, y - medio().y, 1.0, 8, .025)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visible = false
			if Reglas.MAPA[y][x] in ["U", "V"]:
				n.position.y = .015
			add_child(n)
			_marcas[Vector2i(x, y)] = n


func limpiar_marcas() -> void:
	for n: MeshInstance3D in _marcas.values():
		n.visible = false


func marcar(c: Vector2i, clase: String) -> void:
	_marcas[c].material_override = _materiales[clase]
	_marcas[c].visible = true
