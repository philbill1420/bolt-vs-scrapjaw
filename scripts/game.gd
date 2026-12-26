extends Node2D
## The rules: hopping, sparks, hits, phases, winning and losing.

enum State { TITLE, FIGHT, LOSE, WIN }
const COLS := 15
const ROWS := 8
const SCREEN := Vector2(1152, 648)
const START_OVER := Rect2(436, 508, 280, 46) ## The "start over" button on the lose screen.
const DIRS := {&"hop_left": Vector2i.LEFT, &"hop_right": Vector2i.RIGHT, &"hop_up": Vector2i.UP, &"hop_down": Vector2i.DOWN}

var state := State.TITLE
var cell := Vector2i(7, 5) ## The tile you are on. Only this tile can be hit.
var from_cell := cell
var hop_t := 1.0 ## 0 = hop starts, 1 = landed.
var facing := 1
var hearts := 3
var safe := 0.0
var hazards: Array[Dictionary] = []
var attacks: Attacks
var phase := 0 ## The stage you are in (0 to 3). Also your checkpoint when you lose.
var zaps := 0 ## Zaps in this phase.
var total_zaps := 0
var spark := Vector2i(-1, -1)
var spark_wait := 0.0
var rest := 0.0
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

## Starts at a stage. 0 = a new run from the beginning.
func start_fight(stage := 0) -> void:
	state = State.FIGHT
	cell = Vector2i(7, 5)
	from_cell = cell
	hop_t = 1.0
	hearts = Tune.hearts
	safe = 0.0
	hazards.clear()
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
	rest = 1.6
	spark = Vector2i(-1, -1)
	spark_wait = 0.3
	_queued = Vector2i.ZERO
	_touch_done = true
	stats.tries += 1
	Sfx.play("phase")
	Sfx.music(true, 1.0 + phase * 0.07)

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
	if hop_t < 1.0:
		return
	var dir := _queued
	_queued = Vector2i.ZERO
	if dir == Vector2i.ZERO:
		return
	if dir.x != 0:
		facing = dir.x
	var to := cell + dir
	if to.x < 0 or to.y < 0 or to.x >= COLS or to.y >= ROWS:
		return
	from_cell = cell
	cell = to
	hop_t = 0.0
	Sfx.play("hop", randf_range(0.92, 1.1))

func _sparks(delta: float) -> void:
	if spark.x < 0:
		if anger > 0.0:
			return
		spark_wait -= delta
		if spark_wait <= 0.0:
			while true:
				spark = Vector2i(randi() % COLS, randi() % ROWS)
				var far := absi(spark.x - cell.x) + absi(spark.y - cell.y)
				if far >= Tune.spark_distance:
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
	if phase == 3:
		_finish(true)
		return
	phase += 1
	zaps = 0
	anger = 1.7
	rest = 1.7
	shake_power = 16.0
	Sfx.play("phase", 1.0 + phase * 0.08)
	Sfx.music(true, 1.0 + phase * 0.07)

func _boss(delta: float) -> void:
	anger = maxf(0.0, anger - delta)
	if not hazards.is_empty():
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
			if h.kind == "aim_cube":
				hazards.erase(h)
				attacks.aimed_cube(0.001)
				continue
			if h.kind == "tiles" and h.cells.is_empty():
				h.cells = _aim(h.target)
				h.center = cell
				if h.by == "fist": # he uses the arm that is closest
					if cell.x > 9:
						h.hand = 1
					elif cell.x < 5:
						h.hand = -1
				if h.has("rings"):
					_add_rings(h)
			if h.kind == "palm":
				_aim_palm(h)
			born.append(&"warn")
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
					Sfx.play({"roar": "roar", "mouth": "laser"}.get(h.by, "slam"), randf_range(1.15, 1.3) if h.by in ["pound", "ground"] else 1.0)
					shake_power = maxf(shake_power, 8.0 if h.by == "pound" else 5.0)
					if h.by == "pound":
						fx.dust(Vector3(h.hand * 5.7, 0.2, -4.3), 0.8)
					elif h.by == "roar":
						fx.wave(Vector3(0, 0.3, -4.2))
					fx.splash(h.cells)
			hot = h.t >= h.warn and h.t < h.warn + Tune.hit_time and h.cells.has(cell)
			# a fist needs a moment to lift off again, but it cannot hurt you then
			if h.t > h.warn + Tune.hit_time + (0.26 if h.by == "fist" else Tune.fade_time):
				hazards.erase(h)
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
				born.append(&"cube")
			h.pos += h.speed * delta * (1.0 if h.side % 2 == 0 else -1.0)
			var lane := cell.y if h.side < 2 else cell.x
			var along := cell.x if h.side < 2 else cell.y
			hot = lane == h.lane and absf(h.pos - along) < 0.6
			if h.pos < -1.5 or h.pos > (COLS if h.side < 2 else ROWS) + 0.5:
				hazards.erase(h)
		if hot and safe <= 0.0:
			_hurt({"cube": "scrap", "palm": "hand"}.get(h.kind, "fist" if h.get("by") == "fist" else ("laser" if h.get("by") in ["mouth", "stare"] else "burst")))
			if state != State.FIGHT:
				return
	if &"warn" in born:
		Sfx.play("warn", 0.9 + phase * 0.08)
	if &"cube" in born:
		Sfx.play("cube", randf_range(0.9, 1.1))

## The shock after a fist: rings that hit one after the other, further and further out.
func _add_rings(fist: Dictionary) -> void:
	for ring in range(1, 8):
		var cells := {}
		for x in COLS:
			for y in ROWS:
				var away := maxi(absi(x - fist.center.x), absi(y - fist.center.y))
				if away == ring * 2 or away == ring * 2 + 1:
					cells[Vector2i(x, y)] = true
		if not cells.is_empty():
			hazards.append({kind = "tiles", delay = ring * 0.24, warn = fist.warn, t = 0.0, cells = cells, target = 0, by = "ground", center = fist.center, hand = 1})

func _aim_palm(h: Dictionary) -> void:
	h.top = clampi(cell.y - h.rows / 2, 0, ROWS - h.rows)
	if h.by == "clap": # both hands arrive at the same moment
		h.stop = cell.x + (-0.5 if h.side == 0 else 0.5)
		h.speed = absf(h.stop - h.pos) / 0.42
	else: # the arm comes from Scrapjaw, so the safe rows are always at the front
		h.top = 0
		h.stop = COLS + 1.0 if h.side == 0 else -2.0

func _aim(radius: int) -> Dictionary:
	var cells := {}
	for x in COLS:
		for y in ROWS:
			var away := Vector2i(absi(x - cell.x), absi(y - cell.y))
			# radius -1 means the big plus sign
			if (radius < 0 and (away.x == 0 or away.y == 0)) or (radius >= 0 and maxi(away.x, away.y) <= radius):
				cells[Vector2i(x, y)] = true
	return cells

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
