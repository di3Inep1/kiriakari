class_name GameScore
extends Node

const AMBIENCE := preload("res://content/score.wav")
const HARMONICS := preload("res://content/score-echo.wav")
const CHIME := preload("res://content/chime.wav")
const BELL := preload("res://content/bell.wav")
const WHISPER := preload("res://content/whisper.wav")
const TICK := preload("res://content/tick.wav")
const ERA := preload("res://content/era.wav")

const AMBIENCE_MODES := ["normal", "soft", "off"]
const AMBIENCE_LABELS := {"normal": "正常", "soft": "轻声", "off": "关闭"}

var primary := AudioStreamPlayer.new()
var memory := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var enabled := true
var ambience_mode := "normal"
var sfx_enabled := true
var echo := false
var duck := 0.0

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

func apply_preferences(preferences: Dictionary) -> void:
	var saved_ambience: Variant = preferences.get("ambience")
	if saved_ambience is String and saved_ambience in AMBIENCE_MODES:
		ambience_mode = saved_ambience
	elif preferences.has("sound"):
		ambience_mode = "normal" if preferences.sound == true else "off"
	if preferences.has("sfx"):
		sfx_enabled = preferences.sfx == true
	elif preferences.has("sound") and not preferences.has("ambience"):
		sfx_enabled = preferences.sound == true
	enabled = ambience_mode != "off" or sfx_enabled
	if ambience_mode == "off":
		primary.stop()
		memory.stop()
	if not sfx_enabled:
		effects.stop()

func start() -> void:
	if ambience_mode != "off" and not primary.playing:
		primary.play()
		memory.play()

func set_suspended(suspended: bool) -> void:
	for player: AudioStreamPlayer in [primary, memory, effects]:
		if player.playing:
			player.stream_paused = suspended

func set_enabled(value: bool) -> void:
	ambience_mode = "normal" if value else "off"
	sfx_enabled = value
	enabled = value
	if value:
		start()
	else:
		primary.stop()
		memory.stop()
		effects.stop()

func set_ambience_mode(mode: String) -> void:
	if mode not in AMBIENCE_MODES:
		return
	ambience_mode = mode
	enabled = ambience_mode != "off" or sfx_enabled
	if ambience_mode == "off":
		primary.stop()
		memory.stop()
	else:
		start()

func cycle_ambience_mode() -> String:
	var next_index := (AMBIENCE_MODES.find(ambience_mode) + 1) % AMBIENCE_MODES.size()
	set_ambience_mode(AMBIENCE_MODES[next_index])
	return ambience_mode

func ambience_label() -> String:
	return AMBIENCE_LABELS.get(ambience_mode, "正常")

func set_sfx_enabled(value: bool) -> void:
	sfx_enabled = value
	enabled = ambience_mode != "off" or sfx_enabled
	if not sfx_enabled:
		effects.stop()

func set_duck(amount: float) -> void:
	duck = clampf(amount, 0.0, 1.0)

func cue(bell: bool = false) -> void:
	play_sfx("bell" if bell else "chime")

func play_sfx(kind: String) -> void:
	if not sfx_enabled:
		return
	match kind:
		"bell": effects.stream = BELL
		"whisper": effects.stream = WHISPER
		"tick": effects.stream = TICK
		"era": effects.stream = ERA
		_: effects.stream = CHIME
	effects.play()

func _process(delta: float) -> void:
	if ambience_mode == "off" or not primary.playing or primary.stream_paused:
		return
	var base_db := (0.0 if ambience_mode == "normal" else -9.0) - duck * 16.0
	var target := (base_db - 3.0) if echo else -60.0
	memory.volume_db = move_toward(memory.volume_db, target, delta * 75.0)
	primary.volume_db = move_toward(primary.volume_db, base_db, delta * 80.0)
