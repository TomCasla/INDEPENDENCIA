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
## Los fusileros van de verde los patriotas y de rojo con pantalón verde los realistas, para distinguirlos de lejos.
const VERDE := [Color("3f5a3a"), Color("33452f")]
const VERDE_RICO := [Color("33492f"), Color("2c3a29")]
const CELESTE := Color("86b4dc")
const CELESTE_RICO := Color("6795bd")
## El poncho de los milicianos, según el bando y el arma.
const PONCHO := {"F0": Color("6f9cc4"), "I0": Color("34588c"), "F1": Color("b0633f"), "I1": Color("8e2f27")}
const PELAJES := [Color("78431f"), Color("55331d"), Color("3a281c"), Color("8c5a36"), Color("a39a90")]

## Alfa del color del vértice: qué es, para que cada hombre salga un poco distinto.
const FIJO := 1.0
const DE_PIEL := .75
const PIEL_FIJA := .68  # la de los que tienen nombre: es piel, pero no cambia de tono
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
	if (k > 0.72 && k < 0.85) col.rgb *= mix(vec3(0.74, 0.66, 0.6), vec3(1.12, 1.1, 1.08), fract(s * 7.31));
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
		float piel = step(0.62, clase) * step(clase, 0.85);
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
		} else if (piel > 0.5) {
			// Piel curtida: manchas de sol, poros y un brillo apagado
			float poro = vn(tela * 260.0);
			float mapa = vn(tela * 58.0 + quien * 5.0);
			c *= mix(vec3(0.80, 0.74, 0.70), vec3(1.10, 1.05, 1.02), mapa * 0.55 + 0.45 * vn(tela * 21.0 + quien * 3.0));
			c *= 0.965 + 0.07 * poro * cerca;
			alto = mapa * 0.0007;
			ROUGHNESS = 0.60 + 0.16 * poro;
			SPECULAR = 0.34;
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

	const MODELOS := ["res://modelos/tropa.bin", "res://modelos/pueblo.bin"]  # el segundo lo arma herramientas/armar_pueblo.py
	const JUNTA := .078
	const LADO_PIERNA := {Poses.MUSLO_D: -1, Poses.PIERNA_D: -1, Poses.PIE_D: -1, Poses.MUSLO_I: 1, Poses.PIERNA_I: 1, Poses.PIE_I: 1}
	static var _partes := {}  # "nombre/lejos" -> [vértices, normales, colores, huesos, índices]

	## El archivo: largo del índice, largo de los datos, índice en JSON y los datos comprimidos.
	static func _parte(nombre: String, lejos: bool) -> Array:
		if _partes.is_empty():
			for archivo: String in MODELOS:
				_leer(archivo)
		return _partes.get("%s/%s" % [nombre, lejos], [])

	static func _leer(archivo: String) -> void:
		var f := FileAccess.open(archivo, FileAccess.READ)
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
			# Las piernas de tropa.bin vienen modeladas más abiertas que los huesos: se juntan de la cadera al pie
			if archivo == MODELOS[0]:
				for i in nv:
					var corre := 0.0
					for q: Array in [[huesos[i * 4], 1 - huesos[i * 4 + 2]], [huesos[i * 4 + 1], huesos[i * 4 + 2]]]:
						corre += float(LADO_PIERNA.get(roundi(q[0]), 0)) * q[1]
					verts[i].x -= corre * JUNTA * clampf((Poses.CADERA.y - verts[i].y) / .43, 0, 1)
				if str(x.n).begins_with("manos"):
					_abrir_puno(verts, huesos)
			# El paño sigue al brazo en el hombro; más abajo cuelga del cuerpo, que si no el ruedo sube estirado con la mano
			if String(x.n) == "poncho":
				for i in nv:
					var sigue := lerpf(.25, 1, smoothstep(.6, .76, verts[i].y))
					var de_a := roundi(huesos[i * 4]) in [Poses.BRAZO_D, Poses.BRAZO_I]
					var de_b := roundi(huesos[i * 4 + 1]) in [Poses.BRAZO_D, Poses.BRAZO_I]
					if de_a and not de_b:
						huesos[i * 4 + 2] = 1 - (1 - huesos[i * 4 + 2]) * sigue
					elif de_b and not de_a:
						huesos[i * 4 + 2] *= sigue
			en += nv * 32
			_partes["%s/%s" % [x.n, x.lejos]] = [verts, normales, colores, huesos, datos.slice(en, en + int(x.i) * 4).to_int32_array()]

	## El puño viene modelado macizo y con el pulgar parado. Acá se le abre el hueco para lo que agarra, así los dedos lo
	## rodean por afuera, y el pulgar se cruza por delante de ellos.
	const HUECO := .0135
	static func _abrir_puno(verts: PackedVector3Array, huesos: PackedFloat32Array) -> void:
		for i in verts.size():
			var h := roundi(huesos[i * 4])
			if not h in [Poses.MANO_D, Poses.MANO_I, Poses.DEDOS_D, Poses.DEDOS_I]:
				continue
			var e := Vector3(-1 if h in [Poses.MANO_D, Poses.DEDOS_D] else 1, 1, 1)
			var eje := Poses.PUNO_EJE.normalized()
			var palma := (Poses.PALMA - eje * Poses.PALMA.dot(eje)).normalized()
			var atras := palma.cross(eje)  # hacia la muñeca
			var d := verts[i] * e - Poses.PUNO
			var t := d.dot(eje)
			var p := Vector2(d.dot(palma), d.dot(atras))
			if h in [Poses.MANO_D, Poses.MANO_I] and p.y > .01:
				var base := Vector2(.006, .036)
				p = base + (p - base).rotated(-.65 * smoothstep(.004, .02, p.x))
			p = p.normalized() * sqrt(p.length_squared() + HUECO * HUECO)
			verts[i] = (Poses.PUNO + eje * t + palma * p.x + atras * p.y) * e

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
## cat: la categoría (ver categorias.gd). La milicia va de poncho; los enlistados, con el uniforme sucio, roto y remendado;
## los profesionales, completos, y la élite, de paño más oscuro, con alamares, cordones, flecos y penacho alto.
## Los fusileros llevan gorra de cuartel y verde en la ropa.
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


## Los que tienen nombre: la cara (en modelos/tropa.bin), color de pelo, poncho, sombrero y lo que los distingue.
## casaca, pantalon: otro color de ropa. banda: [color, el del medio]. panza y ancho: cuánto cambian el cuerpo.
const PERSONAJES := [
	{}, {cara = "belgrano", pelo = Color("7d5a38"), bordado = true, medallas = true},  # Belgrano
	{cara = "guemes", pelo = Color("17110e"), poncho = Color("8e1f1c"), listas = Color("1c1718"), sombrero = Color("2e241c")},  # Güemes
	{cara = "olaneta", pelo = Color("1c1512"), bordado = true, medallas = true, faja = Color("7a1f1c"), panza = .24, ancho = .07},  # Olañeta
	{cara = "laserna", pelo = Color("a7a199"), bordado = true, estrella = true, banda = [Color("dcd8cc"), Color("6f9cc4")], faja = Color("8c1d1a"), casaca = Color("5f1a1c"), pluma = Color("e4dfd2"), ancho = -.03},  # La Serna
	{cara = "valdes", pelo = Color("4a2f1c"), casaca = Color("6b6458"), pantalon = Color("5c4a36"), sombrero = Color("a08a68"), banda = [Color("8e221e"), Color("8e221e")], faja = Color("8c1d1a"), llano = true, ancho = -.07},  # Valdés
	{cara = "jugador", pelo = Color("2c1d14"), faja = Color("b0241f")},  # el jugador
]
static var _quien := {}


## Las caras de la tropa, que cambian de un hombre a otro: criollos, gauchos de barba y melena, un muchacho, un veterano
## canoso, un moreno y un coya. El número elige también la ropa de los que no van de uniforme parejo.
const CARAS := 8
const PELO_DE := [PELO_COMUN, Color("2a1c12"), Color("1c130d"), Color("241811"), Color("4a3220"), Color("8b857c"), Color("14100e"), Color("171210")]
const TRAPOS := [Color("7a6a4c"), Color("5d4a38"), Color("6b5f52"), Color("7b3a2a"), Color("4c5a4a"), Color("8a7a55"), Color("4a5566"), Color("6a4030")]


static func _hombre(p: Cuerpo, tipo: String, bando: int, cat: int, cara := 0) -> void:
	const P := Poses.PELVIS
	const G := Poses.GORRO
	var jefe := tipo in ["J", "K"]
	if bando == 2 and not jefe:
		_bandido(p, tipo, cat, cara)
		return
	var poncho := bando == 2 or (cat == 0 and not jefe)
	var montado := tipo in ["C", "K", "L"]
	var uniforme := not poncho and not jefe
	var elite := cat == 3 and uniforme
	var roto := cat == 1 and tipo in ["I", "F"] and uniforme  # los enlistados: el uniforme que hay, sucio y remendado
	var fusilero := tipo == "F" and uniforme
	var tambor := tipo == "T" and uniforme
	var casaca: Color = (CASACA_RICA if rico() else CASACA)[bando]
	var vivo: Color = (VIVO_RICO if rico() else VIVO)[("F" if tipo == "F" else "I") + str(bando)]
	var pantalon := Color("6e6250") if poncho else Color("998d74" if rico() else "c9bda0")
	if fusilero:
		var verdes: Array = VERDE_RICO if rico() else VERDE
		if bando == 0:
			casaca = verdes[0]
		else:
			pantalon = verdes[1]
	if jefe:
		casaca = _quien.get("casaca", casaca.darkened(.2)); vivo = Color("962420")
		pantalon = _quien.get("pantalon", pantalon)
	elif tipo == "S":
		casaca = casaca.darkened(.25); vivo = Color("96241f")
		pantalon = casaca.darkened(.05)
	elif tambor and bando == 0:
		casaca = CELESTE_RICO if rico() else CELESTE  # azul más claro, con mucho blanco: se lo encuentra enseguida
		vivo = Color("d8d3c4")
		pantalon = Color("c9c2b0") if rico() else Color("e4dfd0")
	elif tambor:
		var x := casaca
		casaca = vivo; vivo = x  # los tambores realistas llevan los colores del regimiento al revés
	if elite and not tambor:
		casaca = casaca.darkened(.38)
		if not fusilero or bando == 0:
			pantalon = pantalon.lightened(.22)
	elif roto:
		casaca = casaca.lerp(Color("6f675a"), .34); vivo = vivo.lerp(Color("5a4436"), .45); pantalon = pantalon.lerp(Color("5c4c38"), .5)
	var persona := PERSONAJES.find(_quien) if jefe and not _quien.is_empty() else -1
	var pelo: Color = _quien.get("pelo", PELO_DE[cara])
	var manto: Color = _quien.get("poncho", PONCHO.get(("F" if tipo == "F" else "I") + str(bando), vivo))
	if poncho and uniforme == false and not jefe:
		manto = manto.lerp(TRAPOS[cara], .22)  # no hay dos ponchos teñidos igual
	var escarapela := [Color("78b4e0"), Color("e8e4d8")] if bando == 0 else [Color("9a201c"), Color("9a201c")]
	var banda: Array = _quien.get("banda", [vivo, vivo])
	var paleta := {
		1: [casaca, DE_TELA], 2: [vivo, DE_TELA], 3: [pantalon, DE_TELA],
		4: [Color("b48462") if rico() else PIEL, PIEL_FIJA if jefe else DE_PIEL], 5: [pelo, FIJO if jefe or pelo != PELO_COMUN else DE_PELO_COMUN],
		6: [manto, DE_TELA], 7: [_quien.get("listas", Color("a2977d" if rico() else "cdbd96")), DE_TELA],
		8: [_quien.get("sombrero", Color("4a3424")), FIJO], 9: [_quien.get("faja", Color("7db4dc") if bando == 0 else Color("a8241f")), DE_TELA],
		10: [escarapela[0], FIJO], 11: [escarapela[1], FIJO], 14: [Color("4d3122") if rico() else Color("6e3426"), DE_TELA],
		15: [Color("6a4a30") if poncho or _quien.has("llano") else Color("1c1918"), FIJO],
		26: [banda[0], DE_TELA], 27: [banda[1], DE_TELA],
	}
	var nombre_cara: String = _quien.get("cara", "jefe" if jefe else str(cara))
	var desde := p.v.size()
	p.parte("cabeza_" + nombre_cara, paleta)
	var cuello := p.v.size()
	var final := "_roto" if roto else ""
	p.parte("torso" + final, paleta)
	p.parte("piernas_jinete" if montado or jefe else "piernas" + final, paleta)
	p.parte("manos", paleta)
	if not poncho and not _quien.has("poncho"):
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
		if not _quien.has("poncho"):
			p.parte("faja", paleta)
		if not _quien.has("poncho") and not _quien.has("llano"):
			p.parte("flecos", paleta)
			p.parte("charreteras", paleta)
		for x: String in ["bordado", "banda", "estrella", "medallas"]:
			if _quien.has(x):
				p.parte(x, paleta)
		paleta[2] = [vivo, DE_TELA]
	elif roto:
		p.parte("correaje_roto", paleta)
		p.parte("rollo", paleta)
		p.parte("cartuchera", paleta)
	elif not poncho:
		p.parte("correaje", paleta)
		if tambor and bando == 0:
			p.parte("tambor", paleta)
		if cat > 1:
			var con := paleta.duplicate()
			if elite:
				con[2] = [ORO, FIJO]
				p.parte("flecos", con)
				p.parte("elite", con)
			p.parte("charreteras", con)
		if tipo != "S":
			p.parte("vaina", paleta)
		if not montado:
			p.parte("cantimplora", paleta)
		if tipo in ["I", "F"]:
			p.parte("mochila", paleta)
			p.parte("cartuchera", paleta)
	if jefe and (_quien.has("panza") or _quien.has("ancho")):
		_engordar(p, cuello, _quien.get("panza", 0.0), _quien.get("ancho", 0.0))
	if montado:
		_sentar(p, desde)
	# Lo que lleva en la cabeza
	var fondo := [1.0, .056, .06, .016]
	if persona == 2:
		fondo = [.955, .05, .05, .014]
		p.parte("sombrero_alzado", paleta)
	elif jefe and not _quien.has("llano"):
		fondo = [.955, .05, .034, .022]
		p.parte("bicornio", paleta)
		if _quien.has("pluma"):  # el plumón blanco de los virreyes, tendido sobre el ala
			var plumon := []
			for i in 13:
				var a := lerpf(-1.05, 1.05, i / 12.0)
				var g := .004 + .010 * sin(PI * i / 12.0)
				plumon.append([Vector3(.118 * sin(a) / sin(1.05), .985 + .062 * (cos(a) - cos(1.05)) / (1.0 - cos(1.05)), .047), g, g, _quien.pluma, G])
			p.tubo(plumon, 7)
	elif poncho and cara in [1, 7]:
		fondo = []
		p.parte("vincha", paleta)  # algunos van de vincha, con el pelo al aire
	elif poncho or jefe:
		fondo = [.955, .05, .05, .014]
		p.parte("sombrero", paleta)
	elif fusilero and not elite:
		fondo = [.955, .05, .05, .014]
		p.parte("gorra", paleta)
	else:
		p.parte("morrion" + final, paleta)
		if elite:  # galón dorado y penacho alto
			p.tubo([[Vector3(0, 1.050, .012), .0705, .0795, ORO, G], [Vector3(0, 1.060, .012), .0705, .0795, ORO, G]], 18, false, false)
			var pluma := vivo if not fusilero else Color("4f6b3c")
			p.tubo([[Vector3(0, 1.09, .045), .008, .008, ORO, G], [Vector3(0, 1.115, .045), .017, .017, Color("e2dccb"), G], [Vector3(0, 1.145, .044), .024, .022, Color("e2dccb"), G], [Vector3(0, 1.15, .044), .024, .022, pluma, G],
				[Vector3(0, 1.20, .038), .022, .021, pluma, G], [Vector3(0, 1.235, .028), .015, .015, pluma, G], [Vector3(0, 1.25, .022), .004, .004, pluma, G]], 8)
	# El fondo oscuro del sombrero, que se ve cuando se cae
	if fondo:
		p.tubo([[Vector3(0, fondo[0], fondo[3]), fondo[1], fondo[2], NEGRO, G], [Vector3(0, fondo[0] + .03, fondo[3]), fondo[1], fondo[2], NEGRO, G]], 12, false)
	_en_la_mano(p, tipo, not poncho, CELESTE if tambor and bando == 0 else vivo)


## Los bandidos: cada uno se vistió con lo que robó. Ropa de paisano, restos de uniformes, ponchos, vinchas y pañuelos.
static func _bandido(p: Cuerpo, tipo: String, cat: int, cara: int) -> void:
	const P := Poses.PELVIS
	var montado := tipo in ["C", "L"]
	var v := (cara * 3 + cat * 2 + (1 if tipo == "F" else 0)) % 8
	var trapo: Color = TRAPOS[(cara * 5 + cat) % 8]
	var otro: Color = TRAPOS[(cara * 3 + 2) % 8]
	var lienzo := Color("8f8264") if rico() else Color("bdb08e")
	var pelo: Color = PELO_DE[cara]
	var paleta := {
		1: [[Color("4c5262"), Color("6d3a33"), Color("55584a"), Color("5a5040")][cara % 4] if v in [1, 6] else [lienzo, trapo, lienzo.darkened(.25), otro.lightened(.1)][cara % 4], DE_TELA],
		2: [Color("6b4336"), DE_TELA], 3: [[Color("7d7058"), Color("54493a"), Color("8f8264"), Color("4a4d4e")][(cara + cat) % 4], DE_TELA],
		4: [Color("b48462") if rico() else PIEL, DE_PIEL], 5: [pelo, FIJO if pelo != PELO_COMUN else DE_PELO_COMUN],
		6: [trapo.darkened(.1), DE_TELA], 7: [otro.lightened(.2), DE_TELA], 8: [[Color("3a2b20"), Color("6b553a"), Color("231d1a")][cara % 3], FIJO], 9: [[Color("7a2620"), Color("8a6a2e"), Color("3f5562")][(cara + cat) % 3], DE_TELA],
		10: [otro, FIJO], 11: [otro, FIJO], 14: [otro.darkened(.25), DE_TELA], 15: [Color("6a4a30"), FIJO], 20: [otro.darkened(.35), DE_TELA], 22: [Color("8c2f26") if cara % 2 else Color("b59a58"), DE_TELA], 25: [Color("7a2620") if v % 2 else otro, DE_TELA],
	}
	var desde := p.v.size()
	p.parte("cabeza_%d" % cara, paleta)
	var desertor := v in [1, 6]  # la casaca rota de algún regimiento
	p.parte("torso_roto" if desertor else "camisa", paleta)
	p.parte("piernas_jinete" if montado else ("piernas_roto" if v in [0, 1, 4, 6] else "piernas"), paleta)
	p.parte("manos", paleta)
	if v in [0, 3, 5]:
		p.parte("chiripa", paleta)
	if v in [2, 5]:
		p.parte("poncho", paleta)
	else:
		if v in [0, 4, 7]:
			p.parte("chaleco", paleta)
		if v in [3, 6]:
			p.parte("rollo", paleta)
		if v != 1:
			p.parte("panuelo", paleta)
	if not v in [2, 5]:
		p.parte("faja_v", paleta)
	# El facón cruzado en la cintura, atrás
	p.filo = .8
	p.tubo([[Vector3(-.045, .50, -.098), .004, .012, ACERO, P], [Vector3(.05, .475, -.102), .004, .011, ACERO, P], [Vector3(.085, .464, -.098), .002, .003, ACERO, P]], 5)
	p.filo = .2
	p.tubo([[Vector3(-.045, .50, -.098), .009, .011, MADERA, P], [Vector3(-.095, .516, -.094), .008, .010, MADERA, P]], 6)
	p.filo = 0
	if montado:
		_sentar(p, desde)
	if v in [1, 4]:
		p.parte("vincha", paleta)
	elif v == 6:
		p.parte("morrion_roto", paleta)
	elif v in [0, 2, 3, 5, 7]:
		p.parte("sombrero", paleta)
		p.tubo([[Vector3(0, .955, .014), .05, .05, NEGRO, Poses.GORRO], [Vector3(0, .985, .014), .05, .05, NEGRO, Poses.GORRO]], 12, false)
	_en_la_mano(p, tipo, false, paleta[2][0], v in [3, 4, 7])


## Cambia el cuerpo de un personaje: panza saca el vientre hacia adelante y ancho ensancha el tronco.
static func _engordar(p: Cuerpo, desde: int, panza: float, ancho: float) -> void:
	for i in range(desde, p.v.size()):
		var y := p.v[i].y
		if absf(p.v[i].x) > .135 or y < .4 or y > .84:
			continue
		var w := smoothstep(.40, .47, y) * (1 - smoothstep(.76, .83, y)) * (1 - smoothstep(.105, .135, absf(p.v[i].x)))
		var barriga := exp(-pow((y - .56) / .085, 2))
		p.v[i].x *= 1 + ancho * w + panza * .45 * barriga * w
		p.v[i].z *= 1 + ancho * w + panza * barriga * w * (1.25 if p.v[i].z > 0 else .5)


## A caballo, los faldones descansan en el recado y no siguen a los muslos.
static func _sentar(p: Cuerpo, desde: int) -> void:
	const MUSLOS := [Poses.MUSLO_D, Poses.MUSLO_I]
	for i in range(desde, p.v.size()):
		var a := roundi(p.h[i * 4])
		var b := roundi(p.h[i * 4 + 1])
		if (a == Poses.PELVIS and b in MUSLOS) or (b == Poses.PELVIS and a in MUSLOS):
			if p.v[i].z < -.02 or absf(p.v[i].x) > .118:  # la tela de atrás; el pantalón sigue doblando
				p.h[i * 4 + 2] *= .5 if a == Poses.PELVIS else 1.0


## Lo que lleva en la mano. vaina: si cuelga la del sable.
static func _en_la_mano(p: Cuerpo, tipo: String, vaina: bool, vivo: Color, trabuco := false) -> void:
	const P := Poses.PELVIS
	var jefe := tipo in ["J", "K"]
	var montado := tipo in ["C", "K", "L"]
	if tipo == "L":
		pass
	elif tipo in ["I", "F"]:
		if trabuco:
			_trabuco(p)
		else:
			_fusil(p)
	elif jefe or montado:
		_sable(p)
		p.filo = .4
		if vaina:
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


## La gente del pueblo, con la ropa modelada en herramientas/muestra/vecinos.py. cual cambia la cara, los colores y lo
## que llevan puesto; de 100 en adelante son chicos: la misma ropa y la cabeza más grande para su cuerpo.
const TELAS := [Color("8c3b2e"), Color("b08a42"), Color("4f6b8f"), Color("6d7f4a"), Color("a7683c"), Color("7b4a6b"), Color("b9ab8c"), Color("35586b")]
const TELAS_RICAS := [Color("6e2c23"), Color("8a6a34"), Color("3c5069"), Color("525f3a"), Color("7d4e30"), Color("573950"), Color("8d8168"), Color("2b4452")]
const PELOS := [Color("33241a"), Color("1c130d"), Color("4a3220"), Color("2a1c12")]


static func _vecino(p: Cuerpo, mujer: bool, cual: int) -> void:
	var chico := cual >= 100
	cual %= 100
	var telas: Array = TELAS_RICAS if rico() else TELAS
	var tela: Color = telas[cual % 8]
	var otra: Color = telas[(cual * 3 + 2) % 8]
	var tercera: Color = telas[(cual * 5 + 4) % 8]
	var lienzo := Color("b3a78c") if rico() else Color("e2d8c2")
	var crudo := Color("93876c") if rico() else Color("cfc3a5")
	var viejo := not chico and cual % 8 == 5
	var pelo: Color = Color("a39c92") if viejo else PELOS[cual / 2 % 4]
	var paleta := {
		1: [[lienzo, otra.lightened(.15), lienzo][cual % 3] if mujer else (lienzo if cual % 5 else otra.lightened(.2)), DE_TELA], 2: [otra, DE_TELA],
		3: [crudo if cual % 2 else (Color("4b4032") if rico() else Color("5b4d3c")), DE_TELA], 4: [Color("b48462") if rico() else PIEL, DE_PIEL], 5: [pelo, FIJO],
		6: [tela, DE_TELA], 7: [tercera.lightened(.25), DE_TELA], 8: [[Color("4a3424"), Color("2b2320"), Color("6b553a")][cual / 3 % 3], FIJO], 9: [otra, DE_TELA],
		14: [tercera, DE_TELA], 15: [Color("6a4f35"), FIJO],
		20: [otra if otra != tela else tercera, DE_TELA], 21: [tela, DE_TELA], 22: [tercera.lightened(.2), DE_TELA], 23: [[lienzo, tercera, Color("3a3230")][cual / 2 % 3], DE_TELA],
		24: [lienzo, DE_TELA], 25: [tercera, DE_TELA],
	}
	var cabeza := ("cabeza_m2" if viejo else "cabeza_m%d" % (cual / 2 % 2)) if mujer else ("cabeza_viejo" if viejo else ("cabeza_4" if chico else "cabeza_%d" % (cual / 2 % CARAS)))
	var desde := p.v.size()
	p.parte(cabeza, paleta)
	var sombrero := false
	if mujer:
		match cual % 5 if not chico else 1:
			0: p.parte("rebozo_cabeza", paleta)
			1: p.parte("trenzas", paleta)
			2: p.parte("rodete", paleta)
			3: p.parte("trenza", paleta)
			4: p.parte("trenzas", paleta); sombrero = true
	else:
		sombrero = not chico and cual % 4 != 1
	if sombrero:
		p.parte("sombrero", paleta)
	if chico:
		const CUELLO := Vector3(0, .85, 0)
		for i in range(desde, p.v.size()):
			p.v[i] = CUELLO + (p.v[i] - CUELLO) * (1.0 + .24 * smoothstep(.84, .9, p.v[i].y))
	if mujer:
		for q: String in ["blusa", "manos_m", "pollera", "faja_m"]:
			p.parte(q, paleta)
		# Las piernas doblan la mitad la rodilla, así al caminar los pies no atraviesan la pollera
		desde = p.v.size()
		p.parte("piernas_m", paleta)
		for i in range(desde, p.v.size()):
			var izq := p.h[i * 4] in [float(Poses.MUSLO_I), float(Poses.PIERNA_I), float(Poses.PIE_I)]
			if p.h[i * 4 + 2] > .5:
				p.h[i * 4] = p.h[i * 4 + 1]
			p.h[i * 4 + 1] = Poses.MUSLO_I if izq else Poses.MUSLO_D
			p.h[i * 4 + 2] = .55
		if cual % 4 < 2:
			p.parte("corpino", paleta)
		if cual % 3 == 1 and not chico:
			p.parte("delantal", paleta)
		if cual % 5 == 0 or cual % 3 == 0:
			p.parte("rebozo", paleta)
	else:
		for q: String in ["camisa", "piernas_v", "manos_v", "faja_v"]:
			p.parte(q, paleta)
		if cual % 3 == 0 and not chico:
			p.parte("poncho", paleta)
		else:
			if cual % 3 == 1:
				p.parte("chaleco", paleta)
			if cual % 2 and not chico:
				p.parte("panuelo", paleta)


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


## Trabuco naranjero: corto, de caño de bronce que se abre en la boca.
static func _trabuco(p: Cuerpo) -> void:
	const A := Poses.ARMA
	var oscura := MADERA.darkened(.35)
	p.filo = .25
	var l := []
	for x: Array in [[0.0, -.036, .0135, .034], [.012, -.036, .0155, .0365], [.06, -.031, .0155, .034], [.11, -.023, .0145, .028], [.15, -.013, .0135, .0205], [.18, -.006, .0125, .0155], [.21, -.003, .0125, .0145],
			[.235, .0, .0155, .018], [.27, .001, .0165, .02], [.34, .002, .0155, .0175], [.46, .003, .0145, .0155], [.50, .004, .011, .012]]:
		l.append([Vector3(0, x[0], x[1]), x[2], x[3], oscura, A])
	p.tubo(l, 12, false, true, 2.4)
	p.filo = .85
	var bronce := Color("9a7434")
	p.tubo([[Vector3(0, .238, .0185), .0135, .0135, bronce, A], [Vector3(0, .36, .0185), .0125, .0125, bronce, A], [Vector3(0, .50, .0185), .0145, .0145, bronce, A], [Vector3(0, .57, .0185), .021, .021, bronce, A], [Vector3(0, .60, .0185), .029, .029, bronce, A],
		[Vector3(0, .605, .0185), .027, .027, bronce, A], [Vector3(0, .585, .0185), .016, .016, NEGRO, A]], 12, false, false)
	p.caja(Vector3(.027, .006, .07), Vector3(0, -.002, -.036), ORO, A)
	p.caja(Vector3(.006, .078, .021), Vector3(-.0165, .272, .008), ACERO, A)
	p.tubo([[Vector3(-.021, .253, .008), .004, .007, ACERO, A], [Vector3(-.022, .243, .024), .004, .005, ACERO, A], [Vector3(-.021, .25, .038), .004, .006, ACERO, A], [Vector3(-.02, .262, .041), .004, .005, ACERO, A]], 6)
	p.caja(Vector3(.009, .006, .024), Vector3(-.02, .287, .036), ACERO, A, Vector3(.3, 0, 0))
	p.tubo([[Vector3(0, .185, -.02), .0055, .0025, ORO, A], [Vector3(0, .23, -.038), .0055, .0025, ORO, A], [Vector3(0, .275, -.019), .0055, .0025, ORO, A]], 6)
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
	# La empuñadura llena el puño: panzuda en el medio, y el pomo la cierra atrás
	p.tubo([[Vector3(0, -.068, -.002), .0112, .012, NEGRO, A], [Vector3(0, -.03, 0), .0125, .0135, NEGRO, A], [Vector3(0, .025, 0), .011, .012, NEGRO, A]], 8, false)
	p.filo = .9
	p.tubo([[Vector3(0, -.082, -.002), .008, .009, ORO, A], [Vector3(0, -.077, -.002), .0145, .0155, ORO, A], [Vector3(0, -.066, -.002), .0135, .0145, ORO, A]], 8)
	p.filo = 0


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
