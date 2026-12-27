extends GutTest
## The story scenes of his amateur years (docs/03 §11.8, D546) and how far apart his amateur fights are (D545).

const SEED: int = 4321

var _roster: FighterLibrary
var _library: Story


func before_all() -> void:
	_roster = FighterLibrary.load_dir()
	_library = Story.shared()


func _career(people: Array = []) -> Career:
	var c: Career = Career.start({ "coach": "Sam Reed", "name": "Danny Hill", "hometown": "Leeds", "country": "England",
		"country_id": "england", "background": "boxing_gym_kid", "stance": "orthodox",
		"gym": Gym.offers("Leeds", "england", "boxing_gym_kid", SEED)[0] }, SEED, _roster)
	c.childhood = { "people": people }
	return c


func _fought(c: Career, times: int = 1, result: String = "win", method: String = "Decision") -> Career:
	for i in times:
		c.add_fight({ "opponent": "someone", "result": result, "method": method, "round": 1 })
	return c


## A library holding only this scene.
func _only(id: String) -> Story:
	var one := Story.new()
	one.add(_library.scene(id))
	return one


func test_nothing_comes_up_before_his_first_fight_or_once_he_is_a_pro() -> void:
	var c: Career = _career()
	assert_eq(_library.come_up(c), "", "no fight yet")
	_fought(c)
	c.pro = true
	assert_eq(_library.come_up(c), "", "a pro")
	c.pro = false
	assert_ne(_library.come_up(c), "", "an amateur with a fight behind him")


func test_nothing_comes_up_with_a_fight_booked_or_on_offer_or_a_scene_waiting() -> void:
	var c: Career = _fought(_career())
	c.offers = [{ "id": "x", "expires": 999999 }]
	assert_eq(_library.come_up(c), "")
	c.offers = []
	c.booked = { "opponent": "someone" }
	assert_eq(_library.come_up(c), "")
	c.booked = {}
	assert_ne(_library.come_up(c), "")
	assert_eq(_library.come_up(c), "", "one's waiting")


func test_a_scene_waits_until_answered_and_the_next_is_weeks_away() -> void:
	var c: Career = _fought(_career())
	var id: String = _library.come_up(c)
	c.run_week()
	assert_eq(String(_library.pending(c).id), id, "still waiting")
	assert_eq(_library.answer(c, 3), {}, "there's no fourth choice")
	assert_eq(String(_library.answer(c, 1).id), String(_library.scene(id).choices[1].id))
	assert_eq(_library.pending(c), {})
	assert_true(Story.told(c, id))
	assert_between(int(c.story.next) - c.week, Story.GAP_MIN, Story.GAP_MAX)
	assert_eq(_library.come_up(c), "", "too soon")
	c.week = int(c.story.next)
	c.offers = []  # The week run above may have brought some.
	var other: String = _library.come_up(c)
	assert_ne(other, "")
	assert_ne(other, id, "each scene once a career")


func test_a_choice_changes_his_stats_his_personality_and_the_gym() -> void:
	var c: Career = _career()
	c.gym_money = 500
	var boxing: float = c.trainee.stat("boxing")
	var discipline: int = int(c.fighter.personality.get("discipline", 0))
	var members: int = int(c.gym.members)
	Story.apply(c, { "stats": { "boxing": 2 }, "personality": { "discipline": -8 }, "gym_money": -100, "members": -2, "fatigue": 12, "money": -99999 })
	assert_almost_eq(c.trainee.stat("boxing"), boxing + 2.0, 0.001)
	assert_eq(int(c.fighter.personality.discipline), discipline - 8)
	assert_eq(int(c.profile().personality.discipline), discipline - 8, "in a fight and in training too")
	assert_eq(c.gym_money, 400)
	assert_eq(int(c.gym.members), members - 2)
	assert_almost_eq(c.trainee.fatigue, 12.0, 0.001)
	assert_eq(c.money, 0, "never below nothing")


func test_scenes_about_a_person_need_him_in_his_childhood() -> void:
	var one: Story = _only("dad_ringside")
	assert_eq(one.come_up(_fought(_career())), "", "he has nobody")
	var c: Career = _fought(_career([{ "role": "Dad", "name": "Gary Hill", "about": "Wrestled.", "age": 8 }]))
	assert_eq(one.come_up(c), "dad_ringside")
	assert_string_starts_with(Story.fill(c, String(one.pending(c).text), one.pending(c)), "His dad, Gary, is at every session")


func test_scenes_after_a_loss_and_a_stoppage_need_one() -> void:
	assert_eq(_only("first_loss").come_up(_fought(_career())), "")
	assert_eq(_only("first_loss").come_up(_fought(_career(), 1, "loss")), "first_loss")
	assert_eq(_only("stopped").come_up(_fought(_career(), 1, "loss")), "", "he lost on the cards")
	assert_eq(_only("stopped").come_up(_fought(_career(), 1, "loss", "TKO")), "stopped")


func test_a_choice_can_bring_a_later_scene() -> void:
	var c: Career = _fought(_career(), 2)
	var one: Story = _only("girl_again")
	c.story.told = [{ "scene": "the_girl", "choice": "fridays", "week": c.week }]
	assert_eq(one.come_up(c), "", "he had his Fridays")
	c.story.told = [{ "scene": "the_girl", "choice": "choose", "week": c.week }]
	assert_eq(one.come_up(c), "girl_again")


func test_eighteen_comes_as_soon_as_he_is_eighteen() -> void:
	var c: Career = _fought(_career(), 3)
	c.trainee.age_years = 18.0
	c.trainee.age = 18
	assert_eq(_library.come_up(c), "eighteen")


func test_a_story_survives_a_save() -> void:
	var c: Career = _fought(_career())
	_library.come_up(c)
	_library.answer(c, 0)
	c.week = int(c.story.next)
	var id: String = _library.come_up(c)
	var back: Career = Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(back.story, c.story)
	assert_eq(String(_library.pending(back).id), id)
	assert_eq(int(back.fighter.personality.discipline), int(c.fighter.personality.discipline))
	var old: Dictionary = c.to_dict()
	old.erase("story")
	assert_eq(_library.pending(Career.from_dict(old)), {}, "a career saved before D546")


func test_every_word_in_every_scene_is_filled_in() -> void:
	var c: Career = _fought(_career())
	for id: String in _library.ids():
		var s: Dictionary = _library.scene(id)
		var roles: Array = s.when.get("person", [""])
		c.childhood = { "people": [{ "role": String(roles[0]), "name": "Gary Hill" }] }
		for words: String in [s.title, s.text] + s.choices.map(func(ch: Dictionary) -> String: return "%s %s %s" % [ch.text, ch.outcome, ch.told]):
			assert_false("{" in Story.fill(c, words, s), "%s: %s" % [id, words])


func test_a_teenager_waits_months_between_fights_after_his_lessons_and_a_man_weeks() -> void:
	var c: Career = _career()
	assert_eq(Matchmaker.gap_after(_fought(c)), Matchmaker.LESSON_GAP)
	assert_eq(Matchmaker.gap_after(_fought(c, 2)), Matchmaker.TEEN_GAP)
	c.trainee.age = Matchmaker.PRO_AGE
	assert_eq(Matchmaker.gap_after(c), [Matchmaker.GAP_MIN, Matchmaker.GAP_MAX] as Array[int])
