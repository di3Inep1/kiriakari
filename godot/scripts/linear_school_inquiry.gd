extends RefCounted

const Viewer := preload("res://scripts/investigation_viewer.gd")
const FILE := preload("res://content/investigation/school-docket.webp")
const JOINED := preload("res://content/investigation/school-docket-joined.webp")
const DESK := preload("res://content/investigation/school-audio-desk.webp")
const DATES := ["七月十二日", "七月十五日", "现世"]
const CARDS := ["在开着的门里试音", "从走廊钉上封板", "亲眼见到支线已断"]
const SOURCES := ["白圈带", "蓝圈带", "台式话筒"]
const OUTPUTS := ["监听耳机", "走廊喇叭"]

static func folio(game: Node, title: String, back: Callable) -> GameHUD:
	var hud: GameHUD = game.hud
	hud.panel(title, false, false, false, null, false, false, true)
	hud.on_back = back
	return hud

static func picture(hud: GameHUD, texture: Texture2D) -> void:
	var view := Viewer.Preview.new()
	view.name = "SchoolEvidence"
	view.kind = "photo"
	view.asset = texture
	view.custom_minimum_size.y = clampf(hud.root.size.y * .40, 148, 350)
	hud.body.add_child(view)
	hud.option("放大 / 还原", func(): view.set_zoom(2.2 if view.zoom == 1.0 else 1.0), false, hud.footer)

static func file(game: Node, replay := false) -> void:
	var back: Callable = game.show_journal if replay else game.hud.close
	var hud := folio(game, "旧校书库 · 南巷卷", back)
	picture(hud, FILE)
	hud.paragraph("七月十六日夜，南巷西口落石，步行者请从东口小桥来校。登记页只列封路地点，避难人的名字归在另一本册子里。")
	hud.paragraph("附页 · 乙三广播室　七月十二日　开门试音。走廊收双音，值日签收。纸的右下角缺了一块，只剩半圈校印。", GameHUD.GOLD)
	if replay:
		hud.option("返回手记", back, false, hud.footer)
	else:
		hud.option("抄下登记", func():
			var first: bool = not game.rules.flag("linearCh4File")
			hud.close()
			game.linear_preview.Chapter4.remember(game, "linearCh4File")
			if first:
				var next := "我好像见过这种小铜牌。去教室看看。"
				if game.rules.flag("linearCh4Matched"):
					next = "十七号是栞，二十一号是澪。这一页我认得了。走，去看看工单上写的乙三。"
				elif game.rules.flag("linearCh4WindowDesk") and game.rules.flag("linearCh4AisleDesk"):
					next = "号数跟那两张桌子一样。保健室里也许登记过名字。"
				elif game.rules.flag("linearCh4Medical"):
					next = "这两个号，体检簿上也有。回教室看看，哪张桌子还挂着牌。"
				elif game.rules.flag("linearCh4WindowDesk") or game.rules.flag("linearCh4AisleDesk"):
					next = "我在课桌底下见过其中一个号。回去看看另一张。"
				game.talk([["苍真","我们看到的就是十六号夜里那次落石。这一页没记井边那个人的名字，也没写葵去了哪儿。" if game.rules.flag("linearCh3WellWitness") else "南巷落石的日子对上了，可登记里没提葵。"],
					["纱夜","后面夹着一年甲班的单子……你看，这里写了两个借物号。"],
					["澪",next]]), false, hud.footer).grab_focus()

static func ledger(game: Node, feedback := "") -> void:
	var rules: StoryRules = game.rules
	var hud := folio(game, "保健室 · 七月十一日", game.hud.close)
	if not rules.flag("linearCh4Medical"):
		rules.state.flags.linearCh4Medical = true
		game.save()
	hud.paragraph("一年甲班体检　校医 守屋签记", GameHUD.GOLD)
	hud.paragraph("十七号　栞　用左手写名。左腕内侧有旧月牙疤。\n二十一号　澪　用右手写名。未见同样的疤。")
	if rules.flag("linearCh4Matched"):
		hud.paragraph("窗边是栞的桌子，门边是澪的。校医记下的是当年来体检的两个孩子。")
	elif not rules.flag("linearCh4WindowDesk") or not rules.flag("linearCh4AisleDesk"):
		hud.paragraph("登记照借物号排，没写谁坐在哪儿。教室里两张旧桌的借物牌还没看全。")
	else:
		hud.paragraph("纱夜把你看到的两张桌画在簿子旁。把两个名字标回原位。")
		hud.paragraph("窗边 · 十七号，左边是铅槽。　门边 · 二十一号，右边是笔圈。")
		if not feedback.is_empty(): hud.paragraph(feedback, GameHUD.GOLD)
		hud.option("窗边写澪，门边写栞", func(): ledger(game, "纱夜把铅笔翻了个头：先看铜牌号。体检时用左手签名的是十七号。"))
		hud.option("窗边写栞，门边写澪", func():
			hud.close()
			game.linear_preview.Chapter4.remember(game, "linearCh4Matched")
			game.talk([["纱夜","你看。两个都来上过学，两个都各有一张桌子。"],
				["澪","七月十一日。我能认出来的只有这页上的字。"],
				["苍真","那就先写到这儿。走廊里还有间连门都封起来的屋子。"]]))
	hud.option("合上登记簿", hud.close, false, hud.footer)

static func seal(game: Node) -> void:
	var hud := folio(game, "广播室 · 跨纸的校印", game.hud.close)
	picture(hud, JOINED)
	hud.paragraph("纱夜没有揭门上的纸角。她照着缺口把形状描进笔记，跟工单摆到一起。斜口处的朱线能接成同一圈，底联上露出「验收」的反写。")
	hud.option("沿印口照过去", func(): game.linear_preview.Chapter4.to_fifteenth(game), false, hud.footer).grab_focus()
	hud.option("收起", hud.close, false, hud.footer)

static func card_order(value: Variant) -> Array:
	var order: Array[int] = []
	if value is Array and value.size() == 3:
		for n: Variant in value:
			if not (n is int or n is float):
				return [2, 0, 1]
			if float(n) not in [0.0, 1.0, 2.0] or int(n) in order:
				return [2, 0, 1]
			order.append(int(n))
	return order if order.size() == 3 else [2, 0, 1]

static func timeline(game: Node, feedback := "") -> void:
	var hud := folio(game, "乙三 · 三次勘查", game.hud.close)
	var order := card_order(game.rules.state.get("ch4_order"))
	hud.paragraph("验收联写着「七月十五日，门外封板」。苍真把书库的底联、门框上的纸和今天在走廊画的草图摊在一起。")
	for i in DATES.size():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", GameHUD.skin(Color("#24302e"), Color("#ae956950"), 4, 9))
		hud.body.add_child(card)
		var line := HBoxContainer.new()
		card.add_child(line)
		var date := hud.text_label(DATES[i], 15, GameHUD.GOLD)
		date.custom_minimum_size.x = 110
		line.add_child(date)
		hud.paragraph(CARDS[order[i]], GameHUD.IVORY, line)
	var row := HBoxContainer.new()
	hud.body.add_child(row)
	for i in 2:
		var swap := hud.option(["交换前两张", "交换后两张"][i], func():
			var tmp: int = order[i]
			order[i] = order[i + 1]
			order[i + 1] = tmp
			game.rules.state.ch4_order = order
			game.save()
			timeline(game), false, row)
		swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swap.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not feedback.is_empty(): hud.paragraph(feedback)
	hud.option("翻看三份原始记录", func(): timeline(game, "底联：十二日，门内试音，走廊收到两声。\n门上的验收联：十五日，从门外封板。\n纱夜的草图：七年后的两截断线。哪一天拆线，纸上没写。"))
	hud.option("核对记录", func():
		if order != [0, 1, 2]:
			timeline(game, "封板以后还要从门里试音，日期对得上吗？" if order.find(0) > order.find(1) else "纱夜画的是亲眼见到断线的日子。没人见到实际拆线的那天。")
			return
		prediction(game), false, hud.footer).grab_focus()
	hud.option("暂时收起", hud.close, false, hud.footer)

static func prediction(game: Node, feedback := "") -> void:
	var hud := folio(game, "苍真的笔记 · 下一次查什么", func(): timeline(game))
	hud.paragraph("三条记录都能对上同一扇门。苍真把铅笔递给你，指了指空白的一行。")
	if not feedback.is_empty(): hud.paragraph(feedback, GameHUD.GOLD)
	hud.option("十五日从屋里打开封板", func(): prediction(game, "钉头在走廊这面。十五日屋里的人碰不到它们。"))
	hud.option("十二日进门，分别试磁带和话筒", func(): game.linear_preview.Chapter4.to_twelfth(game))
	hud.option("断线足以确定声音是谁发出的", func(): prediction(game, "断线只能排除一种传声的办法。去门还开着的那天，留下这台机器自己的对照。"))
	hud.option("再看记录", hud.on_back, false, hud.footer)

static func tapes(game: Node) -> void:
	var first: bool = not game.rules.flag("linearCh4Reels")
	if first and game.linear_preview.step() == "ch4_test": game.linear_preview.Chapter4.remember(game, "linearCh4Reels")
	game.talk([["","白圈盒的标签上画着一条长线；蓝圈盒先画两道短线，又拖了一小段毛边。两盒带子的防录片都已经掰掉。"],
		["","柜门内侧贴着以前的值日生写的纸条：先给自己听，认准两声的那盒；送到走廊，再把带停下，当面报一句话。"]])

static func selection(state: Dictionary, key: String, count: int) -> int:
	var value: Variant = state.get(key, 0)
	return clampi(int(value), 0, count - 1) if value is int or value is float else 0

static func console(game: Node, feedback := "") -> void:
	var rules: StoryRules = game.rules
	if not rules.flag("linearCh4Reels"):
		game.talk([["苍真","两盒旧带子都没写名字……存放它们的柜门上倒是贴了张纸。"]])
		return
	var hud := folio(game, "乙三广播室 · 试音台", game.hud.close)
	hud.dialog_card.anchor_left = .055
	hud.dialog_card.anchor_right = .945
	var layout := BoxContainer.new()
	layout.vertical = hud.root.size.x < 850 or hud.root.size.aspect() < 1.4
	layout.add_theme_constant_override("separation", 14)
	hud.body.add_child(layout)
	var display := TextureRect.new()
	display.name = "SchoolConsole"
	display.texture = DESK
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	display.custom_minimum_size.y = clampf(hud.root.size.y * (.34 if layout.vertical else .55), 148, 385)
	display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	display.size_flags_stretch_ratio = 1.3
	display.mouse_filter = Control.MOUSE_FILTER_STOP
	layout.add_child(display)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 8)
	layout.add_child(controls)
	var sources: Array[Button] = []
	var outputs: Array[Button] = []
	var note := hud.text_label("", 15, GameHUD.GOLD)
	var status := hud.text_label("", 15)
	var choose := func(key: String, index: int):
		rules.state[key] = index
		game.save()
		var src := selection(rules.state, "ch4_source", 3)
		var bus := selection(rules.state, "ch4_output", 2)
		for i in sources.size(): sources[i].set_pressed_no_signal(i == src)
		for i in outputs.size(): outputs[i].set_pressed_no_signal(i == bus)
		status.text = "信号　%s　→　%s" % [SOURCES[src], OUTPUTS[bus]]
	for group in [SOURCES, OUTPUTS]:
		var row := HBoxContainer.new()
		var source_row: bool = group == SOURCES
		controls.add_child(hud.text_label("输入" if source_row else "送往", 14, GameHUD.GOLD))
		controls.add_child(row)
		var key := "ch4_source" if source_row else "ch4_output"
		for i in group.size():
			var button := hud.option(group[i], func(): choose.call(key, i), false, row)
			button.toggle_mode = true
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			if source_row: sources.append(button)
			else: outputs.append(button)
	controls.add_child(status)
	controls.add_child(note)
	var src := selection(rules.state, "ch4_source", 3)
	var bus := selection(rules.state, "ch4_output", 2)
	sources[src].set_pressed_no_signal(true)
	outputs[bus].set_pressed_no_signal(true)
	status.text = "信号　%s　→　%s" % [SOURCES[src], OUTPUTS[bus]]
	note.text = feedback
	if feedback.is_empty():
		if rules.flag("linearCh4SentSample"): note.text = "纱夜已经认出双音。停带，用话筒说句今天才想得到的话。"
		elif rules.flag("linearCh4HeardSample"): note.text = "耳机里听清了。一高一低，末尾有沙声。让门口也听一遍。"
		else: note.text = "先在耳机里找到走廊值日签上画的两声。点器材或用下方按钮选择。"
	display.gui_input.connect(func(event: InputEvent):
		if not ((event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)): return
		var tex := DESK.get_size()
		var fitted := tex * minf(display.size.x / tex.x, display.size.y / tex.y)
		var uv: Vector2 = (event.position - (display.size - fitted) / 2.0) / fitted
		if Rect2(.10,.43,.17,.14).has_point(uv): choose.call("ch4_source", 0)
		elif Rect2(.10,.58,.17,.15).has_point(uv): choose.call("ch4_source", 1)
		elif Rect2(.69,.15,.22,.45).has_point(uv): choose.call("ch4_source", 2)
		elif Rect2(.70,.62,.28,.37).has_point(uv): choose.call("ch4_output", 0)
		elif Rect2(.65,.35,.05,.12).has_point(uv): choose.call("ch4_output", 1))
	hud.option("试送信号", func(): audition(game), false, hud.footer).grab_focus()
	hud.option("离开调音台", hud.close, false, hud.footer)

static func audition(game: Node) -> void:
	var rules: StoryRules = game.rules
	game.score.stop_school_signal()
	var src := selection(rules.state, "ch4_source", 3)
	var bus := selection(rules.state, "ch4_output", 2)
	match src:
		0:
			game.score.play_sfx("school_long")
			console(game, "一声长铃，干净地收住。" + ("耳机线轻轻震了一下。" if bus == 0 else "门口的纱夜摇头，只举起一根手指。"))
		1:
			game.score.play_sfx("school_double")
			if bus == 0:
				game.linear_preview.Chapter4.remember(game, "linearCh4HeardSample")
				console(game, "耳机里一高一低，过半拍还有一口沙声。蓝圈带上的毛边对上了。")
			elif rules.flag("linearCh4HeardSample"):
				game.linear_preview.Chapter4.remember(game, "linearCh4SentSample")
				console(game, "走廊响了两声。纱夜举起两根手指，学着末尾那一声「沙」。接下来该试人声。")
			else: console(game, "门口举起两根手指。苍真还没亲耳听过母带的底噪，先接回监听耳机。")
		2:
			if bus == 0: console(game, "袖口蹭过话筒，自己的耳机里有一阵布声。门口的人没有反应。")
			elif not rules.flag("linearCh4SentSample"): console(game, "纱夜指指耳朵：先把两声的那段送出来，让我记一下。")
			else:
				game.talk([["","磁带停住，两只带轮都不转了。数到三，纱夜举起手等他开口。"],
					["苍真","那我就说……", [["提起陆的橘子糖", func(): speak(game, true)], ["提起葵画的票夹", func(): speak(game, false)]]]])

static func phrase(game: Node) -> String:
	return "我还欠陆一颗橘子糖。" if game.rules.flag("linearCh4Candy") else "葵把我的票夹画成了猫。"

static func speak(game: Node, candy: bool) -> void:
	game.rules.state.flags.linearCh4Candy = candy
	game.talk([["苍真",phrase(game)],["纱夜","听清了。你出来吧，我给你腾个地方。"],
		["","苍真扶了扶眼镜。纱夜没退，她侧过身，一只鞋仍压在门槛外。"]],
		func(): game.linear_preview.Chapter4.shift(game,"ch4_echo","present","school-corridor",Vector2i(18,3), func(): game.linear_preview.Chapter4.witness(game), "现世　纱夜"))

static func echo(game: Node, feedback := "") -> void:
	var rules: StoryRules = game.rules
	var hud := folio(game, "断线的喇叭 · 纱夜", game.hud.close)
	var aside := rules.flag("linearCh4LampAside")
	var shot := TextureRect.new()
	shot.texture = preload("res://content/cg-corridor-speaker.png")
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shot.custom_minimum_size.y = clampf(hud.root.size.y * .27, 100, 215)
	shot.self_modulate = Color("#66717e") if aside else Color.WHITE
	hud.body.add_child(shot)
	hud.paragraph("纱夜站在断线正下方，能同时看见门框上的朱印和澪提着的灯。")
	hud.paragraph(feedback if not feedback.is_empty() else ("灯照着地面。喇叭没有声音。" if aside else "灯照着门框。两声短响，一口沙声，接着传来熟悉的那句话。"), GameHUD.GOLD)
	hud.option("把灯照回朱印" if aside else "请澪把灯移开", func():
		rules.state.flags.linearCh4LampAside = not aside
		if aside:
			rules.state.flags.linearCh4Relit = true
			game.score.play_sfx("school_double")
		else: game.score.stop_school_signal()
		game.save()
		echo(game, "刚照回那半圈朱印，两声又从头响起。「" + phrase(game) + "」" if aside else "光离开朱印，声音在半截断了。两根线的位置丝毫没动。"))
	hud.option("问一个他没听过的问题", func():
		if aside:
			echo(game, "纱夜等了一阵。光照着地面，喇叭里连那口沙声也没有。")
			return
		rules.state.flags.linearCh4Asked = true
		game.save()
		game.score.play_sfx("school_double")
		var question := "你上哪儿买的糖？" if rules.flag("linearCh4Candy") else "那只猫是什么颜色？"
		echo(game, "「" + question + "」等来的还是两声短响。「" + phrase(game) + "」连停顿都一模一样。"))
	if rules.flag("linearCh4Relit") and rules.flag("linearCh4Asked") and not aside:
		hud.option("拿复写页回十二日找他", func():
			game.talk([["纱夜","带子上只有两声。他说后面那句时，我亲眼看着带轮停了。"],
				["纱夜","可它也没回答我。把灯照住那半个印，我想进去找他。"]],
				func(): game.linear_preview.Chapter4.shift(game,"ch4_return","0712","school-corridor",Vector2i(18,3), func():
					game.talk([["","两人一起把复写页贴近门框。门板退去，桌灯还亮着，空椅子歪向一边。"]]), "七月十二日　门内")), false, hud.footer)
	hud.option("退到一旁", hud.close, false, hud.footer)

static func report(game: Node, claim := "", feedback := "") -> void:
	var rules: StoryRules = game.rules
	var hud := folio(game, "纱夜的复写页 · 哪些话能写下来", game.hud.close)
	hud.paragraph("纱夜在苍真的折痕下面补了两行。每划掉一种说法，她都要留下一条别人也能复查的理由。")
	if not feedback.is_empty(): hud.paragraph(feedback, GameHUD.GOLD)
	if claim.is_empty():
		for pair in [["带子事先录好了一整句话","tape","linearCh4TapeRuledOut"],["苍真正隔着门同我对话","live","linearCh4LiveRuledOut"]]:
			if rules.flag(pair[2]):
				hud.paragraph("已核对 · " + str(pair[0]) + ("　带轮早已停住。" if pair[1] == "tape" else "　第二个问题没有得到回答。"))
			else:
				hud.option(pair[0], func(): report(game, pair[1]))
		if rules.flag("linearCh4TapeRuledOut") and rules.flag("linearCh4LiveRuledOut"):
			hud.paragraph("能够确认的是一段有条件重复的旧声。镜架的主人身在何处，纸上仍空了一行。")
			if game.focused.get("action", "") == "ch4-go-tower-trail":
				hud.option("翻过侧门的移交牌", func(): game.linear_preview.Chapter4.finish(game), false, hud.footer).grab_focus()
			else:
				hud.option("去查侧门的移交牌", hud.close, false, hud.footer).grab_focus()
	else:
		hud.paragraph("要检验「%s」，该拿哪条观察作依据？" % ("这句话预先录在试音带里" if claim == "tape" else "他在门后听见并回答了我"), GameHUD.GOLD)
		for key in ["stopped","question","hiss","glasses"]:
			var labels := {"stopped":"带轮停后，苍真才临时挑了一句话","question":"对着朱印问新问题，只有原句重来","hiss":"母带和门外都听得到末尾的沙声","glasses":"十二日的台脚有他的眼镜"}
			hud.option(labels[key], func():
				if claim == "tape" and key == "stopped" or claim == "live" and key == "question":
					rules.state.flags["linearCh4TapeRuledOut" if claim == "tape" else "linearCh4LiveRuledOut"] = true
					game.save()
					report(game)
				else:
					var reason := {"hiss":"沙声认得出试音带。带子停以后那句话是从哪儿来的，还得另外查。",
						"glasses":"镜架能确认他来过，说明不了一句话是在当时说的还是事先录的。",
						"stopped":"停带排除了预录。要认出对方是不是正在听你说话，得拿你的新问题试。",
						"question":"没有应答，能检验对面是否正在听。判断声音有没有录进磁带，要看当时的机器。"}
					report(game, claim, reason[key]))
		hud.option("先核对另一行", func(): report(game), false, hud.footer)
	hud.option("收起复写页", hud.close, false, hud.footer)
