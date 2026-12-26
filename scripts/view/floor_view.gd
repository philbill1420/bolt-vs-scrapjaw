extends Node3D
## The steel floor. Tiles light up as warnings and bounce when something hits them.

var game
var _tiles := MultiMeshInstance3D.new()
var _info: Array[Color] = []
var _extra: Array[Color] = []
var _high: PackedFloat32Array
var _fall: PackedFloat32Array
var _was_hit: PackedByteArray
var _up: PackedFloat32Array ## 0 = the tile is still hidden, 1 = it is in place.
var edge := Vector3.ZERO ## Left, right and front edge now, while it grows.
var _long: Array[MeshInstance3D] = []
var _deep: Array[MeshInstance3D] = []
var _lamps: Array[MeshInstance3D] = []
var _base: MeshInstance3D
const COLS := 15
const TILES := 180

func _ready() -> void:
	game = owner
	var box := BoxMesh.new()
	box.size = Vector3(0.96, 0.5, 0.96)
	var look := ShaderMaterial.new()
	look.shader = load("res://scripts/view/tile.gdshader")
	look.set_shader_parameter("grime", Kit.grime())
	box.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = box
	many.instance_count = TILES
	_tiles.multimesh = many
	add_child(_tiles)
	_info.resize(TILES)
	_extra.resize(TILES)
	_high.resize(TILES)
	_fall.resize(TILES)
	_was_hit.resize(TILES)
	_up.resize(TILES)
	for i in TILES:
		_up[i] = float(game.arena_for(0).has_point(Vector2i(i % COLS, i / COLS)))
	# frame around the arena, with small lamps. It moves when the arena grows.
	var dark := Kit.metal(Color("2a2b35"), 0.5)
	var trim := Kit.metal(Color("6d6a72"), 0.35, 0.9)
	for i in 2:
		_long.append(Kit.part(self, Kit.block(Vector3(10, 0.9, 0.5), 0.1), trim))
		_deep.append(Kit.part(self, Kit.block(Vector3(0.5, 0.9, 10), 0.1), trim))
	for i in 16:
		_lamps.append(Kit.part(self, Kit.block(Vector3(0.5, 0.08, 0.1), 0.03), Kit.light(Kit.AMBER, 1.2)))
	_base = Kit.part(self, Kit.block(Vector3(10, 3, 10), 0.3), dark)

func _move_frame(delta: float) -> void:
	var a: Rect2i = game.arena
	var goal := Vector3(a.position.x - 7.5, a.end.x - 7.5, a.end.y - 4.0)
	edge = goal if edge == Vector3.ZERO else edge.lerp(goal, Kit.ease_to(4.0, delta))
	var wide := edge.y - edge.x
	var deep := edge.z + 4.0
	var mid := Vector3((edge.x + edge.y) / 2.0, 0, (edge.z - 4.0) / 2.0)
	for i in 2:
		_long[i].position = Vector3(mid.x, -0.36, -4.3 if i == 0 else edge.z + 0.3)
		_long[i].scale.x = (wide + 1.2) / 10.0
		_deep[i].position = Vector3(edge.x - 0.35 if i == 0 else edge.y + 0.35, -0.36, mid.z)
		_deep[i].scale.z = (deep + 1.1) / 10.0
	for i in 16:
		_lamps[i].position = Vector3(edge.x + wide * (i % 8 + 0.5) / 8.0, 0.1, -4.3 if i < 8 else edge.z + 0.3)
	_base.position = mid + Vector3(0, -2.0, 0)
	_base.scale = Vector3((wide + 1.0) / 10.0, 1.0, (deep + 0.9) / 10.0)

func _mark(c: Vector2i, slot: int, value: float) -> void:
	if not game.arena.has_point(c):
		return
	var i := c.y * COLS + c.x
	_info[i][slot] = maxf(_info[i][slot], value)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_move_frame(delta)
	for i in TILES:
		_info[i] = Color(0, 0, 0, 0)
		_extra[i] = Color(0.5, 0.5, float((i % COLS + i / COLS) % 2))
	for h: Dictionary in game.hazards:
		if h.delay >= 0.0:
			continue
		var full: float = clampf(h.t / h.warn, 0.02, 1.0)
		match h.kind:
			"tiles":
				var after: float = h.t - h.warn
				for c: Vector2i in h.cells:
					if after < 0.0:
						_mark(c, 0, full)
					else:
						_mark(c, 1, 1.0 - clampf((after - Tune.hit_time) / Tune.fade_time, 0.0, 1.0))
			"cube":
				if h.t < h.warn:
					var way: Vector2i = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP][h.side]
					_whole_lane(h.side, h.lane, full, way)
				elif h.back > 0: # shows where the saw comes back
					var back: Vector2i = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][h.side]
					_whole_lane(h.side, game.next_lane(h), 0.9, back)
			"fire", "wisp":
				if h.t < h.warn:
					_mark(h.cell, 0, full)
				else:
					_mark(h.cell, 1, 0.6 + 0.15 * sin(game.clock * 11.0 + h.cell.x))
					if h.kind == "wisp":
						_mark(h.next, 0, clampf(h.step, 0.05, 1.0))
			"palm":
				var left: bool = h.side == 0
				for x in COLS:
					if (left and x > h.pos - 0.3 and x <= h.stop + 0.6) or (not left and x < h.pos + 0.3 and x >= h.stop - 0.6):
						for y in h.rows:
							_lane(Vector2i(x, h.top + y), full, Vector2i.RIGHT if left else Vector2i.LEFT)
	if game.state == game.State.FIGHT:
		_mark(game.cell, 2, 1.0)
	var many := _tiles.multimesh
	for i in TILES:
		# new tiles rise out of the dark, one after the other
		var here: bool = game.arena.has_point(Vector2i(i % COLS, i / COLS))
		_up[i] = move_toward(_up[i], 1.0 if here else 0.0, delta * (1.1 + (i * 7 % 10) * 0.12))
		var rise := 1.0 - pow(1.0 - _up[i], 3.0)
		var hit := _info[i].g > 0.9
		if hit and _was_hit[i] == 0:
			_fall[i] = -3.2 - randf() * 1.2
		_was_hit[i] = int(hit)
		_fall[i] += (-_high[i] * 900.0 - _fall[i] * 16.0) * minf(delta, 0.033)
		_high[i] = clampf(_high[i] + _fall[i] * minf(delta, 0.033), -0.3, 0.3)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY if rise > 0.0 else Basis.from_scale(Vector3.ONE * 0.001), Kit.at(Vector2(i % COLS, i / COLS), -0.25 + _high[i] - (1.0 - rise) * 5.0)))
		many.set_instance_custom_data(i, _info[i])
		many.set_instance_color(i, _extra[i])

func _whole_lane(side: int, lane: int, full: float, way: Vector2i) -> void:
	for n in COLS:
		_lane(Vector2i(n, lane) if side < 2 else Vector2i(lane, n), full, way)

func _lane(c: Vector2i, full: float, way: Vector2i) -> void:
	if not game.arena.has_point(c):
		return
	_mark(c, 3, full)
	_extra[c.y * COLS + c.x].r = way.x * 0.5 + 0.5
	_extra[c.y * COLS + c.x].g = way.y * 0.5 + 0.5
