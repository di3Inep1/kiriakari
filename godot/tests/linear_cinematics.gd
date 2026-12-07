extends SceneTree

# Windowed integration checks. Run with APPDATA pointing to a fresh
# .godot/qa-cinematics-* directory; never use the player's real saves.
const NightTrain := preload("res://scripts/night_train.gd")
const TIMEOUT_MS := 12000
var game
var rules: StoryRules
var failed := false

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, label: String) -> bool:
	if condition:
		print("PASS: " + label)
	else:
		failed = true
		printerr("FAIL: " + label)
	return condition

func wait_for(condition: Callable, label: String, timeout_ms := TIMEOUT_MS) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return require(condition.call(), label)

func button(caption: String) -> Button:
	for node: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if node.text == caption:
			return node as Button
	return null

func press(caption: String) -> bool:
	var target := button(caption)
	if not require(is_instance_valid(target) and target.is_visible_in_tree() and not target.disabled,
		"Enabled visible button: " + caption):
		return false
	target.pressed.emit()
	return true

func drain_dialogue() -> bool:
	# Use the real dialogue action and let container layout settle between lines.
	# Finish typing via the player's normal skip action, without bypassing callbacks.
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while game.hud.dialog and Time.get_ticks_msec() < deadline:
		await process_frame
		game.on_action("inspect")
	return require(not game.hud.dialog, "Dialogue completed through the inspect action")

func fixture(step: String, zone: String, era := "present", flags := {}) -> void:
	game.show_home()
	rules.reset()
	rules.state.linear_step = step
	rules.state.zone = zone
	rules.state.player = rules.maps[zone].spawn.duplicate()
	rules.state.flags = flags.duplicate(true)
	if era != "present":
		rules.unlock_era(era)
		rules.state.phase = "echo"
		rules.state.era = era
	game.begin_play(false)

func saved_state() -> Dictionary:
	var stored: Variant = SaveFile.read(LinearPreview.SAVE_PATH, game.linear_preview.valid_save)
	return stored if stored is Dictionary else {}

func resume_preview() -> bool:
	game.show_home()
	return press("线性章节试玩") and press("继续试玩")

func closeup_visible() -> bool:
	return not game.hud.overlay.find_children("InvestigationCloseup", "TextureRect", true, false).is_empty()

func train_arrival() -> void:
	fixture("arrival", "prologue-train", "present", {"proAgreed": true})
	await process_frame
	if not require(game.map.carriage_air != null and not game.instant_cinematics(), "Train fixture uses live normal-motion carriage"):
		return
	game.linear_preview.interact("go-station-from-train")
	if not require(rules.state.zone == "prologue-train" and not rules.flag("linearTrainArrived"), "The door cannot leave before arrival"):
		return
	game.linear_preview.interact("trn-aoi")
	if not require(game.hud.dialog and game.active_dialogue[0][0] == "澪", "Approaching Aoi starts the group conversation"):
		return
	if not await drain_dialogue():
		return
	var token: int = game.cutscene_token
	var tile: Vector2i = game.from
	var started := Time.get_ticks_msec()
	if not require(NightTrain.remaining(rules.state.flags).is_empty() and game.in_cutscene and game.score.train_muffled
		and not rules.flag("linearTrainArrived"), "One group conversation commits all four talks and starts the arrival beat"):
		return
	await create_timer(0.35).timeout
	var mist: ShaderMaterial = game.map.carriage_air.material
	var partial := float(mist.get_shader_parameter("arrival"))
	if not require(partial > 0.0 and partial < 1.0 and game.in_cutscene and not game.hud.dialog,
		"The carriage mist animates before the announcement"):
		return
	# Inject the application notification deterministically into the actual game node.
	# This exercises the focus-loss/save path without relying on OS window switching.
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var checkpoint := saved_state()
	require(game.cutscene_token == token and game.in_cutscene and game.from == tile
		and NightTrain.remaining(checkpoint.get("flags", {})).is_empty(),
		"Focus-out preserves the active cinematic token and saves the group checkpoint")
	game.on_action("inspect")
	game.on_action("bag")
	require(not game.hud.panel_open and game.from == tile, "Arrival beat rejects exploration actions")
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene,
		"Announcement appears after the focus-out arrival beat"):
		return
	print("Train beat elapsed: %d ms" % (Time.get_ticks_msec() - started))
	require(Time.get_ticks_msec() - started >= 1950 and is_equal_approx(float(mist.get_shader_parameter("arrival")), 1.0),
		"Arrival uses the real roughly 2.1-second beat and completes the mist tween")
	if not await drain_dialogue():
		return
	if not await wait_for(closeup_visible, "Arrival CG opens after its curtain beat"):
		return
	require(rules.flag("linearTrainArrived") and "cg-prologueTrain" in rules.state.seen,
		"The announcement commits the arrival flag and CG")
	if not press("继续"):
		return
	if not await wait_for(func(): return not game.hud.panel_open and not game.in_cutscene, "Arrival CG fades back to exploration"):
		return
	if not resume_preview():
		return
	await process_frame
	require(rules.state.zone == "prologue-train" and rules.flag("linearTrainArrived") and not game.hud.panel_open
		and not game.in_cutscene and game.score.train_muffled
		and is_equal_approx(float(game.map.carriage_air.material.get_shader_parameter("arrival")), 1.0),
		"Resuming the arrived train keeps its atmosphere without replaying the announcement")

func dv_playback() -> void:
	fixture("dry_well", "town", "0715", {"prologueDone": true, "townReached": true,
		"linearFirstRecording": true, "linearPhotoTouched": true})
	game.score.set_sfx_enabled(true)
	game.linear_preview.interact("well")
	if not await drain_dialogue():
		return
	var play := button("播放")
	var done := button("对照井口")
	var tapes: Array[Node] = game.hud.overlay.find_children("*", "AudioStreamPlayer", true, false)
	if not require(is_instance_valid(play) and is_instance_valid(done) and not done.visible and done.disabled,
		"DV completion is hidden and disabled before playback"):
		return
	if not require(tapes.size() == 1 and not (tapes[0] as AudioStreamPlayer).playing, "DV tape starts paused"):
		return
	var tape := tapes[0] as AudioStreamPlayer
	var started := Time.get_ticks_msec()
	if not press("播放"):
		return
	await create_timer(1.0).timeout
	require(tape.playing and play.disabled and done.disabled and not done.visible and not rules.flag("linearRainReplayed"),
		"After one real second DV playback still locks replay and progression")
	if not await wait_for(func(): return done.visible and not done.disabled, "DV unlocks completion after playback"):
		return
	var elapsed := Time.get_ticks_msec() - started
	print("DV playback elapsed: %d ms" % elapsed)
	require(elapsed >= 2500 and not tape.playing and play.text == "再听一次" and not play.disabled and not rules.flag("linearRainReplayed"),
		"The 2.6-second playback gate runs in real time; playback alone does not commit progress")
	if not press("对照井口"):
		return
	require(rules.flag("linearRainReplayed") and saved_state().get("flags", {}).get("linearRainReplayed", false),
		"Confirming completed playback commits the rain evidence to disk")
	game.score.set_sfx_enabled(false)

func chapter_end() -> void:
	fixture("discovery", "town", "present", {"prologueDone": true, "townReached": true,
		"linearWellSearched": true, "linearShutterSearched": true, "linearAoiByWell": true})
	game.linear_preview.interact("well")
	if not await drain_dialogue():
		return
	if not await wait_for(closeup_visible, "The discovery opens Aoi's pendant CG"):
		return
	if not press("继续"):
		return
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "CG fades into the final dialogue"):
		return
	if not await drain_dialogue():
		return
	var started := Time.get_ticks_msec()
	var checkpoint := saved_state()
	if not require(game.in_cutscene and rules.state.linear_step == "complete" and rules.flag("linearPendantFound")
		and checkpoint.get("linear_step") == "complete" and checkpoint.get("flags", {}).get("linearPendantFound", false),
		"The final dialogue commits the completion checkpoint before the chapter fade"):
		return
	await create_timer(0.35).timeout
	require(game.in_cutscene and not game.hud.panel_open and game.map.blackout_mix > 0.0,
		"Chapter blackout animates before the end card")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not await wait_for(func(): return game.hud.panel_open and not game.in_cutscene and is_instance_valid(button("返回标题")),
		"The end card appears after focus-out during the blackout"):
		return
	print("Chapter blackout elapsed: %d ms" % (Time.get_ticks_msec() - started))
	require(Time.get_ticks_msec() - started >= 1150 and game.hud.overlay.modulate.a < 1.0,
		"The chapter uses a real blackout beat followed by an overlay fade")
	if not await wait_for(func(): return is_equal_approx(game.hud.overlay.modulate.a, 1.0), "The chapter end card finishes fading in"):
		return
	if not press("返回标题") or not press("线性章节试玩") or not press("继续试玩"):
		return
	await process_frame
	require(rules.state.linear_step == "complete" and rules.flag("linearPendantFound") and game.hud.panel_open
		and not game.in_cutscene and is_instance_valid(button("返回标题")) and game.map.blackout_mix == 1.0,
		"Resuming the completed chapter restores the end card directly")

func run() -> void:
	var user_dir := OS.get_user_data_dir().replace("\\", "/")
	if not require("/qa-cinematics-" in user_dir and not FileAccess.file_exists(LinearPreview.SAVE_PATH),
		"A fresh isolated QA user directory is required: " + user_dir):
		quit(1)
		return
	if not require(DisplayServer.get_name() != "headless" and Engine.time_scale == 1.0,
		"Tests require a real window and normal engine time"):
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	rules = game.rules
	AudioServer.set_bus_mute(0, true)
	game.score.set_enabled(false)
	if not require(game.is_processing() and not game.reduced_motion and not game.map.reduced_motion and not game.hud.reduced_motion,
		"Game processing and normal motion stay enabled"):
		quit(1)
		return
	await train_arrival()
	if not failed:
		await dv_playback()
	if not failed:
		await chapter_end()
	game.free()
	quit(1 if failed else 0)
