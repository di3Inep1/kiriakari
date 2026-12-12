extends VBoxContainer

const EFFECT := preload("res://scripts/dv_viewfinder.gdshader")
const FULL_WELL := preload("res://content/dv-linear-full.png")
const FULL_WELL_CLIP := "res://content/dv-linear-full.ogv"
const DRY_FOG_CLIP := "res://content/dv-linear-dry-fog.ogv"
const DURATION := 2.6
const INK := Color("#a7c6c9")
const REC := Color("#e78375")

var elapsed := 0.0
var playing := false
var finished := false
var live := false
var recording_now := false
var picture: TextureRect
var video: VideoStreamPlayer
var material_fx: ShaderMaterial
var caption: Label
var clock: Label
var seek: ProgressBar
var tape: AudioStreamPlayer
var play_button: Button
var pause_button: Button
var done_button: Button
var paused_caption := "暂停 · 街南的井"
var instant := false
var sound_enabled := false

static func open(game: Node, title: String) -> GameHUD:
	var hud: GameHUD = game.hud
	hud.panel(title, false, false)
	hud.on_back = hud.close
	return hud

static func shot(hud: GameHUD, host: Container, art: Texture2D, description: String, height: float):
	var viewer = new()
	viewer.name = "DVViewer"
	viewer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.add_child(viewer)
	viewer.build(hud, art, description, height)
	return viewer

func build(hud: GameHUD, art: Texture2D, description: String, height: float) -> void:
	add_theme_constant_override("separation", 4)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", GameHUD.skin(Color("#10191c"), Color("#637980"), 2, 6))
	add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	frame.add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	var indicator := hud.text_label("DV   ·   SP", 12, INK)
	indicator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(indicator)
	clock = hud.text_label("00:00.0", 12, INK)
	clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	bar.add_child(clock)
	picture = TextureRect.new()
	picture.name = "DVPicture"
	picture.texture = art
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = height
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)
	caption = hud.text_label(description, 14, INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(caption)
	set_process(false)

func prepare_motion() -> void:
	if picture.texture != FULL_WELL:
		material_fx = ShaderMaterial.new()
		material_fx.shader = EFFECT
		picture.material = material_fx
		return
	if not ResourceLoader.exists(FULL_WELL_CLIP):
		return
	var clip := load(FULL_WELL_CLIP) as VideoStream
	if clip == null:
		return
	video = VideoStreamPlayer.new()
	video.stream = clip
	# DVPicture displays the decoded texture at the same aspect ratio as the evidence stills.
	video.hide()
	picture.add_child(video)

static func single_height(hud: GameHUD) -> float:
	return clampf(hud.root.size.y - 232.0, 100.0, 280.0)

static func recording(game: Node, title: String, description: String, art: Texture2D, button: String, after: Callable) -> void:
	var hud := open(game, title)
	var viewer = shot(hud, hud.body, art, description, single_height(hud))
	viewer.live = not game.instant_cinematics()
	if viewer.live:
		viewer.prepare_motion()
		if viewer.video:
			viewer.video.loop = true
			viewer.video.play()
	viewer.clock.text = "STBY"
	viewer.set_process(viewer.live)
	var final_take: bool = game.linear_preview.step() == "film"
	hud.option("取消", hud.close, false, hud.footer)
	var trigger := hud.option(button, func():
		if game.in_cutscene:
			return
		if final_take:
			game.score.play_sfx("tick")
			viewer.recording_now = true
			viewer.elapsed = 0.0
			viewer.clock.text = "00:00.0"
			viewer.caption.text = "● REC"
			viewer.caption.add_theme_color_override("font_color", REC)
			hud.footer.hide()
			if not game.instant_cinematics() and ResourceLoader.exists(DRY_FOG_CLIP):
				play_dry_fog_cutoff(game, viewer, hud, after)
			else:
				after.call()
		else:
			hud.close()
			after.call(), false, hud.footer)
	trigger.grab_focus()

static func play_dry_fog_cutoff(game: Node, viewer, hud: GameHUD, after: Callable) -> void:
	var clip := load("res://content/dv-linear-dry-fog.ogv") as VideoStream
	if clip == null:
		after.call()
		return
	viewer.set_process(false)
	viewer.picture.material = null
	var v := VideoStreamPlayer.new()
	v.stream = clip
	v.loop = false
	v.hide()
	viewer.picture.add_child(v)
	game.in_cutscene = true
	game.clear_input()
	hud.on_back = func(): pass
	var release := func(): game.in_cutscene = false
	v.tree_exiting.connect(release, CONNECT_ONE_SHOT)
	var cue_whisper := false
	var cue_static := false
	v.play()
	while v.is_playing():
		var pos := v.stream_position
		var tex := v.get_video_texture()
		if tex and tex.get_width() > 0:
			viewer.picture.texture = tex
		viewer.clock.text = "00:%04.1f" % pos
		if not cue_whisper and pos >= 0.85:
			cue_whisper = true
			game.score.play_sfx("whisper", -4.0)
		if not cue_static and pos >= 2.45:
			cue_static = true
			game.score.play_sfx("static", -3.0)
		await v.get_tree().process_frame
		if not is_instance_valid(v) or not v.is_inside_tree():
			return
	if v.tree_exiting.is_connected(release):
		v.tree_exiting.disconnect(release)
	game.in_cutscene = false
	after.call()

static func playback(game: Node, title: String, art: Texture2D, done_caption: String, after: Callable,
		end_caption := "暂停 · 街南的井", back := Callable(), back_caption := "取消", fact := "") -> void:
	var hud := open(game, title)
	var height := single_height(hud)
	if not hud.desktop_mode and not fact.is_empty():
		height = maxf(100.0, height - hud.body.get_theme_font("font").get_height(GameHUD.TOUCH_FONT_SIZE))
	var viewer = shot(hud, hud.body, art, "暂停 · 街南的井", height)
	viewer.paused_caption = end_caption
	# Reduced motion keeps the recorded rain on its normal timeline.
	if not game.instant_cinematics():
		viewer.prepare_motion()
	viewer.instant = DisplayServer.get_name() == "headless" or not game.is_processing()
	viewer.sound_enabled = game.score.sfx_enabled
	viewer.tape = AudioStreamPlayer.new()
	viewer.tape.stream = GameScore.RAIN
	viewer.tape.volume_db = -12.0
	viewer.add_child(viewer.tape)
	viewer.seek = ProgressBar.new()
	viewer.seek.max_value = DURATION
	viewer.seek.show_percentage = false
	viewer.seek.custom_minimum_size.y = 5
	viewer.seek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewer.add_child(viewer.seek)
	if not fact.is_empty():
		hud.paragraph(fact)
	var go_back: Callable = back if back.is_valid() else hud.close
	hud.on_back = go_back
	hud.option(back_caption, go_back, false, hud.footer)
	viewer.play_button = hud.option("播放", viewer.start_playback, false, hud.footer)
	viewer.pause_button = hud.option("暂停", viewer.toggle_pause, false, hud.footer)
	viewer.pause_button.hide()
	if after.is_valid():
		viewer.done_button = hud.option(done_caption, func():
			if viewer.finished and not viewer.playing:
				hud.close()
				after.call(), true, hud.footer)
		viewer.done_button.hide()
	viewer.play_button.grab_focus()
	hud.size_menu_for_touch()

func start_playback() -> void:
	if playing or pause_button.visible:
		return
	elapsed = 0.0
	finished = false
	playing = true
	play_button.disabled = true
	if is_instance_valid(done_button):
		done_button.disabled = true
		done_button.hide()
	pause_button.text = "暂停"
	pause_button.show()
	pause_button.grab_focus()
	update_playback()
	if instant:
		complete_playback()
		return
	if video:
		picture.texture = FULL_WELL
		if video.paused:
			video.stop()
			video.paused = false
		video.play()
	if sound_enabled:
		tape.play()
	set_process(true)

func toggle_pause() -> void:
	if finished or not pause_button.visible:
		return
	playing = not playing
	pause_button.text = "暂停" if playing else "继续播放"
	tape.stream_paused = not playing
	if video:
		video.paused = not playing
	caption.text = "播放 · ［雨点敲着井棚］" if playing else "暂停 · 录像尚未播放完"
	set_process(playing)

func _process(delta: float) -> void:
	if live:
		elapsed += delta
		update_frame()
	elif playing:
		elapsed = minf(elapsed + delta, DURATION)
		update_playback()
		if elapsed >= DURATION:
			complete_playback()

func update_frame() -> void:
	if video and picture.texture == FULL_WELL and video.stream_position > 0.0:
		var frame := video.get_video_texture()
		if frame and frame.get_width() > 0:
			picture.texture = frame
	elif material_fx:
		material_fx.set_shader_parameter("frame_time", elapsed)
	clock.text = "STBY" if live and not recording_now else "00:%04.1f" % elapsed

func update_playback() -> void:
	update_frame()
	seek.value = elapsed
	caption.text = "播放 · ［雨点敲着井棚］"

func complete_playback() -> void:
	elapsed = DURATION
	update_frame()
	seek.value = DURATION
	playing = false
	finished = true
	if video:
		video.paused = true
	tape.stop()
	tape.stream_paused = false
	set_process(false)
	caption.text = paused_caption
	pause_button.hide()
	play_button.text = "再听一次"
	play_button.disabled = false
	if is_instance_valid(done_button):
		done_button.disabled = false
		done_button.show()
		done_button.grab_focus()
	else:
		play_button.grab_focus()

func _exit_tree() -> void:
	if is_instance_valid(tape):
		tape.stop()

static func comparison(game: Node, title: String, shots: Array) -> Array[Label]:
	var hud := open(game, title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	hud.body.add_child(row)
	var labels: Array[Label] = []
	for data: Array in shots:
		var viewer = shot(hud, row, data[1], data[0], clampf(hud.root.size.y * 0.27, 88.0, 170.0))
		labels.append(viewer.caption)
	hud.option("取消", hud.close, false, hud.footer)
	return labels
