extends SceneTree
## Prueba las cuentas de los sitios, socorros, defensas y conquistas, y mide la guerra.
## godot --headless --path . --script res://pruebas/prueba_guerra.gd -- [partidas de un año sin jugador]
const Campania := preload("res://scripts/campania.gd")
const Reglas := preload("res://scripts/reglas.gd")
const A_TUPIZA := 20  # el camino de Suipacha a Tupiza
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func partida(lugar := "humahuaca") -> Dictionary:
	Campania.nueva("normal")
	var e := Campania.e
	e.red.ofrecida = true; e.jefe = "Güemes"; e.grado = 1; e.lugar = lugar; e.ataque = 99999; e.plata = 2000
	e.contrato = {jefe = "Güemes", victorias = 0, vence = 9999}
	e.ejercito = [{tipo = "G", hombres = 20, cat = 1, exp = 3.0}, {tipo = "I", hombres = 40, cat = 1, exp = 3.0}, {tipo = "F", hombres = 25, cat = 1, exp = 3.0}, {tipo = "C", hombres = 25, cat = 1, exp = 3.0}, {tipo = "A", hombres = 10, cat = 1, exp = 3.0}]
	return e


## Con las aldeas del camino ya tomadas, a un día de Tupiza.
func frente_a_tupiza() -> Dictionary:
	var e := partida("suipacha")
	for k in ["yavi", "suipacha"]: e.ciudades[k].bando = 0
	return e


func sitiar(l: String, n: int, dias := 10) -> void:
	Campania.e.sitio = {lugar = l, hombres = n, vence = Campania.e.dia + dias}


## caen: hombres que pierde cada ficha.
func filas(caen := 0) -> Array:
	return Campania.pelea.propias.map(func(f): return {pie = f.hombres - mini(caen, f.hombres), huidos = 0, caidos = mini(caen, f.hombres)})


func _init() -> void:
	Campania.dado.seed = 4
	Campania.ARCHIVO = "user://prueba-guerra.sav"
	mapa()
	aldeas()
	defensas()
	socorros()
	conquistas()
	pasa_solo()
	bordes()
	print("Guerra: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	var args := OS.get_cmdline_user_args()
	if args: medir(int(args[0]))
	quit(1 if fallas else 0)


func mapa() -> void:
	partida()
	var z := {}
	for k: String in Campania.LUGARES: z[k] = Campania.zona(k)
	ok([z.humahuaca, z.oran, z.jujuy, z.salta, z.metan, z.tucuman] == ["frontera", "frontera", "cercana", "cercana", "retaguardia", "retaguardia"], "zonas del comienzo: %s" % z)
	ok(Campania.salidas("humahuaca").size() == 2 and Campania.frentes("humahuaca")[0][1] == "yavi", "salidas y frentes")
	for k in ["yavi", "suipacha", "tupiza", "padcaya", "sanlorenzo", "tarija"]: Campania._tomar(k)
	ok(Campania.zona("humahuaca") == "cercana" and Campania.zona("tupiza") == "frontera", "las zonas se corren al norte")
	Campania._tomar("potosi")
	ok(Campania.zona("potosi") == "frontera" and Campania.leer_noticia().clase == "potosi", "Potosí sigue siendo frontera")
	# Los generales se mudan si cae su base
	partida("tucuman")
	Campania._cae("salta", 150)
	ok(Campania.sede("Güemes") == "jujuy" and Campania.general_en("jujuy") == "Güemes" and Campania.base() == "jujuy", "Güemes se muda a " + Campania.sede("Güemes"))
	ok(not Campania.e.perdida, "todavía queda Tucumán")
	Campania._cae("tucuman", 150)
	ok(Campania.e.perdida, "sin bases se pierde")
	# Partidas guardadas de antes de los asedios
	var e := partida()
	for k in ["ciudades", "sitio", "ataque", "noticias", "espiado", "perdida", "columna"]: e.erase(k)
	for k in ["tupiza", "tarija", "potosi"]: e.voluntarios.erase(k)
	e.dia = 70
	Campania.guardar()
	ok(Campania.cargar() and Campania.e.ciudades.size() == 23 and Campania.e.voluntarios.has("tupiza") and Campania.e.ataque == 110, "partida anterior a los asedios")


func aldeas() -> void:
	# Cada camino viejo cortado por aldeas lleva los mismos días y la misma chance de que pase algo
	for x: Array in [[["purmamarca", "jujuy"], ["tilcara", "purmamarca"], 2], [["metan", "rosario"], ["rosario", "trancas"], ["trancas", "tucuman"], 3],
			[["salta", "camposanto"], ["camposanto", "metan"], 3], [["humahuaca", "yavi"], ["yavi", "suipacha"], ["suipacha", "tupiza"], 4],
			[["oran", "padcaya"], ["padcaya", "tarija"], 4], [["tupiza", "sanlorenzo"], ["sanlorenzo", "tarija"], 3], [["tupiza", "cotagaita"], ["cotagaita", "vitichi"], ["vitichi", "potosi"], 5]]:
		var dias := 0
		var nada := 1.0
		for t: Array in x.slice(0, -1):
			for i in Campania.CAMINOS.size():
				if t == [Campania.CAMINOS[i].a, Campania.CAMINOS[i].b]:
					dias += Campania.CAMINOS[i].dias
					nada *= 1 - Campania.chance_en(i, "frontera")
		ok(dias == x[-1] and absf(1 - nada - Campania.EVENTO.frontera) < .01, "el camino por %s: %d días, chance %.2f" % [x[0], dias, 1 - nada])
	# Toda aldea depende de un lugar que ya estaba
	for k: String in Campania.LUGARES:
		var l: Dictionary = Campania.LUGARES[k]
		if l.has("aldea"):
			ok(not l.ciudad and not Campania.LUGARES[l.sigue].has("aldea") and Campania.LUGARES[l.sigue].has("realista") == l.has("realista"), "aldea: " + k)
	# En una partida de antes, las aldeas son del bando del lugar del que dependen
	var e := partida()
	e.ciudades.tupiza.bando = 0
	e.ciudades.jujuy.bando = 1
	for k in ["ciudades", "voluntarios"]:
		for a in Campania.LUGARES.keys().filter(func(q): return Campania.LUGARES[q].has("aldea")): e[k].erase(a)
	Campania.guardar()
	ok(Campania.cargar() and Campania.LUGARES.keys().all(func(q): return not Campania.LUGARES[q].has("aldea") or Campania.propia(q) == Campania.propia(Campania.LUGARES[q].sigue)), "las aldeas de una partida vieja")
	ok(Campania.e.voluntarios.has("yavi"), "voluntarios de una aldea en una partida vieja")
	# Tomar una paga menos, y cuenta para el contrato si la defienden 80 o más
	for n in [50, 90]:
		e = partida()
		e.ciudades.yavi.guarnicion = n
		Campania.salir_conquista(8)
		Campania.viaje.evento = {}
		Campania.plantarse()
		ok(e.expedicion.objetivo == "yavi" and e.dia == 2, "marcha a Yavi: %d" % e.dia)
		Campania.asaltar()
		var plata: int = e.plata
		Campania.preparar_pelea()
		Campania.cerrar_pelea("gana", filas(), false, 0)
		ok(Campania.propia("yavi") and e.lugar == "yavi" and e.plata == plata + 150 + 3 * n and e.contrato.victorias == int(n >= 80), "Yavi con %d: %d pesos" % [n, e.plata - plata])
	# Perder una aldea no cuenta como haber perdido una ciudad
	partida("tucuman")
	Campania._cae("purmamarca", 40)
	ok(not Campania.propia("purmamarca") and Campania.ocupados().is_empty() and not Campania.e.perdida, "cae una aldea")


func defensas() -> void:
	var e := partida()
	Campania.defender("barricada"); Campania.defender("canon"); Campania.defender("viveres"); Campania.defender("milicia")
	var c: Dictionary = e.ciudades.humahuaca
	ok(e.plata == 2000 - 60 - 250 - 80 - 40 and c.barricada == 1 and c.guarnicion == 90, "gastar en defensas: %d %s" % [e.plata, c])
	ok(Campania.traba_defensa("canon") != "" and Campania.traba_defensa("viveres") != "" and Campania.defensores("humahuaca") == 130, "topes")
	for i in 20: Campania.defender("milicia")
	ok(c.guarnicion == 160, "tope de milicianos")
	# El sitio empieza donde superan a los defensores; con la tropa adentro, no se animan
	e.ataque = 0
	Campania.pasar(1, true)
	ok(e.sitio.lugar == "oran" and e.noticias.size() == 1 and e.sitio.vence == e.dia + 10, "sitian Orán: %s" % e.sitio)
	# Defender: ellos primero, con los vecinos, y los días se cortan en el asalto
	e = partida()
	e.ciudades.humahuaca.barricada = 2
	e.ciudades.humahuaca.canon = 1
	sitiar("humahuaca", 180, 2)
	ok(Campania.salidas("humahuaca").size() == 2 and Campania.zonas_de_expedicion() == [] and Campania.traba_conquista() != "", "sitiado no se sale")
	Campania.descansar()
	ok(e.dia == 2 and Campania.asalto_hoy(), "el asalto corta el descanso")
	Campania.enfrentar_sitio("defensa")
	Campania.preparar_pelea()
	var p := Campania.pelea
	ok(p.propias.size() == 8 and p.indices.size() == 5 and p.aguante == Reglas.ASALTO and p.campo.defiende == 0 and p.titulo == "Defensa de Humahuaca", "defensa: %s" % [p.propias])
	Reglas.usar_campo(p.campo)
	var est := Reglas.new()
	est.armar(p)
	ok(est.fichas.all(func(f): return Reglas.en_ciudad(f.pos) == (f.bando == 0)), "cada uno en su lugar")
	Campania.cerrar_pelea("gana", filas(4), true, 90)
	ok(e.sitio.is_empty() and e.lugar == "humahuaca" and e.contrato.victorias == 1 and e.ataque > e.dia, "resistió")
	ok(e.ciudades.humahuaca.guarnicion == 76 and Campania.hombres() == 110, "bajas de vecinos y propias: %d %d" % [e.ciudades.humahuaca.guarnicion, Campania.hombres()])
	# Perder la defensa
	for como in ["pierde", "retirada"]:
		e = partida()
		sitiar("humahuaca", 180, 0)
		Campania.enfrentar_sitio("defensa")
		Campania.preparar_pelea()
		Campania.cerrar_pelea(como, filas(10), false, 130)
		ok(not Campania.propia("humahuaca") and e.ciudades.humahuaca.guarnicion == 130 and e.lugar == ("salta" if como == "pierde" else "tilcara"), "cae y va a " + e.lugar)
		ok(e.noticias[-1].clase == "cayo" and "Tilcara" in Campania.novedad.texto if como == "retirada" else true, "texto: " + Campania.novedad.texto)


func socorros() -> void:
	var e := partida("tilcara")
	sitiar("humahuaca", 60, 5)
	Campania.salir(0)
	ok(Campania.viaje.hasta == "humahuaca", "se puede ir a socorrer")
	Campania.viaje.evento = {}
	Campania.acercarse()
	Campania.enfrentar_sitio("sitio")
	ok(Campania.cuenta(Campania.viaje.evento), "un socorro cuenta aunque sean menos de 80")
	Campania.preparar_pelea()
	ok(not Campania.pelea.campo.has("ciudad") and Campania.pelea.aguante == 0, "socorro en campo abierto")
	Campania.cerrar_pelea("gana", filas(), false, 20)
	ok(e.lugar == "humahuaca" and e.sitio.is_empty() and e.dia == 1 and e.contrato.victorias == 1, "socorrida")
	# Retirarse vuelve al origen y les deja las bajas
	e = partida("tilcara")
	sitiar("humahuaca", 180, 5)
	Campania.salir(0)
	Campania.acercarse()
	Campania.enfrentar_sitio("sitio")
	Campania.preparar_pelea()
	Campania.cerrar_pelea("retirada", filas(2), false, 140)
	ok(e.lugar == "tilcara" and e.sitio.hombres == 140 and e.dia == 2, "retirada del socorro: %s día %d" % [e.lugar, e.dia])
	# Llegar tarde: si cayó, se queda donde estaba
	e = partida("oran")
	sitiar("humahuaca", 900, 2)
	e.ciudades.humahuaca.guarnicion = 1
	Campania.dado.seed = 1
	Campania.salir(5)
	Campania.acercarse()
	Campania.llegar()
	ok(Campania.propia(e.lugar), "nunca queda en una ciudad realista: " + e.lugar)
	# De expedición mientras cae la ciudad de donde salió
	e = partida()
	Campania.salir_expedicion("territorio")
	Campania._cae("humahuaca", 150)
	ok(Campania.refugio(e.lugar) == "tilcara", "refugio")
	Campania.volver()
	ok(e.lugar == "tilcara", "vuelve a " + e.lugar)


func conquistas() -> void:
	var e := frente_a_tupiza()
	var i := Campania.informe("tupiza")
	ok(i[0] <= 170 and i[1] >= 170 and i[0] < i[1], "informe %s" % [i])
	Campania.salir_conquista(A_TUPIZA)
	ok(e.expedicion.objetivo == "tupiza" and Campania.viaje.hasta == "suipacha", "marcha")
	# Una pelea en el camino no corta la marcha
	Campania.viaje.evento = {clase = "patrulla", k = 1.0, hombres = 90}
	Campania.preparar_pelea()
	Campania.cerrar_pelea("gana", filas(2))
	ok(e.expedicion.objetivo == "tupiza" and e.contrato.victorias == 1, "sigue la marcha")
	Campania.plantarse(); Campania.plantarse()
	ok(e.dia == 1, "la marcha lleva 1 día una sola vez: %d" % e.dia)
	Campania.pagar_espias()
	ok(Campania.informe("tupiza") == [170, 170], "espías")
	var plata: int = e.plata
	var antes: int = e.ciudades.tupiza.guarnicion
	for k in 2: Campania.sitiar()
	ok(e.plata == plata - 2 * 115 or e.plata == plata - 2 * 120, "costo del sitio: %d" % (plata - e.plata))
	ok(e.ciudades.tupiza.guarnicion < antes * .75 and e.ciudades.tupiza.barricada == 0 and e.dia == 11, "el hambre: %d" % e.ciudades.tupiza.guarnicion)
	ok(Campania.traba_intimar() == "Hace falta tener el doble de hombres", "intimar")
	Campania._frente_a_la_ciudad()
	Campania.asaltar()
	Campania.preparar_pelea()
	ok(Campania.pelea.moral == 0 and Campania.pelea.campo.defiende == 1 and Campania.pelea.aguante == 0, "asalto")
	plata = e.plata
	var n: int = e.ciudades.tupiza.guarnicion
	Campania.cerrar_pelea("gana", filas(), false, 0)
	ok(Campania.propia("tupiza") and e.lugar == "tupiza" and e.expedicion.is_empty() and e.plata == plata + 500 + 3 * n and e.ciudades.tupiza.guarnicion == 60, "conquista: %d" % (e.plata - plata))
	ok(e.contrato.victorias == 2 and Campania.salidas("tupiza").size() == 1 and Campania.frentes("tupiza").size() == 2, "cuenta para el contrato")
	Campania.pasar(30)
	ok(e.ciudades.tupiza.guarnicion == 100, "guarnición a los 30 días: %d" % e.ciudades.tupiza.guarnicion)
	# Si fracasa, la guarnición queda golpeada y se recupera
	e = frente_a_tupiza()
	Campania.salir_conquista(A_TUPIZA)
	Campania.plantarse()
	Campania.asaltar()
	Campania.preparar_pelea()
	Campania.cerrar_pelea("retirada", filas(5), false, 100)
	ok(e.lugar == "suipacha" and e.ciudades.tupiza.guarnicion == 105 and e.expedicion.is_empty(), "retirada del asalto: %d" % e.ciudades.tupiza.guarnicion)
	# Rendición
	var si := 0
	for s in 200:
		e = frente_a_tupiza()
		Campania.salir_conquista(A_TUPIZA)
		Campania.plantarse()
		e.expedicion.sitiando = 10
		e.ciudades.tupiza.guarnicion = 40
		plata = e.plata
		if Campania.intimar():
			si += 1
			ok(e.plata == plata + 500 and e.lugar == "tupiza" and Campania.propia("tupiza") and e.contrato.victorias == 1, "rendición")
		else:
			ok(Campania.traba_intimar() != "", "una sola vez")
	ok(si > 90 and si < 150, "se rinden %d de 200" % si)
	# La columna que viene a romper el sitio
	var vienen := 0
	for s in 200:
		e = frente_a_tupiza()
		Campania.salir_conquista(A_TUPIZA)
		Campania.plantarse()
		Campania.sitiar()
		if Campania.viaje.evento:
			vienen += 1
			Campania.preparar_pelea(s % 2 == 0)
			Campania.cerrar_pelea("gana", filas())
			ok(e.expedicion.objetivo == "tupiza" and e.expedicion.llego, "después del socorro sigue el sitio")
	ok(vienen > 20 and vienen < 60, "socorros realistas: %d" % vienen)


## Los casos raros que encontró la revisión.
func bordes() -> void:
	# Salir a romper el cerco: una vez por día, y al retirarse se vuelve adentro
	var e := partida("humahuaca")
	sitiar("humahuaca", 180)
	Campania.enfrentar_sitio("sitio")
	Campania.preparar_pelea()
	Campania.cerrar_pelea("retirada", filas(1), false, 170)
	ok(e.lugar == "humahuaca" and e.sitio.hombres == 170 and Campania.traba_salida() != "", "una salida por día")
	Campania.pasar(1)
	ok(Campania.traba_salida() == "", "mañana puede salir de nuevo")
	# Perder un socorro cuesta el camino de vuelta
	e = partida("salta")
	sitiar("jujuy", 180)
	Campania.viaje = {desde = "salta", hasta = "jujuy", camino = 2, dias = 2, terreno = "lomas", evento = {}}
	Campania.acercarse()
	Campania.enfrentar_sitio("sitio")
	Campania.preparar_pelea()
	var dia: int = e.dia
	Campania.cerrar_pelea("pierde", filas(5), false, 150)
	ok(e.lugar == "salta" and e.dia == dia + 2, "socorro perdido: %s, %d días" % [e.lugar, e.dia - dia])
	# Cae la ciudad del propio general
	e = partida("salta")
	sitiar("salta", 300, 0)
	Campania.enfrentar_sitio("defensa")
	Campania.preparar_pelea()
	dia = e.dia
	Campania.cerrar_pelea("pierde", filas(5), false, 200)
	ok(not Campania.propia("salta") and e.lugar != "salta" and Campania.propia(e.lugar) and e.dia > dia, "cae la base: %s" % e.lugar)
	# Una pelea en el camino no mete a la tropa en la ciudad sitiada
	e = partida("tilcara")
	sitiar("humahuaca", 180)
	var c: int = Campania.caminos_de("tilcara").filter(func(x): return x[1] == "humahuaca")[0][0]
	Campania.salir(c)
	Campania.viaje.evento = {clase = "bandidos", k = .5, hombres = 15}
	Campania.preparar_pelea()
	Campania.cerrar_pelea("gana", filas())
	ok(Campania.viaje.get("hasta") == "humahuaca" and Campania.viaje.dias == 0 and Campania.viaje.vuelta == 1 and e.lugar == "tilcara", "queda frente al cerco")
	Campania.enfrentar_sitio("sitio")
	Campania.preparar_pelea()
	Campania.cerrar_pelea("retirada", filas(), false, 150)
	ok(e.lugar == "tilcara" and e.sitio.hombres == 150, "se retira al camino")
	# De vuelta de una expedición, retirarse tampoco mete adentro
	e = partida("humahuaca")
	sitiar("humahuaca", 180)
	Campania.viaje = {desde = "humahuaca", hasta = "humahuaca", dias = 2, terreno = "quebrada", evento = {}}
	Campania.acercarse()
	Campania.enfrentar_sitio("sitio")
	Campania.preparar_pelea()
	Campania.cerrar_pelea("retirada", filas(), false, 150)
	ok(e.lugar != "humahuaca" and Campania.propia(e.lugar), "expedición y retirada: %s" % e.lugar)
	# El asalto corta el descanso
	e = partida("humahuaca")
	sitiar("humahuaca", 180, 1)
	e.sin_descanso = 50; e.peleas = 6.0
	Campania.descansar()
	ok(e.sin_descanso == 50 and e.peleas == 6.0, "un día no alcanza para descansar")
	# Los generales siempre están en un lugar patriota
	e = partida("tilcara")
	for k in ["jujuy", "oran", "salta"]: e.ciudades[k].bando = 1
	ok(Campania.propia(Campania.sede("Güemes")) and Campania.general_en("tucuman") == "Belgrano", "general desplazado: %s" % Campania.sede("Güemes"))
	# La columna que viene a socorrer sigue viniendo aunque se cargue la partida
	for s in 100:
		e = frente_a_tupiza()
		Campania.salir_conquista(A_TUPIZA)
		Campania.plantarse()
		Campania.sitiar()
		if Campania.viaje.evento: break
	var n: int = Campania.viaje.evento.hombres
	Campania.cargar()
	Campania.plantarse()
	ok(Campania.viaje.evento.get("hombres") == n, "socorro guardado")
	Campania.preparar_pelea()
	Campania.cerrar_pelea("gana", filas())
	Campania.plantarse()
	ok(Campania.viaje.evento.is_empty(), "vencido no vuelve")


func pasa_solo() -> void:
	var caen := 0
	for s in 400:
		var e := partida("tucuman")
		sitiar("humahuaca", 180, 3)
		Campania.pasar(3, true)
		caen += int(not Campania.propia("humahuaca"))
		ok(e.sitio.is_empty() and e.noticias[-1].clase in ["cayo", "resistio"], "se resuelve solo")
	ok(caen > 250 and caen < 310, "caen %d de 400 con 2,25 por defensor" % caen)


## Un año de guerra sin que el jugador haga nada, desde que firma.
func medir(n: int) -> void:
	var sitios := 0; var perdidas := 0; var quedan := {}
	for s in n:
		var e := partida("tucuman")
		Campania.dado.seed = s
		e.ataque = 25
		for d in 360:
			Campania.pasar(1, true)
			if e.dia >= 99999 or Campania.asalto_hoy(): break
			sitios += e.noticias.filter(func(x): return x.clase == "sitio").size()
			e.noticias = []
		perdidas += int(e.perdida)
		var p: int = Campania.LUGARES.keys().filter(func(k): return Campania.propia(k)).size()
		quedan[p] = quedan.get(p, 0) + 1
	print("%d años sin jugador: %.1f sitios por año, %d campañas perdidas, lugares patriotas al final: %s" % [n, sitios / float(n), perdidas, quedan])
