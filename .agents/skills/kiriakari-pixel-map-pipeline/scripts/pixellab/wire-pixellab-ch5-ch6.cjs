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
// PART 1: SCENE 12/13 — tower (旧钟楼内部, 19x16)
//   Strictly updates ONLY maps.tower visual tilemap/props/lights (NEVER touches user's story text!)
// ============================================================================
{
  const tVoid   = [];
  const tFloor  = [];
  const tWalls  = [];
  const tBorder = [];

  for (let y = 0; y < 16; y++)
    for (let x = 0; x < 19; x++) tVoid.push([x, y, 0, 7, 1]);

  // Chamber Gothic slate flagstone floor (cols 2..16, rows 5..13) + central 3x3 inlaid brass clockwork medallion [8..10, 8..10]!
  for (let y = 5; y <= 13; y++) {
    for (let x = 2; x <= 16; x++) {
      if (x >= 8 && x <= 10 && y >= 8 && y <= 10) {
        const mx = x - 8, my = y - 8;
        if (my === 0)      tFloor.push([x, y, 0, 3 + mx, 0]);
        else if (my === 1) tFloor.push([x, y, 0, 2 + mx, 2]);
        else               tFloor.push([x, y, 0, 5 + mx, 2]);
      } else if (x === 2 || x === 16 || y === 5 || y === 13) {
        tFloor.push([x, y, 0, 2, 0]); // Dark slate perimeter border tiles
      } else {
        tFloor.push([x, y, 0, ((x * 3 + y * 5) % 4 === 0) ? 1 : 0, 0]);
      }
    }
  }
  // Two south arched stone doorway thresholds ([4, 14] to tower-trail, [14, 14] to river) + Bayer wet stoop fades!
  for (const dx of [4, 14]) {
    tFloor.push([dx, 14, 0, 0, 2]);
    tFloor.push([dx, 15, 0, 1, 2]);
  }

  // Monumental 4-row Western Gothic Stone & Dark Red-Brick North Wall (cols 2..16, rows 1..4)
  for (let x = 2; x <= 16; x++) {
    tWalls.push([x, 1, 0, 0, 1]); // Row 1: Upper ashlar cornice
    const isArchBay = (x === 4 || x === 5 || x === 13 || x === 14);
    tWalls.push([x, 2, 0, isArchBay ? 4 : 1, 1]); // Row 2: Dark red-brick + Gothic blind stone arches
    tWalls.push([x, 3, 0, 2, 1]); // Row 3: Carved stone dado rail + lower ashlar
    tWalls.push([x, 4, 0, 3, 1]); // Row 4: Heavy stone plinth baseboard
  }

  // Flush 14px mitered dark stone perimeter beams & 4 corner posts (cols 1..17, rows 0..14)
  tBorder.push([1,  0,  0, 4, 3]); // NW
  tBorder.push([17, 0,  0, 5, 3]); // NE
  tBorder.push([1,  14, 0, 6, 3]); // SW
  tBorder.push([17, 14, 0, 7, 3]); // SE
  for (let x = 2; x <= 16; x++) {
    tBorder.push([x, 0, 0, 0, 3]);
    if (x !== 4 && x !== 14) tBorder.push([x, 14, 0, 1, 3]);
  }
  for (let y = 1; y <= 13; y++) {
    tBorder.push([1,  y, 0, 2, 3]);
    tBorder.push([17, y, 0, 3, 3]);
  }

  const towerMap = world.maps['tower'];
  towerMap.tilemap = {
    tile_size: 32,
    sources: [{ id: 0, atlas: 'pl-tower-tileset' }],
    layers: [
      { name: 'Void',   z: -6, cells: tVoid },
      { name: 'Floor',  z: -4, cells: tFloor },
      { name: 'Walls',  z: -3, cells: tWalls },
      { name: 'Border', z: -1, cells: tBorder }
    ]
  };
  towerMap.buildings = [];
  towerMap.scenery = [];

  // All Bespoke 1:1 PixelLab Gothic Clock Chamber Props anchored flush to exact solid footprints!
  towerMap.props = [
    // Tall Gothic Arched Leaded-Glass Rainy Night Window centered high on the north stone wall ([8..10, 1..3])
    makeProp('clockwork-window',        'pl-tower-rose-window',       null, 304, 118,  64),
    // Monumental Stateful Clockwork Engine Core ([7..11, 5], center 304, bottomY=192 -> switches stopped -> lit on solved="tower"!)
    makeProp('clockwork-engine',        'pl-tower-clockwork-stopped', 'pl-tower-clockwork-lit', 304, 192, 192, { solved: 'tower' }),
    // Vertical Iron-Caged Counterweight Chain Shaft & Bronze Chime Pipes ([13, 3..4] behind weights rack)
    makeProp('clockwork-chain-guard',   'pl-tower-chain-column',      null, 432, 160, 140),
    // Clockmaker's Tool Cubby ([2..3, 6], center 96, bottomY=222)
    makeProp('clockwork-tool-cubby',    'pl-tower-tool-cubby',        null,  96, 222, 222),
    // Spare Graduated Counterweights Rack with Red Anti-Slip Cord ([13, 6], center 432, bottomY=222)
    makeProp('clock-spare-weight',      'pl-tower-weights-rack',      null, 432, 222, 222),
    // Clockmaker's Repair Workbench ([3..4, 8], center 128, bottomY=286)
    makeProp('clockwork-service-bench', 'pl-tower-service-bench',     null, 128, 286, 286),
    // Keeper's Reading Lectern Podium ([6, 8], center 208, bottomY=286)
    makeProp('clockwork-notes',         'pl-tower-notes-podium',      null, 208, 286, 286),
    // Warm Brass Wall Sconces framing the tall Gothic stone walls!
    makeProp('tower-entry-lamp',        'pl-office-wall-lamp',        null,  80, 124, 124),
    makeProp('tower-service-lamp',      'pl-office-wall-lamp',        null, 176, 124, 124),
    makeProp('tower-east-lamp',         'pl-office-wall-lamp',        null, 496, 124, 124)
  ];

  // Rich atmospheric lighting (ambient brass sconces + dramatic golden awakening burst when clockwork solves!)
  towerMap.lights = [
    { x: 2.0,  y: 3.1,  radius: 2.4, power: 0.18 },
    { x: 5.0,  y: 3.1,  radius: 2.4, power: 0.18 },
    { x: 15.0, y: 3.1,  radius: 2.4, power: 0.18 },
    { x: 6.0,  y: 7.4,  radius: 1.9, power: 0.16 }, // Keeper's lectern warm reading clip-lamp
    { x: 4.0,  y: 13.6, radius: 2.0, power: 0.12 }, // SW doorway subtle glow
    { x: 14.0, y: 13.6, radius: 2.0, power: 0.12 }, // SE river doorway subtle glow
    { x: 9.0,  y: 4.8,  radius: 4.2, power: 0.52, clockwork: true }, // Awakened golden clockwork core!
    { x: 13.0, y: 5.6,  radius: 2.1, power: 0.22, clockwork: true }
  ];
}

// ============================================================================
// PART 2: SCENE 13/13 — river (渡灯桥河畔 · 大结局, 36x20)
//   Preserves river.solids & river.water (138 cells for WaterShimmer!) 100% untouched!
// ============================================================================
{
  const wangMeadow = loadWangLookup(path.join(TRAIL_SRC, 'trail_wild_meadow-meta.json'), 0, 0);
  const wangForest = loadWangLookup(path.join(WILD_SRC,  'wild_forest-meta.json'),       0, 4);
  const baseMeadow = wangForest.get(0); // Byte-identical 457ae50c rain-night meadow turf!

  const W = 36, H = 20;
  // Sweeping multi-tile wild grass & fern bands across North (rows 0..4) and South (rows 17..19) riverbanks!
  const vMeadow = Array.from({ length: H + 1 }, () => Array(W + 1).fill(false));
  for (let vy = 0; vy <= H; vy++) {
    for (let vx = 0; vx <= W; vx++) {
      const northWild = (vy >= 0 && vy <= 4) && !(vx >= 16 && vx <= 20 && vy >= 2);
      const southWild = (vy >= 17 && vy <= 20);
      if (northWild || southWild) vMeadow[vy][vx] = true;
    }
  }

  const rBase   = [];
  const rMeadow = [];
  const rBridge = [];
  const rDetail = [];

  for (let y = 0; y < H; y++) {
    for (let x = 0; x < W; x++) {
      // 1. North & South Woodland Riverbank Ground (rows 0..4 and rows 17..19)
      if (y <= 4 || y >= 17) {
        rBase.push([x, y, 0, baseMeadow[0], baseMeadow[1]]);
        const mm = cornerMask(vMeadow, x, y);
        if (mm > 0) {
          const mc = wangMeadow.get(mm);
          if (mc) rMeadow.push([x, y, 1, mc[0], mc[1]]);
        }
        const h = ((x * 59 + y * 131 + 13) >>> 0) % 100;
        if (mm === 0 && h < 52) rDetail.push([x, y, 0, 8 + (h % 4), 5]);
      }
      // 2. Row 5: Mossy Cut-Stone North Riverbank Embankment (except [17..19, 5] Stone Memorial Pier!)
      else if (y === 5) {
        if (x >= 17 && x <= 19) {
          rBase.push([x, y, 2, x === 17 ? 5 : (x === 19 ? 6 : 4), 0]);
        } else {
          rBase.push([x, y, 2, (x % 2), 3]);
        }
      }
      // 3. Rows 6..7: Northern Midnight Mist-River Water (except [17..19] Memorial Pier Causeway!)
      else if (y === 6 || y === 7) {
        if (x >= 17 && x <= 19) {
          rBridge.push([x, y, 2, x === 17 ? 5 : (x === 19 ? 6 : 4), 0]);
        } else {
          rBase.push([x, y, 2, (y === 6) ? 2 : 3, 2]);
        }
      }
      // 4. Row 8: North Bridge Vermilion-Mahogany Parapet Railing (open at [17..19] for Memorial Pier!)
      else if (y === 8) {
        if (x >= 17 && x <= 19) {
          rBridge.push([x, y, 2, 4, 0]);
        } else {
          rBridge.push([x, y, 2, (x % 2 === 0) ? 1 : 0, 1]);
        }
      }
      // 5. Rows 9..12: Wide 4-row Carved Stone 渡灯桥 Deck!
      else if (y >= 9 && y <= 12) {
        let ax = ((x * 3 + y * 5) % 4 === 0) ? 1 : 0;
        if (y === 9)       ax = 2;
        else if (y === 12) ax = 3;
        else if (y === 10 || y === 11) ax = (x % 3 === 0) ? 7 : (((x + y) % 2 === 0) ? 0 : 1);
        rBridge.push([x, y, 2, ax, 0]);
      }
      // 6. Row 13: South Bridge Vermilion-Mahogany Parapet Railing!
      else if (y === 13) {
        rBridge.push([x, y, 2, (x % 2 === 0) ? 3 : 2, 1]);
      }
      // 7. Rows 14..15: Southern Midnight Mist-River Water!
      else if (y === 14 || y === 15) {
        rBase.push([x, y, 2, (y === 14) ? 2 : 3, 2]);
      }
      // 8. Row 16: Mossy Cut-Stone South Riverbank Embankment Lip!
      else if (y === 16) {
        rBase.push([x, y, 2, 2 + (x % 2), 3]);
      }
    }
  }

  const riverMap = world.maps['river'];
  riverMap.tilemap = {
    tile_size: 32,
    sources: [
      { id: 0, atlas: 'pl-town-tileset' },
      { id: 1, atlas: 'pl-trail-meadow-tileset' },
      { id: 2, atlas: 'pl-river-tileset' }
    ],
    layers: [
      { name: 'Terrain', z: -7, cells: rBase },
      { name: 'Meadow',  z: -6, cells: rMeadow },
      { name: 'Bridge',  z: -5, cells: rBridge },
      { name: 'Detail',  z: -2, cells: rDetail }
    ]
  };
  riverMap.buildings = [];

  // All Bridge Lantern Pillars, Giboshi End Finials, Memorial Name Stele & Floating River Lanterns (灯笼流)!
  const rProps = [
    // Memorial Name Stele centered cleanly on northern pier tip [17..19, 3..4] (centerX=592, bottomY=164)
    makeProp('river-name-stone', 'pl-river-name-stele', null, 592, 164, 164),

    // 8 Ornate Glowing Bridge Festival Lantern Pillars on exact solid parapet cells!
    makeProp('crossing-lamp-4-8',   'pl-river-bridge-lamp', null,  144, 286, 286),
    makeProp('crossing-lamp-12-8',  'pl-river-bridge-lamp', null,  400, 286, 286),
    makeProp('crossing-lamp-24-8',  'pl-river-bridge-lamp', null,  784, 286, 286),
    makeProp('crossing-lamp-32-8',  'pl-river-bridge-lamp', null, 1040, 286, 286),
    makeProp('crossing-lamp-4-13',  'pl-river-bridge-lamp', null,  144, 446, 446),
    makeProp('crossing-lamp-12-13', 'pl-river-bridge-lamp', null,  400, 446, 446),
    makeProp('crossing-lamp-24-13', 'pl-river-bridge-lamp', null,  784, 446, 446),
    makeProp('crossing-lamp-32-13', 'pl-river-bridge-lamp', null, 1040, 446, 446),

    // 6 Brass Giboshi Railing End Finials (left posts face right, right posts face left!)
    makeProp('crossing-end-1-8',   'pl-river-post-left',  null,   48, 286, 286),
    makeProp('crossing-end-16-8',  'pl-river-post-right', null,  528, 286, 286),
    makeProp('crossing-end-20-8',  'pl-river-post-left',  null,  656, 286, 286),
    makeProp('crossing-end-34-8',  'pl-river-post-right', null, 1104, 286, 286),
    makeProp('crossing-end-1-13',  'pl-river-post-left',  null,   48, 446, 446),
    makeProp('crossing-end-34-13', 'pl-river-post-right', null, 1104, 446, 446)
  ];

  // 12 Glowing Floating Paper River Lanterns (灯笼流) drifting peacefully across the mist-river water!
  const waterLanternCoords = [
    [96, 224], [248, 240], [344, 218], [468, 236], [708, 222], [860, 238], [976, 218],
    [164, 488], [326, 500], [568, 492], [752, 486], [948, 498]
  ];
  waterLanternCoords.forEach(([lx, ly], idx) => {
    rProps.push(makeProp(`river-lantern-${idx}`, 'pl-river-floating-lantern', null, lx, ly, ly));
  });
  riverMap.props = rProps;

  // Lush Rain-Night Riverbank Scenery — 100% strictly anchored on solid riverbank rows (0..4 & 17..19)!
  // NEVER touches water rows (6..7, 14..15) so "plants stay on land" test passes 100%!
  const rScenery = [
    // Sacred Moonlit Weeping Night Sakura framing the Memorial Name Stele [17..19, 3..4] on the north bank!
    ['pl-shrine-sakura-west',  506, 136, 136],
    ['pl-shrine-sakura-east',  678, 136, 136],
    ['pl-ext-hydrangea-blue',  532, 152, 152],
    ['pl-ext-hydrangea-pale',  652, 152, 152],

    // North Riverbank Graceful Weeping Willows, Cedars, Pines, Hydrangeas & Wild Reeds (rows 0..4)
    ['pl-ext-cedar-tall',       44, 128, 128],
    ['pl-river-willow',        154, 144, 144],
    ['pl-trail-reed-cluster',  228, 152, 152],
    ['pl-ext-pine-twin',       286, 124, 124],
    ['pl-ext-hydrangea-blue',  344, 148, 148],
    ['pl-river-willow',        418, 146, 146],
    ['pl-trail-bramble-patch',  94, 150, 150],
    ['pl-ext-maple',           198,  84,  84],
    ['pl-ext-cedar-tall',      366,  86,  86],
    ['pl-ext-cedar-tall',      756,  88,  88],
    ['pl-river-willow',        774, 146, 146],
    ['pl-ext-hydrangea-pale',  846, 150, 150],
    ['pl-ext-pine-twin',       906, 126, 126],
    ['pl-trail-reed-cluster',  964, 152, 152],
    ['pl-river-willow',       1038, 144, 144],
    ['pl-ext-cedar-tall',     1116, 128, 128],

    // South Riverbank Foreground Weeping Willows, Cedars, Hydrangeas & Wild Reeds (rows 17..19!)
    ['pl-ext-cedar-tall',       52, 628, 628],
    ['pl-trail-reed-cluster',  128, 566, 566],
    ['pl-river-willow',        218, 620, 620],
    ['pl-ext-hydrangea-pale',  310, 586, 586],
    ['pl-ext-maple',           404, 628, 628],
    ['pl-trail-bramble-patch', 488, 576, 576],
    ['pl-river-willow',        586, 626, 626],
    ['pl-ext-hydrangea-blue',  676, 588, 588],
    ['pl-ext-pine-twin',       768, 628, 628],
    ['pl-trail-reed-cluster',  856, 568, 568],
    ['pl-river-willow',        952, 622, 622],
    ['pl-ext-hydrangea-pale', 1034, 588, 588],
    ['pl-ext-cedar-tall',     1104, 628, 628]
  ];
  riverMap.scenery = rScenery.map(([art, cx, by, d]) => makeScenery(art, cx, by, d));

  // Warm Finale Bridge Lanterns + Ethereal Memorial Stele Glow + Soft Floating River Lantern Pools!
  riverMap.lights = [
    { x: 4,  y: 8,  radius: 2.5, power: 0.24, bridge: true },
    { x: 12, y: 8,  radius: 2.5, power: 0.24, bridge: true },
    { x: 24, y: 8,  radius: 2.5, power: 0.24, bridge: true },
    { x: 32, y: 8,  radius: 2.5, power: 0.24, bridge: true },
    { x: 4,  y: 13, radius: 2.5, power: 0.24, bridge: true },
    { x: 12, y: 13, radius: 2.5, power: 0.24, bridge: true },
    { x: 24, y: 13, radius: 2.5, power: 0.24, bridge: true },
    { x: 32, y: 13, radius: 2.5, power: 0.24, bridge: true },
    // Ambient warm golden glow pools across the floating river lanterns & Shiori's reunion spot!
    { x: 18.0, y: 4.0,  radius: 2.8, power: 0.18 }, // Memorial Name Stele soft glow
    { x: 26.0, y: 11.0, radius: 3.0, power: 0.20 }, // Shiori holding her glowing lantern on the east bridge!
    { x: 7.8,  y: 7.2,  radius: 1.8, power: 0.14 },
    { x: 14.6, y: 7.2,  radius: 1.8, power: 0.14 },
    { x: 26.8, y: 7.2,  radius: 1.8, power: 0.14 },
    { x: 10.2, y: 15.2, radius: 1.8, power: 0.14 },
    { x: 23.5, y: 15.0, radius: 1.8, power: 0.14 }
  ];
}

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_CH5_TOWER_AND_CH6_RIVER_OK', {
  towerLayers: world.maps.tower.tilemap.layers.map(l => `${l.name}:${l.cells.length}`),
  towerProps: world.maps.tower.props.length,
  riverLayers: world.maps.river.tilemap.layers.map(l => `${l.name}:${l.cells.length}`),
  riverProps: world.maps.river.props.length,
  riverScenery: world.maps.river.scenery.length
});
