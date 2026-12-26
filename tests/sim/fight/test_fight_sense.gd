extends GutTest
## What a fighter makes of the fight he's in (FightSense, docs/01 §48, D511–D515): what a move is worth from here,
## what has worked, the gas tank, the other man's patterns, the scorecards and the clock.

## spot → move → worth, odds, by odds, edge, by edge, finishes, finished, looks.
const TABLE := { "standing pocket": {
	"jab": [2.0, 0.5, 10.0, 0.0, 0.0, 0.0, 0.0, 500], "hook": [6.0, 0.5, 10.0, 0.0, 0.0, 2.0, 1.5, 500],
	"double_leg": [-3.0, 0.4, 10.0, 0.0, 20.0, 0.0, 0.0, 500],
} }

var _actions: ActionLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()


## Two men in the pocket, the first with this Fight IQ, knowing only TABLE.
func _sim(iq: int = 50, his: Dictionary = {}) -> FightSim:
	var sim := FightSim.new(7, [FighterState.new("Reader", { "fight_iq": iq }, ["jab", "hook", "double_leg"], 0.05), FighterState.new("Other", his)], _actions)
	sim.fighters[0].pos = Vector2(-0.6, 0.0)
	sim.fighters[1].pos = Vector2(0.6, 0.0)
	var sense: FightSense = _sense(sim)
	sense.spots = TABLE
	sense.look(sim.views[0])
	return sim


func _sense(sim: FightSim) -> FightSense:
	return sim.decisions[0].ai.sense


func _worth(sim: FightSim, id: String, chance: float) -> float:
	return _sense(sim).worth(sim.views[0], _actions.get_action(id), chance)


# --- What a move is worth ----------------------------------------------------------

func test_a_move_is_worth_more_at_better_odds() -> void:
	var sim: FightSim = _sim()
	assert_almost_eq(_worth(sim, "jab", 0.5), 2.0, 0.001, "worth the table's number at its average odds")
	assert_almost_eq(_worth(sim, "jab", 0.7), 4.0, 0.001, "and ten points of odds are worth a point here")
	assert_eq(_worth(sim, "cross", 0.5), INF, "it says so when it doesn't know a move here")


func test_a_smart_fighter_leans_on_what_a_move_is_worth_more_than_a_dim_one() -> void:
	var gap := func(iq: int) -> float:
		var sim: FightSim = _sim(iq)
		return _sense(sim).valued(sim.views[0], _actions.get_action("hook"), 0.5) / _sense(sim).valued(sim.views[0], _actions.get_action("jab"), 0.5)
	assert_gt(gap.call(50), 1.0, "the hook is worth more than the jab here")
	assert_gt(gap.call(90), gap.call(20) * 1.2, "and the smart one sees it better")


func test_a_move_worth_less_than_waiting_mostly_waits() -> void:
	var sim: FightSim = _sim(80)
	var view: FightView = sim.views[0]
	assert_eq(_sense(sim).goes_for(view, _actions.get_action("hook"), 0.5), 1.0, "a good one goes straight away")
	assert_lt(_sense(sim).goes_for(view, _actions.get_action("double_leg"), 0.4), 0.3, "a bad shot waits for a better moment")
	assert_gt(_sense(sim).goes_for(view, _actions.get_action("double_leg"), 0.8), 0.9, "the same shot at good odds doesn't")


func test_hand_fighting_is_never_judged_on_the_next_few_seconds_alone() -> void:
	var sim: FightSim = _sim(100)
	_sense(sim).spots = { "standing pocket": { "head_post": [-4.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 500] } }
	assert_eq(_worth(sim, "head_post", 0.5), FightSense.CLINCH_LEAST, "a grip pays off later")
	assert_eq(_worth(sim, "swat_post", 0.5), FightSense.CLINCH_LEAST, "also when the table hasn't seen it here")


func test_his_corner_asking_for_a_move_ends_the_waiting() -> void:
	var sim: FightSim = _sim(100)
	var layer: DecisionLayer = sim.decisions[0]
	var waits := func() -> int:
		var count: int = 0
		for n in 40:
			count += int(layer.ai._waits(sim.views[0], layer, "double_leg"))
		return count
	assert_gt(waits.call(), 20, "a smart man mostly lets this shot go by")
	layer.calls.focus = { "call": { "id": "shoot", "focus": { "weights": { "takedown": 1.5 } } }, "until": 1000 }
	assert_eq(waits.call(), 0, "but not when his corner wants it")


func test_a_shot_that_keeps_getting_stuffed_stops_looking_good() -> void:
	var sim: FightSim = _sim()
	var fresh: float = _worth(sim, "double_leg", 0.6)
	for n in 5:
		_sense(sim).tried("double_leg", false)
	assert_lt(_worth(sim, "double_leg", 0.6), fresh - 2.0, "five stuffed: he believes in it less")
	for n in 10:
		_sense(sim).tried("double_leg", true)
	assert_gt(_worth(sim, "double_leg", 0.6), fresh, "and more once they start working")


func test_a_takedown_is_worth_more_on_a_man_who_is_lost_on_his_back() -> void:
	var lost: float = _worth(_sim(50, { "guard": 20, "scrambles": 20, "submission_defense": 20 }), "double_leg", 0.4)
	var even: float = _worth(_sim(), "double_leg", 0.4)
	var at_home: float = _worth(_sim(50, { "guard": 80, "scrambles": 80, "submission_defense": 80 }), "double_leg", 0.4)
	assert_almost_eq(even, -3.0, 0.001)
	assert_almost_eq(lost - even, 6.0, 0.001, "30 stat points better on the mat than on the feet")
	assert_lt(at_home, even, "nobody shoots on the man who wants to be there")


# --- The gas tank ------------------------------------------------------------------

func test_a_tired_fighter_counts_what_a_move_costs_him() -> void:
	var sim: FightSim = _sim()
	var fresh: float = _worth(sim, "jab", 0.5)
	sim.fighters[0].stamina = sim.fighters[0].max_stamina() * 0.2
	_sense(sim).look(sim.views[0])
	assert_lt(_worth(sim, "jab", 0.5), fresh, "the jab's stamina comes off what it's worth")
	assert_lt(_worth(sim, "double_leg", 0.4) + 3.0, _worth(sim, "jab", 0.5) - fresh, "a shot costs more than a jab")


func test_the_tank_is_there_to_be_emptied_by_the_last_bell() -> void:
	var sim: FightSim = _sim()
	sim.fighters[0].stamina = sim.fighters[0].max_stamina() * 0.2
	sim.clock.current_round = sim.clock.rounds
	sim.clock.tick_in_round = sim.clock.ticks_per_round() - 1
	_sense(sim).look(sim.views[0])
	assert_almost_eq(_sense(sim).price, 0.0, 0.01, "nothing to save it for")


# --- Patterns ----------------------------------------------------------------------

func test_a_move_he_keeps_seeing_gets_easier_to_read() -> void:
	var sim: FightSim = _sim()
	assert_eq(_sense(sim).seen_it("body_kick"), 0.0, "the first one says nothing")
	for n in 4:
		_sense(sim).seen_it("body_kick")
	assert_gt(_sense(sim).seen_it("body_kick"), 0.1, "the sixth in a row doesn't surprise him")
	assert_eq(_sense(sim).seen_it("jab"), 0.0, "the jab still does")


func test_a_fighter_mixes_up_what_he_throws_too_often() -> void:
	var sim: FightSim = _sim()
	assert_eq(_sense(sim).mixing("jab"), 1.0)
	for n in 8:
		_sense(sim).threw("jab")
	assert_between(_sense(sim).mixing("jab"), 0.6, 0.85, "a bit less keen: a jabber still jabs")
	assert_eq(_sense(sim).mixing("hook"), 1.0)


# --- Where he's winning it -----------------------------------------------------------

func test_a_man_losing_on_the_feet_looks_for_the_clinch_and_the_mat() -> void:
	var sim: FightSim = _sim()
	var sense: FightSense = _sense(sim)
	assert_eq(sense.shift(StyleLeanings.BASE), 0.0, "nothing has happened yet")
	sim._round_points[1] = 60.0
	sense.look(sim.views[0])
	assert_gt(sense.shift(StyleLeanings.BASE), 15.0, "beaten to the punch: he'd rather grab him")
	assert_lt(sense.shift(StyleLeanings.RANGE), -15.0, "and not stand in front of him either")
	assert_eq(sense.news.size(), 2, "the feed hears about both, once")
	sense.look(sim.views[0])
	assert_eq(sense.news.size(), 2)


func test_the_feed_says_whether_hes_losing_it_there_or_winning_it_somewhere_else() -> void:
	var sim: FightSim = _sim()
	var beaten: FightSense = _sense(sim)
	beaten._places[FightSense.OUTSIDE] = [10.0, 90.0]
	beaten._places[FightSense.INSIDE] = [10.0, 90.0]
	beaten.look(sim.views[0])
	assert_string_contains(_feed_line(sim, beaten), "isn't winning it on the feet")
	sim = _sim()
	var winning: FightSense = _sense(sim)
	winning._places[FightSense.OUTSIDE] = [90.0, 10.0]
	winning._places[FightSense.INSIDE] = [90.0, 10.0]
	winning.look(sim.views[0])
	assert_string_contains(_feed_line(sim, winning), "is winning it on the feet")  # Not a word about a mat they've never been on.


## What the feed says about the first change of plan he had to tell it.
func _feed_line(sim: FightSim, sense: FightSense) -> String:
	return FightLogFormatter.describe(FightEvent.new(10, 1, FightEvent.CHANGED_PLAN, 0, sense.news[0]), sim)


# --- The scorecards and the clock ----------------------------------------------------

## What he's fighting for, this many rounds up with this many left after this one, `ahead` in it and `left` ticks to go.
func _plan(up: int, after: int, ahead: float, left: int) -> String:
	var sim: FightSim = _sim()
	var sense: FightSense = _sense(sim)
	sim.clock.current_round = sim.clock.rounds - after
	sim.clock.tick_in_round = sim.clock.ticks_per_round() - left
	sense.rounds_up = up
	sense.margin = ahead
	return sense._plan(sim.views[0])


func test_two_rounds_down_in_the_last_round_he_goes_for_the_finish() -> void:
	assert_eq(_plan(-2, 0, 0.0, 2500), FightSense.CHASE)
	assert_eq(_plan(-2, 0, 30.0, 300), FightSense.CHASE, "winning this round doesn't save him")


func test_two_rounds_up_in_the_last_round_he_takes_no_risks() -> void:
	assert_eq(_plan(2, 0, 0.0, 2500), FightSense.BANK)


func test_level_going_into_the_last_round_he_presses_until_its_his() -> void:
	assert_eq(_plan(0, 0, 0.0, 2500), FightSense.PRESS)
	assert_eq(_plan(0, 0, 40.0, 600), FightSense.BANK, "well ahead in it with a minute left")


func test_under_pride_rules_he_counts_the_whole_fight_and_not_the_rounds() -> void:
	var sim: FightSim = _sim()
	var sense: FightSense = _sense(sim)
	sim.views[0].ruleset = Ruleset.load_id("pride")
	sim.clock.current_round = sim.clock.rounds
	sim.clock.tick_in_round = sim.clock.ticks_per_round() - 600
	sense.rounds_up = -2
	sense._carried = 40.0
	assert_eq(sense._plan(sim.views[0]), FightSense.BANK, "well ahead over the fight, whoever won the rounds")
	sense._carried = 5.0
	assert_eq(sense._plan(sim.views[0]), FightSense.PRESS)
	sense._carried = -40.0
	assert_eq(sense._plan(sim.views[0]), FightSense.CHASE, "too far behind to win back in a minute")
	sim.clock.current_round = 1
	assert_eq(sense._plan(sim.views[0]), FightSense.EVEN, "nothing's settled yet")


func test_a_close_round_is_worth_stealing_late_and_not_early() -> void:
	assert_eq(_plan(0, 2, 2.0, 2500), FightSense.EVEN)
	assert_eq(_plan(0, 2, 2.0, 500), FightSense.PRESS)


func test_a_new_plan_tells_the_feed_why_once_a_round() -> void:
	var sim: FightSim = _sim()
	var sense: FightSense = _sense(sim)
	sim.clock.current_round = sim.clock.rounds
	sense.look(sim.views[0])
	sense.rounds_up = -3
	sense.news.clear()
	sense.look(sim.views[0])
	sense.look(sim.views[0])
	assert_eq(sense.news, [{ "why": FightSense.CHASE, "fight": true }] as Array[Dictionary])
	var event := FightEvent.new(10, 3, FightEvent.CHANGED_PLAN, 0, { "why": FightSense.CHASE })
	assert_string_contains(FightLogFormatter._describe(event, sim), "needs a finish")


func test_the_feed_says_whether_its_the_fight_or_only_the_round_he_has_in_mind() -> void:
	var sim: FightSim = _sim()
	var sense: FightSense = _sense(sim)
	sim.clock.current_round = 1
	sim.clock.tick_in_round = sim.clock.ticks_per_round() - 300
	assert_false(sense._for_the_fight(sim.views[0], FightSense.PRESS), "a close first round is only a round")
	sim.clock.current_round = sim.clock.rounds
	sense.rounds_up = 1
	assert_true(sense._for_the_fight(sim.views[0], FightSense.BANK), "a round up in the last is the fight")
	var event := FightEvent.new(10, 1, FightEvent.CHANGED_PLAN, 0, { "why": FightSense.BANK, "fight": false })
	assert_string_contains(FightLogFormatter.describe(event, sim), "seeing it out")


# --- Switched off ------------------------------------------------------------------

func test_with_every_part_switched_off_he_fights_as_before() -> void:
	var sim: FightSim = _sim()
	var sense: FightSense = _sense(sim)
	for part in FightSense.PARTS:
		sense.without[part] = true
	sense.plan = FightSense.EVEN
	sense.look(sim.views[0])
	assert_eq(sense.valued(sim.views[0], _actions.get_action("hook"), 0.5), 1.0)
	assert_eq(sense.price, 0.0)
	assert_eq(sense.seen_it("jab") + sense.seen_it("jab") + sense.seen_it("jab") + sense.seen_it("jab"), 0.0)
	assert_eq(sense.plan, FightSense.EVEN)
	for leaning in StyleLeanings.LEANINGS:
		assert_eq(sense.shift(leaning), 0.0)
