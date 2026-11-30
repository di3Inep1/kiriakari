class_name ThumbStick
extends Control

# Floating thumb stick: press anywhere in the lower-left band and the base snaps
# under the finger, so a slightly off thumb still steers. Pressing inside the
# drawn ring keeps the classic fixed base.
const DEAD_ZONE := .16      # of radius; below this the stick reports no direction
const TRAVEL := .36         # knob travel as a share of the radius
const HYSTERESIS := .75     # axes must clearly beat each other before switching
const GRAB_WIDTH := .60     # lower-left band, as a share of the viewport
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
	var radius := size.x * .48
	var center := origin if finger >= 0 or mouse_held else home()
	if finger < 0 and not mouse_held:
		draw_circle(center, radius, Color("#16272dd9"), true, -1.0, true)
		draw_arc(center, radius - 1, 0, TAU, 64, Color("#b0a07396"), 1.0, true)
		for axis: Vector2i in StoryRules.DIRECTIONS:
			var point := center + Vector2(axis) * radius * .74
			var side := Vector2(axis.y, -axis.x) * 3.0
			draw_polyline(PackedVector2Array([point - side, point + Vector2(axis) * 3.0, point + side]),
				Color("#d2be8c"), 1.0, true)
	draw_circle(center, radius + 6.0, Color("#0d1a2066"), true, -1.0, true)
	draw_arc(center, radius + 6.0, 0, TAU, 48, Color("#b0a07340"), 1.0, true)
	draw_circle(center + offset, radius * .40, Color("#52655f"), true, -1.0, true)
	draw_arc(center + offset, radius * .39, 0, TAU, 32, Color("#ddc58c"), 1.0, true)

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
	floating = point.distance_to(home()) > size.x * .46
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
