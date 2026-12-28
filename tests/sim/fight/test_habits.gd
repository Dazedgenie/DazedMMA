extends GutTest
## Each style has a habit of its own (D576, docs/01 §50.6), including ones that go off while clinched or
## on the ground. Film study finds them like any other habit.

const SEED: int = 20261229
const FIGHTS: int = 8

var _actions: ActionLibrary
var _roster: FighterLibrary


func before_all() -> void:
	_actions = ActionLibrary.load_dir()
	_roster = FighterLibrary.load_dir()


## How many times red started `action` because of the habit whose trigger is `trigger_name`, over FIGHTS fights.
func _times(red: String, blue: String, trigger_name: String, action: String) -> int:
	var times: int = 0
	for n in FIGHTS:
		var sim := FightSim.new(SEED + n, _roster.make_pair(red, blue), _actions, 3, 300)
		sim.run_to_end()
		for e in sim.events:
			if e.actor == 0 and e.type == FightEvent.ACTION_PHASE and e.data.phase == "telegraph" \
					and e.data.action_id == action and String(e.data.get("why", "")) == "tell: %s" % trigger_name:
				times += 1
	return times


func test_every_style_has_an_instinct_no_other_style_has() -> void:
	var styles := StyleLibrary.load_dir()
	var seen: Dictionary = {}
	for id: String in styles.ids():
		var instincts: Array = (_roster.profile(styles.get_style(id).fighter).tells as Array).filter(
			func(t: Dictionary) -> bool: return t.get("instinct", false))
		assert_eq(instincts.size(), 1, "%s has one instinct" % id)
		for t: Dictionary in instincts:
			assert_false(seen.has(Scouting.key(t)), "%s's is only his" % id)
			seen[Scouting.key(t)] = id


func test_the_judoka_throws_a_man_who_drives_him_to_the_fence() -> void:
	assert_gt(_times("judoka", "pressure_wrestler", "driven at", "hip_throw"), 0)


func test_the_ground_and_pounder_passes_as_you_try_to_get_up() -> void:
	assert_gt(_times("gnp_wrestler", "boxer", "escape coming", "guard_pass"), 0)


func test_the_jiu_jitsu_fighter_goes_for_the_triangle_under_punches() -> void:
	assert_gt(_times("bjj", "gnp_wrestler", "punched from on top", "triangle"), 0)


func test_the_sambo_fighter_takes_the_ankle_as_you_stand_over_him() -> void:
	assert_gt(_times("sambo", "brawler", "stood over", "ankle_lock") + _times("sambo", "karate", "stood over", "ankle_lock"), 0)


func test_the_muay_thai_fighter_knees_off_the_collar_tie() -> void:
	assert_gt(_times("muay_thai", "wrestler", "collar tie on", "knee"), 0)


func test_scouting_words_a_grappling_habit() -> void:
	assert_eq(Scouting.tell_text({ "trigger": "opp_drive_starts", "action": "hip_throw", "chance": 0.6, "within_ms": 1000 }),
		"When you drive him to the fence, he goes for a hip throw (6 times in 10, within 1.0 s)")
	assert_eq(Scouting.tell_text({ "trigger": "own_shot_stopped", "action": "double_leg", "chance": 0.5, "within_ms": 2000 }),
		"When his shot is stuffed, he shoots a double-leg takedown (5 times in 10, within 2.0 s)")
	for id: String in ["wrestler", "judoka", "sambo", "bjj", "gnp_wrestler"]:
		for t: Dictionary in _roster.profile(id).tells:
			assert_true(Scouting.TRIGGER_TEXT.has(t.trigger), "%s is worded" % t.trigger)


func test_film_study_films_a_grappling_habit_against_a_grappler() -> void:
	var him: Dictionary = _roster.profile("sprawl_brawl")
	var instinct: Dictionary = (him.tells as Array).filter(func(t: Dictionary) -> bool: return t.get("instinct", false))[0]
	var study := FilmStudy.new(him, instinct, true, 50.0, SEED, _roster, _actions)
	assert_true(FilmStudy.GRAPPLER_STAND_INS.has(study.stand_in), "a boxer would never shoot on him")
	assert_gt(study.fires.size(), 0, "something to spot on the tape")
