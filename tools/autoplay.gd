extends SceneTree
## A robot player that tests the game. Nobody needs to run this by hand.
## godot --headless --audio-driver Dummy --fixed-fps 60 -s res://tools/autoplay.gd -- seconds=120 seed=1 react=0.25 shots=1
## taps = how many times a second it can press a key (people: about 7).
## react = how many seconds late the robot notices an attack (people: about 0.25).
## stage = where it starts (0 = the first stage).
## god=1 = the robot cannot lose, to look at every phase.

const STEP := 0.05
var opt := {seconds = 120.0, seed = 1.0, react = 0.25, shots = 0.0, god = 0.0, taps = 7.0, stage = 0.0}
var game
var tune
var ran := 0.0
var next_log := 0.0
var next_shot := 0.0
var shot_n := 0
var last_hearts := 3
var last_phase := -1
var pressed := &""
var next_tap := 0.0
var ended := -1.0
var seen: Array = []

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true) # tests are always silent
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		opt[kv[0]] = float(kv[1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/autoplay"))
	game = load("res://scenes/main.tscn").instantiate()
	game.set_meta("robot", true)
	root.add_child.call_deferred(game)

func _process(delta: float) -> bool:
	ran += delta
	if tune == null:
		tune = root.get_node("Tune")
		return false
	if not game.is_inside_tree() or ran < 0.3:
		return false
	if game.state == 0:
		if opt.shots > 0 and shot_n == 0:
			_shot("title")
		if ran > 0.8:
			seed(int(opt.seed))
			game.start_fight(int(opt.stage))
		return false
	if game.state >= 2:
		if ended < 0.0:
			ended = ran
			print("PLAY_END %s time=%.1f zaps=%d hearts=%d phase=%d by=%s" % ["WIN" if game.state == 3 else "LOSE", game.time, game.total_zaps, game.hearts, game.phase + 1, game.hurt_by])
		if ran - ended > 1.3:
			if opt.shots > 0:
				_shot("end")
			return true
		return false
	if ran > opt.seconds:
		print("PLAY_END TIMEOUT time=%.1f zaps=%d hearts=%d phase=%d" % [game.time, game.total_zaps, game.hearts, game.phase + 1])
		return true
	if game.hearts < last_hearts:
		print("PLAY hit at %.1f phase=%d attack=%s by=%s" % [game.time, game.phase + 1, game.attacks.last, game.hurt_by])
	last_hearts = game.hearts
	if opt.god > 0:
		game.hearts = 3
		last_hearts = 3
	if ran > next_log and opt.shots > 0:
		next_log = ran + 2.0
		print("PLAY t=%.1f phase=%d zaps=%d hearts=%d attack=%s cell=%s" % [game.time, game.phase + 1, game.zaps, game.hearts, game.attacks.last, game.cell])
	if opt.shots > 0 and (ran > next_shot or game.phase != last_phase):
		next_shot = ran + 2.5
		last_phase = game.phase
		_shot("p%d_%s" % [game.phase + 1, game.attacks.last])
	if pressed != &"":
		Input.action_release(pressed)
		pressed = &""
	elif game.hop_t >= 1.0 and ran >= next_tap:
		_think()
	return false

func _shot(label: String) -> void:
	shot_n += 1
	root.get_texture().get_image().save_png("res://.godot/autoplay/%02d_%s.png" % [shot_n, label])

func _hot(c: Vector2i, ahead: float) -> bool:
	for h: Dictionary in seen:
		var t: float = h.t + ahead
		if h.kind == "tiles":
			if t > h.warn - 0.05 and t < h.warn + tune.hit_time + 0.05 and h.cells.has(c):
				return true
		elif h.kind == "cube":
			var lane: int = c.y if h.side < 2 else c.x
			if lane == h.lane:
				var run: float = maxf(0.0, t - h.warn) - maxf(0.0, h.t - h.warn)
				var pos: float = h.pos + h.speed * run * (1.0 if h.side % 2 == 0 else -1.0)
				if absf(pos - (c.x if h.side < 2 else c.y)) < 1.0 and t > h.warn - 0.05:
					return true
			elif h.back > 0 and t > h.warn and game.next_lane(h) == lane: # a saw on its way back
				var low: int = game.arena.position.x if h.side < 2 else game.arena.position.y
				var high: int = game.arena.end.x if h.side < 2 else game.arena.end.y
				var go: float = h.speed * (t - maxf(h.warn, h.t))
				var left: float = high + 0.5 - h.pos if h.side % 2 == 0 else h.pos - low + 1.5
				if go > left - 1.0:
					var spot: float = high + 0.5 - (go - left) if h.side % 2 == 0 else low - 1.5 + (go - left)
					if absf(spot - (c.x if h.side < 2 else c.y)) < 1.1:
						return true
		elif h.kind == "palm":
			if c.y >= h.top and c.y < h.top + h.rows and t > h.warn - 0.05:
				var moved: float = h.speed * (t - maxf(h.warn, h.t))
				var now: float = move_toward(h.pos, h.stop, moved)
				if absf(now - c.x) < 0.8 + h.speed * 0.06:
					return true
		elif h.kind == "fire" or h.kind == "wisp":
			if h.cell == c and t > h.warn - 0.05:
				return true
			if h.kind == "wisp" and h.next == c and h.step + ahead > 0.9 and t > h.warn:
				return true
		elif h.kind == "chase":
			var near: Vector2 = h.pos.move_toward(Vector2(c), h.speed * minf(ahead, 0.3))
			if t > h.warn - 0.05 and near.distance_to(Vector2(c)) < 0.95:
				return true
	return false

## Looks ahead in time for the safest first hop that also gets near the spark.
func _think() -> void:
	seen = game.hazards.filter(func(h: Dictionary) -> bool: # what it has noticed, and can still hit
		if h.delay >= 0.0 or h.t < minf(opt.react, h.warn * 0.7):
			return false
		return h.kind != "tiles" or h.t < h.warn + tune.hit_time + 0.05)
	var hop: float = maxf(tune.hop_time + 0.03, 1.0 / opt.taps)
	var dirs := {&"": Vector2i.ZERO, &"hop_left": Vector2i.LEFT, &"hop_right": Vector2i.RIGHT, &"hop_up": Vector2i.UP, &"hop_down": Vector2i.DOWN}
	var edge := {game.cell: &""}
	var goal: Vector2i = game.spark if game.spark.x >= 0 else game.arena.position + game.arena.size / 2
	var best := &""
	var best_score := INF
	for depth in range(1, 11):
		var grown := {}
		for c: Vector2i in edge:
			for name: StringName in dirs:
				var to: Vector2i = c + dirs[name]
				if not game.arena.has_point(to) or grown.has(to) or (to != game.cell and game.block_at(to) != null):
					continue
				if _hot(to, (depth - 1) * hop) or _hot(to, (depth - 0.5) * hop) or _hot(to, depth * hop):
					continue
				grown[to] = name if depth == 1 else edge[c]
		if grown.is_empty():
			break
		edge = grown
		best_score = INF
		for c: Vector2i in edge:
			var away := absi(c.x - goal.x) + absi(c.y - goal.y)
			if away < best_score:
				best_score = away
				best = edge[c]
		if best_score == 0:
			break
	if best != &"":
		Input.action_press(best)
		pressed = best
		next_tap = ran + 1.0 / opt.taps - 0.01
