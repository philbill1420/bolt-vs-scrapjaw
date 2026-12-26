extends DrawKit
## Draws the room, the steel arena floor, and the amber and red warning tiles.

func _draw() -> void:
	var wall := NIGHT.lerp(RED, 0.05 + game.phase * 0.05)
	draw_rect(Rect2(-900, -700, 2952, 2048), wall)
	for i in 24: # wall panels
		draw_rect(Rect2(-600 + i * 100, -700, 50, 2048), wall.lightened(0.035))
	var size: Vector2 = Vector2(game.COLS, game.ROWS) * game.TILE
	var arena := Rect2(game.FLOOR_AT, size)
	box(Rect2(arena.position + Vector2(-16, 8), arena.size + Vector2(32, 22)), NIGHT.darkened(0.45), 16)
	box(arena.grow(12), NIGHT.lerp(CREAM, 0.5), 14)
	for x: int in game.COLS:
		for y: int in game.ROWS:
			var even := (x + y) % 2 == 0
			draw_rect(_tile(Vector2i(x, y)), NIGHT.lerp(CREAM, 0.30 if even else 0.23))
			draw_circle(_tile(Vector2i(x, y)).position + Vector2(7, 7), 2.0, NIGHT.lerp(CREAM, 0.45)) # rivet
	for h: Dictionary in game.hazards:
		if h.delay >= 0.0:
			continue
		if h.kind == "tiles":
			_warn_tiles(h)
		elif h.kind == "cube":
			_warn_lane(h)
	if game.state == game.State.FIGHT: # the only tile that can be hit
		var here := _tile(game.cell).grow(-3)
		draw_rect(here, Color(TEAL, 0.45))
		draw_rect(here, TEAL.lightened(0.3), false, 4.0)

func _tile(c: Vector2i) -> Rect2:
	return Rect2(game.FLOOR_AT + Vector2(c) * game.TILE, game.TILE)

func _warn_tiles(h: Dictionary) -> void:
	var full: float = clampf(h.t / h.warn, 0.0, 1.0)
	var after: float = h.t - h.warn
	for c: Vector2i in h.cells:
		var r := _tile(c)
		if after < 0.0:
			draw_rect(r.grow(-1), Color(AMBER, 0.45))
			var grow := r.size * full
			draw_rect(Rect2(r.get_center() - grow / 2.0, grow), Color(AMBER.lerp(RED, full * 0.55), 0.85))
			draw_rect(r.grow(-2), Color(RED, 0.8), false, 2.0)
		else:
			var fade := 1.0 - clampf((after - Tune.hit_time) / Tune.fade_time, 0.0, 1.0)
			draw_rect(r, Color(RED, fade))
			draw_rect(r.grow(-9), Color(CREAM, fade * 0.85)) # white-hot middle

func _warn_lane(h: Dictionary) -> void:
	if h.t > h.warn:
		return
	var full: float = clampf(h.t / h.warn, 0.0, 1.0)
	var across: bool = h.side < 2
	var lane: Rect2
	if across:
		lane = Rect2(game.FLOOR_AT + Vector2(0, h.lane * game.TILE.y), Vector2(game.COLS * game.TILE.x, game.TILE.y))
	else:
		lane = Rect2(game.FLOOR_AT + Vector2(h.lane * game.TILE.x, 0), Vector2(game.TILE.x, game.ROWS * game.TILE.y))
	draw_rect(lane.grow(-5), Color(AMBER, 0.2 + 0.35 * full))
	# arrow that shows where the cube comes from
	var way: Vector2 = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP][h.side]
	var edge := lane.get_center() - way * (lane.size / 2.0) + way * (20.0 + 6.0 * sin(game.clock * 20.0))
	var side := way.orthogonal() * 13.0
	draw_colored_polygon(PackedVector2Array([edge + way * 18.0, edge + side, edge - side]), RED)
