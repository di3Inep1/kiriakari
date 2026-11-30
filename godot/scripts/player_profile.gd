class_name PlayerProfile
extends RefCounted

const PATH := "user://profile.json"
const FORMAT := "kiriakari-profile"
const VERSION := 1
const MAX_BACKUP_LENGTH := 65536
const LEGACY := {"journey": "user://journey.json", "bookmark": "user://bookmark.json",
	"endings": "user://endings.json"}

var data: Dictionary
var maps: Dictionary

func _init(world_maps: Dictionary) -> void:
	maps = world_maps
	var stored: Variant = SaveFile.read(PATH, is_valid)
	if stored is Dictionary:
		data = stored
		return
	data = {
		"format": FORMAT, "version": VERSION,
		"journey": SaveFile.read(LEGACY.journey, valid_journey),
		"bookmark": SaveFile.read(LEGACY.bookmark, valid_journey),
		"endings": SaveFile.read(LEGACY.endings, valid_endings)
	}
	if data.endings == null:
		data.endings = []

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
	if not raw is Dictionary or raw.get("format") != FORMAT or raw.get("version") != VERSION:
		return false
	if not raw.has_all(["journey", "bookmark", "endings"]):
		return false
	for field: String in ["journey", "bookmark"]:
		if raw[field] != null and not valid_journey(raw[field]):
			return false
	return valid_endings(raw.endings)

func save(next: Dictionary) -> bool:
	if not is_valid(next) or not SaveFile.write(PATH, next, is_valid):
		return false
	data = next.duplicate(true)
	return true

func change(field: String, value: Variant) -> bool:
	var next := data.duplicate(true)
	next[field] = value
	return save(next)

func export_text() -> String:
	return JSON.stringify(data)

func parse_text(exchange: String) -> Dictionary:
	if exchange.length() > MAX_BACKUP_LENGTH:
		return {}
	var parser := JSON.new()
	if parser.parse(exchange) != OK or not is_valid(parser.data):
		return {}
	var incoming: Dictionary = parser.data
	if incoming.journey == null and incoming.bookmark == null and incoming.endings.is_empty():
		return {}
	return incoming

func merge(incoming: Dictionary) -> bool:
	if not is_valid(incoming):
		return false
	var next := data.duplicate(true)
	for field: String in ["journey", "bookmark"]:
		if incoming[field] != null:
			next[field] = incoming[field]
	for ending: String in incoming.endings:
		if ending not in next.endings:
			next.endings.append(ending)
	return save(next)
