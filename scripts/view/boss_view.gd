extends Node3D
## Scrapjaw: a giant evil robot. This builds him and acts out his attacks.

const HOME := Vector3(0, -1.5, -7.2)
var game
var body := Node3D.new()
var head := Node3D.new()
var jaw := Node3D.new()
var core := Node3D.new()
var arms := {}
var _pads := {}
var _eyes: Array[Node3D] = []
var _hot: StandardMaterial3D ## Everything on him that glows.
var _eye_paint: StandardMaterial3D
var _core_light := OmniLight3D.new()
var _mouth_light := OmniLight3D.new()
var _lean := Spring.new(Vector3.ZERO, 1.3, 0.55)
var _bob := Spring.new(HOME, 1.1, 0.6)
var _nod := Spring.new(Vector3.ZERO, 1.9, 0.42)
var _open := Spring.new(Vector3.ZERO, 3.4, 0.5)
var _was_hurt := 0.0
var _power := 1.0
var _smoke := 0.0
var pods := {} ## Missile launchers behind his shoulders.
var _aim_pods := 0.0
var _spin := 0.0
var racks := {} ## Bomb racks at his sides.
var _gear := {} ## Every extra part, by the move it belongs to.
var _grown := {} ## A spring for each move: 0 = part hidden, 1 = part out.
var _blades: Array[Node3D] = []
var _big_gear: Node3D
var _tick := 0.0

# What he is doing now. 0 = nothing, 1 = about to fire.
var eyes := 0.0
var mouth := 0.0
var roar := 0.0
var push := 0.0
var knock := {-1: 0.0, 1: 0.0}
var stare: Dictionary = {}
var fired: Array[Dictionary] = []
var job := {-1: {}, 1: {}} ## The attack each arm is busy with.

func _ready() -> void:
	game = owner
	var steel := Kit.metal(Color("5b5d69"), 0.42, 0.8)
	var dark := Kit.metal(Color("2b2a33"), 0.5, 0.75)
	var paint := Kit.metal(Color("8c1f1a"), 0.4, 0.45)
	var chrome := Kit.metal(Color("c9c2b4"), 0.22, 0.95)
	_hot = Kit.light(Color(1.0, 0.24, 0.06), 2.6)
	_eye_paint = Kit.light(Color(1.0, 0.16, 0.05), 4.0)
	add_child(body)
	_build_body(steel, dark, paint, chrome)
	_build_head(steel, dark, paint, chrome)
	for s: int in [-1, 1]:
		var arm := RobotArm.new()
		add_child(arm)
		arm.build(s, steel, dark, paint, chrome, _hot)
		arms[s] = arm
	_build_gear(steel, dark, paint, chrome)

func _build_body(steel: Material, dark: Material, paint: Material, chrome: Material) -> void:
	Kit.part(body, Kit.plate([Vector2(-3.0, 3.6), Vector2(3.0, 3.6), Vector2(3.6, 2.6), Vector2(2.2, -1.5), Vector2(-2.2, -1.5), Vector2(-3.6, 2.6)], 2.4, 0.25), dark)
	for s: int in [-1, 1]:
		# chest plates
		Kit.part(body, Kit.plate([Vector2(s * 0.35, 3.3), Vector2(s * 3.0, 3.35), Vector2(s * 3.3, 2.5), Vector2(s * 2.2, 1.0), Vector2(s * 1.0, 1.0)], 0.7, 0.14), paint, Vector3(0, 0, 1.25), Vector3(-6, s * 7, 0))
		Kit.part(body, Kit.plate([Vector2(s * 1.15, 0.75), Vector2(s * 2.1, 0.75), Vector2(s * 1.8, -1.2), Vector2(s * 0.9, -1.2)], 0.5, 0.1), steel, Vector3(0, 0, 1.2))
		for i in 3:
			Kit.part(body, Kit.block(Vector3(0.95, 0.09, 0.1), 0.03), _hot, Vector3(s * 2.2, 2.6 - i * 0.32, 1.72), Vector3(0, s * 7, s * 8))
		# shoulder armour on a joint, so it can shrug
		var pad := Kit.joint(body, Vector3(s * 4.0, 2.9, 0.1))
		_pads[s] = pad
		Kit.part(pad, Kit.ball(1.05), dark)
		Kit.part(pad, Kit.block(Vector3(2.5, 1.0, 2.7), 0.4), paint, Vector3(s * 0.15, 0.62, 0), Vector3(0, 0, -s * 16))
		Kit.part(pad, Kit.block(Vector3(2.7, 0.3, 2.9), 0.12), chrome, Vector3(s * 0.05, 0.2, 0), Vector3(0, 0, -s * 16))
		for i in 3:
			Kit.part(pad, Kit.rod(0.0, 0.3, 1.25 - i * 0.12, 14), chrome, Vector3(s * (-0.55 + i * 0.75), 1.5 - i * 0.22, 0.35), Vector3(12, 0, -s * (4 + i * 17)))
		# exhaust pipes
		for i in 2:
			Kit.part(body, Kit.tube([Vector3(s * (1.7 + i * 0.75), 2.6, -1.0), Vector3(s * (1.8 + i * 0.8), 4.2, -1.5), Vector3(s * (2.1 + i * 0.95), 5.4 - i * 0.5, -1.6)], [0.27, 0.27, 0.31]), chrome)
	# glowing heart
	body.add_child(core)
	core.position = Vector3(0, 1.75, 1.5)
	Kit.part(core, Kit.rod(0.72, 0.85, 0.5, 8), chrome, Vector3.ZERO, Vector3(90, 22.5, 0))
	Kit.part(core, Kit.rod(0.5, 0.5, 0.6, 24), _hot, Vector3.ZERO, Vector3(90, 0, 0))
	for i in 3:
		Kit.part(core, Kit.block(Vector3(1.05, 0.11, 0.12), 0.03), dark, Vector3(0, 0, 0.32), Vector3(0, 0, i * 60))
	core.add_child(_core_light)
	_core_light.position.z = 1.4
	_core_light.light_color = Color(1.0, 0.3, 0.1)
	_core_light.omni_range = 6.0
	Kit.part(body, Kit.rod(0.75, 0.95, 1.3), dark, Vector3(0, 3.8, 0.1))

## Parts that come out of his body at the checkpoints, one kind for each new move.
func _build_gear(steel: Material, dark: Material, paint: Material, chrome: Material) -> void:
	for s: int in [-1, 1]:
		# missile launcher, folds up when he uses it
		var pod := Kit.joint(body, Vector3(s * 3.9, 3.6, -1.1))
		pods[s] = pod
		_add("missiles", pod)
		Kit.part(pod, Kit.rod(0.2, 0.2, 1.6), chrome, Vector3(0, -0.7, 0))
		Kit.part(pod, Kit.block(Vector3(1.7, 1.15, 1.7), 0.14), dark, Vector3(0, 0.55, 0))
		Kit.part(pod, Kit.block(Vector3(1.8, 0.25, 1.8), 0.08), paint, Vector3(0, 0.75, 0))
		for i in 4:
			var hole := Vector3((i % 2 - 0.5) * 0.75, 1.12, (i / 2 - 0.5) * 0.75)
			Kit.part(pod, Kit.rod(0.29, 0.29, 0.12), chrome, hole)
			Kit.part(pod, Kit.rod(0.0, 0.2, 0.34, 12), _hot, hole + Vector3(0, 0.12, 0))
		# buzz saws on the outside of his shoulders
		var arm_ := Kit.joint(_pads[s], Vector3(s * 1.1, 0.9, 1.35))
		_add("saws", arm_)
		Kit.part(arm_, Kit.rod(0.16, 0.16, 1.0), chrome, Vector3(0, 0, -0.4), Vector3(90, 0, 0))
		var disc := Kit.joint(arm_, Vector3(0, 0, 0.15))
		_blades.append(disc)
		Kit.part(disc, Kit.rod(0.85, 0.85, 0.12, 28), chrome, Vector3.ZERO, Vector3(90, 0, 0))
		for i in 12:
			var a := TAU * i / 12.0
			Kit.part(disc, Kit.plate([Vector2(-0.2, -0.1), Vector2(0.22, -0.1), Vector2(0.18, 0.32)], 0.1, 0.01), chrome, Vector3(cos(a), sin(a), 0) * 0.87, Vector3(0, 0, rad_to_deg(a) - 90.0))
		Kit.part(disc, Kit.rod(0.26, 0.26, 0.24, 6), _hot, Vector3.ZERO, Vector3(90, 0, 0))
		# laser cannons next to his eyes
		var gun := Kit.joint(head, Vector3(s * 1.62, 0.5, 0.75))
		_add("chase", gun)
		Kit.part(gun, Kit.block(Vector3(0.5, 0.5, 0.9), 0.12), dark)
		Kit.part(gun, Kit.rod(0.2, 0.26, 0.9), chrome, Vector3(0, 0, 0.6), Vector3(90, 0, 0))
		Kit.part(gun, Kit.ball(0.19), _eye_paint, Vector3(0, 0, 1.05))
		# bomb racks on his chest
		var rack := Kit.joint(body, Vector3(s * 1.75, 0.35, 1.75))
		racks[s] = rack
		_add("bombs", rack)
		Kit.part(rack, Kit.block(Vector3(1.5, 0.25, 0.9), 0.08), dark, Vector3(0, -0.4, 0))
		Kit.part(rack, Kit.block(Vector3(1.5, 0.12, 0.12), 0.04), chrome, Vector3(0, 0.1, 0.42))
		for i in 2:
			var at := Vector3((i - 0.5) * 0.74, 0.05, 0.05)
			Kit.part(rack, Kit.ball(0.36), dark, at)
			Kit.part(rack, Kit.rod(0.375, 0.375, 0.1, 24), _hot, at)
		_add("swipe", arms[s].add_blades(chrome, _hot))
		_add("cracks", arms[s].add_hammer(steel, _hot))
		# last stage: glowing power wings
		var wing := Kit.joint(body, Vector3(s * 1.3, 2.8, -1.5))
		_add("halves", wing)
		for i in 4:
			var turn := Vector3(0, 0, -s * (14.0 + i * 21.0))
			var blade := Kit.joint(wing)
			blade.rotation_degrees = turn
			var tall := 5.4 - i * 0.55
			Kit.part(blade, Kit.plate([Vector2(-0.3, 1.0), Vector2(0.3, 1.0), Vector2(0.38, tall - 1.0), Vector2(0, tall), Vector2(-0.38, tall - 1.0)], 0.22, 0.05), dark)
			Kit.part(blade, Kit.block(Vector3(0.18, tall - 2.2, 0.3), 0.05), _hot, Vector3(0, tall / 2.0 + 0.1, 0))

	# a giant gear on his back, he throws copies of it as barriers
	var back := Kit.joint(body, Vector3(0, 4.9, -1.7))
	_add("barrier", back)
	_big_gear = Kit.joint(back)
	Kit.part(_big_gear, Kit.rod(2.0, 2.0, 0.4, 40), steel, Vector3.ZERO, Vector3(90, 0, 0))
	Kit.part(_big_gear, Kit.rod(1.55, 1.55, 0.46, 40), dark, Vector3.ZERO, Vector3(90, 0, 0))
	for i in 14:
		var a := TAU * i / 14.0
		Kit.part(_big_gear, Kit.block(Vector3(0.5, 0.55, 0.4), 0.07), steel, Vector3(cos(a), sin(a), 0) * 2.12, Vector3(0, 0, rad_to_deg(a) - 90.0))

	# a hot copper ring inside it, for the gears that crush
	var ring := Kit.joint(_big_gear)
	_add("crushers", ring)
	var copper := Kit.metal(Color("b5611c"), 0.3, 0.9)
	Kit.part(ring, Kit.rod(1.3, 1.3, 0.56, 30), copper, Vector3.ZERO, Vector3(90, 0, 0))
	for i in 7:
		var a := TAU * i / 7.0
		Kit.part(ring, Kit.rod(0.0, 0.3, 1.3, 12), _hot, Vector3(cos(a), sin(a), 0) * 2.75, Vector3(0, 0, rad_to_deg(a) - 90.0))

func _add(move: String, part: Node3D) -> void:
	if not _gear.has(move):
		_gear[move] = []
		_grown[move] = Spring.new(Vector3.ZERO, 2.4, 0.42)
	_gear[move].append(part)

## New parts burst out of him at a checkpoint. They fold away when a new run starts.
func _grow_gear(delta: float) -> void:
	for move: String in _gear:
		var on: bool = game.attacks.has(move)
		var spring: Spring = _grown[move]
		# wait a moment, so you are looking at him when it happens
		if on and game.anger > 1.7:
			on = false
		if on and spring.pos.x < 0.02 and spring.speed.x < 0.1:
			for part: Node3D in _gear[move]:
				if game.state == game.State.FIGHT:
					game.fx.burst(part.global_position, Color(1.0, 0.65, 0.25), 24, 1.0)
					game.fx.puff(part.global_position, Vector3(0, 1.5, 1), 2.0, 0.8, Color(0.7, 0.66, 0.64, 0.5))
			if game.state == game.State.FIGHT:
				Sfx.play("slam", 1.35)
				_bob.kick(Vector3(0, -2.5, 0))
		var size := maxf(0.001, spring.follow(Vector3.ONE * float(on), delta).x)
		for part: Node3D in _gear[move]:
			part.visible = size > 0.02
			part.scale = Vector3.ONE * size
	_big_gear.rotation.z += delta * (0.5 + 6.0 * push)
	for b in _blades:
		b.rotation.z -= delta * (4.0 + 22.0 * _spin)

func _build_head(steel: Material, dark: Material, paint: Material, chrome: Material) -> void:
	body.add_child(head)
	head.position = Vector3(0, 4.55, 0.7)
	Kit.part(head, Kit.block(Vector3(2.7, 1.65, 2.3), 0.5), steel, Vector3(0, 0.55, 0))
	Kit.part(head, Kit.plate([Vector2(-0.55, 0.75), Vector2(0.55, 0.75), Vector2(0.8, 0.1), Vector2(0.28, -0.85), Vector2(-0.28, -0.85), Vector2(-0.8, 0.1)], 0.4, 0.1), paint, Vector3(0, 0.95, 1.08), Vector3(-14, 0, 0))
	Kit.part(head, Kit.plate([Vector2(0, 0.3), Vector2(0.17, 0), Vector2(0, -0.34), Vector2(-0.17, 0)], 0.16, 0.04), _hot, Vector3(0, 1.12, 1.3), Vector3(-14, 0, 0))
	Kit.part(head, Kit.block(Vector3(2.1, 0.75, 1.6), 0.2), dark, Vector3(0, -0.15, 0.35)) # dark inside
	for s: int in [-1, 1]:
		# brow, eye, cheek
		Kit.part(head, Kit.block(Vector3(1.35, 0.36, 0.62), 0.11), steel, Vector3(s * 0.74, 0.74, 1.14), Vector3(-6, s * 10, s * 25))
		var e := Kit.part(head, Kit.plate([Vector2(s * -0.42, -0.14), Vector2(s * 0.42, 0.22), Vector2(s * 0.44, -0.02), Vector2(s * 0.2, -0.2), Vector2(s * -0.3, -0.24)], 0.18, 0.04), _eye_paint, Vector3(s * 0.72, 0.44, 1.2), Vector3(-6, s * 10, 0))
		_eyes.append(e)
		Kit.part(head, Kit.plate([Vector2(s * 0.75, 0.3), Vector2(s * 1.45, 0.65), Vector2(s * 1.5, -0.5), Vector2(s * 1.05, -0.95), Vector2(s * 0.72, -0.3)], 0.55, 0.1), steel, Vector3(0, 0, 0.85), Vector3(0, s * 14, 0))
		Kit.part(head, Kit.block(Vector3(0.4, 1.0, 1.3), 0.14), paint, Vector3(s * 1.42, 0.3, -0.1))
		# horns
		Kit.part(head, Kit.tube([Vector3(s * 1.0, 1.0, 0.1), Vector3(s * 1.95, 1.15, 0.2), Vector3(s * 2.6, 1.75, 0.45), Vector3(s * 2.65, 2.75, 0.75)], [0.42, 0.36, 0.23, 0.02]), chrome)
		Kit.part(head, Kit.rod(0.5, 0.55, 0.35), dark, Vector3(s * 1.28, 1.02, 0.12), Vector3(0, 0, -s * 80))
	for i in 3: # nose slits
		Kit.part(head, Kit.block(Vector3(0.36 - i * 0.05, 0.07, 0.1), 0.02), dark, Vector3(0, 0.1 - i * 0.14, 1.33))
	for i in 6: # top teeth
		var x := -0.75 + i * 0.3
		Kit.part(head, Kit.rod(0.15, 0.0, 0.5 if i in [0, 5] else 0.36, 8), chrome, Vector3(x, -0.45, 1.22 - absf(x) * 0.15), Vector3(-8, 0, 0))
	Kit.part(head, Kit.block(Vector3(1.9, 0.26, 0.4), 0.1), steel, Vector3(0, -0.24, 1.12))
	# jaw
	head.add_child(jaw)
	jaw.position = Vector3(0, -0.35, -0.2)
	Kit.part(jaw, Kit.plate([Vector2(-1.15, 0.3), Vector2(1.15, 0.3), Vector2(0.95, -0.35), Vector2(0.45, -0.68), Vector2(-0.45, -0.68), Vector2(-0.95, -0.35)], 1.0, 0.14), steel, Vector3(0, -0.42, 0.85))
	Kit.part(jaw, Kit.block(Vector3(0.7, 0.5, 0.4), 0.12), paint, Vector3(0, -0.72, 1.3))
	Kit.part(jaw, Kit.block(Vector3(1.6, 0.1, 1.0), 0.04), _hot, Vector3(0, -0.12, 0.7))
	for i in 5:
		var x := -0.72 + i * 0.36
		Kit.part(jaw, Kit.rod(0.0, 0.16, 0.44, 8), chrome, Vector3(x, 0.06, 1.24 - absf(x) * 0.12), Vector3(8, 0, 0))
	head.add_child(_mouth_light)
	_mouth_light.position = Vector3(0, -1.0, 2.8)
	_mouth_light.light_color = Color(1.0, 0.45, 0.12)
	_mouth_light.omni_range = 9.0

func _read_moves() -> void:
	eyes = 0.0
	mouth = 0.0
	roar = 0.0
	push = 0.0
	_aim_pods = 0.0
	_spin = 0.0
	knock = {-1: 0.0, 1: 0.0}
	stare = {}
	fired.clear()
	job = {-1: {}, 1: {}}
	for h: Dictionary in game.hazards:
		if h.delay >= 0.0:
			continue
		var full := clampf(h.t / h.warn, 0.0, 1.0)
		match h.by:
			"pound":
				if h.t < h.warn:
					knock[h.hand] = maxf(knock[h.hand], full)
			"mouth", "roar":
				if h.t < h.warn:
					set(h.by, maxf(get(h.by), full))
				else:
					fired.append(h)
			"stare":
				stare = h
				eyes = 1.0
			"push":
				if h.t < h.warn:
					push = maxf(push, full)
			"crack", "drop":
				if h.t < h.warn:
					push = maxf(push, full)
			"missile":
				if h.t < h.warn:
					_aim_pods = 1.0
			"fire":
				if h.t < h.warn:
					mouth = maxf(mouth, full * 0.8)
			"gear":
				if h.t < h.warn:
					knock[h.hand] = maxf(knock[h.hand], full)
			"saw":
				_spin = 1.0
				var s := -1 if h.side == 0 or (h.side > 1 and h.lane < 7) else 1
				if h.t < h.warn:
					knock[s] = maxf(knock[s], full)
			"fist":
				# finish a punch before the same hand starts the next one
				if job[h.hand].is_empty() or job[h.hand].t > job[h.hand].warn + 0.12:
					job[h.hand] = h
			"clap", "swipe":
				job[-1 if h.side == 0 else 1] = h

var _side_step := 0.0
var _lunge := 0.0

## Moves the whole body towards a place that one hand must reach.
func _go_near(s: int, place: Vector3, how_much: float) -> void:
	_side_step += (place.x - s * 3.4) * how_much
	_lunge = maxf(_lunge, clampf((place.z + 4.5) / 6.0, 0.0, 1.3) * minf(how_much * 2.0, 1.0))
	_bob.hz = 2.6
	_lean.hz = 2.4

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	delta = minf(delta, 0.05)
	_read_moves()
	var t: float = game.clock
	var mad: float = float(game.phase) / game.last_stage()
	var rage: bool = game.anger > 0.0
	var beaten: bool = game.state == game.State.WIN
	var dying: float = game.end_time if beaten else 0.0
	_power = lerpf(_power, 0.0 if dying > 1.2 else 1.0, Kit.ease_to(3.0, delta))

	_side_step = 0.0
	_lunge = 0.0
	_bob.hz = 1.1
	_lean.hz = 1.3
	# --- body: breathes, leans into punches, rocks back when zapped ---
	var lean := Vector3(sin(t * 1.5) * 0.02, sin(t * 0.7) * 0.05, sin(t * 0.9) * 0.02)
	var spot := HOME + Vector3(sin(t * 0.7) * 0.25, sin(t * 1.5) * 0.12, 0)
	for s: int in [-1, 1]:
		var h: Dictionary = job[s]
		if h.is_empty():
			continue
		var full := clampf(h.t / h.warn, 0.0, 1.0)
		if h.by == "fist":
			var hitting: bool = h.t > h.warn - 0.16
			lean += Vector3(0.22, -s * 0.24, -s * 0.05) if hitting else Vector3(-0.16, s * 0.24, s * 0.10) * full
			spot += Vector3(0, -0.2, 0.5) if hitting else Vector3(0, 0.35, 0.0) * full
			_go_near(s, Kit.at(h.center), smoothstep(0.0, 0.5, full))
		elif h.by == "swipe":
			lean.y += (0.22 if s < 0 else -0.22) * (1.0 if full >= 1.0 else -0.6)
			_go_near(s, Kit.at(Vector2(h.pos, 3.0)), full)
			_bob.hz = 6.0 # his whole body goes with the arm
		else:
			# both hands: stand between them
			_go_near(s, Kit.at(Vector2(h.pos, h.top + 1.0)) + Vector3(s * 3.4, 0, 0), 0.5)
			_bob.hz = 5.0 if full >= 1.0 else 2.6
	if push > 0.0:
		lean.x += -0.2 * push
		spot.y += 0.5 * push
	if roar > 0.0:
		lean.x += -0.26 * roar
		spot += Vector3(0, 0.25 * roar, -0.3 * roar)
	if rage:
		lean.x -= 0.16
		spot.y += 0.25
	if game.boss_hurt > _was_hurt + 0.3 and not beaten:
		_lean.kick(Vector3(-1.5, randf_range(-1, 1), randf_range(-0.8, 0.8)))
		_nod.kick(Vector3(-5.5, randf_range(-3, 3), randf_range(-3, 3)))
		_bob.kick(Vector3(0, 0.8, -3.0))
		_open.kick(Vector3(7, 0, 0))
	_was_hurt = game.boss_hurt
	if beaten:
		lean = Vector3(0.42, 0.1, 0.16) * minf(1.0, dying) + Vector3(sin(t * 40.0), 0, cos(t * 37.0)) * 0.03 * _power
		spot = HOME + Vector3(0.3, -1.9 * smoothstep(0.5, 2.0, dying), 0.3)
		_blow_up(delta)
	# slide sideways and bend forward, so the arms do not have to stretch
	spot += Vector3(clampf(_side_step, -8.5, 8.5), -0.3 * _lunge, 2.3 * _lunge)
	lean.x += 0.42 * _lunge
	body.position = _bob.follow(spot, delta)
	body.rotation = _lean.follow(lean, delta)

	# --- head: watches you, a little late ---
	var target := head.global_position.direction_to(Kit.at(game.cell, 0.6))
	var nod := Vector3(-0.30 + sin(t * 1.5 + 0.8) * 0.03, clampf(target.x * 0.75, -0.55, 0.55), sin(t * 0.8) * 0.03)
	nod -= Vector3(lean.x * 0.5, lean.y * 0.5, 0)
	nod.x += mouth * -0.12 + roar * -0.12 + (0.0 if stare.is_empty() else 0.16)
	if rage:
		nod += Vector3(-0.2 + sin(t * 31.0) * 0.05, sin(t * 9.0) * 0.18, sin(t * 27.0) * 0.05)
	if not fired.is_empty():
		nod.x += 0.32
	if beaten:
		nod = Vector3(0.5, 0.2, 0.35) * minf(1.0, dying * 0.8)
	head.rotation = _nod.follow(nod, delta)
	var open := 0.05 + 0.05 * absf(sin(t * 1.5)) + mouth * 0.42 + roar * 0.8 + (0.75 if rage else 0.0)
	for h in fired:
		open = maxf(open, 0.75)
	if beaten:
		open = 0.6
	jaw.rotation.x = clampf(_open.follow(Vector3(open, 0, 0), delta).x, 0.0, 0.95)

	# --- glow ---
	var pulse := 0.75 + 0.25 * sin(t * (2.0 + mad * 5.0))
	_hot.emission_energy_multiplier = (1.5 + mad * 2.0 + (2.5 if rage else 0.0)) * pulse * _power
	_hot.emission = Color(1.0, 0.24, 0.06).lerp(Color(0.5, 1.0, 0.95), game.boss_hurt)
	_eye_paint.emission_energy_multiplier = (2.6 + eyes * 7.0 + (3.0 if rage else 0.0)) * (_power if not beaten else _power * float(sin(t * 50.0) > 0.0))
	_eye_paint.emission = Color(1.0, 0.16, 0.05).lerp(Color(1.0, 0.7, 0.35), eyes * 0.8)
	_core_light.light_energy = (1.0 + mad * 1.5) * pulse * _power + game.boss_hurt * 5.0
	_mouth_light.light_energy = lerpf(_mouth_light.light_energy, (mouth * 1.8 + roar * 2.4 + (3.0 if rage else 0.0) + (4.0 if not fired.is_empty() else 0.0)) * _power, Kit.ease_to(20.0, delta))
	for s: int in [-1, 1]:
		pods[s].position.y = lerpf(pods[s].position.y, 3.1 + 1.0 * _aim_pods, Kit.ease_to(9.0, delta))
	_grow_gear(delta)
	_smoke_pipes(delta, mad + (1.5 if rage else 0.0))
	for s: int in [-1, 1]:
		_act(s, delta, rage, beaten)
	if not beaten:
		_shoot(delta)

## Decides where one hand goes.
func _act(s: int, delta: float, rage: bool, beaten: bool) -> void:
	var arm: RobotArm = arms[s]
	var t: float = game.clock
	var shoulder: Vector3 = _pads[s].global_position
	var h: Dictionary = job[s]
	var up := 0.0
	# resting: the hand grips the edge of the arena, fingers over it
	var goal := Vector3(game.grip_x(s), 0.72 + 0.04 * sin(t * 1.5 + s), -4.75)
	var face := Basis.from_euler(Vector3(-1.45, s * 0.12, 0))
	var grip := 0.38 + 0.12 * maxf(0.0, sin(t * 2.3 + s * 1.4))
	var speed := 2.1
	var exact := false
	var elbow := Vector3.INF
	if beaten:
		goal = Vector3(s * 6.2, -0.1, -4.4)
		grip = 0.15
		speed = 1.0
	elif h.is_empty():
		# bang on the edge: lift, then slam
		var bang: float = maxf(push, knock[s])
		if bang > 0.0:
			up = sin(minf(bang / 0.8, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.86, 1.0, bang))
			goal.y += up * 3.4
			goal.z -= up * 0.8
			face = Basis.from_euler(Vector3(lerpf(-1.45, -0.7, up), s * 0.12, 0))
			grip = 0.85
			speed = 5.0
		if rage: # beats his chest edge in anger
			var beat := absf(sin(t * 8.0 + (0.0 if s > 0 else 1.6)))
			goal += Vector3(0, beat * 2.8, -0.4)
			grip = 1.0
			speed = 6.0
	elif h.by == "fist":
		var ground := Kit.at(h.center, 0.95) + Vector3(0, 0, 0.6)
		var left: float = h.warn - h.t
		face = Basis.from_euler(Vector3(0.12, s * 0.12, 0))
		if left > 0.13: # rise over you, then wind up
			var wind := smoothstep(0.35, 1.0, h.t / (h.warn - 0.13))
			goal = ground + Vector3(s * (2.6 - wind * 2.4), 3.3 + wind * 1.6, -1.6 - wind * 0.2)
			face = Basis.from_euler(Vector3(-0.15 - wind * 0.45, s * 0.12, s * wind * 0.15))
			goal += Vector3(sin(t * 55.0), cos(t * 61.0), 0) * 0.05 * wind
			grip = smoothstep(0.1, 0.5, h.t / h.warn)
			speed = 3.6
			arm.set_meta("from", arm.move.pos)
		elif left > 0.0: # slam! starts slow, ends very fast
			var fall := pow(1.0 - left / 0.13, 2.2)
			goal = (arm.get_meta("from", goal) as Vector3).lerp(ground, fall)
			grip = 1.0
			speed = 9.0
			exact = true
		elif left > -0.12: # stuck in the floor for a moment
			goal = ground - Vector3(0, 0.12, 0)
			grip = 1.0
			speed = 9.0
			exact = true
		else:
			goal = ground + Vector3(0, 2.2, -0.8)
			grip = 0.8
			speed = 2.4
	elif h.by == "clap":
		var mid: float = h.top + 1.0
		var way := 1.0 if s < 0 else -1.0
		face = Basis.from_euler(Vector3(0, -way * PI / 2.0, 0))
		grip = 0.06
		if h.t < h.warn:
			var wind: float = h.t / h.warn
			goal = Kit.at(Vector2(h.pos - way * (0.4 + wind * 1.1), mid), 2.1 + sin(wind * PI) * 0.8)
			face = face * Basis.from_euler(Vector3(-0.3 * wind, 0, 0))
			speed = 3.0
		else:
			goal = Kit.at(Vector2(h.pos - way * 0.15, mid), 1.75)
			speed = 9.0
			exact = true
	elif h.by == "swipe":
		var way := 1.0 if s < 0 else -1.0
		# hand on its edge, arm straight back, so the whole arm sweeps the floor
		face = Basis(Vector3(0, way, 0), Vector3(0, 0, -1), Vector3(-way, 0, 0))
		grip = 0.1
		var x: float = h.pos if h.t >= h.warn else h.pos - way * (0.3 + 1.2 * h.t / h.warn)
		goal = Kit.at(Vector2(x, h.rows - 2.2), 1.0 + (1.2 * sin(h.t / h.warn * PI) if h.t < h.warn else 0.0))
		elbow = Kit.at(Vector2(x, h.rows - 6.6), 1.9)
		speed = 3.2 if h.t < h.warn else 9.0
		exact = h.t >= h.warn
		if exact and randf() < delta * 60.0:
			game.fx.burst(Kit.at(Vector2(x, randf() * h.rows), 0.1), Color(1.0, 0.65, 0.25), 2, 0.7)
	arm.reach(shoulder, goal, face, grip, speed, delta, exact, elbow)
	if arm.loose: # rocket hand!
		var tail: Vector3 = arm.hand.transform * Vector3(0, 2.0, 0)
		game.fx.burst(tail, Color(1.0, 0.6, 0.2), 1, 0.5)
		if randf() < delta * 40.0:
			game.fx.puff(tail, Vector3(0, 0.8, 0), 0.9, 0.45, Color(0.45, 0.42, 0.42, 0.4))
	_pads[s].rotation.z = lerpf(_pads[s].rotation.z, s * clampf((arm.move.pos.y - 1.0) * 0.09, -0.1, 0.45), Kit.ease_to(8.0, delta))

func _shoot(delta: float) -> void:
	var spots: Array[Vector3] = [_eyes[0].to_global(Vector3(0, 0, 0.2)), _eyes[1].to_global(Vector3(0, 0, 0.2))]
	var lips := head.to_global(Vector3(0, -0.55, 1.5))
	var red := Color(1.0, 0.2, 0.05)
	var charge := maxf(mouth, roar)
	_tick += delta
	if charge > 0.0: # power gathers in the mouth
		if _tick > 0.02:
			_tick = 0.0
			var from := lips + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(0.2, 1)).normalized() * 1.8
			game.fx.bits.append({at = from, speed = (lips - from) * 5.0 + Vector3(0, 2, 0), color = Color(1.0, 0.6, 0.2), left = 0.18, size = 0.05})
		game.fx.beam(lips + Vector3(0, -0.12, 0), lips + Vector3(0, 0.12, 0), charge * (0.9 + 0.15 * sin(game.clock * 60.0)), red)
	for h in fired:
		if h.t - h.warn > Tune.hit_time + Tune.fade_time:
			continue
		if h.by == "mouth":
			game.fx.beam(lips, Kit.at(h.center, 0.05), 0.85, red)
	if not stare.is_empty():
		var goal := Kit.at(stare.pos, 0.05)
		var on: bool = stare.t >= stare.warn
		for spot in spots:
			game.fx.beam(spot, goal, 0.3 + 0.06 * sin(game.clock * 70.0) if on else 0.05, red)
		game.fx.beam(goal, goal + Vector3(0, 0.12, 0), 1.7 if on else 0.6 + 1.1 * stare.t / stare.warn, red)
		if on and randf() < delta * 40.0:
			game.fx.burst(goal, Color(1.0, 0.7, 0.3), 2, 0.8)
			game.fx.puff(goal, Vector3(0, 2, 0), 0.7, 0.6, Color(0.4, 0.36, 0.36, 0.35))

func _smoke_pipes(delta: float, heat: float) -> void:
	_smoke += delta * (5.0 + heat * 9.0) * _power
	while _smoke > 1.0:
		_smoke -= 1.0
		var s := -1 if randf() < 0.5 else 1
		game.fx.puff(body.to_global(Vector3(s * 2.55, 5.2, -1.6)), Vector3(s * 0.4, randf_range(1.8, 3.2), 0.2), randf_range(0.8, 1.4), randf_range(0.9, 1.5), Color(0.36, 0.33, 0.37, 0.34).lerp(Color(0.6, 0.2, 0.1, 0.4), clampf(heat * 0.3, 0, 0.6)))

func _blow_up(delta: float) -> void:
	if game.end_time < 2.6 and randf() < delta * 9.0:
		var spot := body.to_global(Vector3(randf_range(-3.5, 3.5), randf_range(0.5, 5.5), 1.6))
		game.fx.burst(spot, Color(1.0, 0.6, 0.2), 16, 1.2)
		game.fx.flash(spot + Vector3(0, 0, 1), Color(1.0, 0.6, 0.3), 7.0)
		for i in 3:
			game.fx.puff(spot, Vector3(randf_range(-1, 1), 2, 1), 1.8, 1.0, Color(0.3, 0.27, 0.28, 0.6))
