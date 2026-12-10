extends RefCounted

const ID := "prologue-mio-room"
const ART := "res://content/mio-room-64.png"
const PHONE := "res://content/mio-room-phone.png"
const BAG := "res://content/mio-room-satchel.png"
const IMPRESSION := preload("res://content/mio-room-cord.png")
const MEMORY_SHADER := preload("res://scripts/mio_memory.gdshader")
const Terraces := preload("res://scripts/village_terraces.gd")
const SIZE := Vector2i(10, 7)
const SPAWN := [4, 4]
const DOOR := Vector2i(4, 6)
const DESK := Rect2i(1, 2, 3, 2)
const BED := Rect2i(7, 2, 2, 3)

static func install(maps: Dictionary, zones: Dictionary) -> void:
	var tiles := []
	var solids := []
	for y in SIZE.y:
		for x in SIZE.x:
			tiles.append([x, y, 0, x, y])
			var cell := Vector2i(x, y)
			var open := cell == DOOR or (Rect2i(1, 2, 8, 4).has_point(cell)
				and not DESK.has_point(cell) and not BED.has_point(cell))
			solids.append(int(not open))
	maps[ID] = {"width":SIZE.x, "height":SIZE.y, "spawn":SPAWN, "solids":solids, "gates":[],
		"tilemap":{"tile_size":64, "sources":[{"id":0, "atlas":ART.get_file().get_basename()}],
			"layers":[{"name":"MioRoom", "z":-6, "cells":tiles}]},
		"water":[], "scenery":[], "buildings":[], "lights":[], "props":[
			{"id":"room-handset", "art":PHONE.get_file().get_basename(), "at":[106,75],
				"extent":[8,14], "depth":123, "hideWhenFlag":"linearRoomTextRead"},
			{"id":"room-satchel", "art":BAG.get_file().get_basename(), "at":[235,106],
				"extent":[41,32], "depth":157, "hideWhenFlag":"linearRoomPacked"}]}
	var door := Terraces.point("go-prologue-train", "房门 · 去始发站", DOOR.x, DOOR.y, "exit")
	var phone := Terraces.point("room-phone", "书桌上的手机", 3, 3, "inspect")
	phone.focusAt = [110, 82]
	phone.focusOnArt = true
	var bag := Terraces.point("room-bag", "床脚的书包", 7, 4, "inspect")
	bag.cells.append([8, 4])
	bag.focusAt = [255, 121]
	bag.focusOnArt = true
	var book := Terraces.point("room-bookmark", "夹着花的练习册", 2, 3)
	book.cells.append([1, 3])
	var rabbit := Terraces.point("room-rabbit", "枕边的布兔", 7, 2)
	zones[ID] = {"name":"澪的房间", "sub":"", "spawn":SPAWN, "arrivalFacing":{"prologue-school":3},
		"objects":[phone, bag, book, rabbit, door]}
	zones["prologue-train"].arrivalFacing[ID] = 2

static func zone_overlay(zone: Dictionary, flags: Dictionary) -> Dictionary:
	var result := zone.duplicate(true)
	var read: bool = flags.get("linearRoomTextRead", false)
	var packed: bool = flags.get("linearRoomPacked", false)
	for obj: Dictionary in result.objects:
		match obj.action:
			"room-phone":
				if read:
					obj.name = "窗下的书桌"
					obj.mark = "scenery"
					obj.focusOnArt = false
			"room-bag":
				if not read or packed:
					obj.mark = "scenery"
				if packed:
					obj.name = "床脚的薄被"
					obj.focusOnArt = false
			"go-prologue-train":
				if not packed:
					obj.mark = "scenery"
	return result

static func enter(game: Node) -> void:
	game.change_viewpoint(func(): game.change_zone(ID, Vector2i(-1, -1), true), func():
		game.score.play_sfx("tick", -3.0, 0.0)
		game.note("澪把叠好的手帕放在床沿。窗下的手机轻轻响了一声。"),
		0.0, "当晚　22:40\n澪的房间")

static func interact(game: Node, action: String) -> bool:
	var rules = game.rules
	match action:
		"room-phone":
			if rules.flag("linearRoomTextRead"):
				game.note("手机已经收进口袋。纱夜说，会在站台上给她留个位置。")
			else:
				hide_prompt(game, action)
				game.talk([
					["纱夜 · 短信", "你的伞我带着呢。你上站台就能看见我，我给你留个位置。"],
					["澪 · 短信", "知道了。你吃过晚饭没？半个饭团可不算。"],
					["纱夜 · 短信", "吃过了。你回得这么快，书包是不是还没收？"],
					["澪 · 短信", "……这就收。"],
				], func():
					rules.state.flags.linearRoomTextRead = true
					game.changed())
		"room-bag":
			if rules.flag("linearRoomPacked"):
				game.note("书包已经背好了。薄被上还压着一道浅浅的印子。")
			elif not rules.flag("linearRoomTextRead"):
				game.talk([["澪", "万一换地方碰头呢。先看一眼手机。"]])
			else:
				pack(game)
		"room-bookmark":
			game.talk([["", "摊开的练习册里夹着一朵压平的蓝花，笔就放在左手边。"],
				["澪", "纱夜说压过就没颜色了。等回学校，把这页翻给她看。"]])
		"room-rabbit":
			game.talk([["", "枕边的布兔歪着一只耳朵。耳根有几针浅紫色的线。"],
				["澪", "一个人住的头一晚，睡不着，就起来给你补耳朵。……算了，歪一点也挺好。"]])
		"go-prologue-train":
			if rules.flag("linearRoomPacked"):
				game.linear_preview.depart_for_station()
			else:
				game.talk([["澪", "水和手帕还没装呢。" if rules.flag("linearRoomTextRead") else "手机刚刚响了。看看是谁找我。"]])
		_:
			return false
	return true

static func hide_prompt(game: Node, action: String) -> void:
	game.map.set_focus("", Vector2i.ZERO)
	game.map.focus_ring.modulate.a = 0.0
	var marker: Sprite2D = game.map.markers.get(action)
	if marker:
		marker.modulate.a = 0.0

static func pack(game: Node) -> void:
	hide_prompt(game, "room-bag")
	game.talk([
		["", "澪把水和手帕装进书包。拉链上的红绳松了，她把绳头绕在指间。"],
		["", "一截白袖。那只手停在半个绳结上，等她接过去。"],
		["", "楼下有辆车开过去。澪低头，绳子的另一头还捏在自己手里。"],
		["澪", "对了，从这里穿过去。"],
	], func():
		game.rules.state.flags.linearRoomPacked = true
		game.changed(), func(line: int):
			if line == 1:
				show_memory(game)
			elif line == 2:
				game.score.play_sfx("passing_car"))

static func show_memory(game: Node) -> void:
	var picture: TextureRect = game.hud.show_dialogue_still(IMPRESSION)
	var effect := ShaderMaterial.new()
	effect.shader = MEMORY_SHADER
	var still: bool = game.instant_cinematics()
	effect.set_shader_parameter("still", still)
	picture.material = effect
	if not still:
		picture.modulate.a = 0.0
		picture.create_tween().tween_property(picture, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
