extends DrawKit
## Hearts, boss health, time, tips, and the start and end screens.

## What he says when he gets his new part, one for each checkpoint.
const BOASTS := ["Missiles and giant gears! Look up, hero!", "Buzz saws! And gears to squash you!", "My eyes are lasers now!", "Boom, boom, BOOM!", "My arms have blades!", "I will crack this floor!", "FULL POWER! Half the arena is mine!"]

func _draw() -> void:
	match game.state:
		game.State.TITLE:
			_title()
		game.State.FIGHT:
			_fight()
		_:
			_end(game.state == game.State.WIN)

func _fight() -> void:
	if game.flash > 0.0:
		draw_rect(Rect2(-900, -700, 2952, 2048), Color(RED, game.flash * 0.35))
	for i: int in Tune.max_hearts:
		var at := Vector2(50 + i * 46, 44)
		var pop: float = 1.0 + (0.5 * absf(sin(game.healed * 6.0)) if game.healed > 0.0 and i == game.hearts - 1 else 0.0)
		heart(at, 1.35 * pop, CREAM if i < game.hearts else CREAM.darkened(0.45))
		heart(at, 1.05 * pop, RED if i < game.hearts else NIGHT.lightened(0.15))
	words(clock_text(game.time), 54, 30, CREAM, 932, 190, HORIZONTAL_ALIGNMENT_RIGHT)
	# boss health: one block per stage
	var x := 81.0
	var one: float = 990.0 / game.total_needed()
	for p: int in Tune.zaps_needed.size():
		var need: int = Tune.zaps_needed[p]
		var done: int = need if p < game.phase else (game.zaps if p == game.phase else 0)
		box(Rect2(x, 634, need * one - 4, 11), NIGHT.darkened(0.4), 5)
		# health is lost from the left, so the bar ends on the right
		if need > done:
			box(Rect2(x + done * one, 634, (need - done) * one - 4, 11), TEAL.lerp(RED, float(p) / game.last_stage()), 5)
		x += need * one
	if game.anger > 0.0:
		_strip(478, 98 if game.healed <= 0.0 else 134)
		words("“%s”" % BOASTS[game.phase - 1], 520, 34, AMBER)
		words("Checkpoint! Stage %d of %d. The arena grows!" % [game.phase + 1, game.last_stage() + 1], 564, 26, CREAM)
		if game.healed > 0.0:
			words("+1 heart", 600, 28, RED.lightened(0.3))
	elif game.total_zaps == 0:
		var tip := "Slide your finger to hop to the teal spark!" if game.used_touch else "Hop onto the teal spark to zap Scrapjaw!"
		_strip(580, 42)
		words(tip, 609, 26, CREAM)
	elif game.total_zaps == 1:
		_strip(580, 42)
		words("Amber tiles are about to be hit. Get off them!", 609, 26, CREAM)
	if get_tree().paused:
		draw_rect(Rect2(-900, -700, 2952, 2048), Color(NIGHT, 0.7))
		words("Paused", 330, 64, CREAM)
		words("Click or press Esc to go on", 380, 26, AMBER)

## A dark strip behind words, so they are easy to read on the light floor.
func _strip(y: float, tall: float) -> void:
	box(Rect2(256, y, 640, tall), Color(NIGHT, 0.88), 16)

func _title() -> void:
	box(Rect2(176, 270, 800, 322), Color(NIGHT, 0.94), 26, AMBER, 5)
	words("Bolt vs. Scrapjaw", 346, 66, AMBER)
	words("One evil robot. One hero. No mercy.", 390, 27, CREAM)
	words("Arrow keys or WASD: one press, one hop. Mash!", 440, 23, CREAM)
	words("On a phone: one slide, one hop.", 470, 23, CREAM)
	if game.stats.best_time > 0.0:
		words("Best win: %s" % clock_text(game.stats.best_time), 506, 23, TEAL.lightened(0.3))
	_press("Click, tap or press Space to start", 560)

func _end(won: bool) -> void:
	var show := clampf(game.end_time * 2.5 - 0.8, 0.0, 1.0)
	if show <= 0.0:
		return
	draw_rect(Rect2(-900, -700, 2952, 2048), Color(NIGHT, 0.45 * show))
	var y := 700.0 - show * 430.0
	box(Rect2(226, y, 700, 300), Color(NIGHT, 0.96), 26, TEAL if won else RED, 5)
	words("Scrapjaw scrapped!" if won else "Short circuit!", y + 78, 62, TEAL.lightened(0.3) if won else RED.lightened(0.15))
	if won:
		words("You beat Scrapjaw in %s" % clock_text(game.time), y + 130, 28, CREAM)
		words("Checkpoints used: %d     Best: %s" % [game.comebacks, clock_text(game.stats.best_time)], y + 172, 25, CREAM)
	else:
		words({"missile": "A missile landed on you.", "bomb": "A bomb blew you up.", "saw": "A buzz saw got you.", "burst": "The floor blew up under you.", "gear": "A giant gear landed on you.", "fire": "You got burned. Hot, hot, hot!", "volt": "Lightning zapped you.", "fist": "Scrapjaw's fist squashed you.", "hand": "Scrapjaw's giant hand got you."}.get(game.hurt_by, "A laser blast zapped you."), y + 128, 27, CREAM)
		words("Zaps: %d of %d     Your best: %d" % [game.total_zaps, game.total_needed(), game.stats.best_zaps], y + 172, 25, CREAM)
	if game.end_time > 0.7:
		if won or game.phase == 0:
			_press("Click, tap or press Space to play again", y + 246)
		else:
			_press("Click, tap or press Space: back to stage %d" % (game.phase + 1), y + 218)
			box(game.START_OVER, NIGHT.lightened(0.14), 12, CREAM.darkened(0.3), 2)
			words("Start over (R)", game.START_OVER.position.y + 31, 22, CREAM)

func _press(text: String, y: float) -> void:
	words(text, y, 28, AMBER.lerp(CREAM, 0.5 + 0.5 * sin(game.clock * 5.0)))

func clock_text(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]
