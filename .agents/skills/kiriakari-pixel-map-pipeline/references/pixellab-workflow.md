# Mode P — PixelLab MCP + Godot 4.7 Native TileMapLayer / StyleBoxTexture

Reference implementation: Chapter 1 `station` (32×22) + `station-office` (14×11), characters, portraits and HUD.

## 1. Setup
- MCP server `pixellab` → `https://api.pixellab.ai/mcp` (Bearer token in `~/.gemini/config/mcp_config.json` only).
- Tier 2 = max **10 concurrent jobs**; each `*_pro_flash` object consumes 2 slots. Queue ≤ 6 in flight and
  drain with `wait_for_jobs(min_finished=2, timeout_seconds=55)`.
- Raw downloads live in `art-src/pixellab/<zone>/` (curated, small). Never commit tokens.

## 2. Sizing rules (PixelLab leaves ~30–35 % transparent margin inside the canvas)
| Target in game (32 px tiles) | Generate at | Typical opaque result |
|---|---|---|
| Character, `ACTOR_HEIGHT = 56` | `64×64` (`create_character_pro_flash`, 8 dirs) | ~30×58 |
| Hero 8-frame walk (`mio-walk-v2.png`) | `animate_character(mode="pixminimax", keep_first_frame=true, frame_count=8, direction_prompts=...)` | `84×84` canvas, 100% scale-locked ~58 px tall! Crop ALL 36 frames with one shared fixed box (`36×60`) → `9×4` sheet (`324×240`) |
| Towering forest trees | `112×160` / `128×144` / `128×136` / `120×148` with `48×48` `style_image` foliage swatch | ~85–105 × 115–135 px |
| Shrubs, ferns, reeds, boulders | `64×48` / `80×56` / `80×64` with `48×48` `style_image` swatch (`style_image` must fit inside canvas!) | ~48–68 px |
| 1×1 prop | `48×48` / `64×64` | ~32 px |
| 2×1 / 2×2 furniture | `96×64` / `96×96` | ~56–62 px wide |
| 3×1 bench | `128×64` | ~90 px wide |
| Dialogue portrait | `128×128` | packed 2×2 into `portraits.png` (256×256) |
| Building facade | `256×160`, prompt "strictly front-facing 0°/90°, no isometric" | |

- **Hero walk scale trap**: `template` and `skeleton-v3` on a `64×64` character normalize height to ~60 % (~39 px), causing mixel distortion if upscaled to 56 px. Always use `mode="pixminimax"` with `keep_first_frame=true` + per-direction `direction_prompts` (4 gen total for 4 dirs), then crop all `4×9` frames with ONE shared union crop box so vertical walk bob is preserved with zero scaling (`hero.scale = 1.0`). Drive in `MapView` with continuous multi-tile `walk_phase` (`4 frames/tile` = 2 tiles per 8-frame left+right stride, 50 ms stop grace).
- Always `TightCrop` static props, then place with `makeProp(id, art, variant, centerX, bottomY, depth)` (bottom-center anchor).
- Stateful pairs (`lantern-cabinet` / `-empty`, `parcel-shelf`, chest, gate): generate the second state with
  `create_object_state` from the first so pixels stay locked; normalise both to the same canvas (`SavePairNormalized`).
- Avoid the word "action" in UI orb prompts (PixelLab draws crossed swords); forbid "lanterns, glowing dots, fireflies, orange lights" in forest/rock prompts so trees & boulders never clone stray orange specks.
- Kanji on signs: repaint with `KiriakariUI.ttf` + `SingleBitPerPixelGridFit` (only glyphs inside the 845-glyph font).
- Check every prop for baked white/near-white floor strips under legs and strip them (see south-bench fix).

## 3. Tiles
- Exterior terrain: generate ONE anchor `create_topdown_tileset(mode="pro", tile_size=32, view="low top-down", boundary_amplitude=0.2)` (e.g. `grass↔forest`), then **chain every other terrain tileset** (`grass↔stone` with `transition_size=0.25` mossy retaining ledge, `grass↔ballast`, `grass↔dirt`) using the exact same `lower_base_tile_id` so all terrains blend pixel-for-pixel BOTH in Godot AND automatically attach together in PixelLab Web Map Workshop!
- Retaining walls & botanical ground-scatter details: `create_tiles_pro` (`outline_mode="segmentation"`, `tile_view="top-down"`, 32 px). Keep retaining-wall masonry opaque (`row 14`), and Bayer-feather grass/forest ground-scatter overlays onto transparent (excluding walkable stairs!) so wild ground never looks copy-pasted.
- Structural 0°/90° pieces (rails, curb, stairs, alpha-masked puddles): `create_tiles_pro` 32 px, packed into `pl-station-tileset.png` (`384×256` = `12×8`).
- Interiors: `create_building_kit` (wood interior, 32 px) → floor (horizontal-flip + row-shift `[1,0]` at identical brightness so floors never checkerboard) / wall paneling / windows; flush 14×14 mitered corner posts.
- Avoid noisy "wet/glitch" tile variants on long runs (stair center uses one uniform tread tile).

## 4. world.json contract
```jsonc
"tilemap": {
  "tile_size": 32,
  "sources": [{ "id": 0, "atlas": "pl-station-tileset" }],   // content/<atlas>.png
  "layers": [{ "name": "Terrain", "z": -6, "cells": [[x, y, sourceId, atlasX, atlasY], ...] }]
}
```
- `MapView.build_tilemap_layers()` creates `TileLayer_<name>` `TileMapLayer` nodes (`TEXTURE_FILTER_NEAREST`).
- `verify-content.cjs` validates sources/layers and counts atlases as referenced; `journey.gd` asserts ≥ 3 `TileLayer_*`.

## 5. UI
- PixelLab UI kit → `content/pl-ui-*.png`; `hud.gd` uses `tex_skin()` (`StyleBoxTexture` 9-slice, margin 8–22) and
  `orb_skin()` for round medallions; `joystick.gd` draws `pl-ui-stick-base/knob`. Everything `TEXTURE_FILTER_NEAREST`.

## 6. Scripts (`scripts/pixellab/`)
1. `run-builder.ps1` (Windows PowerShell 5, needs System.Drawing) → compiles `PixelLabChapter1Builder.cs`, writes `content/pl-*.png` atlases + props.
2. `node wire-pixellab-world.cjs` → writes `maps[...].tilemap/scenery/props` into `world.json`.
3. `RenderPixelLabVerification.ps1 -OutDir <dir>` → 5 composites (office / station × idle+states, HUD dialogue). `read_file` every one before committing.
4. `node ../wire-and-verify.cjs --gen-imports --prune-prefix <old-prefix>` → 0 warnings, 845 glyphs, 132/132 BFS; `npm test` in `godot/`.
