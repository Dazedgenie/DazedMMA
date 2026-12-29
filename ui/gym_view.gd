class_name GymView
extends Control
## The living gym on the career's main screen (docs/03 §14.9, D562): LivingGym in its own 3D world behind the screen, a
## tag over each thing and each man, the camera easing in on what's picked and back, and the few seconds a week takes to
## go by (day into night and back, everyone training faster) with what happened coming up where it happened. The screen
## (CareerHub) says what the tags read and opens a panel for `picked`. Presentation only.

## A tag, a man or a room was clicked: one of LivingGym.spots' names.
signal picked(id: String)
## The week has gone by (or was skipped).
signal passed

## How long the camera takes to move (s), a week to go by, and longer for each week more, up to PASS_MOST.
const MOVE_SECONDS: float = 0.45
const PASS_SECONDS: float = 2.4
const PASS_EACH_MORE: float = 0.25
const PASS_MOST: float = 4.0
## How much faster everyone trains while it does.
const PASS_SPEED: float = 2.2
## What happened: how long it stays up (s), how far it rises (px) and the gap between one and the next at one spot (px).
const NOTE_SECONDS: float = 4.0
const NOTE_RISE: float = 26.0
const NOTE_GAP: float = 30.0
const DAYS: Array[String] = ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"]
## With more tags than this the quiet ones (the men's names, but his) only show under the mouse.
const MOST_TAGS: int = 12
const TAG := Color(0.05, 0.065, 0.09, 0.86)
const TAG_HOVER := Color(0.13, 0.17, 0.22, 0.95)

var gym: LivingGym
var viewport: SubViewport
## The tags: id → Button.
var tags: Dictionary = {}
var focused: String = ""
## A week going by: seconds left of it (0 when none is).
var passing: float = 0.0
## The part of the screen nothing covers (0 to 1), which the camera keeps its subject in.
var window := Rect2(0, 0, 1, 1)
var _pass_for: float = 0.0
var _career: Career
var _built_for: Array = []
var _cast: Array = []
var _tag_list: Array = []
var _from := Transform3D.IDENTITY
var _moved: float = 1.0
var _notes: Array = []
var _waiting_notes: Array = []
var _day: Label
## The man under the mouse.
var _under: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.handle_input_locally = false
	box.add_child(viewport)
	gym = LivingGym.new()
	viewport.add_child(gym)
	_day = Label.new()
	DisplayFont.apply(_day, 40)
	_day.add_theme_constant_override("outline_size", 8)
	_day.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_day.visible = false
	add_child(_day)


## Shows this career's gym with the people in it (GymCast.people) and these tags: each { id, text, sub ("" for none),
## colour, badge (a number, 0 for none), quiet (see MOST_TAGS) }.
## The 3D is built when it's next drawn, and only when the gym or who's in it has changed.
func show_career(c: Career, tag_list: Array, cast: Array) -> void:
	_career = c
	_tag_list = tag_list
	_cast = cast
	_make_tags()


## The gym's state the 3D is built from: a change rebuilds it.
static func gym_key(c: Career) -> Array:
	return [c.gym.get("place", ""), c.gym.get("name", ""), c.gym.get("rooms", {}).duplicate(), c.gym.get("building", {}).get("room", ""),
		c.gym.get("spots", {}).duplicate(true), trophies_of(c)]


## His medals, and a belt if he holds one.
static func trophies_of(c: Career) -> int:
	return c.medals.size() + (1 if c.pro and Titles.held_by(c.world(), Career.FIGHTER_ID) != "" else 0)


## Builds the 3D now if it's out of date (otherwise when it's next drawn).
func build_now() -> void:
	if _career == null:
		return
	var key: Array = gym_key(_career)
	var who: Array = []
	if _built_for.is_empty() or _built_for[0] != key:
		gym.show_gym(_career.gym if not _career.gym.is_empty() else { "place": "unit", "rooms": {} }, trophies_of(_career))
		_built_for = [key, []]
	for p: Dictionary in _cast:
		who.append([p.id, p.room, p.profile.get("look", {})])
	if _built_for[1] != who:
		_built_for[1] = who
		gym.show_people(_cast)
		_moved = 1.0
		gym.camera.transform = _view_of(focused)


## Moves the camera in on a thing ("" back to the whole gym), keeping it inside `p_window`.
func look_at(id: String, p_window: Rect2) -> void:
	if focused == id and window.is_equal_approx(p_window):
		return
	focused = id
	window = p_window
	_from = gym.camera.transform
	_moved = 0.0


func _view_of(id: String) -> Transform3D:
	var aspect: float = size.x / maxf(size.y, 1.0)
	return gym.wide_view(aspect, window) if id == "" else gym.close_view(id, aspect, window)


## Plays `weeks` weeks going by, then brings up `notes` ([spot, words, colour], in order).
func pass_weeks(weeks: int, notes: Array) -> void:
	clear_notes()
	_waiting_notes = notes
	_pass_for = minf(PASS_SECONDS + (weeks - 1) * PASS_EACH_MORE, PASS_MOST)
	passing = _pass_for
	_day.set_meta("weeks", weeks)


## Straight to the end of the week going by.
func skip() -> void:
	if passing > 0.0:
		passing = 0.0
		_end_pass()


## Drops a week going by and what it did: something else is shown now.
func stop() -> void:
	if passing > 0.0:
		passing = 0.0
		gym.set_day(0.0)
		_day.visible = false
	clear_notes()


func clear_notes() -> void:
	for n: Dictionary in _notes:
		(n.label as Label).queue_free()
	_notes.clear()
	_waiting_notes = []


func _end_pass() -> void:
	gym.set_day(0.0)
	_day.visible = false
	var at_spot: Dictionary = {}
	for n: Array in _waiting_notes:
		var label := Label.new()
		label.text = String(n[1])
		DisplayFont.apply(label, 24)
		label.add_theme_color_override("font_color", n[2])
		label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 0.95))
		label.add_theme_constant_override("outline_size", 10)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_notes.append({ "label": label, "spot": n[0], "row": int(at_spot.get(n[0], 0)), "left": NOTE_SECONDS })
		at_spot[n[0]] = int(at_spot.get(n[0], 0)) + 1
	_waiting_notes = []
	passed.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _career == null:
		return
	build_now()
	if passing > 0.0:
		passing = maxf(0.0, passing - delta)
		var share: float = 1.0 - passing / _pass_for
		gym.set_day(share)
		gym.step(minf(delta, 0.1) * PASS_SPEED)
		var weeks: int = int(_day.get_meta("weeks", 1))
		_day.text = DAYS[clampi(int(share * 7.0), 0, 6)] if weeks == 1 else "WEEK %d OF %d" % [clampi(int(share * weeks) + 1, 1, weeks), weeks]
		_day.visible = true
		_day.size = Vector2(size.x * window.size.x, 50.0)
		_day.position = Vector2(size.x * window.position.x, size.y * window.position.y + 6.0)
		if passing <= 0.0:
			_end_pass()
	else:
		gym.step(minf(delta, 0.1))
	if _moved < 1.0:
		_moved = minf(1.0, _moved + delta / MOVE_SECONDS)
		gym.camera.transform = _from.interpolate_with(_view_of(focused), ease(_moved, -2.0))
	elif not gym.camera.transform.is_equal_approx(_view_of(focused)):
		gym.camera.transform = _view_of(focused)
	_place_tags()
	_place_notes(delta)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_under = gym.thing_at(event.position / size, size.x / maxf(size.y, 1.0))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _under != "" and passing <= 0.0 else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if passing > 0.0:
			skip()
		else:
			picked.emit(gym.thing_at(event.position / size, size.x / maxf(size.y, 1.0)))


func _make_tags() -> void:
	var keep: Array = _tag_list.map(func(t: Dictionary) -> String: return String(t.id))
	for id: String in tags.keys():
		if not id in keep:
			(tags[id] as Button).queue_free()
			tags.erase(id)
	for t: Dictionary in _tag_list:
		var id: String = String(t.id)
		var b: Button = tags.get(id)
		if b == null:
			b = Button.new()
			b.focus_mode = Control.FOCUS_ALL
			b.pressed.connect(func() -> void: picked.emit(id))
			add_child(b)
			tags[id] = b
		var badge: int = int(t.get("badge", 0))
		var sub: String = String(t.get("sub", ""))
		b.text = ("%d  " % badge if badge > 0 else "") + String(t.text) + ("\n" + sub if sub != "" else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		DisplayFont.apply(b, 19 if String(t.get("size", "")) != "small" else 16)
		var colour: Color = t.get("colour", CareerHub.TEXT)
		for state: String in OffCage.STATES:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(colour.darkened(0.45), 0.95) if badge > 0 else (TAG_HOVER if state in ["hover", "focus", "pressed"] else TAG)
			box.set_corner_radius_all(5)
			box.set_content_margin_all(5)
			box.content_margin_left = 10
			box.content_margin_right = 10
			box.border_width_left = 3
			box.border_color = colour
			if state in ["hover", "focus"]:
				box.set_border_width_all(2)
				box.border_width_left = 3
			b.add_theme_stylebox_override(state, box)
		b.add_theme_color_override("font_color", CareerHub.TEXT)


## Each tag over its thing, pushed up clear of the ones already placed. Moved in on something, only its own tag stays.
func _place_tags() -> void:
	var done: Array[Rect2] = []
	var shown: Rect2 = Rect2(window.position * size, window.size * size)
	for t: Dictionary in _tag_list:
		var b: Button = tags[String(t.id)]
		b.visible = passing <= 0.0 and gym.spots.has(String(t.id)) and (focused == "" or focused == String(t.id)) \
			and (_tag_list.size() <= MOST_TAGS or not bool(t.get("quiet", false)) or String(t.id) in [focused, _under])
		if not b.visible:
			continue
		b.reset_size()
		var at: Vector2 = gym.camera.unproject_position(gym.spots[String(t.id)]) * (size / Vector2(viewport.size).max(Vector2.ONE)) - b.size * Vector2(0.5, 1.0)
		at = at.clamp(shown.position, (shown.end - b.size).max(shown.position))
		var rect := Rect2(at, b.size)
		for i in 14:
			var hit: Array = done.filter(func(d: Rect2) -> bool: return d.intersects(rect.grow(2.0)))
			if hit.is_empty():
				break
			rect.position.y = (hit[0] as Rect2).position.y - rect.size.y - 4.0
		done.append(rect)
		b.position = rect.position


func _place_notes(delta: float) -> void:
	for n: Dictionary in _notes:
		n.left -= delta
		var label: Label = n.label
		var at: Vector3 = gym.spots.get(n.spot, Vector3(0, 1.5, 0))
		var up: float = NOTE_RISE * (1.0 - float(n.left) / NOTE_SECONDS) + 44.0 + float(n.row) * NOTE_GAP
		label.position = gym.camera.unproject_position(at) * (size / Vector2(viewport.size).max(Vector2.ONE)) - Vector2(label.size.x * 0.5, label.size.y + up)
		label.position.x = clampf(label.position.x, window.position.x * size.x, maxf(window.position.x * size.x, window.end.x * size.x - label.size.x))
		label.modulate.a = clampf(float(n.left) / 0.8, 0.0, 1.0)
		if n.left <= 0.0:
			label.queue_free()
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.left > 0.0)
