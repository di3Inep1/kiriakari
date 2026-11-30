class_name MapView
extends Node2D

const TILE := 32.0
const ACTOR_HEIGHT := 44.0
const HERO := preload("res://content/mio-walk-v2.png")
const ACTORS := preload("res://content/sprites.png")
const LAMP := preload("res://content/guide-lantern-states-native-32.png")
const ATMOSPHERE := preload("res://scripts/atmosphere.gdshader")
const WATER := preload("res://scripts/water.gdshader")
const PRESENT := Color("#ccd6df")
const ECHO := Color("#f0dbaf")
const INDOOR_ZONES := ["station-office", "town-workshop", "archive", "tower"]
const HANDS := [Vector2(7,-9), Vector2(-7,-9), Vector2(7,-9), Vector2(-5,-10)]
var world := Node2D.new()
var camera := Camera2D.new()
var hero: Sprite2D
var hero_shadow: Sprite2D
var lamp: Sprite2D
var light: Sprite2D
var actors := {}
var markers := {}
var focus_ring: Line2D
var focus_id := ""
var map_size := Vector2.ZERO
var tint: Color = PRESENT
var glow_texture: GradientTexture2D
var shadow_texture: ImageTexture
var star_texture: ImageTexture
var hero_frames: Array[AtlasTexture] = []
var lamp_frames: Array[AtlasTexture] = []
var atmosphere := ShaderMaterial.new()
var water_material: ShaderMaterial
var reduced_motion := false
var memory_mix := 0.0
var previous_echo := false
var reveal := 0.0
var arrival := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(world)
	add_child(camera)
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
	for direction: int in range(4):
		for frame: int in range(3):
			hero_frames.append(cropped(HERO, 3, 4, frame, direction))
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
	var pixels := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	for offset: int in range(-4, 5):
		var color := Color("#fff0be")
		color.a = 1.0 - absf(offset) / 5.0
		pixels.set_pixel(4 + offset, 4, color)
		pixels.set_pixel(4, 4 + offset, color)
	star_texture = ImageTexture.create_from_image(pixels)
	var shadow := Image.create_empty(20, 8, false, Image.FORMAT_RGBA8)
	for py: int in range(8):
		for px: int in range(20):
			var dx := (px - 9.5) / 9.5
			var dy := (py - 3.5) / 3.5
			var dist := dx * dx + dy * dy
			if dist <= 1.0:
				shadow.set_pixel(px, py, Color(0.02, 0.06, 0.08, (1.0 - dist) * 0.42))
	shadow_texture = ImageTexture.create_from_image(shadow)

static func point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))

static func feet(cell: Vector2) -> Vector2:
	return (cell + Vector2(.5, .92)) * TILE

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

func add_art(asset: Dictionary, art_name: String) -> void:
	var node := sprite(load("res://content/" + art_name + ".png"), point(asset.at), asset.depth,
		point(asset.get("extent", [0,0])))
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

func static_light(at: Vector2, radius: float, strength: float, depth: float) -> Sprite2D:
	var glow := sprite(glow_texture, at - Vector2.ONE * radius, depth, Vector2.ONE * radius * 2.0)
	glow.self_modulate.a = strength
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = blend
	return glow

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	atmosphere.set_shader_parameter("calm", float(reduced_motion))
	if water_material != null:
		water_material.set_shader_parameter("calm", float(reduced_motion))

func draw_water(map: Dictionary) -> void:
	water_material = null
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

func rebuild(map: Dictionary, zone: Dictionary, rules: StoryRules, completed: Callable) -> void:
	var state: Dictionary = rules.state
	for child: Node in world.get_children():
		world.remove_child(child)
		child.queue_free()
	actors.clear()
	markers.clear()
	map_size = Vector2(map.width, map.height) * TILE
	atmosphere.set_shader_parameter("rain", 0.0 if state.zone in INDOOR_ZONES else 1.0)
	var ground: Texture2D = load("res://content/" + state.zone + "-ground.png")
	sprite(ground, Vector2.ZERO, -2.0)
	draw_water(map)
	for entries: Array in [map.scenery, map.buildings]:
		for asset: Dictionary in entries:
			add_art(asset, asset.art)
	for asset: Dictionary in map.props:
		if asset.get("phase", state.phase) != state.phase:
			continue
		var variant: bool = (rules.flag(asset.get("clearFlag", "")) or asset.get("solved", "") in state.solved
			or (asset.get("echoVariant", false) and state.phase != "echo"))
		add_art(asset, asset.variant if variant else asset.art)
	for source: Dictionary in map.lights:
		if ((source.get("clockwork", false) and "tower" not in state.solved)
			or (source.get("bridge", false) and "bridge-crossing" not in state.seen)):
			continue
		static_light(feet(Vector2(source.x, float(source.y) - .35)), float(source.get("radius", 1.6)) * TILE,
			float(source.get("power", .23)), map_size.y + 1)
	for object: Dictionary in zone.objects:
		if not rules.visible_object(object):
			continue
		if object.has("character"):
			var anchor := feet(Vector2(object.x, object.y))
			var char_index := int(object.character)
			var frame := cropped(ACTORS, 4, 4, char_index, 0)
			var frame_size := frame.get_size()
			var extent := Vector2(ACTOR_HEIGHT * (frame_size.x / frame_size.y), ACTOR_HEIGHT)
			sprite(shadow_texture, anchor - Vector2(10, 4), anchor.y - 1.0)
			var npc := sprite(frame, anchor - Vector2(extent.x * .5, extent.y), anchor.y, extent)
			actors[object.id] = {"sprite": npc, "character": char_index}
		if not completed.call(object):
			var anchor := point(object.focusAt)
			if object.has("character"):
				anchor.y -= ACTOR_HEIGHT
			var marker := sprite(star_texture, anchor - Vector2(4,4), map_size.y + 2)
			marker.set_meta("phase", anchor.x * .07)
			marker.self_modulate = Color("#bcdde2") if object.get("mark") == "exit" else Color.WHITE
			markers[object.id] = marker
	focus_ring = Line2D.new()
	focus_ring.default_color = Color("#f4d59a8c")
	focus_ring.width = 1.4
	focus_ring.antialiased = true
	focus_ring.closed = true
	for index: int in range(24):
		var angle := TAU * index / 24.0
		focus_ring.add_point(Vector2(cos(angle) * 11.0, sin(angle) * 4.0))
	world.add_child(focus_ring)
	focus_ring.hide()
	hero_shadow = sprite(shadow_texture, Vector2.ZERO, 0.0)
	hero = sprite(HERO, Vector2.ZERO, 0.0)
	lamp = sprite(cropped(LAMP, 5, 1, 0, 0), Vector2.ZERO, 0.0)
	light = static_light(Vector2.ZERO, 48.0, 0.0, map_size.y + 1)

func face_actor(id: String, direction: int) -> void:
	if not actors.has(id):
		return
	var entry: Dictionary = actors[id]
	var npc: Sprite2D = entry.sprite
	if is_instance_valid(npc):
		npc.texture = cropped(ACTORS, 4, 4, int(entry.character), clampi(direction, 0, 3))

func set_focus(id: String, cell: Vector2i) -> void:
	focus_id = id
	focus_ring.visible = markers.has(id)
	if focus_ring.visible:
		focus_ring.position = feet(Vector2(cell)) - Vector2(0, 3)
		focus_ring.z_index = roundi((map_size.y + 2.0) * 2.0)

func begin_arrival() -> void:
	arrival = 0.0 if reduced_motion else 1.0

static func cropped(sheet: Texture2D, columns: int, rows: int, col: int, row: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	var size := sheet.get_size() / Vector2(columns, rows)
	atlas.region = Rect2(Vector2(col, row) * size, size)
	atlas.filter_clip = true
	return atlas

func update_view(cell: Vector2, facing: int, step: float, rules: StoryRules, dt: float) -> void:
	var time := Time.get_ticks_msec() * .001
	var is_echo: bool = rules.state.phase == "echo"
	if is_echo != previous_echo:
		previous_echo = is_echo
		reveal = 0.0 if reduced_motion else 1.0
	if reduced_motion:
		memory_mix = float(is_echo)
		reveal = 0.0
		arrival = 0.0
		tint = ECHO if is_echo else PRESENT
	else:
		memory_mix = move_toward(memory_mix, float(is_echo), dt * 1.7)
		reveal = move_toward(reveal, 0.0, dt * 1.4)
		arrival = move_toward(arrival, 0.0, dt * 3.5)
		tint = tint.lerp(ECHO if is_echo else PRESENT, minf(1.0, dt * 5.0))
	atmosphere.set_shader_parameter("memory", memory_mix)
	atmosphere.set_shader_parameter("reveal", reveal)
	atmosphere.set_shader_parameter("arrival", arrival)
	atmosphere.set_shader_parameter("calm", float(reduced_motion))
	world.modulate = tint
	var frame: int = 1 if step < 0 else mini(2, int(step * 3))
	var anchor := feet(cell)
	hero.texture = hero_frames[facing * 3 + frame]
	var hero_tex_size := hero.texture.get_size()
	var hero_scale := ACTOR_HEIGHT / hero_tex_size.y
	var hero_width := hero_tex_size.x * hero_scale
	hero.scale = Vector2(hero_scale, hero_scale)
	hero.position = (anchor - Vector2(hero_width * .5, ACTOR_HEIGHT)).round()
	hero.z_index = roundi(anchor.y * 2)
	hero_shadow.position = (anchor - Vector2(10, 4)).round()
	hero_shadow.z_index = hero.z_index - 2
	lamp.visible = rules.flag("lampFound")
	var hand: Vector2 = anchor + HANDS[facing]
	if step >= 0 and not reduced_motion:
		hand.y += sin(step * PI) * 1.4
	var lamp_frame := 0
	if rules.flag("lantern"):
		if reduced_motion:
			lamp_frame = 2 if is_echo else 1
		else:
			lamp_frame = 2 + int(time * 7.0) % 3 if is_echo else 1
	lamp.texture = lamp_frames[lamp_frame]
	lamp.position = (hand - Vector2(5,9)).round()
	lamp.z_index = hero.z_index + (-1 if facing == 3 else 1)
	light.position = (hand - Vector2(48,48)).round()
	var echo_glow := .40 if reduced_motion else .40 + sin(time * 5) * .035
	light.self_modulate.a = (echo_glow if is_echo else .11) if rules.flag("lantern") else 0.0
	for id: String in markers:
		var marker: Sprite2D = markers[id]
		if reduced_motion:
			marker.self_modulate.a = 1.0 if id == focus_id else .82
		else:
			marker.self_modulate.a = 1.0 if id == focus_id else .62 + sin(time * 3.8 + float(marker.get_meta("phase"))) * .32
	var half := get_viewport_rect().size * .5
	var focus := anchor - Vector2(0, 30)
	focus.x = map_size.x / 2.0 if half.x * 2.0 > map_size.x else clampf(focus.x, half.x, map_size.x - half.x)
	focus.y = map_size.y / 2.0 if half.y * 2.0 > map_size.y else clampf(focus.y, half.y, map_size.y - half.y)
	camera.position = focus.round()
