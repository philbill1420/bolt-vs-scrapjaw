extends Node3D
## The teal spark, and everything that rolls or flies: gears, saws, missiles, bombs and fire.

var game
var _spark := Node3D.new()
var _glow := OmniLight3D.new()
var _seen := Vector2i(-1, -1)
var _grow := 0.0
var _pools := {}
var _leaving: Array[Dictionary] = [] ## Gears that flip away over the edge.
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

## Draws a bouncing gear on its way to its next landing.
func _flip(h: Dictionary) -> void:
	var left: float = maxf(h.delay, 0.0) + h.warn - h.t
	if left > 0.0 and left <= h.hop + 0.06: # a tiny bit early, so there is no blink
		_draw_gear(h.from, h.center, maxf(0.0, 1.0 - left / h.hop))
	elif left <= 0.0 and h.has("out") and not h.has("gone"):
		h.gone = true
		_leaving.append({from = h.center, to = h.out, p = -left / h.hop, hop = h.hop})
		_draw_gear(h.center, h.out, -left / h.hop)

func _draw_gear(from: Vector2i, to: Vector2i, p: float, drop := 0.0) -> void:
	var g := _take("gear", _make_gear)
	g.position = Kit.at(from, 0.2).lerp(Kit.at(to, 0.2), p) + Vector3(0, sin(minf(p, 1.0) * PI) * 2.4 - drop, 0)
	var way := Vector2(to - from).normalized()
	g.basis = Basis(Vector3(way.y, 0, -way.x), PI * p)

func _fly_and_cut(delta: float) -> void:
	_taken.clear()
	for list: Array in _pools.values():
		for n: Node3D in list:
			n.visible = false
	for l: Dictionary in _leaving.duplicate(): # these cannot hurt you any more
		_draw_gear(l.from, l.to, l.p, maxf(0.0, l.p - 0.6) * 12.0)
		l.p += delta / l.hop
		if l.p > 1.5:
			_leaving.erase(l)
	var blink := 0.0
	for h: Dictionary in game.hazards:
		if h.by == "gear": # also before its next landing lights up, so it never disappears
			_flip(h)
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
		elif h.by == "drop":
			var left: float = maxf(0.0, h.warn - h.t)
			if left < 0.4:
				_stand(_take("crusher", _make_barrier.bind(true)) if h.has("stay") else _take("barrier", _make_barrier), h.center, h.row, pow(left / 0.4, 0.8) * 15.0)
		elif h.by == "push":
			var at := Vector2(h.pos, h.lane) if h.side < 2 else Vector2(h.lane, h.pos)
			_flame(Kit.at(at, 0.0), 1.15 * clampf(h.t / h.warn, 0.1, 1.0), delta)
		elif h.kind == "fire" or h.kind == "wisp":
			var lips: Vector3 = $"../Boss".head.to_global(Vector3(0, -0.55, 1.5))
			if h.t < h.warn: # a ball of fire flies from his mouth to the tile
				var p: float = clampf(h.t / h.warn * 1.1, 0.0, 1.0)
				_flame(lips.lerp(Kit.at(h.cell, 0.05), p) + Vector3(0, sin(p * PI) * 2.5, 0), 0.6, delta)
			else:
				var ends: float = clampf((h.warn + h.last - h.t) * 1.5, 0.0, 1.0)
				if h.kind == "wisp":
					var p: float = clampf(h.step / 0.18, 0.0, 1.0)
					_flame(Kit.at(h.was, 0.1).lerp(Kit.at(h.cell, 0.1), p) + Vector3(0, sin(p * PI) * 0.8, 0), 1.35 * ends, delta)
				else:
					_flame(Kit.at(h.cell, 0.0), 1.0 * ends, delta)
		elif h.by == "volt":
			var a: Rect2i = game.arena
			var ends_: Array = [Vector2(a.position.x - 0.85, h.center.y), Vector2(a.end.x - 0.15, h.center.y)] if h.row else [Vector2(h.center.x, a.position.y - 0.8), Vector2(h.center.x, a.end.y - 0.2)]
			for e: Vector2 in ends_:
				_take("post", _make_post).position = Kit.at(e, lerpf(-1.2, 0.0, clampf(h.t * 4.0, 0.0, 1.0)))
			var hitting: bool = h.t >= h.warn
			if hitting or fmod(h.t, 0.3) < 0.04:
				var from := Kit.at(ends_[0], 1.2)
				for i in range(1, 13):
					var to := Kit.at(ends_[0].lerp(ends_[1], i / 12.0), 1.2 - (0.7 if hitting else 0.0) * sin(i / 12.0 * PI)) + Vector3(randf_range(-0.2, 0.2), randf_range(-0.25, 0.25), randf_range(-0.2, 0.2))
					game.fx.beam(from, to, 0.4 if hitting else 0.07, Kit.AMBER)
					from = to
		elif h.by == "bomb" and h.t < h.warn:
			var b := _take("bomb", _make_bomb)
			var p: float = clampf(h.t / 0.4, 0.0, 1.0)
			var from: Vector3 = $"../Boss".racks[h.hand].global_position
			b.position = from.lerp(Kit.at(h.center, 0.42), p) + Vector3(0, sin(p * PI) * 4.0, 0)
			b.rotation = Vector3(p * 9.0, h.hand * 0.5, 0) if p < 1.0 else Vector3(0.35, h.hand * 0.5, 0)
			var full: float = h.t / h.warn
			b.scale = Vector3.ONE * (1.0 + 0.18 * absf(sin(full * full * 26.0)))
			blink = maxf(blink, absf(sin(full * full * 26.0)))
	for b: Dictionary in game.blocks:
		b.shake = maxf(0.0, b.shake - delta * 4.0)
		var g := _take("barrier", _make_barrier) if b.stay == INF else _take("crusher", _make_barrier.bind(true))
		_stand(g, b.center, b.row, 0.0)
		if b.stay < 0.8: # shakes just before it falls apart
			b.shake = maxf(b.shake, 0.6)
		# every hit bends it further
		g.rotation.z += b.hits * 0.09 + sin(b.shake * 30.0) * 0.12 * b.shake
		g.position.y -= b.hits * 0.12
		if b.hits > 0 and randf() < delta * 8.0 * b.hits:
			game.fx.burst(g.position + Vector3(0, 0.8, 0), Color(1.0, 0.7, 0.3), 1, 0.6)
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

func _stand(g: Node3D, at: Vector2i, row: bool, high: float) -> void:
	g.position = Kit.at(at, 0.15 + high)
	g.rotation = Vector3(0, 0.0 if row else PI / 2.0, 0)

## Half of a giant gear, stuck in the floor.
func _make_barrier(hot := false) -> Node3D:
	var g := Kit.joint(self)
	var steel := Kit.metal(Color("b5611c") if hot else Color("7d8494"), 0.35, 0.9)
	var gold := Kit.metal(Color("d08a1e"), 0.3, 0.9)
	var dark := Kit.metal(Color("3a3036"), 0.5, 0.8)
	var flat_ := Vector3(90, 0, 0)
	Kit.part(g, Kit.rod(1.25, 1.25, 0.5, 36), steel, Vector3.ZERO, flat_)
	Kit.part(g, Kit.rod(0.92, 0.92, 0.58, 36), dark, Vector3.ZERO, flat_)
	Kit.part(g, Kit.rod(0.5, 0.5, 0.68, 6), gold, Vector3.ZERO, flat_)
	Kit.part(g, Kit.rod(0.22, 0.22, 0.74), Kit.light(Kit.RED if hot else Kit.AMBER, 2.4), Vector3.ZERO, flat_)
	for i in 12:
		var a := TAU * i / 12.0
		Kit.part(g, Kit.block(Vector3(0.36, 0.42, 0.5), 0.06), steel, Vector3(cos(a), sin(a), 0) * 1.34, Vector3(0, 0, rad_to_deg(a) - 90.0))
	return g

## A gear flips through the air like a coin and lands flat.
func _make_gear() -> Node3D:
	var g := Kit.joint(self)
	var gold := Kit.metal(Color("d08a1e"), 0.3, 0.9)
	var dark := Kit.metal(Color("3a3036"), 0.5, 0.8)
	Kit.part(g, Kit.rod(1.12, 1.12, 0.3, 32), gold)
	Kit.part(g, Kit.rod(0.82, 0.82, 0.36, 32), dark)
	Kit.part(g, Kit.rod(0.42, 0.42, 0.42, 6), gold)
	Kit.part(g, Kit.rod(0.2, 0.2, 0.46), Kit.light(Kit.RED, 2.5))
	for i in 10:
		var a := TAU * i / 10.0
		Kit.part(g, Kit.block(Vector3(0.36, 0.3, 0.42), 0.06), gold, Vector3(cos(a), 0, sin(a)) * 1.22, Vector3(0, -rad_to_deg(a), 0))
	return g

func _make_flame() -> Node3D:
	var f := Kit.joint(self)
	for look: Array in [[0.40, 1.5, Color(1.0, 0.16, 0.03), 0.55], [0.28, 1.1, Color(1.0, 0.45, 0.06), 0.8], [0.15, 0.7, Color(1.0, 0.85, 0.45), 1.0]]:
		var tongue := Kit.joint(f)
		var drop := Kit.tube([Vector3.ZERO, Vector3(0, 0.25, 0), Vector3(0, 0.6, 0), Vector3(0, 1, 0)], [0.45, 1.0, 0.6, 0.0], 10)
		var p := Kit.part(tongue, drop, game.fx._paint(look[2], look[3]))
		p.scale = Vector3(look[0], look[1], look[0])
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f

func _flame(at: Vector3, size: float, delta: float) -> void:
	var f := _take("flame", _make_flame)
	f.position = at
	f.scale = Vector3.ONE * maxf(size, 0.01)
	var t: float = game.clock * 9.0 + at.x * 3.0 + at.z * 5.0
	for i in 3: # every tongue of fire moves in its own way
		var tongue: Node3D = f.get_child(i)
		tongue.scale.y = 1.0 + 0.22 * sin(t * (1.0 + i * 0.4) + i)
		tongue.rotation = Vector3(sin(t * 0.7 + i * 2.0) * 0.13, t * 0.3, cos(t * 0.9 + i) * 0.13)
	if randf() < delta * 5.0 * size:
		game.fx.burst(at + Vector3(0, 0.6, 0), Color(1.0, 0.55, 0.15), 1, 0.4)

func _make_post() -> Node3D:
	var p := Kit.joint(self)
	Kit.part(p, Kit.rod(0.12, 0.2, 1.1), Kit.metal(Color("4a4d5c"), 0.4, 0.8), Vector3(0, 0.55, 0))
	for i in 3:
		Kit.part(p, Kit.rod(0.22, 0.22, 0.08), Kit.metal(Color("c9c2b4"), 0.25, 0.9), Vector3(0, 0.45 + i * 0.22, 0))
	Kit.part(p, Kit.ball(0.2), Kit.light(Kit.AMBER, 2.5), Vector3(0, 1.2, 0))
	return p
