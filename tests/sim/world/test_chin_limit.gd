extends GutTest
## His Chin grows to a limit and then only wears (docs/02 §3.12, D530).


func _kid(overrides: Dictionary = {}) -> Dictionary:
	var f := { "id": "kid", "name": "Kid", "age": 16, "stats": { "chin": 30.0, "durability": 50.0 }, "gifts": [], "flaws": [] }
	f.merge(overrides, true)
	return f


func test_his_chin_climbs_to_its_limit_by_twenty_two_and_no_further() -> void:
	var camp := TrainingCamp.new(_kid({ "chin_max": 72.0 }), 1)
	while camp.age < 19:
		camp.run_week("time_off")
	assert_between(camp.stat("chin"), 48.0, 54.0, "about half way at 19")
	while camp.age < 24:
		camp.run_week("time_off")
	assert_almost_eq(camp.stat("chin"), 72.0, 0.2)


func test_chin_lost_is_lost_for_good_even_while_he_is_growing() -> void:
	var camp := TrainingCamp.new(_kid({ "chin_max": 72.0 }), 1)
	camp.lose_chin(5.0)
	assert_almost_eq(camp.stat("chin"), 25.0, 0.001)
	while camp.age < 23:
		camp.run_week("time_off")
	assert_almost_eq(camp.stat("chin"), 67.0, 0.2, "the limit came down with it")


func test_granite_chin_raises_the_limit_and_glass_jaw_lowers_it() -> void:
	for limit_seed in 30:
		var plain: float = ChinLimit.roll(_kid(), limit_seed)
		assert_between(plain, 60.0, 82.0)
		assert_almost_eq(ChinLimit.roll(_kid({ "gifts": ["granite_chin"] }), limit_seed), plain + 10.0, 0.001)
		assert_almost_eq(ChinLimit.roll(_kid({ "flaws": ["glass_jaw"] }), limit_seed), plain - 12.0, 0.001)


func test_a_grown_man_and_a_fighter_outside_a_career_never_grow_theirs() -> void:
	assert_eq(ChinLimit.for_new(_kid({ "age": 25 }), 1), 30.0)
	var camp := TrainingCamp.new(_kid(), 1)
	camp.run_week("time_off")
	assert_eq(camp.stat("chin"), 30.0)


func test_the_limit_is_saved_with_the_career() -> void:
	var camp := TrainingCamp.new(_kid({ "chin_max": 72.0 }), 1)
	camp.lose_chin(2.0)
	var back := TrainingCamp.new(_kid({ "chin_max": 72.0 }), 1)
	back.restore(JSON.parse_string(JSON.stringify(camp.snapshot())))
	assert_almost_eq(back.chin_max, 70.0, 0.001)


func test_an_old_save_gets_the_chin_he_would_have_grown() -> void:
	var limit: float = ChinLimit.roll(_kid(), 7)
	var grown: Dictionary = ChinLimit.for_old_save(_kid(), 7, 3.0, 27.0, 4.0)
	assert_almost_eq(float(grown.chin), limit - 4.0, 0.001, "all of it, less what knockouts took")
	var young: Dictionary = ChinLimit.for_old_save(_kid(), 7, 28.0, 19.0, 0.0)
	assert_almost_eq(float(young.chin), (30.0 + limit) / 2.0, 0.001, "half way at 19")
	assert_eq(float(ChinLimit.for_old_save(_kid(), 7, 99.0, 27.0, 0.0).chin), 99.0, "never lower than it was")


func test_an_old_career_save_loads_with_his_chin_put_right() -> void:
	var c: Career = Career.create(_kid(), 7)
	var data: Dictionary = c.to_dict()
	data.fighter.erase("chin_max")
	data.trainee.erase("chin_max")
	data.trainee.age_years = 24.0
	data.trainee.stats.chin = 5.0
	var back: Career = Career.from_dict(JSON.parse_string(JSON.stringify(data)))
	assert_gt(back.trainee.stat("chin"), 55.0)
	assert_almost_eq(back.trainee.stat("chin"), back.trainee.chin_max, 0.001)
