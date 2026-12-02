'use strict';
const fs = require('node:fs');
const path = require('node:path');

const CONTENT    = 'e:/jrpg/godot/content';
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

const world = JSON.parse(fs.readFileSync(WORLD_PATH, 'utf8'));

// ============================================================================
// PART 1: CHAPTER 1 — 0716 TICKET IN STATION-OFFICE + DUAL-ERA REN TICKET PUNCH!
// ============================================================================
world.story.puzzleNames.station = '雾灯站台 · 0716 检票出站';
world.story.clues.date = {
  title: '祭典的日期与车票',
  place: '雾灯车站 · 时刻表',
  text: '时刻表背面留着褪色的红印：「七月十六日，灯见祭。未剪角的 0716 硬纸车票收在西侧站务室售票台。凭票找七月十六日当班的莲检票，方可通过南侧闸门。」'
};

// Replace abrupt number-pad puzzle on station-lock with diegetic ticket-punch gate check!
for (const o of world.story.zones.station.objects) {
  if (o.id === 'station-lock') {
    o.action = 'station-gate';
    o.mark = 'puzzle';
  }
}

// Present-era station gate stays physically & visually shut until Ren relents after the clock tower ("tower")!
world.maps.station.gates = [
  { puzzle: 'station', cells: [[23, 13]] },
  { eras: ['present'], untilSolved: 'tower', cells: [[23, 13]] }
];
for (const p of world.maps.station.props) {
  if (p.id === 'ticket-gate') {
    p.solved = 'station';
    p.closedInPresentUntil = 'tower';
  }
}

// Add 0716 railway ticket on the station-office ticket counter [6, 4] (disappears once collected!)
const offMap = world.maps['station-office'];
offMap.props = offMap.props.filter(p => p.id !== 'office-ticket-0716');
const [tkW, tkH] = pngSize('pl-office-ticket');
offMap.props.push({
  id: 'office-ticket-0716',
  art: 'pl-office-ticket',
  variant: 'pl-office-ticket',
  at: [204, 152],
  extent: [tkW, tkH],
  depth: 176,
  hideWhenFlag: 'ticketFound'
});

const offZone = world.story.zones['station-office'];
offZone.objects = offZone.objects.filter(o => o.id !== 'ticket-0716');
offZone.objects.push({
  id: 'ticket-0716',
  name: '售票台上的旧车票',
  action: 'ticket-0716',
  mark: 'inspect',
  x: 6,
  y: 4,
  cells: [[6, 4]],
  focusAt: [208, 154]
});

// ============================================================================
// PART 2: CHAPTER 4 — ARCHIVE (旧校书库, 20x18) NATIVE TileMapLayer + 1:1 PIXELLAB ART!
// ============================================================================
const aVoid   = [];
const aFloor  = [];
const aWalls  = [];
const aBorder = [];

// Fill full 20x18 canvas with midnight void [7, 2]
for (let y = 0; y < 18; y++)
  for (let x = 0; x < 20; x++) aVoid.push([x, y, 0, 7, 2]);

// Interior dark-walnut hardwood library floorboards: cols 2..17, rows 3..15
// + Woven burgundy-and-gold central aisle runner carpet along cols 9..10 (rows 3..15)!
for (let y = 3; y <= 15; y++) {
  for (let x = 2; x <= 17; x++) {
    if (x === 9 || x === 10) {
      if (y === 3)       aFloor.push([x, y, 0, x === 9 ? 4 : 5, 0]); // North fringed runner cap
      else if (y === 15) aFloor.push([x, y, 0, x === 9 ? 6 : 7, 0]); // South fringed runner cap
      else               aFloor.push([x, y, 0, x === 9 ? 2 : 3, 0]); // Vertical burgundy runner
    } else {
      aFloor.push([x, y, 0, ((x * 3 + y * 5) % 4 === 0) ? 1 : 0, 0]);
    }
  }
}
// Seamless grooved wooden South entrance threshold [10, 16] + Bayer-dithered wet stone stoop fade [10, 17]!
aFloor.push([10, 16, 0, 4, 2]);
aFloor.push([10, 17, 0, 5, 2]);

// North mahogany schoolhouse wall wainscoting (cols 2..17, rows 1..2)
// with two 64x64 rain-streaked arched windows at [11..12, 1..2] and [16..17, 1..2] (matching original light/window slots!)
for (let x = 2; x <= 17; x++) {
  if (x === 11 || x === 12) {
    aWalls.push([x, 1, 0, 2 + (x - 11), 1]);
    aWalls.push([x, 2, 0, 2 + (x - 11), 2]);
  } else if (x === 16 || x === 17) {
    aWalls.push([x, 1, 0, 2 + (x - 16), 1]);
    aWalls.push([x, 2, 0, 2 + (x - 16), 2]);
  } else {
    aWalls.push([x, 1, 0, (x % 3 === 0) ? 1 : 0, 1]);
    aWalls.push([x, 2, 0, (x % 3 === 0) ? 1 : 0, 2]);
  }
}
// Seamless East-wall wooden doorway to Clocktower Trail at [18, 4..5]!
aWalls.push([18, 4, 0, 6, 1]);
aWalls.push([18, 5, 0, 6, 2]);

// Flush 14px mitered mahogany perimeter wall border beams & 4 corner posts (cols 1..18, rows 0..16)
aBorder.push([1, 0, 0, 4, 3]);   // NW corner
aBorder.push([18, 0, 0, 5, 3]);  // NE corner
aBorder.push([1, 16, 0, 6, 3]);  // SW corner
aBorder.push([18, 16, 0, 7, 3]); // SE corner
for (let x = 2; x <= 17; x++) {
  aBorder.push([x, 0, 0, 0, 3]);
  if (x !== 10) aBorder.push([x, 16, 0, 1, 3]);
}
for (let y = 1; y <= 15; y++) {
  aBorder.push([1, y, 0, 2, 3]);
  if (y !== 4 && y !== 5) aBorder.push([18, y, 0, 3, 3]);
}

const archMap = world.maps['archive'];
archMap.tilemap = {
  tile_size: 32,
  sources: [{ id: 0, atlas: 'pl-archive-tileset' }],
  layers: [
    { name: 'Void',   z: -6, cells: aVoid },
    { name: 'Floor',  z: -4, cells: aFloor },
    { name: 'Walls',  z: -3, cells: aWalls },
    { name: 'Border', z: -1, cells: aBorder }
  ]
};

// All Archive 1:1 PixelLab Props anchored flush to exact solid footprints!
archMap.props = [
  // North row of 3 tall mahogany bookshelves ([2..7, 4], centers 96, 160, 224, bottomY=160)
  makeProp('book-bank-0-0', 'pl-arch-bookshelf', null, 96,  160, 160),
  makeProp('book-bank-0-1', 'pl-arch-bookshelf', null, 160, 160, 160),
  makeProp('book-bank-0-2', 'pl-arch-bookshelf', null, 224, 160, 160),

  // South row of 3 tall mahogany bookshelves ([2..7, 8], centers 96, 160, 224, bottomY=288)
  makeProp('book-bank-1-0', 'pl-arch-bookshelf', null, 96,  288, 288),
  makeProp('book-bank-1-1', 'pl-arch-bookshelf', null, 160, 288, 288),
  makeProp('book-bank-1-2', 'pl-arch-bookshelf', null, 224, 288, 288),

  // Stateful Festival Records Archive Cabinet ([13..14, 4], center 448, bottomY=160, switches locked -> open!)
  makeProp('archive-case', 'pl-arch-cabinet-locked', 'pl-arch-cabinet-open', 448, 160, 160, { solved: 'archive' }),

  // East Reading Tables Grid (3 rows x 2 columns)
  makeProp('ledger-desk',     'pl-arch-ledger-desk',   null, 416, 256, 256), // [12..13, 6..7] 值日生手记
  makeProp('empty-reading-0', 'pl-arch-reading-table', null, 512, 256, 256), // [15..16, 6..7]
  makeProp('empty-reading-1', 'pl-arch-reading-table', null, 416, 352, 352), // [12..13, 9..10]
  makeProp('empty-reading-2', 'pl-arch-reading-table', null, 512, 352, 352), // [15..16, 9..10]
  makeProp('recorder-desk',   'pl-arch-recorder-desk', null, 416, 448, 448), // [12..13, 12..13] 旧录音机
  makeProp('empty-reading-3', 'pl-arch-reading-table', null, 512, 448, 448), // [15..16, 12..13]

  // Wide U-shaped Reception Counter ([2..7, 11..13], center 160, bottomY=448, depth=448)
  makeProp('library-front-desk', 'pl-arch-front-desk', null, 160, 448, 448),
  // Bentwood Librarian Chair tucked neatly behind counter ([5, 12], center 176, bottomY=414, depth=414)
  makeProp('librarian-chair', 'pl-arch-chair', null, 176, 414, 414),

  // Rolling Book Return Trolley ([2, 5], center 80, bottomY=192)
  makeProp('return-trolley', 'pl-arch-trolley', null, 80, 192, 192),
  // Tall Brass-Hook Rolling Library Ladder leaning against NE bookshelf ([7, 5], center 240, bottomY=192)
  makeProp('shelf-ladder', 'pl-arch-ladder', null, 240, 192, 192),
  // Vertical Archival Filing Cabinet ([3, 10], center 112, bottomY=352)
  makeProp('gate-files', 'pl-arch-filing-cabinet', null, 112, 352, 352),

  // North Wall Mounted Fixtures (bulletin board [9..10, 2], clock [8, 1..2], two warm wall sconces!)
  makeProp('library-bulletin',     'pl-arch-bulletin',    null, 320, 86,  86),
  makeProp('library-clock',        'pl-arch-clock',       null, 272, 82,  82),
  makeProp('library-wall-light-0', 'pl-office-wall-lamp', null, 80,  76,  76),
  makeProp('library-wall-light-1', 'pl-office-wall-lamp', null, 464, 76,  76),

  // Entrance Foyer Potted Plants ([3, 15] & [17, 15])
  makeProp('library-fern-west', 'pl-office-plant', null, 112, 510, 510),
  makeProp('library-fern',      'pl-office-plant', null, 560, 510, 510)
];

// Rich warm school-archive lighting pools (wall sconces + banker's lamps + foyer glow!)
archMap.lights = [
  { x: 2.0,  y: 1.8,  radius: 2.6, power: 0.20 }, // NW wall sconce
  { x: 14.0, y: 1.8,  radius: 2.6, power: 0.20 }, // NE wall sconce above records cabinet
  { x: 6.4,  y: 12.6, radius: 2.4, power: 0.18 }, // Reception counter green banker lamp
  { x: 12.8, y: 6.4,  radius: 2.2, power: 0.17 }, // Ledger desk banker lamp
  { x: 12.8, y: 12.4, radius: 2.2, power: 0.17 }, // Recorder desk study lamp
  { x: 10.0, y: 15.2, radius: 2.2, power: 0.12 }  // Subtle south entrance glow
];

fs.writeFileSync(WORLD_PATH, JSON.stringify(world, null, 2) + '\n', 'utf8');
console.log('WIRED_CH1_TICKET_AND_CH4_ARCHIVE_OK', {
  archiveLayers: archMap.tilemap.layers.map(l => `${l.name}:${l.cells.length}`),
  archiveProps: archMap.props.length,
  archiveLights: archMap.lights.length
});
