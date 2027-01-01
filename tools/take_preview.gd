extends SceneTree
## Films recorded motion (D610, MotionTakes) in the real fight scene next to what the game shows today: the stance,
## then a strike landing, on the fight's own timing. Needs a display.
##   godot --path . --script res://tools/take_preview.gd -- --out=res://build/takes --strike=jab [--old] [--close]
## --old films today's animation instead, from the same spot, so the two can be laid side by side.

const FPS: int = 30
const GUARD := "guard2"
## Each strike's recording (MotionMove), from when to when in it and the moment it lands (seconds), and the arm. `round`: how far (metres) he steps to
## that arm's own side, so his front leg goes past the other man's.
const CUTS := {
	"jab": {"move": "jab_cross_hook", "begin": 0.5, "hit": 0.77, "end": 1.1, "arm": "l"},
	"cross": {"move": "jab_cross_hook", "begin": 0.86, "hit": 1.12, "end": 1.5, "arm": "r"},
	"hook": {"move": "jab_cross_hook", "begin": 1.2, "hit": 1.47, "end": 1.9, "arm": "l", "knuckles": 0.17, "beside": 0.13, "low": 0.05, "body": 1.0, "round": 0.12},
}
## Seconds to go from the stance into a strike, and back into it after.
const INTO: float = 0.1
const BACK: float = 0.25
## From the wrist to the front of the glove, and a little way into his chin (metres).
const KNUCKLES: float = 0.2
## How near his head's middle a wrist may come after it lands.
const ROUND_HEAD: float = 0.22

var _out := "res://build/takes"
var _strike := "jab"
var _old := false
var _main: Node3D
var _frame: int = 0
var _hit_at: int = -1000
var _start_at: int = -1000
var _step: float = 0.0
## How far the fist has to go from where the recorded man's landed to this man's chin.
var _aim := Vector3.ZERO
## Where his chin was when that was measured; until it lands the fist follows it.
var _chin := Vector3.ZERO
var _moved := Vector3.ZERO
var _camera: Camera3D
## Each man's feet (FootPlant); --loose leaves them as the motion has them. --measure prints how far they are off the
## canvas and how fast they slide, without filming.
var _plants: Array[FootPlant] = [FootPlant.new(), FootPlant.new()]
var _loose := false
var _measure := false
var _was := {}
var _worst := {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--strike="):
			_strike = arg.trim_prefix("--strike=")
		elif arg == "--old":
			_old = true
		elif arg == "--loose":
			_loose = true
		elif arg == "--measure":
			_measure = true
	_capture.call_deferred()


func _capture() -> void:
	root.size = Vector2i(960, 720)
	_main = load("res://game/main.tscn").instantiate()
	root.add_child(_main)
	_main.record_dir = ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	_main.start_fight({"red": "boxer", "blue": "kicker", "seed": 35003, "sound_volume": 0.0, "easy": true})
	_main.set_process(false)
	_main.arena.set_process(false)
	_main.hud.visible = false
	var driver: FightDriver = _main.driver
	driver.held = true
	driver.normal_rate = 1.0
	var sim: FightSim = driver.sim
	var gap: float = float(Octagon.BAND_CENTRES["pocket" if _strike == "hook" else "mid"])
	var across: Vector2 = Vector2(ArenaView.CAMERA_FROM.z, -ArenaView.CAMERA_FROM.x).normalized()
	sim.fighters[0].pos = -across * gap / 2.0
	sim.fighters[1].pos = across * gap / 2.0
	for i in 2:
		driver._before[i] = sim.fighters[i].pos
	_camera = Camera3D.new()
	_camera.fov = 32.0
	root.add_child(_camera)
	await _frames(sim, 75)
	for n in 2:
		await _throw(sim)
		await _frames(sim, 30)
	for key: String in _worst:
		print("feet %s: %s" % [key, _worst[key]])
	print("Take preview: %d frames in %s" % [_frame, _out])
	_main.queue_free()
	await process_frame
	quit()


func _throw(sim: FightSim) -> void:
	var f: FighterState = sim.fighters[0]
	var per: int = FPS / FightClock.TICKS_PER_SECOND
	_start_at = _frame
	_aim = Vector3.ZERO
	_hit_at = _frame + per * (sim.phase_ticks(f, _strike, "telegraph") + sim.phase_ticks(f, _strike, "windup"))
	for phase: String in ["telegraph", "windup", "active", "recovery"]:
		var ticks: int = maxi(1, sim.phase_ticks(f, _strike, phase))
		for t in ticks:
			f.action_id = _strike
			f.phase = phase
			f.phase_ticks_left = ticks - t
			if phase == "active" and t == 0:
				_main.arena._on_event(FightEvent.new(sim.now, 1, FightEvent.STRIKE_LANDED, 0,
					{"action_id": _strike, "target": "head", "damage": 12, "covered": false}))
			sim.now += 1
			await _frames(sim, per)
	f.clear_action()


func _frames(sim: FightSim, count: int) -> void:
	for n in count:
		_main.arena._process(1.0 / FPS)
		if not _old:
			_pose_red()
		_feet()
		if _measure:
			_frame += 1
			continue
		_film()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join("frame-%04d.png" % _frame))
		_frame += 1


func _pose_red() -> void:
	var red: FighterFigure = _main.arena.figures[0]
	var blue: FighterFigure = _main.arena.figures[1]
	# The other man stands as recorded too.
	var toward: Vector3 = ((blue.global_position - red.global_position) * Vector3(1, 0, 1)).normalized()
	var other: Dictionary = MotionTakes.pose_for(blue.body, MotionTakes.picture("guard3", float(_frame)),
		Transform3D(Basis.looking_at(-toward), blue.global_position * Vector3(1, 0, 1)))
	# His head goes with the punch: back from a straight one, round from a hook.
	var hurt: float = float(_frame - _hit_at) / FPS
	if hurt >= 0.0 and hurt < 0.6:
		var knocked: float = smoothstep(0.0, 0.06, hurt + 0.02) * (1.0 - smoothstep(0.1, 0.6, hurt))
		var turn := Basis(toward.cross(Vector3.UP), -0.42 * knocked)
		if _strike == "hook":
			turn = Basis(Vector3.UP, 0.75 * knocked) * Basis(toward, 0.2 * knocked)
		for part: Array in [["chest", 0.25], ["neck", 0.6], ["head", 1.0]]:
			other[part[0]] = Basis(Quaternion.IDENTITY.slerp(Quaternion(turn), part[1])) * Basis(other[part[0]])
	if not _loose:
		_plants[1].settle(blue.body, other, 1.0 / FPS)
	blue.body.follow_joints(other)
	var stand := Transform3D(Basis.looking_at(toward), red.global_position * Vector3(1, 0, 1))
	var pose: Dictionary = MotionTakes.pose_for(red.body, MotionTakes.picture(GUARD, float(_frame)), stand)
	var cut: Dictionary = CUTS[_strike]
	var move: MotionMove = MotionMove.named(cut.move)
	var side: String = cut.arm
	var since: float = float(_frame - _hit_at) / FPS  # seconds after it lands
	var tail: float = float(cut.end) - float(cut.hit)
	if _frame < _start_at or since >= tail:
		if not _loose:
			_plants[0].settle(red.body, pose, 1.0 / FPS)
		red.body.follow_joints(pose)
		return
	# However long the fight gives the swing, the fist lands on its own picture.
	var time: float = float(cut.hit) + since
	if since < 0.0:
		time = lerpf(cut.begin, cut.hit, float(_frame - _start_at) / maxf(1.0, _hit_at - _start_at))
	var share: float = minf(smoothstep(0.0, INTO, float(_frame - _start_at + 1) / FPS), smoothstep(0.0, BACK, tail - since))
	var arms: Array[String] = [side]
	# How much of the distance his hips go in by; the arm makes up the rest. A hook stays bent, so his body goes all of it.
	var lean: float = float(cut.get("body", 0.6))
	var round_him: Vector3 = stand.basis.x * float(cut.get("round", 0.0)) * (-1.0 if side == "l" else 1.0)
	if _aim == Vector3.ZERO:  # How far the fist is from his chin as it lands: he steps in by that, and lifts it the rest.
		var there: Dictionary = pose.duplicate()
		there.pelvis_at = Vector3(pose.pelvis_at) + round_him
		red.body.follow_joints(move.from_stance(red.body, there, stand, cut.hit, cut.begin, 1.0, arms))
		var fist: Vector3 = red.body.joint_at("LeftHand" if side == "l" else "RightHand")
		var chin: Vector3 = blue.body.joint_at("Head") + Vector3.DOWN * (0.05 + float(cut.get("low", 0.0))) - toward * float(cut.get("knuckles", KNUCKLES)) \
			- stand.basis.x * float(cut.get("beside", 0.0))
		_step = (chin - fist).dot(toward)
		_aim = chin - fist - toward * _step
		_chin = blue.body.joint_at("Head")
		print("%s: steps in %.2f, the fist up %.2f and across %.2f" % [_strike, _step, _aim.y, _aim.dot(stand.basis.x)])
	if since <= 0.0:
		_moved = (blue.body.joint_at("Head") - _chin).limit_length(0.3)
	pose.pelvis_at = Vector3(pose.pelvis_at) + (toward * _step * lean + round_him) * share
	# A taller man's chin: he rises into it off his legs, and the arm finds the rest.
	var rise: float = clampf(_aim.y * 0.35, 0.0, 0.1)
	pose.pelvis_at = Vector3(pose.pelvis_at) + Vector3.UP * rise * share
	# His front foot goes in for the distance; the back one drives from where it is.
	pose.ankle_l = Vector3(pose.ankle_l) + (toward * _step + round_him) * share
	pose = move.from_stance(red.body, pose, stand, time, cut.begin, share, arms)
	var down: float = 0.0 if _loose else _plants[0].settle(red.body, pose, 1.0 / FPS)
	for arm: String in ["l", "r"]:  # His arms come down with him; the fist still finds the chin.
		for joint: String in ["shoulder_", "elbow_", "wrist_"]:
			pose[joint + arm] = Vector3(pose[joint + arm]) + Vector3.DOWN * down
	var near: float = smoothstep(0.0, 1.0, 1.0 + since * FPS / maxf(1.0, _hit_at - _start_at)) if since < 0.0 else 1.0 - smoothstep(0.08, 0.3, since)
	pose["wrist_" + side] = Vector3(pose["wrist_" + side]) + (_aim + _moved + Vector3.UP * (down - rise) + toward * _step * (1.0 - lean)) * near
	pose["elbow_" + side] = Vector3(pose["elbow_" + side]) + _aim * near * 0.5
	# Once it has landed the fist goes round the front of his face, not through it.
	if since > 0.0:
		var head: Vector3 = blue.body.joint_at("Head") + Vector3.UP * 0.04
		var off: Vector3 = Vector3(pose["wrist_" + side]) - head - toward * 0.06
		if off.length() < ROUND_HEAD:
			pose["wrist_" + side] = head + toward * 0.06 + (off - toward * 0.1).normalized() * ROUND_HEAD
	red.body.follow_joints(pose)
	if absf(since) < 0.14:
		var at: Vector3 = red.body.joint_at("LeftHand" if side == "l" else "RightHand") - blue.body.joint_at("Head")
		print("  %.2f s: wrist from his head, ahead %.2f up %.2f across %.2f" % [since, at.dot(toward), at.y, at.dot(stand.basis.x)])


## From their side, near enough to see what the limbs do.
func _film() -> void:
	var red: Vector3 = _main.arena.figures[0].global_position
	var blue: Vector3 = _main.arena.figures[1].global_position
	var side: Vector3 = (blue - red).normalized().cross(Vector3.UP)
	if side.dot(ArenaView.CAMERA_FROM) < 0.0:
		side = -side
	_camera.global_position = (red + blue) / 2.0 + side * 4.3 + Vector3.UP * 1.35
	_camera.look_at((red + blue) / 2.0 + Vector3.UP * 0.95)
	_camera.make_current()
	for label: Node in _main.arena.find_children("*", "Label3D", true, false):
		label.visible = false


## How far each foot is off the canvas at its lowest (cm), and how fast the ball of a foot on it slides (cm a second).
func _feet() -> void:
	var legs: Array[Vector3] = []
	for i in 2:
		for joint: String in ["LeftLeg", "LeftFoot"]:
			legs.append(_main.arena.figures[i].body.joint_at(joint))
	var near: PackedVector3Array = Geometry3D.get_closest_points_between_segments(legs[0], legs[1], legs[2], legs[3])
	_worst["their front shins, nearest (cm)"] = snappedf(minf(_worst.get("their front shins, nearest (cm)", 999.0), near[0].distance_to(near[1]) * 100.0), 0.1)
	for i in 2:
		var body: SkinnedBody = _main.arena.figures[i].body
		for long: String in ["Left", "Right"]:
			var toe: Vector3 = body.joint_at(long + "ToeBase")
			var off: float = minf(toe.y - body.rest_of(long + "ToeBase").origin.y, body.joint_at(long + "Foot").y - body.rest_of(long + "Foot").origin.y)
			var key: String = ("red " if i == 0 else "blue ") + long
			if not _worst.has(key):
				_worst[key] = {"off over 2 cm": 0, "most off": 0.0, "under": 0.0, "slides over 20 cm/s": 0, "fastest": 0.0}
			var w: Dictionary = _worst[key]
			w["off over 2 cm"] += int(off > 0.02)
			w["most off"] = snappedf(maxf(w["most off"], off * 100.0), 0.1)
			w["under"] = snappedf(minf(w["under"], off * 100.0), 0.1)
			if _was.has(key) and off < 0.02:
				var speed: float = Vector2(toe.x - _was[key].x, toe.z - _was[key].z).length() * FPS * 100.0
				w["slides over 20 cm/s"] += int(speed > 20.0)
				w["fastest"] = snappedf(maxf(w.fastest, speed), 0.1)
			_was[key] = toe
