# 第四章调查物证

两张 ImageGen 母版。旧校工单采用顶视构图、蓝色复写底纸与跨纸朱印；总控台采用月夜书桌灯光、两盒白圈和蓝圈磁带、鹅颈话筒与监听耳机。桌上的器材位置用于游戏内直接点选。

运行 `python cut.py` 用总控台、原版苍真与纱夜的正式绘画母版剪出六秒走廊短片。依赖 Pillow 及带 libtheora 的 FFmpeg，可用 imageio-ffmpeg 提供可执行文件。视频采用 768×432、24 帧，声音和字幕由 Godot 同步，随当前音效设置播放。

用 Pillow 运行 `python bake.py 路径/NotoSansSC-variable.ttf`，向工单加排乙三号、十二日试音和走廊双音记录，再输出三张 WebP 到 `godot/content/investigation/`。书库初见只显示带缺口的底联，门外复核时显示完整桌面与散落纸角。工单正文在游戏中另有可读抄录。
