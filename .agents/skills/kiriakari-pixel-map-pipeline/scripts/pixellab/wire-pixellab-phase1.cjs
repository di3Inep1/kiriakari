'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTENT    = 'e:/jrpg/godot/content';
const WORLD_PATH = path.join(CONTENT, 'world.json');
const SHED_META  = 'e:/jrpg/art-src/pixellab/phase1-expansion/shed-room/meta.json';

function pngSize(name) {
  const buf = fs.readFileSync(path.join(CONTENT, name + '.png'));
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}

const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));

// ============================================================================
// 1. CHARACTERS & CLUE TEXT UPDATES (Add #4 Asumi 裱纸匠 + update rescueRoute!)
// ============================================================================
world.story.characters.asumi = { name: '阿澄', portrait: 4 };
world.story.clues.rescueRoute = {
  title: '七年前的送灯路线',
  place: '阿澄 · 东南旧灯铺',
  text: '包裹里是栞没来得及送到的防潮灯芯。阿澄在旧路线图上指出：北边月见神社保存印钥，东边书库留下祭典记录，再往后才能抵达钟楼。她还低声提起，祭典前夜栞曾私下多要走一盏没有署名的白纸灯。'
};

// ============================================================================
// 2. UPDATE maps["station"] & story.zones["station"]
//    - Remove abrupt outdoor tool-chest [28..29, 10]
//    - Place orthographic railway maintenance shed on east platform [26..29, 8..10] with door at [27, 10]
//    - Move east streetlamp [27, 8] -> [24, 8]
//    - Unify waiting bench [3..5, 8] to sit-to-trigger + Echo-only ghostly miko apparition on right seat!
// ============================================================================
const stMap = world.maps['station'];
const stW = stMap.width; // 32
const setStSolid = (x, y, val) => { stMap.solids[y * stW + x] = val; };

// Clear old east lamp [27, 8] and old outdoor chest [28..29, 10]
setStSolid(27, 8, 0);
setStSolid(28, 10, 0);
setStSolid(29, 10, 0);
// New east lamp at [24, 8]
setStSolid(24, 8, 1);
// New station maintenance shed footprint [26..29, 8..10] (doorway interactable at [27, 10], arrival at [27, 11]!)
for (let y = 8; y <= 10; y++) {
  for (let x = 26; x <= 29; x++) setStSolid(x, y, 1);
}

// Add shed building cleanly to maps.station.buildings
const [shW, shH] = pngSize('pl-ext-station-shed');
stMap.buildings = (stMap.buildings || []).filter(b => b.id !== 'station-shed-bldg');
stMap.buildings.push({
  id: 'station-shed-bldg',
  art: 'pl-ext-station-shed',
  at: [Math.round(896 - shW / 2), 352 - shH],
  extent: [shW, shH],
  depth: 352
});

// Update station props: remove outdoor tool-chest, move fg-east-lamp to col 24, add ghostly miko on waiting bench!
const [gmW, gmH] = pngSize('pl-ghost-miko-sit');
stMap.props = stMap.props
  .filter(p => p.id !== 'tool-chest' && p.id !== 'bench-ghost-miko')
  .map(p => p.id === 'fg-east-lamp'
    ? Object.assign({}, p, { at: [24 * 32 + 7, 223], depth: 288 })
    : p);
stMap.props.push({
  id: 'bench-ghost-miko',
  art: 'pl-ghost-miko-sit',
  variant: 'pl-ghost-miko-sit',
  at: [Math.round(164 - gmW / 2), 286 - gmH],
  extent: [gmW, gmH],
  depth: 290,
  phase: 'echo',
  hideWhenMemory: 'photo',
  ghost: true
});

// Update station lights (move east lamp 27 -> 24, add warm shed window glow)
stMap.lights = (stMap.lights || []).filter(l => !(Math.abs(l.x - 27) < 0.6 && Math.abs(l.y - 8) < 0.6) && !l._shedGlow);
stMap.lights.push({ x: 24, y: 8, radius: 2.3, power: 0.21 });
stMap.lights.push({ x: 28.4, y: 9.6, radius: 2.0, power: 0.16 });

const stZone = world.story.zones['station'];
stZone.links = Array.from(new Set([...(stZone.links || []), 'station-shed']));
stZone.arrivalFrom = Object.assign({}, stZone.arrivalFrom || {}, { 'station-shed': [27, 11] });
stZone.arrivalFacing = Object.assign({}, stZone.arrivalFacing || {}, { 'station-shed': 0 });

// Rebuild station objects cleanly: replace toolbox -> shed-door, unify waiting-bench / photo -> sit-to-trigger bench, move east lamp!
stZone.objects = stZone.objects
  .filter(o => !['toolbox', 'shed-door', 'waiting-bench', 'waiting-bench-echo', 'photo'].includes(o.id))
  .map(o => o.id === 'station-east-lamp'
    ? Object.assign({}, o, {
        x: 24, y: 8, cells: [[24, 8]], focusAt: [24 * 32 + 16, 214],
        sceneText: '旧铁架路灯留着一点暖光，照亮东端保线小屋的木门。离站房远了，从铁道吹来的风更急。'
      })
    : o);

stZone.objects.push(
  {
    id: 'shed-door',
    name: '进入保线小屋',
    action: 'go-station-shed',
    mark: 'exit',
    x: 27,
    y: 10,
    cells: [[27, 10]],
    focusAt: [27 * 32 + 16, 330]
  },
  {
    id: 'waiting-bench',
    name: '候车长椅',
    action: 'bench',
    mark: 'memory',
    x: 4,
    y: 8,
    cells: [[3, 8], [4, 8], [5, 8]],
    focusAt: [164, 258]
  }
);

// ============================================================================
// 3. CREATE NEW INDOOR ZONE: maps["station-shed"] & story.zones["station-shed"] (9x10 保线工具间)
// ============================================================================
const shedMeta = JSON.parse(fs.readFileSync(SHED_META, 'utf8'));
const shedCells = [];
for (let y = 0; y < 10; y++) {
  for (let x = 0; x < 9; x++) {
    shedCells.push([x, y, 0, x, y]);
  }
}

const shedSolids = [
  '#########',
  '#########',
  '#########',
  '#######.#',
  '##......#',
  '#.......#',
  '###.....#',
  '###...###',
  '####.####',
  '#########'
].join('').split('').map(c => (c === '#' ? 1 : 0));

const shedProps = shedMeta.sprites.map(s => {
  const x = s.x + 16;
  const y = s.y + 16;
  return {
    id: `station-shed-p${s.i}`,
    art: `pl-rshed-${s.i}`,
    variant: `pl-rshed-${s.i}`,
    at: [x, y],
    extent: [s.w, s.h],
    depth: y + s.h - 10
  };
});

// Add locked brass maintenance chest inside station-shed [5..6, 3] (opens immediately when matchesFound!)
const [chW, chH] = pngSize('pl-ext-chest-closed');
shedProps.push({
  id: 'shed-toolbox',
  art: 'pl-ext-chest-closed',
  variant: 'pl-ext-chest-open',
  at: [164, 130 - chH],
  extent: [chW, chH],
  depth: 130,
  clearFlag: 'matchesFound'
});

// Add Echo-only wrapped kraft paper parcel resting atop the middle wooden crate stack [4, 2..3]!
const [pcW, pcH] = pngSize('pl-shed-parcel');
shedProps.push({
  id: 'shed-parcel',
  art: 'pl-shed-parcel',
  variant: 'pl-shed-parcel',
  at: [Math.round(149 - pcW / 2), 88 - pcH],
  extent: [pcW, pcH],
  depth: 146,
  phase: 'echo',
  hideWhenFlag: 'parcelTaken'
});

world.maps['station-shed'] = {
  width: 9,
  height: 10,
  spawn: [4, 7],
  solids: shedSolids,
  gates: [],
  water: [],
  lights: [
    { x: 2.5, y: 2.0, radius: 2.2, power: 0.16 },
    { x: 5.8, y: 2.0, radius: 2.2, power: 0.16 }
  ],
  buildings: [],
  scenery: [],
  props: shedProps,
  tilemap: {
    tile_size: 32,
    sources: [{ id: 0, atlas: 'pl-room-shed-tileset' }],
    layers: [{ name: 'Room', z: -4, cells: shedCells }]
  }
};

world.story.zones['station-shed'] = {
  name: '保线小屋',
  reading: 'TRACK MAINTENANCE SHED',
  sub: '杂物与油气味里，藏着七年前留下的工具与未寄出的包裹。',
  parent: 'station',
  returnAt: [27, 11],
  atlas: [0, 0],
  spawn: [4, 7],
  links: ['station'],
  arrivalFrom: { station: [4, 7] },
  arrivalFacing: { station: 3 },
  objects: [
    {
      id: 'toolbox',
      name: '上锁的维修箱',
      action: 'toolbox',
      mark: 'inspect',
      x: 5,
      y: 3,
      cells: [[5, 3], [6, 3]],
      focusAt: [190, 108]
    },
    {
      id: 'parcel',
      name: '未送达的旧包裹',
      action: 'parcel',
      mark: 'inspect',
      phase: 'echo',
      x: 4,
      y: 3,
      cells: [[4, 3]],
      focusAt: [149, 80]
    },
    {
      id: 'shed-crate-present',
      name: '落灰的旧木箱',
      action: 'shed-crate-present',
      mark: 'scenery',
      phase: 'present',
      x: 4,
      y: 3,
      cells: [[4, 3]],
      focusAt: [149, 102],
      sceneText: '落灰的木箱顶上空无一物，只在灰尘里留着一块方形压痕。点亮引灯照一照，也许能看见当年暂存在这里的东西。'
    },
    {
      id: 'shed-tools',
      name: '检修工具架',
      action: 'shed-tools',
      mark: 'scenery',
      x: 2,
      y: 3,
      cells: [[2, 3], [3, 3]],
      focusAt: [98, 96],
      sceneText: '木架上堆着油壶、旧扳手与备用灯罩。最里侧夹着一张泛黄的巡检单，记着七月十五日夜里「南坡碎石松动，大雨恐塌」。'
    },
    {
      id: 'shed-lanterns',
      name: '备用铁道灯与防雨布',
      action: 'shed-lanterns',
      mark: 'scenery',
      x: 2,
      y: 6,
      cells: [[1, 6], [2, 6], [2, 7]],
      focusAt: [72, 224],
      sceneText: '墙角叠着厚重的防雨帆布和四盏铁道信号灯，玻璃罩擦得很干净，像随时准备迎着暴雨出门。'
    },
    {
      id: 'shed-exit',
      name: '回到站台',
      action: 'go-station',
      mark: 'exit',
      x: 4,
      y: 8,
      cells: [[4, 8]],
      focusAt: [144, 285.44]
    }
  ]
};

// ============================================================================
// 4. UPDATE station-office: parcel moved to station-shed, leave empty shelf breadcrumb!
// ============================================================================
const offMap = world.maps['station-office'];
offMap.props = offMap.props.map(p => p.id === 'parcel-shelf'
  ? Object.assign({}, p, { art: 'pl-office-parcel-empty', variant: 'pl-office-parcel-empty', clearFlag: undefined })
  : p);
for (const p of offMap.props) {
  if (p.id === 'parcel-shelf') delete p.clearFlag;
}
const offZone = world.story.zones['station-office'];
offZone.objects = offZone.objects.filter(o => o.id !== 'parcel' && o.id !== 'office-empty-shelf');
offZone.objects.push({
  id: 'office-empty-shelf',
  name: '空荡的寄物架',
  action: 'office-empty-shelf',
  mark: 'scenery',
  x: 8,
  y: 8,
  cells: [[8, 8], [9, 8]],
  focusAt: [286, 264],
  sceneText: '寄物架上只剩落灰的旧纸条，写着「灯芯包裹已移至东端保线小屋暂存」。'
});

// ============================================================================
// 5. UPDATE town-se-shop: Place brand-new Echo-only NPC「阿澄」(character: 4) at [6, 3]!
// ============================================================================
const seMap = world.maps['town-se-shop'];
// [6, 3] is open floor in Present, occupied by Asumi in Echo!
seMap.solids[3 * seMap.width + 6] = 0;
seMap.gates = [{ phase: 'echo', cells: [[6, 3]] }];

const seZone = world.story.zones['town-se-shop'];
seZone.objects = seZone.objects.filter(o => o.id !== 'asumi');
seZone.objects.push({
  id: 'asumi',
  name: '阿澄',
  label: '裱纸匠',
  x: 6,
  y: 3,
  facing: 0,
  phase: 'echo',
  character: 4,
  action: 'asumi',
  cells: [[6, 3]],
  focusAt: [6 * 32 + 16, (3 + 0.92) * 32]
});

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_PHASE1_OK', {
  stationBuildings: stMap.buildings.map(b => b.id),
  stationProps: stMap.props.map(p => p.id),
  shedProps: shedProps.length,
  shedObjects: world.story.zones['station-shed'].objects.map(o => o.id),
  seShopObjects: seZone.objects.map(o => o.id + (o.phase ? '[' + o.phase + ']' : ''))
});
