extends RefCounted
## Small, reusable investigation folio. Formal art is optional and replaces
## the procedural preview without changing any story flags or input logic.

const ART_ROOT := "res://content/investigation/"

class Preview extends Control:
	var kind := ""
	var asset: Texture2D
	var lens: Texture2D
	var back := false
	var punched := false
	var rusty := false
	var zoom := 1.0
	var pan := Vector2.ZERO
	var angle := 0.0:
		set(value):
			angle = value
			queue_redraw()
	var shake := 0.0:
		set(value):
			shake = value
			queue_redraw()
	var page_fold := 1.0:
		set(value):
			page_fold = value
			queue_redraw()
	var ticket_press := 1.0:
		set(value):
			ticket_press = value
			queue_redraw()
	var animating := false
	var dragging := false
	var touch_index := -1
	var base_scale := 1.0
	# Same framing for both 768-square charm plates. The lens stays at
	# native pixel (384,384), independent of transparent canvas padding.
	const CHARM_FRAME := Rect2(48, 16, 580, 544)
	const PHONE_FRAME := Rect2(0, 0, 640, 500)

	func _ready() -> void:
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		focus_mode = Control.FOCUS_ALL if kind in ["map", "phone", "photo"] else Control.FOCUS_NONE
		if focus_mode == Control.FOCUS_ALL:
			tooltip_text = "滚轮或 + / - 缩放；放大后拖动或用方向键移动"
		resized.connect(func(): move_pan(Vector2.ZERO))

	func resize_for(root_control: Control) -> void:
		if kind in ["map", "phone"]:
			custom_minimum_size.y = clampf(root_control.size.y * .71 - 24.0, 150.0, 660.0)
		else:
			custom_minimum_size.y = clampf(root_control.size.y * .56, 150.0, 440.0)

	func framing() -> Rect2:
		if kind == "phone" and asset != null:
			return PHONE_FRAME
		if kind == "charm" and asset != null:
			return CHARM_FRAME
		if asset != null:
			return Rect2(Vector2.ZERO, asset.get_size())
		return Rect2(0, 0, 768, 480)

	func fit_scale() -> float:
		var extent := framing().size
		return maxf(0.001, minf(size.x / extent.x, size.y / extent.y))

	func pan_limit() -> Vector2:
		return ((framing().size * fit_scale() * zoom - size) * 0.5).max(Vector2.ZERO)

	func _gui_input(event: InputEvent) -> void:
		if animating or not kind in ["map", "phone", "photo"]:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			set_zoom(zoom * (1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), event.position)
			accept_event()
			return
		if event is InputEventMagnifyGesture:
			set_zoom(zoom * event.factor, event.position)
			accept_event()
			return
		if event is InputEventKey and event.pressed:
			if event.keycode in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD]:
				set_zoom(zoom * 1.25)
				accept_event()
				return
			if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
				set_zoom(zoom * 0.8)
				accept_event()
				return
		if zoom <= 1.0:
			return
		if touch_index != -1 and event is InputEventMouse:
			accept_event()
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if dragging:
				grab_focus()
			accept_event()
		elif event is InputEventMouseMotion and dragging:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				move_pan(event.relative)
			else:
				dragging = false
			accept_event()
		elif event is InputEventScreenTouch:
			if event.pressed and touch_index == -1:
				touch_index = event.index
			elif not event.pressed and event.index == touch_index:
				touch_index = -1
			accept_event()
		elif event is InputEventScreenDrag and event.index == touch_index:
			move_pan(event.relative)
			accept_event()
		elif event is InputEventKey and event.pressed:
			var direction := Vector2.ZERO
			match event.keycode:
				KEY_LEFT: direction = Vector2.RIGHT
				KEY_RIGHT: direction = Vector2.LEFT
				KEY_UP: direction = Vector2.DOWN
				KEY_DOWN: direction = Vector2.UP
			if direction != Vector2.ZERO:
				move_pan(direction * 48.0)
				accept_event()

	func move_pan(delta: Vector2) -> void:
		if animating:
			return
		var limit := pan_limit()
		pan = (pan + delta).clamp(-limit, limit)
		queue_redraw()

	func set_zoom(value: float, anchor := Vector2.INF) -> void:
		if animating:
			return
		var previous := zoom
		zoom = clampf(value, 1.0, 3.0)
		if anchor == Vector2.INF or zoom == 1.0:
			pan = Vector2.ZERO
		else:
			var offset := anchor - size * 0.5
			pan = offset - (offset - pan) * zoom / previous
		dragging = false
		touch_index = -1
		move_pan(Vector2.ZERO)
		queue_redraw()

	func ink(at: Vector2, value: String, font_size := 22, color := Color("#584937")) -> void:
		draw_string(GameHUD.FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	func line_path(points: Array, color: Color, width: float) -> void:
		draw_polyline(PackedVector2Array(points), color, width, true)

	func map_mark(at: Vector2, caption: String, offset := Vector2(12, -8)) -> void:
		draw_circle(at, 6, Color("#a65442"), true, -1, true)
		ink(at + offset, caption, 22)

	func paper_map() -> void:
		draw_rect(Rect2(18, 16, 732, 448), Color("#8f7959"))
		draw_rect(Rect2(25, 22, 718, 436), Color("#d9c8a0"))
		draw_rect(Rect2(37, 34, 694, 412), Color("#78684e"), false, 2)
		if back:
			ink(Vector2(64, 95), "回程安排", 32)
			for y in [150, 222, 294, 366]:
				draw_line(Vector2(64, y), Vector2(700, y), Color("#a39273"), 1)
			ink(Vector2(78, 143), "今晚到雾灯站", 26)
			ink(Vector2(78, 215), "在站台碰头", 26, Color("#a65442"))
			ink(Vector2(78, 287), "明早搭第一班车回去", 24)
			return
		ink(Vector2(58, 77), "雾灯町", 32)
		var rail := Color("#615a49")
		var road := Color("#a68b62")
		var water := Color("#78969b")
		var west_gate := Vector2(132, 309)
		var north_steps := Vector2(344, 309)
		var east_bridge := Vector2(563, 309)
		var south_bridge := Vector2(390, 406)
		line_path([Vector2(579, 36), Vector2(563, 108), Vector2(582, 169), Vector2(559, 231),
			east_bridge, Vector2(558, 354), Vector2(584, 406)], water, 31)
		draw_colored_polygon(PackedVector2Array([
			Vector2(372, 398), Vector2(442, 382), Vector2(575, 384), Vector2(644, 399),
			Vector2(648, 421), Vector2(585, 437), Vector2(434, 437), Vector2(375, 420)
		]), water)
		line_path([Vector2(69, 106), Vector2(185, 106), Vector2(222, 101), Vector2(249, 87),
			Vector2(290, 55)], rail, 4)
		for x in range(76, 193, 12):
			draw_line(Vector2(x, 100), Vector2(x, 112), rail, 1.5)
		for tie in [Vector2(207, 104), Vector2(223, 101), Vector2(239, 92), Vector2(253, 84),
				Vector2(266, 74), Vector2(279, 64)]:
			draw_line(tie + Vector2(-3, -5), tie + Vector2(3, 5), rail, 1.5)
		line_path([Vector2(162, 144), Vector2(162, 176), Vector2(114, 201), Vector2(101, 224),
			Vector2(101, 285), west_gate], road, 8)
		line_path([west_gate, north_steps, Vector2(540, 309)], road, 11)
		line_path([north_steps, Vector2(344, 225), Vector2(443, 225), Vector2(443, 171),
			Vector2(368, 171), Vector2(368, 110)], road, 8)
		line_path([Vector2(313, 171), Vector2(492, 171)], road, 7)
		line_path([Vector2(200, 309), Vector2(200, 279)], road, 7)
		line_path([Vector2(308, 309), Vector2(308, 354)], road, 7)
		line_path([Vector2(359, 309), Vector2(359, 368), south_bridge], road, 7)
		line_path([Vector2(538, 309), Vector2(538, 335), Vector2(550, 335)], road, 6)
		line_path([Vector2(631, 412), Vector2(657, 419), Vector2(680, 435)], road, 7)
		line_path([Vector2(612, 389), Vector2(631, 378), Vector2(652, 377), Vector2(679, 389),
			Vector2(706, 393)], rail, 2)
		for x in range(638, 682, 9):
			draw_line(Vector2(x, 384), Vector2(x - 5, 391), rail, 1.25)
		draw_rect(Rect2(539, 301, 51, 16), rail)
		draw_rect(Rect2(541, 304, 47, 10), road)
		draw_rect(Rect2(south_bridge, Vector2(242, 15)), rail)
		draw_rect(Rect2(south_bridge + Vector2(2, 3), Vector2(238, 9)), road)
		draw_rect(Rect2(503, 397, 15, 9), road)
		map_mark(Vector2(162, 144), "雾灯站")
		map_mark(Vector2(368, 110), "月见神社", Vector2(-46, -15))
		ink(Vector2(288, 158), "上街", 22)
		ink(Vector2(401, 153), "老树", 18)
		ink(Vector2(469, 153), "照相馆", 19)
		ink(Vector2(362, 253), "坡中巷", 22)
		map_mark(Vector2(200, 279), "制灯铺", Vector2(-33, -14))
		ink(Vector2(388, 334), "下街", 25)
		map_mark(Vector2(308, 354), "石井", Vector2(-55, 11))
		map_mark(Vector2(359, 368), "渡灯桥头", Vector2(13, 8))
		ink(Vector2(498, 291), "东口小桥", 18)
		map_mark(Vector2(550, 335), "浅水处", Vector2(-67, 20))
		ink(Vector2(605, 357), "东河", 23, Color("#456268"))
		ink(Vector2(475, 398), "渡灯桥", 22)
		ink(Vector2(642, 407), "出镇", 17)
		ink(Vector2(603, 245), "旧校方向", 17)
		ink(Vector2(603, 192), "钟楼方向", 17)
		ink(Vector2(683, 67), "北", 20)
		line_path([Vector2(693, 106), Vector2(693, 75), Vector2(684, 88), Vector2(693, 75), Vector2(701, 88)], rail, 2)
		ink(Vector2(55, 422), "路线示意", 17)

	func ticket() -> void:
		var corners := PackedVector2Array([Vector2(92, 123), Vector2(676, 123), Vector2(676, 356), Vector2(92, 356)])
		if punched:
			corners = PackedVector2Array([Vector2(92,123), Vector2(676,123), Vector2(676,316), Vector2(636,356), Vector2(92,356)])
		draw_colored_polygon(corners, Color("#ddc69a"))
		draw_rect(Rect2(105, 137, 558, 196 if not punched else 173), Color("#9f7852"), false, 2)
		ink(Vector2(130, 183), "雾灯祭典专列", 32)
		ink(Vector2(130, 270), "0716", 74, Color("#6b4532"))
		for x in range(116, 653, 12):
			draw_line(Vector2(x, 290), Vector2(x+6, 290), Color("#a0825c"), 1.5)
		ink(Vector2(130, 325), "雾灯站", 22)

	func charm() -> void:
		var metal := Color("#71816b") if rusty else Color("#bca06a")
		var edge := Color("#3b5146") if rusty else Color("#dac59d")
		line_path([Vector2(218,198), Vector2(151,175), Vector2(99,225), Vector2(128,306), Vector2(217,324), Vector2(252,286)], Color("#866c60" if rusty else "#b68a77"), 28)
		for i in range(6):
			var p := Vector2(117 + i*19, 229 + sin(i*1.3)*49)
			draw_circle(p, 5, Color("#c4a689" if rusty else "#e9c3a6"))
		draw_rect(Rect2(232,151,304,178), metal)
		draw_rect(Rect2(232,151,304,178), edge, false, 3)
		draw_rect(Rect2(257,131,68,20), metal)
		draw_rect(Rect2(250,174,268,132), Color("#39413b"))
		draw_rect(Rect2(460,165,53,25), Color("#95a59d"))
		draw_circle(Vector2(384,240), 78, edge, true, -1, true)
		draw_circle(Vector2(384,240), 67, Color("#263b3c"), true, -1, true)
		draw_circle(Vector2(384,240), 53, Color("#101b22"), true, -1, true)
		if rusty:
			for i in range(28):
				var p := Vector2(240 + (i*67)%288, 155 + (i*37)%167)
				if p.distance_to(Vector2(384,240)) > 50:
					draw_circle(p, 3.0 + i%6, Color("#567d65"), true, -1, true)

	func phone() -> void:
		draw_rect(Rect2(87, 50, 594, 380), Color("#2d3434"))
		draw_rect(Rect2(99, 62, 570, 356), Color("#7e959a"))
		draw_colored_polygon(PackedVector2Array([Vector2(99,222),Vector2(198,97),Vector2(275,200),Vector2(380,108),Vector2(495,200),Vector2(570,93),Vector2(669,222),Vector2(669,418),Vector2(99,418)]), Color("#4b6669"))
		draw_colored_polygon(PackedVector2Array([Vector2(99,300),Vector2(167,168),Vector2(250,295),Vector2(530,300),Vector2(611,159),Vector2(669,252),Vector2(669,418),Vector2(99,418)]), Color("#384e4f"))
		for i in range(24):
			var p := Vector2(192 + (i*47)%391, 270 + sin(i*1.8)*48)
			draw_circle(p, 53.0 + i%4*10, Color("#dce2dcaa"), true, -1, true)

	func _draw() -> void:
		var bounds := framing()
		base_scale = fit_scale()
		var s := base_scale * zoom
		var stretch := Vector2(page_fold, ticket_press) * s
		var origin := size * .5 + pan - bounds.get_center() * stretch + Vector2(shake, 0)
		draw_set_transform(origin, 0.0, stretch)
		if asset != null:
			if kind == "phone":
				draw_style_box(GameHUD.skin(Color("#20292c"), Color("#536365"), 16, 0, 2), PHONE_FRAME)
				var extent := asset.get_size() * minf(600.0 / asset.get_width(), 450.0 / asset.get_height())
				draw_texture_rect(asset, Rect2(PHONE_FRAME.get_center() - extent * .5, extent), false)
			else:
				draw_texture_rect(asset, Rect2(Vector2.ZERO, asset.get_size()), false)
		else:
			match kind:
				"map": paper_map()
				"ticket": ticket()
				"charm": charm()
				"phone": phone()
		if kind == "charm":
			var pivot := Vector2(384, 384) if asset != null else Vector2(384, 240)
			draw_set_transform(origin + pivot * s, angle, Vector2.ONE * s)
			if lens != null:
				var extent := lens.get_size()
				draw_texture_rect(lens, Rect2(-extent*.5, extent), false)
			elif asset == null:
				var star := PackedVector2Array()
				for i in range(8):
					var rad := 38.0 if i%2 == 0 else 12.0
					star.append(Vector2.from_angle(i*TAU/8.0 - PI/2.0)*rad)
				draw_colored_polygon(star, Color("#8e9f81" if rusty else "#ead5a0"))
		if kind == "map" and page_fold < 1.0:
			draw_rect(bounds, Color(0.06, 0.04, 0.02, (1.0 - page_fold) * .38))
		draw_set_transform(Vector2.ZERO)

static func art(name: String) -> Texture2D:
	var path := ART_ROOT + name + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null

static func preview(game: Node, title: String, kind: String, name: String) -> Preview:
	var hud: GameHUD = game.hud
	hud.panel(title, false, false, false, null, false, false, true)
	var view := Preview.new()
	view.name = "InvestigationPreview"
	view.kind = kind
	view.asset = art(name)
	if kind in ["map", "phone"]:
		hud.dialog_card.anchor_left = .035
		hud.dialog_card.anchor_right = .965
		hud.dialog_card.anchor_top = .025
		hud.dialog_card.anchor_bottom = .975
	view.resize_for(hud.root)
	hud.root.resized.connect(view.resize_for.bind(hud.root))
	hud.body.add_child(view)
	return view

static func finish(game: Node, after: Callable) -> void:
	game.hud.close()
	if after.is_valid():
		after.call()

static func map_description(back: bool, illustrated: bool) -> String:
	var description := "正面 · 从雾灯站沿山道下去是下街。" if not back else "背面 · 今晚到雾灯站，在站台碰头。明早搭第一班车回去。"
	return description if illustrated else description + "（示意）"

static func map_document(game: Node, after: Callable = Callable(), replay := false, return_caption := "返回手记") -> void:
	var hud: GameHUD = game.hud
	var view := preview(game, "调查 · 苍真的地图", "map", "map-front")
	var note := hud.text_label(map_description(false, view.asset != null), 15)
	hud.body.add_child(note)
	var buttons: Array[Button] = []
	var swap := func():
		view.back = not view.back
		view.asset = art("map-back" if view.back else "map-front")
		note.text = map_description(view.back, view.asset != null)
		view.queue_redraw()
	var flip := func():
		if view.animating:
			return
		view.set_zoom(1.0)
		if game.instant_cinematics():
			swap.call()
			return
		view.animating = true
		for control: Button in buttons:
			control.disabled = true
		var motion := view.create_tween().set_trans(Tween.TRANS_SINE)
		motion.tween_property(view, "page_fold", .035, .22).set_ease(Tween.EASE_IN)
		motion.tween_callback(func():
			game.score.play_sfx("page")
			swap.call())
		motion.tween_property(view, "page_fold", 1.0, .22).set_ease(Tween.EASE_OUT)
		motion.tween_callback(func():
			view.animating = false
			for control: Button in buttons:
				control.disabled = false
			buttons[0].grab_focus())
	buttons.append(hud.option("翻面", flip, false, hud.footer))
	buttons.append(hud.option("放大 / 还原", func(): view.set_zoom(2.2 if view.zoom == 1.0 else 1.0), false, hud.footer))
	var next := hud.option(return_caption if replay else "继续", func():
		if not view.animating:
			finish(game, after), false, hud.footer)
	buttons.append(next)
	hud.on_back = func():
		if not view.animating and (replay or not after.is_valid()):
			finish(game, after)
	next.grab_focus()

static func phone_photo(game: Node, after: Callable, replay := false, return_caption := "返回手记") -> void:
	var hud: GameHUD = game.hud
	var view := preview(game, "照片 · 葵的手机", "phone", "phone-fog-valley")
	hud.paragraph("山脊还在雾外，只有零星屋檐露出来。" + ("（示意）" if view.asset == null else ""))
	hud.option("放大 / 还原", func(): view.set_zoom(1.7 if view.zoom == 1.0 else 1.0), false, hud.footer)
	var next := hud.option(return_caption if replay else "继续", func(): finish(game, after), false, hud.footer)
	hud.on_back = func():
		if replay:
			finish(game, after)
	next.grab_focus()

static func ticket_document(game: Node, punched: bool, description: String, after: Callable, button := "继续", replay := false) -> void:
	var hud: GameHUD = game.hud
	var transition: bool = punched and not replay and not game.instant_cinematics()
	var view := preview(game, "调查 · 0716 车票", "ticket", "ticket-0716-punched" if punched and not transition else "ticket-0716-intact")
	view.punched = punched and not transition
	var note := hud.text_label("检票钳在票角合拢。" if transition else description + ("（示意）" if view.asset == null else ""), 16)
	hud.body.add_child(note)
	var next := hud.option(button, func():
		if not view.animating:
			finish(game, after), transition, hud.footer)
	hud.on_back = func():
		if replay and not view.animating:
			finish(game, after)
	if transition:
		view.animating = true
		var motion := view.create_tween()
		motion.tween_interval(.12)
		motion.tween_property(view, "ticket_press", .96, .10)
		motion.tween_callback(func():
			view.punched = true
			view.asset = art("ticket-0716-punched")
			note.text = description + ("（示意）" if view.asset == null else "")
			game.score.play_sfx("page", 3.0)
			view.shake = -3.0
			view.queue_redraw())
		motion.tween_property(view, "ticket_press", 1.0, .14)
		motion.parallel().tween_property(view, "shake", 0.0, .14)
		motion.tween_callback(func():
			view.animating = false
			next.disabled = false
			next.grab_focus())
	else:
		if punched and not replay and game.reduced_motion:
			game.score.play_sfx("page", 3.0)
		next.grab_focus()

static func charm_item(game: Node, rusty: bool, after: Callable, replay := false, return_caption := "返回手记") -> void:
	var hud: GameHUD = game.hud
	var view := preview(game, "调查 · 小相机挂饰", "charm", "charm-rusted" if rusty else "charm-clean")
	view.rusty = rusty
	if view.asset != null and not rusty:
		view.lens = art("charm-lens")
	var note := hud.text_label("花布带连着小相机，镜头里有颗星。" + ("（示意）" if view.asset == null else ""), 15)
	hud.body.add_child(note)
	var tried := [false]
	var buttons: Array[Button] = []
	var turn := func():
		if tried[0]:
			return
		tried[0] = true
		note.text = "镜头纹丝不动。指腹沾上一层绿锈。" if rusty else "星星跟着镜头转动了。"
		buttons[0].disabled = true
		if game.instant_cinematics():
			view.angle = 0.0 if rusty else PI*.75
		else:
			var motion := view.create_tween()
			buttons[1].disabled = true
			if rusty:
				motion.tween_property(view, "shake", -3.0, .09)
				motion.tween_property(view, "shake", 3.0, .09)
				motion.tween_property(view, "shake", 0.0, .12)
			elif view.asset == null or view.lens != null:
				motion.tween_property(view, "angle", PI*.75, .48).set_trans(Tween.TRANS_SINE)
			else:
				motion.tween_interval(.3)
			motion.tween_callback(func():
				buttons[1].disabled = false
				buttons[1].grab_focus())
	buttons.append(hud.option("试着转动镜头" if rusty else "转动镜头", turn, false, hud.footer))
	if rusty:
		buttons[0].custom_minimum_size.x = 144.0
	var next := hud.option(return_caption if replay else "继续", func():
		if not tried[0] and not replay:
			turn.call()
			return
		if buttons[1].disabled:
			return
		finish(game, after), false, hud.footer)
	buttons.append(next)
	hud.on_back = func():
		if replay:
			finish(game, after)
	next.grab_focus()
