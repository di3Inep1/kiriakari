'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTENT = 'e:/jrpg/godot/content';
const EXT_SRC = 'e:/jrpg/art-src/pixellab/station-exterior';
const WORLD_PATH = path.join(CONTENT, 'world.json');

function pngSize(name) {
  const buf = fs.readFileSync(path.join(CONTENT, name + '.png'));
  // PNG IHDR starts at byte 16: 4-byte width, 4-byte height big-endian
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}

function loadWangLookup(metaFile, offsetAx, offsetAy) {
  const j = JSON.parse(fs.readFileSync(path.join(EXT_SRC, metaFile), 'utf8'));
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

// ============================================================================
// 1. WIRE maps["station-office"] (14x11) — PURE GODOT 4.7 TileMapLayer + 1:1 Props!
// ============================================================================
const offVoid = [];
const offFloor = [];
const offWalls = [];
const offBorder = [];

for (let y = 0; y < 11; y++) {
  for (let x = 0; x < 14; x++) {
    offVoid.push([x, y, 0, 2, 2]); // Midnight void [2, 2]
  }
}
// Interior walnut floorboards (cols 1..12, rows 3..8) + outdoor wet slate flagstones ([5..6, 9..10])
for (let y = 3; y <= 8; y++) {
  for (let x = 1; x <= 12; x++) {
    const alt = (x + y) % 3 === 0 ? 1 : 0;
    offFloor.push([x, y, 0, alt, 0]);
  }
}
for (let y = 9; y <= 10; y++) {
  for (let x = 5; x <= 6; x++) offFloor.push([x, y, 0, 3, 2]);
}
// North walnut wall paneling (cols 1..12, rows 1..2), overridden by window1 [2..3, 1..2] & window2 [6..7, 1..2]!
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
// Room timber border beams & 4 corner caps!
offBorder.push([0, 0, 0, 4, 3]);   // NW corner
offBorder.push([13, 0, 0, 5, 3]);  // NE corner
offBorder.push([0, 9, 0, 6, 3]);   // SW corner
offBorder.push([13, 9, 0, 7, 3]);  // SE corner
for (let x = 1; x <= 12; x++) {
  offBorder.push([x, 0, 0, 0, 3]); // Top beam
  if (x !== 5 && x !== 6) offBorder.push([x, 9, 0, 1, 3]); // South beam (open at doorway 5..6!)
}
for (let y = 1; y <= 8; y++) {
  offBorder.push([0, y, 0, 2, 3]);  // Left beam
  offBorder.push([13, y, 0, 3, 3]); // Right beam
}

function makeProp(id, art, variant, centerX, bottomY, depth, extra = {}) {
  const [w, h] = pngSize(art);
  const at = [Math.round(centerX - w / 2), Math.round(bottomY - h)];
  return Object.assign({ id, art, variant: variant || art, at, extent: [w, h], depth }, extra);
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
  makeProp('doormat',    'pl-office-doormat',    null, 192, 302, 6),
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

// Ensure office-route cells stay tightened to [[10,2],[11,2]]
const routeObj = world.story.zones['station-office'].objects.find(o => o.id === 'office-route');
if (routeObj) routeObj.cells = [[10, 2], [11, 2]];

// ============================================================================
// 2. WIRE maps["station"] (32x22) — PURE PIXELLAB WANG AUTOTILED TileMapLayer!
// ============================================================================
const wangStone   = loadWangLookup('grass_stone-meta.json',   0, 0);
const wangBallast = loadWangLookup('grass_ballast-meta.json', 4, 0);
const wangForest  = loadWangLookup('grass_forest-meta.json',  0, 4);

const W = 32, H = 22;
// Corner grids (33 x 23) for Wang autotiling
const vForest = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vBallast = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vStone = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));

for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    // Deep cedar forest floor around outer left/right/north borders + organic south hillside patches
    if (vx <= 2 || vx >= 30 || vy <= 2 || (vy >= 17 && (vx <= 6 || (vx >= 11 && vx <= 15) || vx >= 28))) {
      vForest[vy][vx] = true;
    }
    // Railway track gravel ballast bed: cols 10..32, rows 3..5
    if (vx >= 10 && vx <= 32 && vy >= 3 && vy <= 5) {
      vBallast[vy][vx] = true;
    }
    // Elevated wet indigo-slate station platform: cols 2..30, rows 6..13 (+ threshold [22..25, 13..14])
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
const stPlatform = [];
const stStructure = [];
const stDetail = [];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    // Base Layer: Grass <-> Forest Wang tiles everywhere!
    const fm = cornerMask(vForest, x, y);
    const fc = wangForest.get(fm) || wangForest.get(0);
    stBase.push([x, y, 0, fc[0], fc[1]]);

    // Track Ballast Wang transition where ballast > 0
    const bm = cornerMask(vBallast, x, y);
    if (bm > 0) {
      const bc = wangBallast.get(bm);
      if (bc) stPlatform.push([x, y, 0, bc[0], bc[1]]);
    }

    // Raised Stone Platform Wang transition where stone > 0
    const sm = cornerMask(vStone, x, y);
    if (sm > 0) {
      const sc = wangStone.get(sm);
      if (sc) stPlatform.push([x, y, 0, sc[0], sc[1]]);
    }
  }
}

// Structure Layer: Strictly 0-deg Horizontal Railway Rails, Yellow Safety Curb, & 90-deg Vertical Stone Staircase!
// In pl-station-tileset.png [4..7, 4..7]:
//   Rails: [4..7, 4] (tiles 0,1,2,3 -> wait: let's check exact row placement of _0.._15!)
//   Look at pl-station-tileset.png we just inspected visually via read_file:
//     (4..7, 4) = horizontal steel railway rails & wooden sleepers!
//     (4..7, 5) = horizontal stone platform coping + yellow safety strip!
//     (4, 6) = vertical 90-deg stone stair LEFT curb, (5, 6) = stair CENTER treads, (6, 6) = stair RIGHT curb, (7, 6) = wet stair treads!
//     (4, 7) = stone puddle, (5, 7) = grass puddle, (6..7, 7) = dark gravel ballast!
for (let x = 11; x < 32; x++) {
  stStructure.push([x, 3, 0, 6 + (x % 2), 7]); // upper gravel bed row 3
  stStructure.push([x, 4, 0, 4 + ((x - 11) % 4), 4]); // crisp 0-deg horizontal rails + sleepers row 4!
}
for (let x = 11; x <= 29; x++) {
  stStructure.push([x, 5, 0, 4 + ((x - 11) % 4), 5]); // crisp 0-deg stone coping + yellow tactile strip row 5!
}
// Strictly 90.000-deg Dead-Vertical South Stone Staircase: cols 22..24, rows 14..21!
for (let y = 14; y <= 21; y++) {
  stStructure.push([22, y, 0, 4, 6]); // Left stone curb + step
  stStructure.push([23, y, 0, 5, 6]); // Center stone treads (uniform; wet-tread tile read as a glitch)
  stStructure.push([24, y, 0, 6, 6]); // Right stone curb + step
}
// Detail Layer: Native 32x32 rain-rippled stone puddles & grass puddles!
for (const [px, py] of [[5, 10], [14, 9], [19, 11], [25, 9]]) stDetail.push([px, py, 0, 4, 7]);


const stMap = world.maps['station'];
stMap.tilemap = {
  tile_size: 32,
  sources: [{ id: 0, atlas: 'pl-station-tileset' }],
  layers: [
    { name: 'Terrain',   z: -6, cells: stBase },
    { name: 'Platform',  z: -5, cells: stPlatform },
    { name: 'Structure', z: -4, cells: stStructure },
    { name: 'Detail',    z: -3, cells: stDetail }
  ]
};

// Buildings, Scenery (trees, hydrangeas, rocks, modular iron railing, clock, sign, bench, lanterns), & Stateful/Y-Sort Props!
const [shW, shH] = pngSize('pl-station-house');
stMap.buildings = [
  { id: 'station-house', art: 'pl-station-house', at: [64, 256 - shH], extent: [shW, shH], depth: 248 }
];

const stScenery = [];
// South wrought-iron railing bays along row 13 (Y bottom = 448), cleanly flanking [22..24, 13] gate & tucked behind outer cedars!
const [rlW, rlH] = pngSize('pl-ext-railing');
for (let x = 52; x + rlW <= 706; x += rlW - 3) {
  stScenery.push({ id: 'rail-l-' + x, art: 'pl-ext-railing', at: [x, 448 - rlH], extent: [rlW, rlH], depth: 440 });
}
for (let x = 798; x + rlW <= 980; x += rlW - 3) {
  stScenery.push({ id: 'rail-r-' + x, art: 'pl-ext-railing', at: [x, 448 - rlH], extent: [rlW, rlH], depth: 440 });
}
// Lush rain-beaded hydrangeas & mossy hillside boulders
for (const [id, cx, by, dp] of [
  ['hydra-n1', 148,  88,  88], ['hydra-n2', 300,  90,  90], ['hydra-n3', 748,  90,  90],
  ['hydra-s1',  64, 492, 492], ['hydra-s2', 644, 494, 494], ['hydra-s3', 864, 494, 494]
]) stScenery.push(makeProp(id, 'pl-ext-hydrangea', null, cx, by, dp));

for (const [id, cx, by, dp] of [
  ['rock-1', 248, 566, 566], ['rock-2', 490, 610, 610], ['rock-3', 636, 668, 668], ['rock-4', 884, 654, 654], ['rock-5', 908, 86, 86]
]) stScenery.push(makeProp(id, 'pl-ext-rock', null, cx, by, dp));

// Towering rain-drenched cedar forest borders (north mist line + left cols 0..1 + right cols 30..31 overlapping outer railing ends!)
for (const [id, cx, by, dp] of [
  ['cedar-n1',  88,  86,  86], ['cedar-n2', 224,  84,  84], ['cedar-n3', 420,  86,  86], ['cedar-n4', 580,  84,  84], ['cedar-n5', 830,  86,  86],
  ['cedar-l1',  28, 128, 128], ['cedar-l2',  24, 248, 248], ['cedar-l3',  28, 368, 368], ['cedar-l4',  26, 468, 468], ['cedar-l5',  30, 596, 596], ['cedar-l6',  24, 698, 698],
  ['cedar-r1', 996, 128, 128], ['cedar-r2',1000, 248, 248], ['cedar-r3', 996, 368, 368], ['cedar-r4', 998, 468, 468], ['cedar-r5', 994, 596, 596], ['cedar-r6',1000, 698, 698]
]) stScenery.push(makeProp(id, 'pl-ext-cedar', null, cx, by, dp));

// Exact integer-tile platform landmarks + twin symmetrical wooden path lanterns!
stScenery.push(makeProp('bench',     'pl-ext-bench',   null, 144, 286, 284));
stScenery.push(makeProp('buffer',    'pl-ext-buffer',  null, 368, 186, 186));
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
console.log('Wired pure PixelLab TileMapLayer + 1:1 props for station-office and station into world.json!');
