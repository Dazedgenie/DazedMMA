class_name ArenaView
extends Node3D
## The local-fight-night view (docs/13): a low-poly octagon seen through a
## three-quarter perspective camera, the two fighters (FighterFigure), the range or
## position tag on the canvas between them, and the camera moving in for the clinch
## and the ground. Presentation only: it reads the fight through the FightDriver.
##
## Sim spots are metres on the canvas: sim (x, y) is 3D (x, 0, y), the cage's centre
## is the origin, and the fence panels face the axes and diagonals (Octagon.NORMALS).
## The debug overlay (F3) adds what the old top-down cage view (D106) showed: the
## near-the-fence and pinned lines and the distance each fighter is walking toward.

const FIGHTER_COLOURS: Array[Color] = [Color("#e8484a"), Color("#3d8bff")]
## Vertical metres of view at the focus point, standing, in the clinch, and on the ground.
const ZOOM_STANDING: float = 5.8
const ZOOM_CLINCH: float = 4.8
const ZOOM_GROUND: float = 4.6
## How fast the camera follows and zooms (per second).
const CAMERA_SPEED: float = 2.5
## The camera follows this share of the way from the cage's centre to the fighters.
const FOLLOW_SHARE: float = 0.85
## Lower three-quarter view, about 28° down; enough elevation to read grappling.
const CAMERA_FROM := Vector3(1.0, 0.76, 1.0)
## Standing, the camera eases round the cage to see the two side-on (D361): when the line between them is
## more than about 40° off square to the view (side-on-ness, the sine of the angle between them, under
## CAMERA_SIDE_ON_BELOW) it turns to square them up again, at most CAMERA_SWING_MAX radians either way of
## CAMERA_FROM (so it stays on the side whose fence is cut down to a rail), at CAMERA_TURN_SPEED (per second).
## Off the feet it eases back to CAMERA_FROM, where the clinch and ground are laid out for.
const CAMERA_SIDE_ON_BELOW: float = 0.65
const CAMERA_SWING_MAX: float = 0.7
const CAMERA_TURN_SPEED: float = 1.4
## Where the swing can't square them up, the camera climbs: from nothing at CAMERA_RISE_BELOW side-on-ness to
## CAMERA_RISE_MAX radians more above them at CAMERA_RISE_FULL and less (D361).
const CAMERA_RISE_MAX: float = 0.35
const CAMERA_RISE_BELOW: float = 0.85
const CAMERA_RISE_FULL: float = 0.6
## The skinned body the fighters are drawn with (D285); "" draws today's faceted pieces.
const BODY := SkinnedBody.TRIPO_BODY
const TAG_COLOURS := {
	"out": Color("#adb5bd"), "long": Color("#69db7c"), "mid": Color("#ffd43b"),
	"pocket": Color("#ffa94d"), "clinch": Color("#da77f2"),
}
const TAG_NAMES := { "out": "Out of range", "long": "Long range", "mid": "Mid range", "pocket": "Pocket", "clinch": "Clinch" }
## Where the top fighter is against the man underneath in each ground position (D210), in the bottom man's
## own frame: `at` is (metres from his hips toward his feet, metres to his side; negative along is toward
## his head; positive across is his side away from the camera) and `face` the way the top man faces
## (Vector2(1, 0) faces the same way as him, toward his feet). He lies across the screen, or with
## `facing_camera` sits facing it.
## The sim only knows the two are tangled up; the view lays them out. A position not here (and leg locks)
## keeps them face to face, as the sim has them.
const GROUND_LAYOUTS := {
	"full_guard": { "at": Vector2(0.55, 0.0), "face": Vector2(-1.0, 0.0) },
	"half_guard": { "at": Vector2(0.2, 0.25), "face": Vector2(-1.0, -0.45) },
	"side_control": { "at": Vector2(-0.35, 0.55), "face": Vector2(0.0, -1.0) },
	"mount": { "at": Vector2(-0.2, 0.0), "face": Vector2(-1.0, 0.0) },
	"back_control": { "at": Vector2(-0.5, 0.0), "face": Vector2(1.0, 0.0), "facing_camera": true },
	"crucifix": { "at": Vector2(-0.55, 0.45), "face": Vector2(0.4, -1.0) },  # Across him from the head side (D264).
}
## The man underneath lies across the screen, feet turned this far (radians) away from the camera (D210).
const LIE_TURN: float = 0.45
## How fast a fighter slides and turns to his spot in a new position (per second).
const LAYOUT_SPEED: float = 6.0
## Space for the two leaning torsos in the clinch; affects only their drawn positions. Chest to chest, close
## enough for an underhook to reach round his back (D282, was 0.82).
const CLINCH_BODY_GAP: float = 0.68
## The clinch from the rig (D286): with skinned bodies, a clinch where both men are holding or fighting for
## grips is posed by ClinchPair on two hidden rigs, and the bodies follow those. The fence's moves are posed
## there too (D287): the drive, being held flat on it and working off it, the break, and the turns (played
## over TURN_SECONDS). The clinch takedowns play from the rig too (D288, _pose_takedown); any other move is
## drawn from today's figures; a strike (CLINCH_STRIKES) keeps the pose with only the striking limb from today's
## figure. The change either way, and from one grip to the next, eases over CLINCH_EASE seconds.
const CLINCH_POSE_MOVES: Array[String] = ["pummel", "strip_grip", "collar_tie", "fence_drive", "turn_him", "spin_off",
	"clinch_break", "head_post", "swat_post"]
## Strikes in the clinch thrown from the rig's pose: only the striking arm or leg follows today's figure.
const CLINCH_STRIKES: Array[String] = ["knee", "short_hook", "short_uppercut", "elbow", "short_body_hook"]
const CLINCH_EASE: float = 0.25
## A turn on the fence or a spin-off (D287): the two go round each other over this many seconds.
const TURN_SECONDS: float = 0.6
## How far apart the two heads stay while they're tied up (metres, from the top of one neck to the other's).
const HEADS_APART: float = 0.26
## The share of a recorded turn they get into step over before going round (D614).
const TURN_SETS_OFF: float = 0.25
## The fence giving where a man is held on it (D287): it bows PRESS_DEPTH metres while he is pressed there; a
## slam into it (a drive or a turn ending with him pinned) bows it up to SLAM_DEPTH more (times how hard),
## springing back at SLAM_HZ with SLAM_DAMPING (0 rings for ever, 1 no bounce). He sinks in with it.
const PRESS_DEPTH: float = 0.03
const SLAM_DEPTH: float = 0.09
const SLAM_HZ: float = 6.0
const SLAM_DAMPING: float = 0.3
## How hard a slam is: a drive's from DRIVE_SLAM_MIN (barely moved) to 1 (driven SLAM_FULL_AFTER metres or
## more), a turn's TURN_SLAM.
const DRIVE_SLAM_MIN: float = 0.5
const SLAM_FULL_AFTER: float = 1.0
const TURN_SLAM: float = 0.7
## Clinch takedowns from the rig (D288): a double leg, trip, hip throw or guard pull in the clinch plays
## TakedownPair's path, falling through the attempt and landing when it works; the bodies ease into it over
## TAKEDOWN_EASE, back to the clinch over STUFF_EASE when it is stopped, down into the sprawl over SPRAWL_SECONDS,
## and from the landing to today's figures over LAND_EASE. Near the fence each pose along the way is moved in
## to keep FENCE_SPOTS on both men FENCE_GAP metres inside it.
const TAKEDOWN_EASE: float = 0.15
## Into and out of a recorded takedown (D612).
const RECORDED_EASE: float = 0.2
const STUFF_EASE: float = 0.3
## Kept down (D603): seconds each part of the way back down takes (to sitting, then flat), and how far in from the
## fence walk's frame his hips lie once he's slid down it (metres).
const HAUL_SECONDS: float = 0.3
const DOWN_FENCE_HIPS: float = 0.55
const SPRAWL_SECONDS: float = 0.3
## Stopped takedowns (D600): easing into what stopped it, and out of it when either man starts something new.
const STOP_EASE: float = 0.12
const CUT_EASE: float = 0.2
## Metres a second the two walk back to where the sim has them after getting up somewhere else (D602).
const STAND_SHIFT_SPEED: float = 1.1
## Metres a second two moved in off the wire are let back toward it once there's room (D602).
const CAGE_LET_BACK: float = 0.9
## Radians a second they circle back round to the sides the sim has them on, when they got up on the others.
const STAND_TURN_SPEED: float = 2.2
## Pressed on the fence off a shot, he comes up off it into the clinch over this long.
const PRESSED_EASE: float = 0.45
const LAND_EASE: float = 0.45
const FENCE_GAP: float = 0.06
const FENCE_SPOTS: Array[String] = ["head", "back_of_head", "chin", "back", "lower_back", "seat", "chest", "belly"]
## D422: surface allowances around the final body's joints, in metres. Include toes beyond the ankle.
const FENCE_BONES := {
	"Hips": 0.14, "Spine1": 0.18, "Spine2": 0.18, "Head": 0.13,
	"LeftArm": 0.09, "RightArm": 0.09, "LeftForeArm": 0.07, "RightForeArm": 0.07,
	"LeftHand": 0.09, "RightHand": 0.09, "LeftUpLeg": 0.11, "RightUpLeg": 0.11,
	"LeftLeg": 0.09, "RightLeg": 0.09, "LeftFoot": 0.07, "RightFoot": 0.07,
	"LeftToeBase": 0.07, "RightToeBase": 0.07,
}
const FENCE_SOLVE_PASSES: int = 8
const TAKEDOWN_ENDED := "takedown ended"
## The ground positions from the rig (D289): full guard, half guard, side control, mount, the back and the
## crucifix are posed by GroundPair on the hidden rigs, laid out as today's figures lay them out (lay_out), with
## the grips held and ground and pound thrown from the pose. A new position eases in over GROUND_EASE, a grip
## over CLINCH_EASE. Standing up and getting up are posed as moves of their own (D368, below); a submission locked
## in by SubmissionPair (D366).
const GROUND_EASE: float = 0.4
## A man knocked down (D370, D371) is posed from the rig (KnockdownPose): into the fall over DOWN_EASE_IN and back to
## today's figure, on his feet, over DOWN_EASE_OUT.
const DOWN_EASE_IN: float = 0.1
const DOWN_EASE_OUT: float = 0.3
## With no room behind him for the way the shot sends him, the fall turns this far (radians) either way to find room;
## with none there either he goes down the fence (KnockdownPose "fence").
const KNOCKDOWN_ROOM_TURNS: Array[float] = [0.0, 0.6, -0.6]
## Moves on the ground posed as moves of their own (D368, ScramblePair), not as the position, until they're over.
const GROUND_UNPOSED: Array[String] = ["stand_up", "get_up"]
## Scrambles, getting up and standing up from the rig (D368): the scramble is posed as both men on their knees
## (ScramblePair.kneeling), and the scramble for the top, getting up out of it, getting up from underneath (the
## technical stand-up, or up the fence when his back is on it) and standing up from the top play ScramblePair's
## paths like the clinch takedowns, from the pose the rig drew last. The shots from range (D369: the double leg
## and the catch-kick single) and following him down play ShotPair's from the two standing apart.
const OPEN_SHOTS: Array[String] = ["double_leg", "catch_kick_single", "follow_down"]
## The kicks at a man who is down that he goes round to his head for (D623).
const ROUND_KICKS: Array[String] = ["soccer_kick", "stomp"]
## He comes at the head from at least this far off the line of the body (radians), and takes this long back (seconds).
const ROUND_OFF: float = 1.35
const ROUND_BACK: float = 0.6
## How wide of a straight line he goes, there and back (metres).
const ROUND_WIDE: float = 0.35
## The takedowns whose stops are posed (StuffPair, D600).
const TAKEDOWNS: Array[String] = ["double_leg", "catch_kick_single", "outside_trip", "hip_throw", "guard_pull"]
## A sweep, a bridge or getting out from under the back (GroundPair.ROLLS) rolls them over in this many seconds.
const ROLL_SECONDS: float = 1.85
## Changing to a ground position beside the one they're in takes this long (D619).
const SHIFT_SECONDS: float = 0.9
## When the man who came up on top is already hitting him, what's left of the roll takes this long (D605).
const ROLL_HURRY: float = 1.35
## A ground strike is cocked over this share of its telegraph and wind-up and thrown over the rest (D289).
const COCK_SHARE: float = 0.65
## Submissions from the rig (D366): a hold once locked in is posed by SubmissionPair, loose to tight as the danger
## meter fills (shown at DANGER_SPEED of the way to it a second, so a beat's jump slides). It eases in over
## HOLD_EASE and out of an escape over CLINCH_EASE, a standing guillotine sits back into the guard over PULL_EASE,
## and a tap at the finish plays for TAP_SECONDS (the result waits that long, game/main.gd).
const HOLD_EASE: float = 0.35
const PULL_EASE: float = 0.6
const DANGER_SPEED: float = 3.0
const TAP_SECONDS: float = 1.4
## D424: disengage hands/hooks before separating, within the existing finish hold.
const RELEASE_GRIP_SECONDS: float = 0.4
const RELEASE_SPACE_SECONDS: float = 0.65
const RELEASE_HAND: float = 0.22
const RELEASE_HOOK: float = 0.24
const RELEASE_SPACE: float = 0.16
const RELEASE_OUT: float = 0.1
const RELEASE_LIFT: float = 0.06
const RELEASE_LOWER: float = 0.25
const RELEASE_HEAD_LIFT: float = 0.2
const RELEASE_FOOT_SPREAD: float = 0.13
const RELEASE_KNEE_UP: float = 0.6
## The finish (D374): a fight won by a knockout, a stoppage or a submission holds on the cage this many seconds,
## the referee jumping in and waving it off (and the tap first after a submission), before the result comes up.
const FINISH_HOLD: float = 3.0
## A fight stopped on the feet (D606): the winner backs off this far (metres) over this long (s) as the referee comes in.
const STOP_BACK: float = 0.75
const STOP_BACK_SECONDS: float = 1.1
## Stopped on the ground (D607): how long after the stoppage the man on top lets go (s), and how long he takes kneeling up.
const STOP_GROUND_FROM: float = 0.45
const STOP_GROUND_SECONDS: float = 0.9
## How long the breathing and working takes to come in once they're tied up, and to go (s, D609).
const STIR_EASE: float = 0.5
const FINISHES: Array[String] = [FightSim.RESULT_KO, FightSim.RESULT_TKO, FightSim.RESULT_SUB]
## The tag grows this much when the range or position changes, then settles (docs/06 §2).
const TAG_BUMP: float = 1.7
## Standing, the sim's ranges are wider than a person's reach (pocket up to 1.5 m, long range 3 m apart), so
## the view draws the gap at human scale (D281): a gap of DRAWN_FROM metres or less is drawn as it is, each
## metre more out to DRAWN_UNTIL is drawn as DRAWN_SHARE of a metre, and beyond that a metre is a metre again.
const DRAWN_FROM: float = 0.9
const DRAWN_SHARE: float = 0.45
const DRAWN_UNTIL: float = 3.0
## A strike thrown out of range (the sim says "out of range") steps in this much less than it would need.
const SHORT_BY: float = 0.3
## The most a strike steps in (metres), and the closest two stepping strikers get (D281); one man stepping in
## alone gets as close as his strike's contact if that is closer (D360).
const LUNGE_MAX: float = 0.75
const LUNGE_CLOSEST: float = 0.85
const GIVES_GROUND: float = 0.3

## A man was slammed into the fence (D287), `strength` 0–1: the fence rattles (StrikeSounds.play_rattle).
signal fence_slammed(strength: float)
## A takedown landed on the canvas (D288), `strength` 0–1: a thud (StrikeSounds.play_thud).
signal takedown_landed(strength: float)
## The tap at the end of a fight won by a submission has been shown (D366): the result can come up.
signal tapped
## A finish has been held on the cage long enough (D374, FINISH_HOLD): the result can come up.
signal finish_shown
## A habit of his the player hadn't found went off often enough in this fight to find it (D401, Scouting.Watch).
signal tell_spotted(tell: Dictionary)

var driver: FightDriver
var camera: Camera3D
var figures: Array[FighterFigure] = []
## The two hidden rigs that pose the clinch for the bodies (D286), and the clinch pose shown ("" none).
var _clinch_rigs: Array[FighterRig] = []
var _clinch_shown: String = ""
## The fence (D287): the last clinch pose shown ([pair, frame] from ClinchPair.effective, or empty); a turn under
## way ({from, left, slam}); who was held on the fence last frame; a drive under way last frame and how far it
## has gone; the fence's bow {at, depth, speed}.
var _clinch_last: Array = []
var _turn: Dictionary = {}
var _held_was: int = -1
var _drive_was: bool = false
var _drive_travel: float = 0.0
var _drive_from := Vector2.ZERO
var _bow := {"at": Vector3.ZERO, "depth": 0.0, "speed": 0.0}
## A clinch takedown under way (D288): {by, action, path (TakedownPair keys), x (how far along it), state
## "attempt", "landing" or "sprawl", left (seconds of the landing or the sprawl), from (x it started from)}.
var _takedown: Dictionary = {}
## Where the view draws the ground position away from the sim's spots after a takedown landed somewhere else
## (D288: a hip throw puts him on the far side), until they are back on their feet.
var _ground_shift := Vector2.ZERO
## The ground from the rig (D289): the position it is posing ("" none: where + who is on top), its frame and
## the side of him the top man is on, kept while the position lasts so the pose doesn't swing round when the sim
## nudges their spots.
var _ground_key: String = ""
var _ground_frame := Transform3D.IDENTITY
var _ground_far: float = -1.0
## The last ground pose shown, [pair, frame, the man on top], and a roll under way ({from: that, left}).
var _ground_last: Array = []
var _roll: Dictionary = {}
var _roll_leg_settle: float = 0.0
## Where the two were drawn against where the sim has them as they got back to their feet (D602): walked off at
## STAND_SHIFT_SPEED, rather than both sliding across the canvas at once.
var _stand_shift := Vector2.ZERO
var _stand_turn: float = 0.0
## A round has ended: the next is cut to (D602), the two in their corners, not slid there from where they were.
var _round_cut: bool = false
## How far _keep_bodies_in_cage moved the two in off the wire last frame (D602).
var _cage_push := Vector2.ZERO
## The push still on them, let off at CAGE_LET_BACK.
var _cage_held := Vector2.ZERO
var _regrip_path: Array = []
var _regrip_grips: Array = []
var _regrip_time: float = 0.0
var _regrip_frame := Transform3D.IDENTITY
## A hold posed from the rig (D366): {action, attacker, built (SubmissionPair.build), frame, danger shown, pulled},
## kept after the fight ends in a submission so the tap can play; the tap's seconds so far (-1 none).
var _hold_pose: Dictionary = {}
var _tap_time: float = -1.0
## The scramble from the rig (D368): the pose shown, [pair, frame, the man posed as "a"], kept while it lasts so
## the pose doesn't swing round when the sim nudges their spots.
var _scramble_last: Array = []
## Each man's knockdown being posed from the rig (D370): {data (the KNOCKDOWN event's), tick, ground (true: he was
## dropped on the ground), and once it's laid out kind, down (the fall's [spec, frame] keys), up (getting up's),
## seconds (his time down), after (seconds shown since the fight ended)}; empty while he's on his feet.
var _downed: Array[Dictionary] = [{}, {}]
## How far each man has come round to the head of a man who's down to kick it (0 to 1), and the spot he kicks from (D623).
var _round_to: Array[float] = [0.0, 0.0]
var _round_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _round_head: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _round_hips: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## Which way the last shot that landed on each man turned his head (+1, -1, 0 for a straight shot), for the fall.
var _last_hit_turn: Array[float] = [0.0, 0.0]
## The referee (D373), with the skinned bodies only; and a finish being held on the cage (D374): {result, winner,
## seconds (shown since it ended), shown (finish_shown sent)}, empty until a fight ends inside the distance.
var referee: Referee
var _finish: Dictionary = {}
## The two tied up breathing and working (D609): off for a check that needs a pose held exactly.
var stirring: bool = true
## How much of it shows (0 to 1), how hard a hold is being fought, their clock, and each man's breath (his own start, so
## they never breathe together).
var _stir: float = 0.0
var _stir_effort: float = 0.0
var _stir_clock: float = 0.0
var _stir_breath: Array[float] = [0.0, 0.4]
## The moments before, between and after the rounds (D390-D394), when the bodies and the referee can play them.
var ceremony: Ceremony
## A round has ended with cuts for the cutman to close: at once, or once he's had a moment on the stool (D391).
var _cuts_open: bool = false
var _snap_view: bool = false
## What the fight has done to each man's body (D375-D378), drawn on the skinned bodies only; and the blood spots it
## has left on the canvas.
var marks: Array[BodyMarks] = []
var _blood_spots: Array[MeshInstance3D] = []
var _spot_rng := RandomNumberGenerator.new()
## Light up scouted tells (D51): a toggle so the playtest can compare cue on and off.
var tell_cues: bool = true
## In a career fight (D401): which of his habits are found and get the cue, counting the rest as they go off. null
## (Quick fight): every tell is cued.
var tell_watch: Scouting.Watch = null
## A training drill (the sprawl reflex, D411), not a fight: no move names over their heads (reading the move is the
## drill), no range tag and no referee. Set it before watch().
var drill: bool = false
## A fight behind the title screen (D434, TitleBackdrop): no move names over their heads and no range tag, so it reads
## as a picture behind the menu; the referee stays. Set it before watch().
var backdrop: bool = false
## The dimmed hall behind the screens off the fight (D435, OffCage): with no fight to watch, the camera drifts slowly
## round the empty cage, pulled back to take in the seats, instead of standing still.
var hall_drift: bool = false
## The hall's drift: how fast it turns (radians a second) and how far back it stands against standing's zoom.
const HALL_TURN_SPEED: float = 0.06
const HALL_ZOOM: float = 1.6
var _hall_turn: float = 0.0
## The camera turned this far round from where it would stand (radians) and standing this share of its distance: the
## finish's replay from another angle, closer in (D436, FinishReplay).
var view_turn: float = 0.0
var view_zoom: float = 1.0
## The camera turned by hand (D472–D476, FreeCamera): main feeds it the right-drag, wheel and keys. The fighters are
## still laid out from camera_swing, the camera's own; only the camera's aim takes the hand's.
var free_cam := FreeCamera.new()
## Where the camera is aimed this frame, the hand's turn included (radians, as camera_from takes them).
var aimed_swing: float = 0.0
var aimed_rise: float = 0.0
var debug_marks: bool = false:
	set(value):
		debug_marks = value
		if _debug != null:
			_debug.visible = value

var _tag: Label3D
var _tag_text: String = ""
var _tag_scale: float = 1.0
var _focus := Vector3.ZERO
var _zoom: float = ZOOM_STANDING
var _debug: Node3D
var _want_rings: Array[MeshInstance3D] = []
## Per fighter: the tell's limb and how many fight ticks it stays lit.
var _tell_limb: Array[String] = ["", ""]
var _tell_until: Array[int] = [-1, -1]
## Per fighter, smoothed: how far the view moves him off his sim spot, and the way he faces (radians).
var _offset: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _facing: Array[float] = [0.0, 0.0]
var _facing_set: bool = false
var _venue: LocalVenue


func _ready() -> void:
	_build_cage()
	_build_camera()
	_tag = FighterFigure._label(48)
	_tag.position = Vector3(0.0, 0.05, 0.0)
	add_child(_tag)
	_debug = Node3D.new()
	_debug.visible = debug_marks
	add_child(_debug)
	_build_debug_marks()


## Starts showing a fight (null clears the canvas).
func watch(p_driver: FightDriver) -> void:
	if driver != null and driver.sim.event_emitted.is_connected(_on_event):
		driver.sim.event_emitted.disconnect(_on_event)
	for f in figures:
		f.queue_free()
	figures.clear()
	for rig in _clinch_rigs:
		rig.queue_free()
	_clinch_rigs.clear()
	_clinch_shown = ""
	_clinch_last = []
	_turn = {}
	_held_was = -1
	_drive_was = false
	_bow = {"at": Vector3.ZERO, "depth": 0.0, "speed": 0.0}
	_takedown = {}
	_ground_shift = Vector2.ZERO
	_ground_key = ""
	_ground_last = []
	_roll = {}
	_roll_leg_settle = 0.0
	_cage_push = Vector2.ZERO
	_cage_held = Vector2.ZERO
	_stand_shift = Vector2.ZERO
	_stand_turn = 0.0
	_round_cut = false
	_hold_pose = {}
	_tap_time = -1.0
	_scramble_last = []
	_downed = [{}, {}]
	_last_hit_turn = [0.0, 0.0]
	_finish = {}
	_cuts_open = false
	marks = []
	for spot in _blood_spots:
		spot.queue_free()
	_blood_spots = []
	if referee != null:
		referee.queue_free()
		referee = null
	if ceremony != null:
		ceremony.queue_free()
		ceremony = null
	_tell_limb = ["", ""]
	_tell_until = [-1, -1]
	_offset = [Vector2.ZERO, Vector2.ZERO]
	_facing_set = false
	free_cam.clear()  # Each fight (and each replay of a finish) starts on the normal camera.
	driver = p_driver
	_tag.visible = driver != null
	if driver == null:
		return
	for i in driver.sim.fighters.size():
		var southpaw: bool = driver.sim.fighters[i].profile.get("stance", "orthodox") == "southpaw"
		var figure := FighterFigure.new(FIGHTER_COLOURS[i], southpaw, i)
		add_child(figure)
		if BODY != "":
			figure.use_body(BODY, driver.sim.fighters[i].profile)  # Drawn as that man (D364).
		figures.append(figure)
	for i in figures.size():
		figures[i].opponent = figures[1 - i]  # Strikes aim at the other man (D281).
	if figures.size() == 2 and figures[0].body != null and figures[1].body != null:
		for figure in figures:
			var rig := FighterRig.new(figure.colour)
			add_child(rig)
			rig.visible = false  # Only the bodies show it.
			rig.fit(figure.body.measure())
			_clinch_rigs.append(rig)
		for i in figures.size():
			marks.append(BodyMarks.new(driver.sim.fight_seed * 2 + i))
			figures[i].body.set_damage(marks[i])
		_spot_rng.seed = hash([driver.sim.fight_seed, "blood spots"])
		referee = Referee.new()
		add_child(referee)
		if not drill and referee.setup(driver.sim.fight_seed):
			var men: Array[Vector2] = [driver.shown_pos(0), driver.shown_pos(1)]
			var middle: Vector2 = (men[0] + men[1]) / 2.0
			referee.place(Referee.watch_spot(men, Referee.STANDING_OFF, middle + Vector2(0, 8), middle), middle)
		else:
			referee.queue_free()
			referee = null
		if referee != null:
			ceremony = Ceremony.new()
			add_child(ceremony)
			ceremony.setup(self)
	driver.sim.event_emitted.connect(_on_event)
	_focus = Vector3.ZERO
	_zoom = ZOOM_STANDING
	camera_swing = 0.0
	_swing_want = 0.0
	camera_rise = 0.0
	_rise_want = 0.0
	_tag_text = ""


func _process(delta: float) -> void:
	free_cam.advance(delta)
	if driver == null:
		_place_camera(delta)
		return
	var sim: FightSim = driver.sim
	if ceremony != null and ceremony.active():
		_play_moment(sim, delta)
		return
	_tag.visible = true
	close_cuts()
	var spots: Array[Vector2] = [driver.shown_pos(0), driver.shown_pos(1)]
	var placed: Array[Dictionary] = ground_spots(sim, spots)
	if sim.situation.phase != PositionLibrary.PHASE_GROUND:
		_ground_shift = Vector2.ZERO
	if sim.situation.is_standing():
		var drawn: Array[Vector2] = standing_spots(spots)
		for i in placed.size():
			placed[i].at = drawn[i]
	else:
		for i in placed.size():
			placed[i].at += _ground_shift
	var k: float = 1.0 - exp(-LAYOUT_SPEED * delta)
	if sim.situation.phase == PositionLibrary.PHASE_GROUND:
		_stand_shift = Vector2.ZERO
		_stand_turn = 0.0
	_stand_shift = _stand_shift.move_toward(Vector2.ZERO, STAND_SHIFT_SPEED * delta * driver.motion_rate())
	_stand_turn = move_toward(_stand_turn, 0.0, STAND_TURN_SPEED * delta * driver.motion_rate())
	var shown: Array[Vector2] = []
	for i in figures.size():
		var want: float = placed[i].facing
		_offset[i] = _offset[i].lerp(placed[i].at - spots[i], k if _facing_set else 1.0)
		_facing[i] = lerp_angle(_facing[i], want, k) if _facing_set else want
		shown.append(spots[i] + _offset[i])
	if sim.situation.is_standing() and figures.size() == 2:
		shown = strike_spots(sim, shown, [figures[0].knock, figures[1].knock], driver.alpha())
		shown = _round_to_the_head(sim, shown, delta * driver.motion_rate())
	if figures.size() == 2:
		shown = stood_up(shown, _stand_shift, _stand_turn)
	var motion: float = delta * driver.motion_rate()
	if _finish_on_feet(sim):
		motion = delta  # The fight's clock has stopped but the men haven't (D606).
		shown = stopped_spots(shown, int(_finish.winner), float(_finish.seconds))
	_side_labels()
	for i in figures.size():
		var at: Vector2 = shown[i]
		figures[i].label_scale = zoom_share()
		figures[i].stopped = float(_finish.seconds) if _finish_on_feet(sim) else -1.0
		figures[i].stopped_winner = int(_finish.get("winner", -1)) == i
		var looks: Vector2 = Vector2.from_angle(_facing[i] + _stand_turn)
		if _round_to[i] > 0.0 and sim.situation.is_standing() and at.distance_to(_round_head[i]) > 0.01:
			looks = looks.slerp(at.direction_to(_round_head[i]), smoothstep(0.0, 0.7, _round_to[i]))
		figures[i].show_state(sim, i, at, at + looks, delta, motion)
		figures[i].show_tell(_tell_limb[i] if tell_cues and sim.now <= _tell_until[i] else "")
		if drill or backdrop:
			figures[i].hide_overhead()
	_stir_bodies(sim, delta)
	_pose_clinch(sim, delta)
	_move_referee(sim, delta)
	_show_marks(sim, delta)
	_hold_finish(delta)
	_facing_set = true
	var middle: Vector2 = (spots[0] + spots[1]) / 2.0 + _ground_shift + _stand_shift
	_show_tag(sim, middle, delta)
	# While a hold is locked in, the HUD's danger meter names it, just where the words would sit (D466).
	_tag.visible = not drill and not backdrop and (not hud_names_holds or sim.hold().is_empty())
	_place_camera(delta, middle, sim, shown)
	if _venue != null:
		_venue.show_near_fence(shown, delta, camera.position)
	if debug_marks:
		for i in _want_rings.size():
			var want: float = sim.last_wanted_distance(i)
			_want_rings[i].visible = want > 0.0 and sim.situation.is_standing()
			var o: Vector2 = spots[1 - i]
			_want_rings[i].position = Vector3(o.x, 0.03, o.y)
			_want_rings[i].scale = Vector3(want, 1.0, want)


## True once a fight has been stopped on the feet, while the finish is held (D606).
func _finish_on_feet(sim: FightSim) -> bool:
	return not _finish.is_empty() and int(_finish.winner) in [0, 1] and String(_finish.result) != FightSim.RESULT_SUB \
		and (sim.situation.is_standing() or sim.situation.position == PositionLibrary.CLINCH)


## The two at `spots`, `seconds` after the fight was stopped on the feet (D606): the winner backing off, the beaten man
## where he was.
static func stopped_spots(spots: Array[Vector2], winner: int, seconds: float) -> Array[Vector2]:
	var out: Array[Vector2] = spots.duplicate()
	var away: Vector2 = (spots[winner] - spots[1 - winner]).normalized()
	out[winner] = Octagon.keep_inside(spots[winner] + away * STOP_BACK * smoothstep(0.0, STOP_BACK_SECONDS, seconds))
	return out


## The two standing at `spots` as they're drawn just after getting up (D602): round their middle by `turn` and off to
## the side by `shift`, so they carry on from where they got up.
static func stood_up(spots: Array[Vector2], shift: Vector2, turn: float) -> Array[Vector2]:
	var middle: Vector2 = (spots[0] + spots[1]) / 2.0
	return [middle + (spots[0] - middle).rotated(turn) + shift, middle + (spots[1] - middle).rotated(turn) + shift]


## The cutman closes the cuts after a round (D376): once a break.
func close_cuts() -> void:
	if not _cuts_open:
		return
	_cuts_open = false
	for marked in marks:
		marked.cornered()


## True when the moments before, between and after the rounds can be shown (D390): the bodies and the referee are
## drawn.
func can_play_moments() -> bool:
	return ceremony != null


## Plays a moment (Ceremony.INTRO, CORNERS, OUT or VERDICT with {winner, finished}); moment_done says when it's at
## its end. False (and nothing plays) when they can't be shown.
func play_moment(kind: String, data: Dictionary = {}) -> bool:
	if ceremony == null:
		return false
	ceremony.play(kind, data)
	_snap_view = kind == Ceremony.INTRO  # The fight's first frame: the camera starts where the moment looks.
	return true


## True while a moment is moving, so a key or click can skip it (D394).
func moment_playing() -> bool:
	return ceremony != null and ceremony.playing()


func skip_moment() -> void:
	if ceremony != null:
		ceremony.skip()


## A frame of a moment (D390-D393): the ceremony walks and poses everyone, the marks stay drawn and the camera
## looks where the moment says.
func _play_moment(sim: FightSim, delta: float) -> void:
	_stir = 0.0
	for rig in _clinch_rigs:
		rig.stir_together = Transform3D.IDENTITY
		rig.stir_chest = 0.0
	_stand_shift = Vector2.ZERO
	_stand_turn = 0.0
	_round_cut = false  # They walk between the rounds.
	_tag.visible = false
	ceremony.advance(delta)
	_show_marks(sim, delta)
	var shown: Array[Vector2] = [ceremony.men[0].spot, ceremony.men[1].spot]
	var view: Dictionary = ceremony.view()
	var k: float = 1.0 if _snap_view else 1.0 - exp(-CAMERA_SPEED * delta)
	var focus: Vector2 = view.focus
	_focus = _focus.lerp(Vector3(focus.x, float(view.get("height", 0.6)), focus.y), k)
	_zoom = lerpf(_zoom, float(view.zoom), k)
	camera.size = _zoom
	var distance: float = _zoom / (2.0 * tan(deg_to_rad(camera.fov) / 2.0))
	_swing_want = float(view.swing)
	_rise_want = float(view.get("rise", 0.0))
	var turn: float = 1.0 if _snap_view else 1.0 - exp(-CAMERA_TURN_SPEED * delta)
	_snap_view = false
	camera_swing = lerp_angle(camera_swing, _swing_want, turn)
	camera_rise = lerpf(camera_rise, _rise_want, turn)
	_aim(camera_swing, camera_rise, distance, 1.0)
	if _venue != null:
		_venue.show_near_fence(shown, delta, camera.position)


## Poses the bodies from the rig in the clinch (D286, D287; CLINCH_POSE_MOVES), easing in and out, playing the
## turns on the fence and bowing the fence where a man is held on it.
func _pose_clinch(sim: FightSim, delta: float) -> void:
	if _clinch_rigs.is_empty():
		return
	var held: int = held_now(sim)
	_track_drive(sim, held)
	if _pose_hold(sim, delta):
		_settle_bodies(delta)
		_bow_fence(-1, delta)
		return
	if _pose_takedown(sim, delta):
		_settle_bodies(delta)
		_bow_fence(-1, delta)  # Off the fence: it springs back.
		return
	var on_ground := _pose_ground(sim, delta)
	if on_ground or _pose_scramble(sim):
		_settle_bodies(delta, sim.situation.roles.find(PositionLibrary.TOP) if on_ground else -1)
		_bow_fence(-1, delta)
		return
	var built: Dictionary = {}
	var frame := Transform3D.IDENTITY
	if rig_clinch(sim):
		var tied: Array = _clinch_build(sim, held)
		built = tied[0]
		frame = tied[1]
	if not _turn.is_empty():
		_pose_turn(sim, built, frame, delta)
	else:
		_pose_built(sim, built, frame, delta)
	_pose_downed(sim, delta)
	_settle_bodies(delta)
	_bow_fence(held, delta)


## Both men breathing and working for position while they're tied up (D609, Stir): on the ground, in the clinch and in a
## hold. It fades out for a takedown, a roll or on the feet, which move enough by themselves, and stops while paused.
func _stir_bodies(sim: FightSim, delta: float) -> void:
	if _clinch_rigs.size() < 2:
		return
	var over: bool = not _finish.is_empty()
	var time: float = delta if over else delta * driver.motion_rate()
	var tied: bool = stirring and _takedown.is_empty() and _roll.is_empty() and _turn.is_empty() and not _finish_on_feet(sim) \
		and (sim.situation.phase == PositionLibrary.PHASE_GROUND or sim.situation.position == PositionLibrary.CLINCH or not sim.hold().is_empty())
	_stir = move_toward(_stir, 1.0 if tied else 0.0, time / STIR_EASE)
	var hold: Dictionary = sim.hold()
	var effort: float = 0.0 if hold.is_empty() or over else clampf(float(hold.danger) / 100.0, 0.0, 1.0)
	_stir_effort = move_toward(_stir_effort, effort, time / STIR_EASE)
	_stir_clock += time * Stir.rate(_stir_effort)
	var where: String = "fence" if held_now(sim) >= 0 else sim.situation.position
	var share: float = _stir * float(Stir.SHARES.get(where, Stir.SHARES.ground))
	var together: Transform3D = Stir.together(_stir_clock, share, _stir_effort)
	for i in 2:
		var tired: float = marks[i].strain if marks.size() == 2 else 0.0
		_stir_breath[i] += time * Stir.breathing(tired)
		_clinch_rigs[i].stir_together = together
		_clinch_rigs[i].stir_chest = Stir.chest(_stir_breath[i], tired, _stir_effort, _stir)




## The clinch pose for the grips they have now, fighter `held` on the fence (or -1): [built (ClinchPair.build), frame].
func _clinch_build(sim: FightSim, held: int) -> Array:
	var collar: int = -1
	for i in 2:
		if sim.fighters[1 - i].tied_up_ticks > 0:
			collar = i
	var built: Dictionary = ClinchPair.build(sim.grips(), [figures[0].arm_letter(0), figures[0].arm_letter(1)], collar, held,
		clinch_motion(sim, held))
	return [built, fence_frame(held) if built.kind == "fence" else clinch_frame()]


## Eases both bodies into the poses just set (SkinnedBody.settle), each kept out of the other's trunk (D397).
func _settle_bodies(delta: float, ground_top: int = -1) -> void:
	var rolling := ground_top >= 0 and _roll_leg_settle > 0.0 and _roll.has("from") and int(_roll.from[2]) != ground_top
	if _round_cut:
		_round_cut = false
		_cage_held = Vector2.ZERO
		for figure in figures:
			figure.body.cut()
	if _cage_push != Vector2.ZERO:  # Back where the poses are, so neither is eased from (or out of) a man a push away.
		for figure in figures:
			if figure.body != null:
				figure.body.shift_shown(Vector3(-_cage_push.x, 0.0, -_cage_push.y))
		_cage_push = Vector2.ZERO
	if FighterFigure.RECORDED and driver != null and not driver.sim.situation.is_standing():
		for figure in figures:  # Recorded motion moves faster than the rig's poses did, and is let to (D614).
			figure.body.recorded = true
	for i in figures.size():
		var other: SkinnedBody = figures[1 - i].body if figures.size() == 2 else null
		figures[i].body.moving_grips = not _takedown.is_empty() or not _roll.is_empty() or not _turn.is_empty() or _clinch_shown == TAKEDOWN_ENDED
		figures[i].body.avoid = other.trunk() if other != null else ([] as Array[Vector3])
		figures[i].body.settle(delta, rolling)
	if rolling and not bool(_roll.get("turned_out", false)):
		# The paired path carries their hips. A planted-foot adjustment must not
		# sink one fighter through the other during the exchange.
		for i in 2:
			var body: SkinnedBody = figures[i].body
			var hip_y: float = _clinch_rigs[i].bones.pelvis.global_position.y
			body.translate_pose(Vector3.UP * (hip_y - body.hips_at().y))
		figures[1].body.avoid = figures[0].body.trunk()
		figures[1].body.keep_out()
	if figures.size() == 2:  # The first again, against where the second ended up.
		figures[0].body.avoid = figures[1].body.trunk()
		figures[0].body.keep_out()
		if FighterFigure.RECORDED and not driver.sim.situation.is_standing():
			_part_heads()
	if driver != null and driver.sim.situation.is_standing() and not driver.sim.fighters[0].is_down() and not driver.sim.fighters[1].is_down():
		for figure in figures:
			figure.protect_missed_head_strike()
	if ground_top >= 0:
		if _roll_leg_settle > 0.0:
			if SkinnedBody.clear_rolling_legs(figures[0].body, figures[1].body, delta, _roll.is_empty()):
				_roll_leg_settle = maxf(_roll_leg_settle, 0.1 + delta)
			if rolling:
				_ground_rolling_pair()
		_protect_ground_cover(ground_top)
	_roll_leg_settle = maxf(0.0, _roll_leg_settle - delta)
	_keep_bodies_in_cage(delta)


## Tips their heads apart when, tied up, they're nearer than two heads can be (D614): most of all on the way from one
## pose to another, when neither pose has them touching.
func _part_heads() -> void:
	for again in 3:
		var heads: Array[Vector3] = [figures[0].body._world_at("Head"), figures[1].body._world_at("Head")]
		var between: Vector3 = heads[0] - heads[1]
		var short: float = HEADS_APART - between.length()
		if short <= 0.002:
			return
		for i in 2:
			var body: SkinnedBody = figures[i].body
			var up: Vector3 = heads[i] - body._world_at("Neck")
			var toward: Vector3 = between if i == 0 else -between
			if toward.length() < 0.01:
				toward = body.skeleton.global_basis.x * (1.0 if i == 0 else -1.0)
			var axis: Vector3 = up.cross(toward)
			if axis.length() > 0.0001:
				body.tip_neck(axis.normalized(), minf(short * 0.5 / maxf(up.length(), 0.08), 0.5))


## Bring the pair's lowest supporting surface to the mat together. Lowering the
## bodies separately would undo the leg and torso clearance just established.
func _ground_rolling_pair() -> void:
	var gap := INF
	for figure in figures:
		for bone: String in FENCE_BONES:
			var allowance: float = SkinnedBody.CANVAS_FLOOR if bone.ends_with("ToeBase") else FENCE_BONES[bone]
			gap = minf(gap, figure.body._world_at(bone).y - allowance)
	if absf(gap) > 0.001:
		for figure in figures:
			figure.body.translate_pose(Vector3.DOWN * gap)


## Stop the fitted striking arm at the forearms actually covering the head.
func _protect_ground_cover(top: int) -> void:
	var sim := driver.sim
	var fighter: FighterState = sim.fighters[top]
	var action := fighter.action_id
	if not GroundPair.STRIKES.has(action) or GroundPair.STRIKES[action].to != "head":
		return
	if not _ground_head_blocked(top, action):
		return
	var stage := strike_blend(sim, fighter, driver.alpha())
	if stage.is_empty() or stage[0] == 0:
		return
	var letter := figures[top].arm_letter(0 if FighterFigure.limb_for(action).begins_with("lead") else 1)
	var body := figures[top].body
	var other := figures[1 - top].body
	var shoulder := body._world_at(("Left" if letter == "l" else "Right") + "Arm")
	var hands := other._world_at("LeftHand").lerp(other._world_at("RightHand"), 0.5)
	body.clear_strike_from_guard(other, letter, true, shoulder.direction_to(hands), true)


func _ground_head_blocked(top: int, action: String) -> bool:
	var outcome := figures[top].outcome_of(action)
	return outcome == "covered" or (outcome == "" and ground_grips_now(driver.sim, top).cover)


## A single translation preserves both bodies' contact and bone lengths, including between path keys.
## Apply after easing: an interpolated foot can cross the wire even when both authored poses fit.
func _keep_bodies_in_cage(delta: float) -> void:
	var over: Array[float] = []
	for normal: Vector2 in Octagon.NORMALS:
		var furthest: float = -INF
		for figure in figures:
			if figure.body == null:
				continue
			for bone: String in FENCE_BONES:
				var at: Vector3 = figure.body._world_at(bone)
				furthest = maxf(furthest, Vector2(at.x, at.z).dot(normal) + float(FENCE_BONES[bone]) - Octagon.APOTHEM)
		over.append(furthest)
	var push := Vector2.ZERO
	for pass_index in FENCE_SOLVE_PASSES:
		for i in Octagon.NORMALS.size():
			var normal: Vector2 = Octagon.NORMALS[i]
			var excess: float = over[i] + push.dot(normal)
			if excess > 0.0:
				push -= normal * excess
	if _cage_held.length() > push.length():  # Let back toward the wire at a walk (D602), not dropped there in a frame.
		var held: Vector2 = _cage_held.move_toward(push, CAGE_LET_BACK * delta)
		var inside: bool = true
		for i in Octagon.NORMALS.size():
			inside = inside and over[i] + held.dot(Octagon.NORMALS[i]) <= 0.0001
		if inside:
			push = held
	_cage_held = push
	if push.length_squared() > 0.00000001:
		_cage_push = push
		for figure in figures:
			if figure.body != null:
				figure.body.translate_pose(Vector3(push.x, 0.0, push.y))


## Poses `built` (empty: today's figures) in `frame`, with any strike's limb from today's figure.
func _pose_built(sim: FightSim, built: Dictionary, frame: Transform3D, delta: float) -> void:
	var strikes: Array = [[], []]  # The limbs thrown from the pose, each man's, as follow_joints names them.
	var held_pose_key: String = "" if built.is_empty() else str(built.pair)
	var plain: Dictionary = built
	if not built.is_empty():
		built = built.duplicate(true)
		for i in 2:
			var action: String = sim.fighters[i].action_id
			if CLINCH_STRIKES.has(action):
				var limb: String = FighterFigure.limb_for(action)
				var letter: String = figures[i].arm_letter(0 if limb.begins_with("lead") else 1)
				if action in ["elbow", "knee"]:
					var thrown: Array = strike_blend(sim, sim.fighters[i], driver.alpha())
					var weight: float = 0.0
					if not thrown.is_empty():
						weight = float(thrown[1]) if int(thrown[0]) == 1 else (1.0 - float(thrown[1]) if int(thrown[0]) == 2 else 0.0)
					var man: String = "a" if i == (1 if bool(built.flip) else 0) else "b"
					var other: String = "b" if man == "a" else "a"
					var key: String = ("foot_" if action == "knee" else "hand_") + letter
					var want: Dictionary = built.pair[man].get(key, {}).duplicate(true)
					want.joint_to = other + (".belly" if action == "knee" else ".head")
					want.joint_off = [0, 0, -0.02] if action == "knee" else [0, 0.03, -0.11]
					want.joint_weight = weight
					built.pair[man][key] = want
					if action == "elbow":
						built.pair[man].bend[1] += (24.0 if letter == "r" else -24.0) * weight
						var support_key: String = "hand_" + ("l" if letter == "r" else "r")
						var support: Dictionary = built.pair[man].get(support_key, {})
						if String(support.get("to", "")).ends_with(".lower_back"):
							support.off[0] += signf(float(support.off[0])) * 0.05 * weight
				else:
					strikes[i] = [("leg_" if limb.ends_with("leg") else "arm_") + letter]
	var shown: String = "" if built.is_empty() else held_pose_key + str(strikes)
	var recorded: bool = not built.is_empty() and ClinchMotion.holds(built.kind)
	if recorded:  # Each step of a drive is its own pose on the rig; the recording walks it.
		shown = (str(built.kind) if String(built.kind) == "drive" else held_pose_key) + _clinch_hit(sim, 0).get("action", "") + _clinch_hit(sim, 1).get("action", "")
	if shown != _clinch_shown:  # Into or out of the rig's clinch, or a new grip: ease to it.
		if _clinch_shown != TAKEDOWN_ENDED:  # Out of a takedown it eases at its own pace (_end_takedown).
			for figure in figures:
				figure.body.ease_over(CLINCH_EASE)
		_clinch_shown = shown
	if built.is_empty():
		_clinch_last = []
		_regrip_grips = []
		_regrip_path = []
		return
	var target: Array = ClinchPair.effective(built, frame)
	var striking: bool = CLINCH_STRIKES.has(sim.fighters[0].action_id) or CLINCH_STRIKES.has(sim.fighters[1].action_id)
	if built.kind in ["tie", "lock"] and not striking and not recorded:
		if not _clinch_last.is_empty() and not _regrip_grips.is_empty() and sim.grips() != _regrip_grips:
			_regrip_path = ClinchPair.regrip_path(_clinch_last, target)
			_regrip_time = 0.0
			_regrip_frame = target[1]
		_regrip_grips = sim.grips().duplicate()
	else:
		_regrip_grips = []
		_regrip_path = []
	if not _regrip_path.is_empty() and not _clinch_last.is_empty():
		_regrip_time += delta
		var share: float = clampf(_regrip_time / (2.0 * CLINCH_EASE), 0.0, 1.0)
		var move: Transform3D = Transform3D(target[1]) * _regrip_frame.affine_inverse()
		var path: Array = []
		for key: Array in _regrip_path:
			path.append([key[0], move * Transform3D(key[1])])
		var x: float = 2.0 * share
		TakedownPair.pose_along(_clinch_rigs[0], _clinch_rigs[1], path, x)
		var index: int = mini(floori(x), 1)
		_clinch_last = [TakedownPair.pose_at(path, x), Transform3D(path[index][1]).interpolate_with(path[index + 1][1], x - index)]
		if share >= 1.0:
			_regrip_path = []
	else:
		_regrip_path = []
		ClinchPair.pose(_clinch_rigs[0], _clinch_rigs[1], built, frame)
		_clinch_last = target
	if recorded and _regrip_path.is_empty():  # From a recording (D614).
		var hits: Array[Dictionary] = [_clinch_hit(sim, 0), _clinch_hit(sim, 1)]
		ClinchMotion.pose(figures[0].body, figures[1].body, {"pair": plain.pair, "flip": built.flip, "kind": built.kind}, frame, _held_clock(), _drive_travel, hits)
		return
	for i in 2:
		figures[i].body.follow(_clinch_rigs[i])
		if not (strikes[i] as Array).is_empty():
			var only: Array[String] = []
			only.assign(strikes[i])
			figures[i].body.follow_joints(figures[i].body_pose(), only)


## Fighter `i`'s strike in the clinch for ClinchMotion.pose, {} for none.
func _clinch_hit(sim: FightSim, i: int) -> Dictionary:
	var f: FighterState = sim.fighters[i]
	if not CLINCH_STRIKES.has(f.action_id):
		return {}
	var thrown: Array = strike_blend(sim, f, driver.alpha())
	if thrown.is_empty():
		return {}
	return {"action": f.action_id, "stage": int(thrown[0]), "share": float(thrown[1]),
		"letter": figures[i].arm_letter(0 if FighterFigure.limb_for(f.action_id).begins_with("lead") else 1)}


## A submission from the rig (D366): poses the hold locked in (SubmissionPair) in the frame of where it was
## locked from, loose to tight by the danger meter, and the tap once he has tapped. Returns false when no hold is
## posed now.
func _pose_hold(sim: FightSim, delta: float) -> bool:
	var hold: Dictionary = sim.hold()
	if _tap_time >= 0.0 and not _hold_pose.is_empty():  # Tapped (the fight is over): the hold, his hand tapping.
		var before: float = _tap_time
		_tap_time += delta
		if before < TAP_SECONDS and _tap_time >= TAP_SECONDS:
			tapped.emit()
		var attacker: int = int(_hold_pose.attacker)
		if _tap_time < TAP_SECONDS:
			var pair: Dictionary = SubmissionPair.tapping(_hold_pose.built, _tap_time)
			FighterRig.pose_pair(_clinch_rigs[attacker], _clinch_rigs[1 - attacker], pair, _hold_pose.frame)
		else:
			if not _hold_pose.has("release"):
				_hold_pose.release = _release_targets(attacker)
				if not GroundMotion.sub(_hold_pose.built).is_empty():  # Held from a recording (D613): the rig takes it from there.
					for figure in figures:
						figure.body.ease_over(RELEASE_GRIP_SECONDS + RELEASE_SPACE_SECONDS)
			var release: Dictionary = _hold_pose.release
			var seconds: float = _tap_time - TAP_SECONDS
			var opening: bool = seconds < RELEASE_GRIP_SECONDS
			var t: float = seconds / RELEASE_GRIP_SECONDS if opening else (seconds - RELEASE_GRIP_SECONDS) / RELEASE_SPACE_SECONDS
			FighterRig.pose_pair(_clinch_rigs[attacker], _clinch_rigs[1 - attacker], release.start if opening else release.loose,
				_hold_pose.frame, release.loose if opening else release.apart, smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0)))
		for i in 2:
			figures[i].body.follow(_clinch_rigs[i])
		if _tap_time < TAP_SECONDS:
			_pose_recorded_hold(100.0, _tap_time)
		return true
	if hold.is_empty() or _clinch_rigs.is_empty() or not SubmissionPair.HOLDS.has(String(hold.action_id)):
		_hold_pose = {}
		return false
	var attacker: int = int(hold.attacker)
	var action: String = String(hold.action_id)
	if _hold_pose.is_empty() or String(_hold_pose.action) != action or int(_hold_pose.attacker) != attacker:
		_hold_pose = _start_hold(sim, hold)
		for figure in figures:
			figure.body.ease_over(HOLD_EASE)
		_clinch_shown = "hold " + action  # Whatever comes next (an escape) eases from it.
		_clinch_last = []
		_ground_last = []
		_ground_key = ""
		_roll = {}  # A roll he was caught in the middle of doesn't carry on after the hold (D602).
	var danger: float = float(hold.danger)
	_hold_pose.danger = move_toward(float(_hold_pose.danger), danger, absf(danger - float(_hold_pose.danger)) * minf(1.0, DANGER_SPEED * delta) + 0.001)
	if action == "guillotine" and not bool(_hold_pose.pulled) and float(_hold_pose.danger) >= SubmissionPair.GUARD_PULL_AT:
		_hold_pose.pulled = true  # Deep: he sits back and pulls him into the guard, and stays down.
		_hold_pose.built = SubmissionPair.build(action, String(hold.from), false, true)
		for figure in figures:
			figure.body.ease_over(PULL_EASE)
	var at: Array = SubmissionPair.at_danger(_hold_pose.built, float(_hold_pose.danger))
	FighterRig.pose_pair(_clinch_rigs[attacker], _clinch_rigs[1 - attacker], at[0], _hold_pose.frame, at[1], at[2])
	if not _pose_recorded_hold(float(_hold_pose.danger), -1.0):
		for i in 2:
			figures[i].body.follow(_clinch_rigs[i])
	return true


## The hold from its recording (D613), if it has one: `tap` seconds into tapping, or -1.
func _pose_recorded_hold(danger: float, tap: float) -> bool:
	var s: Dictionary = GroundMotion.sub(_hold_pose.built)
	if s.is_empty():
		return false
	GroundMotion.pose_sub(_bodies_for(int(_hold_pose.attacker)), s, danger, _held_clock(), _hold_pose.frame, float(_hold_pose.get("far", -1.0)), tap)
	return true


## Capture the actual grip, then open it before moving the bodies apart. No live opponent anchors survive.
func _release_targets(attacker: int) -> Dictionary:
	var start: Dictionary = (_hold_pose.built.tight as Dictionary).duplicate(true)
	var loose: Dictionary = start.duplicate(true)
	var apart: Dictionary = start.duplicate(true)
	var frame: Transform3D = _hold_pose.frame
	var inverse: Transform3D = frame.affine_inverse()
	# A recorded hold (D613) has the two lying further apart than the rig's, so they have further to go.
	_pose_recorded_hold(100.0, TAP_SECONDS)
	var drawn: float = figures[0].body.hips_at().distance_to(figures[1].body.hips_at())
	var rigged: float = _clinch_rigs[0].bones.pelvis.global_position.distance_to(_clinch_rigs[1].bones.pelvis.global_position)
	var space: float = RELEASE_SPACE + maxf(0.0, drawn - rigged) * 0.6
	for man_index in 2:
		var man: String = "a" if man_index == 0 else "b"
		var who: int = attacker if man_index == 0 else 1 - attacker
		var rig: FighterRig = _clinch_rigs[who]
		var other: FighterRig = _clinch_rigs[1 - who]
		var away: Vector3 = rig.bones.pelvis.global_position - other.bones.pelvis.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else frame.basis.x * (-1.0 if man_index == 0 else 1.0)
		var local_away: Vector3 = frame.basis.inverse() * away
		var root: Vector3 = FighterRig._vec(start[man].root) + local_away * space
		apart[man].root = [root.x, root.y, root.z]
		for posture: String in ["lean", "bend", "head"]:
			if _hold_pose.built.loose[man].has(posture):
				apart[man][posture] = _hold_pose.built.loose[man][posture]
		for limb: String in ["hand", "foot"]:
			for side: String in ["l", "r"]:
				var key: String = limb + "_" + side
				var point: Vector3 = rig.joints[("wrist_" if limb == "hand" else "ankle_") + side]
				var at: Vector3 = inverse * point
				if limb == "foot":
					at.y -= rig.ankle_up - FighterRig.ANKLE_UP
				var original: Dictionary = start[man].get(key, {})
				var target := {"at": [at.x, at.y, at.z]}
				for kept: String in ["pole", "flat"]:
					if original.has(kept):
						target[kept] = original[kept]
				start[man][key] = target
				var opened: Vector3 = at
				var crosses_head: bool = man_index == 0 and String(_hold_pose.built.tap) == "armbar_mount"
				var unhook: bool = limb == "foot" and (original.has("to") or point.y > 0.3 or crosses_head)
				if limb == "hand" or unhook:
					var outward: Vector3 = frame.basis.inverse() * rig.bones.pelvis.global_basis.x * (-1.0 if side == "l" else 1.0)
					outward.y = 0.0
					opened += local_away * (RELEASE_HAND if limb == "hand" else RELEASE_HOOK) + outward.normalized() * RELEASE_OUT
					if unhook:
						opened.y += RELEASE_LIFT
				if crosses_head and limb == "foot":
					# A mounted armbar's feet lie beyond the head. Retract them to the attacker's side first.
					opened = FighterRig._vec(start[man].root) + local_away * RELEASE_HOOK
					var spread: Vector3 = frame.basis.inverse() * rig.bones.pelvis.global_basis.x * (-1.0 if side == "l" else 1.0)
					opened += spread * RELEASE_FOOT_SPREAD
					opened.y = at.y + RELEASE_HEAD_LIFT
				loose[man][key] = target.duplicate(true)
				loose[man][key].at = [opened.x, opened.y, opened.z]
				var released: Vector3 = opened + local_away * space
				if unhook:
					released.y = maxf(FighterRig.ANKLE_UP, released.y - RELEASE_LOWER)
				apart[man][key] = target.duplicate(true)
				apart[man][key].at = [released.x, released.y, released.z]
				if crosses_head and limb == "foot":
					var pole: Vector3 = rig.bones.pelvis.global_basis.inverse() * (away + Vector3.UP * RELEASE_KNEE_UP)
					loose[man][key].pole = [pole.x, pole.y, pole.z]
					apart[man][key].pole = [pole.x, pole.y, pole.z]
	return {"start": start, "loose": loose, "apart": apart}


## True when a fight that ended with `data` (FIGHT_ENDED's) is held on the cage before the result (D374):
## finish_shown says when it's been shown.
func holds_finish(data: Dictionary) -> bool:
	if not FINISHES.has(String(data.get("result", ""))):
		return false
	return referee != null or (String(data.result) == FightSim.RESULT_SUB and shows_hold())


## How long the finish is held (D374): FINISH_HOLD with the referee there to wave it off, else just the tap.
func finish_seconds() -> float:
	return FINISH_HOLD if referee != null else TAP_SECONDS


func _hold_finish(delta: float) -> void:
	if _finish.is_empty() or bool(_finish.shown):
		return
	_finish.seconds = float(_finish.seconds) + delta
	if float(_finish.seconds) >= finish_seconds():
		_finish.shown = true
		finish_shown.emit()


## Bleeding cuts drop blood on the canvas (D376): how many spots at most a fight, each this big (metres), and how far
## from under his head they land.
const BLOOD_SPOTS_MAX: int = 40
const BLOOD_SPOT_SIZE := Vector2(0.015, 0.045)
const BLOOD_SPOT_SCATTER: float = 0.3
const BLOOD_COLOUR := Color(0.33, 0.02, 0.03)


## A strike by `a` landed on the other man (D375-D378): it marks him where it landed, may open a cut, and a shot on a
## bleeding cut gets blood on the gloves that threw it and spots it on the canvas.
func _mark_hit(a: int, action: String, data: Dictionary, covered: bool) -> void:
	if marks.size() < 2:
		return
	var limb: String = String(FighterFigure.AIMS[action].limb) if FighterFigure.AIMS.has(action) else "rear_arm"
	var lead_left: bool = figures[a].lead < 0.0
	var thrown_left: bool = limb.begins_with("lead") == lead_left
	var side: int = BodyMarks.side_hit(0 if thrown_left else 1)
	var hit: BodyMarks = marks[1 - a]
	var was_bleeding: bool = hit.bleeding(side)
	hit.landed(action, String(data.get("target", "")), float(data.get("damage", 0.0)), covered, side,
		driver.sim.fighters[1 - a].hurt("head"))
	if was_bleeding and not covered and String(data.get("target", "")) == "head":
		marks[a].blooded()
		_drop_blood(1 - a)


## A spot or two of his blood on the canvas under his head.
func _drop_blood(i: int) -> void:
	if figures[i].body == null:
		return
	var head: Vector3 = figures[i].body._world_at("Head")
	for n in _spot_rng.randi_range(1, 2):
		if _blood_spots.size() >= BLOOD_SPOTS_MAX:
			return
		var spot := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		var size: float = _spot_rng.randf_range(BLOOD_SPOT_SIZE.x, BLOOD_SPOT_SIZE.y)
		disc.top_radius = size
		disc.bottom_radius = size
		disc.height = 0.002
		disc.radial_segments = 10
		disc.rings = 1
		spot.mesh = disc
		var paint := StandardMaterial3D.new()
		paint.albedo_color = BLOOD_COLOUR
		paint.roughness = 0.35
		spot.material_override = paint
		var scatter := Vector2.from_angle(_spot_rng.randf() * TAU) * _spot_rng.randf() * BLOOD_SPOT_SCATTER
		spot.position = Vector3(head.x + scatter.x, 0.004 + 0.0005 * _blood_spots.size(), head.z + scatter.y)
		spot.scale = Vector3(_spot_rng.randf_range(0.7, 1.3), 1.0, _spot_rng.randf_range(0.7, 1.3))
		add_child(spot)
		_blood_spots.append(spot)


## The marks brought up to date with the fight and drawn on the bodies (D375-D378).
func _show_marks(sim: FightSim, delta: float) -> void:
	if marks.size() < 2:
		return
	var minutes: float = sim.now * FightClock.TICK_MS / 60000.0
	for i in 2:
		if figures[i].body == null:
			continue
		marks[i].update(sim.fighters[i], delta * driver.motion_rate(), minutes)
		figures[i].body.set_damage(marks[i])


## Moves the referee (D373): shadowing them on the far side from the camera, crouched over them on the ground,
## over a knocked-down man, and jumping in to wave it off at a stoppage (D374).
func _move_referee(sim: FightSim, delta: float) -> void:
	if referee == null or figures.size() < 2:
		return
	var men: Array[Vector2] = []
	for figure in figures:
		var hips: Vector3 = figure.body.hips_at() if figure.body != null else figure.global_position
		men.append(Vector2(hips.x, hips.z))
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	if not _finish.is_empty():
		var winner: int = int(_finish.winner)
		var loser: int = 1 - winner if winner in [0, 1] else 1
		var hold := Vector3.INF
		var low: bool = not sim.situation.is_standing() and sim.situation.position != PositionLibrary.CLINCH
		if men[0].distance_to(men[1]) <= Referee.CLEAR_OF_MEN:  # Too close to get between: a hand on one of them.
			var on: int = 1 - loser if low else loser  # On the ground he pulls the winner off; standing he holds the beaten man.
			hold = figures[on].body.hips_at() + Vector3.UP * (0.25 if low else 0.4)
		var at: Vector2 = Referee.stop_spot(men[1 - loser], men[loser], eye)
		if not low and not _downed[loser].is_empty() and figures[loser].body != null:  # Knocked out: over him, not in his legs (D608).
			var head: Vector3 = figures[loser].body._world_at("Head")
			at = Referee.over_spot(men[loser], Vector2(head.x, head.z), eye)
			hold = Vector3.INF
		if low or shows_hold():
			at = Referee.clear_stop_approach(at, referee.spot, men, figures, referee.mode == "stop" and referee.arrived())
		referee.want(at, men[1 - loser], "stop", hold, low)
	else:
		var down: int = -1
		for i in 2:
			if not _downed[i].is_empty() and sim.situation.is_standing():
				down = i
		if down >= 0:
			var over: Array[Vector2] = [men[down], men[down]]
			referee.want(Referee.watch_spot(over, Referee.DOWN_OFF, eye, referee.spot), men[down], "down")
		elif sim.situation.phase == PositionLibrary.PHASE_GROUND:
			referee.want(Referee.watch_spot(men, Referee.GROUND_OFF, eye, referee.spot), (men[0] + men[1]) / 2.0, "ground")
		else:
			var off: float = Referee.STANDING_OFF if sim.situation.is_standing() else Referee.CLINCH_OFF
			referee.want(Referee.watch_spot(men, off, eye, referee.spot), (men[0] + men[1]) / 2.0, "watch")
	referee.advance(delta)


## True while a hold is drawn from the rig (D366), so a fight ending in it plays the tap first.
func shows_hold() -> bool:
	return not _hold_pose.is_empty()


## A new hold (D366): its poses and the frame it is drawn in, kept while it lasts.
func _start_hold(sim: FightSim, hold: Dictionary) -> Dictionary:
	var attacker: int = int(hold.attacker)
	var from: String = String(hold.from)
	var roles: Array = hold.from_roles
	var top: int = roles.find(PositionLibrary.TOP)
	var built: Dictionary = SubmissionPair.build(String(hold.action_id), from, top == attacker)
	var frame := Transform3D.IDENTITY
	var far: float = -1.0
	if String(built.frame) == "ground" and top >= 0 and GROUND_LAYOUTS.has(from):
		var laid: Array = ground_frame(sim, top, from)
		frame = laid[0]
		far = laid[1]
		built = SubmissionPair.build(String(hold.action_id), from, top == attacker, false, float(laid[1]))
	else:
		frame = hold_frame(attacker, String(built.frame) == "legs")
	return {"action": String(hold.action_id), "attacker": attacker, "built": built, "frame": frame,
		"danger": float(hold.danger), "pulled": false, "far": far}


## The frame a standing guillotine or a leg lock is drawn in (D366): on the canvas between the two, +Z toward the
## attacker; side on to the camera for a leg lock (they are fought sat down face to face, and the sim keeps their
## spots close), or when they are too close together to tell which way they face.
func hold_frame(attacker: int, side_on: bool) -> Transform3D:
	var mine: Vector3 = figures[attacker].global_position
	var his: Vector3 = figures[1 - attacker].global_position
	var z := Vector3(mine.x - his.x, 0.0, mine.z - his.z)
	if side_on or z.length() < 0.2:
		var across := Vector3(CAMERA_FROM.z, 0.0, -CAMERA_FROM.x).rotated(Vector3.UP, camera_swing).normalized()
		z = across if z.dot(across) >= 0.0 else -across
	z = z.normalized()
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3((mine.x + his.x) / 2.0, 0.0, (mine.z + his.z) / 2.0))


## The ground positions from the rig (D289): poses the position the two are in (GroundPair) with its grips and
## any ground strike thrown from it. Returns false when the rig doesn't pose the ground now (rig_ground).
func _pose_ground(sim: FightSim, delta: float) -> bool:
	if not rig_ground(sim):
		_ground_key = ""
		_ground_last = []
		_roll = {}
		_roll_leg_settle = 0.0
		return false
	var where: String = sim.situation.position
	var top: int = sim.situation.roles.find(PositionLibrary.TOP)
	var key: String = "%s %d" % [where, top]
	var new_position: bool = key != _ground_key
	var previous_key: String = _ground_key
	if new_position:
		_roll_leg_settle = 0.0
		var laid: Array = ground_frame(sim, top)
		_ground_frame = laid[0]
		_ground_far = laid[1]
		if _roll.has("anchor") and int(_roll.from[2]) != top:
			# The old rider becomes the grounded fighter. Roll him onto his hip
			# where the pair actually was, even if the simulation spots are apart.
			var hip: Vector3 = _roll.anchor
			var correction := Vector2(hip.x - _ground_frame.origin.x, hip.z - _ground_frame.origin.z)
			_ground_shift += correction
			_ground_frame.origin += Vector3(correction.x, 0.0, correction.y)
		_ground_key = key
	if _finish_on_ground() and GroundPair.STOPPED.has(where):
		return _pose_stopped_ground(where, top)
	var f: FighterState = sim.fighters[top]
	var posture: bool = f.action_id == "posture_up"
	var grips := ground_grips_now(sim, top)
	var built: Dictionary = GroundPair.build(where, grips, posture, _ground_far)
	var shown: String = str(built.pair)
	if _roll.has("destination") and _roll.destination != key:
		if not (_roll.has("guard_keys") and where in _roll.guard_keys and int(_roll.top) == top):
			_roll = {}
	if new_position and previous_key.ends_with(" %d" % top) and not _ground_last.is_empty():
		_start_ground_path(previous_key.get_slice(" ", 0), where, built.pair)
	if _roll.has("destination") or _roll_leg_settle > 0.0:
		for fighter: FighterState in sim.fighters:
			if fighter.phase in ["telegraph", "windup", "active"] and (GroundPair.STRIKES.has(fighter.action_id) or GroundPair.BOTTOM_STRIKES.has(fighter.action_id) or fighter.action_id == "up_kick"):
				if _roll.has("path") and int(_roll.from[2]) != top:
					if not _roll.has("rate"):  # He's already hitting: the roll is hurried through first (D605).
						_roll.rate = maxf(1.0, float(_roll.left) / ROLL_HURRY)
					break
				_roll = {}
				_roll_leg_settle = 0.0
				_clinch_shown = ""
				break
	if not _roll.is_empty() and new_position:
		_roll.top = top
		_roll.destination = key
	if not _roll.is_empty() and _roll.has("top"):
		if _pose_roll(built.pair, top, delta):
			_clinch_shown = shown
			return true
	if shown != _clinch_shown:
		if _clinch_shown != TAKEDOWN_ENDED:  # Landing from a takedown eases at its own pace (_end_takedown).
			for figure in figures:
				figure.body.ease_over(GROUND_EASE if new_position else CLINCH_EASE)
		_clinch_shown = shown
	_clinch_last = []
	var pair: Dictionary = built.pair
	var to: Dictionary = {}
	var t: float = 0.0
	if GroundPair.STRIKES.has(f.action_id) and not posture:
		var letter: String = figures[top].arm_letter(0 if FighterFigure.limb_for(f.action_id).begins_with("lead") else 1)
		var keys: Array = GroundPair.strike(pair, f.action_id, letter, where)
		if f.action_id == "posture_bomb":
			var raised: Dictionary = GroundPair.build(where, grips, true, _ground_far).pair
			raised.a["hand_" + letter] = keys[0].a["hand_" + letter]
			keys[0] = raised
		var thrown: Array = strike_blend(sim, f, driver.alpha())
		if not thrown.is_empty():
			var stage: Array = [pair, keys[0], keys[1], pair]
			pair = stage[int(thrown[0])]
			to = stage[int(thrown[0]) + 1]
			t = float(thrown[1])
	var under: FighterState = sim.fighters[1 - top]
	if to.is_empty() and GroundPair.BOTTOM_STRIKES.has(under.action_id):  # Hitting up from his back (D271).
		var letter_up: String = figures[1 - top].arm_letter(0 if FighterFigure.limb_for(under.action_id).begins_with("lead") else 1)
		var up: Array = GroundPair.strike_up(pair, under.action_id, letter_up, where)
		var thrown_up: Array = strike_blend(sim, under, driver.alpha())
		if not thrown_up.is_empty():
			var stage_up: Array = [pair, up[0], up[1], pair]
			pair = stage_up[int(thrown_up[0])]
			to = stage_up[int(thrown_up[0]) + 1]
			t = float(thrown_up[1])
	var recorded: bool = GroundMotion.holds(where)
	if GroundMotion.RIGGED.has(where) and recorded:  # Its strikes come from a recording, over the position held.
		pair = built.pair
		to = {}
	FighterRig.pose_pair(_clinch_rigs[top], _clinch_rigs[1 - top], pair, _ground_frame, to, t)
	if not recorded:
		_pose_up_kick(sim, top)
	if recorded:  # From a recording (D613, D619).
		var rigs: Array[FighterRig] = [_clinch_rigs[top], _clinch_rigs[1 - top]]
		GroundMotion.pose_hold(_bodies_for(top), where, _ground_frame, _ground_far, _held_clock(), grips, posture, _ground_hit(sim, top), rigs)
	else:
		for i in 2:
			figures[i].body.follow(_clinch_rigs[i])
	_ground_last = [built.pair, _ground_frame, top]
	return true


## Seconds of them tied up, for the recorded holds (D613): still while paused, and in the tests that hold them still.
func _held_clock() -> float:
	return _stir_clock if stirring else 0.0


## The ground strike being thrown, for GroundMotion.pose_hold: the man on top's, or the man underneath's; {} for none.
func _ground_hit(sim: FightSim, top: int) -> Dictionary:
	for by in 2:
		var who: int = top if by == 0 else 1 - top
		var f: FighterState = sim.fighters[who]
		if (GroundMotion.STRIKES if by == 0 else GroundMotion.BOTTOM_STRIKES).has(f.action_id) or GroundMotion.LEG_STRIKES.get(f.action_id, -1) == by:
			var thrown: Array = strike_blend(sim, f, driver.alpha())
			if not thrown.is_empty():
				return {"by": by, "action": f.action_id, "stage": int(thrown[0]), "share": float(thrown[1]),
					"letter": figures[who].arm_letter(0 if FighterFigure.limb_for(f.action_id).begins_with("lead") else 1)}
	return {}


## The referee has got to them after stopping it on the ground (D607): the punching is over.
func _finish_on_ground() -> bool:
	return not _finish.is_empty() and String(_finish.result) != FightSim.RESULT_SUB and float(_finish.seconds) >= STOP_GROUND_FROM


## A fight stopped on the ground (D607): fighter `top` lets go and kneels up off him while the referee waves it off.
func _pose_stopped_ground(where: String, top: int) -> bool:
	if not _finish.has("let_go"):
		_finish.let_go = true
		_roll = {}
		_clinch_last = []
		for figure in figures:
			figure.body.ease_over(STOP_GROUND_SECONDS)
	FighterRig.pose_pair(_clinch_rigs[top], _clinch_rigs[1 - top], GroundPair.stopped(where, _ground_far), _ground_frame)
	for i in 2:
		figures[i].body.follow(_clinch_rigs[i])
	return true


func _pose_up_kick(sim: FightSim, top: int) -> void:
	var bottom: int = 1 - top
	var fighter: FighterState = sim.fighters[bottom]
	if fighter.action_id != "up_kick":
		return
	var phase: Array = strike_blend(sim, fighter, driver.alpha())
	if phase.is_empty() or int(phase[0]) == 0:
		return
	var amount: float = float(phase[1]) if int(phase[0]) == 1 else 1.0 - float(phase[1])
	_clinch_rigs[bottom].up_kick(figures[bottom].arm_letter(0), _clinch_rigs[top], amount, figures[bottom]._miss)


## The three guard positions share one path. If another pass or recovery wins
## before the first one finishes, continue from the point actually on screen.
func _start_ground_path(previous: String, where: String, pair: Dictionary) -> void:
	if previous == "side_control" and where == "mount":
		var path := GroundPair.mount_path(_ground_last, pair, _ground_frame)
		_roll = {"from": _ground_last, "path": path, "left": 1.3, "duration": 1.3, "destination": _ground_key, "position": previous}
		return
	if where == "back_control":
		var path := GroundPair.back_take_path(_ground_last, pair, _ground_frame)
		_roll = {"from": _ground_last, "path": path, "left": 1.5, "duration": 1.5, "destination": _ground_key, "position": previous}
		return
	var guards: Array[String] = ["full_guard", "half_guard", "side_control"]
	if previous not in guards or where not in guards:  # In and out of the crucifix, and anything else with no path of its own.
		if FighterFigure.RECORDED:
			var path: Array = TakedownPair.chain([[_ground_last[0], _ground_last[1]], [pair, _ground_frame]])
			_roll = {"from": _ground_last, "path": path, "left": SHIFT_SECONDS, "duration": SHIFT_SECONDS, "destination": _ground_key, "position": previous}
		return
	if not _roll.has("guard_keys"):
		var holds := {}
		holds[previous] = _ground_last
		holds[where] = [pair, _ground_frame]
		for guard: String in guards:
			if not holds.has(guard):
				holds[guard] = [GroundPair.build(guard, {}, false, _ground_far).pair, _ground_frame]
		var path := GroundPair.guard_path(holds.full_guard, holds.half_guard)
		var halfway := path.size() - 1
		var passing := GroundPair.pass_path(holds.half_guard, holds.side_control[0], holds.side_control[1])
		path.append_array(passing.slice(1))
		var keys := {"full_guard": 0, "half_guard": halfway, "side_control": path.size() - 1}
		_roll = {"from": _ground_last, "path": path, "guard_keys": keys, "x": float(keys[previous])}
	var start := float(_roll.x)
	var end := float(_roll.guard_keys[where])
	var half := float(_roll.guard_keys.half_guard)
	var outside := absf(maxf(start, half) - maxf(end, half))
	var inside := absf(minf(start, half) - minf(end, half))
	var duration := maxf(0.02, inside / half * 1.4 + outside / (float(_roll.guard_keys.side_control) - half) * (0.95 if end > start else 1.25))
	_roll.position = previous
	_roll.erase("recorded")
	_roll.start_x = start
	_roll.end_x = end
	_roll.duration = duration
	_roll.left = duration
	_roll.destination = _ground_key


## A roll under way (D289): from the pose before it over onto their sides to `now` (the new position, fighter
## `top` on top). False once it is over.
func _pose_roll(now: Dictionary, top: int, delta: float) -> bool:
	var from: Array = _roll.from
	var was_top: int = int(from[2])
	if was_top != top:
		_roll_leg_settle = SkinnedBody.EASE_MAX + delta
	if not _roll.has("path"):
		var to: Dictionary = ClinchPair.swap(now) if top != was_top else now
		_roll.path = GroundPair.roll_path(from[0], from[1], to, _ground_frame, _roll.get("position", "full_guard"))
	_roll.left = float(_roll.left) - delta * float(_roll.get("rate", 1.0))
	var t: float = clampf(1.0 - float(_roll.left) / float(_roll.get("duration", ROLL_SECONDS)), 0.0, 1.0)
	var x := lerpf(float(_roll.get("start_x", 0.0)), float(_roll.get("end_x", _roll.path.size() - 1)), smoothstep(0.0, 1.0, t))
	_roll.x = x
	TakedownPair.pose_along(_clinch_rigs[was_top], _clinch_rigs[1 - was_top], _roll.path, x)
	if not _roll.has("recorded"):
		_roll.recorded = GroundMotion.roll(String(_roll.get("position", "")), _ground_key.get_slice(" ", 0), was_top != top)
		if not _roll.recorded.is_empty():
			for figure in figures:
				figure.body.ease_over(GROUND_EASE)
	if not _roll.recorded.is_empty():  # From a recording (D613).
		GroundMotion.pose_roll(_bodies_for(was_top), _roll.recorded, t, from[1], _ground_frame, was_top != top, _ground_far)
	elif FighterFigure.RECORDED:  # Nobody recorded it: from one recorded hold to the next along the rig's path (D619).
		var rigs: Array[FighterRig] = [_clinch_rigs[was_top], _clinch_rigs[1 - was_top]]
		var before: String = _roll.get("position", "")
		var after: String = _ground_key.get_slice(" ", 0)
		if before == "back_control" and was_top != top and GroundMotion.HOLDS.has(after):
			_roll.turned_out = true
			GroundMotion.pose_turn_out(_bodies_for(was_top), after, t, from[1], _ground_frame, _ground_far, _held_clock())
		elif after == "back_control" and before != "mount" and was_top == top:
			TakedownPair.pose_along(rigs[0], rigs[1], _roll.path, 0.0)
			GroundMotion.pose_take_back(_bodies_for(top), rigs, before, t, from[1], _ground_frame, _ground_far, _held_clock())
		else:
			GroundMotion.pose_between(_bodies_for(was_top), rigs, before, after, t, from[1], _ground_frame, was_top != top, _ground_far, _held_clock())
	else:
		for i in 2:
			figures[i].body.follow(_clinch_rigs[i])
	if t >= 1.0:
		if FighterFigure.RECORDED:
			for figure in figures:
				figure.body.ease_over(GROUND_EASE)
		_roll = {}
		_ground_last = [now, _ground_frame, top]
	return true


## How far a ground strike is (D289), [stage, share]: stage 0 cocking it (the first COCK_SHARE of its telegraph and
## wind-up), 1 throwing it (the rest of the wind-up; landed through its active part, which can be a tick long),
## 2 bringing it back (recovery); empty when he isn't striking.
static func strike_blend(sim: FightSim, f: FighterState, fraction: float = 0.0) -> Array:
	var total: float = maxf(1.0, sim.phase_ticks(f, f.action_id, f.phase))
	var done: float = clampf((total - f.phase_ticks_left + fraction) / total, 0.0, 1.0)
	match f.phase:
		"telegraph", "windup":
			var telegraph: float = sim.phase_ticks(f, f.action_id, "telegraph")
			var windup: float = sim.phase_ticks(f, f.action_id, "windup")
			var so_far: float = done * total + (telegraph if f.phase == "windup" else 0.0)
			var p: float = clampf(so_far / maxf(1.0, telegraph + windup), 0.0, 1.0)
			if p < COCK_SHARE:
				return [0, smoothstep(0.0, 1.0, p / COCK_SHARE)]
			return [1, smoothstep(0.0, 1.0, (p - COCK_SHARE) / (1.0 - COCK_SHARE))]
		"active":
			return [1, 1.0]
		"recovery":
			return [2, smoothstep(0.0, 1.0, done)]
	return []


## True when the ground position is drawn from the rig (D289): in a GroundPair position, no submission locked
## in, no one standing up or getting up (those are posed as moves, D368).
func rig_ground(sim: FightSim) -> bool:
	if _clinch_rigs.is_empty() or not GroundPair.POSITIONS.has(sim.situation.position) or not sim.hold().is_empty():
		return false
	if sim.situation.roles.find(PositionLibrary.TOP) < 0:
		return false
	for f: FighterState in sim.fighters:
		if GROUND_UNPOSED.has(f.action_id) and f.phase != "recovery":  # Stopped: back in the position.
			return false
	return true


## The ground grips as GroundPair.build takes them (D263, D264), with fighter `top` on top.
static func ground_grips_now(sim: FightSim, top: int) -> Dictionary:
	var g: Dictionary = sim.ground_grips()
	var bottom: int = 1 - top
	return {"wrists": int(g.wrists), "collar": bool(g.collar), "underhook": int(g.half_inside) == bottom,
		"crossface": int(g.half_inside) == top, "frame": bool(g.frame), "two_on_one": bool(g.two_on_one),
		"cover": sim.active_flags(bottom).has(FightSim.COVERED) or sim.fighters[bottom].action_id == FightSim.GROUND_COVER}


## The ground frame for the position the two are in (or `where`: a hold is drawn where it was locked from, D366)
## with fighter `top` on top, laid out as today's figures lay it out (lay_out): [its origin under the bottom man's hips and its +Z toward his feet, the side of him the top man
## is on along its +X, +1 (the side away from the camera, where lay_out puts him) or -1].
func ground_frame(sim: FightSim, top: int, where: String = "") -> Array:
	var spots: Array[Vector2] = [driver.shown_pos(0), driver.shown_pos(1)]
	var laid: Array[Dictionary] = lay_out(sim.situation.position if where == "" else where, top, spots)
	var bottom: int = 1 - top
	var feet: Vector2 = Vector2.from_angle(float(laid[bottom].facing))
	var z := _feet_off_fence(sim, bottom, Vector3(feet.x, 0.0, feet.y))
	var basis := Basis(Vector3.UP.cross(z), Vector3.UP, z)
	var at: Vector2 = Vector2(laid[bottom].at) + _ground_shift
	var away := -Vector3(CAMERA_FROM.x, 0.0, CAMERA_FROM.z)
	return [Transform3D(basis, Vector3(at.x, 0.0, at.y)), 1.0 if away.dot(basis.x) > 0.0 else -1.0]


## Which way a man underneath lies (D603): side on (`side_on`), or with his head to the fence when his back is on it,
## so he gets up along it without being spun round first.
func _feet_off_fence(sim: FightSim, bottom: int, side_on: Vector3) -> Vector3:
	return wall_frame(bottom).basis.z if sim.cage_proximity(bottom) == Octagon.CAGE_PINNED else side_on


## A turn under way (D287): the two go round each other from the pose before it to the one now (`built` in
## `frame`; after a spin-off, standing apart), then the fence rattles if it put a man on it.
func _pose_turn(sim: FightSim, built: Dictionary, frame: Transform3D, delta: float) -> void:
	var to: Array = []
	var start: Array = _turn.from
	if built.is_empty():  # Spin into the standing fighters' actual sides and centre.
		start = ClinchPair.for_actor(start, false)
		to = [ClinchPair.apart(), clinch_frame()]
	else:
		to = ClinchPair.effective(built, frame)
	_turn.left = float(_turn.left) - delta
	var t: float = clampf(1.0 - float(_turn.left) / TURN_SECONDS, 0.0, 1.0)
	ClinchPair.turning(_clinch_rigs[0], _clinch_rigs[1], start, to, t)
	if not built.is_empty() and ClinchMotion.holds("tie"):  # Going round each other tied up, from a recording (D614).
		if not _turn.has("middle"):
			var red: Vector3 = _clinch_rigs[0].bones.pelvis.global_position  # The bodies aren't posed yet this frame; the rigs are.
			var blue: Vector3 = _clinch_rigs[1].bones.pelvis.global_position
			_turn.apart = (red - blue) * Vector3(1, 0, 1)
			_turn.middle = (red + blue) / 2.0 * Vector3(1, 0, 1)
			for figure in figures:
				figure.body.ease_over(TURN_SETS_OFF * TURN_SECONDS)
		var way: float = Vector3(_turn.apart).signed_angle_to(frame.basis.z, Vector3.UP)
		if way < -PI / 2.0:  # Always the same way round.
			way += TAU
		var left: float = 1.0 - smoothstep(TURN_SETS_OFF, 1.0, t)
		var turned := Transform3D(Basis(Vector3.UP, -way * left) * frame.basis, frame.origin.lerp(_turn.middle, left))
		ClinchMotion.pose(figures[0].body, figures[1].body, {"pair": built.pair, "flip": built.flip, "kind": "tie"}, turned, _held_clock(), 0.0, [{}, {}])
	else:
		for i in 2:
			figures[i].body.follow(_clinch_rigs[i])
	if t >= 1.0:
		if bool(_turn.slam) and held_now(sim) >= 0:
			_slam(TURN_SLAM)
		_turn = {}
		_clinch_last = to
		_clinch_shown = "turned"  # Whatever comes next eases from here.


## A clinch takedown (D288): starts one when a man begins a TakedownPair move in the rig's clinch, and poses it
## while it lasts (the attempt, falling as it goes; the landing once it works; the sprawl that stopped it).
## Returns false when there is none to pose.
func _pose_takedown(sim: FightSim, delta: float) -> bool:
	if _takedown.is_empty() and not _start_takedown(sim):
		return false
	var by: int = int(_takedown.by)
	var f: FighterState = sim.fighters[by]
	var last: float = float((_takedown.path as Array).size() - 1)
	_carry_takedown()
	var played: float = delta * minf(1.0, driver.motion_rate())  # Slow motion slows it; double speed doesn't rush it.
	match String(_takedown.state):
		"attempt":
			if f.action_id != String(_takedown.action) or f.phase == "recovery" \
					or sim.situation.position != String(_takedown.where):
				_end_takedown(STUFF_EASE)  # Stopped some other way (a knee that drops him, the round ending).
				return false
			_takedown.x = attempt_x(sim, f, last, float(_takedown.timing.fall), driver.alpha(), int(_takedown.timing.get("entry", 1)))
		"landing":
			_takedown.left = float(_takedown.left) - delta
			var t: float = clampf(1.0 - float(_takedown.left) / float(_takedown.seconds), 0.0, 1.0)
			_takedown.x = lerpf(float(_takedown.from), last, pow(t, 1.5))  # Quicker as he comes down.
		"sprawl":
			var stuck: bool = f.action_id == String(_takedown.action) and f.phase == "recovery"
			_takedown.left = float(_takedown.left) - played
			_takedown.x = smoothstep(0.0, 1.0, 1.0 - float(_takedown.left) / SPRAWL_SECONDS)
			var worked: String = sim.fighters[1 - by].action_id
			if sim.situation.position != String(_takedown.where) or _someone_down(sim) or (not stuck and _moved_on(sim)):
				return _cut_takedown(sim, delta)
			if _strikes_from_here(worked):  # He lets the sprawl go to hit him: up over his head (D601).
				_stopped_path(StuffPair.SPRAWLED)
			elif not stuck and worked != "guillotine" and float(_takedown.left) <= 0.0:
				_stopped_path(StuffPair.SPRAWLED)  # Let up out of it.
		"stopped":
			var dropped: bool = _someone_down(sim) and (String(_takedown.get("move", "")) != "follow_down" or sim.is_over())
			if sim.situation.position != String(_takedown.where) or dropped or _moved_on(sim):
				return _cut_takedown(sim, delta)
			_play_stopped(sim, played)
		"hauled":
			_takedown.time = float(_takedown.time) + played
			_takedown.x = last * smoothstep(0.0, 1.0, float(_takedown.time) / float(_takedown.seconds))
			if sim.situation.position != String(_takedown.where) or sim.situation.roles.find(PositionLibrary.TOP) != int(_takedown.a) \
					or _someone_down(sim) or _is_new(sim.fighters[0]) or _is_new(sim.fighters[1]):
				_back_on_the_ground(CUT_EASE)
				return _pose_takedown(sim, delta) if _start_takedown(sim) else false
	var a: int = int(_takedown.a)
	var path: Array = _struck_path(sim, _takedown.path, float(_takedown.x))
	TakedownPair.pose_along(_clinch_rigs[a], _clinch_rigs[1 - a], path, float(_takedown.x))
	if _takedown.get("move", "") == "stand_up":
		_pose_up_kick(sim, a)
	if not _pose_recorded(sim, f) and not _pose_scrambling(sim):
		for i in 2:
			figures[i].body.follow(_clinch_rigs[i])
	if String(_takedown.state) == "landing" and float(_takedown.x) >= last:
		if float(_takedown.thud) > 0.0:
			takedown_landed.emit(float(_takedown.thud))
		if bool(_takedown.get("scramble", false)):  # Half worked: the scramble carries on from where it left them.
			_scramble_last = [ScramblePair.kneeling(), Transform3D((_takedown.path as Array)[0][1]), a]
		_end_takedown(float(_takedown.recorded.cut.settle) if _takedown.get("drawn", "") == "landing" else LAND_EASE)
	elif String(_takedown.state) == "stopped" and float(_takedown.x) >= last:
		_leave_stopped(CLINCH_EASE)
	elif String(_takedown.state) == "hauled" and float(_takedown.x) >= last:
		_back_on_the_ground(LAND_EASE)
	return true


## The takedown from its recording (D612, PairMotion) where it has one: the attempt, the landing, the sprawl on it and
## being stopped (D620). Returns false when the bodies take the rig's poses instead, easing from one to the other.
func _pose_recorded(sim: FightSim, f: FighterState) -> bool:
	var r: Dictionary = _takedown.get("recorded", {})
	var state: String = String(_takedown.state)
	var draws: String = state if not r.is_empty() and state in ["attempt", "landing", "sprawl", "stopped"] \
		and not bool(_takedown.get("scramble", false)) else ""
	if draws != String(_takedown.get("drawn", "")):
		if not (draws in ["landing", "stopped"] and _takedown.get("drawn", "") == "attempt") or r.has("fall"):
			for figure in figures:
				figure.body.ease_over(RECORDED_EASE)
		_takedown.drawn = draws
	if draws == "":
		return false
	var by: int = int(_takedown.by)
	if draws == "sprawl":
		var sprawling: Array[SkinnedBody] = _bodies_for(1 - by)
		if not _takedown.has("sprawl_room"):
			var z: Vector3 = Transform3D(r.room).basis.z
			_takedown.sprawl_room = PairMotion.sprawl_room(sprawling, Basis(-Vector3.UP.cross(z), Vector3.UP, -z))
		_takedown.sprawl_held = SPRAWL_SECONDS - float(_takedown.left)
		PairMotion.pose_sprawl(sprawling, _takedown.sprawl_held, _takedown.sprawl_room)
		return true
	if draws == "stopped":
		var ends: Array[Vector3] = []
		if String(_takedown.where) != PositionLibrary.CLINCH:
			ends.append_array([_stands_at(true).origin, _stands_at(false).origin])
		var sprawled := {}
		if String(_takedown.stop) == StuffPair.SPRAWLED and _takedown.has("sprawl_room"):
			sprawled = {"room": _takedown.sprawl_room, "held": _takedown.sprawl_held}
		PairMotion.pose_stopped(r, _bodies_for(by), String(_takedown.stop), float(_takedown.x) / float((_takedown.path as Array).size() - 1),
			float(_takedown.get("tried", 0.0)), ends, sprawled, _strike_at_shooter(sim))
		return true
	var tried: float = 0.0
	if draws == "attempt":
		var before: float = sim.phase_ticks(f, f.action_id, "telegraph") + sim.phase_ticks(f, f.action_id, "windup")
		var total: float = maxf(1.0, sim.phase_ticks(f, f.action_id, f.phase))
		var done: float = clampf(total - f.phase_ticks_left + driver.alpha(), 0.0, total)
		match f.phase:
			"telegraph":
				tried = done / maxf(1.0, before)
			"windup":
				tried = (sim.phase_ticks(f, f.action_id, "telegraph") + done) / maxf(1.0, before)
			"active":
				tried = 1.0 + done / total
		_takedown.tried = tried
	var landing: float = clampf(1.0 - float(_takedown.left) / float(_takedown.seconds), 0.0, 1.0) if draws == "landing" else -1.0
	PairMotion.pose(r, _bodies_for(by), tried, landing, (_takedown.path as Array)[(_takedown.path as Array).size() - 1][1], _strike_at_shooter(sim))
	return true


## Scrambles, the ways off the ground, hauled back down and following him down, from the nearest recordings (D622,
## ScrambleMotion). False when it isn't one of them.
func _pose_scrambling(sim: FightSim) -> bool:
	if not FighterFigure.RECORDED:
		return false
	var a: int = int(_takedown.a)
	var bodies: Array[SkinnedBody] = _bodies_for(a)
	var path: Array = _takedown.path
	if bool(_takedown.get("scramble", false)):  # A takedown half worked: down onto their knees tied up.
		if not _takedown.has("kneels"):
			_takedown.kneels = true
			for figure in figures:
				figure.body.ease_over(float(_takedown.seconds))
		ScrambleMotion.pose_kneeling(bodies, path[0][1], _held_clock())
		return true
	if not _takedown.has("from_men"):
		return false
	var move: String = _takedown.move
	var last: float = float(path.size() - 1)
	var x: float = float(_takedown.x)
	if not _takedown.has("way"):
		_takedown.way = _scramble_way(move)
	var way: Dictionary = _takedown.way
	if move == "follow_down" and String(_takedown.state) != "landing":
		way.down = sim.fighters[1 - a].is_down()
		if bool(way.down):  # Still falling, or already on his way back up.
			way.from[1] = _downed_now(sim, 1 - a)
	match String(_takedown.state):
		"hauled":
			ScrambleMotion.pose_hauled(move, bodies, way, _takedown.back, x / last)
		"stopped":
			ScrambleMotion.pose_missed(bodies, way, float(_takedown.got), x / last)
		_:
			way.x = x
			ScrambleMotion.pose(move, bodies, way)
			var kick: Array = strike_blend(sim, sim.fighters[1 - a], driver.alpha()) if move == "stand_up" and sim.fighters[1 - a].action_id == "up_kick" else []
			if not kick.is_empty() and int(kick[0]) > 0:
				ScrambleMotion.kick_up(bodies, way, figures[1 - a].arm_letter(0), float(kick[1]) if int(kick[0]) == 1 else 1.0 - float(kick[1]), figures[1 - a]._miss)
	return true


## What ScrambleMotion needs to know about the move under way: its frame, where the two started, and where they end.
func _scramble_way(move: String) -> Dictionary:
	var a: int = int(_takedown.a)
	var path: Array = _takedown.path
	var way := {"x": float(_takedown.x), "last": float(path.size() - 1), "from": _takedown.from_men, "stood": _takedown.stood,
		"frame": Transform3D(Transform3D(_takedown.home).basis, Transform3D(path[1][1]).origin),
		"stands": [_stands_at(true), _stands_at(false)], "southpaw": [figures[a].lead > 0.0, figures[1 - a].lead > 0.0]}
	if _takedown.has("lands"):
		var lands: Dictionary = _takedown.lands
		way.lands = _men_on_the_ground(a, lands.to, Transform3D(lands.way, Transform3D(path[path.size() - 1][1]).origin), lands.far, path)
	return way


## The two (fighter `top` first) as they are in the ground position `where` in `frame`: from its recording, or as the
## rig holds it at the end of `path`.
func _men_on_the_ground(top: int, where: String, frame: Transform3D, far: float, path: Array) -> Array[Dictionary]:
	if GroundMotion.HOLDS.has(where):
		return GroundMotion.held(_bodies_for(top), where, frame, far, 0.0)
	TakedownPair.pose_along(_clinch_rigs[top], _clinch_rigs[1 - top], path, float(path.size() - 1))
	return [GroundMotion.from_rig(_clinch_rigs[top]), GroundMotion.from_rig(_clinch_rigs[1 - top])]


## Where the man drawn as the path's "a" (or "b") stands at the end of it: between his feet, facing -Z.
func _stands_at(is_a: bool) -> Transform3D:
	var path: Array = _takedown.path
	var ends: Array = path[path.size() - 1]
	var man: Dictionary = ends[0]["a" if is_a else "b"]
	var root: Array = man.root
	return Transform3D(ends[1]) * Transform3D(Basis(Vector3.UP, deg_to_rad(float(man.get("turn", 0.0)))), Vector3(float(root[0]), 0.0, float(root[2])))


## Both bodies, fighter `first`'s first.
func _bodies_for(first: int) -> Array[SkinnedBody]:
	return [figures[first].body, figures[1 - first].body]


## A way up that didn't work (D603): hauled back down through sitting to the position he was getting up from. Off the
## fence he's laid down where he slid down it, his head to it, instead of being spun back round to how he lay before.
func _hauled_down() -> void:
	var td: Dictionary = _takedown
	var path: Array = [TakedownPair.now(td.path, float(td.x))]
	if float(td.x) > 1.4:
		path.append(td.path[1])
	var frame: Transform3D = _ground_last[1]
	if String(td.move) == "get_up_fence":
		frame = wall_frame(1 - int(td.a)).translated_local(Vector3(0.0, 0.0, DOWN_FENCE_HIPS))
	path.append([_ground_last[0], frame])
	td.path = TakedownPair.chain(path, true)
	_keep_off_fence(td.path, int(td.a))
	td.lies = Transform3D(td.path[path.size() - 1][1])
	if td.has("way"):
		td.back = _men_on_the_ground(int(td.a), _ground_key.get_slice(" ", 0), td.lies, _ground_far, td.path)
	td.state = "hauled"
	td.x = 0.0
	td.time = 0.0
	td.seconds = HAUL_SECONDS * float(path.size() - 1)


func _back_on_the_ground(seconds: float) -> void:
	var bottom: int = 1 - int(_takedown.a)
	var lies: Transform3D = _takedown.lies
	_end_takedown(seconds)
	if _ground_last.is_empty():
		return
	_ground_shift += Vector2(lies.origin.x - _ground_frame.origin.x, lies.origin.z - _ground_frame.origin.z)
	_ground_frame = lies
	_ground_last = [_ground_last[0], lies, 1 - bottom]


## Two tied up can be on the move while one tries a takedown (a drive to the fence still going, D602): the poses go
## with them, or they'd be left where it started and fly after the fight when it was over.
func _carry_takedown() -> void:
	var middle: Vector2 = (driver.shown_pos(0) + driver.shown_pos(1)) / 2.0
	var moved: Vector2 = middle - Vector2(_takedown.get("middle", middle))
	_takedown.middle = middle
	if moved.length() < 0.0001 or String(_takedown.get("where", "")) != PositionLibrary.CLINCH \
			or driver.sim.situation.position != PositionLibrary.CLINCH or String(_takedown.state) == "landing":
		return
	var by := Vector3(moved.x, 0.0, moved.y)
	var path: Array = []
	for key: Array in _takedown.path:
		path.append([key[0], Transform3D(key[1]).translated(by)])
	_takedown.path = path
	var start: Array = _takedown.get("start", [])
	if not start.is_empty():
		_takedown.start = [start[0], Transform3D(start[1]).translated(by)]
	if _takedown.has("frame"):
		_takedown.frame = Transform3D(_takedown.frame).translated(by)
	var recorded: Dictionary = _takedown.get("recorded", {})
	for room: String in ["room", "falls"]:
		if recorded.has(room):
			recorded[room] = Transform3D(recorded[room]).translated(by)


# --- A takedown stopped (D600, D601) ---------------------------------------------------------------

## The takedown was stopped (`reason` as FightEvent.GRAPPLE_STOPPED gives it, SPRAWLED once the sprawl is let go):
## from where it had got to, through what stopped it (StuffPair), back to the clinch it came from or to both in
## their stances where the sim has them.
func _stopped_path(reason: String) -> void:
	var td: Dictionary = _takedown
	td.by_action = driver.sim.fighters[1 - int(td.by)].action_id
	td.got = td.x
	var from: Array = TakedownPair.now(td.path, float(td.x))
	var frame: Transform3D = from[1]
	if not (td.path as Array).is_empty() and td.has("frame"):  # The throws' keys are turned into the landing's axes.
		frame = Transform3D(Transform3D(td.frame).basis, frame.origin)
	var kind: String = StuffPair.kind(String(td.action), reason)
	var path: Array = [from]
	for key: Dictionary in StuffPair.keys(String(td.action), reason):
		path.append([ClinchPair.mirror(key) if bool(td.get("mirror", false)) else key, frame])
	if String(td.where) == PositionLibrary.CLINCH and not (td.get("start", []) as Array).is_empty():
		path.append(td.start)
	else:
		path.append([_stances(frame, int(td.a)), frame])
	td.path = TakedownPair.chain(path)
	_keep_off_fence(td.path, int(td.a))
	if td.has("way"):
		td.way.stands = [_stands_at(true), _stands_at(false)]
	td.state = "stopped"
	td.x = 0.0
	td.seconds = StuffPair.SECONDS[kind]
	td.time = 0.0
	td.stop = kind
	for figure in figures:
		figure.body.ease_over(STOP_EASE)


## Both in their stances where they are drawn standing now, in `frame` (`a` the man on its +Z side).
func _stances(frame: Transform3D, a: int) -> Dictionary:
	var out := {}
	for man: String in ["a", "b"]:
		var i: int = a if man == "a" else 1 - a
		var at: Vector3 = frame.affine_inverse() * figures[i].global_position
		var spec: Dictionary = ScramblePair._stance(at.z, 0.0 if man == "a" else 180.0)
		spec = _mirrored(spec, figures[i].arm_letter(0) == "r")  # A southpaw.
		spec.root[0] = float(spec.root[0]) + at.x
		for foot: String in ["foot_l", "foot_r"]:
			spec[foot].at[0] = float(spec[foot].at[0]) + at.x
		out[man] = spec
	return out


## Plays the stopped takedown on by `played` seconds. While he's being hit over his head, it waits there.
func _play_stopped(sim: FightSim, played: float) -> void:
	var seconds: Array = _takedown.seconds
	var hitting: bool = _hitting_him(sim)
	_takedown.time = float(_takedown.time) + played
	var time: float = _takedown.time
	var x: float = 0.0
	for k in seconds.size():
		var step: float = float(seconds[k])
		if hitting and k == 1:  # Held at the first key until the strike is done.
			_takedown.time = minf(float(_takedown.time), float(seconds[0]))
			break
		if time < step:
			x += smoothstep(0.0, 1.0, time / step)
			break
		time -= step
		x += 1.0
	_takedown.x = x


## Whether the man who stopped the shot is hitting the shooter where he's stuck.
func _hitting_him(sim: FightSim) -> bool:
	var other: FighterState = sim.fighters[1 - int(_takedown.by)]
	return String(_takedown.get("stop", "")) != StuffPair.STRUCK and float(_takedown.x) <= 1.0 and _strikes_from_here(other.action_id) and other.phase != "recovery"


func _strikes_from_here(action: String) -> bool:
	return StuffPair.HANDS.has(action) or StuffPair.KNEES.has(action)


static func _is_new(f: FighterState) -> bool:
	return f.action_id != "" and f.phase != "recovery"


## Whether either man has started something the stopped takedown can't show: a strike by the man who stopped it is
## thrown from the pose while the shooter is still getting over his shot.
func _moved_on(sim: FightSim) -> bool:
	var by: int = int(_takedown.by)
	if _is_new(sim.fighters[by]):
		return true
	var other: FighterState = sim.fighters[1 - by]
	if not _is_new(other) or (String(_takedown.state) == "sprawl" and other.action_id == "guillotine"):
		return false
	if String(_takedown.get("stop", "")) == StuffPair.STRUCK and String(_takedown.by_action) == other.action_id and float(_takedown.time) < StuffPair.STRUCK_BACK:
		return false  # The strike that stopped it, still out.
	return not (_hitting_him(sim) and sim.fighters[by].phase == "recovery" and sim.fighters[by].action_id == String(_takedown.action))


static func _someone_down(sim: FightSim) -> bool:
	return sim.fighters[0].is_down() or sim.fighters[1].is_down() or sim.is_over()


## Cut short by a new move: straight on into it, from the pose they're in.
func _cut_takedown(sim: FightSim, delta: float) -> bool:
	_leave_stopped(CUT_EASE)
	return _pose_takedown(sim, delta) if _start_takedown(sim) else false


## Out of a stopped takedown over `seconds`. In the clinch the next move starts from the pose they were in.
func _leave_stopped(seconds: float) -> void:
	var left: Array = TakedownPair.now(_takedown.path, float(_takedown.x))
	var in_clinch: bool = String(_takedown.where) == PositionLibrary.CLINCH
	var a: int = int(_takedown.a)
	_end_takedown(seconds)
	if in_clinch:
		_clinch_last = ClinchPair.for_actor(left, a == 1)


## `path` with the strikes thrown during the shot laid over the keys around `x` (D601): a knee or a punch into the
## man shooting, or at him while he's stuck.
func _struck_path(sim: FightSim, path: Array, x: float) -> Array:
	var hit: Dictionary = _strike_at_shooter(sim)
	if hit.is_empty():
		return path
	var man: String = "a" if 1 - int(_takedown.by) == int(_takedown.a) else "b"
	var k: int = mini(floori(x), path.size() - 2)
	var out: Array = path.duplicate()
	for n: int in [k, k + 1]:
		out[n] = [StuffPair.with_strike(path[n][0], man, hit.action, hit.letter, [hit.stage, hit.share]), path[n][1]]
	return out


## The strike the other man is throwing at the one shooting, {action, letter, stage, share}, or {}. Only for the double
## leg and the catch-kick, whose shooter is there to hit.
func _strike_at_shooter(sim: FightSim) -> Dictionary:
	if not String(_takedown.action) in ["double_leg", "catch_kick_single"] or String(_takedown.state) == "landing":
		return {}
	var i: int = 1 - int(_takedown.by)
	var f: FighterState = sim.fighters[i]
	if not _strikes_from_here(f.action_id):
		return {}
	var blend: Array = strike_blend(sim, f, driver.alpha())
	if String(_takedown.get("stop", "")) == StuffPair.STRUCK:  # It has landed: his limb comes back as the man falls away from it.
		blend = [2, smoothstep(0.0, 1.0, float(_takedown.time) / StuffPair.STRUCK_BACK)]
	if blend.is_empty():
		return {}
	return {"action": f.action_id, "stage": int(blend[0]), "share": float(blend[1]),
		"letter": figures[i].arm_letter(0 if FighterFigure.limb_for(f.action_id).begins_with("lead") else 1)}


## Starts a takedown when a man in the clinch the rig posed last frame begins one: its path from that pose. Or
## a scramble, a way up or a shot from range (D368, D369: _start_move).
func _start_takedown(sim: FightSim) -> bool:
	if sim.situation.position != PositionLibrary.CLINCH or not sim.hold().is_empty():
		return _start_move(sim)
	var ease: float = TAKEDOWN_EASE
	for by in 2:
		var f: FighterState = sim.fighters[by]
		if not TakedownPair.MOVES.has(f.action_id) or f.phase == "recovery":
			continue
		if _clinch_last.is_empty():  # Begun the moment they tied up, before the clinch was drawn (D602): from the clinch it would be.
			var tied: Array = _clinch_build(sim, held_now(sim))
			_clinch_last = ClinchPair.effective(tied[0], tied[1])
			ease = CLINCH_EASE
		var start: Array = ClinchPair.for_actor(_clinch_last, by == 1)
		var lying: Array = landing_turn(sim, by, f.action_id)
		var tied_at: Transform3D = start[1]  # Before the throw's path turns it into the landing's axes.
		var path: Array = TakedownPair.path(f.action_id, start, lying[0], lying[1])
		var recorded: Dictionary = PairMotion.start(f.action_id, _bodies_for(by), path, tied_at, true, figures[by].lead > 0.0)
		_keep_off_fence(path, by)
		_takedown = {"by": by, "a": by, "action": f.action_id, "path": path, "x": 0.0, "state": "attempt",
			"thud": TakedownPair.TIMING[f.action_id].thud, "timing": TakedownPair.TIMING[f.action_id],
			"where": PositionLibrary.CLINCH, "ends": "ground", "start": start, "frame": start[1], "recorded": recorded,
			"mirror": TakedownPair.mirrored(f.action_id, start[1], lying[0], lying[1])}
		for figure in figures:
			figure.body.ease_over(ease)
		return true
	return false


## Starts a scramble, a way up (D368) or a shot from range or following him down (D369) when a man begins one:
## its path from the pose the rig drew last (the scramble, the ground position) or from the two standing apart.
func _start_move(sim: FightSim) -> bool:
	if _clinch_rigs.is_empty() or not sim.hold().is_empty():
		return false
	for by in 2:
		var f: FighterState = sim.fighters[by]
		if f.action_id == "" or f.phase == "recovery":
			continue
		var move: Dictionary = _move_for(sim, by)
		if move.is_empty():
			continue
		if String(move.where) != PositionLibrary.CLINCH and sim.situation.is_standing():
			var other_way: bool = figures[by].lead > 0.0
			if String(move.move) == "catch_kick_single":
				other_way = _kicking_leg(sim, 1 - by) != PairMotion.CAUGHT_LEG
			move.recorded = PairMotion.start(String(move.move), _bodies_for(by), move.path, move.path[0][1], false, other_way, sim.now % 2 == 0)
		if String(move.move) != "get_up_fence":  # Up the fence leans on it; the rest are kept inside it.
			_keep_off_fence(move.path, int(move.a))
		_takedown = move
		for figure in figures:
			figure.body.ease_over(TAKEDOWN_EASE)
		return true
	return false


## The move fighter `by` is starting from here, as _takedown holds it ({} when the rig doesn't pose it): a path
## (TakedownPair.chain) from the pose they are in, the man posed as "a", the move's TIMING and where it ends.
func _move_for(sim: FightSim, by: int) -> Dictionary:
	var action: String = sim.fighters[by].action_id
	var where: String = sim.situation.position
	var move: String = ""
	var a: int = by
	var keys_in: Array = []
	var landing: Array = []  # [pair, frame] where it lands on the ground, if it does.
	var lying_now: Array = []
	var home := Transform3D.IDENTITY  # The move's own frame, and what ScrambleMotion starts and ends it from (D622).
	var stood := Transform3D.IDENTITY
	var from_men: Array[Dictionary] = []
	var lands := {}
	if GROUND_UNPOSED.has(action) and GroundPair.POSITIONS.has(where):
		_lay_ground(sim)
		lying_now = _cut_roll(sim)
	if where == "scramble" and action in ["scramble", "get_up"] and not _scramble_last.is_empty():
		move = "scramble" if action == "scramble" else "scramble_up"
		var start: Array = ClinchPair.for_actor(_scramble_last, int(_scramble_last[2]) != by)
		var pair: Dictionary = start[0]
		var frame: Transform3D = start[1]
		keys_in = [[pair, frame]]
		home = frame
		from_men = ScrambleMotion.kneeling(_bodies_for(a), frame, _held_clock())
		for key: Dictionary in ScramblePair.keys(move):
			keys_in.append([key, frame])
		if ScramblePair.lands(move):
			var hips: Array = (keys_in[keys_in.size() - 1][0] as Dictionary).b.root
			landing = [TakedownPair.landing("double_leg"), Transform3D(landing_turn(sim, by, action)[0],
				frame * Vector3(float(hips[0]), 0.0, float(hips[2])))]
			lands = {"to": "full_guard", "way": Transform3D(landing[1]).basis, "far": -1.0}
	elif GROUND_UNPOSED.has(action) and not _ground_last.is_empty() and GroundPair.POSITIONS.has(where) \
			and _ground_key == "%s %d" % [where, sim.situation.roles.find(PositionLibrary.TOP)]:
		var top: int = int(_ground_last[2])
		a = top  # The ground pose's "a" is the man on top, whoever is getting up.
		var frame: Transform3D = _ground_last[1]
		move = action
		if action == "get_up" and sim.cage_proximity(by) == Octagon.CAGE_PINNED:
			move = "get_up_fence"  # His back on the fence: he walks up it (D368).
			frame = wall_frame(by)
		elif action == "stand_up" and top != by:
			return {}
		keys_in = [[lying_now[0], lying_now[1]]]
		home = frame
		from_men = _men_on_the_ground(a, where, _ground_last[1], _ground_far, [_ground_last])
		for key: Dictionary in ScramblePair.keys(move):
			keys_in.append([key, frame])
	elif sim.situation.is_standing() and (OPEN_SHOTS.has(action) or (action == "foot_sweep" and FighterFigure.RECORDED)):
		var other: int = 1 - by
		if action == "follow_down" and not sim.fighters[other].is_down():
			return {}
		move = action
		var mine: Vector3 = figures[by].global_position
		var his: Vector3 = figures[other].global_position
		if action == "follow_down" and _downed[other].has("down"):  # Where the fall laid him (D370), not his feet.
			his = _clinch_rigs[other].bones.pelvis.global_position
		var z := Vector3(mine.x - his.x, 0.0, mine.z - his.z)
		var gap: float = z.length()
		z = z.normalized() if gap > 0.01 else Vector3.BACK
		var origin: Vector3 = Vector3(his.x, 0.0, his.z) + (Vector3.ZERO if action == "follow_down" else z * ShotPair.BEHIND_FEET)
		var frame := Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), origin)
		var start: Dictionary = ShotPair.start(move, gap)
		var keys: Array[Dictionary] = ShotPair.keys(move, gap)
		if action == "catch_kick_single" and _kicking_leg(sim, other) == "l":  # Caught on his other side.
			start = ClinchPair.mirror(start)
			for n in keys.size():
				keys[n] = ClinchPair.mirror(keys[n])
		keys_in = [[start, frame]]
		for key: Dictionary in keys:
			keys_in.append([key, frame])
		var lying: Array = landing_turn(sim, by, action)
		var at: Vector2 = ShotPair.TIMING[move].at
		var to: String = String(sim.transition_for(by, action, PositionLibrary.SUCCESS).get("to", ""))
		landing = [ShotPair.landing(move, to, lying[1]), Transform3D(lying[0], frame * Vector3(at.x, 0.0, at.y))]
		if move == "follow_down":
			home = frame
			stood = Transform3D(frame.basis, mine * Vector3(1, 0, 1))
			lands = {"to": to, "way": lying[0], "far": lying[1]}
			from_men = [{}, _downed_now(sim, other)]
	if move == "":
		return {}
	if not landing.is_empty():
		keys_in.append(landing)
	var timing: Dictionary = ShotPair.TIMING[move] if ShotPair.TIMING.has(move) else ScramblePair.TIMING[move]
	var out := {"by": by, "a": a, "action": action, "move": move, "path": TakedownPair.chain(keys_in), "x": 0.0,
		"state": "attempt", "thud": float(timing.thud), "timing": timing, "where": where,
		"ends": "ground" if not landing.is_empty() else "standing"}
	if not from_men.is_empty():
		out.merge({"home": home, "stood": stood, "from_men": from_men})
	if not lands.is_empty():
		out.lands = lands
	return out


## Getting up begun the moment they landed, before the ground position was drawn (D602): laid out as it would be, so
## he gets up from it on the rig.
func _lay_ground(sim: FightSim) -> void:
	var where: String = sim.situation.position
	var top: int = sim.situation.roles.find(PositionLibrary.TOP)
	var key: String = "%s %d" % [where, top]
	if top < 0 or (_ground_key == key and not _ground_last.is_empty()):
		return
	var laid: Array = ground_frame(sim, top)
	_ground_frame = laid[0]
	_ground_far = laid[1]
	_ground_key = key
	_ground_last = [GroundPair.build(where, ground_grips_now(sim, top), false, _ground_far).pair, _ground_frame, top]


## Getting up in the middle of a roll or a pass (D602): the roll ends there, or it would be picked up again after the
## get-up from a position they've left. Returns where the two are now, [pair, frame]; _ground_last is where the roll
## was taking them.
func _cut_roll(sim: FightSim) -> Array:
	var top: int = sim.situation.roles.find(PositionLibrary.TOP)
	if _roll.is_empty() or top < 0:
		return _ground_last
	var now: Array = _drawn_on_the_ground(top)
	_roll = {}
	_roll_leg_settle = 0.0
	_ground_last = [GroundPair.build(sim.situation.position, ground_grips_now(sim, top), false, _ground_far).pair, _ground_frame, top]
	return now


## The ground pose on the screen now, part of the way through a roll or a pass if there is one, with fighter `top` as
## its "a": [pair, frame, top].
func _drawn_on_the_ground(top: int) -> Array:
	if not _roll.has("path") or not _roll.has("x"):
		return _ground_last
	return ClinchPair.for_actor(TakedownPair.now(_roll.path, float(_roll.x)), int(_roll.from[2]) != top) + [top]


## A man knocked down standing (D370, D371): posed from the rig falling the way the shot that dropped him sends him
## (KnockdownPose), lying there and getting up through a knee by the end of his time down, then eased back to today's
## figure. A knockout leaves him down. The other man is still today's figure.
func _pose_downed(sim: FightSim, delta: float) -> void:
	for i in _downed.size():
		var down: Dictionary = _downed[i]
		if down.is_empty() or i >= figures.size() or _clinch_rigs.size() < 2:
			continue
		var f: FighterState = sim.fighters[i]
		if not sim.situation.is_standing() or not (f.is_down() or sim.is_over()):
			if down.has("down") and sim.situation.is_standing():
				figures[i].body.ease_over(DOWN_EASE_OUT)  # Up: back to today's figure.
			_downed[i] = {}
			continue
		if not down.has("down"):
			_lay_out_knockdown(sim, i)
			figures[i].body.ease_over(DOWN_EASE_IN)
		var kind: String = String(down.kind)
		var seconds: float = (sim.now - int(down.tick) + driver.alpha()) / float(FightClock.TICKS_PER_SECOND)
		if sim.is_over():  # A knockout: the fall plays on from where it was and he stays down.
			if not down.has("ended"):
				down.ended = seconds
				down.after = 0.0
			down.after = float(down.after) + delta
			seconds = float(down.ended) + float(down.after)
		else:
			seconds = _stays_down(sim, i, seconds)
		var rise_at: float = float(down.seconds) - float(KnockdownPose.TIMING[kind].rise)
		var path: Array = down.down
		var x: float = float(path.size() - 1)
		if bool(down.ground):
			pass  # Dropped on the ground: already down.
		elif seconds < rise_at or sim.is_over():
			x = KnockdownPose.fall_x(path.size(), seconds, kind)
		if seconds >= rise_at and not sim.is_over():
			path = down.up
			x = KnockdownPose.rise_x(path.size(), seconds - rise_at, kind)
		KnockdownPose.pose_along(_clinch_rigs[i], _clinch_rigs[1 - i], path, x)
		if DownMotion.has(kind):  # From a recording (D615).
			var into: float = float(DownMotion.FALLS[kind].seconds) if bool(down.ground) else 0.0
			DownMotion.pose(figures[i].body, kind, maxf(seconds, into), float(down.seconds), sim.is_over(), down.own, down.fell, bool(down.mirror), _kicked(i))
		else:
			figures[i].body.follow(_clinch_rigs[i])


## How much of a kick the head of fighter `i`, who's down, is still taking: positive when it came from his right (D628).
func _kicked(i: int) -> float:
	var from: Vector3 = figures[1 - i].global_position - figures[i].body.hips_at()
	return float(figures[i]._hit.head) * (1.0 if from.dot(figures[i].body.global_basis.x) >= 0.0 else -1.0)


## How far into his knockdown fighter `i` is drawn, `seconds` into it: a man being kicked at stays as he is until the kick
## has landed or gone by, and then gets up a little quicker to be up in time (D623).
func _stays_down(sim: FightSim, i: int, seconds: float) -> float:
	var down: Dictionary = _downed[i]
	var by: FighterState = sim.fighters[1 - i]
	if ROUND_KICKS.has(by.action_id) and by.phase != "recovery":
		if not down.has("kicked") or down.has("free"):
			down.kicked = maxf(_stays_down_from(down, seconds), float(KnockdownPose.TIMING[String(down.kind)].fall) + 0.1)
			down.erase("free")
		return minf(seconds, float(down.kicked))
	if not down.has("kicked"):
		return seconds
	if not down.has("free"):
		down.free = seconds
	return _stays_down_from(down, seconds)


func _stays_down_from(down: Dictionary, seconds: float) -> float:
	if not down.has("free"):
		return seconds
	var all: float = float(down.seconds)
	var left: float = maxf(all - float(down.free), 0.25)
	return minf(seconds, lerpf(float(down.kicked), all, clampf((seconds - float(down.free)) / left, 0.0, 1.0)))


## Fighter `i` going down or getting up as his knockdown has him this moment (D615), as joints.
func _downed_now(sim: FightSim, i: int) -> Dictionary:
	var down: Dictionary = _downed[i]
	if not down.has("down") or not DownMotion.has(String(down.kind)):
		return GroundMotion.from_rig(_clinch_rigs[i])
	var seconds: float = (sim.now - int(down.tick) + driver.alpha()) / float(FightClock.TICKS_PER_SECOND)
	seconds = _stays_down(sim, i, seconds)
	var into: float = float(DownMotion.FALLS[down.kind].seconds) if bool(down.ground) else 0.0
	return DownMotion.joints(figures[i].body, down.kind, maxf(seconds, into), float(down.seconds), false, down.own, down.fell, bool(down.mirror))


## Lays out fighter `i`'s knockdown (D370): which way down (KnockdownPose.KINDS) by what dropped him, the frames,
## the fall's keys and getting up's, and his time down.
func _lay_out_knockdown(sim: FightSim, i: int) -> void:
	var down: Dictionary = _downed[i]
	var data: Dictionary = down.data
	var kind: String = "crumple"
	var ticks: int = FightSim.DOWN_TICKS
	if bool(data.get("liver", false)):
		kind = "liver"
		ticks = FightSim.LIVER_DOWN_TICKS
	elif data.has("leg"):
		kind = "leg"
		ticks = FightSim.LEG_DOWN_TICKS
	elif bool(data.get("flash", false)):
		kind = "stiff"
	var spot: Vector3 = figures[i].global_position
	spot.y = 0.0
	var facing: Vector2 = Vector2.from_angle(_facing[i])
	var twist: float = deg_to_rad(float(KnockdownPose.TIMING[kind].twist)) * _last_hit_turn[i]
	var own: Transform3D = knockdown_frame(Vector2(spot.x, spot.z), facing, 0.0)
	var fell: Transform3D = own
	if kind in ["stiff", "crumple"] and not bool(down.ground):
		var room: float = -1.0
		for extra: float in KNOCKDOWN_ROOM_TURNS:  # The way the shot sends him, or near it where there is room.
			var frame: Transform3D = knockdown_frame(Vector2(spot.x, spot.z), facing, twist + extra)
			var head: Vector3 = frame * Vector3(0.0, 0.0, KnockdownPose.LYING_LENGTH)
			if Octagon.distance_to_fence(Vector2(head.x, head.z)) > KnockdownPose.FENCE_ROOM:
				fell = frame
				room = 1.0
				break
		if room < 0.0:
			kind = "fence"
			fell = wall_frame(i) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	# A southpaw, or his right leg gone: the poses the other way round.
	var mirror: bool = int(data.leg) == FighterState.RIGHT_LEG if kind == "leg" else figures[i].arm_letter(0) == "r"
	var downs: Array = []
	var keys: Array[Dictionary] = KnockdownPose.falls(kind)
	for k in keys.size():
		downs.append([_mirrored(keys[k], mirror), own if k == 0 else fell])
	var ups: Array = []
	keys = KnockdownPose.rises(kind)
	for k in keys.size():
		ups.append([_mirrored(keys[k], mirror), own if k == keys.size() - 1 and kind != "fence" else fell])
	down.own = own
	down.fell = fell
	down.mirror = mirror != (kind == "leg")  # The recorded man goes down on his right knee, the older pose on its left.
	down.kind = kind
	down.down = downs
	down.up = ups
	down.seconds = float(ticks) / FightClock.TICKS_PER_SECOND


## A man's own frame for a knockdown (D370): the origin at `spot` on the canvas, facing `facing` (-Z), turned `twist`
## radians round (+Z behind him: the way he falls).
static func knockdown_frame(spot: Vector2, facing: Vector2, twist: float) -> Transform3D:
	var z := Vector3(-facing.x, 0.0, -facing.y).rotated(Vector3.UP, twist)
	z = z.normalized() if z.length() > 0.01 else Vector3.BACK
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(spot.x, 0.0, spot.y))


static func _mirrored(spec: Dictionary, mirror: bool) -> Dictionary:
	return ClinchPair.mirror({"a": spec}).a if mirror else spec


## The leg fighter `i` is kicking with (D369, the catch-kick single): "l" or "r", his rear leg when it can't tell.
func _kicking_leg(sim: FightSim, i: int) -> String:
	var limb: String = FighterFigure.limb_for(sim.fighters[i].action_id)
	return figures[i].arm_letter(0 if limb == "lead_leg" else 1)


## The frame the fence walk is posed in (D368) for fighter `bottom` getting up with his back on the fence: squared
## to the panel nearest him, its origin ScramblePair.FENCE_BACK in from the fence's face, +Z toward the middle.
func wall_frame(bottom: int) -> Transform3D:
	var spot: Vector2 = driver.shown_pos(bottom) + _ground_shift
	var n: Vector2 = Octagon.NORMALS[0]
	for normal: Vector2 in Octagon.NORMALS:
		if spot.dot(normal) > spot.dot(n):
			n = normal
	var at: Vector2 = spot - n * spot.dot(n) + n * (Octagon.APOTHEM - ScramblePair.FENCE_BACK)
	var z := Vector3(-n.x, 0.0, -n.y)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(at.x, 0.0, at.y))


## The scramble from the rig (D368): both men on their knees fighting for it, in the frame it started in (where
## the takedown that half worked left them, or between them). False when they aren't in a scramble.
func _pose_scramble(sim: FightSim) -> bool:
	if _clinch_rigs.is_empty() or sim.situation.position != "scramble" or not sim.hold().is_empty():
		_scramble_last = []
		return false
	if _scramble_last.is_empty():
		var red: Vector2 = driver.shown_pos(0) + _ground_shift
		var blue: Vector2 = driver.shown_pos(1) + _ground_shift
		var z := Vector3(red.x - blue.x, 0.0, red.y - blue.y)
		z = z.normalized() if z.length() > 0.01 else Vector3.BACK
		var middle: Vector2 = (red + blue) / 2.0
		_scramble_last = [ScramblePair.kneeling(), Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(middle.x, 0.0, middle.y)), 0]
	var a: int = int(_scramble_last[2])
	if _clinch_shown != "scramble":
		if _clinch_shown != TAKEDOWN_ENDED:
			for figure in figures:
				figure.body.ease_over(GROUND_EASE)
		_clinch_shown = "scramble"
	FighterRig.pose_pair(_clinch_rigs[a], _clinch_rigs[1 - a], _scramble_last[0], _scramble_last[1])
	if FighterFigure.RECORDED:
		ScrambleMotion.pose_kneeling(_bodies_for(a), _scramble_last[1], _held_clock())
		return true
	for i in 2:
		figures[i].body.follow(_clinch_rigs[i])
	return true


## The landing frame's turn for fighter `by`'s takedown `action` from here, laid out as today's figures will
## draw the ground position it ends in (lay_out): [the turn (its +Z toward the bottom man's feet), the side of
## him the top man is on along its +X, +1 or -1].
func landing_turn(sim: FightSim, by: int, action: String, result: String = PositionLibrary.SUCCESS) -> Array:
	var t: Dictionary = sim.transition_for(by, action, result)
	var top: int = by if String(t.get("roles", {}).get("actor", PositionLibrary.TOP)) == PositionLibrary.TOP else 1 - by
	var spots: Array[Vector2] = [driver.shown_pos(0), driver.shown_pos(1)]
	var laid: Array[Dictionary] = lay_out(String(t.get("to", "full_guard")), top, spots)
	var feet: Vector2 = Vector2.from_angle(float(laid[1 - top].facing))
	var z := _feet_off_fence(sim, 1 - top, Vector3(feet.x, 0.0, feet.y))
	var basis := Basis(Vector3.UP.cross(z), Vector3.UP, z)
	var side: Vector2 = Vector2(laid[top].at) - Vector2(laid[1 - top].at)
	return [basis, 1.0 if Vector3(side.x, 0.0, side.y).dot(basis.x) > 0.0 else -1.0]


## Moves each key of a takedown's path after the first in from the fence as far as it takes to keep both men's
## heads, backs and hips FENCE_GAP inside it (a double leg off the fence drives him along it, not through it).
func _keep_off_fence(path: Array, by: int) -> void:
	for k in range(1, path.size()):
		TakedownPair.pose_along(_clinch_rigs[by], _clinch_rigs[1 - by], path, float(k))
		var push := Vector2.ZERO
		for rig in _clinch_rigs:
			var points: Array[Vector3] = []
			for spot: String in FENCE_SPOTS:
				points.append(rig.point(spot))
			for joint: String in rig.joints:
				points.append(Vector3(rig.joints[joint]))
			for p: Vector3 in points:
				for normal: Vector2 in Octagon.NORMALS:
					var over: float = (Vector2(p.x, p.z) + push).dot(normal) - (Octagon.APOTHEM - FENCE_GAP)
					if over > 0.0:
						push -= normal * over
		var frame: Transform3D = path[k][1]
		path[k][1] = Transform3D(frame.basis, frame.origin + Vector3(push.x, 0.0, push.y))


## How far along its path a takedown attempt is (TakedownPair.path, `last` its last key): the entry (`entry` keys:
## the level change and the step in for a shot from range, D369) through its telegraph and wind-up, then `fall`
## of the way from there to the landing through its active part.
static func attempt_x(sim: FightSim, f: FighterState, last: float, fall: float, fraction: float = 0.0, entry: int = 1) -> float:
	var telegraph: float = sim.phase_ticks(f, f.action_id, "telegraph")
	var windup: float = sim.phase_ticks(f, f.action_id, "windup")
	var total: float = maxf(1.0, sim.phase_ticks(f, f.action_id, f.phase))
	var done: float = clampf(total - f.phase_ticks_left + fraction, 0.0, total)
	var e: float = float(entry)
	match f.phase:
		"telegraph":
			return e * smoothstep(0.0, 1.0, done / maxf(1.0, telegraph + windup))
		"windup":
			return e * smoothstep(0.0, 1.0, (telegraph + done) / maxf(1.0, telegraph + windup))
		"active":
			return e + (last - e) * fall * done / total
	return 0.0


## The takedown worked (`result` success) or half worked (a scramble): down to the canvas from where it is.
func _land(result: String) -> void:
	var td: Dictionary = _takedown
	var timing: Dictionary = td.timing
	var by: int = int(td.by)
	var half_to: String = String(driver.sim.transition_for(by, td.action, result).get("to", "")) \
		if result == PositionLibrary.PARTIAL else ""
	if result == PositionLibrary.PARTIAL and half_to == "scramble":
		td.path = TakedownPair.to_scramble([TakedownPair.now(td.path, float(td.x)), []])
		td.x = 0.0
		td.thud = TakedownPair.SCRAMBLE_THUD
		td.scramble = true
	elif String(td.ends) == "ground":
		if result == PositionLibrary.PARTIAL and td.action == "follow_down":  # Half worked: into his guard (D142).
			var path: Array = (td.path as Array).duplicate()
			var lying: Array = landing_turn(driver.sim, by, td.action, result)
			var last: Array = path[path.size() - 1]
			path[path.size() - 1] = [ShotPair.landing(td.action, half_to, lying[1]), Transform3D(lying[0], Transform3D(last[1]).origin)]
			td.path = TakedownPair.chain(path)
			td.lands = {"to": half_to, "way": lying[0], "far": lying[1]}
			td.erase("way")
		var landed: Vector3 = Transform3D(td.path[(td.path as Array).size() - 1][1]).origin
		var bottom: int = by if TakedownPair.PULLS.has(td.action) else 1 - by
		var spot: Vector2 = driver.shown_pos(bottom)
		_ground_shift = Vector2(landed.x, landed.z) - spot  # Today's figures carry on where he landed.
	td.state = "landing"
	td.from = td.x
	td.seconds = float(timing.land)
	if not (td.get("recorded", {}) as Dictionary).is_empty() and not bool(td.get("scramble", false)):
		td.seconds = float(td.recorded.cut.land)
	td.left = td.seconds


## The double leg sprawled on: down onto his knees under the sprawl, held there until his move is over.
func _sprawled() -> void:
	_takedown.path = TakedownPair.to_sprawl(_takedown.path, float(_takedown.x))
	_keep_off_fence(_takedown.path, int(_takedown.a))
	_takedown.state = "sprawl"
	_takedown.x = 0.0
	_takedown.left = SPRAWL_SECONDS


## The takedown is over: the bodies ease from where it left them to whatever comes next over `seconds`.
func _end_takedown(seconds: float) -> void:
	if _takedown.get("state", "") == "landing" and _takedown.get("ends", "") == "ground" and not _takedown.get("scramble", false):
		var bottom: int = driver.sim.situation.roles.find(PositionLibrary.BOTTOM)
		if bottom >= 0:
			var hips: Vector3 = _clinch_rigs[bottom].bones.pelvis.global_position
			_ground_shift = Vector2(hips.x, hips.z) - driver.shown_pos(bottom)
	elif _takedown.get("state", "") in ["landing", "stopped"] and driver.sim.situation.is_standing():
		var red: Vector3 = _clinch_rigs[0].bones.pelvis.global_position
		var blue: Vector3 = _clinch_rigs[1].bones.pelvis.global_position
		var was: Array[Vector2] = [Vector2(red.x, red.z), Vector2(blue.x, blue.z)]
		var to: Array[Vector2] = []
		for figure in figures:
			to.append(Vector2(figure.global_position.x, figure.global_position.z))
		_stand_shift += (was[0] + was[1] - to[0] - to[1]) / 2.0
		if _takedown.state == "landing":
			_stand_turn = wrapf(_stand_turn + (to[1] - to[0]).angle_to(was[1] - was[0]), -PI, PI)
	if _takedown.get("state", "") == "landing":  # Whatever they do on the ground next is laid out afresh, not from before (D602).
		_ground_key = ""
		_ground_last = []
		_roll = {}
	_takedown = {}
	_clinch_last = []
	_clinch_shown = TAKEDOWN_ENDED
	for figure in figures:
		figure.body.ease_over(seconds)


## Who is held on the fence in the clinch (D220), or -1.
func held_now(sim: FightSim) -> int:
	if sim.situation.position != PositionLibrary.CLINCH or not sim.hold().is_empty():
		return -1
	for i in 2:
		if sim.held_on_fence(i):
			return i
	return -1


## What the fence's moves are doing to the clinch pose (D287, ClinchPair.build's motion): a drive under way or
## being set up, the held man working off the fence, or a man breaking away.
func clinch_motion(sim: FightSim, held: int) -> Dictionary:
	var drive: Dictionary = sim.drive()
	if not drive.is_empty():
		return {"move": "drive", "by": int(drive.by), "step": _drive_travel}
	for i in 2:
		var f: FighterState = sim.fighters[i]
		if f.action_id == FightSim.FENCE_DRIVE and f.phase == "windup" and held != 1 - i:
			return {"move": "drive", "by": i, "step": 0.0}
		if i == held and ClinchPair.WORK_MOVES.has(f.action_id):
			return {"move": "work", "by": i, "action": f.action_id}
		if f.action_id == "clinch_break" and held < 0:
			return {"move": "break", "by": i}
	var post: Dictionary = sim.post()
	if not post.is_empty() and held == 1 - int(post.by):
		return {"move": "post", "by": int(post.by), "lead": figures[int(post.by)].arm_letter(0)}  # His hand on the held man's head (D490).
	for i in 2:
		var f: FighterState = sim.fighters[i]
		if f.action_id == FightSim.HEAD_POST and f.phase in ["active", "recovery"] and held == 1 - i:
			return {"move": "post", "by": i, "lead": figures[i].arm_letter(0)}
	return {}


## How far a drive has gone (for the steps), and the slam when it pins him on the fence.
func _track_drive(sim: FightSim, held: int) -> void:
	var driving: bool = not sim.drive().is_empty()
	var middle: Vector2 = (driver.shown_pos(0) + driver.shown_pos(1)) / 2.0
	if driving and not _drive_was:
		_drive_travel = 0.0
	elif driving:
		_drive_travel += middle.distance_to(_drive_from)
	_drive_from = middle
	if held >= 0 and held != _held_was and _drive_was:
		_slam(lerpf(DRIVE_SLAM_MIN, 1.0, clampf(_drive_travel / SLAM_FULL_AFTER, 0.0, 1.0)))
	_drive_was = driving
	_held_was = held


## A man slammed into the fence: it bows out and rattles.
func _slam(strength: float) -> void:
	_bow.speed = float(_bow.speed) + SLAM_DEPTH * strength * TAU * SLAM_HZ
	fence_slammed.emit(strength)


## The fence bowing where the held man's back is on it, springing back once he is off it.
func _bow_fence(held: int, delta: float) -> void:
	if held >= 0 and not _clinch_last.is_empty():
		_bow.at = _clinch_rigs[held].point("back")
	var want: float = PRESS_DEPTH if held >= 0 and not _clinch_last.is_empty() else 0.0
	var w: float = TAU * SLAM_HZ
	var left: float = delta
	while left > 0.0:  # Small steps, so a long frame doesn't throw the spring.
		var dt: float = minf(left, 1.0 / 120.0)
		_bow.speed = float(_bow.speed) + (-w * w * (float(_bow.depth) - want) - 2.0 * SLAM_DAMPING * w * float(_bow.speed)) * dt
		_bow.depth = float(_bow.depth) + float(_bow.speed) * dt
		left -= dt
	if _venue != null:
		_venue.bow_fence(_bow.at, maxf(float(_bow.depth), 0.0))


## How far the fence is bowed out where he is held now (metres).
func fence_bow() -> float:
	return maxf(float(_bow.depth), 0.0)


## True when the clinch is drawn from the rig (D286): both tied up in the clinch (not in a hold), each holding
## or fighting for grips, on the fence or getting off it (D287), or striking from there.
func rig_clinch(sim: FightSim) -> bool:
	if _clinch_rigs.is_empty() or sim.situation.position != PositionLibrary.CLINCH or not sim.hold().is_empty() or _finish_on_feet(sim):
		return false
	for f: FighterState in sim.fighters:
		var getting_over: bool = f.phase == "recovery" and (TakedownPair.MOVES.has(f.action_id) or f.action_id == "sprawl")
		if f.action_id != "" and not CLINCH_POSE_MOVES.has(f.action_id) and not CLINCH_STRIKES.has(f.action_id) \
				and not getting_over:  # A takedown stopped (D288): back in the clinch while he gets over it.
			return false
	return true


## The clinch pair's frame (D286): on the canvas between the two men, its +Z toward red.
func clinch_frame() -> Transform3D:
	var red: Vector3 = figures[0].global_position
	var blue: Vector3 = figures[1].global_position
	var z := Vector3(red.x - blue.x, 0.0, red.z - blue.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3((red.x + blue.x) / 2.0, 0.0, (red.z + blue.z) / 2.0))


## The clinch pair's frame with fighter `held` on the fence (D287): squared to the fence panel behind him, its
## origin ClinchPair.FENCE_Z in from the fence's face (out by as far as it is bowed), +Z toward red.
func fence_frame(held: int) -> Transform3D:
	var spot: Vector2 = driver.shown_pos(held)
	var n: Vector2 = Octagon.NORMALS[0]
	for normal: Vector2 in Octagon.NORMALS:
		if spot.dot(normal) > spot.dot(n):
			n = normal
	var middle: Vector2 = (driver.shown_pos(0) + driver.shown_pos(1)) / 2.0
	var at: Vector2 = middle - n * middle.dot(n) + n * (Octagon.APOTHEM + fence_bow() - ClinchPair.FENCE_Z)
	var toward_red: Vector2 = n if held == 0 else -n
	var z := Vector3(toward_red.x, 0.0, toward_red.y)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(at.x, 0.0, at.y))


## The camera's zoom against standing (1 standing, under 1 moved in), for sizing labels.
func zoom_share() -> float:
	return _zoom / ZOOM_STANDING


## The words under the fighters: the range standing, the position when tied up.
static func tag_text(sim: FightSim) -> String:
	if sim.situation.is_standing():
		return String(TAG_NAMES.get(sim.band(), sim.band()))
	var text: String = String(sim.positions.get_position(sim.situation.position).name)
	var hold: Dictionary = sim.hold()
	if not hold.is_empty():
		return "%s · %s's %s" % [text, sim.fighters[int(hold.attacker)].name, String(sim.actions.get_action(hold.action_id).name).to_lower()]
	var top: int = sim.situation.roles.find(PositionLibrary.TOP)
	if top >= 0:
		text += " · %s %s" % [sim.fighters[top].name, sim.positions.top_label(sim.situation.position)]
	return text


## Standing, where the two are drawn (D281): the same line between them, the gap shrunk to a person's reach
## (drawn_gap), moving whoever has more room off the fence, so a man on the fence stays on it.
static func standing_spots(spots: Array[Vector2]) -> Array[Vector2]:
	var gap: float = spots[0].distance_to(spots[1])
	var cut: float = gap - drawn_gap(gap)
	if cut <= 0.0 or gap < 0.001:
		return spots.duplicate()
	var toward: Vector2 = (spots[1] - spots[0]) / gap
	var room: Array[float] = []
	for p: Vector2 in spots:
		room.append(clampf((Octagon.distance_to_fence(p) - Octagon.BODY_MARGIN) / Octagon.NEAR_WITHIN, 0.0, 1.0))
	var share: float = 0.5 if room[0] + room[1] < 0.001 else room[0] / (room[0] + room[1])
	return [spots[0] + toward * cut * share, spots[1] - toward * cut * (1.0 - share)]


## The drawn gap for a sim gap (D281): see DRAWN_FROM, DRAWN_SHARE and DRAWN_UNTIL.
static func drawn_gap(gap: float) -> float:
	if gap <= DRAWN_FROM:
		return gap
	var squeezed: float = DRAWN_FROM + (minf(gap, DRAWN_UNTIL) - DRAWN_FROM) * DRAWN_SHARE
	return squeezed + maxf(0.0, gap - DRAWN_UNTIL)


## Standing with his hand posted on the other man's head (D490), the drawn gap closes to this (metres).
const POST_GAP: float = 0.95


## How far fighter i steps in for the strike he's throwing (metres, D281), from the drawn gap: enough for it to
## land at its contact gap (FighterFigure.AIMS), less SHORT_BY when the sim has it out of range. Eased in over
## the telegraph and windup, held through the active part, and taken back over the recovery.
static func lunge_for(sim: FightSim, i: int, gap: float, fraction: float = 0.0) -> float:
	var f: FighterState = sim.fighters[i]
	if sim.posting(i) and sim.situation.is_standing() and not FighterFigure.AIMS.has(f.action_id):
		return minf(maxf(0.0, gap - POST_GAP), LUNGE_MAX)  # In at arm's length, his hand on the man's head (D490).
	if not FighterFigure.AIMS.has(f.action_id) or not sim.actions.has(f.action_id):
		return 0.0
	var action: Dictionary = sim.actions.get_action(f.action_id)
	var need: float = gap - StandingMotion.gap_for(f.action_id)
	if not action.ranges.has(sim.band()):
		need -= SHORT_BY
	if need <= 0.0:  # Too near for it: he gives a little ground to throw it at its own length (D611).
		need = maxf(need, -GIVES_GROUND) if FighterFigure.RECORDED else 0.0
	var total: float = maxf(1.0, sim.phase_ticks(f, f.action_id, f.phase))
	var progress: float = clampf((total - f.phase_ticks_left + fraction) / total, 0.0, 1.0)
	var ease: float = 0.0
	match f.phase:
		"telegraph": ease = 0.6 * smoothstep(0.0, 1.0, progress)
		"windup": ease = lerpf(0.6, 1.0, progress)
		"active": ease = 1.0
		"recovery": ease = 1.0 - smoothstep(0.0, 1.0, progress)
	return minf(need, LUNGE_MAX) * ease


## Standing, the drawn spots with each striker stepped in toward the other (lunge_for) and each man hit
## knocked back (`knock`, metres), kept inside the fence (D281).
static func strike_spots(sim: FightSim, spots: Array[Vector2], knock: Array[float], fraction: float = 0.0) -> Array[Vector2]:
	var gap: float = spots[0].distance_to(spots[1])
	if gap < 0.001:
		return spots.duplicate()
	var toward: Vector2 = (spots[1] - spots[0]) / gap
	var lunge: Array[float] = [lunge_for(sim, 0, gap, fraction), lunge_for(sim, 1, gap, fraction)]
	# Two men stepping in together share the step: they stop at the shorter strike's contact gap.
	var closest: float = LUNGE_CLOSEST
	if lunge[0] > 0.0 and lunge[1] > 0.0:
		closest = maxf(closest, minf(_contact(sim, 0), _contact(sim, 1)))
	elif lunge[0] > 0.0 or lunge[1] > 0.0:  # One man in: a short shot (the uppercut, D360) gets in to its contact.
		closest = minf(closest, _contact(sim, 0 if lunge[0] > 0.0 else 1))
	var room: float = maxf(0.0, gap - closest)
	if lunge[0] + lunge[1] > room:
		var scale: float = room / (lunge[0] + lunge[1])
		lunge = [lunge[0] * scale, lunge[1] * scale]
	var a: Vector2 = spots[0] + toward * (lunge[0] - knock[0])
	var b: Vector2 = spots[1] - toward * (lunge[1] - knock[1])
	return [Octagon.keep_inside(a), Octagon.keep_inside(b)]


## A man who kicks or stomps on one who's down goes round to his head for it, and back afterwards (D623): he went down
## away from him, so his head is a body's length further off than he was.
func _round_to_the_head(sim: FightSim, spots: Array[Vector2], delta: float) -> Array[Vector2]:
	var out: Array[Vector2] = spots.duplicate()
	for i in 2:
		var f: FighterState = sim.fighters[i]
		var kicking: bool = ROUND_KICKS.has(f.action_id) and not _downed[1 - i].is_empty()
		if kicking and figures[1 - i].body != null:
			var head: Vector3 = figures[1 - i].body.joint_at("Head")
			var hips: Vector3 = figures[1 - i].body.hips_at()
			_round_head[i] = Vector2(head.x, head.z)
			_round_hips[i] = Vector2(hips.x, hips.z)
			_round_at[i] = kick_spot(spots[i], _round_head[i], _round_hips[i], StandingMotion.gap_for(f.action_id))
		var ready: float = float(sim.phase_ticks(f, f.action_id, "telegraph") + sim.phase_ticks(f, f.action_id, "windup")) \
				/ FightClock.TICKS_PER_SECOND if kicking else ROUND_BACK
		_round_to[i] = move_toward(_round_to[i], 1.0 if kicking else 0.0, delta / maxf(ready, 0.05))
		if _round_to[i] <= 0.0:
			continue
		var share: float = smoothstep(0.0, 1.0, _round_to[i])
		var wide: Vector2 = (_round_at[i] - spots[i]).orthogonal().normalized()  # Round him, not through him.
		if wide.dot(_round_hips[i] - spots[i]) > 0.0:
			wide = -wide
		out[i] = Octagon.keep_inside(spots[i].lerp(_round_at[i], share) + wide * ROUND_WIDE * sin(PI * share))
	return out


## Where a man at `from` kicks the `head` of one lying with his `hips` there, `gap` metres off it: straight at it, but
## never from over his body (ROUND_OFF radians off it at least).
static func kick_spot(from: Vector2, head: Vector2, hips: Vector2, gap: float) -> Vector2:
	var along: Vector2 = head.direction_to(hips)
	var way: Vector2 = head.direction_to(from)
	var off: float = along.angle_to(way)
	if absf(off) < ROUND_OFF:
		way = along.rotated(ROUND_OFF if off >= 0.0 else -ROUND_OFF)
	return Octagon.keep_inside(head + way * gap)


static func _contact(sim: FightSim, i: int) -> float:
	if sim.posting(i) and not FighterFigure.AIMS.has(sim.fighters[i].action_id):
		return POST_GAP
	return StandingMotion.gap_for(sim.fighters[i].action_id)


## The two move labels lean apart on screen when both are up, so they don't print over each other (D281).
func _side_labels() -> void:
	if figures.size() < 2 or camera == null or not camera.is_inside_tree():
		return
	var left: float = camera.unproject_position(figures[0]._head.global_position).x
	var right: float = camera.unproject_position(figures[1]._head.global_position).x
	var both: bool = figures[0]._move_label.visible and figures[1]._move_label.visible
	figures[0].label_side = (-1.0 if left <= right else 1.0) if both else 0.0
	figures[1].label_side = -figures[0].label_side


## Where each fighter is drawn and the way he faces (radians on the canvas), from their sim spots:
## face to face standing, laid out by GROUND_LAYOUTS on the ground (D210). Plain numbers, so it can be tested.
static func ground_spots(sim: FightSim, spots: Array[Vector2]) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	for i in spots.size():
		placed.append({ "at": spots[i], "facing": (spots[1 - i] - spots[i]).angle() })
	var where: String = sim.situation.position
	var roles: Array = sim.situation.roles
	var hold: Dictionary = sim.hold()
	if not hold.is_empty():
		if ActionLibrary.is_leg_lock(sim.actions.get_action(hold.action_id)):
			return placed
		where = String(hold.from)  # Held where it was locked from (D126).
		roles = hold.from_roles
	if where == PositionLibrary.CLINCH:
		var direction: Vector2 = (spots[1] - spots[0]).normalized()
		if direction.is_zero_approx():
			direction = Vector2.RIGHT
		var middle: Vector2 = (spots[0] + spots[1]) / 2.0
		var a: Vector2 = middle - direction * CLINCH_BODY_GAP / 2.0
		var b: Vector2 = middle + direction * CLINCH_BODY_GAP / 2.0
		# Shift the pair together at the fence, preserving the physical room between bodies.
		for normal: Vector2 in Octagon.NORMALS:
			var over: float = maxf(a.dot(normal), b.dot(normal)) - (Octagon.APOTHEM - Octagon.BODY_MARGIN)
			if over > 0.0:
				a -= normal * over
				b -= normal * over
		return [{"at": a, "facing": direction.angle()}, {"at": b, "facing": (-direction).angle()}]
	var top: int = roles.find(PositionLibrary.TOP)
	if not GROUND_LAYOUTS.has(where) or top < 0:
		return placed
	return lay_out(where, top, spots)


## Where the two are drawn in the ground position `where` (GROUND_LAYOUTS) with fighter `top` on top, from
## their sim spots (ground_spots; the takedowns land in it, D288).
static func lay_out(where: String, top: int, spots: Array[Vector2]) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	for i in spots.size():
		placed.append({ "at": spots[i], "facing": (spots[1 - i] - spots[i]).angle() })
	if not GROUND_LAYOUTS.has(where):
		return placed
	var bottom: int = 1 - top
	var layout: Dictionary = GROUND_LAYOUTS[where]
	# He lies across the screen, so neither man hides the other from the camera: feet toward whichever
	# side of the screen the sim has the top man on. The top man's side (positive `at.y`) is the far one.
	var across: Vector2 = Vector2(CAMERA_FROM.z, -CAMERA_FROM.x).normalized()
	var away: Vector2 = -Vector2(CAMERA_FROM.x, CAMERA_FROM.z).normalized()
	var feet: Vector2 = across if (spots[top] - spots[bottom]).dot(across) >= 0.0 else -across
	if layout.get("facing_camera", false):  # Sat up facing you, so the man behind him is behind him on screen too.
		feet = (feet * tan(LIE_TURN) - away).normalized()
	else:
		feet = (feet + away * tan(LIE_TURN)).normalized()  # Turned a little, so a man across him isn't end-on.
	var side: Vector2 = feet.orthogonal()
	if side.dot(away) < 0.0:
		side = -side
	var at: Vector2 = layout.at
	var face: Vector2 = layout.face
	placed[bottom] = { "at": spots[bottom], "facing": feet.angle() }
	placed[top] = { "at": spots[bottom] + feet * at.x + side * at.y, "facing": (feet * face.x + side * face.y).angle() }
	return placed


func _show_tag(sim: FightSim, middle: Vector2, delta: float) -> void:
	var text: String = tag_text(sim)
	if text != _tag_text:
		_tag_text = text
		_tag_scale = TAG_BUMP
	_tag_scale = lerpf(_tag_scale, 1.0, 1.0 - exp(-3.0 * delta))
	_tag.text = text
	_tag.modulate = TAG_COLOURS.get(sim.band(), Color.WHITE)
	# Labels are sized in metres: shrink them as the camera moves in so they stay the same on screen.
	_tag.scale = Vector3.ONE * _tag_scale * zoom_share()
	# Just in front of the fighters as the camera sees them, on the canvas.
	_tag.position = Vector3(middle.x, 0.05, middle.y) + Vector3(0.9, 0.0, 0.9).rotated(Vector3.UP, free_cam.aim_swing(camera_swing))


## The fight screen's HUD names a locked-in hold on its danger meter, so the words under the fighters step aside for
## it (D466). Off for the tools that draw the cage without the HUD.
var hud_names_holds: bool = false


## How far round from CAMERA_FROM the camera is turned now (radians about the vertical, D361).
var camera_swing: float = 0.0
var _swing_want: float = 0.0


var camera_rise: float = 0.0
var _rise_want: float = 0.0


## The camera's direction from what it looks at, turned `swing` radians round from CAMERA_FROM and raised
## `rise` radians more above it (D361).
static func camera_from(swing: float, rise: float = 0.0) -> Vector3:
	var from: Vector3 = CAMERA_FROM.normalized()
	var flat := Vector3(from.x, 0.0, from.z)
	var up: float = minf(atan2(from.y, flat.length()) + rise, 1.4)
	return (flat.normalized() * cos(up) + Vector3.UP * sin(up)).rotated(Vector3.UP, swing)


## The swing (radians from CAMERA_FROM, at most CAMERA_SWING_MAX either way) that sees two men standing at
## `a` and `b` most side-on; 0 when they're on top of each other.
static func side_on_swing(a: Vector2, b: Vector2) -> float:
	var line: Vector2 = b - a
	if line.length() < 0.2:
		return 0.0
	var base: float = atan2(CAMERA_FROM.x, CAMERA_FROM.z)
	var along: float = atan2(line.x, line.y)
	var best: float = INF
	for side: float in [PI / 2.0, -PI / 2.0]:
		var turn: float = wrapf(along + side - base, -PI, PI)
		if absf(turn) < absf(best):
			best = turn
	return clampf(best, -CAMERA_SWING_MAX, CAMERA_SWING_MAX)


## How side-on two men at `a` and `b` are to a camera turned `swing` (1 square across the view, 0 one behind
## the other).
static func side_on(a: Vector2, b: Vector2, swing: float) -> float:
	var line: Vector2 = b - a
	if line.length() < 0.2:
		return 1.0
	var from: Vector3 = camera_from(swing)
	var view := Vector2(from.x, from.z).normalized()
	return absf(view.cross(line.normalized()))


func _place_camera(delta: float, middle: Vector2 = Vector2.ZERO, sim: FightSim = null, shown: Array[Vector2] = []) -> void:
	if sim == null and hall_drift:
		_drift_round_the_hall(delta)
		return
	var want_zoom: float = ZOOM_STANDING
	if sim != null and not sim.situation.is_standing():
		want_zoom = ZOOM_CLINCH if sim.situation.position == PositionLibrary.CLINCH else ZOOM_GROUND
	var k: float = 1.0 - exp(-CAMERA_SPEED * delta)
	var follow: float = FOLLOW_SHARE if sim == null or sim.situation.is_standing() else 1.0
	if sim != null and sim.situation.is_standing():
		# Wide separation needs the whole tactical space, including the retreating fighter.
		want_zoom = maxf(want_zoom, sim.fighters[0].pos.distance_to(sim.fighters[1].pos) * 0.92 + 2.8)
	_focus = _focus.lerp(Vector3(middle.x, 0.6, middle.y) * follow, k)
	_zoom = lerpf(_zoom, want_zoom, k)
	camera.size = _zoom
	var distance: float = _zoom / (2.0 * tan(deg_to_rad(camera.fov) / 2.0))
	if sim == null or not sim.situation.is_standing() or shown.size() < 2:
		_swing_want = 0.0
		_rise_want = 0.0
	else:
		if side_on(shown[0], shown[1], camera_swing) < CAMERA_SIDE_ON_BELOW:
			_swing_want = side_on_swing(shown[0], shown[1])
		var left: float = side_on(shown[0], shown[1], _swing_want)
		var short: float = (CAMERA_RISE_BELOW - left) / (CAMERA_RISE_BELOW - CAMERA_RISE_FULL)
		_rise_want = CAMERA_RISE_MAX * clampf(short, 0.0, 1.0)
	var turn: float = 1.0 - exp(-CAMERA_TURN_SPEED * delta)
	camera_swing = lerp_angle(camera_swing, _swing_want, turn)
	camera_rise = lerpf(camera_rise, _rise_want, turn)
	_aim(camera_swing + view_turn, camera_rise, distance, view_zoom)


## Turns the camera by hand `turn` radians round and `tilt` up (D472–D476: the arrow keys).
func turn_camera(turn: float, tilt: float) -> void:
	free_cam.turn_by(turn, tilt, aimed_swing, aimed_rise)


## A right-drag of `pixels` across the screen.
func drag_camera(pixels: Vector2) -> void:
	free_cam.drag(pixels, aimed_swing, aimed_rise)


## Zooms it `notches` wheel notches in (negative is out).
func zoom_camera(notches: float) -> void:
	free_cam.zoom_by(notches, aimed_swing, aimed_rise)


## Puts it back to the normal camera (C), easing there.
func reset_camera() -> void:
	free_cam.reset()


## Aims the camera at the focus from `swing` and `rise` at `distance` times `zoom`, with the hand's turn laid over
## them (D472–D476): what the camera would do on its own, unless it's been turned.
func _aim(swing: float, rise: float, distance: float, zoom: float) -> void:
	aimed_swing = free_cam.aim_swing(swing)
	aimed_rise = free_cam.aim_rise(rise)
	var share: float = zoom * free_cam.aim_zoom()
	camera.size = _zoom * share
	camera.position = _focus + camera_from(aimed_swing, aimed_rise) * distance * share
	camera.look_at(_focus, Vector3.UP)


## The hall with nobody in it (D435): the camera turning slowly round the cage's centre, pulled back.
func _drift_round_the_hall(delta: float) -> void:
	_hall_turn = wrapf(_hall_turn + HALL_TURN_SPEED * delta, -PI, PI)
	camera_swing = _hall_turn
	camera_rise = 0.0
	_focus = Vector3(0.0, 0.6, 0.0)
	_zoom = ZOOM_STANDING * HALL_ZOOM
	camera.size = _zoom
	var distance: float = _zoom / (2.0 * tan(deg_to_rad(camera.fov) / 2.0))
	camera.position = _focus + camera_from(camera_swing, camera_rise) * distance
	camera.look_at(_focus, Vector3.UP)


func _on_event(event: FightEvent) -> void:
	if event.type == FightEvent.FIGHT_ENDED and event.data.get("result", "") == FightSim.RESULT_SUB and not _hold_pose.is_empty():
		_tap_time = 0.0  # He tapped (D366): the hold plays his hand tapping.
	if event.type == FightEvent.FIGHT_ENDED and holds_finish(event.data):
		_finish = {"result": event.data.result, "winner": int(event.data.get("winner", -1)), "seconds": 0.0, "shown": false}
	# Tell cues (D51): the playtest's opponents are scouted, so their tells show.
	if event.type == FightEvent.ROUND_ENDED:
		_tell_until = [-1, -1]
		_round_cut = true
		if driver != null and not driver.sim.clock.is_fight_over():
			_cuts_open = true  # The cutman works on his cuts between rounds (D376), not after the last: close_cuts.
		return
	if event.actor in [0, 1] and figures.size() == 2:
		_show_strike(event)
	if event.type == FightEvent.KNOCKDOWN and event.actor in [0, 1]:
		_downed[event.actor] = {"data": event.data, "tick": event.tick, "ground": not driver.sim.situation.is_standing()}
	if event.type == FightEvent.GRAPPLE_WON and event.data.get("result", "") == PositionLibrary.SUCCESS \
			and GroundPair.ROLLS.has(String(event.data.get("action_id", ""))) and not _ground_last.is_empty():
		for figure in figures:
			figure.body.reset_rolling_pose()
		var from: Array = _drawn_on_the_ground(int(_ground_key.get_slice(" ", 1)))
		var anchor := figures[int(from[2])].body.hips_at()
		var source_position := _ground_key.get_slice(" ", 0)
		var duration := 2.6 if source_position == "half_guard" else ROLL_SECONDS
		_roll = {"from": from, "anchor": anchor, "left": duration, "duration": duration, "position": source_position}
	if event.type == FightEvent.GRAPPLE_WON and event.data.get("result", "") == "turned" and not _clinch_last.is_empty():
		_turn = {"from": _clinch_last, "left": TURN_SECONDS, "slam": event.data.action_id == "turn_him"}
	if not _takedown.is_empty() and event.actor == int(_takedown.by) and String(_takedown.state) == "attempt" \
			and String(event.data.get("action_id", "")) == String(_takedown.action):
		var result: String = String(event.data.get("result", ""))
		if event.type == FightEvent.GRAPPLE_WON and result in [PositionLibrary.SUCCESS, PositionLibrary.PARTIAL]:
			_land(result)
		elif event.type == FightEvent.GRAPPLE_STOPPED and event.data.get("reason", "") == "sprawled on":
			_sprawled()
		elif event.type == FightEvent.GRAPPLE_STOPPED and TAKEDOWNS.has(String(_takedown.action)):
			_stopped_path(String(event.data.get("reason", "")))  # Stuffed (D600).
		elif event.type == FightEvent.GRAPPLE_WON:
			_end_takedown(PRESSED_EASE)  # Pressed on the fence: up into the clinch.
		elif event.type == FightEvent.GRAPPLE_STOPPED:
			if GROUND_UNPOSED.has(String(_takedown.action)) and not _ground_last.is_empty():
				_hauled_down()  # Kept down (D603).
			else:
				_end_takedown(STUFF_EASE)  # A scramble stopped: back where the sim leaves them.
	var sim: FightSim = driver.sim
	var triggers: TriggerLibrary = TriggerLibrary.shared()
	for i in sim.fighters.size():
		if i == driver.player:
			continue
		for tell: Dictionary in sim.fighters[i].tells:
			if triggers.has(tell.trigger) and triggers.matches(tell.trigger, event, i):
				if tell_watch != null:
					tell_watch.set_off(tell, event.tick)
				if tell_watch == null or tell_watch.cues(tell):
					_tell_limb[i] = FighterFigure.limb_for(String(tell.action))
					_tell_until[i] = event.tick + int(tell.get("within_ms", 1000)) / FightClock.TICK_MS
		# A habit he hadn't been found out on, followed through: seen often enough, it's found (D401).
		if tell_watch != null and event.actor == i and event.type == FightEvent.ACTION_PHASE \
				and String(event.data.phase) in ["telegraph", "windup"]:
			var spotted: String = tell_watch.started(String(event.data.get("action_id", "")), event.tick)
			for tell: Dictionary in sim.fighters[i].tells:
				if spotted != "" and Scouting.key(tell) == spotted:
					tell_spotted.emit(tell)
		# The tell's move is under way: the cue's job is done.
		if event.actor == i and event.type == FightEvent.ACTION_PHASE and event.data.phase == "active":
			_tell_until[i] = -1
	if event.type == FightEvent.CALL_ANSWERED and event.data.outcome == LiveCalls.IGNORED and event.actor < figures.size():
		figures[event.actor].show_ignored()


## A strike's outcome on both men (D281): the thrower's aim follows it, the man hit reacts.
func _show_strike(event: FightEvent) -> void:
	var a: int = event.actor
	var action: String = String(event.data.get("action_id", ""))
	match event.type:
		FightEvent.STRIKE_LANDED:
			var covered: bool = bool(event.data.get("covered", false))
			figures[a].show_outcome(action, "covered" if covered else "landed")
			var hook: bool = FighterFigure.AIMS.has(action) and String(FighterFigure.AIMS[action].bend) in ["out", "round"]
			var turn: float = 0.0
			if hook:  # A hook or round kick turns his head away from the side it came from.
				turn = 1.0 if String(FighterFigure.AIMS[action].limb).begins_with("lead") == (figures[a].lead < 0.0) else -1.0
			figures[1 - a].show_hit(String(event.data.target), float(event.data.damage), covered, turn)
			_mark_hit(a, action, event.data, covered)
			if not covered:
				_last_hit_turn[1 - a] = turn
		FightEvent.STRIKE_MISSED:
			var reason: String = String(event.data.get("reason", ""))
			var outcome: String = "missed"
			if reason == "out of range":
				outcome = "short"
			elif String(event.data.get("by_action", "")) == "check_kick":
				outcome = "checked"
			figures[a].show_outcome(action, outcome)


func _build_cage() -> void:
	_venue = LocalVenue.new()
	add_child(_venue)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 40.0
	camera.size = ZOOM_STANDING
	camera.near = 0.1
	camera.far = 60.0
	add_child(camera)
	camera.current = true
	_place_camera(1.0)


func _build_debug_marks() -> void:
	for within: float in [Octagon.NEAR_WITHIN, Octagon.PINNED_WITHIN]:
		var line := MeshInstance3D.new()
		line.mesh = _octagon_outline(Octagon.APOTHEM - Octagon.BODY_MARGIN - within)
		var m: StandardMaterial3D = FighterFigure._material(Color(1.0, 1.0, 1.0, 0.45))
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		line.material_override = m
		line.position.y = 0.02
		_debug.add_child(line)
	for i in 2:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.985
		torus.outer_radius = 1.0
		torus.rings = 64
		ring.mesh = torus
		var m: StandardMaterial3D = FighterFigure._material(Color(FIGHTER_COLOURS[i], 0.6))
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = m
		ring.visible = false
		_debug.add_child(ring)
		_want_rings.append(ring)


## A flat octagon `height` thick, corners at `corner` metres. CylinderMesh puts a corner on
## the z axis, so turn it PI / 8 to line it up with the fence (Octagon.NORMALS).
static func _octagon_slab(corner: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = corner
	mesh.bottom_radius = corner
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	return mesh


## An octagon outline on the canvas, `apothem` metres from the centre to each side.
static func _octagon_outline(apothem: float) -> ImmediateMesh:
	var corner: float = apothem / cos(PI / 8.0)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for k in 9:
		var p: Vector2 = Vector2.from_angle(PI / 8.0 + k * PI / 4.0) * corner
		mesh.surface_add_vertex(Vector3(p.x, 0.0, p.y))
	mesh.surface_end()
	return mesh
