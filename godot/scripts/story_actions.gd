class_name StoryActions
extends RefCounted

const COLLECTED := {"old-lantern": "lampFound", "parcel": "parcelTaken", "toolbox": "matchesFound",
	"basket": "threadTaken", "lighting-table": "lantern", "workbench": "helpedNagi",
	"ticket-0716": "ticketFound"}
const CLUE_ACTIONS := {"duty-log": "dutyLog", "workshop-record": "repairRecipe", "notice": "festivalNotice"}
const OPPOSITE_FACING := [3, 2, 1, 0]
var game
var rules: StoryRules

func _init(host) -> void:
	game = host
	rules = game.rules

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
			if rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi") or rules.flag("waterDrawn"):
				return "搁着木桶的石井"
			if rules.active_era() == "0715":
				return "干涸的旧枯井" if rules.flag("bucketFound") else "暴雨前的枯井"
			if rules.has("wellBucket"):
				return "蓄满雨水的石井 · 可打水"
			return "没有水桶的石井"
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
	return (action in rules.state.memories or action in rules.state.clues or action in rules.state.seen
		or (action.begins_with("puzzle-") and action.trim_prefix("puzzle-") in rules.state.solved)
		or rules.flag(COLLECTED.get(action, ""))
		or (action == "well" and (rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi")))
		or (action == "paste-table" and (rules.has("ricePaste") or rules.flag("helpedNagi"))))

func interact(object: Dictionary) -> void:
	var action: String = object.action
	if object.has("character"):
		game.map.face_actor(object.id, OPPOSITE_FACING[clampi(int(game.facing), 0, 3)])
	if action.begins_with("go-"):
		game.change_zone(action.trim_prefix("go-"))
	elif action.begins_with("puzzle-"):
		game.puzzles.open(action.trim_prefix("puzzle-"))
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
			"office-window": game.note("从旧窗望出去，站台最东端立着一间低矮的保线小屋。莲站在站台中央。")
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
			else: game.hud.show_notice("把引灯调至「07·15」，走进灯见街东南旧灯铺交给阿澄。")
		"ticket0716":
			if action in ["ren", "station-gate"]:
				if rules.active_era() == "0716":
					punch_ticket()
				else:
					ren_present_block()
			else:
				game.hud.show_notice("把引灯切到「07·16」，面向站台上的莲出示 0716 旧车票检票。")
		"wellBucket":
			if action == "well": well()
			else: game.hud.show_notice("带着旧木桶切回「07·16」或「现世」，面向灯见街南边的石井使用。")
		"routeCard": game.show_map()

func clue(id: String) -> void:
	var data: Dictionary = game.story.clues[id]
	var cur_era := rules.active_era()
	if data.has("eras"):
		if cur_era not in data.eras:
			if cur_era == "present":
				game.note(data.get("presentText", "纸上的旧字已经褪去。用引灯照一照，也许能看见过去的笔迹。"))
			else:
				game.note(data.get("wrongEraText", data.get("presentText", "这一天的字迹与你想找的时刻不同，试试切换引灯的日期。")))
			return
	elif rules.state.phase != "echo" and not data.get("anyPhase", false) and id not in CLUE_ACTIONS.values():
		game.note(data.get("presentText", "纸上的旧字已经褪去。用引灯照一照，也许能看见过去的笔迹。"))
		return
	var lines: Array = [["", data.text]]
	var unlocking_0715 := id == "eastHouseNote" and rules.flag("lantern") and "0715" not in rules.available_eras()
	if id == "dutyLog":
		lines.append(["", "末页另记着：「东侧保线小屋的旧木箱上，曾留着一包送往东南旧灯铺的防潮灯芯。如今早已空空如也，或许只有引灯还记得。」"])
	elif unlocking_0715:
		lines.append(["", "便笺夹层里压着半张撕得整齐的旧历页——「七月十五日 · 祭典前夜」。指尖触碰的瞬间，怀里的引灯轻轻一震，灯芯浮现出一道温润的金色新刻度。"])
		lines.append(["澪", "引灯记住七月十五日了……按「引灯」或点击顶部日期刻度切回「07·15」，就能回到暴雨塌方前的那一夜。"])
	game.talk(lines, func():
		rules.add_unique(rules.state.clues, id)
		if unlocking_0715:
			rules.unlock_era("0715")
			game.changed("引灯铭刻新刻度 · 07·15 祭典前夜")
			game.map.play_vfx("ring", Vector2(game.from), 1.65, Color(1.0, 0.88, 0.48, 1.0))
			game.map.play_vfx("sparkle", Vector2(game.from), 1.3, Color(1.0, 0.94, 0.68, 1.0))
		else:
			game.changed("线索已记入手记 · " + data.title)
			game.map.play_vfx("sparkle", Vector2(game.from), 1.05))

func lighting_table() -> void:
	if rules.flag("lantern"):
		game.note("灯芯已经留住火种。平时只留一点暗火，需要照见回忆时直接按「引灯」，不用再用火柴。")
	elif not rules.flag("lampFound"):
		game.note("台上放着油壶和备用灯芯，火柴槽里只有用过的旧杆。西侧矮柜似乎还收着一盏灯。")
	elif not rules.has("dryMatches"):
		game.note("灯芯是干的，仍然需要火种。值班簿提到站台东端保线小屋里的维修箱；莲保管着钥匙。")
	else:
		game.talk([["", "这张整灯台旁没有穿堂风，油壶和灯芯都备齐了。打开背包，选中防潮火柴，试着亲手点亮引灯。", [
			["打开背包", func(): game.show_bag()],
			["稍后再点", func(): pass]
		]]])

func bench() -> void:
	game.sit_at(Vector2(126.0, 286.0))
	var cur_era := rules.active_era()
	if cur_era == "0716" and "photo" not in rules.state.memories:
		bench_echo_encounter()
	elif cur_era == "0715":
		game.note("七月十五日夜里的木椅干爽温暖，身旁空着。明天才是灯见祭，姐姐此刻大概还在灯见街忙着折纸鹤与补纸灯。")
	elif "photo" in rules.state.memories:
		game.note("暖黄灯影里的木椅已经空了。身旁那道微凉的巫女残影不再出现，合照与姐姐的约定都好好收在手记里。")
	else:
		game.note("木椅被雨气浸得微凉，右侧空荡荡的。铁道在雾里没有尽头——若点亮引灯切到「07·16」再坐到这里，身旁或许会映出过去的身影。")

func bench_echo_encounter() -> void:
	game.map.play_vfx("ring", Vector2(4.5, 8.0), 1.35, Color(0.76, 0.90, 1.0, 0.85))
	var data: Dictionary = game.story.memories["photo"]
	game.talk([
		["", "你在微凉的木椅左侧坐下。身旁那道淡淡的巫女人影没有转头，红白衣袖在雨雾里极轻地晃动，透出一丝令人屏息的寒意。"],
		["", "寂静中，耳边忽然掠过一声轻得几乎听不见的低语——仿佛来自七年前的雾夜：\n「如果迷了路，就在原地等我。姐姐永远会回来接你。」"],
		["", data.text + "\n话音落下的瞬间，身旁的巫女人影悄然散作微光，木椅右侧只留下一张还带着微温的旧合照。"]
	], func():
		rules.add_unique(rules.state.memories, "photo")
		game.changed("找回回忆 · " + data.title)
		game.map.play_vfx("ring", Vector2(4.5, 8.0), 1.4, Color(1.0, 0.88, 0.56, 1.0))
		game.map.play_vfx("sparkle", Vector2(4.5, 8.0), 1.2)
		game.show_cg("photo", func():
			game.hud.close()
			game.stand_up()))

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
			["澪", "没有受潮。先把它放进背包。灯芯已经干了，试着自己点亮吧。"]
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
		game.note("落灰的木箱顶上空无一物。把引灯调至「07·15 祭典前夜」再来看看吧。")
	else:
		game.talk([
			["", "七月十五日夜里的暖光中，木箱顶上浮现出一只红麻绳扎紧的牛皮纸包裹。标签写着「灯见街东南旧灯铺 · 阿澄收」，寄件栏是姐姐的笔迹。"],
			["澪", "是姐姐祭典前夜寄放在这里的包裹……同样在「07·15」前往灯见街东南旧灯铺，亲手交给阿澄吧。"]
		], func(): obtain("parcelTaken"))

func ticket_0716() -> void:
	if rules.flag("ticketFound"):
		game.note("售票台上只留着一台冰凉的旧打孔机，那张印着 0716 的硬纸车票已经收好了。")
	else:
		game.talk([
			["", "售票台玻璃隔板下压着一张泛黄的硬纸车票，票角还没有剪过，清晰印着「0716 · 雾灯祭典专列」。"],
			["澪", "七月十六日的车票……收好吧，也许拿着它找当班站务员检票，就能通过南侧闸门了。"]
		], func(): obtain("ticketFound"))

func station_gate() -> void:
	if "station" in rules.state.solved:
		if rules.active_era() == "present" and "tower" not in rules.state.solved:
			game.note("现世的检票闸门依然被铁链紧锁着——莲仍不愿放你进村。点亮引灯切到「07·16」，才能穿过那夜已为你推开的闸门前往灯见街。")
		else:
			game.note("旧检票闸门已经推开，沿南侧石阶往下就是灯见街。")
	elif not rules.flag("lantern"):
		game.note("生锈的检票闸门紧闭着，门栏挂着「山体塌方 · 封站禁行」的铁牌。先回站务室找姐姐留下的引灯吧。")
	elif rules.active_era() != "0716":
		game.note("闸门被铁链扣死，告示牌写着「站外村庄早已荒废，塌方严重禁止通行」。现世的莲绝不会放行——把引灯切到「07·16」，带着 0716 车票找七月十六日的莲检票吧。")
	elif rules.has("ticket0716"):
		punch_ticket()
	else:
		game.note("七月十六日暴雨夜的检票闸门正等着当班站务员查验车票。先回西侧站务室的售票台寻找印有 0716 的旧车票，再交给七月十六日的莲。")

func ren_present_block() -> void:
	if "station" in rules.state.solved:
		game.talk([
			["莲", "听我的，澪，现世的检票闸门我绝不会替你打开。"],
			["莲", "灯见街早就荒废七年了，山路塌方严重，碎石随时会往下滚，实在太危险。趁雾还没封轨，赶紧回站台等车离开吧。"]
		])
	elif rules.has("ticket0716"):
		game.talk([
			["莲", "……你手里拿着的，是七年前七月十六日灯见祭的旧车票吗？"],
			["莲", "听我的，澪，别再往村子里走了。七年前那场暴雨把山路冲塌得一塌糊涂，灯见街早就彻底荒废，到处都是塌方落石，实在太危险了。"],
			["莲", "我不能替你打开检票闸门。趁雾还没彻底封住铁轨，坐下班车回去吧。"]
		])
	else:
		game.talk([
			["莲", "引灯虽然亮了，可我不能放你去灯见街。那边的村庄早就在七年前的大雨里荒废了，山石塌方严重，下去太危险。"],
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
				["莲", "你是澪吧。我是当班的莲。你的姐姐把一盏引灯留在站务室西侧矮柜里，说妹妹回来时，要让她亲手找到。"],
				["莲", "先沿站台往西，从木屋正门进去。值班簿也留在里面；灯若熄着，就带来给我看看，我替你找火种。"]
			], func():
				rules.state.flags.renMet = true
				game.changed("莲指出了站房入口 · 从西侧木屋正门进入"))
		else:
			game.talk([["莲", "沿站台往西，进木屋正门。西侧矮柜上就是引灯，不是窗边的值班簿。"]])
	elif not rules.has("lockerKey") and not rules.flag("lantern"):
		game.talk([
			["莲", "果然熄了。灯芯还好，缺的是干燥的火柴。拿这把黄铜钥匙，进站台最东端的保线小屋打开维修箱，油纸夹层里有备用火种。"],
			["莲", "找到火柴后放进背包，自己试试看。"]
		], func():
			rules.state.flags.renMet = true
			rules.add_item("lockerKey")
			game.changed("莲借出了维修箱钥匙。"))
	elif not rules.flag("lantern"):
		if rules.has("dryMatches"):
			if rules.flag("windTried"):
				game.talk([["莲", "站台的风从铁道那边吹来。回站房或保线小屋里避着风再试吧，剩下的火柴先收好。"]])
			else:
				game.talk([["莲", "东西都齐了。打开背包选中火柴试试吧，灯芯很干，火会自己告诉你还缺什么。"]])
		else:
			game.talk([["莲", "钥匙已经借给你了。进了站台最东端的保线小屋就能看见维修箱。取到火柴后，打开背包试着使用。"]])
	elif rules.active_era() == "present" and "tower" not in rules.state.solved:
		ren_present_block()
	elif "station" not in rules.state.solved and rules.active_era() != "0716":
		ren_present_block()
	elif "station" not in rules.state.solved and rules.has("ticket0716"):
		punch_ticket()
	elif not rules.flag("promisedRen"):
		var after_note := "谢谢。若要出站，先去西侧站务室售票台找那张 0716 车票，再回来给我检票。" if "station" not in rules.state.solved else "谢谢。找不到路就来问我。需要看见旧事的时候，再让灯芯照亮它。"
		var later_note := "好，约定可以等。西侧站务室的售票台里还压着一张 0716 车票，带着它回来找我检票就能出站。" if "station" not in rules.state.solved else "好，约定可以等。去灯见街看看吧，别忘了手记。"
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
		game.talk([["莲", "七月十六日的末班祭典车票就留在西侧站务室的售票台里。拿着印有 0716 的车票来找我检票，我替你开闸。长椅那边的残影也别落下。"]])
	elif not rules.flag("parcelTaken"):
		game.talk([["莲", "要是之后引灯记住了七月十五日，记得再回东端保线小屋看看——那晚木箱上似乎还留着姐姐托人转交旧灯铺的包裹。"]])
	else:
		game.talk([["莲", "出站后沿主街走，凪婆婆就在西侧灯铺附近。北边是神社，东边是书库；被雾遮住路时，先看看手记。"]])

func nagi() -> void:
	if not rules.flag("nagiMet"):
		game.talk([
			["凪婆婆", "澪？引灯又亮了……栞小时候也提着它跑过这条街。你肯先帮我看看这盏破灯吗？"],
			["凪婆婆", "东边民居屋里的针线篮留着红线。街南石井倒是有雨水，只是井边早没了水桶；拿到水后记得去西边铺里调米糊。沿主街向北是月见神社，绘马也留着归舟歌。"],
			["凪婆婆", "整条灯见街的四间屋子都还留着门——东檐民居能直接进去；通往南边两间屋子的石路在七月十六日那场暴雨里就被山石断开了，先去东檐民居找找祭典前夜的旧历与红线吧。"]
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
			["阿澄", "祭典前夜，栞说车站东端保线小屋里还寄放着一包防潮灯芯，让我在这里等她顺路拿来。可雨下得太大，她一直没回来。"],
			["阿澄", "如果你回车站，把引灯调到「07·15」替我看看保线小屋的木箱，帮我把那包防潮灯芯带过来好吗？"]
		], func():
			rules.state.flags.asumiMet = true
			game.changed("记下了阿澄的托付 · 去保线小屋用引灯找旧包裹"))

func deliver_asumi() -> void:
	game.talk([
		["阿澄", "……真是栞寄来的防潮灯芯。连麻绳打结的手法都和她一模一样。那天谁都顾着送人上车，竟没能把它送到。"],
		["阿澄", "说起来，祭典前夜她来取防潮和纸时，还悄悄多向我要走了一盏没写名字的白纸灯。"],
		["阿澄", "我问她留给谁，她笑着说——「要是有人在七年后的雾里迷了路，就靠这盏白灯认出回家的路。」"],
		["", "阿澄轻轻抚平包裹的纸角，从柜台下取出一张标过位置的旧镇送灯路线图交给你。"]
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
		game.note("篮底留着线轴压过的圆印。试着用引灯照见祭典前夜的针线篮。")
	elif rules.active_era() != "0715":
		game.note("七月十六日暴雨夜，最后一束红线已经被栞借去替大家补灯了。翻翻屋里书桌留下的旧历，把引灯调回「07·15 祭典前夜」再看看吧。")
	else:
		game.note("七月十五日祭典前夜的红线还完好缠在木轴上。一段线尾从篮沿垂下，像在等人拾起。",
			func(): obtain("threadTaken"))

func well() -> void:
	if rules.has("waterJar") or rules.has("ricePaste") or rules.flag("helpedNagi") or rules.flag("waterDrawn"):
		game.note("修灯需要的清水已经取过了，旧木桶稳稳搁在湿润的井沿上。")
		return
	var cur_era := rules.active_era()
	if cur_era == "0715":
		if rules.flag("bucketFound"):
			game.note("七月十五日暴雨还没来，这口石井是干涸的枯井，井底没有水。带着刚才拉上来的旧木桶，切回蓄满雨水的「07·16」或「现世」打水吧。")
		else:
			game.talk([
				["", "暴雨来临前的七月十五日，石井还是一口干涸的枯井。井口垂着一根结实的麻绳，顺着绳子用力一拉，竟从干井底提上来一只完好无损的旧木桶。"],
				["澪", "原来木桶掉在祭典前夜的枯井底了……井里现在还没蓄水，不过有了这只连着麻绳的木桶，切回下过暴雨的「07·16」或「现世」就能从井里打水了。"]
			], func(): obtain("bucketFound"))
	elif rules.has("wellBucket"):
		game.talk([
			["", "你把从七月十五日枯井底取上来的旧木桶系回辘轳，垂进蓄满雨水的石井中，稳稳提上一桶清亮的井水，倒进随身小罐，再把木桶搁回井沿。"]
		], func():
			rules.state.items.erase("wellBucket")
			rules.state.flags.waterDrawn = true
			rules.add_item("waterJar")
			game.changed("取到清水，可以带去制灯铺。")
			game.map.play_vfx("sparkle", Vector2(game.from), 1.15))
	else:
		if "0715" in rules.available_eras():
			game.note("石井里蓄着七月十六日暴雨留下的清水，但井沿空荡荡的，没有水桶，手够不到水面。把引灯调到「07·15 祭典前夜」，看看暴雨来临前的枯井吧。")
		else:
			game.note("石井里蓄着清亮的雨水，但井沿空荡荡的，没有水桶，井绳也早已断在半截。先去东檐民居找找旧历，看看暴雨来临前这口井的样子吧。")

func paste() -> void:
	if rules.has("ricePaste") or rules.flag("helpedNagi"):
		game.note("调好的糨糊薄薄一层就能补住旧纸。")
	elif not rules.has("waterJar"):
		game.note("米糊已经干结。去街南石井取清水，再少量慢调。")
	else:
		game.note("你沿着碗边一点点加水，用刷柄把干结的米糊调开。", func():
			rules.state.items.erase("waterJar")
			rules.add_item("ricePaste")
			game.changed("调好了米糊。"))

func repair() -> void:
	if rules.flag("helpedNagi"):
		game.note("修好的纸灯静静亮着。归舟歌已写进你的手记。")
	elif not rules.flag("nagiMet"):
		game.note("先去主街找凪婆婆问问这盏破灯。")
	elif not rules.has("redThread") or not rules.has("ricePaste"):
		var missing := "红线" if not rules.has("redThread") else "米糊"
		game.note("纸灯还缺" + missing + "。红线在东侧民居屋里的旧日针线篮，清水可以在街南石井取得。")
	else:
		game.talk([["凪婆婆", "材料都齐了。先绑灯骨，再补破纸，别把那一点光遮住。", [
			["穿红线、补灯纸", func(): game.talk([
				["", "你一点点收紧红线，抚平粘好的纸边。暖光终于不再从裂口漏出去。"],
				["凪婆婆", "谢谢你肯在这里多停一会儿。月、山、川、舟——这是神社灯阵认路的歌。"],
				["凪婆婆", "那天，栞也是这样替大家补灯。找到她时，也问问她自己想去哪里。"]
			], func():
				rules.state.items.erase("redThread")
				rules.state.items.erase("ricePaste")
				rules.state.flags.helpedNagi = true
				rules.add_unique(rules.state.clues, "lanternOrder")
				game.changed("修好了纸灯，学会归舟歌。")
				game.map.play_vfx("flame", Vector2(game.from), 1.15)
				game.map.play_vfx("sparkle", Vector2(game.from), 1.25))],
			["稍后再修", func(): game.hud.show_notice("材料会留在背包里。")]
		]]])

func shrine_echo() -> void:
	if "shrine" in rules.state.solved:
		game.talk([["栞", "我在旧校书库留过几页记录，还有一句一直没能亲口告诉你的话。别只记得别人说我勇敢的样子。"]])
	else:
		game.talk([
			["栞", "月是抬头时看见的，山是远处等你的。走过川，才有舟。澪，你小时候总把最后一句唱反。"],
			["澪", "姐姐？等一下——你为什么和那年一模一样？"]
		])

func tower_echo() -> void:
	var lines := [
		["栞", "澪。你真的长大了。这里不是一个需要你代替我守住的地方。它只是……我还没说完的一句话。"],
		["澪", "那天你打开了旧闸，是为了让撤离列车通过。可洪水来的时候，你没有来得及离开。"],
		["栞", "我用灯见祭的钟，把大家最后的记忆留在了这里。可我太想再见你一次，把这一晚留得太久了。"]
	]
	if "tape" in rules.state.memories:
		lines.append(["澪", "我听见你在书库留下的磁带了。你那时想去哪里？"])
		lines.append(["栞", "等开了春，我们再去坐一次慢车。到哪一站都好，只要那天谁也不用赶回家。"])
	else:
		lines.append(["澪", "那天留下来的时候，你也会害怕吗？"])
	lines.append(["栞", "因为我总觉得，姐姐应该什么都不怕。可我从来没想让你替我守一辈子灯。我也曾经很想活下去。"])
	lines.append(["栞", "我会在渡灯桥等你。"])
	game.talk(lines, func():
		rules.state.flags.heardShiori = true
		game.changed("听完了栞的心愿。"))
