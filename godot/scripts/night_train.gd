extends RefCounted

const ROOM := "res://content/train-night-64.png"
const TALKS := {
	"trn-aoi": ["trnTalkedAoi", "葵", [
		["葵", "你看，帖子里这个人说，他在雾里等了一整晚。"],
		["澪", "来接他的人呢？"],
		["葵", "说他刚进站就出来了。两个人到现在还在下面吵。"],
		["澪", "你信谁？"],
		["葵", "……我有点怕他们都没说谎。"],
	]],
	"trn-saya": ["trnTalkedSaya", "纱夜", [
		["纱夜", "小时候我养过蚕。结了茧就不动了，我还哭了一场。"],
		["澪", "以为它死了？"],
		["纱夜", "嗯。后来有天早上，纸盒里多了只白蛾。"],
		["纱夜", "我天天守着，连它什么时候长出翅膀的都没看见。"],
		["澪", "……从外面看，真的一点都没变啊。"],
	]],
	"trn-riku": ["trnTalkedRiku", "陆", [
		["陆", "你看取景框。外头一黑，窗上又是咱们几个。"],
		["澪", "你打算一直录到出雾？"],
		["陆", "嗯。谁要说咱们只进去了一分钟，我就放给他看。"],
		["澪", "可你的 DV 也在车上啊。"],
		["陆", "……也是。那得有人在外头拍咱们。"],
	]],
	"trn-soma": ["trnTalkedSoma", "苍真", [
		["苍真", "雾灯站没有信号。我在图背面记了发车时间。"],
		["澪", "你也信那个「时之茧」？"],
		["苍真", "山里坐一站，有时候觉得跟坐十站一样久。"],
		["苍真", "等回去对一下站台的钟。真少了一晚，再说。"],
	]],
}

static func remaining(flags: Dictionary) -> Array[String]:
	var names: Array[String] = []
	for talk: Array in TALKS.values():
		if not flags.get(talk[0], false):
			names.append(talk[1])
	return names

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
	maps["prologue-train"].linear_layout = room
