extends RefCounted
## Тема интерфейса: тёмные карточки с цветной рамкой.

const BG := Color("12141b")
const PANEL := Color("1c202b")
const ACCENT := Color("ff4fa3")
const TEXT := Color("eef1f7")


static func box(bg: Color, border: Color, radius: int = 14, border_w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("normal", "Button", box(PANEL, Color("3a4054")))
	t.set_stylebox("hover", "Button", box(Color("262c3b"), ACCENT))
	t.set_stylebox("pressed", "Button", box(ACCENT.darkened(0.5), ACCENT))
	t.set_stylebox("disabled", "Button", box(Color("171a22"), Color("262a36")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("6b7385"))
	t.set_font_size("font_size", "Button", 24)
	t.set_color("font_color", "Label", TEXT)
	t.set_font_size("font_size", "Label", 24)
	t.set_stylebox("panel", "PanelContainer", box(Color(0.07, 0.08, 0.11, 0.85), Color("3a4054"), 16))
	return t
