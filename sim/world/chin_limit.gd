class_name ChinLimit
extends RefCounted
## How good a career fighter's Chin can ever get (docs/02 §3.12, D530; Kyle, 2026-12-26: "Grows to a limit, then
## wears"). He's born with a hidden limit (docs/11 §2.3, Max chin). His Chin grows to it as his body fills out, reaching
## it at GROWN_AT; nothing trains it. Whatever wears his Chin (hard sparring, knockouts, age) wears the limit too, so a
## point lost is lost for good. Pure logic: Career rolls it once and TrainingCamp grows him a week at a time.

## No limit: a fighter outside a career (the camp planner on its own, a man of your stable). His Chin only wears.
const NONE: float = -1.0
## The age his Chin is all it will ever be.
const GROWN_AT: float = 22.0
## The limit: BASE plus two rolls of 1 to DIE.
const BASE: int = 62
const DIE: int = 8
## A kid who starts with a better Chin than USUAL_START ends with a better one: this many points per point.
const USUAL_START: float = 28.0
const START_SHARE: float = 0.25
const LOWEST: float = 40.0
const HIGHEST: float = 95.0
## The gift and the flaw that move it (docs/11 §4.3).
const GIFTS := { "granite_chin": 10.0 }
const FLAWS := { "glass_jaw": -12.0 }


## His limit, rolled on `limit_seed` (the same fighter always gets the same one).
static func roll(profile: Dictionary, limit_seed: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([limit_seed, "chin limit"])
	var out: float = BASE + rng.randi_range(1, DIE) + rng.randi_range(1, DIE)
	out += (float(profile.get("stats", {}).get("chin", USUAL_START)) - USUAL_START) * START_SHARE
	for gift: Variant in profile.get("gifts", []):
		out += float(GIFTS.get(gift, 0.0))
	for flaw: Variant in profile.get("flaws", []):
		out += float(FLAWS.get(flaw, 0.0))
	return clampf(out, LOWEST, HIGHEST)


## His limit when a career starts: rolled for a lad still growing; a grown man's Chin is already all it will be.
static func for_new(profile: Dictionary, limit_seed: int) -> float:
	var chin: float = float(profile.get("stats", {}).get("chin", FighterState.DEFAULT_STAT))
	if float(profile.get("age", TrainingCamp.DEFAULT_AGE)) >= GROWN_AT:
		return chin
	return maxf(chin, roll(profile, limit_seed))


## The points a week adds at this age: an even climb that arrives at the limit at GROWN_AT.
static func growth_a_week(chin: float, limit: float, age_years: float) -> float:
	if limit <= chin or age_years >= GROWN_AT:
		return 0.0
	return (limit - chin) / maxf(1.0, (GROWN_AT - age_years) * Ageing.WEEKS_PER_YEAR)


## A career saved before D530, when nothing could ever raise his Chin: { limit, chin } as if he'd grown all along,
## less what knockouts have cost him (`lost`). His Chin never ends up lower than it was.
static func for_old_save(profile: Dictionary, limit_seed: int, chin: float, age_years: float, lost: float) -> Dictionary:
	var start_chin: float = float(profile.get("stats", {}).get("chin", chin))
	var start_age: float = float(profile.get("age", BackgroundLibrary.START_AGE))
	var limit: float = maxf(chin, for_new(profile, limit_seed) - lost)
	if start_age >= GROWN_AT:
		return { "limit": chin, "chin": chin }
	var grown: float = clampf((age_years - start_age) / (GROWN_AT - start_age), 0.0, 1.0)
	return { "limit": limit, "chin": maxf(chin, lerpf(start_chin, limit, grown)) }
