extends DrawKit
## Draws things that stand on the floor: the robot, the spark and scrap blocks.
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
	box(Rect2(at + Vector2(-25, -30), Vector2(50, 42)), RED.darkened(0.3), 5, NIGHT.darkened(0.4), 3)
	box(Rect2(at + Vector2(-25, -36), Vector2(50, 22)), CREAM.lerp(RED, 0.45), 5, NIGHT.darkened(0.4), 3)
	for x: int in [-17, 17]: # bolts on the lid
		draw_circle(at + Vector2(x, -25), 3, NIGHT)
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
	var line := NIGHT.darkened(0.4)
	# hero cape, blowing behind him
	var wind := sin(game.clock * 6.0) * 4.0
	var back := -f * (14.0 + jump * 26.0)
	var cape := PackedVector2Array([Vector2(-20, -60), Vector2(20, -60), Vector2(38 + back + wind, -10 - jump * 12), Vector2(back, -3 - jump * 16), Vector2(-38 + back - wind, -10 - jump * 12)])
	draw_colored_polygon(cape, RED)
	cape.append(cape[0])
	draw_polyline(cape, line, 4)
	# rocket boots
	for side: int in [-1, 1]:
		if jump > 0.1:
			draw_colored_polygon(PackedVector2Array([Vector2(side * 12 - 7, 2), Vector2(side * 12 + 7, 2), Vector2(side * 12, 8 + jump * 20)]), AMBER)
		draw_line(Vector2(side * 9, -30), Vector2(side * 12, -10), line, 13)
		draw_line(Vector2(side * 9, -30), Vector2(side * 12, -10), CREAM.darkened(0.15), 6)
		box(Rect2(side * 12 - 11, -16, 22, 19), TEAL, 5, line, 3)
	# strong arms with fists
	for side: int in [-1, 1]:
		var fist := Vector2(side * 35, -33 - jump * 22)
		draw_line(Vector2(side * 27, -52), fist, line, 14)
		draw_line(Vector2(side * 27, -52), fist, CREAM.darkened(0.15), 7)
		draw_circle(fist, 9, line)
		draw_circle(fist, 6, TEAL.lightened(0.2))
	# wide chest, belt and emblem
	var chest := PackedVector2Array([Vector2(-28, -61), Vector2(28, -61), Vector2(16, -27), Vector2(-16, -27)])
	draw_colored_polygon(chest, TEAL)
	draw_colored_polygon(PackedVector2Array([Vector2(-17, -58), Vector2(17, -58), Vector2(0, -34)]), CREAM)
	chest.append(chest[0])
	draw_polyline(chest, line, 4)
	box(Rect2(-16, -31, 32, 7), AMBER, 2, line, 2)
	bolt(Vector2(0, -49), 0.75, RED)
	for side: int in [-1, 1]: # shoulder armour
		oval(Vector2(side * 28, -58), Vector2(14, 11), line)
		oval(Vector2(side * 28, -58), Vector2(10, 7), AMBER)
	# helmet with a golden crest
	for side: int in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([Vector2(side * 22, -78), Vector2(side * 38, -102), Vector2(side * 27, -70)]), AMBER)
	draw_colored_polygon(PackedVector2Array([Vector2(f * 14, -97), Vector2(f * 6, -112), Vector2(-f * 12, -120), Vector2(-f * 34, -118), Vector2(-f * 17, -96)]), AMBER)
	box(Rect2(-25, -101, 50, 41), TEAL.lightened(0.12), 13, line, 4)
	box(Rect2(-14 + f * 3, -71, 28, 9), CREAM, 4)
	box(Rect2(-20 + f * 3, -90, 40, 19), line, 6)
	for side: int in [-1, 1]:
		var eye := Vector2(side * 9 + f * 5, -80)
		if lost or game.safe > Tune.safe_time - 0.35:
			draw_line(eye - Vector2(4, 4), eye + Vector2(4, 4), RED, 3)
			draw_line(eye - Vector2(4, -4), eye + Vector2(4, -4), RED, 3)
		else: # brave, narrowed eyes
			draw_colored_polygon(PackedVector2Array([eye + Vector2(side * 7, -5), eye + Vector2(side * 6, 4), eye + Vector2(-side * 6, 4), eye + Vector2(-side * 6, 0)]), TEAL.lightened(0.7))
	draw_set_transform(Vector2.ZERO)
