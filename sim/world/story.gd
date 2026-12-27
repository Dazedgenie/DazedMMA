class_name Story
extends RefCounted
## The story scenes of his amateur years (docs/03 §11.8, D546): between his fights, from his first one until he turns
## pro, something comes up in his life or at the gym and you, his coach, say how to handle it. The scenes are in
## data/stories/ (docs/09 story@1), each with three choices, and every choice gives something and costs something: a
## point or two of a stat, a personality nudge, some money, members at the gym or a tired week.
##
## A scene comes in as an event of a week between fights (Career.run_week), when none of his fights is booked or on
## offer, GAP_MIN to GAP_MAX weeks after the last one. It waits on the career (`story.pending`) until it's answered.
## Which one: a scene is played once a career, only when its `when` fits (matches()), and one about something that
## happened to him (his dad, a loss, a choice you made earlier) is SPECIFIC_WEIGHT times as likely as any other. A
## `must` scene comes as soon as it fits.
##
## The career keeps it all in `story` (docs/09 career@1): { next (the first week another can come), pending (a scene id
## or ""), told: [{ scene, choice, week }] }. Pure and seeded: the same career draws the same scenes.

const DEFAULT_DIR := "res://data/stories/"
## Weeks from one scene to the next, at least and at most.
const GAP_MIN: int = 6
const GAP_MAX: int = 9
## A scene whose `when` is about him in particular (SPECIFIC) is this many times as likely as one that isn't.
const SPECIFIC_WEIGHT: float = 4.0
const SPECIFIC: Array[String] = ["person", "last", "chose", "discipline_below", "ego_above"]
## What a scene's `when` can ask for (matches()).
const CONDITIONS: Array[String] = ["ages", "fights", "school", "summer", "person", "last", "chose", "discipline_below", "ego_above"]
## What a choice can do (apply()).
const EFFECTS: Array[String] = ["stats", "personality", "money", "gym_money", "members", "fatigue"]
## The words a scene's text can hold in braces (fill()).
const WORDS: Array[String] = ["name", "coach", "gym", "town", "person", "role", "rival"]
const STAT_MIN: float = 1.0
const STAT_MAX: float = 100.0
## Each personality axis as what a choice did to him: [up, down].
const AXIS_WORDS := {
	"discipline": ["More disciplined", "Less disciplined"], "ego": ["Bigger ego", "Smaller ego"],
	"coachable": ["Listens to you more", "Listens to you less"], "loyal": ["More loyal", "Less loyal"],
}

static var _default: Story

var _scenes: Dictionary = {}  # id → story@1


static func load_dir(dir_path: String = DEFAULT_DIR) -> Story:
	var library := Story.new()
	var files: PackedStringArray = DirAccess.get_files_at(dir_path)
	files.sort()
	for file in files:
		if file.ends_with(".json"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir_path.path_join(file)))
			if parsed is Dictionary:
				library.add(parsed)
	return library


static func shared() -> Story:
	if _default == null:
		_default = load_dir()
	return _default


func add(scene_in: Dictionary) -> void:
	_scenes[String(scene_in.id)] = scene_in


func scene(id: String) -> Dictionary:
	return _scenes.get(id, {})


func ids() -> Array:
	var out: Array = _scenes.keys()
	out.sort()
	return out


## The scene waiting for an answer ({} when there's none).
func pending(c: Career) -> Dictionary:
	return scene(String(c.story.get("pending", "")))


## Whether a new scene can come this week: an amateur who's had a fight, nothing booked, nothing on offer and nothing
## waiting, and long enough since the last one.
static func is_time(c: Career) -> bool:
	return not c.pro and not c.fights.is_empty() and c.booked.is_empty() and c.offers.is_empty() \
		and String(c.story.get("pending", "")) == "" and c.week >= int(c.story.get("next", 0))


## The week's scene, if it's time for one and one fits: it's put on the career, waiting. Returns its id, or "".
func come_up(c: Career) -> String:
	if not is_time(c):
		return ""
	var pool: Array = ids().filter(func(id: String) -> bool: return not told(c, id) and matches(c, scene(id).get("when", {})))
	if pool.is_empty():
		return ""
	var must: Array = pool.filter(func(id: String) -> bool: return bool(scene(id).get("must", false)))
	if not must.is_empty():
		pool = must
	var rng: RandomNumberGenerator = _dice(c, "story")
	var weights: Array = pool.map(func(id: String) -> float:
		var when: Dictionary = scene(id).get("when", {})
		return SPECIFIC_WEIGHT if SPECIFIC.any(func(k: String) -> bool: return when.has(k)) else 1.0)
	var roll: float = rng.randf() * weights.reduce(func(sum: float, w: float) -> float: return sum + w, 0.0)
	var picked: String = pool[-1]
	for i in pool.size():
		roll -= weights[i]
		if roll < 0.0:
			picked = pool[i]
			break
	c.story.pending = picked
	return picked


## Whether scene `id` has already been played in this career.
static func told(c: Career, id: String) -> bool:
	return (c.story.get("told", []) as Array).any(func(t: Dictionary) -> bool: return String(t.get("scene", "")) == id)


## Whether he is what a scene's `when` asks for: every condition it has.
##
##   ages              [from, to] in whole years
##   fights            [at least, at most] amateur fights had
##   school, summer    true or false: still at school; in the summer holidays
##   person            the roles from his childhood, one of which he must have
##   last              how his last fight went: win, loss or stopped (a KO or TKO loss)
##   chose             "scene/choice": you picked that earlier (one of them, in a list)
##   discipline_below, ego_above   his personality
static func matches(c: Career, when: Dictionary) -> bool:
	for key: String in when:
		var want: Variant = when[key]
		var fits: bool = false
		match key:
			"ages":
				fits = c.age() >= int(want[0]) and c.age() <= int(want[1])
			"fights":
				fits = c.fights.size() >= int(want[0]) and c.fights.size() <= int(want[1])
			"school":
				fits = School.at_school(c) == bool(want)
			"summer":
				fits = (School.at_school(c) and School.on_holiday(c)) == bool(want)
			"person":
				fits = not person(c, want).is_empty()
			"last":
				fits = _last_was(c, String(want))
			"chose":
				fits = (c.story.get("told", []) as Array).any(func(t: Dictionary) -> bool:
					return "%s/%s" % [t.get("scene", ""), t.get("choice", "")] in (want as Array))
			"discipline_below":
				fits = float(c.fighter.get("personality", {}).get("discipline", 0)) < float(want)
			"ego_above":
				fits = float(c.fighter.get("personality", {}).get("ego", 0)) > float(want)
		if not fits:
			return false
	return true


static func _last_was(c: Career, how: String) -> bool:
	if c.fights.is_empty():
		return false
	var last: Dictionary = c.fights[-1]
	if how == "stopped":
		return String(last.get("result", "")) == "loss" and String(last.get("method", "")) in [Aftermath.KO, Aftermath.TKO]
	return String(last.get("result", "")) == how


## The first person from his childhood with one of these roles ({} when he has none of them).
static func person(c: Career, roles: Array) -> Dictionary:
	for p: Variant in c.childhood.get("people", []):
		if p is Dictionary and String(p.get("role", "")) in roles:
			return p
	return {}


## A scene's words about him: {name} his first name, {coach} you, {gym} your gym, {town} his hometown, {person} who the
## scene is about ("his dad, Gary"), {role} the same without the name ("his dad") and {rival} the last man he fought.
static func fill(c: Career, words: String, scene_in: Dictionary = {}) -> String:
	var who: Dictionary = person(c, scene_in.get("when", {}).get("person", []))
	var role: String = "his %s" % String(who.get("role", "friend")).to_lower()
	if String(who.get("role", "")) == "Thai trainer":
		role = "his Thai trainer"
	var named: String = role
	if String(who.get("name", "")) != "":
		named += ", %s," % String(who.name).get_slice(" ", 0)
	var rival: Dictionary = c.opponents.get(String(c.fights[-1].get("opponent", "")), {}) if not c.fights.is_empty() else {}
	var out: String = words.format({ "name": c.fighter_name().get_slice(" ", 0), "coach": c.coach_name if c.coach_name != "" else "Coach",
		"gym": String(c.gym.get("name", "the gym")), "town": String(c.about.get("hometown", "town")), "person": named, "role": role,
		"rival": String(rival.get("name", "the last man")) })
	for i in range(out.length() - 1):  # A sentence starting with "his dad" starts with a capital.
		if i == 0 or (i >= 2 and out[i - 1] in [" ", "\n"] and out[i - 2] in [".", "?", "!", "\n"]):
			out[i] = out[i].to_upper()
	return out


## Answers the scene waiting with choice `n`: what it does to him and the gym happens now, and the next scene can come
## GAP_MIN to GAP_MAX weeks on. Returns the choice ({} when nothing's waiting or there's no such choice).
func answer(c: Career, n: int) -> Dictionary:
	var s: Dictionary = pending(c)
	if s.is_empty() or n < 0 or n >= (s.choices as Array).size():
		return {}
	var ch: Dictionary = s.choices[n]
	apply(c, ch)
	if not c.story.get("told") is Array:
		c.story.told = []
	c.story.told.append({ "scene": String(s.id), "choice": String(ch.id), "week": c.week })
	c.story.pending = ""
	c.story.next = c.week + _dice(c, "next story").randi_range(GAP_MIN, GAP_MAX)
	return ch


## What a choice does (EFFECTS). Stats stay STAT_MIN to STAT_MAX and his Chin under its limit, personality -100 to 100,
## his savings and the gym's members never below 0.
static func apply(c: Career, ch: Dictionary) -> void:
	for id: String in ch.get("stats", {}):
		var most: float = minf(STAT_MAX, c.trainee.chin_max) if id == "chin" and c.trainee.chin_max != ChinLimit.NONE else STAT_MAX
		c.trainee.stats[id] = clampf(c.trainee.stat(id) + float(ch.stats[id]), STAT_MIN, maxf(most, c.trainee.stat(id)))
	for axis: String in ch.get("personality", {}):
		c.set_personality(axis, int(c.fighter.get("personality", {}).get(axis, 0)) + int(ch.personality[axis]))
	c.money = maxi(0, c.money + int(ch.get("money", 0)))
	if not c.gym.is_empty():
		c.gym_money += int(ch.get("gym_money", 0))
		c.gym.members = clampi(int(c.gym.get("members", 0)) + int(ch.get("members", 0)), 0, maxi(Gym.cap(c.gym), int(c.gym.get("members", 0))))
	c.trainee.fatigue = clampf(c.trainee.fatigue + float(ch.get("fatigue", 0)), 0.0, 100.0)


## What a choice did, for the card after it: [{ text, good }], good things first.
static func effects(ch: Dictionary, stat_names: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in ch.get("stats", {}):
		out.append({ "text": "%s %+d" % [String(stat_names.get(id, id.capitalize())), int(ch.stats[id])], "good": float(ch.stats[id]) > 0.0 })
	for axis: String in ch.get("personality", {}):
		var up: bool = float(ch.personality[axis]) > 0.0
		out.append({ "text": String(AXIS_WORDS[axis][0 if up else 1]), "good": up != (axis == "ego") })
	for key: String in ["money", "gym_money"]:
		var dollars: int = int(ch.get(key, 0))
		if dollars != 0:
			out.append({ "text": "%s$%d %s" % ["+" if dollars > 0 else "-", absi(dollars), "in his pocket" if key == "money" else "for the gym"], "good": dollars > 0 })
	var members: int = int(ch.get("members", 0))
	if members != 0:
		out.append({ "text": "%+d member%s at the gym" % [members, "" if absi(members) == 1 else "s"], "good": members > 0 })
	var tired: int = int(ch.get("fatigue", 0))
	if tired != 0:
		out.append({ "text": "More tired" if tired > 0 else "Rested", "good": tired < 0 })
	var good: Array[Dictionary] = out.filter(func(e: Dictionary) -> bool: return bool(e.good))
	good.append_array(out.filter(func(e: Dictionary) -> bool: return not bool(e.good)))
	return good


## Each scene played, oldest first, as his card tells it (a choice's `told`): "Mar 2027: You sent him home to study for his exams."
func story_lines(c: Career) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in c.story.get("told", []):
		for ch: Dictionary in scene(String(t.get("scene", ""))).get("choices", []):
			if String(ch.id) == String(t.get("choice", "")):
				var d: Dictionary = c.date(0, int(t.week))
				out.append("%s %d: %s" % [Career.MONTHS[int(d.month) - 1], int(d.year), fill(c, String(ch.told), scene(String(t.scene)))])
	return out


static func _dice(c: Career, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s:%d:%d" % [what, c.career_seed, c.week]).hash()
	return rng
