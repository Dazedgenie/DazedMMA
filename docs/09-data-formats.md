# 09 — Data Formats

> Issue #10. Status: **v1**. Validated automatically by `tests/data/test_data_files.gd`, so CI fails on bad content.

## 1. Decision: JSON, one file per item

| Option | For | Against |
|---|---|---|
| **JSON** ✅ | Plain text with readable diffs in PRs; easy for AI to write and review; editable in any editor; Python tools (balance reports) can read it; loads in the headless sim with no editor | No editor inspector; types are checked by our tests, not by Godot |
| Godot `.tres` resources | Inspector editing, typed fields | Noisy diffs, harder for AI to write correctly, ties content to Godot internals |

Rules:
- **One file per item** (`data/actions/body_kick.json`), so changes and merges stay small.
- `id` = file name = how other files refer to it. ids are `snake_case`; enum values (flags) are `UPPER_SNAKE`.
- Every file has `"schema": "<type>@<version>"`. When a format changes, bump the version and migrate old files (save files follow the same idea).
- **Units:** time in **milliseconds of fight time**, always a multiple of 100 (one tick, `FightClock.TICK_MS`). Probabilities `0.0–1.0`. Stats `0–100`.
- **Exports:** `*.json` is in the export preset's *non-resource files* filter (`include_filter="data/*.json"` in `export_presets.cfg`), or data wouldn't ship in builds; CI self-checks the exported game (D118).

## 2. Folder map

| Folder | Schema | What it is |
|---|---|---|
| `data/enums/` | `enum@1` | Fixed vocabularies: `flags` (state flags, `docs/01` §5), `stats` (attributes, `docs/02` §2), `gifts` and `flaws` (`docs/11` §4.3), `nicknames` (what *Roll* picks from on the new-career screen, D302), `coach_backgrounds` (who the head coach was before him: id → `{name, about}`, D311), `gym_cultures` (a gym's culture: id → `{name, about, skips, injury, sparring_xp}`, the shares it changes those by, D313), `gym_places` (the run-down places you can open in: id → `{name, about, members: [low, high], cap, floor, rooms}`, members at first, the most it holds, its floor squares and the rooms it comes with, D441, D442), `gym_rooms` (the rooms you can build at your gym: id → `{name, about, size (1–2 floor squares), kinds?: {session kind: XP share a level}, sessions?: {session id: XP share a level}, injury?: {session kind: share less a level}, night? (share less fatigue kept overnight a level), heals? (days more healing each Sunday a level), finds? (film study's habit chance a level), cap? (members a level)}`, D442, `docs/03` §14.2), `coach_roles` (the coaches you can hire: id → `{name, about, group? (a stats group), xp? (its XP share a level), cut? (share off the weight cut a level), styles (the data/styles whose retired men coach it), career (lines for a coach who never fought)}`, D443) and `coach_personalities` (id → `{name, about, xp? (more in his group), injury? (× injury odds), skips? (× skips)}`, D443, `docs/03` §14.3) and `stable_focus` (what a man in your stable trains: id → `{name, about, group? (the stats group he grows fastest in; none for all-round, which trains every stat), kind (the session kind whose rooms count for it)}`, D445, `docs/03` §14.5) |
| `data/actions/` | `action@2` | Everything a fighter can do: strikes, takedowns, defenses, ground moves |
| `data/positions/` | `position@2` | Standing, clinch and ground positions (`docs/01` §4) |
| `data/calls/` | `call@2` | Coach calls: now/read, intent/technique (`docs/01` §6, §22) |
| `data/gameplans/` | `gameplan@2` | The parts a corner builds a gameplan from (D320): approaches (Pressure, Counter, Range, Conserve), targets (Head, Body, Legs) and where to fight (Keep it standing, Clinch work, Take him down) (`docs/01` §6.0, §42) |
| `data/triggers/` | `trigger@1` | Building blocks for read calls and drilled rules ("opponent starts a kick") |
| `data/rules/` | `rule@2` | Drilled-rule presets: trigger → action (`docs/01` §6.0) |
| `data/rulesets/` | `ruleset@1` | Amateur/pro rules (`docs/08`) |
| `data/fighters/` | `fighter@1` | Fighter profiles: authored fighters, archetype templates and (later) generated fighters (D94) |
| `data/playtest/` | `playtest@1` | The playtest's fights in order (D118, `docs/playtests/`) |
| `data/tips/` | `tip@1` | The tutorial's tip cards, one per file (D316, `docs/03` §11.6) |
| `data/divisions/` | `division@1` | The six men's weight divisions, one per file (D56, D351, `docs/03` §12.1) |
| `data/ai/` | `move_worth@1` | `move_worth.json`: what every move is worth in every spot, learned from the fighters' own fights by `tools/move_worth.gd`. The fighter AI reads it (D511, `docs/01` §48.3) |
| `data/world/` | `matchups@1`, `promotions@1` | `matchups.json`: the quick result model's table for the world's other fights, every style against every style, made from the engine by `tools/matchups.gd` (D350, D353, `docs/03` §12.3). `promotions.json`: what each career's promotions are made from (D354, §12.4) |
| `data/sessions/` | `session@1` | Training sessions: drills, sparring, conditioning, rest (`docs/02` §3.5, D125) |
| `data/week_plans/` | `week_plan@1` | Week plans: a session in each of the 12 slots of a training week (`docs/02` §3.5) |
| `data/styles/` | `style@1` | Opponent style sheets: the recipe the world makes opponents of one style from, and the style's scouting card (D160, `docs/03` §7.1) |
| `data/backgrounds/` | `background@1` | Where a career's fighter comes from: the 12 backgrounds of `docs/02` §1.2 and the 16-year-old each makes (D302, `docs/03` §10.2) |
| `data/names/` | `names@1` | One country each: its cities (hometowns) and common first and last names, for new careers and generated fighters (D302, D57) |
| `data/gyms/` | `gym@1` | The five kinds of gym you can open: what each trains better and worse, what a member pays, names and the men you take one over from (D313, D441, `docs/03` §11.3, §14.1) |
| `data/cards/` | `cards@1` | Fight cards' names and venues: `local`, the amateur shows his offers are on (D314, `docs/03` §11.4); `open` and `championship`, the one-day tournaments (D315, §11.5) |
| `data/vignettes/` | `vignette@1` | His childhood scenes: one scene at age 8, 12 or 15, with three choices that make him who he is at 16 (D312, `docs/03` §11.2) |
| `data/stories/` | `story@1` | The story scenes between his amateur fights: what comes up, when it can, and three things you could do about it as his coach (D546, `docs/03` §11.8) |
| `data/injuries/` | `injury@1` | Named injuries: where each is, how long it heals, what it cuts until it has, the sessions and fights that cause it and its rare lasting dent (D406, `docs/03` §13.10) |
| `data/combos/` | `combo@1` | Combinations: a named run of moves a fighter has drilled, the 1-2, a jab into a low kick, a jab into a double leg (D133, D573, `docs/01` §31, §50.2) |

## 3. Schemas

### action@2 (example: `data/actions/body_kick.json`)
| Field | Type | Meaning |
|---|---|---|
| `name` | string | Display name |
| `category` | `strike` · `takedown` · `defense` · `movement` · `clinch` · `ground` · `submission` · `feint` | |
| `positions` | position ids | Where it can be used |
| `roles` (optional) | `neutral` · `top` · `bottom` (· `attacker` · `defender` in a submission, D126) | Which roles may use it there (get up: `bottom` or `neutral`, so the fighter on top can't). Left out = any role. A move that moves the fight (a takedown, clinch, ground move or submission, but not a tie-up) also needs a transition for that role in the position's file, so one move can work from different roles in different positions: the armbar lists `bottom` and `top`, and works from the bottom of full guard and the top of mount (D130) |
| `basic` (optional) | bool | `true` = every fighter knows it, whatever their `techniques` (sprawl, clinch entry and break, get up, scramble; the soccer kick and stomp, D141) |
| `ranges` | `long` · `mid` · `pocket` · `clinch` | Distance bands it works from |
| `phases_ms` | `{telegraph, windup, active, recovery}` | Commitment model timings (`docs/01` §5) |
| `stamina_cost` | number | Stamina spent |
| `flags_self` | `[{flag, from, to}]` | Flags the *user* carries during those phases (`ONE_LEG` from windup to recovery) |
| `stats` | `{offense: [stat], defense: [stat]}` | Attributes that decide the contest |
| `opportunities` | `[{opponent_flag \| own_flag, success_bonus, required?, ai_takes?, target?, damage_multiplier?, stops?}]` | Bonus when the *opponent* carries that flag; `required: true` = only possible then (catch-kick). `own_flag` instead: when the user carries it (get up with your back on the fence, +0.15; a negative bonus makes it harder); a required `own_flag` is only `HELD_ON_FENCE` (the spin-off and turning him, only from there, D220), `UNDERHOOK` (turning him needs one, D261) or `OVERHOOK` (stripping needs one of his underhooks on you, D261) or `HEAD_POSTED` (swatting the post needs one on you, D492). For strikes, when the opening is there: `target` sends it there instead (a knee into a shot goes to the head), `damage_multiplier` scales it, `stops: true` stops the opponent's move (`docs/01` §21.2). `ai_takes: true` (on a required opening, D128): the fighter AI takes it on its own when it reads it (the foot sweep on a lean); without it a move that needs an opening is only thrown on a call or a drilled rule (the catch-kick, D103) |
| `strike` / `takedown` / `defense` / `clinch` / `ground` | object | Category-specific: `{target, base_damage, open_stance?, push_m?, downed?, through_cover?, hands_down_ms?, backs_off_ms?, into_shots?}` · `{base_success, partial_within?, throw?, landing_damage?}` · `{against_categories?, against_strikes?, base_success, hidden_by?, block_share?, counter?, exposed?, not_with?, strike_bonus?}` or `{head_share}` · `{base_success, partial_within?}` · `{base_success, partial_within?}`. `into_strikes` (a `clinch` move's, optional, D574, `01` §50.3): `true` for a tie-up that steps into a strike: it reaches from mid range while the other man is throwing one (the clinch entry). `partial_within` (a chance, optional): a roll that misses the odds by less than this half works, and goes where the position's `partial` transition says (a scramble; half guard for a guard pass, D130). `ties_up_ms` (a `clinch` move's, optional, D129): when it works the fight stays put and the opponent's posture is broken for this long (`POSTURE_BROKEN`): the collar tie in the clinch (his head pulled down for knees, `01` §27). (The tie-up from the bottom used it too, D121, until D263 made it a ground grip held until he postures up.) Winning one also frees the winner's own posture. `drives_m` (a `clinch` move's, optional, D220, `01` §39): when it works the fight stays in the clinch and the opponent is walked straight back, 1.5 m a second, until his back is on the fence or this many metres are used up (the drive to the fence, 4). `turns` (a `clinch` move's, optional, D220): `true` when it works by turning the two round, so the other man's back is on the fence (the spin-off and turning him); if the clinch position has a transition for it, the fight then goes there (the spin-off comes away, to standing). `posts_ms` (a `clinch` move's that works on the feet too, optional, D490, `01` §47): when it works the fight stays where it is and his lead hand is on the other man's head this long (ms, a multiple of 100; the head post, 4000): `POSTING` on him, `HEAD_POSTED` on the other man, until it's swatted off, he circles off the fence or out of the pocket (on the feet) or off it (in the clinch, where it needs him held there), the fight goes somewhere else, or the time's up. `clears_post` (the same, optional, D492): `true` when it works by taking the other man's post off (swatting it off). `grip` (a `clinch` move's, optional, D261, `01` §40.3): `"inside"` swims an arm inside for an underhook (the pummel: on the side where the other man has the inside if he has one, else a free side), `"strip"` takes one of his underhooks off (that side back to hand fighting); the fight stays in the clinch. On a `ground` move (D263, `01` §40.11), the fight stays where it is: `"collar"` ties his head from underneath (the tie-up: `POSTURE_BROKEN`, no ground strikes), `"wrist"` holds one of his wrists (`WRIST_HELD`; both, `WRISTS_HELD`: no ground strikes), `"posture"` frees him from one (the collar tie first, then a wrist), `"half_inside"` takes the half-guard underhook (`UNDERHOOK`) from either side; (D264, `01` §40.12) `"frame"` sets a frame from underneath side control or mount (`FRAMED`), `"flatten"` takes it away from on top, `"two_on_one"` puts both hands on the choking arm with his back taken (`TWO_ON_ONE`), `"strip_hands"` takes them off. A ground grip he can't take now (one he has, nothing to strip, no frame to flatten) makes the move impossible (`missing`). `position_bonus` (a `ground` move's, optional, D331, `01` §43): `{position: bonus}`, added to its odds from those of its positions, named in the odds as *from side control* and so on (standing up: easy off the mount, side control, the back and the crucifix, harder out of the guard). `leaves_down_ms` (a `ground` move's, optional, D332): when it works and takes the man on top back to standing, the man underneath is left down (`DOWN`) this long (ms, a multiple of 100; standing up, 1000), not a knockdown: he can be followed back down, or under PRIDE rules kicked, and his `got_up` event carries `left_down`. `throw` (a takedown's, optional, D128, `01` §26): `true` for a throw or a trip, which a sprawl can't stop. `landing_damage` (a takedown's, optional): body damage when it lands, × (0.5 + Strength / 100), none where slams are banned (the hip throw, 8). `through_cover` (a strike's, optional, D270, `01` §41): the share of its head damage that gets through a cover-up instead of the cover-up's `head_share`, when that is less (the hammerfist, 0.8). `hands_down_ms` (a ground strike's, optional, D270): when it lands to the body his hands come down (`HANDS_LOW`) for this long (ms, a multiple of 100; the body punch and the knee from side control, 1000). `backs_off_ms` (a strike from the bottom's, optional, D271, `01` §45): when it lands clean to the head the man on top sits up away from it (`POSTURED_UP`) for this long (ms, a multiple of 100; the elbow 2000, the punch 1200), unless his posture is broken (the collar tie holds him down). `into_shots` (a strike's, optional, D182, `01` §46): `true` for a close strike that meets a shot: it reaches from mid range while the other man is shooting (a takedown that isn't a throw, in its wind-up or drive), and outside fighters throw it into a shot they read ahead of the sprawl (the knee). `open_stance` (a standing strike's, optional, D590, `01` §54): added to its odds when one man stands southpaw and the other orthodox (the cross +0.03, the jab −0.03; −0.2 to 0.2). `push_m` (metres, optional): a landed strike shoves the opponent back that far (the teep, 0.5). `downed` (a strike's or a ground move's, optional, D141, D142): `true` for a move at a knocked-down opponent (the soccer kick, the stomp; following him down to the ground); only these reach him while he's down, and each must be a standing move with `DOWN` as a required opening. Where a landed takedown takes the fight is in the position files. A `submission` move (D126, `01` §25) has `{base_success, partial_within?, start_danger, escape_to}`: `base_success` is the lock-in's base odds; `start_danger` (0–100) where the struggle's danger meter starts, before the stats' edge; `escape_to` where the defender goes on getting out: `back` (where it was locked from) or `scramble`; `ai_without_opening` (optional, D130) `true` when the fighter AI goes for it without waiting for an opening (the rear-naked choke: being on the back is the opening), or a list of the hold's positions where it does (the leg locks in a `scramble`, D132); `leg_lock` (optional, D132, `01` §30) `true` for a leg lock (counted in the harness, posed lying back); `step` (optional, D132) how far each beat of the struggle moves the danger, instead of the usual 20 (the heel hook's 30). A `movement` move (the stance shift) has none: it only takes time and stamina, and can be a tell. A `feint` move (D131, `01` §29) has `{base_success, bites_ms}`: the odds the opponent bites, rolled as its active phase starts, and how long he then carries `BIT_ON_FEINT` (ms, a multiple of 100). A takedown with nothing setting it up carries `BLIND_SHOT` (`01` §29.2), so its own penalty and the sprawl's bonus are ordinary opportunities (`own_flag`, `opponent_flag`). A `defense` move (D180, `01` §38) names what it stops: `against_categories` (moves of a category: the sprawl against takedowns) or `against_strikes` (strikes by id: the check against the leg and calf kicks, the slip against the jab, cross and overhand), rolled on `base_success` once if it's in its active phase as the move arrives; `hidden_by` (a strike defence's, optional, 0 or more): the striker's skill above 50 counts again at this weight (the check's 0.5: a good kicker hides his kicks); (D181, `01` §44, all optional) `block_share`: when it works the strike isn't avoided but blocked: it's rolled as usual and, if it lands, that share of its damage gets in, as a shot on the guard (`covered`, the referee doesn't count it; the high guard's 0.33); `counter`: `{ms, bonus, strikes?, name}`, when it works his strikes (only `strikes` if it names some) get `bonus` for `ms` (a multiple of 100), named `name` in the odds (the slip's 600 ms, +0.15, *off the slip*; the shoulder roll's +0.2 to the cross and overhand, *off the roll*); `exposed`: `{ms, bonus, name}`, when it works the other man's strikes get `bonus` for `ms` (leaning back: off balance, +0.15, *leaned back*); `not_with`: flags of his own that rule it out (`missing`; leaning back with `BACK_TO_CAGE`); `strike_bonus`: `{strike id: bonus}` added to its odds against one of its `against_strikes` (the overhand over the top of the roll, −0.25, *against the overhand*); or it's a cover-up, `{head_share}`: while its `COVERED` flag is on, that share of head damage gets through (0.5), and nothing is rolled |
| `requires_technique` | id or null | Needs this technique learned (`docs/02` §2.1) |

### position@2 (example: `standing.json`)
`name`, `phase` (`standing`/`clinch`/`ground`), `roles` (`neutral`, `top`/`bottom`, or `attacker`/`defender` in a submission), and per role:
`stamina_drain_per_s`, `control_score` (judging; since D130 a better position on top also scores the rise in it, `01` §28.3), `strike_damage_multiplier`.
`top_label` (optional, D130): how the feed and the screen say who's in the `top` role, if not "on top" (back control: "has the back").

`transitions`: how the fight leaves this position (`docs/01` §4.1). Each entry is
`{action, from_role, result?, to, roles: {actor, opponent}}`: when the fighter in `from_role` lands `action` here, the fight moves to
position `to`, with the actor and the opponent in those roles. `result` is `success` (the default), `partial`: where the move
goes when it only half works (`partial_within`, a scramble), or `failed`: where it goes when it doesn't work at all, for a move
that costs a position when it misses (a guillotine pulls the attacker onto their back, D126; a leg lock from underneath lets the top fighter into side control, D132), or `pressed`: where a shot at a man with his back on the fence goes when it half works and the shooter stays on him (the double leg into the clinch on the fence, D220, `01` §39). A submission's `success` takes the
fight to the `submission` position (roles `attacker` and `defender`), where the struggle runs (`01` §25). Example from `standing.json`:
`{ "action": "double_leg", "from_role": "neutral", "to": "full_guard", "roles": { "actor": "top", "opponent": "bottom" } }`.
An action with no entry doesn't move the fight. The validator checks that the action exists and can be used here, `from_role`
is one of this position's roles (and one the action allows), `to` exists and has both roles, and no action/role/result is listed twice.
Loaded by `PositionLibrary` (`sim/fight/position_library.gd`).

Versions: position@2 added `transitions`; action@2 moved a takedown's `on_success` into them (no saved data needed migrating).

### call@2 (examples: `takedown.json` attempt, `pressure.json` focus, `catch_the_kick.json` read)
`name` (as shouted, "Takedown!"), `kind` (`now`/`read`), `tier` (`intent`/`technique`), `parent` (intent call it unlocks under),
`hotkey` (a digit 0–9, a capital letter the fight screen doesn't already use (Q, E, F, P, T and M are taken: Cut the cage! is "R", D230; Hand fight! "H", D265; Post and dig! "B", D496), or null; two calls may share a digit only if their `positions` never overlap, e.g. 1 for Pressure! standing and Ground and pound! in full guard, D121, or if one of them has `opponent_hurt` and the other doesn't: it takes the key over while it works, 1 for Finish him! over Pressure!, D481), `voice_cost`, `positions` (where it can be acted on), `roles` (optional:
`neutral`/`top`/`bottom`), `positions_by_role` (optional, D271: `{role: [positions]}`, fewer of its `positions` for one of its roles; *Ground and pound!* is heard underneath only in the guard and half guard, where there are strikes from the bottom), `opponent_hurt` (optional, a health from 0 to 1: the call only works while the opponent is rocked or his health is at or under it; *Finish him!*'s 0.5, D480, `docs/01` §22.13), `actions`, `requires_technique` (an action id the fighter must know, or null), `then` (optional, an attempt's: action ids
tried straight after the first move is over, the first that would work; *Feint!* feints, then shoots or ties up off it, D131, `docs/01` §29.3a).
A now call is one of two kinds (`docs/01` §22.2):
- an **attempt**: `actions` lists the moves to try, in order (the first that would work right now is used), and no `focus`;
- a **focus**: `actions` is empty and `focus: {duration_ms, leanings, weights, read_bonus, sprawl_bonus, cover_bonus, struggle, struggle_stamina, hunt, cut, grip_bonus, bottom_strikes, lead_rate, guard_drop}` says how the fighter
  fights for that long: `leanings` adds points to Pace/Range/Base/Risk (−100 to 100), `weights` multiplies the AI's weight for
  an action id or category (0–10), `read_bonus` adds to the chance to read the opponent's moves of a category (0–1),
  `sprawl_bonus` to the chance to sprawl on a shot (0–1), `cover_bonus` to a rocked fighter's chance to cover up (0–1: Survive!'s 1 makes him, D180), `struggle` to their side's chance to win each beat of a submission (0–0.5: Finish it! for the attacker, Defend the sub! for the defender, D126) `struggle_stamina` the extra stamina each beat costs them, and `hunt: {rate}` sends the fighter on top after a hold for that long (*Go for the finish!*, D200, `docs/01` §25.7): `rate` is his chance a free tick (above 0, up to 1) to go for it or for a position that has one; only for a call with `roles: ["top"]`. `cut` (0–1, *Cut the cage!*, D230) has them cut the cage off at least that hard, from anywhere in the cage, without circling (`01` §20.5). `grip_bonus` (0–0.5, *Hand fight!*, D265, `01` §40.13): added to the odds of every grip move he goes for (a move whose `clinch` or `ground` block has a `grip`). `bottom_strikes` (1–10, *Ground and pound!* from underneath, D271, `01` §45): the AI's weight for strikes from his back is multiplied by it; only on a call heard by the man underneath (`roles` has `bottom`). `lead_rate` (1–4, *Finish him!*, D480) multiplies how often he leads with something of his own; `guard_drop` (0–0.5) takes that share off his Striking defense while the focus is on (`01` §22.13). All optional except `duration_ms`.

A read call has `actions` (what the fighter reacts with) and `read: {trigger, duration_ms, attention_cost}`: primed for
`duration_ms`, it reacts to the trigger once; while primed, Striking and Takedown defense drop by `attention_cost` (0–0.5).
A read call with `combo: true` (*Fire back!*, D133, `docs/01` §31.4) reacts with the fighter's first combination (their
profile's `combos`, in order) whose first move works from there, thrown as a whole; its `actions` are single strikes it falls
back on for a fighter with no combination that works.
Loaded by `CallLibrary` (`sim/fight/call_library.gd`). call@2 replaced call@1's `priority_boost` with the attempt/focus split
(an accepted call claims the choice outright, `docs/01` §19); the two call@1 files were migrated.

### combo@1 (examples: `one_two.json`, `jab_leg_kick.json`, `one_two_body_kick.json`)
`name` (as the feed says it, "1-2-3"), `moves` (two or more action ids, in order). Each is a strike thrown standing, except
that the last may be a takedown that needs no opening (the double leg) or `clinch_entry` (D573, `docs/01` §50.2). A fighter
throws the ones in their profile's `combos` (D133, `docs/01` §31). Loaded by `ComboLibrary` (`sim/fight/combo_library.gd`).

### gameplan@2 (examples: `pressure.json`, `legs.json`, `wrestle_heavy.json`)
One part of a gameplan (D320, `docs/01` §42). `name`, `part` (`approach`, `target` or `where`: which picker it's in),
`order` (its place in that picker), `summary` (what it tells the fighter, one line), `leanings` (points added to
Pace/Range/Base/Risk for the fight, −100 to 100; a built plan stops at ±70, D321), `weights` (action id or category →
multiplier, 0–10), and optional `targets` (`head`/`body`/`legs` → multiplier for strikes landing there, 0–10). A target
part has `targets` and no leanings, so it can't be a camp week's instruction. Loaded by `Gameplan.compose`
(`sim/fight/gameplan.gd`); `Gameplan.load_id` loads one part alone (tests, the camp's instruction).
gameplan@1 had no `part`, `order` or `summary`; Wrestle-heavy became the *Take him down* part of where to fight (same id).

### trigger@1 (examples: `opp_kick_starts.json`, `own_jab_blocked.json`)
`name`, `type` (`event`/`state`/`threshold`), `event` (for event triggers: a fight event type such as `action_phase`,
`strike_landed`, `strike_missed`, `grapple_won`, `grapple_stopped`, `position_changed`, `rocked`, `range_changed`), `match` (e.g. `{actor: "opponent", action_ids: ["body_kick"], phase: "telegraph"}`).
An event trigger matches one event as one fighter sees it; every `match` field is optional and all must hold:
`actor` (`self` = the fighter whose tell, call or rule it is, `opponent` = the other one), `action_ids` (the event's action is one
of these), `phase` (`action_phase` events), `defended` (`strike_missed` events: `true` = the opponent stopped it, a check or a slip included (D180), not "out of
range"). Loaded by `TriggerLibrary` (`sim/fight/trigger_library.gd`). State/threshold match fields get defined in #16.

### rule@2 (examples: `catch_kick_and_shoot.json`, `sprawl_on_the_shot.json`)
`name`, `trigger` (trigger id), `action` (action id), `cooldown_ms`. Which rule goes first is the slot it's put in (slot 1 before
slot 2), and how well it's drilled is set with it (the `set_rule` command), not in the data (D116, `docs/01` §23). rule@1 had a
`priority` field; the slot replaced it. The ten presets and who can use each: `docs/01` §23.2 (eight more since D403, §23.6;
a rule on the fighter's own moment, such as `own_strike_blocked`, uses a trigger whose `actor` is `self`).

### ruleset@1 (examples: `pro`, `amateur_adult`, `amateur_teen`, `pride`)
`name`, `rounds`, `title_rounds`, `round_seconds`, `glove_oz`, `gear`, `allows` (exactly: `elbows`, `head_strikes_on_ground`,
`knees_to_head_standing`, `knees_to_head_grounded`, `heel_hooks`, `slams`, `takedowns`, `soccer_kicks`, `stomps`), `damage_multiplier`, `cut_multiplier`,
`early_stoppage_bias`, `weigh_in` (`same_day`/`day_before`), `paid`.
Optional (D141, `01` §33): `round_lengths`, one length in whole seconds per round when they differ (PRIDE: `[600, 300, 300]`;
left out = every round is `round_seconds`); `judging`, `"rounds"` (10-point must cards, the default) or `"whole_fight"` (one
verdict on the whole fight: the effort to finish, then control, then aggression). `knees_to_head_grounded` sends a knee on the
ground (`ground_knee`) to the head; without it, to the body. `soccer_kicks` and `stomps` allow the moves whose ids start with
those words.

### fighter@1 (examples: `kicker.json`, `boxer.json`; `check_blue.json` uses a template)
One format for every fighter (D94): the showcase pair, the debug-console check fighters, and later archetypes and the ~600
generated world fighters. Loaded by `FighterLibrary` (`sim/fight/fighter_library.gd`); `FighterState.from_profile()` builds the fight state.

| Field | Type | Meaning |
|---|---|---|
| `name` | string | Display name (required) |
| `template` | fighter id or null | Fill in anything this file leaves out from that fighter. `frame`, `stats`, `personality`, `style` and `tendencies` merge key by key; other fields replace. One level only (a template has no template) |
| `frame` | `{height_cm, reach_cm, build, adult_kg?}` | Body (`docs/11` §2.3). `build`: `lean` · `average` · `stocky`. `adult_kg` (optional, D351): what he walks around at once grown (21); a career's fighter and generated opponents have one, and without it it comes from height and build (`Weight.adult_kg`). Fights read `height_cm` and `reach_cm` (`docs/01` §52; left out they count as 178 and 180), not `build` or `adult_kg` |
| `stance` | `orthodox` · `southpaw` · `switch` | |
| `home` (optional) | a `data/names/` country id | Where he's from (D364): his look is rolled for that country's mix. The world's men get theirs from their country, the career's fighter from his hometown's; left out, his look is rolled from everywhere. Fights don't read it |
| `look` (optional) | `{skin?, hair?, hair_style?, beard?}` | How he's drawn (D364, `docs/13` §Fighters who look different, `FighterLook`): `skin` 0–6 (light to dark), `hair` `black` · `dark_brown` · `brown` · `light_brown` · `blonde` · `red` · `grey`, `hair_style` `short` · `buzzed` · `shaved`, `beard` `none` · `stubble` · `beard`. Anything left out is rolled for `home`, fixed for the man by his id and name. The career's fighter carries the look picked for him (D365). Fights don't read it |
| `stats` | `{stat: 0–100}` | Attributes from `enums/stats`; unlisted stats are 50 |
| `personality` | `{ego, discipline, coachable, loyal}` −100–100 | `docs/11` §4.1: + is Ego / Disciplined / Coachable / Loyal, − is Humble / Party animal / Stubborn / Mercenary |
| `style` | `{pace, range, base, risk}` −100–100 | Style leanings (`docs/11` §4.2); ±60 earns the named trait |
| `gifts` / `flaws` | ids from `enums/gifts` / `enums/flaws` | `docs/11` §4.3 |
| `techniques` | action ids | The moves this fighter knows and the AI picks from |
| `tendencies` | `{work_rate, actions: {action id: weight}, hunts?: {body?, legs?}}` | `work_rate`: the chance per free tick to lead with something (0–1; 0.015 ≈ one lead every 7 s, with combinations, counters and meeting advances on top; `docs/01` §20). `actions`: how much they favour a move (1.0 = normal, 0–10), `docs/01` §7. `hunts`: how much he goes after a hurt body or front leg (1.0 = normal if left out, 0–10; `docs/01` §51.3) |
| `age` | whole years, 14–45 (optional) | Training learns faster when young and styles set from 30 (`docs/02` §3.5); 25 if left out |
| `potential` | 0–100 (optional) | Where training slows right down (`docs/11` §2.3, `docs/02` §3.5); 75 if left out. Hidden in the game: scouts see a 14-point range around it (D136, `docs/02` §3.8) |
| `chin_max` | 0–100 (optional) | The most a career fighter's Chin can ever be (D530, `docs/02` §3.12), rolled when the career starts. Left out, his Chin never grows |
| `condition` (optional) | `{tank: 0–1, hurt: {head/body/legs: 0–1}, call_delay?}` | How a camp sends them in (D135, `docs/02` §3.7): the share of the gas tank they have all fight, and how hurt an area already is. `call_delay` is the share of the usual delay his corner's calls take to reach him: 0.75 with a Tactician head coach (D311), left out = 1. Written by the camp planner, never in `data/fighters/`; left out = fresh |
| `combos` (optional) | data/combos ids | The combinations this fighter has drilled (D133, `docs/01` §31). Every move in them must be one the fighter knows. Left out = none: their strikes chain one at a time as before |
| `tells` | `[{trigger, action, chance, within_ms, instinct?}]` | Habits an opponent can scout: after `trigger`, `chance` to throw `action` within `within_ms` (`docs/01` §7, D11). The AI follows them (`docs/01` §20), in the clinch and on the ground too (D577). A tell on the fighter's own move starting is a set-up: the Wrestler's `own_stance_shift` → `double_leg`. `instinct: true` marks the style's own habit (D576, `01` §50.6): every man of the style keeps it and it doesn't count toward his own 1–2 |

Without a `template`, every field above must be present. A fight is saved and replayed as seed + fighter ids + ruleset +
command log (`FightSim.record()` / `FightSim.from_record()`).

### style@1 (examples: `brawler.json`, `counter_striker.json`)
An opponent style (D160, `docs/03` §7.1). Loaded by `StyleLibrary` (`sim/world/style_library.gd`), whose `generate(style, seed, level, roster)`
makes a complete fighter@1 profile from it: the same style, seed and level always give the same fighter.

| Field | Type | Meaning |
|---|---|---|
| `name` | string | The style's name, as scouting shows it ("Counter-striker") |
| `fighter` | fighter id | The **signature fighter**: the style done well at an average level. Opponents start from this profile. It must not use a `template` |
| `roots` | strings | Backgrounds and trips this style comes from (`docs/02` §1.2, §6); display text for now |
| `southpaw_chance` | 0–1 | The chance an opponent of this style fights southpaw |
| `variation` | `{stats, style, tendencies, personality, height_cm}` | How far an opponent may differ from the signature fighter: each stat ± `stats` points (at most 20), each style leaning ± `style` (at most 40), each move preference × (1 ± `tendencies`) (at most 0.5), each personality axis ± `personality`, height ± `height_cm` (reach keeps the signature fighter's reach-to-height gap, ± 3 cm) |
| `gameplan` (optional) | `{approach, target, where}` | The plan his corner gives him (D324, `docs/01` §42.4): data/gameplans ids of each part, `""` for his own game. Generated opponents and the signature fighter fight to it; scouting shows it |
| `gameplans` (optional) | `[{approach, target, where}]` | The other plans his corner may roll for a career fight (D404, `docs/03` §13.8): one or two more, each a full `gameplan` that passes the same check, none repeating `gameplan` or each other. The booked man's corner rolls one of `gameplan` and these |
| `habits` (optional) | `[{trigger, action, chance, within_ms}]` | His own habits (D401, `docs/03` §13.1): tells (fighter@1 `tells`) a man made from the sheet may roll on top of the signature fighter's: one more half the time, or 1 to 2 when the signature fighter has none. Each trigger is a data/triggers id, each move one of the signature fighter's techniques (or a basic move), the chance over 0 up to 1, `within_ms` 300–3000 in 100s; none may repeat the signature fighter's tell |
| `scouting` | `{summary, strengths, weaknesses, tell, how_to_beat}` | The scouting card: one line on how they fight, lists of strengths and weaknesses, the tell in words (`null` if the signature fighter has no tell; the validator checks they agree), and how to beat them |

What `generate` keeps from the signature fighter: moves, combinations, gifts, flaws, build and his tell, with one or two of
the sheet's `habits` added on dice of their own (D401). The quality `level`
(−30 to +30) is added to every one of the 23 stats, so it changes how good they are, not how they fight. A generated profile
carries two extra fields, `style_id` and `level`. Add it to the fight's `FighterLibrary` (`add()`) before the fight, so a replay finds it.

### background@1 (examples: `wrestling_family.json`, `street_kid.json`)
Where a new career's fighter comes from (D302, `docs/03` §10.2, `docs/02` §1.2). Loaded by `BackgroundLibrary`
(`sim/world/background_library.gd`), whose `make_fighter(background, seed, roster, choices)` makes a 16-year-old's complete
fighter@1 profile from it: the same background, seed and choices always make the same fighter.

| Field | Type | Meaning |
|---|---|---|
| `name`, `about` | strings | The background's name and a line on his childhood, as the new-career screen shows them |
| `fighter` | fighter id | Whose moves, combinations, habits and tells he grows up with (no `template`). His stats aren't used |
| `strengths`, `weaknesses` | stat ids | Start `STRENGTH_BONUS` higher or `WEAKNESS_PENALTY` lower than the rest (a stat is in one list at most) |
| `style` | `{pace, range, base, risk}` | Where his style leanings start (−100 to 100), ± 10 at random |
| `frame` | `{height_cm: [low, high], build}` | His height range (reach follows, −2 to +6 cm) and build (`lean`, `average`, `stocky`) |
| `personality` | `{ego?, discipline?, coachable?, loyal?}` | The background's lean on each axis (missing = 0), ± 30 at random |
| `gift_weights`, `flaw_weights` | `{gift or flaw id: weight}` | How much likelier each is than the others (weight 1 when not named) |
| `hook` | string | The story hook (`docs/02` §1.2), on the screen and his card |
| `money` | number | What he starts the career with |

### gym@1 (examples: `boxing_gym.json`, `mma_gym.json`)
A kind of gym (D313, `docs/03` §11.3). Loaded by `Gym` (`sim/world/gym.gd`), whose `offers(city, country_id, background,
seed)` rolls the three gyms a new career offers.

| Field | Type | Meaning |
|---|---|---|
| `name`, `about` | strings | The kind's name and a line on what it's like, as the gym card shows them |
| `xp` | `{session kind: share}` | Each kind of session's XP × this (0.5–1.5; `striking`, `wrestling`, `grappling`, `sparring`, `conditioning`, `mind`, `recovery`; missing = 1) |
| `fee` | `[low, high]` | What a member pays a month in dollars, rolled in that range (D441; until then his own monthly fee) |
| `names` | strings | Names for a gym of this kind; `{city}` is his hometown and `{surname}` the owner's surname |
| `owners` | strings | A line about the owner, one picked per gym |
| `backgrounds` | background ids | The backgrounds it suits: the first gym on offer is a kind that suits his (every background must have one) |
| `rooms` | gym_rooms ids | The rooms a gym of this kind opens with at level 1, those that fit its place's floor (D442) |

### vignette@1 (examples: `age8_flyer.json`, `age15_trip.json`)
One childhood scene (D312, `docs/03` §11.2). Loaded by `Childhood` (`sim/world/childhood.gd`), which draws one scene per age
for a career and turns the choices into his background and changes to his fighter.

| Field | Type | Meaning |
|---|---|---|
| `title`, `text` | strings | The scene's name and what's happening, as the card shows them |
| `age` | 8, 12 or 15 | Which age's pool it's in (`Childhood.AGES`) |
| `choices` | 3 objects | What he can do: each `{id, text, outcome, backgrounds, stats?, personality?, height?, person?, money?}` |

A choice: `text` is the button, `outcome` the line after it. `backgrounds` is `{background id: weight}` (1–5; the scenes use 3):
the most weight over his three choices is his background. `stats` nudges stats (−10 to 10 points), `personality` nudges axes
(−30 to 30), `height` is −1, 0 or 1 (`HEIGHT_PER_LEAN` cm, reach with it), `money` adds dollars. `person` is `{role, about,
family?, named?}`: someone who goes on his card; `family` gives them his surname, `named: false` leaves them called by the role
alone. Every background must be reachable from every age's scenes (the validator checks).

### story@1 (examples: `the_girl.json`, `dad_ringside.json`)
One story scene of his amateur years (D546, `docs/03` §11.8). Loaded by `Story` (`sim/world/story.gd`).

| Field | Type | Meaning |
|---|---|---|
| `title`, `text` | strings | The scene's name and what's come up, as the card shows them |
| `when` | object | What must be true for it to come (all of it; `{}` for any time): `ages` `[from, to]`, `fights` `[least, most]`, `school` and `summer` true or false, `person` (roles from his childhood, one of which he has), `last` (`win`, `loss` or `stopped`, a KO or TKO loss), `chose` (`["scene/choice"]`, picked earlier), `discipline_below`, `ego_above` |
| `must` (optional) | bool | `true`: it comes before any other as soon as it fits |
| `choices` | 3 objects | What you can do: each `{id, text, outcome, told, stats?, personality?, money?, gym_money?, members?, fatigue?}` |

A choice: `text` is the button, `outcome` what came of it, `told` the line on his card ("You sent him home to study for his
exams."). `stats` nudges stats (−3 to 3), `personality` axes (−15 to 15), `money` is his, `gym_money` the gym's, `members` the
gym's members and `fatigue` how tired he is. Each needs something good and something bad. Any of the words can hold `{name}`,
`{coach}`, `{gym}`, `{town}`, `{person}` ("his dad, Gary,"), `{role}` ("his dad") and `{rival}` (the last man he fought).

### cards@1 (example: `local.json`)
Fight cards (D314, `docs/03` §11.4). `local` names the amateur shows his offers are on; `Matchmaker.local_card` reads it.
`open` and `championship` name the one-day tournaments (D315, §11.5; `Tournament.cards`), named by year instead of numbered.

| Field | Type | Meaning |
|---|---|---|
| `name`, `about` | strings | What these cards are |
| `names` | strings | A card's name, each with `{city}`; the game adds the card's number ("Leeds Fight Night 4") |
| `venues` | strings | Where a card is held ("Sports Centre"); a series keeps the same one |
| `home_share` | 0–1 | The share of cards in his hometown; the rest are in another city of his country |
| `every_weeks` | 1 or more | A series' number goes up one every this many weeks |
| `size` | 4 or 8 | Tournaments only: how many men (`Tournament.SIZES`; `open` is 4, `championship` 8) |

### names@1 (examples: `england.json`, `brazil.json`)
A country (D302, D57): `country` (its name), `cities` (the hometowns offered, in order), `first` and `last` (common names).
Optional (D352, `docs/03` §12.2): `hotbed` (a number above 0, 1 when left out: how often the world's best men come from
here) and `styles` (data/styles ids its fighters have more often). `looks` (D364, `docs/13` §Fighters who look different):
`{skin: [a weight for each of the 7 skin tones, light to dark], hair: {hair colour: weight}}`, how often each turns up
among men from here (`FighterLook`); every country has one.
Loaded by `NameLibrary` (`sim/world/name_library.gd`); a rolled person's name comes from his hometown's country.

### tip@1 (examples: `hub.json`, `first_fight.json`)
A tip card (D316, `docs/03` §11.6, `docs/07` §2), shown once in a career the first time its place comes up and kept in the
Coach's Notebook. Loaded by `Tutorial` (`sim/world/tutorial.gd`).

| Field | Type | Meaning |
|---|---|---|
| `title`, `text` | strings | The card: `text` is one or two sentences (the validator counts them) |
| `where` | string | When it shows (`Tutorial.PLACES`): `hub`, `offers`, `tournament` (a tournament offer), `camp`, `mitt_work` (with the camp), `fight_night`, `fight` (a lesson fight's opening card), `round_break`, `loss`, `suspended`, `gym_behind` (your gym's money below $0, D441), `gym_page` (the gym's page first opened, D442) |
| `order` | number | Its place in the Notebook and when several are due at once |
| `lesson` | 1–3 | Optional: only before that lesson fight (each lesson has one `fight` tip) |

### playtest@1 (examples: `fight_1_first_calls.json`, `fight_2_catch_the_kick.json`)
One fight of the playtest (D118), picked from the setup screen's **Playtest** list. Loaded by `Playtest` (`game/playtest.gd`).

| Field | Type | Meaning |
|---|---|---|
| `name` | string | As the Playtest list and the result screen's "Next" button show it |
| `order` | number | Where it comes in the playtest (1 first) |
| `red` / `blue` | fighter ids | The matchup; the player is red |
| `calls` | call ids | The calls on the call bar; empty means every call |
| `rules` | `[[rule id, drilled 0–100], …]` | Drilled rules already in the slots, slot 1 first (at most 2) |
| `tell_cue` | bool | Show the scouted-tell cue (D51) |
| `tip` | string | The tip card before the fight (`07` §2: two sentences at most) |

### session@1 (examples: `boxing_drill.json`, `hard_sparring.json`, `rest.json`)
One kind of training session (`docs/02` §3.5, D125). Loaded by `TrainingLibrary` (`sim/world/training_library.gd`); `TrainingCamp` runs it.

| Field | Type | Meaning |
|---|---|---|
| `name` | string | As the planner and the camp report show it |
| `kind` | `striking` · `wrestling` · `grappling` · `sparring` · `conditioning` · `mind` · `recovery` | What kind of training it is: the planner colours its tile by it (D170, `docs/02` §3.10) |
| `trains` | `{stat: share}` | Which attributes its XP goes to; shares add up to 1. Empty for rest and recovery |
| `xp` | number ≥ 0 | XP for a session at quality 1.0; 0 exactly when it trains nothing |
| `fatigue` | −100–100 | Fatigue it adds (× the Recovery factor); negative takes fatigue away (rest, recovery, meditation) |
| `injury_risk` | 0–0.05 | Chance of a camp injury per session when fresh (fatigue and Durability scale it) |
| `injury_area` | `head` · `body` · `legs`, or null | Where its injury is; a healing injury starts the fight hurt there (D135, `docs/02` §3.7). Needed when `injury_risk` > 0. Which injury it is comes from `data/injuries/` by the session's `kind` (D406); this area is the fallback |
| `light` | bool | Goes ahead while the fighter is hurt (film study, meditation, rehab, recovery, rest); the rest become rest (D135) |
| `partner` (optional) | bool | Done with a partner (sparring, rolling, wrestling and clinch drills, the sprawl drill, Shark tank): at your gym it learns up to 15% faster with a better lad there, down to 10% slower with only weaker ones or none (D444, `docs/03` §14.4) |
| `heals` (optional) | days, 0–7 | Extra days of healing when done hurt (Rehab: 1). Only a light session heals |
| `leanings` | `{leaning: −1–1}` | Style push per session (`docs/11` §4.2) |
| `chin_wear` | 0–1 | Chin points lost per session (hard sparring) |
| `minigame` | minigame id or null | The minigame that will play it (D38; built so far: `mitt_work`, D137; `film_study`, D410; `sprawl_reflex`, D411; `heavy_bag`, D412; `thai_pads`, D413): `mitt_work`, `heavy_bag`, `thai_pads`, `wrestling_chain`, `sprawl_reflex`, `rolling_puzzle`, `roadwork`, `film_study`, `hard_sparring`, `meditation` |
| `drills_rule` (optional) | 1 or 2 | The rule slot it drills (D402, `docs/03` §13.2): each one done sharpens the career's rule in that slot. Only a career's planner offers it. `drill_rule_1.json`, `drill_rule_2.json` |
| `career_only` (optional) | bool | Put in by the career, never planned: the camp planner doesn't offer it (school and homework, D314; the gym shift until D441) |
| `needs` (optional) | gym_rooms ids | At your gym it needs one of these rooms built and open (D442, `docs/03` §14.2): hard sparring a ring or cage, Shark tank the cage, film study the video room. A camp with no gym needs nothing |
| `instead` (optional) | session id | What runs in its slot when the gym hasn't the room (needed with `needs`) |

### injury@1 (examples: `sprained_ankle.json`, `broken_hand.json`)
One named injury (D406, `docs/03` §13.10). Loaded by `Injuries` (`sim/world/injuries.gd`).

| Field | Type | Meaning |
|---|---|---|
| `name` | string | As the planner, the fight night card and the hub show it ("Sprained ankle") |
| `area` | `head` · `body` · `legs` · `hands` | Where it is: head, body and legs start the fight hurt there while it heals; hands only cut stats |
| `days` | `[fewest, most]` | Days to heal, rolled between (× 1.5 with Slow healer) |
| `effects` | `{stat: points}` | Points off each stat (negative) until it's healed; `{}` for one that only starts him hurt |
| `camp` (optional) | `{kinds: [session kind], weight}` | The kinds of session that can cause it, and how likely it is among their injuries |
| `fight` (optional) | `{cause, weight}` | A fight can cause it: `cause` is the area he finished hurt in (`head`, `body`, `legs`) or `punches` (his hand, by punches landed) |
| `lasting` (optional) | `{chance, stat, points: [fewest, most]}` | The chance it takes points off one stat for good when it happens |
| `about` | string | One line on what it is |

### week_plan@1 (examples: `balanced.json`, `wrestler.json`, `taper.json`)
A training week (`docs/02` §3.5). Loaded by `TrainingLibrary`.

| Field | Type | Meaning |
|---|---|---|
| `name` | string | As the planner and the camp report show it |
| `about` | string | One line on what the week is for, under the planner's *Start from* (D134) |
| `instruction` | gameplan id or null | A gameplan whose style leanings every session pushes a little (Pressure → "push the pace") |
| `days` | 6 × `[morning, evening]` session ids | Monday to Saturday; Sunday is always off |

### fight_record@1 (saved by the game, not in `data/`)
What a fight on the fight screen leaves behind, one file per fight in the player's `user://fights/` folder (on Windows
`%APPDATA%\Godot\app_userdata\Chin Check\fights`). Built by `FightRecord` (`game/fight_record.gd`); added up by
`tools/playtest_report.gd` (`docs/playtests/README.md` §3).

| Field | Meaning |
|---|---|
| `saved_at`, `game` | When, and the game name and Godot version |
| `settings` | The setup it was played with: `label`, `step` (playtest id or ""), `tester`, `normal_rate` (1 or 2), `easy`, `tell_cues`, `auto_slow`, `flourishes`, and after a camp (D134) `camp`: `weeks` (each week's plan id, `custom` for one changed by hand) and fight night (D135): `fatigue`, `tank`, `injury_area`, `injury` (its id, D406), `injured_days`, `doctor` (`hidden` or `caught` when he hid it, D406), `worsen_chance`; a career fight adds `their_camp` (the opponent's camp, D404: `plan`, `rule`, `drilled`, `move`, `tank`) and, for a pro fight, `weigh_in` (D405, as the career's fight entry has it) |
| `player` | The player's corner (0 = red) |
| `result`, `won`, `rounds_played` | The `FIGHT_ENDED` event's data (`winner`, `result`, `stopped_by`, cards), and whether the player won |
| `stats` | The player's coaching: `calls_made`, `calls_ignored`, `calls_by_id`, `perfect_calls`, takedowns that worked split by who chose them (`takedowns_by_call`, `takedowns_by_rule`, `takedowns_own`), `catch_kicks_landed`, `rules_fired` |
| `fighters` | Each fighter's id, name, strikes and takedowns landed and tried, damage |
| `replay` | `FightSim.record()` plus `ticks`: the fight replays from it to the same ending |
| `profiles` | `{id: fighter@1 profile}` for any fighter not in `data/fighters/` (the camp planner's `<id>_camp`, D134); `PlaytestReport.replays` adds them to the roster before replaying. Empty otherwise |

### division@1 (examples: `lightweight.json`, `bantamweight.json`)
A weight division (D56, D351, `docs/03` §12.1). Loaded by `Weight` (`sim/world/weight.gd`).

| Field | Type | Meaning |
|---|---|---|
| `name`, `short` | strings | "Lightweight", "Light" |
| `limit_kg`, `limit_lb` | numbers | The weigh-in limit (the validator checks the two agree to within 1 lb) |
| `size` | number | How big the division is next to the others, 0.5 to 1.5 (1 an average one): the world's pyramid counts are multiplied by it, so lightweight's 1.25 keeps about 95 pros against an average one's 75 (D359, `docs/03` §12.9) |
| `order` | number | 1 for the lightest, up by one to the heaviest |

### move_worth@1 (`data/ai/move_worth.json`, made by `tools/move_worth.gd`)
What every move is worth in every spot a fighter can be in (D511, `docs/01` §48.3). Loaded by `FightSense` (`sim/fight/fight_sense.gd`).
Not edited by hand: re-run the tool when moves change.

| Field | Type | Meaning |
|---|---|---|
| `seconds` | number | How long after each choice the points were counted |
| `fights` | number | How many fights it was learned from |
| `spots` | `{spot: {move: [8 numbers]}}` | Each spot (`FightSense.spot`: "standing pocket", "standing hurt", "reads a strike mid", "clinch held", "full_guard bottom", ...) and each move seen there at least 25 times. The numbers: what it's worth over doing nothing, in the judges' points, at average odds and edge; those average odds (0–1); what one whole point of odds adds; the average edge (how much better he is where the move takes the fight than where it is, −2 to 2); what one whole point of edge adds; how much likelier he is to finish the fight soon after, in percent; how much likelier to be finished; how many times it was seen |

### matchups@1 (`data/world/matchups.json`, made by `tools/matchups.gd`)
The quick result model's table (D350, D353, `docs/03` §12.3). Loaded by `ResultModel` (`sim/world/result_model.gd`). Not
edited by hand: re-run the tool when fights change.

| Field | Type | Meaning |
|---|---|---|
| `per_point` | number | What a point of average stat is worth: added to the logit of the win chance for every point the man is better |
| `draw` | number | The share of fights that are draws |
| `edges` | `{ "a:b": number }` | Each pair of styles (data/styles ids, the first before the second alphabetically): the logit edge `a` has over `b` at an even level, + favouring `a`. Every pair of the 16 styles is there (the validator checks) |
| `wins`, `losses` | `{style: {ko, submission, decision}}` | Each style's share of its wins (and losses) by each way a fight ends; each adds up to 1 |
| `rounds` | `{ko: [r1, r2, r3], submission: [...]}` | The share of each kind of finish in each round; each adds up to 1 |
| `methods` | `{ko, submission, decision}` | The shares over all the fights |
| `fights_per_pair`, `made` | number, `{commit, date, seed}` | How it was made. A style added on its own (`--only=<style>`, D495) merges its edges, `wins` and `losses` into the table and adds its own `made` under its id (`made.volume_striker`) |

### promotions@1 (`data/world/promotions.json`)
What a career's promotions are made from (D354, `docs/03` §12.4). Loaded by `Promotions` (`sim/world/promotions.gd`).

| Field | Type | Meaning |
|---|---|---|
| `regional` | object | The regional promotions: `count` [fewest, most], `names` (patterns with `{city}` or `{region}`), `regions` (the words `{region}` takes), `venues`, `capacity`, `every_weeks`, `show` and `win` (each [lowest, highest]: seats, weeks between cards, dollars), `home_city_share` (the share of its cards in its home city) |
| `organisations` | array | The two international ones, `rank` 0 (the world organisation) then 1: `kind` (what the page calls it), `capacity` [lowest, highest], `every_weeks`, `show`, `win` |
| `first`, `second` | arrays of strings | An organisation's name is one of each ("Sovereign" + "Fighting Championship") |
| `organisation_venues` | array of strings | An organisation's venue |
| `real` | array of strings | Real promotions' names, never made |

### career@1 (saved by the game, not in `data/`)
One career (D301, `docs/03` §10.1): a slot's file in the player's `user://saves/` folder (`slot_0.json` … `slot_2.json`,
each with a `.backup.json` of the save before it). Written by `CareerSaves` (`game/career_saves.gd`) from `Career.to_dict()`
(`sim/world/career.gd`). Numbers come back from JSON as floats; `Career.from_dict()` makes whole numbers whole again.

| Field | Meaning |
|---|---|
| `schema`, `version` | `"career"` and the format's version (1). A newer version than the game knows is refused; older ones go through `Career.migrate()` |
| `seed`, `dice` | The career's seed and where its dice are, as text (64-bit numbers don't survive a JSON number) |
| `coach` | `{name, background?, specialty?}`: the head coach, the player. `background` is a `data/enums/coach_backgrounds` id and `specialty` one of `striking`, `wrestling`, `bjj`, `motivator`, `tactician` (D311, `docs/03` §11.1); a career saved before D311 has neither and loads with none |
| `fighter` | The fighter@1 profile he started with (id `career_fighter`); what changes with training is in `trainee`. A career made on the new-career screen adds `background`, `age` and `potential` (D302) |
| `about` | `nickname`, `hometown`, `country`, `background`: shown on screens, not used by fights. `look` (D365): his look as picked on the new-career screen (fighter@1 `look`, every field), drawn in his fights; missing in a career saved before, when it's rolled for his hometown's country |
| `gym` | Your gym, where he trains and that you own (D313, D441, `docs/03` §11.3 and §14.1): `{kind (a data/gyms id), culture (a gym_cultures id), place (a gym_places id), name, owner_name, owner (the man you took it over from), dues (what a member pays a month), members, members_start, rent}`. Optional: `{}` (or missing) for a career before D313. A gym saved before D441 (`fee` and no `place`) loads as a unit with 16 members whose dues are the old fee. Since D442 also `rooms` (gym_rooms id → level 1–3), `levels_start` (the levels it opened with, which bring no members), `spent` (room id → $ spent on it, a quarter back when torn down) and `building` (`{room, level (0 = tearing it down), done (the week it opens)}` or `{}`), `spots` (room id → its floor squares as `[[x, y], …]` on the floor plan, kept where it was built); a gym saved before D442 gets its kind's starting rooms. Since D443 also `coaches` (the coaches you've hired, in order: `{id, name, role (a coach_roles id), level 1–3, personality (a coach_personalities id), country_id, age, line, from (the world man's id, or "" for a career coach), since (the week hired), unpaid (weeks running unpaid)}`), `looking` (this month's men looking for work, the same shape without `since` and `unpaid`) and `looking_at` (the month they're for, year × 12 + month); a gym saved before D443 has no coaches (`docs/03` §14.3). Since D444 also `lads` (the world's men who train there, in the order they came: `{id (a world man's), name, style, born, avg (his average stat), record ("4-1-0"), pro, country, since (the week he came)}`, refreshed each month) and `former` (the ids of men who used to train there); a gym saved before D444 gets its first two lads when next played (`docs/03` §14.4). Since D445 also `stable` (the world's men you've signed to fight out of your gym, in the order they signed: a lad's snapshot plus `focus` (a stable_focus id), `unhappy` (months running he's been unhappy) and `why` (what's wrong, "" when nothing)) and `asked` (man id → the week he last said no); a man who leaves or is let go goes onto `former` (`docs/03` §14.5). Since D450 a stable man may also have `offers` (his offers on the table: `[{opponent (a world man's id), opponent_name, week (fight night's), card ("NCC 14" or ""), promotion (an id or ""), ruleset, difficulty (`much_easier`, `easier`, `even`, `harder` or `much_harder`), chance (his chance of winning, 0–1)}]`), `offers_until` (their last open week), `booked` (the offer taken, without `chance`, or `{}`) and `wait_until` (the first week more offers can come) (`docs/03` §14.6). Since D451 a booked man may also have `camp` (his camp, once you've opened it: `{snap (a TrainingCamp snapshot), plan (the week on his planner, week_plan@1, or `{}`), ran (the last week run, -1 for none), report (that week's report)}`), gone after his fight (`docs/03` §14.7). Since D446 also `repute` (the gym's name as last worked out: `{score (0–100), parts: {fights, standing, facilities, trouble}}`), `repute_level` (its level last week, 0–4, for the news) and `repute_marks` (your stable's fights and the trouble, the last 200: `[{week, points, why (fight, left, walked or rent)}]`); a gym saved before D446 gets them the first time it's looked at (`docs/03` §14.8) |
| `gym_money` | Your gym's own money in dollars, apart from his `money`; below 0 when it's behind on the rent (D441; optional: a save with a gym but none starts at $500, one with no gym 0). A save's `gym_owed` (D313's shifts) is ignored |
| `gym_last_month` | The gym's last month as it turned: `{dues, rent, net, members, joined, week}`, `{}` before the first (D441; optional) |
| `childhood` | His childhood scenes (D312, `docs/03` §11.2): `{picks: [{scene, choice}], second (the runner-up background), people: [{role, name, about, age}]}`. Optional: `{}` (or missing) when his background was picked from the list or the career predates D312 |
| `trainee` | `TrainingCamp.snapshot()`: `stats` (with fractions), `style`, `fatigue`, `injured_days`, `injury_area`, `injury` (its `data/injuries` id, D406; "" for none or one saved before D406), `age_years`, `potential`, `chin_max` (D530; a save without it gets one as it loads), `camp_gains` (this camp's, for the soft cap) and `dice` |
| `calendar` | `first_monday` (days since 1 Jan 1970 of week 0's Monday) and `week` (weeks since) |
| `suspended_days`, `money`, `pro`, `week_plan`, `worn_last_week` | Days of medical suspension left; money; turned pro; the data/week_plans id run between fights; whether training wore him down last week, so *Advance* stops only on the first such week (D303; optional, false when missing) |
| `camp_news` | What the last camp's weeks brought, for the hub: events (`kind`, `week` and each kind's own fields) as a week's report has them (D541; optional, none when missing) |
| `next_offers_week` | The first week the next set of fight offers can come in (D304; optional, next week when missing) |
| `next_tournament_week` | The first week a one-day tournament can be one of his offers (D315; optional, 12 weeks on when missing) |
| `story` | The story scenes of his amateur years: `{next (the first week another can come), pending (a scene waiting for your answer, or ""), told: [{scene, choice, week}]}` (D546; optional, none when missing) |
| `medals` | His tournament medals, oldest first: `{medal (gold, silver, bronze), name, week, size}` (D315; optional, none when missing) |
| `division` | The division he turned pro in (a data/divisions id, D351): `""` for an amateur, who fights at what his weight makes. Optional: a pro saved before D351 gets his natural division |
| `tutorial`, `tips_seen` | Whether the story teaches the game (D316: false after *I know the game*, and when missing: a career saved before it), and the tips he's seen, in order (tip ids) |
| `fights` | One entry per fight, oldest first: `result` (`win`, `loss`, `draw`, `no_contest`), `opponent` (an id in `opponents`), `week`, `pro`, and what the fight screen adds (`method`, `round`, `time`, `ruleset`, `purse`, `seed`, `simmed`, and the aftermath: `suspension_days`, `suspension_why`, `chin_lost`, D305), and `card` (the local card it was on, as the offer had it, D314; amateur fights only), and `moves` (every move he started in it, action id → count, D404: the next man's camp drills against his favourite; optional, left out on fights saved before D404); a pro fight adds `weigh_in` (D405, `docs/03` §13.9: `{cut, kg, made, night_kg, edge, opp_cut, opp_kg, opp_made, opp_night_kg, opp_edge}`: each man's cut level, scale weight, whether he made weight, his weight on fight night and the Strength the bigger man gained), and `fine` (dollars off his purse when he missed weight) or `fine_got` (dollars he got when the other man missed); a fight that injured him adds `injury` `{id, days (from fight night), dent? {stat, points}}` (D406); a tournament fight adds `tournament` `{name, size, stage (0 = his first round)}`, the day's last adds `medal` when he won one and `withdrew` when he pulled out after it (D315) |
| `opponents` | `{id: fighter@1 profile}` for everyone he's fought or is booked to fight |
| `scouting` | What he knows of the men he fights (D401, `docs/03` §13.1): `{id: {known, tells}}`, `known` what film study has added to how well he knows the man (0–1) and `tells` the keys of the man's habits he's found (`"<trigger>><action>"`, `"own_jab_blocked>body_kick"`). Optional: `{}` (or missing) for a career saved before D401 |
| `rules` | His drilled rules (D402, `docs/03` §13.2): `{slots, drills}`, `slots` the rule in slot 1 and slot 2 (data/rules ids, `""` empty) and `drills` every rule he's drilled, `{id: {drilled, best, week}}` (0–100, his best with it, the last week he drilled it). Optional: missing for a career saved before D402 (no rules) |
| `world` | The world's fighters (D352, `docs/03` §12.2; {} until first needed): `{version, seed, country_id, hometown, men: [man], next_number: {division: n}}`. A man is `{id, name, nickname ("" for none), hometown, country, style (a style sheet id), seed and level (StyleLibrary.generate), tier (amateur, local, regional, national, world), pro, born (his age at week 0), frame {height_cm, reach_cm, adult_kg}, record {win, loss, draw}, met_week (when he last fought the career's fighter, -1 never), met_close}`. Optional: a career saved before D352 makes its world when it needs it The world's weeks (D353, `docs/03` §12.3) add `played` (the last week whose Saturday the world has played; a world saved before D353 starts from the week it's loaded) and `results` (the last 8 weeks: a fight `{kind "fight", week, division, a, b (man ids), winner (a, b or draw), method (ko, submission, decision, draw), round, chance (a's chance beforehand), pro}`, or `{kind "pro" or "retired", week, id, division}`), and on each man `lv` (his level to a fraction), `potential` (the average stat he grows toward), `best` (his best average stat so far), `next_week` (when he's next due a fight), `out_until`, `retired` (the week he retired, -1 while active), `history` (his last 6 fights, `[week, opponent id, w/l/d, method]`), `division` (a pro's, fixed when he turns pro), `gains` (only for a man who's trained in your stable, D445: stat id → points his training there added on top of his level), and when they apply `joined` (the week a new man joined), `turned_pro` (the week) and `amateur_record`. A retired man keeps only his id, name, nickname, hometown, country, style, level, tier, pro, born, records, division, met_week and the weeks he turned pro and retired; a man made before D353 gets the new fields when the world next plays The promotions (D354, `docs/03` §12.4) add `promotions` (each `{id, name, short, kind, rank (0 the world organisation, 1 the international one, 2 regional), city, country, venue, capacity, every (weeks between cards), first_week, first_number, show, win}`), on each pro `promotion` (its id) and `moved` (the week he was last called up or let go), on a pro fight's result `card` ("NCC 14") and `promotion`, and results of `{kind "moved", week, id, division, from, to, up}`. A world saved before D354 gets its promotions when it's loaded The rankings (D355, `docs/03` §12.5) add `rankings` (each table's man ids, #1 first, by `"<promotion id>:<division>"`; the career's fighter is `career_fighter`), `ranking_moves` (each table's last moves, `{week, moves: [{id, from, to, why}]}`, 0 for not ranked), `him` (the career's fighter as the rankings know him, {} until his first pro fight on a promotion's card: `{id, name, pro, promotion, division, points}`), on each pro `points` (his pro fights of the last 2 years, `[week, points, promotion rank, opponent's rank (0 unranked), w/l/d, method, opponent id]`; method `seed` for day one's stand-in), on a fight's result `ranks` (both men's places beforehand, when either was ranked), and results of `{kind "ranked", week, id, division, promotion, from, to, why}` (a new #1, or a move of his). A world saved before D355 gets its rankings when it's loaded The titles (D356, `docs/03` §12.6) add `titles` (each belt by the rankings' key: `{champion (an id, `career_fighter`, or "" vacant), won, defences, last (its last title fight's week), past: [[id, won, lost, defences, how it ended]]}`), on a title fight's result `title` (the belt's key) and `title_how` (won, defended or drawn), results of `{kind "title", week, id, division, promotion, how (retired, left, stripped, called up, or won for his), from}`, and on his offers and fights `title` (the belt's key) and on offers `title_how` (defence, shot or vacant). A world saved before D356 gets its belts when it's loaded His climb (D357, `docs/03` §12.7) adds to `him` `rung` (the rank of promotion he fights for, 2 until he's called up), `run` (wins in a row since his last move, or minus the losses), `moved`, `fights` (his pro card fights), `offered` (his `fights` when a call-up was last offered), `asked` (the week he last asked for a step up) and `answer` (`{week, yes, to}`); to a belt `next` (the eliminator's winner, next in line, "" for nobody) and `next_week`; on an eliminator's result `eliminator` (the belt's key); results of `{kind "moved", id "career_fighter", …, how}` for his moves; on his offers `step` (`call_up` or `tryout`) and `to` (the promotion's id), or `eliminator` (the belt's key); and on his fights `step`, `eliminator` and `moved` (up or down). A world saved before D357 starts him on the regional rung The history (D358, `docs/03` §12.8) adds `reigns` (every ended belt reign by the man's id: `[[belt key, won, lost, defences, how]]`) and, on the career's `calendar`, `start_week` (his first week; the calendar starts 10 years earlier for a new career, 0 for one saved before D358) |
| `booked`, `offers` | The offers on the table (D304, `docs/03` §10.4): each `{id, profile (the opponent, fighter@1, with `age`: one of the world's men, his id a `world` man's, D352), about {nickname, hometown, country, record}, style (a style sheet id), difficulty (`easier`, `even`, `harder`), division (D351: his division then; the opponent is made to fit it), week (fight week), expires (its last open week), ruleset, pro, purse ({show, win} in dollars, or {} for an amateur), card ({name, venue, city}: the local card an amateur offer is on, D314; for a pro one the promotion's card, with `short`, `promotion` (its id) and `kind`, D354)}`. A lesson fight (D316) has `lesson` (1 to 3). A tournament offer (D315) has difficulty `tournament`, its first-round man as `profile`, and `tournament` `{size, rest: [{profile, about, style}]}` (the later rounds' men). `booked` is the offer taken, without `profile` (that goes into `opponents`), plus `opponent` (his id), `camp_weeks`, `cut` (how hard he cuts for a pro fight, D405: `light`, `normal`, `hard` or `extreme`; left out = normal), `hid` (true once you've hidden his injury from the doctor, D406), and `fight_week_report` once fight week has run ({} when not booked). A booked tournament has `tournament` `{size, stage (the round he fights next), men: [{id, about, style}], carry (fighter@1 `condition` he takes into the next round), suspension, suspension_why (the day's worst so far)}` in place of `rest`, and `opponent`, `about` and `style` are the next round's man |
| `summary` | What the load screen shows without loading the career: `name`, `nickname`, `coach`, `coach_specialty`, `hometown`, `country`, `background`, `age`, `date`, `week`, `pro`, `amateur_record`, `pro_record`, and since D434 `division`, `belt` (the title he holds by name, or empty) and `portrait` (`{look, frame, stance}`, to draw him); an older save's summary has none of these and its slot shows without them |
| `saved_at`, `saved_unix`, `game` | Added by `CareerSaves`: when (UTC, and Unix seconds for *Continue*), and the game name and Godot version |

## 4. What the validator checks
Valid JSON with a known schema · id matches file name and folder · required fields present with the right types ·
action timings are whole ticks · values come from the allowed lists · every reference (positions, actions, calls, triggers,
flags, stats, sessions, gameplans) points to something that exists · a session's shares add up to 1 · a week plan has 6 days
of 2 sessions · a background builds on a real fighter with real stats, gifts and flaws · a country has cities and names · a childhood
scene has three choices leaning toward real backgrounds, and every background can come out of every age · a gym trains real
session kinds and every background has a gym that suits him · an injury is in a real area, cuts real stats (negative), comes from real session kinds, and every fight cause has one · a local card's names say where with `{city}`, and the
school session is career-only with no XP.

## 5. Not yet defined (comes with the issue that needs it)
Technique proficiency and the `techniques` link to `requires_technique` (D6), state/threshold trigger fields (#16), techniques and promotions (Alpha).
