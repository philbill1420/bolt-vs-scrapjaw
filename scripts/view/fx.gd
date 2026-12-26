extends Node3D
## Sparks, smoke, dust, laser beams, lightning and flashes of light.
## This must be the first child, so beams are cleared before others draw them.

const SPARKS := 420
const PUFFS := 240
var game
var bits: Array[Dictionary] = []
var puffs: Array[Dictionary] = []
var zaps: Array[Dictionary] = []
var _bit_mesh: MultiMesh
var _puff_mesh: MultiMesh
var _ring := MeshInstance3D.new()
var _ring_t := 1.0
var _beams: Array[Node3D] = []
var _used := 0
var _flashes: Array[OmniLight3D] = []
var _flash_at := 0
var _paints := {}
var _thin := Kit.rod(0.5, 0.5, 1.0, 10)

func _ready() -> void:
	game = owner
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.vertex_color_use_as_albedo = true
	hot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var stick := BoxMesh.new()
	stick.size = Vector3.ONE
	stick.material = hot
	_bit_mesh = _many(stick, SPARKS)
	var soft := StandardMaterial3D.new()
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.vertex_color_use_as_albedo = true
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	soft.billboard_keep_scale = true
	soft.albedo_texture = _cloud()
	var card := QuadMesh.new()
	card.material = soft
	_puff_mesh = _many(card, PUFFS)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.93
	hoop.outer_radius = 1.0
	_ring.mesh = hoop
	_ring.material_override = _paint(Color(1.0, 0.45, 0.15), 0.6)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	for i in 3:
		var l := OmniLight3D.new()
		l.omni_range = 7.0
		l.light_energy = 0.0
		add_child(l)
		_flashes.append(l)

func _many(mesh: Mesh, count: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = mesh
	m.instance_count = count
	m.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 40, 60))
	add_child(node)
	return m

func _cloud() -> ImageTexture:
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	for x in 64:
		for y in 64:
			var far := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - far, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a * a * (3.0 - 2.0 * a) * (0.75 + noise.get_noise_2d(x, y) * 0.7), 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func burst(at: Vector3, color: Color, count: int, power := 1.0) -> void:
	for i in count:
		if bits.size() >= SPARKS:
			return
		var way := Vector3(randf_range(-1, 1), randf_range(0.1, 1.3), randf_range(-1, 1)).normalized()
		bits.append({at = at, speed = way * randf_range(3, 10) * power, color = color, left = randf_range(0.25, 0.65), size = randf_range(0.03, 0.07)})

func puff(at: Vector3, speed: Vector3, size: float, time: float, color: Color) -> void:
	if puffs.size() < PUFFS:
		puffs.append({at = at, speed = speed, size = size, left = time, time = time, color = color})

func flash(at: Vector3, color: Color, power := 5.0) -> void:
	var l := _flashes[_flash_at]
	_flash_at = (_flash_at + 1) % 3
	l.position = at
	l.light_color = color
	l.light_energy = power

## Dust that rolls out over the floor when something heavy lands.
func dust(at: Vector3, power := 1.0) -> void:
	for i in 18:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 18.0 + randf() * 0.3)
		puff(at + way * 1.2 * power + Vector3(0, 0.25, 0), way * randf_range(2.5, 5.0) * power + Vector3(0, randf_range(0.2, 1.0), 0), randf_range(0.7, 1.3) * power, randf_range(0.35, 0.7), Color(0.62, 0.57, 0.52, 0.5))
	burst(at + Vector3(0, 0.2, 0), Color(1.0, 0.65, 0.25), int(20 * power), 0.9)
	flash(at + Vector3(0, 1.2, 0), Color("ffb070"), 4.0 * power)

## A ring of air that rolls over the arena when he roars.
func wave(at: Vector3) -> void:
	_ring.position = at
	_ring_t = 0.0

## Energy bursts out of the tiles that are hit.
func splash(cells: Dictionary) -> void:
	var keys := cells.keys()
	keys.shuffle()
	for c: Vector2i in keys.slice(0, 40):
		burst(Kit.at(c, 0.1), Color(1.0, 0.5, 0.18), 5, 0.9)
		if randf() < 0.5:
			puff(Kit.at(c, 0.3), Vector3(0, 1.4, 0), 0.8, 0.5, Color(0.5, 0.42, 0.4, 0.3))

## Lightning from a spark to the boss.
func zap(from: Vector3, to: Vector3) -> void:
	zaps.append({from = from, to = to, left = 0.3})
	flash(from, Kit.TEAL, 6.0)
	flash(to + Vector3(0, 0, 2), Kit.TEAL, 8.0)
	burst(to, Color(0.5, 1.0, 0.95), 26, 1.2)

## Shows a beam for this frame only.
func beam(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	if _used >= _beams.size():
		var made := Node3D.new()
		add_child(made)
		for i in 2:
			var p := Kit.part(made, _thin, null)
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beams.append(made)
	var b := _beams[_used]
	_used += 1
	b.visible = true
	Kit.stretch(b.get_child(0), from, to, wide)
	Kit.stretch(b.get_child(1), from, to, wide * 0.4)
	b.get_child(0).material_override = _paint(color, 0.5)
	b.get_child(1).material_override = _paint(Color.WHITE.lerp(color, 0.15), 1.0)

func _paint(color: Color, alpha: float) -> StandardMaterial3D:
	var key := color.to_html() + str(alpha)
	if not _paints.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(color, alpha)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_paints[key] = m
	return _paints[key]

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	for b in _beams:
		b.visible = false
	_used = 0
	for l in _flashes:
		l.light_energy = lerpf(l.light_energy, 0.0, Kit.ease_to(9.0, delta))
	for list: Array[Dictionary] in [bits, puffs, zaps]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= delta
			if list[i].left <= 0.0:
				list.remove_at(i)
	var low := Vector2(game.arena.position) - Vector2(7.6, 4.1)
	var high := Vector2(game.arena.end) - Vector2(7.4, 3.9)
	for i in bits.size():
		var b := bits[i]
		b.speed.y -= 20.0 * delta
		b.at += b.speed * delta
		if b.at.y < 0.05 and b.speed.y < 0.0 and b.at.x > low.x and b.at.x < high.x and b.at.z > low.y and b.at.z < high.y:
			b.speed *= Vector3(0.6, -0.45, 0.6)
			b.at.y = 0.05
		var long: float = clampf(b.speed.length() * 0.035, 0.05, 0.4)
		_bit_mesh.set_instance_transform(i, Transform3D(Kit.aim(b.speed.normalized()) * Basis.from_scale(Vector3(b.size, long, b.size)), b.at))
		_bit_mesh.set_instance_color(i, Color(b.color, minf(1.0, b.left * 4.0)))
	_bit_mesh.visible_instance_count = bits.size()
	for i in puffs.size():
		var p := puffs[i]
		p.speed *= exp(-2.2 * delta)
		p.at += p.speed * delta
		var age: float = 1.0 - p.left / p.time
		_puff_mesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * p.size * (0.6 + age * 1.6)), p.at))
		_puff_mesh.set_instance_color(i, Color(p.color, p.color.a * minf(1.0, age * 8.0) * (1.0 - age)))
	_puff_mesh.visible_instance_count = puffs.size()
	_ring_t = minf(1.0, _ring_t + delta * 2.2)
	_ring.visible = _ring_t < 1.0
	_ring.scale = Vector3(1.0 + _ring_t * 19.0, 1.0, 1.0 + _ring_t * 19.0)
	for z in zaps:
		var last: Vector3 = z.from
		for i in range(1, 9):
			var next: Vector3 = z.from.lerp(z.to, i / 8.0)
			if i < 8:
				next += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-0.5, 0.5)) * 0.55
			beam(last, next, 0.32 * z.left / 0.3, Kit.TEAL)
			last = next
