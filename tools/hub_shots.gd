extends SceneTree
## Pictures of the career's main screen, the living gym (D562, docs/03 §14.9): a small gym in its first weeks and a
## bigger one with a stable and coaches, the panels open, and a week going by. Needs a graphics display:
##   godot --path . --rendering-driver opengl3 --script res://tools/hub_shots.gd -- --out=res://build/hub
## --only=small,board takes just those pictures (their names are in SHOTS).

## Each picture: its name, small or big gym, what's picked in it, and how far through a week going by (0 none).
const SHOTS: Array = [
	["small", "small", "", 0.0], ["board", "small", "board", 0.0], ["him", "small", "him", 0.0],
	["week", "big", "", 0.5], ["after", "big", "", 1.0],
	["big", "big", "", 0.0], ["ring", "big", "ring", 0.0], ["desk", "big", "desk", 0.0], ["tv", "big", "tv", 0.0], ["man", "big", "man", 0.0],
]

var _out := "res://build/hub"
var _only: PackedStringArray = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
	_shoot_all.call_deferred()


func _shoot_all() -> void:
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var careers: Dictionary = {}
	for shot: Array in SHOTS:
		if not _only.is_empty() and not _only.has(shot[0]):
			continue
		var big: bool = shot[1] == "big"
		if not careers.has(shot[1]):
			careers[shot[1]] = _career(big)
		var c: Career = careers[shot[1]]
		RenderingServer.render_loop_enabled = false  # Only the last few frames are drawn: no graphics card in a cloud session.
		var hub := CareerHub.new()
		root.add_child(hub)
		var reports: Array = [c.run_week()] if shot[3] > 0.0 else []
		hub.show_career(c, reports)
		await process_frame
		if shot[3] >= 1.0:
			hub.view.skip()
		elif shot[3] > 0.0:
			hub.view.passing = GymView.PASS_SECONDS * (1.0 - float(shot[3]))
		else:
			var id: String = shot[2]
			if id == "him":
				id = Career.FIGHTER_ID
			elif id == "man":
				id = String(hub._cast.filter(func(p: Dictionary) -> bool: return p.kind in ["stable", "lad"])[0].id)
			hub.pick(id)
			hub.view._moved = 1.0
		RenderingServer.render_loop_enabled = true
		for i in 6 if shot[2] in ["board", "him", "man"] else 3:  # The portraits take a few frames to come up.
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot[0]])
		print("saved ", shot[0])
		hub.queue_free()
		await process_frame
	quit()


## A career with its own gym: a garage in its first weeks with offers in, or an old hall with rooms, coaches and a stable.
func _career(big: bool) -> Career:
	Career.history_years = 1
	var kind: String = "mma_gym" if big else "boxing_gym"
	var place: String = "hall" if big else "garage"
	var c: Career = Career.start({ "coach": "Sam Reed", "name": "Danny Hill", "nickname": "The Kid", "hometown": "Leeds", "country": "England",
		"background": "street_kid", "stance": "orthodox",
		"gym": { "kind": kind, "culture": "family", "place": place, "name": "Hill's Gym", "owner_name": "Frank Doyle", "owner": "Owns it.",
			"dues": 40, "members": 40 if big else 12, "members_start": 40 if big else 12, "rent": Gym.rent_for(40 if big else 12, 40) } }, 3, FighterLibrary.load_dir())
	c.gym_money = 1240
	if big:
		c.gym.rooms = { "ring": 2, "mats": 2, "bags": 3, "weights": 2, "recovery": 1 }
		c.gym.building = { "room": "video", "level": 1, "done": c.week + 2 }
		for i in 3:
			c.hire_coach(0)
		for m: Dictionary in c.stable_prospects().slice(0, 12):
			c.sign_fighter(String(m.get("id", "")))
	var guard: int = 0
	while c.offers.is_empty() and guard < 12:
		c.advance()
		guard += 1
	return c
