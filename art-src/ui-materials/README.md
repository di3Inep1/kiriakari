# 雾灯町界面材质

对话区、探索底栏、地点侧栏和手记共用墨青和纸。宽屏对白沿材质中下部取景，窄侧栏取右侧山影，两者都按原比例裁切。烟铜用于可用的调查、继续及已选年代。正文、边线、控件状态与焦点由 Godot 绘制。

在仓库根目录使用安装了 Pillow 的 Python 运行 `python art-src/ui-materials/bake.py`，可从内置 ImageGen 母版等比导出运行材质。

| 材质 | 母版 | Godot 运行版 |
| --- | --- | --- |
| 墨青和纸 | [原图](ink-washi-master.png) | [ui-ink-washi.webp](../../godot/content/ui-ink-washi.webp) |
| 烟铜 | [原图](smoked-bronze-master.png) | [ui-smoked-bronze.webp](../../godot/content/ui-smoked-bronze.webp) |

## 墨青和纸生成提示词

Use case: stylized-concept. Generate ONE production background material painting for the in-game reading interface of Kiriakari, a quiet Japanese railway and shrine mystery RPG. A pristine modern Japanese stationery surface, fine matte indigo-teal urushi lacquer over softly fibrous washi. Wide landscape 2:1 full bleed, flat front-on of the material itself, edge to edge, opaque. From the left through the central 70 percent the material is a beautifully restrained uninterrupted field of dark bottle green/charcoal (#142a29, #192e2d), fine organic dry sumi/paper grain perceptible close up, satin rather than glossy. At the far right, nested broad translucent bands of ink wash sweep low and horizontally, like a distant ridge reflected in mist; a single short nearly buried champagne mica vein on one ridge catches subdued lantern light. Shapes of unequal widths and irregular soft edges. Keep all ornament low-contrast and concentrated on the last 30 percent so ivory Chinese text placed later can read anywhere; even in the highlights this is a dark material. Contemporary Japanese editorial art direction, tactile and spare. Consistent fine detail across both axes. This is a texture sheet, not a UI mockup: no panel outlines, no sculpted bezel, lettering, numbers, logos, icons, symbols, people, objects, gold flakes scattered across the field, frame, border, drop shadows, vignette, tabletop or perspective. Finish to the edges, no transparency.

## 烟铜生成提示词

Use case: product-mockup. A production UI material swatch for the active keys in a minimalist Japanese railway mystery game. One single uninterrupted landscape 3:2 field, a precise flat-on macro of dark patinated bronze (shakudo), satin-finished by hand. Deep warm smoked umber #463d32 across the field with a gently warmer upper lip of reflected lantern light and very fine horizontal brushed striations. Tiny tonal variations, a restrained champagne-bronze hairline glint near the top, otherwise uniformly dark, tactile matte, sophisticated watchmaking finish. White lettering will be overlaid later even in the lightest area. Fill the entire canvas with this material. No lettering, numbers, pictograms, brushed radial starburst, corner motifs, plate edges, borders, screws, rim, bevel, glowing dots, mockup, button silhouette, shadow, additional objects or surrounding backdrop. Opaque.
