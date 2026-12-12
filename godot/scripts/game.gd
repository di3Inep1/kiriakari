extends Node2D

const SAVE_PATH := "user://journey.json"
const GALLERY_PATH := "user://endings.json"
const PREF_PATH := "user://preferences.json"
const PROFILE_FIELDS := {SAVE_PATH: "journey", GALLERY_PATH: "endings"}
const PORTRAITS := preload("res://content/portraits.png")
const LinearInventory := preload("res://scripts/linear_inventory.gd")
const REVEALED_PORTRAIT := preload("res://content/portrait-mio-revealed.png")
const PORTRAIT_EXPRESSIONS := {
	"worried": preload("res://content/portraits-worried.png"),
	"startled": preload("res://content/portraits-startled.png")
}
const AOI_PORTRAITS := {
	"": preload("res://content/portrait-aoi.png"),
	"worried": preload("res://content/portrait-aoi-worried.png"),
	"startled": preload("res://content/portrait-aoi-startled.png")
}
const SPEAKERS := ["澪", "栞", "莲", "凪婆婆", "阿澄", "陆", "苍真", "纱夜", "葵", "「栞」"]
const MOVE_TIME := .145
const SLIDE_HOLD_TIME := .08
const WALK_SAVE_INTERVAL := 7.0
const CG := {
	"prologueSaya": ["半个饭团", "cg-prologue-saya", ""],
	"linearPhoto": ["坡顶的旧照片", "cg-village-photo", "树后面露出一角红屋顶。"],
	"linearCalendar": ["灯骨下的旧历页", "cg-linear-torn-page", "墙上是十六号。撕下来的十五号垫在灯骨底下。"],
	"linearCharm": ["石沿下的挂饰", "cg-linear-charm", "葵从水里提起一条快要烂断的带子。"],
	"linearAoiPromise": ["再回去一次", "cg-linear-aoi-promise", "南巷的暗檐下，葵低头攥着挂饰。"],
	"linearAoiWarning": ["林间的警告", "cg-linear-aoi-warning", "葵把手机递到同伴面前。"],
	"linearAoiLastPromise": ["巷口寻人", "cg-linear-aoi-last-promise", "葵记得灯还亮着的巷口。她从桥头回来，一路在找陆。"],
	"linearThreeRemain": ["灯下只剩三人", "cg-linear-ch3-three-remain", "三人站在旧落石前。"],
	"linearWorkshop": ["灯铺避雨", "cg-nagi-saya-mio-lantern-workshop", "凪婆婆把干布递给纱夜，澪按住了桌上的灯纸。"],
	"prologueClassroom": ["放学后的约定", "cg-prologue-classroom", "夕阳落在旧地图上，五个人约好在站台见。"],
	"prologueTrain": ["23:59 的末班车", "cg-prologue-train", "电车驶入浓雾的那一秒，所有人的手表一起停住了。"],
	"ignition": ["第一簇火", "cg-first-flame", "这一次，是你亲手护住了灯火。"],
	"photo": ["长椅上的约定", "cg-sisters-platform", "如果迷了路，就在原地等我。"],
	"crane": ["纸鹤的愿望", "cg-crane-wish", "那时，她说的以后，也包括她自己。"],
	"shrine": ["归舟之歌", "cg-shrine-promise", "不着急，先护住这一点火。"],
	"tape": ["没说完的春天", "cg-archive-confession", "我不是不怕。我也想活着看你长大。"],
	"wellDiscovery": ["溢满水井的异物", "cg-well-discovery", "水滴顺着挂饰往下淌，带子一捏就散了。"],
	"rikuDvGlitch": ["取景器里的双子照", "cg-riku-dv-glitch", "陆把画面停在那张发黄的合照上。"],
	"aoiWarningVideo": ["雨中巫女的警告", "cg-aoi-warning-video", "雨声太大，手机只录下了半句话。"],
	"rockslideRibbon": ["落石下的缎带", "cg-rockslide-ribbon", "一点蓝光从石缝深处照在葵的发带上。"],
	"somaDeduction": ["苍真的笔记", "cg-soma-deduction", "苍真把几个日期抄在了同一页。"],
	"corridorSpeaker": ["断电广播里的绝响", "cg-corridor-speaker", "电源线早已被剪断的走廊喇叭骤然泛起红光，纱夜在崩溃的哭喊声中缩进了阴影。"],
	"broadcastSeal": ["红灯未熄的密室", "cg-broadcast-seal", "调音台的红灯还亮着。碎眼镜就在灯下。"],
	"renConfession": ["七年的缄默", "cg-ren-confession", "绯灰晨雾下，莲死死攥紧冰冷的检票钳，终于说出了那句压在心底七年的真相。"],
	"escapeWitness": ["幸存者的证言", "cg-escape-witness", "纱夜靠在你肩上。直到列车开动，她才松了一口气。"],
	"trueEnding": ["时之茧 · 破茧", "cg-true-ending", "薄雾尽头的长桥上，你背着手，从容跟上了她的脚步。"],
	"names": ["河畔的姓名", "cg-river-stele-empty", "石座上空着。"],
	"sayaRibbon": ["石座上的发饰", "cg-river-stele-ribbon", "灰青色的发饰留在了石座上。"]
}
const LOCKS := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
const KEYS := [KEY_S, KEY_A, KEY_D, KEY_W]
const ARROWS := [KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_UP]
const BAG_DESCRIPTIONS := {
	"guideLamp": "姐姐留下的引灯。点亮后，可以照见小镇的旧事。",
	"lockerKey": "从站房矮柜铜钩上取下的黄铜小钥匙，柄上刻着「保线」。",
	"dryMatches": "油纸包里还有干燥的火柴，可以点燃引灯。",
	"redThread": "线细而结实，和婆婆纸灯上松开的那一截是同一种红色。",
	"waterJar": "从街南石井提上来的清水。小罐一晃，能听见水响。",
	"ricePaste": "刚调开的米糊。刷过薄薄一层，灯纸还能透光。",
	"oldParcel": "红麻绳下压着姐姐写的标签：「东南旧灯铺 · 阿澄收」。",
	"routeCard": "阿澄交托的旧镇送灯路线图。",
	"ticket0716": "泛黄的硬纸车票，印着「0716 · 雾灯祭典专列」。票角还没剪过。",
	"wellBucket": "从干井底拉上来的旧木桶。提梁上的麻绳还结实，桶里有一圈旧水痕。"
}
const BAG_CAPTIONS := ["引灯", "黄铜钥匙", "防潮火柴", "红线", "清水", "米糊", "旧包裹", "路线图", "0716车票", "旧木桶"]
const ARRIVAL_STORIES := {
	"prologue-train": "山间小雨斜斜打在复古车厢的玻璃上。车灯偶尔轻微发颤，整节车厢只有你们五个人——车窗外黑压压的杉林正一点点被白雾吞没。",
	"town": "雾气低低贴着青石板。明明是荒废了七年的街巷，屋檐下却像是刚才还有人提着灯走过——西侧灯铺里亮着一星微火，北边通往神社的参道淹在暗雾里。",
	"shrine": "鸟居后的四盏祭灯全都黑着。石狐在雾里静静盯着参道，左侧绘马架被雨打得发暗，隐约透出一片刺眼的红墨。\n空气冷得不像七月。总觉得有什么声音，正隔着杉树林在叫我的名字。",
	"shrine-hall": "推开厚重的木门，拜殿里弥漫着陈年香火与冷杉的气味。正中神镜在微弱烛光里泛着冷泽，右侧漆木衣桁上静静挂着一套红白巫女服——看着那抹朱红，后颈骤然生出一阵说不出的寒意。",
	"archive": "书库里亮着一盏灯，几本簿册摊在桌上。西侧半掩的门后，传来空走廊里的风声。",
	"school-corridor": "脚下的旧木地板发出细碎呻吟。长廊一侧的高窗被夜雨冲刷得一片青白，三扇旧教室门依次排开——最东侧广播室的木门外，竟被人用粗木条、锈铁锁与发黄封条死死钉封着。",
	"school-classroom": "积灰的木桌整整齐齐排在冷寂的雨夜里。靠窗那张旧桌泛着淡淡月光，黑板上被人用红粉笔疯狂划过的痕迹在暗处显得格外刺眼。",
	"school-infirmary": "消毒水与发霉布帘的气息扑面而来。两张白铁病床静静立在阴影里，北墙的裂纹全身镜正对着门口，仿佛随时会映出另一个人的脸。",
	"school-broadcast": "门轴轻轻响了一声。总控台立在窗下，录音键旁亮着一粒红灯。",
	"tower-trail": "林间石阶湿滑得发青。雾气越往高处越浓，风里混着一阵极轻、却始终没有停下的金属摩擦声——像是高塔里有什么东西，一直卡在最后一秒。",
	"tower": "哥特石壁把外头的雨声隔成沉闷的回响。正中央的巨大钟芯死死停在 23:59，链条和配重在暗处悬着，仿佛只要轻轻碰一下，七年前那一夜就会重新砸下来。",
	"river": "浓雾终于散开。漆黑的河面上浮满幽幽微光的纸灯，桥的另一端，姐姐像七年前那样提着一盏灯，静静望着这边。\n我知道，这一次她等的，不再是一句「救救我」。"
}

var content: Dictionary
var story: Dictionary
var rules: StoryRules
var profile: PlayerProfile
var map := MapView.new()
var game_viewport := SubViewport.new()
var hud := GameHUD.new()
var score := GameScore.new()
var actions: StoryActions
var linear_preview: LinearPreview
var puzzles: PuzzlePanel
var playing := false
var app_paused := false
var paused_audio: Array[AudioStreamPlayer] = []
var quit_confirmation: ConfirmationDialog
var reduced_motion := false
var preferences_save_failed := false
var from := Vector2i.ZERO
var destination := Vector2i.ZERO
var progress := -1.0
var facing := 0
var kbd_axis := Vector2i.ZERO
var kbd_pending := Vector2i.ZERO
var slide_axis := Vector2i.ZERO
var slide_hold := 0.0
var held_keys: Array[int] = []
var queued_inspection := ""
var walk_save_elapsed := 0.0
var walk_save_dirty := false
var gallery: Array = []
var active_dialogue: Array = []
var dialogue_at := 0
var after_dialogue := Callable()
var on_dialogue_line := Callable()
var cinematic_dialogue := false
var focused := {}
var sitting := false
var in_cutscene := false
var cutscene_token := 0
var viewpoint_cover: ColorRect
var viewpoint_fade: Tween

func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(request_window_close)
	content = JSON.parse_string(FileAccess.get_file_as_string("res://content/world.json"))
	story = content.story
	preload("res://scripts/village_terraces.gd").install(content.maps, story.zones)
	StoryRules.Campus.install(content.maps, story.zones)
	preload("res://scripts/classroom.gd").install(content.maps)
	StoryRules.MioRoom.install(content.maps, story.zones)
	preload("res://scripts/night_train.gd").install(content.maps)
	preload("res://scripts/station_art.gd").install(content.maps)
	rules = StoryRules.new(content.maps, story.zones)
	profile = PlayerProfile.new(content.maps)
	actions = StoryActions.new(self)
	linear_preview = LinearPreview.new(self)
	puzzles = PuzzlePanel.new(self)
	game_viewport.name = "GameViewport"
	game_viewport.size = Vector2i(1280, 720)
	game_viewport.disable_3d = true
	game_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game_viewport.gui_disable_input = true
	add_child(game_viewport)
	game_viewport.add_child(map)
	add_child(hud)
	hud.bind_scene(game_viewport.get_texture())
	add_child(score)
	hud.action.connect(on_action)
	hud.era_selected.connect(select_era)
	var preferences: Variant = load_json(PREF_PATH)
	if preferences is Dictionary:
		score.apply_preferences(preferences)
	set_reduced_motion(preferences is Dictionary and preferences.get("reduced_motion", false) == true)
	var collected: Variant = load_json(GALLERY_PATH)
	if collected is Array:
		for id: String in StoryRules.ENDINGS:
			if id in collected:
				gallery.append(id)
	show_home()
	if not reduced_motion:
		hud.play_opening()

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	map.set_reduced_motion(value)
	hud.reduced_motion = value

func save_preferences() -> bool:
	preferences_save_failed = not write_json(PREF_PATH, {
		"sound": score.ambience_mode != "off" or score.sfx_enabled,
		"ambience": score.ambience_mode,
		"sfx": score.sfx_enabled,
		"reduced_motion": reduced_motion
	})
	return not preferences_save_failed

func load_json(path: String) -> Variant:
	if PROFILE_FIELDS.has(path):
		return profile.data[PROFILE_FIELDS[path]]
	return SaveFile.read(path, validator_for(path))

func write_json(path: String, data: Variant) -> bool:
	if PROFILE_FIELDS.has(path):
		return profile.change(PROFILE_FIELDS[path], data)
	if SaveFile.write(path, data, validator_for(path)):
		return true
	push_warning("Unable to write " + path)
	return false

func validator_for(path: String) -> Callable:
	if path == SAVE_PATH:
		return func(raw: Variant) -> bool: return StoryRules.new(rules.maps).restore(raw)
	if path == GALLERY_PATH:
		return func(raw: Variant) -> bool: return raw is Array
	if path == PREF_PATH:
		return func(raw: Variant) -> bool: return raw is Dictionary
	return Callable()

func save() -> bool:
	if not playing:
		return true
	var stored: bool
	walk_save_elapsed = 0.0
	if rules.linear_active():
		stored = SaveFile.write(LinearPreview.SAVE_PATH, rules.state, linear_preview.valid_save)
	else:
		var next := profile.data.duplicate(true)
		next.journey = rules.state
		next.endings = gallery
		stored = profile.save(next)
	walk_save_dirty = not stored
	if not stored and not hud.save_failed:
		push_warning("Unable to save progress; keeping the in-memory state for retry")
	hud.set_save_failed(not stored)
	return stored

func show_home(original := false, discard_unsaved := false) -> void:
	if not discard_unsaved and not save():
		hud.panel("进度尚未保存", false, false)
		hud.on_back = resume_after_failed_exit
		hud.paragraph("刚才的进度还在本次游戏中，但没有写入存档。可以先回到游戏，或重试保存。")
		hud.option("重试保存并返回标题", func(): show_home(original))
		hud.option("回到游戏", resume_after_failed_exit).grab_focus()
		hud.option("放弃未保存的进度", func(): show_home(original, true))
		return
	if discard_unsaved:
		walk_save_dirty = false
		hud.set_save_failed(false, false)
	playing = false
	hud.set_linear_mode(false)
	hud.set_gameplay_active(false)
	game_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	map.hide()
	score.set_duck(0.0)
	score.set_environment(0.0, 0.0)
	score.set_scene(GameScore.Scene.TITLE)
	var loaded: Variant = load_json(SAVE_PATH)
	var true_ending_unlocked := original and "seventeenth" in gallery
	score.set_title_theme(true_ending_unlocked)
	score.start()
	score.echo = true_ending_unlocked
	var current_ending: String = loaded.get("ending", "") if loaded is Dictionary else "seventeenth"
	hud.title_screen(true_ending_unlocked, current_ending == "seventeenth",
		"原版故事 · 与章节旅程分别保存" if original else "章节旅程 · 序章至第四章")
	if not original:
		var chapter_save: Variant = SaveFile.read(LinearPreview.SAVE_PATH, linear_preview.valid_save)
		if chapter_save == null:
			hud.option("开始旅程", linear_preview.start).grab_focus()
		else:
			hud.option("继续旅程", linear_preview.continue_saved).grab_focus()
		hud.option("章节与存档", linear_preview.show_menu)
		hud.option("游玩说明", show_play_guide)
		hud.option("设置", show_settings)
		hud.option("原版故事", show_original_menu)
		return
	hud.on_back = show_home
	if loaded != null:
		hud.option("继续旅程", func():
			if rules.restore(loaded):
				begin_play(false)
			else:
				hud.paragraph("无法读取这份存档，可以开始新的旅程。"))
	hud.option("读取存档", show_save_menu)
	hud.option("踏入雾中", func():
		if loaded == null:
			start_fresh()
		else:
			hud.panel("重新踏入雾中", false, false)
			hud.on_back = show_original_menu
			hud.paragraph("重新开始会替换自动存档，已收录的结局会保留。")
			hud.option("开始新旅程", start_fresh)
			hud.option("返回标题", show_original_menu))
	hud.option("结局之书", show_gallery)
	hud.option("人物档案", func(): show_profiles(false))
	hud.option("存档备份", show_backup_menu)
	hud.option("返回章节旅程", show_home)

func show_original_menu() -> void:
	show_home(true)

func resume_after_failed_exit() -> void:
	if rules.linear_active() and rules.state.ending == "fog_consumed":
		linear_preview.fog_timeout()
	elif not rules.state.ending.is_empty():
		show_ending_page(rules.state.ending)
	elif rules.linear_active() and rules.state.linear_step in ["complete", "ch3_complete", "ch4_complete"]:
		linear_preview.show_complete()
	else:
		hud.close()

func show_play_guide() -> void:
	hud.panel("游玩说明", false, false)
	hud.on_back = show_home
	hud.paragraph("从放学后的教室开始，游玩序章至第四章与两段童年间章。", GameHUD.GOLD)
	hud.paragraph("方向键或 WASD 移动，面向人或物件按 E 调查；对白用 E 或空格继续。触屏使用摇杆与「调查」「继续」按钮。")
	hud.paragraph("背包按同伴分开。调查时，能用的物品会出现使用按钮。手记只记已经见到的事实，能回看照片、录影与调查资料。")
	hud.paragraph("日期随剧情改变，不用手动切换。探索时可按 Esc 暂停；进度会自动保存，也可点「存档」。下次从标题继续旅程。")
	hud.paragraph("含失踪、惊吓与死亡暗示。可以在设置中关闭声音，或将「动画与光雾」设为静稳。原版故事有独立的剧情、资料与存档。")
	hud.option("返回标题", show_home, false, hud.footer).grab_focus()
	hud.size_menu_for_touch()

func show_settings() -> void:
	hud.panel("设置", false, false)
	hud.on_back = show_home
	settings_options(show_settings)
	hud.option("返回标题", show_home, false, hud.footer)
	hud.size_menu_for_touch()

func show_credits(return_to: Callable) -> void:
	hud.panel("制作与许可", false, false)
	hud.on_back = return_to
	hud.paragraph("音乐", GameHUD.GOLD)
	hud.paragraph("德彪西《亚麻色头发的少女》\n钢琴演奏 Patrizia Prati · CC BY-SA 4.0\n萨蒂《第一号格诺西安舞曲》\n钢琴演奏 La Pianista · CC BY-SA 3.0")
	hud.paragraph("两首录音按原样收录，播放时由游戏调整音量。项目同时使用脚本生成的配乐与场景环境声。")
	for entry: Array in [
		["德彪西录音来源", "https://commons.wikimedia.org/wiki/File:Claude_Debussy_-_I_Livre_Prelude_VIII..._(...La_fille_aux_cheveux_de_lin)_-_Patrizia_Prati.ogg"],
		["CC BY-SA 4.0 许可", "https://creativecommons.org/licenses/by-sa/4.0/"],
		["萨蒂录音来源", "https://commons.wikimedia.org/wiki/File:Satie_-_Gnossienne_1.ogg"],
		["CC BY-SA 3.0 许可", "https://creativecommons.org/licenses/by-sa/3.0/"],
	]:
		var url: String = entry[1]
		hud.option(str(entry[0]) + " ↗", func(): OS.shell_open(url))
	hud.paragraph("字体与引擎", GameHUD.GOLD)
	hud.paragraph("Kiriakari UI 基于 Noto Sans SC 制作字形子集，使用 SIL Open Font License 1.1。游戏使用 Godot Engine。")
	var back := func(): show_credits(return_to)
	hud.option("字体许可全文", func(): show_license_text("字体许可", FileAccess.get_file_as_string("res://content/NotoSansSC-OFL.txt"), back))
	hud.option("引擎与第三方许可", func():
		var sections: PackedStringArray = [Engine.get_license_text()]
		for component: Dictionary in Engine.get_copyright_info():
			sections.append("\n" + str(component.name))
			for part: Dictionary in component.parts:
				sections.append("\n".join(part.copyright) + "\n" + str(part.license))
		var licenses := Engine.get_license_info()
		for license_name: String in licenses:
			sections.append("\n" + license_name + "\n" + str(licenses[license_name]))
		show_license_text("引擎与第三方许可", "\n\n".join(sections), back))
	hud.option("返回", return_to, false, hud.footer).grab_focus()
	hud.size_menu_for_touch()

func show_license_text(title: String, text: String, return_to: Callable) -> void:
	hud.panel(title, false, false)
	hud.on_back = return_to
	hud.paragraph(text)
	hud.option("返回", return_to, false, hud.footer).grab_focus()
	hud.size_menu_for_touch()

func show_quit_confirm() -> void:
	hud.panel("离开雾灯町", false, false)
	hud.on_back = show_home
	hud.paragraph("已保存的旅程与结局都会留着。")
	hud.option("退出", func(): get_tree().quit())
	hud.option("留下来", show_home)

func request_window_close() -> void:
	if is_instance_valid(quit_confirmation):
		quit_confirmation.grab_focus()
		return
	if save():
		get_tree().quit()
		return
	# Keep the active dialogue, investigation or film intact while the player
	# decides what to do with progress that could not be written.
	clear_input()
	quit_confirmation = ConfirmationDialog.new()
	quit_confirmation.title = "进度尚未保存"
	quit_confirmation.dialog_text = "刚才的进度还在本次游戏中，但没有写入存档。\n可以回到游戏，或重试保存后退出。"
	quit_confirmation.ok_button_text = "重试保存并退出"
	quit_confirmation.cancel_button_text = "回到游戏"
	quit_confirmation.dialog_hide_on_ok = false
	quit_confirmation.process_mode = Node.PROCESS_MODE_ALWAYS
	quit_confirmation.theme = hud.root.theme.duplicate()
	quit_confirmation.theme.set_stylebox("panel", "AcceptDialog", GameHUD.ink_surface(20, 20))
	quit_confirmation.add_button("放弃未保存的进度", true, "discard")
	quit_confirmation.confirmed.connect(func():
		if save():
			get_tree().quit())
	quit_confirmation.custom_action.connect(func(action: StringName):
		if action == "discard":
			get_tree().quit())
	quit_confirmation.canceled.connect(func():
		var dismissed := quit_confirmation
		quit_confirmation = null
		dismissed.hide()
		dismissed.queue_free()
		update_pause_state())
	add_child(quit_confirmation)
	update_pause_state()
	quit_confirmation.popup_centered(Vector2i(600, 180))
	quit_confirmation.get_cancel_button().grab_focus()

func update_pause_state() -> void:
	var should_pause := app_paused or is_instance_valid(quit_confirmation)
	if should_pause == get_tree().paused:
		return
	if should_pause:
		paused_audio.clear()
		for player: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
			if player.stream_paused:
				paused_audio.append(player)
		get_tree().paused = true
	else:
		get_tree().paused = false
		# SceneTree resumes audio players automatically, including tapes the
		# player had paused before opening the exit prompt or going away.
		for player: AudioStreamPlayer in paused_audio:
			if is_instance_valid(player):
				player.stream_paused = true
		paused_audio.clear()

func show_backup_menu() -> void:
	var return_to: Callable = show_save_menu if playing else show_original_menu
	hud.panel("存档备份", false, false)
	hud.on_back = return_to
	hud.paragraph("把备份复制到剪贴板。你可以把文字保存在备忘录，也可以在新版游戏中读取。")
	var clipboard := DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD)
	hud.option("复制备份", func():
		if not save():
			hud.paragraph("保存失败，请检查可用空间后重试。")
		elif profile.data.journey == null and profile.most_recent_slot() < 0 and profile.data.endings.is_empty():
			hud.paragraph("目前还没有存档或结局可备份。")
		else:
			DisplayServer.clipboard_set(profile.export_text())
			hud.paragraph("已复制备份。"), not clipboard)
	hud.option("从剪贴板恢复", func():
		var incoming := profile.parse_text(DisplayServer.clipboard_get())
		if incoming.is_empty():
			hud.paragraph("剪贴板里没有可用的雾灯町备份。")
		else:
			confirm_backup_import(incoming), not clipboard)
	hud.option("返回", return_to)

func confirm_backup_import(incoming: Dictionary) -> void:
	hud.panel("恢复备份", false, false)
	hud.on_back = show_backup_menu
	if incoming.journey is Dictionary:
		var candidate := StoryRules.new(content.maps)
		if candidate.restore(incoming.journey):
			var zone: Dictionary = story.zones[candidate.state.zone]
			hud.paragraph("备份位置 · " + zone.name, GameHUD.GOLD)
	hud.paragraph("备份中的存档会替换对应的进度。已经收集的结局会合并。")
	hud.option("确认恢复", func():
		if not save() or not profile.merge(incoming):
			hud.paragraph("恢复失败，当前进度仍可继续使用。")
			return
		gallery.assign(profile.data.endings)
		playing = false
		show_original_menu())
	hud.option("取消", show_backup_menu)

func start_fresh() -> void:
	rules.reset()
	begin_play(true)

func begin_play(prologue: bool) -> void:
	playing = true
	game_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	hud.set_gameplay_active(true)
	score.start()
	map.show()
	hud.close()
	reposition()
	refresh()
	map.update_view(Vector2(from), facing, -1.0, rules, 1.0)
	save()
	if not rules.state.ending.is_empty():
		show_ending(rules.state.ending)
	elif rules.state.get("linear_step", "") in ["complete", "ch3_complete", "ch4_complete"]:
		linear_preview.show_complete()
	elif rules.state.get("linear_step", "") in ["interlude", "interlude_search"]:
		linear_preview.resume_interlude()
	elif rules.state.get("linear_step", "") == "ch3_interlude":
		linear_preview.Interlude.resume_window(self)
	elif rules.state.get("linear_step", "") in StoryRules.SCHOOL_STEPS:
		linear_preview.Chapter4.resume(self)
	elif str(rules.state.get("linear_step", "")).begins_with("ch3_"):
		linear_preview.resume_chapter3()
	elif rules.state.get("linear_step", "") == "aftermath" and rules.state.zone == "town" and linear_preview.searches_complete():
		linear_preview.search_handover(rules.flag("linearAoiByWell"), from.x <= 4)
	elif rules.state.get("linear_step", "") == "search_riku" and rules.flag("linearPhotoTouched"):
		linear_preview.photo_aftermath()
	elif rules.linear_active() and rules.state.zone == "prologue-school" and not rules.flag("proAgreed") and rules.classmates_to_talk_to().is_empty():
		linear_preview.classroom_agreement()
	elif rules.linear_active() and rules.state.zone == "prologue-train":
		linear_preview.check_train_arrival()
	elif prologue:
		var move_tip := "按 WASD 或方向键移动。面向人或物件，按 E 对话/调查。引灯点亮后，可按 Q 切换日期。" if hud.desktop_mode else "拖动摇杆移动。面向人或物件，按「调查」。引灯点亮后，可用「引灯」切换日期。"
		if rules.linear_active():
			move_tip = "WASD / 方向键移动，按 E 对话或调查。" if hud.desktop_mode else "拖动摇杆移动，面向人或物件按「调查」。"
			talk([
				["", "放学铃响过一阵了。窗外快下雨，教室里还有五个人。"],
				["纱夜", "澪，先别收书包。葵说她有东西给我们看。"],
				["陆", "等一下，DV 还开着。葵，你刚才说的是哪一站？"],
			], func(): hud.show_notice(move_tip + "\n" + rules.objective(), 7.0))
			return
		if rules.state.zone == "prologue-school":
			talk([
				["", "七月中旬的傍晚，橘红色夕阳斜斜照进雾灯高校的旧教室。放学铃早就响过了，可教室里还留着五道不肯散去的身影。"],
				["澪", "（放学铃响过一阵了，走廊里已经听不见别的班的脚步声。风从窗缝吹进来，带着一点快要下雨的味道。）"],
				["澪", "（陆还在拿相机拍个不停。窗外的天都快暗了，今天大概又是我们最后走。）"],
				["纱夜", "澪，你还没收书包呀？先等一会儿，葵说有东西想给大家看。"],
				["", move_tip]
			], func(): hud.show_notice(rules.objective(), 6.5))
		else:
			talk([
				["", "末班车将你放进一座没有声音的雨夜站台。铁架钟停在 23:59，远处，一个穿旧制服的站务员正一眨不眨地望着你。"],
				["", move_tip]
			], func(): hud.show_notice(rules.objective(), 6.5))

func instant_cinematics() -> bool:
	return reduced_motion or DisplayServer.get_name() == "headless" or not is_processing()

func wait_beat(seconds: float, callback: Callable) -> void:
	if instant_cinematics() or seconds <= 0.0:
		callback.call()
		return
	var token := cutscene_token
	get_tree().create_timer(seconds, false).timeout.connect(func():
		if token == cutscene_token and playing:
			callback.call())

func dread_pulse(amount := 0.55, hold := 1.1, shake := 1.4, play_whisper := true) -> void:
	if play_whisper:
		score.play_sfx("whisper")
	if instant_cinematics():
		return
	map.set_dread(amount)
	score.set_duck(amount * 0.65)
	if shake > 0.0:
		map.pulse_shake(shake)
	wait_beat(hold, func():
		if not in_cutscene:
			map.set_dread(0.0)
			score.set_duck(0.0))

func flash_blackout(hold := 0.72, on_dark := Callable(), on_done := Callable()) -> void:
	score.play_sfx("whisper")
	if instant_cinematics():
		if on_dark.is_valid():
			on_dark.call()
		if on_done.is_valid():
			on_done.call()
		return
	in_cutscene = true
	clear_input()
	map.pulse_shake(2.6)
	score.set_duck(0.95)
	map.set_blackout(1.0, false)
	wait_beat(0.24, func():
		if on_dark.is_valid():
			on_dark.call()
		wait_beat(hold, func():
			map.set_blackout(0.0, false)
			score.set_duck(0.0)
			wait_beat(0.28, func():
				in_cutscene = false
				if on_done.is_valid():
					on_done.call())))

func change_viewpoint(on_dark: Callable, on_done: Callable, lead := 0.0, caption := "") -> void:
	var animate := not instant_cinematics()
	if not animate and (caption.is_empty() or DisplayServer.get_name() == "headless" or not is_processing()):
		on_dark.call()
		on_done.call()
		return
	in_cutscene = true
	clear_input()
	viewpoint_cover = ColorRect.new()
	viewpoint_cover.color = Color(0.0, 0.0, 0.0, 0.0 if animate else 1.0)
	viewpoint_cover.z_index = 100
	var parent: Node = hud.scene_frame if caption.is_empty() else hud
	parent.add_child(viewpoint_cover)
	viewpoint_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewpoint_fade = create_tween()
	if lead > 0.0:
		viewpoint_fade.tween_interval(lead)
	if animate:
		viewpoint_fade.tween_property(viewpoint_cover, "color:a", 1.0, 0.22)
	viewpoint_fade.tween_callback(on_dark)
	if caption.is_empty():
		viewpoint_fade.tween_interval(0.14)
	else:
		var title := Label.new()
		title.name = "Intertitle"
		title.text = caption
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.add_theme_font_override("font", GameHUD.FONT)
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Color.WHITE)
		title.add_theme_constant_override("line_spacing", 8)
		title.hide()
		viewpoint_cover.add_child(title)
		title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		viewpoint_fade.tween_callback(title.show)
		viewpoint_fade.tween_interval(1.8)
		viewpoint_fade.tween_callback(title.hide)
	if animate:
		viewpoint_fade.tween_property(viewpoint_cover, "color:a", 0.0, 0.25)
	viewpoint_fade.tween_callback(func():
		viewpoint_cover.queue_free()
		viewpoint_cover = null
		viewpoint_fade = null
		in_cutscene = false
		on_done.call())

func reposition(during_blackout := false) -> void:
	if not during_blackout:
		if is_instance_valid(viewpoint_fade):
			viewpoint_fade.kill()
			viewpoint_fade = null
		if is_instance_valid(viewpoint_cover):
			viewpoint_cover.queue_free()
			viewpoint_cover = null
		cutscene_token += 1
		in_cutscene = false
	sitting = false
	map.set_seated(false, Vector2.ZERO, Vector2.ZERO, true)
	map.reset_cinematics()
	score.set_duck(0.0)
	from = StoryRules.cell(rules.state.player)
	destination = from
	progress = -1.0
	facing = int(rules.state.facing)
	clear_input()

func sit_at(seat_anchor: Vector2, zoom := 1.26, cam_focus := Vector2.ZERO) -> void:
	clear_input()
	sitting = true
	facing = 0
	rules.state.facing = 0
	score.play_sfx("tick")
	map.set_seated(true, seat_anchor, Vector2(from), instant_cinematics())
	var focus_pt := cam_focus if cam_focus != Vector2.ZERO else seat_anchor
	map.set_cinematic_focus(true, focus_pt, zoom, instant_cinematics())
	map.set_focus("", Vector2i.ZERO)
	hud.set_hint("候车长椅 · 落座中")
	hud.set_inspect_visual(true, "起身")

func stand_up() -> void:
	if not sitting:
		return
	sitting = false
	map.set_seated(false, Vector2.ZERO, Vector2(from), instant_cinematics())
	map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, instant_cinematics())
	map.set_dread(0.0)
	score.set_duck(0.0)
	facing = 0
	rules.state.facing = 0
	update_focus()

func clear_input() -> void:
	kbd_axis = Vector2i.ZERO
	kbd_pending = Vector2i.ZERO
	slide_axis = Vector2i.ZERO
	slide_hold = 0.0
	held_keys.clear()
	queued_inspection = ""
	hud.stick.clear()
	hud.clear_pressed()

func current_zone() -> Dictionary:
	var zone := rules.fog_zone(story.zones[rules.state.zone])
	return linear_preview.zone_overlay(zone) if rules.linear_active() else zone

func refresh() -> void:
	hud.set_linear_mode(rules.linear_active())
	map.rebuild(rules.layout(rules.state.zone), current_zone(), rules, actions.completed)
	# Resolve the actor pose, camera and light before the rebuilt map is drawn.
	var position_on_grid := Vector2(from)
	if progress >= 0.0:
		position_on_grid = position_on_grid.lerp(Vector2(destination), progress)
	map.update_view(position_on_grid, facing, progress, rules, 0.0)
	var place: String = current_zone().name
	hud.set_location(place, linear_preview.area_label(place) if rules.linear_active() else "", SPEAKERS[rules.controlled_actor()])
	LinearInventory.sidebar(self)
	hud.set_fog_timer(rules.fog_time() if rules.in_fog_hunt() else -1.0)
	hud.set_dock_status(rules.objective())
	var cur_era := rules.active_era()
	hud.phase.visible = not rules.linear_active()
	hud.set_phase_visual(rules.flag("lantern"), cur_era != "present", cur_era)
	hud.set_era_bar(rules.flag("lantern"), rules.available_eras(), cur_era)
	if rules.linear_active():
		hud.set_era_bar(false, [], cur_era)
	score.echo = cur_era != "present"
	match rules.state.zone:
		"prologue-school": score.set_scene(GameScore.Scene.CLASSROOM)
		StoryRules.MioRoom.ID: score.set_scene(GameScore.Scene.CHAPTER_SILENCE)
		"prologue-train":
			score.set_scene(GameScore.Scene.TRAIN)
			if rules.linear_active():
				score.train_muffled = rules.flag("linearTrainArrived")
		_: score.set_scene(GameScore.Scene.EXPLORATION)
	sync_environment_audio()
	update_focus()

func sync_environment_audio() -> void:
	var cur_era := rules.active_era()
	score.river_level = StoryRules.Campus.river_gain(from) if rules.state.zone == StoryRules.Campus.BANK else 0.0
	var is_indoor: bool = rules.state.zone in MapView.INDOOR_ZONES
	var rain_level := 0.0
	if cur_era == "0716":
		rain_level = 0.28 if is_indoor else 0.85
	var heart_level := 0.0
	var heart_speed := 1.0
	if rules.in_fog_hunt():
		var urgent := rules.fog_time() <= 12.0
		heart_level = 0.95 if urgent else 0.62
		heart_speed = 1.24 if urgent else 1.0
	score.set_environment(rain_level, heart_level, heart_speed)

func update_focus() -> void:
	focused = {}
	var front: Vector2i = destination + StoryRules.DIRECTIONS[facing] if progress >= 0.0 else rules.front_cell()
	if rules.linear_active() and rules.active_fog_hunt() == "riku":
		var tile := destination if progress >= 0.0 else from
		for target: Dictionary in StoryRules.FOG_TARGETS.riku:
			var nearby := StoryRules.cell(target.tile)
			if not rules.flag(target.flag) and nearby.distance_squared_to(tile)==1:
				front = nearby
				break
	for object: Dictionary in current_zone().objects:
		if rules.can_investigate(object, front):
			focused = object
			break
	if focused.is_empty():
		# Standing on a doorway still offers 进入, in case the auto-travel was refused.
		for object: Dictionary in current_zone().objects:
			if object.get("mark", "") == "exit" and rules.can_investigate(object, from):
				focused = object
				front = from
				break
	hud.set_hint("" if focused.is_empty() else actions.display_name(focused))
	var action_label := "进入" if focused.get("mark") == "exit" else ("坐下" if focused.get("action") == "bench" and not rules.linear_active() else ("对话" if focused.has("character") else "调查"))
	if rules.linear_active() and focused.get("mark") == "exit":
		if focused.get("action") == "go-station-from-train":
			action_label = "下车"
		elif focused.get("action") == "go-" + StoryRules.MioRoom.ID:
			action_label = "回家"
		elif focused.get("action") == "go-prologue-train":
			action_label = "出发"
		elif focused.get("action") in ["go-station", "go-town", "go-village-station-slope", "go-village-lane", "go-village-upper", "go-village-shrine"]:
			action_label = "前往"
	hud.set_inspect_visual(not focused.is_empty(), "存档" if focused.get("mark") == "save" else action_label)
	hud.set_lantern_resonance(not rules.linear_active() and not focused.is_empty() and actions.has_other_era_secret(focused))
	var art_center := MapView.point(focused.focusAt) if focused.get("focusOnArt", false) else Vector2.INF
	map.set_focus(focused.get("id", ""), front, focused.has("character"), str(focused.get("mark", "inspect")), art_center)

func doorway_slide(axis: Vector2i) -> Vector2i:
	if rules.linear_active() and rules.in_fog_hunt():
		return Vector2i.ZERO
	var objects: Array = current_zone().objects
	var front := from + axis
	# Never slide away when the player is pushing toward an NPC or interactable prop.
	for object: Dictionary in objects:
		if object.get("mark", "") != "exit" and rules.can_investigate(object, front):
			return Vector2i.ZERO
	# Classic 2D RPG doorway corner-slide assist: if pushing into a wall right beside an exit doorway
	# or a 1-tile framed passage (like the unlocked ticket gate), smoothly glide 1 tile sideways.
	var perp := Vector2i(axis.y, axis.x)
	for sign_dir: int in [-1, 1]:
		var side := perp * sign_dir
		var beside := from + side
		var target := beside + axis
		if not rules.is_open(rules.state.zone, beside) or not rules.is_open(rules.state.zone, target):
			continue
		for object: Dictionary in objects:
			if object.get("mark", "") == "exit" and rules.can_investigate(object, target):
				return side
		var outer := target + side
		if not rules.is_open(rules.state.zone, outer):
			var blocked_by_actor := false
			for object: Dictionary in objects:
				if object.has("character") and rules.can_investigate(object, outer):
					blocked_by_actor = true
					break
			if not blocked_by_actor:
				return side
	return Vector2i.ZERO

func _process(delta: float) -> void:
	score.heart_active = playing and not app_paused and not hud.panel_open and not in_cutscene
	score.rain_under_dialogue = playing and hud.dialog
	score.dialogue_active = playing and hud.dialog
	if not playing or app_paused:
		return
	if rules.in_fog_hunt() and rules.state.ending.is_empty() and not hud.panel_open and not in_cutscene:
		var before := rules.fog_time()
		var left := maxf(0.0, before - delta)
		rules.state.fog_time = left
		walk_save_dirty = true
		if left <= 0.0:
			reposition()
			show_ending("fog_consumed")
			return
		if instant_cinematics():
			map.set_dread(0.0)
		elif left <= 15.0:
			var urgency := clampf((15.0 - left) / 15.0, 0.0, 1.0)
			map.set_dread(0.18 + urgency * 0.44)
		else:
			map.set_dread(0.0)
		if before > 12.0 and left <= 12.0:
			score.play_sfx("tick", -6.0)
			sync_environment_audio()
			hud.show_notice("火苗只剩下一点光。")
		if ceili(left) != ceili(before):
			if left <= 5.0 and left > 0.0:
				score.play_sfx("tick", -9.0)
			hud.set_dock_status(rules.objective())
			hud.set_fog_timer(left)
	var remaining := delta
	var walked := 0.0
	if progress >= 0.0:
		var time_to_land := MOVE_TIME * (1.0 - progress)
		if remaining >= time_to_land:
			walked = 1.0 - progress
			remaining -= time_to_land
			land_step()
		else:
			walked = remaining / MOVE_TIME
			progress += walked
	if progress < 0.0 and not hud.panel_open and not in_cutscene:
		var stick_axis := hud.stick.take_direction()
		var from_stick := stick_axis != Vector2i.ZERO
		var axis := stick_axis
		if axis == Vector2i.ZERO:
			axis = kbd_axis if kbd_axis != Vector2i.ZERO else kbd_pending
		kbd_pending = Vector2i.ZERO
		if axis != Vector2i.ZERO:
			if sitting:
				stand_up()
				clear_input()
			else:
				var prev_facing := facing
				facing = LOCKS.find(axis)
				rules.state.facing = facing
				if rules.is_open(rules.state.zone, from + axis):
					slide_axis = Vector2i.ZERO
					slide_hold = 0.0
					destination = from + axis
					progress = minf(remaining / MOVE_TIME, .999)
					walked += progress
				elif from_stick:
					if prev_facing == facing and slide_axis == axis:
						slide_hold += delta
					else:
						slide_axis = axis
						slide_hold = 0.0
					if slide_hold >= SLIDE_HOLD_TIME:
						var slide := doorway_slide(axis)
						if slide != Vector2i.ZERO:
							slide_axis = Vector2i.ZERO
							slide_hold = 0.0
							facing = LOCKS.find(slide)
							rules.state.facing = facing
							destination = from + slide
							progress = minf(remaining / MOVE_TIME, .999)
							walked += progress
				else:
					slide_axis = Vector2i.ZERO
					slide_hold = 0.0
				update_focus()
		else:
			slide_axis = Vector2i.ZERO
			slide_hold = 0.0
	if walk_save_dirty:
		walk_save_elapsed += delta
		if walk_save_elapsed >= WALK_SAVE_INTERVAL:
			save()
	var position_on_grid := Vector2(from)
	if progress >= 0.0:
		position_on_grid = position_on_grid.lerp(Vector2(destination), progress)
	map.update_view(position_on_grid, facing, progress, rules, delta, walked)
	if not hud.panel_open and not in_cutscene and map.update_studio_glimpse(position_on_grid, delta):
		rules.state.flags.linearStudioGlimpsed = true
		walk_save_dirty = true

func land_step() -> void:
	from = destination
	progress = -1.0
	rules.state.player = [from.x, from.y]
	walk_save_dirty = true
	var footfall := "step_wood" if rules.state.zone in MapView.INDOOR_ZONES else "step_stone"
	if rules.state.zone == StoryRules.Campus.BANK:
		score.river_level = StoryRules.Campus.river_gain(from)
		if from.x < 5: footfall = "step_wood"
	if rules.state.zone == StoryRules.Terraces.SLOPE and from.y >= 7:
		footfall = "step_woodland"
	score.play_sfx(footfall)
	if rules.active_fog_hunt() == "riku":
		hud.set_dock_status(rules.objective())
	update_focus()
	for object: Dictionary in current_zone().objects:
		if object.get("mark", "") == "exit" and rules.can_investigate(object, from):
			# Walk into a doorway to leave, the same rule the web build uses.
			queued_inspection = ""
			actions.interact(object)
			return
	if (rules.state.zone == "river" and Rect2i(16, 9, 10, 4).has_point(from)
		and "bridge-crossing" not in rules.state.seen):
		rules.state.seen.append("bridge-crossing")
		score.cue(true)
		changed("第十二声钟响了。桥栏上的灯沿水面亮起。")
		map.play_vfx("ring", Vector2(from), 1.9, Color(1.0, 0.86, 0.48, 1.0))
	if rules.active_era() == "0716" and not rules.in_fog_hunt():
		if rules.state.zone == "shrine" and not rules.flag("shrineApparitionSeen") and absi(from.x - 19) + absi(from.y - 15) <= 3:
			actions.trigger_shrine_apparition()
		elif rules.state.zone == "school-corridor" and not rules.flag("corridorApparitionSeen") and absi(from.x - 9) + absi(from.y - 5) <= 3:
			actions.trigger_corridor_apparition()
	var expected := queued_inspection
	queued_inspection = ""
	if not expected.is_empty() and focused.get("id", "") == expected:
		on_action("inspect")

func _input(event: InputEvent) -> void:
	if app_paused or not event is InputEventKey:
		return
	var code: int = event.physical_keycode
	if event.pressed and not event.echo and (code == KEY_F11 or (event.alt_pressed and code in [KEY_ENTER, KEY_KP_ENTER])):
		if hud.desktop_mode and DisplayServer.get_name() != "headless":
			var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			get_viewport().set_input_as_handled()
		return
	if code == KEY_ESCAPE and event.pressed and not event.echo:
		handle_back()
		return
	if not playing:
		return
	var index := movement_key(code)
	if index >= 0:
		if not event.pressed:
			held_keys.erase(code)
			kbd_axis = Vector2i.ZERO if held_keys.is_empty() else LOCKS[movement_key(held_keys.back())]
		elif event.pressed and not hud.panel_open and not event.echo:
			if code not in held_keys:
				held_keys.append(code)
			kbd_axis = LOCKS[index]
			kbd_pending = kbd_axis
	if not event.pressed or event.echo:
		return
	if not hud.dialog and is_instance_valid(hud.closeup_picture) and code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if not in_cutscene and hud.on_back.is_valid():
			hud.on_back.call()
		get_viewport().set_input_as_handled()
		return
	match event.physical_keycode:
		KEY_E:
			on_action("inspect")
			if hud.dialog:
				get_viewport().set_input_as_handled()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if hud.dialog:
				on_action("inspect")
				get_viewport().set_input_as_handled()
			elif not hud.panel_open:
				on_action("inspect")
		KEY_Q, KEY_F: on_action("phase")
		KEY_1: select_era_index(0)
		KEY_2: select_era_index(1)
		KEY_3: select_era_index(2)
		KEY_4: select_era_index(3)
		KEY_5: select_era_index(4)
		KEY_B: on_action("bag")
		KEY_J: on_action("journal")

func movement_key(code: int) -> int:
	var index := KEYS.find(code)
	return index if index >= 0 else ARROWS.find(code)

func handle_back() -> void:
	if is_instance_valid(hud.opening):
		hud.opening.dismiss()
		return
	if not playing:
		if hud.on_back.is_valid():
			hud.on_back.call()
		else:
			show_quit_confirm()
		return
	if hud.dialog or in_cutscene or not rules.state.ending.is_empty():
		return
	if hud.panel_open:
		if hud.on_back.is_valid():
			hud.on_back.call()
		else:
			hud.close()
	else:
		on_action("pause")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and not app_paused:
		app_paused = true
		update_pause_state()
	elif what == NOTIFICATION_APPLICATION_RESUMED and app_paused:
		app_paused = false
		update_pause_state()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and playing:
		# Do not invalidate a pending cinematic callback when focus changes.
		# Its committed story checkpoint will be saved without moving the actor.
		if not in_cutscene and not is_instance_valid(viewpoint_cover):
			reposition()
			update_focus()
		else:
			clear_input()
		save()

func on_action(name: String) -> void:
	if name == "close" and hud.panel_open and not hud.dialog and rules.state.ending.is_empty():
		if not playing:
			if hud.on_back.is_valid():
				hud.on_back.call()
			else:
				show_home()
			return
		hud.close()
		return
	if name == "advance" or (name == "inspect" and hud.dialog):
		advance_dialogue()
		return
	if hud.panel_open or not playing or app_paused or in_cutscene:
		return
	if name == "inspect" and progress >= 0.0:
		if not focused.is_empty():
			clear_input()
			queued_inspection = focused.id
		return
	clear_input()
	match name:
		"inspect":
			if rules.linear_active() and rules.is_fog_target(focused.get("action","")):
				var toward := StoryRules.DIRECTIONS.find(StoryRules.cell(focused.cells[0])-from)
				if toward>=0:
					facing = toward
					rules.state.facing = facing
			if sitting:
				stand_up()
			elif not focused.is_empty() and (rules.faces(focused)
				or (focused.get("mark", "") == "exit" and rules.can_investigate(focused, from))):
				actions.interact(focused)
		"phase": toggle_phase()
		"bag": show_bag()
		"journal": show_journal()
		"saves":
			if hud.save_failed: save()
			else: show_save_menu()
		"pause": show_pause()

func change_zone(id: String, arrival_tile := Vector2i(-1, -1), under_cover := false) -> void:
	if rules.in_fog_hunt():
		hud.show_notice("浓雾把出口彻底吞没了。先在雾里找到大家。")
		return
	if not rules.can_visit(id):
		hud.show_notice({
			"town": "先解开车站南侧的检票闸门。",
			"archive": "书库的门印着四盏灯。先调查神社的祭灯台。",
			"tower-trail": "这扇门锁着。先到书库记录柜找钥匙。",
			"river": "雾太浓了。先让钟楼重新转动。"
		}.get(id, "此路暂时无法通行。"))
		return
	if rules.linear_active() and linear_preview.before_travel(id):
		return
	var previous_id: String = rules.state.zone
	var previous := current_zone()
	var arriving: Dictionary = story.zones[id]
	var arrival_from: Dictionary = arriving.get("arrivalFrom", {})
	var arrival_facing: Dictionary = arriving.get("arrivalFacing", {})
	if rules.linear_active():
		arrival_from = arriving.get("linearArrivalFrom",arrival_from)
		arrival_facing = arriving.get("linearArrivalFacing",arrival_facing)
	var spawn: Array = arrival_from.get(previous_id,
		previous.returnAt if previous.get("parent") == id else arriving.spawn)
	if arrival_tile != Vector2i(-1, -1) and rules.is_open(id, arrival_tile):
		spawn = [arrival_tile.x, arrival_tile.y]
	if previous.get("parent") == id and not rules.is_open(id, StoryRules.cell(spawn)):
		hud.show_notice("门外现世被落石塞住了。打开引灯回到回忆，门前的路才会重新通开。")
		return
	rules.state.zone = id
	rules.state.player = spawn.duplicate()
	if not rules.is_open(id, StoryRules.cell(spawn)):
		rules.state.player = arriving.spawn.duplicate()
	var default_facing := 3 if arriving.has("parent") else 0
	rules.state.facing = int(arrival_facing.get(previous_id, default_facing))
	if id == "town":
		rules.state.flags.townReached = true
	elif id == "shrine":
		rules.state.flags.shrineReached = true
	elif id == "archive":
		rules.state.flags.archiveReached = true
	elif id == "tower":
		rules.state.flags.towerReached = true
		rules.add_unique(rules.state.seen, "tower-reached")
	reposition(under_cover)
	hud.close()
	if not under_cover and id not in [StoryRules.Terraces.SLOPE, StoryRules.Campus.BANK] and previous_id not in [StoryRules.Terraces.SLOPE, StoryRules.Campus.BANK]:
		score.play_sfx("door")
	changed("" if rules.linear_active() else arriving.sub)
	if not under_cover:
		map.begin_arrival()
	map.update_view(Vector2(from), facing, -1.0, rules, 0.0)
	if rules.linear_active():
		linear_preview.after_travel(previous_id)
		return
	var arrival_key := "arrival-" + id
	if id == "station" and previous_id in ["station-shed", "station-office"] and rules.active_era() == "0716" and "station" not in rules.state.solved and "station-0716-uncanny" not in rules.state.seen:
		actions.play_station_0716_uncanny()
	elif ARRIVAL_STORIES.has(id) and arrival_key not in rules.state.seen:
		talk([["澪", ARRIVAL_STORIES[id]]], func():
			rules.add_unique(rules.state.seen, arrival_key)
			save())

func changed(message := "") -> void:
	refresh()
	save()
	if not message.is_empty():
		hud.show_notice(message)

func select_era_index(index: int) -> void:
	if hud.panel_open or not playing or app_paused or in_cutscene:
		return
	var eras := rules.available_eras()
	if index >= 0 and index < eras.size():
		select_era(eras[index])

func select_era(target_era: String) -> void:
	if hud.panel_open or not playing or app_paused or in_cutscene:
		return
	if rules.linear_active():
		hud.show_notice("引灯可以照路。日期随剧情推进。")
		return
	if rules.in_fog_hunt():
		hud.show_notice("雾太厚了，引灯的光晕散不开。先在雾里找到同伴。")
		return
	if not rules.flag("lantern"):
		if not rules.flag("lampFound"):
			hud.show_notice("还没拿到引灯。先去站台西侧的站房找找。")
		else:
			hud.show_notice("引灯还没点亮。找到火柴后，在背包里使用。")
		return
	if target_era == rules.active_era():
		return
	if rules.switch_era(target_era):
		var cur_era := rules.active_era()
		var info: Dictionary = StoryRules.ERA_INFO.get(cur_era, {})
		var notice := "回到现世。" if cur_era == "present" else ("引灯调至 · " + str(info.get("label", cur_era)))
		score.play_sfx("era")
		changed(notice)
		var ring_col := Color(0.62, 0.88, 1.0, 0.95)
		var spark_col := Color(0.75, 0.92, 1.0, 0.9)
		if cur_era == "0716":
			ring_col = Color(0.96, 0.72, 0.42, 1.0)
			spark_col = Color(0.98, 0.82, 0.56, 1.0)
		elif cur_era == "0715":
			ring_col = Color(1.0, 0.88, 0.50, 1.0)
			spark_col = Color(1.0, 0.94, 0.68, 1.0)
		elif cur_era == "0712":
			ring_col = Color(0.88, 0.86, 1.0, 1.0)
			spark_col = Color(0.96, 0.86, 0.94, 1.0)
		elif cur_era == "0717":
			ring_col = Color(0.96, 0.44, 0.52, 1.0)
			spark_col = Color(1.0, 0.62, 0.68, 1.0)
		map.play_vfx("ring", Vector2(from), 1.55, ring_col)
		map.play_vfx("sparkle", Vector2(from), 1.15, spark_col)
		if sitting and rules.state.zone == "station":
			if cur_era == "0716" and "photo" not in rules.state.memories:
				actions.bench_echo_encounter(true)
			else:
				hud.set_hint("候车长椅 · 落座中")
				hud.set_inspect_visual(true, "起身")
	else:
		var short_name: String = StoryRules.ERA_INFO.get(target_era, {}).get("short", target_era)
		hud.show_notice("此格在「" + short_name + "」被闸门、山石或人物阻挡，走开一步再切换吧。")

func toggle_phase() -> void:
	if not rules.flag("lantern"):
		select_era("0716")
		return
	select_era(rules.next_era_id())

func note(message: String, after := Callable()) -> void:
	talk([["", message]], after)

func talk(lines: Array, after := Callable(), on_line := Callable(), cinematic := false) -> void:
	active_dialogue = lines
	dialogue_at = 0
	after_dialogue = after
	on_dialogue_line = on_line
	cinematic_dialogue = cinematic
	render_line()

static func dialogue_has_choices(line: Array) -> bool:
	return line.size() > 2 and line[2] is Array

static func character_portrait(frame: int, expression := "") -> Texture2D:
	if frame < 0 or frame >= SPEAKERS.size():
		return null
	if frame == 8:
		return AOI_PORTRAITS.get(expression, AOI_PORTRAITS[""])
	if frame == 9:
		return REVEALED_PORTRAIT
	var sheet: Texture2D = PORTRAIT_EXPRESSIONS.get(expression, PORTRAITS)
	return MapView.cropped(sheet, 3, 4, frame % 3, floori(frame / 3.0))

func render_line() -> void:
	var line: Array = active_dialogue[dialogue_at]
	var frame := SPEAKERS.find(line[0])
	var expression: String = line[2] if line.size() > 2 and line[2] is String else ""
	var portrait := character_portrait(frame, expression)
	var heading := str(line[0]) if not str(line[0]).is_empty() else ("" if cinematic_dialogue else str(current_zone().name))
	var has_choices := dialogue_has_choices(line)
	hud.panel(heading, true, false, false, portrait, has_choices, cinematic_dialogue)
	hud.paragraph(line[1])
	if has_choices:
		for choice: Array in line[2]:
			var callback: Callable = choice[1]
			hud.option(choice[0], func():
				next_line()
				callback.call(), false, hud.choice_box)
	else:
		hud.option("继续", advance_dialogue, false, hud.footer)
	if on_dialogue_line.is_valid():
		on_dialogue_line.call(dialogue_at)

func advance_dialogue() -> void:
	if not hud.dialog or active_dialogue.is_empty():
		return
	if hud.typing:
		hud.finish_typing()
	elif not dialogue_has_choices(active_dialogue[dialogue_at]) and not hud.scroll_dialogue_forward():
		next_line()

func next_line() -> void:
	score.play_sfx("page")
	dialogue_at += 1
	if dialogue_at < active_dialogue.size():
		render_line()
		return
	active_dialogue = []
	on_dialogue_line = Callable()
	cinematic_dialogue = false
	hud.close()
	if after_dialogue.is_valid():
		var callback := after_dialogue
		after_dialogue = Callable()
		callback.call()

func has_cg_art(id: String) -> bool:
	return CG.has(id) and ResourceLoader.exists("res://content/" + CG[id][1] + ".png", "Texture2D")

func record_cg(id: String) -> void:
	rules.add_unique(rules.state.seen, "cg-" + id)
	if id in ["photo", "crane", "shrine", "tape", "ignition"]:
		score.play_sfx("chime", -4.0)
	elif id in ["wellDiscovery", "linearCharm"]:
		score.play_sfx("pickup", -5.0)
	save()

func show_cg(id: String, after := Callable(), closeup := false) -> void:
	var cg: Array = CG[id]
	if id == "prologueTrain" and rules.linear_active():
		cg = ["山线末班车", cg[1], "窗外只剩浓雾。车轮的声音忽然远了。"]
	record_cg(id)
	var open_panel := func() -> void:
		var dismiss_cg: Callable = func() -> void:
			if in_cutscene:
				return
			if instant_cinematics():
				if after.is_valid():
					after.call()
				else:
					hud.close()
			else:
				in_cutscene = true
				map.set_curtain(0.0)
				var finish := func(): hud.fade_out_overlay(0.32, func():
					in_cutscene = false
					if after.is_valid():
						after.call())
				if id == "linearAoiWarning" and is_instance_valid(hud.closeup_picture):
					var picture: TextureRect = hud.closeup_picture
					var focus := ShaderMaterial.new()
					focus.shader = preload("res://scripts/cg_phone_focus.gdshader")
					picture.material = focus
					var motion := picture.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
					motion.tween_method(func(t: float): focus.set_shader_parameter("approach", t), 0.0, 1.0, 0.65)
					motion.tween_callback(finish)
				else:
					finish.call()
		var art: Texture2D = load("res://content/" + cg[1] + ".png")
		if closeup:
			hud.show_closeup(art, dismiss_cg)
		elif hud.gameplay_active:
			hud.show_closeup(art, dismiss_cg, cg[0], cg[2])
		else:
			hud.panel(cg[0], false, false)
			hud.illustration(art, clampf(hud.root.size.y * .53, 140, 430))
			hud.paragraph(cg[2], GameHUD.GOLD)
			hud.option("继续", dismiss_cg, false, hud.footer)
		hud.on_back = dismiss_cg
		if not instant_cinematics():
			hud.fade_in_overlay(0.42)
	if instant_cinematics():
		open_panel.call()
	else:
		in_cutscene = true
		map.set_curtain(0.86)
		wait_beat(0.28, func():
			in_cutscene = false
			open_panel.call())

func show_bag(actor := -1) -> void:
	if rules.linear_active():
		LinearInventory.bag(self, actor)
		return
	hud.panel("背包", false, true, true)
	if rules.state.items.is_empty():
		hud.paragraph("背包里只有姐姐的来信。")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	hud.body.add_child(grid)
	for item: String in rules.state.items:
		add_bag_item(grid, item)
	if rules.flag("shelteredFlame"):
		hud.paragraph("学会护火 · 在屋外试火后，独自于室内点亮引灯。", GameHUD.GOLD)

func add_bag_item(grid: GridContainer, item: String) -> void:
	var index: int = StoryRules.ITEMS.keys().find(item)
	if index < 0: return
	var detail: String = BAG_CAPTIONS[index]
	if rules.linear_active() and item == "waterJar":
		index = StoryRules.ITEMS.keys().find("wellBucket")
		detail = "半桶河水"
	if item == "guideLamp":
		detail += " · " + ("已点亮" if rules.flag("lantern") else "熄灭")
	elif item == "ticket0716" and rules.flag("ticketPunched"):
		detail += " · " + ("已剪角" if rules.ticket_has_cut_corner() else "完好")
	hud.item_slot(grid, detail, item_art(index), func(): show_item(item))

func show_item(id: String) -> void:
	var back: Callable = show_bag
	if rules.linear_active():
		var owner := StoryRules.Party.owner(rules.state, id)
		if id not in StoryRules.Party.gear(rules.state, owner): return
		back = show_bag.bind(owner)
	var item_title: String = StoryRules.ITEMS[id]
	var item_desc: String = BAG_DESCRIPTIONS[id]
	var intact_pre_punch := false
	if id == "ticket0716" and rules.flag("ticketPunched"):
		if not rules.ticket_has_cut_corner():
			intact_pre_punch = true
			item_title = "尚未检票的 0716 车票"
			item_desc = "在七月十六日检票之前的夜色里，这张车票右下角的缺口竟完好如初。原本被剪掉的那一角背面，似乎有一行极淡的铅笔小字。"
		else:
			item_title = "剪过角的 0716 票根"
			item_desc = "右下角被检票钳剪掉了一块缺口。翻到背面时，缺口边缘残留着半个模糊的铅笔字迹，可惜关键的部分已经被剪掉了。"
	if rules.linear_active():
		intact_pre_punch = false
		if id == "waterJar":
			item_title = "半桶河水"
			item_desc = "从东河浅水处提上来的半桶冷水，水面还晃着几粒细沙。"
		elif id == "guideLamp":
			item_desc = "从站务室取出的木框灯。提柄上的红结，澪小时候见姐姐打过。"
		elif id == "lockerKey":
			item_desc = "从站务室矮柜铜钩上取下的黄铜小钥匙，柄上刻着「保线」。"
		elif id == "ticket0716" and rules.flag("ticketPunched"):
			item_desc = "右下角留着检票钳剪出的缺口。" if rules.ticket_has_cut_corner() else "莲剪掉的那一角又回来了。"
		if id == "ticket0716":
			var punched := rules.ticket_has_cut_corner()
			var viewer := preload("res://scripts/investigation_viewer.gd")
			var image := viewer.preview(self, item_title, "ticket", "ticket-0716-punched" if punched else "ticket-0716-intact")
			image.punched = punched
			hud.paragraph(item_desc)
			hud.on_back = back
			hud.option("返回背包", back, false, hud.footer)
			var use := hud.option("使用", func():
				hud.close()
				actions.use_item(id), false, hud.footer)
			use.grab_focus()
			return
	hud.panel(item_title, false, true, true)
	hud.on_back = back
	var icon: int = StoryRules.ITEMS.keys().find("wellBucket" if rules.linear_active() and id == "waterJar" else id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	hud.body.add_child(row)
	var art := CenterContainer.new()
	art.custom_minimum_size.x = 82
	row.add_child(art)
	var picture := TextureRect.new()
	picture.texture = item_art(icon)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.add_child(picture)
	var detail := GameHUD.text_label(item_desc)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(detail)
	hud.option("返回背包", back, false, hud.footer)
	if intact_pre_punch:
		hud.option("细看票角", func():
			hud.close()
			actions.inspect_intact_ticket(), false, hud.footer)
	else:
		hud.option("使用", func():
			hud.close()
			actions.use_item(id), false, hud.footer)
	hud.size_menu_for_touch()

func item_art(index: int) -> AtlasTexture:
	return MapView.cropped(load("res://content/item-icons-48.png"), 4, 3, index % 4, floori(index / 4.0))

func show_journal(tab := "journey") -> void:
	var chapter_end: bool = rules.state.get("linear_step", "") in ["ch3_complete", "ch4_complete"]
	hud.panel("手记", false, not chapter_end)
	if rules.linear_active():
		preload("res://scripts/linear_evidence.gd").journal(self)
		if chapter_end:
			hud.on_back = linear_preview.show_complete
			hud.option("返回章末", linear_preview.show_complete, false, hud.footer)
		return
	var bar := HBoxContainer.new()
	hud.body.add_child(bar)
	for pair: Array in [["journey", "旅途"], ["clues", "线索"], ["memories", "回忆"], ["bonds", "约定"], ["profiles", "人物"]]:
		var section: String = pair[0]
		puzzles.key(bar, pair[1], func(): show_journal(section), tab == section)
	match tab:
		"profiles":
			show_profiles(true)
			return
		"journey":
			hud.paragraph(rules.objective(), GameHUD.GOLD)
			if rules.flag("lantern"):
				hud.paragraph("已铭刻的引灯刻度：", GameHUD.GOLD)
				for eid: String in rules.available_eras():
					var einfo: Dictionary = StoryRules.ERA_INFO.get(eid, {})
					var cur_mark := "（当前）" if eid == rules.active_era() else ""
					hud.paragraph("· " + str(einfo.get("label", eid)) + cur_mark + " — " + str(einfo.get("desc", "")))
			for id: String in StoryRules.PUZZLES:
				hud.paragraph(("已解开 · " if id in rules.state.solved else "未解开 · ") + story.puzzleNames[id])
			hud.option("地图", show_map)
			hud.option("设置与存档", show_pause)
		"clues", "memories":
			var entries: Dictionary = story[tab]
			for id: String in entries:
				var entry: Dictionary = entries[id]
				if id in rules.state[tab]:
					hud.option(entry.title, func(): note(entry.text, func(): show_journal(tab)))
				else:
					hud.paragraph("尚未记录 · " + entry.place)
			if tab == "memories":
				for id: String in CG:
					if "cg-" + id in rules.state.seen and has_cg_art(id):
						hud.option("重看 · " + CG[id][0], func(): show_cg(id, func(): show_journal("memories")))
		"bonds":
			for key: String in StoryRules.DAWN_FLAGS:
				hud.paragraph(("已完成 · " if rules.flag(key) else "待完成 · ") + StoryRules.DAWN_FLAGS[key])

func show_profiles(from_journal: bool, selected_id := "", medium := "", collection := "") -> void:
	if selected_id.is_empty():
		show_profile_index(from_journal)
		return
	var index := CharacterProfiles.ENTRIES.find_custom(func(entry: Dictionary): return entry.id == selected_id)
	if index < 0:
		show_profile_index(from_journal)
		return

	var target: Dictionary = CharacterProfiles.ENTRIES[index]
	var truth_unlocked := "seventeenth" in gallery
	var display_tag: String = target.get("truth_tag", target.tag) if truth_unlocked else target.tag
	var viewing_art := not medium.is_empty()
	var portfolio := CharacterProfiles.ILLUSTRATED_CAST.has(selected_id)
	if medium in ["illustration", "cover"] and not portfolio:
		medium = "theme"
	var go_back := func(): show_profile_index(from_journal)
	if not collection.is_empty():
		go_back = func(): show_profile_collection(from_journal, collection)
	hud.panel(target.name + " · " + display_tag)
	hud.on_back = go_back
	var sections := HFlowContainer.new()
	hud.body.add_child(sections)
	profile_tab(sections, "角色资料", not viewing_art, func(): show_profiles(from_journal, selected_id, "", collection))
	profile_tab(sections, "美术图集", viewing_art, func(): show_profiles(from_journal, selected_id, "theme", collection))
	if viewing_art:
		var media_tabs := HFlowContainer.new()
		hud.body.add_child(media_tabs)
		var media: Dictionary = CharacterProfiles.MEDIA.duplicate()
		if portfolio:
			media["illustration"] = CharacterProfiles.SERIES.illustration
			media["cover"] = CharacterProfiles.SERIES.cover
		for key: String in media:
			profile_tab(media_tabs, media[key], key == medium,
				func(): show_profiles(from_journal, selected_id, key, collection))
		if medium in ["illustration", "cover"]:
			profile_work_grid(CharacterProfiles.works(medium, selected_id),
				func(): show_profiles(from_journal, selected_id, medium, collection))
		else:
			CharacterProfiles.show_art(hud.body, target, medium, truth_unlocked)
	else:
		var spread := BoxContainer.new()
		spread.add_theme_constant_override("separation", 18)
		hud.body.add_child(spread)
		spread.resized.connect(func(): spread.vertical = spread.size.x < 640)
		CharacterProfiles.show_art(spread, target, "theme", truth_unlocked)
		show_profile_details(spread, target, truth_unlocked)

	var roster := CharacterProfiles.ENTRIES
	if not collection.is_empty():
		roster = roster.filter(func(entry: Dictionary): return CharacterProfiles.ILLUSTRATED_CAST.has(entry.id))
		index = roster.find(target)
	var count := roster.size()
	var prev_id: String = roster[posmod(index - 1, count)].id
	var next_id: String = roster[(index + 1) % count].id
	hud.option("上一位", func(): show_profiles(from_journal, prev_id, medium, collection), false, hud.footer)
	hud.option("返回人物列表" if collection.is_empty() else "返回美术图集", go_back, false, hud.footer).custom_minimum_size.x = 144
	hud.option("下一位", func(): show_profiles(from_journal, next_id, medium, collection), false, hud.footer)

func show_profile_details(spread: Container, target: Dictionary, truth_unlocked: bool) -> void:
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 1.65
	info.add_theme_constant_override("separation", 9)
	spread.add_child(info)
	hud.paragraph("年龄　%s　　身高　%d cm（美术暂定）" % [target.age, target.height_cm], GameHUD.GOLD_BRIGHT, info)
	hud.paragraph(target.bio, GameHUD.IVORY, info)
	hud.paragraph(target.detail, GameHUD.IVORY, info)
	for field: Array in [["发型", target.hair], ["穿着", target.outfit], ["体态", target.figure]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		info.add_child(line)
		var label := GameHUD.text_label(field[0], 15, GameHUD.GOLD)
		label.custom_minimum_size.x = 36
		line.add_child(label)
		hud.paragraph(field[1], GameHUD.IVORY, line)
	for pair: Array in target.get("clues", []):
		if pair[0] in rules.state.clues or truth_unlocked:
			hud.paragraph("【调查记录】" + str(pair[1]), GameHUD.IVORY, info)
	if truth_unlocked and target.has("truth_note"):
		hud.paragraph("【07·17 真相】" + str(target.truth_note), Color("#f2a6b0"), info)

func show_profile_index(from_journal: bool) -> void:
	hud.panel("人物档案")
	hud.on_back = (func(): show_journal("journey")) if from_journal else show_original_menu
	if from_journal:
		var bar := HFlowContainer.new()
		hud.body.add_child(bar)
		for pair: Array in [["journey", "旅途"], ["clues", "线索"], ["memories", "回忆"], ["bonds", "约定"], ["profiles", "人物"]]:
			var section: String = pair[0]
			puzzles.key(bar, pair[1], func(): show_journal(section), section == "profiles")
	var sections := HFlowContainer.new()
	hud.body.add_child(sections)
	profile_tab(sections, "人物索引", true, Callable())
	profile_tab(sections, "美术图集", false, func(): show_profile_collection(from_journal))
	for heading: String in ["同行同学", "雾灯町与童年回忆"]:
		hud.body.add_child(GameHUD.text_label(heading, 16, GameHUD.GOLD_BRIGHT))
		var grid := profile_grid()
		for entry: Dictionary in CharacterProfiles.ENTRIES:
			var is_classmate: bool = entry.id in ["mio", "saya", "aoi", "riku", "soma"]
			if is_classmate != (heading == "同行同学"):
				continue
			var eid: String = entry.id
			var caption := "%s\n%s" % [entry.name, entry.tag.get_slice(" · ", 0)]
			var portrait: Texture2D = load(entry.bust)
			profile_tile(grid, caption, portrait, 148, 104, func(): show_profiles(from_journal, eid))
	hud.option("返回手记" if from_journal else "返回标题", hud.on_back, false, hud.footer)

func show_profile_collection(from_journal: bool, series := "illustration") -> void:
	hud.panel("人物档案 · 美术图集")
	hud.on_back = func(): show_profile_index(from_journal)
	var sections := HFlowContainer.new()
	hud.body.add_child(sections)
	profile_tab(sections, "人物索引", false, hud.on_back)
	profile_tab(sections, "美术图集", true, Callable())
	var genres := HFlowContainer.new()
	hud.body.add_child(genres)
	for key: String in CharacterProfiles.SERIES:
		profile_tab(genres, CharacterProfiles.SERIES[key], series == key,
			func(): show_profile_collection(from_journal, key))
	if series == "group":
		profile_work_grid(CharacterProfiles.works(series), func(): show_profile_collection(from_journal, series), true)
	else:
		var grid := profile_grid(3, 245)
		for entry: Dictionary in CharacterProfiles.ENTRIES:
			var eid: String = entry.id
			var works := CharacterProfiles.works(series, eid)
			if works.is_empty():
				continue
			profile_tile(grid, entry.name, load(works[0].path), 224, 122,
				func(): show_profiles(from_journal, eid, series, series))
	hud.option("返回人物列表", hud.on_back, false, hud.footer).custom_minimum_size.x = 144

func profile_tab(host: Container, caption: String, active: bool, callback: Callable) -> void:
	var tab := hud.option(caption, callback if callback.is_valid() else func(): pass, active, host)
	tab.alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab.autowrap_mode = TextServer.AUTOWRAP_OFF
	tab.custom_minimum_size.y = 38
	tab.add_theme_stylebox_override("disabled", GameHUD.button_skin("normal", true))
	tab.add_theme_color_override("font_disabled_color", GameHUD.GOLD_BRIGHT)

func profile_grid(max_columns := 5, column_width := 155) -> GridContainer:
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	hud.body.add_child(grid)
	grid.resized.connect(func(): grid.columns = clampi(int(grid.size.x / column_width), 1, max_columns))
	return grid

func profile_tile(host: Container, caption: String, texture: Texture2D, height: float, icon_width: int, callback: Callable) -> void:
	var tile := hud.option(caption, callback, false, host)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.custom_minimum_size.y = height
	tile.icon = texture
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tile.expand_icon = true
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_theme_constant_override("icon_max_width", icon_width)

func profile_work_grid(works: Array[Dictionary], back: Callable, landscape := false) -> void:
	var four_across := works.size() == 4 and not landscape
	var grid := profile_grid(4 if four_across else 2, 210 if four_across else 315)
	var tile_height := 276 if four_across else (270 if landscape else 328)
	var tile_width := 162 if four_across else (390 if landscape else 202)
	for index in works.size():
		var work: Dictionary = works[index]
		var caption: String = work.title
		profile_tile(grid, caption, load(work.path), tile_height, tile_width,
			func(): show_profile_work(works, index, back))

func show_profile_work(works: Array[Dictionary], index: int, back: Callable) -> void:
	var work: Dictionary = works[index]
	hud.panel(work.title)
	hud.on_back = back
	var pic := CharacterProfiles.picture(hud.body, load(work.path))
	pic.custom_minimum_size.y = maxf(260, get_viewport().get_visible_rect().size.y - 158)
	hud.option("上一张", func(): show_profile_work(works, index - 1, back), index == 0, hud.footer)
	hud.option("返回图集", back, false, hud.footer)
	hud.option("下一张", func(): show_profile_work(works, index + 1, back), index == works.size() - 1, hud.footer)

func show_map() -> void:
	hud.panel("雾灯町地图")
	hud.on_back = show_journal
	var station_present_locked: bool = (rules.state.zone == "station" and rules.active_era() == "present" and "tower" not in rules.state.solved)
	for id: String in ["station", "town", "shrine", "archive", "tower-trail", "tower", "river"]:
		var zone: Dictionary = story.zones[id]
		var target := "tower-trail" if id == "tower" and "tower-reached" not in rules.state.seen else id
		var blocked_here: bool = station_present_locked and id != "station"
		var description: String = " · 所在之处" if id == rules.state.zone else (" · 现世闸门紧闭" if blocked_here else (" · 雾未散去" if not rules.can_visit(id) else ""))
		hud.option(zone.name + description, func(): change_zone(target), not rules.can_visit(id) or id == rules.state.zone or blocked_here)
	hud.option("返回手记", show_journal)

func restore_manual_save(manual_data: Variant) -> bool:
	var unlocked_cgs: Array[String] = []
	for entry: String in rules.state.seen:
		if entry.begins_with("cg-"):
			unlocked_cgs.append(entry)
	if not rules.restore(manual_data):
		return false
	for cg_key: String in unlocked_cgs:
		rules.add_unique(rules.state.seen, cg_key)
	begin_play(false)
	return true

func slot_caption(index: int) -> String:
	var slot: Variant = profile.data.slots[index]
	var caption := "存档 %d" % (index + 1)
	if slot == null:
		return caption + "  ·  空"
	var zone: Dictionary = story.zones.get(slot.state.zone, {})
	var era: Dictionary = StoryRules.ERA_INFO.get(slot.state.get("era", "present"), {})
	var recorded := "旧版存档"
	if slot.saved_at_ms > 0:
		var local_seconds := int(slot.saved_at_ms / 1000.0) + int(Time.get_time_zone_from_system().bias) * 60
		recorded = Time.get_datetime_string_from_unix_time(local_seconds).replace("T", " ")
	return caption + "  ·  " + str(zone.get("name", "雾灯町")) + "  ·  " + str(era.get("short", "现世")) + "\n" + recorded

func show_save_menu(save_point: Dictionary = {}) -> void:
	if playing and rules.linear_active():
		var stored := save()
		hud.panel("已保存试玩进度" if stored else "试玩存档保存失败")
		if stored: LinearInventory.save_card(self, rules.state)
		hud.option("回到游戏", hud.close, false, hud.footer).grab_focus()
		return
	hud.panel("选择存档位置" if not save_point.is_empty() else "读取存档")
	var return_to: Callable = hud.close if playing else show_original_menu
	hud.on_back = return_to
	if not save_point.is_empty():
		hud.paragraph(str(save_point.get("sceneText", "在灯下记下此刻的旅途。")), GameHUD.GOLD)
	for index in PlayerProfile.SLOT_COUNT:
		var slot: Variant = profile.data.slots[index]
		var button := hud.option(slot_caption(index), func():
			confirm_save_slot(index, save_point), slot == null and save_point.is_empty())
		button.custom_minimum_size.y = 76
		if slot != null:
			button.icon = MapView.cropped(PORTRAITS, 3, 4, 0, 0)
			button.expand_icon = true
			button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.add_theme_constant_override("icon_max_width", 54)
			button.add_theme_constant_override("h_separation", 16)
		button.set_meta("save_slot", index)
	hud.option("存档备份", show_backup_menu)
	hud.option("返回", return_to, false, hud.footer)

func confirm_save_slot(index: int, save_point: Dictionary) -> void:
	var slot: Variant = profile.data.slots[index]
	var writing := not save_point.is_empty()
	var back := func(): show_save_menu(save_point)
	hud.panel("写入存档 %d" % (index + 1) if writing else "读取存档 %d" % (index + 1))
	hud.on_back = back
	hud.paragraph(slot_caption(index), GameHUD.GOLD)
	if writing:
		hud.paragraph("将替换这个位置的存档。" if slot != null else "在这里记下当前的旅途。")
		hud.option("确认存档", func():
			var snapshot := rules.state.duplicate(true)
			rules.add_unique(snapshot.seen, save_point.id)
			if not profile.save_slot(index, snapshot):
				hud.paragraph("保存失败，请检查可用空间后重试。")
				return
			rules.add_unique(rules.state.seen, save_point.id)
			hud.close()
			map.play_vfx("flame", Vector2(from), 1.2)
			changed("已写入存档 %d。" % (index + 1)))
	else:
		hud.paragraph("读取后，自动存档将更新为这份进度。")
		hud.option("确认读取", func():
			if not restore_manual_save(slot.state):
				hud.paragraph("无法读取这份存档。"))
	hud.option("取消", back)

func show_pause() -> void:
	hud.panel("暂停")
	hud.option("回到游戏", hud.close)
	hud.option("保存试玩进度" if rules.linear_active() else "读取存档", show_save_menu)
	settings_options(show_pause)
	hud.option("返回标题", show_home if rules.linear_active() else show_original_menu)

func settings_options(on_change: Callable) -> void:
	hud.option("声音 · " + score.ambience_label(), func():
		score.cycle_ambience_mode()
		save_preferences()
		on_change.call())
	hud.option("提示音 · " + ("开启" if score.sfx_enabled else "关闭"), func():
		score.set_sfx_enabled(not score.sfx_enabled)
		save_preferences()
		on_change.call())
	hud.option("动画与光雾 · " + ("静稳" if reduced_motion else "正常"), func():
		set_reduced_motion(not reduced_motion)
		save_preferences()
		on_change.call())
	if preferences_save_failed:
		hud.paragraph("设置已在本次游玩中生效，但未能保存。关闭游戏后将恢复上次保存的设置。", GameHUD.GOLD)
		hud.option("重试保存设置", func():
			save_preferences()
			on_change.call())
	hud.option("制作与许可", func(): show_credits(on_change))

func finale() -> void:
	if rules.can_end("seventeenth"):
		play_true_ending_cutscene()
		return
	talk([
		["", "第十三声钟响越过漆黑的河面。桥头那道红白身影静静伫立在晨雾边缘，朝你轻轻递出了手中的旧引灯。"],
		["", "灯火在微风里轻轻摇晃。只要伸手接过它，今夜就会永远停在 23:59；若不接过，长桥尽头便是天亮后的站台。", [
			["摇摇头，走过渡灯桥", func(): resolve_bridge_crossing()],
			["接过引灯，留下来守住今夜", func(): show_ending("keeper")]
		]]
	])

func resolve_bridge_crossing() -> void:
	if rules.can_end("dawn"):
		show_ending("dawn")
	else:
		score.set_scene(GameScore.Scene.DEPARTURE)
		show_cg("escapeWitness", func(): show_ending("departure"))

func play_true_ending_cutscene() -> void:
	var lines := [
		["纱夜", "澪……你总算来了。我刚才把一路捡到的碎纸和苍真留下的线索全对了一遍，手一直在抖……"],
		["纱夜", "井里的挂饰、落石底下的手机、从外面钉死的广播室……还有葵拍到的那段录像，那道红白影子明明一直在叫我们快走！"],
		["纱夜", "这里根本没有什么吃人的鬼怪，是有人把大家都留在了这儿……澪，趁现在雾散了，我们快走过这座桥去报警吧！"],
		["", "纱夜声音发颤，说完便匆匆转过身，低着头朝薄雾尽头的桥口急步走去。"],
		["", "四周的水声与风声忽然安静下来。你没有出声应答，只是将双手自然背到身后——左手腕的编织表带下，冰凉的医用长剪正安静地贴在掌心，从容地快步跟上了她的背影。"]
	]
	var on_line := func(idx: int) -> void:
		if idx == 3:
			score.set_duck(0.85)
		elif idx == 4:
			score.set_duck(1.0)
			score.play_sfx("whisper")
			map.set_dread(0.82, instant_cinematics())
	talk(lines, func():
		score.set_duck(0.0)
		map.set_dread(0.0, instant_cinematics())
		show_cg("trueEnding", func():
			flash_blackout(0.95, func():
				rules.state.flags.sayaSilenced = true
				rules.state.player = [18, 5]
				rules.state.facing = 3
				reposition()
				refresh()
				map.update_view(Vector2(from), facing, -1.0, rules, 0.0), func():
				map.play_vfx("ring", Vector2(18, 4), 1.4, Color(0.82, 0.90, 1.0, 0.78))
				show_bridge_memorial())), on_line, true)

func show_bridge_memorial() -> void:
	show_cg("names", func():
		show_cg("sayaRibbon", func():
			talk([["", "天边渐渐亮了。你转身朝始发列车停靠的站台走去。"]],
				func(): show_ending("seventeenth"), Callable(), true), true), true)

func show_ending(id: String) -> void:
	if not rules.can_end(id):
		return
	if rules.linear_active() and id == "fog_consumed":
		linear_preview.fog_timeout()
		return
	rules.state.ending = id
	score.set_environment(0.0, 0.0)
	rules.add_unique(gallery, id)
	save()
	if id == "departure":
		score.set_scene(GameScore.Scene.DEPARTURE)
		hud.show_departure_news(func():
			score.set_scene(GameScore.Scene.END_CARD)
			var card := hud.show_normal_end_card(story.endings.departure.name)
			if DisplayServer.get_name() == "headless" or not is_processing():
				show_original_menu()
				return
			get_tree().create_timer(3.8, false).timeout.connect(func():
				if is_instance_valid(card) and card.get_parent() == hud.overlay:
					hud.fade_out_overlay(0.0 if reduced_motion else 0.55, show_original_menu)))
		return
	score.set_scene(GameScore.Scene.ENDING)
	if id == "fog_consumed":
		score.play_sfx("whisper", -7.0)
	show_ending_page(id)

func show_ending_page(id: String) -> void:
	ending_text(id)
	var latest_slot := profile.most_recent_slot()
	if latest_slot >= 0:
		var reload_button := hud.option("读取最近存档", func():
			restore_manual_save(profile.data.slots[latest_slot].state))
		hud.option("选择存档", show_save_menu)
		if id in ["fog_consumed", "nameless"]:
			reload_button.grab_focus()
	if id == "fog_consumed":
		map.set_curtain(0.82, instant_cinematics())
		var retry_button := hud.option("重试雾中搜寻", func():
			rules.state.ending = ""
			rules.state.player = rules.state.fog_origin.duplicate()
			rules.reset_fog_search()
			begin_play(false))
		if latest_slot < 0:
			retry_button.grab_focus()
	hud.option("返回标题", show_original_menu)

func ending_text(id: String) -> void:
	var ending: Dictionary = story.endings[id]
	hud.panel(ending.number + " · " + ending.name, false, false)
	hud.paragraph(ending.lead, GameHUD.GOLD)
	for paragraph: String in ending.paragraphs:
		hud.paragraph(paragraph)
	hud.paragraph(ending.after, GameHUD.GOLD)

func show_gallery() -> void:
	hud.panel("结局之书", false, false)
	hud.on_back = show_original_menu
	for id: String in StoryRules.ENDINGS:
		if id in ["seventeenth", "fog_consumed"] and id not in gallery:
			continue
		var ending: Dictionary = story.endings[id]
		hud.option(ending.number + " · " + (ending.name if id in gallery else "尚未发现"), func():
			ending_text(id)
			hud.on_back = show_gallery
			hud.option("返回结局之书", show_gallery), id not in gallery)
	hud.option("返回标题", show_original_menu)
