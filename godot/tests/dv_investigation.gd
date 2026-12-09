extends "res://tests/linear_cinematics.gd"

const DVViewer := preload("res://scripts/dv_viewer.gd")

func active_viewer():
	return game.hud.overlay.find_child("DVViewer", true, false)

func rendered_picture() -> PackedByteArray:
	await RenderingServer.frame_post_draw
	var picture := game.hud.overlay.find_child("DVPicture", true, false) as TextureRect
	var image := root.get_texture().get_image()
	var ratio := Vector2(image.get_size()) / root.get_visible_rect().size
	var rect := picture.get_global_rect()
	# Sample only the middle of the picture (no HUD or timecode).
	var center := Rect2i(Vector2i((rect.position + rect.size * 0.40) * ratio), Vector2i(rect.size * 0.20 * ratio))
	return image.get_region(center).get_data()

func playback_controls() -> void:
	fixture("dry_well", "town", "0715", {"prologueDone": true, "townReached": true,
		"linearFirstRecording": true, "linearPhotoTouched": true})
	game.score.set_sfx_enabled(true)
	game.linear_preview.interact("well")
	if not await drain_dialogue() or not press("播放"):
		return
	var viewer = active_viewer()
	var tape: AudioStreamPlayer = viewer.tape
	var video: VideoStreamPlayer = viewer.video
	if not require(is_instance_valid(video) and video.stream is VideoStreamTheora
		and video.stream.resource_path == DVViewer.FULL_WELL_CLIP, "Story opens the shipped well film"):
		return
	if not await wait_for(func(): return viewer.picture.texture == video.get_video_texture(), "DV picture displays decoded frames"):
		return
	var frame_a := await rendered_picture()
	await create_timer(0.35).timeout
	var frame_b := await rendered_picture()
	if not require(frame_a != frame_b and video.is_playing() and video.stream_position > 0.0 and tape.playing and viewer.elapsed > 0.0,
		"Real window renders changing DV picture pixels while playing"):
		return
	if not press("暂停"):
		return
	var paused_time: float = viewer.elapsed
	var paused_position := video.stream_position
	var paused_frame := await rendered_picture()
	await create_timer(0.40).timeout
	var later_frame := await rendered_picture()
	require(is_equal_approx(viewer.elapsed, paused_time) and paused_frame == later_frame and tape.stream_paused
		and video.paused and is_equal_approx(video.stream_position, paused_position)
		and not button("对照井口").visible and button("对照井口").disabled,
		"Pause freezes image, tape and progression gate")
	if not press("继续播放"):
		return
	await create_timer(0.25).timeout
	require(viewer.elapsed > paused_time and not tape.stream_paused and video.stream_position > paused_position, "Resume continues from the paused time")
	if not press("取消"):
		return
	require(not game.hud.panel_open and not video.is_playing() and not tape.playing and not rules.flag("linearRainReplayed"),
		"Cancel stops video and rain immediately without committing evidence")
	await process_frame
	require(not is_instance_valid(viewer) and not saved_state().get("flags", {}).get("linearRainReplayed", false),
		"Canceled playback is discarded and does not affect saved progress")
	game.linear_preview.interact("well")
	if not await drain_dialogue():
		return
	game.score.set_sfx_enabled(false)
	# Reopen so the viewer uses the current SFX setting.
	game.handle_back()
	game.linear_preview.replay_well()
	if not press("播放"):
		return
	viewer = active_viewer()
	video = viewer.video
	var started := Time.get_ticks_msec()
	await create_timer(0.3).timeout
	require("雨点敲着井棚" in viewer.caption.text and not viewer.tape.playing,
		"Muted playback still describes recorded rain")
	if not await wait_for(func(): return button("对照井口").visible, "Muted recording reaches completion"):
		return
	require(Time.get_ticks_msec() - started >= 2450 and not rules.flag("linearRainReplayed"),
		"Full playback is required even with muted sound")
	var end_frame := await rendered_picture()
	var end_position := video.stream_position
	await create_timer(0.18).timeout
	var held_frame := await rendered_picture()
	require(video.paused and end_frame == held_frame and end_position > 2.0
		and is_equal_approx(video.stream_position, end_position), "Playback holds on the final evidence frame")
	if not press("再听一次"):
		return
	require(not button("对照井口").visible and button("对照井口").disabled, "Replay resets completion gate")
	await create_timer(0.25).timeout
	require(video.is_playing() and not video.paused and video.stream_position < end_position
		and viewer.picture.texture == video.get_video_texture(), "Replay restarts the decoded film from the beginning")
	if not await wait_for(func(): return button("对照井口").visible, "Replay completes") or not press("对照井口"):
		return
	require(rules.flag("linearRainReplayed") and saved_state().get("flags", {}).get("linearRainReplayed", false),
		"Only explicit confirmation commits playback evidence")
	var pictures: Array[Node] = game.hud.overlay.find_children("DVPicture", "TextureRect", true, false)
	if not require(pictures.size() == 2 and pictures[0].texture == DVViewer.FULL_WELL
		and pictures[1].texture == LinearPreview.DRY_WELL
		and game.hud.overlay.find_children("*", "VideoStreamPlayer", true, false).is_empty(), "Comparison uses the original registered stills"):
		return
	if not press("水面反光"):
		return
	var picture := game.hud.overlay.find_child("DVPicture", true, false) as TextureRect
	var extent := picture.texture.get_size() * minf(picture.size.x / picture.texture.get_width(), picture.size.y / picture.texture.get_height())
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.position = (picture.size - extent) * 0.5 + extent * Vector2(0.52,0.85)
	picture.gui_input.emit(tap)
	if not require(is_instance_valid(button("井水和井绳")), "Selecting the matching chipped stone in the image reaches the second comparison"):
		return
	require(button("确认物证").disabled and not rules.flag("linearComparedWell"), "Matching the well still requires an account of what changed")
	if not press("井水和井绳") or not press("确认物证") or not await drain_dialogue():
		return
	require(rules.flag("linearComparedWell"), "Comparison completes on explicit confirmation")
	game.show_journal()
	var replay: Button
	for node: Node in game.hud.overlay.find_children("*", "Button", true, false):
		if node.tooltip_text == "回看 · 涨水的井 · DV":
			replay = node as Button
			break
	if not require(is_instance_valid(replay), "Journal exposes the recorded evidence"):
		return
	replay.pressed.emit()
	if not press("播放"):
		return
	viewer = active_viewer()
	var journal_tape: AudioStreamPlayer = viewer.tape
	video = viewer.video
	if not await wait_for(func(): return viewer.picture.texture == video.get_video_texture() and video.stream_position > 0.1, "Journal plays the same well film"):
		return
	if not press("返回手记"):
		return
	require(game.hud.panel_open and active_viewer() == null and not journal_tape.playing and not video.is_playing()
		and rules.flag("linearComparedWell"), "Journal uses the same viewer and returns without changing progress")

func recording_preview() -> void:
	fixture("bucket_search", "town", "0716", {"prologueDone": true, "townReached": true, "linearCheckedRope": true})
	game.linear_preview.interact("well")
	await process_frame
	var viewer = active_viewer()
	if not require(is_instance_valid(viewer) and viewer.live and viewer.clock.text == "STBY", "Full well has live recording preview"):
		return
	var video: VideoStreamPlayer = viewer.video
	if not require(is_instance_valid(video) and video.loop, "Live full-well shot uses the looping film"):
		return
	if not await wait_for(func(): return viewer.picture.texture == video.get_video_texture() and video.stream_position > 1.5, "Live view shows the falling drop"):
		return
	require(viewer.clock.get_line_count() == 1, "STBY fits on one line in the live viewfinder")
	await capture_investigation("well-dv-live")
	if not await wait_for(func(): return video.stream_position < 0.5 and video.is_playing(), "Live preview loops back to the beginning"):
		return
	if not press("取消"):
		return
	require(not video.is_playing() and not rules.flag("linearFirstRecording") and not game.hud.panel_open, "Canceling preview does not record evidence")
	fixture("film", "town", "0715", {"prologueDone": true, "townReached": true, "linearFirstRecording": true})
	game.linear_preview.interact("well")
	await process_frame
	viewer = active_viewer()
	if not require(is_instance_valid(viewer) and viewer.video == null and viewer.picture.texture == LinearPreview.DRY_WELL, "Dry well preview does not add rain"):
		return
	if not press("录制"):
		return
	await wait_for(func(): return rules.in_fog_hunt(), "Second recording still enters the fog sequence")

func reduced_motion_playback() -> void:
	fixture("calendar", "town-workshop", "0715", {"prologueDone": true, "townReached": true, "linearFirstRecording": true})
	game.reduced_motion = true
	game.score.set_sfx_enabled(true)
	game.linear_preview.calendar()
	if not press("播放"):
		return
	var viewer = active_viewer()
	var still := await rendered_picture()
	await create_timer(0.35).timeout
	var later := await rendered_picture()
	require(viewer.video == null and viewer.picture.texture == DVViewer.FULL_WELL and still == later
		and viewer.tape.playing and "雨点敲着井棚" in viewer.caption.text and not viewer.done_button.visible,
		"Reduced motion holds the original image while the rain and caption play")
	if not await wait_for(func(): return viewer.finished, "Reduced-motion playback reaches its evidence gate"):
		return
	require(is_equal_approx(viewer.elapsed, DVViewer.DURATION) and viewer.done_button.visible
		and not viewer.tape.playing and not rules.flag("linearRainReplayed"), "Reduced motion still requires explicit confirmation")
	game.handle_back()
	game.reduced_motion = false

func run() -> void:
	var user_dir := OS.get_user_data_dir().replace("\\", "/")
	if not require("/qa-cinematics-" in user_dir and not FileAccess.file_exists(LinearPreview.SAVE_PATH), "Fresh QA directory: " + user_dir) \
		or not require(DisplayServer.get_name() != "headless" and Engine.time_scale == 1.0, "Real window at normal time"):
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	rules = game.rules
	AudioServer.set_bus_mute(0, true)
	game.score.set_enabled(false)
	await playback_controls()
	if not failed:
		await recording_preview()
	if not failed:
		await reduced_motion_playback()
	game.free()
	quit(1 if failed else 0)
