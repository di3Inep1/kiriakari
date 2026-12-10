extends RefCounted
## Chapter 3 is separate from the original shrine puzzle and its fog hunt.
## Aoi's recording is made on her own phone and shared before the incident.
## The buried phone is never powered on in the present.

const Terraces := preload("res://scripts/village_terraces.gd")
const Investigation := preload("res://scripts/investigation_viewer.gd")
const Inquiry := preload("res://scripts/linear_shrine_inquiry.gd")
const ART := "res://content/investigation/"
const ROUTE := ["town", "village-lane", "village-upper", "village-shrine"]
const SOUTH := Vector2i(15,23)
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
		game.linear_preview.place_player(SOUTH, 1)
		game.map.reset_cinematics()
		game.score.set_duck(0.0)
		game.changed()
		game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 0.0),
		func(): intro(game))

static func intro(game: Node) -> void:
	var rules: StoryRules = game.rules
	if rules.flag("linearCh3Intro"):
		return
	game.show_cg("linearAoiPromise", func(): intro_after_cg(game), true)

static func intro_after_cg(game: Node) -> void:
	var rules: StoryRules = game.rules
	game.talk([
		["", "第三章 · 月见神社与葵"],
		["葵", "……明明说好要给我拍照的。", "worried"],
		["葵", "要是能出去，我们就去找人帮忙。陆肯定还在什么地方等着。", "worried"],
		["苍真", "我也来了。北坡的神社也许有祭典的记录。上去以前，先看看井边这条旧巷通不通。"],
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
		objects.append(Terraces.point("ch3-south-west", "南巷口的落石" if rules.active_era() == "present" else "南巷 · 通畅的石路", 13,23,"inspect"))
		if stage in ["ch3_ascent", "ch3_shop", "ch3_south"]:
			objects.append(Terraces.point("go-village-lane", "上坡 · 坡中巷",18,2,"exit",1))
		for entry: Dictionary in zone.objects:
			if entry.action in ["go-river","go-archive"]:
				objects.append(Terraces.fog_crossing(entry.action))
			elif entry.action == "go-town-se-shop" and stage in ["ch3_shop","ch3_south"]:
				objects.append(entry)
			elif entry.action in ["well", "notice", "save-lantern", "go-station"]:
				objects.append(entry)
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
	elif id == "town-se-shop":
		for entry: Dictionary in zone.objects:
			var fixture := entry.duplicate()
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
		elif action == "linear-miko" or id == "town" and stage in ["ch3_route","ch3_ascent","ch3_south","ch3_search"]:
			actor.facing = 1
		objects.append(actor)
	result.objects = objects
	return result

static func can_travel(rules: StoryRules, target: String) -> bool:
	var stage: String = rules.state.linear_step
	var origin: String = rules.state.zone
	if target == "shrine-hall" or origin == "shrine-hall":
		return (target == "village-shrine" or origin == "village-shrine") and rules.flag("linearCh3HallOpen")
	if target == "town-se-shop" or origin == "town-se-shop":
		return (target == "town" or origin == "town") and stage in ["ch3_shop", "ch3_south"]
	var from_index := ROUTE.find(origin)
	var to_index := ROUTE.find(target)
	return from_index >= 0 and to_index >= 0 and absi(to_index - from_index) == 1 and stage in ["ch3_ascent", "ch3_shop", "ch3_south"]

static func after_travel(game: Node, previous: String) -> void:
	var rules: StoryRules = game.rules
	if rules.state.linear_step == "ch3_shop" and previous == "village-upper" and rules.state.zone == "village-lane" and not rules.flag("linearCh3DescentTalked"):
		game.talk([
			["纱夜", "下坡的石头有点滑……我老想着录像里那张突然被噪点糊住的脸，一眨眼人就从石径上没了。", "worried"],
			["苍真", "她都特意让我们别分开了，下到街上以后谁都不要落单。", "worried"],
			["澪", "嗯。葵，拉着我的袖口。"],
			["葵", "……好。先去东南旧灯铺把存根对上，我不会乱跑。", "worried"],
		], func():
			rules.state.flags.linearCh3DescentTalked = true
			game.save())

static func travel(game: Node, target: String) -> bool:
	var rules: StoryRules = game.rules
	if not can_travel(rules, target):
		game.hud.show_notice(rules.objective())
		return true
	var landing := Vector2i(-1,-1)
	if target == "town" and rules.state.zone == "village-lane":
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
	if action.begins_with("go-"):
		if action == "go-station":
			game.note("上山回车站的路仍没入白雾。谁也不敢单独走进去。")
		elif action == "go-river":
			game.note("桥头也被雾遮住了。看不见桥的另一端。")
		elif action == "go-archive":
			game.note("桥面没入浓雾。地图上的旧校在东岸，连对岸桥栏都看不清。")
		else:
			travel(game, action.trim_prefix("go-"))
		return true
	match action:
		"ch3-south-west":
			match stage:
				"ch3_route": route_check(game)
				"ch3_south":
					if rules.flag("linearCh3RiteSolved") and rules.flag("linearCh3DeliveryMatched") and rules.flag("linearCh3WarningShared"):
						south_lane(game)
				"ch3_shop": game.note("葵停在石墙外。先去东南小铺看看存根的另一半。")
				"ch3_search": search_rubble(game)
				_: game.note("这里是街南西侧的旧巷口。")
		"ch3-ema":
			match stage:
				"ch3_ascent": touch_ema(game)
				"ch3_confirm": confirm_date(game)
				_: inspect_art(game, "调查 · 祭灯木札", "ch3-ema-fresh.png", "七月十五日 · 今日备灯，明晚放灯。", game.hud.close)
		"linear-miko":
			if stage == "ch3_warning":
				warning(game)
		"linear-soma":
			if stage == "ch3_share":
				share(game)
			else:
				game.talk([["苍真", "先记住我们看到的东西。别急着下结论。"]])
		"linear-mio":
			if rules.state.zone == "town-se-shop":
				game.talk([["澪", "窗边有只蓝边碟。风从缝里进来，可它底下的纸一点都没动。"]])
			else:
				game.talk([["澪", "灯在这里。我们一起走。"]])
		"linear-saya":
			game.talk([["纱夜", "葵，慢一点。我们就在你身后。" if rules.controlled_actor() == 8 else "澪……她刚才还在这里。"]])
		"village-hall": game.note("拜殿的门合着。没有人应声。")
		"village-basin": game.note("石槽里是干杉叶。" if rules.active_era() == "present" else "竹勺整齐搭在盛水的石槽边。")
		"village-photo": game.note("玻璃里的旧照片还在。现在不是找那间红屋顶的时候。")
		"village-tree", "village-lookout", "village-view": game.note("从高处望去，街巷被层层屋顶和岩台挡住。")
		"village-eaves", "village-rail": game.note("杉林很静。偶尔有风从檐下穿过。")
		"well": game.note("这就是找到陆的挂饰的井。")
		"notice": game.note("祭典告示已经褪色。" if rules.active_era() == "present" else "告示的木框已经备好，纸还没贴上。")
		"save-lantern": game.save(); game.hud.show_notice("已存档。")
		_: game.hud.show_notice(rules.objective())
	return true

static func route_check(game: Node) -> void:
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
			game.linear_preview.advance("ch3_confirm", "0715")
			game.score.play_sfx("era")
			game.changed(),
			func(): game.talk([
				["葵", "等等。那块札上的字……刚才还看不清。", "startled"],
				["苍真", "先别散开。再看看那块札。"],
			]), .18))

static func confirm_date(game: Node) -> void:
	inspect_art(game, "调查 · 祭灯木札", "ch3-ema-fresh.png", "七月十五日 · 今日备灯，明晚放灯。", func(): confirm_date_dialogue(game))

static func confirm_date_dialogue(game: Node) -> void:
	game.talk([
		["", "木札表面的墨迹还没有干：「七月十五日 · 今日备灯，明晚放灯。」"],
		["苍真", "和刚才是同一块木札。现在字迹清楚了。"],
		["葵", "十五号……如果陆还在这一天呢？"],
		["纱夜", "那也不能一个人走。"],
		["澪", "灯札的背面还有两个印子，一个像水纹。"],
		["葵", "那边有洗手的石槽。我去认一认。纱夜，你帮我看看林边那座小祠。"],
	], func():
		game.rules.state.flags.linearCh3DateConfirmed = true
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

static func phone_sequence(game: Node, playback: bool, after: Callable, replay := false) -> void:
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
	var next := hud.option("返回手记" if replay else "继续", func():
		hud.close()
		after.call(), true, hud.footer)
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

static func warning_review(game: Node, after: Callable, replay := false) -> void:
	if not replay:
		phone_sequence(game, true, after)
		return
	var hud: GameHUD = game.hud
	hud.panel("手机 · 巫女的警告", false, false, false, null, false, false, true)
	hud.on_back = after if replay else func(): pass
	phone_frame(game, "回放 · 七月十五日", true)
	hud.paragraph(WARNING_TEXT)
	hud.option("播放", func(): phone_sequence(game, true, after, true), false, hud.footer)
	hud.option("返回手记" if replay else "继续", func():
		hud.close()
		after.call(), false, hud.footer).grab_focus()

static func share(game: Node) -> void:
	game.talk([
		["葵", "你们看！刚才那个人在说南边的石巷。", "worried"],
		["苍真", "等一下，最后她回头的时候说了什么？倒回去一点。", "worried"],
	], func(): game.show_cg("linearAoiWarning", func(): warning_review(game, func():
		game.talk([
			["苍真", "最后那一瞬，她的脸像被噪点整块糊掉了……人影也没往林子里跑，直接从石径上散开了。", "worried"],
			["纱夜", "声音太杂了，但最后那句没错——她在说「别分开」。不是在吓我们。", "startled"],
			["澪", "南巷……刚才不是被石头堵住了吗？", "worried"],
			["苍真", "拜殿的存根上有东南小铺的店印。先去看看收灯的人，有没有见过陆。"],
			["葵", "好。如果陆也经过那里，说不定会留下一点东西。"],
			["纱夜", "先去铺里。要看巷子也在街上看，谁也别进去。", "worried"],
		], func():
			game.rules.state.flags.linearCh3WarningShared = true
			game.linear_preview.advance("ch3_shop")
			game.changed(game.rules.objective()))), true))

static func south_lane(game: Node) -> void:
	game.talk([
		["", "原先堵住西侧南巷的石头不见了。青石板连到屋檐下，旁边的墙角还没有苔。"],
		["葵", "真的是刚才那条巷子……我拍下来，对比一下。", "worried"],
	], func(): compare_lane(game, func(): game.show_cg("linearAoiLastPromise", func():
			game.talk([
					["葵", "陆……等找到你，你还欠我一张照片呢。", "worried"],
					["葵", "我就站在外面拍，不进去。"],
				["澪", "葵，退一点。石头上面有响声。", "startled"],
				["", "手机屏幕里的画面猛地一斜。山壁传来一声沉闷的响动。"],
				["葵", "等一下——", "startled"],
				], func(): incident(game)), true)))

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
		game.linear_preview.place_player(SOUTH, 1)
		game.score.play_sfx("whisper", -3.0)
		game.changed()
		game.map.update_view(Vector2(game.from), game.facing, -1.0, game.rules, 0.0),
		func(): aftermath(game), .32)

static func aftermath(game: Node) -> void:
	if game.rules.flag("linearCh3Aftermath"):
		return
	game.talk([
		["", "那声响动戛然而止。灯下又是长满青苔的落石。"],
		["澪", "葵？", "startled"],
		["纱夜", "刚刚她就站在前面……我没看见她进去！", "startled"],
		["苍真", "葵！听得到吗？", "worried"],
		["", "三个人停在石堆前，喊声没有得到回应。"],
		["澪", "不要碰松动的石头。先看看能不能发现她留下的东西。", "worried"],
	], func():
		game.rules.state.flags.linearCh3Aftermath = true
		game.changed(game.rules.objective()))

static func search_rubble(game: Node) -> void:
	game.talk([
		["", "澪举灯照进石缝。最底下一抹褪色的黄色布料，压在满是青苔的石头下面。"],
		["纱夜", "那是葵的发带！旁边……是她的手机？", "startled"],
		["", "手机玻璃已经碎裂，屏幕没有亮。发带和手机都被压在深处，无法从外面抽出。"],
		["苍真", "不要拉。那块石头不是我们搬得动的。", "worried"],
	], func(): inspect_art(game, "调查 · 落石下的遗物", "ch3-ribbon-phone.png",
		"现世 · 黄色发带与黑屏碎裂手机被压在旧落石底部。没有发现葵，也没有读取手机内容。", func(): game.show_cg("linearThreeRemain", func():
			game.talk([
				["纱夜", "陆的挂饰也是……明明刚才还好好的。", "worried"],
				["苍真", "我们都听过葵录下的警告。最后看见她时，她还站在巷口。不能把这件事当作普通塌方。", "worried"],
				["澪", "她还拿着陆的挂饰。现在连她也不见了。", "worried"],
				["苍真", "东口小桥连着旧校书库。地图上有标注，那里也许留有这条巷子的灾害记录。"],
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
	var note := hud.text_label("现世 · 旧落石堵住西巷。" if present else "七月十五日 · 同一位置的石路通畅。", 15)
	hud.body.add_child(note)
	var state := {"present": present, "compared": replay or present}
	var next := hud.option("返回手记" if replay else "确认同一处墙角", func():
		if state.compared:
			hud.close()
			after.call(), not state.compared, hud.footer)
	var swap := hud.option("切换日期", func():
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
		note.text = "现世 · 旧落石堵住西巷。" if next_present else "七月十五日 · 同一位置的石路通畅。"
		, false, hud.footer)
	# Both states have identical dimensions. Swapping keeps the inspection zoom
	# and pan unchanged, so a particular stone or wall joint remains registered.
	if is_instance_valid(view):
		hud.option("放大 / 还原", func(): view.set_zoom(2.2 if view.zoom == 1.0 else 1.0), false, hud.footer)
	swap.grab_focus()

static func inspect_art(game: Node, title: String, name: String, description: String, after: Callable, replay := false) -> void:
	var hud: GameHUD = game.hud
	hud.panel(title, false, false, false, null, false, false, true)
	hud.on_back = after if replay else func(): pass
	var view = evidence_picture(game, name)
	hud.paragraph(description)
	if is_instance_valid(view):
		hud.option("放大 / 还原", func(): view.set_zoom(2.2 if view.zoom == 1.0 else 1.0), false, hud.footer)
	hud.option("返回手记" if replay else "继续", func(): hud.close(); after.call(), false, hud.footer).grab_focus()

static func review_ema(game: Node, aged := false) -> void:
	var hud: GameHUD = game.hud
	hud.panel("调查 · 同一块木札", false, false, false, null, false, false, true)
	hud.on_back = game.show_journal
	evidence_picture(game, "ch3-ema-aged.png" if aged else "ch3-ema-fresh.png")
	hud.paragraph("现世 · 墨迹褪色。" if aged else "七月十五日 · 今日备灯，明晚放灯。")
	hud.option("查看新札" if aged else "对照旧札", func(): review_ema(game, not aged), false, hud.footer)
	hud.option("返回手记", game.show_journal, false, hud.footer).grab_focus()

static func end_card(game: Node) -> void:
	var hud: GameHUD = game.hud
	hud.panel("第三章 · 完", false, false)
	hud.on_back = game.show_home
	var title := hud.text_label("未能兑现的约定", 26, GameHUD.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 90
	hud.body.add_child(title)
	var ending := hud.text_label("陆与葵仍未找到。\n\n下一章 · 旧校舍与苍真\n尚未开放", 16, GameHUD.IVORY)
	ending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.body.add_child(ending)
	hud.option("回看手记", game.show_journal)
	if game.rules.flag("linearCraneMemory"):
		hud.option("重玩第三章", func():
			hud.panel("重玩第三章", false, false)
			hud.on_back = func(): end_card(game)
			hud.paragraph("从四人在南巷碰头时开始。确认后将重新记录本章的调查进度，前两章和纸鹤间章的记录会保留。")
			hud.option("开始重玩", func():
				for key: String in game.rules.state.flags.keys():
					if key.begins_with("linearCh3"):
						game.rules.state.flags.erase(key)
				game.rules.state.erase("ch3_lamp_order")
				start(game))
			hud.option("返回章末", hud.on_back))
	hud.option("返回标题", game.show_home)
