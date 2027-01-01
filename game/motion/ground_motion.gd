class_name GroundMotion
extends RefCounted
## The ground from recordings (D613): the positions held, the moves from one to the next, ground and pound and the
## submissions, each from a recorded pair (MotionMove) instead of the rig's poses. The fight screen still works the rig's
## poses out, which is where the two are, how long a move takes and what it goes back to; what has a recording is drawn
## over them. What has none (half guard, the crucifix, the guillotine, the heel hook, the armbar from the guard) stays on the rig. Presentation only.
##
## A recording is laid out with the man underneath's head toward its +Z and his hips at its middle; the ground frame
## (ArenaView.ground_frame) has his feet toward +Z, so a recording stands in it turned round.

## Each position held: the recording, the calm seconds of it gone to and fro over, and which of its two men is on top.
## `chin`: how far the man on top lifts his head (degrees), where the recorded one has his in the other man's chest.
const HOLDS := {
	"full_guard": {"move": "ground_punches", "from": 3.1, "to": 3.9, "top": 0},
	"mount": {"move": "bridge", "from": 0.0, "to": 0.35, "top": 1},
	"side_control": {"move": "guard_pass", "from": 3.4, "to": 4.0, "top": 0, "chin": 40.0},
	"back_control": {"move": "rear_choke", "from": 0.0, "to": 0.9, "top": 0},
}
## How fast a hold is gone over, in the recording's seconds a second.
const HOLD_RATE: float = 0.35
## Breathing and shifting his weight while they hold it: degrees of lean, the man on top's and the other's, and how fast.
const BREATH: Array[float] = [2.2, 1.8]
const BREATH_SPEED: float = 2.3
## The moves from one position to the next, by "before>after" and, when the man underneath comes up on top, "!": the
## recording, its seconds, and which of its men is on top before.
const ROLLS := {
	"full_guard>mount!": {"move": "scissor_sweep", "from": 0.8, "to": 3.3, "top": 1},
	"full_guard>full_guard!": {"move": "scissor_sweep", "from": 0.8, "to": 3.3, "top": 1},
	"full_guard>side_control!": {"move": "scissor_sweep", "from": 0.8, "to": 3.3, "top": 1},
	"mount>full_guard!": {"move": "bridge", "from": 0.7, "to": 2.7, "top": 1},
	"full_guard>side_control": {"move": "guard_pass", "from": 1.5, "to": 3.5, "top": 0, "ends": "side_control"},
}
## The submissions, by SubmissionPair's TAPS key: the recording, its seconds loose and tight, which of its men has the
## hold, and for one on the ground which is underneath.
const SUBS := {
	"triangle": {"move": "triangle", "loose": 0.4, "tight": 2.6, "by": 0, "bottom": 0},
	"armbar_mount": {"move": "armbar", "loose": 0.4, "tight": 2.9, "by": 0, "bottom": 1},
	"rear_naked_choke": {"move": "rear_choke", "loose": 0.4, "tight": 2.6, "by": 0, "bottom": 1},
	"arm_triangle": {"move": "side_hold", "loose": 0.5, "tight": 3.0, "by": 0, "bottom": 1},
	"arm_triangle_mount": {"move": "side_hold", "loose": 0.5, "tight": 3.0, "by": 0, "bottom": 1},
	"ankle_lock": {"move": "ankle_lock", "loose": 0.3, "tight": 2.7, "by": 0},
	"kneebar": {"move": "kneebar", "loose": 0.3, "tight": 2.7, "by": 0},
}
## The moves where the man on top is beside the other, on the recording's own side: turned over for the other (`far`).
const SIDED: Array[String] = ["guard_pass", "armbar"]
## The same, recorded with him on the other side.
const SIDED_FAR: Array[String] = ["side_hold"]
## The struggle for a hold: how far either side of where it's got to it rocks (seconds of the recording), and how fast.
const SUB_ROCK: float = 0.12
const SUB_ROCK_SPEED: float = 1.9

## The ground punch, the man on top's right hand from the guard: seconds it starts, is cocked and lands, and a calm
## moment to measure the swing from, so it can be thrown from any position.
const SWING := {"move": "ground_punches", "calm": 3.3, "from": 0.35, "cocked": 0.95, "lands": 1.25}
## Where each strike lands (POINTS) and with what; `soft`: how much of the swing's wind-up it has.
const STRIKES := {
	"ground_punch": {"to": "face", "soft": 1.0},
	"hammerfist": {"to": "face", "soft": 1.0},
	"posture_bomb": {"to": "face", "soft": 1.0, "sit": 14.0},
	"ground_body_punch": {"to": "belly", "soft": 0.7},
	"ground_elbow": {"to": "face", "soft": 0.6, "elbow": true},
}
const BOTTOM_STRIKES := {
	"bottom_punch": {"to": "face"},
	"bottom_elbow": {"to": "face", "elbow": true},
}
## From the middle of what's hit to the wrist or the elbow hitting it (metres).
const FIST_OFF := {"face": 0.13, "belly": 0.14}
const FIST_ON_GLOVE: float = 0.16
const ELBOW_OFF: float = 0.07
## The most a man leans further in to reach what he's hitting (degrees), and the steps it's found in.
const REACH_MOST: float = 66.0
const REACH_STEP: float = 6.0
## How far apart the middles of their heads stay (metres).
const HEADS_APART: float = 0.27
## Posturing up, and a collar tie pulling him down, degrees off or onto his lean.
const POSTURE: float = 16.0
const COLLAR: float = 24.0

## Points on a man to hold: [joint or "pelvis", his part it turns with, offset].
const POINTS := {
	"head": ["Head", "head", Vector3(0, 0.1, -0.02)],
	"face": ["Head", "head", Vector3(0, 0.07, -0.08)],
	"nape": ["Neck", "neck", Vector3(0, 0.07, 0.08)],
	"neck": ["Neck", "neck", Vector3(0, 0.05, -0.05)],
	"sternum": ["Neck", "chest", Vector3(0, -0.2, -0.14)],
	"belly": ["pelvis", "pelvis", Vector3(0, 0.16, -0.12)],
	"back": ["Neck", "chest", Vector3(0, -0.15, 0.14)],
}


## True when position `where` is drawn from a recording.
static func holds(where: String) -> bool:
	return FighterFigure.RECORDED and HOLDS.has(where)


## The move from `before` to `after` if it's recorded, or {}; `turned` when the man underneath comes up on top.
static func roll(before: String, after: String, turned: bool) -> Dictionary:
	if not FighterFigure.RECORDED:
		return {}
	return ROLLS.get(before + ">" + after + ("!" if turned else ""), {})


static func sub(built: Dictionary) -> Dictionary:
	return SUBS.get(String(built.get("tap", "")), {}) if FighterFigure.RECORDED else {}


static func _turned_over(move: String, far: float) -> bool:
	return (SIDED.has(move) and far < 0.0) or (SIDED_FAR.has(move) and far > 0.0)


## Where a recording stands so its man `who` has his hips over `frame`'s middle at `time`, turned round to lie along it.
static func room(move: MotionMove, who: int, time: float, frame: Transform3D, grown: float, flipped: bool) -> Transform3D:
	var way: Basis = frame.basis.orthonormalized() * Basis(Vector3.UP, PI)
	return Transform3D(way, frame.origin - way * (PairMotion._hips(move, who, time, flipped) * grown))


## Both men (the man on top first) at `time` of a recording in `stand`.
static func both(move: MotionMove, top: int, time: float, stand: Transform3D, grown: float, flipped: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for who: int in [top, 1 - top]:
		var p: Dictionary = move.pose(who, time, stand, grown)
		out.append(StandingMotion.mirrored(p, stand) if flipped else p)
	return out


## Poses `bodies` (the man on top first) in position `where` in `frame`, `clock` seconds into it. `far`: the side of him
## the man on top is on in a side position. `grips`: ArenaView.ground_grips_now. `up`: he's posturing up.
## `hit`: a strike, {by: 0 top or 1 underneath, action, letter, stage, share} (ArenaView.strike_blend), or {}.
static func pose_hold(bodies: Array[SkinnedBody], where: String, frame: Transform3D, far: float, clock: float, grips: Dictionary, up: bool, hit: Dictionary) -> void:
	var h: Dictionary = HOLDS[where]
	var move: MotionMove = MotionMove.named(h.move)
	var grown: float = move.grown(bodies)
	var long: float = float(h.to) - float(h.from)
	var time: float = float(h.from) + pingpong(clock * HOLD_RATE, long)
	var flipped: bool = _turned_over(h.move, far)
	var stand: Transform3D = room(move, 1 - int(h.top), h.from, frame, grown, flipped)
	var men: Array[Dictionary] = both(move, h.top, time, stand, grown, flipped)
	plant(men, both(move, h.top, h.from, stand, grown, flipped))
	if h.has("chin"):
		_chin(men[0], h.chin)
	for i in 2:  # Together it's the whole weight shifting, so the two drift apart a little in time.
		_lean(men[i], sin(clock * BREATH_SPEED + i * 1.1) * BREATH[i] + sin(clock * 0.7 + i) * BREATH[i] * 0.6, 0.2)
	if bool(grips.get("collar", false)):
		_lean(men[0], COLLAR, 0.3)
	elif up:
		_lean(men[0], -POSTURE, 0.0)
	part_heads(bodies, men)
	var struck: bool = not hit.is_empty()
	var striker: int = int(hit.by) if struck else 0
	bodies[1 - striker].follow_joints(men[1 - striker])
	if struck and striker == 0:
		_swing(bodies, men, hit, bool(grips.get("cover", false)))
	elif struck:
		_hit_up(bodies, men, hit)
	else:
		bodies[0].follow_joints(men[0])
	_grip(bodies, men, where, grips, hit)


## Poses them on the way from one position to the next (`r`, one of ROLLS), `t` 0 to 1 through it: from `from`'s ground
## frame to `to`'s. `bodies`: the man on top before first.
static func pose_roll(bodies: Array[SkinnedBody], r: Dictionary, t: float, from: Transform3D, to: Transform3D, turned: bool, far: float) -> void:
	var move: MotionMove = MotionMove.named(r.move)
	var grown: float = move.grown(bodies)
	var top: int = r.top
	var flipped: bool = _turned_over(r.move, far)
	var starts: Transform3D = room(move, 1 - top, r.from, from, grown, flipped)
	var ends: Transform3D = room(move, top if turned else 1 - top, r.to, to, grown, flipped)
	var time: float = lerpf(r.from, r.to, t)
	# Turned to lie the way the fight has them round the middle of the two, so they roll on the spot.
	var middle: Vector3 = (PairMotion._hips(move, 0, time, flipped) + PairMotion._hips(move, 1, time, flipped)) * grown / 2.0
	var done: float = smoothstep(0.0, 1.0, t)
	var way := Basis(Quaternion(starts.basis).slerp(Quaternion(ends.basis), done))
	var stand := Transform3D(way, (starts * middle).lerp(ends * middle, done) - way * middle)
	var men: Array[Dictionary] = both(move, top, time, stand, grown, flipped)
	if HOLDS.has(r.get("ends", "")) and HOLDS[r.ends].has("chin"):
		_chin(men[0], float(HOLDS[r.ends].chin) * smoothstep(0.6, 1.0, t))
	part_heads(bodies, men)
	for i in 2:
		bodies[i].follow_joints(men[i])


## Poses a submission (`s`, one of SUBS) on `bodies` (the man with the hold first) at `danger` 0 to 100 in `frame`: the
## ground frame it was locked in, or between the two of them for a leg lock. `tap`: seconds into tapping, or -1.
static func pose_sub(bodies: Array[SkinnedBody], s: Dictionary, danger: float, clock: float, frame: Transform3D, far: float, tap: float) -> void:
	var move: MotionMove = MotionMove.named(s.move)
	var grown: float = move.grown(bodies)
	var by: int = s.by
	var flipped: bool = _turned_over(s.move, far)
	var time: float = lerpf(s.loose, s.tight, clampf(danger / 100.0, 0.0, 1.0))
	if tap < 0.0:
		time += sin(clock * SUB_ROCK_SPEED) * SUB_ROCK
	var stand: Transform3D
	if s.has("bottom"):
		stand = room(move, s.bottom, s.loose, frame, grown, flipped)
	else:
		var way: Basis = frame.basis.orthonormalized()
		stand = Transform3D(way, frame.origin - way * (PairMotion._hips(move, 0, s.loose) + PairMotion._hips(move, 1, s.loose)) * grown / 2.0)
	var men: Array[Dictionary] = both(move, by, time, stand, grown, flipped)
	for i in 2:
		bodies[i].follow_joints(men[i])
	if String(s.move) == "armbar":  # Both his hands on the wrist he's pulling.
		var left: Vector3 = bodies[1].joint_at("LeftHand")
		var right: Vector3 = bodies[1].joint_at("RightHand")
		var held: Vector3 = left if left.y > right.y else right
		for side: String in ["l", "r"]:
			var out: Vector3 = Basis(men[0].chest) * Vector3(-1.0 if side == "l" else 1.0, -0.5, 0.0)
			_reach(bodies[0], men[0], side, held + Basis(men[0].chest) * Vector3(-0.05 if side == "l" else 0.05, 0.0, 0.05), out)
	if tap >= 0.0:  # His free hand on the nearest of the other man's legs or arms, or the canvas.
		var side: String = "r" if flipped else "l"
		var hip: Vector3 = men[1].pelvis_at
		var out: Vector3 = Basis(men[1].chest).x * (-1.0 if side == "l" else 1.0)
		var at: Vector3 = Vector3(men[1]["shoulder_" + side]).lerp(hip, 0.6) + Vector3(out.x, 0.0, out.z).normalized() * 0.34
		at.y = 0.05 + SubmissionPair.TAP_LIFT * 1.6 * absf(sin(tap * SubmissionPair.TAP_HZ * PI))
		_reach(bodies[1], men[1], side, at, out + Vector3.UP)


## Ground and pound: the recorded swing put on the trunk and the striking arm of the man on top from wherever he is,
## landing on the man underneath.
static func _swing(bodies: Array[SkinnedBody], men: Array[Dictionary], hit: Dictionary, covered: bool) -> void:
	var cut: Dictionary = STRIKES.get(hit.action, STRIKES.ground_punch)
	var side: String = hit.letter
	var share: float = hit.share
	var stage: int = hit.stage
	var time: float = SWING.lands
	var weight: float = 1.0
	var lands: float = 1.0
	match stage:
		0:
			time = lerpf(SWING.from, lerpf(SWING.from, SWING.cocked, cut.soft), share)
			weight = smoothstep(0.0, 0.5, share)
			lands = 0.0
		1:
			time = lerpf(lerpf(SWING.from, SWING.cocked, cut.soft), SWING.lands, share)
			lands = share
		_:
			weight = 1.0 - share
			lands = 1.0 - smoothstep(0.0, 0.6, share)
	var move: MotionMove = MotionMove.named(SWING.move)
	var p: Dictionary = men[0].duplicate()
	var now: Dictionary = move.pose(0, time, Transform3D.IDENTITY, 1.0)
	var calm: Dictionary = move.pose(0, SWING.calm, Transform3D.IDENTITY, 1.0)
	if side == "l":
		now = StandingMotion.mirrored(now, Transform3D.IDENTITY)
		calm = StandingMotion.mirrored(calm, Transform3D.IDENTITY)
	var hips: Basis = p.pelvis
	var twist: Basis = (Basis(now.pelvis).inverse() * Basis(now.chest)) * (Basis(calm.pelvis).inverse() * Basis(calm.chest)).inverse()
	twist = Basis(Quaternion.IDENTITY.slerp(twist.get_rotation_quaternion(), weight))
	for part: String in ["chest", "neck"]:
		p[part] = hips * twist * hips.inverse() * Basis(p[part])
	if cut.has("sit"):
		_lean(p, -float(cut.sit) * weight * (1.0 - lands), 0.0)
	var target: Vector3 = point(bodies[1], men[1], cut.to)
	var elbow: bool = bool(cut.get("elbow", false))
	if covered and String(cut.to) == "face":  # Into the gloves over his face, the far one, so the arm goes over the near one.
		var gloves: Array[Vector3] = [_cover(bodies[1], men[1], "l"), _cover(bodies[1], men[1], "r")]
		var from: Vector3 = bodies[0].joint_at("LeftArm" if side == "l" else "RightArm")
		target = gloves[0] if gloves[0].distance_to(from) > gloves[1].distance_to(from) else gloves[1]
	var own: Dictionary = bodies[0].measure()
	var arm: float = float(own.upper_arm) + float(own.forearm)
	var off_it: float = FIST_ON_GLOVE if covered else float(FIST_OFF[cut.to])
	_lean_to(bodies[0], p, side, target, (float(own.upper_arm) + ELBOW_OFF) if elbow else arm + off_it, lands)
	var joint: String = "LeftArm" if side == "l" else "RightArm"
	var shoulder: Vector3 = bodies[0].joint_at(joint)
	var longer: float = arm / float(move.size.arm)
	for at: String in ["elbow_", "wrist_"]:
		var off: Vector3 = Basis(now.chest).inverse() * (Vector3(now[at + side]) - Vector3(now["shoulder_" + side])) * longer
		var held: Vector3 = Vector3(p[at + side])
		p[at + side] = held.lerp(shoulder + Basis(p.chest) * off, weight)
	p["shoulder_" + side] = shoulder
	if elbow:
		p["joint_strike_arm_" + side] = {"target": target + (shoulder - target).normalized() * ELBOW_OFF,
			"fold": (shoulder - target).normalized() + Basis(p.chest) * Vector3(-0.5 if side == "r" else 0.5, 0.4, 0.0), "weight": lands, "shoulder_reach": true}
	else:
		var there: Vector3 = target + (shoulder - target).normalized() * off_it
		p["wrist_" + side] = Vector3(p["wrist_" + side]).lerp(there, lands)
	men[0] = p
	bodies[0].follow_joints(p)


## A punch or an elbow from underneath: from by his own face to the man on top's head, his shoulders coming up with it.
static func _hit_up(bodies: Array[SkinnedBody], men: Array[Dictionary], hit: Dictionary) -> void:
	var side: String = hit.letter
	var share: float = hit.share
	var cocked: float = 1.0
	var lands: float = 0.0
	match int(hit.stage):
		0:
			cocked = share
		1:
			lands = share
		_:
			cocked = 1.0 - share
			lands = 1.0 - share
	var elbow: bool = bool(BOTTOM_STRIKES[hit.action].get("elbow", false))
	var p: Dictionary = men[1].duplicate()
	var target: Vector3 = point(bodies[0], men[0], "face")
	var own: Dictionary = bodies[1].measure()
	var arm: float = float(own.upper_arm) + float(own.forearm)
	_lean_to(bodies[1], p, side, target, (float(own.upper_arm) + ELBOW_OFF) if elbow else arm + float(FIST_OFF.face), lands)
	var shoulder: Vector3 = bodies[1].joint_at("LeftArm" if side == "l" else "RightArm")
	var across: float = -1.0 if side == "l" else 1.0
	var by_face: Vector3 = point(bodies[1], p, "head") + Basis(p.head) * Vector3(0.14 * across, -0.04, -0.16)
	p["wrist_" + side] = Vector3(p["wrist_" + side]).lerp(by_face, cocked)
	p["elbow_" + side] = Vector3(p["elbow_" + side]).lerp(shoulder + Basis(p.chest) * Vector3(0.14 * across, -0.24, -0.05), cocked)
	p["shoulder_" + side] = shoulder
	if elbow:
		p["joint_strike_arm_" + side] = {"target": target + (shoulder - target).normalized() * ELBOW_OFF,
			"fold": (shoulder - target).normalized() + Basis(p.chest) * Vector3(-0.5 * across, 0.4, 0.0), "weight": lands, "shoulder_reach": true}
	else:
		p["wrist_" + side] = Vector3(p["wrist_" + side]).lerp(target + (shoulder - target).normalized() * float(FIST_OFF.face), lands)
	men[1] = p
	bodies[1].follow_joints(p)


## The hands the grips say are holding on (D263, D264), over the recorded arms, but not an arm that's hitting.
static func _grip(bodies: Array[SkinnedBody], men: Array[Dictionary], where: String, grips: Dictionary, hit: Dictionary) -> void:
	var wants := {}
	var wrists: int = int(grips.get("wrists", 0))
	if bool(grips.get("cover", false)):
		for side: String in ["l", "r"]:
			wants[side] = _cover(bodies[1], men[1], side)
	elif where == "full_guard" and bool(grips.get("collar", false)):
		for side: String in ["l", "r"]:
			wants[side] = point(bodies[0], men[0], "nape") + Basis(men[0].neck) * Vector3(0.05 if side == "l" else -0.05, 0.0, 0.03)
	elif where == "full_guard" and wrists > 0:
		wants.l = bodies[0].joint_at("RightHand")
		if wrists > 1:
			wants.r = bodies[0].joint_at("LeftHand")
	elif where == "side_control" and bool(grips.get("frame", false)):
		wants.l = point(bodies[0], men[0], "neck")
	elif where == "mount" and bool(grips.get("frame", false)):
		wants.r = point(bodies[0], men[0], "sternum")
	elif where == "back_control" and bool(grips.get("two_on_one", false)):
		var fore: Vector3 = (bodies[0].joint_at("RightForeArm") + bodies[0].joint_at("RightHand")) / 2.0
		wants.l = fore + Vector3.DOWN * 0.05
		wants.r = fore + Vector3.DOWN * 0.03
	for side: String in wants:
		if not hit.is_empty() and int(hit.by) == 1 and String(hit.letter) == side:
			continue
		var out: Vector3 = Basis(men[1].chest) * Vector3(-1.0 if side == "l" else 1.0, -0.6, 0.0)
		if where == "side_control" and side == "r":  # The elbow on the top man's side stays tucked to his own ribs, off his arm.
			out = Basis(men[1].chest) * Vector3(0.0, -1.0, -0.2)
		_reach(bodies[1], men[1], side, wants[side], out)


## Where his `side` glove is when he covers up: in front of his face.
static func _cover(body: SkinnedBody, p: Dictionary, side: String) -> Vector3:
	return point(body, p, "head") + Basis(p.head) * Vector3(-0.08 if side == "l" else 0.08, 0.0, -0.17)


## Puts a hand at `at`, its elbow bending toward `out`, leaving the rest of him as he is.
static func _reach(body: SkinnedBody, p: Dictionary, side: String, at: Vector3, out: Vector3) -> void:
	var arm: Dictionary = p.duplicate()
	arm.erase("joint_strike_arm_" + side)
	var shoulder: Vector3 = body.joint_at("LeftArm" if side == "l" else "RightArm")
	arm["shoulder_" + side] = shoulder
	arm["wrist_" + side] = at
	arm["elbow_" + side] = shoulder.lerp(at, 0.5) + out.normalized() * 0.15
	var only: Array[String] = ["arm_" + side]
	body.follow_joints(arm, only)


## Leans him forward (degrees, back when negative) from the hips, `share` of it in the pelvis.
static func _lean(p: Dictionary, degrees: float, share: float) -> void:
	_tip(p, Basis(p.pelvis).x.normalized(), -deg_to_rad(degrees), share)


## Keeps their feet where they are in `still`, the same pair at the start of the hold.
static func plant(men: Array[Dictionary], still: Array[Dictionary]) -> void:
	for i in 2:
		for key: String in ["ankle_l", "ankle_r", "foot_l", "foot_r"]:
			men[i][key] = still[i][key]


## Tips their heads apart, neck and head together, when they're nearer than two heads can be.
static func part_heads(bodies: Array[SkinnedBody], men: Array[Dictionary]) -> void:
	for again in 4:
		for i in 2:
			bodies[i].pose_trunk(men[i])
		var between: Vector3 = point(bodies[0], men[0], "head") - point(bodies[1], men[1], "head")
		var short: float = HEADS_APART - between.length()
		if short <= 0.002:
			return
		var along: Vector3 = between.normalized() if between.length() > 0.01 else Basis(men[0].chest).x
		for i in 2:
			var toward: Vector3 = along if i == 0 else -along
			var up: Vector3 = point(bodies[i], men[i], "head") - bodies[i].joint_at("Neck")
			var axis: Vector3 = up.cross(toward)
			if axis.length() < 0.01:
				continue
			var angle: float = minf(short * 0.5 / 0.2, 0.4)
			for part: String in ["neck", "head"]:
				men[i][part] = Basis(axis.normalized(), angle) * Basis(men[i][part])


## Lifts his chin (degrees).
static func _chin(p: Dictionary, degrees: float) -> void:
	var axis: Vector3 = Basis(p.chest).x.normalized()
	p.neck = Basis(axis, deg_to_rad(degrees * 0.5)) * Basis(p.neck)
	p.head = Basis(axis, deg_to_rad(degrees)) * Basis(p.head)


static func _tip(p: Dictionary, axis: Vector3, angle: float, share: float) -> void:
	p.pelvis = Basis(axis, angle * share) * Basis(p.pelvis)
	for part: String in ["chest", "neck", "head"]:
		p[part] = Basis(axis, angle) * Basis(p[part])


## Leans him toward `target` until his `side` shoulder is within `reach` of it, `share` of the way.
static func _lean_to(body: SkinnedBody, p: Dictionary, side: String, target: Vector3, reach: float, share: float) -> void:
	var joint: String = "LeftArm" if side == "l" else "RightArm"
	body.pose_trunk(p)
	if share <= 0.0:
		return
	var up: Vector3 = body.joint_at(joint) - Vector3(p.pelvis_at)
	var axis: Vector3 = up.cross(target - Vector3(p.pelvis_at))
	if axis.length() < 0.001:
		return
	axis = axis.normalized()
	var turned: float = 0.0
	while turned < REACH_MOST and body.joint_at(joint).distance_to(target) > reach * 0.97:
		turned += REACH_STEP
		var tried: Dictionary = p.duplicate()
		_tip(tried, axis, deg_to_rad(turned), 0.35)
		body.pose_trunk(tried)
	_tip(p, axis, deg_to_rad(turned) * share, 0.35)
	body.pose_trunk(p)


## A named point (POINTS) on `body`, posed by `p`.
static func point(body: SkinnedBody, p: Dictionary, name: String) -> Vector3:
	var at: Array = POINTS[name]
	var from: Vector3 = Vector3(p.pelvis_at) if String(at[0]) == "pelvis" else body.joint_at(at[0])
	return from + Basis(p[at[1]]) * Vector3(at[2])
