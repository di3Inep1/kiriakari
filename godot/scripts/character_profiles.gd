class_name CharacterProfiles
extends RefCounted

const ENTRIES := [
	{
		"id": "mio",
		"name": "澪",
		"tag": "安静细心 · 雾灯町旧居者",
		"slot": 0,
		"bust": "res://content/title-cast-child-mio.png",
		"truth_bust": "res://content/portrait-mio-revealed.png",
		"bio": "雾灯高校一年级生。童年曾与双胞胎姐姐「栞」住在雾灯町，七年前山洪后随家人搬离，此后对那晚的记忆一直十分模糊。",
		"detail": "性格沉静，习惯把事情先记在心里再行动。左手腕常年系着一条深色编织表带，随身带着姐姐当年留下的旧信。",
		"truth_tag": "真身 · 双子长女「栞」",
		"truth_note": "七年前用红白巫女服将妹妹反锁在钟楼的人正是「栞」。点亮引灯的刹那，被尘封的记忆已全部苏醒。"
	},
	{
		"id": "saya",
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
		"name": "凪婆婆 & 阿澄",
		"tag": "灯见街 · 制灯人与裱纸匠",
		"slot": 3,
		"bust": "res://content/title-cast-nagi.png",
		"bio": "守着灯见街西侧旧灯铺的凪婆婆，与祭典前夜在东南灯铺裁纸的裱纸匠阿澄。两人一辈子都在替雾灯町扎骨架、糊和纸。",
		"detail": "她们记得姐姐「栞」小时候提灯哼歌的样子，也在等那一盏没写名字的素白纸灯把妹妹领回来。"
	},
	{
		"id": "shiori",
		"name": "红白巫女「栞」",
		"tag": "山中传闻 · 守灯的影子",
		"slot": 1,
		"bust": "res://content/title-cast-shiori.png",
		"bio": "都市传说里在雾灯神社敲响第十三声钟的红白巫女。暴雨夜的参道与废弃校舍长廊里，总能看见她长发遮脸、一闪而逝的无影残影。",
		"detail": "传言说她会把迷路的人永远留在 23:59。可每一次她在雨雾里抬起手时，风里漏出的却是含糊而焦急的「……快走……」。",
		"truth_tag": "真·「澪」 · 被锁在七年前的妹妹",
		"truth_note": "真正穿着偏大红白巫女服被反锁在 07·16 钟楼里的，是右利手的妹妹「澪」。七年来她从没害过任何人，一直在拼命警告闯入者离开。"
	}
]
