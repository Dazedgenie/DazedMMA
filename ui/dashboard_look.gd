class_name DashboardLook
extends RefCounted
## The Manager's dashboard look (docs/06 §6.20, D550, Kyle's pick of six directions): navy glass tiles with a faint blue
## edge, one teal accent for what's yours and what's working, and Saira Semi Condensed Bold (SIL Open Font License,
## ui/fonts/Saira-OFL.txt) for headings and numbers. The fight screen wears it first; the screens off the fight follow.

const PATH := "res://ui/fonts/SairaSemiCondensed-Bold.ttf"
## The tiles' backing over the cage, their edge and a tile inside a tile.
const GLASS := Color(0.047, 0.086, 0.149, 0.88)
const LINE := Color(0.47, 0.7, 1.0, 0.18)
const TILE := Color(1.0, 1.0, 1.0, 0.05)
## The accent: your gas, a call being acted on, a call that's working, the momentum line.
const TEAL := Color("#2dd4bf")
const TEAL_TEXT := Color("#7ae8d6")
const TEXT := Color("#e8eef6")
const MUTED := Color("#9fb0c6")
const QUIET := Color("#6b7a90")
## Something going badly (a call that keeps failing, an area half gone).
const AMBER := Color("#ffb44d")
## The corners: red and blue, and the win chance bar's blue half.
const RED := Color("#ff6b6b")
const BLUE := Color("#6aa8ff")
const WIN_BLUE := Color("#3a6fd8")
## An empty meter's track.
const TRACK := Color("#22324a")
const RADIUS: int = 12

static var _font: Font


static func font() -> Font:
	if _font == null:
		_font = load(PATH) as Font
		var symbols: Font = load(DisplayFont.SYMBOLS_PATH) as Font
		if symbols != null and not _font.fallbacks.has(symbols):
			var list: Array[Font] = _font.fallbacks.duplicate()
			list.append(symbols)
			_font.fallbacks = list
	return _font


## Sets a Label's or Button's font to the dashboard's font at this size.
static func apply(control: Control, font_size: int) -> void:
	control.add_theme_font_override("font", font())
	control.add_theme_font_size_override("font_size", font_size)


## A glass tile: rounded, the faint blue edge, `margin` inside.
static func glass_style(colour: Color = GLASS, margin: int = 14, radius: int = RADIUS) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(radius)
	style.border_color = LINE
	style.set_border_width_all(1)
	style.set_content_margin_all(margin)
	return style


## A button's box in each state (OffCage.STATES): a faint tile, edged in teal when hovered, filled teal when pressed or
## `on` (a call being acted on, the speed you're at).
static func button_box(state: String, on: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(8)
	box.set_border_width_all(1)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	box.bg_color = Color(1.0, 1.0, 1.0, 0.04)
	box.border_color = LINE
	if state.begins_with("hover"):
		box.bg_color = Color(1.0, 1.0, 1.0, 0.08)
		box.border_color = Color(TEAL, 0.55)
	if on or state.contains("pressed"):
		box.bg_color = Color(TEAL, 0.16)
		box.border_color = TEAL
	if state == "disabled":
		box.bg_color = Color(1.0, 1.0, 1.0, 0.02)
		box.border_color = Color(LINE, 0.08)
	return box
