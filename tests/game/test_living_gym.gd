extends GutTest
## The living gym in 3D (game/living_gym.gd, game/gym_man.gd, docs/03 §14.9, D561).


func _gym(place: String, rooms: Dictionary, building: String = "") -> Dictionary:
	var g := { "place": place, "name": "Hill's Gym", "rooms": rooms, "building": {} }
	if building != "":
		g.building = { "room": building, "level": 1, "done": 3 }
	return g


func _view(g: Dictionary) -> LivingGym:
	var view: LivingGym = add_child_autofree(LivingGym.new())
	view.show_gym(g)
	return view


func test_every_room_at_every_level_can_be_drawn_and_has_somewhere_to_train() -> void:
	for id: String in Gym.rooms():
		for level in range(1, Gym.ROOM_LEVELS + 1):
			var view: LivingGym = _view(_gym("unit", { id: level }))
			assert_true(view.spots.has(id), "%s has a tag spot" % id)
			assert_gt((view.stations.get(id, []) as Array).size(), 0, "%s level %d has a place for a man" % [id, level])


func test_the_places_worked_out_ahead_are_the_ones_the_gym_has() -> void:
	for place: String in Gym.places():
		for level in range(1, Gym.ROOM_LEVELS + 1):
			var g: Dictionary = _gym(place, { "bags": level, "mats": level }, "video")
			var view: LivingGym = _view(g)
			var places: Dictionary = LivingGym.places(g)
			for id: String in ["", "bags", "mats"]:
				assert_eq(int(places[id]), (view.stations[id] as Array).size(), "%s %s level %d" % [place, id, level])
			assert_false(places.has("video"), "nobody trains in a room that's being built")


func test_men_train_inside_their_own_room() -> void:
	var view: LivingGym = _view(_gym("hall", { "ring": 2, "cage": 1, "mats": 3, "bags": 3, "weights": 2, "video": 1 }))
	var squares: Dictionary = Gym.spots(view.gym)
	for id: String in squares:
		for s: Dictionary in view.stations[id]:
			assert_true(view.room_area(squares[id]).has_point(s.at), "%s: inside the room" % id)


func test_a_room_being_built_is_shut_and_nobody_trains_in_it() -> void:
	var view: LivingGym = _view(_gym("unit", { "bags": 1 }, "ring"))
	assert_true(view.spots.has("ring"), "it still has its tag")
	assert_false(view.stations.has("ring"))
	view = _view(_gym("unit", { "bags": 1 }, "bags"))
	assert_false(view.stations.has("bags"), "shut while it's upgraded")


func test_a_room_only_takes_as_many_men_as_it_has_places_for() -> void:
	var view: LivingGym = _view(_gym("garage", { "ring": 1 }))
	var p: Dictionary = FighterLibrary.load_dir().profile("boxer")
	var people: Array = []
	for i in 3:
		people.append({ "id": "m%d" % i, "profile": p, "room": "ring", "role": "fighter" })
	assert_eq(view.show_people(people), ["m0", "m1"] as Array[String])
	assert_true(view.spots.has("m0"))
	view.step(0.1)
	view.show_people([])
	assert_eq(view.men.size(), 0)
	assert_false(view.spots.has("m0"))


func test_the_whole_gym_fits_the_picture_in_every_place() -> void:
	for place: String in Gym.places():
		var view: LivingGym = _view(_gym(place, {}))
		var half_up: float = tan(deg_to_rad(LivingGym.VIEW_FOV) * 0.5)
		for x: float in [-0.5, 0.5]:
			for z: float in [-0.5, 0.5]:
				var p: Vector3 = view.camera.transform.affine_inverse() * Vector3(x * view.floor_size.x, 0.0, z * view.floor_size.y)
				assert_lt(absf(p.x) / -p.z / half_up, 16.0 / 9.0, "%s across" % place)
				assert_lt(absf(p.y) / -p.z / half_up, 1.0, "%s up and down" % place)


func test_a_drill_runs_its_moves_in_turn_and_rests_between_them() -> void:
	var ticks: Callable = func(_id: String, _phase: String) -> int: return 1
	assert_eq(GymMan.move_at("spar_a", 0.0, ticks), [])
	assert_eq(GymMan.move_at("spar_a", 4.0, ticks), ["jab", "telegraph", 1])
	assert_eq(GymMan.move_at("spar_a", 7.0, ticks), ["jab", "recovery", 1])
	assert_eq(GymMan.move_at("spar_a", 9.0, ticks), [])
	var actions := ActionLibrary.load_dir()
	for drill: String in GymMan.DRILLS:
		for one: Array in GymMan.DRILLS[drill]:
			assert_true(actions.has(one[1]), "%s is a move" % one[1])


func test_a_man_shadow_boxing_moves_about_his_spot() -> void:
	var man := GymMan.new()
	add_child_autofree(man)
	man.drill = "shadow"
	man.toward = Vector2(1, 0)
	var far: float = 0.0
	var jump: float = 0.0
	var was: Vector2 = man.wander()
	for i in 700:
		man.clock = i * 0.1
		far = maxf(far, man.wander().length())
		jump = maxf(jump, man.wander().distance_to(was))
		was = man.wander()
	assert_lt(jump, 0.02, "he walks, never jumps")
	assert_between(far, 0.25, 0.5)
	man.drill = "bag_punch"
	assert_eq(man.wander(), Vector2.ZERO, "at the bag he stays where he is")
