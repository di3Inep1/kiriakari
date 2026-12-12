extends SceneTree

# Windowed integration checks. Run with APPDATA pointing to a fresh
# .godot/qa-cinematics-* directory; never use the player's real saves.
const NightTrain := preload("res://scripts/night_train.gd")
const Investigation := preload("res://scripts/investigation_viewer.gd")
const TIMEOUT_MS := 12000
var game
var rules: StoryRules
var failed := false

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, label: String) -> bool:
	if condition:
		print("PASS: " + label)
	else:
		failed = true
		printerr("FAIL: " + label)
	return condition

func wait_for(condition: Callable, label: String, timeout_ms := TIMEOUT_MS) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return require(condition.call(), label)

func button(caption: String) -> Button:
	for node: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if node.text == caption:
			return node as Button
	return null

func press(caption: String) -> bool:
	var target := button(caption)
	if not require(is_instance_valid(target) and target.is_visible_in_tree() and not target.disabled,
		"Enabled visible button: " + caption):
		return false
	target.pressed.emit()
	return true

func drain_dialogue() -> bool:
	# Use the real dialogue action and let container layout settle between lines.
	# Finish typing via the player's normal skip action, without bypassing callbacks.
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while game.hud.dialog and Time.get_ticks_msec() < deadline:
		await process_frame
		game.on_action("inspect")
	return require(not game.hud.dialog, "Dialogue completed through the inspect action")

func continue_to_line(cue: String) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while game.hud.dialog and Time.get_ticks_msec() < deadline:
		if str(game.active_dialogue[game.dialogue_at][1]).begins_with(cue):
			return true
		await process_frame
		game.on_action("inspect")
	return require(false, "Dialogue did not reach " + cue)

func shows_still(file: String) -> bool:
	var picture: TextureRect = game.hud.closeup_picture
	return is_instance_valid(picture) and picture.is_visible_in_tree() and picture.name == "DialogueStill" \
		and picture.texture.resource_path == "res://content/" + file \
		and picture.get_rect().is_equal_approx(game.hud.scene_rect)

func fixture(step: String, zone: String, era := "present", flags := {}) -> void:
	game.show_home()
	rules.reset()
	rules.state.linear_step = step
	rules.state.zone = zone
	rules.state.player = rules.maps[zone].spawn.duplicate()
	rules.state.flags = flags.duplicate(true)
	if step == "discovery":
		rules.state.flags.lampFound = true
		rules.state.flags.lantern = true
		rules.state.solved = ["station"]
	if era != "present":
		rules.unlock_era(era)
		rules.state.phase = "echo"
		rules.state.era = era
	game.begin_play(false)

func saved_state() -> Dictionary:
	var stored: Variant = SaveFile.read(LinearPreview.SAVE_PATH, game.linear_preview.valid_save)
	return stored if stored is Dictionary else {}

func resume_preview() -> bool:
	game.show_home()
	return press("章节与存档") and press("继续试玩")

func closeup_visible() -> bool:
	return not game.hud.overlay.find_children("InvestigationCloseup", "TextureRect", true, false).is_empty()

func formal_art(texture: Texture2D, file: String, dimensions: Vector2i) -> bool:
	return require(is_instance_valid(texture)
		and texture.resource_path == "res://content/investigation/" + file
		and Vector2i(texture.get_size()) == dimensions, "Loaded formal investigation texture: " + file)

func capture_investigation(name: String) -> void:
	if not "--capture-investigation" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://.godot/qa-stage17-" + name + ".png")
	require(root.get_texture().get_image().save_png(path) == OK, "Captured investigation: " + name)
	# Encoding the screenshot can stall one frame; do not let that stall
	# contribute to the next short animation timing probe.
	await process_frame
	await process_frame

func investigation_modes() -> void:
	fixture("arrival", "prologue-school")
	game.linear_preview.interact("pro-board")
	await process_frame
	var view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(is_instance_valid(view) and view.kind == "map" and not view.back and not rules.flag("proAgreed"),
		"Classroom board opens an optional map without starting the agreement"):
		return
	if not formal_art(view.asset, "map-front.png", Vector2i(1200, 900)):
		return
	if not require(view.size.y > game.hud.root.size.y * .55 and view.framing().size == Vector2(1200, 900), "The map uses a larger, aspect-correct reading area"):
		return
	await capture_investigation("map")
	if not press("翻面"):
		return
	if not require(view.animating and not view.back and button("翻面").disabled
		and button("放大 / 还原").disabled and button("继续").disabled,
		"Map immediately locks controls when a turn begins"):
		return
	if not await wait_for(func(): return view.animating and not view.back and view.page_fold > .035 and view.page_fold < .999,
		"Map folds before swapping during the animation", 1000):
		return
	button("翻面").pressed.emit()
	button("继续").pressed.emit()
	game.handle_back()
	require(game.hud.panel_open and view.animating and not view.back, "Repeated input and back cannot interrupt a turning page")
	if not await wait_for(func(): return view.back and view.animating, "Map swaps sides at the narrow midpoint"):
		return
	if not await wait_for(func(): return not view.animating and not button("继续").disabled, "Map unfolds and unlocks controls"):
		return
	if not press("放大 / 还原"):
		return
	if not formal_art(view.asset, "map-back.png", Vector2i(1200, 900)):
		return
	view.move_pan(Vector2(40, 20))
	require(view.back and view.zoom > 1.0 and view.pan.length() > 0.0, "Map turns over, zooms and pans")
	view.move_pan(Vector2(100000, 100000))
	require(view.pan.is_equal_approx(view.pan_limit()), "Map pan is bounded by actual scaled paper edges")
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	view._gui_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.relative = Vector2(-30, -30)
	var previous_pan: Vector2 = view.pan
	view._gui_input(drag)
	touch.pressed = false
	view._gui_input(touch)
	require(view.pan != previous_pan and view.touch_index == -1, "Touch drag pans the enlarged map and releases cleanly")
	if not press("放大 / 还原"):
		return
	require(view.zoom == 1.0 and view.pan == Vector2.ZERO, "Restoring map scale centers the page")
	game.reduced_motion = true
	if not press("翻面"):
		return
	require(not view.back and not view.animating and view.page_fold == 1.0 and not button("继续").disabled, "Reduced-motion map flips instantly")
	game.reduced_motion = false
	if not press("继续"):
		return
	game.linear_preview.interact("pro-riku")
	if not await drain_dialogue():
		return
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(is_instance_valid(view) and view.kind == "charm" and not view.rusty and not rules.flag("proTalkedRiku"),
		"Clean charm opens before the classroom conversation is committed"):
		return
	if not formal_art(view.asset, "charm-clean.png", Vector2i(768, 768)) or not formal_art(view.lens, "charm-lens.png", Vector2i(768, 768)):
		return
	var clean_framing: Rect2 = view.framing()
	require(clean_framing.size.x < 768 and clean_framing.size.y < 768 and clean_framing.has_point(Vector2(384, 384)), "Charm framing removes transparent padding without moving its native pivot")
	if not press("转动镜头"):
		return
	await create_timer(.15).timeout
	require(view.angle > 0.0 and view.angle < PI * .75 and button("继续").disabled, "Clean lens rotates gradually and locks continuation")
	if not await wait_for(func(): return not button("继续").disabled, "Clean charm completes its rotation"):
		return
	require(is_equal_approx(view.angle, PI * .75), "The clean lens rotates independently")
	await capture_investigation("charm")
	if not press("继续"):
		return
	require(rules.flag("proTalkedRiku") and not game.hud.panel_open, "Completing the charm returns to exploration")
	game.show_journal()
	var checkpoint := JSON.stringify(rules.state)
	for entry: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if entry.tooltip_text == "回看 · 小相机挂饰":
			entry.pressed.emit()
			break
	if not press("返回手记"):
		return
	require(JSON.stringify(rules.state) == checkpoint, "Reopening the classroom charm in the journal never changes story state")
	game.hud.close()
	game.linear_preview.classroom_agreement()
	if not await drain_dialogue():
		return
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and view.kind == "phone" and not rules.flag("proAgreed"), "The fog-valley phone photo opens before group discussion")
	if not formal_art(view.asset, "phone-fog-valley.png", Vector2i(1200, 900)):
		return
	await process_frame
	await capture_investigation("phone")
	game.hud.set_desktop_mode(false)
	var phone_extent: Vector2 = view.framing().size * view.fit_scale()
	require(phone_extent.x <= view.size.x + .01 and phone_extent.y <= view.size.y + .01 and view.zoom == 1.0,
		"Phone frame fits the available touch-mode view without clipping")
	game.hud.set_desktop_mode(true)
	if not press("继续") or not await drain_dialogue():
		return
	if not await wait_for(closeup_visible, "The classroom agreement still opens its original CG") or not press("继续"):
		return
	if not await wait_for(func(): return game.hud.dialog, "The classroom CG returns to dialogue") or not await drain_dialogue():
		return
	fixture("arrival", "station-office")
	game.linear_preview.interact("ticket-0716")
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and view.kind == "ticket" and not view.punched and not rules.flag("ticketFound"), "The intact ticket opens before the time change")
	if not formal_art(view.asset, "ticket-0716-intact.png", Vector2i(1000, 480)):
		return
	if not press("继续") or not await drain_dialogue():
		return
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "Ticket resonance completes and opens post-transition dialogue") or not await drain_dialogue():
		return
	require(rules.flag("ticketFound") and rules.active_era() == "0716", "Ticket investigation preserves the original era trigger")
	game.score.set_sfx_enabled(true)
	Investigation.ticket_document(game, true, "票根还留在手中。", Callable())
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(view.animating and not view.punched and button("继续").disabled, "Live ticket punch starts with intact paper and locked continuation"):
		return
	if not formal_art(view.asset, "ticket-0716-intact.png", Vector2i(1000, 480)):
		return
	await create_timer(.16).timeout
	require(view.animating and view.ticket_press < 1.0 and not view.punched, "Ticket compresses before the punched corner appears")
	button("继续").pressed.emit()
	game.handle_back()
	require(game.hud.panel_open and view.animating, "Ticket punch cannot be interrupted by repeat input or back")
	if not await wait_for(func(): return view.punched, "Ticket changes to its punched state"):
		return
	if not formal_art(view.asset, "ticket-0716-punched.png", Vector2i(1000, 480)):
		return
	var paper_playing := false
	for voice: AudioStreamPlayer in game.score.sfx_pool:
		paper_playing = paper_playing or (voice.playing and voice.stream == GameScore.PAGE)
	require(paper_playing, "Live punch plays the existing paper sound at the state change")
	if not await wait_for(func(): return not view.animating and not button("继续").disabled, "Ticket punch releases the continuation button"):
		return
	await capture_investigation("ticket")
	if not press("继续"):
		return
	Investigation.ticket_document(game, true, "票根", Callable(), "返回手记", true)
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(view.punched and not view.animating and not button("返回手记").disabled, "Replayed punched ticket is immediately available without animation")
	if not press("返回手记"):
		return
	game.reduced_motion = true
	Investigation.ticket_document(game, true, "票根", Callable())
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(view.punched and not view.animating and not button("继续").disabled, "Reduced-motion ticket punch swaps instantly")
	game.reduced_motion = false
	game.score.set_sfx_enabled(false)
	if not press("继续"):
		return
	rules.state.flags.ticketPunched = true
	game.show_item("ticket0716")
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and view.punched, "The bag shows the punched ticket in July 16")
	if not formal_art(view.asset, "ticket-0716-punched.png", Vector2i(1000, 480)):
		return
	rules.unlock_era("0715")
	rules.state.era = "0715"
	game.show_item("ticket0716")
	view = game.hud.overlay.find_child("InvestigationPreview", true, false)
	require(is_instance_valid(view) and not view.punched, "The same ticket returns intact in July 15")
	if not formal_art(view.asset, "ticket-0716-intact.png", Vector2i(1000, 480)):
		return
	game.hud.close()

func saya_intro() -> void:
	fixture("arrival", "prologue-school")
	await process_frame
	var frame: Rect2 = game.hud.scene_frame.get_rect()
	game.linear_preview.interact("pro-saya")
	if not await drain_dialogue():
		return
	if not await wait_for(func(): return is_instance_valid(game.hud.closeup_picture) and game.hud.overlay.modulate.a >= 0.999,
		"Saya's first personal conversation fades into her CG"):
		return
	require(game.hud.closeup_picture.texture.resource_path == "res://content/cg-prologue-saya.png"
		and game.hud.closeup_picture.get_rect().is_equal_approx(frame) and not game.hud.play.visible,
		"The actual Saya artwork fits the fixed game cell without gameplay buttons")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/saya-intro-cg.png"))
	if not press("继续"):
		return
	if not await wait_for(func(): return not game.hud.panel_open and not game.in_cutscene,
		"Saya's CG fades back to classroom exploration"):
		return
	game.linear_preview.interact("pro-saya")
	require(game.hud.dialog and game.active_dialogue[0][0] == "纱夜" and not closeup_visible()
		and rules.flag("proTalkedSaya") and rules.state.seen.count("cg-prologueSaya") == 1,
		"Saya gives her short repeat response without replaying the first encounter")
	await drain_dialogue()

func memory_face_pixels(picture: TextureRect) -> PackedByteArray:
	var frame := root.get_texture().get_image()
	var scene := picture.get_global_rect()
	var scale_to_frame := Vector2(frame.get_size()) / root.get_visible_rect().size
	var cheek := Vector2i((scene.position + scene.size * Vector2(0.73,0.27)) * scale_to_frame)
	return frame.get_region(Rect2i(cheek - Vector2i(20,14), Vector2i(40,28))).get_data()

func check_memory_motion(frozen: bool) -> void:
	var picture: TextureRect = game.hud.closeup_picture
	var effect := picture.material as ShaderMaterial
	if not require(effect != null and effect.shader == StoryRules.MioRoom.MEMORY_SHADER
		and effect.get_shader_parameter("still") == frozen, "The memory uses the selected motion setting"):
		return
	if not await wait_for(func(): return picture.modulate.a >= 0.999, "The memory is readable"):
		return
	await RenderingServer.frame_post_draw
	var first := memory_face_pixels(picture)
	await create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	require((first == memory_face_pixels(picture)) == frozen,
		"Reduced motion freezes the face pixels" if frozen else "The mosaic visibly displaces pixels inside the face")

func capture_memory_clip() -> void:
	if "--capture-room-memory" not in OS.get_cmdline_user_args():
		return
	var folder := ProjectSettings.globalize_path("res://.godot/qa-mio-memory")
	DirAccess.make_dir_recursive_absolute(folder)
	var start := Time.get_ticks_msec()
	for index in 36:
		while Time.get_ticks_msec() < start + index * 80:
			await process_frame
		await RenderingServer.frame_post_draw
		if not require(root.get_texture().get_image().save_jpg(folder.path_join("frame-%02d.jpg" % index), 0.97) == OK,
			"Captured memory frame %d" % index):
			return

func enter_mio_room() -> void:
	fixture("arrival","prologue-school","present",{"proAgreed":true})
	game.actions.leave_classroom()
	if not await wait_for(func(): return (is_instance_valid(game.viewpoint_cover)
		and game.viewpoint_cover.get_node("Intertitle").is_visible_in_tree()), "The school exit displays the room intertitle"):
		return
	var cover: ColorRect = game.viewpoint_cover
	var title: Label = cover.get_node("Intertitle")
	require(cover.color == Color.BLACK and cover.get_global_rect().is_equal_approx(game.get_viewport_rect())
		and cover.get_child_count() == 1 and title.get_theme_color("font_color") == Color.WHITE
		and title.text == "当晚　22:40\n澪的房间", "The entire frame contains only the white time and place on black")
	await capture_investigation("mio-room-title")
	if not await wait_for(func(): return rules.state.zone == StoryRules.MioRoom.ID and game.hud.dialog and not game.in_cutscene,
		"The title resolves into the apartment before the phone rings"):
		return
	await drain_dialogue()
	await capture_investigation("mio-room")
	game.linear_preview.place_player(Vector2i(6,2),2)
	game.update_focus()
	game.on_action("inspect")
	if not await continue_to_line("一个人住的头一晚"):
		return
	game.hud.finish_typing()
	await capture_investigation("mio-room-rabbit")
	await drain_dialogue()
	var prop_visible := func(path: String):
		return game.map.world.get_children().any(func(n): return n is Sprite2D and n.texture != null and n.texture.resource_path == path)
	require(prop_visible.call(StoryRules.MioRoom.PHONE) and prop_visible.call(StoryRules.MioRoom.BAG)
		and not game.map.is_outdoor, "The phone and satchel are drawn in the quiet apartment")
	game.linear_preview.place_player(Vector2i(3,4),3)
	game.update_focus()
	var brackets: Sprite2D = game.map.focus_frame
	var visual_center: Vector2 = brackets.position + brackets.texture.get_size() * 0.5 + game.map.focus_ring.position
	require(visual_center.is_equal_approx(Vector2(110,82)), "The visible corners frame the phone on the desktop")
	await capture_investigation("mio-room-phone-focus")
	game.on_action("inspect")
	require(game.hud.dialog and game.active_dialogue[0][0] == "纱夜 · 短信", "Facing the desk reads the incoming message")
	require(not game.map.focus_ring.visible and is_zero_approx(game.map.markers["room-phone"].modulate.a), "The investigation prompt clears while Mio texts")
	game.hud.finish_typing()
	await capture_investigation("mio-room-sms")
	await drain_dialogue()
	require(not prop_visible.call(StoryRules.MioRoom.PHONE) and prop_visible.call(StoryRules.MioRoom.BAG),
		"Reading pockets the phone while the satchel stays on the bed")
	game.linear_preview.place_player(Vector2i(7,5),3)
	game.update_focus()
	game.on_action("inspect")
	if not await continue_to_line("一截白袖"):
		return
	require(shows_still("mio-room-cord.png"), "The cord memory occupies one dialogue beat")
	game.hud.finish_typing()
	await check_memory_motion(false)
	await capture_investigation("mio-room-memory")
	await capture_memory_clip()
	game.score.set_sfx_enabled(true)
	if not await continue_to_line("楼下有辆车"):
		return
	require(game.score.sfx_pool.any(func(voice: AudioStreamPlayer):
		return voice.playing and voice.stream.resource_path == "res://content/passing-car.wav"), "A passing car sounds as the bedroom returns")
	game.score.set_sfx_enabled(false)
	require(not is_instance_valid(game.hud.closeup_picture), "The apartment returns when Mio hears the car downstairs")
	await drain_dialogue()
	require(not prop_visible.call(StoryRules.MioRoom.BAG) and rules.flag("linearRoomPacked")
		and saved_state().get("flags",{}).get("linearRoomPacked",false), "The packed satchel and its checkpoint agree")

func boarding_platform() -> void:
	await enter_mio_room()
	if failed:
		return
	game.linear_preview.place_player(Vector2i(4,5),0)
	game.update_focus()
	game.on_action("inspect")
	if not await wait_for(func():
		if not is_instance_valid(game.map.railway):
			return false
		var wave: AtlasTexture = game.map.railway.people[3].texture
		return wave.atlas == NightTrain.PASSENGERS and game.map.railway.people[4].position.x > 640,
		"Saya waves while Mio walks in from the right"):
		return
	require(game.map.railway.commuters.size() == 3 and not game.hud.play_dock.visible,
		"The other passengers wait nearby and the bedroom departure control clears")
	await capture_investigation("departure-greeting")
	if not await wait_for(func(): return is_instance_valid(game.map.railway) and game.map.railway.train.position.x > -440.0,
		"The origin train approaches the five waiting passengers"):
		return
	require(rules.state.zone == StoryRules.MioRoom.ID and saved_state().get("zone","") == StoryRules.MioRoom.ID
		and game.map.current_zone_id == "departure-platform"
		and game.map.world.has_node("TileLayer_DepartureApron") and game.map.railway.people.size() == 5,
		"The origin set preserves the packed apartment checkpoint until boarding")
	var city: Array = game.map.world.get_children().filter(func(node: Node):
		return node is Sprite2D and node.texture and node.texture.resource_path == "res://content/departure-skyline.png")
	require(city.size() == 1 and is_equal_approx(city[0].scale.x, city[0].scale.y),
		"The city backdrop retains its painted proportions in the live scene")
	await capture_investigation("departure-platform")
	if not await wait_for(func(): return is_instance_valid(game.map.railway) and float(game.map.railway.doors.get_shader_parameter("opening")) >= .98,
		"The train stops and opens the physical door before the first passenger boards"):
		return
	await capture_investigation("departure-door")
	if not await wait_for(func(): return (is_instance_valid(game.map.railway) and game.map.railway.people[1].visible
		and game.map.railway.people[1].position.y < game.map.railway.sill.y - 10.0),
		"The passengers cross the open sill in order"):
		return
	await capture_investigation("departure-boarding")
	if not await wait_for(func(): return rules.state.zone == "prologue-train" and game.hud.dialog and not game.in_cutscene,
		"All five passengers board before control transfers to the carriage"):
		return
	require(game.from == NightTrain.BOARDING_TILE and game.facing == 2, "Mio enters beside the middle door facing along the aisle")
	await drain_dialogue()

func slope_and_shrine() -> void:
	for stage in ["station","aftermath","search_riku","ch3_ascent"]:
		var shrine: bool = stage in ["search_riku","ch3_ascent"]
		var zone: String = "village-upper" if shrine else StoryRules.Terraces.SLOPE
		fixture(stage,zone,"present" if stage in ["aftermath","ch3_ascent"] else "0716",
			{"lantern":true,"lampFound":true,"ticketPunched":true,"linearTimetableRead":true})
		var tile := Vector2i(8,4) if shrine else Vector2i(6,6)
		game.linear_preview.place_player(tile,3)
		game.changed()
		game.map.update_view(Vector2(tile),3,-1.0,rules,1.0)
		var sealed: bool = stage in ["search_riku","aftermath"]
		require(game.map.bridge_mist.size() == int(sealed), "Fog state matches the walkable route in " + stage)
		require(game.map.woodland_mist.size() == (0 if shrine else 3), "Thin woodland fog stays separate from the impassable bank")
		if not shrine:
			var trees: Array = rules.maps[zone].scenery.filter(func(item): return item.art == "station-slope-cedars")
			require(trees.any(func(tree): return tree.at[1] < 320 and tree.depth > 320),
				"Whole crowns reach over the shoulder with their roots in the forest")
			game.map.set_reduced_motion(true)
			for layer: ShaderMaterial in game.map.woodland_mist:
				require(layer.get_shader_parameter("calm") == 1.0, "Reduced motion holds this layer of mist still")
			game.map.set_reduced_motion(false)
		require(rules.is_open(zone,tile + Vector2i.UP) != sealed, "The first stair above the landing follows the visible fog")
		await capture_investigation(("shrine-" if shrine else "slope-") + ("mist" if sealed else "open"))
		if not shrine and not sealed:
			game.linear_preview.place_player(Vector2i(24,8),2)
			game.map.update_view(Vector2(game.from),2,-1.0,rules,1.0)
			await capture_investigation("slope-village-sign")

func seat_back_covers(back: Polygon2D, rider: Sprite2D, point_in_pose: Vector2) -> bool:
	var point := rider.to_global(rider.get_rect().position + point_in_pose)
	return back.z_index > rider.z_index and Geometry2D.is_point_in_polygon(back.to_local(point), back.polygon)

func well_handoff() -> void:
	var flags := {"linearPhotoTouched":true, "lampFound":true, "lantern":true}
	fixture("film","town","0715",flags)
	game.linear_preview.place_player(LinearPreview.FILM_APPROACH,0)
	game.changed()
	game.linear_preview.interact("well")
	if not press("录制") or not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "Recording leaves the DV view"):
		return
	if not await continue_to_line("白雾从井沿"):
		return
	await create_timer(.65).timeout
	require(game.map.lamp.modulate.a < .01 and game.map.world.has_node("WellStreetMist"),
		"The new fog crosses the two sightlines before Mio takes over")
	if not await drain_dialogue() or not await wait_for(func(): return rules.in_fog_hunt(), "The fog search starts"):
		return
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "Mio calls from the same corner"):
		return
	require(game.from == StoryRules.MIO_AT_FILM_CORNER and game.map.lamp.modulate.a == 1.0, "The lantern is visible again in Mio's hand")
	fixture("ch3_well","town","0716",flags)
	if not await continue_to_line("她跪下来"):
		return
	await create_timer(.42).timeout
	var nagi: Dictionary = game.map.actors["linear-nagi"]
	require(is_instance_valid(nagi.sprite.texture) and nagi.anchor != MapView.feet(Vector2(11,16))
		and nagi.anchor != MapView.feet(Vector2(14,18)), "Nagi walks into the shot before she takes her place at the well")
	if not await continue_to_line("街口有人应了一声"):
		return
	if not await wait_for(func(): return game.from.x == 5, "Aoi leaves the rescue under her own power"):
		return
	require(game.map.world.get_node("RescueRope").visible and game.map.cam_override_active, "The shot stays with the rope at the well")
	await capture_investigation("well-rescue")
	await drain_dialogue()
	require(rules.state.linear_step == "ch3_find_aoi" and game.from == StoryRules.MIO_AT_WELL, "Control returns to Mio at the well")

func train_arrival() -> void:
	fixture("arrival", "prologue-train", "present", {"proAgreed": true})
	await process_frame
	if not require(game.map.carriage_air != null and not game.instant_cinematics(), "Train fixture uses live normal-motion carriage"):
		return
	game.linear_preview.interact("go-station-from-train")
	if not require(rules.state.zone == "prologue-train" and not rules.flag("linearTrainArrived"), "The door cannot leave before arrival"):
		return
	game.linear_preview.place_player(Vector2i(12,5),3)
	game.update_focus()
	require(game.focused.get("action", "") == "trn-laptop", "The developer's seat is reachable from the aisle")
	require((game.map.focus_ring.position + game.map.focus_glow.position).is_equal_approx(Vector2(400,108)),
		"The aisle prompt frames the computer on the seat")
	require(game.map.carriage_air.material.get_shader_parameter("city_segment"), "City apartments pass behind the carriage windows")
	var riders: Node2D = game.map.city_riders
	var strap_rider: Sprite2D = riders.riders[NightTrain.Pose.EAR_STRAP]
	var bench_back: Polygon2D = game.map.world.get_node_or_null("RightSeatBack")
	if not require(bench_back != null, "The near bench has a foreground backrest"):
		return
	var soles := strap_rider.to_global(Vector2(0, strap_rider.get_rect().end.y))
	require(bench_back.to_local(soles).y < 0, "The standing rider's shoes land on the aisle clear of the brass armrest")
	if not await wait_for(func(): return riders.riders[NightTrain.Pose.PAPER_READ].texture == riders.gestures[NightTrain.Pose.PAPER_READ][1],
		"The newspaper reader turns a page while the other riders keep their own time"):
		return
	require(riders.riders[NightTrain.Pose.CODER].texture == riders.gestures[NightTrain.Pose.CODER][0],
		"The coder does not move in unison with the reader")
	game.hud.show_notice("")
	await capture_investigation("carriage-city")
	game.on_action("inspect")
	if not await continue_to_line("就改了一行"):
		return
	require(not game.map.focus_ring.visible, "The cameo is unobstructed during the optional conversation")
	game.hud.finish_typing()
	await capture_investigation("carriage-developer")
	await drain_dialogue()
	game.score.set_sfx_enabled(true)
	game.linear_preview.interact("trn-window")
	await drain_dialogue()
	var cover: ColorRect = game.viewpoint_cover
	if not require(game.in_cutscene and is_instance_valid(cover) and not rules.flag("linearTrainFogLine")
		and game.map.city_riders == riders, "All city riders are still aboard when the screen begins to darken"):
		return
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	require(not saved_state().flags.get("linearTrainFogLine",false), "A save before blackout keeps the occupied carriage")
	var title: Label = cover.get_node("Intertitle")
	if not await wait_for(func(): return title.is_visible_in_tree() and is_equal_approx(cover.color.a, 1.0),
		"The last stop is covered by a fully black intertitle"):
		return
	require(title.text == "驶入雾灯线" and rules.flag("linearTrainFogLine") and not game.map.world.has_node("CityPassengers")
		and game.score.sfx_pool.any(func(voice): return voice.playing and voice.stream == GameScore.DOOR),
		"The door sounds and the carriage empties behind the line title")
	game.on_action("bag")
	game.on_action("inspect")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	require(not game.hud.panel_open and saved_state().flags.get("linearTrainFogLine",false),
		"The intertitle blocks input and its save resumes on the fog line")
	await capture_investigation("carriage-last-stop")
	game.score.set_sfx_enabled(false)
	if not await wait_for(func(): return rules.flag("linearTrainFogLine") and game.hud.dialog and not game.in_cutscene,
		"The last city stop leads into the empty fog-line carriage"):
		return
	await drain_dialogue()
	require(not game.map.world.has_node("CityPassengers") and not rules.flag("linearTrainArrived")
		and not game.map.carriage_air.material.get_shader_parameter("city_segment"), "The seats empty and the city falls away before arrival")
	await capture_investigation("carriage-fog-line")
	game.linear_preview.interact("trn-aoi")
	if not await wait_for(func(): return game.hud.dialog and game.active_dialogue[0][0] == "澪",
		"Approaching Aoi starts the group conversation"):
		return
	if not require(is_instance_valid(game.map.train_party) and game.map.train_party.get_child_count() == 5
		and not game.map.hero.visible and not game.map.actors["trn-aoi"].sprite.visible,
		"Three friends sit under the windows and two face them across the aisle before the CG"):
		return
	# Sample points in the seated pose frames: hands and props sit above the thighs and shoes.
	bench_back = game.map.world.get_node("RightSeatBack")
	for index in [3, 4]:
		var rider: Sprite2D = game.map.train_party.get_child(index)
		var prop := Vector2(23,65) if index == 3 else Vector2(58,69)
		require(not seat_back_covers(bench_back, rider, prop)
			and seat_back_covers(bench_back, rider, Vector2(35,94))
			and seat_back_covers(bench_back, rider, Vector2(35,105)),
			"The near backrest hides each seated rider's legs and leaves the DV and book visible")
	game.hud.finish_typing()
	await capture_investigation("carriage-seated")
	var dialogue_deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while game.hud.dialog and game.dialogue_at < 16 and Time.get_ticks_msec() < dialogue_deadline:
		await process_frame
		game.on_action("inspect")
	var approach_mist: ShaderMaterial = game.map.carriage_air.material
	if not require(game.hud.dialog and game.dialogue_at >= 16
		and float(approach_mist.get_shader_parameter("approach")) >= .65
		and is_zero_approx(float(approach_mist.get_shader_parameter("arrival")))
		and not rules.flag("linearTrainArrived"), "Window lights thin out during conversation without committing arrival"):
		return
	if not await drain_dialogue():
		return
	var token: int = game.cutscene_token
	var tile: Vector2i = game.from
	var started := Time.get_ticks_msec()
	if not require(NightTrain.remaining(rules.state.flags).is_empty() and game.in_cutscene and game.score.train_muffled
		and not rules.flag("linearTrainArrived"), "One group conversation commits all four talks and starts the arrival beat"):
		return
	await create_timer(0.35).timeout
	var mist: ShaderMaterial = game.map.carriage_air.material
	var partial := float(mist.get_shader_parameter("arrival"))
	if not require(partial > 0.0 and partial < 1.0 and game.in_cutscene and not game.hud.dialog,
		"The carriage mist animates before the announcement"):
		return
	# Inject the application notification deterministically into the actual game node.
	# This exercises the focus-loss/save path without relying on OS window switching.
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var checkpoint := saved_state()
	require(game.cutscene_token == token and game.in_cutscene and game.from == tile
		and NightTrain.remaining(checkpoint.get("flags", {})).is_empty(),
		"Focus-out preserves the active cinematic token and saves the group checkpoint")
	game.on_action("inspect")
	game.on_action("bag")
	require(not game.hud.panel_open and game.from == tile, "Arrival beat rejects exploration actions")
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene,
		"Announcement appears after the focus-out arrival beat"):
		return
	print("Train beat elapsed: %d ms" % (Time.get_ticks_msec() - started))
	require(Time.get_ticks_msec() - started >= 1950 and is_equal_approx(float(mist.get_shader_parameter("arrival")), 1.0),
		"Arrival uses the real roughly 2.1-second beat and completes the mist tween")
	if not await drain_dialogue():
		return
	if not await wait_for(closeup_visible, "Arrival CG opens after its curtain beat"):
		return
	require(rules.flag("linearTrainArrived") and "cg-prologueTrain" in rules.state.seen,
		"The announcement commits the arrival flag and CG")
	if not await wait_for(func(): return game.hud.overlay.modulate.a > .99, "The train CG is fully revealed"):
		return
	await capture_investigation("carriage-cg")
	if not press("继续"):
		return
	if not await wait_for(func(): return not game.hud.panel_open and not game.in_cutscene, "Arrival CG fades back to exploration"):
		return
	require(game.from == Vector2i(11,4) and game.map.actors["trn-saya"].anchor == MapView.feet(Vector2(12,4))
		and not game.map.cam_override_active,"Mio and Saya stand up beside the same window bench after the close-up")
	if not resume_preview():
		return
	await process_frame
	require(rules.state.zone == "prologue-train" and rules.flag("linearTrainArrived") and not game.hud.panel_open
		and not game.in_cutscene and game.score.train_muffled
		and is_equal_approx(float(game.map.carriage_air.material.get_shader_parameter("arrival")), 1.0),
		"Resuming the arrived train keeps its atmosphere without replaying the announcement")
	game.linear_preview.interact("go-station-from-train")
	if not await wait_for(func(): return is_instance_valid(game.map.railway) and game.map.railway.people[1].modulate.a > .85 and game.map.railway.people[1].visible,
		"The arrived save opens the same door and the party steps onto the station"):
		return
	require(game.in_cutscene and not game.map.hero.visible and not game.map.actors["st-aoi"].sprite.visible,
		"Only the disembarking cast is visible at the door")
	await capture_investigation("station-disembark")
	if not await wait_for(func(): return not is_instance_valid(game.map.railway) and game.hud.dialog and not game.in_cutscene,
		"The train clears the platform before Riku comments on its silent departure"):
		return
	await drain_dialogue()
	require(game.map.hero.visible and game.map.actors["st-aoi"].sprite.visible and not game.map.cam_override_active
		and game.from == Vector2i(17,10), "Control returns at the destination with the party and station office accessible")
	await capture_investigation("station-control")

func reduced_railway() -> void:
	fixture("arrival","prologue-school","present",{"proAgreed":true})
	game.on_action("pause")
	if not press("动画与光雾 · 正常") or not press("回到游戏"):
		return
	game.actions.leave_classroom()
	if not await wait_for(func(): return rules.state.zone == StoryRules.MioRoom.ID and game.hud.dialog and not game.in_cutscene,
		"Reduced motion still takes Mio home through the static time card"):
		return
	await drain_dialogue()
	game.linear_preview.interact("room-phone")
	require(game.hud.reduced_motion and not game.hud.typing, "Changing the pause-menu preference immediately makes the SMS static")
	await drain_dialogue()
	game.linear_preview.interact("room-bag")
	await continue_to_line("一截白袖")
	require(shows_still("mio-room-cord.png"), "Reduced motion keeps the memory readable")
	await check_memory_motion(true)
	await capture_investigation("mio-room-memory-still")
	await drain_dialogue()
	game.linear_preview.interact("go-prologue-train")
	require(game.in_cutscene and game.map.current_zone_id == "departure-platform" and game.hud.dialog
		and "23:18" in game.active_dialogue[0][0] and not game.hud.typing, "Reduced motion shows the meeting and time on the still platform")
	await capture_investigation("departure-still")
	game.on_action("inspect")
	require(game.from == NightTrain.BOARDING_TILE and rules.state.zone == "prologue-train" and game.hud.dialog
		and not game.in_cutscene and not is_instance_valid(game.map.railway), "Continuing the still boards at the same carriage doorway")
	await drain_dialogue()
	game.linear_preview.interact("trn-window")
	await drain_dialogue()
	if not await wait_for(func(): return (rules.flag("linearTrainFogLine") and is_instance_valid(game.viewpoint_cover)
		and game.viewpoint_cover.color.a == 1.0 and game.viewpoint_cover.get_node("Intertitle").is_visible_in_tree()),
		"Reduced motion holds the same static fog-line title"):
		return
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene and not game.map.world.has_node("CityPassengers"),
		"Reduced motion returns to the empty carriage after the title"):
		return
	fixture("arrival","prologue-train","present",{"proAgreed":true,"linearTrainArrived":true})
	game.linear_preview.interact("go-station-from-train")
	require(rules.state.zone == "station" and game.from == Vector2i(17,10) and game.map.hero.visible
		and game.hud.dialog and not is_instance_valid(game.map.railway), "Reduced motion reaches the playable platform and arrival conversation immediately")
	await drain_dialogue()
	game.on_action("pause")
	if not press("动画与光雾 · 静稳") or not press("回到游戏"):
		return

func dv_playback() -> void:
	fixture("dry_well", "town", "0715", {"prologueDone": true, "townReached": true,
		"linearFirstRecording": true, "linearPhotoTouched": true})
	game.score.set_sfx_enabled(true)
	game.linear_preview.interact("well")
	if not await drain_dialogue():
		return
	var play := button("播放")
	var done := button("对照井口")
	var tapes: Array[Node] = game.hud.overlay.find_children("*", "AudioStreamPlayer", true, false)
	if not require(is_instance_valid(play) and is_instance_valid(done) and not done.visible and done.disabled,
		"DV completion is hidden and disabled before playback"):
		return
	if not require(tapes.size() == 1 and not (tapes[0] as AudioStreamPlayer).playing, "DV tape starts paused"):
		return
	var tape := tapes[0] as AudioStreamPlayer
	# Start with a rendered, idle viewer; loading the video can take an entire frame.
	await RenderingServer.frame_post_draw
	await process_frame
	var started := Time.get_ticks_msec()
	if not press("播放"):
		return
	await create_timer(1.0).timeout
	require(tape.playing and play.disabled and done.disabled and not done.visible and not rules.flag("linearRainReplayed"),
		"After one real second DV playback still locks replay and progression")
	if not await wait_for(func(): return done.visible and not done.disabled, "DV unlocks completion after playback"):
		return
	var elapsed := Time.get_ticks_msec() - started
	print("DV playback elapsed: %d ms" % elapsed)
	require(elapsed >= 2500 and not tape.playing and play.text == "再听一次" and not play.disabled and not rules.flag("linearRainReplayed"),
		"The 2.6-second playback gate runs in real time; playback alone does not commit progress")
	if not press("对照井口"):
		return
	require(rules.flag("linearRainReplayed") and saved_state().get("flags", {}).get("linearRainReplayed", false),
		"Confirming completed playback commits the rain evidence to disk")
	game.score.set_sfx_enabled(false)

func chapter_end() -> void:
	fixture("discovery", "town", "present", {"prologueDone": true, "townReached": true,
		"linearWellSearched": true, "linearShutterSearched": true, "linearAoiByWell": true})
	if not require(rules.controlled_actor() == 0 and game.map.actors.has("linear-aoi") and not game.map.actors.has("linear-mio"),
		"Mio stays playable while Aoi appears as a separate companion at the well"):
		return
	game.linear_preview.interact("well")
	if not await drain_dialogue():
		return
	if not await wait_for(closeup_visible, "The discovery opens Aoi's pendant CG"):
		return
	if not press("继续"):
		return
	if not await wait_for(func(): return not game.in_cutscene and is_instance_valid(button("试着转动镜头")), "CG fades into the rusted charm investigation"):
		return
	var preview = game.hud.overlay.find_child("InvestigationPreview", true, false)
	if not require(is_instance_valid(preview) and preview.rusty and game.hud.play.visible
		and not game.hud.stick.visible and not rules.flag("linearPendantFound"), "The rusted object is examined independently before story completion"):
		return
	if not formal_art(preview.asset, "charm-rusted.png", Vector2i(768, 768)):
		return
	await capture_investigation("rusted")
	require(preview.framing() == Rect2(48, 16, 580, 544), "Rusted charm retains the same body and pivot framing as the clean charm")
	if not press("试着转动镜头"):
		return
	await create_timer(0.35).timeout
	if not require(is_zero_approx(preview.angle) and is_zero_approx(preview.shake), "The corroded lens refuses to rotate"):
		return
	if not press("继续"):
		return
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "Object investigation returns to the final dialogue"):
		return
	if not await drain_dialogue():
		return
	var started := Time.get_ticks_msec()
	var checkpoint := saved_state()
	if not require(game.in_cutscene and rules.state.linear_step == "complete" and rules.flag("linearPendantFound") and rules.controlled_actor() == 0
		and checkpoint.get("linear_step") == "complete" and checkpoint.get("flags", {}).get("linearPendantFound", false),
		"The final dialogue commits the completion checkpoint before the chapter fade"):
		return
	await create_timer(0.35).timeout
	require(game.in_cutscene and not game.hud.panel_open and game.map.blackout_mix > 0.0,
		"Chapter blackout animates before the end card")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not await wait_for(func(): return game.hud.panel_open and not game.in_cutscene and is_instance_valid(button("返回标题")),
		"The end card appears after focus-out during the blackout"):
		return
	print("Chapter blackout elapsed: %d ms" % (Time.get_ticks_msec() - started))
	require(Time.get_ticks_msec() - started >= 1150 and game.hud.overlay.modulate.a < 1.0,
		"The chapter uses a real blackout beat followed by an overlay fade")
	if not await wait_for(func(): return is_equal_approx(game.hud.overlay.modulate.a, 1.0), "The chapter end card finishes fading in"):
		return
	if not press("返回标题") or not press("章节与存档") or not press("继续试玩"):
		return
	await process_frame
	require(rules.state.linear_step == "complete" and rules.flag("linearPendantFound") and game.hud.panel_open
		and not game.in_cutscene and is_instance_valid(button("返回标题")) and game.map.blackout_mix == 1.0,
		"Resuming the completed chapter restores the end card directly")

func bridge_stills() -> void:
	fixture("river_water", "town", "0715", {"linearComparedWell": true})
	game.linear_preview.interact("linear-bridge")
	if not require(shows_still("bridge-footprints-0715-start.png"), "Riku calls out with his shoe covering the print"):
		return
	if not await continue_to_line("桥头积了一层细沙"):
		return
	await capture_investigation("bridge-shoeprint")
	require(shows_still("bridge-footprints-0715-end.png") and not rules.flag("linearBridgeChecked"),
		"Stepping back reveals the aligned footprint before the clue is committed")
	if not await continue_to_line("……是我刚踩的"):
		return
	require(shows_still("bridge-footprints-0715-end.png"), "The print remains visible as Riku recognizes his own footprint")
	if not await drain_dialogue():
		return
	require(rules.flag("linearBridgeChecked") and not is_instance_valid(game.hud.closeup_picture),
		"Finishing the optional bridge investigation clears the picture and records the clue")

func crane_interlude() -> void:
	if not press("进入间章") or not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "The chapter fades straight to the twins"):
		return
	if not require(game.map.crane_twins.size() == 2 and not game.map.hero.visible and not game.map.lamp.visible
		and game.map.actors.is_empty() and game.from == StoryRules.MIO_AT_EAVES and game.hud.area.text == "童年",
		"Only the two childhood actors appear beneath the eave"):
		return
	var eaves_camera: Vector2 = game.map.camera.position
	game.hud.finish_typing()
	await capture_investigation("twins-map-fold")
	if not await continue_to_line("给我看看"):
		return
	require(game.map.crane_twins[0].texture.region.position.y > 0 and game.map.crane_twins[1].texture.region.position.y > 0,
		"Both children lift their folded paper on the map")
	await capture_investigation("twins-map-lift")
	if not await continue_to_line("女孩低下头") or not require(shows_still("cg-crane-wish-start.png"), "The twins' exchange leads into the folding CG"):
		return
	if not await wait_for(func(): return game.hud.overlay.modulate.a >= .999, "The folding illustration finishes fading in"):
		return
	game.hud.finish_typing()
	await capture_investigation("crane-folding")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	if not await wait_for(func(): return shows_still("cg-crane-wish.png"), "Space advances to the raised crane on '姐姐，你看'"):
		return
	if not await continue_to_line("那这只先替我们记着"):
		return
	await capture_investigation("crane-promise")
	if not resume_preview() or not require(game.hud.dialog and game.map.crane_twins.size() == 2 and not rules.flag("linearCraneMemory"),
		"An interrupted memory resumes with the two children"):
		return
	if not await drain_dialogue() or not await wait_for(func(): return rules.state.linear_step == "interlude_search" and game.hud.dialog and not game.in_cutscene,
		"Saya calls Mio back to the present at the same eave"):
		return
	if not require(game.from == StoryRules.MIO_AT_EAVES, "Mio wakes at the same eave") \
		or not require(game.map.crane_twins.is_empty() and game.map.hero.visible and game.map.actors.has("linear-saya"),
			"Mio and Saya replace the childhood cast") \
		or not require(rules.active_era() == "present" and "葵一个人跑了" in game.active_dialogue[0][1],
			"Saya tells Mio that Aoi ran off"):
		return
	require(game.map.camera.position == eaves_camera, "The childhood and present veranda match at identical screen coordinates")
	game.hud.finish_typing()
	await capture_investigation("eaves-saya")
	if not resume_preview() or not require(game.hud.dialog and "葵一个人跑了" in game.active_dialogue[0][1], "A save during Saya's call repeats the lead"):
		return
	if not await drain_dialogue() or not resume_preview():
		return
	if not require(not game.hud.panel_open and rules.flag("linearInterludeHeardSaya") and rules.controlled_actor() == 0
		and saved_state().get("linear_step") == "interlude_search" and "cg-linearAoiPromise" not in rules.state.seen,
		"The search resumes in exploration before the Chapter 3 CG"):
		return
	# The route suite walks the entire path. Here check the normal interaction and CG transition at its destination.
	var aoi: Vector2i = rules.linear_staged_actors("town")["linear-aoi"]
	for i in 4:
		var beside: Vector2i = aoi - StoryRules.DIRECTIONS[i]
		if rules.is_open("town", beside):
			game.linear_preview.place_player(beside, i)
			break
	game.update_focus()
	if not require(game.focused.get("action") == "linear-aoi", "Mio can speak to Aoi by the south well"):
		return
	await capture_investigation("found-aoi")
	game.on_action("inspect")
	if not await drain_dialogue() or not await wait_for(func(): return rules.state.linear_step == "ch3_route" and game.hud.dialog, "Aoi recalls looking for Riku"):
		return
	if not await drain_dialogue() or not await wait_for(func(): return closeup_visible() and is_instance_valid(button("继续")) and not game.in_cutscene,
		"Finding Aoi fades into the Chapter 3 opening"):
		return
	require(game.hud.closeup_picture.texture.resource_path == "res://content/cg-linear-aoi-last-promise.png" and rules.controlled_actor() == 8,
		"The opening CG and the viewpoint switch follow the reunion")
	if not press("继续") or not await wait_for(func(): return game.hud.dialog, "The opening CG returns to the four companions") or not await drain_dialogue():
		return
	require(rules.flag("linearCh3Intro") and rules.state.linear_step == "ch3_route", "The south alley remains the first Chapter 3 investigation")

func active_phone_film(file: String) -> VideoStreamPlayer:
	var film := game.hud.overlay.find_child("Chapter3PhoneVideo", true, false) as VideoStreamPlayer
	if not require(is_instance_valid(film) and film.is_visible_in_tree() and film.is_playing()
		and film.stream is VideoStreamTheora and film.stream.resource_path == "res://content/investigation/" + file,
		"The phone plays the shipped film: " + file):
		return null
	return film

func open_warning_entry() -> bool:
	for entry: Button in game.hud.overlay.find_children("*", "Button", true, false):
		if entry.tooltip_text == "回看 · 红白身影的警告":
			entry.pressed.emit()
			return true
	return require(false, "The recording can be opened from its journal entry")

func sharing_aoi_recording() -> void:
	fixture("ch3_warning", "village-shrine", "0716", {
		"linearCh3DateConfirmed": true, "linearCh3HallOpen": true, "linearCh3RiteSolved": true})
	game.linear_preview.interact("linear-miko")
	if not await drain_dialogue():
		return
	var standby := game.hud.overlay.find_child("Chapter3PhonePicture", true, false) as TextureRect
	if not require(is_instance_valid(standby) and standby.texture.resource_path.ends_with("/phone-miko-warning.png")
		and standby.find_children("*", "VideoStreamPlayer", true, false).is_empty(), "Aoi frames the still before recording") or not press("录制"):
		return
	var film := active_phone_film("phone-miko-warning-full.ogv")
	if not film:
		return
	var subtitle := game.hud.overlay.find_child("Chapter3PhoneSubtitle", true, false) as Label
	if not await wait_for(func(): return film.stream_position > .15, "Aoi's camera starts decoding"):
		return
	var first_frame := film.get_video_texture().get_image().get_data()
	if not require(not first_frame.is_empty() and film.get_video_texture().get_size() == Vector2(720, 960)
		and absf(film.size.x / film.size.y - .75) < .01 and subtitle.text.begins_with("红白身影：快回去")
		and button("继续").disabled and not rules.flag("linearCh3WarningRecorded"), "The portrait recording holds the opening subtitle and story gate"):
		return
	if not await wait_for(func(): return subtitle.text.begins_with("葵：为什么") and film.stream_position >= 2.1, "The second subtitle follows the film"):
		return
	await capture_investigation("phone-warning-record")
	if not await wait_for(func(): return subtitle.text.begins_with("红白身影：别分开") and film.stream_position >= 3.7, "The last subtitle starts on the turn"):
		return
	if not await wait_for(func(): return not button("继续").disabled, "The full recording ends before confirmation"):
		return
	var tail := film.get_video_texture().get_image().get_data()
	await create_timer(.16).timeout
	if not require(not film.is_playing() and not tail.is_empty() and tail != first_frame and tail == film.get_video_texture().get_image().get_data()
		and not rules.flag("linearCh3WarningRecorded"), "The final decoded image holds while Aoi waits to confirm"):
		return
	await capture_investigation("phone-warning-end")
	if not press("继续") or not await drain_dialogue():
		return
	if not require(rules.state.linear_step == "ch3_share" and saved_state().get("flags", {}).get("linearCh3WarningRecorded", false)
		and not rules.flag("linearCh3WarningShared"), "Confirming the recording saves it before the group sees it"):
		return
	game.linear_preview.interact("linear-soma")
	if not await drain_dialogue() or not await wait_for(func(): return closeup_visible() and game.hud.overlay.modulate.a >= .999, "Aoi urgently shows the full forest CG"):
		return
	var art: TextureRect = game.hud.closeup_picture
	if not require(art.texture.resource_path == "res://content/cg-linear-aoi-warning.png" and art.texture.get_size() == Vector2(1920,1080), "The forest scene uses the full revised painting"):
		return
	var zooming := func() -> bool:
		var amount: Variant = art.material.get_shader_parameter("approach") if art.material else null
		return amount is float and amount > 0.1
	if not press("继续") or not await wait_for(zooming, "The camera moves toward the phone glass"):
		return
	var meters := func(): return game.hud.overlay.find_child("Chapter3PhoneProgress", true, false) as ProgressBar
	if not await wait_for(func(): return is_instance_valid(meters.call()), "The zoom cuts into Aoi's local recording"):
		return
	var meter: ProgressBar = meters.call()
	film = active_phone_film("phone-miko-warning-turn.ogv")
	subtitle = game.hud.overlay.find_child("Chapter3PhoneSubtitle", true, false) as Label
	if not film or not require(is_equal_approx(meter.max_value, 1.9) and button("继续").disabled
		and subtitle.text.begins_with("红白身影：别分开"), "The group sees just the turn with its matching subtitle"):
		return
	if not await wait_for(func(): return not button("继续").disabled, "The short excerpt plays to completion") or not press("继续") or not await drain_dialogue():
		return
	require(rules.state.linear_step == "ch3_shop" and rules.flag("linearCh3WarningShared"), "The shared warning sends the party to the shop")
	game.show_journal()
	if not open_warning_entry() or not press("播放"):
		return
	film = active_phone_film("phone-miko-warning-full.ogv")
	if not film:
		return
	meter = meters.call()
	if not require(is_instance_valid(meter) and is_equal_approx(meter.max_value,5.6), "Journal playback retains the entire recording"):
		return
	if not await wait_for(func(): return not button("返回手记").disabled, "The full recording finishes before returning to the journal") or not press("返回手记"):
		return
	game.reduced_motion = true
	if not open_warning_entry() or not press("播放"):
		return
	subtitle = game.hud.overlay.find_child("Chapter3PhoneSubtitle", true, false) as Label
	require(game.hud.overlay.find_children("*", "VideoStreamPlayer", true, false).is_empty() and subtitle.text.split("\n").size() == 3
		and not button("返回手记").disabled, "Reduced motion shows the still and the full transcript immediately")
	game.reduced_motion = false
	if not press("返回手记"):
		return
	require(rules.state.linear_step == "ch3_shop" and not rules.flag("linearCh3DeliveryMatched"), "Reading the recording leaves the shop inquiry pending")

func chapter_blocking() -> void:
	fixture("arrival", "station", "present", {"proTalkedRiku":true, "proTalkedSoma":true, "proAgreed":true})
	game.change_zone("station-office")
	var saya: Dictionary = game.map.actors["linear-saya"]
	var cabinet := MapView.feet(Vector2(StoryRules.SAYA_AT_CABINET))
	require(game.in_cutscene and not saya.anchor.is_equal_approx(cabinet), "Saya walks in through the office doorway")
	if not await wait_for(func(): return not game.in_cutscene and saya.anchor.is_equal_approx(cabinet), "Saya reaches the light cabinet"):
		return
	await capture_investigation("saya-at-cabinet")
	game.on_action("journal")
	require(game.hud.panel_open and not game.hud.dialog and button("回看") != null, "The journal opens from the office with the classroom evidence")
	await capture_investigation("ui-journal")

	fixture("workshop", "town-workshop", "0716", {"linearWorkshopKnotReady":true, "linearWorkshopDate":true})
	game.linear_preview.place_player(Vector2i(2,7), 3)
	game.linear_preview.interact("workbench")
	if not await continue_to_line("插头轻轻"):
		return
	game.hud.finish_typing()
	await create_timer(.7).timeout
	require(game.map.world.get_node("WorkshopCharger/Handset").visible, "The phone and its lead appear together at the outlet")
	var phone_camera: Vector2 = game.map.cam_override
	await capture_investigation("workshop-phone-july16")
	fixture("ask_water", "town-workshop", "0715", {"linearPhotoTouched":true})
	game.linear_preview.place_player(Vector2i(6,6), 3)
	game.linear_preview.interact("linear-nagi")
	if not await continue_to_line("陆转头"):
		return
	game.hud.finish_typing()
	await create_timer(.7).timeout
	require(game.map.cam_override == phone_camera and not game.map.world.get_node("WorkshopCharger/Handset").visible, "July 15 leaves the same stool and socket empty in the same shot")
	await capture_investigation("workshop-phone-july15")

	var flags := {"linearCh3RiteSolved":true, "linearCh3WarningShared":true, "lampFound":true, "lantern":true}
	fixture("ch3_shop", "village-upper", "0716", flags)
	game.linear_preview.interact("go-village-lane")
	if not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "The downhill exchange opens on the stairs"):
		return
	if not resume_preview() or not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "Resuming on the stairs restores the downhill exchange"):
		return
	var mio: Dictionary = game.map.actors["linear-mio"]
	require(mio.anchor == MapView.feet(Vector2(game.from + Vector2i.LEFT)), "Mio stands beside Aoi at the top of the last two steps")
	if not await continue_to_line("葵，拉着我的袖口。"):
		return
	await create_timer(.24).timeout
	game.hud.finish_typing()
	require(mio.anchor.distance_to(MapView.feet(LinearPreview.Chapter3.SLEEVE_REACH)) < 1, "Mio steps within reach as she offers her sleeve")
	await capture_investigation("descent-sleeve")
	await drain_dialogue()
	if not await wait_for(func(): return rules.flag("linearCh3DescentTalked"), "The pair walks down the last two steps"):
		return
	require(game.from == Vector2i(20,7) and mio.anchor.is_equal_approx(MapView.feet(Vector2(19,7))), "Both walkers stop side by side")

func south_lane_blocking() -> void:
	fixture("ch3_reunited", "town", "0716", {"lampFound":true, "lantern":true, "linearCh3RiteSolved":true,
		"linearCh3WarningShared":true, "linearCh3DeliveryMatched":true, "linearCh3Festival":true,
		"linearCh3WellWitness":true, "linearCh3FoundAoi":true})
	game.linear_preview.place_player(Vector2i(14,23), 1)
	game.linear_preview.interact("ch3-south-west")
	if not require(game.from == StoryRules.AOI_AT_WALL and game.facing == 3 and game.map.actor_facings["linear-mio"] == 3,
		"The photograph is taken facing up the alley even after a side approach"):
		return
	# The fixture opens a new gameplay viewport. Let it present the street before capturing.
	await create_timer(.25).timeout
	require(game.map.camera.get_screen_center_position().distance_to(game.map.cam_override) < 32,
		"The open-lane establishing shot has settled on the photographed corner")
	await capture_investigation("south-open-corner")
	if not await drain_dialogue() or not press("对照旧照与眼前的石墙") or not press("确认同一处墙角"):
		return
	if not await wait_for(func(): return game.hud.dialog, "The camera returns to the group") or not await continue_to_line("两个人的鞋尖"):
		return
	game.hud.finish_typing()
	await create_timer(.5).timeout
	require(game.map.world.has_node("sw-rockslide-top"), "The western wall visibly falls before the date changes")
	var camera_mark: Vector2 = game.map.camera.position
	var hand_light: Vector2 = game.map.light.position
	require(game.from == StoryRules.AOI_AT_WALL and game.facing == 0 and game.map.actor_facings["linear-mio"] == 0
		and game.map.actors["linear-mio"].anchor == MapView.feet(Vector2(StoryRules.MIO_AT_WALL)),
		"Aoi and Mio occupy adjacent places on the street side")
	await capture_investigation("south-before")
	await drain_dialogue()
	var holding := func(): return rules.flag("linearCh3AoiMissing") and not is_instance_valid(game.viewpoint_cover) and game.in_cutscene and not game.hud.panel_open
	if not await wait_for(holding, "The uncovered street holds before anyone speaks"):
		return
	await create_timer(.50).timeout
	require(not game.hud.panel_open and not game.hud.play.visible and game.in_cutscene, "The empty shot keeps both dialogue and the next search objective off screen")
	await capture_investigation("south-empty-place")
	if not await wait_for(func(): return rules.flag("linearCh3AoiMissing") and game.hud.dialog and not game.in_cutscene, "The empty place is visible after the return to the present"):
		return
	game.hud.finish_typing()
	await create_timer(.5).timeout
	require(game.from == StoryRules.MIO_AT_WALL and game.map.camera.position.distance_to(camera_mark) < 2.0
		and game.map.light.position.distance_to(hand_light) < 2.0, "The shot and Mio's lantern hold across the disappearance")
	await capture_investigation("south-after")
	if not await drain_dialogue():
		return
	game.linear_preview.place_player(Vector2i(14,23), 1)
	game.linear_preview.interact("ch3-south-west")
	var saya_foot: Vector2 = game.map.actors["linear-saya"].anchor
	var soma_foot: Vector2 = game.map.actors["linear-soma"].anchor
	var mio_foot := MapView.feet(Vector2(game.from))
	var seam := Vector2(436,727)
	require(game.from == StoryRules.MIO_AT_WALL and game.facing == 2 and game.map.actor_facings["linear-saya"] == 2
		and game.map.actor_facings["linear-soma"] == 2 and saya_foot.x < soma_foot.x and saya_foot.y > soma_foot.y
		and soma_foot.x < mio_foot.x and mio_foot.x < seam.x and mio_foot.y > seam.y,
		"The three witnesses face the right-hand seam from the same sides as the CG")
	game.hud.finish_typing()
	require(game.map.hero.texture == MapView.MIO_KNEEL and game.map.lamp.visible
		and game.map.lamp.position.distance_to(seam) < 24, "Mio kneels and her lit lantern reaches the base of the slab")
	await capture_investigation("south-three-at-rubble")

func window_interlude() -> void:
	fixture("station", "station", "0716", {"ticketFound":true, "lampFound":true, "lantern":true})
	game.linear_preview.interact("date")
	if not press("看明早的发车栏"):
		return
	if not require(shows_still("investigation/station-timetable.webp"), "The full timetable reveals both columns beneath the same glass"):
		return
	game.hud.finish_typing()
	await capture_investigation("station-return-column")
	fixture("ch3_complete", "town", "present", {"linearCraneMemory":true, "linearCh3EvidenceFound":true,
		"linearCh3AoiMissing":true, "lampFound":true, "lantern":true})
	game.linear_preview.place_player(StoryRules.MIO_AT_WALL, 1)
	if not press("进入间章 · 隔窗两声") or not await wait_for(func(): return game.hud.dialog and not game.in_cutscene, "The intertitle opens on the twins"):
		return
	if not await continue_to_line("妹妹把指节") or not require(shows_still("cg-window-knocks.webp"), "The window illustration fills the gameplay frame"):
		return
	game.hud.finish_typing()
	await capture_investigation("window-knocks-choice")
	if not press("贴近窗听一听") or not await continue_to_line("妹妹把指节") or not press("回敲两下"):
		return
	if not await drain_dialogue() or not await wait_for(func(): return game.hud.dialog and not game.in_cutscene and rules.flag("linearCh3WindowMemory"), "The twins give way to the three students in the lane"):
		return
	if not await drain_dialogue() or not await wait_for(func(): return button("回看手记") != null, "The interlude returns to its own end card"):
		return

func reading_touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = at
	event.pressed = down
	Input.parse_input_event(event.xformed_by(root.get_final_transform()))
	Input.flush_buffered_events()

func tap_reading(at: Vector2) -> void:
	reading_touch(at, true)
	reading_touch(at, false)
	await process_frame
	await process_frame

func mobile_reading() -> void:
	root.size = Vector2i(844, 390)
	await process_frame
	await process_frame
	require(root.size == Vector2i(844, 390), "Mobile reading runs in an actual 844x390 window")
	game.hud.set_desktop_mode(false)
	var scale: Vector2 = root.get_final_transform().get_scale()
	print("Mobile reading logical viewport ", game.hud.root.size, ", window scale ", scale)
	for calm: bool in [false, true]:
		game.set_reduced_motion(calm)
		fixture("search_riku", "village-upper", "0716", {"lampFound":true, "lantern":true})
		var counts := {"dialogue":0, "cg":0, "choice":0}
		var suffix := " in reduced motion" if calm else " at normal speed"
		var inspect_at: Vector2 = game.hud.inspect.get_global_rect().get_center()
		var stick_at: Vector2 = game.hud.stick.get_global_rect().get_center() + Vector2(39, 0)
		reading_touch(stick_at, true)
		game.talk([["纱夜", ("雾渐渐散了，车窗外的山影一点一点亮起来。\n").repeat(8)],
			["澪", "先沿着街找。"]], func(): counts.dialogue += 1)
		reading_touch(stick_at, false)
		await process_frame
		await process_frame
		var next := button("继续")
		var next_at := next.get_global_rect().get_center()
		var scroll: ScrollContainer = game.hud.dialog_scroll
		var paragraph: Label = game.hud.body.get_child(0)
		require(game.hud.stick.direction == Vector2i.ZERO and game.hud.pressed.is_empty(),
			"Opening dialogue clears held movement and touch actions" + suffix)
		require(next.size.y * scale.y >= 44.0 and next.get_theme_font_size("font_size") == 22
			and game.hud.footer.get_global_rect().encloses(next.get_global_rect()),
			"Dialogue Continue is fully visible with a 44px touch target and 22px logical font" + suffix)
		require(paragraph.get_theme_font_size("font_size") == 22 and scroll.size.y >= 56.0
			and game.hud.dialog_card.get_rect().is_equal_approx(game.hud.dock_rect)
			and not game.hud.scene_rect.intersects(game.hud.dialog_card.get_rect()),
			"Large dialogue text scrolls within the bottom dock without covering the scene" + suffix)
		for label: Label in game.hud.dialog_card.find_children("*", "Label", true, false):
			if label.text == "纱夜":
				require(label.get_theme_font_size("font_size") == 20, "The mobile speaker name uses 20px logical type" + suffix)
		require(not next.get_global_rect().intersects(game.hud.inspect.get_global_rect()),
			"Continue keeps clear of the exploration action target" + suffix)
		await tap_reading(inspect_at)
		require(game.dialogue_at == 0 and scroll.scroll_vertical == 0,
			"Tapping the exploration action position cannot advance reading" + suffix)
		if not calm:
			require(game.hud.typing, "Normal-speed mobile dialogue retains gradual text reveal")
			await tap_reading(next_at)
			require(not game.hud.typing and game.dialogue_at == 0 and scroll.scroll_vertical == 0,
				"The first mobile tap finishes typing without skipping unread text")
		await capture_investigation("mobile-dialogue" + ("-calm" if calm else "-normal"))
		var drag_start := scroll.get_global_rect().get_center()
		reading_touch(drag_start, true)
		var drag := InputEventScreenDrag.new()
		drag.index = 3
		drag.position = drag_start + Vector2(0, -32)
		drag.relative = Vector2(0, -32)
		Input.parse_input_event(drag.xformed_by(root.get_final_transform()))
		Input.flush_buffered_events()
		reading_touch(drag.position, false)
		await process_frame
		require(game.dialogue_at == 0 and counts.dialogue == 0, "Dragging a long dialogue cannot advance it" + suffix)
		scroll.scroll_vertical = 0
		await tap_reading(next_at)
		require(game.dialogue_at == 0 and scroll.scroll_vertical > 0,
			"A mobile Continue tap scrolls unread text before the next line" + suffix)
		for page in range(24):
			if game.dialogue_at != 0:
				break
			await tap_reading(next_at)
		require(game.hud.dialog and game.dialogue_at == 1 and counts.dialogue == 0,
			"All long-dialogue pages lead to exactly the next line" + suffix)
		game.hud.finish_typing()
		await tap_reading(button("继续").get_global_rect().get_center())
		await tap_reading(next_at)
		await tap_reading(next_at)
		require(not game.hud.panel_open and counts.dialogue == 1,
			"Repeated taps at the old Continue position cannot reopen the conversation" + suffix)
		var cg: Array = game.CG.corridorSpeaker
		game.hud.show_closeup(load("res://content/" + cg[1] + ".png"), func():
			counts.cg += 1
			game.hud.close(), cg[0], cg[2])
		await process_frame
		await process_frame
		next = button("继续")
		require(next.size.y * scale.y >= 44.0
			and game.hud.closeup_controls.get_global_rect().encloses(next.get_global_rect())
			and not game.hud.closeup_picture.get_global_rect().intersects(next.get_global_rect()),
			"Grid CG Continue fits the dock with a 44px touch target" + suffix)
		for label: Label in game.hud.closeup_controls.find_children("*", "Label", true, false):
			require(game.hud.closeup_controls.get_global_rect().encloses(label.get_global_rect()),
				"The mobile CG caption stays inside its reading dock" + suffix)
		await capture_investigation("mobile-cg" + ("-calm" if calm else "-normal"))
		await tap_reading(next.get_global_rect().get_center())
		require(counts.cg == 1 and not game.hud.panel_open, "A touch dismisses the grid CG once" + suffix)
		game.hud.show_closeup(GameHUD.DEPARTURE_NEWS, func():
			counts.cg += 1
			game.hud.close(), "", "", false)
		await process_frame
		await process_frame
		next = button("继续")
		var fullscreen_picture: TextureRect = game.hud.overlay.find_child("InvestigationCloseup", true, false)
		require(next.size.y * scale.y >= 44.0
			and next.get_parent().get_global_rect().encloses(next.get_global_rect())
			and game.hud.root.get_global_rect().encloses(next.get_global_rect())
			and not fullscreen_picture.get_global_rect().intersects(next.get_global_rect()),
			"Fullscreen CG reserves a visible 44px control row below the picture" + suffix)
		await capture_investigation("mobile-fullscreen-cg" + ("-calm" if calm else "-normal"))
		await tap_reading(next.get_global_rect().get_center())
		require(counts.cg == 2 and not game.hud.panel_open, "A touch dismisses the fullscreen CG once" + suffix)
		game.talk([["澪", "你听见了吗？", [
			["贴近窗听一听", func(): counts.choice += 1],
			["回敲两下", func(): counts.choice += 1],
		]]])
		await process_frame
		await process_frame
		for caption: String in ["贴近窗听一听", "回敲两下"]:
			var choice := button(caption)
			require(choice.size.y * scale.y >= 44.0
				and game.hud.choice_panel.get_global_rect().encloses(choice.get_global_rect()),
				"Dialogue choice remains fully visible with a 44px touch target: " + caption + suffix)
		await tap_reading(button("贴近窗听一听").get_global_rect().get_center())
		require(counts.choice == 1 and not game.hud.dialog, "A mobile dialogue choice resolves once" + suffix)
		game.hud.panel("调查")
		game.hud.paragraph("先沿着街找。")
		await process_frame
		await process_frame
		require(game.hud.close_button.size.y * scale.y >= 44.0
			and game.hud.close_button.get_theme_font_size("font_size") == 22,
			"A dismissible panel has a 44px Close target" + suffix)
		await tap_reading(game.hud.close_button.get_global_rect().get_center())
		require(not game.hud.panel_open, "A real mobile touch closes the ordinary panel" + suffix)
	game.set_reduced_motion(false)
	game.hud.set_desktop_mode(true)
	game.talk([["纱夜", "先沿着街找。"]])
	await process_frame
	await process_frame
	require(button("继续").custom_minimum_size.y == 30
		and button("继续").get_theme_font_size("font_size") == 13
		and game.hud.body.get_child(0).get_theme_font_size("font_size") == 16,
		"Desktop dialogue retains its original sizes")
	game.hud.close()
	game.hud.show_closeup(GameHUD.DEPARTURE_NEWS, game.hud.close, "雾灯线")
	await process_frame
	await process_frame
	require(button("继续").custom_minimum_size == Vector2(104, 44), "Desktop CG retains its original Continue size")
	game.hud.close()

func run() -> void:
	var user_dir := OS.get_user_data_dir().replace("\\", "/")
	if not require("/qa-cinematics-" in user_dir and not FileAccess.file_exists(LinearPreview.SAVE_PATH),
		"A fresh isolated QA user directory is required: " + user_dir):
		quit(1)
		return
	if not require(DisplayServer.get_name() != "headless" and Engine.time_scale == 1.0,
		"Tests require a real window and normal engine time"):
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	rules = game.rules
	AudioServer.set_bus_mute(0, true)
	game.score.set_enabled(false)
	if not require(game.is_processing() and not game.reduced_motion and not game.map.reduced_motion and not game.hud.reduced_motion,
		"Game processing and normal motion stay enabled"):
		quit(1)
		return
	if is_instance_valid(game.hud.opening):
		await game.hud.opening.tree_exited
	var scenarios := {"--south-lane": south_lane_blocking, "--train-seats": train_arrival, "--mobile-reading": mobile_reading,
		"--forest": slope_and_shrine, "--well": well_handoff}
	for argument in OS.get_cmdline_user_args():
		if scenarios.has(argument):
			await scenarios[argument].call()
			game.free()
			quit(1 if failed else 0)
			return
	await capture_investigation("ui-title")
	await saya_intro()
	if not failed:
		await investigation_modes()
	if not failed:
		await boarding_platform()
	if not failed:
		await train_arrival()
	if not failed:
		await reduced_railway()
	if not failed:
		await slope_and_shrine()
	if not failed:
		await chapter_blocking()
	if not failed:
		await south_lane_blocking()
	if not failed:
		await window_interlude()
	if not failed:
		await dv_playback()
	if not failed:
		await bridge_stills()
	if not failed:
		await chapter_end()
	if not failed:
		await crane_interlude()
	if not failed:
		await sharing_aoi_recording()
	if not failed:
		await mobile_reading()
	game.free()
	quit(1 if failed else 0)
