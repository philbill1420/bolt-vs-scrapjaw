class_name Spring
extends RefCounted
## Moves like something with weight: it speeds up, overshoots a little, and settles.

var pos: Vector3
var speed := Vector3.ZERO
var hz: float ## How fast it reacts.
var damp: float ## Below 1 = wobbly, 1 = no wobble.

func _init(start := Vector3.ZERO, per_second := 3.0, damping := 0.6) -> void:
	pos = start
	hz = per_second
	damp = damping

func follow(goal: Vector3, delta: float) -> Vector3:
	var w := TAU * hz
	var steps := 1 + int(delta * w / 0.4)
	var dt := delta / steps
	for i in steps:
		speed += ((goal - pos) * w * w - speed * 2.0 * damp * w) * dt
		pos += speed * dt
	return pos

func kick(push: Vector3) -> void:
	speed += push

func snap(to: Vector3) -> void:
	speed = Vector3.ZERO
	pos = to
