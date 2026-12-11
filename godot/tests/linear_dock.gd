extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, label: String) -> void:
	if not condition:
		failed = true
		printerr("FAIL: " + label)
	else:
		print("PASS: " + label)

func outside_scene(hud: GameHUD, control: Control) -> bool:
	return not hud.scene_frame.get_global_rect().intersects(control.get_global_rect())

func feed_pointer(event: InputEvent) -> void:
	# Go through Godot's touch-to-mouse emulation as a phone does.
	Input.parse_input_event(event.xformed_by(root.get_final_transform()))
	Input.flush_buffered_events()

func finger(point: Vector2, down: bool, canceled := false, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.index = index
	event.pressed = down
	event.canceled = canceled
	feed_pointer(event)

func tap(point: Vector2) -> void:
	finger(point, true)
	finger(point, false)

func check_touch_dialogue(game) -> void:
	var hud: GameHUD = game.hud
	var rules: StoryRules = game.rules
	rules.reset()
	rules.state.linear_step = "arrival"
	rules.state.zone = "prologue-train"
	rules.state.player = rules.maps["prologue-train"].spawn.duplicate()
	rules.state.flags = {"proAgreed": true}
	game.begin_play(false)
	hud.set_desktop_mode(false)
	hud.show_notice("")
	game.linear_preview.place_player(Vector2i(12, 5), 3)
	game.update_focus()
	await process_frame
	var inspect := hud.inspect.get_global_rect()
	require(game.focused.get("action") == "trn-laptop", "Touch fixture faces a repeatable two-line conversation")
	await capture_grid("07-touch-investigate")
	tap(inspect.get_center())
	await process_frame
	await process_frame
	require(hud.dialog and game.dialogue_at == 0, "A full investigation tap opens the passenger's first line once")
	if not hud.dialog:
		return
	var next: Rect2 = hud.footer.get_child(0).get_global_rect()
	require(not next.intersects(inspect) and next.size.y >= 44, "Touch Continue has a separate finger-sized target")
	var was_typing := hud.typing
	tap(inspect.get_center())
	require(hud.dialog and game.dialogue_at == 0 and hud.typing == was_typing, "A second tap on Investigate leaves the first line intact")
	if hud.typing:
		tap(next.get_center())
		require(hud.dialog and game.dialogue_at == 0 and not hud.typing, "One tap completes the typewriter without also advancing")
	await capture_grid("08-touch-dialogue")
	tap(next.get_center())
	await process_frame
	await process_frame
	require(hud.dialog and game.dialogue_at == 1, "Continue advances exactly one line without a waiting period")
	hud.finish_typing()
	finger(inspect.get_center(), true, false, 1)
	tap(next.get_center())
	finger(inspect.get_center(), false, false, 1)
	require(not hud.panel_open, "A finger released over Investigate must have started there in exploration")
	tap(next.get_center())
	tap(next.get_center())
	require(not hud.panel_open and game.active_dialogue.is_empty(), "Extra taps at Continue after the last line leave the passenger closed")
	tap(inspect.get_center())
	await process_frame
	await process_frame
	require(hud.dialog and game.dialogue_at == 0, "A fresh tap on Investigate immediately reopens the same passenger")
	if not hud.dialog:
		return
	hud.finish_typing()
	var text_point := hud.dialog_scroll.get_global_rect().get_center()
	finger(text_point, true)
	require(game.dialogue_at == 0, "Pressing dialogue text waits for release")
	finger(text_point, false, true)
	require(game.dialogue_at == 0, "A canceled finger leaves the text alone")
	finger(text_point, true)
	var drag := InputEventScreenDrag.new()
	drag.position = text_point + Vector2(40, 0)
	drag.relative = drag.position - text_point
	feed_pointer(drag)
	drag.position = text_point
	drag.relative = -drag.relative
	feed_pointer(drag)
	finger(text_point, false)
	require(game.dialogue_at == 0, "Dragging away and back does not turn a page")
	tap(text_point)
	require(hud.dialog and game.dialogue_at == 1, "A text tap and its emulated mouse click advance one line together")
	game.next_line()

func check_touch_choices_and_scroll(game) -> void:
	var hud: GameHUD = game.hud
	hud.set_linear_mode(false)
	hud.set_desktop_mode(false)
	var selections := [0]
	game.talk([["澪", "我们再看看。".repeat(180)], ["纱夜", "还要留下吗？", [
		["留下", func(): selections[0] += 1]
	]]])
	hud.finish_typing()
	await process_frame
	await process_frame
	var next: Rect2 = hud.footer.get_child(0).get_global_rect()
	require(not next.intersects(hud.phase.get_global_rect()) and not next.intersects(hud.inspect.get_global_rect()),
		"Classic touch dialogue also clears the era switch")
	var bar := hud.dialog_scroll.get_v_scroll_bar()
	tap(next.get_center())
	require(bar.value > 0 and game.dialogue_at == 0, "Continue scrolls a long line before turning the page")
	bar.value = bar.max_value
	tap(next.get_center())
	await process_frame
	await process_frame
	tap(next.get_center())
	require(is_instance_valid(hud.choice_box) and selections[0] == 0, "Rapid reading taps cannot select a dialogue choice")
	if is_instance_valid(hud.choice_box):
		var choice: Button = hud.choice_box.get_child(0)
		tap(choice.get_global_rect().get_center())
		require(selections[0] == 1 and not hud.dialog, "A deliberate touch selects the choice exactly once")

func capture_grid(name: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if shot:
		var prefix := "grid-wide-" if "--wide" in OS.get_cmdline_user_args() else "grid-"
		shot.save_png(ProjectSettings.globalize_path("res://build/" + prefix + name + ".png"))

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	var hud: GameHUD = game.hud
	var map: MapView = game.map
	var rules: StoryRules = game.rules
	rules.reset()
	rules.state.linear_step = "arrival"
	game.begin_play(false)
	hud.close()
	require(hud.linear_mode, "Refreshing a linear game selects the linear controls")
	hud.set_desktop_mode(true)
	hud.set_dock_status("找到同伴，问问他们关于雾灯町的消息。")
	hud.set_hint("调查窗边的旧书")
	await process_frame
	# Match the zero-delta world update used for the dialogue assertion, so
	# the initial normal-motion camera shake/settling is not part of the comparison.
	game._process(0.0)
	var explore_rect := hud.scene_frame.get_rect()
	var camera_position := map.camera.position
	var camera_zoom := map.camera.zoom
	require(game.game_viewport.size == Vector2i(1280, 720) and map.get_viewport() == game.game_viewport
		and is_equal_approx(explore_rect.size.aspect(), 16.0 / 9.0), "Independent native 1280x720 viewport is displayed at 16:9")
	require(outside_scene(hud, hud.play_dock) and outside_scene(hud, hud.side_panel), "Desktop controls live in exterior grid cells")
	require(hud.side_panel.get_theme_stylebox("panel") is GameHUD.InkSurface
		and hud.play_dock.get_theme_stylebox("panel") is GameHUD.InkSurface, "The reading deck and location column share the painted paper")
	require(not hud.phase.visible and hud.inspect.get_global_rect().end.y <= hud.play_dock.get_global_rect().end.y,
		"The fixed deck fits its action and hides the linear phase button")
	for btn in hud.utility_buttons:
		require(outside_scene(hud, btn) and hud.side_panel.get_global_rect().encloses(btn.get_global_rect()), "Utility button stays in the side column: " + btn.text)
	await capture_grid("01-explore")
	hud.set_desktop_mode(false)
	await process_frame
	for btn in hud.utility_buttons:
		require(btn.alignment == HORIZONTAL_ALIGNMENT_LEFT, "Touch navigation shares one text margin: " + btn.text)
	require(hud.scene_frame.get_rect().is_equal_approx(explore_rect) and hud.stick.visible
		and hud.play_dock.get_global_rect().encloses(hud.stick.get_global_rect())
		and not hud.stick.grab_rect().intersects(hud.scene_frame.get_global_rect()),
		"Touch exploration keeps the same frame and confines the stick to the exterior deck")
	await capture_grid("02-touch")
	hud.set_desktop_mode(true)
	hud.panel("纱夜", true, false, false, game.character_portrait(7))
	hud.paragraph("分你半个饭团。……墙上那张图，是你以前住的地方吧？")
	hud.finish_typing()
	var next := hud.option("继续", func(): pass, false, hud.footer)
	var normal := next.get_theme_stylebox("normal") as StyleBoxTexture
	var pressed := next.get_theme_stylebox("pressed") as StyleBoxTexture
	require(normal != null and pressed != null and normal.texture == GameHUD.SMOKED_BRONZE
		and normal.modulate_color != pressed.modulate_color and next.get_theme_stylebox("focus") is StyleBoxFlat,
		"The active reading key has a bronze surface, press feedback and an independent focus ring")
	require(hud.utility_buttons[0].disabled, "Exploration actions appear inactive during dialogue")
	await capture_grid("03-dialogue")
	hud.panel("澪", true, false, false)
	hud.paragraph("这是需要读完的长篇对话。".repeat(100))
	hud.option("继续", func(): pass, false, hud.footer)
	await process_frame
	await process_frame
	require(hud.dialog_card.get_rect().is_equal_approx(hud.dock_rect) and outside_scene(hud, hud.dialog_card)
		and hud.dialog_scroll.get_v_scroll_bar().max_value > hud.dialog_scroll.size.y,
		"Long dialogue scrolls within the fixed exterior deck")
	game.playing = true
	game._process(0.0)
	game.playing = false
	if map.camera.position != camera_position or not map.camera.zoom.is_equal_approx(camera_zoom):
		print("Camera baseline: ", camera_position, " / ", camera_zoom, "; dialogue: ", map.camera.position, " / ", map.camera.zoom)
	require(hud.scene_frame.get_rect().is_equal_approx(explore_rect) and map.camera.position == camera_position
		and map.camera.zoom.is_equal_approx(camera_zoom) and map.camera.offset == Vector2.ZERO
		and is_equal_approx(float(map.atmosphere.get_shader_parameter("stage_bottom")), 1.0),
		"Dialogue does not move, zoom or crop the world camera and atmosphere")
	hud.panel("澪", true, false, false, null, true)
	hud.paragraph("要先去哪里？")
	for i in range(5):
		hud.option("继续", func(): pass, false, hud.choice_box)
	await process_frame
	require(hud.scene_frame.get_rect().is_equal_approx(explore_rect) and outside_scene(hud, hud.dialog_card)
		and outside_scene(hud, hud.choice_panel) and hud.choice_panel.get_rect().is_equal_approx(hud.side_rect)
		and hud.choice_box.get_child_count() == 5, "Choices use the side column without resizing the game frame")
	await capture_grid("04-choices")
	hud.close()
	await process_frame
	require(hud.scene_frame.get_rect().is_equal_approx(explore_rect) and not hud.utility_buttons[0].disabled,
		"Closing dialogue restores the exploration actions in the same frame")
	# CGs must use the same grid as exploration and not expose gameplay input.
	game.playing = true
	var completed := [0]
	game.show_cg("prologueClassroom", func():
		completed[0] += 1
		hud.close(), true)
	await process_frame
	await process_frame
	var cg_button := hud.overlay.find_child("CGContinue", true, false) as Button
	require(is_instance_valid(hud.closeup_picture) and hud.closeup_picture.get_rect().is_equal_approx(explore_rect)
		and hud.closeup_picture.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
		"Closeup CG uses the unchanged game cell and preserves its aspect ratio")
	require(is_instance_valid(hud.closeup_side) and hud.closeup_side.get_rect().is_equal_approx(hud.side_rect)
		and hud.closeup_controls.get_rect().is_equal_approx(hud.dock_rect) and not hud.play.visible,
		"CG uses dedicated side and bottom cells without exploration actions")
	require(is_instance_valid(cg_button) and outside_scene(hud, cg_button)
		and hud.closeup_controls.get_global_rect().encloses(cg_button.get_global_rect())
		and cg_button.size.y < hud.dock_rect.size.y * 0.6,
		"CG continue stays a normal-sized button in the exterior deck")
	await capture_grid("05-cg-closeup")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	game._input(key)
	await process_frame
	require(completed[0] == 1 and not hud.panel_open and hud.play.visible and hud.play_dock.visible
		and hud.closeup_picture == null and hud.scene_frame.get_rect().is_equal_approx(explore_rect),
		"Keyboard CG advance restores exploration and invokes the callback once")
	hud.set_desktop_mode(false)
	game.show_cg("ignition")
	await process_frame
	await process_frame
	cg_button = hud.overlay.find_child("CGContinue", true, false) as Button
	require(is_instance_valid(hud.closeup_picture) and hud.closeup_picture.name == "StoryCG"
		and hud.closeup_picture.get_rect().is_equal_approx(explore_rect) and not hud.stick.is_visible_in_tree(),
		"Captioned CG also uses the fixed grid in touch mode")
	var caption_found := false
	for label: Label in hud.closeup_controls.find_children("*", "Label", true, false):
		if label.text == game.CG["ignition"][2]:
			caption_found = outside_scene(hud, label) and hud.closeup_controls.get_global_rect().encloses(label.get_global_rect())
	require(caption_found, "CG caption remains readable outside the image")
	await capture_grid("06-cg-caption-touch")
	if is_instance_valid(cg_button):
		var cg_target := cg_button.get_global_rect()
		require(not cg_target.intersects(hud.inspect.get_global_rect()), "Touch CG Continue also clears the exploration target")
		tap(cg_target.get_center())
	await process_frame
	require(not hud.panel_open and hud.stick.is_visible_in_tree(), "Touch CG dismissal restores the exploration controls")
	hud.set_desktop_mode(true)
	game.playing = false
	hud.set_location("下街", "下街 · 日期未明", "澪")
	hud.show_notice("拖动摇杆移动，面向人或物件按「调查」。\n先和教室里的同学聊一聊。还没聊过：纱夜、葵、陆、苍真。")
	hud.set_fog_timer(11.0)
	await process_frame
	require(hud.fog_plate.visible and hud.fog_label.text == "11 秒" and hud.scene_frame.get_global_rect().encloses(hud.fog_plate.get_global_rect())
		and hud.scene_frame.get_global_rect().encloses(hud.area_plate.get_global_rect()), "Only time and fog countdown are in-scene HUD badges")
	require(hud.area.text == "日期未明" and hud.actor_label.text == "角色 · 澪" and outside_scene(hud, hud.actor_label)
		and hud.side_panel.get_global_rect().encloses(hud.toast_plate.get_global_rect()), "Actor and long notices remain in the side column")
	hud.set_fog_timer(-1.0)
	require(not hud.fog_plate.visible, "Fog countdown hides outside the search")
	var inspect_marker: Sprite2D
	var exit_marker: Sprite2D
	for marker: Sprite2D in map.markers.values():
		if marker.get_meta("is_exit", false):
			exit_marker = marker
		elif not marker.has_meta("save_marker"):
			inspect_marker = marker
	require(is_instance_valid(inspect_marker) and is_instance_valid(exit_marker), "Classroom has inspection and exit markers")
	if is_instance_valid(inspect_marker) and is_instance_valid(exit_marker):
		map.set_focus("", Vector2i.ZERO)
		map.update_view(Vector2(-10, -10), game.facing, -1.0, rules, 0.0)
		require(not inspect_marker.visible and exit_marker.visible, "Distant inspection markers hide but exits stay visible")
		var nearby_cell := Vector2(StoryRules.cell(inspect_marker.get_meta("interaction_cells")[0]))
		map.update_view(nearby_cell, game.facing, -1.0, rules, 0.0)
		require(inspect_marker.visible and is_equal_approx(inspect_marker.self_modulate.a, 0.68),
			"Nearby inspection markers stay visible without pulsing")
		rules.state.erase("linear_step")
		map.update_view(Vector2(-10, -10), game.facing, -1.0, rules, 0.0)
		require(inspect_marker.visible, "The original route retains distant inspection markers")
	hud.set_linear_mode(false)
	require(hud.scene_frame.get_rect().is_equal_approx(explore_rect) and hud.phase.visible,
		"The original route uses the same fixed frame with its phase button")
	await check_touch_dialogue(game)
	await check_touch_choices_and_scroll(game)
	game.free()
	quit(1 if failed else 0)
