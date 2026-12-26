extends Node3D
## The teal spark, and the scrap blocks that tumble across the floor.

var game
var _spark := Node3D.new()
var _glow := OmniLight3D.new()
var _seen := Vector2i(-1, -1)
var _grow := 0.0
var _blocks: Array[Node3D] = []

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
		if h.kind != "cube" or h.t < h.warn or h.delay >= 0.0:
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
