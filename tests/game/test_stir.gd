extends GutTest
## Two men tied up breathe and work against each other instead of sitting dead still (D609, Stir). Presentation only.

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


func _tied(where: String) -> Array:
	var sim := FightSim.new(3, _roster.make_pair("wrestler", "bjj"), _actions)
	var roles: Array[String] = [PositionLibrary.TOP, PositionLibrary.BOTTOM]
	if where == PositionLibrary.CLINCH:
		roles = [PositionLibrary.NEUTRAL, PositionLibrary.NEUTRAL]
	sim.situation.set_to(sim.positions.get_position(where), roles)
	for i in 2:
		sim.fighters[i].clear_action()
		sim.fighters[i].pos = Vector2(0.4 - 0.8 * i, 0.0)
	var view := ArenaView.new()
	add_child_autofree(view)
	view.watch(FightDriver.new(sim))
	for n in 3:
		view._process(1.0)
	return [sim, view]


## How far a bone of fighter `i` wanders over 4 s of nobody doing anything.
func _wander(view: ArenaView, bones: Array) -> Array[float]:
	var from: Array[Vector3] = []
	var far: Array[float] = []
	for b: Array in bones:
		from.append(view.figures[b[0]].body._world_at(b[1]))
		far.append(0.0)
	for n in 120:
		view._process(1.0 / 30.0)
		for k in bones.size():
			far[k] = maxf(far[k], view.figures[bones[k][0]].body._world_at(bones[k][1]).distance_to(from[k]))
	return far


func test_tied_up_both_men_keep_moving_a_little() -> void:
	for where: String in ["full_guard", "half_guard", "side_control", "mount", "back_control", "crucifix", "clinch"]:
		var view: ArenaView = _tied(where)[1]
		var far: Array[float] = _wander(view, [[0, "Head"], [1, "Head"]])
		for i in 2:
			assert_gt(far[i], 0.02, "%s: fighter %d isn't a statue" % [where, i])
			assert_lt(far[i], 0.22, "%s: fighter %d stays where he is" % [where, i])


func test_feet_on_the_canvas_stay_planted_while_they_work() -> void:
	var view: ArenaView = _tied("mount")[1]
	for far: float in _wander(view, [[0, "LeftFoot"], [0, "RightFoot"], [1, "LeftFoot"], [1, "RightFoot"]]):
		assert_lt(far, 0.03, "planted")


func test_their_bodies_stay_as_close_as_the_pose_has_them() -> void:
	var view: ArenaView = _tied("side_control")[1]
	var apart: float = view.figures[0].body.hips_at().distance_to(view.figures[1].body.hips_at())
	for n in 90:
		view._process(1.0 / 30.0)
		assert_almost_eq(view.figures[0].body.hips_at().distance_to(view.figures[1].body.hips_at()), apart, 0.015)


func test_paused_they_hold_still() -> void:
	var view: ArenaView = _tied("full_guard")[1]
	view.driver.paused = true
	for far: float in _wander(view, [[0, "Head"], [1, "Head"]]):
		assert_lt(far, 0.005, "a paused fight doesn't move")


func test_on_their_feet_apart_nothing_is_added() -> void:
	var made: Array = _tied(PositionLibrary.CLINCH)
	var sim: FightSim = made[0]
	var view: ArenaView = made[1]
	var roles: Array[String] = [PositionLibrary.NEUTRAL, PositionLibrary.NEUTRAL]
	sim.situation.set_to(sim.positions.get_position("standing"), roles)
	view._process(1.0)
	assert_eq(view._clinch_rigs[0].stir_together, Transform3D.IDENTITY)
	assert_eq(view._clinch_rigs[1].stir_chest, 0.0)


func test_a_hold_is_fought_harder_the_deeper_it_is() -> void:
	var calm: float = 0.0
	var deep: float = 0.0
	for n in 200:
		calm = maxf(calm, Stir.together(n * 0.05, 1.0, 0.0).origin.length())
		deep = maxf(deep, Stir.together(n * 0.05, 1.0, 1.0).origin.length())
	assert_gt(deep, calm * 1.4)
	assert_gt(Stir.rate(1.0), Stir.rate(0.0))
	assert_gt(Stir.breathing(1.0), Stir.breathing(0.0), "a tired man breathes faster")
