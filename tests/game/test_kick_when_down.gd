extends GutTest
## Soccer kicks and stomps on a man who's down go for his head, from beside him (D623).


func test_he_kicks_from_beside_the_head_and_not_over_the_body() -> void:
	var head := Vector2(1.7, 0.0)
	var hips := Vector2(1.0, 0.0)
	for from: Vector2 in [Vector2(0.0, 0.1), Vector2(0.0, -0.1), Vector2.ZERO]:
		var spot: Vector2 = ArenaView.kick_spot(from, head, hips, 1.15)
		assert_almost_eq(spot.distance_to(head), 1.15, 0.01)
		assert_gt(absf(spot.y), 0.8, "Well off the line of his body")
		assert_true(spot.y * from.y >= 0.0, "On the side he was on")


func test_he_goes_straight_at_a_head_that_lies_toward_him() -> void:
	var spot: Vector2 = ArenaView.kick_spot(Vector2.ZERO, Vector2(1.5, 0.0), Vector2(2.2, 0.0), 1.15)
	assert_almost_eq(spot.x, 0.35, 0.01)
	assert_almost_eq(spot.y, 0.0, 0.01)


func test_the_foot_gets_to_his_head() -> void:
	for kick: String in ["soccer_kick", "stomp"]:
		var main: Node3D = load("res://game/main.tscn").instantiate()
		add_child_autofree(main)
		main.record_dir = ""
		main.start_fight({"red": "bjj", "blue": "kicker", "seed": 35003, "sound_volume": 0.0, "easy": true})
		main.set_process(false)
		main.arena.set_process(false)
		var view: ArenaView = main.arena
		var sim: FightSim = main.driver.sim
		main.driver.held = true
		for i in 2:
			sim.fighters[i].clear_action()
			sim.fighters[i].pos = Vector2(-0.5 if i == 0 else 0.5, 0.0)
		main.driver._snap()
		_play(view, 10)
		sim._knockdown(0, 0.0, true)
		main.driver.held = false
		for k in 30:
			if k % 3 == 2 and k < 20:
				sim.now += 1
			_play(view, 1)
		var nearest: float = INF
		var lifted: float = 0.0
		for phase: String in ["telegraph", "windup", "active"]:
			var ticks: int = sim.phase_ticks(sim.fighters[0], kick, phase)
			for k in ticks * 3:
				sim.fighters[0].action_id = kick
				sim.fighters[0].phase = phase
				sim.fighters[0].phase_ticks_left = ticks - k / 3
				if phase == "active" and k == 0:
					view._on_event(FightEvent.new(sim.now, 0, FightEvent.STRIKE_LANDED, 0, {"action_id": kick, "target": "head", "damage": 9.0}))
				_play(view, 1)
				var head: Vector3 = view.figures[1].body.joint_at("Head")
				for foot: String in ["LeftFoot", "RightFoot"]:
					nearest = minf(nearest, view.figures[0].body.joint_at(foot).distance_to(head))
					if nearest > 0.3:
						lifted = maxf(lifted, view.figures[0].body.joint_at(foot).y)
		assert_lt(nearest, 0.25, "%s: his foot gets to the head" % kick)
		if kick == "stomp":
			assert_gt(lifted, 0.5, "A stomp lifts the foot first, then drops it")


func _play(view: ArenaView, frames: int) -> void:
	for k in frames:
		view._process(1.0 / 30.0)
