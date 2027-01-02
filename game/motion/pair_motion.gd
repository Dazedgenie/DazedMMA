class_name PairMotion
extends RefCounted
## Two men at once from one recording (D612): a takedown drawn from a recorded pair (MotionMove) instead of the rig's
## poses, in the fight's own time. The fight screen still works out the rig's path for it (TakedownPair, ShotPair), which
## is where it starts, where it lands and what it goes back to when it's stopped; while one of MOVES is being tried or is
## landing, the bodies take this instead. Presentation only.
##
## The room of a recording is the pair frame: the man taking the other down is the first man, on its +Z side, facing -Z.

## Per move: the recording, and its seconds: `from` where it starts from out in the open and `tied` from the clinch,
## `grip` once his telegraph and wind-up are over, `stuck` how far the two fight for it while it's being decided, `down`
## the other man on the canvas. `land`: seconds from the fight deciding it to there. `settle`: seconds to ease into the
## ground position after. `floor`: who ends up underneath, as the recording counts them. `then`: a second recording for
## the way down, `from` the moment in it that carries on from `stuck`.
const MOVES := {
	"double_leg": {"move": "double_leg", "from": 0.53, "tied": 0.8, "grip": 1.05, "stuck": 1.2, "down": 1.9, "land": 0.6, "settle": 0.45, "floor": 1},
	"hip_throw": {"move": "hip_throw", "from": 0.4, "tied": 0.4, "grip": 0.98, "stuck": 1.08, "down": 1.68, "land": 0.6, "settle": 0.7, "floor": 1},
	"outside_trip": {"move": "outside_trip", "from": 0.35, "tied": 0.35, "grip": 0.8, "stuck": 0.93, "down": 1.36, "land": 0.45, "settle": 0.6, "floor": 1},
	"foot_sweep": {"move": "foot_sweep", "from": 0.45, "tied": 0.45, "grip": 0.72, "stuck": 0.9, "down": 1.4, "land": 0.45, "settle": 0.6, "floor": 1},
	"catch_kick_single": {"move": "single_leg", "from": 1.3, "tied": 1.3, "grip": 1.6, "stuck": 2.1, "down": 1.64, "land": 0.5, "settle": 0.4, "floor": 1,
		"then": {"move": "leg_lift", "from": 1.16}},
	# The judo throw onto his own back, as far as sitting down under the other man with his feet in his hips.
	"guard_pull": {"move": "stomach_throw", "from": 0.1, "tied": 0.1, "grip": 0.62, "stuck": 0.76, "down": 1.05, "land": 0.45, "settle": 0.55, "floor": 0},
	"leg_lift": {"move": "leg_lift", "from": 0.33, "tied": 0.6, "grip": 0.9, "stuck": 1.06, "down": 1.64, "land": 0.6, "settle": 0.45, "floor": 1},
}
## The moves with more than one recording, out in the open: which one he does differs from time to time.
const OTHERS := {"double_leg": "leg_lift"}
## The leg he has hold of in the catch-kick's recording, the other man's.
const CAUGHT_LEG := "l"
## The sprawl on a shot: the recording's first man is the one sprawling.
const SPRAWL := {"move": "sprawl", "from": 0.95, "to": 1.6, "drift": 1.0}

## A takedown that's stopped (D620): the same recording wound back out of the grip, with what stopped it put on top, by
## StuffPair's kinds. `back`: the second it's wound back to (its own start if there's none). The man who stopped it goes
## `away` from him (metres), `folds` over him (degrees) and has `hands` on him; the man shooting is pressed `down` and his
## head is knocked `up` (degrees). All of it is at its most `most` of the way through.
const STOPS := {
	"double_leg": {"most": 0.3, "away": 0.3, "folds": 26.0, "down": 14.0, "hands": true},
	"catch_kick_single": {"most": 0.3, "away": 0.1, "folds": 10.0, "down": 10.0, "hands": true},
	"outside_trip": {"most": 0.35, "away": 0.1, "folds": 8.0},
	"hip_throw": {"most": 0.35, "away": 0.12, "folds": 12.0},
	"guard_pull": {"most": 0.3, "folds": -10.0},
	"stopped": {"most": 0.18, "away": 0.05, "up": 46.0},
	"short": {"most": 0.3, "away": 0.42, "down": 24.0},
	"sprawled on": {"most": 0.3, "folds": 8.0, "hands": true},
}
## The share of a stop by which a man out in the open is on his way back to where the fight has him.
const SQUARES_UP: float = 0.35
## A punch or a knee into a man on his legs: how high above his own hips the knee comes at most, and how near the middle
## of the head the knee and the shin stop (metres).
const KNEE_TOP: float = 0.1
const KNEE_OFF: float = 0.15

## From out in the open, the distance he has to make up is made up while his feet are off the canvas: from this long after
## he starts to this long before he has hold (seconds of the recording).
const STANDS: float = 0.15
const REACHED: float = 0.08


## Starts `action` for `td`'s man ("by"), from where the two bodies are now (`bodies`, the man doing it first), in the
## frame `from`, and along the rig's `path`. Moves the path's landing to where the recording puts the man underneath. {} when the
## move has no recording. `southpaw`: he leads with his right, so they go the other way round. `other`: the move's other recording, if it has one.
static func start(action: String, bodies: Array[SkinnedBody], path: Array, from: Transform3D, tied: bool, southpaw: bool = false, other: bool = false) -> Dictionary:
	if other and not tied and OTHERS.has(action):
		action = OTHERS[action]
	if not MOVES.has(action) or not FighterFigure.RECORDED:
		return {}
	var m: Dictionary = MOVES[action]
	var move: MotionMove = MotionMove.named(m.move)
	var grown: float = move.grown(bodies)
	var way: Basis = from.basis.orthonormalized()
	var begin: float = m.tied if tied else m.from
	var at: Array[Vector3] = [_flat(bodies[0].hips_at()), _flat(bodies[1].hips_at())]
	var there: Array[Vector3] = [_hips(move, 0, begin, southpaw) * grown, _hips(move, 1, begin, southpaw) * grown]
	var room := Transform3D(way, at[1] - way * there[1])
	var ahead := Vector3.ZERO
	if tied:  # Already in close: round the middle of the two, where the clinch is.
		room.origin = _flat(from.origin) - way * (there[0] + there[1]) / 2.0
	else:  # He makes up whatever he's further out (or nearer) than the recorded man on the way in.
		ahead = at[0] - room * there[0]
	var out := {"cut": m, "move": move, "begin": begin, "room": room, "ahead": ahead, "southpaw": southpaw}
	var falls: Transform3D = room
	if m.has("then"):  # The way down carries on from where the other man's hips had got to.
		var next: MotionMove = MotionMove.named(m.then.move)
		falls.origin = room * (_hips(move, int(m.floor), m.stuck, southpaw) * grown) - way * _hips(next, int(m.floor), m.then.from, southpaw) * grown
		out.fall = next
	out.falls = falls
	var lies: Vector3 = falls * (_hips(out.get("fall", move), int(m.floor), m.down, southpaw) * grown)
	var last: Array = path[path.size() - 1]
	last[1] = Transform3D(Transform3D(last[1]).basis, Vector3(lies.x, 0.0, lies.z))
	return out


## Poses `bodies` (the man doing it first) for the takedown `r` (start's): `tried` how far through the attempt he is (0
## to 1 his telegraph and wind-up, to 2 while it's decided), or `landing` 0 to 1 once it has worked, `lands` the frame
## of the ground position they land in (the man underneath's hips at its origin, his feet toward its +Z). `hit`: the other
## man's strike into it, as strike_him.
static func pose(r: Dictionary, bodies: Array[SkinnedBody], tried: float, landing: float, lands: Transform3D, hit: Dictionary = {}) -> void:
	var m: Dictionary = r.cut
	var move: MotionMove = r.move
	var time: float = tried_at(r, tried)
	if landing >= 0.0:
		move = r.get("fall", move)
		time = lerpf(m.then.from if m.has("then") else m.stuck, m.down, landing)
	var grown: float = move.grown(bodies)
	var room: Transform3D = r.room if landing < 0.0 else r.falls
	if landing > 0.0:  # Turned on the way down to lie the way the fight has him lying.
		var hips: Vector3 = _hips(move, int(m.floor), m.down, r.southpaw) * grown
		var way: Basis = lands.basis.orthonormalized()  # The rig's path turns a guard pull's round already.
		var end := Transform3D(way, lands.origin - way * hips)
		room = room.interpolate_with(end, smoothstep(0.0, 1.0, landing))
	var men: Array[Dictionary] = []
	for i in 2:
		var p: Dictionary = move.pose(i, time, room, grown)
		if bool(r.southpaw):
			p = StandingMotion.mirrored(p, room)
		if i == 0 and landing < 0.0:
			_shift(p, Vector3(r.ahead) * (1.0 - smoothstep(float(r.begin) + STANDS, float(m.grip) - REACHED, time)))
		men.append(p)
	strike_him(bodies, men, hit)
	for i in 2:
		bodies[i].follow_joints(men[i])


## The second of `r`'s recording `tried` of the way through the attempt (0 to 2, as pose).
static func tried_at(r: Dictionary, tried: float) -> float:
	var m: Dictionary = r.cut
	return lerpf(r.begin, m.grip, tried) if tried < 1.0 else lerpf(m.grip, m.stuck, tried - 1.0)


## Poses `bodies` (the man who tried it first) `share` of the way through being stopped (`stop`, one of STOPS), from as far
## as the attempt had got (`tried`) back out to where they started: in the clinch, or on the two spots `ends` in the open.
## `sprawled`: the sprawl's room and how long it was held, when that's what stopped it. `hit`: the other man's strike, as
## ClinchMotion.pose has them.
static func pose_stopped(r: Dictionary, bodies: Array[SkinnedBody], stop: String, share: float, tried: float, ends: Array[Vector3], sprawled: Dictionary, hit: Dictionary) -> void:
	var cut: Dictionary = STOPS[stop]
	var move: MotionMove = r.move
	var room: Transform3D = r.room
	var flipped: bool = r.southpaw
	var order: Array[int] = [0, 1]
	var time: float = lerpf(tried_at(r, tried), r.begin, smoothstep(0.0, 1.0, share))
	if not sprawled.is_empty():  # Out of the sprawl: his feet come back under him over the other man.
		move = MotionMove.named(SPRAWL.move)
		room = sprawled.room
		flipped = false
		order = [1, 0]
		time = lerpf(minf(float(SPRAWL.from) + float(sprawled.held), move.seconds()), SPRAWL.from, smoothstep(0.0, 0.8, share))
	var grown: float = move.grown(bodies)
	var men: Array[Dictionary] = []
	for who: int in order:
		var p: Dictionary = move.pose(who, time, room, grown)
		men.append(StandingMotion.mirrored(p, room) if flipped else p)
	var off: Vector3 = ((Vector3(men[1].pelvis_at) - Vector3(men[0].pelvis_at)) * Vector3(1, 0, 1)).normalized()
	var on: float = smoothstep(0.0, cut.most, share) * (1.0 - smoothstep(cut.most, 1.0, share))
	if sprawled.is_empty():  # He's where the attempt had brought him.
		var still: float = 1.0 - smoothstep(float(r.begin) + STANDS, float(r.cut.grip) - REACHED, tried_at(r, tried))
		_shift(men[0], Vector3(r.ahead) * still)
	_shift(men[1], off * float(cut.get("away", 0.0)) * on)
	if ends.size() == 2:  # Each back to where the fight has him standing.
		var squares: float = smoothstep(SQUARES_UP, 1.0, share)
		for i in 2:
			_shift(men[i], (ends[i] - Vector3(men[i].pelvis_at)) * Vector3(1, 0, 1) * squares)
	GroundMotion._lean(men[1], float(cut.get("folds", 0.0)) * on, 0.4)
	GroundMotion._lean(men[0], float(cut.get("down", 0.0)) * on, 0.2)
	if cut.has("up"):
		GroundMotion._lean(men[0], -float(cut.up) * 0.5 * on, 0.2)
		GroundMotion._chin(men[0], float(cut.up) * 0.7 * on)
	GroundMotion.part_heads(bodies, men)
	strike_him(bodies, men, hit)
	for i in 2:
		bodies[i].follow_joints(men[i])
	if cut.get("hands", false) and on > 0.02:
		_hands_on(bodies, men, on, String(hit.get("letter", "")))


## The man on his feet's strike into the man on his legs (`hit`, {} for none), put on `men` before they're followed.
static func strike_him(bodies: Array[SkinnedBody], men: Array[Dictionary], hit: Dictionary) -> void:
	if hit.is_empty():
		return
	for i in 2:
		bodies[i].pose_trunk(men[i])
	if not StuffPair.KNEES.has(hit.action):
		ClinchMotion._punch(bodies, men, 1, hit.merged({"action": "short_body_hook" if String(hit.action).contains("body")
			else ("short_uppercut" if String(hit.action).contains("uppercut") else "short_hook")}, true))
		return
	var p: Dictionary = men[1]
	var side: String = hit.letter
	var head: Vector3 = GroundMotion.point(bodies[0], men[0], "head")
	var hip: Vector3 = p["hip_" + side]
	var knee: Vector3 = p["knee_" + side]
	var thigh: float = float(bodies[1].measure().thigh)
	var shin: float = float(bodies[1].measure().shin)
	var into: Vector3 = head + (hip - head).normalized() * KNEE_OFF
	into.y = minf(into.y, hip.y + KNEE_TOP)
	var ahead: Vector3 = ((head - hip) * Vector3(1, 0, 1)).normalized()
	var drawn: Vector3 = hip + (Vector3.DOWN - ahead * 0.35).normalized() * thigh
	var at: Vector3 = GroundMotion._through(knee, drawn, into, int(hit.stage), hit.share)
	at = hip + (at - hip).normalized() * thigh
	var lands: float = GroundMotion._lands_at(int(hit.stage), hit.share)
	var up: float = hit.share if int(hit.stage) == 0 else (1.0 if int(hit.stage) == 1 else 1.0 - float(hit.share))
	GroundMotion._lean(p, -14.0 * lands, 0.5)
	p["knee_" + side] = at
	p["ankle_" + side] = Vector3(p["ankle_" + side]).lerp(at + (Vector3.DOWN - ahead * lerpf(1.2, 0.5, lands)).normalized() * shin, up)
	p["foot_" + side] = Basis(p["foot_" + side]) * Basis(Vector3.RIGHT, -0.6 * up)


## His hands on the shoulders of the man on his legs, `share` of the way there, but not the one that's hitting.
static func _hands_on(bodies: Array[SkinnedBody], men: Array[Dictionary], share: float, busy: String) -> void:
	for side: String in ["l", "r"]:
		if side == busy:
			continue
		var at: Vector3 = ClinchMotion.point(bodies[0], men[0], "shoulder_r" if side == "l" else "shoulder_l", Vector3(0.0, 0.06, 0.02))
		at = bodies[1].joint_at("LeftHand" if side == "l" else "RightHand").lerp(at, smoothstep(0.0, 0.6, share))
		GroundMotion._reach(bodies[1], men[1], side, at, Basis(men[1].chest) * Vector3(-1.0 if side == "l" else 1.0, -0.5, 0.0))


static func _shift(p: Dictionary, by: Vector3) -> void:
	for key: String in MotionMove.PLACES:
		p[key] = Vector3(p[key]) + by


## The sprawl on `bodies` (the man sprawling first), `since` seconds after it caught the shot, in `room`.
static func pose_sprawl(bodies: Array[SkinnedBody], since: float, room: Transform3D) -> void:
	var move: MotionMove = MotionMove.named(SPRAWL.move)
	var time: float = minf(float(SPRAWL.from) + since, move.seconds())
	var grown: float = move.grown(bodies)
	for i in 2:
		bodies[i].follow_joints(move.pose(i, time, room, grown))


## Where the sprawl's recording stands for the two as they are now: `way` +Z toward the man sprawling, the man who shot
## where he is.
static func sprawl_room(bodies: Array[SkinnedBody], way: Basis) -> Transform3D:
	var move: MotionMove = MotionMove.named(SPRAWL.move)
	return Transform3D(way, _flat(bodies[1].hips_at()) - way * _hips(move, 1, SPRAWL.from) * move.grown(bodies))


static func _hips(move: MotionMove, who: int, time: float, southpaw: bool = false) -> Vector3:
	var at: Vector3 = _flat(move.men[who].pelvis_at[clampi(roundi(time * move.fps), 0, move.pictures - 1)])
	return at * Vector3(-1, 0, 1) if southpaw else at


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
