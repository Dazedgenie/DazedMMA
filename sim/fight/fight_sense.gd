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
## Knows what each move is worth in the spot he's in, from the fighters' own fights (tools/move_worth.gd).
const WORTH := "worth"
## Spends his gas tank like it has to last: the emptier it is, the more a move has to be worth its stamina.
const TANK := "tank"
## Spots what the other man keeps doing and sees it coming, and mixes up his own.
const PATTERNS := "patterns"
## Notices where he's winning the fight and where he's losing it, and leans toward the one and away from the other.
const ADAPT := "adapt"
## Knows where he's the better man: a move that takes the fight there is worth more to him (part of WORTH).
const EDGE := "edge"
## The parts, in the order docs/01 §48 describes them.
const PARTS: Array[String] = [WORTH, EDGE, MEMORY, TANK, PATTERNS, ARC, ADAPT]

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
## He's taking the fight somewhere it goes better for him (ADAPT), for the feed.
const SWITCH := "switch"
## What each does to his leanings (points on the −100…+100 scales), before Fight IQ (ARC_IQ_MIN to 1.5 times).
const SHIFTS := {
	EVEN: {},
	CHASE: { StyleLeanings.PACE: 100.0, StyleLeanings.RISK: 100.0 },
	PRESS: { StyleLeanings.PACE: 30.0, StyleLeanings.RISK: 15.0 },
	BANK: { StyleLeanings.PACE: -40.0, StyleLeanings.RISK: -60.0, StyleLeanings.RANGE: -40.0 },
	SAVE: { StyleLeanings.PACE: -20.0 },
}
const ARC_IQ_MIN: float = 0.4
## Chasing, each percent likelier a move is to finish it is worth this many of the judges' points more; protecting a
## lead, each percent likelier he is to be finished himself costs him this many.
const CHASE_FINISH: float = 12.0
const BANK_FINISHED: float = 12.0
## The most any move is worth to a man chasing.
const CHASE_MOST: float = 40.0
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
## Under whole-fight judging (PRIDE, D141) the rounds don't count, all he's scored does: further behind than this with a
## whole last round to go (less as it runs down), only a finish will do.
const WIN_BACK: float = 60.0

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

## Hand fighting pays off later than the table looks (the underhook now is the throw in half a minute), so these are
## never worth less than this to him, in the clinch and on the mat: fighting for grips stays a real part of both (D260–D264).
const SET_UPS := {
	"pummel": true, "strip_grip": true, "fence_drive": true, "turn_him": true, "head_post": true, "swat_post": true,
	"wrist_control": true, "dig_underhook": true, "crossface": true, "posture_up": true, "strip_hands": true,
	"two_on_one": true, "tie_up": true, "frame": true, "stance_shift": true,
}
const CLINCH_LEAST: float = 3.0
const GROUND_LEAST: float = 1.0

## The stats that decide who's better on the feet, in the clinch, and on the mat for the man on top and the one under.
const FEET_STATS: Array[String] = ["boxing", "kicking", "power", "striking_defense", "footwork", "chin"]
const CLINCH_STATS: Array[String] = ["clinch_striking", "clinch_control", "strength"]
const TOP_STATS: Array[String] = ["top_control", "submissions"]
const UNDER_STATS: Array[String] = ["guard", "scrambles", "submission_defense"]
## Where a move takes the fight when it works. Every other move leaves it where it is.
const FEET := "feet"
const TO_CLINCH := "clinch"
const ON_TOP := "on top"
const UNDER := "under"
const TAKES_IT := {
	"clinch_entry": TO_CLINCH, "clinch_break": FEET, "spin_off": FEET, "guard_pull": UNDER, "follow_down": ON_TOP,
	"sweep": ON_TOP, "get_up": FEET, "stand_up": FEET,
}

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
## With more left than he'll need (SPARE_END at the last bell to SPARE_START at the first), he spends it: each whole
## tank too much is worth this much Pace.
const SPEND_PACE: float = 80.0
const SPARE_START: float = 1.0
const SPARE_END: float = 0.1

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
const PATTERN_MIX: float = 0.95

# --- Where he's winning it (ADAPT) ---
## Where the fight can be, as he keeps count of it: out at range, up close, tied up, on the mat.
const OUTSIDE := "outside"
const INSIDE := "inside"
const TIED := "tied"
const MAT := "mat"
## Before anything has landed somewhere he thinks it's even there, as if they'd shared this many of the judges' points.
const ADAPT_PRIOR: float = 60.0
## Winning all of it in one place and losing all of it in the other moves him twice this far (points on the leanings'
## −100…+100 scales, × Fight IQ / 50), up to ADAPT_MOST.
const ADAPT_PULL: float = 40.0
const ADAPT_MOST: float = 35.0
## The feed says so from this much.
const ADAPT_TOLD: float = 15.0

## spot → move → [worth at average odds and edge, average odds, worth of a whole point of odds, average edge, worth of
## a whole point of edge, how much likelier (%) he is to finish it soon after, how much likelier to be finished, looks],
## shared by every fighter. The edge is how much better he is where the move takes the fight than where it is (edge()).
static var _worth: Dictionary = {}

## The numbers above as this fighter has them, so tools/ai_duel.gd can try others in one corner (--with, --other).
var worth_pull: float = WORTH_PULL
var strike_pull: float = STRIKE_PULL
var wait_pull: float = WAIT_PULL
var stamina_price: float = STAMINA_PRICE
var adapt_pull: float = ADAPT_PULL
var spend_pace: float = SPEND_PACE
var spots: Dictionary = {}

## The parts he fights without (PARTS), for measuring what each is worth.
var without: Dictionary = {}

## What of the other man's he has read and not dealt with yet: "" (nothing), "strike" or "shot" (reads()).
var reading: String = ""

## How often each man has thrown each move lately, fading (PATTERNS).
var _his_moves: Dictionary = {}
var _my_moves: Dictionary = {}
var _faded_at: int = 0

## What a point of stamina costs him right now, in the judges' points (TANK).
var price: float = 0.0
## The Pace he adds for having more in the tank than he'll need (TANK).
var _spending: float = 0.0

## Where he is (spot()), looked up once a tick.
var _here: Dictionary = {}
var _here_at: int = -1
## Where the fight can go → how much better he is there than this man (−1 to 1), looked up once.
var _better: Dictionary = {}

## What he's fighting for (EVEN, CHASE, PRESS, BANK or SAVE), looked at once a second.
var plan: String = EVEN
## The rounds he thinks he's up (− = down).
var rounds_up: int = 0
## How he thinks this round is going, in the judges' points (− = losing it).
var margin: float = 0.0
## How far ahead he thinks he was over the rounds before this one, in the judges' points.
var _carried: float = 0.0
## What the feed should hear about: {why, action_id?}, emptied by FighterAI as it passes them on. Once a round each.
var news: Array[Dictionary] = []
var _told: Dictionary = {}
var _switched: Dictionary = {}
var _round: int = 0
var _misread: float = 0.0

## Where the fight has been → [his points there, the other man's], as the judges count them (ADAPT).
var _places: Dictionary = { OUTSIDE: [0.0, 0.0], INSIDE: [0.0, 0.0], TIED: [0.0, 0.0], MAT: [0.0, 0.0] }
var _seen_mine: float = 0.0
var _seen_his: float = 0.0
var _seen_round: int = 0
## leaning → how far that has moved him.
var _adapted: Dictionary = {}

## His Fight IQ / 50 (0–2), looked up again with his leanings, once a second (FighterAI._lean).
var iq: float = 1.0

## move id → [tries, how many worked], everything but strikes (FighterAI keeps those in _working).
var _tries: Dictionary = {}


## FighterAI tells him what he's just read, once a tick.
func reads(what: String) -> void:
	if what != reading:
		reading = what
		_here_at = -1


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
	_spending = _spare(view) * spend_pace * clampf(iq, TANK_IQ_MIN, TANK_IQ_MAX) if has(TANK) else 0.0
	if has(PATTERNS):
		_fade(view.now)
	if has(ADAPT):
		_adapt(view)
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


## A second more of the fight: who got the better of it, and where was it (ADAPT)?
func _adapt(view: FightView) -> void:
	if view.round_number() != _seen_round:
		_seen_round = view.round_number()
		_seen_mine = 0.0
		_seen_his = 0.0
	var at: Array = _places[_place(view)]
	at[0] += view.my_round_points() - _seen_mine
	at[1] += view.his_round_points() - _seen_his
	_seen_mine = view.my_round_points()
	_seen_his = view.his_round_points()
	_adapted[StyleLeanings.BASE] = _pulled(_going([TIED, MAT]) - _going([OUTSIDE, INSIDE]))
	_adapted[StyleLeanings.RANGE] = _pulled(_going([INSIDE]) - _going([OUTSIDE]))
	_tell_adapted(StyleLeanings.BASE, MAT, OUTSIDE)
	_tell_adapted(StyleLeanings.RANGE, INSIDE, OUTSIDE)


func _place(view: FightView) -> String:
	match view.position():
		PositionLibrary.STANDING:
			return INSIDE if view.band() == Octagon.BAND_POCKET else OUTSIDE
		PositionLibrary.CLINCH:
			return TIED
	return MAT


## His share of what's been scored in these places, −1 (none of it) to 1 (all of it).
func _going(places: Array[String]) -> float:
	var mine: float = 0.0
	var his: float = 0.0
	for place in places:
		mine += _places[place][0]
		his += _places[place][1]
	return (mine - his) / (mine + his + ADAPT_PRIOR)


func _pulled(better: float) -> float:
	return clampf(better * adapt_pull * iq, -ADAPT_MOST, ADAPT_MOST)


func _tell_adapted(leaning: String, up: String, down: String) -> void:
	var by: float = _adapted[leaning]
	var toward: String = leaning + (up if by > 0.0 else down)
	if absf(by) >= ADAPT_TOLD and not _switched.has(toward):
		_switched[toward] = true
		news.append({ "why": SWITCH, "leaning": leaning, "more": by > 0.0 })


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


## How much more of a tank he has than he needs for the rest of the fight (TANK).
func _spare(view: FightView) -> float:
	return maxf(0.0, view.me.stamina_fraction() - lerpf(SPARE_END, SPARE_START, view.share_left()))


func _next_round(view: FightView) -> void:
	_carried += margin
	if _round > 0 and absf(margin) > CLOSE_ROUND / 2.0:
		rounds_up += 1 if margin > 0.0 else -1
	_round = view.round_number()
	_told.clear()
	# Off the fight's seed but not its dice: how a man reads a round mustn't change how the punches in it land.
	var guess: float = float(hash([view.fight_seed(), view.index, _round]) % 1000) / 999.0
	_misread = (guess * 2.0 - 1.0) * MISREAD * (1.0 - iq / 2.0)


func _plan(view: FightView) -> String:
	var after: int = view.rounds() - view.round_number()
	var left: int = view.ticks_left_in_round()
	var late: bool = left <= LATE_TICKS
	if view.whole_fight_judged():
		return _whole_fight_plan(view, after, left)
	if rounds_up + 1 + after < 0:
		return CHASE  # Winning every round from here still loses on the cards.
	if rounds_up > after and margin > -CLEAR_ROUND:
		return BANK  # He only has to not get finished.
	if rounds_up + after <= 0 and margin < CLEAR_ROUND:
		return PRESS  # Lose this one and he's lost the fight.
	if _saving(view, left):
		return SAVE
	if late and margin > CLEAR_ROUND:
		return BANK
	if late and absf(margin) <= CLOSE_ROUND:
		return PRESS
	return EVEN


## The judges look at the whole fight, so nothing's settled until the last round. They like a man who goes for it, so
## he only looks after a lead late on.
func _whole_fight_plan(view: FightView, after: int, left: int) -> String:
	if after == 0:
		var ahead: float = _carried + margin
		if ahead < -WIN_BACK * left / view.ticks_in_round():
			return CHASE
		if ahead < CLEAR_ROUND:
			return PRESS
		if left <= LATE_TICKS:
			return BANK
	return SAVE if _saving(view, left) else EVEN


func _saving(view: FightView, left: int) -> bool:
	var tank: float = view.me.stamina_fraction()
	return left >= SAVE_TICKS and (tank < SPENT or (plan == SAVE and tank < SAVED))


## What the scorecards and the clock (ARC) and how it's going (ADAPT) add to one of his leanings.
func shift(leaning: String) -> float:
	var by: float = _adapted.get(leaning, 0.0)
	if leaning == StyleLeanings.PACE:
		by += _spending
	if plan != EVEN:
		by += float(SHIFTS[plan].get(leaning, 0.0)) * clampf(iq, ARC_IQ_MIN, 1.5)
	return by


## The spot a fighter is in, as the worth table splits them: on the feet by range, or on the fence, or with one of
## them rocked; in the clinch by who has the collar tie or who's on the fence; on the ground by position and whether he's on top.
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
		if hurt != "":
			return where + hurt
		if view.me.tied_up_ticks > 0 or view.opponent.tied_up_ticks > 0:
			return where + (" collared" if view.me.tied_up_ticks > 0 else " collaring")
		return where + (" held" if view.held_on_fence() else (" holding" if view.opponent_held_on_fence() else ""))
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
		return _least(action) if SET_UPS.has(action.id) else INF
	var known: Array = _here[action.id]
	var points: float = known[0] + known[2] * (belief(action.id, chance) - known[1])
	if known[4] != 0.0 and has(EDGE):
		points += known[4] * (edge(view, action) - known[3])
	points = clampf(points, _least(action), WORTH_MOST)
	if plan == CHASE:
		# Points won't do it any more: what might finish it? And there's nothing to save the tank for.
		return minf(points + CHASE_FINISH * known[5], CHASE_MOST)
	if plan == BANK:
		points -= BANK_FINISHED * maxf(0.0, known[6])  # The only way to lose is to get caught.
	return points - price * float(action.stamina_cost)


## The least a move can be worth to him: hand fighting never less than its CLINCH_LEAST or GROUND_LEAST.
static func _least(action: Dictionary) -> float:
	if not SET_UPS.has(action.id):
		return WORTH_LEAST
	return GROUND_LEAST if action.category == "ground" else CLINCH_LEAST


## How much better he is, against this man, where the move takes the fight than where they are now (−2 to 2): 0 for a
## move that leaves it there.
func edge(view: FightView, action: Dictionary) -> float:
	var to: String = goes_to(action)
	return 0.0 if to == "" else edge_at(view, to)


static func goes_to(action: Dictionary) -> String:
	return ON_TOP if action.category == "takedown" else TAKES_IT.get(action.id, "")


## How much better he is there than here.
func edge_at(view: FightView, to: String) -> float:
	if _better.is_empty():
		var me: FighterState = view.me
		var him: FighterState = view.opponent
		_better[FEET] = _average(me, FEET_STATS) - _average(him, FEET_STATS)
		_better[TO_CLINCH] = _average(me, CLINCH_STATS) - _average(him, CLINCH_STATS)
		_better[ON_TOP] = _average(me, TOP_STATS) - _average(him, UNDER_STATS)
		_better[UNDER] = _average(me, UNDER_STATS) - _average(him, TOP_STATS)
	return _better[to] - _better[_at(view)]


static func _average(f: FighterState, stats: Array[String]) -> float:
	var sum: float = 0.0
	for stat in stats:
		sum += f.stat(stat)
	return sum / stats.size() / 100.0


func _at(view: FightView) -> String:
	match view.position():
		PositionLibrary.STANDING:
			return FEET
		PositionLibrary.CLINCH:
			return TO_CLINCH
	match view.my_role():
		"top":
			return ON_TOP
		"bottom":
			return UNDER
	return FEET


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
