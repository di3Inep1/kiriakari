extends RefCounted
## The festival register is independent of the classic shrine lock.

const NOTES := {
	"village-basin": ["linearCh3Basin", "手水舍的石刻", "月印在川印之前。", "澪", "看水槽边，月亮的刻痕在上游。顺着刻线摸过去，才是川。"],
	"ch3-hokora": ["linearCh3Hokora", "小祠的灯牌", "先送月灯，再送山灯。", "纱夜", "背面也有字。说的是先送月灯，再送山灯。两盏之间隔没隔别的，这儿没写。"],
	"sh-scrolls": ["linearCh3Scroll", "拜殿古卷", "月灯与山灯相邻。", "苍真", "看这两个灯座，图上的系绳把它们连起来了。月和山得挨在一起。"],
	"sh-miko-stand": ["linearCh3Sash", "衣架上的送灯签", "川灯之后还有人接灯。", "葵", "川灯的签子上写着「交下位」。后面还有人接，所以川不能放在最后。"],
	"se-lantern-rack": ["linearCh3PaperMark", "纸架的水印", "神社用纸透光时显出半月。", "纱夜", "柜台那几张都泛黄了。把架上这张举起来……原来神社用的纸，里头抄着半个月亮。"],
	"se-window-dishes": ["linearCh3Pinholes", "窗边压单的碟", "这批收灯联用双针穿过，留两孔。", "澪", "有两枚并着的细针压在蓝边碟底下。存根边上的两个小眼，间隔正好一样。"],
}
const RITE := ["moon", "mountain", "river", "boat"]
const SHOP_SLIPS := ["半月纹 · 单孔", "满月纹 · 双孔", "半月纹 · 双孔"]
const SIGILS := {
	"moon": preload("res://content/investigation/ch3-sigil-moon.png"),
	"mountain": preload("res://content/investigation/ch3-sigil-mountain.png"),
	"river": preload("res://content/investigation/ch3-sigil-river.png"),
	"boat": preload("res://content/investigation/ch3-sigil-boat.png"),
}
const SLIP_STUB := preload("res://content/investigation/ch3-shop-slip-stub.png")

static func interact(game: Node, action: String) -> bool:
	var rules: StoryRules = game.rules
	if rules.active_era() != "0716" or not rules.flag("linearCh3DateConfirmed"):
		return false
	if NOTES.has(action):
		var note: Array = NOTES[action]
		rules.state.flags[note[0]] = true
		game.changed()
		game.talk([[note[3], note[4]]])
		return true
	match action:
		"village-hall":
			if not rules.flag("linearCh3Basin") or not rules.flag("linearCh3Hokora"):
				game.note("门边的木闩系着两片灯牌。葵翻过木札，看了看石槽和林边小祠的方向。")
			else:
				rules.state.flags.linearCh3HallOpen = true
				game.linear_preview.advance("ch3_hall")
				game.changed()
				game.talk([["葵", "是同一对印子。两片叠好就能把闩提起来了。澪，帮我照一下里面。"],
					["", "木门向里滑开。殿内摆着四枚灯印，旁边的小屉只拉得出半指宽。"]])
		"sh-altar":
			if rules.flag("linearCh3RiteSolved"):
				game.note("四枚灯印已经就位。带着东南小铺店印的存根收在葵手里。")
			elif rules.flag("linearCh3Scroll") and not rules.flag("linearCh3Sash"):
				game.note("还差一条。右边的巫女服衣带上别着一张小签。")
			elif rules.flag("linearCh3Sash") and not rules.flag("linearCh3Scroll"):
				game.note("还差一条。左边桌上的古卷画着几座灯台。")
			elif not rules.flag("linearCh3Scroll") or not rules.flag("linearCh3Sash"):
				game.note("木托上有四道浅槽。左手的古卷画着灯座，右边衣架的衣带上别了一张小签。")
			else:
				ritual(game, saved_order(rules))
		"shopMemo":
			if rules.flag("linearCh3DeliveryMatched"):
				game.note("两联的水印和针孔都合上了。去处一栏写的是「南巷西口，石墙外收灯」。")
			else:
				slips(game)
		"asumi":
			if rules.flag("linearCh3DeliveryMatched"):
				game.talk([["阿澄", "写着石墙外？那就在街面上。你把两联收好，别再散了。"]])
			elif rules.flag("linearCh3PaperMark") and rules.flag("linearCh3Pinholes"):
				game.talk([["阿澄", "那就拿到灯下对一对。柜台这头空着，够你把纸摊开。"]])
			else:
				game.talk([["阿澄", "昨儿备的灯，今夜才放完。收灯人的单子在柜台，你找找。可别把那一摞的先后理乱了。"]])
		"se-stools": game.note("凳上留着一小片弯曲的竹篾。有人在这儿等过刚糊好的灯。")
		_: return false
	return true

static func saved_order(rules: StoryRules) -> Array:
	var order: Variant = rules.state.get("ch3_lamp_order", [])
	var valid := []
	if order is Array:
		for key: Variant in order:
			if key not in RITE or key in valid:
				return []
			valid.append(key)
	return valid

static func ritual_feedback(order: Array) -> String:
	if order.find("moon") > order.find("river"):
		return "水槽的刻线先经过月，再到川。这两枚的先后反了。"
	if order.find("moon") > order.find("mountain"):
		return "小祠写着先送月灯，再送山灯。先调换这两枚的顺序。"
	if order.find("mountain") != order.find("moon") + 1:
		return "古卷把月灯和山灯连在一起。两枚之间还隔着别的灯印。"
	return "送灯签写着川灯还要交给下一位。川后面得留一个灯座。"

static func ritual(game: Node, order: Array, feedback := "") -> void:
	var hud: GameHUD = game.hud
	if order != game.rules.state.get("ch3_lamp_order", []):
		game.rules.state.ch3_lamp_order = order.duplicate()
		game.save()
	hud.panel("拜殿 · 送灯次序")
	var notes := PackedStringArray()
	for id in ["village-basin", "ch3-hokora", "sh-scrolls", "sh-miko-stand"]:
		notes.append("· " + NOTES[id][2])
	hud.paragraph("\n".join(notes))
	var slots := PackedStringArray()
	for i in RITE.size():
		slots.append(PuzzlePanel.SYMBOLS[order[i]] if i < order.size() else "□")
	hud.paragraph("灯座　　" + "　·　".join(slots), GameHUD.GOLD)
	var row := HBoxContainer.new()
	hud.body.add_child(row)
	for symbol: String in PuzzlePanel.LAMP_ORDER:
		var key := hud.option(PuzzlePanel.SYMBOLS[symbol], func(): ritual(game, order + [symbol]), symbol in order, row)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key.alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.icon = SIGILS[symbol]
		key.add_theme_constant_override("icon_max_width", 56)
		key.custom_minimum_size.y = 64
	if not feedback.is_empty():
		hud.paragraph(feedback)
	hud.option("撤回一枚", func(): ritual(game, order.slice(0, order.size()-1)), order.is_empty(), hud.footer)
	hud.option("全部取下", func(): ritual(game, []), order.is_empty(), hud.footer)
	hud.option("按下灯印", func():
		if order == RITE:
			complete_ritual(game)
		else:
			ritual(game, order, ritual_feedback(order)), order.size() != RITE.size(), hud.footer)
	hud.size_menu_for_touch()

static func complete_ritual(game: Node) -> void:
	var rules: StoryRules = game.rules
	game.hud.close()
	rules.state.flags.linearCh3RiteSolved = true
	rules.state.erase("ch3_lamp_order")
	var next := "ch3_warning"
	if rules.flag("linearCh3WarningShared"):
		next = "ch3_shop"
	elif rules.flag("linearCh3WarningRecorded"):
		next = "ch3_share"
	game.linear_preview.advance(next)
	game.score.play_sfx("tick")
	game.changed()
	game.talk([["", "四枚木印齐齐落下。木屉滑开，里面压着半联薄纸，一侧还留着线孔。"],
		["苍真", "就是回签上那半个印，东南小铺。十五号开的备灯存根，写去处的半联留在铺子里。"],
		["葵", "我拿着。等一下……你们听见殿外有人走过去了吗？" if next == "ch3_warning" else "好，存根我拿着。"]])

static func slips(game: Node, feedback := "") -> void:
	var hud: GameHUD = game.hud
	hud.panel("东南小铺 · 核对交接联")
	hud.paragraph("同一天有三张交接联。葵把神社带来的存根摊在灯下。拿哪张来拼？")
	hud.illustration(SLIP_STUB, 140)
	if not feedback.is_empty():
		hud.paragraph(feedback, GameHUD.GOLD)
	for i in SHOP_SLIPS.size():
		hud.option(SHOP_SLIPS[i], func():
			if i != 2:
				slips(game, "孔数对不上。另一联应该能和存根一起穿回去。" if i == 0 else "纸纹拼不成原来那枚半月。")
				return
			hud.close()
			game.rules.state.flags.linearCh3DeliveryMatched = true
			game.linear_preview.advance("ch3_south")
			game.changed()
			game.talk([["", "两张薄纸对上了。沿着撕口读下去，收灯地点写的是「南巷西口，石墙外收灯」。"],
				["葵", "是我拍到的那个墙角。要是陆问过路，收灯的人也许见过他。"],
				["纱夜", "路过石井再喊一声吧。散场的人都走光了，现在该听得见了。"]]))
	hud.option("问问纱夜", func(): slips(game, "纱夜把灯挪近了些。「你看，透出半个月亮。再把边沿合起来，看两个针眼能不能一起对上。」"))
	hud.size_menu_for_touch()
