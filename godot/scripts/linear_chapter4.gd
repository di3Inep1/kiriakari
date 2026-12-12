extends RefCounted

const Inquiry := preload("res://scripts/linear_school_inquiry.gd")
const DEDUCTION := preload("res://content/cg-soma-deduction.png")
const SPEAKER := preload("res://content/cg-corridor-speaker.png")
const BOOTH := preload("res://content/cg-broadcast-seal.png")
const ECHO_FILM := preload("res://content/investigation/school-door-echo.ogv")
const ARCHIVE := "archive"
const HALL := "school-corridor"
const ROOM := "school-broadcast"
const CLASSROOM := "school-classroom"
const INFIRMARY := "school-infirmary"
const Campus := preload("res://scripts/school_campus.gd")
const LABELS := {
	"archive-index": "北墙 · 值日登记夹", "chronology": "值日生的留言", "go-tower-trail": "侧门边的移交牌",
	"cls-shiori-desk": "靠窗旧桌 · 左边的铅槽", "cls-mio-desk": "靠门旧桌 · 右边的笔圈", "cls-blackboard": "黑板角的值日表",
	"inf-records": "校医的体检登记簿", "inf-medcab": "药柜的借用卡", "cor-speaker": "挂钟下的走廊喇叭",
	"cor-window": "映着树影的窗", "brd-tapes": "两盒试音带", "brd-console": "广播总控台",
}
const OBSERVATIONS := {
	"cls-shiori-desk": ["linearCh4WindowDesk", "窗边的旧桌", "左边的铅槽磨出一条黑沟。桌板下面还铆着十七号借物牌。",
		["纱夜","你看，边儿都给磨圆了。写作业的时候，手肘肯定老往这儿蹭。"]],
	"cls-mio-desk": ["linearCh4AisleDesk", "门边的旧桌", "二十一号借物牌还在。右手边的铁笔圈里卡着半截蓝铅笔。",
		["澪","这种蓝铅笔一削就断。我小时候也舍不得扔这么长一截。"]],
	"inf-medcab": ["linearCh4Shears", "药柜的借用卡", "长剪那格空着。借用卡上有领用记号，姓名栏被水洇开了。",
		["苍真","名字看不清就空着吧。我不想替谁填上。"]],
}

static func start(game: Node, replay := false) -> void:
	var rules: StoryRules = game.rules
	if game.in_cutscene or not rules.flag("linearCh3WindowMemory"): return
	if game.linear_preview.step() != ("ch4_complete" if replay else "ch3_complete"): return
	if replay:
		for key: String in rules.state.flags.keys():
			if key.begins_with("linearCh4"): rules.state.flags.erase(key)
		for key in ["ch4_order", "ch4_source", "ch4_output"]:
			rules.state.erase(key)
	shift(game, "ch4_bridge", "present", "town", StoryRules.MIO_AT_WALL, func(): resume(game), "第四章　门外的人")

static func shift(game: Node, step: String, era: String, zone: String, tile: Vector2i, after: Callable, caption := "") -> void:
	game.hud.close()
	game.change_viewpoint(func():
		game.linear_preview.advance(step, era)
		game.rules.state.zone = zone
		game.map.reset_cinematics()
		game.score.set_duck(0.0)
		game.linear_preview.place_player(tile, 3)
		game.changed(), after, 0.0, caption)

static func remember(game: Node, flag: String) -> void:
	game.rules.state.flags[flag] = true
	game.changed()

static func resume(game: Node) -> void:
	match game.linear_preview.step():
		"ch4_bridge":
			if not game.rules.flag("linearCh4Intro"):
				game.talk([["","苍真把地图摊在路灯底下。地图的折口正好穿过东边那座小桥。"],
					["纱夜","我不想把葵留在这儿。"],
					["苍真","旧校当过避难所。我们去查封路的登记，再问问守井的人后来有没有把谁送过去。" if game.rules.flag("linearCh3WellWitness") else "我也不想。旧校当过避难所，要是有人从南巷出来过，学校该有登记。"],
					["纱夜","那我记路。回来还从这儿找。"]], func():
						game.change_viewpoint(func():
							game.rules.state.flags.linearCh4Intro = true
							game.linear_preview.place_player(Vector2i(26,15), 2)
							game.refresh(), game.save))
		"ch4_echo":
			if not game.rules.flag("linearCh4SilenceSeen"): witness(game)

static func zone_overlay(game: Node, zone: Dictionary) -> Dictionary:
	var id: String = game.rules.state.zone
	var step: String = game.linear_preview.step()
	var result := zone.duplicate()
	var objects: Array = []
	for original: Dictionary in zone.objects:
		var action: String = original.action
		if id == "town" and action == "go-river":
			var fog := StoryRules.Terraces.fog_crossing(action)
			fog.action = "ch4-south-fog"
			objects.append(fog)
			continue
		if action.begins_with("ch4-"):
			if action == "ch4-side-latch" and game.rules.flag("linearCh4SideGate"):
				objects.append(original.merged({"name":"敞开的侧门","mark":"scenery"},true))
			else: objects.append(original)
			continue
		if original.has("character") or not (LABELS.has(action) or action.begins_with("go-")): continue
		var obj := original.duplicate()
		if action == "go-archive" and id == "town" and step == "ch4_bridge":
			obj.merge({"action":"ch4-bridge", "name":"东口小桥 · 近岸的白漆", "mark":"inspect"}, true)
		elif action == "go-archive" and id == "town":
			objects.append(StoryRules.Terraces.point("go-"+Campus.BANK, "过东口小桥 · 东岸坡路", 35,14,"exit"))
			continue
		elif id == ARCHIVE and action == "go-town":
			if can_travel(game.rules,Campus.ENTRY):
				obj.merge({"action":"go-"+Campus.ENTRY,"name":"南门 · 旧校玄关"},true)
			else: continue
		elif id == ARCHIVE and action == "go-school-corridor":
			if not can_travel(game.rules,HALL): continue
			obj = StoryRules.Terraces.point(action,"东口 · 教学长廊",18,6,"exit")
		elif id == HALL and action == "go-archive":
			if not can_travel(game.rules,ARCHIVE): continue
			obj = StoryRules.Terraces.point(action,"西口 · 旧校书库",0,5,"exit")
		elif action == "go-school-broadcast" and step not in ["ch4_test","ch4_return"]:
			obj.merge({"action":"ch4-door", "name":"广播室门外的封板", "mark":"inspect","focusAt":[612,76],"focusOnArt":true}, true)
		elif LABELS.has(action):
			if Campus.INSPECTION_CELLS.has(action):
				var cell: Vector2i = Campus.INSPECTION_CELLS[action]
				obj.merge(StoryRules.Terraces.point(action,LABELS[action],cell.x,cell.y),true)
			if action == "go-tower-trail": obj.merge({"focusAt":[528,65],"focusOnArt":true},true)
			if action == "cor-speaker": obj.merge({"focusAt":[432,72],"focusOnArt":true},true)
			obj.name = LABELS[action]
			obj.action = "ch4-" + action
			obj.mark = "scenery" if action in ["cor-window","cls-blackboard","chronology","inf-medcab"] or (action == "go-tower-trail" and step != "ch4_report") else "inspect"
			if action == "brd-console" and step == "ch4_return":
				obj = StoryRules.Terraces.point("ch4-brd-console","调音台下的镜架与手记",6,5,"inspect")
				obj.merge({"id":original.id,"focusAt":[203,161],"focusOnArt":true},true)
			if action == "chronology" and step == "ch4_report":
				obj.name = "阅览桌 · 纱夜的复写页"
				obj.mark = "inspect"
		elif not can_travel(game.rules, action.trim_prefix("go-")):
			if id != HALL or action not in ["go-school-classroom","go-school-infirmary"]: continue
			obj.merge({"action":"ch4-stay-at-booth","name":"掩上的门","mark":"scenery"},true)
		objects.append(obj)
	if id == HALL and can_travel(game.rules,Campus.ENTRY):
		objects.append(StoryRules.Terraces.point("go-"+Campus.ENTRY,"南口 · 旧校玄关",2,9,"exit"))
	if id == HALL:
		objects.append(StoryRules.Terraces.point("ch4-cor-east-window","朝着小桥的窗",15,2))
	var cast: Dictionary = game.rules.linear_staged_actors(id)
	for who: String in cast:
		var tile: Vector2i = cast[who]
		var data: Array = game.linear_preview.ACTORS[who]
		var npc: Dictionary = game.linear_preview.overlay_object(who, data[0], tile.x, tile.y, data[1])
		npc.facing = 2 if who == "linear-saya" else 1
		if step == "ch4_test" and id in [HALL,ROOM]: npc.facing = 3
		objects.append(npc)
	result.objects = objects
	return result

static func can_travel(rules: StoryRules, target: String) -> bool:
	var origin: String = rules.state.zone
	var step: String = rules.state.linear_step
	if not rules.can_visit(target): return false
	if step in ["ch4_test","ch4_return"]:
		return origin == HALL and target == ROOM or origin == ROOM and target == HALL
	if not Campus.wings_open(step): return false
	if (origin == "town" or target == "town") and (step != "ch4_records" or not rules.flag("linearCh4BridgeOpen")): return false
	if target == Campus.ENTRY and origin == Campus.COURT and not rules.flag("linearCh4SideGate"): return false
	return target in Campus.LINKS.get(origin,[])

static func after_travel(game: Node, previous: String) -> void:
	if game.rules.state.zone == Campus.ENTRY and previous == Campus.COURT and not game.rules.flag("linearCh4Arrived"):
		remember(game, "linearCh4Arrived")
		game.talk([["","门轴响了一声。门里没有回答，只有一排书包钩，最矮的那只上面还挂着一根跳绳。"],
			["纱夜","有人吗？我们在找两个朋友！井边来的人，有人在这里吗？" if game.rules.flag("linearCh3WellWitness") else "有人吗？我们在南巷走丢了两个朋友！"],["","纱夜等了好一会儿，才把手从嘴边放下。"],
			["苍真","左边的牌子写着书库。右边是教室……还有保健室。那天有人受伤的话，也可能先送去那里。"]])

static func interact(game: Node, action: String) -> bool:
	var rules: StoryRules = game.rules
	var step: String = rules.state.linear_step
	if action.begins_with("go-"):
		if action == "go-school-corridor" and step == "ch4_return" and rules.flag("linearCh4Glasses"):
			shift(game, "ch4_report", "present", HALL, Vector2i(18,3), func():
				game.talk([["","两个人一同跨出门槛。背后的木板又贴住了门缝。"],
					["纱夜","下一站我跟你走。地图我拿着，手给你牵。"]]))
		else:
			game.change_zone(action.trim_prefix("go-"))
		return true
	match action:
		"ch4-bridge":
			game.talk([["纱夜","等一下，你把灯放低。我蹲下去的时候看见一点白。"],
				["","澪把灯垂到膝边。栏杆底下的白漆露出了一截，再往前，又一截。雾还浮在水上。"],
				["苍真","桥脚刷过白漆，我的图上也有。咱们扶着同一边走。"]], func():
					rules.state.flags.linearCh4BridgeOpen = true
					game.linear_preview.advance("ch4_records")
					game.changed("小桥的白漆一路通向旧校。"))
		"ch4-south-fog": game.note("渡灯桥的远端仍看不清。旧校在东口小桥对岸。")
		"ch4-bank-rail":
			game.talk([["","澪用指腹抹过桥栏。洇在指尖的那点白，一直刷到了对岸最后一根柱子上。"],
				["纱夜","从这边也看得见街上的灯。我刚才还担心，一回头桥就没了。"]])
		"ch4-bank-stone": game.note("界石上嵌着一朵五瓣梅。石阶还往上伸，尽头接着一段平地，通向旧校门前。")
		"ch4-side-latch":
			if rules.flag("linearCh4SideGate"): game.note("插销还搭在一边。侧门留着一个人的宽度。")
			else:
				game.talk([["","纱夜从门缝里伸过手，拨了两下。小插销落进掌心，铁门朝院里让开了。"],
					["纱夜","我给它留着。回头走得急，这门可不好摸。"]],game.changed,func(line: int):
						if line == 1:
							rules.state.flags.linearCh4SideGate = true
							game.score.play_sfx("door",-6.0)
							game.refresh()
						Campus.saya_at_latch(game.map))
		"ch4-gate-crest": game.note("正门上挂着一把锈锁。梅花铜校印被摸得发亮，底下还有孩子踮脚留下的泥手印。")
		"ch4-yard-arrow": game.note("木牌指着玄关。长凳有一头磨得格外光，凳脚底下还垫着一张折了四折的纸。")
		"ch4-yard-beans": game.note("一根竹签倒在豆架边。水槽太矮，澪得弯下腰，才碰得到被小手磨亮的龙头。")
		"ch4-stay-at-booth": game.note("纱夜还在广播室门口等我试音。" if step == "ch4_test" else "先回乙三门口。刚才听到的那句话还得再核对。")
		"ch4-shoes": game.note("最底一格里塞着一只帆布鞋。鞋舌上写了个「右」字，两道笔画描得特别重。")
		"ch4-directory":
			var caption := "梅花校印下的避难图还能看清。西口通书库，东口通教学翼。教学翼的西门也连着书库，向东依次是一年甲班、保健室和乙三广播室。"
			if rules.active_era() == "0715": caption += "图边贴着乙三广播室的封门通知。纸角翘起来了，胶水还没干。"
			elif step == "ch4_report": caption += "纱夜用指尖沿着西口的线描了一遍，把复写页握紧。"
			game.note(caption)
		"ch4-archive-index": Inquiry.file(game)
		"ch4-chronology":
			if step == "ch4_report": Inquiry.report(game)
			else: game.note("值日生用圆珠笔写着：谁最后走，替我把窗台的豆苗挪进来。下面有人画了一把歪歪扭扭的小伞。")
		"ch4-cls-blackboard": game.note("最靠角落留着一行粉笔字：今天我擦。下面用另一种颜色补了个小小的「好」。")
		"ch4-inf-records": Inquiry.ledger(game)
		"ch4-cor-window": game.note("玻璃上全是树影。澪往旁边挪了一步，才分清哪一道是窗框。")
		"ch4-cor-east-window": game.note("从窗里能看见东口小桥的白栏杆。纱夜在蒙灰的玻璃上擦出了一小块，刚好容得下桥头那盏灯。")
		"ch4-cor-speaker":
			if step == "ch4_echo": Inquiry.echo(game)
			elif step == "ch4_records":
				remember(game, "linearCh4Wire")
				game.talk([["","喇叭背后有两截分开的旧线，露出的铜丝已经发暗。挂钟的秒针也不走了。"],
					["纱夜","线就悬在外面。你看，我站在这儿能透过中间那道空隙看见墙。"]])
			elif step == "ch4_seal": game.note("支线沿着门框垂下来，外皮还没有裂开。门框上的钉头很亮，封板挡住了里面的调音台。")
			else: game.note("喇叭正对着广播室门口。站在门外的人能同时看见喇叭和里面的调音台。" if rules.active_era() == "0712" else "断开的铜丝仍垂在钟下。纱夜把两截线之间的空隙记在复写页上。")
		"ch4-door": door(game)
		"ch4-brd-tapes": Inquiry.tapes(game)
		"ch4-brd-console":
			if step == "ch4_test": Inquiry.console(game)
			elif step == "ch4_return": find_glasses(game)
		"ch4-go-tower-trail":
			if step == "ch4_report":
				if rules.flag("linearCh4TapeRuledOut") and rules.flag("linearCh4LiveRuledOut"):
					finish(game)
				else: Inquiry.report(game)
			else: game.note("一块翻过去的小木牌挡在侧门前。露出的一角印着钟楼的图样。")
		"linear-soma", "linear-saya", "linear-mio": companion(game, action)
		_:
			var key := action.trim_prefix("ch4-")
			if OBSERVATIONS.has(key):
				var record: Array = OBSERVATIONS[key]
				if step != "ch4_records":
					game.note(record[2])
					return true
				var seen: bool = rules.flag(record[0])
				remember(game, record[0])
				var lines: Array = [["", record[2]], record[3]]
				var desks_ready := key in ["cls-shiori-desk", "cls-mio-desk"] and rules.flag("linearCh4Medical") \
					and rules.flag("linearCh4WindowDesk") and rules.flag("linearCh4AisleDesk") and not rules.flag("linearCh4Matched")
				if desks_ready:
					if seen:
						Inquiry.ledger(game, "", true)
						return true
					lines.append(["纱夜","体检簿上那两行我抄下来了。就在这儿对一下？",
						[["核对抄下的登记", func(): Inquiry.ledger(game, "", true)], ["先记住桌号", game.hud.close]]])
				game.talk(lines)
			else: game.hud.show_notice(rules.objective())
	return true

static func companion(game: Node, who: String) -> void:
	var step: String = game.linear_preview.step()
	match who:
		"linear-soma":
			if game.rules.state.zone == CLASSROOM: game.talk([["苍真","我小时候一直坐门边，冬天最冷。这张桌子倒挺好，铁圈里还能插支笔。"]])
			elif game.rules.state.zone == INFIRMARY: game.talk([["苍真","守屋是校医。前后几页都是这个签名，笔迹也一样。"]])
			elif step == "ch4_seal": game.talk([["苍真","这颗钉子新得能照见我的眼镜。明明我刚摸过它，那时候还是黑的。"]])
			else: game.talk([["苍真","我还在想葵把手机举起来的那一秒。我们都看见她了，怎么就没人能拉住她呢。"]])
		"linear-saya":
			var line := "我刚才一喊就等着有人答应……总觉得葵会从后面拍我一下。"
			if game.rules.state.zone == "town": line = "我把路灯的位置也记上了。回来的时候，隔着桥也能看见。"
			elif step == "ch4_test": line = "我脚就在门槛边上。我要是听见你的声音，就在这儿举手。"
			game.talk([["纱夜",line]])
		"linear-mio":
			game.talk([["澪","灯给你扶着。你听见什么就告诉我，我不替你猜。" if step == "ch4_echo" else "我在你身边。"]])

static func door(game: Node) -> void:
	var rules: StoryRules = game.rules
	match game.linear_preview.step():
		"ch4_records":
			var ready := rules.flag("linearCh4File") and rules.flag("linearCh4Matched") and rules.flag("linearCh4Wire")
			remember(game, "linearCh4Door")
			if not ready:
				var lead := "先别扯。书库收工单的地方，说不定留着另一半。"
				if rules.flag("linearCh4File"):
					lead = "像工单上缺的那一角。你们看，试音单写的那只喇叭就在挂钟下面。"
					if rules.flag("linearCh4Wire"): lead = "纸上还夹着两个借物号。咱们先把课桌和体检簿核清楚，这张底联我拿着。"
				game.talk([["","木板从走廊这一面钉上去，钉头朝外。门框的纸角上只剩半圈朱印。"],["苍真",lead]])
				return
			Inquiry.seal(game)
		"ch4_seal": Inquiry.timeline(game)
		"ch4_echo": game.note("木板贴在门外。纱夜把手掌按了上去，里面没有人顶回来。走廊的喇叭又响了一下。")
		_: game.note("门外的三颗钉头渐渐吃进旧木板。")

static func to_fifteenth(game: Node) -> void:
	shift(game, "ch4_seal", "0715", HALL, Vector2i(18,3), func():
		game.talk([["","纸角的裂边在灯下合拢。纱夜来不及缩手，指腹上沾了一点还没干的朱砂。"],
			["苍真","十五日验收。木板刚钉上，钉头还亮着。我的笔记上，十二日这间屋还在试音。"],
			["纱夜","把两张旧记录也拿出来，跟刚才看到的断线放一块儿。我们得知道哪一天能进去。"]]), "七月十五日　门外")

static func to_twelfth(game: Node) -> void:
	game.talk([["苍真","井沿的缺口没换，南巷也还是那条南巷。换一天，人站的地方却可能被封死。"],
		["","苍真把两个日期写在同一页，撕下蓝色的复写页，递给纱夜。她照他的习惯，把一角折了两遍。"]],
		func(): shift(game, "ch4_test", "0712", HALL, Vector2i(18,3), func():
			game.talk([["","底联上十二日的蓝字亮了起来。封板不见了，台灯照亮一张空椅子。"],
				["苍真","我进门试话筒。你们站在门槛这儿，别关门。"],
				["纱夜","我能看见你。别光说一二三，说句只有咱们这会儿才知道的话。"]]), "七月十二日　苍真"),
		func(_i: int): game.hud.show_dialogue_still(DEDUCTION), true)

static func corridor_film(game: Node, picture: TextureRect, on_signal := Callable()) -> void:
	var video := VideoStreamPlayer.new()
	video.name = "SchoolDoorFilm"
	video.stream = ECHO_FILM
	video.hide()
	picture.add_child(video)
	var touch_mode: bool = not game.hud.desktop_mode
	var caption: Label = game.hud.text_label("带轮已经停住。", GameHUD.TOUCH_FONT_SIZE if touch_mode else 16, Color.WHITE)
	caption.name = "SchoolFilmCaption"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_stylebox_override("normal", GameHUD.skin(Color("#121b24dd"), Color.TRANSPARENT, 3, 4))
	picture.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	caption.offset_left = -155 if touch_mode else -119
	caption.offset_right = 155 if touch_mode else 119
	caption.offset_top = -48 if touch_mode else -38
	caption.offset_bottom = -10
	video.play()
	var rang := false
	while is_instance_valid(video) and video.is_inside_tree() and video.is_playing():
		if video.get_video_texture() != null: picture.texture = video.get_video_texture()
		if video.stream_position >= 3.65:
			caption.text = "断线的喇叭响了两声。"
			if not rang:
				if on_signal.is_valid():
					on_signal.call()
				else:
					game.score.play_sfx("school_double")
				rang = true
		elif video.stream_position >= 1.9: caption.text = "木板挡住门缝。"
		await game.get_tree().process_frame
	if is_instance_valid(picture) and picture.is_inside_tree():
		picture.texture = SPEAKER
		caption.hide()

static func witness(game: Node) -> void:
	var phrase: String = Inquiry.phrase(game)
	var signal_state := {"played": false}
	var ring_once := func() -> void:
		if signal_state.played:
			return
		signal_state.played = true
		game.score.play_sfx("school_double")
	game.talk([["","纱夜的鞋尖始终压在门槛外沿。她眨了一下眼，门里的人和光一起不见了。"],
		["纱夜","苍真？我手还在这儿。你碰一下。","worried"],
		["", "头顶两声短响。喇叭里传出的，正是他刚才那句「" + phrase + "」"],
		["澪","我也听到了。纱夜，先把头抬起来。"],
		["纱夜","等等。我问他一句新的。"]],
		func(): remember(game,"linearCh4SilenceSeen"), func(i: int):
			var picture: TextureRect = game.hud.show_dialogue_still(SPEAKER)
			if i == 0 and not game.instant_cinematics(): corridor_film(game, picture, ring_once)
			if i == 2: ring_once.call(), true)

static func find_glasses(game: Node) -> void:
	if game.rules.flag("linearCh4Glasses"):
		game.note("镜架仍在台脚。纱夜已经拍下手记，蓝色复写页夹在地图里。先和澪一起退回门外。")
		return
	game.talk([["","两截细镜腿压在台脚。一页格纸被台灯烤得卷了边，最后一行字一直写到纸外。"],
		["纱夜","他折地图的时候总把这一角多折一下。你看，这页也一样。"],
		["","「有人若认得哪一天的门能开，根本用不着一把钥匙。听见我的话，也先问第二句。」"],
		["澪","你那张复写页还在吗？"],["纱夜","在。压痕都对得上。这半页我拍下来，眼镜放回原处。"],
		["","页脚是苍真的小字：南巷避难册另存，去书库侧门看移交牌。"]],
		func(): remember(game,"linearCh4Glasses"), func(_i: int): game.hud.show_dialogue_still(BOOTH), true)

static func finish(game: Node) -> void:
	game.talk([["","纱夜用指尖把木牌翻过来。背面写着：十六日避难登记，原册移交钟楼值守。"],
		["","她把钟楼圈在地图上，又沿着回南巷的路描了一遍。葵的名字还压在指尖底下。"],
		["纱夜","刚才我问他话，心里其实想好了。他要是嫌我烦，我就信他还在那头。"],
		["澪","留着那句话。我们去找他，也接着找陆和葵。"],
		["纱夜","嗯。我来拿地图。你照前面。"]], func():
			game.linear_preview.advance("ch4_complete")
			game.changed()
			game.linear_preview.end_chapter())

static func end_card(game: Node) -> void:
	var hud: GameHUD = game.hud
	hud.panel("第四章 · 完", false, false)
	hud.on_back = game.show_home
	hud.paragraph("门外的人", GameHUD.GOLD)
	hud.paragraph("纱夜把地图折回苍真的折痕。移交牌留下了钟楼的线索，找人的名单上又多了一个名字。")
	hud.paragraph("序章至第四章的故事到此结束。后续章节尚未开放。")
	hud.option("回看手记", game.show_journal).grab_focus()
	hud.option("重玩第四章", func():
		hud.panel("重玩第四章", false, false)
		hud.on_back = func(): end_card(game)
		hud.paragraph("从南巷重新开始第四章。本章的试音、勘查和手记会重新记录。")
		hud.option("开始重玩", func(): start(game, true))
		hud.option("返回章末", hud.on_back)
		hud.size_menu_for_touch())
	hud.option("返回标题", game.show_home)
	hud.size_menu_for_touch()
