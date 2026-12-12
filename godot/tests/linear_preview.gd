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

	press("章节与存档")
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
	inspect("pro-saya", false)
	while game.hud.dialog:
		game.on_action("inspect")
	require(rules.flag("proTalkedSaya") and "cg-prologueSaya" in rules.state.seen
		and is_instance_valid(game.hud.closeup_picture) and game.hud.closeup_picture.texture.resource_path == "res://content/cg-prologue-saya.png"
		and not rules.flag("proAgreed"), "Saya's first personal dialogue immediately opens her own CG")
	drain()
	inspect("pro-saya", false)
	require(game.active_dialogue[0][0] == "纱夜" and "陆" in game.active_dialogue[0][1]
		and rules.state.seen.count("cg-prologueSaya") == 1,
		"Repeating Saya's interaction returns her repeat line without reopening her CG")
	drain()
	for action: String in ["pro-riku", "pro-soma", "pro-aoi"]:
		inspect(action)
	require(rules.flag("proAgreed") and game.map.actors.is_empty()
		and rules.is_open("prologue-school",Vector2i(8,5)), "Departing classmates leave no invisible obstacles")
	for tile in [Vector2i(5,7),Vector2i(12,5),Vector2i(11,7)]:
		require(rules.is_open("prologue-school",tile),"Former classmate position is walkable: "+str(tile))
	inspect("go-" + StoryRules.MioRoom.ID)
	check_mio_room()
	inspect("go-prologue-train")
	require(game.from == LinearPreview.NightTrain.BOARDING_TILE and game.facing == 2, "Boarding places Mio inside the middle door")
	inspect("go-station-from-train")
	require(rules.state.zone=="prologue-train" and not rules.flag("linearTrainArrived"),
		"The train door stays closed before the group conversation")
	require(game.map.world.has_node("CityPassengers") and game.map.world.get_node("CityPassengers").get_child_count() == 5,
		"Five ordinary riders share the city carriage")
	require(rules.is_open("prologue-train",Vector2i(9,7)) and not rules.is_open("prologue-train",Vector2i(5,7))
		and not rules.is_open("prologue-train",Vector2i(12,7)) and not rules.is_open("prologue-train",Vector2i(11,6))
		and game.map.world.has_node("EndGangway"), "The two facing banks leave a cross-aisle from the boarding sill")
	var old_carriage: Dictionary = rules.state.duplicate(true)
	old_carriage.player = [5,7]
	var restored_carriage := StoryRules.new(rules.maps)
	require(restored_carriage.restore(old_carriage) and StoryRules.cell(restored_carriage.state.player) == Vector2i(5,5),
		"A save in a former aisle now occupied by a bench returns beside it")
	if "--skip-notice" not in OS.get_cmdline_user_args():
		for rider: String in LinearPreview.NightTrain.RIDERS:
			inspect(rider)
		require(not rules.flag("linearTrainFogLine"), "Talking to every commuter including the developer never advances the journey")
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(game.map.world.has_node("CityPassengers") and not object("trn-laptop").is_empty(), "The occupied carriage survives reloading")
	inspect("trn-saya" if "--skip-notice" in OS.get_cmdline_user_args() else "trn-window")
	require(rules.flag("linearTrainFogLine") and not rules.flag("linearTrainArrived") and not game.map.world.has_node("CityPassengers")
		and object("trn-laptop").is_empty(), "The city stop empties the seats and unlocks the playable fog-line phase")
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(not game.map.world.has_node("CityPassengers") and not object("trn-empty-seat").is_empty(), "The empty carriage survives reloading")
	require(rules.is_open("prologue-train",Vector2i(11,6)), "The strap rider leaves a walkable space by the door")
	inspect("trn-empty-seat")
	inspect("trn-window" if "--skip-notice" in OS.get_cmdline_user_args() else "trn-soma")
	require(rules.flag("linearTrainArrived") and "cg-prologueTrain" in rules.state.seen
		and game.score.train_muffled and rules.flag("trnTalkedAoi") and rules.flag("trnTalkedSaya")
		and rules.flag("trnTalkedRiku") and rules.flag("trnTalkedSoma"), "One group conversation or window inspection triggers arrival")
	check_refresh_pose()
	await screenshot("linear-02-train")
	game.show_home()
	press("章节与存档")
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
	var gate_closed := prop_sprite("ticket-gate")
	require(gate_closed != null, "The physical barrier is drawn while the ticket gate is locked")
	var gate_origin := gate_closed.position
	inspect("go-station-office")
	var office := "station-office"
	require(rules.flag("linearOfficeVisited") and game.map.actors.has("linear-saya")
		and not rules.is_open(office, StoryRules.SAYA_AT_CABINET)
		and not path_to(object("old-lantern")).is_empty(), "Saya enters with Mio and leaves room to open the cabinet")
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
	press("章节与存档")
	press("继续试玩")
	require(rules.active_era() == "0716" and rules.state.zone == "station-office",
		"Resuming preserves the ticket resonance even before ignition")
	inspect("old-lantern")
	inspect("go-station")
	require(Vector2i(object("st-saya").x, object("st-saya").y) == Vector2i(7,8)
		and rules.is_open("station", Vector2i(14,10)), "Saya returns at the door and frees her old platform position")
	require(not object("ren").is_empty(), "Ren appears after the resonance")
	require(not rules.is_open("station", Vector2i(20, 10)), "Ren blocks his tile while he is on the platform")
	inspect("ren")
	inspect("st-soma", false)
	require(game.active_dialogue[0][0] == "苍真" and "点着" in game.active_dialogue[0][1],
		"Soma updates his station dialogue after meeting Ren before lighting the lantern")
	drain()
	inspect("go-station-shed")
	inspect("toolbox")
	game.actions.use_item("dryMatches")
	drain()
	inspect("go-station")
	inspect("ren")
	require(rules.flag("ticketPunched"), "Ren punches the ticket after Mio lights the lamp")
	inspect("st-saya", false)
	require(game.active_dialogue[0][0] == "纱夜" and "闸门开了" in game.active_dialogue[0][1],
		"Saya acknowledges the opened station gate")
	drain()
	var gate_open := prop_sprite("ticket-gate", true)
	require(gate_open != null and gate_open.position == gate_origin and rules.is_open("station",Vector2i(23,13))
		and not rules.is_open("station",Vector2i(22,13)) and not rules.is_open("station",Vector2i(24,13)),
		"The opened leaves keep both posts fixed and free the path to the village stairs")
	check_refresh_pose()
	await screenshot("linear-04-station")
	game.select_era("present")
	require(rules.active_era() == "0716", "The player cannot switch dates manually")
	var slope_exit := "go-" + StoryRules.Terraces.SLOPE
	var read_at_exit := "--skip-notice" in OS.get_cmdline_user_args()
	if read_at_exit:
		inspect("date")
		press("退回站台")
	inspect(slope_exit if read_at_exit else "date")
	require(rules.state.zone == "station" and not rules.flag("linearTimetableRead"), "Reading the arrival column leaves the return service unconfirmed")
	press("看明早的发车栏")
	require(rules.flag("linearTimetableRead"), "The player sees the empty departure column and dated festival notice")
	press("把这一栏指给纱夜")
	drain()
	if not read_at_exit:
		inspect("ren", false)
		require(game.active_dialogue.any(func(line: Array): return "检票钳的手停" in line[1]), "Ren hears the question about the blank return service")
		drain()
		inspect(slope_exit)
	require(rules.state.zone == StoryRules.Terraces.SLOPE and game.from == Vector2i(6,2) and rules.flag("linearSlopeWalked")
		and rules.is_open(rules.state.zone, StoryRules.Terraces.SLOPE_FOG), "The unlocked south gate opens onto the lit upper flight")
	require(rules.linear_staged_actors(rules.state.zone).is_empty() and StoryRules.Party.members(rules.state).size() == 5, "Five travel together with only the leader on the road")
	for old in [[19,10,0,20,9,2],[20,14,3,24,8,1],[21,15,0,25,7,2]]:
		var slope_save: Dictionary = rules.state.duplicate(true)
		slope_save.player = [old[0],old[1]]
		slope_save.facing = old[2]
		var restored_slope := StoryRules.new(rules.maps,rules.zone_defs)
		require(restored_slope.restore(slope_save) and restored_slope.state.player == [old[3],old[4]]
			and restored_slope.state.facing == old[5], "Old lower stair positions turn onto the eastbound woodland path")
	inspect("slope-rail",false)
	require(game.active_dialogue[0][0] == "陆" and "这盏灯" in game.active_dialogue[0][1],"Riku recognizes the lamp in person on the first descent")
	drain()
	await screenshot("linear-station-slope-open")
	inspect("go-town")
	require("07·16" in game.hud.area.text, "The date read at the station carries into town")
	require(rules.state.linear_step == "workshop" and rules.controlled_actor() == 0
		and not rules.objective().contains("制灯铺"), "Village arrival leaves the route-finding objective open")
	await screenshot("linear-05-town-rain")
	inspect(slope_exit)
	inspect("go-station")
	require(rules.state.zone == "station" and game.from == Vector2i(23,18), "Before the disappearance the same bend leads back to the gate")
	inspect(slope_exit)
	inspect("go-town")
	require(rules.state.zone == "town" and game.from == Vector2i(3,14), "The lower landing leads to the west street off its exit tile")
	var lower_stair: TileMapLayer = game.map.world.get_node("TileLayer_Granite")
	require(lower_stair.get_cell_tile_data(Vector2i(18,6)) != null
		and rules.is_open("town",Vector2i(18,6)) and not rules.is_open("town",Vector2i(16,6)),
		"The new lower stair keeps its walkable flight and solid curb")
	check_stair_tile(Vector2i(18,8),Vector2i(2,6))
	check_stair_tile(Vector2i(18,9),Vector2i(2,7))
	var bank: TileMapLayer = game.map.world.get_node("TileLayer_SouthBank")
	for y in range(25,30):
		for x in range(13,25):
			var tile := Vector2i(x,y)
			require(bank.get_cell_source_id(tile) == 4
				and bank.get_cell_atlas_coords(tile) == Vector2i(x-4,y-23)
				and rules.is_open("town",tile) == (x > 17 and x < 21)
				and lower_stair.get_cell_source_id(tile) == -1,
				"The south stairs and their retaining walls align to the walking grid at " + str(tile))
	for x in range(17,22):
		require(rules.is_open("town",Vector2i(x,24)), "The north foot of the stairs meets the alley")
	for x in range(19,24):
		require(rules.is_open("town",Vector2i(x,31)), "The upper landing turns east toward the bridge")
	var deck: TileMapLayer = game.map.world.get_node("TileLayer_Structure")
	var foot := MapView.feet(Vector2(19,24))
	var crossing_feet := MapView.feet(Vector2(24,31))
	require(game.map.ground_position(foot) == foot
		and game.map.ground_position(crossing_feet) == crossing_feet - Vector2(0,32)
		and deck.get_cell_atlas_coords(Vector2i(24,30)) == Vector2i(0,1),
		"The alley stays at street level and the projected upper landing meets the bridge deck")
	for tread in range(9):
		var edge := Vector2(624,800+tread*20)
		require(game.map.ground_position(edge).is_equal_approx(edge-Vector2(0,tread*4)),
			"Each southbound tread gains four pixels before the bridge landing")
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
		for action: String in ["go-village-lane","go-village-upper","village-photo","shrine-fog","go-village-lane","go-town"]:
			inspect(action)
			if action == "village-photo":
				require(not rules.flag("linearWindowWiped") and not rules.flag("linearPhotoTouched") and "cg-linearPhoto" not in rules.state.seen, "The first visit reveals only the steps")
				await screenshot("party-window-first-visit")
				press("离开橱窗")
		require(rules.state.zone == "town" and rules.active_era()=="0716" and rules.flag("linearWindowSeen"),
			"The fogged shrine stair leaves the photo window and both downhill exits reachable")
		inspect("notice")
		require(rules.flag("linearFestivalNoticeRead") and "07·16" in game.hud.area.text,
			"The festival notice confirms the posted July 16 date")
	var road := rules.layout("town")
	require(road.height == 36 and road.solids.size() == road.height * road.width and rules.is_open("town",Vector2i(19,29)), "The southern street reaches the west bridge approach")
	for crossing in ["go-river", "go-archive"]:
		inspect(crossing)
		require(rules.state.zone == "town" and not rules.is_open("town",Vector2i(object(crossing).x,object(crossing).y)), "The fog is visible and impassable at "+crossing)
		await screenshot("linear-town-"+crossing)
	require(object("sw-rockslide").is_empty() and object("se-rockslide").is_empty()
		and rules.is_open("town",StoryRules.Terraces.SOUTH_WALL) and rules.is_open("town",Vector2i(23,23)), "The festival approach has neither a rubble gate nor a false rubble prompt before the disaster")
	inspect("go-town-workshop")
	require(rules.state.linear_step == "workshop" and not game.hud.panel_open
		and not rules.flag("linearWorkshopDate"), "Entering the workshop does not automatically start the errand")
	require(not game.map.world.get_node("WorkshopCharger/Handset").visible, "The charging stool starts empty")
	inspect("workbench")
	require(rules.state.linear_step == "workshop" and not rules.flag("linearWorkshopDate")
		and "cg-linearWorkshop" not in rules.state.seen, "Examining the lantern does not substitute for meeting the shopkeeper")
	inspect("go-town")
	require(rules.state.zone == "town" and rules.state.linear_step == "workshop",
		"The party can leave the shop before asking for directions")
	inspect("go-town-workshop")
	inspect("linear-nagi", false)
	require(game.hud.dialog and game.active_dialogue[0][0] == "澪"
		and "cg-linearWorkshop" not in rules.state.seen, "The first meeting starts with Mio greeting a stranger")
	drain()
	require(rules.flag("linearWorkshopKnotReady") and rules.controlled_actor() == 0, "Mio can move and tie the offered guide lantern herself")
	inspect("linear-saya", false)
	require(game.active_dialogue[0][0] == "纱夜" and "红绳" in game.active_dialogue[0][1]
		and "打声招呼" not in game.active_dialogue[0][1],
		"Saya prompts tying the lantern knot instead of greeting Nagi again")
	drain()
	inspect("workbench")
	var workshop_floor: TileMapLayer = game.map.world.get_node("TileLayer_LanternWorkshop")
	require(game.map.world.get_node("WorkshopCharger/Handset").visible and not path_to(object("workshop-socket")).is_empty(),
		"Riku leaves an inspectable handset on the stool on July 16")
	require(workshop_floor.get_used_cells().size() == 12*11
		and rules.is_open("town-workshop",Vector2i(6,8)), "The lantern shop retains a clear entrance")
	require("07·16" in game.hud.area.text, "The workshop establishes the festival date even without optional notices")
	require(rules.controlled_actor() == 5 and game.from == StoryRules.RIKU_AT_WORKSHOP
		and "cg-linearWorkshop" in rules.state.seen and object("linear-riku").is_empty(),
		"The workshop scene hands control to Riku")
	await screenshot("linear-06-workshop")
	inspect("linear-mio", false)
	require("打完水" in game.active_dialogue[0][1] and "拍完" not in game.active_dialogue[0][1],
		"Mio refers to the water errand before Riku decides to film the well")
	drain()
	inspect("linear-saya", false)
	require("路上慢点" in game.active_dialogue[0][1] and not rules.has("wellBucket"),
		"Saya warns about the rain without referring to a bucket Riku has not obtained")
	drain()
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
	game.on_action("bag")
	require(StoryRules.Party.gear(rules.state, 5).has("rikuDV") and "rikuPhone" not in StoryRules.Party.gear(rules.state, 5)
		and StoryRules.Party.gear(rules.state, 8).is_empty(), "Riku carries the DV while his charging phone and Aoi's bag are out of reach")
	press("便携 DV")
	press("对准涨水的井")
	if "--legacy" in OS.get_cmdline_user_args():
		game.hud.close()
		rules.state.flags.linearFirstRecording = true
		check_legacy()
	else:
		press("录制")
		await process_frame
		require(game.active_dialogue.size() == 1 and game.active_dialogue[0][0] == "陆",
			"Riku's private plan is shown before the viewpoint changes")
		game.next_line()
		require(game.active_dialogue.any(func(line: Array): return line[0] == "澪" and "见过他" in line[1])
			and not game.active_dialogue.any(func(line: Array): return "找桶" in line[1]),
			"Mio and Saya search for Riku without knowing his private plan at the well")
		drain()
		require(rules.controlled_actor() == 0 and rules.flag("linearFirstRecording") and not rules.has("wellBucket"),
			"The full well recording cuts to Mio and Saya outside the workshop")
		game.linear_preview.ask_saya()
		require("陆还没回来" in game.active_dialogue[0][1] and "桶" not in game.active_dialogue[0][1],
			"Saya's first search hint uses only the information she has witnessed")
		drain()
		if "--skip-notice" not in OS.get_cmdline_user_args():
			inspect("well")
		inspect("go-village-lane")
		game.linear_preview.ask_saya()
		require("再往上找找" in game.active_dialogue[0][1] and "桶" not in game.active_dialogue[0][1],
			"The lane hint stays valid even when the party has not inspected the broken rope")
		drain()
		require(StoryRules.Party.members(rules.state) == [0,7] and game.map.actors.is_empty() and game.from == Vector2i(5,14) and game.facing == 3,
			"Saya travels with Mio without a follower on the landing")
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
		inspect("shrine-fog")
		require(rules.flag("linearShrineFogHeard") and object("go-village-shrine").is_empty()
			and game.map.world.has_node("ShrineStairMist") and not rules.is_open("village-upper",Vector2i(8,3)),
			"Mio and Saya can call from the visible fog edge but cannot climb through it")
		check_fog_edge(Vector2i(8,4),"shrine-fog")
		await screenshot("linear-shrine-stair-mist")
		var inside_save := rules.state.duplicate(true)
		inside_save.zone = "village-shrine"
		inside_save.player = [14,21]
		var inside_probe := StoryRules.new(rules.maps,rules.zone_defs)
		require(inside_probe.restore(inside_save) and inside_probe.state.zone == "village-upper"
			and inside_probe.is_open("village-upper",StoryRules.cell(inside_probe.state.player)),
			"An old chapter two shrine save resumes safely below the fog")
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
		press("章节与存档")
		press("继续试玩")
		require(rules.state.zone == "village-upper", "Resuming preserves the upper street")
		require((game.map.studio_glimpse == null) == rules.flag("linearStudioGlimpsed"),
			"Reloading remembers whether the glimpse already appeared")
		inspect("village-photo")
		require(not rules.flag("linearWindowWiped") and rules.active_era() == "0716", "Reaching the window while searching does not change the date")
		require(photo_text_entries().is_empty(), "The wet window does not offer the three cleared-photo text entries")
		press("离开橱窗")
		game.on_action("bag")
		press("纱夜")
		await screenshot("party-saya-bag")
		press("炉边的干布")
		press("擦开橱窗的水痕")
		drain()
		require(rules.flag("linearWindowWiped") and not rules.flag("linearPhotoTouched"), "The cloth clears the window before recognition")
		require(photo_text_entries().size() == 3, "Wiping exposes three visible photo text entries without recognizing the roof")
		if failed: return
		press("离开橱窗")
		game.linear_preview.ask_saya()
		require(game.active_dialogue[0][1].contains("玻璃已经擦清") and not rules.flag("linearPhotoTouched"),
			"Saya's hint acknowledges the wiped window without recognizing the photograph for the player")
		drain()
		game.show_home()
		press("章节与存档")
		press("继续试玩")
		inspect("village-photo")
		await check_photo_text_entries()
		if failed: return
		await screenshot("party-window-recognize")
		press("树梢")
		press("石阶")
		require(not rules.flag("linearPhotoTouched") and "cg-linearPhoto" not in rules.state.seen, "Looking at the branches and steps leaves the unpointed photograph open")
		if "--skip-notice" in OS.get_cmdline_user_args():
			await process_frame
			await process_frame
			var spot: Button
			for button: Button in game.hud.body.find_children("*","Button",true,false):
				if button.tooltip_text == "树下":
					spot = button
			require(is_instance_valid(spot) and spot.size.x > 32 and spot.size.y > 32, "The roof has a touch-sized target on the actual picture")
			if failed: return
			for down in [true,false]:
				var event := InputEventScreenTouch.new()
				event.position = spot.get_global_rect().get_center()
				event.pressed = down
				Input.parse_input_event(event.xformed_by(root.get_final_transform()))
				Input.flush_buffered_events()
			await process_frame
		else:
			await process_frame
			for code in [KEY_DOWN,KEY_ENTER]:
				for down in [true,false]:
					var key := InputEventKey.new()
					key.keycode = code
					key.physical_keycode = code
					key.pressed = down
					root.push_input(key,true)
				if code == KEY_DOWN:
					var focus := root.gui_get_focus_owner()
					require(is_instance_valid(focus) and focus.tooltip_text == "树下", "The keyboard moves focus from the branches to the eaves")
		require(is_instance_valid(game.hud.closeup_picture) and not rules.flag("linearPhotoTouched"), "Finding the roof reveals the pointing CG before the rain stops")
		drain()
		require("日期未明" in game.hud.area.text, "The photograph leaves the date open")
		require(rules.state.zone == "town" and rules.controlled_actor() == 5 and rules.active_era()=="0715"
			and "cg-linearPhoto" in rules.state.seen and "cg-linearCalendar" not in rules.state.seen,
			"The photo shifts the whole village and returns to Riku by the well")
		check_dv_reviews()
		if failed: return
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
		inspect("go-town-workshop")
		require(not game.map.world.get_node("WorkshopCharger/Handset").visible and object("workshop-socket").name == "炉边的插座",
			"The same socket is empty on July 15")
		for action: String in ["linear-nagi","go-town"]:
			inspect(action)
		require(game.linear_preview.step()=="river_water" and "07·15" in game.hud.area.text, "Nagi confirms July 15 and sends Riku east")
	if "--skip-notice" not in OS.get_cmdline_user_args():
		inspect("linear-bridge")
		require(rules.flag("linearBridgeChecked") and rules.has("wellBucket"), "The bridge clue leaves the water errand intact")
	require(game.map.world.has_node("EastRiver") and game.map.water_material.get_shader_parameter("rainy") == false
		and rules.is_open("town",Vector2i(33,17)) and not rules.is_open("town",Vector2i(34,17)),
		"The rain-free creek keeps the shallow-water approach open and the channel solid")
	await screenshot("linear-09-town-dry")
	inspect("linear-east-river")
	inspect("go-town-workshop")
	inspect("linear-nagi", false)
	if rules.flag("linearPhotoTouched"):
		for line in game.active_dialogue.size():
			game.next_line()
		require(game.active_dialogue.any(func(line: Array): return line[0] == "陆" and "婆婆" in line[1] and "十五号" in line[1] and "明晚" in line[1]),
			"Riku tells Mio and Saya Nagi's July 15 date at the photo-route reunion")
		require(not game.active_dialogue.any(func(line: Array): return line[0] in ["葵", "苍真"]),
			"Aoi and Soma are not present to hear Riku's first date report")
		require(game.active_dialogue.any(func(line: Array): return line[0] == "澪" and "记岔" in line[1])
			and game.active_dialogue.any(func(line: Array): return line[0] == "陆" and "同一个位置" in line[1] and "一块儿看" in line[1]),
			"Mio questions the reported date and Riku proposes a matching recording for the whole group")
		if failed: return
	require(game.active_dialogue.any(func(line: Array): return "桥头喊" in line[1]) == rules.flag("linearBridgeChecked"),
		"Riku asks about the unanswered call only if he visited the bridge")
	drain()
	require(rules.flag("linearComparedWell") and rules.flag("waterDrawn") and not rules.has("waterJar")
		and game.linear_preview.step() == "film",
		"Matching the two views leads to the bucket and the east river supplies the workshop water")
	press("直接赶回井边")
	require(rules.state.zone == "town" and game.from == LinearPreview.FILM_APPROACH and rules.controlled_actor() == 5,
		"Riku chooses the short path to the same well approach")
	if rules.flag("linearPhotoTouched"):
		inspect("linear-mio", false)
		require(game.active_dialogue[0][0] == "澪" and "举着灯" in game.active_dialogue[0][1]
			and rules.linear_staged_actors("town")["linear-mio"] == StoryRules.MIO_AT_FILM_CORNER and game.map.lamp.visible,
			"Mio marks the corner with her lantern during the second recording")
		drain()
		inspect("linear-saya", false)
		require(game.active_dialogue[0][0] == "纱夜" and "看着铺门" in game.active_dialogue[0][1],
			"Saya stays outside the workshop to meet the others")
		drain()
		inspect("go-town-workshop")
	else:
		inspect("go-town-workshop")
		inspect("linear-mio", false)
		require(game.active_dialogue[0][0] == "澪" and "绝不走开" in game.active_dialogue[0][1],
			"Mio speaks her reunion promise in legacy film stage")
		drain()
		inspect("linear-saya", false)
		require(game.active_dialogue[0][0] == "纱夜" and "不许再去别的地方" in game.active_dialogue[0][1],
			"Saya cautions Riku in legacy film stage")
		drain()
	inspect("linear-nagi", false)
	require(game.active_dialogue[0][0] == "凪婆婆" and "明晚才用得着那水呢" in game.active_dialogue[0][1]
		and not game.dialogue_has_choices(game.active_dialogue[0]),
		"Talking to Nagi during film stage stays in character without reopening the shortcut menu")
	drain()
	inspect("go-town")
	inspect("well", false)
	require(not rules.in_fog_hunt(), "Lining up the second recording leaves Riku in control")
	press("录制")
	drain()
	var fog_start := StoryRules.MIO_AT_FILM_CORNER if rules.flag("linearPhotoTouched") else Vector2i(7,9)
	require(rules.in_fog_hunt() and rules.controlled_actor() == 0 and game.from == fog_start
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
		inspect(action, false)
		finish_fog_greeting()
		if action == "town-saya":
			require(rules.is_open("town", Vector2i(11, 11)), "A rescued companion frees the fog tile")
	if failed: return
	require(rules.active_era() == "present" and not rules.in_fog_hunt() and object("nagi").is_empty(),
		"The search ends in the present with Nagi absent")
	if not touch and "--legacy" not in OS.get_cmdline_user_args():
		check_search_orders()
	var first := "go-town-workshop" if touch else "well"
	var second := "well" if touch else "go-town-workshop"
	inspect(first)
	if touch:
		require(object(first).is_empty(), "The dark shop loses its interaction after the first knock")
	else:
		inspect(first)
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(rules.controlled_actor()==0 and rules.flag("linearShutterSearched" if touch else "linearWellSearched"),
		"Resuming after one search keeps Mio and remembers the first location")
	inspect(slope_exit)
	require(rules.linear_staged_actors(rules.state.zone).is_empty() and StoryRules.Party.members(rules.state) == [0,7,8,6],"The three remaining companions join Mio at the fog")
	inspect("slope-fog")
	require(game.map.world.has_node("StationSlopeMist") and rules.flag("linearSlopeSearched")
		and not rules.is_open(rules.state.zone,StoryRules.Terraces.SLOPE_FOG),"The return is cut at the familiar lamp")
	check_fog_edge(Vector2i(6,6),"slope-fog")
	await screenshot("linear-station-slope-mist")
	game.linear_preview.place_player(Vector2i(25,8),2)
	hold_direction(Vector2i.RIGHT,2)
	require(rules.state.zone == "town" and game.from == Vector2i(3,14), "Walking east out of the forest returns to the west street")
	inspect(second)
	require(object("go-town-workshop").is_empty() and not game.map.markers.has("workshop-door"),
		"Neither search order leaves a prompt at the closed shop")
	require(rules.controlled_actor() == 0 and rules.state.zone == "town"
		and game.from == (StoryRules.MIO_AT_WELL if touch else StoryRules.MIO_AT_SHUTTER)
		and not object("linear-aoi").is_empty() and object("linear-mio").is_empty()
		and rules.is_open("town", Vector2i(27, 13)) and not rules.is_open("town", Vector2i(6,10)),
		"Mio stays in control after both searches while Aoi waits at the well and Soma guards the shop")
	check_walk("Mio")
	inspect("well")
	require("cg-linearCharm" in rules.state.seen and "cg-wellDiscovery" not in rules.state.seen,
		"Aoi recognizes the pendant in the CG while Mio remains the player")
	require(game.linear_preview.step() == "complete" and rules.flag("linearPendantFound") and rules.controlled_actor() == 0,
		"Mio stays in control through the end of Chapter 2")
	await screenshot("linear-11-complete")
	press("返回标题")
	press("章节与存档")
	press("继续试玩")
	require(game.linear_preview.step() == "complete" and not rules.flag("linearCraneMemory"), "Existing Chapter 2 checkpoint can enter the interlude without replaying discovery")
	var before_memory := JSON.stringify(rules.state.memories)
	var before_eras := JSON.stringify(rules.available_eras())
	press("进入间章")
	require(game.linear_preview.step() == "interlude" and game.hud.dialog and game.map.crane_twins.size() == 2
		and game.from == StoryRules.MIO_AT_EAVES and not game.map.hero.visible,
		"The interlude goes straight to the two children on the map")
	while game.hud.dialog and not is_instance_valid(game.hud.closeup_picture):
		game.on_action("inspect")
	require(is_instance_valid(game.hud.closeup_picture)
		and game.hud.closeup_picture.texture.resource_path == "res://content/cg-crane-wish-start.png", "The girls lead into the folding still")
	game.hud.finish_typing()
	game.on_action("inspect")
	require(game.hud.closeup_picture.texture.resource_path == "res://content/cg-crane-wish.png"
		and not rules.flag("linearCraneMemory"), "Raising the crane changes to the second still")
	drain()
	require(game.linear_preview.step() == "interlude_search" and rules.controlled_actor() == 0
		and game.from == StoryRules.MIO_AT_EAVES and game.map.crane_twins.is_empty() and game.map.hero.visible
		and rules.flag("linearCraneMemory") and rules.flag("linearInterludeHeardSaya") and StoryRules.Party.members(rules.state) == [0,7] and not game.map.actors.has("linear-saya")
		and rules.state.seen.count("cg-crane") == 1 and rules.active_era() == "present"
		and JSON.stringify(rules.available_eras()) == before_eras and JSON.stringify(rules.state.memories) == before_memory,
		"Mio wakes under the same eave and Saya sends her to find Aoi without changing physical dates")
	var legacy := rules.state.duplicate(true)
	legacy.linear_step = "interlude_complete"
	legacy.flags.erase("linearInterludeHeardSaya")
	var candidate := StoryRules.new(rules.maps, rules.zone_defs)
	require(candidate.restore(legacy) and candidate.state.linear_step == "interlude_search"
		and StoryRules.cell(candidate.state.player) == StoryRules.MIO_AT_EAVES and not candidate.flag("linearInterludeHeardSaya"),
		"An old finished interlude resumes at Saya's call")
	game.linear_preview.start_chapter3()
	require("cg-linearAoiPromise" not in rules.state.seen and not object("linear-aoi").is_empty()
		and path_to(object("linear-aoi")).size() > 4, "The opening CG waits for an actual walk to Aoi")
	game.show_journal()
	var interlude_checkpoint := JSON.stringify(rules.state)
	press("回看 · 纸鹤的愿望")
	press("返回手记")
	game.handle_back()
	require(JSON.stringify(rules.state) == interlude_checkpoint, "Reviewing the crane keeps the search checkpoint")
	await screenshot("linear-12-interlude")
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(game.linear_preview.step() == "interlude_search" and not game.hud.panel_open, "Returning to the game resumes the search")
	inspect("linear-aoi", false)
	while game.hud.dialog:
		game.on_action("inspect")
	require(is_instance_valid(game.hud.closeup_picture)
		and game.hud.closeup_picture.texture.resource_path == "res://content/cg-linear-aoi-last-promise.png" and "cg-linearAoiPromise" not in rules.state.seen,
		"Finding Aoi in person opens her Chapter 3 CG")
	drain()
	require(game.linear_preview.step() == "ch3_route" and rules.controlled_actor() == 8 and rules.flag("linearCh3Intro"), "Aoi takes control for the alley investigation")
	inspect("linear-soma", false)
	require(game.active_dialogue[0][0] == "苍真" and "小巷" in game.active_dialogue[0][1],
		"Soma introduces the western alley during ch3_route")
	drain()
	game.on_action("bag")
	require(StoryRules.Party.gear(rules.state, 5).is_empty() and StoryRules.Party.gear(rules.state, 8).has("aoiPhone"), "Aoi can use her own camera, but not Riku's DV")
	press("葵的手机")
	press("返回背包")
	game.hud.close()
	inspect("ch3-south-west")
	require(game.linear_preview.step() == "ch3_ascent" and rules.flag("linearCh3BlockedSeen"), "Present-day blocked lane recorded")
	inspect("ch3-south-west", false)
	require(game.active_dialogue[0][0] == "苍真" and "青苔" in game.active_dialogue[0][1],
		"Soma comments on the mossy stones in lower town before climbing")
	drain()
	inspect("go-village-lane")
	check_ch3_actors()
	require(rules.linear_staged_actors(rules.state.zone).is_empty(), "Aoi leads on the middle lane")
	inspect("village-eaves", false)
	require(game.active_dialogue[0][0] == "澪" and "风铃" in game.active_dialogue[0][1],
		"Mio notes the still wind chime on the ascent through village-lane")
	drain()
	inspect("go-village-upper")
	check_ch3_actors()
	inspect("village-photo", false)
	var recalls_photo: bool = "雨声就断了" in game.active_dialogue[0][1]
	require(game.active_dialogue[0][0] == "澪" and recalls_photo == rules.flag("linearPhotoTouched"),
		"Mio only recalls the photograph and stopped rain on the route that saw them")
	drain()
	inspect("village-view", false)
	require(game.active_dialogue[0][0] == "苍真" and "参道" in game.active_dialogue[0][1],
		"Soma points out the shrine approach on village-upper")
	drain()
	inspect("go-village-shrine")
	require(rules.state.zone == "village-shrine" and rules.active_era() == "present", "The party climbs all three northern maps")
	check_ch3_actors()
	inspect("linear-saya", false)
	require(game.active_dialogue[0][0] == "纱夜" and "殿门" in game.active_dialogue[0][1],
		"Saya notices the closed hall at the shrine on ascent")
	drain()
	inspect("ch3-ema")
	require(game.linear_preview.step() == "ch3_confirm" and rules.active_era() == "0716" and not rules.flag("linearCh3DateConfirmed") and object("linear-miko").is_empty(), "Date stays unconfirmed until inspecting the tablet")
	inspect("linear-soma", false)
	require(game.active_dialogue[0][0] == "苍真" and game.active_dialogue[0].size() > 2 and game.active_dialogue[0][2] == "startled" and "变暖" in game.active_dialogue[0][1],
		"Soma reacts startled to the sudden warm wind during ch3_confirm")
	drain()
	inspect("ch3-ema")
	require(game.linear_preview.step() == "ch3_court" and rules.flag("linearCh3DateConfirmed"), "Dating the tablet unlocks the courtyard inquiry")
	var old_ch3 := "--legacy" in OS.get_cmdline_user_args()
	if old_ch3:
		# The previous release saved the party downstairs after sharing the recording.
		rules.state.linear_step = "ch3_south"
		rules.state.era = "0715"
		rules.state.flags.erase("linearCh3Festival")
		rules.state.zone = "town"
		rules.state.player = [15,23]
		rules.state.flags.linearCh3WarningRecorded = true
		rules.state.flags.linearCh3WarningShared = true
		game.save()
		game.show_home()
		press("章节与存档")
		press("继续试玩")
		require(rules.state.zone == "village-shrine" and game.linear_preview.step() == "ch3_court" and rules.active_era() == "0716" and not rules.flag("linearCh3WellWitness") and rules.flag("linearCh3WarningShared"), "An old shared recording survives migration to the expanded shrine investigation")
	inspect("village-hall")
	require(object("go-shrine-hall").is_empty() and object("linear-miko").is_empty(), "The hall and encounter wait for the courtyard clues")
	inspect("ch3-hokora")
	inspect("linear-soma", false)
	require(game.active_dialogue[0][0] == "苍真" and "先月后山" in game.active_dialogue[0][1],
		"Soma updates courtyard guidance after checking the hokora")
	drain()
	inspect("village-basin")
	inspect("linear-saya", false)
	require(game.active_dialogue[0][0] == "纱夜" and "谁也别留在外头" in game.active_dialogue[0][1],
		"Saya urges everyone to enter together once both courtyard clues match")
	drain()
	inspect("village-hall")
	inspect("go-shrine-hall")
	require(rules.state.zone == "shrine-hall" and game.linear_preview.step() == "ch3_hall"
		and game.from == Vector2i(8,9) and rules.front_cell() == Vector2i(8,8), "Aoi enters facing the shrine mirror")
	var hall := game.map.world.get_node_or_null("TileLayer_ShrineHall") as TileMapLayer
	require(hall != null and hall.tile_set.tile_size == Vector2i(64,64) and hall.scale == Vector2.ONE * 0.5
		and hall.get_used_cells().size() == 16 * 11 and hall.get_cell_atlas_coords(Vector2i(8,10)) == Vector2i(8,10),
		"The painted hall covers all 176 cells including the south threshold")
	for pair in [["sh-altar", "sh-altar"], ["sh-desk", "sh-scrolls"], ["sh-miko", "sh-miko-stand"]]:
		var furniture := prop_sprite(pair[0])
		var clue := object(pair[1])
		var focus := Vector2(clue.focusAt[0], clue.focusAt[1])
		require(furniture != null and furniture.scale == Vector2.ONE * 0.5
			and furniture.get_rect().has_point(furniture.to_local(game.map.world.to_global(focus))),
			"The hall interaction points at its painted furniture: " + str(pair[1]))
	await screenshot("linear-13-shrine-hall")
	check_ch3_actors()
	inspect("sh-altar")
	var sash_first := "--skip-notice" in OS.get_cmdline_user_args()
	inspect("sh-miko-stand" if sash_first else "sh-scrolls")
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(rules.state.zone == "shrine-hall" and rules.flag("linearCh3Scroll") == (not sash_first)
		and rules.flag("linearCh3Sash") == sash_first, "Either first hall clue survives reloading")
	inspect("go-village-shrine")
	inspect("go-shrine-hall")
	inspect("linear-soma", false)
	var missing_clue: String = "古卷" if sash_first else "小签"
	var found_clue: String = "小签" if sash_first else "古卷"
	require(game.active_dialogue[0][0] == "苍真" and missing_clue in game.active_dialogue[0][1]
		and found_clue not in game.active_dialogue[0][1], "Soma points only to the unread hall clue")
	drain()
	inspect("sh-scrolls" if sash_first else "sh-miko-stand")
	inspect("sh-altar", false)
	var sigils := {"月": "moon", "山": "mountain", "川": "river", "舟": "boat"}
	for key: Button in game.hud.body.find_children("*", "Button", true, false):
		if sigils.has(key.text) and key.icon != null and key.icon.resource_path == "res://content/investigation/ch3-sigil-" + sigils[key.text] + ".png":
			sigils.erase(key.text)
	require(sigils.is_empty(), "The ritual uses all four wooden stamp illustrations")
	for symbol in ["舟","月","山","川","按下灯印"]:
		press(symbol)
	require(not rules.flag("linearCh3RiteSolved") and prop_sprite("sh-altar") != null, "An incorrect order keeps the drawer closed for a retry")
	require(rules.state.get("ch3_lamp_order", []) == ["boat","moon","mountain","river"]
		and game.hud.body.find_children("*", "Label", true, false).any(func(label: Label): return "川后面得留一个灯座" in label.text),
		"An incorrect order preserves the arrangement and names the conflicting position")
	press("全部取下")
	press("月")
	game.hud.close()
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	inspect("sh-altar", false)
	require(rules.state.get("ch3_lamp_order", []) == ["moon"], "A partly placed stamp survives closing and loading the game")
	for symbol in ["撤回一枚","月","山","川","舟","按下灯印"]:
		press(symbol)
	drain()
	require(rules.flag("linearCh3RiteSolved") and "shrine" not in rules.state.solved, "The register gives a receipt independently of the classic shrine key")
	require(prop_sprite("sh-altar", true) != null and prop_sprite("sh-altar") == null,
		"Seating the four stamps opens the drawer on the altar")
	await screenshot("linear-13b-shrine-drawer")
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(prop_sprite("sh-altar", true) != null, "Resuming the hall preserves the open drawer")
	inspect("go-village-shrine")
	if old_ch3:
		require(object("linear-miko").is_empty(), "A legacy party that already shared the recording skips both repeated encounters")
	else:
		require(game.linear_preview.step() == "ch3_warning" and not object("linear-miko").is_empty(), "The warning figure appears outside after the rite")
		check_ch3_actors()
		var apparition := Vector2i(object("linear-miko").x,object("linear-miko").y)
		for id in ["linear-mio","linear-saya","linear-soma"]:
			require(apparition.distance_to(Vector2i(object(id).x,object(id).y)) >= 7.0, "Each companion is across the courtyard while Aoi records")
		inspect("linear-miko")
		press("录制")
		drain()
		require(game.linear_preview.step() == "ch3_share" and rules.flag("linearCh3WarningRecorded") and not rules.flag("linearCh3WarningShared"), "Local warning recorded before sharing")
		inspect("go-shrine-hall")
		require(rules.state.zone == "shrine-hall" and object("linear-soma").is_empty()
			and not rules.is_open("shrine-hall", Vector2i(6,6)) and rules.is_open("shrine-hall", Vector2i(3,7)),
			"On returning to the hall, Mio is there and Soma leaves no invisible obstacle")
		inspect("linear-mio", false)
		require(game.active_dialogue[0][0] == "澪" and "殿外" in game.active_dialogue[0][1]
			and not rules.flag("linearCh3WarningShared"), "Mio directs Aoi back to the courtyard before the warning is shared")
		drain()
		inspect("go-village-shrine")
		require(not object("linear-soma").is_empty(), "Soma is available in the courtyard to watch the recording")
		inspect("linear-soma")
	require(game.linear_preview.step() == "ch3_shop" and rules.flag("linearCh3WarningShared"), "All companions hear the warning before descending")
	inspect("go-village-upper")
	inspect("go-village-lane")
	require(rules.flag("linearCh3DescentTalked") and game.from == Vector2i(20,7)
		and not game.map.actors.has("linear-mio"),
		"The party regroups after Mio steadies Aoi on the stairs")
	inspect("village-eaves", false)
	require(game.active_dialogue[0][0] == "纱夜" and "东南小铺" in game.active_dialogue[0][1],
		"Saya expresses unease about the south shop while descending village-lane")
	drain()
	inspect("go-town")
	require(rules.state.zone == "town" and rules.active_era() == "0716" and rules.controlled_actor() == 8, "The party returns by the same route")
	check_ch3_actors()
	inspect("ch3-south-west")
	require(game.linear_preview.step() == "ch3_shop" and not rules.flag("linearCh3AoiMissing"), "Visiting the alley early cannot trigger the incident")
	if old_ch3:
		require(not rules.flag("linearCh3DeliveryMatched"), "Aoi can go straight to the well before visiting either shop")
	else: check_south_shop()
	if not touch:
		inspect("go-town-workshop")
		inspect("linear-nagi")
		require(rules.flag("linearCh3WorkshopVisited") and rules.workshop_phone_charging(), "Nagi has returned from collecting the festival lamps; Riku's phone is still charging")
		inspect("workshop-socket")
		inspect("go-town")
	if old_ch3:
		inspect("well", false)
	else:
		require(not path_to(object("well")).is_empty(), "Aoi can reach the well with her phone")
		game.linear_preview.place_player(Vector2i(14,19), 2)
		game.update_focus()
		game.on_action("bag")
		press("葵的手机")
		press("打开手电照井壁")
	require(rules.state.linear_step == "ch3_well" and rules.controlled_actor() == 8 and game.map.lamp.visible
		and game.map.actors.has("linear-mio") and game.map.actors.has("linear-saya") and game.map.actors.has("linear-soma"),
		"Mio lights the lip, Saya can call the workshop and Soma reaches Aoi from the opposite side")
	if touch:
		game.show_home()
		press("章节与存档")
		press("继续试玩")
		require(rules.state.linear_step == "ch3_well" and game.hud.dialog and not rules.flag("linearCh3WellWitness"), "Closing at the well replays the observation before recording it")
	require(game.active_dialogue.any(func(line: Array): return "腐败的气味" in line[1])
		and game.active_dialogue.any(func(line: Array): return "没看见脸" in line[1]), "The well gives indirect evidence without identifying the person")
	game.next_line()
	game.hud.finish_typing()
	await screenshot("party-festival-well")
	while game.hud.dialog and game.dialogue_at < 9:
		game.next_line()
	var coil: Line2D = game.map.world.get_node("RescueRope")
	require(coil.visible and game.map.cam_override_active and game.map.actors["linear-nagi"].anchor == MapView.feet(Vector2(14,18))
		and game.map.actors["linear-mio"].anchor == MapView.feet(Vector2(16,18)),
		"Nagi reaches the well while Mio makes room for the rescue rope")
	await screenshot("party-festival-rescue")
	drain()
	require(rules.state.linear_step == "ch3_find_aoi" and rules.flag("linearCh3WellWitness")
		and StoryRules.Party.members(rules.state) == [0,7,6] and not StoryRules.Party.missing(rules.state,8)
		and StoryRules.Party.gear(rules.state,8).is_empty(), "Aoi takes her phone when she leaves the well; the others look for her")
	for actor: String in ["linear-soma","linear-saya"]:
		var search_line: Array = LinearPreview.Chapter3.companion_line(rules, actor)
		require("沿街找" in search_line[1] and "旧校" not in search_line[1],
			"The companion searches the street for Aoi before suggesting later destinations: " + actor)
	game.show_save_menu()
	await screenshot("party-save-portraits")
	press("回到游戏")
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(rules.state.linear_step == "ch3_find_aoi" and rules.active_era() == "0716", "Reload preserves the real search for Aoi")
	inspect("linear-nagi")
	require(object("linear-aoi").get("seated",false) and rules.linear_staged_actors("town")["linear-aoi"] == StoryRules.AOI_AT_LANE_EAVES
		and rules.is_open("town",StoryRules.Terraces.SOUTH_WALL) and not path_to(object("linear-aoi")).is_empty(),"Aoi is seated in a reachable street-side corner")
	inspect("linear-aoi",false)
	game.hud.finish_typing()
	await screenshot("party-aoi-at-eaves")
	while game.hud.dialog: game.on_action("inspect")
	require(is_instance_valid(game.hud.closeup_picture) and game.hud.closeup_picture.texture.resource_path == "res://content/cg-linear-aoi-promise.png"
		and "cg-linearAoiLastPromise" in rules.state.seen, "The downcast CG is saved for the reunion after the well")
	await screenshot("party-aoi-quiet")
	drain()
	require(rules.state.linear_step == "ch3_reunited" and rules.flag("linearCh3FoundAoi") and "aoiPhone" in StoryRules.Party.gear(rules.state,8),
		"Aoi rejoins after her attempt to return to July 15 fails")
	check_south_corner()
	await screenshot("party-south-reunited")
	var on_street := rules.linear_staged_actors("town")
	require(on_street["linear-mio"] == StoryRules.MIO_AT_WALL and rules.is_open("town", StoryRules.AOI_AT_WALL),
		"Aoi's camera mark stays open directly beside Mio on the street side")
	inspect("ch3-south-west",false)
	game.hud.close()
	game.on_action("bag")
	press("葵的手机")
	press("拍摄巷口")
	drain()
	require(game.hud.panel_open and not rules.flag("linearCh3OpenSeen"), "The two dated street photographs require an explicit comparison")
	press("对照旧照与眼前的石墙")
	press("确认同一处墙角")
	drain()
	require(game.linear_preview.step() == "ch3_search" and rules.active_era() == "present" and rules.controlled_actor() == 0 and rules.flag("linearCh3AoiMissing") and rules.flag("linearCh3Aftermath"), "Aoi disappears and Mio resumes control without a second fog hunt")
	require(StoryRules.Party.gear(rules.state,8).is_empty(), "The lost phone cannot be used from another bag")
	require(game.from == on_street["linear-mio"] and rules.is_open("town", StoryRules.AOI_AT_WALL)
		and rules.linear_staged_actors("town")["linear-saya"] == on_street["linear-saya"]
		and rules.linear_staged_actors("town")["linear-soma"] == on_street["linear-soma"],
		"Only Aoi's spot empties across the cut; the three witnesses keep their positions")
	inspect("linear-soma", false)
	require(game.active_dialogue[0][0] == "苍真" and "别硬抬石块" in game.active_dialogue[0][1]
		and "急着下结论" not in game.active_dialogue[0][1],
		"Soma reacts to Aoi's disappearance instead of repeating his static ch3_route line")
	drain()
	inspect("linear-saya", false)
	require(game.active_dialogue[0][0] == "纱夜" and game.active_dialogue[0].size() > 2 and game.active_dialogue[0][2] == "startled",
		"Saya reacts startled right after Aoi disappears at the rockslide")
	drain()
	check_south_corner()
	inspect("ch3-south-west")
	require(game.linear_preview.step() == "ch3_complete" and rules.flag("linearCh3EvidenceFound") and not rules.flag("aoiMissing") and not rules.flag("aoiFound"), "Chapter 3 ends without classic story flags")
	press("回看手记")
	var ch3_checkpoint := JSON.stringify(rules.state)
	press("回看 · 红白身影的警告")
	press("返回手记")
	press("返回章末")
	require(JSON.stringify(rules.state) == ch3_checkpoint, "Warning replay remains read-only")
	press("返回标题")
	press("章节与存档")
	press("继续试玩")
	require(game.linear_preview.step() == "ch3_complete" and game.hud.panel_open, "Chapter 3 end card resumes directly")
	press("进入间章 · 隔窗两声")
	drain()
	require(game.linear_preview.step() == "ch3_interlude" and rules.state.zone == "town" and rules.active_era() == "present"
		and game.hud.closeup_picture.texture == LinearPreview.Interlude.WINDOW, "The twin memory opens over the present-day street")
	if "--skip-notice" in OS.get_cmdline_user_args():
		press("贴近窗听一听")
		drain()
		require(not rules.flag("linearCh3WindowAnswered"), "Listening leaves the knock for the player")
	press("回敲两下")
	game.show_home()
	press("章节与存档")
	require(game.hud.body.find_children("*", "Label", true, false).any(func(l): return l.text == "东檐民居 · 童年")
		and game.hud.body.find_children("*", "TextureRect", true, false).is_empty(),
		"The childhood checkpoint identifies the twins' window without a present-day party")
	press("继续试玩")
	require(game.hud.dialog and rules.flag("linearCh3WindowAnswered") and "窗里的影子" in game.active_dialogue[0][1],
		"A save after the knock resumes at the elder sister's reply")
	for line in game.active_dialogue.size():
		game.next_line()
	game.show_home()
	press("章节与存档")
	var lane_portraits := ["澪 · 领队", "纱夜 · 同行", "苍真 · 同行", "陆 · 失踪", "葵 · 失踪"]
	require(game.hud.body.find_children("*", "Label", true, false).any(func(l): return l.text == "南巷 · 存档时的队伍")
		and game.hud.body.find_children("*", "TextureRect", true, false).map(func(face): return face.tooltip_text) == lane_portraits,
		"The lane save card shows the three witnesses and the two missing friends")
	press("继续试玩")
	require(rules.flag("linearCh3WindowMemory") and "南巷" in game.active_dialogue[0][1] and rules.controlled_actor() == 0,
		"The return checkpoint keeps Mio in the lane with Saya and Soma")
	require(StoryRules.Party.members(rules.state) == [0,7,6]
		and game.hud.party_strip.find_children("*", "TextureRect", true, false).map(func(face): return face.tooltip_text) == lane_portraits,
		"Continuing the real-world reply restores the same roster to the HUD")
	drain()
	press("回看手记")
	var interlude_end := JSON.stringify(rules.state)
	press("回看 · 隔窗两声")
	drain()
	press("回敲两下")
	drain()
	press("返回章末")
	require(JSON.stringify(rules.state) == interlude_end, "Reviewing the twins replays the scene without changing progression")
	press("重玩第三章")
	press("返回章末")
	require(game.linear_preview.step() == "ch3_complete", "Canceling a chapter replay preserves completion")
	press("重玩第三章")
	press("开始重玩")
	drain()
	require(game.linear_preview.step() == "ch3_route" and rules.flag("linearPendantFound") and rules.flag("linearCraneMemory") and not rules.flag("linearCh3AoiMissing")
		and not rules.flag("linearCh3WindowMemory") and not rules.flag("linearCh3WindowAnswered"), "Chapter replay resets the second twin memory and retains the first")
	game.show_home()
	require(JSON.stringify(game.profile.data.journey) == classic and JSON.stringify(game.gallery) == endings,
		"The original game's autosave and endings remain independent")
	if not failed:
		quit(0)

func check_south_shop() -> void:
	inspect("go-town-se-shop")
	check_ch3_actors()
	inspect("linear-soma", false)
	var shop_hint: String = game.active_dialogue[0][1]
	require("柜台" in shop_hint and "半月" not in shop_hint and "针孔" not in shop_hint,
		"Soma directs Aoi to the counter before the physical clues are found")
	drain()
	inspect("asumi", false)
	require(game.active_dialogue[0][0] == "阿澄" and "今夜才放完" in game.active_dialogue[0][1],
		"Asumi greets the group before the shop clues are inspected")
	drain()
	inspect("shopMemo")
	game.hud.close()
	inspect("se-window-dishes")
	inspect("linear-mio", false)
	require(game.active_dialogue[0][0] == "澪" and "纸架" in game.active_dialogue[0][1],
		"Mio points toward the paper rack after inspecting the window pinholes")
	drain()
	inspect("se-lantern-rack")
	inspect("asumi", false)
	require(game.active_dialogue[0][0] == "阿澄" and "柜台" in game.active_dialogue[0][1],
		"Asumi updates her line once both paper mark and pinholes are inspected")
	drain()
	inspect("go-town")
	inspect("go-town-se-shop")
	inspect("shopMemo", false)
	var receipt_art := func(picture: TextureRect) -> bool:
		return picture.texture != null and picture.texture.resource_path == "res://content/investigation/ch3-shop-slip-stub.png"
	require(game.hud.body.find_children("*", "TextureRect", true, false).any(receipt_art), "The counter shows the illustrated receipt")
	var counter_copy: Array = game.hud.body.find_children("*", "Label", true, false)
	require(not counter_copy.any(func(label: Label): return "半月" in label.text or "细针" in label.text), "The counter lets Aoi make her own first comparison")
	if "--skip-notice" in OS.get_cmdline_user_args():
		press("问问纱夜")
		require(not rules.flag("linearCh3DeliveryMatched") and game.hud.body.find_children("*", "Label", true, false).any(func(label: Label): return "两个针眼" in label.text),
			"Asking Saya provides a hint and leaves the receipt unsolved")
	press("满月纹 · 双孔")
	require(not rules.flag("linearCh3DeliveryMatched"), "A wrong watermark does not match the shop slip")
	press("半月纹 · 双孔")
	drain()
	require(rules.flag("linearCh3DeliveryMatched") and not rules.flag("linearCh3AoiMissing"), "Matching the receipt points to the street-side corner")
	inspect("linear-mio", false)
	require(game.active_dialogue[0][0] == "澪" and "单子已经对出来了" in game.active_dialogue[0][1],
		"Mio stops hinting at dishes once the delivery slip is matched")
	drain()
	inspect("asumi", false)
	require(game.active_dialogue[0][0] == "阿澄" and "石墙外" in game.active_dialogue[0][1],
		"Asumi acknowledges the matched delivery slip")
	drain()
	inspect("go-town")
	inspect("ch3-south-west")
	require(game.linear_preview.step() == "ch3_south" and not rules.flag("linearCh3OpenSeen"), "The group first checks what happened to Riku")

func check_ch3_actors() -> void:
	var layout := rules.layout(rules.state.zone)
	var occupied := {}
	for id: String in rules.linear_staged_actors(rules.state.zone):
		var actor := object(id)
		var tile := Vector2i(actor.x,actor.y)
		require(not occupied.has(tile) and tile != StoryRules.cell(rules.state.player) and layout.solids[tile.y*int(layout.width)+tile.x] == 0 and not path_to(actor).is_empty(), "Distinct reachable companion on open floor: "+id+" in "+rules.state.zone)
		occupied[tile] = true

func check_search_orders() -> void:
	var checkpoint := rules.state.duplicate(true)
	checkpoint.flags.linearReturnBlocked = true # Older previews allowed checking the road before Riku vanished.
	var places := ["well","go-town-workshop","slope"]
	for first in places:
		for second in places:
			if first == second: continue
			var order := [first,second]
			for last in places:
				if last not in order: order.append(last)
			rules.restore(checkpoint)
			game.begin_play(false)
			for place in order:
				if place == "slope":
					inspect("go-" + StoryRules.Terraces.SLOPE)
					inspect("slope-fog")
					inspect("slope-fog",false)
					require(game.active_dialogue.size() == 1,"The second call at the fog edge is brief")
					drain()
					inspect("go-town")
				elif place == "well" and place == order.back():
					inspect("well",false)
					for line in 6:
						if rules.flag("linearWellSearched"): break
						game.hud.finish_typing()
						game.on_action("inspect")
					game.show_home()
					press("章节与存档")
					press("继续试玩")
					require(rules.flag("linearAoiByWell") and game.hud.dialog and "镜头盖" in game.active_dialogue[0][1],
						"A save during Aoi's lead resumes the conversation where the last search ended")
					drain()
					require(game.from == StoryRules.MIO_AT_WELL,"The resumed search leaves Mio beside the well")
				else:
					inspect(place)
				if place != order.back():
					require(rules.state.linear_step == "aftermath","The search waits for all three places")
			require(rules.state.linear_step == "discovery" and game.linear_preview.searches_complete(),
				"All three investigations hand over to Aoi in order " + str(order))
			if failed: return
	rules.restore(checkpoint)
	game.begin_play(false)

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
	game.map.update_view(Vector2(game.from), game.facing, -1.0, rules, 1.0)
	await super.screenshot(name)

func check_mio_room() -> void:
	var room := StoryRules.MioRoom.ID
	require(rules.state.zone == room and not game.map.is_outdoor and game.map.actors.is_empty()
		and StoryRules.Party.members(rules.state) == [0], "Mio returns to her bedroom alone")
	var floor_layer: TileMapLayer = game.map.world.get_node("TileLayer_MioRoom")
	require(floor_layer.get_used_rect() == Rect2i(0,0,10,7) and floor_layer.get_used_cells().size() == 70
		and floor_layer.scale == Vector2(.5,.5), "The compact bedroom atlas fills its 10 by 7 grid")
	for item: Dictionary in game.current_zone().objects:
		require(not path_to(item).is_empty(), "Bedroom interaction reachable: " + str(item.action))
	require(not rules.is_open(room, Vector2i(7,4)) and not rules.is_open(room, Vector2i(3,3))
		and rules.is_open(room, Vector2i(3,4)) and rules.is_open(room, Vector2i(6,4))
		and not rules.is_open(room, Vector2i(5,6)) and rules.is_open(room, Vector2i(4,6)),
		"The single bed and desk face a short open aisle with one bedroom doorway")
	inspect("go-prologue-train")
	inspect("room-bag")
	require(rules.state.zone == room and not rules.flag("linearRoomPacked"), "Mio checks the message before packing or leaving")
	if "--skip-notice" not in OS.get_cmdline_user_args():
		inspect("room-bookmark")
		inspect("room-rabbit")
	inspect("room-phone", false)
	require(game.active_dialogue[0][0] == "纱夜 · 短信" and not rules.flag("linearRoomTextRead"), "Saya texts from outside the apartment")
	drain()
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	require(rules.state.zone == room and rules.flag("linearRoomTextRead") and not rules.flag("linearRoomPacked")
		and not game.hud.panel_open and object("room-phone").mark == "scenery"
		and object("room-bag").mark == "inspect", "A mid-room save restores the read message and the unpacked bag")
	inspect("go-prologue-train")
	require(rules.state.zone == room, "The message alone does not send Mio to the platform")
	var original_era := rules.active_era()
	var original_clues: Array = rules.state.clues.duplicate()
	inspect("room-bag", false)
	game.hud.finish_typing()
	game.on_action("inspect")
	require(is_instance_valid(game.hud.closeup_picture) and game.hud.closeup_picture.texture == StoryRules.MioRoom.IMPRESSION
		and not rules.flag("linearRoomPacked"), "The cord evokes the faceless figure while packing")
	drain()
	require(rules.flag("linearRoomPacked") and rules.active_era() == original_era and rules.state.clues == original_clues
		and object("go-prologue-train").mark == "exit", "Packing opens the door without changing dates or adding evidence")
	if "--legacy" in OS.get_cmdline_user_args():
		var previous_room: Dictionary = rules.state.duplicate(true)
		var resumed := StoryRules.new(rules.maps, rules.zone_defs)
		for old_tile: Array in [[12,7],[7,4]]:
			previous_room.player = old_tile
			require(resumed.restore(previous_room) and resumed.state.player == StoryRules.MioRoom.SPAWN
				and resumed.flag("linearRoomPacked") and resumed.flag("linearRoomTextRead"),
				"A save on removed floor or under the new bed resumes with the bag packed")
	game.show_home()
	press("章节与存档")
	press("继续试玩")
	inspect("room-bag", false)
	require(game.active_dialogue.size() == 1 and not is_instance_valid(game.hud.closeup_picture)
		and rules.flag("linearRoomPacked"), "Reloading a packed bag does not replay the memory")
	drain()

func prop_sprite(id: String, variant := false) -> Sprite2D:
	var matches: Array = rules.layout(rules.state.zone).props.filter(func(p): return p.id == id)
	if matches.is_empty():
		return null
	var prop: Dictionary = matches.front()
	var crop: Array = prop.get("variant_region" if variant else "region", [])
	if crop.is_empty():
		return null
	var region := Rect2(crop[0],crop[1],crop[2],crop[3])
	for child in game.map.world.get_children():
		if child is Sprite2D and child.texture is AtlasTexture:
			if child.texture.region == region and child.texture.atlas.resource_path.get_file() == str(prop.art)+".png":
				return child
	return null

func check_south_corner() -> void:
	var landing: TileMapLayer = game.map.world.get_node("TileLayer_SouthCorner")
	var corner := StoryRules.Terraces.SOUTH_WALL
	var target := object("ch3-south-west")
	require(landing.get_cell_atlas_coords(corner) == Vector2i(4,3)
		and Vector2i(target.x,target.y) == corner
		and rules.is_open("town",StoryRules.AOI_AT_WALL) and not rules.is_open("town",corner+Vector2i.RIGHT)
		and rules.can_investigate(target,StoryRules.AOI_AT_WALL + Vector2i.UP)
		and rules.can_investigate(target,StoryRules.MIO_AT_WALL + Vector2i.UP),
		"Both dated views face north at the bend, with the solid retaining wall on the right")
	if rules.active_era() == "present":
		for cell: Array in target.cells:
			require(not rules.is_open("town",StoryRules.cell(cell)), "The fallen wall spans the entire mouth")
		var old_save := rules.state.duplicate(true)
		old_save.player = [14,22]
		var resumed := StoryRules.new(rules.maps,rules.zone_defs)
		require(resumed.restore(old_save) and StoryRules.cell(resumed.state.player) == StoryRules.MIO_AT_WALL,
			"A save on the former approach resumes on the street beside the new wall")
	for action in ["go-river","go-archive"]:
		var crossing := object(action)
		require(not path_to(crossing).is_empty() and not rules.is_open("town",Vector2i(crossing.x,crossing.y)),
			"The party can approach the fog from the terrace and stops at " + action)

func check_stair_tile(tile: Vector2i, region: Vector2i) -> void:
	var layer: TileMapLayer = game.map.world.get_node_or_null("TileLayer_Granite")
	if layer == null:
		require(false, "Missing granite layer in " + rules.state.zone)
		return
	var drawn_center: Vector2 = game.map.world.to_local(layer.to_global(layer.map_to_local(tile)))
	var grid_center := (Vector2(tile) + Vector2(0.5,0.5)) * MapView.TILE
	require(layer.get_cell_atlas_coords(tile) == region and drawn_center.is_equal_approx(grid_center)
		and rules.is_open(rules.state.zone,tile), "Stair landing aligns to an open tile in " + rules.state.zone + str(tile))

func hold_direction(axis: Vector2i, frames: int) -> void:
	var touch := "--skip-notice" in OS.get_cmdline_user_args()
	var stick: ThumbStick = game.hud.stick
	var tap := InputEventScreenTouch.new()
	var key := InputEventKey.new()
	if touch:
		game.hud.set_desktop_mode(false)
		tap.position = stick.get_global_transform_with_canvas() * (stick.home() + Vector2(axis)*stick.size.x*.3)
		tap.pressed = true
		stick._input(tap)
	else:
		key.physical_keycode = game.ARROWS[StoryRules.DIRECTIONS.find(axis)]
		key.pressed = true
		game._input(key)
	for i in frames:
		game._process(.1)
	if touch:
		tap.pressed = false
		stick._input(tap)
		game.hud.set_desktop_mode(true)
	else:
		key.pressed = false
		game._input(key)

func check_fog_edge(landing: Vector2i, action: String) -> void:
	game.linear_preview.place_player(landing,3)
	hold_direction(Vector2i.UP,8)
	require(game.from == landing and game.progress < 0.0 and game.focused.get("action") == action,
		"Holding towards the fog keeps the inspection in focus without slipping through: " + action)

func finish_fog_greeting() -> void:
	for line in game.active_dialogue.size():
		game.next_line()
	if not rules.in_fog_hunt():
		var relay := ""
		for line: Array in game.active_dialogue:
			if line[0] == "纱夜": relay += str(line[1])
		require(StoryRules.Party.members(rules.state) == [0,7,8,6]
			and "十五号" in relay and "打水" in relay and "井" in relay,
			"Saya relays July 15 and Riku's water errand with Aoi and Soma present after the fog")
		if rules.flag("linearPhotoTouched"):
			require("陆说" in relay and "婆婆" in relay and "日历" not in relay,
				"The photo-route relay attributes the date to Riku and Nagi, not an unseen calendar")
		else:
			require("日历" in relay and "婆婆" not in relay,
				"Legacy Saya cites the calendar she witnessed instead of the photo-route conversation")
		require("录像" not in relay and "DV" not in relay,
			"The date relay does not claim the reunited party watched Riku's footage")
	if not failed: drain()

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
			finish_fog_greeting()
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

func photo_text_entries() -> Dictionary:
	var entries := {}
	for button: Button in game.hud.overlay.find_children("*", "Button", true, false):
		if button.text in ["树梢", "树下", "石阶"] and button.is_visible_in_tree() and not button.disabled:
			entries[button.text] = button
	return entries

func check_photo_text_entries() -> void:
	var was_desktop: bool = game.hud.desktop_mode
	game.hud.set_desktop_mode(false)
	game.linear_preview.street_photo()
	await process_frame
	await process_frame
	var entries := photo_text_entries()
	require(entries.size() == 3, "Reloading the wiped photo retains all three visible text entries")
	if failed: return
	var checkpoint := rules.state.duplicate(true)
	for label: String in entries:
		var button: Button = entries[label]
		require(button.focus_mode == Control.FOCUS_ALL and button.size.x >= 68 and button.size.y >= 68,
			"The photo text entry is focusable and touch-sized: " + label)
		require(game.hud.footer.get_global_rect().encloses(button.get_global_rect())
			and game.hud.root.get_global_rect().encloses(button.get_global_rect()),
			"The photo observation remains fully visible in the fixed action row: " + label)
		if DisplayServer.get_name() != "headless":
			require(button.size.y * root.get_final_transform().get_scale().y >= 44,
				"The photo text entry remains at least 44 window pixels tall: " + label)
	await screenshot("photo-touch-observations")
	var details := {"树梢":"雨落在树叶上的声音", "石阶":"石阶右边缺了一小块"}
	for label: String in details:
		entries[label].pressed.emit()
		var copy: Array = game.hud.body.find_children("*", "Label", true, false)
		require(copy.any(func(line: Label): return details[label] in line.text),
			"The photo text entry uses the existing observation: " + label)
		require(rules.active_era() == "0716" and not rules.flag("linearPhotoTouched") and "cg-linearPhoto" not in rules.state.seen,
			"An ordinary photo text entry does not recognize the roof: " + label)
	if failed: return
	entries["树下"].pressed.emit()
	require(is_instance_valid(game.hud.closeup_picture) and not rules.flag("linearPhotoTouched") and rules.active_era() == "0716",
		"The tree-base text entry opens the original pointing CG before changing dates")
	drain()
	require(rules.state.zone == "town" and rules.controlled_actor() == 5 and rules.active_era() == "0715" and rules.flag("linearPhotoTouched"),
		"Completing the text entry's CG follows the existing handover to Riku")
	if failed: return
	game.hud.set_desktop_mode(was_desktop)
	require(rules.restore(checkpoint), "The wiped-photo checkpoint restores before checking the original picture hotspots")
	game.begin_play(false)
	inspect("village-photo")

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
	press("章节与存档")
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

func check_dv_reviews() -> void:
	var before := JSON.stringify(rules.state)
	var desktop: bool = game.hud.desktop_mode
	game.hud.set_desktop_mode(false)
	game.on_action("bag")
	press("便携 DV")
	for complete: bool in [false, true]:
		press("查看已录的满井片段")
		var viewer = game.hud.body.find_child("DVViewer", true, false)
		require(viewer != null and viewer.caption.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE
			and viewer.done_button == null, "The personal DV review has a readable caption and no story action")
		if failed: return
		if complete:
			press("播放")
			require(viewer.finished, "The personal copy can play through before the required investigation")
			game.handle_back()
		else:
			press("返回 DV 详情")
		require(game.hud.body.find_children("*", "Button", true, false).any(func(b): return b.text == "查看已录的满井片段"),
			"Leaving the DV review returns to its item details")
	press("返回背包")
	require(game.hud.body.find_children("*", "Label", true, false).any(func(l): return l.text == "陆的随身物品"),
		"Leaving the item details returns to Riku's own bag")
	game.handle_back()
	game.show_journal()
	press("回看 · 涨水的井 · DV")
	var journal_view = game.hud.body.find_child("DVViewer", true, false)
	require(journal_view != null and journal_view.clock.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE
		and journal_view.caption.get_theme_font_size("font_size") == GameHUD.TOUCH_FONT_SIZE,
		"The journal uses the same touch-sized timecode and caption")
	if failed: return
	press("播放")
	press("返回手记")
	require(game.hud.body.find_children("*", "Button", true, false).any(func(b): return b.tooltip_text == "回看 · 涨水的井 · DV")
		and JSON.stringify(rules.state) == before and not rules.flag("linearRainReplayed"),
		"Both optional reviews leave the story evidence pending and return to their own source")
	game.handle_back()
	game.hud.set_desktop_mode(desktop)

func check_evidence_comparison() -> void:
	require(not rules.flag("linearComparedWell"), "Opening the comparison does not confirm evidence")
	press("水面反光")
	press("石沿缺口")
	press("树影和石沿")
	require(not rules.flag("linearComparedWell"), "A wrong change does not confirm the well")
	press("井水和井绳")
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
			and map.hero.texture == idle and map.lamp.visible == (name in ["Aoi", "Mio"]),
			name + " animates at the same size in facing " + str(direction) + " and returns to idle")
