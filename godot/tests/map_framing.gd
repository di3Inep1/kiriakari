extends SceneTree

# Run only with APPDATA redirected into res://.godot/qa-* on Windows.
# --capture writes native viewport + full-window evidence; --touch uses 844x390.
# --label=before / --label=after keeps same-fixture comparisons side by side.
const OUTPUT := "res://.godot/qa-art-polish"
var game
var rules: StoryRules
var checks := 0
var failures := 0
var capture := "--capture" in OS.get_cmdline_user_args()
var touch_mode := "--touch" in OS.get_cmdline_user_args()
var label := "current"

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, message: String) -> bool:
	checks += 1
	if ok:
		print("PASS: " + message)
	else:
		failures += 1
		printerr("FAIL: " + message)
	return ok

func run() -> void:
	var user_dir := OS.get_user_data_dir().replace("\\", "/").to_lower()
	var qa_dir := ProjectSettings.globalize_path("res://.godot/qa-").replace("\\", "/").to_lower()
	if not require(user_dir.begins_with(qa_dir), "Framing tests use an isolated QA user directory: " + user_dir):
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--label="):
			label = arg.trim_prefix("--label=").validate_filename()
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(844, 390) if touch_mode else Vector2i(1280, 800)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.score.set_enabled(false)
	game.hud.set_desktop_mode(not touch_mode)
	rules = game.rules
	await workshop()
	await broadcast_room()
	await framing_regressions()
	await exit_input("town-workshop", "workshop", "0716", Vector2i(6,8), "town")
	await exit_input("school-broadcast", "ch4_test", "0712", Vector2i(7,8), "school-corridor")
	print("MAP_FRAMING: %d assertions, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func fixture(zone: String, step: String, era: String, at: Vector2i) -> void:
	game.playing = false
	game.hud.close()
	rules.reset()
	if not step.is_empty():
		rules.state.linear_step = step
	rules.state.zone = zone
	rules.state.player = [at.x, at.y]
	rules.state.facing = 3
	rules.state.flags.merge({"lampFound":true, "lantern":true, "linearCh4Intro":true})
	if era != "present":
		rules.unlock_era(era)
		rules.state.phase = "echo"
		rules.state.era = era
	game.set_reduced_motion(false)
	game.begin_play(false)
	await settle()

func settle() -> void:
	# Keep game._process enabled: frozen flow-test frames can retain a black curtain.
	if DisplayServer.get_name() == "headless":
		for index in 180:
			game._process(1.0 / 60.0)
	else:
		await create_timer(3.0).timeout
	game.map.camera.force_update_scroll()
	await process_frame
	require(game.is_processing() and game.game_viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS,
		"Normal game and viewport updates remain enabled")
	require(is_zero_approx(game.map.curtain_mix) and is_zero_approx(game.map.blackout_mix)
		and is_zero_approx(game.map.reveal) and is_zero_approx(game.map.arrival),
		"Capture has no curtain, blackout, era reveal or arrival transition")

func screen_rect(world_rect: Rect2) -> Rect2:
	return game.map.world.get_global_transform_with_canvas() * world_rect

func view_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(game.game_viewport.size))

func room_width_fraction(width: float) -> float:
	return screen_rect(Rect2(0, 0, width, 1)).size.x / view_rect().size.x

func capture_frame(name: String) -> void:
	if not capture or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var stem := "%s/framing-%s-%s-%s" % [OUTPUT, label, name, "touch" if touch_mode else "desktop"]
	for part: String in ["map", "window"]:
		var image: Image = game.game_viewport.get_texture().get_image() if part == "map" else root.get_texture().get_image()
		var path := ProjectSettings.globalize_path(stem + "-" + part + ".png")
		require(image.save_png(path) == OK, "Saved native frame: " + path)

func workshop() -> void:
	await fixture("town-workshop", "workshop", "0716", Vector2i(6,8))
	await capture_frame("workshop-entry")
	# Exclude the half-tile dark border on each side; count the actual room, not the canvas.
	var occupancy := room_width_fraction(352.0)
	print("METRIC workshop: effective_width=%.6f logical_zoom=%.6f camera=%s viewport=%s" % [
		occupancy, game.map.camera.zoom.x / game.map.render_scale(), game.map.camera.position, game.game_viewport.size])
	require(occupancy >= 0.58, "Workshop effective room occupies at least 58% of map width instead of the old 49%")
	require(game.map.camera.zoom.x / game.map.render_scale() <= 1.3001, "Compact-room zoom has a 1.30 upper bound")
	var visible := view_rect().grow(-6.0)
	require(visible.encloses(screen_rect(Rect2(16,16,352,320))), "Workshop walls, furnishings and south threshold all fit")
	for actor: Dictionary in game.map.actors.values():
		var sprite: Sprite2D = actor.sprite
		require(visible.encloses(sprite.get_global_transform_with_canvas() * sprite.get_rect()),
			"Workshop cast member is fully visible")
	for target: Dictionary in game.current_zone().objects:
		var point: Vector2 = MapView.point(target.focusAt)
		if target.has("character"):
			point = MapView.feet(Vector2(target.x, target.y)) - Vector2(0, MapView.ACTOR_HEIGHT * 0.5)
		require(visible.encloses(screen_rect(Rect2(point - Vector2(9,9), Vector2(18,18)))),
			"Workshop keeps interaction cue fully in frame: " + str(target.id))
	require(visible.encloses(screen_rect(Rect2(192,288,32,36))), "Workshop doorway and exit arrow retain breathing room")
	verify_geometry(Rect2(16,16,352,320))
	verify_camera_lifecycle(StoryRules.Terraces.CHARGER_FOCUS, 2.35)
	await capture_frame("workshop-return")

func broadcast_room() -> void:
	await fixture("school-broadcast", "ch4_test", "0712", Vector2i(7,8))
	await capture_frame("broadcast-entry")
	var occupancy := room_width_fraction(416.0)
	print("METRIC broadcast: effective_width=%.6f logical_zoom=%.6f camera=%s" % [
		occupancy, game.map.camera.zoom.x / game.map.render_scale(), game.map.camera.position])
	require(occupancy >= 0.68, "Broadcast room occupies at least 68% of map width instead of the old 63%")
	require(game.map.camera.zoom.x / game.map.render_scale() <= 1.3001, "Broadcast framing remains capped at 1.30")
	var visible := view_rect().grow(-6.0)
	require(visible.encloses(screen_rect(Rect2(0,0,448,320))), "Broadcast room keeps its full walls and corridor sill")
	for actor: Dictionary in game.map.actors.values():
		var sprite: Sprite2D = actor.sprite
		require(visible.encloses(sprite.get_global_transform_with_canvas() * sprite.get_rect()),
			"Broadcast doorway witness is fully visible")
	for target: Dictionary in game.current_zone().objects:
		if target.has("character"): continue
		var point: Vector2 = MapView.point(target.focusAt)
		require(visible.encloses(screen_rect(Rect2(point - Vector2(9,9), Vector2(18,18)))),
			"Broadcast keeps interaction cue fully in frame: " + str(target.id))
	require(visible.encloses(screen_rect(Rect2(192,288,96,32))), "Broadcast exit and both doorway witnesses keep their full tile")
	verify_geometry(Rect2(0,0,448,320))
	verify_camera_lifecycle(MapView.feet(Vector2(6,4)), 1.48)
	await capture_frame("broadcast-return")

func draw_at(cell: Vector2, dt := 1.0) -> void:
	game.map.update_view(cell, game.facing, -1.0, rules, dt)
	game.map.camera.force_update_scroll()

func verify_geometry(bounds: Rect2) -> void:
	var zone: String = rules.state.zone
	var layout: Dictionary = rules.layout(zone)
	var saved_layout := JSON.stringify(layout)
	var saved_state := JSON.stringify(rules.state)
	var camera_position: Vector2 = game.map.camera.position
	var clipped: Array[Vector2i] = []
	var walked := 0
	for y in int(layout.height):
		for x in int(layout.width):
			var cell := Vector2i(x,y)
			if not rules.is_open(zone,cell): continue
			walked += 1
			draw_at(Vector2(cell))
			var hero: Sprite2D = game.map.hero
			if not view_rect().grow(-6).encloses(hero.get_global_transform_with_canvas() * hero.get_rect()) \
				or not view_rect().grow(-6).encloses(screen_rect(bounds)):
				clipped.append(cell)
			require(game.map.camera.position == camera_position, "Room camera stays stable at %s %s" % [zone,cell])
	print("METRIC %s: checked %d open tiles; clipped=%s" % [zone,walked,clipped])
	require(walked > 0 and clipped.is_empty(), "Every open tile retains the full actor, walls and exit in " + zone)
	# Reachability is tested against the real collision/party rules, not invented camera bounds.
	var queue: Array[Vector2i] = [game.from]
	var reached := {game.from:true}
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		for delta: Vector2i in StoryRules.DIRECTIONS:
			var next := cell + delta
			if not reached.has(next) and rules.is_open(zone,next):
				reached[next] = true
				queue.append(next)
	for target: Dictionary in game.current_zone().objects:
		var accessible := false
		for pair: Array in target.cells:
			var cell := StoryRules.cell(pair)
			if target.get("mark") == "exit" and reached.has(cell): accessible = true
			for delta: Vector2i in StoryRules.DIRECTIONS:
				accessible = accessible or reached.has(cell + delta)
		require(accessible, "Real room route reaches " + str(target.id))
	require(JSON.stringify(layout) == saved_layout and JSON.stringify(rules.state) == saved_state,
		"Camera traversal leaves collision, interactables and saved state unchanged in " + zone)
	draw_at(Vector2(game.from))

func verify_camera_lifecycle(focus: Vector2, close_zoom: float) -> void:
	var baseline: Vector2 = game.map.camera.position
	var baseline_zoom: Vector2 = game.map.camera.zoom
	var layout := JSON.stringify(rules.layout(rules.state.zone))
	game.map.set_cinematic_focus(true, focus, close_zoom, true)
	draw_at(Vector2(game.from), 0.0)
	var half: Vector2 = Vector2(game.game_viewport.size) * 0.5 / game.map.camera.zoom
	var expected := focus - Vector2(0,14)
	# Match the existing cinematic limit contract: a room narrower than the shot is centered.
	expected.x = game.map.map_size.x * 0.5 if half.x * 2.0 > game.map.map_size.x else clampf(expected.x, half.x, game.map.map_size.x - half.x)
	expected.y = game.map.map_size.y * 0.5 if half.y * 2.0 > game.map.map_size.y else clampf(expected.y, half.y, game.map.map_size.y - half.y)
	require(is_equal_approx(game.map.camera.zoom.x / game.map.render_scale(), close_zoom)
		and game.map.camera.position == expected.round(), "Explicit cinematic zoom/focus overrides compact-room framing")
	game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, false)
	draw_at(Vector2(game.from))
	require(game.map.camera.position == baseline and game.map.camera.zoom.is_equal_approx(baseline_zoom),
		"Releasing cinematic focus restores room framing")
	game.map.set_cinematic_focus(true, focus, close_zoom, true)
	draw_at(Vector2(game.from))
	game.map.reset_cinematics()
	draw_at(Vector2(game.from), 0.0)
	require(not game.map.cam_override_active and game.map.camera.position == baseline
		and game.map.camera.zoom.is_equal_approx(baseline_zoom), "Cinematic reset restores the room on its first rendered update")
	game.set_reduced_motion(true)
	draw_at(Vector2(game.from), 0.0)
	require(game.map.camera.position == baseline and game.map.camera.zoom.is_equal_approx(baseline_zoom),
		"Calm mode preserves compact-room framing without camera animation")
	game.map.set_cinematic_focus(true, focus, close_zoom, true)
	draw_at(Vector2(game.from), 0.0)
	require(is_equal_approx(game.map.camera.zoom.x / game.map.render_scale(), MapView.BASE_ZOOM.x),
		"Calm mode retains its existing no-cinematic-zoom policy")
	game.map.reset_cinematics()
	game.set_reduced_motion(false)
	draw_at(Vector2(game.from), 0.0)
	game.refresh()
	draw_at(Vector2(game.from), 0.0)
	require(game.map.camera.position == baseline and game.map.camera.zoom.is_equal_approx(baseline_zoom)
		and JSON.stringify(rules.layout(rules.state.zone)) == layout, "A rebuild preserves framing without changing the map")
	game.talk([["", "门还在身后。"]])
	draw_at(Vector2(game.from))
	require(game.map.camera.position == baseline and game.map.camera.zoom.is_equal_approx(baseline_zoom),
		"Dialogue does not move or enlarge the room camera")
	while game.hud.dialog: game.on_action("inspect")

func framing_regressions() -> void:
	# Dates, witness staging and return visits use identical framing.
	for entry: Array in [["town-workshop","calendar","0716",Vector2i(6,7)],
		["town-workshop","ask_water","0715",Vector2i(6,7)],
		["school-broadcast","ch4_return","0712",Vector2i(6,6)],
		["school-broadcast","ch4_return","present",Vector2i(6,6)]]:
		await fixture(entry[0],entry[1],entry[2],entry[3])
		require(is_equal_approx(game.map.camera.zoom.x / game.map.render_scale(), 1.30),
			"Same compact framing across date/return state: %s %s" % [entry[0],entry[2]])
		var bounds := Rect2(16,16,352,320) if entry[0] == "town-workshop" else Rect2(0,0,448,320)
		require(view_rect().grow(-6).encloses(screen_rect(bounds)), "Return visit retains the room and threshold")
		await capture_frame("%s-%s" % [entry[0],entry[2]])
	# Fit to the actual render target, including a shallower fallback; never change the map.
	var normal_size: Vector2i = game.game_viewport.size
	for size: Vector2i in [Vector2i(960,540),Vector2i(1280,600)]:
		game.game_viewport.size = size
		draw_at(Vector2(game.from))
		require(view_rect().grow(-6).encloses(screen_rect(Rect2(0,0,448,320)))
			and game.map.camera.zoom.x / game.map.render_scale() <= 1.3001,
			"Render-target fit retains the broadcast doorway at " + str(size))
	game.game_viewport.size = normal_size
	draw_at(Vector2(game.from))
	if DisplayServer.get_name() != "headless":
		var scale: float = game.hud.scene_rect.size.y / normal_size.y * root.get_final_transform().get_scale().y
		var height: float = MapView.ACTOR_HEIGHT * game.map.camera.zoom.y * scale
		print("METRIC window: size=%s actor_height_px=%.2f scene=%s" % [root.size,height,game.hud.scene_rect])
		require(height >= 35.0, "Characters remain at least 35 physical window pixels tall")
		require(not game.hud.scene_rect.intersects(game.hud.dock_rect), "Input dock does not cover the map or its south doorway")
	# Never apply the small-room fit globally or to the original story.
	for entry: Array in [["town","workshop","0716",Vector2i(14,12)],
		["school-corridor","ch4_test","0712",Vector2i(18,3)],
		["town-workshop","","present",Vector2i(6,8)],
		["school-broadcast","","present",Vector2i(7,8)]]:
		await fixture(entry[0],entry[1],entry[2],entry[3])
		require(is_equal_approx(game.map.camera.zoom.x / game.map.render_scale(), MapView.BASE_ZOOM.x),
			"Unchanged base zoom outside the two chapter rooms: %s %s" % [entry[0],entry[1]])
		if entry[0] == "school-corridor" and not str(entry[1]).is_empty():
			await capture_frame("corridor-control")

func exit_input(zone: String, step: String, era: String, at: Vector2i, destination: String) -> void:
	await fixture(zone,step,era,at)
	# A camera fixture alone need not unlock travel; actual exits require the station gate.
	rules.state.solved = ["station"]
	game.refresh()
	if not require(rules.can_visit(destination), "Exit-input fixture has unlocked its destination"):
		return
	await process_frame
	if touch_mode:
		var point: Vector2 = game.hud.stick.get_global_rect().get_center() + Vector2(0,39)
		for down: bool in [true,false]:
			var event := InputEventScreenTouch.new()
			event.position = point
			event.pressed = down
			Input.parse_input_event(event.xformed_by(root.get_final_transform()))
			Input.flush_buffered_events()
	else:
		for down: bool in [true,false]:
			var event := InputEventKey.new()
			event.physical_keycode = KEY_DOWN
			event.pressed = down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
	var deadline := Time.get_ticks_msec() + 5000
	while rules.state.zone == zone and Time.get_ticks_msec() < deadline:
		await process_frame
	if not require(rules.state.zone == destination, "Delivered %s input walks through the visible exit from %s" % ["touch" if touch_mode else "keyboard",zone]):
		return
	await settle()
	require(is_equal_approx(game.map.camera.zoom.x / game.map.render_scale(), MapView.BASE_ZOOM.x),
		"Leaving the small room does not leak its zoom into " + destination)
	await capture_frame(zone + "-exit")
