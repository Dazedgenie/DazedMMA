extends GutTest
## Takedowns drawn from two recorded men (D612): PairMotion and how the fight screen uses it.


func _bodies() -> Array[SkinnedBody]:
	var out: Array[SkinnedBody] = []
	for i in 2:
		var body := SkinnedBody.new()
		add_child_autofree(body)
		assert_true(body.load_body(SkinnedBody.TRIPO_BODY))
		body.skeleton.force_update_all_bone_transforms()
		out.append(body)
	out[0].global_position = Vector3(0, 0, 0.7)
	out[1].global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.7))
	return out


func _path() -> Array:
	return [[{}, Transform3D.IDENTITY], [{}, Transform3D(Basis(Vector3.UP, 0.5), Vector3.ZERO)]]


func test_every_recorded_takedown_runs_forward_from_its_start_to_the_canvas() -> void:
	for id: String in PairMotion.MOVES:
		var m: Dictionary = PairMotion.MOVES[id]
		var move: MotionMove = MotionMove.named(m.move)
		assert_eq(move.men.size(), 2, id)
		assert_lt(float(m.from), float(m.grip), id)
		assert_lt(float(m.grip), float(m.stuck), id)
		var falls: MotionMove = MotionMove.named(m.then.move) if m.has("then") else move
		assert_lt(float(m.then.from) if m.has("then") else float(m.stuck), float(m.down), id)
		assert_lt(falls.men[int(m.floor)].pelvis_at[roundi(float(m.down) * falls.fps)].y, 0.25, id + " puts him on the canvas")
		assert_gt(move.men[int(m.floor)].pelvis_at[roundi(float(m.grip) * move.fps)].y, 0.7, id + " starts with him on his feet")


func test_he_lands_where_the_fight_says_he_lies() -> void:
	for id: String in PairMotion.MOVES:
		for southpaw: bool in [false, true]:
			var bodies: Array[SkinnedBody] = _bodies()
			var path: Array = _path()
			var r: Dictionary = PairMotion.start(id, bodies, path, path[0][1], false, southpaw)
			var lands: Transform3D = path[1][1]
			PairMotion.pose(r, bodies, 2.0, 1.0, lands)
			var hips: Vector3 = bodies[int(PairMotion.MOVES[id].floor)].hips_at()
			assert_lt(Vector2(hips.x - lands.origin.x, hips.z - lands.origin.z).length(), 0.15, "%s %s" % [id, southpaw])
			assert_lt(hips.y, 0.35, id + " down")


func test_from_the_open_the_other_man_stays_where_he_stood_until_he_is_grabbed() -> void:
	var bodies: Array[SkinnedBody] = _bodies()
	var stood: Vector3 = bodies[1].hips_at()
	var r: Dictionary = PairMotion.start("double_leg", bodies, _path(), Transform3D.IDENTITY, false)
	PairMotion.pose(r, bodies, 0.0, -1.0, Transform3D.IDENTITY)
	var at: Vector3 = bodies[1].hips_at()
	assert_lt(Vector2(at.x - stood.x, at.z - stood.z).length(), 0.1)
	assert_almost_eq(bodies[0].hips_at().z, 0.7, 0.12, "and the man shooting starts from where he was")


func test_a_move_with_no_recording_is_left_to_the_rig() -> void:
	assert_true(PairMotion.start("scramble", _bodies(), _path(), Transform3D.IDENTITY, true).is_empty())
