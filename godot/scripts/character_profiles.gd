class_name CharacterProfiles
extends RefCounted

const ENTRIES := [
	{
		"id": "mio",
		"age": "17 岁",
		"height_cm": 158,
		"hair": "栗棕齐颌短发，橙色发夹别住一侧刘海。",
		"outfit": "米白色帆布夹克罩在藏青水手服外，领缘两道白线，胸前系红领巾。门襟和袖口有明车线，布面平整，肘弯处形成折痕。",
		"figure": "身形纤细，肩线略收，习惯把包带握在身前。",
		"name": "澪",
		"tag": "安静细心 · 雾灯町旧居者",
		"slot": 0,
		"bust": "res://content/profiles/mio-theme.png",
		"truth_bust": "res://content/portrait-mio-revealed.png",
		"bio": "雾灯高校学生。童年曾与双胞胎姐姐「栞」住在雾灯町，七年前山洪后随家人搬离，此后对那晚的记忆一直十分模糊。",
		"detail": "性格沉静，习惯把事情先记在心里再行动。左手腕常年系着一条深色编织表带，随身带着姐姐当年留下的旧信。",
		"truth_tag": "真身 · 双子长女「栞」",
		"truth_note": "七年前用红白巫女服将妹妹反锁在钟楼的人正是「栞」。点亮引灯的刹那，被尘封的记忆已全部苏醒。"
	},
	{
		"id": "saya",
		"age": "17 岁（美术暂定）",
		"height_cm": 160,
		"hair": "暖棕色长卷发半束，灰青色蝴蝶结束在脑后。",
		"outfit": "白尖领衬衫配红领结、藏青百褶裙。米色绞花针织外套有立体辫纹和罗纹袖口，袖子柔软地堆在腕边。",
		"figure": "肩线圆润，身形匀称。折纸时低头含肩，双手靠拢。",
		"name": "纱夜",
		"tag": "温柔青梅 · 同行伙伴",
		"slot": 7,
		"bust": "res://content/title-cast-saya-seated.png",
		"truth_bust": "res://content/title-cast-saya-echo-seated.png",
		"bio": "和澪同班的青梅竹马，灰青色发带配米色针织开衫。总是记得带伞和多余的饭团，细心照料着容易走神的澪。",
		"detail": "胆子其实不大，却总在关键时刻鼓起勇气留在同伴身边。对澪的过往始终抱着温柔的体谅，不愿轻易揭开伤疤。",
		"truth_note": "在所有线索串联起来后，她看穿了村子里并无吃人的鬼怪，却也在转身催促逃离时成了最后的见证者。"
	},
	{
		"id": "aoi",
		"age": "18 岁",
		"height_cm": 166,
		"hair": "高马尾扎明黄色大蝴蝶结，深色发底间穿插莓果粉挑染。",
		"outfit": "敞领白衬衫、松系的红领结与藏青短褶裙，外套系在腰间。金耳饰、粉色美甲和雏菊手机壳相互呼应。",
		"figure": "腿长，腰胯线条分明。举手机时重心落在一侧，肩胯自然错开。",
		"name": "葵",
		"tag": "元气辣妹 · 怪谈摄影迷",
		"slot": 8,
		"bust": "res://content/title-cast-aoi-silhouette.png",
		"truth_bust": "res://content/title-cast-aoi-silhouette-echo-soft-light.png",
		"bio": "喜欢街头时尚和怪谈摄影的同班女生。深蓝发底配莓果粉挑染高马尾，系着标志性的明黄色发带；白衬衫配红色领结，习惯把藏青校服外套系在腰间。耳饰和粉色指甲油都是她自己选的。",
		"detail": "性格直爽胆大，手机从不离手，最爱追着都市怪谈跑去现场打卡。嘴上总嫌山路难走，真遇到同伴落单时却比谁都先冲出去。",
		"clues": [
			["paradoxRockslide", "暴雨后南巷长满青苔的落石最底端，卡着她的明黄色发带与仍在微弱发光的碎屏手机。"]
		],
		"truth_note": "她在暴雨的神社拍到了红白巫女警告快逃的录像，最终没能走出那场被刻意错开的 07·15 塌方。"
	},
	{
		"id": "riku",
		"age": "17 岁（美术暂定）",
		"height_cm": 172,
		"hair": "蓬松的棕色短发，额前和头顶都有向外翘的发束。",
		"outfit": "藏青西装式校服外套、白衬衫、稍松的红领带。肩带挂旧式 DV，随身带小相机挂饰。",
		"figure": "结实轻快，肩背舒展。取景时手臂先抬起，身体自然前倾。",
		"name": "陆",
		"tag": "摄影社 · 老式 DV 狂热粉",
		"slot": 5,
		"bust": "res://content/title-cast-riku-viewfinder.png",
		"truth_bust": "res://content/title-cast-riku-viewfinder-echo-soft-light.png",
		"bio": "爱背着老式 DV 相机到处拍素材的男生，脖子上挂着刚换不久的复古铜相机挂饰。总爱插科打诨调节气氛，其实是社团里行动力最强的人。",
		"detail": "遇到灵异传闻第一反应永远是「先开机录下来」，但拍完也会认真把相机借给同伴检查。",
		"clues": [
			["paradoxWell", "现世溢满黑水的石井边缘，捞出了他那枚原本崭新、此刻却已结满七年绿锈的铜相机挂饰。"]
		],
		"truth_note": "他的 DV 镜头最先拍到了双子旧照与窗缝里的异常，也因此第一个被留在了七月十五日的枯井深处。"
	},
	{
		"id": "soma",
		"age": "18 岁",
		"height_cm": 178,
		"hair": "深色短发偏分，鬓角整齐，几缕额发落在矩形细框眼镜上方。",
		"outfit": "白尖领衬衫与红领带，藏青 V 领针织套头衫的领缘有两道白线。随身带书和笔记本。",
		"figure": "高瘦、肩背平直。读书时头略低，一手托书，一手翻页。",
		"name": "苍真",
		"tag": "民俗社 · 冷静记录者",
		"slot": 6,
		"bust": "res://content/title-cast-soma.png",
		"truth_bust": "res://content/title-cast-soma-echo-soft-light.png",
		"bio": "戴细框眼镜的民俗社成员，说话言简意赅，习惯把地图、时刻表和借阅记录一一抄进随身笔记本里核对。",
		"detail": "比起怪谈传闻，更相信白纸黑字的日期与物理痕迹。越是慌乱的时候，越会先去确认出口与时间线。",
		"clues": [
			["paradoxBroadcast", "07·12 尚未钉封的旧校广播室总控台旁，静静放着他碎了一边镜片的眼镜与最后一页笔记。"]
		],
		"truth_note": "他通过体检簿和日期记录几乎推导出全部真相，却在灯灭后被拖入尚未封门的那一夜。"
	},
	{
		"id": "ren",
		"age": "52 岁（美术暂定）",
		"height_cm": 174,
		"hair": "帽檐下露出短而微卷的深色鬓发。",
		"outfit": "深蓝铁路制服配硬檐帽、金色袖线与旧皮革斜挎包，惯用铁制检票钳。",
		"figure": "肩宽，站姿挺直。侧身回望时，一手自然垂在票钳旁。",
		"name": "莲",
		"tag": "雾灯站 · 旧制服站务员",
		"slot": 2,
		"bust": "res://content/title-cast-ren.png",
		"bio": "常年守在雾灯站台的老站务员，穿着笔挺却微旧的深蓝铁路制服，手里总攥着一把沉甸甸的铁制检票钳。",
		"detail": "在七年后的现世坚决拦住所有试图下山进村的人；但在引灯映出的祭典之夜里，他只认当年那张「0716」车票。",
		"clues": [
			["renTruth", "07·17 凌晨 00:15 站在站台上的人就是他——他当年认出了左腕的月牙旧疤，却因怯懦替你隐瞒了七年。"]
		]
	},
	{
		"id": "nagi",
		"age": "74 岁（美术暂定）",
		"height_cm": 149,
		"hair": "银灰长发高高挽髻，鬓边有几缕松发。",
		"outfit": "暗梅色工作袍配赭黄围巾，宽袖口露出劳作的双手。",
		"figure": "身形矮小，背微驼。补灯时俯下肩，把灯稳稳托在膝前。",
		"name": "凪婆婆",
		"tag": "灯见街 · 制灯人",
		"slot": 3,
		"bust": "res://content/title-cast-nagi.png",
		"bio": "守着灯见街西侧旧灯铺的制灯人。一双手扎了大半辈子灯骨，孩子打过的绳结，她隔了许久也认得。",
		"detail": "她记得姐姐「栞」小时候提灯哼歌的样子，也在等那一盏没写名字的素白纸灯把妹妹领回来。"
	},
	{
		"id": "shiori",
		"age": "祭典时 10 岁，现世计年 17 岁",
		"height_cm": 158,
		"hair": "长深发垂在背后，宽红蝴蝶结束住发束。",
		"outfit": "宽大的白衣、绯袴和红色系绳，手持御币。",
		"figure": "身高按巫女显形时的剪影取值。祭典服偏大，宽袖垂过腕部，转身时脸隐在发侧。",
		"name": "红白巫女「栞」",
		"tag": "山中传闻 · 守灯的影子",
		"slot": 1,
		"bust": "res://content/title-cast-shiori.png",
		"bio": "都市传说里在雾灯神社敲响第十三声钟的红白巫女。暴雨夜的参道与废弃校舍长廊里，总能看见她长发遮脸、一闪而逝的无影残影。",
		"detail": "传言说她会把迷路的人永远留在 23:59。可每一次她在雨雾里抬起手时，风里漏出的却是含糊而焦急的「……快走……」。",
		"truth_tag": "真·「澪」 · 被锁在七年前的妹妹",
		"truth_note": "真正穿着偏大红白巫女服被反锁在 07·16 钟楼里的，是右利手的妹妹「澪」。七年来她从没害过任何人，一直在拼命警告闯入者离开。"
	},
	{
		"id": "asumi",
		"age": "36 岁（美术暂定）",
		"height_cm": 161,
		"hair": "乌黑长发在后颈松松挽成低髻，两侧留细碎鬓发。",
		"outfit": "靛蓝工作和服、浅色内领与围裙，手中展开透光的和纸。",
		"figure": "体态匀称，前臂有力。抬纸时手肘分开，目光顺着纸面检查纤维。",
		"name": "阿澄",
		"tag": "东南灯铺 · 裱纸匠",
		"slot": 4,
		"bust": "res://content/title-cast-asumi.png",
		"bio": "在灯见街东南的灯铺裁纸。祭典前夜，阿澄对着灯光展开和纸，仔细挑出最适合糊灯的那一张。",
		"detail": "凪婆婆扎骨架，她来裱纸。镇上的素白纸灯也经过这双手。"
	},
	{
		"id": "child_mio",
		"age": "10 岁",
		"height_cm": 136,
		"hair": "齐颌棕色短发和细齐刘海，一侧夹着橙色发夹。",
		"outfit": "雾蓝色开衫罩住象牙白圆领连衣裙，双手拎着一盏红色花纹小提灯。",
		"figure": "儿童比例，肩窄，手脚小。提灯靠近身体，两肘微弯。",
		"name": "童年澪",
		"tag": "儿时回忆 · 提灯的孩子",
		"bust": "res://content/title-cast-child-mio.png",
		"truth_bust": "res://content/title-cast-child-mio-echo.png",
		"bio": "住在雾灯町时的澪。记忆里的她曾和姐姐在车站等车，在屋檐下捧着纸鹤，也在神社一起护过灯火。",
		"detail": "小提灯要用两只手才能拎稳。听姐姐说话时，她会先抬起脸。"
	}
]

const MEDIA := {
	"theme": "主题立绘", "echo": "Echo 立绘", "pixel": "像素小人",
	"photo": "主题真人二创", "photo_echo": "Echo 真人二创",
}

const SERIES := {
	"illustration": "双姿态插画",
	"cover": "杂志封面",
	"group": "群像",
}
const ILLUSTRATED_CAST := {
	"mio": ["提灯探路", "站台读信", "侧倚站柱", "提灯回眸"],
	"saya": ["窗边折鹤", "回身撑伞", "掌上纸鹤", "雨中转身"],
	"aoi": ["抬手抢拍", "展示发现", "叉腰回望", "抬手理发带"],
	"riku": ["蹲身取景", "比出取景框", "转身拍摄", "查看回放"],
	"soma": ["执笔记录", "台阶查书", "推眼镜", "比对记录"],
}
const MIKO_WORKS := {
	"illustration": ["廊下提灯", "台阶上的纸鹤"],
	"cover": ["回望雾灯町", "灯火微明"],
}

static func works(series: String, id := "") -> Array[Dictionary]:
	if series == "group":
		return [
			{"title": "《放学后》 · 手绘版", "path": "res://content/profiles/works/group-original.jpg"},
			{"title": "《放学后》 · 写实厚涂版", "path": "res://content/profiles/works/group-painterly.jpg"},
		]
	if not ILLUSTRATED_CAST.has(id) or series not in ["illustration", "cover"]:
		return []
	var result: Array[Dictionary] = []
	var offset := 0 if series == "illustration" else 2
	for index in 2:
		result.append({
			"title": ILLUSTRATED_CAST[id][offset + index],
			"path": "res://content/profiles/works/%s-%s-%02d.jpg" % [series, id, index + 1],
		})
	if id == "mio":
		for index in 2:
			result.append({
				"title": "巫女服 · " + MIKO_WORKS[series][index],
				"path": "res://content/profiles/works/%s-mio-miko-%02d.jpg" % [series, index + 1],
			})
	return result

static func pixel_pose(entry: Dictionary, direction := 0) -> Texture2D:
	if entry.id == "child_mio":
		return load("res://content/profiles/child-mio-pixel.png")
	return MapView.actor_frame(entry.slot, direction)

static func show_art(host: Container, entry: Dictionary, medium: String, unlocked: bool) -> void:
	var mount := PanelContainer.new()
	mount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mount.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mount.custom_minimum_size.y = 328
	mount.add_theme_stylebox_override("panel", GameHUD.skin(Color("#19282b"), Color("#92795288"), 2, 10, 1))
	host.add_child(mount)
	var column := VBoxContainer.new()
	mount.add_child(column)
	if medium == "pixel":
		var poses := GridContainer.new()
		var directions := ["正面", "左侧", "右侧", "背面"]
		var child: bool = entry.id == "child_mio"
		poses.columns = 1 if child else 2
		poses.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		poses.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(poses)
		for dir in (1 if child else directions.size()):
			var cell := VBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
			poses.add_child(cell)
			var pose := picture(cell, pixel_pose(entry, dir))
			pose.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var caption := GameHUD.text_label(directions[dir], 13, GameHUD.GOLD)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(caption)
		return
	var echo := medium in ["echo", "photo_echo"]
	var separate_echo := entry.has("truth_bust")
	if echo and separate_echo and not unlocked:
		var locked := GameHUD.text_label("收录结局 V「破茧」后\n可查看这张 Echo 立绘", 16, GameHUD.GOLD_BRIGHT)
		locked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		locked.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		locked.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(locked)
		return
	var asset: String = entry.bust
	if medium in ["photo", "photo_echo"]:
		var suffix := "-echo" if echo and separate_echo else ""
		asset = "res://content/profiles/%s%s.jpg" % [entry.id, suffix]
	elif echo and separate_echo:
		asset = entry.truth_bust
	picture(column, load(asset))
	if echo and not separate_echo:
		var caption := GameHUD.text_label("标题的日常与雾中版本共用此造型", 13, GameHUD.GOLD)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(caption)

static func picture(parent: Container, texture: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = texture
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(pic)
	return pic
