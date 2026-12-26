class_name DrawKit
extends Node2D
## The palette and small drawing helpers. Every picture in the game uses these.

const NIGHT := Color("1B1B3A")
const CREAM := Color("F7EBD3")
const TEAL := Color("2EC4B6")
const AMBER := Color("FFB627")
const RED := Color("E4572E")

@onready var game = get_parent()

func _process(_delta: float) -> void:
	queue_redraw()

func oval(at: Vector2, size: Vector2, color: Color, turn := 0.0) -> void:
	var points := PackedVector2Array()
	for i in 36:
		points.append(at + (Vector2.from_angle(TAU * i / 36.0) * size).rotated(turn))
	draw_colored_polygon(points, color)

func box(at: Rect2, color: Color, round_by := 8, edge := Color.TRANSPARENT, edge_width := 0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(round_by)
	style.border_color = edge
	style.set_border_width_all(edge_width)
	draw_style_box(style, at)

func words(text: String, y: float, size: int, color: Color, x := 0.0, width := 1152.0, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(x, y), text, align, width, size, maxi(4, size / 6), NIGHT)
	draw_string(font, Vector2(x, y), text, align, width, size, color)

func bolt(at: Vector2, s: float, color: Color) -> void:
	var shape := PackedVector2Array()
	for p: Vector2 in [Vector2(3, -14), Vector2(-9, 2), Vector2(-1, 2), Vector2(-4, 14), Vector2(9, -3), Vector2(1, -3)]:
		shape.append(at + p * s)
	draw_colored_polygon(shape, color)

func heart(at: Vector2, s: float, color: Color) -> void:
	var shape := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		shape.append(at + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * s)
	draw_colored_polygon(shape, color)

## A shape with a dark outline.
func shape(points: Array, color: Color, edge := 6.0) -> void:
	var path := PackedVector2Array(points)
	draw_colored_polygon(path, color)
	if edge > 0.0:
		path.append(path[0])
		path.append(path[1])
		draw_polyline(path, NIGHT.darkened(0.45), edge)

## Scrapjaw's metal colour. Redder every stage, white for a moment when he is zapped.
func steel() -> Color:
	return NIGHT.lerp(CREAM, 0.36).lerp(RED, game.phase / 3.0 * 0.3).lerp(Color.WHITE, game.boss_hurt * 0.6)

func glow() -> Color:
	if game.state == game.State.WIN:
		return NIGHT.lightened(0.1)
	return RED.lerp(AMBER, 0.25 + 0.25 * sin(game.clock * (4.0 + game.phase * 2.7)))
