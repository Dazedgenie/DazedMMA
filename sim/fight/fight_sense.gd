class_name FightSense
extends RefCounted
## What a fighter makes of the fight he's in (D511, docs/01 §48): which of his moves are worth trying against
## this man, what has worked so far, what he's been doing too often, and what the scorecards and the clock ask
## for. FighterAI asks it while choosing; it never picks a move itself. Everything scales with Fight IQ: a smart
## fighter stops shooting on a man he can't take down, a dim one keeps at it.
##
## Each part can be switched off for one fighter (`without`), which is how tools/ai_duel.gd measures what it's worth.

## Learns from his own takedowns, clinch work and ground moves, as he always has from his strikes.
const MEMORY := "memory"
## Fights to the scorecards and the clock: protects a lead, chases a finish, steals a close round, saves his tank.
const ARC := "arc"
## Rocked, he only shells up when a shot is coming, and gets out of there the rest of the time.
const SURVIVE := "survive"
## Knows what each move is worth in the spot he's in, from the fighters' own fights (tools/move_worth.gd).
const WORTH := "worth"
## Spends his gas tank like it has to last: the emptier it is, the more a move has to be worth its stamina.
const TANK := "tank"
## Spots what the other man keeps doing and sees it coming, and mixes up his own.
const PATTERNS := "patterns"
## The parts, in the order docs/01 §48 describes them.
const PARTS: Array[String] = [WORTH, MEMORY, TANK, PATTERNS, ARC, SURVIVE]

## What he believes before trying a move counts as this many tries of it (MEMORY).
const PRIOR_TRIES: float = 4.0

# --- The scorecards and the clock (ARC) ---
## What he's fighting for right now. EVEN is the fight as his style has it.
const EVEN := ""
## Behind with the last round running and only a finish will do.
const CHASE := "chase"
## Needs this round, and it isn't his yet.
const PRESS := "press"
## Ahead: nothing silly.
const BANK := "bank"
## The tank's nearly dry with time to go: he picks his shots (TANK does the picking).
const SAVE := "save"
## He's started timing a move the other man keeps throwing (PATTERNS), for the feed.
const READ_HIM := "read him"
## What each does to his leanings (points on the −100…+100 scales), before Fight IQ (ARC_IQ_MIN to 1.5 times).
const SHIFTS := {
	EVEN: {},
	CHASE: { StyleLeanings.PACE: 40.0, StyleLeanings.RISK: 50.0 },
	PRESS: { StyleLeanings.PACE: 30.0, StyleLeanings.RISK: 15.0 },
	BANK: { StyleLeanings.PACE: -25.0, StyleLeanings.RISK: -40.0 },
	SAVE: { StyleLeanings.PACE: -20.0 },
}
const ARC_IQ_MIN: float = 0.4
## Chasing, each percent likelier a move is to finish it is worth this many of the judges' points more; protecting a
## lead, each percent likelier he is to be finished himself costs him this many.
const CHASE_FINISH: float = 2.0
const BANK_FINISHED: float = 2.0
## A round within this many of the judges' points is one he calls close.
const CLOSE_ROUND: float = 8.0
## Ahead by this many he calls it his.
const CLEAR_ROUND: float = 15.0
## The part of a round where a close one is worth stealing and a clear one worth seeing out (ticks left).
const LATE_TICKS: int = 900
## Below this share of a full tank he saves himself, until it's back to SAVED (with SAVE_TICKS or more left).
const SPENT: float = 0.25
const SAVED: float = 0.45
const SAVE_TICKS: int = 600
## How far out his reckoning of a round can be, in the judges' points: ±this at no Fight IQ, none at 100.
const MISREAD: float = 15.0

# --- What a move is worth (WORTH) ---
const WORTH_PATH := "res://data/ai/move_worth.json"
## Doing nothing, in the table.
const WAIT := "wait"
## Weight × e ^ (the judges' points it's worth over waiting × this × Fight IQ / 50).
const WORTH_PULL: float = 0.2
const WORTH_LEAST: float = -10.0
const WORTH_MOST: float = 12.0
## Worth less than waiting, he goes on a chance of e ^ (that × this × Fight IQ / 50), at least WAIT_LEAST.
const WAIT_PULL: float = 0.4
const WAIT_LEAST: float = 0.05

## The same for strikes, gentler: what he likes to throw is his style.
const STRIKE_PULL: float = 0.1
## The same for which defence he uses against a strike he's read.
const GUARD_PULL: float = 0.1

# --- The gas tank (TANK) ---
## What one point of stamina costs him, in the judges' points, with the tank at PRICE_FULL or below; nothing at
## PRICE_FROM or above. A tired man is worth 6 or 7 points less every ten seconds than a fresh one.
const STAMINA_PRICE: float = 0.4
const PRICE_FROM: float = 0.65
const PRICE_FULL: float = 0.25
## In the last minute of a round he needs less of it (the corner gives some back), and none at the end of the fight.
const PRICE_TICKS: float = 600.0
const PRICE_BETWEEN: float = 0.4
## How much of this a dim fighter manages and how much a clever one (× Fight IQ / 50).
const TANK_IQ_MIN: float = 0.3
const TANK_IQ_MAX: float = 1.5

# --- Patterns (PATTERNS) ---
## A move he has seen this many times lately (they fade by half every PATTERN_HALF_LIFE ticks) is a pattern: each one
## past that adds PATTERN_READ × Fight IQ / 50 to his chance of reading the next, up to PATTERN_READ_MAX.
const PATTERN_FROM: float = 2.0
const PATTERN_HALF_LIFE: float = 300.0
const PATTERN_READ: float = 0.06
const PATTERN_READ_MAX: float = 0.25
## The feed says he's timing it from this much.
const PATTERN_TOLD: float = 0.15
## And for his own: weight × this for each one past PATTERN_FROM, to the power of Fight IQ / 50.
const PATTERN_MIX: float = 0.85

## spot → move → [worth at average odds, average odds, worth of a whole point of odds, how much likelier (%) he is to
## finish it soon after, how much likelier to be finished, looks], shared by every fighter.
static var _worth: Dictionary = {}

## The numbers above as this fighter has them, so tools/ai_duel.gd can try others in one corner (--with, --other).
var worth_pull: float = WORTH_PULL
var strike_pull: float = STRIKE_PULL
var guard_pull: float = GUARD_PULL
var cover_share: float = 1.0
var wait_pull: float = WAIT_PULL
var stamina_price: float = STAMINA_PRICE
var spots: Dictionary = {}

var without: Dictionary = {}

## What of the other man's he has read and not dealt with yet: "" (nothing), "strike" or "shot" (FighterAI.choose).
var reading: String = ""

## How often each man has thrown each move lately, fading (PATTERNS).
var _his_moves: Dictionary = {}
var _my_moves: Dictionary = {}
var _faded_at: int = 0

## What a point of stamina costs him right now, in the judges' points (TANK).
var price: float = 0.0

## Where he is (spot()), looked up once a tick.
var _here: Dictionary = {}
var _here_at: int = -1

## What he's fighting for (EVEN, CHASE, PRESS, BANK or SAVE), looked at once a second.
var plan: String = EVEN
## The rounds he thinks he's up (− = down).
var rounds_up: int = 0
## How he thinks this round is going, in the judges' points (− = losing it).
var margin: float = 0.0
## What the feed should hear about: {why, action_id?}, emptied by FighterAI as it passes them on. Once a round each.
var news: Array[Dictionary] = []
var _told: Dictionary = {}
var _round: int = 0
var _misread: float = 0.0

## His Fight IQ / 50 (0–2), looked up again with his leanings, once a second (FighterAI._lean).
var iq: float = 1.0

## move id → [tries, how many worked], everything but strikes (FighterAI keeps those in _working).
var _tries: Dictionary = {}


func has(part: String) -> bool:
	return without.is_empty() or not without.has(part)


## How likely he thinks a move is: what he can tell by looking (`plain`), moved by how it has gone so far (MEMORY).
func belief(id: String, plain: float) -> float:
	if not _tries.has(id) or not has(MEMORY):
		return plain
	var tried: Array = _tries[id]
	return (plain * PRIOR_TRIES + tried[1]) / (PRIOR_TRIES + tried[0])


## One of his takedowns, clinch moves or ground moves came off or was stopped.
func tried(id: String, worked: bool) -> void:
	var so_far: Array = _tries.get_or_add(id, [0.0, 0.0])
	so_far[0] += 1.0
	if worked:
		so_far[1] += 1.0


## Once a second (with his leanings): how the fight's going and what that asks for (ARC).
func look(view: FightView) -> void:
	iq = clampf(view.me.effective_stat("fight_iq") / 50.0, 0.0, 2.0)
	price = _price(view) if has(TANK) else 0.0
	if has(PATTERNS):
		_fade(view.now)
	if not has(ARC):
		return
	if view.round_number() != _round:
		_next_round(view)
	margin = view.round_margin() + _misread
	var now: String = _plan(view)
	if now != plan and now != EVEN and not _told.has(now):
		_told[now] = true
		news.append({ "why": now })
	plan = now


func _fade(now: int) -> void:
	var keep: float = pow(0.5, float(now - _faded_at) / PATTERN_HALF_LIFE)
	_faded_at = now
	for id: String in _his_moves:
		_his_moves[id] *= keep
	for id: String in _my_moves:
		_my_moves[id] *= keep


## The other man started this move: how much better he reads it for having seen it so often (PATTERNS).
func seen_it(id: String) -> float:
	if not has(PATTERNS):
		return 0.0
	var before: float = _his_moves.get(id, 0.0)
	_his_moves[id] = before + 1.0
	var better: float = minf(PATTERN_READ_MAX, PATTERN_READ * maxf(0.0, before - PATTERN_FROM) * iq)
	if better >= PATTERN_TOLD and not _told.has(id):
		_told[id] = true
		news.append({ "why": READ_HIM, "action_id": id })
	return better


## He started this move himself.
func threw(id: String) -> void:
	_my_moves[id] = float(_my_moves.get(id, 0.0)) + 1.0


## How much less he likes a move he's thrown too often lately (PATTERNS).
func mixing(id: String) -> float:
	if not has(PATTERNS):
		return 1.0
	var lately: float = float(_my_moves.get(id, 0.0)) - PATTERN_FROM
	return 1.0 if lately <= 0.0 else pow(PATTERN_MIX, lately * iq)


## What a point of stamina costs him right now (TANK).
func _price(view: FightView) -> float:
	var low: float = clampf((PRICE_FROM - view.me.stamina_fraction()) / (PRICE_FROM - PRICE_FULL), 0.0, 1.0)
	if low <= 0.0:
		return 0.0
	var least: float = 0.0 if view.round_number() >= view.rounds() else PRICE_BETWEEN
	return stamina_price * low * clampf(view.ticks_left_in_round() / PRICE_TICKS, least, 1.0) * clampf(iq, TANK_IQ_MIN, TANK_IQ_MAX)


func _next_round(view: FightView) -> void:
	if _round > 0 and absf(margin) > CLOSE_ROUND / 2.0:
		rounds_up += 1 if margin > 0.0 else -1
	_round = view.round_number()
	_told.clear()
	_misread = (view.roll() - 0.5) * 2.0 * MISREAD * (1.0 - iq / 2.0)


func _plan(view: FightView) -> String:
	var after: int = view.rounds() - view.round_number()
	var left: int = view.ticks_left_in_round()
	var late: bool = left <= LATE_TICKS
	if rounds_up + 1 + after < 0:
		return CHASE  # Winning every round from here still loses on the cards.
	if rounds_up > after and margin > -CLEAR_ROUND:
		return BANK  # He only has to not get finished.
	if rounds_up + after <= 0 and margin < CLEAR_ROUND:
		return PRESS  # Lose this one and he's lost the fight.
	var tank: float = view.me.stamina_fraction()
	if left >= SAVE_TICKS and (tank < SPENT or (plan == SAVE and tank < SAVED)):
		return SAVE
	if late and margin > CLEAR_ROUND:
		return BANK
	if late and absf(margin) <= CLOSE_ROUND:
		return PRESS
	return EVEN


## What the scorecards and the clock add to one of his leanings (ARC).
func shift(leaning: String) -> float:
	if plan == EVEN:
		return 0.0
	return float(SHIFTS[plan].get(leaning, 0.0)) * clampf(iq, ARC_IQ_MIN, 1.5)


## The spot a fighter is in, as the worth table splits them: on the feet by range, or on the fence, or with one of
## them rocked; in the clinch by who's on the fence; on the ground by position and whether he's on top.
static func spot(view: FightView, read: String = "") -> String:
	var where: String = view.position()
	var hurt: String = " hurt" if view.me.is_rocked() else (" finishing" if view.opponent.is_rocked() else "")
	if where == PositionLibrary.STANDING:
		if view.opponent.is_down():
			return "downed"
		if hurt != "":
			return where + hurt
		if read != "":
			return "reads a " + read + " " + view.band()
		return where + (" fence" if view.my_cage_proximity() == Octagon.CAGE_PINNED else " " + view.band())
	if where == PositionLibrary.CLINCH:
		return where + (hurt if hurt != "" else (" held" if view.held_on_fence() else (" holding" if view.opponent_held_on_fence() else "")))
	return where + " " + view.my_role() + hurt


## The spots of a worth table (docs/09 move_worth@1); a table with nothing in it when there's no file.
static func table(path: String) -> Dictionary:
	var file: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return file.spots if file is Dictionary else { "": {} }


## What a move at these odds is worth here over doing nothing, in the judges' points over the next few seconds
## (WORTH), less what its stamina costs him (TANK). INF when the table doesn't know the move here.
func worth(view: FightView, action: Dictionary, chance: float) -> float:
	if _here_at != view.now:
		_here_at = view.now
		if spots.is_empty():
			if _worth.is_empty():
				_worth = table(WORTH_PATH)
			spots = _worth
		_here = spots.get(spot(view, reading), {})
	if not _here.has(action.id):
		return INF
	var known: Array = _here[action.id]
	var points: float = clampf(known[0] + known[2] * (belief(action.id, chance) - known[1]), WORTH_LEAST, WORTH_MOST)
	if plan == CHASE:
		points += CHASE_FINISH * known[3]  # Points won't do it any more: what might finish it?
	elif plan == BANK:
		points -= BANK_FINISHED * maxf(0.0, known[4])  # The only way to lose is to get caught.
	return points - price * float(action.stamina_cost)


## How much a move's weight changes for what it's worth here (WORTH).
func valued(view: FightView, action: Dictionary, chance: float) -> float:
	if not has(WORTH):
		return 1.0
	var points: float = worth(view, action, chance)
	return 1.0 if points == INF else exp(points * (strike_pull if action.category == "strike" else worth_pull) * iq)


## The chance he goes on a move instead of waiting (WORTH): sure of it when it's worth something.
func goes_for(view: FightView, action: Dictionary, chance: float) -> float:
	var points: float = worth(view, action, chance)
	return 1.0 if points >= 0.0 else maxf(WAIT_LEAST, exp(points * wait_pull * iq))
