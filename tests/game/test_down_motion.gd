extends GutTest
## Knockdowns and getting up from recordings (D615, DownMotion), and a man who's gassed or limping (D616).

const OWN := Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.4, 0.0, -0.3))


func _body() -> SkinnedBody:
	var body := SkinnedBody.new()
	add_child_autofree(body)
	assert_true(body.load_body(SkinnedBody.TRIPO_BODY))
	body.skeleton.force_update_all_bone_transforms()
	return body


func test_every_recorded_knockdown_goes_from_his_feet_to_the_canvas_and_back_up() -> void:
	for kind: String in DownMotion.FALLS:
		for southpaw: bool in [false, true]:
			var body: SkinnedBody = _body()
			DownMotion.pose(body, kind, 0.0, 4.0, false, OWN, OWN, southpaw)
			assert_gt(body.hips_at().y, 0.7, kind + " starts on his feet")
			DownMotion.pose(body, kind, 2.0, 4.0, false, OWN, OWN, southpaw)
			assert_lt(body.hips_at().y, 0.5, kind + " is down")
			DownMotion.pose(body, kind, 4.0, 4.0, false, OWN, OWN, southpaw)
			assert_gt(body.hips_at().y, 0.7, kind + " is back up")
			var feet: Vector3 = (body.joint_at("LeftFoot") + body.joint_at("RightFoot")) / 2.0
			assert_lt(Vector2(feet.x - OWN.origin.x, feet.z - OWN.origin.z).length(), 0.1, kind + " gets up where the fight has him")
			assert_gt(body.hips_back().dot(OWN.basis.z), 0.5, kind + " faces the other man again")


func test_a_man_out_cold_stays_down() -> void:
	var body: SkinnedBody = _body()
	DownMotion.pose(body, "stiff", 30.0, 4.0, true, OWN, OWN, false)
	assert_lt(body.hips_at().y, 0.3)


func test_he_never_jumps_on_the_way_down_or_up() -> void:
	for kind: String in DownMotion.FALLS:
		var body: SkinnedBody = _body()
		var was := Vector3.INF
		var most: float = 0.0
		for n in 241:
			DownMotion.pose(body, kind, n / 60.0, 4.0, false, OWN, OWN, false)
			if was.is_finite():
				most = maxf(most, was.distance_to(body.hips_at()))
			was = body.hips_at()
		assert_lt(most, 0.09, kind + ": his hips in a sixtieth of a second")


func test_getting_up_starts_where_he_lies_and_ends_standing() -> void:
	for move: String in DownMotion.UPS:
		var body: SkinnedBody = _body()
		DownMotion.pose(body, "leg" if DownMotion.UPS[move].get("kneeling", false) else "stiff", 2.0, 4.0, true, OWN, OWN, false)
		var lay: Vector3 = body.hips_at()
		var lies: Transform3D = DownMotion.up_from(move, body)
		DownMotion.pose_up(body, move, 0.0, lies, OWN, false)
		assert_lt(Vector2(body.hips_at().x - lay.x, body.hips_at().z - lay.z).length(), 0.05, move + " starts where he was")
		DownMotion.pose_up(body, move, 1.0, lies, OWN, false)
		assert_gt(body.hips_at().y, 0.7, move + " ends on his feet")
		assert_gt(body.hips_back().dot(OWN.basis.z), 0.5, move + " ends facing him")


func test_a_leg_that_gave_out_limps_and_an_empty_tank_shows() -> void:
	var f := FighterState.new("Red")
	f.limping = FighterState.RIGHT_LEG
	assert_eq(StandingMotion.sore(f, FighterState.RIGHT_LEG), 1.0)
	assert_eq(StandingMotion.sore(f, FighterState.LEFT_LEG), 0.0)
	f.stamina = f.max_stamina()
	assert_eq(StandingMotion.gassed(f), 0.0)
	f.stamina = 0.0
	assert_eq(StandingMotion.gassed(f), 1.0)


func test_he_gets_up_with_his_back_on_the_fence() -> void:
	var body: SkinnedBody = _body()
	var wall := Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.0, 0.0, Octagon.APOTHEM - 0.3))
	var stood := wall.translated_local(Vector3(0.0, 0.0, -0.3))
	for step in 6:
		DownMotion.pose_up(body, "get_up_fence", 0.1 + step * 0.13, wall, stood, false)
		var back: float = maxf(body.joint_at("LeftArm").z, body.joint_at("RightArm").z)
		assert_between(Octagon.APOTHEM - back, 0.02, 0.32, "His shoulders are on the wire on the way up")
		for hand: String in ["LeftHand", "RightHand"]:
			assert_lt(Octagon.APOTHEM - body.joint_at(hand).z, 0.22, "And his hands push on it")
