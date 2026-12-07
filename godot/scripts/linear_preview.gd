class_name LinearPreview
extends RefCounted

const SAVE_PATH := "user://linear-preview.json"
const Terraces := preload("res://scripts/village_terraces.gd")
const NightTrain := preload("res://scripts/night_train.gd")
const Evidence := preload("res://scripts/linear_evidence.gd")
const FILM_APPROACH := Vector2i(15, 18)
const FULL_WELL := preload("res://content/dv-linear-full.png")
const DRY_WELL := preload("res://content/dv-linear-dry.png")
const CLASSROOM := {
	"pro-saya": ["proTalkedSaya", [
		["纱夜", "分你半个饭团。……墙上那张图，是你以前住的地方吧？"],
		["澪", "嗯。我找了半天，想不起来我家在哪条街。"],
		["纱夜", "你说过，天黑了，姐姐会给你留盏灯。"],
		["澪", "别的都忘了，倒还记得她怎么系提灯的绳子。"],
	]],
	"pro-riku": ["proTalkedRiku", [
		["葵", "陆，你这相机绳上怎么还挂了个迷你相机？还配了条花布带。"],
		["陆", "你拧拧它的镜头。看，里面那颗星会跟着转。"],
		["葵", "咦，还真能转！……等等，你刚才顺手录下来了？"],
		["陆", "嗯。再转一下，我给你拍个特写。"],
	]],
	"pro-aoi": ["proTalkedAoi", [
		["葵", "刚才我踩椅子贴地图让老师撞见了，随口糊弄说是地理作业。"],
		["澪", "他信了？"],
		["葵", "真信了，还让我下周交呢。……今晚你可得帮我多拍两张凑数啊。"],
	]],
	"pro-soma": ["proTalkedSoma", [
		["苍真", "带这张图就够了。我把回程的车次也抄在背面了。"],
		["澪", "图书室借来的，你敢往上写？"],
		["苍真", "复印的。葵一拿出红笔，我就把原图收起来了。"],
	]],
}
const ACTORS := {
	"linear-mio": ["澪", 0], "linear-nagi": ["凪婆婆", 3], "linear-riku": ["陆", 5],
	"linear-soma": ["苍真", 6], "linear-saya": ["纱夜", 7], "linear-aoi": ["葵", 8],
}
const FOG_GREETING := {
	"town-saya": ["纱夜", "是你的灯吗？澪，我摸着墙走了几步，回头就找不到门了。"],
	"town-aoi": ["葵", "澪！先别把灯转开。我刚跑过来的时候还以为前面是条路。"],
	"town-soma": ["苍真", "我在这儿。站稳，别踩到路边。你看见陆了吗？"],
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
	game.hud.panel("线性章节试玩", false, false)
	game.hud.on_back = game.show_home
	game.hud.paragraph("从放学后的约定玩到第二章井边。日期随剧情推进，分头行动时会接手同伴。")
	if saved != null:
		game.hud.option("继续试玩", func():
			if rules.restore(saved):
				game.begin_play(false))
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
	if rules.state.zone in ["prologue-school", "prologue-train"]:
		return area
	var date := "现世"
	if rules.in_fog_hunt():
		date = "???"
	elif rules.active_era() == "0715":
		date = "日期未明" if date_uncertain() else "07·15"
	elif rules.active_era() == "0716":
		date = "07·16" if knows_festival_date() else "日期未明"
	var actor := str({5: "陆", 8: "葵"}.get(rules.controlled_actor(), "澪"))
	return area + " · " + date + " · " + actor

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
	var zone_id: String = rules.state.zone
	if zone_id not in ["prologue-school", "prologue-train", "station", "station-office", "town", "town-workshop"]:
		return zone
	var result := zone.duplicate()
	if zone_id == "station-office":
		result.name = "站务室"
	if zone_id == "town":
		result.name = "下街"
	var objects: Array = []
	for entry: Dictionary in zone.objects:
		var action: String = entry.action
		if entry.has("character") and not rules.linear_base_actor_visible(zone_id, action, rules.active_era()):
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
			objects.append(board)
			continue
		if zone_id == "station" and action == "go-town":
			var street := entry.duplicate()
			street.name = "前往下街"
			objects.append(street)
			continue
		if zone_id == "town-workshop" and action == "go-town":
			var exit_town := entry.duplicate()
			exit_town.name = "返回下街"
			objects.append(exit_town)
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
				door.cells = [[8,3],[9,3]]
				door.y = 3
				door.focusAt = [288,108]
				if not rules.flag("linearTrainArrived"):
					door.mark = "scenery"
					door.name = "行驶中的车门"
				objects.append(door)
				continue
			if action == "trn-window":
				var window := entry.duplicate()
				window.cells = [[2,3],[3,3],[5,3],[6,3],[11,3],[12,3],[14,3],[15,3]]
				objects.append(window)
				continue
		if zone_id == "town":
			if action == "go-town-se-shop":
				objects.append(Terraces.point("village-shop-window","窗边的旧碟",29,23))
				continue
			if action == "go-shrine":
				objects.append(Terraces.point("go-village-lane","上坡 · 坡中巷",18,2,"exit",1))
				continue
			if action == "go-river" and step() in ["river_water", "deliver"]:
				var bridge := overlay_object("linear-bridge", "渡灯桥头", 19, 20)
				bridge.cells.append_array(entry.cells)
				objects.append(bridge)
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
	var staged_actors := rules.linear_staged_actors(zone_id)
	for action: String in staged_actors:
		var tile: Vector2i = staged_actors[action]
		objects.append(overlay_object(action, ACTORS[action][0], tile.x, tile.y, ACTORS[action][1]))
	if zone_id == "town-workshop" and step() == "calendar":
		var desk := "灯骨下的垫纸" if rules.active_era() == "0716" else "回放 DV"
		objects.append(overlay_object("linear-calendar", desk, 3, 3))
	result.objects = objects
	return result

func before_travel(target: String) -> bool:
	if step() == "calendar" and rules.state.zone == "town-workshop":
		game.hud.show_notice("先把 DV 还给陆。")
		return true
	if rules.state.zone == "station" and target == "town" and step() == "station":
		advance("workshop")
	elif target == "town-workshop" and step() in ["aftermath", "discovery", "complete"]:
		if step() == "aftermath" and not rules.flag("linearShutterSearched"):
			closed_workshop()
		return true
	elif rules.state.zone == "town" and target == "station":
		if not rules.flag("linearReturnBlocked"):
			game.talk([
				["", "石阶往上延伸，到了第三盏灯的位置就只剩白雾。连刚才的铁栏也看不见了。"],
				["", "再往前一步，脚下就是湿滑的石沿。只好退回来。"],
			], func():
				rules.state.flags.linearReturnBlocked = true
				game.changed(rules.objective()))
		else:
			game.hud.show_notice("山道仍被白雾遮住。")
		return true
	return false

func after_travel(previous: String) -> void:
	if previous == "station" and rules.state.zone == "town":
		game.talk([
			["苍真", "图上这条街直通东河。回车站的石阶已经看不清了，先去问问有没有别的路。"],
			["澪", "北边这段坡……我小时候在这儿摔过一跤。"],
			["纱夜", "那边窗户里有人在糊灯。咱们去避一会儿雨，好不好？"],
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
	var hint := "你说摔过一跤的那段坡，就在下街北边吧？"
	match rules.state.zone:
		"village-lane": hint = "要不要再往上走走？东头还有段台阶。"
		"village-upper": hint = "右边那间照相馆，好像还挂着以前的街景。"
		"village-shrine": hint = "拜殿也没人。下去看看上街那几家店吧。"
	game.talk([["纱夜",hint]])

func street_photo() -> void:
	if step() != "search_riku":
		if step() == "workshop":
			rules.state.flags.linearWindowSeen = true
			game.changed()
		game.note("隔着玻璃上的水，只认得照片里那段石阶。" if rules.active_era()=="0716" else "橱窗里摆着几张旧街景。")
		return
	game.talk([
		["纱夜","原来你刚才在看这张。" if rules.flag("linearWindowSeen") else "澪，你看。这不是咱们刚走上来的坡吗？"],
		["澪","是这几级石阶。那时候树还没这么高。树后面好像还有……"],
		["纱夜","等等。我拿婆婆给的布擦一下。"],
	],func(): game.show_cg("linearPhoto", func():
		rules.state.flags.linearPhotoTouched = true
		advance("search_riku","0715")
		game.score.play_sfx("era")
		game.changed()
		photo_aftermath(),true))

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
		game.map.update_view(Vector2(game.from),0,-1,rules,0.0,0.0,game.hud.stage_bottom()),
		func(): game.talk([["陆","一条街都找遍了……咦，井上那根绳子怎么垂下去了？"]])))

func ask_nagi() -> void:
	game.talk([
		["陆","婆婆，桶找到了。可井里的水……"],
		["凪婆婆","小伙子，你找哪家？"],
		["陆","……刚才我还在这儿，帮您扎灯骨。"],
		["凪婆婆","你是来帮忙糊灯的？明晚放灯，我正愁赶不及呢。"],
		["陆","明晚才十六号？那今天是……十五号？"],
		["凪婆婆","是啊。你还要打水？"],
		["凪婆婆","我们这儿好久没下雨了。井早干了，得去村东头的河里。"],
		["凪婆婆","走有石阶的那边。青石上滑，半桶就够了。"],
		["陆","……好。您等我一会儿。"],
	],func():
		advance("river_water")
		game.changed(rules.objective()))

func deliver_water() -> void:
	game.talk([
		["陆","水打来了。我给您搁脚边。"],
		["凪婆婆","辛苦了。等明晚点起来，你也来看看。"],
		["陆","（那我刚才拍的……是明天的井？）"],
	],func():
		rules.state.items.erase("waterJar")
		advance("film")
		cut_to("town",func(): game.talk([
			["纱夜","陆！我们找你都找到上街去了。"],
			["澪","雨停的时候，你在哪儿？"],
			["陆","街南。……你们那儿也是一下就停的？"],
			["澪","嗯。你袖口还在滴水。"],
			["陆","可井都干了。婆婆也不记得我了。"],
			["纱夜","怎么会？她还给我……"],
			["陆","等我一下。我去井边补一段，回来放给你们看。"],
		],offer_return_to_well),Vector2i(7,9)))

func classroom_agreement() -> void:
	game.talk([
		["葵", "末班车到这儿，雾灯站。澪，你真想回去？"],
		["澪", "想。也许走到那条街上，我就认得回家的路了。"],
		["苍真", "那就今晚在站台碰头，明早坐第一班车回来。"],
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
	if rules.in_fog_hunt():
		if FOG_GREETING.has(action):
			rejoin_in_fog(action)
			return true
		return false
	if CLASSROOM.has(action):
		var scene: Array = CLASSROOM[action]
		if rules.flag("proAgreed") or rules.flag(scene[0]):
			game.hud.show_notice(rules.objective())
			return true
		var staging := Callable()
		if action == "pro-riku":
			staging = game.map.stage_charm(game.from, game.instant_cinematics())
		game.talk(scene[1], func(): game.actions.finish_classmate_talk(scene[0], action), staging)
		return true
	if action == "pro-board" and rules.flag("proAgreed"):
		game.note("末班车的时刻表还贴在地图旁边。苍真已经把回程车次抄好了。")
		return true
	if action.begins_with("go-village-") or (action == "go-town" and rules.state.zone == "village-lane"):
		var destination := action.trim_prefix("go-")
		cut_to(destination, func(): terrace_arrival(destination), Vector2i(18,3) if destination == "town" else Vector2i(-1,-1))
		return true
	if action in ["old-lantern", "toolbox", "lighting-table"] and step() == "arrival":
		game.note("光从售票台那边透过来。先看看还有没有回去的车。")
		return true
	if action.begins_with("go-") and action.trim_prefix("go-") not in StoryRules.LINEAR_ZONES and action != "go-station-from-train":
		var block_msg := "先别走远。"
		if action == "go-river" and step() == "river_water":
			block_msg = "河边的浅滩就在街东头，不用过桥。"
		elif step() == "workshop":
			block_msg = "雨越下越大了，先去西边制灯铺避避雨。"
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
		"village-shop-window": game.note("木窗支着。几只旧碟摞在窗沿，旁边搁着一只碗。")
		"village-rail":
			if step() == "search_riku":
				game.map.saya_steady_mio(game.instant_cinematics())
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
		"linear-nagi", "paste-table", "workbench": workshop()
		"linear-mio":
			if step() == "bucket_search" and rules.flag("linearFirstRecording"):
				return_with_recording()
			else:
				game.note("澪把引灯护在身前，正留意着街口的动静。")
		"linear-riku":
			if step() == "calendar":
				if rules.active_era() == "0715":
					calendar()
				else:
					game.note("陆还在柜子里翻找。窗边传来纱夜的声音。")
			else:
				game.note("陆把 DV 的带子绕到手腕上，朝铺门看了一眼。")
		"linear-saya":
			game.note("纱夜朝澪身边靠了靠。" if rules.state.zone == "town" else "纱夜晾好外套，回去替婆婆压着灯纸。")
		"linear-soma": game.talk([["苍真","我守着门。他要是回来，我就喊你们。"]])
		"linear-calendar": calendar()
		"well": well()
		"linear-east-river": draw_water()
		"linear-bridge": inspect_bridge()
		"st-saya", "st-riku", "st-aoi", "st-soma":
			station_companion(action)
		"town-saya": game.talk([["纱夜", "西边那家灯铺还亮着。先过去避一会儿雨吧。"]])
		"town-aoi": game.talk([["葵", "这雨下得也太突然了，鞋都湿了！快去西边灯铺避一避。"]])
		"town-riku": game.talk([["陆", "镜头上全是水珠。先去西边灯铺擦一擦。"]])
		"town-soma": game.talk([["苍真", "这条街比图上窄。先去西边亮灯的铺子问问路。"]])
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
	match action:
		"st-saya": line = ["纱夜", "那扇窗还亮着。你要是过去，记得喊我。" if first else "刚才还怕屋里没人，现在那个人一开口，我反倒更怕了。"]
		"st-riku": line = ["陆", "什么都拍不到。我的相机快贴到站牌上了。" if first else "檐下在滴水，你听。我进站时相机外壳还是干的。"]
		"st-aoi": line = ["葵", "我刚朝那边喊了一嗓子，站台那头压根没人搭理。" if first else "那人就不能多说两个字吗？弄得我都不敢问返程车了。"]
		_: line = ["苍真", "先别下石阶。去有灯的那头看看。" if first else "你把票收好。等能看清路了，我们再下去。"]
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

func board_train() -> void:
	game.talk([
		["", "当晚，山线末班车。过了桥，车厢里只剩下他们五个。"],
		["葵", "我找到那个帖子了。他们管雾灯町的雾叫「时之茧」。"],
		["纱夜", "蚕茧的茧？"],
		["葵", "嗯。都说一进雾，里头和外头就对不上时间了。"],
	])

func train_talk(action: String) -> void:
	if rules.flag("linearTrainArrived"):
		game.hud.show_notice(rules.objective())
		return
	# One group conversation, with the approached classmate joining first.
	var opening: Dictionary = {
		"trn-aoi": ["澪", "葵，刚才那个帖子还有人回吗？"],
		"trn-saya": ["纱夜", "澪，刚才葵说的那个茧……"],
		"trn-riku": ["陆", "你看取景框。外头一黑，窗上又是咱们几个。"],
		"trn-soma": ["苍真", "雾灯站没有信号。葵，帖子先别关。"],
	}
	var lines: Array = [opening[action]]
	lines.append_array([
		["葵", "帖子里说，有人在雾里等了一整晚。来接他的人却说他刚进站就出来了。"],
		["纱夜", "像蚕结茧一样？我小时候天天守着纸盒，连它什么时候长出翅膀都没看见。"],
		["陆", "那我一直录着。谁要说我们只进去了一分钟，就放给他看。"],
		["澪", "可你的 DV 也在车上啊。"],
		["陆", "……也是。"],
		["苍真", "我把发车时间抄在图背面了。到站再对一下钟吧。"],
	])
	game.talk(lines, func():
		for id: String in NightTrain.TALKS:
			rules.state.flags[NightTrain.TALKS[id][0]] = true
			rules.add_unique(rules.state.seen, id)
		game.changed()
		check_train_arrival())

func check_train_arrival() -> void:
	if rules.flag("linearTrainArrived") or not NightTrain.remaining(rules.state.flags).is_empty():
		return
	game.clear_input()
	game.in_cutscene = true
	game.map.set_focus("",Vector2i.ZERO)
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
		game.show_cg("prologueTrain", func():
			game.hud.close()
			game.changed(rules.objective()),true),func(i: int):
		if i == 3:
			game.score.play_sfx("static", -8.0))

func arrive() -> void:
	if not rules.flag("linearTrainArrived"):
		game.hud.show_notice("车还在开。"+rules.objective())
		return
	rules.state.flags.prologueDone = true
	game.score.play_sfx("door")
	cut_to("station",func(): game.talk([
		["陆", "慢点，站台和车门中间有条缝。……车走了？尾灯呢？"],
		["纱夜", "有人吗？……澪，那边窗户亮着。你陪我过去看看。"],
	]))

func ticket() -> void:
	if step() != "arrival":
		game.note("售票台上只剩一台旧打孔机。")
		return
	game.talk([
		["澪", "七月十六日的专列……票角还在。"],
		["", "指腹碰上硬纸，烫得澪缩了缩手。"],
	], func():
		rules.pickup("ticketFound")
		advance("station", "0716")
		game.score.play_sfx("era")
		game.changed()
		game.talk([
			["葵", "下雨了？……刚才站台的地还是干的。"],
			["纱夜", "澪，柜子里有盏灯。拿上再出去吧。"],
		]))

func timetable() -> void:
	if step() == "arrival":
		game.note("时刻表褪了色，玻璃里面结着一层灰。")
		return
	game.talk([
		["", "玻璃下贴着一张新纸：「7 月 16 日 · 灯见祭 · 临时班次」。"],
		["苍真", "跟票上是同一天。可是……怎么只有去程？"],
	], func():
		rules.state.flags.linearTimetableRead = true
		game.changed())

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
			["葵", "你一直在这儿？"],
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
			game.changed("南侧闸门已开"))

func workshop() -> void:
	match step():
		"workshop":
			game.talk([["凪婆婆", "来，擦擦头发。这块刚在炉子上烘过。"]], func(): game.show_cg("linearWorkshop", func():
				var lines := [
					["纱夜", "好暖和……谢谢婆婆。澪，帮我按着纸角，我给她抹平。"],
					["葵", "婆婆，这儿除了车站，还有别的路下山吗？"],
					["凪婆婆", "去街南的渡灯桥看看。今夜放灯，桥头兴许有人。"],
				]
				if not knows_festival_date():
					lines.append(["苍真", "门上写着七月十六放灯。就是今夜？"])
					lines.append(["凪婆婆", "嗯，还差这最后一盏。"])
				lines.append_array([
					["葵", "行，那我和苍真先去桥头探探路！苍真，带上图，咱们一会儿还在这儿碰头。"],
					["苍真", "好。伞拿稳，石板滑。"],
					["", "门帘晃了晃，葵拽着苍真快步钻进雨里。"],
					["凪婆婆", "小伙子，搭把手？灯骨松了，帮我捏住这两根。"],
					["陆", "这样？……行了，扎紧了。底下这圈纸也得补吧。"],
					["凪婆婆", "碗底这点米糊不够了，得再调些。街南有口井，劳你去打半桶清水。"],
					["陆", "好。我把手机搁这儿充会儿电，没信号也带不动。DV 我拿着。"],
					["澪", "充着吧，我替你看着。"],
				])
				game.talk(lines, func():
					rules.state.flags.linearWorkshopDate = true
					hand_over("bucket_search", StoryRules.RIKU_AT_WORKSHOP, 0, "陆 · 制灯铺门边")), true))
		"bucket_search":
			if rules.flag("linearFirstRecording"):
				return_with_recording()
			else:
				game.note("井在街南，沿着下街往下走就能看见。")
		"calendar":
			game.note("凪婆婆正把一根根竹篾扎成灯架。" if rules.active_era() == "0716" else "凪婆婆低着头，在挑一根合用的竹篾。")
		"search_riku":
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
				["陆", "婆婆，水放这儿了。我照原路回去的，可那口井干了。"],
				["凪婆婆", "当心桌上的纸。搁在脚边就好，我来倒。"],
				["纱夜", "陆，你还出去？手机都没拿。"],
				["陆", "就去井边。DV 里只有水满的那段，我想把现在的也拍下来。"],
			], func():
				rules.state.items.erase("waterJar")
				advance("film")
				game.changed()
				offer_return_to_well())
		"film":
			offer_return_to_well()
		"river_water":
			game.note("井里没水的话，就沿着街往东。浅水处能下手打水。")
		_:
			game.note("凪婆婆把修到一半的灯放在桌上，让出了一块放水的位置。")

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
		game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 0.0, 0.0, game.hud.stage_bottom()),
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
		["纱夜", "纸呢？"],
		["澪", "……你看墙上。刚才挂的是十六，怎么变成十五了？"],
		["", "窗外静得能听见陆翻柜子的声音。澪低头看了看 DV。"],
	], replay_well)

func replay_well() -> void:
	var hud: GameHUD = game.hud
	var at_well := step() == "dry_well"
	var labels := viewfinder_panel("陆 · DV 回放" if at_well else "澪 · DV 回放", [["暂停 · 街南的井", FULL_WELL]])
	var caption := labels[0]
	# Bind playback to the panel, so backing out also stops the recorded rain.
	var tape := AudioStreamPlayer.new()
	caption.add_child(tape)
	tape.stream = GameScore.RAIN
	tape.volume_db = -12.0
	var play := hud.option("播放", func(): pass, false, hud.footer)
	var done := hud.option("对照井口" if at_well else "放下 DV", func():
		tape.stop()
		hud.close()
		rules.state.flags.linearRainReplayed = true
		game.changed()
		if at_well:
			well_comparison()
		else:
			calendar_departure(), false, hud.footer)
	done.hide()
	done.disabled = true
	play.pressed.connect(func():
		play.disabled = true
		done.disabled = true
		var pause := func():
			tape.stop()
			caption.text = "暂停 · 井边没有雨声" if at_well else "暂停 · 窗外没有雨声"
			play.disabled = false
			play.text = "再听一次"
			done.disabled = false
			done.show()
			done.grab_focus()
		if DisplayServer.get_name() == "headless" or not game.is_processing():
			pause.call()
			return
		if game.score.sfx_enabled:
			tape.play()
		var clock := caption.create_tween()
		clock.tween_method(func(t: float):
			caption.text = "播放  00:0%d   ［雨点敲着井棚］" % int(t), 0.0, 2.6, 2.6)
		clock.tween_callback(pause))
	play.grab_focus()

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
				["葵", "陆！……听得见吗？"],
				["", "水满到井口。石沿的缺口里卡着一截花布带。葵捏住它，轻轻往上提。"],
			], func():
				game.show_cg("linearCharm", func():
					game.talk([
						["葵", "小相机……镜头里有颗星。"],
						["", "她试着拧了拧。镜头纹丝不动，指腹沾了一层绿锈。"],
						["葵", "放学的时候，我还转得动它。", "worried"],
					], func():
						rules.state.flags.linearPendantFound = true
						advance("complete")
						game.changed()
						end_chapter()), true))
		"aftermath":
			search_well()
		_:
			game.note("风吹过井沿，下面没有一点水声。" if rules.active_era() == "0715" else "井水涨到了石沿。")

func viewfinder_panel(title: String, shots: Array) -> Array[Label]:
	var hud: GameHUD = game.hud
	hud.panel(title, false, false)
	hud.on_back = hud.close
	var row := HBoxContainer.new()
	var labels: Array[Label] = []
	row.add_theme_constant_override("separation", 12)
	hud.body.add_child(row)
	for shot: Array in shots:
		var view := PanelContainer.new()
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var housing := StyleBoxFlat.new()
		housing.bg_color = Color("#141b21")
		housing.border_color = Color("#657c85")
		housing.set_border_width_all(1)
		housing.content_margin_bottom = 6.0
		view.add_theme_stylebox_override("panel", housing)
		row.add_child(view)
		var column := VBoxContainer.new()
		view.add_child(column)
		var picture := TextureRect.new()
		picture.texture = shot[1]
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size.y = clampf(hud.root.size.y * 0.30, 88.0, 170.0) if shots.size() > 1 else clampf(hud.root.size.y - 211.0, 124.0, 300.0)
		column.add_child(picture)
		var label := hud.text_label(shot[0], 14, GameHUD.GOLD)
		labels.append(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)
	return labels

func show_viewfinder(title: String, shots: Array, button: String, after: Callable) -> void:
	var hud: GameHUD = game.hud
	var labels := viewfinder_panel(title, shots)
	var final_take := step() == "film"
	var trigger := hud.option(button, func():
		if final_take:
			if game.in_cutscene:
				return
			game.score.play_sfx("tick")
			labels[0].text = "● REC   00:00:00"
			labels[0].add_theme_color_override("font_color", Color("#ee7769"))
			hud.footer.modulate.a = 0.0
			after.call()
			return
		hud.close()
		after.call(), false, hud.footer)
	trigger.grab_focus()

func record_full_well() -> void:
	game.score.play_sfx("tick")
	game.talk([["陆","去那边屋檐底下找找。总该有个接雨的桶吧。"]], func():
		game.change_viewpoint(func():
			rules.state.flags.linearFirstRecording = true
			advance("search_riku")
			place_player(Vector2i(7,9),0)
			game.changed()
			game.map.update_view(Vector2(game.from),0,-1,rules,0.0,0.0,game.hud.stage_bottom()),
			func(): game.talk([
				["纱夜","灯纸都贴完一圈了，陆还没回来。出去看看？"],
				["澪","嗯。我也想走走那段坡。"],
			],func(): game.hud.show_notice("澪 · 制灯铺门外"))))

func well_comparison() -> void:
	var labels := viewfinder_panel("DV · 画面对照", [["上一段 · 井里有水", FULL_WELL], ["现在 · 井底干了", DRY_WELL]])
	Evidence.comparison(game.hud, labels, compare_well)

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

func inspect_bridge() -> void:
	if rules.flag("linearBridgeChecked"):
		game.note("细沙上还留着陆的鞋印。东河的浅滩在街东头。")
		return
	game.talk([
		["陆", "葵！苍真！"],
		["", "桥头积了一层细沙。陆退后一步，地上只留了他自己的鞋印。"],
		["陆", "……他俩没走到这儿？"],
	], func():
		rules.state.flags.linearBridgeChecked = true
		rules.add_unique(rules.state.seen, "linear-bridge")
		game.changed(rules.objective()))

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
	game.change_viewpoint(enter_fog, wake_in_fog, 0.55)

func enter_fog() -> void:
	game.hud.close()
	game.score.play_sfx("static", -8.0)
	rules.state.flags.rikuMissing = true
	advance("fog")
	place_player(Vector2i(7, 9), 0)
	game.actions.begin_fog_search("fogTownRiku", "linear-riku-fog")
	game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 0.0, 0.0, game.hud.stage_bottom())

func wake_in_fog() -> void:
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
	advance("aftermath", "present")
	game.changed()
	game.talk([
		["", "灯火稳了。四个人挤在一小圈光里。雾退过街口，檐下挂灯的铁钩锈得发黑。"],
		["苍真", "澪、纱夜、葵……陆呢？"],
		["纱夜", "他去井边补拍了。"],
		["澪", "手机还在灯铺，他也可能回去拿。挨着我走，别再散了。"],
	])

func search_well() -> void:
	if rules.flag("linearWellSearched"):
		game.note("只有回声。灯铺那边也许还有人。")
		return
	game.talk([
		["澪","陆！我们在这儿！"],
		["","水贴着石沿晃了晃。隔了一会儿，街那头传回澪自己的声音。"],
		["纱夜","他说井都干了……" if rules.flag("linearPhotoTouched") else "他会不会没听见？"],
	],func():
		if rules.flag("linearShutterSearched"):
			search_handover(true)
		else:
			rules.state.flags.linearWellSearched = true
			game.changed()
			game.talk([["葵","走，去灯铺。说不定跟他走岔了。"]]))

func closed_workshop() -> void:
	if step() == "discovery" or rules.flag("linearShutterSearched"):
		game.note("铺门紧闭。屋里没有灯，也没人应声。")
		return
	game.talk([
		["澪", "婆婆？……是我们。"],
		["", "门缝里结着一张蛛网。澪收回手，指节上蹭了道灰。"],
		["葵", "是她叫陆去打水的吧？……怎么连她也不见了？", "worried"],
		["纱夜", "……婆婆给我的布还暖着。"],
		["苍真", "我留在门口。万一他回来拿手机呢。"],
	],func():
		if rules.flag("linearWellSearched"):
			search_handover(false)
		else:
			rules.state.flags.linearShutterSearched = true
			game.changed()
			game.talk([["澪","我们去井边。苍真，有动静就喊一声。"]]))

func search_handover(by_well: bool) -> void:
	game.talk([
		["葵","刚才光顾着喊他了。陆拍东西的时候，老爱把镜头盖随手搁在边上。"],
		["葵","我沿着石栏细摸一遍。澪，灯借个光。" if by_well else "我再回井边细找一遍！他要是落了什么，肯定就在石栏附近。"],
		["澪","我往下照，你小心。" if by_well else "我把灯举高。看不见光了就喊我。"],
	],func():
		# Commit the second visit with the actor swap, so a resumed search can always continue.
		game.change_viewpoint(func():
			rules.state.flags.linearWellSearched = true
			rules.state.flags.linearShutterSearched = true
			rules.state.flags.linearAoiByWell = by_well
			advance("discovery")
			place_player(StoryRules.AOI_AT_WELL if by_well else StoryRules.AOI_AT_SHUTTER,0)
			game.changed()
			game.map.update_view(Vector2(game.from),game.facing,-1.0,rules,0.0,0.0,game.hud.stage_bottom()),
			func(): game.hud.show_notice("葵 · 石井旁" if by_well else "葵 · 制灯铺外")))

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
	game.hud.panel("第二章 · 试玩结束", false, false)
	game.hud.on_back = game.show_home
	var title: Label = game.hud.text_label("不应该存在的水", 26, GameHUD.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 90
	game.hud.body.add_child(title)
	var ending: Label = game.hud.text_label("葵攥住那枚小相机，又喊了一遍陆的名字。\n\n山雾尚未散去。\n\n未完待续", 16, GameHUD.IVORY)
	ending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.hud.body.add_child(ending)
	game.hud.option("返回标题", game.show_home)
