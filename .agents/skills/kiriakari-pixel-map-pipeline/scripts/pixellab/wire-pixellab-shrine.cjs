'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTENT    = 'e:/jrpg/godot/content';
const CH2_SRC    = 'e:/jrpg/art-src/pixellab/ch2';
const WILD_SRC   = 'e:/jrpg/art-src/pixellab/station-exterior/wild-v2';
const WORLD_PATH = path.join(CONTENT, 'world.json');

function pngSize(name) {
  const buf = fs.readFileSync(path.join(CONTENT, name + '.png'));
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}

function loadWangLookup(fullPath, offsetAx, offsetAy) {
  const j = JSON.parse(fs.readFileSync(fullPath, 'utf8'));
  const map = new Map();
  for (const t of j.tileset_data.tiles) {
    const nw = t.corners.NW === 'upper' ? 8 : 0;
    const ne = t.corners.NE === 'upper' ? 4 : 0;
    const sw = t.corners.SW === 'upper' ? 2 : 0;
    const se = t.corners.SE === 'upper' ? 1 : 0;
    map.set(nw + ne + sw + se, [offsetAx + (t.bounding_box.x / 32), offsetAy + (t.bounding_box.y / 32)]);
  }
  return map;
}

function cornerMask(grid, tx, ty) {
  return (grid[ty][tx] ? 8 : 0) + (grid[ty][tx + 1] ? 4 : 0) + (grid[ty + 1][tx] ? 2 : 0) + (grid[ty + 1][tx + 1] ? 1 : 0);
}

function makeProp(id, art, variant, centerX, bottomY, depth, extra = {}) {
  const [w, h] = pngSize(art);
  const at = [Math.round(centerX - w / 2), Math.round(bottomY - h)];
  return Object.assign({ id, art, variant: variant || art, at, extent: [w, h], depth }, extra);
}

const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));

// ============================================================================
// WIRE maps["shrine"] (28x24 月见神社) — NATIVE GODOT 4.7 TileMapLayer + 1:1 SHINTO PIXEL ART!
// Reuses pl-town-tileset.png directly for 100% seamless ground continuity from town -> shrine!
// ============================================================================
const wangCobble = loadWangLookup(path.join(CH2_SRC,  'town_cobble-meta.json'), 0, 0);
const wangDirt   = loadWangLookup(path.join(WILD_SRC, 'wild_dirt-meta.json'),   8, 0);
const wangForest = loadWangLookup(path.join(WILD_SRC, 'wild_forest-meta.json'), 0, 4);

const W = 28, H = 24;
const vForest = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vDirt   = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vCobble = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));

for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    // 1. Raised mossy cedar mountain forest framing north ridge, side groves & south woodland
    const northRidge  = vy <= 4 || (vy <= 6 && (vx <= 9 || vx >= 19));
    const westWood    = vx <= 3 || (vx <= 4 && (vy <= 9 || vy >= 19));
    const eastWood    = vx >= 24 || (vx >= 23 && (vy <= 9 || vy >= 19));
    const southWood   = vy >= 21 && (vx <= 11 || vx >= 18);
    if (northRidge || westWood || eastWood || southWood) {
      vForest[vy][vx] = true;
    }

    // 2. Subtle organic damp earth only under the Hokora base (never a harsh rectangle!)
    // (Left empty — lush mountain grass + mossy cedar forest floor blends far cleaner around the Hokora!)

    // 3. Wet stone ishidatami sanctuary approach, main lantern courtyard & shrine wings
    const sandoSouth  = (vx >= 12 && vx <= 17 && vy >= 19 && vy <= 24); // Main Torii approach from town!
    const courtyard   = (vx >= 9  && vx <= 20 && vy >= 9  && vy <= 20); // 4-lantern & altar sanctuary square!
    const haidenApron = (vx >= 11 && vx <= 18 && vy >= 8  && vy <= 9);  // Seamless stone threshold under Haiden steps!
    const emaWing     = (vx >= 5  && vx <= 9  && vy >= 12 && vy <= 14); // West path to Ema plaque rack [5..6, 12]
    const chozuyaWing = (vx >= 6  && vx <= 9  && vy >= 16 && vy <= 19); // SW path to Chozuya purification pavilion [6..8, 17]
    const hokoraWing  = (vx >= 19 && vx <= 22 && vy >= 11 && vy <= 13); // NE stone apron right before forest-edge Hokora!
    const omikujiWing = (vx >= 19 && vx <= 22 && vy >= 16 && vy <= 19); // SE path to Omikuji fortune rack [20..21, 17]
    if (sandoSouth || courtyard || haidenApron || emaWing || chozuyaWing || hokoraWing || omikujiWing) {
      vCobble[vy][vx] = true;
    }
  }
}

const sBase = [];
const sDirt = [];
const sStreet = [];
const sStructure = [];
const sDetail = [];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    // 1. Base terrain: Chained Mountain Grass <-> Raised Mossy Cedar Forest
    const fm = cornerMask(vForest, x, y);
    const fc = wangForest.get(fm) || wangForest.get(0);
    sBase.push([x, y, 0, fc[0], fc[1]]);

    // 2. Damp mountain earth around forest-edge Hokora
    const dm = cornerMask(vDirt, x, y);
    if (dm > 0 && fm === 0) {
      const dc = wangDirt.get(dm);
      if (dc) sDirt.push([x, y, 0, dc[0], dc[1]]);
    }

    // 3. Wet stone ishidatami shrine approach & courtyard
    const cm = cornerMask(vCobble, x, y);
    if (cm > 0) {
      const cc = wangCobble.get(cm);
      if (cc) sStreet.push([x, y, 0, cc[0], cc[1]]);
    }

    // 4. Feathered grass & forest floor botanical details (only outside paved stone & earth!)
    const hash = ((x * 73 + y * 139 + x * y * 19) >>> 0) % 100;
    if (cm === 0 && dm === 0) {
      if (fm === 0 && hash < 46) sDetail.push([x, y, 0, 8 + (hash % 4), 5]);
      else if (fm === 15 && hash < 52) sDetail.push([x, y, 0, 8 + (hash % 4), 6]);
    }
  }
}

// Structure layer: Crisp sanctuary stone terrace step directly beneath the Haiden offering apron ([13..15, 9])!
for (const x of [13, 14, 15]) {
  sStructure.push([x, 9,  0, 7, 5]);
}

// Organic shimmering rain puddles on the wet stone courtyard & approach!
for (const [px, py] of [[12, 15], [16, 16], [13, 18], [16, 11], [11, 16], [15, 21]]) {
  sDetail.push([px, py, 0, 8, 7]);
}

const shrineMap = world.maps['shrine'];
shrineMap.tilemap = {
  tile_size: 32,
  sources: [{ id: 0, atlas: 'pl-town-tileset' }],
  layers: [
    { name: 'Terrain',   z: -7, cells: sBase },
    { name: 'Street',    z: -5, cells: sStreet },
    { name: 'Structure', z: -3, cells: sStructure },
    { name: 'Detail',    z: -2, cells: sDetail }
  ]
};

// ============================================================================
// MAIN BUILDING: Tsukimi Shrine Haiden [10..18, 3..8], open offering step at [14, 8]!
// depth = 270 so Mio stepping onto [14, 8] (feet y = 285.44) stands IN FRONT of the offering steps!
// ============================================================================
const [hW, hH] = pngSize('pl-shrine-haiden');
shrineMap.buildings = [
  {
    id: 'shrine-haiden',
    art: 'pl-shrine-haiden',
    at: [Math.round(464 - hW / 2), 292 - hH],
    extent: [hW, hH],
    depth: 270
  }
];

// ============================================================================
// SCENERY: Sacred Weeping Sakura (shidarezakura), Mountain Cedars, Hydrangeas & Ferns!
// Strictly placed on perimeter solids & exact interior tree solid cells — ZERO walkable path obstruction!
// ============================================================================
const sScenery = [
  // Sacred symmetric Weeping Night Sakura EXCLUSIVELY framing the Haiden eaves (luminous focal centerpiece!)
  ['sh-sak-w',  'pl-shrine-sakura-west', 326, 224, 224],
  ['sh-sak-e',  'pl-shrine-sakura-east', 602, 224, 224],
  // Haiden outer solid wings base hydrangeas & mossy stones ([10,8] & [18,8])
  ['sh-hd-w1',  'pl-ext-hydrangea-blue', 336, 286, 286],
  ['sh-hd-e1',  'pl-ext-hydrangea-pale', 592, 286, 286],
  ['sh-rk-w1',  'pl-ext-rocks',          334, 260, 260],
  ['sh-rk-e1',  'pl-ext-rocks',          594, 260, 260],

  // 8 Exact Interior Solid Tree Colliders ([3,4], [22,4], [5,8], [23,9], [2,14], [24,14], [4,21], [23,21])!
  ['sh-in-nw',  'pl-ext-cedar-tall',     112, 158, 158], // [3, 4] NW ancient mountain cedar
  ['sh-in-ne',  'pl-ext-maple',          720, 158, 158], // [22, 4] NE mountain maple
  ['sh-in-w1',  'pl-ext-maple',          176, 286, 286], // [5, 8]
  ['sh-in-e1',  'pl-ext-cypress',        752, 318, 318], // [23, 9]
  ['sh-in-w2',  'pl-ext-cedar-tall',      80, 478, 478], // [2, 14]
  ['sh-in-e2',  'pl-ext-maple',          784, 478, 478], // [24, 14]
  ['sh-in-sw',  'pl-ext-pine-twin',      144, 702, 702], // [4, 21]
  ['sh-in-se',  'pl-ext-cedar-tall',     752, 702, 702], // [23, 21]

  // Landmark micro-framing strictly inside multi-tile solid footprints!
  // Chozuya [6..8, 17] flanking stones & blossoms
  ['sh-ch-fl',  'pl-ext-hydrangea-blue', 202, 574, 574],
  ['sh-ch-fr',  'pl-ext-fern-a',         278, 574, 574],
  // East Hokora [20..22, 10..11] forest-edge nook framing
  ['sh-hk-nw',  'pl-ext-hydrangea-pale', 654, 348, 348],
  ['sh-hk-ne',  'pl-ext-bush',           724, 348, 348],
  ['sh-hk-sw',  'pl-ext-fern-b',         654, 382, 382],
  ['sh-hk-se',  'pl-ext-rocks',          722, 382, 382],

  // North Mountain Forest Ridge (solid rows 0..1, behind Haiden!)
  ['sh-n1',  'pl-ext-cedar-tall',  44, 66, 66], ['sh-n2',  'pl-ext-cypress',    120, 62, 62],
  ['sh-n3',  'pl-ext-maple',      204, 66, 66], ['sh-n4',  'pl-ext-pine-twin',  284, 62, 62],
  ['sh-n5',  'pl-ext-cedar-tall', 368, 60, 60], ['sh-n6',  'pl-ext-cypress',    452, 58, 58],
  ['sh-n7',  'pl-ext-cedar-tall', 536, 60, 60], ['sh-n8',  'pl-ext-pine-twin',  620, 62, 62],
  ['sh-n9',  'pl-ext-maple',      704, 66, 66], ['sh-n10', 'pl-ext-cypress',    784, 62, 62],
  ['sh-n11', 'pl-ext-cedar-tall', 852, 66, 66],

  // West Forest Perimeter (solid cols 0..1)
  ['sh-w1',  'pl-ext-cypress',        42, 134, 134], ['sh-w2',  'pl-ext-cedar-tall',    44, 224, 224],
  ['sh-w3',  'pl-ext-hydrangea-blue', 54, 266, 266], ['sh-w4',  'pl-ext-pine-twin',     46, 332, 332],
  ['sh-w5',  'pl-ext-bush',           52, 378, 378], ['sh-w6',  'pl-ext-cypress',       42, 434, 434],
  ['sh-w7',  'pl-ext-fern-a',         54, 524, 524], ['sh-w8',  'pl-ext-cedar-tall',    44, 578, 578],
  ['sh-w9',  'pl-ext-hydrangea-pale', 52, 628, 628], ['sh-w10', 'pl-ext-maple',         46, 696, 696],

  // East Forest Perimeter (solid col 27)
  ['sh-e1',  'pl-ext-cedar-tall',    854, 138, 138], ['sh-e2',  'pl-ext-maple',        852, 228, 228],
  ['sh-e3',  'pl-ext-hydrangea-blue',842, 272, 272], ['sh-e4',  'pl-ext-cedar-tall',   854, 338, 338],
  ['sh-e5',  'pl-ext-fern-b',        842, 384, 384], ['sh-e6',  'pl-ext-pine-twin',    852, 444, 444],
  ['sh-e7',  'pl-ext-bush',          842, 526, 526], ['sh-e8',  'pl-ext-cypress',      854, 586, 586],
  ['sh-e9',  'pl-ext-hydrangea',     842, 636, 636], ['sh-e10', 'pl-ext-cedar-tall',   852, 704, 704],

  // South Woodland Framing the Torii Entrance Approach (solid row 23, wide open across x=376..552!)
  ['sh-s1',  'pl-ext-cedar-tall',     46, 764, 764], ['sh-s2',  'pl-ext-cypress',      118, 766, 766],
  ['sh-s3',  'pl-ext-hydrangea-blue',182, 764, 764], ['sh-s4',  'pl-ext-maple',        244, 766, 766],
  ['sh-s5',  'pl-ext-pine-twin',     324, 764, 764], ['sh-s6',  'pl-ext-fern-a',       374, 762, 762],
  ['sh-s7',  'pl-ext-fern-b',        554, 762, 762], ['sh-s8',  'pl-ext-cypress',      604, 764, 764],
  ['sh-s9',  'pl-ext-maple',         684, 766, 766], ['sh-s10', 'pl-ext-hydrangea-pale',746, 764, 764],
  ['sh-s11', 'pl-ext-pine-twin',     804, 766, 766], ['sh-s12', 'pl-ext-cedar-tall',   856, 764, 764]
].map(([id, art, cx, by, d]) => makeProp(id, art, null, cx, by, d));

shrineMap.scenery = sScenery;

// ============================================================================
// INTERACTABLE & LANDMARK PROPS (exact 1:1 native pixel art anchored to solid footprints!)
// ============================================================================
shrineMap.props = [
  // 4 Stone Ishidoro Lanterns flanking the sacred courtyard ([10,12], [18,12], [10,18], [18,18])
  makeProp('stone-toro-0', 'pl-shrine-toro', null, 336, 416, 416),
  makeProp('stone-toro-1', 'pl-shrine-toro', null, 592, 416, 416),
  makeProp('stone-toro-2', 'pl-shrine-toro', null, 336, 608, 608),
  makeProp('stone-toro-3', 'pl-shrine-toro', null, 592, 608, 608),

  // West Ema Plaque Rack ([5..6, 12], center 192)
  makeProp('ema-rack', 'pl-shrine-ema', null, 192, 416, 416),

  // SW Chozuya Purification Pavilion ([6..8, 17], center 240)
  makeProp('purification-basin', 'pl-shrine-chozuya', null, 240, 576, 576),

  // East Forest-Edge Hokora Miniature Shrine ([20..22, 10..11], center 688)
  makeProp('east-hokora', 'pl-shrine-hokora', null, 688, 380, 384),

  // SE Omikuji Fortune Rack ([20..21, 17], center 672)
  makeProp('fortune-rack', 'pl-shrine-omikuji', null, 672, 576, 576),

  // Symmetric Inari Stone Fox Guardians facing INWARD toward the approach ([11,10] & [17,10])
  makeProp('west-guardian', 'pl-shrine-fox-west', null, 368, 352, 352),
  makeProp('east-guardian', 'pl-shrine-fox-east', null, 560, 352, 352),

  // Grand Vermilion Entrance Torii Gate ([13..15, 20], pillars on [13,20] & [15,20], walk-under depth 672!)
  makeProp('entrance-torii', 'pl-town-torii', null, 464, 672, 672),

  // Central Festival Lantern Altar ([13..15, 13], switches unlit -> 4-flame lit on solved: "shrine"!)
  makeProp('shrine-altar', 'pl-shrine-altar-unlit', 'pl-shrine-altar-lit', 464, 448, 448, { solved: 'shrine' })
];

// ============================================================================
// WARM SHRINE LIGHTING POOLS (4 stone lanterns + Haiden porch lanterns + Hokora candle + solved Altar!)
// ============================================================================
shrineMap.lights = [
  { x: 10,   y: 11.4, radius: 2.3, power: 0.21 }, // Stone Toro NW
  { x: 18,   y: 11.4, radius: 2.3, power: 0.21 }, // Stone Toro NE
  { x: 10,   y: 17.4, radius: 2.3, power: 0.21 }, // Stone Toro SW
  { x: 18,   y: 17.4, radius: 2.3, power: 0.21 }, // Stone Toro SE
  { x: 12.6, y: 7.4,  radius: 2.2, power: 0.17 }, // Haiden left porch lantern
  { x: 15.4, y: 7.4,  radius: 2.2, power: 0.17 }, // Haiden right porch lantern
  { x: 14.0, y: 7.8,  radius: 2.6, power: 0.14 }, // Haiden warm lattice doorway spill
  { x: 21.0, y: 10.7, radius: 1.6, power: 0.14 }, // East Hokora votive candle
  { x: 14.0, y: 12.8, radius: 3.0, power: 0.26, shrine: true } // Central Altar 4-flame ignition glow!
];

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_SHRINE_OK', {
  tileLayers: shrineMap.tilemap.layers.map(l => `${l.name}:${l.cells.length}`),
  buildings: shrineMap.buildings.length,
  scenery: shrineMap.scenery.length,
  props: shrineMap.props.length,
  lights: shrineMap.lights.length
});
