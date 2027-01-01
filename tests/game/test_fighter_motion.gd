extends GutTest
## Motion is presentation only: support contacts, pause, and limb reach.


## These check the pieces' own poses on his feet, still used where a move has no recording (D611).
func before_each() -> void:
	FighterFigure.RECORDED = false


func after_each() -> void:
	FighterFigure.RECORDED = true


func test_a_step_keeps_the_other_foot_planted_and_pause_freezes_the_swing() -> void:
	var motion := FighterMotion.new()
	var goals: Array[Vector3] = [Vector3(-0.2, 0, -0.2), Vector3(0.2, 0, 0.2)]
	motion.update(goals, [true, true], 0.0)
	var planted: Array[Vector3] = motion.feet.duplicate()
	goals[0].z -= 0.25
	goals[1].z -= 0.25
	motion.update(goals, [true, true], 0.016)
	var swinging: int = motion.swing
	motion.update(goals, [true, true], 0.08)
	assert_gt(motion.feet[swinging].y, 0.04, "a stepping foot clears the canvas")
	assert_eq(motion.feet[1 - swinging], planted[1 - swinging], "the support foot stays fixed in world space")
	var paused: Array[Vector3] = motion.feet.duplicate()
	for frame in 20:
		motion.update(goals, [true, true], 0.0)
	assert_eq(motion.feet, paused, "pause freezes mid-step")
	for frame in 60:
		motion.update(goals, [true, true], 1.0 / 60.0)
	for i in 2:
		assert_lt(motion.feet[i].distance_to(goals[i]), 0.01, "both feet finish in the new stance")
	assert_eq(motion.swing, -1)


func test_releasing_a_kicking_leg_cancels_its_support_step() -> void:
	var motion := FighterMotion.new()
	var goals: Array[Vector3] = [Vector3.ZERO, Vector3.RIGHT]
	motion.update(goals, [true, true], 0.0)
	goals[0].z = -0.3
	motion.update(goals, [true, true], 0.016)
	assert_eq(motion.swing, 0)
	motion.update(goals, [false, true], 0.016)
	assert_eq(motion.swing, -1, "kicks release the step planner")


func test_the_only_supporting_foot_stays_down_during_a_kick() -> void:
	for kick in 2:
		var motion := FighterMotion.new()
		var goals: Array[Vector3] = [Vector3(-0.2, 0.032, -0.2), Vector3(0.2, 0.032, 0.2)]
		motion.update(goals, [true, true], 0.0)
		var support: Array[bool] = [true, true]
		support[kick] = false
		var planted := motion.feet[1 - kick]
		for frame in 30:
			goals[1 - kick].z += 0.008
			motion.update(goals, support, 1.0 / 60.0)
			assert_eq(motion.swing, -1, "the remaining support cannot start a step")
			assert_almost_eq(motion.feet[1 - kick], planted, Vector3.ONE * 0.0001, "the foot stays at its planted spot")
		motion.update(goals, [true, true], 1.0 / 60.0)
		assert_eq(motion.swing, 1 - kick, "normal stepping resumes with both feet available")


func test_the_supporting_foot_lands_when_the_other_leg_lifts() -> void:
	var motion := FighterMotion.new()
	var goals: Array[Vector3] = [Vector3(-0.2, 0.032, -0.2), Vector3(0.2, 0.032, 0.2)]
	motion.update(goals, [true, true], 0.0)
	goals[1].z += 0.3
	motion.update(goals, [true, true], 0.01)
	motion.update(goals, [true, true], 0.08)
	assert_gt(motion.feet[1].y, goals[1].y, "the step has lifted")
	var spot := motion.feet[1]
	motion.update(goals, [false, true], 0.016)
	assert_eq(motion.swing, -1)
	assert_almost_eq(motion.feet[1], Vector3(spot.x, goals[1].y, spot.z), Vector3.ONE * 0.0001, "lands under the current foot position")
	goals[0].z = -0.5
	motion.update(goals, [true, true], 0.016)
	assert_eq(motion.feet[0], goals[0], "a returning foot replants at its current stance")


func test_leg_solver_preserves_bone_lengths_and_handles_degenerate_poles() -> void:
	var hip := Vector3(0, 0.85, 0)
	for target: Vector3 in [Vector3(0, 0.1, -0.2), Vector3(0, 0.85, -4), hip, hip + Vector3.UP * 0.2]:
		for pole: Vector3 in [Vector3.FORWARD, Vector3.UP, Vector3.ZERO]:
			var leg: Array[Vector3] = FighterMotion.solve(hip, target, pole)
			assert_true(leg[0].is_finite() and leg[1].is_finite())
			assert_almost_eq(hip.distance_to(leg[0]), FighterMotion.THIGH, 0.0001)
			assert_almost_eq(leg[0].distance_to(leg[1]), FighterMotion.SHIN, 0.0001)


func test_walking_and_retreating_keep_support_contacts_within_leg_reach() -> void:
	var actions := ActionLibrary.load_dir()
	var sim := FightSim.new(3, FighterLibrary.load_dir().make_pair("boxer", "kicker"), actions)
	var figure := FighterFigure.new(Color.RED)
	add_child_autofree(figure)
	var max_error: float = 0.0
	for direction: float in [-1.0, 1.0]:
		for frame in 240:
			var at := Vector2(0, direction * float(frame) / 60.0)
			figure.show_state(sim, 0, at, at + Vector2(0, -1), 1.0 / 60.0)
			for i in 2:
				max_error = maxf(max_error, figure._feet[i].global_position.distance_to(figure.motion.feet[i]))
	assert_lt(max_error, 0.025, "the visible foot should reach the planned contact at 1 m/s")


func test_a_punch_extends_through_windup_and_returns_to_guard_during_recovery() -> void:
	var actions := ActionLibrary.load_dir()
	var sim := FightSim.new(3, FighterLibrary.load_dir().make_pair("boxer", "kicker"), actions)
	var figure := FighterFigure.new(Color.RED)
	add_child_autofree(figure)
	var f: FighterState = sim.fighters[0]
	f.action_id = "cross"
	f.phase = "windup"
	f.phase_ticks_left = sim.phase_ticks(f, "cross", "windup")
	var loaded: Dictionary = figure.pose_for(sim, 0)
	f.phase_ticks_left = 0
	var extended: Dictionary = figure.pose_for(sim, 0)
	assert_gt(extended.reach_rear, loaded.reach_rear + 0.3)
	assert_lt(extended.twist, loaded.twist - 0.2, "the hips turn with the rear hand (out of its load, D360)")
	f.phase = "recovery"
	f.phase_ticks_left = sim.phase_ticks(f, "cross", "recovery")
	assert_almost_eq(float(figure.pose_for(sim, 0).reach_rear), float(extended.reach_rear), 0.001, "no jump at recovery start")
	f.phase_ticks_left = 0
	assert_almost_eq(float(figure.pose_for(sim, 0).reach_rear), 1.0, 0.001, "back in guard by recovery end")


func test_the_fitted_support_foot_pivots_at_its_own_forefoot() -> void:
	for action: String in ["teep", "body_kick", "knee", "check_kick"]:
		for lead: float in [-1.0, 1.0]:
			var sim := FightSim.new(3, FighterLibrary.load_dir().make_pair("kicker", "boxer"), ActionLibrary.load_dir())
			sim.fighters[0].pos = Vector2(-0.9, 0.0)
			sim.fighters[1].pos = Vector2(0.9, 0.0)
			var view := ArenaView.new()
			add_child_autofree(view)
			view.watch(FightDriver.new(sim))
			view.figures[0].lead = lead
			var fighter: FighterState = sim.fighters[0]
			fighter.action_id = action
			fighter.phase = "active"
			fighter.phase_ticks_left = 1
			for frame in 60:
				view._process(1.0 / 60.0)
			var figure: FighterFigure = view.figures[0]
			var pose := figure.body_pose()
			var supports := 0
			for side: String in ["l", "r"]:
				if not pose.has("ball_" + side):
					continue
				supports += 1
				var bone := "LeftToeBase" if side == "l" else "RightToeBase"
				var wanted: Vector3 = pose["ball_" + side] + Vector3.UP * figure.body._at(bone).y
				assert_lt(figure.body._world_at(bone).distance_to(wanted), 0.045, action + " pivots about its fitted forefoot")
			assert_eq(supports, 1, action + " has one planted supporting foot")
			assert_eq(figure.motion.swing, -1, action + " keeps the supporting foot down")


func test_the_foot_he_kicks_off_hops_after_him_when_he_leaves_it_behind() -> void:
	var motion := FighterMotion.new()
	var goals: Array[Vector3] = [Vector3(0, 0, -0.2), Vector3(0, 0, 0.2)]
	var one: Array[bool] = [true, false]
	motion.update(goals, one, 1.0 / 30.0)
	var furthest: float = 0.0
	for n in 30:  # Carried half a metre along while the other leg is up (D604).
		goals = [goals[0] + Vector3(0.02, 0, 0) if n < 25 else goals[0], goals[1]]
		motion.update(goals, one, 1.0 / 30.0)
		furthest = maxf(furthest, motion.feet[0].distance_to(goals[0]))
		assert_lt(motion.feet[0].y, 0.05, "a low hop")
	assert_lt(furthest, 0.45, "never into the splits")
	assert_lt(motion.feet[0].distance_to(goals[0]), 0.26, "back under him")


func test_a_man_rushing_forward_keeps_his_feet_under_him() -> void:
	var motion := FighterMotion.new()
	var goals: Array[Vector3] = [Vector3(0, 0, -0.2), Vector3(0, 0, 0.2)]
	var both: Array[bool] = [true, true]
	motion.update(goals, both, 1.0 / 30.0)
	var furthest: float = 0.0
	for n in 40:
		goals = [goals[0] + Vector3(0.09, 0, 0), goals[1] + Vector3(0.09, 0, 0)]  # 2.7 m a second.
		motion.update(goals, both, 1.0 / 30.0)
		for i in 2:
			furthest = maxf(furthest, motion.feet[i].distance_to(goals[i]))
	assert_lt(furthest, 0.75)
