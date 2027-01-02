extends GutTest
## The hammerfist, and strikes from the bottom that don't fold him up through himself (D628).


## Drives `action` thrown by fighter `by` in `where` (fighter 0 on top), and calls `seen` with the view after each frame.
func _throw(where: String, by: int, action: String, seen: Callable) -> void:
	var sim := FightSim.new(3, FighterLibrary.load_dir().make_pair("wrestler", "bjj"), ActionLibrary.load_dir())
	for i in 2:
		sim.fighters[i].clear_action()
		sim.fighters[i].pos = Vector2(-0.4 if i == 0 else 0.4, 0.0)
	sim.situation.set_to(sim.positions.get_position(where), [PositionLibrary.TOP, PositionLibrary.BOTTOM])
	var view := ArenaView.new()
	add_child_autofree(view)
	view.stirring = false
	view.watch(FightDriver.new(sim))
	view.driver.normal_rate = 1.0
	for frame in 60:
		view._process(1.0 / 60.0)
	for phase: String in ["telegraph", "windup", "active"]:
		var ticks: int = sim.phase_ticks(sim.fighters[by], action, phase)
		for tick in ticks:
			sim.now += 1
			sim.fighters[by].action_id = action
			sim.fighters[by].phase = phase
			sim.fighters[by].phase_ticks_left = ticks - tick
			for frame in 6:
				view.driver._budget = float(frame) / 6.0
				view._process(1.0 / 60.0)
				seen.call(view, phase)


func test_a_hammerfist_goes_up_over_his_head_and_comes_down_on_the_face() -> void:
	var got := {"high": -INF, "near": INF}
	_throw("mount", 0, "hammerfist", func(view: ArenaView, phase: String) -> void:
		var top: SkinnedBody = view.figures[0].body
		var side: String = "Left" if view.figures[0].arm_letter(0 if FighterFigure.limb_for("hammerfist").begins_with("lead") else 1) == "l" else "Right"
		var hand: Vector3 = top.joint_at(side + "Hand")
		got.high = maxf(float(got.high), hand.y - top.joint_at("Head").y)
		if phase == "active":
			got.near = minf(float(got.near), hand.distance_to(view.figures[1].body.joint_at("Head"))))
	assert_gt(float(got.high), 0.0, "His fist goes up past the top of his neck")
	assert_lt(float(got.near), 0.28, "And lands on the face")


func test_a_man_hitting_up_keeps_his_other_arm_in_front_of_him() -> void:
	for action: String in ["bottom_punch", "bottom_elbow"]:
		var got := {"behind": INF, "near": INF}
		_throw("full_guard", 1, action, func(view: ArenaView, phase: String) -> void:
			var under: SkinnedBody = view.figures[1].body
			var ahead: Vector3 = -under.turn_of("Spine2").z
			for side: String in ["Left", "Right"]:
				got.behind = minf(float(got.behind), (under.joint_at(side + "Hand") - under.joint_at("Neck")).dot(ahead))
			if phase == "active":
				var face: Vector3 = view.figures[0].body.joint_at("Head")
				for joint: String in ["LeftHand", "RightHand", "LeftForeArm", "RightForeArm"]:
					got.near = minf(float(got.near), under.joint_at(joint).distance_to(face)))
		assert_gt(float(got.behind), 0.0, action + ": neither hand ends up behind his own neck")
		assert_lt(float(got.near), 0.3, action + ": and it gets to the face")
