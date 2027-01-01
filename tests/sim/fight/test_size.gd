extends GutTest
## Reach and height count on the feet (docs/01 §52, D584, D585): a longer man lands more from long and
## mid range and a shorter one more inside, a taller man's head is harder to reach, a shorter man gets
## in under him to shoot, and none of it applies once they're tied up or on the ground.

const SEED: int = 20261228

var _actions: ActionLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()


## A man with this height and reach (no frame at all when `height_cm` is 0).
func _man(name_: String, height_cm: int = 0, reach_cm: int = 0) -> FighterState:
	var profile: Dictionary = { "id": name_.to_lower(), "name": name_, "stats": {} }
	if height_cm > 0:
		profile.frame = { "height_cm": height_cm, "reach_cm": reach_cm }
	return FighterState.from_profile(profile)


func _pair(red: FighterState, blue: FighterState, gap: float = 1.8) -> FightSim:
	var sim := FightSim.new(SEED, [red, blue], _actions)
	sim.fighters[0].pos = Vector2(-gap / 2.0, 0.0)
	sim.fighters[1].pos = Vector2(gap / 2.0, 0.0)
	return sim


func _size(sim: FightSim, i: int, id: String, bonus_name: String) -> float:
	for b: Dictionary in sim.odds_breakdown(i, id).bonuses:
		if b.name == bonus_name:
			return b.value
	return 0.0


func test_a_profile_gives_his_height_and_reach_and_one_without_is_average() -> void:
	var tall: FighterState = _man("Tall", 188, 196)
	assert_eq([tall.height_cm, tall.reach_cm], [188, 196])
	var plain: FighterState = _man("Plain")
	assert_eq([plain.height_cm, plain.reach_cm], [FighterState.DEFAULT_HEIGHT_CM, FighterState.DEFAULT_REACH_CM])


func test_the_longer_man_lands_more_from_range_and_the_shorter_one_more_inside() -> void:
	var sim: FightSim = _pair(_man("Long", 178, 190), _man("Short", 178, 180))
	assert_almost_eq(_size(sim, 0, "jab", "reach"), 10 * FightSim.REACH_PER_CM, 0.0001)
	assert_almost_eq(_size(sim, 1, "jab", "reach"), -10 * FightSim.REACH_PER_CM, 0.0001)
	var close: FightSim = _pair(_man("Long", 178, 190), _man("Short", 178, 180), 1.2)
	assert_eq(close.band(), Octagon.BAND_POCKET)
	assert_almost_eq(_size(close, 0, "jab", "reach"), -10 * FightSim.REACH_INSIDE_PER_CM, 0.0001)
	assert_almost_eq(_size(close, 1, "jab", "reach"), 10 * FightSim.REACH_INSIDE_PER_CM, 0.0001)


func test_a_taller_man_is_harder_to_hit_upstairs_and_easier_to_shoot_on() -> void:
	var sim: FightSim = _pair(_man("Tall", 190, 190), _man("Short", 178, 190))
	assert_almost_eq(_size(sim, 0, "jab", "height"), 12 * FightSim.HEIGHT_HEAD_PER_CM, 0.0001)
	assert_almost_eq(_size(sim, 1, "jab", "height"), -12 * FightSim.HEIGHT_HEAD_PER_CM, 0.0001)
	assert_eq(_size(sim, 1, "body_kick", "height"), 0.0, "to the body his height doesn't matter")
	assert_almost_eq(_size(sim, 1, "double_leg", "height"), 12 * FightSim.HEIGHT_SHOT_PER_CM, 0.0001)
	assert_almost_eq(_size(sim, 0, "double_leg", "height"), -12 * FightSim.HEIGHT_SHOT_PER_CM, 0.0001)


func test_the_size_edge_stops_growing_at_the_cap() -> void:
	var sim: FightSim = _pair(_man("Huge", 210, 230), _man("Small", 160, 160))
	assert_almost_eq(_size(sim, 0, "jab", "reach"), FightSim.SIZE_CAP, 0.0001)
	assert_almost_eq(_size(sim, 1, "jab", "reach"), -FightSim.SIZE_CAP, 0.0001)


func test_men_of_a_size_get_nothing_for_it() -> void:
	var sim: FightSim = _pair(_man("Red", 180, 183), _man("Blue", 180, 183))
	assert_eq(_size(sim, 0, "jab", "reach"), 0.0)
	assert_eq(_size(sim, 0, "jab", "height"), 0.0)
	assert_eq(_size(sim, 0, "double_leg", "height"), 0.0)


func test_reach_and_height_stop_counting_once_they_are_tied_up() -> void:
	var sim: FightSim = _pair(_man("Long", 190, 200), _man("Short", 170, 170), 1.2)
	assert_true(sim.apply_transition(0, "clinch_entry"))
	assert_false(sim.situation.is_standing())
	assert_eq(_size(sim, 0, "knee", "reach"), 0.0)
	assert_eq(_size(sim, 0, "knee", "height"), 0.0)
