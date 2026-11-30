class_name ClockDial
extends Button

const HOURS := [12, 3, 6, 9]
var caption: String
var label: Label
var target_turn := 0
var animation: Tween
var highlighted := false
var turn := 0.0:
	set(value):
		turn = value
		queue_redraw()

func _ready() -> void:
	custom_minimum_size.y = 145
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label = GameHUD.text_label("", 13, GameHUD.IVORY)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -32
	label.offset_bottom = -9
	update_value(0, false, false)

func update_value(value: int, active: bool, animate: bool) -> void:
	if animation and animation.is_valid():
		animation.kill()
	highlighted = active
	label.text = "%s · %d 点" % [caption, HOURS[value]]
	tooltip_text = label.text
	if animate:
		target_turn += posmod(value - target_turn, 4)
		animation = create_tween()
		animation.tween_property(self, "turn", float(target_turn), .23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		target_turn = value
		turn = value
	queue_redraw()

func clear_highlight() -> void:
	highlighted = false
	queue_redraw()

func _draw() -> void:
	var center := Vector2(size.x * .5, 59)
	var radius := clampf(size.x * .36, 22.0, 42.0)
	var brass := Color("#dfb66d") if highlighted else Color("#a68b62")
	var dusk := Color("#795838") if highlighted else Color("#594d3e")
	var angle := turn * PI * .5
	var teeth := PackedVector2Array()
	for tooth: int in range(12):
		for edge: int in range(4):
			var bearing := angle + TAU * (tooth * 4 + edge) / 48.0
			var rim := radius if edge == 1 or edge == 2 else radius - 5.0
			teeth.append(center + Vector2.from_angle(bearing) * rim)
	draw_circle(center + Vector2(0, 3), radius, Color("#081517"))
	draw_colored_polygon(teeth, dusk)
	draw_circle(center, radius - 7.0, brass)
	draw_circle(center, radius - 9.0, Color("#2c2924"))
	draw_arc(center, radius - 12.0, 0, TAU, 40, Color("#887551"), 1.0, true)
	for quarter: int in range(4):
		var mark := Vector2.UP.rotated(quarter * PI * .5)
		draw_line(center + mark * (radius - 13.0), center + mark * (radius - 18.0), brass, 2.0, true)
	var needle := Vector2.UP.rotated(angle)
	draw_line(center - needle * 5.0, center + needle * (radius - 16.0), Color("#f0d09a"), 2.5, true)
	draw_circle(center, 4.0, brass)
	draw_circle(center, 1.5, Color("#4c3829"))
