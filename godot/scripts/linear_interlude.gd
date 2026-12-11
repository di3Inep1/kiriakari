extends RefCounted
## The twins' childhood memories do not change the physical date.

const FOLDING := preload("res://content/cg-crane-wish-start.png")
const SHOWING_CRANE := preload("res://content/cg-crane-wish.png")
const WINDOW := preload("res://content/cg-window-knocks.webp")

static func start(game: Node) -> void:
	var rules: StoryRules = game.rules
	if game.in_cutscene or rules.state.linear_step != "complete" or not rules.flag("linearPendantFound"):
		return
	game.hud.close()
	game.change_viewpoint(func():
		game.linear_preview.advance("interlude", "present")
		rules.state.zone = "town"
		game.linear_preview.place_player(StoryRules.MIO_AT_EAVES, 3)
		game.map.reset_cinematics()
		game.score.set_duck(0.0)
		game.changed(),
		func(): remember(game))

static func remember(game: Node) -> void:
	game.talk([
		["", "夏日傍晚，屋檐下。两个女孩面对面坐着，一张红纸，一张白纸。"],
		["女孩", "姐姐，你帮我看看，这边是不是长了一点？"],
		["另一个女孩", "给我看看。翅尖往回折一点，像我这样。"],
	], func():
		game.talk([
			["", "女孩低下头，把白纸鹤翅尖的折痕轻轻压平。"],
			["女孩", "姐姐，你看！这只的翅膀是不是有点歪？"],
			["另一个女孩", "歪一点也会飞呀。再折一只？"],
			["女孩", "明明只比我早出生一会儿，折纸鹤也比我快。"],
			["另一个女孩", "那我慢一点，等你。"],
			["女孩", "一千只才能许愿。我们才折了几只呢。"],
			["另一个女孩", "那这只先替我们记着——明年也一起折。"],
			["女孩", "那你的愿望呢？"],
			["另一个女孩", "先替你记着。剩下的愿望，留给以后吧。"],
			["女孩", "那姐姐的愿望也要算进去。说好了！"],
		], func(): return_to_present(game), func(line: int):
			game.hud.show_dialogue_still(FOLDING if line == 0 else SHOWING_CRANE)
			if line == 0 and not game.instant_cinematics():
				game.hud.fade_in_overlay(0.24)
			elif line == 1:
				game.record_cg("crane"), true),
		func(line: int):
			if line == 1:
				game.map.show_crane_pose(1, 1)
			elif line == 2:
				game.map.show_crane_pose(0, 1), true)

static func return_to_present(game: Node) -> void:
	game.change_viewpoint(func():
		game.rules.state.flags.linearCraneMemory = true
		game.linear_preview.advance("interlude_search", "present")
		game.linear_preview.place_player(StoryRules.MIO_AT_EAVES, 3)
		game.changed(),
		func(): saya_calls(game))

static func saya_calls(game: Node) -> void:
	game.talk([
		["纱夜", "澪？……葵一个人跑了！", "startled"],
		["澪", "什么时候？她往哪边去了？", "worried"],
		["纱夜", "你刚才一直望着屋檐。她把陆的挂饰给我们看了一眼，就沿街往南跑，说想再去井边看看。", "worried"],
		["苍真", "我在这儿等。她要是折回来，我叫住她。"],
		["澪", "纱夜，跟紧我。我们去找她。", "worried"],
	], func():
		game.rules.state.flags.linearInterludeHeardSaya = true
		game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, game.instant_cinematics())
		game.changed(game.rules.objective()))

static func interact(game: Node, action: String) -> void:
	match action:
		"linear-aoi":
			if game.rules.flag("linearInterludeHeardSaya") and game.focused.get("action") == action and game.rules.faces(game.focused):
				game.talk([
					["澪", "葵。原来你在这里。"],
					["葵", "……我就在这儿捡到它的。刚才再找了一圈，还是只有这个。", "worried"],
				], func(): game.linear_preview.start_chapter3())
		"linear-soma":
			game.talk([["苍真", "她没回来。往街南走，那口井就在南巷边上。"]])
		"well":
			game.note("葵站在井沿旁，低着头。")
		_:
			game.hud.show_notice(game.rules.objective())

static func start_window(game: Node) -> void:
	if game.in_cutscene or game.linear_preview.step() != "ch3_complete" or game.rules.flag("linearCh3WindowMemory"):
		return
	game.hud.close()
	game.change_viewpoint(func():
		game.linear_preview.advance("ch3_interlude")
		game.map.reset_cinematics()
		game.score.set_duck(0.0)
		game.changed(), func(): resume_window(game), 0.0, "间章　隔窗两声")

static func resume_window(game: Node) -> void:
	if game.rules.flag("linearCh3WindowMemory"):
		back_in_lane(game)
		return
	game.score.set_scene(GameScore.Scene.CHAPTER_SILENCE)
	var leave := func(): leave_window(game)
	if game.rules.flag("linearCh3WindowAnswered"):
		window_reply(game, leave)
	else:
		window_memory(game, leave)

static func window_memory(game: Node, after: Callable, listened := false) -> void:
	var lines := [
		["", "清早，妹妹把书包搁在木廊上。隔着东屋的毛玻璃，姐姐还在低头系鞋带。"],
		["妹妹", "姐姐，今天轮到我擦黑板。"],
		["姐姐", "那你先去。……怎么系成死结了。"],
		["", "窗框响了两声。一下重，一下轻。"],
	]
	if listened:
		lines = [["", "鞋底在地上蹭了一下。窗里的人停了手。"],
			["姐姐", "喂？你真走啦？"]]
	var choices := [["回敲两下", func():
		if game.linear_preview.step() == "ch3_interlude":
			game.rules.state.flags.linearCh3WindowAnswered = true
			game.save()
		window_reply(game, after)]]
	if not listened:
		choices.append(["贴近窗听一听", func(): window_memory(game, after, true)])
	lines.append(["", "妹妹把指节抵在磨亮的木框上。", choices])
	game.talk(lines, Callable(), func(line: int):
		game.hud.show_dialogue_still(WINDOW)
		if not listened and line == 3:
			game.score.play_sfx("window_knocks", -3.0), true)

static func window_reply(game: Node, after: Callable) -> void:
	game.talk([
		["", "咚，咚。窗里的影子抬起头来。"],
		["姐姐", "还在呀。我都听不见你了。"],
		["妹妹", "我书包都没背，能跑去哪儿？"],
		["姐姐", "你上回就光着脚跑下去了。"],
		["妹妹", "上回是给你拿伞！快点。今天换我等你。"],
		["", "窗闩响了一下。妹妹这才背起书包，往边上挪了半步。"],
	], after, func(line: int):
		game.hud.show_dialogue_still(WINDOW)
		if line == 0:
			game.score.play_sfx("window_knocks"), true)

static func leave_window(game: Node) -> void:
	game.change_viewpoint(func():
		game.rules.state.flags.linearCh3WindowMemory = true
		game.changed(), func(): back_in_lane(game))

static func back_in_lane(game: Node) -> void:
	game.linear_preview.place_player(StoryRules.MIO_AT_WALL, 2)
	game.linear_preview.Chapter3.frame_wall(game)
	game.talk([
		["", "南巷里，澪的指节还搭在灯柄上。纱夜伸手托了一下灯底。"],
		["纱夜", "澪，我在。要我拿一会儿吗？"],
		["澪", "我拿得动。你陪我走吧。"],
		["", "苍真等两人走到身边，才把地图转过来，指给她们看通往旧校的那座小桥。"],
	], func():
		game.linear_preview.advance("ch3_complete")
		game.changed()
		game.linear_preview.end_chapter())
