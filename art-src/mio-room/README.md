# 澪的房间

教室和始发站之间的独居卧室占 10×7 格。单人床和书桌沿后墙摆放，玩家从床边的过道回到房门。每格使用 64×64 纹理，在游戏内占 32×32。下表中的运行图位于 `godot/content/`。

| 制作源 | 运行图和用途 |
| --- | --- |
| `layout.json`、`room-prompt.txt`、`room-master.png` | `mio-room-64.png` 是卧室底图。练习册上的蓝花和枕边的布兔各有一个可选调查点。 |
| `props-master.png` | 透明母版分别导出 `mio-room-phone.png` 和 `mio-room-satchel.png`，读完短信、背好书包后各自收起。 |
| `cord-prompt.txt`、`cord-master.png` | `mio-room-cord.png` 是 1280×720 的侧脸闪回。母版本身隐去五官，游戏再按脸的位置叠加移动色块。启用减少动态效果时，色块固定。 |

在仓库根目录运行 `py -3.14 art-src/mio-room/bake.py` 可用 Pillow 重建这四张图。更换巫女构图时，要让材质中的椭圆跟随新脸部位置。[房间脚本](../../godot/scripts/mio_room.gd) · [闪回材质](../../godot/scripts/mio_memory.gdshader)

初版单间的母版、布局和最初的巫女背影保存在[旧稿目录](archive/)。
