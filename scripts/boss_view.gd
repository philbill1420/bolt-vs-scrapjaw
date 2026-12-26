extends DrawKit
## Draws Scrapjaw, the giant evil robot. He glows redder and cracks more every stage.

## The same shape on the left (-1) or right (1) side.
func _side(side: int, points: Array) -> Array:
	return points.map(func(p: Vector2) -> Vector2: return Vector2(p.x * side, p.y))

# What he is doing right now. 0 = nothing, 1 = about to fire.
var eyes := 0.0
var mouth := 0.0
var roar := 0.0
var push := 0.0
var stare: Dictionary = {}
var fired: Array[Dictionary] = []
var busy := {-1: false, 1: false} # hands that are away from the edge
var knock := {-1: 0.0, 1: 0.0} # hands that bang on the edge to send scrap

## Looks at the attacks that are running and works out how to act.
func _read_moves() -> void:
	eyes = 0.0
	mouth = 0.0
	roar = 0.0
	push = 0.0
	stare = {}
	fired.clear()
	busy = {-1: false, 1: false}
	knock = {-1: 0.0, 1: 0.0}
	for h: Dictionary in game.hazards:
		if h.delay >= 0.0:
			continue
		var full := clampf(h.t / h.warn, 0.0, 1.0)
		var after: float = h.t - h.warn
		match h.by:
			"eyes", "mouth", "roar":
				if after < 0.0:
					set(h.by, maxf(get(h.by), full))
				else:
					fired.append(h)
			"stare":
				stare = h
				eyes = 1.0
			"push":
				push = maxf(push, sin(full * PI * 0.85) if after < 0.0 else 0.0)
			"toss":
				var hand := -1 if h.side == 0 or (h.side > 1 and h.lane < 7) else 1
				knock[hand] = maxf(knock[hand], sin(full * PI))
			"fist":
				busy[h.hand] = true
			"clap":
				busy = {-1: true, 1: true}
			"swipe":
				busy[-1 if h.side == 0 else 1] = true

func _draw() -> void:
	var t: float = game.clock
	var mad: float = game.phase / 3.0
	var rage: bool = game.anger > 0.0
	var beaten: bool = game.state == game.State.WIN
	var ouch: float = game.boss_hurt
	var metal := steel()
	var dark := metal.darkened(0.38)
	var hot := glow()
	_read_moves()
	# smoke from the shoulder pipes
	for i in 8:
		var puff := fmod(t * (0.5 + mad * 0.6) + i / 8.0, 1.0)
		var from := Vector2(576 + (225 if i % 2 == 0 else -225), 118)
		draw_circle(from + Vector2(sin(i * 9.0 + t) * 14.0, -puff * 110.0), 8.0 + puff * 18.0, Color(CREAM.lerp(RED, mad * 0.5), (1.0 - puff) * 0.25))
	# shoulders with spikes, behind the arena
	draw_set_transform(Vector2(576 + sin(t * 0.9) * 8.0, 148 + (16.0 if beaten else 0.0)))
	for side: int in [-1, 1]:
		shape(_side(side, [Vector2(212, 44), Vector2(212, -34), Vector2(238, -34), Vector2(238, 44)]), dark)
		for i in 3:
			shape(_side(side, [Vector2(128 + i * 42, 34), Vector2(152 + i * 44, -14 + i * 10), Vector2(166 + i * 42, 38)]), CREAM.darkened(0.25), 5.0)
		shape(_side(side, [Vector2(40, 40), Vector2(130, 26), Vector2(236, 34), Vector2(286, 92), Vector2(40, 92)]), metal)
		draw_circle(Vector2(side * 196, 64), 13, NIGHT)
		draw_circle(Vector2(side * 196, 64), 8, hot)
	# head
	var at := Vector2(576 + sin(t * (0.9 + mad)) * 24.0, 136 + sin(t * 2.1) * 5.0)
	at += Vector2(sin(t * 70.0), cos(t * 57.0)) * (ouch * 7.0 + (6.0 if rage else 0.0))
	var turn := sin(t * 1.6) * 0.03 + ouch * 0.1
	at.y -= roar * 12.0 - eyes * 4.0
	at += Vector2(sin(t * 61.0), cos(t * 53.0)) * (roar * 4.0 + mouth * 2.5 + eyes * 1.5)
	if busy[-1] != busy[1]: # he leans into a punch
		turn += -0.09 if busy[-1] else 0.09
		at.x += -16.0 if busy[-1] else 16.0
	if beaten:
		at.y += minf(game.end_time * 60.0, 42.0)
		turn = minf(game.end_time * 0.7, 0.4)
	draw_set_transform(at, turn, Vector2.ONE * (1.0 + (0.06 * absf(sin(t * 14.0)) if rage else 0.0)))
	for side: int in [-1, 1]: # horns
		shape(_side(side, [Vector2(66, -78), Vector2(112, -52), Vector2(158, -70), Vector2(172, -122), Vector2(138, -92), Vector2(104, -92)]), CREAM.darkened(0.12))
	# lower jaw drops open to roar
	var open := 6.0 + maxf(maxf(26.0 if rage else 7.0 * absf(sin(t * 3.0)), roar * 30.0), mouth * 20.0)
	shape([Vector2(-84, 24), Vector2(84, 24), Vector2(66, 66 + open), Vector2(30, 78 + open), Vector2(-30, 78 + open), Vector2(-66, 66 + open)], dark)
	shape([Vector2(-66, 20), Vector2(66, 20), Vector2(52, 54 + open), Vector2(-52, 54 + open)], NIGHT.darkened(0.5), 0.0)
	oval(Vector2(0, 38 + open * 0.5), Vector2(40, 8 + open * 0.4), Color(hot, 0.75))
	for i in 5: # bottom teeth
		var x := -42.0 + i * 21.0
		shape([Vector2(x - 9, 56 + open), Vector2(x, 38 + open), Vector2(x + 9, 56 + open)], CREAM, 3.0)
	# skull plate
	shape([Vector2(-88, -88), Vector2(-36, -104), Vector2(36, -104), Vector2(88, -88), Vector2(112, -22), Vector2(90, 26), Vector2(-90, 26), Vector2(-112, -22)], metal)
	for i in 6: # top teeth
		var x := -55.0 + i * 22.0
		shape([Vector2(x - 10, 23), Vector2(x + 10, 23), Vector2(x, 44)], CREAM, 3.0)
	shape([Vector2(-14, -102), Vector2(14, -102), Vector2(9, -30), Vector2(-9, -30)], dark, 4.0)
	shape([Vector2(0, -88), Vector2(9, -74), Vector2(0, -58), Vector2(-9, -74)], hot, 4.0)
	for i in 3: # nose grille
		draw_line(Vector2(-16 + i, -8 + i * 9), Vector2(16 - i, -8 + i * 9), NIGHT.darkened(0.4), 4)
	# angry eyes that follow you
	var look := Vector2.ZERO
	if game.state == game.State.FIGHT:
		look = (game.center(game.cell) - at).normalized() * 6.0
	for side: int in [-1, 1]:
		shape(_side(side, [Vector2(20, -14), Vector2(86, -52), Vector2(90, -22), Vector2(66, -4), Vector2(30, -2)]), NIGHT.darkened(0.6), 5.0)
		if beaten:
			draw_line(Vector2(side * 42, -30), Vector2(side * 72, -10), RED, 6)
			draw_line(Vector2(side * 72, -30), Vector2(side * 42, -10), RED, 6)
		else:
			shape(_side(side, [Vector2(30, -14), Vector2(80, -42), Vector2(82, -24), Vector2(62, -10), Vector2(34, -8)]), Color.WHITE if ouch > 0.5 else hot, 0.0)
			draw_circle(Vector2(side * 60, -20) + look, 5, Color.WHITE)
		shape(_side(side, [Vector2(12, -22), Vector2(94, -70), Vector2(98, -52), Vector2(18, -8)]), dark, 4.0)
		for i in int(game.phase): # a new crack every stage
			var crack := Vector2(side * (34 + i * 22), -90 + i * 7)
			draw_polyline(PackedVector2Array([crack, crack + Vector2(side * 7, 10), crack + Vector2(-side * 3, 16), crack + Vector2(side * 6, 27)]), hot, 4)
	draw_set_transform(Vector2.ZERO)
	_beams(at, hot)
	# claws that hold the edge of the arena
	for side: int in [-1, 1]:
		if busy[side]:
			continue
		var tap := absf(sin(t * 4.0 + side)) * 5.0
		var lift: float = push * 58.0 + knock[side] * 26.0 + (30.0 * absf(sin(t * 12.0)) if rage else 0.0)
		var hand := Vector2(576 + side * 330, 236 - lift)
		if lift > 4.0: # forearm
			draw_line(Vector2(576 + side * 262, 210), hand + Vector2(0, -18), NIGHT.darkened(0.45), 34)
			draw_line(Vector2(576 + side * 262, 210), hand + Vector2(0, -18), dark, 23)
		shape([hand + Vector2(-42, 0), hand + Vector2(-34, -30), hand + Vector2(34, -30), hand + Vector2(42, 0)], metal)
		for i in 4:
			var x := -33.0 + i * 22.0
			shape([hand + Vector2(x - 10, -8), hand + Vector2(x + 10, -8), hand + Vector2(x, 22 - (tap if i % 2 == 0 else 0.0))], CREAM.darkened(0.1), 4.0)

## Glowing power before a shot, and the laser beams when it fires.
func _beams(at: Vector2, hot: Color) -> void:
	var eye_spots := [at + Vector2(-60, -24), at + Vector2(60, -24)]
	var lips := at + Vector2(0, 46)
	if eyes > 0.0:
		for spot: Vector2 in eye_spots:
			draw_circle(spot, 10.0 + eyes * 20.0, Color(hot, 0.35))
			draw_circle(spot, 4.0 + eyes * 10.0, Color(CREAM, 0.9))
	var power := maxf(mouth, roar * 1.5)
	if power > 0.0:
		draw_circle(lips, power * 30.0, Color(hot, 0.4))
		draw_circle(lips, power * 18.0, AMBER)
		draw_circle(lips, power * 9.0, Color.WHITE)
		for i in 8: # power being sucked in
			var far := 1.0 - fmod(game.clock * 2.5 + i / 8.0, 1.0)
			draw_circle(lips + Vector2.from_angle(i * 2.4) * far * 90.0, 4.0, Color(AMBER, 1.0 - far))
	for h in fired:
		if h.t - h.warn > Tune.hit_time + Tune.fade_time:
			continue
		if h.by == "mouth":
			_beam(lips, game.center(h.center), 26.0)
		else:
			var keys: Array = h.cells.keys()
			for i in 6:
				var spot: Vector2i = keys[(i * 2 + 1) * keys.size() / 12]
				_beam(lips if h.by == "roar" else eye_spots[int(spot.x > 7)], game.center(spot), 11.0)
	if not stare.is_empty():
		var goal: Vector2 = game.FLOOR_AT + (stare.pos + Vector2(0.5, 0.5)) * game.TILE
		for spot: Vector2 in eye_spots:
			if stare.t < stare.warn:
				draw_line(spot, goal, Color(RED, 0.6), 3.0)
			else:
				_beam(spot, goal, 10.0 + 3.0 * sin(game.clock * 50.0))

func _beam(from: Vector2, to: Vector2, wide: float) -> void:
	draw_line(from, to, Color(RED, 0.8), wide)
	draw_line(from, to, AMBER, wide * 0.6)
	draw_line(from, to, Color.WHITE, wide * 0.25)
