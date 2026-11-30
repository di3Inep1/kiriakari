/* Integer-cell furniture prefabs. Art, collision and interaction share this geometry. */
(function(root,factory){const api=factory();if(typeof module==='object'&&module.exports)module.exports=api;else root.KiriFurniture=api;})(globalThis,function(){
  'use strict';
  const catalog={
    lampCabinet:{atlas:'gridInterior',sprite:0,w:2,d:1,h:2,completedFlag:'lampFound',completedSprite:1,focus:[.72,.22]},
    dutyDesk:{atlas:'balanced',sprite:4,w:2,d:1,h:1,focus:[.3,.35]},
    parcelShelf:{atlas:'balancedCounter',sprite:1,w:2,d:1,h:1,completedFlag:'parcelTaken',completedSprite:2,focus:[.5,.4]},
    maintenanceBench:{atlas:'balanced',sprite:5,w:2,d:1,h:1,focus:[.24,.4]},
    serviceCounter:{atlas:'balancedCounter',sprite:0,w:3,d:1,h:1},
    waitingBench:{atlas:'prefab',sprite:0,w:3,d:1,h:1},
    sideBench:{atlas:'prefab',sprite:1,w:1,d:3,h:3,facing:'west'},
    ticketCubby:{atlas:'gridInterior',sprite:2,w:1,d:1,h:2},
    luggage:{atlas:'gridInterior',sprite:3,w:1,d:1,h:1},
    wallClock:{atlas:'gridInterior',sprite:4,w:1,d:0,h:1,mount:'back-wall'},
    wallLamp:{atlas:'gridInterior',sprite:5,w:1,d:0,h:1,mount:'back-wall'},
    repairTable:{atlas:'balanced',sprite:0,w:2,d:2,h:2,completedFlag:'helpedNagi',completedSprite:1,focus:[.25,.42]},
    pasteTable:{atlas:'balanced',sprite:2,w:2,d:2,h:2,focus:[.24,.42]},
    notesTable:{atlas:'balanced',sprite:3,w:2,d:1,h:1,focus:[.3,.4]},
    paperShelf:{atlas:'balanced',sprite:7,w:2,d:1,h:1},
    dryingRack:{atlas:'balanced',sprite:6,w:2,d:1,h:1},
    stool:{atlas:'prefab',sprite:11,w:1,d:1,h:1},
    stockBasket:{atlas:'gridInterior',sprite:8,w:1,d:1,h:1},
    sideShelf:{atlas:'gridInterior',sprite:9,w:1,d:2,h:2,facing:'west'},
    wardrobe:{atlas:'decor',sprite:0,w:2,d:1,h:2},
    lowCupboard:{atlas:'decor',sprite:1,w:2,d:1,h:1},
    screen:{atlas:'decor',sprite:2,w:2,d:1,h:2},
    sideScreen:{atlas:'decor',sprite:3,w:1,d:2,h:2},
    fern:{atlas:'decor',sprite:4,w:1,d:1,h:1},
    camellia:{atlas:'decor',sprite:5,w:1,d:1,h:1},
    routeBoard:{atlas:'decor',sprite:6,w:2,d:0,h:1,mount:'back-wall'},
    landscape:{atlas:'decor',sprite:7,w:1,d:0,h:1,mount:'back-wall'},
    shojiWindow:{atlas:'decor',sprite:8,w:2,d:0,h:2,mount:'back-wall',focus:[.5,.6]},
    narrowWindow:{atlas:'decor',sprite:9,w:1,d:0,h:2,mount:'back-wall'},
    umbrellaStand:{atlas:'decor',sprite:10,w:1,d:1,h:2},
    coatRack:{atlas:'decor',sprite:11,w:2,d:0,h:1,mount:'back-wall'},
    shrineAltar:{atlas:'shrineAltar',sprite:0,w:3,d:1,h:1,completedPuzzle:'shrine',completedSprite:1,focus:[.5,.42]},
    emaRack:{atlas:'shrineDecor',sprite:0,w:2,d:1,h:2},
    waterBasin:{atlas:'shrineDecor',sprite:1,w:3,d:1,h:2},
    stoneToro:{atlas:'shrineDecor',sprite:2,w:1,d:1,h:2},
    shrineFox:{atlas:'shrineDecor',sprite:3,w:1,d:1,h:1},
    hokora:{atlas:'shrineDecor',sprite:4,w:3,d:2,h:3},
    saisen:{atlas:'shrineDecor',sprite:5,w:2,d:1,h:1},
    omikuji:{atlas:'shrineDecor',sprite:6,w:2,d:1,h:2},
    torii:{atlas:'shrineDecor',sprite:7,w:3,d:1,h:3},
    libraryShelf:{atlas:'archiveArt',sprite:0,w:2,d:1,h:3},
    recordCabinet:{atlas:'archiveArt',sprite:1,w:2,d:1,h:2,completedPuzzle:'archive',completedSprite:2,focus:[.6,.45]},
    libraryReception:{atlas:'libraryReception',sprite:0,w:6,d:3,h:3,solidCells:[[0,0],[5,0],[0,1],[5,1],...[0,1,2,3,4,5].map(x=>[x,2])]},
    bookTrolley:{atlas:'libraryTools',sprite:0,w:1,d:1,h:1,importScale:.8},
    bookLadder:{atlas:'libraryTools',sprite:1,w:1,d:1,h:2},
    riverRailEnd:{atlas:'lateProps',sprite:1,w:1,d:1,h:1},
    riverRailEndReverse:{atlas:'lateProps',sprite:1,w:1,d:1,h:1,mirror:true},
    riverLamp:{atlas:'riverPost',sprite:0,w:1,d:1,h:2,importScale:.62},
    clockToolCabinet:{atlas:'towerRoute',sprite:1,w:2,d:1,h:2},
    clockCounterweight:{atlas:'towerRoute',sprite:2,w:1,d:1,h:1,focus:[.5,.46]},
    towerFacade:{atlas:'towerRoute',sprite:3,w:5,d:2,h:3},
    riverMemorial:{atlas:'riverMemorial',sprite:0,w:3,d:2,h:3,
      solidCells:[[0,0],[1,0],[2,0]],interaction:{x:1,y:0,w:1,d:1},focus:[.5,.48],walkableForeground:1},
    towerClockwork:{atlas:'towerDrive',sprite:0,w:5,d:1,h:3,focus:[.5,.58]},
    towerChainGuard:{atlas:'towerDrive',sprite:1,w:1,d:0,h:2,mount:'back-wall'},
    towerLedger:{atlas:'lateProps',sprite:5,w:1,d:1,h:1,focus:[.5,.34]},
    towerWindow:{atlas:'lateWalls',sprite:1,w:3,d:0,h:2,mount:'back-wall'},
    archiveDoor:{atlas:'lateWalls',sprite:2,w:1,d:0,h:2,mount:'back-wall'},
    towerDoor:{atlas:'lateWalls',sprite:3,w:1,d:0,h:2,mount:'back-wall'},
    emptyReadingSet:{atlas:'emptyReading',sprite:0,w:2,d:2,h:2},
    mailDeskSet:{atlas:'registrationSets',sprite:0,w:2,d:2,h:2,focus:[.3,.65],interaction:{x:0,y:1,w:2,d:1}},
    registerDeskSet:{atlas:'registrationSets',sprite:1,w:2,d:2,h:2,focus:[.3,.65],interaction:{x:0,y:1,w:2,d:1}},
    readingDeskSet:{atlas:'deskChairCombo',sprite:0,w:2,d:2,h:2,focus:[.27,.65],interaction:{x:0,y:1,w:2,d:1}},
    recordingDeskSet:{atlas:'deskChairCombo',sprite:1,w:2,d:2,h:2,focus:[.27,.65],interaction:{x:0,y:1,w:2,d:1}},
    libraryDesk:{atlas:'archiveStudy',sprite:0,w:2,d:1,h:1,focus:[.25,.35]},
    tapeDesk:{atlas:'archiveStudy',sprite:2,w:2,d:1,h:1,focus:[.25,.35]},
    documentDesk:{atlas:'archiveStudy',sprite:1,w:2,d:1,h:1,focus:[.65,.4]},
    cardCatalogue:{atlas:'archiveRedraw',sprite:1,w:1,d:1,h:2,art:[1,1.5]},
    libraryBoard:{atlas:'archiveArt',sprite:7,w:2,d:0,h:1,mount:'back-wall'},
    readingChairSouth:{atlas:'chairFamily',sprite:0,w:1,d:1,h:1,art:[.875,1],facing:'south'},
    readingChairNorth:{atlas:'chairFamily',sprite:1,w:1,d:1,h:1,art:[.875,1],facing:'north'},
    readingChairEast:{atlas:'chairFamily',sprite:2,w:1,d:1,h:1,art:[.875,1],facing:'east'},
    readingChairWest:{atlas:'chairFamily',sprite:3,w:1,d:1,h:1,art:[.875,1],facing:'west'},
    sittingChairSouth:{atlas:'chairFamily',sprite:4,w:1,d:1,h:1,facing:'south'},
    sittingChairNorth:{atlas:'chairFamily',sprite:5,w:1,d:1,h:1,facing:'north'},
    sittingChairEast:{atlas:'chairFamily',sprite:6,w:1,d:1,h:1,facing:'east'},
    sittingChairWest:{atlas:'chairFamily',sprite:7,w:1,d:1,h:1,facing:'west'}
  };
  function place(map,id,kind,x,y){
    const def=catalog[kind];if(!def)throw new Error('Unknown furniture: '+kind);
    if(!Number.isInteger(x)||!Number.isInteger(y))throw new Error('Furniture needs integer cells: '+id);
    if(x<0||x+def.w>map.w||y<0||y+(def.mount?def.h:def.d)>map.h)throw new Error('Furniture outside room: '+id);
    const grid={x,y,w:def.w,d:def.d,h:def.h,top:def.mount?y:y+def.d-def.h};
    if(def.mount)for(const other of map.props.filter(p=>p.mount&&p.grid)){
      const a=other.grid;if(x<a.x+a.w&&x+def.w>a.x&&y<a.top+a.h&&y+def.h>a.top)throw new Error('Overlapping wall fixtures: '+id);
    }
    const cells=def.solidCells||Array.from({length:def.d},(_,dy)=>Array.from({length:def.w},(_,dx)=>[dx,dy])).flat();
    for(const [dx,dy] of cells){
      if(!Number.isInteger(dx)||!Number.isInteger(dy)||dx<0||dx>=def.w||dy<0||dy>=def.d)throw new Error('Invalid furniture footprint: '+id);
      if(map.solids[(y+dy)*map.w+x+dx])throw new Error('Overlapping furniture: '+id+' at '+(x+dx)+','+(y+dy));
    }
    for(const [dx,dy] of cells)map.solids[(y+dy)*map.w+x+dx]=true;
    const prop={...def,id,kind,grid,x:x+Math.floor(def.w/2),y:y+(def.mount?def.h-1:def.d-1)};
    map.props.push(prop);return prop;
  }
  // Import-time fitting only. Gameplay reads prepared sheets at native size.
  function fitArt(width,height,sourceWidth,sourceHeight,mount=false){
    const scale=Math.min(width/sourceWidth,height/sourceHeight),w=sourceWidth*scale,h=sourceHeight*scale;
    return {x:(width-w)/2,y:mount?(height-h)/2:height-h,w,h};
  }
  return {catalog,place,fitArt};
});
