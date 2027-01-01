extends GutTest
## Stopped takedowns on the fight screen (D600, D601): his feet stay on the canvas until the takedown is decided, the
## stuff is shown before they square up, a new move cuts it short, and a strike into the shot or at a man stuck
## under a sprawl is thrown from the pose. Presentation only.

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


## A watched fight, tied up or standing apart: [sim, view].
func _fight(clinch: bool) -> Array:
	var sim := FightSim.new(3, _roster.make_pair("wrestler", "judoka"), _actions)
	if clinch:
		sim.apply_transition(0, "clinch_entry")
	for f: FighterState in sim.fighters:
		f.clear_action()
	sim.fighters[0].pos = Vector2(0.3, 0.6) if clinch else Vector2(0.6, 0.6)
	sim.fighters[1].pos = Vector2(-0.1, 0.4) if clinch else Vector2(-0.6, 0.6)
	if clinch:
		sim.set_grips([0, 1])
	var view := ArenaView.new()
	add_child_autofree(view)
	view.watch(FightDriver.new(sim))
	_frames(view, 3, 1.0)
	return [sim, view]


func _joint(view: ArenaView, i: int, joint: String) -> Vector3:
	return view._clinch_rigs[i].joints[joint]


func _frames(view: ArenaView, count: int, delta: float = 1.0 / 30.0) -> void:
	for n in count:
		view._process(delta)


## Fighter `i` is `phase` of `action`, `share` (0–1) of the way through it.
func _doing(sim: FightSim, i: int, action: String, phase: String, share: float) -> void:
	var f: FighterState = sim.fighters[i]
	f.action_id = action
	f.phase = phase
	var total: int = sim.phase_ticks(f, action, phase)
	f.phase_ticks_left = maxi(1, int(round(total * (1.0 - share))))


func _stopped(view: ArenaView, sim: FightSim, i: int, action: String, reason: String) -> void:
	view._on_event(FightEvent.new(sim.now, i, FightEvent.GRAPPLE_STOPPED, i, {"action_id": action, "reason": reason}))
	sim.fighters[i].phase = "recovery"
	sim.fighters[i].phase_ticks_left = 10


func _pelvis(view: ArenaView, i: int) -> Vector3:
	return view._clinch_rigs[i].bones.pelvis.global_position


func test_his_feet_stay_on_the_canvas_until_it_is_decided() -> void:
	for clinch: bool in [true, false]:
		for action: String in ["double_leg", "outside_trip"]:
			if action == "outside_trip" and not clinch:
				continue
			var setup: Array = _fight(clinch)
			var sim: FightSim = setup[0]
			var view: ArenaView = setup[1]
			_doing(sim, 0, action, "windup", 0.5)
			_frames(view, 1)
			_doing(sim, 0, action, "active", 0.99)
			sim.fighters[0].phase_ticks_left = 0
			_frames(view, 1)
			var standing: float = _joint(view, 1, "ankle_r").y
			assert_lt(standing, 0.18, "%s: still on his foot at the roll" % action)
			assert_gt(_pelvis(view, 1).y, 0.7, "%s: and not going over yet" % action)


func test_a_stuffed_shot_from_range_shows_the_stuff_then_squares_them_up_where_the_sim_has_them() -> void:
	var setup: Array = _fight(false)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	_doing(sim, 0, "double_leg", "active", 0.9)
	_frames(view, 1)
	_stopped(view, sim, 0, "double_leg", "defended")
	_frames(view, 6)
	assert_lt(_pelvis(view, 0).y, 0.55, "red still down where it failed")
	assert_gt(_pelvis(view, 1).y, 0.65, "blue up over him, his hips thrown back")
	var was: Array[Vector3] = [_pelvis(view, 0), _pelvis(view, 1)]
	for n in 24:
		_frames(view, 1)
		for i in 2:
			assert_lt(was[i].distance_to(_pelvis(view, i)), 0.12, "frame %d: no one jumps" % n)
			was[i] = _pelvis(view, i)
	assert_true(view._takedown.is_empty(), "over")
	for i in 2:
		var at: Vector3 = view.figures[i].global_position
		assert_lt(Vector2(at.x - was[i].x, at.z - was[i].z).length(), 0.1, "in his stance where he's drawn")


func test_a_new_move_cuts_it_short() -> void:
	var setup: Array = _fight(false)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	_doing(sim, 0, "double_leg", "active", 0.9)
	_frames(view, 1)
	_stopped(view, sim, 0, "double_leg", "defended")
	_frames(view, 3)
	_doing(sim, 1, "teep", "telegraph", 0.1)
	_frames(view, 1)
	assert_true(view._takedown.is_empty(), "the kick is drawn")


func test_a_takedown_started_as_another_is_stuffed_goes_on_from_the_pose_they_are_in() -> void:
	var setup: Array = _fight(true)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	_doing(sim, 0, "hip_throw", "active", 0.9)
	_frames(view, 1)
	_stopped(view, sim, 0, "hip_throw", "defended")
	_frames(view, 3)
	var was: Vector3 = _pelvis(view, 1)
	_doing(sim, 1, "double_leg", "telegraph", 0.0)
	_frames(view, 1)
	assert_eq(String(view._takedown.get("action", "")), "double_leg", "straight into blue's shot")
	assert_eq(int(view._takedown.by), 1)
	assert_lt(was.distance_to(_pelvis(view, 1)), 0.05, "from where he was")


func test_a_knee_into_the_shot_is_drawn_and_knocks_him_back() -> void:
	var setup: Array = _fight(false)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	_doing(sim, 0, "double_leg", "windup", 0.5)
	_frames(view, 1)
	_doing(sim, 1, "knee", "active", 0.5)
	_doing(sim, 0, "double_leg", "windup", 0.9)
	_frames(view, 1)
	var knee: float = maxf(_joint(view, 1, "knee_l").y, _joint(view, 1, "knee_r").y)
	assert_gt(knee, 0.7, "blue's knee is up into him")
	_stopped(view, sim, 0, "double_leg", "stopped")
	_frames(view, 4)
	assert_eq(String(view._takedown.state), "stopped")
	assert_gt(view._clinch_rigs[0].point("head").y, 1.1, "red's head knocked up")
	assert_gt(_pelvis(view, 0).distance_to(_pelvis(view, 1)), 0.75, "and off his legs")


func test_a_punch_at_a_man_stuck_under_the_sprawl_is_thrown_from_over_him() -> void:
	var setup: Array = _fight(false)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	_doing(sim, 0, "double_leg", "active", 0.5)
	_frames(view, 1)
	_stopped(view, sim, 0, "double_leg", "sprawled on")
	_frames(view, 12)
	assert_eq(String(view._takedown.state), "sprawl")
	_doing(sim, 1, "uppercut", "windup", 0.5)
	_frames(view, 8)
	_doing(sim, 1, "uppercut", "active", 0.9)
	_frames(view, 2)
	assert_eq(String(view._takedown.state), "stopped", "up off the sprawl, still over him")
	assert_lt(_pelvis(view, 0).y, 0.6, "red still on his knees")
	var glove: float = minf(_joint(view, 1, "wrist_l").distance_to(view._clinch_rigs[0].point("head")),
		_joint(view, 1, "wrist_r").distance_to(view._clinch_rigs[0].point("head")))
	assert_lt(glove, 0.25, "the punch reaches his head")
	sim.fighters[0].clear_action()
	sim.fighters[1].clear_action()
	_frames(view, 30)
	assert_true(view._takedown.is_empty())


func test_a_takedown_tried_while_they_are_on_the_move_goes_with_them() -> void:
	var setup: Array = _fight(true)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	_doing(sim, 0, "double_leg", "windup", 0.9)
	_frames(view, 6)
	var was: Vector3 = _pelvis(view, 1)
	for f: FighterState in sim.fighters:  # A drive to the fence still going (D602).
		f.pos += Vector2(1.2, 0.0)
	view.driver._snap()
	_frames(view, 1)
	assert_almost_eq(_pelvis(view, 1).x - was.x, 1.2, 0.1, "the poses go with the fight")
	_stopped(view, sim, 0, "double_leg", "defended")
	_frames(view, 30)
	assert_true(view._takedown.is_empty())
	assert_almost_eq(_pelvis(view, 1).x - was.x, 1.2, 0.3, "and they're back in the clinch where it is")


func test_a_takedown_begun_as_they_tie_up_is_drawn_from_the_rig() -> void:
	var setup: Array = _fight(true)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	view._clinch_last = []  # The clinch hasn't been drawn yet (D602).
	_doing(sim, 0, "hip_throw", "telegraph", 0.1)
	_frames(view, 1)
	assert_eq(String(view._takedown.get("action", "")), "hip_throw")


func test_men_moved_in_off_the_fence_are_not_eased_from_where_the_wire_put_them() -> void:
	var setup: Array = _fight(false)
	var view: ArenaView = setup[1]
	var body: SkinnedBody = view.figures[0].body
	var hips: Vector3 = body.hips_at()
	body.settle(1.0 / 30.0)
	body.translate_pose(Vector3(0.5, 0, 0))
	body.shift_shown(Vector3(-0.5, 0, 0))
	assert_almost_eq(Vector3(body._shown_world.Hips).x, hips.x, 0.001, "remembered without the push")
	body.cut()
	assert_true(body._shown.is_empty(), "a cut starts afresh")


func test_a_sprawl_with_no_one_under_it_goes_down_on_hands_and_toes() -> void:
	var setup: Array = _fight(false)
	var sim: FightSim = setup[0]
	var view: ArenaView = setup[1]
	_doing(sim, 1, "sprawl", "active", 0.5)
	_frames(view, 25)
	var body: SkinnedBody = view.figures[1].body
	assert_lt(body.hips_at().y, 0.6, "hips dropped")
	for side: String in ["Left", "Right"]:
		assert_lt(body._world_at(side + "Foot").y, 0.3, "%s foot on the canvas, not up behind him (D604)" % side)
		assert_gt(body._world_at(side + "Foot").distance_to(body.hips_at()), 0.6, "shot back")
	var feet: Array[Vector3] = [body._world_at("LeftFoot"), body._world_at("RightFoot")]
	sim.fighters[1].clear_action()
	for n in 30:
		_frames(view, 1)
		var now: Array[Vector3] = [body._world_at("LeftFoot"), body._world_at("RightFoot")]
		for i in 2:
			assert_lt(feet[i].distance_to(now[i]), 0.45, "frame %d: his feet come back under him, not in one jump" % n)
		feet = now
	assert_gt(body.hips_at().y, 0.75, "back up")
