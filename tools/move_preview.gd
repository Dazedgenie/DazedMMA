extends SceneTree
## Films a recorded move (D610, MotionMove) as it is, on the game's fighters in the cage: for choosing which to use and
## where to cut them. Needs a display.
##   godot --path . --script res://tools/move_preview.gd -- --move=double_leg --out=res://build/move [--turn=60] [--from=0] [--every=4] [--small]

var _move := "double_leg"
var _out := "res://build/move"
var _turn: float = 0.0
var _from: float = 0.0
var _every: int = 1
var _small := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--move="):
			_move = arg.trim_prefix("--move=")
		elif arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--turn="):
			_turn = float(arg.trim_prefix("--turn="))
		elif arg.begins_with("--from="):
			_from = float(arg.trim_prefix("--from="))
		elif arg.begins_with("--every="):
			_every = int(arg.trim_prefix("--every="))
		elif arg == "--small":
			_small = true
	_capture.call_deferred()


func _capture() -> void:
	root.size = Vector2i(960, 720) / (2 if _small else 1)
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
	var move: MotionMove = MotionMove.named(_move)
	var bodies: Array[SkinnedBody] = []
	for i in move.men.size():
		bodies.append(main.arena.figures[i].body)
	if bodies.size() == 1:
		main.arena.figures[1].body.visible = false
	# Side on, aimed at the middle of where the move goes.
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(_turn)), Vector3.ZERO)
	var middle := Vector3.ZERO
	for i in move.men.size():
		for p: Vector3 in move.men[i].pelvis_at:
			middle += p * Vector3(1, 0, 1) / move.pictures / move.men.size()
	var camera := Camera3D.new()
	camera.fov = 27.0
	root.add_child(camera)
	camera.position = Vector3(3.2, 1.5, 3.2)
	camera.look_at(Vector3.UP * 0.75)
	camera.make_current()
	frame.origin = -(frame.basis * middle)
	RenderingServer.render_loop_enabled = true
	for n in move.pictures:
		if float(n) / move.fps < _from or n % _every != 0:
			continue
		move.put_on(bodies, float(n) / move.fps, frame)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join("frame-%04d.png" % n))
	print("Move preview: %s, %d pictures" % [_move, move.pictures])
	quit()
