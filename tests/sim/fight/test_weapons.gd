extends GutTest
## Each striker's weapons and targets (docs/01 §51, D580–D583): the elbow block stops body kicks,
## teeps and body punches; the jab to the body is the boxing styles' way downstairs; a man goes after
## a hurt body or leg by how much his style hunts it; and a long kick is thrown less at a wrestler.

const SEED: int = 20261228
const SEEDS: int = 40

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


## Red throws `strike` at tick 0 and Blue's elbow block is up as it lands: the events.
func _meet(strike: String, fight_seed: int, up: int) -> Array[FightEvent]:
	var sim := FightSim.new(fight_seed, [FighterState.new("Red", { "kicking": 100, "boxing": 100, "speed": 80 }, [], 0.0),
		FighterState.new("Blue", { "striking_defense": 100 }, [], 0.0)], _actions, 1, 300)
	sim.fighters[0].pos = Vector2(-0.9, 0.0)
	sim.fighters[1].pos = Vector2(0.9, 0.0)
	assert_true(sim.submit(FightCommand.queue_action(0, 0, strike)))
	assert_true(sim.submit(FightCommand.queue_action(up, 1, "body_block")))
	for k in 30:
		sim.tick()
	return sim.events


func test_the_elbow_block_lets_only_part_of_a_body_kick_through() -> void:
	assert_true(_actions.get_action("body_block").get("basic", false), "every fighter can block")
	assert_does_not_have(_actions.get_action("body_block").defense.against_strikes, "head_kick")
	var blocked: int = 0
	var clean: int = 0
	var blocked_damage: int = 0
	var clean_damage: int = 0
	for n in SEEDS:
		var events: Array[FightEvent] = _meet("body_kick", SEED + n, 4)
		for e in events:
			if e.type != FightEvent.STRIKE_LANDED or e.actor != 0:
				continue
			if e.data.get("blocked", false):
				blocked += 1
				blocked_damage += int(e.data.damage)
			else:
				clean += 1
				clean_damage += int(e.data.damage)
	assert_gt(blocked, SEEDS / 4, "the block often works")
	assert_gt(clean, 0, "and sometimes doesn't")
	assert_lt(float(blocked_damage) / maxi(1, blocked), 0.6 * clean_damage / maxi(1, clean), "a blocked kick does less than half the damage")


func test_the_boxing_styles_jab_the_body_and_nobody_else_learned_to() -> void:
	assert_eq(String(_actions.get_action("body_jab").strike.target), "body")
	for id: String in ["boxer", "volume_striker", "counter_striker"]:
		assert_true(_roster.make(id).repertoire.has("body_jab"), id)
	for id: String in ["kicker", "muay_thai", "wrestler"]:
		assert_false(_roster.make(id).repertoire.has("body_jab"), id)


func test_the_styles_that_hunt_say_so_in_their_files() -> void:
	assert_gt(float(_roster.make("leg_kicker").hunts.get("legs", 1.0)), 2.0)
	assert_gt(float(_roster.make("muay_thai").hunts.get("body", 1.0)), 1.0)
	assert_eq(float(_roster.make("brawler").hunts.get("legs", 1.0)), 1.0, "everyone else at the normal amount")


func test_a_leg_hunter_walks_a_limp_down_at_kicking_range() -> void:
	var sim := FightSim.new(SEED, _roster.make_pair("leg_kicker", "boxer"), _actions)
	var ai := FighterAI.new()
	var view := FightView.new(sim, 0)
	assert_false(ai._hunts_the_leg(view), "a fresh leg is nothing to hunt")
	var him: FighterState = sim.fighters[1]
	him.leg_damage[him.lead_leg()] = 200
	assert_true(ai._hunts_the_leg(view), "a sore one is")
	var other := FightSim.new(SEED, _roster.make_pair("boxer", "leg_kicker"), _actions)
	other.fighters[1].leg_damage[other.fighters[1].lead_leg()] = 200
	assert_false(ai._hunts_the_leg(FightView.new(other, 0)), "the boxer doesn't stalk a limp")


func test_a_long_kick_is_thrown_less_at_a_wrestler() -> void:
	var wrestler: FighterState = _roster.make("wrestler")
	var boxer: FighterState = _roster.make("boxer")
	for id: String in ["body_kick", "head_kick"]:
		assert_lt(FighterAI.catch_wary(wrestler, _actions.get_action(id)), 0.8, id)
		assert_eq(FighterAI.catch_wary(boxer, _actions.get_action(id)), 1.0, "%s, against a boxer" % id)
	for id: String in ["leg_kick", "calf_kick", "teep", "jab"]:
		assert_eq(FighterAI.catch_wary(wrestler, _actions.get_action(id)), 1.0, id)
