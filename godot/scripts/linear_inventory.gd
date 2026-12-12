extends RefCounted

const Party := preload("res://scripts/linear_party.gd")
const Viewer := preload("res://scripts/investigation_viewer.gd")
const GEAR := {
	"rikuDV": ["便携 DV","陆把相机带绕在手腕上。录过的片段保存在机内，可以当场回放。"],
	"rikuPhone": ["陆的手机","电量只剩一格。陆在包底揣了根充电线。"],
	"aoiPhone": ["葵的手机","没有信号也能拍照、录像。葵把这趟路上的照片留在本机。"],
	"dryCloth": ["炉边的干布","凪婆婆在炉边烘过的棉布。纱夜叠起一角，留着擦干打湿的东西。"],
	"townMap": ["旧镇地图","苍真的复印件。背面写着回程车次。"],
	"lampReceipt": ["祭灯存根","葵从拜殿木屉取出的存根。一端留着半圈小铺的店印。"],
	"rustedCharm": ["相机挂饰","葵从井沿取下的挂饰。那枚镜头以前能拧动，现在被绿锈咬住了。"],
}

# Frame details of the objects from the same plates players see in the story.
static func gear_art(item: String) -> Texture2D:
	var crop := AtlasTexture.new()
	match item:
		"rikuDV":
			crop.atlas = preload("res://content/cg-riku-dv-glitch.png")
			crop.region = Rect2(477,553,310,238)
		"dryCloth":
			crop.atlas = preload("res://content/cg-nagi-saya-mio-lantern-workshop.png")
			crop.region = Rect2(548,469,250,187)
		"rikuPhone", "aoiPhone": return preload("res://content/mio-room-phone.png")
		"townMap": return preload("res://content/investigation/map-front.png")
		"rustedCharm": return preload("res://content/investigation/charm-rusted.png")
		"lampReceipt": return preload("res://content/investigation/ch3-shop-slip-stub.png")
	return crop

static func strip(game: Node, host: Container, state: Dictionary, compact := false) -> void:
	var party := Party.members(state)
	if party.is_empty():
		host.add_child(GameHUD.text_label("童年回忆", 14, GameHUD.GOLD))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3 if compact else 8)
	host.add_child(row)
	var absent := PackedStringArray()
	var apart := PackedStringArray()
	var ordered := party.duplicate()
	for actor in Party.CAST:
		if actor not in party: ordered.append(actor)
	for actor: int in ordered:
		var present := actor in party
		var label: String = game.SPEAKERS[actor]
		var status := "同行" if present else "分开"
		if actor == party[0]: status = "领队"
		if not present:
			if Party.missing(state, actor):
				status = "失踪"
				absent.append(label)
			else: apart.append(label)
		var col := VBoxContainer.new()
		row.add_child(col)
		var face := TextureRect.new()
		face.texture = game.character_portrait(actor)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2.ONE * (26 if compact else 40)
		face.tooltip_text = label + " · " + status
		face.modulate = Color.WHITE if present else Color(.45,.49,.49,.64)
		col.add_child(face)
		if not compact:
			var nameplate := GameHUD.text_label(label, 14, GameHUD.GOLD if actor == party[0] else GameHUD.IVORY)
			nameplate.autowrap_mode = TextServer.AUTOWRAP_OFF
			nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(nameplate)
	var groups := PackedStringArray()
	if not absent.is_empty(): groups.append("失踪 · " + "、".join(absent))
	if not apart.is_empty(): groups.append("分开 · " + "、".join(apart))
	if not groups.is_empty(): host.add_child(GameHUD.text_label("　".join(groups), 12 if compact else 14))

static func sidebar(game: Node) -> void:
	var host: VBoxContainer = game.hud.party_strip
	host.visible = game.rules.linear_active()
	if not host.visible: return
	var state: Dictionary = game.rules.state
	var key := str([Party.members(state), state.linear_step])
	if host.get_meta("roster", "") == key: return
	host.set_meta("roster", key)
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()
	strip(game, host, state, true)

static func save_card(game: Node, state: Dictionary) -> void:
	var zone: Dictionary = game.story.zones.get(state.zone, {})
	var area := "下街" if state.zone == "town" else str(zone.get("name", "雾灯町"))
	var childhood := Party.memory(state)
	if state.get("linear_step") == "ch3_interlude":
		area = "东檐民居" if childhood else "南巷"
	game.hud.paragraph(area + " · " + ("童年" if childhood else "存档时的队伍"), GameHUD.GOLD)
	if not childhood:
		strip(game, game.hud.body, state)
	game.hud.size_menu_for_touch()

static func bag(game: Node, actor: int) -> void:
	var state: Dictionary = game.rules.state
	var party := Party.members(state)
	var hud: GameHUD = game.hud
	hud.panel("随身背包", false, true, true)
	if party.is_empty():
		hud.paragraph("回到当下后，再翻看大家的东西。")
		return
	if actor not in party: actor = party[0]
	var tabs := HBoxContainer.new()
	hud.body.add_child(tabs)
	for id: int in party:
		var tab := hud.option(game.SPEAKERS[id], func(): game.show_bag(id), false, tabs)
		tab.icon = game.character_portrait(id)
		tab.expand_icon = true
		tab.add_theme_constant_override("icon_max_width", 32)
		tab.toggle_mode = true
		tab.set_pressed_no_signal(actor == id)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.paragraph(game.SPEAKERS[actor] + "的随身物品", GameHUD.GOLD)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	hud.body.add_child(grid)
	var items := Party.gear(state, actor)
	if items.is_empty(): hud.paragraph("包里暂时没有能用来调查的东西。")
	for item: String in items:
		if GEAR.has(item):
			hud.item_slot(grid, GEAR[item][0], gear_art(item), func(): detail(game, item))
		else:
			game.add_bag_item(grid, item)
	if actor == Party.MIO and game.rules.flag("shelteredFlame"):
		hud.paragraph("学会护火 · 在屋外试火后，独自于室内点亮引灯。", GameHUD.GOLD)
	hud.size_menu_for_touch()

static func detail(game: Node, item: String) -> void:
	var state: Dictionary = game.rules.state
	var who := Party.owner(state, item)
	if item not in Party.gear(state, who): return
	var hud: GameHUD = game.hud
	var back := func(): game.show_bag(who)
	hud.panel(game.SPEAKERS[who] + " · " + str(GEAR[item][0]), false, true, true)
	hud.on_back = back
	hud.illustration(gear_art(item), clampf(hud.root.size.y * .24, 76, 160))
	hud.paragraph(GEAR[item][1])
	if item == "lampReceipt" and game.rules.flag("linearCh3DeliveryMatched"):
		hud.paragraph("东南小铺的交接联已经对上。收灯地点写着「南巷西口，石墙外」。")
	var action: String = game.focused.get("action", "")
	var step: String = state.linear_step
	var use_text := ""
	if item == "rikuDV":
		if who == Party.MIO and action in ["linear-calendar","linear-riku"] and state.era == "0715":
			use_text = "回放井边的录像"
		elif action == "well" and who == Party.RIKU:
			if step == "bucket_search" and game.rules.flag("linearCheckedRope") and not game.rules.flag("linearFirstRecording"): use_text = "对准涨水的井"
			elif step == "dry_well": use_text = "回放并对照井沿"
			elif step == "film": use_text = "架好 DV 补录"
		if game.rules.flag("linearFirstRecording"):
			hud.option("查看已录的满井片段", func():
				preload("res://scripts/dv_viewer.gd").playback(game, "DV · 已录片段", game.linear_preview.FULL_WELL,
					"", Callable(), "暂停 · 井沿的缺口", func(): detail(game, item), "返回 DV 详情"))
	elif item == "aoiPhone":
		if action == "ch3-south-west" and step in ["ch3_route","ch3_reunited"]: use_text = "拍摄巷口"
		elif action == "well" and step in ["ch3_shop","ch3_south"]: use_text = "打开手电照井壁"
		elif action == "linear-miko" and step == "ch3_warning": use_text = "录下林边的声音"
		elif action == "linear-soma" and step == "ch3_share" and state.zone == "village-shrine": use_text = "给大家看录像"
		if game.rules.flag("linearCh3WarningRecorded"):
			hud.option("回放手机录像", func(): game.linear_preview.Chapter3.warning_review(game, back, true, "返回背包"))
		if game.rules.flag("linearCh3BlockedSeen"):
			hud.option("查看巷口照片", func(): game.linear_preview.Chapter3.inspect_art(game,"相册 · 南巷西口","ch3-south-blocked.png","拍下时，石缝里长满青苔。",back,true,"返回背包"))
		hud.option("查看山谷照片", func(): Viewer.phone_photo(game, back, true, "返回背包"))
	elif item == "dryCloth" and action == "village-photo" and step == "search_riku" and state.era == "0716" and not game.rules.flag("linearWindowWiped"):
		use_text = "擦开橱窗的水痕"
	elif item == "lampReceipt" and action == "shopMemo" and step == "ch3_shop": use_text = "拿存根核对柜台的交接联"
	elif item == "townMap": hud.option("展开地图", func(): Viewer.map_document(game, back, true, "返回背包"))
	elif item == "rustedCharm": hud.option("查看镜头", func(): Viewer.charm_item(game, true, back, true, "返回背包"))
	if not use_text.is_empty():
		hud.option(use_text, func():
			if game.focused.get("action","") != action or item not in Party.gear(game.rules.state, who): return
			hud.close()
			if item == "rikuDV" and who == Party.MIO: game.linear_preview.calendar()
			elif item == "dryCloth": game.linear_preview.wipe_photo()
			else: game.linear_preview.interact(action), false, hud.footer).grab_focus()
	hud.option("返回背包", back, false, hud.footer)
