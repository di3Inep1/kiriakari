# 雾灯町：时之茧

Godot 4.7.2 + GDScript 原生版，支持 Windows 和 Android 横屏离线游玩。本地导出和 GitHub 正式版验收见 [发布流程](../docs/RELEASE.md)。Windows ZIP 解压后运行 `Kiriakari.exe`。

开发进展见 [项目总览（含剧透）](../docs/COCOON-PROJECT-SUMMARY.md)。本地试玩验证见 [QA](../docs/QA.md)。

技术栈基线（引擎版本、渲染器、代码风格、分层、数据管线、导出配置与硬约束）见 [`docs/TECH-STACK.md`](docs/TECH-STACK.md)。

## 开发环境

1. 安装 **Godot 4.7.2 标准版**（非 .NET）。从 [4.7.2-stable](https://github.com/godotengine/godot/releases/tag/4.7.2-stable) 下载对应平台的引擎，解压到 `godot/.godot-bin/`（该目录不入库），或设置环境变量 `GODOT_BIN` 指向可执行文件，或加入 `PATH`。
2. 日常任务统一走 `tools/godot.ps1`：

~~~powershell
pwsh godot/tools/godot.ps1 doctor              # 引擎 / 导出模板 / Android SDK / JDK / Node 一览
pwsh godot/tools/godot.ps1 import              # 无头导入，刷新 .godot/ 与资源索引
pwsh godot/tools/godot.ps1 run                 # 有窗口运行
pwsh godot/tools/godot.ps1 editor              # 打开编辑器
pwsh godot/tools/godot.ps1 test                # 十一套回归：流程、触屏、旧档、界面、旧校、入口、保存恢复与地图取景，独立用户目录
pwsh godot/tools/godot.ps1 export -Preset "Android ARM64"
node godot/tools/verify-content.cjs            # 不依赖引擎的内容校验
~~~

`godot/**` 变更时 CI 会跑内容校验、无头导入和端到端流程测试（`.github/workflows/godot.yml`）。VS Code 装好推荐扩展（godot-tools）后，任务面板里也有同样的命令。

线性试玩的范围、验收标准和分发说明见 [线性试玩基线](../docs/LINEAR-PREVIEW-BASELINE.md)。本地 `test` 与 CI 均覆盖原版全流程、照片主线、触屏与跳过可选提示、旧日历兼容路径；每套测试使用独立的用户数据目录。

地图取景专项为 `tests/map_framing.gd`，默认与 `--touch` 均纳入无头回归。窗口验收可加 `--capture --label=after`；截图保存在 `.godot/qa-art-polish/`。该专项要求用户目录位于项目 `.godot/qa-*` 下：Windows 设置隔离 `APPDATA`，Linux 设置隔离 `XDG_DATA_HOME`，不可使用真实玩家目录。素材重建与三项图像回归见 [视觉打磨源稿](../art-src/chapter-polish/README.md)。

## 运行

用 Godot 4.7.2 标准版打开 `project.godot`，等待导入完成，按 F5 运行。触屏拖动摇杆走格，面朝物件时调查。桌面也支持方向键或 WASD、E 调查、Q 切换现世和回忆、B 背包、J 手记。

短拨摇杆可以走一格。移动时，画面高亮的是这一格走完后能调查的位置。此时按调查会在到达后执行一次。

游戏采用独立 1280×720 的 16:9 渲染画布，桌面默认窗口为 1664×960，其他窗口大小等比适配。右侧为地点、角色、背包、手记、存档与选择项，底部固定为探索操作或对白；长对白在底部滚动，触屏摇杆只在外围控制区活动。对话、选项、菜单开关不改变地图镜头与渲染尺寸。日期与雾搜倒计时保留在游戏区，背包与调查资料使用独立页面。

标题的「开始旅程／继续旅程」直接进入新路线；「章节与存档」可查看队伍和重新开始。标题也提供游玩说明、声音和静稳模式设置。日期由剧情与物件触发，分头行动时切换操控人物。第三章章末可进入双子间章《隔窗两声》，读完后在章末选择第四章《门外的人》。旧校章依次操控澪、苍真和纱夜，工单排序、试音和证词核对均可中途存档。章节进度自动保存至独立的 `user://linear-preview.json`。原版的多槽存档、人物资料、结局收藏及跨设备备份归入「原版故事」，使用独立存储。

## Web 导出

`pwsh godot/tools/godot.ps1 export -Preset Web` 使用与编辑器版本匹配的导出模板，将游戏生成到 `godot/build/web/index.html`。通过 HTTP 服务打开该目录进行本机验证。浏览器存档保存在当前站点的 IndexedDB，旧 JavaScript 试玩的存档格式独立。在线发布见 [GitHub Pages 流程](../docs/RELEASE.md#github-pages)。

## Android 导出

一条命令准备全部工具链（Android SDK + 导出模板 + 调试 keystore，装在工作区内、不改系统 PATH，可重复执行）：

~~~powershell
pwsh godot/tools/setup-android.ps1
~~~

还需要 JDK 17（`JAVA_HOME` 指向即可）。装完用 `pwsh godot/tools/godot.ps1 doctor` 确认，Android 一行会列出 platforms 与 build-tools 版本。

~~~powershell
pwsh godot/tools/godot.ps1 export -Preset "Android ARM64"          # 输出 build/Kiriakari-Godot-arm64.apk
pwsh godot/tools/godot.ps1 export -Preset "Android"                # 含 x86_64，适合模拟器
~~~

`Android` 预设包含 ARM64 和 x86_64，适合模拟器测试；`Android ARM64` 只打 arm64，体积更小。测试版包名为 `com.kiriakari.thirteenthbell.godot`，由 Godot 自带的 debug keystore 自签，可直接安装（`minSdk 24`、`targetSdk 36`）。使用同一签名导出的两个 APK 可互相覆盖安装。

发布构建使用独立的 `com.kiriakari.thirteenthbell.mobile` 和发布证书，可以与测试版同时安装：

~~~powershell
pwsh godot/tools/godot.ps1 export -Preset "Android ARM64 Release"
~~~

正式 APK 要配置发布密钥。推荐使用 Godot 的发布签名环境变量，或在本地编辑器配置。GitHub 环境的配置方法见 [发布流程](../docs/RELEASE.md#第一次配置)。后续覆盖安装必须使用相同包名和证书。

## 存档和换包

调查地图上的存档灯，选择存档 1–12，确认后写入。已保存的卡片显示澪的头像、地图、引灯日期和实际保存时间，可滚动查看全部槽位；覆盖已有档会再次确认。按 Esc 打开暂停菜单，选择「读取存档」即可选择槽位；右上角「存档」和标题菜单也可读取、备份。死亡结局默认聚焦「读取最近存档」，也可选择其他槽位。若在雾中超时，还可以从本段搜寻的起点重试。

游戏会读取旧 Godot 试玩版在本应用内留下的存档。旧版单一手动档迁入「存档 1」，时间显示「旧版存档」；三槽版会原位保留并扩展到十二槽。想把进度带到其他安装包或设备时，先打开「存档备份」并复制备份，再在目标版本中选择「从剪贴板恢复」。跨设备时，可以把备份文字通过备忘录等方式带过去。新版备份格式为 v2，包含自动存档、十二个手动槽位及结局收藏，兼容导入 v1 备份。恢复时替换备份中非空的对应槽位、合并已收集的结局，并保留备份中为空的本地槽位。

旧网页和 WebView 版的存档使用不同的格式。

移动进度会定期保存。进入后台时立即记录最后站稳的位置，重新打开后从这里续玩。每个存档文件保留上一份有效快照，主文件无法读取时会尝试恢复。写入失败时，侧栏持续显示未保存警告与「重试存档」按钮；运行中的进度保留并定期重试。返回标题时若仍写入失败，会先要求选择重试、回到游戏或明确放弃未保存进度，不会悄悄退回旧档。

## 场景和剧情

- `content/world.json` 包含场景网格、碰撞、调查占地、道路和剧情资料。
- `scripts/map_view.gd` 加载场景地面，按纵深绘制物件与人物，并控制引灯、光点、雾和镜头。
- `scripts/rules.gd` 校验阶段解锁、前方调查格、道具、机关和结局条件。
- `scripts/story_actions.gd` 与 `scripts/puzzle_panel.gd` 分别实现调查分支和机关界面。

默认检出的内容可以直接导入 Godot。场景、素材和规则由本项目维护，Web 构建沿用同一套内容。家具、屋檐、植被和角色以独立层绘制，剧情判定与格子碰撞在 Godot 内执行。

原版与章节的移动碰撞统一由 `rules.is_open()` 校验。项目使用 `physics/2d/physics_engine="Dummy"`，TileMapLayer 负责绘制，地图实体和日期障碍由网格规则处理。这也避开了当前单线程 Web 模板中空物理任务组持续保留的问题。相关最小对照、完整流程和正常速度演出结果见 [QA](../docs/QA.md)。

原有合成配乐可用 `node tools/generate-audio.cjs` 重新生成。夕阳教室配乐、列车运行声、进隧道音效、普通结局报幕短曲、路过车辆、敲窗、旧校双短音与长音、林地脚步及东岸水声由 `node tools/generate-scene-audio.cjs` 生成，场景与混音由 `scripts/score.gd` 控制。

在 `godot/` 下运行 `node tools/generate-core-sfx.cjs` 可重建雨声、心跳、门锁、划火柴、翻纸、取得道具、电子干扰、石路脚步、木地板脚步和列车汽笛。合成器从固定种子、振荡器和滤波器生成 PCM。命令末尾可指定一个输出目录，用于和 `content/` 内的 WAV 逐字节比对。

中文界面使用基于 Noto Sans SC 的 Kiriakari UI 子集，许可证随字体保存在 `content/NotoSansSC-OFL.txt`。增改文案后，用已安装 FontTools 的 Python 运行 `python tools/subset-font.py <NotoSansSC[wght].ttf 路径>` 更新内置字库。脚本会校验项目文本所用字形。

## 音乐署名

普通封面的主菜单曲目为克洛德·德彪西的《亚麻色头发的少女》，Patrizia Prati 钢琴演奏。完整录音约 2 分 49 秒，播完从头循环，播放音量由游戏混音控制。[录音来源](https://commons.wikimedia.org/wiki/File:Claude_Debussy_-_I_Livre_Prelude_VIII..._%28...La_fille_aux_cheveux_de_lin%29_-_Patrizia_Prati.ogg) · [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)

达成真结局后的主菜单使用萨蒂《第一号格诺西安舞曲》，La Pianista 钢琴演奏。录音文件按原样收录，播放音量由游戏混音控制。[录音来源](https://commons.wikimedia.org/wiki/File:Satie_-_Gnossienne_1.ogg) · [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/)

## 验证

用临时用户数据目录运行自动流程，避免覆盖试玩存档。

~~~powershell
$env:APPDATA = Join-Path (Resolve-Path '.') '.godot/qa-user'
godot --headless --path . --script res://tests/journey.gd
~~~

测试覆盖移动与调查、序章触发、雾中搜寻、存档恢复、日期线索、四个机关、六条结局及标题插画切换。

阶段 1.5 新增 `tests/linear_dock.gd`（已纳入本地 test 与 CI）以及需要真实窗口的 `tests/linear_cinematics.gd`。在 `godot/` 下使用全新的独立 QA 目录运行正常时序测试：

~~~powershell
$qaDir = Join-Path (Resolve-Path .godot).Path ('qa-cinematics-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $qaDir | Out-Null
$previousAppData = $env:APPDATA
try {
    $env:APPDATA = $qaDir
    & ./.godot-bin/Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 960x540 --script res://tests/linear_cinematics.gd
} finally {
    $env:APPDATA = $previousAppData
}
~~~

专项测试覆盖电车等待与焦点丢失、DV 首次播放完整时序、章末黑幕与恢复存档，使用正常游戏处理和静音测试输出。详见 [阶段 1.5 精修记录](../docs/LINEAR-PREVIEW-POLISH.md) 与 [线性故事总纲](../docs/LINEAR-STORY-OUTLINE.md)（全篇剧透）。

阶段 1.6 扩展上述窗口测试，验证独立调查窗口、地图操作、挂饰状态、车票变化及手记只读复查。动态影像另用相同的隔离目录命令运行 `res://tests/dv_investigation.gd`（每次使用新目录）。正式素材可按 [独立调查素材规范](../docs/LINEAR-INVESTIGATION-ASSETS.md) 导入 `content/investigation/`，缺图时仍可使用程序绘制示意图。第二章涨水井的取景、剧情回放和手记共用井口短片，干井与物证对照使用原图。实际手感与 Android 真机仍需人工验收。[短片接入记录](../docs/LINEAR-VIDEO-STORYBOARDS.md)

纸鹤间章：第二章结束后选择「进入间章」，澪持续操控并在东檐民居触发童年回忆。窗口专项新增第二章至间章的存档恢复、正式纸鹤 CG、日期不变及完成检查点验证。葵首次操控留待第三章开发。
