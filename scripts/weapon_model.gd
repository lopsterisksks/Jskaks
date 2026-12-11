extends RefCounted
## Простые 3D-модели оружия из примитивов. Позже заменим на настоящие модели.


static func _mat(c: Color, metal: float = 0.4, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = 0.45
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


## Оружие смотрит вперёд по оси -Z, задняя часть у нуля.
static func build(slot: String, color: Color) -> Node3D:
	var root := Node3D.new()
	var dark := _mat(Color("23262d"), 0.6)
	var skin := _mat(color, 0.35)
	var glow := _mat(color, 0.2, 1.6)
	match slot:
		"rifle":
			_box(root, Vector3(0.08, 0.12, 0.60), Vector3(0, 0, -0.30), skin)
			_box(root, Vector3(0.04, 0.04, 0.40), Vector3(0, 0.01, -0.80), dark)
			_box(root, Vector3(0.06, 0.20, 0.10), Vector3(0, -0.14, -0.38), dark)
			_box(root, Vector3(0.06, 0.15, 0.08), Vector3(0, -0.12, -0.08), dark)
			_box(root, Vector3(0.07, 0.10, 0.25), Vector3(0, -0.01, 0.12), dark)
			_box(root, Vector3(0.085, 0.02, 0.40), Vector3(0, 0.07, -0.30), glow)
		"sniper":
			_box(root, Vector3(0.07, 0.10, 0.90), Vector3(0, 0, -0.45), skin)
			_box(root, Vector3(0.035, 0.035, 0.60), Vector3(0, 0.01, -1.20), dark)
			_box(root, Vector3(0.06, 0.06, 0.30), Vector3(0, 0.13, -0.45), dark)
			_box(root, Vector3(0.075, 0.075, 0.04), Vector3(0, 0.13, -0.62), glow)
			_box(root, Vector3(0.06, 0.15, 0.08), Vector3(0, -0.12, -0.10), dark)
			_box(root, Vector3(0.07, 0.11, 0.28), Vector3(0, -0.01, 0.14), dark)
		"pistol":
			_box(root, Vector3(0.06, 0.08, 0.30), Vector3(0, 0, -0.15), skin)
			_box(root, Vector3(0.06, 0.18, 0.08), Vector3(0, -0.12, -0.02), dark)
			_box(root, Vector3(0.062, 0.015, 0.20), Vector3(0, 0.045, -0.15), glow)
		_:
			_box(root, Vector3(0.04, 0.04, 0.18), Vector3(0, 0, -0.05), dark)
			_box(root, Vector3(0.012, 0.07, 0.32), Vector3(0, 0, -0.30), _mat(color, 0.9))
			_box(root, Vector3(0.014, 0.012, 0.30), Vector3(0, 0.035, -0.30), glow)
	return root
