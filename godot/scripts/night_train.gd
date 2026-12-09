extends RefCounted

const ROOM := "res://content/train-night-64.png"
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
	["", "车轮压过接缝，桌板轻轻一响。陆扶住膝上的 DV，窗外的灯比刚才更稀了。"],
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
