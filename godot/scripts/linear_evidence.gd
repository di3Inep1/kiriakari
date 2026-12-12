extends RefCounted

# Player-facing evidence, separate from what each character knows.
const FULL_WELL := preload("res://content/dv-linear-full.png")
const DRY_WELL := preload("res://content/dv-linear-dry.png")
const BRIDGE_PRINT := preload("res://content/bridge-footprints-0715-end.png")
const DVViewer := preload("res://scripts/dv_viewer.gd")
const Investigation := preload("res://scripts/investigation_viewer.gd")
static func comparison(hud: GameHUD, labels: Array[Label], after: Callable) -> void:
	var question := hud.text_label("哪一处能证明两段画面拍的是同一口井？可直接点画面，也可选下方细节。", 15, GameHUD.GOLD)
	hud.body.add_child(question)
	var row := HBoxContainer.new()
	hud.body.add_child(row)
	var detail := hud.text_label("", 14)
	hud.body.add_child(detail)
	var confirmed := hud.option("确认物证", func(): hud.close(); after.call(), true, hud.footer)
	var state := {"matched": false}
	var explain := func(index: int):
		if not state.matched:
			if index != 2:
				detail.text = "水位已经变了。再找找两次拍摄都留下的痕迹。" if index == 0 else "绳头一断一整，能说明变化。还有什么始终没变？"
				return
			state.matched = true
			detail.text = "两段画面里，近侧井沿都缺了一小块，形状和位置相同。"
			question.text = "认出了同一口井。哪两样东西一起发生了变化？"
			var captions := ["井水和井绳", "石沿和井壁", "树影和石沿"]
			for i in captions.size():
				row.get_child(i).text = captions[i]
			return
		if index != 0:
			detail.text = "石沿的缺口始终一样。再比比井里。"
			return
		labels[0].text = "上一段 · 涨水、断绳"
		labels[1].text = "现在 · 干井、完整的绳子"
		detail.text = "录像里水到石沿，绳头已断。眼前井底干了，整根绳子却还垂着。"
		confirmed.disabled = false
		confirmed.grab_focus()
	for i in 3:
		var button := hud.option(["水面反光", "井绳末端", "石沿缺口"][i], func(): explain.call(i), false, row)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for picture: TextureRect in hud.body.find_children("DVPicture", "TextureRect", true, false):
		picture.mouse_filter = Control.MOUSE_FILTER_STOP
		picture.gui_input.connect(func(event: InputEvent):
			if state.matched or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
				return
			var rendered := picture.texture.get_size() * minf(picture.size.x / picture.texture.get_width(), picture.size.y / picture.texture.get_height())
			var uv: Vector2 = (event.position - (picture.size - rendered)*0.5) / rendered
			if not Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv):
				return
			explain.call(2 if Rect2(0.44,0.74,0.15,0.23).has_point(uv) else (1 if uv.x > 0.45 and uv.x < 0.55 else 0))
			picture.accept_event())
	hud.size_menu_for_touch()

static func journal(game: Node) -> void:
	var hud: GameHUD = game.hud
	var rules: StoryRules = game.rules
	hud.paragraph(rules.objective(), GameHUD.GOLD)
	if rules.state.linear_step in StoryRules.SCHOOL_STEPS:
		school_journal(game)
	if rules.state.linear_step == "search_riku":
		hud.option("问问纱夜", func(): game.linear_preview.ask_saya())
	hud.paragraph("调查记录 · 已见的事实", GameHUD.GOLD)
	# This is the player's record across viewpoints, never a claim that all
	# companions have shared the information with one another.
	if rules.flag("proTalkedRiku"):
		entry(game, "小相机挂饰", "陆、葵 · 教室", "放学时，挂饰的星形镜头能够转动。", null, false,
			func(): Investigation.charm_item(game, false, game.show_journal, true))
	if rules.flag("proTalkedSoma"):
		entry(game, "苍真的地图", "苍真 · 教室", "西北是车站，北边石阶通向神社。地图背面写着明早搭第一班车回去。", null, false,
			func(): Investigation.map_document(game, game.show_journal, true))
	if rules.flag("proAgreed"):
		entry(game, "山谷白雾", "葵 · 教室", "山脊露在雾外，只有零星屋檐从浓雾中露出来，整个镇子仿佛被裹在里面。", null, false,
			func(): Investigation.phone_photo(game, game.show_journal, true))
	if rules.flag("ticketFound"):
		entry(game, "0716 专列车票", "澪 · 站务室 · 日期未明", "触碰车票之后，站台开始下雨。", null, false,
			func(): Investigation.ticket_document(game, false, "刚发现时，车票四角完整。", game.show_journal, "返回手记", true))
	if rules.flag("ticketPunched"):
		entry(game, "检票后的票根", "澪 · 雾灯站 · " + ("07·16" if game.linear_preview.knows_festival_date() else "日期未明"), "莲剪掉了票根的右下角。", null, false,
			func(): Investigation.ticket_document(game, true, "检票后，右下角留有缺口。", game.show_journal, "返回手记", true))
	if rules.flag("linearTimetableRead") or rules.flag("linearFestivalNoticeRead") or rules.flag("linearWorkshopDate"):
		var festival := "祭典在七月十六日。站务室里那张车票也是这一天。"
		if rules.flag("linearTimetableRead"):
			festival += "站台上的临时班次只写了到站，返程一栏空着。"
		entry(game, "灯见祭", "澪 · 雾灯町 · 07·16", festival)
	if rules.flag("linearFirstRecording"):
		entry(game, "涨水的井 · DV", "陆 · 下街 · 07·16", "井绳断了，附近没有桶。", FULL_WELL, true)
	if rules.flag("linearEmptySocketSeen"):
		entry(game, "炉边的小凳", "制灯铺", "陆把手机留在炉边充电。再回去看时，还是那张凳子，插座却空着。")
	if rules.flag("linearWindowWiped") and not rules.flag("linearPhotoTouched"):
		entry(game, "照相馆的橱窗", "澪、纱夜 · 上街", "纱夜擦开了玻璃。澪还想看看，照片里的石阶通到哪里。")
	if rules.flag("linearPhotoTouched"):
		entry(game, "坡顶的旧照片", "澪、纱夜 · 上街 · 日期未明", "澪指给纱夜看树后的红屋顶时，雨停了。", preload("res://content/cg-village-photo.png"))
		if not game.linear_preview.date_uncertain():
			entry(game, "婆婆的回答", "陆 · 制灯铺 · 07·15", "婆婆说，明晚才是十六号。今天还没下雨。")
	elif rules.flag("linearRainReplayed"):
		entry(game, "灯骨下的旧历页", "澪、纱夜 · 制灯铺 · 07·15", "墙上的日历从十六变成了十五。DV 一停，雨声也停了。", preload("res://content/cg-linear-torn-page.png"))
	if rules.flag("linearComparedWell"):
		entry(game, "同一口井", "陆 · 下街 · " + ("日期未明" if game.linear_preview.date_uncertain() else "07·15"), "井沿缺口相同。水没了，绳子却是完整的，底下还拴着一只桶。", DRY_WELL)
	if rules.flag("linearBridgeChecked"):
		entry(game, "渡灯桥头", "陆 · 下街 · 07·15", "细沙上只有陆自己的鞋印，没有葵或苍真走过的痕迹。", BRIDGE_PRINT)
	if rules.flag("linearPendantFound"):
		entry(game, "石沿下的挂饰", "葵 · 下街 · 现世", "放学时仍能转动的镜头，现在已布满绿锈。", preload("res://content/cg-linear-charm.png"), false,
			func(): Investigation.charm_item(game, true, game.show_journal, true))
	if rules.flag("linearCraneMemory"):
		hud.paragraph("回忆 · 尚未核实的片段", GameHUD.GOLD)
		entry(game, "纸鹤的愿望", "澪 · 东檐民居 · 童年片段", "想起两名出生相隔很短的姐妹在屋檐下折纸鹤，约定明年也一起折。回忆未标明具体日期或姓名。", preload("res://content/cg-crane-wish.png"))
		if rules.flag("linearCh3WindowMemory"):
			var memory := preload("res://scripts/linear_interlude.gd")
			entry(game, "隔窗两声", "澪 · 东檐民居 · 童年片段", "上学前，姐妹俩隔窗敲了两下。妹妹等姐姐系好鞋带才背起书包。", memory.WINDOW, false,
				func(): memory.window_memory(game, game.show_journal))
	if rules.flag("linearCh3BlockedSeen"):
		hud.paragraph("第三章 · 南巷与神社", GameHUD.GOLD)
		entry(game, "南巷的落石", "葵 · 下街 · 现世", "西侧巷口被长苔的旧落石堵住。", null, false,
			func(): preload("res://scripts/linear_chapter3.gd").inspect_art(game, "调查 · 南巷旧路", "ch3-south-blocked.png", "现世 · 西巷不通。", game.show_journal, true))
	var festival := rules.flag("linearCh3Festival")
	var ch3_date := "07·16 · 祭后" if festival else "07·15"
	if rules.flag("linearCh3DateConfirmed"):
		entry(game, "祭灯准备的木札", "四人 · 月见神社 · " + (ch3_date if rules.flag("linearCh3EmaReceiptRead") else "07·15"), "十五日的备灯札背后夹着十六日的回签，写着「街南石井」「存根留殿」。半个店印还会蹭到指尖。" if rules.flag("linearCh3EmaReceiptRead") else "旧木札变得清晰，写着今日备灯、明晚放灯。", null, false,
			func(): preload("res://scripts/linear_chapter3.gd").review_ema(game))
	for note: Array in preload("res://scripts/linear_shrine_inquiry.gd").NOTES.values():
		if rules.flag(note[0]):
			entry(game, note[1], "四人 · " + ch3_date, note[2])
	if rules.flag("linearCh3RiteSolved"):
		entry(game, "祭灯存根", "葵 · 拜殿 · " + ch3_date, "送灯次序为月、山、川、舟。木屉里的存根带有东南小铺的店印。", preload("res://content/investigation/ch3-shop-slip-stub.png"))
	if rules.flag("linearCh3DeliveryMatched"):
		entry(game, "南巷交接联", "四人 · 东南小铺 · " + ch3_date, "半月纹、双针孔。收灯地点是南巷西口的石墙外。")
	if rules.flag("linearCh3WarningRecorded"):
		entry(game, "红白身影的警告", "葵 · 月见神社 · " + ch3_date, "手机记录了不要深入南巷、不要分开的话。"
			+ ("四人已共同听过这段记录。" if rules.flag("linearCh3WarningShared") else "尚未向同伴回放。"), null, false,
			func(): preload("res://scripts/linear_chapter3.gd").warning_review(game, game.show_journal, true))
	if rules.flag("linearCh3WorkshopVisited"):
		entry(game, "凪婆婆收回的灯", "葵 · 制灯铺 · 07·16 · 祭后", "河面的灯已经撤了，竹柄上挂着十六日的回签。陆留在炉边的手机还插着电。")
	if rules.flag("linearCh3WellWitness"):
		entry(game, "井壁下的袖口", "四人 · 街南石井 · 07·16 · 祭后", "水涨过井壁的缺口。井下有腐败的气味，深色袖口边露出一圈像陆的腕带。没有看清脸。凪婆婆和收灯人留下施救。")
	if rules.flag("linearCh3FoundAoi"):
		entry(game, "翻旧的存根", "澪、葵 · 南巷西口 · 07·16 · 祭后", "葵在空灯钩上试过十五日的存根，仍然回不到陆来取水的那天。澪在街边的檐下找到了她。")
	if rules.flag("linearCh3OpenSeen"):
		entry(game, "同一条南巷", "四人 · 下街 · " + ch3_date, "回签上的祭典刚散，南巷还通。四人在石墙外，澪拉着葵往街上退时山壁垮落。灯再亮时，面前已是长苔的旧石堆。" if rules.flag("linearCh3FoundAoi") else "巷口未被落石堵住。葵在外面拍摄，随后听见山壁响动。", null, false,
			func(): preload("res://scripts/linear_chapter3.gd").compare_lane(game, game.show_journal, true))
	if rules.flag("linearCh3EvidenceFound"):
		entry(game, "落石下的发带与手机", "澪、纱夜、苍真 · 下街 · 现世", "发现黄色发带和黑屏碎裂手机，均被压在旧落石下。未能取出，未读取手机，也未找到葵。挂饰最后由葵持有，去向未知。", null, false,
			func(): preload("res://scripts/linear_chapter3.gd").inspect_art(game, "调查 · 落石下的遗物", "ch3-ribbon-phone.png", "历史观察记录 · 遗物仍在石缝深处。", game.show_journal, true))
	if rules.state.linear_step not in ["ch3_complete", "ch4_complete"]:
		hud.option("设置与存档", game.show_pause)
	hud.size_menu_for_touch()

static func school_journal(game: Node) -> void:
	var rules: StoryRules = game.rules
	var inquiry := preload("res://scripts/linear_school_inquiry.gd")
	game.hud.paragraph("第四章 · 旧校勘查", GameHUD.GOLD)
	if rules.flag("linearCh4File"):
		entry(game,"南巷封路登记","三人 · 旧校书库 · 现世","十六日夜封路。附在卷内的乙三底联记录了十二日的广播试音。", inquiry.FILE, false, func(): inquiry.file(game, true))
	for record: Array in preload("res://scripts/linear_chapter4.gd").OBSERVATIONS.values():
		if rules.flag(record[0]): entry(game,record[1],"三人 · 旧校 · 现世",record[2])
	if rules.flag("linearCh4Medical"):
		entry(game,"校医的双人登记","校医守屋 · 七月十一日","十七号栞，惯用左手，左腕有月牙旧疤；二十一号澪，惯用右手。"
			+ ("已用桌边的借物牌对上两人的座位。" if rules.flag("linearCh4Matched") else "还需与教室里的借物牌核对。"))
	if rules.flag("linearCh4Wire"): entry(game,"喇叭背后的空隙","纱夜 · 走廊 · 现世","两截铜线不相接。从中间能看见墙。")
	if rules.flag("linearCh4Door"): entry(game,"门外的钉头","三人 · 走廊 · 现世","封板的钉头朝向门外，门框上有半圈旧校印。")
	if rules.state.linear_step not in ["ch4_bridge","ch4_records"]:
		entry(game,"乙三验收联","三人 · 门外 · 七月十五日","验收时门板已经钉好，朱砂还没干。裂口可以和书库底联的朱印接起来。",inquiry.JOINED)
	if rules.flag("linearCh4HeardSample"):
		entry(game,"试音台的对照","苍真 · 门内 · 七月十二日","蓝圈带是一高一低加一小段沙声。耳机可以单独试听。",inquiry.DESK)
	if rules.state.linear_step in ["ch4_echo","ch4_return","ch4_report","ch4_complete"]:
		entry(game,"门槛上的交接","纱夜 · 十二日与现世","纱夜接过复写页。停带后，苍真说了「" + inquiry.phrase(game) + "」回到现世，空走廊里又响起同一句。")
	if rules.flag("linearCh4Asked") and rules.flag("linearCh4Relit"):
		entry(game,"第二个问题","纱夜亲自复验 · 现世","光离开朱印就静下来，照回去又从头重复。声音没有回答新的问题。")
	if rules.flag("linearCh4Glasses"):
		entry(game,"调音台下的镜架","纱夜、澪 · 七月十二日","镜架留在台脚。半页笔记与纱夜手中那页的压痕相合。苍真本人下落未明。",preload("res://content/cg-broadcast-seal.png"))
	if rules.flag("linearCh4TapeRuledOut") and rules.flag("linearCh4LiveRuledOut"):
		entry(game,"纱夜的两条反证","纱夜和澪 · 书库 · 现世","停带后才说的话排除了试音带上预录的整句话。新的问题只换来旧句，听见他不能证明他仍在门后应答。")
	if rules.state.linear_step == "ch4_complete":
		entry(game,"避难册的去向","纱夜、澪 · 现世","旧校书库侧门的移交牌指向钟楼值守。地图和蓝色复写页都在纱夜手里。")

static func entry(game: Node, title: String, source: String, fact: String, art: Texture2D = null, recorded_rain := false, review: Callable = Callable()) -> void:
	var hud: GameHUD = game.hud
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", GameHUD.skin(Color("#172725"), Color("#b89c7040"), 4, 9))
	hud.body.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	if art != null:
		var thumb := TextureRect.new()
		thumb.texture = art
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.custom_minimum_size = Vector2(82, 58)
		row.add_child(thumb)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 3)
	row.add_child(copy)
	copy.add_child(hud.text_label(title, 16, GameHUD.GOLD))
	copy.add_child(hud.text_label(source, 12, Color("#acb8b1")))
	copy.add_child(hud.text_label(fact, 14, GameHUD.IVORY))
	if art != null or review.is_valid():
		var replay := hud.option("回看", func():
			if review.is_valid():
				review.call()
				return
			if recorded_rain:
				DVViewer.playback(game, title, art, "", Callable(), "暂停 · 街南的井",
					game.show_journal, "返回手记", source + "　" + fact)
				return
			hud.panel(title, false, false)
			hud.on_back = game.show_journal
			hud.illustration(art, clampf(hud.root.size.y * 0.50, 140.0, 400.0))
			hud.paragraph(source + "\n" + fact)
			hud.option("返回手记", game.show_journal, false, hud.footer)
			hud.size_menu_for_touch(), false, row)
		replay.tooltip_text = "回看 · " + title
		replay.alignment = HORIZONTAL_ALIGNMENT_CENTER
		replay.autowrap_mode = TextServer.AUTOWRAP_OFF
		replay.add_theme_font_size_override("font_size", 14)
		replay.custom_minimum_size = Vector2(72, 38)
		replay.size_flags_vertical = Control.SIZE_SHRINK_CENTER
