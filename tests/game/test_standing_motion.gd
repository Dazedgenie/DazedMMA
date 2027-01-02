extends GutTest
## Fighters on their feet drawn from recorded motion (D610, D611; docs/13 "Recorded motion").

const FRAME: float = 1.0 / 60.0

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


func _view(seed_: int, red: String, blue: String) -> ArenaView:
	var view := ArenaView.new()
	add_child_autofree(view)
	view.watch(FightDriver.new(FightSim.new(seed_, _roster.make_pair(red, blue), _actions)))
	return view


## Two men standing still, and the first throws `action`: the view at the moment it arrives.
func _thrown(action: String, outcome: String, lead: float) -> ArenaView:
	var sim := FightSim.new(3, _roster.make_pair("kicker", "boxer"), _actions)
	var gap: float = 1.9
	while gap > 0.6:  # As near as the fight lets him throw it.
		gap -= 0.1
		for i in 2:
			sim.fighters[i].clear_action()
			sim.fighters[i].pos = Vector2(gap * (-0.5 if i == 0 else 0.5), 0)
		if _actions.get_action(action).ranges.has(sim.band()):
			break
	var view := ArenaView.new()
	add_child_autofree(view)
	view.watch(FightDriver.new(sim))
	view.driver.normal_rate = 1.0
	view.figures[0].lead = lead
	for frame in 40:
		view._process(FRAME)
	sim.fighters[0].action_id = action
	for phase: String in ["telegraph", "windup", "active"]:
		var ticks: int = sim.phase_ticks(sim.fighters[0], action, phase)
		sim.fighters[0].phase = phase
		if phase == "active":
			view.figures[0].show_outcome(action, outcome)
			sim.fighters[0].phase_ticks_left = ticks
			for frame in 5:
				view.driver._budget = 0.2
				view._process(FRAME)
			break
		for tick in ticks:
			sim.fighters[0].phase_ticks_left = ticks - tick
			for frame in 6:
				view.driver._budget = float(frame) / 6.0
				view._process(FRAME)
	return view


func test_every_move_has_its_recording_and_its_times_are_inside_it() -> void:
	for id: String in StandingMotion.MOVES:
		var cut: Dictionary = StandingMotion.MOVES[id]
		var move: MotionMove = MotionMove.named(cut.move)
		assert_true(_actions.has(id), id + " is a move in the fight")
		assert_lt(float(cut.begin), float(cut.hit), id)
		assert_lt(float(cut.hit), float(cut.end), id)
		assert_lte(float(cut.end), move.seconds(), id + " ends before its recording does")


func test_every_standing_strike_lands_on_its_target_from_either_stance() -> void:
	for id: String in StandingMotion.MOVES:
		var cut: Dictionary = StandingMotion.MOVES[id]
		if not (cut.has("arm") or cut.has("leg")) or ArenaView.ROUND_KICKS.has(id):
			continue  # The kicks at a man who's down are measured on one (test_kick_when_down).
		for lead: float in [-1.0, 1.0]:
			var view: ArenaView = _thrown(id, "landed", lead)
			var him: FighterFigure = view.figures[0]
			assert_true(him.standing.on, id + " is drawn from its recording")
			var side: String = him.arm_letter(0 if String(cut.get("arm", cut.get("leg", "l"))) == "l" else 1)
			var long: String = "Left" if side == "l" else "Right"
			var middle: Vector3 = him.body._world_at(long + ("ForeArm" if cut.has("arm") else "Leg"))
			var end: Vector3 = him.body._world_at(long + ("Hand" if cut.has("arm") else "Foot"))
			var at: Vector3 = view.figures[1].strike_point(String(FighterFigure.AIMS[id].point))
			var near: Vector3 = Geometry3D.get_closest_point_to_segment(at, middle, end)
			assert_lt(near.distance_to(at), 0.34, "%s reaches him (leading %s)" % [id, "right" if lead > 0.0 else "left"])


func test_his_feet_stay_on_the_canvas_in_a_real_fight() -> void:
	var view: ArenaView = _view(35001, "boxer", "dirty_boxer")
	var checked: int = 0
	var off: int = 0
	var highest: float = 0.0
	for frame in 60 * 20:
		view.driver.advance(FRAME)
		view._process(FRAME)
		for i in 2:
			var him: FighterFigure = view.figures[i]
			if not him.standing.on or view.driver.sim.fighters[i].action_id in ["knee", "check_kick", "teep"]:
				continue
			var low: float = minf(him.body._world_at("LeftFoot").y, him.body._world_at("RightFoot").y)
			checked += 1
			var up: float = low - him.body.rest_of("LeftFoot").origin.y
			highest = maxf(highest, up)
			if up > 0.03:
				off += 1
	assert_gt(checked, 600, "they were on their feet")
	assert_lt(off, checked / 30, "one foot is on the canvas all but always")
	assert_lt(highest, 0.08, "and a quick step is a skip, not a float")


func test_a_planted_foot_does_not_slide() -> void:
	var view: ArenaView = _view(3, "boxer", "boxer")
	for frame in 30:
		view._process(FRAME)
	var body: SkinnedBody = view.figures[0].body
	var before: Array[Vector3] = [body._world_at("LeftFoot"), body._world_at("RightFoot")]
	for frame in 60:  # He breathes and bounces where he stands; the fight isn't moving.
		view._process(FRAME)
	assert_lt(body._world_at("LeftFoot").distance_to(before[0]), 0.03)
	assert_lt(body._world_at("RightFoot").distance_to(before[1]), 0.03)


func test_a_southpaw_is_the_same_man_in_a_mirror() -> void:
	var pose := { "wrist_l": Vector3(0.1, 1.4, -0.5), "wrist_r": Vector3(0.2, 1.3, -0.3), "pelvis": Basis(Vector3.UP, 0.4) }
	var stand := Transform3D(Basis(), Vector3(1.0, 0.0, 2.0))
	var other: Dictionary = StandingMotion.mirrored(pose, stand)
	assert_almost_eq(Vector3(other.wrist_r), Vector3(1.9, 1.4, -0.5), Vector3.ONE * 0.0001)
	assert_almost_eq(Vector3(other.wrist_l), Vector3(1.8, 1.3, -0.3), Vector3.ONE * 0.0001)
	var back: Dictionary = StandingMotion.mirrored(other, stand)
	assert_almost_eq(Vector3(back.wrist_l), Vector3(pose.wrist_l), Vector3.ONE * 0.0001)
	assert_true(Basis(back.pelvis).is_equal_approx(pose.pelvis))


func test_drawing_from_recordings_never_changes_the_fight() -> void:
	var results: Array[String] = []
	for recorded: bool in [true, false]:
		FighterFigure.RECORDED = recorded
		var view: ArenaView = _view(7, "kicker", "boxer")
		for frame in 60 * 8:
			view.driver.advance(FRAME)
			view._process(FRAME)
		var sim: FightSim = view.driver.sim
		results.append("%d %s %s %.6f %.6f" % [sim.now, sim.fighters[0].pos, sim.fighters[1].pos, sim.fighters[0].stamina, sim.fighters[1].stamina])
	FighterFigure.RECORDED = true
	assert_eq(results[0], results[1])


func test_his_gloves_stay_out_of_his_own_face() -> void:
	# A minute of two fights on their feet, a picture every tenth of a second (D624): he used to be in it nearly half the time.
	var looked: int = 0
	var inside: int = 0
	for pair: Array in [["boxer", "kicker"], ["muay_thai", "dirty_boxer"]]:
		var view: ArenaView = _view(35001, pair[0], pair[1])
		view.driver.normal_rate = 1.0
		view.driver.auto_slow = false
		for frame in 300:
			view.driver.advance(0.1)
			view._process(0.1)
			for i in 2:
				if not StandingMotion.plays(view.driver.sim, i):
					continue
				looked += 1
				var body: SkinnedBody = view.figures[i].body
				var shapes: Array = body.own_shapes()
				for side: String in ["Left", "Right"]:
					var wrist: Vector3 = body.joint_at(side + "Hand")
					var glove: Vector3 = wrist + body.joint_at(side + "ForeArm").direction_to(wrist) * SkinnedBody.GLOVE_PAST
					var head: Array = shapes[0]
					var near: Vector3 = Geometry3D.get_closest_point_to_segment(glove, head[0], head[1])
					if glove.distance_to(near) < float(head[2]) + SkinnedBody.GLOVE_THICK - 0.05:
						inside += 1
	assert_gt(looked, 200, "they were on their feet")
	assert_lt(inside, looked / 50, "%d of %d pictures" % [inside, looked])


func test_the_other_hand_stays_in_front_of_his_face_on_a_punch() -> void:
	for id: String in ["jab", "cross", "hook", "overhand"]:
		for lead: float in [1.0, -1.0]:
			var view: ArenaView = _thrown(id, "landed", lead)
			var figure: FighterFigure = view.figures[0]
			var left: bool = (String(StandingMotion.MOVES[id].arm) == "l") == (lead > 0.0)
			var guard: Vector3 = figure.body.joint_at("RightHand" if left else "LeftHand") - figure.body.joint_at("Head")
			var ahead: Vector3 = figure.global_position.direction_to(view.figures[1].global_position)
			assert_gt(guard.dot(ahead), 0.0, "%s, lead %d" % [id, int(lead)])


func test_an_overhand_drops_by_the_hip_and_comes_over_the_top() -> void:
	var low: float = INF
	var high: float = -INF
	var view: ArenaView = _view(3, "kicker", "boxer")
	var him: FighterFigure = view.figures[0]
	view.driver.normal_rate = 1.0
	var sim: FightSim = view.driver.sim
	for i in 2:
		sim.fighters[i].clear_action()
		sim.fighters[i].pos = Vector2(-0.6 if i == 0 else 0.6, 0.0)
	for frame in 40:
		view._process(FRAME)
	var hand: String = ("Left" if him.arm_letter(1) == "l" else "Right")
	sim.fighters[0].action_id = "overhand"
	for phase: String in ["telegraph", "windup"]:
		var ticks: int = sim.phase_ticks(sim.fighters[0], "overhand", phase)
		sim.fighters[0].phase = phase
		for tick in ticks:
			sim.fighters[0].phase_ticks_left = ticks - tick
			for frame in 6:
				view.driver._budget = float(frame) / 6.0
				view._process(FRAME)
				var off: float = him.body.joint_at(hand + "Hand").y - him.body.joint_at(hand + "Arm").y
				if off < low:
					low = off
					high = -INF
				high = maxf(high, off)
	assert_lt(low, -0.2, "It drops well under his shoulder first")
	assert_gt(high, 0.1, "Then it comes over, higher than his shoulder")


func test_a_punch_at_a_slipping_man_goes_past_his_head_and_not_through_it() -> void:
	for punch: String in ["jab", "cross"]:
		var view: ArenaView = _view(3, "boxer", "boxer")
		var him: FighterFigure = view.figures[0]
		view.driver.normal_rate = 1.0
		var sim: FightSim = view.driver.sim
		for i in 2:
			sim.fighters[i].clear_action()
			sim.fighters[i].pos = Vector2(-0.8 if i == 0 else 0.8, 0.0)
		for frame in 40:
			view._process(FRAME)
		var side: String = "Left" if him.arm_letter(0 if punch == "jab" else 1) == "l" else "Right"
		var nearest: float = INF
		for phase: String in ["telegraph", "windup", "active"]:
			var ticks: int = sim.phase_ticks(sim.fighters[0], punch, phase)
			for tick in ticks:
				sim.fighters[0].action_id = punch
				sim.fighters[0].phase = phase
				sim.fighters[0].phase_ticks_left = ticks - tick
				if phase != "telegraph":
					sim.fighters[1].action_id = "slip"
					sim.fighters[1].phase = "active"
					sim.fighters[1].phase_ticks_left = 1
				if phase == "active":
					him.show_outcome(punch, "missed")
				for frame in 6:
					view.driver._budget = float(frame) / 6.0
					view._process(FRAME)
					var skull: Vector3 = view.figures[1].body.joint_at("Head") + Vector3.UP * 0.06
					var on: Vector3 = Geometry3D.get_closest_point_to_segment(skull, him.body.joint_at(side + "ForeArm"), him.body.joint_at(side + "Hand"))
					nearest = minf(nearest, on.distance_to(skull))
		assert_gt(nearest, 0.12, punch + " stays out of his head all the way")


func test_an_overhand_he_ducks_carries_on_over_the_top_of_him() -> void:
	var view: ArenaView = _view(3, "boxer", "kicker")
	var him: FighterFigure = view.figures[0]
	view.driver.normal_rate = 1.0
	var sim: FightSim = view.driver.sim
	for i in 2:
		sim.fighters[i].clear_action()
		sim.fighters[i].pos = Vector2(-0.6 if i == 0 else 0.6, 0.0)
	for frame in 40:
		view._process(FRAME)
	var side: String = "Left" if him.arm_letter(1) == "l" else "Right"
	for phase: String in ["telegraph", "windup", "active"]:
		var ticks: int = sim.phase_ticks(sim.fighters[0], "overhand", phase)
		for tick in ticks:
			sim.fighters[0].action_id = "overhand"
			sim.fighters[0].phase = phase
			sim.fighters[0].phase_ticks_left = ticks - tick
			if phase != "telegraph":
				sim.fighters[1].action_id = "slip"
				sim.fighters[1].phase = "active"
				sim.fighters[1].phase_ticks_left = 1
			if phase == "active":
				him.show_outcome("overhand", "missed")
			for frame in 6:
				view.driver._budget = float(frame) / 6.0
				view._process(FRAME)
	var past: Vector3 = him.body.joint_at(side + "Hand") - view.figures[1].body.joint_at("Head")
	assert_gt(past.y, 0.05, "His fist is above the other man's head")
	assert_gt(past.dot(-him.global_basis.z.normalized()), 0.0, "And past it")


func test_a_kick_keeps_the_bend_its_ankle_was_recorded_with() -> void:
	for kick: String in ["body_kick", "head_kick", "teep"]:
		var view: ArenaView = _thrown(kick, "landed", -1.0)
		var body: SkinnedBody = view.figures[0].body
		var shin: Vector3 = body.joint_at("RightFoot") - body.joint_at("RightLeg")
		var toes: Vector3 = body.joint_at("RightToeBase") - body.joint_at("RightFoot")
		var bend: float = rad_to_deg(shin.angle_to(toes))
		assert_lt(bend, 110.0 if kick == "teep" else 60.0, "%s: his foot carries on from the shin" % kick)


func test_his_toes_and_front_foot_stand_on_the_canvas_in_his_stance() -> void:
	var view: ArenaView = _view(3, "kicker", "boxer")
	var sim: FightSim = view.driver.sim
	view.driver.held = true
	for i in 2:
		sim.fighters[i].clear_action()
	for frame in 120:
		view._process(FRAME)
		if frame < 30:
			continue
		for figure: FighterFigure in view.figures:
			var body: SkinnedBody = figure.body
			for side: String in ["Left", "Right"]:
				assert_between(body.joint_at(side + "ToeBase").y, -0.01, 0.1, "The ball of his foot is on it")
			var front: String = "Left" if figure.arm_letter(0) == "l" else "Right"
			var lifted: float = body.joint_at(front + "Foot").y - body.rest_of(front + "Foot").origin.y
			assert_lt(lifted, 0.07, "His front heel stays near it")
