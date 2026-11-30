# 书库服务区 v5

2026-11-17。在两列三排阅览座位基础上增加实际使用细节。

- 书架间停放还书推车，占地1×1；导入时等比缩至网格的80%，使推车保持腰部高度。高书架前放取书梯，占地1×1、视觉高度2格。
- 入口左侧更换为整体绘制的 U 形长柜台，占地包围框6×3格，实际碰撞只占两侧与南侧前缘。北侧开口连接工作区，座椅位于内部，档案抽屉在后方。
- 左端信封对应寄信登记，右端登记簿对应借灯簿，两个调查区域及光点各自独立；索引、手记、线索地点和攻略同步更新。
- 六组阅览桌（其中四组空桌）、主通道及无立柱方案保留。

内置 image-gen 生成两份最终透明原图：`art-src/archive-reception-v5.png`、`art-src/archive-library-tools-v5.png`。前台整体绘制，避免模块接头和高度差；运行时使用原生288×144/192×96图集矩形，导入等比缩放，不拉伸。图集允许宽图占用相邻单元，检查所有矩形不重叠。

验证：45项规则/移动测试；前台内部可达、侧面不可穿过、左右调查不串位；完整书库浏览器调查解谜、CG回看、存档续玩及手机显示通过。

## 完整生成提示词

### 前台

Use case: stylized-concept. ONE complete continuous U-shaped low library reception counter sprite for a classic2D Japanese RPG. Transparent background. Reference supplies dark walnut material and orthographic elevated frontal camera ONLY. Draw as ONE unified connected piece with NO seams between modular sections. Whole footprint SIX tiles wide by THREE tiles deep (288x144px intended game sprite). Long horizontal front counter along SOUTH edge, with two short returns extending NORTH from its left and right ends. Large open staff space visible in center, open entrance across NORTH side: the silhouette must clearly be a shallow U, open at top, long base at bottom. Interior floor space is TRANSPARENT, not filled with wood or shadow. Counter-top thickness and cabinet height uniform around corners. Whole silhouette width:height roughly2:1. South front occupies lowest one third of sprite height, left/right returns occupy outer1tile widths and extend2tiles upward; inside four-tile-wide gap transparent. Low cabinets, waist high, simple paneled fronts, subtle drawer handles facing inner staff space. Small sealed envelope and tiny brass bell on LEFT HALF of south countertop; one SMALL open borrowing ledger and short pencil on RIGHT HALF. These props at most12percent of total front width. No chairs inside, no person, no computer, no pedestal, no giant book. Classic orthographic elevated frontal RPG view, horizontal world edges horizontal, depth edges straight vertically; NOT isometric, no dramatic diagonals. Restrained aged dark walnut palette with subtle upper-left edge light matching reference desks, crisp detailed pixel clusters, not glossy. Draw complete silhouette with modest transparent margins, no scene, floor tile, background, labels, text or castshadow outside. A working library service counter, not an altar.

### 推车与梯子

Use case: stylized-concept. Transparent production sprite atlas for classic2D Japanese school-library RPG. TWO equal square slots side by side. Reference only for dark walnut palette, crisp pixel clusters, subtle outline and elevated orthographic frontal camera. LEFT: compact antique librarian book-return trolley, two low shelves with a FEW small worn books and a tiny tied stack, four clearly visible small caster wheels and a modest push handle on its right side, side edge slightly visible but world horizontal edges remain horizontal, approximately waist high to a40px RPG person, intended sprite38x38px at48px grid, footprint1x1. RIGHT: slim wooden library step ladder, six narrow visible rungs, two straight rails, modest stable supports, oriented facing viewer with top receding upward, a slight lean appropriate to reaching a tall shelf; intended sprite40x90px, footprint1x1, height2tiles, not giant roof ladder, no wheels, no handrails or attached bookshelf. Feet on common baseline, complete distinct silhouettes in their own slots. Restrained antique walnut with small dull brass fixings, upper-left light, same camera as reference desks, not overhead or isometric, crisp detailed pixel art without glossy highlights or blur. Genuine transparent background, no castshadow outside silhouette, no text, labels, characters, floor or scene. Books on trolley SMALL, wheel diameter at most6percent of trolley width.

