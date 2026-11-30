class_name GameHUD
extends CanvasLayer

signal action(name: String)

const FONT := preload("res://content/KiriakariUI.ttf")
const IVORY := Color("#efe5cc")
const GOLD := Color("#d4b681")
const TITLE := preload("res://content/title.png")
var root := Control.new()
var play := Control.new()
var overlay := Control.new()
var stick := ThumbStick.new()
var area: Label
var hint: Label
var toast: Label
var phase: Button
var inspect: Button
var toast_timer := Timer.new()
var body: VBoxContainer
var footer: HBoxContainer
var close_button: Button
var touch_actions := {}
var pressed := {}
var dialog := false
var panel_open := false
var on_back := Callable()
var opening: OpeningVeil

func _ready() -> void:
	layer = 2
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(update_safe_area)
	update_safe_area()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var ui_font := FontVariation.new()
	ui_font.base_font = FONT
	ui_font.variation_embolden = .20
	theme.default_font = ui_font
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", IVORY)
	theme.set_color("font_color", "Button", IVORY)
	theme.set_color("font_disabled_color", "Button", Color("#929589"))
	for pair: Array in [["normal", "#14272ded"], ["hover", "#264048"], ["pressed", "#38534f"], ["disabled", "#172329cd"], ["focus", "#3f534c"]]:
		theme.set_stylebox(pair[0], "Button", skin(Color(pair[1]), Color("#b292595e"), 9, 9))
	root.theme = theme
	fill(root, play)
	area = text_label("雾灯车站", 21, GOLD)
	play.add_child(area)
	area.position = Vector2(23, 18)
	button_on(play, "背包", "bag", Vector2(57,44), Vector2(-135,16), Control.PRESET_TOP_RIGHT)
	button_on(play, "手记", "journal", Vector2(57,44), Vector2(-72,16), Control.PRESET_TOP_RIGHT)
	play.add_child(stick)
	stick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	stick.position += Vector2(22, -133)
	stick.size = Vector2(112,112)
	phase = button_on(play, "引灯", "phase", Vector2(64,64), Vector2(-164,-96), Control.PRESET_BOTTOM_RIGHT)
	inspect = button_on(play, "调查", "inspect", Vector2(78,78), Vector2(-88,-112), Control.PRESET_BOTTOM_RIGHT)
	for button: Button in [phase, inspect]:
		button.add_theme_font_size_override("font_size", 17)
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var round_style := theme.get_stylebox(state, "Button").duplicate() as StyleBoxFlat
			round_style.set_corner_radius_all(35)
			button.add_theme_stylebox_override(state, round_style)
	hint = text_label("", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_shadow_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 5)
	hint.add_theme_color_override("font_outline_color", Color("#0a161b"))
	play.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_left = 155
	hint.offset_right = -178
	hint.offset_top = -48
	hint.offset_bottom = -19
	toast = text_label("", 14, GOLD)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_constant_override("outline_size", 5)
	toast.add_theme_color_override("font_outline_color", Color("#09171b"))
	play.add_child(toast)
	toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast.offset_left = 190
	toast.offset_right = -150
	toast.offset_top = 19
	toast.offset_bottom = 61
	add_child(toast_timer)
	toast_timer.one_shot = true
	toast_timer.timeout.connect(func(): toast.text = "")
	fill(root, overlay)
	overlay.hide()

func update_safe_area() -> void:
	if not OS.has_feature("android"):
		return
	var display := DisplayServer.screen_get_size()
	if display.x <= 0 or display.y <= 0:
		return
	var safe := DisplayServer.get_display_safe_area()
	var ratio := get_viewport().get_visible_rect().size / Vector2(display)
	root.offset_left = safe.position.x * ratio.x
	root.offset_top = safe.position.y * ratio.y
	root.offset_right = (safe.end.x - display.x) * ratio.x
	root.offset_bottom = (safe.end.y - display.y) * ratio.y

static func skin(background: Color, edge: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box

static func fill(parent: Control, child: Control) -> void:
	parent.add_child(child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func text_label(text: String, font_size := 16, color := IVORY) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return result

func button_on(host: Control, text: String, key: String, extent: Vector2, offset: Vector2, anchor: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	if OS.has_feature("android"):
		# The touch handler owns these buttons so a synthetic mouse click cannot act twice.
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(button)
	button.set_anchors_and_offsets_preset(anchor)
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + extent.x
	button.offset_bottom = offset.y + extent.y
	button.pressed.connect(func(): action.emit(key))
	touch_actions[button] = key
	return button

func set_touch_highlight(button: Button, active: bool) -> void:
	if is_instance_valid(button):
		var base: Color = button.get_meta("base_modulate", Color.WHITE)
		button.modulate = base * Color(1.24, 1.18, 1.06, 1.0) if active else base

func clear_pressed() -> void:
	for button: Button in pressed.values():
		set_touch_highlight(button, false)
	pressed.clear()

func _input(event: InputEvent) -> void:
	if panel_open or not play.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for button: Button in touch_actions:
				if button.get_global_rect().has_point(event.position) and not button.disabled:
					pressed[event.index] = button
					set_touch_highlight(button, true)
					get_viewport().set_input_as_handled()
					return
		elif pressed.has(event.index):
			var button: Button = pressed[event.index]
			pressed.erase(event.index)
			set_touch_highlight(button, false)
			get_viewport().set_input_as_handled()
			if not event.canceled and button.get_global_rect().has_point(event.position) and not button.disabled:
				action.emit(touch_actions[button])
	elif event is InputEventScreenDrag and pressed.has(event.index):
		var button: Button = pressed[event.index]
		set_touch_highlight(button, button.get_global_rect().has_point(event.position) and not button.disabled)
		get_viewport().set_input_as_handled()

func show_notice(message: String, duration := 3.8) -> void:
	toast.text = message
	toast_timer.start(duration)

func close() -> void:
	if is_instance_valid(opening):
		opening.process_mode = Node.PROCESS_MODE_DISABLED
		opening.hide()
		opening.queue_free()
	clear_pressed()
	for child: Node in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	overlay.hide()
	panel_open = false
	dialog = false
	on_back = Callable()
	footer = null
	play.show()

func title_screen() -> void:
	close()
	play.hide()
	panel_open = true
	overlay.show()
	var painting := TextureRect.new()
	painting.texture = TITLE
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	painting.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fill(overlay, painting)

	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0, .32, .52, .75, 1])
	gradient.colors = PackedColorArray([Color("#050e14"), Color("#050e14ec"),
		Color("#050e1499"), Color("#050e1410"), Color("#050e1420")])
	var texture := GradientTexture2D.new()
	texture.width = 256
	texture.gradient = gradient
	texture.fill_to = Vector2(1,0)
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill(overlay, shade)

	var menu := VBoxContainer.new()
	overlay.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.anchor_left = .075
	menu.anchor_right = .42
	menu.offset_top = 10
	menu.offset_bottom = -10
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_theme_constant_override("separation", 6)
	menu.add_child(text_label("雾灯町", 46, GOLD))
	menu.add_child(text_label("第十三次钟声", 19))
	var rule := ColorRect.new()
	rule.color = Color("#b2925966")
	rule.custom_minimum_size = Vector2(84,1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu.add_child(rule)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	body.set_meta("title_actions", true)
	menu.add_child(body)

func play_opening() -> void:
	if DisplayServer.get_name() == "headless":
		return
	opening = OpeningVeil.new()
	fill(root, opening)
	opening.mouse_filter = Control.MOUSE_FILTER_STOP
	opening.z_index = 10


func panel(title: String, dialogue := false, dismissible := true, bottom_sheet := false,
	portrait: Texture2D = null, has_choices := false) -> VBoxContainer:
	close()
	dialog = dialogue
	panel_open = true
	stick.clear()
	clear_pressed()
	play.hide()
	overlay.show()
	var dim := ColorRect.new()
	dim.color = Color("#06121a24") if dialogue else Color("#07151ddc")
	fill(overlay, dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var card := PanelContainer.new()
	overlay.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.anchor_top = (.55 if has_choices else .63) if dialogue else .36 if bottom_sheet else 0.0
	card.anchor_bottom = 1.0
	card.anchor_left = .06 if dialogue else .12 if bottom_sheet else .04
	card.anchor_right = .94 if dialogue else .88 if bottom_sheet else .96
	card.offset_left = 0.0
	card.offset_right = 0.0
	card.offset_top = 12 if not dialogue and not bottom_sheet else 0
	card.offset_bottom = -8 if dialogue else -12
	card.add_theme_stylebox_override("panel", skin(Color("#0d1d24eb") if dialogue else Color("#11242af9"),
		Color("#c7a66ab0") if dialogue else Color("#a98b5490"), 11, 9 if dialogue else 12))
	var shell: Container = card
	var structure := VBoxContainer.new()
	structure.add_theme_constant_override("separation", 5 if dialogue else 7)
	structure.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	structure.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if dialogue and portrait:
		var split := HBoxContainer.new()
		split.add_theme_constant_override("separation", 11)
		split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.size_flags_vertical = Control.SIZE_EXPAND_FILL
		shell.add_child(split)
		var portrait_box := PanelContainer.new()
		portrait_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait_box.add_theme_stylebox_override("panel", skin(Color("#08141c"), Color("#c7a66ab8"), 7, 3))
		split.add_child(portrait_box)
		var avatar := TextureRect.new()
		avatar.texture = portrait
		avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		avatar.custom_minimum_size = Vector2(68, 68)
		avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait_box.add_child(avatar)
		split.add_child(structure)
	else:
		shell.add_child(structure)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	structure.add_child(header)
	if portrait and not dialogue:
		var avatar := TextureRect.new()
		avatar.texture = portrait
		avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		avatar.custom_minimum_size = Vector2(39,39)
		avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		header.add_child(avatar)
	var heading := text_label(title, 17 if dialogue else 22, GOLD)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	if dismissible:
		close_button = Button.new()
		close_button.text = "关闭"
		close_button.pressed.connect(func(): action.emit("close"))
		header.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	structure.add_child(scroll)
	var sheet := MarginContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Keep content clear of the overlaid vertical scrollbar on short landscape cards.
	sheet.add_theme_constant_override("margin_right", 14)
	sheet.add_theme_constant_override("margin_bottom", 4)
	scroll.add_child(sheet)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_child(body)
	footer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 9)
	structure.add_child(footer)
	footer.hide()
	return body

func paragraph(content: String, color := IVORY, host: Container = null) -> void:
	(body if host == null else host).add_child(text_label(content, 16, color))

func option(caption: String, on_press: Callable, disabled := false, host: Container = null) -> Button:
	var destination: Container = body if host == null else host
	var result := Button.new()
	result.text = caption
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.custom_minimum_size.y = (34 if dialog else 39) if destination == footer else 42
	result.disabled = disabled
	result.pressed.connect(on_press)
	if destination == footer:
		result.custom_minimum_size.x = 118
		footer.show()
	if destination.get_meta("title_actions", false) and destination.get_child_count() == 0:
		result.add_theme_stylebox_override("normal", skin(Color("#594629"), Color("#c69e60"), 8, 8))
		result.add_theme_stylebox_override("hover", skin(Color("#735b35"), Color("#dfba7c"), 8, 8))
	destination.add_child(result)
	return result

func illustration(art: Texture2D, height: float) -> void:
	var painting := TextureRect.new()
	painting.texture = art
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	painting.custom_minimum_size.y = height
	painting.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	body.add_child(painting)

func item_slot(grid: GridContainer, caption: String, art: Texture2D, open_item: Callable) -> void:
	var slot := Button.new()
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.custom_minimum_size.y = 75
	slot.tooltip_text = caption
	slot.pressed.connect(open_item)
	grid.add_child(slot)
	var stack := VBoxContainer.new()
	fill(slot, stack)
	stack.offset_top = 5
	stack.offset_bottom = -5
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = art
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size.y = 36
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stack.add_child(icon)
	var caption_label := text_label(caption, 14)
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(caption_label)
