class_name MirrorBox
extends Control

signal mirror_toggled(index: int)

var states: Array = []
var angles: Array[float] = []
var trace: Dictionary = {}
var reduced_motion := false
var hover_index := -1
var pulse_time := 0.0
var tweens: Dictionary = {}

func _ready() -> void:
	custom_minimum_size = Vector2(320, 268)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	if states.is_empty():
		states = StoryRules.ARCHIVE_INITIAL.duplicate()
	angles.clear()
	for v: Variant in states:
		angles.append(_target_angle(int(v)))
	trace = StoryRules.trace_archive_beam(states)
	queue_redraw()

func _process(delta: float) -> void:
	if reduced_motion:
		return
	pulse_time += delta
	queue_redraw()

static func _target_angle(state: int) -> float:
	return PI * 0.25 if state != 0 else -PI * 0.25

func set_states(next_states: Array, animate := true) -> void:
	states = next_states.duplicate()
	if angles.size() != states.size():
		angles.clear()
		for v: Variant in states:
			angles.append(_target_angle(int(v)))
	for i: int in range(states.size()):
		var target := _target_angle(int(states[i]))
		if not animate or reduced_motion:
			if tweens.has(i) and is_instance_valid(tweens[i]):
				(tweens[i] as Tween).kill()
			angles[i] = target
		elif not is_equal_approx(angles[i], target):
			if tweens.has(i) and is_instance_valid(tweens[i]):
				(tweens[i] as Tween).kill()
			var idx := i
			var tw := create_tween()
			tw.tween_method(func(a: float):
				if idx < angles.size():
					angles[idx] = a
					queue_redraw(), angles[idx], target, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tweens[idx] = tw
	trace = StoryRules.trace_archive_beam(states)
	queue_redraw()

func board_metrics() -> Dictionary:
	var cell_px := floorf(minf((size.x - 96.0) / 5.0, (size.y - 24.0) / 5.0))
	cell_px = maxf(34.0, cell_px)
	var board_w := cell_px * 5.0
	var origin := Vector2(floorf((size.x - board_w) * 0.5), floorf((size.y - board_w) * 0.5))
	return {"cell": cell_px, "origin": origin, "board": board_w}

func mirror_at_point(pos: Vector2) -> int:
	var m := board_metrics()
	var origin: Vector2 = m.origin
	var cell_px: float = m.cell
	var rel := pos - origin
	if rel.x < 0.0 or rel.y < 0.0 or rel.x >= cell_px * 5.0 or rel.y >= cell_px * 5.0:
		return -1
	var gx := int(floorf(rel.x / cell_px))
	var gy := int(floorf(rel.y / cell_px))
	return StoryRules.ARCHIVE_MIRRORS.find(Vector2i(gx, gy))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var next_hover := mirror_at_point(event.position)
		if next_hover != hover_index:
			hover_index = next_hover
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover_index >= 0 else Control.CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var idx := mirror_at_point(event.position)
		if idx >= 0:
			mirror_toggled.emit(idx)
			accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hover_index != -1:
		hover_index = -1
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		queue_redraw()

func _draw() -> void:
	var m := board_metrics()
	var origin: Vector2 = m.origin
	var cell_px: float = m.cell
	var board_w: float = m.board
	var font := get_theme_default_font()
	var hit_taboo: bool = trace.get("hit_taboo", false)
	var solved: bool = trace.get("solved", false)
	var hit_lock: bool = trace.get("hit_lock", false)
	var lit_beads: Array = trace.get("beads", [])
	var lit_mirrors: Array = trace.get("lit_mirrors", [])
	var taboo_cell: Vector2i = trace.get("taboo_cell", Vector2i(-1, -1))
	var shimmer := 0.0 if reduced_motion else sin(pulse_time * 3.8)

	# Outer antique lacquered box shadow & beveled brass casing
	var frame_rect := Rect2(origin - Vector2(8, 8), Vector2(board_w + 16, board_w + 16))
	draw_rect(Rect2(frame_rect.position + Vector2(0, 4), frame_rect.size), Color(0.02, 0.04, 0.06, 0.65), true)
	draw_rect(frame_rect, Color("#241b14"), true)
	draw_rect(frame_rect, Color("#b69052") if solved else Color("#856940"), false, 2.0)
	for corner: Vector2 in [
		frame_rect.position + Vector2(5, 5),
		Vector2(frame_rect.end.x - 5, frame_rect.position.y + 5),
		Vector2(frame_rect.position.x + 5, frame_rect.end.y - 5),
		frame_rect.end - Vector2(5, 5)
	]:
		draw_circle(corner, 2.2, Color("#d4b06a"))

	# Left Lantern Emitter (引灯槽)
	var em_y := origin.y + (float(StoryRules.ARCHIVE_START_ROW) + 0.5) * cell_px
	var em_rect := Rect2(origin.x - 36.0, em_y - 16.0, 28.0, 32.0)
	draw_rect(em_rect, Color("#2b2117"), true)
	draw_rect(em_rect, Color("#cfa764"), false, 1.5)
	draw_circle(Vector2(em_rect.position.x + 13.0, em_y), 9.0 + shimmer * 1.1, Color(1.0, 0.76, 0.34, 0.28))
	draw_circle(Vector2(em_rect.position.x + 13.0, em_y), 5.0, Color("#ffd782"))
	draw_circle(Vector2(em_rect.position.x + 13.0, em_y), 2.5, Color("#fff8e0"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(origin.x - 8.0, em_y - 4.0),
		Vector2(origin.x - 2.0, em_y),
		Vector2(origin.x - 8.0, em_y + 4.0)
	]), Color("#f5cb78"))
	if font != null:
		var em_lbl := "引灯"
		var em_sz := font.get_string_size(em_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		draw_string(font, Vector2(em_rect.get_center().x - em_sz.x * 0.5, em_rect.end.y + 13.0),
			em_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e2c284"))

	# Right Lock Core Receptor (暗锁光芯)
	var ex_y := origin.y + (float(StoryRules.ARCHIVE_EXIT_ROW) + 0.5) * cell_px
	var lock_center := Vector2(origin.x + board_w + 22.0, ex_y)
	var lock_rect := Rect2(origin.x + board_w + 8.0, ex_y - 16.0, 28.0, 32.0)
	draw_rect(lock_rect, Color("#3a2b18") if solved else Color("#1b1f24"), true)
	draw_rect(lock_rect, Color("#ffe090") if solved else (Color("#d6aa5e") if hit_lock else Color("#7d6847")), false, 2.0 if solved else 1.5)
	if solved:
		draw_circle(lock_center, 12.5 + shimmer * 1.6, Color(1.0, 0.84, 0.40, 0.34))
		draw_circle(lock_center, 6.5, Color("#ffe38e"))
		draw_circle(lock_center, 3.0, Color("#fffdf0"))
	elif hit_lock:
		draw_circle(lock_center, 8.5, Color(1.0, 0.72, 0.30, 0.26))
		draw_circle(lock_center, 4.5, Color("#e8b660"))
	else:
		draw_circle(lock_center, 5.5, Color("#3d352a"))
		draw_arc(lock_center, 5.5, 0.0, TAU, 20, Color("#8a7350"), 1.2, true)
		draw_circle(lock_center, 2.2, Color("#111418"))
	if font != null:
		var lk_lbl := "锁芯"
		var lk_sz := font.get_string_size(lk_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		draw_string(font, Vector2(lock_rect.get_center().x - lk_sz.x * 0.5, lock_rect.end.y + 13.0),
			lk_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffe296") if solved else Color("#b6a07a"))

	# 5x5 recessed floor cells & static obstacles/props
	for y: int in range(5):
		for x: int in range(5):
			var rect := Rect2(origin + Vector2(x * cell_px, y * cell_px), Vector2(cell_px, cell_px))
			var inner := rect.grow(-1.5)
			var ch: String = str(StoryRules.ARCHIVE_GRID[y]).substr(x, 1)
			var bg := Color("#13161b") if (x + y) % 2 == 0 else Color("#101318")
			draw_rect(inner, bg, true)
			draw_rect(inner, Color("#352c22"), false, 1.0)
			if ch == "B":
				_draw_book_stack(inner)
			elif ch == "T":
				_draw_taboo_seal(inner, font, hit_taboo and taboo_cell == Vector2i(x, y), shimmer)

	# Glowing light beam (under mirror bars & bead cores so bounces look crisp!)
	_draw_beam(origin, cell_px, hit_taboo, solved, hit_lock, shimmer)

	# Twin Glass Beads (琉璃珠) & Rotatable Copper Mirrors (铜镜) on top of beam
	for y: int in range(5):
		for x: int in range(5):
			var ch: String = str(StoryRules.ARCHIVE_GRID[y]).substr(x, 1)
			var center := origin + Vector2((x + 0.5) * cell_px, (y + 0.5) * cell_px)
			if ch == "P":
				_draw_twin_bead(center, cell_px, Vector2i(x, y) in lit_beads, hit_taboo, shimmer)
			elif ch == "M":
				var mi := StoryRules.ARCHIVE_MIRRORS.find(Vector2i(x, y))
				if mi >= 0 and mi < angles.size():
					_draw_mirror(center, cell_px, angles[mi], mi == hover_index, mi in lit_mirrors, hit_taboo)

func _draw_book_stack(rect: Rect2) -> void:
	var pad := rect.grow(-4.0)
	var h := pad.size.y / 3.0
	var cols: Array[Color] = [Color("#4a2622"), Color("#273545"), Color("#5d4425")]
	for i: int in range(3):
		var inset := float(i % 2) * 2.0
		var b_rect := Rect2(pad.position.x + inset, pad.position.y + i * h + 1.0, pad.size.x - inset * 2.0, maxf(4.0, h - 2.0))
		draw_rect(b_rect, cols[i], true)
		draw_rect(b_rect, Color("#18110e"), false, 1.0)
		draw_line(Vector2(b_rect.position.x + 3.0, b_rect.get_center().y),
			Vector2(b_rect.end.x - 3.0, b_rect.get_center().y), Color("#b590588c"), 1.0)

func _draw_taboo_seal(rect: Rect2, font: Font, active: bool, shimmer: float) -> void:
	var jitter := Vector2.ZERO
	if active and not reduced_motion:
		jitter = Vector2(sin(pulse_time * 43.0) * 1.4, cos(pulse_time * 37.0) * 1.0)
	var seal := rect.grow(-6.0)
	seal.position += jitter
	if active:
		draw_circle(seal.get_center(), rect.size.x * 0.44 + shimmer * 1.5, Color(0.32, 0.85, 0.96, 0.28))
	draw_rect(seal, Color("#6b1b24") if not active else Color("#8f1e2c"), true)
	draw_rect(seal, Color("#7ef2ff") if active else Color("#c95448"), false, 1.6)
	if font != null:
		var font_size := clampi(int(rect.size.x * 0.40), 12, 20)
		var glyph := "忌"
		var sz := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := seal.get_center() + Vector2(-sz.x * 0.5, sz.y * 0.30)
		draw_string(font, pos, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			Color("#d8fbff") if active else Color("#f2c4a8"))

func _draw_twin_bead(center: Vector2, cell_px: float, lit: bool, taboo: bool, shimmer: float) -> void:
	var r := cell_px * 0.25
	if lit:
		var glow_col := Color(0.45, 0.92, 1.0, 0.34) if taboo else Color(1.0, 0.84, 0.40, 0.38)
		draw_circle(center, r * 1.9 + shimmer * 1.4, glow_col)
		draw_circle(center, r * 1.22, Color("#b8f7ff") if taboo else Color("#ffe28e"))
		draw_circle(center, r * 0.72, Color("#ffffff"))
		# Crisp 4-point starburst glint
		var ray := r * 1.55
		var ray_col := Color(0.75, 0.98, 1.0, 0.82) if taboo else Color(1.0, 0.94, 0.72, 0.88)
		draw_line(center - Vector2(ray, 0), center + Vector2(ray, 0), ray_col, 1.4, true)
		draw_line(center - Vector2(0, ray), center + Vector2(0, ray), ray_col, 1.4, true)
	else:
		draw_circle(center, r * 1.12, Color("#24303b"))
		draw_arc(center, r * 1.15, 0.0, TAU, 24, Color("#a08355"), 1.5, true)
		draw_circle(center, r * 0.82, Color("#637d92"))
		draw_circle(center + Vector2(-r * 0.28, -r * 0.28), r * 0.26, Color("#cde2f2d9"))

func _draw_mirror(center: Vector2, cell_px: float, angle: float, hovered: bool, lit: bool, taboo: bool) -> void:
	var pad_r := cell_px * 0.38
	var ring_col := Color("#ffe096") if hovered else (Color("#d7b16a") if lit else Color("#6e593d"))
	draw_circle(center, pad_r, Color("#2b2319") if hovered else Color("#1d1915"))
	draw_arc(center, pad_r, 0.0, TAU, 24, ring_col, 1.8 if hovered else 1.2, true)
	var dir := Vector2.from_angle(angle)
	var half := cell_px * 0.34
	var p0 := center - dir * half
	var p1 := center + dir * half
	draw_line(p0, p1, Color("#8b6130"), 6.5, true)
	var face_col := Color("#c6f8ff") if (lit and taboo) else (Color("#fff5d2") if lit else Color("#d9ccb2"))
	draw_line(p0, p1, face_col, 2.8, true)
	draw_circle(center, 3.2, Color("#dfb76e"))
	draw_circle(center, 1.4, Color("#3a2818"))

func _draw_beam(origin: Vector2, cell_px: float, taboo: bool, solved: bool, hit_lock: bool, shimmer: float) -> void:
	var raw_points: Array = trace.get("points", [])
	if raw_points.size() < 2:
		return
	var pts := PackedVector2Array()
	pts.append(Vector2(origin.x - 10.0, origin.y + (float(StoryRules.ARCHIVE_START_ROW) + 0.5) * cell_px))
	for p: Variant in raw_points:
		var gp: Vector2 = p
		pts.append(origin + gp * cell_px)
	if hit_lock:
		pts.append(Vector2(origin.x + 5.0 * cell_px + 18.0, origin.y + (float(StoryRules.ARCHIVE_EXIT_ROW) + 0.5) * cell_px))

	var outer_col := Color(0.32, 0.86, 0.98, 0.30) if taboo else (Color(1.0, 0.80, 0.34, 0.34) if solved else Color(1.0, 0.72, 0.28, 0.24))
	var mid_col := Color(0.55, 0.94, 1.0, 0.82) if taboo else (Color(1.0, 0.88, 0.52, 0.86) if solved else Color(1.0, 0.82, 0.44, 0.74))
	var core_col := Color(0.90, 0.99, 1.0, 0.98) if taboo else Color(1.0, 0.98, 0.88, 0.96)
	var outer_w := (12.5 if solved else 10.0) + shimmer * 0.8
	var mid_w := 5.2 if solved else 4.2

	draw_polyline(pts, outer_col, outer_w, true)
	draw_polyline(pts, mid_col, mid_w, true)
	draw_polyline(pts, core_col, 1.8, true)

	# Glowing reflection sparks strictly at mirror bends
	for i: int in range(1, pts.size() - 1):
		var d0 := (pts[i] - pts[i - 1]).normalized()
		var d1 := (pts[i + 1] - pts[i]).normalized()
		if d0.dot(d1) < 0.9:
			draw_circle(pts[i], 3.8, mid_col)
			draw_circle(pts[i], 1.8, core_col)

	# Traveling light motes along the beam path
	if not reduced_motion:
		var total_len := 0.0
		var seg_lens: Array[float] = []
		for i: int in range(pts.size() - 1):
			var l := pts[i].distance_to(pts[i + 1])
			seg_lens.append(l)
			total_len += l
		if total_len > 12.0:
			var spacing := 56.0
			var offset := fposmod(pulse_time * (86.0 if solved else 64.0), spacing)
			var dist := offset
			while dist < total_len:
				var acc := 0.0
				for i: int in range(seg_lens.size()):
					var sl := seg_lens[i]
					if acc + sl >= dist and sl > 0.001:
						var t := (dist - acc) / sl
						var mp := pts[i].lerp(pts[i + 1], t)
						draw_circle(mp, 3.2, core_col)
						break
					acc += sl
				dist += spacing
