# 生活化室内新增家具素材

均由内置 image_gen 生成，原图透明通道保留。

这些是**构建期源图**：文件已从 `assets/` 移到 `art-src/`（导入脚本读取，发布包不再分发原图）。本文及其它美术文档中写作 `assets/<源图>.png` 的路径，都按 `art-src/<源图>.png` 理解；导入产物仍在 `assets/interior-native-32.png`、`assets/interior-native-48.png`。

## interior-furnishings.png（4 列 × 3 行）

```
Use case: stylized-concept. Asset type: a professional transparent furniture sprite atlas for existing Japanese 2D top-down pixel RPG interiors. Reference image is a STYLE and palette reference, not an edit target. EXACT 4 columns by 3 rows, 12 equal cells. One complete isolated usable furniture sprite per cell. Foot/base of every sprite near bottom 94% of its cell. Genuine transparent alpha background; no floor tiles, no backdrop, no labels, no text, no border grid. Dark muted walnut, aged ivory paper, restrained moss-grey, antique brass, same hand-painted crisp pixel clusters as reference. Orthographic front/top-down 3/4 RPG view, NOT diamond isometric. NO people.
Row1 left to right:
0 a long low wooden railway ticket counter with a raised customer ledge, small brass service bell and a tidy pile of blank tickets, built-in drawers facing front;
1 a sturdy three-seat wooden indoor waiting bench with a backrest and simple armrests, plain empty seat, absolutely NO photograph;
2 a tall narrow postal/ticket sorting cabinet with many cubbyholes holding rolled blank tickets and folded envelopes;
3 a modest group of two old traveller suitcases and a cloth travel bundle, believable lived-in luggage, not treasure chests.
Row2 left to right:
4 a tall artisan supply shelf stocked with neatly rolled washi paper, bundles of thin bamboo strips, a couple of thread spools and a jar, keep a coherent workroom shelf;
5 a wooden horizontal drying rack with THREE small finished ivory paper lanterns hanging from hooks, all unlit, complete rack with two support legs;
6 ONE low round wooden craft stool with a worn cushion, no other items;
7 ONE small indoor oil wall sconce attached to a narrow vertical wooden/brass backing plate, tiny warm amber flame behind simple glass, compact indoor scale, no lamp post, no stone pedestal, no garden roof, no external glow or shadow.
Row3 left to right:
8 a low storage basket of bundled bamboo strips and two tied paper rolls, tidy materials rather than random clutter;
9 a low traditional writing/tea table with an OPEN blank pattern notebook, small ceramic tea cup and folded cloth, suitable for receiving a customer in a lantern shop;
10 a compact wooden lamp-tending bench with a small metal oil can, spare cotton wicks, an extinguished match tray and a folded cleaning cloth, no rice paste bowl, no large lantern;
11 a modest folding wooden/bamboo privacy screen with three plain narrow ivory paper panels, complete floor-standing screen with small feet.
Keep furniture structurally believable with legs and attached objects, no floating separate items. Maintain consistent proportions across cells, all silhouettes fully inside their cells. Pixel-art production assets, calm readable detail, no glossy 3D, no readable writing or numbers.
```

## compact-furniture.png（4 列 × 2 行）

```
Use case: stylized-concept. Asset type: exactly 4 columns by 2 rows of transparent pixel-art furniture sprites for compact 2D Japanese RPG rooms. Reference image is style/palette reference only. Match muted walnut, aged cream paper, dark outlines, orthographic overhead 3/4 perspective, crisp pixel clusters. All 8 equal-sized cells have genuine transparent alpha around each furniture item; feet near bottom 94% of each cell. No ground, no floor tile, no labels, no letters, no UI border grid, no people.
Row1 left to right:
0 a three-seat wooden waiting bench FACING WEST (left): its LONG AXIS runs VERTICALLY up/down in the sprite; high narrow backrest along RIGHT side, open seat along LEFT side. Clear top view of seat and armrests. Draw a genuinely side-oriented bench, not a rotated front-view bitmap.
1 a matching bench FACING EAST (right): long axis VERTICAL, backrest on LEFT, seat opens RIGHT.
2 a small SQUARE low lantern-making worktable, four equal sides on its visible square top plane, with one partly torn paper lantern frame, a short red cord, a few bamboo ribs. Compact square footprint, not a long rectangular display table.
3 the EXACT SAME square worktable as previous cell with the paper lantern now REPAIRED and intact ivory paper, same perspective, palette, geometry and scale; all other objects unchanged.
Row2 left to right:
4 a compact SQUARE low wet-work table with one rice paste bowl, a brush and a small clay water jug arranged diagonally across the square top. Small practical one-person workspace.
5 a compact SQUARE low tea/notes table with an open blank notebook, a small cup and folded cloth; visibly square top with equal-length sides in world space, not a long rectangular desk.
6 a narrow artisan paper shelf FACING WEST: RIGHT side is its tall closed back against a wall, shelves and rolled paper open toward LEFT, long axis runs VERTICALLY in the sprite. True side-view top-down 3/4 form, not a flipped front cabinet.
7 one coherent modest L-shaped wooden railway service counter, short return on its RIGHT end going away from the viewer; small brass bell and stack of blank tickets on top, drawers in front, small station scale.
Perspective and scale consistent across sheet. Square tables use a near-overhead view so their compact plan is apparent. Benches and shelf must clearly read as SIDE-ORIENTED with vertical long axes, not another row of front-facing furniture. No text, no stone lamps, no scenery, no floors, no cast shadow blobs.
```
