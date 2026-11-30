# 书库布局 v4：取消柱梁、分区与成排阅览座位

2026-11-17。本版取代 LIBRARY-ARCHITECTURE-V3.md 的柱梁方案。

书库保持20×18格，以入口朝北为方向：西侧六个书架组成两排藏书区；入口左手边两组登记桌椅与档案抽屉组成登记区；东侧两列三排、共六组完整桌椅组成阅览区。四组桌面为空；第一排左桌放值日手记，最后一排左桌放录音机。北侧为记录柜，中央四格宽通道连通入口与北墙索引，阅览桌排间各留一格通道，南侧留完整通行空间。

立柱、梁架和柱脚碰撞已撤下；运行时不再加载墙架原生图像，柱子不再进入家具图集。旧原图保留为历史素材。

八个桌位全部为2×2格桌椅组合件：阅览区六组、登记区两组。登记桌的信封与登记簿、普通空桌采用内置 image-gen 按既有组合件编辑，保持木色、尺寸、视角和椅背遮挡。两张新增原图位于 art-src/archive-registration-sets-v4.png、art-src/archive-empty-reading-set-v4.png。等比导入32/48像素网格版本，不对游戏中的桌椅做非等比拉伸。

调查锚点直接来自家具放置位置；有线索的桌位只允许调查桌面一排，椅子格不触发桌上物品。空桌不添加闪光或误导性的调查提示。索引、值日手记与攻略方向均同步更新。

验证：44项规则与移动检查、书库调查解谜/回忆CG/刷新续玩/手机画面专项通过；全部可走地面连通，所有调查点可达。实景预览：preview-archive-overview.png、preview-archive-refined-mobile.png。

## 最终提示词

### 登记桌椅

Use case: precise-object-edit. Edit the reference transparent sprite sheet, preserve its TWO equally sized side by side integrated desk-and-chair assemblies exactly: wood palette, camera angle, silhouette, dimensions, joinery, chair back position, tabletop height, legs, transparency, all unchanged. Change ONLY the small tabletop props: LEFT assembly replace notebook/pencil with one small cream envelope with red wax seal and one small thin closed ledger beside it; RIGHT assembly replace cassette recorder and cassette with a small open register notebook and a short pencil. Objects take at most 20% of table width each, human scale, not giant books. Both desks still have their chair visibly tucked behind tabletop as a single assembled sprite. Keep same crisp detailed RPG pixel-art style, orthographic oblique front view, dark warm wood. No extra furniture, text, labels, background or cast shadows. Keep both full assemblies separately isolated within original two equally sized slots; genuine transparent alpha background.

### 空阅览桌椅

Use case: precise-object-edit. Reference is an existing production RPG sprite atlas with TWO desk-chair assemblies side by side. Make a SINGLE EMPTY reading-desk-and-chair assembly matching the LEFT reference assembly EXACTLY: same orthographic elevated frontal camera, compact low walnut desk, straight horizontal front, slim legs, two-slat chair tucked behind desk and naturally occluded by tabletop. Remove ALL items from tabletop. ONE complete integrated desk-chair sprite centered on genuinely transparent background. No notebook, pencil, books, recorder or decorative objects anywhere. Preserve the reference wood color, restrained grain, outlines, proportions and joinery, and same chair-height relative to desk. Intended2x2 gamegrid footprint; visible96px width and about82px totalheight after import; protagonist40px tall. Keep plenty of clear alpha padding, the whole chair and all legs visible as appropriate, no cast shadow outside silhouette, no floor. Crisp pixel-art clusters, no blur. Do not enlarge tabletop or change viewpoint. This will be repeated in two columns and three rows of an old school library, so keep restrained and functional. No text or labels.

