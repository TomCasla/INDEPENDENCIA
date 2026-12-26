extends RefCounted
## Los soldados y los caballos: una malla por uniforme, que la placa de video mueve según la textura de poses.
## vestir() prepara un nodo y posar() lo pone en un momento de una animación.

const Opciones := preload("res://scripts/opciones.gd")
const Poses := preload("res://scripts/poses.gd")

const PIEL := Color("c99b7e")
const BLANCO := Color("e6decb")
const NEGRO := Color("242023")
const CUERO := Color("4a2f1d")
const MADERA := Color("6d4426")
const ORO := Color("cda04a")
const ACERO := Color("a9adb3")
const PELO_COMUN := Color("33241a")
const CASACA := [Color("34487c"), Color("9c2f29"), Color("8f836a")]
const VIVO := {"F0": Color("e2be46"), "I0": Color("bf3a2c"), "F1": Color("e8d79c"), "I1": Color("e4dcc8"), "F2": Color("8c5a34"), "I2": Color("7a2f22")}
## El poncho de los milicianos, según el bando y el arma.
const PONCHO := {"F0": Color("6f9cc4"), "I0": Color("34588c"), "F1": Color("b0633f"), "I1": Color("8e2f27")}
const PELAJES := [Color("78431f"), Color("55331d"), Color("3a281c"), Color("8c5a36"), Color("a39a90")]

## Alfa del color del vértice: qué es, para que cada hombre salga un poco distinto.
const FIJO := 1.0
const DE_PIEL := .75
const DE_TELA := .5
const DE_PELO_COMUN := .25

const HUESOS_GPU := "
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D poses : filter_nearest, repeat_disable;
// Fila de una pose, fila de la otra, cuánto de la segunda y un número propio de cada hombre
instance uniform vec4 cuadro = vec4(0.0);
// Cuánto se corre (x, y, z) sin mover el nodo, y qué tan apagado está
instance uniform vec4 corrido = vec4(0.0);
// La pendiente del suelo: cuánto sube hacia x y hacia z, y si se acomoda todo el cuerpo (el caballo) o solo los pies
instance uniform vec4 ladera = vec4(0.0);
varying vec4 col;
varying float brillo;
varying vec3 tela;
varying float es_tela;
//RICO_USA
mat4 hueso(int fila, int h) {
	vec4 a = texelFetch(poses, ivec2(h * 3, fila), 0);
	vec4 b = texelFetch(poses, ivec2(h * 3 + 1, fila), 0);
	vec4 c = texelFetch(poses, ivec2(h * 3 + 2, fila), 0);
	return mat4(vec4(a.x, b.x, c.x, 0.0), vec4(a.y, b.y, c.y, 0.0), vec4(a.z, b.z, c.z, 0.0), vec4(a.w, b.w, c.w, 1.0));
}
mat4 mover(int h) {
	mat4 a = hueso(int(cuadro.x), h);
	mat4 b = hueso(int(cuadro.y), h);
	mat4 m = a * (1.0 - cuadro.z) + b * cuadro.z;
	if (h >= 13 && h <= 15) {
		// El arma y el gorro son rígidos: al pasar de una pose a otra giran alrededor de la mano, sin achicarse
		vec3 pivote = vec3(0.0, h == 14 ? 1.0 : 0.25, 0.0);
		vec3 en = (m * vec4(pivote, 1.0)).xyz;
		float largo = mix(length(a[1].xyz), length(b[1].xyz), cuadro.z);
		vec3 y = normalize(m[1].xyz + vec3(1e-5, 0.0, 0.0));
		vec3 x = normalize(m[0].xyz - y * dot(m[0].xyz, y) + vec3(0.0, 0.0, 1e-5));
		mat3 g = mat3(x, y, cross(x, y)) * largo;
		m = mat4(vec4(g[0], 0.0), vec4(g[1], 0.0), vec4(g[2], 0.0), vec4(en - g * pivote, 1.0));
	}
	return m;
}
void vertex() {
	mat4 m = mover(int(CUSTOM0.x + 0.5));
	if (CUSTOM0.z > 0.001) m = m * (1.0 - CUSTOM0.z) + mover(int(CUSTOM0.y + 0.5)) * CUSTOM0.z;
	tela = VERTEX;  // la trama y las manchas van fijas sobre el cuerpo en reposo
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += dot(VERTEX.xz, ladera.xy) * max(ladera.z, 1.0 - smoothstep(0.1, 0.5, VERTEX.y));
	VERTEX += corrido.xyz;
	vec3 NR = NORMAL;
	NORMAL = normalize(mat3(m) * NORMAL + vec3(0.0, 1e-5, 0.0));
	float s = cuadro.w;
	col = COLOR;
	float k = COLOR.a;
	es_tela = k > 0.4 && k < 0.6 ? 1.0 : 0.0;
	if (k > 0.65 && k < 0.85) col.rgb *= mix(vec3(0.74, 0.66, 0.6), vec3(1.12, 1.1, 1.08), fract(s * 7.31));
	else if (k > 0.4 && k < 0.6) col.rgb *= 0.84 + 0.26 * fract(s * 3.77);
	else if (k < 0.35) col.rgb = mix(col.rgb, col.rgb * vec3(2.6, 1.9, 1.3), step(0.6, fract(s * 5.13)));
	brillo = CUSTOM0.w;
	//RICO_PASA
	col.rgb *= 1.0 - 0.3 * corrido.w;
}
float azar3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
void fragment() {
	float grano = azar3(floor(tela * 420.0));
	float manchon = sin(tela.x * 61.0 + tela.y * 47.0) * sin(tela.z * 71.0 - tela.y * 29.0);
	float detalle = 1.0 - clamp(fwidth(tela.y) * 300.0, 0.0, 1.0);  // de lejos no se ve la trama
	ALBEDO = col.rgb * (1.0 + es_tela * ((grano - 0.5) * 0.3 * detalle + manchon * 0.07));
	ROUGHNESS = mix(0.92, 0.38, brillo);
	METALLIC = 0.0;
	SPECULAR = mix(0.15, 0.7, brillo);
	//RICO_LUZ
}"

## La tela, el cuero y el pelo de la estética realista (ver paisaje_rico.gd): arrugas, desgaste, polvo en los pies.
const RICO_USA := "
uniform sampler2D lana : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 polvo : source_color = vec3(0.50, 0.41, 0.29);
varying vec3 nr;
varying float quien;
varying float clase;
varying float arma;
float az(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(az(i), az(i + vec3(1, 0, 0)), f.x), mix(az(i + vec3(0, 1, 0)), az(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(az(i + vec3(0, 0, 1)), az(i + vec3(1, 0, 1)), f.x), mix(az(i + vec3(0, 1, 1)), az(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
"
const RICO_PASA := "
	nr = NR;
	quien = s;
	clase = COLOR.a;
	arma = CUSTOM0.x > 12.5 && CUSTOM0.x < 15.5 && abs(CUSTOM0.x - 14.0) > 0.5 ? 1.0 : 0.0;
"
const RICO_LUZ := "
	{
		vec3 q = tela + vec3(quien * 7.0, 0.0, quien * 3.0);
		float mancha = vn(q * 7.0);
		float chica = vn(q * 31.0);
		float cerca = 1.0 - clamp(fwidth(tela.y) * 90.0, 0.0, 1.0);
		float pelaje = step(0.86, clase) * step(clase, 0.95);
		float alto = 0.0;
		vec3 c = col.rgb;
		if (es_tela > 0.5) {
			// Paño gastado: descolorido donde le da el sol y más oscuro en los pliegues
			float pliegue = vn(q * vec3(19.0, 10.0, 19.0) + vec3(0.0, chica * 0.8, 0.0));
			alto = (pliegue * 0.75 + chica * 0.25) * 0.013;
			c *= 0.66 + 0.40 * mancha + 0.24 * pliegue;
			float gris = dot(c, vec3(0.3, 0.5, 0.2));
			c = mix(c, vec3(gris) * vec3(1.12, 1.03, 0.9), 0.10 + 0.22 * mancha * step(0.35, fract(quien * 9.7)));
			c *= 0.9 + 0.2 * clamp(nr.y + 0.4, 0.0, 1.0);
			ROUGHNESS = 0.95;
			SPECULAR = 0.12;
			RIM = 0.22;
			RIM_TINT = 0.8;
		} else if (pelaje > 0.5) {
			// Pelo corto y lustroso, con las patas y la panza más oscuras
			float pelo = vn(q * vec3(90.0, 260.0, 45.0));
			c *= (0.74 + 0.36 * mancha) * (0.86 + 0.22 * pelo * cerca) * (0.72 + 0.34 * smoothstep(-0.7, 0.5, nr.y));
			alto = vn(q * 13.0) * 0.006;
			ROUGHNESS = 0.56 + 0.2 * chica;
			SPECULAR = 0.32;
		} else {
			// Cuero, metal y madera: rayas y mugre
			c *= 0.72 + 0.32 * mancha + 0.18 * chica;
			ROUGHNESS = mix(0.78, 0.30, brillo) + 0.16 * (chica - 0.4);
			METALLIC = smoothstep(0.7, 0.9, brillo) * 0.8;
			SPECULAR = mix(0.25, 0.5, brillo);
			alto = chica * 0.0012;
		}
		// El polvo sube desde los pies
		float tierra = smoothstep(0.34, 0.0, tela.y + (mancha - 0.5) * 0.25) * 0.34 + 0.07 * mancha + 0.10 * max(nr.y, 0.0);
		tierra *= 1.0 - 0.85 * arma;
		c = mix(c, polvo * (0.55 + 0.4 * chica), clamp(tierra, 0.0, 0.7));
		ALBEDO = c;
		// Relieve de los pliegues, a partir de su altura
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 g = sign(det) * (dFdx(alto) * r1 + dFdy(alto) * r2) * cerca;
		NORMAL = normalize(abs(det) * NORMAL - g);
		if (es_tela > 0.5) {
			vec3 w = pow(abs(nr), vec3(4.0));
			w /= w.x + w.y + w.z + 0.001;
			vec2 t = (texture(lana, tela.zy * 9.0).rg * w.x + texture(lana, tela.xz * 9.0).rg * w.y + texture(lana, tela.xy * 9.0).rg * w.z) * 2.0 - 1.0;
			NORMAL = normalize(NORMAL + vec3(t, 0.0) * 0.45 * cerca);
		}
	}
"
## Los colores de época, más apagados. DE_PELAJE: el caballo, para darle brillo de pelo.
const CASACA_RICA := [Color("283c67"), Color("7e2621"), Color("776c57")]
const VIVO_RICO := {"F0": Color("b8953c"), "I0": Color("8a3026"), "F1": Color("bba975"), "I1": Color("b5ab92"), "F2": Color("70492b"), "I2": Color("5f281d")}
const DE_PELAJE := .9

static var _mallas := {}
static var _material: ShaderMaterial
static var _filas := {}  # grupo/pose -> [primera fila, cuadros, si da la vuelta]
static var _azar := 0
static var _astas := {}  # fila -> cómo queda el asta del abanderado


class Cuerpo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var h := PackedFloat32Array()
	var idx := PackedInt32Array()
	var filo := 0.0  # brillo de lo que se está agregando
	var fino := true  # el de lejos lleva menos lados y se saltea lo chico
	var primer_plano := false  # los generales: cara y manos con todo el detalle, que se los ve de cerca

	## Tubo de secciones: cada anillo es [centro, radio en x, radio en z, color, hueso, otro hueso, cuánto del otro, qué es].
	## Con eje, los anillos se inclinan para seguir la línea de los centros. forma: 2 es una elipse, más es más cuadrado.
	func tubo(anillos: Array, lados := 10, eje := true, tapas := true, forma := 2.0, girado := 0.0) -> void:
		if not fino:
			lados = maxi(4, roundi(lados * .55))
		var primero := v.size()
		var m := anillos.size()
		for i in m:
			var a: Array = anillos[i]
			var d := Vector3.UP
			if eje:
				d = ((anillos[mini(i + 1, m - 1)][0] as Vector3) - (anillos[maxi(i - 1, 0)][0] as Vector3)).normalized()
			var z := Vector3(0, 0, 1) - d * d.z
			z = z.normalized() if z.length() > .05 else Vector3.UP
			var x := d.cross(z)
			var baja := 1.0 if (anillos[-1][0] - anillos[0][0]).dot(Vector3.UP) >= -.001 or eje else -1.0
			for k in lados:
				var g := TAU * k / lados + girado
				var s := sin(g)
				var co := cos(g)
				var f := pow(pow(absf(s), forma) + pow(absf(co), forma), -1 / forma)
				_punto(a[0] + (x * s * a[1] + z * co * a[2]) * f, a)
			if i > 0:
				for k in lados:
					var q := primero + i * lados + k
					var w := primero + i * lados + (k + 1) % lados
					if baja > 0:
						idx.append_array([q, w, q - lados, w, w - lados, q - lados])
					else:
						idx.append_array([q, q - lados, w, w, q - lados, w - lados])
		if tapas:
			for e in [0, m - 1]:
				var a: Array = anillos[e]
				var q := v.size()
				_punto(a[0], a)
				for k in lados:
					var x: int = primero + e * lados + k
					var y: int = primero + e * lados + (k + 1) % lados
					idx.append_array([q, x, y] if e == 0 else [q, y, x])
		_alisar(primero)

	func _punto(p: Vector3, a: Array) -> void:
		v.append(p)
		n.append(Vector3.ZERO)
		var col := (a[3] as Color).srgb_to_linear()
		col.a = a[7] if a.size() > 7 else FIJO
		c.append(col)
		h.append_array([a[4], a[5] if a.size() > 5 else a[4], a[6] if a.size() > 6 else 0.0, filo])

	func _alisar(desde: int) -> void:
		# Las normales salen de las caras; se busca el sentido correcto mirando desde el centro de la pieza
		var medio := Vector3.ZERO
		for i in range(desde, v.size()):
			medio += v[i]
		medio /= v.size() - desde
		var i := idx.size() - 1
		while i >= 0 and idx[i] >= desde:
			i -= 3
		for j in range(i + 1, idx.size(), 3):
			var a := v[idx[j]]
			var nor := (v[idx[j + 2]] - a).cross(v[idx[j + 1]] - a)
			for l in 3:
				n[idx[j + l]] += nor
		for q in range(desde, v.size()):
			n[q] = n[q].normalized() if n[q].length_squared() > 1e-16 else (v[q] - medio).normalized()

	const MODELOS := "res://modelos/tropa.bin"
	const JUNTA := .078
	const LADO_PIERNA := {Poses.MUSLO_D: -1, Poses.PIERNA_D: -1, Poses.PIE_D: -1, Poses.MUSLO_I: 1, Poses.PIERNA_I: 1, Poses.PIE_I: 1}
	static var _partes := {}  # "nombre/lejos" -> [vértices, normales, colores, huesos, índices]

	## El archivo: largo del índice, largo de los datos, índice en JSON y los datos comprimidos.
	static func _parte(nombre: String, lejos: bool) -> Array:
		if _partes.is_empty():
			var f := FileAccess.open(MODELOS, FileAccess.READ)
			var largo := f.get_32()
			var total := f.get_32()
			var indice: Array = JSON.parse_string(f.get_buffer(largo).get_string_from_utf8())
			var datos := f.get_buffer(f.get_length() - f.get_position()).decompress(total, FileAccess.COMPRESSION_DEFLATE)
			for x: Dictionary in indice:
				var nv := int(x.v)
				var en := int(x.desde)
				var verts := PackedVector3Array()
				var normales := PackedVector3Array()
				var xyz := datos.slice(en, en + nv * 24).to_float32_array()
				for i in nv:
					verts.append(Vector3(xyz[i * 3], xyz[i * 3 + 1], xyz[i * 3 + 2]))
					normales.append(Vector3(xyz[nv * 3 + i * 3], xyz[nv * 3 + i * 3 + 1], xyz[nv * 3 + i * 3 + 2]))
				en += nv * 24
				var colores := datos.slice(en, en + nv * 16).to_float32_array()
				var huesos := datos.slice(en + nv * 16, en + nv * 32).to_float32_array()
				# Las piernas vienen modeladas más abiertas que los huesos: se juntan de la cadera al pie
				for i in nv:
					var corre := 0.0
					for q: Array in [[huesos[i * 4], 1 - huesos[i * 4 + 2]], [huesos[i * 4 + 1], huesos[i * 4 + 2]]]:
						corre += float(LADO_PIERNA.get(roundi(q[0]), 0)) * q[1]
					verts[i].x -= corre * JUNTA * clampf((Poses.CADERA.y - verts[i].y) / .43, 0, 1)
				en += nv * 32
				_partes["%s/%s" % [x.n, x.lejos]] = [verts, normales, colores, huesos, datos.slice(en, en + int(x.i) * 4).to_int32_array()]
		return _partes.get("%s/%s" % [nombre, lejos], [])

	## Una pieza modelada (ver herramientas/armar_modelos.py). Cada vértice dice qué es: lo que no tiene número
	## trae su color; el resto toma el de la paleta (número -> [color, qué es]), sombreado por su desgaste.
	func parte(nombre: String, paleta: Dictionary) -> void:
		var x: Array = _parte(nombre + "_fino", false) if primer_plano and fino else []
		if x.is_empty():
			x = _parte(nombre, not fino)
		if x.is_empty():
			return
		var primero := v.size()
		v.append_array(x[0])
		n.append_array(x[1])
		var cols: PackedFloat32Array = x[2]
		for i in x[0].size():
			var rol := roundi(cols[i * 4 + 3])
			var col := Color(cols[i * 4], cols[i * 4 + 1], cols[i * 4 + 2], FIJO)
			if paleta.has(rol):
				var de: Array = paleta[rol]
				var base: Color = (de[0] as Color).srgb_to_linear()
				col = Color(base.r * col.r, base.g * col.g, base.b * col.b, de[1])
			c.append(col)
		h.append_array(x[3])
		for i: int in x[4]:
			idx.append(primero + i)

	## Bola deformada.
	func bola(en: Vector3, r: Vector3, col: Color, hueso: int, que := FIJO, lados := 8, filas := 5) -> void:
		if not fino:
			if maxf(r.x, r.y) < .012:
				return
			filas = maxi(3, filas - 2)
		var l := []
		for i in filas + 1:
			var g := PI * i / filas
			var s := maxf(.02, sin(g))
			l.append([en - Vector3(0, cos(g) * r.y, 0), r.x * s, r.z * s, col, hueso, hueso, 0.0, que])
		tubo(l, lados, false, false)

	func caja(t: Vector3, en: Vector3, col: Color, hueso: int, giro := Vector3.ZERO, que := FIJO, otro := -1, cuanto := 0.0) -> void:
		if not fino and maxf(t.x, maxf(t.y, t.z)) < .03:
			return
		var b := Basis.from_euler(giro)
		for e in 3:
			for s in [-1.0, 1.0]:
				var nor := Vector3.ZERO
				nor[e] = s
				var u := Vector3.ZERO
				u[(e + 1) % 3] = 1
				var w := nor.cross(u)
				var q := v.size()
				for x: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					_punto(en + b * ((nor + u * x.x + w * x.y) * t / 2), [0, 0, 0, col, hueso, otro if otro >= 0 else hueso, cuanto, que])
					n[-1] = b * nor
				idx.append_array([q, q + 2, q + 1, q, q + 3, q + 2])

	## Cinta pegada al cuerpo: pasa por puntos y mira hacia afuera.
	func cinta(pts: Array, afuera: Array, ancho: float, col: Color, huesos: Array) -> void:
		var q := v.size()
		for i in pts.size():
			var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var l := d.cross(afuera[i]).normalized() * ancho / 2
			for s in [-1.0, 1.0]:
				_punto(pts[i] + l * s, [0, 0, 0, col, huesos[i][0], huesos[i][1], huesos[i][2]])
				n[-1] = afuera[i]
			if i > 0:
				var e := q + i * 2
				idx.append_array([e - 2, e - 1, e, e - 1, e + 1, e])
				idx.append_array([e - 2, e, e - 1, e - 1, e, e + 1])

	func malla() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_CUSTOM0] = h
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb = AABB(Vector3(-1.6, -.4, -2.0), Vector3(3.2, 3.0, 4.2))
		return m


# --- Lo que usa el resto del juego ---

static func _grupo(tipo: String) -> String:
	return {"F": "I", "B": "I", "K": "C", "D": "V", "M": "V"}.get(tipo, tipo)


## Le pone el cuerpo a un nodo. tipo: I infantería, F fusilero, J general, S artillero, T tambor, C jinete, K general a caballo,
## N abanderado a pie, L abanderado a caballo (el asta y la tela van aparte: ver llevar_asta),
## y para las cinemáticas, D soldado sin fusil, V vecino y M vecina (pelaje: cómo van vestidos).
## pelaje: el del caballo; en J y K, sumarle 10 por cada lugar en PERSONAJES.
## cat: la categoría (ver categorias.gd). La milicia va de poncho y sombrero; los enlistados, de uniforme sin adornos;
## los profesionales suman charreteras y pompón, y la élite, un penacho alto y adornos dorados.
static func vestir(m: MeshInstance3D, tipo: String, bando: int, pelaje := 0, cat := 1) -> void:
	_azar += 1
	m.set_meta("cuerpo", [tipo, bando, pelaje, cat, _azar % CARAS if not tipo in ["J", "K", "V", "M"] else 0])
	detallar(m, true)
	m.material_override = material()
	m.set_meta("grupo", _grupo(tipo))
	m.set_meta("propio", fmod(_azar * .618034, 1.0))
	m.set_meta("fila", 0)
	posar(m, "quieto", 0)


## Cambia entre el modelo de cerca y el de lejos, que tiene la tercera parte de los triángulos.
static func detallar(m: MeshInstance3D, fino: bool) -> void:
	var x: Array = m.get_meta("cuerpo")
	var clave := "%s%d%d%d%d%s" % [x[0], x[1], x[2], x[3], x[4], fino]
	if not _mallas.has(clave):
		_mallas[clave] = _armar(x[0], x[1], x[2], x[3], fino, x[4])
	m.mesh = _mallas[clave]
	m.set_meta("fino", fino)


## Pone a un hombre en un momento (de 0 a 1) de una animación. llega: cuánto terminó de pasar desde la pose anterior.
static func posar(m: MeshInstance3D, pose: String, k := 0.0, llega := 1.0) -> void:
	# No todos festejan igual
	if pose == "festejo" and m.get_meta("grupo") == "I":
		pose = ["festejo", "festejo_gorro", "festejo", "festejo_dos"][int(m.get_meta("propio") * 4)]
	elif pose == "quieto" and m.get_meta("grupo") == "I" and m.get_meta("propio") < .36:
		pose = "quieto_dos"
	elif pose == "pelea" and m.get_meta("grupo") == "I" and (m.get_meta("duelo", -1) == 1 if m.has_meta("duelo") else fmod(m.get_meta("propio") * 7, 1) < .45):
		pose = "pelea_dos"  # en un duelo, uno ataca y el otro para y contesta
	var f: Array = _filas.get(m.get_meta("grupo") + pose, [])
	if f.is_empty():
		f = _filas[m.get_meta("grupo") + "quieto"]
	var a: int
	var b: int
	var x: float
	if f[2]:
		var q: float = fposmod(k, 1) * f[1]
		a = int(q); x = q - a; b = (a + 1) % int(f[1])
	else:
		var q: float = clampf(k, 0, 1) * (f[1] - 1)
		a = int(q); x = q - a; b = mini(a + 1, f[1] - 1)
	if llega < 1:
		b = f[0] + (b if x > .5 else a)
		a = m.get_meta("fila") - f[0]
		b -= f[0]
		x = smoothstep(0, 1, llega)
	else:
		m.set_meta("fila", f[0] + (b if x > .5 else a))
	m.set_instance_shader_parameter("cuadro", Vector4(f[0] + a, f[0] + b, x, m.get_meta("propio")))
	if m.has_meta("asta"):
		var t: Transform3D = (_astas[f[0] + a] as Transform3D).interpolate_with(_astas[f[0] + b], x)
		var l: Vector3 = m.get_meta("ladera", Vector3.ZERO)
		t.origin += m.get_meta("corrido", Vector3.ZERO) + Vector3(0, (t.origin.x * l.x + t.origin.z * l.y) * maxf(l.z, 1 - smoothstep(.1, .5, t.origin.y)), 0)
		m.get_meta("asta").transform = t


## Le da a un abanderado (N o L) su bandera, que sigue a la mano en cada pose.
static func llevar_asta(m: MeshInstance3D, asta: Node3D) -> void:
	m.add_child(asta)
	m.set_meta("asta", asta)
	asta.transform = _astas[m.get_meta("fila")]


## Cómo es el suelo donde pisa, en sus propios ejes: cuánto sube hacia +X y hacia +Z. Los pies siguen la pendiente y el
## cuerpo queda derecho; el caballo (todo) se acomoda entero.
static func pisar(m: MeshInstance3D, x: float, z: float, todo := false) -> void:
	m.set_meta("ladera", Vector3(x, z, float(todo)))
	m.set_instance_shader_parameter("ladera", Vector4(x, z, float(todo), 0))


## Corre el dibujo sin mover el nodo, y lo apaga si está caído.
static func correr(m: MeshInstance3D, d: Vector3, apagado := 0.0) -> void:
	m.set_meta("corrido", d)
	m.set_instance_shader_parameter("corrido", Vector4(d.x, d.y, d.z, apagado))


static func rico() -> bool:
	return Opciones.rico


static func material() -> ShaderMaterial:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = HUESOS_GPU
		_material.set_shader_parameter("poses", _textura())
		if rico():
			_material.shader.code = HUESOS_GPU.replace("//RICO_USA", RICO_USA).replace("//RICO_PASA", RICO_PASA).replace("//RICO_LUZ", RICO_LUZ)
			_material.set_shader_parameter("lana", load("res://imagenes/terreno/lana.webp"))
	return _material


static func _textura() -> ImageTexture:
	var datos := PackedFloat32Array()
	var fila := 0
	for g: String in ["I", "N", "J", "S", "T", "C", "L", "V"]:
		for pose: String in Poses.CUADROS:
			if pose == "alza" and not g in ["J", "C"]:
				continue
			if g in ["N", "L"]:
				if not pose in Poses.CON_BANDERA or (pose == "paso" and g == "N"):
					continue
			elif Poses.DE_ESCENA.has(pose):
				if not g in Poses.DE_ESCENA[pose]:
					continue
			elif g == "V" and not pose in Poses.GENTE:
				continue
			if (pose == "encabrita") != (g in ["C", "L"]) and pose == "encabrita" or (pose == "redobla" and g != "T") or (g in ["C", "L"] and pose in ["muere2", "muere3", "muere4", "muere5", "recarga", "rodilla", "rodilla_tira"]):
				continue
			var cuadros: int = Poses.CUADROS[pose]
			var vuelta := not pose in Poses.UNA_VEZ
			_filas[g + pose] = [fila, cuadros, vuelta]
			for i in cuadros:
				var k := float(i) / (cuadros if vuelta else maxi(1, cuadros - 1))
				var huesos := Poses.huesos(Poses.armar(g, pose, k), g in ["C", "L"], g == "I")
				if g in ["N", "L"]:
					_astas[fila] = huesos[Poses.ARMA].orthonormalized()
				for t in huesos:
					var b := t.basis
					datos.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z])
				fila += 1
	return ImageTexture.create_from_image(Image.create_from_data(Poses.HUESOS * 3, fila, false, Image.FORMAT_RGBAF, datos.to_byte_array()))


# --- Los modelos ---

static func _armar(tipo: String, bando: int, pelaje: int, cat: int, fino: bool, cara := 0) -> ArrayMesh:
	var p := Cuerpo.new()
	p.fino = fino
	p.primer_plano = tipo in ["J", "K"]
	if tipo in ["C", "K", "L"]:
		_caballo(p, bando, PELAJES[pelaje % 10 % PELAJES.size()])
	_quien = PERSONAJES[pelaje / 10] if tipo in ["J", "K"] else {}
	if tipo in ["V", "M"]:
		_vecino(p, tipo == "M", pelaje)
	else:
		_hombre(p, tipo, bando, cat, cara)
	_quien = {}
	return p.malla()


## Medidas del torso a cada altura: [y, radio en x, radio en z, corrimiento en z]
const TALLE := [[.482, .094, .079, -.004], [.5, .092, .077, -.004], [.53, .086, .07, 0], [.58, .09, .072, .004], [.65, .108, .08, .008], [.72, .12, .084, .008], [.765, .124, .076, .002], [.795, .104, .062, -.004], [.82, .06, .05, -.006]]


## Un punto sobre la ropa, a esa altura y ese ángulo (0 es el frente).
static func _sobre(y: float, g: float, sale := .004) -> Vector3:
	for i in range(1, TALLE.size()):
		if y <= TALLE[i][0] or i == TALLE.size() - 1:
			var f: float = clampf((y - TALLE[i - 1][0]) / (TALLE[i][0] - TALLE[i - 1][0]), 0, 1)
			var rx := lerpf(TALLE[i - 1][1], TALLE[i][1], f) + sale
			var rz := lerpf(TALLE[i - 1][2], TALLE[i][2], f) + sale
			return Vector3(sin(g) * rx, y, cos(g) * rz + lerpf(TALLE[i - 1][3], TALLE[i][3], f))
	return Vector3.ZERO


static func _dobla(y: float) -> float:
	return smoothstep(.47, .56, y)


## Los que tienen nombre: color de pelo, si llevan barba, si van sin bigote, el poncho y el sombrero.
const PERSONAJES := [
	{}, {pelo = Color("7d5a38"), afeitado = true},  # Belgrano
	{pelo = Color("17110e"), barba = true, poncho = Color("8e1f1c"), banda = Color("1c1718"), sombrero = Color("8cc0e6")},  # Güemes
	{pelo = Color("1c1512"), patillas = true},  # Olañeta
	{pelo = Color("9a948c"), afeitado = true},  # La Serna
	{pelo = Color("5a3a22"), barba = true},  # Valdés
	{pelo = Color("2c1d14"), patillas = true, afeitado = true, faja = Color("b0241f")},  # el jugador
]
static var _quien := {}


## Las caras de la tropa (cambian de un hombre a otro) y las de los que tienen nombre.
const CARAS := 5
const CARA_DE := ["jefe", "belgrano", "guemes", "jefe", "jefe", "3", "0"]


static func _hombre(p: Cuerpo, tipo: String, bando: int, cat: int, cara := 0) -> void:
	const P := Poses.PELVIS
	const T := Poses.TORSO
	var jefe := tipo in ["J", "K"]
	var poncho := bando == 2 or (cat == 0 and not jefe)
	var montado := tipo in ["C", "K", "L"]
	var elite := cat == 3 and not poncho and not jefe
	var casaca: Color = (CASACA_RICA if rico() else CASACA)[bando]
	var vivo: Color = (VIVO_RICO if rico() else VIVO)[("F" if tipo == "F" else "I") + str(bando)]
	if jefe:
		casaca = casaca.darkened(.2); vivo = Color("962420")
	elif tipo == "S":
		casaca = casaca.darkened(.25); vivo = Color("96241f")
	elif tipo == "T" and not poncho:
		var x := casaca
		casaca = vivo; vivo = x  # los tambores llevaban los colores del regimiento al revés
	var pantalon := Color("6e6250") if poncho else (casaca.darkened(.05) if tipo == "S" else Color("998d74" if rico() else "c9bda0"))
	var persona := PERSONAJES.find(_quien) if jefe and not _quien.is_empty() else -1
	var pelo: Color = _quien.get("pelo", [PELO_COMUN, Color("4a3220"), Color("1c130d"), Color("2a1c12"), Color("5a3c22")][cara])
	var manto: Color = _quien.get("poncho", PONCHO.get(("F" if tipo == "F" else "I") + str(bando), vivo))
	var escarapela := [Color("78b4e0"), Color("e8e4d8")] if bando == 0 else [Color("9a201c"), Color("9a201c")]
	var paleta := {
		1: [casaca, DE_TELA], 2: [vivo, DE_TELA], 3: [pantalon, DE_TELA],
		4: [Color("b48462") if rico() else PIEL, FIJO if jefe else DE_PIEL], 5: [pelo, FIJO if jefe or pelo != PELO_COMUN else DE_PELO_COMUN],
		6: [manto, DE_TELA], 7: [_quien.get("banda", Color("a2977d" if rico() else "cdbd96")), DE_TELA],
		8: [_quien.get("sombrero", Color("4a3424")), FIJO], 9: [_quien.get("faja", Color("7db4dc") if bando == 0 else Color("a8241f")), DE_TELA],
		10: [escarapela[0], FIJO], 11: [escarapela[1], FIJO], 14: [Color("4d3122") if rico() else Color("6e3426"), DE_TELA],
		15: [Color("6a4a30") if poncho else Color("1c1918"), FIJO],
	}
	if persona == 2:
		paleta[8] = [Color("2e241c"), FIJO]
	var nombre_cara: String = CARA_DE[persona] if persona >= 0 else ("jefe" if jefe else str(cara))
	p.parte("cabeza_" + nombre_cara, paleta)
	p.parte("torso", paleta)
	p.parte("piernas", paleta)
	p.parte("manos", paleta)
	p.parte("cinturon", paleta)
	if poncho or _quien.has("poncho"):
		p.filo = 0
		p.parte("poncho", paleta)
	if poncho:
		p.parte("chiripa", paleta)
	else:
		p.parte("faldon", paleta)
	if jefe:
		paleta[2] = [ORO, FIJO]
		p.parte("faja", paleta)
		if not _quien.has("poncho"):
			p.parte("flecos", paleta)
			p.parte("charreteras", paleta)
		paleta[2] = [vivo, DE_TELA]
	elif not poncho:
		p.parte("correaje", paleta)
		if cat > 1:
			var con := paleta.duplicate()
			if elite:
				con[2] = [ORO, FIJO]
			p.parte("charreteras", con)
		if tipo != "S":
			p.parte("vaina", paleta)
		if not montado:
			p.parte("cantimplora", paleta)
		if tipo in ["I", "F"]:
			p.parte("mochila", paleta)
			p.parte("cartuchera", paleta)
	# Lo que lleva en la cabeza
	var fondo := [1.0, .056, .06, .016]
	if persona == 2:
		fondo = [.955, .05, .05, .014]
		p.parte("sombrero_alzado", paleta)
	elif jefe:
		fondo = [.955, .05, .034, .022]
		p.parte("bicornio", paleta)
	elif poncho:
		fondo = [.955, .05, .05, .014]
		p.parte("sombrero", paleta)
	else:
		p.parte("morrion", paleta)
		if elite:  # penacho alto
			const G := Poses.GORRO
			p.tubo([[Vector3(0, 1.09, .045), .008, .008, ORO, G], [Vector3(0, 1.12, .045), .022, .022, vivo, G], [Vector3(0, 1.165, .04), .02, .02, vivo, G], [Vector3(0, 1.19, .035), .006, .006, vivo, G]], 7)
	# El fondo oscuro del sombrero, que se ve cuando se cae
	p.tubo([[Vector3(0, fondo[0], fondo[3]), fondo[1], fondo[2], NEGRO, Poses.GORRO], [Vector3(0, fondo[0] + .03, fondo[3]), fondo[1], fondo[2], NEGRO, Poses.GORRO]], 12, false)
	# Lo que lleva en la mano
	if tipo == "L":
		pass
	elif tipo in ["I", "F"]:
		_fusil(p)
	elif jefe or montado:
		_sable(p)
		p.filo = .4
		if not poncho:  # la vaina
			p.tubo([[Vector3(.1, .47, -.02), .012, .016, NEGRO, P, Poses.MUSLO_I, .2], [Vector3(.13, .2, -.16), .009, .012, NEGRO, P, Poses.MUSLO_I, .4]], 6)
		p.filo = 0
	elif tipo == "S":
		# El botafuego, con la mecha encendida en la punta
		p.tubo([[Vector3(0, 0, 0), .008, .008, MADERA, Poses.BAQUETA], [Vector3(0, .5, 0), .007, .007, MADERA, Poses.BAQUETA], [Vector3(0, .5, 0), .011, .011, Color("b9a888"), Poses.BAQUETA], [Vector3(0, .56, .004), .009, .009, Color("b9a888"), Poses.BAQUETA], [Vector3(0, .575, .012), .006, .006, Color("ff7a2a"), Poses.BAQUETA]], 6)
		p.tubo([[Vector3(0, 0, 0), .011, .011, MADERA, Poses.ARMA], [Vector3(0, .95, 0), .011, .011, MADERA, Poses.ARMA]], 6)
		p.tubo([[Vector3(0, .93, 0), .02, .02, Color("7a6d58"), Poses.ARMA], [Vector3(0, .95, 0), .036, .036, Color("7a6d58"), Poses.ARMA], [Vector3(0, 1.05, 0), .036, .036, Color("7a6d58"), Poses.ARMA], [Vector3(0, 1.065, 0), .02, .02, Color("7a6d58"), Poses.ARMA]], 8)
	elif tipo == "T":
		_tambor(p, vivo)
	if tipo in ["I", "F", "T"]:
		p.filo = .8 if tipo != "T" else 0.0
		var col := ACERO if tipo != "T" else MADERA
		p.tubo([[Vector3(0, 0, 0), .006, .006, col, Poses.BAQUETA], [Vector3(0, .48 if tipo != "T" else .2, 0), .005, .005, col, Poses.BAQUETA], [Vector3(0, Poses.LARGO_BAQUETA if tipo != "T" else .215, 0), .008 if tipo != "T" else .009, .008 if tipo != "T" else .009, col, Poses.BAQUETA]], 6)
		if tipo == "T":
			p.tubo([[Vector3(0, 0, 0), .006, .006, col, Poses.ARMA], [Vector3(0, .2, 0), .005, .005, col, Poses.ARMA], [Vector3(0, .215, 0), .009, .009, col, Poses.ARMA]], 5)
		p.filo = 0


static func _cabeza(p: Cuerpo) -> void:
	const H := Poses.CABEZA
	var pelo: Color = _quien.get("pelo", PELO_COMUN)
	var de_pelo := FIJO if _quien.has("pelo") else DE_PELO_COMUN
	if _quien.has("barba"):
		p.tubo([[Vector3(0, .848, .03), .014, .018, pelo, H, H, 0.0, de_pelo], [Vector3(0, .866, .026), .036, .044, pelo, H, H, 0.0, de_pelo], [Vector3(0, .892, .016), .054, .063, pelo, H, H, 0.0, de_pelo], [Vector3(0, .915, .004), .06, .062, pelo, H, H, 0.0, de_pelo], [Vector3(0, .94, -.01), .062, .05, pelo, H, H, 0.0, de_pelo]], 12, false)
	if _quien.has("patillas"):
		for s: float in [-1.0, 1.0]:
			p.bola(Vector3(s * .05, .912, .03), Vector3(.014, .035, .03), pelo, H, de_pelo, 6, 4)
	# Del mentón a la coronilla
	p.tubo([[Vector3(0, .868, .03), .018, .022, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .88, .022), .038, .045, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .905, .012), .052, .062, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .935, .006), .058, .068, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .965, .002), .06, .07, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, 1.0, -.002), .056, .066, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, 1.025, -.004), .035, .042, pelo, H, H, 0.0, de_pelo]], 14, false)
	# Pelo: la nuca y las patillas
	p.tubo([[Vector3(0, .885, -.022), .042, .042, pelo, H, H, 0.0, de_pelo], [Vector3(0, .92, -.02), .058, .056, pelo, H, H, 0.0, de_pelo], [Vector3(0, .97, -.014), .064, .062, pelo, H, H, 0.0, de_pelo], [Vector3(0, 1.01, -.008), .058, .062, pelo, H, H, 0.0, de_pelo], [Vector3(0, 1.03, -.006), .03, .034, pelo, H, H, 0.0, de_pelo]], 12, false)
	# Nariz, bigote, cejas, ojos y orejas
	p.tubo([[Vector3(0, .955, .068), .007, .006, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .935, .077), .009, .012, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .925, .078), .013, .012, PIEL, H, H, 0.0, DE_PIEL], [Vector3(0, .92, .07), .009, .008, PIEL, H, H, 0.0, DE_PIEL]], 7, false)
	for s: float in [-1.0, 1.0]:
		if not _quien.has("afeitado"):
			p.caja(Vector3(.024, .008, .009), Vector3(s * .013, .912, .07), pelo, H, Vector3(0, s * .3, -s * .25), de_pelo)
		p.caja(Vector3(.022, .006, .006), Vector3(s * .025, .963, .066), pelo, H, Vector3(0, s * .35, -s * .08), de_pelo)
		p.bola(Vector3(s * .024, .95, .0635), Vector3(.009, .006, .005), Color("eee6da"), H, FIJO, 6, 3)
		p.bola(Vector3(s * .024, .95, .068), Vector3(.0045, .005, .003), Color("1d1512"), H, FIJO, 5, 3)
		p.bola(Vector3(s * .06, .94, .0), Vector3(.008, .018, .012), PIEL, H, DE_PIEL, 6, 4)
		p.caja(Vector3(.008, .04, .02), Vector3(s * .056, .925, .022), pelo, H, Vector3.ZERO, de_pelo)
	p.caja(Vector3(.026, .004, .004), Vector3(0, .899, .0705), Color("8f5444"), H)


## Morrión: más ancho arriba, con chapa, cordón, escarapela y pompón.
static func _sombrero(p: Cuerpo, cinta: Color) -> void:
	const G := Poses.GORRO
	var c := Color("3d2c1e")
	p.tubo([[Vector3(0, .992, 0), .064, .07, c, G], [Vector3(0, .985, 0), .15, .155, c, G], [Vector3(0, .994, 0), .152, .157, c, G], [Vector3(0, 1.0, 0), .072, .08, c, G], [Vector3(0, 1.015, 0), .07, .078, cinta, G], [Vector3(0, 1.03, 0), .069, .076, c, G], [Vector3(0, 1.085, 0), .06, .066, c, G], [Vector3(0, 1.1, 0), .035, .04, c, G]], 14, false)


static func _poncho(p: Cuerpo, vivo: Color, claro := Color("cdbd96")) -> void:
	const P := Poses.PELVIS
	const T := Poses.TORSO
	p.tubo([[Vector3(0, .45, 0), .185, .15, vivo, P, T, .35, DE_TELA], [Vector3(0, .5, 0), .18, .143, vivo, P, T, .5, DE_TELA], [Vector3(0, .505, 0), .179, .142, claro, P, T, .5, DE_TELA], [Vector3(0, .54, 0), .176, .138, claro, P, T, .7, DE_TELA], [Vector3(0, .545, 0), .176, .138, vivo, P, T, .7, DE_TELA], [Vector3(0, .66, 0), .172, .124, vivo, T, T, 0.0, DE_TELA], [Vector3(0, .77, 0), .155, .1, vivo, T, T, 0.0, DE_TELA], [Vector3(0, .815, 0), .1, .072, vivo, T, T, 0.0, DE_TELA], [Vector3(0, .84, 0), .052, .05, vivo.darkened(.2), T, T, 0.0, DE_TELA]], 16, false, false, 2.2)


## La gente del pueblo. cual cambia los colores y lo que llevan en la cabeza.
static func _vecino(p: Cuerpo, mujer: bool, cual: int) -> void:
	const P := Poses.PELVIS
	const T := Poses.TORSO
	const H := Poses.CABEZA
	const G := Poses.GORRO
	var telas := [Color("8c3b2e"), Color("c9a34a"), Color("4f6b8f"), Color("6d7f4a"), Color("a7683c"), Color("7b4a6b"), Color("d8cdb4"), Color("35586b")]
	var tela: Color = telas[cual % 8]
	var otra: Color = telas[(cual * 3 + 2) % 8]
	var camisa := Color("e2d8c2")
	var pantalon := Color("cfc3a5") if cual % 2 else Color("5b4d3c")
	for s: float in [-1.0, 1.0]:
		var ms := Poses.MUSLO_D if s < 0 else Poses.MUSLO_I
		var pr := Poses.PIERNA_D if s < 0 else Poses.PIERNA_I
		var pie := Poses.PIE_D if s < 0 else Poses.PIE_I
		var x := .058 * s
		var de := pantalon if not mujer else PIEL
		var que := DE_TELA if not mujer else DE_PIEL
		p.tubo([[Vector3(x * .9, .5, 0), .05, .06, de, P, ms, .1, que], [Vector3(x, .44, -.002), .058, .064, de, P, ms, .7, que], [Vector3(x, .32, .006), .049, .052, de, ms, ms, 0.0, que], [Vector3(x, .25, .004), .045, .047, de, ms, pr, .6, que], [Vector3(x, .14, -.004), .042, .045, de, pr, pr, 0.0, que], [Vector3(x, .09, -.004), .036, .038, PIEL, pr, pr, 0.0, DE_PIEL], [Vector3(x, .035, .0), .03, .034, PIEL, pr, pie, .6, DE_PIEL]], 9, false)
		p.tubo([[Vector3(x, .022, -.036), .023, .022, CUERO, pie], [Vector3(x, .024, .0), .031, .024, CUERO, pie], [Vector3(x, .02, .05), .032, .02, CUERO, pie], [Vector3(x, .016, .085), .022, .013, CUERO, pie]], 8, true, true, 2.6)
	var l := []
	for x: Array in TALLE:
		var ancho := .93 if mujer else 1.0
		l.append([Vector3(0, x[0], x[3]), x[1] * ancho, x[2] * ancho, otra if mujer else camisa, P, T, _dobla(x[0]), DE_TELA])
	p.tubo(l, 14, false, false, 2.3)
	for s: float in [-1.0, 1.0]:
		p.bola(Vector3(s * .11, .775, -.002), Vector3(.047, .04, .046), otra if mujer else camisa, T, DE_TELA)
	if mujer:
		# Pollera larga que acompaña a las piernas, con una guarda abajo
		p.tubo([[Vector3(0, .57, 0), .084, .07, tela, P, T, .5, DE_TELA], [Vector3(0, .5, -.004), .115, .1, tela, P, P, 0.0, DE_TELA], [Vector3(0, .38, -.004), .15, .14, tela, P, P, 0.0, DE_TELA], [Vector3(0, .2, 0), .18, .175, tela, P, P, 0.0, DE_TELA], [Vector3(0, .12, 0), .193, .19, tela, P, P, 0.0, DE_TELA], [Vector3(0, .115, 0), .195, .192, otra, P, P, 0.0, DE_TELA], [Vector3(0, .07, 0), .2, .198, otra, P, P, 0.0, DE_TELA]], 16, false, false)
		if cual % 3 != 1:
			# Rebozo cruzado
			p.tubo([[Vector3(0, .62, .0), .125, .105, camisa, T, T, 0.0, DE_TELA], [Vector3(0, .7, .0), .148, .108, camisa, T, T, 0.0, DE_TELA], [Vector3(0, .78, -.002), .14, .088, camisa, T, T, 0.0, DE_TELA], [Vector3(0, .83, -.004), .07, .06, camisa, T, T, 0.0, DE_TELA]], 14, false, false)
	elif cual % 3 == 0:
		_poncho(p, tela, telas[(cual + 3) % 8])
	else:
		# Chaleco y faja
		p.tubo([[Vector3(0, .535, 0), .092, .076, tela, P, T, .6, DE_TELA], [Vector3(0, .65, .006), .113, .085, tela, T, T, 0.0, DE_TELA], [Vector3(0, .77, .0), .127, .08, tela, T, T, 0.0, DE_TELA]], 14, false, false, 2.3)
		p.tubo([[Vector3(0, .49, -.002), .098, .082, otra, P, T, .1, DE_TELA], [Vector3(0, .535, 0), .094, .078, otra, P, T, .5, DE_TELA]], 14, false, false, 2.3)
	p.tubo([[Vector3(0, .82, 0), .04, .04, PIEL, T, H, .2, DE_PIEL], [Vector3(0, .88, .004), .036, .039, PIEL, H, H, 0.0, DE_PIEL]], 8, false, false)
	for s: float in [-1.0, 1.0]:
		var br := Poses.BRAZO_D if s < 0 else Poses.BRAZO_I
		var an := Poses.ANTE_D if s < 0 else Poses.ANTE_I
		var q := Poses.reposo()
		var h: Vector3 = q[br].origin
		var codo: Vector3 = q[an].origin
		var mano: Vector3 = codo + q[an].basis.y * Poses.BRAZO[1]
		var manga := otra if mujer else camisa
		p.tubo([[h + Vector3(-s * .01, .012, 0), .036, .04, manga, br, T, .4, DE_TELA], [h.lerp(codo, .4), .041, .043, manga, br, br, 0.0, DE_TELA], [h.lerp(codo, .93), .034, .036, manga, br, an, .3, DE_TELA], [codo.lerp(mano, .1), .034, .036, manga, br, an, .75, DE_TELA], [codo.lerp(mano, .5), .033, .035, manga, an, an, 0.0, DE_TELA], [codo.lerp(mano, .55), .024, .026, PIEL, an, an, 0.0, DE_PIEL], [codo.lerp(mano, .85), .021, .023, PIEL, an, an, 0.0, DE_PIEL]], 8, true, false)
		var d := (mano - codo).normalized()
		p.tubo([[mano - d * .022, .017, .02, PIEL, an, an, 0.0, DE_PIEL], [mano + d * .008, .021, .028, PIEL, an, an, 0.0, DE_PIEL], [mano + d * .05, .009, .014, PIEL, an, an, 0.0, DE_PIEL]], 7)
	if mujer or cual % 4 == 1:
		_quien = {afeitado = true}
	_cabeza(p)
	if mujer:
		if cual % 3 == 0:
			# El rebozo le cubre la cabeza
			p.tubo([[Vector3(0, .84, -.03), .085, .06, camisa, H, T, .5, DE_TELA], [Vector3(0, .92, -.03), .077, .07, camisa, H, H, 0.0, DE_TELA], [Vector3(0, 1.0, -.018), .073, .076, camisa, H, H, 0.0, DE_TELA], [Vector3(0, 1.045, -.008), .045, .05, camisa, H, H, 0.0, DE_TELA]], 12, false)
		else:
			# Trenza
			p.tubo([[Vector3(0, .97, -.07), .03, .03, PELO_COMUN, H, H, 0.0, DE_PELO_COMUN], [Vector3(0, .87, -.085), .025, .022, PELO_COMUN, H, T, .4, DE_PELO_COMUN], [Vector3(0, .74, -.1), .022, .02, PELO_COMUN, T, T, 0.0, DE_PELO_COMUN], [Vector3(0, .62, -.1), .008, .008, otra, T]], 7, false)
	elif cual % 4 != 1:
		_sombrero(p, otra)


## Fusil de chispa con bayoneta, parado sobre el eje Y desde la culata. El caño va hacia +Z y la llave, a la derecha (-X).
static func _fusil(p: Cuerpo) -> void:
	const A := Poses.ARMA
	var oscura := MADERA.darkened(.22)
	# La culata cae hacia abajo, la garganta es fina para la mano y la caña acompaña al caño
	p.filo = .25
	var l := []
	for x: Array in [[0.0, -.036, .0135, .034], [.012, -.036, .0155, .0365], [.06, -.031, .0155, .034], [.11, -.023, .0145, .028], [.15, -.013, .0135, .0205], [.18, -.006, .0125, .0155], [.21, -.003, .0125, .0145],
			[.235, .0, .0155, .018], [.27, .001, .0165, .02], [.31, .001, .016, .019], [.34, .002, .0145, .0165], [.5, .003, .0135, .0145], [.69, .004, .012, .0125], [.705, .004, .0105, .011]]:
		l.append([Vector3(0, x[0], x[1]), x[2], x[3], MADERA if x[0] > .02 else oscura, A])
	p.tubo(l, 12, false, true, 2.4)
	p.filo = .9
	p.caja(Vector3(.027, .006, .07), Vector3(0, -.002, -.036), ORO, A)  # cantonera
	p.tubo([[Vector3(0, .238, .0185), .0118, .0118, ACERO, A], [Vector3(0, .34, .0185), .0108, .0108, ACERO, A], [Vector3(0, .788, .0185), .0088, .0088, ACERO, A], [Vector3(0, .789, .0185), .0055, .0055, NEGRO, A], [Vector3(0, .77, .0185), .0052, .0052, NEGRO, A]], 10, false, false)
	for x: Array in [[.41, .0165, .0205], [.555, .0155, .0195], [.685, .0145, .0185]]:  # abrazaderas
		p.tubo([[Vector3(0, x[0], .01), x[1], x[2], ORO, A], [Vector3(0, x[0] + .016, .01), x[1], x[2], ORO, A]], 12, false, false)
	# La llave: platina, cazoleta, pie de gato con su piedra y rastrillo
	p.caja(Vector3(.006, .078, .021), Vector3(-.0165, .272, .008), ACERO, A)
	p.caja(Vector3(.011, .018, .01), Vector3(-.021, .285, .02), ORO, A)
	p.tubo([[Vector3(-.021, .253, .008), .004, .007, ACERO, A], [Vector3(-.022, .243, .024), .004, .005, ACERO, A], [Vector3(-.021, .25, .038), .004, .006, ACERO, A], [Vector3(-.02, .262, .041), .004, .005, ACERO, A]], 6)
	p.caja(Vector3(.007, .011, .005), Vector3(-.02, .269, .04), NEGRO, A)
	p.caja(Vector3(.009, .006, .024), Vector3(-.02, .287, .036), ACERO, A, Vector3(.3, 0, 0))
	# Guardamonte y gatillo
	p.tubo([[Vector3(0, .185, -.02), .0055, .0025, ORO, A], [Vector3(0, .205, -.032), .0055, .0025, ORO, A], [Vector3(0, .23, -.038), .0055, .0025, ORO, A], [Vector3(0, .255, -.033), .0055, .0025, ORO, A], [Vector3(0, .275, -.019), .0055, .0025, ORO, A]], 6)
	p.tubo([[Vector3(0, .235, -.016), .002, .003, ACERO, A], [Vector3(0, .229, -.03), .002, .002, ACERO, A]], 5)
	# La baqueta guardada debajo de la caña, y la mira
	p.tubo([[Vector3(0, .42, -.0125), .0035, .0035, ACERO, A], [Vector3(0, .77, -.006), .0035, .0035, ACERO, A], [Vector3(0, .776, -.006), .005, .005, ACERO, A]], 6)
	p.caja(Vector3(.003, .01, .006), Vector3(0, .735, .029), ORO, A)
	# Bayoneta: el cubo abraza el caño y la hoja de tres filos sale por la derecha
	p.tubo([[Vector3(0, .742, .0185), .0125, .0125, ACERO, A], [Vector3(0, .784, .0185), .012, .012, ACERO, A]], 10, false)
	p.tubo([[Vector3(-.01, .764, .0185), .005, .005, ACERO, A], [Vector3(-.023, .776, .0185), .005, .005, ACERO, A], [Vector3(-.0265, .8, .0185), .006, .006, ACERO, A]], 6)
	p.tubo([[Vector3(-.0265, .795, .0185), .0055, .0065, ACERO.lightened(.12), A], [Vector3(-.0265, .83, .0185), .0075, .008, ACERO.lightened(.12), A], [Vector3(-.025, .99, .0185), .0045, .0045, ACERO.lightened(.12), A], [Vector3(-.0245, 1.02, .0185), .0008, .0008, ACERO.lightened(.12), A]], 3, false)
	# Portafusil de cuero, tirante entre el guardamonte y la abrazadera
	p.filo = .1
	p.tubo([[Vector3(0, .2, -.034), .008, .0018, CUERO, A], [Vector3(0, .3, -.0225), .008, .0018, CUERO, A], [Vector3(0, .43, -.019), .008, .0018, CUERO, A], [Vector3(0, .555, -.0125), .008, .0018, CUERO, A]], 6)
	p.filo = 0


static func _sable(p: Cuerpo) -> void:
	const A := Poses.ARMA
	p.filo = .9
	p.tubo([[Vector3(0, .03, 0), .005, .016, ACERO.lightened(.15), A], [Vector3(0, .2, -.004), .005, .015, ACERO.lightened(.15), A], [Vector3(0, .36, -.02), .004, .014, ACERO.lightened(.15), A], [Vector3(0, .5, -.05), .001, .003, ACERO.lightened(.15), A]], 6, false)
	p.tubo([[Vector3(0, .022, 0), .02, .026, ORO, A], [Vector3(0, .032, 0), .02, .026, ORO, A]], 8, false)
	var pts := []
	for i in 6:
		var g := PI * i / 5
		pts.append([Vector3(0, -.03 - .055 * cos(g) + .005, .03 * sin(g) + .01), .005, .005, ORO, A])
	p.tubo(pts, 5)
	p.filo = 0
	p.tubo([[Vector3(0, -.075, -.002), .011, .012, NEGRO, A], [Vector3(0, .025, 0), .01, .011, NEGRO, A]], 6, false)


static func _tambor(p: Cuerpo, vivo: Color) -> void:
	const P := Poses.PELVIS
	var o := Vector3(.0, .45, .215)
	var e := Vector3(0, .98, -.18).normalized()
	p.tubo([[o - e * .085, .1, .1, vivo, P], [o + e * .085, .1, .1, vivo, P]], 14)
	p.tubo([[o - e * .095, .107, .107, ORO, P], [o - e * .068, .107, .107, ORO, P]], 14)
	p.tubo([[o + e * .068, .107, .107, ORO, P], [o + e * .095, .107, .107, ORO, P], [o + e * .097, .096, .096, BLANCO, P]], 14)
	for i in 10:
		var g := i * TAU / 10
		p.caja(Vector3(.005, .15, .005), o + Vector3(sin(g) * .103, 0, cos(g) * .103), BLANCO, P, Vector3(-.18, 0, .28 if i % 2 else -.28))


static func _caballo(p: Cuerpo, bando: int, c: Color) -> void:
	var crin := Color("1f1712") if c.get_luminance() < .5 else Color("8f877d")
	var paleta := {
		12: [c, DE_PELAJE if rico() else FIJO], 13: [crin, FIJO], 16: [[Color("2e4470"), Color("8a2a24"), Color("6e3426")][bando], FIJO],
	}
	for nombre: String in ["caballo", "crines", "recado", "cabezada"]:
		p.parte(nombre, paleta)
	# Las riendas van del freno a la mano del jinete, por los costados del cuello
	const C := Poses.CUELLO
	const R := Poses.RIENDA
	p.filo = .3
	for s: float in [-1.0, 1.0]:
		p.tubo([[Vector3(s * .036, .775, .646), .0045, .0045, CUERO, Poses.TESTA], [Vector3(s * .062, .792, .585), .0045, .0045, CUERO, Poses.TESTA, C, .5], [Vector3(s * .082, .825, .51), .0045, .0045, CUERO, C],
			[Vector3(s * .083, .875, .42), .0045, .0045, CUERO, C, R, .15], [Vector3(.012 + s * .055, .93, .32), .0045, .0045, CUERO, C, R, .5], [Vector3(.026 + s * .022, .965, .245), .0045, .0045, CUERO, C, R, .85],
			[Vector3(.03 + s * .006, .985, .2), .0045, .0045, CUERO, R], [Vector3(.03 + s * .004, .94, .19), .0045, .0045, CUERO, R], [Vector3(.034, .885, .185), .0045, .0045, CUERO, R]], 5)
	p.filo = 0
