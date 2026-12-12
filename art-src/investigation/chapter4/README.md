# 第四章调查物证

两张 ImageGen 母版。旧校工单采用顶视构图、蓝色复写底纸与跨纸朱印。总控台采用雨夜台灯光、两盒白圈和蓝圈磁带、鹅颈话筒与监听耳机。桌上的器材位置用于游戏内直接点选。

## 广播台母版与交互区域

当前 `broadcast-desk-master.png` 由内置 `image_gen.imagegen` 编辑生成，生成 ID 为 `call_l6zG7PeHQDpsk1G5PzvVlWn3`。编辑输入依次为旧调查图 `broadcast-desk-before-cabinet.png` 与已采用的广播室柜式控制台 CG。旧图保留为准确输入，新母版统一双表头、右侧卡座、两扇小窗以及左灯右话筒的位置，尺寸为 1536×1024。[完整提示词](broadcast-desk-prompt.txt) · [第二张参考图](../../chapter-polish/broadcast-cabinet-master.png)

调查界面把图像等比缩放并居中。以下 UV 矩形按原图左上角为原点，依次记录 `x, y, width, height`，鼠标与触屏共用同一组区域。[交互实现](../../../godot/scripts/linear_school_inquiry.gd)

| 器材 | UV 矩形 | 选择结果 |
| --- | --- | --- |
| 上方白圈磁带 | `(0.10, 0.43, 0.17, 0.14)` | 输入设为白圈带 |
| 下方蓝圈磁带 | `(0.10, 0.58, 0.17, 0.15)` | 输入设为蓝圈带 |
| 右侧话筒 | `(0.69, 0.15, 0.22, 0.33)` | 输入设为台式话筒 |
| 右下监听耳机 | `(0.70, 0.62, 0.28, 0.37)` | 输出设为监听耳机 |
| 表头右侧输出拨杆 | `(0.62, 0.38, 0.05, 0.10)` | 输出设为走廊喇叭 |

输出拨杆中心约为 `(0.642, 0.43)`。本次将其热点从 `(0.65, 0.35, 0.05, 0.12)` 移到新位置，话筒热点高度从 `0.45` 收至 `0.33`，让右侧卡座的带轮中心保持独立。回归分别以鼠标和触屏点击五个器材，并检查点击卡座中心 `(0.76, 0.51)` 时信号选择保持原值。[第四章回归测试](../../../godot/tests/linear_school.gd)

## 运行资源与重建

安装 Pillow，并准备上游 Noto Sans SC 可变字体。`bake.py` 向工单加排乙三号、十二日试音和走廊双音记录，输出 `school-docket.webp`、`school-docket-joined.webp` 与 `school-audio-desk.webp` 到 `godot/content/investigation/`。广播台按最大 1280×960 等比缩放为 1280×853，WebP 使用 `quality=89, method=6`。书库初见只显示带缺口的底联，门外复核时显示完整桌面与散落纸角。工单正文在游戏中另有可读抄录。

`cut.py` 用当前广播台母版、`art-src/cg/cg-soma-deduction-raw.png` 与 `art-src/cg/cg-corridor-speaker-raw.png` 剪出六秒走廊短片 `school-door-echo.ogv`。依赖带 libtheora 的 FFmpeg，可用 `imageio-ffmpeg` 提供可执行文件。视频为 768×432、24 fps、144 帧，编码使用 Theora、`q:v=7`、`yuv420p`。声音和字幕由 Godot 同步，随当前音效设置播放。

第一镜覆盖 `0 ≤ t < 1.9` 秒。裁切宽度由旧版 `0.75 - 0.035 × t` 改为 `0.52 - 0.025 × t`，中心由 `(0.49, 0.60)` 改为 `(0.72, 0.50)`，以右侧卡座的静止带轮为焦点。宽度按母版宽度计算，中心为原图 UV，高度按 16∶9 计算。第一镜配“带轮已经停住。”字幕，1.9 秒切至封门，3.65 秒切至喇叭并触发双音。实窗 `--school-film` 回归覆盖这三个节点、播放结束等待、跳过释放与静稳模式。[短片加工脚本](cut.py)

从仓库根目录执行以下重建命令，字体路径替换为本机上游字体。

```sh
python art-src/investigation/chapter4/bake.py path/to/NotoSansSC-variable.ttf
python art-src/investigation/chapter4/cut.py
pwsh godot/tools/godot.ps1 import
node godot/tools/verify-content.cjs
```

两张工单沿用原母版与排版参数。本次重建已核对其输出逐字节一致。后续更改广播台布局时，同步核对调查热点、短片第一镜和广播室遗物 CG。
