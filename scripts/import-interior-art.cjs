/* Prepare immutable, native-resolution interior sheets. No runtime trimming or fitting.
 * Run after changing generated artwork/catalog: node scripts/import-interior-art.cjs
 * Uses Node built-ins only; supports non-interlaced 8-bit RGB/RGBA PNGs.
 */
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib');
const F=require('../furniture.js'),root=path.resolve(__dirname,'..');
const sources={
  riverPost:{file:'river-rail-lamp-v2.png',cols:1,rows:1},
  riverMemorial:{file:'river-memorial-terrace-v2.png',cols:1,rows:1},
  towerRoute:{file:'tower-route-props-v1.png',rects:[
    {x:0,y:0,w:690,h:505},{x:700,y:0,w:702,h:505},
    {x:0,y:562,w:595,h:560},{x:620,y:500,w:782,h:622}
  ]},
  lateProps:{file:'late-chapter-props-v1.png',cols:3,rows:2},
  towerDrive:{file:'tower-drive-wall-v2.png',rects:[
    {x:0,y:0,w:1145,h:919},{x:0,y:919,w:1145,h:455}
  ]},
  lateRail:{file:'late-chapter-railing-v1.png',cols:1,rows:1},
  lateEdges:{file:'late-chapter-edges-v1.png',cols:2,rows:2},
  lateWalls:{file:'late-chapter-walls-v1.png',rects:[
    {x:0,y:0,w:940,h:510},{x:940,y:0,w:596,h:497},
    {x:0,y:512,w:768,h:512},{x:768,y:480,w:768,h:544}
  ]},
  libraryReception:{file:'archive-reception-v5.png',cols:1,rows:1},
  libraryTools:{file:'archive-library-tools-v5.png',cols:2,rows:1},
  emptyReading:{file:'archive-empty-reading-set-v4.png',cols:1,rows:1},
  registrationSets:{file:'archive-registration-sets-v4.png',cols:2,rows:1},
  deskChairCombo:{file:'archive-desk-chair-combos-v2.png',cols:2,rows:1},
  archiveStudy:{file:'archive-study-set-v2.png',cols:2,rows:2},
  chairFamily:{file:'archive-chair-family-v2.png',cols:4,rows:2},
  archiveChairs:{file:'archive-reading-chairs.png',cols:2,rows:1},
  // Index 6 (card catalogue) is trimmed: the atlas has a stray sliver of a neighbouring object
  // at the far right of that cell, which would otherwise be drawn floating beside the cabinet.
  archiveArt:{file:'archive-furnishings.png',rects:(()=>{const r=[0,1].flatMap(row=>[0,1,2,3].map(i=>({x:Math.round(i*1774/4),y:row?512:0,w:Math.round((i+1)*1774/4)-Math.round(i*1774/4),h:row?375:512})));r[6]={x:887,y:512,w:420,h:375};return r;})()},
  archiveVariant:{file:'compact-furniture.png',rects:[{x:993,y:449,w:204,h:430}]},
  // Redrawn at 2x the 48px frame so the nearest-neighbour downsampler lands exactly 2:1.
  archiveRedraw:{file:'archive-redraw.png',rects:[{x:0,y:0,w:78,h:116},{x:78,y:0,w:104,h:144},{x:182,y:0,w:68,h:116}]},
  shrineDecor:{file:'shrine-furnishings.png',cols:4,rows:2},
  shrineAltar:{file:'shrine-votive-altar.png',cols:2,rows:1},
  prefab:{file:'grid-furniture.png',cols:4,rows:3},
  decor:{file:'grid-decor.png',cols:4,rows:3},
  gridInterior:{file:'grid-interior-redrawn.png',cols:5,rows:2},
  worktable:{file:'grid-worktables-v2.png',cols:3,rows:1},
  balanced:{file:'grid-furniture-balanced.png',cols:4,rows:2},
  balancedCounter:{file:'grid-counter-props-balanced.png',rects:[{x:0,y:0,w:900,h:724},{x:900,y:0,w:600,h:724},{x:1533,y:0,w:600,h:724}]}
};
const crcTable=Array.from({length:256},(_,n)=>{for(let i=0;i<8;i++)n=(n&1)?0xedb88320^(n>>>1):n>>>1;return n>>>0;});
function crc32(buf){let n=0xffffffff;for(const b of buf)n=crcTable[(n^b)&255]^(n>>>8);return(n^0xffffffff)>>>0;}
function chunk(type,data){const name=Buffer.from(type),out=Buffer.alloc(data.length+12);out.writeUInt32BE(data.length);name.copy(out,4);data.copy(out,8);out.writeUInt32BE(crc32(Buffer.concat([name,data])),data.length+8);return out;}
function encode(width,height,pixels){
  const head=Buffer.alloc(13);head.writeUInt32BE(width);head.writeUInt32BE(height,4);head[8]=8;head[9]=6;
  const raw=Buffer.alloc((width*4+1)*height);for(let y=0;y<height;y++)pixels.copy(raw,y*(width*4+1)+1,y*width*4,(y+1)*width*4);
  return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',head),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]);
}
function paeth(a,b,c){const p=a+b-c,aa=Math.abs(p-a),bb=Math.abs(p-b),cc=Math.abs(p-c);return aa<=bb&&aa<=cc?a:bb<=cc?b:c;}
function decode(file){
  const png=fs.readFileSync(file);if(!png.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])))throw new Error('Invalid PNG: '+file);
  const width=png.readUInt32BE(16),height=png.readUInt32BE(20);
  if(png[24]!==8||![2,6].includes(png[25])||png[28]!==0)throw new Error('Expected non-interlaced RGB/RGBA8: '+file);
  const data=[];for(let p=8;p<png.length;){const n=png.readUInt32BE(p),type=png.toString('ascii',p+4,p+8);if(type==='IDAT')data.push(png.subarray(p+8,p+8+n));p+=n+12;}
  const channels=png[25]===2?3:4,raw=zlib.inflateSync(Buffer.concat(data)),stride=width*channels,scan=Buffer.alloc(width*height*channels);
  for(let y=0;y<height;y++){const filter=raw[y*(stride+1)],start=y*stride;
    if(filter>4)throw new Error('Unknown PNG filter');
    for(let x=0;x<stride;x++){const a=x>=channels?scan[start+x-channels]:0,b=y?scan[start-stride+x]:0,c=y&&x>=channels?scan[start-stride+x-channels]:0;
      const prediction=[0,a,b,Math.floor((a+b)/2),paeth(a,b,c)][filter];scan[start+x]=(raw[y*(stride+1)+1+x]+prediction)&255;
    }
  }
  const pixels=channels===4?scan:Buffer.alloc(width*height*4);
  if(channels===3)for(let i=0;i<width*height;i++){scan.copy(pixels,i*4,i*3,i*3+3);pixels[i*4+3]=255;}
  return {width,height,pixels};
}
for(const source of Object.values(sources))Object.assign(source,decode(path.join(root,'art-src',source.file)));
function frame(source,sprite){
  if(source.rects){const r=source.rects[sprite];return {x:r.x+4,y:r.y+4,w:r.w-8,h:r.h-8};}
  const sw=source.width/source.cols,sh=source.height/source.rows;
  return {x:Math.round(sprite%source.cols*sw)+4,y:Math.round(Math.floor(sprite/source.cols)*sh)+4,w:Math.round(sw)-8,h:Math.round(sh)-8};
}
function bounds(source,sprites){
  const box={x:Infinity,y:Infinity,right:0,bottom:0};
  for(const sprite of sprites){const f=frame(source,sprite);
    for(let y=0;y<f.h;y++)for(let x=0;x<f.w;x++)if(source.pixels[((y+f.y)*source.width+x+f.x)*4+3]>96){
      box.x=Math.min(box.x,x);box.y=Math.min(box.y,y);box.right=Math.max(box.right,x+1);box.bottom=Math.max(box.bottom,y+1);
    }
  }
  if(!Number.isFinite(box.x))throw new Error('Empty sprite');return {...box,w:box.right-box.x,h:box.bottom-box.y};
}
const terrainArt={
  riverBankNorth:{atlas:'lateEdges',sprite:0,w:6,h:1},
  riverBankSouth:{atlas:'lateEdges',sprite:1,w:6,h:1},
  bridgeRailing:{atlas:'lateRail',sprite:0,w:6,h:1},
  stoneFooting:{atlas:'lateEdges',sprite:2,w:6,h:1},
  archiveSkirting:{atlas:'lateEdges',sprite:3,w:6,h:1},
  towerMasonry:{atlas:'lateWalls',sprite:0,w:5,h:2}
};
const manifest={version:1,sizes:[32,48],cell:3,columns:6,sprites:{}},jobs=[];let slotCursor=0;
for(const [kind,def] of Object.entries({...F.catalog,...terrainArt})){
  const source=sources[def.atlas];if(!source)throw new Error('No grid source for '+kind);
  const sprites=[def.sprite,...(Number.isInteger(def.completedSprite)?[def.completedSprite]:[])],crop=bounds(source,sprites);
  // art:[w,h] is the drawn size in cells; it may differ from the collision footprint.
  const aw=Array.isArray(def.art)?def.art[0]:def.w,ah=Array.isArray(def.art)?def.art[1]:def.h;
  manifest.sprites[kind]=sprites.map(sprite=>{
    const span=Math.ceil(aw/manifest.cell);if(span>manifest.columns||ah>manifest.cell)throw new Error('Sprite exceeds atlas row: '+kind);
    if(slotCursor%manifest.columns+span>manifest.columns)slotCursor+=manifest.columns-slotCursor%manifest.columns;
    const entry={col:slotCursor%manifest.columns,row:Math.floor(slotCursor/manifest.columns),w:aw,h:ah};slotCursor+=span;
    jobs.push({entry,source,sprite,crop,mount:!!def.mount,scale:def.importScale||1,mirror:!!def.mirror});return entry;
  });
}
manifest.rows=Math.ceil(slotCursor/manifest.columns);
for(const tile of manifest.sizes){
  const width=manifest.columns*manifest.cell*tile,height=manifest.rows*manifest.cell*tile,pixels=Buffer.alloc(width*height*4);
  for(const {entry,source,sprite,crop,mount,scale,mirror} of jobs){
    const f=frame(source,sprite),fit=F.fitArt(entry.w*tile*scale,entry.h*tile*scale,crop.w,crop.h,mount);
    // Uniform scale and integer placement are decided ONCE, during import.
    const dw=Math.round(fit.w),dh=Math.round(fit.h),ox=entry.col*manifest.cell*tile+Math.floor((entry.w*tile-dw)/2),oy=entry.row*manifest.cell*tile+(mount?Math.floor((entry.h*tile-dh)/2):entry.h*tile-dh);
    for(let y=0;y<dh;y++)for(let x=0;x<dw;x++){
      const sourceX=mirror?dw-1-x:x;
      const sx=f.x+crop.x+Math.min(crop.w-1,Math.floor((sourceX+.5)*crop.w/dw)),sy=f.y+crop.y+Math.min(crop.h-1,Math.floor((y+.5)*crop.h/dh));
      const from=(sy*source.width+sx)*4,to=((oy+y)*width+ox+x)*4;
      source.pixels.copy(pixels,to,from,from+4);
    }
  }
  const file='assets/interior-native-'+tile+'.png';fs.writeFileSync(path.join(root,file),encode(width,height,pixels));console.log(file+' '+width+'x'+height);
}
const moduleText='/* Generated by scripts/import-interior-art.cjs. Rectangles include transparent padding. */\n(function(root,factory){if(typeof module===\'object\'&&module.exports)module.exports=factory();else root.KiriInteriorArt=factory();})(globalThis,()=>('+JSON.stringify(manifest)+'));\n';
fs.writeFileSync(path.join(root,'interior-art.js'),moduleText);
console.log(jobs.length+' fixed sprite frames imported; originals retained.');
// The complete shrine building has its own larger native rectangle.
const hall={...decode(path.join(root,'art-src/shrine-hall.png')),cols:1,rows:1},hallCrop=bounds(hall,[0]);
for(const tile of [32,48]){
  const width=tile*9,height=tile*6,pixels=Buffer.alloc(width*height*4),fit=F.fitArt(width,height,hallCrop.w,hallCrop.h),dw=Math.round(fit.w),dh=Math.round(fit.h),ox=Math.floor((width-dw)/2),oy=height-dh,f=frame(hall,0);
  for(let y=0;y<dh;y++)for(let x=0;x<dw;x++){
    const sx=f.x+hallCrop.x+Math.min(hallCrop.w-1,Math.floor((x+.5)*hallCrop.w/dw)),sy=f.y+hallCrop.y+Math.min(hallCrop.h-1,Math.floor((y+.5)*hallCrop.h/dh));
    hall.pixels.copy(pixels,((oy+y)*width+ox+x)*4,(sy*hall.width+sx)*4,(sy*hall.width+sx)*4+4);
  }
  fs.writeFileSync(path.join(root,'assets/shrine-hall-native-'+tile+'.png'),encode(width,height,pixels));
}
// Large repeating ground material is also prepared once at each native tile size.
const shrinePaving=decode(path.join(root,'art-src/shrine-aged-paving-v2.png'));
const shrineEdge=decode(path.join(root,'art-src/shrine-moss-fringe.png'));
const towerFloor=decode(path.join(root,'art-src/tower-worn-floor-v1.png'));
for(const tile of [32,48]){
  const side=tile*8,pixels=Buffer.alloc(side*side*4);
  for(let y=0;y<side;y++)for(let x=0;x<side;x++){
    const sx=Math.floor((x+.5)*towerFloor.width/side),sy=Math.floor((y+.5)*towerFloor.height/side);
    const from=(sy*towerFloor.width+sx)*4;
    towerFloor.pixels.copy(pixels,(y*side+x)*4,from,from+4);
  }
  fs.writeFileSync(path.join(root,'assets/tower-worn-floor-native-'+tile+'.png'),encode(side,side,pixels));
}
for(const tile of [32,48]){
  const size=tile*6,pixels=Buffer.alloc(size*size*4);
  for(let y=0;y<size;y++)for(let x=0;x<size;x++){
    const sx=Math.min(shrinePaving.width-1,Math.floor((x+.5)*shrinePaving.width/size)),sy=Math.min(shrinePaving.height-1,Math.floor((y+.5)*shrinePaving.height/size));
    shrinePaving.pixels.copy(pixels,(y*size+x)*4,(sy*shrinePaving.width+sx)*4,(sy*shrinePaving.width+sx)*4+4);
  }
  fs.writeFileSync(path.join(root,'assets/shrine-paving-v2-native-'+tile+'.png'),encode(size,size,pixels));
  const width=tile*6,height=tile*2,edgePixels=Buffer.alloc(width*height*4),fit=F.fitArt(width,height,shrineEdge.width,shrineEdge.height,true);
  const dw=Math.round(fit.w),dh=Math.round(fit.h),ox=Math.floor((width-dw)/2),oy=Math.floor((height-dh)/2);
  for(let y=0;y<dh;y++)for(let x=0;x<dw;x++){
    const sx=Math.min(shrineEdge.width-1,Math.floor((x+.5)*shrineEdge.width/dw)),sy=Math.min(shrineEdge.height-1,Math.floor((y+.5)*shrineEdge.height/dh));
    shrineEdge.pixels.copy(edgePixels,((y+oy)*width+x+ox)*4,(sy*shrineEdge.width+sx)*4,(sy*shrineEdge.width+sx)*4+4);
  }
  fs.writeFileSync(path.join(root,'assets/shrine-fringe-native-'+tile+'.png'),encode(width,height,edgePixels));
}
// Hand lantern states share a crop and scale so the handle never jumps on switch.
const handLamp={...decode(path.join(root,'art-src/guide-lantern-states.png')),cols:5,rows:1},handCrop=bounds(handLamp,[0,1,2,3,4]);
for(const [tile,w,h] of [[32,10,14],[48,16,22]]){
  const pixels=Buffer.alloc(w*5*h*4),fit=F.fitArt(w,h,handCrop.w,handCrop.h,true),dw=Math.round(fit.w),dh=Math.round(fit.h),ox=Math.floor((w-dw)/2),oy=Math.floor((h-dh)/2);
  for(let sprite=0;sprite<5;sprite++){const f=frame(handLamp,sprite);for(let y=0;y<dh;y++)for(let x=0;x<dw;x++){
    const sx=f.x+handCrop.x+Math.min(handCrop.w-1,Math.floor((x+.5)*handCrop.w/dw)),sy=f.y+handCrop.y+Math.min(handCrop.h-1,Math.floor((y+.5)*handCrop.h/dh));
    handLamp.pixels.copy(pixels,((y+oy)*w*5+sprite*w+x+ox)*4,(sy*handLamp.width+sx)*4,(sy*handLamp.width+sx)*4+4);
  }}
  fs.writeFileSync(path.join(root,'assets/guide-lantern-states-native-'+tile+'.png'),encode(w*5,h,pixels));
}
// Inventory UI and the loose memory photo also use prepared pixel rectangles.
const icons={...decode(path.join(root,'art-src/inventory-items.png')),cols:4,rows:3};
for(const size of [12,16,48]){
  const width=size*4,height=size*3,pixels=Buffer.alloc(width*height*4);
  for(let sprite=0;sprite<12;sprite++){
    const f=frame(icons,sprite),crop=bounds(icons,[sprite]),fit=F.fitArt(size-2,size-2,crop.w,crop.h,true),dw=Math.round(fit.w),dh=Math.round(fit.h),ox=sprite%4*size+Math.floor((size-dw)/2),oy=Math.floor(sprite/4)*size+Math.floor((size-dh)/2);
    for(let y=0;y<dh;y++)for(let x=0;x<dw;x++){
      const sx=f.x+crop.x+Math.min(crop.w-1,Math.floor((x+.5)*crop.w/dw)),sy=f.y+crop.y+Math.min(crop.h-1,Math.floor((y+.5)*crop.h/dh)),from=(sy*icons.width+sx)*4,to=((oy+y)*width+ox+x)*4;
      icons.pixels.copy(pixels,to,from,from+4);
    }
  }
  fs.writeFileSync(path.join(root,'assets/item-icons-'+size+'.png'),encode(width,height,pixels));
}
