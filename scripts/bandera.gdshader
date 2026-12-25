shader_type canvas_item;
// Bandera flameando, dibujada acá mismo. realista = 0: celeste, blanco y celeste, sin sol (el sol se agregó en 1818).
// realista = 1: cruz de Borgoña, la que llevaban las tropas del rey.
uniform bool realista = false;
uniform float proporcion = 1.5;

float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// El paño ocupa el 70 % del alto; el resto es lugar para que flamee
	float x = UV.x / .96;
	float t = TIME * 2.6;
	float a = x * 7.5 - t + UV.y * 1.3;
	float onda = sin(a) * .6 + sin(a * 1.7 + 1.0) * .25;
	float y = (UV.y - .15 - onda * .075 * smoothstep(0.0, .5, x) - x * .04) / .7;
	float borde = .985 + .012 * sin(y * 9.0 + t);
	float dentro = smoothstep(0.0, .008, y) * smoothstep(1.0, .992, y) * smoothstep(borde, borde - .006, x) * step(0.0, x);
	vec3 c;
	if (realista) {
		c = vec3(.90, .86, .76);
		vec2 q = vec2((x - .5) * proporcion, y - .5);
		vec2 d = normalize(vec2(proporcion, 1.0));
		for (int i = 0; i < 2; i++) {
			vec2 e = i == 0 ? d : vec2(d.x, -d.y);
			float l = dot(q, e), n = dot(q, vec2(-e.y, e.x));
			// Troncos con los nudos de las ramas podadas, alternados a cada lado
			float nudo = step(.62, fract(l * 7.0 + (n > 0.0 ? 0.0 : .5)));
			float ancho = .042 + .034 * nudo;
			c = mix(c, vec3(.62, .09, .07), smoothstep(ancho + .004, ancho - .004, abs(n)) * step(abs(l), .56 * length(vec2(proporcion, 1.0)) * .92));
		}
	} else {
		float f = abs(y - .5) * 6.0;
		c = mix(vec3(1.0, .99, .95), vec3(.43, .69, .90), smoothstep(.985, 1.015, f));
	}
	float luz = cos(a) * .6 + cos(a * 1.7 + 1.0) * .42;
	c *= .80 + .24 * luz * smoothstep(0.0, .35, x);
	c *= .86 + .2 * ruido(vec2(x * 5.0, y * 4.0));
	c *= .95 + .07 * ruido(vec2(x * 260.0, y * 170.0));
	c *= vec3(1.0, .93, .82);
	COLOR = vec4(c, dentro * COLOR.a);
}
