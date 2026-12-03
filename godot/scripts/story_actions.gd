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
	if action == "well" and rules.flag("rikuMissing") and not rules.flag("rikuFound") and cur != "present":
		return true
	if action == "sw-rockslide" and rules.flag("aoiMissing") and not rules.flag("aoiFound") and cur != "present":
		return true
	if action == "go-school-broadcast" and "0712" in unlocked and cur != "0712" and rules.flag("somaMissing") and not rules.flag("somaFound"):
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
	if action == "clockMarks" and rules.can_unlock_0717() and "0717" not in unlocked:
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
			if rules.flag("rikuMissing") and rules.active_era() == "present":
				return "散发腐臭的现世石井"
			if rules.active_era() == "0715":
				return "干涸的石井"
			if rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi") or rules.flag("waterDrawn"):
				return "搁着木桶的石井"
			return object.name
		"sw-rockslide":
			if rules.flag("aoiMissing") and rules.active_era() == "present":
				return "缝底泛着蓝光的落石堆"
			return object.name
		"cor-speaker":
			if rules.flag("somaMissing"):
				return "滋滋作响的断电广播"
			return object.name
		"marks":
			if "tower" in rules.state.solved and rules.can_unlock_0717() and "0717" not in rules.available_eras():
				return "藏着夹层残页的守钟讲台"
			return object.name
		"tape":
			if rules.active_era() == "0717":
				return "倒转的磁带 B 面"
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
	if action == "well":
		if rules.flag("rikuMissing") and not rules.flag("rikuFound"):
			return false
		return rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi") or rules.flag("waterDrawn")
	if action == "sw-rockslide":
		if rules.flag("aoiMissing") and not rules.flag("aoiFound"):
			return false
		return action in rules.state.seen
	if action == "cor-speaker":
		if rules.flag("somaMissing") and not rules.flag("somaBroadcastHeard"):
			return false
		return action in rules.state.seen
	if action == "brd-console":
		if rules.flag("somaMissing") and not rules.flag("somaFound"):
			return false
		return action in rules.state.seen
	if action == "clockMarks":
		if "tower" in rules.state.solved and rules.can_unlock_0717() and "0717" not in rules.available_eras():
			return false
		return "clockMarks" in rules.state.clues
	if action == "tape":
		if rules.active_era() == "0717":
			return rules.flag("tapeBHeard")
		return "tape" in rules.state.memories
	if action == "ren":
		if rules.active_era() == "0717":
			return rules.flag("renConfessed")
		return false
	if action == "inf-records":
		return "twinMedical" in rules.state.clues
	if action == "inf-medcab":
		return rules.flag("tookScissors")
	if action == "sh-miko-stand":
		return "shrineRobe" in rules.state.clues
	return (action in rules.state.memories or action in rules.state.clues
		or CLUE_ACTIONS.get(action, action) in rules.state.clues or action in rules.state.seen
		or (action.begins_with("puzzle-") and action.trim_prefix("puzzle-") in rules.state.solved)
		or rules.flag(COLLECTED.get(action, ""))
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
	elif action == "st-saya":
		st_saya()
	elif action == "st-riku":
		st_riku()
	elif action == "st-aoi":
		st_aoi()
	elif action == "st-soma":
		st_soma()
	elif action == "town-saya":
		town_saya()
	elif action == "town-riku":
		town_riku()
	elif action == "town-aoi":
		town_aoi()
	elif action == "town-soma":
		town_soma()
	elif action == "shrine-saya":
		shrine_saya()
	elif action == "shrine-aoi":
		shrine_aoi()
	elif action == "shrine-soma":
		shrine_soma()
	elif action == "cor-saya":
		cor_saya()
	elif action == "cor-soma":
		cor_soma()
	elif action == "river-saya":
		river_saya()
	elif action == "sw-rockslide":
		sw_rockslide(object)
	elif action == "sh-miko-stand":
		sh_miko_stand()
	elif action == "inf-records":
		inf_records()
	elif action == "inf-medcab":
		inf_medcab()
	elif action == "cor-speaker":
		cor_speaker()
	elif action == "brd-console":
		brd_console()
	elif action == "clockMarks":
		clock_marks()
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
	if id == "tape" and rules.active_era() == "0717":
		tape_b_0717()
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
		game.show_cg("ignition", func():
			game.dread_pulse(0.38, 0.85, 0.8, true)
			game.talk([
				["", "灯芯轰然燃起的那一刹那，橙红火光倒映在你骤然收缩的瞳孔里——脑海最深处仿佛有一道尘封了七年的门闩，「咔嗒」一声彻底弹开。"],
				["澪", "……奇怪，刚才那一瞬间，我好像想起了什么很冷的事……不，大概只是火光太刺眼了吧。"]
			]))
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
	if rules.active_era() == "0717":
		ren_0717()
		return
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
	if rules.flag("rikuMissing"):
		if cur_era == "present":
			if not rules.flag("rikuFound"):
				game.dread_pulse(0.72, 1.35, 1.8, true)
				game.talk([
					["", "刚一俯身靠近现世溢满黑水的石井，一阵浓烈刺鼻的腐臭便猛地扑面而来，令人胃里一阵剧烈翻涌。"],
					["", "漆黑微晃的水面边缘，赫然卡着半截早已被井水泡得发烂的黑色编织带——你强忍恶心将它捞起，带尾系着一枚锈迹斑驳的复古铜质相机挂饰。"],
					["澪", "……这是陆挂在 DV 机上的相机挂饰！！可他几分钟前还活生生站在这里……为什么这枚铜挂饰上面，会结着泡了整整七年水一样的厚重绿锈？！"]
				], func():
					rules.state.flags.rikuFound = true
					rules.add_unique(rules.state.clues, "paradoxWell")
					game.changed("线索已记入手记 · 井中七年锈蚀的挂饰")
					game.show_cg("wellDiscovery"))
			else:
				game.note("现世石井里依旧弥漫着挥之不去的腐臭。陆那条泡得发烂、锈迹斑驳的 DV 相机挂饰，怎么也不可能属于今晚刚走散的活人。")
		elif is_dry:
			game.dread_pulse(0.52, 1.1, 1.2, true)
			game.note("七月十五日干涸的枯井深不见底。井口干裂的红泥边缘新添了两道凌乱的拖拽刮痕，俯身朝幽黑的井底张望时，最深处仿佛沉沉压着什么静止不动的重物……")
		elif cur_era == "0716":
			game.note("暴雨灌满的石井水面翻涌着暗色涟漪，井水冷得发沉，隐约混着一丝说不清的铁锈味。")
		else:
			game.note("七月十二日的石井清澈见底，冷月静静映在水面。那时，这口井里还没有埋进任何秘密。")
		return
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
		["陆", "对了澪，我看你桌边好像也夹着几页雾灯町的旧速写？待会儿顺便拍进片头素材里吧——走，去后墙布告栏跟大家碰个头！"],
		["澪", "……嗯，好啊。"]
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
		if rules.flag("somaMissing") and not rules.flag("somaBroadcastHeard"):
			play_soma_pa_scare()
			return
		game.dread_pulse(0.42, 0.9, 0.8, true)
		game.note("广播室的铁木门从外部被两根粗木条交错钉死，沉重的生锈铁锁扣在门环上，门缝贴满七年前台风警戒时的发黄封条——从现世或 07·15、07·16 的外部，绝对不可能推开这扇门。\n……若是回到尚未钉封的「07·12」，门外或许还是开着的。")
		return
	game.change_zone("school-broadcast")

func st_saya() -> void:
	if not rules.flag("lantern"):
		game.talk([
			["纱夜", "澪，这雨实在太冷了……末班电车竟然连灯都不开就开走了，我们暂时只能先在站台避雨。"],
			["纱夜", "那个穿旧制服的站务员一直盯着这边，好像认得你似的。你先去西边站房看看有没有线索，我就在这儿看着大家。"]
		], func():
			rules.add_unique(rules.state.seen, "st-saya")
			game.changed())
	else:
		game.talk([
			["纱夜", "哇，你手里这盏纸灯的光好暖和……可不知为什么，灯火一亮起来，四周的雾气好像变了个样子。"],
			["纱夜", "等南边检票闸门一开，我们就一起进灯见街看看吧——千万别走散哦。"]
		], func():
			rules.add_unique(rules.state.seen, "st-saya")
			game.changed())

func st_riku() -> void:
	game.talk([
		["陆", "镜头特写——停死在 23:59 的老铁钟！这素材剪进灵异合集绝对爆火！"],
		["陆", "嘿，澪，你别说，我脖子上这枚复古铜相机挂饰刚才进站时一直冰得发凉，估计是山里湿气太重了吧。等出站进村后，我第一个去拍那口老石井！"]
	], func():
		rules.add_unique(rules.state.seen, "st-riku")
		game.changed())

func st_aoi() -> void:
	game.talk([
		["葵", "喂喂澪，刚才一瞬间你看见没？！西边候车长椅那边，好像闪过一道穿红白衣服的影子！"],
		["葵", "跟帖子上说的雾灯神社守灯巫女一模一样哎！等进了村子，我一定要一路拍到山上的月见神社去！"]
	], func():
		rules.add_unique(rules.state.seen, "st-aoi")
		game.changed())

func st_soma() -> void:
	game.talk([
		["苍真", "我刚检查过南侧检票闸门和站台时刻表——上面的油墨停在七年前的七月十六日，连铁锁上的锈迹都像是整整七年没动过。"],
		["苍真", "站务员莲的态度很古怪，而且他刚才叫了你的名字。澪，如果找到办法出站，进去后一定要随时保持联系。"]
	], func():
		rules.add_unique(rules.state.seen, "st-soma")
		game.changed())

func town_saya() -> void:
	if rules.flag("rikuFound"):
		game.talk([
			["纱夜", "陆……陆真的出事了吗？！明明几分钟前他还举着 DV 机跟我们说话，为什么他的挂饰会像泡了七年水一样锈烂在井里……"],
			["纱夜", "澪，我好怕……我们快点往北边神社去找大家汇合吧，千万别再丢下任何人了。"]
		], func():
			rules.add_unique(rules.state.seen, "town-saya")
			game.changed())
	else:
		game.talk([
			["纱夜", "整条灯见街空荡荡的，屋檐下的纸灯却像是刚被人点亮过一样……陆跑去南边老石井那边拍素材了，澪，你忙完灯铺的事记得去叫他一声呀。"]
		], func():
			rules.add_unique(rules.state.seen, "town-saya")
			game.changed())

func town_aoi() -> void:
	if rules.flag("rikuFound"):
		game.talk([
			["葵", "开什么玩笑……陆只是去拍一口井怎么就不见了？！一定是那道红白巫女的影子干的！"],
			["葵", "不行，我得去北边月见神社看看那座怪谈的源头——澪，待会儿神社见！"]
		], func():
			rules.add_unique(rules.state.seen, "town-aoi")
			game.changed())
	else:
		game.talk([
			["葵", "你看北边那条石阶参道，雾气全是从月见神社的方向往下压的！等会儿修好灯铺这边，我就先冲去鸟居那边探路！"]
		], func():
			rules.add_unique(rules.state.seen, "town-aoi")
			game.changed())

func town_soma() -> void:
	if rules.flag("rikuFound"):
		game.talk([
			["苍真", "我刚才仔细看过陆的铜质相机挂饰——那种暗绿色的深层铜锈，就算浸在酸雨里也要整整几年才会长出来。"],
			["苍真", "一个几分钟前还活着的人，遗物却带着七年的腐朽痕迹……澪，这根本不像普通的灵异事件，倒像是有人在利用『时间差』处理现场。"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma")
			game.changed())
	else:
		game.talk([
			["苍真", "南边两条通往民居的石板巷都被塌方巨石彻底堵死了，石头上的青苔厚得像长了七年。普通人根本不可能绕进去——真不知道这座村子当年到底塌成了什么样。"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma")
			game.changed())

func town_riku() -> void:
	if not rules.flag("waterDrawn"):
		game.talk([
			["陆", "哟，澪！你看这口老石井邪门不邪门——现世里井水漫得黑漆漆一片，我拿 DV 对着井口拍，取景器居然自己闪雪花！"],
			["陆", "你要是得用这口井打水，可得小心点别滑下去。我先在附近转转，顺便拍拍东边那几间老屋子的窗缝！"]
		], func():
			rules.add_unique(rules.state.seen, "town-riku")
			game.changed())
		return
	game.dread_pulse(0.76, 1.35, 2.0, true)
	var intro_lines := [
		["陆", "喂、澪，你总算回井边了！你快看我刚才在东屋窗缝里拍到的那张老照片回放——"],
		["陆", "照片背面明明写着『七年前失踪的姐姐叫栞』，可我把画面放大后怎么觉得不对劲……那个戴着红发卡、动作习惯跟你一模一样的双胞胎姐姐，怎么——"]
	]
	var after_lines := [
		["", "话音未落，你手中的引灯骤然剧烈明灭！浓雾深处猛地闪过一道惨白的红白巫女残影，朝陆疯狂挥手嘶喊：\n「……别靠近她……快逃……！」"],
		["", "刺耳的耳鸣瞬间吞没了整条雨巷。视野像被一只冰冷的手猛然掐断，一切声音与画面坠入漆黑的空白——"],
		["", "……不知过了几秒，冰冷的雨点重新砸在额头上。你喘息着睁开眼，发现自己正独自站在现世的石井旁，陆的身影已经彻底消失在浓雾里。"],
		["澪", "陆？！……陆你在哪儿？刚才我怎么突然断片了……"],
		["", "你低头看向湿漉漉的青石板，却愕然发现自己的帆布鞋尖竟沾着一圈干燥发红的裂土泥灰——仿佛方才曾站在干涸裂开的枯井边缘。空气里，隐约飘来一阵从现世井口散出的刺鼻腐臭。"]
	]
	var on_line := func(idx: int) -> void:
		if idx == 0:
			game.score.play_sfx("whisper")
			game.map.pulse_shake(2.2)
		elif idx == 1:
			game.map.set_dread(0.95, game.instant_cinematics())
			game.score.set_duck(0.9)
		elif idx == 2:
			game.map.set_dread(0.35, game.instant_cinematics())
			game.score.set_duck(0.25)
	game.talk(intro_lines, func():
		game.show_cg("rikuDvGlitch", func():
			game.talk(after_lines, func():
				game.map.set_dread(0.0, game.instant_cinematics())
				game.score.set_duck(0.0)
				rules.state.flags.rikuMissing = true
				rules.add_unique(rules.state.seen, "town-riku-vanished")
				game.changed("陆突然失去了踪影……切换回「现世」调查石井看看吧。"), on_line, true)))

func shrine_saya() -> void:
	if rules.flag("aoiFound"):
		game.talk([
			["纱夜", "葵也被压在七年前的塌方石头底下了……怎么会这样……陆、葵，一个接一个全都没了……"],
			["纱夜", "澪，东边那座旧校书库听说还连着废弃校舍，苍真已经往那边去了。求求你，我们快跟过去吧，我不敢一个人待在这里。"]
		], func():
			rules.add_unique(rules.state.seen, "shrine-saya")
			game.changed())
	else:
		game.talk([
			["纱夜", "神社里的风好冷……石狐的眼睛像一直在跟着我们转一样。葵刚跑去北边拜殿和灯台那边拍视频了，澪，你一定要小心啊。"]
		], func():
			rules.add_unique(rules.state.seen, "shrine-saya")
			game.changed())

func shrine_soma() -> void:
	if rules.flag("aoiFound"):
		game.talk([
			["苍真", "先是陆的挂饰在现世石井里提前锈烂七年，现在葵的手机又被压在七年前长满青苔的塌方巨石底……"],
			["苍真", "我已经基本确定了，这不是什么诅咒。去东边的旧校书库和荒废校舍吧——那里一定藏着七年前真正发生了什么的原始档案。"]
		], func():
			rules.add_unique(rules.state.seen, "shrine-soma")
			game.changed())
	else:
		game.talk([
			["苍真", "月见神社的绘马在暴雨夜被人恶意改写过。澪，你手里的引灯既然能切回风还没起的日期，就去林边小祠找找没被篡改的记录吧。"]
		], func():
			rules.add_unique(rules.state.seen, "shrine-soma")
			game.changed())

func shrine_aoi() -> void:
	if "shrine" not in rules.state.solved and not rules.flag("rikuMissing"):
		game.talk([
			["葵", "哇，这四盏古旧祭灯台超有氛围！澪，等你把祭灯解开、推开北边拜殿的门，我一定要进去拍个够！"]
		], func():
			rules.add_unique(rules.state.seen, "shrine-aoi")
			game.changed())
		return
	game.dread_pulse(0.80, 1.4, 2.2, true)
	var intro_lines := [
		["葵", "澪、澪！！你终于过来了！我刚才举着手机拍到那道红白巫女的脸了——你快看这段录像！！"],
		["葵", "她根本不是来害我们的！录像里她哭着一直冲我摆手，嘴型明明是在说……『快逃，她不是澪』……"]
	]
	var after_lines := [
		["", "惊慌失措的葵一把攥住你的左手腕。剧烈拉扯下，腕上那条深色编织表带微微滑开半寸，露出一道淡白色的月牙形旧疤。"],
		["葵", "咦……澪？你左手腕上怎么有疤……等等，你的眼神怎么突然那么冷？！刚才在石井那边，我隐约看见你拉着陆往……"],
		["", "轰隆——一道刺目的闷雷劈落杉林。眼前的火光与人影瞬间扭曲崩塌，意识再一次被强行拽进毫无声息的漆黑断层——"],
		["", "……再回过神来时，冷雨依旧哗哗打在神社青苔上。葵已经不见踪影。你低头看去，左手腕的编织表带已被重新系得严丝合缝，唯独指缝间沾着一点潮湿的新鲜碎石粉与青苔。"],
		["澪", "葵？！……为什么连葵也不见了？我指尖上的泥石粉是从哪儿沾来的……刚才耳边好像听见灯见街南巷那头传来了塌方的闷响……"]
	]
	var on_line := func(idx: int) -> void:
		if idx == 1:
			game.score.play_sfx("tick")
			game.map.pulse_shake(1.8)
		elif idx == 2:
			game.score.play_sfx("whisper")
			game.map.set_dread(0.95, game.instant_cinematics())
			game.score.set_duck(0.92)
			game.map.pulse_shake(2.6)
		elif idx == 3:
			game.map.set_dread(0.32, game.instant_cinematics())
			game.score.set_duck(0.25)
	game.talk(intro_lines, func():
		game.show_cg("aoiWarningVideo", func():
			game.talk(after_lines, func():
				game.map.set_dread(0.0, game.instant_cinematics())
				game.score.set_duck(0.0)
				rules.state.flags.aoiMissing = true
				rules.add_unique(rules.state.seen, "shrine-aoi-vanished")
				game.changed("葵失去了踪影……回灯见街切回「现世」检查南巷落石堆吧。"), on_line, true)))

func sw_rockslide(object: Dictionary) -> void:
	var cur_era := rules.active_era()
	if rules.flag("aoiMissing") and cur_era == "present":
		if not rules.flag("aoiFound"):
			game.dread_pulse(0.78, 1.4, 2.0, true)
			game.talk([
				["", "你蹲下身贴近那堆覆满七年厚厚青苔的南巷塌方巨石。几吨重的青石最底部的缝隙里，竟透出一抹刺眼的明黄与一束诡异的惨白蓝光。"],
				["", "指尖颤抖着拨开冰冷的石缝——那是葵发间系着的明黄色缎带，以及她屏幕蛛网般碎裂、仍在微弱发光的智能手机。"],
				["", "碎裂的屏幕正停在未发送的语音备忘录界面。你按下播放键，电流杂音中爆出山石倾泻的轰鸣，夹杂着葵戛然而止的凄厉尖叫：\n「不要推我——为什么雨突然——！」"],
				["澪", "……怎么可能？！这堆石头上全都是长了七年的青苔，连人影都塞不进去……除非有人在七年前塌方前的 07·15 把葵留在这条空巷里，让七月十六日的山洪把她永远埋在了七年前！"]
			], func():
				rules.state.flags.aoiFound = true
				rules.add_unique(rules.state.clues, "paradoxRockslide")
				rules.add_unique(rules.state.seen, "sw-rockslide")
				game.changed("线索已记入手记 · 七年苔石下的亮屏手机")
				game.show_cg("rockslideRibbon"))
		else:
			game.note("七年前塌方封死的巨石底部，死死压着葵的明黄缎带与碎屏手机。唯有在 07·15 塌方前夕将活人留在这里，才会在现世造出这般不可能的现场。")
		return
	var text: String = str(object.get("sceneText", ""))
	if object.has("eraText") and object.eraText.has(cur_era):
		text = str(object.eraText[cur_era])
	game.note(text, func():
		rules.add_unique(rules.state.seen, "sw-rockslide")
		game.changed())

func sh_miko_stand() -> void:
	var fresh: bool = "shrineRobe" not in rules.state.clues
	if fresh:
		game.dread_pulse(0.42, 0.9, 0.8, true)
	game.talk([
		["", "深漆衣桁上静静挂着一套备用红白巫女服。翻开雪白的领口内衬，用朱红丝线细细绣着一个字——「栞」。"],
		["澪", "……奇怪，我明明一直以为自己只是普通高中生，可手指触到宽大衣袖的一瞬间，脑海里却把繁复的巫女腰带结法记得一清二楚。"]
	], func():
		rules.add_unique(rules.state.clues, "shrineRobe")
		rules.add_unique(rules.state.seen, "sh-miko-stand")
		game.changed("线索已记入手记 · 绣着「栞」字的备用巫女服" if fresh else ""))

func inf_records() -> void:
	var fresh: bool = "twinMedical" not in rules.state.clues
	game.dread_pulse(0.62, 1.25, 1.4, true)
	game.talk([
		["", "翻开七年前旧校保健室泛黄的体检登记簿，两张并排贴在一起的双胞胎建档表赫然映入眼帘：\n「长女 · 栞：左利手，左手腕内侧有一道儿时跌伤的月牙形旧疤。」\n「次女 · 澪：右利手，无外伤疤痕。」"],
		["澪", "……等等。为什么档案上写着，左腕内侧有月牙旧疤、惯用左手的人，是姐姐「栞」……？"],
		["", "你下意识按住自己左手腕——深色编织表带严严实实压在皮肤上，底下藏着的那道淡白月牙旧疤，此刻冷得像一块寒冰。"]
	], func():
		rules.add_unique(rules.state.clues, "twinMedical")
		rules.add_unique(rules.state.seen, "inf-records")
		game.changed("线索已记入手记 · 双子体检登记簿" if fresh else "")
		game.map.play_vfx("sparkle", Vector2(game.from), 1.15))

func inf_medcab() -> void:
	if rules.flag("tookScissors"):
		game.note("玻璃药柜下层的金属托盘空了一格，器械清单上的「医用长剪 ×1」不知所踪。左手衣袖里，隐约传来一阵说不清的冰凉垂坠感。")
		return
	game.dread_pulse(0.45, 0.95, 0.9, true)
	game.talk([
		["", "发黄的铁皮玻璃药柜微微敞开。上层整齐摆着褐色药瓶与旧绷带，下层金属托盘里却空出一格——器械清点单上写着「医用长剪 ×1」，托盘里只剩一道像是刚被取走不久的干净灰印。"],
		["", "恍惚间，脑海最深处掠过半句冷得发麻的念头：「夜里太黑了……袖口里藏一把防身的东西，才安心。」等你回过神，指尖却早已缩回了宽大的校服袖口里。"]
	], func():
		rules.state.flags.tookScissors = true
		rules.add_unique(rules.state.seen, "inf-medcab")
		game.changed())

func cor_saya() -> void:
	if rules.flag("somaFound"):
		game.talk([
			["纱夜", "连苍真也……明明走廊里的广播线早就被剪断了，刚才喇叭里怎么会传出苍真拍门求救的声音……"],
			["纱夜", "澪，我们别再待在阴森森的校舍里了！去钟楼把停住的钟修好，快点离开雾灯町吧……"]
		], func():
			rules.add_unique(rules.state.seen, "cor-saya")
			game.changed())
	elif rules.flag("somaMissing"):
		game.talk([
			["纱夜", "咦？苍真刚才明明就站在广播室门口呀，怎么一眨眼就不见了？澪，你有没有听见走廊头顶的广播喇叭在滋滋响？"]
		], func():
			rules.add_unique(rules.state.seen, "cor-saya")
			game.changed())
	else:
		game.talk([
			["纱夜", "废弃校舍里又冷又暗……苍真正在前面检查那扇被木条钉死的广播室大门。澪，你先进教室和保健室看看有没有七年前的记录，我就在走廊等你。"]
		], func():
			rules.add_unique(rules.state.seen, "cor-saya")
			game.changed())

func cor_soma() -> void:
	if "twinMedical" not in rules.state.clues and "archive" not in rules.state.solved:
		game.talk([
			["苍真", "你看东头那扇广播室门——粗木条和生锈大锁全是从外面钉死的，封条日期停在七年前的台风警戒日。"],
			["苍真", "我总觉得七年前的双子失踪案有巨大隐情。澪，你先进 1-A 旧教室和中间的保健室翻翻原始资料，拿到线索后我们在这里核对。"]
		], func():
			rules.add_unique(rules.state.seen, "cor-soma")
			game.changed())
		return
	game.dread_pulse(0.86, 1.5, 2.4, true)
	var intro_lines := [
		["苍真", "……你把保健室的双子体检登记簿拿出来了。让我看看——「长女 · 栞：左利手，左腕内侧月牙旧疤；次女 · 澪：右利手，无疤」。"],
		["苍真", "原来如此……一切全都对上了。枯井里七年锈蚀的相机挂饰、七年苔石底亮屏的手机……没有任何鬼怪能把活人塞进七年前的泥土与巨石底下。"]
	]
	var after_lines := [
		["苍真", "唯一能带着活人跨越七年日期、制造出完美不在场证明的人，只有提着那盏引灯的你——"],
		["苍真", "……栞。你根本没有失忆，对吧？从你在站房里用左手点亮引灯的那一刻起，你就全都想起来了！"],
		["", "啪！！头顶的老旧白炽灯骤然炸裂成一片刺耳电花，整条废弃长廊瞬间坠入伸手不见五指的死寂黑暗——"],
		["", "……短暂而沉重的空白过后，清冷的雨雾重新浮现。走廊里空荡荡的，苍真消失得无影无踪，只剩东侧被木条死死钉封的广播室门外，飘着一丝仿佛刚散去的铁锈尘味。"]
	]
	var on_line := func(idx: int) -> void:
		if idx == 1:
			game.score.play_sfx("tick")
			game.map.pulse_shake(2.0)
		elif idx == 2:
			game.score.play_sfx("whisper")
			game.map.set_dread(0.98, game.instant_cinematics())
			game.score.set_duck(0.95)
			game.map.pulse_shake(2.8)
		elif idx == 3:
			game.map.set_dread(0.35, game.instant_cinematics())
			game.score.set_duck(0.25)
	game.talk(intro_lines, func():
		game.show_cg("somaDeduction", func():
			game.talk(after_lines, func():
				game.map.set_dread(0.0, game.instant_cinematics())
				game.score.set_duck(0.0)
				rules.state.flags.somaMissing = true
				rules.add_unique(rules.state.seen, "cor-soma-vanished")
				game.changed("苍真突然消失了……头顶早已被剪断电源的走廊广播喇叭竟发出了刺耳电流声！"), on_line, true)))

func play_soma_pa_scare() -> void:
	game.dread_pulse(0.88, 1.5, 2.4, true)
	var intro_lines := [
		["", "滋——！！早已被剪断电源线的走廊广播喇叭骤然爆出一声刺破耳膜的啸叫！紧接着，厚重铁木门后传出疯狂捶打木板的闷响——"],
		["苍真", "「咳、外面被钉死了！！木条全是从外面钉死的……纱夜快跑！！千万别相信『澪』——她才是……！！」"]
	]
	var after_lines := [
		["", "咔哒一声，失真的惨叫与拍门声戛然而止，走廊重新落回死一般的寂静。不远处的纱夜早已脸色惨白地捂住双耳蹲在墙角浑身发抖。"],
		["澪", "……苍真被关在广播室里面？！可现世、07·15 和 07·16 的木门全都是从外面钉死的——只有切回尚未封门的「07·12」，才能推开那扇门！"]
	]
	game.talk(intro_lines, func():
		game.show_cg("corridorSpeaker", func():
			game.talk(after_lines, func():
				rules.state.flags.somaBroadcastHeard = true
				rules.add_unique(rules.state.seen, "cor-speaker")
				game.changed("切回「07·12」推开东侧广播室木门看看吧。"))))

func cor_speaker() -> void:
	if rules.flag("somaMissing"):
		play_soma_pa_scare()
		return
	game.note("墙上的老式摆钟早已停在 23:59。旁边的校园广播喇叭积满厚灰，电源线早就被剪断了——可贴近时，听筒深处仿佛还在极轻地滋滋作响。", func():
		rules.add_unique(rules.state.seen, "cor-speaker")
		game.changed())

func brd_console() -> void:
	if rules.flag("somaMissing"):
		if not rules.flag("somaFound"):
			game.dread_pulse(0.76, 1.35, 1.8, true)
			game.talk([
				["", "推开 07·12 尚未钉封的广播室大门，老旧的校园总控台静静立在窗下。那盏鲜红的 ON-AIR 录音灯仍在微弱发烫。"],
				["", "卡座调音台旁，竟孤零零躺着苍真摔碎镜片的细框眼镜，以及他那本边角沾满木屑的袖珍笔记——最后一页字迹潦草得近乎绝望：\n「门外听见钉木条的声音了……凶手不是鬼，只有提着引灯的人能把活人关进七年前。如果有人在 07·12 推开这扇门，去钟楼讲台查 07·17——」"],
				["澪", "……苍真的眼镜和笔记，为什么会留在七年前七月十二日的广播室里……？"]
			], func():
				rules.state.flags.somaFound = true
				rules.add_unique(rules.state.clues, "paradoxBroadcast")
				rules.add_unique(rules.state.seen, "brd-console")
				game.changed("线索已记入手记 · 红灯密室的碎眼镜")
				game.show_cg("broadcastSeal"))
		else:
			game.note("07·12 广播室总控台的红灯依旧微亮。苍真碎裂的细框眼镜与那句「去钟楼讲台查 07·17」的绝笔，像一把冰冷的钥匙插进了所有谜团的正中央。")
		return
	game.note("老式卡座调音台上落满薄灰，鹅颈话筒旁的录音红灯在暗处幽幽亮着一点微光。若不是在 07·12 尚未封门的时刻推开这扇门，门外那道七年前的木条与锈锁根本不可能从外部打开。", func():
		rules.add_unique(rules.state.seen, "brd-console")
		game.changed())

func clock_marks() -> void:
	if "clockMarks" not in rules.state.clues:
		clue("clockMarks")
		return
	if "tower" not in rules.state.solved:
		clue("clockMarks")
		return
	if "0717" in rules.available_eras():
		game.note("夹层中的七月十七日残页已记入手记，引灯已铭刻隐藏的第五道绯红刻度「07·17 · 被抹去的凌晨」。\n试着切至 07·17，前往旧校书库收听磁带 B 面，再回雾灯车站向莲当面对质吧。")
		return
	var missing := rules.missing_for_0717()
	if not missing.is_empty():
		game.note("钟楼重新转动后，守钟讲台羊皮封底的暗格微微松动，仿佛还压着一页被撕去的秘密记录。\n似乎还差几块拼图才能看穿那道被抹去的刻度：\n· " + "\n· ".join(missing))
		return
	game.dread_pulse(0.84, 1.45, 2.0, true)
	game.talk([
		["", "随着十三刻钟楼重新转动，守钟讲台羊皮手记封底的暗格悄然弹开——里面藏着一张被刻意撕下、边缘浸着暗红水渍的记录残页。"],
		["", "残页顶端清晰写着被整个雾灯町抹去的日期：「七月十七日 · 凌晨 00:15」——\n「山洪退去，十岁双生女童仅余便服一人独自走出站台，左手紧攥引灯。红白巫女服失于钟楼与书库之间；南巷与旧校广播室已封。」"],
		["", "指尖触碰残页的瞬间，怀中的引灯发出一声低沉颤栗的嗡鸣——灯芯最内侧竟缓缓渗出一道殷红如血的第五刻度：「07·17 · 被抹去的凌晨」。"],
		["澪", "七月十七日凌晨……怪谈表象背后的所有答案，都藏在那个被抹去的凌晨里。去 07·17 的旧校书库翻出磁带 B 面，再回雾灯车站找莲问清楚！"]
	], func():
		rules.unlock_era("0717")
		rules.state.flags.seventeenthUnlocked = true
		rules.add_unique(rules.state.clues, "towerLockEvidence")
		game.score.play_sfx("era")
		game.changed("引灯铭刻隐藏刻度 · 07·17 被抹去的凌晨")
		game.map.play_vfx("ring", Vector2(game.from), 1.75, Color(0.96, 0.40, 0.48, 1.0))
		game.map.play_vfx("sparkle", Vector2(game.from), 1.35, Color(1.0, 0.62, 0.68, 1.0)))

func tape_b_0717() -> void:
	var fresh: bool = not rules.flag("tapeBHeard")
	game.dread_pulse(0.82, 1.4, 2.0, true)
	game.talk([
		["", "绯雾停滞的 07·17 凌晨，你将旧录音机里的磁带翻至从未播放过的 B 面，按下倒带与播放键。"],
		["", "沙沙雨声里，传出一个十岁女孩温柔却略显急促的哄劝声——那是长女「栞」的声音：\n「妹妹乖，姐姐肚子突然好痛，你先穿上这套红白巫女服替我留在钟楼敲最后一声好不好？我就去去就回……」"],
		["", "紧接着，「哐当」一声沉重的铁栓自门外死死扣上！随后爆出另一名十岁女孩惊恐拍门、几乎撕裂嗓音的哭喊——那是真正的妹妹「澪」：\n「姐姐？门怎么从外面锁上了！水涨进来了——栞！！不要把我一个人关在里面！！救命——！！」"],
		["", "漫长而冰冷的雨声淹没了最后一声抽泣。磁带转到尽头，「咔嗒」弹起。真正死在七年前红白巫女服里的，从来都不是姐姐「栞」。"]
	], func():
		rules.state.flags.tapeBHeard = true
		rules.add_unique(rules.state.clues, "tapeBTruth")
		game.changed("线索已记入手记 · 磁带 B 面 · 门外的插销" if fresh else "")
		game.map.play_vfx("ring", Vector2(game.from), 1.5, Color(0.96, 0.42, 0.50, 1.0)))

func ren_0717() -> void:
	var fresh: bool = not rules.flag("renConfessed")
	game.dread_pulse(0.75, 1.35, 1.8, true)
	var after_lines := [
		["莲", "山洪退去后第一个走上站台的女孩穿着妹妹的便服，左手紧紧攥着这盏引灯，神情冷静得可怕——你伸手接热茶时，我清清楚楚看见了你左手腕内侧那道月牙形旧疤。"],
		["莲", "那时我就已经认出，活着逃出来的人不是澪，而是本该穿着红白巫女服留在钟楼里的长女「栞」。可你哭着说妹妹落了水、自己吓得什么都记不清了，我因为怯懦，竟替你瞒了整整七年……"],
		["莲", "我以为你会替妹妹好好活下去……可今晚，为了保住这个谎言，你连自己的同学都没放过吗？！去渡灯桥吧，纱夜还在桥上等你。"]
	]
	var finish_ren := func() -> void:
		rules.state.flags.renConfessed = true
		rules.add_unique(rules.state.clues, "renTruth")
		game.changed("线索已记入手记 · 站务员的七年缄默" if fresh else "")
		game.map.play_vfx("ring", Vector2(game.from), 1.5, Color(0.96, 0.42, 0.50, 1.0))
	if fresh:
		game.talk([["莲", "……别再演了，栞。七月十七日凌晨 00:15，雾气退开的时候，我就在这座站台上。"]], func():
			game.show_cg("renConfession", func():
				game.talk(after_lines, finish_ren)))
	else:
		var full_lines := [["莲", "……别再演了，栞。七月十七日凌晨 00:15，雾气退开的时候，我就在这座站台上。"]]
		full_lines.append_array(after_lines)
		game.talk(full_lines, finish_ren)

func river_saya() -> void:
	if rules.can_end("seventeenth"):
		game.talk([
			["纱夜", "澪！你总算过来了……我刚才把一路捡到的碎纸和苍真留下的线索全都对了一遍，手一直在抖……"],
			["纱夜", "井里的锈挂饰、石底的手机、钉死的广播室……我终于想明白了！澪，你要听我说吗？", [
				["听纱夜说完（触发真结局 · 破茧）", func(): game.play_true_ending_cutscene()],
				["先去桥头看看栞", func(): pass]
			]]
		], func():
			rules.add_unique(rules.state.seen, "river-saya")
			game.changed())
	else:
		game.talk([
			["纱夜", "陆、葵、苍真全都不见了……澪，这座村子一定是被诅咒了。雾终于散开了，求求你快点结束这一切，牵着我坐上始发列车逃出去吧……"],
			["纱夜", "只要我们俩能平安离开这里，不管别人问什么，我都会替你作证这里有多可怕……"]
		], func():
			rules.add_unique(rules.state.seen, "river-saya")
			game.changed())
