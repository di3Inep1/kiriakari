class_name PlayerProfile
extends RefCounted

const PATH := "user://profile.json"
const FORMAT := "kiriakari-profile"
const VERSION := 2
const SLOT_COUNT := 12
const MAX_BACKUP_LENGTH := 262144
const LEGACY := {"journey": "user://journey.json", "bookmark": "user://bookmark.json",
	"endings": "user://endings.json"}

var data: Dictionary
var maps: Dictionary

func _init(world_maps: Dictionary) -> void:
	maps = world_maps
	var stored: Variant = SaveFile.read(PATH, is_valid)
	if stored is Dictionary:
		data = upgrade(stored)
		return
	data = upgrade({
		"format": FORMAT, "version": 1,
		"journey": SaveFile.read(LEGACY.journey, valid_journey),
		"bookmark": SaveFile.read(LEGACY.bookmark, valid_journey),
		"endings": SaveFile.read(LEGACY.endings, valid_endings)
	})

static func empty_slots() -> Array:
	var slots: Array = []
	slots.resize(SLOT_COUNT)
	slots.fill(null)
	return slots

func upgrade(stored: Dictionary) -> Dictionary:
	if stored.version == VERSION:
		var expanded := stored.duplicate(true)
		expanded.slots.resize(SLOT_COUNT)
		return expanded
	var slots := empty_slots()
	if stored.bookmark != null:
		slots[0] = {"saved_at_ms": 0, "state": stored.bookmark}
	return {"format": FORMAT, "version": VERSION, "journey": stored.journey,
		"slots": slots, "endings": stored.endings if stored.endings != null else []}

func valid_journey(raw: Variant) -> bool:
	return StoryRules.new(maps).restore(raw)

func valid_endings(raw: Variant) -> bool:
	if not raw is Array or raw.size() > StoryRules.ENDINGS.size():
		return false
	var distinct := {}
	for entry: Variant in raw:
		if not entry is String or entry not in StoryRules.ENDINGS or distinct.has(entry):
			return false
		distinct[entry] = true
	return true

func is_valid(raw: Variant) -> bool:
	if not raw is Dictionary or raw.get("format") != FORMAT:
		return false
	if not raw.has_all(["journey", "endings"]) or not valid_endings(raw.endings):
		return false
	if raw.journey != null and not valid_journey(raw.journey):
		return false
	if raw.get("version") == 1:
		return raw.has("bookmark") and (raw.bookmark == null or valid_journey(raw.bookmark))
	if raw.get("version") != VERSION or not raw.get("slots") is Array or raw.slots.size() not in [3, SLOT_COUNT]:
		return false
	for slot: Variant in raw.slots:
		if slot != null and not valid_slot(slot):
			return false
	return true

func valid_slot(slot: Variant) -> bool:
	if not slot is Dictionary or not slot.has_all(["saved_at_ms", "state"]):
		return false
	var timestamp: Variant = slot.saved_at_ms
	return (timestamp is int or timestamp is float) and is_finite(float(timestamp)) \
		and timestamp >= 0 and timestamp < 253402300800000 and valid_journey(slot.state)

func save(next: Dictionary) -> bool:
	if next.get("version") != VERSION or not is_valid(next) or not SaveFile.write(PATH, next, is_valid):
		return false
	data = next.duplicate(true)
	return true

func change(field: String, value: Variant) -> bool:
	var next := data.duplicate(true)
	next[field] = value
	return save(next)

func save_slot(index: int, snapshot: Dictionary) -> bool:
	if index < 0 or index >= SLOT_COUNT:
		return false
	var slots: Array = data.slots.duplicate(true)
	var timestamp := int(Time.get_unix_time_from_system() * 1000.0)
	var recent := most_recent_slot()
	if recent >= 0:
		timestamp = maxi(timestamp, int(slots[recent].saved_at_ms) + 1)
	slots[index] = {"saved_at_ms": timestamp, "state": snapshot}
	return change("slots", slots)

func most_recent_slot() -> int:
	var recent := -1
	for i in SLOT_COUNT:
		var slot: Variant = data.slots[i]
		if slot != null and (recent < 0 or slot.saved_at_ms > data.slots[recent].saved_at_ms):
			recent = i
	return recent

func export_text() -> String:
	return JSON.stringify(data)

func parse_text(exchange: String) -> Dictionary:
	if exchange.length() > MAX_BACKUP_LENGTH:
		return {}
	var parser := JSON.new()
	if parser.parse(exchange) != OK or not is_valid(parser.data):
		return {}
	var incoming := upgrade(parser.data)
	if incoming.journey == null and incoming.slots.all(func(slot: Variant): return slot == null) and incoming.endings.is_empty():
		return {}
	return incoming

func merge(incoming: Dictionary) -> bool:
	if not is_valid(incoming):
		return false
	incoming = upgrade(incoming)
	var next := data.duplicate(true)
	if incoming.journey != null:
		next.journey = incoming.journey
	for i in SLOT_COUNT:
		if incoming.slots[i] != null:
			next.slots[i] = incoming.slots[i]
	for ending: String in incoming.endings:
		if ending not in next.endings:
			next.endings.append(ending)
	return save(next)
