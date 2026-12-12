# 第四章旧校地图母版

这组 ImageGen 母版用于东岸坡路、前院、玄关和旧校的五间室内。运行资源位于 `godot/content/`。在仓库根目录安装 Pillow 后执行 `python art-src/school-campus/build.py`，随后执行 `pwsh godot/tools/godot.ps1 import`。裁图区域、成品尺寸与图集位置都在[加工脚本](build.py)中。

| 母版 | 用途 |
| --- | --- |
| `river-path-master.png`、`court-path-master.png` | 连续俯视地表，按 24×16 和 23×16 格输出。台阶、排水沟、门柱、树和家具在游戏中另行放置。 |
| `facade-western-master.png`、`wing-master.png` | 校舍主楼、砖柱和铁门、围栏、两翼。翼楼母版下排另有镜架与格纸、豆苗盆、保健室屏风。 |
| `bridge-abutment-master.png` | 东岸木桥末端的栏柱、石砌承托、低翼墙，以及接进泥路的石板落地段。加工为 320×272 像素，地图中按 160×136 放置，与桥板上下边接齐。 |
| `yard-objects-master.png`、`stone-and-cupboard-master.png` | 树池长凳、豆圃、水槽、避难箭头、侧门扇、桥灯、石阶、排水沟、挡土墙和关闭的鞋柜。长凳前缘和树池分层，侧门开合共用一片门扇。 |
| `surfaces-master.png`、`fixtures-master.png`、`library-master.png` | 室内地板与墙裙、基础门窗和校用家具、书库家具。 |
| `evidence-objects-master.png` | 交叉封板和右框半印、广播室开门时的台灯、书包钩、鞋格、移交牌、登记桌、两张目标课桌及广播器材。 |
| `corridor-and-drain-master.png`、`entrance-views-master.png` | 长廊门内的教室和保健室、窗外的桥栏与灯、十五日封门通知、排水箅和清扫车。玄关两扇门各自显示对应的房间，外立面的双扇门内可见矮鞋柜。 |
| `room-furnishings-master.png` | 教室后排的书包矮柜、保健室洗手盆与换药推车、长廊候坐长凳和窗下暖气、书库北墙的移交侧门。 |
| `library-light-and-fern-master.png` | 书库的旧黄铜壁灯和陶盆蕨类，替换残留的旧版低精度灯具与亮绿色盆栽。 |
| `broadcast-furniture-master.png` | **已撤回的家具试稿**。按用户反馈恢复原广播室摆设，新图集及加工步骤已移除；母版、蓝图和提示词仅保留作历史资料，不接入游戏。 |
| `facade-master.png`、`river-master.png`、`yard-master.png` | 第一版母版归档。梅花界石仍从首版立面裁取。 |

`school-details.png` 每格为 256×192 像素，精灵按底边中点对齐，在地图中以二分之一尺寸绘制。调整时一并核对[地图中的 Detail 顺序、脚点与碰撞](../../godot/scripts/school_campus.gd)以及[第四章的实际调查格](../../godot/scripts/linear_chapter4.gd)。

苍真查封板与纱夜听回声的 CG 母版在 [cg 目录](../cg)，台脚遗物 CG 的柜式台修订母版在 [chapter-polish](../chapter-polish/README.md)。六秒门外短片使用前两张母版及同步修订的广播台近景。安装 Pillow 和 FFmpeg（或 `imageio-ffmpeg`）后执行 `python art-src/investigation/chapter4/cut.py` 可重新生成。门框半印、外钉、卡座、台脚眼镜和格纸共同用于核对地图、CG 与短片。[调查素材与短片记录](../investigation/chapter4/README.md)

2026-12-12，广播室 CG 和调查图通过内置 ImageGen 对齐地图的柜式控制台、木椅、左灯右话筒与双窗，短片第一镜重新裁切以显示静止卷轴。制灯铺继续使用雨夜窗景。CG 加工见 [chapter-polish](../chapter-polish/README.md)，地图家具试改标记为已撤回的历史稿。

坡路中段平台复用 `godot/content/village-granite-stairs-64.png` 中三块踏面的平整顶面。石阶外缘使用该图集原有的两列苔石。完整的校门和开门事件在前院，坡路北端沿平地出图。
