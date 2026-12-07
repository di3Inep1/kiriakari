extends "res://tests/journey.gd"

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	game.start_fresh()
	game.show_home()
	rules = game.rules
	var classic := JSON.stringify(game.profile.data.journey)
	var endings := JSON.stringify(game.gallery)

	press("线性章节试玩")
	# Reset in memory so the test also works in a QA directory with an older preview.
	game.linear_preview.start()
	drain()
	await screenshot("linear-01-classroom")
	var classroom: TileMapLayer = game.map.world.get_node("TileLayer_Sunset")
	require(classroom.get_used_cells().size() == 16*11 and classroom.scale == Vector2(0.5,0.5)
		and rules.is_open("prologue-school",Vector2i(3,6)) and not rules.is_open("prologue-school",Vector2i(3,7)),
		"The sunset classroom keeps the aisle behind Mio's desk open")
	for target: Dictionary in game.current_zone().objects:
		if rules.visible_object(target):
			require(not path_to(target).is_empty(), "Classroom access: " + str(target.action))
	require(rules.can_investigate(object("pro-window"),Vector2i(4,2)), "The middle window is interactive")
	for action: String in ["pro-saya", "pro-riku", "pro-soma", "pro-aoi"]:
		inspect(action)
	require(rules.flag("proAgreed") and game.map.actors.is_empty()
		and rules.is_open("prologue-school",Vector2i(8,5)), "Departing classmates leave no invisible obstacles")
	for tile in [Vector2i(5,7),Vector2i(12,5),Vector2i(11,7)]:
		require(rules.is_open("prologue-school",tile),"Former classmate position is walkable: "+str(tile))
	inspect("go-prologue-train")
	inspect("go-station-from-train")
	require(rules.state.zone=="prologue-train" and not rules.flag("linearTrainArrived"),
		"The train door stays closed before the group conversation")
	inspect("trn-window" if "--skip-notice" in OS.get_cmdline_user_args() else "trn-soma")
	require(rules.flag("linearTrainArrived") and "cg-prologueTrain" in rules.state.seen
		and game.score.train_muffled and rules.flag("trnTalkedAoi") and rules.flag("trnTalkedSaya")
		and rules.flag("trnTalkedRiku") and rules.flag("trnTalkedSoma"), "One group conversation or window inspection triggers arrival")
	check_refresh_pose()
	await screenshot("linear-02-train")
	game.show_home()
	press("线性章节试玩")
	press("继续试玩")
	require(not game.hud.panel_open and game.score.train_muffled and game.map.carriage_air != null
		and game.map.carriage_air.material.get_shader_parameter("arrival")==1.0,
		"Resuming at the station keeps the mist without replaying the announcement")
	inspect("go-station-from-train")
	require(rules.state.zone == "station" and object("ren").is_empty() and rules.active_era() == "present",
		"The group reaches the empty present-day station")
	require(rules.is_open("station", Vector2i(20, 10)) and not rules.is_open("station", Vector2i(14, 10)),
		"Ren's empty tile is open before resonance while the classmates' tiles stay occupied")
	require(not rules.is_open("station", Vector2i(23, 13)) and not rules.is_open("station", Vector2i(0, 0)),
		"The locked station gate and the map boundary still block movement")
	var railbed: TileMapLayer = game.map.world.get_node("TileLayer_TrackBed")
	var painted_track := Vector2i(11,4)
	require(railbed.get_cell_tile_data(painted_track) != null and not rules.is_open("station",painted_track)
		and railbed.to_global(railbed.map_to_local(painted_track)) == game.map.world.to_global(Vector2(368,144)),
		"The two rails follow the station grid on the inaccessible side of the platform")
	var gate_closed := station_gate_sprite(false)
	require(gate_closed != null, "The physical barrier is drawn while the ticket gate is locked")
	var gate_origin := gate_closed.position
	inspect("go-station-office")
	var office := "station-office"
	var office_layout := rules.layout(office)
	for fixture: Dictionary in office_layout.props + office_layout.scenery:
		if not fixture.has("region"):
			continue
		var region: Array = fixture.region
		var art: Texture2D = load("res://content/%s.png" % fixture.art)
		require(Vector2(fixture.extent[0],fixture.extent[1]) * 2 == Vector2(region[2],region[3])
			and region[0] + region[2] <= art.get_width() and region[1] + region[3] <= art.get_height(),
			"Office art keeps its source proportions: " + fixture.id)
	for col in [5,6]:
		for row in [7,8,9]:
			require(rules.is_open(office,Vector2i(col,row)), "The floor mat and threshold remain clear")
	for row in [4,5,6]:
		require(not rules.is_open(office,Vector2i(12,row)) and rules.is_open(office,Vector2i(11,row)),
			"The side-facing bench leaves a clear path along the rug")
	require(not rules.is_open(office,Vector2i(10,6)) and rules.is_open(office,Vector2i(9,6))
		and rules.is_open(office,Vector2i(10,7)), "The table blocks one tile while the rug stays walkable")
	for row in [7,8]:
		require(not rules.is_open(office,Vector2i(1,row)) and rules.is_open(office,Vector2i(2,row)),
			"The west cupboard has a clear approach on its opening side")
	require(rules.is_open(office,Vector2i(8,4)) and rules.is_open(office,Vector2i(8,5)),
		"The removed divider leaves no invisible collision")
	for target: Dictionary in game.current_zone().objects:
		if rules.visible_object(target):
			require(not path_to(target).is_empty(), "Revised station office access: " + str(target.action))
	require(rules.can_investigate(object("office-window"),Vector2i(2,2)) and game.map.markers.has(object("ticket-0716").id),
		"The west office window and the ticket on the stamping counter can be inspected")
	inspect("old-lantern")
	require(not rules.flag("lampFound") and rules.active_era() == "present",
		"The lamp cannot bypass the ticket resonance")
	inspect("ticket-0716")
	require(rules.active_era() == "0716" and not rules.flag("lantern") and "日期未明" in game.hud.area.text,
		"Touching the unused ticket changes the world without a confirmed date")
	check_refresh_pose()
	await screenshot("linear-03-office")
	require(object("ticket-0716").mark == "scenery" and not game.map.markers.has(object("ticket-0716").id),
		"Collecting the ticket leaves the stamper without a pickup marker")
	game.show_home()
	press("线性章节试玩")
	press("继续试玩")
	require(rules.active_era() == "0716" and rules.state.zone == "station-office",
		"Resuming preserves the ticket resonance even before ignition")
	inspect("old-lantern")
	inspect("go-station")
	require(not object("ren").is_empty(), "Ren appears after the resonance")
	require(not rules.is_open("station", Vector2i(20, 10)), "Ren blocks his tile while he is on the platform")
	inspect("ren")
	inspect("go-station-shed")
	inspect("toolbox")
	game.actions.use_item("dryMatches")
	drain()
	inspect("go-station")
	inspect("ren")
	require(rules.flag("ticketPunched"), "Ren punches the ticket after Mio lights the lamp")
	var gate_open := station_gate_sprite(true)
	require(gate_open != null and gate_open.position == gate_origin and rules.is_open("station",Vector2i(23,13))
		and not rules.is_open("station",Vector2i(22,13)) and not rules.is_open("station",Vector2i(24,13)),
		"The opened leaves keep both posts fixed and free the path to the village stairs")
	check_refresh_pose()
	await screenshot("linear-04-station")
	game.select_era("present")
	require(rules.active_era() == "0716", "The player cannot switch dates manually")
	inspect("go-town")
	require("日期未明" in game.hud.area.text, "Crossing into town does not confirm the date")
	await screenshot("linear-05-town-rain")
	game.change_zone("station")
	drain()
	require(rules.state.zone == "town" and rules.flag("linearReturnBlocked"), "The blocked return path is explained in a story beat")
	var lower_stair: TileMapLayer = game.map.world.get_node("TileLayer_Granite")
	require(lower_stair.get_cell_tile_data(Vector2i(18,6)) != null
		and rules.is_open("town",Vector2i(18,6)) and not rules.is_open("town",Vector2i(16,6)),
		"The new lower stair keeps its walkable flight and solid curb")
	check_stair_tile(Vector2i(18,8),Vector2i(2,6))
	check_stair_tile(Vector2i(18,9),Vector2i(2,7))
	var lower_cobbles: TileMapLayer = game.map.world.get_node("TileLayer_Cobbles")
	require(lower_cobbles.get_cell_tile_data(Vector2i(20,6)) == null,
		"The old off-center cobbles no longer extend beside the flight")
	require(not game.map.world.has_node("TileLayer_Ascent"), "The old stair does not show underneath granite")
	require(game.map.world.has_node("EastRiver") and game.map.water_material.get_shader_parameter("rainy") == true,
		"The wet village uses its own animated creek")
	require(rules.is_open("station", Vector2i(14, 10)) and rules.is_open("town", Vector2i(10, 14))
		and not rules.is_open("town", Vector2i(17, 19)),
		"Departed station classmates and Nagi's original town position no longer leave collisions")
	if "--skip-notice" not in OS.get_cmdline_user_args():
		require(object("go-shrine").is_empty(), "The lower street cannot skip the terraces")
		require(rules.is_open("village-upper",Vector2i(8,3)) and not rules.is_open("village-upper",Vector2i(7,3))
			and not rules.is_open("village-upper",Vector2i(9,3)), "The torii footings leave a central path")
		for action: String in ["go-village-lane","go-village-upper","village-photo","go-village-shrine","village-lookout","village-hall","go-village-upper","go-village-lane","go-town"]:
			inspect(action)
			if action == "go-village-shrine":
				check_stair_tile(Vector2i(14,22),Vector2i(2,4))
		require(rules.state.zone == "town" and rules.active_era()=="0716" and rules.flag("linearWindowSeen"),
			"Both village transitions and the shrine are reversible before the story requires the photo")
		inspect("notice")
		require(rules.flag("linearFestivalNoticeRead") and "07·16" in game.hud.area.text,
			"The festival notice confirms the posted July 16 date")
	for action: String in ["go-town-workshop", "linear-nagi"]:
		inspect(action)
	var workshop_floor: TileMapLayer = game.map.world.get_node("TileLayer_LanternWorkshop")
	require(workshop_floor.get_used_cells().size() == 12*11
		and rules.is_open("town-workshop",Vector2i(6,8)), "The lantern shop retains a clear entrance")
	require("07·16" in game.hud.area.text, "The workshop establishes the festival date even without optional notices")
	require(rules.controlled_actor() == 5 and game.from == StoryRules.RIKU_AT_WORKSHOP
		and "cg-linearWorkshop" in rules.state.seen and object("linear-riku").is_empty(),
		"The workshop scene hands control to Riku")
	await screenshot("linear-06-workshop")
	check_walk("Riku")
	inspect("go-town")
	require(rules.is_open("town", Vector2i(17, 19)) and rules.is_open("town", Vector2i(19, 13))
		and rules.is_open("town", Vector2i(21, 16)) and rules.is_open("town", Vector2i(14, 15)),
		"Splitting up frees all four former town party cells")
	inspect("well")
	require(rules.flag("linearCheckedRope") and not rules.flag("linearFirstRecording"),
		"Checking the broken rope is separate from recording the well")
	inspect("well", false)
	game.handle_back()
	require(not rules.flag("linearFirstRecording"), "Closing the viewfinder does not count as recording")
	inspect("well", false)
	if "--legacy" in OS.get_cmdline_user_args():
		game.hud.close()
		rules.state.flags.linearFirstRecording = true
		check_legacy()
	else:
		press("录制")
		drain()
		require(rules.controlled_actor() == 0 and rules.flag("linearFirstRecording") and not rules.has("wellBucket"),
			"The full well recording cuts to Mio and Saya outside the workshop")
		if "--skip-notice" not in OS.get_cmdline_user_args():
			inspect("well")
		inspect("go-village-lane")
		require(game.map.saya != null and game.from == Vector2i(5,14) and game.facing == 3,
			"Saya follows Mio onto the uphill landing")
		check_follower()
		var lane_floor: TileMapLayer = game.map.world.get_node("TileLayer_LaneGravel")
		require(lane_floor.get_cell_tile_data(Vector2i(13,9)) != null
			and rules.is_open("village-lane",Vector2i(13,9)) and not rules.is_open("village-lane",Vector2i(13,11)),
			"The middle lane keeps its path clear and the rock ledge solid")
		check_stair_tile(Vector2i(5,10),Vector2i(2,4))
		check_stair_tile(Vector2i(5,12),Vector2i(2,0))
		check_stair_tile(Vector2i(20,6),Vector2i(2,7))
		require(rules.is_open("village-lane",Vector2i(10,9)) and not rules.is_open("village-lane",Vector2i(10,10)),
			"The overlook bench can be approached from its north-facing seat")
		inspect("village-rail")
		inspect("go-village-upper")
		await screenshot("linear-07-upper-street")
		var paving: TileMapLayer = game.map.world.get_node("TileLayer_Slate")
		var terrace: TileMapLayer = game.map.world.get_node("TileLayer_Terrace")
		check_stair_tile(Vector2i(13,10),Vector2i(2,4))
		check_stair_tile(Vector2i(8,6),Vector2i(2,7))
		var covered := true
		for y in 17:
			for x in 27:
				var cell := Vector2i(x,y)
				if (paving.get_cell_tile_data(cell) == null) == (terrace.get_cell_tile_data(cell) == null):
					covered = false
		require(covered and paving.tile_set.tile_size == Vector2i(64,64)
			and paving.scale == Vector2(0.5,0.5), "High-resolution slate fits the 32px grid without holes or overlaps")
		require(rules.is_open("village-upper",Vector2i(22,9)) and not rules.is_open("village-upper",Vector2i(23,9))
			and not rules.is_open("village-upper",Vector2i(23,10)),
			"The photo-shop bench has a north-south footprint with the open side facing the street")
		require(game.map.studio_glimpse != null and not game.map.update_studio_glimpse(Vector2(13,14),0.1),
			"The studio glimpse waits until the stair landing is visible")
		if "--skip-notice" not in OS.get_cmdline_user_args():
			require(game.map.update_studio_glimpse(Vector2(13,9),0.35)
				and rules.is_open("village-upper",Vector2i(17,9)) and rules.is_open("village-upper",Vector2i(20,8)),
				"The shrine maiden appears without blocking either spot")
			rules.state.flags.linearStudioGlimpsed = true
			game.map.update_studio_glimpse(Vector2(21,7),1.4)
			require(game.map.studio_glimpse == null, "Approaching the window dispels the glimpse")
			game.save()
		game.show_home()
		press("线性章节试玩")
		press("继续试玩")
		require(rules.state.zone == "village-upper", "Resuming preserves the upper street")
		require((game.map.studio_glimpse == null) == rules.flag("linearStudioGlimpsed"),
			"Reloading remembers whether the glimpse already appeared")
		inspect("village-photo")
		require("日期未明" in game.hud.area.text, "The photograph leaves the date open")
		require(rules.state.zone == "town" and rules.controlled_actor() == 5 and rules.active_era()=="0715"
			and "cg-linearPhoto" in rules.state.seen and "cg-linearCalendar" not in rules.state.seen,
			"The photo shifts the whole village and returns to Riku by the well")
		inspect("well")
		await screenshot("linear-08-dv")
		press("播放")
		press("对照井口")
		await screenshot("linear-08b-comparison")
		check_evidence_comparison()
		drain()
		require(rules.has("wellBucket") and game.linear_preview.step()=="ask_water", "Riku checks his own footage and takes the empty bucket")
		game.show_journal()
		await screenshot("linear-08c-journal")
		press("回看 · 涨水的井 · DV")
		press("返回手记")
		require(game.hud.panel_open and not game.hud.dialog and rules.has("wellBucket"), "Evidence replay returns to the journal without changing progress")
		game.handle_back()
		for action: String in ["go-town-workshop","linear-nagi","go-town"]:
			inspect(action)
		require(game.linear_preview.step()=="river_water" and "07·15" in game.hud.area.text, "Nagi confirms July 15 and sends Riku east")
	if "--skip-notice" not in OS.get_cmdline_user_args():
		inspect("linear-bridge")
		require(rules.flag("linearBridgeChecked") and rules.has("wellBucket"), "The bridge clue leaves the water errand intact")
	require(game.map.world.has_node("EastRiver") and game.map.water_material.get_shader_parameter("rainy") == false
		and rules.is_open("town",Vector2i(33,17)) and not rules.is_open("town",Vector2i(34,17)),
		"The rain-free creek keeps the shallow-water approach open and the channel solid")
	await screenshot("linear-09-town-dry")
	for action: String in ["linear-east-river", "go-town-workshop", "linear-nagi"]:
		inspect(action)
	require(rules.flag("linearComparedWell") and rules.flag("waterDrawn") and not rules.has("waterJar")
		and game.linear_preview.step() == "film",
		"Matching the two views leads to the bucket and the east river supplies the workshop water")
	press("直接赶回井边")
	require(rules.state.zone == "town" and game.from == LinearPreview.FILM_APPROACH and rules.controlled_actor() == 5,
		"Riku chooses the short path to the same well approach")
	inspect("well", false)
	require(not rules.in_fog_hunt(), "Lining up the second recording leaves Riku in control")
	press("录制")
	drain()
	require(rules.in_fog_hunt() and rules.controlled_actor() == 0 and game.from == Vector2i(7, 9)
		and "???" in game.hud.area.text,
		"Riku's second recording ends at the fog cut and Mio takes over")
	await screenshot("linear-10-fog")
	require(not rules.is_open("town", Vector2i(27, 13)) and rules.is_open("town", Vector2i(21, 16)),
		"Fog relocates Aoi's collision to her visible position")
	if failed:
		return
	rules.state.fog_time = 0.04
	game._process(0.08)
	require(rules.state.ending == "fog_consumed", "Fog timeout offers a retry")
	press("重试雾中搜寻")
	require(rules.in_fog_hunt() and rules.fog_time() > 0.0 and rules.state.ending.is_empty(),
		"The retry restores the search checkpoint")
	var touch := "--skip-notice" in OS.get_cmdline_user_args()
	if touch:
		check_touch_search()
	for action: String in ([] if touch else ["town-saya", "town-aoi", "town-soma"]):
		inspect(action)
		if action == "town-saya":
			require(rules.is_open("town", Vector2i(11, 11)), "A rescued companion frees the fog tile")
	require(rules.active_era() == "present" and not rules.in_fog_hunt() and object("nagi").is_empty(),
		"The search ends in the present with Nagi absent")
	var first := "go-town-workshop" if touch else "well"
	var second := "well" if touch else "go-town-workshop"
	inspect(first)
	if touch:
		require(object(first).is_empty(), "The dark shop loses its interaction after the first knock")
	else:
		inspect(first)
	game.show_home()
	press("线性章节试玩")
	press("继续试玩")
	require(rules.controlled_actor()==0 and rules.flag("linearShutterSearched" if touch else "linearWellSearched"),
		"Resuming after one search keeps Mio and remembers the first location")
	inspect(second)
	require(object("go-town-workshop").is_empty() and not game.map.markers.has("workshop-door"),
		"Neither search order leaves a prompt at the closed shop")
	require(rules.controlled_actor() == 8 and rules.state.zone == "town"
		and game.from == (StoryRules.AOI_AT_WELL if touch else StoryRules.AOI_AT_SHUTTER)
		and rules.is_open("town", Vector2i(27, 13)) and not rules.is_open("town", Vector2i(6,10)),
		"The second location hands control to Aoi while Soma guards the shop")
	check_walk("Aoi")
	inspect("well")
	require("cg-linearCharm" in rules.state.seen and "cg-wellDiscovery" not in rules.state.seen,
		"The discovery uses Aoi's own viewpoint")
	require(game.linear_preview.step() == "complete" and rules.flag("linearPendantFound"),
		"Aoi finds Riku's pendant and reaches the end of Chapter 2")
	await screenshot("linear-11-complete")
	press("返回标题")
	require(JSON.stringify(game.profile.data.journey) == classic and JSON.stringify(game.gallery) == endings,
		"The original game's autosave and endings remain independent")
	if not failed:
		quit(0)

func check_refresh_pose() -> void:
	var hero: Sprite2D = game.map.hero
	var anchor := MapView.feet(Vector2(game.from))
	require(hero.texture is AtlasTexture and hero.texture.get_height() * hero.scale.y == MapView.ACTOR_HEIGHT
		and absf(hero.position.y + MapView.ACTOR_HEIGHT - anchor.y) <= 1.0,
		"A map refresh immediately draws one correctly positioned actor frame")

# The automated route skips real-time animation. Settle the map's visual
# transition without advancing the story, movement or fog timer for capture.
func screenshot(name: String) -> void:
	if not capture:
		return
	game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 1.0, 0.0, game.hud.stage_bottom())
	await super.screenshot(name)

func station_gate_sprite(open: bool) -> Sprite2D:
	var gates: Array = rules.layout("station").props.filter(func(p): return p.id == "ticket-gate")
	var gate: Dictionary = gates.front()
	var crop: Array = gate.variant_region if open else gate.region
	var region := Rect2(crop[0],crop[1],crop[2],crop[3])
	for child in game.map.world.get_children():
		if child is Sprite2D and child.texture is AtlasTexture:
			if child.texture.region == region and child.texture.atlas.resource_path.get_file() == str(gate.art)+".png":
				return child
	return null

func check_stair_tile(tile: Vector2i, region: Vector2i) -> void:
	var layer: TileMapLayer = game.map.world.get_node_or_null("TileLayer_Granite")
	if layer == null:
		require(false, "Missing granite layer in " + rules.state.zone)
		return
	var drawn_center: Vector2 = game.map.world.to_local(layer.to_global(layer.map_to_local(tile)))
	var grid_center := (Vector2(tile) + Vector2(0.5,0.5)) * MapView.TILE
	require(layer.get_cell_atlas_coords(tile) == region and drawn_center.is_equal_approx(grid_center)
		and rules.is_open(rules.state.zone,tile), "Stair landing aligns to an open tile in " + rules.state.zone + str(tile))

func check_follower() -> void:
	var map: MapView = game.map
	var frames := {}
	var corner := Vector2(5,9)
	for axis: Vector2i in [Vector2i.UP,Vector2i.UP,Vector2i.UP,Vector2i.UP,Vector2i.UP,Vector2i.RIGHT,Vector2i.RIGHT,Vector2i.LEFT]:
		for tick in 9:
			var previous := map.saya_cell
			game.kbd_axis = axis if tick < 8 else Vector2i.ZERO
			game._process(game.MOVE_TIME / 9.0 + 0.00001)
			frames[map.saya.texture] = true
			if previous.distance_to(map.saya_cell) > 0.15 or (map.saya_cell.x > corner.x and map.saya_cell.y > corner.y + 0.001):
				require(false,"Saya moves continuously through the corner on Mio's actual route")
				return
	for tick in 60:
		game._process(1.0/60.0)
	var resting := map.saya_cell
	var idle := map.saya.texture
	game.refresh()
	game._process(1.0/60.0)
	require(frames.size() >= 5 and resting.is_equal_approx(Vector2(7,9)) and map.saya_cell == resting
		and map.saya.texture == idle, "Saya animates, settles one tile behind after a reversal and keeps her position on refresh")

func check_touch_search() -> void:
	game.hud.set_desktop_mode(false)
	var stick: ThumbStick = game.hud.stick
	for move in 135:
		if not rules.in_fog_hunt() or failed:
			break
		var tile: Vector2i = game.from
		var axis := rules.fog_step(tile)
		if axis == Vector2i.ZERO:
			require(false,"Missing fog guidance")
			return
		if not rules.is_open("town",tile+axis):
			game.facing = StoryRules.DIRECTIONS.find(-axis)
			rules.state.facing = game.facing
			game.update_focus()
			require(rules.is_fog_target(game.focused.get("action","")), "Adjacent companion offers talk even from behind")
			game.hud.action.emit("inspect")
			drain()
			continue
		var tap := InputEventScreenTouch.new()
		tap.position = stick.get_global_transform_with_canvas() * (stick.home()+Vector2(axis)*stick.size.x*0.3)
		tap.pressed = true
		stick._input(tap)
		game._process(.01)
		tap.pressed = false
		stick._input(tap)
		game._process(.16)
		if game.from != tile+axis:
			require(false, "Touch guide hit a blocker at "+str(tile))
			return
	require(not rules.in_fog_hunt() and rules.flag("fogFoundSoma1"), "Simulated touch inputs reach all three companions via the north stairs")
	game.hud.set_desktop_mode(true)

func check_legacy() -> void:
	require(rules.controlled_actor() == 5 and rules.flag("linearFirstRecording") and not rules.has("wellBucket"),
		"Riku records the full well and leaves without a bucket")
	inspect("go-town-workshop", false)
	require(rules.controlled_actor() == 5 and not object("linear-mio").is_empty(),
		"Riku stays in control through the start of the return conversation")
	drain()
	require(rules.controlled_actor() == 0 and game.from == StoryRules.MIO_AT_WORKSHOP
		and object("linear-mio").is_empty() and not rules.is_open("town-workshop", StoryRules.RIKU_AT_WORKSHOP),
		"Mio takes over at her own position while Riku remains in the workshop")
	inspect("linear-riku")
	require(rules.active_era() == "0716", "Talking to Riku cannot trigger the calendar")
	inspect("linear-calendar")
	require("cg-linearCalendar" in rules.state.seen and rules.active_era() == "0715" and rules.controlled_actor() == 0,
		"Mio sees the torn page and keeps the DV after the shift")
	game.handle_back()
	require(not rules.flag("linearRainReplayed"), "Backing out does not count as hearing the recording")
	game.show_home()
	press("线性章节试玩")
	press("继续试玩")
	inspect("linear-calendar")
	press("播放")
	press("再听一次")
	press("放下 DV")
	drain()
	require(rules.flag("linearRainReplayed"), "Mio can resume the playback checkpoint and repeat the recording")
	require(rules.active_era() == "0715" and rules.controlled_actor() == 5 and game.from == StoryRules.RIKU_AT_WORKSHOP,
		"The calendar anchors July 15 and hands control back to Riku")
	inspect("go-town")
	inspect("well")
	check_evidence_comparison()
	drain()

func check_evidence_comparison() -> void:
	require(not rules.flag("linearComparedWell"), "Opening the comparison does not confirm evidence")
	press("水位")
	press("井绳")
	require(not rules.flag("linearComparedWell"), "Two observations do not complete the comparison")
	press("石沿缺口")
	press("确认物证")

func check_walk(name: String) -> void:
	var map: MapView = game.map
	var cell := Vector2(StoryRules.cell(rules.state.player))
	for direction: int in range(4):
		map.update_view(cell, direction, -1.0, rules, 0.1)
		var idle := map.hero.texture
		map.update_view(cell, direction, 0.3, rules, 0.03, 0.3)
		var first_stride := map.hero.texture
		map.update_view(cell, direction, 0.9, rules, 0.07, 0.6)
		var next_stride := map.hero.texture
		map.update_view(cell, direction, -1.0, rules, 0.1)
		require(idle is AtlasTexture and first_stride is AtlasTexture and next_stride is AtlasTexture
			and first_stride != next_stride and first_stride.get_size() == idle.get_size()
			and map.hero.texture == idle and map.lamp.visible == (name == "Aoi"),
			name + " animates at the same size in facing " + str(direction) + " and returns to idle")
