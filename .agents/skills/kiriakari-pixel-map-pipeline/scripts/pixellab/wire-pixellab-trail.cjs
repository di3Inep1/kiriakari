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

// ============================================================================
// WIRE maps["tower-trail"] (18x18 钟楼林间小径) — NATIVE GODOT 4.7 TileMapLayer!
// Uses bespoke mossy forest stone-slab Wang tileset (pl-trail-moss-tileset, source 1)
// chained directly onto our byte-identical rain-night mountain forest grass (pl-town-tileset, source 0)!
// ============================================================================
const wangMossPath = loadWangLookup(path.join(TRAIL_SRC, 'trail_moss_stone-meta.json'), 0, 0);
const wangForest   = loadWangLookup(path.join(WILD_SRC,  'wild_forest-meta.json'),      0, 4);

const W = 18, H = 18;
const vForest = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
const vCobble = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));

for (let vy = 0; vy <= H; vy++) {
  for (let vx = 0; vx <= W; vx++) {
    // 1. Raised mossy mountain cedar woodland framing north ridge, side woods & interior groves
    //    Kept cleanly clear of the mossy stone path footprint so Wang meadow transitions are 100% seamless!
    const northRidge = vy <= 3 || (vy <= 4 && vx <= 8);
    const westWood   = vx <= 2 || (vx <= 5 && vy >= 4 && vy <= 9);
    const eastWood   = vx >= 16 || (vx >= 14 && vy >= 11 && vy <= 15);
    const southWood  = vy >= 17 || (vy >= 16 && vx >= 9);
    if (northRidge || westWood || eastWood || southWood) {
      vForest[vy][vx] = true;
    }

    // 2. Winding ancient moss-crevice mountain stone-slab trail: Archive rear exit [3,14] -> Signpost [10,9] -> Clock Tower [12,6]
    const archiveStoop   = (vx >= 3  && vx <= 7  && vy >= 14 && vy <= 16); // Outside Archive rear door & SW stone lantern
    const lowerBend      = (vx >= 6  && vx <= 9  && vy >= 11 && vy <= 15); // Curves northeast past Archive east gable
    const midBend        = (vx >= 7  && vx <= 12 && vy >= 9  && vy <= 12); // Passes old Clock Tower trail signpost [10,9]
    const upperBend      = (vx >= 9  && vx <= 14 && vy >= 7  && vy <= 10); // Approaches Clock Tower clearing
    const towerCourtyard = (vx >= 10 && vx <= 15 && vy >= 6  && vy <= 8);  // Clock Tower porch [12,6] & NE stone lantern [14,7]
    if (archiveStoop || lowerBend || midBend || upperBend || towerCourtyard) {
      vCobble[vy][vx] = true;
      vForest[vy][vx] = false;
    }
  }
}

const tBase = [];
const tStreet = [];
const tDetail = [];

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    const fm = cornerMask(vForest, x, y);
    const fc = wangForest.get(fm) || wangForest.get(0);
    tBase.push([x, y, 0, fc[0], fc[1]]);

    const cm = cornerMask(vCobble, x, y);
    if (cm > 0) {
      const cc = wangMossPath.get(cm);
      if (cc) tStreet.push([x, y, 1, cc[0], cc[1]]);
    }

    // Feathered forest grass tufts & woodland fern accents strictly outside paved stone!
    const hash = ((x * 73 + y * 139 + x * y * 19) >>> 0) % 100;
    if (cm === 0) {
      if (fm === 0 && hash < 48) tDetail.push([x, y, 0, 8 + (hash % 4), 5]);
      else if (fm === 15 && hash < 54) tDetail.push([x, y, 0, 8 + (hash % 4), 6]);
    }
  }
}

// Shimmering rain puddles on the wet mossy stone trail!
for (const [px, py] of [[4, 15], [7, 13], [8, 10], [11, 8], [13, 7]]) {
  tDetail.push([px, py, 0, 8, 7]);
}

const trailMap = world.maps['tower-trail'];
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
// HERO BUILDINGS:
// 1. Archive Rear Building ([0..5, 11..14], back doorway dead-center on col 3 -> centerX=112, bottomY=480, depth=470!)
// 2. Clock Tower Entrance ([10..14, 4..5], arched door dead-center on col 12 -> centerX=400, bottomY=196, depth=192!)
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
// INTERACTIVE & ATMOSPHERIC PROPS (anchored flush to exact solid cells!)
// ============================================================================
trailMap.props = [
  makeProp('trail-lamp-ne', 'pl-shrine-toro',    null, 464, 254, 254), // [14, 7] Stone trail lantern by Clock Tower
  makeProp('trail-sign',    'pl-trail-signpost', null, 336, 318, 318), // [10, 9] "十三刻钟楼" wooden signpost
  makeProp('trail-lamp-sw', 'pl-shrine-toro',    null, 176, 510, 510)  // [5, 15] Stone trail lantern by Archive exit
];

// ============================================================================
// RAIN-NIGHT MOUNTAIN FOREST SCENERY (100% on solid cells & outer perimeter!)
// ============================================================================
const scenerySpec = [
  // 4 Exact Interior Solid Tree Cells ([4,5], [4,8], [13,11], [14,13])!
  ['pl-ext-cedar-tall',     144, 190, 190], // [4, 5] NW mountain cedar
  ['pl-ext-maple',          144, 286, 286], // [4, 8] West forest maple
  ['pl-ext-pine-twin',      432, 382, 382], // [13, 11] SE twin pine
  ['pl-ext-cedar-tall',     464, 446, 446], // [14, 13] SE tall cedar
  // Subtle ferns & hydrangeas nestled right at interior tree roots (inside solid cells!)
  ['pl-ext-fern-a',         144, 194, 194],
  ['pl-ext-hydrangea-blue', 148, 290, 290],
  ['pl-ext-fern-b',         430, 386, 386],
  ['pl-ext-hydrangea-pale', 466, 450, 450],

  // North Mountain Ridge Canopy (strictly y=0..1 solid cells — keeps Clock Tower upper gable clean!)
  ['pl-ext-cedar-tall',      32,  58,  58],
  ['pl-ext-pine-twin',      108,  60,  60],
  ['pl-ext-maple',          184,  58,  58],
  ['pl-ext-cedar-tall',     256,  60,  60],
  ['pl-ext-cypress',        320,  58,  58],
  ['pl-ext-cedar-tall',     492,  62,  62],
  ['pl-ext-pine-twin',      556,  60,  60],
  // Subtle bushes & rocks tucked along north solid ridge [0..1]
  ['pl-ext-bush',            76,  66,  66],
  ['pl-ext-hydrangea-blue', 220,  66,  66],
  ['pl-ext-rocks',          288,  64,  64],

  // West Woodland Wall (solid cols 0..1)
  ['pl-ext-pine-twin',       28, 126, 126], // [0..1, 3]
  ['pl-ext-hydrangea-pale',  48, 134, 134],
  ['pl-ext-cedar-tall',      28, 220, 220], // [0..1, 6]
  ['pl-ext-cypress',         30, 290, 290], // [0..1, 8]
  ['pl-ext-bush',            52, 294, 294],
  ['pl-ext-cedar-tall',      18, 356, 356], // [0, 10] west of Archive
  ['pl-ext-hydrangea-blue',  20, 476, 476], // [0, 14] SW corner of Archive
  ['pl-ext-pine-twin',       18, 540, 540], // [0, 16]

  // East Woodland Wall (solid col 17)
  ['pl-ext-cypress',        560, 126, 126], // [17, 3]
  ['pl-ext-cedar-tall',     560, 218, 218], // [17, 6]
  ['pl-ext-hydrangea-blue', 554, 256, 256], // [17, 7]
  ['pl-ext-maple',          560, 316, 316], // [17, 9]
  ['pl-ext-pine-twin',      560, 408, 408], // [17, 12]
  ['pl-ext-cedar-tall',     560, 496, 496], // [17, 15]
  ['pl-ext-bush',           548, 524, 524],

  // South Foreground Woodland Framing (solid row 17!)
  ['pl-ext-cedar-tall',      40, 576, 576],
  ['pl-ext-hydrangea-pale', 112, 574, 574],
  ['pl-ext-pine-twin',      212, 576, 576],
  ['pl-ext-maple',          296, 576, 576],
  ['pl-ext-hydrangea-blue', 368, 574, 574],
  ['pl-ext-cedar-tall',     444, 576, 576],
  ['pl-ext-pine-twin',      528, 576, 576]
];

trailMap.scenery = scenerySpec.map(([art, cx, by, d]) => makeScenery(art, cx, by, d));

// ============================================================================
// WARM RAIN-NIGHT FOREST TRAIL LIGHTING
// ============================================================================
trailMap.lights = [
  { x: 14.0, y: 7.0,  radius: 2.8, power: 0.24 }, // NE stone trail lantern
  { x: 5.0,  y: 15.0, radius: 2.8, power: 0.24 }, // SW stone trail lantern by Archive exit
  { x: 3.0,  y: 13.6, radius: 2.6, power: 0.20 }, // Archive rear warm porch lamp & arched library windows
  { x: 12.0, y: 4.5,  radius: 3.2, power: 0.23 }  // Clock Tower 23:59 glowing dial & arched entrance
];

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_CH5_TOWER_TRAIL_OK', {
  layers: trailMap.tilemap.layers.map(l => `${l.name}:${l.cells.length}`),
  buildings: trailMap.buildings.length,
  props: trailMap.props.length,
  scenery: trailMap.scenery.length,
  lights: trailMap.lights.length
});
