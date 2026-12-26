extends SceneTree
## Is a part of the fighter AI worth having (D511, docs/01 §48.2)? Plays the same fighters on the same seeds with the
## whole AI in one corner and the AI without some of its senses (FightSense.PARTS) in the other, once each way
## round, and says how often the whole AI wins, with its 95% range. Both men always have the same stats across the
## two fights, so a part that's worth nothing comes out at 50%.
##
## Usage:
##   godot --headless --script res://tools/ai_duel.gd [-- --without=all --pairs=all --fights=2 --seed=1 --jobs=4]
## --without is what the other corner lacks: names from FightSense.PARTS joined by +, or `all`.
## --base is what BOTH corners lack, to test one part on its own: --base=odds+memory --without=arc.
## --with and --other try numbers of FightSense's own in the whole AI's corner and in the other one:
## --with=worth_pull:0.2 --other=worth_pull:0.1, or spots:<a worth table's path>. A stat's name works too, for what
## that stat is worth on its own: --with=fight_iq:80 --other=fight_iq:20.
## --pairs is `all` (every style against every other), `mirror` (each against himself) or a:b,c:d.
## --fights is per pair and side: `all` with 2 is 480 fights, about 2 minutes on 4 cores (±4.5 points).

var _done: bool = false
var _with: String = ""
var _other: String = ""


func _initialize() -> void:
	var opts := { "without": "all", "base": "", "pairs": "all", "fights": "2", "seed": "1", "jobs": str(OS.get_processor_count()), "worker": "-1", "part": "", "ruleset": Ruleset.DEFAULT_ID,
		"with": "", "other": "" }
	for arg in OS.get_cmdline_user_args():
		var at: int = arg.find("=")
		if arg.begins_with("--") and at > 0 and opts.has(arg.substr(2, at - 2)):
			opts[arg.substr(2, at - 2)] = arg.substr(at + 1)
	var roster := FighterLibrary.load_dir()
	var without: Array[String] = parts_of(opts.without if opts.with + opts.other == "" or opts.without != "all" else "")
	_with = opts.with
	_other = opts.other
	var base: Array[String] = parts_of(opts.base)
	for part in without + base:
		if not FightSense.PARTS.has(part):
			printerr("No part of the AI's senses called '%s' (have: %s)" % [part, ", ".join(FightSense.PARTS)])
			_done = true
			return
	var pairs: Array = pairs_of(opts.pairs, roster)
	var jobs: Array = []
	for pair: Array in pairs:
		for n in int(opts.fights):
			for side in 2:
				jobs.append([pair[0], pair[1], int(opts.seed) + n, side])
	var processes: int = clampi(int(opts.jobs), 1, maxi(1, jobs.size()))
	var worker: int = int(opts.worker)
	if worker >= 0:
		var file := FileAccess.open(opts.part, FileAccess.WRITE)
		file.store_var(_play(jobs, worker, processes, roster, without, base, opts.ruleset))
		_done = true
		return
	var started: int = Time.get_ticks_msec()
	var paths: Array[String] = []
	var pids: Array[int] = []
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	for k in range(1, processes):
		paths.append(ProjectSettings.globalize_path("res://build/.duel_%d_%d.bin" % [OS.get_process_id(), k]))
		pids.append(OS.create_process(OS.get_executable_path(), PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://tools/ai_duel.gd", "--"]) + OS.get_cmdline_user_args() + PackedStringArray(["--jobs=%d" % processes, "--worker=%d" % k, "--part=" + paths[-1]])))
	var rows: Array = _play(jobs, 0, processes, roster, without, base, opts.ruleset)
	for k in pids.size():
		while OS.is_process_running(pids[k]):
			OS.delay_msec(50)
		var file := FileAccess.open(paths[k], FileAccess.READ)
		if file == null:
			printerr("Process %d wrote nothing" % (k + 1))
			_done = true
			return
		rows.append_array(file.get_var())
		file = null
		DirAccess.remove_absolute(paths[k])
	_report(rows, without, base, (Time.get_ticks_msec() - started) / 1000.0)
	_done = true


static func parts_of(text: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(FightSense.PARTS if text == "all" else Array(text.split("+", false)))
	return out


static func pairs_of(text: String, roster: FighterLibrary) -> Array:
	var ids: Array = Array(roster.ids()).filter(func(id: String) -> bool: return not id.begins_with("check_"))
	ids.sort()
	var out: Array = []
	if text == "mirror":
		for id: String in ids:
			out.append([id, id])
	elif text == "all":
		for a in ids.size():
			for b in range(a + 1, ids.size()):
				out.append([ids[a], ids[b]])
	else:
		for pair in text.split(","):
			out.append(Array(pair.split(":")))
	return out


## Plays every `processes`-th job from `k`: [whole AI's fighter, the other, won (1, 0, or 0.5 for a draw), method, seconds, seed, side, judges' points ahead per five minutes].
func _play(jobs: Array, k: int, processes: int, roster: FighterLibrary, without: Array[String], base: Array[String], ruleset: String) -> Array:
	var actions := ActionLibrary.load_dir()
	var rules: Ruleset = Ruleset.load_id(ruleset)
	var rows: Array = []
	for n in range(k, jobs.size(), processes):
		var job: Array = jobs[n]
		var sim: FightSim = FightSummary.setup(job[2], roster, actions, job[0], job[1], rules)
		for i in 2:
			for part in base:
				sim.decisions[i].ai.sense.without[part] = true
			_try(sim, i, _with if i == job[3] else _other)
			if i != job[3]:
				for part in without:
					sim.decisions[i].ai.sense.without[part] = true
		var points: float = _points(sim, job[3])
		var end: FightEvent = sim.events[-1]
		var won: float = 0.5 if end.data.winner < 0 else (1.0 if end.data.winner == job[3] else 0.0)
		rows.append([job[job[3]], job[1 - job[3]], won, FightSummary.method_of(end.data.result), sim.now / float(FightClock.TICKS_PER_SECOND), job[2], job[3], points])
	return rows


static func _try(sim: FightSim, i: int, numbers: String) -> void:
	for pair in numbers.split(",", false):
		var at: int = pair.find(":")
		var number: String = pair.substr(0, at)
		var value: String = pair.substr(at + 1)
		if number in sim.decisions[i].ai.sense:
			sim.decisions[i].ai.sense.set(number, FightSense.table(value) if number == "spots" else float(value))
		else:
			sim.fighters[i].stats[number] = int(value)


## Runs the fight out: how far ahead `side` was on the judges' points over the whole of it, per five minutes.
func _points(sim: FightSim, side: int) -> float:
	var ahead: float = 0.0
	var round_now: int = 1
	var last: Array[float] = [0.0, 0.0]
	while not sim.is_over():
		sim.tick()
		if sim.clock.current_round != round_now:
			ahead += last[side] - last[1 - side]
			round_now = sim.clock.current_round
		last = sim.round_points()
	return (ahead + last[side] - last[1 - side]) * 3000.0 / maxf(300.0, sim.now)


func _report(rows: Array, without: Array[String], base: Array[String], seconds: float) -> void:
	var by: Dictionary = {}  # fighter -> [wins, fights] with the whole AI
	var lost: Dictionary = {}  # the same without the parts
	var pairs: Dictionary = {}
	var total: float = 0.0
	var early: int = 0
	for row: Array in rows:
		total += row[2]
		early += 0 if row[3] == FightSummary.METHOD_DECISION or row[3] == FightSummary.METHOD_DRAW else 1
		if not by.has(row[0]):
			by[row[0]] = [0.0, 0]
		by[row[0]][0] += row[2]
		by[row[0]][1] += 1
		if not lost.has(row[1]):
			lost[row[1]] = [0.0, 0]
		lost[row[1]][0] += 1.0 - row[2]
		lost[row[1]][1] += 1
		var key: String = "%s:%s" % ([row[0], row[1]] if row[6] == 0 else [row[1], row[0]])
		pairs.get_or_add("%s@%d" % [key, row[5]], []).append(row)
	# Each seed's two fights (the whole AI in each corner) make one paired look: 0.5 each way when the AI makes no odds.
	var looks: Array = []
	var ahead: Array = []
	for key: String in pairs:
		looks.append(BalanceStats.mean(pairs[key].map(func(r: Array) -> float: return r[2])) - 0.5)
		ahead.append(BalanceStats.mean(pairs[key].map(func(r: Array) -> float: return r[7])))
	var paired: Dictionary = BalanceStats.paired(looks)
	var on_points: Dictionary = BalanceStats.paired(ahead)
	print("The whole AI%s against the AI %s%s: %d fights in %.0f s" % [" (%s)" % _with if _with != "" else "", " ".join([_other, "without " + "+".join(without) if not without.is_empty() else ""]).strip_edges(), "" if base.is_empty() else " (neither has %s)" % "+".join(base), rows.size(), seconds])
	print("  the whole AI wins %.1f%%, %s against even (each seed played both ways round)" % [100.0 * total / rows.size(), BalanceStats.change_text(paired)])
	print("  and is %+.1f judges' points ahead every five minutes (%+.1f to %+.1f)" % [on_points.mean, on_points.low, on_points.high])
	print("  %.0f%% of the fights ended early" % (100.0 * early / rows.size()))
	var ids: Array = by.keys()
	ids.sort()
	# What it's worth to each fighter: how much more often he wins with it than without it, against the same men.
	var line: Array[String] = []
	for id: String in ids:
		line.append("%s %+.0f" % [id, 100.0 * (by[id][0] / by[id][1] - lost.get(id, [0.0, 1])[0] / lost.get(id, [0.0, 1])[1])])
	print("  what it adds to each fighter's win %% (%d fights with it): %s" % [by[ids[0]][1], ", ".join(line)])


func _process(_delta: float) -> bool:
	return _done
