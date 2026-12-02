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
		lines.append(["澪", "十五日……那晚姐姐收灯的时候，雨还没下。"])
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
	game.sit_at(Vector2(126.0, 286.0))
	var cur_era := rules.active_era()
	if cur_era == "0716" and "photo" not in rules.state.memories:
		bench_echo_encounter()
	elif cur_era == "0715":
		game.note("七月十五日夜里的木椅干爽温暖，身旁空着。明天才是灯见祭，姐姐此刻大概还在灯见街忙着折纸鹤与补纸灯。")
	elif "photo" in rules.state.memories:
		game.note("暖黄灯影里的木椅已经空了。身旁那道微凉的巫女残影不再出现，合照与姐姐的约定都好好收在手记里。")
	else:
		game.note("木椅被雨浸得微凉。姐姐说过，祭典散场后，若找不到她，就在这条长椅上等。")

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
	elif cur_era == "0716":
		game.note("暴雨把石井灌满了。井沿空着，只搭着半截麻绳，断口还很新。水面离手还有好一段。")
	else:
		game.note("井里映着阴沉的天。井沿有一圈木桶磨出的旧印，搭在石上的半截绳子已经发黑。")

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
		game.note("修好的纸灯静静亮着。归舟歌已写进你的手记。")
	elif not rules.flag("nagiMet"):
		game.note("破纸灯底下压着字条：「婆婆还在主街等我。等她回来，再一起补这盏灯。」")
	elif not rules.has("redThread") or not rules.has("ricePaste"):
		var loose_frame := "灯骨上松开的结，还等着一截红线。" if not rules.has("redThread") else "灯骨旁已经备下了红线。"
		var torn_paper := "糊碗里只有干硬的米糊，裂开的纸边粘不牢。" if not rules.has("ricePaste") else "米糊已经调开，刷子就搭在碗沿。"
		game.note(loose_frame + torn_paper)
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
