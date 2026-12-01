'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTENT = 'e:/jrpg/godot/content';
const WILD_SRC = 'e:/jrpg/art-src/pixellab/station-exterior/wild-v2';
const WORLD_PATH = path.join(CONTENT, 'world.json');

function pngSize(name) {
  const buf = fs.readFileSync(path.join(CONTENT, name + '.png'));
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}

function loadWangLookup(metaFile, offsetAx, offsetAy) {
  const j = JSON.parse(fs.readFileSync(path.join(WILD_SRC, metaFile), 'utf8'));
  const map = new Map();
  for (const t of j.tileset_data.tiles) {
    const nw = t.corners.NW === 'upper' ? 8 : 0;
    const ne = t.corners.NE === 'upper' ? 4 : 0;
    const sw = t.corners.SW === 'upper' ? 2 : 0;
    const se = t.corners.SE === 'upper' ? 1 : 0;
    const mask = nw + ne + sw + se;
    map.set(mask, [offsetAx + (t.bounding_box.x / 32), offsetAy + (t.bounding_box.y / 32)]);
  }
  return map;
}

const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));

function makeProp(id, art, variant, centerX, bottomY, depth, extra = {}) {
  const [w, h] = pngSize(art);
  const at = [Math.round(centerX - w / 2), Math.round(bottomY - h)];
  return Object.assign({ id, art, variant: variant || art, at, extent: [w, h], depth }, extra);
}

// ============================================================================
// 1. WIRE maps["station-office"] (14x11) — PURE GODOT 4.7 TileMapLayer + 1:1 Props!
// ============================================================================
const offVoid = [];
const offFloor = [];
const offWalls = [];
const offBorder = [];

for (let y = 0; y < 11; y++) {
  for (let x = 0; x < 14; x++) offVoid.push([x, y, 0, 2, 2]);
}
for (let y = 3; y <= 8; y++) {
  for (let x = 1; x <= 12; x++) {
    const alt = ((x * 3 + y * 5) % 4 === 0) ? 1 : 0;
    offFloor.push([x, y, 0, alt, 0]);
  }
}
// Seamless grooved 2-tile doorway threshold [5..6, 9] + Bayer-dithered rain stoop fade [5..6, 10]!
offFloor.push([5, 9, 0, 4, 2]);
offFloor.push([6, 9, 0, 5, 2]);
offFloor.push([5, 10, 0, 6, 2]);
offFloor.push([6, 10, 0, 7, 2]);
for (let x = 1; x <= 12; x++) {
  if (x === 2 || x === 3) {
    offWalls.push([x, 1, 0, 2 + (x - 2), 0]);
    offWalls.push([x, 2, 0, 2 + (x - 2), 1]);
  } else if (x === 6 || x === 7) {
    offWalls.push([x, 1, 0, 4 + (x - 6), 0]);
    offWalls.push([x, 2, 0, 4 + (x - 6), 1]);
  } else {
    offWalls.push([x, 1, 0, 0, 1]);
    offWalls.push([x, 2, 0, 0, 2]);
  }
}
offBorder.push([0, 0, 0, 4, 3]);
offBorder.push([13, 0, 0, 5, 3]);
offBorder.push([0, 9, 0, 6, 3]);
offBorder.push([13, 9, 0, 7, 3]);
for (let x = 1; x <= 12; x++) {
  offBorder.push([x, 0, 0, 0, 3]);
  if (x !== 5 && x !== 6) offBorder.push([x, 9, 0, 1, 3]);
}
for (let y = 1; y <= 8; y++) {
  offBorder.push([0, y, 0, 2, 3]);
  offBorder.push([13, y, 0, 3, 3]);
}

const offMap = world.maps['station-office'];
offMap.tilemap = {
  tile_size: 32,
  sources: [{ id: 0, atlas: 'pl-office-tileset' }],
  layers: [
    { name: 'Void',   z: -7, cells: offVoid },
    { name: 'Floor',  z: -6, cells: offFloor },
    { name: 'Walls',  z: -5, cells: offWalls },
    { name: 'Border', z: -4, cells: offBorder }
  ]
};
offMap.buildings = [];
offMap.scenery = [
  makeProp('rug',        'pl-office-rug',        null, 336, 178, 4),
  makeProp('doormat',    'pl-office-doormat',    null, 192, 288, 6),
  makeProp('mail-shelf', 'pl-office-mail-shelf', null,  48,  98, 92),
  makeProp('coat-rack',  'pl-office-coat-rack',  null, 144,  88, 92),
  makeProp('lamp-w',     'pl-office-wall-lamp',  null, 176,  80, 92),
  makeProp('painting',   'pl-office-painting',   null, 272,  76, 92),
  makeProp('clock',      'pl-office-clock',      null, 304,  86, 92),
  makeProp('route-sign', 'pl-office-route-sign', null, 352,  78, 92),
  makeProp('lamp-e',     'pl-office-wall-lamp',  null, 400,  80, 92),
  makeProp('east-bench', 'pl-office-east-bench', null, 400, 184, 96)
];
offMap.props = [
  makeProp('lamp-cabinet', 'pl-office-lantern-full', 'pl-office-lantern-empty', 160, 175, 175, { clearFlag: 'lampFound' }),
  makeProp('fg-desk',      'pl-office-duty-desk',    null,                       64, 175, 175),
  makeProp('fg-counter',   'pl-office-counter',      null,                      208, 175, 175),
  makeProp('fg-screen',    'pl-office-screen',       null,                      272, 192, 192),
  makeProp('fg-bench',     'pl-office-south-bench',  null,                      352, 226, 226),
  makeProp('fg-lighting',  'pl-office-lighting-table',null,                      64, 226, 226),
  makeProp('fg-wardrobe',  'pl-office-wardrobe',     null,                       64, 286, 285),
  makeProp('fg-plant',     'pl-office-plant',        null,                      144, 286, 285),
  makeProp('fg-umbrellas', 'pl-office-umbrellas',    null,                      240, 286, 285),
  makeProp('parcel-shelf', 'pl-office-parcel-full',  'pl-office-parcel-empty',  288, 286, 285, { clearFlag: 'parcelTaken' }),
  makeProp('fg-sideboard', 'pl-office-sideboard',    null,                      352, 286, 285),
  makeProp('fg-luggage',   'pl-office-luggage',      null,                      400, 286, 285)
];

const routeObj = world.story.zones['station-office'].objects.find(o => o.id === 'office-route');
if (routeObj) routeObj.cells = [[10, 2], [11, 2]];

// ============================================================================
// 2. WIRE maps["station"] (32x22) — CHAINED 4-TERRAIN WANG + RETAINING WALL + LUSH MULTI-LAYER VEGETATION!
// ============================================================================
const wangStone   = loadWangLookup('wild_stone-meta.json',   0, 0);
const wangBallast = loadWangLookup('wild_ballast-meta.json', 4, 0);
const wangDirt    = loadWangLookup('wild_dirt-meta.json',    8, 0);
const wangForest  = loadWangLookup('wild_forest-meta.json',  0, 4);

const W = 32, H = 22;
const vForest  = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vDirt    = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vBallast = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vStone   = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));

for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    // Organic curved mountain cedar forest groves (NO boxy rectangular blocks!)
    const northRidge = vy <= 1 || (vy === 2 && (vx <= 5 || (vx >= 11 && vx <= 17) || vx >= 25));
    const westEdge   = vx <= 1 || (vx === 2 && (vy <= 4 || vy >= 15));
    const eastEdge   = vx >= 31 || (vx === 30 && (vy <= 4 || vy >= 15));
    // Sculpted rolling SW hillside grove (curved organic contour)
    const swGrove = (vy >= 17 && vx <= 4) || (vy >= 18 && vx <= 6) || (vy >= 19 && vx <= 8) || (vy >= 20 && vx <= 10);
    // Organic central-south mossy knoll between boulders
    const midKnoll = ((vy === 18 || vy === 19) && vx >= 13 && vx <= 16) || (vy >= 20 && vx >= 12 && vx <= 18);
    // Organic SE cedar slope beside staircase
    const seGrove = (vy >= 16 && vx >= 29) || (vy >= 17 && vx >= 28) || (vy >= 19 && vx >= 27);
    if (northRidge || westEdge || eastEdge || swGrove || midKnoll || seGrove) {
      vForest[vy][vx] = true;
    }

    // Subtle organic damp mossy mountain earth patches around lanterns & boulder bases (no oversized horizontal mud blobs!)
    const lanternDirt = (vy >= 16 && vy <= 18 && (vx === 21 || vx === 25));
    const boulderDirtW = (vy === 17 && vx >= 7 && vx <= 9) || (vy === 18 && vx >= 8 && vx <= 9);
    const boulderDirtM = (vy === 18 && vx >= 15 && vx <= 17) || (vy === 17 && vx >= 16 && vx <= 17);
    if (lanternDirt || boulderDirtW || boulderDirtM) {
      vDirt[vy][vx] = true;
    }

    // Seamless chained dark wet slate railway ballast bed: cols 10..32, rows 3..5
    if (vx >= 10 && vx <= 32 && vy >= 3 && vy <= 5) {
      vBallast[vy][vx] = true;
    }

    // Elevated wet indigo-slate station platform with 3D mossy retaining ledge: cols 2..30, rows 6..13 + gate threshold
    if ((vx >= 2 && vx <= 30 && vy >= 6 && vy <= 13 && !(vx <= 10 && vy === 6)) ||
        (vx >= 22 && vx <= 25 && vy >= 13 && vy <= 14)) {
      vStone[vy][vx] = true;
    }
  }
}

function cornerMask(grid, tx, ty) {
  return (grid[ty][tx] ? 8 : 0) + (grid[ty][tx + 1] ? 4 : 0) + (grid[ty + 1][tx] ? 2 : 0) + (grid[ty + 1][tx + 1] ? 1 : 0);
}

const stBase = [];
const stDirt = [];
const stPlatform = [];
const stStructure = [];
const stDetail = [];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    // 1. Base Layer: Lush chained Grass <-> Raised Mossy Forest Floor
    const fm = cornerMask(vForest, x, y);
    const fc = wangForest.get(fm) || wangForest.get(0);
    stBase.push([x, y, 0, fc[0], fc[1]]);

    // 2. Mountain Dirt / Mossy Footpath Clearings
    const dm = cornerMask(vDirt, x, y);
    if (dm > 0 && fm === 0) {
      const dc = wangDirt.get(dm);
      if (dc) stDirt.push([x, y, 0, dc[0], dc[1]]);
    }

    // 3. Chained Dark Wet Railway Ballast Bed
    const bm = cornerMask(vBallast, x, y);
    if (bm > 0) {
      const bc = wangBallast.get(bm);
      if (bc) stPlatform.push([x, y, 0, bc[0], bc[1]]);
    }

    // 4. Chained Elevated Stone Platform with 3D Mossy Retaining Ledge
    const sm = cornerMask(vStone, x, y);
    if (sm > 0) {
      const sc = wangStone.get(sm);
      if (sc) stPlatform.push([x, y, 0, sc[0], sc[1]]);
    }

    // 5. Soft-feathered botanical ground detail overlays (strictly exclude staircase cols 22..24, rows 14..21!)
    const onStairs = (x >= 22 && x <= 24 && y >= 14);
    const hash = ((x * 73 + y * 137 + x * y * 19) >>> 0) % 100;
    if (sm === 0 && bm === 0 && dm === 0 && y !== 14 && !onStairs) {
      if (fm === 0 && (y >= 15 || y <= 3)) {
        // Meadow botanical scatters: wildflowers [8,5], pine needles [9,5], grass tufts [10,5], fern sprouts [11,5]
        if (hash < 46) {
          const variant = hash % 4;
          stDetail.push([x, y, 0, 8 + variant, 5]);
        }
      } else if (fm === 15) {
        // Deep shady forest floor scatters: moss cushion [8,6], pine roots [9,6], pale mushrooms [10,6], twigs [11,6]
        if (hash < 52) {
          const variant = hash % 4;
          stDetail.push([x, y, 0, 8 + variant, 6]);
        }
      }
    }
  }
}

// Structure Layer:
//   - Row 4 (cols 10..31): Crisp 0° horizontal steel railway rails & wooden sleepers (flush with station house!)
//   - Row 5 (cols 10..29): Crisp 0° stone platform coping + yellow tactile safety strip (closes col 10 gap!)
//   - Row 14 (cols 2..21 & 25..29): NEW 4-variant Mossy Stone Masonry Retaining Wall beneath the south railing!
//   - Cols 22..24, Rows 14..21: Strictly 90° dead-vertical stone staircase descending the hillside!
for (let x = 10; x < 32; x++) {
  stStructure.push([x, 4, 0, 4 + ((x - 10) % 4), 4]);
}
for (let x = 10; x <= 29; x++) {
  stStructure.push([x, 5, 0, 4 + ((x - 10) % 4), 5]);
}
for (let x = 2; x <= 29; x++) {
  if (x >= 22 && x <= 24) continue; // Open for the vertical stone staircase!
  const wallVar = ((x * 3 + 1) % 4); // Cycles mossy cap, weep-hole, ivy vines, cut stone blocks
  stStructure.push([x, 14, 0, 8 + wallVar, 4]);
}
for (let y = 14; y <= 21; y++) {
  stStructure.push([22, y, 0, 4, 6]);
  stStructure.push([23, y, 0, 5, 6]);
  stStructure.push([24, y, 0, 6, 6]);
}
// Organic alpha-masked glistening rain puddles on the stone platform (ZERO 32x32 square box!)
for (const [px, py] of [[5, 10], [14, 9], [19, 11], [25, 9]]) {
  stDetail.push([px, py, 0, 4, 7]);
}

const stMap = world.maps['station'];
stMap.tilemap = {
  tile_size: 32,
  sources: [{ id: 0, atlas: 'pl-station-tileset' }],
  layers: [
    { name: 'Terrain',   z: -7, cells: stBase },
    { name: 'GroundPath',z: -6, cells: stDirt },
    { name: 'Platform',  z: -5, cells: stPlatform },
    { name: 'Structure', z: -4, cells: stStructure },
    { name: 'Detail',    z: -3, cells: stDetail }
  ]
};

// Buildings
const [shW, shH] = pngSize('pl-station-house');
stMap.buildings = [
  { id: 'station-house', art: 'pl-station-house', at: [64, 256 - shH], extent: [shW, shH], depth: 248 }
];

const stScenery = [];

// 1. South wrought-iron railing along row 13 (flush-joined to left & right gate pillars, ZERO gap!)
const [rlW, rlH] = pngSize('pl-ext-railing');
for (let x = 52; x + rlW <= 708; x += rlW - 3) {
  stScenery.push({ id: 'rail-l-' + x, art: 'pl-ext-railing', at: [x, 448 - rlH], extent: [rlW, rlH], depth: 440 });
}
// Final clamped segment meeting the left gate pillar at x=708 seamlessly!
stScenery.push({ id: 'rail-l-join', art: 'pl-ext-railing', at: [708 - rlW, 448 - rlH], extent: [rlW, rlH], depth: 440 });
for (let x = 796; x + rlW <= 984; x += rlW - 3) {
  stScenery.push({ id: 'rail-r-' + x, art: 'pl-ext-railing', at: [x, 448 - rlH], extent: [rlW, rlH], depth: 440 });
}

// 2. NORTH MOUNTAIN RIDGE FOREST (dense, staggered, overlapping 4-species canopy + shrubs & ferns!)
const northFlora = [
  // Back canopy row (varied species & organic staggered y depths)
  ['n-tree-1', 'pl-ext-cedar-tall', 52,  82],
  ['n-tree-2', 'pl-ext-cypress',   132,  92],
  ['n-tree-3', 'pl-ext-maple',     224,  88],
  ['n-tree-4', 'pl-ext-pine-twin', 322,  94],
  ['n-tree-5', 'pl-ext-cedar-tall',418,  84],
  ['n-tree-6', 'pl-ext-cypress',   508,  90],
  ['n-tree-7', 'pl-ext-maple',     604,  86],
  ['n-tree-8', 'pl-ext-pine-twin', 706,  92],
  ['n-tree-9', 'pl-ext-cedar-tall',808,  84],
  ['n-tree-10','pl-ext-cypress',   902,  90],
  ['n-tree-11','pl-ext-maple',     976,  86],
  // North bank understory shrubs, hydrangeas & reeds softening the railway embankment
  ['n-bush-1',  'pl-ext-bush',           180,  98],
  ['n-hydra-1', 'pl-ext-hydrangea-blue', 274, 102],
  ['n-reeds-1', 'pl-ext-reeds',          368, 100],
  ['n-bush-2',  'pl-ext-bush',           462,  98],
  ['n-hydra-2', 'pl-ext-hydrangea-pale', 558, 100],
  ['n-fern-1',  'pl-ext-fern-a',         654,  98],
  ['n-hydra-3', 'pl-ext-hydrangea-blue', 756, 102],
  ['n-bush-3',  'pl-ext-bush',           854,  98],
  ['n-rock-1',  'pl-ext-rocks',          932, 104]
];
for (const [id, art, cx, by] of northFlora) stScenery.push(makeProp(id, art, null, cx, by, by));

// 3. WEST & EAST TOWERING FOREST WALLS (staggered overlapping canopies framing platform borders!)
const sideTrees = [
  // West border (left of platform)
  ['w-tree-1', 'pl-ext-cypress',    26, 168],
  ['w-tree-2', 'pl-ext-cedar-tall', 18, 256],
  ['w-tree-3', 'pl-ext-maple',      24, 348],
  ['w-tree-4', 'pl-ext-pine-twin',  22, 456],
  ['w-bush-1', 'pl-ext-bush',       46, 474],
  // East border (right of platform)
  ['e-tree-1', 'pl-ext-cedar-tall',1000, 174],
  ['e-tree-2', 'pl-ext-maple',      998, 268],
  ['e-tree-3', 'pl-ext-cypress',   1004, 366],
  ['e-tree-4', 'pl-ext-pine-twin',  998, 464],
  ['e-bush-1', 'pl-ext-bush',       974, 480]
];
for (const [id, art, cx, by] of sideTrees) stScenery.push(makeProp(id, art, null, cx, by, by));

// 4. SOUTH RETAINING WALL FOOT & LUSH RAINY HILLSIDE GARDEN (multi-layered botanical storytelling!)
const southWild = [
  // Foot of mossy stone retaining wall (row 14 bottom = y=480): natural asymmetrical clusters leaving mossy stonework visible!
  ['sw-hydra-1', 'pl-ext-hydrangea-blue',  94, 496],
  ['sw-fern-1',  'pl-ext-fern-a',         146, 498],
  ['sw-reeds-1', 'pl-ext-reeds',          182, 494],
  // Open mossy stone retaining wall reveal x=200..295 with one low fern tuck
  ['sw-fern-2',  'pl-ext-fern-b',         256, 502],
  // Mid-wall botanical cluster (hydrangea-pale + bush + reeds)
  ['sw-bush-1',  'pl-ext-bush',           338, 498],
  ['sw-hydra-2', 'pl-ext-hydrangea-pale', 392, 496],
  ['sw-reeds-2', 'pl-ext-reeds',          434, 494],
  // Open mossy stone + ivy retaining wall reveal x=455..565
  ['sw-fern-3',  'pl-ext-fern-a',         534, 502],
  // Left staircase-cheek botanical cluster
  ['sw-bush-2',  'pl-ext-bush',           592, 498],
  ['sw-hydra-3', 'pl-ext-hydrangea',      642, 498],
  ['sw-reeds-3', 'pl-ext-reeds',          684, 496],

  // Right side of stair cheek along retaining wall foot (asymmetrical pairing)
  ['se-reeds-1', 'pl-ext-reeds',          820, 496],
  ['se-hydra-1', 'pl-ext-hydrangea-blue', 868, 498],
  ['se-fern-1',  'pl-ext-fern-b',         934, 500],

  // Mid-hillside boulders, mushroom rocks, ferns & woodland shrubs
  ['hill-boulder-1', 'pl-ext-boulder',    236, 562],
  ['hill-fern-1',    'pl-ext-fern-b',     278, 576],
  ['hill-reeds-1',   'pl-ext-reeds',      190, 578],
  ['hill-rocks-1',   'pl-ext-rocks',      366, 558],
  ['hill-bush-1',    'pl-ext-bush',       444, 574],
  ['hill-boulder-2', 'pl-ext-boulder',    514, 602],
  ['hill-fern-2',    'pl-ext-fern-a',     564, 610],
  ['hill-hydra-mid', 'pl-ext-hydrangea-pale', 626, 594],
  ['hill-fern-l',    'pl-ext-fern-b',     686, 618], // Left stair flank
  ['hill-reeds-l',   'pl-ext-reeds',      684, 678],
  ['hill-rocks-l',   'pl-ext-rocks',      642, 686],
  ['hill-fern-r',    'pl-ext-fern-a',     822, 608], // Right stair flank
  ['hill-hydra-r',   'pl-ext-hydrangea-pale', 862, 646],
  ['hill-boulder-r', 'pl-ext-boulder',    898, 576],
  ['hill-reeds-r',   'pl-ext-reeds',      824, 676],

  // Lower SW & SE dense rain-forest groves (framing the hillside like a studio JRPG vista!)
  ['sw-grove-1', 'pl-ext-cypress',         42, 576],
  ['sw-grove-2', 'pl-ext-cedar-tall',     118, 608],
  ['sw-grove-3', 'pl-ext-maple',           54, 672],
  ['sw-grove-4', 'pl-ext-pine-twin',      168, 678],
  ['sw-grove-5', 'pl-ext-bush',           258, 668],
  ['sw-grove-6', 'pl-ext-cypress',        312, 696],
  ['sw-grove-7', 'pl-ext-fern-a',         382, 658],
  ['sw-grove-8', 'pl-ext-maple',          456, 696],
  ['sw-grove-9', 'pl-ext-cedar-tall',     564, 696],
  ['sw-grove-10','pl-ext-bush',           610, 694],

  ['se-grove-1', 'pl-ext-cedar-tall',     986, 578],
  ['se-grove-2', 'pl-ext-cypress',        954, 666],
  ['se-grove-3', 'pl-ext-pine-twin',      892, 696],
  ['se-grove-4', 'pl-ext-bush',           994, 694]
];
for (const [id, art, cx, by] of southWild) stScenery.push(makeProp(id, art, null, cx, by, by));

// 5. Exact integer-tile platform landmarks + twin symmetrical wooden path lanterns!
stScenery.push(makeProp('bench',     'pl-ext-bench',   null, 144, 286, 284));
stScenery.push(makeProp('buffer',    'pl-ext-buffer',  null, 346, 160, 162)); // Right on the end of the row-4 steel rails!
stScenery.push(makeProp('clock',     'pl-ext-clock',   null, 560, 224, 224));
stScenery.push(makeProp('sign',      'pl-ext-sign',    null, 672, 226, 226));
stScenery.push(makeProp('lantern-l', 'pl-ext-lantern', null, 688, 548, 548));
stScenery.push(makeProp('lantern-r', 'pl-ext-lantern', null, 816, 548, 548));
stMap.scenery = stScenery;

stMap.props = [
  makeProp('fg-timetable', 'pl-ext-timetable',    null,                368, 286, 288),
  makeProp('fg-west-lamp', 'pl-ext-streetlamp',   null,                400, 286, 288),
  makeProp('fg-east-lamp', 'pl-ext-streetlamp',   null,                880, 286, 288),
  makeProp('tool-chest',   'pl-ext-chest-closed', 'pl-ext-chest-open', 928, 350, 350, { solved: 'station' }),
  makeProp('ticket-gate',  'pl-ext-gate-locked',  'pl-ext-gate-open',  752, 448, 445, { solved: 'station' })
];

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('Wired upgraded station-office + lush wilderness station into world.json!');
