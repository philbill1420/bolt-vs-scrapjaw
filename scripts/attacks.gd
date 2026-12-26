class_name Attacks
extends RefCounted
## Scrapjaw's attacks. Each one only adds things to the game's `hazards` list.
## A hazard waits (delay), warns in amber (warn), then hits in red.

## The moves he starts with.
const START := ["crush", "gears", "stripes"]
## The new moves he gets at each checkpoint, never more than 2. New parts appear on his body with them.
const NEW := [[], ["missiles", "barrier"], ["saws", "crushers"], ["chase"], ["bombs"], ["swipe"], ["cracks"], ["halves"]]
## Harder versions of moves he already has: [move, harder version, from this stage on (0 = first)].
const HARDER := [["stripes", "checker", 2], ["gears", "wall", 3], ["crush", "shockwave", 4], ["chase", "cross", 5], ["swipe", "clap", 6], ["cracks", "flood", 7]]
## An extra gear on top of these would be unfair.
const ALONE := ["wall", "flood", "halves", "clap", "swipe", "shockwave", "chase", "saws", "bombs", "cracks", "missiles", "barrier", "crushers"]

var game
var phase := 0
var last := "" ## The attack that runs now.
var _move := ""
var _show_off: Array = []
var level: float: ## How hard it is now: 0 in the first stage, 3 in the last.
	get: return phase * 3.0 / (NEW.size() - 1)
var calm: float: ## The first stages are gentle: 1 in stage 1, 0.5 in stage 2, then 0.
	get: return maxf(0.0, 1.0 - phase * 0.5)
var floor_: Rect2i: ## The tiles of this stage.
	get: return game.arena

func _init(owner_game) -> void:
	game = owner_game

## Does he have this move already?
func has(move: String) -> bool:
	return move in moves(game.phase)

func moves(stage: int) -> Array:
	var all: Array = START.duplicate()
	for i in stage + 1:
		all.append_array(NEW[i])
	return all

## Starts one attack. The game waits until every hazard is gone before the next one.
func next(p: int) -> void:
	if p != phase or last == "":
		_show_off = NEW[p].duplicate()
	phase = p
	game.age_blocks()
	var choices := moves(p).filter(func(a: String) -> bool: return a != _move)
	_move = choices.pick_random()
	last = _move
	if not _show_off.is_empty(): # he shows off his new moves first
		_move = _show_off.pop_front()
		last = _move
	elif randf() < 0.15 and not NEW[p].is_empty() and NEW[p][0] in choices: # and uses them more often
		_move = NEW[p][0]
		last = _move
	else:
		for h: Array in HARDER:
			if h[0] == _move and p >= h[2] and randf() < 0.5:
				last = h[1]
	call(last)
	if p >= 4 and last not in ALONE:
		later(0.35, gear)
		if p == NEW.size() - 1:
			later(1.0, gear)

func warn() -> float:
	return Tune.warn_time[phase]

## by = what does it, so it can be acted out: "pound", "mouth", "roar", "fist", "ground", "crack", "missile" or "bomb".
func tiles(delay: float, warn_t: float, cells: Dictionary, by: String, center := Vector2i(7, 4), hand := 1) -> void:
	game.hazards.append({kind = "tiles", delay = delay, warn = warn_t, t = 0.0, cells = cells, target = 0, by = by, center = center, hand = hand})

## A blast that picks its tiles at the last moment, where the player is.
func aimed(delay: float, warn_t: float, radius: int, by: String, hand := 1) -> void:
	tiles(delay, warn_t, {}, by, Vector2i(7, 4), hand)
	game.hazards.back().target = radius

## Something that crosses the arena. side: 0 from left, 1 from right, 2 from top, 3 from bottom.
func cube(delay: float, warn_t: float, side: int, lane: int, by: String) -> void:
	var low := floor_.position.x if side < 2 else floor_.position.y
	var high := floor_.end.x if side < 2 else floor_.end.y
	game.hazards.append({kind = "cube", delay = delay, warn = warn_t, t = 0.0, side = side, lane = lane, by = by, back = 0,
		speed = Tune.cube_speed[phase], pos = float(low - 1 if side % 2 == 0 else high)})

## Runs a move a bit later, so it aims at where you are then.
func later(delay: float, make: Callable) -> void:
	game.hazards.append({kind = "later", by = "later", delay = delay, warn = 1.0, t = 0.0, make = make})

func any_lane(side: int) -> int:
	return floor_.position.y + randi() % floor_.size.y if side < 2 else floor_.position.x + randi() % floor_.size.x

func any_cell() -> Vector2i:
	return floor_.position + Vector2i(randi() % floor_.size.x, randi() % floor_.size.y)

## All tiles for which the rule says yes.
func pick(rule: Callable) -> Dictionary:
	var cells := {}
	for x in range(floor_.position.x, floor_.end.x):
		for y in range(floor_.position.y, floor_.end.y):
			if rule.call(Vector2i(x, y)):
				cells[Vector2i(x, y)] = true
	return cells

# --- the attacks ---

## He tries to crush you with one fist, then the other. Far away, the fist flies there!
func crush() -> void:
	var count := 4 + int(level) - roundi(calm * 2.0)
	var gap := warn() + 0.12 # one fist lands before the next one starts
	for i in count:
		aimed(i * gap, warn(), 1, "fist", -1 if i % 2 == 0 else 1)

## Giant gears bounce through the arena like coins. They only hurt where they land!
func gears() -> void:
	var count := 4 + int(level * 1.4) - roundi(calm * 2.0)
	for i in count:
		later(0.001 + i * (warn() * 0.75 + calm * 0.3), gear.bind(i % 3 != 2))

## One gear. It lands on 3x3 tiles, jumps over a gap, and lands again.
func gear(on_you := true) -> void:
	var side := randi() % 4
	var across := side < 2
	var low := floor_.position.x if across else floor_.position.y
	var high := floor_.end.x if across else floor_.end.y
	var lane: int = (game.cell.y if across else game.cell.x) if on_you else any_lane(side)
	lane = clampi(lane, (floor_.position.y if across else floor_.position.x) + 1, (floor_.end.y if across else floor_.end.x) - 2)
	var hop := Tune.gear_time / lerpf(1.0, Tune.gear_speed_up, level / 3.0)
	var way := 1 if side % 2 == 0 else -1
	var pos := (low + randi() % 3) if way > 0 else (high - 1 - randi() % 3)
	var from := pos - 4 * way
	var i := 0
	var first := maxf(warn() + 0.1, hop) # the first flip gets its full time too
	while pos >= low - 1 and pos <= high:
		var at := Vector2i(pos, lane) if across else Vector2i(lane, pos)
		var warn_t := first if i == 0 else warn() + 0.1
		tiles(first + i * hop - warn_t, warn_t, pick(func(c: Vector2i) -> bool: return maxi(absi(c.x - at.x), absi(c.y - at.y)) <= 1), "gear", at, -1 if at.x < 7 else 1)
		game.hazards.back().from = Vector2i(from, lane) if across else Vector2i(lane, from)
		game.hazards.back().hop = hop
		from = pos
		pos += 4 * way
		i += 1
	game.hazards.back().out = Vector2i(pos, lane) if across else Vector2i(lane, pos) # it flips away over the edge

## Every other row (or column), then the ones between.
func stripes() -> void:
	var rows := randf() < 0.5
	_flip(func(c: Vector2i) -> int: return (c.y if rows else c.x) % 2, 3 + int(level) - roundi(calm))

## A chess board that flips.
func checker() -> void:
	_flip(func(c: Vector2i) -> int: return (c.x + c.y) % 2, 3 + int(level) - roundi(calm))

func _flip(side_of: Callable, count: int) -> void:
	var start := randi() % 2
	var gap := warn() * 0.85
	for i in count:
		var cells := pick(func(c: Vector2i) -> bool: return side_of.call(c) == (start + i) % 2)
		tiles(i * gap, warn(), cells, "pound", Vector2i(7, 4), -1 if i % 2 == 0 else 1) # left fist, right fist

## A big plus sign, centred on you.
func cross() -> void:
	var count := 2 + int(level)
	var gap := warn() * 1.15
	for i in count:
		aimed(i * gap, warn(), -1, "mouth")

## A wave of fire with only one gap, 2 lanes wide. Get in line with it!
func wall() -> void:
	var count := 1 + int(level >= 1.5) + int(level >= 2.5)
	for w in count:
		later(0.001 + w * (warn() + 1.5), fire_wave)

func fire_wave() -> void:
	var side := randi() % 4
	var low := floor_.position.y if side < 2 else floor_.position.x
	var lanes := floor_.size.y if side < 2 else floor_.size.x
	var you: int = (game.cell.y if side < 2 else game.cell.x) - low
	# never the gap you already stand in, but always close enough to reach
	var choices := range(lanes - Tune.wave_gap + 1).filter(func(start: int) -> bool:
		var away := maxi(start - you, you - (start + Tune.wave_gap - 1))
		return away >= 1 and away <= Tune.wave_reach)
	var open: int = choices.pick_random()
	for lane in lanes:
		if lane < open or lane >= open + Tune.wave_gap:
			cube(0.0, warn() + Tune.wave_time, side, low + lane, "push")

## A blast over the whole arena, except a few safe islands.
func flood() -> void:
	var count := 1 + int(level >= 2.5)
	var gap := warn() + 0.85
	# one safe island in every part of the arena, so one is always close enough
	var parts := Vector2i(maxi(2, roundi(floor_.size.x / 4.5)), maxi(1, roundi(floor_.size.y / 4.5)))
	for i in count:
		var cells := pick(func(_c: Vector2i) -> bool: return true)
		for px in parts.x:
			for py in parts.y:
				var from := Vector2i(floor_.size.x * px / parts.x, floor_.size.y * py / parts.y)
				var to := Vector2i(floor_.size.x * (px + 1) / parts.x, floor_.size.y * (py + 1) / parts.y)
				var corner := floor_.position + from + Vector2i(randi() % maxi(1, to.x - from.x - 1), randi() % maxi(1, to.y - from.y - 1))
				for off: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					cells.erase(corner + off)
		tiles(i * gap, warn() + 0.65, cells, "roar")

## Last stage: one half of the arena is wiped, then another half, and again.
func halves() -> void:
	var gap := warn() + 0.75 + 0.2
	var middle := Vector2(floor_.position) + Vector2(floor_.size) / 2.0
	var before := -1
	for i in Tune.half_wipes:
		var way := randi() % 6
		while way == before:
			way = randi() % 6
		before = way
		tiles(i * gap, warn() + 0.75, pick(func(c: Vector2i) -> bool:
			var right := c.x + 0.5 > middle.x
			var front := c.y + 0.5 > middle.y
			return [right, not right, front, not front, right == front, right != front][way]), "roar")

## Two giant hands rush in from the sides and clap together on you.
func clap() -> void:
	var count := 1 + int(level >= 1.0) + int(level >= 2.5)
	for i in count:
		var delay := i * (warn() + 0.75)
		for side in 2:
			game.hazards.append({kind = "palm", delay = delay, warn = warn() + 0.15, t = 0.0, side = side, top = 0, rows = 3,
				pos = float(floor_.position.x - 1 if side == 0 else floor_.end.x), stop = 0.0, speed = 0.0, by = "clap"})

## One huge arm sweeps across more than half of the arena. Only one swing, but a fast one.
func swipe() -> void:
	var from := randi() % 2
	var rows := clampi(floor_.size.y - 2 - randi() % 2, 3, 8)
	# enough time to run to the front rows, also in a big arena
	game.hazards.append({kind = "palm", delay = 0.0, warn = warn() + 0.1 + rows * 0.09, t = 0.0, side = from, top = 0, rows = rows,
		pos = float(floor_.position.x - 1 if from == 0 else floor_.end.x), stop = 0.0, speed = Tune.sweep_speed + level * 2.25, by = "swipe"})

## Laser eyes that chase you. Keep moving!
func chase() -> void:
	game.hazards.append({kind = "chase", delay = 0.0, warn = warn() + 0.2, t = 0.0, pos = Vector2(7, 0),
		speed = (4.2 + level * 0.7) * Tune.laser_speed, last = 3.0 + level * 0.5, by = "stare"})

## A fist hits the ground and the shock spreads out in rings. Jump back in behind it!
func shockwave() -> void:
	var count := 1 + int(level >= 2.5)
	for i in count:
		var delay := i * (warn() * Tune.ring_time + 3.2)
		aimed(delay, warn() + 0.15, 1, "fist", -1 if randf() < 0.5 else 1)
		game.hazards.back()["rings"] = true

## Missiles fly up from his shoulders and rain down. Every other one is aimed at you.
func missiles() -> void:
	var count := 6 + int(level * 3.0) - roundi(calm * 5.0)
	var gap := 0.32 - level * 0.04 + calm * 0.3
	for i in count:
		var hand := -1 if i % 2 == 0 else 1
		if i % 2 == 0:
			aimed(i * gap, warn() + 0.15, -2, "missile", hand)
		else:
			var at := any_cell()
			tiles(i * gap, warn() + 0.15, pick(func(c: Vector2i) -> bool: return absi(c.x - at.x) + absi(c.y - at.y) <= 1), "missile", at, hand)

## Bombs drop on the floor, tick, and blow up in a plus shape.
func bombs() -> void:
	var waves := 1 + int(level >= 2.0)
	var count := 4 + int(floor_.get_area() / 30.0)
	for w in waves:
		var used := {}
		for i in count:
			var at := any_cell()
			while used.has(at):
				at = any_cell()
			used[at] = true
			var cells := pick(func(c: Vector2i) -> bool:
				var away := (c - at).abs()
				return (away.x == 0 or away.y == 0) and away.x + away.y <= 2 + int(level >= 2.0))
			tiles(w * (warn() + 0.9) + i * 0.05, warn() + 0.65, cells, "bomb", at, -1 if i % 2 == 0 else 1)

## Pairs of buzz saws that hunt you. A pair starts in your lane and the one next to it.
## Every time it turns around, it jumps two lanes towards you.
func saws() -> void:
	var pairs := 3 + int(phase == NEW.size() - 1)
	# they only get a little harder after the stage where he gets them (stage 3)
	var later_on := clampf((phase - 2) / float(NEW.size() - 3), 0.0, 1.0)
	var speed := Tune.cube_speed[2] * Tune.saw_speed * lerpf(1.0, Tune.saw_speed_up, later_on)
	var warn_t := lerpf(Tune.warn_time[2], Tune.saw_last_warn, later_on) + 0.15
	var first := randi() % 4
	for i in pairs:
		var side := (first + i * 2 + i / 2) % 4 # opposite sides, then the other two
		var beside := 1 if randf() < 0.5 else -1
		for two in 2:
			cube(i * Tune.saw_gap, warn_t, side, 0, "saw")
			var h: Dictionary = game.hazards.back()
			h.back = Tune.saw_turns
			h.speed = speed
			h.beside = beside * two
			h.step = 2 * beside

## He hits the edge with both fists and cracks run through the floor to the front.
func cracks() -> void:
	var waves := 2 + int(level)
	var count := floor_.size.x / 4
	var gap := warn() + 0.35
	for w in waves:
		for i in count:
			var part := float(floor_.size.x) / count
			var x := floor_.position.x + int(part * i) + randi() % maxi(1, int(part) - 1)
			if w == 0 and i == 0:
				x = game.cell.x
			var piece := {}
			for y in range(floor_.position.y, floor_.end.y):
				for wide in 2:
					var c := Vector2i(x + wide, y)
					if floor_.has_point(c):
						piece[c] = true
				x = clampi(x + randi() % 3 - 1, floor_.position.x, floor_.end.x - 2)
				if y % 3 == 2 or y == floor_.end.y - 1:
					tiles(w * gap + y * 0.03, warn() + 0.1, piece, "crack")
					piece = {}

## A giant gear drops down and stays there as a barrier. Ram it 3 times to break it!
func barrier() -> void:
	var count := mini(1 + int(level * 0.9), 4 - game.blocks.size())
	for i in maxi(count, 0):
		var row := randf() < 0.5
		var at := any_cell()
		if i == 0: # the first one lands close to you
			at = game.cell + Vector2i(randi() % 5 - 2, randi() % 5 - 2)
		var side := Vector2i(1, 0) if row else Vector2i(0, 1)
		at = at.clamp(floor_.position + side, floor_.end - Vector2i.ONE - side)
		var cells := {at - side: true, at: true, at + side: true}
		if cells.keys().any(func(c: Vector2i) -> bool: return c == game.spark or game.block_at(c) != null):
			continue
		tiles(i * 0.35, warn() + 0.35, cells, "drop", at)
		game.hazards.back().row = row

## A few giant gears drop right on you, one after the other, and stay stuck for a moment.
func crushers() -> void:
	for i in 3 + int(level >= 2.0):
		later(0.001 + i * (warn() + 0.3), crusher.bind(i % 2 == 0))

func crusher(row: bool) -> void:
	var side := Vector2i(1, 0) if row else Vector2i(0, 1)
	var at: Vector2i = game.cell.clamp(floor_.position + side, floor_.end - Vector2i.ONE - side)
	# the crash hits 3x3 tiles, the gear itself stays on 3 of them
	var solid := {}
	for c: Vector2i in [at - side, at, at + side]:
		if c != game.spark and game.block_at(c) == null:
			solid[c] = true
	tiles(0.0, warn() + 0.25, pick(func(c: Vector2i) -> bool: return maxi(absi(c.x - at.x), absi(c.y - at.y)) <= 1), "drop", at)
	var h: Dictionary = game.hazards.back()
	h.row = row
	h.solid = solid
	h.stay = Tune.crusher_time

# --- hazards that build up during the fight, next to his attacks ---

var _wait := 3.0

## Called all the time. Later stages get more of these, and new kinds.
func over_time(delta: float) -> void:
	phase = game.phase
	if phase < Tune.fire_stage:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = lerpf(Tune.fire_every.x, Tune.fire_every.y, level / 3.0)
	var kinds := [summon_fire]
	if phase >= Tune.fire_stage + 2:
		kinds.append(summon_wisp)
	if phase >= Tune.fire_stage + 4:
		kinds.append(summon_volts)
	kinds.pick_random().call()

## He breathes fire onto the arena. It keeps burning there for a while.
func summon_fire() -> void:
	var used := [game.spark]
	for i in 1 + int(level):
		var at: Vector2i = game.cell if i == 0 else any_cell()
		if at in used or game.block_at(at) != null:
			continue
		used.append(at)
		game.hazards.append({kind = "fire", by = "fire", extra = true, delay = i * 0.15, warn = 1.2, t = 0.0, cell = at, last = Tune.fire_time})

## A living flame that hops after you, one tile at a time. The floor shows its next tile.
func summon_wisp() -> void:
	var at := any_cell()
	while (at - game.cell).length() < 3.5:
		at = any_cell()
	game.hazards.append({kind = "wisp", by = "fire", extra = true, delay = 0.0, warn = 1.2, t = 0.0, cell = at, was = at, next = at, step = 0.0, last = Tune.fire_time * 1.4})

## Lightning between two posts, over one whole row or column.
func summon_volts() -> void:
	for i in 1 + int(level >= 2.5):
		var row := (i == 0) == (randf() < 0.5)
		var at: Vector2i = game.cell if i == 0 else any_cell()
		tiles(i * 0.5, 1.2, pick(func(c: Vector2i) -> bool: return c.y == at.y if row else c.x == at.x), "volt", at)
		game.hazards.back().extra = true
		game.hazards.back().row = row
