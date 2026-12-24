extends Reference

const GOLD = Color(0.96, 0.78, 0.4)
const TEXT = Color(0.93, 0.95, 0.9)

static func box(bg, border = Color(0, 0, 0, 0), pad = 12, width = 2):
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(10)
	for side in [MARGIN_LEFT, MARGIN_RIGHT, MARGIN_TOP, MARGIN_BOTTOM]:
		s.set_default_margin(side, pad)
	return s

static func create():
	var t = Theme.new()
	var edge = Color(0.32, 0.45, 0.42)
	t.set_stylebox("panel", "PanelContainer", box(Color(0.04, 0.07, 0.08, 0.88), edge, 14))
	t.set_stylebox("normal", "Button", box(Color(0.09, 0.15, 0.16, 0.95), edge, 6))
	t.set_stylebox("hover", "Button", box(Color(0.15, 0.25, 0.25, 0.98), GOLD, 6))
	t.set_stylebox("pressed", "Button", box(Color(0.22, 0.29, 0.23, 1), GOLD, 6))
	t.set_stylebox("disabled", "Button", box(Color(0.07, 0.09, 0.1, 0.8), Color(0.2, 0.25, 0.25), 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_color_hover", "Button", GOLD)
	t.set_color("font_color_pressed", "Button", GOLD)
	t.set_color("font_color", "Label", TEXT)
	return t
