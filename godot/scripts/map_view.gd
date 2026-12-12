class_name MapView
extends Node2D

const TILE := 32.0
const ACTOR_HEIGHT := 56.0
const ACTOR_COLS := 9
const FIRST_NPC_INDEX := 1
const NPC_COLS := 8
const MIO_CYCLE_TILES := 3.0
const MIO_FRAME_COUNT := 25 # Idle + 24 samples, 4 world pixels per sample.
const MIO_SEATED_HEIGHT := 52.0
const BASE_ZOOM := Vector2(1.18, 1.18)
const REFERENCE_WIDTH := 780.0
const LINEAR_MARKER_RANGE := 2.5 # tiles from any valid interaction cell
const HERO := preload("res://content/mio-stride.png")
const STRIDES := {0: HERO, 5: preload("res://content/riku-stride.png"), 8: preload("res://content/aoi-stride.png")}
const GRIPS := preload("res://content/stride-hands.json")
const SAYA_FOLLOW := preload("res://content/saya-follow.png")
const CRANE_TWINS := preload("res://content/interlude-crane-twins.png")
const TrainCast := preload("res://scripts/night_train.gd")
const MIO_SIT := preload("res://content/mio-seated-cast.png")
const MIO_KNEEL := preload("res://content/mio-kneel-at-rubble.png")
const ACTORS := preload("res://content/sprites.png")
const NPC_ACTORS := preload("res://content/npc-actors-pixel-redrawn.png")
const LAMP := preload("res://content/guide-lantern-states-native-32.png")
const ATMOSPHERE := preload("res://scripts/atmosphere.gdshader")
const WATER := preload("res://scripts/water.gdshader")
const PRESENT := Color("#ccd6df")
const ECHO_0716 := Color("#e2c69b")
const ECHO_0715 := Color("#f7dfb3")
const ECHO_0712 := Color("#dce6f8")
const ECHO_0717 := Color("#e4ccd4")
const PROLOGUE_SUNSET := Color("#f6dec0")
const PROLOGUE_TRAIN := Color("#c4ceda")
const INDOOR_ZONES := ["prologue-school", StoryRules.MioRoom.ID, "prologue-train", "station-office", "station-shed", "town-workshop", "town-east-home", "town-sw-home", "town-se-shop", "shrine-hall", StoryRules.Campus.ENTRY, "archive", "school-corridor", "school-classroom", "school-infirmary", "school-broadcast", "tower"]
var world := Node2D.new()
var camera := Camera2D.new()
var hero: Sprite2D
var saya_frames: Array[Texture2D] = []
var crane_twins: Array[Sprite2D] = []
var hero_shadow: Sprite2D
var hero_reflect: Sprite2D
var lamp: Sprite2D
var light: Sprite2D
var actors := {}
var actor_facings := {}
var staged_step := ""
var ghost_nodes: Array[Sprite2D] = []
var studio_glimpse: Sprite2D
var carriage_air: ColorRect
var city_riders: Node2D
var train_party: Node2D
var boarding_stage := false
var railway: Node2D
var glimpse_time := -1.0
var ghost_fade := 1.0
var ghost_fading := false
var ghost_agitated := 0.0
var seated := false
var inspecting_rubble := false
var seat_anchor := Vector2.ZERO
var seat_from := Vector2.ZERO
var seat_blend := 1.0
var stand_from := Vector2.ZERO
var stand_blend := 1.0
var target_zoom := BASE_ZOOM.x
var cam_override_active := false
var cam_override := Vector2.ZERO
var cam_pos_smooth := Vector2.ZERO
var cam_smooth_timer := 0.0
var cam_snap_pending := false
var cam_shake := 0.0
var dread_target := 0.0
var dread_mix := 0.0
var curtain_target := 0.0
var curtain_mix := 0.0
var fog_hunt_target := 0.0
var fog_hunt_mix := 0.0
var blackout_target := 0.0
var blackout_mix := 0.0
var current_zone_id := ""
var is_outdoor := true
var markers := {}
var focus_ring: Node2D
var focus_frame: Sprite2D
var focus_glow: Sprite2D
var focus_kind := "inspect"
var npc_cue: Sprite2D
var focus_id := ""
var map_size := Vector2.ZERO
var south_rise := 0.0
var tint: Color = PRESENT
var glow_texture: GradientTexture2D
var shadow_texture: ImageTexture
var star_frames: Array[ImageTexture] = []
var exit_frames: Array[ImageTexture] = []
var exit_arrow_frames := {}
var exit_fade_textures := {}
var focus_inspect_frames: Array[ImageTexture] = []
var focus_exit_frames: Array[ImageTexture] = []
var cue_texture: ImageTexture
var hero_frames: Array[Texture2D] = []
var party_frames := {}
var lamp_frames: Array[AtlasTexture] = []
var atmosphere := ShaderMaterial.new()
var water_material: ShaderMaterial
var reduced_motion := false
var memory_mix := 0.0
var storm_mix := 0.72
var era_tint_vec := Vector3(0.18, 0.123, 0.066)
var previous_era := "present"
var reveal := 0.0
var arrival := 0.0
var walk_phase := 0.0
var previous_actor := 0
var vfx: VfxLayer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(world)
	add_child(camera)
	camera.zoom = BASE_ZOOM * render_scale()
	camera.make_current()
	var effects := CanvasLayer.new()
	effects.layer = 1
	add_child(effects)
	var veil := ColorRect.new()
	effects.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosphere.shader = ATMOSPHERE
	veil.material = atmosphere
	hero_frames = stride_frames(0)
	for frame: int in range(5):
		lamp_frames.append(cropped(LAMP, 5, 1, frame, 0))
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1,.69,.24,.8), Color(1,.57,.18,.22), Color(1,.33,.1,0)])
	gradient.offsets = PackedFloat32Array([0,.34,1])
	glow_texture = GradientTexture2D.new()
	glow_texture.gradient = gradient
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(.5,.5)
	glow_texture.fill_to = Vector2(1,.5)
	star_frames = [
		build_sparkle_texture(false, false),
		build_sparkle_texture(false, true)
	]
	exit_frames = [
		build_sparkle_texture(true, false),
		build_sparkle_texture(true, true)
	]
	for dir_i: int in range(4):
		exit_arrow_frames[dir_i] = [
			build_exit_arrow_texture(dir_i, false),
			build_exit_arrow_texture(dir_i, true)
		]
		exit_fade_textures[dir_i] = build_exit_fade_texture(dir_i)
	focus_inspect_frames = [
		build_focus_frame_texture(false, 2),
		build_focus_frame_texture(false, 1)
	]
	focus_exit_frames = [
		build_focus_frame_texture(true, 2),
		build_focus_frame_texture(true, 1)
	]
	var shadow := Image.create_empty(20, 8, false, Image.FORMAT_RGBA8)
	for py: int in range(8):
		for px: int in range(20):
			var dx := (px - 9.5) / 9.5
			var dy := (py - 3.5) / 3.5
			var dist := dx * dx + dy * dy
			if dist <= 1.0:
				shadow.set_pixel(px, py, Color(0.02, 0.06, 0.08, (1.0 - dist) * 0.42))
	shadow_texture = ImageTexture.create_from_image(shadow)
	var cue := Image.create_empty(17, 13, false, Image.FORMAT_RGBA8)
	var border_col := Color("#d4b681f0")
	var fill_col := Color("#12242ce8")
	var dot_col := Color("#f4dc9e")
	for py: int in range(10):
		for px: int in range(17):
			var corner := (px == 0 or px == 16) and (py == 0 or py == 9)
			if corner:
				continue
			var edge := px == 0 or px == 16 or py == 0 or py == 9
			cue.set_pixel(px, py, border_col if edge else fill_col)
	for px: int in [7, 8, 9]:
		cue.set_pixel(px, 10, fill_col if px == 8 else border_col)
	cue.set_pixel(8, 11, border_col)
	for dx: int in [4, 8, 12]:
		cue.set_pixel(dx, 4, dot_col)
		cue.set_pixel(dx, 5, dot_col)
	cue_texture = ImageTexture.create_from_image(cue)

static func build_sparkle_texture(is_exit: bool, alt: bool) -> ImageTexture:
	var img := Image.create_empty(13, 13, false, Image.FORMAT_RGBA8)
	var c_dark := Color(0.06, 0.11, 0.16, 0.36) if is_exit else Color(0.11, 0.08, 0.07, 0.36)
	var c_outer := Color("#5aa8bc") if is_exit else Color("#d99238")
	var c_mid := Color("#9be0ec") if is_exit else Color("#f4c261")
	var c_hi := Color("#d7f7fc") if is_exit else Color("#ffe59b")
	var c_core := Color("#f4feff") if is_exit else Color("#fffbe8")
	var cx := 6
	var cy := 6
	# Soft dark contrast diamond behind core so the sparkle reads clearly over both wood and bright parchment
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if absi(dx) + absi(dy) == 2:
				img.set_pixel(cx + dx, cy + dy, c_dark)
	if is_exit:
		# Moonlit mist-cyan diamond beacon + subtle threshold chevron underneath
		var rad := 2 if alt else 3
		for d: int in range(-rad, rad + 1):
			var ad := absi(d)
			var fade := 1.0 - float(ad) / float(rad + 1)
			var col := c_hi if ad <= 1 else Color(c_outer.r, c_outer.g, c_outer.b, 0.42 + fade * 0.55)
			img.set_pixel(cx + d, cy, col)
			img.set_pixel(cx, cy + d, col)
		for pair: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			img.set_pixel(cx + int(pair[0]), cy + int(pair[1]), Color(c_mid.r, c_mid.g, c_mid.b, 0.88 if alt else 0.72))
		# Crisp 3-pixel beckoning chevron below diamond (shifts 1px on alt frame)
		var chev_y := 10 if alt else 9
		img.set_pixel(cx - 1, chev_y, Color(c_mid.r, c_mid.g, c_mid.b, 0.78))
		img.set_pixel(cx + 1, chev_y, Color(c_mid.r, c_mid.g, c_mid.b, 0.78))
		img.set_pixel(cx, chev_y + 1, Color(c_hi.r, c_hi.g, c_hi.b, 0.92))
		img.set_pixel(cx, cy, c_core)
	else:
		# Warm antique-gold firefly 4-point star (alternates tall cross <-> crisp diamond + diagonal glints)
		var reach := 3 if alt else 4
		for d: int in range(-reach, reach + 1):
			var ad := absi(d)
			var col := c_core
			if ad == 1:
				col = c_hi
			elif ad == 2:
				col = Color(c_mid.r, c_mid.g, c_mid.b, 0.72 if alt else 0.94)
			elif ad == 3:
				col = Color(c_outer.r, c_outer.g, c_outer.b, 0.36 if alt else 0.70)
			elif ad == 4:
				col = Color(c_outer.r, c_outer.g, c_outer.b, 0.34)
			img.set_pixel(cx + d, cy, col)
			img.set_pixel(cx, cy + d, col)
		for pair: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
			img.set_pixel(cx + int(pair[0]), cy + int(pair[1]), Color(c_mid.r, c_mid.g, c_mid.b, 0.92 if alt else 0.76))
		if alt:
			for pair: Array in [[-2, -2], [2, -2], [-2, 2], [2, 2]]:
				img.set_pixel(cx + int(pair[0]), cy + int(pair[1]), Color(c_hi.r, c_hi.g, c_hi.b, 0.62))
		img.set_pixel(cx, cy, c_core)
	return ImageTexture.create_from_image(img)

static func build_exit_arrow_texture(dir: int, alt: bool) -> ImageTexture:
	# Crisp 17x17 32-bit directional double-chevron pixel arrow (0=DOWN, 1=LEFT, 2=RIGHT, 3=UP)
	var base := Image.create_empty(17, 17, false, Image.FORMAT_RGBA8)
	var c_out := Color(0.025, 0.06, 0.11, 0.90)
	var c_edge := Color("#4ca4ba")
	var c_mid := Color("#93e4f4")
	var c_hi := Color("#d8f9ff")
	var c_core := Color("#f6ffff")
	var pts := {}
	# Lead chevron pointing DOWN (tip at y=14 when alt, y=13 otherwise)
	var tip_y := 14 if alt else 13
	for dx: int in range(-5, 6):
		var ad := absi(dx)
		var y0 := tip_y - ad
		for dy: int in [0, -1]:
			var py := y0 + dy
			var col := c_core if (ad <= 1 and dy == 0) else (c_hi if ad <= 2 else (c_mid if ad <= 3 else c_edge))
			pts[Vector2i(8 + dx, py)] = col
	# Trailing echo chevron 4px behind (brightens on alt frame for flowing directional motion!)
	var tail_tip := 8 if alt else 7
	var tail_a := 0.96 if alt else 0.64
	for dx: int in range(-3, 4):
		var ad := absi(dx)
		var py := tail_tip - ad
		var tc := c_hi if ad <= 1 else c_mid
		pts[Vector2i(8 + dx, py)] = Color(tc.r, tc.g, tc.b, tail_a)
	# 1px dark contrast halo around every arrow pixel
	for p: Vector2i in pts.keys():
		for oy: int in [-1, 0, 1]:
			for ox: int in [-1, 0, 1]:
				var np := Vector2i(p.x + ox, p.y + oy)
				if np.x >= 0 and np.x < 17 and np.y >= 0 and np.y < 17 and not pts.has(np):
					var is_diag := ox != 0 and oy != 0
					var col := Color(c_out.r, c_out.g, c_out.b, 0.45 if is_diag else c_out.a)
					if base.get_pixel(np.x, np.y).a < col.a:
						base.set_pixel(np.x, np.y, col)
	for p: Vector2i in pts.keys():
		if p.x >= 0 and p.x < 17 and p.y >= 0 and p.y < 17:
			base.set_pixel(p.x, p.y, pts[p])
	if dir == 0:
		return ImageTexture.create_from_image(base)
	var rot := Image.create_empty(17, 17, false, Image.FORMAT_RGBA8)
	for y: int in range(17):
		for x: int in range(17):
			var c := base.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			if dir == 3:
				rot.set_pixel(x, 16 - y, c)
			elif dir == 2:
				rot.set_pixel(y, x, c)
			else:
				rot.set_pixel(16 - y, x, c)
	return ImageTexture.create_from_image(rot)

static func build_exit_fade_texture(dir: int) -> ImageTexture:
	# Smooth 64x64 night-ink darkening gradient with soft perpendicular feather (zero sharp box edges!)
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for py: int in range(64):
		var v := (float(py) + 0.5) / 64.0
		for px: int in range(64):
			var u := (float(px) + 0.5) / 64.0
			var t := v
			var perp := u
			if dir == 3:
				t = 1.0 - v
				perp = u
			elif dir == 2:
				t = u
				perp = v
			elif dir == 1:
				t = 1.0 - u
				perp = v
			var along := pow(smoothstep(0.0, 1.0, t), 1.45)
			var edge_d := minf(perp, 1.0 - perp)
			var side := smoothstep(0.0, 0.28, edge_d)
			var a := clampf(along * side * 0.94, 0.0, 0.94)
			if a > 0.004:
				img.set_pixel(px, py, Color(0.028, 0.045, 0.085, a))
	return ImageTexture.create_from_image(img)

static func exit_portal_info(zone_id: String, map: Dictionary, object: Dictionary) -> Dictionary:
	var cells: Array = object.get("cells", [])
	if cells.is_empty():
		return {"dir": 3, "is_edge": false, "min": Vector2i.ZERO, "max": Vector2i.ZERO}
	var min_x := 9999
	var min_y := 9999
	var max_x := -9999
	var max_y := -9999
	var sum_x := 0.0
	var sum_y := 0.0
	for pair: Array in cells:
		var tx := int(pair[0])
		var ty := int(pair[1])
		min_x = mini(min_x, tx)
		min_y = mini(min_y, ty)
		max_x = maxi(max_x, tx)
		max_y = maxi(max_y, ty)
		sum_x += float(tx)
		sum_y += float(ty)
	var cx := sum_x / float(cells.size())
	var cy := sum_y / float(cells.size())
	var obj_id := str(object.get("id", ""))
	if obj_id.ends_with("-door") or (zone_id == "tower-trail" and obj_id in ["to-tower", "to-archive"]):
		return {"dir": 3, "is_edge": false, "min": Vector2i(min_x, min_y), "max": Vector2i(max_x, max_y)}
	var w := float(map.width)
	var h := float(map.height)
	var d_l := cx
	var d_r := (w - 1.0) - cx
	var d_u := cy
	var d_d := (h - 1.0) - cy
	var min_d := minf(minf(d_l, d_r), minf(d_u, d_d))
	if min_d <= 3.5:
		var dir := 0
		if is_equal_approx(min_d, d_l):
			dir = 1
		elif is_equal_approx(min_d, d_r):
			dir = 2
		elif is_equal_approx(min_d, d_u):
			dir = 3
		return {"dir": dir, "is_edge": true, "min": Vector2i(min_x, min_y), "max": Vector2i(max_x, max_y)}
	return {"dir": 3, "is_edge": false, "min": Vector2i(min_x, min_y), "max": Vector2i(max_x, max_y)}

func add_exit_fade(object: Dictionary, info: Dictionary, outdoor_scene: bool) -> void:
	var dir: int = int(info.dir)
	var cmin: Vector2i = info.min
	var cmax: Vector2i = info.max
	var pad_side := (TILE * 1.15) if outdoor_scene else (TILE * 0.45)
	var depth_in := (TILE * 1.9) if outdoor_scene else (TILE * 0.55)
	var rect := Rect2()
	if dir == 0:
		var x0 := clampf(float(cmin.x) * TILE - pad_side, 0.0, map_size.x)
		var x1 := clampf(float(cmax.x + 1) * TILE + pad_side, 0.0, map_size.x)
		var y0 := clampf(float(cmin.y) * TILE - depth_in, 0.0, map_size.y)
		rect = Rect2(x0, y0, maxf(TILE, x1 - x0), maxf(TILE, map_size.y - y0))
	elif dir == 3:
		var x0 := clampf(float(cmin.x) * TILE - pad_side, 0.0, map_size.x)
		var x1 := clampf(float(cmax.x + 1) * TILE + pad_side, 0.0, map_size.x)
		var y1 := clampf(float(cmax.y + 1) * TILE + depth_in, 0.0, map_size.y)
		rect = Rect2(x0, 0.0, maxf(TILE, x1 - x0), maxf(TILE, y1))
	elif dir == 1:
		var y0 := clampf(float(cmin.y) * TILE - pad_side, 0.0, map_size.y)
		var y1 := clampf(float(cmax.y + 1) * TILE + pad_side, 0.0, map_size.y)
		var x1 := clampf(float(cmax.x + 1) * TILE + depth_in, 0.0, map_size.x)
		rect = Rect2(0.0, y0, maxf(TILE, x1), maxf(TILE, y1 - y0))
	else:
		var y0 := clampf(float(cmin.y) * TILE - pad_side, 0.0, map_size.y)
		var y1 := clampf(float(cmax.y + 1) * TILE + pad_side, 0.0, map_size.y)
		var x0 := clampf(float(cmin.x) * TILE - depth_in, 0.0, map_size.x)
		rect = Rect2(x0, y0, maxf(TILE, map_size.x - x0), maxf(TILE, y1 - y0))
	var fade := Sprite2D.new()
	fade.name = "ExitFade_" + str(object.get("id", "portal"))
	fade.texture = exit_fade_textures[dir]
	fade.centered = false
	fade.position = rect.position.round()
	fade.scale = rect.size / fade.texture.get_size()
	fade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fade.z_index = roundi((map_size.y + 1.4) * 2.0)
	fade.self_modulate.a = 1.0 if outdoor_scene else 0.78
	world.add_child(fade)

static func build_focus_frame_texture(is_exit: bool, inset: int) -> ImageTexture:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	var lo := inset
	var hi := 31 - inset
	var wash := Color(0.58, 0.88, 0.95, 0.10) if is_exit else Color(0.95, 0.83, 0.56, 0.10)
	var hair := Color(0.70, 0.92, 0.97, 0.30) if is_exit else Color(0.90, 0.75, 0.46, 0.30)
	var outline := Color(0.04, 0.08, 0.13, 0.86) if is_exit else Color(0.09, 0.06, 0.05, 0.86)
	var mid := Color("#6ec2d4") if is_exit else Color("#d9a754")
	var bright := Color("#c6f2f9") if is_exit else Color("#f6dc99")
	var tip := Color("#f2feff") if is_exit else Color("#fff9e2")

	# 1. Whisper-light translucent tile fill (chamfered corners, keeps pixel art crisp underneath)
	for py: int in range(lo + 2, hi - 1):
		for px: int in range(lo + 2, hi - 1):
			var corner := (px == lo + 2 or px == hi - 2) and (py == lo + 2 or py == hi - 2)
			if not corner:
				img.set_pixel(px, py, wash)

	# 2. Delicate dotted inner hairline connecting the 4 ornate brackets (matching HUD OrnateFrame)
	for p: int in range(lo + 7, hi - 6):
		if p % 2 == 0:
			img.set_pixel(p, lo + 1, hair)
			img.set_pixel(p, hi - 1, hair)
			img.set_pixel(lo + 1, p, hair)
			img.set_pixel(hi - 1, p, hair)

	# 3. Four crisp L-shaped ornate 32-bit pixel corner brackets with full 1px dark contrast halo
	var arm := 6
	var corners := [
		[lo, lo, 1, 1],
		[hi, lo, -1, 1],
		[lo, hi, 1, -1],
		[hi, hi, -1, -1]
	]
	# First lay dark 1px contrast outline on ALL sides of each bracket so all 4 corners pop over bright lamps & wood!
	for item: Array in corners:
		var cx: int = item[0]
		var cy: int = item[1]
		var sx: int = item[2]
		var sy: int = item[3]
		for k: int in range(-1, arm + 1):
			for o: int in [-1, 0, 1]:
				var hx := cx + sx * k
				var hy := cy + sy * o
				if hx >= 0 and hx < 32 and hy >= 0 and hy < 32:
					img.set_pixel(hx, hy, outline)
				var vx := cx + sx * o
				var vy := cy + sy * k
				if vx >= 0 and vx < 32 and vy >= 0 and vy < 32:
					img.set_pixel(vx, vy, outline)
	# Then lay crisp brass/cyan bracket arms + weighted inner corner pixel + jewel tip
	for item: Array in corners:
		var cx: int = item[0]
		var cy: int = item[1]
		var sx: int = item[2]
		var sy: int = item[3]
		for k: int in range(1, arm):
			var col := bright if k <= 3 else mid
			img.set_pixel(cx + sx * k, cy, col)
			img.set_pixel(cx, cy + sy * k, col)
		img.set_pixel(cx, cy, tip)
		img.set_pixel(cx + sx, cy + sy, bright)
	return ImageTexture.create_from_image(img)

static func point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))

static func feet(cell: Vector2) -> Vector2:
	return (cell + Vector2(.5, .92)) * TILE

func ground_position(at: Vector2) -> Vector2:
	# Eight treads rise between rows 25 and 30. Keep movement and interactions
	# on their logical tiles while drawing the party on the same plane as the deck.
	if south_rise == 0.0:
		return at
	var tile := at / TILE
	if Rect2(18,30,14,3).has_point(tile):
		return at - Vector2(0.0, south_rise)
	if not Rect2(18,25,3,5).has_point(tile):
		return at
	var tread := inverse_lerp(25.0, 30.0, tile.y) * 8.0
	var height := (floorf(tread) + smoothstep(0.0, 0.5, fmod(tread, 1.0))) * south_rise / 8.0
	return at - Vector2(0.0, height)

func sprite(art: Texture2D, top_left: Vector2, depth: float, extent := Vector2.ZERO) -> Sprite2D:
	var result := Sprite2D.new()
	result.texture = art
	result.centered = false
	result.position = top_left.round()
	result.z_index = roundi(depth * 2.0)
	if extent != Vector2.ZERO:
		result.scale = extent / art.get_size()
	world.add_child(result)
	return result

func add_art(asset: Dictionary, art_name: String) -> Sprite2D:
	var art: Texture2D = load("res://content/" + art_name + ".png")
	if asset.has("region"):
		var region: Array = asset.region
		var cropped_art := AtlasTexture.new()
		cropped_art.atlas = art
		cropped_art.region = Rect2(region[0], region[1], region[2], region[3])
		cropped_art.filter_clip = true
		art = cropped_art
	if asset.has("contact_width"):
		var width := float(asset.contact_width) + 6.0
		var height := clampf(width*.2,6.0,14.0)
		var foot := point(asset.at) + Vector2(float(asset.extent[0])*.5,asset.extent[1])
		var shadow := sprite(shadow_texture,foot-Vector2(width*.5,height*.77),-1.0,Vector2(width,height))
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var node := sprite(art, point(asset.at), asset.depth,
		point(asset.get("extent", [0,0])))
	node.flip_h = asset.get("flip_h", false)
	if asset.has("region"):
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if asset.get("leaves", false):
		node.self_modulate.a = .4
	if asset.has("thread"):
		var thread := Line2D.new()
		thread.default_color = Color("#b99b71")
		thread.width = 1.0
		thread.z_index = node.z_index - 1
		thread.add_point(Vector2(asset.thread[0], asset.thread[1]))
		thread.add_point(Vector2(asset.thread[0], asset.thread[2]))
		world.add_child(thread)
	return node

func static_light(at: Vector2, radius: float, strength: float, depth: float) -> Sprite2D:
	var glow := sprite(glow_texture, at - Vector2.ONE * radius, depth, Vector2.ONE * radius * 2.0)
	glow.self_modulate.a = strength
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = blend
	return glow

var bridge_mist: Array[ShaderMaterial] = []
var woodland_mist: Array[ShaderMaterial] = []

func add_bridge_mist(id: String, bounds: Rect2, phase: float, uphill := false) -> void:
	var depth := roundi((bounds.end.y - 54.0) * 2.0) if uphill else int(map_size.y * 2.0)
	var material := mist_patch(id,bounds,phase,depth)
	material.set_shader_parameter("uphill", uphill)
	bridge_mist.append(material)

func add_woodland_mist(id: String, bounds: Rect2, phase: float, root_y: int, wind: Vector2) -> void:
	var material := mist_patch(id,bounds,phase,root_y * 2)
	material.set_shader_parameter("woodland", wind)
	woodland_mist.append(material)

func mist_patch(id: String, bounds: Rect2, phase: float, depth: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/village_bridge_mist.gdshader")
	material.set_shader_parameter("patch_size", bounds.size)
	material.set_shader_parameter("wind_phase", phase)
	material.set_shader_parameter("calm", float(reduced_motion))
	var bank := ColorRect.new()
	bank.name = id
	bank.position = bounds.position
	bank.size = bounds.size
	bank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bank.z_index = depth
	bank.material = material
	world.add_child(bank)
	return material

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	for mist in bridge_mist:
		mist.set_shader_parameter("calm", float(value))
	for mist in woodland_mist:
		mist.set_shader_parameter("calm", float(value))
	atmosphere.set_shader_parameter("calm", float(reduced_motion))
	if water_material != null:
		water_material.set_shader_parameter("calm", float(reduced_motion))

func draw_water(map: Dictionary, rainy: bool) -> void:
	water_material = null
	if map.has("east_river"):
		water_material = preload("res://scripts/village_nature.gd").draw_river(world, map.east_river, rainy, reduced_motion)
		return
	if map.water.is_empty():
		return
	var width := int(map.width)
	var height := int(map.height)
	var mask := Image.create_empty(width, height, false, Image.FORMAT_L8)
	for index: float in map.water:
		var cell := int(index)
		mask.set_pixel(cell % width, floori(float(cell) / width), Color.WHITE)
	var ripples := sprite(ImageTexture.create_from_image(mask), Vector2.ZERO, -1.0, map_size)
	ripples.name = "WaterShimmer"
	var shimmer := ShaderMaterial.new()
	shimmer.shader = WATER
	shimmer.set_shader_parameter("grid_size", Vector2(width, height))
	shimmer.set_shader_parameter("calm", float(reduced_motion))
	water_material = shimmer
	ripples.material = shimmer

func build_tilemap_layers(map: Dictionary) -> void:
	add_tile_layers(map.tilemap)
	if map.has("tilemap_detail"):
		add_tile_layers(map.tilemap_detail)

func add_tile_layers(tm: Dictionary) -> void:
	var tsize := int(tm.get("tile_size", 32))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(tsize, tsize)
	for src_entry: Dictionary in tm.sources:
		var src_id := int(src_entry.id)
		var tex: Texture2D = load("res://content/" + str(src_entry.atlas) + ".png")
		var atlas_src := TileSetAtlasSource.new()
		atlas_src.texture = tex
		atlas_src.texture_region_size = Vector2i(tsize, tsize)
		var cols := floori(tex.get_width() / float(tsize))
		var rows := floori(tex.get_height() / float(tsize))
		for ay: int in range(rows):
			for ax: int in range(cols):
				atlas_src.create_tile(Vector2i(ax, ay))
		tile_set.add_source(atlas_src, src_id)
	for layer_entry: Dictionary in tm.layers:
		var layer_node := TileMapLayer.new()
		layer_node.name = "TileLayer_" + str(layer_entry.get("name", "Base"))
		layer_node.tile_set = tile_set
		layer_node.z_index = int(layer_entry.get("z", -4))
		layer_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if tsize > TILE:
			layer_node.scale = Vector2.ONE * (float(TILE) / tsize)
			layer_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		for cell_data: Array in layer_entry.cells:
			layer_node.set_cell(
				Vector2i(int(cell_data[0]), int(cell_data[1])),
				int(cell_data[2]),
				Vector2i(int(cell_data[3]), int(cell_data[4]))
			)
		world.add_child(layer_node)

func add_save_marker(id: String, anchor: Vector2) -> void:
	var marker := Sprite2D.new()
	marker.position = anchor.round()
	marker.z_index = roundi((map_size.y + 2.0) * 2.0)
	marker.set_meta("save_marker", true)
	world.add_child(marker)
	markers[id] = marker

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(-20, -18)
	badge.custom_minimum_size.x = 40
	badge.add_theme_stylebox_override("panel", GameHUD.pill_skin(Color("#101e25"), Color("#ebd091"), 2, 4, 1))
	var label := Label.new()
	label.text = "存档"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", GameHUD.FONT)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", GameHUD.GOLD_BRIGHT)
	badge.add_child(label)
	marker.add_child(badge)

func rebuild(map: Dictionary, zone: Dictionary, rules: StoryRules, completed: Callable, stage_zone := "") -> void:
	var state: Dictionary = rules.state if stage_zone.is_empty() else rules.state.merged({"zone":stage_zone},true)
	var step: String = state.get("linear_step", "")
	if state.zone != current_zone_id or step != staged_step:
		current_zone_id = state.zone
		staged_step = step
		actor_facings.clear()
		inspecting_rubble = false
	is_outdoor = state.zone not in INDOOR_ZONES
	for child: Node in world.get_children():
		world.remove_child(child)
		child.queue_free()
	actors.clear()
	crane_twins.clear()
	markers.clear()
	ghost_nodes.clear()
	boarding_stage = false
	railway = null
	studio_glimpse = null
	glimpse_time = -1.0
	if state.zone == "village-upper" and state.get("linear_step") == "search_riku" and rules.active_era() == "0716" and not rules.flag("linearStudioGlimpsed"):
		var glimpse_at := feet(Vector2(17, 9))
		studio_glimpse = sprite(actor_frame(1, 2), glimpse_at - Vector2(18, 56), glimpse_at.y, Vector2(36, 56))
		studio_glimpse.hide()
	ghost_fade = 1.0
	ghost_fading = false
	ghost_agitated = 0.0
	map_size = Vector2(map.width, map.height) * TILE
	south_rise = float(map.get("south_rise_tiles", 0)) * TILE
	atmosphere.set_shader_parameter("rain", 1.0 if is_outdoor else 0.0)
	if map.has("tilemap"):
		build_tilemap_layers(map)
		if map.has("signs"): StoryRules.Campus.mount_signs(world,map)
		if rules.linear_active() and state.zone in ["town",StoryRules.Terraces.SLOPE] and rules.active_era() == "0716":
			var wet_stone := ShaderMaterial.new()
			wet_stone.shader = preload("res://scripts/village_wet_stone.gdshader")
			for surface in ["TileLayer_Cobbles","TileLayer_SouthLanding","TileLayer_SouthCorner","TileLayer_SouthBank","TileLayer_SouthBankRim","TileLayer_Granite","TileLayer_SlopePath"]:
				var layer := world.get_node_or_null(surface) as TileMapLayer
				if layer:
					layer.material = wet_stone
	else:
		var ground: Texture2D = load("res://content/" + state.zone + "-ground.png")
		sprite(ground, Vector2.ZERO, -2.0)
	draw_water(map, rules.active_era() == "0716")
	bridge_mist.clear()
	woodland_mist.clear()
	if state.zone == StoryRules.Campus.BANK:
		StoryRules.Campus.bridge_paint(world,Vector2(16,347),4)
		add_woodland_mist("EastBankWaterMist",Rect2(0,45,274,421),1.5,66,Vector2(.26,.73))
		add_woodland_mist("EastBankBranchMist",Rect2(156,195,430,110),6.3,276,Vector2(.18,.92))
	elif rules.linear_active() and state.zone == "town":
		add_bridge_mist("SouthBridgeMist", Rect2(732,882-south_rise,420,252), 2.7)
		if not rules.flag("linearCh4BridgeOpen"):
			add_bridge_mist("EastBridgeMist", Rect2(1064,350,92,221), 7.1)
		elif step in StoryRules.SCHOOL_STEPS:
			StoryRules.Campus.bridge_paint(world,Vector2(1066,443),3)
	elif state.zone == StoryRules.Terraces.SLOPE:
		add_woodland_mist("CedarHollowMist", Rect2(250,52,640,170), 2.3, 167, Vector2(.30,.61))
		add_woodland_mist("ShoulderMist", Rect2(202,274,710,83), 7.1, 331, Vector2(.24,1.17))
		add_woodland_mist("LowBoughMist", Rect2(-74,303,710,182), 4.5, 454, Vector2(.32,.84))
		if rules.station_slope_sealed():
			add_bridge_mist("StationSlopeMist", Rect2(68,-16,312,226), 3.4, true)
	elif state.zone == "village-upper" and rules.shrine_stairs_sealed():
		add_bridge_mist("ShrineStairMist", Rect2(135,-22,274,170), 5.1, true)
	if step in StoryRules.SCHOOL_STEPS and state.zone in [StoryRules.Campus.HALL,"school-broadcast"]:
		StoryRules.Campus.dated_fittings(self,rules)
	if rules.linear_active() and state.zone in ["station","station-office","station-shed"]:
		preload("res://scripts/station_art.gd").dress_weather(world,state.zone,rules.active_era()=="0716",reduced_motion)
	carriage_air = null
	city_riders = null
	train_party = null
	if state.zone == "prologue-train" and rules.linear_active():
		var night_train := preload("res://scripts/night_train.gd")
		var fog_line: bool = night_train.on_fog_line(state.flags)
		night_train.furnish(self)
		if not fog_line:
			city_riders = night_train.new()
			city_riders.populate()
			world.add_child(city_riders)
		elif rules.flag("linearTrainArrived"):
			night_train.open_near_door(world,1.0)
		carriage_air = ColorRect.new()
		carriage_air.size = map_size
		carriage_air.z_index = roundi(map_size.y * 2)
		carriage_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mist := ShaderMaterial.new()
		mist.shader = preload("res://scripts/train_mist.gdshader")
		mist.set_shader_parameter("city_segment", not fog_line)
		mist.set_shader_parameter("skyline", preload("res://content/departure-skyline.png"))
		mist.set_shader_parameter("approach", 0.22 if fog_line else 0.0)
		mist.set_shader_parameter("arrival", 1.0 if rules.flag("linearTrainArrived") else 0.0)
		carriage_air.material = mist
		world.add_child(carriage_air)
	if state.zone == "prologue-school" and rules.linear_active():
		preload("res://scripts/classroom.gd").pin_timetable(world)
	var closed_shop: bool = state.zone == "town" and (state.get("linear_step", "") in ["aftermath", "discovery", "complete", "interlude_search"]
		or ((str(state.get("linear_step", "")).begins_with("ch3_") or step in StoryRules.SCHOOL_STEPS) and rules.active_era() == "present"))
	for entries: Array in [map.scenery, map.buildings]:
		for asset: Dictionary in entries:
			if closed_shop and asset.has("closed_region"):
				var shuttered := asset.duplicate()
				shuttered.region = asset.closed_region
				add_art(shuttered, asset.art)
			elif rules.linear_active() and asset.id == "town-east-house":
				var facade := add_art(asset,asset.art)
				var memory := step == "interlude"
				if not memory and rules.active_era() == "present":
					facade.self_modulate = Color("#95a0a7")
				var lantern_tex: Texture2D = load("res://content/veranda-folding-lantern.png") if memory else load("res://content/veranda-unlit-lantern.png")
				var display := lantern_tex.get_size() * .5
				sprite(lantern_tex,Vector2(809,302-display.y),298,display)
				if memory:
					static_light(Vector2(823,292),37,.40,303)
			else:
				add_art(asset, asset.art)
	if rules.linear_active() and state.zone == "town-workshop":
		StoryRules.Terraces.dress_workshop_charger(self, rules.workshop_phone_charging())
	for asset: Dictionary in map.props:
		if rules.linear_active() and asset.id == "town-well-strap" and state.linear_step != "discovery":
			continue
		if rules.linear_active() and asset.id == "bench-ghost-miko":
			continue
		if asset.has("eras"):
			if rules.active_era() not in asset.eras:
				continue
		elif asset.get("phase", state.phase) != state.phase:
			continue
		if asset.has("hideWhenFlag") and rules.flag(str(asset.hideWhenFlag)):
			continue
		if asset.has("showWhenFlag") and not rules.flag(str(asset.showWhenFlag)) and not (
			asset.id == "town-rubble-ribbon" and rules.flag("linearCh3AoiMissing")):
			continue
		if asset.has("hideWhenMemory") and str(asset.hideWhenMemory) in state.memories:
			continue
		var variant: bool = (rules.flag(asset.get("clearFlag", "")) or asset.get("solved", "") in state.solved
			or (asset.get("echoVariant", false) and state.phase != "echo"))
		if asset.has("closedInPresentUntil") and rules.active_era() == "present" and str(asset.closedInPresentUntil) not in state.solved:
			variant = false
		if rules.linear_active() and asset.id == "town-well-wet":
			variant = false
		var displayed_asset := asset
		if variant and asset.has("variant_region"):
			displayed_asset = asset.duplicate()
			displayed_asset.region = asset.variant_region
		var prop_node := add_art(displayed_asset, asset.variant if variant else asset.art)
		if state.zone == "prologue-school" and rules.linear_active():
			prop_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			if asset.art == "class-mio":
				preload("res://scripts/classroom.gd").mark_notebook(prop_node)
			var width: float = asset.extent[0]
			sprite(shadow_texture, Vector2(asset.at[0]-3,asset.depth-15), -1, Vector2(width+11,21))
		if asset.get("ghost", false):
			prop_node.self_modulate = Color(0.84, 0.93, 1.0, 0.38)
			prop_node.set_meta("base_y", prop_node.position.y)
			ghost_nodes.append(prop_node)
	for source: Dictionary in map.lights:
		if closed_shop and int(source.x) == 7 and int(source.y) == 8:
			continue
		if ((source.get("clockwork", false) and "tower" not in state.solved)
			or (source.get("shrine", false) and "shrine" not in state.solved)
			or (source.get("bridge", false) and "bridge-crossing" not in state.seen)):
			continue
		static_light(feet(Vector2(source.x, float(source.y) - .35)), float(source.get("radius", 1.6)) * TILE,
			float(source.get("power", .23)), map_size.y + 1)
	for object: Dictionary in zone.objects:
		if not rules.visible_object(object):
			continue
		if object.has("character"):
			var anchor := ground_position(feet(Vector2(object.x, object.y)))
			var char_index := int(object.character)
			var is_ghost_actor: bool = object.get("ghostActor", false) == true
			var dir: int = int(actor_facings.get(object.id, object.get("facing", 0)))
			actor_facings[object.id] = dir
			var frame := TrainCast.frame(TrainCast.Pose.AOI_SIT) if object.get("seated", false) else actor_frame(char_index, clampi(dir, 0, 3))
			var frame_size := frame.get_size()
			var extent := Vector2(ACTOR_HEIGHT * (frame_size.x / frame_size.y), ACTOR_HEIGHT)
			var npc_reflect: Sprite2D = null
			if is_outdoor and not is_ghost_actor:
				npc_reflect = sprite(frame, anchor - Vector2(extent.x * .5, -2.0), anchor.y - 2.0, extent)
				npc_reflect.flip_v = true
				npc_reflect.scale.y *= 0.48
				npc_reflect.self_modulate = Color(0.74, 0.84, 0.96, 0.17)
			var shadow: Sprite2D = null
			if not is_ghost_actor:
				shadow = sprite(shadow_texture, anchor - Vector2(10, 4), anchor.y - 1.0)
			var npc := sprite(frame, anchor - Vector2(extent.x * .5, extent.y), anchor.y, extent)
			if STRIDES.has(char_index):
				npc.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				if npc_reflect:
					npc_reflect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			if is_ghost_actor:
				npc.self_modulate = Color(0.84, 0.93, 1.0, 0.44)
				npc.set_meta("base_x", npc.position.x)
				npc.set_meta("base_y", npc.position.y)
				ghost_nodes.append(npc)
			else:
				actors[object.id] = {"sprite": npc, "reflect": npc_reflect, "shadow": shadow, "character": char_index, "anchor": anchor, "seated": object.get("seated", false)}
		var hide_marker_in_fog := rules.in_fog_hunt() and not rules.is_fog_target(str(object.get("action", "")))
		if not hide_marker_in_fog and not completed.call(object) and object.get("mark", "") != "scenery":
			var anchor := ground_position(point(object.focusAt))
			if object.get("mark") == "save":
				add_save_marker(object.id, anchor)
				continue
			if object.has("character"):
				anchor.y -= ACTOR_HEIGHT
			var is_exit: bool = object.get("mark") == "exit"
			var exit_dir := 0
			var exit_locked := false
			if is_exit:
				var pinfo := exit_portal_info(state.zone, map, object)
				exit_dir = int(pinfo.dir)
				if pinfo.is_edge and map.get("draw_exit_fade",true):
					add_exit_fade(object, pinfo, is_outdoor or state.zone == "tower")
				var target_zone: String = str(object.get("action", "")).trim_prefix("go-")
				if not target_zone.is_empty() and rules.maps.has(target_zone):
					exit_locked = not rules.can_visit(target_zone)
				if state.zone == "prologue-school" and rules.linear_active():
					exit_locked = not rules.flag("proAgreed")
				anchor.x = clampf(anchor.x, 12.0, map_size.x - 12.0)
				anchor.y = clampf(anchor.y, 12.0, map_size.y - 12.0)
			var half_sz := 8.5 if is_exit else 6.5
			var base_pos := (anchor - Vector2(half_sz, half_sz)).round()
			var init_tex: ImageTexture = exit_arrow_frames[exit_dir][0] if is_exit else star_frames[0]
			var marker := sprite(init_tex, base_pos, map_size.y + 2)
			marker.set_meta("phase", anchor.x * .07 + anchor.y * .03)
			marker.set_meta("base_pos", base_pos)
			marker.set_meta("is_exit", is_exit)
			marker.set_meta("exit_dir", exit_dir)
			marker.set_meta("exit_locked", exit_locked)
			marker.set_meta("interaction_cells", object.cells)
			var halo := Sprite2D.new()
			halo.texture = glow_texture
			halo.centered = true
			halo.position = Vector2(half_sz, half_sz)
			var halo_size := 22.0 if is_exit else 20.0
			halo.scale = Vector2.ONE * (halo_size / glow_texture.get_size().x)
			halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			halo.z_as_relative = true
			halo.z_index = -1
			var add_mat := CanvasItemMaterial.new()
			add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			halo.material = add_mat
			halo.self_modulate = Color(0.44, 0.86, 0.98, 0.14 if exit_locked else 0.28) if is_exit else Color(1.0, 0.82, 0.42, 0.28)
			marker.add_child(halo)
			marker.set_meta("halo", halo)
			markers[object.id] = marker
	focus_ring = Node2D.new()
	focus_ring.z_index = roundi((map_size.y + 2.0) * 2.0)
	world.add_child(focus_ring)
	focus_glow = Sprite2D.new()
	focus_glow.texture = glow_texture
	focus_glow.centered = true
	focus_glow.position = Vector2(0.0, -10.44)
	focus_glow.scale = Vector2.ONE * (36.0 / glow_texture.get_size().x)
	focus_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var fg_mat := CanvasItemMaterial.new()
	fg_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	focus_glow.material = fg_mat
	focus_glow.self_modulate = Color(1.0, 0.84, 0.48, 0.16)
	focus_ring.add_child(focus_glow)
	focus_frame = Sprite2D.new()
	focus_frame.texture = focus_inspect_frames[0]
	focus_frame.centered = false
	focus_frame.position = Vector2(-16.0, -26.44)
	focus_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_ring.add_child(focus_frame)
	focus_ring.hide()
	npc_cue = sprite(cue_texture, Vector2.ZERO, map_size.y + 3)
	npc_cue.hide()
	# A rebuild can be drawn before the next movement tick. Never expose the
	# full stride sheet as a sprite, even for that first frame.
	var initial_pose := actor_frame(rules.controlled_actor(), int(state.facing))
	hero_reflect = sprite(initial_pose, Vector2.ZERO, 0.0)
	hero_reflect.flip_v = true
	hero_reflect.self_modulate = Color(0.76, 0.86, 0.96, 0.17)
	hero_reflect.visible = is_outdoor
	hero_shadow = sprite(shadow_texture, Vector2.ZERO, 0.0)
	hero = sprite(initial_pose, Vector2.ZERO, 0.0)
	if step == "interlude":
		for child: int in 2:
			var anchor := Vector2(855 + child * 46,305)
			var pose := cropped(CRANE_TWINS, 2, 2, child, 0)
			var twin := sprite(pose, anchor - Vector2(20, 43), anchor.y)
			crane_twins.append(twin)
	if step == "interlude" or (step == "interlude_search" and not rules.flag("linearInterludeHeardSaya") and state.zone == "town"):
		set_cinematic_focus(true, StoryRules.Terraces.EAVES_FOCUS, 2.05, true)
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hero_reflect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lamp = sprite(cropped(LAMP, 5, 1, 0, 0), Vector2.ZERO, 0.0)
	light = static_light(Vector2.ZERO, 52.0, 0.0, map_size.y + 1)
	vfx = VfxLayer.new()
	world.add_child(vfx)
	vfx.configure(map_size)
	walk_phase = 0.0

func show_crane_pose(child: int, pose: int) -> void:
	crane_twins[child].texture = cropped(CRANE_TWINS, 2, 2, child, pose)

func play_vfx(kind: String, cell: Vector2, scale_mul := 1.0, tint_col := Color.WHITE) -> void:
	if not is_instance_valid(vfx):
		return
	var pos := ground_position(feet(cell)) - Vector2(0.0, 18.0)
	var z_val := roundi((map_size.y + 5.0) * 2.0)
	vfx.burst(kind, pos, scale_mul, tint_col, z_val, reduced_motion)

func set_seated(active: bool, anchor := Vector2.ZERO, from_cell := Vector2.ZERO, instant := false) -> void:
	var was_seated := seated
	var prev_anchor := seat_anchor
	seated = active
	if active:
		seat_anchor = anchor
		seat_from = feet(from_cell) if from_cell != Vector2.ZERO else anchor
		seat_blend = 1.0 if (instant or reduced_motion) else 0.0
		stand_blend = 1.0
		cam_smooth_timer = 0.0 if (instant or reduced_motion) else 0.65
	else:
		if was_seated and not instant and not reduced_motion:
			stand_from = prev_anchor
			stand_blend = 0.0
			cam_smooth_timer = 0.55
		else:
			stand_blend = 1.0
			cam_smooth_timer = 0.0
		seat_anchor = Vector2.ZERO
		seat_blend = 1.0

func render_scale() -> float:
	return get_viewport_rect().size.x / REFERENCE_WIDTH

func set_cinematic_focus(active: bool, world_pos := Vector2.ZERO, zoom_level := 1.18, instant := false) -> void:
	cam_override_active = active
	cam_override = world_pos
	target_zoom = BASE_ZOOM.x if reduced_motion else zoom_level
	cam_snap_pending = instant or reduced_motion
	if cam_snap_pending:
		camera.zoom = Vector2.ONE * target_zoom * render_scale()
		cam_smooth_timer = 0.0
	else:
		cam_smooth_timer = maxf(cam_smooth_timer, 0.85)

func set_dread(amount: float, instant := false) -> void:
	dread_target = clampf(amount, 0.0, 1.0)
	if instant or reduced_motion:
		dread_mix = dread_target
		atmosphere.set_shader_parameter("dread", dread_mix)

func set_curtain(amount: float, instant := false) -> void:
	curtain_target = clampf(amount, 0.0, 1.0)
	if instant or reduced_motion:
		curtain_mix = curtain_target
		atmosphere.set_shader_parameter("curtain", curtain_mix)

func set_fog_hunt(active: bool, instant := false) -> void:
	fog_hunt_target = 1.0 if active else 0.0
	if instant or reduced_motion:
		fog_hunt_mix = fog_hunt_target
		atmosphere.set_shader_parameter("fog_hunt", fog_hunt_mix)

func set_blackout(amount: float, instant := false) -> void:
	blackout_target = clampf(amount, 0.0, 1.0)
	if instant or reduced_motion:
		blackout_mix = blackout_target
		atmosphere.set_shader_parameter("blackout", blackout_mix)

func show_south_rockfall(props: Array) -> void:
	for prop: Dictionary in props:
		if not str(prop.id).begins_with("sw-rockslide"): continue
		var stone := add_art(prop, prop.art)
		stone.name = str(prop.id)
		stone.self_modulate = Color("#a5927a")
		if not reduced_motion:
			var rest := stone.position
			stone.position += Vector2(14 if prop.id == "sw-rockslide-bot" else 7, -22)
			stone.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).tween_property(stone, "position", rest, .24)

func pulse_shake(amount := 2.0) -> void:
	if not reduced_motion:
		cam_shake = maxf(cam_shake, amount)

# Two fleeting poses, with no world object, focus prompt or collision.
# Return true once, when the player reaches the open street below the maple.
func update_studio_glimpse(cell: Vector2, dt: float) -> bool:
	if studio_glimpse == null:
		return false
	var started := glimpse_time < 0.0
	if started:
		if cell.y > 9 or cell.y < 6 or cell.x < 12 or cell.x > 19:
			return false
		glimpse_time = 0.0
		studio_glimpse.show()
	var previous := glimpse_time
	glimpse_time += dt
	if reduced_motion or cell.distance_to(Vector2(17, 9)) < 1.6:
		glimpse_time = maxf(glimpse_time, 1.2)
	if previous < 1.2 and glimpse_time >= 1.2:
		studio_glimpse.texture = actor_frame(1, 3)
		var at := feet(Vector2(20, 8))
		studio_glimpse.position = (at - Vector2(18, 56)).round()
		studio_glimpse.z_index = roundi(at.y * 2.0)
	var at_window := glimpse_time >= 1.2
	var t := glimpse_time - 1.2 if at_window else glimpse_time
	var duration := 1.8 if at_window else 1.2
	if t >= duration or (at_window and cell.distance_to(Vector2(20, 8)) < 1.6):
		studio_glimpse.hide()
		studio_glimpse.queue_free()
		studio_glimpse = null
	else:
		var fade := smoothstep(0.0, 0.3, t) * smoothstep(0.0, 0.46, duration - t)
		studio_glimpse.self_modulate = Color(0.93, 1.11, 1.36, 0.58 * fade)
	return started

func agitate_ghosts(level: float) -> void:
	ghost_agitated = clampf(level, 0.0, 1.0)

func dissolve_ghosts() -> void:
	ghost_fading = true
	if reduced_motion:
		ghost_fade = 0.0
		for ghost: Sprite2D in ghost_nodes:
			if is_instance_valid(ghost):
				ghost.visible = false

func reset_cinematics() -> void:
	cam_override_active = false
	inspecting_rubble = false
	cam_snap_pending = false
	boarding_stage = false
	target_zoom = BASE_ZOOM.x
	camera.zoom = BASE_ZOOM * render_scale()
	cam_smooth_timer = 0.0
	cam_shake = 0.0
	dread_target = 0.0
	dread_mix = 0.0
	curtain_target = 0.0
	curtain_mix = 0.0
	set_blackout(0.0, true)
	ghost_agitated = 0.0
	ghost_fading = false
	ghost_fade = 1.0
	atmosphere.set_shader_parameter("dread", 0.0)
	atmosphere.set_shader_parameter("curtain", 0.0)

func face_actor(id: String, direction: int) -> void:
	var dir := clampi(direction, 0, 3)
	actor_facings[id] = dir
	if not actors.has(id):
		return
	var entry: Dictionary = actors[id]
	if entry.get("seated", false): return
	var tex := actor_frame(int(entry.character), dir)
	var npc: Sprite2D = entry.sprite
	if is_instance_valid(npc):
		npc.texture = tex
	var refl: Variant = entry.get("reflect")
	if refl != null and is_instance_valid(refl):
		(refl as Sprite2D).texture = tex

## Move the sprite, shadow and lamp anchor together during a dialogue or a locked shot.
func walk_actor(id: String, cells: Array, end_facing: int, seconds: float, instant: bool, after := Callable()) -> void:
	var actor: Dictionary = actors[id]
	var npc: Sprite2D = actor.sprite
	var previous: Tween = actor.get("walk")
	if previous and previous.is_valid():
		previous.kill()
	var path := Curve2D.new()
	for cell in cells:
		path.add_point(ground_position(feet(Vector2(cell))))
	var length := path.get_baked_length()
	var character := int(actor.character)
	if character == 7: cache_saya_walk()
	var pose := func(distance: float):
		var foot := path.get_point_position(0) if length == 0.0 else path.sample_baked(distance)
		var dir := end_facing
		var tex: Texture2D
		if distance < length:
			var heading := path.sample_baked(minf(distance + 1.0, length)) - foot
			dir = (2 if heading.x > 0 else 1) if absf(heading.x) > absf(heading.y) else (0 if heading.y > 0 else 3)
			if character == 7:
				tex = saya_frames[dir * 5 + 1 + int(distance / 5.0) % 4]
			else:
				tex = party_frame(character, dir, 1 + int(distance / 2.0) % (MIO_FRAME_COUNT - 1))
		else:
			tex = actor_frame(character, end_facing)
		actor.anchor = foot
		actor_facings[id] = dir
		npc.texture = tex
		npc.scale = Vector2.ONE * ACTOR_HEIGHT / tex.get_height()
		npc.position = (foot - Vector2(tex.get_width() * npc.scale.x * .5, ACTOR_HEIGHT)).round()
		npc.z_index = roundi(foot.y * 2.0)
		actor.shadow.position = (foot - Vector2(10,4)).round()
		actor.shadow.z_index = npc.z_index - 2
		if is_instance_valid(actor.reflect):
			actor.reflect.texture = tex
			actor.reflect.scale = npc.scale * Vector2(1, .48)
			actor.reflect.position = Vector2(npc.position.x, foot.y + 2).round()
			actor.reflect.z_index = npc.z_index - 3
		if markers.has(id):
			markers[id].set_meta("base_pos", (foot - Vector2(6.5, ACTOR_HEIGHT + 6.5)).round())
	if instant or seconds <= 0.0:
		pose.call(length)
		if after.is_valid():
			after.call()
		return
	pose.call(0.0)
	var walk := npc.create_tween()
	actor["walk"] = walk
	walk.tween_method(pose, 0.0, length, seconds)
	if after.is_valid():
		walk.tween_callback(after)

func mist_train(instant: bool) -> void:
	var mist := carriage_air.material as ShaderMaterial
	mist.set_shader_parameter("approach", 1.0)
	if instant:
		mist.set_shader_parameter("arrival",1.0)
	else:
		carriage_air.create_tween().tween_property(mist,"shader_parameter/arrival",1.0,2.0)

func train_approach(amount: float) -> void:
	if is_instance_valid(carriage_air):
		var mist := carriage_air.material as ShaderMaterial
		mist.set_shader_parameter("approach", clampf(amount, 0.0, 1.0))

func seat_train_party() -> void:
	if is_instance_valid(train_party):
		return
	train_party = preload("res://scripts/night_train.gd").seat_party(world)
	for actor: Dictionary in actors.values():
		actor.sprite.hide()
		actor.shadow.hide()
	hero.hide()
	hero_shadow.hide()
	set_focus("",Vector2i.ZERO)
	set_cinematic_focus(true,Vector2(423,162),1.82,true)

func stage_boarding_platform(rules: StoryRules) -> void:
	var layout := preload("res://scripts/station_art.gd").departure_platform()
	rebuild(layout,{"objects":[]},rules,func(_o): return true,"departure-platform")
	boarding_stage = true
	atmosphere.set_shader_parameter("rain",0.0)
	stage_railway(false,Vector2.ZERO)
	set_cinematic_focus(true,Vector2(546,224),1.28,true)
	update_view(Vector2(17,9),3,-1.0,rules,0.0)

func stage_railway(arriving: bool, hero_at: Vector2) -> void:
	railway = preload("res://scripts/linear_railway.gd").new()
	world.add_child(railway)
	railway.stage(self,arriving,hero_at)
	if arriving:
		for actor: Dictionary in actors.values():
			for part in ["sprite","shadow","reflect"]:
				if is_instance_valid(actor[part]): actor[part].hide()
		set_cinematic_focus(true,Vector2(504,219),1.16,true)

func finish_railway() -> void:
	railway.hide()
	railway.queue_free()
	railway = null
	for actor: Dictionary in actors.values():
		for part in ["sprite","shadow","reflect"]:
			if is_instance_valid(actor[part]): actor[part].show()

func stage_charm(player: Vector2i, instant: bool) -> Callable:
	var actor: Dictionary = actors["pro-aoi"]
	var npc: Sprite2D = actor.sprite
	var offset_origin: Vector2 = npc.position - actor.anchor
	# Detour through the empty aisle if Mio is standing to Riku's right.
	var detour := player == Vector2i(9,5)
	var path := Curve2D.new()
	path.add_point(actor.anchor)
	if detour:
		path.add_point(feet(Vector2(11,6)))
		path.add_point(feet(Vector2(7,6)))
	path.add_point(feet(Vector2(7.12 if detour else 8.88,5)))
	var length := path.get_baked_length()
	set_focus("",Vector2i.ZERO)
	for id in ["pro-aoi","pro-riku"]:
		if markers.has(id):
			markers[id].hide()
			markers[id].get_meta("halo").hide()
			markers.erase(id)
	face_actor("pro-riku",1 if detour else 2)
	var charm := Node2D.new()
	world.add_child(charm)
	charm.position = feet(Vector2(8,5)) + Vector2(-11 if detour else 11,-21)
	charm.z_index = npc.z_index + 1
	charm.hide()
	charm.draw.connect(func():
		charm.draw_line(Vector2(0,-6),Vector2.ZERO,Color("#b6514c"),1.0)
		charm.draw_rect(Rect2(-4,-2.5,8,5),Color("#322738"))
		charm.draw_rect(Rect2(-3,-2,6,4),Color("#92a7ad"))
		charm.draw_circle(Vector2.ZERO,2.2,Color("#354051")))
	var star := Polygon2D.new()
	star.polygon = PackedVector2Array([Vector2(0,-2),Vector2(.5,-.5),Vector2(1.6,0),
		Vector2(.5,.5),Vector2(0,2),Vector2(-.5,.5),Vector2(-1.6,0),Vector2(-.5,-.5)])
	star.color = Color("#ffe7a1")
	charm.add_child(star)
	var move := func(distance: float):
		var anchor := path.sample_baked(distance)
		var heading := path.sample_baked(distance+1) - anchor
		var dir := (3 if heading.y < 0 else 0) if absf(heading.y)>absf(heading.x) else 1
		npc.texture = actor_frame(8,2 if detour else 1) if distance>=length else party_frame(8,dir,1+int(distance/4)%24)
		npc.position = (anchor + offset_origin).round()
		npc.z_index = roundi(anchor.y*2.0)
		actor.shadow.position = (anchor-Vector2(10,4)).round()
		actor.shadow.z_index = npc.z_index-2
	var walk: Tween
	if instant:
		move.call(length)
	else:
		walk = npc.create_tween()
		walk.tween_method(move,0.0,length,length/156.0)
	return func(line: int):
		if line == 1:
			if walk and walk.is_valid():
				walk.kill()
			move.call(length)
			charm.show()
		if line == 2 and not instant:
			star.create_tween().tween_property(star,"rotation",PI,0.6)
			var reach := npc.create_tween()
			var rest := npc.position
			reach.tween_property(npc,"position",rest+Vector2(4 if detour else -4,0),0.18)
			reach.tween_interval(0.25)
			reach.tween_property(npc,"position",rest,0.23)

func step_into_light(id: String, player: Vector2, instant: bool) -> void:
	if not actors.has(id):
		return
	var actor: Dictionary = actors[id]
	var origin: Vector2 = actor.anchor
	var center := ground_position(feet(player))
	var side := -1.0 if origin.x < center.x else 1.0
	var dest := center + Vector2(side * 19.0, 7.0 if origin.y > center.y else -7.0)
	set_focus("", Vector2i.ZERO)
	if markers.has(id):
		var mark: Sprite2D = markers[id]
		mark.hide()
		var halo = mark.get_meta("halo", null)
		if is_instance_valid(halo):
			halo.hide()
		markers.erase(id)
	var npc: Sprite2D = actor.sprite
	var start := npc.position
	# Run inside the response line. Advancing early frees the sprite and its bound tween.
	var move := func(t: float):
		var anchor := origin.lerp(dest, t)
		var rise := absf(sin(t * TAU)) * 1.5
		npc.position = (start + anchor - origin - Vector2(0, rise)).round()
		npc.z_index = roundi(anchor.y * 2)
		actor.shadow.position = (anchor - Vector2(10, 4)).round()
		actor.shadow.z_index = npc.z_index - 2
		if actor.reflect:
			actor.reflect.position = Vector2(npc.position.x, anchor.y + 2).round()
			actor.reflect.z_index = npc.z_index - 3
		if t >= 1.0:
			face_actor(id, 1 if side > 0 else 2)
	if instant:
		move.call(1.0)
	else:
		npc.create_tween().tween_method(move, 0.0, 1.0, 0.40).set_trans(Tween.TRANS_SINE)

func set_interaction_marks_visible(enabled: bool) -> void:
	if not enabled:
		set_focus("", Vector2i.ZERO)
	for marker: Sprite2D in markers.values():
		marker.modulate.a = 1.0 if enabled else 0.0

func set_focus(id: String, cell: Vector2i, is_character := false, kind := "inspect", art_center := Vector2.INF) -> void:
	focus_id = id
	focus_kind = kind
	focus_ring.visible = not id.is_empty()
	if focus_ring.visible:
		focus_ring.position = ground_position(feet(Vector2(cell))) - Vector2(0, 3)
		if art_center.is_finite():
			focus_ring.position = ground_position(art_center) - focus_glow.position
		focus_ring.z_index = roundi((map_size.y + 2.0) * 2.0)
		var is_exit := kind == "exit"
		if is_instance_valid(focus_frame):
			focus_frame.texture = focus_exit_frames[0] if is_exit else focus_inspect_frames[0]
		if is_instance_valid(focus_glow):
			focus_glow.self_modulate = Color(0.56, 0.88, 0.96, 0.16) if is_exit else Color(1.0, 0.84, 0.48, 0.16)
	if is_instance_valid(npc_cue):
		npc_cue.visible = is_character and actors.has(id)
		if npc_cue.visible:
			var anchor: Vector2 = actors[id].anchor
			npc_cue.set_meta("base_pos", (anchor - Vector2(8.0, ACTOR_HEIGHT + 13.0)).round())
			npc_cue.position = npc_cue.get_meta("base_pos")
			npc_cue.z_index = roundi((map_size.y + 3.0) * 2.0)

func begin_arrival() -> void:
	arrival = 0.0 if reduced_motion else 1.0

static func actor_frame(character: int, direction: int) -> AtlasTexture:
	if STRIDES.has(character):
		return cropped(STRIDES[character], MIO_FRAME_COUNT, 4, 0, direction)
	if character == 7:
		return cropped(saya_palette(), 1, 4, 0, direction)
	if character >= FIRST_NPC_INDEX and character < FIRST_NPC_INDEX + NPC_COLS:
		return cropped(NPC_ACTORS, NPC_COLS, 4, character - FIRST_NPC_INDEX, direction)
	return cropped(ACTORS, ACTOR_COLS, 4, character, direction)

# Cache the same hair palette for stationary NPCs, reflections and party_walk.
# In the 72 x 112 poses, protect the face and collar below the fringe.
static var saya_sheet: Texture2D

static func saya_palette() -> Texture2D:
	if saya_sheet != null:
		return saya_sheet
	var sheet := NPC_ACTORS.get_image().get_region(Rect2i((7 - FIRST_NPC_INDEX) * 72, 0, 72, 448))
	for direction in 4:
		for y in range(8, 69):
			for x in range(3, 69):
				if direction == 0 and y >= 38 and abs(x - 36) <= 9:
					continue
				var side_x := 71 - x if direction == 2 else x
				if direction in [1, 2] and y >= 34 and side_x <= (33 if y < 50 else 44):
					continue
				var row := direction * 112 + y
				var ink := sheet.get_pixel(x, row)
				# Muted russet only. Keep the dark outline, teal bow, skin and knit.
				if ink.a == 0 or ink.r8 > 203 or ink.r8 - ink.g8 < 16 or abs(ink.g8 - ink.b8) > 24:
					continue
				var light := smoothstep(0.22, 0.66, ink.r)
				ink.r += 0.17 * light
				ink.g += 0.178 * light
				ink.b += 0.068 * light
				sheet.set_pixel(x, row, ink)
	saya_sheet = ImageTexture.create_from_image(sheet)
	return saya_sheet

static func cropped(sheet: Texture2D, columns: int, rows: int, col: int, row: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	var size := sheet.get_size() / Vector2(columns, rows)
	atlas.region = Rect2(Vector2(col, row) * size, size)
	atlas.filter_clip = true
	return atlas

static func stride_frames(actor: int) -> Array[Texture2D]:
	var poses: Array[Texture2D] = []
	for facing: int in range(4):
		for frame: int in range(MIO_FRAME_COUNT):
			poses.append(cropped(STRIDES[actor], MIO_FRAME_COUNT, 4, frame, facing))
	return poses

func cache_saya_walk() -> void:
	if not saya_frames.is_empty(): return
	for facing in 4:
		for pose in 5: saya_frames.append(cropped(SAYA_FOLLOW, 5, 4, pose, facing))

func party_frame(actor: int, direction: int, frame: int) -> Texture2D:
	if not party_frames.has(actor):
		if STRIDES.has(actor):
			party_frames[actor] = stride_frames(actor)
		elif actor == 7:
			cache_saya_walk()
			party_frames[actor] = saya_frames
		elif preload("res://scripts/party_walk.gd").LEG_CUTS.has(actor):
			var poses: Array[AtlasTexture] = []
			for facing in 4: poses.append(actor_frame(actor, facing))
			party_frames[actor] = preload("res://scripts/party_walk.gd").build(poses, actor)
		else:
			return actor_frame(actor, direction)
	var frames: Array = party_frames[actor]
	var count := floori(frames.size() / 4.0)
	var pose := 0 if frame == 0 else 1 + floori((frame - 1) * (count - 1.0) / (MIO_FRAME_COUNT - 1.0))
	return frames[direction * count + pose]

func update_view(cell: Vector2, facing: int, step: float, rules: StoryRules, dt: float, walked := 0.0) -> void:
	var time := Time.get_ticks_msec() * .001
	var cur_era: String = rules.active_era()
	var after_festival := cur_era == "0716" and str(rules.state.get("linear_step","")).begins_with("ch3_")
	var is_echo: bool = cur_era != "present"
	if cur_era != previous_era:
		previous_era = cur_era
		reveal = 0.0 if reduced_motion else 1.0
		if not reduced_motion:
			cam_shake = maxf(cam_shake, 1.35)
			if is_instance_valid(vfx):
				play_vfx("sparkle", cell, 1.25, Color(1.0, 0.90, 0.62, 0.95) if is_echo else Color(0.72, 0.92, 1.0, 0.95))
	var target_tint := PRESENT
	var target_storm := 0.0
	var target_veil := Vector3(0.18, 0.123, 0.066)
	var target_wave := Vector3(0.48, 0.82, 0.94)
	var hide_player := not crane_twins.is_empty() or is_instance_valid(railway) or is_instance_valid(train_party)
	if boarding_stage:
		target_tint = Color("#dce6f2")
		target_storm = 0.0
		target_veil = Vector3(0.11, 0.13, 0.18)
	elif not crane_twins.is_empty():
		target_tint = Color("#ffe4bc")
		target_veil = Vector3(.34, .19, .085)
	elif current_zone_id == "prologue-school":
		# The preview art already contains the warm light and cool shadows.
		target_tint = Color("#fff2e7") if rules.linear_active() else PROLOGUE_SUNSET
		target_storm = 0.0
		target_veil = Vector3(0.28, 0.16, 0.06)
	elif current_zone_id == StoryRules.MioRoom.ID:
		target_tint = Color("#fcf8f2")
		target_storm = 0.0
		target_veil = Vector3(0.15, 0.15, 0.19)
	elif current_zone_id == "prologue-train":
		target_tint = PROLOGUE_TRAIN
		if carriage_air:
			var mist := carriage_air.material as ShaderMaterial
			mist.set_shader_parameter("still", reduced_motion)
			if is_instance_valid(city_riders):
				city_riders.idle(dt, reduced_motion)
				mist.set_shader_parameter("city_scroll", city_riders.city_scroll)
			target_tint = Color("#f7eddf").lerp(Color("#c9d5ef"),float(mist.get_shader_parameter("arrival")))
		target_storm = 0.0
		target_veil = Vector3(0.12, 0.135, 0.19)
	match cur_era:
		"0716":
			target_tint = ECHO_0716
			target_storm = 0.10 if after_festival else 0.62
			target_veil = Vector3(0.19, 0.115, 0.062)
			target_wave = Vector3(0.95, 0.66, 0.34)
		"0715":
			target_tint = ECHO_0715
			target_storm = 0.0
			target_veil = Vector3(0.24, 0.155, 0.072)
			target_wave = Vector3(1.0, 0.86, 0.46)
		"0712":
			target_tint = ECHO_0712
			target_storm = 0.0
			target_veil = Vector3(0.13, 0.145, 0.22)
			target_wave = Vector3(0.86, 0.84, 1.0)
		"0717":
			target_tint = ECHO_0717
			target_storm = 0.0
			target_veil = Vector3(0.24, 0.092, 0.122)
			target_wave = Vector3(0.96, 0.50, 0.58)
	fog_hunt_target = 1.0 if rules.in_fog_hunt() else 0.0
	if reduced_motion:
		memory_mix = float(is_echo)
		storm_mix = target_storm
		era_tint_vec = target_veil
		reveal = 0.0
		arrival = 0.0
		dread_mix = dread_target
		curtain_mix = curtain_target
		fog_hunt_mix = fog_hunt_target
		blackout_mix = blackout_target
		cam_shake = 0.0
		camera.zoom = BASE_ZOOM * render_scale()
		tint = target_tint
	else:
		memory_mix = move_toward(memory_mix, float(is_echo), dt * 1.7)
		storm_mix = move_toward(storm_mix, target_storm, dt * 2.4)
		era_tint_vec = era_tint_vec.lerp(target_veil, minf(1.0, dt * 4.5))
		reveal = move_toward(reveal, 0.0, dt * 0.95)
		arrival = move_toward(arrival, 0.0, dt * 3.5)
		dread_mix = move_toward(dread_mix, dread_target, dt * 1.65)
		curtain_mix = move_toward(curtain_mix, curtain_target, dt * 2.8)
		fog_hunt_mix = move_toward(fog_hunt_mix, fog_hunt_target, dt * 1.25)
		blackout_mix = move_toward(blackout_mix, blackout_target, dt * 4.8)
		cam_shake = move_toward(cam_shake, 0.0, dt * 7.5)
		var next_zoom := lerpf(camera.zoom.x, target_zoom * render_scale(), minf(1.0, dt * 4.2))
		camera.zoom = Vector2(next_zoom, next_zoom)
		tint = tint.lerp(target_tint, minf(1.0, dt * 5.0))
	atmosphere.set_shader_parameter("memory", memory_mix)
	atmosphere.set_shader_parameter("storm", storm_mix)
	atmosphere.set_shader_parameter("era_tint", era_tint_vec)
	atmosphere.set_shader_parameter("wave_color", target_wave)
	atmosphere.set_shader_parameter("reveal", reveal)
	atmosphere.set_shader_parameter("arrival", arrival)
	atmosphere.set_shader_parameter("dread", dread_mix)
	atmosphere.set_shader_parameter("curtain", curtain_mix)
	atmosphere.set_shader_parameter("fog_hunt", fog_hunt_mix)
	atmosphere.set_shader_parameter("blackout", blackout_mix)
	atmosphere.set_shader_parameter("fog_light", clampf(rules.fog_time() / 15.0, 0.0, 1.0)
		if rules.active_fog_hunt() == "riku" else 1.0)
	atmosphere.set_shader_parameter("calm", float(reduced_motion))
	world.modulate = tint
	var controlled := rules.controlled_actor()
	if controlled != previous_actor or step < 0.0:
		previous_actor = controlled
		walk_phase = 0.0
	var frame := 0
	if step >= 0.0:
		walk_phase = fposmod(walk_phase + walked / MIO_CYCLE_TILES, 1.0)
		frame = 1 + roundi(walk_phase * (MIO_FRAME_COUNT - 1)) % (MIO_FRAME_COUNT - 1)
	var stride_bounce := sin(walk_phase * TAU) if frame > 0 and not reduced_motion else 0.0
	if seated and seat_blend < 1.0:
		seat_blend = minf(1.0, seat_blend + dt / 0.34)
	if not seated and stand_blend < 1.0:
		stand_blend = minf(1.0, stand_blend + dt / 0.24)
	var anchor := ground_position(feet(cell))
	if inspecting_rubble:
		anchor += Vector2(5,-12)
	elif seated:
		var t_sit := smoothstep(0.0, 1.0, seat_blend)
		var arc_y := -sin(t_sit * PI) * 5.0
		anchor = seat_from.lerp(seat_anchor, t_sit) + Vector2(0.0, arc_y)
	elif stand_blend < 1.0:
		var t_up := smoothstep(0.0, 1.0, stand_blend)
		var arc_y := -sin(t_up * PI) * 4.0
		anchor = stand_from.lerp(anchor, t_up) + Vector2(0.0, arc_y)
	var show_sit_pose := seated and seat_blend >= 0.52
	if show_sit_pose:
		hero.texture = MIO_SIT
		var sit_scale := MIO_SEATED_HEIGHT / MIO_SIT.get_height()
		var sit_size := MIO_SIT.get_size() * sit_scale
		hero.scale = Vector2.ONE * sit_scale
		var settle := sin(clampf((seat_blend - 0.52) / 0.48, 0.0, 1.0) * PI) * 1.2
		hero.position = (anchor - Vector2(sit_size.x * .5, sit_size.y - settle)).round()
		hero.z_index = roundi((seat_anchor.y + 4.0) * 2.0)
		hero_shadow.visible = false
		hero_reflect.visible = false
	else:
		if inspecting_rubble:
			hero.texture = MIO_KNEEL
		else:
			hero.texture = hero_frames[facing * MIO_FRAME_COUNT + frame] if controlled == 0 else party_frame(controlled, facing, frame)
		var hero_tex_size := hero.texture.get_size()
		var hero_scale := ACTOR_HEIGHT / hero_tex_size.y
		var hero_width := hero_tex_size.x * hero_scale
		var hero_height := hero_tex_size.y * hero_scale
		hero.scale = Vector2(hero_scale, hero_scale)
		hero.position = (anchor - Vector2(hero_width * .5, hero_height)).round()
		hero.z_index = roundi(anchor.y * 2)
		hero_shadow.visible = not hide_player and not seated and stand_blend >= 0.6
		hero_shadow.scale = Vector2(1.0 - absf(stride_bounce) * 0.08, 1.0)
		hero_shadow.position = (anchor - Vector2(10.0 * hero_shadow.scale.x, 4.0)).round()
		hero_shadow.z_index = hero.z_index - 2
		hero_reflect.visible = is_outdoor and not hide_player and not seated and stand_blend >= 0.6
		if hero_reflect.visible:
			hero_reflect.texture = hero.texture
			hero_reflect.scale = Vector2(hero_scale, hero_scale * 0.48)
			hero_reflect.position = (anchor - Vector2(hero_width * .5, -2.0)).round()
			hero_reflect.z_index = hero.z_index - 3
	hero.visible = not hide_player
	var guarding: bool = actors.has("linear-mio") and (controlled in [6, 7, 8] or
		(controlled == 5 and rules.state.get("linear_step") == "film" and rules.flag("linearPhotoTouched")))
	lamp.visible = not hide_player and rules.flag("lampFound") and (controlled == 0 or guarding)
	var grip: Array = GRIPS.data[facing * MIO_FRAME_COUNT + frame]
	var hand := anchor + (Vector2(10, -14) if show_sit_pose else Vector2(grip[0], grip[1]))
	if inspecting_rubble:
		# The open grip is at (96,69) in the 112 px pose. The lamp hangs below it.
		hand = anchor + Vector2(20,-12)
	var holder_depth := hero.z_index
	var holder_direction := facing
	if guarding:
		holder_direction = actor_facings.get("linear-mio",0)
		holder_depth = actors["linear-mio"].sprite.z_index
		grip = GRIPS.data[holder_direction*MIO_FRAME_COUNT]
		hand = actors["linear-mio"].anchor + Vector2(grip[0],grip[1])
	var lamp_frame := 0
	if rules.flag("lantern"):
		if reduced_motion:
			lamp_frame = 2 if is_echo else 1
		else:
			lamp_frame = 2 + int(time * 7.0) % 3 if is_echo else 1
	lamp.texture = lamp_frames[lamp_frame]
	var lamp_strength := 1.0
	if rules.linear_active() and rules.in_fog_hunt():
		lamp_strength = 0.65 if reduced_motion else 0.69 + sin(time * 3.0) * 0.3
	lamp.self_modulate.a = lamp_strength
	lamp.position = (hand - Vector2(5,9)).round()
	lamp.z_index = holder_depth + (-1 if (not show_sit_pose and holder_direction == 3) else 1)
	light.position = (hand - Vector2(52,52)).round()
	var echo_glow := .42 if reduced_motion else .42 + sin(time * 5) * .035
	var glow := echo_glow if is_echo else (.54 if inspecting_rubble else .16)
	light.self_modulate.a = glow * lamp_strength if lamp.visible and rules.flag("lantern") else 0.0
	if ghost_fading and not reduced_motion:
		ghost_fade = maxf(0.0, ghost_fade - dt * 1.55)
	for ghost: Sprite2D in ghost_nodes:
		if not is_instance_valid(ghost):
			continue
		if not ghost.has_meta("base_x"):
			ghost.set_meta("base_x", ghost.position.x)
		var gx: float = float(ghost.get_meta("base_x", ghost.position.x))
		var gy: float = float(ghost.get_meta("base_y", ghost.position.y))
		if ghost_fade <= 0.005:
			ghost.visible = false
			continue
		ghost.visible = true
		if reduced_motion:
			ghost.self_modulate = Color(0.84, 0.93, 1.0, 0.44 * ghost_fade)
			ghost.position = Vector2(gx, gy)
		else:
			var pulse_g := 0.5 + 0.5 * sin(time * (2.15 + ghost_agitated * 4.5))
			var shimmer_x := sin(time * 27.0) * ghost_agitated * 0.85
			var rise_y := (1.0 - ghost_fade) * 6.5 if ghost_fading else 0.0
			var base_col := Color(0.84, 0.93, 1.0).lerp(Color(0.72, 0.86, 1.0), ghost_agitated)
			if ghost_fading:
				base_col = base_col.lerp(Color(1.0, 0.90, 0.62), 1.0 - ghost_fade)
			var base_a := (0.34 + pulse_g * (0.22 + ghost_agitated * 0.14)) * ghost_fade
			ghost.self_modulate = Color(base_col.r, base_col.g, base_col.b, base_a)
			ghost.position = Vector2(roundf(gx + shimmer_x), roundf(gy + sin(time * 1.35) * 0.8 - rise_y))
	for id: String in markers:
		var marker: Sprite2D = markers[id]
		if is_instance_valid(railway) or is_instance_valid(train_party):
			marker.visible = false
			continue
		if marker.has_meta("save_marker"):
			continue
		var is_focused: bool = id == focus_id
		var base_pos: Vector2 = marker.get_meta("base_pos", marker.position)
		var is_exit: bool = marker.get_meta("is_exit", false)
		var quiet_marker := rules.linear_active() and not is_exit and not is_focused and not rules.in_fog_hunt()
		var nearby := not quiet_marker
		if quiet_marker:
			for pair: Array in marker.get_meta("interaction_cells", []):
				if cell.distance_squared_to(Vector2(StoryRules.cell(pair))) <= LINEAR_MARKER_RANGE * LINEAR_MARKER_RANGE:
					nearby = true
					break
		marker.visible = nearby and not (is_focused and is_instance_valid(npc_cue) and npc_cue.visible)
		if not marker.visible:
			continue
		var exit_dir: int = int(marker.get_meta("exit_dir", 0))
		var exit_locked: bool = marker.get_meta("exit_locked", false)
		var frames: Array = exit_arrow_frames[exit_dir] if is_exit else star_frames
		var alpha_mul := 0.48 if (is_exit and exit_locked and not is_focused) else 1.0
		var halo: Variant = marker.get_meta("halo", null)
		if quiet_marker:
			# Keep nearby props readable without constantly blinking over the scenery.
			marker.position = base_pos
			marker.texture = frames[0]
			marker.self_modulate.a = 0.68
			if halo != null and is_instance_valid(halo):
				(halo as Sprite2D).self_modulate.a = 0.12
		elif reduced_motion:
			marker.position = base_pos
			marker.texture = frames[0]
			marker.self_modulate.a = (1.0 if is_focused else .88) * alpha_mul
			if halo != null and is_instance_valid(halo):
				(halo as Sprite2D).self_modulate.a = (0.36 if is_focused else 0.24) * alpha_mul
		else:
			var ph: float = float(marker.get_meta("phase", 0.0))
			var pulse := sin(time * 3.2 + ph)
			if is_exit:
				var vec := Vector2(StoryRules.DIRECTIONS[exit_dir])
				marker.position = base_pos + (vec * roundf(sin(time * 3.4 + ph) * 2.2))
			else:
				marker.position = base_pos + Vector2(0, roundf(sin(time * 2.2 + ph) * 1.3))
			marker.texture = frames[1] if pulse > 0.15 else frames[0]
			marker.self_modulate.a = (1.0 if is_focused else (0.80 + pulse * 0.18)) * alpha_mul
			if halo != null and is_instance_valid(halo):
				(halo as Sprite2D).self_modulate.a = ((0.44 + pulse * 0.08) if is_focused else (0.26 + pulse * 0.10)) * alpha_mul
	if is_instance_valid(focus_ring) and focus_ring.visible and is_instance_valid(focus_frame):
		if is_instance_valid(railway):
			focus_ring.hide()
		var f_frames: Array[ImageTexture] = focus_exit_frames if focus_kind == "exit" else focus_inspect_frames
		if reduced_motion:
			focus_frame.texture = f_frames[0]
			focus_frame.self_modulate.a = 0.92
			if is_instance_valid(focus_glow):
				focus_glow.self_modulate.a = 0.14
		else:
			var breath := sin(time * 3.8)
			focus_frame.texture = f_frames[1] if breath > 0.18 else f_frames[0]
			focus_frame.self_modulate.a = 0.86 + breath * 0.14
			if is_instance_valid(focus_glow):
				focus_glow.self_modulate.a = 0.14 + breath * 0.05
	if is_instance_valid(npc_cue) and npc_cue.visible:
		var base_cue: Vector2 = npc_cue.get_meta("base_pos", npc_cue.position)
		npc_cue.position = (base_cue + Vector2(0, 0.0 if reduced_motion else sin(time * 4.2) * 1.8)).round()
	var view_size := get_viewport_rect().size
	# The world has its own fixed 16:9 render target, independent of UI geometry.
	var stage_h := view_size.y
	var pixel_scale := render_scale()
	var logical_height := stage_h / pixel_scale
	var frame_class := current_zone_id == "prologue-school" and rules.linear_active() and not cam_override_active
	var frame_station := rules.linear_active() and not cam_override_active and current_zone_id in ["station","station-office","station-shed"]
	var frame_workshop := current_zone_id == "town-workshop" and rules.linear_active() and not cam_override_active
	var frame_broadcast := current_zone_id == "school-broadcast" and rules.linear_active() and not cam_override_active
	# The workshop's outer half-tile is dark padding, not playable floor. Fit
	# the room plus an 8px safety gutter; never crop the south doorway to fill width.
	var room_frame := Rect2(Vector2.ONE * 16.0, map_size - Vector2.ONE * TILE).grow(8.0) if frame_workshop else Rect2()
	if frame_broadcast:
		# Witnesses stand on the last row, so retain the entire corridor sill.
		room_frame = Rect2(Vector2.ZERO, map_size).grow(8.0)
	if frame_class:
		camera.zoom = Vector2.ONE * minf(1.06, logical_height / 310.0) * pixel_scale
	elif current_zone_id == StoryRules.MioRoom.ID and not cam_override_active:
		camera.zoom = Vector2.ONE * minf(1.6, logical_height / map_size.y) * pixel_scale
	elif carriage_air and not cam_override_active:
		camera.zoom = Vector2.ONE * minf(1.09, logical_height / 288.0) * pixel_scale
	elif frame_station:
		match current_zone_id:
			"station": camera.zoom = Vector2.ONE * minf(1.05,REFERENCE_WIDTH/785.0) * pixel_scale
			"station-office": camera.zoom = Vector2.ONE * minf(1.06,logical_height/340.0) * pixel_scale
			"station-shed": camera.zoom = Vector2.ONE * minf(1.16,logical_height/282.0) * pixel_scale
	elif room_frame.has_area():
		camera.zoom = Vector2.ONE * minf(1.30, minf(REFERENCE_WIDTH / room_frame.size.x, logical_height / room_frame.size.y)) * pixel_scale
	var half := Vector2(view_size.x * 0.5, stage_h * 0.5) / camera.zoom
	var focus := (cam_override if cam_override_active else anchor) - Vector2(0, 14)
	if frame_station and current_zone_id == "station":
		focus.y -= 54.0 * (1.0-smoothstep(12.0,17.0,cell.y))
	if rules.linear_active() and not cam_override_active and current_zone_id in ["town","village-lane","village-upper"]:
		if not rules.in_fog_hunt():
			# Keep the storefronts visible as the player approaches from the street.
			focus.y -= 28.0 * (1.0-smoothstep(10.0,14.0,cell.y))
	focus.x = map_size.x / 2.0 if half.x * 2.0 > map_size.x else clampf(focus.x, half.x, map_size.x - half.x)
	focus.y = map_size.y / 2.0 if half.y * 2.0 > map_size.y else clampf(focus.y, half.y, map_size.y - half.y)
	if frame_station and current_zone_id != "station":
		focus.y = (164.0 if current_zone_id == "station-office" else 135.0) + 6.0*smoothstep(6.0,9.0,cell.y)
	if room_frame.has_area():
		focus = room_frame.get_center()
	if frame_class and half.y * 2.0 < map_size.y:
		# Keep the windows in frame while talking. Pan only for the rear aisle.
		focus.y = minf(map_size.y - half.y, half.y - 36.0 + maxf(cell.y - 7.0, 0.0) * TILE)
		if rules.flag("proAgreed") and actors.is_empty():
			focus.y = map_size.y - half.y
	var smooth_cam := not reduced_motion and (cam_smooth_timer > 0.0 or cam_override_active or seated)
	if smooth_cam and not cam_snap_pending:
		if cam_smooth_timer > 0.0:
			cam_smooth_timer = maxf(0.0, cam_smooth_timer - dt)
		if cam_pos_smooth == Vector2.ZERO:
			cam_pos_smooth = camera.position if camera.position != Vector2.ZERO else focus
		cam_pos_smooth = cam_pos_smooth.lerp(focus, minf(1.0, dt * 6.5))
		focus = cam_pos_smooth
	else:
		cam_pos_smooth = focus
	cam_snap_pending = false
	var shake_ofs := Vector2.ZERO
	if cam_shake > 0.02 and not reduced_motion:
		shake_ofs = Vector2(sin(time * 53.0) * cam_shake, cos(time * 41.0) * cam_shake * 0.65)
	camera.position = (focus + shake_ofs).round()
	camera.offset = Vector2.ZERO
	var hero_screen := (anchor - Vector2(0.0, 18.0) - camera.position) * camera.zoom + Vector2(view_size.x * 0.5, stage_h * 0.5)
	var hero_uv := Vector2(clampf(hero_screen.x / maxf(1.0, view_size.x), 0.0, 1.0), clampf(hero_screen.y / maxf(1.0, view_size.y), 0.0, 1.0))
	atmosphere.set_shader_parameter("hero_uv", hero_uv)
	atmosphere.set_shader_parameter("aspect", maxf(1.0, view_size.x) / maxf(1.0, view_size.y))
	atmosphere.set_shader_parameter("stage_bottom", 1.0)
	if is_instance_valid(vfx):
		vfx.step(dt, Rect2(camera.position - half, half * 2.0), is_outdoor, is_echo, memory_mix, reduced_motion, time, cur_era, after_festival)
