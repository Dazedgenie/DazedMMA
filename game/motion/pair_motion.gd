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
## of the ground position they land in (the man underneath's hips at its origin, his feet toward its +Z).
static func pose(r: Dictionary, bodies: Array[SkinnedBody], tried: float, landing: float, lands: Transform3D) -> void:
	var m: Dictionary = r.cut
	var move: MotionMove = r.move
	var time: float = lerpf(r.begin, m.grip, tried) if tried < 1.0 else lerpf(m.grip, m.stuck, tried - 1.0)
	if landing >= 0.0:
		move = r.get("fall", move)
		time = lerpf(m.then.from if m.has("then") else m.stuck, m.down, landing)
	var grown: float = move.grown(bodies)
	var room: Transform3D = r.room if landing < 0.0 else r.falls
	if landing > 0.0:  # Turned on the way down to lie the way the fight has him lying.
		var hips: Vector3 = _hips(move, int(m.floor), m.down, r.southpaw) * grown
		var way: Basis = lands.basis.orthonormalized()
		if int(m.floor) == 0:  # The man doing it lies with his feet the other way.
			way = way * Basis(Vector3.UP, PI)
		var end := Transform3D(way, lands.origin - way * hips)
		room = room.interpolate_with(end, smoothstep(0.0, 1.0, landing))
	for i in 2:
		var p: Dictionary = move.pose(i, time, room, grown)
		if bool(r.southpaw):
			p = StandingMotion.mirrored(p, room)
		if i == 0 and landing < 0.0:
			var still: float = 1.0 - smoothstep(float(r.begin) + STANDS, float(m.grip) - REACHED, time)
			for key: String in MotionMove.PLACES:
				p[key] = Vector3(p[key]) + Vector3(r.ahead) * still
		bodies[i].follow_joints(p)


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
