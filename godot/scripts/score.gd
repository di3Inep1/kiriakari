class_name GameScore
extends Node

const AMBIENCE := preload("res://content/score.wav")
const HARMONICS := preload("res://content/score-echo.wav")
const CHIME := preload("res://content/chime.wav")
const BELL := preload("res://content/bell.wav")

var primary := AudioStreamPlayer.new()
var memory := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var enabled := true
var echo := false

func _ready() -> void:
	_loop(primary, AMBIENCE)
	_loop(memory, HARMONICS)
	effects.max_polyphony = 3
	add_child(effects)

func _loop(player: AudioStreamPlayer, source: AudioStreamWAV) -> void:
	var sample := source.duplicate() as AudioStreamWAV
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_begin = 0
	sample.loop_end = roundi(sample.get_length() * sample.mix_rate)
	player.stream = sample
	player.volume_db = -60.0
	add_child(player)

func start() -> void:
	if enabled and not primary.playing:
		primary.play()
		memory.play()

func set_suspended(suspended: bool) -> void:
	for player: AudioStreamPlayer in [primary, memory, effects]:
		if player.playing:
			player.stream_paused = suspended

func set_enabled(value: bool) -> void:
	enabled = value
	if enabled:
		start()
	else:
		primary.stop()
		memory.stop()
		effects.stop()

func cue(bell: bool = false) -> void:
	if enabled:
		effects.stream = BELL if bell else CHIME
		effects.play()

func _process(delta: float) -> void:
	var target := -3.0 if echo else -60.0
	memory.volume_db = move_toward(memory.volume_db, target, delta * 75.0)
	primary.volume_db = move_toward(primary.volume_db, 0.0, delta * 80.0)
