class_name StandingMotion
extends RefCounted
## One fighter on his feet, drawn from recorded motion (D611): his stance, his footwork and the moves in MOVES, at the
## fight's own timing. The stance is a real boxer's (MotionTakes), pulled toward how this man fights
## (FighterFigure.stance_for); a move is cut from a recorded one (MotionMove) and thrown from that stance, aimed where
## the fight says it goes (FighterFigure.aim_point); his feet are planted and step under him (FootPlant). Being hit and
## being rocked are added on top. Presentation only: it reads the fight and never changes it.
##
## A move that isn't in MOVES, a man down, the clinch and the ground are still drawn the older way.

## Each move's recording, and where in it (seconds) he begins, lands and is back. `arm` or `leg`: what lands ("l" or "r"
## for a man who leads with his left), `lands` the joint of it that does if not the fist or foot; `arms`: the other arms
## that do what the recorded ones did. `body`: how much of the distance he still has to go his hips take (the limb does
## the rest). `round`: how far (metres) he steps to that limb's side. `short`: how much further off the joint stops than
## where the aim is (a fist is that thick; a shin lands above the ankle, so the foot goes past). `hold`: he stays in it
## while the fight has it active, and `rewind`: he comes out of it the way he went in. `add`: what it adds to the
## recording (_lean's keys). `cover`: how far his gloves come up to his temples. `gap`: how far apart (metres) the two
## men stand when it lands as it was recorded (ArenaView.lunge_for). `below`: how far under the aim the ankle goes (a teep
## lands with the sole, above it). `straight`: a miss goes on past him, not short of him, or `over` his head by this
## much (metres). `through`: it doesn't stop on him, it swings on. `path`: where his fist (or foot) goes on its way, each [how
## far into the move, where from his shoulder (or hip): out to that side, up, ahead (metres)]. `flat`: the sole of his
## foot is level, to come down on him (D628).
const MOVES := {
	"jab": {"move": "jab_cross_hook", "begin": 0.5, "hit": 0.77, "end": 1.1, "gap": 1.15, "arm": "l", "straight": true},
	"cross": {"move": "jab_cross_hook", "begin": 0.86, "hit": 1.12, "end": 1.5, "gap": 1.12, "arm": "r", "straight": true},
	"hook": {"move": "jab_cross_hook", "begin": 1.2, "hit": 1.47, "end": 1.9, "gap": 0.85, "arm": "l", "body": 1.0, "round": 0.1},
	"body_jab": {"move": "jab_cross_hook", "begin": 0.5, "hit": 0.77, "end": 1.1, "gap": 1.12, "arm": "l", "straight": true, "add": {"lean": -0.16, "hip_y": -0.05}},
	"overhand": {"move": "jab_cross_hook", "begin": 0.86, "hit": 1.12, "end": 1.5, "gap": 1.05, "arm": "r", "straight": true, "over": 0.42, "path": [[0.4, Vector3(0.3, -0.34, -0.02)], [0.74, Vector3(0.44, 0.2, 0.24)]], "add": {"lean": -0.24, "sway": -0.16, "hip_y": -0.06}},
	"uppercut": {"move": "uppercuts", "begin": 0.62, "hit": 1.13, "end": 1.7, "gap": 1.0, "arm": "r", "body": 1.0},
	"body_hook": {"move": "liver_hook", "begin": 0.28, "hit": 0.86, "end": 1.5, "gap": 0.9, "arm": "l", "body": 1.0, "round": 0.08},
	"rear_body_hook": {"move": "bag_hooks", "begin": 0.74, "hit": 1.14, "end": 1.6, "gap": 0.85, "arm": "r", "body": 1.0, "add": {"lean": -0.1, "hip_y": -0.06}},
	"elbow": {"move": "elbow", "begin": 0.2, "hit": 0.7, "end": 1.2, "gap": 0.7, "arm": "r", "lands": "elbow_", "arms": ["l"], "body": 1.0, "short": 0.0},
	"knee": {"move": "straight_knee", "begin": 0.4, "hit": 1.02, "end": 1.7, "gap": 0.8, "leg": "r", "lands": "knee_", "arms": ["l", "r"], "body": 1.0},
	"leg_kick": {"move": "low_kick", "begin": 0.3, "hit": 0.8, "end": 1.4, "gap": 1.25, "leg": "r", "arms": ["l", "r"], "short": -0.14},
	"calf_kick": {"move": "low_kick", "begin": 0.3, "hit": 0.8, "end": 1.4, "gap": 1.3, "leg": "r", "arms": ["l", "r"], "short": -0.1},
	"body_kick": {"move": "roundhouse", "begin": 0.2, "hit": 0.94, "end": 1.6, "gap": 1.35, "leg": "r", "arms": ["l", "r"], "short": -0.14},
	"head_kick": {"move": "high_kick", "begin": 0.35, "hit": 0.87, "end": 1.6, "gap": 1.35, "leg": "r", "arms": ["l", "r"], "short": -0.08},
	"teep": {"move": "push_kick", "begin": 0.28, "hit": 0.82, "end": 1.4, "gap": 1.32, "leg": "r", "arms": ["l", "r"], "short": 0.05, "below": 0.05},
	"soccer_kick": {"move": "punt", "begin": 0.5, "hit": 0.78, "end": 1.5, "gap": 0.8, "leg": "r", "arms": ["l", "r"], "through": true},
	"stomp": {"move": "straight_knee", "begin": 0.4, "hit": 1.02, "end": 1.7, "gap": 0.7, "leg": "r", "arms": ["l", "r"], "path": [[0.66, Vector3(0.0, -0.02, 0.34)]], "flat": true, "short": -0.1},
	"feint": {"move": "jab_cross_hook", "begin": 0.5, "hit": 0.64, "end": 0.9, "arms": ["l"], "rewind": true, "add": {"hip_y": -0.05, "lean": -0.06}},
	"check_kick": {"move": "shin_block", "begin": 0.6, "hit": 0.98, "end": 1.5, "arms": ["l", "r"], "legs": ["l"], "hold": true},
	"slip": {"move": "weave", "begin": 0.28, "hit": 0.66, "end": 1.0, "arms": ["l", "r"], "hold": true, "rewind": true, "add": {"sway": -0.24, "lean": -0.08}},
	"lean_back": {"move": "slip_counter", "begin": 0.5, "hit": 0.51, "end": 0.86, "hold": true, "rewind": true, "add": {"lean": 0.62, "shift": -0.12, "hip_y": -0.07, "nod": -0.3}},
	"shoulder_roll": {"move": "slip_counter", "begin": 0.5, "hit": 0.75, "end": 1.0, "arms": ["l", "r"], "hold": true, "rewind": true, "add": {"twist": 0.3, "lean": 0.1, "arm_lead": -0.5, "hip_y": -0.04}},
	"high_guard": {"move": "high_cover", "begin": 0.0, "hit": 0.4, "end": 0.7, "arms": ["l", "r"], "hold": true, "add": {"lean": -0.08}, "cover": 0.85},
	"cover_up": {"move": "high_cover", "begin": 0.0, "hit": 0.4, "end": 0.7, "arms": ["l", "r"], "hold": true, "add": {"lean": -0.2, "hip_y": -0.04}, "cover": 1.0},
	"body_block": {"move": "high_cover", "begin": 1.2, "hit": 1.5, "end": 1.8, "arms": ["l", "r"], "hold": true, "add": {"lean": -0.1}},
	"swat_post": {"move": "parry", "begin": 0.3, "hit": 0.56, "end": 0.9, "arms": ["r"]},
}
## Moves of his feet alone, or a hand he holds out (_post): he's drawn in his stance.
const IN_STANCE: Array[String] = ["", "stance_shift", "head_post"]
## The recorded stances: the take, and the pictures of it that go round. `bladed`: how much further side on to the other
## man he stands than the recorded man did (degrees).
const STANCES := {
	"boxer": {"take": "guard2", "from": 14, "to": 46},
	"kicker": {"take": "guard3", "from": 2, "to": 40, "bladed": 22.0},
	"outside": {"take": "guard", "from": 0, "to": 58, "bladed": 18.0},
}
## Going round, the last pictures blend into the ones before the first.
const STANCE_JOIN: float = 8.0
## At range he puts his lead hand out to measure the other man now and then: this take's pictures, this often (seconds,
## at least and up to as much again), when the other man is further off than FEELS_FROM (metres).
const FEELER := {"take": "guard2", "from": 46, "to": 68}
const FEEL_EVERY: float = 3.5
const FEELS_FROM: float = 1.25
## Seconds to go from the stance into a move, back into it after, and for a move cut off by another to fade.
const INTO: float = 0.1
const BACK: float = 0.25
const FADE: float = 0.14
## What lands stays on the target this long.
const HELD_THERE: float = 0.1
## One that swings on `through` is back in the recording this long after (seconds).
const THROUGH: float = 0.16
const KNUCKLES: float = 0.05
## Covering up, his gloves are this far from the middle of his head: out, up and ahead (metres).
const TEMPLES := Vector3(0.1, 0.05, 0.1)
## Reaching out to post on the other man's head (D490), his wrist stops this far short of it (metres).
const POST_SHORT: float = 0.2
## How near the middle of the other man's head a wrist may come.
const ROUND_HEAD: float = 0.2
## He steps in (or back) at most this far (metres) for a strike, and rises or gets down at most this much for it.
const STEP_IN: float = 0.3
const STEP_BACK: float = 0.15
const RISE: float = 0.1
const DIP: float = 0.14
## How much of the older stance pulls (radians and metres on the pieces) go onto a recorded stance.
const STYLE_SHARE: float = 0.6
## How quickly (per second) his aim follows a new answer (blocked, slipped), and being hit shows.
const AIM_SPEED: float = 60.0
## It moves no quicker than this (metres a second).
const AIM_FASTEST: float = 7.0
## Until the fight says how it went, a kick or a punch is this far short of him (metres).
const KICK_WAITS: float = 0.1
const FIST_WAITS: float = 0.06
## The arm beside a kicking leg stays this far off the middle of its thigh (metres).
const ARM_OFF_THIGH: float = 0.28
## A miss: a kick or a hook falls this far short of him, a straight punch goes this far beside the middle of his head
## and on (metres).
const KICK_SHORT: float = 0.34
const FIST_SHORT: float = 0.2
const MISS_BESIDE: float = 0.27
## Past him it goes on this far, and out this much further, so his forearm clears the head too (metres, D628).
const MISS_ON: float = 0.28
const MISS_WIDER: float = 0.12
## One that goes over him passes this far beside the middle of his head.
const OVER_BESIDE: float = 0.24
const REACT_SPEED: float = 35.0
## Faster than this (metres a second) he was put somewhere else, not walking.
const MOVED: float = 5.0

## Worn out and hurt (D616), 0 to 1 over these: what's left of his tank, and how hurt a leg is that hasn't given out yet
## (a leg that has is a full limp, D144).
const GASSED := Vector2(0.42, 0.08)
const SORE := Vector2(0.45, 1.1)
## Gassed right out: his hands come down (radians), his head and chest sink, and his chest heaves this often (a second).
const GASSED_HANDS: float = 0.85
const GASSED_FOLD: float = 0.22
const GASSED_NOD: float = 0.12
const GASSED_HEAVE: float = 0.07
const GASSED_BREATHS: float = 0.85
## A full limp: his weight goes this share of the way over the good foot, he leans over it (radians), the hurt heel stays
## up (radians), and he drops this far (metres) whenever the hurt leg has to carry him.
const LIMP_OVER: float = 0.3
const LIMP_LEAN: float = 0.09
const LIMP_HEEL: float = 0.34
const LIMP_DIP: float = 0.06

## The recorded men hop in their stance: a foot has to go this high (metres) to leave the canvas, which only a kick does.
const STAYS_DOWN: float = 0.3

## His wrist is home this far (metres) ahead of his hips: by then nothing is left of pulling a punch short (D624).
const HOME: float = 0.2
## Gloves stay out of his own face and shoulders (SkinnedBody.gloves_off_himself, D624).
static var GLOVES_OFF: bool = true

const SECONDS: float = 1.0 / FightClock.TICKS_PER_SECOND

var feet := FootPlant.new()
## True while his body is drawn from here.
var on: bool = false

var _clock: float = 0.0
## When he next puts his lead hand out.
var _feel_at: float = FEEL_EVERY
var _was_at := Vector3.INF
var _travel := Vector3.ZERO
## The move he's in and the one it cut off: {id, cut, time, share, done}.
var _now := {}
var _leaving := {}
var _target := Vector3.INF
## What's added to the stance now, eased: FighterFigure's own pose keys.
var _added := {}
## How much he's limping on each leg, and how far the hurt one has dropped him, both eased.
var _limps := {"l": 0.0, "r": 0.0}
var _dropped: float = 0.0


## True if fighter i is drawn from here right now.
static func plays(sim: FightSim, i: int) -> bool:
	var f: FighterState = sim.fighters[i]
	return sim.situation.is_standing() and not f.is_down() and sim.hold().is_empty() \
		and (IN_STANCE.has(f.action_id) or MOVES.has(f.action_id))


## How far apart two men stand when strike `id` lands (metres).
static func gap_for(id: String) -> float:
	if FighterFigure.RECORDED and MOVES.has(id) and MOVES[id].has("gap"):
		return MOVES[id].gap
	return float(FighterFigure.AIMS.get(id, {}).get("contact", 0.0))


## He's being drawn some other way: the next time starts afresh.
func stop() -> void:
	if on:
		feet.clear()
		_now = {}
		_leaving = {}
		_was_at = Vector3.INF
		_added = {}
	on = false


## His joints in the world right now (SkinnedBody.follow_joints). `fraction`: how far into the tick; `delta`: fight
## seconds since the last frame; `real`: seconds on the clock, for what eases even while the fight is paused.
func pose(figure: FighterFigure, sim: FightSim, i: int, fraction: float, delta: float, real: float) -> Dictionary:
	on = true
	feet.in_the_air = STAYS_DOWN
	_clock += delta
	var f: FighterState = sim.fighters[i]
	var body: SkinnedBody = figure.body
	var southpaw: bool = figure.lead > 0.0
	var stand := Transform3D(figure.global_basis.orthonormalized(), figure.global_position * Vector3(1, 0, 1))
	_walk(stand.origin, delta)
	var picture: PackedFloat32Array = _stance(f, figure, i)
	var turned: float = deg_to_rad(float(STANCES[_kind(f)].get("bladed", 0.0)))
	var out: Dictionary = MotionTakes.pose_for(body, picture, stand.rotated_local(Vector3.UP, -turned))
	if turned != 0.0:  # Side on to him, his eyes still on him (D629).
		for part: String in ["neck", "head"]:
			out[part] = Basis(Vector3.UP, turned * (1.0 if part == "head" else 0.5)) * Basis(out[part])
	_lean(body, out, stand, _stance_pulls(f, figure), true)
	_follow_move(sim, f, fraction, delta, figure.stopped >= 0.0)
	var left := {}
	if not _leaving.is_empty():
		out = _play(body, out, stand, _leaving, Vector3.INF, left)
	var reach := {}
	if not _now.is_empty():
		var other: FighterState = sim.fighters[1 - i]
		if other.action_id == "slip" and other.phase != "recovery":  # Where his head's going, not through it as it goes.
			_now.slipped = true
		out = _play(body, out, stand, _now, _aim(figure, out, stand, southpaw, real), reach)
	_lean(body, out, stand, _hurt(sim, f, figure, i, real), false)
	if float(_added.post) > 0.01:
		_post(figure, out, stand, southpaw)
	if float(_added.hands_down) > 0.01:
		_hands_down(body, out, stand, _added.hands_down)
	if southpaw:
		out = mirrored(out, stand)
	var free: Array[String] = []
	for side: String in reach.get("free", []):
		free.append(_side(side, southpaw))
	var shares := {}
	for side: String in free:
		shares[side] = reach.share
	for side: String in left.get("free", []):  # The leg of the move he's coming out of comes down with it.
		side = _side(side, southpaw)
		if not free.has(side):
			free.append(side)
			shares[side] = left.share
	_limp(f, body, out, stand, free, real)
	var down: float = feet.settle(body, out, delta, _travel, free)
	for side: String in ["l", "r"]:
		for joint: String in ["shoulder_", "elbow_", "wrist_"]:
			out[joint + side] = Vector3(out[joint + side]) + Vector3.DOWN * down
	for side: String in free:
		out["kick_" + side] = _kick(out, side, shares[side])
	if reach.has("by"):
		var by: Vector3 = reach.by
		if southpaw:
			by -= stand.basis.x * 2.0 * by.dot(stand.basis.x)
		_land(figure, out, reach, _side(String(reach.side), southpaw), by + Vector3.UP * down * float(reach.near), stand)
	for side: String in free:
		_arm_off_thigh(out, side)
	if GLOVES_OFF:
		body.gloves_off_himself(out, -stand.basis.z)
	return out


## Which of the STANCES he stands in.
static func _kind(f: FighterState) -> String:
	var shares: Dictionary = FighterFigure.stance_shares(f)
	if float(shares.boxer) > float(shares.grappler):
		return "boxer"
	return "outside" if float(shares.outside) > 0.4 else "kicker"


## The picture of the stance he stands in.
func _stance(f: FighterState, figure: FighterFigure, i: int) -> PackedFloat32Array:
	var s: Dictionary = STANCES[_kind(f)]
	var long: float = float(s.to) - float(s.from) - STANCE_JOIN
	var at: float = fposmod(_clock * MotionTakes.fps + 17.0 * i, long)
	var p: PackedFloat32Array = MotionTakes.picture(s.take, float(s.from) + STANCE_JOIN + at)
	if at > long - STANCE_JOIN:  # Into the pictures before the first.
		p = MotionTakes.between(p, MotionTakes.picture(s.take, float(s.from) + at - (long - STANCE_JOIN)), (at - (long - STANCE_JOIN)) / STANCE_JOIN)
	if f.action_id != "" or f.is_rocked() or figure.opponent == null or figure.position.distance_to(figure.opponent.position) < FEELS_FROM:
		_feel_at = _clock + FEEL_EVERY * (1.0 + absf(sin(_clock * 7.3 + i)))
		return p
	var felt: float = (_clock - _feel_at) * MotionTakes.fps
	var feeler: float = float(FEELER.to) - float(FEELER.from)
	if felt > feeler:
		_feel_at = _clock + FEEL_EVERY * (1.0 + absf(sin(_clock * 7.3 + i)))
	elif felt > 0.0:
		var share: float = minf(smoothstep(0.0, 5.0, felt), smoothstep(0.0, 6.0, feeler - felt))
		p = MotionTakes.between(p, MotionTakes.picture(FEELER.take, float(FEELER.from) + felt), share)
	return p


## How he's travelling, for his steps.
func _walk(at: Vector3, delta: float) -> void:
	if delta <= 0.0:
		return
	var going: Vector3 = (at - _was_at) / delta if _was_at.is_finite() else Vector3.ZERO
	if going.length() > MOVED:
		going = Vector3.ZERO
	_was_at = at
	_travel = _travel.lerp(going, 1.0 - exp(-12.0 * delta))


## Keeps up with the move the fight has him in (none once it's `over`): how far through its recording he is and how much of it shows.
func _follow_move(sim: FightSim, f: FighterState, fraction: float, delta: float, over: bool) -> void:
	if not _leaving.is_empty():
		_leaving.time += delta
		_leaving.share = float(_leaving.share) - delta / FADE
		if float(_leaving.share) <= 0.0:
			_leaving = {}
	var id: String = f.action_id if MOVES.has(f.action_id) and not over else ""
	var done: float = 0.0
	if id != "":
		var into: float = clampf(sim.phase_ticks(f, id, f.phase) - f.phase_ticks_left + fraction, 0.0, maxf(1.0, sim.phase_ticks(f, id, f.phase)))
		for phase: String in ["telegraph", "windup", "active", "recovery"]:
			if phase == f.phase:
				break
			done += sim.phase_ticks(f, id, phase)
		done += into
	if String(_now.get("id", "")) != id or done < float(_now.get("done", 0.0)) - 1.5:
		if float(_now.get("share", 0.0)) > 0.05:
			_leaving = _now
		_now = {"id": id, "cut": MOVES[id]} if id != "" else {}
		_target = Vector3.INF
	if id == "":
		return
	_now.done = done
	var cut: Dictionary = _now.cut
	var out_in: float = maxf(1.0, sim.phase_ticks(f, id, "telegraph") + sim.phase_ticks(f, id, "windup"))
	var held: float = float(sim.phase_ticks(f, id, "active")) if bool(cut.get("hold", false)) else 0.0
	var back_in: float = maxf(1.0, sim.phase_ticks(f, id, "active") + sim.phase_ticks(f, id, "recovery") - held)
	var tail: float = float(cut.end) - float(cut.hit)
	if done < out_in:
		_now.since = (done - out_in) * SECONDS
		_now.time = lerpf(cut.begin, cut.hit, done / out_in)
		_now.share = smoothstep(0.0, minf(INTO, out_in * SECONDS), done * SECONDS)
		_now.near = smoothstep(0.0, 1.0, done / out_in)
		return
	var since: float = maxf(0.0, done - out_in - held) * SECONDS
	since *= maxf(1.0, tail / (back_in * SECONDS))  # He's always back when the fight says so.
	_now.since = since
	_now.time = float(cut.hit) + minf(since, tail)
	if bool(cut.get("rewind", false)):
		_now.time = lerpf(cut.hit, cut.begin, clampf(since / tail, 0.0, 1.0))
	_now.share = smoothstep(0.0, minf(BACK, tail), tail - since)
	_now.near = 1.0 - (smoothstep(0.0, THROUGH, since) if bool(cut.get("through", false)) else smoothstep(HELD_THERE, maxf(0.3, tail * 0.6), since))


## Where the move he's throwing goes, in the world, as for a man who leads with his left; INF if it goes nowhere.
func _aim(figure: FighterFigure, out: Dictionary, stand: Transform3D, southpaw: bool, delta: float) -> Vector3:
	var cut: Dictionary = _now.cut
	if not cut.has("arm") and not cut.has("leg"):
		return Vector3.INF
	var root: Vector3 = out[("shoulder_" + String(cut.arm)) if cut.has("arm") else ("hip_" + String(cut.leg))]
	var at: Vector3 = figure.aim_point(String(_now.id), _flipped(root, stand) if southpaw else root, false)
	if not at.is_finite():
		return Vector3.INF
	if southpaw:
		at = _flipped(at, stand)
	if not figure._outcome in ["covered", "checked"]:  # The aim stops short of a guard already.
		at += stand.basis.z * float(cut.get("short", KNUCKLES if cut.has("arm") else 0.0)) + Vector3.DOWN * float(cut.get("below", 0.0))
	if figure._outcome == "":
		at += stand.basis.z * (KICK_WAITS if cut.has("leg") else FIST_WAITS)
	_now.missed = figure._outcome == "missed"
	var gone: bool = _now.missed or (bool(_now.get("slipped", false)) and figure._outcome == "")
	if gone and _target.is_finite():
		at = _past(figure, stand, southpaw) if bool(cut.get("straight", false)) else _target
	_target = at if not _target.is_finite() else _target.move_toward(_target.lerp(at, 1.0 - exp(-AIM_SPEED * delta)), AIM_FASTEST * delta)
	if bool(cut.get("straight", false)):
		return _target
	return _target + stand.basis.z * (1.0 if gone else figure._miss) * (KICK_SHORT if cut.has("leg") else FIST_SHORT)


## A straight punch that misses goes on past the side of his head it's nearer to, once it's clear of it.
func _past(figure: FighterFigure, stand: Transform3D, southpaw: bool) -> Vector3:
	var head: Vector3 = figure.opponent.body.joint_at("Head")
	if southpaw:
		head = _flipped(head, stand)
	if not _now.has("side"):
		var off: float = (_target - head).dot(stand.basis.x)
		_now.side = signf(off) if absf(off) > 0.05 else (-1.0 if String(_now.cut.arm) == "l" else 1.0)
		_now.from = _target
	var beside: float = (_target - head).dot(stand.basis.x)
	var from: Vector3 = _now.from
	var over: float = float(_now.cut.get("over", 0.0))
	if over > 0.0:  # Over the top of him, just to the side of the middle of his head.
		var above: float = smoothstep(0.7, 1.0, (_target.y - head.y) / over)
		return Vector3(from.x, head.y + over, from.z) + stand.basis.x * (OVER_BESIDE * float(_now.side) - (from - head).dot(stand.basis.x)) - stand.basis.z * MISS_ON * above
	var clear: float = smoothstep(0.6, 1.0, beside * float(_now.side) / MISS_BESIDE)
	return from + stand.basis.x * ((MISS_BESIDE + MISS_WIDER * clear) * float(_now.side) - (from - head).dot(stand.basis.x)) - stand.basis.z * MISS_ON * clear


## The move `m` thrown from stance `out`, going to `target`. `reach` is filled with what's left for the limb to do.
func _play(body: SkinnedBody, out: Dictionary, stand: Transform3D, m: Dictionary, target: Vector3, reach: Dictionary) -> Dictionary:
	var cut: Dictionary = m.cut
	var move: MotionMove = MotionMove.named(cut.move)
	var share: float = clampf(m.share, 0.0, 1.0)
	var arms: Array[String] = []
	var legs: Array[String] = []
	if cut.has("arm"):
		arms.append(cut.arm)
	arms.append_array(cut.get("arms", []))
	if cut.has("leg"):
		legs.append(cut.leg)
	legs.append_array(cut.get("legs", []))
	if target.is_finite():
		var toward: Vector3 = -stand.basis.z
		var side: String = cut.get("arm", cut.get("leg", "l"))
		var aside: Vector3 = stand.basis.x * float(cut.get("round", 0.0)) * (-1.0 if side == "l" else 1.0)
		# As it will be when it lands, from where he is now: what's missing he steps, rises and reaches.
		var there: Dictionary = out.duplicate()
		there.pelvis_at = Vector3(out.pelvis_at) + aside
		var stance: Dictionary = there
		there = move.from_stance(body, there, stand, cut.hit, cut.begin, 1.0, arms, legs)
		if cut.has("add") and cut.has("path"):
			_lean(body, there, stand, cut.add, false)
		var what: String = _lands(cut) + side
		var short: Vector3 = target - Vector3(there[what])
		var step: float = clampf(short.dot(toward), -STEP_BACK, STEP_IN)
		var lean: float = float(cut.get("body", 0.6))
		var rise: float = clampf(short.y * 0.35, -DIP, RISE) if cut.has("arm") else 0.0
		out.pelvis_at = Vector3(out.pelvis_at) + (toward * step * lean + aside + Vector3.UP * rise) * share
		# His front foot goes in with him; a rear kick stands on it.
		out.ankle_l = Vector3(out.ankle_l) + (toward * step * (1.0 if cut.has("arm") else lean) + aside) * share
		var homing: float = 1.0
		if float(m.since) > 0.0:
			var thrown: float = (Vector3(there[what]) - Vector3(there.pelvis_at)).dot(toward)
			var back: Dictionary = move.from_stance(body, stance, stand, m.time, cut.begin, 1.0, arms, legs)
			if cut.has("add") and cut.has("path"):
				_lean(body, back, stand, cut.add, false)
			homing = clampf(((Vector3(back[what]) - Vector3(back.pelvis_at)).dot(toward) - HOME) / maxf(0.1, thrown - HOME), 0.0, 1.0)
			if not bool(m.get("missed", false)):  # It stays on him a moment before it comes back.
				short = target - Vector3(back[what])
		var by: Vector3 = short - toward * step * lean - Vector3.UP * rise
		if what.begins_with("wrist") and by.dot(toward) < 0.0:  # Pulled short for a man too close: less and less of it as it comes home, or his hand would end up behind his head. An elbow keeps all of it: its hand is folded back anyway.
			by *= homing
		reach.by = by * float(m.near)
		reach.near = m.near
		reach.side = side
		reach.what = what
	if share > 0.03:
		reach.free = legs
		reach.share = share
	out = move.from_stance(body, out, stand, m.time, cut.begin, share, arms, legs)
	if cut.has("add"):  # As far as the move has got.
		var part: float = share * clampf((float(m.time) - float(cut.begin)) / (float(cut.hit) - float(cut.begin)), 0.0, 1.0)
		var add := {}
		for key: String in cut.add:
			add[key] = float(cut.add[key]) * part
		_lean(body, out, stand, add, false)
	if cut.has("path"):
		_loop(body, out, stand, cut, (float(m.time) - float(cut.begin)) / (float(cut.hit) - float(cut.begin)), share)
	if cut.has("flat"):
		var foot: String = "foot_" + String(cut.leg)
		out[foot] = Basis(Quaternion(Basis(out[foot]).orthonormalized()).slerp(Quaternion(stand.basis.orthonormalized()), share))
	if cut.has("cover"):
		_cover(body, out, stand, float(cut.cover) * share)
	return out


## Takes the limb that lands along the move's `path`, `part` of the way to landing: out of the recording into it, and
## back into the recording to land (D628).
static func _loop(body: SkinnedBody, out: Dictionary, stand: Transform3D, cut: Dictionary, part: float, share: float) -> void:
	if part <= 0.0 or part >= 1.0:
		return
	var arm: bool = cut.has("arm")
	var side: String = cut.arm if arm else cut.leg
	var names: Array[String] = []
	names.assign(["shoulder_", "elbow_", "wrist_"] if arm else ["hip_", "knee_", "ankle_"])
	var root: Vector3 = out[names[0] + side]
	var wide: Vector3 = stand.basis.x * (-1.0 if side == "l" else 1.0)
	var path: Array = cut.path
	# Through its points: the recorded guard before the first, the recorded landing after the last.
	var end: Vector3 = Vector3(out[names[2] + side]) - root
	var points := PackedVector3Array([end])
	var times := PackedFloat32Array([0.0])
	for p: Array in path:
		var at: Vector3 = p[1]
		points.append(wide * at.x + Vector3.UP * at.y - stand.basis.z * at.z)
		times.append(p[0])
	points.append(end)
	times.append(1.0)
	var n: int = 0
	while part > times[n + 1]:
		n += 1
	var along: float = (part - times[n]) / (times[n + 1] - times[n])
	var before: Vector3 = points[maxi(n - 1, 0)]
	var after: Vector3 = points[mini(n + 2, points.size() - 1)]
	var to: Vector3 = points[n].cubic_interpolate(points[n + 1], before, after, along)
	var own: Dictionary = body.measure()
	var upper: float = float(own.upper_arm if arm else own.thigh)
	var lower: float = float(own.forearm if arm else own.shin)
	to = to.limit_length((upper + lower) * 0.97)
	var far: float = maxf(to.length(), absf(upper - lower) + 0.02)
	to = to.normalized() * far
	# His elbow out and up as the fist comes over; a knee ahead of him.
	var hint: Vector3 = (wide + Vector3.UP * lerpf(-0.6, 1.0, part)) if arm else -stand.basis.z + Vector3.UP * 0.5
	hint = (hint - to.normalized() * hint.dot(to.normalized())).normalized()
	var bent: float = clampf((upper * upper + far * far - lower * lower) / (2.0 * far), -upper, upper)
	var middle: Vector3 = to.normalized() * bent + hint * sqrt(maxf(0.0, upper * upper - bent * bent))
	var amount: float = smoothstep(0.0, 0.2, part) * (1.0 - smoothstep(float(Array(path.back())[0]), 1.0, part)) * share
	var was: Vector3 = out[names[1] + side]
	out[names[1] + side] = was.lerp(root + middle, amount)
	out[names[2] + side] = Vector3(out[names[2] + side]).lerp(root + to, amount)


## His gloves up to his temples, elbows in front of his ribs, `amount` of the way.
func _cover(body: SkinnedBody, out: Dictionary, stand: Transform3D, amount: float) -> void:
	body.pose_trunk(out)
	var head: Vector3 = body.joint_at("Head")
	for side: String in ["l", "r"]:
		var aside: Vector3 = stand.basis.x * (-1.0 if side == "l" else 1.0)
		var to: Vector3 = head + aside * TEMPLES.x + Vector3.UP * TEMPLES.y - stand.basis.z * TEMPLES.z
		out["wrist_" + side] = Vector3(out["wrist_" + side]).lerp(to, amount)
		out["elbow_" + side] = Vector3(out["elbow_" + side]).lerp(to - stand.basis.z * 0.06 + aside * 0.04 + Vector3.DOWN * 0.3, amount)


## His arms hanging by his sides, `amount` of the way: the fight's over (D606).
func _hands_down(body: SkinnedBody, out: Dictionary, stand: Transform3D, amount: float) -> void:
	var own: Dictionary = body.measure()
	for side: String in ["l", "r"]:
		var aside: Vector3 = stand.basis.x * (-1.0 if side == "l" else 1.0)
		var shoulder: Vector3 = out["shoulder_" + side]
		var elbow: Vector3 = shoulder + (Vector3.DOWN + aside * 0.25 + stand.basis.z * 0.1).normalized() * float(own.upper_arm)
		var wrist: Vector3 = elbow + (Vector3.DOWN - stand.basis.z * 0.5).normalized() * float(own.forearm)
		out["elbow_" + side] = Vector3(out["elbow_" + side]).lerp(elbow, amount)
		out["wrist_" + side] = Vector3(out["wrist_" + side]).lerp(wrist, amount)


## His lead hand out on the other man's head (D490).
func _post(figure: FighterFigure, out: Dictionary, stand: Transform3D, southpaw: bool) -> void:
	if figure.opponent == null or figure.opponent.body == null:
		return
	var to: Vector3 = figure.opponent.body.joint_at("Head")
	if southpaw:
		to = _flipped(to, stand)
	var shoulder: Vector3 = out.shoulder_l
	to -= (to - shoulder).normalized() * POST_SHORT
	out.wrist_l = Vector3(out.wrist_l).lerp(to, _added.post)
	out.elbow_l = Vector3(out.elbow_l).lerp(shoulder.lerp(to, 0.5) + Vector3.DOWN * 0.06, _added.post)


## Moves the limb that lands by what's left, round the front of the other man's head, not through it.
func _land(figure: FighterFigure, out: Dictionary, reach: Dictionary, side: String, by: Vector3, stand: Transform3D) -> void:
	var cut: Dictionary = _now.cut
	var arm: bool = cut.has("arm")
	var middle: String = ("elbow_" if arm else "knee_") + side
	var end: String = ("wrist_" if arm else "ankle_") + side
	var joint: bool = _lands(cut) in ["elbow_", "knee_"]
	out[end] = Vector3(out[end]) + by
	out[middle] = Vector3(out[middle]) + by * (1.0 if joint else 0.5)
	if arm and not joint and figure.opponent != null and figure.opponent.body != null:
		var head: Vector3 = figure.opponent.body.joint_at("Head") + Vector3.UP * 0.04
		var off: Vector3 = Vector3(out[end]) - head
		if off.length() < ROUND_HEAD:
			out[end] = head + (off + stand.basis.z * 0.1).normalized() * ROUND_HEAD


## The arm that swings down beside a kicking leg stays outside its thigh (D420, D627).
static func _arm_off_thigh(out: Dictionary, side: String) -> void:
	var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(out["elbow_" + side], out["wrist_" + side], out["hip_" + side], out["knee_" + side])
	var off: Vector3 = near[0] - near[1]
	if off.length() >= ARM_OFF_THIGH or off.length() < 0.01:
		return
	for joint: String in ["elbow_", "wrist_"]:
		out[joint + side] = Vector3(out[joint + side]) + off.normalized() * (ARM_OFF_THIGH - off.length())


## A leg that's kicking, before it's moved to land: how its ankle and knee were turned, for SkinnedBody.follow_joints to
## keep (D627). `front`: the way its kneecap faces, from its toes (a straight knee hardly says).
static func _kick(out: Dictionary, side: String, share: float) -> Dictionary:
	var shin: Vector3 = (Vector3(out["ankle_" + side]) - Vector3(out["knee_" + side])).normalized()
	var toes: Vector3 = Basis(out["foot_" + side]) * Vector3.FORWARD
	return {"hip": out["hip_" + side], "ankle": out["ankle_" + side], "shin": shin, "front": (toes - shin * toes.dot(shin)).normalized(), "share": share}


static func _lands(cut: Dictionary) -> String:
	return String(cut.get("lands", "wrist_" if cut.has("arm") else "ankle_"))


## How this man's stance differs from the recorded one.
func _stance_pulls(f: FighterState, figure: FighterFigure) -> Dictionary:
	var pulls: Dictionary = FighterFigure.stance_for(f)
	if STANCES[_kind(f)].has("bladed"):  # How side on he stands is settled there.
		pulls.twist = maxf(0.0, float(pulls.get("twist", 0.0)))
	for key: String in pulls:
		pulls[key] = float(pulls[key]) * STYLE_SHARE * figure.scale.y
	return pulls


## Being hit, rocked or fooled by a feint, eased in and out.
func _hurt(sim: FightSim, f: FighterState, figure: FighterFigure, i: int, delta: float) -> Dictionary:
	var hit: Dictionary = figure._hit
	var want := {
		"lean": 0.16 * float(hit.head) - FighterFigure.HIT_BODY_FOLD * float(hit.body),
		"nod": -FighterFigure.HIT_HEAD_SNAP * float(hit.head) - 0.12 * float(hit.guard),
		"look": FighterFigure.HIT_HEAD_TURN * 1.6 * float(hit.head) * figure._hit_turn * (-1.0 if figure.lead > 0.0 else 1.0),
		"hip_y": -0.05 * float(hit.body) - FighterFigure.HIT_LEG_DIP * float(hit.legs),
		"arm_lead": 0.0, "arm_rear": 0.0, "sway": 0.0, "hands_down": 0.0,
		"post": 1.0 if sim.posting(i) or (f.action_id == "head_post" and f.phase != "recovery") else 0.0,
	}
	if sim.posted(i):
		want.lean = float(want.lean) + FighterFigure.POSTED_LEAN
	if f.liver_ticks > 0:  # A liver shot taking him (D143): folded over it, his elbows clamped to his side.
		want.lean = -0.75
		want.hip_y = -0.14
		want.arm_lead = -0.5
		want.arm_rear = -0.6
	elif f.is_rocked():
		var share: float = FighterFigure.rocked_share(f)
		var buckle: float = maxf(0.0, 0.6 * sin(_clock * 2.3) + 0.5 * sin(_clock * 3.7 + 1.0) - 0.3)
		want.arm_lead = -FighterFigure.ROCKED_HANDS * share
		want.arm_rear = -FighterFigure.ROCKED_HANDS * share
		want.hip_y = float(want.hip_y) - (FighterFigure.ROCKED_DIP + FighterFigure.ROCKED_BUCKLE * buckle) * share
		want.sway = FighterFigure.ROCKED_SWAY * share * (0.7 * sin(_clock * 3.1) + 0.3 * sin(_clock * 5.3))
	elif f.bit_ticks > 0:  # Bit on a feint (D131): hands up, weight back.
		want.arm_lead = 0.3
		want.arm_rear = 0.3
		want.lean = float(want.lean) + 0.2
	else:
		var spent: float = gassed(f) * (1.0 - 0.7 * float(_now.get("share", 0.0)))
		want.arm_lead = float(want.arm_lead) - GASSED_HANDS * spent
		want.arm_rear = float(want.arm_rear) - GASSED_HANDS * 0.7 * spent
		want.nod = float(want.nod) + GASSED_NOD * spent
		want.lean = float(want.lean) - (GASSED_FOLD + GASSED_HEAVE * sin(_clock * TAU * GASSED_BREATHS)) * spent
	if figure.stopped >= 0.0:  # The fight's been stopped on the feet (D606).
		var rest: Dictionary = FighterFigure._rest_pose()
		var ends: Dictionary = FighterFigure.stopped_pose(figure.stopped_winner, figure.stopped)
		for key: String in ["lean", "hip_y"]:
			want[key] = float(ends[key]) - float(rest[key])
		want.hands_down = clampf(inverse_lerp(FighterFigure.STOPPED_COVER if not figure.stopped_winner else float(rest.arm_lead),
			FighterFigure.STOPPED_WINNER_HANDS if figure.stopped_winner else FighterFigure.STOPPED_BEATEN_HANDS, float(ends.arm_lead)), 0.0, 1.0)
	var k: float = 1.0 - exp(-(REACT_SPEED if figure.stopped < 0.0 else FighterFigure.STOPPED_SPEED) * delta)
	for key: String in want:
		_added[key] = lerpf(float(_added.get(key, 0.0)), want[key], k)
	return _added


## How gassed he looks, and how sore that leg (FighterState.LEFT_LEG or RIGHT_LEG) makes him walk: 0 to 1.
static func gassed(f: FighterState) -> float:
	return smoothstep(GASSED.x, GASSED.y, f.stamina_fraction())


static func sore(f: FighterState, leg: int) -> float:
	return 1.0 if f.limping == leg else smoothstep(SORE.x, SORE.y, f.leg_hurt(leg))


## A hurt leg (D616): he stands over the other one with its heel up, and drops when it has to carry him. A leg that's
## kicking, or the one he kicks off, does what the kick needs.
func _limp(f: FighterState, body: SkinnedBody, out: Dictionary, stand: Transform3D, free: Array[String], delta: float) -> void:
	var k: float = 1.0 - exp(-6.0 * delta)
	var worst: String = "l" if sore(f, FighterState.LEFT_LEG) >= sore(f, FighterState.RIGHT_LEG) else "r"
	for side: String in ["l", "r"]:
		var want: float = sore(f, FighterState.LEFT_LEG if side == "l" else FighterState.RIGHT_LEG) if side == worst and free.is_empty() else 0.0
		_limps[side] = lerpf(_limps[side], want, k)
	var hurt: float = _limps[worst]
	var good: String = "r" if worst == "l" else "l"
	_dropped = lerpf(_dropped, LIMP_DIP * hurt if feet.stepping(good) else 0.0, 1.0 - exp(-18.0 * delta))
	if hurt < 0.01:
		return
	var over: Vector3 = (Vector3(out["ankle_" + good]) - Vector3(out["ankle_" + worst])) * Vector3(1, 0, 1)
	var across: float = signf(over.dot(stand.basis.x))
	out.pelvis_at = Vector3(out.pelvis_at) + over * 0.5 * LIMP_OVER * hurt
	_lean(body, out, stand, {"sway": LIMP_LEAN * hurt * across, "hip_y": -_dropped}, false)
	out["foot_" + worst] = Basis(out["foot_" + worst]) * Basis(Vector3.RIGHT, -LIMP_HEEL * hurt)


## Adds to pose `out`, in the pieces' own pose keys (radians and metres; lean back and arms up are more): hip_y, lean,
## twist, sway, nod and look (his head), arm_lead and arm_rear, and with `standing` his feet's width and length.
func _lean(body: SkinnedBody, out: Dictionary, stand: Transform3D, by: Dictionary, standing: bool) -> void:
	var right: Vector3 = stand.basis.x
	var ahead: Vector3 = -stand.basis.z
	var turn := Basis(right, float(by.get("lean", 0.0))) * Basis(ahead, float(by.get("sway", 0.0)))
	var half := Basis(Quaternion.IDENTITY.slerp(Quaternion(turn), 0.5))
	var twist := Basis(Vector3.UP, -float(by.get("twist", 0.0)))
	out.pelvis = half * twist * Basis(out.pelvis)
	out.chest = turn * twist * Basis(out.chest)
	var nod := Basis(right, -float(by.get("nod", 0.0))) * Basis(Vector3.UP, float(by.get("look", 0.0)))
	out.neck = Basis(Quaternion.IDENTITY.slerp(Quaternion(nod), 0.6)) * half * Basis(out.neck)
	out.head = nod * Basis(out.head)
	out.pelvis_at = Vector3(out.pelvis_at) + Vector3.UP * float(by.get("hip_y", 0.0)) + ahead * float(by.get("shift", 0.0))
	if standing:
		var apart: Vector3 = right * float(by.get("width", 0.0)) - ahead * float(by.get("length", 0.0))
		out.ankle_l = Vector3(out.ankle_l) - apart
		out.ankle_r = Vector3(out.ankle_r) + apart
	body.pose_trunk(out)
	for side: String in ["l", "r"]:
		var was: Vector3 = out["shoulder_" + side]
		var now: Vector3 = body.joint_at(("Left" if side == "l" else "Right") + "Arm")
		var arm := Basis(right, float(by.get("arm_lead" if side == "l" else "arm_rear", 0.0)))
		for joint: String in ["elbow_", "wrist_"]:
			out[joint + side] = now + arm * half * (Vector3(out[joint + side]) - was)
		out["shoulder_" + side] = now
		out["hip_" + side] = body.joint_at(("Left" if side == "l" else "Right") + "UpLeg")


## Pose `p` the other way round, for a man who leads with his right: reflected through the line he faces along.
static func mirrored(p: Dictionary, stand: Transform3D) -> Dictionary:
	var out: Dictionary = p.duplicate()
	var other := {"l": "r", "r": "l"}
	for key: String in p:
		var to: String = key
		if key.ends_with("_l") or key.ends_with("_r"):
			to = key.left(-1) + String(other[key.right(1)])
		if p[key] is Vector3:
			out[to] = _flipped(p[key], stand)
		elif p[key] is Basis:
			var flip := Basis(Vector3.LEFT, Vector3.UP, Vector3.BACK)
			var across: Basis = stand.basis * flip * stand.basis.inverse()
			out[to] = across * Basis(p[key]) * flip
	return out


static func _flipped(at: Vector3, stand: Transform3D) -> Vector3:
	var right: Vector3 = stand.basis.x
	return at - right * 2.0 * (at - stand.origin).dot(right)


static func _side(side: String, southpaw: bool) -> String:
	return side if not southpaw else ("r" if side == "l" else "l")
