class_name StuffPair
extends RefCounted
## Takedowns that get stopped, from the rig (D600): what the two do between the shot failing and squaring up again.
## Written like TakedownPair's keys: the man who shot is "a" (on the +Z side, facing -Z) and the man who stopped it
## "b", in the frame the takedown started in. ArenaView plays them from wherever the attempt had got to, then to the
## clinch it came from or to the two in their stances. Presentation only.

const ANKLE: float = FighterRig.ANKLE_UP
## How each stop is shown, by FightEvent.GRAPPLE_STOPPED's reason: "defended" by the move (keys), "stopped" by a
## strike into it, "sprawled on" (ArenaView holds the sprawl, then these keys get them up) and anything else (out of
## range, nothing to catch) a shot that falls short.
const STRUCK := "stopped"
const SPRAWLED := "sprawled on"
const DEFENDED := "defended"
const SHORT := "short"
## Real seconds from one key to the next, the last to the clinch or the stances. A new move by either man cuts it
## short (ArenaView.CUT_EASE).
const SECONDS := {
	"double_leg": [0.2, 0.2, 0.3],
	"catch_kick_single": [0.2, 0.3],
	"outside_trip": [0.2, 0.3],
	"hip_throw": [0.22, 0.32],
	"guard_pull": [0.25, 0.35],
	STRUCK: [0.12, 0.2, 0.32],
	SHORT: [0.18, 0.3, 0.32],
	SPRAWLED: [0.25, 0.22, 0.3],
}
## The strikes he can throw at a man stuck under him or shooting at him (hands and knees); a kick lets him up.
const HANDS: Array[String] = ["jab", "cross", "hook", "uppercut", "overhand", "body_hook", "rear_body_hook",
	"short_hook", "short_uppercut", "short_body_hook", "elbow"]
const KNEES: Array[String] = ["knee"]
## How far of the way to his head a knee is driven (all the way folds the thigh up against his own chest), and the
## seconds the strike that stopped a shot takes to come back down.
const KNEE_SHARE: float = 0.85
const KNEE_TOP: float = -0.05  # metres above his own hips the knee comes at most
const STRUCK_BACK: float = 0.3


## The keys for `action` stopped for `reason`, before the last one (the clinch or the stances).
static func keys(action: String, reason: String) -> Array[Dictionary]:
	match kind(action, reason):
		SPRAWLED:
			return [over_his_head(), shoved_off()]
		STRUCK:
			return [struck(), rocked_back()]
		SHORT:
			return [fell_short(), up_from_short()]
		"double_leg":
			return [hips_back(), shoved_off()]
		"catch_kick_single":
			return [leg_out()]
		"outside_trip":
			return [stepped_out()]
		"hip_throw":
			return [sat_low()]
		"guard_pull":
			return [stood_up_out()]
	return []


## The key of SECONDS (and of `keys`) for `action` stopped for `reason`.
static func kind(action: String, reason: String) -> String:
	if reason in [STRUCK, SPRAWLED]:
		return reason
	return action if reason == DEFENDED and SECONDS.has(action) else SHORT


## The keys with names, for the preview and the tests.
static func examples() -> Dictionary:
	return {"contest": TakedownPair._dl_contest(), "hips_back": hips_back(), "shoved_off": shoved_off(),
		"hopping": ShotPair.hopping(), "leg_out": leg_out(), "stepped_out": stepped_out(), "sat_low": sat_low(),
		"stood_up_out": stood_up_out(), "over_his_head": over_his_head(), "struck": struck(),
		"rocked_back": rocked_back(), "fell_short": fell_short(), "up_from_short": up_from_short()}


# --- The double leg -----------------------------------------------------------------------------

## Stuffed: blue has thrown his hips back out of reach, his weight on red's shoulders and a hand pushing his head
## down; red's hands have slipped down off his thighs and his back knee is on the canvas.
static func hips_back() -> Dictionary:
	return {
		"a": {
			"root": [0.1, 0.46, 0.4], "turn": -6, "lean": 58, "bend": [12, 0, -6], "head": [-20, -8],
			"hand_l": {"at": [-0.2, 0.42, -0.42], "pole": [-0.9, -0.5, 0.3]},
			"hand_r": {"at": [0.26, 0.4, -0.42], "pole": [0.9, -0.5, 0.3]},
			"foot_l": {"at": [-0.16, ANKLE, 0.24]},
			"foot_r": {"at": [0.2, ANKLE, 0.92], "pole": [0, -0.6, -1], "flat": 0.0},
		},
		"b": {
			"root": [0.0, 0.72, -0.72], "turn": 180, "lean": 50, "bend": [16, 0, 0], "head": [-16, 0],
			"hand_l": {"to": "a.blade_r", "off": [0.0, 0.0, 0.03], "pole": [0.8, -0.2, 0.4]},
			"hand_r": {"to": "a.back_of_head", "off": [0.0, 0.0, 0.03], "pole": [-0.8, -0.2, 0.4]},
			"foot_l": {"at": [0.26, ANKLE, -0.94], "flat": 0.4},
			"foot_r": {"at": [-0.26, ANKLE, -1.16], "flat": 0.4},
		},
	}


## Shoved off: blue back up on his feet, stiff-arming red's shoulders away; red on one knee, a hand coming back up.
static func shoved_off() -> Dictionary:
	return {
		"a": {
			"root": [0.06, 0.56, 0.5], "turn": -4, "lean": 26, "bend": [10, 0, 0], "head": [-8, 0],
			"hand_l": {"to": "b.fore_r", "off": [0.0, -0.04, 0.0], "pole": [-0.9, -0.7, 0.2]},
			"foot_l": {"at": [-0.16, ANKLE, 0.18]},
			"foot_r": {"at": [0.2, ANKLE, 0.92], "pole": [0, -0.6, -1], "flat": 0.0},
		},
		"b": {
			"root": [0.0, 0.84, -0.56], "turn": 180, "lean": 26, "bend": [16, 0, 0], "head": [-4, 0],
			"hand_l": {"to": "a.shoulder_r", "off": [0.0, 0.03, -0.04], "pole": [0.8, -0.6, 0.2]},
			"hand_r": {"to": "a.shoulder_l", "off": [0.0, 0.03, -0.04], "pole": [-0.8, -0.6, 0.2]},
			"foot_l": {"at": [0.18, ANKLE, -0.5]},
			"foot_r": {"at": [-0.2, ANKLE, -0.94]},
		},
	}


## Up over him out of the sprawl: blue's feet back under him, crouched over red's head with a hand on the back of
## it; red on his knees, his hands on the canvas. Also where he hits him from while he's stuck there.
static func over_his_head() -> Dictionary:
	return {
		"a": {
			"root": [0.0, 0.45, 0.6], "lean": 70, "bend": [14, 0, 0], "head": [-30, 0],
			"hand_l": {"at": [-0.24, 0.08, 0.1], "pole": [-1, -0.3, 0.3]},
			"hand_r": {"at": [0.24, 0.08, 0.12], "pole": [1, -0.3, 0.3]},
			"foot_l": {"at": [-0.2, ANKLE, 1.0], "pole": [0, -0.2, -1], "flat": 0.0},
			"foot_r": {"at": [0.2, ANKLE, 1.0], "pole": [0, -0.2, -1], "flat": 0.0},
		},
		"b": {
			"root": [0.0, 0.76, -0.58], "turn": 180, "lean": 44, "bend": [16, 0, 0], "head": [-14, 0],
			"hand_l": {"to": "a.back_of_head", "off": [0.0, 0.0, 0.04], "pole": [0.8, -0.3, 0.3]},
			"hand_r": {"to": "a.blade_l", "off": [0.0, 0.0, 0.03], "pole": [-0.8, -0.3, 0.3]},
			"foot_l": {"at": [0.22, ANKLE, -0.5]},
			"foot_r": {"at": [-0.24, ANKLE, -0.86]},
		},
	}


# --- A strike into the shot, and one that falls short --------------------------------------------

## Caught coming in: the shot stopped dead, red's head knocked up and his chest with it, his hands flung off
## blue's legs; blue tall over him.
static func struck() -> Dictionary:
	return {
		"a": {
			"root": [0.06, 0.58, 0.58], "turn": -6, "lean": 6, "bend": [-12, 0, 0], "head": [-34, 14],
			"hand_l": {"at": [-0.44, 0.84, 0.22], "pole": [-1, -0.6, 0.4]},
			"hand_r": {"at": [0.48, 0.8, 0.26], "pole": [1, -0.6, 0.4]},
			"foot_l": {"at": [-0.16, ANKLE, 0.26]},
			"foot_r": {"at": [0.2, ANKLE, 1.0], "pole": [0, -0.6, -1], "flat": 0.0},
		},
		"b": {
			"root": [0.0, 0.87, -0.34], "turn": 176, "lean": 4, "bend": [8, 0, 0], "head": [10, 0],
			"foot_l": {"at": [0.16, ANKLE, -0.12]},
			"foot_r": {"at": [-0.18, ANKLE, -0.58]},
		},
	}


## Rocking back off it: red sat back over his rear leg with his gloves coming up, blue stepping off.
static func rocked_back() -> Dictionary:
	return {
		"a": {
			"root": [0.05, 0.68, 0.72], "turn": -8, "lean": 8, "bend": [10, 0, 0], "head": [6, 0],
			"foot_l": {"at": [-0.16, ANKLE, 0.42]},
			"foot_r": {"at": [0.2, ANKLE, 1.04]},
		},
		"b": {
			"root": [0.0, 0.86, -0.42], "turn": 168, "lean": 6, "bend": [6, 0, 0], "head": [6, 0],
			"foot_l": {"at": [0.16, ANKLE, -0.18]},
			"foot_r": {"at": [-0.18, ANKLE, -0.66]},
		},
	}


## Fallen short: red stretched out reaching for legs that aren't there, a knee and a hand on the canvas; blue
## hopped back out of it.
static func fell_short() -> Dictionary:
	return {
		"a": {
			"root": [0.08, 0.43, 0.5], "turn": -6, "lean": 66, "bend": [10, 0, 0], "head": [-34, 0],
			"hand_l": {"at": [-0.18, 0.1, -0.13], "pole": [-0.9, -0.3, 0.3]},
			"hand_r": {"at": [0.24, 0.34, -0.34], "pole": [0.9, -0.5, 0.3]},
			"foot_l": {"at": [-0.16, ANKLE, 0.3]},
			"foot_r": {"at": [0.2, ANKLE, 1.04], "pole": [0, -0.6, -1], "flat": 0.0},
		},
		"b": {
			"root": [0.0, 0.82, -0.96], "turn": 172, "lean": 16, "bend": [10, 0, 0], "head": [4, 0],
			"hand_l": {"at": [0.18, 0.92, -0.5], "pole": [0.8, -0.8, 0.2]},
			"hand_r": {"at": [-0.18, 0.9, -0.52], "pole": [-0.8, -0.8, 0.2]},
			"foot_l": {"at": [0.18, ANKLE, -0.86]},
			"foot_r": {"at": [-0.2, ANKLE, -1.28]},
		},
	}


## Up out of it: red pushing up onto his lead foot, his gloves coming back up; blue watching him from his stance.
static func up_from_short() -> Dictionary:
	return {
		"a": {
			"root": [0.06, 0.64, 0.56], "turn": -8, "lean": 24, "bend": [10, 0, 0], "head": [-8, 0],
			"foot_l": {"at": [-0.16, ANKLE, 0.24]},
			"foot_r": {"at": [0.2, ANKLE, 0.92]},
		},
		"b": ScramblePair._stance(-1.0, 180.0),
	}


# --- The catch-kick single -----------------------------------------------------------------------

## The leg pulled out: blue has stamped his caught leg back down behind him, a hand on red's head; red bent over
## empty hands.
static func leg_out() -> Dictionary:
	return {
		"a": {
			"root": [0.02, 0.78, 0.4], "turn": 6, "lean": 26, "bend": [12, 0, 0], "head": [-10, 0],
			"hand_l": {"at": [-0.28, 0.82, 0.0], "pole": [-1, -0.7, 0.3]},
			"hand_r": {"at": [0.1, 0.86, -0.04], "pole": [1, -0.7, 0.3]},
			"foot_l": {"at": [-0.18, ANKLE, 0.16]},
			"foot_r": {"at": [0.18, ANKLE, 0.66]},
		},
		"b": {
			"root": [0.0, 0.82, -0.62], "turn": 172, "lean": 18, "bend": [8, 0, 0], "head": [2, 0],
			"hand_l": {"to": "a.shoulder_r", "off": [0.0, 0.03, -0.04], "pole": [0.8, -0.6, 0.2]},
			"foot_l": {"at": [0.18, ANKLE, -0.42]},
			"foot_r": {"at": [-0.24, ANKLE, -0.98]},
		},
	}


# --- The clinch's throws ---------------------------------------------------------------------------

## The trip stepped out of: blue has pulled the hooked leg free and planted it wide behind him, his hips low and
## back; red's leg back on the canvas, still tied up with him.
static func stepped_out() -> Dictionary:
	return {
		"a": {
			"root": [0.04, 0.82, 0.26], "turn": -8, "lean": 17, "bend": [8, -6, 0], "head": [6, -25],
			"hand_l": {"to": "b.blade_r", "off": [0.0, -0.04, 0.02], "pole": [-1, -0.6, 0.2]},
			"hand_r": {"to": "b.shoulder_l", "off": [0.02, 0.0, -0.05], "pole": [1, -0.6, 0.2]},
			"foot_l": {"at": [-0.18, ANKLE, 0.36]},
			"foot_r": {"at": [0.24, ANKLE, 0.02]},
		},
		"b": {
			"root": [0.0, 0.8, -0.46], "turn": 180, "lean": 16, "bend": [8, 4, 0], "head": [8, 25],
			"hand_l": {"to": "a.blade_r", "off": [0.03, 0.02, 0.0], "pole": [-0.8, 0.2, 0.4]},
			"hand_r": {"to": "a.blade_l", "off": [-0.03, 0.02, 0.0], "pole": [0.8, 0.2, 0.4]},
			"foot_l": {"at": [0.34, ANKLE, -0.62]},
			"foot_r": {"at": [-0.24, ANKLE, -0.42]},
		},
	}


## The hip throw sat down on: blue has dropped his hips and leaned away, a hand on red's hip shoving it off him;
## red half turned out of the throw, his arm slipping off blue's waist.
static func sat_low() -> Dictionary:
	return {
		"a": {
			"root": [-0.14, 0.8, 0.12], "turn": 96, "lean": 12, "bend": [8, 0, 0], "head": [0, -40],
			"hand_l": {"to": "b.fore_r", "off": [0.0, 0.0, 0.0], "pole": [0.2, -0.9, -0.4]},
			"hand_r": {"to": "b.waist_l", "off": [0.0, 0.04, -0.02], "pole": [0.6, -0.8, 0.2]},
			"foot_l": {"at": [0.0, ANKLE, 0.3]},
			"foot_r": {"at": [-0.16, ANKLE, 0.0]},
		},
		"b": {
			"root": [0.02, 0.76, -0.38], "turn": 180, "lean": 17, "bend": [14, 0, 0], "head": [8, 0],
			"hand_l": {"to": "a.hip_r", "off": [0.03, 0.02, 0.0], "pole": [0.9, -0.5, 0.2]},
			"hand_r": {"to": "a.shoulder_l", "off": [0.0, 0.02, 0.0], "pole": [-0.9, -0.4, 0.2]},
			"foot_l": {"at": [0.3, ANKLE, -0.36]},
			"foot_r": {"at": [-0.28, ANKLE, -0.66]},
		},
	}


## The guard pull stood up out of: blue tall with his hips in, red hauled back up off the canvas by his own grips.
static func stood_up_out() -> Dictionary:
	return {
		"a": {
			"root": [0.1, 0.62, 0.32], "lean": -6, "bend": [14, 0, 0], "head": [10, 0],
			"hand_l": {"to": "b.neck", "off": [-0.04, -0.09, -0.08], "pole": [-1, -0.4, 0.2]},
			"hand_r": {"to": "b.fore_l", "off": [0.03, 0.0, 0.0], "pole": [1, -0.4, 0.2]},
			"foot_l": {"at": [-0.26, ANKLE, 0.16]},
			"foot_r": {"at": [0.24, ANKLE, 0.24]},
		},
		"b": {
			"root": [-0.02, 0.86, -0.35], "turn": 180, "lean": 15, "bend": [6, 0, 0], "head": [-4, 0],
			"hand_l": {"to": "a.shoulder_r", "off": [0.0, 0.0, -0.04], "pole": [0.8, -0.5, 0.4]},
			"hand_r": {"to": "a.shoulder_l", "off": [0.0, 0.0, -0.04], "pole": [-0.8, -0.5, 0.4]},
			"foot_l": {"at": [0.18, ANKLE, -0.3]},
			"foot_r": {"at": [-0.22, ANKLE, -0.7]},
		},
	}


# --- Strikes thrown from a paired pose ---------------------------------------------------------------

## `pair` with a strike of `man`'s laid over it (D601): his `letter` hand or knee taken from where the pose has it
## to the other man's head, as `blend` (ArenaView.strike_blend) says: cocked, thrown, then back.
static func with_strike(pair: Dictionary, man: String, action: String, letter: String, blend: Array) -> Dictionary:
	if blend.is_empty() or not (HANDS.has(action) or KNEES.has(action)):
		return pair
	var stage: int = int(blend[0])
	var t: float = float(blend[1])
	var other: String = "b" if man == "a" else "a"
	var out: Dictionary = pair.duplicate()
	var spec: Dictionary = (pair[man] as Dictionary).duplicate()
	out[man] = spec
	if KNEES.has(action):
		var foot: Dictionary = (spec.get("foot_" + letter, {}) as Dictionary).duplicate()
		foot.joint_to = other + ".head"
		foot.joint_off = [0, -0.04, -0.08]
		foot.joint_top = KNEE_TOP
		foot.joint_weight = KNEE_SHARE * (t if stage == 1 else (1.0 - t if stage == 2 else 0.0))
		spec["foot_" + letter] = foot
		return out
	var key: String = "hand_" + letter
	var side: float = -1.0 if letter == "l" else 1.0
	var grip: Dictionary = spec.get(key, {})
	var pole := [side, -0.6, 0.3]
	var cock := {"to": man + ".chest", "off": [side * 0.28, -0.1, -0.02], "pole": pole}
	var fist := {"to": other + (".belly" if action.contains("body") else ".head"), "off": [0, -0.02, -0.12], "pole": pole}
	var want: Dictionary = (grip if stage != 1 else cock).duplicate()
	want.mix = cock if stage == 0 else fist
	want.mix_weight = 1.0 - t if stage == 2 else t
	want.pole = pole
	spec[key] = want
	return out
