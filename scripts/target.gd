extends StaticBody3D
## Мишень: тело и голова, здоровье, вспышка при попадании, взрыв частиц и возрождение.

var moving: bool = false
var tint: Color = Color("ff4fa3")
var hp: int = 3
var _base_x: float = 0.0
var _t: float = 0.0
var _alive: bool = true
var _mats: Array = []
var _cs: CollisionShape3D


func _make_mat(c: Color, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _add_mesh(mesh: Mesh, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


func _ready() -> void:
	set_meta("target", true)
	_base_x = position.x
	_t = randf() * TAU
	var body_mat := _make_mat(Color("d9453d"))
	var head_mat := _make_mat(Color("f2f2f2"))
	_mats = [body_mat, head_mat]
	var body := CapsuleMesh.new()
	body.radius = 0.35
	body.height = 1.4
	_add_mesh(body, Vector3(0, 0.9, 0), body_mat)
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	_add_mesh(head, Vector3(0, 1.85, 0), head_mat)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.62
	_add_mesh(ring, Vector3(0, 0.05, 0), _make_mat(tint, 2.0))
	_cs = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 2.2
	_cs.shape = shape
	_cs.position = Vector3(0, 1.1, 0)
	add_child(_cs)


func _process(delta: float) -> void:
	if moving and _alive:
		_t += delta
		position.x = _base_x + sin(_t * 1.2) * 3.0


## Возвращает true, если мишень уничтожена этим попаданием.
func hit(dmg: int) -> bool:
	if not _alive:
		return false
	hp -= dmg
	for m in _mats:
		m.emission_enabled = true
		m.emission = Color.WHITE
		m.emission_energy_multiplier = 2.0
	var tw := create_tween()
	tw.tween_interval(0.07)
	tw.tween_callback(_unflash)
	if hp <= 0:
		_die()
		return true
	return false


func _unflash() -> void:
	for m in _mats:
		m.emission_enabled = false


func _die() -> void:
	_alive = false
	_burst()
	visible = false
	_cs.set_deferred("disabled", true)
	get_tree().create_timer(2.5).timeout.connect(_respawn)


func _respawn() -> void:
	hp = 3
	_alive = true
	visible = true
	_cs.set_deferred("disabled", false)


func _burst() -> void:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	mesh.material = _make_mat(tint, 3.0)
	p.mesh = mesh
	p.amount = 40
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -9.0, 0)
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 1.0, 0)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)
