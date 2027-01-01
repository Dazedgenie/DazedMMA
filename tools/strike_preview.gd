extends SceneTree
## Arranged strike clips for reviewing D281 (strikes that connect): each strike thrown in range and landing,
## blocked, slipped or checked, missing, or thrown out of range, in the real fight scene. Needs a display.
##   godot --path . --script res://tools/strike_preview.gd -- --out=res://build/strikes
##   ffmpeg -framerate 24 -i build/strikes/frame-%04d.png -c:v libx264 -pix_fmt yuv420p build/strikes.mp4
## Frames run at fight time (24 a fight second); slow the video down with ffmpeg's setpts to study one.
## The preview arranges a throwaway fight's state directly; no fight rules or saved fights are changed.

const FPS: int = 24
## [strike, outcome, the defender's move (or ""), the sim band they stand at]
const CASES := [
	["jab", "landed", "", "mid"], ["jab", "missed", "slip", "mid"],
	["cross", "landed", "", "mid"], ["cross", "covered", "cover_up", "mid"], ["cross", "short", "", "long"],
	["hook", "landed", "", "pocket"], ["uppercut", "landed", "", "pocket"],
	["elbow", "landed", "", "pocket"], ["knee", "landed", "", "pocket"],
	["body_kick", "landed", "", "long"], ["body_kick", "covered", "cover_up", "mid"],
	["leg_kick", "landed", "", "mid"], ["leg_kick", "checked", "check_kick", "mid"],
	["head_kick", "landed", "", "mid"], ["teep", "landed", "", "long"], ["calf_kick", "landed", "", "pocket"],
	["overhand", "landed", "", "mid"], ["body_jab", "landed", "", "mid"], ["body_hook", "landed", "", "pocket"],
	["rear_body_hook", "landed", "", "pocket"], ["cross", "missed", "lean_back", "mid"], ["cross", "covered", "high_guard", "mid"],
	["cross", "missed", "shoulder_roll", "mid"], ["body_hook", "covered", "body_block", "pocket"],
	# Follow-through (D363): the committed shots missing, carrying him past and back into his stance.
	["cross", "missed", "slip", "mid"], ["hook", "missed", "slip", "pocket"], ["overhand", "missed", "slip", "mid"],
	["body_kick", "missed", "", "mid"], ["head_kick", "missed", "", "mid"],
]

var _out := "res://build/strikes"
## --only=cross,head_kick:missed keeps the cases for those strikes (or strike:outcome pairs); --red= throws them.
var _only: Array[String] = []
var _red := "boxer"
var _main: Node3D
var _frame: int = 0
## --every=3 draws one picture in three.
var _every: int = 1
## --measure draws nothing and prints how far what lands is from where it should, as it lands and the two pictures after.
var _measure := false
var _contact: int = 0
var _title: Label


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only.assign(arg.trim_prefix("--only=").split(",", false))
		elif arg == "--measure":
			_measure = true
		elif arg.begins_with("--every="):
			_every = int(arg.trim_prefix("--every="))
		elif arg.begins_with("--red="):
			_red = arg.trim_prefix("--red=")
	_capture.call_deferred()


func _capture() -> void:
	root.size = Vector2i(1280, 720) / (2 if OS.get_cmdline_user_args().has("--small") else 1)  # A quick look.
	_main = load("res://game/main.tscn").instantiate()
	root.add_child(_main)
	_main.record_dir = ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var layer := CanvasLayer.new()
	root.add_child(layer)
	_title = Label.new()
	_title.position = Vector2(24, 18)
	_title.add_theme_font_size_override("font_size", 34)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 8)
	layer.add_child(_title)
	for case: Array in CASES:
		if _only.is_empty() or _only.has(String(case[0])) or _only.has("%s:%s" % [case[0], case[1]]):
			await _case(case)
	print("Strike preview: %d frames in %s" % [_frame, _out])
	_main.queue_free()
	await process_frame
	quit()


func _case(case: Array) -> void:
	var strike: String = case[0]
	var outcome: String = case[1]
	var defence: String = case[2]
	_main.start_fight({"red": _red, "blue": "kicker", "seed": 35003, "sound_volume": 0.0, "easy": true})
	_main.set_process(false)
	_main.arena.set_process(false)
	_main.hud.visible = false
	var driver: FightDriver = _main.driver
	driver.held = false  # The clock runs, so his stance and steps do; nothing here moves the fight on by itself.
	driver.normal_rate = 1.0
	var sim: FightSim = driver.sim
	var gap: float = float(Octagon.BAND_CENTRES[case[3]])
	# Side on to the camera, so the contact isn't hidden behind the man being hit.
	var across: Vector2 = Vector2(ArenaView.CAMERA_FROM.z, -ArenaView.CAMERA_FROM.x).normalized()
	sim.fighters[0].pos = -across * gap / 2.0
	sim.fighters[1].pos = across * gap / 2.0
	for i in 2:
		driver._before[i] = sim.fighters[i].pos
	_title.text = "%s: %s" % [String(sim.actions.get_action(strike).name), outcome]
	await _frames(sim, 18)
	var f: FighterState = sim.fighters[0]
	var d: FighterState = sim.fighters[1]
	for phase: String in ["telegraph", "windup", "active", "recovery"]:
		var ticks: int = maxi(1, sim.phase_ticks(f, strike, phase))
		for t in ticks:
			f.action_id = strike
			f.phase = phase
			f.phase_ticks_left = ticks - t
			if defence != "" and phase in ["windup", "active"]:
				d.action_id = defence
				d.phase = "active"
				d.phase_ticks_left = 1
			elif defence != "":
				d.clear_action()
			if phase == "active" and t == 0:
				_main.arena._on_event(_event(sim, strike, outcome))
				print("Contact: %s %s at frame %d" % [strike, outcome, _frame])
				_contact = 3
			sim.now += 1
			await _frames(sim, roundi(float(FPS) / FightClock.TICKS_PER_SECOND * (t + 1)) - roundi(float(FPS) / FightClock.TICKS_PER_SECOND * t))
	f.clear_action()
	d.clear_action()
	await _frames(sim, 18)


func _event(sim: FightSim, strike: String, outcome: String) -> FightEvent:
	var target: String = String(sim.actions.get_action(strike).strike.target)
	if outcome == "landed" or outcome == "covered":
		return FightEvent.new(sim.now, 1, FightEvent.STRIKE_LANDED, 0, {"action_id": strike, "target": target, "damage": 12, "covered": outcome == "covered"})
	var data := {"action_id": strike, "target": target, "chance": 0.0}
	match outcome:
		"short": data.reason = "out of range"
		"checked":
			data.reason = "defended"
			data.by_action = "check_kick"
		"missed":
			data.reason = "defended"
			data.by_action = "slip"
	return FightEvent.new(sim.now, 1, FightEvent.STRIKE_MISSED, 0, data)


func _frames(sim: FightSim, count: int) -> void:
	for n in count:
		_main.arena._process(1.0 / FPS)
		if _contact > 0:
			_contact -= 1
			_tell_contact(sim.fighters[0].action_id)
		if _measure:
			_frame += 1
			continue
		if _every > 1 and _frame % _every != 0:  # A quick look: not every picture is drawn.
			_frame += 1
			continue
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		var path: String = _out.path_join("frame-%04d.png" % _frame)
		var error: Error = root.get_texture().get_image().save_png(path)
		if error != OK:
			push_error("Could not save strike preview: %s (%s)" % [path, error])
		_frame += 1


func _tell_contact(strike: String) -> void:
	var red: FighterFigure = _main.arena.figures[0]
	var blue: FighterFigure = _main.arena.figures[1]
	if not FighterFigure.AIMS.has(strike):
		return
	var aim: Dictionary = FighterFigure.AIMS[strike]
	var long: String = "Left" if red.arm_letter(0 if String(aim.limb).begins_with("lead") else 1) == "l" else "Right"
	if strike == "teep":
		long = "Right"
	var joint: String = ("ForeArm" if aim.get("joint", false) else "Hand") if String(aim.limb).ends_with("arm") else ("Leg" if aim.get("joint", false) else "Foot")
	var at: Vector3 = red.body.joint_at(long + joint)
	var off: Vector3 = at - blue.strike_point(String(aim.point))
	var ahead: Vector3 = -red.global_basis.z.normalized()
	print("  %s %s from his %s: ahead %.2f up %.2f across %.2f (at height %.2f; his hips from hips %.2f)" % [strike, joint, aim.point, off.dot(ahead), off.y,
		off.dot(red.global_basis.x.normalized()), at.y, red.body.hips_at().distance_to(blue.body.hips_at())])
