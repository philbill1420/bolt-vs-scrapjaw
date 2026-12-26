extends DrawKit
## Draws things that stand on the floor: the robot, the spark and sugar cubes.
## Things lower on the screen are drawn in front.

func _draw() -> void:
	var line: Array = []
	if game.state != game.State.TITLE:
		var row: float = lerpf(game.from_cell.y, game.cell.y, game.hop_t)
		line.append([row, _robot])
	if game.spark.x >= 0:
		line.append([game.spark.y - 0.1, _spark])
	for h: Dictionary in game.hazards:
		if h.kind == "cube" and h.t >= h.warn:
			line.append([(h.lane if h.side < 2 else h.pos) + 0.05, _cube.bind(h)])
	line.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for thing: Array in line:
		thing[1].call()

func _spark() -> void:
	var at: Vector2 = game.center(game.spark)
	var beat := 0.5 + 0.5 * sin(game.clock * 8.0)
	oval(at, Vector2(26, 15) * (0.8 + beat * 0.3), Color(TEAL, 0.6))
	oval(at, Vector2(15, 8), NIGHT)
	var up := at - Vector2(0, 24 + beat * 7)
	bolt(up, 1.75, NIGHT)
	bolt(up, 1.3, TEAL.lightened(0.25))

func _cube(h: Dictionary) -> void:
	var spot := Vector2(h.pos, h.lane) if h.side < 2 else Vector2(h.lane, h.pos)
	var at: Vector2 = game.FLOOR_AT + (spot + Vector2(0.5, 0.5)) * game.TILE
	var bounce := absf(sin(h.pos * 2.2)) * 7.0
	oval(at + Vector2(0, 8), Vector2(27, 11), Color(NIGHT, 0.45))
	at.y -= bounce
	box(Rect2(at + Vector2(-25, -30), Vector2(50, 42)), RED.darkened(0.2), 6, NIGHT, 3)
	box(Rect2(at + Vector2(-25, -36), Vector2(50, 22)), CREAM, 6, NIGHT, 3)
	# grumpy face
	draw_circle(at + Vector2(-9, -4), 4, CREAM)
	draw_circle(at + Vector2(9, -4), 4, CREAM)
	draw_line(at + Vector2(-16, -11), at + Vector2(-4, -7), NIGHT, 4)
	draw_line(at + Vector2(16, -11), at + Vector2(4, -7), NIGHT, 4)

func _robot() -> void:
	var t: float = game.hop_t
	var foot: Vector2 = game.center(game.from_cell).lerp(game.center(game.cell), t) + Vector2(0, 10)
	oval(foot, Vector2(27, 10), Color(NIGHT, 0.4))
	if game.safe > 0.0 and game.state == game.State.FIGHT and fmod(game.clock, 0.16) < 0.06:
		return
	var s: float = Tune.robot_size * 0.5 # 1.0 here = 2 tiles tall
	var jump := sin(t * PI)
	var squash := 1.0 + jump * 0.12 - (0.12 * (1.0 - minf(1.0, absf(game.clock - floorf(game.clock)) * 2.0)) if t >= 1.0 else 0.0)
	var lost: bool = game.state == game.State.LOSE
	var turn: float = (minf(game.end_time * 5.0, 1.45) if lost else (game.cell.x - game.from_cell.x) * jump * 0.14)
	draw_set_transform(foot - Vector2(0, jump * 26.0), turn, Vector2(s / squash, s * squash))
	var f: int = game.facing
	# spring legs
	for side: int in [-1, 1]:
		var zig := PackedVector2Array()
		for i in 6:
			zig.append(Vector2(side * 13 + (6 if i % 2 == 0 else -6), -3 - i * 5))
		draw_polyline(zig, NIGHT, 7)
		draw_polyline(zig, CREAM.darkened(0.25), 3)
		box(Rect2(side * 13 - 11, -6, 22, 9), NIGHT, 4)
	# body, arms, head
	for side: int in [-1, 1]:
		draw_line(Vector2(side * 20, -46), Vector2(side * 32, -36 - jump * 18), NIGHT, 9)
		draw_circle(Vector2(side * 32, -36 - jump * 18), 7, AMBER)
	box(Rect2(-21, -56, 42, 30), TEAL, 9, NIGHT, 4)
	bolt(Vector2(0, -41), 0.7, AMBER)
	draw_line(Vector2(0, -98), Vector2(-f * 5 * jump, -112), NIGHT, 4)
	draw_circle(Vector2(-f * 5 * jump, -113), 6, RED if lost else AMBER)
	box(Rect2(-31, -99, 62, 46), TEAL.lightened(0.18), 14, NIGHT, 4)
	box(Rect2(-24 + f * 2, -91, 48, 29), NIGHT, 9)
	for side: int in [-1, 1]:
		var eye := Vector2(side * 11 + f * 5, -77)
		if lost or game.safe > Tune.safe_time - 0.35:
			draw_line(eye - Vector2(5, 5), eye + Vector2(5, 5), RED, 3)
			draw_line(eye - Vector2(5, -5), eye + Vector2(5, -5), RED, 3)
		elif fmod(game.clock, 3.1) < 0.12:
			draw_line(eye - Vector2(5, 0), eye + Vector2(5, 0), TEAL.lightened(0.5), 3)
		else:
			oval(eye, Vector2(4.5, 7), TEAL.lightened(0.55))
	draw_set_transform(Vector2.ZERO)
