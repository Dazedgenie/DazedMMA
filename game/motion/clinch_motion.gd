class_name ClinchMotion
extends RefCounted
## The clinch from recordings (D614): the two men's trunks and legs from a recorded pair (MotionMove) for each way they
## are tied up, with their hands where the fight's grips put them (ClinchPair's own places, on the bodies as they
## stand), the drive to the fence walked by how far it has gone, and the knee and the elbow thrown by a recorded pair.
## The fight screen still poses the rig, which is what it goes back to. Presentation only.
##
## A recording's first man is ClinchPair's "a" (the one driving it), on the pair frame's +Z side.

## Each way of being tied up (ClinchPair's kind): the recording and the seconds of it gone to and fro over. `back`: the
## other man stands this much more upright (degrees) than the recorded one; held on the fence he's against the wire.
const HOLDS := {
	"tie": {"move": "clinch_turn", "from": 2.05, "to": 2.35},
	"lock": {"move": "clinch_turn", "from": 1.9, "to": 2.25},
	"collar": {"move": "clinch_knee", "from": 0.0, "to": 0.4},
	"fence": {"move": "fence_drive", "from": 0.0, "to": 0.7, "back": 16.0},
}
const HOLD_RATE: float = 0.6
## The drive: the recording, the second it sets off, the second by which he has gone `gone` metres, and the whole strides
## after that it goes round over (they meet up, one stride on).
const DRIVE := {"move": "fence_drive", "from": 1.0, "loop_from": 2.13, "loop_to": 2.93}
## The knee and the elbow: the recording, a calm second, and the ones it sets off, is drawn back, lands and is over.
const STRIKES := {
	"knee": {"move": "clinch_knee", "from": 0.62, "cocked": 1.15, "lands": 1.36, "over": 2.0},
	"elbow": {"move": "clinch_elbow", "from": 0.62, "cocked": 1.1, "lands": 1.2, "over": 1.8},
}
## The short punches: what they're at, where the fist is drawn back to from his shoulder and the way it swings out on the
## way (both in his chest's frame, x out to the striking side).
const PUNCHES := {
	"short_hook": {"to": "chin", "cocked": Vector3(0.14, -0.1, -0.1), "swing": Vector3(0.22, 0.0, -0.05), "elbow": Vector3(1.0, 0.1, 0.1)},
	"short_uppercut": {"to": "chin", "cocked": Vector3(0.02, -0.34, -0.12), "swing": Vector3(0.0, -0.12, -0.14), "elbow": Vector3(0.3, -1.0, 0.3)},
	"short_body_hook": {"to": "waist", "cocked": Vector3(0.12, -0.3, 0.02), "swing": Vector3(0.22, 0.0, 0.0), "elbow": Vector3(1.0, -0.2, 0.3)},
}
## How far his shoulders turn into a short punch (degrees), and how far from what it hits his wrist stops (metres).
const TURN_IN: float = 24.0
const FIST_OFF: float = 0.13
## How far the man held on the fence has his hips off the wire (metres).
const ON_WIRE: float = 0.2
const WIRE_RISE: float = 0.11


static func holds(kind: String) -> bool:
	return FighterFigure.RECORDED and (HOLDS.has(kind) or kind == "drive")


## Poses `figures`' bodies for `built` (ClinchPair.build) in `frame` (+Z toward red), `clock` seconds into the clinch.
## `travel`: metres a drive has gone. `hits`: each man's strike, red's first, {action, letter, stage, share} or {}.
static func pose(red: SkinnedBody, blue: SkinnedBody, built: Dictionary, frame: Transform3D, clock: float, travel: float, hits: Array[Dictionary]) -> void:
	var flip: bool = bool(built.flip)
	var bodies: Array[SkinnedBody] = [red, blue]
	var hit: Array[Dictionary] = hits.duplicate()
	if flip:
		bodies.reverse()
		hit.reverse()
	var way: Transform3D = Transform3D(frame.basis * Basis(Vector3.UP, PI), frame.origin) if flip else frame
	var kind: String = built.kind
	var men: Array[Dictionary]
	var swinging: int = -1
	for i in 2:
		if not hit[i].is_empty() and STRIKES.has(hit[i].action):
			swinging = i
	if swinging >= 0:
		men = _strike_pair(bodies, kind, way, swinging, hit[swinging])
	elif kind == "drive":
		men = _drive(bodies, way, travel)
	else:
		men = _hold(bodies, kind, way, clock)
	if kind == "fence":
		_on_the_wire(men[1], built.pair.b, way)
	# A man turning to get off the fence, or with his head posted back.
	if kind == "fence" and swinging < 0:
		GroundMotion._tip(men[1], Vector3.UP, deg_to_rad(float(built.pair.b.turn) - 180.0), 0.5)
	GroundMotion.part_heads(bodies, men)
	for i in 2:
		bodies[i].follow_joints(men[i])
	for i in 2:
		if not hit[i].is_empty() and PUNCHES.has(hit[i].action):
			_punch(bodies, men, i, hit[i])
			bodies[i].follow_joints(men[i])
	for i in 2:
		var spec: Dictionary = built.pair["ab"[i]]
		for side: String in ["l", "r"]:
			if not hit[i].is_empty() and hit[i].action != "knee" and hit[i].letter == side:
				continue
			if spec.has("hand_" + side):
				_hand(bodies, men, i, side, spec["hand_" + side], way)


static func _hold(bodies: Array[SkinnedBody], kind: String, way: Transform3D, clock: float) -> Array[Dictionary]:
	var h: Dictionary = HOLDS[kind]
	var move: MotionMove = MotionMove.named(h.move)
	var grown: float = move.grown(bodies)
	var time: float = float(h.from) + pingpong(clock * HOLD_RATE, float(h.to) - float(h.from))
	var stand: Transform3D = _stand(move, h.from, way, grown, false, kind == "fence")
	var men: Array[Dictionary] = GroundMotion.both(move, 0, time, stand, grown, false)
	GroundMotion.plant(men, GroundMotion.both(move, 0, h.from, stand, grown, false))
	if h.has("back"):
		GroundMotion._lean(men[1], -float(h.back), 0.3)
	for i in 2:
		GroundMotion._lean(men[i], sin(clock * GroundMotion.BREATH_SPEED + i * 1.4) * 1.3, 0.0)
	return men


## The man held on the fence stands with his feet where ClinchPair has them, under him: the recorded man's are braced out
## behind him, which would hold him a step off the wire.
static func _on_the_wire(p: Dictionary, spec: Dictionary, way: Transform3D) -> void:
	for key: String in MotionMove.PLACES:
		p[key] = Vector3(p[key]) + Vector3.UP * WIRE_RISE
	for side: String in ["l", "r"]:
		var at: Array = spec["foot_" + side].at
		var ankle: Vector3 = way * Vector3(at[0], 0.0, at[2])
		ankle.y = p.ankle_up
		var out: float = -1.0 if side == "l" else 1.0
		p["ankle_" + side] = ankle
		p["foot_" + side] = way.basis.orthonormalized() * Basis(Vector3.UP, PI - out * 0.35)
		p["knee_" + side] = Vector3(p["hip_" + side]).lerp(ankle, 0.5) + Basis(p["foot_" + side]) * Vector3.FORWARD * 0.12


static func _drive(bodies: Array[SkinnedBody], way: Transform3D, travel: float) -> Array[Dictionary]:
	var move: MotionMove = MotionMove.named(DRIVE.move)
	var grown: float = move.grown(bodies)
	var gone: float = travel / grown
	var start: float = PairMotion._hips(move, 0, DRIVE.from).z
	var first: float = start - PairMotion._hips(move, 0, DRIVE.loop_from).z
	var stride: float = PairMotion._hips(move, 0, DRIVE.loop_from).z - PairMotion._hips(move, 0, DRIVE.loop_to).z
	if gone > first:
		gone = first + fposmod(gone - first, stride)
	var time: float = DRIVE.from
	while time < float(DRIVE.loop_to) and start - PairMotion._hips(move, 0, time).z < gone:
		time += 0.5 / move.fps
	return GroundMotion.both(move, 0, time, _stand(move, time, way, grown, false, false), grown, false)


## The knee or the elbow: the recorded pair with the man throwing it as its first man.
static func _strike_pair(bodies: Array[SkinnedBody], kind: String, way: Transform3D, by: int, hit: Dictionary) -> Array[Dictionary]:
	var cut: Dictionary = STRIKES[hit.action]
	var move: MotionMove = MotionMove.named(cut.move)
	var grown: float = move.grown(bodies)
	var time: float = lerpf(cut.lands, cut.over, hit.share)
	var lands: float = 1.0 - float(hit.share)
	if int(hit.stage) == 0:
		time = lerpf(cut.from, cut.cocked, hit.share)
		lands = 0.0
	elif int(hit.stage) == 1:
		time = lerpf(cut.cocked, cut.lands, hit.share)
		lands = hit.share
	var flipped: bool = hit.letter == "l"
	var facing: Transform3D = way if by == 0 else Transform3D(way.basis * Basis(Vector3.UP, PI), way.origin)
	var stand: Transform3D = _stand(move, cut.from, facing, grown, flipped, false)
	if kind == "fence":  # The man on the wire stays on it.
		var held: int = 1 if by == 0 else 0
		var at: Vector3 = stand * (PairMotion._hips(move, held, cut.from, flipped) * grown)
		var want: Vector3 = way * Vector3(0.0, 0.0, ON_WIRE - ClinchPair.FENCE_Z)
		stand.origin += want - at
	var men: Array[Dictionary] = GroundMotion.both(move, 0, time, stand, grown, flipped)
	if hit.action == "elbow":
		bodies[1 - by].pose_trunk(men[1])
		bodies[by].pose_trunk(men[0])
		var head: Vector3 = point(bodies[1 - by], men[1], "head", Vector3(0, 0, -0.1))
		men[0]["joint_strike_arm_" + String(hit.letter)] = {"target": head, "fold": Basis(men[0].chest) * Vector3(0.0, 0.3, 0.6),
			"weight": lands, "shoulder_reach": true}
	if by == 1:
		men.reverse()
	return men


## A short punch put on the man's pose: his shoulders turn into it, and his fist goes from drawn back to the target.
static func _punch(bodies: Array[SkinnedBody], men: Array[Dictionary], by: int, hit: Dictionary) -> void:
	var cut: Dictionary = PUNCHES[hit.action]
	var side: String = hit.letter
	var out: float = -1.0 if side == "l" else 1.0
	var share: float = hit.share
	var drawn: float = share if int(hit.stage) == 0 else (1.0 if int(hit.stage) == 1 else 1.0 - share)
	var lands: float = 0.0 if int(hit.stage) == 0 else (share if int(hit.stage) == 1 else 1.0 - share)
	var p: Dictionary = men[by].duplicate()
	var target: Vector3 = point(bodies[1 - by], men[1 - by], "chin" if String(cut.to) == "chin" else "waist_" + side, Vector3.ZERO)
	GroundMotion._tip(p, Vector3.UP, deg_to_rad(TURN_IN * out * (lands * 1.5 - drawn * 0.5)), 0.3)
	var own: Dictionary = bodies[by].measure()
	GroundMotion._lean_to(bodies[by], p, side, target, float(own.upper_arm) + float(own.forearm) + FIST_OFF, lands)
	var shoulder: Vector3 = bodies[by].joint_at("LeftArm" if side == "l" else "RightArm")
	var chest: Basis = p.chest
	var mirror := Vector3(out, 1.0, 1.0)
	var cocked: Vector3 = shoulder + chest * (Vector3(cut.cocked) * mirror)
	var there: Vector3 = target + (shoulder - target).normalized() * FIST_OFF
	var fist: Vector3 = Vector3(p["wrist_" + side]).lerp(cocked, drawn)
	fist = fist.lerp(there, lands) + chest * (Vector3(cut.swing) * mirror) * sin(lands * PI) * 0.7
	p["shoulder_" + side] = shoulder
	p["wrist_" + side] = fist
	p["elbow_" + side] = shoulder.lerp(fist, 0.5) + chest * (Vector3(cut.elbow) * mirror).normalized() * 0.16
	men[by] = p


## Where the recording stands: the middle of the two over the pair frame's, or the man on the fence on its wire.
static func _stand(move: MotionMove, time: float, way: Transform3D, grown: float, flipped: bool, wired: bool) -> Transform3D:
	var turn: Basis = way.basis.orthonormalized()
	var a: Vector3 = PairMotion._hips(move, 0, time, flipped) * grown
	var b: Vector3 = PairMotion._hips(move, 1, time, flipped) * grown
	if wired:
		return Transform3D(turn, way * Vector3(0.0, 0.0, ON_WIRE - ClinchPair.FENCE_Z) - turn * b)
	return Transform3D(turn, way.origin - turn * ((a + b) / 2.0))


## Puts man `i`'s `side` hand where `spec` (ClinchPair.hand) says, its elbow toward the spec's pole.
static func _hand(bodies: Array[SkinnedBody], men: Array[Dictionary], i: int, side: String, spec: Dictionary, way: Transform3D) -> void:
	var at: Vector3
	if spec.has("at"):
		at = way * Vector3(spec.at[0], spec.at[1], spec.at[2])
	elif spec.has("to"):
		var on: int = 0 if String(spec.to).begins_with("a.") else 1
		var off: Array = spec.get("off", [0, 0, 0])
		at = point(bodies[on], men[on], String(spec.to).get_slice(".", 1), Vector3(off[0], off[1], off[2]))
	else:
		return
	var pole: Array = spec.get("pole", [0.0, -1.0, 0.0])
	GroundMotion._reach(bodies[i], men[i], side, at, Basis(men[i].chest) * Vector3(pole[0], pole[1], pole[2]))


## The rig's named point (FighterRig.POINTS, and "upper_l"/"upper_r" half way down his arm) on `body`, posed by `p`, with
## `off` in that part of him.
static func point(body: SkinnedBody, p: Dictionary, name: String, off: Vector3) -> Vector3:
	if name.begins_with("upper_") or name.begins_with("shoulder_"):
		var long: String = "Left" if name.ends_with("_l") else "Right"
		var arm: Vector3 = body.joint_at(long + "Arm")
		return (arm if name.begins_with("shoulder_") else arm.lerp(body.joint_at(long + "ForeArm"), 0.5)) + Basis(p.chest) * off
	var at: Array = FighterRig.POINTS[name]
	var local: Vector3 = Vector3(at[1]) + off
	match String(at[0]):
		"chest":
			var shoulders: Vector3 = (body.joint_at("LeftArm") + body.joint_at("RightArm")) / 2.0
			return shoulders + Basis(p.chest) * (local - Vector3(0.0, 0.33, 0.0))
		"pelvis":
			return Vector3(p.pelvis_at) + Basis(p.pelvis) * local
		"neck":
			return body.joint_at("Neck") + Basis(p.neck) * local
	return body.joint_at("Head") + Basis(p.head) * (local + Vector3(0.0, 0.07, 0.0))
