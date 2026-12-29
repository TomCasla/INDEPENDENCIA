extends SceneTree
## Prueba las categorías: reclutar, ascender, mezclar, la experiencia, los rivales y unir unidades en la batalla.
## godot --headless --path . --script res://pruebas/prueba_categorias.gd -- [batallas]
## Con un número, mide cuánto pesa cada categoría en batallas parejas 7 contra 7.
const Campania := preload("res://scripts/campania.gd")
const Categorias := preload("res://scripts/categorias.gd")
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args:
		for x: Array in [[1, 1], [0, 1], [2, 1], [3, 1], [3, 2]]:
			medir(int(args[0]), x[0], x[1])
		quit()
		return
	Campania.ARCHIVO = "user://prueba-cat-%d.sav" % OS.get_process_id()
	tropa()
	del_general()
	experiencia()
	rivales()
	unir()
	print("Categorías: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	quit(1 if fallas else 0)


func tropa() -> void:
	Campania.nueva("normal")
	var e := Campania.e
	ok(e.ejercito[1].cat == 0 and e.ejercito[2].cat == 0, "se empieza con milicia")
	e.plata = 5000
	ok(Campania.traba_reclutar("I", 10, 1, 2) != "" and Campania.traba_reclutar("I", 10, 1, 1) == "", "profesionales, con general")
	e.grado = 1; e.red.ofrecida = true; e.jefe = "Güemes"; e.lugar = "salta"
	ok(Campania.traba_reclutar("I", 10, 1, 2) == "" and Campania.traba_reclutar("I", 10, 1, 3) != "", "élite, con grado")
	e.grado = 3
	ok(Campania.traba_reclutar("I", 10, 1, 3) == "", "teniente coronel recluta élite")
	e.lugar = "metan"
	ok(Campania.traba_reclutar("I", 10, 1, 2) != "" and Campania.traba_reclutar("I", 10, 1, 1) == "", "profesionales, en las ciudades")
	e.lugar = "salta"
	Campania.formar("I", 3)
	var f: Dictionary = e.ejercito[-1]
	ok(e.plata == 4850 and f.cat == 3 and f.exp == 16.0, "unidad de élite nueva")
	Campania.reclutar(3, 1)
	ok(f.cat == 3 and f.exp < 16.0, "un novato no le saca la categoría")
	Campania.reclutar(3, 5)
	ok(f.cat < 3 and f.hombres == 11, "seis novatos sobre once, sí")
	# Un veterano solo no levanta a una multitud de milicianos
	f = {cat = 0, exp = 0.0}
	Categorias.mezclar(f, 45, 5, 3, 20.0)
	ok(f.cat == 0, "5 de élite no ascienden a 45 milicianos")
	# Aguar de a poco no sirve: la experiencia promedio lo frena
	f = {cat = 3, exp = 16.0}
	for i in 40: Categorias.mezclar(f, 10 + i, 1, 0, 0.0)
	ok(f.cat < 2, "aguada de a uno: %s" % f)
	# Ascender
	e.ejercito[1] = {tipo = "I", hombres = 20, cat = 0, exp = 2.9}
	ok("2,9 de 3" in Campania.traba_ascender(1), "le falta: " + Campania.traba_ascender(1))
	e.ejercito[1].exp = 8.0
	var antes: int = e.plata
	Campania.ascender(1); Campania.ascender(1); Campania.ascender(1)
	ok(e.ejercito[1].cat == 2 and e.plata == antes - 20 * 1 - 20 * 5, "asciende hasta donde le da la experiencia")
	e.plata = 0
	e.ejercito[1].exp = 20.0
	ok(Campania.traba_ascender(1) == "No te alcanza la plata" and Campania.traba_ascender(0) != "", "sin plata no asciende")
	for t: String in Categorias.PRECIO:
		for c in 3:
			ok(Categorias.ascenso(t, c) < Categorias.PRECIO[t][c + 1], "ascender sale menos que reclutar")
	# Los voluntarios van con los menos fogueados
	e.ejercito = [{tipo = "G", hombres = 10, cat = 1, exp = 3.0}, {tipo = "I", hombres = 6, cat = 3, exp = 16.0}, {tipo = "I", hombres = 20, cat = 0, exp = 1.0}]
	Campania.sumar_gente(5)
	ok(e.ejercito[1].hombres == 6 and e.ejercito[2].hombres == 25, "no aguan a los veteranos")
	Campania.dividir(2)
	ok(e.ejercito[2].cat == 0 and e.ejercito[2].exp == e.ejercito[3].exp, "dividir conserva la experiencia")


## La unidad del general asciende como las demás, y una partida de antes la recibe de enlistados.
func del_general() -> void:
	Campania.nueva("normal")
	var e := Campania.e
	ok(Campania.traba_ascender(0) != "", "al empezar no asciende")
	e.ejercito[0].exp = 8.0
	e.plata = 1000
	ok(Campania.traba_ascender(0) == "" and Campania.costo_ascender(0) == 50, "asciende por 5 pesos el hombre")
	Campania.ascender(0)
	var r := Reglas.new()
	var f = r.agregar("G", 0, Vector2i(4, 5), 20, e.ejercito[0].cat)
	ok(e.ejercito[0].cat == 2 and f.choque == 7 and f.defensa == 7 and f.huye == .2, "profesionales: %d y %d" % [f.choque, f.defensa])
	Reglas.montar(f)
	ok(f.choque == 9 and f.defensa == 7 and f.pasos == 3, "a caballo: %d" % f.choque)
	e.ejercito[0].erase("cat"); e.ejercito[0].erase("exp")
	Campania.guardar()
	ok(Campania.cargar() and Campania.e.ejercito[0].cat == 1 and Campania.e.ejercito[0].exp == 3.0 and Campania.e.habilidades == [], "partida de la 0.9.4")
	Campania.e.ejercito[1].hombres = 59
	ok(Campania.en_pie() == 79 and Campania.piden_peaje(), "con 79 piden peaje")
	Campania.e.ejercito[1].hombres = 60
	ok(not Campania.piden_peaje(), "con 80 no se animan")


func experiencia() -> void:
	Campania.nueva("normal")
	var e := Campania.e
	var pelear := func(como: String, n: int, quedan: int, caidos: int):
		Campania.viaje = {desde = "jujuy", hasta = "jujuy", dias = 0, terreno = "lomas", evento = {clase = "bandidos", k = 1.0, hombres = n}}
		Campania.preparar_pelea()
		Campania.cerrar_pelea(como, Campania.pelea.propias.map(func(f): return {pie = f.hombres - caidos, huidos = 0, caidos = caidos}), false, quedan)
	pelear.call("gana", 30, 0, 0)
	ok(e.ejercito[1].exp == 1.0 and e.ejercito[0].exp == 4.0, "ganar da un punto")
	pelear.call("retirada", 30, 30, 0)
	ok(e.ejercito[1].exp == 1.0, "retirarse sin pelear no da nada")
	pelear.call("retirada", 30, 20, 0)
	ok(e.ejercito[1].exp == 1.5, "pelear sin ganar da la mitad")
	pelear.call("gana", 5, 0, 0)
	ok(e.ejercito[1].exp == 2.0, "contra muy pocos, la mitad")
	pelear.call("gana", 80, 0, 0)
	ok(e.ejercito[1].exp == 3.5 and "ascender" in Campania.novedad.texto, "batalla grande, y avisa")
	ok(Campania.cargar() and Campania.e.ejercito[1].exp == 3.5, "se guarda")


func rivales() -> void:
	Campania.nueva("normal")
	var e := Campania.e
	for g in 5:
		e.grado = g
		for clase: String in Campania.RIVALES:
			if clase == "asalto": continue
			for jefe: String in ["", "Olañeta"] if clase in ["ejercito", "sitio", "defensa"] else [""]:
				for n: int in [40, 100, 170, 240, 320]:
					var l: Array = Campania.rivales_de({clase = clase, hombres = n, jefe = jefe}).filter(func(f): return f.tipo != "G")
					var altas := l.filter(func(f): return f.cat >= 2).size()
					var elite := l.filter(func(f): return f.cat == 3).size()
					var que := "%s de %d con grado %d %s" % [clase, n, g, jefe]
					ok(l.all(func(f): return f.has("cat")), "todas con categoría: " + que)
					ok(elite == 0 or jefe != "", "élite solo con un jefe principal: " + que)
					ok(l.size() < 5 or altas * 3 <= l.size() * 2, "mezclado: " + que)
					ok(clase not in ["bandidos", "dispersos", "saqueadores", "caravana"] or altas == 0, "partida chica sin profesionales: " + que)
					ok(clase != "patrulla" or altas <= 2, "patrulla casi sin profesionales: " + que)


## Dos infanterías pegadas y una caballería propia contra una infantería.
func campo(a: int, b: int, cats := [1, 1]) -> Reglas:
	Reglas.usar_campo({guiada = true})
	var e := Reglas.new()
	e.armar({cansados = false, propias = [{tipo = "I", hombres = a, pos = Vector2i(3, 5), cat = cats[0]}, {tipo = "I", hombres = b, pos = Vector2i(4, 5), cat = cats[1]}, {tipo = "C", hombres = 10, pos = Vector2i(5, 5)}],
		rivales = [{tipo = "I", hombres = 30, pos = Vector2i(4, 2)}]})
	e.empezar_turno(0)
	return e


func unir() -> void:
	var valores := func(cat: int) -> Array:
		var f := campo(5, 5, [cat, 1]).fichas[0]
		return [f.choque, f.defensa, f.huye]
	ok(range(4).map(valores) == [[4, 4, .3], [5, 5, .25], [6, 6, .2], [7, 7, .15]], "valores por categoría")
	var e := campo(5, 5)
	var a := e.fichas[0]; var b := e.fichas[1]
	ok(e.puede_unir(a) == [b] and e.puede_unir(e.fichas[2]).is_empty(), "solo con una igual")
	e.unir(a, b)
	ok(e.cantidad(0) == 2 and b.hombres == 10 and b.inicial == 10 and b.ataco and e.alcanzables(b).size() == 1, "unidas, y sin más acciones")
	ok(e.hombres_de(0) == 20 and e.iniciales_de(0) == 20, "nadie se pierde en la suma")
	b.hombres = 7
	ok(e.quedan_de(a)[0] + e.quedan_de(b)[0] == 7 and absi(e.quedan_de(a)[0] - e.quedan_de(b)[0]) <= 1 and e.quedan_de(a)[1], "las bajas se reparten")
	e.fichas.erase(b)
	ok(not e.quedan_de(a)[1] and e.quedan_de(a)[0] + e.quedan_de(b)[0] == 7, "si huye, huyen las dos")
	ok(campo(30, 21).puede_unir(campo(30, 21).fichas[0]).is_empty(), "hasta 50")
	e = campo(5, 5); e.fichas[1].ataco = true
	ok(e.puede_unir(e.fichas[0]).is_empty(), "no con una que ya atacó")
	e = campo(5, 5); e.fichas[0].pos = Vector2i(1, 5)
	ok(e.puede_unir(e.fichas[0]).is_empty(), "tienen que estar pegadas")
	e = campo(20, 20, [3, 1])
	e.unir(e.fichas[0], e.fichas[1])
	ok(e.fichas[0].cat == 2 and e.fichas[0].choque == 6, "calidad promedio")
	# Tres en una, con bajas en el medio: cada hombre sigue siendo de su unidad
	e = campo(10, 10)
	e.fichas[2].tipo = "I"
	var tres := e.fichas.slice(0, 3)
	tres[0].hombres = 8
	e.unir(tres[0], tres[1])
	tres[1].hombres = 9
	e.empezar_turno(0)
	e.unir(tres[1], tres[2])
	ok(tres[2].hombres == 19 and tres.map(func(f): return e.quedan_de(f)[0]).reduce(func(s, x): return s + x) == 19 and e.quedan_de(tres[2])[0] == 10, "tres en una")
	ok(tres[2].inicial == 30, "para huir cuentan los que eran")


## Las dos partes con la misma formación, y toda la tropa propia de una categoría contra otra.
func medir(n: int, mia: int, suya: int) -> void:
	Reglas.usar_valle()
	var gana := 0
	for s in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var e := Reglas.new()
		e.armar({cansados = false,
			propias = Rival.FORMACIONES[(s / 3) % 3].map(func(x): return {tipo = x[0], hombres = Reglas.TIPOS[x[0]].hombres, cat = mia, pos = Vector2i(11 - x[1], 10 - x[2])}),
			rivales = Rival.FORMACIONES[s % 3].map(func(x): return {tipo = x[0], hombres = Reglas.TIPOS[x[0]].hombres, cat = suya, pos = Vector2i(x[1], x[2])})})
		var bando := s % 2
		while e.ganador() < 0 and e.medio_turno < 200:
			e.empezar_turno(bando)
			Rival.jugar_fichas(e, bando, Rival.PLANES.avanzar, rng, rng)
			bando = 1 - bando
		gana += int(e.ganador() == 0)
	print("%s contra %s: gana %d de %d" % [Categorias.TODAS[mia].nombre, Categorias.TODAS[suya].nombre, gana, n])
