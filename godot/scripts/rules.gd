class_name StoryRules
extends RefCounted

const PUZZLES := ["station", "shrine", "archive", "tower"]
const ERAS := ["present", "0716", "0715", "0712", "0717"]
const ERA_INFO := {
	"present": {"short": "现世", "label": "现世 · 七年后", "desc": "时钟停在 23:59 的干冷雾夜。四周死寂无雨，南巷早已被山石封死。"},
	"0716": {"short": "07·16", "label": "07·16 · 祭典雨夜", "desc": "七月十六日暴雨初歇的深夜。细雨仍在飘落，山石滑坡已封断南巷，石井里的水也涨到了井沿。"},
	"0715": {"short": "07·15", "label": "07·15 · 祭典前夜", "desc": "七月十五日，灯见祭的前一晚。风还是暖的，雨还没有下。"},
	"0712": {"short": "07·12", "label": "07·12 · 初夏月夜", "desc": "七月十二日，暴雨前第四晚。月色清透、夜樱飘落，旧闸异变最初的源头。"},
	"0717": {"short": "07·17", "label": "07·17 · 被抹去的凌晨", "desc": "七月十七日凌晨 00:15。细雨彻底停歇、绯雾停滞，怪谈表象褪尽后露出的人为真相。"}
}
const ARCHIVE_GRID := [
	"BBMPM",
	"...M.",
	"TB...",
	"M.PMM",
	"M.MT."
]
const ARCHIVE_START_ROW := 1
const ARCHIVE_EXIT_ROW := 3
const ARCHIVE_MIRRORS := [
	Vector2i(2, 0), Vector2i(4, 0), Vector2i(3, 1),
	Vector2i(0, 3), Vector2i(3, 3), Vector2i(4, 3),
	Vector2i(0, 4), Vector2i(2, 4)
]
const ARCHIVE_INITIAL := [1, 0, 0, 1, 1, 0, 1, 0]
const ANSWERS := {
	"station": [0, 7, 1, 6], "shrine": ["moon", "mountain", "river", "boat"],
	"archive": [0, 1, 1, 0, 0, 1, 1, 0], "tower": [3, 1, 2]
}
const Terraces := preload("res://scripts/village_terraces.gd")
const Campus := preload("res://scripts/school_campus.gd")
const Party := preload("res://scripts/linear_party.gd")
const PARTS := {"town": 1, Terraces.SLOPE: 1, "shrine": 1, "shrine-hall": 1, "town-workshop": 1,
	"town-east-home": 1, "town-sw-home": 1, "town-se-shop": 1,
	"archive": 2, "school-corridor": 2, "school-classroom": 2, "school-infirmary": 2, "school-broadcast": 2,
	"tower": 3, "tower-trail": 3, "river": 4}
const DIRECTIONS := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
const ITEMS := {
	"guideLamp": "引灯", "lockerKey": "维修箱黄铜钥匙", "dryMatches": "防潮火柴",
	"redThread": "旧日的红线", "waterJar": "一罐清水", "ricePaste": "调好的米糊",
	"oldParcel": "寄给旧灯铺的旧包裹", "routeCard": "旧镇送灯路线图",
	"ticket0716": "0716 旧车票", "wellBucket": "井底旧木桶"
}
const PICKUPS := {
	"lampFound": "guideLamp", "matchesFound": "dryMatches", "parcelTaken": "oldParcel",
	"threadTaken": "redThread", "ticketFound": "ticket0716", "bucketFound": "wellBucket"
}
const MEMORY_NAMES := {"photo": "车站的合照", "crane": "街角的纸鹤", "tape": "书库的录音", "names": "河畔的姓名"}
const DAWN_FLAGS := {"promisedRen": "回应莲的约定", "helpedNagi": "替凪婆婆修好纸灯",
	"heardShiori": "在钟楼听完风里残存的旧声"}
const ENDINGS := ["departure", "keeper", "nameless", "dawn", "seventeenth", "fog_consumed"]
const CLASSMATES := {"proTalkedSaya": "纱夜", "proTalkedAoi": "葵", "proTalkedRiku": "陆", "proTalkedSoma": "苍真"}
const FOG_TARGETS := {
	"riku": [
		{"action": "town-saya", "flag": "fogFoundSaya1", "name": "纱夜", "origin": [19, 13], "tile": [11, 11]},
		{"action": "town-aoi", "flag": "fogFoundAoi1", "name": "葵", "origin": [21, 16], "tile": [27, 13]},
		{"action": "town-soma", "flag": "fogFoundSoma1", "name": "苍真", "origin": [14, 15], "tile": [19, 5]}
	],
	"aoi": [
		{"action": "town-saya-ch3", "flag": "fogFoundSaya2", "name": "纱夜", "origin": [15, 21], "tile": [19, 24]},
		{"action": "town-soma-ch3", "flag": "fogFoundSoma2", "name": "苍真", "origin": [20, 18], "tile": [25, 16]}
	],
	"soma": [
		{"action": "cor-saya", "flag": "fogFoundSaya3", "name": "纱夜", "origin": [6, 5], "tile": [3, 6]}
	]
}
const FOG_SECONDS := {"riku": 50.0, "aoi": 38.0, "soma": 23.0}
const LINEAR_STEPS := ["arrival", "station", "workshop", "bucket_search", "calendar", "search_riku", "dry_well", "ask_water", "river_water", "deliver", "film", "fog", "aftermath", "discovery", "complete", "interlude", "interlude_search", "interlude_complete", "ch3_route", "ch3_ascent", "ch3_confirm", "ch3_court", "ch3_hall", "ch3_warning", "ch3_share", "ch3_shop", "ch3_south", "ch3_well", "ch3_find_aoi", "ch3_reunited", "ch3_search", "ch3_complete", "ch3_interlude"]
const SCHOOL_STEPS := ["ch4_bridge", "ch4_records", "ch4_seal", "ch4_test", "ch4_echo", "ch4_return", "ch4_report", "ch4_complete"]
const SCHOOL_ROOMS := ["archive", "school-corridor", "school-classroom", "school-infirmary", "school-broadcast"]
const MioRoom := preload("res://scripts/mio_room.gd")
const LINEAR_ZONES := ["prologue-school", MioRoom.ID, "prologue-train", "station", "station-office", "station-shed", Terraces.SLOPE, "town", "town-workshop", "village-lane", "village-upper", "village-shrine", "shrine-hall", "town-se-shop"]
const RIKU_AT_WORKSHOP := Vector2i(5, 7)
const MIO_AT_WORKSHOP := Vector2i(4, 4)
const MIO_AT_SHUTTER := Vector2i(8, 10)
const MIO_AT_WELL := Vector2i(15, 18)
const MIO_AT_FILM_CORNER := Vector2i(13, 16)
const MIO_AT_EAVES := Vector2i(26, 10)
const SAYA_AT_CABINET := Vector2i(3, 5)
const AOI_AT_LANE_EAVES := Vector2i(11, 23)
const AOI_AT_WALL := Vector2i(13, 23)
const MIO_AT_WALL := Vector2i(12, 23)
const SAYA_AT_WALL := Vector2i(10, 24)
const SOMA_AT_WALL := Vector2i(11, 23)

var state := {}
var maps: Dictionary
var zone_defs: Dictionary
var original_npc_cells := {}
var fog_route := {}
var fog_route_key := ""

func _init(world_maps: Dictionary, world_zones: Dictionary = {}) -> void:
	maps = world_maps
	zone_defs = world_zones
	for zone: String in ["prologue-school","station", "town"]:
		var occupants := {}
		for object: Dictionary in zone_defs.get(zone, {}).get("objects", []):
			if object.has("character"):
				for pair: Array in object.cells:
					var tile := cell(pair)
					if not occupants.has(tile):
						occupants[tile] = []
					occupants[tile].append(str(object.action))
		original_npc_cells[zone] = occupants
	reset()

static func cell(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))

func reset() -> void:
	var start_zone := "prologue-school" if maps.has("prologue-school") else "station"
	state = {"version": 1, "zone": start_zone, "player": maps[start_zone].spawn.duplicate(),
		"phase": "present", "era": "present", "unlocked_eras": ["0716"], "facing": 2,
		"flags": {}, "items": [], "clues": [], "memories": [],
		"solved": [], "seen": [], "ending": ""}

func active_era() -> String:
	return str(state.get("era", "0716" if state.get("phase", "present") == "echo" else "present"))

func linear_active() -> bool:
	return state.get("linear_step", "") in LINEAR_STEPS or state.get("linear_step", "") in SCHOOL_STEPS

func controlled_actor() -> int:
	return Party.leader(state)

func linear_base_actor_visible(zone: String, action: String, era: String) -> bool:
	match zone:
		"prologue-train":
			return not linear_staged_actors(zone).has(action)
		"prologue-school":
			return not flag("proAgreed")
		"station":
			if action == "ren":
				return era == "0716"
			if action == "st-saya" and saya_visited_office():
				return false
			return action != "st-saya-depart" and not flag("townReached")
		"town":
			if active_fog_hunt() == "riku":
				return is_fog_target(action)
			return state.linear_step == "workshop" and not flag("linearWorkshopKnotReady") and action in ["town-riku", "town-saya", "town-aoi", "town-soma"]
	return true

func saya_visited_office() -> bool:
	return flag("linearOfficeVisited") or flag("ticketFound")

func workshop_phone_charging() -> bool:
	return active_era() == "0716" and (state.get("linear_step", "") in ["bucket_search", "search_riku", "calendar"] or str(state.get("linear_step", "")).begins_with("ch3_"))

func linear_staged_actors(zone: String) -> Dictionary:
	var stage: String = state.get("linear_step", "")
	if stage in SCHOOL_STEPS:
		var saya_leads := controlled_actor() == 7
		match zone:
			"town":
				if stage == "ch4_bridge" and not flag("linearCh4Intro"):
					return {"linear-saya": SAYA_AT_WALL, "linear-soma": SOMA_AT_WALL}
				return {"linear-saya": Vector2i(30,15), "linear-soma": Vector2i(31,13)}
			"archive":
				return {"linear-mio": Vector2i(15,5)} if saya_leads else {"linear-saya": Vector2i(9,10), "linear-soma": Vector2i(11,7)}
			"school-corridor":
				if saya_leads: return {"linear-mio": Vector2i(17,4)}
				if stage == "ch4_test": return {"linear-mio": Vector2i(17,4), "linear-saya": Vector2i(18,4)}
				return {}
			"school-classroom": return {} if saya_leads else {"linear-saya": Vector2i(4,7), "linear-soma": Vector2i(10,7)}
			"school-infirmary": return {} if saya_leads else {"linear-saya": Vector2i(7,5), "linear-soma": Vector2i(4,4)}
			"school-broadcast":
				return {"linear-mio": Vector2i(8,7)} if saya_leads else {"linear-mio": Vector2i(8,9), "linear-saya": Vector2i(6,9)}
		return {}
	if zone == "station-office" and stage in ["arrival", "station"]:
		return {"linear-saya": SAYA_AT_CABINET}
	if zone == "station" and stage in ["arrival", "station"] and saya_visited_office() and not flag("townReached"):
		return {"st-saya": Vector2i(7,8)}
	if zone == "prologue-train":
		return preload("res://scripts/night_train.gd").AFTER_ARRIVAL if flag("linearTrainArrived") else {"trn-riku":Vector2i(10,4)}
	if stage.begins_with("ch3_"):
		match zone:
			"town":
				if stage == "ch3_well":
					return {"linear-mio": MIO_AT_WELL, "linear-saya": Vector2i(13,18), "linear-soma": Vector2i(16,19),
						"linear-nagi": Vector2i(11,16)}
				if stage == "ch3_find_aoi":
					return {"linear-aoi": AOI_AT_LANE_EAVES, "linear-nagi": Vector2i(14,18)}
				if stage in ["ch3_reunited", "ch3_search", "ch3_complete", "ch3_interlude"]:
					var witnesses := {"linear-saya": SAYA_AT_WALL, "linear-soma": SOMA_AT_WALL}
					if stage == "ch3_reunited":
						witnesses["linear-mio"] = MIO_AT_WALL
						witnesses["linear-nagi"] = Vector2i(14,18)
					return witnesses
				if stage == "ch3_route":
					return {"linear-mio": MIO_AT_WALL, "linear-saya": SAYA_AT_WALL, "linear-soma": SOMA_AT_WALL}
			"village-lane":
				if stage == "ch3_shop" and not flag("linearCh3DescentTalked"):
					return {"linear-mio": Vector2i(19,7)}
			"town-workshop":
				if stage in ["ch3_shop", "ch3_south"] and active_era() == "0716":
					return {"linear-nagi": Vector2i(6,5)}
			"village-shrine":
				if stage in ["ch3_ascent", "ch3_confirm"]:
					return {"linear-mio": Vector2i(5,13), "linear-saya": Vector2i(8,14), "linear-soma": Vector2i(9,12)}
				if stage in ["ch3_court", "ch3_hall"]:
					return {"linear-mio": Vector2i(8,18), "linear-saya": Vector2i(20,12), "linear-soma": Vector2i(16,11)}
				# The others wait outside the hall while Aoi records at the edge of the trees.
				var companions := {"linear-mio": Vector2i(9,13), "linear-saya": Vector2i(11,14), "linear-soma": Vector2i(12,16)}
				if stage == "ch3_warning":
					companions["linear-miko"] = Vector2i(20,13)
				return companions
			"shrine-hall":
				if stage == "ch3_share":
					return {"linear-mio": Vector2i(6,6), "linear-saya": Vector2i(10,7)}
				return {"linear-mio": Vector2i(6,6), "linear-saya": Vector2i(10,7), "linear-soma": Vector2i(3,7)}
			"town-se-shop":
				return {"linear-mio": Vector2i(3,7), "linear-saya": Vector2i(1,4), "linear-soma": Vector2i(7,5)}
		return {}
	if stage == "film" and flag("linearPhotoTouched"):
		if zone == "town":
			return {"linear-mio":MIO_AT_FILM_CORNER,"linear-saya":Vector2i(6,10)}
		if zone == "town-workshop":
			return {"linear-nagi":Vector2i(6,5)}
	if zone == "town-workshop" and (stage == "search_riku" or (flag("linearPhotoTouched") and stage in ["dry_well","ask_water","river_water","deliver"])):
		return {"linear-nagi": Vector2i(6,5)}
	if zone == "town-workshop" and stage in ["workshop", "bucket_search", "calendar", "dry_well", "river_water", "deliver", "film"]:
		var actors := {"linear-nagi": Vector2i(6, 5), "linear-saya": Vector2i(7, 5)}
		if controlled_actor() == 0:
			actors["linear-riku"] = RIKU_AT_WORKSHOP
		else:
			actors["linear-mio"] = MIO_AT_WORKSHOP
		return actors
	if zone == "town":
		if stage == "interlude_search":
			var waiting := {"linear-soma": Vector2i(25,10), "linear-aoi": Vector2i(14,18)}
			if not flag("linearInterludeHeardSaya"):
				waiting["linear-saya"] = Vector2i(25,11)
			return waiting
		if stage == "aftermath" and flag("linearShutterSearched") and flag("linearSlopeSearched"):
			return {"linear-soma": Vector2i(6,10)}
		if stage in ["discovery", "complete"]:
			# Old saves used Aoi as the controlled actor at these same locations.
			# Mio now stays in control; the companion occupies a separate tile.
			return {"linear-soma": Vector2i(6,10),
				"linear-saya": Vector2i(16,18),
				"linear-aoi": Vector2i(14,18)}
	return {}

func available_eras() -> Array[String]:
	var result: Array[String] = ["present"]
	var unlocked: Array = state.get("unlocked_eras", ["0716"])
	for era_id: String in ERAS:
		if era_id != "present" and era_id in unlocked:
			result.append(era_id)
	return result

func unlock_era(era_id: String) -> bool:
	if era_id not in ERAS or era_id == "present":
		return false
	var list: Array = state.get("unlocked_eras", ["0716"])
	if era_id in list:
		return false
	list.append(era_id)
	state["unlocked_eras"] = list
	return true

func flag(key: String) -> bool:
	return state.flags.get(key, false) == true

func ticket_has_cut_corner() -> bool:
	return flag("ticketPunched") and active_era() not in ["0715", "0712"]

func has(item: String) -> bool:
	return item in state.items

func add_unique(list: Array, value: String) -> void:
	if value not in list:
		list.append(value)

func add_item(item: String) -> void:
	if ITEMS.has(item):
		add_unique(state.items, item)

func pickup(key: String) -> void:
	state.flags[key] = true
	add_item(PICKUPS[key])

func shrine_stairs_sealed() -> bool:
	return linear_active() and not str(state.linear_step).begins_with("ch3_")

func station_slope_sealed() -> bool:
	return linear_active() and (state.linear_step in ["aftermath","discovery","complete","interlude","interlude_search","interlude_complete"]
		or str(state.linear_step).begins_with("ch3_"))

func can_visit(zone: String) -> bool:
	if state.get("linear_step", "") in SCHOOL_STEPS:
		if zone == "town": return state.linear_step in ["ch4_bridge", "ch4_records"]
		if zone == "school-broadcast": return state.linear_step in ["ch4_test", "ch4_return"]
		return (zone in SCHOOL_ROOMS or zone in Campus.NEW_ZONES) and maps.has(zone)
	if zone in Campus.NEW_ZONES: return false
	if (zone.begins_with("village-") or zone == MioRoom.ID) and not linear_active():
		return false
	if linear_active() and zone in ["shrine-hall", "town-se-shop"] and not str(state.linear_step).begins_with("ch3_"):
		return false
	if linear_active() and zone not in LINEAR_ZONES:
		return false
	if zone == "village-shrine" and shrine_stairs_sealed():
		return false
	return maps.has(zone) and state.solved.size() >= PARTS.get(zone, 0)

func layout(zone: String) -> Dictionary:
	var map: Dictionary = maps[zone]
	return map.get("linear_layout", map) if linear_active() else map

func is_open(zone: String, tile: Vector2i, phase_override := "", era_override := "") -> bool:
	var map := layout(zone)
	var width := int(map.width)
	if tile.x < 0 or tile.y < 0 or tile.x >= width or tile.y >= int(map.height):
		return false
	if zone == Campus.HALL and state.get("linear_step","") in SCHOOL_STEPS and tile in Campus.WING_DOORS and not Campus.wings_open(state.linear_step):
		return false
	if zone == "town" and tile == Terraces.EAST_BRIDGE and state.get("linear_step", "") == "ch4_records" and flag("linearCh4BridgeOpen"):
		return true
	if linear_active() and zone == "prologue-train":
		var train := preload("res://scripts/night_train.gd")
		if tile == train.COMMUTERS[train.Pose.EAR_STRAP].tile and not train.on_fog_line(state.flags):
			return false
	if (zone == Terraces.SLOPE and station_slope_sealed() and tile.y <= Terraces.SLOPE_FOG.y
		or zone == "village-upper" and shrine_stairs_sealed() and tile.y <= Terraces.SHRINE_FOG.y):
		return false
	# Once reunited they compare the photograph from the safe side of the failing wall.
	if zone == "town" and state.get("linear_step", "") == "ch3_reunited" and [tile.x,tile.y] in Terraces.SOUTH_WALL_CELLS:
		return false
	var check_era: String = active_era() if era_override.is_empty() else era_override
	if era_override.is_empty() and not phase_override.is_empty():
		check_era = "0716" if phase_override == "echo" else "present"
	var check_phase: String = ("present" if check_era == "present" else "echo") if not era_override.is_empty() else (state.phase if phase_override.is_empty() else phase_override)
	var fog_targets: Array = FOG_TARGETS.get(active_fog_hunt(), []) if zone == state.zone else []
	var original_actors: Array = original_npc_cells.get(zone, {}).get(tile, []) if linear_active() else []
	# The classic layout reserves some NPC cells as solids and others as gates.
	# Preview occupancy follows each actor's current position.
	var index := tile.y * width + tile.x
	if int(map.solids[index]) != 0:
		if original_actors.is_empty() or int(maps[zone].solids[index]) == 0:
			return false
	if linear_active():
		if tile in linear_staged_actors(zone).values():
			return false
		if fog_targets.is_empty():
			for action: String in original_actors:
				if linear_base_actor_visible(zone, action, check_era):
					return false
	for target: Dictionary in fog_targets:
		if linear_active() and flag(target.flag):
			continue
		if tile == cell(target.tile):
			return false
	for gate: Dictionary in map.gates:
		if zone == "school-corridor" and state.get("linear_step", "") in SCHOOL_STEPS and gate.get("untilFlag", "") in ["somaMissing","towerReached"]:
			continue
		if not original_actors.is_empty() and gate.has("untilFlag") and not gate.has("id") and gate.cells.size() == 1 and cell(gate.cells[0]) == tile:
			continue
		if gate.cells.size() == 1 and fog_targets.any(func(target: Dictionary) -> bool: return cell(gate.cells[0]) == cell(target.origin)):
			continue
		var blocked := false
		if gate.has("untilSolved") and str(gate.untilSolved) in state.solved:
			blocked = false
		elif gate.has("requiresSolved"):
			blocked = (str(gate.requiresSolved) in state.solved
				and (not gate.has("eras") or check_era in gate.eras)
				and (not gate.has("untilFlag") or not flag(str(gate.untilFlag))))
		elif gate.has("eras"):
			blocked = check_era in gate.eras
		elif gate.has("phase"):
			blocked = check_phase == str(gate.phase)
		elif gate.has("puzzle"):
			blocked = gate.puzzle not in state.solved
		elif gate.has("showWhenFlag") and gate.has("untilFlag"):
			blocked = flag(str(gate.showWhenFlag)) and not flag(str(gate.untilFlag))
		elif gate.has("showWhenFlag"):
			blocked = flag(str(gate.showWhenFlag))
		elif gate.has("untilFlag"):
			blocked = not flag(str(gate.untilFlag))
		if blocked:
			for pair: Array in gate.cells:
				if tile == cell(pair):
					return false
	return true

func active_fog_hunt() -> String:
	if flag("fogTownRiku") and state.zone == "town":
		return "riku"
	if flag("fogTownAoi") and state.zone == "town":
		return "aoi"
	if flag("fogCorridorSoma") and state.zone == "school-corridor":
		return "soma"
	return ""

func in_fog_hunt() -> bool:
	return not active_fog_hunt().is_empty()

func fog_time() -> float:
	return float(state.get("fog_time", FOG_SECONDS.get(active_fog_hunt(), 0.0)))

func reset_fog_search() -> void:
	fog_route_key = ""
	var hunt := active_fog_hunt()
	state.fog_time = FOG_SECONDS[hunt]
	for target: Dictionary in FOG_TARGETS[hunt]:
		state.flags.erase(target.flag)

func fog_zone(zone: Dictionary) -> Dictionary:
	var hunt := active_fog_hunt()
	if hunt.is_empty():
		return zone
	var objects: Array = zone.objects.duplicate()
	for target: Dictionary in FOG_TARGETS[hunt]:
		for index in objects.size():
			if objects[index].action == target.action:
				var moved: Dictionary = objects[index].duplicate()
				moved.cells = [target.tile]
				moved.x = target.tile[0]
				moved.y = target.tile[1]
				moved.focusAt = [moved.x * 32 + 16, moved.y * 32 + 14]
				objects[index] = moved
				break
	var layout := zone.duplicate()
	layout.objects = objects
	return layout

func fog_remaining() -> PackedStringArray:
	var remaining := PackedStringArray()
	var hunt := active_fog_hunt()
	if hunt.is_empty():
		return remaining
	for entry: Dictionary in FOG_TARGETS[hunt]:
		if not flag(str(entry.flag)):
			remaining.append(str(entry.name))
	return remaining

func first_fog_call() -> String:
	if active_fog_hunt() != "riku":
		return ""
	var player := cell(state.player)
	if linear_active():
		var axis := fog_step(player)
		if axis == Vector2i.ZERO:
			return ""
		if not is_open("town",player+axis):
			return "就在身边。按「对话」回应。"
		return "沿路往%s，呼喊声更近。" % ["南","西","东","北"][DIRECTIONS.find(axis)]
	var next_call := Vector2i.ZERO
	var distance := INF
	for target: Dictionary in FOG_TARGETS.riku:
		if flag(target.flag):
			continue
		var offset := cell(target.tile) - player
		var steps := absi(offset.x) + absi(offset.y)
		if steps < distance:
			next_call = offset
			distance = steps
	if is_inf(distance):
		return ""
	if distance <= 3:
		return "有人在近处应声。"
	var direction := ""
	if absi(next_call.x) >= absi(next_call.y):
		direction = "西" if next_call.x < 0 else "东"
	else:
		direction = "北" if next_call.y < 0 else "南"
	return direction + "边传来一声呼喊。"

# Trace sound back along walkable streets. Rebuild only when the party changes.
func fog_step(at: Vector2i) -> Vector2i:
	var key := active_era() + "/".join(fog_remaining())
	if fog_route_key != key:
		fog_route_key = key
		fog_route.clear()
		var queue: Array[Vector2i] = []
		for target: Dictionary in FOG_TARGETS.riku:
			if not flag(target.flag):
				queue.append(cell(target.tile))
				fog_route[cell(target.tile)] = Vector2i.ZERO
		var index := 0
		while index < queue.size():
			var here := queue[index]
			index += 1
			for direction: Vector2i in DIRECTIONS:
				var neighbor := here + direction
				if not fog_route.has(neighbor) and is_open("town",neighbor):
					fog_route[neighbor] = -direction
					queue.append(neighbor)
	return fog_route.get(at,Vector2i.ZERO)

func is_fog_target(action: String) -> bool:
	var hunt := active_fog_hunt()
	if hunt.is_empty():
		return false
	for entry: Dictionary in FOG_TARGETS[hunt]:
		if str(entry.action) == action and not flag(str(entry.flag)):
			return true
	return false

func visible_object(object: Dictionary) -> bool:
	if object.has("eras"):
		if active_era() not in object.eras:
			return false
	elif object.get("phase", state.phase) != state.phase:
		return false
	return ((not object.has("requiresSolved") or object.requiresSolved in state.solved)
		and (not object.has("hideWhenSolved") or object.hideWhenSolved not in state.solved)
		and (not object.has("hideWhenMemory") or object.hideWhenMemory not in state.memories)
		and (not object.has("hideWhenFlag") or not flag(str(object.hideWhenFlag)))
		and (not object.has("showWhenFlag") or flag(str(object.showWhenFlag))))

func front_cell() -> Vector2i:
	return cell(state.player) + DIRECTIONS[int(state.facing)]

func faces(object: Dictionary) -> bool:
	return can_investigate(object, front_cell())

func can_investigate(object: Dictionary, front: Vector2i) -> bool:
	if not visible_object(object):
		return false
	for pair: Array in object.cells:
		if cell(pair) == front:
			return true
	return false

func next_era_id() -> String:
	var list := available_eras()
	var idx := list.find(active_era())
	if idx < 0:
		return list[0]
	return list[(idx + 1) % list.size()]

func can_switch_era(target_era: String) -> bool:
	if linear_active() or not flag("lantern") or in_fog_hunt():
		return false
	if target_era not in available_eras():
		return false
	if target_era == active_era():
		return true
	var target_phase := "present" if target_era == "present" else "echo"
	return is_open(state.zone, cell(state.player), target_phase, target_era)

func switch_era(target_era: String) -> bool:
	if not can_switch_era(target_era):
		return false
	state.era = target_era
	state.phase = "present" if target_era == "present" else "echo"
	return true

func can_change_phase() -> bool:
	return can_switch_era(next_era_id())

func change_phase() -> bool:
	return switch_era(next_era_id())

func ignite() -> String:
	if flag("lantern"):
		return "引灯的灯芯里已经留住了火种。"
	if not has("dryMatches"):
		return "火种还没找到。去问问站台上的莲。"
	if state.zone not in ["station-office", "station-shed", "town-workshop", "town-east-home", "town-sw-home", "town-se-shop", "archive"]:
		state.flags.windTried = true
		return "风从铁道那头灌过来，火苗一下就没了。油纸包里还剩几根火柴。"
	state.items.erase("dryMatches")
	state.flags.lantern = true
	if flag("windTried"):
		state.flags.shelteredFlame = true
	return ""

static func trace_archive_beam(mirrors: Array) -> Dictionary:
	var result := {
		"solved": false, "hit_taboo": false, "hit_lock": false,
		"beads": [], "total_beads": 2, "points": [],
		"taboo_cell": Vector2i(-1, -1), "lit_mirrors": []
	}
	if mirrors.size() != ARCHIVE_MIRRORS.size():
		return result
	var mirror_index := {}
	for i: int in range(ARCHIVE_MIRRORS.size()):
		mirror_index[ARCHIVE_MIRRORS[i]] = i
	var dir_vec: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	var reflect := [[3, 2, 1, 0], [1, 0, 3, 2]]
	var points: Array[Vector2] = [Vector2(0.0, float(ARCHIVE_START_ROW) + 0.5)]
	var beads: Array[Vector2i] = []
	var lit_mirrors: Array[int] = []
	var visited := {}
	var x := 0
	var y := ARCHIVE_START_ROW
	var dir := 0
	for _step: int in range(64):
		if x < 0 or x >= 5 or y < 0 or y >= 5:
			if x == 5 and y == ARCHIVE_EXIT_ROW and dir == 0:
				result.hit_lock = true
				points.append(Vector2(5.0, float(ARCHIVE_EXIT_ROW) + 0.5))
			else:
				var step_v: Vector2i = dir_vec[dir]
				var prev: Vector2i = Vector2i(x, y) - step_v
				points.append(Vector2(prev.x + 0.5, prev.y + 0.5) + Vector2(step_v) * 0.5)
			break
		var key := "%d,%d,%d" % [x, y, dir]
		if visited.has(key):
			break
		visited[key] = true
		var ch: String = str(ARCHIVE_GRID[y]).substr(x, 1)
		var center := Vector2(x + 0.5, y + 0.5)
		if ch == "B":
			points.append(center - Vector2(dir_vec[dir]) * 0.42)
			break
		if ch == "T":
			points.append(center)
			result.hit_taboo = true
			result.taboo_cell = Vector2i(x, y)
			break
		points.append(center)
		var pos := Vector2i(x, y)
		if ch == "P" and pos not in beads:
			beads.append(pos)
		elif ch == "M":
			var mi: int = int(mirror_index[pos])
			if mi not in lit_mirrors:
				lit_mirrors.append(mi)
			var ori := 1 if int(mirrors[mi]) != 0 else 0
			var row_ref: Array = reflect[ori]
			dir = int(row_ref[dir])
		var next_v: Vector2i = dir_vec[dir]
		x += next_v.x
		y += next_v.y
	result.points = points
	result.beads = beads
	result.lit_mirrors = lit_mirrors
	result.solved = not result.hit_taboo and result.hit_lock and beads.size() == result.total_beads
	return result

func solve(id: String, answer: Array) -> bool:
	if not ANSWERS.has(id) or not flag("lantern") or not can_visit(id):
		return false
	var matched: bool = trace_archive_beam(answer).solved if id == "archive" else (ANSWERS[id] == answer)
	if not matched:
		return false
	if id not in state.solved and id != PUZZLES[state.solved.size()]:
		return false
	add_unique(state.solved, id)
	if id == "archive":
		state.flags.truth = true
	return true

func missing_for_dawn() -> Array[String]:
	var missing: Array[String] = []
	for memory: String in MEMORY_NAMES:
		if memory not in state.memories:
			missing.append("找回" + MEMORY_NAMES[memory])
	for key: String in DAWN_FLAGS:
		if not flag(key):
			missing.append(DAWN_FLAGS[key])
	return missing

func missing_for_0717() -> Array[String]:
	var missing: Array[String] = []
	if "tower" not in state.solved:
		missing.append("让十三刻钟楼重新转动")
	if "paradoxWell" not in state.clues:
		missing.append("调查灯见街石井里的异常挂饰")
	if "paradoxRockslide" not in state.clues:
		missing.append("调查南巷落石下的手机")
	if "paradoxBroadcast" not in state.clues:
		missing.append("在 07·12 推开旧校广播室寻找苍真的遗物")
	if "twinMedical" not in state.clues:
		missing.append("在旧校保健室翻阅双子体检登记簿")
	if "shrineTaboo" not in state.clues:
		missing.append("在 07·12 神社林边小祠找到旧忌记录")
	if "archiveTaboo" not in state.clues:
		missing.append("在 07·12 旧校书库索引柜找到借阅卡")
	return missing

func has_all_unease() -> bool:
	return flag("uneaseWindow") and flag("uneaseDesk")

func can_unlock_0717() -> bool:
	return flag("noticedTicketTime") and missing_for_0717().is_empty()

func missing_for_seventeenth() -> Array[String]:
	var missing: Array[String] = []
	if "0717" not in available_eras():
		missing.append("查明三起跨时空异常与双子体检档后，在钟楼讲台解开 07·17 刻度")
	if not flag("tapeBHeard"):
		missing.append("在 07·17 的旧校书库收听磁带 B 面")
	if not flag("renConfessed"):
		missing.append("在 07·17 的雾灯车站向莲当面对质")
	if not flag("uneaseWindow"):
		missing.append("带着引灯回站务室，再看一眼旧窗里的倒影")
	if not flag("uneaseDesk"):
		missing.append("回旧校教室，再看看靠门那张刻着名字的旧课桌")
	return missing

func can_end(id: String) -> bool:
	if id == "fog_consumed":
		return in_fog_hunt() and not fog_remaining().is_empty() and fog_time() <= 0.0
	if "tower" not in state.solved or id not in ENDINGS:
		return false
	if id == "dawn":
		return missing_for_dawn().is_empty()
	if id == "seventeenth":
		return missing_for_seventeenth().is_empty() and not flag("sayaJoinedAtStation")
	return true

func classmates_to_talk_to() -> PackedStringArray:
	var remaining := PackedStringArray()
	for key: String in CLASSMATES:
		if not flag(key):
			remaining.append(CLASSMATES[key])
	return remaining

func objective() -> String:
	if in_fog_hunt():
		var left := fog_remaining()
		if not left.is_empty():
			var status := "灯火将熄 · %d 秒    还没找到：" % ceili(fog_time()) + "、".join(left)
			var call := first_fog_call()
			return status if call.is_empty() else status + "\n" + call
	if linear_active():
		match state.linear_step:
			"ch4_bridge": return "澪 · 沿下街向东，去小桥的近岸栏杆。"
			"ch4_records":
				match state.zone:
					"town": return "澪 · 过东口小桥，沿对岸的石阶上旧校。"
					Campus.BANK: return "澪 · 从桥头往东，沿挡土墙的石阶上坡。"
					Campus.COURT: return "澪 · 进前院，去校舍正中的玄关。" if flag("linearCh4SideGate") else "澪 · 看看正门旁的小侧门能不能开。"
					Campus.ENTRY:
						if not flag("linearCh4File") and not flag("linearCh4Matched"):
							return "澪 · 西口通书库，东口通一年甲班和保健室。"
				if not flag("linearCh4File") and (state.zone == "archive" or flag("linearCh4Matched")):
					return "澪 · 去旧校书库北墙，查南巷封路当晚的登记。"
				if not flag("linearCh4WindowDesk") or not flag("linearCh4AisleDesk"): return "澪 · 比一比一年甲班靠窗和靠门的两张旧桌。"
				if not flag("linearCh4Matched"):
					if flag("linearCh4Medical"):
						return "澪 · 用抄下的体检登记，把名字对回两张课桌。"
					return "澪 · 用保健室的体检簿核对两张桌子的使用者。"
				if not flag("linearCh4Wire"): return "澪 · 在长廊挂钟下面，看看喇叭背后的支线。"
				return "澪 · 把书库抄下的工单与广播室门外的封条对照。"
			"ch4_seal": return "澪 · 把试音底联、封门联与断线草图对上日期。"
			"ch4_test": return "苍真 · 进广播室，检查磁带柜，在总控台跟门口的纱夜试音。"
			"ch4_echo": return "纱夜 · 回到走廊喇叭下，试试刚才听见的声音能不能应答。"
			"ch4_return":
				if flag("linearCh4Glasses"):
					return "纱夜 · 带好复写页，走出广播室，回书库查侧门的移交牌。"
				return "纱夜 · 带上苍真的复写页，和澪进十二日的广播室找人。"
			"ch4_report": return "纱夜 · 回书库，查东北侧门边的避难交接去向。"
			"ch4_complete": return "第四章结束。钟楼的避难交接册是下一条线索。"
			"arrival":
				if state.zone == MioRoom.ID:
					if flag("linearRoomPacked"):
						return "从房门出去，去始发站台找纱夜。"
					if flag("linearRoomTextRead"):
						return "收拾床脚的书包，准备出门。"
					return "窗下的手机亮了。去书桌看看纱夜的短信。"
				if state.zone == "station-office":
					return "看看售票台上有没有返程车次。"
				if state.zone in ["station", "station-office", "station-shed"]:
					return "站台上没有人。去西边亮着灯的站务室看看。"
			"station":
				if flag("ticketPunched"):
					if state.zone == "station" and not flag("linearTimetableRead"):
						return "下坡前，和纱夜看看站台时刻表上明早的返程。"
					return "沿折坡的灯下山，去下街找人问路。" if state.zone == Terraces.SLOPE else "过南侧检票闸门，沿石阶去车站折坡。"
				if flag("matchesFound") and not flag("lantern"):
					return "在背包里用防潮火柴点亮引灯。"
				if flag("lampFound") and not flag("lantern"):
					return "钥匙上刻着「保线」。去站台东边的小屋看看。"
				if not flag("lantern"):
					return "在站务室找一找纱夜说的那盏灯。"
				return "回站台，把车票交给站务员。" if flag("renMet") else "提灯回站台，看看检票口有没有人。"
			"workshop":
				if flag("linearWorkshopKnotReady"):
					return "澪 · 去制灯铺的工作台，系紧提灯的红绳。"
				return "向店里的婆婆打听小镇的情况。" if state.zone == "town-workshop" else "沿街看看，找找有没有人知道回去的路。"
			"bucket_search":
				if flag("linearFirstRecording"):
					return "陆 · 回制灯铺问问有没有木桶。"
				if flag("linearCheckedRope"):
					return "陆 · 站在井北边，用 DV 拍下涨水的井。"
				return "陆 · 去下街南边看看井绳和木桶。"
			"calendar":
				if active_era() == "0715":
					return "澪 · 在窗边回放陆的 DV。" if not flag("linearRainReplayed") else "澪 · 把 DV 还给陆。"
				return "澪 · 揭开窗边粘在灯骨上的垫纸。"
			"search_riku":
				if flag("linearWindowWiped") and not flag("linearPhotoTouched"):
					return "澪 · 看看照相馆的照片里，有没有认得的地方。"
				return "澪 · 和纱夜去北坡的屋檐下找陆（可在手记里问问纱夜）。"
			"ask_water": return "陆 · 提着空桶回下街的制灯铺，问问婆婆。"
			"dry_well": return "陆 · 回到上次拍摄的位置，用 DV 对照井口。"
			"river_water": return "陆 · 带着木桶沿下街往东，到河边浅水处取水。"
			"deliver": return "陆 · 把河水送回制灯铺。"
			"film": return "陆 · 回井边，用 DV 拍下干涸的井。"
			"aftermath":
				if state.zone == Terraces.SLOPE:
					return "澪 · 回下街继续找陆。" if flag("linearSlopeSearched") else "澪 · 沿铁栏走到坡灯旁，看看能不能回车站。"
				var places := PackedStringArray()
				if not flag("linearWellSearched"): places.append("石井")
				if not flag("linearShutterSearched"): places.append("制灯铺")
				if not flag("linearSlopeSearched"): places.append("西口的车站折坡")
				return "澪 · 去%s找陆。" % "、".join(places) if not places.is_empty() else "澪 · 和葵一起回井边。"
			"discovery": return "澪 · 去井边给葵照明，一起查看石栏。"
			"complete": return "已找到陆的挂饰。第二章结束，可进入间章。"
			"interlude": return "间章 · 纸鹤的愿望"
			"interlude_search": return "澪 · 从东檐沿街往南，到石井旁找葵。"
			"ch3_route": return "葵 · 到南巷西口找找陆经过的痕迹。"
			"ch3_ascent": return "葵 · 沿北坡前往月见神社，查看左侧绘马架。"
			"ch3_confirm": return "葵 · 再查看绘马架上的日期。"
			"ch3_court": return "葵 · 去手水舍和林边小祠认灯印，进拜殿找井边收灯人的存根。"
			"ch3_hall": return "葵 · 查看拜殿古卷和衣架上的送灯签，再到神镜前复原四枚灯印。"
			"ch3_shop": return "葵 · 下山找陆。去下街的石井看看，也可带存根到东南小铺问收灯人。" if state.zone != "town-se-shop" else "葵 · 到柜台核对交接联。纸架和窗边的碗碟也许能帮你分辨。"
			"ch3_warning": return "葵 · 询问神社里出现的红白身影。"
			"ch3_share": return "葵 · 回到苍真身边，给同伴看手机记录。"
			"ch3_south": return "葵 · 凪家的铺门还开着，去问问她，沿下街查看石井。"
			"ch3_well": return "葵 · 澪举着灯，照住井沿的缺口。"
			"ch3_find_aoi": return "澪 · 葵带着十五号的存根走了。问问守井的婆婆，沿街找葵。"
			"ch3_reunited": return "葵 · 澪在身边。把手机里的旧巷口和眼前的墙角对上。"
			"ch3_search": return "澪 · 查看南巷落石，寻找葵的踪迹。"
			"ch3_interlude": return "间章 · 隔窗两声"
			"ch3_complete": return "下一站：旧校书库。" if flag("linearCh3WindowMemory") else "第三章结束，可进入间章《隔窗两声》。"
	if state.zone == "town" and flag("waterDrawn") and not flag("rikuMissing") and "town-save-lantern" not in state.seen:
		return "陆还在井边。井东边亮着一盏存档灯。"
	if state.zone == "prologue-school":
		if flag("proAgreed"):
			if linear_active():
				return "纱夜在楼下等你。从右下的教室门出去，先回家收拾书包。"
			return "已和同学们约好夜探雾灯町。从右下教室门出发前往车站吧。"
		var remaining := classmates_to_talk_to()
		if remaining.is_empty():
			return "大家都聊过了。去看看后墙布告栏上的雾灯町旧地图吧。"
		return "先和教室里的同学聊一聊。还没聊过：" + "、".join(remaining) + "。"
	if state.zone == "prologue-train":
		if linear_active():
			if flag("linearTrainArrived"):
				return "雾灯站到了。从刚才上车的那扇门下车。"
			if not preload("res://scripts/night_train.gd").on_fog_line(state.flags):
				return "车还在市区。看看窗外，或找同伴说说话。"
			var waiting := preload("res://scripts/night_train.gd").remaining(state.flags)
			return "列车正在减速。" if waiting.is_empty() else "看看车窗，或和同伴聊聊「茧」。"
		return "末班电车正驶入山间浓雾。和车厢里的伙伴聊聊，或走向车门准备下车。"
	if not flag("lampFound"):
		return "找一找姐姐留在车站的东西。"
	if not flag("lantern"):
		if has("dryMatches"):
			return "点亮姐姐留下的引灯。"
		return "找一点能点亮引灯的火种。"
	match state.solved.size():
		0:
			return "想办法通过南侧检票闸门。"
		1: return "灯见街北面是月见神社。去看看那里的祭灯台、石井与同伴吧。"
		2:
			if flag("aoiFledToTown") and not flag("aoiFound"):
				return "葵、纱夜和苍真都折回了灯见街南侧。回灯见街找他们汇合。"
			if not flag("somaFound"):
				return "东面旧校书库西侧连着荒废校舍。先和苍真、纱夜一起查清旧校舍里的记录。"
			return "旧校舍的线索已经找齐。回旧校书库查看记录柜吧。"
		3: return "书库东侧有通往十三刻钟楼的小径。去看看停摆的钟芯吧。"
	if "0717" in available_eras():
		var missing := missing_for_seventeenth()
		if not missing.is_empty():
			return "还有细节没对上。" + missing[0] + "。"
		if flag("sayaJoinedAtStation"):
			return "纱夜打算和你一起离开。过桥前若还有事想确认，可以请她在渡灯桥等一等。"
		return "线索已经对上了。去渡灯桥，和纱夜确认最后一件事。"
	if flag("noticedTicketTime"):
		return "车票上的时间和纱夜记得的不一样。回钟楼讲台核对旧记录。"
	return "雾正在散去。沿渡灯桥去见纱夜和桥头的人影。"

func restore(raw: Variant) -> bool:
	if not raw is Dictionary or raw.get("version") != 1:
		return false
	for key: String in ["flags", "items", "clues", "memories", "solved", "seen", "player", "zone", "phase", "facing", "ending"]:
		if not raw.has(key) or typeof(raw[key]) != typeof(state[key]) and key != "facing":
			return false
	if not raw.facing is float and not raw.facing is int:
		return false
	if (raw.player.size() != 2 or not (raw.player[0] is float or raw.player[0] is int)
		or not (raw.player[1] is float or raw.player[1] is int)):
		return false
	for value: Variant in [raw.player[0], raw.player[1], raw.facing]:
		if not is_finite(float(value)):
			return false
	for key: String in ["items", "clues", "memories", "solved", "seen"]:
		for id: Variant in raw[key]:
			if not id is String:
				return false
	for flag_key: Variant in raw.flags:
		if not (flag_key is String or flag_key is StringName) or not raw.flags[flag_key] is bool:
			return false
	var loaded_solved: Array = raw.solved
	var loaded_items: Array = raw.items
	var loaded_clues: Array = raw.clues
	var loaded_memories: Array = raw.memories
	var loaded_seen: Array = raw.seen
	state = raw.duplicate(true)
	if raw.has("linear_step") and not linear_active():
		return false
	state.items = []
	for item: String in loaded_items:
		if ITEMS.has(item):
			add_unique(state.items, item)
	state.clues = []
	for clue: String in loaded_clues:
		add_unique(state.clues, clue)
	state.memories = []
	for memory: String in loaded_memories:
		if MEMORY_NAMES.has(memory):
			add_unique(state.memories, memory)
	state.seen = []
	for seen_id: String in loaded_seen:
		add_unique(state.seen, seen_id)
	state.solved = []
	if flag("lantern"):
		for puzzle: String in PUZZLES:
			if puzzle not in loaded_solved:
				break
			state.solved.append(puzzle)
	if "archive" in state.solved:
		state.flags.truth = true
	if flag("lampFound"):
		add_item("guideLamp")
	if flag("matchesFound") and not flag("lantern"):
		add_item("dryMatches")
	if flag("parcelTaken") and not flag("parcelDelivered"):
		add_item("oldParcel")
	if flag("parcelDelivered"):
		add_item("routeCard")
	if flag("threadTaken") and not flag("helpedNagi"):
		add_item("redThread")
	if flag("keyFound"):
		add_item("lockerKey")
	if flag("ticketFound"):
		add_item("ticket0716")
	if "station" in state.solved:
		state.flags.ticketPunched = true
	if flag("bucketFound") and not flag("waterDrawn") and not has("waterJar") and not has("ricePaste") and not flag("helpedNagi"):
		add_item("wellBucket")
	# Old interlude saves could be anywhere on the street or on a chapter-end card.
	if state.get("linear_step") in ["interlude", "interlude_complete"]:
		state.linear_step = "interlude_search" if flag("linearCraneMemory") else "interlude"
		state.zone = "town"
		state.player = [MIO_AT_EAVES.x, MIO_AT_EAVES.y]
		state.facing = 3
	if state.get("linear_step", "") in ["ch3_warning", "ch3_share", "ch3_south"] and not flag("linearCh3RiteSolved"):
		state.linear_step = "ch3_court"
		state.zone = "village-shrine"
		state.player = [14,19]
		state.facing = 3
	elif state.get("linear_step", "") == "ch3_south" and not flag("linearCh3DeliveryMatched"):
		state.linear_step = "ch3_shop"
	if shrine_stairs_sealed() and (state.zone == "village-shrine" or (state.zone == "village-upper" and cell(state.player).y <= Terraces.SHRINE_FOG.y)):
		state.zone = "village-upper"
		state.player = [8,4]
		state.facing = 0
	if not can_visit(state.zone):
		state.zone = "station"
	if in_fog_hunt():
		var limit: float = FOG_SECONDS[active_fog_hunt()]
		var seconds: Variant = raw.get("fog_time", limit)
		state.fog_time = clampf(float(seconds), 0.0, limit) if (seconds is float or seconds is int) and is_finite(float(seconds)) else limit
		var origin: Variant = raw.get("fog_origin", raw.player)
		if (origin is Array and origin.size() == 2 and origin.all(func(value: Variant) -> bool:
			return (value is int or value is float) and is_finite(float(value)))
			and is_open(state.zone, cell(origin))):
			state.fog_origin = origin.duplicate()
		else:
			state.fog_origin = maps[state.zone].spawn.duplicate()
	state.facing = clampi(int(state.facing), 0, 3)
	state.phase = "echo" if (linear_active() or flag("lantern")) and state.phase == "echo" else "present"
	var unlocked: Array = []
	if raw.get("unlocked_eras") is Array:
		for e: Variant in raw.unlocked_eras:
			if e is String and e in ERAS and e != "present":
				add_unique(unlocked, e)
	if unlocked.is_empty():
		unlocked = ["0716"]
	if "eastHouseNote" in state.clues and "0715" not in unlocked:
		unlocked.append("0715")
	if ("shrineTaboo" in state.clues or "shrine-hokora-0712" in state.seen or "lanternOrder" in state.clues) and "0712" not in unlocked:
		unlocked.append("0712")
	if ("towerLockEvidence" in state.clues or flag("seventeenthUnlocked")) and "0717" not in unlocked:
		unlocked.append("0717")
	state.unlocked_eras = unlocked
	var loaded_era := str(raw.get("era", ""))
	if state.phase == "present":
		state.era = "present"
	elif loaded_era in unlocked:
		state.era = loaded_era
	else:
		state.era = str(unlocked[0])
	# Previous chapter-three saves placed the playable festival route on July 15.
	# Keep the investigation progress. Completed chapters retain the facts actually witnessed.
	if state.get("linear_step", "") in ["ch3_confirm","ch3_court","ch3_hall","ch3_warning","ch3_share","ch3_shop","ch3_south"] and active_era() == "0715":
		unlock_era("0716")
		state.era = "0716"
		state.phase = "echo"
	# Earlier school saves entered the library straight from the bridge.
	if state.get("linear_step", "") in SCHOOL_STEPS and state.zone in SCHOOL_ROOMS:
		state.flags.linearCh4SideGate = true
	var tile := cell(state.player)
	# The former lower stair ran south from (20,9); its replacement runs east.
	if state.zone == Terraces.SLOPE and Rect2i(19,10,3,6).has_point(tile):
		tile = Vector2i(20 + tile.y - 10, 8 - (tile.x - 20))
		state.facing = [2,0,3,1][state.facing]
	if not is_open(state.zone, tile):
		state.player = maps[state.zone].spawn.duplicate()
		if linear_active() and state.zone == "town" and Rect2i(10,20,6,5).has_point(tile):
			var street := MIO_AT_WALL if controlled_actor() == 0 else AOI_AT_WALL
			if is_open("town",street):
				state.player = [street.x,street.y]
		elif linear_active() and state.zone == "prologue-train" and is_open(state.zone,Vector2i(tile.x,5)):
			state.player = [tile.x,5]
		elif state.zone == Campus.COURT and tile.y < 11 and flag("linearCh4SideGate"):
			state.player = [13,7]
		elif state.zone == Campus.BANK and tile.y <= 1:
			state.player = [13,1]
	else:
		state.player = [tile.x, tile.y]
	if not can_end(state.ending):
		state.ending = ""
	if state.ending == "departure":
		state.flags.noticedTicketTime = true
	return true
