extends GutTest
## Left-handers (docs/01 §54, D590): opposite stances open each man's rear side and hamper the jabs, and a born
## left-hander against a born right-hander is used to it while the other man isn't. Only on the feet.

const SEED: int = 20270101

var _actions: ActionLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()


func _man(name_: String, stance: String = "orthodox") -> FighterState:
	return FighterState.from_profile({ "id": name_.to_lower(), "name": name_, "stance": stance, "stats": {} })


func _pair(red: FighterState, blue: FighterState, gap: float = 1.8) -> FightSim:
	var sim := FightSim.new(SEED, [red, blue], _actions)
	sim.fighters[0].pos = Vector2(-gap / 2.0, 0.0)
	sim.fighters[1].pos = Vector2(gap / 2.0, 0.0)
	return sim


func _bonus(sim: FightSim, i: int, id: String, bonus_name: String) -> float:
	for b: Dictionary in sim.odds_breakdown(i, id).bonuses:
		if b.name == bonus_name:
			return b.value
	return 0.0


func test_two_right_handers_get_nothing_for_their_stance() -> void:
	var sim: FightSim = _pair(_man("Red"), _man("Blue"))
	assert_false(sim.open_stance())
	for id: String in ["cross", "jab", "head_kick"]:
		assert_eq(_bonus(sim, 0, id, "opposite stance"), 0.0, id)
		assert_eq(_bonus(sim, 0, id, "used to this stance"), 0.0, id)
		assert_eq(_bonus(sim, 0, id, "not used to a lefty"), 0.0, id)


func test_opposite_stances_open_the_rear_side_and_hamper_the_jab_for_both() -> void:
	var sim: FightSim = _pair(_man("Red", "southpaw"), _man("Blue"))
	assert_true(sim.open_stance())
	for i in 2:
		assert_almost_eq(_bonus(sim, i, "cross", "opposite stance"), 0.03, 0.0001)
		assert_almost_eq(_bonus(sim, i, "body_kick", "opposite stance"), 0.03, 0.0001)
		assert_almost_eq(_bonus(sim, i, "jab", "opposite stance"), -0.03, 0.0001)
		assert_eq(_bonus(sim, i, "hook", "opposite stance"), 0.0, "the lead hook is neither")


func test_the_born_left_hander_is_used_to_it_and_the_right_hander_is_not() -> void:
	var sim: FightSim = _pair(_man("Red"), _man("Blue", "southpaw"))
	for id: String in ["cross", "jab", "hook", "leg_kick"]:
		assert_almost_eq(_bonus(sim, 1, id, "used to this stance"), FightSim.OPEN_USED_TO, 0.0001, id)
		assert_almost_eq(_bonus(sim, 0, id, "not used to a lefty"), -FightSim.OPEN_USED_TO, 0.0001, id)
	assert_eq(_bonus(sim, 1, "cross", "not used to a lefty"), 0.0)


func test_two_left_handers_get_nothing_for_their_stance() -> void:
	var sim: FightSim = _pair(_man("Red", "southpaw"), _man("Blue", "southpaw"))
	assert_false(sim.open_stance())
	assert_eq(_bonus(sim, 0, "cross", "opposite stance"), 0.0)
	assert_eq(_bonus(sim, 0, "cross", "used to this stance"), 0.0)


func test_a_switched_right_hander_opens_the_sides_but_nobody_is_used_to_it() -> void:
	var sim: FightSim = _pair(_man("Red"), _man("Blue"))
	sim.fighters[0].switched = true
	assert_true(sim.open_stance())
	assert_almost_eq(_bonus(sim, 0, "cross", "opposite stance"), 0.03, 0.0001)
	assert_almost_eq(_bonus(sim, 1, "cross", "opposite stance"), 0.03, 0.0001)
	for i in 2:
		assert_false(sim.used_to_open_stance(i))


func test_a_left_hander_who_switches_loses_his_edge() -> void:
	var sim: FightSim = _pair(_man("Red", "southpaw"), _man("Blue"))
	assert_true(sim.used_to_open_stance(0))
	sim.fighters[0].switched = true
	assert_false(sim.open_stance(), "now both stand orthodox")
	assert_false(sim.used_to_open_stance(0))


func test_stances_stop_counting_once_they_are_tied_up() -> void:
	var sim: FightSim = _pair(_man("Red", "southpaw"), _man("Blue"), 1.2)
	assert_true(sim.apply_transition(0, "clinch_entry"))
	assert_false(sim.situation.is_standing())
	assert_eq(_bonus(sim, 0, "knee", "used to this stance"), 0.0)
	assert_eq(_bonus(sim, 0, "knee", "opposite stance"), 0.0)
