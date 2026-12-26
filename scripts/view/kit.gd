class_name Kit
extends RefCounted
## Builds the 3D shapes and metals. Every model in the game is made from these.

const NIGHT := Color("1B1B3A")
const CREAM := Color("F7EBD3")
const TEAL := Color("2EC4B6")
const AMBER := Color("FFB627")
const RED := Color("E4572E")
static var _grime: ImageTexture

## A tile position (x, y) as a place in the 3D world.
static func at(cell: Vector2, height := 0.0) -> Vector3:
	return Vector3(cell.x - 7.0, height, cell.y - 3.5)

## Scratches and dirt, so metal does not look like plastic.
static func grime() -> ImageTexture:
	if _grime == null:
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 0.02
		noise.fractal_octaves = 5
		var big := noise.get_seamless_image(256, 256)
		noise.seed = 9
		noise.frequency = 0.11
		var small := noise.get_seamless_image(256, 256)
		var out := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for x in 256:
			for y in 256:
				var v := 0.76 + big.get_pixel(x, y).r * 0.24 - pow(small.get_pixel(x, y).r, 3.0) * 0.3
				out.set_pixel(x, y, Color(v, v, v))
		out.generate_mipmaps()
		_grime = ImageTexture.create_from_image(out)
	return _grime

static func metal(color: Color, rough := 0.45, metallic := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = grime()
	m.roughness = rough
	m.roughness_texture = grime()
	m.metallic = metallic
	m.metallic_specular = 0.6
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.45
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.4
	return m

static func light(color: Color, power := 2.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = power
	return m

static func part(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = mat
	p.position = pos
	p.rotation_degrees = turn
	parent.add_child(p)
	return p

static func joint(parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j

static func ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 24
	m.rings = 12
	return m

static func rod(top: float, bottom: float, tall: float, sides := 20) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = tall
	m.radial_segments = sides
	m.rings = 1
	return m

## A box with soft, rounded edges that catch the light.
static func block(size: Vector3, r := 0.08) -> ArrayMesh:
	r = minf(r, minf(size.x, minf(size.y, size.z)) * 0.499)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 20
	sphere.rings = 9
	var data := sphere.get_mesh_arrays()
	var spots: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var half := size / 2.0 - Vector3.ONE * r
	for i in spots.size():
		var v := spots[i]
		var side := Vector3(_side(v.x), _side(v.y), _side(v.z))
		spots[i] = v * r + side * half
	data[Mesh.ARRAY_VERTEX] = spots
	data[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return out

static func _side(v: float) -> float:
	return 0.0 if absf(v) < 0.001 else signf(v)

## A flat armour plate with a sharp bevelled edge, cut from an outline.
static func plate(outline: Array, thick: float, bevel := 0.08) -> ArrayMesh:
	var mid := Vector2.ZERO
	for p: Vector2 in outline:
		mid += p / outline.size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for layer: Array in [[-0.5, true], [-0.5, false], [0.5, false], [0.5, true]]:
		var ring: Array = []
		for p: Vector2 in outline:
			var q := p.move_toward(mid, bevel * 1.4) if layer[1] else p
			var z: float = layer[0] * thick
			if not layer[1]:
				z -= signf(z) * bevel
			ring.append(Vector3(q.x, q.y, z))
		rings.append(ring)
	var heart := Vector3(mid.x, mid.y, 0)
	var n := outline.size()
	for r in 3:
		for i in n:
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][(i + 1) % n]
			var c: Vector3 = rings[r + 1][(i + 1) % n]
			var d: Vector3 = rings[r + 1][i]
			_face(tool, a, b, c, heart)
			_face(tool, a, c, d, heart)
	for i in range(1, n - 1):
		_face(tool, rings[0][0], rings[0][i], rings[0][i + 1], heart)
		_face(tool, rings[3][0], rings[3][i], rings[3][i + 1], heart)
	return tool.commit()

static func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, heart: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	if normal.dot((a + b + c) / 3.0 - heart) < 0.0:
		normal = -normal
	if (b - a).cross(c - a).dot(normal) > 0.0: # Godot wants clockwise corners
		var keep := b
		b = c
		c = keep
	for p: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.add_vertex(p)

## A bent tube that gets thinner: horns and pipes.
static func tube(path: Array, thick: Array, sides := 14) -> ArrayMesh:
	var curve := Curve3D.new()
	for i in path.size():
		var before: Vector3 = path[maxi(i - 1, 0)]
		var after: Vector3 = path[mini(i + 1, path.size() - 1)]
		curve.add_point(path[i], (before - after) / 6.0, (after - before) / 6.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := (path.size() - 1) * 6
	var side := Vector3.FORWARD
	for s in steps + 1:
		var f := float(s) / steps
		var spot := curve.sample_baked(f * curve.get_baked_length())
		var ahead := curve.sample_baked(minf(f + 0.02, 1.0) * curve.get_baked_length()) - curve.sample_baked(maxf(f - 0.02, 0.0) * curve.get_baked_length())
		ahead = ahead.normalized()
		side = (side - ahead * side.dot(ahead)).normalized()
		var up := ahead.cross(side)
		var place := f * (thick.size() - 1)
		var r := lerpf(thick[int(place)], thick[mini(int(place) + 1, thick.size() - 1)], fmod(place, 1.0))
		for i in sides:
			var out := side * cos(TAU * i / sides) + up * sin(TAU * i / sides)
			tool.set_normal(out)
			tool.add_vertex(spot + out * r)
	for s in steps:
		for i in sides:
			var a := s * sides + i
			var b := s * sides + (i + 1) % sides
			for v: int in [a, a + sides, b, b, a + sides, b + sides]:
				tool.add_index(v)
	return tool.commit()

## Stretches a 1-tall rod so it goes from a to b.
static func stretch(node: Node3D, a: Vector3, b: Vector3, wide := 1.0) -> void:
	var line := b - a
	if line.length() < 0.001:
		return
	node.global_transform = Transform3D(aim(line.normalized()) * Basis.from_scale(Vector3(wide, line.length(), wide)), (a + b) / 2.0)

## Turns something so its top points along a direction.
static func aim(up: Vector3) -> Basis:
	var side := up.cross(Vector3.BACK)
	if side.length() < 0.05:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	return Basis(side, up, side.cross(up))

## Smooth follow that works at any frame rate. Bigger speed = snappier.
static func ease_to(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)
