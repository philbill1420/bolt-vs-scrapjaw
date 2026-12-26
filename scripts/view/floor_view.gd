extends Node3D
## The steel floor. Tiles light up as warnings and bounce when something hits them.

var game
var _tiles := MultiMeshInstance3D.new()
var _info: Array[Color] = []
var _extra: Array[Color] = []
var _high: PackedFloat32Array
var _fall: PackedFloat32Array
var _was_hit: PackedByteArray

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
	many.instance_count = 120
	_tiles.multimesh = many
	add_child(_tiles)
	_info.resize(120)
	_extra.resize(120)
	_high.resize(120)
	_fall.resize(120)
	_was_hit.resize(120)
	# frame around the arena, with small lamps
	var dark := Kit.metal(Color("2a2b35"), 0.5)
	var trim := Kit.metal(Color("6d6a72"), 0.35, 0.9)
	for side: int in [-1, 1]:
		Kit.part(self, Kit.block(Vector3(16.2, 0.9, 0.5), 0.1), trim, Vector3(0, -0.36, side * 4.3))
		Kit.part(self, Kit.block(Vector3(0.5, 0.9, 9.1), 0.1), trim, Vector3(side * 7.85, -0.36, 0))
		for i in 8:
			Kit.part(self, Kit.block(Vector3(0.5, 0.08, 0.1), 0.03), Kit.light(Kit.AMBER, 1.2), Vector3(-7 + i * 2, 0.1, side * 4.3))
	Kit.part(self, Kit.block(Vector3(16, 3, 8.9), 0.3), dark, Vector3(0, -2.0, 0))

func _mark(c: Vector2i, slot: int, value: float) -> void:
	if c.x < 0 or c.y < 0 or c.x > 14 or c.y > 7:
		return
	var i := c.y * 15 + c.x
	_info[i][slot] = maxf(_info[i][slot], value)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	for i in 120:
		_info[i] = Color(0, 0, 0, 0)
		_extra[i] = Color(0.5, 0.5, float((i % 15 + i / 15) % 2))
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
					for n in (15 if h.side < 2 else 8):
						_lane(Vector2i(n, h.lane) if h.side < 2 else Vector2i(h.lane, n), full, way)
			"palm":
				var left: bool = h.side == 0
				for x in 15:
					if (left and x > h.pos - 0.3 and x <= h.stop + 0.6) or (not left and x < h.pos + 0.3 and x >= h.stop - 0.6):
						for y in h.rows:
							_lane(Vector2i(x, h.top + y), full, Vector2i.RIGHT if left else Vector2i.LEFT)
	if game.state == game.State.FIGHT:
		_mark(game.cell, 2, 1.0)
	var many := _tiles.multimesh
	for i in 120:
		var hit := _info[i].g > 0.9
		if hit and _was_hit[i] == 0:
			_fall[i] = -3.2 - randf() * 1.2
		_was_hit[i] = int(hit)
		_fall[i] += (-_high[i] * 900.0 - _fall[i] * 16.0) * minf(delta, 0.033)
		_high[i] = clampf(_high[i] + _fall[i] * minf(delta, 0.033), -0.3, 0.3)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Kit.at(Vector2(i % 15, i / 15), -0.25 + _high[i])))
		many.set_instance_custom_data(i, _info[i])
		many.set_instance_color(i, _extra[i])

func _lane(c: Vector2i, full: float, way: Vector2i) -> void:
	_mark(c, 3, full)
	_extra[c.y * 15 + c.x].r = way.x * 0.5 + 0.5
	_extra[c.y * 15 + c.x].g = way.y * 0.5 + 0.5
