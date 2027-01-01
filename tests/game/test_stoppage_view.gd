extends GutTest
## Fights stopped on the feet (D606), on the ground (D607) and by a knockout (D608): the men don't freeze in the middle
## of a punch while the referee waves it off. Presentation only.

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


func _watched(gap: float = 1.2) -> Array:
	var sim := FightSim.new(3, _roster.make_pair("boxer", "kicker"), _actions)
	sim.fighters[0].pos = Vector2(gap / 2.0, 0.0)
	sim.fighters[1].pos = Vector2(-gap / 2.0, 0.0)
	var view := ArenaView.new()
	add_child_autofree(view)
	view.watch(FightDriver.new(sim))
	view.driver._snap()
	_frames(view, 20)
	return [sim, view]


func _frames(view: ArenaView, count: int) -> void:
	for n in count:
		view._process(1.0 / 30.0)


func _stop(sim: FightSim, winner: int, result: String = FightSim.RESULT_TKO) -> void:
	sim._finish(winner, result)


func _throw(sim: FightSim, i: int, action: String) -> void:
	var f: FighterState = sim.fighters[i]
	f.action_id = action
	f.phase = "active"
	f.phase_ticks_left = 1


func _hand(view: ArenaView, i: int) -> float:
	return maxf(view.figures[i].body._world_at("LeftHand").y, view.figures[i].body._world_at("RightHand").y)


func _hips(view: ArenaView, i: int) -> Vector2:
	var at: Vector3 = view.figures[i].body.hips_at()
	return Vector2(at.x, at.z)


func test_stopped_on_the_feet_the_winner_backs_off_and_both_mens_hands_come_down() -> void:
	for winner in 2:
		var made: Array = _watched()
		var sim: FightSim = made[0]
		var view: ArenaView = made[1]
		_throw(sim, winner, "cross")
		_frames(view, 6)
		var gap: float = _hips(view, 0).distance_to(_hips(view, 1))
		var beaten: Vector2 = _hips(view, 1 - winner)
		var up: float = _hand(view, winner)
		_stop(sim, winner)
		_frames(view, 75)
		assert_gt(_hips(view, 0).distance_to(_hips(view, 1)), gap + 0.4, "he backs off")
		assert_lt(_hips(view, 1 - winner).distance_to(beaten), 0.35, "the beaten man stays where he was")
		assert_lt(_hand(view, winner), up - 0.3, "the punch is over")
		assert_lt(_hand(view, 1 - winner), 1.15, "the beaten man's hands are down")


func test_the_beaten_man_covers_up_before_his_hands_come_down() -> void:
	var made: Array = _watched()
	_stop(made[0], 0)
	_frames(made[1], 20)
	assert_gt(_hand(made[1], 1), 1.3, "still covered up as the referee gets there")


func test_the_winner_walks_back_rather_than_sliding() -> void:
	var made: Array = _watched()
	var view: ArenaView = made[1]
	_stop(made[0], 0)
	var last: Vector2 = _hips(view, 0)
	for n in 60:
		_frames(view, 1)
		assert_lt(_hips(view, 0).distance_to(last), 0.12, "no jump")
		last = _hips(view, 0)


func test_stopped_in_the_clinch_they_come_apart() -> void:
	var made: Array = _watched(0.7)
	var sim: FightSim = made[0]
	var view: ArenaView = made[1]
	var roles: Array[String] = [PositionLibrary.NEUTRAL, PositionLibrary.NEUTRAL]
	sim.situation.set_to(sim.positions.get_position(PositionLibrary.CLINCH), roles)
	_frames(view, 20)
	assert_true(view.rig_clinch(sim), "tied up")
	_stop(sim, 1)
	_frames(view, 75)
	assert_false(view.rig_clinch(sim), "let go")
	assert_gt(_hips(view, 0).distance_to(_hips(view, 1)), 0.9, "apart")


func test_stopped_on_the_ground_the_man_on_top_kneels_up_off_him() -> void:
	for where: String in GroundPair.STOPPED:
		for top in 2:
			var made: Array = _watched(0.8)
			var sim: FightSim = made[0]
			var view: ArenaView = made[1]
			var roles: Array[String] = [PositionLibrary.TOP, PositionLibrary.BOTTOM]
			if top == 1:
				roles.reverse()
			sim.situation.set_to(sim.positions.get_position(where), roles)
			_frames(view, 45)
			_throw(sim, top, "ground_punch")
			_frames(view, 6)
			_stop(sim, top)
			_frames(view, 60)
			var body: SkinnedBody = view.figures[top].body
			var name: String = "%s, fighter %d on top" % [where, top]
			assert_gt(body._world_at("Head").y - body.hips_at().y, 0.5, name + ": sat up straight")
			assert_lt(view.figures[1 - top].body._world_at("Head").y, 0.45, name + ": the beaten man still down")
			for hand: String in ["LeftHand", "RightHand"]:
				assert_lt(body._world_at(hand).distance_to(body.hips_at()), 0.5, name + ": his hands on his own legs")


func test_the_referee_waves_off_a_knockout_beside_him_not_in_his_legs() -> void:
	var made: Array = _watched()
	var sim: FightSim = made[0]
	var view: ArenaView = made[1]
	var f: FighterState = sim.fighters[1]
	f.clear_action()
	f.down_ticks = FightSim.DOWN_TICKS
	view._on_event(FightEvent.new(sim.now, 1, FightEvent.KNOCKDOWN, 1, {"by": 0}))
	_frames(view, 2)
	_stop(sim, 0, FightSim.RESULT_KO)
	_frames(view, 80)
	var body: SkinnedBody = view.figures[1].body
	for leg: String in ["Left", "Right"]:
		for foot: String in ["LeftFoot", "RightFoot"]:
			var at: Vector3 = view.referee.body._world_at(foot)
			var hip: Vector3 = body._world_at(leg + "UpLeg")
			var ankle: Vector3 = body._world_at(leg + "Foot")
			var near: Vector3 = Geometry3D.get_closest_point_to_segment(Vector3(at.x, 0, at.z), Vector3(hip.x, 0, hip.z), Vector3(ankle.x, 0, ankle.z))
			assert_gt(near.distance_to(Vector3(at.x, 0, at.z)), 0.12, "off his legs")


func test_a_submission_still_plays_the_tap_and_the_release() -> void:
	var made: Array = _watched(0.8)
	var view: ArenaView = made[1]
	view._finish = {"result": FightSim.RESULT_SUB, "winner": 0, "seconds": 2.0, "shown": false}
	assert_false(view._finish_on_feet(made[0]))
	assert_false(view._finish_on_ground())
