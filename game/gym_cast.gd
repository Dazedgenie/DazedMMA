class_name GymCast
extends RefCounted
## Who's in the living gym this week and where (docs/03 §14.9, D562): your lad at what his week plan trains most, your
## stable and the gym's lads in the rooms their styles use, the coaches you've hired beside their rooms, and you at your
## desk. Presentation only: read from the career, never changing it.

## The most fighters drawn at once (each is a full body; the browser has to keep up).
const MOST: int = 9
## The room a session is done in, by its id first and then its kind.
const SESSION_ROOMS := { "clinch_work": "cage", "shark_tank": "cage", "film_study": "video" }
const KIND_ROOMS := { "striking": "bags", "grappling": "mats", "wrestling": "mats", "sparring": "ring", "conditioning": "weights",
	"recovery": "recovery" }
## Rooms that do in another's place.
const INSTEAD := { "ring": "cage", "cage": "ring" }
## Where a man trains by the coach his style needs (Staff.role_for_style), first choice first.
const STYLE_ROOMS := { "striking": ["ring", "cage", "bags", "weights"], "wrestling": ["mats", "cage", "weights", "bags"],
	"bjj": ["mats", "cage", "ring", "weights"] }
## Where a coach stands, by his role.
const COACH_ROOMS := { "striking": ["bags", "ring"], "wrestling": ["mats", "cage"], "bjj": ["mats", "cage"], "strength": ["weights"],
	"nutrition": ["recovery", "changing"] }
const HIS_SHORTS := Color("#b8332c")
const SHORTS: Array[Color] = [Color("#26282d"), Color("#2f6fc4"), Color("#c9962f"), Color("#3f7d5a"), Color("#70757d"), Color("#6b4a86")]
const COACH_SHIRT := Color("#274c77")
const YOUR_SHIRT := Color("#22252b")
const YOU := "you"
const COACH_FRAME := { "height_cm": 178, "reach_cm": 180, "build": "average" }


## Everyone to draw: each { id, name, kind ("him", "stable", "lad", "coach", "you"), profile, room, role, colour }.
## `places`: how many men each room takes (LivingGym.places), "" the open floor.
static func people(c: Career, places: Dictionary) -> Array:
	var free: Dictionary = places.duplicate()
	var out: Array = []
	_add(out, free, { "id": Career.FIGHTER_ID, "name": c.fighter_name(), "kind": "him", "profile": c.profile(), "colour": HIS_SHORTS }, his_rooms(c, free))
	if not c.gym.is_empty():
		var w: World = c.world()
		var others: Array = []
		for e: Dictionary in Stable.fighters(c.gym):
			others.append([e, "stable"])
		for lad: Dictionary in c.gym_lads():
			others.append([lad, "lad"])
		for i in others.size():
			if out.size() >= MOST:
				break
			var e: Dictionary = others[i][0]
			var face: Dictionary = w.profile(String(e.get("id", "")), c.week)
			if face.is_empty():
				face = { "id": String(e.get("id", "")), "name": String(e.get("name", "")), "stance": "orthodox",
					"home": NameLibrary.shared().country_id_of(String(e.get("country", ""))) }
			var rooms: Array = (STYLE_ROOMS.get(Staff.role_for_style(String(e.get("style", ""))), STYLE_ROOMS.striking) as Array).duplicate()
			if i == 0 and String(out[0].room) in ["ring", "cage", "mats"]:
				rooms.push_front(out[0].room)  # Somebody for him to train with.
			_add(out, free, { "id": String(e.get("id", "")), "name": String(e.get("name", "")), "kind": others[i][1], "profile": face,
				"colour": SHORTS[posmod(hash(String(e.get("id", ""))), SHORTS.size())] }, rooms)
		for coach: Dictionary in Staff.coaches(c.gym):
			var rooms: Array = (COACH_ROOMS.get(String(coach.get("role", "")), []) as Array).filter(func(r: String) -> bool: return places.has(r))
			if not rooms.is_empty():
				out.append({ "id": "coach_" + String(coach.role), "name": String(coach.get("name", "")), "kind": "coach", "role": "coach",
					"profile": CoachesView.face_profile(coach), "room": rooms[0], "colour": COACH_SHIRT })
	out.append({ "id": YOU, "name": c.coach_name, "kind": "you", "role": "you", "room": "", "colour": YOUR_SHIRT,
		"profile": { "id": "you_" + c.coach_name.to_snake_case(), "name": c.coach_name, "stance": "orthodox", "frame": COACH_FRAME.duplicate(),
			"home": NameLibrary.shared().country_id_of(String(c.about.get("country", ""))) } })
	return out


## The rooms he could be in this week, most trained first: his week plan's sessions counted by room, or the recovery room
## while he's hurt.
static func his_rooms(c: Career, places: Dictionary) -> Array:
	if c.trainee.injured_days > 0:
		return ["recovery"]
	var count: Dictionary = {}
	var lib := TrainingLibrary.shared()
	for day: Variant in lib.plan(c.week_plan).get("days", []):
		for id: Variant in day:
			var room: String = room_for(String(id), String(lib.session(String(id)).get("kind", "")), places)
			if room != "":
				count[room] = int(count.get(room, 0)) + 1
	var rooms: Array = count.keys()
	if count.size() > 1:
		count["recovery"] = 0  # Only when there's nothing else on his plan.
	rooms.sort_custom(func(a: String, b: String) -> bool: return int(count[a]) > int(count[b]) or (int(count[a]) == int(count[b]) and a < b))
	return rooms


## The room a session is done in, of the ones this gym has ("" for none).
static func room_for(session_id: String, kind: String, places: Dictionary) -> String:
	var room: String = String(SESSION_ROOMS.get(session_id, KIND_ROOMS.get(kind, "")))
	if places.has(room):
		return room
	return String(INSTEAD.get(room, "")) if places.has(INSTEAD.get(room, "-")) else ""


## Puts `who` in the first of `rooms` with a place free, else the open floor, else leaves him out.
static func _add(out: Array, free: Dictionary, who: Dictionary, rooms: Array) -> void:
	for room: String in rooms + [""]:
		if int(free.get(room, 0)) > 0:
			free[room] = int(free[room]) - 1
			who.room = room
			who.role = "fighter"
			out.append(who)
			return
