extends RefCounted

# Player-facing evidence, separate from what each character knows.
const FULL_WELL := preload("res://content/dv-linear-full.png")
const DRY_WELL := preload("res://content/dv-linear-dry.png")
const DETAILS := [
	["水位", "录像里井水涨到了石沿，现在井底已经干了。"],
	["井绳", "录像里绳子的末端断了，现在绳子是完整的。"],
	["石沿缺口", "两幅画面里的缺口一样。这是同一口井。"],
]

static func comparison(hud: GameHUD, labels: Array[Label], after: Callable) -> void:
	hud.paragraph("找出两幅画面中值得注意的地方。", GameHUD.GOLD)
	var found := {}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	hud.body.add_child(row)
	var description := hud.text_label("查看水位、井绳和石沿。", 14, GameHUD.IVORY)
	description.custom_minimum_size.y = 32
	hud.body.add_child(description)
	var status := hud.text_label("已确认 0 / 3", 14, GameHUD.GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.custom_minimum_size.x = 100
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var next := hud.option("确认物证", func():
		if found.size() == DETAILS.size():
			hud.close()
			after.call(), true, hud.footer)
	hud.footer.add_child(status)
	hud.footer.move_child(status, 0)
	for i in DETAILS.size():
		var detail: Array = DETAILS[i]
		var button := hud.option(detail[0], func(): pass, false, row)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(func():
			found[i] = true
			button.text = detail[0] + " · 已确认"
			description.text = detail[1]
			status.text = "已确认 %d / 3" % found.size()
			if found.size() == DETAILS.size():
				labels[0].text = "上一段 · 涨水、断绳"
				labels[1].text = "现在 · 干井、完整的绳子"
				next.disabled = false
				next.grab_focus())

static func journal(game: Node) -> void:
	var hud: GameHUD = game.hud
	var rules: StoryRules = game.rules
	hud.paragraph(rules.objective(), GameHUD.GOLD)
	if rules.state.linear_step == "search_riku":
		hud.option("问问纱夜", func(): game.linear_preview.ask_saya())
	hud.paragraph("调查记录 · 已见的事实", GameHUD.GOLD)
	# This is the player's record across viewpoints, never a claim that all
	# companions have shared the information with one another.
	if rules.flag("ticketFound"):
		entry(game, "0716 专列车票", "澪 · 站务室 · 日期未明", "触碰车票之后，站台开始下雨。")
	if rules.flag("linearTimetableRead") or rules.flag("linearFestivalNoticeRead") or rules.flag("linearWorkshopDate"):
		entry(game, "灯见祭", "澪 · 雾灯町 · 07·16", "祭典在七月十六日。站务室里那张车票也是这一天。")
	if rules.flag("linearFirstRecording"):
		entry(game, "涨水的井 · DV", "陆 · 下街 · 07·16", "井绳断了，附近没有桶。", FULL_WELL, true)
	if rules.flag("linearPhotoTouched"):
		entry(game, "坡顶的旧照片", "澪、纱夜 · 上街 · 日期未明", "澪指给纱夜看树后的红屋顶时，雨停了。", preload("res://content/cg-village-photo.png"))
		if not game.linear_preview.date_uncertain():
			entry(game, "婆婆的回答", "陆 · 制灯铺 · 07·15", "婆婆说，明晚才是十六号。今天还没下雨。")
	elif rules.flag("linearRainReplayed"):
		entry(game, "灯骨下的旧历页", "澪、纱夜 · 制灯铺 · 07·15", "墙上的日历从十六变成了十五。DV 一停，雨声也停了。", preload("res://content/cg-linear-torn-page.png"))
	if rules.flag("linearComparedWell"):
		entry(game, "同一口井", "陆 · 下街 · " + ("日期未明" if game.linear_preview.date_uncertain() else "07·15"), "井沿缺口相同。水没了，绳子却是完整的，底下还拴着一只桶。", DRY_WELL)
	if rules.flag("linearBridgeChecked"):
		entry(game, "渡灯桥头", "陆 · 下街 · 07·15", "细沙上只有陆自己的鞋印。")
	if rules.flag("linearPendantFound"):
		entry(game, "石沿下的挂饰", "葵 · 下街 · 现世", "放学时仍能转动的镜头，现在已布满绿锈。", preload("res://content/cg-linear-charm.png"))
	hud.option("设置与存档", game.show_pause)

static func entry(game: Node, title: String, source: String, fact: String, art: Texture2D = null, recorded_rain := false) -> void:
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
	if art != null:
		var replay := hud.option("回看", func():
			hud.panel(title, false, false)
			hud.on_back = game.show_journal
			hud.illustration(art, clampf(hud.root.size.y * 0.50, 140.0, 400.0))
			hud.paragraph(source + "\n" + fact)
			if recorded_rain:
				var tape := AudioStreamPlayer.new()
				hud.body.add_child(tape)
				tape.stream = GameScore.RAIN
				tape.volume_db = -12.0
				var status := hud.text_label("暂停 · 街南的井", 14, GameHUD.GOLD)
				hud.body.add_child(status)
				var play := hud.option("播放", func(): pass)
				play.pressed.connect(func():
					play.disabled = true
					status.text = "播放 · ［雨点敲着井棚］"
					if game.score.sfx_enabled:
						tape.play()
					var timer := tape.create_tween()
					timer.tween_interval(2.6)
					timer.tween_callback(func():
						tape.stop()
						status.text = "暂停 · 街南的井"
						play.disabled = false))
			hud.option("返回手记", game.show_journal, false, hud.footer), false, row)
		replay.tooltip_text = "回看 · " + title
		replay.alignment = HORIZONTAL_ALIGNMENT_CENTER
		replay.autowrap_mode = TextServer.AUTOWRAP_OFF
		replay.add_theme_font_size_override("font_size", 14)
		replay.custom_minimum_size = Vector2(72, 38)
		replay.size_flags_vertical = Control.SIZE_SHRINK_CENTER
