class_name RoundActivity
extends Control
## The round's activity (top left of the fight screen, docs/06 §6.21, D560, Kyle's ask; it replaced the momentum line,
## D552): everything that has landed in this round, left to right from the bell to the bell, your man's going up and the
## other man's going down, each in his corner's colour and as tall as it hurt. A knockdown runs the whole height; a
## takedown or a hold locking in is a hollow bar. It starts empty every round. Read-only: drawn from FightSim's events.

## What a bar is for.
const STRIKE := "strike"
const GRAPPLE := "grapple"
const KNOCKDOWN := "knockdown"
## The damage a full-height bar stands for (more is drawn no taller), and the least height of any bar, in pixels.
const FULL_DAMAGE: float = 14.0
const LEAST: float = 3.0
## A takedown's or a locked hold's hollow bar: this much of the way up, this wide.
const GRAPPLE_HEIGHT: float = 0.7
const GRAPPLE_WIDTH: float = 6.0
const BAR_WIDTH: float = 3.0
const KNOCKDOWN_WIDTH: float = 4.0

## Whose bars go up (your man's).
var player: int = 0
## The two corners' colours, red then blue.
var colours: Array[Color] = [DashboardLook.RED, DashboardLook.BLUE]
## The round shown, and how far through it is (0 to 1).
var round_number: int = 0
var gone: float = 0.0
## What's landed this round, oldest first: {at (0 to 1 through the round), who, kind, damage}.
var bars: Array[Dictionary] = []
## Strikes landed this round, red then blue.
var landed: Array[int] = [0, 0]
var _read: int = 0  # how many of the fight's events have been looked at


func clear() -> void:
	bars.clear()
	landed = [0, 0]
	round_number = 0
	gone = 0.0
	_read = 0
	queue_redraw()


## Takes in what's happened since the last call (call it every frame).
func update(sim: FightSim) -> void:
	var clock: FightClock = sim.clock
	if clock.current_round != round_number:
		round_number = clock.current_round
		bars.clear()
		landed = [0, 0]
	while _read < sim.events.size():
		_take(sim.events[_read], sim)
		_read += 1
	var now: float = float(clock.tick_in_round) / float(clock.ticks_per_round())
	if now != gone:
		gone = now
		queue_redraw()


func _take(event: FightEvent, sim: FightSim) -> void:
	if event.round_number != round_number:
		return
	var who: int = event.actor
	var kind: String = ""
	var damage: float = 0.0
	match event.type:
		FightEvent.STRIKE_LANDED:
			kind = STRIKE
			damage = float(event.data.get("damage", 0))
			landed[who] += 1
		FightEvent.KNOCKDOWN:  # The actor is the man who went down.
			kind = KNOCKDOWN
			who = 1 - event.actor
		FightEvent.GRAPPLE_WON:
			if event.data.result == PositionLibrary.SUCCESS and sim.actions.has(event.data.action_id) \
					and sim.actions.get_action(event.data.action_id).category == "takedown":
				kind = GRAPPLE
		FightEvent.SUBMISSION_LOCKED:
			kind = GRAPPLE
	if kind == "":
		return
	var into: int = event.tick - sim.clock.round_start_tick(round_number)
	bars.append({"at": clampf(float(into) / float(sim.clock.ticks_per_round()), 0.0, 1.0), "who": who, "kind": kind, "damage": damage})
	queue_redraw()


## How tall a strike's bar is, 0 to 1 of its half.
static func height_for(damage: float) -> float:
	return clampf(damage / FULL_DAMAGE, 0.0, 1.0)


func _draw() -> void:
	var mid: float = size.y / 2.0
	# The round so far is a shade lighter than what's to come, with the middle line right across.
	draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(1.0, 1.0, 1.0, 0.03))
	draw_rect(Rect2(0.0, 0.0, size.x * gone, size.y), Color(1.0, 1.0, 1.0, 0.06))
	draw_line(Vector2(0.0, mid), Vector2(size.x, mid), DashboardLook.TRACK, 1.0)
	for bar: Dictionary in bars:
		_draw_bar(bar, mid)
	draw_line(Vector2(size.x * gone, 0.0), Vector2(size.x * gone, size.y), DashboardLook.TEXT, 1.5)


func _draw_bar(bar: Dictionary, mid: float) -> void:
	var x: float = size.x * float(bar.at)
	var up: bool = int(bar.who) == player
	var colour: Color = colours[int(bar.who)]
	match String(bar.kind):
		KNOCKDOWN:
			draw_rect(Rect2(x - KNOCKDOWN_WIDTH / 2.0, 0.0, KNOCKDOWN_WIDTH, size.y), colour)
		GRAPPLE:
			var tall: float = mid * GRAPPLE_HEIGHT
			draw_rect(Rect2(x - GRAPPLE_WIDTH / 2.0, mid - tall if up else mid, GRAPPLE_WIDTH, tall), colour, false, 1.5)
		_:
			var tall: float = maxf(LEAST, mid * height_for(float(bar.damage)))
			draw_rect(Rect2(x - BAR_WIDTH / 2.0, mid - tall if up else mid, BAR_WIDTH, tall), colour)
