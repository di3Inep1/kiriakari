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

## 3. Hard-Won Pitfalls (DO NOT REPEAT)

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
