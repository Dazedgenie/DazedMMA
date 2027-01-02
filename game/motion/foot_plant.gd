class_name FootPlant
extends RefCounted
## Keeps a man's feet on the canvas while recorded motion plays (D610). A foot stands still on its ball, free to turn
## and to lift its heel, until the motion wants it somewhere else; then it is picked up, carried there and set down, one
## foot at a time. His hips come down until both legs reach. Without it, motion put on a body of other sizes, or a
## punch stepped into, leaves him sliding or hanging over the canvas.
##
## One of these belongs to each man. Run `settle` on his joints (SkinnedBody.follow_joints) each frame before posing.

## How far (metres) the motion may want a foot from where it stands before it takes a step.
const LOOSE: float = 0.07
## With the other foot in the air he waits, unless it's this far out.
const TORN: float = 0.3
## A step takes this long (seconds), and however far the motion runs off meanwhile a foot goes no faster than this
## (metres a second) to catch it.
const STEP_SECONDS: float = 0.18
const STEP_FAST: float = 3.2
## How high (metres) a step lifts the ball of the foot: a short one this share of its length, a long one LIFT_MAX.
const LIFT_SHARE: float = 0.25
const LIFT_MAX: float = 0.04
## When he's on the move a step lands this far ahead of him (seconds of his travel), so his weight comes onto it.
const LEAD: float = 0.14
## Slower than this (metres a second) he's standing.
const STILL: float = 0.15
## A ball of the foot this high in the motion itself is off the canvas (a kick, a knee, a hop): it's left alone.
const IN_THE_AIR: float = 0.07
## How straight a leg may be, hip to ankle over its length, and how far up on the ball of his foot he may go (radians).
const REACH: float = 0.985
const HEEL_MAX: float = 0.85
## His hips come down at most this far (metres) for a foot; further, and the foot is dragged after him.
const SINK_MAX: float = 0.11

## How straight his legs may go (REACH for a fighter, straighter for a man just standing or walking).
var straight: float = REACH

## For each side: where its ball stands, and while it steps, where it left from and how long ago.
var _at := {}
var _from := {}
var _since := {}


## Feet that stood somewhere else (he was moved, or has just got up) start again from where the motion has them.
func clear() -> void:
	_at.clear()
	_from.clear()


## True while that foot ("l" or "r") is off the canvas in a step.
func stepping(side: String) -> bool:
	return _from.has(side)


## Changes the feet, knees and hips of `pose` so he stands on the canvas. Returns how far his hips came down. `travel`
## is how he's moving round the cage (metres a second): the foot on that side steps first and the other comes after.
## A leg in `free` is kicking, or up: it goes where the motion has it.
func settle(body: SkinnedBody, pose: Dictionary, delta: float, travel: Vector3 = Vector3.ZERO, free: Array[String] = []) -> float:
	var order: Array[String] = ["l", "r"]
	if (Vector3(pose.ankle_r) - Vector3(pose.ankle_l)).dot(travel) > 0.0:
		order = ["r", "l"]
	for side: String in order:
		if free.has(side):
			_at.erase(side)
			_from.erase(side)
			continue
		_place(body, pose, side, delta, travel if travel.length() > STILL else Vector3.ZERO)
	body.pose_trunk(pose)
	var down: float = 0.0
	for side: String in ["l", "r"]:
		var need: float = _stretch(body, pose, side)
		if need > SINK_MAX:
			_drag(body, pose, side)
			need = minf(_stretch(body, pose, side), SINK_MAX)
		down = maxf(down, need)
	pose.pelvis_at = Vector3(pose.pelvis_at) + Vector3.DOWN * down
	return down


func _place(body: SkinnedBody, pose: Dictionary, side: String, delta: float, travel: Vector3) -> void:
	var toe: Vector3 = body.rest_of(_long(side) + "ToeBase").origin
	var ankle: Vector3 = body.rest_of(_long(side) + "Foot").origin
	var foot := Basis(pose["foot_" + side])
	var wanted: Vector3 = Vector3(pose["ankle_" + side]) + foot * (toe - ankle)
	if wanted.y - toe.y > IN_THE_AIR:
		_at.erase(side)
		_from.erase(side)
		return
	wanted.y = toe.y
	if not _at.has(side):
		_at[side] = wanted
	var other: String = "r" if side == "l" else "l"
	var off: float = wanted.distance_to(_at[side])
	if not _from.has(side) and off > LOOSE and (not _from.has(other) or float(_since[other]) > STEP_SECONDS * 0.7 or off > TORN):
		_from[side] = _at[side]
		_since[side] = 0.0
	if _from.has(side):
		wanted += travel * LEAD
		_since[side] += delta
		var part: float = minf(1.0, float(_since[side]) / STEP_SECONDS)
		var on: Vector3 = Vector3(_at[side])
		on.y = toe.y
		on = on.move_toward(Vector3(_from[side]).lerp(wanted, smoothstep(0.0, 1.0, part)), STEP_FAST * delta)
		var left: float = on.distance_to(wanted)
		var up: float = minf(Vector3(_from[side]).distance_to(wanted) * LIFT_SHARE, LIFT_MAX) * sin(PI * part)
		_at[side] = on + Vector3.UP * maxf(up, minf(left * LIFT_SHARE, LIFT_MAX) if part >= 1.0 else 0.0)
		if part >= 1.0 and left < 0.005:
			_at[side] = on
			_from.erase(side)
	# On the canvas a foot only turns and lifts its heel: it doesn't roll, and its toes don't dig in or point up.
	var ahead: Vector3 = foot * Vector3.FORWARD
	_set_foot(body, pose, side, atan2(-ahead.x, -ahead.z), clampf(-asin(clampf(ahead.y, -1.0, 1.0)), 0.0, HEEL_MAX))


## His back heel comes up first when a leg is too short for where his hips are; what that doesn't give, his hips do.
## Returns how far (metres) they have to come down.
func _stretch(body: SkinnedBody, pose: Dictionary, side: String) -> float:
	if not _at.has(side):
		return 0.0
	var hip: Vector3 = body.joint_at(_long(side) + "UpLeg")
	var own: Dictionary = body.measure()
	var reach: float = (float(own.thigh) + float(own.shin)) * straight
	var ahead: Vector3 = Basis(pose["foot_" + side]) * Vector3.FORWARD
	var yaw: float = atan2(-ahead.x, -ahead.z)
	var heel: float = -asin(clampf(ahead.y, -1.0, 1.0))
	# Only a foot behind him pushes off its ball.
	var behind: bool = (Vector3(_at[side]) - hip).dot(Basis(pose.pelvis) * Vector3.FORWARD) < 0.0
	while behind and heel < HEEL_MAX and hip.distance_to(pose["ankle_" + side]) > reach:
		heel += 0.04
		_set_foot(body, pose, side, yaw, heel)
	var gap: Vector3 = hip - Vector3(pose["ankle_" + side])
	var across: float = minf(Vector2(gap.x, gap.z).length(), reach - 0.01)
	return maxf(0.0, gap.y - sqrt(reach * reach - across * across))


## Slides the foot toward him until its leg reaches with his hips SINK_MAX lower.
func _drag(body: SkinnedBody, pose: Dictionary, side: String) -> void:
	var hip: Vector3 = body.joint_at(_long(side) + "UpLeg") + Vector3.DOWN * SINK_MAX
	var own: Dictionary = body.measure()
	var reach: float = (float(own.thigh) + float(own.shin)) * straight
	var ankle: Vector3 = pose["ankle_" + side]
	var out: Vector3 = (ankle - hip) * Vector3(1, 0, 1)
	var far: float = sqrt(maxf(0.0, reach * reach - pow(hip.y - ankle.y, 2.0)))
	if out.length() <= far:
		return
	var pull: Vector3 = out.normalized() * (far - out.length())
	_at[side] = Vector3(_at[side]) + pull
	pose["ankle_" + side] = ankle + pull


func _set_foot(body: SkinnedBody, pose: Dictionary, side: String, yaw: float, heel: float) -> void:
	var toe: Vector3 = body.rest_of(_long(side) + "ToeBase").origin
	var ankle: Vector3 = body.rest_of(_long(side) + "Foot").origin
	var foot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -heel)
	pose["foot_" + side] = foot
	pose["ankle_" + side] = Vector3(_at[side]) - foot * (toe - ankle)


static func _long(side: String) -> String:
	return "Left" if side == "l" else "Right"
