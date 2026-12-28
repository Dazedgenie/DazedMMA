class_name LivingGym
extends Node3D
## Your gym in 3D (docs/03 §14.9, D561; Kyle's pick from the five D560 looks): the place you opened (a garage, a unit
## or an old hall), cut open toward the camera, with every room you've built standing on its own floor squares (the
## same ones as the floor plan, Gym.spots) and looking better at each level, a room being worked on taped off, and the
## front of the gym along the near side with your desk, the noticeboard, the trophy shelf, the TV and the door.
##
## show_gym(gym) builds it, show_people(...) puts men in it, step(delta) moves them. `spots` has a point over each
## thing for a tag. Drawn in code; presentation only.

## A floor square's side and how deep the front of the gym is (m).
const CELL: float = 4.4
const FRONT: float = 3.4
const WALL_HEIGHT := { "garage": 2.9, "unit": 3.6, "hall": 4.6 }
## The camera: which way it looks from (a direction, the gym at its middle), its lens, and the room left round it.
const VIEW_FROM := Vector3(0.52, 0.62, 1.0)
const VIEW_FOV: float = 26.0
const VIEW_ROOM: float = 1.05
## Where the gym's name hangs along the left wall (a share of the depth from the middle, + toward the front).
const SIGN_AT: float = 0.05
## How far back it stands when it moves in on a thing (m).
const CLOSE: float = 9.5
## Each place's colours: floor, its lines, back wall, side wall, the band along the bottom, the trim, the light.
const PLACES := {
	"garage": { "floor": "#6b6a67", "lines": "#5d5c59", "wall": "#8a5f4d", "side": "#79523f", "band": "#5f6266",
		"trim": "#4a4c50", "ambient": "#a3a9b8", "energy": 0.36, "sun": 0.28, "sky": "#15171b" },
	"unit": { "floor": "#70757a", "lines": "#62676c", "wall": "#b9bcb8", "side": "#a6aaa7", "band": "#3f5a73",
		"trim": "#e4e6e2", "ambient": "#b4c0cf", "energy": 0.4, "sun": 0.42, "sky": "#161a20" },
	"hall": { "floor": "#7a5b40", "lines": "#684c34", "wall": "#a39680", "side": "#8e826f", "band": "#1d4f52",
		"trim": "#e8d7b5", "ambient": "#b9b0c4", "energy": 0.4, "sun": 0.42, "sky": "#1d1512" },
}
## Places to train in each room (the bags have one a bag, up to 3).
const ROOM_PLACES := { "mats": 4, "ring": 2, "cage": 2 }
const RED := "#b8332c"
const BLUE := "#2f6fc4"
const CREAM := "#ded8ca"
const STEEL := "#7f858d"
const DARK := "#26282d"
const WOOD := "#7a4a2a"

var gym: Dictionary = {}
var place_id: String = "unit"
## Over each thing, for its tag: a room's id, "desk", "board", "tv", "trophies", "door" and each man's id → Vector3.
var spots: Dictionary = {}
## Where men can train, by room: id → Array of { at, toward (Vector2), height, drill }.
var stations: Dictionary = {}
## Everyone in the gym: id → GymMan.
var men: Dictionary = {}
## The trophies on the shelf (his medals and belts).
var trophies: int = 0
var camera: Camera3D
## The whole gym's size on the floor (m): x across, y deep (the front of the gym in it).
var floor_size := Vector2.ZERO
var _set: Node3D
var _materials: Dictionary = {}
var _batches: Dictionary = {}
var _cube := BoxMesh.new()
var _round := CylinderMesh.new()
var _sun: DirectionalLight3D
var _sky: Environment
var _lamps: Array = []
var _areas: Dictionary = {}
## The bags, swinging: [pivot, how far, how fast].
var _bags: Array = []
var _time: float = 0.0


func _init() -> void:
	_cube.size = Vector3.ONE
	_round.top_radius = 1.0
	_round.bottom_radius = 1.0
	_round.height = 1.0
	_round.radial_segments = 16
	camera = Camera3D.new()
	camera.fov = VIEW_FOV
	add_child(camera)


## Builds the gym (Career.gym), with this many cups on the shelf. Everyone in it leaves: show_people puts them back.
func show_gym(p_gym: Dictionary, p_trophies: int = 0) -> void:
	gym = p_gym
	trophies = p_trophies
	place_id = String(gym.get("place", "unit"))
	if not PLACES.has(place_id):
		place_id = "unit"
	if _set != null:
		remove_child(_set)
		_set.queue_free()
	_set = Node3D.new()
	add_child(_set)
	spots.clear()
	stations.clear()
	men.clear()
	_bags.clear()
	_lamps.clear()
	_areas.clear()
	_materials.clear()
	var grid: Vector2i = Gym.grid_of(maxi(4, Gym.floor_size(gym)))
	floor_size = Vector2(grid.x * CELL, grid.y * CELL + FRONT)
	_shell()
	_front()
	var squares: Dictionary = Gym.spots(gym)
	for id: String in squares:
		var area: Rect2 = room_area(squares[id])
		_areas[id] = area
		if Gym.working_level(gym, id) > 0:
			_room(id, Gym.level(gym, id), area)
		else:
			_works(area)
		spots[id] = Vector3(area.get_center().x, 2.3, area.get_center().y)
		stations["coach:" + id] = _coach_spots(id, area)
	_flush()
	camera.transform = wide_view()


## The floor (x, z) a room's squares cover, a little in from their edges.
func room_area(squares: Array) -> Rect2:
	var out := Rect2()
	for i in squares.size():
		var one := Rect2(Vector2(squares[i]) * CELL - floor_size * 0.5, Vector2(CELL, CELL))
		out = one if i == 0 else out.merge(one)
	return out.grow(-0.2)


## Puts people in the gym: each { id, profile, room ("" for the open floor at the front), role ("fighter", "coach", or
## "you" at your desk), colour (his shorts or his shirt, may be left out) }. A fighter takes the next free place to train
## in his room; one with nobody to pair with shadow boxes. Returns the ids that found a place.
func show_people(people: Array) -> Array[String]:
	for id: String in men:
		(men[id] as Node3D).queue_free()
		spots.erase(id)
	men.clear()
	var taken: Dictionary = {}
	var places: Array = []
	for p: Dictionary in people:
		var where: String = String(p.get("room", ""))
		var list: Array = stations.get(where, [])
		if String(p.get("role", "fighter")) != "fighter":
			where = "desk" if p.role == "you" else "coach:" + where
			list = stations.get(where, stations.get("desk", []))
		var n: int = int(taken.get(where, 0))
		if n >= list.size():
			continue
		taken[where] = n + 1
		places.append([p, list[n], where, n])
	var out: Array[String] = []
	for place: Array in places:
		var p: Dictionary = place[0]
		var s: Dictionary = place[1]
		var n: int = place[3]
		var drill: String = s.drill
		if s.has("pair") and (n ^ 1) >= int(taken[place[2]]):
			drill = "shadow"
		var man := GymMan.new()
		_set.add_child(man)
		var start: float = 0.0 if s.has("pair") else n * 17.0 + men.size() * 11.0
		man.set_up(p.profile, drill, s.at, s.toward, s.height, p.get("colour", Color(DARK)), start, String(p.get("role", "fighter")) != "fighter")
		men[String(p.id)] = man
		spots[String(p.id)] = Vector3(s.at.x, s.height + 2.1, s.at.y)
		out.append(String(p.id))
	return out


## How many fighters each room of a gym has places for, and "" the open floor at the front, without building it (the
## same as its `stations`).
static func places(g: Dictionary) -> Dictionary:
	var out: Dictionary = { "": open_places(Gym.grid_of(maxi(4, Gym.floor_size(g))).x * CELL) }
	for id: String in Gym.spots(g):
		if Gym.working_level(g, id) > 0:
			out[id] = mini(Gym.level(g, id) + 1, 3) if id == "bags" else int(ROOM_PLACES.get(id, 1))
	return out


## Places on the open floor of a gym `wide` metres across.
static func open_places(wide: float) -> int:
	return maxi(1, int((wide - 5.6) / 1.8))


## The light at `share` of the way through a day and night (0 and 1 the usual light, night in the middle), for a week
## going by.
func set_day(share: float) -> void:
	if _sun == null:
		return
	var look: Dictionary = PLACES[place_id]
	var night: float = 0.5 - 0.5 * cos(TAU * share)
	_sun.light_energy = float(look.sun) * (1.0 - 0.95 * night)
	_sun.light_color = Color("#ffe0be").lerp(Color("#ff9a5a"), clampf(night * 2.0, 0.0, 1.0))
	_sun.rotation_degrees.y = 58.0 + 70.0 * sin(TAU * share)
	_sky.ambient_light_energy = float(look.energy) * (1.0 - 0.6 * night)
	_sky.ambient_light_color = Color(look.ambient).lerp(Color("#6f80b0"), night)
	for l: Array in _lamps:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * (1.0 + 0.8 * night)
	if _materials.has("day"):
		(_materials["day"] as StandardMaterial3D).albedo_color = Color(_materials["day"].get_meta("day")).lerp(Color("#101a33"), night)


## What's under a point of the picture (`share`: 0 to 1 across and down): the nearest man, thing or room, "" for none.
func thing_at(share: Vector2, aspect: float) -> String:
	var up: float = tan(deg_to_rad(VIEW_FOV) * 0.5)
	var ray: Vector3 = camera.transform.basis * Vector3((share.x * 2.0 - 1.0) * up * aspect, (1.0 - share.y * 2.0) * up, -1.0).normalized()
	var best: String = ""
	var nearest: float = 0.75
	for id: String in spots:
		if _areas.has(id):
			continue
		var at: Vector3 = spots[id] - Vector3(0.0, 1.05, 0.0)
		var off: float = (at - camera.position).cross(ray).length()
		if off < nearest:
			nearest = off
			best = id
	if best != "" or ray.y >= 0.0:
		return best
	var hit: Vector3 = camera.position - ray * (camera.position.y / ray.y)
	for id: String in _areas:
		if (_areas[id] as Rect2).has_point(Vector2(hit.x, hit.z)):
			return id
	return ""


## Moves the men and the bags on by `delta` seconds.
func step(delta: float) -> void:
	_time += delta
	for id: String in men:
		(men[id] as GymMan).step(delta)
	for b: Array in _bags:
		(b[0] as Node3D).rotation.x = float(b[1]) * sin(_time * float(b[2]))


## Where the camera stands to see the whole gym inside `window` (the part of the picture, 0 to 1, that nothing covers),
## for a picture `aspect` as wide as it's high.
func wide_view(aspect: float = 16.0 / 9.0, window: Rect2 = Rect2(0, 0, 1, 1)) -> Transform3D:
	var tall: float = float(WALL_HEIGHT[place_id])
	var corners: Array[Vector3] = []
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			for y: float in [-0.3, tall if x < 0.0 or z < 0.0 else 0.0]:
				corners.append(Vector3(x * floor_size.x, y, z * floor_size.y))
	var from: Vector3 = VIEW_FROM.normalized()
	var turn := Basis.looking_at(-from)
	var up: float = tan(deg_to_rad(VIEW_FOV) * 0.5)
	var middle: Vector2 = _middle_of(window, aspect)
	var at := Vector3(0.0, tall * 0.25, 0.0)
	var back: float = 40.0
	for i in 8:  # Slide it to the middle of what it sees and step back until that fits.
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for c in corners:
			var p: Vector3 = turn.inverse() * (c - at - from * back)
			var seen := Vector2(p.x, p.y) / -p.z / up
			low = low.min(seen)
			high = high.max(seen)
		var off: Vector2 = ((low + high) * 0.5 - middle) * up * back
		at += turn * Vector3(off.x, off.y, 0.0)
		back *= maxf((high.x - low.x) * 0.5 / (aspect * window.size.x), (high.y - low.y) * 0.5 / window.size.y) * VIEW_ROOM
	return Transform3D(turn, at + from * back)


## Where the camera stands when it moves in on one thing (`spots`' names), in the middle of `window`.
func close_view(id: String, aspect: float = 16.0 / 9.0, window: Rect2 = Rect2(0, 0, 1, 1)) -> Transform3D:
	if not spots.has(id):
		return wide_view(aspect, window)
	var from: Vector3 = VIEW_FROM.normalized()
	var turn := Basis.looking_at(-from)
	var back: float = CLOSE / minf(1.0, window.size.x * 1.35) * (1.25 if _areas.has(id) and (_areas[id] as Rect2).size.length() > 7.0 else 1.0)
	var off: Vector2 = _middle_of(window, aspect) * tan(deg_to_rad(VIEW_FOV) * 0.5) * back
	return Transform3D(turn, spots[id] - Vector3(0.0, 1.1, 0.0) + from * back - turn * Vector3(off.x, off.y, 0.0))


## A window's middle in the camera's units: up 1 at the top of the picture, across `aspect` at its right edge.
static func _middle_of(window: Rect2, aspect: float) -> Vector2:
	var c: Vector2 = window.get_center()
	return Vector2((c.x * 2.0 - 1.0) * aspect, 1.0 - c.y * 2.0)


# --- The place ---------------------------------------------------------------------------------------------------

func _shell() -> void:
	var look: Dictionary = PLACES[place_id]
	var w: float = floor_size.x
	var d: float = floor_size.y
	var h: float = float(WALL_HEIGHT[place_id])
	_box(Vector3(0, -0.15, 0), Vector3(w + 0.4, 0.3, d + 0.4), look.floor)
	if place_id == "hall":
		for i in int(w / 0.55):  # Boards.
			_box(Vector3(-w * 0.5 + (i + 1) * 0.55, 0.002, 0), Vector3(0.015, 0.004, d), look.lines)
	else:
		for i in range(1, int(w / CELL) + 1):  # Slabs.
			_box(Vector3(-w * 0.5 + i * CELL, 0.002, 0), Vector3(0.02, 0.004, d), look.lines)
		for i in range(1, int(d / CELL) + 1):
			_box(Vector3(0, 0.002, -d * 0.5 + i * CELL), Vector3(w, 0.004, 0.02), look.lines)
	_box(Vector3(-0.1, h * 0.5, -d * 0.5 - 0.1), Vector3(w + 0.2, h, 0.2), look.wall)
	_box(Vector3(-w * 0.5 - 0.1, h * 0.5, 0), Vector3(0.2, h, d + 0.2), look.side)
	_box(Vector3(0, 0.55, -d * 0.5 + 0.01), Vector3(w, 1.1, 0.03), look.band)
	_box(Vector3(-w * 0.5 + 0.01, 0.55, 0), Vector3(0.03, 1.1, d), look.band)
	_box(Vector3(0, 1.12, -d * 0.5 + 0.02), Vector3(w, 0.05, 0.05), look.trim)
	_box(Vector3(-w * 0.5 + 0.02, 1.12, 0), Vector3(0.05, 0.05, d), look.trim)

	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(look.sky)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(look.ambient)
	world.environment.ambient_light_energy = look.energy
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_set.add_child(world)
	_sky = world.environment
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 58, 0)
	sun.light_color = Color("#ffe0be")
	sun.light_energy = look.sun
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 60.0
	_set.add_child(sun)
	_sun = sun
	match place_id:
		"garage":
			_garage(w, d, h)
		"unit":
			_unit(w, d, h)
		"hall":
			_hall(w, d, h)
	_sign(String(gym.get("name", "")), Vector3(-w * 0.5 + 0.06, h - 0.42, SIGN_AT * d), minf(d * 0.6, 7.0))


## Bricks, a roll-up door on the back wall and one bare bulb.
func _garage(w: float, d: float, h: float) -> void:
	for row in int(h / 0.3):
		if row * 0.3 + 1.25 < h:
			_box(Vector3(0, row * 0.3 + 1.25, -d * 0.5 + 0.005), Vector3(w, 0.015, 0.012), "#74503f")
	for i in 9:
		_box(Vector3(w * 0.5 - 2.1, 0.15 + i * 0.27, -d * 0.5 + 0.05), Vector3(3.2, 0.25, 0.06), "#8c9298" if i % 2 == 0 else "#7f858b")
	_round_at(Vector3(0, h - 0.35, -0.6), 0.012, 0.7, DARK)
	_glow(Vector3(0, h - 0.75, -0.6), Vector3(0.16, 0.2, 0.16), "#ffe9b8")
	_lamp(Vector3(0, h - 0.8, -0.4), "#ffd999", 1.0, 11.0)


## Painted blocks, strip lights and the skylight's patch of day on the floor with a bucket under it.
func _unit(w: float, d: float, h: float) -> void:
	for i in 3:
		var x: float = -w * 0.5 + w * (i + 0.5) / 3.0
		_glow(Vector3(x, h - 0.25, -d * 0.5 + 0.4), Vector3(1.9, 0.07, 0.14), "#eef6ff")
		_lamp(Vector3(x, h - 0.5, -d * 0.5 + 1.8), "#e4efff", 0.22, 7.5)
	for z: float in [-0.25, 0.12]:
		_window(d * z, 1.5, 2.35, 0.95, "#cfe3f2")
	_round_at(Vector3(w * 0.5 - 0.5, 0.16, d * 0.5 - FRONT - 0.1), 0.16, 0.32, "#4f7da3")


## Tall windows with the evening in them, and hanging lamps.
func _hall(w: float, d: float, h: float) -> void:
	for i in 4:
		_window(-d * 0.5 + (d - FRONT) * (i + 0.5) / 4.0, 1.5, 2.55, 1.9, "#ffc57d")
	for x: float in [-0.25, 0.25]:
		var at := Vector3(w * x, h - 0.5, d * -0.22)  # Clear of the TV from where the camera stands.
		_round_at(at + Vector3(0, 0.3, 0), 0.012, 0.5, DARK)
		_round_at(at, 0.3, 0.16, "#1d1a19")
		_glow(at - Vector3(0, 0.1, 0), Vector3(0.4, 0.03, 0.4), "#ffe3b0")
		_lamp(at - Vector3(0, 0.3, 0), "#ffe2bd", 0.3, 7.0)


func _window(z: float, wide: float, up: float, tall: float, day: String) -> void:
	var x: float = -floor_size.x * 0.5 + 0.02
	if not _materials.has("day"):
		_materials["day"] = _mat(day, false).duplicate()
		_materials["day"].set_meta("day", day)
	_add(_cube, _materials["day"], Vector3(x, up, z), Basis.IDENTITY, Vector3(0.03, tall, wide))
	for k: float in [-0.5, 0.0, 0.5]:
		_box(Vector3(x + 0.03, up, z + k * wide), Vector3(0.06, tall + 0.06, 0.06), "#3a2f28")
	for k: float in [-0.5, 0.0, 0.5]:
		_box(Vector3(x + 0.03, up + k * tall, z), Vector3(0.06, 0.06, wide), "#3a2f28")


func _sign(words: String, at: Vector3, wide: float) -> void:
	if words == "":
		return
	_box(at, Vector3(0.05, 0.62, wide), "#8a1f1a")
	_words(words.to_upper(), at + Vector3(0.04, 0, 0), minf(0.0036, wide * 0.92 / (words.length() * 62.0)), "#ffe9c4", 90.0)


# --- The front of the gym ----------------------------------------------------------------------------------------

## Your desk on the right, the door and the noticeboard on the left wall.
func _front() -> void:
	var w: float = floor_size.x
	var d: float = floor_size.y
	var z: float = d * 0.5 - FRONT * 0.5
	var desk := Vector3(w * 0.5 - 1.9, 0, z + 0.1)
	_box(desk + Vector3(0, 0.76, 0), Vector3(1.9, 0.07, 0.95), WOOD)
	for x: float in [-0.85, 0.85]:
		_box(desk + Vector3(x, 0.37, 0), Vector3(0.08, 0.74, 0.85), "#5e381f")
	_box(desk + Vector3(-0.55, 0.86, -0.1), Vector3(0.3, 0.11, 0.22), RED)  # The phone.
	_box(desk + Vector3(0.1, 0.81, 0.12), Vector3(0.42, 0.02, 0.3), "#f2ead8", 14.0)
	_box(desk + Vector3(-0.1, 0.8, 0.05), Vector3(0.3, 0.02, 0.42), "#e9dfc8", -20.0)
	_round_at(desk + Vector3(0.7, 0.93, -0.2), 0.02, 0.26, DARK)
	_glow(desk + Vector3(0.7, 1.09, -0.2), Vector3(0.22, 0.12, 0.22), "#f1b65a")
	_lamp(desk + Vector3(0.6, 1.4, 0.1), "#ffcf87", 0.4, 3.0)
	_box(desk + Vector3(0.0, 0.45, -0.95), Vector3(0.5, 0.06, 0.5), DARK)
	_box(desk + Vector3(0.0, 0.8, -1.18), Vector3(0.5, 0.6, 0.06), DARK)
	_round_at(desk + Vector3(0.0, 0.22, -0.95), 0.04, 0.44, STEEL)
	spots["desk"] = desk + Vector3(0, 1.9, 0)

	var wall: float = -w * 0.5 + 0.05
	_box(Vector3(wall, 1.05, d * 0.5 - 0.75), Vector3(0.08, 2.1, 1.15), "#3a2a20")
	_glow(Vector3(wall + 0.03, 1.02, d * 0.5 - 0.75), Vector3(0.05, 1.95, 0.95), "#ffd9a0")
	spots["door"] = Vector3(wall + 0.3, 2.4, d * 0.5 - 0.75)
	var board: float = d * 0.5 - 2.55
	_box(Vector3(wall, 1.75, board), Vector3(0.06, 1.15, 1.75), "#6b4427")
	_box(Vector3(wall + 0.02, 1.75, board), Vector3(0.05, 1.02, 1.62), "#a07a52")
	for p: Array in [[-0.5, 1.8, 0.42, 0.62, CREAM], [0.02, 1.78, 0.42, 0.62, RED], [0.5, 1.95, 0.3, 0.3, "#f3d35c"], [0.52, 1.52, 0.32, 0.24, "#f3ecdc"]]:
		_box(Vector3(wall + 0.055, p[1], board + p[0]), Vector3(0.015, p[3], p[2]), p[4])
	spots["board"] = Vector3(wall + 0.3, 2.75, board)

	var shelf: float = d * 0.5 - 4.35  # The trophy shelf: a cup for each medal and belt, up to six.
	_box(Vector3(wall + 0.12, 1.42, shelf), Vector3(0.26, 0.05, 1.5), WOOD)
	for k: float in [-0.6, 0.6]:
		_box(Vector3(wall + 0.08, 1.33, shelf + k), Vector3(0.16, 0.14, 0.04), DARK)
	for i in mini(trophies, 6):
		var cup := Vector3(wall + 0.13, 1.445, shelf - 0.6 + i * 0.24)
		_round_at(cup + Vector3(0, 0.03, 0), 0.055, 0.06, DARK)
		_round_at(cup + Vector3(0, 0.1, 0), 0.018, 0.1, "#e0a92e")
		_round_at(cup + Vector3(0, 0.2, 0), 0.06, 0.14, "#e0a92e")
	spots["trophies"] = Vector3(wall + 0.3, 2.35, shelf)
	var telly := Vector3(-w * 0.5 + CELL * 0.5, float(WALL_HEIGHT[place_id]) - 0.95, -d * 0.5 + 0.12)  # The TV, up on the back wall.
	_box(telly, Vector3(1.7, 0.98, 0.1), DARK)
	_glow(telly + Vector3(0, 0, 0.055), Vector3(1.58, 0.86, 0.01), "#22405e")
	for i in 4:
		_glow(telly + Vector3(-0.12, 0.27 - i * 0.18, 0.065), Vector3(1.1, 0.09, 0.01), "#ffd43b" if i == 0 else "#a9bccd")
		_glow(telly + Vector3(0.6, 0.27 - i * 0.18, 0.065), Vector3(0.18, 0.09, 0.01), "#69db7c" if i % 2 == 0 else "#ff8787")
	spots["tv"] = telly + Vector3(0, 0.75, 0.2)

	stations["desk"] = [{ "at": Vector2(desk.x - 1.5, z + 0.35), "toward": Vector2(desk.x - 3.4, z - 4.0), "height": 0.0, "drill": "" }]
	# Out on the open floor at the front when there's no better place for him.
	stations[""] = []
	for i in open_places(w):
		stations[""].append({ "at": Vector2(-w * 0.5 + 2.9 + i * 1.8, z - 0.5), "toward": Vector2(-w * 0.5 + 3.5 + i * 1.8, z + 4.0), "height": 0.0, "drill": "shadow" })


# --- The rooms ---------------------------------------------------------------------------------------------------

func _room(id: String, level: int, area: Rect2) -> void:
	match id:
		"mats": _mats(level, area)
		"bags": _bag_area(level, area)
		"ring": _ring(level, area)
		"cage": _cage(level, area)
		"weights": _weights(level, area)
		"recovery": _recovery(level, area)
		"video": _video(level, area)
		"changing": _changing(level, area)


## A room being built or worked on: taped off, with planks, a sack and a stepladder.
func _works(area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	for x: float in [area.position.x, area.end.x]:
		for z: float in [area.position.y, area.end.y]:
			_round_at(Vector3(x, 0.5, z), 0.035, 1.0, "#f08c00")
			_round_at(Vector3(x, 0.03, z), 0.16, 0.06, DARK)
	for i in int(area.size.x / 0.3):
		for z: float in [area.position.y, area.end.y]:
			_box(Vector3(area.position.x + (i + 0.5) * area.size.x / int(area.size.x / 0.3), 0.9, z), Vector3(0.3, 0.09, 0.012), "#fcc419" if i % 2 == 0 else DARK)
	for i in int(area.size.y / 0.3):
		for x: float in [area.position.x, area.end.x]:
			_box(Vector3(x, 0.9, area.position.y + (i + 0.5) * area.size.y / int(area.size.y / 0.3)), Vector3(0.012, 0.09, 0.3), "#fcc419" if i % 2 == 0 else DARK)
	for i in 5:
		_box(Vector3(c.x - 0.5 + (i % 2) * 0.06, 0.05 + i * 0.07, c.y + 0.5), Vector3(2.2, 0.06, 0.26), "#c49a62", 8.0 + i * 3.0)
	_box(Vector3(c.x + 1.0, 0.14, c.y - 0.6), Vector3(0.7, 0.28, 0.45), "#c9c3b4", 24.0)
	for x: float in [-0.25, 0.25]:
		_box(Vector3(c.x - 0.7 + x, 0.75, c.y - 0.6), Vector3(0.06, 1.5, 0.06), "#d0a028")
	for i in 4:
		_box(Vector3(c.x - 0.7, 0.3 + i * 0.35, c.y - 0.6), Vector3(0.5, 0.04, 0.1), "#d0a028")


## Level 1 a square of worn tiles, 2 wall to wall, 3 wall to wall with a border, padding on the wall and a dummy.
func _mats(level: int, area: Rect2) -> void:
	var used: Rect2 = area if level > 1 else area.grow_individual(-0.5, -0.4, -0.5, -0.4)
	var across: int = maxi(2, roundi(used.size.x / 1.0))
	var deep: int = maxi(2, roundi(used.size.y / 1.0))
	var tile := Vector2(used.size.x / across, used.size.y / deep)
	var colours: Array = [["#54677c", "#4b5c70"], ["#2d5285", "#274872"], ["#2d5285", "#274872"]][level - 1]
	for i in across:
		for j in deep:
			var edge: bool = i == 0 or j == 0 or i == across - 1 or j == deep - 1
			var hex: String = RED if level == 3 and edge else colours[(i + j) % 2]
			_box(Vector3(used.position.x + (i + 0.5) * tile.x, 0.04, used.position.y + (j + 0.5) * tile.y), Vector3(tile.x - 0.02, 0.08, tile.y - 0.02), hex)
	if level == 3:
		var n: int = int(area.size.x / 1.1)
		for i in n:
			_box(Vector3(area.position.x + (i + 0.5) * area.size.x / n, 0.7, area.position.y - 0.08), Vector3(area.size.x / n - 0.03, 1.3, 0.1), "#24344a" if i % 2 == 0 else "#2b3e57")
		var at := Vector3(area.end.x - 0.45, 0.0, area.position.y + 0.5)  # The throwing dummy.
		_round_at(at + Vector3(0, 0.65, 0), 0.19, 0.95, "#5b3a24")
		_round_at(at + Vector3(0, 1.27, 0), 0.12, 0.26, "#5b3a24")
	var c: Vector2 = area.get_center()
	var along: Vector2 = Vector2(1, 0) if area.size.x >= area.size.y else Vector2(0, 1)
	stations["mats"] = []
	for k: float in [-0.23, 0.23]:
		var pair: Vector2 = c + along * maxf(area.size.x, area.size.y) * k
		stations["mats"].append({ "at": pair - Vector2(0.75, -0.1), "toward": pair + Vector2(0.75, -0.1), "height": 0.08, "drill": "wrestle_a", "pair": true })
		stations["mats"].append({ "at": pair + Vector2(0.75, -0.1), "toward": pair - Vector2(0.75, -0.1), "height": 0.08, "drill": "wrestle_b", "pair": true })


## Level 1 two old bags on a beam, 2 three good ones, 3 four, with a speed ball and pads on the wall rack.
func _bag_area(level: int, area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	var z: float = c.y - 0.55
	var half: float = area.size.x * 0.5 - 0.1
	_box(Vector3(c.x, 2.62, z), Vector3(half * 2.0, 0.13, 0.13), DARK)
	for x: float in [-half, half]:
		_box(Vector3(c.x + x, 1.3, z), Vector3(0.12, 2.6, 0.12), DARK)
		_box(Vector3(c.x + x, 0.03, z), Vector3(0.3, 0.06, 1.1), DARK)
	if level > 1:
		_box(Vector3(c.x, 0.02, c.y), Vector3(area.size.x, 0.04, area.size.y), "#33363c")
	var n: int = level + 1
	var hexes: Array = ["#6d4a35", "#5a4032"] if level == 1 else ["#a3231d", "#1f2126", "#a3231d", "#1f2126"]
	stations["bags"] = []
	for i in n:
		var x: float = c.x + (float(i) - (n - 1) * 0.5) * (half * 2.0 - 0.7) / maxf(1.0, n - 1 if n > 2 else 1.7)
		var hang := Node3D.new()
		hang.position = Vector3(x, 2.55, z)
		_set.add_child(hang)
		_loose(hang, _round, Vector3(0, -0.28, 0), Vector3(0.015, 0.56, 0.015), "#888888")
		_loose(hang, _round, Vector3(0, -1.12, 0), Vector3(0.2, 1.15, 0.2), hexes[i % hexes.size()])
		_loose(hang, _round, Vector3(0, -0.6, 0), Vector3(0.205, 0.08, 0.205), CREAM if level > 1 else "#9b9b93")
		if level == 1:
			_loose(hang, _round, Vector3(0, -1.2, 0), Vector3(0.206, 0.12, 0.206), "#b9b9b4")  # Tape round the split.
		_bags.append([hang, 0.05 + 0.03 * ((i * 7) % 3), 2.0 + 0.4 * i])
		if stations["bags"].size() < 3:
			stations["bags"].append({ "at": Vector2(x, z + 1.05), "toward": Vector2(x, z), "height": 0.04 if level > 1 else 0.0, "drill": "bag_punch" if i % 2 == 0 else "bag_kick" })
	if level == 3:
		var rack := Vector3(area.position.x + 0.3, 0.0, area.end.y - 0.7)
		_box(rack + Vector3(0, 0.9, 0), Vector3(0.12, 1.8, 1.1), DARK)
		for i in 6:
			_box(rack + Vector3(0.12, 0.6 + (i / 2) * 0.45, -0.28 + (i % 2) * 0.55), Vector3(0.14, 0.32, 0.24), [RED, BLUE, "#e0a13a"][i / 2])


## Level 1 a tired canvas low on the floor, 2 a proper raised ring, 3 a show ring with lights over it.
func _ring(level: int, area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	var side: float = minf(area.size.x, area.size.y)
	var up: float = [0.22, 0.55, 0.7][level - 1]
	var half: float = side * 0.5 - 0.28
	_box(Vector3(c.x, up * 0.5, c.y), Vector3(side, up, side), ["#4a4038", "#23262c", "#1b1d22"][level - 1])
	_box(Vector3(c.x, up + 0.02, c.y), Vector3(side - 0.04, 0.05, side - 0.04), ["#a08f76", "#b9b4a6", "#dcdad2"][level - 1])
	if level == 1:
		_box(Vector3(c.x + 0.7, up + 0.05, c.y - 0.5), Vector3(0.9, 0.012, 0.6), "#877761", 12.0)  # A patch.
	if level == 3:
		_round_at(Vector3(c.x, up + 0.05, c.y), 0.75, 0.012, RED)
		_round_at(Vector3(c.x, up + 0.055, c.y), 0.62, 0.012, "#dcdad2")
		for s: Array in [[0.0, 1.0], [0.0, -1.0], [1.0, 0.0], [-1.0, 0.0]]:
			_box(Vector3(c.x + s[0] * (side * 0.5 + 0.01), up * 0.5, c.y + s[1] * (side * 0.5 + 0.01)), Vector3(0.02 if s[0] != 0.0 else side, up * 0.5, side if s[0] != 0.0 else 0.02), RED)
	var pads: Array = [["#7d4a42", "#8f897c", "#51657e", "#8f897c"], [RED, CREAM, BLUE, CREAM], [RED, "#f3f1ea", BLUE, "#f3f1ea"]][level - 1]
	var corners: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in 4:
		var p: Vector2 = c + corners[i] * half
		_round_at(Vector3(p.x, up + 0.68, p.y), 0.06, 1.36, "#2b2b2e")
		var pad: Vector2 = c + corners[i] * (half - 0.07)
		_box(Vector3(pad.x, up + 0.75, pad.y), Vector3(0.2, 0.95, 0.2), pads[i], 45.0)
	var ropes: Array = [["#8d4a42", "#9d978a", "#5a6c82"], [RED, "#ece6d8", BLUE], [RED, "#f3f1ea", BLUE]][level - 1]
	for i in 3:
		for q: float in [-1.0, 1.0]:
			_box(Vector3(c.x, up + 0.42 + i * 0.36, c.y + q * half), Vector3(half * 2.0, 0.04, 0.04), ropes[i])
			_box(Vector3(c.x + q * half, up + 0.42 + i * 0.36, c.y), Vector3(0.04, 0.04, half * 2.0), ropes[i])
	if level > 1:  # Steps up.
		var steps := Vector2(c.x + side * 0.5 + 0.22, c.y + side * 0.28)
		_box(Vector3(steps.x, up * 0.25, steps.y), Vector3(0.42, up * 0.5, 0.7), "#4a4f57")
	if level == 3:
		_lamp(Vector3(c.x, 2.9, c.y), "#fff0d6", 0.35, 4.5)
	_bench_beside(area, side)
	stations["ring"] = [
		{ "at": c + Vector2(-0.62, 0.32), "toward": c + Vector2(0.55, -0.28), "height": up + 0.045, "drill": "spar_a", "pair": true },
		{ "at": c + Vector2(0.55, -0.28), "toward": c + Vector2(-0.62, 0.32), "height": up + 0.045, "drill": "spar_b", "pair": true },
	]


## Benches either side of a ring or cage where its two squares leave room.
func _bench_beside(area: Rect2, side: float) -> void:
	var c: Vector2 = area.get_center()
	var wide: bool = area.size.x > area.size.y
	var out: float = (side + maxf(area.size.x, area.size.y)) * 0.25 + 0.25
	for q: float in [-1.0, 1.0]:
		var at: Vector2 = c + (Vector2(q * out, 0) if wide else Vector2(0, q * out))
		_box(Vector3(at.x, 0.43, at.y), Vector3(0.36, 0.06, 1.7) if wide else Vector3(1.7, 0.06, 0.36), WOOD)
		for k: float in [-0.7, 0.7]:
			_box(Vector3(at.x + (0.0 if wide else k), 0.2, at.y + (k if wide else 0.0)), Vector3(0.3, 0.4, 0.06) if wide else Vector3(0.06, 0.4, 0.3), DARK)


## Level 1 a bare fence on the floor, 2 raised with padded posts, 3 raised higher with a red top rail and lights.
func _cage(level: int, area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	var side: float = minf(area.size.x, area.size.y)
	var up: float = [0.06, 0.4, 0.62][level - 1]
	var r: float = side * 0.5 / cos(PI / 8.0)
	var slab: MeshInstance3D = FightMesh.instance(_set, ArenaView._octagon_slab(r, up), _mat(["#3c4046", "#1e2126", "#181a1f"][level - 1]), Vector3(c.x, up * 0.5, c.y))
	slab.rotation.y = PI / 8.0
	var canvas: MeshInstance3D = FightMesh.instance(_set, ArenaView._octagon_slab(r - 0.1, 0.03), _mat(["#77746b", "#aeb2b0", "#d3d6d4"][level - 1]), Vector3(c.x, up + 0.015, c.y))
	canvas.rotation.y = PI / 8.0
	var post: String = ["#6a6e74", "#16181c", "#16181c"][level - 1]
	var rail: String = ["#6a6e74", "#2a2d33", RED][level - 1]
	var high: float = 1.55
	for k in 8:
		var a: Vector2 = c + Vector2.from_angle(PI / 8.0 + k * PI / 4.0) * (r - 0.12)
		var b: Vector2 = c + Vector2.from_angle(PI / 8.0 + (k + 1) * PI / 4.0) * (r - 0.12)
		_round_at(Vector3(a.x, up + high * 0.5, a.y), 0.035 if level == 1 else 0.07, high + 0.06, post)
		var mid: Vector2 = (a + b) * 0.5
		var turn: float = rad_to_deg(-(b - a).angle())
		for y: float in [0.06, high]:
			_box(Vector3(mid.x, up + y, mid.y), Vector3(a.distance_to(b), 0.05 if level == 1 else 0.09, 0.05 if level == 1 else 0.09), rail if y > 1.0 else post, turn)
		_wire(Vector3(mid.x, up + high * 0.5, mid.y), Vector2(a.distance_to(b), high), turn)
	if level == 3:
		_round_at(Vector3(c.x, up + 0.035, c.y), 0.6, 0.012, RED)
		_lamp(Vector3(c.x, 2.9, c.y), "#fff0d6", 0.35, 4.5)
	_bench_beside(area, side)
	stations["cage"] = [
		{ "at": c + Vector2(-0.62, 0.32), "toward": c + Vector2(0.55, -0.28), "height": up + 0.03, "drill": "spar_a", "pair": true },
		{ "at": c + Vector2(0.55, -0.28), "toward": c + Vector2(-0.62, 0.32), "height": up + 0.03, "drill": "spar_b", "pair": true },
	]


## Level 1 a bench and one bar, 2 a rack and dumbbells, 3 two racks, more dumbbells and a strip of turf with a sled.
func _weights(level: int, area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	_box(Vector3(c.x, 0.02, c.y), Vector3(area.size.x, 0.04, area.size.y), "#2a2c30" if level > 1 else "#4b4d50")
	var bench := Vector3(c.x - 0.9, 0.04, c.y + 0.6)
	_box(bench + Vector3(0, 0.42, 0), Vector3(0.34, 0.1, 1.3), "#7d2320" if level > 1 else "#4b4138")
	for z: float in [-0.5, 0.5]:
		_box(bench + Vector3(0, 0.19, z), Vector3(0.3, 0.38, 0.06), STEEL)
	for x: float in [-0.5, 0.5]:
		_box(bench + Vector3(x, 0.5, -0.5), Vector3(0.06, 1.0, 0.06), STEEL)
	_barbell(bench + Vector3(0, 1.02, -0.5), level)
	if level > 1:
		for i in level - 1:
			var rack := Vector3(c.x - 1.1 + i * 2.1, 0.04, area.position.y + 0.75)
			for x: float in [-0.55, 0.55]:
				for z: float in [-0.45, 0.45]:
					_box(rack + Vector3(x, 1.1, z), Vector3(0.07, 2.2, 0.07), RED if level == 3 else "#33363c")
			for z: float in [-0.45, 0.45]:
				_box(rack + Vector3(0, 2.17, z), Vector3(1.17, 0.07, 0.07), DARK)
			_barbell(rack + Vector3(0, 1.4, 0.45), level)
	if level > 1:
		var stand := Vector3(area.end.x - 0.4, 0.04, c.y + 0.7)
		for row in level:
			_box(stand + Vector3(0.1 - row * 0.08, 0.3 + row * 0.36, 0), Vector3(0.3, 0.05, 1.8), STEEL)
			for i in 5:
				var z: float = -0.7 + i * 0.35
				for x: float in [-0.12, 0.12]:
					_box(stand + Vector3(0.1 - row * 0.08 + x, 0.4 + row * 0.36, z), Vector3(0.1, 0.14, 0.14), DARK)
	else:
		for i in 3:
			_round_at(Vector3(c.x + 1.2, 0.09 + i * 0.07, c.y + 0.7), 0.24 - i * 0.03, 0.06, DARK)
	if level == 3:
		_box(Vector3(c.x + 0.35, 0.045, c.y + 0.6), Vector3(1.0, 0.02, 2.6), "#3c7a45")
		_box(Vector3(c.x + 0.35, 0.14, c.y + 0.3), Vector3(0.6, 0.12, 0.8), RED)
		_round_at(Vector3(c.x + 0.35, 0.35, c.y + 0.3), 0.2, 0.26, DARK)
	stations["weights"] = [{ "at": Vector2(c.x + 0.45, c.y - 0.1), "toward": Vector2(c.x + 1.2, c.y + 3.0), "height": 0.04, "drill": "curl" }]


func _barbell(at: Vector3, level: int) -> void:
	_box(at, Vector3(1.9, 0.035, 0.035), "#b7bcc2")
	for x: float in [-0.82, 0.82]:
		for i in level:
			_disc(at + Vector3(x + signf(x) * i * 0.06 - signf(x) * 0.06, 0, 0), 0.22 - i * 0.02, 0.045, [DARK, RED, BLUE][i])


## Level 1 a chest of ice and a table, 2 a proper bath and a sauna, 3 two baths on a tiled floor.
func _recovery(level: int, area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	_half_walls(area, "#6e8c92")
	if level == 3:
		for i in 6:
			for j in 6:
				_box(Vector3(area.position.x + (i + 0.5) * area.size.x / 6.0, 0.015, area.position.y + (j + 0.5) * area.size.y / 6.0), Vector3(area.size.x / 6.0 - 0.02, 0.03, area.size.y / 6.0 - 0.02), "#c4d6d8" if (i + j) % 2 == 0 else "#8fb0b5")
	else:
		_box(Vector3(c.x, 0.01, c.y), Vector3(area.size.x, 0.02, area.size.y), "#5f7a80")
	for i in 2 if level == 3 else 1:
		var bath := Vector3(c.x - 1.2, 0, c.y + 0.7 - i * 1.5)
		if level == 1:  # An old chest freezer.
			_box(bath + Vector3(0, 0.4, 0), Vector3(1.4, 0.8, 0.8), "#e8ebec")
		else:
			_round_at(bath + Vector3(0, 0.36, 0), 0.62, 0.72, "#5b3a24")
			_round_at(bath + Vector3(0, 0.6, 0), 0.635, 0.06, STEEL)
		_glow(bath + Vector3(0, 0.79 if level == 1 else 0.7, 0), Vector3(1.24, 0.03, 0.64) if level == 1 else Vector3(0.8, 0.05, 0.8), "#a9dcec")
	_box(Vector3(c.x + 0.9, 0.72, c.y + 0.8), Vector3(0.7, 0.12, 1.8), "#2f6f8f")  # The physio's table.
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.75, 0.75]:
			_box(Vector3(c.x + 0.9 + x, 0.33, c.y + 0.8 + z), Vector3(0.05, 0.66, 0.05), STEEL)
	if level > 1:  # The sauna.
		var hut := Vector3(area.end.x - 1.0, 0, area.position.y + 0.85)
		_box(hut + Vector3(0, 1.0, 0), Vector3(1.7, 2.0, 1.4), "#a9713f")
		for i in 6:
			_box(hut + Vector3(0, 0.25 + i * 0.32, 0.71), Vector3(1.7, 0.02, 0.02), "#7d4f28")
		_glow(hut + Vector3(0.1, 1.0, 0.72), Vector3(0.6, 1.6, 0.03), "#ffb052")
	stations["recovery"] = [{ "at": Vector2(c.x + 0.1, c.y + 1.2), "toward": Vector2(c.x - 1.2, c.y + 4.0), "height": 0.03, "drill": "" }]


## Level 1 an old telly on a crate and a sofa, 2 a big screen, 3 a projector wall, two sofas and a desk.
func _video(level: int, area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	_half_walls(area, "#4b4560")
	_box(Vector3(c.x, 0.012, c.y), Vector3(area.size.x, 0.024, area.size.y), ["#5a5560", "#3a3550", "#322c49"][level - 1])
	var back: float = area.position.y + 0.25
	var screen := Vector2([0.8, 1.7, 3.0][level - 1], [0.55, 0.96, 1.6][level - 1])
	var up: float = [0.95, 1.25, 1.35][level - 1]
	if level == 1:
		_box(Vector3(c.x, 0.3, back + 0.15), Vector3(0.8, 0.6, 0.5), WOOD)
		_box(Vector3(c.x, up, back + 0.12), Vector3(0.95, 0.72, 0.5), DARK)
	else:
		_box(Vector3(c.x, up, back), Vector3(screen.x + 0.1, screen.y + 0.1, 0.08), DARK)
		_box(Vector3(c.x, 0.3, back + 0.05), Vector3(screen.x, 0.5, 0.35), DARK)
	var face: float = back + (0.38 if level == 1 else 0.05)
	_glow(Vector3(c.x, up, face), Vector3(screen.x, screen.y, 0.02), "#35506b")  # A fight on the screen: canvas and two men.
	_glow(Vector3(c.x, up - screen.y * 0.3, face + 0.012), Vector3(screen.x, screen.y * 0.4, 0.01), "#9fb0b8")
	for q: float in [-1.0, 1.0]:
		_glow(Vector3(c.x + q * screen.x * 0.11, up - screen.y * 0.06, face + 0.02), Vector3(screen.x * 0.08, screen.y * 0.5, 0.01), RED if q < 0.0 else BLUE)
	_lamp(Vector3(c.x, up, face + 0.8), "#8fb8ff", 0.5, 3.0)
	for i in 2 if level == 3 else 1:
		var sofa := Vector3(c.x + (0.0 if level < 3 else -1.0 + i * 2.0), 0, c.y + 0.9)
		var hex: String = ["#6d5a3f", "#5a2a2a", "#2d3138"][level - 1]
		var wide: float = 2.0 if level < 3 else 1.7
		_box(sofa + Vector3(0, 0.24, 0), Vector3(wide, 0.4, 0.8), hex)
		_box(sofa + Vector3(0, 0.6, 0.36), Vector3(wide, 0.5, 0.18), hex)
		for q: float in [-0.5, 0.5]:
			_box(sofa + Vector3(q * wide, 0.42, 0), Vector3(0.16, 0.4, 0.8), hex)
	stations["video"] = [{ "at": Vector2(c.x + 1.55, c.y + 0.1), "toward": Vector2(c.x, back), "height": 0.02, "drill": "" }]


## Lockers and a bench (3, 6 then 9 doors), and at level 3 showers.
func _changing(level: int, area: Rect2) -> void:
	var c: Vector2 = area.get_center()
	_half_walls(area, "#5c646b")
	_box(Vector3(c.x, 0.012, c.y), Vector3(area.size.x, 0.024, area.size.y), "#7b8288" if level < 3 else "#a9b7bb")
	for i in level * 3:
		var at := Vector3(area.position.x + 0.45 + i * 0.41, 0.95, area.position.y + 0.3)
		_box(at, Vector3(0.39, 1.85, 0.45), ["#5f6a63", "#33617f", RED][level - 1])
		for k in 3:
			_box(at + Vector3(0, 0.6 + k * 0.06, 0.23), Vector3(0.22, 0.015, 0.01), DARK)
		_box(at + Vector3(0.12, 0.05, 0.235), Vector3(0.03, 0.12, 0.02), "#c9ced3")
	_box(Vector3(c.x - 0.3, 0.45, c.y + 0.1), Vector3(2.4, 0.06, 0.4), WOOD)
	for x: float in [-1.0, 1.0]:
		_box(Vector3(c.x - 0.3 + x, 0.21, c.y + 0.1), Vector3(0.06, 0.42, 0.34), DARK)
	_box(Vector3(c.x - 0.9, 0.62, c.y + 0.1), Vector3(0.6, 0.28, 0.32), BLUE)  # A kit bag.
	if level == 3:
		for i in 3:
			var at := Vector3(area.end.x - 0.35, 0, c.y - 0.1 + i * 0.75)
			_box(at + Vector3(0, 0.95, -0.36), Vector3(0.7, 1.9, 0.04), "#d7e3e6")
			_round_at(at + Vector3(0.2, 1.0, 0), 0.02, 2.0, STEEL)
			_round_at(at + Vector3(0.05, 2.0, 0), 0.12, 0.03, STEEL)
	stations["changing"] = [{ "at": Vector2(c.x + 0.6, c.y + 1.2), "toward": Vector2(c.x - 2.0, c.y + 4.0), "height": 0.02, "drill": "" }]


## Where a coach stands to watch a room: beside a ring or cage, at the near corners of anything else.
func _coach_spots(id: String, area: Rect2) -> Array:
	var c: Vector2 = area.get_center()
	var at: Array[Vector2] = [Vector2(area.end.x - 0.45, area.end.y - 0.3), Vector2(area.position.x + 0.45, area.end.y - 0.3)]
	if id in ["ring", "cage"]:
		var out: float = minf(area.size.x, area.size.y) * 0.5 + 0.42
		var along: Vector2 = Vector2(out, 0.0) if area.size.x > area.size.y else Vector2(0.0, out)
		at = [c + along, c - along]
	var spots_here: Array = []
	for p: Vector2 in at:
		spots_here.append({ "at": p, "toward": c, "height": 0.04, "drill": "" })
	return spots_here


## Low walls round the back and left of a room that would be shut off.
func _half_walls(area: Rect2, hex: String) -> void:
	_box(Vector3(area.get_center().x, 0.6, area.position.y - 0.02), Vector3(area.size.x + 0.1, 1.2, 0.1), hex)
	_box(Vector3(area.position.x - 0.02, 0.6, area.get_center().y), Vector3(0.1, 1.2, area.size.y + 0.1), hex)


# --- Pieces ------------------------------------------------------------------------------------------------------

func _mat(hex: String, lit: bool = true) -> StandardMaterial3D:
	var key: String = hex + ("" if lit else "*")
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.9
		if not lit:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_materials[key] = m
	return _materials[key]


func _add(mesh: Mesh, material: Material, at: Vector3, turn: Basis, size: Vector3) -> void:
	var key: String = "%d/%d" % [mesh.get_instance_id(), material.get_instance_id()]
	if not _batches.has(key):
		_batches[key] = { "mesh": mesh, "material": material, "transforms": [] }
	_batches[key].transforms.append(Transform3D(turn.scaled_local(size), at))


func _box(at: Vector3, size: Vector3, hex: String, turn: float = 0.0) -> void:
	_add(_cube, _mat(hex), at, Basis(Vector3.UP, deg_to_rad(turn)), size)


func _glow(at: Vector3, size: Vector3, hex: String) -> void:
	_add(_cube, _mat(hex, false), at, Basis.IDENTITY, size)


## An upright cylinder: its radius and height.
func _round_at(at: Vector3, radius: float, height: float, hex: String) -> void:
	_add(_round, _mat(hex), at, Basis.IDENTITY, Vector3(radius, height, radius))


## A cylinder on its side along x (a weight plate).
func _disc(at: Vector3, radius: float, thick: float, hex: String) -> void:
	_add(_round, _mat(hex), at, Basis(Vector3.BACK, PI * 0.5), Vector3(radius, thick, radius))


## A piece of its own, on something that moves.
func _loose(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, hex: String) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(hex)
	node.position = at
	node.scale = size
	parent.add_child(node)


## Chain-link: a see-through panel standing at `at`.
func _wire(at: Vector3, size: Vector2, turn: float) -> void:
	if not _materials.has("wire"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.08, 0.09, 0.1, 0.42)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials["wire"] = m
	_add(_cube, _materials["wire"], at, Basis(Vector3.UP, deg_to_rad(turn)), Vector3(size.x, size.y, 0.01))


func _lamp(at: Vector3, hex: String, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(hex)
	l.light_energy = energy
	l.omni_range = reach
	_lamps.append([l, energy])
	_set.add_child(l)


func _words(text: String, at: Vector3, pixel: float, hex: String, turn: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = DisplayFont.font()
	l.font_size = 128
	l.pixel_size = pixel
	l.modulate = Color(hex)
	l.outline_size = 0
	l.position = at
	l.rotation_degrees.y = turn
	_set.add_child(l)


## The still pieces drawn a mesh and a colour at a time, so a full gym stays cheap.
func _flush() -> void:
	for group: Dictionary in _batches.values():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = group.mesh
		batch.instance_count = group.transforms.size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, group.transforms[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = group.material
		_set.add_child(node)
	_batches.clear()
