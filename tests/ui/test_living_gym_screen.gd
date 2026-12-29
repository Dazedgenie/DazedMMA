extends GutTest
## The career's main screen, the living gym (ui/career_hub.gd, ui/gym_view.gd, game/gym_cast.gd; docs/03 §14.9, D562).

static var _shared: Career


## A gym with a ring, bags, a coach and offers in; one career for the whole file, since starting one takes seconds.
func _career() -> Career:
	if _shared == null:
		_shared = Career.start({ "coach": "Sam", "name": "Danny Hill", "hometown": "Leeds", "country": "England", "background": "street_kid",
			"gym": { "kind": "mma_gym", "culture": "family", "place": "hall", "name": "Hill's", "members": 40, "members_start": 40, "dues": 40, "rent": 900 } },
			3, FighterLibrary.load_dir())
		_shared.gym.rooms = { "ring": 1, "mats": 1, "bags": 2 }
		_shared.gym_money = 900
		_shared.gym.coaches = [_shared.coaches_looking()[0].merged({ "role": "striking", "since": _shared.week }, true)]
	return _shared


func _hub(c: Career, reports: Array = []) -> CareerHub:
	var hub: CareerHub = add_child_autofree(CareerHub.new())
	hub.show_career(c, reports)
	return hub


func _tag(tags: Array, id: String) -> Dictionary:
	for t: Dictionary in tags:
		if String(t.id) == id:
			return t
	return {}


func test_everyone_drawn_has_a_place_and_nobody_is_in_a_room_the_gym_hasnt_got() -> void:
	var c: Career = _career()
	var places: Dictionary = LivingGym.places(c.gym)
	var cast: Array = GymCast.people(c, places)
	assert_eq(String(cast[0].id), Career.FIGHTER_ID, "your lad first")
	assert_eq(String(cast[-1].id), GymCast.YOU, "you at your desk")
	assert_true(cast.any(func(p: Dictionary) -> bool: return p.kind == "coach"), "the coach you hired")
	var count: Dictionary = {}
	for p: Dictionary in cast:
		if p.role != "fighter":
			continue
		assert_true(places.has(p.room), "%s is in %s" % [p.name, p.room])
		count[p.room] = int(count.get(p.room, 0)) + 1
	for room: String in count:
		assert_lte(int(count[room]), int(places[room]), room)


func test_hurt_he_rests_and_training_hes_where_his_plan_trains_most() -> void:
	var c: Career = _career()
	var places: Dictionary = LivingGym.places(c.gym)
	assert_ne(GymCast.his_rooms(c, places)[0], "recovery")
	c.trainee.injured_days = 10
	assert_eq(GymCast.his_rooms(c, places), ["recovery"])
	assert_eq(String(_tag(CareerHub.gym_tags(c, GymCast.people(c, places)), Career.FIGHTER_ID).sub), "Hurt")
	c.trainee.injured_days = 0


func test_the_tags_say_what_is_waiting_and_what_each_room_is() -> void:
	var c: Career = _career()
	var tags: Array = CareerHub.gym_tags(c, GymCast.people(c, LivingGym.places(c.gym)))
	assert_eq(String(_tag(tags, CareerHub.DESK).sub), "$900")
	assert_eq(String(_tag(tags, "bags").text), "Bag and pad area ●●○")
	assert_eq(int(_tag(tags, CareerHub.BOARD).badge), c.offers.size(), "the board counts the offers up")
	var ids: Array = tags.map(func(t: Dictionary) -> String: return t.id)
	for id: String in [CareerHub.TV, CareerHub.TROPHIES, CareerHub.DOOR, Career.FIGHTER_ID]:
		assert_has(ids, id)


func test_clicking_a_thing_opens_its_panel_and_the_floor_shuts_it() -> void:
	var hub: CareerHub = _hub(_career())
	assert_eq(hub.panel_open, "", "the whole gym first")
	for one: Array in [[CareerHub.BOARD, CareerHub.BOARD], [Career.FIGHTER_ID, CareerHub.HIM], [CareerHub.TV, CareerHub.TV],
			[CareerHub.TROPHIES, CareerHub.TROPHIES], [CareerHub.DESK, CareerHub.DESK], [GymCast.YOU, CareerHub.DESK], ["ring", CareerHub.ROOM],
			["coach_" + String(Staff.coaches(_career().gym)[0].role), CareerHub.MAN]]:
		hub.pick(one[0])
		assert_eq(hub.panel_open, one[1], one[0])
		assert_true(hub._panel.visible)
		assert_eq(hub.view.focused, one[0], "the camera goes in on it")
	hub.pick("")
	assert_eq(hub.panel_open, "")
	assert_false(hub._panel.visible)
	assert_eq(hub.view.focused, "", "and back out")


func test_a_room_and_the_door_go_to_the_gyms_page() -> void:
	var hub: CareerHub = _hub(_career())
	var opened: Array = []
	hub.gym_page_pressed.connect(func(tab: String, room: String) -> void: opened.append([tab, room]))
	hub.pick("ring")
	hub._room_button.pressed.emit()
	hub.pick(CareerHub.DOOR)
	assert_eq(opened, [[GymPage.ROOMS, "ring"], [GymPage.COACHES, ""]])


func test_a_week_goes_by_and_then_says_what_it_did_over_the_gym() -> void:
	var hub: CareerHub = _hub(_career())
	hub.pick(CareerHub.DESK)
	var report: Dictionary = { "gains": { "boxing": 0.4 }, "events": [] }
	hub.show_career(_career(), [report])
	assert_gt(hub.view.passing, 0.0, "it plays")
	assert_eq(hub.panel_open, "", "with the whole gym in view")
	hub.pick(CareerHub.BOARD)
	assert_eq(hub.panel_open, "", "nothing opens until it's gone by")
	var passed: Array = [0]
	hub.view.passed.connect(func() -> void: passed[0] += 1)
	hub.view.skip()
	assert_eq(hub.view.passing, 0.0)
	assert_eq(passed[0], 1)
	assert_eq(hub.view._notes.size(), 1)
	assert_eq(String((hub.view._notes[0].label as Label).text), "Boxing +0.4")
	assert_eq(String(hub.view._notes[0].spot), Career.FIGHTER_ID)


func test_the_same_week_is_not_played_twice() -> void:
	var hub: CareerHub = _hub(_career())
	var reports: Array = [{ "gains": {}, "events": [] }]
	hub.show_career(_career(), reports)
	hub.view.skip()
	hub.show_career(_career(), reports)  # Back from another page.
	assert_eq(hub.view.passing, 0.0)


func test_a_man_is_still_drawn_when_the_camera_moves_in_on_him() -> void:
	var gym: LivingGym = add_child_autofree(LivingGym.new())
	var c: Career = _career()
	gym.show_gym(c.gym)
	gym.show_people(GymCast.people(c, LivingGym.places(c.gym)))
	gym.step(0.1)
	var him: GymMan = gym.men[Career.FIGHTER_ID]
	var found: int = 0
	for m: MeshInstance3D in him.find_children("*", "MeshInstance3D", true, false):
		if m.get_node_or_null(m.skeleton) is Skeleton3D and m.skin != null:
			found += 1
			var box: AABB = m.global_transform * m.custom_aabb
			assert_almost_eq(Vector2(box.get_center().x, box.get_center().z), him.spot, Vector2(0.05, 0.05), "his bounds are where he stands")
	assert_gt(found, 0)
