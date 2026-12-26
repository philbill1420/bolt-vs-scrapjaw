class_name Attacks
extends RefCounted
## Baron Boil's attacks. Each one only adds things to the game's `hazards` list.
## A hazard waits (delay), warns in amber (warn), then hits in red.

const COLS := 15
const ROWS := 8
## What the boss can do in each phase.
const MENU := [
	["pour", "cubes", "stripes", "cross"],
	["pour", "cubes", "stripes", "checker", "wall", "cross"],
	["pour", "cubes", "checker", "wall", "flood", "cross", "stripes"],
	["pour", "cubes", "checker", "wall", "flood", "cross", "stripes"],
]
## These fill the floor, so an extra cube on top would be unfair.
const ALONE := ["wall", "flood"]

var game
var phase := 0
var last := ""

func _init(owner_game) -> void:
	game = owner_game

## Starts one attack. Returns how many seconds it lasts.
func next(p: int) -> float:
	phase = p
	var choices: Array = MENU[p].filter(func(a: String) -> bool: return a != last)
	last = choices.pick_random()
	var time: float = call(last)
	if p >= 2 and last not in ALONE:
		aimed_cube(0.35)
		if p == 3:
			aimed_cube(1.0)
	return time

func warn() -> float:
	return Tune.warn_time[phase]

func tiles(delay: float, warn_t: float, cells: Dictionary) -> void:
	game.hazards.append({kind = "tiles", delay = delay, warn = warn_t, t = 0.0, cells = cells, target = 0})

## A splash that picks its tiles at the last moment, where the player is.
func aimed(delay: float, warn_t: float, radius: int) -> void:
	game.hazards.append({kind = "tiles", delay = delay, warn = warn_t, t = 0.0, cells = {}, target = radius})

## A sugar cube. side: 0 from left, 1 from right, 2 from top, 3 from bottom.
func cube(delay: float, warn_t: float, side: int, lane: int) -> void:
	game.hazards.append({kind = "cube", delay = delay, warn = warn_t, t = 0.0, side = side, lane = lane,
		speed = Tune.cube_speed[phase], pos = -1.0 if side % 2 == 0 else float(COLS if side < 2 else ROWS)})

func aimed_cube(delay: float) -> void:
	var side := randi() % 4
	cube(delay, warn(), side, game.cell.y if side < 2 else game.cell.x)

# --- the attacks ---

## Tea splashes that follow you.
func pour() -> float:
	var count := 4 + phase
	var gap := warn() * 0.72
	for i in count:
		aimed(i * gap, warn(), 1)
	return count * gap + warn() * 0.4

## Sugar cubes from every side. Every third one is aimed at you.
func cubes() -> float:
	var count := 7 + phase * 3
	var gap := 0.30 - phase * 0.035
	for i in count:
		if i % 3 == 0:
			game.hazards.append({kind = "aim_cube", delay = i * gap, warn = 0.0, t = 0.0})
		else:
			var side := randi() % 4
			cube(i * gap, warn(), side, randi() % (ROWS if side < 2 else COLS))
	return count * gap + warn() + 0.5

## Every other row (or column), then the ones between.
func stripes() -> float:
	var rows := randf() < 0.5
	return _flip(func(c: Vector2i) -> int: return (c.y if rows else c.x) % 2, 3 + phase)

## A chess board that flips.
func checker() -> float:
	return _flip(func(c: Vector2i) -> int: return (c.x + c.y) % 2, 3 + phase)

func _flip(side_of: Callable, count: int) -> float:
	var start := randi() % 2
	var gap := warn() * 0.85
	for i in count:
		var cells := {}
		for x in COLS:
			for y in ROWS:
				if side_of.call(Vector2i(x, y)) == (start + i) % 2:
					cells[Vector2i(x, y)] = true
		tiles(i * gap, warn(), cells)
	return count * gap + warn() * 0.4

## A big plus sign, centred on you.
func cross() -> float:
	var count := 2 + phase
	var gap := warn() * 1.15
	for i in count:
		aimed(i * gap, warn(), -1)
	return count * gap + 0.3

## A wall of sugar with small gaps. Get in line with a gap!
func wall() -> float:
	var count := 1 + int(phase >= 2) + int(phase >= 3)
	var gap := warn() + 1.0
	for w in count:
		var side := randi() % 4
		var lanes := ROWS if side < 2 else COLS
		var open := {}
		var first := randi() % (4 if side < 2 else 5)
		for start in range(first, lanes, 5):
			open[start] = true
			open[mini(start + 1, lanes - 1)] = true
		for lane in lanes:
			if not open.has(lane):
				cube(w * gap, warn() + 0.35, side, lane)
	return count * gap + 1.0

## Tea floods the whole table, except a few dry islands.
func flood() -> float:
	var count := 1 + int(phase >= 3)
	var gap := warn() + 0.75
	for i in count:
		var cells := {}
		for x in COLS:
			for y in ROWS:
				cells[Vector2i(x, y)] = true
		for third in 3: # one dry island in each third of the table
			var corner := Vector2i(third * 5 + randi() % 4, randi() % (ROWS - 1))
			for off: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				cells.erase(corner + off)
		tiles(i * gap, warn() + 0.6, cells)
	return count * gap + 0.8
