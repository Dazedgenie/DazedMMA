extends GutTest
## Strikes set up takedowns and tie-ups (D573–D575, docs/01 §50.2–50.4): a grappler throws a punch or a
## feint in front of most shots, catches a man mid-strike with a tie-up, and punches on the way out of
## the clinch.

const SEED: int = 20261228
const FIGHTS: int = 8

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


func _starts(sim: FightSim, actor: int) -> Array[FightEvent]:
	var out: Array[FightEvent] = []
	for e in sim.events:
		if e.type == FightEvent.ACTION_PHASE and e.data.phase == "telegraph" and e.actor == actor:
			out.append(e)
	return out


func _fights(red: String, blue: String, rounds: int = 3) -> Array[FightSim]:
	var out: Array[FightSim] = []
	for n in FIGHTS:
		var sim := FightSim.new(SEED + n, _roster.make_pair(red, blue), _actions, rounds, 300)
		sim.run_to_end()
		out.append(sim)
	return out


func test_about_one_in_four_shots_goes_straight_in_for_an_average_man() -> void:
	var average := FighterState.new("Average", { "fight_iq": 50 })
	var sharp := FighterState.new("Sharp", { "fight_iq": 80 })
	assert_almost_eq(FighterAI.set_up_chance(average), 0.75, 0.001, "Kyle: about 1 in 4 straight in (D573)")
	assert_gt(FighterAI.set_up_chance(sharp), FighterAI.set_up_chance(average), "smart ones set up more")
	assert_lte(FighterAI.set_up_chance(FighterState.new("Genius", { "fight_iq": 100 })), FighterAI.SETUP_MAX)


func test_most_of_the_wrestlers_lead_shots_have_a_punch_or_a_feint_in_front() -> void:
	var shots: int = 0
	var blind: int = 0
	var punched: int = 0
	for sim in _fights("wrestler", "kicker"):
		for e in _starts(sim, 0):
			var why: String = String(e.data.get("why", ""))
			if why.begins_with("sets up the"):
				punched += 1
			if e.data.action_id == "double_leg" and sim.actions.get_action("double_leg").positions.has("standing") \
					and (why == "leads" or why == "swarms" or why.begins_with("tell:") or why == "combination" or why.contains("behind") or why.contains("off the feint")):
				shots += 1
				if e.data.get("blind", false):
					blind += 1
	assert_gt(punched, FIGHTS, "he sets shots up with his hands (%d)" % punched)
	assert_gt(shots, FIGHTS, "and shoots")
	assert_lt(float(blind) / shots, 0.45, "most of them aren't blind (%d of %d)" % [blind, shots])


func test_a_drilled_entry_runs_from_its_punch_into_the_shot() -> void:
	var entered: int = 0
	for sim in _fights("pressure_wrestler", "boxer"):
		var last: Dictionary = {}
		for e in _starts(sim, 0):
			var combo: String = String(e.data.get("combo", ""))
			if combo != "" and e.data.action_id == "double_leg":
				assert_eq(String(last.get("combo", "")), combo, "straight off the punch that started it")
				entered += 1
			last = e.data
		assert_lte(sim.fighters[0].combo_landed, sim.fighters[0].combo_strikes, "a shot isn't counted as a follow-up strike")
	assert_gt(entered, 0, "punch, then the double leg")


func test_a_tie_up_steps_into_a_strike_from_mid_range() -> void:
	var sim := FightSim.new(SEED, _roster.make_pair("judoka", "kicker"), _actions)
	sim.fighters[0].pos = Vector2(-0.8, 0.0)
	sim.fighters[1].pos = Vector2(0.8, 0.0)
	assert_eq(sim.band(), Octagon.BAND_MID)
	var entry: Dictionary = _actions.get_action("clinch_entry")
	assert_false(sim.steps_into_strike(0, entry), "he isn't throwing anything")
	sim.submit(FightCommand.new(sim.now, 1, FightCommand.QUEUE_ACTION, { "action_id": "body_kick" }))
	sim.tick()
	assert_eq(sim.fighters[1].phase, "telegraph")
	assert_false(sim.steps_into_strike(0, entry), "not while it's only being shown")
	while sim.fighters[1].phase == "telegraph":
		sim.tick()
	sim.fighters[0].pos = Vector2(-0.8, 0.0)  # He's been walking in; stand him back at mid range.
	sim.fighters[1].pos = Vector2(0.8, 0.0)
	assert_eq(sim.band(), Octagon.BAND_MID)
	assert_true(sim.steps_into_strike(0, entry), "once it's coming he can step in")
	assert_false(sim.steps_into_strike(0, _actions.get_action("clinch_break")), "only a move that steps into strikes")


func test_grapplers_tie_up_a_striker_caught_mid_strike() -> void:
	var counters: int = 0
	for sim in _fights("judoka", "kicker"):
		for e in _starts(sim, 0):
			if e.data.action_id == "clinch_entry" and String(e.data.get("why", "")).begins_with("counters"):
				counters += 1
	assert_gt(counters, 0, "the Judoka catches him (Kyle, D574)")


func test_a_punch_on_the_way_out_of_the_clinch() -> void:
	var punches: int = 0
	for sim in _fights("muay_thai", "boxer"):
		for i in 2:
			for e in _starts(sim, i):
				if String(e.data.get("why", "")) == "on the break":
					assert_eq(String(sim.actions.get_action(e.data.action_id).category), "strike")
					punches += 1
	assert_gt(punches, 0, "a punch as they come apart (D575)")
