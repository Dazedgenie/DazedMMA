class_name Career
extends RefCounted
## One fighter's career (docs/03 §10.1, D301): who he is and who coaches him, the date, his fights, how he is between
## fights, his money, the fight he's booked for and the men he's met. One Career is one save file (CareerSaves in
## game/career_saves.gd writes it; the format is docs/09 career@1).
##
## Pure logic and seeded like the rest of sim/ (D100): the same seed and the same choices always play out the same,
## and a career saved and loaded carries on exactly as if it had never stopped, because its dice are saved with it.
## The career's dice are apart from each fight's (A11): a fight takes its seed from next_seed() and replays from that.
##
## His stats, style, fatigue, injuries and age live in `trainee`, the TrainingCamp he trains in for his whole career:
## weeks between fights go through run_week(), and a camp's weeks go through the planner on the same trainee.
##
## Usage: Career.create(profile, seed, { "coach": "Sam", "nickname": "The Hammer" }), then run_week() each week,
## add_fight() after each fight, and to_dict() / Career.from_dict() to save and load.

const SCHEMA := "career"
## The save format's version. A change to what to_dict() writes raises it and adds a step to migrate().
const VERSION: int = 1
## The fighter's id in fights and saved fight records.
const FIGHTER_ID := "career_fighter"
## A new career's week 0 starts on this Monday: [year, month, day].
const START_DATE: Array[int] = [2027, 1, 4]
## The week plan for weeks between fights until the player picks another (data/week_plans, docs/02 §3.8).
const BETWEEN_PLAN := "between_fights"
## A fight camp's three parts (D402, camp_phase): marked on the planner with a tip each, nothing locked.
const CAMP_EARLY := "early"
const CAMP_MIDDLE := "middle"
const CAMP_TAPER := "taper"
const CAMP_PHASE_TIPS := {
	CAMP_EARLY: "Early camp: build him up. Strength, cardio and skills, and the hard sessions while the fight's far off.",
	CAMP_MIDDLE: "Middle camp: get ready for this man. Film study, sparring and drilling your two rules for him.",
	CAMP_TAPER: "Taper: fight week. Keep it light so he goes in fresh: the less tired he is, the fuller his tank.",
}
const DAYS_PER_WEEK: int = 7
const WEEKDAYS: Array[String] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
## What a fight can end as for him, as add_fight() takes it.
const RESULTS: Array[String] = ["win", "loss", "draw", "no_contest"]
## What `about` holds besides the fighter file: shown on screens, not used by fights.
const ABOUT_KEYS: Array[String] = ["nickname", "hometown", "country", "background"]
## Advance (docs/03 §10.3, D303) runs weeks until something happens, or this many at most.
const ADVANCE_MAX_WEEKS: int = 8
## How many weeks the hub's calendar shows, this one first.
const CALENDAR_WEEKS: int = 8
## What can happen in a week (events[].kind in run_week()'s report and calendar()'s weeks).
const HURT := "hurt"
const HEALED := "healed"
const CLEARED := "cleared"
const BIRTHDAY := "birthday"
const FIGHT_NIGHT := "fight_night"
## Training wore him down this week: his fatigue went past TrainingCamp.FATIGUE_FREE, where he starts learning less
## (docs/02 §3.5). Sunday's rest brings him back by Monday, so it's the week's peak that counts. Counted the first
## week it happens, not every week after on the same hard plan, so Advance stops once (Kyle, 2026-10-31).
const WORN_DOWN := "worn_down"
## Fight offers came in (D304): { kind, count }.
const OFFERS := "offers"
## The gym's money went below nothing as the month turned: it's behind on the rent (D441): { kind, money }.
const GYM_BEHIND := "gym_behind"
## A room built, upgraded or torn out at your gym (D442): { kind, room, level }.
const ROOM_DONE := "room_done"
## A coach at your gym the gym couldn't pay this week, and one who walked out unpaid (D443): { kind, name, role, weeks }.
const COACH_UNPAID := "coach_unpaid"
const COACH_LEFT := "coach_left"
## A lad walked in to train at your gym, or left it (D444): { kind, name, retired? }.
const LAD_IN := Lads.WALKED_IN
const LAD_LEFT := Lads.LEFT
## Your stable (D445): a man signed, one of them fought, one is unhappy and one has left; offers in for one (pick one
## on the hub, D450) and one's fight night this week (Play it or Sim it on the hub); both of those stop Advance:
## { kind, name, ... } (Stable.news_text).
const STABLE_SIGNED := Stable.SIGNED
const STABLE_OFFERS := Stable.OFFERED
const STABLE_FIGHT_NIGHT := Stable.FIGHT_NIGHT
const STABLE_CALLED_OFF := Stable.CALLED_OFF
const STABLE_FOUGHT := Stable.FOUGHT
const STABLE_UNHAPPY := Stable.UNHAPPY
const STABLE_LEFT := Stable.LEFT
## Events that are only news: Advance runs on past them (a lad walking in or leaving, D444; a stable man signing or
## fighting, D445).
const JUST_NEWS: Array[String] = [LAD_IN, LAD_LEFT, STABLE_SIGNED, STABLE_FOUGHT, STABLE_CALLED_OFF, GYM_NAME]
## The gym's name moved a level (D446): { kind, level, up } (GymRepute.news_text).
const GYM_NAME := GymRepute.MOVED
## School (D314, School): the summer holidays start (every session is his until September), school starts again, and
## he's left school for good (LEAVES_AT): { kind }.
const SCHOOL_OUT := "school_out"
const BACK_TO_SCHOOL := "back_to_school"
const LEFT_SCHOOL := "left_school"
## Something came up in his life or at the gym (Story, D546): { kind, scene }. It waits in `story` until you answer it.
const STORY := "story"
## Days from fight night (Saturday) to the Monday after it.
const FIGHT_TO_MONDAY: int = 2
## How many weeks a year has for a birthday: TrainingCamp ages him 1/52 of a year a week (docs/02 §3.8).
const WEEKS_PER_YEAR: float = 52.0
## The world's history (D358; Kyle, 2026-11-02: "A short wait with a progress line"): a new career's world is played for
## HISTORY_YEARS years before his first week, so there are long records, past champions and legends. `history_years`
## is what a new career gets: tests and tools can set it lower (the test run's pre-run hook sets 0, tests/pre_run.gd).
const HISTORY_YEARS: int = 10
static var history_years: int = HISTORY_YEARS

## Why the last from_dict() or migrate() failed ("" when it didn't).
static var load_error: String = ""

var career_seed: int = 0
## The head coach: the player (D15), with a background and a specialty (Coach, D311). A career saved before D311 has
## neither ("").
var coach_name: String = ""
var coach_background: String = ""
var coach_specialty: String = ""
## The fighter@1 profile he started with: name, frame, stance, personality, gifts, flaws and moves. What changes
## with training (stats, style, age, condition) is in `trainee`; profile() puts the two together.
var fighter: Dictionary = {}
## nickname, hometown, country, background (ABOUT_KEYS).
var about: Dictionary = {}
## His childhood (Childhood, D312): { picks: [{scene, choice}], second: the runner-up background, people: [{role, name,
## about, age}] }. {} when the player picked his background from the list instead (or the career predates D312).
var childhood: Dictionary = {}
## Your gym, where he trains and that you own (Gym, D313, D441): { kind, culture, place, name, owner_name, owner, dues,
## members, members_start, rent }. {} for a career before D313 (no gym: training as before, no money).
var gym: Dictionary = {}
## The gym's own money ($, D441), apart from his savings (`money`): what you put in, the members' dues, the rent and
## the gym's cut of his purses. Below 0 when it's behind on the rent.
var gym_money: int = 0
## The gym's last month as it turned (Gym.month): { dues, rent, net, members, joined, week }, or {} before the first.
var gym_last_month: Dictionary = {}
## The room build that finished as this week began ({ room, level }; {} when none), for run_week's news (D442).
var room_done: Dictionary = {}
## The coaches' wages as this week began (Staff.pay_week: { paid, unpaid, left }), for run_week's news (D443).
var coach_week: Dictionary = {}
## The gym's lads who walked in or left as this month began (Lads.month), for run_week's news (D444).
var lad_news: Array = []
## Your stable's fights, worries and leavers since the last week's report (Stable, D445), for run_week's news.
var stable_news: Array = []
## The gym's name moving a level since the last week's report (GymRepute, D446), for run_week's news.
var gym_news: Array = []
var trainee: TrainingCamp
## The day (days since 1 Jan 1970) of the Monday that starts week 0, and the week it is now.
var first_monday: int = 0
var week: int = 0
## The week his career started (D358): HISTORY_YEARS years of the world's history come before it, so a new career's
## calendar starts that far back and he starts at this week; 0 for a career saved before D358 (no history).
var start_week: int = 0
## Whether training wore him down last week (WORN_DOWN): a week like it after this one isn't news.
var worn_last_week: bool = false
## Days until a medical suspension lets him fight again (0 = none).
var suspended_days: int = 0
## What happened to him and the gym in the camp just run, fight week included (D541): events as run_week() reports them,
## for the hub when he's back on it. Cleared by the next week run between fights.
var camp_news: Array = []
var money: int = 0
## Turned pro: his fights count on the pro record from then on.
var pro: bool = false
## Every fight he's had, oldest first (add_fight()).
var fights: Array = []
## Everyone he's fought or is booked to fight: id → fighter@1 profile, so a rematch is the same man.
var opponents: Dictionary = {}
## The offers on the table (Matchmaker.make_offer's, D304) and the fight he took ({} when none): an offer without its
## `profile` (that's in `opponents`), with `opponent` (the opponent's id) and `camp_weeks` (the camp it left him).
var booked: Dictionary = {}
var offers: Array = []
## The first week the next set of offers can come in (they wait while he's booked, hurt or suspended).
var next_offers_week: int = 1
## The week plan run between fights: a data/week_plans id.
var week_plan: String = BETWEEN_PLAN
## The first week a one-day tournament (Tournament, D315) can be offered: one of the next set of offers is a
## tournament from this week on, while he's amateur.
var next_tournament_week: int = Tournament.FIRST_WEEK
## The story as the tutorial (Tutorial, D316): on for a new career unless the player said *I know the game*; off for
## a career saved before D316. And the tips he's seen (tip ids, in the order he saw them: the Coach's Notebook).
var tutorial: bool = false
var tips_seen: Array[String] = []
## His tournament medals, oldest first: { medal (Tournament.GOLD, SILVER or BRONZE), name, week, size }.
var medals: Array = []
## The story scenes of his amateur years (Story, D546): { next, pending, told }.
var story: Dictionary = {}
## His division once he's turned pro (Weight, D351): picked at the debut from his natural one or one either side, and
## kept. "" before: an amateur fights at whatever his weight that year makes (division_now()).
var division: String = ""
## What he knows of the men he fights (D401, Scouting): man id → { known, tells }.
var scouting: Dictionary = {}
## The two rules he takes into a fight (D402, RuleDrilling), slot 1 first ("" empty), and every rule he's drilled:
## rule id → { drilled 0–100, best, week (the last week he drilled it) }.
var rule_slots: Array[String] = ["", ""]
var drills: Dictionary = {}
## The world's fighters (World, D352), made the first time they're needed and kept in the save.
var _world: World
## Your stable's camps you've opened (D451): man id → his TrainingCamp, made from the save's snapshot (Stable.camp_of)
## the first time it's needed.
var _stable_camps: Dictionary = {}
var _world_data: Dictionary = {}

var _dice := RandomNumberGenerator.new()
var _library: TrainingLibrary
var _matchmaker: Matchmaker


## A new career for this fighter (a fighter@1 profile) on week 0. `extra` may give `coach` (the player's name),
## `coach_background` and `coach_specialty` (Coach, D311), `gym` (one of Gym.offers(), D313) and ABOUT_KEYS.
static func create(profile_in: Dictionary, new_seed: int, extra: Dictionary = {}, library: TrainingLibrary = null) -> Career:
	var c := Career.new()
	c._library = library if library != null else TrainingLibrary.shared()
	c.career_seed = new_seed
	c._dice.seed = new_seed
	c.fighter = profile_in.duplicate(true)
	c.fighter.id = FIGHTER_ID
	c.fighter.erase("condition")
	give_weight(c.fighter, new_seed)
	if not c.fighter.has("chin_max"):
		c.fighter.chin_max = ChinLimit.for_new(c.fighter, new_seed)  # How good his Chin can ever get (D530).
	c.coach_name = String(extra.get("coach", ""))
	c.coach_background = String(extra.get("coach_background", ""))
	c.coach_specialty = String(extra.get("coach_specialty", ""))
	for key in ABOUT_KEYS:
		c.about[key] = String(extra.get(key, ""))
	if extra.get("look") is Dictionary and FighterLook.check(extra.look) == "":
		c.about.look = (extra.look as Dictionary).duplicate()
	c.start_week = history_years * int(WEEKS_PER_YEAR)
	c.week = c.start_week
	c.first_monday = days_from_civil(START_DATE[0], START_DATE[1], START_DATE[2]) - c.start_week * DAYS_PER_WEEK
	c.next_offers_week = c.start_week + 1
	c.next_tournament_week = c.start_week + Tournament.FIRST_WEEK
	c.trainee = TrainingCamp.new(c.fighter, c._dice.randi(), c._library)
	c.trainee.coach_specialty = c.coach_specialty
	if extra.get("gym") is Dictionary:
		c.gym = Gym.made_yours(extra.gym as Dictionary)
		if not c.gym.is_empty():
			c.gym_money = Gym.START_MONEY
	c.trainee.gym = c.gym
	c.tutorial = bool(extra.get("tutorial", false))
	c._school_week()
	return c


## Gives a new career's fighter his own grown weight (Weight.set_up, D351) unless he has one, from the career's seed on
## its own dice (nothing else the seed makes moves). Who he became shows the same man.
static func give_weight(profile: Dictionary, new_seed: int) -> void:
	if profile.get("frame", {}).has("adult_kg"):
		return
	var body := RandomNumberGenerator.new()
	body.seed = hash([new_seed, "weight"])
	Weight.set_up(profile, body)


## A new career from the new-career screen (docs/03 §10.2, D302): a 16-year-old made from his background
## (BackgroundLibrary.make_fighter) and the player's `choices`: coach, name, nickname, hometown, country, background (an
## id in data/backgrounds) and stance. He starts with his background's money.
##
## With `childhood` (the picks from his childhood scenes, [{scene, choice}]: Childhood, D312, §11.2) his background is
## the one those choices add up to instead of `background`, and the choices change him on top (Childhood.apply), add
## to his money and bring in people (named from `country_id`). `new_seed` must be the seed the scenes were drawn with.
static func start(choices: Dictionary, new_seed: int, roster: FighterLibrary, backgrounds: BackgroundLibrary = null,
		library: TrainingLibrary = null, scenes: Childhood = null) -> Career:
	var bgs: BackgroundLibrary = backgrounds if backgrounds != null else BackgroundLibrary.shared()
	var picks: Array = choices.get("childhood", [])
	var kid: Childhood = null
	var tally: Dictionary = {}
	if not picks.is_empty():
		kid = scenes if scenes != null else Childhood.shared()
		tally = kid.tally(picks)
	var extra: Dictionary = choices.duplicate(true)
	if String(tally.get("background", "")) != "" and bgs.has(String(tally.background)):
		extra.background = String(tally.background)
	var background: String = String(extra.get("background", ""))
	var profile_in: Dictionary = bgs.make_fighter(background, new_seed, roster, extra)
	if not tally.is_empty():
		profile_in = kid.apply(profile_in, picks, bgs)
	var c: Career = create(profile_in, new_seed, extra, library)
	c.money = int(bgs.get_background(background).get("money", 0))
	if not tally.is_empty():
		c.money += kid.money(picks)
		c.childhood = {
			"picks": picks.duplicate(true), "second": String(tally.second),
			"people": kid.people(picks, String(profile_in.get("name", "")), String(choices.get("country_id", "")), new_seed),
		}
	return c


## The fighter@1 profile as he is now, for a fight or the planner (fights read his stats to the nearest point).
func profile() -> Dictionary:
	var out: Dictionary = trainee.profile()
	out.id = FIGHTER_ID
	out.home = NameLibrary.shared().country_id_of(String(about.get("country", "")))
	if about.get("look") is Dictionary:
		out.look = (about.look as Dictionary).duplicate()  # Picked on the new-career screen (D364).
	return out


func fighter_name() -> String:
	return String(fighter.get("name", ""))


## His age in whole years.
func age() -> int:
	return trainee.age


## What he walks around at this week (kg): a share of his grown weight until GROWN_AT (Weight, D351).
func weight_kg() -> float:
	return Weight.walk_kg(fighter.get("frame", {}), trainee.age_years)


## The division he fights at now: the one he picked at his pro debut, or as an amateur the one his weight makes.
func division_now() -> String:
	return division if division != "" else Weight.division_for(weight_kg())


## The division his grown weight makes (Weight.natural).
func natural_division() -> String:
	return Weight.natural(fighter.get("frame", {}))


## A week between fights on `plan` (a data/week_plans id or a week_plan@1 Dictionary; the career's `week_plan` when
## left out): he trains, rests, heals and gets a week older, and a suspension runs down. `played` is the minigame
## scores, as TrainingCamp.run_plan takes them. Returns run_plan's report of the week.
func run_week(plan: Variant = null, played: Dictionary = {}) -> Dictionary:
	var plan_data: Dictionary
	if plan is Dictionary:
		plan_data = plan
	else:
		plan_data = _library.plan(week_plan if plan == null else String(plan))
	var before := { "injured_days": trainee.injured_days, "suspended": suspended(), "age": age(),
		"at_school": School.at_school(self), "holiday": School.on_holiday(self) }
	camp_news = []
	_first_lads()
	var report: Dictionary = trainee.run_plan(plan_data, played)
	drill_week(report)
	var money_before: int = gym_money
	report.gym_month = end_week()
	report.week = week - 1
	report.events = _events_since(before)
	report.events.append_array(_gym_events(money_before))
	report.events.append_array(lad_news)
	report.events.append_array(stable_news)
	stable_news = []
	report.events.append_array(gym_news)
	gym_news = []
	var worn: bool = float(report.get("fatigue_peak", 0.0)) >= TrainingCamp.FATIGUE_FREE
	if worn and not worn_last_week:
		report.events.append({ "kind": WORN_DOWN })
	worn_last_week = worn
	_check_offers(report.events)
	var scene: String = Story.shared().come_up(self)  # Something comes up between his amateur fights (D546).
	if scene != "":
		report.events.append({ "kind": STORY, "scene": scene })
	return report


## What the week that just ended did to the gym: behind on the rent, a room finished, coaches unpaid or gone.
func _gym_events(money_before: int) -> Array:
	var out: Array = []
	if money_before >= 0 and gym_money < 0:
		out.append({ "kind": GYM_BEHIND, "money": gym_money })
	if not room_done.is_empty():
		out.append({ "kind": ROOM_DONE, "room": String(room_done.room), "level": int(room_done.level) })
	for coach: Dictionary in coach_week.get("unpaid", []):
		out.append({ "kind": COACH_UNPAID, "name": String(coach.name), "role": String(coach.role), "weeks": int(coach.unpaid) })
	for coach: Dictionary in coach_week.get("left", []):
		out.append({ "kind": COACH_LEFT, "name": String(coach.name), "role": String(coach.role), "weeks": int(coach.unpaid) })
	return out


## A camp week's end (D541): end_week(), with what it brought (a birthday, school, the gym) kept in `camp_news`. The
## planner has already run the week on `trainee`, so how old he was before it is a week less than he is now.
func end_camp_week() -> void:
	var age_before: int = int(trainee.age_years - 1.0 / Ageing.WEEKS_PER_YEAR + 0.0001)
	var before := { "age": age_before, "at_school": age_before < School.LEAVES_AT, "holiday": School.on_holiday(self) }
	var money_before: int = gym_money
	end_week()
	for e: Dictionary in _growing_up(before) + _gym_events(money_before):
		camp_news.append(e.merged({ "week": week - 1 }))


## Whether a doctor is keeping him out: a knockout or a hard fight. The week off after any other fight isn't one (D540).
func suspended() -> bool:
	return suspended_days > 0 and (fights.is_empty() or String(fights[-1].get("suspension_why", "")) != "")


## Weeks on the career's week plan until something happens (docs/03 §10.3, D303): he's hurt, he's healed, his
## suspension ends, training wears him down, a birthday, an offer comes in (D304), or ADVANCE_MAX_WEEKS go by. The
## gym's lads coming and going (JUST_NEWS, D444) doesn't stop it.
## Nothing runs while he's booked for a fight: the camp runs that (D304). Returns each week's report, oldest first.
func advance(max_weeks: int = ADVANCE_MAX_WEEKS) -> Array[Dictionary]:
	var reports: Array[Dictionary] = []
	if not booked.is_empty():
		return reports
	for i in max_weeks:
		var report: Dictionary = run_week()
		reports.append(report)
		if (report.events as Array).any(func(e: Dictionary) -> bool: return not String(e.get("kind", "")) in JUST_NEWS):
			break
	return reports


## The calendar from this week on (docs/03 §10.3, D303): `weeks` weeks, each { week, date ("Mon 11 Jan"), events },
## with what will happen during it if nothing changes: the injury healed, the suspension over, a birthday, fight night.
func calendar(weeks: int = CALENDAR_WEEKS) -> Array[Dictionary]:
	var ahead: Dictionary = {}  # weeks from now → events
	if trainee.injured_days > 0:
		_add_ahead(ahead, ceili(trainee.injured_days / float(DAYS_PER_WEEK)) - 1, { "kind": HEALED, "area": trainee.injury_area, "injury": trainee.injury })
	if suspended():
		_add_ahead(ahead, ceili(suspended_days / float(DAYS_PER_WEEK)) - 1, { "kind": CLEARED })
	var to_birthday: int = ceili((age() + 1 - trainee.age_years) * WEEKS_PER_YEAR - 0.001) - 1
	_add_ahead(ahead, to_birthday, { "kind": BIRTHDAY, "age": age() + 1 })
	if not booked.is_empty() and booked.has("week"):
		_add_ahead(ahead, int(booked.week) - week, { "kind": FIGHT_NIGHT, "opponent": String(booked.get("opponent", "")) })
	for e: Dictionary in Stable.fighters(gym):  # Your stable's fight nights (D445).
		var b: Dictionary = Stable.booking(e)
		if not b.is_empty():
			_add_ahead(ahead, int(b.week) - week, { "kind": STABLE_FIGHT_NIGHT, "name": String(e.get("name", "")),
				"opponent": String(b.get("opponent_name", "")) })
	var build: Dictionary = gym.get("building", {})
	if not build.is_empty():  # A room being built (D442): the week it opens.
		_add_ahead(ahead, int(build.get("done", week)) - week - 1, { "kind": ROOM_DONE, "room": String(build.room), "level": int(build.level) })
	for i in range(1, weeks):  # School (D314): the week before each change, as run_week() reports it.
		if not School.at_school(self, week + i - 1):
			break
		if not School.at_school(self, week + i):
			_add_ahead(ahead, i - 1, { "kind": LEFT_SCHOOL })
		elif School.on_holiday(self, week + i) != School.on_holiday(self, week + i - 1):
			_add_ahead(ahead, i - 1, { "kind": SCHOOL_OUT if School.on_holiday(self, week + i) else BACK_TO_SCHOOL })
	var out: Array[Dictionary] = []
	for i in weeks:
		out.append({ "week": week + i, "date": short_date(week + i), "events": ahead.get(i, []) })
	return out


static func _add_ahead(ahead: Dictionary, weeks_from_now: int, event: Dictionary) -> void:
	if weeks_from_now < 0:
		return
	if not ahead.has(weeks_from_now):
		ahead[weeks_from_now] = []
	ahead[weeks_from_now].append(event)


## What changed this week, against how things were before it.
func _events_since(before: Dictionary) -> Array:
	var out: Array = []
	if int(before.injured_days) == 0 and trainee.injured_days > 0:
		out.append({ "kind": HURT, "area": trainee.injury_area, "injury": trainee.injury, "days": trainee.injured_days })
	elif int(before.injured_days) > 0 and trainee.injured_days == 0:
		out.append({ "kind": HEALED })
	if bool(before.suspended) and suspended_days == 0:
		out.append({ "kind": CLEARED })
	out.append_array(_growing_up(before))
	if not booked.is_empty() and int(booked.get("week", -1)) == week:
		out.append({ "kind": FIGHT_NIGHT, "opponent": String(booked.get("opponent", "")) })
	return out


## His birthday, and school starting, stopping or over, since `before`.
func _growing_up(before: Dictionary) -> Array:
	var out: Array = []
	if age() > int(before.age):
		out.append({ "kind": BIRTHDAY, "age": age() })
	if bool(before.get("at_school", false)):
		if not School.at_school(self):
			out.append({ "kind": LEFT_SCHOOL })
		elif School.on_holiday(self) and not bool(before.holiday):
			out.append({ "kind": SCHOOL_OUT })
		elif bool(before.holiday) and not School.on_holiday(self):
			out.append({ "kind": BACK_TO_SCHOOL })
	return out


## What an event says, for the hub: "Healed", "Turned 17" …
static func event_text(event: Dictionary) -> String:
	match String(event.kind):
		HURT:
			return "Hurt in training (%s, %d days)" % [Injuries.name_of(String(event.get("injury", "")), String(event.get("area", ""))).to_lower(),
				int(event.get("days", 0))]
		HEALED:
			return "Healed"
		CLEARED:
			return "Cleared to fight"
		WORN_DOWN:
			return "Worn down from training"
		OFFERS:
			return "%d fight offers" % int(event.get("count", 0))
		BIRTHDAY:
			return "Turns %d" % int(event.get("age", 0))
		FIGHT_NIGHT:
			return "Fight night"
		GYM_BEHIND:
			return "The gym's behind on the rent ($%d)" % int(event.get("money", 0))
		ROOM_DONE:
			return Gym.built_text(event)
		COACH_UNPAID:
			return "Couldn't pay %s, your %s, this week: he walks if it goes past %d weeks" % [String(event.get("name", "")),
				Staff.role_words(String(event.get("role", ""))), Staff.UNPAID_WEEKS]
		COACH_LEFT:
			return "%s, your %s, has walked out: %d weeks without pay" % [String(event.get("name", "")),
				Staff.role_words(String(event.get("role", ""))), int(event.get("weeks", 0))]
		STABLE_SIGNED, STABLE_FOUGHT, STABLE_UNHAPPY, STABLE_LEFT, STABLE_OFFERS, STABLE_FIGHT_NIGHT, STABLE_CALLED_OFF:
			return Stable.news_text(event)
		GYM_NAME:
			return GymRepute.news_text(event)
		LAD_IN, LAD_LEFT:
			return Lads.news_text(event)
		SCHOOL_OUT:
			return "School's out for the summer: every session is his until September"
		BACK_TO_SCHOOL:
			return "Back to school: weekday mornings are at school again"
		LEFT_SCHOOL:
			return "Done with school: every session is his now"
		STORY:
			return "Something came up: %s" % String(Story.shared().scene(String(event.get("scene", ""))).get("title", "")).to_lower()
	return String(event.kind)


## A new week's offers (D304): the ones past their last week go, and a new set comes in if he's free and it's time.
## Called by run_week(); camp weeks don't get offers (he's booked).
func _check_offers(events: Array) -> void:
	offers = offers.filter(func(o: Dictionary) -> bool: return int(o.get("expires", -1)) >= week)
	if not offers.is_empty() or not booked.is_empty() or trainee.injured_days > 0 or suspended_days > 0 or week < next_offers_week:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = ("offers:%d:%d" % [career_seed, week]).hash()
	offers = matchmaker().make_offers(self, rng)
	var lesson_number: int = Tutorial.lesson(self)
	if lesson_number > 0 and not pro and not offers.is_empty():
		# His first three sets of offers each have a lesson fight, the Coach's pick (D316).
		offers[0] = matchmaker().make_lesson(self, rng, lesson_number, offers)
	if not pro and week >= next_tournament_week and not offers.is_empty():
		# Every few months one of the offers is a one-day tournament instead (D315).
		offers[-1] = matchmaker().make_tournament(self, rng, 0, offers.size() - 1, offers.slice(0, -1))
		next_tournament_week = week + rng.randi_range(Tournament.GAP_MIN, Tournament.GAP_MAX)
	next_offers_week = week + Matchmaker.OPEN_WEEKS + rng.randi_range(Matchmaker.GAP_MIN, Matchmaker.GAP_MAX)
	events.append({ "kind": OFFERS, "count": offers.size() })


## The world's fighters (World, D352): made from the career's seed and his home the first time they're needed (a
## career saved before D352 makes them when it next needs them), or back from the save.
##
## A new career's world (D358) is made at the calendar's first week, start_week before his, and its history played up
## to his first week: all at once here, or a slice at a time with play_history (the new-career screen's wait).
func world() -> World:
	_make_world()
	if _world.played < week - 1:
		# The world's Saturdays since it last caught up (D353): everyone but the men booked to fight him or in his
		# offers, and your stable's booked fights (D445).
		var busy: Dictionary = _held()
		busy.merge(Stable.busy(gym))
		_world.trained = Stable.trained(gym)  # Your stable trains at your gym as the weeks go (D445).
		var happened: Array = WorldWeeks.advance(_world, week - 1, busy, func(w: int) -> Dictionary: return date(0, w))
		var paid: Dictionary = Stable.after_fights(_world, gym, happened)
		gym_money += int(paid.cut)
		stable_news.append_array(paid.news)
	return _world


## The world's men the career holds for itself: the men booked to fight him and the men in his offers.
func _held() -> Dictionary:
	var busy: Dictionary = {}
	for id: String in _unmet():
		busy[id] = true
	for o: Dictionary in offers:
		busy[String(o.get("profile", {}).get("id", ""))] = true
		if o.get("tournament") is Dictionary:
			for r: Dictionary in o.tournament.get("rest", []):
				busy[String(r.profile.id)] = true
	return busy


func _make_world() -> void:
	if _world != null:
		return
	var m: Matchmaker = matchmaker()
	if not _world_data.is_empty():
		_world = World.from_dict(_world_data, m.styles, m.names, m.roster)
		if _world.played < 0:
			_world.played = week - 1  # A world saved before D353 starts its weeks now.
	else:
		# A new career's world starts at the calendar's first week (D358: its history), an older career's now.
		_world = World.make(hash([career_seed, "world"]), m.names.country_id_of(String(about.get("country", ""))),
			String(about.get("hometown", "")), 0 if start_week > 0 else week, m.styles, m.names, m.roster)
		if start_week <= 0:
			_world.played = week - 1
	_world_data = {}


## Whether the world's history is still to be played (D358): a new career whose world hasn't been made yet.
func history_pending() -> bool:
	return _world == null and _world_data.is_empty() and start_week > 0


## Plays up to `weeks` more of the world's history (D358), for the new-career wait. Returns how far it's got, 0–1 (1
## when it's caught up to his first week).
func play_history(weeks: int) -> float:
	_make_world()
	var to: int = mini(_world.played + weeks, week - 1)
	if _world.played < to:
		WorldWeeks.advance(_world, to, {}, func(w: int) -> Dictionary: return date(0, w))
	return 1.0 if week <= 1 else clampf(float(_world.played + 1) / float(week), 0.0, 1.0)


## Who makes his offers: the shipped data's unless set (tests set their own).
func matchmaker() -> Matchmaker:
	if _matchmaker == null:
		_matchmaker = Matchmaker.shared()
	return _matchmaker


func set_matchmaker(m: Matchmaker) -> void:
	_matchmaker = m


func offer(id: String) -> Dictionary:
	for o: Dictionary in offers:
		if String(o.id) == id:
			return o
	return {}


## Takes an offer (D304): he's booked for it, the other offers go, the opponent joins `opponents` and the camp starts
## (TrainingCamp.start_camp: its gains count afresh). Returns false when there's no such offer or he's booked already.
func accept(id: String) -> bool:
	var o: Dictionary = offer(id)
	if o.is_empty() or not booked.is_empty():
		return false
	booked = o.duplicate(true)
	booked.erase("profile")
	if String(o.get("step", "")) == Climb.CALL_UP:
		Climb.sign_up(world(), week, Climb.CALL_UP)  # A call-up taken: he's theirs from now (D357).
	booked.opponent = String(o.profile.id)
	booked.camp_weeks = int(o.week) - week + 1
	add_opponent(o.profile)
	if o.get("tournament") is Dictionary:
		# A tournament (D315): every man he'd meet is known now, one a round; the first is booked.opponent.
		var men: Array = [{ "id": String(o.profile.id), "about": o.get("about", {}), "style": String(o.get("style", "")) }]
		for m: Dictionary in o.tournament.get("rest", []):
			add_opponent(m.profile)
			men.append({ "id": String(m.profile.id), "about": m.get("about", {}), "style": String(m.get("style", "")) })
		booked.tournament = { "size": int(o.tournament.size), "stage": 0, "men": men, "carry": {}, "suspension": 0 }
	offers.clear()
	trainee.start_camp()
	return true


## He asks the promotion a step up for a fight (D357, the hub's Ask for a step up when Climb.can_ask): a yes adds a
## tryout offer. Returns the answer ({ week, yes, to }, {} when he can't ask).
func ask_step_up() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("ask:%d:%d" % [career_seed, week]).hash()
	return Climb.ask(self, rng)


## Moves his personality on `axis` to `value` (−100 to 100), for training and fights alike (Story, D546).
func set_personality(axis: String, value: int) -> void:
	var now: int = clampi(value, -100, 100)
	for who: Dictionary in [fighter, trainee.base_profile()]:
		if not who.get("personality") is Dictionary:
			who.personality = {}
		who.personality[axis] = now


## Turns an offer down: it goes, and nothing else happens (no penalty in phase 1, D304).
func decline(id: String) -> void:
	offers = offers.filter(func(o: Dictionary) -> bool: return String(o.id) != id)


## Turns pro (D304, the hub's button when Matchmaker.can_turn_pro): his fights count on the pro record from now, the
## amateur offers on the table go and pro offers come next week. He fights in `division_id` from now (D351): his natural
## division or one either side (Weight.debut_choices), his natural one when left out. False, with nothing done, when he
## can't turn pro or the division isn't one he can pick.
func turn_pro(division_id: String = "") -> bool:
	if not Matchmaker.can_turn_pro(self):
		return false
	var pick: String = division_id if division_id != "" else natural_division()
	if not pick in Weight.debut_choices(fighter.get("frame", {})):
		return false
	division = pick
	pro = true
	offers.clear()
	next_offers_week = week + 1
	return true


## The weeks of camp left before the booked fight, this one included (0 when not booked).
func camp_weeks_left() -> int:
	return int(booked.week) - week + 1 if not booked.is_empty() else 0


## A camp week's film study (D401, Scouting.study): each film study session done in it studies the booked man. A
## session played as the film study minigame that named his habit right (the report's `film`: slot → key, D410) finds
## that habit for sure instead of rolling for one. Returns the habits of his it found (fighter@1 tells), and keeps them
## on the report as `scouted` (their keys).
func scout_week(report: Dictionary) -> Array[Dictionary]:
	var sessions: int = 0
	var sure: Array[String] = []
	var film: Dictionary = report.get("film", {}) if report.get("film") is Dictionary else {}
	for slot: Dictionary in report.get("slots", []):
		if String(slot.get("session", "")) != Scouting.FILM_STUDY or String(slot.get("result", "")) != TrainingCamp.DONE:
			continue
		var i: int = int(slot.get("day", 0)) * TrainingCamp.SLOTS_PER_DAY + int(slot.get("slot", 0))
		var k: String = String(film.get(i, film.get(str(i), "")))
		if k != "" and not sure.has(k):
			sure.append(k)
		else:
			sessions += 1
	var found: Array[Dictionary] = []
	if not booked.is_empty():
		var him: Dictionary = booked_opponent()
		var id: String = String(him.get("id", ""))
		if not sure.is_empty():
			var had: Array[String] = Scouting.found(self, id)
			Scouting.learn(self, id, sure)
			for t: Variant in him.get("tells", []):
				if t is Dictionary and sure.has(Scouting.key(t)) and not had.has(Scouting.key(t)):
					found.append(t)
			Scouting.study_known(self, id, sure.size())  # Played well, it studied him as a session does.
		found.append_array(Scouting.study(self, him, sessions))
	report.scouted = found.map(func(t: Dictionary) -> String: return Scouting.key(t))
	return found


## A week's Drill rule sessions (D402, RuleDrilling.drill_week): each done one drills its slot's rule. On the report as
## `drilled` (rule id → [before, after]).
func drill_week(report: Dictionary) -> Dictionary:
	return RuleDrilling.drill_week(self, report, _library)


## Where the booked fight's camp is (D402): EARLY for its first third, MIDDLE, then TAPER in the fight week; "" when not
## booked. Only marked: nothing is locked (Kyle's pick). CAMP_PHASE_TIPS says what each is for.
func camp_phase() -> String:
	var left: int = camp_weeks_left()
	if left <= 0:
		return ""
	if left == 1:
		return CAMP_TAPER
	var length: int = maxi(int(booked.get("camp_weeks", left)), left)
	return CAMP_EARLY if float(length - left) < length / 3.0 else CAMP_MIDDLE


## The booked opponent's profile and name ("" when not booked).
func booked_opponent() -> Dictionary:
	return opponents.get(String(booked.get("opponent", "")), {})


## The booked fight is over (D304): onto his record, his purse paid, the fight week done. `entry` is as add_fight()
## takes it, without `opponent` (the booked one), and `hard` (Aftermath.is_hard) when it was a hard fight for him.
## Then the aftermath (D305, Aftermath.of): a medical suspension counted from fight night, and the Chin a knockout
## takes for good; the fight's entry keeps them (`suspension_days`, `suspension_why`, `chin_lost`). Returns what he was paid.
##
## In a tournament (D315) `entry` may also give `tank` (the gas tank he went in with) and `hurt` (his damage at the end,
## area → 0–1): a win before the final keeps him booked for the next round, carrying that (Tournament.carry_over),
## and the week isn't over; a loss, a draw or the final ends his day with any medal (`medals`, and the fight's
## entry's `medal`). The suspension is the day's worst, from the end of it.
func finish_fight(entry: Dictionary) -> int:
	var e: Dictionary = entry.duplicate(true)
	var hard: bool = bool(e.get("hard", false))
	e.erase("hard")
	var tank_in: float = float(e.get("tank", 1.0))
	var hurt_out: Dictionary = e.get("hurt", {}) if e.get("hurt") is Dictionary else {}
	var punches: int = int(e.get("punches", 0))
	e.erase("tank")
	e.erase("hurt")
	e.erase("punches")
	e.opponent = String(booked.get("opponent", ""))
	e.ruleset = String(booked.get("ruleset", ""))
	var on: String = String(booked.get("card", {}).get("promotion", "")) if booked.get("card") is Dictionary else ""
	var on_card: bool = pro and on != "" and not booked.get("tournament") is Dictionary
	var was: String = String(world().him.get("promotion", ""))
	var step: String = String(booked.get("step", ""))
	if on_card:
		# Onto his ranking points, in the promotion whose card it was (D355).
		Rankings.his_fight(world(), fighter_name(), on, division_now(), e.opponent, String(e.result), String(e.get("method", "")), week)
	# The weigh-in (D405): both men's cuts onto his record; a man who missed weight is fined and can't win a belt.
	var weighed: Dictionary = WeightCut.of(self)
	var i_missed: bool = not weighed.is_empty() and not bool(weighed.him.made)
	var he_missed: bool = not weighed.is_empty() and not bool(weighed.opp.made)
	if not weighed.is_empty():
		e.weigh_in = WeightCut.record(weighed)
	if String(booked.get("title", "")) != "":
		# A title fight (D356): the belt goes with whoever won.
		e.title = String(booked.title)
		var k: String = String(booked.title)
		var holder: String = String(world().titles.get(k, {}).get("champion", ""))
		if (i_missed and holder == FIGHTER_ID) or (he_missed and holder == e.opponent):
			Titles.vacate(world(), k, week, "missed weight")  # A champion who misses weight is stripped at the scale.
		if not ((i_missed and String(e.result) == "win") or (he_missed and String(e.result) == "loss")):
			Titles.his_title_fight(world(), k, e.opponent, String(e.result), week)
	if String(booked.get("eliminator", "")) != "":
		# A title eliminator (D357): won, he's next in line.
		e.eliminator = String(booked.eliminator)
		Titles.his_eliminator(world(), String(booked.eliminator), String(e.result), week)
	if on_card:
		# His climb (D357): a tryout won signs him; three losses in a row above the regional cards and he's let go.
		if step != "":
			e.step = step
		if step == Climb.TRYOUT and String(e.result) != "win":
			# A tryout lost: back where he was.
			world().him.promotion = was if was != "" else String(Promotions.home(world()).get("id", ""))
			world().rank_cache = {}
		var moved: String = Climb.after_fight(world(), String(e.result), step, week)
		if moved != "":
			e.moved = moved
	if not world().man(e.opponent).is_empty():
		# Onto the man's own record too, and no rematch for a while (D352).
		world().record_fight(e.opponent, String(e.result), week, World.is_close(String(e.result), String(e.get("method", ""))),
			String(e.get("method", "")))
	if booked.get("card") is Dictionary and not (booked.card as Dictionary).is_empty():
		e.card = (booked.card as Dictionary).duplicate()  # The local card it was on (D314).
	var purse: Dictionary = booked.get("purse", {})
	var paid: int = int(purse.get("show", 0)) + (int(purse.get("win", 0)) if String(e.result) == "win" else 0)
	if i_missed and paid > 0:
		e.fine = roundi(WeightCut.FINE * paid)  # A share of his purse to the other man (D405).
		paid -= int(e.fine)
	elif he_missed and int(purse.get("show", 0)) > 0:
		e.fine_got = roundi(WeightCut.FINE * int(purse.get("show", 0)))  # A share of his, as much as your show money.
		paid += int(e.fine_got)
	if paid > 0:
		e.purse = paid
	var after: Dictionary = Aftermath.of(String(e.result), String(e.get("method", "")), hard)
	e.suspension_days = int(after.days)
	e.chin_lost = float(after.chin)
	e.suspension_why = String(after.why)
	var t: Dictionary = booked.get("tournament", {}) if booked.get("tournament") is Dictionary else {}
	var days: int = int(after.days)
	if not t.is_empty():
		var stage: int = int(t.stage)
		var won: bool = String(e.result) == "win"
		e.tournament = { "name": tournament_name(), "size": int(t.size), "stage": stage }
		if won and stage < Tournament.rounds(int(t.size)) - 1:
			add_fight(e)
			_pay(e, paid)
			trainee.lose_chin(float(after.chin))
			t.stage = stage + 1
			t.carry = Tournament.carry_over(tank_in, hurt_out)
			if days > int(t.get("suspension", 0)):
				t.suspension = days  # The day's worst so far, given when his day's over.
				t.suspension_why = String(after.why)
			var next: Dictionary = t.men[stage + 1]
			booked.opponent = String(next.id)
			booked.about = next.get("about", {})
			booked.style = String(next.get("style", ""))
			return paid  # Through to the next round: the same day, so the week isn't over.
		if int(t.get("suspension", 0)) > days:
			days = int(t.suspension)
			e.suspension_days = days
			e.suspension_why = "%s earlier in the day" % String(t.get("suspension_why", "a hard fight"))
		e.medal = Tournament.medal(int(t.size), stage, won)
		if String(e.medal) != "":
			medals.append({ "medal": String(e.medal), "name": tournament_name(), "week": week, "size": int(t.size) })
		for id: String in _unmet().slice(1):
			opponents.erase(id)  # The men after this round he never met.
	_fight_injury(e, hurt_out, punches)
	add_fight(e)
	_pay(e, paid)
	trainee.lose_chin(float(after.chin))
	_after_booking()
	# The suspension runs from fight night (Saturday): by Monday two of its days are gone.
	suspended_days = maxi(suspended_days, days - FIGHT_TO_MONDAY)
	return paid


## His purse paid (D441): the gym's cut (Gym.PURSE_CUT) to the gym's money and onto the fight's entry as `gym_cut`, the
## rest to his savings. A career with no gym (before D313) keeps it all.
func _pay(e: Dictionary, paid: int) -> void:
	var cut: int = Gym.purse_cut(paid) if not gym.is_empty() else 0
	if cut > 0:
		e.gym_cut = cut
		gym_money += cut
	money += paid - cut


## A fight injury (D406, "Yes, by what happened"): from how hurt he finished in each area and the punches he landed
## (Injuries.from_fight), rolled once his day is over. Its days run alongside his suspension, from fight night (so the
## longer keeps him out), and the rare lasting dent comes off for good. Onto the fight as `injury` { id, days, dent? }.
func _fight_injury(e: Dictionary, hurt_out: Dictionary, punches: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([career_seed, week, fights.size(), "fight injury"])
	var got: Dictionary = Injuries.from_fight(hurt_out, punches, profile().get("flaws", []), rng)
	if got.is_empty():
		return
	var record: Dictionary = { "id": String(got.id), "days": int(got.days) }
	var dent: Dictionary = Injuries.lasting(String(got.id), rng.randf(), rng.randf())
	if not dent.is_empty():
		trainee.stats[String(dent.stat)] = maxf(1.0, trainee.stat(String(dent.stat)) - float(dent.points))
		record.dent = dent
	e.injury = record
	var left: int = maxi(0, int(got.days) - FIGHT_TO_MONDAY)
	if left > trainee.injured_days:
		trainee.injured_days = left
		trainee.injury_area = String(got.area)
		trainee.injury = String(got.id)


## The booked fight is off (pulled out, or the doctor wouldn't clear him, D135): the camp's wasted, the fight week's
## done and the man he'd have fought goes from `opponents`.
##
## In a tournament the men he hasn't met yet go. Pulling out between rounds (withdraw()) is the tournament's own way out.
func cancel_fight() -> void:
	for id: String in _unmet():
		opponents.erase(id)
	_after_booking()


## Pulls out of a tournament between rounds (D315: too hurt to go on): he's out at the round he'd have fought next,
## with the medal that round's loser gets (withdrawing from the final is silver, from a semi-final bronze). The men he
## didn't meet go from `opponents`. Returns the medal ("" for none), or "" with nothing done when not between rounds.
func withdraw() -> String:
	var t: Dictionary = booked.get("tournament", {}) if booked.get("tournament") is Dictionary else {}
	if t.is_empty() or int(t.stage) == 0:
		return ""
	var m: String = Tournament.medal(int(t.size), int(t.stage), false)
	if m != "":
		medals.append({ "medal": m, "name": tournament_name(), "week": week, "size": int(t.size) })
		fights[-1].medal = m
	fights[-1].withdrew = true
	var days: int = int(t.get("suspension", 0))
	if days > int(fights[-1].get("suspension_days", 0)):
		fights[-1].suspension_days = days
		fights[-1].suspension_why = "%s earlier in the day" % String(t.get("suspension_why", "a hard fight"))
	for id: String in _unmet():
		opponents.erase(id)
	_after_booking()
	suspended_days = maxi(suspended_days, days - FIGHT_TO_MONDAY)
	return m


## Marks a tip (data/tips, D316) seen, so it doesn't show again and goes in the Coach's Notebook. Returns whether it's
## new.
func see_tip(id: String) -> bool:
	if id in tips_seen:
		return false
	tips_seen.append(id)
	return true


## The booked tournament's round he fights next (0 for the first), or -1 when the booked fight isn't a tournament.
func tournament_stage() -> int:
	return int(booked.tournament.stage) if booked.get("tournament") is Dictionary else -1


## The booked tournament's name ("" when it isn't one).
func tournament_name() -> String:
	return String(booked.get("card", {}).get("name", "")) if booked.get("card") is Dictionary else ""


## What he carries into the tournament's next round (fighter@1 `condition`: { tank, hurt }), {} before the first.
func tournament_condition() -> Dictionary:
	if tournament_stage() <= 0:
		return {}
	return (booked.tournament.get("carry", {}) as Dictionary).duplicate(true)


## His profile for a tournament's next round: as he is, going in as the last fight left him (tournament_condition),
## and a Tactician's calls still reaching him sooner (D311).
func round_profile() -> Dictionary:
	var out: Dictionary = profile()
	out.condition = tournament_condition()
	if Coach.call_delay(coach_specialty) != 1.0:
		out.condition.call_delay = Coach.call_delay(coach_specialty)
	return out


## The booked men he hasn't fought: the booked opponent, and in a tournament the ones after him.
func _unmet() -> Array[String]:
	var out: Array[String] = []
	if booked.get("tournament") is Dictionary:
		for i in range(int(booked.tournament.stage), (booked.tournament.men as Array).size()):
			out.append(String(booked.tournament.men[i].id))
	elif String(booked.get("opponent", "")) != "":
		out.append(String(booked.opponent))
	return out


func _after_booking() -> void:
	booked = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = ("after:%d:%d" % [career_seed, week]).hash()
	var gap: Array[int] = Matchmaker.gap_after(self)
	next_offers_week = week + 1 + rng.randi_range(gap[0], gap[1])
	end_camp_week()


## Moves the calendar on to next Monday. run_week() calls it; a camp week run on `trainee` by the planner calls it too.
## Returns the gym's month (Gym.month, D441) when this Monday is the first of a month: the members' dues in, the rent
## out, into gym_money (and gym_last_month); {} on any other week, or with no gym. Then the coaches' wages go out
## (Staff.pay_week, D443).
func end_week() -> Dictionary:
	RuleDrilling.fade_week(self)  # The rules he didn't drill this week go a little rusty (D402).
	week += 1
	suspended_days = maxi(0, suspended_days - DAYS_PER_WEEK)
	_school_week()
	room_done = Gym.finish_build(gym, week)  # A room built this week opens on Monday (D442).
	lad_news = []
	var out: Dictionary = {}
	if not gym.is_empty() and int(date(0, week).month) != int(date(0, week - 1).month):
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([career_seed, week, "gym members"])  # Its own dice: nothing else the career rolls moves.
		refresh_repute()
		out = Gym.month(gym, GymRepute.fame(gym), dice)  # Members by the gym's name (D446).
		gym_money += int(out.net)
		out.week = week
		gym_last_month = out.duplicate()
		if gym_money < 0:  # A month started behind on the rent: talked about (D446).
			GymRepute.mark(gym, week, -GymRepute.BEHIND_ON_RENT, "rent")
		if _world != null:  # The gym's lads come and go (D444), from the world as it stands.
			var lad_dice := RandomNumberGenerator.new()
			lad_dice.seed = hash([career_seed, week, "gym lads"])
			lad_news = Lads.month(_world, gym, week, lad_dice)
	coach_week = Staff.pay_week(gym, gym_money)  # Monday's wages, after the month's dues are in (D443).
	gym_money -= int(coach_week.paid)
	for coach: Dictionary in coach_week.get("left", []):  # A coach who walked out unpaid (D446).
		GymRepute.mark(gym, week, -GymRepute.COACH_WALKED, "walked")
	if not Stable.fighters(gym).is_empty():  # Your stable's week in the world, and its month (D445).
		world()
		if int(date(0, week).month) != int(date(0, week - 1).month):
			var month_news: Array = Stable.month(_world, gym, week, gym_money)
			for n: Dictionary in month_news:
				if String(n.get("kind", "")) == STABLE_LEFT and not bool(n.get("retired", false)):
					GymRepute.mark(gym, week, -GymRepute.MAN_LEFT, "left")  # A man who left unhappy (D446).
			stable_news.append_array(month_news)
		_stable_fights()
	_repute_week()
	return out


## The gym's name (GymRepute, D446) worked out again and kept on the gym: his fights, your stable's and the trouble,
## the ranked men and belts now, the rooms and coaches. Read only on the world (it never moves it on). Returns the score.
func refresh_repute() -> float:
	if gym.is_empty():
		return 0.0
	return GymRepute.work_out(gym, week, _his_repute(), _standing_repute())


## His own fights for the gym's name, faded (GymRepute.fight_points): a pro fight by the promotion whose card it was.
func _his_repute() -> float:
	var out: float = 0.0
	for e: Dictionary in fights:
		var pro_fight: bool = bool(e.get("pro", false))
		var rank: int = -1
		if pro_fight and _world != null:
			var on: String = String(e.get("card", {}).get("promotion", "")) if e.get("card") is Dictionary else ""
			rank = int(Promotions.by_id(_world, on).get("rank", -1)) if on != "" else -1
		var title: bool = String(e.get("title", "")) != "" and String(e.get("result", "")) == "win"
		out += GymRepute.fight_points(String(e.get("result", "")), String(e.get("method", "")), pro_fight, rank, title) \
			* GymRepute.fade(int(e.get("week", week)), week)
	return out


## The men fighting for the gym now (D446): RANKED for each ranked man and CHAMPION for each belt, by his promotion.
func _standing_repute() -> float:
	if _world == null:
		return 0.0
	var out: float = 0.0
	var ids: Array[String] = []
	if pro:
		ids.append(FIGHTER_ID)
	for e: Dictionary in Stable.fighters(gym):
		ids.append(String(e.get("id", "")))
	for id: String in ids:
		var m: Dictionary = _world.him if id == FIGHTER_ID else _world.man(id)
		var rank: int = int(Promotions.of(_world, m).get("rank", Promotions.REGIONAL))
		var share: float = GymRepute.PROMOTION_SHARE[clampi(rank, 0, GymRepute.PROMOTION_SHARE.size() - 1)]
		if Rankings.rank_of(_world, id) > 0:
			out += GymRepute.RANKED * share
		if Titles.held_by(_world, id) != "":
			out += GymRepute.CHAMPION * share
	return out


## The week's look at the gym's name: worked out again, and news when it's moved a level since last week (none the
## first time, for a career saved before D446).
func _repute_week() -> void:
	if gym.is_empty():
		return
	var now: int = GymRepute.level_of(refresh_repute())
	if gym.has("repute_level") and now != int(gym.repute_level):
		gym_news.append({ "kind": GYM_NAME, "level": now, "up": now > int(gym.repute_level) })
	gym.repute_level = now


## Your stable's fights at the start of a week (D445's second piece, D450): a fight nobody opened last week decided by
## the quick result, new offers in, and this week's fight nights on the news (offers and fight nights stop Advance).
func _stable_fights() -> void:
	for e: Dictionary in Stable.fighters(gym).duplicate():
		var id: String = String(e.get("id", ""))
		_catch_up_stable_camp(id, week - 1)  # A camp week you didn't run runs on the plan you left (D451).
		if int(Stable.booking(e).get("week", -1)) == week - 1 and not stable_cleared(id):
			_call_off_stable_fight(id, week - 1)
			continue
		var done: Dictionary = Stable.quick(_world, gym, id, week - 1, hash([career_seed, id, week, "stable quick"]))
		if not done.is_empty():
			gym_money += int(done.cut)
			stable_news.append_array(done.news)
	stable_news.append_array(Stable.make_offers(_world, gym, week, _held()))
	for d: Dictionary in Stable.due(gym, week):
		stable_news.append({ "kind": STABLE_FIGHT_NIGHT, "name": String(d.entry.get("name", "")),
			"opponent": String(_world.man(String(d.booking.opponent)).get("name", "")) })


## A stable man's fight this week, for the fight screen (D445): { red (his profile), blue (the other man's), ruleset,
## card, label }, or {} when he has none this week.
func stable_fight(id: String) -> Dictionary:
	var w: World = world()
	for d: Dictionary in Stable.due(gym, week):
		if String(d.id) != id:
			continue
		var red: Dictionary = w.profile(id, week)
		if not Stable.camp_of(d.entry).is_empty():
			# His camp (D451): fight week runs on the plan you left if you haven't run it, and he fights as it leaves him.
			_catch_up_stable_camp(id, week)
			if not stable_cleared(id):
				_call_off_stable_fight(id, week)
				return {}
			red = stable_camp(id).fight_profile()
			red.id = id + "_camp"
		var blue: Dictionary = w.profile(String(d.booking.opponent), week)
		if red.is_empty() or blue.is_empty():
			return {}
		return { "red": red, "blue": blue, "ruleset": String(d.booking.get("ruleset", Matchmaker.PRO_RULES)),
			"card": String(d.booking.get("card", "")), "label": "%s vs %s" % [String(red.name), String(blue.name)] }
	return {}


## A stable man's fight played or simmed on the fight screen (D445): onto the world, the gym's cut in, the news.
## `result` is his (win, loss or draw). Returns the news's words ([] when he had no fight this week).
func finish_stable_fight(id: String, result: String, method: String, round: int, fight_seed: int) -> Array[String]:
	var out: Array[String] = []
	if Stable.due(gym, week).filter(func(d: Dictionary) -> bool: return String(d.id) == id).is_empty():
		return out
	var done: Dictionary = Stable.settle(world(), gym, id, result, method, round, fight_seed)
	_stable_camps.erase(id)
	if done.is_empty():
		return out
	gym_money += int(done.cut)
	for n: Dictionary in done.news:
		out.append(Stable.news_text(n))
	stable_news.append_array(done.news)
	refresh_repute()  # The gym's name (D446).
	return out


## Turns a stable man's booked fight down (D445): he waits Stable.TURN_DOWN_WEEKS for the next, and his camp's over
## (an injury from it keeps him out). False when none.
func turn_down_stable_fight(id: String) -> bool:
	var e: Dictionary = Stable.entry(gym, id)
	if Stable.booking(e).is_empty():
		return false
	Stable.end_camp(world().man(id), e, week)
	_stable_camps.erase(id)
	return Stable.turn_down(gym, id, week)


## A stable man's camp for his booked fight (D451): his TrainingCamp, made the first time it's opened from the world
## man as he is (and kept on his stable entry), with your gym's rooms and your specialty. null when he isn't booked for
## this week or later.
func stable_camp(id: String) -> TrainingCamp:
	var e: Dictionary = Stable.entry(gym, id)
	if e.is_empty() or not Stable.can_camp(e, week):
		return null
	return _camp_for(id, e)


func _camp_for(id: String, e: Dictionary) -> TrainingCamp:
	var c: Dictionary = Stable.camp_of(e)
	if not c.is_empty() and _stable_camps.has(id):
		return _stable_camps[id]
	var p: Dictionary = world().profile(id, week)
	if p.is_empty():
		return null
	var t := TrainingCamp.new(p, hash([career_seed, id, int(Stable.booking(e).get("week", 0)), "stable camp"]), _library)
	t.gym = gym
	t.coach_specialty = coach_specialty
	if c.is_empty():
		t.start_camp()
		e.camp = { "snap": t.snapshot(), "plan": {}, "ran": -1, "report": {} }
	else:
		t.restore(c.get("snap", {}))
	_stable_camps[id] = t
	return t


## His camp's week ran on the planner (D451): what it did goes onto the world man and into the save.
func stable_camp_week(id: String, report: Dictionary) -> void:
	_saved_camp_week(id, week, report)


## The week on his planner, kept for a week you don't run by hand (D451).
func set_stable_camp_plan(id: String, plan: Dictionary) -> void:
	var c: Dictionary = Stable.camp_of(Stable.entry(gym, id))
	if not c.is_empty():
		c.plan = plan.duplicate(true)


## Whether he ran this week of his camp already (D451).
func stable_camp_ran(id: String) -> bool:
	return int(Stable.camp_of(Stable.entry(gym, id)).get("ran", -1)) == week


## Whether the doctor clears him for his fight (D451): true without a camp, else his camp's fight night says.
func stable_cleared(id: String) -> bool:
	var e: Dictionary = Stable.entry(gym, id)
	if Stable.camp_of(e).is_empty():
		return true
	var t: TrainingCamp = _camp_for(id, e)
	return t == null or t.fight_night().doctor != TrainingCamp.NOT_CLEARED


## Runs `on`'s week of his camp on the plan left on his planner when it hasn't been run (D451).
func _catch_up_stable_camp(id: String, on: int) -> void:
	var e: Dictionary = Stable.entry(gym, id)
	var c: Dictionary = Stable.camp_of(e)
	var b: Dictionary = Stable.booking(e)
	if c.is_empty() or b.is_empty() or int(c.get("ran", -1)) >= on or int(b.week) < on:
		return
	var t: TrainingCamp = _camp_for(id, e)
	if t == null:
		return
	var plan: Dictionary = c.plan if c.get("plan") is Dictionary and not (c.plan as Dictionary).is_empty() \
		else _library.plan(Stable.CAMP_PLAN)
	_saved_camp_week(id, on, t.run_plan(plan, {}, int(b.week) == on))


func _saved_camp_week(id: String, on: int, report: Dictionary) -> void:
	var e: Dictionary = Stable.entry(gym, id)
	var c: Dictionary = Stable.camp_of(e)
	var t: TrainingCamp = _stable_camps.get(id)
	if c.is_empty() or t == null:
		return
	Stable.add_gains(world().man(id), c.get("snap", {}).get("stats", {}), t.stats)
	c.snap = t.snapshot()
	c.ran = on
	c.report = report.duplicate(true)


## His fight's off: the doctor won't clear him after his camp (D451). The news says so; he waits as if turned down.
func _call_off_stable_fight(id: String, on: int) -> void:
	var e: Dictionary = Stable.entry(gym, id)
	var b: Dictionary = Stable.booking(e)
	stable_news.append({ "kind": STABLE_CALLED_OFF, "name": String(e.get("name", "")), "opponent": String(b.get("opponent_name", "")) })
	Stable.end_camp(world().man(id), e, on)
	_stable_camps.erase(id)
	Stable.turn_down(gym, id, on)


## Takes a stable man's offer at `index` (D450): he's booked for it. False when there's no such offer.
func take_stable_offer(id: String, index: int) -> bool:
	return Stable.take(gym, id, index)


## Turns down a stable man's offer at `index` (D450); his others stay. False when there's no such offer.
func decline_stable_offer(id: String, index: int) -> bool:
	return Stable.decline(gym, id, index)


## Builds the next level of a room at your gym (D442) with the gym's money: "" when it's started, else why not
## (Gym.cant_build). The room is shut until it's done.
func build_room(id: String) -> String:
	var why: String = Gym.cant_build(gym, id, gym_money)
	if why == "":
		gym_money -= Gym.start_build(gym, id, week)
	return why


## Tears a room down (D442): shut a week, then gone, a quarter of what it cost back now. "" or why not.
func tear_down_room(id: String) -> String:
	var why: String = Gym.cant_tear_down(gym, id)
	if why == "":
		gym_money += Gym.start_tear_down(gym, id, week)
	return why


## The gym's lads (D444), the first two walking in the first time they're asked for. Each is Lads.snapshot.
func gym_lads() -> Array:
	_first_lads()
	return Lads.lads(gym)


## The men you could sign this week (Stable.prospects, D445): the gym's lads, then his country's best local men.
func stable_prospects() -> Array:
	_first_lads()
	return Stable.prospects(world(), gym, week)


## Offers the world's man `id` a place in your stable (D445): "" when he signs, else why not. Whether he says yes is
## rolled from the career's seed, the man and the week, so asking again the same week can't change it.
func sign_fighter(id: String, focus_id: String = Stable.DEFAULT_FOCUS) -> String:
	var w: World = world()
	var m: Dictionary = w.man(id)
	if m.is_empty():
		return "Nobody by that name"
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([career_seed, id, week, "sign"])
	var why: String = Stable.offer(w, gym, m, week, dice.randf(), focus_id)
	if why == "":
		stable_news.append({ "kind": STABLE_SIGNED, "name": String(m.get("name", "")) })
	return why


## Lets a man in your stable go (D445): the entry, or {} when he wasn't there.
func release_fighter(id: String) -> Dictionary:
	return Stable.release(gym, id)


## Sets what a man in your stable trains (data/enums/stable_focus.json, D445): false when he isn't signed.
func set_stable_focus(id: String, focus_id: String) -> bool:
	return Stable.set_focus(gym, id, focus_id)


func _first_lads() -> void:
	if gym.is_empty() or gym.has("lads"):
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([career_seed, "first lads"])
	Lads.first_lads(world(), gym, week, dice)


## Who's looking for coaching work at your gym this month (Staff.looking, D443): made the first time it's asked for in a
## month and kept on the gym (`looking`, `looking_at`) until the month turns.
func coaches_looking() -> Array:
	if gym.is_empty():
		return []
	var key: int = Staff.month_key(date())
	if int(gym.get("looking_at", -1)) != key or not gym.get("looking") is Array:
		gym.looking = Staff.looking(world(), gym, career_seed, key, week)
		gym.looking_at = key
	return gym.looking


## Hires the coach at `index` of this month's list (D443): his first wage is paid next Monday. "" or why not.
func hire_coach(index: int) -> String:
	coaches_looking()
	return Staff.hire(gym, index, week)


## Lets the coach in this role go (D443). Returns him ({} for nobody).
func let_go_coach(role_id: String) -> Dictionary:
	return Staff.let_go(gym, role_id)


## Hands the new week's school slots (School.taken, D314) to his TrainingCamp, so the hub's weeks and a fight camp's
## both lose them.
func _school_week() -> void:
	trainee.taken = School.taken(self)


## Dice for something outside the career's own dice, such as a fight: the same career always hands out the same seeds.
func next_seed() -> int:
	return _dice.randi()


## The date of a day this week (0 = Monday … 6 = Sunday), or of week `of_week`: { year, month, day, weekday }.
func date(day_of_week: int = 0, of_week: int = -1) -> Dictionary:
	var w: int = week if of_week < 0 else of_week
	var ymd: Array[int] = civil_from_days(first_monday + w * DAYS_PER_WEEK + day_of_week)
	return { "year": ymd[0], "month": ymd[1], "day": ymd[2], "weekday": WEEKDAYS[day_of_week] }


## The year of any week, before the calendar's first one too (date() takes a negative week as this week): a belt won
## before the history began (D358).
func year_of(of_week: int) -> int:
	return civil_from_days(first_monday + of_week * DAYS_PER_WEEK)[0]


## "Mon 4 Jan 2027" (this week, or week `of_week`).
func date_text(day_of_week: int = 0, of_week: int = -1) -> String:
	var d: Dictionary = date(day_of_week, of_week)
	return "%s %d %s %d" % [d.weekday, d.day, MONTHS[d.month - 1], d.year]


## "Mon 11 Jan": a week's Monday without the year, for the calendar.
func short_date(of_week: int, day_of_week: int = 0) -> String:
	var d: Dictionary = date(day_of_week, of_week)
	return "%s %d %s" % [d.weekday, d.day, MONTHS[d.month - 1]]


## Someone he's fought or is booked to fight (a fighter@1 profile with its own id).
func add_opponent(profile_in: Dictionary) -> void:
	opponents[String(profile_in.id)] = profile_in.duplicate(true)


## A finished fight, onto his record. `entry` needs `result` (one of RESULTS) and `opponent` (an id in `opponents`);
## everything else is kept as given (docs/09 career@1: method, round, time, ruleset, purse). It's dated this week,
## and counts as pro if he's pro now unless `entry` says.
func add_fight(entry: Dictionary) -> void:
	assert(String(entry.get("result", "")) in RESULTS, "a fight's result is one of %s" % [RESULTS])
	var e: Dictionary = entry.duplicate(true)
	e.week = week
	e.pro = bool(e.get("pro", pro))
	fights.append(e)
	refresh_repute()  # The gym's name (D446).


## His wins, losses, draws and no contests, pro or amateur: { win, loss, draw, no_contest }.
func record(pro_fights: bool) -> Dictionary:
	var out := { "win": 0, "loss": 0, "draw": 0, "no_contest": 0 }
	for e: Dictionary in fights:
		if bool(e.get("pro", false)) == pro_fights:
			out[String(e.result)] += 1
	return out


## The record as it's written: wins-losses-draws, "5-1-0", with no contests after it when there are any ("5-1-0, 1 NC").
func record_text(pro_fights: bool) -> String:
	var r: Dictionary = record(pro_fights)
	var text: String = "%d-%d-%d" % [r.win, r.loss, r.draw]
	if r.no_contest > 0:
		text += ", %d NC" % r.no_contest
	return text


## What the load screen shows for this career.
func summary() -> Dictionary:
	return {
		"name": fighter_name(), "nickname": String(about.get("nickname", "")), "coach": coach_name,
		"coach_specialty": coach_specialty,
		"hometown": String(about.get("hometown", "")), "country": String(about.get("country", "")),
		"background": String(about.get("background", "")),
		"age": age(), "date": date_text(), "week": week, "pro": pro,
		"amateur_record": record_text(false), "pro_record": record_text(true),
		"division": division, "belt": _belt_held(), "portrait": _portrait_summary(),
	}


## The belt he holds by name ("the IML welterweight title"), or "" (D434's load screen). Read from the world as it
## stands: a summary never moves the world on.
func _belt_held() -> String:
	if _world == null or not pro:
		return ""
	var belt: String = Titles.held_by(_world, FIGHTER_ID)
	return Titles.title_name(_world, belt) if belt != "" else ""


## Where he stands, for the result's "what it means" panel (D436): his record on the side he fights on, his place in
## his promotion's rankings (0 unranked), the belt he holds by name and his money. Read only: it never moves the world on.
func standing() -> Dictionary:
	var out: Dictionary = { "record": record_text(pro), "pro": pro, "rank": 0, "belt": "", "money": money }
	if _world != null and pro:
		out.rank = Rankings.rank_of(_world, FIGHTER_ID)
		out.belt = _belt_held()
		out.promotion = String(Promotions.by_id(_world, String(_world.him.get("promotion", ""))).get("name", ""))
	return out


## What the load screen needs to draw him (D434): his look, frame and stance.
func _portrait_summary() -> Dictionary:
	var him: Dictionary = profile()
	return { "look": him.get("look", {}), "frame": him.get("frame", {}), "stance": String(him.get("stance", "orthodox")) }


## The whole career as plain data for a save file (docs/09 career@1). Seeds and dice are text: a 64-bit number
## doesn't survive a JSON number.
func to_dict() -> Dictionary:
	return {
		"schema": SCHEMA, "version": VERSION,
		"seed": str(career_seed), "dice": str(_dice.state),
		"coach": { "name": coach_name, "background": coach_background, "specialty": coach_specialty },
		"fighter": fighter.duplicate(true), "about": about.duplicate(true), "childhood": childhood.duplicate(true),
		"gym": gym.duplicate(true), "gym_money": gym_money, "gym_last_month": gym_last_month.duplicate(),
		"trainee": trainee.snapshot(),
		"calendar": { "first_monday": first_monday, "week": week, "start_week": start_week },
		"suspended_days": suspended_days, "money": money, "pro": pro, "week_plan": week_plan,
		"worn_last_week": worn_last_week, "camp_news": camp_news.duplicate(true), "next_offers_week": next_offers_week,
		"next_tournament_week": next_tournament_week, "medals": medals.duplicate(true), "story": story.duplicate(true), "division": division,
		"tutorial": tutorial, "tips_seen": tips_seen.duplicate(), "scouting": scouting.duplicate(true),
		"rules": { "slots": rule_slots.duplicate(), "drills": drills.duplicate(true) },
		"fights": fights.duplicate(true), "opponents": opponents.duplicate(true),
		"world": _world.to_dict() if _world != null else _world_data.duplicate(true),
		"booked": booked.duplicate(true), "offers": offers.duplicate(true),
		"summary": summary(),
	}


## A career back from to_dict() (after a trip through a JSON file, so whole numbers may come back as floats).
## null when the data isn't a career this game can read; load_error says why.
static func from_dict(data: Dictionary, library: TrainingLibrary = null) -> Career:
	var d: Dictionary = migrate(data)
	if d.is_empty():
		return null
	for key: String in ["fighter", "trainee", "calendar"]:
		if not d.get(key) is Dictionary:
			load_error = "the save has no %s" % key
			return null
	var c := Career.new()
	c._library = library if library != null else TrainingLibrary.shared()
	c.career_seed = String(d.get("seed", "0")).to_int()
	c._dice.seed = c.career_seed
	c._dice.state = String(d.get("dice", "0")).to_int()
	c.coach_name = String(d.get("coach", {}).get("name", ""))
	c.coach_background = String(d.get("coach", {}).get("background", ""))
	c.coach_specialty = String(d.get("coach", {}).get("specialty", ""))
	c.fighter = d.fighter.duplicate(true)
	for key in ABOUT_KEYS:
		c.about[key] = String(d.get("about", {}).get(key, ""))
	var look: Variant = d.get("about", {}).get("look")
	if look is Dictionary and FighterLook.check(look) == "":
		c.about.look = (look as Dictionary).duplicate()
		c.about.look.skin = int(c.about.look.skin)
	c.childhood = d.get("childhood", {}).duplicate(true) if d.get("childhood") is Dictionary else {}
	for person: Variant in c.childhood.get("people", []):
		if person is Dictionary:
			person.age = int(person.get("age", 0))
	c.first_monday = int(d.calendar.get("first_monday", 0))
	c.week = int(d.calendar.get("week", 0))
	c.start_week = int(d.calendar.get("start_week", 0))
	c.suspended_days = int(d.get("suspended_days", 0))
	c.money = int(d.get("money", 0))
	c.pro = bool(d.get("pro", false))
	c.week_plan = String(d.get("week_plan", BETWEEN_PLAN))
	c.worn_last_week = bool(d.get("worn_last_week", false))
	for e: Variant in (d.camp_news if d.get("camp_news") is Array else []):
		if e is Dictionary and e.has("kind"):
			var kept: Dictionary = (e as Dictionary).duplicate()
			for key: String in kept:
				if kept[key] is float:
					kept[key] = int(kept[key])  # Weeks, ages and dollars are whole.
			c.camp_news.append(kept)
	c.next_offers_week = int(d.get("next_offers_week", c.week + 1))
	c.next_tournament_week = int(d.get("next_tournament_week", c.week + Tournament.FIRST_WEEK))
	c.tutorial = bool(d.get("tutorial", false))
	c.division = String(d.get("division", ""))
	if c.pro and c.division == "":
		c.division = c.natural_division()  # A pro saved before D351: his natural division.
	for id: Variant in d.get("tips_seen", []):
		c.tips_seen.append(String(id))
	c.story = d.story.duplicate(true) if d.get("story") is Dictionary else {}
	if c.story.has("next"):
		c.story.next = int(c.story.next)
	for t: Variant in c.story.get("told", []):
		if t is Dictionary:
			t.week = int(t.get("week", 0))
	c.medals = d.get("medals", []).duplicate(true) if d.get("medals") is Array else []
	for m: Variant in c.medals:
		if m is Dictionary:
			m.week = int(m.get("week", 0))
			m.size = int(m.get("size", 0))
	c.fights = d.get("fights", []).duplicate(true)
	c.opponents = d.get("opponents", {}).duplicate(true)
	c.scouting = d.get("scouting", {}).duplicate(true) if d.get("scouting") is Dictionary else {}
	for id: String in c.scouting.keys():
		var entry: Dictionary = c.scouting[id] if c.scouting[id] is Dictionary else {}
		c.scouting[id] = { "known": float(entry.get("known", 0.0)), "tells": (entry.get("tells", []) as Array).duplicate() if entry.get("tells") is Array else [] }
	var rules: Dictionary = d.get("rules", {}) if d.get("rules") is Dictionary else {}
	if rules.get("slots") is Array and (rules.slots as Array).size() == c.rule_slots.size():
		for i in c.rule_slots.size():
			c.rule_slots[i] = String(rules.slots[i]) if RuleLibrary.shared().has(String(rules.slots[i])) else ""
	var drilled: Dictionary = rules.get("drills", {}) if rules.get("drills") is Dictionary else {}
	for id: String in drilled:
		if drilled[id] is Dictionary:
			c.drills[id] = { "drilled": float(drilled[id].get("drilled", 0.0)), "best": float(drilled[id].get("best", 0.0)),
				"week": int(drilled[id].get("week", 0)) }
	c._world_data = d.get("world", {}).duplicate(true) if d.get("world") is Dictionary else {}
	c.booked = d.get("booked", {}).duplicate(true)
	if c.booked.get("tournament") is Dictionary:
		for key: String in ["size", "stage", "suspension"]:
			c.booked.tournament[key] = int(c.booked.tournament.get(key, 0))
	c.offers = d.get("offers", []).duplicate(true)
	c.gym = d.get("gym", {}).duplicate(true) if d.get("gym") is Dictionary else {}
	for key: String in ["fee", "dues", "members", "members_start", "rent", "levels_start"]:
		if c.gym.has(key):
			c.gym[key] = int(c.gym[key])
	for key: String in ["rooms", "spent"]:  # Room levels and what each cost, whole numbers (D442).
		if c.gym.get(key) is Dictionary:
			for id: Variant in c.gym[key]:
				c.gym[key][id] = int(c.gym[key][id])
	if c.gym.get("building") is Dictionary:
		for key: String in ["level", "done"]:
			if c.gym.building.has(key):
				c.gym.building[key] = int(c.gym.building[key])
	for list: String in ["coaches", "looking"]:  # Coaches on staff and looking for work, their numbers whole (D443).
		if c.gym.get(list) is Array:
			for coach: Variant in c.gym[list]:
				if coach is Dictionary:
					for key: String in ["level", "age", "since", "unpaid"]:
						if (coach as Dictionary).has(key):
							coach[key] = int(coach[key])
	if c.gym.has("looking_at"):
		c.gym.looking_at = int(c.gym.looking_at)
	for list: String in ["lads", "stable"]:  # The gym's lads (D444) and your stable (D445).
		if c.gym.get(list) is Array:
			for lad: Variant in c.gym[list]:
				if lad is Dictionary:
					lad.since = int(lad.get("since", 0))
					lad.avg = float(lad.get("avg", 0.0))
					lad.born = float(lad.get("born", 0.0))
					if list == "stable":
						lad.unhappy = int(lad.get("unhappy", 0))
						for key: String in ["wait_until", "offers_until"]:
							if lad.has(key):
								lad[key] = int(lad[key])
						if lad.get("camp") is Dictionary:
							lad.camp.ran = int(lad.camp.get("ran", -1))
						if lad.get("offers") is Array:
							for o: Variant in lad.offers:
								if o is Dictionary and (o as Dictionary).has("week"):
									o.week = int(o.week)
						if lad.get("booked") is Dictionary and lad.booked.has("week"):
							lad.booked.week = int(lad.booked.week)
	if c.gym.get("asked") is Dictionary:
		for id: String in c.gym.asked:
			c.gym.asked[id] = int(c.gym.asked[id])
	var was_theirs: bool = not c.gym.is_empty() and not c.gym.has("place")
	c.gym = Gym.made_yours(c.gym)  # A save from before D441, when he paid a fee at someone else's: it's yours now.
	c.gym_money = int(d.get("gym_money", Gym.START_MONEY if was_theirs else 0))
	var last: Variant = d.get("gym_last_month", {})
	c.gym_last_month = {}
	if last is Dictionary:
		for key: String in last:
			c.gym_last_month[key] = int(last[key])
	c.trainee = TrainingCamp.new(c.fighter, 0, c._library)
	c.trainee.coach_specialty = c.coach_specialty
	c.trainee.gym = c.gym
	c.trainee.restore(d.trainee)
	if not (d.trainee as Dictionary).has("chin_max"):
		c._old_save_chin()
	c._school_week()
	return c


## A save from before D530, when his Chin only ever fell: the Chin he'd have if he'd grown into it (ChinLimit).
func _old_save_chin() -> void:
	var lost: float = 0.0
	for f: Variant in fights:
		if f is Dictionary:
			lost += float((f as Dictionary).get("chin_lost", 0.0))
	var now: Dictionary = ChinLimit.for_old_save(fighter, career_seed, trainee.stat("chin"), trainee.age_years, lost)
	trainee.chin_max = float(now.limit)
	trainee.stats["chin"] = float(now.chin)


## A save from an older version of the game, brought up to this one a version at a time. {} when it isn't a career
## save, or was saved by a newer game than this one (load_error says which).
static func migrate(data: Dictionary) -> Dictionary:
	load_error = ""
	if String(data.get("schema", "")) != SCHEMA:
		load_error = "not a career save"
		return {}
	var version: int = int(data.get("version", 0))
	if version > VERSION:
		load_error = "saved by a newer version of the game (save version %d; this one reads up to %d)" % [version, VERSION]
		return {}
	if version < 1:
		load_error = "the save has no version"
		return {}
	var out: Dictionary = data.duplicate(true)
	# Each new version adds its step here, oldest first, e.g.:
	# if version == 1:
	#     out = _version_1_to_2(out)
	#     version = 2
	out.version = VERSION
	return out


## Days since 1 Jan 1970 for a date (proleptic Gregorian; Howard Hinnant's days_from_civil). Plain arithmetic, so the
## calendar needs no clock.
@warning_ignore("integer_division")
static func days_from_civil(year: int, month: int, day: int) -> int:
	var y: int = year - (1 if month <= 2 else 0)
	var era: int = (y if y >= 0 else y - 399) / 400
	var yoe: int = y - era * 400
	var doy: int = (153 * (month + (-3 if month > 2 else 9)) + 2) / 5 + day - 1
	var doe: int = yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe - 719468


## [year, month, day] for days since 1 Jan 1970 (the other way round from days_from_civil).
@warning_ignore("integer_division")
static func civil_from_days(days: int) -> Array[int]:
	var z: int = days + 719468
	var era: int = (z if z >= 0 else z - 146096) / 146097
	var doe: int = z - era * 146097
	var yoe: int = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
	var doy: int = doe - (365 * yoe + yoe / 4 - yoe / 100)
	var mp: int = (5 * doy + 2) / 153
	var day: int = doy - (153 * mp + 2) / 5 + 1
	var month: int = mp + (3 if mp < 10 else -9)
	var out: Array[int] = [yoe + era * 400 + (1 if month <= 2 else 0), month, day]
	return out
