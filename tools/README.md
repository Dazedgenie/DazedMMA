# tools/ — developer scripts

`cage_preview.gd` captures a sprawl and double-leg landing beside the fence (D422).
`hold_preview.gd` captures actual locked submissions at low/high danger and after the tap from two
angles (D423). Use `--only=armbar` to inspect both guard and mount variants, or a specific case such
as `--only=armbar_guard`; `--out=res://build/holds-review` chooses a fresh output directory.
Both require a display and arrange throwaway fights without saving them.

The rendered visual reviews require a graphics display (Godot 4.7.2). `visual_preview.gd` captures
the real fight screen in standing, striking, kicking, clinch, ground and fence poses; `--720p`
checks the smaller desktop window. `character_preview.gd` captures the actual fighter models
from the front, three-quarter and back under neutral lighting. Neither writes a saved fight.
`motion_preview.gd` captures a real seeded Boxer–Kicker fight at 1× speed, with the HUD hidden,
as 960×540 PNG frames at 24 fps. It also leaves saved fights untouched. Use a fresh output folder
when changing the duration so old trailing frames do not enter the encoded video. `--red=`, `--blue=` and `--seed=`
record another fight (the Muay Thai fighter against the Wrestler on seed 35013 spends most of a minute in the clinch).
`--from=` plays the fight's first seconds without saving frames, to get to a moment quickly (D288: the Judoka against
the Wrestler on seed 35000 from 11.5 s throws him with a hip throw). `--hold=n` plays on unsaved until the fight's nth
submission is locked in, then saves `--seconds` from there, carrying on past the end of the fight to see the tap (D366:
`--red=bjj --blue=boxer --seed=35002 --hold=1 --seconds=8` is a triangle to the tap)). `--move=<move>[:n]` does the same from the nth time the fight screen starts posing a move from the rig
(D368, D369: `scramble`, `scramble_up`, `get_up`, `get_up_fence`, `stand_up`, `double_leg`, `catch_kick_single`,
`follow_down`, or a clinch takedown's name; `--red=wrestler --blue=bjj --seed=35003 --move=double_leg --seconds=3` is a
double leg shot from range). `--knockdown=n` starts saving a second before the fight's nth knockdown (D370: it plays the
fight once to find it, then again; `--red=brawler --blue=boxer --seed=35004 --knockdown=1 --seconds=5` is a man dropped,
down and back up). `--finish` starts saving 1.5 s before the fight ends (D373, D374: the referee jumping in and the
hold on the finish; `--red=brawler --blue=boxer --seed=35004 --finish --seconds=5` is a stoppage on their feet,
`--red=bjj --blue=boxer --seed=35002 --finish --seconds=6` a triangle). `--stopped=<takedown>:<reason>[:n]` starts just before the nth takedown stopped that way (D600: `defended`,
`"sprawled on"`, `stopped` by a strike, `"out of range"`, or `any`), `--zoom=0.6` brings the camera in, `--turn=` takes
it round them (degrees), `--rate=` plays that many fight seconds a second, `--width=` sets the frames' width, `--plain`
leaves out the words and `--quick` skips drawing the fight before it. Every pass plays on through the round breaks.

    godot --script res://tools/visual_preview.gd -- --out=res://build/visual --720p
    godot --script res://tools/character_preview.gd -- --out=res://build/characters
    godot --script res://tools/motion_preview.gd -- --out=res://build/motion --seconds=12
    ffmpeg -framerate 24 -i build/motion/frame-%04d.png -c:v libx264 -pix_fmt yuv420p build/motion.mp4

`strike_preview.gd` arranges every covered strike landing, blocked, slipped or checked, missing and thrown out of
range, side on to the camera, at 24 frames a fight second (D281, `docs/13`). Since D360 each one shows its tell in
the telegraph and travels out over its wind-up, and the kicks chamber first; slow a clip down to study one. For the
camera turning to see them side-on (D361) and the stances by style (D362), record a real fight with
`motion_preview.gd` (the Boxer against the Kicker for 20 s, or `--red=wrestler --blue=muay_thai` for two stances):

    godot --script res://tools/strike_preview.gd -- --out=res://build/strikes

Since D363 it also throws the cross, hook and overhand being slipped and the body and head kick missing, to see a
miss carry him past and a round kick turn through. `--only=` keeps some cases (strike ids, or `strike:outcome`) and
`--red=` picks who throws them; a heavy hitter drives a landed shot through and a quick man snaps it back:

    godot --script res://tools/strike_preview.gd -- --out=res://build/strikes --only=cross:landed,hook:landed --red=brawler

`look_preview.gd` lines up the test fighters drawn as themselves (D364, `docs/13` §Fighters who look different), five to
a picture, each with his height, reach, build and look written over him: skin tone, hair, buzzed or shaved, beard.
`--men=` picks them; `--plain` draws them all as the body was before. `visual_preview.gd` takes `--red=` and `--blue=`
to see two men of different sizes and looks in the real fight screen (the Pressure wrestler against the
Counter-striker shows the most):

    godot --path . --rendering-driver opengl3 --script res://tools/look_preview.gd -- --out=res://build/looks
    godot --script res://tools/visual_preview.gd -- --out=res://build/visual --red=pressure_wrestler --blue=counter_striker

`body_regions.py` (Python 3 with numpy and Pillow, not Godot) bakes `game/bodies/tripo_fighter_regions.png`, the mask
that tells the body's shader which texels are hair, beard, eyebrows and shorts (D364), and
`game/bodies/tripo_fighter_clothes.png`, the referee's striped shirt, trousers and shoes (D373), and the two masks for
damage on the body (D375-D378): `tripo_fighter_damage.png` (each eye's swelling, the ribs, the flush) and
`tripo_fighter_marks.png` (each brow's cut and its trickle, each leg's bruising). Run it again only if the body file
changes, the clothes do or where the marks go does; its heights and limits are this body's:

    python3 tools/body_regions.py

`damage_preview.gd` draws one fighter at four stages of a hard fight (fresh, a round in, cut, a war), his face from the
front and from the side and his whole body, each a strip of the four (D375-D378, `docs/13` §Damage on the body).
`--man=` picks the test fighter (default the Boxer):

    godot --path . --rendering-driver opengl3 --script res://tools/damage_preview.gd -- --out=res://build/damage

`moment_preview.gd` records the moments before, between and after the rounds (D390-D394, `docs/13` §Before, between
and after the fight) from a real seeded fight with the real game flow: `--moment=intro` (touching gloves), `break`
(the end of round 1: to the stools, the corner team and the round panel, then out again) or `end` (the fight's last
seconds, the finish held, the celebration and the hand raised). `--red=`, `--blue=`, `--seed=` pick the fight (default
the Dirty boxer against the Muay Thai fighter, seed 35001); `--skip` presses a key a second into each moment. It runs
under Godot's movie maker, which writes the frames:

    godot --path . --fixed-fps 24 --write-movie build/moments/frame.png --script res://tools/moment_preview.gd -- --moment=break

`limb_check.gd` plays real seeded fights through the fight screen without drawing them and flags every frame where a
skinned body's limb goes wrong on the feet (D395, D396, `docs/13` §Limbs that stay put): knees and elbows swinging round,
joints jumping, knees bent backwards, legs locked straight, feet that can't reach, anything through the canvas. It
prints a count of each by what the fighter was doing, a total of each, and the worst frames with the `--from=` seconds
to film them with `motion_preview.gd`, and whole bodies sliding (*slid hips*, D602). `--pairs=red:blue,...`, `--seed=`, `--fights=n`, `--seconds=` (0 the whole
fight), `--kind=` (list only that kind's worst frames), `--all` (every frame: the clinch, moves, the ground and a man down too, with a joint inside the other man
counted). Headless:

    godot --headless --script res://tools/limb_check.gd -- --seconds=0

`grapple_preview.gd` arranges the clinch grips (hand fighting, an underhook, the body lock), each grip and clinch move,
ground and pound, covering up and turning away, the sweeps, passes and throws, and every submission going on and held,
side on to the camera, at 24 frames a fight second (D282, `docs/13`). `--only=` takes move or position ids:

    godot --script res://tools/grapple_preview.gd -- --out=res://build/grapples --only=pummel,armbar

`rig_preview.gd` shows the rig prototype (D283, `docs/13`): two code skeletons posed against each other in the clinch,
the double leg, the full guard, the sprawl and getting up, blended from one to the next, with today's figures first for
the clinch and the guard. `--stills` writes one picture per pose; `--angle=` turns the camera; `--body` puts Kyle's
skinned Tripo body (`game/bodies/tripo_fighter.glb`, D284; the fight screen draws it too, D285) on the rigs;
`--clinch` writes the clinch poses built from grips instead (D286, `clinch-<name>.png`), the fence's too (D287: the
drive, spinning off, turning him, breaking); `--takedowns` writes the clinch takedowns from the clinch to the canvas
(D288, `takedown-<move>-<n>.png`, with the scramble and the sprawl); `--ground` writes the ground positions with their
grips (D289, `ground-<name>.png`), each stopped by the referee (D607) and a sweep rolling them over in steps (`ground-sweep-<n>.png`); `--subs` writes each
submission loose and tight and the man in it tapping (D366, `sub-<hold>_loose.png`, `sub-<hold>_tight.png`,
`sub-<hold>-tap.png`); `--moves` writes the scrambles, the ways up and standing up (D368) and the shots from range
and following him down (D369) key by key from the pose each starts in (`move-<move>-<x>.png`, the fence walk against
the fence); `--knockdowns` writes one man's falls and getting up (D370, D371: stiff, crumple, liver, leg and down the
fence) key by key and half way between (`knockdown-<kind>-<down|up>-<x>.png`); `--stuffs` writes what stops a takedown (D600):

    godot --script res://tools/rig_preview.gd -- --out=res://build/rig --stills
    godot --script res://tools/rig_preview.gd -- --out=res://build/clinch --clinch --body
    godot --script res://tools/rig_preview.gd -- --out=res://build/takedowns --takedowns --body
    godot --script res://tools/rig_preview.gd -- --out=res://build/ground --ground --body
    godot --script res://tools/rig_preview.gd -- --out=res://build/subs --subs --body
    godot --script res://tools/rig_preview.gd -- --out=res://build/moves --moves --body
    godot --script res://tools/rig_preview.gd -- --out=res://build/knockdowns --knockdowns --body
    godot --script res://tools/rig_preview.gd -- --out=res://build/stuffs --stuffs --body

Headless runners and utilities. `run_sim.gd` runs one placeholder fight (a kicker against a boxer) with no scene tree
and prints a summary; `--fights=N` runs N seeds and counts how they ended:

    godot --headless --script res://tools/run_sim.gd -- --seed=123
    godot --headless --script res://tools/run_sim.gd -- --fights=200

`balance.gd` is the balance harness (#18): many seeded fights for one or more pairs from `data/fighters/`, written to
`build/balance/balance.csv` (one line per fight) and `build/balance/summary.txt`, with the balance targets (D96, D97,
`docs/12` §4) marked MET, MISSED or INFO. It plays the fights in one Godot process per CPU core (`--jobs=N` for N,
`--jobs=1` for one; the CSV and summary are the same either way, D123, `docs/01` §2.3). 100 fights per pair takes about
1.5 minutes on one core, so well under a minute on four:

    godot --headless --script res://tools/balance.gd -- --fights=200 --pairs=kicker:boxer,check_red:check_blue
    godot --headless --script res://tools/balance.gd -- --seed=500 --ruleset=amateur_adult --out=build/amateur

Coaching bots (D12, `docs/01` §22.7): `--corners` runs every pair again with a bot in a corner, `--coach` says whose
(`red`, `blue`, or `both`, the default, one after the other). `none` is the engine on its own, `ideal` a good coach,
`spam` a random call every 1.5 s, `ai` the opponent's AI corner (D68), `mash:pressure` one call repeated as soon as it's
over (D257). `ideal:fire_back+pass` is the good coach with only those of its D257 moments (`ideal:` the corner from before
D257; the moments are `Corner.MOMENTS`). The summary then checks good coaching is worth +10–20% wins and spam less than
nothing, pooled over both corners, and each pairing's **Calls** line says what each call did (heard, taken, won the
exchange it was called for; `docs/01` §22.10). Wrestler vs Kicker, about 25 minutes:

    godot --headless --script res://tools/balance.gd -- --fights=100 --pairs=wrestler:kicker,kicker:wrestler --corners=none,ideal,spam,ai --coach=both

Drilled rules (#17, `docs/01` §23): `--rules=wrestler:catch_kick_and_shoot@80` runs every pair once more with those
fighters' rules (`fighter:rule@drilled`, comma-separated; a fighter's rules fill slots 1 and 2 in order) and reports what
they did to that fighter's wins, next to the same fights without rules.

The CSV columns are listed in `sim/balance/fight_summary.gd` (`FightSummary.COLUMNS`). The movement columns (D107,
`docs/01` §20.2) are shares of standing time: `fence_*` near the fence or pinned, `pinned_*` pinned, `centre_*` nearer the
centre than the opponent, and `chase` one fighter stepping back while the other steps in. `corner_red`/`corner_blue` name the bot in each corner
and `calls_red`/`calls_blue` count the calls it made, `call_outcomes_red`/`_blue` what each did (D257); `rules_red`/`rules_blue` name each fighter's drilled rules and
`fired_red`/`fired_blue` count how often they fired.

Each run also writes `run.json`: the arguments, the commit, a hash of `data/`, the Godot version, the time taken and the
computer time a simulated tick took (D250, `docs/01` §2.4). The summary gives win shares and the coaching and rule changes
with 95% ranges, and the `chosen_*` columns count who chose each fighter's moves (own AI, call, rule, command), and the `ai_*`
columns which part of his own AI did (defence, counter, combination, set-up, lead, cage, tied up, downed; D254).

`balance_compare.gd` compares two harness runs fight by fight, matched by pairing and seed (D250): how many fights played
out differently, win shares, draws and finishes before and after, and the change with its 95% range. Run both on the same
seeds:

    godot --headless --script res://tools/balance_compare.gd -- --before=build/before/balance.csv --after=build/balance/balance.csv --columns=shots_red

`mirror_check.gd` checks a fight has no corner built in (D252, `docs/01` §2.5): it plays `--red` vs `--blue` on `--seed`,
and the same two in the other corners with blue stepping first on the first tick (the two then take turns, D253), and prints
the tick where the two stop mirroring each other. The harness's `--blue-first` plays a whole run that way.

    godot --headless --script res://tools/mirror_check.gd -- --red=kicker --blue=boxer --seed=1

`playtest_report.gd` adds up the playtest's saved fights (#20, D118, `docs/playtests/README.md` §3): one CSV line per fight
(`game/playtest_report.gd`, `PlaytestReport.COLUMNS`) and a summary per playtest fight and per speed, with every fight
re-run from its file to check it replays:

    godot --headless --script res://tools/playtest_report.gd -- --dir=/path/to/all/fights --out=build/playtest

`camp.gd` runs a training camp on a fighter (#54, D125, `docs/02` §3.5): `--plan` is a `data/week_plans/` id for every
week, `--taper=N` swaps the last N weeks for the taper plan (default 1), and `--age`/`--potential` stand in for a fighter
file that doesn't give them. It prints each week (sessions done, skipped and missed hurt, peak and Sunday fatigue, biggest
gains), the injuries, the stats that moved with their grades, the style pushes and the fight-night fatigue. With
`--fights=N` it also plays N fights against `--opponent` (default the Kicker) as the fighter was and as the camp left them:

    godot --headless --script res://tools/camp.gd -- --fighter=wrestler --plan=wrestler --weeks=8 --fights=100
    godot --headless --script res://tools/camp.gd -- --fighter=kicker --plan=all_out --weeks=8 --taper=0 --seed=4

`career_curve.gd` runs a fighter through years of camps and prints their stat groups by age, the climb to the prime and
the decline after it (D136, `docs/02` §3.8), and writes `build/career/curve.csv`. `--start` sets every stat (0 keeps the
fighter file's), `--fights` is fights a year, `--camp` the weeks of each camp (the last is a taper fight week), `--plans`
the week plans a camp rotates through, and `--between=off` rests the weeks between camps instead of training them:

    godot --headless --script res://tools/career_curve.gd -- --fighter=wrestler --start=45 --age=18 --to=38 --potential=90
    godot --headless --script res://tools/career_curve.gd -- --between=off --plans=striker,balanced,speed,power --fighter=boxer

`career_check.gd` plays whole careers, camps and fights and offers and gym, simmed, and fails when they don't hold up: he can't win, his
Chin is gone, or he's grown too fast or slow (D535, `docs/02` §3.12). `--seeds` which careers, `--to` the age to stop at,
`--read` judges the reports in a folder together (CI plays four side by side). A career to 24 takes about a minute and a half on its own:

    godot --headless --path . --script res://tools/career_check.gd -- --seeds=1,2 --to=24

`golden.gd` plays the golden fights (#35, D122, `docs/01` §2.2), the four fights pinned in
`tests/golden/golden_fights.json`, and says which ones changed and how. With `--update` it pins the new results: do that
only when a change is meant to change fights, commit the file and say why in the PR.

    godot --headless --script res://tools/golden.gd
    godot --headless --script res://tools/golden.gd -- --update

`strike_sounds.gd` writes every strike's sounds (D190, `docs/06` §6.8) to `build/strike_sounds/` as WAV files: one per
strike (connected, missed, blocked with a pause between), `all_strikes.wav` with every strike in turn, and
`fence_rattle.wav` with the fence's rattle when a man is slammed into it (D287) and `takedown_thud.wav` with a
takedown's landing (D288). `--only` picks
some:

    godot --headless --script res://tools/strike_sounds.gd
    godot --headless --script res://tools/strike_sounds.gd -- --only=jab,leg_kick

`matchups.gd` builds the style matchup table the world's other fights are rolled from (D353, `docs/03` §12.3): every
style against every other on the fight engine (`--fights=` a pair, 60 by default in the shipped table, about 25 minutes
on 4 cores), fitted into each pair's edge at an even level and the worth of a point of average stat, with how each
style's wins and losses end and in which round. It writes `data/world/matchups.json` and prints how many pairs the
model gets inside the engine's 95% range. Rebuild it when fights change.

    godot --headless --script res://tools/matchups.gd -- --fights=60

`ai_duel.gd` tests a change to the fighting AI (D510, `docs/01` §48.4): the AI in one corner against the same AI with a part
switched off (`--without=arc`) or a number changed (`--with=worth_pull:0.3 --other=worth_pull:0.2`) in the other, the same
two fighters and the same seed played both ways round. It prints the win rate with its 95% range and who gains.

    godot --headless --script res://tools/ai_duel.gd -- --pairs=all --fights=3 --without=arc

`move_worth.gd` learns what every move is worth in every spot from the fighters' own fights and writes
`data/ai/move_worth.json`, which the fighting AI reads (D511, `docs/01` §48.3). Rebuild it when moves change (about 7
minutes on 4 cores).

    godot --headless --script res://tools/move_worth.gd -- --fights=12 --seed=601

`world_check.gd` is the 30-year check (D359, `docs/03` §12.9) for more seeds than the test runs: a new career's world
played 30 years with a stand-in of his own, each seed's 5-year lines printed with anything out of bounds (about 25 s a
seed; exits 1 if any seed is out).

    godot --headless --script res://tools/world_check.gd -- --seeds=3,7,11

`film_preview.gd` shows the film study minigame (D410, `docs/03` §13.4) on a man of a style, the tape started at once and
the naming panel at the end with `--name`, so its look can be checked. Needs a display:

`sprawl_preview.gd` shows the sprawl reflex minigame (D411, `docs/03` §13.5) with the drill started at once, sprawling on
every shot with `--sprawl` and biting on every feint too with `--bite`, at `--level=` Takedown defence, so its look can be
checked. Needs a display:

    godot --path . --fixed-fps 24 --write-movie build/sprawl/frame.png --script res://tools/sprawl_preview.gd -- --level=50 --sprawl

`bag_preview.gd` shows the heavy bag minigame (D412, `docs/03` §13.6) with the round played perfectly (every shot loaded
to meet the bag as it swings back), at `--power=` and `--fatigue=`, so its look can be checked. Needs a display:

    godot --path . --fixed-fps 24 --write-movie build/bag/frame.png --script res://tools/bag_preview.gd -- --power=50 --seconds=6

`pads_preview.gd` shows the Thai pads minigame (D413, `docs/03` §13.7) with the round played perfectly (every pad struck
`--react=` seconds after it goes up, default 0.15), at `--kicking=`, `--fatigue=` and `--seed=`, so its look can be
checked. Needs a display:
    godot --path . --fixed-fps 24 --write-movie build/pads/frame.png --script res://tools/pads_preview.gd -- --kicking=70 --seconds=8

    godot --path . --fixed-fps 24 --write-movie build/film/frame.png --script res://tools/film_preview.gd -- --style=kicker --seconds=8 --name

`contact_audit.gd` checks final limb segments against the other torso in seven canonical ground/clinch
poses. It writes JSON diagnostics; `--stills` also captures two camera angles in the real scene.
This measures the existing torso capsule, not complete mesh collisions.
Add `--action=ground_elbow` or `--action=bottom_elbow --who=1` to inspect a held contact pose in
each legal position. The captures hide overhead labels so they do not obscure the joints.
Use `--motion` instead of `--stills` to also save each strike's windup, contact, recovery and return to
the hold as 20 fps JPEG sequences, from both camera angles.

    godot --headless --path . --script res://tools/contact_audit.gd -- --out=res://build/contact-audit.json
    godot --path . --script res://tools/contact_audit.gd -- --stills --out=res://build/contact-audit.json


`godot --path . --script res://tools/defence_preview.gd -- --out=res://build/defence --motion`
captures blocked crosses, staged body-kick covers and checked leg kicks in the final fight view from
two angles (D428). `--motion` adds 20 fps JPEG sequences from 60 Hz updates, including wind-up and
return to guard; outcomes are revealed at contact. Body cover is an explicitly arranged preview:
live simulation currently marks only head shots as covered. The tool does not change those rules.
