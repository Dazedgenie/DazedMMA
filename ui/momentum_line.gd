class_name MomentumLine
extends Control
## The momentum line (top left of the fight screen, docs/06 §6.20, D552, Kyle's ask): who's been winning the exchanges
## over the last WINDOW_SECONDS of fight time, from your man's side, up when he is. Each point of the line is the
## judges' points (Judging: damage landed, rocks, knockdowns, takedowns, control) each man scored over the SWING_SECONDS
## before it, his minus the other man's, reaching the top or bottom at SCALE. Read-only: drawn from FightSim's scores.

const WINDOW_SECONDS: int = 90
const SWING_SECONDS: int = 20
const SCALE: float = 30.0
## A sample of the scores once a second of fight time.
const SAMPLE_TICKS: int = FightClock.TICKS_PER_SECOND
## Under this much of the way up or down nobody has it.
const EVEN_WITHIN: float = 0.1

## Whose side the line is drawn from (up = him).
var player: int = 0
var line_colour: Color = DashboardLook.TEAL
var _samples: Array = []  # [tick, points of fighter 0, points of fighter 1], oldest first


func clear() -> void:
	_samples.clear()
	queue_redraw()


## Takes a sample once a second of fight time (call it every frame).
func sample(sim: FightSim) -> void:
	if not _samples.is_empty() and sim.now - int(_samples.back()[0]) < SAMPLE_TICKS:
		return
	var points: Array[float] = points_so_far(sim)
	_samples.append([sim.now, points[0], points[1]])
	var oldest: int = sim.now - (WINDOW_SECONDS + SWING_SECONDS) * FightClock.TICKS_PER_SECOND
	while _samples.size() > 2 and int(_samples[1][0]) <= oldest:
		_samples.pop_front()
	queue_redraw()


## Each fighter's judges' points over the whole fight so far: what lands and hurts, and the grappling and control.
static func points_so_far(sim: FightSim) -> Array[float]:
	var scores: Dictionary = sim.fight_scores()
	var out: Array[float] = [0.0, 0.0]
	for i in 2:
		out[i] = float(scores[Judging.FINISH][i]) + float(scores[Judging.CONTROL][i])
	return out


## The line's points over the window: [[seconds before now (WINDOW_SECONDS to 0), -1 to 1], …], oldest first.
func values() -> Array:
	var out: Array = []
	if _samples.is_empty():
		return out
	var now: int = int(_samples.back()[0])
	var swing: int = SWING_SECONDS * FightClock.TICKS_PER_SECOND
	var start: int = 0
	for s: Array in _samples:
		var t: int = int(s[0])
		var ago: float = float(now - t) / FightClock.TICKS_PER_SECOND
		if ago > WINDOW_SECONDS:
			continue
		while start < _samples.size() - 1 and int(_samples[start + 1][0]) <= t - swing:
			start += 1
		var then: Array = _samples[start]
		var mine: float = float(s[1 + player]) - float(then[1 + player])
		var his: float = float(s[2 - player]) - float(then[2 - player])
		out.append([ago, clampf((mine - his) / SCALE, -1.0, 1.0)])
	return out


## Who has the momentum now: `player`, the other man, or -1 when it's even.
func leader() -> int:
	var v: Array = values()
	if v.is_empty():
		return -1
	var now: float = float(v.back()[1])
	if absf(now) < EVEN_WITHIN:
		return -1
	return player if now > 0.0 else 1 - player


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var mid: float = h / 2.0
	var x: float = 0.0
	while x < w:
		draw_line(Vector2(x, mid), Vector2(minf(x + 4.0, w), mid), Color("#3a4a60"), 1.0)
		x += 8.0
	var points := PackedVector2Array()
	for v: Array in values():
		points.append(Vector2(w * (1.0 - float(v[0]) / WINDOW_SECONDS), mid - float(v[1]) * (mid - 2.0)))
	if points.size() >= 2:
		draw_polyline(points, line_colour, 2.5, true)
	elif points.size() == 1:
		draw_circle(points[0], 2.0, line_colour)
