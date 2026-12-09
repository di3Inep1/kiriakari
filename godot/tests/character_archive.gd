extends SceneTree

var game
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", message)

func current_text() -> String:
	var lines := PackedStringArray()
	for node in game.hud.body.find_children("*", "Label", true, false):
		lines.append(node.text)
	return "\n".join(lines)

func press(caption: String) -> void:
	for button: Button in game.hud.overlay.find_children("*", "Button", true, false):
		if button.text == caption and not button.disabled:
			button.pressed.emit()
			return
	check(false, "missing enabled button " + caption)

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	game.gallery.clear()
	var ids := {}
	for entry: Dictionary in CharacterProfiles.ENTRIES:
		check(not ids.has(entry.id), "duplicate profile " + entry.id)
		ids[entry.id] = true
		game.show_profiles(false, entry.id, "echo")
		check(not current_text().contains("【07·17 真相】"), entry.id + " revealed truth early")
		check(current_text().contains("收录结局") == entry.has("truth_bust"), entry.id + " locked Echo")
		await process_frame
	check(ids.size() == 10, "all ten profile entries")
	game.gallery.append("seventeenth")
	for entry: Dictionary in CharacterProfiles.ENTRIES:
		game.show_profiles(false, entry.id)
		var words := current_text()
		check(words.contains(entry.age) and words.contains(entry.outfit), entry.id + " fact sheet")
		if entry.id in ["soma", "aoi"]:
			check(entry.age == "18 岁", entry.id + " confirmed age")
		await process_frame
		for key: String in CharacterProfiles.MEDIA:
			game.show_profiles(false, entry.id, key)
			var photos: Array = game.hud.body.find_children("*", "TextureRect", true, false)
			var expected := 4 if key == "pixel" and entry.id != "child_mio" else 1
			check(photos.size() == expected, "%s %s image count" % [entry.id, key])
			for pic: TextureRect in photos:
				check(pic.texture != null and pic.texture.get_height() > 0, "%s %s missing texture" % [entry.id, key])
			await process_frame
	for id: String in CharacterProfiles.ILLUSTRATED_CAST:
		for series: String in ["illustration", "cover"]:
			var pair := CharacterProfiles.works(series, id)
			check(pair.size() == (4 if id == "mio" else 2), id + " portfolio art count")
			for work: Dictionary in pair:
				var art := load(work.path) as Texture2D
				check(art != null and art.get_width() == 1024 and art.get_height() == 1536, work.path)
	game.gallery.clear()
	game.show_profiles(true)
	press("美术图集")
	press("杂志封面")
	press("澪")
	press("巫女服 · 回望雾灯町")
	press("下一张")
	press("返回图集")
	press("返回美术图集")
	press("群像")
	press("《放学后》 · 手绘版")
	press("下一张")
	var full_art: Array = game.hud.body.find_children("*", "TextureRect", true, false)
	check(full_art.size() == 1 and full_art[0].texture.resource_path.ends_with("group-painterly.jpg"), "switch to painterly spread")
	press("返回图集")
	press("返回人物列表")
	game.show_profiles(true, "asumi")
	game.hud.on_back.call()
	check(game.hud.body.find_children("*", "Button", true, false).size() >= ids.size(), "return to roster")
	game.hud.on_back.call()
	check(game.hud.panel_open, "return to journal")
	if not failed:
		print("PASS: ten profiles, locked art, portfolio art and navigation")
	quit(1 if failed else 0)
