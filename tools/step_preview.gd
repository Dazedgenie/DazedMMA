extends SceneTree
## Films the new footwork (D610): a recorded stance carried round the cage with his feet stepping under him
## (FootPlant): in, out, to each side and round the other man. Needs a display to film.
##   godot --path . --script res://tools/step_preview.gd -- --out=res://build/steps [--measure] [--speed=0.9]
##   [--from=0] [--to=9999]  (pictures, so that two can film it at once)
##   [--gassed] [--limp=left]  (him with an empty tank, or a leg that has given out: D616)
## --measure prints the steps, how far they go and how far his feet leave the canvas, without filming.

const FPS: int = 30
## What he does, one after the other: how it goes (ahead, to his right; 1 is his full speed) and for how long (seconds).
const WAYS: Array[Array] = [
	["stand", 0.0, 0.0, 1.0], ["in", 1.0, 0.0, 0.9], ["stand", 0.0, 0.0, 0.4], ["out", -1.0, 0.0, 0.9],
	["stand", 0.0, 0.0, 0.4], ["right", 0.0, 1.0, 1.2], ["left", 0.0, -1.0, 1.6], ["in and round", 0.5, -0.8, 1.0],
	["out", -1.0, 0.0, 0.7], ["stand", 0.0, 0.0, 0.8],
]
## How quickly (metres a second, each second) he gets going and stops.
const PUSH: float = 7.0

var _out := "res://build/steps"
var _measure := false
var _speed: float = 0.9
var _from: int = 0
var _to: int = 9999
var _gassed := false
var _limp: int = -1


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--measure":
			_measure = true
		elif arg.begins_with("--speed="):
			_speed = float(arg.trim_prefix("--speed="))
		elif arg.begins_with("--from="):
			_from = int(arg.trim_prefix("--from="))
		elif arg.begins_with("--to="):
			_to = int(arg.trim_prefix("--to="))
		elif arg == "--gassed":
			_gassed = true
		elif arg.begins_with("--limp="):
			_limp = FighterState.LEFT_LEG if arg.ends_with("left") else FighterState.RIGHT_LEG
	_capture.call_deferred()


func _capture() -> void:
	root.size = Vector2i(960, 720)
	RenderingServer.render_loop_enabled = false  # Only the pictures that are saved are drawn.
	var main: Node3D = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.record_dir = ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	main.start_fight({"red": "boxer", "blue": "kicker", "seed": 35003, "sound_volume": 0.0, "easy": true})
	main.set_process(false)
	main.arena.set_process(false)
	main.hud.visible = false
	main.driver.held = true
	for i in 3:
		main.arena._process(1.0 / 30.0)
		await process_frame
	for label: Node in main.arena.find_children("*", "Label3D", true, false):
		label.visible = false
	var camera := Camera3D.new()
	camera.fov = 32.0
	root.add_child(camera)
	camera.make_current()
	var at: Array[Vector3] = [Vector3(-0.95, 0.0, 0.0), Vector3(0.95, 0.0, 0.0)]
	var him: FighterState = main.driver.sim.fighters[0]
	him.limping = _limp
	if _gassed:
		him.stamina = 0.0
	var moves: Array[StandingMotion] = [StandingMotion.new(), StandingMotion.new()]
	var going := Vector3.ZERO
	var frame: int = 0
	var was := {}
	for way: Array in WAYS:
		var steps: int = 0
		var high: float = 0.0
		var slid: float = 0.0
		for n in int(float(way[3]) * FPS):
			var toward: Vector3 = (at[1] - at[0]).normalized()
			var right: Vector3 = toward.cross(Vector3.UP)
			going = going.move_toward((toward * float(way[1]) + right * float(way[2])) * _speed, PUSH / FPS)
			at[0] += going / FPS
			for i in 2:
				var body: SkinnedBody = main.arena.figures[i].body
				var stand := Transform3D(Basis.looking_at(toward * (1.0 if i == 0 else -1.0)), at[i])
				main.arena.figures[i].global_transform = stand
				body.follow_joints(moves[i].pose(main.arena.figures[i], main.driver.sim, i, 0.0, 1.0 / FPS, 1.0 / FPS))
			for long: String in ["Left", "Right"]:
				var body: SkinnedBody = main.arena.figures[0].body
				var toe: Vector3 = body.joint_at(long + "ToeBase")
				var off: float = toe.y - body.rest_of(long + "ToeBase").origin.y
				high = maxf(high, off)
				if was.has(long):
					if off > 0.004 and not bool(was[long][1]):
						steps += 1
					if off < 0.002:
						slid = maxf(slid, Vector3(was[long][0]).distance_to(toe))
				was[long] = [toe, off > 0.004]
			if not _measure and frame >= _from and frame < _to:
				RenderingServer.render_loop_enabled = true
				camera.position = Vector3(0.0, 1.35, 4.6)
				camera.look_at(Vector3(0.0, 0.9, 0.0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(_out.path_join("frame-%04d.png" % frame))
			frame += 1
		print("%-13s %.1f s: %d steps, feet up to %.1f cm off, a foot on the canvas moved at most %.1f cm in a picture" % [way[0], way[3], steps, high * 100.0, slid * 100.0])
	print("Step preview: %d pictures" % frame)
	quit()
