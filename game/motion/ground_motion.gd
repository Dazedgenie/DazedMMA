class_name GroundMotion
extends RefCounted
## The ground from recordings (D613): the positions held, the moves from one to the next, ground and pound and the
## submissions, each from a recorded pair (MotionMove) instead of the rig's poses. The fight screen still works the rig's
## poses out, which is where the two are, how long a move takes and what it goes back to; what has a recording is drawn
## over them. The half guard and the crucifix have none, so they're held the way the rig holds them with the breathing and
## the punches from the recordings (D619), and so are the moves with none, which start and end in the recorded holds.
## The guillotine, the heel hook and the armbar from the guard stay on the rig. Presentation only.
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
## The positions nobody recorded, held the way the rig holds them (D619).
const RIGGED: Array[String] = ["half_guard", "crucifix"]
## The share of a move with no recording that goes from the recorded hold into the rig's path, and back out into the next.
const LEGS: Array[String] = ["knee_l", "ankle_l", "foot_l", "knee_r", "ankle_r", "foot_r"]
const LEAVES: float = 0.35
const ARRIVES: float = 0.35
## How far his legs open to each side as the man in front of him turns round between them (metres).
const HOOKS_OPEN: float = 0.45
## How far forward he scoots to turn round in (metres).
const SCOOTS: float = 0.5
## How much nearer his own hips his feet are as he turns.
const FEET_TUCK: float = 0.6
## How high the leg he turns under comes up (metres).
const LIFTED_OVER: float = 0.7
## How far behind him a man taking his back swings wide on the way round (metres).
const BACK_ROOM: float = 0.25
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
	# Nobody recorded these (D621): the nearest recording to each, with his arms, and what makes it that hold, put on it
	# (`made`, _make). `turned`: the ground frame is this far from a standing one's middle, his head the way he fell back.
	"guillotine": {"move": "sprawl", "loose": 0.78, "tight": 0.92, "by": 0, "made": "guillotine"},
	"guillotine_guard": {"move": "ground_punches", "loose": 3.1, "tight": 3.7, "by": 1, "bottom": 1, "turned": 0.34, "made": "guillotine"},
	"heel_hook": {"move": "ankle_lock", "loose": 0.3, "tight": 2.3, "by": 0, "made": "heel_hook"},
	"armbar": {"move": "triangle", "loose": 1.15, "tight": 1.45, "by": 0, "bottom": 0, "made": "armbar"},
}
## The guillotine: where the other man's head is held, from the middle of his shoulders in his chest's frame, and how
## much further he arches back (degrees) as it tightens.
const HEAD_HELD := Vector3(0.12, -0.2, -0.2)
const ARCHES: float = 16.0
## The heel hook, all the way on: how far he turns over the heel, and the other man away from it (degrees).
const HEEL_TURNS: float = 30.0
const ROLLS_AWAY: float = 34.0
## The armbar from underneath: how far round he is turned under the arm (degrees).
const UNDER_ARM: float = -68.0
## How far he's pulled forward over it (degrees), and how far the hips come up into the elbow as it straightens (metres).
const BROKEN_DOWN: float = 12.0
const HIPS_LIFT: float = 0.09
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
	"hammerfist": {"to": "face", "soft": 1.0, "chops": true, "sit": 8.0},
	"posture_bomb": {"to": "face", "soft": 1.0, "sit": 14.0},
	"ground_body_punch": {"to": "belly", "soft": 0.7},
	"ground_elbow": {"to": "face", "soft": 0.6, "elbow": true},
}
## From the bottom. `pulls`: how far the man on top comes down onto it (degrees); `sits`: the most the man underneath
## sits up to it (degrees), so he doesn't fold up through himself (D628).
const BOTTOM_STRIKES := {
	"bottom_punch": {"to": "face", "pulls": 14.0, "sits": 30.0},
	"bottom_elbow": {"to": "face", "elbow": true, "pulls": 30.0, "sits": 36.0},
}
## A wrist this far off the middle of his neck has its hand round the back of it (metres).
const NECK_SIDE: float = 0.09
## A leg's strike, by who throws it: the knee from side control, and the kick up from the guard (D619).
const LEG_STRIKES := {"ground_knee": 0, "up_kick": 1}
## How far the knee is drawn back before it goes, and how far off the middle of his head it, or the heel, lands (metres).
const KNEE_BACK: float = 0.3
const KNEE_OFF: float = 0.13
const HEEL_OFF: float = 0.12
## The man on top's head goes back from a kick up into it (degrees).
const KICKED_UP: float = 16.0
## From the middle of what's hit to the wrist or the elbow hitting it (metres).
const FIST_OFF := {"face": 0.13, "belly": 0.14}
const FIST_ON_GLOVE: float = 0.16
const ELBOW_OFF: float = 0.07
const ELBOW_ON_GLOVE: float = 0.05
## The most a man leans further in to reach what he's hitting (degrees), and the steps it's found in.
const REACH_MOST: float = 66.0
const REACH_STEP: float = 6.0
## And the most his hips go after an elbow (metres).
const HIPS_GO: float = 0.12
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
	return FighterFigure.RECORDED and (HOLDS.has(where) or RIGGED.has(where))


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


## The two (the man on top first) in the recorded hold `where` in `frame`, `clock` seconds into it, before any grips.
## `far`: the side of him the man on top is on in a side position.
static func held(bodies: Array[SkinnedBody], where: String, frame: Transform3D, far: float, clock: float) -> Array[Dictionary]:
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
	return men


## Poses `bodies` (the man on top first) in position `where` in `frame`, `clock` seconds into it. `far`: the side of him
## the man on top is on in a side position. `grips`: ArenaView.ground_grips_now. `up`: he's posturing up.
## `hit`: a strike, {by: 0 top or 1 underneath, action, letter, stage, share} (ArenaView.strike_blend), or {}.
## `rigs`: theirs, holding the position with its grips, for a position nobody recorded (RIGGED).
static func pose_hold(bodies: Array[SkinnedBody], where: String, frame: Transform3D, far: float, clock: float, grips: Dictionary, up: bool, hit: Dictionary, rigs: Array[FighterRig] = []) -> void:
	var rigged: bool = RIGGED.has(where)
	var men: Array[Dictionary] = []
	if rigged:
		men.append_array([from_rig(rigs[0]), from_rig(rigs[1])])
	else:
		men = held(bodies, where, frame, far, clock)
	for i in 2:  # Together it's the whole weight shifting, so the two drift apart a little in time.
		_lean(men[i], sin(clock * BREATH_SPEED + i * 1.1) * BREATH[i] + sin(clock * 0.7 + i) * BREATH[i] * 0.6, 0.2)
	if rigged:
		pass  # The rig's pose has his posture and the collar tie in it.
	elif bool(grips.get("collar", false)):
		_lean(men[0], COLLAR, 0.3)
	elif up:
		_lean(men[0], -POSTURE, 0.0)
	if not hit.is_empty() and BOTTOM_STRIKES.has(hit.action) and not rigged:
		_lean(men[0], float(BOTTOM_STRIKES[hit.action].pulls) * _going_up(hit), 0.3)
	part_heads(bodies, men)
	if not hit.is_empty() and LEG_STRIKES.has(hit.action):
		_leg_strike(bodies, men, hit)
		for i in 2:
			bodies[i].follow_joints(men[i])
		if not rigged:
			_grip(bodies, men, where, grips, {})
		return
	var struck: bool = not hit.is_empty()
	var striker: int = int(hit.by) if struck else 0
	bodies[1 - striker].follow_joints(men[1 - striker])
	if struck and striker == 0:
		if where == "crucifix":
			hit = hit.merged({"pinned": true})
		_swing(bodies, men, hit, bool(grips.get("cover", false)))
	elif struck:
		_hit_up(bodies, men, hit)
	else:
		bodies[0].follow_joints(men[0])
	if not rigged:
		_grip(bodies, men, where, grips, hit)


## A rig's joints as follow_joints takes them, as SkinnedBody.follow reads them.
static func from_rig(rig: FighterRig) -> Dictionary:
	var p := {}
	for key: String in ["pelvis", "waist", "neck", "head", "foot_l", "foot_r"]:
		p["chest" if key == "waist" else key] = (rig.bones[key] as Node3D).global_basis.orthonormalized()
	p.pelvis_at = rig.bones.pelvis.global_position
	p.merge(rig.joints)
	return p


## Part-way from one man's joints to another's. Only what both have. Without `legs` his legs stay as they are in `from`.
static func mixed(from: Dictionary, to: Dictionary, share: float, legs: bool = true) -> Dictionary:
	var out := {}
	for key: String in from:
		if not legs and LEGS.has(key):
			out[key] = from[key]
		elif not to.has(key):
			continue
		elif from[key] is Basis:
			out[key] = Basis(Basis(from[key]).get_rotation_quaternion().slerp(Basis(to[key]).get_rotation_quaternion(), share))
		elif from[key] is Vector3:
			out[key] = Vector3(from[key]).lerp(to[key], share)
		elif from[key] is float:
			out[key] = lerpf(from[key], to[key], share)
	return out


## Part-way from one man's joints to another's where he comes round to face another way: turned round on his hips as he
## goes, always by the same side, so he goes round and not through himself.
static func turning(from: Dictionary, to: Dictionary, share: float) -> Dictionary:
	var was: Vector3 = Basis(from.chest) * Vector3.FORWARD * Vector3(1, 0, 1)
	var now: Vector3 = Basis(to.chest) * Vector3.FORWARD * Vector3(1, 0, 1)
	var yaw: float = was.signed_angle_to(now, Vector3.UP)
	if yaw < deg_to_rad(-150.0):
		yaw += TAU
	var there: Dictionary = _spun(to, to.pelvis_at, -yaw)
	var out: Dictionary = mixed(from, there, share)
	return _spun(out, out.pelvis_at, yaw * share)


static func _spun(p: Dictionary, about: Vector3, angle: float) -> Dictionary:
	var spin := Basis(Vector3.UP, angle)
	var out := p.duplicate()
	for key: String in p:
		if p[key] is Basis:
			out[key] = spin * Basis(p[key])
		elif p[key] is Vector3:
			out[key] = about + spin * (Vector3(p[key]) - about)
	return out


## Out from under his back (D619): the man in front turns round inside the legs hooked round him while the one behind him
## goes down on his back, from the recorded back control to the recorded guard. `t` 0 to 1 through it. `bodies`: the man
## on his back before first.
static func pose_turn_out(bodies: Array[SkinnedBody], after: String, t: float, from: Transform3D, to: Transform3D, far: float, clock: float) -> void:
	var order: Array[SkinnedBody] = bodies.duplicate()
	order.reverse()
	var start: Array[Dictionary] = held(bodies, "back_control", from, far, clock)
	var end: Array[Dictionary] = held(order, after, to, far, clock)
	var men: Array[Dictionary] = [mixed(start[0], end[1], smoothstep(0.0, 0.75, t)), turning(start[1], end[0], smoothstep(0.1, 0.62, t))]
	var room_to_turn: float = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.55, 0.92, t))
	# He scoots his hips forward for the room to turn.
	var ahead: Vector3 = ((Vector3(start[1].pelvis_at) - Vector3(start[0].pelvis_at)) * Vector3(1, 0, 1)).normalized()
	for key: String in men[1]:
		if men[1][key] is Vector3:
			men[1][key] = Vector3(men[1][key]) + ahead * room_to_turn * SCOOTS
	# His hooks come off and his legs open while the other turns between them.
	var opens: float = room_to_turn * HOOKS_OPEN
	for side: String in ["l", "r"]:
		var out: Vector3 = Basis(men[0].pelvis).x * (-1.0 if side == "l" else 1.0) * opens + Vector3.UP * opens * 0.4
		if side == "l":  # The one he turns under.
			out = Basis(men[0].pelvis).x * -opens * 0.5 + Vector3.UP * room_to_turn * LIFTED_OVER
		men[0]["ankle_" + side] = Vector3(men[0]["ankle_" + side]) + out
		men[0]["knee_" + side] = Vector3(men[0]["knee_" + side]) + out * 0.7
		# He tucks his own feet under him to get round.
		var hips: Vector3 = men[1].pelvis_at
		var tucked: float = room_to_turn
		var foot: Vector3 = Vector3(men[1]["ankle_" + side]) - hips
		var knee: Vector3 = Vector3(men[1]["knee_" + side]) - hips
		men[1]["ankle_" + side] = hips + foot * Vector3(1.0 - FEET_TUCK * tucked, 1.0, 1.0 - FEET_TUCK * tucked)
		men[1]["knee_" + side] = hips + knee * Vector3(1.0 - FEET_TUCK * 0.5 * tucked, 1.0, 1.0 - FEET_TUCK * 0.5 * tucked)
	part_heads(bodies, men)
	for i in 2:
		bodies[i].follow_joints(men[i])


## Taking his back from beside him (D619): he comes round behind the man's head as the man sits up, from where the rig had
## them, `rigs` on it, to the recorded back control. `t` 0 to 1 through it. The man taking it is first in both.
static func pose_take_back(bodies: Array[SkinnedBody], rigs: Array[FighterRig], before: String, t: float, from: Transform3D, to: Transform3D, far: float, clock: float) -> void:
	var start: Array[Dictionary] = []
	if HOLDS.has(before):
		start = held(bodies, before, from, far, clock)
	else:
		start.append_array([from_rig(rigs[0]), from_rig(rigs[1])])
	var end: Array[Dictionary] = held(bodies, "back_control", to, far, clock)
	# Round behind him first, then in close with a leg each side of him.
	var away: Vector3 = Vector3(end[0].pelvis_at) - Vector3(end[1].pelvis_at)
	away = (away * Vector3(1, 0, 1)).normalized() * BACK_ROOM * sin(PI * smoothstep(0.15, 1.0, t))
	var men: Array[Dictionary] = [turning(start[0], end[0], smoothstep(0.0, 0.9, t)), mixed(start[1], end[1], smoothstep(0.1, 0.85, t))]
	for key: String in men[0]:
		if men[0][key] is Vector3:
			men[0][key] = Vector3(men[0][key]) + away
	part_heads(bodies, men)
	for i in 2:
		bodies[i].follow_joints(men[i])


## Poses a move with no recording (D619): the rig's path, `rigs` already on it, leaving from the recorded hold `before` and
## arriving in the recorded hold `after`, `t` 0 to 1 through it. The legs keep to the rig's path, which takes them round
## each other. `bodies` and `rigs`: the man on top before first. `turned`:
## the man underneath comes up on top.
static func pose_between(bodies: Array[SkinnedBody], rigs: Array[FighterRig], before: String, after: String, t: float, from: Transform3D, to: Transform3D, turned: bool, far: float, clock: float) -> void:
	var men: Array[Dictionary] = [from_rig(rigs[0]), from_rig(rigs[1])]
	var leaves: float = 1.0 - smoothstep(0.0, LEAVES, t)
	if leaves > 0.0 and HOLDS.has(before):
		var start: Array[Dictionary] = held(bodies, before, from, far, clock)
		for i in 2:
			men[i] = mixed(men[i], start[i], leaves, false)
	var arrives: float = smoothstep(1.0 - ARRIVES, 1.0, t)
	if arrives > 0.0 and HOLDS.has(after):
		var order: Array[SkinnedBody] = bodies.duplicate()
		if turned:
			order.reverse()
		var end: Array[Dictionary] = held(order, after, to, far, clock)
		for i in 2:
			men[i] = mixed(men[i], end[1 - i if turned else i], arrives, false)
	part_heads(bodies, men)
	for i in 2:
		bodies[i].follow_joints(men[i])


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
	var flipped: bool = _turned_over(s.move, far) and not s.has("made")
	var time: float = lerpf(s.loose, s.tight, clampf(danger / 100.0, 0.0, 1.0))
	if tap < 0.0:
		time += sin(clock * SUB_ROCK_SPEED) * SUB_ROCK
	var stand: Transform3D
	if s.has("turned"):
		frame = frame * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, s.turned))
	if s.has("bottom"):
		stand = room(move, s.bottom, s.loose, frame, grown, flipped)
	else:
		var way: Basis = frame.basis.orthonormalized()
		stand = Transform3D(way, frame.origin - way * (PairMotion._hips(move, 0, s.loose) + PairMotion._hips(move, 1, s.loose)) * grown / 2.0)
	var men: Array[Dictionary] = both(move, by, time, stand, grown, flipped)
	if s.has("made"):
		_make(bodies, men, s.made, clampf(danger / 100.0, 0.0, 1.0), tap)
		return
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


## A submission nobody recorded (D621), made out of the two in `men` (the man with the hold first): `deep` 0 to 1 how
## tight it is, `tap` as pose_sub.
static func _make(bodies: Array[SkinnedBody], men: Array[Dictionary], hold: String, deep: float, tap: float) -> void:
	match hold:
		"guillotine":
			_lean(men[0], -ARCHES * deep, 0.3)
			_head_under(bodies, men)
		"heel_hook":
			_roll_over(men[0], -HEEL_TURNS * deep)
			_roll_over(men[1], ROLLS_AWAY * deep)
		"armbar":
			men[0] = _spun(men[0], men[0].pelvis_at, deg_to_rad(UNDER_ARM))
			_lean(men[1], BROKEN_DOWN, 0.4)
			bodies[1].pose_trunk(men[1])  # His hips up under the elbow.
			var long: Vector3 = (Basis(men[0].pelvis).y * Vector3(1, 0, 1)).normalized()
			var hips: Vector3 = bodies[1].joint_at("RightArm") + long * float(bodies[1].measure().upper_arm) * 0.8
			PairMotion._shift(men[0], (hips - Vector3(men[0].pelvis_at)) * Vector3(1, 0, 1) + Vector3.UP * HIPS_LIFT * deep)
	part_heads(bodies, men)
	if hold == "armbar":  # One leg over the back of his neck, the other across his back, both squeezing down.
		var over: Vector3 = (-Basis(men[1].chest).x * Vector3(1, 0, 1)).normalized()
		_leg(bodies[0], men[0], "r", ClinchMotion.point(bodies[1], men[1], "back_of_head", Vector3.ZERO) + over * 0.34 + Vector3.DOWN * 0.05, Vector3.UP)
		_leg(bodies[0], men[0], "l", ClinchMotion.point(bodies[1], men[1], "back", Vector3.ZERO) + over * 0.3 + Vector3.UP * 0.02, Vector3.UP)
	for i in 2:
		bodies[i].follow_joints(men[i])
	var chest: Basis = men[0].chest
	var taps: String = "l"
	var tapped: Vector3 = ClinchMotion.point(bodies[0], men[0], "waist_r", Vector3(0.04, 0.0, 0.0))
	match hold:
		"guillotine":  # His right forearm under the chin, his left hand on his own wrist, pulling up.
			var chin: Vector3 = ClinchMotion.point(bodies[1], men[1], "chin", Vector3.ZERO)
			var wrist: Vector3 = chin + chest * Vector3(-0.08, -0.03, -0.01)
			_reach(bodies[0], men[0], "r", wrist, chest * Vector3(1.0, -0.3, -0.5))
			_reach(bodies[0], men[0], "l", wrist + chest * Vector3(-0.03, -0.07, 0.0), chest * Vector3(-1.0, -0.6, 0.0))
			var fore: Vector3 = (bodies[0].joint_at("RightForeArm") + bodies[0].joint_at("RightHand")) / 2.0
			if tap < 0.0:
				_reach(bodies[1], men[1], "l", ClinchMotion.point(bodies[0], men[0], "waist_r", Vector3.ZERO), Basis(men[1].chest) * Vector3(-1.0, -0.4, 0.0))
			_reach(bodies[1], men[1], "r", fore + Vector3.DOWN * 0.05, Basis(men[1].chest) * Vector3(1.0, -0.5, 0.0))
		"heel_hook":  # The heel in the crook of his right elbow, his hands clasped.
			var heel: Vector3 = _ankle_held(bodies, men)
			_reach(bodies[0], men[0], "r", heel + chest * Vector3(-0.08, -0.06, 0.0), chest * Vector3(1.0, -0.8, 0.2))
			_reach(bodies[0], men[0], "l", heel + chest * Vector3(-0.1, -0.02, -0.03), chest * Vector3(-1.0, -0.6, 0.0))
			tapped = Vector3(men[1].shoulder_l).lerp(men[1].pelvis_at, 0.4) + Basis(men[1].chest) * Vector3(-0.34, 0.0, 0.0)
			tapped.y = 0.05
		"armbar":  # Both hands on the wrist, the arm pulled straight across his hips.
			var at: Vector3 = Vector3(men[0].pelvis_at) + Basis(men[0].pelvis) * Vector3(0.0, 0.12, -0.16)
			var long: Vector3 = (at - bodies[1].joint_at("RightArm")).normalized()
			var arm: float = float(bodies[1].measure().upper_arm) + float(bodies[1].measure().forearm)
			var held: Vector3 = bodies[1].joint_at("RightArm") + long * arm * lerpf(0.86, 0.99, deep)
			_reach(bodies[1], men[1], "r", held, Basis(men[1].chest) * Vector3(1.0, -0.4, 0.2))
			for side: String in ["l", "r"]:
				_reach(bodies[0], men[0], side, held + chest * Vector3(-0.04 if side == "l" else 0.04, 0.0, 0.03), chest * Vector3(-1.0 if side == "l" else 1.0, -0.6, 0.0))
	if tap >= 0.0:
		tapped += Vector3.UP * SubmissionPair.TAP_LIFT * absf(sin(tap * SubmissionPair.TAP_HZ * PI))
		_reach(bodies[1], men[1], taps, tapped, Basis(men[1].chest) * Vector3(-1.0, 0.0, 0.0) + Vector3.UP * 0.3)


## Brings the second man's head under the first's right arm: he's folded until it's low enough, then moved under it.
static func _head_under(bodies: Array[SkinnedBody], men: Array[Dictionary]) -> void:
	for i in 2:
		bodies[i].pose_trunk(men[i])
	var held: Vector3 = (bodies[0].joint_at("LeftArm") + bodies[0].joint_at("RightArm")) / 2.0 + Basis(men[0].chest) * HEAD_HELD
	for again in 20:
		var high: float = point(bodies[1], men[1], "head").y - held.y
		if absf(high) < 0.02:
			break
		_lean(men[1], clampf(high * 60.0, -4.0, 4.0), 0.3)
		bodies[1].pose_trunk(men[1])
	PairMotion._shift(men[1], (held - point(bodies[1], men[1], "head")) * Vector3(1, 0, 1))


## Puts a man's ankle at a place, as far as his leg reaches, his knee bending toward `out` and round `trunk` (the other
## man's, SkinnedBody.trunk).
static func _leg(body: SkinnedBody, p: Dictionary, side: String, at: Vector3, out: Vector3, trunk: Array[Vector3] = []) -> void:
	body.pose_trunk(p)
	var hip: Vector3 = body.joint_at("LeftUpLeg" if side == "l" else "RightUpLeg")
	var size: Dictionary = body.measure()
	var long: float = clampf(hip.distance_to(at), 0.2, (float(size.thigh) + float(size.shin)) * 0.98)
	var way: Vector3 = (at - hip).normalized()
	var along: float = (float(size.thigh) * float(size.thigh) - float(size.shin) * float(size.shin) + long * long) / (2.0 * long)
	var bend: Vector3 = (out - way * out.dot(way)).normalized()
	var shin: Vector3 = (Vector3(p["ankle_" + side]) - Vector3(p["knee_" + side])).normalized()
	p["hip_" + side] = hip
	p["knee_" + side] = hip + way * along + bend * sqrt(maxf(0.0, float(size.thigh) * float(size.thigh) - along * along))
	p["ankle_" + side] = hip + way * long
	if not trunk.is_empty():
		p["knee_" + side] = FighterRig.clear_of(hip, p["knee_" + side], p["ankle_" + side], trunk)
	var now: Vector3 = (Vector3(p["ankle_" + side]) - Vector3(p["knee_" + side])).normalized()
	p["foot_" + side] = Basis(Quaternion(shin, now)) * Basis(p["foot_" + side])


## Rolls a man lying or sat down round his own length (degrees).
static func _roll_over(p: Dictionary, degrees: float) -> void:
	_tip(p, Basis(p.pelvis).y.normalized(), deg_to_rad(degrees), 0.6)


## The other man's ankle nearest his chest.
static func _ankle_held(bodies: Array[SkinnedBody], men: Array[Dictionary]) -> Vector3:
	var chest: Vector3 = (bodies[0].joint_at("LeftArm") + bodies[0].joint_at("RightArm")) / 2.0
	var left: Vector3 = bodies[1].joint_at("LeftFoot")
	var right: Vector3 = bodies[1].joint_at("RightFoot")
	return left if left.distance_to(chest) < right.distance_to(chest) else right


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
		if hit.get("pinned", false):  # One arm's held down: the glove that's really there.
			var face: Vector3 = point(bodies[1], men[1], "face")
			var left: Vector3 = men[1].wrist_l
			var right: Vector3 = men[1].wrist_r
			target = left if left.distance_to(face) < right.distance_to(face) else right
	var own: Dictionary = bodies[0].measure()
	var elbow_off: float = ELBOW_ON_GLOVE if covered else ELBOW_OFF
	var arm: float = float(own.upper_arm) + float(own.forearm)
	var off_it: float = FIST_ON_GLOVE if covered else float(FIST_OFF[cut.to])
	_lean_to(bodies[0], p, side, target, (float(own.upper_arm) + elbow_off) if elbow else arm + off_it, lands)
	var joint: String = "LeftArm" if side == "l" else "RightArm"
	var shoulder: Vector3 = bodies[0].joint_at(joint)
	if elbow and lands > 0.0:  # Leaning all he can and still short of it: his hips go too.
		var still: float = shoulder.distance_to(target) - float(own.upper_arm) - elbow_off
		if still > 0.0:
			p.pelvis_at = Vector3(p.pelvis_at) + ((target - shoulder) * Vector3(1, 0, 1)).normalized() * minf(still, HIPS_GO) * lands
			bodies[0].pose_trunk(p)
			shoulder = bodies[0].joint_at(joint)
	var longer: float = arm / float(move.size.arm)
	for at: String in ["elbow_", "wrist_"]:
		var off: Vector3 = Basis(now.chest).inverse() * (Vector3(now[at + side]) - Vector3(now["shoulder_" + side])) * longer
		var held: Vector3 = Vector3(p[at + side])
		p[at + side] = held.lerp(shoulder + Basis(p.chest) * off, weight)
	p["shoulder_" + side] = shoulder
	if cut.has("chops"):
		_chop(p, side, shoulder, target, weight, lands, off_it, own)
	elif elbow:
		p["joint_strike_arm_" + side] = {"target": target + (shoulder - target).normalized() * elbow_off,
			"fold": (shoulder - target).normalized() + Basis(p.chest) * Vector3(-0.5 if side == "r" else 0.5, 0.4, 0.0), "weight": lands, "shoulder_reach": true}
	else:
		var there: Vector3 = target + (shoulder - target).normalized() * off_it
		p["wrist_" + side] = Vector3(p["wrist_" + side]).lerp(there, lands)
	men[0] = p
	bodies[0].follow_joints(p)


## The knee nearer his head driven into it from beside him, or the heel kicked up into the face of the man on top.
static func _leg_strike(bodies: Array[SkinnedBody], men: Array[Dictionary], hit: Dictionary) -> void:
	var by: int = LEG_STRIKES[hit.action]
	var p: Dictionary = men[by]
	var share: float = hit.share
	var stage: int = hit.stage
	for i in 2:
		bodies[i].pose_trunk(men[i])
	var head: Vector3 = point(bodies[1 - by], men[1 - by], "head")
	var side: String = "l" if Vector3(p.hip_l).distance_to(head) < Vector3(p.hip_r).distance_to(head) else "r"
	var hip: Vector3 = p["hip_" + side]
	var knee: Vector3 = p["knee_" + side]
	var ankle: Vector3 = p["ankle_" + side]
	var cocked: Vector3
	var landed: Vector3
	if by == 0:
		var shin: float = knee.distance_to(ankle)
		var toward: Vector3 = ((head - hip) * Vector3(1, 0, 1)).normalized()
		var back: Vector3 = knee - toward * KNEE_BACK + Vector3.UP * 0.06
		var into: Vector3 = head + (hip - head).normalized() * KNEE_OFF
		# His hips go in behind it as far as his thigh doesn't reach.
		var short: float = maxf(0.0, hip.distance_to(into) - hip.distance_to(knee))
		var at: Vector3 = _through(knee, back, into, stage, share)
		var lands: float = _lands_at(stage, share)
		p.pelvis_at = Vector3(p.pelvis_at) + toward * short * lands
		p["hip_" + side] = hip + toward * short * lands
		var behind: Vector3 = (hip - at).slide(Vector3.UP).normalized() if (hip - at).slide(Vector3.UP).length() > 0.05 else -toward
		p["knee_" + side] = at
		p["ankle_" + side] = ankle.lerp(at + (behind + Vector3.UP * 0.15).normalized() * shin, maxf(lands, share if stage == 0 else 0.0))
		return
	var ahead: Vector3 = ((head - hip) * Vector3(1, 0, 1)).normalized()
	cocked = hip + Vector3.UP * 0.42 - ahead * 0.02
	landed = head + (hip - head).normalized() * HEEL_OFF
	p["ankle_" + side] = _through(ankle, cocked, landed, stage, share)
	var bent: Vector3 = hip.lerp(p["ankle_" + side], 0.5) + (Vector3.UP * 0.2 - ahead * 0.3)
	p["knee_" + side] = knee.lerp(bent, 1.0 if stage == 1 else (share if stage == 0 else 1.0 - share))
	_lean(men[0], -KICKED_UP * _lands_at(stage, share), 0.0)


## Where a limb is on its way from `rest`, drawn back to `back`, to `into` and home again (ArenaView.strike_blend's stages).
static func _through(rest: Vector3, back: Vector3, into: Vector3, stage: int, share: float) -> Vector3:
	return rest.lerp(back, share) if stage == 0 else (back.lerp(into, share) if stage == 1 else into.lerp(rest, share))


static func _lands_at(stage: int, share: float) -> float:
	return 0.0 if stage == 0 else (share if stage == 1 else 1.0 - share)


## A punch or an elbow from underneath: from by his own face to the man on top's head, his shoulders coming up with it.
static func _hit_up(bodies: Array[SkinnedBody], men: Array[Dictionary], hit: Dictionary) -> void:
	var side: String = hit.letter
	var spare: String = "r" if side == "l" else "l"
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
	var cut: Dictionary = BOTTOM_STRIKES[hit.action]
	var elbow: bool = bool(cut.get("elbow", false))
	var p: Dictionary = men[1].duplicate()
	var target: Vector3 = point(bodies[0], men[0], "face")
	var own: Dictionary = bodies[1].measure()
	var arm: float = float(own.upper_arm) + float(own.forearm)
	bodies[1].pose_trunk(p)
	var was: Basis = p.chest
	var spare_was: Vector3 = bodies[1].joint_at("LeftArm" if spare == "l" else "RightArm")
	_lean_to(bodies[1], p, side, target, (float(own.upper_arm) + ELBOW_OFF) if elbow else arm + float(FIST_OFF.face), lands, cut.sits)
	# His other arm comes up with him: left where it was it would end up round his own neck.
	var spare_now: Vector3 = bodies[1].joint_at("LeftArm" if spare == "l" else "RightArm")
	var turned: Basis = Basis(p.chest) * was.inverse()
	for at: String in ["elbow_", "wrist_"]:
		p[at + spare] = spare_now + turned * (Vector3(p[at + spare]) - spare_was)
	p["shoulder_" + spare] = spare_now
	var shoulder: Vector3 = bodies[1].joint_at("LeftArm" if side == "l" else "RightArm")
	var across: float = -1.0 if side == "l" else 1.0
	var by_face: Vector3 = point(bodies[1], p, "head") + Basis(p.head) * Vector3(0.14 * across, -0.04, -0.16)
	p["wrist_" + side] = Vector3(p["wrist_" + side]).lerp(by_face, cocked)
	p["elbow_" + side] = Vector3(p["elbow_" + side]).lerp(shoulder + Basis(p.chest) * Vector3(0.14 * across, -0.24, -0.05), cocked)
	p["shoulder_" + side] = shoulder
	if elbow:  # That hand round the back of his neck, and the elbow's own hand folded across in front of his chin.
		var nape: Vector3 = point(bodies[0], men[0], "nape")
		nape += (spare_now - nape).slide(Basis(men[0].neck).y.normalized()).slide(Basis(men[0].neck).z.normalized()).normalized() * NECK_SIDE
		p["wrist_" + spare] = Vector3(p["wrist_" + spare]).lerp(nape, _going_up(hit))
		p["elbow_" + spare] = Vector3(p["elbow_" + spare]).lerp(spare_now.lerp(nape, 0.5) - Basis(p.chest) * Vector3(0.16 * across, 0.06, 0.0), _going_up(hit))
		var lands_at: Vector3 = target + (shoulder - target).normalized() * ELBOW_OFF
		p["joint_strike_arm_" + side] = {"target": lands_at,
			"fold": point(bodies[1], p, "neck") + Basis(p.chest) * Vector3(-0.2 * across, 0.02, -0.2) - lands_at, "weight": lands, "shoulder_reach": true}
	else:
		p["wrist_" + side] = Vector3(p["wrist_" + side]).lerp(target + (shoulder - target).normalized() * float(FIST_OFF.face), lands)
	men[1] = p
	bodies[1].follow_joints(p)


## A hammerfist (D628): his fist goes up over his own shoulder, forearm upright, and comes straight down on him like a
## hammer, the bottom of the fist first and the elbow leading it, not round or out at him as a punch does.
static func _chop(p: Dictionary, side: String, shoulder: Vector3, target: Vector3, weight: float, lands: float, off_it: float, own: Dictionary) -> void:
	var chest: Basis = p.chest
	var wide: Vector3 = chest.x * (-1.0 if side == "l" else 1.0)
	var ahead: Vector3 = ((target - shoulder) * Vector3(1, 0, 1)).normalized()
	var held: Vector3 = p["wrist_" + side]
	var held_elbow: Vector3 = p["elbow_" + side]
	var raised_elbow: Vector3 = shoulder + (wide * 0.55 + Vector3.UP * 0.45 + ahead * 0.5).normalized() * float(own.upper_arm)
	var raised: Vector3 = raised_elbow + (Vector3.UP - ahead * 0.35).normalized() * float(own.forearm)
	var down: Vector3 = target + (Vector3.UP * 0.6 - ahead * 0.3 + wide * 0.75).normalized() * off_it
	# Over the top and down: high for most of the way, then straight onto him.
	var over: Vector3 = Vector3(down.x, raised.y, down.z).lerp(raised, 0.35) + wide * 0.1
	var wrist: Vector3 = raised.lerp(over, lands).lerp(over.lerp(down, lands), lands)
	var reach: Vector3 = wrist - shoulder
	var bent: float = clampf(reach.length(), 0.05, (float(own.upper_arm) + float(own.forearm)) * 0.99)
	var along: float = (pow(float(own.upper_arm), 2.0) + bent * bent - pow(float(own.forearm), 2.0)) / (2.0 * bent)
	var out: Vector3 = (wide + ahead * 0.3).slide(reach.normalized()).normalized()
	var chopping: Vector3 = shoulder + reach.normalized() * along + out * sqrt(maxf(0.0, pow(float(own.upper_arm), 2.0) - along * along))
	p["wrist_" + side] = held.lerp(wrist, weight)
	p["elbow_" + side] = held_elbow.lerp(raised_elbow.lerp(chopping, smoothstep(0.0, 0.6, lands)), weight)


## How much of a strike from the bottom is on, for the two coming together for it.
static func _going_up(hit: Dictionary) -> float:
	match int(hit.stage):
		0:
			return 0.5 * float(hit.share)
		1:
			return 0.5 + 0.5 * float(hit.share)
	return 1.0 - smoothstep(0.0, 1.0, float(hit.share))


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
static func _lean_to(body: SkinnedBody, p: Dictionary, side: String, target: Vector3, reach: float, share: float, most: float = REACH_MOST) -> void:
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
	while turned < most and body.joint_at(joint).distance_to(target) > reach * 0.97:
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
