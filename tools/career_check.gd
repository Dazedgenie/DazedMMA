extends SceneTree
## Plays whole careers, childhood to a given age, and says whether they hold up (docs/02 §3.12, D535): the real camps, the
## real fights (simmed: nobody coaches him), the real offers and gym. It caught nothing for months that his Chin
## only ever fell, because no check played a career through.
##
##   godot --headless --path . --script res://tools/career_check.gd -- --seeds=1,2,3 --to=26
##
## --seeds  which careers to play, one after another (default 1,2,3)
## --to     the age to stop at (default 26)
## --read   play nothing: judge the reports in this folder together (CI plays the careers side by side, a file each)
## Prints a line a year and a verdict; exits 1 when a career is out of bounds (the numbers just below).

## The share of his pro fights he wins over all the careers together, uncoached.
const WIN_SHARE: Array[float] = [0.3, 0.7]
## Fewer pro fights than this are too few to judge it on.
const ENOUGH_FIGHTS: int = 40
## His Chin at the end, at the least: a career's knockouts and sparring wear it, but not away.
const LOWEST_CHIN: float = 40.0
## His average stat at 22: a prospect, not finished and not hopeless.
const AT_22: Array[float] = [45.0, 66.0]

var _seeds: Array = [1, 2, 3]
var _to: int = 26
var _problems: Array[String] = []
var _wins: int = 0
var _pro_fights: int = 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			_seeds = Array(arg.trim_prefix("--seeds=").split(","))
		if arg.begins_with("--to="):
			_to = int(arg.trim_prefix("--to="))
		if arg.begins_with("--read="):
			_read(arg.trim_prefix("--read="))
			return
	_run.call_deferred()


## Adds up the reports in a folder: every "Won" line's fights and every PROBLEM.
func _read(folder: String) -> void:
	var played: int = 0
	for file in DirAccess.get_files_at(folder):
		for line in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
			if line.begins_with("Won "):
				var words: PackedStringArray = line.split(" ")
				_wins += int(words[1])
				_pro_fights += int(words[3])
				played += 1
			elif line.begins_with("PROBLEM: "):
				_problems.append(line.trim_prefix("PROBLEM: "))
	if played == 0:
		_problems.append("no finished careers in %s" % folder)
	_verdict()


func _run() -> void:
	for s: Variant in _seeds:
		await _play(int(s))
	_verdict()


func _verdict() -> void:
	var share: float = float(_wins) / maxf(1.0, _pro_fights)
	print("Won %d of %d pro fights (%d%%)" % [_wins, _pro_fights, roundi(100.0 * share)])
	if _pro_fights >= ENOUGH_FIGHTS and (share < WIN_SHARE[0] or share > WIN_SHARE[1]):
		_problems.append("he wins %d%% of his pro fights, outside %d to %d%%" % [roundi(100.0 * share), roundi(100.0 * WIN_SHARE[0]), roundi(100.0 * WIN_SHARE[1])])
	for p in _problems:
		print("PROBLEM: %s" % p)
	print("Careers hold up." if _problems.is_empty() else "Careers don't hold up.")
	quit(0 if _problems.is_empty() else 1)


func _play(career_seed: int) -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	main.save_dir = "user://career_check_%d/" % career_seed
	root.add_child(main)
	main.record_dir = ""
	main._console.echo_to_output = false  # The fights' own log isn't wanted here.
	await process_frame
	var backgrounds: Array = BackgroundLibrary.shared().ids()
	var choices := { "coach": "Sam Reed", "name": "Danny Hill", "hometown": "Leeds", "country": "England",
		"country_id": "england", "background": backgrounds[career_seed % backgrounds.size()], "stance": "orthodox", "tutorial": false }
	choices.gym = Gym.offers("Leeds", "england", String(choices.background), 1000 + career_seed)[career_seed % 3]
	var c: Career = Career.start(choices, 1000 + career_seed, main._roster)
	main.career = c
	main.career_slot = 0
	while c.play_history(52) < 1.0:
		pass
	print("Career %d: %s, Chin limit %.0f, gifts %s, flaws %s" % [career_seed, choices.background, c.trainee.chin_max, c.fighter.gifts, c.fighter.flaws])
	var last_age: int = 0
	while c.age() < _to:
		if c.age() != last_age:
			last_age = c.age()
			_year(c)
		if c.booked.is_empty():
			_between(c)
		else:
			_camp_and_fight(main, c)
	_year(c)
	if c.trainee.stat("chin") < LOWEST_CHIN and _to <= 30:
		_problems.append("career %d: his Chin is down to %.0f at %d" % [career_seed, c.trainee.stat("chin"), c.age()])
	for f: Dictionary in c.fights:
		if bool(f.get("pro", false)):
			_pro_fights += 1
			_wins += int(String(f.result) == "win")
	main.queue_free()
	await process_frame


func _year(c: Career) -> void:
	var average: float = Matchmaker.average_stat(c.trainee.stats)
	print("  %d: average %.0f, best %.0f, Chin %.0f, amateur %s, pro %s, savings $%d, gym $%d" % [c.age(), average,
		c.trainee.stats.values().max(), c.trainee.stat("chin"), c.record_text(false), c.record_text(true), c.money, c.gym_money])
	if c.age() == 22 and (average < AT_22[0] or average > AT_22[1]):
		_problems.append("he averages %.0f at 22, outside %.0f to %.0f" % [average, AT_22[0], AT_22[1]])


## Between fights: the gym's money spent, pro when he can, the even offer (or the title shot) taken, else time passes.
func _between(c: Career) -> void:
	Story.shared().answer(c, c.week % 3)  # A story scene waiting (D546): any answer will do.
	if c.gym_money > 1200:
		for room: String in Gym.rooms():
			if c.build_room(room) == "":
				break
	if c.gym_money > 3000:
		for i in c.coaches_looking().size():
			if c.hire_coach(i) == "":
				break
	if Matchmaker.can_turn_pro(c) and c.fights.size() >= 6:
		c.turn_pro()
	if not c.offers.is_empty():
		var pick: Dictionary = c.offers[0]
		for offer: Dictionary in c.offers:
			if offer.has("title") or offer.has("eliminator") or String(offer.get("step", "")) != "":
				pick = offer
				break
			if String(offer.get("difficulty", "")) == "even":
				pick = offer
		if c.accept(String(pick.id)):
			return
	elif Climb.can_ask(c):
		c.ask_step_up()
	if c.advance().is_empty():
		c.run_week()


func _camp_and_fight(main: Node, c: Career) -> void:
	main.open_career_camp()
	main.planner.run_rest()
	for n in 6:  # A tournament's rounds are one camp.
		if not main.planner.can_fight():
			main._career_camp_back()
			break
		main.sim_career_fight(main.planner.trained_profile())
		if c.booked.is_empty() or c.tournament_stage() <= 0:
			break
	if not c.booked.is_empty():
		c.cancel_fight()
