extends SceneTree

# Windowed integration checks. Run with APPDATA pointing to a fresh
# .godot/qa-cinematics-* directory; never use the player's real saves.
const NightTrain := preload("res://scripts/night_train.gd")
const Investigation := preload("res://scripts/investigation_viewer.gd")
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

func continue_to_line(cue: String) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while game.hud.dialog and Time.get_ticks_msec() < deadline:
		if str(game.active_dialogue[game.dialogue_at][1]).begins_with(cue):
			return true
		await process_frame
		game.on_action("inspect")
	return require(false, "Dialogue did not reach " + cue)

func shows_still(file: String) -> bool:
	var picture: TextureRect = game.hud.closeup_picture
	return is_instance_valid(picture) and picture.is_visible_in_tree() and picture.name == "DialogueStill" \
		and picture.texture.resource_path == "res://content/" + file \
		and picture.get_rect().is_equal_approx(game.hud.scene_rect)

func fixture(step: String, zone: String, era := "present", flags := {}) -> void:
	game.show_home()
	rules.reset()
	rules.state.linear_step = step
	rules.state.zone = zone
	rules.state.player = rules.maps[zone].spawn.duplicate()
	rules.state.flags = flags.duplicate(true)
	if step == "discovery":
		rules.state.flags.lampFound = true
		rules.state.flags.lantern = true
		rules.state.solved = ["station"]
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

func formal_art(texture: Texture2D, file: String, dimensions: Vector2i) -> bool:
	return require(is_instance_valid(texture)
		and texture.resource_path == "res://content/investigation/" + file
		and Vector2i(texture.get_size()) == dimensions, "Loaded formal investigation texture: " + file)

func capture_investigation(name: String) -> void:
	if not "--capture-investigation" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://.godot/qa-stage17-" + name + ".png")
	require(root.get_texture().get_image().save_png(path) == OK, "Captured investigation: " + name)
	# Encoding the screenshot can stall one frame; do not let that stall
	# contribute to the next short animation timing probe.
	await process_frame
	await process_frame

func investigation_modes() -> void:
	fixture("arrival", "prologue-school")
	game.linear_preview.interact("pro-board")
	await process_frame
	var view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(is_instance_valid(view) and view.kind == "map" and not view.back and not rules.flag("proAgreed"),
		"Classroom board opens an optional map without starting the agreement"):
		return
	if not formal_art(view.asset, "map-front.png", Vector2i(1200, 900)):
		return
	if not require(view.size.y > game.hud.root.size.y * .55 and view.framing().size == Vector2(1200, 900), "The map uses a larger, aspect-correct reading area"):
		return
	await capture_investigation("map")
	if not press("翻面"):
		return
	if not require(view.animating and not view.back and button("翻面").disabled
		and button("放大 / 还原").disabled and button("继续").disabled,
		"Map immediately locks controls when a turn begins"):
		return
	if not await wait_for(func(): return view.animating and not view.back and view.page_fold > .035 and view.page_fold < .999,
		"Map folds before swapping during the animation", 1000):
		return
	button("翻面").pressed.emit()
	button("继续").pressed.emit()
	game.handle_back()
	require(game.hud.panel_open and view.animating and not view.back, "Repeated input and back cannot interrupt a turning page")
	if not await wait_for(func(): return view.back and view.animating, "Map swaps sides at the narrow midpoint"):
		return
	if not await wait_for(func(): return not view.animating and not button("继续").disabled, "Map unfolds and unlocks controls"):
		return
	if not press("放大 / 还原"):
		return
	if not formal_art(view.asset, "map-back.png", Vector2i(1200, 900)):
		return
	view.move_pan(Vector2(40, 20))
	require(view.back and view.zoom > 1.0 and view.pan.length() > 0.0, "Map turns over, zooms and pans")
	view.move_pan(Vector2(100000, 100000))
	require(view.pan.is_equal_approx(view.pan_limit()), "Map pan is bounded by actual scaled paper edges")
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	view._gui_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.relative = Vector2(-30, -30)
	var previous_pan: Vector2 = view.pan
	view._gui_input(drag)
	touch.pressed = false
	view._gui_input(touch)
	require(view.pan != previous_pan and view.touch_index == -1, "Touch drag pans the enlarged map and releases cleanly")
	if not press("放大 / 还原"):
		return
	require(view.zoom == 1.0 and view.pan == Vector2.ZERO, "Restoring map scale centers the page")
	game.reduced_motion = true
	if not press("翻面"):
		return
	require(not view.back and not view.animating and view.page_fold == 1.0 and not button("继续").disabled, "Reduced-motion map flips instantly")
	game.reduced_motion = false
	if not press("继续"):
		return
	game.linear_preview.interact("pro-riku")
	if not await drain_dialogue():
		return
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(is_instance_valid(view) and view.kind == "charm" and not view.rusty and not rules.flag("proTalkedRiku"),
		"Clean charm opens before the classroom conversation is committed"):
		return
	if not formal_art(view.asset, "charm-clean.png", Vector2i(768, 768)) or not formal_art(view.lens, "charm-lens.png", Vector2i(768, 768)):
		return
	var clean_framing: Rect2 = view.framing()
	require(clean_framing.size.x < 768 and clean_framing.size.y < 768 and clean_framing.has_point(Vector2(384, 384)), "Charm framing removes transparent padding without moving its native pivot")
	if not press("转动镜头"):
		return
	await create_timer(.15).timeout
	require(view.angle > 0.0 and view.angle < PI * .75 and button("继续").disabled, "Clean lens rotates gradually and locks continuation")
	if not await wait_for(func(): return not button("继续").disabled, "Clean charm completes its rotation"):
		return
	require(is_equal_approx(view.angle, PI * .75), "The clean lens rotates independently")
	await capture_investigation("charm")
	if not press("继续"):
		return
	require(rules.flag("proTalkedRiku") and not game.hud.panel_open, "Completing the charm returns to exploration")
	game.show_journal()
	var checkpoint := JSON.stringify(rules.state)
	for entry: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if entry.tooltip_text == "回看 · 小相机挂饰":
			entry.pressed.emit()
			break
	if not press("返回手记"):
		return
	require(JSON.stringify(rules.state) == checkpoint, "Reopening the classroom charm in the journal never changes story state")
	game.hud.close()
	game.linear_preview.classroom_agreement()
	if not await drain_dialogue():
		return
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and view.kind == "phone" and not rules.flag("proAgreed"), "The fog-valley phone photo opens before group discussion")
	if not formal_art(view.asset, "phone-fog-valley.png", Vector2i(1200, 900)):
		return
	await process_frame
	await capture_investigation("phone")
	game.hud.set_desktop_mode(false)
	var phone_extent: Vector2 = view.framing().size * view.fit_scale()
	require(phone_extent.x <= view.size.x + .01 and phone_extent.y <= view.size.y + .01 and view.zoom == 1.0,
		"Phone frame fits the available touch-mode view without clipping")
	game.hud.set_desktop_mode(true)
	if not press("继续") or not await drain_dialogue():
		return
	if not await wait_for(closeup_visible, "The classroom agreement still opens its original CG") or not press("继续"):
		return
	if not await wait_for(func(): return game.hud.dialog, "The classroom CG returns to dialogue") or not await drain_dialogue():
		return
	fixture("arrival", "station-office")
	game.linear_preview.interact("ticket-0716")
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and view.kind == "ticket" and not view.punched and not rules.flag("ticketFound"), "The intact ticket opens before the time change")
	if not formal_art(view.asset, "ticket-0716-intact.png", Vector2i(1000, 480)):
		return
	if not press("继续") or not await drain_dialogue():
		return
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "Ticket resonance completes and opens post-transition dialogue") or not await drain_dialogue():
		return
	require(rules.flag("ticketFound") and rules.active_era() == "0716", "Ticket investigation preserves the original era trigger")
	game.score.set_sfx_enabled(true)
	Investigation.ticket_document(game, true, "票根还留在手中。", Callable())
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(view.animating and not view.punched and button("继续").disabled, "Live ticket punch starts with intact paper and locked continuation"):
		return
	if not formal_art(view.asset, "ticket-0716-intact.png", Vector2i(1000, 480)):
		return
	await create_timer(.16).timeout
	require(view.animating and view.ticket_press < 1.0 and not view.punched, "Ticket compresses before the punched corner appears")
	button("继续").pressed.emit()
	game.handle_back()
	require(game.hud.panel_open and view.animating, "Ticket punch cannot be interrupted by repeat input or back")
	if not await wait_for(func(): return view.punched, "Ticket changes to its punched state"):
		return
	if not formal_art(view.asset, "ticket-0716-punched.png", Vector2i(1000, 480)):
		return
	var paper_playing := false
	for voice: AudioStreamPlayer in game.score.sfx_pool:
		paper_playing = paper_playing or (voice.playing and voice.stream == GameScore.PAGE)
	require(paper_playing, "Live punch plays the existing paper sound at the state change")
	if not await wait_for(func(): return not view.animating and not button("继续").disabled, "Ticket punch releases the continuation button"):
		return
	await capture_investigation("ticket")
	if not press("继续"):
		return
	Investigation.ticket_document(game, true, "票根", Callable(), "返回手记", true)
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(view.punched and not view.animating and not button("返回手记").disabled, "Replayed punched ticket is immediately available without animation")
	if not press("返回手记"):
		return
	game.reduced_motion = true
	Investigation.ticket_document(game, true, "票根", Callable())
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(view.punched and not view.animating and not button("继续").disabled, "Reduced-motion ticket punch swaps instantly")
	game.reduced_motion = false
	game.score.set_sfx_enabled(false)
	if not press("继续"):
		return
	rules.state.flags.ticketPunched = true
	game.show_item("ticket0716")
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and view.punched, "The bag shows the punched ticket in July 16")
	if not formal_art(view.asset, "ticket-0716-punched.png", Vector2i(1000, 480)):
		return
	rules.unlock_era("0715")
	rules.state.era = "0715"
	game.show_item("ticket0716")
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and not view.punched, "The same ticket returns intact in July 15")
	if not formal_art(view.asset, "ticket-0716-intact.png", Vector2i(1000, 480)):
		return
	game.hud.close()

func saya_intro() -> void:
	fixture("arrival", "prologue-school")
	await process_frame
	var frame: Rect2 = game.hud.scene_frame.get_rect()
	game.linear_preview.interact("pro-saya")
	if not await drain_dialogue():
		return
	if not await wait_for(func(): return is_instance_valid(game.hud.closeup_picture) and game.hud.overlay.modulate.a >= 0.999,
		"Saya's first personal conversation fades into her CG"):
		return
	require(game.hud.closeup_picture.texture.resource_path == "res://content/cg-prologue-saya.png"
		and game.hud.closeup_picture.get_rect().is_equal_approx(frame) and not game.hud.play.visible,
		"The actual Saya artwork fits the fixed game cell without gameplay buttons")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/saya-intro-cg.png"))
	if not press("继续"):
		return
	if not await wait_for(func(): return not game.hud.panel_open and not game.in_cutscene,
		"Saya's CG fades back to classroom exploration"):
		return
	game.linear_preview.interact("pro-saya")
	require(not game.hud.panel_open and not game.in_cutscene and rules.flag("proTalkedSaya")
		and rules.state.seen.count("cg-prologueSaya") == 1, "Saya's first encounter is not replayed on repeated interaction")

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
	var dialogue_deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while game.hud.dialog and game.dialogue_at < 16 and Time.get_ticks_msec() < dialogue_deadline:
		await process_frame
		game.on_action("inspect")
	var approach_mist: ShaderMaterial = game.map.carriage_air.material
	if not require(game.hud.dialog and game.dialogue_at >= 16
		and float(approach_mist.get_shader_parameter("approach")) >= .65
		and is_zero_approx(float(approach_mist.get_shader_parameter("arrival")))
		and not rules.flag("linearTrainArrived"), "Window lights thin out during conversation without committing arrival"):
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
	if not require(rules.controlled_actor() == 0 and game.map.actors.has("linear-aoi") and not game.map.actors.has("linear-mio"),
		"Mio stays playable while Aoi appears as a separate companion at the well"):
		return
	game.linear_preview.interact("well")
	if not await drain_dialogue():
		return
	if not await wait_for(closeup_visible, "The discovery opens Aoi's pendant CG"):
		return
	if not press("继续"):
		return
	if not await wait_for(func(): return not game.in_cutscene and is_instance_valid(button("试着转动镜头")), "CG fades into the rusted charm investigation"):
		return
	var preview = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(is_instance_valid(preview) and preview.rusty and game.hud.play.visible
		and not game.hud.stick.visible and not rules.flag("linearPendantFound"), "The rusted object is examined independently before story completion"):
		return
	if not formal_art(preview.asset, "charm-rusted.png", Vector2i(768, 768)):
		return
	await capture_investigation("rusted")
	require(preview.framing() == Rect2(48, 16, 580, 544), "Rusted charm retains the same body and pivot framing as the clean charm")
	if not press("试着转动镜头"):
		return
	await create_timer(0.35).timeout
	if not require(is_zero_approx(preview.angle) and is_zero_approx(preview.shake), "The corroded lens refuses to rotate"):
		return
	if not press("继续"):
		return
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "Object investigation returns to the final dialogue"):
		return
	if not await drain_dialogue():
		return
	var started := Time.get_ticks_msec()
	var checkpoint := saved_state()
	if not require(game.in_cutscene and rules.state.linear_step == "complete" and rules.flag("linearPendantFound") and rules.controlled_actor() == 0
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

func bridge_stills() -> void:
	fixture("river_water", "town", "0715", {"linearComparedWell": true})
	game.linear_preview.interact("linear-bridge")
	if not require(shows_still("bridge-footprints-0715-start.png"), "Riku calls out with his shoe covering the print"):
		return
	if not await continue_to_line("桥头积了一层细沙"):
		return
	await capture_investigation("bridge-shoeprint")
	require(shows_still("bridge-footprints-0715-end.png") and not rules.flag("linearBridgeChecked"),
		"Stepping back reveals the aligned footprint before the clue is committed")
	if not await continue_to_line("……他俩没走到这儿"):
		return
	require(shows_still("bridge-footprints-0715-end.png"), "The print remains visible for Riku's question")
	if not await drain_dialogue():
		return
	require(rules.flag("linearBridgeChecked") and not is_instance_valid(game.hud.closeup_picture),
		"Finishing the optional bridge investigation clears the picture and records the clue")

func crane_interlude() -> void:
	if not press("进入间章") or not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "The chapter fades straight to the twins"):
		return
	if not require(game.map.crane_twins.size() == 2 and not game.map.hero.visible and not game.map.lamp.visible
		and game.map.actors.is_empty() and game.from == StoryRules.MIO_AT_EAVES and game.hud.area.text == "童年",
		"Only the two childhood actors appear beneath the eave"):
		return
	await capture_investigation("twins-map-fold")
	if not await continue_to_line("给我看看"):
		return
	require(game.map.crane_twins[0].texture.region.position.y > 0 and game.map.crane_twins[1].texture.region.position.y > 0,
		"Both children lift their folded paper on the map")
	await capture_investigation("twins-map-lift")
	if not await continue_to_line("女孩低下头") or not require(shows_still("cg-crane-wish-start.png"), "The twins' exchange leads into the folding CG"):
		return
	game.hud.finish_typing()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	if not await wait_for(func(): return shows_still("cg-crane-wish.png"), "Space advances to the raised crane on '姐姐，你看'"):
		return
	if not await continue_to_line("那这只先替我们记着"):
		return
	await capture_investigation("crane-promise")
	if not resume_preview() or not require(game.hud.dialog and game.map.crane_twins.size() == 2 and not rules.flag("linearCraneMemory"),
		"An interrupted memory resumes with the two children"):
		return
	if not await drain_dialogue() or not await wait_for(func(): return rules.state.linear_step == "interlude_search" and game.hud.dialog and not game.in_cutscene,
		"Saya calls Mio back to the present at the same eave"):
		return
	if not require(game.from == StoryRules.MIO_AT_EAVES, "Mio wakes at the same eave") \
		or not require(game.map.crane_twins.is_empty() and game.map.hero.visible and is_instance_valid(game.map.saya),
			"Mio and Saya replace the childhood cast") \
		or not require(rules.active_era() == "present" and "葵一个人跑了" in game.active_dialogue[0][1],
			"Saya tells Mio that Aoi ran off"):
		return
	await capture_investigation("eaves-saya")
	if not resume_preview() or not require(game.hud.dialog and "葵一个人跑了" in game.active_dialogue[0][1], "A save during Saya's call repeats the lead"):
		return
	if not await drain_dialogue() or not resume_preview():
		return
	if not require(not game.hud.panel_open and rules.flag("linearInterludeHeardSaya") and rules.controlled_actor() == 0
		and saved_state().get("linear_step") == "interlude_search" and "cg-linearAoiPromise" not in rules.state.seen,
		"The search resumes in exploration before the Chapter 3 CG"):
		return
	# The route suite walks the entire path. Here check the normal interaction and CG transition at its destination.
	var aoi: Vector2i = rules.linear_staged_actors("town")["linear-aoi"]
	for i in 4:
		var beside: Vector2i = aoi - StoryRules.DIRECTIONS[i]
		if rules.is_open("town", beside):
			game.linear_preview.place_player(beside, i)
			break
	game.update_focus()
	if not require(game.focused.get("action") == "linear-aoi", "Mio can speak to Aoi by the south well"):
		return
	await capture_investigation("found-aoi")
	game.on_action("inspect")
	if not await drain_dialogue() or not await wait_for(func(): return closeup_visible() and is_instance_valid(button("继续")) and not game.in_cutscene,
		"Finding Aoi fades into the Chapter 3 opening"):
		return
	require(game.hud.closeup_picture.texture.resource_path == "res://content/cg-linear-aoi-promise.png" and rules.controlled_actor() == 8,
		"The opening CG and the viewpoint switch follow the reunion")
	if not press("继续") or not await wait_for(func(): return game.hud.dialog, "The opening CG returns to the four companions") or not await drain_dialogue():
		return
	require(rules.flag("linearCh3Intro") and rules.state.linear_step == "ch3_route", "The south alley remains the first Chapter 3 investigation")

func active_phone_film(file: String) -> VideoStreamPlayer:
	var film := game.hud.overlay.find_child("Chapter3PhoneVideo", true, false) as VideoStreamPlayer
	if not require(is_instance_valid(film) and film.is_visible_in_tree() and film.is_playing()
		and film.stream is VideoStreamTheora and film.stream.resource_path == "res://content/investigation/" + file,
		"The phone plays the shipped film: " + file):
		return null
	return film

func open_warning_entry() -> bool:
	for entry: Button in game.hud.overlay.find_children("*", "Button", true, false):
		if entry.tooltip_text == "回看 · 红白身影的警告":
			entry.pressed.emit()
			return true
	return require(false, "The recording can be opened from its journal entry")

func sharing_aoi_recording() -> void:
	fixture("ch3_warning", "village-shrine", "0715", {
		"linearCh3DateConfirmed": true, "linearCh3HallOpen": true, "linearCh3RiteSolved": true})
	game.linear_preview.interact("linear-miko")
	if not await drain_dialogue():
		return
	var standby := game.hud.overlay.find_child("Chapter3PhonePicture", true, false) as TextureRect
	if not require(is_instance_valid(standby) and standby.texture.resource_path.ends_with("/phone-miko-warning.png")
		and standby.find_children("*", "VideoStreamPlayer", true, false).is_empty(), "Aoi frames the still before recording") or not press("录制"):
		return
	var film := active_phone_film("phone-miko-warning-full.ogv")
	if not film:
		return
	var subtitle := game.hud.overlay.find_child("Chapter3PhoneSubtitle", true, false) as Label
	if not await wait_for(func(): return film.stream_position > .15, "Aoi's camera starts decoding"):
		return
	var first_frame := film.get_video_texture().get_image().get_data()
	if not require(not first_frame.is_empty() and film.get_video_texture().get_size() == Vector2(720, 960)
		and absf(film.size.x / film.size.y - .75) < .01 and subtitle.text.begins_with("红白身影：快回去")
		and button("继续").disabled and not rules.flag("linearCh3WarningRecorded"), "The portrait recording holds the opening subtitle and story gate"):
		return
	if not await wait_for(func(): return subtitle.text.begins_with("葵：为什么") and film.stream_position >= 2.1, "The second subtitle follows the film"):
		return
	await capture_investigation("phone-warning-record")
	if not await wait_for(func(): return subtitle.text.begins_with("红白身影：别分开") and film.stream_position >= 3.7, "The last subtitle starts on the turn"):
		return
	if not await wait_for(func(): return not button("继续").disabled, "The full recording ends before confirmation"):
		return
	var tail := film.get_video_texture().get_image().get_data()
	await create_timer(.16).timeout
	if not require(not film.is_playing() and not tail.is_empty() and tail != first_frame and tail == film.get_video_texture().get_image().get_data()
		and not rules.flag("linearCh3WarningRecorded"), "The final decoded image holds while Aoi waits to confirm"):
		return
	await capture_investigation("phone-warning-end")
	if not press("继续") or not await drain_dialogue():
		return
	if not require(rules.state.linear_step == "ch3_share" and saved_state().get("flags", {}).get("linearCh3WarningRecorded", false)
		and not rules.flag("linearCh3WarningShared"), "Confirming the recording saves it before the group sees it"):
		return
	game.linear_preview.interact("linear-soma")
	if not await drain_dialogue() or not await wait_for(func(): return closeup_visible() and game.hud.overlay.modulate.a >= .999, "Aoi urgently shows the full forest CG"):
		return
	var art: TextureRect = game.hud.closeup_picture
	if not require(art.texture.resource_path == "res://content/cg-linear-aoi-warning.png" and art.texture.get_size() == Vector2(1920,1080), "The forest scene uses the full revised painting"):
		return
	var zooming := func() -> bool:
		var amount: Variant = art.material.get_shader_parameter("approach") if art.material else null
		return amount is float and amount > 0.1
	if not press("继续") or not await wait_for(zooming, "The camera moves toward the phone glass"):
		return
	var meters := func(): return game.hud.overlay.find_child("Chapter3PhoneProgress", true, false) as ProgressBar
	if not await wait_for(func(): return is_instance_valid(meters.call()), "The zoom cuts into Aoi's local recording"):
		return
	var meter: ProgressBar = meters.call()
	film = active_phone_film("phone-miko-warning-turn.ogv")
	subtitle = game.hud.overlay.find_child("Chapter3PhoneSubtitle", true, false) as Label
	if not film or not require(is_equal_approx(meter.max_value, 1.9) and button("继续").disabled
		and subtitle.text.begins_with("红白身影：别分开"), "The group sees just the turn with its matching subtitle"):
		return
	if not await wait_for(func(): return not button("继续").disabled, "The short excerpt plays to completion") or not press("继续") or not await drain_dialogue():
		return
	require(rules.state.linear_step == "ch3_shop" and rules.flag("linearCh3WarningShared"), "The shared warning sends the party to the shop")
	game.show_journal()
	if not open_warning_entry() or not press("播放"):
		return
	film = active_phone_film("phone-miko-warning-full.ogv")
	if not film:
		return
	meter = meters.call()
	if not require(is_instance_valid(meter) and is_equal_approx(meter.max_value,5.6), "Journal playback retains the entire recording"):
		return
	if not await wait_for(func(): return not button("返回手记").disabled, "The full recording finishes before returning to the journal") or not press("返回手记"):
		return
	game.reduced_motion = true
	if not open_warning_entry() or not press("播放"):
		return
	subtitle = game.hud.overlay.find_child("Chapter3PhoneSubtitle", true, false) as Label
	require(game.hud.overlay.find_children("*", "VideoStreamPlayer", true, false).is_empty() and subtitle.text.split("\n").size() == 3
		and not button("返回手记").disabled, "Reduced motion shows the still and the full transcript immediately")
	game.reduced_motion = false
	if not press("返回手记"):
		return
	require(rules.state.linear_step == "ch3_shop" and not rules.flag("linearCh3DeliveryMatched"), "Reading the recording leaves the shop inquiry pending")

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
	await saya_intro()
	if not failed:
		await investigation_modes()
	if not failed:
		await train_arrival()
	if not failed:
		await dv_playback()
	if not failed:
		await bridge_stills()
	if not failed:
		await chapter_end()
	if not failed:
		await crane_interlude()
	if not failed:
		await sharing_aoi_recording()
	game.free()
	quit(1 if failed else 0)
