class_name ThumbStick
extends Control

# Responsive 4-way tile-friendly virtual stick:
# - Tighter hysteresis (0.92) prevents sticky overshooting when turning into 1-tile doorways.
# - Pressing inside the control ring steers immediately from the fixed ring center;
#   pressing outside in the lower-left grab band anchors cleanly under the thumb.
const DEAD_ZONE := .18      # of radius; crisp dead zone so neutral taps don't drift
const TRAVEL := .36         # knob travel as a share of the radius
const HYSTERESIS := .92     # crisp 4-way turn response without diagonal flicker
const GRAB_WIDTH := .56     # lower-left band, as a share of the viewport
const GRAB_TOP := .38

var direction := Vector2i.ZERO
var pending := Vector2i.ZERO
var offset := Vector2.ZERO
var finger := -1
var mouse_held := false
var origin := Vector2.ZERO
var floating := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	origin = home()

func home() -> Vector2:
	return size / 2.0

func grab_rect() -> Rect2:
	var view := get_viewport_rect().size
	return Rect2(0, view.y * GRAB_TOP, view.x * GRAB_WIDTH, view.y * (1.0 - GRAB_TOP))

func local_point(position_on_screen: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * position_on_screen

func _draw() -> void:
	var active := finger >= 0 or mouse_held
	var radius := size.x * .47
	var center := origin if active else home()
	# Soft outer shadow halo
	draw_circle(center + Vector2(0, 2), radius + 5.0, Color("#040b1070"), true, -1.0, true)
	# Nocturnal indigo glass dial base
	draw_circle(center, radius, Color("#0c1a24dd" if active else "#0c1a24b8"), true, -1.0, true)
	# Subtle inner recessed ring
	draw_arc(center, radius - 5.5, 0, TAU, 48, Color("#c8a46426"), 1.0, true)
	# Highlight active cardinal sector wedge when steering
	if direction != Vector2i.ZERO:
		var base_angle := Vector2(direction).angle()
		var wedge := PackedVector2Array([center])
		for step: int in range(13):
			var a := base_angle - PI * .22 + (PI * .44) * float(step) / 12.0
			wedge.append(center + Vector2.from_angle(a) * (radius - 2.0))
		draw_colored_polygon(wedge, Color("#dfba7638"))
		draw_arc(center, radius - 1.2, base_angle - PI * .22, base_angle + PI * .22, 16, Color("#f0cf88d8"), 2.2, true)
	# Subtle crosshairs dividing 4 cardinal zones
	for diag: float in [PI * .25, PI * .75, -PI * .25, -PI * .75]:
		var dir_v := Vector2.from_angle(diag)
		draw_line(center + dir_v * (radius * .46), center + dir_v * (radius - 4.0), Color("#b99a6222"), 1.0, true)
	# Outer antique-brass rim
	draw_arc(center, radius - 1.0, 0, TAU, 64, Color("#d4b170b0" if active else "#b4935b78"), 1.4, true)
	# Cardinal chevrons — active direction lights up warm lantern gold
	for axis: Vector2i in StoryRules.DIRECTIONS:
		var is_dir := direction == axis
		var tip := center + Vector2(axis) * (radius * .79)
		var side := Vector2(axis.y, -axis.x) * (4.0 if is_dir else 3.2)
		var col := Color("#ffe5a6") if is_dir else Color("#c9b08090")
		draw_polyline(PackedVector2Array([tip - Vector2(axis) * 3.5 - side, tip, tip - Vector2(axis) * 3.5 + side]),
			col, 1.8 if is_dir else 1.2, true)
	# Tactile thumb puck (dark obsidian glass core + warm brass bevel)
	var knob_pos := center + offset
	var knob_r := radius * .36
	draw_circle(knob_pos + Vector2(0, 2), knob_r, Color("#03090d75"), true, -1.0, true)
	draw_circle(knob_pos, knob_r, Color("#243942" if active else "#192b33"), true, -1.0, true)
	draw_circle(knob_pos, knob_r * .52, Color("#d4b27248" if active else "#b4935b24"), true, -1.0, true)
	draw_arc(knob_pos, knob_r - .5, 0, TAU, 36, Color("#f0cf88e8" if active else "#cfa968aa"), 1.5, true)

func clear() -> void:
	pending = Vector2i.ZERO
	release()

func release() -> void:
	finger = -1
	mouse_held = false
	direction = Vector2i.ZERO
	offset = Vector2.ZERO
	floating = false
	origin = home()
	queue_redraw()

func take_direction() -> Vector2i:
	var result := direction if direction != Vector2i.ZERO else pending
	pending = Vector2i.ZERO
	return result

func grab(position_on_screen: Vector2) -> void:
	var point := local_point(position_on_screen)
	floating = point.distance_to(home()) > size.x * .54
	origin = point if floating else home()
	aim_at(point)

func aim(position_on_screen: Vector2) -> void:
	aim_at(local_point(position_on_screen))

func aim_at(point: Vector2) -> void:
	var radius := size.x * .5
	var raw := point - origin
	offset = raw.limit_length(radius * TRAVEL)
	var prior := direction
	if raw.length() < radius * DEAD_ZONE:
		direction = Vector2i.ZERO
	else:
		direction = pick_axis(raw)
		if direction != prior:
			pending = direction
	if prior == Vector2i.ZERO and direction != Vector2i.ZERO and pending == Vector2i.ZERO:
		pending = direction
	queue_redraw()

func pick_axis(raw: Vector2) -> Vector2i:
	var ax := absf(raw.x)
	var ay := absf(raw.y)
	if direction.x != 0 and ax >= ay * HYSTERESIS:
		return Vector2i(1 if raw.x > 0 else -1, 0)
	if direction.y != 0 and ay >= ax * HYSTERESIS:
		return Vector2i(0, 1 if raw.y > 0 else -1)
	if ax >= ay:
		return Vector2i(1 if raw.x > 0 else -1, 0)
	return Vector2i(0, 1 if raw.y > 0 else -1)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger < 0 and grab_rect().has_point(event.position):
			finger = event.index
			grab(event.position)
		elif not event.pressed and finger == event.index:
			if event.canceled:
				clear()
			else:
				release()
		else:
			return
	elif event is InputEventScreenDrag and finger == event.index:
		aim(event.position)
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
		and event.device != InputEvent.DEVICE_ID_EMULATION):
		if event.pressed and grab_rect().has_point(event.position):
			mouse_held = true
			grab(event.position)
		elif not event.pressed and mouse_held:
			release()
		else:
			return
	elif event is InputEventMouseMotion and mouse_held:
		aim(event.position)
	else:
		return
	get_viewport().set_input_as_handled()
