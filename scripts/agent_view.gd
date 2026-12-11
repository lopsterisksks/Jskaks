extends Node3D
## Агент из примитивов: тело, голова, руки и оружие в руках.

const WeaponModel = preload("res://scripts/weapon_model.gd")


func _mat(c: Color, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.55
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)


func _sphere(radius: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


func _cone(radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)


func build(agent_id: String, agent_color: Color, slot: String, weapon_color: Color, glove_color: Color) -> void:
	for c in get_children():
		c.queue_free()
	var cloth := _mat(agent_color)
	var dark := _mat(Color("23262d"))
	var glove := _mat(glove_color)
	var is_cat: bool = agent_id == "agent_boykisser"
	var head_mat: StandardMaterial3D = _mat(Color("ffd6ea")) if is_cat else _mat(Color("f1c9a5"))

	# ноги, торс, голова
	_box(Vector3(0.2, 0.75, 0.24), Vector3(-0.13, 0.375, 0), dark)
	_box(Vector3(0.2, 0.75, 0.24), Vector3(0.13, 0.375, 0), dark)
	_box(Vector3(0.52, 0.62, 0.30), Vector3(0, 1.05, 0), cloth)
	_sphere(0.21, Vector3(0, 1.58, 0), head_mat)
	if is_cat:
		var pink := _mat(Color("ff8fd0"))
		_cone(0.08, 0.22, Vector3(-0.13, 1.82, 0), pink, Vector3(0, 0, 12))
		_cone(0.08, 0.22, Vector3(0.13, 1.82, 0), pink, Vector3(0, 0, -12))
		_box(Vector3(0.07, 0.07, 0.45), Vector3(0, 0.85, 0.35), pink, Vector3(35, 0, 0))
		_sphere(0.035, Vector3(-0.08, 1.6, -0.19), dark)
		_sphere(0.035, Vector3(0.08, 1.6, -0.19), dark)
	else:
		_box(Vector3(0.30, 0.07, 0.05), Vector3(0, 1.6, -0.19), _mat(agent_color.lightened(0.4), 1.5))

	# руки в рукавах и перчатках
	_box(Vector3(0.13, 0.5, 0.13), Vector3(0.34, 1.1, -0.2), cloth, Vector3(65, 0, 0))
	_box(Vector3(0.13, 0.5, 0.13), Vector3(-0.27, 1.1, -0.28), cloth, Vector3(70, -12, 0))
	_box(Vector3(0.15, 0.15, 0.15), Vector3(0.34, 0.98, -0.46), glove)
	_box(Vector3(0.15, 0.15, 0.15), Vector3(-0.18, 0.98, -0.6), glove)

	# оружие
	var w: Node3D = WeaponModel.build(slot, weapon_color)
	w.position = Vector3(0.30, 1.0, -0.2)
	add_child(w)
