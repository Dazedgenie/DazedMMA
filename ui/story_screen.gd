class_name StoryScreen
extends ChildhoodScreen
## A story scene between his amateur fights (docs/03 §11.8, D546), on the same card as his childhood's: what came up,
## three things you could do about it as his coach, then what came of it and what it changed, and *Carry on* back to
## the hub. It answers the scene waiting on the career (Story.pending) as soon as you pick.

## Carry on: back to the hub.
signal carried_on

var _career: Career
var _scene: Dictionary = {}
var _answered: bool = false
var _effects: HFlowContainer


func _init() -> void:
	super()
	_back.visible = false
	_start.visible = false
	_next.text = "Carry on"
	_outcome.add_theme_color_override("font_color", TEXT)  # What came of it is as often mixed as good.
	_effects = HFlowContainer.new()
	_effects.add_theme_constant_override("h_separation", 12)
	_effects.add_theme_constant_override("v_separation", 8)
	_outcome.get_parent().add_child(_effects)
	_outcome.get_parent().move_child(_effects, _outcome.get_index() + 1)


## Shows the scene waiting on this career. False, with nothing shown, when there isn't one.
func show_story(c: Career) -> bool:
	_career = c
	_scene = Story.shared().pending(c)
	_answered = false
	if _scene.is_empty():
		return false
	_age.text = "AGE %d · %s" % [c.age(), c.date_text().to_upper()]
	_title.text = Story.fill(c, String(_scene.title), _scene)
	_body.text = Story.fill(c, String(_scene.text), _scene)
	var words: Array = []
	for ch: Dictionary in _scene.choices:
		words.append(Story.fill(c, String(ch.text), _scene))
	_set_choices(words)
	for child: Node in _effects.get_children():
		_effects.remove_child(child)
		child.queue_free()
	_outcome.visible = false
	_effects.visible = false
	_next.visible = false
	portrait.show_fighter(c.profile())
	return true


func press_choice(n: int) -> void:
	if _answered or _scene.is_empty():
		return
	var ch: Dictionary = Story.shared().answer(_career, n)
	if ch.is_empty():
		return
	_answered = true
	_body.text += "\n\nYou: %s" % Story.fill(_career, String(ch.text), _scene)
	for b: Control in _choice_buttons():
		b.visible = false
	_outcome.text = Story.fill(_career, String(ch.outcome), _scene)
	_outcome.visible = true
	for e: Dictionary in Story.effects(ch, TrainingCamp.STAT_NAMES):
		_effects.add_child(_chip(String(e.text), GOOD if bool(e.good) else RED_CORNER))
	_effects.visible = true
	_next.visible = true
	FightHud.focus_later(_next)


func press_next() -> void:
	if _answered:
		carried_on.emit()


func text() -> String:
	var lines: Array[String] = [super()]
	if _effects.visible:
		for chip: Node in _effects.get_children():
			lines.append((chip.get_child(0) as Label).text)
	return "\n".join(lines)


static func _chip(words: String, colour: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	var style: StyleBoxFlat = FightHud._panel_style(Color(colour, 0.12))
	style.border_color = colour
	style.set_border_width_all(1)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	chip.add_theme_stylebox_override("panel", style)
	var label: Label = FightNightCard._label(17, colour)
	label.text = words
	chip.add_child(label)
	return chip
