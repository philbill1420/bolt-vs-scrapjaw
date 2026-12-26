extends Node2D
## The rules: hopping, sparks, hits, phases, winning and losing.

enum State { TITLE, FIGHT, LOSE, WIN }
const COLS := 15 ## The most tiles the floor can ever have.
const ROWS := 12
const SCREEN := Vector2(1152, 648)
const START_OVER := Rect2(436, 508, 280, 46) ## The "start over" button on the lose screen.
const DIRS := {&"hop_left": Vector2i.LEFT, &"hop_right": Vector2i.RIGHT, &"hop_up": Vector2i.UP, &"hop_down": Vector2i.DOWN}

var state := State.TITLE
var arena := Rect2i(4, 0, 8, 5) ## The tiles you can stand on. Grows every stage.
var cell := Vector2i(8, 2) ## The tile you are on. Only this tile can be hit.
var from_cell := cell
var hop_t := 1.0 ## 0 = hop starts, 1 = landed.
var facing := 1
var hearts := 3
var safe := 0.0
var hazards: Array[Dictionary] = []
var attacks: Attacks
var blocks: Array[Dictionary] = [] ## Gear barriers you cannot walk through.
var bump := Vector2i.ZERO ## The way you rammed a barrier.
var bump_t := 1.0
var phase := 0 ## The stage you are in (0 to 7). Also your checkpoint when you lose.
var zaps := 0 ## Zaps in this phase.
var total_zaps := 0
var spark := Vector2i(-1, -1)
var spark_wait := 0.0
var rest := 0.0
var healed := 0.0 ## Time left to show the heart you got back.
var anger := 0.0 ## Time left in the tantrum between phases.
var time := 0.0
var clock := 0.0
var end_time := 0.0
var boss_hurt := 0.0
var flash := 0.0
var shake_power := 0.0
var hurt_by := ""
var comebacks := 0 ## How many times you used a checkpoint in this run.
var used_touch := false
var stats := {best_time = 0.0, wins = 0, tries = 0, best_zaps = 0}

var _held: Array[StringName] = []
var _queued := Vector2i.ZERO
var _touch_from := Vector2.ZERO
var _touch_done := true ## One slide of the finger = one hop.
@onready var fx = $World/Fx

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	attacks = Attacks.new(self)
	arena = arena_for(0)
	_make_controls()
	_load_stats()

func _make_controls() -> void:
	_control(&"hop_left", [KEY_LEFT, KEY_A], JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0)
	_control(&"hop_right", [KEY_RIGHT, KEY_D], JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0)
	_control(&"hop_up", [KEY_UP, KEY_W], JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0)
	_control(&"hop_down", [KEY_DOWN, KEY_S], JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0)
	_control(&"start", [KEY_SPACE, KEY_ENTER], JOY_BUTTON_A)
	_control(&"restart", [KEY_R], JOY_BUTTON_Y)
	_control(&"pause", [KEY_ESCAPE, KEY_P], JOY_BUTTON_START)
	_control(&"fullscreen", [KEY_F11, KEY_F], JOY_BUTTON_BACK)

func _control(action: StringName, keys: Array, button: JoyButton, axis := JOY_AXIS_INVALID, way := 0.0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.5)
	for k: Key in keys:
		var key := InputEventKey.new()
		key.physical_keycode = k
		InputMap.action_add_event(action, key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = button
	InputMap.action_add_event(action, pad)
	if way != 0.0:
		var stick := InputEventJoypadMotion.new()
		stick.axis = axis
		stick.axis_value = way
		InputMap.action_add_event(action, stick)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fullscreen") and not event.is_echo():
		var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if event is InputEventScreenTouch:
		used_touch = true
		_touch_from = event.position
		_touch_done = not event.pressed
	if event is InputEventScreenDrag and not _touch_done:
		var move: Vector2 = event.position - _touch_from
		if move.length() > 26.0:
			_queued = Vector2i(signi(int(move.x)), 0) if absf(move.x) > absf(move.y) else Vector2i(0, signi(int(move.y)))
			_touch_done = true
	var click: bool = (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed
	if state != State.FIGHT and end_time > 0.7 and (click or event.is_action_pressed(&"start") or event.is_action_pressed(&"restart")):
		var over: bool = event.is_action_pressed(&"restart") or (click and START_OVER.has_point(event.position - position))
		if state == State.LOSE and phase > 0 and not over:
			start_fight(phase) # back to the checkpoint
		else:
			start_fight()
	elif state == State.FIGHT and event.is_action_pressed(&"pause"):
		get_tree().paused = not get_tree().paused
	elif get_tree().paused and click:
		get_tree().paused = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.FIGHT and DisplayServer.get_name() != "headless" and not has_meta("robot"):
		get_tree().paused = true

func last_stage() -> int:
	return Tune.zaps_needed.size() - 1

## One tile wider and one tile deeper every stage. The back row never moves, because Scrapjaw is there.
func arena_for(stage: int) -> Rect2i:
	var size := (Tune.start_size + Vector2i(stage, stage)).min(Vector2i(COLS, ROWS))
	return Rect2i(Vector2i((COLS + 1 - size.x) / 2, 0), size)

## Where one of his hands rests on the edge, as a place in the 3D world.
func grip_x(hand: int) -> float:
	return arena.position.x + arena.size.x / 2.0 - 7.5 + hand * minf(5.7, arena.size.x / 2.0 - 1.0)

## Starts at a stage. 0 = a new run from the beginning.
func start_fight(stage := 0) -> void:
	state = State.FIGHT
	arena = arena_for(stage)
	cell = arena.position + arena.size / 2
	from_cell = cell
	hop_t = 1.0
	hearts = Tune.hearts
	safe = 0.0
	hazards.clear()
	blocks.clear()
	phase = stage
	zaps = 0
	total_zaps = 0
	for i in stage:
		total_zaps += Tune.zaps_needed[i]
	if stage == 0:
		time = 0.0
		comebacks = 0
	else:
		comebacks += 1
	end_time = 0.0
	anger = 0.0
	attacks.last = ""
	attacks._wait = 3.0
	healed = 0.0
	rest = 1.6
	spark = Vector2i(-1, -1)
	spark_wait = 0.3
	_queued = Vector2i.ZERO
	_touch_done = true
	stats.tries += 1
	Sfx.play("phase")
	Sfx.music(true, 1.0 + phase * 0.03)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	clock += delta
	end_time += delta
	boss_hurt = maxf(0.0, boss_hurt - delta * 3.0)
	flash = maxf(0.0, flash - delta * 3.0)
	shake_power = maxf(0.0, shake_power - delta * 40.0)
	var view := get_viewport_rect().size
	position = (view - SCREEN) / 2.0
	if state != State.FIGHT:
		return
	time += delta
	safe = maxf(0.0, safe - delta)
	healed = maxf(0.0, healed - delta)
	_hop(delta)
	_sparks(delta)
	if state == State.FIGHT:
		_boss(delta)
		_run_hazards(delta)

## One press = one hop. Holding a key does nothing, so you have to mash!
func _hop(delta: float) -> void:
	for action: StringName in DIRS:
		if Input.is_action_pressed(action):
			if action not in _held:
				_held.append(action)
				_queued = DIRS[action]
		else:
			_held.erase(action)
	hop_t = minf(1.0, hop_t + delta / Tune.hop_time)
	bump_t = minf(1.0, bump_t + delta / 0.16)
	for b in blocks.duplicate():
		b.stay -= delta
		if b.stay <= 0.0:
			_break(b)
	if hop_t < 1.0:
		return
	var dir := _queued
	_queued = Vector2i.ZERO
	if dir == Vector2i.ZERO:
		return
	if dir.x != 0:
		facing = dir.x
	var to := cell + dir
	if not arena.has_point(to):
		return
	var block = block_at(to)
	if block != null:
		_ram(block, dir)
		return
	from_cell = cell
	cell = to
	hop_t = 0.0
	Sfx.play("hop", randf_range(0.92, 1.1))

## The barrier that stands on this tile, or null.
func block_at(c: Vector2i) -> Variant:
	for b in blocks:
		if b.cells.has(c):
			return b
	return null

func _ram(block: Dictionary, dir: Vector2i) -> void:
	hop_t = 0.0
	bump = dir
	bump_t = 0.0
	block.hits += 1
	block.shake = 1.0
	shake_power = maxf(shake_power, 5.0)
	fx.burst(Kit.at(Vector2(cell) + Vector2(dir) * 0.6, 0.8), Color(1.0, 0.8, 0.4), 16, 0.9)
	Sfx.play("slam", 1.3 + block.hits * 0.15)
	if block.hits >= Tune.block_hits:
		_break(block)

func _break(block: Dictionary) -> void:
	blocks.erase(block)
	Sfx.play("boom", 1.15)
	for c: Vector2i in block.cells:
		fx.burst(Kit.at(c, 0.7), Color(1.0, 0.7, 0.25), 16, 1.0)
	fx.dust(Kit.at(block.center), 0.9)

## Called before every attack. Old barriers fall apart.
func age_blocks() -> void:
	for b in blocks.duplicate():
		if b.stay < INF:
			continue # this one counts seconds, not attacks
		b.left -= 1
		if b.left < 0:
			_break(b)

## A gear that dropped becomes a barrier. If you are under it, it shoves you aside.
func _place_block(h: Dictionary) -> void:
	var cells: Dictionary = h.get("solid", h.cells)
	if cells.is_empty():
		return
	blocks.append({cells = cells, center = h.center, row = h.row, hits = 0, shake = 0.0, left = Tune.block_life, stay = h.get("stay", INF)})
	if not cells.has(cell):
		return
	var free := attacks.pick(func(c: Vector2i) -> bool: return block_at(c) == null).keys()
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - cell).length_squared() < (b - cell).length_squared())
	from_cell = cell
	cell = free[0]
	hop_t = 0.0

func _sparks(delta: float) -> void:
	if spark.x < 0:
		if anger > 0.0:
			return
		spark_wait -= delta
		if spark_wait <= 0.0:
			while true:
				spark = attacks.any_cell()
				var far := absi(spark.x - cell.x) + absi(spark.y - cell.y)
				if far >= Tune.spark_distance and not hazards.any(func(h: Dictionary) -> bool: return h.get("cell") == spark or (h.by == "drop" and h.cells.has(spark))) and block_at(spark) == null:
					break
		return
	if spark != cell:
		return
	fx.zap(Kit.at(spark, 1.2), $World/Boss.core.global_position + Vector3(0, 0, 0.5))
	fx.burst(Kit.at(spark, 0.8), Color(0.2, 1.0, 0.9), 26)
	spark = Vector2i(-1, -1)
	spark_wait = Tune.spark_delay
	zaps += 1
	total_zaps += 1
	boss_hurt = 1.0
	shake_power = maxf(shake_power, 5.0)
	Sfx.play("spark", 1.0 + zaps * 0.05)
	if zaps < Tune.zaps_needed[phase]:
		return
	hazards.clear()
	blocks.clear()
	if phase == last_stage():
		_finish(true)
		return
	phase += 1
	arena = arena_for(phase)
	if hearts < Tune.max_hearts:
		hearts = mini(hearts + Tune.heal, Tune.max_hearts)
		healed = 1.7
		fx.burst(Kit.at(cell, 1.0), Color(1.0, 0.35, 0.3), 30, 0.8)
	zaps = 0
	anger = 2.2 # time to see his new part
	rest = 1.9
	shake_power = 16.0
	Sfx.play("phase", 1.0 + phase * 0.08)
	Sfx.music(true, 1.0 + phase * 0.03)

func _boss(delta: float) -> void:
	anger = maxf(0.0, anger - delta)
	if anger <= 0.0:
		attacks.over_time(delta)
	if hazards.any(func(h: Dictionary) -> bool: return not h.has("extra")):
		return # the last attack is still going
	rest -= delta
	if rest <= 0.0:
		attacks.next(phase)
		rest = Tune.rest_time[phase]

func _run_hazards(delta: float) -> void:
	var born: Array[StringName] = []
	for h: Dictionary in hazards.duplicate():
		if h.delay >= 0.0:
			h.delay -= delta
			if h.delay > 0.0:
				continue
			if h.kind == "later":
				hazards.erase(h)
				h.make.call()
				continue
			if h.kind == "tiles" and h.cells.is_empty():
				h.cells = _aim(h.target)
				h.center = cell
				if h.by == "fist": # he uses the arm that is closest
					if cell.x > arena.position.x + arena.size.x * 0.62:
						h.hand = 1
					elif cell.x < arena.position.x + arena.size.x * 0.38:
						h.hand = -1
				if h.has("rings"):
					_add_rings(h)
			if h.kind == "palm":
				_aim_palm(h)
			if h.by == "saw":
				h.lane = cell.y if h.side < 2 else cell.x
				h.step = h.lane # for a moment: your lane
				h.lane = _inside(h.lane + h.beside, h.side)
				if h.beside != 0 and h.lane == h.step: # you are at the edge
					h.lane = _inside(h.lane - h.beside, h.side)
				h.step = 2 if randf() < 0.5 else -2
			if h.by == "roar": # his roar blows away fires and barriers, so every safe tile is really safe
				for b in blocks.duplicate():
					_break(b)
				for other: Dictionary in hazards.duplicate():
					if other.has("extra"):
						hazards.erase(other)
			born.append({"missile": &"missile", "fire": &"fire"}.get(h.by, &"warn"))
		var before: float = h.t
		h.t += delta
		var hot := false
		if h.kind == "tiles":
			if before < h.warn and h.t >= h.warn:
				if h.by == "fist":
					Sfx.play("slam", randf_range(0.9, 1.1))
					shake_power = maxf(shake_power, 13.0)
					fx.dust(Kit.at(h.center), 1.25)
				else:
					Sfx.play({"roar": "roar", "mouth": "laser", "missile": "boom", "bomb": "boom", "gear": "cube", "volt": "laser"}.get(h.by, "slam"), randf_range(1.15, 1.3) if h.by in ["pound", "ground", "crack"] else randf_range(0.92, 1.08))
					shake_power = maxf(shake_power, 8.0 if h.by == "pound" else 5.0)
					if h.by == "pound":
						fx.dust(Vector3(grip_x(h.hand), 0.2, -4.3), 0.8)
					elif h.by == "roar":
						fx.wave(Vector3(0, 0.3, -4.2))
					elif h.by in ["gear", "drop"]:
						fx.dust(Kit.at(h.center), 0.8)
					elif h.by in ["missile", "bomb"]:
						fx.dust(Kit.at(h.center), 0.7)
					fx.splash(h.cells)
			hot = h.t >= h.warn and h.t < h.warn + Tune.hit_time and h.cells.has(cell)
			# a fist needs a moment to lift off again, but it cannot hurt you then
			if h.t > h.warn + Tune.hit_time + (0.26 if h.by == "fist" else Tune.fade_time):
				hazards.erase(h)
				if h.by == "drop":
					_place_block(h)
		elif h.kind == "palm":
			if h.t >= h.warn:
				if before < h.warn:
					Sfx.play("swoosh", randf_range(0.9, 1.1))
				var was: float = h.pos
				h.pos = move_toward(h.pos, h.stop, h.speed * delta)
				hot = cell.y >= h.top and cell.y < h.top + h.rows and cell.x > minf(was, h.pos) - 0.7 and cell.x < maxf(was, h.pos) + 0.7
				if h.pos == h.stop:
					hazards.erase(h)
					if h.by == "clap" and h.side == 0:
						Sfx.play("slam", 1.25)
						shake_power = maxf(shake_power, 12.0)
						fx.dust(Kit.at(Vector2(h.pos + 0.5, h.top + 1.0), 0.8))
		elif h.kind == "fire":
			hot = h.t >= h.warn and cell == h.cell
			if h.t > h.warn + h.last:
				hazards.erase(h)
		elif h.kind == "wisp":
			if h.t >= h.warn:
				hot = cell == h.cell
				h.step += delta
				if h.step >= 1.0:
					h.step = 0.0
					h.was = h.cell
					h.cell = h.next
					var to: Vector2i = cell - h.cell
					var way := Vector2i(signi(to.x), 0) if absi(to.x) > absi(to.y) else Vector2i(0, signi(to.y))
					h.next = h.cell + way
				if h.t > h.warn + h.last:
					hazards.erase(h)
		elif h.kind == "chase":
			if h.t >= h.warn:
				if before < h.warn:
					Sfx.play("laser", 0.7)
				h.pos = h.pos.move_toward(Vector2(cell), h.speed * delta)
				hot = h.pos.distance_to(Vector2(cell)) < 0.75
				if h.t > h.warn + h.last:
					hazards.erase(h)
		elif h.t >= h.warn:
			if before < h.warn:
				born.append(&"saw" if h.by == "saw" else &"cube")
			h.pos += h.speed * delta * (1.0 if h.side % 2 == 0 else -1.0)
			var lane := cell.y if h.side < 2 else cell.x
			var along := cell.x if h.side < 2 else cell.y
			hot = lane == h.lane and absf(h.pos - along) < 0.6
			var low := arena.position.x if h.side < 2 else arena.position.y
			var high := arena.end.x if h.side < 2 else arena.end.y
			if h.pos < low - 1.5 or h.pos > high + 0.5:
				if h.back > 0: # a saw turns around and takes the next lane
					h.back -= 1
					h.lane = next_lane(h)
					var you := cell.y if h.side < 2 else cell.x
					if you != h.lane: # it picks its next lane now, and the floor shows it
						h.step = 2 * signi(you - h.lane)
					h.side = h.side + 1 if h.side % 2 == 0 else h.side - 1
					Sfx.play("saw", randf_range(1.0, 1.15))
				else:
					hazards.erase(h)
		if hot and safe <= 0.0:
			_hurt({"saw": "saw", "gear": "gear", "drop": "gear", "push": "fire", "fire": "fire", "volt": "volt", "clap": "hand", "swipe": "hand", "fist": "fist", "mouth": "laser", "stare": "laser", "missile": "missile", "bomb": "bomb"}.get(h.by, "burst"))
			if state != State.FIGHT:
				return
	if &"warn" in born:
		Sfx.play("warn", 0.9 + phase * 0.035)
	if &"missile" in born:
		Sfx.play("missile", randf_range(0.9, 1.15))
	if &"fire" in born:
		Sfx.play("fire", randf_range(0.9, 1.1))
	if &"saw" in born:
		Sfx.play("saw", randf_range(0.9, 1.05))
	if &"cube" in born:
		Sfx.play("fire", 0.8)

func _inside(lane: int, side: int) -> int:
	return clampi(lane, arena.position.y, arena.end.y - 1) if side < 2 else clampi(lane, arena.position.x, arena.end.x - 1)

## The lane where a saw comes back.
func next_lane(h: Dictionary) -> int:
	var low := arena.position.y if h.side < 2 else arena.position.x
	var high := arena.end.y if h.side < 2 else arena.end.x
	var lane: int = h.lane + h.step
	return lane if lane >= low and lane < high else h.lane - h.step

## The shock after a fist: rings that hit one after the other, further and further out.
func _add_rings(fist: Dictionary) -> void:
	for ring in range(1, 8):
		var cells := attacks.pick(func(c: Vector2i) -> bool:
			var away: Vector2i = (c - fist.center).abs()
			return maxi(away.x, away.y) / 2 == ring)
		if not cells.is_empty():
			hazards.append({kind = "tiles", delay = ring * 0.24 * Tune.ring_time, warn = fist.warn * Tune.ring_time, t = 0.0, cells = cells, target = 0, by = "ground", center = fist.center, hand = 1})

func _aim_palm(h: Dictionary) -> void:
	h.top = clampi(cell.y - h.rows / 2, 0, arena.size.y - h.rows)
	if h.by == "clap": # both hands arrive at the same moment
		h.stop = cell.x + (-0.5 if h.side == 0 else 0.5)
		h.speed = absf(h.stop - h.pos) / 0.42
	else: # the arm comes from Scrapjaw, so the safe rows are always at the front
		h.top = 0
		h.stop = arena.end.x + 1.0 if h.side == 0 else arena.position.x - 2.0

## Tiles around you. radius -1 = a plus over the whole arena, -2 = a small plus.
func _aim(radius: int) -> Dictionary:
	return attacks.pick(func(c: Vector2i) -> bool:
		var away := (c - cell).abs()
		if radius == -1:
			return away.x == 0 or away.y == 0
		if radius == -2:
			return away.x + away.y <= 1
		return maxi(away.x, away.y) <= radius)

func _hurt(by: String) -> void:
	hearts -= 1
	safe = Tune.safe_time
	flash = 1.0
	shake_power = 14.0
	hurt_by = by
	fx.burst(Kit.at(cell, 0.9), Color(1.0, 0.4, 0.15), 34, 1.1)
	fx.flash(Kit.at(cell, 1.5), Color(1.0, 0.3, 0.1), 6.0)
	Sfx.play("hurt")
	if hearts <= 0:
		_finish(false)

func _finish(won: bool) -> void:
	state = State.WIN if won else State.LOSE
	end_time = 0.0
	spark = Vector2i(-1, -1)
	hazards.clear()
	blocks.clear()
	stats.best_zaps = maxi(int(stats.best_zaps), total_zaps)
	if won:
		stats.wins += 1
		if stats.best_time <= 0.0 or time < stats.best_time:
			stats.best_time = time
		shake_power = 24.0
		for i in 5:
			fx.burst(Vector3(i * 1.6 - 3.2, 3.0, -5.5), Color(1.0, 0.7, 0.25), 30, 1.3)
	Sfx.music(false)
	Sfx.play("win" if won else "lose")
	_save_stats()

func total_needed() -> int:
	var sum := 0
	for z in Tune.zaps_needed:
		sum += z
	return sum

func _load_stats() -> void:
	if FileAccess.file_exists("user://stats.json"):
		var data = JSON.parse_string(FileAccess.get_file_as_string("user://stats.json"))
		if data is Dictionary:
			stats.merge(data, true)

func _save_stats() -> void:
	if has_meta("robot"):
		return
	var file := FileAccess.open("user://stats.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(stats))
