extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, label: String) -> void:
	if not condition:
		failed = true
		printerr("FAIL: " + label)
	else:
		print("PASS: " + label)

func stage_matches(hud: GameHUD, deck: Control) -> bool:
	return absf(hud.stage_bottom() * root.get_visible_rect().size.y - deck.get_global_rect().position.y) < 1.0

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.score.set_enabled(false)
	var hud: GameHUD = game.hud
	var map: MapView = game.map
	var rules: StoryRules = game.rules
	rules.reset()
	rules.state.linear_step = "arrival"
	game.reposition()
	game.refresh()
	hud.close()
	require(hud.linear_mode, "Refreshing a linear game selects the compact HUD")
	hud.set_desktop_mode(true)
	hud.set_dock_status("找到同伴，问问他们关于雾灯町的消息。")
	hud.set_hint("调查窗边的旧书")
	await process_frame
	var explore_bottom := hud.stage_bottom()
	require(stage_matches(hud, hud.play_dock) and explore_bottom > GameHUD.STAGE_SPLIT,
		"Desktop linear exploration exposes more of the map and reports its actual edge")
	require(not hud.phase.visible and hud.inspect.get_global_rect().end.y <= hud.play_dock.get_global_rect().end.y,
		"The compact deck fits its action and hides the phase button")
	hud.set_desktop_mode(false)
	await process_frame
	require(stage_matches(hud, hud.play_dock) and hud.stick.visible and hud.stage_bottom() < explore_bottom
		and hud.stick.get_global_rect().end.y <= hud.play_dock.get_global_rect().end.y,
		"Touch exploration keeps the stick within the compact deck")
	hud.set_desktop_mode(true)
	hud.panel("澪", true, false, false)
	hud.paragraph("这是需要读完的长篇对话。".repeat(100))
	hud.option("继续", func(): pass, false, hud.footer)
	await process_frame
	await process_frame
	require(stage_matches(hud, hud.dialog_card) and hud.stage_bottom() < GameHUD.LINEAR_DIALOG_SPLIT,
		"Long dialogue expands and reports the fitted deck edge")
	game.playing = true
	game._process(0.0)
	game.playing = false
	require(is_equal_approx(float(map.atmosphere.get_shader_parameter("stage_bottom")), hud.stage_bottom())
		and absf(map.camera.offset.y * map.camera.zoom.y * 2.0 - root.get_visible_rect().size.y * (1.0 - hud.stage_bottom())) < 1.0,
		"Camera and atmosphere use the same fitted dialogue stage")
	hud.close()
	await process_frame
	require(is_equal_approx(hud.stage_bottom(), explore_bottom), "Closing dialogue restores the exploration stage")
	var inspect_marker: Sprite2D
	var exit_marker: Sprite2D
	for marker: Sprite2D in map.markers.values():
		if marker.get_meta("is_exit", false):
			exit_marker = marker
		elif not marker.has_meta("save_marker"):
			inspect_marker = marker
	require(is_instance_valid(inspect_marker) and is_instance_valid(exit_marker), "Classroom has inspection and exit markers")
	if is_instance_valid(inspect_marker) and is_instance_valid(exit_marker):
		map.set_focus("", Vector2i.ZERO)
		map.update_view(Vector2(-10, -10), game.facing, -1.0, rules, 0.0)
		require(not inspect_marker.visible and exit_marker.visible, "Distant inspection markers hide but exits stay visible")
		var nearby_cell := Vector2(StoryRules.cell(inspect_marker.get_meta("interaction_cells")[0]))
		map.update_view(nearby_cell, game.facing, -1.0, rules, 0.0)
		require(inspect_marker.visible and is_equal_approx(inspect_marker.self_modulate.a, 0.68),
			"Nearby inspection markers stay visible without pulsing")
		rules.state.erase("linear_step")
		map.update_view(Vector2(-10, -10), game.facing, -1.0, rules, 0.0)
		require(inspect_marker.visible, "The original route retains distant inspection markers")
	hud.set_linear_mode(false)
	require(is_equal_approx(hud.stage_bottom(), GameHUD.STAGE_SPLIT) and hud.phase.visible,
		"Returning to the original route restores its split and phase button")
	game.free()
	quit(1 if failed else 0)
