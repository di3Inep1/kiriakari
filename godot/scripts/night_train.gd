extends Node2D

const ROOM := "res://content/train-night-64.png"
const BOARDING_TILE := Vector2i(8,7)
const SILL := Vector2(288, 255)
const AFTER_ARRIVAL := {"trn-saya":Vector2i(12,4), "trn-aoi":Vector2i(13,4),
	"trn-soma":Vector2i(12,6), "trn-riku":Vector2i(14,6)}
const PASSENGERS := preload("res://content/train-passengers.png")
const POSE_SIZE := Vector2i(80, 112)
enum Pose { PAPER_WAIT, PARENT_WAIT, SAYA_WAVE, PAPER_READ, PARENT_SEATED, SAYA_WAVE_OUT, PHONE, EARPHONES, CHILD_WAIT, CHILD_SEATED, CODER,
	PAPER_TURN, PARENT_REACH, CHILD_HAT, CODER_EYES, EAR_STRAP, EAR_LISTEN, CODER_LEAVE, PAPER_BACK,
	MIO_SIT, SAYA_SIT, AOI_SIT, RIKU_SIT, SOMA_SIT,
	PAPER_STEP, PARENT_STEP, CHILD_STEP, EAR_STEP, CODER_STEP,
	PAPER_STEP_2, PARENT_STEP_2, CHILD_STEP_2, EAR_STEP_2, CODER_STEP_2 }
const RIDERS := {
	"trn-paper": {"label":"看报纸的乘客", "poses":[Pose.PAPER_READ]},
	"trn-family": {"label":"带孩子的乘客", "poses":[Pose.PARENT_SEATED,Pose.CHILD_SEATED]},
	"trn-laptop": {"label":"抱着电脑的乘客", "poses":[Pose.CODER]},
	"trn-earphones": {"label":"戴耳机的乘客", "poses":[Pose.EAR_STRAP]},
}
# Feet, investigation tile and alternate gesture share one placement on the map.
const COMMUTERS := {
	Pose.PAPER_READ:   {"foot":Vector2(80,131), "tile":Vector2i(2,3), "gesture":Pose.PAPER_TURN, "step":Pose.PAPER_STEP},
	Pose.PARENT_SEATED:{"foot":Vector2(178,131), "tile":Vector2i(5,3), "gesture":Pose.PARENT_REACH, "step":Pose.PARENT_STEP},
	Pose.CHILD_SEATED: {"foot":Vector2(201,122), "tile":Vector2i(6,3), "gesture":Pose.CHILD_HAT, "step":Pose.CHILD_STEP},
	Pose.CODER:        {"foot":Vector2(400,131), "tile":Vector2i(12,3), "gesture":Pose.CODER_EYES, "step":Pose.CODER_STEP},
	Pose.EAR_STRAP:    {"foot":Vector2(355,221), "tile":Vector2i(11,6), "gesture":Pose.EAR_LISTEN, "step":Pose.EAR_STEP},
}
const RIDER_LINES := {
	"trn-paper": [["", "车身一晃，报纸角碰到了窗。那人把报纸对折，接着读刚才那一栏。"]],
	"trn-family": [["孩子", "到了吗？"], ["带孩子的乘客", "下一站。帽子给我扶好，别又落在车上。"]],
	"trn-earphones": [["", "那人扶着栏杆，摘下一只耳机听广播。听清站名，又把耳机塞了回去。"]],
	"trn-laptop": [["", "屏幕上亮起一个小小的绿勾。那人打了个哈欠，手还搭在键盘上。"],
		["抱着电脑的乘客", "就改了一行。等它编译完，末班车都快赶不上了。"]],
}
const COMPANIONS := {
	"trn-aoi": ["trnTalkedAoi", "葵"],
	"trn-saya": ["trnTalkedSaya", "纱夜"],
	"trn-riku": ["trnTalkedRiku", "陆"],
	"trn-soma": ["trnTalkedSoma", "苍真"],
}

const OPENING := {
	"trn-aoi": ["澪", "葵，下面又说什么了？"],
	"trn-saya": ["纱夜", "澪，白天那张照片下面，还有人说别的吗？"],
	"trn-riku": ["陆", "葵，你刚才看见什么了？手机都快贴到脸上了。"],
	"trn-soma": ["苍真", "葵，评论里有没有人提到为什么叫茧？"],
}

# The nickname is a local rumor. None of the hypotheses is confirmed here.
const DISCUSSION := [
	["葵", "有个人说，叫它茧是因为里面发生什么，外面根本看不见。"],
	["陆", "这话套在咱们车上也行啊。外头连树影都快看不清了。"],
	["", "窗外掠过一盏孤零零的路灯。葵往下划了几次，页面一直转不动。"],
	["葵", "哎，又没信号。还好刚才那几条看过了。"],
	["纱夜", "我小时候养过蚕。它结茧以后，我还以为它死了。", "worried"],
	["纱夜", "后来盒子里只多了只白蛾。明明天天去看，也不知道它什么时候长的翅膀。"],
	["陆", "那镇子里的人进去一趟，也会变个样？"],
	["苍真", "蚕本来就会变成蛾。镇子里的事还没人说得清。"],
	["葵", "可帖子里还说「进去的东西会被茧吞掉」。是只困住人，还是连东西也会不见？", "worried"],
	["陆", "那我捡块石头带进去试试，看它吞不吞。"],
	["葵", "你先把自己带出来再说。"],
	["", "车轮压过接缝，镜头盖碰了下扶手。陆扶住膝上的 DV，窗外的灯比刚才更稀了。"],
	["葵", "还有个回复，说他在雾里等了好久，朋友却说他才进去一会儿。", "worried"],
	["苍真", "在白雾里迷了方向是会觉得久。不过先看下你的 DV——"],
	["陆", "……等等。我的取景框怎么还停在 23:57？手表都快 23:59 了。"],
	["", "陆凑近屏幕看了一眼。取景器里的秒数还在走，可车厢里却慢了一截。"],
	["澪", "下车以后，你的 DV 也得跟我们一起进去。", "worried"],
	["纱夜", "不管里面几点，说好了五个人一起。谁也不许单独留下。"],
	["苍真", "站台地图背面写了回程时间。天一亮就搭第一班车回去，别走散了。"],
	["陆", "嘘……刚才窗外还有光来着。"],
	["", "玻璃上只剩他们五个人的影子。窗外连山的形状也被白雾吞没了。"],
	["纱夜", "是要进隧道了吗？", "startled"],
]

static func discussion(action: String) -> Array:
	var lines: Array = [OPENING[action]]
	lines.append_array(DISCUSSION)
	return lines

# Dialogue indices include the selected opening line. Separate from the
# committed arrival, so inspecting the windows cannot unlock the door early.
static func approach_at(line: int) -> float:
	if line >= 21:
		return 1.0
	if line >= 12:
		return 0.65
	if line >= 3:
		return 0.22
	return 0.0

static func remaining(flags: Dictionary) -> Array[String]:
	var names: Array[String] = []
	for talk: Array in COMPANIONS.values():
		if not flags.get(talk[0], false):
			names.append(talk[1])
	return names

static func on_fog_line(flags: Dictionary) -> bool:
	# Earlier saves recorded the conversation or arrival without a line-change flag.
	return flags.get("linearTrainFogLine", false) or flags.get("linearTrainArrived", false) or remaining(flags).size() < COMPANIONS.size()

static func frame(pose: Pose) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = PASSENGERS
	texture.region = Rect2(Vector2(pose * POSE_SIZE.x, 0), Vector2(POSE_SIZE))
	texture.filter_clip = true
	return texture

static func passenger(parent: Node2D, pose: Pose, foot: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = frame(pose)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.scale = Vector2(0.5, 0.5)
	sprite.position = foot - Vector2(0, 28)
	sprite.z_index = roundi(foot.y * 2)
	parent.add_child(sprite)
	return sprite

static func furnish(view: Node2D) -> void:
	# The CG looks down the aisle toward the cab, with the rainy windows on the left.
	# Join the right-hand pair of window seats into its long upholstered bench.
	for x in [384,416,448]:
		view.add_art({"region":[134,172,64,80],"at":[x,86],"extent":[32,40],"depth":86}, "train-night-64")
	var bench := preload("res://content/train-facing-bench.png")
	var back := AtlasTexture.new()
	back.atlas = bench
	back.region = Rect2(0,23,320,63)
	back.filter_clip = true
	for x in [64,352]:
		view.sprite(bench,Vector2(x,215),105,Vector2(160,43))
		# The upholstered back conceals the seated boys' lower bodies in the cutaway.
		view.sprite(back,Vector2(x,226.5),253,Vector2(160,31.5))
	# Fold the end wall into the cutaway. The two panes run across the width of the coach.
	var end_wall := Polygon2D.new()
	end_wall.texture = preload("res://content/train-night-64.png")
	end_wall.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	end_wall.polygon = PackedVector2Array([Vector2(549,58),Vector2(537,91),Vector2(518,139),
		Vector2(518,223),Vector2(536,258),Vector2(549,258)])
	# Sample the original coach's timber pillar and floor molding.
	end_wall.uv = PackedVector2Array([Vector2(495,24),Vector2(476,46),Vector2(460,69),
		Vector2(460,228),Vector2(481,248),Vector2(495,248)])
	end_wall.z_index = 208
	view.world.add_child(end_wall)
	var gangway := Polygon2D.new()
	gangway.name = "EndGangway"
	gangway.texture = preload("res://content/train-gangway.png")
	gangway.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	gangway.polygon = PackedVector2Array([Vector2(549,102),Vector2(518,139),Vector2(518,223),Vector2(549,186)])
	var size := gangway.texture.get_size()
	gangway.uv = PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
	gangway.z_index = 209
	view.world.add_child(gangway)
	# This cutaway keeps only the sill and the bottoms of the platform-side leaves.
	var sill_light: Sprite2D = view.sprite(view.glow_texture,Vector2(235,218),96,Vector2(106,42))
	sill_light.name = "LightFromPlatform"
	sill_light.self_modulate = Color(1.0,0.79,0.48,0)
	var light_material := CanvasItemMaterial.new()
	light_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sill_light.material = light_material
	var threshold: Sprite2D = view.add_art({"region":[6,0,128,23],"at":[253,253],"extent":[70,8],
		"depth":97},"departure-platform-64")
	threshold.name = "PlatformSill"
	threshold.modulate.a = 0.0
	for side in 2:
		var leaf: Sprite2D = view.add_art({"region":[506+side*70,218,70,29],
			"at":[253+side*35,244],"extent":[35,14.5],"depth":258}, "train-night-64")
		leaf.name = "NearDoorLeft" if side == 0 else "NearDoorRight"
	# A short grab post is bolted to the bench end. Its empty ring stays on the train.
	var bar := PackedVector2Array([Vector2(353,237),Vector2(353,168),Vector2(354,165),Vector2(357,164),
		Vector2(362.5,164),Vector2(362.5,170)])
	for edge in [false,true]:
		var pipe := Line2D.new()
		pipe.points = bar
		pipe.width = 1.2 if edge else 3.4
		pipe.default_color = Color("#b29968") if edge else Color("#433b32")
		pipe.joint_mode = Line2D.LINE_JOINT_ROUND
		pipe.z_index = 432
		view.world.add_child(pipe)
	var hanger := Line2D.new()
	hanger.points = PackedVector2Array([Vector2(362.5,169),Vector2(362.5,174),Vector2(364.8,176.5),
		Vector2(364,179),Vector2(361,179),Vector2(360.1,176.5),Vector2(362.5,174)])
	hanger.width = 1.4
	hanger.default_color = Color("#b6a68c")
	hanger.z_index = 433
	view.world.add_child(hanger)

static func open_near_door(world: Node2D, amount: float) -> void:
	world.get_node("NearDoorLeft").position.x = 253.0 - 35.0 * amount
	world.get_node("NearDoorRight").position.x = 288.0 + 35.0 * amount
	world.get_node("PlatformSill").modulate.a = amount
	world.get_node("LightFromPlatform").self_modulate.a = amount * 0.27

static func seat_party(world: Node2D) -> Node2D:
	var group := Node2D.new()
	group.name = "SeatedParty"
	world.add_child(group)
	for entry: Array in [[Pose.MIO_SIT,Vector2(372,131)], [Pose.SAYA_SIT,Vector2(404,131)],
			[Pose.AOI_SIT,Vector2(438,131)], [Pose.RIKU_SIT,Vector2(450,230)], [Pose.SOMA_SIT,Vector2(399,230)]]:
		passenger(group,entry[0],entry[1])
	return group

var riders := {}
var gestures := {}
var time_aboard := 0.0
var city_scroll := 0.0
var speed := 22.0
var announced := false
var leaving := false

func populate() -> void:
	name = "CityPassengers"
	for pose: Pose in COMMUTERS:
		var info: Dictionary = COMMUTERS[pose]
		var person := passenger(self, pose, info.foot)
		riders[pose] = person
		gestures[pose] = [person.texture, frame(info.gesture)]

func idle(delta: float, quiet: bool) -> void:
	if leaving:
		return
	if not quiet:
		time_aboard += delta
		speed = move_toward(speed, 0.0 if announced else 22.0, delta * 16.0)
		city_scroll += speed * delta
	var t := time_aboard
	set_gesture(Pose.PAPER_READ, not quiet and fmod(t + 3.8, 7.4) < 1.0)
	# The child lifts a boot and grabs their hat; the parent's response follows.
	set_gesture(Pose.CHILD_SEATED, not quiet and fmod(t + 1.4, 10.5) < 1.9)
	set_gesture(Pose.PARENT_SEATED, not quiet and fmod(t + 0.8, 10.5) < 1.55)
	set_gesture(Pose.CODER, not quiet and fmod(t + 5.3, 13.0) < 2.1)
	set_gesture(Pose.EAR_STRAP, announced or (not quiet and fmod(t + 2.0, 14.1) < 1.6))

func set_gesture(pose: Pose, alternate: bool) -> void:
	riders[pose].texture = gestures[pose][int(alternate)]

func step_to_exit(distance: float, path: Curve2D, person: Sprite2D, stride: Array) -> void:
	var foot := path.sample_baked(distance)
	person.texture = stride[int(distance / 6.0) % 2]
	person.position = (foot - Vector2(0, 28 + absf(sin(distance * 0.19)))).round()
	person.z_index = roundi(foot.y * 2)
	person.modulate.a = clampf((path.get_baked_length() - distance) / 8.0, 0.0, 1.0)

func leave_at_stop(door: Callable, sound: Callable, finished: Callable) -> void:
	leaving = true
	set_gesture(Pose.EAR_STRAP, true)
	var seq := create_tween()
	seq.tween_callback(sound.bind("door", -5.0))
	seq.tween_method(door, 0.0, 1.0, 0.42)
	seq.tween_interval(0.04)
	# The family shares a lane. The coder puts his laptop away after the others rise.
	var departures := [[Pose.EAR_STRAP,0.0,196], [Pose.PAPER_READ,0.20,157],
		[Pose.PARENT_SEATED,0.78,177], [Pose.CHILD_SEATED,0.94,179], [Pose.CODER,1.95,164]]
	for entry: Array in departures:
		var pose: Pose = entry[0]
		var person: Sprite2D = riders[pose]
		var start: Vector2 = COMMUTERS[pose].foot
		var door_x := SILL.x - 10.0
		var threshold_y := SILL.y
		if pose == Pose.CHILD_SEATED:
			start = COMMUTERS[Pose.PARENT_SEATED].foot + Vector2(21,2)
			door_x += 21.0
			threshold_y += 2.0
		var path := Curve2D.new()
		for at: Vector2 in [start, Vector2(start.x,entry[2]), Vector2(door_x,entry[2]), Vector2(door_x,threshold_y)]:
			path.add_point(at)
		var delay: float = entry[1]
		var first_step: Pose = COMMUTERS[pose].step
		var stride := [frame(first_step), frame(first_step + 5)]
		var stand: Texture2D = frame(Pose.CODER_LEAVE) if pose == Pose.CODER else stride[0]
		seq.parallel().tween_callback(person.set_texture.bind(stand)).set_delay(delay)
		var distance := path.get_baked_length()
		var first_step_at := 1.16 if pose in [Pose.PARENT_SEATED,Pose.CHILD_SEATED] else delay + .16
		seq.parallel().tween_method(step_to_exit.bind(path,person,stride),0.0,distance,distance/112.0).set_delay(first_step_at)
		if pose in [Pose.PAPER_READ, Pose.CHILD_SEATED]:
			seq.parallel().tween_callback(sound.bind("step_wood",-14.0)).set_delay(delay + distance/112.0)
	seq.tween_callback(sound.bind("door", -7.0))
	seq.tween_method(door, 1.0, 0.0, 0.38)
	seq.tween_callback(finished)

static func seat_objects(fog: bool) -> Array:
	var result := []
	for action: String in RIDERS:
		var rider: Dictionary = RIDERS[action]
		for pose: Pose in rider.poses:
			var info: Dictionary = COMMUTERS[pose]
			var tile: Vector2i = info.tile
			var standing := pose == Pose.EAR_STRAP
			if fog and standing:
				continue
			var object := preload("res://scripts/village_terraces.gd").point(
				"trn-empty-seat" if fog else action, "空座位" if fog else rider.label, tile.x, tile.y)
			object.id = "trn-rider-%d" % pose
			# Allow a step of space in front of the passenger, and frame the actual seat.
			if not standing:
				object.cells.append([tile.x, tile.y + 1])
			object.focusAt = [info.foot.x, info.foot.y - (15 if pose == Pose.CHILD_SEATED else 23)]
			object.focusOnArt = true
			result.append(object)
	return result

static func install(maps: Dictionary) -> void:
	var room: Dictionary = maps["prologue-train"].duplicate(true)
	var cells := []
	for y in int(room.height):
		for x in int(room.width):
			cells.append([x,y,0,x,y])
	room.tilemap = {"tile_size":64,"sources":[{"id":0,"atlas":ROOM.get_file().get_basename()}],
		"layers":[{"name":"Carriage","z":-6,"cells":cells}]}
	room.props.clear()
	room.lights.clear()
	# The new door and wall share the bench baseline. Approach from row 4.
	for x in int(room.width):
		room.solids[3*int(room.width)+x] = 1
		if x in range(2,7) or x in range(11,16):
			room.solids[7*int(room.width)+x] = 1
	maps["prologue-train"].linear_layout = room
