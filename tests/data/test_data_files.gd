extends GutTest
## Validates every content file in data/ against docs/09-data-formats.md, so
## hand- or AI-written content can't break the simulation silently.

const DATA_DIR := "res://data/"
const PHASES: Array[String] = ["telegraph", "windup", "active", "recovery"]
const RANGES: Array[String] = ["long", "mid", "pocket", "clinch"]
const STANCES: Array[String] = ["orthodox", "southpaw", "switch"]
const BUILDS: Array[String] = ["lean", "average", "stocky"]
const PERSONALITY_AXES: Array[String] = ["ego", "discipline", "coachable", "loyal"]
## fighter@1 fields that a template may fill in, and their JSON types (docs/09).
const FIGHTER_FIELDS := {
	"frame": TYPE_DICTIONARY, "stance": TYPE_STRING, "stats": TYPE_DICTIONARY, "personality": TYPE_DICTIONARY,
	"style": TYPE_DICTIONARY, "gifts": TYPE_ARRAY, "flaws": TYPE_ARRAY, "techniques": TYPE_ARRAY,
	"tendencies": TYPE_DICTIONARY, "tells": TYPE_ARRAY,
}
## What an event trigger may match on (docs/09 trigger@1, TriggerLibrary).
const TRIGGER_MATCH_KEYS: Array[String] = ["actor", "action_ids", "phase", "defended"]
const TRIGGER_EVENTS: Array[String] = [
	FightEvent.ACTION_PHASE, FightEvent.ACTION_ENDED, FightEvent.STRIKE_LANDED, FightEvent.STRIKE_MISSED,
	FightEvent.ROCKED, FightEvent.KNOCKDOWN, FightEvent.GOT_UP, FightEvent.RECOVERED,
	FightEvent.RANGE_CHANGED, FightEvent.CAGE_CHANGED, FightEvent.POSITION_CHANGED,
	FightEvent.GRAPPLE_WON, FightEvent.GRAPPLE_STOPPED,
]
const LEANINGS: Array[String] = ["pace", "range", "base", "risk"]
const CATEGORIES: Array[String] = ["strike", "takedown", "defense", "movement", "clinch", "ground", "submission", "feint"]
const ROLES: Array[String] = ["neutral", "top", "bottom", "attacker", "defender"]
## Letters the fight screen already uses (game/main.gd): reads on Q and E, fast, pause, towel, sounds.
const LETTER_KEYS_TAKEN: Array[String] = ["Q", "E", "F", "P", "T", "M"]
## What a focus call (docs/09 call@2) may hold.
const FOCUS_KEYS: Array[String] = ["duration_ms", "leanings", "weights", "read_bonus", "sprawl_bonus", "struggle", "struggle_stamina", "cover_bonus", "hunt", "cut", "grip_bonus", "bottom_strikes", "lead_rate", "guard_drop"]
## Where a submission (docs/09 action@2 `submission.escape_to`, D126) leaves the fight when the defender gets out.
const ESCAPES: Array[String] = ["back", "scramble"]
## The minigames a session can be played as (D38, docs/02 §3.2).
const MINIGAMES: Array[String] = [
	"mitt_work", "heavy_bag", "thai_pads", "wrestling_chain", "sprawl_reflex",
	"rolling_puzzle", "roadwork", "film_study", "hard_sparring", "meditation",
]
const ALLOWS: Array[String] = [
	"elbows", "head_strikes_on_ground", "knees_to_head_standing",
	"knees_to_head_grounded", "heel_hooks", "slams", "takedowns", "soccer_kicks", "stomps",
]

## schema → folder, required fields and their JSON types.
const SCHEMAS := {
	"enum@1": { "folder": "enums", "fields": { "values": TYPE_DICTIONARY } },
	"action@2": { "folder": "actions", "fields": {
		"name": TYPE_STRING, "category": TYPE_STRING, "positions": TYPE_ARRAY, "ranges": TYPE_ARRAY,
		"phases_ms": TYPE_DICTIONARY, "stamina_cost": TYPE_FLOAT, "flags_self": TYPE_ARRAY,
		"stats": TYPE_DICTIONARY, "opportunities": TYPE_ARRAY,
	} },
	"position@2": { "folder": "positions", "fields": {
		"name": TYPE_STRING, "phase": TYPE_STRING, "roles": TYPE_ARRAY,
		"stamina_drain_per_s": TYPE_DICTIONARY, "control_score": TYPE_DICTIONARY,
		"strike_damage_multiplier": TYPE_DICTIONARY, "transitions": TYPE_ARRAY,
	} },
	"call@2": { "folder": "calls", "fields": {
		"name": TYPE_STRING, "kind": TYPE_STRING, "tier": TYPE_STRING, "voice_cost": TYPE_FLOAT,
		"positions": TYPE_ARRAY, "actions": TYPE_ARRAY,
	} },
	"gameplan@2": { "folder": "gameplans", "fields": {
		"name": TYPE_STRING, "part": TYPE_STRING, "order": TYPE_FLOAT, "summary": TYPE_STRING,
		"leanings": TYPE_DICTIONARY, "weights": TYPE_DICTIONARY,
	} },
	"trigger@1": { "folder": "triggers", "fields": {
		"name": TYPE_STRING, "type": TYPE_STRING, "match": TYPE_DICTIONARY,
	} },
	"rule@2": { "folder": "rules", "fields": {
		"name": TYPE_STRING, "trigger": TYPE_STRING, "action": TYPE_STRING, "cooldown_ms": TYPE_FLOAT,
	} },
	"ruleset@1": { "folder": "rulesets", "fields": {
		"name": TYPE_STRING, "rounds": TYPE_FLOAT, "title_rounds": TYPE_FLOAT, "round_seconds": TYPE_FLOAT,
		"glove_oz": TYPE_FLOAT, "gear": TYPE_ARRAY, "allows": TYPE_DICTIONARY,
		"damage_multiplier": TYPE_FLOAT, "cut_multiplier": TYPE_FLOAT, "early_stoppage_bias": TYPE_FLOAT,
		"weigh_in": TYPE_STRING, "paid": TYPE_BOOL,
	} },
	"fighter@1": { "folder": "fighters", "fields": { "name": TYPE_STRING } },
	"playtest@1": { "folder": "playtest", "fields": {
		"name": TYPE_STRING, "order": TYPE_FLOAT, "red": TYPE_STRING, "blue": TYPE_STRING, "calls": TYPE_ARRAY,
		"rules": TYPE_ARRAY, "tell_cue": TYPE_BOOL, "tip": TYPE_STRING,
	} },
	"session@1": { "folder": "sessions", "fields": {
		"name": TYPE_STRING, "kind": TYPE_STRING, "trains": TYPE_DICTIONARY, "xp": TYPE_FLOAT, "fatigue": TYPE_FLOAT,
		"injury_risk": TYPE_FLOAT, "light": TYPE_BOOL, "leanings": TYPE_DICTIONARY, "chin_wear": TYPE_FLOAT,
	} },
	"week_plan@1": { "folder": "week_plans", "fields": { "name": TYPE_STRING, "about": TYPE_STRING, "days": TYPE_ARRAY } },
	"combo@1": { "folder": "combos", "fields": { "name": TYPE_STRING, "moves": TYPE_ARRAY } },
	"style@1": { "folder": "styles", "fields": {
		"name": TYPE_STRING, "fighter": TYPE_STRING, "roots": TYPE_ARRAY, "southpaw_chance": TYPE_FLOAT,
		"variation": TYPE_DICTIONARY, "scouting": TYPE_DICTIONARY,
	} },
	"background@1": { "folder": "backgrounds", "fields": {
		"name": TYPE_STRING, "fighter": TYPE_STRING, "about": TYPE_STRING, "strengths": TYPE_ARRAY, "weaknesses": TYPE_ARRAY,
		"style": TYPE_DICTIONARY, "frame": TYPE_DICTIONARY, "personality": TYPE_DICTIONARY, "gift_weights": TYPE_DICTIONARY,
		"flaw_weights": TYPE_DICTIONARY, "hook": TYPE_STRING, "money": TYPE_FLOAT,
	} },
	"vignette@1": { "folder": "vignettes", "fields": {
		"title": TYPE_STRING, "age": TYPE_FLOAT, "text": TYPE_STRING, "choices": TYPE_ARRAY,
	} },
	"story@1": { "folder": "stories", "fields": {
		"title": TYPE_STRING, "text": TYPE_STRING, "when": TYPE_DICTIONARY, "choices": TYPE_ARRAY,
	} },
	"gym@1": { "folder": "gyms", "fields": {
		"name": TYPE_STRING, "about": TYPE_STRING, "xp": TYPE_DICTIONARY, "fee": TYPE_ARRAY, "names": TYPE_ARRAY,
		"owners": TYPE_ARRAY, "backgrounds": TYPE_ARRAY,
	} },
	"cards@1": { "folder": "cards", "fields": {
		"name": TYPE_STRING, "about": TYPE_STRING, "names": TYPE_ARRAY, "venues": TYPE_ARRAY, "home_share": TYPE_FLOAT,
		"every_weeks": TYPE_FLOAT,
	} },
	"division@1": { "folder": "divisions", "fields": {
		"name": TYPE_STRING, "short": TYPE_STRING, "limit_kg": TYPE_FLOAT, "limit_lb": TYPE_FLOAT, "size": TYPE_FLOAT,
		"order": TYPE_FLOAT,
	} },
	"matchups@1": { "folder": "world", "fields": {
		"per_point": TYPE_FLOAT, "draw": TYPE_FLOAT, "edges": TYPE_DICTIONARY, "wins": TYPE_DICTIONARY, "losses": TYPE_DICTIONARY,
		"rounds": TYPE_DICTIONARY, "methods": TYPE_DICTIONARY, "fights_per_pair": TYPE_FLOAT,
	} },
	"move_worth@1": { "folder": "ai", "fields": {
		"seconds": TYPE_FLOAT, "fights": TYPE_FLOAT, "spots": TYPE_DICTIONARY,
	} },
	"promotions@1": { "folder": "world", "fields": {
		"regional": TYPE_DICTIONARY, "organisations": TYPE_ARRAY, "first": TYPE_ARRAY, "second": TYPE_ARRAY,
		"organisation_venues": TYPE_ARRAY, "real": TYPE_ARRAY,
	} },
	"tip@1": { "folder": "tips", "fields": {
		"title": TYPE_STRING, "text": TYPE_STRING, "where": TYPE_STRING, "order": TYPE_FLOAT,
	} },
	"injury@1": { "folder": "injuries", "fields": {
		"name": TYPE_STRING, "area": TYPE_STRING, "days": TYPE_ARRAY, "effects": TYPE_DICTIONARY, "about": TYPE_STRING,
	} },
	"names@1": { "folder": "names", "fields": {
		"country": TYPE_STRING, "cities": TYPE_ARRAY, "first": TYPE_ARRAY, "last": TYPE_ARRAY,
	} },
}
## How far a style sheet's opponents may differ (docs/09 style@1): each key and its largest sensible value.
const STYLE_VARIATION := { "stats": 20, "style": 40, "tendencies": 0.5, "personality": 100, "height_cm": 15 }

var _files: Dictionary = {}  # res:// path → parsed Dictionary (or null if unparseable)
var _by_folder: Dictionary = {}  # folder → { id → Dictionary }


func before_all() -> void:
	for path in _find_json(DATA_DIR):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_files[path] = parsed if parsed is Dictionary else null
		if parsed is Dictionary:
			var folder: String = path.get_base_dir().get_file()
			if not _by_folder.has(folder):
				_by_folder[folder] = {}
			_by_folder[folder][path.get_file().get_basename()] = parsed


func test_every_data_file_is_valid_json_with_a_known_schema() -> void:
	var problems: Array[String] = []
	assert_gt(_files.size(), 0, "expected content files in data/")
	for path: String in _files:
		var data: Variant = _files[path]
		if data == null:
			problems.append("%s is not a valid JSON object" % path)
		elif not SCHEMAS.has(data.get("schema")):
			problems.append("%s has unknown schema '%s'" % [path, data.get("schema")])
	_report(problems)


func test_every_id_matches_its_file_name_and_folder() -> void:
	var problems: Array[String] = []
	for path: String in _known_files():
		var data: Dictionary = _files[path]
		if data.get("id") != path.get_file().get_basename():
			problems.append("%s: id '%s' should match the file name" % [path, data.get("id")])
		var folder: String = SCHEMAS[data.schema].folder
		if path.get_base_dir().get_file() != folder:
			problems.append("%s: a %s file belongs in data/%s/" % [path, data.schema, folder])
	_report(problems)


func test_required_fields_are_present_with_the_right_types() -> void:
	var problems: Array[String] = []
	for path: String in _known_files():
		var data: Dictionary = _files[path]
		var fields: Dictionary = SCHEMAS[data.schema].fields
		for field: String in fields:
			if not data.has(field):
				problems.append("%s: missing '%s'" % [path, field])
			elif typeof(data[field]) != fields[field]:
				problems.append("%s: '%s' has the wrong type" % [path, field])
	_report(problems)


func test_action_timings_are_whole_ticks() -> void:
	var problems: Array[String] = []
	for id: String in _items("actions"):
		var phases: Dictionary = _items("actions")[id].get("phases_ms", {})
		for phase in PHASES:
			var ms: float = phases.get(phase, -1.0)
			if ms < 0 or fmod(ms, FightClock.TICK_MS) != 0:
				problems.append("action '%s': %s must be a multiple of %d ms (got %s)" % [id, phase, FightClock.TICK_MS, ms])
	_report(problems)


func test_values_come_from_the_allowed_lists() -> void:
	var problems: Array[String] = []
	_expect_in(problems, "action", "category", CATEGORIES)
	_expect_in(problems, "call", "kind", ["now", "read"])
	_expect_in(problems, "call", "tier", ["intent", "technique"])
	_expect_in(problems, "trigger", "type", ["event", "state", "threshold"])
	_expect_in(problems, "position", "phase", ["standing", "clinch", "ground"])
	for id: String in _items("positions"):
		var p: Dictionary = _items("positions")[id]
		if p.has("top_label") and (not p.top_label is String or not p.get("roles", []).has("top")):
			problems.append("position '%s': top_label is how the feed says who's on top (\"has the back\"), for a position with a top role (D130)" % id)
	_expect_in(problems, "ruleset", "weigh_in", ["same_day", "day_before"])
	for id: String in _items("rulesets"):
		var judging: Variant = _items("rulesets")[id].get("judging", Ruleset.ROUND_CARDS)
		if judging not in [Ruleset.ROUND_CARDS, Ruleset.WHOLE_FIGHT]:
			problems.append("ruleset '%s': judging is \"%s\" (round cards, left out) or \"%s\" (D141), not '%s'" % [id, Ruleset.ROUND_CARDS, Ruleset.WHOLE_FIGHT, judging])
	for id: String in _items("actions"):
		var action: Dictionary = _items("actions")[id]
		for r: String in action.get("ranges", []):
			if r not in RANGES:
				problems.append("action '%s': unknown range '%s'" % [id, r])
		for f: Dictionary in action.get("flags_self", []):
			if f.get("from") not in PHASES or f.get("to") not in PHASES:
				problems.append("action '%s': flag phases must be one of %s" % [id, PHASES])
		var downed_block: String = "strike" if action.get("strike") is Dictionary else ("ground" if action.get("ground") is Dictionary else "")
		if downed_block != "" and action[downed_block].has("downed"):
			var needs_down: bool = action.opportunities.any(func(o: Dictionary) -> bool: return o.get("opponent_flag", "") == "DOWN" and o.get("required", false))
			if not action[downed_block].downed is bool or not needs_down or not action.positions == ["standing"]:
				problems.append("action '%s': a move at a downed man (%s.downed true, D141, D142) is used standing and needs the DOWN opening (required)" % [id, downed_block])
		var push: Variant = action.get("strike", {}).get("push_m", 0.0) if action.get("strike") is Dictionary else 0.0
		if not (push is float) or push < 0.0:
			problems.append("action '%s': strike.push_m is metres pushed back, 0 or more" % id)
		if action.get("strike") is Dictionary and action.strike.has("into_shots") and (not action.strike.into_shots is bool or not action.ranges.has("pocket")):
			problems.append("action '%s': strike.into_shots (true or false, D182) is for a close strike that meets a shot from mid range" % id)
		if action.get("clinch") is Dictionary and action.clinch.has("into_strikes") and (not action.clinch.into_strikes is bool or not action.ranges.has("pocket")):
			problems.append("action '%s': clinch.into_strikes (true or false, D574) is for a tie-up that steps into a strike from mid range" % id)
		if action.get("strike") is Dictionary and action.strike.has("open_stance"):
			var open: Variant = action.strike.open_stance
			if not open is float or absf(open) > 0.2 or not action.positions.has("standing"):
				problems.append("action '%s': strike.open_stance is a standing strike's change to its odds against the opposite stance (D590), -0.2 to 0.2" % id)
		if action.get("strike") is Dictionary and action.strike.has("through_cover"):
			var through: Variant = action.strike.through_cover
			if not through is float or through <= 0.0 or through > 1.0:
				problems.append("action '%s': strike.through_cover is the share of head damage that gets through a cover-up, above 0 and up to 1 (D270)" % id)
		if action.get("strike") is Dictionary and action.strike.has("hands_down_ms"):
			var down: Variant = action.strike.hands_down_ms
			if not down is float or down <= 0.0 or int(down) % FightClock.TICK_MS != 0 or not Ruleset.is_ground_strike(action):
				problems.append("action '%s': strike.hands_down_ms is a ground strike's (D270), ms his hands stay down, a multiple of 100" % id)
		if action.get("strike") is Dictionary and action.strike.has("backs_off_ms"):
			var back: Variant = action.strike.backs_off_ms
			if not back is float or back <= 0.0 or int(back) % FightClock.TICK_MS != 0 or not Ruleset.is_ground_strike(action) or action.get("roles", []) != ["bottom"]:
				problems.append("action '%s': strike.backs_off_ms is a strike from the bottom's (D271), ms the man on top sits up away from it, a multiple of 100" % id)
		var category: String = action.get("category", "")
		if category == "defense" and action.get("defense") is Dictionary and action.defense.has("head_share"):
			var share: Variant = action.defense.head_share
			if not share is float or share <= 0.0 or share >= 1.0 or action.defense.size() != 1:
				problems.append("action '%s': a cover-up's defense block is just head_share, the share of head damage that gets through, between 0 and 1 (D180)" % id)
		elif category in ["takedown", "defense", "clinch", "ground", "submission"]:
			var block: Variant = action.get(category)
			if not block is Dictionary or not block.get("base_success") is float:
				problems.append("action '%s': a %s move needs a '%s' block with base_success" % [id, category, category])
			elif not block.get("partial_within", 0.0) is float or block.get("partial_within", 0.0) < 0.0:
				problems.append("action '%s': %s.partial_within is a chance, 0 or more" % [id, category])
			elif block.has("ties_up_ms") and (category != "clinch" or not block.ties_up_ms is float or block.ties_up_ms <= 0.0):
				problems.append("action '%s': ties_up_ms (how long the collar tie breaks the opponent's posture) is a clinch move's, in ms (D129; on the ground the tie-up is a grip, D263)" % id)
			elif (block.has("drives_m") or block.has("turns")) and (category != "clinch" or not block.get("drives_m", 1.0) is float \
					or block.get("drives_m", 1.0) <= 0.0 or not block.get("turns", false) is bool):
				problems.append("action '%s': drives_m (metres walked back to the fence, above 0) and turns (true or false) are a clinch move's (D220)" % id)
			elif (block.has("posts_ms") or block.has("clears_post")) and (category != "clinch" or not block.get("posts_ms", 100.0) is float \
					or block.get("posts_ms", 100.0) <= 0.0 or int(block.get("posts_ms", 100.0)) % FightClock.TICK_MS != 0 or not block.get("clears_post", false) is bool \
					or not action.get("positions", []).has("standing")):
				problems.append("action '%s': posts_ms (how long the head post holds, ms, a multiple of %d) and clears_post (true: swats it off) are a clinch move's that works on the feet too (D490)" % [id, FightClock.TICK_MS])
			elif block.has("grip") and not ((category == "clinch" and block.grip in ["inside", "strip"]) \
					or (category == "ground" and block.grip in ["collar", "wrist", "posture", "half_inside", "frame", "flatten", "two_on_one", "strip_hands"])):
				problems.append("action '%s': grip is a clinch move's (\"inside\" to pummel for an underhook, \"strip\" to take one of his off, D261) or a ground move's (\"collar\", \"wrist\", \"posture\", \"half_inside\", D263; \"frame\", \"flatten\", \"two_on_one\", \"strip_hands\", D264)" % id)
			elif (block.has("throw") or block.has("landing_damage")) and (category != "takedown" or not block.get("throw", false) is bool \
					or not block.get("landing_damage", 0.0) is float or block.get("landing_damage", 0.0) < 0.0):
				problems.append("action '%s': throw (true or false) and landing_damage (0 or more) are a takedown's (D128)" % id)
			elif category == "submission" and (not block.get("start_danger") is float or block.start_danger <= 0.0 or block.start_danger >= 100.0 \
					or block.get("escape_to") not in ESCAPES):
				problems.append("action '%s': a submission needs start_danger (between 0 and 100) and escape_to (one of %s)" % [id, ESCAPES])
			elif block.has("ai_without_opening") and (category != "submission" or not _any_time_ok(block.ai_without_opening, action.get("positions", []))):
				problems.append("action '%s': ai_without_opening (true or false, or a list of the move's positions, D132) is a submission's (D130)" % id)
			elif (block.has("leg_lock") or block.has("step")) and (category != "submission" or not block.get("leg_lock", false) is bool \
					or not block.get("step", 20.0) is float or block.get("step", 20.0) <= 0.0 or block.get("step", 20.0) > 100.0):
				problems.append("action '%s': leg_lock (true or false) and step (danger a beat, above 0 up to 100) are a submission's (D132)" % id)
			elif (block.has("position_bonus") or block.has("leaves_down_ms")) and not _stand_up_ok(category, block, action.get("positions", [])):
				problems.append("action '%s': position_bonus (a bonus for each of the move's positions it names) and leaves_down_ms (ms the man underneath stays down, a multiple of %d, above 0) are a ground move's (D331, D332)" % [id, FightClock.TICK_MS])
		if category == "defense" and action.get("defense") is Dictionary and not action.defense.has("head_share"):
			var against: Array = action.defense.get("against_categories", []) + action.defense.get("against_strikes", [])
			if against.is_empty():
				problems.append("action '%s': a defense names what it stops: against_categories (moves of a category) or against_strikes (strikes by id, D180)" % id)
			var hidden: Variant = action.defense.get("hidden_by", 0.0)
			if not hidden is float or hidden < 0.0 or (action.defense.has("hidden_by") and not action.defense.has("against_strikes")):
				problems.append("action '%s': hidden_by (how much more the striker's skill above 50 counts against it, 0 or more) is a strike defence's (D180)" % id)
			for strike_id: Variant in action.defense.get("against_strikes", []):
				var strike: Dictionary = _items("actions").get(strike_id, {})
				if strike.get("category", "") != "strike":
					problems.append("action '%s': against_strikes names strikes, not '%s' (D180)" % [id, strike_id])
			_check_strike_defence(problems, id, action.defense)
		if category == "feint":
			var feint: Variant = action.get("feint")
			if not feint is Dictionary or not feint.get("base_success") is float or not feint.get("bites_ms") is float \
					or feint.bites_ms <= 0.0 or fmod(feint.bites_ms, FightClock.TICK_MS) != 0:
				problems.append("action '%s': a feint needs a 'feint' block with base_success and bites_ms (how long the opponent bites, a multiple of %d ms, D131)" % [id, FightClock.TICK_MS])
		if action.has("basic") and not action.basic is bool:
			problems.append("action '%s': basic is true or false" % id)
		for r: Variant in action.get("roles", []):
			if r not in ROLES:
				problems.append("action '%s': unknown role '%s'" % [id, r])
	for id: String in _items("rulesets"):
		var allows: Dictionary = _items("rulesets")[id].get("allows", {})
		var keys: Array = allows.keys()
		keys.sort()
		var expected: Array = ALLOWS.duplicate()
		expected.sort()
		if keys != expected:
			problems.append("ruleset '%s': 'allows' must list exactly %s" % [id, ALLOWS])
		var lengths: Variant = _items("rulesets")[id].get("round_lengths", [])
		if not lengths is Array or (not lengths.is_empty() and lengths.size() != int(_items("rulesets")[id].get("rounds", 0))):
			problems.append("ruleset '%s': round_lengths is one length in seconds a round, or left out (D141)" % id)
		else:
			for n: Variant in lengths:
				if not n is float or n <= 0.0 or fmod(n, 1.0) != 0.0:
					problems.append("ruleset '%s': each of round_lengths is a whole number of seconds (D141)" % id)
	_report(problems)


## A ground move's position_bonus and leaves_down_ms (D331, D332): bonuses for its own positions,
## and a whole number of ticks down.
static func _stand_up_ok(category: String, block: Dictionary, positions: Array) -> bool:
	if category != "ground":
		return false
	var bonuses: Variant = block.get("position_bonus", {})
	if not bonuses is Dictionary:
		return false
	for where: Variant in bonuses:
		if not positions.has(where) or not bonuses[where] is float:
			return false
	var down: Variant = block.get("leaves_down_ms", float(FightClock.TICK_MS))
	return down is float and down > 0.0 and fmod(down, FightClock.TICK_MS) == 0.0


func test_references_point_to_things_that_exist() -> void:
	var problems: Array[String] = []
	var flags: Dictionary = _items("enums").get("flags", {}).get("values", {})
	var stats: Dictionary = _items("enums").get("stats", {}).get("values", {})
	for id: String in _items("actions"):
		var a: Dictionary = _items("actions")[id]
		var where := "action '%s'" % id
		_expect_ids(problems, where, "positions", a.get("positions", []))
		for f: Dictionary in a.get("flags_self", []):
			_expect_key(problems, where, "flag", f.get("flag"), flags)
		for o: Dictionary in a.get("opportunities", []):
			if o.has("own_flag") == o.has("opponent_flag"):
				problems.append("%s: each opportunity names one flag, opponent_flag or own_flag" % where)
			_expect_key(problems, where, "flag", o.get("own_flag", o.get("opponent_flag")), flags)
			if o.has("own_flag") and o.get("required", false) and o.own_flag not in ["HELD_ON_FENCE", "UNDERHOOK", "OVERHOOK", "HEAD_POSTED"]:
				problems.append("%s: an own_flag opportunity can be required only for HELD_ON_FENCE (the spin-off, D220), UNDERHOOK or OVERHOOK (turning him, stripping a grip, D261) or HEAD_POSTED (swatting the post, D492)" % where)
			if o.has("ai_takes") and (not o.ai_takes is bool or not o.get("required", false)):
				problems.append("%s: ai_takes (true or false) goes on a required opening (D128)" % where)
			if o.has("target") and o.target not in ["head", "body", "legs"]:
				problems.append("%s: an opportunity's target is head, body or legs" % where)
		for side: String in a.get("stats", {}):
			for s: String in a.stats[side]:
				_expect_key(problems, where, "stat", s, stats)
	for id: String in _items("calls"):
		var c: Dictionary = _items("calls")[id]
		var where := "call '%s'" % id
		_expect_ids(problems, where, "actions", c.get("actions", []))
		_expect_ids(problems, where, "positions", c.get("positions", []))
		if c.has("then"):
			if not c.then is Array or c.then.is_empty():
				problems.append("%s: then lists the moves that follow the first one" % where)
			else:
				_expect_ids(problems, where, "actions", c.then)
		if c.get("requires_technique") != null:
			_expect_ids(problems, where, "actions", [c.requires_technique])
		if c.get("parent") != null:
			_expect_ids(problems, where, "calls", [c.parent])
		if c.get("kind") == "read":
			if not c.has("read"):
				problems.append("%s: read calls need a 'read' block" % where)
			else:
				_expect_ids(problems, where, "triggers", [c.read.get("trigger")])
	for id: String in _items("triggers"):
		_expect_ids(problems, "trigger '%s'" % id, "actions", _items("triggers")[id].get("match", {}).get("action_ids", []))
	for id: String in _items("rules"):
		var r: Dictionary = _items("rules")[id]
		_expect_ids(problems, "rule '%s'" % id, "triggers", [r.get("trigger")])
		_expect_ids(problems, "rule '%s'" % id, "actions", [r.get("action")])
	for id: String in _items("playtest"):
		var p: Dictionary = _items("playtest")[id]
		var where := "playtest step '%s'" % id
		_expect_ids(problems, where, "fighters", [p.get("red"), p.get("blue")])
		_expect_ids(problems, where, "calls", p.get("calls", []))
		var rules: Array = p.get("rules", [])
		if rules.size() > 2:
			problems.append("%s: there are two rule slots" % where)
		for entry: Variant in rules:
			if not entry is Array or entry.size() != 2 or not entry[1] is float or entry[1] < 0.0 or entry[1] > 100.0:
				problems.append("%s: each rule is [rule id, drilled 0–100]" % where)
			else:
				_expect_ids(problems, where, "rules", [entry[0]])
	_report(problems)


func test_calls_are_an_attempt_a_focus_or_a_read() -> void:
	var problems: Array[String] = []
	var hotkeys: Dictionary = {}
	for id: String in _items("calls"):
		var c: Dictionary = _items("calls")[id]
		var where := "call '%s'" % id
		var key: Variant = c.get("hotkey")
		if key is String:
			# A letter key (Cut the cage! on R, D230): one capital, not one the fight screen already uses.
			if key.length() != 1 or key < "A" or key > "Z" or key in LETTER_KEYS_TAKEN:
				problems.append("%s: a letter hotkey is one capital the fight screen doesn't already use" % where)
		elif key != null:
			if not key is float or key < 0 or key > 9 or fmod(key, 1.0) != 0.0:
				problems.append("%s: hotkey is a digit 0–9 or null" % where)
			else:
				# Two calls can share a key when they're never possible in the same position
				# (1 is Pressure! standing and Ground and pound! on top, D121), or when one of them only
				# works on a hurt man and takes the key over then (Finish him! over Pressure!, D480).
				for other: String in hotkeys.get(key, []):
					var theirs: Array = _items("calls")[other].get("positions", [])
					var mine: Array = c.get("positions", [])
					if c.has("opponent_hurt") != _items("calls")[other].has("opponent_hurt"):
						continue
					if mine.is_empty() or theirs.is_empty() or mine.any(func(p: Variant) -> bool: return theirs.has(p)):
						problems.append("%s: hotkey %d is taken by '%s' in the same position" % [where, key, other])
				if not hotkeys.has(key):
					hotkeys[key] = []
				hotkeys[key].append(id)
		for r: Variant in c.get("roles", []):
			if r not in ROLES:
				problems.append("%s: unknown role '%s'" % [where, r])
		if c.has("positions_by_role"):
			var by_role: Variant = c.positions_by_role
			if not by_role is Dictionary:
				problems.append("%s: positions_by_role is {role: [positions]} (D271)" % where)
			else:
				for r: Variant in by_role:
					if not c.get("roles", []).has(r) or not by_role[r] is Array or by_role[r].any(func(p: Variant) -> bool: return not c.get("positions", []).has(p)):
						problems.append("%s: positions_by_role['%s'] narrows the call's positions for one of its roles (D271)" % [where, r])
		if c.has("opponent_hurt"):
			var hurt: Variant = c.opponent_hurt
			if not hurt is float or hurt <= 0.0 or hurt >= 1.0:
				problems.append("%s: opponent_hurt is the opponent's health (0–1) at or under which the call works, as well as when he's rocked (D480)" % where)
		if c.has("priority_boost"):
			problems.append("%s: priority_boost went with call@1; an accepted call claims the choice outright" % where)
		var actions: Array = c.get("actions", [])
		if c.get("kind") == "read":
			if actions.is_empty() or c.has("focus"):
				problems.append("%s: a read call names the actions it reacts with, and no focus" % where)
			if c.get("read") is Dictionary:
				_expect_ticks(problems, where, "read.duration_ms", c.read.get("duration_ms"))
				var cost: Variant = c.read.get("attention_cost", 0.0)
				if not cost is float or cost < 0.0 or cost > 0.5:
					problems.append("%s: read.attention_cost is a share of defense from 0 to 0.5" % where)
		elif actions.is_empty() == not c.has("focus"):
			problems.append("%s: a now call has either actions (an attempt) or a focus block, not both" % where)
		if c.has("then") and (c.get("kind") == "read" or actions.is_empty()):
			problems.append("%s: only an attempt has a then list" % where)
		if c.has("combo") and (not c.combo is bool or c.get("kind") != "read"):
			problems.append("%s: combo is true or false, on a read call (D133)" % where)
		if c.get("combo", false):
			for move: Variant in actions:
				if _items("actions").get(move, {}).get("category", "") != "strike":
					problems.append("%s: a combo call's actions are the single strikes it falls back on" % where)
		if c.has("focus"):
			var focus: Variant = c.focus
			if not focus is Dictionary:
				problems.append("%s: focus is an object" % where)
				continue
			for k: Variant in focus:
				if k not in FOCUS_KEYS:
					problems.append("%s: focus has unknown key '%s'" % [where, k])
			_expect_ticks(problems, where, "focus.duration_ms", focus.get("duration_ms"))
			_expect_numbers(problems, where, "focus.leanings", focus.get("leanings", {}), LEANINGS, -100, 100)
			_expect_weights(problems, where, "focus.weights", focus.get("weights", {}))
			_expect_numbers(problems, where, "focus.read_bonus", focus.get("read_bonus", {}), CATEGORIES, 0, 1)
			var sprawl: Variant = focus.get("sprawl_bonus", 0.0)
			if not sprawl is float or sprawl < 0.0 or sprawl > 1.0:
				problems.append("%s: focus.sprawl_bonus is a chance from 0 to 1" % where)
			var cover: Variant = focus.get("cover_bonus", 0.0)
			if not cover is float or cover < 0.0 or cover > 1.0:
				problems.append("%s: focus.cover_bonus is a chance from 0 to 1 (D180)" % where)
			var struggle: Variant = focus.get("struggle", 0.0)
			if not struggle is float or struggle < 0.0 or struggle > 0.5:
				problems.append("%s: focus.struggle is a push on a submission's beats, a chance from 0 to 0.5" % where)
			var struggle_stamina: Variant = focus.get("struggle_stamina", 0.0)
			if not struggle_stamina is float or struggle_stamina < 0.0:
				problems.append("%s: focus.struggle_stamina is stamina a beat, 0 or more" % where)
			var bottom: Variant = focus.get("bottom_strikes", 1.0)
			if not bottom is float or bottom < 1.0 or bottom > 10.0 or (focus.has("bottom_strikes") and not c.get("roles", []).has("bottom")):
				problems.append("%s: focus.bottom_strikes is how many times more he strikes from his back, 1 to 10, on a call heard underneath (D271)" % where)
			var grip_bonus: Variant = focus.get("grip_bonus", 0.0)
			if not grip_bonus is float or grip_bonus < 0.0 or grip_bonus > 0.5:
				problems.append("%s: focus.grip_bonus is a chance from 0 to 0.5 on every grip move (D265)" % where)
			var lead_rate: Variant = focus.get("lead_rate", 1.0)
			if not lead_rate is float or lead_rate < 1.0 or lead_rate > 4.0:
				problems.append("%s: focus.lead_rate multiplies how often he leads, 1 to 4 (D480)" % where)
			var guard_drop: Variant = focus.get("guard_drop", 0.0)
			if not guard_drop is float or guard_drop < 0.0 or guard_drop > 0.5:
				problems.append("%s: focus.guard_drop is a share of Striking defense from 0 to 0.5 (D480)" % where)
			if focus.has("hunt"):
				var hunt: Variant = focus.hunt
				if not hunt is Dictionary or hunt.keys() != ["rate"] or not hunt.rate is float or hunt.rate <= 0.0 or hunt.rate > 1.0:
					problems.append("%s: focus.hunt is {rate}, a chance a tick above 0 and up to 1 (D200)" % where)
				if c.get("roles", []) != ["top"]:
					problems.append("%s: a hunt is for the fighter on top (D200)" % where)
	for id: String in _items("gameplans"):
		var g: Dictionary = _items("gameplans")[id]
		_expect_numbers(problems, "gameplan '%s'" % id, "leanings", g.get("leanings", {}), LEANINGS, -100, 100)
		_expect_weights(problems, "gameplan '%s'" % id, "weights", g.get("weights", {}))
		if not Gameplan.PARTS.has(String(g.get("part", ""))):
			problems.append("gameplan '%s': part is one of %s (D320)" % [id, Gameplan.PARTS])
		var targets: Variant = g.get("targets", {})
		if not targets is Dictionary:
			problems.append("gameplan '%s': targets is {head|body|legs: multiplier}" % id)
		else:
			_expect_numbers(problems, "gameplan '%s'" % id, "targets", targets, ["head", "body", "legs"], 0, 10)
		if String(g.get("part", "")) == Gameplan.TARGET and (not g.get("leanings", {}).is_empty() or targets.is_empty()):
			problems.append("gameplan '%s': a target plan has targets and no leanings" % id)
	_report(problems)


func test_event_triggers_say_what_they_match() -> void:
	var problems: Array[String] = []
	for id: String in _items("triggers"):
		var t: Dictionary = _items("triggers")[id]
		var where := "trigger '%s'" % id
		if t.get("type") != "event":
			continue  # State and threshold match fields come with #16.
		if t.get("event") not in TRIGGER_EVENTS:
			problems.append("%s: event '%s' is not one of %s" % [where, t.get("event"), TRIGGER_EVENTS])
		var m: Dictionary = t.get("match", {}) if t.get("match") is Dictionary else {}
		for key: String in m:
			if key not in TRIGGER_MATCH_KEYS:
				problems.append("%s: can't match on '%s' (only %s)" % [where, key, TRIGGER_MATCH_KEYS])
		if m.has("actor") and m.actor not in ["self", "opponent"]:
			problems.append("%s: actor is 'self' or 'opponent'" % where)
		if m.has("phase") and m.phase not in PHASES:
			problems.append("%s: phase must be one of %s" % [where, PHASES])
		if m.has("defended") and not m.defended is bool:
			problems.append("%s: defended is true or false" % where)
		if m.has("action_ids") and not m.action_ids is Array:
			problems.append("%s: action_ids is a list" % where)
	_report(problems)


func test_position_transitions_lead_somewhere_real() -> void:
	var problems: Array[String] = []
	var positions: Dictionary = _items("positions")
	for id: String in positions:
		var p: Dictionary = positions[id]
		var where := "position '%s'" % id
		var seen: Dictionary = {}
		for t: Variant in p.get("transitions", []):
			if not t is Dictionary or not t.get("roles") is Dictionary:
				problems.append("%s: each transition needs {action, from_role, to, roles: {actor, opponent}}" % where)
				continue
			_expect_ids(problems, where, "actions", [t.get("action")])
			_expect_ids(problems, where, "positions", [t.get("to")])
			if t.get("from_role") not in p.get("roles", []):
				problems.append("%s: transition '%s' starts from role '%s', not one of %s" % [where, t.get("action"), t.get("from_role"), p.get("roles", [])])
			if t.get("result", "success") not in ["success", "partial", "failed", "pressed"]:
				problems.append("%s: transition '%s' has result '%s', not success, partial, failed or pressed" % [where, t.get("action"), t.get("result")])
			var key: String = "%s/%s/%s" % [t.get("action"), t.get("from_role"), t.get("result", "success")]
			if seen.has(key):
				problems.append("%s: '%s' from '%s' (%s) is listed twice" % [where, t.get("action"), t.get("from_role"), t.get("result", "success")])
			seen[key] = true
			var action: Dictionary = _items("actions").get(t.get("action"), {})
			if not action.is_empty() and id not in action.get("positions", []):
				problems.append("%s: transition '%s' uses an action that can't be done from here" % [where, t.get("action")])
			if not action.is_empty() and action.has("roles") and t.get("from_role") not in action.roles:
				problems.append("%s: transition '%s' starts from role '%s', which the action doesn't allow" % [where, t.get("action"), t.get("from_role")])
			var target: Dictionary = positions.get(t.get("to"), {})
			for side: String in ["actor", "opponent"]:
				if not target.is_empty() and t.roles.get(side) not in target.get("roles", []):
					problems.append("%s: transition '%s' gives the %s role '%s', not one of %s's roles" % [where, t.get("action"), side, t.roles.get(side), t.get("to")])
	_report(problems)


func test_fighter_profiles_are_complete_and_in_range() -> void:
	var problems: Array[String] = []
	var fighters: Dictionary = _items("fighters")
	var stats: Dictionary = _items("enums").get("stats", {}).get("values", {})
	var gifts: Dictionary = _items("enums").get("gifts", {}).get("values", {})
	var flaws: Dictionary = _items("enums").get("flaws", {}).get("values", {})
	for id: String in fighters:
		var f: Dictionary = fighters[id]
		var where := "fighter '%s'" % id
		var template: Variant = f.get("template")
		if template != null:
			if not fighters.has(template):
				problems.append("%s refers to missing fighters '%s'" % [where, template])
			elif fighters[template].get("template") != null:
				problems.append("%s: template '%s' has a template of its own (one level only)" % [where, template])
		for field: String in FIGHTER_FIELDS:
			if not f.has(field):
				if template == null:
					problems.append("%s: missing '%s' (only fighters with a template may leave it out)" % [where, field])
			elif typeof(f[field]) != FIGHTER_FIELDS[field]:
				problems.append("%s: '%s' has the wrong type" % [where, field])
		if f.get("stance", "orthodox") not in STANCES:
			problems.append("%s: stance '%s' is not one of %s" % [where, f.stance, STANCES])
		var frame: Dictionary = f.get("frame", {}) if f.get("frame") is Dictionary else {}
		if frame.has("build") and frame.build not in BUILDS:
			problems.append("%s: build '%s' is not one of %s" % [where, frame.build, BUILDS])
		if f.has("home") and not _by_folder.get("names", {}).has(String(f.home)):
			problems.append("%s: home '%s' is not a country in data/names" % [where, f.home])
		if f.has("look") and (not f.look is Dictionary or FighterLook.check(f.look, true) != ""):
			problems.append("%s: look %s: %s (docs/09 fighter@1 look)" % [where, f.look, FighterLook.check(f.look if f.look is Dictionary else {}, true)])
		_expect_numbers(problems, where, "stats", f.get("stats", {}), stats.keys(), 0, 100)
		_expect_numbers(problems, where, "style", f.get("style", {}), StyleLeanings.LEANINGS, -100, 100)
		_expect_numbers(problems, where, "personality", f.get("personality", {}), PERSONALITY_AXES, -100, 100)
		for g: Variant in f.get("gifts", []):
			_expect_key(problems, where, "gift", g, gifts)
		for fl: Variant in f.get("flaws", []):
			_expect_key(problems, where, "flaw", fl, flaws)
		_expect_ids(problems, where, "actions", f.get("techniques", []))
		var tendencies: Dictionary = f.get("tendencies", {}) if f.get("tendencies") is Dictionary else {}
		var work_rate: Variant = tendencies.get("work_rate", 0.0)
		if not (work_rate is float) or work_rate < 0.0 or work_rate > 1.0:
			problems.append("%s: tendencies.work_rate must be a chance from 0 to 1" % where)
		var weights: Variant = tendencies.get("actions", {})
		if not weights is Dictionary:
			problems.append("%s: tendencies.actions must map action ids to weights" % where)
		else:
			_expect_ids(problems, where, "actions", weights.keys())
			_expect_numbers(problems, where, "tendencies.actions", weights, weights.keys(), 0, 10)
		for field: String in ["age", "potential", "chin_max"]:
			if f.has(field) and not f[field] is float:
				problems.append("%s: '%s' is a number" % [where, field])
		if f.get("age", 25.0) is float and (f.get("age", 25.0) < 14.0 or f.get("age", 25.0) > 45.0 or fmod(f.get("age", 25.0), 1.0) != 0.0):
			problems.append("%s: age is whole years from 14 to 45" % where)
		if f.get("potential", 75.0) is float and (f.get("potential", 75.0) < 0.0 or f.get("potential", 75.0) > 100.0):
			problems.append("%s: potential is 0–100" % where)
		if f.has("combos"):
			if not f.combos is Array:
				problems.append("%s: 'combos' is a list of data/combos ids" % where)
			else:
				_expect_ids(problems, where, "combos", f.combos)
		for t: Variant in f.get("tells", []):
			if not t is Dictionary or not (t.get("chance") is float) or not (t.get("within_ms") is float):
				problems.append("%s: each tell needs {trigger, action, chance, within_ms}" % where)
				continue
			_expect_ids(problems, where, "triggers", [t.get("trigger")])
			_expect_ids(problems, where, "actions", [t.get("action")])
			if t.chance < 0.0 or t.chance > 1.0 or fmod(t.within_ms, FightClock.TICK_MS) != 0:
				problems.append("%s: a tell's chance is 0–1 and within_ms a multiple of %d" % [where, FightClock.TICK_MS])
	_report(problems)


func test_combinations_are_runs_of_standing_moves_their_fighters_know() -> void:
	var problems: Array[String] = []
	var actions: Dictionary = _items("actions")
	for id: String in _items("combos"):
		var c: Dictionary = _items("combos")[id]
		var where := "combo '%s'" % id
		var moves: Array = c.get("moves", []) if c.get("moves") is Array else []
		if moves.size() < 2:
			problems.append("%s: a combination is two moves or more" % where)
		_expect_ids(problems, where, "actions", moves)
		for n in moves.size():
			var a: Dictionary = actions.get(moves[n], {})
			if a.is_empty():
				continue
			var strike: bool = a.category == "strike"
			var needs: Array = a.get("opportunities", []).filter(func(o: Dictionary) -> bool: return o.get("required", false))
			var ends: bool = n == moves.size() - 1 and ((a.category == "takedown" and needs.is_empty()) or moves[n] == "clinch_entry")
			if not a.positions.has("standing") or (not strike and not ends):
				problems.append("%s: '%s' isn't a strike thrown standing (the last move may be a shot or a tie-up)" % [where, moves[n]])
	var basic: Array = actions.keys().filter(func(a: String) -> bool: return actions[a].get("basic", false))
	var roster := FighterLibrary.load_dir()
	for id: String in _items("fighters"):
		var f: Dictionary = roster.profile(id)
		for combo: Variant in f.get("combos", []):
			for move: Variant in _items("combos").get(combo, {}).get("moves", []):
				if move not in f.get("techniques", []) and move not in basic:
					problems.append("fighter '%s': combo '%s' needs '%s', which they don't know" % [id, combo, move])
	_report(problems)


func test_training_sessions_train_real_stats_in_shares_that_add_up() -> void:
	var problems: Array[String] = []
	var stats: Dictionary = _items("enums").get("stats", {}).get("values", {})
	for id: String in _items("sessions"):
		var s: Dictionary = _items("sessions")[id]
		var where := "session '%s'" % id
		var trains: Variant = s.get("trains", {})
		if not trains is Dictionary:
			continue  # The type check reports it.
		_expect_numbers(problems, where, "trains", trains, stats.keys(), 0, 1)
		var total: float = 0.0
		for stat: Variant in trains:
			total += float(trains[stat]) if trains[stat] is float else 0.0
		if not trains.is_empty() and absf(total - 1.0) > 0.001:
			problems.append("%s: the shares in trains add up to %s, not 1" % [where, total])
		if s.get("xp") is float and (s.xp < 0.0 or (s.xp > 0.0) == trains.is_empty()):
			problems.append("%s: xp is 0 or more, and only a session that trains something has any" % where)
		if s.get("fatigue") is float and (s.fatigue < -100.0 or s.fatigue > 100.0):
			problems.append("%s: fatigue is −100 to 100 (negative takes it away)" % where)
		if s.get("injury_risk") is float and (s.injury_risk < 0.0 or s.injury_risk > 0.05):
			problems.append("%s: injury_risk is a chance per session from 0 to 0.05" % where)
		var area: Variant = s.get("injury_area")
		if s.get("injury_risk") is float and s.injury_risk > 0.0 and area not in TrainingCamp.INJURY_AREAS:
			problems.append("%s: a session that can hurt says where (injury_area: one of %s)" % [where, TrainingCamp.INJURY_AREAS])
		elif area != null and area not in TrainingCamp.INJURY_AREAS:
			problems.append("%s: injury_area is null or one of %s" % [where, TrainingCamp.INJURY_AREAS])
		if s.has("heals") and (not s.heals is float or s.heals < 0.0 or s.heals > 7.0 or not s.get("light", false)):
			problems.append("%s: heals is extra days of healing a session, 0–7, and only a light session heals" % where)
		if s.get("chin_wear") is float and (s.chin_wear < 0.0 or s.chin_wear > 1.0):
			problems.append("%s: chin_wear is Chin points lost per session, 0 to 1" % where)
		_expect_numbers(problems, where, "leanings", s.get("leanings", {}), LEANINGS, -1, 1)
		if s.get("kind") is String and s.kind not in TrainingLibrary.KINDS:
			problems.append("%s: kind '%s' is one of %s" % [where, s.kind, TrainingLibrary.KINDS])
		var minigame: Variant = s.get("minigame")
		if minigame != null and minigame not in MINIGAMES:
			problems.append("%s: minigame '%s' is null or one of %s" % [where, minigame, MINIGAMES])
		if s.has("drills_rule") and (not s.drills_rule is float or not int(s.drills_rule) in range(1, DrilledRules.MAX_SLOTS + 1)
				or float(s.xp) <= 0.0):
			problems.append("%s: drills_rule is the rule slot it drills (1–%d, D402), on a session that trains" % [where, DrilledRules.MAX_SLOTS])
	_report(problems)


func test_week_plans_fill_six_days_of_two_sessions() -> void:
	var problems: Array[String] = []
	for id: String in _items("week_plans"):
		var p: Dictionary = _items("week_plans")[id]
		var where := "week plan '%s'" % id
		var days: Variant = p.get("days", [])
		if not days is Array or days.size() != TrainingCamp.DAYS:
			problems.append("%s: days lists Monday to Saturday (%d days)" % [where, TrainingCamp.DAYS])
			continue
		for day: Variant in days:
			if not day is Array or day.size() != TrainingCamp.SLOTS_PER_DAY:
				problems.append("%s: each day is [morning, evening]" % where)
			else:
				_expect_ids(problems, where, "sessions", day)
		var instruction: Variant = p.get("instruction")
		if instruction != null:
			_expect_ids(problems, where, "gameplans", [instruction])
			if _items("gameplans").has(instruction) and _items("gameplans")[instruction].get("leanings", {}).is_empty():
				problems.append("%s: the instruction must push a leaning (a target plan pushes none, D320)" % where)
	_report(problems)


func test_style_sheets_build_on_a_real_fighter_and_carry_a_scouting_card() -> void:
	var problems: Array[String] = []
	var fighters: Dictionary = _items("fighters")
	assert_gt(_items("styles").size(), 0, "expected style sheets in data/styles")
	for id: String in _items("styles"):
		var s: Dictionary = _items("styles")[id]
		var where := "style '%s'" % id
		var base: Variant = s.get("fighter")
		if not fighters.has(base):
			problems.append("%s refers to missing fighters '%s'" % [where, base])
		elif fighters[base].get("template") != null:
			problems.append("%s: signature fighter '%s' must not use a template" % [where, base])
		_expect_numbers(problems, where, "variation", s.get("variation", {}), STYLE_VARIATION.keys(), 0, 100)
		var variation: Dictionary = s.get("variation", {}) if s.get("variation") is Dictionary else {}
		for key: String in STYLE_VARIATION:
			if not variation.has(key):
				problems.append("%s: variation is missing '%s'" % [where, key])
			elif variation[key] is float and variation[key] > STYLE_VARIATION[key]:
				problems.append("%s: variation.%s is over %s" % [where, key, STYLE_VARIATION[key]])
		var chance: Variant = s.get("southpaw_chance")
		if chance is float and (chance < 0.0 or chance > 1.0):
			problems.append("%s: southpaw_chance must be from 0 to 1" % where)
		var card: Dictionary = s.get("scouting", {}) if s.get("scouting") is Dictionary else {}
		for field: String in ["summary", "how_to_beat"]:
			if not (card.get(field) is String) or String(card.get(field)).is_empty():
				problems.append("%s: scouting.%s must be a sentence" % [where, field])
		for field: String in ["strengths", "weaknesses"]:
			if not (card.get(field) is Array) or (card.get(field) as Array).is_empty():
				problems.append("%s: scouting.%s must list at least one" % [where, field])
		var tell: Variant = card.get("tell", null)
		if tell != null and not tell is String:
			problems.append("%s: scouting.tell must be a sentence or null" % where)
		if base in fighters and (tell != null) != not (fighters[base].get("tells", []) as Array).is_empty():
			problems.append("%s: scouting.tell should describe the signature fighter's tell, and only if it has one" % where)
		if s.has("habits"):  # His own habits (D401): extra tells a generated man may roll.
			var signature: Array = fighters.get(base, {}).get("tells", []) if base in fighters else []
			if not s.habits is Array or (s.habits as Array).is_empty():
				problems.append("%s: habits must list at least one tell" % where)
			else:
				for h: Variant in s.habits:
					if not h is Dictionary:
						problems.append("%s: each habit is {trigger, action, chance, within_ms}" % where)
						continue
					if not _items("triggers").has(String(h.get("trigger", ""))):
						problems.append("%s: habit trigger '%s' is not in data/triggers" % [where, h.get("trigger")])
					var action: String = String(h.get("action", ""))
					var basic: bool = bool(_items("actions").get(action, {}).get("basic", false))
					if base in fighters and not basic and not (fighters[base].get("techniques", []) as Array).has(action):
						problems.append("%s: habit move '%s' isn't one of %s's techniques" % [where, action, base])
					var chance_of: Variant = h.get("chance")
					if not (chance_of is float) or chance_of <= 0.0 or chance_of > 1.0:
						problems.append("%s: a habit's chance is over 0, up to 1" % where)
					var within: int = int(h.get("within_ms", 0))
					if within < 300 or within > 3000 or within % 100 != 0:
						problems.append("%s: a habit's within_ms is 300–3000, a multiple of 100" % where)
					for t: Dictionary in signature:
						if String(t.trigger) == String(h.get("trigger", "")) and String(t.action) == action:
							problems.append("%s: habit %s>%s is already the signature fighter's tell" % [where, t.trigger, action])
		if s.has("gameplan"):
			var plan: Variant = s.gameplan
			if not plan is Dictionary or not plan.keys().all(func(k: String) -> bool: return Gameplan.PARTS.has(k)):
				problems.append("%s: gameplan is {approach, target, where} (D324)" % where)
			elif Gameplan.check(plan) != "":
				problems.append("%s: gameplan: %s" % [where, Gameplan.check(plan)])
		if s.has("gameplans"):
			# The other plans his corner may roll for a career fight (D404).
			if not s.gameplans is Array or not s.has("gameplan"):
				problems.append("%s: gameplans is a list of {approach, target, where}, beside gameplan (D404)" % where)
			else:
				for plan: Variant in s.gameplans:
					if not plan is Dictionary or plan.keys().size() != 3 \
							or not plan.keys().all(func(k: String) -> bool: return Gameplan.PARTS.has(k)):
						problems.append("%s: each of gameplans is {approach, target, where} (D404)" % where)
					elif Gameplan.check(plan) != "":
						problems.append("%s: gameplans: %s" % [where, Gameplan.check(plan)])
					elif plan == s.gameplan or s.gameplans.count(plan) > 1:
						problems.append("%s: gameplans repeats a plan (D404)" % where)
	_report(problems)


func test_backgrounds_build_on_a_real_fighter_with_real_stats_gifts_and_flaws() -> void:
	var problems: Array[String] = []
	var fighters: Dictionary = _items("fighters")
	var stats: Dictionary = _items("enums").get("stats", {}).get("values", {})
	var gifts: Dictionary = _items("enums").get("gifts", {}).get("values", {})
	var flaws: Dictionary = _items("enums").get("flaws", {}).get("values", {})
	assert_eq(_items("backgrounds").size(), 12, "the 12 backgrounds of docs/02 §1.2")
	for id: String in _items("backgrounds"):
		var b: Dictionary = _items("backgrounds")[id]
		var where := "background '%s'" % id
		var base: Variant = b.get("fighter")
		if not fighters.has(base):
			problems.append("%s refers to missing fighters '%s'" % [where, base])
		elif fighters[base].get("template") != null:
			problems.append("%s: fighter '%s' must not use a template" % [where, base])
		for field: String in ["strengths", "weaknesses"]:
			for stat: Variant in b.get(field, []):
				if not stats.has(stat):
					problems.append("%s: %s has unknown stat '%s'" % [where, field, stat])
		for stat: Variant in b.get("strengths", []):
			if stat in b.get("weaknesses", []):
				problems.append("%s: %s is both a strength and a weakness" % [where, stat])
		_expect_numbers(problems, where, "style", b.get("style", {}), LEANINGS, -100, 100)
		_expect_numbers(problems, where, "personality", b.get("personality", {}), PERSONALITY_AXES, -100, 100)
		_expect_numbers(problems, where, "gift_weights", b.get("gift_weights", {}), gifts.keys(), 0, 10)
		_expect_numbers(problems, where, "flaw_weights", b.get("flaw_weights", {}), flaws.keys(), 0, 10)
		var frame: Dictionary = b.get("frame", {}) if b.get("frame") is Dictionary else {}
		var heights: Variant = frame.get("height_cm")
		if not (heights is Array and heights.size() == 2 and float(heights[0]) >= 150.0 and float(heights[0]) <= float(heights[1]) and float(heights[1]) <= 210.0):
			problems.append("%s: frame.height_cm must be [low, high] from 150 to 210 cm" % where)
		if not frame.get("build") in BUILDS:
			problems.append("%s: frame.build must be one of %s" % [where, BUILDS])
		if float(b.get("money", 0.0)) < 0.0:
			problems.append("%s: money can't be below 0" % where)
		for field: String in ["about", "hook"]:
			if String(b.get(field, "")).is_empty():
				problems.append("%s: %s must be a sentence" % [where, field])
	_report(problems)


func test_every_country_has_hometowns_and_names() -> void:
	var problems: Array[String] = []
	assert_gt(_items("names").size(), 0, "expected countries in data/names")
	for id: String in _items("names"):
		var c: Dictionary = _items("names")[id]
		for field: String in ["cities", "first", "last"]:
			var list: Variant = c.get(field)
			if not (list is Array) or (list as Array).is_empty() or not (list as Array).all(func(x: Variant) -> bool: return x is String and x != ""):
				problems.append("names '%s': %s must be a list of names" % [id, field])
			elif (list as Array).size() != _unique(list).size():
				problems.append("names '%s': %s has a name twice" % [id, field])
	_report(problems)


# --- helpers -----------------------------------------------------------------

static func _unique(list: Array) -> Array:
	var out: Array = []
	for x: Variant in list:
		if not x in out:
			out.append(x)
	return out


func _known_files() -> Array:
	return _files.keys().filter(func(p: String) -> bool:
		return _files[p] != null and SCHEMAS.has(_files[p].get("schema")))


func _items(folder: String) -> Dictionary:
	return _by_folder.get(folder, {})


## A hold's `ai_without_opening`: true or false, or a list of positions it's done from (D132).
static func _any_time_ok(value: Variant, positions: Array) -> bool:
	if value is bool:
		return true
	return value is Array and not (value as Array).is_empty() and (value as Array).all(func(p: Variant) -> bool: return p in positions)


func _expect_in(problems: Array[String], type: String, field: String, allowed: Array) -> void:
	var folder: String = ""
	for schema: String in SCHEMAS:
		if schema.begins_with(type + "@"):
			folder = SCHEMAS[schema].folder
	for id: String in _items(folder):
		var value: Variant = _items(folder)[id].get(field)
		if value not in allowed:
			problems.append("%s '%s': %s '%s' is not one of %s" % [type, id, field, value, allowed])


func _expect_ids(problems: Array[String], where: String, folder: String, ids: Array) -> void:
	for ref: Variant in ids:
		if not _items(folder).has(ref):
			problems.append("%s refers to missing %s '%s'" % [where, folder, ref])


func _expect_numbers(problems: Array[String], where: String, field: String, values: Variant, allowed_keys: Array, lo: float, hi: float) -> void:
	if not values is Dictionary:
		return  # The type check reports it.
	for key: Variant in values:
		if key not in allowed_keys:
			problems.append("%s: %s has unknown key '%s'" % [where, field, key])
		elif not (values[key] is float) or values[key] < lo or values[key] > hi:
			problems.append("%s: %s.%s must be a number from %d to %d" % [where, field, key, lo, hi])


## Weight multipliers keyed by an action id or a category, each 0–10.
func _expect_weights(problems: Array[String], where: String, field: String, values: Variant) -> void:
	if not values is Dictionary:
		problems.append("%s: %s is an object" % [where, field])
		return
	var keys: Array = CATEGORIES.duplicate()
	keys.append_array(_items("actions").keys())
	_expect_numbers(problems, where, field, values, keys, 0, 10)


func _expect_ticks(problems: Array[String], where: String, field: String, ms: Variant) -> void:
	if not ms is float or ms <= 0.0 or fmod(ms, FightClock.TICK_MS) != 0.0:
		problems.append("%s: %s must be a positive multiple of %d ms" % [where, field, FightClock.TICK_MS])


func _expect_key(problems: Array[String], where: String, kind: String, key: Variant, known: Dictionary) -> void:
	if not known.has(key):
		problems.append("%s uses unknown %s '%s'" % [where, kind, key])


func _report(problems: Array[String]) -> void:
	if problems.is_empty():
		pass_test("no problems")
	else:
		fail_test("\n".join(problems))


func _find_json(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".json"):
			found.append(dir_path.path_join(file))
	for sub in DirAccess.get_directories_at(dir_path):
		found.append_array(_find_json(dir_path.path_join(sub)))
	return found


func test_every_coach_background_has_a_name_and_a_line_about_it() -> void:
	var problems: Array[String] = []
	var backgrounds: Dictionary = _items("enums").get("coach_backgrounds", {}).get("values", {})
	if backgrounds.is_empty():
		problems.append("data/enums/coach_backgrounds.json is missing or empty (D311)")
	for id: String in backgrounds:
		var b: Variant = backgrounds[id]
		if not b is Dictionary or not b.get("name") is String or not b.get("about") is String:
			problems.append("coach background '%s': needs a name and an about line, both text (D311)" % id)
	_report(problems)


func test_childhood_scenes_have_three_choices_that_lean_toward_real_backgrounds() -> void:
	var problems: Array[String] = []
	var stats: Dictionary = _items("enums").get("stats", {}).get("values", {})
	var backgrounds: Dictionary = _items("backgrounds")
	var covered: Dictionary = {}  # age → { background → true }
	for age: int in Childhood.AGES:
		covered[age] = {}
	for id: String in _items("vignettes"):
		var v: Dictionary = _items("vignettes")[id]
		var where := "childhood scene '%s'" % id
		var age: int = int(v.get("age", 0))
		if not covered.has(age):
			problems.append("%s: age %d isn't one of the scene ages %s (D312)" % [where, age, Childhood.AGES])
			continue
		var choices: Array = v.get("choices", [])
		if choices.size() != 3:
			problems.append("%s: needs exactly 3 choices, has %d" % [where, choices.size()])
		var choice_ids: Array = []
		for ch: Variant in choices:
			if not ch is Dictionary:
				problems.append("%s: a choice isn't an object" % where)
				continue
			var at := "%s choice '%s'" % [where, ch.get("id")]
			if not ch.get("id") is String or ch.id in choice_ids:
				problems.append("%s: needs an id of its own" % at)
			choice_ids.append(ch.get("id"))
			for field: String in ["text", "outcome"]:
				if String(ch.get(field, "")).is_empty():
					problems.append("%s: %s must be a sentence" % [at, field])
			var leans: Variant = ch.get("backgrounds")
			if not leans is Dictionary or (leans as Dictionary).is_empty():
				problems.append("%s: must lean toward at least one background" % at)
			else:
				_expect_numbers(problems, at, "backgrounds", leans, backgrounds.keys(), 1, 5)
				for bg: String in leans:
					covered[age][bg] = true
			_expect_numbers(problems, at, "stats", ch.get("stats", {}), stats.keys(), -10, 10)
			_expect_numbers(problems, at, "personality", ch.get("personality", {}), PERSONALITY_AXES, -30, 30)
			if int(ch.get("height", 0)) < -1 or int(ch.get("height", 0)) > 1:
				problems.append("%s: height leans -1, 0 or 1" % at)
			if float(ch.get("money", 0)) < 0.0:
				problems.append("%s: money can't be below 0" % at)
			var person: Variant = ch.get("person")
			if person != null and (not person is Dictionary or String(person.get("role", "")).is_empty()
					or String(person.get("about", "")).is_empty()):
				problems.append("%s: a person needs a role and an about line" % at)
	for age: int in covered:
		for bg: String in backgrounds:
			if not covered[age].has(bg):
				problems.append("no scene at age %d leans toward '%s': every background must be reachable at every age" % [age, bg])
	_report(problems)


func test_story_scenes_ask_for_real_things_and_every_choice_gives_and_costs_something() -> void:
	var problems: Array[String] = []
	var stats: Dictionary = _items("enums").get("stats", {}).get("values", {})
	var scenes: Dictionary = _items("stories")
	for id: String in scenes:
		var s: Dictionary = scenes[id]
		var where := "story scene '%s'" % id
		for key: String in s.get("when", {}):
			if not key in Story.CONDITIONS:
				problems.append("%s: when can't ask for '%s' (%s)" % [where, key, Story.CONDITIONS])
		for earlier: Variant in s.get("when", {}).get("chose", []):
			var from: Dictionary = scenes.get(String(earlier).get_slice("/", 0), {})
			if not (from.get("choices", []) as Array).any(func(ch: Dictionary) -> bool: return String(ch.id) == String(earlier).get_slice("/", 1)):
				problems.append("%s: follows '%s', which isn't a choice" % [where, earlier])
		var words: Array[String] = [String(s.title), String(s.text)]
		var choices: Array = s.get("choices", [])
		if choices.size() != 3:
			problems.append("%s: needs exactly 3 choices, has %d" % [where, choices.size()])
		var choice_ids: Array = []
		for ch: Dictionary in choices:
			var at := "%s choice '%s'" % [where, ch.get("id")]
			if String(ch.get("id", "")) == "" or ch.id in choice_ids:
				problems.append("%s: needs an id of its own" % at)
			choice_ids.append(ch.get("id"))
			for field: String in ["text", "outcome", "told"]:
				if String(ch.get(field, "")).is_empty():
					problems.append("%s: %s must be a sentence" % [at, field])
				words.append(String(ch.get(field, "")))
			for key: String in ch:
				if not key in ["id", "text", "outcome", "told"] + Story.EFFECTS:
					problems.append("%s: '%s' isn't something a choice can do (%s)" % [at, key, Story.EFFECTS])
			_expect_numbers(problems, at, "stats", ch.get("stats", {}), stats.keys(), -3, 3)
			_expect_numbers(problems, at, "personality", ch.get("personality", {}), PERSONALITY_AXES, -15, 15)
			var did: Array = Story.effects(ch).map(func(e: Dictionary) -> bool: return bool(e.good))
			if not true in did or not false in did:
				problems.append("%s: needs something it gives and something it costs (D546)" % at)
		for line: String in words:
			var left: String = line
			for word: String in Story.WORDS:
				left = left.replace("{%s}" % word, "")
			if "{" in left or "}" in left:
				problems.append("%s: a word in braces isn't one of %s: %s" % [where, Story.WORDS, line])
	assert_gte(scenes.size(), 20, "enough scenes that two careers' amateur years differ")
	_report(problems)


func test_injuries_are_in_a_real_area_cut_real_stats_and_come_from_real_sessions_and_fights() -> void:
	var problems: Array[String] = []
	var kinds: Array = []
	for id: String in _items("sessions"):
		if not String(_items("sessions")[id].get("kind", "")) in kinds:
			kinds.append(String(_items("sessions")[id].kind))
	var causes: Dictionary = {}
	for id: String in _items("injuries"):
		var inj: Dictionary = _items("injuries")[id]
		var where := "injury '%s'" % id
		if String(inj.get("id", "")) != id:
			problems.append("%s: its id must match its file name" % where)
		if not String(inj.get("area", "")) in Injuries.AREAS:
			problems.append("%s: area must be one of %s" % [where, Injuries.AREAS])
		var days: Variant = inj.get("days")
		if not (days is Array and days.size() == 2 and int(days[0]) >= 1 and int(days[0]) <= int(days[1])):
			problems.append("%s: days must be [fewest, most], at least 1" % where)
		for stat: Variant in inj.get("effects", {}):
			if not TrainingCamp.STAT_NAMES.has(stat):
				problems.append("%s: unknown stat '%s' in effects" % [where, stat])
			elif float(inj.effects[stat]) >= 0.0:
				problems.append("%s: effects take points off, so '%s' must be negative" % [where, stat])
		var camp: Variant = inj.get("camp", {})
		for kind: Variant in (camp as Dictionary).get("kinds", []) if camp is Dictionary else []:
			if not kind in kinds:
				problems.append("%s: no session is of kind '%s'" % [where, kind])
		var fight: Variant = inj.get("fight", {})
		if fight is Dictionary and not (fight as Dictionary).is_empty():
			if not String(fight.get("cause", "")) in ["head", "body", "legs", "punches"]:
				problems.append("%s: a fight cause must be head, body, legs or punches" % where)
			causes[String(fight.get("cause", ""))] = true
		var lasting: Variant = inj.get("lasting", {})
		if lasting is Dictionary and not (lasting as Dictionary).is_empty():
			if not TrainingCamp.STAT_NAMES.has(String(lasting.get("stat", ""))):
				problems.append("%s: lasting must name a real stat" % where)
			var chance: float = float(lasting.get("chance", -1.0))
			if chance <= 0.0 or chance > 1.0:
				problems.append("%s: lasting chance must be over 0 and at most 1" % where)
	for cause: String in ["head", "body", "legs", "punches"]:
		if not causes.has(cause):
			problems.append("no injury comes from a fight's '%s': every cause needs one" % cause)
	_report(problems)


func test_gyms_train_real_session_kinds_and_every_background_has_one_that_suits_him() -> void:
	var problems: Array[String] = []
	var kinds: Array = []
	for id: String in _items("sessions"):
		if not String(_items("sessions")[id].get("kind", "")) in kinds:
			kinds.append(String(_items("sessions")[id].kind))
	var backgrounds: Dictionary = _items("backgrounds")
	var suited: Dictionary = {}
	for id: String in _items("gyms"):
		var g: Dictionary = _items("gyms")[id]
		var where := "gym '%s'" % id
		_expect_numbers(problems, where, "xp", g.get("xp", {}), kinds, 0.5, 1.5)
		var fee: Variant = g.get("fee")
		if not (fee is Array and fee.size() == 2 and float(fee[0]) >= 0.0 and float(fee[0]) <= float(fee[1])):
			problems.append("%s: fee must be [low, high] dollars a month" % where)
		for field: String in ["names", "owners"]:
			var lines: Variant = g.get(field, [])
			if not lines is Array or (lines as Array).is_empty() or (lines as Array).any(func(l: Variant) -> bool: return not l is String or String(l).is_empty()):
				problems.append("%s: %s must be a list of lines" % [where, field])
		for bg: Variant in g.get("backgrounds", []):
			if not backgrounds.has(bg):
				problems.append("%s: unknown background '%s'" % [where, bg])
			suited[bg] = true
	for bg: String in backgrounds:
		if not suited.has(bg):
			problems.append("no gym suits background '%s': the first gym on offer always suits him (D313)" % bg)
	var cultures: Dictionary = _items("enums").get("gym_cultures", {}).get("values", {})
	if cultures.is_empty():
		problems.append("data/enums/gym_cultures.json is missing or empty (D313)")
	for id: String in cultures:
		var c: Variant = cultures[id]
		if not c is Dictionary or not c.get("name") is String or not c.get("about") is String:
			problems.append("gym culture '%s': needs a name and an about line (D313)" % id)
			continue
		for field: String in ["skips", "injury", "sparring_xp"]:
			if not c.get(field) is float or float(c[field]) < 0.25 or float(c[field]) > 2.0:
				problems.append("gym culture '%s': %s must be a number from 0.25 to 2" % [id, field])
	var places: Dictionary = _items("enums").get("gym_places", {}).get("values", {})
	var rooms: Dictionary = _items("enums").get("gym_rooms", {}).get("values", {})
	if places.size() != 3:
		problems.append("data/enums/gym_places.json needs three places, one for each gym on offer (D441)")
	for id: String in places:
		var pl: Variant = places[id]
		if not pl is Dictionary or not pl.get("name") is String or not pl.get("about") is String:
			problems.append("gym place '%s': needs a name and an about line (D441)" % id)
			continue
		var span: Variant = pl.get("members")
		if not (span is Array and span.size() == 2 and float(span[0]) >= 1.0 and float(span[0]) <= float(span[1])):
			problems.append("gym place '%s': members must be [low, high], at least 1" % id)
		elif not pl.get("cap") is float or float(pl.cap) < float(span[1]):
			problems.append("gym place '%s': cap must be at least its most members" % id)
		if not pl.get("floor") is float or float(pl.floor) < 3.0:
			problems.append("gym place '%s': floor must be 3 squares or more (D442)" % id)
		for room_id: Variant in pl.get("rooms", null) if pl.get("rooms") is Array else ["missing"]:
			if not rooms.has(String(room_id)):
				problems.append("gym place '%s': rooms must be gym_rooms ids (D442)" % id)
	# Rooms (D442, docs/03 §14.2): a name, a size, and something each level does.
	if rooms.size() < 3:
		problems.append("data/enums/gym_rooms.json is missing or nearly empty (D442)")
	var effects: Array[String] = ["kinds", "sessions", "injury", "night", "heals", "finds", "cap"]
	for id: String in rooms:
		var r: Variant = rooms[id]
		if not r is Dictionary or not r.get("name") is String or not r.get("about") is String:
			problems.append("gym room '%s': needs a name and an about line" % id)
			continue
		if not r.get("size") is float or not float(r.size) in [1.0, 2.0]:
			problems.append("gym room '%s': size must be 1 or 2 floor squares" % id)
		if not effects.any(func(f: String) -> bool: return r.has(f)):
			problems.append("gym room '%s': does nothing (one of %s)" % [id, ", ".join(effects)])
		_expect_numbers(problems, "gym room '%s'" % id, "kinds", r.get("kinds", {}), kinds, 0.0, 0.2)
		_expect_numbers(problems, "gym room '%s'" % id, "sessions", r.get("sessions", {}), _items("sessions").keys(), 0.0, 0.2)
		_expect_numbers(problems, "gym room '%s'" % id, "injury", r.get("injury", {}), kinds, 0.0, 0.3)
	for id: String in _items("gyms"):
		var gym_rooms: Variant = _items("gyms")[id].get("rooms")
		if not gym_rooms is Array or (gym_rooms as Array).is_empty() or (gym_rooms as Array).any(func(r: Variant) -> bool: return not rooms.has(String(r))):
			problems.append("gym '%s': rooms must be a list of gym_rooms ids it opens with (D442)" % id)
	for id: String in _items("sessions"):
		var session: Dictionary = _items("sessions")[id]
		if session.has("needs") or session.has("instead"):
			var needs: Variant = session.get("needs")
			if not needs is Array or (needs as Array).is_empty() or (needs as Array).any(func(r: Variant) -> bool: return not rooms.has(String(r))):
				problems.append("session '%s': needs must be a list of gym_rooms ids (D442)" % id)
			var instead: String = String(session.get("instead", ""))
			if not _items("sessions").has(instead) or _items("sessions")[instead].has("needs"):
				problems.append("session '%s': instead must be a session that needs no room (D442)" % id)
		if session.has("partner") and not session.partner is bool:
			problems.append("session '%s': partner must be true or false: whether a sparring partner at the gym helps it (D444)" % id)
	_report(problems)


func test_stable_focuses_train_a_real_stat_group_and_a_real_session_kind() -> void:
	var problems: Array[String] = []
	var focuses: Dictionary = _items("enums").get("stable_focus", {}).get("values", {})
	var groups: Array = (_items("enums").get("stats", {}).get("values", {}) as Dictionary).values()
	var kinds: Array = []
	for id: String in _items("sessions"):
		kinds.append(String(_items("sessions")[id].get("kind", "")))
	if not focuses.has("all_round"):
		problems.append("data/enums/stable_focus.json needs all_round, the focus a man signs with (D445)")
	for id: String in focuses:
		var f: Variant = focuses[id]
		if not f is Dictionary or String(f.get("name", "")) == "" or String(f.get("about", "")) == "":
			problems.append("stable focus '%s': needs a name and an about line (D445)" % id)
			continue
		if f.has("group") and not String(f.group) in groups:
			problems.append("stable focus '%s': group must be a data/enums/stats group (D445)" % id)
		if not String(f.get("kind", "")) in kinds:
			problems.append("stable focus '%s': kind must be a session kind, whose rooms count for it (D445)" % id)
	_report(problems)


func test_coach_roles_train_a_real_stat_group_or_the_cut_and_come_from_real_styles() -> void:
	var problems: Array[String] = []
	var roles: Dictionary = _items("enums").get("coach_roles", {}).get("values", {})
	var personalities: Dictionary = _items("enums").get("coach_personalities", {}).get("values", {})
	var groups: Array = (_items("enums").get("stats", {}).get("values", {}) as Dictionary).values()
	if roles.size() < 3:
		problems.append("data/enums/coach_roles.json is missing or nearly empty (D443)")
	var claimed: Dictionary = {}
	for id: String in roles:
		var r: Dictionary = roles[id]
		if String(r.get("name", "")) == "" or String(r.get("about", "")) == "":
			problems.append("coach role '%s': needs a name and an about (D443)" % id)
		if r.has("group") == r.has("cut"):
			problems.append("coach role '%s': needs a stat group (with xp) or a cut, not both (D443)" % id)
		if r.has("group") and (not String(r.group) in groups or not (r.get("xp") is float and float(r.xp) > 0.0)):
			problems.append("coach role '%s': group must be a data/enums/stats group and xp a share above 0 (D443)" % id)
		if r.has("cut") and not (r.cut is float and float(r.cut) > 0.0 and float(r.cut) * 3.0 <= 1.0):
			problems.append("coach role '%s': cut must be a share above 0, at most a third (D443)" % id)
		for style: Variant in r.get("styles", []):
			if not _items("styles").has(String(style)):
				problems.append("coach role '%s': style '%s' isn't in data/styles (D443)" % [id, style])
			if claimed.has(String(style)):
				problems.append("style '%s' coaches two roles (D443)" % style)
			claimed[String(style)] = true
		if not r.get("career") is Array or (r.career as Array).is_empty():
			problems.append("coach role '%s': career must be a list of lines for coaches who never fought (D443)" % id)
	for id: String in _items("styles"):
		if not claimed.has(id):
			problems.append("style '%s' coaches no role in data/enums/coach_roles.json (D443)" % id)
	if personalities.size() < 2:
		problems.append("data/enums/coach_personalities.json is missing or nearly empty (D443)")
	for id: String in personalities:
		var pe: Dictionary = personalities[id]
		if String(pe.get("name", "")) == "" or String(pe.get("about", "")) == "":
			problems.append("coach personality '%s': needs a name and an about (D443)" % id)
		for field: String in ["xp", "injury", "skips"]:
			if pe.has(field) and not (pe[field] is float and float(pe[field]) > 0.0):
				problems.append("coach personality '%s': %s must be a number above 0 (D443)" % [id, field])
	_report(problems)


func test_local_cards_and_tournaments_name_a_city_and_a_venue() -> void:
	var problems: Array[String] = []
	var cards: Dictionary = _items("cards")
	if not cards.has("local"):
		problems.append("data/cards/local.json is missing: amateur offers are on local cards (D314)")
	for id: String in cards:
		var c: Dictionary = cards[id]
		var where := "cards '%s'" % id
		for field: String in ["names", "venues"]:
			var lines: Variant = c.get(field, [])
			if not lines is Array or (lines as Array).is_empty() or (lines as Array).any(func(l: Variant) -> bool: return not l is String or String(l).is_empty()):
				problems.append("%s: %s must be a list of lines" % [where, field])
		for line: Variant in c.get("names", []):
			if line is String and not String(line).contains("{city}"):
				problems.append("%s: the name '%s' says where with {city}" % [where, line])
		if c.get("home_share") is float and (float(c.home_share) < 0.0 or float(c.home_share) > 1.0):
			problems.append("%s: home_share is a share from 0 to 1" % where)
		if c.get("every_weeks") is float and float(c.every_weeks) < 1.0:
			problems.append("%s: every_weeks is 1 or more" % where)
		if c.has("size") and (not c.size is float or not int(c.size) in Tournament.SIZES):
			problems.append("%s: a tournament's size is one of %s (D315)" % [where, Tournament.SIZES])
	for path: String in [Tournament.CARDS_SMALL, Tournament.CARDS_BIG]:
		var t: Dictionary = cards.get(path.get_file().get_basename(), {})
		if t.is_empty():
			problems.append("%s is missing: tournaments are named from it (D315)" % path)
		elif int(t.get("size", 0)) != (Tournament.SIZES[0] if path == Tournament.CARDS_SMALL else Tournament.SIZES[1]):
			problems.append("%s: size %s should be %d" % [path, t.get("size"), Tournament.SIZES[0] if path == Tournament.CARDS_SMALL else Tournament.SIZES[1]])
	for id: String in [School.SESSION, School.HOMEWORK]:
		var school: Dictionary = _items("sessions").get(id, {})
		if school.is_empty() or not bool(school.get("career_only", false)) or float(school.get("xp", 1.0)) != 0.0:
			problems.append("data/sessions/%s.json: a career-only session with no XP (D314)" % id)
	_report(problems)


func test_tips_are_two_sentences_at_a_known_place_and_each_lesson_has_one() -> void:
	var problems: Array[String] = []
	var lessons: Dictionary = {}
	var orders: Dictionary = {}
	var tips: Dictionary = _items("tips")
	if tips.is_empty():
		problems.append("data/tips/ is empty: the tutorial's tip cards live there (D316)")
	for id: String in tips:
		var t: Dictionary = tips[id]
		var where := "tip '%s'" % id
		if not String(t.get("where", "")) in Tutorial.PLACES:
			problems.append("%s: where '%s' is not one of %s" % [where, t.get("where"), Tutorial.PLACES])
		var text: String = String(t.get("text", ""))
		var sentences: int = RegEx.create_from_string("[.!?](\\s|$)").search_all(text.strip_edges()).size()
		if sentences < 1 or sentences > 2:
			problems.append("%s: a tip is one or two sentences (docs/07 §2), this has %d" % [where, sentences])
		if t.has("lesson"):
			if not t.lesson is float or int(t.lesson) < 1 or int(t.lesson) > Tutorial.LESSON_FIGHTS:
				problems.append("%s: lesson is 1 to %d" % [where, Tutorial.LESSON_FIGHTS])
			elif String(t.get("where", "")) == "fight":
				lessons[int(t.lesson)] = int(lessons.get(int(t.lesson), 0)) + 1
		if orders.has(int(t.get("order", 0))):
			problems.append("%s: order %d is taken by '%s'" % [where, int(t.get("order", 0)), orders[int(t.get("order", 0))]])
		orders[int(t.get("order", 0))] = id
	for n in range(1, Tutorial.LESSON_FIGHTS + 1):
		if int(lessons.get(n, 0)) != 1:
			problems.append("lesson %d needs exactly one fight tip, has %d" % [n, int(lessons.get(n, 0))])
	_report(problems)


func test_each_country_says_how_often_each_skin_tone_and_hair_colour_turns_up() -> void:
	var problems: Array[String] = []
	for id: String in _by_folder.get("names", {}):
		var looks: Variant = _by_folder.names[id].get("looks")
		var where: String = "names '%s'" % id
		if not looks is Dictionary:
			problems.append("%s: no looks (skin and hair mixes, D364)" % where)
			continue
		var skin: Variant = looks.get("skin")
		if not skin is Array or (skin as Array).size() != FighterLook.SKIN_TONES.size():
			problems.append("%s: looks.skin needs a weight for each of the %d tones" % [where, FighterLook.SKIN_TONES.size()])
		else:
			var total: float = 0.0
			for w: Variant in skin:
				if not (w is float or w is int) or float(w) < 0.0:
					problems.append("%s: looks.skin weights must be numbers of 0 or more" % where)
				else:
					total += float(w)
			if total <= 0.0:
				problems.append("%s: looks.skin weights add up to nothing" % where)
		var hair: Variant = looks.get("hair")
		if not hair is Dictionary or (hair as Dictionary).is_empty():
			problems.append("%s: looks.hair needs at least one hair colour" % where)
		else:
			_expect_numbers(problems, where, "looks.hair", hair, FighterLook.HAIR_COLOURS.keys(), 0, 100)
	assert_eq(problems, [] as Array[String], "\n".join(problems))


func test_each_country_says_how_much_of_a_hotbed_it_is_and_its_styles() -> void:
	var problems: Array[String] = []
	var styles: Dictionary = _items("styles")
	for id: String in _items("names"):
		var c: Dictionary = _items("names")[id]
		var where := "data/names/%s.json" % id
		if c.has("hotbed") and (typeof(c.hotbed) != TYPE_FLOAT or float(c.hotbed) <= 0.0):
			problems.append("%s: hotbed is a number above 0 (how often the world's best come from here, D352)" % where)
		for style_id: Variant in c.get("styles", []):
			if not styles.has(String(style_id)):
				problems.append("%s: styles names '%s', which is not in data/styles" % [where, style_id])
	_report(problems)


func test_the_worth_table_knows_the_main_spots_and_only_real_moves() -> void:
	var problems: Array[String] = []
	var spots: Dictionary = _items("ai").get("move_worth", {}).get("spots", {})
	for spot: String in ["standing pocket", "standing mid", "standing long", "standing fence", "standing hurt", "standing finishing",
			"clinch", "clinch held", "clinch holding", "full_guard top", "full_guard bottom", "side_control top", "side_control bottom", "scramble neutral"]:
		if (spots.get(spot, {}) as Dictionary).size() < 2:
			problems.append("move_worth: says next to nothing about '%s' (rebuild with tools/move_worth.gd, D511)" % spot)
	for spot: String in spots:
		for id: String in spots[spot]:
			var row: Variant = spots[spot][id]
			if not _items("actions").has(id):
				problems.append("move_worth: '%s' knows '%s', which is not in data/actions" % [spot, id])
			if not row is Array or (row as Array).size() != 8 or not (row as Array).all(func(n: Variant) -> bool: return typeof(n) == TYPE_FLOAT):
				problems.append("move_worth: %s in '%s' is not eight numbers" % [id, spot])
			elif float(row[1]) < 0.0 or float(row[1]) > 1.0 or float(row[7]) < 1.0:
				problems.append("move_worth: %s in '%s' has odds outside 0–1 or no looks" % [id, spot])
	_report(problems)


func test_the_matchup_table_has_every_pair_of_styles_and_shares_that_add_up() -> void:
	var problems: Array[String] = []
	var t: Dictionary = _items("world").get("matchups", {})
	if t.is_empty():
		problems.append("data/world/matchups.json is missing: build it with tools/matchups.gd (D353)")
	var styles: Array = _items("styles").keys()
	styles.sort()
	for i in styles.size():
		for j in range(i + 1, styles.size()):
			if not t.get("edges", {}).has("%s:%s" % [styles[i], styles[j]]):
				problems.append("matchups: no edge for %s:%s (rebuild with tools/matchups.gd after adding a style)" % [styles[i], styles[j]])
	if float(t.get("per_point", 0.0)) <= 0.0:
		problems.append("matchups: per_point is above 0 (a better man wins more)")
	for part: String in ["wins", "losses"]:
		for style: String in styles:
			var shares: Dictionary = t.get(part, {}).get(style, {})
			var sum: float = float(shares.get("ko", 0)) + float(shares.get("submission", 0)) + float(shares.get("decision", 0))
			if absf(sum - 1.0) > 0.01:
				problems.append("matchups: %s's %s shares add up to %.3f, not 1" % [style, part, sum])
	for method: String in ["ko", "submission"]:
		var rounds: Array = t.get("rounds", {}).get(method, [])
		var sum: float = 0.0
		for x: Variant in rounds:
			sum += float(x)
		if rounds.size() != 3 or absf(sum - 1.0) > 0.01:
			problems.append("matchups: %s rounds are three shares adding up to 1" % method)
	_report(problems)


func test_the_promotion_data_makes_both_organisations_and_regional_promotions() -> void:
	var problems: Array[String] = []
	var d: Dictionary = _items("world").get("promotions", {})
	if d.is_empty():
		problems.append("data/world/promotions.json is missing (D354)")
	var reg: Dictionary = d.get("regional", {})
	for key: String in ["count", "every_weeks", "capacity", "show", "win"]:
		var pair: Array = reg.get(key, [])
		if pair.size() != 2 or float(pair[0]) > float(pair[1]) or float(pair[0]) <= 0.0:
			problems.append("promotions: regional %s should be [lowest, highest] above 0" % key)
	for pattern: Variant in reg.get("names", []):
		if not "{city}" in String(pattern) and not "{region}" in String(pattern):
			problems.append("promotions: regional name '%s' needs {city} or {region}" % pattern)
	var ranks: Array = (d.get("organisations", []) as Array).map(func(o: Dictionary) -> int: return int(o.get("rank", -1)))
	if ranks != [0, 1]:
		problems.append("promotions: organisations should be rank 0 (the world one) then rank 1, got %s" % [ranks])
	for o: Dictionary in d.get("organisations", []):
		for key: String in ["every_weeks", "show", "win"]:
			if float(o.get(key, 0)) <= 0.0:
				problems.append("promotions: organisation %d needs %s above 0" % [int(o.get("rank", -1)), key])
	_report(problems)


func test_the_six_divisions_run_light_to_heavy_with_matching_pounds() -> void:
	var problems: Array[String] = []
	var divisions: Dictionary = _items("divisions")
	if divisions.size() != 6:
		problems.append("data/divisions/ has %d divisions: the game has 6 men's divisions (D56, D351)" % divisions.size())
	var by_order: Array = divisions.values()
	by_order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	var last: float = 0.0
	for i in by_order.size():
		var d: Dictionary = by_order[i]
		var where := "division '%s'" % String(d.get("id", ""))
		if int(d.get("order", 0)) != i + 1:
			problems.append("%s: orders run 1 to %d with none missing (got %d)" % [where, by_order.size(), int(d.get("order", 0))])
		if float(d.get("limit_kg", 0)) <= last:
			problems.append("%s: each limit is heavier than the one before" % where)
		last = float(d.get("limit_kg", 0))
		if absf(float(d.get("limit_kg", 0)) * Weight.LB_PER_KG - float(d.get("limit_lb", 0))) > 1.0:
			problems.append("%s: %s kg is not %s lb" % [where, d.get("limit_kg"), d.get("limit_lb")])
		if float(d.get("size", 0)) < 0.5 or float(d.get("size", 0)) > 1.5:
			problems.append("%s: size %s is not between 0.5 and 1.5 (how big it is next to the others, D359)" % [where, d.get("size")])
	_report(problems)


## The D181 keys of a strike defence: block_share, counter, exposed, not_with and strike_bonus.
func _check_strike_defence(problems: Array[String], id: String, defense: Dictionary) -> void:
	var against: Array = defense.get("against_strikes", [])
	if defense.has("block_share") and (not defense.block_share is float or defense.block_share <= 0.0 or defense.block_share >= 1.0 or against.is_empty()):
		problems.append("action '%s': block_share is a strike defence's share of a blocked strike that still gets through, between 0 and 1 (D181)" % id)
	for key: String in ["counter", "exposed"]:
		if not defense.has(key):
			continue
		var c: Variant = defense[key]
		if not c is Dictionary or against.is_empty() or not c.get("ms") is float or c.ms <= 0.0 or fmod(c.ms, FightClock.TICK_MS) != 0 \
				or not c.get("bonus") is float or not c.get("name") is String or String(c.name) == "":
			problems.append("action '%s': %s is a strike defence's {ms (a multiple of %d), bonus, name} (D181)" % [id, key, FightClock.TICK_MS])
			continue
		for strike_id: Variant in c.get("strikes", []):
			if _items("actions").get(strike_id, {}).get("category", "") != "strike":
				problems.append("action '%s': %s.strikes names strikes, not '%s' (D181)" % [id, key, strike_id])
	var flags: Dictionary = _items("enums").get("flags", {}).get("values", {})
	for flag: Variant in defense.get("not_with", []):
		if not flags.has(flag):
			problems.append("action '%s': not_with names flags, not '%s' (D181)" % [id, flag])
	for strike_id: Variant in defense.get("strike_bonus", {}):
		if not against.has(strike_id) or not defense.strike_bonus[strike_id] is float:
			problems.append("action '%s': strike_bonus is a bonus to the defence against one of its against_strikes, not '%s' (D181)" % [id, strike_id])
