class_name WalkMotion
extends RefCounted
## A man walking about, standing, sitting or waving from recorded motion (D618): the referee all fight, both men and
## their corners before, between and after the rounds, and whoever stands about in the gym. A Walker says where he is,
## how fast he's going and what he's doing (HOLDS); his stride keeps time with the canvas going by under him, his feet
## are planted (FootPlant), and a hand that has to be somewhere (a glove, a knee, a wrist) is brought there.
## Presentation only.

## What he can be doing: the recording, and where in it (seconds) he stays, back and forth between `from` and `to`. With
## `into` and `out` he starts there and leaves by there (sitting down and getting up), `speed` times as fast as it was
## recorded. `part`: that much of it, the rest standing about. `arms`: his arms are another one's. `loose`: his feet are
## the recording's, not planted (a knee on the canvas). `rests`: sat down, his arms are as in this one.
const HOLDS := {
	"stand": {"move": "stand_about", "from": 0.2, "to": 7.2},
	"hips": {"move": "hands_on_hips", "from": 2.5, "to": 5.0},
	"watch": {"move": "crouch_ready", "from": 1.6, "to": 6.0, "part": 0.3},
	"over": {"move": "crouch_ready", "from": 1.6, "to": 6.0, "part": 0.75},
	"crouch": {"move": "crouch_ready", "from": 1.6, "to": 6.0},
	"wave": {"move": "wave_off", "from": 1.35, "to": 2.5, "speed": 1.4},
	"wave_low": {"move": "crouch_ready", "from": 1.6, "to": 6.0, "part": 0.8, "arms": "wave"},
	"sit": {"move": "sit_down", "into": 0.15, "from": 1.6, "to": 3.8, "out": 5.2, "speed": 1.6, "rests": "sit_rest"},
	"kneel": {"move": "kneel", "into": 0.3, "from": 2.2, "to": 3.6, "out": 5.0, "speed": 1.3, "loose": true},
	"tend": {"move": "tend", "from": 0.3, "to": 4.2},
	"cheer": {"move": "arms_up", "into": 0.3, "from": 0.95, "to": 1.75, "out": 2.3},
	"coach": {"move": "hands_on_hips", "from": 2.5, "to": 5.0, "speed": 0.5},
	"press": {"move": "overhead_press", "from": 2.1, "to": 7.6},
}
## Breathing and shifting about runs this fast against the recording when a hold has no `speed`.
const AT_EASE: float = 1.0
## Seconds to go from one thing into another, and for a hand to get where it's wanted.
const FADE: float = 0.35
const REACH: float = 0.3
## Going forward (or back) this fast (metres a second) he's walking, and from this fast he runs.
const WALKS := Vector2(0.1, 0.5)
const RUNS := Vector2(2.2, 2.8)
## How quickly (per second) his walk starts and stops.
const INTO_WALK: float = 9.0
## The recordings' hips are marked low, which would leave him standing about with his knees bent: upright he's raised
## this much (metres), and his legs may go this straight.
const RAISED: float = 0.02
const STRAIGHT: float = 0.997
## A knee bent less than the first (metres out of line between hip and ankle) points where his toes and hips do: on a
## nearly straight leg the recording doesn't say, and his thigh and shorts would twist round. From the second it's the
## recording's.
const KNEE_BENT := Vector2(0.05, 0.12)

var feet := FootPlant.new()
## What he's doing: {id, at (seconds of the recording), on (+1 or -1, back and forth), leaving}, and what he was: {id, at, share}.
var _now := {}
var _was := {}
var _next: String = ""
var _walking: float = 0.0
var _running: float = 0.0
## How many strides he's gone.
var _gone: float = 0.0
## For each hand that's wanted somewhere: {at, pole, share, wanted}.
var _hands := {}

static var _levels := {}


func _init() -> void:
	feet.straight = STRAIGHT


## He's been put somewhere at once: nothing carries over.
func clear() -> void:
	feet.clear()
	_now = {}
	_was = {}
	_next = ""
	_walking = 0.0
	_running = 0.0
	_hands = {}


## How long (seconds) going into a hold takes, and coming out of it.
static func into_seconds(id: String) -> float:
	var h: Dictionary = HOLDS[id]
	return (float(h.from) - float(h.get("into", h.from))) / float(h.get("speed", AT_EASE))


static func out_seconds(id: String) -> float:
	var h: Dictionary = HOLDS[id]
	return (float(h.get("out", h.to)) - float(h.to)) / float(h.get("speed", AT_EASE))


## Straight into the middle of a hold, past its way in.
func settle_in(id: String) -> void:
	_now = {"id": id, "at": float(HOLDS[id].from), "on": 1.0}
	_was = {}
	_next = id


## His joints in the world (SkinnedBody.follow_joints). `stand`: his spot on the canvas, facing -Z; `going`: metres a
## second over it. `want`: {hold, hand_l and hand_r ({world, pole} with the pole in his frame), nod and heave (degrees:
## his head down, his chest up with a breath), seat (metres his hips are off the canvas, sitting)}.
func pose(body: SkinnedBody, stand: Transform3D, going: Vector3, want: Dictionary, delta: float) -> Dictionary:
	_follow(String(want.hold), delta)
	var out: Dictionary = _held(body, _now, stand, want)
	if not _was.is_empty():
		out = _between(_held(body, _was, stand, want), out, smoothstep(0.0, 1.0, 1.0 - float(_was.share)))
	out = _walked(body, out, stand, going, delta)
	var breath := Basis(stand.basis.x, deg_to_rad(float(want.get("heave", 0.0))))
	out.chest = breath * Basis(out.chest)
	out.neck = breath * Basis(out.neck)
	out.head = Basis(stand.basis.x, deg_to_rad(float(want.get("nod", 0.0)))) * Basis(out.head)
	if HOLDS[_now.id].get("loose", false):
		feet.clear()
	else:
		# Walking ahead his recorded feet keep time with the canvas by themselves; starting, stopping, turning or going
		# sideways they're planted and stepped.
		var free: Array[String] = []
		var across: float = absf(going.dot(stand.basis.x))
		if _walking > 0.7 and across < 0.35 * going.length():
			free = ["l", "r"]
		feet.settle(body, out, delta, going, free)
	_knees_ahead(out)
	body.pose_trunk(out)
	for side: String in ["l", "r"]:
		var shoulder: Vector3 = body.joint_at(("Left" if side == "l" else "Right") + "Arm")
		out["shoulder_" + side] = shoulder
		out["elbow_" + side] = shoulder + Vector3(out["elbow_" + side])
		out["wrist_" + side] = shoulder + Vector3(out["wrist_" + side])
		_reach(out, side, want.get("hand_" + side), stand, delta)
	return out


static func _knees_ahead(out: Dictionary) -> void:
	for side: String in ["l", "r"]:
		var middle: Vector3 = Vector3(out["hip_" + side]).lerp(out["ankle_" + side], 0.5)
		var along: Vector3 = Vector3(out["hip_" + side]).direction_to(out["ankle_" + side])
		var bend: Vector3 = Vector3(out["knee_" + side]) - middle
		bend -= bend.project(along)
		var ahead: Vector3 = -Basis(out.pelvis).z - Basis(out["foot_" + side]).z
		ahead = (ahead - ahead.project(along)).normalized()
		var clear: float = smoothstep(KNEE_BENT.x, KNEE_BENT.y, bend.length()) * smoothstep(-0.2, 0.5, bend.normalized().dot(ahead))
		out["knee_" + side] = middle + (ahead * maxf(KNEE_BENT.x, bend.length())).lerp(bend, clear)


func _follow(id: String, delta: float) -> void:
	if _now.is_empty():
		settle_in(id)
	if not _was.is_empty():
		_was.share = float(_was.share) - delta / FADE
		if float(_was.share) <= 0.0:
			_was = {}
	_next = id
	var h: Dictionary = HOLDS[_now.id]
	var speed: float = float(h.get("speed", AT_EASE))
	if String(_now.id) != id:
		if h.has("out") and float(_now.at) < float(h.out):  # Out the way it was recorded first.
			_now.at = minf(float(h.out), float(_now.at) + speed * delta)
			return
		_was = {"id": _now.id, "at": _now.at, "share": 1.0}
		_now = {"id": id, "at": float(HOLDS[id].get("into", HOLDS[id].from)), "on": 1.0}
		return
	_now.at = float(_now.at) + speed * delta * float(_now.on)
	if float(_now.at) > float(h.to):
		_now.on = -1.0
		_now.at = float(h.to)
	elif float(_now.on) < 0.0 and float(_now.at) < float(h.from):
		_now.on = 1.0
		_now.at = float(h.from)


## His joints in `doing`, his arms as they are from his shoulders.
func _held(body: SkinnedBody, doing: Dictionary, stand: Transform3D, want: Dictionary) -> Dictionary:
	var h: Dictionary = HOLDS[doing.id]
	var out: Dictionary = _picture(body, h, float(doing.at), stand)
	if h.has("part"):
		var about: Dictionary = HOLDS.stand
		out = _between(_picture(body, about, lerpf(about.from, about.to, inverse_lerp(h.from, h.to, doing.at)), stand), out, h.part)
	if h.has("arms"):
		var other: Dictionary = HOLDS[h.arms]
		var long: float = float(other.to) - float(other.from)
		var arms: Dictionary = _picture(body, other, float(other.from) + pingpong((float(doing.at) - float(h.from)) * float(other.get("speed", AT_EASE)), long), stand)
		for key: String in ["elbow_l", "wrist_l", "elbow_r", "wrist_r"]:
			out[key] = arms[key]
	var upright: float = smoothstep(0.85, 0.95, Vector3(out.pelvis_at).y / body.hip_middle().y)
	out.pelvis_at = Vector3(out.pelvis_at) + Vector3.UP * RAISED * upright
	if want.has("seat") and String(doing.id) == "sit":  # Onto this stool, not the chair he sat on.
		var move: MotionMove = MotionMove.named(h.move)
		var scale: float = move.grown([body] as Array[SkinnedBody])
		var low: float = Vector3(move.men[0].pelvis_at[int(float(h.from) * move.fps)]).y * scale
		var down: float = clampf(inverse_lerp(body.hip_middle().y, low, Vector3(out.pelvis_at).y), 0.0, 1.0)
		out.pelvis_at = Vector3(out.pelvis_at) + Vector3.UP * (float(want.seat) - low) * down
		var rest: MotionMove = MotionMove.named(h.rests)
		var arms: Dictionary = _picture(body, {"move": h.rests, "from": 0.0}, pingpong(float(doing.at), rest.seconds()), stand)
		for key: String in ["elbow_l", "wrist_l", "elbow_r", "wrist_r"]:
			out[key] = Vector3(out[key]).lerp(arms[key], smoothstep(0.5, 1.0, down))
	return out


## One moment of a hold's recording, stood at `stand`.
static func _picture(body: SkinnedBody, h: Dictionary, time: float, stand: Transform3D) -> Dictionary:
	var move: MotionMove = MotionMove.named(h.move)
	var scale: float = move.grown([body] as Array[SkinnedBody])
	return _own(body, move, move.pose(0, time, stand * _level(h, move, scale), scale), scale)


## The recording's room turned so he stands at the middle facing -Z when he goes into the hold.
static func _level(h: Dictionary, move: MotionMove, scale: float) -> Transform3D:
	var key: String = "%s %s" % [h.move, h.get("into", h.from)]
	if not _levels.has(key):
		var p: Dictionary = move.pose(0, float(h.get("into", h.from)), Transform3D.IDENTITY, 1.0)
		var back: Vector3 = (Basis(p.pelvis).z * Vector3(1, 0, 1)).normalized()
		var at: Vector3 = (Vector3(p.ankle_l) + Vector3(p.ankle_r)) / 2.0 * Vector3(1, 0, 1)
		_levels[key] = Transform3D(Basis(Vector3.UP.cross(back), Vector3.UP, back), at).affine_inverse()
	var level: Transform3D = _levels[key]
	return Transform3D(level.basis, level.origin * scale)


## The recorded bend of his arms in his own arms' length, measured from the shoulder, and his own ankles over his soles.
static func _own(body: SkinnedBody, move: MotionMove, p: Dictionary, scale: float) -> Dictionary:
	var own: Dictionary = body.measure()
	var longer: float = (float(own.upper_arm) + float(own.forearm)) / (float(move.size.arm) * scale)
	for side: String in ["l", "r"]:
		for joint: String in ["elbow_", "wrist_"]:
			p[joint + side] = (Vector3(p[joint + side]) - Vector3(p["shoulder_" + side])) * longer
		p["ankle_" + side] = Vector3(p["ankle_" + side]) + Basis(p["foot_" + side]).y * (float(own.ankle_up) - float(p.ankle_up))
	p.ankle_up = own.ankle_up
	return p


## `out` on the move: a stride as long as the canvas he covers, forward or back. Sideways his planted feet step on their own.
func _walked(body: SkinnedBody, out: Dictionary, stand: Transform3D, going: Vector3, delta: float) -> Dictionary:
	var ahead: float = -going.dot(stand.basis.z)
	var k: float = 1.0 - exp(-INTO_WALK * delta)
	_walking = lerpf(_walking, smoothstep(WALKS.x, WALKS.y, absf(ahead)), k)
	_running = lerpf(_running, smoothstep(RUNS.x, RUNS.y, ahead), k)
	if _walking < 0.01:
		return out
	var walk: MotionMove = MotionMove.named("walk")
	var jog: MotionMove = MotionMove.named("jog")
	var scale: float = walk.grown([body] as Array[SkinnedBody])
	var stride: float = lerpf(walk.stride, jog.stride, _running) * scale
	_gone = fposmod(_gone + ahead * delta / stride, 1.0)
	var step: Dictionary = _own(body, walk, walk.pose(0, _gone * walk.pictures / walk.fps, stand, scale), scale)
	step.pelvis_at = Vector3(step.pelvis_at) + Vector3.UP * RAISED
	if _running > 0.01:
		step = _between(step, _own(body, jog, jog.pose(0, _gone * jog.pictures / jog.fps, stand, scale), scale), _running)
	return _between(out, step, _walking)


## His hand where it's wanted, eased there and back.
func _reach(out: Dictionary, side: String, want: Variant, stand: Transform3D, delta: float) -> void:
	var on: bool = want is Dictionary and (want as Dictionary).has("world")
	if on:
		var hand: Dictionary = _hands.get(side, {"share": 0.0})
		hand.at = Vector3((want as Dictionary).world)
		var pole: Array = (want as Dictionary).get("pole", [0, -1, 0])
		hand.pole = stand.basis * Vector3(pole[0], pole[1], pole[2]).normalized()
		_hands[side] = hand
	if not _hands.has(side):
		return
	var hand: Dictionary = _hands[side]
	hand.share = clampf(float(hand.share) + (delta if on else -delta) / REACH, 0.0, 1.0)
	if float(hand.share) <= 0.0:
		_hands.erase(side)
		return
	var share: float = smoothstep(0.0, 1.0, hand.share)
	var shoulder: Vector3 = out["shoulder_" + side]
	var to: Vector3 = hand.at
	out["elbow_" + side] = Vector3(out["elbow_" + side]).lerp(shoulder.lerp(to, 0.5) + Vector3(hand.pole) * 0.15, share)
	out["wrist_" + side] = Vector3(out["wrist_" + side]).lerp(to, share)


## `share` of the way from one set of joints to another.
static func _between(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var out: Dictionary = b.duplicate()
	for key: String in b:
		if b[key] is Vector3:
			out[key] = Vector3(a[key]).lerp(b[key], share)
		elif b[key] is Basis:
			out[key] = Basis(Quaternion(Basis(a[key]).orthonormalized()).slerp(Quaternion(Basis(b[key]).orthonormalized()), share))
		elif b[key] is float:
			out[key] = lerpf(a[key], b[key], share)
	return out
