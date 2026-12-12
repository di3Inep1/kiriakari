class_name LinearPreview
extends RefCounted

const SAVE_PATH := "user://linear-preview.json"
const Terraces := preload("res://scripts/village_terraces.gd")
const NightTrain := preload("res://scripts/night_train.gd")
const Evidence := preload("res://scripts/linear_evidence.gd")
const Investigation := preload("res://scripts/investigation_viewer.gd")
const Interlude := preload("res://scripts/linear_interlude.gd")
const Chapter3 := preload("res://scripts/linear_chapter3.gd")
const Chapter4 := preload("res://scripts/linear_chapter4.gd")
const FILM_APPROACH := Vector2i(15, 18)
const FULL_WELL := preload("res://content/dv-linear-full.png")
const DRY_WELL := preload("res://content/dv-linear-dry.png")
const BRIDGE_SHOE := preload("res://content/bridge-footprints-0715-start.png")
const BRIDGE_PRINT := preload("res://content/bridge-footprints-0715-end.png")
const CLASSROOM := {
	"pro-saya": ["proTalkedSaya", [
		["纱夜", "分你半个饭团。……墙上那张图，是你以前住的地方吧？"],
		["澪", "嗯。我找了半天，想不起来我家在哪条街。"],
		["澪", "你也没吃晚饭吧？一人一半。伞先放你那儿，回家那段路还没修好。"],
		["纱夜", "那你别又冒雨跑回来还我。"],
		["纱夜", "你说过，天黑了，姐姐会给你留盏灯。"],
		["澪", "别的都忘了，倒还记得她怎么系提灯的绳子。"],
		["纱夜", "那就慢慢找。我也想看看你以前住的地方。"],
		["澪", "好。找不到也没关系，今晚就当陪大家出去玩。"],
	]],
	"pro-riku": ["proTalkedRiku", [
		["葵", "陆，你这相机绳上怎么还挂了个迷你相机？还配了条花布带。"],
		["陆", "你拧拧它的镜头。看，里面那颗星会跟着转。"],
		["葵", "咦，还真能转！……等等，你刚才顺手录下来了？"],
		["陆", "嗯。再转一下，我给你拍个特写。"],
		["葵", "到底拍挂饰还是拍我啊？"],
		["陆", "挂饰。你一直在挡镜头。"],
		["澪", "陆，你的镜头盖又搁在桌上了。"],
		["葵", "我给你收着？上次找了半天，结果就在窗台上。"],
		["陆", "别，我自己收。这次保证不丢。"],
		["葵", "那今晚也给我拍一张吧。不是挂饰，是我。"],
		["陆", "行。等到了镇上，找个好看的地方。"],
		["葵", "说好了啊。"],
	]],
	"pro-aoi": ["proTalkedAoi", [
		["葵", "刚才我踩椅子贴地图让老师撞见了，随口糊弄说是地理作业。"],
		["澪", "他信了？"],
		["葵", "真信了，还让我下周交呢。……今晚你可得帮我多拍两张凑数啊。"],
		["澪", "拍照可以。作业你自己写。"],
		["葵", "好嘛。那你帮我想个题目，总可以吧？"],
		["葵", "我还存了几张山里的照片。有一张特别怪，等大家过来一起看。"],
	]],
	"pro-soma": ["proTalkedSoma", [
		["苍真", "带这张图就够了。我把回程安排写在背面了。"],
		["澪", "图书室借来的，你敢往上写？"],
		["苍真", "复印的。葵一拿出红笔，我就把原图收起来了。"],
		["苍真", "车站在镇子西北，下去是下街。南边还有一座桥。先认好路，别走散了。"],
		["澪", "你把地图收好。万一手机没信号，还得靠它。"],
	]],
}
const ACTORS := {
	"linear-mio": ["澪", 0], "linear-nagi": ["凪婆婆", 3], "linear-riku": ["陆", 5],
	"linear-soma": ["苍真", 6], "linear-saya": ["纱夜", 7], "linear-aoi": ["葵", 8], "linear-miko": ["红白身影", 1],
}
const FOG_GREETING := {
	"town-saya": ["纱夜", "是你的灯吗？澪，我摸着墙走了几步，回头就找不到门了。", "worried"],
	"town-aoi": ["葵", "澪！先别把灯转开。我刚跑过来的时候还以为前面是条路。", "startled"],
	"town-soma": ["苍真", "我在这儿。站稳，别踩到路边。你看见陆了吗？", "worried"],
}

# Keep this route's events and dialogue together while the original journey is playable.
var game: Node
var rules: StoryRules

func _init(owner: Node) -> void:
	game = owner
	rules = owner.rules

func step() -> String:
	return rules.state.get("linear_step", "")

func valid_save(raw: Variant) -> bool:
	var candidate := StoryRules.new(rules.maps, rules.zone_defs)
	return candidate.restore(raw) and candidate.linear_active()

func show_menu() -> void:
	var saved: Variant = SaveFile.read(SAVE_PATH, valid_save)
	game.hud.panel("章节与存档", false, false)
	game.hud.on_back = game.show_home
	game.hud.paragraph("从放学后的约定玩到第四章《门外的人》。日期随剧情推进，分头行动时会接手同伴。")
	if saved != null:
		game.LinearInventory.save_card(game, saved)
		game.hud.option("继续试玩", continue_saved)
	game.hud.option("开始试玩" if saved == null else "重新试玩", func():
		if saved == null:
			start()
			return
		game.hud.panel("重新试玩", false, false)
		game.hud.on_back = show_menu
		game.hud.paragraph("重新开始会替换这份试玩进度。")
		game.hud.option("确认重新开始", start)
		game.hud.option("返回", show_menu))
	game.hud.option("返回标题", game.show_home)

func continue_saved() -> void:
	var saved: Variant = SaveFile.read(SAVE_PATH, valid_save)
	if saved != null and rules.restore(saved):
		game.begin_play(false)
	else:
		show_menu()
		game.hud.paragraph("无法读取这份存档，可以开始新的旅程。")

func start() -> void:
	rules.reset()
	rules.state.linear_step = "arrival"
	game.begin_play(true)

func advance(next: String, era := "") -> void:
	rules.state.linear_step = next
	if not era.is_empty():
		rules.unlock_era(era)
		rules.state.era = era
		rules.state.phase = "present" if era == "present" else "echo"

func area_label(area: String) -> String:
	if step() == "interlude":
		return area + " · 童年"
	if step() == "ch3_interlude" and not rules.flag("linearCh3WindowMemory"):
		return "东檐民居 · 童年"
	if rules.state.zone in ["prologue-school", StoryRules.MioRoom.ID, "prologue-train"]:
		return area
	var date := "现世"
	if rules.in_fog_hunt():
		date = "???"
	elif rules.active_era() == "0715":
		date = "日期未明" if date_uncertain() or step() == "ch3_confirm" else "07·15"
	elif rules.active_era() == "0716":
		if step() == "ch3_confirm": date = "日期未明"
		elif step().begins_with("ch3_"): date = "07·16 · 祭后"
		else: date = "07·16" if knows_festival_date() else "日期未明"
	elif rules.active_era() == "0712":
		date = "07·12"
	return area + " · " + date

func date_uncertain() -> bool:
	# Older calendar saves and saves past Nagi's conversation already know the date.
	return rules.flag("linearPhotoTouched") and step() in ["search_riku","dry_well","ask_water"]

func overlay_object(action: String, label: String, x: int, y: int, character := -1) -> Dictionary:
	var entry := {"id": action, "action": action, "name": label, "x": x, "y": y,
		"cells": [[x, y]], "focusAt": [x * 32 + 16, y * 32 + 28], "mark": "inspect"}
	if character >= 0:
		entry.character = character
		entry.facing = 0
		entry.mark = "talk"
	return entry

func zone_overlay(zone: Dictionary) -> Dictionary:
	if step() in StoryRules.SCHOOL_STEPS:
		return Chapter4.zone_overlay(game, zone)
	if step().begins_with("ch3_"):
		return Chapter3.zone_overlay(game, zone)
	var zone_id: String = rules.state.zone
	if zone_id == StoryRules.MioRoom.ID:
		return StoryRules.MioRoom.zone_overlay(zone, rules.state.flags)
	if zone_id not in ["prologue-school", "prologue-train", "station", "station-office", "town", "town-workshop", Terraces.SLOPE, "village-upper"]:
		return zone
	var result := zone.duplicate()
	if zone_id == "prologue-train":
		var fog := NightTrain.on_fog_line(rules.state.flags)
		result.name = "雾灯线 · 深夜末班电车" if fog else "山线 · 末班电车"
		result.sub = "车里只剩他们五个。" if fog else "暖灯下，还有几位晚归的乘客。"
	if zone_id == "station-office":
		result.name = "站务室"
	if zone_id == "town":
		result.name = "下街"
	var objects: Array = []
	for entry: Dictionary in zone.objects:
		var action: String = entry.action
		if step() == "interlude" or (step() == "interlude_search" and action not in ["well", "save-lantern"]):
			continue
		if entry.has("character") and not rules.linear_base_actor_visible(zone_id, action, rules.active_era()):
			continue
		if zone_id == "village-upper" and action == "go-village-shrine" and rules.shrine_stairs_sealed():
			objects.append(Terraces.point("shrine-fog","参道上的雾",Terraces.SHRINE_FOG.x,Terraces.SHRINE_FOG.y,"inspect",1))
			continue
		if zone_id == Terraces.SLOPE and action == "go-station" and rules.station_slope_sealed():
			objects.append(slope_fog_object())
			continue
		if zone_id == "station-office" and action == "ticket-0716":
			var counter := entry.duplicate()
			counter.focusAt = [215,133]
			if rules.flag("ticketFound"):
				counter.name = "售票台上的打孔机"
				counter.mark = "scenery"
			objects.append(counter)
			continue
		if zone_id == "station-office" and action == "office-locker":
			var locker := entry.duplicate()
			locker.cells = [[1,7],[1,8]]
			locker.x = 1
			locker.focusAt = [48,247]
			objects.append(locker)
			continue
		if zone_id == "station-office" and action == "office-empty-shelf":
			var shelf := entry.duplicate()
			shelf.cells = [[8,3],[9,3]]
			shelf.y = 3
			shelf.focusAt = [288,91]
			objects.append(shelf)
			continue
		if zone_id == "station-office" and action == "office-luggage":
			var luggage := entry.duplicate()
			luggage.cells = [[10,3]]
			luggage.x = 10
			luggage.y = 3
			luggage.focusAt = [337,106]
			objects.append(luggage)
			continue
		if zone_id == "station-office" and action == "old-lantern":
			var lantern := entry.duplicate()
			lantern.focusAt = [160,97]
			objects.append(lantern)
			continue
		if zone_id == "station-office" and action == "office-window":
			var pane := entry.duplicate()
			pane.cells = [[2,2],[3,2],[6,2],[7,2]]
			objects.append(pane)
			continue
		if zone_id == "station" and action == "go-station-office":
			var entrance := entry.duplicate()
			entrance.name = "进入站务室"
			objects.append(entrance)
			continue
		if zone_id == "station" and action == "date":
			var board := entry.duplicate()
			board.focusAt = [368,263]
			if step() != "arrival":
				board.name = "站台时刻表"
			objects.append(board)
			continue
		if (zone_id == "station" and action == "go-town") or (zone_id == "town" and action == "go-station"):
			var street := entry.duplicate()
			street.name = "下坡 · 下街方向" if zone_id == "station" else "上坡 · 车站方向"
			street.action = "go-" + Terraces.SLOPE
			objects.append(street)
			continue
		if zone_id == "town-workshop" and action == "workbench" and step() == "workshop" and rules.flag("linearWorkshopKnotReady"):
			var bench := entry.duplicate()
			bench.name = "系紧提灯的红绳"
			bench.mark = "inspect"
			objects.append(bench)
			continue
		if zone_id == "town-workshop" and action == "go-town":
			var exit_town := entry.duplicate()
			exit_town.name = "返回下街"
			objects.append(exit_town)
			continue
		if zone_id == "prologue-school" and action == "go-prologue-train":
			objects.append(entry.merged({"action":"go-" + StoryRules.MioRoom.ID, "name":"离开教室 · 回家"}, true))
			continue
		if zone_id == "prologue-school" and action == "pro-mio-desk":
			var desk_entry := entry.duplicate()
			desk_entry.name = "靠窗的课桌"
			objects.append(desk_entry)
			continue
		if zone_id == "prologue-school" and action == "pro-window":
			var window := entry.duplicate()
			window.cells = [[2,2],[3,2],[4,2],[5,2],[6,2]]
			objects.append(window)
			continue
		if zone_id == "prologue-train":
			if action == "go-station-from-train":
				var door := entry.duplicate()
				door.cells = [[8,8],[9,8]]
				door.y = 8
				door.focusAt = [288,251]
				door.focusOnArt = true
				if not rules.flag("linearTrainArrived"):
					door.mark = "scenery"
					door.name = "行驶中的车门"
				objects.append(door)
				continue
			if action == "trn-window":
				var window := entry.duplicate()
				window.cells = [[3,3],[11,3],[14,3]]
				objects.append(window)
				continue
		if zone_id == "town":
			if action in ["sw-rockslide","se-rockslide"] and rules.active_era() == "0716":
				continue
			if action == "sw-rockslide":
				objects.append(entry.merged(Terraces.south_wall(action, entry.name), true))
				continue
			if action == "go-town-se-shop":
				objects.append(Terraces.point("village-shop-window","窗边的旧碟",29,23))
				continue
			if action == "go-shrine":
				objects.append(Terraces.point("go-village-lane","上坡 · 坡中巷",18,2,"exit",1))
				continue
			if action in ["go-river", "go-archive"]:
				var crossing := Terraces.fog_crossing(action)
				if action == "go-river" and step() in ["river_water", "deliver"]:
					crossing.merge({"id":"linear-bridge", "action":"linear-bridge", "name":"渡灯桥西桥头的细沙"}, true)
				objects.append(crossing)
				continue
			if action == "go-town-workshop" and step() in ["aftermath", "discovery", "complete"]:
				if step() != "aftermath" or rules.flag("linearShutterSearched"):
					continue
				var door := entry.duplicate()
				door.name = "敲制灯铺的门"
				door.mark = "inspect"
				objects.append(door)
				continue
			if action == "well":
				var well_entry := entry.duplicate()
				well_entry.name = "干涸的石井" if rules.active_era() == "0715" else "涨水的石井"
				if step() in ["bucket_search", "dry_well", "film"]:
					# Use the same north-side approach for all three views of the well.
					well_entry.cells = [[15, 19]]
				if step() == "bucket_search" and rules.flag("linearCheckedRope") and not rules.flag("linearFirstRecording"):
					well_entry.name = "用 DV 拍下井水"
				elif step() == "dry_well":
					well_entry.name = "对照 DV 画面"
				elif step() == "film":
					well_entry.name = "架好 DV"
				elif step() == "aftermath":
					well_entry.name = "在井边喊陆"
				elif step() == "discovery":
					well_entry.name = "细看石沿的缺口"
				objects.append(well_entry)
				continue
		objects.append(entry)
	if zone_id == "town" and step() == "river_water":
		objects.append(overlay_object("linear-east-river", "东河浅水处", 34, 17))
	if zone_id == "town-workshop":
		var socket := Terraces.point("workshop-socket", "陆留在炉边的手机" if rules.workshop_phone_charging() else "炉边的插座", 3, 6)
		socket.focusAt = [112,198]
		objects.append(socket)
	var staged_actors := rules.linear_staged_actors(zone_id)
	for action: String in staged_actors:
		var tile: Vector2i = staged_actors[action]
		var cast_id := action.replace("trn-","linear-") if zone_id == "prologue-train" else action
		if action == "st-saya":
			cast_id = "linear-saya"
		var label: String = "店里的婆婆" if action == "linear-nagi" and step() == "workshop" and not rules.flag("linearWorkshopKnotReady") else ACTORS[cast_id][0]
		var actor := overlay_object(action, label, tile.x, tile.y, ACTORS[cast_id][1])
		if zone_id == "station-office":
			actor.facing = 2
		elif action == "st-saya":
			actor.facing = 1
		elif zone_id == "prologue-train":
			actor.facing = {"trn-riku":2,"trn-saya":1,"trn-aoi":1,"trn-soma":3}[action]
		objects.append(actor)
	if zone_id == "prologue-train":
		objects.append_array(NightTrain.seat_objects(NightTrain.on_fog_line(rules.state.flags)))
	if zone_id == "town-workshop" and step() == "calendar":
		var desk := "灯骨下的垫纸" if rules.active_era() == "0716" else "回放 DV"
		objects.append(overlay_object("linear-calendar", desk, 3, 3))
	result.objects = objects
	return result

func before_travel(target: String) -> bool:
	if step() in StoryRules.SCHOOL_STEPS:
		if Chapter4.can_travel(rules, target): return false
		game.hud.show_notice(rules.objective())
		return true
	if step().begins_with("ch3_"):
		if Chapter3.can_travel(rules, target):
			return false
		game.hud.show_notice(rules.objective())
		return true
	if target in ["town-se-shop", "shrine-hall"]:
		return true
	if step() == "station" and rules.state.zone == "station" and target == Terraces.SLOPE and rules.flag("ticketPunched") and not rules.flag("linearTimetableRead"):
		game.talk([["纱夜", "等一下。苍真说咱们明早坐第一班，可到底是几点？我们看一眼再下去。"]],
			func(): timetable(false, func(): ask_ren_about_return(func(): game.change_zone(target))))
		return true
	if step() in ["interlude", "interlude_search"] and target != rules.state.zone:
		game.hud.show_notice(rules.objective())
		return true
	if step() == "calendar" and rules.state.zone == "town-workshop":
		game.hud.show_notice("先把 DV 还给陆。")
		return true
	if rules.state.zone == Terraces.SLOPE and target == "station" and rules.station_slope_sealed():
		inspect_slope_fog()
		return true
	if rules.state.zone == Terraces.SLOPE and target == "town" and step() == "station":
		advance("workshop")
	elif target == "town-workshop" and step() in ["aftermath", "discovery", "complete"]:
		if step() == "aftermath" and not rules.flag("linearShutterSearched"):
			closed_workshop()
		return true
	elif (rules.state.zone == "town" and target == "station") or (rules.state.zone == "station" and target == "town"):
		game.change_zone(Terraces.SLOPE)
		return true
	return false

func after_travel(previous: String) -> void:
	if step() in StoryRules.SCHOOL_STEPS:
		Chapter4.after_travel(game, previous)
		return
	if step().begins_with("ch3_"):
		Chapter3.after_travel(game, previous)
		return
	if previous == "station" and rules.state.zone == "station-office" and step() == "arrival" and not rules.saya_visited_office():
		rules.state.flags.linearOfficeVisited = true
		game.save()
		game.in_cutscene = true
		game.clear_input()
		game.map.walk_actor("linear-saya", [Vector2i(5,8), Vector2i(5,5), StoryRules.SAYA_AT_CABINET], 2, 1.05, game.instant_cinematics(), func():
			game.in_cutscene = false
			game.update_focus())
	if previous == "station" and rules.state.zone == Terraces.SLOPE and step() == "station" and not rules.flag("linearSlopeWalked"):
		rules.state.flags.linearSlopeWalked = true
		game.save()
		game.talk([["葵","陆，看脚下。栏杆到那盏灯就拐弯了。"],
			["陆","看见了。等会儿要是往回走，我就认这盏灯。"]])
	if previous == Terraces.SLOPE and rules.state.zone == "town" and step() == "aftermath" and searches_complete():
		search_handover(false,true)
	elif previous == Terraces.SLOPE and rules.state.zone == "town" and step() == "workshop" and not rules.flag("linearStreetGreeting"):
		rules.state.flags.linearStreetGreeting = true
		game.save()
		game.talk([
			["陆", "终于下来了。……这么多房子，怎么连个出来的人都没有？"],
			["葵", "都这个点了，可能早就睡了吧。可刚才连只狗叫都没听见。"],
			["苍真", "图上这条街直通东河，南边的渡灯桥也能出镇。先在附近找人问问。"],
			["澪", "北边这段坡……我小时候在这儿摔过一跤。"],
			["纱夜", "慢一点，石板上都是水。你还记得那时候是怎么回家的吗？"],
			["澪", "……不太记得了。"],
		])
	if previous == "town" and rules.state.zone == "town-workshop" and step() == "bucket_search" and rules.flag("linearFirstRecording"):
		return_with_recording()

func knows_festival_date() -> bool:
	return rules.flag("linearTimetableRead") or rules.flag("linearFestivalNoticeRead") or rules.flag("linearWorkshopDate")

func cut_to(zone: String, after: Callable, tile := Vector2i(-1, -1)) -> void:
	game.change_viewpoint(func(): game.change_zone(zone, tile, true), after)

func terrace_arrival(destination: String) -> void:
	if step() != "search_riku":
		return
	if destination == "village-upper":
		rules.state.flags.linearSearchedUpper = true
	elif destination == "village-lane" and rules.flag("linearSearchedUpper") and not rules.flag("linearSayaHint"):
		rules.state.flags.linearSayaHint = true
		game.talk([["纱夜","刚才上面那家店，窗里好像有张这条坡的照片。你看见了吗？"]])

func ask_saya() -> void:
	if rules.flag("linearWindowWiped"):
		game.talk([["纱夜", "玻璃已经擦清了。回照相馆看看？照片里的石阶，就是咱们刚走过的那段。"]])
		return
	var hint := "陆还没回来。北坡有几户人家，去那边问问吧。"
	match rules.state.zone:
		"village-lane": hint = "这几户门都关着。东头还有段台阶，要不要再往上找找？"
		"village-upper": hint = "参道上听不见人声。去右边照相馆的屋檐下看看吧。" if rules.flag("linearShrineFogHeard") else "右边那间照相馆，好像还挂着以前的街景。"
	game.talk([["纱夜",hint]])

func street_photo(freshly_wiped := false) -> void:
	if rules.active_era() != "0716":
		game.note("橱窗里摆着几张旧街景。")
		return
	var searching := step() == "search_riku"
	var wiped := searching and rules.flag("linearWindowWiped")
	if step() == "workshop" and not rules.flag("linearWindowSeen"):
		rules.state.flags.linearWindowSeen = true
		game.save()
	var hud: GameHUD = game.hud
	hud.panel("照相馆 · 临街的橱窗", false, false, false, null, false, false, true)
	hud.on_back = hud.close
	var photo := preload("res://content/investigation/village-window-unpointed.webp")
	if wiped:
		inspect_window_picture(hud, photo, freshly_wiped)
	else:
		var stairs := AtlasTexture.new()
		stairs.atlas = photo
		stairs.region = Rect2(620, 655, 560, 210)
		hud.illustration(stairs, clampf(hud.root.size.y * .30, 90, 200))
		hud.paragraph("檐下的雨水顺着玻璃往下淌。只有贴近窗台的几级石阶看得清。")
		if searching:
			hud.paragraph("澪敲了敲门，叫了两声陆。店里没有回应，隔着玻璃只看得见陈列的旧照片。")
			hud.paragraph("纱夜摸出炉边的干布。「先在檐下等一等。你刚才看的就是这张？我擦开一点。」" if rules.flag("linearWindowSeen") else "纱夜摸出炉边的干布。「先在檐下等一等。这照片上的石阶，像不像咱们刚走过的？」")
			hud.option("请纱夜擦开玻璃", wipe_photo, false, hud.footer).grab_focus()
	var leave := hud.option("离开橱窗", hud.close, false, hud.footer)
	if not searching: leave.grab_focus()
	hud.size_menu_for_touch()

func inspect_window_picture(hud: GameHUD, photo: Texture2D, freshly_wiped: bool) -> void:
	var frame := AspectRatioContainer.new()
	frame.ratio = photo.get_size().aspect()
	frame.custom_minimum_size.y = clampf(hud.root.size.y * .49, 150, 360)
	hud.body.add_child(frame)
	var picture := TextureRect.new()
	picture.texture = photo
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)
	if freshly_wiped and not game.instant_cinematics():
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://scripts/photo_glass.gdshader")
		picture.material = glass
		var wipe := picture.create_tween()
		wipe.tween_method(func(t: float): glass.set_shader_parameter("cleared",t), 0.0,1.0,.75)
		wipe.tween_callback(func(): picture.material = null)
	var note := hud.text_label("玻璃擦清了。照片里的石阶通向树后，澪凑近一些，想认出坡上的屋子。", 16)
	hud.body.add_child(note)
	var tree := photo_spot(picture, "树梢", Rect2(.25,.10,.30,.33), func():
		note.text = "澪记得这棵树。小时候，雨落在树叶上的声音，比落在瓦上轻。")
	var roof := photo_spot(picture, "树下", Rect2(.29,.44,.21,.24), func():
		if not game.in_cutscene:
			game.show_cg("linearPhoto", recognize_photo, true))
	var stairs := photo_spot(picture, "石阶", Rect2(.34,.69,.39,.23), func():
		note.text = "石阶右边缺了一小块。她们刚刚就是从这里走上来的。")
	for spot: Button in [tree, roof, stairs]:
		# Text entries use the same observation and recognition callbacks as the picture.
		var entry := hud.option(spot.tooltip_text, func(): spot.pressed.emit(), false, hud.footer)
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	tree.focus_neighbor_bottom = tree.get_path_to(roof)
	roof.focus_neighbor_top = roof.get_path_to(tree)
	roof.focus_neighbor_bottom = roof.get_path_to(stairs)
	stairs.focus_neighbor_top = stairs.get_path_to(roof)
	tree.grab_focus()

func photo_spot(picture: Control, label: String, bounds: Rect2, selected: Callable) -> Button:
	var spot := Button.new()
	spot.flat = true
	spot.tooltip_text = label
	spot.accessibility_name = label
	spot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	picture.add_child(spot)
	spot.set_anchor(SIDE_LEFT, bounds.position.x)
	spot.set_anchor(SIDE_TOP, bounds.position.y)
	spot.set_anchor(SIDE_RIGHT, bounds.end.x)
	spot.set_anchor(SIDE_BOTTOM, bounds.end.y)
	spot.offset_left = 0
	spot.offset_top = 0
	spot.offset_right = 0
	spot.offset_bottom = 0
	spot.pressed.connect(selected)
	return spot

func wipe_photo() -> void:
	if step() != "search_riku" or rules.active_era() != "0716" or rules.state.zone != "village-upper" or game.focused.get("action") != "village-photo":
		return
	if "dryCloth" not in StoryRules.Party.gear(rules.state, StoryRules.Party.SAYA): return
	if rules.flag("linearWindowWiped"):
		street_photo()
		return
	rules.state.flags.linearWindowWiped = true
	game.save()
	street_photo(true)

func recognize_photo() -> void:
	if step() != "search_riku" or rules.active_era() != "0716" or not rules.flag("linearWindowWiped") or rules.flag("linearPhotoTouched"):
		return
	rules.state.flags.linearPhotoTouched = true
	advance("search_riku","0715")
	game.score.play_sfx("era")
	game.changed()
	photo_aftermath()

func photo_aftermath() -> void:
	game.talk([
		["澪","那一小块红屋顶……好像是我家。"],
		["","隔着玻璃，指尖像碰到车票时一样烫了一下。"],
		["纱夜","……你也听见了？"],
		["澪","什么？"],
		["纱夜","刚才那么大的雨。"],
	],func(): game.change_viewpoint(func():
		advance("dry_well")
		rules.state.zone = "town"
		place_player(Vector2i(15,17),0)
		game.changed()
		game.map.update_view(Vector2(game.from),0,-1,rules,0.0),
		func(): game.talk([["陆","一条街都找遍了……咦，井上那根绳子怎么垂下去了？"]])))

func ask_nagi() -> void:
	game.talk([
		["陆","婆婆，桶找到了。可井里的水……"],
		["凪婆婆","小伙子，你找哪家？"],
		["", "陆转头望向炉边。插座还在，凳面上只有一道划痕。"],
		["陆","我手机就搁在这儿的。……刚才我还帮您扎灯骨呢。"],
		["凪婆婆","你是来帮忙糊灯的？明晚放灯，我正愁赶不及呢。"],
		["陆","明晚才十六号？那今天是……十五号？"],
		["凪婆婆","是啊。你还要打水？"],
		["", "陆低头看了眼 DV，手指停在回放键上。刚才那段雨声还在。"],
		["凪婆婆","脸色怎么这么白？要不要坐会儿？"],
		["陆","没事……我可能记岔了。刚才答应帮您打水。"],
		["凪婆婆","我们这儿好久没下雨了。井早干了，得去村东头的河里。"],
		["凪婆婆","走有石阶的那边。青石上滑，半桶就够了。"],
		["陆","好，半桶。我沿原路回来。"],
	],func():
		rules.state.flags.linearEmptySocketSeen = true
		advance("river_water")
		game.changed(rules.objective()), func(line: int):
			if line == 2:
				game.map.set_interaction_marks_visible(false)
				game.map.set_cinematic_focus(true, Terraces.CHARGER_FOCUS, 2.35, game.instant_cinematics())
			elif line == 4:
				game.map.set_interaction_marks_visible(true)
				game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, game.instant_cinematics()))

func deliver_water() -> void:
	game.talk([
		["陆","水打来了。我给您搁脚边。"],
		["凪婆婆","辛苦了。等明晚点起来，你也来看看。"],
		["陆","（那我刚才拍的……是明天的井？）", "worried"],
	],func():
		rules.state.items.erase("waterJar")
		advance("film")
		cut_to("town", reunite_at_workshop, Vector2i(7,9)))

func bridge_recollection() -> Array:
	if not rules.flag("linearBridgeChecked"):
		return []
	return [
		["陆", "我刚在桥头喊了好几声。你们听见没有？"],
		["纱夜", "没听见。我们也一路在喊你啊。" if rules.flag("linearPhotoTouched") else "我一直在铺子里，一声都没听见。"],
	]

func reunite_at_workshop() -> void:
	game.talk([
		["纱夜","陆！我们找你都找到上街去了。", "worried"],
		["澪","雨停的时候，你在哪儿？"],
		["陆","街南。……你们那儿也是一下就停的？"],
	] + bridge_recollection() + [
		["澪","你袖口还在滴水。"],
		["陆","桶是从干井里提上来的，水却是去河里打的。婆婆也不记得我了，说今天十五号，明晚才放灯。", "worried"],
		["纱夜","十五号？可她刚才说今晚放灯……连这块布都是她递给我的。", "worried"],
		["澪","先别急着认这个日期。会不会是她记岔了？"],
		["陆","我也这么想。可井水和绳子一起变了，DV 里刚拍的那段还在。"],
		["纱夜","葵和苍真从桥头回来，得有人在这儿接他们。"],
		["陆","我只去街南的井，拍同一个位置，就回来。两段放在一起，等大家回来一块儿看。"],
		["澪","我提灯到街角。你站到井沿上，我一抬头就看得见。"],
		["纱夜","好，我守铺门。陆，你拍完记得朝灯挥一下手。"],
		["陆","嗯。你看着我，我看着灯。"],
	], func():
		game.map.walk_actor("linear-mio", [StoryRules.MIO_AT_FILM_CORNER], 0, 0, true)
		offer_return_to_well(), func(line: int):
		if line == 0:
			game.map.walk_actor("linear-mio", [Vector2i(8,10)], 1, 0, true)
		elif line == 10 + bridge_recollection().size():
			game.map.walk_actor("linear-mio", [Vector2i(8,10),Vector2i(8,13),Vector2i(13,13),StoryRules.MIO_AT_FILM_CORNER], 0, 1.7, game.instant_cinematics()))

func classroom_agreement() -> void:
	game.talk([["", "五个人围到后墙的地图前。葵划开手机，找出一张从山上拍下来的照片。"]], func():
		Investigation.phone_photo(game, classroom_discussion))

func classroom_discussion() -> void:
	game.talk([
		["葵", "你们看，山顶都露在外面，中间这一团白就是雾灯町。"],
		["陆", "放大一点。……镇子里几乎什么都看不清。"],
		["葵", "发照片的人管这团雾叫「茧」。你看，从这头一直裹到那头。"],
		["苍真", "山谷里起雾很平常。光看这张照片，谁也不知道下面有什么。"],
		["陆", "今晚去对面山坡拍一张，说不定就知道了。"],
		["苍真", "夜里可别往没路的山上爬。到了镇上再说。"],
		["葵", "好啦。澪，末班车到这儿，雾灯站。你真想回去看看？"],
		["纱夜", "你要是不想去，我们换个地方也行。"],
		["澪", "想。也许走到那条街上，我就认得回家的路了。"],
		["苍真", "那就今晚在站台碰头，明早坐第一班车回来。"],
		["陆", "我带 DV。葵，你记得把照片存下来。"],
		["纱夜", "下车以后我跟澪走。"],
		["葵", "行，五个人都去！"],
		["澪", "先说好。要是有人想回来，大家就一起回来。"],
	], func():
		# show_cg saves on opening. Resuming here must not replay the agreement.
		rules.state.flags.proAgreed = true
		rules.add_unique(rules.state.seen, "pro-board")
		game.show_cg("prologueClassroom", func():
			game.hud.close()
			game.changed()
			game.score.play_sfx("step_wood")
			game.talk([["纱夜", "澪，我在楼下等你。别忘了拿书包。"]]), true))

func interact(action: String) -> bool:
	if step() in StoryRules.SCHOOL_STEPS:
		return Chapter4.interact(game, action)
	if rules.state.zone == StoryRules.MioRoom.ID:
		return StoryRules.MioRoom.interact(game, action)
	if step().begins_with("ch3_"):
		return Chapter3.interact(game, action)
	if step() == "interlude":
		return true
	if step() == "interlude_search" and action != "save-lantern":
		Interlude.interact(game, action)
		return true
	if rules.in_fog_hunt():
		if FOG_GREETING.has(action):
			rejoin_in_fog(action)
			return true
		return false
	if CLASSROOM.has(action):
		var scene: Array = CLASSROOM[action]
		if rules.flag("proAgreed"):
			game.hud.show_notice(rules.objective())
			return true
		if rules.flag(scene[0]):
			var repeat_lines := {
				"pro-saya": ["纱夜", "你去和陆他们也说一声吧，我把饭团纸先折起来。"],
				"pro-riku": ["陆", "这带子挂这儿正合适。等会儿把照片也拍进 DV 里备个底。"],
				"pro-aoi": ["葵", "还有人写「进去的东西会被茧吞掉」。底下都在问他丢了什么，他一条也没回。你一会儿看看那张图。"],
				"pro-soma": ["苍真", "车次我抄在背面了，先把大家都叫过来确认一遍时间。"],
			}
			game.talk([repeat_lines[action]])
			return true
		var staging := Callable()
		if action == "pro-riku":
			staging = game.map.stage_charm(game.from, game.instant_cinematics())
		var finish := func(): game.actions.finish_classmate_talk(scene[0], action)
		var show := func():
			match action:
				"pro-riku": Investigation.charm_item(game, false, finish)
				"pro-soma": Investigation.map_document(game, finish)
				_: finish.call()
		game.talk(scene[1], show, staging)
		return true
	if action == "pro-board" and (rules.flag("proAgreed") or not rules.classmates_to_talk_to().is_empty()):
		Investigation.map_document(game)
		return true
	if action == "go-" + Terraces.SLOPE or (rules.state.zone == Terraces.SLOPE and action in ["go-station","go-town"]):
		game.change_zone(action.trim_prefix("go-"))
		return true
	if action.begins_with("go-village-") or (action == "go-town" and rules.state.zone == "village-lane"):
		var destination := action.trim_prefix("go-")
		cut_to(destination, func(): terrace_arrival(destination), Vector2i(18,3) if destination == "town" else Vector2i(-1,-1))
		return true
	if action in ["old-lantern", "toolbox", "lighting-table"] and step() == "arrival":
		game.note("光从售票台那边透过来。先看看还有没有回去的车。")
		return true
	if action in ["go-river", "go-archive"] and rules.state.zone == "town":
		inspect_bridge_fog(action)
		return true
	if action.begins_with("go-") and action.trim_prefix("go-") not in StoryRules.LINEAR_ZONES and action != "go-station-from-train":
		var block_msg := "先别走远。"
		if action == "go-river" and step() == "river_water":
			block_msg = "河边的浅滩就在街东头，不用过桥。"
		elif step() == "workshop":
			block_msg = "桥那头看不清路，大家先别过桥。" if action == "go-river" else "还不清楚这里的路，先在附近看看。"
		elif step() == "film":
			block_msg = "先去井边把干井拍下来。"
		elif step() in ["bucket_search", "dry_well", "ask_water", "river_water", "deliver"]:
			block_msg = "先忙完婆婆交代的水再说。"
		elif step() in ["aftermath", "discovery"]:
			block_msg = "雾还没散透，先别走远。"
		game.hud.show_notice(block_msg)
		return true
	match action:
		"pro-mio-desk": game.note("靠窗的课桌上摊着翻开的笔记本，水笔搁在纸页左侧。抽屉里压着本合上的速写本。")
		"pro-bookshelf": game.note("木书架顶上搁着一只旧地球仪，底层塞着本县的乡土地理图册。")
		"pro-broom": game.note("扫除用具柜旁靠着长柄扫帚和废纸篓。窗外天暗下来，空气里有点潮。")
		"pro-window": game.note("晚霞正一点点沉到山脊后面。远山那头飘着一片低低的白雾，天色看着快下雨了。")
		"pro-blackboard": game.note("黑板右下角还留着今天的值日表。粉笔槽里有半截红粉笔，旁边的板擦还没收。")
		"shed-lanterns": game.note("墙角叠着防雨帆布和几盏铁道信号灯，玻璃罩擦得很干净。")
		"village-photo": street_photo()
		"slope-fog": inspect_slope_fog()
		"slope-rail":
			if step() == "station":
				game.talk([["陆","栏杆在这儿折了一下。我拍个路标，回去认这盏灯。"]])
			elif StoryRules.Party.SAYA in StoryRules.Party.members(rules.state):
				game.talk([["纱夜","是那盏灯。澪，你听，往上的脚步声到这儿就断了。"]])
			else:
				game.note("铁栏在坡灯下折了个弯。")
		"shrine-fog": inspect_shrine_fog()
		"village-shop-window": game.note("木窗支着。几只旧碟摞在窗沿，旁边搁着一只碗。")
		"village-rail":
			if step() == "search_riku":
				game.talk([["","鞋底在湿石头上滑了一下。纱夜伸手扶住澪。"],
					["纱夜","慢一点。上次也是在这儿摔的？"],["澪","嗯。一下雨，这块石头就特别滑。"]])
			else:
				game.note("岩缝里挂着水珠。再往下，草叶遮住了路。")
		"village-eaves": game.note("风铃的纸尾缠在了檐钩上，一动也不动。")
		"village-tree": game.note("从这里看下去，半条街都藏在树荫里。")
		"village-view": game.note("坡下传来水声。澪探头望了望，岩台一层压着一层，看不见河。")
		"village-hall": game.note("拜殿的木门合着。檐下留了双草鞋。")
		"village-lookout":
			if step() == "search_riku":
				game.talk([["澪","那棵树……从这里看，树冠都快盖住半条上街了。"],
					["纱夜","右边那扇窗还亮着。下去看看？"]])
			else:
				game.note("从石阶顶往下看，上街的老树旁边露出一角照相馆的屋檐。")
		"village-basin": game.note("石槽里落满了杉叶。竹勺倒扣在边上。")
		"trn-riku", "trn-soma", "trn-saya", "trn-aoi": train_talk(action)
		"trn-paper", "trn-family", "trn-earphones", "trn-laptop":
			game.map.set_focus("", Vector2i.ZERO)
			game.talk(NightTrain.RIDER_LINES[action], game.update_focus)
		"trn-empty-seat":
			game.map.set_focus("", Vector2i.ZERO)
			game.note("一排空座随着车厢轻轻摇晃。方才翻报纸的声音已经听不见了。", game.update_focus)
		"trn-window":
			if rules.flag("linearTrainArrived"):
				game.note("澪用袖口擦出一小块亮处。玻璃那头，站台的灯一动不动。")
			else:
				train_talk("trn-riku")
		"go-station-from-train": arrive()
		"ticket-0716": ticket()
		"date": timetable()
		"notice": festival_notice()
		"ren", "station-gate": station_gate(action)
		"linear-nagi": workshop()
		"workshop-socket":
			if rules.workshop_phone_charging():
				game.note("线插得很牢。陆的手机搁在小凳上，离炉火有一掌远。")
			elif rules.active_era() == "0715":
				rules.state.flags.linearEmptySocketSeen = true
				game.save()
				game.note("凳面那道划痕还在。插座的两个孔都空着。")
			else:
				game.note("炉边放着一张矮凳。插座边沿缺了一小块。")
		"paste-table", "workbench":
			if step() == "workshop" and rules.flag("linearWorkshopKnotReady"):
				tie_workshop_lamp()
			elif step() == "workshop":
				game.note("桌上放着还没糊好的纸灯。米糊已经快干了，竹篾旁边搁着剪刀。")
			else:
				workshop()
		"linear-mio":
			if step() == "bucket_search" and rules.flag("linearFirstRecording"):
				return_with_recording()
			elif step() == "bucket_search":
				game.talk([["澪", "你的手机还在炉边充着电呢。打完水早点回来。"]])
			elif step() == "film":
				game.talk([["澪", "我就在这儿举着灯。陆，站到缺口边上的时候，回头看看我。" if rules.flag("linearPhotoTouched") else "我们就在铺门口，绝不走开。一拍完那个缺口就立刻回来，听见喊声也别多留。"]])
			else:
				game.note("澪把引灯护在身前，正留意着街口的动静。")
		"linear-riku":
			if step() == "workshop" and rules.flag("linearWorkshopKnotReady"):
				game.talk([["陆", "桌边竹篾弹得厉害，我先扶着这头。系好了咱们看看怎么帮婆婆搭把手。"]])
			elif step() == "calendar":
				if rules.active_era() == "0715":
					calendar()
				else:
					game.note("陆还在柜子里翻找。窗边传来纱夜的声音。")
			else:
				game.note("陆把 DV 的带子绕到手腕上，朝铺门看了一眼。")
		"linear-saya":
			if rules.state.zone == "station-office":
				if step() == "arrival":
					game.talk([["纱夜", "我看看柜子。澪，你那边的窗口还开着吗？"]])
				elif not rules.flag("lampFound"):
					game.talk([["纱夜", "就是这扇柜门。你拿灯，我替你扶着。"]])
				else:
					game.talk([["纱夜", "灯拿稳。我帮你看着门口。"]])
			elif step() == "workshop":
				if rules.flag("linearWorkshopKnotReady"):
					game.talk([["纱夜", "桌角那盏灯的红绳松了。我先按着灯纸，澪，你替婆婆系紧吧。"]])
				else:
					game.talk([["纱夜", "先跟人家打声招呼吧。咱们这么多人进来，别吓着她。"]])
			elif step() == "bucket_search":
				game.talk([["纱夜", "外头雨还没小，路上慢点，别滑倒了。"]])
			elif step() == "film":
				game.talk([["纱夜", "我看着铺门。葵和苍真一回来，我就带他们去找你俩。" if rules.flag("linearPhotoTouched") else "我把铺门开着一点。真的只拍这一段就好，不许再去别的地方找人。", "worried"]])
			elif step() == "discovery":
				game.talk([["纱夜", "井里的水又满上来了……澪，你拿稳灯，帮我看着点葵。", "worried"]])
			else:
				game.note("纱夜朝澪身边靠了靠。" if rules.state.zone == "town" else "纱夜晾好外套，回去替婆婆压着灯纸。")
		"linear-soma":
			if step() == "discovery":
				game.talk([["苍真", "铺里这儿黑得看不见底，门缝也都是灰。你们在井边看仔细，别靠近井沿。", "worried"]])
			else:
				game.talk([["苍真","我守着门。他要是回来，我就喊你们。"]])
		"linear-aoi": game.talk([["葵", "澪，能把灯往井沿那边挪一点吗？陆说过要给我拍照的……他不会就这么走了。", "worried"]])
		"linear-calendar": calendar()
		"well": well()
		"linear-east-river": draw_water()
		"linear-bridge": inspect_bridge()
		"st-saya", "st-riku", "st-aoi", "st-soma":
			station_companion(action)
		"town-saya": game.talk([["纱夜", "澪，冷不冷？伞往你那边挪一点吧。"]])
		"town-aoi": game.talk([["葵", "奇怪，门口还摆着鞋，里面却一点声音都没有。"]])
		"town-riku": game.talk([["陆", "镜头上全是水珠。……这里怎么连电视声都听不见？"]])
		"town-soma": game.talk([["苍真", "手机还是没信号。西边有扇窗亮着，要是有人，可以去问问路。"]])
		"bench": game.note("木板是干的，上面落着一层灰。" if step() == "arrival" else "靠外的半张椅子已经被雨打湿了。")
		"office-window": game.note("玻璃上积着灰，外头看不见人影。" if step() == "arrival" else "水淌过玻璃。站台那头好像有个人。")
		"office-umbrellas": game.note("伞面上积了一层灰。" if step() == "arrival" else "伞尖还在往下滴水。")
		"office-luggage": game.note("藤箱靠在寄物架旁。提手上的姓名牌翻到了背面。")
		"office-locker": game.note("木柜里放着几截备用灯芯，旁边叠着一件旧制服。")
		"office-empty-shelf": game.note("寄物架空了，只剩格子边上那些写着数字的纸条。")
		"station-east-lamp": game.note("铁架上的灯照着保线小屋的门。")
		"shed-crate-present", "shed-crate-0716", "parcel": game.note("木箱上积着灰。" if step() == "arrival" else "水从屋顶漏进来，木箱上湿了一片。")
		"shed-tools": game.note("木架上挂满扳手。怕潮的东西都锁在维修箱里。")
		"sw-rockslide", "se-rockslide": game.note("山石堵住了巷口，绕不过去。")
		"station-clock", "office-route": game.note("钟面裂了。长针正好卡在裂缝里。")
		"station-track": game.note("两道铁轨一直伸进雾里。听不见车轮声。")
		"station-sign": game.note("「雾灯站」。旁边两站的名字都褪了色。")
		"duty-log": game.note("值班簿里夹着一张领用单。火柴收在保线小屋的维修箱里。")
		"crane": game.note("纸鹤压在石头底下，只露出一边翅膀。")
		"workshop-record": game.note("账簿上满是糨糊印。最后几页都粘在一起了。")
		_:
			return false
	return true

func station_companion(action: String) -> void:
	var first := step() == "arrival"
	if not first and not rules.flag("renMet") and action in ["st-saya", "st-aoi"]:
		game.talk([["纱夜", "澪，你看闸口旁边。"] if action == "st-saya" else ["葵", "……他什么时候站在那儿的？"]])
		return
	var line: Array
	if first:
		match action:
			"st-saya": line = ["纱夜", "走，我陪你进去。门口那级台阶小心点。"]
			"st-riku": line = ["陆", "什么都拍不到。我的相机快贴到站牌上了。"]
			"st-aoi": line = ["葵", "我刚朝那边喊了一嗓子，站台那头压根没人搭理。"]
			_: line = ["苍真", "先别下石阶。去有灯的那头看看。"]
	elif not rules.flag("renMet"):
		match action:
			"st-riku": line = ["陆", "檐下在滴水，你听。我进站时相机外壳还是干的。"]
			_: line = ["苍真", "你把票收好。等能看清路了，我们再下去。"]
	elif not rules.flag("lantern"):
		match action:
			"st-saya": line = ["纱夜", "刚才还怕屋里没人，现在那个人一开口，我反倒更怕了。"]
			"st-aoi": line = ["葵", "那人就不能多说两个字吗？弄得我都不敢问返程车了。"]
			"st-riku": line = ["陆", "他手里那把钳子反着光呢。还是先按他说的，把灯弄亮吧。"]
			_: line = ["苍真", "他只认灯和票，别的什么都不肯回。先把站务室里的灯点着再说。"]
	elif not rules.flag("ticketPunched"):
		match action:
			"st-saya": line = ["纱夜", "灯亮起来，周围反而显得更暗了……我跟在你后面，把票拿过去吧。"]
			"st-aoi": line = ["葵", "这回有光了，他总不能再把我们拦在外头了吧？"]
			"st-riku": line = ["陆", "这光刚好能照清人影。走，看看他剪完票放不放行。"]
			_:
				if rules.flag("linearTimetableRead"):
					line = ["苍真", "刚看过时刻表，今晚只有下来这一班。先别在站台上淋雨了，下去再找人问路。", "worried"]
				else:
					line = ["苍真", "那张时刻表上的字好像变了，有空看一眼。先去把票给闸口那位吧。"]
	else:
		match action:
			"st-saya": line = ["纱夜", "闸门开了。石阶湿得很，澪，你走慢一点。"]
			"st-aoi": line = ["葵", "终于肯放人了！快下去看看下面还有没有亮灯的人家。"]
			"st-riku": line = ["陆", "总算能离开站台了。下街那边看着比这儿背风。"]
			_: line = ["苍真", "车站在山肩高处，下面就是下街。大家跟紧，别在石阶上走散。"]
	game.talk([line])

func use_item(id: String, action: String) -> void:
	if id == "ticket0716" and action in ["ren", "station-gate"]:
		station_gate(action)
	elif id == "wellBucket" and action == "linear-east-river" and step() == "river_water":
		draw_water()
	elif id == "waterJar" and action in ["linear-nagi", "paste-table", "workbench"] and step() == "deliver":
		workshop()
	else:
		game.hud.show_notice(rules.objective())

func depart_for_station() -> void:
	game.in_cutscene = true
	game.clear_input()
	game.hud.close()
	game.hud.play_dock.hide()
	if game.instant_cinematics():
		stage_departure()
		game.map.railway.greeting_still()
		game.talk([["23:18 · 山线始发站", "纱夜回头朝澪招了招手。澪站到她身旁，末班车的灯从远处照过来。"]], board_from_platform)
		return
	var cover := ColorRect.new()
	cover.color = Color(0.0, 0.0, 0.0, 0.0)
	cover.z_index = 100
	game.hud.scene_frame.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Label.new()
	card.text = "当晚 · 23:18\n山线末班车 · 始发站台"
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_theme_font_override("font", GameHUD.FONT)
	card.add_theme_font_size_override("font_size", 20)
	card.add_theme_color_override("font_color", GameHUD.IVORY)
	card.modulate.a = 0.0
	cover.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tw := cover.create_tween()
	tw.tween_property(cover, "color:a", 1.0, 0.28)
	tw.tween_callback(stage_departure)
	tw.tween_property(card, "modulate:a", 1.0, 0.35)
	tw.tween_interval(1.0)
	tw.tween_property(card, "modulate:a", 0.0, 0.35)
	tw.tween_property(cover, "color:a", 0.0, 0.35)
	tw.tween_callback(func():
		cover.queue_free()
		game.map.railway.animate(game.score.play_sfx, board_from_platform))

func stage_departure() -> void:
	game.map.stage_boarding_platform(rules)
	game.hud.set_location("山线始发站", "山线始发站", "澪")
	game.hud.set_dock_status("")
	game.hud.set_hint("")
	game.hud.show_notice("")
	game.score.set_scene(GameScore.Scene.DEPARTURE)

func board_from_platform() -> void:
	game.in_cutscene = false
	cut_to("prologue-train", board_train, NightTrain.BOARDING_TILE)

func board_train() -> void:
	game.talk([
		["", "末班车驶过一排亮灯的住宅。有人在窗边翻报纸，一顶小黄帽随着车身晃了晃。"],
		["陆", "谁的书包一直碰我的脚？"],
		["葵", "我的。等一下，白天那张照片下面又有人回复了。"],
		["苍真", "进山以后不一定有信号。想看的先存下来。"],
	])

func train_talk(action: String) -> void:
	if not NightTrain.on_fog_line(rules.state.flags):
		game.talk([
			["纱夜", "澪，往我这边来点。让人家下车。"],
			["", "广播里传来女声。『本站是市区最后一站。列车随后驶入雾灯线。』"],
		], last_city_stop, func(i: int):
			if i == 1:
				game.map.city_riders.announced = true)
		return
	if rules.flag("linearTrainArrived"):
		var lines := {
			"trn-saya": ["纱夜", "澪，书包带子收一下，别给车门夹了。", "worried"],
			"trn-riku": ["陆", "真停稳了。先下站台看看站牌是不是写着雾灯站。"],
			"trn-aoi": ["葵", "我们上来那边开门了。走吧！"],
			"trn-soma": ["苍真", "车门开的时间不会太长，拿好东西一起下车。"],
		}
		if lines.has(action):
			game.talk([lines[action]])
		else:
			game.hud.show_notice(rules.objective())
		return
	game.change_viewpoint(game.map.seat_train_party, func(): seated_discussion(action))

func last_city_stop() -> void:
	game.map.set_focus("",Vector2i.ZERO)
	game.change_viewpoint(func():
		rules.state.flags.linearTrainFogLine = true
		game.changed()
		game.score.play_sfx("door", -5.0), func():
			game.note("过了桥，澪才发现翻报纸的声音停了。窗边一整排座位都空着。"),
		0.0, "驶入雾灯线")

func seated_discussion(action: String) -> void:
	var lines: Array = NightTrain.discussion(action)
	game.talk(lines, func():
		for id: String in NightTrain.COMPANIONS:
			rules.state.flags[NightTrain.COMPANIONS[id][0]] = true
			rules.add_unique(rules.state.seen, id)
		game.changed()
		check_train_arrival(), func(line: int): game.map.train_approach(maxf(0.22, NightTrain.approach_at(line))))

func check_train_arrival() -> void:
	if rules.flag("linearTrainArrived") or not NightTrain.remaining(rules.state.flags).is_empty():
		return
	game.clear_input()
	game.in_cutscene = true
	game.map.set_focus("",Vector2i.ZERO)
	game.map.seat_train_party()
	game.hud.set_hint("")
	game.hud.set_inspect_visual(false,"调查")
	game.score.train_muffled = true
	game.score.play_sfx("train_tunnel")
	game.score.play_sfx("train_horn")
	game.map.mist_train(game.instant_cinematics())
	game.wait_beat(2.1,func():
		game.in_cutscene = false
		train_announcement())

func train_announcement() -> void:
	game.talk([
		["", "一声长笛。车灯暗了片刻。再亮起来时，过道里浮着一层极薄的雾。"],
		["纱夜", "窗户都关着呢……"],
		["陆", "嘘。你们还听得见车轮声吗？"],
		["", "广播响了两声。『雾灯站，到了。』"],
	], func():
		rules.state.flags.linearTrainArrived = true
		# A save taken during the CG resumes where Mio gets up from the bench.
		rules.state.player = [11,4]
		rules.state.facing = 0
		game.show_cg("prologueTrain", func():
			game.hud.close()
			game.reposition(true)
			game.changed(rules.objective()),true),func(i: int):
		if i == 3:
			game.score.play_sfx("static", -8.0))

func arrive() -> void:
	if not rules.flag("linearTrainArrived"):
		game.hud.show_notice("车还在开。"+rules.objective())
		return
	rules.state.flags.prologueDone = true
	game.change_viewpoint(func():
		game.change_zone("station", Vector2i(-1, -1), true)
		if not game.instant_cinematics():
			game.hud.set_dock_status("")
			game.hud.show_notice("")
			game.map.stage_railway(true,MapView.feet(Vector2(game.from))),
		func():
			if game.instant_cinematics():
				arrival_dialogue()
				return
			game.in_cutscene = true
			game.clear_input()
			game.map.railway.animate(game.score.play_sfx,func():
				game.map.finish_railway()
				game.in_cutscene = false
				game.map.update_view(Vector2(game.from),game.facing,-1.0,rules,0.0)
				arrival_dialogue()))

func arrival_dialogue() -> void:
	game.talk([
		["陆", "……车走了？我刚站稳，连轮子响都没听见。", "startled"],
		["", "铁轨伸进黑暗，连一点尾灯的红光也没留下。"],
		["苍真", "澪、纱夜、葵、陆。都在。先别分开。", "worried"],
		["纱夜", "有人吗？……澪，那边窗户亮着。你陪我过去看看。", "worried"],
	],func():
		game.map.set_cinematic_focus(false,Vector2.ZERO,MapView.BASE_ZOOM.x,game.instant_cinematics())
		game.hud.set_dock_status(rules.objective()))

func ticket() -> void:
	if step() != "arrival":
		game.note("售票台上只剩一台旧打孔机。")
		return
	Investigation.ticket_document(game, false, "玻璃隔板下压着一张泛黄的硬纸车票，票角还在。", touch_ticket)

func touch_ticket() -> void:
	game.talk([
		["澪", "七月十六日的专列……票角还在。"],
		["", "指腹碰上硬纸，烫得澪缩了缩手。"],
		["", "屋里忽然静了一瞬。玻璃上落下第一滴水。"],
	], func():
		game.change_viewpoint(func():
			rules.pickup("ticketFound")
			advance("station", "0716")
			game.score.play_sfx("era")
			game.changed(),
		func(): game.talk([
			["葵", "澪！下雨了！刚才站台上还是干的。", "startled"],
			["", "葵的声音从门外传进来。纱夜朝门口看了一眼，又扶住身边的柜门。"],
			["纱夜", "澪，这里有盏灯。拿上再出去吧。", "worried"],
		], Callable(), func(line: int):
			game.map.face_actor("linear-saya", 0 if line < 2 else 2)), 0.18))

func timetable(departures := false, after := Callable()) -> void:
	if step() == "arrival":
		game.note("澪用袖口擦了擦。灰在玻璃里面，勉强能认出「到站」和「发车」两栏，底下的字都褪白了。")
		return
	var sheet := preload("res://content/investigation/station-timetable.webp")
	var first_read := not rules.flag("linearTimetableRead")
	if not departures:
		var arrivals := AtlasTexture.new()
		arrivals.atlas = sheet
		arrivals.region = Rect2(sheet.get_size() * Vector2(0.02, 0.10), sheet.get_size() * 0.62)
		var choices := [["看明早的发车栏", func(): timetable(true, after)]]
		if not after.is_valid():
			choices.append(["退回站台", game.update_focus])
		game.talk([["站台时刻表", "纱夜替澪遮住反光。到站栏写着「山线始发站 → 雾灯站」，就是她们来时坐的末班车。", choices]],
			Callable(), func(_line: int): game.hud.show_dialogue_still(arrivals), true)
		return
	if first_read:
		rules.state.flags.linearTimetableRead = true
		game.changed()
	var finish := func():
		if first_read:
			game.talk([["纱夜", "……连个时间都没写。"],
				["澪", "下去找人问问吧。说不定还有别的车。"]], after)
		elif after.is_valid():
			after.call()
	game.talk([["站台时刻表", "发车栏从第一行空到最后一行。纸边印着「七月十六日　灯见祭临时班次」。",
		[["把这一栏指给纱夜" if first_read else "看完了", finish]]]], Callable(),
		func(_line: int): game.hud.show_dialogue_still(sheet), true)

func festival_notice() -> void:
	match rules.active_era():
		"0716":
			game.talk([
				["", "墙上刚贴了一张红纸：「七月十六日灯见祭，今夜在东河放灯。」"],
				["葵", "今夜？刚才一路下来，我连个提灯的人都没看见。"] if rules.controlled_actor() == 0
					else ["陆", "东河放灯……难怪婆婆还在赶着修灯。"],
			], func():
				rules.state.flags.linearFestivalNoticeRead = true
				game.changed())
		"0715": game.note("墙上少了那张红纸。木板下压着一叠尚未贴出的祭典告示。")
		_: game.note("木板上留着几枚生锈的钉子，纸早就没了。")

func station_gate(action: String) -> void:
	if step() == "arrival":
		game.note("闸门正中挂着一把旧铜锁。检票口没有人。")
		return
	if action == "ren" and not rules.flag("renMet"):
		game.talk([
			["纱夜", "啊！……刚才这儿明明没人。", "startled"],
			["莲", "票。"],
			["葵", "你一直在这儿？", "startled"],
			["莲", "退开。灯灭着，谁也别下去。" if not rules.flag("lantern") else "退开。别挡着闸。"],
		], func():
			rules.state.flags.renMet = true
			game.changed()
			if rules.flag("lantern"):
				station_gate("ren"))
		return
	if not rules.flag("renMet"):
		game.note("闸口旁有人。先去站台问问那位站务员。")
		return
	if rules.flag("ticketPunched"):
		if action == "ren" and rules.flag("linearTimetableRead"):
			ask_ren_about_return()
		else:
			game.note("闸门已经打开，南侧石阶通往下街。")
		return
	if not rules.flag("lantern"):
		game.note("莲看了一眼熄着的引灯，手仍然按着闸门。")
		return
	game.talk([
		["", "澪把车票递过去。莲低头扫了一眼票面。"],
		["莲", "票根拿好。下去的时候看路。"],
		["", "检票钳咔嗒一响。莲把票根往澪手里一塞，推开了南边的闸门。"],
	], func():
		if rules.solve("station", StoryRules.ANSWERS.station):
			rules.state.flags.ticketPunched = true
			game.score.cue()
			game.changed("南侧闸门已开")
			Investigation.ticket_document(game, true, "莲剪掉了右下角的一小块。票根还留在手中。", Callable()))

func ask_ren_about_return(after := Callable()) -> void:
	game.talk([["澪","返程那栏是空的。明早的第一班车，几点来？"],
		["","莲收检票钳的手停了一下。他朝闸外指了指。"],
		["莲","下去贴着扶手走。在亮灯的地方转弯。"]], after)

func workshop() -> void:
	match step():
		"workshop":
			if rules.flag("linearWorkshopKnotReady"):
				game.talk([["凪婆婆", "帮我把提灯的红绳系紧好吗？桌角那一盏。"]])
				return
			game.talk([
				["澪", "不好意思，我们是刚从车站下来的……有人在吗？"],
				["凪婆婆", "快进来。门帘放下来，别让风吹着灯纸。"],
				["", "一张薄纸被风掀起来。澪伸手按住桌角，老人从炉边取下烘热的干布，递给纱夜。"],
			], func(): game.show_cg("linearWorkshop", func():
				var lines := [
					["纱夜", "谢谢您。澪，头发还在滴水呢。"],
					["凪婆婆", "叫我凪婆婆吧。……澪？坡上那家的孩子，也叫这个名字。"],
					["澪", "小时候，我们住在北边。"],
					["凪婆婆", "可那个孩子要踮着脚，才能看见我桌上的灯……"],
					["苍真", "山里起了雾，手机也没信号。除了回车站，还有别的路吗？"],
					["凪婆婆", "南边的渡灯桥。放灯的晚上，照理说桥头会有人。"],
				]
				if not knows_festival_date():
					lines.append(["苍真", "门上写着七月十六放灯。就是今天？"])
					lines.append(["凪婆婆", "嗯，十六。还差这一盏没糊好。"])
				lines.append_array([
					["葵", "苍真，陪我去桥头看看？找不到人我们就回来。"],
					["纱夜", "别过桥。我们在这儿等你们。"],
					["", "两人撑伞出门。陆扶住弹开的竹篾，纱夜抹平灯纸，把自己的干布收在身边。"],
					["凪婆婆", "小姑娘，桌角那盏提灯的红绳松了。你替我系紧吧。"],
				])
				game.talk(lines, func():
					rules.state.flags.linearWorkshopDate = true
					rules.state.flags.linearWorkshopKnotReady = true
					game.changed(rules.objective())), true))
		"bucket_search":
			if rules.flag("linearFirstRecording"):
				return_with_recording()
			else:
				game.talk([["凪婆婆", "街南那口井就在路口边上，雨大，打半桶就快回来。"]])
		"calendar":
			game.note("凪婆婆正把一根根竹篾扎成灯架。" if rules.active_era() == "0716" else "凪婆婆低着头，在挑一根合用的竹篾。")
		"search_riku":
			if rules.flag("linearSearchedUpper"):
				game.talk([["凪婆婆", "北坡这几家晚上都早早落了闩。别淋着风太久，找不着就回来暖暖手。"]])
			else:
				game.talk([["凪婆婆","还没回来呢。你们也要出去？门给你们留着。"]])
		"dry_well":
			game.talk([
				["", "婆婆背对着门，正低头扎着灯骨。"],
				["陆", "（井绳怎么会突然垂下去……还是先去井边看一眼。）"],
			])
		"ask_water": ask_nagi()
		"deliver":
			if rules.flag("linearPhotoTouched"):
				deliver_water()
				return
			game.talk([
				["陆", "婆婆，水放这儿了。井是干的，我把桶提出来，去了河边。"],
				["凪婆婆", "当心桌上的纸。搁在脚边就好，我来倒。"],
			] + bridge_recollection() + [
				["纱夜", "我刚看过炉边，插座空着。陆，你还要出去？"],
				["陆", "就去井边。DV 里只有水满的那段，我想把现在的也拍下来。"],
			], func():
				rules.state.flags.linearEmptySocketSeen = true
				rules.state.items.erase("waterJar")
				advance("film")
				game.changed()
				offer_return_to_well())
		"film":
			game.talk([["凪婆婆", "明晚才用得着那水呢。外头眼下没下雨，风可凉，早点回来喝口热的。"]])
		"river_water":
			if rules.flag("linearBridgeChecked"):
				game.talk([["凪婆婆", "桥头那边没人吧？今夜不放灯。水在街东头那片浅滩，就在小桥南面，别走错了。"]])
			else:
				game.note("井里没水的话，就沿着街往东。浅水处能下手打水。")
		_:
			game.note("凪婆婆把修到一半的灯放在桌上，让出了一块放水的位置。")

func tie_workshop_lamp() -> void:
	var beside := Vector2i(4,6) if game.from != Vector2i(4,6) else Vector2i(3,7)
	var socket_facing := 1 if beside.x == 4 else 3
	game.talk([
		["", "澪把短绳穿回红结下面。两端一收，提梁便稳稳立住了。"],
		["凪婆婆", "就是这个结。你跟谁学的？"],
		["澪", "小时候，姐姐教我的。"],
		["", "婆婆用指腹摸了摸红结，才把灯搁回桌角。"],
		["凪婆婆", "剩下的米糊干了。街南那口井，打半桶水就够。"],
		["陆", "我去。手机快没电了，能留在炉边充会儿吗？"],
		["", "插头轻轻一响。小凳上的屏幕亮了，陆把充电线往里收了收。"],
		["纱夜", "就搁这儿吧。我替你看着。"],
		["陆", "好，DV 我带着。"],
	], func():
		game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, true)
		hand_over("bucket_search", StoryRules.RIKU_AT_WORKSHOP, 0, "陆 · 制灯铺门边"), func(line: int):
		if line == 5:
			game.map.walk_actor("linear-riku", [StoryRules.RIKU_AT_WORKSHOP, Vector2i(4,7), beside], socket_facing, .48, game.instant_cinematics())
		elif line == 6:
			game.map.walk_actor("linear-riku", [beside], socket_facing, 0.0, true)
			game.map.set_interaction_marks_visible(false)
			game.map.set_cinematic_focus(true, Terraces.CHARGER_FOCUS, 2.35, game.instant_cinematics())
			game.map.world.get_node("WorkshopCharger/Handset").show()
			game.score.play_sfx("tick", -10.0)
		elif line == 8:
			game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, game.instant_cinematics())
			game.map.walk_actor("linear-riku", [beside, Vector2i(4,7), StoryRules.RIKU_AT_WORKSHOP], 0, .48, game.instant_cinematics()))

func offer_return_to_well() -> void:
	game.talk([["陆", "（得站回刚才那个位置。把石沿上的缺口也拍进去。）", [
		["直接赶回井边", func():
			cut_to("town", func(): game.hud.show_notice("街南 · 石井北侧"), FILM_APPROACH)],
		["沿街走过去" if rules.state.zone == "town" else "先留在制灯铺", func(): game.hud.show_notice(rules.objective())],
	]]])

func hand_over(next: String, tile: Vector2i, face: int, notice: String) -> void:
	game.change_viewpoint(func():
		advance(next)
		place_player(tile, face)
		game.changed()
		game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 0.0),
		func(): game.hud.show_notice(notice))

func place_player(tile: Vector2i, face: int) -> void:
	if rules.is_open(rules.state.zone, tile):
		rules.state.player = [tile.x, tile.y]
	rules.state.facing = face
	game.reposition(true)

func return_with_recording() -> void:
	game.talk([
		["陆", "井水都到沿儿了，可绳子断了。婆婆，这儿还有别的桶吗？"],
		["凪婆婆", "柜子底下有个盆。你找找，够不够深。"],
		["陆", "澪，帮我拿一下 DV。先别关，停在井沿那一格。"],
		["纱夜", "澪，过来帮我一下。窗边这根灯骨粘在垫纸上了。"],
		["澪", "来了。陆，DV 我拿着，你慢慢找。"],
	], func(): hand_over("calendar", StoryRules.MIO_AT_WORKSHOP, 1, "澪 · 制灯铺内"))

func calendar() -> void:
	if step() != "calendar":
		return
	if rules.active_era() == "0715":
		if rules.flag("linearRainReplayed"):
			calendar_departure()
		else:
			replay_well()
		return
	game.talk([
		["纱夜", "哎呀，米糊滴到下面去了。……婆婆拿昨天那页日历垫桌子呢。"],
		["澪", "你扶着灯骨，我从这边慢慢揭。"],
	], func(): game.show_cg("linearCalendar", touch_page, true))

func touch_page() -> void:
	advance("calendar", "0715")
	game.score.play_sfx("era")
	game.changed()
	game.talk([
		["", "和碰到车票时一样，指尖忽然一烫。澪缩回手。灯骨底下只剩光溜溜的桌面。"],
		["纱夜", "纸呢？", "startled"],
		["澪", "……你看墙上。刚才挂的是十六，怎么变成十五了？", "startled"],
		["", "窗外静得能听见陆翻柜子的声音。澪低头看了看 DV。"],
	], replay_well)

func replay_well() -> void:
	var at_well := step() == "dry_well"
	preload("res://scripts/dv_viewer.gd").playback(game,
		"陆 · DV 回放" if at_well else "澪 · DV 回放", FULL_WELL,
		"对照井口" if at_well else "放下 DV", func():
		rules.state.flags.linearRainReplayed = true
		game.changed()
		if at_well:
			well_comparison()
		else:
			calendar_departure(), "暂停 · 井边没有雨声" if at_well else "暂停 · 窗外没有雨声")

func calendar_departure() -> void:
	game.talk([
		["澪", "刚才我还以为又下起来了。一按停，外头一点声音都没有。"],
		["陆", "盆底漏的。婆婆，还有哪儿能打水？"],
		["凪婆婆", "井上拴着桶呢。井里要是没水，就提着桶沿街往东，河边有片浅滩。"],
		["陆", "可是那根绳子……澪，DV 给我。我再去看一眼。"],
	], func(): hand_over("dry_well", StoryRules.RIKU_AT_WORKSHOP, 0, "陆 · 制灯铺门边"))

func well() -> void:
	match step():
		"search_riku":
			game.talk([["澪","陆？"],["纱夜","绳子断了。……他是不是到别处找桶去了？"]])
		"bucket_search":
			if rules.flag("linearFirstRecording"):
				game.note("涨水的井已经拍下来了。先回制灯铺问问婆婆还有没有木桶。")
				return
			if rules.flag("linearCheckedRope"):
				show_viewfinder("DV · 取景", [["待录 · 涨水的井", FULL_WELL]], "录制", record_full_well)
				return
			game.talk([
				["", "井水几乎漫到石沿。陆提起搭在井上的绳子，手上一轻，末端已经断了。"],
				["陆", "后头也没桶。……这水还在往上涨吧？得拍下来。"],
			], func():
				rules.state.flags.linearCheckedRope = true
				game.changed(rules.objective()))
		"dry_well":
			if rules.flag("linearPhotoTouched") and not rules.flag("linearRainReplayed"):
				game.talk([["陆","刚才还有水声的。……等等，这是哪口井？"]], replay_well)
			else:
				well_comparison()
		"film":
			show_viewfinder("DV · 取景", [["待录 · 干井", DRY_WELL]], "录制", start_fog)
		"discovery":
			game.talk([
				["澪", "葵，灯在这儿。你看井沿那边。", "worried"],
				["葵", "陆！……听得见吗？", "startled"],
				["", "水满到井口。石沿的缺口里卡着一截花布带。葵捏住它，轻轻往上提。"],
			], func():
				game.show_cg("linearCharm", func():
					Investigation.charm_item(game, true, charm_reaction), true))
		"aftermath":
			search_well()
		_:
			game.note("风吹过井沿，下面没有一点水声。" if rules.active_era() == "0715" else "井水涨到了石沿。")

func charm_reaction() -> void:
	game.talk([
		["葵", "小相机……镜头里有颗星。"],
		["葵", "放学的时候，我还转得动它。", "worried"],
		["葵", "怎么会锈成这样……明明才过了这么一会儿。", "worried"],
		["", "葵把挂饰攥在掌心。她张了张嘴，过了一会儿才发出声音。"],
		["葵", "他还答应给我拍照呢。……澪，我们再找找好不好？", "worried"],
		["澪", "嗯。我们一起找。"],
		["葵", "陆……你到底在哪儿？", "worried"],
	], func():
		rules.state.flags.linearPendantFound = true
		advance("complete")
		game.changed()
		end_chapter())

func viewfinder_panel(title: String, shots: Array) -> Array[Label]:
	return preload("res://scripts/dv_viewer.gd").comparison(game, title, shots)

func show_viewfinder(title: String, shots: Array, button: String, after: Callable) -> void:
	preload("res://scripts/dv_viewer.gd").recording(game, title, shots[0][0], shots[0][1], button, after)
	game.hud.size_menu_for_touch()

func record_full_well() -> void:
	game.score.play_sfx("tick")
	game.talk([["陆","去那边屋檐底下找找。总该有个接雨的桶吧。"]], func():
		game.change_viewpoint(func():
			rules.state.flags.linearFirstRecording = true
			advance("search_riku")
			place_player(Vector2i(7,9),0)
			game.changed()
			game.map.update_view(Vector2(game.from),0,-1,rules,0.0),
			func(): game.talk([
				["纱夜","灯纸都贴完一圈了，陆还没回来。出去看看？"],
				["澪","嗯。北边有几户人家，去问问有没有人见过他。"],
				["纱夜","正好是你说的那段坡。我们一起去，找不到就回井边。"],
			],func(): game.hud.show_notice("澪 · 制灯铺门外"))))

func well_comparison() -> void:
	var labels := viewfinder_panel("DV · 画面对照", [["上一段 · 井里有水", FULL_WELL], ["现在 · 井底干了", DRY_WELL]])
	Evidence.comparison(game.hud, labels, compare_well)
	game.hud.size_menu_for_touch()

func compare_well() -> void:
	if rules.flag("linearPhotoTouched"):
		game.talk([
			["陆","井沿缺的那块都一样。可这根绳子……"],
			["","陆一把把往上收。井底传来一声空响，一只木桶擦着井壁提了上来。"],
			["陆","桶倒是有了。……我得回去问问。"],
		],func():
			rules.state.flags.linearComparedWell = true
			rules.pickup("bucketFound")
			advance("ask_water")
			game.changed(rules.objective()))
		return
	game.talk([
		["陆", "是同一口，井沿缺的那块都一样。可我刚才拍的时候，水就在这儿。"],
		["", "井绳垂到了底，没断。陆拉住绳子，提上来一只空木桶。"],
		["陆", "灯铺墙上也从十六变成了十五。……难道我拍的那段，是明天的？"],
		["陆", "先去东边打水。也许还能在桥头碰上葵他们。"],
	], func():
		rules.state.flags.linearComparedWell = true
		rules.pickup("bucketFound")
		advance("river_water")
		game.changed("获得木桶 · 去东河浅水处取水"))

func slope_fog_object() -> Dictionary:
	return Terraces.point("slope-fog","铁栏尽头的坡灯",Terraces.SLOPE_FOG.x,Terraces.SLOPE_FOG.y,"inspect",1)

func inspect_slope_fog() -> void:
	if step() != "aftermath" or rules.flag("linearSlopeSearched"):
		game.note("灯光只照得见手边的铁栏。雾里依旧没有人答应。")
		return
	var lines := [
		["葵","就是这盏灯。陆！我们在这儿！"],
		["苍真","下来的时候，站台那边的栏杆还能一路望过去。你看，现在连下一级台阶都看不见。"],
		["","四个人等了一会儿。耳边只有灯罩上的水，一滴一滴落在铁栏上。"],
		["澪","陆要是回来，准能看见这盏灯。走吧，我们先回街上。"],
	]
	if rules.flag("linearShutterSearched"):
		lines.append(["苍真","那我先回灯铺门口等。你们看见他了就喊我。"])
	game.talk(lines, func():
		rules.state.flags.linearSlopeSearched = true
		game.changed(rules.objective()))

func inspect_shrine_fog() -> void:
	var paired := step() == "search_riku"
	var key := "shrine-fog-" + ("saya" if paired else str(rules.controlled_actor()))
	if key in rules.state.seen:
		game.note("鸟居的横木还露在外面。下面的石阶一点也看不清。")
		return
	var lines := [["陆","上面有人吗？"],["","陆侧耳听了一会儿。鸟居底下白成一片，只有自己的声音传下来。"]]
	if paired:
		lines = [["纱夜","陆！你上去了吗？"],["","两个人停在最下面能看清的一级。上面没有脚步声。"],
			["澪","……没听见。去照相馆那边吧，刚才那排屋檐能挡雨。"]]
	elif rules.controlled_actor() != 5:
		lines = [["纱夜","上面有人吗？"],["澪","连台阶都看不清。我们先沿街问问吧。"]]
	game.talk(lines,func():
		rules.add_unique(rules.state.seen,key)
		if paired: rules.state.flags.linearShrineFogHeard = true
		game.save())

func inspect_bridge_fog(action: String) -> void:
	var east := action == "go-archive"
	var late := step() in ["ch3_search","ch3_complete"]
	var solo := rules.controlled_actor() == 5
	var key := action + ("-after-aoi" if late else ("-alone" if solo else "-together"))
	if key in rules.state.seen:
		game.note("还能听见桥下的水，桥那头始终看不清。" if east else "雾还贴着桥板，近岸的细沙也没动过。")
		return
	var lines: Array
	if solo:
		lines = [["陆","水声倒挺近……看不见桥板。沿这边的岸走吧。"]] if east else [["陆","过了那根柱子就看不见脚底了。葵？苍真？"]]
	elif late:
		lines = [["苍真","图上，旧校的书库在河对岸。"],["澪","我只能听见桥底下的水。等能看清桥板，我们一起过去。"]] if east else [["纱夜","刚才还看得见最前面两块桥板。我们站近一点，别走散了。"]]
	elif east:
		lines = [["纱夜","听，水就在下面。怎么连对面的栏杆都看不见？"],["澪","我脚边这块木板都是湿的。先沿岸走吧。"]]
	else:
		lines = [["澪","桥上有人吗？"],["","声音顺着木栏传出去，雾里没有人应。"],["纱夜","先回来吧。我在这儿都快看不见你的鞋了。"]]
	game.talk(lines,func():
		rules.add_unique(rules.state.seen,key)
		game.save())

func inspect_bridge() -> void:
	if rules.flag("linearBridgeChecked"):
		game.note("细沙上还留着陆的鞋印。东河的浅滩在街东头。")
		return
	game.talk([
		["陆", "葵！苍真！"],
		["", "桥头积了一层细沙。陆退后一步，地上只留了他自己的鞋印。"],
		["陆", "……是我刚踩的。再往前，连桥板都看不见了。"],
	], func():
		rules.state.flags.linearBridgeChecked = true
		rules.add_unique(rules.state.seen, "linear-bridge")
		game.changed(rules.objective()), func(line: int):
		game.hud.show_dialogue_still(BRIDGE_SHOE if line == 0 else BRIDGE_PRINT))

func draw_water() -> void:
	if step() != "river_water" or not rules.has("wellBucket"):
		return
	game.talk([
		["", "陆把桶沉进浅水里。水漫过桶底，提梁上的麻绳绷紧了。"],
		["陆", "回去问问他们走的哪条路。" if rules.flag("linearBridgeChecked") else "半桶……应该够了。"],
	], func():
		rules.state.flags.waterDrawn = true
		rules.state.items.erase("wellBucket")
		rules.add_item("waterJar")
		advance("deliver")
		game.changed("取到河水 · 送回制灯铺"))

func start_fog() -> void:
	if rules.flag("linearPhotoTouched"):
		var lamp_at := MapView.feet(StoryRules.MIO_AT_FILM_CORNER) - Vector2(0,20)
		game.map.set_cinematic_focus(true, lamp_at.lerp(MapView.feet(FILM_APPROACH),.55),1.48,game.instant_cinematics())
		game.map.set_interaction_marks_visible(false)
		game.talk([["","陆按下录制。取景框里，缺口正好对着那圈水痕。街角的灯还亮着。"],
			["陆","澪，拍好……咦？"],
			["","白雾从井沿和街角之间穿过。陆举起手，灯光只在指缝间闪了一下。"]],
			func(): game.change_viewpoint(enter_fog, wake_in_fog, .12), func(line: int):
				if line == 2:
					game.map.add_bridge_mist("WellStreetMist",Rect2(lamp_at-Vector2(100,48),Vector2(165,97)),2.7)
					var mist: ColorRect = game.map.world.get_node("WellStreetMist")
					if game.instant_cinematics():
						game.map.lamp.modulate.a = 0
						game.map.light.modulate.a = 0
					else:
						mist.modulate.a = 0
						var fog := mist.create_tween().set_parallel(true)
						fog.tween_property(mist,"modulate:a",1.0,.56)
						fog.tween_property(game.map.lamp,"modulate:a",0.0,.50)
						fog.tween_property(game.map.light,"modulate:a",0.0,.50))
		return
	game.change_viewpoint(enter_fog, wake_in_fog, 0.12)

func enter_fog() -> void:
	game.hud.close()
	game.score.play_sfx("static", -8.0)
	rules.state.flags.rikuMissing = true
	advance("fog")
	place_player(StoryRules.MIO_AT_FILM_CORNER if rules.flag("linearPhotoTouched") else Vector2i(7, 9), 0)
	game.actions.begin_fog_search("fogTownRiku", "linear-riku-fog")
	game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 0.0)

func wake_in_fog() -> void:
	if rules.flag("linearPhotoTouched"):
		game.talk([["", "街角。澪把灯举得高了一些。刚才井边伸起来的那只手已经看不见了。"],
			["澪","陆？我还在这儿！……纱夜，你听得见我吗？", "startled"]], func(): game.hud.show_notice("澪 · 街南转角"))
		return
	game.talk([
		["", "制灯铺门外。冷风忽然卷过街口，手里的灯暗了一下。再亮起来时，连对街的窗都看不见了。"],
		["澪", "纱夜？刚才还拉着我的袖子……纱夜！", "startled"],
	], func(): game.hud.show_notice("澪 · 制灯铺门外"))

func rejoin_in_fog(action: String) -> void:
	for target: Dictionary in StoryRules.FOG_TARGETS.riku:
		if target.action != action:
			continue
		if rules.flag(target.flag):
			game.talk([[target.name, "我在。你慢点走，别把灯走丢了。"]])
			return
		var response: String = "是我。抓紧我的袖口。" if action == "town-saya" else "靠过来，跟着灯走。"
		game.talk([FOG_GREETING[action], ["澪", response]], func():
			rules.state.flags[target.flag] = true
			rules.add_unique(rules.state.seen, action + "-fog")
			game.actions.check_fog_rollcall("fogTownRiku", "rikuRollcallDone", [])
			if rules.in_fog_hunt():
				game.hud.show_notice(target.name + "跟上了", 1.3),
			func(line: int):
				if line == 1:
					game.map.step_into_light(action, Vector2(game.from), game.instant_cinematics()))
		return

func finish_fog() -> void:
	game.map.set_dread(0.0)
	advance("aftermath", "present")
	game.changed()
	game.talk([
		["", "灯火稳了。四个人挤在一小圈光里。雾退过街口，檐下挂灯的铁钩锈得发黑。"],
		["苍真", "澪、纱夜、葵……陆呢？", "worried"],
		["", "没人回答。苍真举起手，又数了一遍。"],
		["纱夜", "刚才在铺门口，陆说婆婆告诉他今天十五号。他打水回来，又去补拍那口干井了。" if rules.flag("linearPhotoTouched")
			else "刚才铺里的日历已经是十五号。陆打水回来，又去补拍那口干井了。", "worried"],
		["葵", "可他怎么还没回来？陆！你在哪儿？", "worried"],
		["澪", "陆说过把手机放在灯铺。他要是回去找呢？挨着我走。", "worried"],
		["葵", "要是他那边也起雾了呢？他说过认得回车站的灯。咱们要不要回站台找找？"],
		["苍真", "走西口那条折坡。要是路通，就一起上去。"],
	])

func searches_complete() -> bool:
	return rules.flag("linearWellSearched") and rules.flag("linearShutterSearched") and rules.flag("linearSlopeSearched")

func search_well() -> void:
	if rules.flag("linearWellSearched"):
		game.note("井边还是没人答应。水碰着石头，响了一声。")
		return
	game.talk([
		["澪","陆！我们在这儿！"],
		["","水贴着石沿晃了晃。隔了一会儿，街那头传回澪自己的声音。"],
		["纱夜","他说井都干了……" if rules.flag("linearPhotoTouched") else "他会不会没听见？"],
	],func():
		rules.state.flags.linearWellSearched = true
		if searches_complete():
			search_handover(true)
		else:
			game.changed()
			game.talk([["葵","那就去折坡看看。也许他正往站台走呢。" if rules.flag("linearShutterSearched") else "走，去灯铺。说不定跟他走岔了。"]]))

func closed_workshop() -> void:
	if step() == "discovery" or rules.flag("linearShutterSearched"):
		game.note("铺门紧闭。屋里没有灯，也没人应声。")
		return
	game.talk([
		["澪", "婆婆？……是我们。"],
		["", "门缝里结着一张蛛网。澪收回手，指节上蹭了道灰。"],
		["葵", "是她叫陆去打水的吧？……怎么连她也不见了？", "worried"],
		["纱夜", "……婆婆给我的布还暖着。"],
		["苍真", "我留在门口。万一他回来拿手机呢。" if rules.flag("linearSlopeSearched") else "先记着这扇门。等看过车站那条路，我回来守着。"],
	],func():
		rules.state.flags.linearShutterSearched = true
		if searches_complete():
			search_handover(false)
		else:
			game.changed()
			game.talk([["澪","我们去井边。苍真，有动静就喊一声。" if rules.flag("linearSlopeSearched") else "走吧，我们几个一块儿找。"]]))

func search_handover(by_well: bool, from_slope := false) -> void:
	rules.state.flags.linearAoiByWell = by_well
	game.save()
	game.talk([
		["葵","刚才光顾着喊他了。陆拍东西的时候，老爱把镜头盖随手搁在边上。"],
		["葵","我沿着石栏细摸一遍。澪，灯借个光。" if by_well else "我再回井边细找一遍！他要是落了什么，肯定就在石栏附近。"],
		["澪","我往下照，你小心。" if by_well else "别一个人跑远。你和纱夜先去井边，我带着灯跟上。"],
	],func():
		# Keep Mio at the point of return and stage the companions beside the well and shop.
		game.change_viewpoint(func():
			advance("discovery")
			var landing := Vector2i(3,14) if from_slope else (StoryRules.MIO_AT_WELL if by_well else StoryRules.MIO_AT_SHUTTER)
			place_player(landing,2 if from_slope else 0)
			game.changed()
			game.map.update_view(Vector2(game.from),game.facing,-1.0,rules,0.0),
			func(): game.hud.show_notice("澪 · 下街西口" if from_slope else ("澪 · 石井旁" if by_well else "澪 · 制灯铺外"))))

func fog_timeout() -> void:
	rules.state.ending = "fog_consumed"
	game.save()
	game.score.set_environment(0.0, 0.0)
	game.map.set_curtain(0.82, game.instant_cinematics())
	game.hud.panel("雾吞没了回声", false, false)
	var retry: Button = game.hud.option("重试雾中搜寻", func():
		rules.state.ending = ""
		rules.state.player = rules.state.fog_origin.duplicate()
		rules.reset_fog_search()
		game.map.set_curtain(0.0, game.instant_cinematics())
		game.begin_play(false))
	retry.grab_focus()
	game.hud.option("返回标题", game.show_home)

func end_chapter() -> void:
	if game.instant_cinematics():
		show_complete()
		return
	game.in_cutscene = true
	game.clear_input()
	game.score.set_duck(1.0)
	game.score.set_scene(GameScore.Scene.CHAPTER_SILENCE)
	game.score.set_environment(0.0, 0.0)
	game.map.set_blackout(1.0)
	game.wait_beat(1.25, func():
		game.in_cutscene = false
		show_complete()
		game.hud.fade_in_overlay(0.7))

func show_complete() -> void:
	game.map.set_blackout(1.0, true)
	game.score.set_duck(1.0)
	game.score.set_scene(GameScore.Scene.CHAPTER_SILENCE)
	game.score.set_environment(0.0, 0.0)
	if step() == "ch4_complete":
		Chapter4.end_card(game)
		return
	if step() == "ch3_complete":
		Chapter3.end_card(game)
		return
	game.hud.panel("第二章 · 完", false, false)
	game.hud.on_back = game.show_home
	var title: Label = game.hud.text_label("不应该存在的水", 26, GameHUD.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 90
	game.hud.body.add_child(title)
	var ending: Label = game.hud.text_label("葵攥住那枚小相机，又喊了一遍陆的名字。\n\n山雾尚未散去。", 16, GameHUD.IVORY)
	ending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.hud.body.add_child(ending)
	if rules.flag("linearPendantFound"):
		game.hud.option("进入间章", func(): Interlude.start(game))
	game.hud.option("返回标题", game.show_home)

func resume_interlude() -> void:
	if step() == "interlude":
		Interlude.remember(game)
	elif not rules.flag("linearInterludeHeardSaya"):
		Interlude.saya_calls(game)

func start_chapter3() -> void:
	Chapter3.start(game)

func resume_chapter3() -> void:
	match step():
		"ch3_route": Chapter3.intro(game)
		"ch3_shop":
			if rules.state.zone == "village-lane" and not rules.flag("linearCh3DescentTalked") and game.from.x == Chapter3.DESCENT_START.x and game.from.y in range(Chapter3.DESCENT_START.y, Chapter3.DESCENT_END.y + 1):
				Chapter3.descent(game)
		"ch3_well": Chapter3.festival_well(game)
		"ch3_search": Chapter3.aftermath(game)
