class_name MotionTakes
extends RefCounted
## Recorded motion (D610): real boxers' stances and strikes, cut out of studio recordings into pictures any body can
## take up, and the posing of a SkinnedBody straight from one. Nothing is posed by hand on top: the trunk, arms and
## feet are where the recorded man had them, in this body's own sizes.
##
## The file (`takes.json`) is 30 pictures a second. A picture is 45 numbers, measured in the man's own hip height and
## arm length, for a man who leads with his left and faces -Z: the hips' place (3), the turns of the hips, spine, chest,
## neck and head (4 each), then for the left and the right arm where the fist is from the shoulder (3) and which way the
## elbow points (3), and for the left and the right foot where its ball is (x, height, z), the way it points and how far
## the heel is up. Presentation only.

const FILE := "res://game/motion/takes.json"
const TURNS: int = 3
const ARMS: int = 23
const FEET: int = 35
const SIZE: int = 45
## From the wrist to the middle of the fist (metres), as the recordings were measured.
const FIST: float = 0.08
const SIDES: Array[String] = ["l", "r"]

static var _takes := {}
static var fps: float = 30.0


static func take(id: String) -> Dictionary:
	if _takes.is_empty():
		var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		fps = float(got.fps)
		for key: String in got.takes:
			var t: Dictionary = got.takes[key]
			var rows: Array[PackedFloat32Array] = []
			for row: Array in t.rows:
				rows.append(PackedFloat32Array(row))
			_takes[key] = {"rows": rows, "loop": bool(t.loop), "drawn": float(t.get("drawn", 0.0)), "hit": float(t.get("hit", 0.0))}
	return _takes[id]


## The picture `at` pictures into the take, between two if need be; a stance goes round.
static func picture(id: String, at: float) -> PackedFloat32Array:
	var t: Dictionary = take(id)
	var rows: Array[PackedFloat32Array] = t.rows
	if t.loop:
		at = fposmod(at, float(rows.size()))
		return between(rows[int(at) % rows.size()], rows[(int(at) + 1) % rows.size()], at - floorf(at))
	at = clampf(at, 0.0, float(rows.size() - 1))
	return between(rows[int(at)], rows[mini(int(at) + 1, rows.size() - 1)], at - floorf(at))


static func between(a: PackedFloat32Array, b: PackedFloat32Array, share: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = a.duplicate()
	for i in SIZE:
		out[i] = lerpf(a[i], b[i], share)
	for i in range(TURNS, ARMS, 4):
		var q: Quaternion = _turn(a, i).slerp(_turn(b, i), share)
		out[i] = q.x
		out[i + 1] = q.y
		out[i + 2] = q.z
		out[i + 3] = q.w
	return out


## Puts `body` in picture `p`, standing at `stand` (its ground point, facing its -Z). `fist_to` moves a fist ("l" or
## "r") by that much in the world, for a punch that has to land on a man of another height.
static func put_on(body: SkinnedBody, p: PackedFloat32Array, stand: Transform3D, fist_to: Dictionary = {}) -> void:
	body.follow_joints(pose_for(body, p, stand, fist_to))


## The same picture as joints in the world (SkinnedBody.follow_joints), for a strike to be thrown from (MotionMove).
static func pose_for(body: SkinnedBody, p: PackedFloat32Array, stand: Transform3D, fist_to: Dictionary = {}) -> Dictionary:
	var size: Dictionary = body.measure()
	var hips_rest: Transform3D = body.rest_of("Hips")
	var hips: float = hips_rest.origin.y
	var way: Basis = stand.basis
	var pose := {
		"pelvis": way * Basis(_turn(p, TURNS)),
		"chest": way * Basis(_turn(p, TURNS + 8)),
		"neck": way * Basis(_turn(p, TURNS + 12)),
		"head": way * Basis(_turn(p, TURNS + 16)),
	}
	pose.pelvis_at = stand * (Vector3(p[0], p[1], p[2]) * hips) + Basis(pose.pelvis) * (body.hip_middle() - hips_rest.origin)
	# The shoulders are where the body's own trunk puts them, so the trunk goes first.
	body.pose_trunk(pose)
	for i in 2:
		var side: String = SIDES[i]
		var long: String = "Left" if side == "l" else "Right"
		var o: int = ARMS + i * 6
		var shoulder: Vector3 = body.joint_at(long + "Arm")
		var arm: float = float(size.upper_arm) + float(size.forearm)
		var fist: Vector3 = way * Vector3(p[o], p[o + 1], p[o + 2]) * (arm + FIST)
		var wrist: Vector3 = shoulder + fist * arm / (arm + FIST) + Vector3(fist_to.get(side, Vector3.ZERO))
		pose["shoulder_" + side] = shoulder
		pose["wrist_" + side] = wrist
		pose["elbow_" + side] = shoulder.lerp(wrist, 0.5) + way * Vector3(p[o + 3], p[o + 4], p[o + 5]) * 0.2
		o = FEET + i * 5
		var foot: Basis = Basis(Vector3.UP, p[o + 3]) * Basis(Vector3.RIGHT, -p[o + 4])
		var ankle_rest: Vector3 = body.rest_of(long + "Foot").origin
		var toe_rest: Vector3 = body.rest_of(long + "ToeBase").origin
		var ball: Vector3 = Vector3(p[o], p[o + 1], p[o + 2]) * hips + Vector3.UP * toe_rest.y
		pose["foot_" + side] = way * foot
		pose["ankle_" + side] = stand * (ball - foot * (toe_rest - ankle_rest))
		pose["hip_" + side] = body.joint_at(long + "UpLeg")
		# Knees go the way between the hips and the toes.
		var ahead: Vector3 = (way * foot * Vector3.FORWARD * Vector3(1, 0, 1)).normalized() + Basis(pose.pelvis) * Vector3.FORWARD
		pose["knee_" + side] = Vector3(pose["hip_" + side]).lerp(pose["ankle_" + side], 0.5) + ahead * 0.15
	return pose


static func _turn(p: PackedFloat32Array, i: int) -> Quaternion:
	return Quaternion(p[i], p[i + 1], p[i + 2], p[i + 3]).normalized()
