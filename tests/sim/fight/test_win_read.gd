extends GutTest
## WinRead: your assistant's rough read of who's winning, the win chance bar's number (docs/06 §6.20, D551).

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


func _sim() -> FightSim:
	return FightSim.new(5, _roster.make_pair("wrestler", "kicker"), _actions)


func test_the_read_is_even_at_the_first_bell_whatever_the_men() -> void:
	var sim: FightSim = _sim()
	assert_almost_eq(WinRead.chance(sim, 0), 0.5, 0.0001, "it never gives away what scouting hasn't found")
	assert_almost_eq(WinRead.elapsed(sim), 0.0, 0.0001)


func test_the_two_mens_chances_add_up_to_one() -> void:
	var sim: FightSim = _sim()
	sim.fighters[1].damage.head = 300
	sim.fighters[0].stamina *= 0.5
	assert_almost_eq(WinRead.chance(sim, 0) + WinRead.chance(sim, 1), 1.0, 0.0001)


func test_a_man_badly_hurt_in_the_head_is_well_behind() -> void:
	var sim: FightSim = _sim()
	sim.fighters[1].damage.head = 700  # The Kicker: most of his head gone.
	assert_gt(WinRead.chance(sim, 0), 0.8)
	sim.fighters[1].rocked_ticks = 10
	assert_gt(WinRead.chance(sim, 0), 0.85, "rocked on top of it")


func test_a_lead_on_the_cards_counts_for_more_as_the_fight_runs_out() -> void:
	var sim: FightSim = _sim()
	for totals: Array in sim.judge_totals:
		totals[0] = 10
		totals[1] = 9
	var early: float = WinRead.chance(sim, 0)
	assert_gt(early, 0.6, "a round up")
	sim.clock.current_round = sim.clock.rounds
	sim.clock.tick_in_round = sim.clock.ticks_per_round() - 10
	assert_gt(WinRead.elapsed(sim), 0.95)
	assert_gt(WinRead.chance(sim, 0), early, "the same lead with seconds left")


func test_the_read_never_says_certain() -> void:
	var sim: FightSim = _sim()
	sim.fighters[1].damage.head = 100000
	sim.fighters[1].down_ticks = 10
	assert_almost_eq(WinRead.chance(sim, 0), 1.0 - WinRead.FLOOR, 0.0001)
