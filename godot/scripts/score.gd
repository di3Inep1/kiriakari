class_name GameScore
extends Node

const AMBIENCE := preload("res://content/score.wav")
const HARMONICS := preload("res://content/score-echo.wav")
const RAIN := preload("res://content/rain.wav")
const HEARTBEAT := preload("res://content/heartbeat.wav")
const CHIME := preload("res://content/chime.wav")
const BELL := preload("res://content/bell.wav")
const WHISPER := preload("res://content/whisper.wav")
const TICK := preload("res://content/tick.wav")
const ERA := preload("res://content/era.wav")
const STEP_STONE := preload("res://content/step_stone.wav")
const STEP_WOOD := preload("res://content/step_wood.wav")
const DOOR := preload("res://content/door.wav")
const SCHOOL_DOUBLE := preload("res://content/school-double.wav")
const SCHOOL_LONG := preload("res://content/school-long.wav")
const PICKUP := preload("res://content/pickup.wav")
const MATCH_SFX := preload("res://content/match.wav")
const STATIC_SFX := preload("res://content/static.wav")
const PAGE := preload("res://content/page.wav")
const CLASSROOM := preload("res://content/score-classroom.wav")
const DEPARTURE := preload("res://content/score-departure.wav")
const TRAIN := preload("res://content/train-carriage.wav")
const TRAIN_TUNNEL := preload("res://content/train-tunnel.wav")
const TITLE_PIANO := preload("res://content/title-flaxen-hair.ogg")
const TRUE_TITLE_PIANO := preload("res://content/title-gnossienne-1.ogg")

enum Scene { TITLE, CLASSROOM, TRAIN, EXPLORATION, DEPARTURE, END_CARD, ENDING, CHAPTER_SILENCE }
const AMBIENCE_MODES := ["normal", "soft", "off"]
const AMBIENCE_LABELS := {"normal": "正常", "soft": "轻声", "off": "关闭"}
const SFX_POOL_SIZE := 6

var primary := AudioStreamPlayer.new()
var memory := AudioStreamPlayer.new()
var rain_player := AudioStreamPlayer.new()
var river_player := AudioStreamPlayer.new()
var river_level := 0.0
var heart_player := AudioStreamPlayer.new()
var classroom_player := AudioStreamPlayer.new()
var train_player := AudioStreamPlayer.new()
var departure_player := AudioStreamPlayer.new()
var title_player := AudioStreamPlayer.new()
var beds: Array[AudioStreamPlayer] = []
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_cursor := 0
var enabled := true
var ambience_mode := "normal"
var sfx_enabled := true
var echo := false
var duck := 0.0
var rain_target := 0.0
var heart_target := 0.0
var heart_pitch := 1.0
var scene := Scene.TITLE
var train_muffled := false
var heart_active := true
var rain_under_dialogue := false
var dialogue_active := false
var title_true_ending := false

func _ready() -> void:
	_loop(primary, AMBIENCE)
	_loop(memory, HARMONICS)
	_loop(rain_player, RAIN)
	_loop(river_player, preload("res://content/east-bank-current.wav"))
	rain_player.bus = &"Rain"
	_loop(heart_player, HEARTBEAT)
	_loop(classroom_player, CLASSROOM)
	_loop(train_player, TRAIN)
	departure_player.stream = DEPARTURE
	add_child(departure_player)
	set_title_theme(false)
	add_child(title_player)
	for _i: int in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		sfx_pool.append(p)
		add_child(p)

func _loop(player: AudioStreamPlayer, source: AudioStreamWAV) -> void:
	var sample := source.duplicate() as AudioStreamWAV
	sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sample.loop_begin = 0
	sample.loop_end = roundi(sample.get_length() * sample.mix_rate)
	player.stream = sample
	player.volume_db = -60.0
	add_child(player)
	beds.append(player)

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
		_stop_ambience()
	if not sfx_enabled:
		_stop_sfx()

func _stop_ambience() -> void:
	for player: AudioStreamPlayer in beds:
		player.stop()
		player.volume_db = -60.0
	departure_player.stop()
	title_player.stop()
	title_player.volume_db = -60.0

func _stop_sfx() -> void:
	for player: AudioStreamPlayer in sfx_pool:
		player.stop()

func start() -> void:
	if ambience_mode == "off":
		return
	for player: AudioStreamPlayer in beds:
		if not player.playing and player != river_player:
			player.play()
	if scene == Scene.TITLE and not title_player.playing:
		title_player.play()

func set_suspended(suspended: bool) -> void:
	for player: AudioStreamPlayer in beds:
		if player.playing:
			player.stream_paused = suspended
	if departure_player.playing:
		departure_player.stream_paused = suspended
	if title_player.playing:
		title_player.stream_paused = suspended
	for player: AudioStreamPlayer in sfx_pool:
		if player.playing:
			player.stream_paused = suspended

func set_enabled(value: bool) -> void:
	ambience_mode = "normal" if value else "off"
	sfx_enabled = value
	enabled = value
	if value:
		start()
	else:
		_stop_ambience()
		_stop_sfx()

func set_ambience_mode(mode: String) -> void:
	if mode not in AMBIENCE_MODES:
		return
	ambience_mode = mode
	enabled = ambience_mode != "off" or sfx_enabled
	if ambience_mode == "off":
		_stop_ambience()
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
		_stop_sfx()

func set_duck(amount: float) -> void:
	duck = clampf(amount, 0.0, 1.0)

func set_scene(next_scene: Scene) -> void:
	if scene == next_scene:
		return
	scene = next_scene
	train_muffled = false
	departure_player.stop()
	if scene == Scene.END_CARD and ambience_mode != "off":
		departure_player.volume_db = -2.0 if ambience_mode == "normal" else -11.0
		departure_player.play()

func set_environment(rain_level: float, heart_level: float, heart_speed := 1.0) -> void:
	rain_target = clampf(rain_level, 0.0, 1.0)
	heart_target = clampf(heart_level, 0.0, 1.0)
	heart_pitch = clampf(heart_speed, 0.85, 1.35)

func set_title_theme(true_ending: bool) -> void:
	if title_player.stream != null and title_true_ending == true_ending:
		return
	title_true_ending = true_ending
	title_player.stop()
	var source := TRUE_TITLE_PIANO if true_ending else TITLE_PIANO
	var piano := source.duplicate() as AudioStreamOggVorbis
	piano.loop = true
	title_player.stream = piano
	title_player.volume_db = -60.0

func cue(bell: bool = false) -> void:
	play_sfx("bell" if bell else "chime")

func _next_voice() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in sfx_pool:
		if not player.playing:
			return player
	var chosen := sfx_pool[sfx_cursor % sfx_pool.size()]
	sfx_cursor = (sfx_cursor + 1) % sfx_pool.size()
	return chosen

func stop_school_signal() -> void:
	for player in sfx_pool:
		if player.playing and player.stream in [SCHOOL_DOUBLE, SCHOOL_LONG]:
			player.stop()

func play_sfx(kind: String, volume_offset_db := 0.0, pitch_jitter := -1.0) -> void:
	if not sfx_enabled or sfx_pool.is_empty():
		return
	var stream: AudioStreamWAV = CHIME
	var base_db := 0.0
	var jitter := 0.0
	match kind:
		"bell": stream = BELL
		"whisper":
			stream = WHISPER
			base_db = -1.5
		"tick":
			stream = TICK
			base_db = -2.0
			jitter = 0.05
		"era": stream = ERA
		"step_stone":
			stream = STEP_STONE
			base_db = -9.5
			jitter = 0.09
		"step_woodland":
			stream = preload("res://content/step-woodland.wav")
			base_db = -9.5
			jitter = 0.08
		"step_wood":
			stream = STEP_WOOD
			base_db = -8.5
			jitter = 0.08
		"door":
			stream = DOOR
			base_db = -4.5
			jitter = 0.04
		"pickup":
			stream = PICKUP
			base_db = -3.0
		"match":
			stream = MATCH_SFX
			base_db = -2.0
		"static":
			stream = STATIC_SFX
			base_db = -2.5
		"page":
			stream = PAGE
			base_db = -11.0
			jitter = 0.07
		"train_tunnel":
			stream = TRAIN_TUNNEL
			base_db = -12.0
		"passing_car":
			stream = preload("res://content/passing-car.wav")
			base_db = -5.0
		"window_knocks":
			stream = preload("res://content/window-knocks.wav")
			base_db = -4.0
		"school_double":
			stop_school_signal()
			stream = SCHOOL_DOUBLE
			base_db = -3.0
		"school_long":
			stop_school_signal()
			stream = SCHOOL_LONG
			base_db = -3.0
		"train_horn":
			stream = preload("res://content/train-horn.wav")
			base_db = -9.0
		_:
			stream = CHIME
	if pitch_jitter >= 0.0:
		jitter = pitch_jitter
	var voice := _next_voice()
	voice.stream = stream
	voice.volume_db = base_db + volume_offset_db
	voice.pitch_scale = 1.0 + randf_range(-jitter, jitter) if jitter > 0.0 else 1.0
	voice.play()

func _process(delta: float) -> void:
	if ambience_mode == "off" or not primary.playing or primary.stream_paused:
		return
	var mode_db := 0.0 if ambience_mode == "normal" else -9.0
	var trim := mode_db - duck * 16.0
	var river_db := -60.0
	if scene == Scene.EXPLORATION and river_level > 0.0:
		if not river_player.playing: river_player.play()
		river_db = maxf(-60.0,linear_to_db(river_level) + trim)
	river_player.volume_db = move_toward(river_player.volume_db,river_db,delta*40.0)
	if river_player.playing and river_db == -60.0 and river_player.volume_db <= -60.0:
		river_player.stop()
	var fog := scene == Scene.EXPLORATION and heart_target > 0.01
	var music_db := -60.0
	match scene:
		Scene.EXPLORATION: music_db = trim - (13.0 if fog else 2.0)
		Scene.ENDING: music_db = trim - 9.0
	var title_db := trim + (-2.0 if title_true_ending else 2.0) if scene == Scene.TITLE else -60.0
	title_player.volume_db = move_toward(title_player.volume_db, title_db, delta * 52.0)
	if scene != Scene.TITLE and title_player.playing and title_player.volume_db <= -60.0:
		title_player.stop()
	var echo_db := music_db - 4.0 if echo and not fog and music_db > -56.0 else -60.0
	memory.volume_db = move_toward(memory.volume_db, echo_db, delta * 52.0)
	primary.volume_db = move_toward(primary.volume_db, music_db, delta * 52.0)
	var classroom_db := trim - 1.0 if scene == Scene.CLASSROOM else -60.0
	classroom_player.volume_db = move_toward(classroom_player.volume_db, classroom_db, delta * 49.0)
	var train_db := -60.0
	if scene == Scene.TRAIN:
		train_db = -60.0 if train_muffled else trim - 7.0
		if dialogue_active:
			train_db -= 4.0
	elif scene == Scene.DEPARTURE:
		train_db = trim - 14.0
	train_player.volume_db = move_toward(train_player.volume_db, train_db, delta * 65.0)
	var rain_db := -60.0
	if scene == Scene.EXPLORATION and rain_target > 0.01:
		rain_db = lerpf(-34.0, -13.0, rain_target) + mode_db - duck * 8.0
		if rain_under_dialogue:
			rain_db -= 5.0
		if fog:
			rain_db -= 8.0
	rain_player.volume_db = move_toward(rain_player.volume_db, rain_db, delta * 36.0)
	var heart_db := lerpf(-26.0, -10.0, heart_target) + mode_db if fog and heart_active else -60.0
	heart_player.volume_db = move_toward(heart_player.volume_db, heart_db, delta * 45.0)
	heart_player.pitch_scale = move_toward(heart_player.pitch_scale, heart_pitch, delta * 0.8)
