class_name PuzzlePanel
extends RefCounted

const INITIAL := {"station": [0,0,0,0], "shrine": [],
	"archive": [1, 0, 0, 1, 1, 0, 1, 0], "tower": [0,0,0]}
const CLUE := {"station": "date", "shrine": "lanternOrder", "archive": "chronology", "tower": "clockMarks"}
const SYMBOLS := {"moon": "月", "mountain": "山", "river": "川", "boat": "舟"}
const LAMP_ORDER := ["boat", "moon", "river", "mountain"]
const LAMP_ART := preload("res://content/interior-native-32-192-576.png")
const DIAL_NAMES := ["上轮", "中轮", "下轮"]
const REWARDS := {
	"station": [
		["", "四位数字停在 0716。闸门「咔哒」一声弹开，街巷深处的纸灯像听见呼唤般次第亮起。沿站台南侧石阶往下就是灯见街。"],
		["澪", "七月十六日……姐姐，你真的一直留在那一夜等我。"]
	],
	"shrine": [
		["", "月、山、川、舟。第四盏暖灯亮起的瞬间，暴雨夜里缠绕在神社的寒意轰然散去，石座中央缓缓升起一枚刻着旧校纹的铜钥。"],
		["澪", "原来灯阵从来不是困住人的阵法……每一盏灯，都在替迷路的人记住回家的方向。"]
	],
	"archive": [
		["", "暖金灯光穿过两枚双子琉璃珠，稳稳落进右侧锁芯。记录柜底层的青铜镜匣「咔哒」弹开，露出一张压在最深处的泛黄便笺。"],
		["", "便笺上记着七月十六日那一夜的真实时刻：22:15 寄信，22:40 借灯，23:25 开闸放行末班列车，23:58 孤身敲响第十三声钟——栞用自己的名字押住 23:59，把整座镇子的生还者送出了洪水，却也把自己锁进了没有天亮的昨夜。"],
		["澪", "姐姐不是被洪水冲走的……她提前四天就决定用自己的七年，换我们所有人的归途。可她一定也曾留下过，想要活下去的声音。"],
		["", "通往钟楼小径的铁门已经打开。书库后排那台旧录音机里，似乎还有一段未被听完的磁带。"]
	],
	"tower": [
		["", "酉末九点、寅刻三点、午刻六点。三组黄铜巨轮在沉闷的金属震颤中同时咬合，卡死七年的巨大钟摆猛地晃动起来——"],
		["", "机座下的引灯一盏接一盏燃成暖金，彩绘玫瑰窗外的浓雾如潮水般退开，露出通往渡灯桥的石径。"],
		["澪", "时间终于肯往前走了……纱夜说她会先回现世的站台等我，而渡灯桥那头还有一道影子在等。过去之前，还有没有没查清的事？"]
	]
}

var game
var hud: GameHUD
var rules: StoryRules
var id := ""
var values: Array
var selected := -1
var hints := 0
var status := ""
var digits: Array[Label] = []
var lamps: Array[Button] = []
var lamp_art: Array[TextureRect] = []
var lamp_order: Array[Label] = []
var lamp_animations: Dictionary = {}
var mirror_box: MirrorBox
var mirror_meter: Label
var dials: Array[ClockDial] = []
var status_label: Label
var hint_label: Label
var hint_button: Button

func _init(host) -> void:
	game = host
	hud = host.hud
	rules = host.rules

func open(lock_id: String) -> void:
	if lock_id in rules.state.solved:
		if lock_id == "tower":
			game.talk([
				["", "重归咬合的黄铜巨轮正沉稳地一格格走动，把卡死七年的 23:59 一点点推向黎明。"],
				["", "只要拿起旁边的铁柄砸断主轴，整座小镇连同今晚发生的一切，都会重新碎成无人记得的空白。", [
					["不去碰它", func(): pass],
					["打碎钟芯，结束被困住的时间", func(): game.show_ending("nameless")]
				]]
			])
		else:
			hud.show_notice("机关已经解开了。")
	elif not rules.flag("lantern"):
		if lock_id == "station":
			game.note("铁栏上的四个数字轮停在 0000，雾把旧字遮得看不清。先去站房找到引灯，点亮后再回来。")
		else:
			hud.show_notice("先点亮引灯，才能读懂这处机关。")
	elif lock_id == "archive" and not rules.flag("somaFound"):
		game.note("记录柜的暗格扣着，里面缺了旧校舍当夜的几页交接记录。西侧半掩的门后通往旧校舍，苍真和纱夜已经先过去了。")
	else:
		id = lock_id
		hints = 0
		build()
		reset()

func reset() -> void:
	values = INITIAL[id].duplicate()
	selected = -1
	status = ""
	refresh_controls()

func row(parent: Container) -> HBoxContainer:
	var band := HBoxContainer.new()
	band.add_theme_constant_override("separation", 6)
	parent.add_child(band)
	return band

func key(host: Container, text: String, callback: Callable, disabled := false) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.custom_minimum_size.y = 42
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if disabled:
		button.add_theme_color_override("font_disabled_color", GameHUD.GOLD_BRIGHT)
		button.add_theme_stylebox_override("disabled", GameHUD.skin(Color("#44331ce8"), Color("#e2be79d0"), 8, 7, 1, 2))
	button.pressed.connect(callback)
	host.add_child(button)
	return button

func build() -> void:
	hud.panel(game.story.puzzleNames[id])
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	hud.body.add_child(layout)
	var mechanism := VBoxContainer.new()
	mechanism.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mechanism.size_flags_stretch_ratio = 1.7
	mechanism.add_theme_constant_override("separation", 8)
	layout.add_child(mechanism)
	var notebook := PanelContainer.new()
	notebook.custom_minimum_size.x = 200
	notebook.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notebook.add_theme_stylebox_override("panel", GameHUD.skin(Color("#08151ee8"), Color("#c8a46482"), 8, 10, 1, 3))
	layout.add_child(notebook)
	var notes := VBoxContainer.new()
	notes.add_theme_constant_override("separation", 8)
	notebook.add_child(notes)
	notes.add_child(GameHUD.text_label("线索", 17, GameHUD.GOLD))
	digits.clear()
	lamps.clear()
	lamp_art.clear()
	lamp_order.clear()
	lamp_animations.clear()
	mirror_box = null
	mirror_meter = null
	dials.clear()
	match id:
		"station":
			hud.paragraph("转动数字轮，找回约好的归期。", GameHUD.IVORY, mechanism)
			var band := row(mechanism)
			var drum := GameHUD.skin(Color("#13222bf0"), Color("#cfa968b8"), 7, 8, 1, 2)
			for index: int in range(4):
				var column := VBoxContainer.new()
				column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				band.add_child(column)
				key(column, "＋", func(): digit(index, 1))
				var housing := PanelContainer.new()
				housing.add_theme_stylebox_override("panel", drum)
				column.add_child(housing)
				var label := GameHUD.text_label("", 32, GameHUD.GOLD)
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				housing.add_child(label)
				digits.append(label)
				key(column, "－", func(): digit(index, -1))
				var unit := GameHUD.text_label("月" if index < 2 else "日", 13)
				unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				column.add_child(unit)
		"shrine":
			hud.paragraph("按歌谣的先后逐一点亮归舟灯。", GameHUD.IVORY, mechanism)
			var band := row(mechanism)
			for symbol: String in LAMP_ORDER:
				build_lamp(band, symbol)
		"archive":
			hud.paragraph("点击铜镜切换斜向，引导引灯穿过两枚双子琉璃珠，避开「忌」符照亮右侧锁芯。", GameHUD.IVORY, mechanism)
			mirror_box = MirrorBox.new()
			mirror_box.reduced_motion = game.reduced_motion
			mirror_box.mirror_toggled.connect(flip_mirror)
			mechanism.add_child(mirror_box)
			mirror_meter = GameHUD.text_label("", 14, GameHUD.GOLD)
			mirror_meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mechanism.add_child(mirror_meter)
		"tower":
			hud.paragraph("拨一个轮，观察哪些指针也跟着转动。", GameHUD.IVORY, mechanism)
			var band := row(mechanism)
			for index: int in range(3):
				var dial := ClockDial.new()
				dial.caption = DIAL_NAMES[index]
				dial.pressed.connect(func(): turn(index))
				band.add_child(dial)
				dials.append(dial)
	status_label = GameHUD.text_label("", 15, GameHUD.GOLD)
	mechanism.add_child(status_label)
	hud.option("重置", reset, false, hud.footer)
	hint_button = hud.option("", func():
		hints = mini(3, hints + 1)
		refresh_help(), false, hud.footer)
	hud.option("确认", submit, false, hud.footer)
	hint_label = GameHUD.text_label("", 16, GameHUD.GOLD)
	notes.add_child(hint_label)
	if id == "archive":
		hud.paragraph("· 铜镜：点击切换 / 或 \\\n· 琉璃珠：光束穿过即亮，须齐亮两枚\n· 旧书堆：挡住光路\n· 「忌」符：触及即生寒阻光", GameHUD.IVORY, notes)
		for clue: String in ["archiveMail", "archiveLamp", "archiveGate", "chronology", "archiveTaboo"]:
			if clue in rules.state.clues:
				hud.paragraph("【" + game.story.clues[clue].title + "】\n" + game.story.clues[clue].text, GameHUD.IVORY, notes)
	elif id == "tower":
		var found_t := false
		for clue: String in ["towerWeight", "towerTools", "clockMarks"]:
			if clue in rules.state.clues:
				hud.paragraph("【" + game.story.clues[clue].title + "】\n" + game.story.clues[clue].text, GameHUD.IVORY, notes)
				found_t = true
		if not found_t:
			hud.paragraph("这处机关的刻度还没记下。试着用不同日期的引灯，调查钟楼里的配重架、工具柜与守钟讲台。", GameHUD.IVORY, notes)
	elif id == "shrine":
		var found_s := false
		for clue: String in ["lanternOrder", "nagiSong", "shrineTaboo"]:
			if clue in rules.state.clues:
				hud.paragraph("【" + game.story.clues[clue].title + "】\n" + game.story.clues[clue].text, GameHUD.IVORY, notes)
				found_s = true
		if not found_s:
			hud.paragraph("这处机关的线索还没记下。暴雨夜的绘马透着古怪，先在神社四周找找更早的旧迹。", GameHUD.IVORY, notes)
	elif CLUE[id] in rules.state.clues:
		hud.paragraph(game.story.clues[CLUE[id]].text, GameHUD.IVORY, notes)
	else:
		hud.paragraph("这处机关的线索还没记下。试试用引灯调查附近的文字。", GameHUD.IVORY, notes)

func build_lamp(parent: Container, symbol: String) -> void:
	var button := key(parent, "", func(): light(symbol))
	button.custom_minimum_size.y = 132
	button.tooltip_text = SYMBOLS[symbol]
	lamps.append(button)
	var stack := VBoxContainer.new()
	GameHUD.fill(button, stack)
	stack.offset_top = 7
	stack.offset_bottom = -7
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := GameHUD.text_label(SYMBOLS[symbol], 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(title)
	var art := TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture = LAMP_ART
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size.y = 65
	stack.add_child(art)
	lamp_art.append(art)
	var order := GameHUD.text_label("", 13, GameHUD.GOLD)
	order.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	order.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(order)
	lamp_order.append(order)

func refresh_controls() -> void:
	for index: int in range(digits.size()):
		digits[index].text = str(values[index])
	for index: int in range(lamps.size()):
		var animation: Tween = lamp_animations.get(index)
		if animation and animation.is_valid():
			animation.kill()
		refresh_lamp(index)
	lamp_animations.clear()
	if is_instance_valid(mirror_box):
		update_mirror_box(false, false)
	for dial: ClockDial in dials:
		dial.update_value(0, false, false)
	refresh_help()

func update_mirror_box(animate: bool, react_taboo: bool) -> void:
	if not is_instance_valid(mirror_box):
		return
	mirror_box.reduced_motion = game.reduced_motion
	mirror_box.set_states(values, animate)
	var tr: Dictionary = mirror_box.trace
	var lit_count: int = (tr.get("beads", []) as Array).size()
	var hit_taboo: bool = tr.get("hit_taboo", false)
	var solved: bool = tr.get("solved", false)
	var lock_text := "已齐聚" if solved else ("触忌受阻" if hit_taboo else "未点亮")
	if is_instance_valid(mirror_meter):
		mirror_meter.text = "双子琉璃珠 %d/2 · 锁芯 %s" % [lit_count, lock_text]
	if hit_taboo:
		status = "灯光触到「忌」字红符，镜匣里渗出一股寒气——绕开红符再试。"
		if react_taboo:
			game.dread_pulse(0.45, 0.75, 1.2, true)
	elif solved:
		status = "两枚双子琉璃珠与右侧锁芯同时亮起——按「确认」开启暗格。"
	else:
		status = ""
	refresh_help()

func flip_mirror(index: int) -> void:
	if index < 0 or index >= values.size():
		return
	values[index] = 0 if int(values[index]) != 0 else 1
	game.score.play_sfx("tick")
	update_mirror_box(true, true)

func refresh_lamp(index: int) -> void:
	var order := values.find(LAMP_ORDER[index])
	lamps[index].disabled = order >= 0
	lamp_art[index].modulate = Color("#fff1ca") if order >= 0 else Color("#74858c")
	lamp_order[index].text = "第 %d 盏" % (order + 1) if order >= 0 else "未点亮"

func refresh_help() -> void:
	status_label.text = status
	status_label.visible = not status.is_empty()
	hint_button.text = "提示 %d/3" % hints
	hint_button.disabled = hints >= 3
	hint_label.visible = hints > 0
	if hints > 0:
		hint_label.text = game.story.hints[id][hints - 1]

func digit(index: int, delta: int) -> void:
	values[index] = posmod(int(values[index]) + delta, 10)
	digits[index].text = str(values[index])
	game.score.play_sfx("tick")
	status = ""
	refresh_help()

func light(symbol: String) -> void:
	if symbol in values:
		return
	values.append(symbol)
	var index := LAMP_ORDER.find(symbol)
	var art := lamp_art[index]
	var prior := art.modulate
	refresh_lamp(index)
	if not game.reduced_motion:
		var lit := art.modulate
		art.modulate = prior
		var animation := art.create_tween()
		animation.tween_property(art, "modulate", lit, .28)
		lamp_animations[index] = animation
	refresh_help()

func turn(index: int) -> void:
	var next := (index + 1) % 3
	values[index] = (int(values[index]) + 1) % 4
	values[next] = (int(values[next]) + 1) % 4
	game.score.play_sfx("tick")
	status = "%s转了一刻，%s跟着转动。" % [DIAL_NAMES[index], DIAL_NAMES[next]]
	for dial_index: int in range(dials.size()):
		var dial := dials[dial_index]
		if dial_index == index or dial_index == next:
			dial.update_value(values[dial_index], true, not game.reduced_motion)
		else:
			dial.clear_highlight()
	refresh_help()

func submit() -> void:
	if not rules.solve(id, values):
		if id == "shrine" and values == ["boat", "river", "mountain", "moon"]:
			game.dread_pulse(0.75, 1.35, 2.0, true)
			for index: int in range(lamp_art.size()):
				lamp_art[index].modulate = Color("#74e2f2")
			status = "四盏灯倏地燃起惨淡的青火，寒风从鸟居倒灌进来——「别照暴雨夜被涂改的字点，那是想把你留下的词。」"
		elif id == "archive" and is_instance_valid(mirror_box):
			var tr: Dictionary = mirror_box.trace
			if tr.get("hit_taboo", false):
				status = "灯光正照在「忌」字红符上，暗锁纹丝不动。先拨开铜镜绕过红符。"
			elif (tr.get("beads", []) as Array).size() < 2:
				status = "光路还没同时照亮两枚双子琉璃珠，再调整镜面试试。"
			else:
				status = "灯光还没稳稳落进右侧锁芯里。"
		else:
			status = "机关轻轻一响，却没有打开。再看看手记里的线索吧。"
		refresh_help()
		return
	hud.close()
	game.score.cue(id == "tower")
	game.changed()
	game.map.play_vfx("ring", Vector2(game.from), 1.7, Color(1.0, 0.86, 0.50, 1.0))
	game.map.play_vfx("sparkle", Vector2(game.from), 1.25)
	var solved := id
	game.talk(REWARDS[id], func():
		if solved == "shrine":
			game.show_cg("shrine")
		else:
			hud.show_notice(rules.objective()))
