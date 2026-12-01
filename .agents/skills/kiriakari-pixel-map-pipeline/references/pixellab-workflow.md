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
| Character, `ACTOR_HEIGHT = 56` | `64×64` (`create_character_pro_flash`, 8 dirs) | ~30×59 |
| 1×1 prop | `48×48` / `64×64` | ~32 px |
| 2×1 / 2×2 furniture | `96×64` / `96×96` | ~56–62 px wide |
| 3×1 bench | `128×64` | ~90 px wide |
| Dialogue portrait | `128×128` | packed 2×2 into `portraits.png` (256×256) |
| Building facade | `256×160`, prompt "strictly front-facing 0°/90°, no isometric" | |

- Always `TightCrop` downloads, then place with `makeProp(id, art, variant, centerX, bottomY, depth)` (bottom-center anchor).
- Stateful pairs (`lantern-cabinet` / `-empty`, `parcel-shelf`, chest, gate): generate the second state with
  `create_object_state` from the first so pixels stay locked; normalise both to the same canvas (`SavePairNormalized`).
- Avoid the word "action" in UI orb prompts (PixelLab draws crossed swords).
- Kanji on signs: repaint with `KiriakariUI.ttf` + `SingleBitPerPixelGridFit` (only glyphs inside the 845-glyph font).
- Check every prop for baked white/near-white floor strips under legs and strip them (see south-bench fix).

## 3. Tiles
- Exterior terrain: `create_topdown_tileset` (Wang, 32 px) per pair (`grass↔stone`, `grass↔ballast`, `grass↔forest`).
  `get_topdown_tileset` returns a 4×4 sheet + JSON with `corners.NW/NE/SW/SE = lower|upper`.
  Autotile by building a `(W+1)×(H+1)` corner grid and mapping mask `NW*8+NE*4+SW*2+SE` → atlas cell.
- Structural 0°/90° pieces (rails, curb, stairs, puddles): `create_tiles_pro` 32 px, packed into the atlas' free 4×4 block.
- Interiors: `create_building_kit` (wood interior, 32 px) → floor / wall paneling / windows; border beams are cut from wall pieces.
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
