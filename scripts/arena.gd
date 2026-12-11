extends Node3D
## Тренировка: арена выбранной карты, мишени, управление пальцами.
## Левая часть экрана: стик движения. Правая: вращение камеры. Круглая кнопка: огонь.

const Ui = preload("res://scripts/ui.gd")
const WeaponModel = preload("res://scripts/weapon_model.gd")
const Target = preload("res://scripts/target.gd")

const WEAPONS := {
	"rifle": {"rate": 0.10, "dmg": 1, "range": 100.0, "name": "Автомат"},
	"sniper": {"rate": 1.00, "dmg": 3, "range": 200.0, "name": "Снайперка"},
	"pistol": {"rate": 0.25, "dmg": 1, "range": 80.0, "name": "Пистолет"},
	"knife": {"rate": 0.45, "dmg": 2, "range": 2.6, "name": "Нож"},
}

var map: Dictionary = {}
var slot: String = "rifle"
var arena_size: float = 24.0
var accent: Color = Color("ff4fa3")

var player: CharacterBody3D
var cam: Camera3D
var view_model: Node3D
var flash: OmniLight3D
var view_base_z: float = -0.25

var yaw: float = 0.0
var pitch: float = 0.0
var move_finger: int = -1
var look_finger: int = -1
var fire_finger: int = -1
var move_origin: Vector2 = Vector2.ZERO
var move_vec: Vector2 = Vector2.ZERO
var fire_cd: float = 0.0

var shots: int = 0
var hits: int = 0
var kills: int = 0

var hud_label: Label
var cross: Label
var fire_panel: Panel
var exit_panel: Panel
var stick_base: Panel
var stick_knob: Panel
var fire_rect: Rect2 = Rect2()
var exit_rect: Rect2 = Rect2()


func _ready() -> void:
	randomize()
	map = Game.current_map()
	slot = Game.active_slot
	arena_size = float(map["size"])
	accent = Game.col(map["accent"])
	_build_world()
	_build_player()
	_build_targets()
	_build_hud()


# ---------- мир ----------

func _static_box(size: Vector3, pos: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	mi.material_override = m
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _glow_box(size: Vector3, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.0
	mi.material_override = m
	mi.position = pos
	add_child(mi)


func _build_world() -> void:
	var sky: Color = Game.col(map["sky"])
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = sky.lerp(Color.WHITE, 0.5)
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = Game.col(map["fog"])
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	var s: float = arena_size
	var h: float = 4.0
	var wall: Color = Game.col(map["wall"])
	_static_box(Vector3(s * 2.0, 0.4, s * 2.0), Vector3(0, -0.2, 0), Game.col(map["floor"]))
	_static_box(Vector3(s * 2.0, h, 0.6), Vector3(0, h / 2.0, -s), wall)
	_static_box(Vector3(s * 2.0, h, 0.6), Vector3(0, h / 2.0, s), wall)
	_static_box(Vector3(0.6, h, s * 2.0), Vector3(-s, h / 2.0, 0), wall)
	_static_box(Vector3(0.6, h, s * 2.0), Vector3(s, h / 2.0, 0), wall)
	_glow_box(Vector3(s * 2.0, 0.12, 0.1), Vector3(0, 0.3, -s + 0.35), accent)
	_glow_box(Vector3(s * 2.0, 0.12, 0.1), Vector3(0, 0.3, s - 0.35), accent)
	_glow_box(Vector3(0.1, 0.12, s * 2.0), Vector3(-s + 0.35, 0.3, 0), accent)
	_glow_box(Vector3(0.1, 0.12, s * 2.0), Vector3(s + -0.35, 0.3, 0), accent)

	# ящики-укрытия
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(map["id"]))
	for i in range(10):
		var w: float = rng.randf_range(1.2, 2.4)
		var pos := Vector3(rng.randf_range(-s + 4.0, s - 4.0), w / 2.0, rng.randf_range(-s + 4.0, s - 10.0))
		_static_box(Vector3(w, w, w), pos, wall.lerp(accent, 0.25))
		_glow_box(Vector3(w + 0.02, 0.06, w + 0.02), pos + Vector3(0, w / 2.0, 0), accent)

	# летающие частицы
	var p := CPUParticles3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.04
	pm.height = 0.08
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = accent
	pmat.emission_enabled = true
	pmat.emission = accent
	pmat.emission_energy_multiplier = 2.5
	pm.material = pmat
	p.mesh = pm
	p.amount = 140
	p.lifetime = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(s, 2.0, s)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0, 0.05, 0)
	p.position = Vector3(0, 2.5, 0)
	add_child(p)


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.0, arena_size - 6.0)
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	player.add_child(cs)
	add_child(player)
	cam = Camera3D.new()
	cam.position = Vector3(0, 0.7, 0)
	cam.fov = 75.0
	player.add_child(cam)
	cam.make_current()

	view_model = WeaponModel.build(slot, Game.item_color(slot))
	view_model.position = Vector3(0.25, -0.26, view_base_z)
	view_model.scale = Vector3.ONE * 0.8
	cam.add_child(view_model)

	flash = OmniLight3D.new()
	flash.light_color = Color("ffd27a")
	flash.light_energy = 0.0
	flash.omni_range = 6.0
	flash.position = Vector3(0.25, -0.1, -0.9)
	cam.add_child(flash)


func _build_targets() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in range(10):
		var t: Target = Target.new()
		t.position = Vector3(
			rng.randf_range(-arena_size + 4.0, arena_size - 4.0),
			0.0,
			rng.randf_range(-arena_size + 4.0, 0.0))
		t.moving = (i % 3 == 0)
		t.tint = accent
		add_child(t)


# ---------- интерфейс ----------

func _panel(text: String, size: Vector2, radius: int, color: Color) -> Panel:
	var p := Panel.new()
	p.size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Ui.box(Color(color, 0.35), color, radius, 3))
	if text != "":
		var l := Label.new()
		l.text = text
		l.add_theme_font_size_override("font_size", 22)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(l)
	return p


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cc)
	cross = Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 44)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(cross)

	hud_label = Label.new()
	hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_label)

	fire_panel = _panel("ОГОНЬ", Vector2(180, 180), 90, Color("ff4f4f"))
	exit_panel = _panel("Выход", Vector2(150, 56), 14, Color("8a8f98"))
	stick_base = _panel("", Vector2(160, 160), 80, Color("ffffff"))
	stick_knob = _panel("", Vector2(70, 70), 35, Color("ffffff"))
	stick_base.visible = false
	stick_knob.visible = false
	for n in [fire_panel, exit_panel, stick_base, stick_knob]:
		root.add_child(n)

	get_viewport().size_changed.connect(_layout)
	_layout()
	_update_hud()


func _layout() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	fire_rect = Rect2(Vector2(vs.x - 210.0, vs.y - 210.0), Vector2(180, 180))
	fire_panel.position = fire_rect.position
	exit_rect = Rect2(Vector2(20, 20), Vector2(150, 56))
	exit_panel.position = exit_rect.position
	hud_label.size = Vector2(520, 70)
	hud_label.position = Vector2(vs.x / 2.0 - 260.0, 14)


func _update_hud() -> void:
	var acc: int = 0
	if shots > 0:
		acc = int(100.0 * hits / shots)
	var wname: String = WEAPONS[slot]["name"]
	hud_label.text = "%s | убито: %d | точность: %d%%\nЗа тренировку: +%d монет" % [wname, kills, acc, mini(kills * 2, 100)]


# ---------- ввод ----------

func _input(event: InputEvent) -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if exit_rect.has_point(e.position):
				_exit()
			elif fire_rect.has_point(e.position):
				fire_finger = e.index
			elif e.position.x < vs.x * 0.45 and move_finger == -1:
				move_finger = e.index
				move_origin = e.position
				stick_base.position = e.position - Vector2(80, 80)
				stick_knob.position = e.position - Vector2(35, 35)
				stick_base.visible = true
				stick_knob.visible = true
			elif look_finger == -1:
				look_finger = e.index
		else:
			if e.index == fire_finger:
				fire_finger = -1
			if e.index == move_finger:
				move_finger = -1
				move_vec = Vector2.ZERO
				stick_base.visible = false
				stick_knob.visible = false
			if e.index == look_finger:
				look_finger = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == move_finger:
			move_vec = ((d.position - move_origin) / 80.0).limit_length(1.0)
			stick_knob.position = move_origin + move_vec * 80.0 - Vector2(35, 35)
		elif d.index == look_finger:
			yaw -= d.relative.x * 0.0045
			pitch = clampf(pitch - d.relative.y * 0.0045, -1.3, 1.3)


func _physics_process(delta: float) -> void:
	var dir: Vector2 = move_vec
	var kb: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb != Vector2.ZERO:
		dir = kb
	var wish: Vector3 = Basis(Vector3.UP, yaw) * Vector3(dir.x, 0.0, dir.y)
	player.velocity.x = wish.x * 6.5
	player.velocity.z = wish.z * 6.5
	if player.is_on_floor():
		player.velocity.y = -1.0
	else:
		player.velocity.y -= 22.0 * delta
	player.move_and_slide()
	player.rotation.y = yaw
	cam.rotation.x = pitch


func _process(delta: float) -> void:
	fire_cd -= delta
	if fire_finger >= 0 and fire_cd <= 0.0:
		_shoot()


# ---------- стрельба и эффекты ----------

func _shoot() -> void:
	var w: Dictionary = WEAPONS[slot]
	fire_cd = float(w["rate"])
	shots += 1
	_recoil()
	var from: Vector3 = cam.global_position
	var to: Vector3 = from + (-cam.global_transform.basis.z) * float(w["range"])
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player.get_rid()]
	var res: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if not res.is_empty():
		var pos: Vector3 = res["position"]
		var col: Object = res["collider"]
		var is_target: bool = col != null and col.has_meta("target")
		_spark(pos, is_target)
		if is_target:
			hits += 1
			var died: bool = col.call("hit", int(w["dmg"]))
			if died:
				kills += 1
			cross.modulate = Color("ff3030")
			create_tween().tween_property(cross, "modulate", Color.WHITE, 0.18)
	_update_hud()


func _recoil() -> void:
	flash.light_energy = 4.0
	create_tween().tween_property(flash, "light_energy", 0.0, 0.08)
	var tw := create_tween()
	tw.tween_property(view_model, "position:z", view_base_z + 0.07, 0.04)
	tw.tween_property(view_model, "position:z", view_base_z, 0.08)


func _spark(pos: Vector3, is_target: bool) -> void:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.03
	m.height = 0.06
	var mat := StandardMaterial3D.new()
	var c: Color = Color("ff5a3a") if is_target else Color("ffd27a")
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 3.0
	m.material = mat
	p.mesh = m
	p.amount = 14
	p.lifetime = 0.4
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -9.0, 0)
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func _exit() -> void:
	Game.coins += mini(kills * 2, 100)
	Game.save()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
