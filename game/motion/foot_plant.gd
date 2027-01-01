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
## A stepping foot moves this fast (metres a second): quick while it has far to go, slowing as it comes down.
const STEP_FAST: float = 3.2
const STEP_SLOW: float = 0.8
const SLOWS_OVER: float = 0.08
## It lifts its ball by this share of how far it has come or has to go, whichever is less, up to this high (metres).
const LIFT_SHARE: float = 0.3
const LIFT_MAX: float = 0.04
## A ball of the foot this high in the motion itself is off the canvas (a kick, a knee, a hop): it's left alone.
const IN_THE_AIR: float = 0.07
## How straight a leg may be, hip to ankle over its length, and how far up on the ball of his foot he may go (radians).
const REACH: float = 0.985
const HEEL_MAX: float = 0.85

## For each side: where its ball stands, and while it steps, where it left from.
var _at := {}
var _from := {}


## Feet that stood somewhere else (he was moved, or has just got up) start again from where the motion has them.
func clear() -> void:
	_at.clear()
	_from.clear()


## Changes the feet, knees and hips of `pose` so he stands on the canvas. Returns how far his hips came down.
func settle(body: SkinnedBody, pose: Dictionary, delta: float) -> float:
	for side: String in ["l", "r"]:
		_place(body, pose, side, delta)
	body.pose_trunk(pose)
	var down: float = 0.0
	for side: String in ["l", "r"]:
		down = maxf(down, _stretch(body, pose, side))
	pose.pelvis_at = Vector3(pose.pelvis_at) + Vector3.DOWN * down
	return down


func _place(body: SkinnedBody, pose: Dictionary, side: String, delta: float) -> void:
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
	if not _from.has(side) and off > LOOSE and (not _from.has(other) or off > TORN):
		_from[side] = _at[side]
	if _from.has(side):
		var on: Vector3 = Vector3(_at[side])
		on.y = toe.y
		var left: float = on.distance_to(wanted)
		on = on.move_toward(wanted, clampf(left / SLOWS_OVER, STEP_SLOW / STEP_FAST, 1.0) * STEP_FAST * delta)
		left = on.distance_to(wanted)
		_at[side] = on + Vector3.UP * minf(minf(left, on.distance_to(_from[side])) * LIFT_SHARE, LIFT_MAX)
		if left < 0.005:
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
	var reach: float = (float(own.thigh) + float(own.shin)) * REACH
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


func _set_foot(body: SkinnedBody, pose: Dictionary, side: String, yaw: float, heel: float) -> void:
	var toe: Vector3 = body.rest_of(_long(side) + "ToeBase").origin
	var ankle: Vector3 = body.rest_of(_long(side) + "Foot").origin
	var foot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -heel)
	pose["foot_" + side] = foot
	pose["ankle_" + side] = Vector3(_at[side]) - foot * (toe - ankle)


static func _long(side: String) -> String:
	return "Left" if side == "l" else "Right"
