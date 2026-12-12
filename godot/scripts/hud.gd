class_name GameHUD
extends CanvasLayer

signal action(name: String)
signal era_selected(era_id: String)

const FONT := preload("res://content/KiriakariUI.ttf")
const IVORY := Color("#f0e9d9")
const GOLD := Color("#cbb181")
const GOLD_BRIGHT := Color("#f1d5a0")
const SLATE_BG := Color("#0c1a23f0")
const SLATE_PANEL := Color("#0b1822f4")
const TITLE := preload("res://content/title.png")
const TITLE_MIKO := preload("res://content/title-miko.png")
const TITLE_LOGO := preload("res://content/title-logo.png")
const DEPARTURE_NEWS := preload("res://content/cg-departure-newspaper.png")
const TITLE_SILHOUETTE := preload("res://scripts/title_silhouette.gdshader")
const TITLE_CHILD_MIO := preload("res://content/title-cast-child-mio.png")
const TITLE_NAGI := preload("res://content/title-cast-nagi.png")
const TITLE_SHIORI := preload("res://content/title-cast-shiori.png")
const TITLE_ASUMI := preload("res://content/title-cast-asumi.png")
const TITLE_REN := preload("res://content/title-cast-ren.png")
const TITLE_RIKU := preload("res://content/title-cast-riku-viewfinder.png")
const TITLE_AOI := preload("res://content/title-cast-aoi-silhouette.png")
const TITLE_SOMA := preload("res://content/title-cast-soma.png")
const TITLE_SAYA := preload("res://content/title-cast-saya-seated.png")
const TITLE_SAYA_ECHO := preload("res://content/title-cast-saya-echo-seated.png")
const TITLE_CAST: Array[Texture2D] = [
	TITLE_NAGI,
	TITLE_RIKU,
	TITLE_CHILD_MIO,
	TITLE_SHIORI,
	TITLE_ASUMI,
	TITLE_AOI,
	TITLE_SOMA,
	TITLE_REN,
	TITLE_SAYA,
]
const TITLE_CAST_ECHOES: Dictionary[Texture2D, Texture2D] = {
	TITLE_CHILD_MIO: preload("res://content/title-cast-child-mio-echo.png"),
	TITLE_RIKU: preload("res://content/title-cast-riku-viewfinder-echo-soft-light.png"),
	TITLE_AOI: preload("res://content/title-cast-aoi-silhouette-echo-soft-light.png"),
	TITLE_SOMA: preload("res://content/title-cast-soma-echo-soft-light.png"),
}
const UI_PANEL := preload("res://content/pl-ui-panel.png")
const UI_BTN_SLATE := preload("res://content/pl-ui-btn-slate.png")
const UI_BTN_AMBER := preload("res://content/pl-ui-btn-amber.png")
const UI_PLAQUE := preload("res://content/pl-ui-plaque.png")
const UI_SLOT := preload("res://content/pl-ui-slot.png")
const UI_ORB_INSPECT := preload("res://content/pl-ui-orb-inspect.png")
const UI_ORB_IDLE := preload("res://content/pl-ui-orb-idle.png")
const UI_ORB_PRESENT := preload("res://content/pl-ui-orb-present.png")
const UI_ORB_ECHO := preload("res://content/pl-ui-orb-echo.png")
const SMOKED_BRONZE := preload("res://content/ui-smoked-bronze.webp")
const GRID_GAP := 8.0
const GRID_DOCK_HEIGHT := 126.0
const GRID_SIDE_MIN := 208.0
const TOUCH_BUTTON_HEIGHT := 68.0
const TOUCH_FONT_SIZE := 22
const READ_TAP_SLOP := 12
const NO_READING_POINTER := -2

class InkSurface extends StyleBox:
	const PAPER := preload("res://content/ui-ink-washi.webp")
	var edge := Color("#b3a38570")

	func _draw(canvas: RID, rect: Rect2) -> void:
		if not rect.has_area():
			return
		var paper_size := PAPER.get_size()
		var scale_factor := maxf(rect.size.x / paper_size.x, rect.size.y / paper_size.y)
		var crop := rect.size / scale_factor
		# Keep the grain square and the painted ridge in frame on both tall and wide panels.
		var origin := (paper_size - crop) * Vector2(.76, .59)
		RenderingServer.canvas_item_add_texture_rect_region(canvas, rect, PAPER.get_rid(), Rect2(origin, crop), Color("#edf1ee"))
		RenderingServer.canvas_item_add_rect(canvas, Rect2(rect.position, Vector2(rect.size.x, 1)), edge)

class WatchSeal extends Control:
	func _draw() -> void:
		var cx := size.x * .5
		var cy := size.y * .5
		var center := Vector2(cx,cy)
		draw_circle(center, 8, Color("#ba995f"), false, 1, true)
		draw_polyline(PackedVector2Array([center+Vector2(-3,2),center,center+Vector2(0,-5)]),Color("#f9dda0"),1.3,true)
		draw_circle(center,1.2,Color("#f9dda0"))

var root := Control.new()
var scene_frame := Control.new()
var scene_texture := TextureRect.new()
var scene_rect := Rect2()
var dock_rect := Rect2()
var side_rect := Rect2()
var side_panel := Panel.new()
var area_plate: PanelContainer
var utility_buttons: Array[Button] = []
var fog_plate: PanelContainer
var fog_label: Label
var gameplay_active := false
var closeup_picture: TextureRect
var closeup_controls: Control
var closeup_side: Control
var choice_panel: PanelContainer
var choice_box: VBoxContainer
var play := Control.new()
var overlay := Control.new()
var stick := ThumbStick.new()
var area: Label
var location_title: Label
var actor_label: Label
var party_strip := VBoxContainer.new()
var era_bar: PanelContainer
var era_row: HFlowContainer
var era_scroll := ScrollContainer.new()
var hint: Label
var hint_plate: PanelContainer
var dock_text_box: VBoxContainer
var dock_status: Label
var dock_status_scroll := ScrollContainer.new()
var play_dock: Panel
var toast: Label
var toast_plate: Panel
var toast_scroll := ScrollContainer.new()
var phase: Button
var inspect: Button
var toast_timer := Timer.new()
var save_failed := false
var notice_message := ""
var body: Container
var title_cast_frames: Array[Texture2D] = []
var title_cast_index := -1
var footer: BoxContainer
var close_button: Button
var dialog_card: Control
var dialog_scroll: ScrollContainer
var desktop_mode := false
var linear_mode := false
var key_badges: Array[Control] = []
var phase_badge: PanelContainer
var inspect_badge: PanelContainer
var bag_badge: PanelContainer
var journal_badge: PanelContainer
var touch_actions := {}
var pressed := {}
var reading_pointer := NO_READING_POINTER
var reading_origin := Vector2.ZERO
var dialog := false
var cinematic_dialog := false
var panel_open := false
var on_back := Callable()
var opening: OpeningVeil
var overlay_tween: Tween
var reduced_motion := false
var typing := false
var type_label: Label = null
var type_full := ""
var type_pos := 0
var type_timer := 0.0
var lantern_resonance := false

static func is_desktop_platform() -> bool:
	if OS.has_feature("web"):
		return not OS.has_feature("web_android") and not OS.has_feature("web_ios") and not DisplayServer.is_touchscreen_available()
	return not OS.has_feature("android") and not OS.has_feature("ios") and not OS.has_feature("mobile")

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
	ui_font.variation_embolden = .05
	theme.default_font = ui_font
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", IVORY)
	theme.set_color("font_color", "Button", IVORY)
	theme.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_pressed_color", "Button", GOLD_BRIGHT)
	theme.set_color("font_disabled_color", "Button", Color("#8c9699b8"))
	theme.set_stylebox("normal", "Button", button_skin("normal"))
	theme.set_stylebox("hover", "Button", button_skin("hover"))
	theme.set_stylebox("pressed", "Button", button_skin("pressed"))
	theme.set_stylebox("disabled", "Button", button_skin("disabled"))
	theme.set_stylebox("focus", "Button", button_skin("focus"))
	var scroll_track := skin(Color("#ffffff08"), Color.TRANSPARENT, 2, 0, 0)
	scroll_track.set_content_margin(SIDE_LEFT, 3)
	scroll_track.set_content_margin(SIDE_RIGHT, 3)
	theme.set_stylebox("scroll", "VScrollBar", scroll_track)
	theme.set_stylebox("grabber", "VScrollBar", skin(Color("#8c9ca666"), Color.TRANSPARENT, 2, 0, 0))
	theme.set_stylebox("grabber_highlight", "VScrollBar", skin(GOLD, Color.TRANSPARENT, 2, 0, 0))
	theme.set_stylebox("grabber_pressed", "VScrollBar", skin(GOLD_BRIGHT, Color.TRANSPARENT, 2, 0, 0))
	root.theme = theme
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var grid_background := ColorRect.new()
	grid_background.color = Color("#0b1416")
	fill(root, grid_background)
	root.add_child(scene_frame)
	scene_frame.name = "GameFrame"
	scene_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_frame.clip_contents = true
	scene_texture.name = "GameSurface"
	scene_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene_texture.stretch_mode = TextureRect.STRETCH_SCALE
	scene_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fill(scene_frame, scene_texture)
	scene_frame.hide()
	fill(root, play)
	play.add_child(side_panel)
	side_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_panel.clip_contents = true
	side_panel.add_theme_stylebox_override("panel", ink_surface())

	# Date is an in-scene HUD; location and actions live in the side column.
	area_plate = PanelContainer.new()
	area_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_plate.add_theme_stylebox_override("panel", pill_skin(Color("#132321f5"), Color("#ac90618a"), 2, 10, 6))
	play.add_child(area_plate)
	area_plate.position = Vector2(14, 10)
	var area_row := HBoxContainer.new()
	area_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_row.add_theme_constant_override("separation", 8)
	area_plate.add_child(area_row)
	var seal := WatchSeal.new()
	seal.custom_minimum_size = Vector2(18, 18)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_row.add_child(seal)
	location_title = text_label("", 16, IVORY)
	location_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	location_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_panel.add_child(location_title)
	actor_label = text_label("", 13, GOLD_BRIGHT)
	actor_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_panel.add_child(actor_label)
	party_strip.name = "PartyStrip"
	party_strip.hide()
	side_panel.add_child(party_strip)
	party_strip.child_entered_tree.connect(func(_child: Node): update_dock_layout.call_deferred())
	party_strip.visibility_changed.connect(func(): update_dock_layout.call_deferred())
	area = text_label("", 13, GOLD_BRIGHT)
	area.autowrap_mode = TextServer.AUTOWRAP_OFF
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_row.add_child(area)
	set_location("雾灯车站")
	fog_plate = PanelContainer.new()
	fog_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_plate.add_theme_stylebox_override("panel", pill_skin(Color("#132321f5"), Color("#ac90618a"), 2, 12, 6))
	play.add_child(fog_plate)
	fog_label = text_label("", 16, GOLD_BRIGHT)
	fog_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	fog_plate.add_child(fog_label)
	fog_plate.hide()

	# The original journey's timeline is a side-column control.
	era_bar = PanelContainer.new()
	era_bar.add_theme_stylebox_override("panel", pill_skin(Color("#132321f5"), Color("#ac90618a"), 2, 5, 4))
	side_panel.add_child(era_bar)
	era_bar.position = Vector2(14, 48)
	era_row = HFlowContainer.new()
	era_row.add_theme_constant_override("h_separation", 4)
	era_row.add_theme_constant_override("v_separation", 4)
	era_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	era_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	era_bar.add_child(era_scroll)
	era_scroll.add_child(era_row)
	era_bar.hide()

	# Secondary utility actions.
	var bag_btn := button_on(side_panel, "背包", "bag", Vector2(64, 36), Vector2.ZERO, Control.PRESET_TOP_LEFT)
	var journal_btn := button_on(side_panel, "手记", "journal", Vector2(64, 36), Vector2.ZERO, Control.PRESET_TOP_LEFT)
	var saves_btn := button_on(side_panel, "存档", "saves", Vector2(64, 36), Vector2.ZERO, Control.PRESET_TOP_LEFT)
	utility_buttons.assign([bag_btn, journal_btn, saves_btn])
	var nav_row := skin(Color("#172a294d"), Color("#93ada36b"), 0, 4, 0)
	nav_row.border_width_bottom = 1
	nav_row.set_content_margin(SIDE_LEFT, 8)
	nav_row.set_content_margin(SIDE_RIGHT, 8)
	for top_btn in utility_buttons:
		top_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		top_btn.add_theme_font_size_override("font_size", 14)
		top_btn.add_theme_stylebox_override("normal", nav_row)
		top_btn.add_theme_stylebox_override("disabled", nav_row)
		top_btn.add_theme_color_override("font_disabled_color", Color("#a6b6b1"))
		top_btn.add_theme_stylebox_override("hover", button_skin("hover", false, 8, 4))
		top_btn.add_theme_stylebox_override("pressed", button_skin("pressed", false, 8, 4))
	bag_badge = add_key_badge(bag_btn, "B", Vector2(0, 6))
	journal_badge = add_key_badge(journal_btn, "J", Vector2(0, 6))

	# Permanent Split-Stage Bottom Narrative & Control Deck (strictly below the 73% pure game viewport!)
	play_dock = Panel.new()
	play_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_dock.add_theme_stylebox_override("panel", ink_surface())
	play.add_child(play_dock)
	play_dock.anchor_left = 0.0
	play_dock.anchor_right = 1.0
	play_dock.anchor_top = 0.0
	play_dock.anchor_bottom = 1.0
	play_dock.offset_left = 0.0
	play_dock.offset_right = 0.0
	play_dock.offset_top = 0.0
	play_dock.offset_bottom = 0.0

	# Bottom-left virtual stick neatly seated inside the dedicated bottom deck (hidden on PC desktop)
	play_dock.add_child(stick)
	stick.anchor_left = 0.0
	stick.anchor_right = 0.0
	stick.anchor_top = 0.5
	stick.anchor_bottom = 0.5
	stick.offset_left = 14
	stick.offset_right = 112
	stick.offset_top = -49
	stick.offset_bottom = 49

	# Dedicated status & focus narrative display inside the bottom deck
	dock_text_box = VBoxContainer.new()
	dock_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_text_box.add_theme_constant_override("separation", 6)
	play_dock.add_child(dock_text_box)
	dock_text_box.anchor_left = 0.0
	dock_text_box.anchor_right = 1.0
	dock_text_box.anchor_top = 0.0
	dock_text_box.anchor_bottom = 1.0
	dock_text_box.offset_left = 22
	dock_text_box.offset_right = -182
	dock_text_box.offset_top = 8
	dock_text_box.offset_bottom = -8

	hint_plate = PanelContainer.new()
	hint_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hint_plate.add_theme_stylebox_override("panel", pill_skin(Color("#c5b38e12"), Color("#c5b38e30"), 3, 10, 4))
	dock_text_box.add_child(hint_plate)
	hint_plate.hide()
	hint = text_label("", 14, GOLD_BRIGHT)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_plate.add_child(hint)

	dock_status = text_label("", 14, Color("#d7d1bd"))
	dock_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_status.custom_minimum_size.x = 1
	dock_status.add_theme_constant_override("line_spacing", 2)
	dock_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_text_box.add_child(dock_status)
	dock_status_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock_status_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_status_scroll.hide()
	dock_text_box.add_child(dock_status_scroll)

	# Primary actions in the dedicated reading deck.
	phase = button_on(play_dock, "引灯", "phase", Vector2(62, 62), Vector2(-162, -36), Control.PRESET_CENTER_RIGHT)
	inspect = button_on(play_dock, "调查", "inspect", Vector2(72, 72), Vector2(-88, -41), Control.PRESET_CENTER_RIGHT)
	for orb_btn: Button in [phase, inspect]:
		orb_btn.add_theme_constant_override("outline_size", 0)
	phase.add_theme_font_size_override("font_size", 14)
	inspect.add_theme_font_size_override("font_size", 16)
	phase_badge = add_key_badge(phase, "Q", Vector2(0, 8))
	inspect_badge = add_key_badge(inspect, "E", Vector2(0, 8))
	set_phase_visual(false, false)
	set_inspect_visual(false, "调查")

	# Non-blocking notification ribbon.
	toast_plate = Panel.new()
	toast_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_plate.clip_contents = true
	toast_plate.add_theme_stylebox_override("panel", pill_skin(Color("#162522f5"), Color("#b19a6c99"), 2, 14, 6))
	side_panel.add_child(toast_plate)
	toast_plate.hide()
	toast = text_label("", 13, GOLD_BRIGHT)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.clip_text = true
	toast.max_lines_visible = 5
	toast.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(toast_plate, toast_scroll)
	toast_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	toast_scroll.offset_left = 10
	toast_scroll.offset_right = -10
	toast_scroll.offset_top = 6
	toast_scroll.offset_bottom = -6
	toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toast.size_flags_vertical = Control.SIZE_EXPAND_FILL
	toast_scroll.add_child(toast)
	set_desktop_mode(is_desktop_platform())

	add_child(toast_timer)
	toast_timer.one_shot = true
	toast_timer.timeout.connect(func():
		notice_message = ""
		update_notice())
	fill(root, overlay)
	overlay.hide()
	root.resized.connect(update_dock_layout)
	update_dock_layout()

func add_key_badge(host: Control, key_text: String, shift := Vector2.ZERO) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", pill_skin(Color("#172726"), Color("#83998d77"), 2, 4, 0, 0))
	host.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	badge.offset_left = -12 + shift.x
	badge.offset_right = 12 + shift.x
	badge.offset_top = -14 + shift.y
	badge.offset_bottom = 4 + shift.y
	var lbl := Label.new()
	lbl.text = key_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", GOLD_BRIGHT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(lbl)
	key_badges.append(badge)
	return badge

func set_desktop_mode(enabled: bool) -> void:
	desktop_mode = enabled
	stick.visible = not enabled and not panel_open
	if is_instance_valid(dock_text_box):
		dock_text_box.offset_left = 22 if enabled else 124
		var status_parent: Control = dock_text_box if enabled else dock_status_scroll
		if dock_status.get_parent() != status_parent:
			dock_status.reparent(status_parent)
		dock_status_scroll.visible = not enabled
		dock_status_scroll.scroll_vertical = 0
		toast_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if enabled else ScrollContainer.SCROLL_MODE_AUTO
		toast_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE if enabled else Control.MOUSE_FILTER_STOP
		era_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if enabled else ScrollContainer.SCROLL_MODE_AUTO
	if enabled:
		stick.clear()
	for badge: Control in key_badges:
		if is_instance_valid(badge):
			badge.visible = enabled
	for badge: Control in [bag_badge, journal_badge]:
		if not is_instance_valid(badge): continue
		badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		badge.offset_left = -22
		badge.offset_right = -4
		badge.offset_top = -8
		badge.offset_bottom = 8
	update_dock_layout()

func set_linear_mode(enabled: bool) -> void:
	if linear_mode == enabled:
		return
	linear_mode = enabled
	phase.visible = not enabled
	update_dock_layout()

func bind_scene(texture: Texture2D) -> void:
	scene_texture.texture = texture

func set_gameplay_active(active: bool) -> void:
	gameplay_active = active
	scene_frame.visible = active
	update_dock_layout()

static func place_rect(control: Control, rect: Rect2) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size

func update_dock_layout() -> void:
	if not is_instance_valid(play_dock) or root.size.x <= 0 or root.size.y <= 0:
		return
	# The shell fits the safe rectangle. A 16:9 game frame never changes size
	# when switching between exploration, dialogue, choices or input modes.
	var gap := GRID_GAP
	var deck_height := clampf(root.size.y * (GRID_DOCK_HEIGHT / 600.0), 124.0, 178.0)
	var upper_height := maxf(1.0, root.size.y - deck_height - 3.0 * gap)
	var side_width := clampf(root.size.x * 0.20, GRID_SIDE_MIN, 300.0)
	var game_width := maxf(1.0, root.size.x - side_width - 3.0 * gap)
	var fitted_width := minf(game_width, upper_height * 16.0 / 9.0)
	var fitted_height := fitted_width * 9.0 / 16.0
	# Surplus width belongs to the side column rather than creating a dead gap.
	scene_rect = Rect2(Vector2(gap, gap + (upper_height - fitted_height) * 0.5), Vector2(fitted_width, fitted_height))
	side_rect = Rect2(Vector2(scene_rect.end.x + gap, gap), Vector2(root.size.x - scene_rect.end.x - 2.0 * gap, upper_height))
	dock_rect = Rect2(Vector2(gap, root.size.y - deck_height - gap), Vector2(root.size.x - 2.0 * gap, deck_height))
	place_rect(scene_frame, scene_rect)
	place_rect(side_panel, side_rect)
	place_rect(play_dock, dock_rect)
	place_rect(location_title, Rect2(14, 12, side_rect.size.x - 28, 32))
	place_rect(actor_label, Rect2(14, 46, side_rect.size.x - 28, 22))
	location_title.add_theme_font_size_override("font_size", 16 if desktop_mode else TOUCH_FONT_SIZE)
	location_title.max_lines_visible = -1 if desktop_mode else 2
	location_title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if desktop_mode else TextServer.OVERRUN_TRIM_ELLIPSIS
	actor_label.add_theme_font_size_override("font_size", 13 if desktop_mode else TOUCH_FONT_SIZE)
	area.add_theme_font_size_override("font_size", 13 if desktop_mode else TOUCH_FONT_SIZE)
	area_plate.reset_size()
	fog_label.add_theme_font_size_override("font_size", 16 if desktop_mode else TOUCH_FONT_SIZE)
	for i in utility_buttons.size():
		place_rect(utility_buttons[i], Rect2(12, 78 + i * 44, side_rect.size.x - 24, 38))
		utility_buttons[i].add_theme_font_size_override("font_size", 14 if desktop_mode else TOUCH_FONT_SIZE)
	place_rect(era_bar, Rect2(12, 214, side_rect.size.x - 24, 0))
	place_rect(party_strip, Rect2(14, 214, side_rect.size.x - 28, 56))
	var sidebar_bottom := 302.0
	if not desktop_mode:
		var heading_height := maxf(32.0, location_title.get_minimum_size().y)
		place_rect(location_title, Rect2(14, 12, side_rect.size.x - 28, heading_height))
		place_rect(actor_label, Rect2(14, 16 + heading_height, side_rect.size.x - 28, 30))
		var tools_top := 58.0 + heading_height
		var columns := 3 if side_rect.size.x >= 240.0 else 2
		var button_gap := 8.0 if side_rect.size.x >= 352.0 else 6.0
		var button_width := (side_rect.size.x - 24.0 - (columns - 1) * button_gap) / columns
		for i in utility_buttons.size():
			var width := side_rect.size.x - 24.0 if columns == 2 and i == 2 else button_width
			var button_row := floori(float(i) / columns)
			place_rect(utility_buttons[i], Rect2(12 + (i % columns) * (button_width + button_gap), tools_top + button_row * (TOUCH_BUTTON_HEIGHT + 8), width, TOUCH_BUTTON_HEIGHT))
		utility_buttons[2].text = ("重试" if columns == 3 and side_rect.size.x < 352.0 else "重试存档") if save_failed else "存档"
		var roster_top := utility_buttons[-1].get_rect().end.y + 14.0
		for label: Label in party_strip.find_children("*", "Label", true, false):
			label.size.x = side_rect.size.x - 28.0
			label.add_theme_font_size_override("font_size", TOUCH_FONT_SIZE)
		for face: TextureRect in party_strip.find_children("*", "TextureRect", true, false):
			face.custom_minimum_size = Vector2.ONE * minf(40.0, (side_rect.size.x - 40.0) / 5.0)
		place_rect(party_strip, Rect2(14, roster_top, side_rect.size.x - 28, 0))
		var era_height := minf(148.0, side_rect.size.y - roster_top - 84.0)
		place_rect(era_bar, Rect2(12, roster_top, side_rect.size.x - 24, era_height))
		sidebar_bottom = roster_top
		if party_strip.visible:
			sidebar_bottom += party_strip.get_combined_minimum_size().y + 12.0
		if era_bar.visible:
			sidebar_bottom += era_height + 12.0
	else:
		utility_buttons[2].text = "重试存档" if save_failed else "存档"
		for label: Label in party_strip.find_children("*", "Label", true, false):
			label.add_theme_font_size_override("font_size", 14 if label.text == "童年回忆" else 12)
		for face: TextureRect in party_strip.find_children("*", "TextureRect", true, false):
			face.custom_minimum_size = Vector2(26, 26)
	area_plate.position = scene_rect.position + Vector2(10, 10)
	if is_instance_valid(fog_plate):
		fog_plate.position = Vector2(scene_rect.end.x - fog_plate.size.x - 10.0, scene_rect.position.y + 10.0)
	stick.offset_left = 14
	stick.offset_right = 110
	stick.offset_top = -48
	stick.offset_bottom = 48
	stick.queue_redraw()
	dock_text_box.offset_left = 22 if desktop_mode else 124
	dock_text_box.offset_right = -118 if linear_mode else -190
	dock_text_box.offset_top = 10
	dock_text_box.offset_bottom = -10
	dock_text_box.add_theme_constant_override("separation", 6)
	hint_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.add_theme_font_size_override("font_size", 14 if desktop_mode else TOUCH_FONT_SIZE)
	dock_status.add_theme_font_size_override("font_size", 14 if desktop_mode else TOUCH_FONT_SIZE)
	dock_status.max_lines_visible = 3 if desktop_mode else -1
	dock_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if desktop_mode else TextServer.OVERRUN_NO_TRIMMING
	inspect.offset_left = -104
	inspect.offset_right = -16
	inspect.offset_top = -30 if desktop_mode else -TOUCH_BUTTON_HEIGHT / 2
	inspect.offset_bottom = 30 if desktop_mode else TOUCH_BUTTON_HEIGHT / 2
	inspect.add_theme_font_size_override("font_size", 16 if desktop_mode else TOUCH_FONT_SIZE)
	phase.offset_left = -180 if desktop_mode else -182
	phase.offset_right = -114
	phase.offset_top = -36 if desktop_mode else -TOUCH_BUTTON_HEIGHT / 2
	phase.offset_bottom = 26 if desktop_mode else TOUCH_BUTTON_HEIGHT / 2
	phase.add_theme_font_size_override("font_size", 14 if desktop_mode else TOUCH_FONT_SIZE)
	if is_instance_valid(toast_plate):
		var notice_height := minf(116.0, maxf(60.0, side_rect.size.y - 314.0))
		var notice_top := side_rect.size.y - notice_height - 12
		if not desktop_mode:
			notice_top = sidebar_bottom
			notice_height = maxf(44.0, side_rect.size.y - notice_top - 12.0)
		place_rect(toast_plate, Rect2(12, notice_top, side_rect.size.x - 24, notice_height))
		toast.add_theme_font_size_override("font_size", 13 if desktop_mode else TOUCH_FONT_SIZE)
		toast.clip_text = desktop_mode
		toast.max_lines_visible = 5 if desktop_mode else -1
		toast.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if desktop_mode else TextServer.OVERRUN_NO_TRIMMING
	if dialog and is_instance_valid(dialog_card):
		place_rect(dialog_card, dock_rect)
	if is_instance_valid(choice_panel):
		place_rect(choice_panel, side_rect)
	if is_instance_valid(closeup_picture):
		place_rect(closeup_picture, scene_rect)
	if is_instance_valid(closeup_controls):
		place_rect(closeup_controls, dock_rect)
	if is_instance_valid(closeup_side):
		place_rect(closeup_side, side_rect)

func set_location(place: String, full_label := "", actor_name := "") -> void:
	location_title.text = place
	actor_label.text = "角色 · " + actor_name if not actor_name.is_empty() else ""
	area.text = full_label.trim_prefix(place + " · ")
	area.visible = not area.text.is_empty() and area.text != place
	area_plate.visible = area.visible
	area_plate.reset_size()
	update_dock_layout()

func set_fog_timer(seconds: float) -> void:
	fog_plate.visible = seconds >= 0.0
	if seconds >= 0.0:
		fog_label.text = "%d 秒" % ceili(seconds)
		fog_label.add_theme_color_override("font_color", Color("#ff9780") if seconds <= 12.0 else GOLD_BRIGHT)
		fog_plate.reset_size()
		fog_plate.position = Vector2(scene_rect.end.x - fog_plate.size.x - 10.0, scene_rect.position.y + 10.0)

func set_hint(text: String) -> void:
	hint.text = text
	hint.tooltip_text = text if linear_mode else ""
	hint_plate.visible = not text.is_empty()

func set_dock_status(text: String) -> void:
	if is_instance_valid(dock_status):
		dock_status.text = text
		dock_status.tooltip_text = text if linear_mode else ""
		dock_status_scroll.scroll_vertical = 0

func set_phase_visual(lit: bool, is_echo: bool, era_id := "present") -> void:
	phase.disabled = false
	if is_echo:
		var short_lbl: String = StoryRules.ERA_INFO.get(era_id, {}).get("short", "回忆")
		phase.text = short_lbl
	else:
		phase.text = "引灯"
	var base := Color.WHITE if lit else Color(0.76, 0.80, 0.84, 0.82)
	phase.set_meta("base_modulate", base)
	phase.modulate = base
	phase.add_theme_stylebox_override("normal", button_skin("normal", is_echo, 4, 4))
	phase.add_theme_stylebox_override("hover", button_skin("hover", is_echo, 4, 4))
	phase.add_theme_stylebox_override("pressed", button_skin("pressed", is_echo, 4, 4))
	phase.add_theme_stylebox_override("disabled", button_skin("disabled", is_echo, 4, 4))

func set_era_bar(lit: bool, eras: Array[String], current_era: String) -> void:
	if not is_instance_valid(era_bar) or not is_instance_valid(era_row):
		return
	era_bar.visible = lit and eras.size() >= 2
	for child: Node in era_row.get_children():
		era_row.remove_child(child)
		child.queue_free()
	if not era_bar.visible:
		return
	for i: int in range(eras.size()):
		var eid: String = eras[i]
		var short_txt: String = StoryRules.ERA_INFO.get(eid, {}).get("short", eid)
		var btn := Button.new()
		btn.text = ("%d·%s" % [i + 1, short_txt]) if desktop_mode else short_txt
		btn.custom_minimum_size = Vector2(56, 26) if desktop_mode else Vector2(68, TOUCH_BUTTON_HEIGHT)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 12 if desktop_mode else TOUCH_FONT_SIZE)
		var is_cur := eid == current_era
		btn.add_theme_color_override("font_color", Color("#fff6de") if is_cur else Color("#c9d4dc"))
		btn.add_theme_stylebox_override("normal", button_skin("normal", is_cur, 8, 3))
		btn.add_theme_stylebox_override("hover", button_skin("hover", is_cur, 8, 3))
		btn.add_theme_stylebox_override("pressed", button_skin("pressed", is_cur, 8, 3))
		btn.pressed.connect(func(): era_selected.emit(eid))
		era_row.add_child(btn)
	update_dock_layout.call_deferred()

func set_inspect_visual(active: bool, label_text: String) -> void:
	inspect.text = label_text
	inspect.disabled = not active
	inspect.set_meta("base_modulate", Color.WHITE)
	inspect.modulate = Color.WHITE
	inspect.add_theme_color_override("font_color", GOLD_BRIGHT if active else Color("#87949b"))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		inspect.add_theme_stylebox_override(state, button_skin(state, active, 4, 4))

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

static func button_skin(state := "normal", accent := false, pad_x := 14, pad_y := 8) -> StyleBox:
	if accent and state in ["normal", "hover", "pressed"]:
		var bronze_tint := Color("#dacdbb")
		if state == "hover":
			bronze_tint = Color.WHITE
		elif state == "pressed":
			bronze_tint = Color("#ab9b87")
		return tex_skin(SMOKED_BRONZE, 3, pad_x, pad_y, bronze_tint)
	var background := Color("#213230")
	var edge := Color("#83998d77")
	match state:
		"hover":
			background = Color("#344740")
			edge = Color("#dbc18e")
		"pressed":
			background = Color("#534535")
			edge = GOLD
		"disabled":
			background = Color("#192725")
			edge = Color("#70837c48")
		"focus":
			background = Color.TRANSPARENT
			edge = GOLD_BRIGHT
	var box := skin(background, edge, 2, pad_y, 2 if state == "focus" else 1)
	box.set_content_margin(SIDE_LEFT, pad_x)
	box.set_content_margin(SIDE_RIGHT, pad_x)
	return box

static func tex_skin(tex: Texture2D, margin: int, pad_x: int, pad_y: int,
	tint_col := Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.modulate_color = tint_col
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_texture_margin(side, margin)
	box.set_content_margin(SIDE_LEFT, pad_x)
	box.set_content_margin(SIDE_RIGHT, pad_x)
	box.set_content_margin(SIDE_TOP, pad_y)
	box.set_content_margin(SIDE_BOTTOM, pad_y)
	return box

static func orb_skin(tex: Texture2D, tint_col := Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.modulate_color = tint_col
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, 4)
	return box

static func skin(background: Color, edge: Color, radius: int, padding: int,
	border := 1, shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	if shadow > 0:
		box.shadow_color = Color("#03090e94")
		box.shadow_size = shadow
		box.shadow_offset = Vector2(0, 2)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	return box

static func pill_skin(background: Color, edge: Color, radius: int, pad_x: int, pad_y: int, shadow := 4) -> StyleBoxFlat:
	var box := skin(background, edge, radius, pad_y, 1, shadow)
	box.set_content_margin(SIDE_LEFT, pad_x)
	box.set_content_margin(SIDE_RIGHT, pad_x)
	return box

static func round_skin(background: Color, edge: Color, radius: int, border := 1, shadow := 4) -> StyleBoxFlat:
	return skin(background, edge, radius, 6, border, shadow)

static func ink_surface(pad_x := 0, pad_y := 0) -> InkSurface:
	var box := InkSurface.new()
	box.set_content_margin(SIDE_LEFT, pad_x)
	box.set_content_margin(SIDE_RIGHT, pad_x)
	box.set_content_margin(SIDE_TOP, pad_y)
	box.set_content_margin(SIDE_BOTTOM, pad_y)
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
	reading_pointer = NO_READING_POINTER
	for button: Button in pressed.values():
		set_touch_highlight(button, false)
	pressed.clear()

func reading_right_margin(normal: float) -> float:
	if desktop_mode:
		return normal
	# Leave the exploration actions' touch targets idle throughout reading.
	var leftmost := inspect if linear_mode else phase
	return -leftmost.offset_left + 20.0

func dialogue_read_input(event: InputEvent, surface: Control) -> void:
	var pointer := -1 # Physical mouse; touch indices start at zero.
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		pointer = event.index
	elif not event is InputEventMouse or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if pointer == reading_pointer and reading_origin.distance_to(event.position) > READ_TAP_SLOP:
			reading_pointer = NO_READING_POINTER
		return
	if not event is InputEventScreenTouch and not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		if reading_pointer == NO_READING_POINTER:
			reading_pointer = pointer
			reading_origin = event.position
	elif reading_pointer == pointer:
		reading_pointer = NO_READING_POINTER
		if not event.canceled and Rect2(Vector2.ZERO, surface.size).has_point(event.position) \
				and reading_origin.distance_to(event.position) <= READ_TAP_SLOP:
			surface.accept_event()
			action.emit("advance")

func _input(event: InputEvent) -> void:
	if panel_open or not play.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for button: Button in touch_actions:
				if button.is_visible_in_tree() and button.get_global_rect().has_point(event.position) and not button.disabled:
					pressed[event.index] = button
					set_touch_highlight(button, true)
					get_viewport().set_input_as_handled()
					return
		elif pressed.has(event.index):
			var button: Button = pressed[event.index]
			pressed.erase(event.index)
			set_touch_highlight(button, false)
			get_viewport().set_input_as_handled()
			if not event.canceled and button.is_visible_in_tree() and button.get_global_rect().has_point(event.position) and not button.disabled:
				action.emit(touch_actions[button])
	elif event is InputEventScreenDrag and pressed.has(event.index):
		var button: Button = pressed[event.index]
		set_touch_highlight(button, button.get_global_rect().has_point(event.position) and not button.disabled)
		get_viewport().set_input_as_handled()

func show_notice(message: String, duration := 3.8) -> void:
	notice_message = message
	update_notice()
	toast_timer.stop()
	if not message.is_empty():
		toast_timer.start(duration)

func update_notice() -> void:
	toast.text = ("存档失败 · 进度未保存" + ("\n" if not notice_message.is_empty() else "")) if save_failed else ""
	toast.text += notice_message
	toast_scroll.scroll_vertical = 0
	toast.tooltip_text = toast.text
	toast_plate.visible = not toast.text.is_empty()
	if toast_plate.visible:
		update_dock_layout()

func set_save_failed(active: bool, recovered := true) -> void:
	if save_failed == active: return
	save_failed = active
	utility_buttons[2].text = "重试存档" if active else "存档"
	toast.add_theme_color_override("font_color", Color("#ffb98c") if active else GOLD_BRIGHT)
	if active:
		update_notice()
	else:
		show_notice("进度已保存。" if recovered else "")

func fade_in_overlay(duration := 0.32) -> void:
	if DisplayServer.get_name() == "headless" or duration <= 0.0:
		overlay.modulate.a = 1.0
		return
	if overlay_tween and overlay_tween.is_valid():
		overlay_tween.kill()
	overlay.modulate.a = 0.0
	overlay_tween = create_tween()
	overlay_tween.tween_property(overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func fade_out_overlay(duration := 0.28, after := Callable()) -> void:
	if DisplayServer.get_name() == "headless" or duration <= 0.0:
		close()
		if after.is_valid():
			after.call()
		return
	if overlay_tween and overlay_tween.is_valid():
		overlay_tween.kill()
	overlay_tween = create_tween()
	overlay_tween.tween_property(overlay, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	overlay_tween.tween_callback(func():
		close()
		if after.is_valid():
			after.call())

func _process(delta: float) -> void:
	if typing and is_instance_valid(type_label):
		type_timer -= delta
		while typing and type_timer <= 0.0:
			type_pos += 1
			if type_pos >= type_full.length():
				finish_typing()
			else:
				type_label.visible_characters = type_pos
				var ch := type_full.substr(type_pos - 1, 1)
				if ch in ["。", "！", "？", "…", "\n"]:
					type_timer += 0.14
				elif ch in ["，", "、", "：", "；", "—"]:
					type_timer += 0.07
				else:
					type_timer += 0.024
	if lantern_resonance and is_instance_valid(phase) and not phase.disabled and not reduced_motion:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0065)
		phase.modulate = Color(1.0 + 0.24 * pulse, 1.0 + 0.18 * pulse, 0.96 + 0.14 * pulse, 1.0)

func finish_typing() -> void:
	typing = false
	if is_instance_valid(type_label):
		type_label.visible_characters = -1
	type_label = null
	type_full = ""
	type_pos = 0

func set_lantern_resonance(active: bool) -> void:
	lantern_resonance = active
	if not active and is_instance_valid(phase):
		phase.modulate = phase.get_meta("base_modulate", Color.WHITE)

func close() -> void:
	finish_typing()
	if overlay_tween and overlay_tween.is_valid():
		overlay_tween.kill()
	overlay.modulate.a = 1.0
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
	for button in utility_buttons:
		button.disabled = false
	dialog = false
	cinematic_dialog = false
	on_back = Callable()
	footer = null
	dialog_card = null
	dialog_scroll = null
	closeup_picture = null
	closeup_controls = null
	closeup_side = null
	choice_panel = null
	choice_box = null
	play.show()
	play_dock.show()
	stick.visible = not desktop_mode

func title_screen(true_ending_unlocked: bool, saya_fate_revealed: bool, scope := "") -> void:
	close()
	play.hide()
	panel_open = true
	overlay.show()
	var painting := TextureRect.new()
	painting.name = "TitleBackground"
	painting.texture = TITLE_MIKO if true_ending_unlocked else TITLE
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	painting.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fill(overlay, painting)

	title_cast_frames.assign(TITLE_CAST)
	if true_ending_unlocked:
		for i in title_cast_frames.size():
			var frame := title_cast_frames[i]
			title_cast_frames[i] = TITLE_CAST_ECHOES.get(frame, frame)
		if saya_fate_revealed:
			title_cast_frames[title_cast_frames.find(TITLE_SAYA)] = TITLE_SAYA_ECHO
	var cast_count := title_cast_frames.size()
	if cast_count <= 1:
		title_cast_index = 0
	else:
		var next_index := randi() % cast_count
		if next_index == title_cast_index:
			next_index = (title_cast_index + 1 + (randi() % (cast_count - 1))) % cast_count
		title_cast_index = next_index
	var silhouette := ShaderMaterial.new()
	silhouette.shader = TITLE_SILHOUETTE
	var figure := TextureRect.new()
	figure.name = "TitleSilhouette"
	figure.texture = title_cast_frames[title_cast_index]
	var character := TITLE_CAST[title_cast_index]
	var cropped_at_left := character in [TITLE_NAGI, TITLE_ASUMI, TITLE_SOMA, TITLE_AOI]
	silhouette.set_shader_parameter("child_mio_grade", figure.texture == TITLE_CHILD_MIO)
	silhouette.set_shader_parameter("right_edge_fade", .11 if character == TITLE_SOMA else 0.0)
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT if cropped_at_left else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	figure.material = silhouette
	figure.self_modulate.a = .96
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(figure)
	figure.anchor_left = 0.0 if cropped_at_left else -.02
	figure.anchor_right = .40
	figure.anchor_top = .023
	figure.anchor_bottom = 1.01
	if character == TITLE_SHIORI:
		figure.anchor_right = .375
		figure.anchor_bottom = .97

	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0, .7, .85, 1])
	gradient.colors = PackedColorArray([Color("#050a1233"), Color("#050a1210"),
		Color("#050a12a8"), Color("#050a12fa")])
	var texture := GradientTexture2D.new()
	texture.height = 256
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill(overlay, shade)

	var accent := Color("#efd0ba") if true_ending_unlocked else GOLD_BRIGHT
	var logo := TextureRect.new()
	logo.name = "TitleLogo"
	logo.texture = TITLE_LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(logo)
	logo.anchor_left = .325
	logo.anchor_right = .565
	logo.anchor_top = .08
	logo.anchor_bottom = .77

	var menu_bar := Panel.new()
	var menu_height := 62 if desktop_mode else 88
	var menu_ink := ink_surface()
	menu_ink.edge = Color(accent, .54)
	menu_bar.add_theme_stylebox_override("panel", menu_ink)
	menu_bar.self_modulate.a = .92
	overlay.add_child(menu_bar)
	menu_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	menu_bar.offset_top = -menu_height
	menu_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body = HBoxContainer.new()
	overlay.add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	body.offset_top = -menu_height + 5
	body.offset_bottom = -9
	body.offset_left = 18
	body.offset_right = -18
	(body as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 6)
	body.set_meta("title_actions", true)
	var scope_label := text_label(scope, 16, IVORY)
	scope_label.name = "TitleScope"
	scope_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scope_label.add_theme_color_override("font_shadow_color", Color("#050a12"))
	scope_label.add_theme_constant_override("shadow_offset_x", 1)
	scope_label.add_theme_constant_override("shadow_offset_y", 2)
	scope_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(scope_label)
	scope_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	scope_label.offset_top = -menu_height - 36
	scope_label.offset_bottom = -menu_height - 8

func show_departure_news(advance: Callable) -> void:
	show_closeup(DEPARTURE_NEWS, advance, "", "", false)
	if not reduced_motion:
		fade_in_overlay(0.45)

func show_dialogue_still(art: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = "DialogueStill"
	picture.texture = art
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(picture)
	closeup_picture = picture
	place_rect(picture, scene_rect)
	return picture

func show_closeup(art: Texture2D, advance: Callable, title := "", description := "", use_grid := true) -> TextureRect:
	var stage := ending_stage()
	var picture := TextureRect.new()
	picture.name = "InvestigationCloseup" if title.is_empty() else "StoryCG"
	picture.texture = art
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fill(stage, picture)
	if gameplay_active and use_grid:
		stage.color = Color("#0b1416")
		closeup_picture = picture
		place_rect(picture, scene_rect)
		# A modal CG occupies the same cells as gameplay. Keep the picture free
		# of HUD badges and do not expose exploration actions while it is open.
		var side := Panel.new()
		side.name = "CGSide"
		side.add_theme_stylebox_override("panel", ink_surface())
		stage.add_child(side)
		closeup_side = side
		place_rect(side, side_rect)
		var info := VBoxContainer.new()
		fill(side, info)
		info.offset_left = 14
		info.offset_right = -14
		info.offset_top = 16
		info.offset_bottom = -16
		info.add_theme_constant_override("separation", 10)
		info.add_child(text_label("当前位置", 14, GOLD_BRIGHT))
		info.add_child(text_label(location_title.text, 18))
		if not actor_label.text.is_empty():
			info.add_child(text_label(actor_label.text, 13, GOLD))
		var deck := Panel.new()
		deck.name = "CGDeck"
		deck.add_theme_stylebox_override("panel", ink_surface())
		stage.add_child(deck)
		closeup_controls = deck
		place_rect(deck, dock_rect)
		var row := HBoxContainer.new()
		fill(deck, row)
		row.offset_left = 22
		row.offset_right = -reading_right_margin(16)
		row.offset_top = 10
		row.offset_bottom = -10
		row.add_theme_constant_override("separation", 16)
		var caption := VBoxContainer.new()
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(caption)
		caption.add_child(text_label(title if not title.is_empty() else "剧情插画", 16 if desktop_mode else 20, GOLD_BRIGHT))
		if not description.is_empty():
			caption.add_child(text_label(description, 15 if desktop_mode else TOUCH_FONT_SIZE))
		var actions := VBoxContainer.new()
		actions.alignment = BoxContainer.ALIGNMENT_CENTER
		actions.add_theme_constant_override("separation", 4)
		row.add_child(actions)
		var next := option("继续", advance, false, actions)
		next.name = "CGContinue"
		next.custom_minimum_size = Vector2(104, 44 if desktop_mode else TOUCH_BUTTON_HEIGHT)
		next.alignment = HORIZONTAL_ALIGNMENT_CENTER
		next.mouse_filter = Control.MOUSE_FILTER_STOP
		next.add_theme_stylebox_override("normal", button_skin("normal", true))
		next.grab_focus()
		if desktop_mode:
			var key_tip := text_label("按 E / 空格", 11, GOLD)
			key_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			actions.add_child(key_tip)
	else:
		picture.offset_bottom = -57 if desktop_mode else -92
		ending_continue(stage, advance)
	return picture

func ending_continue(stage: Control, advance: Callable) -> void:
	var controls := HBoxContainer.new()
	stage.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_top = -54 if desktop_mode else -(TOUCH_BUTTON_HEIGHT + 14.0)
	controls.offset_bottom = -14
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	var next := option("继续", advance, false, controls)
	next.custom_minimum_size.x = 100
	next.autowrap_mode = TextServer.AUTOWRAP_OFF
	next.alignment = HORIZONTAL_ALIGNMENT_CENTER
	next.grab_focus()

func show_normal_end_card(title: String) -> Control:
	var stage := ending_stage()
	var center := CenterContainer.new()
	stage.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 9)
	center.add_child(lines)
	for label in [text_label("End Normal", 19, GOLD), text_label(title, 36)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		lines.add_child(label)
	if not reduced_motion:
		fade_in_overlay(0.65)
	return stage

func ending_stage() -> ColorRect:
	close()
	panel_open = true
	play.hide()
	overlay.show()
	var stage := ColorRect.new()
	stage.color = Color("#080a0d")
	fill(overlay, stage)
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	return stage

func play_opening() -> void:
	if DisplayServer.get_name() == "headless":
		return
	opening = OpeningVeil.new()
	fill(root, opening)
	opening.mouse_filter = Control.MOUSE_FILTER_STOP
	opening.z_index = 10

func panel(title: String, dialogue := false, dismissible := true, bottom_sheet := false,
		portrait: Texture2D = null, has_choices := false, cinematic := false, investigation := false) -> VBoxContainer:
	close()
	dialog = dialogue
	cinematic_dialog = dialogue and cinematic
	panel_open = true
	stick.clear()
	clear_pressed()
	play.visible = (dialogue or investigation) and gameplay_active
	if dialogue or investigation:
		for button in utility_buttons:
			button.disabled = true
		play_dock.hide()
		stick.hide()
	overlay.show()
	var dim := ColorRect.new()
	dim.color = Color.TRANSPARENT if dialogue else (Color("#071012ba") if investigation and gameplay_active else Color("#0b1416"))
	fill(overlay, dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP

	var card := Control.new()
	dialog_card = card
	overlay.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if dialogue:
		place_rect(card, dock_rect)
	elif investigation:
		card.anchor_left = .15
		card.anchor_right = .85
		card.anchor_top = .045
		card.anchor_bottom = .955
	else:
		card.anchor_top = .28 if bottom_sheet and not gameplay_active else 0.0
		card.anchor_bottom = 1.0
		card.anchor_left = .08 if bottom_sheet and not gameplay_active else .04
		card.anchor_right = .92 if bottom_sheet and not gameplay_active else .96
		card.offset_left = 0.0
		card.offset_right = 0.0
		card.offset_top = 10 if not bottom_sheet or gameplay_active else 0
		card.offset_bottom = -10

	var bg := PanelContainer.new()
	var padding := ink_surface(22, 10) if dialogue else ink_surface(20, 20)
	if dialogue and not has_choices:
		padding.set_content_margin(SIDE_RIGHT, reading_right_margin(22))
	bg.add_theme_stylebox_override("panel", padding)
	fill(card, bg)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP

	var structure := VBoxContainer.new()
	structure.add_theme_constant_override("separation", 3 if dialogue else 8)
	structure.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	structure.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var split: HBoxContainer = null
	if dialogue:
		split = HBoxContainer.new()
		split.add_theme_constant_override("separation", 14)
		split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bg.add_child(split)
		if not has_choices:
			var read_area: Control = bg if desktop_mode else split
			read_area.gui_input.connect(dialogue_read_input.bind(read_area))
		if portrait:
			var portrait_box := PanelContainer.new()
			portrait_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			portrait_box.add_theme_stylebox_override("panel", skin(Color("#192b28"), Color("#c7a46e99"), 1, 3, 1))
			split.add_child(portrait_box)
			var avatar := TextureRect.new()
			avatar.texture = portrait
			avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			avatar.custom_minimum_size = Vector2(80, 80)
			avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			portrait_box.add_child(avatar)
		split.add_child(structure)
	else:
		bg.add_child(structure)

	if not dialogue or not title.is_empty():
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 8 if dialogue else 10)
		structure.add_child(header)
		if dialogue:
			var marker := ColorRect.new()
			marker.color = GOLD_BRIGHT
			marker.custom_minimum_size = Vector2(2, 13)
			marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			header.add_child(marker)
		elif portrait:
			var avatar := TextureRect.new()
			avatar.texture = portrait
			avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			avatar.custom_minimum_size = Vector2(44, 44)
			avatar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			header.add_child(avatar)
		var heading_size := (15 if desktop_mode else 20) if dialogue else 22
		var heading := text_label(title, heading_size, GOLD_BRIGHT)
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(heading)
		if dismissible:
			close_button = Button.new()
			close_button.text = "关闭"
			close_button.custom_minimum_size = Vector2(64, 32) if desktop_mode else Vector2(88, TOUCH_BUTTON_HEIGHT)
			close_button.add_theme_font_size_override("font_size", 15 if desktop_mode else TOUCH_FONT_SIZE)
			close_button.pressed.connect(func(): action.emit("close"))
			header.add_child(close_button)

		var divider := ColorRect.new()
		divider.color = Color("#ba9e6a63")
		divider.custom_minimum_size.y = 1
		structure.add_child(divider)

	var scroll := ScrollContainer.new()
	dialog_scroll = scroll
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = READ_TAP_SLOP
	if dialogue and not has_choices:
		scroll.scroll_started.connect(func(): reading_pointer = NO_READING_POINTER)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	structure.add_child(scroll)
	var sheet := MarginContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sheet.add_theme_constant_override("margin_top", 2)
	sheet.add_theme_constant_override("margin_right", 8)
	sheet.add_theme_constant_override("margin_bottom", 2)
	scroll.add_child(sheet)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 5 if dialogue else 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sheet.add_child(body)
	if dialogue and not has_choices:
		var side_footer := VBoxContainer.new()
		side_footer.alignment = BoxContainer.ALIGNMENT_CENTER
		side_footer.add_theme_constant_override("separation", 4)
		side_footer.custom_minimum_size.x = 90
		split.add_child(side_footer)
		footer = side_footer
	else:
		var bottom_footer := HBoxContainer.new()
		bottom_footer.alignment = BoxContainer.ALIGNMENT_END
		bottom_footer.add_theme_constant_override("separation", 10)
		structure.add_child(bottom_footer)
		footer = bottom_footer
	footer.hide()
	if dialogue and has_choices:
		choice_panel = PanelContainer.new()
		choice_panel.add_theme_stylebox_override("panel", ink_surface(12, 12))
		overlay.add_child(choice_panel)
		place_rect(choice_panel, side_rect)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 10)
		choice_panel.add_child(column)
		column.add_child(text_label("选择", 16, GOLD_BRIGHT))
		var choices_scroll := ScrollContainer.new()
		choices_scroll.follow_focus = true
		choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		choices_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(choices_scroll)
		choice_box = VBoxContainer.new()
		choice_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice_box.add_theme_constant_override("separation", 8)
		choices_scroll.add_child(choice_box)
	return body as VBoxContainer

func scroll_dialogue_forward() -> bool:
	var bar := dialog_scroll.get_v_scroll_bar()
	if bar.value >= bar.max_value - bar.page - 1.0:
		return false
	bar.value += maxf(16.0, bar.page - 22.0)
	return true

func paragraph(content: String, color := IVORY, host: Container = null) -> void:
	var lbl := text_label(content, 16 if desktop_mode else TOUCH_FONT_SIZE, color)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.custom_minimum_size.x = 1
	lbl.add_theme_constant_override("line_spacing", 4)
	(body if host == null else host).add_child(lbl)
	if dialog and host == null and not reduced_motion and DisplayServer.get_name() != "headless" and content.length() > 1:
		lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		type_label = lbl
		type_full = content
		type_pos = 1
		type_timer = 0.024
		typing = true
		lbl.visible_characters = 1

func option(caption: String, on_press: Callable, disabled := false, host: Container = null) -> Button:
	var destination: Container = body if host == null else host
	var result := Button.new()
	result.text = caption
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if dialog:
		result.add_theme_font_size_override("font_size", 13)
	result.custom_minimum_size.y = (30 if dialog else 36) if destination == footer else (30 if dialog else 40)
	if destination == choice_box:
		result.custom_minimum_size.y = 42
		result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not desktop_mode:
		result.custom_minimum_size.y = maxf(result.custom_minimum_size.y, TOUCH_BUTTON_HEIGHT)
		result.add_theme_font_size_override("font_size", TOUCH_FONT_SIZE)
	if not dialog and not destination.get_meta("title_actions", false) and destination != footer:
		result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	result.disabled = disabled
	result.pressed.connect(on_press)
	if destination != footer and not destination.get_meta("title_actions", false):
		result.mouse_filter = Control.MOUSE_FILTER_PASS
	if destination == footer:
		result.custom_minimum_size.x = 88 if dialog else (110 if desktop_mode else 140)
		footer.show()
		if caption in ["继续", "确认", "使用"]:
			var py := 4 if dialog else 7
			result.add_theme_stylebox_override("normal", button_skin("normal", true, 12, py))
			result.add_theme_stylebox_override("hover", button_skin("hover", true, 12, py))
			result.add_theme_stylebox_override("pressed", button_skin("pressed", true, 12, py))
		destination.add_child(result)
		if dialog and desktop_mode and caption == "继续":
			var key_tip := text_label("按 E / 空格", 11, Color("#edd7ac"))
			key_tip.autowrap_mode = TextServer.AUTOWRAP_OFF
			key_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			key_tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			footer.add_child(key_tip)
		return result
	if destination.get_meta("title_actions", false):
		result.add_theme_font_size_override("font_size", 16 if desktop_mode else 22)
		var selected := StyleBoxFlat.new()
		selected.bg_color = Color("#8f704b30")
		selected.border_color = GOLD
		selected.border_width_bottom = 2
		result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		result.add_theme_stylebox_override("normal", selected if destination.get_child_count() == 0 else StyleBoxEmpty.new())
		result.add_theme_stylebox_override("hover", selected)
		result.add_theme_stylebox_override("pressed", selected)
		result.add_theme_stylebox_override("focus", selected)
		result.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	destination.add_child(result)
	return result

func size_menu_for_touch() -> void:
	if desktop_mode: return
	for label: Label in body.find_children("*", "Label", true, false):
		label.add_theme_font_size_override("font_size", TOUCH_FONT_SIZE)
	for button: Button in overlay.find_children("*", "Button", true, false):
		button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, TOUCH_BUTTON_HEIGHT)
		button.add_theme_font_size_override("font_size", TOUCH_FONT_SIZE)
		if button.get_parent() == footer:
			button.autowrap_mode = TextServer.AUTOWRAP_OFF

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
	slot.custom_minimum_size.y = 78
	slot.tooltip_text = caption
	slot.add_theme_stylebox_override("normal", button_skin("normal", false, 6, 6))
	slot.add_theme_stylebox_override("hover", button_skin("hover", false, 6, 6))
	slot.add_theme_stylebox_override("pressed", button_skin("pressed", false, 6, 6))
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
