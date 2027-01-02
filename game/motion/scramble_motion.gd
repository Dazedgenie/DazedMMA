class_name ScrambleMotion
extends RefCounted
## Scrambles, the ways off the ground, being hauled back down and following a dropped man down (D622), made from the
## nearest recordings: nobody recorded two men doing them. Each man goes from the recorded position he's in, through a
## recorded man kneeling, getting up or sitting back (played backwards where it's the other way), into the recorded
## position he ends in, over the timing and the spots the older poses (ScramblePair, ShotPair) work out.
## Presentation only.
##
## `way` (ArenaView._pose_scrambling) is how far it has got: x, its path's key, and last; frame, the move's own frame
## (+Z toward the "a" man); from, the two as they started; lands, the two as they'll land, for a move that ends on the
## canvas; stands, where each stands at the end of the others; southpaw, each.

## On their knees fighting for it: the recorded man and second, where his hips are in the frame, how far he's leaned
## forward (degrees).
const KNEELS: Array[Dictionary] = [
	{"move": "kneel", "time": 1.6, "at": Vector3(0.1, 0.0, 0.42), "lean": 30.0},
	{"move": "up_from_front", "time": 2.35, "at": Vector3(-0.1, 0.0, -0.46), "lean": -12.0},
]
## The two of them pulling and pushing: degrees, and how fast.
const TUGS: float = 7.0
const TUG_SPEED: float = 2.6
## Driven back off his knees: the second of `sit_back` he's sat at when the other man comes over the top, and where.
const SAT_AT: float = 2.7
const SAT := Vector3(-0.06, 0.0, -0.6)
const DRIVES := Vector3(0.06, 0.0, 0.1)
const DRIVE_LEAN: float = 46.0
## The man who isn't the one getting up: how far into the move he starts coming up too (a path key).
const LATER: float = 0.7
## Sat against the fence, his hips this far in from the move's frame (metres).
const WALL_HIPS: float = -0.12
## Lying flat when he's left down there, the second of `sit_back`.
const LEFT_DOWN: float = 4.1
## Dropping onto a man who's down: a recorded man getting up off his knees, played backwards, over this much of the way.
const DROPS := {"move": "up_from_front", "from": 2.35, "to": 4.2, "kneeling": true}
const DROP_KEYS: float = 1.3
## He pulls up this far in front of a man who's got back up (metres), from his hips this high to this high.
const SHORT_OF_HIM: float = 0.8
const SITS: float = 0.3
const STANDS: float = 0.65
## A knee, elbow or hand is never lower than this (metres).
const ON_CANVAS: float = 0.05


## Both on their knees tied up, `clock` seconds into it, `bodies` and the frame's +Z man first.
static func kneeling(bodies: Array[SkinnedBody], frame: Transform3D, clock: float) -> Array[Dictionary]:
	var men: Array[Dictionary] = []
	for i in 2:
		var k: Dictionary = KNEELS[i]
		var faces: Basis = frame.basis.orthonormalized() * Basis(Vector3.UP, PI * i)
		var p: Dictionary = _man(bodies[i], k.move, k.time, Transform3D(faces, frame * Vector3(k.at)))
		var tug: float = sin(clock * TUG_SPEED) * TUGS * (1.0 if i == 0 else -1.0) + sin(clock * 1.1 + i) * TUGS * 0.4
		GroundMotion._lean(p, float(k.lean) + tug, 0.25)
		men.append(p)
	return men


static func pose_kneeling(bodies: Array[SkinnedBody], frame: Transform3D, clock: float) -> void:
	_put(bodies, kneeling(bodies, frame, clock), 1.0)


## Poses `bodies` (the "a" man first) part of the way through `move`, one of ScramblePair's or following him down.
static func pose(move: String, bodies: Array[SkinnedBody], way: Dictionary) -> void:
	var men: Array[Dictionary] = _through(move, bodies, way)
	var tied: float = 0.0
	if move == "scramble":
		tied = 1.0 - smoothstep(1.0, 1.7, float(way.x))
	elif move == "scramble_up":
		tied = 1.0 - smoothstep(0.2, 0.9, float(way.x))
	_put(bodies, men, tied)


## Hauled back down (D603): what he'd got through of the way up played back, into the position they're in. `done` 0 to
## 1; `way` as it was when he was stopped, `back` the two where they end up.
static func pose_hauled(move: String, bodies: Array[SkinnedBody], way: Dictionary, back: Array[Dictionary], done: float) -> void:
	var was: Dictionary = way.duplicate()
	was.x = float(way.x) * (1.0 - done)
	var men: Array[Dictionary] = _through(move, bodies, was)
	var share: float = smoothstep(0.25, 1.0, done)
	for i in 2:
		men[i] = GroundMotion.mixed(men[i], back[i], share)
	_put(bodies, men, 0.0)


## Nothing there to dive on: back up off his knees, and the other man up too, or still going down or
## getting up (`way.down`). `got`: the key he'd got to.
static func pose_missed(bodies: Array[SkinnedBody], way: Dictionary, got: float, done: float) -> void:
	var men: Array[Dictionary] = _through("follow_down", bodies, way.merged({"x": got}, true))
	var at: float = lerpf(1.0 - smoothstep(0.0, 1.0, got / DROP_KEYS), 1.0, smoothstep(0.0, 1.0, done))
	men[0] = _up(bodies[0], DROPS, at, _drops_at(way), way.stands[0], way.southpaw[0])
	var still_down: bool = way.get("down", false)
	men[1] = way.from[1] if still_down else GroundMotion.mixed(way.from[1],
		_up(bodies[1], DownMotion.UPS.rise_back, 1.0, DownMotion._lies(way.from[1]), way.stands[1], way.southpaw[1]), smoothstep(0.0, 0.6, done))
	_put(bodies, men, 0.0)


## The man left on his back kicking up at the one standing over him: `amount` of the way out to in front of his face,
## `missed` (0 to 1) past the side of it.
static func kick_up(bodies: Array[SkinnedBody], way: Dictionary, side: String, amount: float, missed: float) -> void:
	var men: Array[Dictionary] = _through("stand_up", bodies, way)
	_put(bodies, men, 0.0)
	var head: Vector3 = ClinchMotion.point(bodies[0], men[0], "head", Vector3.ZERO)
	var hip: Vector3 = bodies[1].joint_at("LeftUpLeg" if side == "l" else "RightUpLeg")
	var out: Vector3 = Basis(men[1].pelvis).x * (-1.0 if side == "l" else 1.0)
	var front: Vector3 = ((hip - head) * Vector3(1, 0, 1)).normalized()
	var at: Vector3 = head + front * 0.19 + out * (0.08 + missed * 0.35)
	GroundMotion._leg(bodies[1], men[1], side, Vector3(men[1]["ankle_" + side]).lerp(at, amount), Vector3.UP + out * 0.65, bodies[0].trunk())
	bodies[1].follow_joints(men[1])


## The two of them at `way.x`.
static func _through(move: String, bodies: Array[SkinnedBody], way: Dictionary) -> Array[Dictionary]:
	var x: float = way.x
	var last: float = way.last
	var frame: Transform3D = way.frame
	var from: Array[Dictionary] = way.from
	var men: Array[Dictionary] = []
	match move:
		"scramble":
			var driving: Dictionary = _man(bodies[0], KNEELS[0].move, KNEELS[0].time, Transform3D(frame.basis.orthonormalized(), frame * DRIVES))
			GroundMotion._lean(driving, DRIVE_LEAN, 0.3)
			var sat: Dictionary = _man(bodies[1], "sit_back", lerpf(1.9, SAT_AT + 0.5, clampf(x / 1.6, 0.0, 1.0)),
				Transform3D(frame.basis.orthonormalized() * Basis(Vector3.UP, PI), frame * SAT))
			for i in 2:
				var on: Dictionary = GroundMotion.mixed(from[i], driving if i == 0 else sat, smoothstep(0.0, 1.0, x))
				men.append(GroundMotion.mixed(on, way.lands[i], smoothstep(0.7, last, x)))
		"follow_down":
			var down: Dictionary = _up(bodies[0], DROPS, 1.0 - smoothstep(0.0, 1.0, x / DROP_KEYS), _drops_at(way), way.stood, way.southpaw[0])
			men.append(GroundMotion.mixed(down, way.lands[0], smoothstep(0.7, last, x)))
			men.append(GroundMotion.mixed(from[1], way.lands[1], smoothstep(0.6, last, x)))
		"scramble_up":
			men.append(_rises(bodies, 0, "scramble_up", way, 0.0))
			men.append(_rises(bodies, 1, "scramble_up", way, LATER))
		"get_up":
			men.append(_rises(bodies, 0, "stand_up", way, LATER))
			men.append(_rises(bodies, 1, "get_up", way, 0.0))
		"get_up_fence":
			men.append(_rises(bodies, 0, "stand_up", way, 1.0))
			var wall := Transform3D(frame.basis.orthonormalized() * Basis(Vector3.UP, PI), frame * Vector3(0.0, 0.0, WALL_HIPS))
			var share: float = clampf((x - 0.8) / (last - 0.8), 0.0, 1.0)
			var up: Dictionary = _up(bodies[1], DownMotion.UPS.get_up_fence, share, wall, way.stands[1], way.southpaw[1])
			men.append(GroundMotion.mixed(from[1], up, smoothstep(0.0, 1.0, x)))
		"stand_up":
			men.append(_rises(bodies, 0, "stand_up", way, 0.0))
			var flat: Dictionary = _man(bodies[1], "sit_back", LEFT_DOWN, DownMotion._lies(from[1]), true, way.southpaw[1])
			men.append(GroundMotion.mixed(from[1], flat, smoothstep(0.3, last, x)))
	return men


## Where the man following him down gets to on his knees: where he'll kneel over him, or short of him the further up the
## other man already is.
static func _drops_at(way: Dictionary) -> Transform3D:
	var at: Transform3D = DownMotion._faces(way.lands[0])
	var his: Vector3 = way.from[1].pelvis_at
	var short: Vector3 = Vector3(his.x, 0.0, his.z) + Basis(Transform3D(way.stood).basis).z * SHORT_OF_HIM
	at.origin = at.origin.lerp(short, smoothstep(SITS, STANDS, his.y))
	return at


## Man `i` getting up (`rise`, one of DownMotion.UPS) from where he started to where he stands, from key `after` on.
static func _rises(bodies: Array[SkinnedBody], i: int, rise: String, way: Dictionary, after: float) -> Dictionary:
	var up: Dictionary = DownMotion.UPS[rise]
	var was: Dictionary = way.from[i]
	var lies: Transform3D = DownMotion._faces(was) if up.get("kneeling", false) else DownMotion._lies(was)
	var share: float = clampf((float(way.x) - after) / (float(way.last) - after), 0.0, 1.0)
	var p: Dictionary = _up(bodies[i], up, share, lies, way.stands[i], way.southpaw[i])
	return GroundMotion.mixed(was, p, smoothstep(0.0, 1.0, (float(way.x) - after * 0.5) / 0.8))


static func _up(body: SkinnedBody, rise: Dictionary, share: float, lies: Transform3D, own: Transform3D, southpaw: bool) -> Dictionary:
	var p: Dictionary = DownMotion._up(body, rise, share, lies, own, southpaw)
	var move: MotionMove = MotionMove.named(rise.move)
	move.fit_arms(body, p, move.grown([body] as Array[SkinnedBody]))
	return p


## The recorded man at `time`, his hips over `at`, facing its -Z (`lying`: his head toward its +Z).
static func _man(body: SkinnedBody, named: String, time: float, at: Transform3D, lying: bool = false, flipped: bool = false) -> Dictionary:
	var move: MotionMove = MotionMove.named(named)
	var grown: float = move.grown([body] as Array[SkinnedBody])
	var there: Dictionary = DownMotion._at(move, time, Transform3D.IDENTITY, grown, flipped)
	var is_at: Transform3D = DownMotion._lies(there) if lying else DownMotion._faces(there)
	var flat := Transform3D(at.basis, at.origin * Vector3(1, 0, 1))
	var p: Dictionary = DownMotion._at(move, time, flat * is_at.affine_inverse(), grown, flipped)
	move.fit_arms(body, p, grown)
	return p


## Puts them on the bodies, `tied` of the way onto each other: the first man's hands behind his neck and on his arm, the
## other's round his waist.
static func _put(bodies: Array[SkinnedBody], men: Array[Dictionary], tied: float) -> void:
	GroundMotion.part_heads(bodies, men)
	for i in 2:
		for joint: String in ["knee_l", "knee_r", "elbow_l", "elbow_r", "wrist_l", "wrist_r"]:  # Part-way between two poses can dip under.
			var at: Vector3 = men[i][joint]
			at.y = maxf(at.y, ON_CANVAS)
			men[i][joint] = at
		bodies[i].follow_joints(men[i])
	if tied <= 0.0:
		return
	var grips: Array[Array] = [
		[0, "l", "upper_r", Vector3(0.0, 0.0, 0.0), Vector3(-1.0, -0.6, 0.0)],
		[0, "r", "nape", Vector3(0.0, 0.02, 0.02), Vector3(1.0, -0.5, 0.0)],
		[1, "l", "shoulder_r", Vector3(0.0, 0.0, 0.05), Vector3(-1.0, -0.3, 0.0)],
		[1, "r", "waist_l", Vector3(0.0, 0.05, 0.05), Vector3(1.0, -0.6, 0.0)],
	]
	for g: Array in grips:
		var i: int = g[0]
		var side: String = g[1]
		var hand: Vector3 = bodies[i].joint_at("LeftHand" if side == "l" else "RightHand")
		var at: Vector3 = ClinchMotion.point(bodies[1 - i], men[1 - i], g[2], g[3])
		GroundMotion._reach(bodies[i], men[i], side, hand.lerp(at, tied), Basis(men[i].chest) * Vector3(g[4]))
