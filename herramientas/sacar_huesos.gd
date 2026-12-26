extends SceneTree
## Guarda las mallas y los huesos de todas las animaciones para herramientas/revisar_choques.py.
## godot --headless --path . --script herramientas/sacar_huesos.gd -- archivo
const Poses := preload("res://scripts/poses.gd")
const Cuerpos := preload("res://scripts/cuerpos.gd")


func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	Cuerpos.material()
	for x: Array in [["I", "I"], ["J", "J"], ["S", "S"], ["T", "T"], ["C", "C"], ["C", "K"], ["N", "N"], ["L", "L"]]:
		if not Cuerpos._filas.has(x[0] + "quieto"):
			continue
		var m := MeshInstance3D.new()
		Cuerpos.vestir(m, x[1], 0, 10 if x[1] in ["J", "K"] else 0, 1)
		var a := m.mesh.surface_get_arrays(0)
		var pasos := []
		var datos := PackedFloat32Array()
		for clave: String in Cuerpos._filas:
			if not clave.begins_with(x[0]):
				continue
			var pose := clave.substr(1)
			var n: int = Cuerpos._filas[clave][1]
			for i in range(0, n, maxi(1, n / 24)):
				var k := float(i) / (n if Cuerpos._filas[clave][2] else maxi(1, n - 1))
				pasos.append([pose, k])
				for t in Poses.huesos(Poses.armar(x[0], pose, k), x[0] in ["C", "L"], x[0] == "I"):
					var b := t.basis
					datos.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z])
		f.store_line(JSON.stringify({tipo = x[1], v = a[0].size(), i = a[Mesh.ARRAY_INDEX].size(), pasos = pasos, huesos = Poses.HUESOS}))
		for b: PackedByteArray in [a[0].to_byte_array(), a[Mesh.ARRAY_CUSTOM0].to_byte_array(), a[Mesh.ARRAY_INDEX].to_byte_array(), datos.to_byte_array()]:
			f.store_buffer(b)
		m.free()
	quit()
