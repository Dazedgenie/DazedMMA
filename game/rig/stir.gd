class_name Stir
extends RefCounted
## Two men tied up are never dead still (D609): on the ground, in the clinch and in a hold they lean and shift against
## each other, and each one breathes, harder as he tires. The leaning moves both bodies as one, so they stay as close
## as the pose has them and never push into each other; feet and hands planted on the canvas stay planted and grips
## hold, because the limbs are solved after it (FighterRig.stir). Presentation only.

## How much of it shows in each spot: on the ground (less in half guard, where one man's planted leg runs between the
## other's), in the clinch, with one of them held flat on the fence.
const SHARES := {"ground": 1.0, "half_guard": 0.45, "clinch": 0.8, "fence": 0.3}
## Breathing, fresh to spent (BodyMarks.strain 0 to 1): breaths a second, and how far his chest lifts (deg).
const BREATHE_HZ := Vector2(0.4, 1.0)
const BREATHE_DEG := Vector2(1.0, 2.6)
## The two of them working against each other: how far they shift along the canvas (metres, across and along the pair's
## frame) and turn (deg).
const SHIFT := Vector2(0.055, 0.04)
const TURN: float = 6.0
## The movements' speeds (turns a second): each its own, so they never fall into a loop you can see.
const HZ: Array[float] = [0.43, 0.29, 0.61, 0.23]
## In a submission they fight it: this much more movement and faster at full danger, and a strain that shakes them (deg).
const FIGHT_MORE: float = 0.7
const FIGHT_FASTER: float = 1.3
const SHAKE_DEG: float = 0.6
const SHAKE_HZ: float = 7.0


## Where both bodies are shifted to now, in the pair's frame. `clock` turns (advance it by rate()), `share` how much of
## it shows (0 none), `effort` 0 to 1 how hard a hold is being fought.
static func together(clock: float, share: float, effort: float) -> Transform3D:
	var work: float = share * (1.0 + FIGHT_MORE * effort)
	var a: float = sin(TAU * clock * HZ[0])
	var b: float = sin(TAU * clock * HZ[1] + 1.3)
	var c: float = sin(TAU * clock * HZ[2] + 2.9)
	var d: float = sin(TAU * clock * HZ[3] + 4.1)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(TURN * (0.6 * b + 0.4 * c) * work)),
		Vector3(SHIFT.x * (0.6 * a + 0.4 * d) * work, 0.0, SHIFT.y * (0.6 * d + 0.4 * c) * work))


## How far his chest bends forward now (deg): breathing `breath` turns in, at this `strain`, shaking with `effort`.
static func chest(breath: float, strain: float, effort: float, share: float) -> float:
	return share * (SHAKE_DEG * effort * sin(TAU * breath * SHAKE_HZ) - lerpf(BREATHE_DEG.x, BREATHE_DEG.y, strain) * (0.5 + 0.5 * sin(TAU * breath)))


## How fast their working clock runs at this `effort`.
static func rate(effort: float) -> float:
	return 1.0 + FIGHT_FASTER * effort


## Breaths a second at this `strain`.
static func breathing(strain: float) -> float:
	return lerpf(BREATHE_HZ.x, BREATHE_HZ.y, strain)
