class_name VfxLayer
extends Node2D

const SHEET := preload("res://content/pl-vfx-sheet.png")
const COLS := 8
const ROWS := 4
const ROW_MAP := {"ripple": 0, "flame": 1, "ring": 2, "sparkle": 3}
const FPS_MAP := {"ripple": 14.0, "flame": 16.0, "ring": 15.0, "sparkle": 15.0}
const MOTE_COUNT := 16

var frames: Array[AtlasTexture] = []
var active: Array[Dictionary] = []
var motes: Array[Dictionary] = []
var mote_texture: ImageTexture
var petal_texture: ImageTexture
var add_mat := CanvasItemMaterial.new()
var map_extent := Vector2(1024.0, 704.0)
var rain_timer := 0.25
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.seed = 1307
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for row: int in range(ROWS):
		for col: int in range(COLS):
			frames.append(MapView.cropped(SHEET, COLS, ROWS, col, row))
	# Crisp 5x5 warm golden memory firefly mote
	var img := Image.create_empty(5, 5, false, Image.FORMAT_RGBA8)
	var c_edge := Color(0.95, 0.72, 0.30, 0.38)
	var c_mid := Color(1.0, 0.87, 0.54, 0.82)
	var c_core := Color(1.0, 0.98, 0.86, 1.0)
	for p: Array in [[2, 0], [0, 2], [4, 2], [2, 4]]:
		img.set_pixel(int(p[0]), int(p[1]), c_edge)
	for p: Array in [[2, 1], [1, 2], [3, 2], [2, 3]]:
		img.set_pixel(int(p[0]), int(p[1]), c_mid)
	img.set_pixel(2, 2, c_core)
	mote_texture = ImageTexture.create_from_image(img)
	# Crisp 6x5 diagonal sakura petal texture for 07·12 moonlit sakura night!
	var pimg := Image.create_empty(6, 5, false, Image.FORMAT_RGBA8)
	var p_out := Color(0.92, 0.64, 0.76, 0.58)
	var p_mid := Color(1.0, 0.82, 0.90, 0.92)
	var p_hi := Color(1.0, 0.95, 0.98, 1.0)
	for pt: Array in [[1, 0], [2, 0], [0, 1], [4, 1], [1, 3], [4, 3], [3, 4]]:
		pimg.set_pixel(int(pt[0]), int(pt[1]), p_out)
	for pt: Array in [[1, 1], [2, 1], [3, 1], [1, 2], [3, 2], [4, 2], [2, 3], [3, 3]]:
		pimg.set_pixel(int(pt[0]), int(pt[1]), p_mid)
	for pt: Array in [[2, 2]]:
		pimg.set_pixel(int(pt[0]), int(pt[1]), p_hi)
	petal_texture = ImageTexture.create_from_image(pimg)

func configure(extent: Vector2) -> void:
	map_extent = extent
	for item: Dictionary in active:
		var sp: Sprite2D = item.sprite
		if is_instance_valid(sp):
			sp.queue_free()
	active.clear()
	for m: Dictionary in motes:
		var sp: Sprite2D = m.sprite
		if is_instance_valid(sp):
			sp.queue_free()
	motes.clear()
	rain_timer = 0.22
	if mote_texture == null:
		return
	for i: int in range(MOTE_COUNT):
		var sp := Sprite2D.new()
		sp.texture = mote_texture
		sp.material = add_mat
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.z_index = roundi((extent.y + 4.0) * 2.0)
		sp.visible = false
		add_child(sp)
		motes.append({
			"sprite": sp,
			"base": Vector2(rng.randf_range(32.0, maxf(64.0, extent.x - 32.0)),
				rng.randf_range(48.0, maxf(96.0, extent.y - 32.0))),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(7.0, 15.0),
			"sway": rng.randf_range(6.0, 14.0),
			"scale": rng.randf_range(0.85, 1.45)
		})

func burst(kind: String, pos: Vector2, scale_mul := 1.0, tint := Color.WHITE,
	z_val := 2600, reduced_motion := false) -> void:
	if frames.is_empty() or not ROW_MAP.has(kind):
		return
	var row: int = ROW_MAP[kind]
	var sp := Sprite2D.new()
	sp.texture = frames[row * COLS]
	sp.centered = true
	sp.position = pos.round()
	sp.scale = Vector2.ONE * scale_mul
	sp.self_modulate = tint
	sp.z_index = z_val
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind != "ripple":
		sp.material = add_mat
	add_child(sp)
	active.append({
		"sprite": sp,
		"row": row,
		"fps": FPS_MAP.get(kind, 15.0),
		"age": 0.0,
		"life": 0.12 if reduced_motion else float(COLS) / float(FPS_MAP.get(kind, 15.0))
	})

func step(dt: float, view_rect: Rect2, outdoor: bool, is_echo: bool,
	memory_mix: float, reduced_motion: bool, time: float, era := "present", after_festival := false) -> void:
	var keep: Array[Dictionary] = []
	for item: Dictionary in active:
		var sp: Sprite2D = item.sprite
		if not is_instance_valid(sp):
			continue
		item.age = float(item.age) + dt
		if item.age >= float(item.life):
			sp.queue_free()
			continue
		var idx := clampi(int(floorf(item.age * float(item.fps))), 0, COLS - 1)
		sp.texture = frames[int(item.row) * COLS + idx]
		keep.append(item)
	active = keep

	# Era-aware raindrop splash ripples: Present = gentle drizzle, 0716 = heavy festival storm, 0715/0712 = dry clear eve!
	var has_rain := era == "present" or era == "0716"
	if outdoor and has_rain and not reduced_motion:
		rain_timer -= dt
		if rain_timer <= 0.0:
			var is_storm := era == "0716" and not after_festival
			rain_timer = rng.randf_range(0.11, 0.24) if is_storm else rng.randf_range(0.24, 0.50)
			var rx := clampf(rng.randf_range(view_rect.position.x + 24.0, view_rect.end.x - 24.0), 32.0, maxf(64.0, map_extent.x - 32.0))
			var ry := clampf(rng.randf_range(view_rect.position.y + 32.0, view_rect.end.y - 24.0), 48.0, maxf(96.0, map_extent.y - 32.0))
			var rip_col := Color(0.86, 0.80, 0.68, 0.58) if is_storm else Color(0.76, 0.90, 1.0, 0.62)
			burst("ripple", Vector2(rx, ry), rng.randf_range(0.55, 0.90), rip_col, -1, false)

	# Era-specific ambient particles:
	# - 0712: true downward-drifting sakura petals with flutter rotation!
	# - 0717: eerie near-stationary suspended pale-crimson ash motes!
	# - 0715: warm upward-drifting festival fireflies
	# - 0716: subdued cool-amber storm dust
	var show_motes := not reduced_motion and memory_mix > 0.02
	var is_sakura := era == "0712"
	var is_0717 := era == "0717"
	var mote_tint := Color(1.0, 0.88, 0.50) if era == "0715" else (Color(1.0, 0.88, 0.94) if is_sakura else (Color(0.98, 0.64, 0.70) if is_0717 else Color(0.90, 0.78, 0.58)))
	var mote_strength := 0.95 if (era == "0715" or is_sakura) else (0.82 if is_0717 else 0.58)
	var span_x := maxf(160.0, map_extent.x)
	var span_y := maxf(120.0, map_extent.y)
	for m: Dictionary in motes:
		var sp: Sprite2D = m.sprite
		if not is_instance_valid(sp):
			continue
		sp.visible = show_motes
		if not show_motes:
			continue
		var base: Vector2 = m.base
		var ph: float = float(m.phase)
		if is_sakura and petal_texture != null:
			sp.texture = petal_texture
			sp.material = null
			var drift_y := fposmod(base.y + time * (float(m.speed) * 1.45), span_y)
			var drift_x := fposmod(base.x + time * 11.5 + sin(time * 1.6 + ph) * (float(m.sway) * 1.35), span_x)
			sp.position = Vector2(drift_x, drift_y).round()
			sp.rotation = sin(time * 2.1 + ph) * 0.65
			var flutter := 0.75 + 0.25 * sin(time * 3.0 + ph)
			sp.scale = Vector2(float(m.scale) * flutter, float(m.scale) * 0.95)
			sp.self_modulate = Color(mote_tint.r, mote_tint.g, mote_tint.b, memory_mix * mote_strength * 0.85)
		elif is_0717:
			sp.texture = mote_texture
			sp.material = add_mat
			sp.rotation = 0.0
			var drift_y := fposmod(base.y - time * (float(m.speed) * 0.14), span_y)
			var drift_x := base.x + sin(time * 0.45 + ph) * (float(m.sway) * 0.35)
			sp.position = Vector2(drift_x, drift_y).round()
			var pulse := 0.45 + 0.55 * sin(time * 1.5 + ph * 1.3)
			sp.scale = Vector2.ONE * (float(m.scale) * (0.8 + 0.25 * pulse))
			sp.self_modulate = Color(mote_tint.r, mote_tint.g, mote_tint.b, memory_mix * mote_strength * (0.30 + 0.55 * pulse))
		else:
			sp.texture = mote_texture
			sp.material = add_mat
			sp.rotation = 0.0
			var drift_y := fposmod(base.y - time * float(m.speed), span_y)
			var drift_x := base.x + sin(time * 0.9 + ph) * float(m.sway)
			sp.position = Vector2(drift_x, drift_y).round()
			var twinkle := 0.48 + 0.52 * sin(time * 3.2 + ph * 1.7)
			sp.scale = Vector2.ONE * (float(m.scale) * (0.85 + 0.25 * twinkle))
			sp.self_modulate = Color(mote_tint.r, mote_tint.g, mote_tint.b, memory_mix * mote_strength * (0.35 + 0.55 * twinkle))
