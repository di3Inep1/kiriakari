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

function makeProp(id, art, variant, centerX, bottomY, depth, extra = {}) {
  const [w, h] = pngSize(art);
  const at = [Math.round(centerX - w / 2), Math.round(bottomY - h)];
  return Object.assign({ id, art, variant: variant || art, at, extent: [w, h], depth }, extra);
}

const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));

// ============================================================================
// 1. WIRE maps["town"] (36x26 灯见街) — PURE GODOT 4.7 TileMapLayer + 1:1 TOWN BUILDINGS & FLORA!
// ============================================================================
const wangCobble = loadWangLookup(path.join(CH2_SRC,  'town_cobble-meta.json'), 0, 0);
const wangCanal  = loadWangLookup(path.join(CH2_SRC,  'town_canal-meta.json'),  4, 0);
const wangDirt   = loadWangLookup(path.join(WILD_SRC, 'wild_dirt-meta.json'),   8, 0);
const wangForest = loadWangLookup(path.join(WILD_SRC, 'wild_forest-meta.json'), 0, 4);

const W = 36, H = 26;
const vForest = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vDirt   = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vCobble = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vCanalU = Array.from({ length: H + 1 }, () => Array(W + 1).fill(true)); // true = grass bank (upper), false = canal water (lower)!

for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    // Organic forest groves framing outer village borders & hillside corners
    const northGroves = (vy <= 3 && (vx <= 14 || vx >= 23)) || (vy <= 1);
    const westEdge    = vx <= 2 && (vy <= 10 || vy >= 18);
    const swGrove     = vy >= 24 && vx <= 15;
    const seGrove     = vy >= 24 && vx >= 23 && vx <= 33;
    const midPocketW  = (vy >= 17 && vy <= 19 && vx >= 2 && vx <= 5);
    const midPocketE  = (vy >= 17 && vy <= 19 && vx >= 29 && vx <= 33);
    if (northGroves || westEdge || swGrove || seGrove || midPocketW || midPocketE) {
      vForest[vy][vx] = true;
    }

    // Main Town Cobblestone Avenues + North House Aprons + Well Courtyard (cleanly framing walkable streets!)
    const mainAve      = (vy >= 12 && vy <= 17 && vx >= 1 && vx <= 32);
    const bridgeApr    = (vy >= 13 && vy <= 16 && vx >= 32 && vx <= 34);
    const northAve     = (vx >= 17 && vx <= 21 && vy >= 2 && vy <= 12);
    const southAve     = (vx >= 17 && vx <= 21 && vy >= 17 && vy <= 25);
    const wellCourt    = (vx >= 14 && vx <= 17 && vy >= 19 && vy <= 23);
    const wsPorch      = (vx >= 4 && vx <= 11 && vy >= 9 && vy <= 12);
    const eastPorch    = (vx >= 25 && vx <= 32 && vy >= 9 && vy <= 12);
    if (mainAve || bridgeApr || northAve || southAve || wellCourt || wsPorch || eastPorch) {
      vCobble[vy][vx] = true;
    }

    // Eastern Stone-Banked Canal: cols 34..35, continuous top-to-bottom (vy 0..26, water = false / lower!)
    if (vx >= 34) {
      vCanalU[vy][vx] = false;
    }
  }
}

function cornerMask(grid, tx, ty) {
  return (grid[ty][tx] ? 8 : 0) + (grid[ty][tx + 1] ? 4 : 0) + (grid[ty + 1][tx] ? 2 : 0) + (grid[ty + 1][tx + 1] ? 1 : 0);
}

const tBase = [];
const tDirt = [];
const tStreet = [];
const tCanal = [];
const tStructure = [];
const tDetail = [];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    // 1. Base: Chained Grass <-> Raised Mossy Cedar Forest
    const fm = cornerMask(vForest, x, y);
    const fc = wangForest.get(fm) || wangForest.get(0);
    tBase.push([x, y, 0, fc[0], fc[1]]);

    // 2. Damp Mountain Earth Patches
    const dm = cornerMask(vDirt, x, y);
    if (dm > 0 && fm === 0) {
      const dc = wangDirt.get(dm);
      if (dc) tDirt.push([x, y, 0, dc[0], dc[1]]);
    }

    // 3. Chained Wet Town Stone Street Paving
    const cm = cornerMask(vCobble, x, y);
    if (cm > 0) {
      const cc = wangCobble.get(cm);
      if (cc) tStreet.push([x, y, 0, cc[0], cc[1]]);
    }

    // 4. Chained Eastern Town Canal (where any corner is water, mask < 15)
    const wm = cornerMask(vCanalU, x, y);
    if (wm < 15) {
      const wc = wangCanal.get(wm);
      if (wc) tCanal.push([x, y, 0, wc[0], wc[1]]);
    }

    // 5. Soft-feathered botanical grass & forest details (only outside roads & canal!)
    const hash = ((x * 67 + y * 131 + x * y * 23) >>> 0) % 100;
    if (cm === 0 && wm === 15 && dm === 0) {
      if (fm === 0 && hash < 44) tDetail.push([x, y, 0, 8 + (hash % 4), 5]);
      else if (fm === 15 && hash < 50) tDetail.push([x, y, 0, 8 + (hash % 4), 6]);
    }
  }
}

// Structure Layer: Wooden Footbridge spanning Eastern Canal at [33..35, 13..15] leading to Old Archive!
for (let x = 33; x <= 35; x++) {
  tStructure.push([x, 13, 0, 5, 5]); // North bridge rail + planks (tile_5)
  tStructure.push([x, 14, 0, 4, 5]); // Center bridge deck planks (tile_4)
  tStructure.push([x, 15, 0, 6, 5]); // South bridge rail + planks (tile_6)
}
// Shimmering golden lantern reflections on dark canal water & rain puddles on wet town stone streets!
tDetail.push([34, 11, 0, 7, 6]);
tDetail.push([34, 17, 0, 7, 6]);
for (const [px, py] of [[6, 13], [14, 15], [18, 9], [22, 13], [27, 15], [18, 21]]) {
  tDetail.push([px, py, 0, 8, 7]);
}

const townMap = world.maps['town'];
townMap.tilemap = {
  tile_size: 32,
  sources: [{ id: 0, atlas: 'pl-town-tileset' }],
  layers: [
    { name: 'Terrain',    z: -7, cells: tBase },
    { name: 'Street',     z: -5, cells: tStreet },
    { name: 'Canal',      z: -4, cells: tCanal },
    { name: 'Structure',  z: -3, cells: tStructure },
    { name: 'Detail',     z: -2, cells: tDetail }
  ]
};

// 4 Full-Width Orthographic Rainy-Night Japanese Town Buildings (exact integer tile alignment!)
const [b1W, b1H] = pngSize('pl-town-workshop-bldg');
const [b2W, b2H] = pngSize('pl-town-house-east');
const [b3W, b3H] = pngSize('pl-town-house-sw');
const [b4W, b4H] = pngSize('pl-town-house-se');
townMap.buildings = [
  { id: 'town-west-house', art: 'pl-town-workshop-bldg', at: [130, 288 - b1H], extent: [b1W, b1H], depth: 288 },
  { id: 'town-east-house', art: 'pl-town-house-east',    at: [800, 288 - b2H], extent: [b2W, b2H], depth: 288 },
  { id: 'town-sw-house',   art: 'pl-town-house-sw',      at: [163, 768 - b3H], extent: [b3W, b3H], depth: 768 },
  { id: 'town-se-house',   art: 'pl-town-house-se',      at: [836, 768 - b4H], extent: [b4W, b4H], depth: 768 }
];

// Multi-layered Rain-Night Village Forest, Hydrangeas, Ferns, Reeds, Boulders & Shrine-Path Torii Gate!
// Every coordinate carefully avoids walkable road tiles & doorways!
const tScenery = [
  // Weathered vermilion Shinto Torii Gate framing the north Shrine approach ([17..20, 2], pillars outside walkable center!)
  makeProp('shrine-torii', 'pl-town-torii', null, 608, 134, 96),

  // North forest ridge (west of Shrine road: x=36..492; east of Shrine road: x=716..1068)
  ['tn-t1', 'pl-ext-cedar-tall',  46, 110], ['tn-t2', 'pl-ext-cypress',    136, 118],
  ['tn-t3', 'pl-ext-maple',      232, 114], ['tn-t4', 'pl-ext-pine-twin',  334, 120],
  ['tn-t5', 'pl-ext-cedar-tall', 432, 112], ['tn-t6', 'pl-ext-cypress',    506, 126],
  ['tn-t7', 'pl-ext-maple',      716, 122], ['tn-t8', 'pl-ext-cedar-tall', 804, 112],
  ['tn-t9', 'pl-ext-cypress',    898, 118], ['tn-t10','pl-ext-pine-twin',  996, 116],
  ['tn-t11','pl-ext-cedar-tall',1066, 126],
  // North understory shrubs, hydrangeas & ferns along garden edges
  ['tn-h1', 'pl-ext-hydrangea-blue',  88, 132], ['tn-b1', 'pl-ext-bush',           388, 136],
  ['tn-h2', 'pl-ext-hydrangea-pale', 488, 168], ['tn-f1', 'pl-ext-fern-a',         518, 224],
  ['tn-h3', 'pl-ext-hydrangea-blue', 722, 174], ['tn-r1', 'pl-ext-reeds',          706, 232],
  ['tn-b2', 'pl-ext-bush',           768, 268], ['tn-f2', 'pl-ext-fern-b',         458, 286],
  ['tn-h4', 'pl-ext-hydrangea',      404, 290], ['tn-h5', 'pl-ext-hydrangea-pale', 754, 294],

  // West village edge trees & hydrangeas (above & below the western station road rows 12..16!)
  ['tw-t1', 'pl-ext-cypress',     38, 214], ['tw-t2', 'pl-ext-maple',       44, 326],
  ['tw-h1', 'pl-ext-hydrangea-blue', 98, 344], ['tw-f1', 'pl-ext-fern-a',   64, 366],
  ['tw-t3', 'pl-ext-cedar-tall',  40, 588], ['tw-t4', 'pl-ext-pine-twin',   58, 692],
  ['tw-t5', 'pl-ext-cypress',     44, 796], ['tw-b1', 'pl-ext-bush',       108, 616],
  ['tw-h2', 'pl-ext-hydrangea-pale', 124, 728], ['tw-rk1','pl-ext-rocks',  102, 568],

  // Mid-south cottage gardens (lush garden framing behind & beside SW/SE houses, never covering facades!)
  ['tm-h1', 'pl-ext-hydrangea-blue', 216, 608], ['tm-f1', 'pl-ext-fern-b',  276, 616],
  ['tm-b1', 'pl-ext-bush',           346, 610], ['tm-r1', 'pl-ext-reeds',   416, 616],
  ['tm-h2', 'pl-ext-hydrangea-pale', 416, 680], ['tm-rk1','pl-ext-boulder', 418, 742],
  ['tm-b2', 'pl-ext-bush',           756, 612], ['tm-h3', 'pl-ext-hydrangea',866, 622],
  ['tm-f2', 'pl-ext-fern-a',         942, 624], ['tm-r2', 'pl-ext-reeds',   726, 650],
  ['tm-h4', 'pl-ext-hydrangea-blue', 782, 704], ['tm-f3', 'pl-ext-fern-b',  778, 756],

  // Canal bank reeds, ferns & willow-like trees along col 33 (staying clear of the bridge rows 13..15!)
  ['tc-r1', 'pl-ext-reeds',         1056, 224], ['tc-f1', 'pl-ext-fern-a', 1054, 304],
  ['tc-h1', 'pl-ext-hydrangea-blue',1052, 366], ['tc-r2', 'pl-ext-reeds',  1058, 566],
  ['tc-b1', 'pl-ext-bush',          1054, 626], ['tc-f2', 'pl-ext-fern-b', 1056, 692],
  ['tc-t1', 'pl-ext-pine-twin',     1054, 796],

  // South border lush rain-forest groves framing South River Exit [19, 23] & flanking SW/SE cottages WITHOUT blocking doorways!
  ['ts-t1', 'pl-ext-maple',          114, 816], ['ts-h0', 'pl-ext-hydrangea',       166, 822],
  ['ts-f0', 'pl-ext-fern-a',         364, 822], ['ts-t3', 'pl-ext-cypress',         424, 818],
  ['ts-t4', 'pl-ext-pine-twin',      502, 824], ['ts-h1', 'pl-ext-hydrangea-blue',  516, 784],
  ['ts-f1', 'pl-ext-fern-a',         446, 766],
  ['ts-t5', 'pl-ext-cedar-tall',     734, 818], ['ts-t6', 'pl-ext-cypress',         794, 824],
  ['ts-h2', 'pl-ext-hydrangea-pale', 832, 824], ['ts-f2', 'pl-ext-fern-b',         1014, 820],
  ['ts-rk2','pl-ext-rocks',          718, 766]
].map(entry => Array.isArray(entry) ? makeProp(entry[0], entry[1], null, entry[2], entry[3], entry[3]) : entry);

townMap.scenery = tScenery;

townMap.props = [
  makeProp('eave-crane',    'pl-town-crane',        'pl-town-crane',        880, 248, 292, { phase: 'echo', thread: [880, 202, 224] }),
  makeProp('town-well',     'pl-town-well',         null,                   496, 668, 668),
  makeProp('thread-basket', 'pl-town-basket-full',  'pl-town-basket-empty',1008, 350, 350, { clearFlag: 'threadTaken', echoVariant: true }),
  makeProp('prop-20-10',    'pl-town-notice',       null,                   656, 350, 350),
  makeProp('prop-13-11',    'pl-town-lamp',         null,                   432, 382, 382),
  makeProp('prop-23-11',    'pl-town-lamp',         null,                   752, 382, 382),
  makeProp('prop-21-18',    'pl-town-lamp',         null,                   688, 606, 606)
];

townMap.lights = [
  { x: 13, y: 11, radius: 2.6, power: 0.20 },
  { x: 23, y: 11, radius: 2.6, power: 0.20 },
  { x: 21, y: 18, radius: 2.6, power: 0.20 },
  { x: 7,  y: 8.2, radius: 2.5, power: 0.18 }, // Glowing lantern workshop doorway!
  { x: 27, y: 8.2, radius: 2.0, power: 0.12 }, // East house eave glow
  { x: 33, y: 14,  radius: 2.0, power: 0.14 }  // Canal bridge warm beacon
];

// ============================================================================
// 2. WIRE maps["town-workshop"] (12x11 凪家制灯铺) — PURE GODOT 4.7 TileMapLayer + TATAMI + 1:1 CRAFT PROPS!
// ============================================================================
const wsVoid = [];
const wsFloor = [];
const wsWalls = [];
const wsBorder = [];

for (let y = 0; y < 11; y++)
  for (let x = 0; x < 12; x++) wsVoid.push([x, y, 0, 2, 2]);

for (let y = 3; y <= 8; y++) {
  for (let x = 1; x <= 10; x++) {
    // Left artisan alcove (cols 1..4, rows 3..6): crisp Japanese woven tatami mats!
    if (x >= 1 && x <= 4 && y >= 3 && y <= 6) {
      let tx = 6; // interior vertical tatami weave (tile_2 at [6,0])
      if (y === 3) tx = 4;                 // uniform crisp horizontal top tatami border (tile_0)
      else if (y === 6) tx = 7;            // uniform crisp bottom brocade border (tile_3)
      wsFloor.push([x, y, 0, tx, 0]);
    } else {
      // Warm walnut workshop floorboards + subtle wood-shavings plank accents!
      const isShaving = (x === 5 && y === 6) || (x === 7 && y === 5);
      if (isShaving) wsFloor.push([x, y, 0, 4, 1]);
      else wsFloor.push([x, y, 0, ((x * 3 + y * 5) % 4 === 0) ? 1 : 0, 0]);
    }
  }
}
// Seamless grooved wooden doorway threshold [6, 9] + Bayer-dithered rain stoop fade [6, 10]!
wsFloor.push([6, 9, 0, 4, 2]);
wsFloor.push([6, 10, 0, 5, 2]);

// North walnut wall paneling (cols 1..10, rows 1..2) + rain-streaked shop window at [4..5, 1..2]!
for (let x = 1; x <= 10; x++) {
  if (x === 4 || x === 5) {
    wsWalls.push([x, 1, 0, 2 + (x - 4), 0]);
    wsWalls.push([x, 2, 0, 2 + (x - 4), 1]);
  } else {
    wsWalls.push([x, 1, 0, 0, 1]);
    wsWalls.push([x, 2, 0, 0, 2]);
  }
}
// Exact flush 14px mitered room border beams & 4 corner posts (doorway open at [6, 9]!)
wsBorder.push([0, 0, 0, 4, 3]);
wsBorder.push([11, 0, 0, 5, 3]);
wsBorder.push([0, 9, 0, 6, 3]);
wsBorder.push([11, 9, 0, 7, 3]);
for (let x = 1; x <= 10; x++) {
  wsBorder.push([x, 0, 0, 0, 3]);
  if (x !== 6) wsBorder.push([x, 9, 0, 1, 3]);
}
for (let y = 1; y <= 8; y++) {
  wsBorder.push([0, y, 0, 2, 3]);
  wsBorder.push([11, y, 0, 3, 3]);
}

const wsMap = world.maps['town-workshop'];
wsMap.tilemap = {
  tile_size: 32,
  sources: [{ id: 0, atlas: 'pl-workshop-tileset' }],
  layers: [
    { name: 'Void',   z: -7, cells: wsVoid },
    { name: 'Floor',  z: -6, cells: wsFloor },
    { name: 'Walls',  z: -5, cells: wsWalls },
    { name: 'Border', z: -4, cells: wsBorder }
  ]
};
wsMap.buildings = [];
wsMap.scenery = [
  makeProp('workshop-doormat',        'pl-ws-doormat',       null, 208, 286,  6),
  makeProp('workshop-wall-lamp-west', 'pl-office-wall-lamp', null,  48, 84, 92),
  makeProp('workshop-wall-lamp-east', 'pl-office-wall-lamp', null, 240, 84, 92),
  makeProp('workshop-pattern-board',  'pl-ws-pattern-board', null, 288, 86, 92)
];
wsMap.props = [
  makeProp('paper-supply-shelf',  'pl-ws-paper-shelf',   null,                 96, 130, 128),
  makeProp('lantern-drying-rack', 'pl-ws-drying-rack',   null,                288, 130, 128),
  makeProp('repair-bench',        'pl-ws-repair-broken', 'pl-ws-repair-fixed', 64, 222, 222, { clearFlag: 'helpedNagi' }),
  makeProp('paste-bench',         'pl-ws-paste-bench',   null,                288, 222, 222),
  makeProp('work-stool',          'pl-ws-stool',         null,                112, 222, 222),
  makeProp('customer-stool',      'pl-ws-stool',         null,                 48, 286, 285),
  makeProp('pattern-desk',        'pl-ws-pattern-desk',  null,                 96, 286, 285),
  makeProp('workshop-entry-fern', 'pl-office-plant',     null,                240, 286, 285),
  makeProp('paper-stock-basket',  'pl-ws-paper-basket',  null,                272, 286, 285),
  makeProp('side-paper-shelf',    'pl-ws-side-shelf',    null,                336, 286, 285)
];
wsMap.lights = [
  { x: 1, y: 2, radius: 2.4, power: 0.22 },
  { x: 7, y: 2, radius: 2.4, power: 0.22 },
  { x: 2, y: 6, radius: 2.0, power: 0.16 } // Warm craft glow over repair bench!
];

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('Wired pure PixelLab TileMapLayer + 1:1 buildings & craft props for Chapter 2 (town + town-workshop)!');
