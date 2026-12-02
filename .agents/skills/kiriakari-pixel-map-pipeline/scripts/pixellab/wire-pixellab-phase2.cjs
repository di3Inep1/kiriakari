'use strict';
const fs = require('node:fs');
const path = require('node:path');

const WORLD_PATH = 'e:/jrpg/godot/content/world.json';
const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));

function setEras(entry, eras) {
  delete entry.phase;
  entry.eras = eras;
}

// ============================================================================
// 1. STATION: Ghostly miko on waiting bench appears ONLY on 07·16 stormy festival night!
// ============================================================================
for (const p of world.maps.station.props) {
  if (p.id === 'bench-ghost-miko') setEras(p, ['0716']);
}

// ============================================================================
// 2. STATION-SHED:
//    - Wrapped parcel appears ONLY on 07·15 festival eve!
//    - Present shows dusty empty crate; 07·16 shows storm-soaked note pointing back to 07·15!
// ============================================================================
for (const p of world.maps['station-shed'].props) {
  if (p.id === 'shed-parcel') setEras(p, ['0715']);
}
const shedZone = world.story.zones['station-shed'];
shedZone.objects = shedZone.objects.filter(o => o.id !== 'shed-crate-0716');
for (const o of shedZone.objects) {
  if (o.id === 'parcel') setEras(o, ['0715']);
  if (o.id === 'shed-crate-present') {
    setEras(o, ['present']);
    o.sceneText = '落灰的木箱顶上空无一物，只在灰尘里留着一块方形压痕。点亮引灯照一照，也许能看见当年寄放在这里的东西。';
  }
}
shedZone.objects.push({
  id: 'shed-crate-0716',
  name: '被雨打湿的木箱',
  action: 'shed-crate-0716',
  mark: 'scenery',
  eras: ['0716'],
  x: 4,
  y: 3,
  cells: [[4, 3]],
  focusAt: [149, 102],
  sceneText: '七月十六日暴雨夜，木箱顶上已被雨水浸湿，只剩半截字条：「七月十五日夜里寄放在此的东南旧灯铺包裹，暴雨夜急着撤离没能来得及取出……若能把引灯再往前调一天，或许还在这里。」'
});

// ============================================================================
// 3. TOWN (灯见街):
//    - South lane landslides block BOTH present AND 07·16 (storm collapse night)!
//      Only tuning back to 07·15 clears the cobblestone lanes to the southern houses!
//    - Red Paper Crane (crane / eave-crane) hangs under the eave ONLY on 07·15 festival eve!
// ============================================================================
for (const g of world.maps.town.gates) {
  if (g.id === 'sw-rockslide' || g.id === 'se-rockslide') setEras(g, ['present', '0716']);
}
for (const p of world.maps.town.props) {
  if (p.id.startsWith('sw-rockslide-') || p.id.startsWith('se-rockslide-')) {
    setEras(p, ['present', '0716']);
  } else if (p.id === 'eave-crane') {
    setEras(p, ['0715']);
  }
}
for (const o of world.story.zones.town.objects) {
  if (o.id === 'crane') {
    setEras(o, ['0715']);
  } else if (o.id === 'sw-rockslide' || o.id === 'se-rockslide') {
    setEras(o, ['present', '0716']);
    o.sceneText = '七年前那场暴雨冲垮的山石至今堆在巷口，堵死了通往南侧民居的石路。';
    o.eraText = {
      present: '七年前那场暴雨冲垮的山石至今堆在巷口，堵死了通往南侧民居的石路。',
      '0716': '七月十六日暴雨正猛烈冲刷山侧，轰隆滚落的山石刚把这条石路截断！先去东檐民居找线索，把引灯调回塌方前的一夜吧。'
    };
  }
}

// ============================================================================
// 4. TOWN-EAST-HOME (东檐民居):
//    - eastHouseNote works in ANY era so inspecting the drawer unlocks 07·15 smoothly!
// ============================================================================
world.story.clues.eastHouseNote = {
  title: '东檐民居的便笺',
  place: '东檐民居 · 书桌抽屉',
  anyPhase: true,
  text: '抽屉里留着灯见街居民撤离前的便笺：「七月十五日祭典前夜，栞来借走过红线替凪婆婆补灯；剩下的线轴就收在屋里的针线篮中。次日暴雨一起，大家便匆忙撤往车站了。」'
};

// ============================================================================
// 5. TOWN-SW-HOME (村南守夜人家):
//    - Double-date contrast! Enter via 07·15 clear road, see clean pre-festival roster,
//      then tune to 07·16 right inside the room to reveal the frantic evacuation record!
// ============================================================================
world.story.clues.townRoster = {
  title: '灯见街名簿',
  place: '南侧民居 · 07·16 暴雨夜',
  eras: ['0716'],
  presentText: '书桌上的旧名簿被雨水浸潮，页角的记录模糊不清。用引灯照一照，看看暴雨那夜的字迹。',
  wrongEraText: '七月十五日夜里的名簿字迹工整，只记着东檐、南屋与东南旧灯铺领走的祭典纸灯，页角还留着大片空白——若在这里把引灯切到「07·16 祭典暴雨夜」，也许能看见暴雨当夜补写上去的撤离去向。',
  text: '七月十六日暴雨夜的墨迹渐渐清晰：「暴雨倾盆、南巷塌方。栞逐门敲响，把备用灯一一交到街上人家手里。东檐、南屋与东南旧灯铺都已乘上末班车。只有她自己提灯折返了神社与书库。」'
};

// ============================================================================
// 6. TOWN-SE-SHOP (东南旧灯铺):
//    - Asumi (character: 4) appears ONLY on 07·15 festival eve!
// ============================================================================
world.maps['town-se-shop'].gates = [{ eras: ['0715'], cells: [[6, 3]] }];
for (const o of world.story.zones['town-se-shop'].objects) {
  if (o.id === 'asumi') setEras(o, ['0715']);
}

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_PHASE2_MULTIDATE_OK');
