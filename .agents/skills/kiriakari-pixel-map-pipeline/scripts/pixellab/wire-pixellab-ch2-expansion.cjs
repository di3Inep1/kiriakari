'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTENT = 'e:/jrpg/godot/content';
const ROOMS_SRC = 'e:/jrpg/art-src/pixellab/ch2/rooms';
const WORLD_PATH = path.join(CONTENT, 'world.json');

function pngSize(name) {
  const buf = fs.readFileSync(path.join(CONTENT, name + '.png'));
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}

function makeProp(id, art, variant, centerX, bottomY, depth, extra = {}) {
  const [w, h] = pngSize(art);
  const at = [Math.round(centerX - w / 2), Math.round(bottomY - h)];
  return Object.assign({ id, art, variant: variant || art, at, extent: [w, h], depth }, extra);
}

function makeRoomMap(slug, atlasName, spritePrefix, extraSolids, lights) {
  const W = 9, H = 10;
  const solids = Array(W * H).fill(1);
  // Open 7x6 interior floor (cols 1..7, rows 2..7) + south doorway [4, 8]
  for (let y = 2; y <= 7; y++) {
    for (let x = 1; x <= 7; x++) solids[y * W + x] = 0;
  }
  solids[8 * W + 4] = 0;
  for (const [sx, sy] of extraSolids) solids[sy * W + sx] = 1;

  // 9x10 native TileMapLayer cells (1:1 slice of the 288x320 room atlas)
  const cells = [];
  for (let y = 0; y < H; y++) {
    for (let x = 0; x < W; x++) cells.push([x, y, 0, x, y]);
  }

  const meta = JSON.parse(fs.readFileSync(path.join(ROOMS_SRC, slug, 'meta.json'), 'utf8'));
  const props = meta.sprites.map((s) => {
    const art = spritePrefix + s.idx;
    const [w, h] = pngSize(art);
    return {
      id: `${slug}-p${s.idx}`,
      art,
      variant: art,
      at: [s.x + 16, s.y + 16],
      extent: [w, h],
      depth: s.foot + 16
    };
  });

  return {
    width: W,
    height: H,
    spawn: [4, 7],
    solids,
    gates: [],
    lights,
    water: [],
    buildings: [],
    scenery: [],
    props,
    tilemap: {
      tile_size: 32,
      sources: [{ id: 0, atlas: atlasName }],
      layers: [
        { name: 'Void',  z: -7, cells: [[0, 0, 0, 0, 0]] },
        { name: 'Floor', z: -6, cells },
        { name: 'Walls', z: -5, cells: [] }
      ]
    }
  };
}

function focusCenter(cells) {
  let sx = 0, sy = 0;
  for (const [x, y] of cells) { sx += x; sy += y; }
  const cx = sx / cells.length, cy = sy / cells.length;
  return [Math.round((cx + 0.5) * 32 * 100) / 100, Math.round((cy + 0.92) * 32 * 100) / 100];
}

function objDef(id, name, action, mark, cells, extra = {}) {
  return Object.assign({
    id, name, action, mark,
    x: cells[0][0], y: cells[0][1],
    cells,
    focusAt: focusCenter(cells)
  }, extra);
}

const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));

// ============================================================================
// 1. FIX ALL BIDIRECTIONAL MAP TRANSITION ARRIVAL POINTS & NATURAL FACINGS
// ============================================================================
const arrivals = {
  station:       { from: { town: [23, 18] },                                                    facing: { town: 3 } },
  town:          { from: { station: [3, 14], shrine: [18, 4], archive: [32, 14], river: [19, 22] }, facing: { station: 2, shrine: 0, archive: 1, river: 3 } },
  shrine:        { from: { town: [14, 21] },                                                    facing: { town: 3 } },
  archive:       { from: { town: [10, 15], 'tower-trail': [16, 5] },                            facing: { town: 3, 'tower-trail': 1 } },
  'tower-trail': { from: { archive: [4, 15], tower: [12, 7] },                                  facing: { archive: 2, tower: 0 } },
  tower:         { from: { 'tower-trail': [4, 13], river: [14, 13] },                           facing: { 'tower-trail': 3, river: 3 } },
  river:         { from: { town: [3, 11], tower: [32, 11] },                                    facing: { town: 2, tower: 1 } }
};
for (const [zid, cfg] of Object.entries(arrivals)) {
  world.story.zones[zid].arrivalFrom = cfg.from;
  world.story.zones[zid].arrivalFacing = cfg.facing;
}

// ============================================================================
// 2. UPGRADE maps["town"] & story.zones["town"]:
//    - Open all 4 house doorways ([7,8], [26,8], [8,23], [27,23]) for walk-in entry!
//    - Seal outer south forest/embankment flanks so SW & SE cobblestone lanes form genuine chokepoints!
//    - Place natural Present-only hillside landslides at lane chokepoints ([13,23..24] & [23,23..24])!
//    - Move Echo red-thread basket indoors into town-east-home ([6,6])!
// ============================================================================
const tm = world.maps['town'];
for (const [dx, dy] of [[7, 8], [26, 8], [8, 23], [27, 23], [31, 10]]) {
  tm.solids[dy * tm.width + dx] = 0;
}
// Seal outer west forest hedge, SW rocky bank, SE cedar embankment & far-east canal thicket
for (let y = 20; y <= 24; y++) {
  for (let x = 1; x <= 4; x++) tm.solids[y * tm.width + x] = 1;
  for (let x = 32; x <= 33; x++) tm.solids[y * tm.width + x] = 1;
}
for (let y = 20; y <= 22; y++) {
  for (let x = 12; x <= 13; x++) tm.solids[y * tm.width + x] = 1;
  for (let x = 22; x <= 25; x++) tm.solids[y * tm.width + x] = 1;
}
// Ensure the entire SW lane [5..16, 24] & [12..16, 23] and SE lane [21..31, 24] & [21..25, 23] are cleanly open!
for (let x = 5; x <= 16; x++) tm.solids[24 * tm.width + x] = 0;
for (let x = 12; x <= 16; x++) tm.solids[23 * tm.width + x] = 0;
for (let x = 21; x <= 31; x++) tm.solids[24 * tm.width + x] = 0;
for (let x = 21; x <= 25; x++) tm.solids[23 * tm.width + x] = 0;

tm.gates = [
  { id: 'sw-rockslide', phase: 'present', cells: [[13, 23], [13, 24]] },
  { id: 'se-rockslide', phase: 'present', cells: [[23, 23], [23, 24]] }
];

// Clean any legacy single doorstep tiles (full seamless Wang cobblestone lanes now lead straight to both doors!)
const stLayer = tm.tilemap.layers.find((l) => l.name === 'Structure');
if (stLayer) {
  stLayer.cells = stLayer.cells.filter(([x, y]) => !((x === 8 && y === 24) || (x === 27 && y === 24)));
}

// Natural Present-only hillside rockslides cascading down from the rocky garden banks onto the SW & SE cobblestone lanes!
tm.props = tm.props.filter((p) => !p.id.startsWith('sw-rockslide') && !p.id.startsWith('se-rockslide') && p.id !== 'thread-basket');
tm.props.push(
  makeProp('sw-rockslide-top', 'pl-ext-boulder', null, 430, 766, 766, { phase: 'present' }),
  makeProp('sw-rockslide-mid', 'pl-ext-rocks',   null, 444, 782, 782, { phase: 'present' }),
  makeProp('sw-rockslide-bot', 'pl-ext-boulder', null, 428, 800, 800, { phase: 'present' }),
  makeProp('se-rockslide-top', 'pl-ext-boulder', null, 750, 766, 766, { phase: 'present' }),
  makeProp('se-rockslide-mid', 'pl-ext-rocks',   null, 738, 784, 784, { phase: 'present' }),
  makeProp('se-rockslide-bot', 'pl-ext-boulder', null, 754, 800, 800, { phase: 'present' })
);

// Add warm doorway glow lights for the 3 newly enterable town houses!
tm.lights = tm.lights.filter((l) => !l.doorTag);
tm.lights.push(
  { x: 26, y: 8.2,  radius: 1.9, power: 0.14, doorTag: 'east' },
  { x: 8,  y: 23.2, radius: 1.9, power: 0.14, doorTag: 'sw' },
  { x: 27, y: 23.2, radius: 1.9, power: 0.15, doorTag: 'se' }
);

// Update town story objects (3 new house doors + 2 natural Present-only lane rockslides; basket moved indoors to town-east-home!)
const tz = world.story.zones['town'];
tz.links = [...new Set([...(tz.links || []), 'town-workshop', 'town-east-home', 'town-sw-home', 'town-se-shop'])];
const removeIds = new Set(['east-home-door', 'sw-home-door', 'se-shop-door', 'sw-rockslide', 'se-rockslide', 'basket']);
tz.objects = tz.objects.filter((o) => !removeIds.has(o.id));
tz.objects.push(
  objDef('east-home-door', '进入东檐民居', 'go-town-east-home', 'exit', [[26, 8]]),
  objDef('sw-home-door',   '进入南侧民居', 'go-town-sw-home',   'exit', [[8, 23]]),
  objDef('se-shop-door',   '进入东南小铺', 'go-town-se-shop',   'exit', [[27, 23]]),
  objDef('sw-rockslide',   '落石断开的小路', 'sw-rockslide',    'inspect', [[13, 23], [13, 24]], {
    phase: 'present',
    sceneText: '暴雨夜从山侧滑落的山石断开了通往南侧民居的石路。用引灯照回过去，也许能看见路面完好通行的样子。'
  }),
  objDef('se-rockslide',   '落石断开的小路', 'se-rockslide',    'inspect', [[23, 23], [23, 24]], {
    phase: 'present',
    sceneText: '暴雨落下的山石与旧木断开了通往东南小铺的石路。打开引灯回到祭典当夜，石路或许还是完好的。'
  })
);

// ============================================================================
// 3. WIRE THE 3 NEW PIXELLAB SMALL ROOMS (town-east-home, town-sw-home, town-se-shop)
// ============================================================================
world.maps['town-east-home'] = makeRoomMap(
  'town-east-home', 'pl-room-east-tileset', 'pl-re-',
  [[1, 2], [2, 2], [1, 4], [3, 4], [4, 4], [5, 4], [7, 4], [6, 6], [7, 7]],
  [{ x: 7, y: 7, radius: 2.8, power: 0.22 }, { x: 4, y: 4, radius: 2.2, power: 0.14 }]
);
world.maps['town-east-home'].props.push(
  makeProp('thread-basket', 'pl-town-basket-full', 'pl-town-basket-empty', 208, 220, 220, { clearFlag: 'threadTaken', echoVariant: true })
);
world.story.zones['town-east-home'] = {
  name: '东檐民居',
  reading: 'EAST EAVE PARLOR',
  sub: '旧日的折纸与红线，仍留在矮桌旁。',
  atlas: [1, 2],
  spawn: [4, 7],
  parent: 'town',
  returnAt: [26, 9],
  links: ['town'],
  objects: [
    objDef('basket', '屋里的针线篮', 'basket', 'inspect', [[6, 6]], {
      support: 'thread-basket',
      focusOffset: { x: 0, y: -0.35 }
    }),
    objDef('east-crane-table', '矮木桌上的折纸', 'east-crane-table', 'inspect', [[3, 4], [4, 4], [5, 4]], {
      sceneText: '矮桌上摆着一只空木框，桌边留着折过红纸的细痕。用引灯照一照，也许还能看见那夜桌前的影子。'
    }),
    objDef('east-thread-chest', '旧木柜与针线箱', 'eastHouseNote', 'inspect', [[1, 2], [2, 2]]),
    objDef('east-floor-lamp', '靠窗纸灯', 'east-floor-lamp', 'inspect', [[7, 7]], {
      sceneText: '地上的纸灯早已熄灭，雨声正敲着北面的木窗。从窗缝望去，通往南侧两间屋子的石路好像被落石断开了。'
    }),
    objDef('east-exit', '回到灯见街', 'go-town', 'exit', [[4, 8]])
  ]
};

world.maps['town-sw-home'] = makeRoomMap(
  'town-sw-home', 'pl-room-sw-tileset', 'pl-rsw-',
  [[1, 2], [2, 2], [4, 2], [5, 2], [2, 4], [3, 4], [2, 5], [3, 5], [7, 4], [7, 5], [7, 7]],
  [{ x: 4.5, y: 2, radius: 2.4, power: 0.20 }, { x: 2.5, y: 4.5, radius: 2.2, power: 0.16 }]
);
world.story.zones['town-sw-home'] = {
  name: '南侧民居',
  reading: 'SOUTH WATCHMAN HOME',
  sub: '守夜人离去时，旧名簿仍留在桌上。',
  atlas: [1, 3],
  spawn: [4, 7],
  parent: 'town',
  returnAt: [8, 24],
  links: ['town'],
  objects: [
    objDef('sw-roster-desk', '旧书桌与灯名簿', 'townRoster', 'inspect', [[4, 2], [5, 2]]),
    objDef('sw-kettle', '旧水壶', 'sw-kettle', 'inspect', [[2, 4], [3, 4], [2, 5], [3, 5]], {
      sceneText: '铁壶早已熄火，地上的石火台只剩潮气的旧痕，屋主走得很急。'
    }),
    objDef('sw-cabinet', '旧木柜与挂画', 'sw-cabinet', 'inspect', [[1, 2], [2, 2]], {
      sceneText: '木柜旁挂着一张画着山川与小舟的旧画，纸面仍带着潮气。'
    }),
    objDef('sw-exit', '回到灯见街', 'go-town', 'exit', [[4, 8]])
  ]
};

world.maps['town-se-shop'] = makeRoomMap(
  'town-se-shop', 'pl-room-se-tileset', 'pl-rse-',
  [[1, 2], [2, 2], [1, 3], [2, 3], [3, 2], [4, 2], [5, 2], [3, 3], [4, 3], [5, 3], [7, 2], [7, 3], [2, 5], [3, 5], [3, 6], [6, 5], [6, 6], [1, 6], [2, 6], [1, 7], [2, 7]],
  [{ x: 2, y: 1.2, radius: 2.4, power: 0.20 }, { x: 7, y: 2.5, radius: 2.5, power: 0.22 }]
);
world.story.zones['town-se-shop'] = {
  name: '东南小铺',
  reading: 'LANTERN & PAPER SHOP',
  sub: '木门后收着灯纸、碗碟与未说完的话。',
  atlas: [1, 4],
  spawn: [4, 7],
  parent: 'town',
  returnAt: [27, 24],
  links: ['town'],
  objects: [
    objDef('se-shop-counter', '小铺木柜台', 'shopMemo', 'inspect', [[3, 3], [4, 3], [5, 3]]),
    objDef('se-lantern-rack', '旧灯纸木架', 'se-lantern-rack', 'inspect', [[1, 3], [2, 3]], {
      sceneText: '架上放着一束束灯纸与未糊完的竹骨，落了薄薄一层水气。'
    }),
    objDef('se-stools', '矮木椅与旧碟', 'se-stools', 'inspect', [[2, 5], [3, 5], [3, 6]], {
      sceneText: '几张矮木椅靠在柜台前，雨夜里静得只剩屋檐落水声。'
    }),
    objDef('se-exit', '回到灯见街', 'go-town', 'exit', [[4, 8]])
  ]
};

// Update existing Ch2 clues so all references point to indoor town-east-home basket!
world.story.clues.repairRecipe.text = '先用红线绑稳灯骨，再用清水调开干米糊，薄薄刷在破纸边缘。针线篮收在东侧民居屋里；主街南边的石井备有干净的水罐，糨糊台就在制灯铺东侧。';
world.story.clues.festivalNotice.text = '七月十六日，灯见祭。制灯铺在主街西侧，取水到街南石井；散落的针线请送回东侧民居屋里的篮子。月见神社沿主街往北。请为每盏灯写下一个不愿忘记的名字。';

// ============================================================================
// 4. ADD THE 3 NEW JOURNAL CLUES & ECHO SCENERY STORIES
// ============================================================================
world.story.clues.eastHouseNote = {
  title: '东檐民居的便笺',
  place: '东檐民居 · 回忆',
  presentText: '柜门半开，针线箱里只剩空轴。纸角字迹已经褪去，用引灯照一照吧。',
  text: '抽屉里留着灯见街居民撤离前的便笺：「栞刚来借走最后一束红线，说要先替凪婆婆修好主街的灯。剩下的散线都收在屋里的针线篮里。」'
};
world.story.clues.townRoster = {
  title: '灯见街名簿',
  place: '南侧民居 · 回忆',
  presentText: '书桌上的旧名簿被雨水浸潮，页角的记录模糊不清。用引灯照一照，看看那一夜的字迹。',
  text: '墨迹渐渐清晰：「暴雨将至，栞逐门敲响，把备用灯一一交到街上人家手里。东檐、南屋与东南小铺都已乘上末班车。只有她自己提灯折返了神社与书库。」'
};
world.story.clues.shopMemo = {
  title: '东南小铺的留条',
  place: '东南小铺 · 回忆',
  presentText: '柜台上倒扣着几只素净的旧碗与水壶，纸条上的字已褪去。点亮引灯看看吧。',
  text: '留条写着：「祭典前夜，栞来取走了最后剩下的防潮灯纸，托我们转告凪婆婆——干米糊用街南石井的清水就能调开。若妹妹回来，请替她留一盏最亮的灯。」'
};

Object.assign(world.story.sceneryEcho, {
  'east-crane-table': '暖黄灯光里，两人的手正在矮桌前折红纸鹤。姐姐把一只折歪翅膀的纸鹤挂去门外屋檐，轻声说：「风停以前，就让它替我们看路。」',
  'east-floor-lamp':  '窗外街灯一盏接一盏亮起。姐姐回头笑了笑：「等祭典开始，整条灯见街都会像河一样发光。」',
  'sw-kettle':        '铁壶轻响着水气。门外传来急响的钟声与敲门声，屋里的人连碗碟都没来得及收，便提着灯赶往车站。',
  'sw-cabinet':       '画角留着一行小字：「先见月，后见山，再望川上舟——祭典的歌谣，也是雾里不迷路的先后。」',
  'se-lantern-rack':  '架上的旧纸灯半数都写着街上人家的名字。最底层夹着一盏没写完的红纸灯，纸边只描了一个小小的「澪」字。',
  'se-stools':        '两只小碟里放着分了一半的米饼。姐姐把大一点的那半递了过来：「先分着咬一口，才好走完回家的路。」'
});

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('Wired bidirectional transitions, phase-gated town landslides, and all 3 PixelLab village rooms into world.json!');
