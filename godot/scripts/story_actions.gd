class_name StoryActions
extends RefCounted

const COLLECTED := {"old-lantern": "lampFound", "parcel": "parcelTaken", "toolbox": "matchesFound",
	"basket": "threadTaken", "lighting-table": "lantern", "workbench": "helpedNagi",
	"ticket-0716": "ticketFound"}
const CLUE_ACTIONS := {"duty-log": "dutyLog", "workshop-record": "repairRecipe", "notice": "festivalNotice",
	"read-counterweight": "towerWeight", "read-clock-tools": "towerTools"}
const OPPOSITE_FACING := [3, 2, 1, 0]
var game
var rules: StoryRules

func _init(host) -> void:
	game = host
	rules = game.rules

func has_other_era_secret(object: Dictionary) -> bool:
	if object.is_empty() or not rules.flag("lantern"):
		return false
	var cur := rules.active_era()
	var unlocked := rules.available_eras()
	var action := str(object.get("action", ""))
	if action == "bench" and "0716" in unlocked and cur != "0716" and "photo" not in rules.state.memories:
		return true
	if action == "basket" and "0715" in unlocked and cur != "0715" and not rules.flag("threadTaken"):
		return true
	if action == "well" and "0715" in unlocked and cur != "0715" and not rules.flag("bucketFound") and not rules.flag("waterDrawn") and not rules.flag("helpedNagi"):
		return true
	if action == "well" and rules.has("wellBucket") and cur == "0715":
		return true
	if action == "shrine-hokora" and "0712" in unlocked and cur != "0712" and "shrineTaboo" not in rules.state.clues:
		return true
	if action == "archive-index" and "0712" in unlocked and cur != "0712" and "archiveTaboo" not in rules.state.clues:
		return true
	if action in ["tape", "recorder-check"] and "0717" in unlocked and cur != "0717" and not rules.flag("tapeBHeard"):
		return true
	if action == "ren" and "0717" in unlocked and cur != "0717" and not rules.flag("renConfessed"):
		return true
	if action == "finale" and "0717" in unlocked and cur != "0717" and rules.can_end("seventeenth"):
		return true
	if action == "clockMarks" and rules.can_unlock_0717() and "0717" not in unlocked and cur != "0712":
		return true
	var clue_id: String = CLUE_ACTIONS.get(action, action)
	if game.story.clues.has(clue_id) and clue_id not in rules.state.clues:
		var data: Dictionary = game.story.clues[clue_id]
		if data.has("eras"):
			if cur not in data.eras:
				for e: String in data.eras:
					if e in unlocked:
						return true
		elif cur == "present" and not data.get("anyPhase", false):
			return true
	return false

func display_name(object: Dictionary) -> String:
	match object.get("id", ""):
		"old-lantern": return "已经取空的引灯柜" if rules.flag("lampFound") else object.name
		"toolbox": return "取过火柴的维修箱" if rules.flag("matchesFound") or rules.flag("lantern") else object.name
		"parcel": return "空下来的旧木箱" if rules.flag("parcelTaken") else object.name
		"basket": return "空下来的针线篮" if rules.flag("threadTaken") or rules.flag("helpedNagi") else object.name
		"workbench": return "修好的纸灯" if rules.flag("helpedNagi") else object.name
		"paste-table": return "已调好的糨糊台" if rules.has("ricePaste") or rules.flag("helpedNagi") else object.name
		"station-lock":
			if "station" in rules.state.solved:
				if rules.active_era() == "present" and "tower" not in rules.state.solved:
					return "紧锁的现世检票闸门"
				return "已打开的检票闸门"
			return object.name
		"ticket-0716": return "已收好车票的售票台" if rules.flag("ticketFound") else object.name
		"well":
			if rules.active_era() == "0715":
				return "干涸的石井"
			if rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi") or rules.flag("waterDrawn"):
				return "搁着木桶的石井"
			return object.name
		"waiting-bench":
			if rules.active_era() == "0716" and "photo" not in rules.state.memories:
				return "候车长椅 · 淡淡的巫女残影"
			return object.name
	return object.get("name", "")

func completed(object: Dictionary) -> bool:
	var action: String = object.action
	if action == "waiting-bench-echo":
		return true
	if action == "bench":
		return rules.active_era() != "0716" or "photo" in rules.state.memories
	if action == "asumi":
		return rules.flag("parcelDelivered")
	if action == "station-gate":
		return "station" in rules.state.solved
	if action == "shrine-hokora":
		return "0712" in rules.available_eras() and "shrineTaboo" in rules.state.clues
	if action == "archive-index":
		return "archiveTaboo" in rules.state.clues if rules.active_era() == "0712" else (action in rules.state.seen)
	return (action in rules.state.memories or action in rules.state.clues
		or CLUE_ACTIONS.get(action, action) in rules.state.clues or action in rules.state.seen
		or (action.begins_with("puzzle-") and action.trim_prefix("puzzle-") in rules.state.solved)
		or rules.flag(COLLECTED.get(action, ""))
		or (action == "well" and (rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi")))
		or (action == "paste-table" and (rules.has("ricePaste") or rules.flag("helpedNagi"))))

func interact(object: Dictionary) -> void:
	var action: String = object.action
	if object.has("character"):
		game.map.face_actor(object.id, OPPOSITE_FACING[clampi(int(game.facing), 0, 3)])
	if action == "go-prologue-train":
		go_prologue_train()
	elif action == "go-station-from-train":
		go_station_from_train()
	elif action == "go-school-broadcast":
		go_school_broadcast()
	elif action.begins_with("go-"):
		game.change_zone(action.trim_prefix("go-"))
	elif action.begins_with("puzzle-"):
		game.puzzles.open(action.trim_prefix("puzzle-"))
	elif action == "pro-saya":
		pro_saya()
	elif action == "pro-riku":
		pro_riku()
	elif action == "pro-soma":
		pro_soma()
	elif action == "pro-aoi":
		pro_aoi()
	elif action == "pro-board":
		pro_board()
	elif action == "trn-saya":
		trn_saya()
	elif action == "trn-riku":
		trn_riku()
	elif action == "trn-aoi":
		trn_aoi()
	elif action == "trn-soma":
		trn_soma()
	elif action == "shrine-hokora":
		shrine_hokora()
	elif action == "archive-index":
		archive_board()
	elif action == "recorder-check":
		recorder_present()
	elif action == "trail-footprints":
		trail_footprints()
	elif action == "trail-carving":
		trail_carving()
	elif action == "river-mio-lantern":
		river_mio_lantern()
	elif object.has("sceneText"):
		var cur_era := rules.active_era()
		var text: String = object.sceneText
		if object.has("eraText") and object.eraText.has(cur_era):
			text = str(object.eraText[cur_era])
		elif rules.state.phase == "echo":
			text = game.story.sceneryEcho.get(action, text)
		game.note(text, func():
			rules.add_unique(rules.state.seen, action)
			game.changed())
	elif game.story.clues.has(action) or CLUE_ACTIONS.has(action):
		clue(CLUE_ACTIONS.get(action, action))
	elif game.story.memories.has(action):
		memory(action)
	else:
		match action:
			"old-lantern": find_lamp()
			"toolbox": toolbox()
			"parcel": parcel()
			"ticket-0716": ticket_0716()
			"station-gate": station_gate()
			"ren": ren()
			"nagi": nagi()
			"asumi": asumi()
			"lighting-table": lighting_table()
			"bench": bench()
			"waiting-bench": bench()
			"waiting-bench-echo": bench()
			"office-window": office_window()
			"basket": basket()
			"well": well()
			"paste-table": paste()
			"workbench": repair()
			"shrine-shiori": shrine_echo()
			"tower-shiori": tower_echo()
			"finale": game.finale()

func use_item(id: String) -> void:
	if not rules.has(id):
		return
	var action: String = game.focused.get("action", "")
	match id:
		"guideLamp":
			if rules.flag("lantern"):
				game.toggle_phase()
			else:
				game.hud.show_notice("引灯熄着，还需要火种。")
		"dryMatches": ignite()
		"lockerKey":
			if action == "toolbox": toolbox()
			else: game.hud.show_notice("进入站台东端的保线小屋，面向维修箱再使用钥匙。")
		"waterJar":
			if action == "paste-table": paste()
			else: game.hud.show_notice("到制灯铺，面向糨糊台使用清水。")
		"redThread", "ricePaste":
			if action == "workbench": repair()
			else: game.hud.show_notice("到制灯铺，面向修灯台使用材料。")
		"oldParcel":
			if action == "asumi" and not rules.flag("parcelDelivered"): deliver_asumi()
			else: game.hud.show_notice("包裹上写着收件人的名字：东南旧灯铺，阿澄。")
		"ticket0716":
			if action in ["ren", "station-gate"]:
				if rules.active_era() == "0716":
					punch_ticket()
				else:
					ren_present_block()
			else:
				game.hud.show_notice("票角还没有剪过。")
		"wellBucket":
			if action == "well": well()
			else: game.hud.show_notice("木桶内侧有一圈旧水痕。")
		"routeCard": game.show_map()

func clue(id: String) -> void:
	var data: Dictionary = game.story.clues[id]
	var cur_era := rules.active_era()
	if data.has("eras"):
		if cur_era not in data.eras:
			if data.get("dreadOnEra", "") == cur_era:
				game.dread_pulse(0.65, 1.35, 1.8, true)
				game.map.play_vfx("ring", Vector2(game.from), 1.45, Color(0.54, 0.88, 1.0, 0.88))
			var wrong_map: Dictionary = data.get("eraWrongText", {})
			if wrong_map.has(cur_era):
				game.note(str(wrong_map[cur_era]))
			elif cur_era == "present":
				game.note(data.get("presentText", "纸上的旧字已经褪去。用引灯照一照，也许能看见过去的笔迹。"))
			else:
				game.note(data.get("wrongEraText", data.get("presentText", "这一天的字迹与你想找的时刻不同，试试切换引灯的日期。")))
			return
	elif rules.state.phase != "echo" and not data.get("anyPhase", false) and id not in CLUE_ACTIONS.values():
		game.note(data.get("presentText", "纸上的旧字已经褪去。用引灯照一照，也许能看见过去的笔迹。"))
		return
	var lines: Array = [["", data.text]]
	var era_extra: Dictionary = data.get("eraBonus", {})
	if era_extra.has(cur_era):
		lines.append(["", str(era_extra[cur_era])])
	var unlocking_0715 := id == "eastHouseNote" and rules.flag("lantern") and "0715" not in rules.available_eras()
	if id == "dutyLog":
		lines.append(["", "末页另记着：「东侧保线小屋的旧木箱上，曾留着一包送往东南旧灯铺的防潮灯芯。如今早已空空如也，或许只有引灯还记得。」"])
	elif unlocking_0715:
		lines.append(["", "便笺夹层里压着半张撕得整齐的旧历页——「七月十五日 · 祭典前夜」。指尖触碰的瞬间，怀里的引灯轻轻一震，灯芯浮现出一道温润的金色新刻度。"])
		lines.append(["澪", "十五日……那晚姐姐收灯的时候，雨还没下。"])
	elif id == "chronology":
		game.dread_pulse(0.45, 1.0, 1.0, true)
	game.talk(lines, func():
		rules.add_unique(rules.state.clues, id)
		if unlocking_0715:
			rules.unlock_era("0715")
			game.score.play_sfx("era")
			game.changed("引灯铭刻新刻度 · 07·15 祭典前夜")
			game.map.play_vfx("ring", Vector2(game.from), 1.65, Color(1.0, 0.88, 0.48, 1.0))
			game.map.play_vfx("sparkle", Vector2(game.from), 1.3, Color(1.0, 0.94, 0.68, 1.0))
		else:
			game.changed("线索已记入手记 · " + data.title)
			game.map.play_vfx("sparkle", Vector2(game.from), 1.05))

func lighting_table() -> void:
	if rules.flag("lantern"):
		game.note("灯芯深处还留着一点暗红。屋外的风再大，这一点火也没有灭。")
	elif not rules.flag("lampFound"):
		game.note("台上放着油壶和备用灯芯，火柴槽里只有用过的旧杆。西侧矮柜似乎还收着一盏灯。")
	elif not rules.has("dryMatches"):
		game.note("灯芯是干的，仍然需要火种。值班簿提到站台东端保线小屋里的维修箱；莲保管着钥匙。")
	else:
		game.talk([["", "窗缝透不进风。你把引灯搁在台上，干燥的灯芯刚好露出一点。", [
			["打开背包", func(): game.show_bag()],
			["稍后再点", func(): pass]
		]]])

func bench() -> void:
	var cur_era := rules.active_era()
	if cur_era == "0716" and "photo" not in rules.state.memories:
		game.sit_at(Vector2(125.0, 286.0), 1.42, Vector2(145.0, 272.0))
		bench_echo_encounter(false)
		return
	game.in_cutscene = true
	game.sit_at(Vector2(125.0, 286.0), 1.32, Vector2(145.0, 272.0))
	game.wait_beat(0.42, func():
		game.in_cutscene = false
		if cur_era == "0712":
			game.note("七月十二日的夜风带着淡樱味，木椅被晒了一整天的晚阳，摸上去还留着微温。铁轨那边传来远远的晚班车鸣笛——那时，谁也不知道四天后这趟车会停在 23:59。")
		elif cur_era == "0715":
			game.note("七月十五日夜里的木椅干爽温暖，身旁空着。站房里透出柔和的灯火，姐姐此刻大概还在灯见街忙着替镇上人家补纸灯。")
		elif "photo" in rules.state.memories:
			game.note("暖黄灯影里的木椅已经空了。身旁那道微凉的巫女残影不再出现，合照与姐姐的约定都好好收在手记里。")
		else:
			game.note("木椅被雨浸得微凉，右半边木板上却有一块极浅的干印，像是方才才有人在这里坐过。姐姐曾说过，若在雾里散了，就在这条长椅上等。"))

func bench_echo_encounter(already_seated := false) -> void:
	game.in_cutscene = true
	if already_seated:
		game.map.set_cinematic_focus(true, Vector2(145.0, 272.0), 1.42, game.instant_cinematics())
	var settle_delay := 0.55 if already_seated else 0.42
	game.wait_beat(settle_delay, func():
		game.map.set_dread(0.72, game.instant_cinematics())
		game.score.set_duck(0.85)
		game.score.play_sfx("whisper")
		game.map.agitate_ghosts(0.72)
		game.map.play_vfx("ring", Vector2(4.75, 8.0), 1.28, Color(0.70, 0.88, 1.0, 0.82))
		game.wait_beat(0.78, func():
			game.in_cutscene = false
			var data: Dictionary = game.story.memories["photo"]
			var lines := [
				["", "你在湿冷的长椅左侧缓缓坐下。肩头几乎要触到身旁那道红白衣袖——可落下的雨点径直穿过她的肩背，敲在木板上，没有发出半点衣料浸湿的声响。"],
				["", "她始终垂着头。乌黑的长发遮住整张脸，嘴唇一动未动，耳畔却忽地贴近一声冷得像隔着七年雾水的低语：\n「……还记得回来的路吗？如果迷了路，就在原地等我。姐姐永远会回来接你。」"],
				["澪", "……姐姐？\n你屏住呼吸转过头。那道看不清面容的影子在引灯微光里微微一顿，像一张慢慢显影的旧相纸，朝你轻轻弯起了眼角。"],
				["", data.text + "\n话音落进雨幕的瞬间，寒意倏地散开。身旁的红白残影化作一缕暖金微光向上浮散，右座空出的木板上，静静留着一张还带着微温的旧合照。"]
			]
			var on_line := func(idx: int) -> void:
				match idx:
					1:
						game.score.play_sfx("whisper")
						game.map.agitate_ghosts(1.0)
						game.map.set_dread(0.92, game.instant_cinematics())
						game.map.pulse_shake(1.6)
						game.map.play_vfx("ring", Vector2(4.75, 8.0), 1.45, Color(0.64, 0.86, 1.0, 0.90))
					2:
						game.map.agitate_ghosts(0.25)
						game.map.set_dread(0.32, game.instant_cinematics())
						game.score.set_duck(0.35)
					3:
						game.map.dissolve_ghosts()
						game.map.set_dread(0.0, game.instant_cinematics())
						game.score.cue(false)
						game.map.play_vfx("ring", Vector2(4.75, 8.0), 1.45, Color(1.0, 0.88, 0.56, 1.0))
						game.map.play_vfx("sparkle", Vector2(4.75, 8.0), 1.25, Color(1.0, 0.94, 0.68, 1.0))
			game.talk(lines, func():
				game.in_cutscene = true
				rules.add_unique(rules.state.memories, "photo")
				game.wait_beat(0.45, func():
					game.in_cutscene = false
					game.show_cg("photo", func():
						game.hud.close()
						game.changed("找回回忆 · " + data.title)
						game.score.set_duck(0.0)
						game.map.set_dread(0.0, game.instant_cinematics())
						game.map.set_cinematic_focus(true, Vector2(145.0, 272.0), 1.28, game.instant_cinematics())
						game.in_cutscene = true
						game.wait_beat(0.55, func():
							game.in_cutscene = false
							game.stand_up()))), on_line, true)))

func memory(id: String) -> void:
	if id == "tape" and "archive" not in rules.state.solved:
		game.note("磁带只传出模糊的雨声。先把散落的记录排回原位，弄清姐姐那一夜去了哪里。")
		return
	var data: Dictionary = game.story.memories[id]
	var fresh: bool = id not in rules.state.memories
	game.talk([["栞" if id == "tape" else "", data.text]], func():
		rules.add_unique(rules.state.memories, id)
		game.changed("找回回忆 · " + data.title if fresh else "")
		if fresh:
			game.map.play_vfx("ring", Vector2(game.from), 1.4, Color(1.0, 0.88, 0.56, 1.0))
			game.map.play_vfx("sparkle", Vector2(game.from), 1.2)
		if fresh and id != "names":
			game.show_cg(id))

func find_lamp() -> void:
	if rules.flag("lampFound"):
		game.note("矮柜上留着一个浅浅的圆印。引灯已经收在背包里。")
		return
	game.talk([
		["", "矮柜上放着一盏木框旧灯。灯纸没有破，里面却没有一点火光。提柄上系着姐姐用过的红结。"],
		["澪", "是姐姐的灯……先带上吧。灯芯是干的，只要找到火种，应该还能点亮。"]
	], func(): obtain("lampFound"))

func obtain(key: String) -> void:
	rules.pickup(key)
	game.changed("背包获得 · " + StoryRules.ITEMS[StoryRules.PICKUPS[key]])
	game.map.play_vfx("sparkle", Vector2(game.from), 1.15)

func toolbox() -> void:
	if rules.flag("matchesFound"):
		game.note("维修箱里只剩修轨工具，防潮火柴已经取走。")
	elif not rules.has("lockerKey"):
		game.note("黄铜锁扣把维修箱扣得很紧。箱盖内侧夹着防潮油纸，站务员莲应该知道钥匙在哪里。")
	else:
		game.talk([
			["", "黄铜钥匙正好转动锁芯。你在维修箱的干燥夹层里找到一包用油纸仔细包好的火柴。"],
			["澪", "连油纸里面都是干的。莲把它们收得很仔细。"]
		], func(): obtain("matchesFound"))

func ignite() -> void:
	var result := rules.ignite()
	game.changed()
	if result.is_empty():
		game.map.play_vfx("flame", Vector2(game.from), 1.25)
		game.map.play_vfx("ring", Vector2(game.from), 1.35, Color(1.0, 0.82, 0.42, 1.0))
		game.show_cg("ignition")
	else:
		game.note(result)

func parcel() -> void:
	if rules.flag("parcelTaken"):
		game.note("旧木箱顶上已经空了，只剩浅浅的绳印。")
	elif rules.active_era() != "0715":
		game.note("木箱顶上积了灰，正中留着一块方方的浅印。")
	else:
		game.talk([
			["", "七月十五日夜里的暖光中，木箱顶上浮现出一只红麻绳扎紧的牛皮纸包裹。标签写着「灯见街东南旧灯铺 · 阿澄收」，寄件栏是姐姐的笔迹。"],
			["澪", "姐姐把收件人的名字描了两遍，好像怕谁在雨里认不出来。"]
		], func(): obtain("parcelTaken"))

func ticket_0716() -> void:
	if rules.flag("ticketFound"):
		game.note("售票台上只留着一台冰凉的旧打孔机，那张印着 0716 的硬纸车票已经收好了。")
	else:
		game.talk([
			["", "售票台玻璃隔板下压着一张泛黄的硬纸车票，票角还没有剪过，清晰印着「0716 · 雾灯祭典专列」。"],
			["澪", "七月十六日……这张票还没人用过。"]
		], func(): obtain("ticketFound"))

func station_gate() -> void:
	if "station" in rules.state.solved:
		if rules.active_era() == "present" and "tower" not in rules.state.solved:
			game.note("铁链又绕回闸门上。那声清脆的剪票声，在这边一点也听不见。")
		else:
			game.note("旧检票闸门已经推开，沿南侧石阶往下就是灯见街。")
	elif not rules.flag("lantern"):
		game.note("生锈的检票闸门紧闭着，门栏挂着「山体塌方 · 封站禁行」的铁牌。")
	elif rules.active_era() != "0716":
		game.note("闸门被铁链扣住。褪色的封站告示下，还压着一角灯见祭的红纸。")
	elif rules.has("ticket0716"):
		punch_ticket()
	else:
		game.note("闸门旁换上了祭典的红纸告示：「专列乘客请凭票出站。」站房售票台的灯还亮着。")

func ren_present_block() -> void:
	if "station" in rules.state.solved:
		game.talk([
			["莲", "听我的，澪，现世的检票闸门我绝不会替你打开。"],
			["莲", "灯见街早就荒废七年了，山路塌方严重，雾里还总传来停不下来的钟响。趁铁轨还没被雾彻底吞没，回站台等车离开吧。"]
		])
	elif rules.has("ticket0716"):
		game.talk([
			["莲", "……你手里拿着的，是七年前七月十六日灯见祭的旧车票吗？"],
			["莲", "听我的，澪，别再往村子里走了。七年前那场暴雨冲塌了整片山坡，灯见街早就空无一人——可每逢起雾的夜里，街上还是会莫名其妙亮起灯。"],
			["莲", "镇上老人说过，活人走错进了雾里的街，会被留在 23:59。我不能替你开闸，坐下班车回去吧。"]
		])
	else:
		game.talk([
			["莲", "引灯虽然亮了，可我不能放你去灯见街。那边的村庄早就在七年前的大雨里荒废了，山石塌方严重，雾里也不是活人该待的地方。"],
			["莲", "检票闸门我不会开的。别往村子里走了，早点回去吧。"]
		])

func punch_ticket() -> void:
	if "station" in rules.state.solved:
		game.note("车票已经验过，南侧检票闸门敞开着。")
		return
	game.talk([
		["莲", "七月十六日、雾灯祭典专列——把车票递给我吧。"],
		["", "七月十六日的莲接过印着「0716」的硬纸车票，举起旧式铁检票钳，「咔嗒」一声在票角剪出清脆的缺口。"],
		["莲", "验票无误，南侧检票闸门为你推开了。外面暴雨倾盆，拿稳引灯，沿石阶往下走时一定要当心脚下。"]
	], func():
		rules.state.items.erase("ticket0716")
		rules.solve("station", StoryRules.ANSWERS.station)
		game.score.cue()
		game.changed("检票通过 · 南侧检票闸门已开启")
		game.map.play_vfx("ring", Vector2(23, 13), 1.6, Color(1.0, 0.86, 0.48, 1.0))
		game.map.play_vfx("sparkle", Vector2(game.from), 1.25))

func ren() -> void:
	if not rules.flag("lampFound"):
		if not rules.flag("renMet"):
			game.talk([
				["莲", "你是澪吧。我是当班的莲。栞给你留了盏灯，说等你回来，要让你亲手找到。"],
				["莲", "西边站房的门没锁。她临走时，还特意擦了擦里面那只矮柜。"]
			], func():
				rules.state.flags.renMet = true
				game.changed())
		else:
			game.talk([["莲", "西边站房还亮着灯。我替你留着门。"]])
	elif not rules.has("lockerKey") and not rules.flag("lantern"):
		game.talk([
			["莲", "灯芯还是干的，栞护得很好。给你，东边保线小屋那只维修箱的钥匙。"],
			["莲", "每逢下雨，我就在箱底垫一层油纸。备用火柴总得有个干燥的地方放。"]
		], func():
			rules.state.flags.renMet = true
			rules.add_item("lockerKey")
			game.changed("莲借出了维修箱钥匙。"))
	elif not rules.flag("lantern"):
		if rules.has("dryMatches"):
			if rules.flag("windTried"):
				game.talk([["莲", "风是顺着铁道灌过来的。栞从前总等进了屋，才肯划火柴。"]])
			else:
				game.talk([["莲", "栞头一次点它时，握火柴的手也抖。后来她就习惯用另一只手护火了。"]])
		else:
			game.talk([["莲", "东边保线小屋的屋顶去年才补过。箱底那包火柴应该还干着。"]])
	elif rules.active_era() == "present" and "tower" not in rules.state.solved:
		ren_present_block()
	elif "station" not in rules.state.solved and rules.active_era() != "0716":
		ren_present_block()
	elif "station" not in rules.state.solved and rules.has("ticket0716"):
		punch_ticket()
	elif not rules.flag("promisedRen"):
		var after_note := "谢谢。站房应该还剩一张专列的票，我还没收起检票钳。" if "station" not in rules.state.solved else "谢谢。我在站台等你们。"
		var later_note := "好，约定可以等。站房的售票灯也还亮着。" if "station" not in rules.state.solved else "好，约定可以等。路上慢一点。"
		game.talk([["莲", "引灯能照见旧事，却不能替你定下该记住谁。如果见到栞，请替我带句话：我们已经不害怕天亮了。", [
			["我答应你。天亮后，我们一起回去。", func():
				rules.state.flags.promisedRen = true
				game.talk([["莲", after_note]],
					func(): game.changed("记下了和莲的约定。"))],
			["我想先找到姐姐，再作答。", func(): game.talk([["莲", later_note]])]
		]]])
	elif "tower" in rules.state.solved:
		game.talk([["莲", "钟又开始走了。我会和婆婆替你们照亮归路，你去渡灯桥见她。"]])
	elif "station" not in rules.state.solved:
		game.talk([["莲", "祭典的票还没卖完。站房那盏售票灯，我特意没关。"]])
	elif not rules.flag("parcelTaken"):
		game.talk([["莲", "祭典前一晚，栞在保线小屋放下一个纸包。我记得上面打着红结，她说旧灯铺有人在等。"]])
	else:
		game.talk([["莲", "出站后沿主街走，凪婆婆就在西侧灯铺附近。北边是神社，东边是书库；被雾遮住路时，先看看手记。"]])

func nagi() -> void:
	if not rules.flag("nagiMet"):
		game.talk([
			["凪婆婆", "澪？引灯又亮了……栞小时候也提着它跑过这条街。你肯先帮我看看这盏破灯吗？"],
			["凪婆婆", "灯骨松了，得用红线收一收。铺里的米糊也干透了。从前，我都是舀街南石井的水来调。"],
			["凪婆婆", "栞在东檐那户人家借过线。那家人爱在旧历上记事，连哪天开井、哪天收灯都记得。"]
		], func():
			rules.state.flags.nagiMet = true
			rules.state.flags.repairRequested = true
			game.changed("记下了修纸灯所需的材料。"))
	elif (rules.flag("helpedNagi") and "eastHouseNote" in rules.state.clues
		and "townRoster" in rules.state.clues and "shopMemo" in rules.state.clues
		and "town-all-houses-told" not in rules.state.seen):
		game.talk([
			["凪婆婆", "你把整条街四间屋子里留下的话都看过了吗？……原来灯见街的大家，一直都替我们记着栞的名字。"],
			["凪婆婆", "纸灯已经亮起来了。拿着这盏光，继续往北去月见神社，再往东去旧校书库吧。"]
		], func():
			rules.add_unique(rules.state.seen, "town-all-houses-told")
			game.changed("整条灯见街的心意都记在心上了。")
			game.map.play_vfx("sparkle", Vector2(game.from), 1.3))
	else:
		repair()

func asumi() -> void:
	if rules.flag("parcelDelivered"):
		game.talk([
			["阿澄", "灯芯已经收好了，防潮和纸我也替婆婆留着。等十三声钟响完，这条街上的每一盏灯都会重新亮起来。"],
			["阿澄", "若在前面遇见栞，替我告诉她——那盏没写名字的白灯，已经把妹妹平安领回来了。"]
		])
	elif rules.has("oldParcel"):
		deliver_asumi()
	else:
		game.talk([
			["阿澄", "……咦？提着引灯进来的，是栞的妹妹吗？我是旧灯铺的裱纸匠阿澄，替凪婆婆裁了一辈子和纸。"],
			["阿澄", "祭典前夜，栞说有包防潮灯芯，暂搁在车站东边保线小屋的木箱上。她说晚些就送来，我便一直留着铺灯。"]
		], func():
			rules.state.flags.asumiMet = true
			game.changed("记下了阿澄等着的包裹。"))

func deliver_asumi() -> void:
	game.talk([
		["阿澄", "……真是栞寄来的防潮灯芯。连麻绳打结的手法都和她一模一样。那天谁都顾着送人上车，竟没能把它送到。"],
		["阿澄", "说起来，祭典前夜她来取防潮和纸时，还悄悄多向我要走了一盏没写名字的素白纸灯。"],
		["阿澄", "雾灯町的老规矩说，活人夜里忌提无名白灯，提了容易被雾认成迷路的魂……我劝她写上名字，她却只是笑。"],
		["阿澄", "她说——「要是七年后有人在雾里找不到路，就靠这盏白灯认出渡灯桥。」"],
		["", "阿澄轻轻抚平包裹的纸角，从柜台下取出一张标过灯位的旧镇送灯路线图交给你。图背画着全镇人家，唯独钟楼那处被朱笔涂成了一团暗红。"]
	], func():
		rules.state.flags.asumiMet = true
		rules.state.items.erase("oldParcel")
		rules.state.flags.parcelDelivered = true
		rules.add_item("routeCard")
		rules.add_unique(rules.state.clues, "rescueRoute")
		game.changed("包裹已交给阿澄，获得旧镇送灯路线图。")
		game.map.play_vfx("sparkle", Vector2(game.from), 1.25))

func basket() -> void:
	if rules.flag("threadTaken"):
		game.note("针线篮里只剩几根断线。")
	elif rules.active_era() == "present":
		game.note("篮底留着线轴压过的圆印。翻开篮布，只有一小截褪色的红线。")
	elif rules.active_era() != "0715":
		game.note("针线篮空了，旁边压着湿了一角的字条：「今早栞来取走了余下的红线。」")
	else:
		game.note("七月十五日祭典前夜的红线还完好缠在木轴上。一段线尾从篮沿垂下，像在等人拾起。",
			func(): obtain("threadTaken"))

func well() -> void:
	var cur_era := rules.active_era()
	var is_dry := cur_era == "0715"
	if rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi") or rules.flag("waterDrawn"):
		game.note("干井底只剩一圈木桶压过的印子。" if is_dry else "旧木桶搁在湿润的井沿上，桶底还在滴水。")
		return
	if is_dry:
		if rules.flag("bucketFound"):
			game.note("井底的泥裂成一小块一小块。弯下腰，只听得见自己的回声。")
		else:
			game.talk([
				["", "井底的泥已经干裂。麻绳从井沿一直垂到底下，末端系着一只斜倒的木桶。"],
				["", "你把绳子一点点收上来。木桶碰到井沿，响了空空的一声。"]
			], func(): obtain("bucketFound"))
	elif rules.has("wellBucket"):
		game.talk([
			["", "木桶落下去，这次传来一声水响。你把提上来的水倒进小罐，再把木桶搁回井沿。"]
		], func():
			rules.state.items.erase("wellBucket")
			rules.state.flags.waterDrawn = true
			rules.add_item("waterJar")
			game.changed("背包获得 · 一罐清水")
			game.map.play_vfx("sparkle", Vector2(game.from), 1.15))
	elif cur_era == "0712":
		game.note("七月十二日的石井还留着浅浅的清泉，水面倒映出一弯冷月。木桶安静扣在井沿旁，四天后那场大雨尚未落下一滴。")
	elif cur_era == "0716":
		game.note("暴雨把石井灌满了。井沿空着，只搭着半截麻绳，断口还很新。水面离手还有好一段。")
	else:
		game.note("井里映着阴沉的天，水面仿佛闪过一只提灯的手影，眨眼又散作涟漪。井沿有一圈木桶磨出的旧印，搭在石上的半截绳子已经发黑。")

func paste() -> void:
	if rules.has("ricePaste") or rules.flag("helpedNagi"):
		game.note("调好的糨糊薄薄一层就能补住旧纸。")
	elif not rules.has("waterJar"):
		game.note("碗里的米糊干得裂开了。碗边搁着一把小木勺，勺底一点水也没有。")
	else:
		game.note("你沿着碗边一点点加水，用刷柄把干结的米糊调开。", func():
			rules.state.items.erase("waterJar")
			rules.add_item("ricePaste")
			game.changed("调好了米糊。"))

func repair() -> void:
	if rules.flag("helpedNagi"):
		game.note("修好的纸灯静静亮着。婆婆哼出的半阙旧歌已写进你的手记。")
	elif not rules.flag("nagiMet"):
		game.note("破纸灯底下压着字条：「婆婆还在主街等我。等她回来，再一起补这盏灯。」")
	elif not rules.has("redThread") or not rules.has("ricePaste"):
		var loose_frame := "灯骨上松开的结，还等着一截红线。" if not rules.has("redThread") else "灯骨旁已经备下了红线。"
		var torn_paper := "糊碗里只有干硬的米糊，裂开的纸边粘不牢。" if not rules.has("ricePaste") else "米糊已经调开，刷子就搭在碗沿。"
		game.note(loose_frame + torn_paper)
	else:
		game.talk([["凪婆婆", "材料都齐了。先绑灯骨，再补破纸，别把那一点光遮住。", [
			["穿红线、补灯纸", func(): game.talk([
				["", "你一点点收紧红线，抚平粘好的纸边。暖光终于不再从裂口漏出去，把铺子里的湿冷驱散了几分。"],
				["凪婆婆", "谢谢你肯在这里多停一会儿。从前栞最爱哼月见神社的归舟歌，可惜老太婆记性差，只记得后半阙是「山后听暗流，一叶渡雾归」。"],
				["凪婆婆", "暴雨夜里的绘马架邪性得很，千万别信雨里改过的词。七月十二日夜里，栞亲手擦过神社的旧绘马——去林边小祠找找那晚留下的东西吧。"],
				["凪婆婆", "找到她时，也替婆婆问问……她自己，究竟想去哪里。"]
			], func():
				rules.state.items.erase("redThread")
				rules.state.items.erase("ricePaste")
				rules.state.flags.helpedNagi = true
				rules.add_unique(rules.state.clues, "nagiSong")
				game.changed("修好了纸灯，记下了归舟残歌。")
				game.map.play_vfx("flame", Vector2(game.from), 1.15)
				game.map.play_vfx("sparkle", Vector2(game.from), 1.25))],
			["稍后再修", func(): game.hud.show_notice("材料会留在背包里。")]
		]]])

func shrine_echo() -> void:
	if "shrine" in rules.state.solved:
		game.talk([
			["栞", "我在旧校书库留过几页记录，还有一句一直没能亲口告诉你的话。"],
			["栞", "别只记得别人说我勇敢的样子……也去看看七月十二日那张被藏起来的借阅卡吧。"]
		])
	elif rules.active_era() == "0712":
		game.talk([
			["栞", "十二日夜里，风里还有晚樱的味道。我们曾对着手水舍数过倒影——先仰首看天上最亮的那一轮，再望远山，再听石阶下的暗流。"],
			["澪", "……姐姐。四天前你就已经知道暴雨会来了，对不对？"]
		])
	else:
		game.dread_pulse(0.45, 1.0, 0.9, true)
		game.talk([
			["栞", "别照暴雨夜里被划乱的绘马点灯……雨太急了，把不愿离开的人的执念也冲进了木头里。"],
			["栞", "去东侧的林边小祠看看吧。风还没起的那一晚，我把没被改写过的旧字压在樱花下面了。"],
			["澪", "姐姐？等一下——为什么灯火照着你，石板上却没有你的影子？"]
		])

func tower_echo() -> void:
	var lines := [
		["栞", "澪。你真的长大了。这里不是一个需要你代替我守住的地方。它只是……我还没说完的一句话。"],
		["澪", "那天你打开了旧闸，是为了让撤离列车通过。可洪水来的时候，你没有来得及离开。"]
	]
	if "archiveTaboo" in rules.state.clues or "shrineTaboo" in rules.state.clues:
		lines.append(["澪", "我在书库和小祠里看见了七月十二日的记录……你不是临时被困在暴雨里的。四天前你就查过《十三刻忌》，早就决定自己留在 23:59 了，对不对？"])
		lines.append(["栞", "……被你发现了啊。那天听见山谷里传出沉闷的异响，我就知道旧闸和钟楼只能保住一边。我太怕你被留在黑暗里，才瞒着所有人把名字从名单上划掉。"])
	else:
		lines.append(["栞", "我用灯见祭的钟，把大家最后的记忆留在了这里。可我太想再见你一次，把这一晚留得太久了。"])
	if "tape" in rules.state.memories:
		lines.append(["澪", "我听见你在书库留下的磁带了。你那时想去哪里？"])
		lines.append(["栞", "等开了春，我们再去坐一次慢车。到哪一站都好，只要那天谁也不用赶回家，也不用再数钟声。"])
	else:
		lines.append(["澪", "那天一个人守在钟楼里，听着十三声钟响，你也会害怕吗？"])
	lines.append(["栞", "因为我总觉得，姐姐应该什么都不怕。可我从来没想让你替我守一辈子灯。我也曾经很想活下去。"])
	lines.append(["栞", "等钟摆重新跨过那一刻，我会在渡灯桥等你。"])
	game.talk(lines, func():
		rules.state.flags.heardShiori = true
		game.changed("听完了栞的心愿。"))

func office_window() -> void:
	var cur_era := rules.active_era()
	if cur_era == "present":
		game.dread_pulse(0.32, 0.75, 0.6, true)
		game.note("雾气在旧玻璃窗上凝出一层冷霜。窗外最东端立着低矮的保线小屋，莲站在站台中央——可玻璃反光里，你身后似乎还多出一只提着素白纸灯的手，回头看时却空无一物。")
	elif cur_era == "0716":
		game.note("暴雨噼啪打在旧窗上。站台东端的保线小屋亮着微弱的灯，莲在雨幕里紧攥着检票钳，一遍遍望向迟迟未发的铁轨。")
	elif cur_era == "0712":
		game.note("七月十二日的夜色清透如洗。窗外没有雨，站台铁灯下飘过几片早落的晚樱花瓣，远山轮廓安静得像一幅旧画。")
	else:
		game.note("从旧窗望出去，站台最东端立着保线小屋。莲正在暖灯下清点祭典专列的备用信号灯。")

func shrine_hokora() -> void:
	var cur_era := rules.active_era()
	var unlocking_0712 := rules.flag("lantern") and "0712" not in rules.available_eras()
	if unlocking_0712:
		game.talk([
			["", "小祠的注连绳换过许多次，木门上的雨痕一年比一年深。供台上摆着一只像刚被谁放下的空碟，碟底却压着一角发脆的旧纸。"],
			["", "你轻轻抽出来——那是夹着一枚干樱花瓣的旧历残页：「七月十二日 · 初夏月夜」。背面用细小的红字写着：\n「若暴雨夜的木牌被怨气改写，便把引灯拨回风还没起的那晚。」"],
			["", "指尖触到干枯樱瓣的瞬间，怀里的引灯发出清脆的玻璃泛音，灯芯浮现出一道清冷如月光的第四道刻度。"],
			["澪", "七月十二日……暴雨前第四天。姐姐从那天起，就已经在做准备了吗？"]
		], func():
			rules.unlock_era("0712")
			rules.add_unique(rules.state.seen, "shrine-hokora")
			rules.add_unique(rules.state.seen, "shrine-hokora-0712")
			game.score.play_sfx("era")
			game.changed("引灯铭刻新刻度 · 07·12 初夏月夜")
			game.map.play_vfx("ring", Vector2(game.from), 1.65, Color(0.88, 0.86, 1.0, 1.0))
			game.map.play_vfx("sparkle", Vector2(game.from), 1.35, Color(0.98, 0.84, 0.94, 1.0)))
		return
	if cur_era == "0712":
		var data: Dictionary = game.story.clues["shrineTaboo"]
		var fresh: bool = "shrineTaboo" not in rules.state.clues
		if fresh:
			game.dread_pulse(0.45, 1.0, 0.9, true)
		game.talk([
			["", "月白夜樱下，小祠供台的空碟里多出一块掰成两半的米饼——较大的那半朝外放着，像是姐姐留给你的老习惯。"],
			["", data.text]
		], func():
			rules.add_unique(rules.state.clues, "shrineTaboo")
			rules.add_unique(rules.state.seen, "shrine-hokora")
			game.changed("线索已记入手记 · " + data.title if fresh else "")
			game.map.play_vfx("sparkle", Vector2(game.from), 1.15, Color(0.96, 0.86, 0.94, 1.0)))
	elif cur_era == "0716":
		game.note("暴雨冲倒了供台上的空碟，注连绳湿沉沉地垂着。木缝里那张七月十二日的旧历页已被你收好，雨声里隐约混着极轻的摇铃声。")
	elif cur_era == "0715":
		game.note("祭典前夜的供台擦得一尘不染。碟沿放着一枚刚落下的淡樱花瓣，似乎有人每隔几晚就会来这里替小祠点灯。")
	else:
		game.note("小祠的注连绳换过许多次，木门上的雨痕一年比一年深。空碟里积着一层冷雨水，映着头顶黑压压的杉木枝影。")

func archive_board() -> void:
	var cur_era := rules.active_era()
	if cur_era == "0712":
		var data: Dictionary = game.story.clues["archiveTaboo"]
		var fresh: bool = "archiveTaboo" not in rules.state.clues
		if fresh:
			game.score.play_sfx("tick")
			game.dread_pulse(0.42, 0.95, 0.8, false)
		game.talk([
			["", "七月十二日的月光斜照在书库北墙的索引柜上。原本空着的一格插袋里，静静竖着一张油墨未干的暗红借阅卡。"],
			["", data.text],
			["澪", "七月十二日……原来早在暴雨落下的四天前，姐姐就已经翻过这本书了。"]
		], func():
			rules.add_unique(rules.state.clues, "archiveTaboo")
			rules.add_unique(rules.state.seen, "archive-index")
			game.changed("线索已记入手记 · " + data.title if fresh else "")
			game.map.play_vfx("sparkle", Vector2(game.from), 1.2, Color(0.96, 0.86, 0.94, 1.0)))
		return
	var text := "记录柜的标签依次写着四件事：寄信、借灯、开闸、敲钟。\n入口左手边的长柜台，左端保存邮局转交簿，右端是借灯簿，柜台后方的抽屉收着旧闸报告。东侧第一排阅览桌放着值日手记，最后一排留着旧录音机。"
	if cur_era == "present":
		text += "\n最上排的借阅插袋空了一格，木槽边缘卡着半片早已干枯的樱花瓣。"
	elif cur_era == "0716":
		text += "\n暴雨拍打着高窗，索引牌上的「十三刻忌」一栏被人用铅笔重重划去，像是刻意不想让后来人查到。"
	game.note(text, func():
		rules.add_unique(rules.state.seen, "archive-index")
		game.changed())

func recorder_present() -> void:
	game.dread_pulse(0.48, 1.1, 1.2, true)
	game.talk([
		["", "你按下旧录音机的播放键。磁带空转两圈，扬声器里爆出一阵刺耳的雨夜底噪——其间竟夹杂着三声极近的敲玻璃声，仿佛有人正贴在书库窗外往里看。"],
		["", "底噪最深处漏出半句失真发颤的低语：「……别按倒带……天亮前别听……」随即咔嗒一声弹起按键，屋里重归死寂。"],
		["", "磁带壳上贴着姐姐的名字，机缝里夹着一角记录柜的封条。先理清那一夜的时间线，再借引灯听听她真正留下的声音吧。"]
	], func():
		rules.add_unique(rules.state.seen, "recorder-check")
		game.changed())

func trail_footprints() -> void:
	var cur_era := rules.active_era()
	if cur_era == "0716":
		game.dread_pulse(0.44, 1.0, 0.9, true)
		game.note("铁灯柱投下一圈发青的湿光。石阶上印着一串赤脚踩出的深泥脚印，从校舍后门一路朝钟楼大门延伸——你顺着光往下看，整条小径上只有上楼的印子，没有半个回头的脚印。", func():
			rules.add_unique(rules.state.seen, "trail-footprints")
			game.changed())
	elif cur_era == "0712":
		game.note("月白樱瓣铺满青苔石阶。七月十二日晚，一大一小两串木屐印曾并肩走到灯柱下，又在林风吹过时笑着折回了书库方向。", func():
			rules.add_unique(rules.state.seen, "trail-footprints")
			game.changed())
	elif cur_era == "0715":
		game.note("铁灯柱下干爽静谧。林间飘来远处灯见街准备祭典的笛声，石阶缝里缠着一根刚掉下的红丝带头。", func():
			rules.add_unique(rules.state.seen, "trail-footprints")
			game.changed())
	else:
		game.note("铁灯柱脚下积着发黑的腐叶，底座缠着一小缕被七年风雨泡白的旧红布。抬头望去，西式钟楼的指针在雾里死死卡在 23:59。", func():
			rules.add_unique(rules.state.seen, "trail-footprints")
			game.changed())

func trail_carving() -> void:
	var cur_era := rules.active_era()
	if cur_era == "0716":
		game.dread_pulse(0.48, 1.05, 1.1, true)
		game.note("湿滑的苔藓倒木侧面，两道幼年身高刻痕下方被人用钥匙狠狠划出一行深痕，木屑还挂着雨水：\n「不要上楼。别替我守钟。」", func():
			rules.add_unique(rules.state.seen, "trail-carving")
			game.changed())
	elif cur_era == "0712":
		game.note("倒木向阳的一侧还很干燥，树皮上用小石子歪歪扭扭刻着两道身高线——高一些的写着「栞」，矮一些的写着「澪」，旁边还画着一盏小灯。", func():
			rules.add_unique(rules.state.seen, "trail-carving")
			game.changed())
	else:
		game.note("厚厚的青苔几乎盖住了倒木上的旧刻痕，拨开苔衣，指尖只摸到几道像是仓促间用力划下的深口子。", func():
			rules.add_unique(rules.state.seen, "trail-carving")
			game.changed())

func river_mio_lantern() -> void:
	if "names" in rules.state.memories:
		game.note("那盏写着「澪」字的纸灯依旧静静漂在石堤边，烛芯稳稳地没有晃动。你终于明白，它从不是催人留下的招魂灯——那是姐姐借全镇灯火，把你一路护送出七年前那场暴雨的归舟。", func():
			rules.add_unique(rules.state.seen, "river-mio-lantern")
			game.changed())
	else:
		game.dread_pulse(0.45, 1.0, 0.9, true)
		game.talk([
			["", "你俯身望向黑沉沉的河面。最靠近石堤的一盏纸流灯在暗流里缓缓打着转，烛光透出朱砂写就的一个字——「澪」。"],
			["澪", "……为什么送魂的河里，会漂着写着我名字的灯？难道七年前没有上车的人，其实是我……？"],
			["", "雾气从北岸石碑的方向缓缓散开。去看看桥北那座刻满字迹的石碑吧。"]
		], func():
			rules.add_unique(rules.state.seen, "river-mio-lantern")
			game.changed())

func pro_saya() -> void:
	game.talk([
		["纱夜", "澪，放学铃都响了好久啦，你又对着窗外的山发呆。"],
		["澪", "嗯……不知道为什么，刚才听葵说起「雾灯町」，胸口突然闷了一下，好像很久以前听过这个名字。"],
		["纱夜", "七年前大病那场之后，你小时候的记忆本来就断断续续的嘛。葵和陆他们正围着后墙那张旧地图起哄呢——你要是不想去，我替你推掉就好；要是你想去看看，我也一定陪着你。"]
	], func():
		rules.state.flags.proTalkedSaya = true
		rules.add_unique(rules.state.seen, "pro-saya")
		game.changed())

func pro_aoi() -> void:
	game.talk([
		["葵", "哇，澪！你终于走过来啦！快看我翻到的冷门怪谈帖——《雾灯町：时之茧》！"],
		["葵", "听说离咱们县两小时车程的山里，有座七年前一夜封村的废村。传言只要搭上 23:40 的末班电车穿进浓雾，手表就会永远卡在 23:59，整座村子像被一只看不见的『时之茧』封住一样！"],
		["澪", "「时之茧」……里面真的有人见过红白衣服的巫女吗？"],
		["葵", "有照片为证哦！我把资料和手绘旧地图都钉在后边布告栏上了，待会儿咱们五个凑一块儿看！"]
	], func():
		rules.state.flags.proTalkedAoi = true
		rules.add_unique(rules.state.seen, "pro-aoi")
		game.changed())

func pro_riku() -> void:
	game.talk([
		["陆", "嘿嘿，我连老式 DV 机都充满电挂脖子上了！这趟夜探要是拍到点灵异画面，明天在社团绝对封神。"],
		["陆", "对了澪，你刚才在桌边发呆时，是不是下意识用左手在转笔？我记得你平时写字都是用右手的啊——哈哈，难道是听说要探灵太紧张了？"],
		["澪", "……咦？我刚才用的是左手吗？我自己都没注意到。"]
	], func():
		rules.state.flags.proTalkedRiku = true
		rules.add_unique(rules.state.seen, "pro-riku")
		game.changed())

func pro_soma() -> void:
	game.talk([
		["苍真", "别听葵渲染得那么吓人。我在县立图书馆查过雾灯町的地方志——七年前七月十六日夜里，那里确实发生过罕见的山洪和祭典中断事故。"],
		["苍真", "不过民俗志里倒真有一段怪记载：雾灯神社的守灯巫女据说能与时空共鸣，用一盏『引灯』照开不同日期的旧日切片。去拍拍废村夜景无妨，只是进山后千万别单独乱跑。"],
		["澪", "（……能与时空共鸣的引灯。为什么听到这两个字，脑海里会突然浮出一盏温热发亮的纸灯？）"]
	], func():
		rules.state.flags.proTalkedSoma = true
		rules.add_unique(rules.state.seen, "pro-soma")
		game.changed())

func pro_board() -> void:
	if rules.flag("proAgreed"):
		game.note("布告栏上贴着雾灯町的旧手绘地图与末班车时刻表。大家都已经在收拾书包了，从右下方的教室门出发吧。")
		return
	game.talk([
		["", "后墙布告栏上钉着几张发黄的废村风景照，还有一张被折痕磨毛的雾灯町手绘旧地图——朱红鸟居、灯见街、旧校舍与山顶高塔的位置，竟与你莫名熟悉的梦境分毫不差。"],
		["葵", "怎么样澪，心动了吧！陆带 DV，苍真当向导，纱夜陪着你，今晚咱们五个人一起搭末班车去雾灯町探险，天亮前搭始发车回来！"],
		["纱夜", "只要大家都紧跟着不走散，就当是暑假前最后一次试胆大会吧。澪，你愿意一起去吗？"],
		["澪", "……嗯。总觉得如果不亲自去一趟雾灯町，我心里那块空掉的拼图就永远补不上了。我跟你们一起去！"]
	], func():
		rules.state.flags.proAgreed = true
		rules.add_unique(rules.state.seen, "pro-board")
		game.changed()
		game.show_cg("prologueClassroom", func():
			game.note("五个人在橘红色的夕阳下击掌约好：今晚十一点半在山线站台集合，搭末班电车前往雾灯町。\n从右下方的教室门离开，前往车站吧。")))

func go_prologue_train() -> void:
	if not rules.flag("proAgreed"):
		var talked := 0
		for k: String in ["proTalkedSaya", "proTalkedAoi", "proTalkedRiku", "proTalkedSoma"]:
			if rules.flag(k):
				talked += 1
		if talked >= 1:
			pro_board()
		else:
			game.note("同学们还在教室里聊得正热闹。先和旁边的纱夜、葵他们聊一聊，再看看后墙布告栏上的雾灯町旧地图吧。")
		return
	game.change_zone("prologue-train")

func trn_saya() -> void:
	game.talk([
		["纱夜", "山里的夜风真凉呀……澪，你的手好冰，怎么还微微发抖？"],
		["纱夜", "对了，你左手腕上那条编织表带系得好紧呀，勒不勒？小时候好像没见过你戴这个。"],
		["澪", "……大概只是习惯遮着点什么吧。别担心，纱夜，下车后咱们走在一块儿。"],
		["纱夜", "嗯！无论雾灯町里有什么，我都紧紧牵着你。"]
	], func():
		rules.state.flags.trnTalkedSaya = true
		rules.add_unique(rules.state.seen, "trn-saya")
		game.changed())

func trn_riku() -> void:
	game.talk([
		["陆", "开机测试，时间 23:56！整节复古车厢只有咱们五个活人，这氛围简直满分！"],
		["陆", "来来来，澪，对着镜头比个耶——等咱们拍完『雾灯町实录』平安回去，这盘磁带我一定刻一份送你当纪念！"],
		["", "他晃了晃挂在脖颈上的老式 DV 相机，金属挂饰在昏黄顶灯下叮当轻响。"]
	], func():
		rules.state.flags.trnTalkedRiku = true
		rules.add_unique(rules.state.seen, "trn-riku")
		game.changed())

func trn_aoi() -> void:
	game.talk([
		["葵", "快看窗外！！雾气一下子压下来了，连山影都看不见了！"],
		["葵", "哇，我手机最后一格信号也彻底消失了——真的像帖子说的那样，要钻进『时之茧』了哎！待会儿下车我一定要第一个冲去神社拍照！"]
	], func():
		rules.state.flags.trnTalkedAoi = true
		rules.add_unique(rules.state.seen, "trn-aoi")
		game.changed())

func trn_soma() -> void:
	game.talk([
		["苍真", "23:58……奇怪。按国铁旧图，这段山谷隧道最多一分钟就该穿过去了，可我们已经开了快三分钟。"],
		["苍真", "大家抓紧扶手，车速在降了——如果车门打开后外头真的是雾灯站，千万记住，别离开彼此的视线。"]
	], func():
		rules.state.flags.trnTalkedSoma = true
		rules.add_unique(rules.state.seen, "trn-soma")
		game.changed())

func go_station_from_train() -> void:
	game.dread_pulse(0.45, 1.0, 1.4, true)
	game.talk([
		["", "轰隆——列车一头扎进漆黑绵长的山间隧道。头顶昏黄的日光灯剧烈闪烁了两下，车厢骤然陷入死寂的暗蓝阴影。"],
		["苍真", "等等……我的表停在 23:59 不走了！"],
		["葵", "我手机时间也卡在 23:59 了！快看前面，车门外有昏黄的灯光——"],
		["", "刺耳的电流声后，车厢老旧广播里幽幽响起一个失真的女声：\n「下一站，雾灯站。请各位乘客，不要遗落自己的名字。」"]
	], func():
		game.show_cg("prologueTrain", func():
			rules.state.flags.prologueDone = true
			game.change_zone("station")
			game.talk([
				["", "车门嘶声滑开，冰冷雨雾瞬间灌满胸腔。还没等你们回头，末班电车便无声无息地滑进黑雾深处，连一盏尾灯都没留下。"],
				["陆", "喂、喂！电车怎么不开灯就走了？！而且这雨大得离谱，大家先分散到站房棚下躲躲雨，一会儿在检票口碰头！"],
				["纱夜", "澪，你先去站台前面看看那个穿旧制服的人是不是这里的站务员——我和大家去候车棚确认有没有退路，马上回来找你！"],
				["", "铁架钟死死停在 23:59。远处，一个穿旧铁路制服的身影正一眨不眨地望着你——而某种深藏在血脉里的熟悉悸动，正从站房深处悄悄呼唤着你。"]
			], func(): game.hud.show_notice(rules.objective(), 6.5))))

func go_school_broadcast() -> void:
	if rules.active_era() != "0712":
		game.dread_pulse(0.42, 0.9, 0.8, true)
		game.note("广播室的铁木门从外部被两根粗木条交错钉死，沉重的生锈铁锁扣在门环上，门缝贴满七年前台风警戒时的发黄封条——从现世或 07·15、07·16 的外部，绝对不可能推开这扇门。\n……若是回到尚未钉封的「07·12」，门外或许还是开着的。")
		return
	game.change_zone("school-broadcast")
