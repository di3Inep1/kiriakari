extends "res://tests/journey.gd"

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	rules = game.rules
	var touch_mode := "--touch" in OS.get_cmdline_user_args()
	var suffix := "-touch" if touch_mode else ""
	game.hud.set_desktop_mode(not touch_mode)
	game.show_home()
	await process_frame
	await process_frame
	await screenshot("entry-01-title" + suffix)
	require(game.hud.body.get_child(0) is Button and game.hud.body.get_child(0).text == "开始旅程",
		"A new player enters the revised chapters from the first title action")
	for button: Button in game.hud.body.get_children():
		require(game.hud.root.get_global_rect().encloses(button.get_global_rect()) and button.size.y >= 44,
			"The title action is visible with a finger-sized target: " + button.text)
		if touch_mode and DisplayServer.get_name() != "headless":
			require(button.size.y * root.get_final_transform().get_scale().y >= 44,
				"The touch title target remains at least 44 window pixels tall: " + button.text)
	if failed: return
	if touch_mode:
		var point: Vector2 = game.hud.body.get_child(0).get_global_rect().get_center()
		for down: bool in [true, false]:
			var finger := InputEventScreenTouch.new()
			finger.position = point
			finger.pressed = down
			Input.parse_input_event(finger.xformed_by(root.get_final_transform()))
			Input.flush_buffered_events()
	else:
		press("开始旅程")
	require(game.playing and rules.linear_active() and rules.state.zone == "prologue-school",
		"The primary title action starts the chapter route, not the original story")
	drain()
	if touch_mode:
		await check_touch_exploration()
		if failed: return
	game.show_home()
	require(game.hud.body.get_child(0).text == "继续旅程",
		"An existing chapter save becomes the primary title action")
	press("继续旅程")
	require(game.playing and rules.linear_active() and rules.state.zone == "prologue-school",
		"Continue restores the independent chapter save")
	game.show_home()
	press("章节与存档")
	press("重新试玩")
	press("返回")
	game.handle_back()
	press("继续旅程")
	require(rules.linear_active() and rules.state.zone == "prologue-school",
		"Canceling a restart preserves the chapter save")
	game.show_home()
	press("设置")
	if failed: return
	press("动画与光雾 · 正常")
	require(game.reduced_motion and game.load_json(game.PREF_PATH).get("reduced_motion", false),
		"Calm mode is available and saved from the title before entering the story")
	require(not game.playing, "Changing title settings does not start or replace a journey")
	await screenshot("entry-02-settings" + suffix)
	check_preferences_failure()
	if failed: return
	press("制作与许可")
	require(game.hud.body.get_child(1).text.contains("Patrizia Prati") and not game.playing,
		"Music attribution is available inside the game before play")
	press("字体许可全文")
	require(game.hud.body.get_child(0).text.contains("SIL OPEN FONT LICENSE"),
		"The bundled font license is readable offline")
	game.handle_back()
	press("引擎与第三方许可")
	require(game.hud.body.get_child(0).text.contains(Engine.get_license_text())
		and game.hud.body.get_child(0).text.contains("THE SOFTWARE IS PROVIDED"),
		"The current engine and third-party license text is readable offline")
	var license_text: String = game.hud.body.get_child(0).text
	var missing_glyphs := ""
	for index: int in license_text.length():
		var code := license_text.unicode_at(index)
		var character := license_text.substr(index, 1)
		if code > 32 and not GameHUD.FONT.has_char(code) and not character in missing_glyphs:
			missing_glyphs += character
	require(missing_glyphs.is_empty(), "The bundled font covers runtime engine-license text: " + missing_glyphs)
	game.handle_back()
	game.handle_back()
	game.handle_back()
	require(game.hud.overlay.has_node("TitleBackground"), "Back from title settings returns to the title")
	press("游玩说明")
	require(game.hud.on_back.is_valid() and not game.playing,
		"The title offers controls and save guidance without starting the story")
	await process_frame
	await process_frame
	if touch_mode and DisplayServer.get_name() != "headless":
		require(game.hud.footer.get_child(0).size.y * root.get_final_transform().get_scale().y >= 44,
			"The guide return button stays touch-sized in the small landscape window")
	await screenshot("entry-03-guide" + suffix)
	game.handle_back()
	game.gallery.append("seventeenth")
	game.show_home()
	require(game.hud.overlay.get_node("TitleBackground").texture == GameHUD.TITLE and not game.score.title_true_ending,
		"Original endings cannot spoil the chapter title or change its music")
	require(game.hud.overlay.has_node("TitleScope"), "The title labels the available chapter scope")
	press("原版故事")
	require(game.hud.overlay.get_node("TitleBackground").texture == GameHUD.TITLE_MIKO and game.score.title_true_ending,
		"The original story keeps its unlocked title and music in its own menu")
	await screenshot("entry-04-original" + suffix)
	press("结局之书")
	game.handle_back()
	require(game.hud.overlay.get_node("TitleBackground").texture == GameHUD.TITLE_MIKO,
		"Back from original endings stays in the original menu")
	if failed: return
	press("人物档案")
	game.handle_back()
	require(game.hud.overlay.get_node("TitleBackground").texture == GameHUD.TITLE_MIKO,
		"Back from the original character archive stays in the original menu")
	press("读取存档")
	game.handle_back()
	require(game.hud.overlay.get_node("TitleBackground").texture == GameHUD.TITLE_MIKO,
		"Back from original saves stays in the original menu")
	game.handle_back()
	require(game.hud.overlay.has_node("TitleBackground") and not game.hud.on_back.is_valid(),
		"Back from the original submenu returns to the chapter title instead of offering to quit")
	if failed: return
	press("继续旅程")
	require(rules.linear_active(), "Returning from the original menu continues the chapter route")
	await check_persisted_routes()
	if touch_mode:
		await check_touch_item_details()
	quit(1 if failed else 0)

func check_preferences_failure() -> void:
	var previous: Dictionary = game.load_json(game.PREF_PATH)
	var blocker := ProjectSettings.globalize_path(game.PREF_PATH + ".tmp")
	require(DirAccess.make_dir_recursive_absolute(blocker) == OK,
		"The isolated settings fixture blocks its own temporary write path")
	press("声音 · " + game.score.ambience_label())
	require(game.preferences_save_failed and game.load_json(game.PREF_PATH) == previous,
		"A failed ambience save retains the previous persisted settings")
	press("提示音 · " + ("开启" if game.score.sfx_enabled else "关闭"))
	press("动画与光雾 · " + ("静稳" if game.reduced_motion else "正常"))
	require(game.score.ambience_mode != previous.ambience and game.score.sfx_enabled != previous.sfx
		and game.reduced_motion != previous.reduced_motion,
		"All three settings remain effective for the current session after a write failure")
	require(game.hud.body.find_children("*", "Label", true, false).any(func(label: Label):
		return label.text.contains("本次游玩中生效") and label.text.contains("恢复上次保存")),
		"The settings panel explains the current-session effect and restart behavior")
	press("重试保存设置")
	require(game.preferences_save_failed and game.load_json(game.PREF_PATH) == previous,
		"An unsuccessful retry keeps the warning and preserves the last good preferences")
	game.show_home()
	press("设置")
	require(game.preferences_save_failed and game.hud.body.get_children().any(func(node: Node):
		return node is Button and node.text == "重试保存设置"),
		"Reopening settings retains the unsaved-state warning and retry action")
	require(DirAccess.remove_absolute(blocker) == OK, "The settings fixture restores writable storage")
	press("重试保存设置")
	var saved: Dictionary = game.load_json(game.PREF_PATH)
	require(not game.preferences_save_failed and saved.ambience == game.score.ambience_mode
		and saved.sfx == game.score.sfx_enabled and saved.reduced_motion == game.reduced_motion,
		"Retry persists all current-session preferences after storage recovers")
	require(not game.hud.body.get_children().any(func(node: Node):
		return node is Button and node.text == "重试保存设置"),
		"A successful settings retry removes the warning action")
	game.score.apply_preferences(previous)
	game.set_reduced_motion(previous.reduced_motion)
	require(game.save_preferences(), "The settings fixture restores the earlier preferences")
	game.show_settings()

func check_touch_item_details() -> void:
	game.hud.set_desktop_mode(false)
	for chapter_route: bool in [true, false]:
		if chapter_route:
			game.linear_preview.start()
		else:
			game.start_fresh()
		drain()
		rules.state.items.append_array(["guideLamp", "ticket0716"])
		rules.state.flags.ticketPunched = true
		game.on_action("bag")
		press("引灯 · 熄灭")
		await process_frame
		for label: Label in game.hud.body.find_children("*", "Label", true, false):
			require(label.get_theme_font_size("font_size") >= GameHUD.TOUCH_FONT_SIZE,
				"Ordinary inventory details use readable touch text on both routes: " + str(chapter_route))
		var detail_panel: Control = game.hud.dialog_card
		require(game.hud.root.get_global_rect().encloses(detail_panel.get_global_rect()),
			"The inventory detail page fits inside the touch window")
		await screenshot("entry-item-detail-chapter" if chapter_route else "entry-item-detail-original")
		game.handle_back()
		if chapter_route:
			press("0716车票 · 已剪角")
			await process_frame
			require(game.hud.body.has_node("InvestigationPreview"),
				"The chapter ticket opens its readable evidence viewer from the inventory")
			for label: Label in game.hud.body.find_children("*", "Label", true, false):
				require(label.get_theme_font_size("font_size") >= GameHUD.TOUCH_FONT_SIZE,
					"Ticket evidence captions also keep the touch reading size")
			game.handle_back()
		game.hud.close()

func check_touch_exploration() -> void:
	var hud: GameHUD = game.hud
	var scene_before := hud.scene_rect
	await process_frame
	await process_frame
	require(not hud.location_title.get_global_rect().intersects(hud.actor_label.get_global_rect())
		and not hud.actor_label.get_global_rect().intersects(hud.utility_buttons[0].get_global_rect()),
		"Wrapped location names leave separate rows for the actor and tool buttons")
	for button: Button in hud.utility_buttons + [hud.inspect]:
		require(button.size.y >= GameHUD.TOUCH_BUTTON_HEIGHT
			and button.get_theme_font_size("font_size") >= GameHUD.TOUCH_FONT_SIZE,
			"Exploration uses the shared touch target and font size: " + button.text)
		if DisplayServer.get_name() != "headless":
			require(button.size.y * root.get_final_transform().get_scale().y >= 44,
				"The exploration target remains at least 44 window pixels tall: " + button.text)
		require(hud.root.get_global_rect().encloses(button.get_global_rect()),
			"The exploration touch target fits inside the safe area: " + button.text)
	for i: int in hud.utility_buttons.size():
		tap_screen(hud.utility_buttons[i].get_global_rect().get_center())
		await process_frame
		var title: String = ["随身背包", "手记", "已保存试玩进度"][i]
		require(hud.panel_open and hud.overlay.find_children("*", "Label", true, false).any(
			func(label: Label): return label.text == title),
			"A real screen touch opens its exploration panel: " + title)
		if i == 2:
			await process_frame
			var return_button := hud.footer.get_child(0) as Button
			var caption_width := return_button.get_theme_font("font").get_string_size(
				return_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, return_button.get_theme_font_size("font_size")).x
			var content_width := return_button.size.x - return_button.get_theme_stylebox("normal").get_minimum_size().x
			require(return_button.text == "回到游戏" and caption_width <= content_width,
				"The touch save-page return caption fits on one line")
			require(hud.root.get_global_rect().encloses(return_button.get_global_rect()),
				"The save-page return action stays entirely inside the window")
		if i in [0, 2]:
			for label: Label in hud.body.find_children("*", "Label", true, false):
				require(label.get_theme_font_size("font_size") >= GameHUD.TOUCH_FONT_SIZE,
					"Inventory and saved-party text remain readable on touch screens")
			await screenshot("entry-panel-%d-touch" % i)
			hud.paragraph("先沿街找葵，再把祭灯存根和小铺的交接联对照。\n".repeat(20))
			await process_frame
			await process_frame
			hud.dialog_scroll.scroll_vertical = int(hud.dialog_scroll.get_v_scroll_bar().max_value)
			require(hud.dialog_scroll.scroll_vertical > 0,
				"Long inventory and save-page text stays reachable by scrolling")
		hud.close()
		await process_frame
		require(hud.scene_rect.is_equal_approx(scene_before),
			"Closing an exploration panel preserves the map frame")
	inspect("pro-board")
	hud.close()
	await process_frame
	tap_screen(hud.inspect.get_global_rect().get_center())
	require(hud.panel_open, "The touch investigation target opens the focused object")
	hud.close()
	await screenshot("entry-05-exploration-touch")
	var status := hud.party_strip.find_children("*", "Label", true, false)[0] as Label
	var previous_status := status.text
	status.text = "失踪 · 陆、葵　分开 · 纱夜、苍真"
	hud.set_dock_status("先沿街找葵，再把祭灯存根和小铺的交接联对照。".repeat(8))
	hud.set_hint("调查窗边的旧书")
	hud.set_save_failed(true)
	hud.show_notice("拖动摇杆移动，面向人或物件按「调查」。\n".repeat(12), 60.0)
	await process_frame
	await process_frame
	require(status.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE
		and hud.location_title.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE
		and hud.actor_label.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE
		and hud.dock_status.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE
		and hud.toast.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE,
		"Location, actor, party status, objective and save warning share readable touch text")
	require(not hud.party_strip.get_global_rect().intersects(hud.toast_plate.get_global_rect())
		and hud.side_panel.get_global_rect().encloses(hud.toast_plate.get_global_rect()),
		"The party strip and save warning occupy separate, visible sidebar regions")
	require(hud.toast.text.begins_with("存档失败 · 进度未保存")
		and hud.toast_scroll.get_v_scroll_bar().max_value > hud.toast_scroll.size.y
		and hud.dock_status_scroll.get_v_scroll_bar().max_value > hud.dock_status_scroll.size.y,
		"Long objectives and save warnings remain scrollable instead of being truncated")
	await screenshot("entry-06-long-status-touch")
	var emulate_touch_before := Input.emulate_touch_from_mouse
	if not OS.has_feature("web"):
		Input.emulate_touch_from_mouse = true
	for scroll: ScrollContainer in [hud.dock_status_scroll, hud.toast_scroll]:
		scroll.scroll_vertical = 0
		await process_frame
		await swipe_screen(scroll.get_global_rect().get_center() + Vector2(0, 12))
		require(scroll.scroll_vertical > 0,
			"A real touch drag scrolls exploration objectives and save warnings")
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		await process_frame
		require(scroll.scroll_vertical > 0
			and is_equal_approx(scroll.scroll_vertical + scroll.get_v_scroll_bar().page,
				scroll.get_v_scroll_bar().max_value),
			"The final line of long exploration text remains reachable")
	Input.emulate_touch_from_mouse = emulate_touch_before
	tap_screen(hud.utility_buttons[2].get_global_rect().get_center())
	require(not hud.save_failed, "The enlarged retry-save target successfully retries the save")
	status.text = previous_status
	hud.show_notice("")
	hud.set_linear_mode(false)
	hud.party_strip.hide()
	hud.set_era_bar(true, ["present", "0716", "0715", "0712", "0717"], "present")
	await process_frame
	await process_frame
	require(hud.era_bar.visible and hud.side_panel.get_global_rect().encloses(hud.era_bar.get_global_rect())
		and not hud.era_bar.get_global_rect().intersects(hud.toast_plate.get_global_rect()),
		"The original route's timeline keeps its own space above notifications")
	for button: Button in hud.era_row.get_children():
		require(button.size.y >= GameHUD.TOUCH_BUTTON_HEIGHT
			and button.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE,
			"The original timeline also uses touch-sized controls: " + button.text)
	require(hud.phase.size.x >= 68 and hud.phase.size.y >= 68,
		"The original lantern action stays finger-sized")
	await screenshot("entry-07-original-timeline-touch")
	game.refresh()
	await process_frame
	require(hud.scene_rect.is_equal_approx(scene_before),
		"Touch utilities, long text and timeline controls preserve the map frame")
	var chapter_step: String = rules.state.linear_step
	game.show_home()
	press("原版故事")
	press("踏入雾中")
	drain()
	require(not hud.party_strip.visible, "The original route hides the cached chapter party")
	game.show_home()
	press("继续旅程")
	await process_frame
	await process_frame
	require(rules.linear_active() and rules.state.linear_step == chapter_step and hud.party_strip.visible,
		"Returning from the original route restores the same chapter party")
	require(hud.toast_plate.visible and not hud.party_strip.get_global_rect().intersects(hud.toast_plate.get_global_rect())
		and hud.side_panel.get_global_rect().encloses(hud.toast_plate.get_global_rect()),
		"Restoring an unchanged party places the active notice below its portraits and status")

func tap_screen(point: Vector2) -> void:
	for down: bool in [true, false]:
		var finger := InputEventScreenTouch.new()
		finger.position = point
		finger.pressed = down
		Input.parse_input_event(finger.xformed_by(root.get_final_transform()))
		Input.flush_buffered_events()

func swipe_screen(point: Vector2) -> void:
	var finger := InputEventScreenTouch.new()
	finger.position = point
	finger.pressed = true
	Input.parse_input_event(finger.xformed_by(root.get_final_transform()))
	Input.flush_buffered_events()
	for step: int in range(1, 7):
		var drag := InputEventScreenDrag.new()
		drag.position = point - Vector2(0, step * 6)
		drag.relative = Vector2(0, -6)
		Input.parse_input_event(drag.xformed_by(root.get_final_transform()))
		Input.flush_buffered_events()
		await process_frame
	finger.position = point - Vector2(0, 36)
	finger.pressed = false
	Input.parse_input_event(finger.xformed_by(root.get_final_transform()))
	Input.flush_buffered_events()
	await process_frame

func check_persisted_routes() -> void:
	game.start_fresh()
	drain()
	rules.state.flags.proTalkedRiku = true
	require(game.save() and game.profile.save_slot(0, rules.state), "The isolation fixture creates an original autosave and manual slot")
	game.show_home()
	var original: Dictionary = game.profile.data.duplicate(true)
	var original_disk := FileAccess.get_file_as_string(PlayerProfile.PATH)
	game.linear_preview.start()
	drain()
	rules.state.flags.proTalkedSoma = true
	require(game.save(), "The isolation fixture also persists an independent chapter save")
	game.show_home()
	# Compare bytes across routes, then compare decoded JSON after restarting.
	# JSON-decoded numbers need not retain the in-memory integer types.
	var stored_original: Dictionary = JSON.parse_string(original_disk)
	require(game.profile.data == original and FileAccess.get_file_as_string(PlayerProfile.PATH) == original_disk,
		"Starting and saving chapters preserves the original autosave, manual slots and ending collection")
	game.queue_free()
	await process_frame
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	rules = game.rules
	require(game.hud.body.get_child(0).text == "继续旅程" and game.profile.data == stored_original,
		"A fresh game instance discovers both saved routes without preferring the original one")
	press("继续旅程")
	require(rules.linear_active() and rules.flag("proTalkedSoma") and not rules.flag("proTalkedRiku"),
		"The primary continue action reloads chapter progress after restarting the game")
	game.show_home()
	press("原版故事")
	press("继续旅程")
	require(not rules.linear_active() and rules.flag("proTalkedRiku") and not rules.flag("proTalkedSoma")
		and game.profile.data.slots == stored_original.slots,
		"The original submenu reloads its own autosave and preserves manual bookmarks")
	var chapters: Variant = SaveFile.read(LinearPreview.SAVE_PATH, game.linear_preview.valid_save)
	require(chapters is Dictionary and chapters.flags.get("proTalkedSoma", false) and not chapters.flags.get("proTalkedRiku", false),
		"Continuing the original story does not overwrite the chapter save")
