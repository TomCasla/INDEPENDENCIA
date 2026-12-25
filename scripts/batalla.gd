extends Node3D
## Lleva la batalla: ubicar, turno del jugador, turno del rival y final.

const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const Escenario := preload("res://scripts/escenario.gd")
const Regimiento := preload("res://scripts/regimiento.gd")
const Interfaz := preload("res://scripts/interfaz.gd")
const Sonidos := preload("res://scripts/sonidos.gd")

const FORMACION := [["C", 1, 9], ["I", 3, 9], ["F", 4, 9], ["F", 6, 9], ["I", 8, 9], ["G", 5, 10], ["A", 7, 10]]
const INTRO := "Enero de 1816. El ejército se retira hacia el sur y la orden es no detenerse. Pero una columna realista baja por el valle, y detrás de usted está Salta. Coronel, sus hombres esperan."
const FINALES := {
	"gana": ["Victoria", "La columna realista se desbandó. Salta festeja, pero el mando no perdona: usted desobedeció una orden. Le quitan el grado y el regimiento."],
	"pierde": ["Derrota", "El regimiento quedó deshecho en el valle. El mando busca un culpable, y usted había desobedecido la orden. Le quitan el grado."],
	"retirada": ["Retirada", "Salvó a sus hombres, pero ya era tarde para explicaciones. Había desobedecido la orden. Le quitan el grado y el regimiento."],
}
const AYUDA := "[b]Tu turno:[/b] clic en una ficha tuya, clic en una casilla verde para moverla y clic en un enemigo marcado en rojo para atacarlo. Podés usar todas tus fichas, algunas o ninguna.
[b]Hacia dónde mira importa:[/b] la flecha del suelo es el frente. De costado se hacen 50 % más de bajas y por la espalda, el doble. Al moverse, cada ficha queda mirando al enemigo más cercano; con clic derecho en una casilla la hacés mirar hacia ahí.
[b]Terreno:[/b] desde la loma se pega más, el bosque frena y cubre de los disparos, y las rocas no se pisan.
[b]Cámara:[/b] rueda para acercar, flechas o WASD para mover, botón del medio para girar.
[b]Teclas:[/b] G gira la ficha, Z deshace un movimiento, Enter termina el turno, Espacio acelera al rival, M apaga el sonido, F11 cambia pantalla completa."

var est: Reglas
var fase := "menu"  # menu, ubicar, jugador, rival, fin
var ocupado := false
var nivel := "normal"
var elegida: Reglas.Ficha
var alcanza := {}
var deshacer: Array[Dictionary] = []
var regs := {}
var etqs := {}
var azar := RandomNumberGenerator.new()
var partida := 0
var ui: Interfaz
var esc: Escenario
var son: Sonidos
var cam: Camera3D
var campo: Node3D
var pivote := Vector3(0, 0, .75)
var distancia := 14.8
var giro := 0.0
var velocidad := 1.0  # la usan las pruebas
var _mouse := Vector2(-1, -1)
var _apuntada := Vector2i(-1, -1)
var _humo: Texture2D


func _ready() -> void:
	azar.randomize()
	esc = Escenario.new()
	add_child(esc)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	son = Sonidos.new()
	add_child(son)
	ui = Interfaz.new()
	add_child(ui)
	ui.batalla.connect(_empezar_batalla)
	ui.fin_turno.connect(_terminar_turno)
	ui.girar.connect(_girar_elegida)
	ui.deshacer.connect(_deshacer)
	ui.retirada.connect(_pedir_retirada)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(.5, .5)
	g.fill_to = Vector2(.5, 0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	_humo = g
	_nueva()


# --- Preparación ---

func _nueva() -> void:
	partida += 1
	fase = "menu"
	ocupado = false
	elegida = null
	deshacer.clear()
	if campo:
		campo.queue_free()
	campo = Node3D.new()
	add_child(campo)
	for e: Node in etqs.values():
		e.queue_free()
	regs.clear()
	etqs.clear()
	est = Reglas.new()
	for x: Array in FORMACION:
		_poner(x, 0)
	for x: Array in Rival.FORMACIONES[azar.randi() % 3]:
		_poner(x, 1)
	esc.limpiar_marcas()
	ui.borrar_registro()
	ui.modo("nada")
	ui.avisar("")
	ui.mostrar_ficha(null, false)
	ui.estado.text = "Enero de 1816"
	ui.cartel("La batalla del valle", "[i]%s[/i]\n\n%s\n\n[center]¿Qué tan bien piensa el comandante realista? Sus tropas valen siempre lo mismo que las tuyas.[/center]" % [INTRO, AYUDA],
		[["Fácil", _ubicar.bind("facil")], ["Normal", _ubicar.bind("normal")], ["Difícil", _ubicar.bind("dificil")]], 1000)


func _poner(x: Array, bando: int) -> void:
	var f := est.agregar(x[0], bando, Vector2i(x[1], x[2]))
	var r := Regimiento.new()
	campo.add_child(r)
	r.armar(f)
	regs[f.id] = r
	var e := Interfaz.Etiqueta.new()
	e.bando = bando
	e.inicial = f.inicial
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.etiquetas.add_child(e)
	etqs[f.id] = e
	_refrescar(f)


func _ubicar(n: String) -> void:
	nivel = n
	fase = "ubicar"
	ui.modo("ubicar")
	ui.avisar("Ubicá tus fichas en las dos primeras filas")
	ui.estado.text = "Clic en una ficha y clic en una casilla celeste"
	_marcar()


func _empezar_batalla() -> void:
	if fase != "ubicar":
		return
	_turno_jugador()


# --- Turno del jugador ---

func _ronda() -> int:
	return (est.medio_turno + 1) / 2


func _turno_jugador() -> void:
	var animadas := est.empezar_turno(0)
	fase = "jugador"
	ocupado = false
	elegida = null
	deshacer.clear()
	ui.modo("jugador")
	ui.estado.text = "Enero de 1816 · Ronda %d · Juegan los patriotas" % _ronda()
	ui.avisar("Tu turno", 1.2)
	for f in animadas:
		ui.anotar("Tu general levanta el ánimo de %s." % _nombre(f))
	_refrescar_todas()
	_marcar()


func _elegir(f: Reglas.Ficha) -> void:
	elegida = f
	_marcar()


## Pinta casillas y paneles según lo elegido y lo que está bajo el mouse.
func _marcar() -> void:
	esc.limpiar_marcas()
	alcanza = {}
	for id: int in etqs:
		etqs[id].elegida = elegida != null and elegida.id == id
		etqs[id].queue_redraw()
	var sobre := est.en(_apuntada)
	ui.mostrar_ataque(null, null, {}, "")
	ui.b_girar.disabled = elegida == null or elegida.ataco
	ui.b_deshacer.disabled = deshacer.is_empty()
	ui.mostrar_ficha(elegida if elegida else sobre, fase == "jugador")
	if ocupado or fase == "menu" or fase == "fin":
		return
	if fase == "ubicar":
		for y in [9, 10]:
			for x in Reglas.ANCHO:
				esc.marcar(Vector2i(x, y), "ubicar")
		if elegida:
			esc.marcar(elegida.pos, "elegida")
		return
	if fase != "jugador":
		return
	if elegida:
		alcanza = est.alcanzables(elegida)
		for c: Vector2i in alcanza:
			esc.marcar(c, "mover")
		esc.marcar(elegida.pos, "elegida")
		for e in est.fichas:
			if e.bando == 1 and est.ataque_posible(elegida, e, elegida.pos, elegida.movidos) != "":
				esc.marcar(e.pos, "atacar")
		if sobre and sobre.bando == 1:
			var m := est.ataque_posible(elegida, sobre, elegida.pos, elegida.movidos)
			if m != "":
				ui.mostrar_ataque(elegida, sobre, est.prevision(elegida, sobre, m == "choque"), m)
			ui.mostrar_ficha(sobre, true)
	elif sobre and sobre.bando == 1:
		# Hasta dónde puede pegar ese enemigo en su próximo turno
		for c: Vector2i in _amenaza(sobre):
			esc.marcar(c, "amenaza")


func _amenaza(f: Reglas.Ficha) -> Dictionary:
	var r := {}
	var a := _alcance_nuevo(f)
	for c: Vector2i in a:
		if a[c][0] >= f.pasos or (f.tipo == "A" and a[c][0] > 0):
			continue
		for y in Reglas.ALTO:
			for x in Reglas.ANCHO:
				var q := Vector2i(x, y)
				var d := Reglas.distancia(c, q)
				if Reglas.MAPA[y][x] == "R" or d == 0:
					continue
				if (d == 1 and f.tipo != "A") or (d > 1 and d <= f.alcance and Reglas.ve(c, q)):
					r[q] = true
	return r


func _alcance_nuevo(f: Reglas.Ficha) -> Dictionary:
	var antes := [f.movidos, f.frenada, f.ataco]
	f.movidos = 0; f.frenada = false; f.ataco = false
	var a := est.alcanzables(f)
	f.movidos = antes[0]; f.frenada = antes[1]; f.ataco = antes[2]
	return a


func _clic(c: Vector2i) -> void:
	var f := est.en(c)
	if fase == "ubicar":
		if elegida and c.y >= 9 and Reglas.adentro(c):
			if f and f != elegida:
				f.pos = elegida.pos
				regs[f.id].position = Escenario.centro(f.pos)
				regs[f.id].apoyar()
			if f != elegida:
				elegida.pos = c
				regs[elegida.id].position = Escenario.centro(c)
				regs[elegida.id].apoyar()
			_elegir(null)
		elif f and f.bando == 0:
			_elegir(f)
		return
	if fase != "jugador":
		return
	if f and f.bando == 0:
		_elegir(null if f == elegida else f)
	elif elegida and f:
		var m := est.ataque_posible(elegida, f, elegida.pos, elegida.movidos)
		if m == "":
			ui.avisar(_por_que_no(elegida, f), 1.6)
			return
		deshacer.clear()
		ocupado = true
		var p := partida
		await _atacar(elegida, f, m == "choque")
		if p != partida:
			return
		ocupado = false
		elegida = null
		if not _terminada():
			_marcar()
	elif elegida and alcanza.has(c):
		var u := elegida
		deshacer.append({ficha = u, pos = u.pos, mira = u.mira, movidos = u.movidos, frenada = u.frenada})
		var camino := Reglas.camino(alcanza, c)
		var desde := u.pos
		est.mover(u, alcanza, c)
		Rival.mirar_al_mas_cercano(est, u)
		ocupado = true
		esc.limpiar_marcas()
		var p := partida
		await regs[u.id].marchar(camino, desde)
		if p != partida:
			return
		await regs[u.id].girar(u.mira)
		if p != partida:
			return
		ocupado = false
		_refrescar(u)
		_marcar()
	else:
		_elegir(null)


func _por_que_no(a: Reglas.Ficha, b: Reglas.Ficha) -> String:
	var d := Reglas.distancia(a.pos, b.pos)
	if a.ataco:
		return "Esa ficha ya atacó"
	if a.movidos >= a.pasos or (a.tipo == "A" and a.movidos > 0):
		return "Ya no le quedan acciones"
	if a.tipo == "A" and d == 1:
		return "Los cañones no pueden cargar"
	if a.tiro == 0 or d > a.alcance:
		return "Está demasiado lejos"
	if not Reglas.ve(a.pos, b.pos):
		return "El terreno tapa la vista"
	return "Con un enemigo pegado no se puede disparar"


func _girar_elegida() -> void:
	if fase == "jugador" and not ocupado and elegida and not elegida.ataco:
		_mirar(elegida, (elegida.mira + 1) % 4)


func _mirar(f: Reglas.Ficha, mira: int) -> void:
	f.mira = mira
	regs[f.id].girar(mira)


func _deshacer() -> void:
	if fase != "jugador" or ocupado or deshacer.is_empty():
		return
	var d: Dictionary = deshacer.pop_back()
	var f: Reglas.Ficha = d.ficha
	f.pos = d.pos; f.mira = d.mira; f.movidos = d.movidos; f.frenada = d.frenada
	var r: Regimiento = regs[f.id]
	r.position = Escenario.centro(f.pos)
	r.rotation.y = Regimiento.angulo(f.mira)
	r.apoyar()
	_refrescar(f)
	_elegir(f)


func _pedir_retirada() -> void:
	if fase == "jugador" and not ocupado:
		ui.cartel("¿Ordenar la retirada?", "[center]Cuenta como derrota, pero salvás a los %d hombres que te quedan.[/center]" % est.hombres_de(0),
			[["Seguir peleando", func(): pass], ["Retirarse", _final.bind("retirada")]], 620)


func _terminar_turno() -> void:
	if fase == "jugador" and not ocupado and not ui.hay_cartel():
		_turno_rival()


# --- Turno del rival ---

func _turno_rival() -> void:
	var p := partida
	fase = "rival"
	elegida = null
	ui.modo("rival")
	if est.rival_perdido():
		ui.anotar("Los realistas abandonan el campo.")
		await _espera(.4)
		if p == partida:
			_final("gana")
		return
	var animadas := est.empezar_turno(1)
	for f in animadas:
		ui.anotar("El general realista levanta el ánimo de %s." % _nombre(f))
	_refrescar_todas()
	_marcar()
	ui.estado.text = "Enero de 1816 · Ronda %d · Juegan los realistas" % _ronda()
	ui.avisar("Turno realista", 1.0)
	await _espera(.6)
	if p != partida:
		return
	var d := Rival.pensar(est, 1, nivel, "equilibrado", azar)
	var q := RandomNumberGenerator.new()
	q.seed = d.semilla
	for u in Rival.orden(est, 1, q):
		if not est.fichas.has(u):
			continue
		var j := Rival.decidir(est, u, d.plan, q)
		var camino := Reglas.camino(j.alcanza, j.hasta)
		var desde := u.pos
		est.mover(u, j.alcanza, j.hasta)
		if camino:
			await regs[u.id].marchar(camino, desde)
			if p != partida:
				return
		if j.blanco:
			esc.marcar(u.pos, "elegida")
			esc.marcar(j.blanco.pos, "atacar")
			await _espera(.55)
			if p != partida:
				return
			await _atacar(u, j.blanco, j.choque)
			if p != partida:
				return
			esc.limpiar_marcas()
			if _terminada():
				return
		else:
			Rival.mirar_al_mas_cercano(est, u)
			await regs[u.id].girar(u.mira)
			if p != partida:
				return
	_turno_jugador()


# --- Ataques ---

func _nombre(f: Reglas.Ficha) -> String:
	if f.bando == 0:
		return {"I": "tu infantería", "F": "tus fusileros", "C": "tu caballería", "A": "tus cañones", "G": "tu general"}[f.tipo]
	return {"I": "la infantería realista", "F": "los fusileros realistas", "C": "la caballería realista", "A": "los cañones realistas", "G": "el general realista"}[f.tipo]


func _atacar(a: Reglas.Ficha, b: Reglas.Ficha, choque: bool) -> void:
	var ra: Regimiento = regs[a.id]
	var rb: Regimiento = regs[b.id]
	var de := Escenario.centro(a.pos)
	var hacia := Escenario.centro(b.pos)
	var moral := {}
	for f in est.fichas:
		moral[f] = f.moral
	esc.limpiar_marcas()
	ui.mostrar_ataque(null, null, {}, "")
	var r := est.atacar(a, b, choque, azar)
	await ra.girar(a.mira)
	if choque:
		ra.pose("carga")
		await ra.ir(de.lerp(hacia, .42), .22)
		son.tocar("choque")
		_humear(de.lerp(hacia, .6), 8, Color("b89a70"), .25)
	else:
		ra.pose("apunta")
		await _espera(.25)
		son.tocar("canon" if a.tipo == "A" else "fusiles")
		var dir := (hacia - de).normalized()
		var alto := Vector3(0, .42, 0)
		if a.tipo == "A":
			_humear(de + dir * .6 + alto, 26, Color("f2efe8"), .5)
			_humear(hacia + Vector3(0, .1, 0), 14, Color("7b603c"), .4)
		else:
			for i in [-1, 0, 1]:
				_humear(de + dir * .55 + dir.rotated(Vector3.UP, PI / 2) * i * .25 + alto, 9, Color("f2efe8"), .3)
		await _espera(.15)
	rb.quedan(b.hombres, campo)
	_numero(rb.position, r.caidos)
	_refrescar(b)
	var linea := "%s %s a %s: caen %d." % [_mayus(_nombre(a)), _verbo(a, choque), _nombre(b), r.caidos]
	linea = linea.replace(" a el ", " al ")
	if r.lado == "espalda":
		linea = linea.replace(": caen", " por la espalda: caen")
	elif r.lado == "costado":
		linea = linea.replace(": caen", " de costado: caen")
	if r.huye:
		linea += " ¡Huye!" if b.tipo in ["I", "C", "G"] else " ¡Huyen!"
	elif r.respuesta:
		linea += " Responde y caen %d." % r.respuesta if b.tipo in ["I", "C", "G"] else " Responden y caen %d." % r.respuesta
	ui.anotar(linea)
	if r.huye:
		_sacar(b)
		if r.ocupa:
			await ra.ir(hacia, .35)
	elif choque:
		await _espera(.35)
		son.tocar("choque")
		ra.quedan(a.hombres, campo)
		_numero(ra.position, r.respuesta)
		_refrescar(a)
		if r.atacante_huye:
			_sacar(a)
			ui.anotar("%s se desbanda." % _mayus(_nombre(a)) if a.tipo in ["I", "C", "G"] else "%s se desbandan." % _mayus(_nombre(a)))
		else:
			await _espera(.2)
			await ra.ir(de, .25)
	if not r.atacante_huye:
		ra.pose("marcha")
	if (r.huye and b.tipo == "G") or (r.atacante_huye and a.tipo == "G"):
		var caido := b if r.huye else a
		ui.avisar("El general realista huye herido" if caido.bando == 1 else "Tu general huye herido", 2.2)
	for f in est.fichas:
		if moral.has(f) and f.moral != moral[f]:
			_texto(regs[f.id].position - Vector3(0, .55, 0), "Moral ↑" if f.moral > moral[f] else "Moral ↓", Color("9be86a") if f.moral > moral[f] else Color("ff8a6d"))
	_refrescar_todas()
	await _espera(.35)


func _verbo(a: Reglas.Ficha, choque: bool) -> String:
	if choque:
		return "cargan" if a.tipo == "F" else "carga"
	return "disparan"


func _mayus(t: String) -> String:
	return t[0].to_upper() + t.substr(1)


func _sacar(f: Reglas.Ficha) -> void:
	regs[f.id].huir(campo)
	regs.erase(f.id)
	etqs[f.id].queue_free()
	etqs.erase(f.id)


func _humear(en: Vector3, cuantas: int, col: Color, tam: float) -> void:
	var p := CPUParticles3D.new()
	var m := QuadMesh.new()
	m.size = Vector2.ONE * tam
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _humo
	m.material = mat
	p.mesh = m
	p.amount = cuantas
	p.lifetime = 2.0
	p.one_shot = true
	p.explosiveness = .92
	p.direction = Vector3.UP
	p.spread = 70
	p.gravity = Vector3(.12, .12, 0)
	p.initial_velocity_min = .1
	p.initial_velocity_max = .55
	p.damping_min = .4
	p.damping_max = .6
	p.scale_amount_min = .7
	p.scale_amount_max = 1.7
	p.color = Color(col, .6)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	campo.add_child(p)
	p.position = en
	p.emitting = true
	p.finished.connect(p.queue_free)


func _numero(p: Vector3, n: int) -> void:
	_texto(p, "-%d" % n, Color("ffd0b8"))


func _texto(p: Vector3, t: String, c: Color) -> void:
	ui.flotar(cam.unproject_position(p + Vector3(0, .7, 0)), t, c)


# --- Final ---

func _terminada() -> bool:
	var g := est.ganador()
	if g < 0:
		return false
	_final("gana" if g == 0 else "pierde")
	return true


func _final(como: String) -> void:
	fase = "fin"
	elegida = null
	ui.modo("nada")
	_marcar()
	var p := partida
	await _espera(1.1)
	if p != partida:
		return
	var quedan := est.hombres_de(0)
	var rivales := est.hombres_de(1)
	ui.cartel(FINALES[como][0], "[center]%s\n\nRondas: [b]%d[/b] · Te quedan [b]%d[/b] de 164 hombres y [b]%d[/b] de 7 fichas\nA los realistas les quedan [b]%d[/b] hombres y [b]%d[/b] fichas[/center]" % [FINALES[como][1], _ronda(), quedan, est.cantidad(0), rivales, est.cantidad(1)],
		[["Jugar de nuevo", _nueva], ["Salir", get_tree().quit]], 760)


# --- Pantalla, cámara y teclas ---

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _refrescar(f: Reglas.Ficha) -> void:
	if not etqs.has(f.id):
		return
	var e: Interfaz.Etiqueta = etqs[f.id]
	e.hombres = f.hombres
	e.moral = f.moral
	e.usada = fase == "jugador" and f.bando == 0 and (f.ataco or f.movidos >= f.pasos)
	e.queue_redraw()


func _refrescar_todas() -> void:
	for f in est.fichas:
		_refrescar(f)


func _process(delta: float) -> void:
	Engine.time_scale = velocidad * (3.0 if fase == "rival" and Input.is_key_pressed(KEY_SPACE) else 1.0)
	if not ui.hay_cartel():
		var v := Vector3.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.z -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.z += 1
		pivote += v.rotated(Vector3.UP, giro) * delta * 7
		pivote = pivote.clamp(Vector3(-6, 0, -5.5), Vector3(6, 0, 5.5))
	var inclina := deg_to_rad(lerpf(36, 52, clampf((distancia - 6) / 10, 0, 1)))
	cam.position = pivote + Vector3(0, sin(inclina), cos(inclina)).rotated(Vector3.UP, giro) * distancia
	cam.look_at(pivote)
	for id: int in etqs:
		var r: Regimiento = regs[id]
		var alto: float = {"C": 1.05, "G": 1.15}.get(r.tipo, .8)
		etqs[id].position = cam.unproject_position(r.position + Vector3(0, alto, 0)).round()
	var c := _bajo_mouse()
	if c != _apuntada:
		_apuntada = c
		if not ocupado:
			_marcar()


## Casilla bajo el mouse. Las tropas tapan lo que tienen detrás, salvo que una propia
## esté tapando una casilla o un enemigo sobre el que la ficha elegida puede actuar.
func _bajo_mouse() -> Vector2i:
	var c := _buscar(true)
	var f := est.en(c)
	if elegida and f and f.bando == 0:
		var s := _buscar(false)
		var e := est.en(s)
		if alcanza.has(s) and e == null or e and e.bando == 1 and est.ataque_posible(elegida, e, elegida.pos, elegida.movidos) != "":
			return s
	return c


func _buscar(con_tropas: bool) -> Vector2i:
	var m := _mouse
	if ui.hay_cartel() or get_viewport().gui_get_hovered_control() != null:
		return Vector2i(-1, -1)
	var o := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if d.y > -.05:
		return Vector2i(-1, -1)
	var t := (1.0 - o.y) / d.y
	while t < 80:
		var p := o + d * t
		var c := Escenario.casilla(p)
		if Reglas.adentro(c):
			var h := Escenario.altura(p.x, p.z)
			if con_tropas and est.en(c):
				var q := Escenario.centro(c)
				if absf(p.x - q.x) < .4 and absf(p.z - q.z) < .3:
					h += .25
			if p.y <= h:
				return c
		elif p.y < 0:
			break
		t += .04
	return Vector2i(-1, -1)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_mouse = ev.position


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_G: _girar_elegida()
			KEY_Z: _deshacer()
			KEY_ENTER, KEY_KP_ENTER: _terminar_turno()
			KEY_M: son.mudo = not son.mudo
			KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode != Window.MODE_WINDOWED else Window.MODE_FULLSCREEN
			KEY_ESCAPE:
				if not ui.hay_cartel():
					ui.cartel("Pausa", AYUDA, [["Seguir", func(): pass], ["Empezar de nuevo", _nueva], ["Salir", get_tree().quit]], 1000)
	if ui.hay_cartel():
		return
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		giro -= ev.relative.x * .006
	if ev is InputEventMouseButton and ev.pressed:
		match ev.button_index:
			MOUSE_BUTTON_WHEEL_UP: distancia = maxf(6, distancia * .92)
			MOUSE_BUTTON_WHEEL_DOWN: distancia = minf(19, distancia * 1.08)
			MOUSE_BUTTON_LEFT:
				if not ocupado:
					_apuntada = _bajo_mouse()
					_clic(_apuntada)
			MOUSE_BUTTON_RIGHT:
				var c := _bajo_mouse()
				if fase == "jugador" and not ocupado and elegida and not elegida.ataco and Reglas.adentro(c) and c != elegida.pos:
					_mirar(elegida, Reglas.rumbo(elegida.pos, c))
