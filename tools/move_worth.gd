extends SceneTree
## What every move is worth in every spot, learned from the fighters' own fights (docs/01 §48.3, D511), written to
## data/ai/move_worth.json (docs/09 move_worth@1). The AI reads it (FightSense.worth). Rebuild it when moves change.
##
## Plays fights between men made from their style sheets, now and then trying a move at random (--explore) so the rare
## ones get looked at too. Every choice is written down: the spot (FightSense.spot), the move, the odds he saw, and how
## many of the judges' points he gained or lost over the next --seconds (a finish counts FINISH points), less what he
## was gaining or losing anyway over the whole fight. "wait" is the same for the moments he did nothing. A move's worth
## is how much better it did than waiting in that spot, and how much of that depends on the odds and on how good he is
## where it takes the fight.
##
## Usage:
##   godot --headless --script res://tools/move_worth.gd [-- --fights=4 --seed=1 --jobs=4 --explore=0.15 --seconds=8]
## --fights is per pair of styles (120 pairs): 4 is 480 fights, about 2 minutes on 4 cores.

const FINISH: float = 40.0
## A move seen this few times in a spot counts half; its odds have to spread this much to say anything.
const DOUBT: float = 60.0
const ODDS_DOUBT: float = 1.0
const EDGE_DOUBT: float = 1.0
## Finishes are rare, so a move needs more looks before they count.
const FINISH_DOUBT: float = 300.0
## Fewer looks than this and the spot says nothing about the move.
const ENOUGH: int = 25
## One moment in this many that he does nothing is written down.
const WAIT_SAMPLE: int = 15
const PLACES: Array[String] = [FightSense.FEET, FightSense.TO_CLINCH, FightSense.ON_TOP, FightSense.UNDER]
const OUT := "res://data/ai/move_worth.json"

var _done: bool = false


func _initialize() -> void:
	var opts := { "fights": "4", "seed": "1", "jobs": str(OS.get_processor_count()), "explore": "0.15", "seconds": "8", "without": "", "out": OUT, "worker": "-1", "part": "" }
	for arg in OS.get_cmdline_user_args():
		var at: int = arg.find("=")
		if arg.begins_with("--") and at > 0 and opts.has(arg.substr(2, at - 2)):
			opts[arg.substr(2, at - 2)] = arg.substr(at + 1)
	var jobs: Array[Dictionary] = _plan(int(opts.fights), int(opts.seed))
	var processes: int = clampi(int(opts.jobs), 1, jobs.size())
	if int(opts.worker) >= 0:
		var file := FileAccess.open(opts.part, FileAccess.WRITE)
		file.store_var(_play(jobs, int(opts.worker), processes, opts))
		_done = true
		return
	var started: int = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/ai"))
	var paths: Array[String] = []
	var pids: Array[int] = []
	for k in range(1, processes):
		paths.append(ProjectSettings.globalize_path("res://build/.worth_%d_%d.bin" % [OS.get_process_id(), k]))
		pids.append(OS.create_process(OS.get_executable_path(), PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://tools/move_worth.gd", "--"]) + OS.get_cmdline_user_args() + PackedStringArray(["--jobs=%d" % processes, "--worker=%d" % k, "--part=" + paths[-1]])))
	var sums: Dictionary = _play(jobs, 0, processes, opts)
	for k in pids.size():
		while OS.is_process_running(pids[k]):
			OS.delay_msec(50)
		var file := FileAccess.open(paths[k], FileAccess.READ)
		if file == null:
			printerr("Process %d wrote nothing" % (k + 1))
			_done = true
			return
		_add(sums, file.get_var())
		file = null
		DirAccess.remove_absolute(paths[k])
	var table: Dictionary = { "schema": "move_worth@1", "id": "move_worth", "seconds": float(opts.seconds), "fights": jobs.size(), "spots": fit(sums, ActionLibrary.load_dir()) }
	var out := FileAccess.open(opts.out, FileAccess.WRITE)
	out.store_string(JSON.stringify(table, "\t", true) + "\n")
	print("Wrote %s from %d fights in %.0f s." % [opts.out, jobs.size(), (Time.get_ticks_msec() - started) / 1000.0])
	_done = true


static func _plan(fights: int, first_seed: int) -> Array[Dictionary]:
	var ids: Array = StyleLibrary.shared().ids().duplicate()
	ids.sort()
	var out: Array[Dictionary] = []
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			for n in fights:
				out.append({ "a": String(ids[i]), "b": String(ids[j]), "seed": int(hash([ids[i], ids[j], first_seed + n, "worth"])) & 0x7fffffff })
	return out


## What's added up for a move in a spot: [looks, Σodds, Σodds², Σpoints, Σodds×points,
## finishes for him soon after, finishes against him, Σedge, Σedge², Σedge×points, Σedge×odds].
static func _nothing() -> Array:
	var out: Array = []
	out.resize(11)
	out.fill(0.0)
	return out


## Plays every `processes`-th fight from `k` and adds up its looks (_nothing).
static func _play(jobs: Array[Dictionary], k: int, processes: int, opts: Dictionary) -> Dictionary:
	var styles: StyleLibrary = StyleLibrary.shared()
	var roster := FighterLibrary.load_dir()
	var actions := ActionLibrary.load_dir()
	var window: int = int(float(opts.seconds) * FightClock.TICKS_PER_SECOND)
	var sums: Dictionary = {}
	for n in range(k, jobs.size(), processes):
		var job: Dictionary = jobs[n]
		var rng := RandomNumberGenerator.new()
		rng.seed = int(job.seed)
		var a: Dictionary = styles.generate(job.a, int(job.seed), rng.randi_range(-10, 10), roster, "worth_a_%d" % n)
		var b: Dictionary = styles.generate(job.b, int(job.seed) + 1, rng.randi_range(-10, 10), roster, "worth_b_%d" % n)
		roster.add(a)
		roster.add(b)
		var sim: FightSim = FightSummary.setup(int(job.seed), roster, actions, a.id, b.id, Ruleset.load_id(Ruleset.DEFAULT_ID))
		var watched: Array[Watched] = []
		for i in 2:
			var ai := Watched.new()
			ai.explore = float(opts.explore)
			ai.dice.seed = int(job.seed) + i
			for part in String(opts.without).split("+", false):
				ai.sense.without[part] = true
			sim.decisions[i].ai = ai
			sim.decisions[i].rules.ai = ai
			watched.append(ai)
		var ahead := PackedFloat32Array([0.0])  # Red's lead on points after each tick, over the whole fight.
		var banked: float = 0.0
		var last: float = 0.0
		var round_now: int = 1
		while not sim.is_over():
			sim.tick()
			var points: Array[float] = sim.round_points()
			if sim.clock.current_round != round_now:
				banked += last
				round_now = sim.clock.current_round
			last = points[0] - points[1]
			ahead.append(banked + last)
		var end: int = ahead.size() - 1
		var pace: float = ahead[end] / maxf(1.0, end) * window
		var finished: float = 0.0  # 1 when red finished it, −1 when blue did.
		if FightSummary.method_of(sim.events[-1].data.result) in [FightSummary.METHOD_KO, FightSummary.METHOD_TKO, FightSummary.METHOD_SUB]:
			finished = 1.0 if int(sim.events[-1].data.winner) == 0 else -1.0
		ahead[end] += finished * FINISH
		for i in 2:
			var way: float = 1.0 if i == 0 else -1.0
			for look: Array in watched[i].looks:
				var from: int = mini(int(look[0]), end)
				var gained: float = way * (ahead[mini(from + window, end)] - ahead[from] - pace)
				var moves: Dictionary = sums.get_or_add(look[1], {})
				var s: Array = moves.get_or_add(look[2], _nothing())
				var p: float = look[3]
				var e: float = look[4]
				s[0] += 1.0
				s[1] += p
				s[2] += p * p
				s[3] += gained
				s[4] += p * gained
				if finished != 0.0 and from + window >= end:
					s[5 if finished == way else 6] += 1.0
				s[7] += e
				s[8] += e * e
				s[9] += e * gained
				s[10] += e * p
	return sums


static func _add(into: Dictionary, more: Dictionary) -> void:
	for spot: String in more:
		var moves: Dictionary = into.get_or_add(spot, {})
		for id: String in more[spot]:
			var s: Array = moves.get_or_add(id, _nothing())
			for n in s.size():
				s[n] += more[spot][id][n]


## spot → move → [worth over waiting at average odds and edge, the average odds, how much one whole point of odds adds,
## the average edge, how much one whole point of edge adds, how much likelier (in points of a percent) he is to finish it soon after than if he'd waited, how much likelier to be finished, looks].
static func fit(sums: Dictionary, actions: ActionLibrary) -> Dictionary:
	var out: Dictionary = {}
	for spot: String in sums:
		var waiting: Array = sums[spot].get(FightSense.WAIT, _nothing())
		if waiting[0] < ENOUGH:
			continue
		var idle: float = waiting[3] / waiting[0]
		var idle_edge: Dictionary = {}  # Where a move could take it → what a point of edge there is worth to a man who waits.
		for to in PLACES:
			var w: Array = sums[spot][FightSense.WAIT + to]
			idle_edge[to] = [w[7] / w[0], (w[9] - w[3] * w[7] / w[0]) / (w[8] - w[7] * w[7] / w[0] + EDGE_DOUBT)]
		var moves: Dictionary = {}
		for id: String in sums[spot]:
			var s: Array = sums[spot][id]
			if id.begins_with(FightSense.WAIT) or s[0] < ENOUGH:
				continue
			var p: float = s[1] / s[0]
			var to: String = FightSense.goes_to(actions.get_action(id))
			var waits: Array = idle_edge.get(to, [0.0, 0.0])
			var worth: float = (s[3] / s[0] - idle - waits[1] * (s[7] / s[0] - waits[0])) * s[0] / (s[0] + DOUBT)
			var e: float = s[7] / s[0]
			# Two straight lines at once, by odds and by edge, each pulled toward flat by its doubt.
			var pp: float = s[2] - s[1] * p + ODDS_DOUBT
			var ee: float = s[8] - s[7] * e + EDGE_DOUBT
			var pe: float = s[10] - s[7] * p
			var py: float = s[4] - s[3] * p
			var ey: float = s[9] - s[3] * e
			var under: float = pp * ee - pe * pe
			var slope: float = (py * ee - ey * pe) / under
			var edge: float = (ey * pp - py * pe) / under - waits[1] if to != "" else 0.0
			var ends: Array[float] = []
			for n in [5, 6]:
				ends.append(snappedf(100.0 * (s[n] / s[0] - waiting[n] / waiting[0]) * s[0] / (s[0] + FINISH_DOUBT), 0.01))
			moves[id] = [snappedf(worth, 0.01), snappedf(p, 0.001), snappedf(slope, 0.01), snappedf(e, 0.001), snappedf(edge, 0.01), ends[0], ends[1], int(s[0])]
		out[spot] = moves
	return out


## The AI with a note taken of everything it does, trying a move at random now and then.
class Watched:
	extends FighterAI

	var explore: float = 0.0
	## [tick, spot, move or WAIT, the odds he saw, his edge where it takes the fight (FightSense.edge)]
	var looks: Array = []
	var _seen: Dictionary = {}
	var _could_guard: bool = false
	var dice := RandomNumberGenerator.new()

	func choose(view: FightView, layer: DecisionLayer) -> Decision:
		_seen.clear()
		_could_guard = false
		sense.reads("")
		var d: Decision = super(view, layer)
		var spot: String = FightSense.spot(view, sense.reading)
		if _could_guard:
			var guards: String = FightSense.spot(view, FightSense.GUARDS)
			if not d.is_idle() and view.actions.get_action(d.action_id).category == DEFENSE:
				spot = guards
			else:
				_waited(view, guards)  # He could have defended it and didn't.
		if d.is_idle():
			if sense.reading != "" or dice.randi() % WAIT_SAMPLE == 0:
				_waited(view, spot)
			return d
		var odds: float = _seen.get(d.action_id, -1.0)
		if odds < 0.0:
			var action: Dictionary = view.actions.get_action(d.action_id)
			odds = _seen_chance(view, action, view.odds(d.action_id)) if action.get(action.category, {}).has("base_success") else 1.0
		looks.append([view.now, spot, d.action_id, odds, sense.edge(view, view.actions.get_action(d.action_id))])
		return d

	## He did nothing here: also noted once for each place he could have taken the fight, with his edge there.
	func _waited(view: FightView, spot: String) -> void:
		looks.append([view.now, spot, FightSense.WAIT, 0.0, 0.0])
		for to: String in PLACES:
			looks.append([view.now, spot, FightSense.WAIT + to, 0.0, sense.edge_at(view, to)])

	func _score(view: FightView, layer: DecisionLayer, action: Dictionary, chance: float, plain: float, counter: bool) -> float:
		_seen[action.id] = chance
		return super(view, layer, action, chance, plain, counter)

	func _which_guard(view: FightView, layer: DecisionLayer, could: Array[String]) -> String:
		_could_guard = true
		if dice.randf() < explore:
			var n: int = dice.randi() % (could.size() + 1)
			return could[n] if n < could.size() else ""
		return super(view, layer, could)

	func _pick(view: FightView, weights: Array[float]) -> int:
		if dice.randf() < explore:
			return dice.randi() % weights.size()
		return super(view, weights)


func _process(_delta: float) -> bool:
	return _done
