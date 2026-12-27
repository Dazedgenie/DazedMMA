extends GutTest
## The camp planner (ui/camp_planner.gd, D133, docs/02 §3.6): plan each week from a focus
## week or by hand, see the forecast, run the camp and take the fighter into the fight.

var _planner: CampPlanner


func before_each() -> void:
	_planner = CampPlanner.new(FighterLibrary.load_dir().profile("wrestler"), 1)
	add_child_autofree(_planner)


func test_it_opens_on_week_one_of_a_six_week_camp_with_the_balanced_week() -> void:
	assert_eq(_planner.weeks, CampPlanner.WEEKS_DEFAULT)
	assert_eq(_planner.week_plan().id, "balanced")
	assert_eq(_planner.week_plan().days, TrainingLibrary.shared().plan("balanced").days)
	assert_string_contains(_planner.forecast_text(), "Chance of an injury this week")
	assert_string_contains(_planner.stats_text(), "Takedowns")
	assert_true(_planner._fight.disabled, "the fight comes after the camp")


func test_a_focus_week_fills_the_slots_and_its_instruction() -> void:
	_planner.pick_preset("wrestler")
	var plan: Dictionary = _planner.week_plan()
	assert_eq(plan.days, TrainingLibrary.shared().plan("wrestler").days)
	assert_eq(plan.instruction, "wrestle_heavy")
	assert_string_contains(_planner.forecast_text(), "Base")


func test_changing_a_slot_by_hand_makes_a_custom_week_and_a_new_forecast() -> void:
	var before: String = _planner.forecast_text()
	_planner.set_slot(11, "hard_sparring")
	var plan: Dictionary = _planner.week_plan()
	assert_eq(plan.id, CampPlanner.CUSTOM)
	assert_eq(plan.days[5][1], "hard_sparring", "Saturday evening")
	assert_eq(plan.days[0], ["boxing_drill", "wrestling_drill"], "the rest of the week stays")
	assert_ne(_planner.forecast_text(), before)


func test_running_a_week_logs_it_and_locks_the_camps_length_and_the_fighters_age() -> void:
	_planner.run_week()
	assert_eq(_planner.reports.size(), 1)
	assert_string_contains(_planner.log_text(), "Week 1, Balanced")
	assert_string_contains(_planner._week_label.text, "Week 2 of 6")
	assert_true(_planner._weeks_picker.disabled)
	assert_false(_planner._age.editable)


func test_running_the_rest_finishes_the_camp_and_the_fight_gets_the_trained_fighter() -> void:
	_planner.pick_preset("wrestler")
	_planner.run_rest()
	assert_true(_planner.done())
	assert_eq(_planner.reports.size(), 6)
	assert_false(_planner._fight.disabled)
	assert_string_contains(_planner.forecast_text(), "Fight night")
	watch_signals(_planner)
	_planner._fight.pressed.emit()
	assert_signal_emitted(_planner, "fight_pressed")
	var trained: Dictionary = get_signal_parameters(_planner, "fight_pressed")[0]
	assert_eq(trained.id, "wrestler_camp")
	assert_gt(float(trained.stats.takedowns), float(FighterLibrary.load_dir().profile("wrestler").stats.takedowns))
	assert_eq(_planner.summary().weeks.size(), 6)


func test_a_younger_fighter_learns_more_from_the_same_week() -> void:
	_planner._age.value = 30.0
	var old: float = _gain(_planner.camp.forecast(_planner.week_plan()))
	_planner._age.value = 19.0
	assert_eq(_planner.camp.age, 19)
	assert_gt(_gain(_planner.camp.forecast(_planner.week_plan())), old)


func test_starting_again_goes_back_to_week_one_with_the_fighter_as_they_came() -> void:
	_planner.run_week()
	_planner.reset()
	assert_eq(_planner.reports.size(), 0)
	assert_eq(_planner.camp.stat("takedowns"), float(FighterLibrary.load_dir().profile("wrestler").stats.takedowns))
	assert_false(_planner._weeks_picker.disabled)


func _gain(forecast: Dictionary) -> float:
	var total: float = 0.0
	for id: String in forecast.gains:
		total += float(forecast.gains[id])
	return total


func test_fight_night_says_how_the_camp_sends_the_fighter_in() -> void:
	_planner.run_rest()
	_planner.camp.fatigue = 60.0
	_planner.camp.injured_days = 3
	_planner.camp.injury_area = "legs"
	_planner._refresh()
	var text: String = _planner.forecast_text()
	assert_string_contains(text, "75% of the gas tank")
	assert_string_contains(text, "Leg injury, 3 more days to heal")
	assert_string_contains(text, "clears him to fight hurt")
	assert_true(_planner.can_fight())
	var condition: Dictionary = _planner.trained_profile().condition
	assert_almost_eq(float(condition.tank), 0.75, 0.0001)
	assert_eq(_planner.summary().doctor, TrainingCamp.CLEARED_HURT)


func test_the_doctor_calls_off_the_fight_when_the_injury_is_bad() -> void:
	_planner.run_rest()
	_planner.camp.injured_days = 9
	_planner.camp.injury_area = "head"
	_planner._refresh()
	assert_false(_planner.can_fight())
	assert_true(_planner._fight.disabled)
	assert_string_contains(_planner.forecast_text(), "won't clear him")


func test_pulling_out_calls_off_the_fight_and_wastes_the_camp() -> void:
	assert_true(_planner._pull_out.disabled, "only on fight night")
	_planner.run_rest()
	_planner.pull_out()
	assert_true(_planner.pulled_out)
	assert_true(_planner._fight.disabled)
	assert_string_contains(_planner.forecast_text(), "camp is wasted")
	_planner.reset()
	assert_false(_planner.pulled_out, "a new camp")


func test_the_last_week_is_fight_week_with_the_fight_on_saturday_evening() -> void:
	for n in CampPlanner.WEEKS_DEFAULT - 1:
		_planner.run_week()
	assert_true(_planner.fight_week())
	assert_true(_planner._slots[-1].disabled, "Saturday evening is the fight")
	assert_string_contains(_planner.forecast_text(), "Fight week")
	_planner.run_week()
	assert_true(_planner.reports[-1].fight_week)


func test_the_title_shows_the_scouts_range_for_the_fighters_potential() -> void:
	assert_string_contains(_planner._subtitle.text, _planner.scouted_potential() + " (scouted)")
	assert_eq(_planner.scouted_potential().split("–").size(), 2, "a range, e.g. 78–92")


func test_only_boxing_drills_can_be_played_and_only_three_a_week() -> void:
	_planner.pick_preset("striker")  # Boxing drills on Monday and Friday mornings.
	assert_false(_planner._play[0].disabled, "Monday morning's mitt work can be played")
	assert_true(_planner._play[1].disabled, "roadwork has no minigame yet")
	_planner.set_slot(2, "boxing_drill")
	_planner.set_slot(4, "boxing_drill")
	for i in [0, 2, 4]:
		_planner.set_play(i, true)
	assert_eq(_planner.played_slots(), [0, 2, 4] as Array[int])
	assert_true(_planner._play[8].disabled, "three a week is the most")
	_planner.set_slot(2, "rest")
	assert_eq(_planner.played_slots(), [0, 4] as Array[int], "changing the session unticks it")


func test_running_a_week_plays_the_ticked_mitt_work_first_and_its_score_counts() -> void:
	_planner.pick_preset("striker")
	var auto: Dictionary = _planner.camp.forecast(_planner.week_plan())
	_planner.set_play(0, true)
	_planner.run_week()
	assert_not_null(_planner.minigame, "the minigame opens")
	assert_true(_planner.reports.is_empty(), "the week waits for it")
	var drill: MittWork = _planner.minigame.drill
	_planner.minigame.start()
	for note in drill.notes:
		_planner.minigame.tick(float(note.t))
		_planner.minigame.hit(String(note.key))
	_planner.minigame.tick(drill.length())
	_planner.minigame.finish()
	assert_null(_planner.minigame)
	assert_eq(_planner.reports.size(), 1)
	assert_almost_eq(float(_planner.reports[0].played[0]), TrainingCamp.PLAYED_MAX, 0.0001)
	assert_gt(_planner.reports[0].gains.boxing, auto.gains.boxing, "a great round trains more than auto")
	assert_string_contains(_planner.log_text(), "played Boxing drills × 1.50")


func test_skipping_the_minigame_lets_the_session_auto_resolve() -> void:
	_planner.pick_preset("striker")
	_planner.set_play(8, true)
	_planner.run_week()
	_planner.minigame.skip()
	assert_eq(_planner.reports.size(), 1)
	assert_true(_planner.reports[0].played.is_empty())


func test_a_ticked_film_study_plays_his_tape_first_and_its_score_counts() -> void:
	# Camp seed 2: the sample man is a Boxer whose tape has his habit in it. Seed 1's (a GnP wrestler since the 16th
	# style, D495) is one of the odd tapes where he never shows it, so there's nothing to mark.
	_planner = CampPlanner.new(FighterLibrary.load_dir().profile("wrestler"), 2)
	add_child_autofree(_planner)
	_planner.set_slot(0, "film_study")
	_planner.set_play(0, true)
	assert_eq(_planner.played_slots(), [0] as Array[int], "film study can be played (D410)")
	_planner.run_week()
	assert_not_null(_planner.film, "the tape opens")
	assert_null(_planner.minigame)
	assert_true(_planner.reports.is_empty(), "the week waits for it")
	var screen: FilmStudyScreen = _planner.film
	assert_false(screen.study.finds, "a quick camp films a man of a style, for Fight IQ only")
	screen.start()
	for f: int in screen.study.fires:
		screen.sim.now = f  # The marks land on his habit (the tape itself is tested in test_film_study).
		screen.mark()
	screen.end_tape()
	for i in screen.study.choices.size():
		if Scouting.key(screen.study.choices[i]) == Scouting.key(screen.study.habit):
			screen.name_it(i)
	assert_eq(screen.stage, "over")
	screen.finish()
	assert_null(_planner.film)
	assert_eq(_planner.reports.size(), 1)
	assert_almost_eq(float(_planner.reports[0].played[0]), TrainingCamp.PLAYED_MAX, 0.0001)
	assert_true((_planner.reports[0].film as Dictionary).is_empty(), "nothing of a sample man's to find")


func test_a_ticked_sprawl_drill_plays_the_sprawl_reflex_first_and_its_score_counts() -> void:
	_planner.set_slot(0, "sprawl_drill")
	_planner.set_play(0, true)
	assert_eq(_planner.played_slots(), [0] as Array[int], "sprawl drills can be played (D411)")
	_planner.run_week()
	assert_not_null(_planner.sprawl, "the drill opens")
	assert_true(_planner.reports.is_empty(), "the week waits for it")
	var screen: SprawlReflexScreen = _planner.sprawl
	assert_almost_eq(screen.drill.level, _planner.camp.stat("takedown_defense"), 0.001, "at his Takedown defence")
	screen.start()
	while not screen.drill.is_over():
		var p: FighterState = screen.drill.sim.fighters[1]
		if p.action_id == "double_leg" and p.phase == "windup":
			screen.sprawl()  # As he changes levels (the drill itself is tested in test_sprawl_reflex).
		screen.drill.tick()
	screen.run(0.0)
	assert_eq(screen.stage, "over")
	screen.finish()
	assert_null(_planner.sprawl)
	assert_eq(_planner.reports.size(), 1)
	assert_almost_eq(float(_planner.reports[0].played[0]), TrainingCamp.PLAYED_MAX, 0.0001)


func test_a_ticked_heavy_bag_plays_its_round_first_and_its_score_counts() -> void:
	_planner.set_slot(0, "heavy_bag")
	_planner.set_play(0, true)
	assert_eq(_planner.played_slots(), [0] as Array[int], "the heavy bag can be played (D412)")
	_planner.run_week()
	assert_not_null(_planner.bag, "the round opens")
	assert_true(_planner.reports.is_empty(), "the week waits for it")
	var screen: HeavyBagScreen = _planner.bag
	assert_almost_eq(screen.drill.power, _planner.camp.stat("power"), 0.001, "at his Power")
	screen.start()
	screen.load_shot()
	screen.tick(screen.drill.load_seconds)
	screen.let_go()
	while not screen.drill.is_over(screen.drill.back_at()):  # Every shot at the top, meeting the bag (tested in test_heavy_bag).
		screen.tick(screen.drill.back_at() - screen.drill.load_seconds)
		screen.load_shot()
		screen.tick(screen.drill.back_at())
		screen.let_go()
	screen.tick(HeavyBag.ROUND_SECONDS)
	assert_true(screen.over)
	screen.finish()
	assert_null(_planner.bag)
	assert_eq(_planner.reports.size(), 1)
	assert_almost_eq(float(_planner.reports[0].played[0]), TrainingCamp.PLAYED_MAX, 0.0001)


func test_ticked_thai_pads_play_their_round_first_and_the_score_counts() -> void:
	_planner.set_slot(0, "thai_pads")
	_planner.set_play(0, true)
	assert_eq(_planner.played_slots(), [0] as Array[int], "Thai pads can be played (D413)")
	_planner.run_week()
	assert_not_null(_planner.pads, "the round opens")
	assert_true(_planner.reports.is_empty(), "the week waits for it")
	var screen: ThaiPadsScreen = _planner.pads
	assert_almost_eq(screen.drill.kicking, _planner.camp.stat("kicking"), 0.001, "at his Kicking")
	screen.start()
	for pad: Dictionary in screen.drill.pads.duplicate():  # Every pad struck the moment it goes up (tested in test_thai_pads).
		screen.tick(float(pad.t))
		screen.strike(String(pad.key))
	screen.tick(screen.drill.length())
	assert_true(screen.over)
	screen.finish()
	assert_null(_planner.pads)
	assert_eq(_planner.reports.size(), 1)
	assert_almost_eq(float(_planner.reports[0].played[0]), TrainingCamp.PLAYED_MAX, 0.0001)

func test_each_tile_shows_its_session_and_the_fatigue_after_it() -> void:
	_planner.pick_preset("speed")
	var forecast: Dictionary = _planner.camp.forecast(_planner.week_plan())
	assert_eq(_planner.tile_text(0), "Sprints & plyometrics · fatigue %d" % roundi(forecast.slots[0].fatigue))
	assert_string_contains(_planner.tile_text(5), "Film study")
	assert_eq(_planner._slots[0].kind, "conditioning", "coloured by its kind")


func test_picking_a_session_from_a_tiles_list_changes_that_slot() -> void:
	_planner.open_session_menu(3)
	_planner.choose_session("rolling")
	assert_eq(_planner.week_plan().days[1][1], "rolling", "Tuesday evening")
	assert_eq(_planner.week_plan().id, CampPlanner.CUSTOM)
	assert_string_contains(_planner.tile_text(3), "Rolling")


func test_the_countdown_runs_down_to_the_fight_on_the_last_saturday() -> void:
	assert_eq(_planner.days_to_fight(), 5 * 7 + 5, "from week 1's Monday to week 6's Saturday")
	_planner.run_week()
	assert_eq(_planner.days_to_fight(), 4 * 7 + 5)
	assert_eq(_planner._countdown.run, 1)
	assert_string_contains(_planner._days.text, "33 days")
	_planner.run_rest()
	assert_eq(_planner.days_to_fight(), 0)
	assert_eq(_planner._days.text, "Fight night")


func test_the_condition_card_shows_fatigue_the_weeks_peak_and_injury_chance() -> void:
	_planner.pick_preset("all_out")
	var forecast: Dictionary = _planner.camp.forecast(_planner.week_plan())
	var text: String = _planner.condition_text()
	assert_string_contains(text, "no injuries")
	assert_string_contains(text, "Peak this week %d" % roundi(forecast.fatigue_peak))
	assert_string_contains(text, "Injury chance %d%%" % roundi(100.0 * float(forecast.injury_odds)))


func test_the_opponents_name_goes_under_the_countdown() -> void:
	_planner.opponent_name = "Kicker"
	assert_string_contains(_planner._days_note.text, "vs Kicker")


func test_a_hurt_fighters_tiles_say_the_sessions_he_will_miss() -> void:
	_planner.camp.injured_days = 5
	_planner.camp.injury_area = "legs"
	_planner.pick_preset("speed")
	assert_string_contains(_planner.tile_text(0), "out hurt", "sprints are off while he's hurt")
	assert_false(_planner.tile_text(5).contains("out hurt"), "film study is light, so it goes ahead")
	assert_string_contains(_planner.condition_text(), "Leg injury: 5 more days")
	assert_gt(float(_planner._figure.hurt.legs), 0.0, "the figure shows where")


func test_he_goes_into_the_fight_looking_like_himself() -> void:
	# D537: the look picked for him was dropped on the way into the cage, and everyone's id changes there.
	var picked := { "skin": 5, "hair": "black", "hair_style": "buzzed", "beard": "none" }
	var him: Dictionary = FighterLibrary.load_dir().profile("wrestler")
	assert_eq(_planner.trained_profile().look, FighterLook.for_profile(him), "a man without one keeps the look he's drawn with")
	him.look = picked
	var planner := CampPlanner.new(him, 1)
	add_child_autofree(planner)
	assert_eq(FighterLook.for_profile(planner.trained_profile()), picked)
