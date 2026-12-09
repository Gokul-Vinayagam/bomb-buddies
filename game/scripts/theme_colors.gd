class_name Palette
extends RefCounted

const PINK := Color("ff3d81")
const BLUE := Color("2da8ff")
const LIME := Color("8bff3d")
const YELLOW := Color("ffd93d")
const ORANGE := Color("ff8a3d")
const PURPLE := Color("9b5cff")
const TEAL := Color("2dffd0")
const NAVY := Color("14143a")
const WHITE := Color("ffffff")
const MUTED := Color("b8c6ec")
const PANEL := Color("232350")
const CLEAR := Color(0, 0, 0, 0)
const PLAYERS: Array[Color] = [BLUE, ORANGE, TEAL, PINK, YELLOW, PURPLE]
const ARENAS: Array[Color] = [PINK, BLUE, TEAL]
const MARKERS: Array[String] = ["I", "II", "III", "IV", "V", "VI"]


static func make_theme() -> Theme:
	var theme: Theme = load("res://themes/global.tres").duplicate()
	theme.set_color("font_color", "Label", WHITE)
	theme.set_color("font_color", "Button", WHITE)
	theme.set_color("font_hover_color", "Button", WHITE)
	theme.set_color("font_pressed_color", "Button", NAVY)
	theme.set_color("font_color", "LineEdit", WHITE)
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	theme.set_color("font_color", "OptionButton", WHITE)
	theme.set_color("font_hover_color", "OptionButton", WHITE)
	theme.set_color("font_pressed_color", "OptionButton", NAVY)
	for style_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = TEAL if style_name == "pressed" else PANEL
		style.border_color = TEAL if style_name in ["hover", "focus"] else PURPLE
		style.set_border_width_all(2)
		style.set_corner_radius_all(16)
		style.content_margin_left = 20
		style.content_margin_right = 20
		style.content_margin_top = 12
		style.content_margin_bottom = 12
		theme.set_stylebox(style_name, "Button", style)
		theme.set_stylebox(style_name, "OptionButton", style)
		theme.set_stylebox(style_name, "LineEdit", style)
	return theme


static func material(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mat.emission_enabled = glow > 0.0
	mat.emission = color
	mat.emission_energy_multiplier = glow
	return mat
