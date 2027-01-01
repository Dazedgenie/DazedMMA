class_name FighterMotion
extends RefCounted
## Presentation-only support-foot planning and two-bone leg solving (docs/13).
## Feet stay in world space while planted; only one support foot swings at a time.

const THIGH: float = 0.46
const SHIN: float = 0.45
const STEP_TIME: float = 0.16
const STEP_HEIGHT: float = 0.075
## A foot left this far behind (metres) is hurried after him (D604): a step takes HURRY times less for each metre more,
## and the one foot he's kicking off hops after him, HOP_HEIGHT off the canvas, instead of pulling him into the splits.
const LEFT_BEHIND: float = 0.25
const HURRY: float = 3.0
const HOP_HEIGHT: float = 0.03
var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _enabled: Array[bool] = [false, false]
var swing: int = -1
var progress: float = 0.0
var _hop: bool = false
var _start := Vector3.ZERO
var _finish := Vector3.ZERO
var _previous: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


func update(goals: Array[Vector3], support: Array[bool], delta: float) -> void:
	var velocity: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		if delta > 0.0 and _enabled[i]:
			velocity[i] = (goals[i] - _previous[i]) / delta
		_previous[i] = goals[i]
		if not support[i] or not _enabled[i] or feet[i].distance_to(goals[i]) > 1.0:
			feet[i] = goals[i]
			if swing == i:
				swing = -1
		_enabled[i] = support[i]
	if delta <= 0.0:
		return
	if not support[0] or not support[1]:
		# A kicking or checking leg leaves the other foot as the only support.
		# Land any step already in flight and keep that foot planted, unless he's leaving it behind.
		if swing >= 0 and not _hop:
			feet[swing].y = goals[swing].y
			swing = -1
		var under: int = 0 if support[0] else 1
		if swing < 0 and support[under] and feet[under].distance_to(goals[under]) > LEFT_BEHIND:
			_step(under, goals[under], velocity[under], true)
		if swing >= 0:
			_swing_on(goals[swing], velocity[swing], delta)
		return
	if swing >= 0:
		_swing_on(goals[swing], velocity[swing], delta)
	if swing < 0:
		var error: float = 0.10
		for i in 2:
			if support[i] and feet[i].distance_to(goals[i]) > error:
				error = feet[i].distance_to(goals[i])
				swing = i
		if swing >= 0:
			_step(swing, goals[swing], velocity[swing], false)


func _step(i: int, goal: Vector3, velocity: Vector3, hop: bool) -> void:
	swing = i
	_hop = hop
	progress = 0.0
	_start = feet[i]
	_finish = _landing(goal, velocity)


## Where a step comes down: ahead of a moving stance, giving the other foot time to follow.
func _landing(goal: Vector3, velocity: Vector3) -> Vector3:
	var at: Vector3 = goal + (velocity * STEP_TIME * 1.25).limit_length(0.22)
	at.y = goal.y
	return at


func _swing_on(goal: Vector3, velocity: Vector3, delta: float) -> void:
	var behind: float = maxf(0.0, _start.distance_to(goal) - LEFT_BEHIND)
	progress = minf(1.0, progress + delta / STEP_TIME * (1.0 + HURRY * behind))
	if behind > 0.0:  # He's still going: it comes down where he is, not where he was.
		_finish = _landing(goal, velocity)
	feet[swing] = _start.lerp(_finish, smoothstep(0.0, 1.0, progress))
	feet[swing].y += sin(progress * PI) * (HOP_HEIGHT if _hop else STEP_HEIGHT)
	if progress >= 1.0:
		swing = -1


## Returns knee and reachable ankle; the knee bends toward the pole without stretching bones.
static func solve(hip: Vector3, ankle: Vector3, pole: Vector3) -> Array[Vector3]:
	return solve_bones(hip, ankle, pole, THIGH, SHIN)


## Any two-bone limb (a leg, or an arm from the shoulder, D281): the middle joint bends toward
## the pole, and an end out of reach stops at full extension instead of stretching the bones.
static func solve_bones(root: Vector3, end: Vector3, pole: Vector3, first: float, second: float) -> Array[Vector3]:
	var hip: Vector3 = root
	var offset: Vector3 = end - hip
	var distance: float = clampf(offset.length(), absf(first - second) + 0.02, first + second - 0.002)
	var axis: Vector3 = offset.normalized() if offset.length() > 0.001 else Vector3.DOWN
	var bend: Vector3 = pole - axis * pole.dot(axis)
	if bend.length_squared() < 0.001:
		bend = Vector3.UP - axis * Vector3.UP.dot(axis)
	if bend.length_squared() < 0.001:
		bend = Vector3.RIGHT - axis * Vector3.RIGHT.dot(axis)
	var along: float = (first * first - second * second + distance * distance) / (2.0 * distance)
	var height: float = sqrt(maxf(0.0, first * first - along * along))
	return [hip + axis * along + bend.normalized() * height, hip + axis * distance]


## Aim an elbow/knee at the contact while folding the distal limb behind it (D421).
## Blend directions rather than positions so neither bone changes length during the strike.
static func strike_joint(root: Vector3, chain: Array[Vector3], target: Vector3, fold: Vector3, weight: float, first: float, second: float) -> Array[Vector3]:
	var toward: Vector3 = target - root
	if toward.length_squared() < 0.0001 or fold.length_squared() < 0.0001:
		return chain
	var a: float = clampf(weight, 0.0, 1.0)
	var upper: Vector3 = (chain[0] - root).normalized().slerp(toward.normalized(), a)
	var lower: Vector3 = (chain[1] - chain[0]).normalized().slerp(fold.normalized(), a)
	var middle: Vector3 = root + upper * first
	return [middle, middle + lower * second]
