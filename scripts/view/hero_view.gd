extends Node3D
## Bolt, the hero. Runs on springs, so hops, landings and hits have weight.

var game
var hips := Node3D.new()
var chest := Node3D.new()
var head := Node3D.new()
var arms: Array = [] ## [shoulder, elbow] for left and right.
var legs: Array = [] ## [hip, knee] for left and right.
var _from := Vector3.ZERO
var _last := Vector2i(-99, -99)
var _t := 1.0
var _step := 1.0
var _yaw := 0.3
var _quiet := 0.0
var _squash := Spring.new(Vector3.ZERO, 5.0, 0.42)
var _tilt := Spring.new(Vector3.ZERO, 3.6, 0.5)
var _punch := 0.0
var _zaps := 0
var _hearts := 3
var _visor: StandardMaterial3D
var _cape: Array[Vector3] = []
var _cape_old: Array[Vector3] = []
var _cape_ready := false
var _cloth := MeshInstance3D.new()
var _cloth_mesh := ImmediateMesh.new()
const ROWS := 7
const LINK := 0.2

func _ready() -> void:
	game = owner
	var teal := Kit.metal(Color("1fa394"), 0.32, 0.55)
	var white := Kit.metal(Color("e9e2d2"), 0.35, 0.3)
	var dark := Kit.metal(Color("23242e"), 0.5, 0.7)
	var gold := Kit.metal(Color("f0a21c"), 0.25, 0.85)
	_visor = Kit.light(Color(0.35, 1.0, 0.95), 2.2)
	add_child(hips)
	hips.position.y = 0.86
	Kit.part(hips, Kit.block(Vector3(0.42, 0.24, 0.3), 0.09), dark)
	Kit.part(hips, Kit.block(Vector3(0.46, 0.1, 0.34), 0.04), gold, Vector3(0, 0.12, 0))
	hips.add_child(chest)
	chest.position.y = 0.14
	Kit.part(chest, Kit.block(Vector3(0.38, 0.3, 0.28), 0.1), dark, Vector3(0, 0.14, 0))
	Kit.part(chest, Kit.block(Vector3(0.8, 0.46, 0.46), 0.17), teal, Vector3(0, 0.46, 0))
	Kit.part(chest, Kit.plate([Vector2(-0.3, 0.2), Vector2(0.3, 0.2), Vector2(0.2, -0.12), Vector2(0, -0.26), Vector2(-0.2, -0.12)], 0.14, 0.04), white, Vector3(0, 0.48, 0.21))
	Kit.part(chest, Kit.plate([Vector2(0.05, 0.16), Vector2(-0.1, -0.02), Vector2(0.02, -0.02)], 0.06, 0.012), _visor, Vector3(0, 0.49, 0.29))
	Kit.part(chest, Kit.plate([Vector2(-0.05, -0.17), Vector2(0.1, 0.02), Vector2(-0.02, 0.02)], 0.06, 0.012), _visor, Vector3(0, 0.49, 0.29))
	for s: int in [-1, 1]:
		# legs
		var hip := Kit.joint(hips, Vector3(s * 0.16, -0.08, 0))
		Kit.part(hip, Kit.block(Vector3(0.2, 0.42, 0.22), 0.08), white, Vector3(0, -0.18, 0))
		var knee := Kit.joint(hip, Vector3(0, -0.38, 0))
		Kit.part(knee, Kit.ball(0.11), gold, Vector3(0, 0, 0.05))
		Kit.part(knee, Kit.block(Vector3(0.25, 0.34, 0.27), 0.09), teal, Vector3(0, -0.2, 0))
		Kit.part(knee, Kit.block(Vector3(0.27, 0.15, 0.44), 0.07), teal, Vector3(0, -0.34, 0.07))
		Kit.part(knee, Kit.block(Vector3(0.29, 0.05, 0.46), 0.02), dark, Vector3(0, -0.41, 0.07))
		legs.append([hip, knee])
		# arms
		var shoulder := Kit.joint(chest, Vector3(s * 0.47, 0.56, 0))
		Kit.part(shoulder, Kit.ball(0.15), dark)
		Kit.part(shoulder, Kit.block(Vector3(0.34, 0.24, 0.42), 0.11), gold, Vector3(s * 0.05, 0.1, 0), Vector3(0, 0, -s * 18))
		Kit.part(shoulder, Kit.block(Vector3(0.16, 0.32, 0.18), 0.07), white, Vector3(s * 0.03, -0.18, 0))
		var elbow := Kit.joint(shoulder, Vector3(s * 0.04, -0.34, 0))
		Kit.part(elbow, Kit.ball(0.1), dark)
		Kit.part(elbow, Kit.block(Vector3(0.26, 0.34, 0.28), 0.09), teal, Vector3(0, -0.2, 0))
		Kit.part(elbow, Kit.block(Vector3(0.28, 0.06, 0.3), 0.02), gold, Vector3(0, -0.3, 0))
		Kit.part(elbow, Kit.block(Vector3(0.22, 0.2, 0.24), 0.08), dark, Vector3(0, -0.43, 0))
		arms.append([shoulder, elbow])
	# head
	chest.add_child(head)
	head.position.y = 0.72
	Kit.part(head, Kit.rod(0.1, 0.13, 0.16), dark, Vector3(0, 0.02, 0))
	Kit.part(head, Kit.block(Vector3(0.46, 0.46, 0.48), 0.18), teal, Vector3(0, 0.3, 0))
	Kit.part(head, Kit.block(Vector3(0.4, 0.2, 0.12), 0.06), dark, Vector3(0, 0.33, 0.21))
	for s: int in [-1, 1]:
		Kit.part(head, Kit.plate([Vector2(s * 0.03, -0.035), Vector2(s * 0.03, 0.02), Vector2(s * 0.165, 0.065), Vector2(s * 0.165, -0.035)], 0.05, 0.01), _visor, Vector3(0, 0.33, 0.27))
		Kit.part(head, Kit.plate([Vector2(0, -0.12), Vector2(0.14, -0.04), Vector2(-0.12, 0.36), Vector2(-0.1, 0.02)], 0.06, 0.02), gold, Vector3(s * 0.25, 0.34, 0.0), Vector3(0, 90, -s * 10))
	Kit.part(head, Kit.block(Vector3(0.28, 0.14, 0.12), 0.05), white, Vector3(0, 0.15, 0.2))
	Kit.part(head, Kit.plate([Vector2(0.24, 0.0), Vector2(0.16, 0.2), Vector2(-0.12, 0.3), Vector2(-0.4, 0.24), Vector2(-0.22, 0.0)], 0.1, 0.03), gold, Vector3(0, 0.47, 0), Vector3(0, -90, 0))
	# cape
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("b3261a")
	red.roughness = 0.85
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cloth.mesh = _cloth_mesh
	_cloth.material_override = red
	_cloth.top_level = true
	_cloth.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 20, 40))
	add_child(_cloth)
	for i in ROWS * 2:
		_cape.append(Vector3.ZERO)
		_cape_old.append(Vector3.ZERO)
	scale = Vector3.ONE * Tune.robot_size * 0.5

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	delta = minf(delta, 0.05)
	var lost: bool = game.state == game.State.LOSE
	var won: bool = game.state == game.State.WIN
	var t: float = game.clock
	# a new hop starts from wherever he is now, so fast hops flow together
	if game.cell != _last:
		var far := (Vector2(game.cell - _last)).length()
		_from = position if far < 2.0 else Kit.at(game.cell)
		_t = 0.0 if far < 2.0 else 1.0
		var way: Vector2i = game.cell - _last
		_last = game.cell
		if _t == 0.0:
			_step = -_step
			_quiet = 0.0
			_yaw = lerp_angle(_yaw, atan2(way.x, way.y) * (0.82 if way.y >= 0 else 0.9), 1.0)
			_squash.kick(Vector3(0, 2.6, 0))
			_tilt.kick(Vector3(way.y, 0, -way.x) * 3.2)
			game.fx.puff(position + Vector3(0, 0.1, 0), Vector3(-way.x, 0.3, -way.y) * 1.2, 0.5, 0.3, Color(0.6, 0.57, 0.55, 0.4))
	var was := _t
	_t = minf(1.0, _t + delta / 0.17)
	var go := 1.0 - pow(1.0 - _t, 2.4)
	var air := sin(_t * PI)
	position = _from.lerp(Kit.at(game.cell), go) + Vector3(0, air * 0.55, 0)
	if game.bump_t < 1.0: # rams a barrier with his shoulder
		position += Vector3(game.bump.x, 0.25, game.bump.y) * sin(game.bump_t * PI) * 0.5
		_yaw = atan2(game.bump.x, game.bump.y)
		_quiet = 0.0
	if was < 1.0 and _t >= 1.0:
		_squash.kick(Vector3(0, -4.0, 0))
		for s: int in [-1, 1]:
			game.fx.puff(position + Vector3(s * 0.3, 0.1, 0.1), Vector3(s * 1.4, 0.3, 0), 0.4, 0.28, Color(0.6, 0.57, 0.55, 0.35))
	_quiet += delta
	if _quiet > 0.6 and not lost: # stands turned a little to you
		_yaw = lerp_angle(_yaw, 0.35 * game.facing, Kit.ease_to(4.0, delta))
	rotation.y = lerp_angle(rotation.y, _yaw, Kit.ease_to(22.0, delta))

	if game.hearts < _hearts:
		_tilt.kick(Vector3(-7, 0, randf_range(-5, 5)))
		_squash.kick(Vector3(0, -5, 0))
	_hearts = game.hearts
	if game.total_zaps > _zaps:
		_punch = 1.0
	_zaps = game.total_zaps
	_punch = maxf(0.0, _punch - delta * 2.6)

	var give := _squash.follow(Vector3.ZERO, delta).y
	var big: float = Tune.robot_size * 0.5
	scale = Vector3(1.0 - give * 0.5, 1.0 + give, 1.0 - give * 0.5).clamp(Vector3.ONE * 0.6, Vector3.ONE * 1.4) * big
	var tilt := _tilt.follow(Vector3.ZERO, delta)
	var fall := 0.0
	if lost: # falls on his back
		fall = -1.45 * ease(clampf(game.end_time / 0.5, 0, 1), 2.4)
		position.y += 0.18 * smoothstep(0.3, 0.5, game.end_time)
	var jump := 0.0
	if won:
		jump = absf(sin(t * 5.0)) * clampf(1.6 - game.end_time * 0.5, 0.0, 1.0)
		position.y += jump * 0.7
	# world tilt turned into his own direction
	var own := Basis(Vector3.UP, -rotation.y) * tilt
	rotation.x = clampf(own.x, -0.6, 0.6) + fall
	rotation.z = clampf(own.z, -0.6, 0.6)

	# --- pose ---
	var breath := sin(t * 2.6)
	var crouch := (1.0 - air) * 0.16 if _quiet < 0.25 else 0.10 + breath * 0.012
	hips.position.y = 0.86 - crouch * 0.55 + air * 0.04
	chest.rotation = Vector3(0.12 + air * 0.22 + breath * 0.015 - _punch * 0.25, -_step * air * 0.3, 0)
	head.rotation = Vector3(-0.22 - air * 0.12, _step * air * 0.2 + sin(t * 0.9) * 0.05, 0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var lead := s * _step # one leg in front, like a running jump
		var hip: Node3D = legs[i][0]
		var knee: Node3D = legs[i][1]
		var bend := crouch * 3.2
		hip.rotation = Vector3(-bend * 0.5 - air * (0.75 if lead > 0.0 else -0.5), 0, s * 0.09)
		knee.rotation.x = bend + air * (0.95 if lead > 0.0 else 0.8)
		var shoulder: Node3D = arms[i][0]
		var elbow: Node3D = arms[i][1]
		var swing := Vector3(0.1 + air * (0.9 if lead > 0.0 else -1.0) + breath * 0.03, 0, s * (0.26 + air * 0.2))
		var fold := -0.65 - air * 0.6
		if won or (s > 0.0 and _punch > 0.0): # fist up!
			var raise := 1.0 if won else smoothstep(0.0, 0.35, _punch)
			swing = swing.lerp(Vector3(-2.9, 0, s * 0.2), raise)
			fold = lerpf(fold, -0.15, raise)
		if lost:
			swing = Vector3(-0.4, 0, s * 1.2)
			fold = -0.3
		shoulder.rotation = shoulder.rotation.lerp(swing, Kit.ease_to(26.0, delta))
		elbow.rotation.x = lerpf(elbow.rotation.x, fold, Kit.ease_to(26.0, delta))
	# blink while he cannot be hit, eyes off when he lost
	visible = lost or won or game.safe <= 0.0 or fmod(t, 0.14) > 0.05 or game.state != game.State.FIGHT
	_visor.emission_energy_multiplier = 0.0 if lost and game.end_time > 0.35 else 2.2 + _punch * 5.0
	_visor.emission = Color(0.35, 1.0, 0.95) if game.safe < Tune.safe_time - 0.4 else Color(1.0, 0.2, 0.1)
	_move_cape(delta)

## The cape is a small cloth: every point swings, but keeps its distance to the one above.
func _move_cape(delta: float) -> void:
	_cloth.visible = visible
	var big: float = Tune.robot_size * 0.5
	var back := (chest.global_basis * Vector3.BACK).normalized() * -1.0
	var wind := Vector3(sin(game.clock * 2.3) * 1.6, 0, sin(game.clock * 1.7) * 0.8) + back * 5.0
	for side in 2:
		var s := -1.0 if side == 0 else 1.0
		var hook := chest.to_global(Vector3(s * 0.27, 0.62, -0.25))
		if not _cape_ready or _cape[side].distance_to(hook) > 3.0: # he was moved far away: start fresh
			for r in ROWS:
				_cape[r * 2 + side] = hook + Vector3(0, -LINK * r, 0)
				_cape_old[r * 2 + side] = _cape[r * 2 + side]
		_cape[side] = hook
		_cape_ready = _cape_ready or side == 1
		for r in range(1, ROWS):
			var i := r * 2 + side
			var keep := _cape[i]
			_cape[i] += (_cape[i] - _cape_old[i]) * exp(-7.0 * delta) + (wind + Vector3(0, -20, 0)) * delta * delta
			_cape_old[i] = keep
	for again in 4:
		for r in range(1, ROWS):
			var wide := (0.56 + r * 0.09) * big
			var a := r * 2
			var gap := _cape[a + 1] - _cape[a]
			var fix := gap * (1.0 - wide / maxf(gap.length(), 0.01)) * 0.5
			_cape[a] += fix
			_cape[a + 1] -= fix
			for side in 2:
				var i := a + side
				var up := _cape[i - 2]
				_cape[i] = up + (_cape[i] - up).normalized() * LINK * big
				# stay behind his back and above the floor
				var inside := (_cape[i] - chest.to_global(Vector3(0, 0.3, -0.24))).dot(back)
				if inside < 0.03 * r:
					_cape[i] += back * (0.03 * r - inside)
				_cape[i].y = maxf(_cape[i].y, 0.05)
	_cloth_mesh.clear_surfaces()
	_cloth_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in ROWS - 1:
		var a := r * 2
		var normal := (_cape[a + 1] - _cape[a]).cross(_cape[a + 2] - _cape[a]).normalized()
		for i: int in [a, a + 1, a + 2, a + 1, a + 3, a + 2]:
			_cloth_mesh.surface_set_normal(normal)
			_cloth_mesh.surface_add_vertex(_cape[i])
	_cloth_mesh.surface_end()
