extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func shot(shot_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image:
		var prefix := "wide-" if "--wide" in OS.get_cmdline_user_args() else ""
		image.save_png(ProjectSettings.globalize_path("res://build/" + prefix + shot_name + ".png"))

func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.score.set_enabled(false)
	game.gallery.clear()
	await create_timer(.18).timeout
	await shot("land-opening")
	await create_timer(.7).timeout
	await shot("land-title")

	game.start_fresh()
	await shot("land-dialog")
	game.hud.close()
	await process_frame
	await process_frame
	await shot("land-play")

	var keys: Array = StoryRules.ITEMS.keys()
	for index in range(min(4, keys.size())):
		game.rules.state.items.append(keys[index])
	game.show_bag()
	await shot("land-bag")

	game.show_item("guideLamp")
	await shot("land-item")

	game.show_cg("ignition")
	await shot("land-cg")

	game.hud.close()
	game.show_journal()
	await shot("land-journal")

	game.hud.close()
	game.show_map()
	await shot("land-map")

	game.hud.close()
	game.show_pause()
	await shot("land-pause")

	game.hud.close()
	game.show_choices()
	await shot("land-choices")
	quit(0)
