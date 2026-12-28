class_name WinChanceBar
extends Control
## The win chance bar in the middle of the top bar (docs/06 §6.20, D551): the red corner's share from the left, the
## blue's from the right, each with its %. What it shows is WinRead's rough read.

## The red corner's chance, 0 to 1.
var red: float = 0.5:
	set(value):
		red = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 22.0)
	tooltip_text = "Win chance: your assistant's rough read from the cards, the damage, the gas and the time left"


## "58%" for the red corner, "42%" for the blue.
func labels() -> Array[String]:
	var r: int = roundi(red * 100.0)
	return ["%d%%" % r, "%d%%" % (100 - r)]


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var split: float = roundf(w * red)
	draw_rect(Rect2(0.0, 0.0, w, h), DashboardLook.WIN_BLUE)
	draw_rect(Rect2(0.0, 0.0, split, h), DashboardLook.RED)
	var font: Font = DashboardLook.font()
	var fs: int = 15
	var text: Array[String] = labels()
	var base: float = (h + font.get_ascent(fs) - font.get_descent(fs)) / 2.0
	if split > 40.0:
		draw_string(font, Vector2(8.0, base), text[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#1a0d0d"))
	if w - split > 40.0:
		var tw: float = font.get_string_size(text[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(w - 8.0 - tw, base), text[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DashboardLook.TEXT)
