extends GutTest
## Walking, standing, sitting and waving from recordings (D618): the referee, the corners and the gym. Presentation only.

const DELTA: float = 1.0 / 30.0


func _man(hold: String = "stand", at := Vector2.ZERO, toward := Vector2(0, -4)) -> Walker:
	var walker := Walker.new()
	add_child_autofree(walker)
	assert_true(walker.dress(1.45))
	walker.pose = {"hold": hold}
	walker.place(at, toward)
	return walker


func _run(walker: Walker, seconds: float) -> void:
	for n in roundi(seconds / DELTA):
		walker.advance(DELTA)
		walker.body.settle(DELTA)


func _knee(walker: Walker, side: String) -> float:
	var b := walker.body
	var thigh: Vector3 = b._world_at(side + "Leg") - b._world_at(side + "UpLeg")
	return rad_to_deg(thigh.angle_to(b._world_at(side + "Foot") - b._world_at(side + "Leg")))


func test_he_stands_up_straight_with_both_feet_on_the_canvas() -> void:
	var walker: Walker = _man()
	_run(walker, 2.0)
	for side: String in ["Left", "Right"]:
		assert_lt(_knee(walker, side), 35.0, "his %s leg is nearly straight" % side)
		assert_lt(walker.body._world_at(side + "ToeBase").y, 0.06, "that foot is down")


func test_walking_his_feet_dont_slide_and_he_gets_there() -> void:
	var walker: Walker = _man("stand", Vector2(0, 2))
	walker.go(Vector2(0, -2), Vector2(0, -4), 1.4)
	var before := {}
	var worst: float = 0.0
	var highest: float = 0.0
	for n in 110:
		_run(walker, DELTA)
		for side: String in ["Left", "Right"]:
			var ball: Vector3 = walker.body._world_at(side + "ToeBase")
			highest = maxf(highest, walker.body._world_at(side + "Foot").y)
			if before.has(side) and ball.y < 0.035 and Vector3(before[side]).y < 0.035:
				worst = maxf(worst, Vector2(ball.x - before[side].x, ball.z - before[side].z).length())
			before[side] = ball
	assert_almost_eq(walker.spot.distance_to(Vector2(0, -2)), 0.0, 0.01, "there")
	assert_lt(worst, 0.04, "a foot on the canvas stays where it is")
	assert_gt(highest, 0.25, "his heels come up: he's walking, not gliding")


func test_he_sits_back_onto_the_stool_and_gets_up_again() -> void:
	var walker: Walker = _man()
	walker.pose = {"hold": "sit", "seat": 0.58}
	_run(walker, WalkMotion.into_seconds("sit") + 1.0)
	assert_almost_eq(walker.body.hips_at().y, 0.58, 0.08, "sat at the stool's height")
	assert_between(walker.body.hips_at().z, 0.25, 0.6, "behind where he stood")
	walker.pose = {"hold": "stand"}
	_run(walker, WalkMotion.out_seconds("sit") + 1.0)
	assert_gt(walker.body.hips_at().y, 0.88, "on his feet")


func test_a_hand_goes_where_its_wanted() -> void:
	var walker: Walker = _man()
	var to := Vector3(0.25, 1.3, -0.35)
	walker.pose = {"hold": "stand", "hand_r": {"world": to, "pole": [1, -0.5, 0]}}
	_run(walker, 1.0)
	assert_lt(walker.body._world_at("RightHand").distance_to(to), 0.05)


func test_men_in_the_raised_ring_stand_on_its_floor() -> void:
	for drill: String in ["spar_a", "", "curl"]:
		var man := GymMan.new()
		add_child_autofree(man)
		man.set_up({"id": "x", "name": "X"}, drill, Vector2(1, 1), Vector2(1, 0), 0.6, Color.RED)
		for n in 10:
			man.step(DELTA)
		var body: SkinnedBody = man.walker.body if man.walker != null else man.figure.body
		var lowest: float = minf(body._world_at("LeftFoot").y, body._world_at("RightFoot").y)
		assert_between(lowest, 0.68, 0.85, "%s: his ankle's just over the ring's floor" % drill)


func test_his_thighs_dont_twist_round_under_him() -> void:
	for hold: String in ["stand", "coach", "press", "watch"]:
		var walker: Walker = _man(hold)
		var worst: float = 0.0
		for n in 60:
			_run(walker, DELTA * 3.0)
			var s: Skeleton3D = walker.body.skeleton
			var hips: Vector3 = _bone(s, "Hips").z
			for side: String in ["Left", "Right"]:
				var thigh: Vector3 = -_bone(s, side + "UpLeg").z  # A thigh's bone runs down, so its front is the other way.
				worst = maxf(worst, rad_to_deg(Vector2(hips.x, hips.z).angle_to(Vector2(thigh.x, thigh.z))))
		assert_lt(worst, 65.0, "%s: the fronts of his thighs stay to the front" % hold)


func _bone(s: Skeleton3D, bone: String) -> Basis:
	var id: int = maxi(s.find_bone(bone), s.find_bone("mixamorig_" + bone))
	return s.global_basis * s.get_bone_global_pose(id).basis
