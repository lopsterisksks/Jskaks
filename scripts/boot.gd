extends Control
## Экран запуска: арт, название, снег, полоса загрузки, потом "Нажми, чтобы начать".

const Ui = preload("res://scripts/ui.gd")
const NEXT := "res://scenes/main.tscn"
const PRELOAD := ["res://scenes/main.tscn", "res://scenes/arena.tscn"]
const MIN_TIME := 3.2
const GAME_NAME := "FROSTLINE"
const STAGES := ["Загрузка данных", "Подготовка арен", "Сборка агентов", "Зажигаем огни", "Готово"]
const TIPS := [
	"Крути агента пальцем в главном меню",
	"Редкие скины можно купить на рынке",
	"В тренировке мишени двигаются, целься на опережение",
	"Снайперка бьёт сильнее, но стреляет медленно",
	"У каждой карты свои цвета и туман",
]

var _t: float = 0.0
var _progress: float = 0.0
var _go: bool = false
var _leaving: bool = false

var _bg: TextureRect
var _snow: CPUParticles2D
var _title: Label
var _sub: Label
var _stage: Label
var _tip: Label
var _percent: Label
var _track: Panel
var _fill: Panel
var _press: Label
var _fade: ColorRect


func _ready() -> void:
	theme = Ui.make_theme()
	_build()
	for p in PRELOAD:
		ResourceLoader.load_threaded_request(p)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _build() -> void:
	var base := ColorRect.new()
	base.color = Color("07040f")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)

	_bg = TextureRect.new()
	_bg.texture = load("res://assets/loading_bg.jpg")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	# затемнение снизу и сверху, чтобы читался текст
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.01, 0.08, 0.0))
	g.set_color(1, Color(0.03, 0.01, 0.08, 0.92))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 256
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# снег
	var sg := Gradient.new()
	sg.set_color(0, Color(1, 1, 1, 1))
	sg.set_color(1, Color(1, 1, 1, 0))
	var st := GradientTexture2D.new()
	st.gradient = sg
	st.fill = GradientTexture2D.FILL_RADIAL
	st.fill_from = Vector2(0.5, 0.5)
	st.fill_to = Vector2(1.0, 0.5)
	st.width = 16
	st.height = 16
	_snow = CPUParticles2D.new()
	_snow.texture = st
	_snow.amount = 140
	_snow.lifetime = 7.0
	_snow.preprocess = 7.0
	_snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_snow.direction = Vector2(0.15, 1.0)
	_snow.spread = 12.0
	_snow.gravity = Vector2.ZERO
	_snow.initial_velocity_min = 50.0
	_snow.initial_velocity_max = 130.0
	_snow.scale_amount_min = 0.3
	_snow.scale_amount_max = 0.9
	_snow.color = Color(0.9, 0.85, 1.0, 0.85)
	add_child(_snow)

	_title = _label(84, Color("f3eaff"))
	_title.text = GAME_NAME
	_title.add_theme_color_override("font_outline_color", Color("7a2cff"))
	_title.add_theme_constant_override("outline_size", 14)
	_sub = _label(24, Color("c9a8ff"))
	_sub.text = "W I N T E R   E D I T I O N"

	_stage = _label(22, Color("e6dcff"))
	_tip = _label(20, Color("a890d8"))
	_percent = _label(22, Color("ffffff"))

	_track = Panel.new()
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.25), 10, 2))
	add_child(_track)
	_fill = Panel.new()
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := Ui.box(Color("a45bff"), Color("d9b8ff"), 8, 0)
	fs.shadow_color = Color(0.64, 0.36, 1.0, 0.7)
	fs.shadow_size = 12
	_fill.add_theme_stylebox_override("panel", fs)
	add_child(_fill)

	_press = _label(30, Color("ffffff"))
	_press.text = "Нажми, чтобы начать"
	_press.visible = false

	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.01, 0.08, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)


func _layout() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	_snow.position = Vector2(vs.x / 2.0, -10.0)
	_snow.emission_rect_extents = Vector2(vs.x / 2.0, 1.0)
	_title.size = Vector2(vs.x, 100)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position = Vector2(0, vs.y * 0.52)
	_sub.size = Vector2(vs.x, 34)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.position = Vector2(0, vs.y * 0.52 + 100)
	var bar_w: float = minf(vs.x - 120.0, 760.0)
	var x0: float = (vs.x - bar_w) / 2.0
	var y0: float = vs.y - 86.0
	_track.position = Vector2(x0, y0)
	_track.size = Vector2(bar_w, 20)
	_fill.position = Vector2(x0 + 3.0, y0 + 3.0)
	_stage.position = Vector2(x0, y0 - 36.0)
	_stage.size = Vector2(bar_w - 90.0, 30)
	_percent.position = Vector2(x0 + bar_w - 80.0, y0 - 36.0)
	_percent.size = Vector2(80, 30)
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tip.position = Vector2(x0, y0 + 30.0)
	_tip.size = Vector2(bar_w, 30)
	_press.size = Vector2(vs.x, 40)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_press.position = Vector2(0, y0 - 14.0)


func _loaded() -> bool:
	for p in PRELOAD:
		var s := ResourceLoader.load_threaded_get_status(p)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


func _process(delta: float) -> void:
	_t += delta
	# медленный наезд на арт
	_bg.pivot_offset = _bg.size / 2.0
	_bg.scale = Vector2.ONE * (1.0 + 0.05 * (0.5 - 0.5 * cos(_t * 0.35)))
	# пульс названия
	_title.modulate = Color(1, 1, 1, 0.9 + 0.1 * sin(_t * 2.0))

	var time_p: float = clampf(_t / MIN_TIME, 0.0, 1.0)
	time_p = 1.0 - pow(1.0 - time_p, 2.0)
	var target: float = time_p if _loaded() else minf(time_p, 0.92)
	_progress = move_toward(_progress, target, delta * 0.7)

	var bar_w: float = _track.size.x - 6.0
	_fill.size = Vector2(maxf(bar_w * _progress, 0.0), 14.0)
	_percent.text = "%d%%" % int(_progress * 100.0)
	var idx: int = mini(int(_progress * 4.0), 3)
	_stage.text = STAGES[4] if _progress >= 0.999 else STAGES[idx]
	_tip.text = "Подсказка: " + TIPS[int(_t / 2.5) % TIPS.size()]

	if _progress >= 0.999 and not _go:
		_go = true
		_stage.visible = false
		_percent.visible = false
		_tip.visible = false
		_track.visible = false
		_fill.visible = false
		_press.visible = true
	if _go:
		_press.modulate = Color(1, 1, 1, 0.55 + 0.45 * sin(_t * 3.5))


func _input(event: InputEvent) -> void:
	if not _go or _leaving:
		return
	var tap: bool = event is InputEventScreenTouch and event.pressed
	var click: bool = event is InputEventMouseButton and event.pressed
	var key: bool = event is InputEventKey and event.pressed
	if tap or click or key:
		_leaving = true
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.45)
		tw.tween_callback(_start)


func _start() -> void:
	get_tree().change_scene_to_file(NEXT)
