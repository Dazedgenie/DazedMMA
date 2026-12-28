class_name WinRead
extends RefCounted
## Your assistant's rough read of who's winning (docs/06 §6.20, D551, Kyle's pick): the win chance bar in the middle of
## the fight screen's top bar. Not the sim's own odds (there are none: a fight is decided tick by tick), just a quick
## guess from what anyone at the cage can see: the judges' cards so far, the damage, the gas, a man rocked or down, and
## how much fight is left. It starts every fight at 50% so it never gives away what scouting hasn't found (D401).
## Read-only: nothing in the fight looks at it.

## Per point of lead on the average judge's card (whole rounds, and the round so far as far as it's gone).
const SCORE_WEIGHT: float = 0.5
## A lead on the cards counts up to this much more by the last bell (less fight left to turn it round).
const LATE_WEIGHT: float = 1.0
## Per whole area of difference in what's gone (0 fresh to 1 gone): the head is the finish, the body and legs wear.
const HEAD_WEIGHT: float = 2.5
const BODY_WEIGHT: float = 1.0
const LEGS_WEIGHT: float = 0.8
## Per whole tank of difference in what's left of the gas.
const GAS_WEIGHT: float = 1.2
## A man rocked, or down, right now.
const ROCKED_WEIGHT: float = 0.8
const DOWN_WEIGHT: float = 1.0
## The read never says certain either way while the fight's on.
const FLOOR: float = 0.03


## Fighter `i`'s chance of winning, FLOOR to 1 − FLOOR; the other man's is 1 minus it.
static func chance(sim: FightSim, i: int) -> float:
	var x: float = score_lead(sim, i) * SCORE_WEIGHT * (1.0 + LATE_WEIGHT * elapsed(sim))
	var me: FighterState = sim.fighters[i]
	var him: FighterState = sim.fighters[1 - i]
	x += HEAD_WEIGHT * (him.hurt("head") - me.hurt("head"))
	x += BODY_WEIGHT * (him.hurt("body") - me.hurt("body"))
	x += LEGS_WEIGHT * (him.hurt("legs") - me.hurt("legs"))
	x += GAS_WEIGHT * (clampf(me.stamina_fraction(), 0.0, 1.0) - clampf(him.stamina_fraction(), 0.0, 1.0))
	x += ROCKED_WEIGHT * (float(him.is_rocked()) - float(me.is_rocked()))
	x += DOWN_WEIGHT * (float(him.is_down()) - float(me.is_down()))
	return clampf(1.0 / (1.0 + exp(-x)), FLOOR, 1.0 - FLOOR)


## How far fighter `i` is ahead on the average judge's card, in points: the rounds done plus the round so far, the
## round so far counted by how much of it has gone. Under whole-fight judging (PRIDE, D141) a lean either way is a
## point, counted by how much of the fight has gone.
static func score_lead(sim: FightSim, i: int) -> float:
	if sim.ruleset.judging == Ruleset.WHOLE_FIGHT:
		var lean: Dictionary = Judging.whole_fight_pick(sim.fight_scores())
		var w: int = int(lean.winner)
		return 0.0 if w < 0 else (1.0 if w == i else -1.0) * elapsed(sim)
	var lead: float = 0.0
	for totals: Array in sim.judge_totals:
		lead += float(int(totals[i]) - int(totals[1 - i]))
	if not sim.judge_totals.is_empty():
		lead /= sim.judge_totals.size()
	var points: Array[float] = sim.round_points()
	if points[0] + points[1] >= 1.0:
		var card: Array[int] = Judging.round_card(points, [0, 0], [], sim.round_impact())
		var gone: float = float(sim.clock.tick_in_round) / float(sim.clock.ticks_per_round())
		lead += float(card[i] - card[1 - i]) * gone
	return lead


## How much of the fight's time has gone, 0 to 1.
static func elapsed(sim: FightSim) -> float:
	var c: FightClock = sim.clock
	var total: int = c.round_start_tick(c.rounds + 1)
	if total <= 0:
		return 0.0
	return clampf(float(c.round_start_tick(c.current_round) + c.tick_in_round) / float(total), 0.0, 1.0)
