extends "res://tests/journey.gd"

func reload_preview() -> void:
	game.show_home()
	press("章节与存档")
	press("继续试玩")

func check_booth_furniture() -> void:
	var layout: Dictionary = rules.maps["school-broadcast"].linear_layout
	var desk: Dictionary = layout.props.filter(func(p: Dictionary): return p.id == "brd-console")[0]
	var chair: Dictionary = layout.props.filter(func(p: Dictionary): return p.id == "brd-chair")[0]
	require(desk.art == "school-details" and chair.art == "school-library-fittings",
		"The broadcast room retains the user-restored original furniture")
	if failed: return
	require(desk.region != chair.region and desk.contact_width == 86 and chair.contact_width == 20,
		"Restored furniture retains the original atlas regions and contact widths")
	require(is_equal_approx(float(desk.at[1]) + float(desk.extent[1]), 158.0)
		and is_equal_approx(float(chair.at[1]) + float(chair.extent[1]), 182.0),
		"Restored furniture retains the existing desk-foot evidence and chair anchors")
	var classic: Dictionary = rules.maps["school-broadcast"].props.filter(func(p: Dictionary): return p.id == "brd-console")[0]
	require(classic.art == "pl-sch-console", "The original story keeps its own broadcast-room art")

func check_console_targets() -> void:
	await process_frame
	await process_frame
	var device: TextureRect = game.hud.body.find_child("SchoolConsole", true, false)
	var image_size := device.texture.get_size()
	var fitted := image_size * minf(device.size.x / image_size.x, device.size.y / image_size.y)
	var targets := [
		["white cassette", "ch4_source", 0, Vector2(.20,.49)],
		["blue cassette", "ch4_source", 1, Vector2(.20,.64)],
		["microphone", "ch4_source", 2, Vector2(.75,.25)],
		["headphones", "ch4_output", 0, Vector2(.85,.80)],
		["speaker toggle", "ch4_output", 1, Vector2(.642,.43)],
	]
	for screen_touch: bool in [false, true]:
		var kind := "Touch" if screen_touch else "Mouse"
		for target: Array in targets:
			press("蓝圈带" if target[2] == 0 else "白圈带")
			press("走廊喇叭" if target[2] == 0 else "监听耳机")
			var untouched: String = "ch4_output" if target[1] == "ch4_source" else "ch4_source"
			var previous: int = rules.state[untouched]
			await point_at_console(device, fitted, target[3], screen_touch)
			require(int(rules.state[target[1]]) == target[2] and int(rules.state[untouched]) == previous,
				"%s on the depicted %s changes only its own signal control" % [kind,target[0]])
			if failed: return
		press("蓝圈带")
		press("监听耳机")
		await point_at_console(device, fitted, Vector2(.76,.51), screen_touch)
		require(int(rules.state.ch4_source) == 1 and int(rules.state.ch4_output) == 0,
			kind + " on the cassette deck does not accidentally select the neighboring microphone")

func point_at_console(device: TextureRect, fitted: Vector2, uv: Vector2, screen_touch: bool) -> void:
	var point: Vector2 = device.get_global_transform_with_canvas() * ((device.size - fitted) * .5 + fitted * uv)
	for down: bool in [true, false]:
		if screen_touch:
			var finger := InputEventScreenTouch.new()
			finger.position = point
			finger.pressed = down
			root.push_input(finger, true)
		else:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.position = point
			mouse.pressed = down
			root.push_input(mouse, true)
	await process_frame

func school_stage(step: String, zone: String, era: String, actor: int) -> bool:
	var ok: bool = game.linear_preview.step() == step and rules.state.zone == zone and rules.active_era() == era and rules.controlled_actor() == actor
	require(ok, "%s in %s on %s, controlling actor %d" % [step,zone,era,actor])
	if ok:
		require(rules.is_open(zone, StoryRules.cell(rules.state.player)), "Player has a walkable tile in " + zone)
		if actor in [6,7]:
			var idle: Texture2D = game.map.party_frame(actor, game.facing, 0)
			require(idle != null and game.map.hero.texture == idle and game.map.party_frame(actor, game.facing, 8) != idle, "The controlled companion has an idle pose and a walking cycle")
		var cast := rules.linear_staged_actors(zone)
		for who: String in cast:
			require(not path_to(object(who)).is_empty() and cast[who] != StoryRules.cell(rules.state.player), "Reachable companion " + who)
	return ok and not failed

func enter_school(check_return: bool) -> void:
	inspect("go-school-east-bank")
	if not school_stage("ch4_records","school-east-bank","present",0): return
	if check_return:
		reload_preview()
		require(rules.state.zone == StoryRules.Campus.BANK and rules.state.player == [2,11] and rules.state.facing == 2, "Resume facing inland at the same bank approach")
		require(range(2,15).all(func(x): return rules.is_open(StoryRules.Campus.BANK,Vector2i(x,11))),
			"The bridge deck, abutment and dirt approach form an unbroken walk to the stair foot")
		require(range(8).all(func(x): return (not rules.is_open(StoryRules.Campus.BANK,Vector2i(x,10))
			and not rules.is_open(StoryRules.Campus.BANK,Vector2i(x,12)))),
			"The bridge railings and abutment walls keep the player on the crossing")
		require(range(3,10).all(func(y): return (not rules.is_open(StoryRules.Campus.BANK,Vector2i(11,y))
			and not rules.is_open(StoryRules.Campus.BANK,Vector2i(15,y)))),
			"The stone stair shoulders remain outside the walking surface")
		require(not rules.flag("linearCh4SideGate") and not path_to(object("go-school-courtyard")).is_empty(),
			"The uphill landing is reachable before opening the gate in the courtyard")
	inspect("ch4-bank-rail")
	inspect("ch4-bank-stone")
	if check_return:
		inspect("go-town")
		require(rules.state.player == [33,14] and rules.state.facing == 1,"Return to the street at the lamp side of the bridge")
		inspect("go-school-east-bank")
		game.linear_preview.place_player(Vector2i(13,1),3)
		game.update_focus()
		require(game.focused.get("action") == "go-school-courtyard",
			"The open summit landing faces the route to the courtyard gate")
	require(StoryRules.Campus.river_gain(Vector2i(2,11)) > StoryRules.Campus.river_gain(Vector2i(13,8))
		and StoryRules.Campus.river_gain(Vector2i(13,8)) > StoryRules.Campus.river_gain(Vector2i(13,1)), "The river recedes on both legs of the slope")
	inspect("go-school-courtyard")
	require(not rules.is_open("school-courtyard",Vector2i(7,11)) and path_to(object("go-school-entrance")).is_empty(),"The closed side gate separates the road and courtyard")
	if check_return:
		reload_preview()
		require(not rules.flag("linearCh4SideGate") and rules.state.zone == StoryRules.Campus.COURT and rules.state.player == [7,13] and rules.state.facing == 3, "A courtyard save remembers the unopened gate and approach")
		inspect("go-school-east-bank")
		require(rules.state.player == [13,1] and rules.state.facing == 0
			and rules.is_open(StoryRules.Campus.BANK,Vector2i(13,2)),
			"Returning from the locked courtyard gate puts the player on the landing facing downhill")
		inspect("go-school-courtyard")
	inspect("ch4-side-latch",false)
	require(game.map.world.get_node_or_null("SayaAtSideGate") != null, "Saya reaches the latch during her line")
	drain()
	require(rules.is_open("school-courtyard",Vector2i(7,11)), "The open side gate admits the party")
	require(game.map.world.get_node_or_null("SayaAtSideGate") == null, "The gate helper rejoins the walking party")
	inspect("ch4-gate-crest")
	if check_return:
		inspect("ch4-yard-arrow")
		inspect("ch4-yard-beans")
		require(rules.is_open(StoryRules.Campus.COURT,Vector2i(12,6)) and rules.is_open(StoryRules.Campus.COURT,Vector2i(14,6)),
			"Both sides of the stone porch are usable")
	inspect("go-school-entrance")
	if not school_stage("ch4_records","school-entrance","present",0): return
	if check_return:
		reload_preview()
		require(rules.flag("linearCh4SideGate") and rules.state.zone == StoryRules.Campus.ENTRY and rules.state.player == [8,8] and rules.state.facing == 3, "Resume facing the two foyer passages with the side gate open")
		inspect("go-school-courtyard")
		inspect("go-school-entrance")
	inspect("ch4-directory")
	inspect("ch4-shoes")
	require(not path_to(object("go-archive")).is_empty() and not path_to(object("go-school-corridor")).is_empty(),
		"Both branches can be reached directly from the entrance")
	if check_return:
		inspect("go-school-corridor")
		require(rules.state.player == [2,8] and rules.state.facing == 3,
			"The foyer leads into the south end of the teaching corridor facing north")
		inspect("go-archive")
		require(rules.state.player == [17,6] and rules.state.facing == 1,
			"The corridor west passage enters the library through its east wall facing west")
		inspect("go-school-corridor")
		require(rules.state.player == [1,5] and rules.state.facing == 2,
			"The library east passage enters the corridor through its west wall facing east")
		inspect("go-school-entrance")
		require(rules.state.player == [12,3] and rules.state.facing == 0,
			"Leaving the corridor to the south returns to the foyer teaching passage facing south")

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if "--school-film" in OS.get_cmdline_user_args():
		await film_playback()
		return
	if "--campus-touch" in OS.get_cmdline_user_args():
		await campus_touch()
		return
	game.set_process(false)
	game.score.set_enabled(false)
	game.start_fresh()
	game.show_home()
	rules = game.rules
	check_booth_furniture()
	if failed: return
	var classic := JSON.stringify(game.profile.data.journey)
	var gallery := JSON.stringify(game.gallery)
	# Save through the previous chapter's schema, with no fourth-chapter flags.
	rules.reset()
	rules.state.merge({"zone":"town","player":[15,23],"linear_step":"ch3_complete","solved":["station"]},true)
	for key in ["lampFound","lantern","linearPendantFound","linearCraneMemory","linearCh3EvidenceFound","linearCh3WindowMemory"]:
		rules.state.flags[key] = true
	game.begin_play(false)
	reload_preview()
	press("进入第四章 · 门外的人")
	var southern_party := rules.linear_staged_actors("town")
	require(StoryRules.cell(rules.state.player) == StoryRules.MIO_AT_WALL and southern_party["linear-saya"] == StoryRules.SAYA_AT_WALL
		and southern_party["linear-soma"] == StoryRules.SOMA_AT_WALL, "All three read the map together where the interlude ended")
	drain()
	require(rules.state.player == [26,15], "The party reaches the east street together after reading the map")
	if not school_stage("ch4_bridge","town","present",0): return
	game.change_zone(StoryRules.Campus.BANK)
	require(rules.state.zone == "town", "The new east bank stays out of reach before the lamp reveals the bridge")
	game.change_zone("archive")
	require(rules.state.zone == "town" and not rules.is_open("town", StoryRules.Terraces.EAST_BRIDGE), "Fog seals the east approach until the lamp is lowered")
	inspect("ch4-south-fog")
	inspect("ch4-bridge")
	if failed: return
	require(rules.is_open("town", StoryRules.Terraces.EAST_BRIDGE) and game.map.world.find_child("EastBridgeMist", true, false) == null, "Only the east bridge opens")
	await screenshot("ch4-east-bridge")
	enter_school(true)
	inspect("go-archive")
	inspect("go-school-entrance")
	inspect("go-archive")
	inspect("ch4-archive-index",false)
	await screenshot("ch4-work-order")
	press("放大 / 还原")
	press("抄下登记")
	drain()
	inspect("go-school-corridor")
	inspect("ch4-door")
	game.change_zone("school-broadcast")
	require(rules.state.zone == "school-corridor", "The present-day boards block direct travel into the booth")
	inspect("ch4-cor-east-window")
	require(rules.front_cell() == Vector2i(15,2) and not rules.flag("linearCh4Wire"),"Looking through the right window cannot award the speaker evidence")
	inspect("ch4-cor-speaker")
	require(rules.front_cell() == Vector2i(13,2) and rules.flag("linearCh4Wire"), "The disconnected wire belongs to the clock-side speaker")
	inspect("go-school-infirmary")
	inspect("ch4-inf-records",false)
	press("合上登记簿")
	require(not rules.flag("linearCh4Matched"), "The register alone cannot associate the desks")
	inspect("ch4-inf-medcab")
	inspect("go-school-corridor")
	inspect("go-school-classroom")
	inspect("ch4-cls-mio-desk")
	inspect("ch4-cls-shiori-desk")
	press("先记住桌号")
	require(rules.state.zone == "school-classroom" and not rules.flag("linearCh4Matched"),
		"The copied register can be left for later without forcing a return to the infirmary")
	reload_preview()
	inspect("ch4-cls-mio-desk",false)
	var copied_labels: Array[Node] = game.hud.body.find_children("*","Label",true,false)
	require(copied_labels.any(func(label): return "抄下的两行" in label.text),
		"Revisiting either target desk after reload opens Saya's copied register in place")
	await screenshot("ch4-desk-copy")
	press("窗边写澪，门边写栞")
	require(not rules.flag("linearCh4Matched"), "An incorrect attribution keeps both sources available")
	press("窗边写栞，门边写澪")
	drain()
	require(rules.state.zone == "school-classroom" and rules.flag("linearCh4Matched"),
		"Reading the medical record first allows both desk names to be matched inside the classroom")
	inspect("go-school-corridor")
	await finish_from_corridor()
	if failed: return
	replay_teaching_first()
	if failed: return
	await finish_from_corridor(true)
	if failed: return
	check_school_saves()
	game.show_home()
	require(JSON.stringify(game.profile.data.journey) == classic and JSON.stringify(game.gallery) == gallery, "Classic saves and endings remain independent")
	game.free()
	if not failed: quit(0)

func finish_from_corridor(direct_report := false) -> void:
	inspect("ch4-door",false)
	press("沿印口照过去")
	drain()
	if not school_stage("ch4_seal","school-corridor","0715",0): return
	require(not rules.is_open("school-corridor",Vector2i(18,2)), "July 15 boards physically close the booth threshold")
	inspect("go-school-entrance")
	require(rules.active_era()=="0715","Returning to the foyer preserves the date")
	inspect("ch4-directory")
	inspect("go-archive")
	reload_preview()
	if not school_stage("ch4_seal", "archive", "0715", 0): return
	var flags_before: Dictionary = rules.state.flags.duplicate(true)
	inspect("ch4-archive-index", false)
	var pages: Array = game.hud.body.find_children("*", "Label", true, false).map(func(label): return label.text)
	require("南巷当夜" not in game.focused.name and pages.any(func(line): return "空表" in line)
		and pages.any(func(line): return "七月十二日" in line) and not pages.any(func(line): return "十六日" in line),
		"On July 15 the physical binder contains the July 12 work order and blank closure forms")
	if failed: return
	press("合上登记夹")
	game.show_journal()
	press("回看 · 南巷封路登记")
	pages = game.hud.body.find_children("*", "Label", true, false).map(func(label): return label.text)
	require(pages.any(func(line): return "七月十六日夜" in line and "落石" in line),
		"The journal retains the later entry the party copied in the present")
	press("返回手记")
	game.handle_back()
	require(rules.active_era() == "0715" and rules.state.flags == flags_before,
		"Rereading the two sources leaves the investigation and date unchanged")
	inspect("go-school-corridor")
	await screenshot("ch4-sealed-hall")
	inspect("ch4-door",false)
	press("核对记录")
	require(game.linear_preview.step() == "ch4_seal", "An incorrect chronology cannot move the date")
	press("翻看三份原始记录")
	press("交换前两张")
	reload_preview()
	require(game.linear_preview.Chapter4.Inquiry.card_order(rules.state.ch4_order) == [0,2,1], "A partial arrangement survives loading a JSON save")
	inspect("ch4-door",false)
	press("交换后两张")
	await process_frame
	await process_frame
	var source_cards := 0
	for label: Node in game.hud.body.find_children("*","Label",true,false):
		if label.text.get_slice(" · ",0) in game.linear_preview.Chapter4.Inquiry.CARDS:
			source_cards += 1
			require(label.get_line_count() == 1, "Each dated observation and its source fit on one readable line")
	require(source_cards == 3, "The timeline distinguishes two historical records from Saya's direct wire observation")
	for button: Node in game.hud.body.find_children("*","Button",true,false):
		if button.text.begins_with("交换"): require(button.size.x >= 100.0 and button.size.y >= 34.0, "Chronology swap labels have readable touch targets")
	await screenshot("ch4-dates")
	press("十二日进门，分别试磁带和话筒")
	drain()
	if not school_stage("ch4_test","school-corridor","0712",6): return
	require(rules.is_open("school-corridor",Vector2i(18,2)), "July 12 uses the same threshold with an open door")
	require(not rules.is_open(StoryRules.Campus.HALL,Vector2i(4,2)) and not rules.is_open(StoryRules.Campus.HALL,Vector2i(11,2)),
		"The classroom and infirmary are physically shut during the experiment")
	inspect("ch4-stay-at-booth")
	inspect("go-school-broadcast")
	require(rules.linear_staged_actors("school-broadcast").get("linear-saya") == Vector2i(6,9)
		and rules.is_open("school-broadcast",Vector2i(7,9)), "Saya witnesses the test from the corridor side of the clear threshold")
	require(not [6,5] in object("ch4-brd-console").cells, "The July 12 sound test operates the desk before any glasses appear")
	await screenshot("ch4-open-booth")
	inspect("ch4-brd-console")
	inspect("ch4-brd-tapes")
	inspect("ch4-brd-console",false)
	press("白圈带")
	press("试送信号")
	press("蓝圈带")
	press("走廊喇叭")
	press("试送信号")
	require(not rules.flag("linearCh4SentSample"), "Sending an unverified reel cannot satisfy the reference test")
	press("监听耳机")
	press("试送信号")
	require(rules.flag("linearCh4HeardSample"), "The two-note reference is audible or readable in monitoring")
	reload_preview()
	if not school_stage("ch4_test","school-broadcast","0712",6): return
	inspect("ch4-brd-console",false)
	require(int(rules.state.ch4_source) == 1 and int(rules.state.ch4_output) == 0, "Console settings and audition survive resume")
	await screenshot("ch4-console")
	await check_console_targets()
	if failed: return
	press("走廊喇叭")
	press("试送信号")
	press("台式话筒")
	press("试送信号")
	drain()
	var checkpoint := rules.state.duplicate(true)
	for candy in [true,false]:
		if not candy:
			rules.state = checkpoint.duplicate(true)
			game.begin_play(false)
			inspect("ch4-brd-console",false)
			press("试送信号")
			drain()
		press("提起陆的橘子糖" if candy else "提起葵画的票夹")
		drain()
		if not school_stage("ch4_echo","school-corridor","present",7): return
		reload_preview()
		drain()
		require(rules.flag("linearCh4Candy") == candy and not rules.linear_staged_actors("school-corridor").has("linear-soma"), "The chosen live phrase survives, Soma is absent")
		inspect("ch4-cor-speaker",false)
		press("请澪把灯移开")
		press("问一个他没听过的问题")
		require(not rules.flag("linearCh4Asked"), "Asking in silence supplies no comparison")
		reload_preview()
		inspect("ch4-cor-speaker",false)
		press("把灯照回朱印")
		press("问一个他没听过的问题")
		var subtitle: String = game.linear_preview.Chapter4.Inquiry.phrase(game)
		var labels: Array[Node] = game.hud.body.find_children("*","Label",true,false)
		require(labels.any(func(label): return subtitle in label.text), "The return signal repeats the player's own phrase")
		press("拿复写页回十二日找他")
		drain()
		if not school_stage("ch4_return","school-corridor","0712",7): return
	inspect("go-school-broadcast")
	inspect("go-school-corridor")
	require(game.linear_preview.step() == "ch4_return", "Leaving early cannot award the missing glasses or completion")
	inspect("go-school-broadcast")
	game.linear_preview.place_player(Vector2i(6,6),3)
	game.update_focus()
	require(game.focused.get("action") == "ch4-brd-console" and game.focused.get("focusAt") == [203,161],
		"Facing the spectacles and paper on the floor selects the evidence at the foot of the desk")
	inspect("ch4-brd-console",false)
	await screenshot("ch4-glasses")
	drain()
	reload_preview()
	require("走出广播室" in rules.objective() and "书库" in rules.objective(),
		"Reloading after the discovery directs Saya out of the booth instead of repeating the search")
	inspect("ch4-brd-console",false)
	require(game.hud.closeup_picture == null and rules.flag("linearCh4Glasses"),
		"Rechecking the photographed evidence gives a short reminder without replaying its reveal")
	drain()
	inspect("go-school-corridor")
	drain()
	if not school_stage("ch4_report","school-corridor","present",7): return
	inspect("go-archive")
	inspect("ch4-go-tower-trail", false)
	require(StoryRules.cell(rules.state.player) == Vector2i(16,3) and rules.front_cell() == Vector2i(16,2),
		"The last report can be opened directly against the northeast transfer plaque")
	var report_labels: Array[Node] = game.hud.body.find_children("*","Label",true,false)
	require(report_labels.any(func(label): return "纱夜记 · 十二日" in label.text)
		and report_labels.any(func(label): return "澪补 · 现世" in label.text),
		"The closing report identifies who witnessed the stopped tape and who moved the lamp")
	await screenshot("ch4-witness-report")
	require(not rules.flag("linearCh4TapeRuledOut") and not rules.flag("linearCh4LiveRuledOut"),
		"Opening the report leaves its confirmation pending")
	if direct_report:
		press("记下观察，翻过移交牌")
		require(rules.flag("linearCh4TapeRuledOut") and rules.flag("linearCh4LiveRuledOut") and game.hud.dialog,
			"A first visit to the plaque confirms both witnesses and turns it over in one action")
	else:
		press("收起复写页")
		# An old save may contain only one of the former evidence pairings.
		rules.state.flags.linearCh4LiveRuledOut = true
		game.save()
		reload_preview()
		require(rules.flag("linearCh4LiveRuledOut") and not rules.flag("linearCh4TapeRuledOut"),
			"An older half-finished testimony keeps its existing observation after loading")
		inspect("ch4-chronology",false)
		press("记下观察，去查侧门")
		require(rules.flag("linearCh4TapeRuledOut") and rules.flag("linearCh4LiveRuledOut")
			and game.linear_preview.step() == "ch4_report", "One confirmation records the experiment without repeating both evidence quizzes")
		reload_preview()
		inspect("ch4-go-tower-trail",false)
		require(game.hud.dialog, "A confirmed report proceeds directly to the transfer plaque without reopening a quiz")
	drain()
	reload_preview()
	if not school_stage("ch4_complete","archive","present",7): return
	var end_labels: Array[Node] = game.hud.body.find_children("*","Label",true,false)
	require(end_labels.any(func(label): return "后续章节尚未开放" in label.text),
		"The fourth-chapter ending identifies the boundary of the playable story")
	await screenshot("ch4-ending")

func replay_teaching_first() -> void:
	press("回看手记")
	var end := JSON.stringify(rules.state)
	press("回看 · 南巷封路登记")
	press("返回手记")
	press("回看 · 调音台下的镜架")
	press("返回手记")
	press("返回章末")
	require(JSON.stringify(rules.state) == end, "Journal reviews leave the completed school save unchanged")
	press("重玩第四章")
	press("返回章末")
	require(JSON.stringify(rules.state) == end, "Canceling replay preserves all notes")
	press("重玩第四章")
	press("开始重玩")
	drain()
	require(rules.flag("linearCh3WindowMemory") and not rules.flag("linearCh4Glasses") and not rules.state.has("ch4_order") and not rules.state.has("ch4_source"), "Replaying clears only the school investigation")
	inspect("ch4-bridge")
	enter_school(false)
	inspect("go-school-corridor")
	require(not rules.flag("linearCh4File"), "The teaching wing admits the party before the archive")
	inspect("go-school-classroom")
	inspect("ch4-cls-shiori-desk")
	inspect("ch4-cls-mio-desk")
	inspect("go-school-corridor")
	inspect("go-school-infirmary")
	inspect("ch4-inf-records",false)
	press("合上登记簿")
	var medical_checkpoint: Dictionary = rules.state.duplicate(true)
	require(rules.flag("linearCh4WindowDesk") and rules.flag("linearCh4AisleDesk")
		and rules.flag("linearCh4Medical") and not rules.flag("linearCh4Matched") and not rules.flag("linearCh4File"),
		"Both desks and the medical register can be read before matching names or visiting the archive")
	inspect("go-school-corridor")
	inspect("go-archive")
	inspect("ch4-archive-index",false)
	press("抄下登记")
	require("回教室" in game.active_dialogue.back()[1] and "抄下的体检登记" in game.active_dialogue.back()[1]
		and "保健室" not in game.active_dialogue.back()[1],
		"The first archive copy sends an unmatched party with medical notes back to the desks")
	drain()
	inspect("go-school-corridor")
	inspect("go-school-classroom")
	inspect("ch4-cls-shiori-desk",false)
	press("窗边写栞，门边写澪")
	drain()
	require(rules.state.zone == "school-classroom" and rules.flag("linearCh4Matched"),
		"The archive hint leads to matching the carried register at a desk without revisiting the infirmary")
	# Revisit the earlier checkpoint to retain the matched-before-archive route.
	require(rules.restore(medical_checkpoint), "The earlier medical checkpoint remains loadable")
	game.begin_play(false)
	inspect("ch4-inf-records",false)
	press("窗边写栞，门边写澪")
	drain()
	inspect("go-school-corridor")
	inspect("ch4-cor-speaker")
	inspect("go-school-entrance")
	inspect("go-archive")
	inspect("ch4-archive-index",false)
	press("抄下登记")
	require("工单上写的乙三" in game.active_dialogue.back()[1], "A late archive visit acknowledges the matched desks")
	drain()
	inspect("go-school-corridor")

func check_school_saves() -> void:
	var probe := StoryRules.new(game.content.maps,game.story.zones)
	for id: String in StoryRules.SCHOOL_ROOMS:
		var old: Dictionary = rules.state.duplicate(true)
		old.zone = id
		old.linear_step = "ch4_test" if id == "school-broadcast" else "ch4_records"
		old.phase = "echo" if id == "school-broadcast" else "present"
		old.era = "0712" if id == "school-broadcast" else "present"
		if "0712" not in old.unlocked_eras: old.unlocked_eras.append("0712")
		old.flags.erase("linearCh4SideGate")
		old.player = game.story.zones[id].spawn.duplicate()
		var loaded := probe.restore(old)
		require(loaded and probe.state.zone == id and StoryRules.cell(probe.state.player) == StoryRules.cell(old.player)
			and probe.flag("linearCh4SideGate"), "Pre-expansion save in %s restores at %s with side gate open (%s)" % [id,probe.state.player,loaded])
	var boarded: Dictionary = rules.state.duplicate(true)
	boarded.zone = "school-corridor"
	boarded.linear_step = "ch4_seal"
	boarded.phase = "echo"
	boarded.era = "0715"
	boarded.player = [18,2]
	require(probe.restore(boarded) and probe.state.zone == "school-corridor" and probe.is_open(probe.state.zone,StoryRules.cell(probe.state.player)),
		"A pre-expansion save on the July 15 threshold resumes on the walkable side")
	var seat: Dictionary = boarded.duplicate(true)
	seat.zone = "school-classroom"
	seat.player = [StoryRules.Campus.AISLE_SEAT.x,StoryRules.Campus.AISLE_SEAT.y]
	require(probe.restore(seat) and probe.state.zone == seat.zone and probe.is_open(seat.zone,StoryRules.cell(probe.state.player)),
		"A save under the relocated aisle desk resumes inside its own classroom")
	var outside: Dictionary = rules.state.duplicate(true)
	outside.merge({"zone":StoryRules.Campus.COURT,"player":[6,8],"linear_step":"ch4_records","phase":"present","era":"present"},true)
	outside.flags.linearCh4SideGate = true
	require(probe.restore(outside) and probe.state.player == [13,7],
		"A save under the new school bench stays inside the open courtyard")
	outside.zone = StoryRules.Campus.BANK
	outside.player = [12,0]
	require(probe.restore(outside) and probe.state.player == [13,1],
		"A saved player at the former stair exit resumes beside the summit gate")

func campus_touch() -> void:
	rules = game.rules
	game.score.set_enabled(false)
	rules.reset()
	rules.state.merge({"zone":StoryRules.Campus.COURT,"player":[7,12],"facing":3,"linear_step":"ch4_records"},true)
	for key in ["lampFound","lantern","linearCh4Intro","linearCh4BridgeOpen","linearCh4Arrived"]: rules.state.flags[key] = true
	game.begin_play(false)
	game.hud.set_desktop_mode(false)
	game.hud.close()
	game.update_focus()
	await process_frame
	require(game.focused.get("action") == "ch4-side-latch","The touch control faces the closed latch")
	await tap_campus_control()
	require(game.hud.dialog and game.dialogue_at == 0,"A single tap on the gate opens its first line")
	drain()
	require(rules.flag("linearCh4SideGate"),"The latch stays open after its dialogue")
	game.change_zone(StoryRules.Campus.ENTRY)
	for wing: Array in [[4,"archive"],[12,StoryRules.Campus.HALL]]:
		game.linear_preview.place_player(Vector2i(wing[0],3),3)
		game.update_focus()
		require(game.focused.get("action") == "go-"+str(wing[1]),"The foyer control names the facing wing")
		await tap_campus_control()
		require(rules.state.zone == wing[1],"A touch enters "+str(wing[1]))
		game.change_zone(StoryRules.Campus.ENTRY)
	game.queue_free()
	await process_frame
	await process_frame
	if not failed: quit(0)

func tap_campus_control() -> void:
	await process_frame
	var at: Vector2 = game.hud.inspect.get_global_rect().get_center()
	for down: bool in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = down
		Input.parse_input_event(event.xformed_by(root.get_final_transform()))
		Input.flush_buffered_events()
	await process_frame
	await process_frame

func film_playback() -> void:
	var touch_mode := "--touch" in OS.get_cmdline_user_args()
	game.hud.set_desktop_mode(not touch_mode)
	rules = game.rules
	rules.reset()
	rules.state.merge({"zone":"school-corridor","player":[18,3],"linear_step":"ch4_echo"},true)
	rules.state.flags.lampFound = true
	rules.state.flags.lantern = true
	rules.state.flags.linearCh4Candy = true
	game.set_reduced_motion(false)
	game.score.set_sfx_enabled(true)
	game.begin_play(false)
	var still: TextureRect = game.hud.closeup_picture
	var video := still.get_node_or_null("SchoolDoorFilm") as VideoStreamPlayer
	if not is_instance_valid(video):
		require(false,"Normal motion must create the school film player")
		return
	var deadline := Time.get_ticks_msec() + 14000
	while video.stream_position < .25 and Time.get_ticks_msec() < deadline: await process_frame
	require(video.is_playing() and still.get_node("SchoolFilmCaption").text == "带轮已经停住。",
		"The opening cassette-deck close-up identifies the stopped reels")
	if touch_mode:
		var caption: Label = still.get_node("SchoolFilmCaption")
		require(caption.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE
			and still.get_global_rect().encloses(caption.get_global_rect()),
			"Mobile film captions remain readable and fit inside the scene")
	await screenshot("ch4-stopped-reel")
	while video.stream_position < 2.1 and Time.get_ticks_msec() < deadline: await process_frame
	require(still.get_node("SchoolFilmCaption").text == "木板挡住门缝。",
		"The sealed-door cut keeps its timed caption")
	while video.stream_position < 4.05 and Time.get_ticks_msec() < deadline: await process_frame
	require(video.is_playing() and video.stream_position >= 4.0 and still.texture == video.get_video_texture(), "The exported-format Theora frames play inside the dialogue cell")
	require(still.get_node("SchoolFilmCaption").text == "断线的喇叭响了两声。", "The final sound cue has a timed caption")
	var playing_double := func(player: AudioStreamPlayer): return player.playing and player.stream == GameScore.SCHOOL_DOUBLE
	require(game.score.sfx_pool.any(playing_double), "The two-note signal starts during the speaker shot")
	await screenshot("ch4-speaker-film")
	while video.is_playing() and Time.get_ticks_msec() < deadline: await process_frame
	await process_frame
	require(still.texture == game.linear_preview.Chapter4.SPEAKER and game.dialogue_at == 0, "The film settles on the witness and waits for the player")
	game.linear_preview.Chapter4.witness(game)
	var skipped: VideoStreamPlayer = game.hud.closeup_picture.get_node("SchoolDoorFilm")
	game.next_line()
	await process_frame
	await process_frame
	require(not is_instance_valid(skipped) and game.dialogue_at == 1, "Advancing immediately releases the film without advancing the story twice")
	game.set_reduced_motion(true)
	game.linear_preview.Chapter4.witness(game)
	require(game.hud.closeup_picture.get_node_or_null("SchoolDoorFilm") == null and game.hud.closeup_picture.texture == game.linear_preview.Chapter4.SPEAKER,
		"Reduced motion presents the still and keeps the complete dialogue")
	game.score.set_sfx_enabled(true)
	game.linear_preview.Chapter4.Inquiry.echo(game)
	press("请澪把灯移开")
	press("把灯照回朱印")
	require(game.score.sfx_pool.any(playing_double), "Lighting the seal starts the two-note signal")
	press("请澪把灯移开")
	require(not game.score.sfx_pool.any(playing_double), "Moving the lamp cuts off the signal immediately")
	game.free()
	quit(1 if failed else 0)
