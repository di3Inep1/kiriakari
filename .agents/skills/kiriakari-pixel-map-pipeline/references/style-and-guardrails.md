# Kiriakari Pixel Map Pipeline — Style, Math & Guardrails Reference

## 1. Visual & Projection Standards (`Art Bible` Baseline)

| Dimension | Standard | Notes |
| --- | --- | --- |
| **Projection** | Strict orthographic 3/4 top-down JRPG | `0°` horizontal, `90°` vertical, generous flat top surfaces, zero vanishing points, zero slanted diagonal screens |
| **Tile & Scale** | `TILE = 32` (`1:1` native pixels), `BASE_ZOOM = 1.18` | `TEXTURE_FILTER_NEAREST`; downsample masters via `HighQualityBicubic` + radius-1 unsharp mask (`0.45`) |
| **Actors** | `ACTOR_HEIGHT = 56.0` | Hero `mio-walk-v2.png` (`108×224`, `36×56`/cell), NPCs `sprites.png` (`112×224`, `28×56`/cell, exact `1:2` aspect) |
| **Outlines** | Colored dark outlines (never pure `#000000`) | Stone/iron `#111a26`, walnut/cedar `#241a18`, rain foliage `#0c1d22` |
| **Palette** | Rain-night deep indigo + warm amber focal light | Low-value ambient (`L 20–35%`), warm kerosene amber (`#f2b354` / `#ffe8ab`) on lamps, windows, reflections |
| **Typography** | **Japanese Kanji** in-world / **Simplified Chinese** UI | Signs inside pixel art use Kanji (`霧灯`, `霧灯線`); all `world.json` & `.gd` UI strings MUST use only the 845 glyphs inside `godot/content/KiriakariUI.ttf` |

## 2. Exact `map_view.gd` Y-Sorting & Focus Math

- **Hero & NPC foot anchor** on tile `(tx, ty)`:
  ```gdscript
  feet(cell) = (cell + Vector2(0.5, 0.92)) * 32.0
  # hero.z_index = roundi(anchor.y * 2)
  ```
  - Row `R-1` (walking behind row `R` furniture): `feet.y = (R - 0.08) * 32`
  - Row `R` (beside row `R` furniture): `feet.y = (R + 0.92) * 32`
  - Row `R+1` (walking in front of row `R` furniture): `feet.y = (R + 1.92) * 32`
- **Foreground prop `depth`**: Set `depth` to the furniture's visual ground-contact bottom Y (typically between `(R + 0.92) * 32` and `(R + 1.45) * 32` if furniture drops slightly below row `R` bottom, while staying strictly `< (R + 1.92) * 32`).
  - Result: Hero on row `R-1` (`feet.y < depth`) is cleanly occluded behind the prop; hero on row `R+1` (`feet.y > depth`) walks cleanly in front.
- **Facing-tile indicator (`focus_ring`) contract**:
  - `godot/tests/journey.gd` asserts `game.map.focus_ring.position == MapView.feet(Vector2(rules.front_cell())) - Vector2(0, 3)` and `game.map.focus_ring.visible`.
  - `focus_ring` is a `Node2D` positioned at exact `feet(cell) - Vector2(0, 3)`; its child `32×32` pixel corner-bracket sprite sits at local offset `Vector2(-16.0, -26.44)`, landing on exact tile top-left `(cell.x * 32, cell.y * 32)`.
- **World sparkles (`markers`)**:
  - `mark: "inspect"` / puzzle / NPC -> warm antique-gold 2-frame pixel star + soft warm halo.
  - `mark: "exit"` -> moonlit mist-cyan diamond beacon + threshold chevron + cool halo.
  - `mark: "scenery"` -> no world sparkle (focusable when facing, keeps ambient rooms uncluttered).
  - Always place `focusAt` slightly above bright light sources (e.g., lantern handles) so the sparkle contrasts against darker surroundings.

## 3. Reusable `32×32` Modular Tileset Atlas (`art-src/tilesets/kiriakari-exterior-32.png`)

`384×256` (`12×8` exact `32×32` tiles, border-trimmed & Offset-Quilt seamlessized, ready for `station`, `town`, `shrine`, `tower-trail`, `river`):
- `[0..3, 0..3]` (`0, 0, 128×128`): Seamless `4×4` wet indigo-slate flagstones (`wrapX + wrapY`)
- `[4..7, 0..3]` (`128, 0, 128×128`): Seamless `4×4` rain-night indigo-teal grass & wildflowers (`wrapX + wrapY`)
- `[8..11, 0..1]` (`256, 0, 128×64`): Seamless `4×2` strictly `0°` horizontal railway ballast, timber sleepers & steel rails (`wrapX`)
- `[8..11, 2]` (`256, 64, 128×32`): Seamless `4×1` horizontal stone platform coping + yellow tactile strip (`wrapX`)
- `[8..11, 3]` (`256, 96, 128×32`): Seamless `4×1` horizontal dark-iron picket railing on stone-to-grass border (`wrapX`)
- `[0..2, 4..7]` (`0, 128, 96×128`): Strictly `90°` vertical `3×4` weathered indigo-slate stone staircase (`wrapY`, zero slant!)
- `[3..6, 4..5]` (`96, 128, 128×64`): Seamless `4×2` misty rain-night conifer hillside backdrop (`wrapX`)
- `[3, 6..7]` (`96, 192, 32×64`) & `[4, 6..7]` (`128, 192, 32×64`): Strictly `90°` vertical left & right stone-to-grass platform curbs (`wrapY`)
- `[5..6, 6..7]` (`160, 192, 64×64`): `2×2` rain-rippled stone puddle (feather-stamp onto flagstones)
- `[7..8, 4..5]` (`224, 128, 64×64`): `2×2` rain-beaded blue-violet hydrangea shrub on grass
- `[9..10, 4..5]` (`288, 128, 64×64`): `2×2` mossy rocks & ferns on grass
- `[7..8, 6..7]` (`224, 192, 64×64`): `2×2` rain-rippled grass puddle
- `[9..10, 6..7]` (`288, 192, 64×64`) & `[11, 4..7]` (`352, 128, 32×128`): Seamless cedar/pine forest canopy & vertical forest edge borders

## 3b. Reusable `32×32` Interior Tileset & Transparent Furniture Library

- **Interior Tileset (`art-src/tilesets/kiriakari-interior-32.png`, `384×256` = `12×8` × `32×32`)**:
  - `[0..3, 0..3]`: Seamless `4×4` warm dark-walnut horizontal wood floorboards (`wrapX + wrapY`)
  - `[4..7, 0..1]`: Seamless `4×2` vertical-boarded walnut north wall paneling + crown & baseboard (`wrapX`)
  - `[8..9, 0..1]` & `[10..11, 0..1]`: Two `2×2` rain-night mullioned wooden windows (lantern & hydrangea views)
  - `[4..7, 2..3]`: `4×2` ornate indigo-and-gold floral parlor rug
  - `[8..9, 2..3]`: `2×2` woven entrance doormat + warm wooden threshold step
  - `[10..11, 2..3]`: `2×2` textured dark-walnut wall beams & 90° corner timber caps
  - `[0..3, 4..7]`: Seamless `4×4` aged oak floorboards (`town-workshop` / `archive`)
  - `[4..7, 4..5]`: Seamless `4×2` interior indigo-slate stone floor tiles (`archive` / `tower`)
  - `[4..7, 6..7]`: Seamless `4×2` dark walnut wainscoting; `[8..11, 4..7]`: warm lamplit honey-walnut floorboards
- **Native-Transparent Interior Props Library (`art-src/props/interior/`, 23 sprites)**:
  - Generated natively with `--background transparent` on a grid-allocated `12×8` blueprint (with explicit `(tw×th)` footprints + empty transparent gutter rows, using `interior_tileset_raw.png` as same-source material anchor) and extracted by connected-component islands — zero chroma-key fringe, zero floor bleed, full top silhouettes for Y-sorting (`sideboard-flowers`, `umbrella-stand`, `potted-plant`, `duty-desk`, `lantern-cabinet-full/empty`, `parcel-shelf-full/empty`, plus reusable `tall-bookshelf`, `craft-workbench`, etc.).

## 4. Hard-Won Pitfalls (DO NOT REPEAT)

0. **Hybrid Exterior Rule (Strict Core Grid + Holistic Wilderness + Clean Transitions)**:
   - **Never rely on whole-image AI painting for large exterior roads/stairs/railings** — diffusion models naturally inject subtle 1-point perspective tilt (trapezoid stairs/roads that drift sideways, misaligned gate pillars). Always assemble walkable platforms, roads, staircases, rails, and railings from **modular `32×32` seamless tilesets** (`2–3px` outer border trim + Offset-Quilt seamless blending) with exact integer-tile coordinates!
   - **Conversely, never tile large non-walkable wild scenery** (mountains, cedar forests, sprawling grass slopes, boulders, puddles) from small repeating tiles — generate non-walkable wilderness holistically so nature feels continuous and organic.
   - **Never stamp a raw AI railing straight over a mismatched AI backdrop** (causes ghost posts and double-pickets!) or let railings slice on top of outer tree trunks. Always paint a clean stone coping + mossy retaining wall underneath, tile a pixel-crisp `64px` modular bay with **100% transparent picket gaps** mirror-symmetrical around the gate, tuck outer railing ends **behind** forest trunks/boughs, and blend all material borders with canopy shadows, mossy earth, overhanging grass/hydrangeas, and uniquely flipped puddle stamps.

1. **Never generate 20 furniture sprites separately** on transparent sheets and stamp onto a shell — causes inconsistent eye-level vs top-down perspective and mixed pixel density ("mixels").
2. **Cross-Domain Style Anchor Rule (NEVER pass same-scene-type art as Image 2)** — passing an exterior station concept mockup alongside an exterior station blueprint caused landmarks (ticket gate, lamps, railing, doorway) to drift 1–2 tiles off-grid. Always pair **Interior Blueprint + Exterior Style Anchor** OR **Exterior Blueprint + Interior Style Anchor** (e.g., `office_v5_strict_clean.png`, which already contains wet blue flagstones, rain, hydrangeas, cedar wood, lamps, clock, and Kanji with zero competing exterior layout!). Reject any generation with `> 0.25 tile` landmark drift instead of shifting `world.json` to chase drifted art.
3. **Never skip blueprint insets** — without `6px` inset margins at `96px/tile`, rendered bevels/outlines bleed 8–12px into adjacent 1-tile aisles.
4. **Protect script-preloaded PNGs during asset pruning** — `godot/scripts/puzzle_panel.gd` preloads `res://content/interior-native-32-192-576.png` directly in script (not in `world.json`). Always scan both `world.json` and `godot/scripts/*.gd`.
5. **GDScript 4.7 strict type inference** — never use `:=` when assigning from an untyped variable (e.g., `var cam: Vector2 = game.map.camera.position`) or calling Variant-returning `abs()` (use `absi()` / `absf()`).
6. **Windows PowerShell & C# gotchas**:
   - PowerShell 7 (.NET 10) `Add-Type` can fail on `System.Private.Windows.GdiPlus`; invoke `powershell.exe -NoProfile` (Windows PowerShell 5.1) with `Get-Content ... -Raw -Encoding UTF8` and C# 5 compatible syntax (avoid C# 7 tuple literals).
   - Never run local Windows `Godot_v4.7.2*.exe` (fails with `0xC0000142`); rely on GitHub Actions `Godot checks` (`ubuntu-latest`).
   - Download GitHub Actions artifacts with Node.js `fetch()` instead of Windows `curl.exe` / `Invoke-WebRequest` to avoid SChannel `CRYPT_E_REVOCATION_OFFLINE` and redirect-header errors.
7. **Image-gen fallback**: If the built-in `image-generator` subagent hits HTTP `429 RESOURCE_EXHAUSTED`, switch immediately to the `fallback-image-gen` skill (`C:/Users/Administrator/.gemini/config/skills/fallback-image-gen/scripts/generate_image.mjs`, `APIKEY.FUN` / `gpt-image-2.6-flare`).
