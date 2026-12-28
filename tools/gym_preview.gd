extends SceneTree
## The living gym in 3D (D561, docs/03 §14.9): the three places with rooms at each level and the test fighters training
## in them. Needs a graphics display:
##   godot --path . --rendering-driver opengl3 --script res://tools/gym_preview.gd -- --out=res://build/gym
## --only=garage-1,hall-3 takes just those pictures (their names are in SHOTS); --close also moves in on each room.

## Each picture: its name, the place, its rooms and levels, and one being built.
const SHOTS: Array = [
	["garage-1", "garage", { "bags": 1, "mats": 1 }, ""],
	["unit-2", "unit", { "mats": 2, "bags": 2, "weights": 2, "video": 2 }, "recovery"],
	["hall-1", "hall", { "ring": 1, "bags": 1, "mats": 1, "weights": 1, "changing": 1, "video": 1, "recovery": 1 }, ""],
	["hall-3", "hall", { "ring": 3, "cage": 3, "bags": 3, "mats": 3, "weights": 3, "recovery": 3 }, ""],
]

const COLOURS: Array[Color] = [Color("#b8332c"), Color("#26282d"), Color("#2f6fc4"), Color("#c9962f"), Color("#3f7d5a")]

var _out := "res://build/gym"
var _only: PackedStringArray = []
var _close: bool = false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
		elif arg == "--close":
			_close = true
	_shoot_all.call_deferred()


func _shoot_all() -> void:
	root.size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_4X
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var roster := FighterLibrary.load_dir()
	var ids: Array = roster.ids()
	ids.sort()
	for shot: Array in SHOTS:
		if not _only.is_empty() and not _only.has(shot[0]):
			continue
		var gym := { "place": shot[1], "name": "Hill's Gym", "rooms": (shot[2] as Dictionary).duplicate(), "building": {} }
		if shot[3] != "":
			gym.building = { "room": shot[3], "level": 1, "done": 3 }
		var view := LivingGym.new()
		root.add_child(view)
		view.camera.current = true
		view.show_gym(gym, 3)
		var people: Array = []
		for room: String in view.stations:
			for s: Dictionary in view.stations[room]:
				if people.size() < 14 and room != "" and room in shot[2]:
					people.append({ "id": str(people.size()), "profile": roster.profile(ids[people.size() % ids.size()]), "room": room,
						"colour": COLOURS[people.size() % COLOURS.size()] })
		people.append({ "id": "coach", "profile": roster.profile(ids[0]), "room": people[0].room, "role": "coach", "colour": Color("#274c77") })
		people.append({ "id": "you", "profile": roster.profile(ids[1]), "role": "you", "colour": Color("#22252b") })
		view.show_people(people)
		for i in 12:
			view.step(0.06)
		await _save(shot[0])
		if _close:
			for room: String in shot[2]:
				view.camera.transform = view.close_view(room)
				await _save("%s-%s" % [shot[0], room])
		view.queue_free()
		await process_frame
	quit()


func _save(shot_name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])
	print("saved ", shot_name)
