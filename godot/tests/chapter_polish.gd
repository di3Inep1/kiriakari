extends "res://tests/journey.gd"

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	rules = game.rules
	check_guidance()
	check_ticket_evidence()
	await check_keyboard_scroll()
	await check_save_failure()
	check_unsaved_exit()
	check_original_save_retry()
	check_terminal_page_recovery()
	await check_window_close_failure()
	if not failed:
		await check_window_close_completion()

func visible_text() -> String:
	var words := PackedStringArray()
	for label: Label in game.hud.overlay.find_children("*", "Label", true, false):
		words.append(label.text)
	return "\n".join(words)

func check_guidance() -> void:
	rules.reset()
	rules.state.linear_step = "search_riku"
	rules.state.zone = "village-upper"
	require("找陆" in rules.objective(), "Searching still names the missing companion before the window is cleared")
	rules.state.flags.linearWindowWiped = true
	require("照片" in rules.objective() and "红屋顶" not in rules.objective(),
		"A cleared window points to observing the photograph without giving away its answer")
	rules.state.linear_step = "ch4_return"
	rules.state.zone = "school-broadcast"
	rules.state.era = "0712"
	require("找人" in rules.objective(), "The return to the broadcast room still starts as a search")
	rules.state.flags.linearCh4Glasses = true
	require("走出" in rules.objective() and "书库" in rules.objective(),
		"Finding the spectacles changes the objective to leaving the booth and returning to the archive")
	var restored := StoryRules.new(game.content.maps, game.story.zones)
	require(restored.restore(rules.state) and restored.objective() == rules.objective(),
		"The updated objective also survives an existing school save")
	game.linear_preview.Chapter4.Inquiry.timeline(game)
	press("翻看三份原始记录")
	require("七年" not in visible_text() and "现世" in visible_text(),
		"The timeline hint describes observed dates without revealing an unproved seven-year interval")

func check_ticket_evidence() -> void:
	rules.reset()
	rules.state.linear_step = "ch4_return"
	rules.state.zone = "school-broadcast"
	rules.state.items.append("ticket0716")
	rules.state.flags.ticketPunched = true
	for era: String in ["0712", "0715", "0716", "present"]:
		rules.state.era = era
		var snapshot := JSON.stringify(rules.state)
		game.show_item("ticket0716")
		var view: Control = game.hud.body.get_node("InvestigationPreview")
		var punched := era in ["0716", "present"]
		require(view.punched == punched and view.asset.resource_path.ends_with("ticket-0716-punched.png" if punched else "ticket-0716-intact.png"),
			"Ticket artwork agrees with the observed date: " + era)
		require(("剪过角" if punched else "尚未检票") in visible_text()
			and ("缺口" if punched else "又回来了") in visible_text(),
			"Ticket title and description agree with its artwork: " + era)
		require(snapshot == JSON.stringify(rules.state), "Reviewing the ticket never changes story evidence: " + era)

func check_keyboard_scroll() -> void:
	var hud: GameHUD = game.hud
	for choices: bool in [false, true]:
		hud.panel("调查记录" if not choices else "选择", choices, false, false, null, choices)
		var host: Container = hud.choice_box if choices else hud.body
		var buttons: Array[Button] = []
		for index in 40:
			buttons.append(hud.option("回看记录 %d" % index, func(): pass, false, host))
		await process_frame
		await process_frame
		buttons[0].grab_focus()
		for index in buttons.size() - 1:
			var tab := InputEventKey.new()
			tab.physical_keycode = KEY_TAB
			tab.keycode = KEY_TAB
			tab.pressed = true
			root.push_input(tab, true)
			tab.pressed = false
			root.push_input(tab, true)
			await process_frame
			await process_frame
		var scroll: ScrollContainer = host.get_parent() if choices else hud.dialog_scroll

		require(buttons.back().has_focus(), "Tab reaches the final record without invoking its callback: " + str(choices))
		require(scroll.scroll_vertical > 0 and scroll.get_global_rect().encloses(buttons.back().get_global_rect()),
			"The focused record scrolls fully into view: " + str(choices))
		await screenshot("polish-focus-choices" if choices else "polish-focus-records")
	hud.close()

func check_save_failure() -> void:
	game.linear_preview.start()
	drain()
	require(game.save(), "The save failure fixture starts from a valid chapter save")
	var blocker := ProjectSettings.globalize_path(LinearPreview.SAVE_PATH + ".tmp")
	require(DirAccess.make_dir_recursive_absolute(blocker) == OK, "An isolated temporary-path blocker simulates an unwritable save")
	rules.state.flags.proTalkedSoma = true
	game.changed("观察已记下。")
	require("未保存" in game.hud.toast.text and game.hud.toast_plate.visible,
		"An automatic save failure is visible instead of being hidden by the investigation notice")
	game.hud.show_notice("看看其他同伴。")
	require("未保存" in game.hud.toast.text and "看看其他同伴" in game.hud.toast.text,
		"A save warning and ordinary exploration feedback remain visible together")
	rules.state.items.append("lockerKey")
	game.focused = {}
	game.actions.use_item("lockerKey")
	require("未保存" in game.hud.toast.text and "维修箱" in game.hud.toast.text,
		"Using a key at the wrong target still explains where it belongs during a save failure")
	game.select_era("0715")
	require("未保存" in game.hud.toast.text and "日期随剧情" in game.hud.toast.text,
		"An unavailable date-switch action still explains its rule during a save failure")
	game.hud.toast_timer.timeout.emit()
	require("未保存" in game.hud.toast.text and "日期随剧情" not in game.hud.toast.text,
		"Expiring an ordinary notice leaves the save warning visible")
	require(not game.save(), "Repeated attempts report failure without discarding the running progress")
	var old: Variant = SaveFile.read(LinearPreview.SAVE_PATH, game.linear_preview.valid_save)
	require(old is Dictionary and not old.flags.get("proTalkedSoma", false),
		"The last valid on-disk save remains readable after a failed write")
	require(DirAccess.remove_absolute(blocker) == OK, "The isolated save blocker is removed")
	game.actions.use_item("lockerKey")
	await screenshot("polish-save-warning")
	game._process(game.WALK_SAVE_INTERVAL + .01)
	var recovered: Variant = SaveFile.read(LinearPreview.SAVE_PATH, game.linear_preview.valid_save)
	require(recovered is Dictionary and recovered.flags.get("proTalkedSoma", false),
		"Pending progress retries automatically once storage becomes writable")
	require("未保存" not in game.hud.toast.text, "A successful retry clears the persistent warning")
	game.hud.show_notice("继续调查。")
	require(game.hud.toast.text == "继续调查。", "Normal notices return after the save recovers")

func check_unsaved_exit() -> void:
	var blocker := ProjectSettings.globalize_path(LinearPreview.SAVE_PATH + ".tmp")
	require(DirAccess.make_dir_recursive_absolute(blocker) == OK, "The exit test blocks only its isolated save path")
	rules.state.flags.proTalkedAoi = true
	game.show_home()
	require(game.playing and "未保存" in visible_text(),
		"Returning to the title cannot silently discard progress when the save fails")
	if game.playing:
		press("回到游戏")
		require(not game.hud.panel_open and rules.flag("proTalkedAoi"), "Canceling the exit keeps the unsaved game in memory")
	require(DirAccess.remove_absolute(blocker) == OK, "The exit test releases its storage blocker")
	game.show_home()
	var stored: Variant = SaveFile.read(LinearPreview.SAVE_PATH, game.linear_preview.valid_save)
	require(not game.playing and stored is Dictionary and stored.flags.get("proTalkedAoi", false),
		"A recovered save allows returning to the title without losing progress")
	game.linear_preview.continue_saved()
	require(DirAccess.make_dir_recursive_absolute(blocker) == OK, "Explicit discard is tested with blocked storage")
	rules.state.flags.proTalkedRiku = true
	game.show_home()
	press("放弃未保存的进度")
	require(not game.playing and not game.hud.save_failed, "Only an explicit discard leaves without saving")
	require(DirAccess.remove_absolute(blocker) == OK, "The discard test releases its storage blocker")
	game.linear_preview.continue_saved()
	require(not rules.flag("proTalkedRiku") and rules.flag("proTalkedAoi"),
		"Continuing after discard restores the last valid save rather than the discarded state")

func check_original_save_retry() -> void:
	game.start_fresh()
	drain()
	var blocker := ProjectSettings.globalize_path(PlayerProfile.PATH + ".tmp")
	require(DirAccess.make_dir_recursive_absolute(blocker) == OK, "The original route uses its own isolated save blocker")
	rules.state.flags.proTalkedSoma = true
	require(not game.save(), "Original autosave failure is also reported")
	require(DirAccess.remove_absolute(blocker) == OK, "The original save blocker is removed")
	game.on_action("saves")
	var stored: Variant = SaveFile.read(PlayerProfile.PATH, game.profile.is_valid)
	require(stored is Dictionary and stored.journey.flags.get("proTalkedSoma", false)
		and not game.hud.save_failed and not game.hud.panel_open,
		"The retry action saves the original route instead of opening an unrelated manual-slot list")

func has_button(caption: String) -> bool:
	return game.hud.overlay.find_children("*", "Button", true, false).any(
		func(button: Button): return button.text == caption and not button.disabled and button.is_visible_in_tree())

func check_terminal_page_recovery() -> void:
	game.linear_preview.start()
	drain()
	var chapter_blocker := ProjectSettings.globalize_path(LinearPreview.SAVE_PATH + ".tmp")
	for ending: Array in [["complete", "进入间章"], ["ch3_complete", "进入间章 · 隔窗两声"], ["ch4_complete", "重玩第四章"]]:
		rules.state.linear_step = ending[0]
		rules.state.flags.linearPendantFound = true
		game.linear_preview.show_complete()
		require(DirAccess.make_dir_recursive_absolute(chapter_blocker) == OK, "The chapter end test blocks its own save: " + ending[0])
		press("返回标题")
		press("回到游戏")
		require(has_button(ending[1]) and rules.state.linear_step == ending[0],
			"Canceling a failed exit restores the chapter's continuation controls: " + ending[0])
		require(DirAccess.remove_absolute(chapter_blocker) == OK, "The chapter end blocker is removed: " + ending[0])
		game.save()
	game.start_fresh()
	drain()
	rules.state.solved.append("tower")
	game.show_ending("keeper")
	require(has_button("返回标题"), "The original ending fixture exposes its exit action")
	var original_blocker := ProjectSettings.globalize_path(PlayerProfile.PATH + ".tmp")
	require(DirAccess.make_dir_recursive_absolute(original_blocker) == OK, "The original ending test blocks only its own save")
	press("返回标题")
	press("回到游戏")
	require(has_button("返回标题") and rules.state.ending == "keeper",
		"Canceling a failed ending exit restores the ending page instead of trapping the player in the world")
	require(DirAccess.remove_absolute(original_blocker) == OK, "The original ending blocker is removed")
	game.save()
	game.start_fresh()
	drain()
	rules.state.solved.append("tower")
	require(DirAccess.make_dir_recursive_absolute(original_blocker) == OK, "The departure test blocks its own save")
	game.show_ending("departure")
	press("继续")
	press("回到游戏")
	require(has_button("返回标题") and rules.state.ending == "departure",
		"Canceling the departure's automatic exit restores an ending page without replaying the news")
	require(DirAccess.remove_absolute(original_blocker) == OK, "The departure blocker is removed")
	game.save()
	game.linear_preview.start()
	drain()
	rules.state.linear_step = "fog"
	rules.state.zone = "town"
	rules.state.flags.fogTownRiku = true
	rules.state.fog_origin = [3, 14]
	rules.state.fog_time = 0.0
	game.linear_preview.fog_timeout()
	require(DirAccess.make_dir_recursive_absolute(chapter_blocker) == OK, "The fog timeout test blocks its own save")
	press("返回标题")
	press("回到游戏")
	require(has_button("重试雾中搜寻"), "Canceling a failed fog-timeout exit restores the retry action")
	require(DirAccess.remove_absolute(chapter_blocker) == OK, "The fog timeout blocker is removed")
	press("重试雾中搜寻")
	require(rules.state.ending.is_empty() and rules.in_fog_hunt(), "The restored fog retry really resumes the search")

func check_window_close_failure() -> void:
	game.linear_preview.start()
	drain()
	var blocker := ProjectSettings.globalize_path(LinearPreview.SAVE_PATH + ".tmp")
	require(DirAccess.make_dir_recursive_absolute(blocker) == OK, "The native-close fixture blocks its own save path")
	rules.state.flags.proTalkedSoma = true
	var completed := [false]
	game.talk([["澪", "先把刚才看见的事记下来。"], ["纱夜", "嗯。慢慢说。"]], func(): completed[0] = true)
	var active_panel: Control = game.hud.dialog_card
	var line: int = game.dialogue_at
	var callback: Callable = game.after_dialogue
	root.close_requested.emit()
	require(not auto_accept_quit and is_instance_valid(game.quit_confirmation) and paused,
		"The native close signal pauses for a decision when saving fails")
	require(game.hud.dialog_card == active_panel and game.dialogue_at == line
		and game.after_dialogue == callback and not completed[0],
		"A failed native close preserves the current dialogue and its completion callback")
	var prompt: ConfirmationDialog = game.quit_confirmation
	if capture and DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		prompt.get_texture().get_image().save_png("user://polish-native-close.png")
	root.close_requested.emit()
	require(game.quit_confirmation == prompt, "Repeated native close requests reuse the same confirmation")
	prompt.confirmed.emit()
	require(game.quit_confirmation == prompt and paused and game.hud.save_failed,
		"A failed save retry keeps the exit prompt and story paused")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	require(paused and game.quit_confirmation == prompt,
		"Returning from the background keeps a pending exit confirmation paused")
	if DisplayServer.get_name() == "headless":
		prompt.get_cancel_button().pressed.emit()
	else:
		for pressed: bool in [true, false]:
			var escape := InputEventKey.new()
			escape.keycode = KEY_ESCAPE
			escape.physical_keycode = KEY_ESCAPE
			escape.pressed = pressed
			escape.window_id = prompt.get_window_id()
			Input.parse_input_event(escape)
			Input.flush_buffered_events()
	await process_frame
	require(not paused and not is_instance_valid(game.quit_confirmation)
		and game.hud.dialog_card == active_panel and game.dialogue_at == line,
		"Canceling native close resumes the same dialogue in place")
	drain()
	require(completed[0], "The preserved dialogue still invokes its original callback exactly when finished")
	completed[0] = false
	game.show_cg("prologueSaya", func(): completed[0] = true, true)
	var picture: TextureRect = game.hud.closeup_picture
	root.close_requested.emit()
	require(paused and game.hud.closeup_picture == picture and not completed[0],
		"A failed native close also preserves the visible CG")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.quit_confirmation.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	require(paused and game.app_paused, "Canceling the exit prompt while backgrounded keeps the game paused")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	require(not paused and game.hud.closeup_picture == picture,
		"Returning from the background resumes the preserved CG")
	press("继续")
	require(completed[0], "The preserved CG continuation still runs once")
	game.hud.close()
	await process_frame
	var movement := InputEventKey.new()
	movement.physical_keycode = KEY_D
	movement.keycode = KEY_D
	movement.window_id = root.get_window_id()
	movement.pressed = true
	Input.parse_input_event(movement)
	Input.flush_buffered_events()
	require(game.kbd_axis != Vector2i.ZERO, "A real held direction reaches the game before native close")
	root.close_requested.emit()
	var release := movement.duplicate() as InputEventKey
	release.pressed = false
	release.window_id = game.quit_confirmation.get_window_id()
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	game.quit_confirmation.get_cancel_button().pressed.emit()
	await process_frame
	require(game.kbd_axis == Vector2i.ZERO and game.kbd_pending == Vector2i.ZERO
		and game.held_keys.is_empty() and game.queued_inspection.is_empty(),
		"Releasing movement in the exit prompt cannot leave movement or a queued investigation active")
	require(DirAccess.remove_absolute(blocker) == OK, "The native-close fixture releases its save blocker")
	require(game.save(), "The native-close fixture can save again after recovery")

func check_window_close_completion() -> void:
	game.hud.close()
	rules.state.flags.proTalkedAoi = true
	var discard := "--discard-close" in OS.get_cmdline_user_args()
	var retry := "--retry-close" in OS.get_cmdline_user_args()
	if discard or retry:
		var blocker := ProjectSettings.globalize_path(LinearPreview.SAVE_PATH + ".tmp")
		require(DirAccess.make_dir_recursive_absolute(blocker) == OK, "The confirmed-close fixture blocks only its own save path")
		root.close_requested.emit()
		if discard:
			game.quit_confirmation.custom_action.emit(&"discard")
		else:
			require(DirAccess.remove_absolute(blocker) == OK, "The close retry restores writable storage")
			game.quit_confirmation.confirmed.emit()
	else:
		root.close_requested.emit()
	var stored: Variant = SaveFile.read(LinearPreview.SAVE_PATH, game.linear_preview.valid_save)
	require(stored is Dictionary and stored.flags.get("proTalkedAoi", false) == not discard,
		"Native exit preserves the last disk state on explicit discard and writes progress on successful save")
	await process_frame
	require(false, "The confirmed native close must terminate the process")
