---
name: kiriakari-pixel-map-pipeline
description: >-
  End-to-end strict tile-grid 32-bit JRPG pixel-art map refurbishment and production pipeline
  for Kiriakari (Godot 4.7). Use this skill whenever creating, redesigning, or refurbishing any
  top-down 2D pixel-art interior or exterior scene, generating grid-locked map master artwork,
  building pixel-locked stateful pickup/mechanism overlays and Y-sorting foreground layers,
  wiring solids/objects/lights/imports into godot/content/world.json, or shipping verified APK builds.
---

# Kiriakari Strict-Grid 32-bit Pixel Map Pipeline

This skill encodes the proven **Blueprint-First Strict-Grid Master Pipeline** that eliminates mixels, mixed perspectives, and half-tile drift on 32px-tile JRPG maps. Follow the 7 phases strictly in order; never skip a visual quality gate.

> Deep art specs, color palettes, Y-sort formulas, and hard-won pitfalls are documented in
> [references/style-and-guardrails.md](./references/style-and-guardrails.md). Read it before starting a new zone.

---

## Phase 1: Design Exact `W×H` Tile Grid & Walkways Upfront

Never ask an image generator to invent a room layout freehand. Design the exact integer tile grid, collision solids, interactive object cells, and open walkways **first**.

1. Inspect the target zone in `godot/content/world.json` (`maps.<zone>` and `story.zones.<zone>`) and `godot/tests/journey.gd` to list every required quest object, stateful `clearFlag`/`solved` prop, exit doorway, NPC, and regression assertion.
2. Author a JSON blueprint spec (`<zone>-blueprint.json`) defining `width`, `height`, `tilePx: 96`, `wallCaps` (sleek half-tile dark-wood caps strictly inside outer border tiles), `floorRect`, `northWallRect`, and every fixture/furniture box on exact integer `(tx, ty, tw, th)` coordinates.
   - **Critical Inset Rule**: Inset freestanding furniture boxes by `padX: 6, padY: 6` (at `96px/tile` = `2px` at `32px/tile`) so rendered outlines/bevels stay **100% inside their integer tile lines** and 1-tile aisles remain wide open natively with zero post-patching.
   - **Doorway Alignment**: Match `spawn` and exit `cells` so stepping into the doorway transitions naturally, and keep `spawn` unobstructed.
3. Render the blueprint PNG using [scripts/render-grid-blueprint.ps1](./scripts/render-grid-blueprint.ps1):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".agents/skills/kiriakari-pixel-map-pipeline/scripts/render-grid-blueprint.ps1" -SpecPath "<spec.json>" -OutPath "<blueprint.png>"
   ```
4. Visually inspect `<blueprint.png>` via `read_file` to verify every 1-tile walkway, doorway, and furniture footprint before generating art.

---

## Phase 2: Generate Unified Grid-Locked Master Artwork

Generate the entire map/room as **ONE unified 32-bit orthographic 3/4 artwork** — never stitch 20 separately generated furniture sprites onto a shell (which causes mixels and mixed eye-level vs top-down perspectives).

1. Write a strict spatial-lock prompt file referencing:
   - **IMAGE 1** = `<blueprint.png>` (strict pixel-for-pixel spatial lock: obey every colored box, remove ALL cyan grid lines, box borders, and English labels, draw ZERO characters/people, keep every open floor tile clean, use **Japanese Kanji** for in-world signage such as `霧灯線` / `霧灯`).
   - **IMAGE 2** = Cross-domain style/palette anchor ONLY (e.g., when generating an **interior** blueprint, pass an approved **exterior** master; when generating an **exterior** blueprint, pass an approved **interior** master such as `office_v5_strict_clean.png`!).
   - **NEVER pass an image of the same scene type with a different layout as IMAGE 2** (not even an approved concept mockup of the same exterior/interior!), or the model will pull landmarks 1–2 tiles off your blueprint grid!
   - **HARD QUANTITATIVE GATE**: Every major landmark (walls, doorways, railings, gates, benches, lamps, signs, toolboxes) MUST stay within `≤ 0.25 tile` of its blueprint rectangle. Never "adapt world.json to chase drifted art" — fix the reference/blueprint and regenerate until the art obeys the blueprint!
2. Generate the clean master (`--size auto --quality high`). Use the built-in `image-generator` subagent, or fall back seamlessly to the `fallback-image-gen` skill (`APIKEY.FUN` / `gpt-image-2.6-flare` via `/v1/images/edits`) if the built-in image quota returns HTTP `429 RESOURCE_EXHAUSTED`.
3. Immediately overlay the exact `W×H` cyan verification grid and build a 2x pixel ruler using [scripts/overlay-grid-and-ruler.ps1](./scripts/overlay-grid-and-ruler.ps1):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".agents/skills/kiriakari-pixel-map-pipeline/scripts/overlay-grid-and-ruler.ps1" -ImagePath "<clean_master.png>" -WidthTiles <W> -HeightTiles <H> -GridOut "<grid_verify.png>" -RulerOut "<ruler_2x.png>"
   ```
4. **HARD QUALITY GATE**: Inspect BOTH `<clean_master.png>` and `<grid_verify.png>` via `read_file`. Verify:
   - Exact `W:H` aspect ratio and zero half-tile wall/doorway/furniture drift.
   - Every planned 1-tile walkway is clean, unobstructed floor.
   - Zero leaked English blueprint labels, zero cyan grid lines, zero characters, zero mixels, and strict orthographic vertical/horizontal lines (no diagonal slanted screens or vanishing-point distortion).
   - If anything drifts, adjust blueprint insets or prompt constraints and regenerate before proceeding.

---

## Phase 3: Generate Pixel-Locked State Variant (`taken` / `solved`)

For any removable quest item (`clearFlag`) or solved mechanism (`solved`):

1. Run an image edit with `--input <clean_master.png>` ONLY, instructing surgical removal/transformation of ONLY those specific objects while locking every other pixel in the scene identically.
2. Run a localized diff check against `<clean_master.png>` (built into `slice-master-layers.ps1` or quick diff render) and visually inspect `<state_variant.png>` via `read_file` to confirm zero unwanted drift across the rest of the room.

---

## Phase 4: Crisp Downsample & Slice Stateful + Y-Sorting Layers

1. Read exact pixel bounding boxes in `(W*32)×(H*32)` space directly from `<ruler_2x.png>` (never guess crop coordinates).
2. Author a slice spec JSON (`<zone>-slice.json`) listing:
   - `cleanMaster`, `takenMaster`, `widthTiles`, `heightTiles`, `groundOut` (`godot/content/<zone>-ground.png`)
   - `stateful[]`: each removable/toggleable prop with `{ name, x, y, w, h, bodyRelLeft, bodyRelTop, bodyRelRight, bodyRelBottom, diffThreshold }` — automatically generates pixel-locked `*-full.png` & `*-empty.png` using `(clean - taken)` diff alpha above `bodyRelTop` (with 1px dark-outline dilation) and swaps ONLY those localized rectangles from `taken` into `<zone>-ground.png`.
   - `foregrounds[]`: strict-orthographic rectangular solid furniture/prop bodies `{ name, x, y, w, h }` that the hero walks behind on row `R-1` (zero stray floor pixels!).
3. Execute [scripts/slice-master-layers.ps1](./scripts/slice-master-layers.ps1):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".agents/skills/kiriakari-pixel-map-pipeline/scripts/slice-master-layers.ps1" -SpecPath "<zone>-slice.json"
   ```
   This applies crisp `HighQualityBicubic` + radius-1 unsharp mask (`0.45`) downsampling to exact `1:1` 32px/tile pixel clarity.

---

## Phase 5: Wire `world.json`, `.import` Files & Safe Asset Pruning

1. Update `godot/content/world.json`:
   - `maps.<zone>.solids`: exact `W×H` array matching every blueprint solid and open aisle/doorway.
   - `maps.<zone>.props`: all stateful (`clearFlag`/`solved`) and Y-sort foreground overlays with exact `at`, `extent`, and `depth` (`feet.y = (row + 0.92) * 32`; see `references/style-and-guardrails.md`).
   - `maps.<zone>.lights`: subtle warm additive accents (`power: 0.11..0.16`) complementing pre-baked master lighting.
   - `story.zones.<zone>.objects`: map every object's `cells` 1:1 to integer tiles; place `focusAt` slightly above bright lamps/handles so golden pixel sparkles read clearly; set `mark: "scenery"` on ambient inspectables to avoid sparkle clutter; keep UI/dialogue strictly within `KiriakariUI.ttf`'s 845 glyphs.
2. Run [scripts/wire-and-verify.cjs](./scripts/wire-and-verify.cjs) to:
   - Generate valid Godot 4.7 `.import` files for any new `godot/content/*.png` missing one (`--gen-imports`).
   - Safely prune unreferenced obsolete sprites (`--prune-prefix <old-prefix>`) ONLY after scanning **BOTH** `godot/content/world.json` **AND** all `godot/scripts/*.gd` (never delete script-preloaded assets like `puzzle_panel.gd`'s `interior-native-32-192-576.png`).
   - Run `node godot/tools/verify-content.cjs` (must exit 0 with **0 failures and 0 warnings**).
   - Run full 9-zone dual-phase (`present` & `echo`) BFS reachability check (must pass **0 failed**).

---

## Phase 6: Multi-State In-Game Composite Audit

Before committing, render and visually inspect 3 composite previews via `read_file`:
1. **Initial in-game view** with real hero sprite (`godot/content/mio-walk-v2.png` at `ACTOR_HEIGHT = 56`, exact `map_view.gd` Y-sort math) at `spawn`.
2. **State-changed + Y-sort aisle view** showing removed/solved items (zero seams) and Mio standing inside every narrow 1-tile aisle and behind foreground occluders (zero clipping).
3. **Full audit overlay** showing `W×H` cyan grid, red solid tiles, green `object.cells`, and yellow `focusAt` markers.

---

## Phase 7: Regression Tests, Push, CI Verification & APK Delivery

1. Update `godot/tests/journey.gd` with solid/open-aisle assertions for the refurbished zone (remember explicit GDScript 4.7 types when assigning from untyped vars, and preserve `focus_ring.position == MapView.feet(Vector2(rules.front_cell())) - Vector2(0, 3)`).
2. Re-run `node .agents/skills/kiriakari-pixel-map-pipeline/scripts/wire-and-verify.cjs` after final edits (0 FAIL, 0 WARN, 0 BFS failures).
3. Commit cleanly (`git status -s` clean) and push to `origin/main` (local Windows Godot binary crashes with `0xC0000142`; all headless Godot tests and ARM64 APK exports run on GitHub Actions `ubuntu-latest`).
4. Wait ~70s and verify GitHub Actions:
   - `Godot checks`: `verify` (`0 FAIL`, `0 SCRIPT ERROR`) and `build-apk` (`success`).
   - `Publish game to GitHub Pages`: `success`.
5. Download `Kiriakari-android-arm64-apk` using Node `fetch()` (avoids Windows SChannel `CRYPT_E_REVOCATION_OFFLINE`), extract to `godot/build/Kiriakari-android-arm64.apk`, and verify file size and SHA-256.
