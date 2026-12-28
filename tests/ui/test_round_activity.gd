extends GutTest
## RoundActivity: what's landed this round, top left of the fight screen (docs/06 §6.21, D560).

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


func _sim() -> FightSim:
	return FightSim.new(5, _roster.make_pair("wrestler", "kicker"), _actions)


func _activity() -> RoundActivity:
	var activity := RoundActivity.new()
	add_child_autofree(activity)
	return activity


func _happens(sim: FightSim, tick: int, type: String, actor: int, data: Dictionary = {}) -> void:
	sim.events.append(FightEvent.new(tick, sim.clock.current_round, type, actor, data))


func test_a_landed_strike_is_a_bar_where_it_landed_in_the_round() -> void:
	var sim: FightSim = _sim()
	var activity: RoundActivity = _activity()
	sim.clock.tick_in_round = sim.clock.ticks_per_round() / 2
	_happens(sim, sim.clock.ticks_per_round() / 4, FightEvent.STRIKE_LANDED, 1, {"action_id": "jab", "damage": 4})
	activity.update(sim)
	assert_eq(activity.bars.size(), 1)
	assert_almost_eq(float(activity.bars[0].at), 0.25, 0.001, "a quarter of the way through the round")
	assert_eq(int(activity.bars[0].who), 1)
	assert_eq(activity.landed, [0, 1] as Array[int])
	assert_almost_eq(activity.gone, 0.5, 0.001, "half the round has gone")
	activity.update(sim)
	assert_eq(activity.bars.size(), 1, "each event is taken once")


func test_a_harder_shot_is_a_taller_bar_up_to_the_full_height() -> void:
	assert_lt(RoundActivity.height_for(4.0), RoundActivity.height_for(9.0))
	assert_eq(RoundActivity.height_for(RoundActivity.FULL_DAMAGE * 3.0), 1.0)


func test_a_knockdown_belongs_to_the_man_who_landed_it() -> void:
	var sim: FightSim = _sim()
	var activity: RoundActivity = _activity()
	_happens(sim, 10, FightEvent.KNOCKDOWN, 1, {"by": 0})
	activity.update(sim)
	assert_eq(String(activity.bars[0].kind), RoundActivity.KNOCKDOWN)
	assert_eq(int(activity.bars[0].who), 0, "the event's actor is the man who went down")
	assert_eq(activity.landed, [0, 0] as Array[int], "the shot itself is counted, not the fall")


func test_takedowns_and_holds_show_but_a_miss_or_a_grip_doesnt() -> void:
	var sim: FightSim = _sim()
	var activity: RoundActivity = _activity()
	_happens(sim, 10, FightEvent.STRIKE_MISSED, 0, {"action_id": "jab"})
	_happens(sim, 20, FightEvent.GRAPPLE_WON, 0, {"action_id": "pummel", "result": PositionLibrary.SUCCESS})
	_happens(sim, 30, FightEvent.GRAPPLE_WON, 0, {"action_id": "double_leg", "result": PositionLibrary.PARTIAL})
	activity.update(sim)
	assert_eq(activity.bars.size(), 0)
	_happens(sim, 40, FightEvent.GRAPPLE_WON, 0, {"action_id": "double_leg", "result": PositionLibrary.SUCCESS})
	_happens(sim, 50, FightEvent.SUBMISSION_LOCKED, 0, {"action_id": "guillotine", "danger": 20})
	activity.update(sim)
	assert_eq(activity.bars.map(func(b: Dictionary) -> String: return b.kind), [RoundActivity.GRAPPLE, RoundActivity.GRAPPLE])


func test_it_starts_empty_every_round() -> void:
	var sim: FightSim = _sim()
	var activity: RoundActivity = _activity()
	_happens(sim, 10, FightEvent.STRIKE_LANDED, 0, {"action_id": "jab", "damage": 4})
	activity.update(sim)
	assert_eq(activity.bars.size(), 1)
	sim.clock.tick_in_round = sim.clock.ticks_per_round()
	sim.clock.start_next_round()
	activity.update(sim)
	assert_eq(activity.round_number, 2)
	assert_eq(activity.bars.size(), 0, "only the round you're in (Kyle, D560)")
	assert_eq(activity.landed, [0, 0] as Array[int])
	_happens(sim, sim.clock.round_start_tick(2) + 30, FightEvent.STRIKE_LANDED, 0, {"action_id": "jab", "damage": 4})
	activity.update(sim)
	assert_almost_eq(float(activity.bars[0].at), 30.0 / sim.clock.ticks_per_round(), 0.001, "counted from this round's bell")
