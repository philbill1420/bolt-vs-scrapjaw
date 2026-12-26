class_name RobotArm
extends Node3D
## A heavy robot arm: shoulder, elbow, wrist and four fingers.
## You tell it where the hand should be. It works out the elbow by itself.

const BONE := 3.5 ## Normal length of the upper arm and of the forearm.
const SIZE := 1.22 ## Hand size. The fist is as wide as three tiles.

var side := 1
var hand := Node3D.new()
var move := Spring.new(Vector3.ZERO, 2.2, 0.72)
var turn := Quaternion.IDENTITY
var curl := 0.3 ## 0 = open hand, 1 = fist.
var _upper := Node3D.new()
var _fore := Node3D.new()
var _elbow := Node3D.new()
var _knuckles: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _thumb: Node3D
var _hold := 0.0
var _hold_at := Vector3.ZERO
var _started := false
var loose := false ## The hand flies on its own, because the arm is too short.
var _flame: Node3D
const REACH := BONE * 2.15 ## Further away than this, the hand lets go and flies.

func build(which: int, steel: Material, dark: Material, paint: Material, chrome: Material, lamp: Material) -> void:
	side = which
	for n: Node3D in [_upper, _fore, _elbow, hand]:
		add_child(n)
	# upper arm: thick armour sections that slide over each other a little
	_sections(_upper, 0.42, [Vector3(1.0, 1.35, 1.0), Vector3(1.12, 1.35, 1.12), Vector3(0.96, 1.3, 0.96)], [paint, steel, paint], dark)
	# elbow
	Kit.part(_elbow, Kit.ball(0.72), dark)
	Kit.part(_elbow, Kit.rod(0.5, 0.5, 1.55), chrome, Vector3.ZERO, Vector3(0, 0, 90))
	# forearm: gets thicker towards the wrist
	_sections(_fore, 0.46, [Vector3(1.5, 1.4, 1.35), Vector3(1.36, 1.4, 1.22), Vector3(1.14, 1.3, 1.08)], [steel, paint, steel], dark)
	var plate_: Node3D = _fore.get_meta("parts")[1]
	Kit.part(plate_, Kit.block(Vector3(0.5, 0.8, 0.1), 0.04), lamp, Vector3(0, 0, 0.63))
	_flame = Kit.joint(hand, Vector3(0, 1.1, 0))
	var fire := Kit.light(Color(1.0, 0.45, 0.1), 3.5)
	Kit.part(_flame, Kit.rod(0.0, 0.42, 1.5, 14), fire, Vector3(0, 0.75, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# hand: palm faces -Z, fingers point down (-Y)
	Kit.part(hand, Kit.rod(0.5, 0.58, 0.5), dark, Vector3(0, 0.85, 0))
	Kit.part(hand, Kit.block(Vector3(2.3, 1.25, 0.8), 0.22), steel, Vector3(0, 0.1, 0))
	Kit.part(hand, Kit.block(Vector3(1.8, 0.8, 0.3), 0.12), paint, Vector3(0, 0.2, 0.42))
	Kit.part(hand, Kit.rod(0.24, 0.24, 0.16), lamp, Vector3(0, 0.2, 0.58), Vector3(90, 0, 0))
	for i in 4:
		var k := Kit.joint(hand, Vector3(-0.87 + i * 0.58, -0.5, 0))
		Kit.part(k, Kit.ball(0.27), dark)
		Kit.part(k, Kit.block(Vector3(0.48, 0.78, 0.52), 0.13), steel, Vector3(0, -0.42, 0))
		Kit.part(k, Kit.rod(0.0, 0.15, 0.36, 10), chrome, Vector3(0, -0.12, 0.38), Vector3(65, 0, 0))
		var tip := Kit.joint(k, Vector3(0, -0.84, 0))
		Kit.part(tip, Kit.ball(0.22), dark)
		Kit.part(tip, Kit.block(Vector3(0.42, 0.55, 0.44), 0.12), steel, Vector3(0, -0.28, 0))
		Kit.part(tip, Kit.rod(0.19, 0.0, 0.5, 10), chrome, Vector3(0, -0.72, 0))
		_knuckles.append(k)
		_tips.append(tip)
	_thumb = Kit.joint(hand, Vector3(-side * 1.15, 0.0, -0.2))
	Kit.part(_thumb, Kit.block(Vector3(0.46, 0.85, 0.5), 0.14), steel, Vector3(0, -0.4, 0))
	Kit.part(_thumb, Kit.rod(0.19, 0.0, 0.45, 10), chrome, Vector3(0, -0.98, 0))

## Makes one bone: a dark core with three armour sections around it.
func _sections(bone: Node3D, core: float, sizes: Array, paints: Array, dark: Material) -> void:
	bone.set_meta("rod", Kit.part(bone, Kit.rod(core, core, 1.0), dark))
	var parts: Array = []
	for i in 3:
		parts.append(Kit.part(bone, Kit.block(sizes[i], 0.2), paints[i]))
	bone.set_meta("parts", parts)

## Extra parts he gets later in the fight: blades on the forearm, a hammer on the fist.
func add_blades(steel: Material, hot: Material) -> Node3D:
	var gear := Kit.joint(_fore.get_meta("parts")[1])
	for i in 3:
		Kit.part(gear, Kit.plate([Vector2(0, -0.35), Vector2(side * 1.25, 0.25), Vector2(side * 0.1, 0.4)], 0.14, 0.04), steel, Vector3(side * 0.62, -1.0 + i * 0.85, 0))
	Kit.part(gear, Kit.block(Vector3(0.14, 2.6, 0.3), 0.05), hot, Vector3(side * 0.72, -0.1, 0))
	return gear

func add_hammer(steel: Material, hot: Material) -> Node3D:
	var gear := Kit.joint(hand, Vector3(0, 0.0, 0.55))
	Kit.part(gear, Kit.block(Vector3(2.7, 0.8, 0.75), 0.14), steel, Vector3(0, -0.35, 0))
	for x: int in [-1, 0, 1]:
		Kit.part(gear, Kit.block(Vector3(0.3, 0.84, 0.79), 0.05), hot, Vector3(x * 0.85, -0.35, 0))
	return gear

## How long the two bones are now. 1 = normal length.
func stretch() -> float:
	return maxf(_elbow.position.distance_to(_upper.position), _elbow.position.distance_to(_fore.position)) / BONE

## Moves the arm for this frame. hold_elbow keeps the elbow at a fixed place.
func reach(shoulder: Vector3, goal: Vector3, facing: Basis, grip: float, speed: float, delta: float, exact := false, hold_elbow := Vector3.INF) -> void:
	move.hz = speed
	if exact or not _started:
		var was := move.pos
		move.pos = goal
		move.speed = (goal - was) / maxf(delta, 0.001) * 0.25 if _started else Vector3.ZERO
	else:
		move.follow(goal, delta)
	turn = turn.slerp(facing.get_rotation_quaternion(), Kit.ease_to(speed * 5.0, delta))
	curl = lerpf(curl, grip, Kit.ease_to(speed * 5.0, delta))
	# the hand tilts a little against the way it moves, like something heavy
	var lag := Basis.from_euler(Vector3(clampf(move.speed.z * 0.012, -0.35, 0.35), 0, clampf(-move.speed.x * 0.012, -0.35, 0.35)))
	hand.transform = Transform3D(lag * Basis(turn) * Basis.from_scale(Vector3.ONE * SIZE), move.pos)
	for i in 4:
		_knuckles[i].rotation.x = lerpf(-0.12, 1.55, clampf(curl * 1.15 - i * 0.04, 0, 1))
		_knuckles[i].rotation.z = (i - 1.5) * 0.09 * (1.0 - curl)
		_tips[i].rotation.x = lerpf(0.25, 1.75, curl)
	_thumb.rotation = Vector3(lerpf(0.2, 1.2, curl), 0, -side * lerpf(0.7, -0.35, curl))
	var wrist: Vector3 = hand.transform * Vector3(0, 0.95, 0)
	loose = _started and wrist.distance_to(shoulder) > REACH
	_flame.visible = loose
	if loose:
		wrist = shoulder + (wrist - shoulder).normalized() * REACH
		_flame.scale = Vector3(1, randf_range(0.7, 1.3), 1)
	var line := wrist - shoulder
	# both bones keep their length. Only when that is too short do the sections slide out.
	var long := maxf(BONE, line.length() * 0.503)
	var pole := Vector3(side * 1.0, 0.55, -0.35)
	var out := (pole - line.normalized() * pole.dot(line.normalized())).normalized()
	var bend := (shoulder + wrist) / 2.0 + out * sqrt(maxf(0.0, long * long - line.length_squared() / 4.0))
	_hold = lerpf(_hold, 0.0 if hold_elbow == Vector3.INF else 1.0, Kit.ease_to(12.0, delta))
	if hold_elbow != Vector3.INF:
		_hold_at = hold_elbow
	# let go of the fixed elbow when it would stretch the arm
	var far := maxf(_hold_at.distance_to(shoulder), _hold_at.distance_to(wrist)) / BONE
	bend = bend.lerp(_hold_at, _hold * clampf((1.3 - far) / 0.2, 0.0, 1.0))
	_started = true
	_elbow.position = bend
	_elbow.basis = Kit.aim((wrist - bend).normalized())
	_bone(_upper, shoulder, bend)
	_bone(_fore, wrist, bend, true)

## Puts an arm piece between two joints. The piston gets longer, the armour does not.
func _bone(bone: Node3D, from: Vector3, to: Vector3, down := false) -> void:
	var line := to - from
	var up := line.normalized() * (-1.0 if down else 1.0)
	# keep the armour side turned to the camera
	var front := (Vector3(0, 0.6, 1) - up * Vector3(0, 0.6, 1).dot(up)).normalized()
	if front.length() < 0.5:
		front = Vector3.BACK
	bone.transform = Transform3D(Basis(up.cross(front), up, front), from)
	var rod: Node3D = bone.get_meta("rod")
	rod.scale.y = line.length()
	rod.position.y = line.length() / 2.0 * (-1.0 if down else 1.0)
	var parts: Array = bone.get_meta("parts")
	for i in 3:
		parts[i].position.y = line.length() * [0.24, 0.52, 0.8][i] * (-1.0 if down else 1.0)
