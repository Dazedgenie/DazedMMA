class_name FightSummary
extends RefCounted
## One fight boiled down to one row of numbers for the balance harness (#18,
## docs/12 §3 item 5, D95): who won and how, when it ended, knockdowns, strikes,
## damage, stamina (at the bell and the lowest it got), 10-10 cards, how often
## an exchange's odds hit the 5–95% clamp, how the fighters moved (time on the
## fence, who held the centre, how much of it was a chase, how long each one circled
## and cut off the cage, D119), and the grappling
## (takedowns tried and landed, time in the clinch, on the ground and on top, #15; time
## holding the other man on the fence in the clinch, drives to the fence and spin-offs, D220;
## submissions tried and locked in, D126, and the leg locks among them and fights they ended, D132; time in each ground position, passes and escapes, D130;
## feints thrown and bitten on, and shots taken blind and how many still worked, D131;
## combinations thrown, the strikes after the first in them and how many landed, D133;
## ground strikes landed, the hammerfists, body punches and posture-up bombs among them and how many
## hit the gloves of a man covering up, his cover-ups and turns away from mount, D270),
## each corner's coaching bot and how many calls it made (Corner, D12, D68) and what each call
## did (CallOutcomes, D257), and each
## fighter's drilled rules and how often they fired (DrilledRules, #17), and which
## layer chose each fighter's moves: their own AI, a call, a drilled rule or a
## command (D250, docs/01 §2.4).
## BalanceReport turns rows into the CSV and the summary.

## Every key a row has, in CSV column order.
const COLUMNS: Array[String] = [
	"seed", "ruleset", "red", "blue", "corner_red", "corner_blue", "rules_red", "rules_blue", "plan_red", "plan_blue", "winner", "winner_id", "result", "method", "end_round", "end_second", "fight_seconds",
	"knockdowns_red", "knockdowns_blue", "rocked_red", "rocked_blue",
	"thrown_red", "landed_red", "thrown_blue", "landed_blue",
	"head_damage_red", "body_damage_red", "leg_damage_red", "head_damage_blue", "body_damage_blue", "leg_damage_blue",
	"head_landed_red", "body_landed_red", "legs_landed_red", "head_landed_blue", "body_landed_blue", "legs_landed_blue",
	"stamina_end_red", "stamina_low_red", "stamina_end_blue", "stamina_low_blue",
	"round_cards", "even_cards", "exchanges", "clamped", "events",
	"fence_red", "pinned_red", "centre_red", "fence_blue", "pinned_blue", "centre_blue", "chase",
	"circling_red", "cutting_red", "circling_blue", "cutting_blue", "cut_offs_red", "cut_offs_blue",
	"cage_escapes_red", "cage_escapes_blue", "shut_in_red", "shut_in_blue", "cut_hurt_red", "cut_hurt_blue",
	"doors_sold_red", "doors_sold_blue", "turned_back_red", "turned_back_blue",
	"resets_red", "resets_made_red", "resets_cut_red", "resets_blue", "resets_made_blue", "resets_cut_blue",
	"seen_red", "came_red", "seen_blue", "came_blue",
	"shots_red", "takedowns_red", "shots_blue", "takedowns_blue", "clinch", "ground", "top_red", "top_blue",
	"subs_red", "locked_red", "subs_blue", "locked_blue",
	"leg_locks_red", "leg_locked_red", "leg_locks_blue", "leg_locked_blue", "leg_lock_finish",
	"throws_red", "throws_landed_red", "throws_blue", "throws_landed_blue",
	"collar_ties_red", "collar_ties_won_red", "clinch_knees_red", "tied_knees_red",
	"collar_ties_blue", "collar_ties_won_blue", "clinch_knees_blue", "tied_knees_blue",
	"fence_hold_red", "fence_drives_red", "fence_drives_won_red", "spin_offs_red", "spin_offs_won_red",
	"fence_hold_blue", "fence_drives_blue", "fence_drives_won_blue", "spin_offs_blue", "spin_offs_won_blue",
	"posts_red", "posts_won_red", "post_s_red", "post_body_red", "posts_swatted_red", "posts_circled_red", "posts_tied_red", "swats_red", "swats_won_red",
	"posts_blue", "posts_won_blue", "post_s_blue", "post_body_blue", "posts_swatted_blue", "posts_circled_blue", "posts_tied_blue", "swats_blue", "swats_won_blue",
	"underhook_red", "body_lock_red", "pummels_red", "pummels_won_red", "strips_red", "strips_won_red", "turns_red", "turns_won_red",
	"underhook_blue", "body_lock_blue", "pummels_blue", "pummels_won_blue", "strips_blue", "strips_won_blue", "turns_blue", "turns_won_blue",
	"held_top_red", "tied_top_red", "half_uh_red", "ground_ties_red", "ground_ties_won_red", "wrists_red", "wrists_won_red",
	"postures_red", "postures_won_red", "half_uhs_red", "half_uhs_won_red",
	"held_top_blue", "tied_top_blue", "half_uh_blue", "ground_ties_blue", "ground_ties_won_blue", "wrists_blue", "wrists_won_blue",
	"postures_blue", "postures_won_blue", "half_uhs_blue", "half_uhs_won_blue",
	"frames_red", "frames_won_red", "crucifixes_red", "crucifixes_won_red", "two_on_ones_red", "two_on_ones_won_red",
	"frames_blue", "frames_won_blue", "crucifixes_blue", "crucifixes_won_blue", "two_on_ones_blue", "two_on_ones_won_blue",
	"full_guard", "half_guard", "side_control", "mount", "back_control", "crucifix", "advances_red", "escapes_red", "advances_blue", "escapes_blue",
	"feints_red", "feints_bit_red", "blind_red", "blind_landed_red", "feints_blue", "feints_bit_blue", "blind_blue", "blind_landed_blue",
	"off_feint_red", "off_feint_landed_red", "off_feint_blue", "off_feint_landed_blue",
	"combos_red", "combo_strikes_red", "combo_landed_red", "combos_blue", "combo_strikes_blue", "combo_landed_blue",
	"checks_red", "checked_red", "slips_red", "slipped_red", "covered_hits_red",
	"rolls_red", "rolled_red", "leans_red", "leaned_red", "blocks_red", "blocked_red", "elbows_red", "elbowed_red",
	"checks_blue", "checked_blue", "slips_blue", "slipped_blue", "covered_hits_blue",
	"rolls_blue", "rolled_blue", "leans_blue", "leaned_blue", "blocks_blue", "blocked_blue", "elbows_blue", "elbowed_blue",
	"gnp_landed_red", "gnp_hammer_red", "gnp_body_red", "gnp_bomb_red", "gnp_covered_red", "ground_covers_red", "turned_away_red",
	"bottom_landed_red", "bottom_elbows_red", "backed_off_red", "backed_off_used_red",
	"gnp_landed_blue", "gnp_hammer_blue", "gnp_body_blue", "gnp_bomb_blue", "gnp_covered_blue", "ground_covers_blue", "turned_away_blue",
	"bottom_landed_blue", "bottom_elbows_blue", "backed_off_blue", "backed_off_used_blue",
	"stand_ups_tried_red", "stand_ups_red", "up_kicks_red", "stand_leg_grabs_red",
	"stand_ups_tried_blue", "stand_ups_blue", "up_kicks_blue", "stand_leg_grabs_blue",
	"calls_red", "calls_blue", "fired_red", "fired_blue", "call_outcomes_red", "call_outcomes_blue",
	"chosen_ai_red", "chosen_call_red", "chosen_rule_red", "chosen_command_red",
	"chosen_ai_blue", "chosen_call_blue", "chosen_rule_blue", "chosen_command_blue",
	"ai_defence_red", "ai_counter_red", "ai_combination_red", "ai_set_up_red", "ai_lead_red", "ai_cage_red", "ai_tied_red", "ai_downed_red",
	"ai_defence_blue", "ai_counter_blue", "ai_combination_blue", "ai_set_up_blue", "ai_lead_blue", "ai_cage_blue", "ai_tied_blue", "ai_downed_blue",
]
const SIDES: Array[String] = ["red", "blue"]
## Each strike defence's columns (D180, D181): [met a strike, worked].
const DEFENCE_COLUMNS := {
	"check_kick": ["checks_", "checked_"], "slip": ["slips_", "slipped_"], "shoulder_roll": ["rolls_", "rolled_"],
	"lean_back": ["leans_", "leaned_"], "high_guard": ["blocks_", "blocked_"], "body_block": ["elbows_", "elbowed_"],
}
## The ground positions whose share of the fight each row reports (D130).
const GROUND_POSITIONS: Array[String] = ["full_guard", "half_guard", "side_control", "mount", "back_control", "crucifix"]
## Ground strikes counted by kind (D270): the action, and its column.
const GNP_KINDS := { "hammerfist": "gnp_hammer", "ground_body_punch": "gnp_body", "posture_bomb": "gnp_bomb" }
const GNP_COUNTS: Array[String] = ["gnp_landed", "gnp_hammer", "gnp_body", "gnp_bomb", "gnp_covered"]
## The decision layers a move can be chosen by, as the chosen_* columns name them (DecisionLayer, D250).
const CHOOSERS: Array[String] = [DecisionLayer.AI, DecisionLayer.CALL, DecisionLayer.RULE, DecisionLayer.COMMAND]

const METHOD_KO := "ko"
const METHOD_TKO := "tko"
const METHOD_SUB := "submission"
const METHOD_DECISION := "decision"
const METHOD_DRAW := "draw"
## Movement is counted on standing ticks with both fighters up. A chase tick: one
## fighter steps back at least this far (metres in a tick) while the other steps in.
const CHASE_STEP: float = 0.01


## Runs one fight between two data/fighters ids and summarises it. `rules` is
## whatever FightSim takes (a Ruleset, a round count for short tests, or null for pro).
## `corners` is each corner's coaching bot, a Corner style ([] or "none" = no calls).
## `drilled` is each fighter's drilled rules, slot 1 first, as "rule_id@percent" ([] = none).
static func run(fight_seed: int, roster: FighterLibrary, actions: ActionLibrary, red_id: String, blue_id: String, rules: Variant = null, round_seconds: int = 300, corners: Array[String] = [], drilled: Array = []) -> Dictionary:
	return play(setup(fight_seed, roster, actions, red_id, blue_id, rules, round_seconds, corners, drilled))


## The fight run() plays, set up but not started: the same arguments as run().
## The golden fights (GoldenFights, D122) use it to keep the finished fight.
static func setup(fight_seed: int, roster: FighterLibrary, actions: ActionLibrary, red_id: String, blue_id: String, rules: Variant = null, round_seconds: int = 300, corners: Array[String] = [], drilled: Array = [], plans: Array = []) -> FightSim:
	var sim := FightSim.new(fight_seed, roster.make_pair(red_id, blue_id), actions, rules, round_seconds)
	for i in plans.size():
		var parts: Dictionary = {}
		if String(plans[i]) == STYLE_PLAN:
			parts = StyleLibrary.gameplan_of(sim.fighters[i].profile)
		elif String(plans[i]) != "":
			parts = plan_parts(String(plans[i]))
		if not parts.is_empty():
			sim.submit(FightCommand.set_gameplan(0, i, parts))
	for i in drilled.size():
		var slot: int = 1
		for entry: String in drilled[i]:
			var parts: PackedStringArray = entry.split("@")
			sim.submit(FightCommand.set_rule(0, i, slot, parts[0], float(parts[1]) if parts.size() > 1 else 100.0))
			slot += 1
	for i in corners.size():
		if corners[i] != Corner.NONE:
			sim.corners[i] = Corner.new(corners[i], corner_seed(fight_seed, i))
	return sim


## `--gameplans=style`: each fighter gets the plan his style sheet's corner gives him (D324).
const STYLE_PLAN := "style"


## A fighter's gameplan as the harness writes it: its part ids joined by "+" ("pressure+legs"), "" for his own game (D320).
static func plan_text(sim: FightSim, i: int) -> String:
	var plan: Gameplan = sim.decisions[i].gameplan
	if plan == null:
		return ""
	var ids: Array[String] = []
	for part: String in Gameplan.PARTS:
		if String(plan.parts.get(part, "")) != "":
			ids.append(String(plan.parts[part]))
	return "+".join(ids)


## A plan written as the harness writes it ("pressure+legs") as its parts {approach, target, where}.
static func plan_parts(text: String) -> Dictionary:
	var out: Dictionary = {}
	for id in text.split("+", false):
		out[String(Gameplan.read(id).part)] = id
	return out


## Plays a set-up fight to the end, tracking stamina lows and movement tick by
## tick, and summarises it.
static func play(sim: FightSim) -> Dictionary:
	var lows: Array[float] = [1.0, 1.0]
	var moves := { "standing": 0, "chase": 0, "fence": [0, 0], "pinned": [0, 0], "centre": [0, 0],
		"ticks": 0, "clinch": 0, "ground": 0, "top": [0, 0], "fence_hold": [0, 0],
		"underhook": [0, 0], "body_lock": [0, 0], "held_top": [0, 0], "tied_top": [0, 0], "half_uh": [0, 0] }
	while not sim.is_over():
		var before: Array[Vector2] = [sim.fighters[0].pos, sim.fighters[1].pos]
		var round_before: int = sim.clock.current_round
		sim.tick()
		for i in 2:
			lows[i] = minf(lows[i], sim.fighters[i].stamina_fraction())
		if sim.clock.current_round == round_before:  # Not the tick they went back to their corners.
			count_movement(sim, before, moves)
	return of(sim, lows, moves)


## The seed of a coaching bot's own RNG: fixed by the fight's seed and its corner.
static func corner_seed(fight_seed: int, side: int) -> int:
	return hash([fight_seed, side, "corner"])


## Adds one tick to the movement counts: `before` is where the fighters stood before it.
## Tied-up ticks count toward the clinch, ground and top shares instead.
static func count_movement(sim: FightSim, before: Array[Vector2], moves: Dictionary) -> void:
	if sim.is_over():
		return
	moves.ticks = moves.get("ticks", 0) + 1
	if not sim.situation.is_standing():
		var key: String = "clinch" if sim.situation.phase == PositionLibrary.CLINCH else "ground"
		moves[key] = moves.get(key, 0) + 1
		if key == "clinch":
			for i in 2:
				if sim.held_on_fence(1 - i):
					moves.fence_hold[i] += 1  # Fighter i holds the other on the fence (D220).
				var hooks: int = sim.underhooks(i)
				for grip: String in ["underhook", "body_lock"]:
					if not moves.has(grip):
						moves[grip] = [0, 0]
				if hooks >= 1:
					moves.underhook[i] += 1  # At least one underhook (D261).
				if hooks == 2:
					moves.body_lock[i] += 1
		if GROUND_POSITIONS.has(sim.situation.position):
			moves[sim.situation.position] = moves.get(sim.situation.position, 0) + 1
		var grips: Dictionary = sim.ground_grips()
		for grip: String in ["held_top", "tied_top", "half_uh"]:
			if not moves.has(grip):
				moves[grip] = [0, 0]
		for i in 2:
			if sim.role(i) == PositionLibrary.TOP:
				moves.top[i] += 1
				if grips.collar or int(grips.wrists) > 0:
					moves.held_top[i] += 1  # Held from underneath (D263).
				if sim.hands_tied(i):
					moves.tied_top[i] += 1
			if int(grips.half_inside) == i:
				moves.half_uh[i] += 1
		return
	if sim.fighters[0].is_down() or sim.fighters[1].is_down():
		return
	moves.standing += 1
	var steps: Array[float] = []
	for i in 2:
		var proximity: String = sim.cage_proximity(i)
		if proximity != Octagon.CAGE_CENTRE:
			moves.fence[i] += 1
		if proximity == Octagon.CAGE_PINNED:
			moves.pinned[i] += 1
		var to_other: Vector2 = before[1 - i] - before[i]
		steps.append((sim.fighters[i].pos - before[i]).dot(to_other.normalized()) if to_other.length() > 0.0 else 0.0)
	var from_centre: Array[float] = [sim.fighters[0].pos.length(), sim.fighters[1].pos.length()]
	if from_centre[0] < from_centre[1]:
		moves.centre[0] += 1
	elif from_centre[1] < from_centre[0]:
		moves.centre[1] += 1
	if (steps[0] < -CHASE_STEP and steps[1] > CHASE_STEP) or (steps[1] < -CHASE_STEP and steps[0] > CHASE_STEP):
		moves.chase += 1


## The row for a finished fight. `lows` is each fighter's lowest stamina share
## during it (run() tracks it tick by tick; it defaults to the share at the bell).
## `moves` is run()'s movement counts (count_movement); without them the movement columns are 0.
static func of(sim: FightSim, lows: Array[float] = [], moves: Dictionary = {}) -> Dictionary:
	assert(sim.is_over(), "summarise a fight once it's over")
	var end: FightEvent = sim.events[-1]
	var winner: int = end.data.winner
	var row := {
		"seed": sim.fight_seed, "ruleset": sim.ruleset.id,
		"red": sim.fighters[0].id, "blue": sim.fighters[1].id,
		"corner_red": _style(sim.corners[0]), "corner_blue": _style(sim.corners[1]), "calls_red": 0, "calls_blue": 0,
		"rules_red": "", "rules_blue": "", "fired_red": 0, "fired_blue": 0,
		"plan_red": plan_text(sim, 0), "plan_blue": plan_text(sim, 1),
		"head_landed_red": 0, "body_landed_red": 0, "legs_landed_red": 0, "head_landed_blue": 0, "body_landed_blue": 0, "legs_landed_blue": 0,
		"checks_red": 0, "checked_red": 0, "slips_red": 0, "slipped_red": 0, "covered_hits_red": 0,
		"rolls_red": 0, "rolled_red": 0, "leans_red": 0, "leaned_red": 0, "blocks_red": 0, "blocked_red": 0, "elbows_red": 0, "elbowed_red": 0,
		"checks_blue": 0, "checked_blue": 0, "slips_blue": 0, "slipped_blue": 0, "covered_hits_blue": 0,
		"rolls_blue": 0, "rolled_blue": 0, "leans_blue": 0, "leaned_blue": 0, "blocks_blue": 0, "blocked_blue": 0, "elbows_blue": 0, "elbowed_blue": 0,
		"winner": "draw" if winner < 0 else SIDES[winner],
		"winner_id": "" if winner < 0 else sim.fighters[winner].id,
		"result": end.data.result, "method": method_of(end.data.result),
		"end_round": end.round_number, "end_second": sim.clock.tick_in_round / FightClock.TICKS_PER_SECOND,
		"fight_seconds": _seconds(sim.now),
		"round_cards": 0, "even_cards": 0, "exchanges": 0, "clamped": 0, "events": sim.events.size(),
		"leg_lock_finish": 1 if end.data.result == FightSim.RESULT_SUB and sim.actions.has(String(end.data.get("why", ""))) \
			and ActionLibrary.is_leg_lock(sim.actions.get_action(end.data.why)) else 0,
	}
	var standing: int = moves.get("standing", 0)
	row.chase = _share_of(moves.get("chase", 0), standing)
	var ticks: int = moves.get("ticks", 0)
	row.clinch = _share_of(moves.get("clinch", 0), ticks)
	row.ground = _share_of(moves.get("ground", 0), ticks)
	for id: String in GROUND_POSITIONS:
		row[id] = _share_of(moves.get(id, 0), ticks)
	for i in 2:
		var f: FighterState = sim.fighters[i]
		var side: String = SIDES[i]
		row["knockdowns_" + side] = f.knockdowns
		row["rocked_" + side] = 0
		row["thrown_" + side] = f.strikes_thrown
		row["landed_" + side] = f.strikes_landed
		row["head_damage_" + side] = f.damage.head
		row["body_damage_" + side] = f.damage.body
		row["leg_damage_" + side] = f.damage.legs
		row["stamina_end_" + side] = snappedf(f.stamina_fraction(), 0.001)
		row["stamina_low_" + side] = snappedf(minf(lows[i] if i < lows.size() else 1.0, f.stamina_fraction()), 0.001)
		row["shots_" + side] = f.takedowns_tried
		row["takedowns_" + side] = f.takedowns_landed
		row["subs_" + side] = f.subs_tried
		row["locked_" + side] = f.subs_locked
		row["leg_locks_" + side] = f.leg_locks_tried
		row["leg_locked_" + side] = f.leg_locks_locked
		row["throws_" + side] = f.throws_tried
		row["throws_landed_" + side] = f.throws_landed
		row["collar_ties_" + side] = f.collar_ties_tried
		row["collar_ties_won_" + side] = f.collar_ties_won
		row["clinch_knees_" + side] = f.clinch_knees_landed
		row["tied_knees_" + side] = f.tied_knees_landed
		row["fence_hold_" + side] = _share_of(moves.get("fence_hold", [0, 0])[i], ticks)
		row["fence_drives_" + side] = f.fence_drives_tried
		row["fence_drives_won_" + side] = f.fence_drives_won
		row["spin_offs_" + side] = f.spin_offs_tried
		row["spin_offs_won_" + side] = f.spin_offs_won
		row["posts_" + side] = f.posts_tried  # The head post (D490).
		row["posts_won_" + side] = f.posts_won
		row["post_s_" + side] = float(f.post_ticks) / FightClock.TICKS_PER_SECOND
		row["post_body_" + side] = f.post_body_landed
		row["posts_swatted_" + side] = int(f.post_ends.get(FightSim.POST_SWATTED, 0))
		row["posts_circled_" + side] = int(f.post_ends.get(FightSim.POST_CIRCLED, 0))
		row["posts_tied_" + side] = int(f.post_ends.get(FightSim.POST_TIED, 0))
		row["swats_" + side] = f.swats_tried
		row["swats_won_" + side] = f.swats_won
		var clinch_ticks: int = moves.get("clinch", 0)
		row["underhook_" + side] = _share_of(moves.get("underhook", [0, 0])[i], clinch_ticks)
		row["body_lock_" + side] = _share_of(moves.get("body_lock", [0, 0])[i], clinch_ticks)
		row["pummels_" + side] = f.pummels_tried
		row["pummels_won_" + side] = f.pummels_won
		row["strips_" + side] = f.strips_tried
		row["strips_won_" + side] = f.strips_won
		row["turns_" + side] = f.turns_tried
		row["turns_won_" + side] = f.turns_won
		var top_ticks: int = moves.get("top", [0, 0])[i]
		row["held_top_" + side] = _share_of(moves.get("held_top", [0, 0])[i], top_ticks)
		row["tied_top_" + side] = _share_of(moves.get("tied_top", [0, 0])[i], top_ticks)
		row["half_uh_" + side] = _share_of(moves.get("half_uh", [0, 0])[i], moves.get("half_guard", 0))
		row["ground_ties_" + side] = f.ground_ties_tried
		row["ground_ties_won_" + side] = f.ground_ties_won
		row["wrists_" + side] = f.wrists_tried
		row["wrists_won_" + side] = f.wrists_won
		row["postures_" + side] = f.postures_tried
		row["postures_won_" + side] = f.postures_won
		row["half_uhs_" + side] = f.half_underhooks_tried
		row["half_uhs_won_" + side] = f.half_underhooks_won
		row["frames_" + side] = f.frames_tried
		row["frames_won_" + side] = f.frames_won
		row["crucifixes_" + side] = f.crucifixes_tried
		row["crucifixes_won_" + side] = f.crucifixes_won
		row["two_on_ones_" + side] = f.two_on_ones_tried
		row["two_on_ones_won_" + side] = f.two_on_ones_won
		row["advances_" + side] = f.advances
		row["escapes_" + side] = f.escapes
		row["feints_" + side] = f.feints_tried
		row["feints_bit_" + side] = f.feints_bit
		row["off_feint_" + side] = f.off_feint_thrown
		row["off_feint_landed_" + side] = f.off_feint_landed
		row["blind_" + side] = f.blind_shots
		row["blind_landed_" + side] = f.blind_landed
		row["combos_" + side] = f.combos_thrown
		row["combo_strikes_" + side] = f.combo_strikes
		row["combo_landed_" + side] = f.combo_landed
		row["ground_covers_" + side] = f.ground_covers
		row["turned_away_" + side] = f.turned_away
		row["bottom_landed_" + side] = f.bottom_strikes_landed
		row["bottom_elbows_" + side] = 0
		row["backed_off_" + side] = f.backed_off
		row["backed_off_used_" + side] = f.backed_off_used
		row["stand_ups_tried_" + side] = f.stand_ups_tried
		row["stand_ups_" + side] = f.stand_ups
		row["up_kicks_" + side] = f.up_kicks_landed
		row["stand_leg_grabs_" + side] = f.stand_leg_grabs
		for key: String in GNP_COUNTS:
			row["%s_%s" % [key, side]] = 0
		for layer: String in CHOOSERS:
			row["chosen_%s_%s" % [layer, side]] = 0
		for part: String in FighterAI.PARTS:
			row["ai_%s_%s" % [part, side]] = f.ai_parts.get(part, 0)  # Which part of his own AI chose them (D254).
		# What each call did, heard/taken/judged/won (D257): only when a corner called.
		row["call_outcomes_" + side] = CallOutcomes.as_text(CallOutcomes.of(sim.events, i, sim.actions)) if sim.corners[i] != null else ""
		row["top_" + side] = _share_of(moves.get("top", [0, 0])[i], ticks)
		row["circling_" + side] = _seconds(sim.circling_ticks[i])
		row["cutting_" + side] = _seconds(sim.cutting_ticks[i])
		row["cut_offs_" + side] = sim.cut_offs[i]
		row["cage_escapes_" + side] = sim.cage_escapes[i]
		row["shut_in_" + side] = _seconds(sim.shut_in_ticks[i])
		row["cut_hurt_" + side] = sim.cut_damage_taken[i]
		row["doors_sold_" + side] = sim.doors_sold[i]
		row["turned_back_" + side] = sim.turned_back[i]
		row["resets_" + side] = sim.resets[i]
		row["resets_made_" + side] = sim.resets_made[i]
		row["resets_cut_" + side] = sim.resets_cut[i]
		row["seen_" + side] = sim.seen_coming[i]
		row["came_" + side] = sim.came_at[i]
		for key: String in ["fence", "pinned", "centre"]:
			row[key + "_" + side] = _share_of(moves.get(key, [0, 0])[i], standing)
	for e in sim.events:
		match e.type:
			FightEvent.ROCKED:
				row["rocked_" + SIDES[e.actor]] += 1
			FightEvent.ACTION_PHASE:
				# A move starting says which layer chose it (D250); a combination's follow-ups are the AI's.
				if e.data.has("by"):
					var chooser: String = "chosen_%s_%s" % [e.data.by, SIDES[e.actor]]
					if row.has(chooser):
						row[chooser] += 1
			FightEvent.CALL_HEARD:
				row["calls_" + SIDES[e.actor]] += 1
			FightEvent.RULE_ANSWERED:
				var side: String = SIDES[e.actor]
				if e.data.outcome == DrilledRules.SET:
					row["rules_" + side] += ("+" if row["rules_" + side] != "" else "") + "%s@%d" % [e.data.rule_id, e.data.drilled]
				elif e.data.outcome == DrilledRules.FIRED:
					row["fired_" + side] += 1
			FightEvent.ROUND_ENDED:
				for card: Array in e.data.get("cards", []):
					row.round_cards += 1
					if card[0] == card[1]:
						row.even_cards += 1
			FightEvent.STRIKE_DEFENDED:
				# Checks, slips, rolls, lean backs and blocks that met a strike, and how many worked (D180, D181).
				var kind: Array = DEFENCE_COLUMNS.get(e.data.action_id, DEFENCE_COLUMNS.check_kick if sim.actions.get_action(e.data.against).strike.target == "legs" else DEFENCE_COLUMNS.slip)
				row[kind[0] + SIDES[e.actor]] += 1
				if e.data.worked:
					row[kind[1] + SIDES[e.actor]] += 1
				row.exchanges += 1
				if e.data.odds.get("clamped", false):
					row.clamped += 1
			FightEvent.STRIKE_LANDED, FightEvent.STRIKE_MISSED:
				if e.type == FightEvent.STRIKE_LANDED and not e.data.get("covered", false):
					row["%s_landed_%s" % [e.data.target, SIDES[e.actor]]] += 1  # Clean, by where (D572).
				var ground: bool = sim.actions.has(e.data.action_id) and Ruleset.is_ground_strike(sim.actions.get_action(e.data.action_id))
				if e.type == FightEvent.STRIKE_LANDED and ground and sim.actions.get_action(e.data.action_id).roles.has(PositionLibrary.BOTTOM):
					if e.data.action_id == FightSim.BOTTOM_ELBOW:
						row["bottom_elbows_" + SIDES[e.actor]] += 1  # From his back, not ground and pound (D271).
				elif e.type == FightEvent.STRIKE_LANDED and ground:
					_count_gnp(row, e)
				elif e.type == FightEvent.STRIKE_LANDED and e.data.get("covered", false):
					row["covered_hits_" + SIDES[1 - e.actor]] += 1
				if e.data.has("odds"):
					row.exchanges += 1
					if e.data.odds.get("clamped", false):
						row.clamped += 1
	return row


## A landed ground strike (D270): counted, by kind for the new ones, and on the gloves (the
## man underneath covering up, counted to him).
static func _count_gnp(row: Dictionary, e: FightEvent) -> void:
	var side: String = SIDES[e.actor]
	row["gnp_landed_" + side] += 1
	var kind: String = GNP_KINDS.get(e.data.action_id, "")
	if kind != "":
		row["%s_%s" % [kind, side]] += 1
	if e.data.get("covered", false):
		row["gnp_covered_" + SIDES[1 - e.actor]] += 1


## "ko", "tko", "submission", "decision" or "draw" from a fight_ended result.
static func method_of(result: String) -> String:
	match result:
		FightSim.RESULT_KO:
			return METHOD_KO
		FightSim.RESULT_TKO:
			return METHOD_TKO
		FightSim.RESULT_SUB:
			return METHOD_SUB
		Judging.DRAW:
			return METHOD_DRAW
	return METHOD_DECISION


static func _style(corner: Corner) -> String:
	return corner.label if corner != null else Corner.NONE


## Ticks as fight seconds, to a tenth.
static func _seconds(ticks: int) -> float:
	return snappedf(float(ticks) / FightClock.TICKS_PER_SECOND, 0.1)


## Ticks as a share of standing (or all) ticks, rounded for the CSV.
static func _share_of(ticks: int, standing: int) -> float:
	return snappedf(float(ticks) / standing, 0.001) if standing > 0 else 0.0
