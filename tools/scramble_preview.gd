extends SceneTree
## Scrambles, the ways off the ground, being hauled back down, following a dropped man down and going down the fence
## (D622), staged one at a time from two sides, twelve pictures each. Needs a display.
##   godot --path . --script res://tools/scramble_preview.gd -- --only=get_up_fence --out=res://build/scrambles [--old]

## [name, the move, where it starts, who does it, how it ends, red's spot, blue's spot]
const OUT: float = Octagon.APOTHEM
const CASES := [
	["scramble", "scramble", "scramble", 0, "success", Vector2(0.4, 0), Vector2(-0.4, 0)],
	["scramble_up", "get_up", "scramble", 0, "success", Vector2(0.4, 0), Vector2(-0.4, 0)],
	["get_up", "get_up", "full_guard", 1, "success", Vector2(0.4, 0), Vector2(-0.4, 0)],
	["get_up_hauled", "get_up", "full_guard", 1, "stopped", Vector2(0.4, 0), Vector2(-0.4, 0)],
	["get_up_fence", "get_up", "full_guard", 1, "success", Vector2(OUT - 1.0, 0), Vector2(OUT - 0.4, 0)],
	["get_up_fence_hauled", "get_up", "full_guard", 1, "stopped", Vector2(OUT - 1.0, 0), Vector2(OUT - 0.4, 0)],
	["stand_up", "stand_up", "full_guard", 0, "success", Vector2(0.4, 0), Vector2(-0.4, 0)],
	["stand_up_half", "stand_up", "half_guard", 0, "success", Vector2(0.4, 0), Vector2(-0.4, 0)],
	["down_fence", "", "standing", 1, "", Vector2(OUT - 1.5, 0), Vector2(OUT - 0.5, 0)],
	["down_flat", "", "standing", 1, "", Vector2(1.0, 0), Vector2(0.0, 0)],
	["follow_down", "follow_down", "standing", 0, "success", Vector2(1.0, 0), Vector2(0.0, 0)],
	["follow_down_fence", "follow_down", "standing", 0, "success", Vector2(OUT - 1.5, 0), Vector2(OUT - 0.5, 0)],
	["follow_down_guard", "follow_down", "standing", 0, "partial", Vector2(1.0, 0), Vector2(0.0, 0)],
]
const PICTURES: int = 12
var _out: String = "res://build/scrambles"
var _only: String = ""
var _taken: int = 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg == "--old":
			FighterFigure.RECORDED = false
	_capture.call_deferred()


func _capture() -> void:
	root.size = Vector2i(560, 460)
	RenderingServer.render_loop_enabled = false
	var main: Node3D = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.record_dir = ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	for case: Array in CASES:
		if _only != "" and String(case[0]) not in _only.split(","):
			continue
		main.start_fight({"red": "wrestler", "blue": "bjj", "seed": 35003, "sound_volume": 0.0, "easy": true})
		main.set_process(false)
		main.arena.set_process(false)
		main.hud.visible = false
		main.hud.set_process(false)
		main.driver.held = true
		await _play(main, case)
	quit()


func _play(main: Node3D, case: Array) -> void:
	var view: ArenaView = main.arena
	var sim: FightSim = main.driver.sim
	var where: String = case[2]
	var roles: Array[String] = [PositionLibrary.NEUTRAL, PositionLibrary.NEUTRAL]
	if GroundPair.POSITIONS.has(where):
		roles = [PositionLibrary.TOP, PositionLibrary.BOTTOM]
	sim.situation.set_to(sim.positions.get_position(where), roles)
	for i in 2:
		sim.fighters[i].clear_action()
		sim.fighters[i].pos = case[5 + i]
	main.driver._snap()
	for n in 30:
		view._process(1.0 / 30.0)
	for label: Node in view.find_children("*", "Label3D", true, false):
		label.visibility_range_end = 0.01
	_taken = 0
	var by: int = case[3]
	if where == "standing":  # Dropped first.
		sim.fighters[1].down_ticks = FightSim.DOWN_TICKS
		view._on_event(FightEvent.new(sim.now, 0, FightEvent.KNOCKDOWN, 1, {"flash": false, "by": 0}))
		for n in PICTURES * 2 if case[1] == "" else 10:
			_tick(sim, view)
			if case[1] == "" and n % 2 == 0:
				await _shoot(view, case[0])
		if case[1] == "":
			return
	var f: FighterState = sim.fighters[by]
	f.action_id = case[1]
	var before: int = sim.phase_ticks(f, case[1], "telegraph") + sim.phase_ticks(f, case[1], "windup")
	var windup: int = sim.phase_ticks(f, case[1], "windup")
	for n in 5:
		f.phase = "windup" if windup > 0 else "telegraph"
		f.phase_ticks_left = maxi(1, int(roundf(float(before) * (1.0 - n / 4.0))))
		_tick(sim, view)
		await _shoot(view, case[0])
	f.phase = "active"
	f.phase_ticks_left = 1
	_tick(sim, view)
	if case[4] == "stopped":
		view._on_event(FightEvent.new(sim.now, by, FightEvent.GRAPPLE_STOPPED, by, {"action_id": case[1], "reason": "defended"}))
	else:
		view._on_event(FightEvent.new(sim.now, by, FightEvent.GRAPPLE_WON, by, {"action_id": case[1], "result": case[4]}))
		sim.apply_transition(by, case[1], case[4])
	f.phase = "recovery"
	f.phase_ticks_left = 20
	for n in PICTURES - 5:
		_tick(sim, view)
		await _shoot(view, case[0])


func _tick(sim: FightSim, view: ArenaView) -> void:
	for f: FighterState in sim.fighters:
		f.down_ticks = maxi(0, f.down_ticks - 1)
	sim.now += 1
	view.driver._snap()
	for n in 2:
		view._process(0.05)


func _shoot(view: ArenaView, named: String) -> void:
	var middle: Vector3 = (view.figures[0].body.hips_at() + view.figures[1].body.hips_at()) / 2.0
	var focus := Vector3(middle.x, 0.6, middle.z)
	for side in 2:
		view.camera.fov = 40.0
		view.camera.global_position = focus + (Vector3(0.0, 0.5, 2.7) if side == 0 else Vector3(-2.2, 1.0, -1.2))
		view.camera.look_at(focus)
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%d-%02d.png" % [_out, named, side, _taken])
		RenderingServer.render_loop_enabled = false
	_taken += 1
