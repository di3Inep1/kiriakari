extends RefCounted
## This childhood memory takes place at the eaves without changing the physical date.

const FOLDING := preload("res://content/cg-crane-wish-start.png")
const SHOWING_CRANE := preload("res://content/cg-crane-wish.png")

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
		game.map.set_cinematic_focus(false, Vector2.ZERO, MapView.BASE_ZOOM.x, true)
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
