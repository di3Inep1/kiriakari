extends SceneTree

var game
var rules: StoryRules
var failed := false
var capture := "--capture" in OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, stage: String) -> void:
	if not condition:
		failed = true
		printerr("FAIL: " + stage)
		quit(1)
	else:
		print("PASS: " + stage)

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	game.gallery.clear()
	game.start_fresh()
	rules = game.rules
	drain()
	await process_frame
	var stick_at: Vector2 = game.hud.stick.get_global_rect().get_center()
	touch(stick_at, 0, true)
	require(game.hud.stick.direction == Vector2i.ZERO, "Touch joystick has a center dead zone")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = stick_at + Vector2(39, 0)
	root.push_input(drag, true)
	require(game.hud.stick.direction == Vector2i.RIGHT, "Touch drag selects a cardinal direction")
	var turn := drag.duplicate() as InputEventScreenDrag
	turn.position = stick_at + Vector2(0, -39)
	root.push_input(turn, true)
	require(game.hud.stick.direction == Vector2i.UP, "Direction changes within one drag")
	touch(turn.position, 0, false)
	require(game.hud.stick.direction == Vector2i.ZERO, "Touch release recenters the stick")
	game.hud.stick.clear()
	var before := StoryRules.cell(rules.state.player)
	touch(stick_at + Vector2(39, 0), 0, true)
	touch(stick_at + Vector2(39, 0), 0, false)
	game._process(.01)
	game._process(.16)
	require(StoryRules.cell(rules.state.player) == before + Vector2i.RIGHT, "A short touch moves one tile")
	game._process(.16)
	require(StoryRules.cell(rules.state.player) == before + Vector2i.RIGHT, "A released stick never repeats a short touch")
	game.kbd_axis = Vector2i.RIGHT
	game._process(.03)
	game.on_action("inspect")
	require(game.queued_inspection == "ren" and not game.hud.panel_open, "Inspect buffers only the object ahead of the destination")
	game._process(.16)
	require(game.hud.dialog and game.queued_inspection.is_empty(), "Buffered inspect opens once after landing")
	drain()
	before = StoryRules.cell(rules.state.player)
	game.kbd_axis = Vector2i.LEFT
	game._process(.04)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._process(.3)
	var paused_save: Dictionary = game.load_json(game.SAVE_PATH)
	require(StoryRules.cell(paused_save.player) == before and game.kbd_axis == Vector2i.ZERO,
		"Backgrounding saves the last complete cell and releases input")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game._process(.3)
	require(StoryRules.cell(rules.state.player) == before, "Resuming never repeats abandoned input")
	if failed:
		return
	await screenshot("station")

	inspect("ren")
	inspect("go-station-office")
	game._process(.35)
	await screenshot("station-office")
	# Walking into the doorway must leave the room without pressing 调查.
	game.kbd_axis = Vector2i.DOWN
	game._process(.01)
	game.kbd_axis = Vector2i.ZERO
	game._process(.3)
	require(rules.state.zone == "station", "Walking into the office doorway returns to the platform")
	drain()
	inspect("go-station-office")
	require(game.map.markers.has("old-lantern"), "The uncollected lamp has a world marker")
	inspect("old-lantern")
	require(not game.map.markers.has("old-lantern"), "Collecting the lamp clears its world marker")
	inspect("parcel")
	inspect("go-station")
	require(rules.has("guideLamp") and not rules.flag("lantern"), "The lamp starts unlit")
	inspect("ren")
	inspect("toolbox")
	require(rules.has("dryMatches"), "Ren's key opens the toolbox")
	use("dryMatches")
	require(rules.has("dryMatches") and rules.flag("windTried"), "Wind leaves the matches intact")
	inspect("go-station-office")
	use("dryMatches")
	require(rules.flag("shelteredFlame") and not rules.has("dryMatches"), "Indoor ignition unlocks the lamp")
	inspect("go-station")
	require(not rules.visible_object(object("photo")), "The bench photo is hidden in the present")
	game.on_action("phase")
	game._process(1.0)
	await screenshot("station-echo")
	inspect("photo")
	inspect("date")
	inspect("ren")
	press("我答应你。天亮后，我们一起回去。")
	drain()
	inspect("puzzle-station", false)
	for n: int in range(3):
		game.puzzles.digit(1, -1)
	game.puzzles.digit(2, 1)
	for n: int in range(4):
		game.puzzles.digit(3, -1)
	require(game.puzzles.digits[1].text == "7" and game.puzzles.digits[3].text == "6",
		"Ticket drums reflect the entered digits")
	await screenshot("station-mechanism")
	press("确认")
	drain()
	inspect("go-town")
	require(rules.state.zone == "town", "The station gate unlocks a path to town")

	inspect("nagi")
	inspect("nagi")
	inspect("crane")
	inspect("basket")
	inspect("well")
	inspect("go-town-workshop")
	inspect("paste-table")
	inspect("workbench", false)
	press("穿红线、补灯纸")
	drain()
	require(rules.flag("helpedNagi") and rules.flag("parcelDelivered"), "Repair and parcel quests complete")
	inspect("go-town")
	inspect("go-shrine")
	inspect("lanternOrder")
	inspect("puzzle-shrine", false)
	for mark: String in ["月","山","川","舟"]:
		press(mark)
	require(game.puzzles.lamp_order[1].text == "第 1 盏" and game.puzzles.lamp_order[0].text == "第 4 盏",
		"Shrine lamps show the order in which they were lit")
	if capture:
		await create_timer(.32).timeout
	await screenshot("shrine-mechanism")
	press("确认")
	drain()
	inspect("go-town")
	inspect("go-archive")
	inspect("archiveMail")
	inspect("archiveLamp")
	inspect("archiveGate")
	inspect("puzzle-archive", false)
	for index: int in [0, 2, 1, 3]:
		game.puzzles.records[index].pressed.emit()
	require(game.puzzles.records[0].text.contains("寄出信件") and game.puzzles.records[3].text.contains("敲响古钟"),
		"Archive cards keep their positions and swap their records")
	await screenshot("archive-mechanism")
	press("确认")
	drain()
	inspect("archiveAfterword")
	inspect("tape")
	inspect("go-tower-trail")
	inspect("go-tower")
	inspect("clockMarks")
	inspect("tower-shiori")
	inspect("puzzle-tower", false)
	var upper: ClockDial = game.puzzles.dials[0]
	game.puzzles.dials[0].pressed.emit()
	require(upper.target_turn == 1 and game.puzzles.dials[1].target_turn == 1 and game.puzzles.dials[2].target_turn == 0,
		"Turning the upper dial animates exactly the upper and middle hands")
	for index: int in [2, 2]:
		game.puzzles.dials[index].pressed.emit()
	require(game.puzzles.dials[0] == upper and upper.target_turn == 3 and game.puzzles.dials[2].target_turn == 2,
		"Interactive dial nodes stay mounted while the clockwork turns")
	if capture:
		await create_timer(.26).timeout
	await screenshot("tower-mechanism")
	press("确认")
	drain()
	inspect("go-river")
	require(game.map.world.has_node("WaterShimmer"), "River loads the tile-masked water effect")
	game._process(.35)
	await screenshot("river")
	inspect("names")
	inspect("finale")
	require(rules.missing_for_dawn().is_empty(), "All four memories and three promises are reachable")
	for choice: String in [
		"带着信，登上始发列车", "接过引灯，留下来守住今夜",
		"打碎钟芯，结束被困住的时间", "叫出她的名字，让所有灯一起渡河"
	]:
		press(choice)
		press("回到最后的选择")
	require(game.gallery.size() == 4, "All four endings can be collected and rewound")
	var saved: Variant = game.load_json(game.SAVE_PATH)
	var reloaded := StoryRules.new(rules.maps)
	require(reloaded.restore(saved) and reloaded.state.solved == StoryRules.PUZZLES, "Autosave restores chapter progression")
	verify_recovery(saved)
	await verify_backup(saved)
	if not failed:
		print("Native journey completed across all 9 connected scenes.")
	quit(int(failed))

func verify_recovery(saved: Dictionary) -> void:
	var path := "user://qa-recovery.json"
	var validate: Callable = game.validator_for(game.SAVE_PATH)
	require(SaveFile.write(path, saved, validate), "Writes the initial snapshot")
	var next := saved.duplicate(true)
	next.seen.append("qa-recovery")
	require(SaveFile.write(path, next, validate), "Atomically replaces the snapshot")
	var invalid := next.duplicate(true)
	invalid.items = [0]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(invalid))
	file.close()
	var recovered: Variant = SaveFile.read(path, validate)
	require(recovered is Dictionary and "qa-recovery" not in recovered.seen, "Invalid main snapshot falls back to its valid backup")
	require(SaveFile.write(path, next, validate), "Saving after recovery repairs the main snapshot")
	var restored: Variant = SaveFile.read(path, validate)
	require(restored is Dictionary and "qa-recovery" in restored.seen, "Repaired snapshot can be read")

func verify_backup(saved: Dictionary) -> void:
	require(game.profile.change("bookmark", saved), "Includes the manual bookmark in the player profile")
	var text: String = game.profile.export_text()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		game.show_backup_menu()
		press("复制备份")
		await create_timer(.35).timeout
		text = DisplayServer.clipboard_get()
		require(not text.is_empty(), "Backup menu writes to the platform clipboard")
	var incoming: Dictionary = game.profile.parse_text(text)
	var serialized_save: Variant = JSON.parse_string(JSON.stringify(saved))
	require(not incoming.is_empty() and incoming.journey == serialized_save
		and incoming.bookmark == serialized_save and incoming.endings.size() == 4,
		"Portable backup contains both saves and all four endings")
	if incoming.is_empty():
		return
	require(game.profile.parse_text('{"format":"something-else"}').is_empty(), "Rejects unrelated clipboard content")
	incoming.journey.player = [7, 8]
	incoming.journey.zone = "station-office"
	incoming.endings = ["dawn"]
	game.confirm_backup_import(incoming)
	press("确认恢复")
	var restarted := PlayerProfile.new(rules.maps)
	require(restarted.data.journey.zone == "station-office" and restarted.data.endings.size() == 4,
		"Restoring a backup replaces progress and keeps collected endings")

func touch(at: Vector2, index: int, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = index
	event.pressed = down
	root.push_input(event, true)

func screenshot(name: String) -> void:
	if not capture:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image:
		image.save_png(ProjectSettings.globalize_path("res://build/" + name + ".png"))

func press(text: String) -> void:
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if (child.text == text or child.tooltip_text == text) and not child.disabled:
			child.pressed.emit()
			return
	require(false, "Missing enabled button: " + text)

func drain() -> void:
	for count: int in range(20):
		if not game.hud.panel_open:
			return
		if game.hud.dialog and game.active_dialogue[game.dialogue_at].size() > 2:
			return
		var next := false
		for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
			if child is Button and child.text == "继续":
				child.pressed.emit()
				next = true
				break
		if not next:
			return
	require(false, "Dialogue did not finish")

func use(item: String) -> void:
	game.on_action("bag")
	var slot_name: String = game.BAG_CAPTIONS[StoryRules.ITEMS.keys().find(item)]
	var opened := false
	for slot: Node in game.hud.body.find_children("*", "Button", true, false):
		if slot.tooltip_text.begins_with(slot_name):
			slot.pressed.emit()
			opened = true
			break
	if not opened:
		require(false, "Missing inventory slot: " + item)
		return
	press("使用")
	drain()

func object(action: String) -> Dictionary:
	for candidate: Dictionary in game.current_zone().objects:
		if candidate.action == action:
			return candidate
	return {}

func inspect(action: String, dismiss := true) -> void:
	if failed:
		return
	var result := object(action)
	var route := path_to(result)
	if route.is_empty():
		require(false, "No path to " + action + " in " + rules.state.zone)
		return
	var destination: Vector2i = route.back()
	for index: int in range(1, route.size()):
		game.kbd_axis = route[index] - route[index - 1]
		game._process(.01)
		game.kbd_axis = Vector2i.ZERO
		game._process(.16)
	for index: int in range(4):
		if StoryRules.cell(rules.state.player) == destination and result.cells.any(func(pair: Array):
			return StoryRules.cell(pair) == destination + StoryRules.DIRECTIONS[index]):
			rules.state.facing = index
			game.facing = index
			break
	game.update_focus()
	if game.focused.get("action") != action:
		require(false, "Incorrect focused object for " + action + ": " + game.focused.get("action", "none"))
		return
	if game.map.markers.has(result.id):
		var front := MapView.feet(Vector2(rules.front_cell())) - Vector2(0, 3)
		if not game.map.focus_ring.visible or game.map.focus_ring.position != front:
			require(false, "Focus marker does not follow the inspected tile for " + action)
			return
	game.on_action("inspect")
	if dismiss:
		drain()

func path_to(target: Dictionary) -> Array[Vector2i]:
	if target.is_empty() or not rules.visible_object(target):
		return []
	var start := StoryRules.cell(rules.state.player)
	var queue: Array[Vector2i] = [start]
	var seen := {start: start}
	var goals := {}
	for pair: Array in target.cells:
		for direction: Vector2i in StoryRules.DIRECTIONS:
			goals[StoryRules.cell(pair) - direction] = true
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if goals.has(at):
			var trace: Array[Vector2i] = [at]
			while at != start:
				at = seen[at]
				trace.push_front(at)
			return trace
		for direction: Vector2i in StoryRules.DIRECTIONS:
			var next := at + direction
			if not seen.has(next) and rules.is_open(rules.state.zone, next):
				seen[next] = at
				queue.append(next)
	return []
