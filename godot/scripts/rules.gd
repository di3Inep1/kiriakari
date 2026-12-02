class_name StoryRules
extends RefCounted

const PUZZLES := ["station", "shrine", "archive", "tower"]
const ERAS := ["present", "0716", "0715", "0712"]
const ANSWERS := {
	"station": [0, 7, 1, 6], "shrine": ["moon", "mountain", "river", "boat"],
	"archive": ["letter", "lantern", "gate", "bell"], "tower": [3, 1, 2]
}
const PARTS := {"town": 1, "shrine": 1, "town-workshop": 1,
	"town-east-home": 1, "town-sw-home": 1, "town-se-shop": 1,
	"archive": 2, "tower": 3, "tower-trail": 3, "river": 4}
const DIRECTIONS := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
const ITEMS := {
	"guideLamp": "引灯", "lockerKey": "维修箱黄铜钥匙", "dryMatches": "防潮火柴",
	"redThread": "旧日的红线", "waterJar": "一罐清水", "ricePaste": "调好的米糊",
	"oldParcel": "寄给旧灯铺的旧包裹", "routeCard": "旧镇送灯路线图"
}
const PICKUPS := {
	"lampFound": "guideLamp", "matchesFound": "dryMatches", "parcelTaken": "oldParcel",
	"threadTaken": "redThread"
}
const MEMORY_NAMES := {"photo": "车站的合照", "crane": "街角的纸鹤", "tape": "书库的录音", "names": "河畔的姓名"}
const DAWN_FLAGS := {"promisedRen": "回应莲的约定", "helpedNagi": "替凪婆婆修好纸灯",
	"heardShiori": "在钟楼的回忆里听完栞的话"}
const ENDINGS := ["departure", "keeper", "nameless", "dawn"]

var state := {}
var maps: Dictionary

func _init(world_maps: Dictionary) -> void:
	maps = world_maps
	reset()

static func cell(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))

func reset() -> void:
	state = {"version": 1, "zone": "station", "player": maps.station.spawn.duplicate(),
		"phase": "present", "era": "present", "unlocked_eras": ["0716"], "facing": 2,
		"flags": {}, "items": [], "clues": [], "memories": [],
		"solved": [], "seen": [], "ending": ""}

func active_era() -> String:
	return str(state.get("era", "0716" if state.get("phase", "present") == "echo" else "present"))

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

func can_visit(zone: String) -> bool:
	return maps.has(zone) and state.solved.size() >= PARTS.get(zone, 0)

func is_open(zone: String, tile: Vector2i, phase_override := "") -> bool:
	var map: Dictionary = maps[zone]
	var width := int(map.width)
	if tile.x < 0 or tile.y < 0 or tile.x >= width or tile.y >= int(map.height):
		return false
	if int(map.solids[tile.y * width + tile.x]) != 0:
		return false
	var check_phase: String = state.phase if phase_override.is_empty() else phase_override
	var check_era: String = active_era() if phase_override.is_empty() else ("0716" if phase_override == "echo" else "present")
	for gate: Dictionary in map.gates:
		var blocked := false
		if gate.has("eras"):
			blocked = check_era in gate.eras
		elif gate.has("phase"):
			blocked = check_phase == str(gate.phase)
		elif gate.has("puzzle"):
			blocked = gate.puzzle not in state.solved
		if blocked:
			for pair: Array in gate.cells:
				if tile == cell(pair):
					return false
	return true

func visible_object(object: Dictionary) -> bool:
	if object.has("eras"):
		if active_era() not in object.eras:
			return false
	elif object.get("phase", state.phase) != state.phase:
		return false
	return ((not object.has("requiresSolved") or object.requiresSolved in state.solved)
		and (not object.has("hideWhenSolved") or object.hideWhenSolved not in state.solved)
		and (not object.has("hideWhenMemory") or object.hideWhenMemory not in state.memories))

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

func can_change_phase() -> bool:
	if not flag("lantern"):
		return false
	var next_phase := "echo" if state.phase == "present" else "present"
	return is_open(state.zone, cell(state.player), next_phase)

func change_phase() -> bool:
	if not can_change_phase():
		return false
	state.phase = "echo" if state.phase == "present" else "present"
	var unlocked: Array = state.get("unlocked_eras", ["0716"])
	state.era = str(unlocked[0]) if state.phase == "echo" and not unlocked.is_empty() else "present"
	return true

func ignite() -> String:
	if flag("lantern"):
		return "引灯的灯芯里已经留住了火种。"
	if not has("dryMatches"):
		return "火种还没找到。去问问站台上的莲。"
	if state.zone not in ["station-office", "station-shed", "town-workshop", "town-east-home", "town-sw-home", "town-se-shop", "archive"]:
		state.flags.windTried = true
		return "火苗被风吹灭了。火柴还在，找个背风的室内再试试。"
	state.items.erase("dryMatches")
	state.flags.lantern = true
	if flag("windTried"):
		state.flags.shelteredFlame = true
	return ""

func solve(id: String, answer: Array) -> bool:
	if not ANSWERS.has(id) or not flag("lantern") or not can_visit(id) or ANSWERS[id] != answer:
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

func can_end(id: String) -> bool:
	return "tower" in state.solved and id in ENDINGS and (id != "dawn" or missing_for_dawn().is_empty())

func objective() -> String:
	if not flag("lampFound"):
		return "到车站西侧的站房，在矮柜里找到引灯。"
	if not flag("lantern"):
		if has("dryMatches"):
			return "打开背包，使用防潮火柴。" if not flag("windTried") else "到背风的站房里，从背包使用火柴。"
		return "到站台东端的保线小屋打开维修箱。" if has("lockerKey") else "带着引灯去找站台上的莲。"
	match state.solved.size():
		0: return "用引灯照出时刻表上的日期，打开南侧检票闸门。"
		1: return "去灯见街北面的神社，调查绘马架和祭灯台。"
		2: return "到灯见街东面的书库，调查旧记录，打开记录柜。"
		3: return "沿书库东侧的小径前往钟楼，调查手记，启动钟芯。"
	return "沿渡灯桥去见栞。作出选择前，还可以回去补齐旧事。"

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
	if not can_visit(state.zone):
		state.zone = "station"
	var tile := cell(state.player)
	if not is_open(state.zone, tile):
		state.player = maps[state.zone].spawn.duplicate()
	else:
		state.player = [tile.x, tile.y]
	state.facing = clampi(int(state.facing), 0, 3)
	state.phase = "echo" if flag("lantern") and state.phase == "echo" else "present"
	var unlocked: Array = []
	if raw.get("unlocked_eras") is Array:
		for e: Variant in raw.unlocked_eras:
			if e is String and e in ERAS and e != "present":
				add_unique(unlocked, e)
	if unlocked.is_empty():
		unlocked = ["0716"]
	state.unlocked_eras = unlocked
	var loaded_era := str(raw.get("era", ""))
	if state.phase == "present":
		state.era = "present"
	elif loaded_era in unlocked:
		state.era = loaded_era
	else:
		state.era = str(unlocked[0])
	if not can_end(state.ending):
		state.ending = ""
	return true
