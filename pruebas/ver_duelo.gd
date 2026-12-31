extends SceneTree
## Revisa sin pantalla las posturas del duelo: brazos o piernas que no llegan, muñecas quebradas y qué toca la hoja al llegar.
## godot --headless --path . --script res://pruebas/ver_duelo.gd
const X := preload("res://minijuegos/poses_extra.gd")
const P := preload("res://scripts/poses.gd")


func _init() -> void:
	P.reposo()
	for pose: String in X.LISTA:
		if not pose.begins_with("d_") and not pose.begins_with("f_"): continue
		var n: int = X.LISTA[pose][1]
		var peor := {brazo = [0.0, 0], pierna = [0.0, 0], muneca = [0.0, 0], salto = [0.0, 0]}
		var antes := Vector3.ZERO
		for i in n:
			var p: P.Pose = X._armar(pose, float(i) / (n if X.LISTA[pose][2] else n - 1))
			var h := P._armar_huesos(p, false)
			for x: Array in [["pierna", p.pd, h[P.PIE_D].origin, 1], ["pierna", p.pi, h[P.PIE_I].origin, 1], ["brazo", p.mi, h[P.MANO_I].origin, p.gi.length() < .5], ["brazo", p.md, h[P.MANO_D].origin, p.gm.length() < .5]]:
				var q: Vector3 = x[1]
				if x[0] == "pierna": q.y = maxf(q.y, x[2].y)
				var d: float = q.distance_to(x[2]) if x[3] else 0.0
				if d > peor[x[0]][0]: peor[x[0]] = [d, i]
			if p.gm.length() > .5:
				# lo que le falta al puño para llegar al arma, y cuánto se quiebra la muñeca
				var puno: Vector3 = h[P.MANO_D] * (P._mano(-1.0)[2] as Vector3)
				if puno.distance_to(p.md) > peor.brazo[0]: peor.brazo = [puno.distance_to(p.md), i]
				var ang := rad_to_deg(h[P.MANO_D].basis.y.angle_to(h[P.ANTE_D].basis.y))
				if ang > peor.muneca[0]: peor.muneca = [ang, i]
		print("%-11s brazo %.2f(%d) pierna %.2f(%d) muñeca %d°(%d)" % [pose, peor.brazo[0], peor.brazo[1], peor.pierna[0], peor.pierna[1], peor.muneca[0], peor.muneca[1]])
	for c in 3:
		var p: P.Pose = X._armar("d_tajo_%d" % c, X.CONTACTO / X.TAJO)
		var e := (p.a1 - p.a0).normalized()
		print("contacto ", c, " puño ", p.a0, " punta ", p.a0 + e * .56)
	quit()
