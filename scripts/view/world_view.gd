extends Node3D
## The camera, the lights and the dark factory hall around the arena.

var game
var eye := Camera3D.new()
var _shake := Vector3.ZERO
var _alarm: Array[OmniLight3D] = []
const EYE_AT := Vector3(0, 15.6, 15.4)
const LOOK_AT := Vector3(0, 1.05, -2.1)
const VIEW := 34.0

func _ready() -> void:
	game = owner
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("0b0b14")
	var sky := Sky.new()
	var paint := ProceduralSkyMaterial.new() # only used for reflections in the metal
	paint.sky_top_color = Color("8fa2c4")
	paint.sky_horizon_color = Color("3b3f58")
	paint.ground_bottom_color = Color("120d14")
	paint.ground_horizon_color = Color("4a2a2a")
	sky.sky_material = paint
	air.sky = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.ambient_light_energy = 0.55
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_white = 1.6
	air.tonemap_exposure = 1.15
	air.glow_enabled = true
	air.glow_intensity = 0.55
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 0.95
	air.fog_enabled = true
	air.fog_light_color = Color("1a1626")
	air.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)

	var sun := DirectionalLight3D.new() # big lamp above, makes the shadows
	sun.rotation_degrees = Vector3(-66, -24, 0)
	sun.light_color = Color("fff0da")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	var cool := DirectionalLight3D.new() # blue light from the front, no shadow
	cool.rotation_degrees = Vector3(-18, 30, 0)
	cool.light_color = Color("8fb4ff")
	cool.light_energy = 0.35
	add_child(cool)

	add_child(eye)
	eye.fov = VIEW
	eye.far = 90.0
	eye.look_at_from_position(EYE_AT, LOOK_AT)
	eye.make_current()

	# the hall
	var wall := Kit.metal(Color("23232e"), 0.75, 0.4)
	var beam := Kit.metal(Color("34323c"), 0.6, 0.6)
	Kit.part(self, Kit.block(Vector3(60, 24, 1), 0.1), wall, Vector3(0, 4, -17))
	for i in 9:
		var x := -20.0 + i * 5.0
		Kit.part(self, Kit.block(Vector3(0.9, 24, 1.4), 0.12), beam, Vector3(x, 4, -16))
		Kit.part(self, Kit.block(Vector3(0.28, 1.5, 0.2), 0.08), Kit.light(Color("ffcf8a"), 1.6), Vector3(x + 2.5, 5.0, -16.3))
	for side: int in [-1, 1]:
		for i in 4: # machines at the sides
			var tall := 2.4 + fmod(i * 1.7, 2.0)
			var spot := Vector3(side * (11.2 + i % 2), tall / 2.0 - 2.5, -8.0 + i * 4.2)
			Kit.part(self, Kit.block(Vector3(2.8, tall, 3.2), 0.18), beam, spot)
			Kit.part(self, Kit.block(Vector3(0.12, 0.3, 1.6), 0.05), Kit.light(Kit.RED if i % 2 else Kit.TEAL, 1.6), spot + Vector3(-side * 1.42, tall * 0.25, 0))
			Kit.part(self, Kit.rod(0.28, 0.28, 9.0), wall, spot + Vector3(side * 0.6, 3, 0.8))
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side * 9.0, 3.5, -5.5)
		lamp.light_color = Kit.RED
		lamp.omni_range = 11.0
		add_child(lamp)
		_alarm.append(lamp)
	Kit.part(self, Kit.block(Vector3(70, 1, 50), 0.1), wall, Vector3(0, -5, 0))

func _process(_delta: float) -> void:
	# keep the whole arena on screen on tall phones too
	var view := get_viewport().get_visible_rect().size
	var wide := view.x / view.y
	eye.fov = VIEW if wide > 16.0 / 9.0 else rad_to_deg(2.0 * atan(tan(deg_to_rad(VIEW / 2.0)) * (16.0 / 9.0) / wide))
	if get_tree().paused:
		return
	var t: float = game.clock
	var power: float = game.shake_power * 0.011 * Tune.shake
	_shake = Vector3(sin(t * 83.0) + sin(t * 47.0), sin(t * 71.0) + sin(t * 59.0), 0) * power
	var drift := Vector3(sin(t * 0.31) * 0.12, sin(t * 0.23) * 0.08, 0)
	eye.look_at_from_position(EYE_AT + drift + _shake, LOOK_AT + _shake * 0.6)
	for i in 2:
		_alarm[i].light_energy = 0.8 + game.phase * 0.7 + 0.5 * sin(t * (1.5 + game.phase) + i * PI)
