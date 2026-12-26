extends DrawKit
## Draws Baron Boil, the giant furious teapot. He gets redder every phase.

func _draw() -> void:
	var t: float = game.clock
	var mad: float = game.phase / 3.0
	var rage: bool = game.anger > 0.0
	var beaten: bool = game.state == game.State.WIN
	var ouch: float = game.boss_hurt
	var at := Vector2(576 + sin(t * (0.9 + mad)) * 26.0, 148 + sin(t * 2.1) * 6.0)
	at += Vector2(sin(t * 70.0), cos(t * 57.0)) * (ouch * 7.0 + (6.0 if rage else 0.0))
	var turn := sin(t * 1.6) * 0.04 + ouch * 0.12
	if beaten:
		at.y += minf(game.end_time * 70.0, 60.0)
		turn = minf(game.end_time * 0.8, 0.5)
	var pot := CREAM.lerp(RED, 0.18 + mad * 0.6).lerp(Color.WHITE, ouch * 0.7)
	var trim := AMBER.lerp(Color.WHITE, ouch * 0.7)
	# steam
	if not beaten:
		for i in 7:
			var puff := fmod(t * (0.6 + mad * 0.5) + i / 7.0, 1.0)
			var from := at + Vector2(168, -52) if i % 2 == 0 else at + Vector2(0, -112)
			draw_circle(from + Vector2(sin(i * 9.0 + t) * 16.0 + puff * 26.0, -puff * 90.0), 7.0 + puff * 17.0, Color(CREAM, (1.0 - puff) * 0.35))
	draw_set_transform(at, turn, Vector2.ONE * (1.0 + (0.08 * absf(sin(t * 14.0)) if rage else 0.0)))
	# handle and spout
	draw_arc(Vector2(-128, -4), 48, PI * 0.45, PI * 1.6, 28, NIGHT, 30)
	draw_arc(Vector2(-128, -4), 48, PI * 0.45, PI * 1.6, 28, trim, 18)
	draw_colored_polygon(PackedVector2Array([Vector2(96, 48), Vector2(150, 6), Vector2(152, -58), Vector2(190, -58), Vector2(182, 24), Vector2(110, 80)]), NIGHT)
	draw_colored_polygon(PackedVector2Array([Vector2(98, 38), Vector2(158, 6), Vector2(160, -50), Vector2(182, -50), Vector2(174, 20), Vector2(108, 68)]), pot.darkened(0.12))
	box(Rect2(145, -68, 52, 16), trim, 7, NIGHT, 4)
	# body and lid
	oval(Vector2(0, 8), Vector2(138, 96), NIGHT)
	oval(Vector2(0, 8), Vector2(131, 89), pot)
	oval(Vector2(-52, -34), Vector2(34, 15), Color(Color.WHITE, 0.35), -0.5)
	var lift := absf(sin(t * 18.0)) * (3.0 + mad * 5.0) if not beaten else 0.0
	draw_circle(Vector2(0, -108 - lift), 16, NIGHT)
	draw_circle(Vector2(0, -108 - lift), 11, trim)
	oval(Vector2(0, -82 - lift), Vector2(74, 21), NIGHT)
	oval(Vector2(0, -83 - lift), Vector2(68, 15), trim)
	# face: he always watches you
	var look := Vector2.ZERO
	if game.state == game.State.FIGHT:
		look = (game.center(game.cell) - at).normalized() * 8.0
	for side: int in [-1, 1]:
		var eye := Vector2(side * 42, -8)
		if beaten or ouch > 0.5:
			draw_line(eye - Vector2(14, 12), eye + Vector2(14, 12), NIGHT, 7)
			draw_line(eye - Vector2(14, -12), eye + Vector2(14, -12), NIGHT, 7)
		else:
			oval(eye, Vector2(25, 23), NIGHT)
			oval(eye, Vector2(20, 18), Color.WHITE)
			draw_circle(eye + look, 9, NIGHT)
			draw_circle(eye + look, 4, RED)
			draw_line(eye + Vector2(side * 28, -34), eye + Vector2(-side * 22, -14 + mad * 5), NIGHT, 12)
	draw_arc(Vector2(42, -8), 28, 0, TAU, 30, AMBER, 4) # monocle
	var open := 9.0 + (18.0 if rage else 5.0 * absf(sin(t * 5.0)))
	oval(Vector2(0, 56), Vector2(28, open), NIGHT)
	oval(Vector2(0, 56 + open * 0.4), Vector2(16, open * 0.45), RED)
	for side: int in [-1, 1]: # moustache
		draw_colored_polygon(PackedVector2Array([Vector2(0, 28), Vector2(side * 32, 24), Vector2(side * 66, 40), Vector2(side * 82, 18), Vector2(side * 74, 54), Vector2(side * 34, 52), Vector2(0, 42)]), NIGHT)
	draw_set_transform(Vector2.ZERO)
