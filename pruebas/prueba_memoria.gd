extends SceneTree
## Prueba lo que la campaña recuerda: promesas, jefes, sargentos, copla, red y banderas.
## godot --headless --path . --script res://pruebas/prueba_memoria.gd
const C := preload("res://scripts/campania.gd")
const L := preload("res://scripts/leales.gd")
const Charlas := preload("res://scripts/charlas.gd")
const Reglas := preload("res://scripts/reglas.gd")
var fallas := 0


func ok(cond: bool, que: String) -> void:
	if not cond:
		fallas += 1
		print("FALLA: ", que)


func partida(lugar := "humahuaca") -> Dictionary:
	C.nueva("normal")
	var e := C.e
	e.jefe = "Güemes"; e.grado = 2; e.lugar = lugar; e.ataque = 99999; e.plata = 2000
	e.contrato = {jefe = "Güemes", victorias = 0, vence = 9999}
	for x in [["I", 40], ["F", 40], ["C", 30]]:
		e.ejercito.append({tipo = x[0], hombres = x[1], cat = 1, exp = 3.0})
	L.repartir(e)
	return e


## Pelea contra un ejército y la cierra. caen: hombres que pierde cada unidad.
func pelear(como: String, jefe := "", caen := 3, n := 160, extra := {}) -> void:
	var e := C.e
	C.viaje = {desde = e.lugar, hasta = e.lugar, dias = 1, terreno = "lomas", evento = {clase = "ejercito", k = 1.0, hombres = n, avistado = true, jefe = jefe}.merged(extra)}
	C.preparar_pelea()
	var filas: Array = C.pelea.propias.map(func(f): return {pie = f.hombres - mini(caen, f.hombres), huidos = 0, caidos = mini(caen, f.hombres), hizo = 30 if f.tipo == "C" else 5, huyeron = 1})
	C.cerrar_pelea(como, filas)


func carteles(titulo: String) -> Array:
	return C.e.noticias.filter(func(n): return n.clase == "cartel" and titulo in n.titulo)


func _init() -> void:
	seed(7)
	C.dado.seed = 7
	var e := partida()
	ok(e.ejercito.all(func(f): return f.sargento.leal and f.has("bandera")), "todas con sargento de los treinta")
	# Una partida vieja, sin nada de esto
	for k in ["sargentos", "leales", "reserva", "perdidas", "palabra", "cumplidas", "rencor", "red", "plan", "copla", "hechos", "animo"]:
		e.erase(k)
	for f in e.ejercito:
		f.erase("sargento"); f.erase("bandera")
	C.guardar(1)
	var d := C._leer(1)
	ok(d.has("red") and d.ejercito.all(func(f): return f.has("sargento")), "una partida vieja abre con sargentos")
	DirAccess.remove_absolute(C.archivo(1))

	# 1. Promesas
	e = partida()
	for x: Dictionary in Charlas.CAMINO:
		for r: Array in x.respuestas:
			if r.size() > 2 and r[2].has("palabra"):
				C.premiar(r[2])
	ok(e.palabra.size() == 7, "siete promesas: %d" % e.palabra.size())
	C.Promesas.al_ganar(e, "bandidos"); C.Promesas.al_ganar(e, "saqueadores")
	ok(carteles("limpio").size() == 1, "mulas")
	C.dado.seed = 1
	for i in 2:
		C.Promesas.al_tomar(e, "yavi")
	ok(carteles("celeste").size() == 1 and carteles("Mariano").size() >= 1, "pueblo y Mariano")
	var m: Dictionary = carteles("Mariano")[0]
	C.responder("mariano", false)
	ok(e.ejercito.any(func(f): return f.sargento.nombre == "Mariano"), "Mariano se queda")
	e.dia += 61
	C.Promesas.pasar_dia(e)
	ok(carteles("ensillar").size() == 1 and carteles("nietos").size() == 1 and carteles("uniformes").size() == 1, "vencen")
	C.responder("uniformes", true)
	e.dia += 60
	C.Promesas.pasar_dia(e)
	ok(e.palabra.is_empty() and e.cumplidas.size() == 7 and e.cumplidas.all(func(x): return x.bien), "todas cumplidas: %s" % [e.cumplidas])

	# 2. Jefes
	e = partida()
	pelear("gana", "Valdés")
	ok(e.rencor["Valdés"].con == "C" and e.rencor["Valdés"].perdio == 1, "se acuerda de la caballería")
	var r := C.rivales_de({clase = "ejercito", hombres = 200, jefe = "Valdés"})
	ok(r.all(func(f): return f.dones == ["contra_C"]), "viene preparado")
	ok("infantería" in C.Jefes.aviso(e, "Valdés"), "lo avisa")
	pelear("pierde", "Valdés", 5)
	ok(C.Jefes.grado(e, "Valdés") == "mariscal de campo" and C.Jefes.de_mas(e, "Valdés") == 20, "asciende")
	pelear("gana", "Valdés")
	ok(carteles("prisionero").size() == 1 and C.Jefes.disponibles(e, C.JEFES).size() == 2, "cae preso")
	var plata: int = e.plata
	C.responder("jefe", ["Valdés", "plata"])
	ok(e.plata == plata + C.Jefes.DINERO and e.rencor["Valdés"].libre == e.dia + C.Jefes.VUELVE, "canje")

	# 9. Banderas
	e = partida()
	for i in 3:
		pelear("gana")
	var con: Array = e.ejercito.filter(func(f): return f.bandera.cintas.size() == 3)
	ok(con.size() >= 1 and carteles("Tres cintas").size() >= 1, "tres cintas")
	var o: Array = carteles("Tres cintas")[0].opciones[0]
	C.responder(o[1], o[2])
	ok(C.e.ejercito.any(func(f): return f.bandera.ventaja == "golpe") and C.e.ejercito.any(func(f): return "bandera_golpe" in C._a_la_batalla(f).dones), "ventaja")
	var filas_antes: int = e.perdidas.size()
	pelear("pierde", "", 99)
	ok(e.perdidas.size() > filas_antes, "se pierden")
	L.repartir(e)
	pelear("gana", "", 1, 200, {bandera = 0})
	ok(e.perdidas.size() < 4 and "Recuperaste" in C.novedad.texto, "vuelve")

	# 3. Leales
	e = partida()
	var s: Dictionary = e.ejercito[1].sargento
	ok(L.dones(e.ejercito[1], e.dia).is_empty(), "sin confianza, nada")
	L.sentarse(s)
	ok(L.dones(e.ejercito[1], e.dia) == [s.genio], "con confianza, su don")
	ok(L.sentarse(s).has("pide"), "pide permiso")
	L.dar_permiso(e, s)
	ok(L.dones(e.ejercito[1], e.dia).is_empty(), "de permiso")
	C.pasar(L.PERMISO)
	ok(s.fuera == 0 and carteles("Volvió").size() == 1, "vuelve")
	L.sentarse(s)
	ok(s.conf == 3 and "sereno" in L.dones(e.ejercito[1], e.dia), "del todo")
	var cae := 0
	for i in 30:
		e = partida()
		pelear("gana", "", 25)
		cae += carteles("Cayó").size()
	ok(cae > 4 and cae < 25, "caen a veces: %d de 30" % cae)
	while carteles("Cayó").is_empty():
		e = partida()
		pelear("gana", "", 25)
	o = carteles("Cayó")[0].opciones[1]
	C.responder(o[1], o[2])
	ok(e.caidos.size() == 1 and e.ejercito.all(func(f): return f.has("sargento")), "cubre la retirada")

	# 6. La red
	e = partida("salta")
	C.Red.poner(e, "yavi"); C.Red.poner(e, "tupiza"); C.Red.poner(e, "jujuy")
	ok(e.red.gente.size() == 3 and e.plata == 1880, "tres informantes")
	e.ataque = e.dia + 40
	for i in 70:
		C.pasar(1)
		while C.e.noticias:
			var n := C.leer_noticia()
			if n.has("opciones"):
				C.responder(n.opciones[i % n.opciones.size()][1], n.opciones[i % n.opciones.size()][2])
	print("Avisos: ", e.red.avisos.map(func(a): return "%s %s" % [a.clase, a.salio]), " quedan ", e.red.gente.keys())
	ok(e.red.avisos.size() >= 5, "mandan avisos")
	for clase in ["guarnicion", "sitio"]:
		ok(e.red.avisos.any(func(a): return a.clase == clase), "de " + clase)

	# 4. Copla
	ok(e.copla.all(func(x): return not "{" in x.verso), "sin llaves")
	for k: String in C.Copla.VERSOS:
		for i in C.Copla.VERSOS[k].size():
			C.Copla.anotar(e, k, "salta", {l = "Salta", s = "Funes", j = "Valdés"})
	ok(e.copla.all(func(x): return not "{" in x.verso) and load("res://scripts/cuaderno.gd").elegidas(e).size() <= C.Copla.MUCHAS, "entra en la imagen")
	print("Memoria: ", "todo bien" if fallas == 0 else "%d fallas" % fallas)
	quit(fallas)
