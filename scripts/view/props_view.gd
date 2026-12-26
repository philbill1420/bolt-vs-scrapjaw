extends Node3D
## The teal spark, and everything that rolls or flies: scrap blocks, saws, missiles and bombs.

var game
var _spark := Node3D.new()
var _glow := OmniLight3D.new()
var _seen := Vector2i(-1, -1)
var _grow := 0.0
var _blocks: Array[Node3D] = []
var _pools := {}
var _taken := {}
var _bomb_light: StandardMaterial3D

func _ready() -> void:
	game = owner
	add_child(_spark)
	var shine := Kit.light(Color(0.15, 0.95, 0.85), 2.2)
	var bolt_top := Kit.plate([Vector2(0.10, 0.52), Vector2(-0.26, -0.04), Vector2(0.10, -0.04), Vector2(0.24, 0.52)], 0.15, 0.03)
	var bolt_low := Kit.plate([Vector2(-0.10, 0.06), Vector2(0.27, 0.06), Vector2(-0.16, -0.56)], 0.15, 0.03)
	Kit.part(_spark, bolt_top, shine)
	Kit.part(_spark, bolt_low, shine)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.33
	ring.outer_radius = 0.40
	Kit.part(self, ring, shine).name = "Ring"
	_glow.light_color = Kit.TEAL
	_glow.omni_range = 3.2
	add_child(_glow)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	var here: bool = game.spark.x >= 0
	if game.spark != _seen:
		_seen = game.spark
		_grow = 0.0
		if here:
			game.fx.burst(Kit.at(game.spark, 0.4), Color(0.2, 1.0, 0.9), 12, 0.6)
	_grow = minf(1.0, _grow + delta * 4.0)
	var pop := 1.0 + sin(_grow * PI) * 0.45
	_spark.visible = here
	$Ring.visible = here
	_glow.visible = here
	if here:
		var t: float = game.clock
		_spark.position = Kit.at(game.spark, 0.95 + sin(t * 3.0) * 0.12)
		_spark.rotation = Vector3(-0.35, sin(t * 2.0) * 0.6, 0)
		_spark.scale = Vector3.ONE * pop * _grow * 1.1
		$Ring.position = Kit.at(game.spark, 0.06)
		$Ring.scale = Vector3.ONE * (0.9 + 0.12 * sin(t * 6.0)) * maxf(_grow, 0.01)
		_glow.position = Kit.at(game.spark, 0.9)
		_glow.light_energy = 1.6 + 0.4 * sin(t * 6.0)
		if randf() < delta * 7.0:
			game.fx.burst(Kit.at(game.spark, 0.9), Color(0.2, 1.0, 0.9), 1, 0.35)
	var used := 0
	for h: Dictionary in game.hazards:
		if h.kind != "cube" or h.by == "saw" or h.t < h.warn or h.delay >= 0.0:
			continue
		if used >= _blocks.size():
			_blocks.append(_make_block())
		var b := _blocks[used]
		used += 1
		b.visible = true
		# it really rolls: a quarter turn for every tile
		var turn: float = h.pos * PI / 2.0
		var tilt := absf(fposmod(turn, PI / 2.0) - PI / 4.0)
		var high := 0.41 * sqrt(2.0) * cos(tilt)
		var spot := Vector2(h.pos, h.lane) if h.side < 2 else Vector2(h.lane, h.pos)
		b.position = Kit.at(spot, high)
		b.rotation = Vector3(0, 0, -turn) if h.side < 2 else Vector3(turn, 0, 0)
		if randf() < delta * 9.0:
			game.fx.burst(Kit.at(spot, 0.05), Color(1.0, 0.6, 0.2), 1, 0.45)
	for i in range(used, _blocks.size()):
		_blocks[i].visible = false
	_fly_and_cut(delta)

## Gives a free model of this kind, or builds one.
func _take(kind: String, maker: Callable) -> Node3D:
	if not _pools.has(kind):
		_pools[kind] = []
	var n: int = _taken.get(kind, 0)
	_taken[kind] = n + 1
	if n >= _pools[kind].size():
		_pools[kind].append(maker.call())
	_pools[kind][n].visible = true
	return _pools[kind][n]

func _fly_and_cut(delta: float) -> void:
	_taken.clear()
	for list: Array in _pools.values():
		for n: Node3D in list:
			n.visible = false
	var blink := 0.0
	for h: Dictionary in game.hazards:
		if h.delay >= 0.0:
			continue
		if h.by == "saw":
			var s := _take("saw", _make_saw)
			var spot := Vector2(h.pos, h.lane) if h.side < 2 else Vector2(h.lane, h.pos)
			var up: float = clampf(h.t / h.warn, 0.0, 1.0) # rises next to the arena while it warns
			s.position = Kit.at(spot, lerpf(-0.9, 0.38, up))
			s.rotation.y = 0.25 if h.side < 2 else PI / 2.0 - 0.6 # turned a little, so you see the blade
			s.get_child(0).rotation.z -= delta * 26.0
			if h.t >= h.warn:
				game.fx.burst(Kit.at(spot, 0.06), Color(1.0, 0.75, 0.35), 1, 0.7)
		elif h.by == "missile" and h.t < h.warn:
			var m := _take("missile", _make_missile)
			var p: float = h.t / h.warn
			var from: Vector3 = $"../Boss".pods[h.hand].global_position + Vector3(0, 1.4, 0)
			var to := Kit.at(h.center, 0.2)
			var was := m.position
			var way := Vector3.UP
			if p < 0.45: # up, faster and faster
				m.position = from + Vector3(h.hand * p * 2.0, 14.0 * pow(p / 0.45, 1.8), 0)
			else: # and down on the target
				var q := (p - 0.45) / 0.55
				var top := to + Vector3(h.hand * -1.5, 15.0, -3.0)
				m.position = top.lerp(to, pow(q, 1.25))
				way = (to - top).normalized()
			m.basis = Kit.aim(way)
			m.get_child(0).scale.y = randf_range(0.7, 1.3)
			if m.position.y < 9.0 and was.distance_to(m.position) < 4.0 and randf() < delta * 45.0:
				game.fx.puff(m.position - way * 0.9, -way * 0.6, 0.55, 0.5, Color(0.6, 0.56, 0.55, 0.45))
		elif h.by == "bomb" and h.t < h.warn:
			var b := _take("bomb", _make_bomb)
			var p: float = clampf(h.t / 0.4, 0.0, 1.0)
			var from: Vector3 = $"../Boss".racks[h.hand].global_position
			b.position = from.lerp(Kit.at(h.center, 0.42), p) + Vector3(0, sin(p * PI) * 4.0, 0)
			b.rotation = Vector3(p * 9.0, h.hand * 0.5, 0) if p < 1.0 else Vector3(0.35, h.hand * 0.5, 0)
			var full: float = h.t / h.warn
			b.scale = Vector3.ONE * (1.0 + 0.18 * absf(sin(full * full * 26.0)))
			blink = maxf(blink, absf(sin(full * full * 26.0)))
	if _bomb_light:
		_bomb_light.emission_energy_multiplier = 0.6 + blink * 4.5

func _make_saw() -> Node3D:
	var s := Kit.joint(self)
	var spin := Kit.joint(s)
	var steel := Kit.metal(Color("b9bcc6"), 0.25, 0.95)
	Kit.part(spin, Kit.rod(0.56, 0.56, 0.10, 28), steel, Vector3.ZERO, Vector3(90, 0, 0))
	for i in 12:
		var a := TAU * i / 12.0
		Kit.part(spin, Kit.plate([Vector2(-0.14, -0.08), Vector2(0.16, -0.08), Vector2(0.13, 0.22)], 0.08, 0.01), steel, Vector3(cos(a), sin(a), 0) * 0.58, Vector3(0, 0, rad_to_deg(a) - 90.0))
	Kit.part(spin, Kit.rod(0.2, 0.2, 0.26, 6), Kit.metal(Color("8c1f1a"), 0.4, 0.45), Vector3.ZERO, Vector3(90, 0, 0))
	Kit.part(spin, Kit.rod(0.1, 0.1, 0.3), Kit.light(Kit.RED, 3.0), Vector3.ZERO, Vector3(90, 0, 0))
	return s

func _make_missile() -> Node3D:
	var m := Kit.joint(self)
	var flame := Kit.joint(m, Vector3(0, -0.62, 0))
	Kit.part(flame, Kit.rod(0.17, 0.0, 0.8, 12), Kit.light(Color(1.0, 0.5, 0.12), 4.0), Vector3(0, -0.4, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit.part(m, Kit.rod(0.22, 0.22, 1.0), Kit.metal(Color("d8d2c4"), 0.35, 0.4), Vector3(0, -0.1, 0))
	var red := Kit.metal(Color("a3251c"), 0.35, 0.4)
	Kit.part(m, Kit.rod(0.0, 0.22, 0.5), red, Vector3(0, 0.65, 0))
	Kit.part(m, Kit.rod(0.235, 0.235, 0.14), red, Vector3(0, 0.2, 0))
	for i in 4:
		Kit.part(m, Kit.plate([Vector2(0.18, 0.2), Vector2(0.5, -0.2), Vector2(0.5, -0.4), Vector2(0.18, -0.25)], 0.07, 0.015), red, Vector3(0, -0.3, 0), Vector3(0, i * 90, 0))
	return m

func _make_bomb() -> Node3D:
	var b := Kit.joint(self)
	if _bomb_light == null:
		_bomb_light = Kit.light(Color(1.0, 0.2, 0.06), 2.0)
	var dark := Kit.metal(Color("35333d"), 0.35, 0.8)
	Kit.part(b, Kit.ball(0.42), dark)
	Kit.part(b, Kit.rod(0.435, 0.435, 0.12, 24), _bomb_light)
	Kit.part(b, Kit.rod(0.15, 0.18, 0.2), Kit.metal(Color("c9c2b4"), 0.25, 0.9), Vector3(0, 0.46, 0))
	Kit.part(b, Kit.ball(0.1), _bomb_light, Vector3(0, 0.6, 0))
	return b

func _make_block() -> Node3D:
	var b := Node3D.new()
	add_child(b)
	var rust := Kit.metal(Color("8a3b22"), 0.65, 0.5)
	var dark := Kit.metal(Color("3a3036"), 0.5, 0.8)
	Kit.part(b, Kit.block(Vector3(0.74, 0.74, 0.74), 0.06), rust)
	for x: int in [-1, 1]: # crushed metal frame
		for y: int in [-1, 1]:
			Kit.part(b, Kit.block(Vector3(0.16, 0.16, 0.84), 0.03), dark, Vector3(x * 0.35, y * 0.35, 0))
			Kit.part(b, Kit.block(Vector3(0.16, 0.84, 0.16), 0.03), dark, Vector3(x * 0.35, 0, y * 0.35))
			Kit.part(b, Kit.block(Vector3(0.84, 0.16, 0.16), 0.03), dark, Vector3(0, x * 0.35, y * 0.35))
	for side: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		Kit.part(b, Kit.block(Vector3(0.22, 0.22, 0.22) + side * 0.6, 0.05), Kit.light(Kit.RED, 1.8))
	return b
