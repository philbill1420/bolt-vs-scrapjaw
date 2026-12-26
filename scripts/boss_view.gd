extends DrawKit
## Draws Scrapjaw, the giant evil robot. He glows redder and cracks more every stage.

func _shape(points: Array, color: Color, edge := 6.0) -> void:
	var shape := PackedVector2Array(points)
	draw_colored_polygon(shape, color)
	shape.append(shape[0])
	shape.append(shape[1])
	if edge > 0.0:
		draw_polyline(shape, NIGHT.darkened(0.45), edge)

## The same shape on the left (-1) or right (1) side.
func _side(side: int, points: Array) -> Array:
	return points.map(func(p: Vector2) -> Vector2: return Vector2(p.x * side, p.y))

func _draw() -> void:
	var t: float = game.clock
	var mad: float = game.phase / 3.0
	var rage: bool = game.anger > 0.0
	var beaten: bool = game.state == game.State.WIN
	var ouch: float = game.boss_hurt
	var steel := NIGHT.lerp(CREAM, 0.36).lerp(RED, mad * 0.3).lerp(Color.WHITE, ouch * 0.6)
	var dark := steel.darkened(0.38)
	var glow := RED.lerp(AMBER, 0.25 + 0.25 * sin(t * (4.0 + mad * 8.0)))
	if beaten:
		glow = NIGHT.lightened(0.1)
	# smoke from the shoulder pipes
	for i in 8:
		var puff := fmod(t * (0.5 + mad * 0.6) + i / 8.0, 1.0)
		var from := Vector2(576 + (225 if i % 2 == 0 else -225), 118)
		draw_circle(from + Vector2(sin(i * 9.0 + t) * 14.0, -puff * 110.0), 8.0 + puff * 18.0, Color(CREAM.lerp(RED, mad * 0.5), (1.0 - puff) * 0.25))
	# shoulders with spikes, behind the arena
	draw_set_transform(Vector2(576 + sin(t * 0.9) * 8.0, 148 + (16.0 if beaten else 0.0)))
	for side: int in [-1, 1]:
		_shape(_side(side, [Vector2(212, 44), Vector2(212, -34), Vector2(238, -34), Vector2(238, 44)]), dark)
		for i in 3:
			_shape(_side(side, [Vector2(128 + i * 42, 34), Vector2(152 + i * 44, -14 + i * 10), Vector2(166 + i * 42, 38)]), CREAM.darkened(0.25), 5.0)
		_shape(_side(side, [Vector2(40, 40), Vector2(130, 26), Vector2(236, 34), Vector2(286, 92), Vector2(40, 92)]), steel)
		draw_circle(Vector2(side * 196, 64), 13, NIGHT)
		draw_circle(Vector2(side * 196, 64), 8, glow)
	# head
	var at := Vector2(576 + sin(t * (0.9 + mad)) * 24.0, 136 + sin(t * 2.1) * 5.0)
	at += Vector2(sin(t * 70.0), cos(t * 57.0)) * (ouch * 7.0 + (6.0 if rage else 0.0))
	var turn := sin(t * 1.6) * 0.03 + ouch * 0.1
	if beaten:
		at.y += minf(game.end_time * 60.0, 42.0)
		turn = minf(game.end_time * 0.7, 0.4)
	draw_set_transform(at, turn, Vector2.ONE * (1.0 + (0.06 * absf(sin(t * 14.0)) if rage else 0.0)))
	for side: int in [-1, 1]: # horns
		_shape(_side(side, [Vector2(66, -78), Vector2(112, -52), Vector2(158, -70), Vector2(172, -122), Vector2(138, -92), Vector2(104, -92)]), CREAM.darkened(0.12))
	# lower jaw drops open to roar
	var open := 6.0 + (26.0 if rage else 7.0 * absf(sin(t * 3.0)))
	_shape([Vector2(-84, 24), Vector2(84, 24), Vector2(66, 66 + open), Vector2(30, 78 + open), Vector2(-30, 78 + open), Vector2(-66, 66 + open)], dark)
	_shape([Vector2(-66, 20), Vector2(66, 20), Vector2(52, 54 + open), Vector2(-52, 54 + open)], NIGHT.darkened(0.5), 0.0)
	oval(Vector2(0, 38 + open * 0.5), Vector2(40, 8 + open * 0.4), Color(glow, 0.75))
	for i in 5: # bottom teeth
		var x := -42.0 + i * 21.0
		_shape([Vector2(x - 9, 56 + open), Vector2(x, 38 + open), Vector2(x + 9, 56 + open)], CREAM, 3.0)
	# skull plate
	_shape([Vector2(-88, -88), Vector2(-36, -104), Vector2(36, -104), Vector2(88, -88), Vector2(112, -22), Vector2(90, 26), Vector2(-90, 26), Vector2(-112, -22)], steel)
	for i in 6: # top teeth
		var x := -55.0 + i * 22.0
		_shape([Vector2(x - 10, 23), Vector2(x + 10, 23), Vector2(x, 44)], CREAM, 3.0)
	_shape([Vector2(-14, -102), Vector2(14, -102), Vector2(9, -30), Vector2(-9, -30)], dark, 4.0)
	_shape([Vector2(0, -88), Vector2(9, -74), Vector2(0, -58), Vector2(-9, -74)], glow, 4.0)
	for i in 3: # nose grille
		draw_line(Vector2(-16 + i, -8 + i * 9), Vector2(16 - i, -8 + i * 9), NIGHT.darkened(0.4), 4)
	# angry eyes that follow you
	var look := Vector2.ZERO
	if game.state == game.State.FIGHT:
		look = (game.center(game.cell) - at).normalized() * 6.0
	for side: int in [-1, 1]:
		_shape(_side(side, [Vector2(20, -14), Vector2(86, -52), Vector2(90, -22), Vector2(66, -4), Vector2(30, -2)]), NIGHT.darkened(0.6), 5.0)
		if beaten:
			draw_line(Vector2(side * 42, -30), Vector2(side * 72, -10), RED, 6)
			draw_line(Vector2(side * 72, -30), Vector2(side * 42, -10), RED, 6)
		else:
			_shape(_side(side, [Vector2(30, -14), Vector2(80, -42), Vector2(82, -24), Vector2(62, -10), Vector2(34, -8)]), Color.WHITE if ouch > 0.5 else glow, 0.0)
			draw_circle(Vector2(side * 60, -20) + look, 5, Color.WHITE)
		_shape(_side(side, [Vector2(12, -22), Vector2(94, -70), Vector2(98, -52), Vector2(18, -8)]), dark, 4.0)
		for i in int(game.phase): # a new crack every stage
			var crack := Vector2(side * (34 + i * 22), -90 + i * 7)
			draw_polyline(PackedVector2Array([crack, crack + Vector2(side * 7, 10), crack + Vector2(-side * 3, 16), crack + Vector2(side * 6, 27)]), glow, 4)
	draw_set_transform(Vector2.ZERO)
	# claws that hold the edge of the arena
	for side: int in [-1, 1]:
		var tap := absf(sin(t * 4.0 + side)) * 5.0
		var hand := Vector2(576 + side * 330, 236)
		_shape([hand + Vector2(-42, 0), hand + Vector2(-34, -30), hand + Vector2(34, -30), hand + Vector2(42, 0)], steel)
		for i in 4:
			var x := -33.0 + i * 22.0
			_shape([hand + Vector2(x - 10, -8), hand + Vector2(x + 10, -8), hand + Vector2(x, 22 - (tap if i % 2 == 0 else 0.0))], CREAM.darkened(0.1), 4.0)
