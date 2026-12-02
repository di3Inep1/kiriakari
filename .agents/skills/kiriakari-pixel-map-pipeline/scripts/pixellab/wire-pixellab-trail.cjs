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
// 1. UPDATE SOLIDS FOR CLEAN, UNOBSTRUCTED ARCHIVE EXIT + GROUNDED MOSSY LOG:
//    - Free [5, 15] so walking east out of Archive rear door [3,14] / spawn [4,15] is 100% wide open!
//    - Anchor SW wrought-iron lamp cleanly on [2, 15] (just west of Archive door, never blocking path!)
//    - Anchor SE moss-covered fallen forest log cleanly on [10, 14] & [11, 14] (off-trail mossy clearing)
// ============================================================================
trailMap.solids[15 * W + 5]  = 0;
trailMap.solids[15 * W + 2]  = 1;
trailMap.solids[14 * W + 10] = 1;
trailMap.solids[14 * W + 11] = 1;

// ============================================================================
// 2. NATIVE GODOT 4.7 TileMapLayer — SEAMLESS CONTINUOUS OVERGROWN WOODLAND FLOOR!
//    NO sunken hollow/cliff moat (vForest step removed)! Continuous dark rain-night woodland turf
//    densely textured with moss, grass blades & forest-floor undergrowth right up to the mossy stone trail!
// ============================================================================
const wangMossPath = loadWangLookup(path.join(TRAIL_SRC, 'trail_moss_stone-meta.json'), 0, 0);
const wangForest   = loadWangLookup(path.join(WILD_SRC,  'wild_forest-meta.json'),      0, 4);
const baseMeadow   = wangForest.get(0); // Seamless 457ae50c dark woodland meadow grass!

const vCobble = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));

for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    // Organic winding mossy stone-slab trail: Archive back door [3,14] -> Signpost [10,9] -> Western Clock Tower [12,6]
    const archiveStoop   = (vx >= 3  && vx <= 7  && vy >= 14 && vy <= 16);
    const lowerBend      = (vx >= 6  && vx <= 9  && vy >= 11 && vy <= 15);
    const midBend        = (vx >= 7  && vx <= 12 && vy >= 9  && vy <= 12);
    const upperBend      = (vx >= 9  && vx <= 14 && vy >= 7  && vy <= 10);
    const towerCourtyard = (vx >= 10 && vx <= 15 && vy >= 6  && vy <= 8);
    if (archiveStoop || lowerBend || midBend || upperBend || towerCourtyard) {
      vCobble[vy][vx] = true;
    }
  }
}

const tBase   = [];
const tStreet = [];
const tDetail = [];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    // Continuous flat woodland meadow ground everywhere — ZERO artificial sunken hollow!
    tBase.push([x, y, 0, baseMeadow[0], baseMeadow[1]]);

    const cm = cornerMask(vCobble, x, y);
    if (cm > 0) {
      const cc = wangMossPath.get(cm);
      if (cc) tStreet.push([x, y, 1, cc[0], cc[1]]);
    }

    // Rich overgrown grass blades, moss patches & forest needles across ~90% of off-path woodland ground!
    // Outer woodland gets dense dark mossy floor foliage [8..11, 6]; pathside clearings mix grass tufts [8..11, 5] & moss!
    const hash = ((x * 73 + y * 139 + x * y * 19 + 17) >>> 0) % 100;
    const isOuter = (x <= 4 || x >= 14 || y <= 4 || y >= 15);
    if (cm === 0) {
      if (isOuter && hash < 92) {
        tDetail.push([x, y, 0, 8 + (hash % 4), (hash % 3 === 0) ? 5 : 6]);
      } else if (hash < 86) {
        tDetail.push([x, y, 0, 8 + (hash % 4), (hash % 2 === 0) ? 5 : 6]);
      }
    }
  }
}

// Subtle rain puddles tucked naturally along the mossy stone path
for (const [px, py] of [[4, 15], [7, 13], [8, 10], [11, 8], [13, 7]]) {
  tDetail.push([px, py, 0, 8, 7]);
}

trailMap.tilemap = {
  tile_size: 32,
  sources: [
    { id: 0, atlas: 'pl-town-tileset' },
    { id: 1, atlas: 'pl-trail-moss-tileset' }
  ],
  layers: [
    { name: 'Terrain', z: -7, cells: tBase },
    { name: 'Street',  z: -5, cells: tStreet },
    { name: 'Detail',  z: -2, cells: tDetail }
  ]
};

// ============================================================================
// 3. HERO BUILDINGS:
//    - Archive Rear Building ([0..5, 11..14], back doorway dead-center on col 3 -> centerX=112, bottomY=480)
//    - Western Gothic Clock Tower ([10..14, 4..5], Gothic arched double door dead-center on col 12 -> centerX=400, bottomY=196)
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
  makeProp('trail-lamp-ne', 'pl-trail-iron-lamp', null, 464, 254, 254), // [14, 7] Western wrought-iron lamp beside Clock Tower
  makeProp('trail-sign',    'pl-trail-signpost',  null, 336, 318, 318), // [10, 9] "十三刻钟楼" wooden signpost
  makeProp('trail-lamp-sw', 'pl-trail-iron-lamp', null,  80, 508, 508)  // [2, 15] Western wrought-iron lamp neatly WEST of Archive door!
];

// ============================================================================
// 5. LUSH OVERGROWN ROADSIDE WILD WEEDS, FERNS, MOSSY LOG & RAIN-NIGHT WOODLAND CANOPY!
//    - Low ankle-high wild grass/weed/fern tufts (depth = 2, BELOW Mio's feet so Mio steps cleanly past them!)
//      tightly hug BOTH borders of the mossy stone trail -> natural "杂草丛生" overgrown transition!
//    - Tall trees, bushes, fallen mossy log & hydrangeas strictly on solid footprints & outer woods!
// ============================================================================
const roadsideWeeds = [
  // West edge of mossy stone trail (hugging the outer mossy verge cleanly, never inside walking lane!)
  ['pl-trail-wild-grass-b', 186, 366, 2],
  ['pl-trail-wild-grass-a', 194, 326, 2],
  ['pl-trail-wild-grass-b', 224, 290, 2],
  ['pl-trail-wild-grass-a', 258, 254, 2],
  ['pl-ext-fern-a',         290, 224, 2],
  // East edge of mossy stone trail (hugging outer mossy border!)
  ['pl-trail-wild-grass-b', 494, 250, 2],
  ['pl-trail-wild-grass-a', 482, 294, 2],
  ['pl-trail-wild-grass-b', 420, 340, 2],
  ['pl-trail-wild-grass-a', 384, 376, 2],
  ['pl-trail-wild-grass-b', 332, 418, 2],
  ['pl-trail-wild-grass-a', 298, 462, 2],
  ['pl-trail-wild-grass-b', 274, 504, 2],
  ['pl-trail-wild-grass-a', 228, 534, 2],
  ['pl-ext-fern-b',         162, 540, 2], // South verge below Archive porch (clear of Mio's spawn [4,15]!)
  // Rich overgrown wild grass & ferns filling NW & SE woodland glades (eliminates every empty patch!)
  ['pl-trail-wild-grass-a', 206, 154, 2],
  ['pl-trail-wild-grass-b', 256, 128, 2],
  ['pl-trail-wild-grass-a', 292, 166, 2],
  ['pl-ext-fern-a',         222, 214, 2],
  ['pl-trail-wild-grass-b', 186, 250, 2],
  ['pl-trail-wild-grass-a', 112, 318, 2],
  ['pl-trail-wild-grass-b',  96, 248, 2],
  ['pl-ext-fern-b',          98, 174, 2],
  ['pl-trail-wild-grass-a', 392, 444, 2],
  ['pl-trail-wild-grass-b', 316, 494, 2],
  ['pl-trail-wild-grass-a', 418, 496, 2],
  ['pl-ext-fern-a',         498, 344, 2],
  ['pl-trail-wild-grass-b', 514, 408, 2],
  ['pl-trail-wild-grass-a', 494, 492, 2],
  ['pl-ext-fern-b',         496, 166, 2],
  ['pl-trail-wild-grass-a', 518, 206, 2]
];

const solidScenery = [
  // Framing the Western Gothic Clock Tower solid flanks ([10, 4..5] & [14, 4..5]) seamlessly into the woods!
  ['pl-ext-bush',           334, 186, 186],
  ['pl-trail-wild-grass-b', 326, 198, 198],
  ['pl-ext-rocks',          462, 186, 186],
  ['pl-trail-wild-grass-a', 470, 198, 198],

  // Grounded Mossy Fallen Forest Log on solid cells [10..11, 14] in SE glade (unobstructed showcase!)
  ['pl-trail-moss-log',     352, 474, 474],
  ['pl-trail-wild-grass-b', 318, 484, 484],
  ['pl-ext-fern-a',         396, 480, 480],

  // 4 Exact Interior Solid Tree Cells ([4,5], [4,8], [13,11], [14,13])!
  ['pl-ext-cedar-tall',     144, 190, 190], // [4, 5] NW mountain cedar
  ['pl-ext-maple',          144, 286, 286], // [4, 8] West forest maple
  ['pl-ext-pine-twin',      432, 382, 382], // [13, 11] SE twin pine
  ['pl-ext-cedar-tall',     464, 446, 446], // [14, 13] SE tall cedar
  // Lush wild bushes, ferns & hydrangeas nestled at interior tree trunks
  ['pl-trail-wild-grass-a', 142, 198, 198],
  ['pl-ext-hydrangea-blue', 148, 290, 290],
  ['pl-trail-wild-grass-b', 432, 388, 388],
  ['pl-ext-hydrangea-pale', 466, 450, 450],

  // North Mountain Ridge Woodland Canopy (keeps Western Gothic Clock Tower spire proud & unobstructed!)
  ['pl-ext-cedar-tall',      32,  58,  58],
  ['pl-ext-pine-twin',      108,  60,  60],
  ['pl-ext-maple',          184,  58,  58],
  ['pl-ext-cedar-tall',     256,  60,  60],
  ['pl-ext-cypress',        312,  56,  56],
  ['pl-ext-cedar-tall',     494,  62,  62],
  ['pl-ext-pine-twin',      556,  60,  60],
  ['pl-ext-bush',            74,  68,  68],
  ['pl-ext-hydrangea-blue', 220,  68,  68],
  ['pl-ext-rocks',          286,  66,  66],
  ['pl-ext-bush',           526,  72,  72],

  // West Woodland Wall (solid cols 0..1)
  ['pl-ext-pine-twin',       28, 126, 126],
  ['pl-ext-hydrangea-pale',  50, 134, 134],
  ['pl-ext-cedar-tall',      28, 220, 220],
  ['pl-ext-cypress',         30, 290, 290],
  ['pl-ext-bush',            52, 296, 296],
  ['pl-ext-cedar-tall',      18, 356, 356],
  ['pl-ext-hydrangea-blue',  20, 474, 474],
  ['pl-ext-pine-twin',       18, 540, 540],

  // East Woodland Wall (solid col 17)
  ['pl-ext-cypress',        560, 126, 126],
  ['pl-ext-cedar-tall',     560, 218, 218],
  ['pl-ext-maple',          560, 316, 316],
  ['pl-ext-pine-twin',      560, 408, 408],
  ['pl-ext-cedar-tall',     560, 496, 496],
  ['pl-ext-bush',           546, 526, 526],

  // South Foreground Woodland Framing (solid row 17!)
  ['pl-ext-cedar-tall',      40, 576, 576],
  ['pl-ext-hydrangea-pale', 112, 574, 574],
  ['pl-ext-pine-twin',      212, 576, 576],
  ['pl-ext-maple',          296, 576, 576],
  ['pl-ext-hydrangea-blue', 368, 574, 574],
  ['pl-ext-cedar-tall',     444, 576, 576],
  ['pl-ext-pine-twin',      528, 576, 576]
];

trailMap.scenery = [...roadsideWeeds, ...solidScenery].map(([art, cx, by, d]) => makeScenery(art, cx, by, d));

// ============================================================================
// 6. WARM RAIN-NIGHT LIGHTING (aligned cleanly to moved SW iron lamp [2, 15] & Western Clock Tower!)
// ============================================================================
trailMap.lights = [
  { x: 14.0, y: 6.4,  radius: 2.8, power: 0.24 }, // NE wrought-iron gas lamp
  { x: 2.1,  y: 14.4, radius: 2.8, power: 0.24 }, // SW wrought-iron gas lamp beside Archive door
  { x: 3.0,  y: 13.6, radius: 2.5, power: 0.19 }, // Archive rear warm porch lamp & library windows
  { x: 12.0, y: 4.2,  radius: 3.4, power: 0.25 }  // Western Gothic Clock Tower 23:59 clock face & glowing lancet windows
];

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_CH5_TOWER_TRAIL_V2_OK', {
  layers: trailMap.tilemap.layers.map(l => `${l.name}:${l.cells.length}`),
  buildings: trailMap.buildings.length,
  props: trailMap.props.length,
  scenery: trailMap.scenery.length,
  lights: trailMap.lights.length
});
