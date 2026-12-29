extends SceneTree
## Los minijuegos dentro de la campaña: aparecen donde tienen que aparecer, dejan lo que dicen y vuelven al mapa.
## godot --path . --script res://pruebas/prueba_aventuras.gd -- [carpeta para fotos]
const Campania := preload("res://scripts/campania.gd")
const Base := preload("res://minijuegos/base.gd")
var mapa: Node
var fallas := 0
var carpeta := ""
var juega := false  # con los jugadores automáticos, en vez de «Resolver solo»


func ve(que: String, bien: bool, dato: Variant = "") -> void:
	if not bien: fallas += 1
	print("%s %s %s" % ["ok   " if bien else "FALLA", que, dato])


func cuadros(n: int) -> void:
	for i in n: await process_frame


func boton(donde: Node, t: String) -> Button:
	for b: Button in donde.find_children("*", "Button", true, false):
		if b.text.begins_with(t) and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion(): return b
	return null


func foto(n: String) -> void:
	if carpeta == "": return
	await cuadros(25)
	RenderingServer.render_loop_enabled = true  # el resto no se dibuja: necesita --fixed-fps
	for i in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [carpeta, n], .9)
	RenderingServer.render_loop_enabled = false


## Aprieta el botón del cartel, resuelve solo (gana o pierde) y vuelve.
func pasa(t: String, gana: bool) -> void:
	var b := boton(mapa.ui, t)
	ve("está el botón «%s»" % t, b != null)
	if b == null: return
	b.pressed.emit()
	var j: Node = null
	for i in 600:
		await process_frame
		for n in root.get_children():
			if n is Base: j = n
		if j and j.panel: break
	ve("  se abre", j != null and j.panel != null)
	if j == null: return
	await foto(t.to_lower().replace(" ", "_") + "_intro")
	j.campania.solo = 1.0 if gana else 0.0
	ve("  el mapa queda tapado", not mapa.ui.visible and not mapa.can_process())
	if juega:
		boton(j, "Jugar").pressed.emit()
		var bot: Object = load("res://pruebas/bots_minijuegos.gd").new()
		var cual: String = j.get_script().resource_path.get_file().get_basename()
		var n := 0
		while (not j.panel or j.jugando) and n < 60 * 260:
			await process_frame
			n += 1
			if j.jugando: bot.call(cual, j, 1 / 60.0)
		ve("  se jugó hasta el final", j.panel != null and not j.solo, "%s, %d s, %s %s" % [cual, n / 60, "ganó" if j.gano_ else "perdió", j.logro])
	else:
		boton(j, "Resolver solo").pressed.emit()
	await cuadros(3)
	await foto(t.to_lower().replace(" ", "_") + ("_gana" if gana else "_pierde"))
	boton(j, "Seguir").pressed.emit()
	await cuadros(12)
	ve("  vuelve al mapa", mapa.ui.visible and mapa.can_process() and not is_instance_valid(j))


func encuentro(ev: Dictionary) -> Dictionary:
	Campania.e.animo = 0
	Campania.e.expedicion = {zona = "territorio", dias = 1, avisado = false}
	Campania.viaje = {desde = Campania.e.lugar, hasta = Campania.e.lugar, dias = 2, terreno = "lomas", evento = ev}
	Campania.e.pendiente = Campania.viaje.duplicate(true)
	mapa.viajando = true
	mapa._evento(ev)
	return ev


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a and a[0] != "-": carpeta = a[0]
	if carpeta: RenderingServer.render_loop_enabled = false
	seed(3)
	Campania.ARCHIVO = "user://aventuras.sav"
	Campania.nueva("normal", "Prueba")
	Campania.dado.seed = 4
	var e := Campania.e
	e.ejercito = [{tipo = "G", hombres = 20, cat = 1, exp = 0.0}, {tipo = "I", hombres = 50, cat = 1, exp = 0.0}, {tipo = "F", hombres = 40, cat = 1, exp = 0.0}, {tipo = "A", hombres = 12, cat = 1, exp = 0.0}]
	Campania.Leales.repartir(e)
	e.plata = 300
	e.jefe = "Güemes"; e.grado = 1
	e.red.ofrecida = true
	mapa = load("res://escenas/campania.tscn").instantiate()
	root.add_child.call_deferred(mapa)
	await cuadros(30)
	mapa.ui.cerrar_cartel() if mapa.ui.has_method("cerrar_cartel") else null

	var modos := {"gana": [true], "pierde": [false], "juega": [true]}
	juega = a.size() > 1 and a[1] == "juega"
	for gana: bool in modos.get(a[1] if a.size() > 1 else "", [true, false]):
		print("--- ", "ganando" if gana else "perdiendo")
		var ev := encuentro({clase = "ejercito", k = 1.0, hombres = 150, avistado = true, jefe = "Olañeta"})
		await foto("jefe")
		await pasa("Retarlo a duelo", gana)
		ve("  duelo: moral", Campania.e.animo == (0 if gana else -1) and ev.get("desanimados", false) == gana)
		ve("  no se puede repetir", boton(mapa.ui, "Retarlo") == null and boton(mapa.ui, "Atacar") != null)
		ve("  queda guardado", "duelo" in Campania.e.pendiente.evento.hecho)
		Campania.preparar_pelea()
		ve("  la batalla lo lee", Campania.pelea.moral == (0 if gana else 1) and Campania.pelea.animo == (0 if gana else -1), [Campania.pelea.moral, Campania.pelea.animo])

		var plata: int = e.plata
		var gente: Array = e.ejercito.map(func(f): return f.hombres)
		for f: Dictionary in e.ejercito: f.hombres = 5
		ev = encuentro({clase = "bandidos", k = 1.0, hombres = 30})
		await foto("bandidos")
		await pasa("Retar al cabecilla", gana)
		ve("  bandidos: plata", e.plata > plata if gana else e.plata == plata, [plata, e.plata])
		ve("  y sigue", not Campania.e.has("pendiente") if gana else boton(mapa.ui, "Pelear") != null)

		for i in gente.size(): e.ejercito[i].hombres = gente[i]
		plata = e.plata
		ev = encuentro({clase = "campamento", k = 1.0, hombres = 80})
		await foto("campamento")
		await pasa("Golpe de mano", gana)
		Campania.preparar_pelea()
		ve("  golpe", (e.plata > plata and Campania.pelea.descuidados) if gana else (not Campania.pelea.descuidados and Campania.pelea.moral == 1))

		ev = encuentro({clase = "ejercito", k = 1.0, hombres = 160, avistado = false, jefe = ""})
		await foto("ejercito")
		await pasa("Esperar la carga", gana)
		ve("  carga", ev.hombres < 160 if gana else e.ejercito.any(func(f): return f.get("fuera", 0) > 0), ev.hombres)
		var antes: int = Campania.en_pie()
		await pasa("Retirarse cubriendo", gana)
		ve("  retirada", Campania.en_pie() < antes, [antes, Campania.en_pie()])
		for i in 400:
			await process_frame
			if Campania.e.expedicion.is_empty(): break
		ve("  volvió", Campania.e.expedicion.is_empty())
		mapa.viajando = true

		ev = encuentro({clase = "ejercito", k = 1.0, hombres = 160, avistado = true, socorro = true, jefe = ""})
		await pasa("Cortarles el río", gana)
		ve("  socorro", (ev.hombres == 120) == gana, ev.hombres)

		var l := ""
		for k: String in e.ciudades:
			if not Campania.propia(k): l = k
		var c: Dictionary = e.ciudades[l]
		c.guarnicion = 80; c.barricada = 2
		e.expedicion = {zona = "conquista", dias = 3, avisado = false, objetivo = l, sitiando = 0, camino = 0, llego = true, intimada = false}
		Campania.viaje = {}
		for f: Dictionary in e.ejercito: f.hombres = maxi(f.hombres, 12)
		if not e.ejercito.any(func(f): return f.tipo == "A"): e.ejercito.append({tipo = "A", hombres = 12, cat = 1, exp = 0.0}); Campania.Leales.repartir(e)
		mapa._frente()
		await cuadros(5)
		await foto("puertas")
		await pasa("Entrar a espiar", gana)
		ve("  adentro", (e.expedicion.get("espias", false) and c.barricada == 1) if gana else c.guarnicion == 90, [c.guarnicion, c.barricada])
		await pasa("Apuntar los cañones", gana)
		ve("  cañones", c.barricada == 0 if gana else c.barricada == 2, [c.guarnicion, c.barricada])
		ve("  no se repiten", boton(mapa.ui, "Apuntar") == null and boton(mapa.ui, "Entrar a esp") == null and boton(mapa.ui, "Asaltar") != null)
		e.expedicion.clavado = true
		Campania.asaltar()
		ve("  sin cañones en el asalto", not Campania.rivales_de(Campania.viaje.evento).any(func(f): return f.tipo == "A"))
		e.expedicion = {}
		Campania.viaje = {}
		mapa.viajando = false

		plata = e.plata
		mapa._fogon(true)
		await cuadros(5)
		await foto("fogon")
		await pasa("Jugar un truco", gana)
		ve("  truco", e.plata == plata + (25 if gana else -10), [plata, e.plata])
		ve("  una vez por noche", boton(mapa.ui, "Jugar un truco") == null and boton(mapa.ui, "Dormir") != null)

		e.rencor["Valdés"] = {perdio = 1, gano = 0, con = "I", lugar = "Jujuy", dia = 0, canje = false, libre = 0, ultima = "perdio"}
		e.jefes = {"Valdés": 1}
		e.noticias.clear()
		Campania.novedad = {titulo = "Victoria", texto = "Prueba.", como = "gana", jefe = "Valdés", veces = 1}
		mapa._novedad()
		await cuadros(5)
		await foto("escapa")
		await pasa("Perseguirlo", gana)
		ve("  prisionero", (e.jefes["Valdés"] == 2 and e.noticias.size() == 1 and e.rencor["Valdés"].libre > e.dia) == gana)
		ve("  sigue el parte", boton(mapa.ui, "Seguir") != null)
		e.noticias.clear()
	print("%d fallas" % fallas)
	quit()
