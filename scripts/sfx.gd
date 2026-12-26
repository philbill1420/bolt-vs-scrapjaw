extends Node
## Plays sounds: Sfx.play("hop"). Nothing plays before the first click or key.

const NAMES := ["hop", "spark", "warn", "laser", "slam", "roar", "swoosh", "cube", "hurt", "phase", "win", "lose", "missile", "boom", "saw", "fire"]
var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music := AudioStreamPlayer.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_volume_db(AudioServer.bus_count - 1, Tune.music_db if bus == "Music" else Tune.sfx_db)
	for n: String in NAMES:
		_sounds[n] = load("res://sounds/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	var song: AudioStreamWAV = load("res://sounds/music.wav")
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_begin = 0
	song.loop_end = int(song.get_length() * song.mix_rate)
	_music.stream = song
	_music.bus = "Music"
	add_child(_music)

func play(sound: String, pitch := 1.0) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[sound]
	p.pitch_scale = pitch
	p.play()

func music(on: bool, speed := 1.0) -> void:
	_music.pitch_scale = speed
	if on and not _music.playing:
		_music.play()
	elif not on:
		_music.stop()
