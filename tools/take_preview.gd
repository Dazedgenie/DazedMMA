extends SceneTree
## Films recorded motion (D610, MotionTakes) in the real fight scene next to what the game shows today: the stance,
## then a strike landing, on the fight's own timing. Needs a display.
##   godot --path . --script res://tools/take_preview.gd -- --out=res://build/takes --strike=jab [--old] [--close]
## --old films today's animation instead, from the same spot, so the two can be laid side by side.

const FPS: int = 30
const GUARD := "guard2"
## Seconds to go from the stance into a strike, and back into it after.
const INTO: float = 0.1
const BACK: float = 0.25
## For how long after it lands he goes on as recorded (seconds): a hook would turn his back on the other man.
const TAIL := {"jab": 0.5, "hook": 0.34}
## From the wrist to the front of the glove, and a little way into his chin (metres).
const KNUCKLES: float = 0.2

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
var _camera: Camera3D


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--strike="):
			_strike = arg.trim_prefix("--strike=")
		elif arg == "--old":
			_old = true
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
	print("Take preview: %d frames in %s" % [_frame, _out])
	_main.queue_free()
	await process_frame
	quit()


func _throw(sim: FightSim) -> void:
	var f: FighterState = sim.fighters[0]
	var per: int = FPS / FightClock.TICKS_PER_SECOND
	_start_at = _frame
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
		_film()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join("frame-%04d.png" % _frame))
		_frame += 1


func _pose_red() -> void:
	var red: FighterFigure = _main.arena.figures[0]
	var blue: FighterFigure = _main.arena.figures[1]
	# The other man stands as recorded too, and only leaves it to take the punch as today's animation has him.
	var other := Transform3D(Basis.looking_at(((red.global_position - blue.global_position) * Vector3(1, 0, 1)).normalized()), blue.global_position * Vector3(1, 0, 1))
	MotionTakes.put_on(blue.body, MotionTakes.picture("guard3", float(_frame)), other)
	var toward: Vector3 = (blue.global_position - red.global_position) * Vector3(1, 0, 1)
	var stand := Transform3D(Basis.looking_at(toward.normalized()), red.global_position * Vector3(1, 0, 1))
	var aim := {}
	var p: PackedFloat32Array = MotionTakes.picture(GUARD, float(_frame))
	var take: Dictionary = MotionTakes.take(_strike)
	var since: float = float(_frame - _hit_at) / FPS  # seconds after it lands
	var length: float = (float((take.rows as Array).size()) - 1.0 - float(take.hit)) / MotionTakes.fps
	length = minf(length, float(TAIL.get(_strike, 1.0)))
	if _frame >= _start_at and since < length:
		var at: float = float(take.hit) + since * MotionTakes.fps
		if since < 0.0:  # However long the fight gives the swing, the fist lands on its own picture.
			at = lerpf(maxf(0.0, float(take.drawn) - 4.0), float(take.hit), float(_frame - _start_at) / maxf(1.0, _hit_at - _start_at))
		var share: float = minf(smoothstep(0.0, INTO, float(_frame - _start_at + 1) / FPS), smoothstep(0.0, BACK, length - since))
		p = MotionTakes.between(p, MotionTakes.picture(_strike, at), share)
		if _step == 0.0:  # How far he has to step in for the recorded fist to reach the chin.
			MotionTakes.put_on(red.body, MotionTakes.picture(_strike, float(take.hit)), stand)
			var fist: Vector3 = red.body.joint_at("LeftHand" if _strike == "jab" else "RightHand")
			var ahead: Vector3 = toward.normalized()
			var chin: Vector3 = blue.body.joint_at("Head") + Vector3.DOWN * 0.05 - ahead * KNUCKLES
			_step = (chin - fist).dot(ahead)
			_aim = chin - fist - ahead * _step
			print("%s: steps in %.2f, the fist up %.2f and across %.2f" % [_strike, _step, _aim.y, _aim.dot(stand.basis.x)])
		stand.origin += toward.normalized() * _step * share
		# The fist is only led to the chin round the moment it lands.
		var near: float = smoothstep(0.0, 1.0, 1.0 + since / maxf(0.05, float(_hit_at - _start_at) / FPS)) if since < 0.0 else 1.0 - smoothstep(0.08, 0.3, since)
		aim["l" if _strike == "jab" else "r"] = _aim * near
	MotionTakes.put_on(red.body, p, stand, aim)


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
