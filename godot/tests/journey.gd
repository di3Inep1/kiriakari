extends SceneTree

var game
var rules: StoryRules
var failed := false
var capture := "--capture" in OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, stage: String) -> void:
	if not condition:
		failed = true
		printerr("FAIL: " + stage)
		quit(1)
	else:
		print("PASS: " + stage)

func run() -> void:
	require(ProjectSettings.get_setting("physics/2d/physics_engine", "") == "Dummy",
		"Grid-based movement runs without an unused 2D physics solver")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	game.gallery.clear()
	game.show_original_menu()
	require(game.hud.overlay.get_node("TitleBackground").texture == GameHUD.TITLE,
		"The title starts with Mio in her school uniform before the true ending")
	require(not game.score.title_true_ending
		and GameScore.TITLE_PIANO.resource_path == "res://content/title-flaxen-hair.ogg",
		"The first title uses Debussy's The Girl with the Flaxen Hair")
	require(game.hud.overlay.get_node("TitleLogo").texture == GameHUD.TITLE_LOGO,
		"The title screen displays the illustrated logo")
	var first_silhouette: Texture2D = game.hud.overlay.get_node("TitleSilhouette").texture
	game.hud._process(60.0)
	require(game.hud.overlay.get_node("TitleSilhouette").texture == first_silhouette,
		"The title keeps one silhouette while it is open")
	var silhouettes := {}
	var prev_silhouette: Texture2D = null
	var no_repeat := true
	for index in 36:
		var figure := game.hud.overlay.get_node("TitleSilhouette") as TextureRect
		var silhouette := figure.texture
		if prev_silhouette != null and silhouette == prev_silhouette:
			no_repeat = false
		prev_silhouette = silhouette
		if silhouette == GameHUD.TITLE_AOI:
			require(not figure.flip_h, "Aoi's inward-facing illustration is shown as drawn")
		var grade := figure.material as ShaderMaterial
		require(grade.get_shader_parameter("child_mio_grade") == (silhouette == GameHUD.TITLE_CHILD_MIO),
			"The child Mio grade is applied only to her title illustration")
		silhouettes[silhouette.resource_path] = true
		press("结局之书")
		game.handle_back()
	require(no_repeat and silhouettes.size() >= 5,
		"Returning from the ending book randomly rotates title silhouettes without consecutive repeats")
	require(game.hud.title_cast_frames == GameHUD.TITLE_CAST,
		"The first title screen uses the everyday portraits for the four classmates")
	require(game.profile.change("slots", PlayerProfile.empty_slots()), "Starts the save tests without an existing manual slot")
	game.start_fresh()
	rules = game.rules
	await process_frame
	require(game.hud.desktop_mode and not game.hud.stick.visible
		and game.hud.inspect_badge.visible and game.hud.phase_badge.visible,
		"Desktop PC mode hides the virtual joystick and displays E/Q shortcut keycaps")
	require(game.hud.dialog_scroll != null and game.hud.dialog_scroll.size.y >= 56.0
		and game.hud.dialog_card != null and not game.hud.scene_rect.intersects(game.hud.dialog_card.get_rect()),
		"Dialogue renders in the exterior bottom dock without covering the game screen")
	var space_evt := InputEventKey.new()
	space_evt.physical_keycode = KEY_SPACE
	space_evt.pressed = true
	var before_idx: int = game.dialogue_at
	game._input(space_evt)
	require(game.dialogue_at == before_idx + 1, "Pressing Space advances PC dialogue cleanly")
	drain()
	await process_frame
	game.talk([["纱夜", ("雾渐渐散了，车窗外的山影一点一点亮起来。\n").repeat(26)]])
	for frame_index in range(4):
		await process_frame
	var long_dialogue_scroll: ScrollContainer = game.hud.dialog_scroll
	require(game.hud.dialog_card.get_rect().is_equal_approx(game.hud.dock_rect)
		and long_dialogue_scroll.get_v_scroll_bar().max_value > long_dialogue_scroll.size.y,
		"An unusually long line stays in the fixed dialogue dock and keeps the rest scrollable")
	press("继续")
	require(game.hud.dialog and long_dialogue_scroll.scroll_vertical > 0,
		"Continue scrolls unread dialogue before advancing")
	drain()
	for expression: String in ["", "worried", "startled"]:
		game.talk([["葵", "澪，你来得正好！", expression]])
		var uses_new_portrait := false
		for avatar: TextureRect in game.hud.overlay.find_children("*", "TextureRect", true, false):
			uses_new_portrait = uses_new_portrait or avatar.texture == game.AOI_PORTRAITS[expression]
		require(uses_new_portrait, "Aoi dialogue uses her independent portrait for expression: " + expression)
		drain()
	# Verify full playable Prologue: sunset classroom -> midnight commuter train -> misty Kiriakari station!
	require(rules.state.zone == "prologue-school" and game.map.actors.size() == 4,
		"New game starts in prologue-school with all 4 classmates visible")
	inspect("pro-board")
	require(not rules.flag("proAgreed"), "Reading the noticeboard alone does not start the classroom scene")
	inspect("pro-aoi")
	inspect("go-prologue-train")
	require(rules.state.zone == "prologue-school" and not rules.flag("proAgreed"),
		"The classroom door cannot skip classmates' conversations")
	inspect("pro-riku")
	inspect("pro-soma")
	inspect("pro-riku")
	require(rules.classmates_to_talk_to() == PackedStringArray(["纱夜"]) and not rules.flag("proAgreed"),
		"Repeating a conversation does not count as talking to another classmate")
	inspect("pro-saya", false)
	while game.hud.dialog:
		game.on_action("inspect")
	require(is_instance_valid(game.hud.closeup_picture) and "cg-prologueSaya" in rules.state.seen and not rules.flag("proAgreed"),
		"When Saya is approached last, her CG precedes the group agreement")
	drain()
	require(rules.flag("proAgreed") and "cg-prologueClassroom" in rules.state.seen,
		"Finishing the last classmate's dialogue starts the sunset CG and unlocks departure")
	inspect("go-prologue-train")
	require(rules.state.zone == "prologue-train" and game.map.actors.size() == 4,
		"Entering prologue-train spawns all 4 classmates inside the commuter car")
	inspect("trn-saya")
	inspect("trn-riku")
	inspect("go-station-from-train")
	require(rules.state.zone == "station" and rules.flag("prologueDone") and "cg-prologueTrain" in rules.state.seen,
		"Midnight tunnel anomaly plays train CG and arrives seamlessly on Kiriakari station")
	await process_frame
	game.hud.set_desktop_mode(false)
	await process_frame
	require(game.hud.stick.visible and not game.hud.inspect_badge.visible,
		"Mobile touch mode enables the virtual joystick and hides desktop keycaps")
	var stick_at: Vector2 = game.hud.stick.get_global_rect().get_center()
	touch(stick_at, 0, true)
	require(game.hud.stick.direction == Vector2i.ZERO, "Touch joystick has a center dead zone")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = stick_at + Vector2(39, 0)
	root.push_input(drag, true)
	require(game.hud.stick.direction == Vector2i.RIGHT, "Touch drag selects a cardinal direction")
	var turn := drag.duplicate() as InputEventScreenDrag
	turn.position = stick_at + Vector2(0, -39)
	root.push_input(turn, true)
	require(game.hud.stick.direction == Vector2i.UP, "Direction changes within one drag")
	touch(turn.position, 0, false)
	require(game.hud.stick.direction == Vector2i.ZERO, "Touch release recenters the stick")
	game.hud.stick.clear()
	var before := StoryRules.cell(rules.state.player)
	touch(stick_at + Vector2(39, 0), 0, true)
	touch(stick_at + Vector2(39, 0), 0, false)
	game._process(.01)
	game._process(.16)
	require(StoryRules.cell(rules.state.player) == before + Vector2i.RIGHT, "A short touch moves one tile")
	game._process(.16)
	require(StoryRules.cell(rules.state.player) == before + Vector2i.RIGHT, "A released stick never repeats a short touch")
	game.kbd_axis = Vector2i.RIGHT
	game._process(.03)
	game.on_action("inspect")
	require(game.queued_inspection == "ren" and not game.hud.panel_open, "Inspect buffers only the object ahead of the destination")
	game._process(.16)
	require(game.hud.dialog and game.queued_inspection.is_empty(), "Buffered inspect opens once after landing")
	drain()
	before = StoryRules.cell(rules.state.player)
	game.kbd_axis = Vector2i.LEFT
	game._process(.04)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._process(.3)
	var paused_save: Dictionary = game.load_json(game.SAVE_PATH)
	require(StoryRules.cell(paused_save.player) == before and game.kbd_axis == Vector2i.ZERO,
		"Backgrounding saves the last complete cell and releases input")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game._process(.3)
	require(StoryRules.cell(rules.state.player) == before, "Resuming never repeats abandoned input")
	if failed:
		return
	# Verify proportional actor rendering (no horizontal stretching) and unlit lantern feedback
	var ren_sprite: Sprite2D = game.map.actors["ren"].sprite
	var ren_region: Rect2 = (ren_sprite.texture as AtlasTexture).region
	var ren_draw_size := ren_region.size * ren_sprite.scale
	require(absf(ren_sprite.scale.x - ren_sprite.scale.y) < 0.001 and is_equal_approx(ren_draw_size.y, MapView.ACTOR_HEIGHT),
		"NPC sprites preserve their native aspect ratio at standard actor height")
	require(absf(game.map.hero.scale.x - game.map.hero.scale.y) < 0.001,
		"Hero sprite uses uniform aspect-preserving scale")
	require(game.map.hero_frames.size() == 4 * MapView.MIO_FRAME_COUNT,
		"Hero provides four directions with distinct idle and walk sequences")
	check_mio_walk()
	game.on_action("phase")
	require(game.hud.toast.text.contains("还没拿到引灯") and rules.state.phase == "present",
		"Pressing unlit lantern shows guidance instead of failing silently")
	require(is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 1.0),
		"Outdoor station enables rain-night drizzle shader")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Outdoor station renders via native Godot 4.7 TileMapLayer nodes")
	require(game.map.vfx != null and game.map.vfx.frames.size() == 32,
		"VfxLayer loads 4x8 pixel VFX frames (ripple, flame, ring, sparkle)")
	await screenshot("station")

	game._process(.1)
	var cam_before: Vector2 = game.map.camera.position
	inspect("ren", false)
	game._process(.35)
	require(game.map.camera.position == cam_before, "Opening dialogue keeps the camera steady without shifting")
	require(is_equal_approx((game.map.actors["ren"].sprite.texture as AtlasTexture).region.position.y,
		ren_region.size.y * 1.0), "NPC turns to face the player during dialogue")
	drain()
	require(is_equal_approx((game.map.actors["ren"].sprite.texture as AtlasTexture).region.position.y,
		ren_region.size.y * 1.0), "NPC preserves dialogue facing across map rebuild")
	game.update_focus()
	require(game.hud.inspect.text == "对话" and game.map.npc_cue.visible,
		"Focusing an NPC shows 对话 action and overhead talk cue")
	inspect("station-west-lamp")
	require(game.map.markers["station-west-lamp"].has_meta("save_marker") and game.hud.inspect.text == "存档",
		"Save lamps have a dedicated plaque and a matching interaction label")
	game.on_action("saves")
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		require(child.text != "手动存档", "The always-available save menu cannot write a manual save")
	require(game.profile.most_recent_slot() < 0, "Opening the save menu does not create a manual save")
	game.handle_back()
	inspect("station-clock")
	inspect("station-sign")
	inspect("go-station-office")
	require(rules.state.facing == 3, "Entering station office faces into the room")
	require(not rules.is_open("station-office", Vector2i(4, 4))
		and not rules.is_open("station-office", Vector2i(1, 8))
		and not rules.is_open("station-office", Vector2i(12, 8))
		and rules.is_open("station-office", Vector2i(3, 4))
		and rules.is_open("station-office", Vector2i(7, 4))
		and rules.is_open("station-office", Vector2i(9, 6)),
		"Office furniture solids and open staff/lounge aisles match the room layout")
	require(is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 0.0),
		"Indoor station office disables outdoor rain shader")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Indoor station office renders via native Godot 4.7 TileMapLayer nodes")
	game._process(.35)
	await screenshot("station-office")
	# Walking into the doorway must leave the room without pressing 调查.
	game.kbd_axis = Vector2i.DOWN
	game._process(.01)
	game.kbd_axis = Vector2i.ZERO
	game._process(.3)
	require(rules.state.zone == "station", "Walking into the office doorway returns to the platform")
	drain()
	# Keyboard must stay strictly on-grid at [7,8] (never involuntarily sliding sideways into [6,7]).
	game.kbd_axis = Vector2i.RIGHT
	game._process(.01)
	game.kbd_axis = Vector2i.ZERO
	game._process(.18)
	require(StoryRules.cell(rules.state.player) == Vector2i(7, 8), "Stepped 1 tile right of station doorway")
	game.kbd_axis = Vector2i.UP
	game._process(.01)
	game._process(.18)
	game.kbd_axis = Vector2i.ZERO
	require(StoryRules.cell(rules.state.player) == Vector2i(7, 8) and rules.state.zone == "station",
		"Keyboard UP beside a doorway stays cleanly on-grid without sideways drift")
	# Each tap is shorter than the doorway's 80 ms hold.
	const FRAME_TIME := 1.0 / 60.0
	for tap in 2:
		game.hud.stick.direction = Vector2i.UP
		for frame in 4:
			game._process(FRAME_TIME)
		game.hud.stick.clear()
		game._process(game.MOVE_TIME)
	require(rules.state.zone == "station" and StoryRules.cell(rules.state.player) == Vector2i(7, 8),
		"Separate short joystick pushes leave the player beside the doorway")
	game.hud.stick.direction = Vector2i.UP
	var aligned := false
	for frame in 36:
		game._process(FRAME_TIME)
		if rules.state.zone == "station-office":
			break
		if StoryRules.cell(rules.state.player) == Vector2i(6, 8):
			aligned = true
	game.hud.stick.clear()
	require(aligned, "A steady joystick hold aligns the player with the doorway")
	require(rules.state.zone == "station-office", "Touch stick UP glides smoothly into the station office")
	require(game.map.markers.has("old-lantern"), "The uncollected lamp has a world marker")
	require(game.map.star_frames.size() == 2 and game.map.exit_frames.size() == 2
		and game.map.exit_arrow_frames.size() == 4 and game.map.exit_fade_textures.size() == 4
		and game.map.focus_inspect_frames.size() == 2 and game.map.focus_exit_frames.size() == 2,
		"MapView builds directional exit arrows, edge fades, sparkles, and focus frames")
	require(game.map.world.find_children("ExitFade_*", "Sprite2D", false, false).size() >= 1,
		"Map transitions spawn smooth fade-to-black edge gradient overlays")
	inspect("old-lantern")
	require(game.map.focus_kind == "inspect" and game.map.focus_frame.texture in game.map.focus_inspect_frames,
		"Focusing an inspectable prop uses the brass corner-bracket frame")
	require(not game.map.markers.has("old-lantern"), "Collecting the lamp clears its world marker")
	require(game.actions.display_name(object("old-lantern")) == "已经取空的引灯柜",
		"Collected lantern cabinet updates its display name")
	require(rules.has("guideLamp") and rules.has("lockerKey") and not rules.flag("lantern"),
		"Lantern cabinet provides both the unlit guide lamp and the maintenance shed key")
	inspect("office-window")
	require(not rules.flag("uneaseWindow"), "First office window inspection shows eerie mist without triggering left-hand unease")
	inspect("office-window")
	require(rules.flag("uneaseWindow"), "Second office window inspection quietly records left-hand unease #1")
	inspect("office-route")
	inspect("office-empty-shelf")
	inspect("go-station")
	require(is_equal_approx(float(game.map.atmosphere.get_shader_parameter("storm")), 0.0),
		"Present outdoor station has still dry mist without rainfall")
	inspect("ren")
	# Enter the new indoor track maintenance shed on the east end of the station platform!
	inspect("go-station-shed")
	require(rules.state.zone == "station-shed" and is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 0.0),
		"Track maintenance shed opens cleanly as a sheltered indoor room without rain")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 1,
		"Station maintenance shed renders via native Godot 4.7 TileMapLayer")
	require(not rules.visible_object(object("parcel")),
		"The wrapped parcel inside the maintenance shed is hidden in Present phase")
	inspect("shed-tools")
	inspect("toolbox")
	require(rules.has("dryMatches"), "Ren's key opens the toolbox inside the maintenance shed")
	require(game.actions.display_name(object("toolbox")) == "取过火柴的维修箱",
		"Opened toolbox updates its display name")
	inspect("go-station")
	require(StoryRules.cell(rules.state.player) == Vector2i(27, 11),
		"Exiting the maintenance shed arrives cleanly outside its east platform door [27,11]")
	use("dryMatches")
	require(rules.has("dryMatches") and rules.flag("windTried"), "Wind leaves the matches intact")
	inspect("go-station-office")
	use("dryMatches")
	require(rules.flag("shelteredFlame") and not rules.has("dryMatches"), "Indoor ignition unlocks the lamp")
	# Collect the vintage 0716 railway ticket from the station-office ticket counter!
	inspect("ticket-0716")
	require(rules.has("ticket0716") and rules.flag("ticketFound"),
		"Collects the vintage 0716 railway ticket from the station-office counter")
	require(game.actions.display_name(object("ticket-0716")) == "已收好车票的售票台",
		"Ticket counter updates its display name after collecting the 0716 ticket")
	inspect("go-station")
	# Present Ren ALWAYS blocks returning to the abandoned, landslide-ridden village (even when holding the 0716 ticket)!
	inspect("ren")
	require("station" not in rules.state.solved and rules.has("ticket0716"),
		"Present Ren refuses to open the gate and urges Mio not to enter the ruined village")
	require(rules.can_investigate(object("station-gate"), Vector2i(23, 13)),
		"Ticket gate center cell is directly inspectable")
	inspect("station-gate")
	require("station" not in rules.state.solved,
		"South ticket gate stays locked in Present")
	# Test bench sitting in Present (no ghostly miko, no memory CG)
	require(game.map.ghost_nodes.is_empty(), "No ghostly miko sits on the bench in Present phase")
	inspect("bench")
	require(game.sitting and "photo" not in rules.state.memories,
		"Sitting on the bench in Present seats Mio without triggering the Echo memory")
	game.on_action("inspect")
	require(not game.sitting, "Pressing inspect while seated stands Mio cleanly back up")
	# Toggle Guide Lantern to 07·16 -> EraBar visible (2 eras) & ghostly miko silhouette appears on the bench!
	game.on_action("phase")
	require(rules.state.phase == "echo" and rules.active_era() == "0716",
		"Guide lantern toggles cleanly to 07·16 stormy festival night")
	require(game.hud.era_bar.visible and game.hud.era_row.get_child_count() == 2,
		"Top HUD Era Bar displays the 2 initially unlocked eras (现世, 07·16)")
	require(game.map.vfx.active.size() >= 1,
		"Toggling guide-lamp era emits a pixel VFX ring burst")
	require(game.map.ghost_nodes.size() == 1,
		"Turning on the Guide Lantern in 07·16 reveals the faint ghostly miko seated on the bench")
	game._process(1.0)
	await screenshot("station-echo")
	inspect("station-track")
	# Sit down beside the ghostly miko on the bench -> triggers memory 01 + CG, ghost vanishes!
	inspect("bench")
	require("photo" in rules.state.memories and not game.sitting and game.map.ghost_nodes.is_empty(),
		"Sitting beside the ghostly miko triggers the bench memory CG, clears the ghost, and stands Mio up")
	# In 07·16 station-shed, parcel is STILL hidden (only exists on 07·15!) while storm-soaked note foreshadows 07·15!
	inspect("go-station-shed")
	require(not rules.visible_object(object("parcel")) and rules.visible_object(object("shed-crate-0716")),
		"In 07·16 station-shed, parcel stays hidden while the storm note foreshadows 07·15")
	inspect("shed-crate-0716")
	inspect("go-station")
	require("station-0716-uncanny" in rules.state.seen,
		"Stepping out onto the 07·16 platform triggers the companions' reaction to the lingering drizzle and Ren's calm shift")
	inspect("date")
	# 07·16 Ren punches the 0716 cardboard ticket, returns the punched stub, solves "station", and opens the south ticket gate in 07·16!
	inspect("ren")
	require("station" in rules.state.solved and rules.has("ticket0716") and rules.flag("ticketPunched"),
		"07·16 Ren punches the 0716 ticket, returns the punched stub, and solves station")
	require(rules.is_open("station", Vector2i(23, 13)),
		"South ticket gate [23,13] opens in 07·16 once Ren punches the ticket")
	require(game.actions.display_name(object("station-gate")) == "已打开的检票闸门",
		"Ticket gate updates its display name in 07·16 after opening")
	# Talk to 07·16 Ren again to make the True Ending promise!
	inspect("ren", false)
	press("我答应你。天亮后，我们一起回去。")
	drain()
	require(rules.flag("promisedRen"), "07·16 Ren records Mio's promise for True Ending")
	# Confirm Present Ren still refuses AND Present south ticket gate stays physically & visually locked until tower is solved!
	game.select_era("present")
	require(not rules.is_open("station", Vector2i(23, 13)),
		"Present south ticket gate [23,13] remains physically locked until Ren relents after solving tower")
	require(game.actions.display_name(object("station-gate")) == "紧锁的现世检票闸门",
		"Present ticket gate displays locked state even after 07·16 ticket punch")
	inspect("station-gate")
	inspect("ren")
	game.select_era("0716")
	inspect("go-town")
	require(rules.state.zone == "town", "The station gate unlocks a path to town")
	require(StoryRules.cell(rules.state.player) == Vector2i(3, 14),
		"Entering town from station arrives at the connecting west road cell")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Chapter 2 town renders via native Godot 4.7 TileMapLayer nodes")
	# Verify returning town -> station spawns at the connecting south staircase [23,18], not initial [17,10]
	inspect("go-station")
	require(rules.state.zone == "station" and StoryRules.cell(rules.state.player) == Vector2i(23, 18),
		"Returning from town to station arrives at the south staircase entrance")
	inspect("go-town")
	require(StoryRules.cell(rules.state.player) == Vector2i(3, 14),
		"Re-entering town arrives cleanly at [3,14]")
	# Phase 2 multi-date check: in BOTH 07·16 AND present, south village lanes are blocked & crane is hidden!
	require(rules.active_era() == "0716" and not rules.is_open("town", Vector2i(13, 24)) and not rules.is_open("town", Vector2i(23, 24)),
		"In 07·16 storm night, south village landslides still physically block both lanes")
	require(not rules.visible_object(object("crane")),
		"Eave paper crane is not visible in 07·16 storm night (belongs to 07·15 festival eve)")
	game.select_era("present")
	require(rules.active_era() == "present" and not rules.is_open("town", Vector2i(13, 24)) and not rules.is_open("town", Vector2i(23, 24)),
		"In Present, south village landslides also physically block both lanes")
	game.select_era("0716")

	inspect("nagi")
	# In 07·16 (and Present) before getting the 07·15 bucket, the well has rainwater but no bucket!
	inspect("well")
	require(not rules.has("waterJar") and not rules.has("wellBucket"),
		"In 07·16 without a wooden bucket, Mio cannot draw water from the stone well")
	# Enter east eave house in 07·16 -> basket is already empty, desk drawer unlocks 07·15 festival eve!
	inspect("go-town-east-home")
	require(rules.state.zone == "town-east-home" and is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 0.0),
		"East eave parlor opens cleanly as an indoor room without rain")
	inspect("basket")
	require(not rules.has("redThread"),
		"In 07·16 storm night, red thread is already gone from the east house basket")
	inspect("eastHouseNote")
	require("0715" in rules.available_eras() and game.hud.era_row.get_child_count() == 3,
		"Discovering the 07·15 calendar page unlocks the third Guide Lantern era (07·15)")
	# Tune to 07·15 via keyboard shortcut 3 (select_era_index(2)) -> red thread materializes right in the basket!
	game.select_era_index(2)
	require(rules.active_era() == "0715", "Selecting era index 2 tunes Guide Lantern straight to 07·15 festival eve")
	inspect("basket")
	require(rules.has("redThread"), "Red thread spool is collected indoors from east eave parlor basket in 07·15")
	inspect("east-crane-table")
	inspect("go-town")
	require(StoryRules.cell(rules.state.player) == Vector2i(26, 9), "Leaving east house arrives at its doorstep [26,9]")
	# Stepping outside in 07·15: landslides vanished AND eave red paper crane appeared!
	require(rules.is_open("town", Vector2i(13, 24)) and rules.is_open("town", Vector2i(23, 24)),
		"Tuning back to 07·15 festival eve clears both south cobblestone lanes before the landslide")
	require(rules.visible_object(object("crane")),
		"Red paper crane hangs under the eave in 07·15 festival eve")
	inspect("crane")
	# Cross-map multi-date parcel loop: return to station-shed in 07·15 to pick up the 07·15-only parcel!
	inspect("go-station")
	inspect("go-station-shed")
	require(rules.active_era() == "0715" and rules.visible_object(object("parcel")),
		"Returning to station-shed in 07·15 reveals the forgotten wrapped parcel")
	inspect("parcel")
	require(rules.has("oldParcel") and game.actions.display_name(object("parcel")) == "空下来的旧木箱",
		"07·15-only parcel is collected inside station-shed")
	inspect("go-station")
	inspect("go-town")
	# Explore town-sw-home with cross-date contrast: clean roster in 07·15 -> switch to 07·16 inside room to read evacuation record!
	inspect("go-town-sw-home")
	require(rules.state.zone == "town-sw-home" and is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 0.0),
		"South watchman home opens through the 07·15 clear stone lane")
	inspect("townRoster")
	require("townRoster" not in rules.state.clues,
		"In 07·15, townRoster shows pre-festival ledger and prompts tuning to 07·16 inside the room")
	game.select_era("0716")
	inspect("townRoster")
	require("townRoster" in rules.state.clues,
		"Switching to 07·16 inside town-sw-home reveals the storm-night evacuation roster clue")
	game.select_era("0715")
	inspect("go-town")
	require(StoryRules.cell(rules.state.player) == Vector2i(8, 24), "Leaving south house arrives at its doorstep [8,24]")
	# Walk onto the SW lane rockslide tile [13,24] in 07·15 and confirm anti-softlock refuses switching to 07·16 OR present!
	for s_i: int in range(5):
		game.kbd_axis = Vector2i.RIGHT
		game._process(.01)
		game.kbd_axis = Vector2i.ZERO
		game._process(.16)
	require(StoryRules.cell(rules.state.player) == Vector2i(13, 24), "Walked onto SW lane landslide chokepoint [13,24]")
	game.select_era("0716")
	require(rules.active_era() == "0715", "Anti-softlock refuses switching to 07·16 while standing on the landslide tile")
	game.select_era("present")
	require(rules.active_era() == "0715", "Anti-softlock refuses switching to Present while standing on the landslide tile")
	# Deliver 07·15 parcel to Asumi inside town-se-shop (visible ONLY in 07·15!)
	inspect("go-town-se-shop")
	require(rules.state.zone == "town-se-shop" and is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 0.0),
		"Southeast lantern shop opens through the 07·15 clear stone lane")
	require(rules.visible_object(object("asumi")) and game.map.actors.has("asumi"),
		"New 07·15-only NPC Asumi appears inside the southeast lantern shop")
	inspect("asumi")
	require(rules.flag("parcelDelivered") and rules.has("routeCard") and "rescueRoute" in rules.state.clues,
		"Delivering the 07·15 parcel to Asumi grants the route card and clue")
	game.select_era("0716")
	require(not rules.visible_object(object("asumi")) and not game.map.actors.has("asumi"),
		"Asumi disappears cleanly when switching to 07·16 storm night")
	game.select_era("0715")
	inspect("shopMemo")
	inspect("se-window-dishes")
	require("se-window-dishes" in rules.state.seen and rules.is_open("town-se-shop",Vector2i(6,7)),
		"The window display is reachable from the customer aisle")
	inspect("go-town")
	require(StoryRules.cell(rules.state.player) == Vector2i(27, 24), "Leaving southeast shop arrives at its doorstep [27,24]")
	# Cross-era stone well puzzle: in 07·15 (dry well before storm), pull the wooden bucket up from the bottom;
	# then switch to 07·16 (rain-filled well) to draw water with the bucket!
	inspect("well")
	require(rules.has("wellBucket") and not rules.has("waterJar") and rules.flag("bucketFound"),
		"In 07·15 dry well before the storm, Mio pulls up the wooden bucket tied to the rope")
	inspect("well")
	require(rules.has("wellBucket") and not rules.has("waterJar"),
		"Revisiting the dry well gives no water and keeps the bucket")
	game.select_era("0716")
	inspect("well")
	require(rules.has("waterJar") and not rules.has("wellBucket") and rules.flag("waterDrawn"),
		"Using the 07·15 wooden bucket in 07·16 draws rainwater into waterJar and sets the bucket on the rim")
	require("井东边亮着一盏存档灯" in rules.objective(), "The nearby save point is signposted before the first blackout")
	# Stage 2 Murder 1 (Riku): after drawing water, talk to Riku -> blackout -> swirling Fog Hunt -> find companions -> collective Present well discovery!
	inspect("save-lantern", false)
	write_slot(0)
	var fog_bookmark: Dictionary = game.profile.data.slots[0].state
	require(fog_bookmark.zone == "town" and "town-save-lantern" in fog_bookmark.seen,
		"Investigating the street lantern writes a manual save")
	inspect("save-lantern", false)
	write_slot(1)
	require(game.profile.data.slots[0].state == fog_bookmark
		and game.profile.data.slots[1].saved_at_ms > game.profile.data.slots[0].saved_at_ms,
		"Saving slot 2 preserves slot 1 and records the new save time")
	require("灯见街" in game.slot_caption(1) and "旧版存档" not in game.slot_caption(1),
		"A save slot displays its map and recorded time")
	inspect("save-lantern", false)
	write_slot(11)
	require(game.profile.data.slots.size() == 12 and game.profile.most_recent_slot() == 11
		and game.profile.data.slots[0].state == fog_bookmark,
		"The twelfth slot can be saved independently and becomes the newest save")
	game.on_action("saves")
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if child.get_meta("save_slot", -1) == 11:
			require(child.icon != null, "An occupied save card includes Mio's portrait")
	var previous_auto: Dictionary = game.profile.data.journey.duplicate(true)
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if child.get_meta("save_slot", -1) == 1:
			child.pressed.emit()
			break
	press("取消")
	require(game.profile.data.journey == previous_auto, "Canceling a load preserves the running journey")
	game.hud.close()
	require("井东边亮着一盏存档灯" not in rules.objective(), "The save point hint clears after making a bookmark")
	require(game.profile.change("slots", PlayerProfile.empty_slots()), "Exercises the first timeout without a manual save")
	inspect("town-riku")
	require(rules.flag("rikuMissing") and rules.flag("fogTownRiku") and rules.in_fog_hunt()
		and not rules.visible_object(object("town-riku"))
		and "cg-rikuDvGlitch" in rules.state.seen,
		"Talking to Riku after drawing water plays Riku DV CG, triggers blackout + Fog Hunt, and removes Riku")
	game.select_era("present")
	require(rules.active_era() == "0716", "Era switching is blocked during the dense Fog Hunt")
	inspect("well")
	require(not rules.flag("rikuFound"), "Inspecting well during Fog Hunt prompts finding companions first")
	inspect("town-saya")
	require(rules.first_fog_call() != "有人在近处应声。" and not rules.first_fog_call().is_empty(),
		"The first hunt points toward another voice after the nearest companion is found")
	require(StoryRules.cell(object("town-saya").cells[0]) == Vector2i(11, 11)
		and rules.is_open("town", Vector2i(19, 13)) and not rules.is_open("town", Vector2i(11, 11)),
		"Fog moves Saya's sprite, interaction and collision away from her regular spot")
	var retry_tile: Vector2i = StoryRules.cell(rules.state.fog_origin)
	rules.state.fog_time = 1.0
	game.show_pause()
	game._process(2.0)
	require(rules.fog_time() == 1.0, "The fog timer pauses while menus are open")
	game.hud.close()
	game._process(2.0)
	require(rules.state.ending == "fog_consumed" and "fog_consumed" in game.gallery,
		"Running out of light unlocks the fog ending before the clock tower")
	var expired := StoryRules.new(rules.maps)
	require(expired.restore(game.load_json(game.SAVE_PATH)) and expired.state.ending == "fog_consumed",
		"The timeout ending survives saving and reloading")
	press("重试雾中搜寻")
	require(rules.state.ending.is_empty() and game.from == retry_tile and rules.fog_remaining().size() == 3
		and rules.fog_time() > 45.0, "Retry returns to the blackout with all companions still to find")
	require(game.profile.save_slot(0, fog_bookmark), "Exercises the next timeout with a lantern save")
	rules.state.fog_time = 1.0
	game._process(2.0)
	press("重试雾中搜寻")
	require(rules.state.ending.is_empty() and rules.in_fog_hunt(),
		"A lantern bookmark still allows an immediate fog retry")
	rules.state.fog_time = 1.0
	game._process(2.0)
	read_saved_slot()
	require(rules.state.player == fog_bookmark.player and not rules.in_fog_hunt() and rules.state.ending.is_empty(),
		"After death the lantern save restores its position and story progress")
	inspect("town-riku")
	inspect("town-saya")
	inspect("town-aoi")
	require(rules.in_fog_hunt() and rules.fog_remaining() == PackedStringArray(["苍真"]),
		"Fog persists until all remaining companions are located")
	inspect("town-soma")
	require(not rules.in_fog_hunt() and rules.flag("rikuRollcallDone"),
		"Finding the last companion lifts the dense fog and triggers the headcount realization")
	game.select_era("present")
	inspect("well", false)
	require(game.hud.overlay.find_child("InvestigationCloseup", true, false) != null
		and not rules.flag("rikuFound"),
		"The first-person well closeup appears before the classmates discuss the charm")
	drain()
	require(rules.flag("rikuFound") and "paradoxWell" in rules.state.clues and "cg-wellDiscovery" in rules.state.seen,
		"Inspecting the brimming Present well reveals Riku's 7-year rusted camera strap with companions reacting together")
	game.select_era("0716")
	inspect("go-town-workshop")
	var workshop := game.map.world.get_node_or_null("TileLayer_LanternWorkshop") as TileMapLayer
	require(rules.state.zone == "town-workshop" and workshop != null and workshop.get_used_cells().size() == 12*11
		and workshop.get_cell_tile_data(Vector2i(6,8)) != null,
		"The original route loads the full workshop tilemap, including the doorway")
	inspect("paste-table")
	inspect("workbench", false)
	press("穿红线、补灯纸")
	drain()
	require(rules.flag("helpedNagi") and rules.flag("parcelDelivered"), "Repair and parcel quests complete")
	inspect("go-town")
	require(StoryRules.cell(rules.state.player) == Vector2i(7, 9), "Leaving workshop arrives at its doorstep [7,9]")
	inspect("nagi")
	require("town-all-houses-told" in rules.state.seen, "Nagi acknowledges discovering all three neighbor house notes")
	inspect("go-shrine")
	require(StoryRules.cell(rules.state.player) == Vector2i(14, 21), "Entering shrine arrives at the south entry")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Chapter 3 shrine renders via native Godot 4.7 TileMapLayer nodes")
	# In 07·16 storm night, ema mural is vandalized with dark-red reverse curse (does NOT grant lanternOrder)!
	inspect("lanternOrder")
	require("lanternOrder" not in rules.state.clues,
		"07·16 vandalized shrine ema warns of curse and does not grant the true lanternOrder clue")
	# Inspecting small shrine unlocks the 4th Guide Lantern era: 07·12 初夏月夜!
	inspect("shrine-hokora")
	require("0712" in rules.available_eras() and game.hud.era_row.get_child_count() == 4,
		"Discovering the 07·12 sakura calendar page unlocks the 4th Guide Lantern era (07·12)")
	game.select_era_index(3)
	require(rules.active_era() == "0712", "Selecting era index 3 tunes Guide Lantern straight to 07·12 moonlit sakura night")
	inspect("shrine-hokora")
	require("shrineTaboo" in rules.state.clues, "Revisiting small shrine in 07·12 reveals the 13th-bell folklore taboo")
	inspect("lanternOrder")
	require("lanternOrder" in rules.state.clues, "Reading ema mural in 07·12 records the unaltered riddle poem")
	inspect("puzzle-shrine", false)
	# Verify micro-horror easter egg when submitting the vandalized 07·16 reverse sequence!
	for bad_mark: String in ["舟", "川", "山", "月"]:
		press(bad_mark)
	press("确认")
	require("shrine" not in rules.state.solved and game.puzzles.status.contains("青火"),
		"Submitting the cursed 07·16 reverse order triggers the eerie blue-fire warning")
	press("重置")
	for mark: String in ["月","山","川","舟"]:
		press(mark)
	require(game.puzzles.lamp_order[1].text == "第 1 盏" and game.puzzles.lamp_order[0].text == "第 4 盏",
		"Shrine lamps show the order in which they were lit")
	if capture:
		await create_timer(.32).timeout
	await screenshot("shrine-mechanism")
	press("确认")
	drain()
	inspect("go-shrine-hall")
	require(rules.state.zone == "shrine-hall", "Can enter the new Moonview Shrine inner hall")
	require(rules.layout("shrine-hall").tilemap.tile_size == 32
		and not rules.is_open("shrine-hall", Vector2i(8,3)) and rules.is_open("shrine-hall", Vector2i(8,4))
		and rules.is_open("shrine-hall", Vector2i(8,10)), "The classic hall keeps its altar aisle and south doorway")
	inspect("sh-miko-stand")
	require("shrineRobe" in rules.state.clues, "Inspecting inner shrine miko robe records Shiori embroidered clue")
	inspect("go-shrine")
	# Stage 2 Murder 2 (Aoi): at shrine Aoi films miko and flees with Saya & Soma to town south alley -> Fog Hunt -> collective sw-rockslide discovery!
	require(game.map.ghost_nodes.is_empty(), "No static friendly Shiori ghost stands at the shrine in 07·12")
	inspect("shrine-aoi")
	require(rules.flag("aoiFledToTown") and not rules.flag("aoiMissing")
		and not rules.visible_object(object("shrine-aoi"))
		and not rules.visible_object(object("shrine-saya"))
		and not rules.visible_object(object("shrine-soma"))
		and "cg-aoiWarningVideo" in rules.state.seen,
		"Talking to Aoi at shrine plays warning video CG and sends Aoi, Saya, and Soma down to town south alley")
	inspect("go-town")
	require(StoryRules.cell(rules.state.player) == Vector2i(18, 4),
		"Returning from shrine arrives at the north Torii entrance [18,4]")
	require(rules.visible_object(object("town-aoi-ch3"))
		and rules.visible_object(object("town-saya-ch3"))
		and rules.visible_object(object("town-soma-ch3")),
		"Aoi, Saya, and Soma regroup in town south alley beside the rockslide")
	inspect("town-aoi-ch3")
	require(rules.flag("aoiMissing") and rules.flag("fogTownAoi") and rules.in_fog_hunt()
		and not rules.visible_object(object("town-aoi-ch3")),
		"Talking to Aoi in town south alley triggers blackout + second Fog Hunt and removes Aoi")
	inspect("town-saya-ch3")
	require(rules.in_fog_hunt() and rules.fog_remaining() == PackedStringArray(["苍真"]),
		"Second Fog Hunt remains active until Soma is also located")
	inspect("town-soma-ch3")
	require(not rules.in_fog_hunt() and rules.flag("aoiRollcallDone"),
		"Finding Saya and Soma clears the south alley fog and reveals Aoi is missing")
	game.select_era("present")
	inspect("sw-rockslide")
	require(rules.flag("aoiFound") and "paradoxRockslide" in rules.state.clues and "cg-rockslideRibbon" in rules.state.seen,
		"Inspecting Present sw-rockslide uncovers Aoi's ribbon & glowing phone with Saya and Soma witnessing together")
	game.select_era("0712")
	inspect("go-archive")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Chapter 4 archive renders via native Godot 4.7 TileMapLayer nodes")
	require(is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 0.0),
		"Indoor Chapter 4 archive disables outdoor rain shader")
	# Archive puzzle must stay locked until the 4-room Old School Wing & Soma investigation completes!
	inspect("puzzle-archive")
	require("archive" not in rules.state.solved and not game.hud.panel_open,
		"Archive puzzle stays locked until the mandatory Old School Wing investigation is completed")
	# Verify expanded 4-room abandoned old school wing + Murder 3 (Soma) + Fog Hunt + missing medical scissors!
	inspect("go-school-corridor")
	require(rules.state.zone == "school-corridor", "Can step west from archive into the abandoned school corridor")
	inspect("go-school-classroom")
	inspect("cls-shiori-desk")
	require(rules.flag("checkedClassroom"), "Inspecting Shiori's desk records the mandatory classroom check")
	inspect("cls-mio-desk")
	require(not rules.flag("uneaseDesk"), "First Mio desk inspection shows right-side pencil groove without unease")
	inspect("cls-mio-desk")
	require(rules.flag("uneaseDesk") and rules.has_all_unease(),
		"Second Mio desk inspection quietly records left-hand unease #2 (completing 2/2)")
	inspect("go-school-corridor")
	inspect("go-school-infirmary")
	inspect("inf-records")
	require("twinMedical" in rules.state.clues, "Infirmary twin medical chart records Shiori's left-handed crescent scar")
	inspect("inf-medcab")
	require(rules.flag("tookScissors"), "Inspecting infirmary medicine cabinet quietly triggers tookScissors")
	inspect("go-school-corridor")
	inspect("cor-soma")
	require(rules.flag("somaMissing") and rules.flag("fogCorridorSoma") and rules.in_fog_hunt()
		and not rules.visible_object(object("cor-soma"))
		and "cg-somaDeduction" in rules.state.seen,
		"Confronting Soma plays Soma deduction CG, triggers blackout + corridor Fog Hunt, and removes Soma")
	inspect("cor-saya")
	require(not rules.in_fog_hunt() and rules.flag("somaRollcallDone")
		and rules.flag("somaBroadcastHeard") and "cg-corridorSpeaker" in rules.state.seen,
		"Finding Saya at the west end lifts the corridor fog and immediately triggers the dead PA speaker scare + CG")
	game.select_era("0716")
	require(game.map.ghost_nodes.size() == 1 and not rules.flag("corridorApparitionSeen"),
		"Tuning to 07·16 in the school corridor spawns the shadowless ghostly miko apparition")
	game.select_era("present")
	inspect("go-school-broadcast")
	require(rules.state.zone == "school-corridor", "Broadcast room stays nailed shut with 7-year seals in Present")
	game.select_era("0712")
	inspect("go-school-broadcast")
	require(rules.state.zone == "school-broadcast", "Switching to 07·12 opens the unsealed school broadcast room")
	inspect("brd-console")
	require(rules.flag("somaFound") and "paradoxBroadcast" in rules.state.clues and "cg-broadcastSeal" in rules.state.seen,
		"Inspecting 07·12 broadcast console uncovers Soma's cracked glasses & handover slip and plays cg-broadcast-seal")
	inspect("go-school-corridor")
	inspect("go-archive")
	# In 07·12 archive, north index board reveals Shiori's 4-day-early taboo borrowing card!
	inspect("archive-index")
	require("archiveTaboo" in rules.state.clues, "Inspecting archive index in 07·12 reveals Shiori's July 12 borrowing card")
	game.select_era("0716")
	inspect("archiveMail")
	inspect("archiveLamp")
	inspect("archiveGate")
	inspect("chronology")
	require("archiveMail" in rules.state.clues and "archiveLamp" in rules.state.clues
		and "archiveGate" in rules.state.clues and "chronology" in rules.state.clues,
		"All four timestamped archive night records are collected across eras")
	inspect("puzzle-archive", false)
	require(game.puzzles.mirror_box != null and not game.puzzles.mirror_box.trace.solved
		and (game.puzzles.mirror_box.trace.beads as Array).size() == 1
		and not game.puzzles.mirror_box.trace.hit_taboo,
		"Archive MirrorBox opens in a clean initial state illuminating one twin bead without hitting a taboo seal")
	# Flip M2 and M4 -> beam runs into M3 (\) and strikes the red taboo talisman at (0,2)!
	game.puzzles.mirror_box.mirror_toggled.emit(2)
	game.puzzles.mirror_box.mirror_toggled.emit(4)
	require(game.puzzles.mirror_box.trace.hit_taboo and game.puzzles.status.contains("忌"),
		"Directing the MirrorBox beam into a crimson taboo seal triggers the eerie taboo warning")
	for index: int in [3, 0, 1, 5]:
		game.puzzles.mirror_box.mirror_toggled.emit(index)
	require(game.puzzles.mirror_box.trace.solved
		and (game.puzzles.mirror_box.trace.beads as Array).size() == 2
		and game.puzzles.mirror_box.trace.hit_lock,
		"Aligning the 5x5 copper mirrors routes the lantern beam through both twin beads into the lock core")
	await screenshot("archive-mechanism")
	press("确认")
	drain()
	require("archive" in rules.state.solved, "Solving the MirrorBox unlocks the archive cabinet and tower trail")
	inspect("archiveAfterword")
	inspect("tape")
	inspect("go-tower-trail")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Chapter 5 tower-trail renders via native Godot 4.7 TileMapLayer nodes")
	inspect("trail-footprints")
	inspect("trail-carving")
	require("trail-footprints" in rules.state.seen and "trail-carving" in rules.state.seen,
		"Chapter 5 tower-trail micro-horror footprints and moss-log carving are inspectable")
	inspect("go-tower")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Chapter 5 tower interior renders via native Godot 4.7 TileMapLayer nodes")
	require(is_equal_approx(float(game.map.atmosphere.get_shader_parameter("rain")), 0.0),
		"Indoor Chapter 5 tower disables outdoor rain shader")
	# Cross-era three-evidence clocktower investigation (07·16 counterweight, 07·15 tool cabinet, 07·16/07·12 podium)
	inspect("read-counterweight")
	require("towerWeight" in rules.state.clues, "Inspecting counterweight rack in 07·16 records upper-dial 9 o'clock knot")
	game.select_era("0715")
	inspect("read-clock-tools")
	require("towerTools" in rules.state.clues, "Inspecting clockmaker tool cabinet in 07·15 records middle-dial 3 o'clock calibration")
	game.select_era("0716")
	inspect("clockMarks")
	require("clockMarks" in rules.state.clues, "Inspecting keeper lectern records lower-dial 6 o'clock and gear linkage")
	require(game.map.ghost_nodes.is_empty(), "No static friendly Shiori ghost stands inside the clock tower")
	inspect("tower-scratches")
	require(rules.flag("heardShiori"), "Inspecting clock tower wall scratches plays the wind-borne echo and sets heardShiori")
	inspect("puzzle-tower", false)
	var upper: ClockDial = game.puzzles.dials[0]
	game.puzzles.dials[0].pressed.emit()
	require(upper.target_turn == 1 and game.puzzles.dials[1].target_turn == 1 and game.puzzles.dials[2].target_turn == 0,
		"Turning the upper dial animates exactly the upper and middle hands")
	for index: int in [2, 2]:
		game.puzzles.dials[index].pressed.emit()
	require(game.puzzles.dials[0] == upper and upper.target_turn == 3 and game.puzzles.dials[2].target_turn == 2,
		"Interactive dial nodes stay mounted while the clockwork turns")
	if capture:
		await create_timer(.26).timeout
	await screenshot("tower-mechanism")
	press("确认")
	drain()
	# Single-Run Hidden 07·17 Era Unlock via intact 07·15 ticket + clocktower lectern!
	require(not rules.can_unlock_0717(), "Hidden 07·17 stays sealed before inspecting the intact pre-punch ticket")
	inspect("clockMarks")
	require("0717" not in rules.available_eras(), "Lectern alone does not reveal 07·17 before reading the intact ticket corner")
	# Switch to 07·15 (before Ren punched the ticket on 07·16) and inspect the intact ticket corner in the bag!
	game.select_era("0715")
	game.show_item("ticket0716")
	press("细看票角")
	drain()
	require(rules.flag("noticedTicketTime") and rules.can_unlock_0717(),
		"Inspecting the intact 0716 ticket in 07·15 reveals the clipped-off 07·17 00:15 note in a single run")
	inspect("clockMarks")
	require("0717" in rules.available_eras() and game.hud.era_row.get_child_count() == 5
		and "towerLockEvidence" in rules.state.clues,
		"Re-inspecting tower lectern after reading the intact ticket unlocks hidden 5th era (07·17) in Run 1")
	# Verify Early Bad Ending III (nameless) directly on the clocktower core + manual save reload!
	inspect("save-lantern", false)
	write_slot(0)
	inspect("puzzle-tower")
	press("打碎钟芯，结束被困住的时间")
	drain()
	require("nameless" in game.gallery, "Smashing the solved clocktower core triggers Early Bad Ending III (nameless)")
	read_saved_slot()
	require(rules.state.zone == "tower" and rules.state.ending.is_empty(), "Reloading manual save restores gameplay inside tower")
	game.select_era_index(4)
	require(rules.active_era() == "0717", "Selecting era index 4 tunes Guide Lantern straight to hidden 07·17 crimson dawn")
	# Investigate 07·17 Archive Side-B recording & 07·17 Station Ren confession!
	inspect("go-tower-trail")
	inspect("go-archive")
	inspect("tape")
	require(rules.flag("tapeBHeard") and "tapeBTruth" in rules.state.clues,
		"Playing Archive tape in 07·17 reveals Side-B twin-swap recording")
	require("向莲" in rules.objective() and "磁带" not in rules.objective(),
		"After hearing the tape the objective only points to the remaining testimony")
	inspect("go-town")
	inspect("go-station")
	inspect("ren")
	require(rules.flag("renConfessed") and "renTruth" in rules.state.clues
		and "cg-renConfession" in rules.state.seen,
		"Confronting Ren in 07·17 plays Ren confession CG and triggers his 7-year confession")
	# These flags were earned earlier. Exercise the objectives of saves which have not earned them yet.
	var seen_window: bool = rules.flag("uneaseWindow")
	var seen_desk: bool = rules.flag("uneaseDesk")
	rules.state.flags.erase("uneaseWindow")
	rules.state.flags.erase("uneaseDesk")
	require("旧窗" in rules.objective() and not rules.can_end("seventeenth"),
		"After both testimonies the objective points to the unverified reflection")
	rules.state.flags.uneaseWindow = seen_window
	require("旧课桌" in rules.objective() and not rules.can_end("seventeenth"),
		"After checking the reflection the objective advances to the remaining desk detail")
	rules.state.flags.uneaseDesk = seen_desk
	# Saya can wait at the station or revise the plan with Mio before crossing the bridge.
	game.select_era("present")
	require(rules.visible_object(object("st-saya-depart")), "Post-tower Saya waits at the Present station platform")
	inspect("st-saya-depart")
	press("我还有点事想先去确认")
	require(not rules.flag("sayaJoinedAtStation"), "Declining to bring Saya keeps protagonist alone for True Ending V")
	game.select_era("0716")
	inspect("go-town")
	inspect("go-river")
	require(game.map.world.find_children("TileLayer_*", "TileMapLayer", false, false).size() >= 3,
		"Chapter 6 river finale renders via native Godot 4.7 TileMapLayer nodes")
	require(game.map.world.has_node("WaterShimmer"), "River loads the tile-masked water effect")
	game._process(.35)
	await screenshot("river")
	inspect("river-white-lamp")
	inspect("river-mio-lantern")
	inspect("river-saya")
	require(rules.state.ending.is_empty(), "Speaking to Saya with all evidence lets the player choose before starting the finale")
	press("好，我和你一起走")
	require(rules.flag("sayaJoinedAtStation") and not rules.can_end("seventeenth") and "等一等" in rules.objective(),
		"Changing to the companion route at the bridge updates the objective and suspends the true ending")
	inspect("river-save-lantern", false)
	write_slot(0)
	game.on_action("pause")
	read_saved_slot()
	require(rules.flag("sayaJoinedAtStation"), "Saving and reloading keeps the current companion choice")
	inspect("river-saya")
	press("我还有点事想先去确认")
	require(not rules.flag("sayaJoinedAtStation") and rules.can_end("seventeenth"),
		"Asking Saya to wait at the bridge restores the true ending route with the same evidence")
	# Save at the in-world bridgehead stone lantern save point before stepping into the point-of-no-return!
	inspect("river-save-lantern", false)
	write_slot(0)
	require("river-save-lantern" in rules.state.seen and rules.can_end("seventeenth"),
		"Bridgehead stone lantern records checkpoint and all single-run True Ending V conditions are met")
	# Trigger Single-Run True Ending V (rear-view CG + stone stele hair-ornament epilogue)!
	inspect("finale")
	require("seventeenth" in game.gallery and "cg-trueEnding" in rules.state.seen
		and "cg-names" in rules.state.seen and "cg-sayaRibbon" in rules.state.seen
		and rules.flag("sayaSilenced") and StoryRules.cell(rules.state.player) == Vector2i(18, 5),
		"Single-run True Ending V shows the empty stone and then Saya's hair ornament")
	press("返回标题")
	require(GameHUD.TITLE_SAYA_ECHO in game.hud.title_cast_frames
		and GameHUD.TITLE_SAYA not in game.hud.title_cast_frames,
		"Returning to the title from the true ending shows Saya's obscured portrait")
	for index in GameHUD.TITLE_CAST.size():
		var everyday := GameHUD.TITLE_CAST[index]
		var echo: Texture2D = GameHUD.TITLE_SAYA_ECHO if everyday == GameHUD.TITLE_SAYA else GameHUD.TITLE_CAST_ECHOES.get(everyday, everyday)
		require(game.hud.title_cast_frames[index] == echo,
			"The true ending uses the configured Echo illustration for " + everyday.resource_path)
	read_saved_slot()
	# Keep the companion choice active on the next run of the bridge finale to exercise I, II, and IV.
	inspect("go-town")
	game.select_era("present")
	inspect("go-station")
	inspect("st-saya-depart")
	press("好，我和你一起走")
	require(rules.flag("sayaJoinedAtStation") and not rules.can_end("seventeenth"),
		"Choosing to leave with Saya keeps the ordinary bridge route active")
	inspect("go-town")
	inspect("go-river")
	inspect("river-save-lantern", false)
	write_slot(0)
	# Ending I (departure — since 'names' memory is not collected yet, not can_end('dawn'))
	inspect("finale")
	press("摇摇头，走过渡灯桥")
	press("继续")
	require("departure" in game.gallery and "cg-escapeWitness" in rules.state.seen,
		"Crossing the bridge before all memories are gathered resolves to Ending I (departure)")
	var news := game.hud.overlay.find_child("InvestigationCloseup", true, false) as TextureRect
	require(news != null and news.texture == GameHUD.DEPARTURE_NEWS,
		"The normal ending presents its news epilogue before the end card")
	press("继续")
	require(not game.playing and game.hud.overlay.has_node("TitleBackground"),
		"The normal ending returns to the title after its end card")
	require(GameHUD.TITLE_SAYA in game.hud.title_cast_frames
		and GameHUD.TITLE_SAYA_ECHO not in game.hud.title_cast_frames,
		"Returning to the title after Saya escapes shows her everyday portrait")
	read_saved_slot()
	# Ending II (keeper — accepting the lantern at the bridgehead)
	inspect("finale")
	press("接过引灯，留下来守住今夜")
	drain()
	require("keeper" in game.gallery, "Accepting the bridgehead lantern resolves to Ending II (keeper)")
	read_saved_slot()
	# Collect final 'names' memory in Echo and resolve to Ending IV (dawn)!
	game.select_era("0716")
	inspect("names")
	inspect("river-mio-lantern")
	require(rules.missing_for_dawn().is_empty() and rules.can_end("dawn"),
		"All four memories and three promises are complete for Ending IV (dawn)")
	inspect("finale")
	press("摇摇头，走过渡灯桥")
	drain()
	require("dawn" in game.gallery, "Crossing the bridge with all memories and bonds resolves to Ending IV (dawn)")
	read_saved_slot()
	require(game.gallery.size() == 6 and "cg-escapeWitness" in rules.state.seen and "cg-trueEnding" in rules.state.seen,
		"All five state-driven endings are collected via in-world save points in a single run")
	var saved: Variant = game.load_json(game.SAVE_PATH)
	var reloaded := StoryRules.new(rules.maps)
	require(reloaded.restore(saved) and reloaded.state.solved == StoryRules.PUZZLES, "Autosave restores chapter progression")
	verify_rules_boundaries()
	verify_all_zones_reachability()
	verify_preferences_and_calm_mode()
	verify_back_navigation_and_touch_feedback()
	verify_recovery(saved)
	await verify_backup(saved)
	if not failed:
		print("Native journey completed across all 9 connected scenes.")
	quit(int(failed))

func verify_rules_boundaries() -> void:
	var check := StoryRules.new(rules.maps)
	require(check.state.zone == "prologue-school" and not check.can_visit("town") and not check.can_visit("river"),
		"New game starts in prologue-school and locks later village zones")
	require(not check.solve("station", StoryRules.ANSWERS.station),
		"Cannot solve station puzzle before lighting the lantern")
	require(not check.can_end("departure") and not check.can_end("dawn"),
		"Cannot trigger endings before solving the clock tower")
	check.state.flags.lantern = true
	require(not check.solve("station", [0, 0, 0, 0]) and check.state.solved.is_empty(),
		"Wrong puzzle answers never advance progression")
	require(not check.solve("shrine", StoryRules.ANSWERS.shrine) and check.state.solved.is_empty(),
		"Cannot bypass earlier puzzles")
	for puzzle_id: String in StoryRules.PUZZLES:
		require(check.solve(puzzle_id, StoryRules.ANSWERS[puzzle_id]),
			"Valid answer solves puzzle in order: " + puzzle_id)
		if puzzle_id == "station":
			require(not check.is_open("station", Vector2i(23, 13), "present", "present")
				and check.is_open("station", Vector2i(23, 13), "echo", "0716"),
				"Station gate stays locked in Present after ticket punch while open in 07·16")
	require(check.is_open("station", Vector2i(23, 13), "present", "present"),
		"Present station gate opens once tower is solved and Ren relents")
	require(check.can_end("departure") and not check.can_end("dawn") and check.missing_for_dawn().size() == 7,
		"True ending remains locked and reports missing memories and promises")

	# Malformed and tampered saves
	var bad_flag := check.state.duplicate(true)
	bad_flag.flags.broken = 123
	require(not StoryRules.new(rules.maps).restore(bad_flag), "Rejects saves with non-bool flags")

	var bad_coord := check.state.duplicate(true)
	bad_coord.player = [NAN, 5]
	require(not StoryRules.new(rules.maps).restore(bad_coord), "Rejects saves with non-finite coordinates")

	var tampered := StoryRules.new(rules.maps).state.duplicate(true)
	tampered.flags = {"lampFound": true, "matchesFound": true, "parcelTaken": true, "threadTaken": true}
	tampered.items = ["guideLamp", "guideLamp", "foreignItem"]
	tampered.memories = ["photo", "photo", "foreignMemory"]
	tampered.solved = ["station", "shrine"]
	tampered.zone = "river"
	tampered.player = [0, 0]
	tampered.ending = "dawn"
	var healed := StoryRules.new(rules.maps)
	require(healed.restore(tampered), "Sanitizes tampered save safely")
	require(healed.state.solved.is_empty() and healed.state.zone == "station" and healed.state.ending.is_empty(),
		"Tampered save cannot bypass lantern gate or reach locked zones and endings")
	require(healed.state.items.size() == 4 and "foreignItem" not in healed.state.items
		and healed.has("dryMatches") and healed.has("oldParcel") and healed.has("redThread"),
		"Restore filters foreign items and recovers unspent unique quest materials")
	require(healed.state.memories == ["photo"], "Restore deduplicates memories and drops foreign IDs")
	require(healed.is_open(healed.state.zone, StoryRules.cell(healed.state.player)),
		"Restore relocates blocked player coordinates to an open spawn tile")

func verify_all_zones_reachability() -> void:
	var probe := StoryRules.new(rules.maps)
	probe.state.flags.lantern = true
	probe.state.flags.linearCh4SideGate = true
	probe.unlock_era("0715")
	probe.unlock_era("0712")
	probe.unlock_era("0717")
	probe.state.solved = StoryRules.PUZZLES.duplicate()
	var checked := 0
	var all_eras := ["present", "0716", "0715", "0712", "0717"]
	for zone_id: String in game.story.zones:
		probe.state.zone = zone_id
		probe.state.player = rules.maps[zone_id].spawn.duplicate()
		require(probe.is_open(zone_id, StoryRules.cell(probe.state.player)),
			"Spawn tile is walkable in " + zone_id)
		for obj: Dictionary in game.story.zones[zone_id].objects:
			var eras_to_check: Array = obj.eras if obj.has("eras") else ([str(obj.phase)] if obj.get("phase", "") == "present" else (["0716", "0715", "0712", "0717"] if obj.get("phase", "") == "echo" else all_eras))
			var any_visible := false
			var reachable := false
			for era_name: String in eras_to_check:
				probe.state.era = era_name
				probe.state.phase = "present" if era_name == "present" else "echo"
				if not probe.visible_object(obj):
					continue
				any_visible = true
				if not path_for(probe, obj).is_empty():
					reachable = true
					break
			if not any_visible:
				continue
			require(reachable, "Reachable path to %s in %s" % [obj.id, zone_id])
			checked += 1
	require(checked > 70, "Verified reachability across all %d zones (%d object checks)" % [game.story.zones.size(), checked])

func verify_preferences_and_calm_mode() -> void:
	game.score.apply_preferences({"sound": false})
	require(game.score.ambience_mode == "off" and not game.score.sfx_enabled,
		"Legacy sound=false preference disables both ambience and sfx")
	game.score.apply_preferences({"sound": true})
	require(game.score.ambience_mode == "normal" and game.score.sfx_enabled,
		"Legacy sound=true preference restores ambience and sfx")
	game.score.set_ambience_mode("off")
	game.score.set_sfx_enabled(true)
	require(game.score.ambience_mode == "off" and game.score.sfx_enabled,
		"Ambience and sfx can be configured independently")

	game.show_pause()
	press("动画与光雾 · 正常")
	require(game.reduced_motion and game.map.reduced_motion and game.hud.reduced_motion
		and is_equal_approx(float(game.map.atmosphere.get_shader_parameter("calm")), 1.0),
		"Calm mode toggles map and atmosphere shader parameters")
	var saved_prefs: Variant = game.load_json(game.PREF_PATH)
	require(saved_prefs is Dictionary and saved_prefs.get("reduced_motion") == true
		and saved_prefs.get("ambience") == "off" and saved_prefs.get("sfx") == true,
		"Preferences persist ambience, sfx, and calm mode")
	press("动画与光雾 · 静稳")
	require(not game.reduced_motion and not game.map.reduced_motion and not game.hud.reduced_motion, "Calm mode can be turned back off")
	game.score.set_enabled(false)
	game.hud.close()

func verify_back_navigation_and_touch_feedback() -> void:
	# Touch highlight feedback on HUD buttons
	var bag_btn: Button
	for btn: Button in game.hud.touch_actions:
		if game.hud.touch_actions[btn] == "bag":
			bag_btn = btn
			break
	require(bag_btn != null, "Bag HUD button is registered for touch")
	var center := bag_btn.get_global_rect().get_center()
	touch(center, 1, true)
	require(bag_btn.modulate != Color.WHITE, "Touch press highlights HUD button")
	var slide_out := InputEventScreenDrag.new()
	slide_out.index = 1
	slide_out.position = center + Vector2(-200, 200)
	root.push_input(slide_out, true)
	require(bag_btn.modulate == Color.WHITE, "Dragging off HUD button clears highlight")
	touch(slide_out.position, 1, false)
	require(not game.hud.panel_open, "Releasing outside HUD button cancels activation")

	# Gameplay back stack: item -> bag -> play
	game.show_bag()
	game.show_item("guideLamp")
	require(game.hud.on_back.is_valid(), "Item detail sets back target to bag")
	game.handle_back()
	require(game.hud.panel_open and not game.hud.on_back.is_valid(), "Back from item detail returns to bag")
	game.handle_back()
	require(not game.hud.panel_open, "Back from bag returns to gameplay")

	# Gameplay back stack: CG replay -> journal -> map -> profiles -> journal -> play
	game.show_journal("memories")
	press("重看 · 第一簇火")
	require(game.hud.panel_open and game.hud.on_back.is_valid(), "CG replay from journal sets back target")
	game.handle_back()
	require(game.hud.panel_open and not game.hud.on_back.is_valid(), "Back from CG replay returns to journal")
	game.show_map()
	game.handle_back()
	require(game.hud.panel_open and not game.hud.on_back.is_valid(), "Back from map returns to journal")
	press("人物")
	for button: Button in game.hud.overlay.find_children("*", "Button", true, false):
		if button.text == "葵\n元气辣妹":
			require(button.icon == GameHUD.TITLE_AOI, "The character index uses Aoi's theme illustration")
	press("葵\n元气辣妹")
	require(game.hud.on_back.is_valid(), "Character profile detail sets back target to profile list")
	press("返回人物列表")
	game.handle_back()
	require(game.hud.panel_open and not game.hud.on_back.is_valid(), "Back from journal profiles returns to journal")
	game.handle_back()
	require(not game.hud.panel_open, "Back from journal closes panel")

	# Gameplay back stack: play -> pause -> saves -> backup -> saves -> play
	game.handle_back()
	require(game.hud.panel_open, "Back during gameplay opens pause menu")
	press("读取存档")
	press("存档备份")
	game.handle_back()
	require(game.hud.panel_open and game.hud.on_back.is_valid(), "Back from backup returns to the save menu")
	game.handle_back()
	require(not game.hud.panel_open, "Back from the save menu resumes gameplay")

	# Original submenu -> chapter title -> quit confirm -> chapter title.
	game.show_original_menu()
	require(game.hud.overlay.get_node("TitleBackground").texture == GameHUD.TITLE_MIKO,
		"The collected true ending changes the title to Mio in shrine maiden attire")
	require(game.score.title_true_ending, "The true ending title changes to Gnossienne No. 1")
	press("结局之书")
	require(game.hud.on_back.is_valid(), "Gallery sets back target to title")
	game.handle_back()
	require(not game.playing and game.hud.on_back == game.show_home, "Back from gallery returns to the original submenu")
	press("人物档案")
	require(game.hud.on_back.is_valid(), "Title character profiles sets back target to title")
	game.hud.close_button.pressed.emit()
	require(not game.playing and game.hud.on_back == game.show_home, "Close button from profiles returns to the original submenu")
	press("读取存档")
	require(game.hud.on_back.is_valid(), "Title save list sets back target to title")
	game.hud.close_button.pressed.emit()
	require(not game.playing and game.hud.on_back == game.show_home, "Close button from saves returns to the original submenu")
	game.handle_back()
	require(not game.hud.on_back.is_valid(), "Back from the original submenu returns to the chapter title")
	game.handle_back()
	require(game.hud.on_back.is_valid(), "Back on title root opens quit confirmation")
	game.handle_back()
	require(not game.playing and not game.hud.on_back.is_valid(), "Back on quit confirmation returns to title")
	game.begin_play(false)

func verify_recovery(saved: Dictionary) -> void:
	var path := "user://qa-recovery.json"
	var validate: Callable = game.validator_for(game.SAVE_PATH)
	require(SaveFile.write(path, saved, validate), "Writes the initial snapshot")
	var next := saved.duplicate(true)
	next.seen.append("qa-recovery")
	require(SaveFile.write(path, next, validate), "Atomically replaces the snapshot")
	var invalid := next.duplicate(true)
	invalid.items = [0]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(invalid))
	file.close()
	var recovered: Variant = SaveFile.read(path, validate)
	require(recovered is Dictionary and "qa-recovery" not in recovered.seen, "Invalid main snapshot falls back to its valid backup")
	require(SaveFile.write(path, next, validate), "Saving after recovery repairs the main snapshot")
	var restored: Variant = SaveFile.read(path, validate)
	require(restored is Dictionary and "qa-recovery" in restored.seen, "Repaired snapshot can be read")

func verify_backup(saved: Dictionary) -> void:
	require(game.profile.save_slot(0, saved), "Includes the manual bookmark in the player profile")
	require(game.profile.save_slot(1, saved), "Includes a second manual slot in the player profile")
	var legacy := {"format": PlayerProfile.FORMAT, "version": 1, "journey": saved,
		"bookmark": saved, "endings": ["departure"]}
	var migrated: Dictionary = game.profile.parse_text(JSON.stringify(legacy))
	var serialized_save: Variant = JSON.parse_string(JSON.stringify(saved))
	var three_slots: Dictionary = game.profile.data.duplicate(true)
	three_slots.slots.resize(3)
	var expanded: Dictionary = game.profile.parse_text(JSON.stringify(three_slots))
	require(expanded.slots.size() == 12 and expanded.slots[0].state == serialized_save
		and expanded.slots[11] == null,
		"Three-slot version 2 backups expand to twelve slots while preserving their records")
	require(migrated.version == 2 and migrated.slots[0].state == serialized_save
		and migrated.slots[0].saved_at_ms == 0 and migrated.slots[1] == null,
		"Version 1 backups migrate the old bookmark to slot 1 without inventing a timestamp")
	var malformed := migrated.duplicate(true)
	malformed.slots[0].saved_at_ms = "invalid"
	require(game.profile.parse_text(JSON.stringify(malformed)).is_empty(), "Rejects malformed save slot metadata")
	var persisted := PlayerProfile.new(rules.maps)
	require(persisted.data.slots == game.profile.parse_text(game.profile.export_text()).slots,
		"All manual slots survive restarting the profile")
	var current_profile: Dictionary = game.profile.data.duplicate(true)
	require(SaveFile.write(PlayerProfile.PATH, legacy, game.profile.is_valid),
		"Writes a version 1 profile for migration coverage")
	var old_install := PlayerProfile.new(rules.maps)
	require(old_install.data.version == 2 and old_install.data.slots[0].state == serialized_save
		and old_install.data.journey == serialized_save and "departure" in old_install.data.endings,
		"An installed version 1 profile preserves its journey, bookmark and endings on upgrade")
	require(game.profile.save(current_profile), "Restores the current multi-slot profile after migration coverage")
	var text: String = game.profile.export_text()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		game.show_backup_menu()
		press("复制备份")
		await create_timer(.35).timeout
		text = DisplayServer.clipboard_get()
		require(not text.is_empty(), "Backup menu writes to the platform clipboard")
	var incoming: Dictionary = game.profile.parse_text(text)
	require(not incoming.is_empty() and incoming.journey == serialized_save
		and incoming.slots[0].state == serialized_save and incoming.slots[1].state == serialized_save
		and incoming.endings.size() == 6,
		"Portable backup contains the automatic save, manual slots and all six endings")
	if incoming.is_empty():
		return
	require(game.profile.parse_text('{"format":"something-else"}').is_empty(), "Rejects unrelated clipboard content")
	incoming.journey.player = [6, 8]
	incoming.journey.zone = "station-office"
	incoming.endings = ["dawn"]
	game.confirm_backup_import(incoming)
	press("确认恢复")
	var restarted := PlayerProfile.new(rules.maps)
	require(restarted.data.journey.zone == "station-office" and restarted.data.endings.size() == 6,
		"Restoring a backup replaces progress and keeps collected endings")

func touch(at: Vector2, index: int, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = index
	event.pressed = down
	root.push_input(event, true)

func screenshot(name: String) -> void:
	if not capture:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image:
		image.save_png(ProjectSettings.globalize_path("res://build/" + name + ".png"))

func write_slot(index: int) -> void:
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if child.get_meta("save_slot", -1) == index and not child.disabled:
			child.pressed.emit()
			press("确认存档")
			return
	require(false, "Missing writable save slot")

func read_saved_slot() -> void:
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if child.text == "读取最近存档":
			child.pressed.emit()
			return
	press("读取存档")
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if child.get_meta("save_slot", -1) == 0:
			child.pressed.emit()
			press("确认读取")
			return
	require(false, "Missing readable save slot")

func check_mio_walk() -> void:
	var map_view: MapView = game.map
	var cell := Vector2(game.from)
	for direction: int in range(4):
		var idle: Image = map_view.hero_frames[direction * MapView.MIO_FRAME_COUNT].get_image()
		var size := idle.get_size()
		var head_end := 42
		var waist := 82
		var head := Rect2i(15, 12, size.x - 30, head_end - 12)
		var upper := Rect2i(0, head_end, size.x, waist - head_end)
		var lower := Rect2i(0, waist, size.x, size.y - waist)
		var reference := idle.get_region(head).get_data()
		var shoulders := {}
		var stride_images := {}
		var steady_head := true
		var planted := true
		for frame: int in range(1, MapView.MIO_FRAME_COUNT):
			var pose := map_view.hero_frames[direction * MapView.MIO_FRAME_COUNT + frame].get_image()
			var rise := roundi(2.0 * pow(sin((frame - 1) * PI / 12.0), 2))
			steady_head = steady_head and pose.get_region(Rect2i(head.position - Vector2i(0, rise), head.size)).get_data() == reference
			if (frame - 1) % 12 == 0:
				planted = planted and pose.get_used_rect().end.y == idle.get_used_rect().end.y
			shoulders[hash(pose.get_region(upper).get_data())] = true
			stride_images[hash(pose.get_region(lower).get_data())] = true
		require(steady_head and planted and shoulders.size() > 1 and stride_images.size() == MapView.MIO_FRAME_COUNT - 1,
			"Mio's planted steps keep a stable head and coordinated upper body in facing " + str(direction))
	map_view.update_view(cell, 3, 0.9, rules, 0.1, 0.9)
	var before_boundary := map_view.walk_phase
	map_view.update_view(cell, 3, 0.1, rules, 0.03, 0.2)
	require(is_equal_approx(map_view.walk_phase - before_boundary, 0.2 / MapView.MIO_CYCLE_TILES),
		"Mio's gait keeps its phase across movement tile boundaries")
	map_view.update_view(cell, 3, -1.0, rules, 0.016)
	require(map_view.walk_phase == 0.0 and map_view.hero.texture == map_view.hero_frames[3 * MapView.MIO_FRAME_COUNT],
		"Releasing movement settles to idle and resets the next step")
	map_view.update_view(cell, game.facing, -1.0, rules, 0.0)

func press(text: String) -> void:
	for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if (child.text == text or child.tooltip_text == text) and not child.disabled:
			child.pressed.emit()
			return
	require(false, "Missing enabled button: " + text)

func drain() -> void:
	for count: int in range(80):
		if not game.hud.panel_open:
			return
		if game.hud.dialog and game.dialogue_has_choices(game.active_dialogue[game.dialogue_at]):
			return
		var next := false
		for child: Node in game.hud.overlay.find_children("*", "Button", true, false):
			if child is Button and child.text == "继续" and not child.disabled:
				child.pressed.emit()
				next = true
				break
		if not next:
			return
	require(false, "Dialogue did not finish")

func use(item: String) -> void:
	game.on_action("bag")
	var slot_name: String = game.BAG_CAPTIONS[StoryRules.ITEMS.keys().find(item)]
	var opened := false
	for slot: Node in game.hud.body.find_children("*", "Button", true, false):
		if slot.tooltip_text.begins_with(slot_name):
			slot.pressed.emit()
			opened = true
			break
	if not opened:
		require(false, "Missing inventory slot: " + item)
		return
	press("使用")
	drain()

func object(action: String) -> Dictionary:
	for candidate: Dictionary in game.current_zone().objects:
		if candidate.action == action:
			return candidate
	return {}

func inspect(action: String, dismiss := true) -> void:
	if failed:
		return
	var result := object(action)
	var route := path_to(result)
	if route.is_empty():
		require(false, "No path to " + action + " in " + rules.state.zone)
		return
	var destination: Vector2i = route.back()
	for index: int in range(1, route.size()):
		game.kbd_axis = route[index] - route[index - 1]
		game._process(.01)
		game.kbd_axis = Vector2i.ZERO
		game._process(.16)
	for index: int in range(4):
		if StoryRules.cell(rules.state.player) == destination and result.cells.any(func(pair: Array):
			return StoryRules.cell(pair) == destination + StoryRules.DIRECTIONS[index]):
			rules.state.facing = index
			game.facing = index
			break
	game.update_focus()
	if game.focused.get("action") != action:
		require(false, "Incorrect focused object for " + action + ": " + game.focused.get("action", "none"))
		return
	if game.map.markers.has(result.id):
		var expected: Vector2 = game.map.ground_position(MapView.feet(Vector2(rules.front_cell()))) - Vector2(0, 3)
		if result.get("focusOnArt", false):
			expected = game.map.ground_position(MapView.point(result.focusAt)) - game.map.focus_glow.position
		if not game.map.focus_ring.visible or not game.map.focus_ring.position.is_equal_approx(expected):
			require(false, "Focus marker does not follow the inspected tile for " + action)
			return
	game.on_action("inspect")
	if dismiss:
		drain()

func path_to(target: Dictionary) -> Array[Vector2i]:
	return path_for(rules, target)

func path_for(probe: StoryRules, target: Dictionary) -> Array[Vector2i]:
	if target.is_empty() or not probe.visible_object(target):
		return []
	var start := StoryRules.cell(probe.state.player)
	var queue: Array[Vector2i] = [start]
	var seen := {start: start}
	var goals := {}
	for pair: Array in target.cells:
		for direction: Vector2i in StoryRules.DIRECTIONS:
			goals[StoryRules.cell(pair) - direction] = true
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		if goals.has(at):
			var trace: Array[Vector2i] = [at]
			while at != start:
				at = seen[at]
				trace.push_front(at)
			return trace
		for direction: Vector2i in StoryRules.DIRECTIONS:
			var next := at + direction
			if not seen.has(next) and probe.is_open(probe.state.zone, next):
				seen[next] = at
				queue.append(next)
	return []
