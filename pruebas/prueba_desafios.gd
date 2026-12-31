extends SceneTree
## Juega cada desafío varias veces, computadora contra computadora, y cuenta cuántos gana el lado patriota y con qué estrellas.
## godot --headless --path . --script res://pruebas/prueba_desafios.gd -- [veces] [desafío]
const Reglas := preload("res://scripts/reglas.gd")
const Rival := preload("res://scripts/rival.gd")
const Desafios := preload("res://scripts/desafios.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var veces := int(a[0]) if a else 6
	var desde := int(a[2]) if a.size() > 2 else 0
	var mal := 0
	for id: String in Desafios.TODOS:
		if a.size() > 1 and a[1] != id:
			continue
		Reglas.usar_campo(Desafios.preparar(id).campo)
		var anchos := Reglas.MAPA.map(func(f): return f.length())
		if anchos.any(func(n): return n != Reglas.ANCHO):
			print("FALLA mapa desparejo: ", id, anchos)
			mal += 1
		var cuenta := [0, 0, 0]
		var t := ""
		for i in veces:
			var p := Desafios.preparar(id)
			Reglas.usar_campo(p.campo)
			var est := Reglas.new()
			est.armar(p)
			if i == 0:
				for f in est.fichas:
					if not Reglas.puede_pisar(f.tipo, f.pos, f.montado) or est.fichas.any(func(o): return o != f and o.pos == f.pos):
						print("FALLA lugar: ", id, " ", f.tipo, f.bando, f.pos)
						mal += 1
			var q := RandomNumberGenerator.new()
			q.seed = 100 + i + desde
			var gano := false
			if est.aguante:
				est.medio_turno = 1
			while true:
				if not (est.aguante and est.medio_turno == 1):
					if est.no_entro():
						break
					est.empezar_turno(0)
					if est.ganador() < 0:
						var d := Rival.pensar(est, 0, "facil", "lanzado" if not est.aguante else "equilibrado", q)
						var qq := RandomNumberGenerator.new()
						qq.seed = d.semilla
						Rival.jugar_fichas(est, 0, d.plan, qq, q)
				if est.ganador() >= 0:
					gano = est.ganador() == 0
					break
				if est.rival_perdido() or est.aguanto():
					gano = true
					break
				est.empezar_turno(1)
				if est.ganador() < 0:
					var d := Rival.pensar(est, 1, p.nivel, p.estilo, q)
					var qq := RandomNumberGenerator.new()
					qq.seed = d.semilla
					Rival.jugar_fichas(est, 1, d.plan, qq, q)
				if est.ganador() >= 0:
					gano = est.ganador() == 0
					break
				if est.medio_turno > 80:
					break
			var caidas := est.iniciales_de(0) - est.hombres_de(0)
			var e := Desafios.estrellas(id, gano, est, (est.medio_turno + 1) / 2, caidas)
			for k in 3: cuenta[k] += int(e[k])
			print("  ", id, " ", i, " ", "gana" if gano else "pierde", " ronda ", (est.medio_turno + 1) / 2, " caidas ", caidas, " ", e)
			t += " %s%d/-%d" % ["G" if gano else "p", (est.medio_turno + 1) / 2, caidas]
		print(id, " de ", veces, ": ", cuenta, t)
	print("todo bien" if mal == 0 else "%d fallas" % mal)
	quit(mal)
