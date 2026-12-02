'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTENT    = 'e:/jrpg/godot/content';
const TRAIL_SRC  = 'e:/jrpg/art-src/pixellab/ch5-trail';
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

function makeScenery(art, centerX, bottomY, depth) {
  const [w, h] = pngSize(art);
  return {
    art,
    at: [Math.round(centerX - w / 2), Math.round(bottomY - h)],
    extent: [w, h],
    depth,
    leaves: false
  };
}

const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));
const trailMap = world.maps['tower-trail'];
const W = 18, H = 18;

// ============================================================================
// 1. CLEAN WALKABLE SOLIDS:
//    - Free [5, 15] so Archive exit [3,14] -> [4,15] walks cleanly east with ZERO obstruction!
//    - Anchor SW wrought-iron lamp on [2, 15], SE mossy fallen log on [10..11, 14], NW ancient stump on [7, 4]!
// ============================================================================
trailMap.solids[15 * W + 5]  = 0;
trailMap.solids[15 * W + 2]  = 1;
trailMap.solids[14 * W + 10] = 1;
trailMap.solids[14 * W + 11] = 1;
trailMap.solids[4  * W + 7]  = 1;

// ============================================================================
// 2. NATIVE GODOT 4.7 TileMapLayer — THREE SEAMLESS CHAINED WANG ATLASES:
//    - source 0: pl-town-tileset (dark woodland base grass + organic tufts & puddles)
//    - source 1: pl-trail-moss-tileset (meandering mossy ancient stone-slab trail)
//    - source 2: pl-trail-meadow-tileset (SWEEPING MULTI-TILE CONNECTED OVERGROWN WILD GRASS & FERNS!)
// ============================================================================
const wangMossPath = loadWangLookup(path.join(TRAIL_SRC, 'trail_moss_stone-meta.json'),  0, 0);
const wangMeadow   = loadWangLookup(path.join(TRAIL_SRC, 'trail_wild_meadow-meta.json'), 0, 0);
const wangForest   = loadWangLookup(path.join(WILD_SRC,  'wild_forest-meta.json'),       0, 4);
const baseMeadow   = wangForest.get(0); // Byte-identical 457ae50c dark woodland turf!

const vCobble = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vMeadow = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));

for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    // Winding mossy stone-slab trail: Archive back door [3,14] -> Signpost [10,9] -> Western Clock Tower [12,6]
    const archiveStoop   = (vx >= 3  && vx <= 7  && vy >= 14 && vy <= 16);
    const lowerBend      = (vx >= 6  && vx <= 9  && vy >= 11 && vy <= 15);
    const midBend        = (vx >= 7  && vx <= 12 && vy >= 9  && vy <= 12);
    const upperBend      = (vx >= 9  && vx <= 14 && vy >= 7  && vy <= 10);
    const towerCourtyard = (vx >= 10 && vx <= 15 && vy >= 6  && vy <= 8);
    if (archiveStoop || lowerBend || midBend || upperBend || towerCourtyard) {
      vCobble[vy][vx] = true;
    }

    // Sweeping multi-tile connected overgrown tall-grass & fern expanses (ZERO isolated polka dots!)
    const nwWildExpanses = (vx >= 1 && vx <= 8 && vy >= 1 && vy <= 7) || (vx >= 2 && vx <= 6 && vy >= 6 && vy <= 10);
    const northBackdrop  = (vx >= 7 && vx <= 15 && vy >= 0 && vy <= 4);
    const neWildRidge    = (vx >= 14 && vx <= 18 && vy >= 1 && vy <= 5) || (vx >= 15 && vx <= 18 && vy >= 7 && vy <= 12);
    const seWildGlade    = (vx >= 9 && vx <= 17 && vy >= 12 && vy <= 17) || (vx >= 12 && vx <= 17 && vy >= 10 && vy <= 15);
    const swWildBorder   = (vx >= 0 && vx <= 3 && vy >= 8 && vy <= 11);
    if (nwWildExpanses || northBackdrop || neWildRidge || seWildGlade || swWildBorder) {
      vMeadow[vy][vx] = true;
    }
  }
}

// Keep vMeadow clear of vCobble vertices (1-vertex buffer) so BOTH Wang edges transition byte-identically to 457ae50c!
for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    let nearCobble = false;
    for (let dy = -1; dy <= 1; dy++) {
      for (let dx = -1; dx <= 1; dx++) {
        const ny = vy + dy, nx = vx + dx;
        if (ny >= 0 && ny <= H && nx >= 0 && nx <= W && vCobble[ny][nx]) nearCobble = true;
      }
    }
    if (nearCobble) vMeadow[vy][vx] = false;
  }
}

const tBase   = [];
const tMeadow = [];
const tStreet = [];
const tDetail = [];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    tBase.push([x, y, 0, baseMeadow[0], baseMeadow[1]]);

    const mm = cornerMask(vMeadow, x, y);
    if (mm > 0) {
      const mc = wangMeadow.get(mm);
      if (mc) tMeadow.push([x, y, 2, mc[0], mc[1]]);
    }

    const cm = cornerMask(vCobble, x, y);
    if (cm > 0) {
      const cc = wangMossPath.get(cm);
      if (cc) tStreet.push([x, y, 1, cc[0], cc[1]]);
    }

    // Gentle organic grass/moss accents ONLY on the narrow transitional woodland strips outside BOTH meadow & path!
    const hash = ((x * 73 + y * 139 + x * y * 19 + 17) >>> 0) % 100;
    if (cm === 0 && mm === 0 && hash < 58) {
      tDetail.push([x, y, 0, 8 + (hash % 4), (hash % 3 === 0) ? 5 : 6]);
    }
  }
}

// Rain puddles along the wet mossy stone trail
for (const [px, py] of [[4, 15], [7, 13], [8, 10], [11, 8], [13, 7]]) {
  tDetail.push([px, py, 0, 8, 7]);
}

trailMap.tilemap = {
  tile_size: 32,
  sources: [
    { id: 0, atlas: 'pl-town-tileset' },
    { id: 1, atlas: 'pl-trail-moss-tileset' },
    { id: 2, atlas: 'pl-trail-meadow-tileset' }
  ],
  layers: [
    { name: 'Terrain', z: -7, cells: tBase },
    { name: 'Meadow',  z: -6, cells: tMeadow },
    { name: 'Street',  z: -5, cells: tStreet },
    { name: 'Detail',  z: -2, cells: tDetail }
  ]
};

// ============================================================================
// 3. HERO BUILDINGS: Archive Rear + Western Gothic Clock Tower
// ============================================================================
const [arW, arH] = pngSize('pl-trail-archive-rear');
const [ctW, ctH] = pngSize('pl-trail-clocktower');
trailMap.buildings = [
  {
    id: 'trail-archive-rear',
    art: 'pl-trail-archive-rear',
    at: [Math.round(112 - arW / 2), 480 - arH],
    extent: [arW, arH],
    depth: 470
  },
  {
    id: 'trail-clocktower',
    art: 'pl-trail-clocktower',
    at: [Math.round(400 - ctW / 2), 196 - ctH],
    extent: [ctW, ctH],
    depth: 192
  }
];

// ============================================================================
// 4. INTERACTIVE & ATMOSPHERIC PROPS (ZERO path obstruction! Vintage Western iron lamps!)
// ============================================================================
trailMap.props = [
  makeProp('trail-lamp-ne', 'pl-trail-iron-lamp', null, 464, 254, 254), // [14, 7]
  makeProp('trail-sign',    'pl-trail-signpost',  null, 336, 318, 318), // [10, 9]
  makeProp('trail-lamp-sw', 'pl-trail-iron-lamp', null,  80, 508, 508)  // [2, 15]
];

// ============================================================================
// 5. LARGE CONNECTED MULTI-TILE BOTANICAL CLUSTERS & VARIED WOODLAND CANOPY!
//    Replaces repetitive small polka-dot weeds with sweeping 2-3 tile connected thickets,
//    broad wild hosta/reed sweeps, ivy root patches, ancient mossy stump & fallen mossy log!
// ============================================================================
const groundClusters = [
  // Wide 2-3 tile sweeping wild undergrowth clusters knitting trail shoulders seamlessly into the meadow!
  ['pl-trail-thicket-wide',  192, 102, 2], // Wide mossy rock & fern thicket along NW northern verge
  ['pl-trail-bramble-patch', 258, 240, 2], // Sprawling ivy, root & white night-blossom patch beside NW trail bend
  ['pl-trail-reed-cluster',  186, 352, 2], // Wide swaying forest reeds & broad hosta leaves hugging Archive east bend cleanly
  ['pl-trail-reed-cluster',  510, 228, 2], // Lush wide reeds & ferns framing NE side of Clock Tower courtyard
  ['pl-trail-bramble-patch', 502, 344, 2], // Sprawling ivy & woodland weeds along eastern flank
  ['pl-trail-thicket-wide',  496, 488, 2], // Wide mossy boulders, branches & ferns along SE woodland edge
  ['pl-trail-bramble-patch', 298, 514, 2], // Sprawling wild grass & white blooms bridging lower trail to south woods
  ['pl-trail-thicket-wide',  104, 342, 2], // Wide thicket framing behind Archive north roof edge
  // Sparingly placed small asymmetric edge connectors (ONLY 6 across entire map — zero repetition!)
  ['pl-trail-wild-grass-b',  310, 206, 2],
  ['pl-trail-wild-grass-a',  414, 346, 2],
  ['pl-trail-wild-grass-b',  326, 422, 2],
  ['pl-trail-wild-grass-a',  222, 536, 2],
  ['pl-ext-fern-a',          164, 540, 2],
  ['pl-ext-fern-b',          474, 290, 2]
];

const solidScenery = [
  // Unique Woodland Landmarks grounded on solid footprints:
  ['pl-trail-stump-ferns',   240, 162, 162], // [7, 4] Ancient moss-draped cedar stump ringed by ferns & mushrooms in NW glade!
  ['pl-trail-moss-log',      352, 474, 474], // [10..11, 14] Moss-covered fallen forest log with glowing mushrooms in SE glade!
  ['pl-ext-fern-a',          398, 482, 482],

  // Framing the Western Gothic Clock Tower solid flanks ([10, 4..5] & [14, 4..5]) seamlessly into the woods!
  ['pl-ext-bush',            334, 186, 186],
  ['pl-ext-rocks',           462, 186, 186],
  ['pl-trail-wild-grass-a',  468, 196, 196],

  // 4 Exact Interior Solid Tree Cells ([4,5], [4,8], [13,11], [14,13])!
  ['pl-ext-cedar-tall',      144, 190, 190], // [4, 5] NW mountain cedar
  ['pl-ext-maple',           144, 286, 286], // [4, 8] West forest maple
  ['pl-ext-pine-twin',       432, 382, 382], // [13, 11] SE twin pine
  ['pl-ext-cedar-tall',      464, 446, 446], // [14, 13] SE tall cedar
  ['pl-ext-hydrangea-blue',  148, 290, 290],
  ['pl-ext-hydrangea-pale',  466, 450, 450],

  // North Mountain Ridge Woodland Canopy (keeps Western Gothic Clock Tower spire proud & unobstructed!)
  ['pl-ext-cedar-tall',       32,  58,  58],
  ['pl-ext-pine-twin',       108,  60,  60],
  ['pl-ext-maple',           184,  58,  58],
  ['pl-ext-cedar-tall',      256,  60,  60],
  ['pl-ext-cypress',         312,  56,  56],
  ['pl-ext-cedar-tall',      494,  62,  62],
  ['pl-ext-pine-twin',       556,  60,  60],
  ['pl-ext-bush',             74,  68,  68],
  ['pl-ext-hydrangea-blue',  220,  68,  68],
  ['pl-ext-rocks',           286,  66,  66],
  ['pl-ext-bush',            526,  72,  72],

  // West Woodland Wall (solid cols 0..1)
  ['pl-ext-pine-twin',        28, 126, 126],
  ['pl-ext-hydrangea-pale',   50, 134, 134],
  ['pl-ext-cedar-tall',       28, 220, 220],
  ['pl-ext-cypress',          30, 290, 290],
  ['pl-ext-bush',             52, 296, 296],
  ['pl-ext-cedar-tall',       18, 356, 356],
  ['pl-ext-hydrangea-blue',   20, 474, 474],
  ['pl-ext-pine-twin',        18, 540, 540],

  // East Woodland Wall (solid col 17)
  ['pl-ext-cypress',         560, 126, 126],
  ['pl-ext-cedar-tall',      560, 218, 218],
  ['pl-ext-maple',           560, 316, 316],
  ['pl-ext-pine-twin',       560, 408, 408],
  ['pl-ext-cedar-tall',      560, 496, 496],
  ['pl-ext-bush',            546, 526, 526],

  // South Foreground Woodland Framing (solid row 17!)
  ['pl-ext-cedar-tall',       40, 576, 576],
  ['pl-ext-hydrangea-pale',  112, 574, 574],
  ['pl-ext-pine-twin',       212, 576, 576],
  ['pl-ext-maple',           296, 576, 576],
  ['pl-ext-hydrangea-blue',  368, 574, 574],
  ['pl-ext-cedar-tall',      444, 576, 576],
  ['pl-ext-pine-twin',       528, 576, 576]
];

trailMap.scenery = [...groundClusters, ...solidScenery].map(([art, cx, by, d]) => makeScenery(art, cx, by, d));

// ============================================================================
// 6. WARM RAIN-NIGHT LIGHTING
// ============================================================================
trailMap.lights = [
  { x: 14.0, y: 6.4,  radius: 2.8, power: 0.24 },
  { x: 2.1,  y: 14.4, radius: 2.8, power: 0.24 },
  { x: 3.0,  y: 13.6, radius: 2.5, power: 0.19 },
  { x: 12.0, y: 4.2,  radius: 3.4, power: 0.25 }
];

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_CH5_TOWER_TRAIL_V3_OK', {
  layers: trailMap.tilemap.layers.map(l => `${l.name}:${l.cells.length}`),
  buildings: trailMap.buildings.length,
  props: trailMap.props.length,
  scenery: trailMap.scenery.length,
  lights: trailMap.lights.length
});
