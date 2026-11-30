/* Original grid maps. Tile graphics: image_gen atlas; layout and collision: hand authored. */
(function (root, factory) {
  const value = factory();
  if (typeof module === 'object' && module.exports) module.exports = value;
  else root.KiriMaps = value;
})(globalThis, function () {
  'use strict';
  const LAYOUT_VERSION=6;
  const maps = {};
  const furniture=typeof module==='object'&&module.exports?require('./furniture.js'):globalThis.KiriFurniture;
  function create(id, w, h, floor, spawn) {
    const map = { id, w, h, floor, spawn, tiles: Array(w * h).fill(floor), solids: Array(w * h).fill(floor === 7 || floor === 15), props: [], lights: [], buildings: [], gates: [], platformEdges: [],tatami:[] };
    map.put = (x, y, tile, solid = false) => { if (x >= 0 && y >= 0 && x < w && y < h) { map.tiles[y * w + x] = tile; map.solids[y * w + x] = solid; } };
    map.rect = (x, y, width, height, tile, solid = false) => { for (let r = y; r < y + height; r++) for (let c = x; c < x + width; c++) map.put(c, r, tile, solid); };
    map.prop = (id, sprite, x, y, size, footprint = [], hanging = false) => {
      map.props.push({id,sprite,x,y,size,hanging,cells:footprint.length?footprint.map(([dx,dy])=>({x:x+dx,y:y+dy})):[{x,y}]});
      footprint.forEach(([dx,dy]) => { if(x+dx>=0&&x+dx<w&&y+dy>=0&&y+dy<h) map.solids[(y+dy)*w+x+dx]=true; });
    };
    map.border = tile => { map.rect(0, 0, w, 1, tile, true); map.rect(0, h - 1, w, 1, tile, true); map.rect(0, 0, 1, h, tile, true); map.rect(w - 1, 0, 1, h, tile, true); };
    map.house = (x, y, width, height, roof = 19, id=`house-${x}-${y}`) => {
      const roofRows=Math.min(3,height-2),building={id,x,y,width,height,roof,roofRows,eaveY:y+roofRows,frontY:y+height,door:{x:x+Math.floor(width/2),y:y+height-1}};
      map.rect(x,y,width,1,roof===18?26:27,true);map.rect(x,y+1,width,roofRows-1,roof,true);
      map.rect(x,y+roofRows,width,height-roofRows,17,true);map.put(x+1,y+height-2,29,true);map.put(x+width-2,y+height-2,29,true);
      map.put(building.door.x,building.door.y,30,true);map.buildings.push(building);return building;
    };
    maps[id] = map; return map;
  }
  let m = create('station', 32, 22, 0, [17,10]);m.border(34);
  m.anchors={ren:[20,10],timetable:[11,8],photo:[5,9],'station-lock':[23,13],'to-town':[23,19],'station-door':[6,7],toolbox:[28,10],'waiting-bench':[4,9]};
  m.rect(11,3,21,3,11,true);m.rect(12,5,20,1,47,true);
  m.rect(2,7,29,6,2);m.rect(12,6,19,1,2);m.platformEdges.push({x:12,y:6,width:19});
  m.house(3,4,7,4,19,'station-office');m.put(11,8,43,true);
  m.prop('photo-bench',0,4,9,2.7,[[-1,0],[0,0],[1,0]]);
  Object.assign(m.props.at(-1),furniture.catalog.waitingBench,{kind:'waitingBench',grid:{x:3,y:9,w:3,d:1,h:1,top:9}});delete m.props.at(-1).size;
  m.prop('memory-photo',8,5,9,.32);Object.assign(m.props.at(-1),{atlas:'items',phase:'echo',surfaceOn:'photo-bench',surfaceAnchor:[.72,.56]});
  m.prop('rail-buffer',3,11,5,1.3,[[0,0]]);Object.assign(m.props.at(-1),{atlas:'station'});
  [[12,8],[27,8],[21,16],[25,16]].forEach(([x,y])=>m.put(x,y,40,true));m.put(20,10,2,true);
  m.rect(0,13,32,1,58,true);m.rect(22,14,3,6,2);
  m.put(22,13,2,true);m.put(23,13,2);m.put(24,13,2,true);
  m.prop('station-ticket-gate',0,23,13,2.8,[[-1,0],[1,0]]);Object.assign(m.props.at(-1),{atlas:'station',gate:'station',openSprite:1});
  m.gates.push({puzzle:'station',cells:[[23,13]]});
  m.prop('maintenance-chest',1,28,10,1.7,[[0,0]]);Object.assign(m.props.at(-1),{atlas:'exploration'});
  m.areas={track:{x:12,y:5,width:20,height:1},platform:{x:2,y:7,width:29,height:6},exitPath:{x:22,y:14,width:3,height:6}};
  m = create('town', 36, 26, 0, [5, 14]); m.border(32);
  m.rect(2, 12, 32, 5, 2); m.rect(17, 2, 4, 22, 2); m.house(4,5,7,4,18,'town-west-house');m.house(25,5,7,4,19,'town-east-house');
  m.rect(4,9,7,1,2);m.rect(6,9,3,3,2);m.rect(25,9,7,1,2);m.rect(27,9,3,3,2);
  const craneHouse=m.buildings.find(b=>b.id==='town-east-house');
  m.anchors={nagi:[10,14],notice:[20,10],crane:[craneHouse.door.x-1,craneHouse.frontY-1],'to-station':[2,14],'to-shrine':[18,3],'to-archive':[33,14],'to-river':[19,23],'workshop-door':[7,8],well:[15,20],basket:[31,10]};
  m.house(5,20,7,4);m.house(26,20,6,4,18);
  [[3, 2], [14, 5], [22, 5], [2, 21], [31, 18], [22, 22], [15, 19]].forEach(([x, y]) => m.put(x, y, 33, true));
  [[13, 11], [23, 11], [16, 18], [21, 18]].forEach(([x, y]) => m.put(x, y, 40, true));
  m.put(20, 10, 43, true); m.put(10, 14, 2, true); m.rect(34, 3, 1, 21, 6, true);
  m.prop('eave-crane',0,...m.anchors.crane,.48,[],true);Object.assign(m.props.at(-1),{atlas:'crane',phase:'echo',attachment:{building:craneHouse.id}});
  m.put(15,19,0);m.rect(14,18,3,4,2);
  m.prop('town-well',2,15,20,2.1,[[0,0],[-1,0],[1,0],[0,-1]]);Object.assign(m.props.at(-1),{atlas:'exploration'});
  m.prop('thread-basket',4,31,10,1.35,[[0,0]]);Object.assign(m.props.at(-1),{atlas:'exploration',clearedBy:'threadTaken',onlyItemInEcho:true});
  m = create('shrine', 28, 24, 1, [14, 20]); m.border(34); m.rect(5, 10, 18, 12, 10);
  m.rect(13, 8, 3, 15, 2); const haiden=m.house(10,3,9,6,18,'shrine-haiden');haiden.kind='shrineHall';m.put(14,8,31);
  [[10,12],[18,12],[10,18],[18,18]].forEach(([x,y],i)=>{furniture.place(m,'stone-toro-'+i,'stoneToro',x,y);m.lights.push({x,y:y-.5});});
  furniture.place(m,'ema-rack','emaRack',5,12);
  furniture.place(m,'purification-basin','waterBasin',6,17);
  furniture.place(m,'east-hokora','hokora',20,10);
  furniture.place(m,'fortune-rack','omikuji',20,17);
  furniture.place(m,'west-guardian','shrineFox',11,10);furniture.place(m,'east-guardian','shrineFox',17,10);
  furniture.place(m,'entrance-torii','torii',13,20);m.solids[20*m.w+14]=false;
  furniture.place(m,'shrine-altar','shrineAltar',13,13);
  m.put(19, 15, 10, true);
  [[3, 4], [22, 4], [2, 14], [24, 14], [4, 21], [23, 21]].forEach(([x, y]) => m.put(x, y, 33, true));
  m = create('archive',20,18,4,[10,15]);m.border(15);m.rect(1,1,18,2,17,true);m.rect(1,3,1,13,17,true);m.rect(18,3,1,13,17,true);m.rect(1,16,18,1,17,true);m.put(10,16,31);m.put(17,5,61);
  // Continuous central aisle; storage west, registration southwest, reading east.
  m.areas={stacks:{x:2,y:3,width:6,height:6},registration:{x:2,y:10,width:6,height:4},reading:{x:12,y:6,width:6,height:9},aisle:{x:8,y:3,width:4,height:13}};
  [4,8].forEach((y,row)=>[2,4,6].forEach((x,col)=>furniture.place(m,'book-bank-'+row+'-'+col,'libraryShelf',x,y)));
  furniture.place(m,'archive-case','recordCabinet',13,4);
  furniture.place(m,'ledger-desk','readingDeskSet',12,6);furniture.place(m,'recorder-desk','recordingDeskSet',12,12);
  furniture.place(m,'library-front-desk','libraryReception',2,11);
  furniture.place(m,'librarian-chair','readingChairSouth',5,12);
  furniture.place(m,'return-trolley','bookTrolley',2,5);
  furniture.place(m,'shelf-ladder','bookLadder',7,5);
  furniture.place(m,'gate-files','cardCatalogue',3,10);
  furniture.place(m,'library-bulletin','libraryBoard',9,2);
  furniture.place(m,'library-window-west','shojiWindow',11,1);furniture.place(m,'library-window-east','shojiWindow',16,1);
  [2,14].forEach((x,i)=>{furniture.place(m,'library-wall-light-'+i,'wallLamp',x,1);m.lights.push({x,y:1.4});});
  furniture.place(m,'library-clock','wallClock',8,1);
  furniture.place(m,'library-fern','fern',17,15);furniture.place(m,'library-fern-west','fern',3,15);
  [[15,6],[12,9],[15,9],[15,12]].forEach(([x,y],i)=>furniture.place(m,'empty-reading-'+i,'emptyReadingSet',x,y));
  m.put(17,5,4);
  furniture.place(m,'archive-tower-door','archiveDoor',18,4);
  m.anchors={'to-tower-trail':[17,5],'to-town':[10,16]};
  Object.entries({records:'archive-case','last-page':'archive-case',ledger:'ledger-desk',tape:'recorder-desk','recorder-present':'recorder-desk','mail-page':'library-front-desk','lamp-page':'library-front-desk','gate-page':'gate-files','archive-board':'library-bulletin'}).forEach(([id,support])=>{const prop=m.props.find(p=>p.id===support);m.anchors[id]=[prop.x,prop.y];});
  m = create('tower', 19, 16, 3, [6, 13]);
  m.border(15);
  m.rect(1,1,17,4,22,true);
  m.rect(1,5,1,10,22,true);m.rect(17,5,1,10,22,true);
  m.rect(1,14,17,1,22,true);
  m.put(4,14,3);m.put(14,14,3);
  furniture.place(m,'clockwork-engine','towerClockwork',7,5);
  furniture.place(m,'clockwork-window','towerWindow',8,1);
  furniture.place(m,'clockwork-notes','towerLedger',6,8);
  furniture.place(m,'clockwork-service-bench','maintenanceBench',3,8);
  furniture.place(m,'clockwork-tool-cubby','clockToolCabinet',2,6);
  furniture.place(m,'clock-spare-weight','clockCounterweight',13,6);
  furniture.place(m,'clockwork-chain-guard','towerChainGuard',13,3);
  furniture.place(m,'tower-archive-door','towerDoor',4,13);
  furniture.place(m,'tower-river-door','towerDoor',14,13);
  furniture.place(m,'tower-entry-lamp','wallLamp',2,3);
  furniture.place(m,'tower-service-lamp','wallLamp',5,3);
  furniture.place(m,'tower-south-lamp','wallLamp',12,14);
  m.lights.push({x:2,y:3,radius:1.4,power:.12},{x:5,y:3,radius:1.5,power:.14},{x:12,y:14,radius:1.5,power:.12});
  m.lights.push({x:9,y:5,radius:3.7,power:.57,clockwork:true},{x:13,y:6,radius:1.75,power:.22,clockwork:true});
  m.anchors={'tower-shiori':[13,9],'to-tower-trail':[4,14],'to-river':[14,14]};
  for(const [id,support] of Object.entries({gears:'clockwork-engine',marks:'clockwork-notes',counterweight:'clock-spare-weight','clock-tools':'clockwork-tool-cubby'})){
    const prop=m.props.find(p=>p.id===support);
    m.anchors[id]=[prop.x,prop.y];
  }
  m = create('river', 36, 20, 7, [5, 11]); m.rect(0, 0, 36, 6, 1, true); m.rect(0, 16, 36, 4, 1, true);
  m.rect(0,8,36,6,2);
  m.rect(0,8,1,6,2,true);m.rect(35,8,1,6,2,true);
  const pier={x:17,y:4,w:3,d:5};
  m.memorialPier=pier;
  const east=pier.x+pier.w;
  m.rect(pier.x,pier.y,pier.w,1,1);
  m.rect(pier.x,pier.y+1,pier.w,pier.d-1,2);
  const memorial=furniture.place(m,'river-name-stone','riverMemorial',pier.x,pier.y);
  m.anchors={names:[memorial.x,memorial.y],'river-shiori':[26,11],'to-town':[2,11],'to-tower':[33,11]};
  const bridgeLamps=new Set([4,12,24,32]);
  for(const y of [8,13]){
    for(let x=1;x<35;x++){
      if(y===8&&x>=pier.x&&x<east)continue;
      if(bridgeLamps.has(x)){
        furniture.place(m,`crossing-lamp-${x}-${y}`,'riverLamp',x,y).drawLift=y===8?.49:.13;
        m.lights.push({x,y,bridge:true});
        continue;
      }
      if(x===34||(y===8&&x===pier.x-1))furniture.place(m,`crossing-end-${x}-${y}`,'riverRailEndReverse',x,y).drawLift=y===8?.36:0;
      else if(x===1||(y===8&&x===east))furniture.place(m,`crossing-end-${x}-${y}`,'riverRailEnd',x,y).drawLift=y===8?.36:0;
      else m.solids[y*m.w+x]=true;
    }
  }
  // Each placement names a prefab and its top-left floor cell. No independent scaling.
  const furnish=(id,kind,x,y,anchor)=>{const prop=furniture.place(m,id,kind,x,y);if(anchor)m.anchors[anchor]=[prop.x,prop.y];return prop;};
  const wallLight=(id,x)=>{furnish(id,'wallLamp',x,2);m.lights.push({x,y:2});};
  m=create('station-office',14,11,4,[7,8]);m.border(15);m.rect(1,1,12,2,17,true);m.rect(1,9,12,1,17,true);m.put(7,9,31);
  m.anchors={'office-exit':[7,9]};
  m.areas={staff:{x:1,y:3,width:5,height:3},waiting:{x:9,y:3,width:4,height:3},luggage:{x:9,y:7,width:4,height:1},aisle:{x:6,y:3,width:2,height:6}};
  furnish('lamp-cabinet','lampCabinet',1,5,'old-lantern');
  furnish('duty-desk','dutyDesk',3,3,'duty-log');
  furnish('parcel-shelf','parcelShelf',9,7,'parcel');
  furnish('lighting-desk','maintenanceBench',1,7,'lighting-table');
  furnish('ticket-counter','serviceCounter',3,5);
  furnish('waiting-bench-north','waitingBench',9,3);
  furnish('waiting-bench-east','sideBench',12,3);
  furnish('ticket-cubby','ticketCubby',1,3);
  furnish('traveller-luggage','luggage',12,7);
  furnish('station-wall-clock','wallClock',10,1);
  wallLight('office-wall-lamp-west',5);wallLight('office-wall-lamp-east',12);
  furnish('station-supply-wardrobe','wardrobe',3,7);
  furnish('waiting-low-cupboard','lowCupboard',9,5);
  furnish('queue-screen','sideScreen',8,4);
  furnish('entry-fern','fern',9,8);
  furnish('waiting-camellia','camellia',12,6);
  furnish('entry-umbrella-stand','umbrellaStand',8,8);
  furnish('office-window-west','shojiWindow',2,1);
  furnish('office-window-main','shojiWindow',6,1,'office-window');
  furnish('station-route-board','routeBoard',9,2);
  furnish('station-landscape','landscape',8,1);
  furnish('staff-coat-hooks','coatRack',4,1);
  m=create('town-workshop',12,11,4,[6,8]);m.border(15);m.rect(1,1,10,2,17,true);m.rect(1,9,10,1,17,true);m.put(6,9,31);
  m.anchors={'workshop-exit':[6,9]};
  m.areas={making:{x:1,y:3,width:4,height:4},wetWork:{x:8,y:5,width:2,height:2},storage:{x:8,y:3,width:3,height:6},aisle:{x:5,y:3,width:2,height:6}};
  m.tatami.push({x:1,y:3,width:2,height:4},{x:3,y:3,width:2,height:4});
  furnish('repair-bench','repairTable',1,5,'workbench');
  furnish('paste-bench','pasteTable',8,5,'paste-table');
  furnish('pattern-desk','notesTable',2,8,'workshop-record');
  furnish('paper-supply-shelf','paperShelf',2,3);
  furnish('lantern-drying-rack','dryingRack',8,3);
  furnish('work-stool','stool',3,6);
  furnish('customer-stool','stool',1,8);
  furnish('paper-stock-basket','stockBasket',8,8);
  furnish('side-paper-shelf','sideShelf',10,7);
  wallLight('workshop-wall-lamp-west',1);wallLight('workshop-wall-lamp-east',7);
  furnish('workshop-shoji-window','shojiWindow',4,1);
  furnish('workshop-pattern-board','routeBoard',8,1);
  furnish('workshop-entry-fern','fern',7,8);
  m = create('tower-trail',18,18,1,[4,15]);
  m.border(34);
  m.rect(3,15,4,2,2);m.rect(6,11,2,5,2);
  m.rect(6,10,4,2,2);m.rect(8,8,2,3,2);m.rect(8,7,6,2,2);
  m.rect(11,6,3,2,2);
  furniture.place(m,'tower-trail-facade','towerFacade',10,4);
  const libraryRear=m.house(1,11,5,4,18,'trail-library-rear');
  m.solids[libraryRear.door.y*m.w+libraryRear.door.x]=false;
  m.put(10,9,43,true);
  [[5,15],[14,7]].forEach(([x,y])=>m.put(x,y,40,true));
  m.anchors={'to-archive':[libraryRear.door.x,libraryRear.door.y],'to-tower':[12,6],'trail-sign':[10,9]};
  // Furniture is a transparent layer over the actual floor, never a baked floor tile.
  const detached = {40:[0,1.3],41:[7,1.35],43:[1,1.2],45:[2,1.25],46:[3,1.2],48:[4,1.5],49:[5,1.5],53:[6,1.25]};
  Object.values(maps).forEach(map=>{
    map.tiles.forEach((tile,i)=>{
      if(!detached[tile]) return;
      const x=i%map.w,y=Math.floor(i/map.w),[sprite,size]=detached[tile];
      const neighbors=[[0,-1],[0,1],[-1,0],[1,0]].map(([dx,dy])=>map.tiles[(y+dy)*map.w+x+dx]).filter(t=>Number.isInteger(t)&&t<15);
      const counts=new Map();neighbors.forEach(t=>counts.set(t,(counts.get(t)||0)+1));
      const floor=[...counts].sort((a,b)=>b[1]-a[1])[0]?.[0]??map.floor;
      map.tiles[i]=floor;map.props.push({id:`prop-${x}-${y}`,atlas:'world',sprite,x,y,size});
      if(tile===40&&!map.lights.some(light=>light.x===x&&light.y===y)) map.lights.push({x,y});
    });
  });
  const scenery = typeof module === 'object' && module.exports ? require('./scenery.js') : globalThis.KiriScenery;
  scenery.enrich(maps);
  function walkable(zone, x, y, solved=[]) { const map = maps[zone]; return !!map && Number.isInteger(x) && Number.isInteger(y) && x >= 0 && y >= 0 && x < map.w && y < map.h && !map.solids[y * map.w + x]&&!map.gates.some(g=>!solved.includes(g.puzzle)&&g.cells.some(([gx,gy])=>gx===x&&gy===y)); }
  function findPath(zone, from, to, solved=[]) {
    const map = maps[zone], tx = Math.round(to.x), ty = Math.round(to.y);
    if (!map || !walkable(zone, tx, ty,solved)) return [];
    const sx = Math.round(from.x), sy = Math.round(from.y), start = sy * map.w + sx, end = ty * map.w + tx;
    const queue = [start], previous = new Map([[start, -1]]);
    for (let n = 0; n < queue.length; n++) {
      const current = queue[n]; if (current === end) break;
      const x = current % map.w, y = Math.floor(current / map.w);
      for (const [dx, dy] of [[0, 1], [-1, 0], [1, 0], [0, -1]]) {
        const nx = x + dx, ny = y + dy, key = ny * map.w + nx;
        if (walkable(zone, nx, ny,solved) && !previous.has(key)) { previous.set(key, current); queue.push(key); }
      }
    }
    if (!previous.has(end)) return [];
    const path = []; for (let at = end; at !== start; at = previous.get(at)) path.push({ x: at % map.w, y: Math.floor(at / map.w) });
    return path.reverse();
  }
  const FACING=[[0,1],[-1,0],[1,0],[0,-1]];
  function frontCell(player){const [dx,dy]=FACING[player.facing]||FACING[0];return {x:player.x+dx,y:player.y+dy};}
  function interactionCells(zone,object){
    const prop=maps[zone].props.find(p=>p.id===object.support),g=prop?.grid;
    if(prop?.surfaceOn){const p=surfacePose(zone,prop);if(p)return [{x:Math.floor(p.x+.5),y:Math.floor(p.y+.92)}];}
    if(g&&(object.interaction||prop.interaction)){const r=object.interaction||prop.interaction,cells=[];for(let y=0;y<r.d;y++)for(let x=0;x<r.w;x++)cells.push({x:g.x+r.x+x,y:g.y+r.y+y});return cells;}
    if(g){const cells=[];for(let y=g.d?g.y:g.y+g.h-1;y<(g.d?g.y+g.d:g.y+g.h);y++)for(let x=g.x;x<g.x+g.w;x++)cells.push({x,y});return cells;}
    return prop?.cells||[{x:object.x,y:object.y}];
  }
  function canInvestigate(zone,player,object){const front=frontCell(player);return interactionCells(zone,object).some(c=>c.x===front.x&&c.y===front.y);}
  function approach(zone, from, object,solved=[]) {
    const candidates=[],focus=focusPoint(zone,object);
    for(const cell of interactionCells(zone,object))for(let facing=0;facing<4;facing++){
      const [dx,dy]=FACING[facing],point={x:cell.x-dx,y:cell.y-dy};
      if(!walkable(zone,point.x,point.y,solved))continue;
      const path=findPath(zone,from,point,solved);if(!path.length&&(point.x!==from.x||point.y!==from.y))continue;
      candidates.push({point,cell,facing,path,focusDistance:Math.abs(cell.x-focus.x)+Math.abs(cell.y-focus.y)});
    }
    return candidates.sort((a,b)=>a.path.length-b.path.length||a.focusDistance-b.focusDistance)[0]||null;
  }
  function nearestFloor(zone, point,solved=[]) {
    const map = maps[zone]; if (walkable(zone, point.x, point.y,solved)) return { x: point.x, y: point.y };
    return { x: map.spawn[0], y: map.spawn[1] };
  }
  function attachmentPose(zone,prop){
    const building=maps[zone].buildings.find(b=>b.id===prop.attachment?.building);
    if(!building)return null;
    return {x:prop.x+.5,threadY:building.eaveY+.06,bottomY:building.frontY-.15,building};
  }
  function focusPoint(zone,object){
    const prop=maps[zone].props.find(p=>p.id===object.support),pose=prop&&attachmentPose(zone,prop);
    const surface=prop&&surfacePose(zone,prop);if(surface)return surface;
    if(pose)return {x:pose.x-.5,y:pose.bottomY-.92-prop.size*.45};
    if(prop?.grid){const g=prop.grid,f=object.focus||prop.focus||[.5,.4];return {x:g.x+g.w*f[0]-.5,y:g.top+g.h*f[1]-.92};}
    return {x:object.x+(object.focusOffset?.x||0),y:object.y+(object.focusOffset?.y||0)};
  }
  function propGroundY(zone,prop){
    const parent=prop.surfaceOn&&maps[zone].props.find(p=>p.id===prop.surfaceOn);
    const support=parent||prop,g=support.grid;
    return g?g.y+(g.d||1)-(support.walkableForeground||0)-.92:prop.y;
  }
  function surfacePose(zone,prop){const parent=prop.surfaceOn&&maps[zone].props.find(p=>p.id===prop.surfaceOn),g=parent?.grid;if(!g)return null;const [x,y]=prop.surfaceAnchor||[.5,.5];return {x:g.x+g.w*x-.5,y:g.top+g.h*y-.92};}
  return { LAYOUT_VERSION,maps,walkable,findPath,approach,nearestFloor,attachmentPose,focusPoint,frontCell,interactionCells,canInvestigate,propGroundY,surfacePose };
});
