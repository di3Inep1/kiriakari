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
		"ticket-0716":
			if rules.linear_active():
				return object.name
			return "已收好车票的售票台" if rules.flag("ticketFound") else object.name
		"well":
			if rules.linear_active():
				return object.name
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
			if not rules.linear_active() and rules.active_era() == "0716" and "photo" not in rules.state.memories:
				return "候车长椅 · 淡淡的巫女残影"
			return object.name
	return object.get("name", "")

func completed(object: Dictionary) -> bool:
	if object.get("action", "") in ["save-lantern", "station-west-lamp", "river-save-lantern"]:
		return false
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
		if rules.linear_active():
			if rules.state.linear_step in ["ch3_shop","ch3_south"]:
				return rules.flag("linearCh3WellWitness")
			return rules.flag("linearPendantFound")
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
	if action == "tower-scratches":
		return rules.flag("heardShiori")
	if rules.in_fog_hunt() and rules.is_fog_target(action):
		return false
	return (action in rules.state.memories or action in rules.state.clues
		or CLUE_ACTIONS.get(action, action) in rules.state.clues or action in rules.state.seen
		or (action.begins_with("puzzle-") and action.trim_prefix("puzzle-") in rules.state.solved)
		or rules.flag(COLLECTED.get(action, ""))
		or (action == "paste-table" and (rules.has("ricePaste") or rules.flag("helpedNagi"))))

func interact(object: Dictionary) -> void:
	var action: String = object.action
	if rules.in_fog_hunt() and not rules.is_fog_target(action):
		game.hud.show_notice("引灯照不远。先找到走散的人。")
		return
	if object.has("character") and not object.get("ghostActor", false):
		game.map.face_actor(object.id, OPPOSITE_FACING[clampi(int(game.facing), 0, 3)])
	if rules.linear_active() and game.linear_preview.interact(action):
		return
	if action in ["go-prologue-train", "go-" + StoryRules.MioRoom.ID]:
		leave_classroom()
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
	elif action == "town-aoi-ch3":
		town_aoi_ch3()
	elif action == "town-saya-ch3":
		town_saya_ch3()
	elif action == "town-soma-ch3":
		town_soma_ch3()
	elif action == "shrine-saya":
		shrine_saya()
	elif action == "shrine-aoi":
		shrine_aoi()
	elif action == "shrine-soma":
		shrine_soma()
	elif action == "shrine-apparition":
		trigger_shrine_apparition()
	elif action == "corridor-apparition":
		trigger_corridor_apparition()
	elif action == "tower-scratches":
		tower_scratches()
	elif action == "cor-saya":
		cor_saya()
	elif action == "cor-soma":
		cor_soma()
	elif action == "st-saya-depart":
		st_saya_depart()
	elif action in ["save-lantern", "station-west-lamp", "river-save-lantern"]:
		save_lantern(object)
	elif action == "cls-mio-desk":
		cls_mio_desk(object)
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
			if action in ["cls-shiori-desk", "cls-mio-desk", "cls-blackboard"]:
				rules.state.flags.checkedClassroom = true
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
			"finale": game.finale()

func use_item(id: String) -> void:
	if not rules.has(id):
		return
	if rules.linear_active() and id not in StoryRules.Party.gear(rules.state, StoryRules.Party.owner(rules.state, id)):
		return
	var action: String = game.focused.get("action", "")
	if rules.linear_active() and id in ["ticket0716", "wellBucket", "waterJar"]:
		game.linear_preview.use_item(id, action)
		return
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
			if action in ["ren", "station-gate"] and not rules.flag("ticketPunched"):
				if rules.active_era() == "0716":
					punch_ticket()
				else:
					ren_present_block()
			elif rules.flag("ticketPunched") and rules.active_era() in ["0715", "0712"]:
				inspect_intact_ticket()
			else:
				game.hud.show_notice("票角已经被检票钳剪掉了一块。" if rules.flag("ticketPunched") else "票角还没有剪过。")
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
				game.note(data.get("wrongEraText", data.get("presentText", "这一页上没有你要找的记录。")))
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
		game.note("钥匙上刻着「保线」。去站台东头的保线小屋找火柴。" if rules.linear_active() else "灯芯是干的，仍然需要火种。值班簿提到站台东端保线小屋里的维修箱；莲保管着钥匙。")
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
				["", "她始终垂着头。乌黑的长发遮住整张脸，嘴唇一动未动，耳畔却忽地贴近一声冷得像隔着厚雾的低语：\n「……如果迷了路，别再往前走……就在原地等我……」"],
				["澪", "……是谁？\n你屏住呼吸转过头。那道看不清面容的红白影子猛地抬起一只惨白的手，仿佛要按住你的肩膀——"],
				["", "引灯骤然剧烈一晃！红白身影在刺骨的雨风里瞬间碎作一缕冷雾散去，右座空出的湿木板上，只静静留下一张被雨水打湿边角的旧合照。"]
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
		if fresh:
			game.show_cg(id, Callable(), id == "names"))

func find_lamp() -> void:
	if rules.flag("lampFound"):
		game.note("矮柜上留着一个浅浅的圆印。引灯和挂在柜门内侧的钥匙都已经收好了。")
		return
	game.talk([
		["", "矮柜上放着一盏木框旧灯。灯纸没有破，里面却没有一点火光，提柄上系着熟悉的红结。柜门内侧的铜钩上，还挂着一把刻着「保线」二字的黄铜小钥匙。"],
		["澪", "这个结……姐姐也这么打，短的那头塞在里面。钥匙也带上吧。" if rules.linear_active() else "是姐姐的引灯……灯芯还是干的。拿上这把钥匙，去东边保线小屋看看有没有火柴吧。"]
	], func():
		rules.pickup("lampFound")
		rules.state.flags.keyFound = true
		rules.add_item("lockerKey")
		game.score.play_sfx("pickup")
		game.changed("背包获得 · 引灯、维修箱黄铜钥匙")
		game.map.play_vfx("sparkle", Vector2(game.from), 1.15))

func obtain(key: String) -> void:
	rules.pickup(key)
	game.score.play_sfx("pickup")
	game.changed("背包获得 · " + StoryRules.ITEMS[StoryRules.PICKUPS[key]])
	game.map.play_vfx("sparkle", Vector2(game.from), 1.15)

func toolbox() -> void:
	if rules.flag("matchesFound"):
		if rules.linear_active() and not rules.flag("lantern") and rules.has("dryMatches"):
			game.talk([[
				"澪", "防潮火柴已经在背包里。小屋里刚好能挡住风。", [
					["立刻划火柴点亮引灯", ignite],
					["先收着", Callable()],
				]
			]])
			return
		game.note("维修箱里只剩修轨工具，防潮火柴已经取走。")
	elif not rules.has("lockerKey"):
		game.note("黄铜锁扣把维修箱扣得很紧。箱盖内侧夹着防潮油纸，西边站务室里也许留着钥匙。" if rules.linear_active() else "黄铜锁扣把维修箱扣得很紧。箱盖内侧夹着防潮油纸，西边站房里也许留着钥匙。")
	else:
		game.talk([
			["", "黄铜钥匙正好转动锁芯。你在维修箱的干燥夹层里找到一包用油纸仔细包好的火柴。"],
			["澪", "油纸里还是干的。屋里挡风，打开背包用火柴把引灯点着吧。" if rules.linear_active() else "连油纸里面都是干的。小屋刚好挡住了铁道上的冷风，直接在背包里划火柴点亮引灯吧。"]
		], func(): obtain("matchesFound"))

func ignite() -> void:
	var result := rules.ignite()
	game.changed()
	if result.is_empty():
		game.score.play_sfx("match")
		game.map.play_vfx("flame", Vector2(game.from), 1.25)
		game.map.play_vfx("ring", Vector2(game.from), 1.35, Color(1.0, 0.82, 0.42, 1.0))
		game.show_cg("ignition", func():
			if rules.linear_active():
				game.talk([["澪", "门边有点漏风……纱夜，帮我挡一下。……好了，走吧。"]])
				return
			game.talk([
				["", "灯芯响了一声，火光透过灯纸，照亮了屋角。灯框内侧浮现出一道淡淡的旧日刻度——「07·16」。"],
				["澪", "点着了。先回站台吧。" if rules.linear_active() else "点着了。试着用引灯拨回那一晚，再推门回站台看看吧。"]
			]), rules.linear_active())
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
	if not rules.flag("renMet"):
		game.talk([
			["莲", "这么晚下车的乘客很少见。南边下山的检票闸门锁了，你们不能往村子里走。"],
			["莲", "下面的灯见街七年前发过山洪，山石塌方把路堵死了，夜里起雾也容易出事。西边站房和东边保线小屋还没锁，你们在屋里避避风寒，等返程车过来就回去吧。"]
		], func():
			rules.state.flags.renMet = true
			game.changed())
	elif "station" in rules.state.solved:
		game.talk([
			["莲", "这边的闸门现在不能开。"],
			["莲", "灯见街早就荒废七年了，山路塌方严重，雾里还总传来停不下来的钟响。趁铁轨还没被雾彻底吞没，留在站台等车离开吧。"]
		])
	elif rules.has("ticket0716") and not rules.flag("ticketPunched"):
		game.talk([
			["莲", "……你手里拿着的，是七年前七月十六日灯见祭的旧车票吗？"],
			["莲", "别再往村子里走了。山坡让当年的大雨冲塌以后，街上早就没人住了。我不能替你开闸，坐下班车回去吧。"]
		])
	elif rules.flag("lantern"):
		game.talk([
			["莲", "就算点着了旧灯，这边的闸门我也不会开。"],
			["莲", "下面的村子早就在七年前的大雨里荒废了，雾里不是活人该待的地方，早点回去吧。"]
		])
	else:
		game.talk([
			["莲", "闸门锁着，不能往下走。外头雾冷，去西边站房或者东边保线小屋待着吧，别靠近南边石阶。"]
		])

func punch_ticket() -> void:
	if "station" in rules.state.solved:
		game.note("车票已经验过，南侧检票闸门敞开着。")
		return
	game.talk([
		["莲", "七月十六日、雾灯祭典专列——把车票递给我验一下吧。"],
		["", "莲接过印着「0716」的硬纸车票，举起旧式铁检票钳，「咔嗒」一声在右下角剪出清脆的缺口，又将票根递还到你手里。"],
		["莲", "验票无误，票根请收好，南侧检票闸门为你推开了。刚才那场暴雨刚转成细雨，山道还很湿滑，提稳引灯当心脚下。"]
	], func():
		rules.state.flags.ticketPunched = true
		rules.solve("station", StoryRules.ANSWERS.station)
		game.score.cue()
		game.changed("检票通过 · 票根已收妥，南侧闸门开启")
		game.map.play_vfx("ring", Vector2(23, 13), 1.6, Color(1.0, 0.86, 0.48, 1.0))
		game.map.play_vfx("sparkle", Vector2(game.from), 1.25))

func inspect_intact_ticket() -> void:
	game.dread_pulse(0.45, 1.0, 0.9, true)
	game.talk([
		["", "在七月十六日检票之前的夜色里，背包里的车票右下角完好无损。你将它翻到背面，凑近引灯微光细看——"],
		["", "原本在检票后被一钳剪掉的那一角背面，用铅笔极轻地写着一行小字：\n「钟楼守钟台补记 · 七月十七日 00:15」"],
		["澪", "七月十七日凌晨 00:15……为什么车票背面会记着钟楼守钟台的时刻？"]
	], func():
		rules.state.flags.noticedTicketTime = true
		rules.add_unique(rules.state.seen, "ticket-intact-0715")
		game.changed("记下了完好票角背面的时刻。"))

func ren() -> void:
	if rules.active_era() == "0717":
		ren_0717()
		return
	if rules.active_era() == "present" and "tower" not in rules.state.solved:
		ren_present_block()
		return
	if "station" not in rules.state.solved and rules.active_era() != "0716":
		ren_present_block()
		return
	if "station" not in rules.state.solved:
		if rules.has("ticket0716") and not rules.flag("ticketPunched"):
			punch_ticket()
		else:
			game.talk([
				["莲", "刚才那场大雨总算转小了，不过南边山坡刚滑过石块，石阶还很湿。"],
				["莲", "要出站去灯见街的话，请把 0716 专列的车票递给我验一下。还没取票的话，西边站房售票台的灯还亮着。"]
			], func():
				rules.state.flags.renMet = true
				game.changed())
		return
	if not rules.flag("promisedRen"):
		var after_note := "谢谢。我在站台等你们。"
		var later_note := "好，约定可以等。路上慢一点。"
		game.talk([["莲", "引灯能照见旧事，却不能替你定下该记住谁。如果见到栞，请替我带句话：我们已经不害怕天亮了。", [
			["我答应你。天亮后，我们一起回去。", func():
				rules.state.flags.promisedRen = true
				game.talk([["莲", after_note]],
					func(): game.changed("记下了和莲的约定。"))],
			["我想先找到姐姐，再作答。", func(): game.talk([["莲", later_note]])]
		]]])
	elif "tower" in rules.state.solved:
		game.talk([["莲", "钟又开始走了。南边的路已经通开，去渡灯桥见她吧。"]])
	elif not rules.flag("parcelTaken"):
		game.talk([["莲", "祭典前一晚，栞在保线小屋放下一个纸包。我记得上面打着红结，她说旧灯铺有人在等。"]])
	else:
		game.talk([["莲", "出站后沿主街走，凪婆婆就在西侧灯铺附近。北边是神社，东边是书库；被雾遮住路时，先看看手记。"]])

func nagi() -> void:
	if not rules.flag("nagiMet"):
		game.talk([
			["凪婆婆", "澪？引灯又亮了……栞小时候也提着它跑过这条街。你肯先帮我看看这盏破灯吗？", "worried"],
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
			["阿澄", "……咦？提着引灯进来的，是栞的妹妹吗？我是旧灯铺的裱纸匠阿澄，替凪婆婆裁了一辈子和纸。", "startled"],
			["阿澄", "祭典前夜，栞说有包防潮灯芯，暂搁在车站东边保线小屋的木箱上。她说晚些就送来，我便一直留着铺灯。"]
		], func():
			rules.state.flags.asumiMet = true
			game.changed("记下了阿澄等着的包裹。"))

func deliver_asumi() -> void:
	game.talk([
		["阿澄", "……真是栞寄来的防潮灯芯。连麻绳打结的手法都和她一模一样。那天谁都顾着送人上车，竟没能把它送到。", "worried"],
		["阿澄", "说起来，祭典前夜她来取防潮和纸时，还悄悄多向我要走了一盏没写名字的素白纸灯。"],
		["阿澄", "雾灯町的老规矩说，活人夜里忌提无名白灯，提了容易被雾认成迷路的魂……我劝她写上名字，她却只是笑。"],
		["阿澄", "她说——「往后要是有人在雾里找不到路，就靠这盏白灯认出渡灯桥。」"],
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
	if rules.in_fog_hunt():
		game.note("雾太厚了，井口什么也看不清。先在雾里找到大家。")
		return
	var cur_era := rules.active_era()
	var is_dry := cur_era == "0715"
	if rules.flag("rikuMissing"):
		if cur_era == "present":
			if not rules.flag("rikuFound"):
				game.dread_pulse(0.72, 1.35, 1.8, true)
				game.show_cg("wellDiscovery", func():
					game.talk([
						["澪", "这是陆的挂饰。他刚才还拿给我看，上面一点锈都没有。"],
						["纱夜", "……怎么可能？！陆刚才还举着相机跟我们说话，为什么他的东西会泡成这样……"],
						["葵", "一定是刚才雾里那道红白影子！不行，我想去北边月见神社看看那座怪谈的源头——"],
						["苍真", "带子一碰就散了，铜上的锈也擦不掉，像是在水里泡了很久。先别单独行动，要往神社走的话大家一起。"]
					], func():
						rules.state.flags.rikuFound = true
						rules.add_unique(rules.state.clues, "paradoxWell")
						game.changed("线索已记入手记 · 井里的铜挂饰")), true)
			else:
				game.note("井水没过了最低的一圈石砖。刚才挂饰就卡在那里的石缝里。")
		elif is_dry:
			game.dread_pulse(0.52, 1.1, 1.2, true)
			game.note("七月十五日干涸的枯井深不见底。井口干裂的红泥边缘新添了两道凌乱的拖拽刮痕，俯身朝幽黑的井底张望时，最深处仿佛沉沉压着什么静止不动的重物……")
		elif cur_era == "0716":
			game.note("暴雨灌满的石井水面翻涌着暗色涟漪，井水冷得发沉，隐约混着一丝说不清的铁锈味。")
		else:
			game.note("井水清澈见底，水面映着一轮冷月。")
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
				["凪婆婆", "暴雨夜里的绘马架邪性得很，千万别信雨里改过的词。祭典前几晚，栞还亲手擦过神社的旧绘马，林边小祠那边大概还留着那时候的东西。"],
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

func trigger_shrine_apparition() -> void:
	if rules.flag("shrineApparitionSeen"):
		return
	rules.state.flags.shrineApparitionSeen = true
	rules.add_unique(rules.state.seen, "shrine-apparition")
	game.dread_pulse(0.75, 1.35, 1.8, true)
	game.map.agitate_ghosts(1.0)
	game.map.dissolve_ghosts()
	game.map.play_vfx("ring", Vector2(19, 15), 1.4, Color(0.68, 0.88, 1.0, 0.85))
	game.hud.show_notice("雨雾里那道长发遮脸的红白身影抬起手，风里漏出半句低语：「……别往前走……」——灯火一晃，石阶上只剩冷雨。", 6.0)
	game.save()

func trigger_corridor_apparition() -> void:
	if rules.flag("corridorApparitionSeen"):
		return
	rules.state.flags.corridorApparitionSeen = true
	rules.add_unique(rules.state.seen, "corridor-apparition")
	game.dread_pulse(0.78, 1.35, 1.9, true)
	game.map.agitate_ghosts(1.0)
	game.map.dissolve_ghosts()
	game.map.play_vfx("ring", Vector2(9, 5), 1.35, Color(0.68, 0.88, 1.0, 0.85))
	game.hud.show_notice("走廊尽头的窗影里闪过一道没有影子的红白身影，耳边掠过极轻的一声「……快走……」，眨眼便不见了。", 6.0)
	game.save()

func tower_scratches() -> void:
	var fresh: bool = not rules.flag("heardShiori")
	game.dread_pulse(0.62, 1.2, 1.3, true)
	var lines := [
		["", "冰冷的哥特石壁内侧，密密麻麻刻着几道深到发白的抓痕，缝隙里还夹着几丝早已发暗的红白衣线。"],
		["", "引灯贴近石壁时，高塔风声里忽然夹进一阵断断续续、几乎被暴雨吞没的少女抽泣与呢喃——"],
		["", "「……外面锁上了……谁来开一下门……我不是不怕……我也想活下去……」"],
		["", "「……如果钟声停了，别替我守一辈子……等开了春，再一起坐一次慢车吧……」"],
		["", "风声骤然散去。石壁重归冰冷死寂，只有那几道深可见骨的抓痕，仍静静留在 23:59 的阴影里。"]
	]
	game.talk(lines, func():
		rules.state.flags.heardShiori = true
		rules.add_unique(rules.state.seen, "tower-scratches")
		game.changed("听完了风里残存的旧声。" if fresh else ""))

func office_window() -> void:
	if "office-window" in rules.state.seen and rules.flag("lampFound") and not rules.flag("uneaseWindow"):
		game.talk([
			["", "你把引灯凑近旧玻璃。反光里的手停了一下，像是比你慢了半拍。"],
			["澪", "（左边……我刚才是用这只手提着的吗？）"],
			["澪", "（难道是姐姐……小时候，我们也会这样挤在一扇窗前吗？）"]
		], func():
			rules.state.flags.uneaseWindow = true
			game.changed())
		return
	if rules.flag("uneaseWindow"):
		game.note("玻璃上只剩一团模糊的灯光。你抹去一点水气，外头的雨还在下。")
		return
	var cur_era := rules.active_era()
	var mark_seen := func() -> void:
		rules.add_unique(rules.state.seen, "office-window")
		game.changed()
	if cur_era == "present":
		game.dread_pulse(0.32, 0.75, 0.6, true)
		game.note("雾气在旧玻璃窗上凝出一层冷霜。窗外最东端立着低矮的保线小屋，莲守在南侧闸门旁——可玻璃反光里，你身后似乎还多出一只提着素白纸灯的手，回头看时却空无一物。", mark_seen)
	elif cur_era == "0716":
		game.note("暴雨初歇后的细雨斜斜飘在旧窗上。站台东端的保线小屋亮着微弱的灯，莲在雨丝里握着检票钳，望向迟迟未发的铁轨。", mark_seen)
	elif cur_era == "0712":
		game.note("七月十二日的夜色清透如洗。窗外没有雨，站台铁灯下飘过几片早落的晚樱花瓣，远山轮廓安静得像一幅旧画。", mark_seen)
	else:
		game.note("从旧窗望出去，站台最东端立着保线小屋。莲正在暖灯下清点祭典专列的备用信号灯。", mark_seen)

func cls_mio_desk(object: Dictionary) -> void:
	if "cls-mio-desk" in rules.state.seen and not rules.flag("uneaseDesk"):
		game.dread_pulse(0.38, 0.85, 0.75, true)
		game.note("你在桌前停了一会儿，下意识伸手去摸桌肚里侧——指尖却习惯性地探向了左边，在空荡荡的木板壁上轻轻顿了一下。", func():
			rules.state.flags.uneaseDesk = true
			game.changed())
		return
	var cur_era := rules.active_era()
	var text: String = str(object.get("sceneText", "靠门这排旧课桌的桌角刻着小小的「澪」字，桌面右侧留着端正的铅笔槽印。"))
	if object.has("eraText") and object.eraText.has(cur_era):
		text = str(object.eraText[cur_era])
	game.note(text, func():
		rules.state.flags.checkedClassroom = true
		rules.add_unique(rules.state.seen, "cls-mio-desk")
		game.changed())

func shrine_hokora() -> void:
	var cur_era := rules.active_era()
	var unlocking_0712 := rules.flag("lantern") and "0712" not in rules.available_eras()
	if unlocking_0712:
		game.talk([
			["", "小祠的注连绳换过许多次，木门上的雨痕一年比一年深。供台上摆着一只像刚被谁放下的空碟，碟底却压着一角发脆的旧纸。"],
			["", "一枚干樱花瓣夹在旧历残页里。正面写着「七月十二日」，背面记着：「初夏月夜，风静。小祠前的新绘马已挂好。」"],
			["", "指尖触到干枯樱瓣的瞬间，怀里的引灯发出清脆的玻璃泛音，灯芯浮现出一道清冷如月光的第四道刻度。"],
			["澪", "七月十二日……那时候雨还没下。姐姐这么早就来过这里了？"]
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
	var text := "记录柜底层嵌着一座青铜镜匣暗锁，柜旁贴着旧校档案索引。\n入口左手边的长柜台，左端保存邮局转交簿，右端是借灯簿，柜台后方的抽屉收着旧闸报告。东侧第一排阅览桌放着值日手记，最后一排留着旧录音机。"
	if cur_era == "present":
		text += "\n最上排的借阅插袋空了一格，木槽边缘卡着半片早已干枯的樱花瓣。"
	elif cur_era == "0716":
		text += "\n暴雨拍打着高窗，索引牌上的「十三刻忌」一栏被人用铅笔重重划去，像是刻意不想让后来人查到。"
	game.note(text, func():
		rules.add_unique(rules.state.seen, "archive-index")
		game.changed())

func recorder_present() -> void:
	game.score.play_sfx("static")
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
		["纱夜", "澪，你的伞在我书包旁边。早上看天还好，我差点忘了还你。"],
		["澪", "你拿着吧。回家那段路不是还没修好吗？下雨不好走。"],
		["纱夜", "那就一块儿走。还有，我妈多做了一个饭团，你放学又没吃东西吧？"],
		["澪", "被你发现了。明天我把饭盒洗好带回来。"],
		["纱夜", "不用急。对了，葵贴的那张地图……是你以前住的地方吧？"],
		["澪", "嗯，雾灯町。搬来这边以前，我和姐姐住在那里。"],
		["纱夜", "你以前说起姐姐的时候，总记得她会给你留一盏灯。别的事倒很少讲。"],
		["澪", "很多都想不起来了。连那盏灯是什么样子，有时候也分不清是记得，还是自己想出来的。"],
		["纱夜", "如果看地图也让你不舒服，我就跟葵说换个地方。"],
		["澪", "没关系。你坐过来一起吃吧，饭团要散了。"]
	], func(): finish_classmate_talk("proTalkedSaya", "pro-saya"))

func pro_aoi() -> void:
	game.talk([
		["葵", "澪，你来得正好！我站椅子上贴照片，让值日老师看见了。他问我是不是又在练什么怪仪式。"],
		["澪", "那你怎么说？"],
		["葵", "我说是地理作业。他让我下周交一份。完了，你待会儿得帮我想个题目。"],
		["澪", "就写山线电车沿途的村镇？照片已经拍了一半了。"],
		["葵", "好主意。等等，你真的会帮我写吧？"],
		["澪", "我只答应帮你想题目。"],
		["葵", "那今晚请你喝饮料，再加一页怎么样？"],
		["澪", "先把椅子放回去，值日老师又来了。"]
	], func(): finish_classmate_talk("proTalkedAoi", "pro-aoi"))

func pro_riku() -> void:
	game.talk([
		["陆", "对着镜头说一句放假快乐！我想给社团剪个片头，结果苍真刚才对着镜头念了一遍值日表。"],
		["澪", "后面那张桌子还没擦。你要不要拍个前后对比？"],
		["陆", "好吧，听出来了。镜头替我拿一下，擦完再拍。"],
		["澪", "这台还是你上次修的那台？"],
		["陆", "对，换了电池就能录很久。旧机器用顺手了，声音也挺好听。"],
		["澪", "你先录一下开机声，我怕回头又被你剪成奇怪的片头。"],
		["陆", "上回那个笑声真不是我加的，是葵在镜头外吃薯片。"]
	], func(): finish_classmate_talk("proTalkedRiku", "pro-riku"))

func pro_soma() -> void:
	game.talk([
		["苍真", "你借我的书在桌上。夹在里面那张纸我没动，像是你画到一半的。"],
		["澪", "原来夹在那儿。我还以为给当废纸扔了。"],
		["苍真", "我替你夹在原来那一页了。窗户也别急着关，陆的抹布还在外头晾着。"],
		["澪", "这本还借我几天吧。看到最后一章了。"],
		["苍真", "没关系。地图也是我借来的，我得把它完整带回去。"],
		["澪", "你已经在担心葵往上画东西了？"],
		["苍真", "她拿着红笔过来的时候，我就把原图收起来了。墙上那张是复印件。"]
	], func(): finish_classmate_talk("proTalkedSoma", "pro-soma"))

func finish_classmate_talk(flag_key: String, action: String) -> void:
	var first_talk := not rules.flag(flag_key)
	rules.state.flags[flag_key] = true
	rules.add_unique(rules.state.seen, action)
	game.changed()
	# Both routes share the first classroom conversation. The portrait beat
	# must finish before the group agreement if Saya was approached last.
	# Never display a placeholder or block progression while art is pending.
	if action == "pro-saya" and first_talk and "cg-prologueSaya" not in rules.state.seen and game.has_cg_art("prologueSaya"):
		game.show_cg("prologueSaya", func():
			game.hud.close()
			finish_classmate_sequence())
		return
	finish_classmate_sequence()

func finish_classmate_sequence() -> void:
	if not rules.flag("proAgreed") and rules.classmates_to_talk_to().is_empty():
		pro_board()

func pro_board() -> void:
	if rules.linear_active() and not rules.flag("proAgreed") and rules.classmates_to_talk_to().is_empty():
		game.linear_preview.classroom_agreement()
		return
	if rules.flag("proAgreed"):
		game.note("布告栏上贴着雾灯町的旧手绘地图与末班车时刻表。大家都已经在收拾书包了，从右下方的教室门出发吧。")
		return
	if not rules.classmates_to_talk_to().is_empty():
		game.note("布告栏上贴着雾灯町的旧手绘地图和末班车时刻表。\n" + rules.objective())
		return
	game.talk([
		["", "大家围到后墙的布告栏前。葵用红笔在旧地图上圈出了雾灯站，还在旁边贴了一张末班车时刻表。"],
		["纱夜", "澪以前住在这里。她和姐姐小时候的事，有些已经记不清了，大家别一路追着问。"],
		["葵", "啊……那你想去吗？我们也可以改天再说。"],
		["澪", "从我记得的那时候起，就再也没回去过。我想看看那里的路和房子，也许会想起一点。"],
		["葵", "怎么样澪，心动了吧！陆带 DV，苍真当向导，纱夜陪着你，今晚咱们五个人一起搭末班车去雾灯町探险，天亮前搭始发车回来！"],
		["纱夜", "只要大家都紧跟着不走散，就当是暑假前最后一次试胆大会吧。澪，你愿意一起去吗？"],
		["澪", "好啊，我也去。先说好，要是有人想回来，大家就一起回来。"]
	], func():
		game.show_cg("prologueClassroom", func():
			rules.state.flags.proAgreed = true
			rules.add_unique(rules.state.seen, "pro-board")
			game.changed()
			game.note("五个人在橘红色的夕阳下击掌约好，晚上在山线站台集合，搭末班车去雾灯町。")))

func leave_classroom() -> void:
	if not rules.flag("proAgreed"):
		if rules.classmates_to_talk_to().is_empty():
			pro_board()
		else:
			game.note(rules.objective())
		return
	if rules.linear_active():
		StoryRules.MioRoom.enter(game)
	else:
		game.change_zone("prologue-train")

func trn_saya() -> void:
	game.talk([
		["纱夜", "山里的夜风真凉呀……澪，你的手好冰，怎么还微微发抖？"],
		["澪", "我坐过来一点。下车后我们也走在一起吧。"],
		["纱夜", "嗯。有你在，我就没那么怕了。"],
		["澪", "其实我也有点紧张。窗外这些山，完全认不出来。"],
		["纱夜", "认不出来也没关系。我们先看看，想回来就一起回来。"],
		["澪", "那下车以后，你别又只顾着看葵的手机。"],
		["纱夜", "知道了。你书包带勾到我袖子了，我先解开。"]
	], func():
		rules.state.flags.trnTalkedSaya = true
		rules.add_unique(rules.state.seen, "trn-saya")
		game.changed())

func trn_riku() -> void:
	game.talk([
		["陆", "开机测试，录上了！整节复古车厢就剩咱们五个，这氛围简直满分！"],
		["陆", "帖子说进雾以后表会停。我先把表拍进去，中间一直录，到站再看过了多久。"],
		["", "他晃了晃挂在脖颈上的老式 DV 相机，金属挂饰在昏黄顶灯下叮当轻响。"]
	], func():
		rules.state.flags.trnTalkedRiku = true
		rules.add_unique(rules.state.seen, "trn-riku")
		game.changed())

func trn_aoi() -> void:
	game.talk([
		["葵", "快看窗外！！雾气一下子压下来了，连山影都看不见了！"],
		["葵", "手机也没信号了。我原先还想第一个下车。现在想想，要是隔着雾听得见你们叫我，怎么走也找不到你们，那怎么办？"]
	], func():
		rules.state.flags.trnTalkedAoi = true
		rules.add_unique(rules.state.seen, "trn-aoi")
		game.changed())

func trn_soma() -> void:
	game.talk([
		["苍真", "进雾前还能看见山下的公路，现在没有能对时间的地方了。就算表停了，我们也得等出去才知道外面过了多久。"],
		["澪", "万一里面只过了一分钟，外面已经天亮了呢？"],
		["苍真", "那就先记住我们是什么时候进去的。下车以后大家别走散。"]
	], func():
		rules.state.flags.trnTalkedSoma = true
		rules.add_unique(rules.state.seen, "trn-soma")
		game.changed())

func go_station_from_train() -> void:
	var on_line := func(index: int) -> void:
		match index:
			3:
				game.score.train_muffled = true
				game.score.play_sfx("train_tunnel")
				game.dread_pulse(0.45, 1.0, 1.4, false)
			6:
				game.score.play_sfx("static", -7.0)
	game.talk([
		["葵", "帖子管这叫「时之茧」。真有一层壳把我们裹在里头的话，还能出去吗？", "worried"],
		["纱夜", "小时候我养过蚕。结了茧以后，我天天看，都像没动过。后来有天我去看，茧上已经开了个小口。原来里面一直有东西在长大。"],
		["苍真", "要知道壳里面过了多久，得等出去以后跟外面的钟对一对。"],
		["", "头顶的灯闪了两下。再望向窗外，刚才还看得见的树影已经全淹在雾里。车轮声也停了。"],
		["苍真", "等等……我的表停在 23:59 不走了！", "startled"],
		["葵", "我手机时间也卡在 23:59 了！快看前面，车门外有昏黄的灯光——", "startled"],
		["", "刺耳的电流声后，车厢老旧广播里幽幽响起一个失真的女声：\n「下一站，雾灯站。请各位乘客，不要遗落自己的名字。」"]
	], func():
		game.show_cg("prologueTrain", func():
			rules.state.flags.prologueDone = true
			game.change_zone("station")
			game.talk([
				["", "车门嘶声滑开，干冷死寂的灰雾瞬间灌满胸腔。还没等你们回头，末班电车便无声无息地滑进黑雾深处，连一盏尾灯都没留下。"],
				["陆", "喂、喂！电车怎么不开灯就走了？！四周全是雾，大家先到站房棚下凑一凑，别走散了！"],
				["纱夜", "南边检票口站着个穿旧制服的人……他一直在看这边，大家先别乱跑。"],
				["", "铁架钟停在 23:59。干冷的灰雾锁着空荡荡的站台，西边的站房还亮着灯。"]
			], func(): game.hud.show_notice(rules.objective(), 6.5))), on_line)

func play_station_0716_uncanny() -> void:
	rules.add_unique(rules.state.seen, "station-0716-uncanny")
	game.save()
	game.talk([
		["", "推门回到站台时，空气里不知何时飘起了细密冰凉的雨丝。石板地面湿漉漉的，像是刚下过一场暴雨。"],
		["葵", "咦……刚进屋那会儿外面明明只有干雾，怎么出来倒飘起细雨了？"],
		["纱夜", "檐下还有一点干的地方。澪，先过来，袖口都湿了。"]
	], func(): game.changed())

func go_school_broadcast() -> void:
	var era := rules.active_era()
	if era != "0712":
		if rules.flag("somaMissing") and not rules.flag("somaBroadcastHeard"):
			play_soma_pa_scare()
			return
		game.dread_pulse(0.42, 0.9, 0.8, true)
		if era == "0715":
			game.note("门外钉着两根木条。木条切口还是白的，门下散着一点新落的木屑。")
		elif era == "0716":
			game.note("门外钉着两根木条。门缝上多了一张刚贴好的封条：「七月十六日 · 台风警戒」。")
		else:
			game.note("两根木条从走廊这面斜钉在门框上。纸封的边已经卷了起来，印章旁还看得清「七月十六日 · 台风警戒」。")
		return
	game.change_zone("school-broadcast")

func st_saya() -> void:
	if rules.active_era() == "0716":
		game.talk([
			["纱夜", "你看，灯纸沾到雨了。往我这边挪一点，屋檐还能挡住。"],
			["纱夜", "大家的书包都在，我替你看着。等你弄清楚路，我们再一起走。"]
		], func():
			rules.add_unique(rules.state.seen, "st-saya")
			game.changed())
	elif not rules.flag("lantern"):
		game.talk([
			["纱夜", "澪，站台上的雾好冷……末班电车连灯都不开就开走了，南边闸门又被那个站务员死死拦着。", "worried"],
			["纱夜", "西边站房和东边小屋好像都能进，我们先找盏灯暖和一下吧。"]
		], func():
			rules.add_unique(rules.state.seen, "st-saya")
			game.changed())
	else:
		game.talk([
			["纱夜", "你手里这盏纸灯的光好暖和……可现世这边的站务员还是不肯开门，不知道有没有别的办法。"]
		], func():
			rules.add_unique(rules.state.seen, "st-saya")
			game.changed())

func st_riku() -> void:
	if rules.active_era() == "0716":
		game.talk([
			["陆", "镜头上全是小水珠。我先擦一下，你们别等我开机才往前走。"],
			["陆", "下边好像能看见街灯。等过了闸门，我再把这一段接上。"]
		], func():
			rules.add_unique(rules.state.seen, "st-riku")
			game.changed())
	else:
		game.talk([
			["陆", "镜头特写——停死在 23:59 的老铁钟！这素材剪进灵异合集绝对爆火！"],
			["陆", "看，我昨天刚换的铜挂饰，跟我的相机还挺配吧？等进了村，先看看还有什么能拍的。"]
		], func():
			rules.add_unique(rules.state.seen, "st-riku")
			game.changed())

func st_aoi() -> void:
	if rules.active_era() == "0716":
		game.talk([
			["葵", "长椅那边刚才是不是有人？红白两种颜色，晃了一下就没了。"],
			["葵", "我把手机亮度开高了也看不清。澪，你提灯照一下，我就站这儿。"]
		], func():
			rules.add_unique(rules.state.seen, "st-aoi")
			game.changed())
	else:
		game.talk([
			["葵", "那个穿旧制服的站务员好凶啊，一口咬定下面塌方不让我们进村……"],
			["葵", "不过刚才一瞬间你看见没？西边候车长椅那边，好像闪过一道穿红白衣服的影子！"]
		], func():
			rules.add_unique(rules.state.seen, "st-aoi")
			game.changed())

func st_soma() -> void:
	if rules.active_era() == "0716":
		game.talk([
			["苍真", "检票口那个人现在肯收票了。刚才问路时，他只让我们离开。"],
			["苍真", "我去问问下山的路。你们先在檐下等，石阶看着有点滑。"]
		], func():
			rules.add_unique(rules.state.seen, "st-soma")
			game.changed())
	else:
		game.talk([
			["苍真", "南边的闸门锁着，站务员也不肯通融。旁边贴着一张旧时刻表，日期停在七月十六日。"],
			["苍真", "站台上没见着别的乘客。先去站房和东边保线小屋找找有没有能用的东西吧。"]
		], func():
			rules.add_unique(rules.state.seen, "st-soma")
			game.changed())

func check_fog_rollcall(hunt_flag: String, rollcall_flag: String, clear_lines: Array, after_clear := Callable()) -> void:
	var left := rules.fog_remaining()
	if not left.is_empty():
		game.changed()
		return
	rules.state.flags[hunt_flag] = false
	rules.state.flags[rollcall_flag] = true
	rules.state.erase("fog_time")
	rules.state.erase("fog_origin")
	game.map.set_fog_hunt(false, game.instant_cinematics())
	if rules.linear_active():
		game.linear_preview.finish_fog()
		return
	game.changed()
	game.talk(clear_lines, func():
		game.changed()
		if after_clear.is_valid():
			after_clear.call())

func begin_fog_search(hunt_flag: String, event_id: String) -> void:
	rules.state.flags[hunt_flag] = true
	rules.state.fog_origin = rules.state.player.duplicate()
	rules.reset_fog_search()
	rules.add_unique(rules.state.seen, event_id)
	game.map.set_fog_hunt(true, game.instant_cinematics())
	game.changed()

func town_saya() -> void:
	if rules.flag("fogTownRiku"):
		var fresh := not rules.flag("fogFoundSaya1")
		game.talk([
			["纱夜", "澪？！是你吗……太好了！雾怎么一下子全压下来了，我连街对面的屋檐都看不见……" if fresh else "我紧跟着你，我们先去雾里找葵和苍真吧……"],
			["澪", "别慌，跟着引灯的光走。我们把其他人都找齐。"]
		], func():
			rules.state.flags.fogFoundSaya1 = true
			rules.add_unique(rules.state.seen, "town-saya-fog")
			check_fog_rollcall("fogTownRiku", "rikuRollcallDone", [
				["", "把所有人找到的瞬间，压在街巷里的浓雾终于缓缓向两侧退开，湿冷的雨声重新清晰起来。"],
				["纱夜", "呼……总算能看见路了。苍真、葵、澪都在……"],
				["葵", "等等——陆呢？！刚才雾压下来的时候，我明明还听见他在石井那边喊了一声！"],
				["苍真", "周围没人应声。大家先别散开，回石井那边再仔细找找有没有他留下的东西。"]
			]))
		return
	if rules.flag("rikuFound"):
		game.talk([
			["纱夜", "陆刚才还举着相机跟我们说话。你确定是他的挂饰吗？"],
			["纱夜", "澪，我好怕……我们快点往北边神社去找大家汇合吧，千万别再丢下任何人了。"]
		], func():
			rules.add_unique(rules.state.seen, "town-saya")
			game.changed())
	elif rules.flag("rikuMissing"):
		game.talk([
			["纱夜", "陆怎么会一下子就不见了……井边好像有股很怪的气味，澪，你要不要去看看？"]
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
	if rules.flag("fogTownRiku"):
		var fresh := not rules.flag("fogFoundAoi1")
		game.talk([
			["葵", "哇啊——吓死我了，是澪啊！这雾邪门死了，刚才差点撞到墙上！陆和纱夜在哪儿？" if fresh else "快把大家都找齐吧，这雾里感觉背后一直有人盯着……"],
			["澪", "先跟紧灯光，我去把剩下的人叫过来。"]
		], func():
			rules.state.flags.fogFoundAoi1 = true
			rules.add_unique(rules.state.seen, "town-aoi-fog")
			check_fog_rollcall("fogTownRiku", "rikuRollcallDone", [
				["", "把所有人找到的瞬间，压在街巷里的浓雾终于缓缓向两侧退开，湿冷的雨声重新清晰起来。"],
				["纱夜", "呼……总算能看见路了。苍真、葵、澪都在……"],
				["葵", "等等——陆呢？！刚才雾压下来的时候，我明明还听见他在石井那边喊了一声！"],
				["苍真", "周围没人应声。大家先别散开，回石井那边再仔细找找有没有他留下的东西。"]
			]))
		return
	if rules.flag("rikuFound"):
		game.talk([
			["葵", "开什么玩笑……陆只是去拍一口井怎么就不见了？！一定是那道红白巫女的影子干的！"],
			["葵", "不行，我得去北边月见神社看看那座怪谈的源头——澪，待会儿神社见！"]
		], func():
			rules.add_unique(rules.state.seen, "town-aoi")
			game.changed())
	elif rules.flag("rikuMissing"):
		game.talk([
			["葵", "喂，陆该不会真出事了吧……咱们再去石井那边看看！"]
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
	if rules.flag("fogTownRiku"):
		var fresh := not rules.flag("fogFoundSoma1")
		game.talk([
			["苍真", "澪，你手里有灯就好。这阵雾来得太突然了，出口那边完全看不见路——先确认大家都在不在。" if fresh else "我在石板路边等你，先把其他人都叫上。"],
			["澪", "嗯，我这就去找剩下的人。"]
		], func():
			rules.state.flags.fogFoundSoma1 = true
			rules.add_unique(rules.state.seen, "town-soma-fog")
			check_fog_rollcall("fogTownRiku", "rikuRollcallDone", [
				["", "把所有人找到的瞬间，压在街巷里的浓雾终于缓缓向两侧退开，湿冷的雨声重新清晰起来。"],
				["纱夜", "呼……总算能看见路了。苍真、葵、澪都在……"],
				["葵", "等等——陆呢？！刚才雾压下来的时候，我明明还听见他在石井那边喊了一声！"],
				["苍真", "周围没人应声。大家先别散开，回石井那边再仔细找找有没有他留下的东西。"]
			]))
		return
	if rules.flag("rikuFound"):
		game.talk([
			["苍真", "带子一碰就散了。铜上的锈也擦不掉，像是在水里泡了很久。"],
			["苍真", "可陆刚才还戴着它。光看这块铜，我说不准它是什么时候掉进去的。", "worried"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma")
			game.changed())
	elif rules.flag("rikuMissing"):
		game.talk([
			["苍真", "陆最后站的地方就是那口石井。周围没有走远的脚印。"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma")
			game.changed())
	else:
		game.talk([
			["苍真", "南边两条巷子都被石头堵死了。苔都长到石缝里了，看样子堵了挺久。"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma")
			game.changed())

func town_riku() -> void:
	if not rules.flag("waterDrawn"):
		game.talk([
			["陆", "澪，你来看看。我刚把相机对着井口，画面一下子全是雪花。换个方向又好了。"],
			["陆", "你要是得用这口井打水，可得小心点别滑下去。我先在附近转转，顺便拍拍东边那几间老屋子的窗缝！"]
		], func():
			rules.add_unique(rules.state.seen, "town-riku")
			game.changed())
		return
	game.dread_pulse(0.76, 1.35, 2.0, true)
	var intro_lines := [
		["陆", "喂、澪，你总算回井边了！你快看我刚才在东屋窗缝里拍到的那张老照片回放——"],
		["陆", "背面写了两个名字。你看看，这张和长椅上那张，好像是同一天拍的。", "worried"]
	]
	game.talk(intro_lines, func():
		game.show_cg("rikuDvGlitch", func():
			game.talk([
				["", "引灯忽然暗了下去。浓雾里晃过一道红白身影，隔着雨幕喊了一声：「快走！」"]
			], func():
				game.flash_blackout(0.75, func():
					rules.state.flags.rikuMissing = true
					begin_fog_search("fogTownRiku", "town-riku-vanished"), func():
					game.talk([
						["", "眼前一黑再睁开时，厚得化不开的冷雾已从四周猛压下来，吞没了整条灯见街。灯火只能勉强照亮身前三步远。"],
						["澪", "纱夜？再叫我一声。"]
					], func():
						game.hud.show_notice(rules.objective(), 6.5))))))

func shrine_saya() -> void:
	game.talk([
		["纱夜", "神社里的风好冷……石狐的眼睛像一直在跟着我们转一样。葵刚跑去北边拜殿和灯台那边拍视频了，澪，你一定要小心啊。"]
	], func():
		rules.add_unique(rules.state.seen, "shrine-saya")
		game.changed())

func shrine_soma() -> void:
	game.talk([
		["苍真", "绘马上有几笔盖在原来的字上，颜色也深一些。林边小祠门口好像也挂过一块。"]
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
		["葵", "澪、澪！！你终于过来了！我刚才举着手机拍到那道红白巫女了——你快看这段录像！！"],
		["葵", "她在摆手。你听，这里好像说了句『快走』，后面就全是雨声了。"]
	]
	var flee_lines := [
		["葵", "我不拍了！！这地方太邪门了，陆已经不见了……我要下山回灯见街南边找路出去！"],
		["纱夜", "葵、等一下！雨这么大你别一个人跑——"],
		["苍真", "我去追她，别让她落单。澪，你看完神社这边就立刻回灯见街南侧汇合！"],
		["", "葵转身冲下湿滑的石阶，纱夜和苍真急忙提着伞追进了山雾里。"]
	]
	game.talk(intro_lines, func():
		game.show_cg("aoiWarningVideo", func():
			game.talk(flee_lines, func():
				rules.state.flags.aoiFledToTown = true
				rules.add_unique(rules.state.seen, "shrine-aoi-fled")
				game.changed("葵、纱夜和苍真都折回了灯见街南侧。"))))

func town_aoi_ch3() -> void:
	game.dread_pulse(0.80, 1.4, 2.2, true)
	game.talk([
		["葵", "澪！你总算下山了……南边这条石巷被石头堵死了，可我刚才总觉得石堆后面有风透出来，是不是能翻过去……"],
		["澪", "葵，石头上面都是湿苔，别靠太近。我们等苍真和纱夜一起商量。"],
		["", "轰隆——一道闷雷在山谷正上方炸开，街灯与手中的引灯同时剧烈闪烁了一下——"]
	], func():
		game.flash_blackout(0.75, func():
			rules.state.flags.aoiMissing = true
			begin_fog_search("fogTownAoi", "town-aoi-vanished"), func():
			game.talk([
				["", "沉重的冷雾再次像潮水般灌满灯见街，南巷口瞬间被白雾封死。刚才还站在落石前的葵没了声音。"],
				["澪", "葵？……南边有人拍墙。纱夜，是你吗？"]
			], func():
				game.hud.show_notice(rules.objective(), 6.5))))

func town_saya_ch3() -> void:
	if rules.flag("fogTownAoi"):
		var fresh := not rules.flag("fogFoundSaya2")
		game.talk([
			["纱夜", "澪！我听见雷声就什么都看不见了……刚才葵明明就在南巷石头那边，她有和你在一起吗？" if fresh else "我们快去找苍真，千万别再走散了……"],
			["澪", "我还没见着她。先去把苍真找过来。", "worried"]
		], func():
			rules.state.flags.fogFoundSaya2 = true
			rules.add_unique(rules.state.seen, "town-saya-fog2")
			check_fog_rollcall("fogTownAoi", "aoiRollcallDone", [
				["", "浓雾从南巷石板路上慢慢退开，雨点重新敲打在布满青苔的落石堆上。"],
				["苍真", "我和纱夜都在这儿……葵呢？"],
				["纱夜", "她刚才一直站在南巷口那堆落石旁边！怎么一转眼又少了一个人……"],
				["", "纱夜颤抖着朝南巷塌方巨石望去。石堆最底下的缝隙里，似乎隐约透出一点微弱的冷光。"]
			]))
		return
	if rules.flag("aoiFound"):
		game.talk([
			["纱夜", "那真是葵的手机？她早上还用它给我拍过照……陆、葵，一个接一个全都没了……"],
			["纱夜", "苍真说东边旧校书库连着旧校舍，可能有当年的记录。澪，我们快跟他一起去吧，我不敢待在街上了。"]
		], func():
			rules.add_unique(rules.state.seen, "town-saya-ch3")
			game.changed())
	elif rules.flag("aoiMissing"):
		game.talk([
			["纱夜", "澪，你快看南巷那堆落石底下……是不是有什么东西在亮？"]
		], func():
			rules.add_unique(rules.state.seen, "town-saya-ch3")
			game.changed())
	else:
		game.talk([
			["纱夜", "葵跑得好急，停在前面南巷口就不肯走了……澪，你去劝劝她别乱钻石头缝吧。"]
		], func():
			rules.add_unique(rules.state.seen, "town-saya-ch3")
			game.changed())

func town_soma_ch3() -> void:
	if rules.flag("fogTownAoi"):
		var fresh := not rules.flag("fogFoundSoma2")
		game.talk([
			["苍真", "又是这种瞬间把路封死的浓雾……澪，纱夜和葵呢？" if fresh else "先跟紧，我跟你一起去找纱夜。"],
			["澪", "我刚沿着南边一路喊过来，先把大家凑齐再找葵。"]
		], func():
			rules.state.flags.fogFoundSoma2 = true
			rules.add_unique(rules.state.seen, "town-soma-fog2")
			check_fog_rollcall("fogTownAoi", "aoiRollcallDone", [
				["", "浓雾从南巷石板路上慢慢退开，雨点重新敲打在布满青苔的落石堆上。"],
				["苍真", "我和纱夜都在这儿……葵呢？"],
				["纱夜", "她刚才一直站在南巷口那堆落石旁边！怎么一转眼又少了一个人……"],
				["", "纱夜颤抖着朝南巷塌方巨石望去。石堆最底下的缝隙里，似乎隐约透出一点微弱的冷光。"]
			]))
		return
	if rules.flag("aoiFound"):
		game.talk([
			["苍真", "葵的发带卡在石头底下，缝那么窄，手都伸不进去。"],
			["苍真", "东边旧校书库和废弃校舍里也许有当年的塌方记录。我们过去看看，先弄清楚那条巷子是什么时候堵上的。"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma-ch3")
			game.changed())
	elif rules.flag("aoiMissing"):
		game.talk([
			["苍真", "落石堆最底下好像有光。去看看是不是葵掉的东西。"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma-ch3")
			game.changed())
	else:
		game.talk([
			["苍真", "葵就在前面南巷的落石堆边。她吓坏了，我们得先把她安抚下来。"]
		], func():
			rules.add_unique(rules.state.seen, "town-soma-ch3")
			game.changed())

func sw_rockslide(object: Dictionary) -> void:
	if rules.in_fog_hunt():
		game.note("浓雾盖住了落石堆。先在雾里找到大家。")
		return
	var cur_era := rules.active_era()
	if rules.flag("aoiMissing") and cur_era == "present":
		if not rules.flag("aoiFound"):
			game.dread_pulse(0.78, 1.4, 2.0, true)
			game.talk([
				["", "南巷的落石上长满了青苔。你蹲下来，才看见最底下的石缝里透出一点蓝光。"],
				["", "指尖颤抖着拨开冰冷的石缝——那是葵发间系着的明黄色缎带，以及她屏幕蛛网般碎裂、仍在微弱发光的智能手机。"],
				["", "碎裂的屏幕正停在未发送的语音备忘录界面。按下播放键，电流杂音中爆出山石倾泻的轰鸣，夹杂着葵戛然而止的尖叫：\n「不要推我——为什么雨突然——！」"],
				["澪", "葵？你在里面吗？"],
				["纱夜", "那……那真是葵的发带和手机？！她早上还用这台手机给我拍过照……怎么会被压在长满青苔的石头最底下……"],
				["苍真", "石缝这么窄，外头绝不可能塞进去。先别慌——东边旧校书库连着旧校舍，我们去那里查查当年的塌方和封村记录。"]
			], func():
				rules.state.flags.aoiFound = true
				rules.add_unique(rules.state.clues, "paradoxRockslide")
				rules.add_unique(rules.state.seen, "sw-rockslide")
				game.changed("线索已记入手记 · 落石下的手机")
				game.show_cg("rockslideRibbon", Callable(), true))
		else:
			game.note("手机压在石头底下。你贴近石缝听了片刻，里面只有水声。")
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
		["澪", "这是姐姐小时候穿的衣服吗？袖子比我想的还要长。"]
	], func():
		rules.add_unique(rules.state.clues, "shrineRobe")
		rules.add_unique(rules.state.seen, "sh-miko-stand")
		game.changed("线索已记入手记 · 绣着「栞」字的备用巫女服" if fresh else ""))

func inf_records() -> void:
	var fresh: bool = "twinMedical" not in rules.state.clues
	game.dread_pulse(0.62, 1.25, 1.4, true)
	game.talk([
		["", "七年前的体检登记簿里，栞和澪的照片贴在同一页。两张表的身高只差半厘米。长女一栏记着惯用左手，左腕有一处旧伤。"]
	], func():
		rules.add_unique(rules.state.clues, "twinMedical")
		rules.add_unique(rules.state.seen, "inf-records")
		game.changed("线索已记入手记 · 双子体检登记簿" if fresh else "")
		game.map.play_vfx("sparkle", Vector2(game.from), 1.15))

func inf_medcab() -> void:
	if rules.flag("tookScissors"):
		game.note("玻璃药柜下层的托盘空了一格。清单上那把医用长剪已经找不到了。")
		return
	game.dread_pulse(0.45, 0.95, 0.9, true)
	game.talk([
		["", "药柜上层还有旧药瓶和绷带。下层托盘空了一格，旁边的清单上写着「医用长剪 ×1」。"]
	], func():
		rules.state.flags.tookScissors = true
		rules.add_unique(rules.state.seen, "inf-medcab")
		game.changed())

func cor_saya() -> void:
	if rules.flag("fogCorridorSoma"):
		game.talk([
			["纱夜", "澪？！灯一下全炸了，走廊里全是雾，我摸着墙退到这头才敢停下来……苍真呢？他有没有跟你走在一起？", "startled"],
			["澪", "我刚才还在广播室门口跟他说话。先把灯举高一点，等雾散了我们一起喊他。"]
		], func():
			rules.state.flags.fogFoundSaya3 = true
			rules.add_unique(rules.state.seen, "cor-saya-fog")
			check_fog_rollcall("fogCorridorSoma", "somaRollcallDone", [
				["", "长廊里的浓雾渐渐散开，高窗外冰冷的夜雨重新照亮空荡荡的木地板。"],
				["纱夜", "……苍真不见了。整个走廊里，只剩下我们两个了……"]
			], func():
				play_soma_pa_scare()))
		return
	if rules.flag("somaFound"):
		game.talk([
			["纱夜", "连苍真也……明明走廊里的广播线早就被剪断了，刚才喇叭里怎么会传出苍真拍门求救的声音……"],
			["纱夜", "澪，我们快回书库把那几页记录凑齐、早点离开这栋校舍吧……"]
		], func():
			rules.add_unique(rules.state.seen, "cor-saya")
			game.changed())
	elif rules.flag("somaMissing"):
		game.talk([
			["纱夜", "刚才喇叭里的声音绝对是苍真……可广播室的门从外面钉得死死的，他怎么会跑到里面去的？"]
		], func():
			rules.add_unique(rules.state.seen, "cor-saya")
			game.changed())
	else:
		game.talk([
			["纱夜", "废弃校舍里又冷又暗……苍真正在东头检查那扇被木条钉死的广播室大门。澪，你先进 1年A班和保健室看看有没有当年的记录，我就在走廊等你。"]
		], func():
			rules.add_unique(rules.state.seen, "cor-saya")
			game.changed())

func cor_soma() -> void:
	if not rules.flag("checkedClassroom") or "twinMedical" not in rules.state.clues:
		game.talk([
			["苍真", "广播室的木条是从走廊这面钉上去的。封条上写着台风警戒，锁也锈住了。"],
			["苍真", "我想再看看门框。往回走那两间是 1年A班和保健室，两边都翻完之后再来找我对一下记录。"]
		], func():
			rules.add_unique(rules.state.seen, "cor-soma")
			game.changed())
		return
	game.dread_pulse(0.86, 1.5, 2.4, true)
	var intro_lines := [
		["苍真", "陆的挂饰，葵的手机，发现的地方都在地图上。可两件东西留下的时间对不上。"],
		["苍真", "这扇门封起来的日子也有记录。让我再对一下日期。", "worried"]
	]
	game.talk(intro_lines, func():
		game.show_cg("somaDeduction", func():
			game.talk([
				["苍真", "等一下。广播室的门还开着的时候，这台机器应该也能用。"],
				["澪", "要去里面看看吗？我替你照路。"],
				["", "啪！！头顶的老旧白炽灯骤然炸裂成一片刺耳电花——"]
			], func():
				game.flash_blackout(0.80, func():
					rules.state.flags.somaMissing = true
					begin_fog_search("fogCorridorSoma", "cor-soma-vanished"), func():
					game.talk([
						["", "黑暗与冰冷白雾同时涌满整条废弃长廊，视线一下子缩到脚前三步。广播室门口空空荡荡，不知谁在走廊西头压低声音叫了你的名字。"],
						["澪", "苍真？纱夜？……先往走廊西边找纱夜。"]
					], func():
						game.hud.show_notice(rules.objective(), 6.5))))))

func play_soma_pa_scare() -> void:
	game.score.play_sfx("static")
	game.dread_pulse(0.88, 1.5, 2.4, true)
	var intro_lines := [
		["", "滋——！！早已被剪断电源线的走廊广播喇叭骤然爆出一声刺破耳膜的啸叫！紧接着，厚重铁木门后传出疯狂捶打木板的闷响——"],
		["苍真", "「外面有人吗？门推不开！纱夜，你听见的话，去外面找人——」"]
	]
	var after_lines := [
		["", "咔哒一声，失真的惨叫与拍门声戛然而止，走廊重新落回死一般的寂静。不远处的纱夜早已脸色惨白地捂住双耳蹲在墙角浑身发抖。"],
		["澪", "苍真？你还能听见吗？……纱夜，把灯举近一点，我看看门缝。", "worried"]
	]
	game.talk(intro_lines, func():
		game.show_cg("corridorSpeaker", func():
			game.talk(after_lines, func():
				rules.state.flags.somaBroadcastHeard = true
				rules.add_unique(rules.state.seen, "cor-speaker")
				game.changed())))

func cor_speaker() -> void:
	if rules.in_fog_hunt():
		game.note("雾气盖住了走廊高墙，先找到纱夜再说。")
		return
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
				["", "卡座调音台旁放着苍真的细框眼镜，一边镜片碎了。笔记的最后一页只写了两行：\n「门外有钉木条的声音。这里的钟比站台的走得慢。」"],
				["", "笔记底下还压着一页皱巴巴的旧校舍值班交接单——正是旧校书库记录柜里缺的那一页。"],
				["澪", "……苍真的眼镜和笔记，为什么会留在七年前七月十二日的广播室里……？", "startled"]
			], func():
				rules.state.flags.somaFound = true
				rules.add_unique(rules.state.clues, "paradoxBroadcast")
				rules.add_unique(rules.state.seen, "brd-console")
				game.changed("线索已记入手记 · 红灯密室的碎眼镜")
				game.show_cg("broadcastSeal", Callable(), true))
		else:
			game.note("07·12 广播室总控台的红灯依旧微亮。苍真的眼镜和笔记还在台上。")
		return
	game.note("调音台上落着一层薄灰，话筒旁的录音灯还亮着。", func():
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
		game.note("羊皮封底夹层里的残页已经记入手记。引灯多出一道暗红刻度——七月十七日，凌晨 00:15。那一刻，站台和书库里大概还留着没人听见过的声音。")
		return
	if not rules.flag("noticedTicketTime"):
		game.note("讲台上摊着守钟人的旧手记，最后一页还记着钟轮的转法。")
		return
	var missing := rules.missing_for_0717()
	if not missing.is_empty():
		game.note("钟楼重新转动后，守钟讲台羊皮封底的暗格微微松动，仿佛还压着一页被撕去的秘密记录。\n似乎还差几块拼图才能看穿那道被抹去的刻度：\n· " + "\n· ".join(missing))
		return
	game.dread_pulse(0.84, 1.45, 2.0, true)
	game.talk([
		["", "随着十三刻钟楼重新转动，守钟讲台羊皮手记封底的暗格悄然弹开——里面藏着一张被刻意撕下、边缘浸着暗红水渍的记录残页。"],
		["", "残页上有一行和车票相同的补记：「七月十七日，凌晨 00:15。山洪退去，一名穿便服的女童提灯来到站台。」"],
		["", "指尖触碰残页的瞬间，怀中的引灯发出一声低沉颤栗的嗡鸣——灯芯最内侧竟缓缓渗出一道殷红如血的第五刻度：「07·17 · 被抹去的凌晨」。"],
		["澪", "七月十七日凌晨……山洪退去之后，站台和书库里到底还发生过什么？"]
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
		["莲", "那时我就已经认出，活着逃出来的人不是澪，而是本该穿着红白巫女服留在钟楼里的长女「栞」。可你哭着说妹妹落了水、自己吓得什么都记不清了，我因为怯懦，竟替你瞒了整整七年……", "worried"],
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

func set_saya_departure(joined: bool, scene_id: String) -> void:
	if joined:
		rules.state.flags.sayaJoinedAtStation = true
	else:
		rules.state.flags.erase("sayaJoinedAtStation")
	rules.add_unique(rules.state.seen, scene_id)
	game.changed("纱夜答应和你一起走。" if joined else "纱夜点点头，说会等你。")

func saya_departure_choices(scene_id: String) -> Array:
	return [
		["好，我和你一起走", func(): set_saya_departure(true, scene_id)],
		["我还有点事想先去确认", func(): set_saya_departure(false, scene_id)]
	]

func st_saya_depart() -> void:
	game.talk([
		["纱夜", "澪！钟声响过之后雾真的淡了，南边的检票闸门也没再锁着！"],
		["纱夜", "这一晚太可怕了……趁现在能走，我们一起去渡灯桥那边搭始发列车离开这里吧？", saya_departure_choices("st-saya-depart")]
	])

func save_lantern(object: Dictionary) -> void:
	game.show_save_menu(object)

func river_saya() -> void:
	var choices := saya_departure_choices("river-saya")
	if rules.can_end("seventeenth"):
		choices.push_front(["纱夜，我有话想问你", func():
			rules.add_unique(rules.state.seen, "river-saya")
			game.play_true_ending_cutscene()])
		game.talk([["纱夜", "澪？你怎么停下来了？", choices]])
	elif rules.flag("sayaJoinedAtStation"):
		game.talk([["纱夜", "有澪在身边陪着我，总算没那么抖了……桥头好像还站着一道影子。要一起过去吗？", choices]])
	else:
		game.talk([
			["纱夜", "陆、葵、苍真全都不见了……雾终于散开了，澪，我们快走过渡灯桥搭始发列车离开这里吧……"],
			["纱夜", "等我们平安出去，就把经过告诉外面的人。也许还能带人回来找他们。", choices]
		])
