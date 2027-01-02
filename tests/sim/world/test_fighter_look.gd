extends GutTest
## Fighters who look different (sim/world/fighter_look.gd, docs/13, D364, D365): a look from where he's from, fixed
## for the man; the career's own fighter's look as picked; his size from his frame.


func _profile(id: String, home: String = "") -> Dictionary:
	var p: Dictionary = FighterLibrary.load_dir().profile("wrestler")
	p.id = id
	p.name = id.capitalize()
	if home != "":
		p.home = home
	else:
		p.erase("home")
	return p


func test_the_same_man_looks_the_same_every_time() -> void:
	var p: Dictionary = _profile("lightweight_042", "brazil")
	assert_eq(FighterLook.for_profile(p), FighterLook.for_profile(p))
	assert_eq(FighterLook.check(FighterLook.for_profile(p)), "", "a whole look")
	var looks: Dictionary = {}
	for i in 40:
		looks[JSON.stringify(FighterLook.for_profile(_profile("lightweight_%03d" % i, "brazil")))] = true
	assert_gt(looks.size(), 25, "but men differ")


func test_a_man_mostly_looks_like_where_hes_from() -> void:
	var dark: Dictionary = { "nigeria": 0, "ireland": 0 }
	var black_hair: Dictionary = { "japan": 0, "ireland": 0 }
	for i in 200:
		for home: String in dark:
			if int(FighterLook.for_profile(_profile("m%d" % i, home)).skin) >= 4:
				dark[home] += 1
		for home: String in black_hair:
			if String(FighterLook.for_profile(_profile("m%d" % i, home)).hair) == "black":
				black_hair[home] += 1
	assert_gt(dark.nigeria, 180, "a Nigerian is nearly always dark-skinned")
	assert_lt(dark.ireland, 20, "an Irishman seldom is")
	assert_gt(dark.ireland, 0, "but any country has a mix")
	assert_gt(black_hair.japan, 140, "a Japanese man mostly has black hair")
	assert_lt(black_hair.ireland, 40)


func test_a_dark_skinned_man_has_dark_hair() -> void:
	for i in 100:
		var look: Dictionary = FighterLook.for_profile(_profile("m%d" % i, "united_states"))
		if int(look.skin) >= FighterLook.DARK_HAIR_FROM:
			assert_has(["black", "dark_brown"], String(look.hair))


func test_a_given_look_is_kept_and_the_rest_rolled() -> void:
	var p: Dictionary = _profile("x", "england")
	p.look = { "skin": 6, "beard": "beard" }
	var look: Dictionary = FighterLook.for_profile(p)
	assert_eq(int(look.skin), 6)
	assert_eq(String(look.beard), "beard")
	assert_eq(FighterLook.check(look), "")
	assert_ne(FighterLook.check({ "skin": 2, "hair": "green", "hair_style": "short", "beard": "none" }), "")
	assert_ne(FighterLook.check({ "skin": 2.5 }, true), "", "a tone is a whole number")
	assert_ne(FighterLook.check({ "shorts": "red" }, true), "", "the shorts are the corner's")
	assert_eq(FighterLook.check({ "hair": "red" }, true), "", "part of a look")


func test_his_size_comes_from_his_height_reach_and_weight() -> void:
	var tall: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 198, "reach_cm": 198, "build": "average" } })
	var short: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 162, "reach_cm": 162, "build": "average" } })
	assert_almost_eq(float(tall.height), 1.1, 0.001, "drawn true to his height")
	assert_almost_eq(float(short.height), 0.9, 0.001)
	assert_almost_eq(float(tall.arm), 1.0, 0.001, "arms as long as he is tall: as drawn")
	var rangy: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 180, "reach_cm": 192, "build": "lean" } })
	assert_almost_eq(float(rangy.arm), 1.0 + 6.0 / 59.4, 0.001, "half his extra reach on each arm")
	var stocky: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 178, "reach_cm": 178, "adult_kg": 84.0 } })
	assert_gt(float(stocky.girth), 1.0, "a stocky man is thicker")
	var lean: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 180, "reach_cm": 182, "build": "lean" } })
	assert_lt(float(lean.girth), 1.0, "a lean one thinner")
	assert_lt(absf(float(stocky.limbs) - 1.0), absf(float(stocky.girth) - 1.0), "his limbs less than his trunk")
	var heavy: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 190, "reach_cm": 195, "adult_kg": 125.0 }, "age": 30 })
	assert_between(float(heavy.girth), 1.05, 1.15, "a 125 kg man, thicker than the Heavy's body as it's made")
	var teen: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 178, "adult_kg": 80.0 }, "age": 16 })
	var grown: Dictionary = FighterLook.sizes({ "frame": { "height_cm": 178, "adult_kg": 80.0 }, "age": 25 })
	assert_lt(float(teen.girth), float(grown.girth), "a 16-year-old hasn't filled out")


func _body(height_cm: int, reach_cm: int, kg: float, age: int = 27) -> String:
	return FighterLook.body_for({ "frame": { "height_cm": height_cm, "reach_cm": reach_cm, "adult_kg": kg }, "age": age })


func test_the_heavys_body_is_for_men_thick_for_their_height_and_heavy_outright() -> void:
	assert_eq(_body(180, 182, 95.0), "heavy")
	assert_ne(_body(190, 192, 95.0), "heavy", "as heavy but taller")
	assert_ne(_body(180, 182, 95.0, 15), "heavy", "not filled out yet")
	assert_ne(_body(170, 172, 84.0), "heavy", "thick but short and light")
	var least: Dictionary = { "frame": { "height_cm": 180, "adult_kg": FighterLook.HEAVY_FROM_BMI * 3.24 + 0.1 }, "age": 27 }
	assert_almost_eq(float(FighterLook.sizes(least).girth), 0.93, 0.03, "the least heavy of them: a slimmer Heavy")


func test_the_other_four_bodies_go_to_the_builds_they_were_drawn_for() -> void:
	assert_eq(_body(168, 170, 65.0), "wire", "a small lean man")
	assert_eq(_body(183, 190, 80.0), "spider", "a lean man with a long reach")
	assert_eq(_body(174, 181, 68.0), "spider", "at any weight")
	assert_eq(_body(173, 175, 82.0), "tank", "short and thick")
	assert_eq(_body(188, 191, 97.0), "statue", "a light heavyweight")
	assert_eq(_body(180, 182, 83.0), "", "an ordinary build has the usual body")
	assert_eq(_body(185, 188, 83.0), "", "lean, but neither small nor long")
	assert_eq(FighterLook.body_for({}), "", "nobody in particular")


func test_the_worlds_men_are_a_mix_of_all_six_bodies() -> void:
	var c: Career = Career.start({ "coach": "Sam Reed", "name": "Danny Hill", "hometown": "Leeds", "country": "England",
		"background": "street_kid", "stance": "orthodox" }, 3, FighterLibrary.load_dir())
	var all: Dictionary = {}  # division -> body -> men
	var bodies: Dictionary = {}
	for id: String in c.world().men:
		var division: String = World.division_of(c.world().man(id), c.week)
		var body: String = FighterLook.body_for(c.world().profile(id, c.week))
		if not all.has(division):
			all[division] = {}
		all[division][body] = int(all[division].get(body, 0)) + 1
		bodies[body] = int(bodies.get(body, 0)) + 1
	gut.p("Bodies: %s\n%s" % [bodies, all])
	for body: String in FighterLook.BODY_BMI:
		assert_gt(int(bodies.get(body, 0)), c.world().men.size() / 50, "some men have the %s body" % body)
		assert_lt(int(bodies.get(body, 0)), c.world().men.size() / 2, "not most of them: %s" % body)
	for light: String in ["bantamweight", "featherweight", "lightweight", "welterweight"]:
		assert_eq(int(all[light].get("heavy", 0)), 0, "no Heavy at " + light)
	assert_lt(int(all.light_heavyweight.get("heavy", 0)), int(c.world().men.size()) / 12, "a few of the light heavyweights")


func test_the_careers_own_fighter_keeps_the_look_he_was_given() -> void:
	var look: Dictionary = { "skin": 5, "hair": "black", "hair_style": "shaved", "beard": "stubble" }
	var c: Career = Career.start({ "coach": "Sam Reed", "name": "Danny Hill", "hometown": "Leeds", "country": "England",
		"background": "street_kid", "stance": "orthodox", "look": look }, 3, FighterLibrary.load_dir())
	assert_eq(c.profile().look, look)
	assert_eq(String(c.profile().home), "england")
	assert_eq(FighterLook.for_profile(c.profile()), look, "he's drawn as picked")
	var back: Career = Career.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(back.profile().look, look, "and the save keeps it")
	assert_typeof(back.profile().look.skin, TYPE_INT)
	var old: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	old.about.erase("look")
	var before: Career = Career.from_dict(old)
	assert_false(before.profile().has("look"), "a career saved before D365 has none")
	assert_eq(FighterLook.check(FighterLook.for_profile(before.profile())), "", "and gets one from where he's from")


func test_the_worlds_men_carry_where_theyre_from() -> void:
	var c: Career = Career.start({ "coach": "Sam Reed", "name": "Danny Hill", "hometown": "Leeds", "country": "England",
		"background": "street_kid", "stance": "orthodox" }, 3, FighterLibrary.load_dir())
	var names := NameLibrary.shared()
	var checked: int = 0
	for id: String in c.world().men.keys().slice(0, 30):
		var m: Dictionary = c.world().man(id)
		var p: Dictionary = c.world().profile(id, c.week)
		assert_eq(String(p.home), names.country_id_of(String(m.country)), id)
		checked += 1
	assert_eq(checked, 30)
