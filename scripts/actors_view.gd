extends DrawKit
## Draws things that stand on the floor: the robot, the spark, scrap blocks
## and Scrapjaw's hands when they attack.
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
		elif h.kind == "palm" and h.delay < 0.0:
			line.append([h.top + h.rows - 0.6, _palm.bind(h)])
		elif h.kind == "tiles" and h.by == "fist" and h.delay < 0.0:
			line.append([99.0 if h.t < h.warn else h.center.y + 1.2, _fist.bind(h)])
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

## The crushing fist: it flies over you, winds up, slams down, and lifts off again.
func _fist(h: Dictionary) -> void:
	var u: float = h.t / h.warn
	var after: float = h.t - h.warn
	var ground: Vector2 = game.center(h.center) + Vector2(0, 62)
	var home := Vector2(576 + h.hand * 330, 236)
	var over := ground - Vector2(0, 165)
	var at: Vector2
	var s := 1.0
	if u < 0.5: # fly over
		var go := smoothstep(0.0, 1.0, u / 0.5)
		at = home.lerp(over, go)
		s = lerpf(0.42, 0.62, go)
	elif u < 0.82: # wind up, shaking
		var wind := (u - 0.5) / 0.32
		at = over - Vector2(sin(game.clock * 70.0) * 3.0, wind * 34.0)
		s = lerpf(0.62, 0.7, wind)
	elif u < 1.0: # slam!
		var fall := pow((u - 0.82) / 0.18, 2.0)
		at = (over - Vector2(0, 34)).lerp(ground, fall)
		s = lerpf(0.7, 1.0, fall)
	else: # lift off
		var up := clampf((after - Tune.hit_time) / 0.26, 0.0, 1.0)
		at = ground.lerp(home, up * up)
		s = lerpf(1.0, 0.42, up)
	if u < 1.0: # its shadow shows where it lands
		oval(game.center(h.center), Vector2(95, 62) * (0.35 + 0.65 * u), Color(NIGHT.darkened(0.5), 0.35))
	var metal := steel()
	var dark := metal.darkened(0.38)
	var edge := NIGHT.darkened(0.45)
	# arm
	var elbow := Vector2(576 + h.hand * 250, 205)
	var wrist := at - Vector2(0, 118 * s)
	draw_line(elbow, wrist, edge, 46 * s + 6)
	draw_line(elbow, wrist, dark, 46 * s - 4)
	for i in 5:
		draw_circle(elbow.lerp(wrist, (i + 0.5) / 5.0), 15 * s, edge)
		draw_circle(elbow.lerp(wrist, (i + 0.5) / 5.0), 10 * s, metal)
	# fist
	draw_set_transform(at, 0.0, Vector2(s, s))
	shape([Vector2(-58, -136), Vector2(58, -136), Vector2(66, -104), Vector2(-66, -104)], dark)
	shape([Vector2(-78, -110), Vector2(78, -110), Vector2(98, -60), Vector2(94, -14), Vector2(-94, -14), Vector2(-98, -60)], metal)
	for i in 4: # curled fingers with spiked knuckles
		var x := -69.0 + i * 46.0
		box(Rect2(x - 21, -62, 42, 62), metal.lightened(0.1), 10, edge, 5)
		shape([Vector2(x - 12, -60), Vector2(x + 12, -60), Vector2(x, -86)], CREAM, 4.0)
		draw_line(Vector2(x - 12, -26), Vector2(x + 12, -26), edge, 4)
	draw_circle(Vector2(0, -98), 11, edge)
	draw_circle(Vector2(0, -98), 7, glow())
	draw_set_transform(Vector2.ZERO)

## A giant open hand that rushes in from the side.
func _palm(h: Dictionary) -> void:
	var way := 1.0 if h.side == 0 else -1.0
	var tall: float = h.rows * game.TILE.y
	var full: float = clampf(h.t / h.warn, 0.0, 1.0)
	var x: float = game.FLOOR_AT.x + (h.pos + 0.5) * game.TILE.x
	if full < 1.0: # pulls back before it rushes in
		x -= way * (full * 34.0 + sin(game.clock * 60.0) * 3.0 - 30.0)
	var mid: float = game.FLOOR_AT.y + h.top * game.TILE.y + tall / 2.0
	var metal := steel()
	var dark := metal.darkened(0.38)
	var edge := NIGHT.darkened(0.45)
	var far := 1500.0
	oval(Vector2(x, mid + tall / 2.0), Vector2(70, 12), Color(edge, 0.4))
	draw_line(Vector2(x - way * 70, mid), Vector2(x - way * far, mid), edge, tall * 0.42 + 8)
	draw_line(Vector2(x - way * 70, mid), Vector2(x - way * far, mid), dark, tall * 0.42 - 4)
	for i in 14: # arm rivets
		draw_circle(Vector2(x - way * (120 + i * 70), mid), 9, edge)
		draw_circle(Vector2(x - way * (120 + i * 70), mid), 5, glow())
	shape([Vector2(x - way * 92, mid - tall * 0.3), Vector2(x - way * 40, mid - tall * 0.48), Vector2(x, mid - tall * 0.44), Vector2(x, mid + tall * 0.44), Vector2(x - way * 40, mid + tall * 0.48), Vector2(x - way * 92, mid + tall * 0.3)], metal)
	for i in 4: # claws
		var y := mid + (i - 1.5) * tall * 0.235
		var w := tall * 0.095
		shape([Vector2(x - way * 26, y - w), Vector2(x + way * 12, y - w), Vector2(x + way * 12, y + w), Vector2(x - way * 26, y + w)], metal.lightened(0.1), 5.0)
		shape([Vector2(x + way * 12, y - w), Vector2(x + way * 44, y), Vector2(x + way * 12, y + w)], CREAM, 5.0)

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
