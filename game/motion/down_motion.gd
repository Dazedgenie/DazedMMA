class_name DownMotion
extends RefCounted
## Knockdowns from recordings (D615): a man dropped falls, lies there and gets up the way a recorded man did, over the
## timing and the spot the older poses (KnockdownPose, D370) work out. Down the fence is a man sitting down where he
## stands (D622). Presentation only.
##
## Times are seconds of the recording. `path` is where in it he is as he goes down, [share of the fall, second]: a man
## lying down on purpose is played faster where his legs go and his pauses are skipped. A way down can be a recorded man
## getting up, played backwards.

## Sat against the fence: how far back his back goes onto it (degrees; the recorded man had nothing behind him).
const WALL_LEAN: float = 42.0
## `leans`: how far back he's leaned by the time he's down. `seconds`: how long it takes in the fight; `back`: metres he's driven back as he goes.
const FALLS := {
	"stiff": {"move": "fall_back", "path": [[0.0, 0.3], [1.0, 1.15]], "seconds": 0.62, "back": 0.4},
	"crumple": {"move": "sit_back", "path": [[0.0, 0.25], [0.36, 1.0], [0.52, 2.35], [1.0, 4.1]], "seconds": 0.85, "back": 0.1},
	"liver": {"move": "up_from_front", "path": [[0.0, 4.1], [0.5, 2.9], [1.0, 1.85]], "seconds": 0.85, "back": 0.35},
	"leg": {"move": "up_from_front", "path": [[0.0, 4.0], [1.0, 2.35]], "seconds": 0.4, "back": 0.3},
	"fence": {"move": "sit_back", "path": [[0.0, 0.25], [0.3, 0.9], [1.0, 2.35]], "seconds": 0.95, "back": -0.14, "leans": WALL_LEAN},
}
const RISES := {
	"stiff": {"move": "up_from_back", "from": 0.9, "to": 5.0, "seconds": 1.25},
	"crumple": {"move": "up_from_back", "from": 0.9, "to": 5.0, "seconds": 1.1},
	"liver": {"move": "up_from_front", "from": 1.85, "to": 4.3, "seconds": 1.2},
	"leg": {"move": "up_from_front", "from": 2.35, "to": 4.3, "seconds": 0.5},
	"fence": {"move": "sit_back", "from": 2.35, "to": 0.25, "seconds": 1.1, "kneeling": true, "leans": WALL_LEAN},
}
## Getting up off the ground, by ScramblePair's move: from his back out of a guard, or off his knees. Walking up the
## fence is a man sitting down, played backwards (D622).
const UPS := {
	"get_up": {"move": "up_from_back", "from": 1.0, "to": 5.0},
	"get_up_fence": {"move": "sit_back", "from": 2.35, "to": 0.25, "kneeling": true, "leans": WALL_LEAN},
	"stand_up": {"move": "up_from_front", "from": 2.35, "to": 4.3, "kneeling": true},
	"rise_back": {"move": "up_from_back", "from": 0.9, "to": 5.0},
	"rise_front": {"move": "up_from_front", "from": 1.85, "to": 4.3},
	"scramble_up": {"move": "up_from_front", "from": 2.35, "to": 4.3, "kneeling": true},
}


## Sprawling on a shot that never came (D620): a man pushing up off the canvas, played backwards and then forwards.
## `back`: how far his hips shoot back (metres).
const SPRAWL := {"move": "up_from_front", "from": 1.65, "to": 4.2, "kneeling": true}
const SPRAWL_BACK: float = 0.45
## How far a kick turns the head of a man who's down (radians, D628).
const KICKED: float = 0.9
## Against the fence (D628), sat and then stood (metres; degrees): nearer it than FENCE_NEAR he uses it. How high his
## hips sit, how far off the wire his hips and his feet are, how far back he leans on it, and his hands out to each side.
const FENCE_NEAR: float = 1.1
const FENCE_SEAT: float = 0.14
const FENCE_HIPS: Array[float] = [0.26, 0.16]
const FENCE_FEET: Array[float] = [0.68, 0.42]
const FENCE_LEAN: Array[float] = [16.0, 3.0]
const FENCE_HAND: float = 0.34


## The joints of a man `down` (0 to 1) of the way into a sprawl on nothing from where he stands, `own`.
static func sprawled(body: SkinnedBody, down: float, own: Transform3D, flipped: bool) -> Dictionary:
	var p: Dictionary = _up(body, SPRAWL, 1.0 - down, own.translated_local(Vector3(0.0, 0.0, SPRAWL_BACK)), own, flipped)
	var move: MotionMove = MotionMove.named(SPRAWL.move)
	move.fit_arms(body, p, move.grown([body] as Array[SkinnedBody]))
	return p


static func has(kind: String) -> bool:
	return FighterFigure.RECORDED and FALLS.has(kind)


## Poses `body` `seconds` into his time down, `down` long, or going down for good (`stays`): from `own`, his frame stood
## there (the origin between his feet, facing -Z), falling in `fell`. `flipped`: the other way round. `kicked`: how much
## of a kick his head is still taking, positive from his right (D628).
static func pose(body: SkinnedBody, kind: String, seconds: float, down: float, stays: bool, own: Transform3D, fell: Transform3D, flipped: bool, kicked: float = 0.0) -> void:
	var p: Dictionary = joints(body, kind, seconds, down, stays, own, fell, flipped)
	if kicked != 0.0:
		for part: String in ["neck", "head"]:
			var turn: float = KICKED * kicked * (1.0 if part == "head" else 0.5)
			p[part] = Basis(Basis(p.chest).y.normalized(), turn) * Basis(p[part])
	body.follow_joints(p)


static func joints(body: SkinnedBody, kind: String, seconds: float, down: float, stays: bool, own: Transform3D, fell: Transform3D, flipped: bool) -> Dictionary:
	var fall: Dictionary = FALLS[kind]
	var rise: Dictionary = RISES[kind]
	var rises_at: float = down - float(rise.seconds)
	var going_down: bool = stays or seconds < rises_at
	var move: MotionMove = MotionMove.named(fall.move if going_down else rise.move)
	var p: Dictionary
	if going_down:
		p = _falling(body, fall, clampf(seconds / float(fall.seconds), 0.0, 1.0), own, fell, flipped)
	else:
		p = _rising(body, fall, rise, clampf((seconds - rises_at) / float(rise.seconds), 0.0, 1.0), own, fell, flipped)
	move.fit_arms(body, p, move.grown([body] as Array[SkinnedBody]))
	return p


static func _falling(body: SkinnedBody, fall: Dictionary, share: float, own: Transform3D, fell: Transform3D, flipped: bool) -> Dictionary:
	var move: MotionMove = MotionMove.named(fall.move)
	var grown: float = move.grown([body] as Array[SkinnedBody])
	var turned: float = smoothstep(0.0, 1.0, share)
	var frame: Transform3D = own.interpolate_with(fell, turned)
	frame.origin += frame.basis.z * float(fall.back) * turned
	var stand: Transform3D = frame * _stood(move, float(fall.path[0][1]), grown, flipped).affine_inverse()
	var p: Dictionary = _at(move, _along(fall.path, share), stand, grown, flipped)
	if fall.has("leans"):
		GroundMotion._lean(p, -float(fall.leans) * smoothstep(0.1, 1.0, share), 0.3)
		p = _by_the_fence(body, p, fell, 0.0, smoothstep(0.5, 1.0, share))
	return p


static func _rising(body: SkinnedBody, fall: Dictionary, rise: Dictionary, share: float, own: Transform3D, fell: Transform3D, flipped: bool) -> Dictionary:
	var down: Dictionary = _falling(body, fall, 1.0, own, fell, flipped)
	if rise.get("kneeling", false):  # Sat against the fence (D622): up it, his back to it.
		return _up(body, rise, share, _faces(down), fell, flipped)
	return _up(body, rise, share, _lies(down), own, flipped)


## Going from `lies` (where he is, as _lies or _faces) to stood in `own`, `share` of the way through `rise`.
static func _up(body: SkinnedBody, rise: Dictionary, share: float, lies: Transform3D, own: Transform3D, flipped: bool) -> Dictionary:
	var move: MotionMove = MotionMove.named(rise.move)
	var grown: float = move.grown([body] as Array[SkinnedBody])
	var first: Dictionary = _at(move, rise.from, Transform3D.IDENTITY, grown, flipped)
	var starts: Transform3D = lies * (_faces(first) if rise.get("kneeling", false) else _lies(first)).affine_inverse()
	var ends: Transform3D = own * _stood(move, rise.to, grown, flipped).affine_inverse()
	var time: float = lerpf(rise.from, rise.to, share)
	var hips: Vector3 = Vector3(_at(move, time, Transform3D.IDENTITY, grown, flipped).pelvis_at) * Vector3(1, 0, 1)
	var done: float = smoothstep(0.1, 1.0, share)
	var way := Basis(Quaternion(starts.basis.orthonormalized()).slerp(Quaternion(ends.basis.orthonormalized()), done))
	var p: Dictionary = _at(move, time, Transform3D(way, (starts * hips).lerp(ends * hips, done) - way * hips), grown, flipped)
	if rise.has("leans"):  # His back on the fence as he goes up it.
		GroundMotion._lean(p, -float(rise.leans) * (1.0 - smoothstep(0.0, 0.9, share)), 0.3)
		p = _by_the_fence(body, p, lies, smoothstep(0.08, 0.82, share), 1.0 - smoothstep(0.8, 1.0, share))
	return p


## A man with his back on the fence nearest `near`, `up` (0 sat against it, 1 stood against it) of the way up it, mixed
## `amount` into `p` (D628): his back slides up the wire, both hands push on it beside him and his feet walk in under him.
static func _by_the_fence(body: SkinnedBody, p: Dictionary, near: Transform3D, up: float, amount: float) -> Dictionary:
	var spot := Vector2(near.origin.x, near.origin.z)
	if amount <= 0.0 or Octagon.distance_to_fence(spot) > FENCE_NEAR:
		return p
	var n: Vector2 = Octagon.NORMALS[0]
	for normal: Vector2 in Octagon.NORMALS:
		if spot.dot(normal) > spot.dot(n):
			n = normal
	var z := Vector3(n.x, 0.0, n.y)
	var wire := Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), z * (Octagon.APOTHEM - spot.dot(n)) + Vector3(spot.x, 0.0, spot.y))
	var q := {"ankle_up": p.get("ankle_up", 0.08)}
	var back: float = deg_to_rad(lerpf(FENCE_LEAN[0], FENCE_LEAN[1], up))
	var rocks: float = sin(up * PI * 4.0) * 0.05 * (1.0 - up)  # He rocks from side to side as each foot comes in.
	q.pelvis = wire.basis * Basis(Vector3.BACK, rocks) * Basis(Vector3.RIGHT, back * 0.5)
	q.chest = wire.basis * Basis(Vector3.BACK, rocks * 0.5) * Basis(Vector3.RIGHT, back)
	q.neck = wire.basis * Basis(Vector3.RIGHT, -0.15)
	q.head = wire.basis * Basis(Vector3.RIGHT, lerpf(-0.42, -0.2, up))
	var high: float = lerpf(FENCE_SEAT, body.rest_of("Hips").origin.y * 0.93, up)
	q.pelvis_at = wire * Vector3(rocks * 0.5, high, -lerpf(FENCE_HIPS[0], FENCE_HIPS[1], smoothstep(0.0, 0.6, up)))
	body.pose_trunk(q)
	for side: String in ["l", "r"]:
		var across: float = -1.0 if side == "l" else 1.0
		var long: String = "Left" if side == "l" else "Right"
		var steps: float = smoothstep(0.1, 0.35, up) if side == "r" else smoothstep(0.45, 0.7, up)
		var ankle := Vector3(across * 0.17, body.rest_of(long + "Foot").origin.y + sin(PI * steps) * 0.07, -lerpf(FENCE_FEET[0], FENCE_FEET[1], steps))
		q["ankle_" + side] = wire * ankle
		q["foot_" + side] = wire.basis * Basis(Vector3.UP, -across * 0.2)
		q["hip_" + side] = body.joint_at(long + "UpLeg")
		q["knee_" + side] = Vector3(q["hip_" + side]).lerp(q["ankle_" + side], 0.5) + wire.basis * Vector3(across * 0.06, 0.1, -0.2)
		var shoulder: Vector3 = body.joint_at(long + "Arm")
		var hand: Vector3 = wire * Vector3(across * FENCE_HAND, high + lerpf(0.06, 0.02, up), -0.07)
		q["shoulder_" + side] = shoulder
		q["wrist_" + side] = hand
		q["elbow_" + side] = shoulder.lerp(hand, 0.5) + wire.basis * Vector3(across * 0.16, 0.02, -0.06)
	return GroundMotion.mixed(p, q, amount)


## Getting up off the ground (ScramblePair's moves): where `body` is now, for `pose_up`.
static func up_from(move: String, body: SkinnedBody) -> Transform3D:
	var at: Vector3 = body.hips_at()
	if UPS[move].get("kneeling", false):
		return _frame(at, body.hips_back())
	return _frame(at, (body.joint_at("LeftArm") + body.joint_at("RightArm")) / 2.0 - at)


## Poses `body` `share` of the way up, from `lies` (up_from) to stood in `own`.
static func pose_up(body: SkinnedBody, move: String, share: float, lies: Transform3D, own: Transform3D, flipped: bool) -> void:
	var p: Dictionary = _up(body, UPS[move], share, lies, own, flipped)
	var recorded: MotionMove = MotionMove.named(UPS[move].move)
	recorded.fit_arms(body, p, recorded.grown([body] as Array[SkinnedBody]))
	body.follow_joints(p)


static func _at(move: MotionMove, time: float, stand: Transform3D, grown: float, flipped: bool) -> Dictionary:
	var p: Dictionary = move.pose(0, time, stand, grown)
	return StandingMotion.mirrored(p, stand) if flipped else p


## Where the recorded man stands at `time`, in his own room: between his feet, facing -Z.
static func _stood(move: MotionMove, time: float, grown: float, flipped: bool) -> Transform3D:
	var p: Dictionary = _at(move, time, Transform3D.IDENTITY, grown, flipped)
	return _frame((Vector3(p.ankle_l) + Vector3(p.ankle_r)) / 2.0, Basis(p.pelvis).z)


## Where a man lies: under his hips, his head toward +Z.
static func _lies(p: Dictionary) -> Transform3D:
	return _frame(p.pelvis_at, (Vector3(p.shoulder_l) + Vector3(p.shoulder_r)) / 2.0 - Vector3(p.pelvis_at))


## Where a man on his knees is: under his hips, facing -Z.
static func _faces(p: Dictionary) -> Transform3D:
	return _frame(p.pelvis_at, Basis(p.pelvis).z)


static func _frame(at: Vector3, back: Vector3) -> Transform3D:
	var z: Vector3 = (back * Vector3(1, 0, 1)).normalized()
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), at * Vector3(1, 0, 1))


## The second of the recording `share` of the way along `path`.
static func _along(path: Array, share: float) -> float:
	for k in range(1, path.size()):
		if share <= float(path[k][0]):
			return lerpf(path[k - 1][1], path[k][1], inverse_lerp(path[k - 1][0], path[k][0], share))
	return float(path[path.size() - 1][1])
