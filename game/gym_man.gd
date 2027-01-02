class_name GymMan
extends Node3D
## A man training in the living gym (docs/03 §14.9, D561): drawn as himself with the fight screen's body, running a
## short drill over and over in slow time, or standing (a coach, a man resting) or lifting on a
## Walker's body. The moves are the fight's own (data/actions), posed on a fight of his own that nothing else sees.
## Presentation only.

## Ticks of the fight's clock a second: training pace, not fight pace.
const TICKS_A_SECOND: float = 10.0
## A standing man's shoulders (m).
const SHOULDER: float = 1.42
## How far from his spot his limbs and a step can take him (m).
const REACH: float = 1.5
## The dumbbells he lifts: the grip and the two ends (metres), and how far past his wrist he holds them.
const DUMBBELL := Vector3(0.14, 0.11, 0.07)
const IN_HIS_FIST: float = 0.08
const PHASES: Array[String] = ["telegraph", "windup", "active", "recovery"]
## What a man does at each kind of spot: [start tick, move] over DRILL_TICKS, then again.
const DRILL_TICKS: int = 72
const DRILLS := {
	"spar_a": [[4, "jab"], [10, "cross"], [30, "leg_kick"], [48, "slip"]],
	"spar_b": [[8, "cover_up"], [22, "jab"], [46, "cross"], [58, "jab"]],
	"wrestle_a": [[10, "double_leg"], [44, "feint"]],
	"wrestle_b": [[13, "sprawl"], [46, "jab"]],
	"bag_kick": [[6, "body_kick"], [34, "body_kick"], [54, "elbow"]],
	"bag_punch": [[2, "jab"], [8, "cross"], [16, "hook"], [40, "jab"], [46, "cross"]],
	"shadow": [[4, "jab"], [12, "jab"], [20, "cross"], [32, "slip"], [42, "hook"], [50, "cross"], [61, "uppercut"]],
}
## How far (metres) a man shadow boxing goes to each side of his spot and ahead of and behind it, and how long (ticks)
## each takes there and back.
const WANDER := Vector2(0.3, 0.22)
const WANDER_TICKS := Vector2(67.0, 41.0)

static var _actions: ActionLibrary

var profile: Dictionary = {}
var drill: String = ""
var spot := Vector2.ZERO
var toward := Vector2.ZERO
var figure: FighterFigure
## The body of a man who stands or lifts instead of fighting.
var walker: Walker
## A coach stands with his hands on his hips.
var hands_on_hips: bool = false
## Where he is in his drill (ticks): men start at different points so they don't move together.
var clock: float = 0.0
var _sim: FightSim
var _bounded: bool = false
var _dumbbells: Array[Node3D] = []


## Puts `p_profile` at `at` (metres, on a floor `height` up) facing `p_toward`, running `p_drill` ("" to stand, "curl"
## to lift) in shorts of this colour, or `dressed` in a shirt of it (a coach).
func set_up(p_profile: Dictionary, p_drill: String, at: Vector2, p_toward: Vector2, height: float, colour: Color, start: float = 0.0, dressed: bool = false) -> void:
	profile = p_profile
	drill = p_drill
	spot = at
	toward = p_toward
	clock = start
	position.y = height
	if not DRILLS.has(drill):
		_stand(colour, dressed)
		return
	if _actions == null:
		_actions = ActionLibrary.load_dir()
	var me: FighterState = FighterState.from_profile(FighterPortrait._filled(profile))
	var other: FighterState = FighterState.from_profile(FighterPortrait._filled({ "id": "gym_other", "name": "" }))
	_sim = FightSim.new(1, [me, other], _actions)
	figure = FighterFigure.new(colour, String(profile.get("stance", "")) == "southpaw", 0)
	add_child(figure)
	figure.use_body(ArenaView.BODY, profile)
	step(1.0)


## Moves him `delta` seconds on in his drill.
func step(delta: float) -> void:
	if not _bounded and is_inside_tree():
		_bound()
	clock += delta * TICKS_A_SECOND
	if walker != null:
		walker.pose = _standing_pose()
		walker.advance(delta)
		_hold_dumbbells()
		return
	if _sim == null:
		return
	var f: FighterState = _sim.fighters[0]
	var now: Array = move_at(drill, fposmod(clock, DRILL_TICKS), func(id: String, phase: String) -> int: return _sim.phase_ticks(f, id, phase))
	if now.is_empty():
		f.clear_action()
	else:
		f.action_id = now[0]
		f.phase = now[1]
		f.phase_ticks_left = now[2]
	_sim.now = int(clock) + 1
	figure.show_state(_sim, 0, spot + wander(), toward, delta)
	figure.hide_overhead()


## Shadow boxing he's on the move: in and out and from side to side round his spot (D626).
func wander() -> Vector2:
	if drill != "shadow":
		return Vector2.ZERO
	var ahead: Vector2 = spot.direction_to(toward)
	return ahead * WANDER.y * sin(clock * TAU / WANDER_TICKS.y) + ahead.orthogonal() * WANDER.x * sin(clock * TAU / WANDER_TICKS.x)


## Tells the renderer where he really is. His bones are posed out to his spot while the body itself stays at the gym's
## middle, so without this he'd vanish whenever the camera moves in on him.
func _bound() -> void:
	_bounded = true
	var here := AABB(Vector3(spot.x, position.y - 0.2, spot.y) - Vector3(REACH, 0.0, REACH), Vector3(REACH * 2.0, 2.6, REACH * 2.0))
	for found: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = found
		if mesh.skin != null or mesh.get_node_or_null(mesh.skeleton) is Skeleton3D:
			mesh.custom_aabb = mesh.global_transform.affine_inverse() * here


## A body on its own feet: hands on hips for a coach, arms down for a man resting or curling.
func _stand(colour: Color, dressed: bool) -> void:
	walker = Walker.new()
	add_child(walker)
	if not walker.dress(SHOULDER):
		walker.queue_free()
		walker = null
		return
	var look: Dictionary = FighterLook.for_profile(profile)
	if dressed:
		walker.body.set_cornerman(look, colour)
	else:
		walker.body.set_look(colour, look)
	hands_on_hips = dressed
	if drill == "curl":
		for i in 2:
			_dumbbells.append(_dumbbell())
			add_child(_dumbbells[i])
	walker.pose = _standing_pose()
	walker.place(spot, toward)
	for i in 3:
		walker.advance(0.05)


func _standing_pose() -> Dictionary:
	var pose: Dictionary = _drawn_pose()
	pose["hold"] = "press" if drill == "curl" else ("coach" if hands_on_hips else "stand")
	return pose


## A dumbbell across each fist while he lifts.
func _hold_dumbbells() -> void:
	for i in _dumbbells.size():
		var side: String = "Left" if i == 0 else "Right"
		var hand: Vector3 = walker.body._world_at(side + "Hand")
		var along: Vector3 = (hand - walker.body._world_at(side + "ForeArm")).normalized()
		_dumbbells[i].global_transform = Transform3D(walker.frame().basis, hand + along * IN_HIS_FIST)


static func _dumbbell() -> Node3D:
	var out := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#26282d")
	for x: float in [-1.0, 0.0, 1.0]:
		var bar := CylinderMesh.new()
		bar.radial_segments = 6 if x != 0.0 else 12
		bar.top_radius = DUMBBELL.y / 2.0 if x != 0.0 else 0.016
		bar.bottom_radius = bar.top_radius
		bar.height = DUMBBELL.z if x != 0.0 else DUMBBELL.x
		var shown := MeshInstance3D.new()
		shown.mesh = bar
		shown.material_override = paint
		shown.rotation.z = PI / 2.0
		shown.position.x = x * (DUMBBELL.x + DUMBBELL.z) / 2.0
		out.add_child(shown)
	return out


## The older pose, drawn by hand.
func _drawn_pose() -> Dictionary:
	var breath: float = 0.006 * sin(clock * 0.35)
	var root: Array = [0, FighterRig.PELVIS_HEIGHT - 0.02 + breath, 0.0]
	var head: Array = [2.0 * sin(clock * 0.11), 8.0 * sin(clock * 0.07)]
	if drill == "curl":
		var a: float = 0.5 - 0.5 * cos(clock * 0.42)
		return { "root": root, "lean": 2, "bend": [2, 0, 0], "head": head, "hand_l": _curl(-1.0, a), "hand_r": _curl(1.0, 1.0 - a) }
	if hands_on_hips:
		return { "root": root, "lean": 2, "bend": [2, 0, 0], "head": head, "hand_l": { "at": [-0.24, 1.0 + breath, -0.02], "pole": [-1, 0, 0.5] },
			"hand_r": { "at": [0.24, 1.0 + breath, -0.02], "pole": [1, 0, 0.5] } }
	return { "root": root, "lean": 1, "bend": [2, 0, 0], "head": head, "hand_l": { "at": [-0.3, 0.8 + breath, -0.06], "pole": [-1, 0, 0.6] },
		"hand_r": { "at": [0.3, 0.8 + breath, -0.06], "pole": [1, 0, 0.6] } }


## One hand of a dumbbell curl, `up` from hanging (0) to the shoulder (1).
static func _curl(side: float, up: float) -> Dictionary:
	var turn: float = up * deg_to_rad(130.0)
	return { "at": [side * 0.27, 1.08 - 0.26 * cos(turn), -0.05 - 0.26 * sin(turn)], "pole": [side * 0.3, -0.6, 0.7] }


## The move a drill is in at `tick`: [move, phase, ticks left of it], or [] between moves. `ticks_of` gives a move's
## phase its length (move, phase → ticks).
static func move_at(drill_id: String, tick: float, ticks_of: Callable) -> Array:
	for one: Array in DRILLS.get(drill_id, []):
		var from: int = one[0]
		for phase: String in PHASES:
			var length: int = maxi(1, int(ticks_of.call(one[1], phase)))
			if tick >= from and tick < from + length:
				return [one[1], phase, length - int(tick - from)]
			from += length
	return []
