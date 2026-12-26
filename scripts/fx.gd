extends DrawKit
## Small effects: sparks flying, laser sparks, lightning, floating words.

var bits: Array[Dictionary] = []
var zaps: Array[Dictionary] = []
var notes: Array[Dictionary] = []

func _process(delta: float) -> void:
	super(delta)
	if get_tree().paused:
		return
	for list: Array[Dictionary] in [bits, zaps, notes]:
		for one: Dictionary in list.duplicate():
			one.left -= delta
			if one.left <= 0.0:
				list.erase(one)
	for b in bits:
		b.speed.y += 900.0 * delta
		b.at += b.speed * delta

func burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		bits.append({at = at, speed = Vector2.from_angle(randf() * TAU) * randf_range(80, 420) - Vector2(0, 160), color = color, left = randf_range(0.3, 0.7), size = randf_range(3, 8)})

## Dust that puffs out sideways when a hand hits something.
func dust(at: Vector2) -> void:
	for i in 26:
		var way := Vector2.from_angle(TAU * i / 26.0)
		bits.append({at = at + way * Vector2(80, 52), speed = way * Vector2(randf_range(160, 380), randf_range(60, 160)) - Vector2(0, 140), color = CREAM.darkened(0.25), left = randf_range(0.2, 0.45), size = randf_range(4, 11)})

func splash(cells: Dictionary) -> void:
	var keys := cells.keys()
	keys.shuffle()
	for c: Vector2i in keys.slice(0, 24):
		for i in 2:
			bits.append({at = game.center(c), speed = Vector2(randf_range(-90, 90), randf_range(-380, -180)), color = DrawKit.RED, left = randf_range(0.25, 0.45), size = randf_range(3, 7)})

func zap(from: Vector2, to: Vector2) -> void:
	zaps.append({from = from, to = to, left = 0.25})
	notes.append({at = from - Vector2(0, 62), text = "Zap!", left = 0.7})

func _draw() -> void:
	for b in bits:
		draw_circle(b.at, b.size, Color(b.color, minf(1.0, b.left * 4.0)))
	for z in zaps:
		var path := PackedVector2Array([z.from])
		for i in range(1, 9):
			path.append(z.from.lerp(z.to, i / 9.0) + Vector2(randf_range(-24, 24), randf_range(-14, 14)))
		path.append(z.to)
		draw_polyline(path, TEAL, 14.0 * z.left * 4.0)
		draw_polyline(path, Color.WHITE, 5.0 * z.left * 4.0)
	for n in notes:
		words(n.text, n.at.y - (0.7 - n.left) * 50.0, 26, TEAL.lightened(0.4), n.at.x - 100, 200)
