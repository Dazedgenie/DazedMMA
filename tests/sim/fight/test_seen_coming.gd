extends GutTest
## Seeing it coming (D519, docs/01 §49): a move the other man read is less likely to work, one he didn't is more
## likely, and against a man of average Fight IQ the two come out even.

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


func _sim() -> FightSim:
	return FightSim.new(7, _roster.make_pair("boxer", "kicker"), _actions)


## The odds of the red corner's cross landing on a man who `sees` this.
func _odds(sim: FightSim, sees: Dictionary) -> OddsBreakdown:
	sim.fighters[1].sees = sees
	return sim._seen_coming(0, sim.odds_breakdown(0, "cross"))


func test_a_punch_he_sees_coming_is_less_likely_to_land_and_one_he_doesnt_is_more_likely() -> void:
	var sim: FightSim = _sim()
	var plain: float = sim.odds(0, "cross")
	var seen: OddsBreakdown = _odds(sim, { "id": "cross", "read": true, "notice": 0, "usual": 0.4, "usual_notice": 0 })
	var unseen: OddsBreakdown = _odds(sim, { "id": "cross", "read": false, "notice": 0, "usual": 0.4, "usual_notice": 0 })
	assert_lt(seen.chance, plain)
	assert_gt(unseen.chance, plain)
	assert_almost_eq(unseen.chance - seen.chance, FightSim.READ_EDGE, 0.001)
	assert_eq(seen.bonuses[-1].name, FightSim.SEEN_COMING, "and the odds say why")


func test_it_comes_out_even_against_a_man_who_reads_as_often_as_average() -> void:
	var sim: FightSim = _sim()
	var usual: float = 0.4
	var seen: float = _odds(sim, { "id": "cross", "read": true, "notice": 0, "usual": usual, "usual_notice": 0 }).chance
	var unseen: float = _odds(sim, { "id": "cross", "read": false, "notice": 0, "usual": usual, "usual_notice": 0 }).chance
	assert_almost_eq(usual * seen + (1.0 - usual) * unseen, sim.odds(0, "cross"), 0.001)


func test_seeing_it_too_late_is_not_seeing_it() -> void:
	var sim: FightSim = _sim()
	assert_gt(_odds(sim, { "id": "cross", "read": true, "notice": sim.now + 1, "usual": 0.4, "usual_notice": 0 }).chance, sim.odds(0, "cross"))


func test_a_punch_too_quick_for_an_average_man_costs_nothing_to_miss_and_pays_a_quick_man_to_see() -> void:
	var sim: FightSim = _sim()
	var late: int = sim.now + 1
	assert_eq(_odds(sim, { "id": "cross", "read": false, "notice": 0, "usual": 0.4, "usual_notice": late }).chance, sim.odds(0, "cross"))
	assert_almost_eq(_odds(sim, { "id": "cross", "read": true, "notice": 0, "usual": 0.4, "usual_notice": late }).chance, sim.odds(0, "cross") - FightSim.READ_EDGE, 0.001)


func test_what_he_saw_before_says_nothing_about_this_one() -> void:
	var sim: FightSim = _sim()
	assert_eq(_odds(sim, {}).chance, sim.odds(0, "cross"), "nothing seen at all")
	assert_eq(_odds(sim, { "id": "jab", "read": true, "notice": 0, "usual": 0.4, "usual_notice": 0 }).chance, sim.odds(0, "cross"), "that was a jab")


func test_what_arrives_in_a_fight_is_counted_and_the_odds_say_which() -> void:
	var sim: FightSim = _sim()
	sim.run_to_end()
	var landed: int = 0
	var told: int = 0
	for e in sim.events:
		if e.type != FightEvent.STRIKE_LANDED:
			continue
		landed += 1
		for b: Dictionary in e.data.odds.bonuses:
			told += 1 if b.name in [FightSim.SEEN_COMING, FightSim.UNSEEN] else 0
	assert_gt(landed, 20)
	assert_gt(told, landed / 2, "the rest were too quick for an average man to see")
	assert_gt(sim.came_at[0] + sim.came_at[1], landed, "counted for the fight sheet, misses and all")
	assert_between(float(sim.seen_coming[0]) / sim.came_at[0], 0.1, 0.7)


func test_a_clever_fighter_sees_more_coming() -> void:
	assert_gt(_seen_share(90), _seen_share(20) + 0.2)


## How much of what's thrown at a Kicker with this Fight IQ he sees coming, over three fights.
func _seen_share(fight_iq: int) -> float:
	var seen: int = 0
	var all: int = 0
	for fight_seed in [1, 2, 3]:
		var pair: Array[FighterState] = _roster.make_pair("boxer", "kicker")
		pair[1].stats["fight_iq"] = fight_iq
		var sim := FightSim.new(fight_seed, pair, _actions)
		sim.run_to_end()
		seen += sim.seen_coming[1]
		all += sim.came_at[1]
	return float(seen) / maxi(1, all)
