class_name MotionMove
extends RefCounted
## A move for one man or two, as joints in a shared room (D610): what tools/motion/booca.py writes to
## game/motion/moves/. Each picture holds, for each man, his hips, the turns of his pelvis, chest, neck, head and feet,
## and where his shoulders, elbows, wrists, hips, knees and ankles are, in metres on the recorded man's own skeleton.
## `put_on` scales a picture to the bodies playing it and poses them. Two men share one scale, so a hand on the other
## man's leg stays on it. Presentation only.

const DIR := "res://game/motion/moves/"
## Where a guard hand's wrist goes, from his head (out to its own side, up, and back), when throwing the other hand
## would swing it behind him (metres, D624).
const GUARD := Vector3(0.11, -0.06, -0.12)
const TURNS: Array[String] = ["pelvis", "chest", "neck", "head", "foot_l", "foot_r"]
const PLACES: Array[String] = ["pelvis_at", "shoulder_l", "elbow_l", "wrist_l", "hip_l", "knee_l", "ankle_l",
	"shoulder_r", "elbow_r", "wrist_r", "hip_r", "knee_r", "ankle_r"]

static var _loaded := {}

var fps: float = 30.0
var pictures: int = 0
var loops: bool = false
## A walk on the spot: how far (metres, at the recorded size) once through it takes him.
var stride: float = 0.0
## The recorded man's own sizes: hip height, ankle height, arm and leg.
var size := {}
## For each man, each joint's track.
var men: Array[Dictionary] = []


static func named(id: String) -> MotionMove:
	if not _loaded.has(id):
		var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + id + ".json"))
		var move := MotionMove.new()
		move.fps = float(got.fps)
		move.pictures = int(got.pictures)
		move.loops = bool(got.loop)
		move.size = got.size
		move.stride = float(got.get("stride", 0.0))
		for man: Dictionary in got.men:
			var tracks := {}
			for key: String in PLACES:
				var places := PackedVector3Array()
				for v: Array in man[key]:
					places.append(Vector3(v[0], v[1], v[2]))
				tracks[key] = places
			for key: String in TURNS:
				var turns: Array[Quaternion] = []
				for v: Array in man[key]:
					turns.append(Quaternion(v[0], v[1], v[2], v[3]).normalized())
				tracks[key] = turns
			move.men.append(tracks)
		_loaded[id] = move
	return _loaded[id]


func seconds() -> float:
	return float(pictures - 1) / fps


## Man `who` at `time` seconds, for SkinnedBody.follow_joints: in the room `frame`, `grown` times the recorded size.
func pose(who: int, time: float, frame: Transform3D, grown: float) -> Dictionary:
	var at: float = time * fps
	at = fposmod(at, float(pictures)) if loops else clampf(at, 0.0, float(pictures - 1))
	var a: int = int(at) % pictures
	var b: int = (a + 1) % pictures if loops else mini(a + 1, pictures - 1)
	var share: float = at - floorf(at)
	var out := {"ankle_up": float(size.ankle) * grown}
	for key: String in PLACES:
		var places: PackedVector3Array = men[who][key]
		out[key] = frame * (places[a].lerp(places[b], share) * grown)
	for key: String in TURNS:
		var turns: Array[Quaternion] = men[who][key]
		out[key] = frame.basis * Basis(turns[a].slerp(turns[b], share))
	return out


## How much bigger `bodies` are than the recorded man, by their legs (the middle of the two for a pair).
func grown(bodies: Array[SkinnedBody]) -> float:
	var out: float = 0.0
	for body: SkinnedBody in bodies:
		out += body.hip_middle().y / float(size.hips) / bodies.size()
	return out


## Poses `bodies` at `time` seconds of the move, its room standing at `frame` (its men face each other along z).
func put_on(bodies: Array[SkinnedBody], time: float, frame: Transform3D) -> void:
	var scale: float = grown(bodies)
	for i in bodies.size():
		var p: Dictionary = pose(i, time, frame, scale)
		if bodies.size() == 1:
			fit_arms(bodies[0], p, scale)
		bodies[i].follow_joints(p)


## A man on his own keeps the recorded bend of his arms in his own arms' length, from his own shoulders.
func fit_arms(body: SkinnedBody, p: Dictionary, scale: float) -> void:
	body.pose_trunk(p)
	var own: Dictionary = body.measure()
	var longer: float = (float(own.upper_arm) + float(own.forearm)) / (float(size.arm) * scale)
	for side: String in ["l", "r"]:
		var from: Vector3 = p["shoulder_" + side]
		var shoulder: Vector3 = body.joint_at(("Left" if side == "l" else "Right") + "Arm")
		for joint: String in ["elbow_", "wrist_"]:
			p[joint + side] = shoulder + (Vector3(p[joint + side]) - from) * longer
		p["shoulder_" + side] = shoulder


## A strike of a man on his own, thrown from the stance he's in (`stance`, joints in the world): his trunk, and the arms
## in `arms` ("l", "r"), do what they did in the recording at `time`, `share` of the way; his hips and feet go as far
## from where they stand as the recorded man's went from where he stood at `begin`. So one recording serves every stance,
## and his feet stay where they are planted. A leg in `legs` is thrown like an arm: as it was from his hip.
func from_stance(body: SkinnedBody, stance: Dictionary, stand: Transform3D, time: float, begin: float, share: float, arms: Array[String], legs: Array[String] = []) -> Dictionary:
	var scale: float = grown([body])
	var now: Dictionary = pose(0, time, stand, scale)
	var was: Dictionary = pose(0, begin, stand, scale)
	var out: Dictionary = stance.duplicate()
	for key: String in ["pelvis", "chest", "neck", "head"]:
		out[key] = Basis(Quaternion(Basis(stance[key])).slerp(Quaternion(Basis(now[key])), share))
	out.pelvis_at = Vector3(stance.pelvis_at) + (Vector3(now.pelvis_at) - Vector3(was.pelvis_at)) * share
	body.pose_trunk(out)
	var head: Vector3 = body.joint_at("Head")
	var own: Dictionary = body.measure()
	var longer: float = (float(own.upper_arm) + float(own.forearm)) / (float(size.arm) * scale)
	for side: String in ["l", "r"]:
		var long: String = "Left" if side == "l" else "Right"
		var shoulder: Vector3 = body.joint_at(long + "Arm")
		for joint: String in ["elbow_", "wrist_"]:
			var held: Vector3 = Vector3(stance[joint + side]) - Vector3(stance["shoulder_" + side])
			var thrown: Vector3 = (Vector3(now[joint + side]) - Vector3(now["shoulder_" + side])) * longer
			out[joint + side] = shoulder + held.lerp(thrown, share if arms.has(side) else 0.0)
		var kept: float = smoothstep(0.0, 0.3, share) * (smoothstep(1.0, 0.6, share) if arms.has(side) else 1.0)
		if kept > 0.0:
			# A hand that isn't thrown, or is on its way back, swings with the shoulder, but not off behind his head: it
			# stays by his face (D624).
			var at: Vector3 = stand.basis.inverse() * (Vector3(out["wrist_" + side]) - head)
			var guard := Vector3(GUARD.x * (-1.0 if side == "l" else 1.0), GUARD.y, GUARD.z)
			var back: float = smoothstep(GUARD.z * 1.5, GUARD.z * 0.5, at.z) * kept
			var by: Vector3 = stand.basis * (guard - at) * back
			out["wrist_" + side] = Vector3(out["wrist_" + side]) + by
			out["elbow_" + side] = Vector3(out["elbow_" + side]) + by * 0.5
		out["shoulder_" + side] = shoulder
		var hip: Vector3 = body.joint_at(long + "UpLeg")
		var went: Vector3 = Vector3(now["ankle_" + side]) - Vector3(was["ankle_" + side])
		out["ankle_" + side] = Vector3(stance["ankle_" + side]) + went * share
		if legs.has(side):
			var leg: float = (float(own.thigh) + float(own.shin)) / (float(size.leg) * scale)
			var held: Vector3 = Vector3(stance["ankle_" + side]) - hip
			var thrown: Vector3 = (Vector3(now["ankle_" + side]) - Vector3(now["hip_" + side])) * leg
			out["ankle_" + side] = hip + held.lerp(thrown, share)
			out["foot_" + side] = Basis(Quaternion(Basis(stance["foot_" + side])).slerp(Quaternion(Basis(now["foot_" + side])), share))
			out["hip_" + side] = hip
			out["knee_" + side] = hip + (Vector3(stance["knee_" + side]) - Vector3(stance["hip_" + side])).lerp(
				(Vector3(now["knee_" + side]) - Vector3(now["hip_" + side])) * leg, share)
			continue
		var turned := Basis(now["foot_" + side]) * Basis(was["foot_" + side]).inverse()
		out["foot_" + side] = Basis(Quaternion.IDENTITY.slerp(Quaternion(turned), share)) * Basis(stance["foot_" + side])
		var ahead: Vector3 = Basis(out["foot_" + side]) * Vector3.FORWARD * Vector3(1, 0, 1) + Basis(out.pelvis) * Vector3.FORWARD
		out["hip_" + side] = hip
		out["knee_" + side] = hip.lerp(out["ankle_" + side], 0.5) + ahead * 0.15
	return out
