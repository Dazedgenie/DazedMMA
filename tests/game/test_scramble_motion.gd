extends GutTest
## The last animations, built from the nearest recordings (D620-D622): both men whole and above the canvas the whole
## way through a scramble, a way up, being hauled back down and following a dropped man down; no jumps; and the made
## submissions have hold of what they say they have. Presentation only.

var _bodies: Array[SkinnedBody] = []
const MOVES: Array[String] = ["scramble", "scramble_up", "get_up", "get_up_fence", "stand_up", "follow_down"]


func before_all() -> void:
	for i in 2:
		var body := SkinnedBody.new()
		add_child(body)
		assert_true(body.load_body(SkinnedBody.TRIPO_BODY))
		body.skeleton.force_update_all_bone_transforms()
		_bodies.append(body)


func after_all() -> void:
	for body in _bodies:
		body.free()
	_bodies.clear()


## A move in a frame at the middle, from where it really starts.
func _way(move: String) -> Dictionary:
	var ground := Transform3D.IDENTITY
	var from: Array[Dictionary] = []
	var lands: Array[Dictionary] = GroundMotion.held(_bodies, "full_guard", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.4)), -1.0, 0.0)
	match move:
		"scramble", "scramble_up":
			from = ScrambleMotion.kneeling(_bodies, ground, 0.0)
		"follow_down":
			var own := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
			from = [{}, DownMotion.joints(_bodies[1], "crumple", 1.0, 4.0, true, own, own, false)]
			lands = GroundMotion.held(_bodies, "full_guard", ground, -1.0, 0.0)
		_:
			from = GroundMotion.held(_bodies, "full_guard", ground, -1.0, 0.0)
	var facing := Basis(Vector3.UP, PI)
	return {"x": 0.0, "last": 2.0 if move in ["scramble", "scramble_up", "follow_down"] else 3.0, "from": from, "lands": lands,
		"frame": ground, "stood": Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 1.1)),
		"stands": [Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.9)), Transform3D(facing, Vector3(0.0, 0.0, -0.3))], "southpaw": [false, false]}


func _check_whole(what: String) -> void:
	for body in _bodies:
		for bone: String in ["Hips", "Head", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftHand", "RightHand", "LeftForeArm", "RightForeArm"]:
			var at: Vector3 = body.joint_at(bone)
			assert_true(at.is_finite(), "%s: %s somewhere" % [what, bone])
			assert_between(at.y, -0.08, 2.1, "%s: %s on or above the canvas" % [what, bone])  # The fight screen lifts the last of it (D396).


func test_every_move_keeps_both_men_whole_and_never_jumps() -> void:
	for move in MOVES:
		var way: Dictionary = _way(move)
		var steps: int = 40
		var before: Array[Vector3] = []
		for n in steps + 1:
			way.x = float(way.last) * n / steps
			ScrambleMotion.pose(move, _bodies, way)
			_check_whole("%s at %.2f" % [move, way.x])
			var now: Array[Vector3] = [_bodies[0].hips_at(), _bodies[1].hips_at(), _bodies[0].joint_at("Head"), _bodies[1].joint_at("Head")]
			for k in before.size():
				assert_lt(now[k].distance_to(before[k]), 0.2, "%s at %.2f: no jump" % [move, way.x])
			before = now


func test_the_ways_up_end_on_their_feet_and_the_ways_down_on_the_canvas() -> void:
	for move in MOVES:
		var way: Dictionary = _way(move)
		way.x = way.last
		ScrambleMotion.pose(move, _bodies, way)
		var up: Array[bool] = [move in ["scramble_up", "get_up", "get_up_fence", "stand_up"], move in ["scramble_up", "get_up", "get_up_fence"]]
		for i in 2:
			var head: float = _bodies[i].joint_at("Head").y
			if up[i]:
				assert_gt(head, 1.3, "%s: man %d up" % [move, i])
			else:
				assert_lt(head, 1.1 if i == 0 else 0.5, "%s: man %d down" % [move, i])


func test_on_their_knees_each_has_hold_of_the_other() -> void:
	for clock: float in [0.0, 0.7, 1.9]:
		ScrambleMotion.pose_kneeling(_bodies, Transform3D.IDENTITY, clock)
		_check_whole("kneeling")
		assert_lt(_bodies[0].joint_at("RightHand").distance_to(_bodies[1].joint_at("Neck")), 0.25, "a hand behind his neck")
		assert_gt(_bodies[0].joint_at("Head").distance_to(_bodies[1].joint_at("Head")), 0.2, "heads beside each other")


func test_hauled_back_down_he_ends_where_he_started() -> void:
	var way: Dictionary = _way("get_up")
	way.x = 1.8
	var back: Array[Dictionary] = GroundMotion.held(_bodies, "full_guard", Transform3D.IDENTITY, -1.0, 0.0)
	ScrambleMotion.pose_hauled("get_up", _bodies, way, back, 0.0)
	assert_gt(_bodies[1].hips_at().y, 0.25, "part of the way up")
	for done: float in [0.3, 0.6, 1.0]:
		ScrambleMotion.pose_hauled("get_up", _bodies, way, back, done)
		_check_whole("hauled")
	assert_lt(_bodies[1].joint_at("Head").y, 0.45, "on his back again")


func test_diving_on_a_man_who_got_up_he_pulls_up_short_of_him() -> void:
	var way: Dictionary = _way("follow_down")
	var own := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	way.from = [{}, DownMotion.joints(_bodies[1], "crumple", 2.0, 2.0, false, own, own, false)] as Array[Dictionary]
	for done: float in [0.0, 0.5, 1.0]:
		ScrambleMotion.pose_missed(_bodies, way, 1.2, done)
		_check_whole("missed")
		assert_gt((_bodies[0].hips_at() - _bodies[1].hips_at()).length(), 0.45, "not through him")
	assert_gt(_bodies[0].joint_at("Head").y, 1.3, "back up")


func test_the_made_submissions_have_hold_of_what_they_attack() -> void:
	for danger: float in [10.0, 95.0]:
		GroundMotion.pose_sub(_bodies, GroundMotion.SUBS.guillotine_guard, danger, 0.0, Transform3D.IDENTITY, -1.0, -1.0)
		_check_whole("guillotine")
		assert_lt(_bodies[0].joint_at("RightHand").distance_to(_bodies[1].joint_at("Neck")), 0.3, "his arm round the neck")
		GroundMotion.pose_sub(_bodies, GroundMotion.SUBS.guillotine, danger, 0.0, Transform3D.IDENTITY, -1.0, -1.0)
		_check_whole("guillotine standing")
		assert_lt(_bodies[0].joint_at("RightHand").distance_to(_bodies[1].joint_at("Neck")), 0.3, "his arm round the neck")
		GroundMotion.pose_sub(_bodies, GroundMotion.SUBS.heel_hook, danger, 0.0, Transform3D.IDENTITY, -1.0, -1.0)
		_check_whole("heel hook")
		var ankle: float = minf(_bodies[0].joint_at("RightHand").distance_to(_bodies[1].joint_at("LeftFoot")), _bodies[0].joint_at("RightHand").distance_to(_bodies[1].joint_at("RightFoot")))
		assert_lt(ankle, 0.25, "his hands on the heel")
