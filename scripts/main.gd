extends Control
## Главное меню с 3D-агентом, выбор карты, инвентарь, рынок, статистика.

const Ui = preload("res://scripts/ui.gd")
const AgentView = preload("res://scripts/agent_view.gd")

const SLOTS := ["rifle", "sniper", "pistol", "knife"]
const SLOT_NAMES := {"rifle": "Автомат", "sniper": "Снайперка", "pistol": "Пистолет", "knife": "Нож"}

var _agent: AgentView = null
var _orbit: Node3D = null
var _ring: MeshInstance3D = null
var _yaw: float = 0.4
var _time: float = 0.0
var _in_menu: bool = false


func _ready() -> void:
	theme = Ui.make_theme()
	_show_menu()


func _process(delta: float) -> void:
	if not _in_menu:
		return
	_time += delta
	if _agent != null:
		_agent.rotation.y = _yaw
		_agent.position.y = sin(_time * 1.6) * 0.03
	if _orbit != null:
		_orbit.rotation.y += delta * 0.5
	if _ring != null:
		_ring.scale = Vector3.ONE * (1.0 + sin(_time * 2.0) * 0.03)


func _input(event: InputEvent) -> void:
	if _in_menu and event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_yaw += d.relative.x * 0.01


# ---------- общие куски ----------

func _clear() -> void:
	_in_menu = false
	_agent = null
	_orbit = null
	_ring = null
	for c in get_children():
		c.queue_free()


func _margin() -> MarginContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	return margin


func _root(title: String) -> VBoxContainer:
	_clear()
	var bg := ColorRect.new()
	bg.color = Ui.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_margin().add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var t := _label(title, 36)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(_label("%d монет" % Game.coins, 28))
	return box


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 56)
	b.pressed.connect(cb)
	return b


func _label(text: String, size: int = 24) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l


func _list_box(box: VBoxContainer) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	return list


# ---------- 3D сцена меню ----------

func _mat(c: Color, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _omni(c: Color, pos: Vector3, energy: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = c
	o.position = pos
	o.light_energy = energy
	o.omni_range = 8.0
	return o


func _make_stage() -> SubViewportContainer:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	svc.add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d0a1a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a4a8a")
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var cam := Camera3D.new()
	cam.fov = 38.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.25, 4.2), Vector3(0, 0.95, 0))

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.0
	vp.add_child(key)
	vp.add_child(_omni(Color("ff4fa3"), Vector3(-2.2, 1.6, 1.8), 4.0))
	vp.add_child(_omni(Color("4fd0ff"), Vector3(2.2, 1.2, -1.6), 4.0))

	var act_id: String = str(Game.equipped.get(Game.active_slot, ""))
	var aura: Color = Game.RARITY_COLORS[Game.items[act_id]["rarity"]]

	# подиум и светящееся кольцо цвета редкости
	var pod := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.2
	pm.bottom_radius = 1.3
	pm.height = 0.15
	pod.mesh = pm
	pod.material_override = _mat(Color("1b1a26"))
	pod.position = Vector3(0, -0.075, 0)
	vp.add_child(pod)

	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.15
	tm.outer_radius = 1.3
	_ring.mesh = tm
	_ring.material_override = _mat(aura, 2.0)
	_ring.position = Vector3(0, 0.02, 0)
	vp.add_child(_ring)

	# кристаллы по орбите
	_orbit = Node3D.new()
	vp.add_child(_orbit)
	for i in range(8):
		var a: float = TAU * i / 8.0
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.12, 0.12)
		shard.mesh = bm
		shard.material_override = _mat(Color("ff4fa3") if i % 2 == 0 else Color("4fd0ff"), 2.0)
		shard.position = Vector3(cos(a) * 1.9, 0.5 + (i % 3) * 0.55, sin(a) * 1.9)
		shard.rotation_degrees = Vector3(i * 20.0, i * 35.0, 0)
		_orbit.add_child(shard)

	# искры вверх
	var p := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.02
	sm.height = 0.04
	sm.material = _mat(aura.lightened(0.4), 3.0)
	p.mesh = sm
	p.amount = 70
	p.lifetime = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.6
	p.direction = Vector3.UP
	p.spread = 30.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3(0, 0.3, 0)
	p.position = Vector3(0, 0.1, 0)
	vp.add_child(p)

	# агент с оружием в руках
	_agent = AgentView.new()
	vp.add_child(_agent)
	var aid: String = str(Game.equipped.get("agent", "agent_default"))
	_agent.build(aid, Game.item_color("agent"), Game.active_slot,
		Game.item_color(Game.active_slot), Game.item_color("gloves"))
	_agent.rotation.y = _yaw
	return svc


# ---------- главное меню ----------

func _show_menu() -> void:
	_clear()
	add_child(_make_stage())
	_in_menu = true
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin().add_child(row)
	row.add_child(_left_column())
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	row.add_child(_right_column())


func _left_column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(320, 0)
	col.add_theme_constant_override("separation", 8)
	col.add_child(_label("FROSTLINE", 44))
	col.add_child(_label("Ранг: %s  |  %d монет" % [Game.rank_name(), Game.coins], 22))
	var m: Dictionary = Game.current_map()
	var play := _btn("ТРЕНИРОВКА\nКарта: %s" % m["name"], _start_training)
	play.custom_minimum_size = Vector2(0, 84)
	play.add_theme_stylebox_override("normal", Ui.box(Ui.ACCENT.darkened(0.45), Ui.ACCENT, 16, 3))
	col.add_child(play)
	col.add_child(_btn("Выбор карты", _show_maps))
	col.add_child(_btn("Инвентарь", _show_inventory))
	col.add_child(_btn("Рынок", _show_market))
	col.add_child(_btn("Статистика", _show_stats))
	return col


func _right_column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(320, 0)
	col.add_theme_constant_override("separation", 8)
	var aid: String = str(Game.equipped.get("agent", "agent_default"))
	col.add_child(_label("Агент: %s" % Game.items[aid]["name"], 24))
	col.add_child(_label("Что в руках (крути агента пальцем):", 18))
	for s in SLOTS:
		col.add_child(_slot_button(s))
	return col


func _slot_button(slot: String) -> Button:
	var id: String = str(Game.equipped.get(slot, ""))
	var item: Dictionary = Game.items[id]
	var b := _btn("%s\n%s | %s" % [SLOT_NAMES[slot], item["weapon"], item["name"]], _pick_slot.bind(slot))
	b.custom_minimum_size = Vector2(0, 74)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", Game.RARITY_COLORS[item["rarity"]])
	if slot == Game.active_slot:
		b.add_theme_stylebox_override("normal", Ui.box(Color("2b1f3a"), Ui.ACCENT, 14, 3))
	return b


func _pick_slot(slot: String) -> void:
	Game.active_slot = slot
	Game.save()
	_show_menu()


func _start_training() -> void:
	Game.save()
	get_tree().change_scene_to_file("res://scenes/arena.tscn")


# ---------- карты ----------

func _show_maps() -> void:
	var box := _root("Выбор карты")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	for m in Game.maps:
		row.add_child(_map_card(m))
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	box.add_child(bottom)
	var back := _btn("Назад", _show_menu)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(back)
	var go := _btn("Начать тренировку", _start_training)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(go)


func _map_card(m: Dictionary) -> PanelContainer:
	var selected: bool = Game.selected_map == m["id"]
	var accent: Color = Game.col(m["accent"])
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border: Color = accent if selected else Color("3a4054")
	card.add_theme_stylebox_override("panel", Ui.box(Color("1c202b"), border, 16, 4 if selected else 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var sky := ColorRect.new()
	sky.color = Game.col(m["sky"])
	sky.custom_minimum_size = Vector2(0, 80)
	v.add_child(sky)
	var ground := ColorRect.new()
	ground.color = Game.col(m["floor"])
	ground.custom_minimum_size = Vector2(0, 50)
	v.add_child(ground)
	var strip := ColorRect.new()
	strip.color = accent
	strip.custom_minimum_size = Vector2(0, 8)
	v.add_child(strip)
	v.add_child(_label(m["name"], 28))
	v.add_child(_label("Размер: %d" % int(m["size"]), 20))
	var b := _btn("Выбрана" if selected else "Выбрать", _select_map.bind(m["id"]))
	b.disabled = selected
	v.add_child(b)
	return card


func _select_map(id: String) -> void:
	Game.selected_map = id
	Game.save()
	_show_maps()


# ---------- инвентарь, рынок, статистика ----------

func _item_row(item: Dictionary, btn_text: String, cb: Callable, disabled: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var sw := ColorRect.new()
	sw.color = Game.col(item["color"])
	sw.custom_minimum_size = Vector2(56, 56)
	row.add_child(sw)
	var l := _label("%s | %s\n%s" % [item["weapon"], item["name"], Game.rarity_name(item["rarity"])], 22)
	l.add_theme_color_override("font_color", Game.RARITY_COLORS[item["rarity"]])
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := _btn(btn_text, cb)
	b.custom_minimum_size = Vector2(230, 56)
	b.disabled = disabled
	row.add_child(b)
	return row


func _show_inventory() -> void:
	var box := _root("Инвентарь")
	var list := _list_box(box)
	for id in Game.owned:
		var item: Dictionary = Game.items[id]
		var on: bool = Game.equipped.get(item["slot"], "") == id
		list.add_child(_item_row(item, "Надето" if on else "Надеть", _equip.bind(id), on))
	box.add_child(_btn("Назад", _show_menu))


func _equip(id: String) -> void:
	Game.equip(id)
	_show_inventory()


func _show_market() -> void:
	var box := _root("Рынок")
	var list := _list_box(box)
	for id in Game.items:
		if id in Game.owned:
			continue
		var item: Dictionary = Game.items[id]
		var price: int = int(item["price"])
		list.add_child(_item_row(item, "Купить за %d" % price, _buy.bind(id), Game.coins < price))
	box.add_child(_btn("Назад", _show_menu))


func _buy(id: String) -> void:
	Game.buy(id)
	_show_market()


func _show_stats() -> void:
	var box := _root("Статистика")
	var s: Dictionary = Game.stats
	var matches: int = s["matches"]
	var wins: int = s["wins"]
	var kills: int = s["kills"]
	var deaths: int = s["deaths"]
	var wr: float = 0.0
	if matches > 0:
		wr = 100.0 * wins / matches
	var kd: float = float(kills)
	if deaths > 0:
		kd = float(kills) / deaths
	box.add_child(_label("Ранг: %s (%d)" % [Game.rank_name(), s["elo"]], 28))
	box.add_child(_label("Матчей: %d, побед: %d (%.0f%%)" % [matches, wins, wr], 28))
	box.add_child(_label("Убийств: %d, смертей: %d, K/D: %.2f" % [kills, deaths, kd], 28))
	box.add_child(_btn("Тестовый матч (боя пока нет, результат случайный)", _fake_match))
	box.add_child(_btn("Назад", _show_menu))


func _fake_match() -> void:
	Game.add_match(randf() < 0.5, randi_range(3, 25), randi_range(3, 20))
	_show_stats()
