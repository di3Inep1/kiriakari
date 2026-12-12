extends RefCounted
## Chapter 3 is separate from the original shrine puzzle and its fog hunt.
## Aoi's recording is made on her own phone and shared before the incident.
## The buried phone is never powered on in the present.

const Terraces := preload("res://scripts/village_terraces.gd")
const Investigation := preload("res://scripts/investigation_viewer.gd")
const Inquiry := preload("res://scripts/linear_shrine_inquiry.gd")
const ART := "res://content/investigation/"
const ROUTE := ["town", "village-lane", "village-upper", "village-shrine"]
const DESCENT_START := Vector2i(20,5)
const DESCENT_END := Vector2i(20,7)
const SLEEVE_REACH := Vector2(19.25,5)
const HALL_FOCUS := {"sh-altar":[256,104], "sh-scrolls":[126,161], "sh-miko-stand":[418,155]}

static func start(game: Node) -> void:
	var rules: StoryRules = game.rules
	if game.in_cutscene or rules.state.linear_step not in ["interlude_search", "ch3_complete"] or not rules.flag("linearCraneMemory"):
		return
	if rules.state.linear_step == "interlude_search" and (not rules.flag("linearInterludeHeardSaya")
		or rules.front_cell() != rules.linear_staged_actors("town")["linear-aoi"]):
		return
	game.hud.close()
	game.change_viewpoint(func():
		game.linear_preview.advance("ch3_route", "present")
		rules.state.zone = "town"
		game.linear_preview.place_player(StoryRules.AOI_AT_WALL, 3)
		game.map.reset_cinematics()
		game.score.set_duck(0.0)
		game.changed()
		game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 0.0),
		func(): intro(game))

static func intro(game: Node) -> void:
	var rules: StoryRules = game.rules
	if rules.flag("linearCh3Intro"):
		return
	game.talk([["葵","我和苍真从桥头回来的时候，巷口的灯还亮着。我一路喊他，总觉得再拐一个弯就能看见他。"]],
		func(): game.show_cg("linearAoiLastPromise", func(): intro_after_cg(game), true))

static func intro_after_cg(game: Node) -> void:
	var rules: StoryRules = game.rules
	game.talk([
		["", "第三章 · 月见神社与葵"],
		["葵", "陆！听得见吗？……我们再往南边喊一声吧。", "worried"],
		["葵", "要是能出去，我们就去找人帮忙。陆肯定还在什么地方等着。", "worried"],
		["苍真", "葵，给我再看看那枚挂饰。锈成这样，会不会是别人掉的？"],
		["葵", "你摸摸布带下面。我剪歪了一角，陆说正好省得认错。"],
		["", "苍真的指腹在缺角上停了一下。他把挂饰放回葵摊开的手心。"],
		["苍真", "……是他的。那条巷子以前能出村。我们先去看一眼。"],
		["纱夜", "这次一起走。你别离我们太远。", "worried"],
		["澪", "我带着灯。你走前面，慢一点。"],
		["", "葵把那枚挂饰收进外套口袋，摸出自己的手机。屏幕上仍然没有信号。"],
		["葵", "没网也能拍。至少别把看到的东西忘了。"],
	], func():
		rules.state.flags.linearCh3Intro = true
		game.changed(rules.objective()))

static func zone_overlay(game: Node, zone: Dictionary) -> Dictionary:
	var rules: StoryRules = game.rules
	var stage: String = rules.state.linear_step
	var id: String = rules.state.zone
	var result := zone.duplicate()
	var objects: Array = []
	if id == "town":
		result.name = "下街"
		objects.append(Terraces.south_wall("ch3-south-west", "南巷口的落石" if rules.active_era() == "present" else "南巷 · 通畅的石路"))
		if stage in ["ch3_ascent", "ch3_shop", "ch3_south"]:
			objects.append(Terraces.point("go-village-lane", "上坡 · 坡中巷",18,2,"exit",1))
		for entry: Dictionary in zone.objects:
			if entry.action in ["go-river","go-archive"]:
				objects.append(Terraces.fog_crossing(entry.action))
			elif entry.action in ["go-town-se-shop", "go-town-workshop"] and stage in ["ch3_shop","ch3_south"]:
				objects.append(entry)
			elif entry.action == "go-station":
				var slope := entry.duplicate()
				slope.merge({"action":"go-"+Terraces.SLOPE,"name":"上坡 · 车站方向"},true)
				objects.append(slope)
			elif entry.action == "well" and stage in ["ch3_shop","ch3_south"]:
				objects.append(entry.merged({"name":"石井 · 水面下的暗处", "mark":"inspect"}, true))
			elif entry.action in ["well", "notice", "save-lantern"]:
				objects.append(entry)
	elif id == Terraces.SLOPE:
		for entry: Dictionary in zone.objects:
			objects.append(game.linear_preview.slope_fog_object() if entry.action == "go-station" else entry)
	elif id in ["village-lane", "village-upper"]:
		for entry: Dictionary in zone.objects:
			objects.append(entry)
	elif id == "village-shrine":
		for entry: Dictionary in zone.objects:
			if entry.action == "village-hall" and stage in ["ch3_hall","ch3_warning","ch3_share","ch3_shop","ch3_south"]:
				var door := entry.duplicate()
				door.merge({"action":"go-shrine-hall","id":"ch3-hall-door","name":"进入拜殿","mark":"exit"}, true)
				objects.append(door)
			else:
				var fixture := entry.duplicate()
				if fixture.action == "village-basin" and stage == "ch3_court":
					fixture.mark = "inspect"
				objects.append(fixture)
		objects.append(Terraces.point("ch3-ema", "绘马架 · 祭典旧札" if stage == "ch3_ascent" else "绘马架 · 祭典准备",6,12,"inspect",1))
		objects.append(Terraces.point("ch3-hokora", "林边小祠",21,11,"inspect" if stage == "ch3_court" else "scenery",1))
	elif id == "shrine-hall":
		for entry: Dictionary in zone.objects:
			var fixture := entry.duplicate()
			if fixture.action == "go-shrine":
				fixture.merge({"action":"go-village-shrine","name":"走出拜殿"}, true)
			else:
				fixture.mark = "inspect"
				if HALL_FOCUS.has(fixture.action):
					fixture.focusAt = HALL_FOCUS[fixture.action]
			objects.append(fixture)
	elif id == "town-workshop":
		var socket := Terraces.point("workshop-socket", "炉边充电的手机", 3,6)
		socket.focusAt = [112,198]
		objects.append(socket)
		for entry: Dictionary in zone.objects:
			if entry.action == "go-town":
				objects.append(entry)
	elif id == "town-se-shop":
		for entry: Dictionary in zone.objects:
			var fixture := entry.duplicate()
			if fixture.action == "asumi": fixture.eras = ["0716"]
			if fixture.action in ["shopMemo","se-lantern-rack","se-window-dishes"]:
				fixture.mark = "inspect"
			objects.append(fixture)
	var cast := rules.linear_staged_actors(id)
	for action: String in cast:
		var tile: Vector2i = cast[action]
		var data: Array = game.linear_preview.ACTORS[action]
		var actor: Dictionary = game.linear_preview.overlay_object(action, data[0], tile.x, tile.y, data[1])
		if id == "village-shrine" and stage in ["ch3_warning","ch3_share"] and action != "linear-miko":
			actor.facing = 2
		elif id in ["shrine-hall", "village-shrine"] and action != "linear-miko":
			actor.facing = 3
		elif id == "town-se-shop":
			actor.facing = 2 if action == "linear-mio" else (1 if action == "linear-soma" else 3)
		elif id == "village-lane" and stage == "ch3_shop":
			actor.facing = 2 if action == "linear-saya" else 3
		elif stage == "ch3_well":
			actor.facing = 0 if action == "linear-mio" else (2 if action == "linear-saya" else 1)
		elif action == "linear-aoi" and stage == "ch3_find_aoi":
			actor.facing = 3
			actor.seated = true
			actor.mark = "talk"
		elif id == "town" and stage in ["ch3_route","ch3_reunited","ch3_search","ch3_complete","ch3_interlude"] and action != "linear-nagi":
			actor.facing = 3 if action == "linear-mio" else 2
		elif action == "linear-miko" or id == "town" and stage == "ch3_ascent":
			actor.facing = 1
		objects.append(actor)
	result.objects = objects
	return result

static func can_travel(rules: StoryRules, target: String) -> bool:
	var stage: String = rules.state.linear_step
	var origin: String = rules.state.zone
	if target == Terraces.SLOPE or origin == Terraces.SLOPE:
		return (target == "town" or origin == "town") and target != origin
	if target == "shrine-hall" or origin == "shrine-hall":
		return (target == "village-shrine" or origin == "village-shrine") and rules.flag("linearCh3HallOpen")
	if target in ["town-se-shop","town-workshop"] or origin in ["town-se-shop","town-workshop"]:
		return (target == "town" or origin == "town") and stage in ["ch3_shop", "ch3_south"]
	var from_index := ROUTE.find(origin)
	var to_index := ROUTE.find(target)
	return from_index >= 0 and to_index >= 0 and absi(to_index - from_index) == 1 and stage in ["ch3_ascent", "ch3_shop", "ch3_south"]

static func after_travel(game: Node, previous: String) -> void:
	var rules: StoryRules = game.rules
	if rules.state.linear_step == "ch3_ascent" and previous == "village-upper" and rules.state.zone == "village-shrine" and not rules.flag("linearShrineMistLifted"):
		rules.state.flags.linearShrineMistLifted = true
		game.save()
		game.talk([["葵","雾散了。从这儿能看见鸟居底下的石阶了。"],["纱夜","我和澪就是在这里喊的……当时连下一级都看不清。" if rules.flag("linearShrineFogHeard") else "嗯，最上面那一级也看得清。我们一起走。"]])

static func descent(game: Node) -> void:
	game.linear_preview.place_player(DESCENT_START, 1)
	var beside := DESCENT_START + Vector2i.LEFT
	game.map.walk_actor("linear-mio", [beside], 2, 0.0, true)
	game.map.set_interaction_marks_visible(false)
	game.map.set_cinematic_focus(true, MapView.feet(Vector2(19.4,6)), 1.33, true)
	game.talk([
		["纱夜", "底下这一级是斜的。我刚踩上去，脚滑了一下。", "worried"],
		["澪", "葵，拉着我的袖口。"],
		["葵", "嗯。你别松，我把手机收好。"],
	], func(): walk_down_together(game), func(line: int):
		if line == 1:
			game.map.walk_actor("linear-mio", [beside, SLEEVE_REACH], 2, .18, game.instant_cinematics()))

static func walk_down_together(game: Node) -> void:
	var instant: bool = game.instant_cinematics()
	game.in_cutscene = true
	game.clear_input()
	game.map.walk_actor("linear-mio", [SLEEVE_REACH, Vector2(SLEEVE_REACH.x, 7), DESCENT_END + Vector2i.LEFT],
		2, game.MOVE_TIME * 2, instant)
	if instant:
		game.linear_preview.place_player(DESCENT_END, 0)
	else:
		var token: int = game.cutscene_token
		game.facing = 0
		game.rules.state.facing = 0
		for row in range(DESCENT_START.y + 1, DESCENT_END.y + 1):
			game.destination = Vector2i(DESCENT_END.x, row)
			game.progress = 0.0
			while game.progress >= 0 and game.cutscene_token == token and game.playing:
				await game.get_tree().process_frame
			if game.cutscene_token != token or not game.playing:
				return
	game.in_cutscene = false
	game.rules.state.flags.linearCh3DescentTalked = true
	game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, instant)
	game.map.set_interaction_marks_visible(true)
	game.changed()

static func travel(game: Node, target: String) -> bool:
	var rules: StoryRules = game.rules
	if not can_travel(rules, target):
		game.hud.show_notice(rules.objective())
		return true
	var landing := Vector2i(-1,-1)
	if target == "village-lane" and rules.state.zone == "village-upper" and rules.state.linear_step == "ch3_shop" and not rules.flag("linearCh3DescentTalked"):
		game.linear_preview.cut_to(target, func(): descent(game), DESCENT_START)
		return true
	elif target == "town" and rules.state.zone == "village-lane":
		landing = Vector2i(18,3)
	elif target == "village-shrine" and rules.state.zone == "shrine-hall":
		landing = Vector2i(14,9)
	game.linear_preview.cut_to(target, func(): game.hud.show_notice(rules.objective()), landing)
	return true

static func interact(game: Node, action: String) -> bool:
	var rules: StoryRules = game.rules
	var stage: String = rules.state.linear_step
	if Inquiry.interact(game, action):
		return true
	if action == "slope-fog":
		game.linear_preview.inspect_slope_fog()
		return true
	if action == "slope-rail":
		game.note("坡灯还在，铁栏另一头却看不见了。")
		return true
	if action.begins_with("go-"):
		if action in ["go-river","go-archive"]:
			game.linear_preview.inspect_bridge_fog(action)
		else:
			travel(game, action.trim_prefix("go-"))
		return true
	match action:
		"ch3-south-west":
			match stage:
				"ch3_route": route_check(game)
				"ch3_south": game.note("墙缝里渗出的水带着黄泥。纱夜朝井那边偏了偏头。散场后，整条街就那边还有水响。")
				"ch3_find_aoi": game.note("暗檐下有一角黄色的发带。澪放低灯，看见墙边蜷着一个人。")
				"ch3_reunited": south_lane(game)
				"ch3_ascent": game.talk([companion_line(rules, "linear-soma")])
				"ch3_shop": game.note("葵停在石墙外。街口没有人应声，井边还有水响。东南小铺也亮着灯，能拿存根去问问。")
				"ch3_search": search_rubble(game)
				_: game.note("这里是街南西侧的旧巷口。")
		"ch3-ema":
			match stage:
				"ch3_ascent": touch_ema(game)
				"ch3_confirm": confirm_date(game)
				_: inspect_art(game, "调查 · 祭灯木札", "ch3-ema-fresh.png", "正面是十五日备灯札。背后新夹着一张「七月十六日 · 收灯回签」。", game.hud.close)
		"linear-nagi":
			if stage == "ch3_find_aoi":
				game.talk([["凪婆婆","这里有人守。你们快去，我看见扎黄发带的姑娘攥着张纸，往南巷去了。"]])
			elif stage == "ch3_reunited":
				game.talk([["凪婆婆","长绳带来了。你们几个都站到街面上去，墙根一直在淌泥水。"]])
			else:
				festival_nagi(game)
		"workshop-socket": game.note("还是炉边那张矮凳。纱夜看见那条打过一个结的充电线，手机仍插在上面。")
		"linear-aoi":
			if stage == "ch3_find_aoi": find_aoi(game)
		"linear-miko":
			if stage == "ch3_warning":
				warning(game)
		"linear-soma":
			if stage == "ch3_share":
				if rules.state.zone == "village-shrine":
					share(game)
			else:
				game.talk([companion_line(rules, "linear-soma")])
		"linear-mio":
			game.talk([companion_line(rules, "linear-mio")])
		"linear-saya":
			game.talk([companion_line(rules, "linear-saya")])
		"village-hall": game.note("拜殿的门合着。没有人应声。")
		"village-basin": game.note("石槽里是干杉叶。" if rules.active_era() == "present" else "竹勺整齐搭在盛水的石槽边。")
		"village-photo":
			if stage == "ch3_ascent":
				game.talk([companion_line(rules, "linear-mio")])
			elif rules.active_era() == "present":
				game.note("玻璃上的水气早干了，只留着几圈擦痕。" if rules.flag("linearPhotoTouched")
					else "橱窗玻璃蒙着灰，隔着窗只看清几张照片的白边。")
			else:
				game.note("橱窗里摆着几张旧街景。玻璃映着街灯，照相馆里一片黑。")
		"village-tree":
			if rules.active_era() == "present":
				game.note("树影盖住半条石阶，枝叶间没有风。")
			else:
				game.note("树上还在往下滴水。远处有人一盏一盏收起河边的灯。")
		"village-lookout", "village-view":
			if stage == "ch3_ascent":
				game.talk([companion_line(rules, "linear-soma")])
			elif rules.active_era() == "present":
				game.note("从高处望去，下街屋顶和南巷一侧全压在暗影里。")
			else:
				game.note("远处的灯铺还亮着一点昏黄的光，再往南便是黑沉沉的河岸。")
		"village-eaves":
			if stage == "ch3_ascent":
				game.talk([companion_line(rules, "linear-mio")])
			elif stage == "ch3_shop":
				game.talk([companion_line(rules, "linear-saya")])
			elif rules.active_era() == "present":
				game.note("风铃的纸尾缠在檐钩上，一动也不动。")
			else:
				game.note("檐水滴在石阶上。收灯绳从檐钩上擦过，风铃轻响了一声。")
		"village-rail":
			if rules.active_era() == "present":
				game.note("岩缝里的水干得发白，只剩石阶边一圈旧水渍。")
			else:
				game.note("雨水贴着岩面渗下来，石阶低处积了一小洼浑水。")
		"well":
			if stage in ["ch3_search", "ch3_complete"]:
				game.note("井水又满到了缺口边缘。灯光一晃，水里映出井沿的断面。")
			elif stage in ["ch3_shop","ch3_south"] and rules.active_era() == "0716":
				festival_well(game)
			elif rules.active_era() == "0716":
				game.note("凪婆婆守在井边，正在向赶来的收灯人招手。")
			else:
				game.note("这就是找到陆的挂饰的井。")
		"notice": game.note("祭典告示已经褪色。" if rules.active_era() == "present" else "收灯人的泥手印蹭在告示下缘。「七月十六日　灯见祭」的红纸被雨打皱了。")
		"save-lantern": game.show_save_menu()
		_: game.hud.show_notice(rules.objective())
	return true

static func festival_nagi(game: Node) -> void:
	if game.rules.flag("linearCh3WorkshopVisited"):
		game.talk([["凪婆婆","他那部小手机还在炉边。收灯的人正往回走，去井边问问。"]])
		return
	game.talk([
		["葵","婆婆，先前来给您打水的男生，后来回来过吗？"],
		["凪婆婆","那孩子？炉边的小手机还在呢。我点灯送船去了，一回来就只见这东西。"],
		["", "凪收进最后一盏湿灯。竹柄上的回签写着「七月十六日　收讫」。"],
		["纱夜","我们上回来，您这盏灯的红绳都还没系紧。"],
		["凪婆婆","是你们几个啊。河面刚撤了灯，我才收的铺子。街南井边还有个人守灯，去问他吧。"],
	], func():
		game.rules.state.flags.linearCh3WorkshopVisited = true
		game.rules.state.flags.linearCh3Festival = true
		game.changed(game.rules.objective()))

static func festival_well(game: Node) -> void:
	if game.linear_preview.step() != "ch3_well":
		game.linear_preview.advance("ch3_well")
	game.linear_preview.place_player(Vector2i(14,19), 2)
	game.changed()
	var rim: Vector2 = game.map.ground_position(MapView.feet(Vector2(15,19.5))) - Vector2(0,19)
	game.hud.show_notice("")
	game.map.set_cinematic_focus(true, rim, 1.4, true)
	game.map.set_interaction_marks_visible(false)
	var flashlight: Sprite2D = game.map.static_light(rim, 22, .40, game.map.map_size.y + 1)
	flashlight.modulate = Color("#b1defc")
	flashlight.visible = false
	var rope := rescue_rope(game.map)
	game.talk([
		["葵","怎么有股味道……澪，把灯往这边挪一点。"],
		["", "井沿那道缺口还在。水已经涨过，石壁留了一道湿线。随着水面一晃，井里翻上来一股腐败的气味。"],
		["", "葵把手机手电贴近石沿。下面卡着一截深色袖口，腕上还绕着一圈窄带。两束光扫过去，那只手始终没有动。脸藏在井壁的阴影里。"],
		["葵","……陆？听得见就动一下，好不好？", "worried"],
		["", "她跪下来，又叫了两声。只有水轻轻拍着石头。澪拉住她的手肘，纱夜朝灯铺那头喊人。"],
		["苍真","葵，手给我。够不着。有人来了，给他们让个位置。"],
		["凪婆婆","我守着井口。阿吉！把长绳带来，再去渡口叫人！"],
		["纱夜","那腕带像他的……可我们没看见脸。"],
		["葵","十五号，他还提着桶跟你说话，对吧？……那张纸我还拿着。"],
		["", "街口有人应了一声。一盘长绳贴着石板滑到井边。澪让开一步，再回身时，身边的小束白光已经灭了。"],
		["澪","葵？……婆婆，井边交给您。我们这就去找她。"],
	], func():
		var rules: StoryRules = game.rules
		rules.state.flags.linearCh3WellWitness = true
		rules.state.flags.linearCh3Festival = true
		game.linear_preview.advance("ch3_find_aoi")
		game.linear_preview.place_player(StoryRules.MIO_AT_WELL, 0)
		game.changed(rules.objective()), func(line: int):
		flashlight.visible = line >= 2 and line < 9
		if line == 4:
			game.map.face_actor("linear-saya", 1)
			game.map.walk_actor("linear-nagi", [Vector2i(11,16),Vector2i(11,17),Vector2i(14,17),Vector2i(14,18)], 0, 1.32, game.instant_cinematics())
		if line == 6:
			game.map.face_actor("linear-soma", 3)
		if line == 9:
			leave_well(game)
			game.map.walk_actor("linear-mio", [StoryRules.MIO_AT_WELL,Vector2i(16,18)], 1, .30, game.instant_cinematics())
			game.map.set_cinematic_focus(true, rim + Vector2(20,-8), 1.48, game.instant_cinematics())
			rope.show()
			var landing := rim + Vector2(19,1)
			if game.instant_cinematics():
				rope.position = landing
			else:
				rope.position = landing + Vector2(81,-18)
				rope.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(rope,"position",landing,.42))

static func leave_well(game: Node) -> void:
	# Aoi slips along the street while the camera stays with the rescue.
	var edge := Vector2i(5,19)
	if game.instant_cinematics():
		game.linear_preview.place_player(edge, 1)
		return
	var token: int = game.cutscene_token
	game.facing = 1
	game.rules.state.facing = 1
	for x in range(game.from.x - 1, edge.x - 1, -1):
		if not game.playing or token != game.cutscene_token or game.linear_preview.step() != "ch3_well":
			return
		game.destination = Vector2i(x,edge.y)
		game.progress = 0.0
		while game.progress >= 0.0 and game.playing and token == game.cutscene_token and game.linear_preview.step() == "ch3_well":
			await game.get_tree().process_frame

static func rescue_rope(map: MapView) -> Line2D:
	# A continuous coil with a loose end. Its shadow and fibre travel together.
	var shadow := Line2D.new()
	shadow.name = "RescueRope"
	shadow.width = 3.1
	shadow.default_color = Color("#493425")
	for i in range(49):
		var angle := i * TAU / 16.0
		var radius := 5.0 + i * .13
		shadow.add_point(Vector2(cos(angle)*radius, sin(angle)*radius*.48))
	shadow.add_point(Vector2(16,6))
	shadow.add_point(Vector2(22,4))
	var fibre := Line2D.new()
	fibre.points = shadow.points
	fibre.width = 1.45
	fibre.position.y = -.8
	fibre.default_color = Color("#b49b76")
	shadow.add_child(fibre)
	shadow.z_index = roundi(MapView.feet(Vector2(15,20)).y * 2)
	shadow.hide()
	map.world.add_child(shadow)
	return shadow

static func find_aoi(game: Node) -> void:
	game.hud.show_notice("")
	var corner: Vector2 = game.map.ground_position(MapView.feet(Vector2(StoryRules.AOI_AT_LANE_EAVES)))
	game.map.set_cinematic_focus(true, corner - Vector2(0,16), 1.42, game.instant_cinematics())
	game.map.set_interaction_marks_visible(false)
	game.talk([
		["", "南巷的灯已经收了。葵背抵着石墙，坐在檐下。空钩下刻着「西口收灯」，旁边留着和十五号存根一样的半月印。她手里那张纸的边都起了毛。"],
		["葵","我把纸贴回这里，又翻过来。能试的方向都试了。街上还是那几盏没收走的灯。"],
		["", "黄泥水顺着墙根淌过葵的鞋尖。澪挨着她蹲下，把灯搁在靠街的干石板上。"],
		["澪","我坐一会儿，行吗？"],
	], func(): game.show_cg("linearAoiPromise", func():
		game.talk([
			["葵","我没看清他的脸。要是能回十五号，我就到门口等他。桶再沉我也帮他提。"],
			["", "澪在她旁边坐下。过了一会儿，葵松开攥着挂饰的那只手，腾了半块干石板给她。"],
			["纱夜","婆婆还在井边。她答应我，一看清是谁，就派人来告诉我们。"],
			["", "苍真留在檐口。等葵把纸折好，他才把手伸过来。"],
			["葵","嗯。澪，拉我一把。我腿麻了。"],
			["", "澪扶着她站起来。两个人挪出屋檐，回到纱夜身边。"],
		], func():
			game.linear_preview.advance("ch3_reunited")
			game.rules.state.flags.linearCh3FoundAoi = true
			game.linear_preview.place_player(StoryRules.AOI_AT_WALL, 3)
			game.changed(game.rules.objective())), true))

static func companion_line(rules: StoryRules, actor: String) -> Array:
	var stage: String = rules.state.linear_step
	var zone: String = rules.state.zone
	match stage:
		"ch3_route":
			match actor:
				"linear-soma": return ["苍真", "石井西边有条小巷，在木屋边上拐弯。我地图上标过。先看看通不通，别往石堆里钻。"]
				"linear-mio": return ["澪", "灯一直在亮着。你走前面看路，我们就在你后头几步。"]
				_: return ["纱夜", "口袋里的挂饰收好了吗？慢一点走，石板靠南这边有点暗。", "worried"]
		"ch3_ascent":
			match zone:
				"town":
					match actor:
						"linear-soma": return ["苍真", "西侧落石长满青苔，不是今晚刚塌的。别硬搬，先沿北坡上神社找记录。"]
						"linear-mio": return ["澪", "北坡的台阶在街北边，从制灯铺东侧那边上去就是。"]
						_: return ["纱夜", "我真不想把那张堵死的照片留在这儿……走吧，早点上山看看有没有人。", "worried"]
				"village-lane":
					match actor:
						"linear-soma": return ["苍真", "上次我们只到桥头，北坡这段我也是头一回走。两边门户都锁死了，继续往东转上石阶。"]
						"linear-mio":
							return ["澪", "风铃一点都不动……上回这一路还听得见雨声。" if rules.flag("linearPhotoTouched")
								else "风铃一点都不动。葵，你听，连屋檐下都没有滴水声。"]
						_: return ["纱夜", "靠岩台这边留心脚下。这会儿没下雨，石阶边还是有些潮。"]
				"village-upper":
					match actor:
						"linear-soma": return ["苍真", "到这层高处了，还是看不见河面。前面偏西那段台阶，在地图上就是通往神社的参道。"]
						"linear-mio":
							return ["澪", "就是这扇窗。上回我刚看清照片，雨声就断了。" if rules.flag("linearPhotoTouched")
								else "右边像是间照相馆。窗里有照片，门还是关着的。"]
						_: return ["纱夜", "路过这扇窗我心里还是毛毛的。神社会不会也像刚才的铺子一样空着？"]
				_:
					match actor:
						"linear-soma": return ["苍真", "神社里没点灯，也没有守夜的人。左侧绘马架下似乎还压着木札，过去看看。"]
						"linear-mio": return ["澪", "鸟居后面静得过分……先去左边看那些牌子，小心别踩到石槽边的落叶。"]
						_: return ["纱夜", "殿门也是合着的。葵，你拍照片的时候别离我太远。", "worried"]
		"ch3_confirm":
			match actor:
				"linear-soma": return ["苍真", "风突然变暖了……你也感觉到了？葵，再去照近点看那块木札。", "startled"]
				"linear-mio": return ["澪", "引灯刚才自己颤了一下……你再看看札上的字是不是真变清楚了。", "worried"]
				_: return ["纱夜", "地上的落叶刚才还是干的！这到底是怎么把我们换过来的……", "startled"]
		"ch3_court":
			var basin := rules.flag("linearCh3Basin")
			var hokora := rules.flag("linearCh3Hokora")
			if basin and hokora:
				match actor:
					"linear-soma": return ["苍真", "两枚印子对上了。拜殿门边的木闩应当能提起来了，走吧。"]
					"linear-mio": return ["澪", "两条提示凑在一起就能开门了。去拜殿门前试试看。"]
					_: return ["纱夜", "木牌能叠上了……我们一起进拜殿看看吧，谁也别留在外头。"]
			elif basin:
				match actor:
					"linear-soma": return ["苍真", "先顺着水面顺序记下「月在川前」。另一半顺序应该留在林边小祠那头，去看看纱夜那边。"]
					"linear-mio": return ["澪", "水槽边只刻了半段顺序。另一枚印子还在东边林下的小祠那里。"]
					_: return ["纱夜", "小祠这边木牌背面写着字呢，葵，你快过来对一下。"]
			elif hokora:
				match actor:
					"linear-soma": return ["苍真", "知道了「先月后山」。剩下那条线索多半就在西侧手水舍的石刻上，过去认认。"]
					"linear-mio": return ["澪", "西边这个石槽灌满水了，水底好像刻着印记。过来我照给你看。"]
					_: return ["纱夜", "我已经把小祠木牌背面的话记下了。再去看看澪那边的石槽吧。"]
			else:
				match actor:
					"linear-soma": return ["苍真", "旧札是十五日备灯，新的回签是十六日收灯。两枚印子大概对应手水舍和林边那座小祠。"]
					"linear-mio": return ["澪", "水纹那个刻痕，应该就在手水舍石槽那儿。我去石槽边帮你照着。"]
					_: return ["纱夜", "林边那座小祠……怎么背阴处也有字？我过去帮你看一眼背面。"]
		"ch3_hall":
			if zone != "shrine-hall":
				match actor:
					"linear-soma": return ["苍真", "拜殿门已经滑开了，祭典的纸面记录多半收在里面。进去吧。"]
					"linear-mio": return ["澪", "里头摆着四枚灯印，还有两盏供灯。进去看看。"]
					_: return ["纱夜", "外头太黑了，还是快进拜殿吧。"]
			var has_scroll := rules.flag("linearCh3Scroll")
			var has_sash := rules.flag("linearCh3Sash")
			if has_scroll and has_sash:
				match actor:
					"linear-soma": return ["苍真", "四条都记下了。葵，你到神镜前排排看。"]
					"linear-mio": return ["澪", "你去排，我帮你照着那四个槽。"]
					_: return ["纱夜", "木印还在手边。别急，一个一个来。"]
			match actor:
				"linear-soma":
					return ["苍真", "再看看右边衣带上的小签。" if has_scroll else "左边桌上摊着一卷古卷，先看看画的是什么。"]
				"linear-mio":
					if has_scroll:
						return ["澪", "右边太暗了。我帮你照着，你看看衣带上的小签。"]
					if has_sash:
						return ["澪", "把灯往左边挪一点，桌上那卷古卷就能看清了。"]
					return ["澪", "神镜前有四道浅槽，旁边没有写顺序。"]
				_:
					return ["纱夜", "右边那套巫女服的衣带上，好像别着一张小签。" if not has_sash else "左边桌上那卷古卷，也翻开看看吧。"]
		"ch3_warning":
			if zone == "shrine-hall":
				match actor:
					"linear-soma": return ["苍真", "等等……刚才殿外东侧是不是有人走过去？手里有存根，出去问清楚。"]
					"linear-mio": return ["澪", "听见木阶那边响了一声……是守神社的人回来了吗？"]
					_: return ["纱夜", "谁在外面？……葵，你手里拿好存根，出去的时候慢点。", "worried"]
			else:
				match actor:
					"linear-soma": return ["苍真", "是……刚才那身红白衣服？先别靠太近，问清楚她知不知道陆的下落。", "worried"]
					"linear-mio": return ["澪", "站在林子边缘那个人……你先过去喊她一声，我们就在这儿盯着。"]
					_: return ["纱夜", "红白的衣服……怎么会有巫女站在树影底下？葵，小心点！", "startled"]
		"ch3_share":
			if zone == "shrine-hall":
				match actor:
					"linear-mio": return ["澪", "苍真还在殿外。我们出去，先给他看你拍到的。"]
					_: return ["纱夜", "葵，慢点。我们一起出去找苍真。"]
			else:
				match actor:
					"linear-mio": return ["澪", "刚才听见你喊了一声。手机里录到了什么？先给苍真看。", "worried"]
					_: return ["纱夜", "葵，你的手在抖……来，站到我们这边。", "worried"]
		"ch3_shop":
			match zone:
				"shrine-hall", "village-shrine":
					match actor:
						"linear-soma": return ["苍真", "林子里也没留下脚印。别停留了，拿着东南小铺的存根马上下山。", "worried"]
						"linear-mio": return ["澪", "存根收好。回签上写着街南石井，我们下去找人，沿路再喊喊陆。"]
						_: return ["纱夜", "我老记着录像最后那句「别分开」……我们挨紧一点下台阶。", "worried"]
				"village-upper":
					match actor:
						"linear-soma": return ["苍真", "河边的灯都收起来了，跟那张十六号的回签对得上。快走，天不早了。", "worried"]
						"linear-mio": return ["澪", "那间照相馆里面黑着，没人。刚才在神社录到的声音，怎么越想越像有人在急着提醒我们……"]
						_: return ["纱夜", "录像里她脸糊成一团那一下，我现在想起来手心还是凉的。前面再下一段坡就是了。", "worried"]
				"village-lane":
					match actor:
						"linear-soma": return ["苍真", "石阶比刚才干些，但踩下去还是得看稳。下到主街以后往东南边走。"]
						"linear-mio": return ["澪", "风铃在风里响了一声……至少这里不像刚才那样死沉沉的了。"]
						_: return ["纱夜", "到下面以后真要去东南小铺？那家店在街南排东边，离南巷可不远……", "worried"]
				"town":
					match actor:
						"linear-soma": return ["苍真", "前面南排东边那间就是东南小铺，里头亮着灯，去问问收灯的去向。"]
						"linear-mio": return ["澪", "井沿那道缺口就在前面。我把灯带过去，葵，你别探得太深。"]
						_: return ["纱夜", "婆婆的铺门开着。可以去问她陆回去过没有……也许只是我们走岔了。", "worried"]
				_:
					var has_mark := rules.flag("linearCh3PaperMark")
					var has_pins := rules.flag("linearCh3Pinholes")
					if has_mark and has_pins:
						match actor:
							"linear-soma": return ["苍真", "两处都看过了。葵，你拿着存根去柜台对一对。"]
							"linear-mio": return ["澪", "水印和孔眼都摸清楚了。去柜台试试能不能拼上那张撕走的另一联。"]
							_: return ["纱夜", "半月的水印……我也记住了。把存根拿去柜台对吧。"]
					else:
						match actor:
							"linear-soma": return ["苍真", "先把存根拿给柜台那位看看。这里的单子，她比我们熟。"]
							"linear-mio":
								if has_pins:
									return ["澪", "碟下的双针和存根的孔距一样。去看看纱夜旁边的纸架吧。"]
								return ["澪", "窗边有只蓝边碟。风从缝里进来，可它底下的纸一点都没动。"]
							_:
								if has_mark:
									return ["纱夜", "架上的纸都有半月水印。再去看看窗边碟子下面压着什么。"]
								return ["纱夜", "左边架子上叠着好多糊灯的纸，透着光好像有暗纹。"]
		"ch3_south":
			match zone:
				"town-se-shop":
					match actor:
						"linear-soma": return ["苍真", "收灯地点正好写着「南巷西口，石墙外」。跟红白身影警告的正是同一处——出去后只站在街上看，绝对别进巷。", "worried"]
						"linear-mio": return ["澪", "单子已经对出来了。我们先在井边叫一声。收灯的人沿着这条街回来，婆婆的店门也还开着。"]
						_: return ["纱夜", "怎么偏偏又是南巷……我们三个站在街面上陪着你，看一眼就走。", "worried"]
				"town":
					match actor:
						"linear-soma": return ["苍真", "收灯的人要从井边过。先在那儿问问，别往巷子里找。", "worried"]
						"linear-mio": return ["澪", "井沿有动静……葵，手机的手电还能开吗？我这盏灯照不深。", "worried"]
						_: return ["纱夜", "我朝婆婆的铺门再喊一声。你们留心井边，我跟得上。", "worried"]
				_:
					match actor:
						"linear-soma": return ["苍真", "收灯地点已经查清了。回下街，先去井边找还没散的人。"]
						"linear-mio": return ["澪", "先沿台阶下去吧。我想再照照那口井，刚才经过时太暗了。"]
						_: return ["纱夜", "婆婆的铺门还开着。我们下去问问，别再错过人了。", "worried"]
		"ch3_find_aoi":
			match actor:
				"linear-soma": return ["苍真", "她拿走了十五号的存根。沿街找，看见她就叫我们。别往巷子里面钻。", "worried"]
				_: return ["纱夜", "葵！……她刚才就在我旁边。澪，我们一起沿街找，婆婆会守着井。", "worried"]
		"ch3_reunited":
			match actor:
				"linear-mio": return ["澪","手给我。就站在这儿照，我能看见你手机上的墙角。"]
				"linear-soma": return ["苍真","墙根在渗水，别往檐里面走。纱夜，给她俩留条退路。"]
				_: return ["纱夜","葵，我就在你后面。你站起来的时候头还晕不晕？","worried"]
		"ch3_search":
			if actor == "linear-soma":
				return ["苍真", "别硬抬石块，上面还有松动的碎石。……她一直站在我们前面，先照照石缝底端有没有留下的东西。", "worried"]
			return ["纱夜", "澪……她刚才还在这里，手机还举在手里……怎么一眨眼又是这些长苔的石头。", "startled"]
		_:
			if actor == "linear-soma":
				return ["苍真", "过东口小桥就能上旧校。先找找书库，看当时有没有人登记过这场塌方。", "worried"]
			return ["纱夜", "挂饰还在她口袋里……这次无论去哪儿，我们三个都不要再离手了。", "worried"]

static func route_check(game: Node) -> void:
	game.linear_preview.place_player(StoryRules.AOI_AT_WALL, 3)
	frame_wall(game)
	game.talk([
		["", "南巷西口堆着几块大石。石缝里长着苔，连一人通过的空隙都没有。"],
		["葵", "这条路也不通……陆不会被困在这后面吧？"],
		["苍真", "别搬石头。这里是旧巷，不是能确认安全的出镇路。先去神社找人和记录。"],
		["葵", "我拍一张。至少记得这里堵成什么样。"],
		["", "手机快门响了一声。"],
	], func(): inspect_art(game, "调查 · 南巷旧路", "ch3-south-blocked.png",
		"现世 · 大石堵住西侧巷口，石缝长满青苔。", func():
			game.rules.state.flags.linearCh3BlockedSeen = true
			game.linear_preview.advance("ch3_ascent")
			game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, game.instant_cinematics())
			game.map.set_interaction_marks_visible(true)
			game.changed(game.rules.objective())))

static func touch_ema(game: Node) -> void:
	inspect_art(game, "调查 · 祭典旧札", "ch3-ema-aged.png", "木色发暗，只有日期依稀可辨。", func(): touch_ema_dialogue(game))

static func touch_ema_dialogue(game: Node) -> void:
	game.talk([
		["", "神社里没有应门的人。左侧绘马架下压着一块发黑的木札，能辨出「七月十五日」几个字。"],
		["葵", "十五号……十六号是祭典。要是能回到那时候，说不定能找到陆。", "worried"],
		["澪", "这里以前好像也……"],
		["", "澪扶住木架。灯火一颤，木札从她指尖滑过。"],
		["纱夜", "澪？你的灯刚才闪了一下。", "startled"],
		["", "一声短促的嗡鸣。"],
	], func():
		game.change_viewpoint(func():
			game.linear_preview.advance("ch3_confirm", "0716")
			game.score.play_sfx("era")
			game.changed(),
			func(): game.talk([
				["葵", "等等。那块札上的字……刚才还看不清。", "startled"],
				["苍真", "先别散开。再看看那块札。"],
			]), .18))

static func confirm_date(game: Node) -> void:
	inspect_art(game, "调查 · 祭灯木札", "ch3-ema-fresh.png", "正面写着「七月十五日　今日备灯，明晚放灯」。木札背后露出一角蓝边纸。", func():
		game.hud.panel("调查 · 收灯回签", false, false)
		game.hud.paragraph("灯见祭　河灯交还", GameHUD.GOLD)
		game.hud.paragraph("七月十六日　收讫")
		game.hud.paragraph("街南石井　　存根留殿\n签收处只留下半个湿印。")
		game.hud.option("继续", func(): game.hud.close(); confirm_date_dialogue(game)).grab_focus()
		game.hud.size_menu_for_touch())

static func confirm_date_dialogue(game: Node) -> void:
	game.talk([
		["", "澪翻过木札。背后夹着一小条蓝边纸，印泥在她指腹上留下一道红。"],
		["苍真", "正面写的是十五号备灯。背面这张十六号的回签还湿着。你看这行小字，「街南石井」。"],
		["葵", "有人在井边收灯？他也许见过陆。谁签的？"],
		["纱夜", "只剩半个店印。底下写着「存根留殿」。"],
		["葵", "那我先拿存根。下去以后，总得知道该找谁问。"],
		["澪", "纸边上还画着灯印。这个像水纹，刚才洗手的石槽边就有。"],
		["葵", "好，我去石槽。纱夜，你看看林边那座小祠。"],
	], func():
		game.rules.state.flags.linearCh3DateConfirmed = true
		game.rules.state.flags.linearCh3EmaReceiptRead = true
		game.rules.state.flags.linearCh3Festival = true
		game.linear_preview.advance("ch3_court")
		game.changed(game.rules.objective()))

static func warning(game: Node) -> void:
	game.talk([
		["葵", "你好！你有没有看到一个拿 DV 的男生？他叫陆。", "worried"],
		["", "红白衣袖的女孩回过头，抬手示意葵停下。"],
		["葵", "等等，我不是来捣乱的。我们找不到他了……可以把你说的话录下来吗？", "worried"],
		["", "葵打开自己手机的录像功能。"],
	], func(): phone_record(game))

static func phone_record(game: Node) -> void:
	var hud: GameHUD = game.hud
	hud.panel("手机 · 录像", false, false, false, null, false, false, true)
	hud.on_back = func(): pass
	phone_frame(game, "待录 · 神社林边", false)
	hud.paragraph("将镜头对准红白身影。手机没有网络，但可以本地录制。")
	hud.option("录制", func():
		if game.in_cutscene:
			return
		game.score.play_sfx("tick")
		phone_sequence(game, false, func():
			game.talk([
				["", "话音断了。葵还举着手机，画面里只剩下空荡荡的石径。"],
				["葵", "等一下！……怎么人突然没了？我先把这段给他们看。", "startled"],
			], func():
				game.rules.state.flags.linearCh3WarningRecorded = true
				game.linear_preview.advance("ch3_share")
				game.changed(game.rules.objective()))), false, hud.footer).grab_focus()
	hud.size_menu_for_touch()

static func phone_frame(game: Node, label: String, replay: bool, video: VideoStreamPlayer = null) -> Label:
	var hud: GameHUD = game.hud
	var center := CenterContainer.new()
	hud.body.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GameHUD.skin(Color("#11191a"), Color("#70827d"), 9, 9))
	center.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	var status := hud.text_label(label, 14, Color("#ed8274") if label.begins_with("REC") else GameHUD.GOLD)
	status.name = "Chapter3PhoneStatus"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(status)
	var file := ART + "phone-miko-warning.png"
	var picture := TextureRect.new()
	picture.name = "Chapter3PhonePicture"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var height := clampf(hud.root.size.y * .43, 130.0, 310.0)
	picture.custom_minimum_size = Vector2(height * .75, height)
	if ResourceLoader.exists(file, "Texture2D"):
		picture.texture = load(file) as Texture2D
	else:
		picture.texture = game.map.actor_frame(1, 0)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stack.add_child(picture)
	if video:
		picture.add_child(video)
		video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caption := hud.text_label("已存到手机 · 本地录像" if replay else "无信号 · 本地录像", 12)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(caption)
	return status

const WARNING_TEXT := "红白身影：快回去……南边的石巷，不要再往里走！\n葵：为什么？你知道陆在哪里吗？\n红白身影：别分开。告诉他们……"
const WARNING_CUES := [0.0, 2.1, 3.7]
const WARNING_FULL := preload("res://content/investigation/phone-miko-warning-full.ogv")
const WARNING_TURN := preload("res://content/investigation/phone-miko-warning-turn.ogv")

static func _run_phone_video(game: Node, video: VideoStreamPlayer, status: Label, subtitle: Label, progress: ProgressBar, playback: bool, excerpt: bool, replay_btn: Button, next: Button) -> void:
	var lines := WARNING_TEXT.split("\n")
	var cue := lines.size() - 1 if excerpt else 0
	var offset: float = WARNING_CUES[cue]
	var sfx_state := {"start": false, "glitch": false, "vanish": false}
	game.in_cutscene = true
	game.clear_input()
	if is_instance_valid(replay_btn):
		replay_btn.disabled = true
	next.disabled = true
	progress.value = 0.0
	var release_input := func(): game.in_cutscene = false
	if not video.tree_exiting.is_connected(release_input):
		video.tree_exiting.connect(release_input, CONNECT_ONE_SHOT)
	video.play()
	while video.is_playing():
		var position := video.stream_position
		var timecode := offset + position
		while cue + 1 < lines.size() and timecode >= WARNING_CUES[cue + 1]:
			cue += 1
		if timecode >= 0.05 and not sfx_state.start:
			sfx_state.start = true
			if excerpt:
				game.score.play_sfx("static", -4.5)
				game.score.play_sfx("whisper", -7.0)
			else:
				game.score.play_sfx("tick", -8.0)
		if not excerpt and timecode >= 3.7 and not sfx_state.glitch:
			sfx_state.glitch = true
			game.score.play_sfx("static", -4.5)
			game.score.play_sfx("whisper", -6.5)
		if ((not excerpt and timecode >= 4.7) or (excerpt and position >= 1.0)) and not sfx_state.vanish:
			sfx_state.vanish = true
			game.score.play_sfx("static", -2.5)
		status.text = ("播放 · " if playback else "REC · ") + "00:%02d" % int(timecode)
		subtitle.text = lines[cue]
		progress.value = position
		await video.get_tree().process_frame
		if not is_instance_valid(video) or not video.is_inside_tree():
			return
	if video.tree_exiting.is_connected(release_input):
		video.tree_exiting.disconnect(release_input)
	game.in_cutscene = false
	status.text = "回放结束" if playback else "已保存 · 本地记录"
	subtitle.text = lines[-1] if excerpt else WARNING_TEXT
	progress.value = progress.max_value
	if is_instance_valid(replay_btn):
		replay_btn.disabled = false
	next.disabled = false
	next.grab_focus()

static func phone_sequence(game: Node, playback: bool, after: Callable, replay := false, return_caption := "返回手记") -> void:
	var hud: GameHUD = game.hud
	hud.panel("手机 · 巫女的警告" if playback else "手机 · 录像", false, false, false, null, false, false, true)
	hud.on_back = func(): pass
	var excerpt := playback and not replay
	var video: VideoStreamPlayer
	if not game.instant_cinematics():
		video = VideoStreamPlayer.new()
		video.name = "Chapter3PhoneVideo"
		video.expand = true
		video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		video.stream = WARNING_TURN if excerpt else WARNING_FULL
	var status := phone_frame(game, "播放 · 00:00" if playback else "REC · 00:00", playback, video)
	var subtitle := hud.text_label("", 16)
	subtitle.name = "Chapter3PhoneSubtitle"
	subtitle.custom_minimum_size.y = 48
	hud.body.add_child(subtitle)
	var progress := ProgressBar.new()
	progress.name = "Chapter3PhoneProgress"
	progress.max_value = 1.9 if excerpt else 5.6
	progress.show_percentage = false
	progress.custom_minimum_size.y = 5
	hud.body.add_child(progress)
	var replay_btn: Button = null
	if video:
		replay_btn = hud.option("重播", func(): pass, true, hud.footer)
	var next := hud.option(return_caption if replay else "继续", func():
		hud.close()
		after.call(), true, hud.footer)
	hud.size_menu_for_touch()
	if video:
		replay_btn.pressed.connect(func():
			if not game.in_cutscene:
				_run_phone_video(game, video, status, subtitle, progress, playback, excerpt, replay_btn, next))
		await _run_phone_video(game, video, status, subtitle, progress, playback, excerpt, replay_btn, next)
		if replay:
			hud.on_back = after
		return
	var lines := WARNING_TEXT.split("\n")
	game.in_cutscene = false
	status.text = "回放结束" if playback else "已保存 · 本地记录"
	subtitle.text = lines[-1] if excerpt else WARNING_TEXT
	progress.value = progress.max_value
	next.disabled = false
	next.grab_focus()
	if replay:
		hud.on_back = after

static func warning_review(game: Node, after: Callable, replay := false, return_caption := "返回手记") -> void:
	if not replay:
		phone_sequence(game, true, after)
		return
	var hud: GameHUD = game.hud
	hud.panel("手机 · 巫女的警告", false, false, false, null, false, false, true)
	hud.on_back = after if replay else func(): pass
	phone_frame(game, "回放 · 神社林边", true)
	hud.paragraph(WARNING_TEXT)
	hud.option("播放", func(): phone_sequence(game, true, after, true, return_caption), false, hud.footer)
	hud.option(return_caption if replay else "继续", func():
		hud.close()
		after.call(), false, hud.footer).grab_focus()
	hud.size_menu_for_touch()

static func share(game: Node) -> void:
	game.talk([
		["葵", "你们看！刚才那个人在说南边的石巷。", "worried"],
		["苍真", "等一下，最后她回头的时候说了什么？倒回去一点。", "worried"],
	], func(): game.show_cg("linearAoiWarning", func(): warning_review(game, func():
		game.talk([
			["苍真", "最后那一瞬，她的脸像被噪点整块糊掉了……人影也没往林子里跑，直接从石径上散开了。", "worried"],
			["纱夜", "声音太杂了，但最后那句没错——她在说「别分开」。不是在吓我们。", "startled"],
			["澪", "南巷……刚才不是被石头堵住了吗？", "worried"],
			["苍真", "拜殿的存根上有东南小铺的店印。我们可以问收灯的人，有没有见过陆。"],
			["葵", "好。如果陆也经过那里，说不定会留下一点东西。"],
			["纱夜", "一起下山。路过井边、铺门都喊他一声。谁也别钻进巷子。", "worried"],
		], func():
			game.rules.state.flags.linearCh3WarningShared = true
			game.linear_preview.advance("ch3_shop")
			game.changed(game.rules.objective()))), true))

static func south_lane(game: Node) -> void:
	game.linear_preview.place_player(StoryRules.AOI_AT_WALL, 3)
	game.map.face_actor("linear-mio", 3)
	frame_wall(game)
	game.talk([
		["澪","手机给我照一下。你拍的那张，墙角正好有道裂缝。"],
		["葵","是这里。上面那块石头还在墙里……底下怎么全是泥水？"],
		["苍真","照片里，长了苔的石头已经掉下来了。眼下它还在墙上。井里的水也变了，回签的印泥还是湿的。"],
		["苍真","一张纸可能写错。可这几样都对得上。我们脚下的街，确实是十六号祭后的那条。"],
		["澪","上回是照片，山上是木札。这次把纸贴回去，却没动静。那层「茧」究竟留下了什么？" if game.rules.flag("linearPhotoTouched") else "上回是日历，山上是木札。这次把纸贴回去，却没动静。那层「茧」究竟留下了什么？"],
	], func(): compare_lane(game, func():
		frame_wall(game)
		game.talk([
			["", "一粒湿砂弹在手机壳上。头顶一声闷响，墙缝里的泥水忽然涌了出来。"],
			["苍真","石头在走！回街上，快！", "startled"],
			["", "两个人的鞋尖都朝着街面。澪拉着葵往回退。半截石墙垮进巷口，身后的灯一齐灭了。"],
			["纱夜","澪！葵！", "startled"],
		], func(): incident(game), func(line: int):
			if line == 0 or line == 2:
				game.map.pulse_shake(1.3 if line == 0 else 3.5)
			if line == 0: game.score.play_sfx("step_stone", -4.0)
			if line == 1:
				game.facing = 0
				game.rules.state.facing = 0
				game.map.face_actor("linear-mio", 0)
			if line == 2:
				game.map.show_south_rockfall(game.rules.layout("town").props))))

static func frame_wall(game: Node) -> void:
	var center: Vector2 = game.map.ground_position(MapView.feet(Vector2(12,22.55)))
	game.map.set_cinematic_focus(true, center, 1.44, true)
	game.map.set_interaction_marks_visible(false)
	game.hud.play.hide()
	game.map.update_view(Vector2(game.from), game.facing, -1, game.rules, 0.0)

static func incident(game: Node) -> void:
	game.score.play_sfx("era", 1.5)
	game.score.play_sfx("static", -2.5)
	if not game.instant_cinematics():
		game.map.pulse_shake(3.2)
		game.map.set_dread(0.85)
		game.score.set_duck(0.9)
	game.change_viewpoint(func():
		game.rules.state.flags.linearCh3OpenSeen = true
		game.rules.state.flags.linearCh3AoiMissing = true
		game.linear_preview.advance("ch3_search", "present")
		game.linear_preview.place_player(StoryRules.MIO_AT_WALL, 0)
		game.score.play_sfx("whisper", -3.0)
		game.changed()
		frame_wall(game),
		func(): aftermath(game), .32)

static func aftermath(game: Node) -> void:
	if game.rules.flag("linearCh3Aftermath"):
		return
	if game.from != StoryRules.MIO_AT_WALL:
		game.linear_preview.place_player(StoryRules.MIO_AT_WALL, 0)
	frame_wall(game)
	game.in_cutscene = true
	game.clear_input()
	game.wait_beat(1.4, func():
		game.in_cutscene = false
		call_for_aoi(game))

static func call_for_aoi(game: Node) -> void:
	game.talk([
		["澪", "葵？", "startled"],
		["", "手里那截湿袖子空了。澪回过身，提灯的光落在石缝的厚苔上。"],
		["纱夜", "我看见你拉她往这边退了。葵！听得见吗？", "startled"],
		["苍真", "葵！听得到吗？", "worried"],
		["", "三个人停在石堆前，喊声没有得到回应。"],
		["澪", "不要碰松动的石头。先看看能不能发现她留下的东西。", "worried"],
	], func():
		game.rules.state.flags.linearCh3Aftermath = true
		game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, game.instant_cinematics())
		game.changed(game.rules.objective()), func(line: int):
		if line == 1:
			game.facing = 2
			game.rules.state.facing = 2)

static func search_rubble(game: Node) -> void:
	game.linear_preview.place_player(StoryRules.MIO_AT_WALL, 2)
	game.map.inspecting_rubble = true
	game.map.face_actor("linear-saya", 2)
	game.map.face_actor("linear-soma", 2)
	frame_wall(game)
	game.talk([
		["", "澪在石堆左边蹲下来，把灯往右送了送。石缝深处露出一角布料，已经褪成很淡的黄色。"],
		["纱夜", "那是葵的发带！旁边……是她的手机？", "startled"],
		["", "手机玻璃已经碎裂，屏幕没有亮。发带和手机都被压在深处，无法从外面抽出。"],
		["苍真", "不要拉。那块石头不是我们搬得动的。", "worried"],
	], func(): inspect_art(game, "调查 · 落石下的遗物", "ch3-ribbon-phone.png",
		"现世 · 黄色发带与黑屏碎裂手机被压在旧落石底部。没有发现葵，也没有读取手机内容。", func(): game.show_cg("linearThreeRemain", func():
			game.talk([
				["纱夜", "陆的挂饰也是……明明刚才还好好的。", "worried"],
				["苍真", "我们都听过葵录下的警告。我看见她在往外退。刚落下的石头，怎么会长这么厚的苔？", "worried"],
				["澪", "她还拿着陆的挂饰。现在连她也不见了。", "worried"],
				["苍真", "地图上标了，过东口小桥还能上旧校。书库里也许留着这条巷子的灾害记录。"],
				["纱夜", "那我们三个……绝对不能再分开了。", "worried"],
			], func():
				game.rules.state.flags.linearCh3EvidenceFound = true
				game.linear_preview.advance("ch3_complete")
				game.changed()
				game.linear_preview.end_chapter()), true)))

static func evidence_picture(game: Node, name: String) -> Control:
	var hud: GameHUD = game.hud
	var path := ART + name
	var picture: Texture2D = null
	if ResourceLoader.exists(path, "Texture2D"):
		picture = load(path) as Texture2D
	elif name in ["ch3-south-blocked.png", "ch3-south-open.png", "ch3-ribbon-phone.png"]:
		# Shared camera geometry for the two dates; explicitly a diagram, not a photo.
		var rocks := '<path d="M93 240 L126 155 208 139 265 196 319 153 390 166 462 240 Z" fill="#626965" stroke="#92958a" stroke-width="4"/><path d="M126 155 L174 206 265 196 M319 153 L352 217 462 240" fill="none" stroke="#353e39" stroke-width="4"/>'
		var detail := '<path d="M246 214 l-16 19 16 -4 16 4 -16 -19" fill="#c6a14b"/><rect x="272" y="211" width="16" height="26" rx="3" fill="#15191c" stroke="#88918c" stroke-width="2"/>'
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="600" height="450" viewBox="0 0 600 450"><rect width="600" height="450" fill="#202a2b"/><path d="M0 450 L0 65 188 115 188 233 0 390 M600 450 L600 65 412 115 412 233 600 390" fill="#414c49" stroke="#78817a" stroke-width="4"/><path d="M0 450 L188 233 412 233 600 450 Z" fill="#58605a"/><path d="M115 320 H485 M52 390 H548 M260 233 L185 450 M340 233 L415 450" stroke="#303c38" stroke-width="4"/>' + (rocks if name != "ch3-south-open.png" else "") + (detail if name == "ch3-ribbon-phone.png" else "") + '</svg>'
		var image := Image.new()
		if image.load_svg_from_string(svg) == OK:
			picture = ImageTexture.create_from_image(image)
		hud.paragraph("现场位置示意 · 正式插图待制作", GameHUD.GOLD)
	else:
		hud.paragraph("现场观察 · 正式插图待制作", GameHUD.GOLD)
	if picture != null:
		var view := Investigation.Preview.new()
		view.name = "Chapter3Evidence"
		view.kind = "photo"
		view.asset = picture
		view.custom_minimum_size.y = clampf(hud.root.size.y * .61, 150.0, 440.0)
		hud.body.add_child(view)
		return view
	return null

static func compare_lane(game: Node, after: Callable, replay := false, present := false) -> void:
	var hud: GameHUD = game.hud
	hud.panel("调查 · 同一条南巷", false, false, false, null, false, false, true)
	hud.on_back = after if replay else func(): pass
	var view = evidence_picture(game, "ch3-south-blocked.png" if present else "ch3-south-open.png")
	var open_caption := "祭典散场时 · 同一位置的石路尚通。" if game.rules.flag("linearCh3Festival") else "七月十五日 · 同一位置的石路尚通。"
	var note := hud.text_label("现世 · 旧落石堵住西巷。" if present else open_caption, 15)
	hud.body.add_child(note)
	var state := {"present": present, "compared": replay or present}
	var next := hud.option("返回手记" if replay else "确认同一处墙角", func():
		if state.compared:
			hud.close()
			after.call(), not state.compared, hud.footer)
	var swap := hud.option("对照旧照与眼前的石墙", func():
		var next_present: bool = not state.present
		var next_art := Investigation.art("ch3-south-blocked" if next_present else "ch3-south-open")
		if not is_instance_valid(view) or next_art == null:
			compare_lane(game, after, replay, next_present)
			return
		state.present = next_present
		state.compared = true
		next.disabled = false
		view.asset = next_art
		view.queue_redraw()
		note.text = "现世 · 旧落石堵住西巷。" if next_present else open_caption
		, false, hud.footer)
	# Both states have identical dimensions. Swapping keeps the inspection zoom
	# and pan unchanged, so a particular stone or wall joint remains registered.
	if is_instance_valid(view):
		hud.option("放大 / 还原", func(): view.set_zoom(2.2 if view.zoom == 1.0 else 1.0), false, hud.footer)
	swap.grab_focus()
	hud.size_menu_for_touch()

static func inspect_art(game: Node, title: String, name: String, description: String, after: Callable, replay := false, return_caption := "返回手记") -> void:
	var hud: GameHUD = game.hud
	hud.panel(title, false, false, false, null, false, false, true)
	hud.on_back = after if replay else func(): pass
	var view = evidence_picture(game, name)
	hud.paragraph(description)
	if is_instance_valid(view):
		hud.option("放大 / 还原", func(): view.set_zoom(2.2 if view.zoom == 1.0 else 1.0), false, hud.footer)
	hud.option(return_caption if replay else "继续", func(): hud.close(); after.call(), false, hud.footer).grab_focus()
	hud.size_menu_for_touch()

static func review_ema(game: Node, aged := false) -> void:
	var hud: GameHUD = game.hud
	hud.panel("调查 · 同一块木札", false, false, false, null, false, false, true)
	hud.on_back = game.show_journal
	evidence_picture(game, "ch3-ema-aged.png" if aged else "ch3-ema-fresh.png")
	var fresh := "正面是十五日备灯札。背后夹着七月十六日的收灯回签。" if game.rules.flag("linearCh3EmaReceiptRead") else "七月十五日　今日备灯，明晚放灯。"
	hud.paragraph("现世 · 墨迹褪色。" if aged else fresh)
	hud.option("查看新札" if aged else "对照旧札", func(): review_ema(game, not aged), false, hud.footer)
	hud.option("返回手记", game.show_journal, false, hud.footer).grab_focus()
	hud.size_menu_for_touch()

static func end_card(game: Node) -> void:
	var hud: GameHUD = game.hud
	var remembered: bool = game.rules.flag("linearCh3WindowMemory")
	hud.panel("间章 · 完" if remembered else "第三章 · 完", false, false)
	hud.on_back = game.show_home
	var title := hud.text_label("隔窗两声" if remembered else "未能兑现的约定", 26, GameHUD.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 90
	hud.body.add_child(title)
	var report := "井里的人还没认出来。葵的下落也没有消息。" if game.rules.flag("linearCh3WellWitness") else "陆与葵仍未找到。"
	var ending := hud.text_label("东口的桥对面，是苍真地图上的旧校。" if remembered else report, 16, GameHUD.IVORY)
	ending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.body.add_child(ending)
	if not remembered:
		hud.option("进入间章 · 隔窗两声", func(): game.linear_preview.Interlude.start_window(game)).grab_focus()
	else:
		hud.option("进入第四章 · 门外的人", func(): game.linear_preview.Chapter4.start(game)).grab_focus()
	hud.option("回看手记", game.show_journal)
	if game.rules.flag("linearCraneMemory"):
		hud.option("重玩第三章", func():
			hud.panel("重玩第三章", false, false)
			hud.on_back = func(): end_card(game)
			hud.paragraph("从四人在南巷碰头时开始。第三章及其后的间章进度将重新记录，前两章和纸鹤间章的记录会保留。")
			hud.option("开始重玩", func():
				for key: String in game.rules.state.flags.keys():
					if key.begins_with("linearCh3"):
						game.rules.state.flags.erase(key)
				game.rules.state.erase("ch3_lamp_order")
				start(game))
			hud.option("返回章末", hud.on_back)
			hud.size_menu_for_touch())
	hud.option("返回标题", game.show_home)
	hud.size_menu_for_touch()
