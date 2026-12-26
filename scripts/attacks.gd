class_name Attacks
extends RefCounted
## Scrapjaw's attacks. Each one only adds things to the game's `hazards` list.
## A hazard waits (delay), warns in amber (warn), then hits in red.

const COLS := 15
const ROWS := 8
## What the boss can do in each phase.
const MENU := [
	["crush", "cubes", "stripes", "cross", "clap"],
	["crush", "cubes", "checker", "wall", "cross", "clap", "swipe", "chase"],
	["crush", "cubes", "checker", "wall", "flood", "cross", "clap", "swipe", "chase", "shockwave"],
	["crush", "cubes", "checker", "stripes", "wall", "flood", "cross", "clap", "swipe", "chase", "shockwave"],
]
## An extra scrap block on top of these would be unfair.
const ALONE := ["wall", "flood", "clap", "swipe", "shockwave", "chase"]

var game
var phase := 0
var last := ""

func _init(owner_game) -> void:
	game = owner_game

## Starts one attack. The game waits until every hazard is gone before the next one.
func next(p: int) -> void:
	phase = p
	var choices: Array = MENU[p].filter(func(a: String) -> bool: return a != last)
	last = choices.pick_random()
	call(last)
	if p >= 2 and last not in ALONE:
		aimed_cube(0.35)
		if p == 3:
			aimed_cube(1.0)

func warn() -> float:
	return Tune.warn_time[phase]

## by = which part of Scrapjaw does it, so he can act it out: "pound", "mouth", "roar", "fist" or "ground".
func tiles(delay: float, warn_t: float, cells: Dictionary, by: String) -> void:
	game.hazards.append({kind = "tiles", delay = delay, warn = warn_t, t = 0.0, cells = cells, target = 0, by = by, center = Vector2i(7, 4), hand = 1})

## A blast that picks its tiles at the last moment, where the player is.
func aimed(delay: float, warn_t: float, radius: int, by: String, hand := 1) -> void:
	game.hazards.append({kind = "tiles", delay = delay, warn = warn_t, t = 0.0, cells = {}, target = radius, by = by, center = Vector2i(7, 4), hand = hand})

## A scrap block. side: 0 from left, 1 from right, 2 from top, 3 from bottom.
func cube(delay: float, warn_t: float, side: int, lane: int, by := "toss") -> void:
	game.hazards.append({kind = "cube", delay = delay, warn = warn_t, t = 0.0, side = side, lane = lane, by = by,
		speed = Tune.cube_speed[phase], pos = -1.0 if side % 2 == 0 else float(COLS if side < 2 else ROWS)})

func aimed_cube(delay: float) -> void:
	var side := randi() % 4
	cube(delay, warn(), side, game.cell.y if side < 2 else game.cell.x)

# --- the attacks ---

## He tries to crush you with one fist, then the other.
func crush() -> void:
	var count := 4 + phase
	var gap := warn() + 0.12 # one fist lands before the next one starts
	for i in count:
		aimed(i * gap, warn(), 1, "fist", -1 if i % 2 == 0 else 1)

## Scrap blocks from every side. Every third one is aimed at you.
func cubes() -> void:
	var count := 7 + phase * 3
	var gap := 0.30 - phase * 0.035
	for i in count:
		if i % 3 == 0:
			game.hazards.append({kind = "aim_cube", delay = i * gap, warn = 0.0, t = 0.0})
		else:
			var side := randi() % 4
			cube(i * gap, warn(), side, randi() % (ROWS if side < 2 else COLS))

## Every other row (or column), then the ones between.
func stripes() -> void:
	var rows := randf() < 0.5
	_flip(func(c: Vector2i) -> int: return (c.y if rows else c.x) % 2, 3 + phase)

## A chess board that flips.
func checker() -> void:
	_flip(func(c: Vector2i) -> int: return (c.x + c.y) % 2, 3 + phase)

func _flip(side_of: Callable, count: int) -> void:
	var start := randi() % 2
	var gap := warn() * 0.85
	for i in count:
		var cells := {}
		for x in COLS:
			for y in ROWS:
				if side_of.call(Vector2i(x, y)) == (start + i) % 2:
					cells[Vector2i(x, y)] = true
		tiles(i * gap, warn(), cells, "pound")
		game.hazards.back().hand = -1 if i % 2 == 0 else 1 # left fist, right fist

## A big plus sign, centred on you.
func cross() -> void:
	var count := 2 + phase
	var gap := warn() * 1.15
	for i in count:
		aimed(i * gap, warn(), -1, "mouth")

## A wall of scrap with small gaps. Get in line with a gap!
func wall() -> void:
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
				cube(w * gap, warn() + 0.35, side, lane, "push")

## Lasers cover the whole arena, except a few safe islands.
func flood() -> void:
	var count := 1 + int(phase >= 3)
	var gap := warn() + 0.75
	for i in count:
		var cells := {}
		for x in COLS:
			for y in ROWS:
				cells[Vector2i(x, y)] = true
		for third in 3: # one safe island in each third of the arena
			var corner := Vector2i(third * 5 + randi() % 4, randi() % (ROWS - 1))
			for off: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				cells.erase(corner + off)
		tiles(i * gap, warn() + 0.6, cells, "roar")

## Two giant hands rush in from the sides and clap together on you.
func clap() -> void:
	var count := 1 + int(phase >= 1) + int(phase >= 3)
	for i in count:
		var delay := i * (warn() + 0.75)
		for side in 2:
			game.hazards.append({kind = "palm", delay = delay, warn = warn() + 0.15, t = 0.0, side = side, top = 0, rows = 3,
				pos = -1.0 if side == 0 else float(COLS), stop = 0.0, speed = 0.0, by = "clap"})

## One huge arm sweeps across more than half of the arena.
func swipe() -> void:
	var count := 1 + int(phase >= 2) + int(phase >= 3)
	var side := randi() % 2
	for i in count:
		game.hazards.append({kind = "palm", delay = i * (warn() + 1.1), warn = warn() + 0.3, t = 0.0, side = (side + i) % 2, top = 0, rows = 5 + randi() % 2,
			pos = -1.0 if (side + i) % 2 == 0 else float(COLS), stop = 0.0, speed = 11.0 + phase * 1.5, by = "swipe"})

## Laser eyes that chase you. Keep moving!
func chase() -> void:
	game.hazards.append({kind = "chase", delay = 0.0, warn = warn() + 0.2, t = 0.0, pos = Vector2(7, 0), speed = 4.2 + phase * 0.7, last = 3.0 + phase * 0.5, by = "stare"})

## A fist hits the ground and the shock spreads out in rings. Jump back in behind it!
func shockwave() -> void:
	var count := 1 + int(phase >= 3)
	for i in count:
		var delay := i * (warn() + 1.9)
		aimed(delay, warn() + 0.15, 1, "fist", -1 if randf() < 0.5 else 1)
		game.hazards.back()["rings"] = true
