extends SceneTree
## Filma una secuencia fija del duelo, para revisar la animación.
## godot --path . --fixed-fps 60 --script res://pruebas/filmar_duelo.gd -- <carpeta> <guion> [cada cuántos cuadros] [rival,arma]
## Guiones: ataques, defensas, final, todo
const Menu := preload("res://minijuegos/menu.gd")
## [segundo, qué, cuál]. el: ataca el rival; yo: ataco yo; def: me defiendo; para: el rival para mi próximo golpe
const GUIONES := {
	ataques = [[.3, "yo", 0], [1.8, "yo", 1], [3.3, "yo", 2], [4.9, "el", 0], [6.6, "el", 1], [8.3, "el", 2], [9.9, "", 0]],
	defensas = [[.3, "el", 0], [.6, "def", 0], [2.2, "el", 1], [2.5, "def", 1], [4.1, "el", 2], [4.4, "def", 2], [6.0, "para", 1], [6.0, "yo", 1], [7.5, "para", 0], [7.5, "yo", 0], [9.0, "amaga", 0], [9.45, "yo", 2], [10.9, "", 0]],
	final = [[.1, "ventaja", 0], [.5, "yo", 0], [4.9, "", 0]],
	amago = [[.3, "para", 1], [.3, "yo", 1], [2.0, "para", 0], [2.0, "yo", 0], [3.8, "amaga", 0], [4.25, "yo", 2], [5.8, "", 0]],
	pierde = [[.1, "contra", 0], [.5, "el", 1], [5.0, "", 0]],
	corto = [[.1, "yo", 0], [1.1, "yo", 1], [2.1, "el", 2], [2.6, "def", 2], [3.7, "tierra", 0], [5.0, "", 0]],
	video = [[.9, "el", 1], [1.2, "def", 1], [1.95, "yo", 0], [3.4, "el", 0], [3.7, "def", 0], [4.45, "yo", 2], [6.0, "para", 1], [6.0, "yo", 1], [7.2, "el", 2], [7.5, "def", 2], [8.25, "yo", 1], [9.8, "amaga", 0], [10.35, "remata", 0], [14.6, "", 0]],
	guardia = [[4.0, "", 0]],
}


func _init() -> void:
	seed(5)
	RenderingServer.render_loop_enabled = false  # necesita --fixed-fps
	var a := OS.get_cmdline_user_args()
	var cada := int(a[2]) if a.size() > 2 else 2
	var m := Menu.new()
	root.add_child.call_deferred(m)
	for i in 4: await process_frame
	Menu.Base.semilla = 7
	m.abrir("duelo")
	var j: Node = m.juego
	while j.panel == null: await process_frame
	for i in 40: await process_frame
	if a.size() > 3:
		var l := a[3].split(",")
		for i in l.size(): j.elegido[j.titulo + j.ajustes[i].id] = int(l[i])
	j.nivel = 1
	if a.size() < 5:  # rápido: sin pasto ni árboles; con un quinto argumento va completo
		j.mundo.msaa_3d = Viewport.MSAA_DISABLED
		for x: Node3D in j.esc.find_children("*", "MultiMeshInstance3D", true, false): x.visible = false
		for x: Dictionary in j._gente: x.m.visible = false
		for x: Light3D in j.mundo.find_children("*", "Light3D", true, false): x.shadow_enabled = false
	j.largar(false)
	var tramo: Array = Array(a[5].split("-")) if a.size() > 5 else ["0", "99999"]  # para repartir la filmación entre varios
	for i in 70: await process_frame
	j.riv = j.riv.duplicate(); j.riv.contra = 0.0  # que no se salga del libreto
	var guion: Array = GUIONES[a[1]].duplicate()
	var n := 0
	while guion:
		j.espera = 99.0
		while guion and n / 60.0 >= guion[0][0]:
			var x: Array = guion.pop_front()
			match x[1]:
				"yo":
					j.enganado = 1.0  # que no la pare sola
					j.atacar(x[2])
				"el":
					j._tirar(j.el, x[2], j.PREP[1]); j.el.cambia = -1
				"def": j.defender(x[2])
				"para":
					j.set_meta("para", x[2])
				"amaga": j.amagar()
				"remata":
					j.arma = j.arma.duplicate(); j.arma.empuje = 99.0; j.enganado = 1.0
					j.atacar(0)
				"tierra": j.echar_tierra()
				"ventaja": j.ventaja = 4.9
				"contra": j.ventaja = -4.9
			if x[1] == "yo" and j.has_meta("para"):
				j.remove_meta("para")
				j.el.estado = "defiende"; j.el.def = x[2]; j.el.hasta = j.arma.prep + .3
				j.poner_pose(j.el, j.DEFENSAS[x[2]], j.arma.prep + .35)
		var dibuja := n % cada == 0 and n >= int(tramo[0]) and n < int(tramo[1])
		RenderingServer.render_loop_enabled = dibuja
		if dibuja:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s-%04d.jpg" % [a[0], a[1], n], .95)
		await process_frame
		n += 1
	quit()
