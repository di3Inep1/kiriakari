// Offline only. Run with Node, sharp and @napi-rs/canvas.
const {createCanvas,loadImage}=require('@napi-rs/canvas');
const sharp=require('sharp'), fs=require('fs');
process.chdir(__dirname);
const W=144,H=224,N=24,CELL=96;
function surface(w=W,h=H){
  return createCanvas(w,h).getContext('2d');
}
async function sources(name){
  const {data,info}=await sharp(name+'.png').ensureAlpha().raw().toBuffer({resolveWithObject:true});
  const {width:w,height:h}=info;
  // Remove the faint transparent haze outside each painted silhouette.
  for(let i=3;i<data.length;i+=4)data[i]=Math.max(0,Math.min(255,(data[i]-48)*1.52));
  const out=[];
  for(let row=0;row<4;row++){
    const poses=[];
    for(let col=0;col<2;col++){
      let l=w,t=h,r=0,b=0;
      for(let y=h*row/4;y<h*(row+1)/4-(name=='aoi' && row>0 && row<3?26:0);y++)for(let x=Math.floor(w*col/4);x<w*(col+1)/4;x++){
        if(data[4*(y*w+x)+3]<128)continue;
        l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y);
      }
      const src=await loadImage(await sharp(data,{raw:info}).extract({left:l,top:t,width:r-l+1,height:b-t+1}).resize({height:212}).png().toBuffer());
      const g=surface();
      g.drawImage(src,Math.floor((W-src.width)/2),12);
      poses.push(g.canvas);
    }
    out.push(poses);
  }
  return out;
}
// Coordinates in the normalized 4x drawing. Profile arm cuts follow the sleeve.
const side={
  mio:[[66,110,174,68,153,11],[77,109,172,76,152,11]],
  riku:[[80,109,166,81,150,11],[63,108,164,63,148,11]],
  aoi:[[62,107,172,64,150,10],[81,107,172,79,150,10]]
};
const soleX=[0,-16,-32,-41,-44,-44,-42,-38,-33,-28,-22,-16,-9,-2,6,14,22,30,37,42,44,41,32,16];
const heel=[0,0,0,5,12,19,25,29,31,32,31,29,26,22,18,14,11,9,7,5,3,1,0,0];
const pitch=[0,0,0,12,24,34,43,49,52,52,49,43,35,26,16,7,0,-6,-11,-14,-15,-10,0,0];
const rad=Math.PI/180;
function band(g,img,x,y,w,h,dx,dy,dw=w,dh=h){
  g.drawImage(img,x,y,w,h,dx,dy,dw,dh);
}
function shade(img){
  const s=surface();s.drawImage(img,0,0);
  s.globalCompositeOperation='source-atop';
  s.fillStyle='rgba(23,18,38,.34)';s.fillRect(0,0,W,H);
  return s.canvas;
}
function polygon(g,pts){
  g.beginPath();pts.forEach(([x,y],i)=>i?g.lineTo(x,y):g.moveTo(x,y));g.closePath();g.clip();
}
// Align each painted segment to its two joints. Shoes rotate as rigid pieces.
function bone(g,img,x,y,w,h,a,b){
  const dx=b[0]-a[0],dy=b[1]-a[1];
  g.save();g.translate(...a);g.rotate(-Math.atan2(dx,dy));
  band(g,img,x-w/2,y,w,h,-w/2,-3,w,Math.hypot(dx,dy)+6);
  g.restore();
}
function profile(name,dir,img){
  const [sx,sy,hem,hx,hy,r]=side[name][dir-1], sign=dir===1?-1:1;
  const ankle={mio:[69,75],riku:[72,70],aoi:[62,81]}[name][dir-1];
  const arm=surface(),body=surface();
  const pts=[[sx-6,sy-8],[sx+5,sy-8],[sx+r,sy-2],[hx+r,hy+6],[hx+5,hy+11],[hx-6,hy+11],[hx-r,hy+6],[sx-r,sy]];
  polygon(arm,pts);arm.drawImage(img,0,0);
  band(body,img,0,0,W,hem,0,0);
  body.save();polygon(body,pts);
  // Fill behind the moving sleeve with the matching jacket, waistband and pleats.
  const fabric={mio:['#d8b99f','#343044',143],riku:['#313149','#373444',158],aoi:['#dec8bb','#332d44',128]}[name];
  body.fillStyle=fabric[0];body.fillRect(sx-18,sy,36,fabric[2]-sy);
  body.fillStyle=fabric[1];body.fillRect(sx-18,fabric[2],36,hem-fabric[2]);
  body.fillStyle='#241d3344';body.fillRect(sx+1,sy,4,hem-sy);
  body.restore();
  const dark=shade(img),darkArm=shade(arm.canvas);
  return (g,i,bob)=>{
    function swing(k,far){
      const angle=sign*(30*Math.sin((k-12)*Math.PI/12)-8)*rad;
      g.save();g.translate(sx+(far?sign*8:0),sy+bob);g.rotate(angle);
      g.drawImage(far?darkArm:arm.canvas,-sx,-sy);g.restore();
      return [sx+(hx-sx)*Math.cos(angle)-(hy-sy)*Math.sin(angle),sy+bob+(hy-sy)*Math.cos(angle)+(hx-sx)*Math.sin(angle)];
    }
    function leg(k,far){
      const paint=far?dark:img;
      const dx=soleX[k],up=heel[k],tilt=pitch[k]*rad;
      // During support (-2..2) travel is exactly -16 source pixels per tick.
      const hip=[ankle,hem-14+bob],foot=[ankle+sign*dx,204-up];
      const knee=[ankle+sign*(dx*.52+up*.68+2), (hip[1]+foot[1])*.5+up*.14];
      const width=name==='riku'?29:25;
      bone(g,paint,ankle,hem+1,width,10,hip,knee);
      bone(g,paint,ankle,hem+10,width,204-hem-10,knee,foot);
      g.save();g.translate(...foot);g.rotate(sign*tilt);
      band(g,paint,ankle-32,200,64,24,-32,-4);g.restore();
    }
    if(i<0){g.drawImage(img,0,0);return [hx,hy];}
    const near=dir===1?i:(i+12)%24,far=(near+12)%24;
    swing(far,true);leg(far,true);leg(near,false);
    g.drawImage(body.canvas,0,bob);
    return swing(near,false);
  };
}
function vertical(name,dir,img,stride){
  const back=dir===3,mid=name==='aoi'?71:72;
  const hem={mio:back?174:177,riku:171,aoi:back?170:174}[name];
  const dark=shade(img);
  return (g,i,bob)=>{
    const hand=[back?38:106,151+bob];
    if(i<0){g.drawImage(img,0,0);return hand;}
    for(let j=0;j<2;j++){
      const k=(i+((back?j:1-j)*12))%24;
      const depth=soleX[k]*(back?-1:1);
      const lift=heel[k]*(back?.82:.56)+Math.max(0,-depth)*.17;
      const x=j?mid:mid-34,shoeH=23+depth*.045;
      const y=224-lift-shoeH;
      const drawLeg=paint=>{
        band(g,paint,x,hem,34,201-hem,x,hem+bob-2,34,y-hem-bob+3);
        band(g,paint,x,201,34,23,x,y,34,shoeH);
      };
      drawLeg(img);g.globalAlpha=Math.max(0,-depth/50);drawLeg(dark);g.globalAlpha=1;
      // Reveal the painted sole as the rear heel tips toward the viewer.
      if(back && name!=='aoi' && heel[k]>4){
        g.globalAlpha=Math.min(1,(heel[k]-4)/20);
        const center=mid+(j?12:-12);
        band(g,stride,name==='mio'?56:52,204,20,17,center-10,y+4,20,shoeH-5);
        g.globalAlpha=1;
      }
    }
    band(g,img,0,0,W,hem,0,bob);
    for(let j=0;j<2;j++){
      const k=(i+((back?j:1-j)*12))%24;
      const reach=Math.sin(k*Math.PI/12)*(back?-1:1);
      const edge=name==='aoi'?50:name==='riku'?49:48;
      const start=name==='aoi'?124:114,end=164;
      const x=j?W-edge:0,scale=1-.13*reach*reach-.10*reach;
      // Taper the sleeve's motion to zero at the seam with the chest.
      for(let u=0;u<edge;u++){
        const t=Math.min(1,(j?u:edge-1-u)/6);
        const h=(end-start)*(1+(scale-1)*t);
        g.clearRect(x+u,start+bob,1,hem-start);
        band(g,img,x+u,start,1,end-start,x+u,start+bob,1,h);
        band(g,img,x+u,end,1,hem-end,x+u,start+bob+h,1,hem-start-h);
      }
      if(j===(back?0:1))hand[1]=start+(151-start)*scale+bob;
    }
    return hand;
  };
}
async function main(){
  for(const name of ['mio','riku','aoi']){
    const rows=await sources(name),sheet=surface(CELL*(N+1),112*4),hands=[];
    if(name==='mio'){
      // The generated left profile omitted her gold barrette.
      band(rows[1][0].getContext('2d'),rows[0][0],96,42,16,19,68,45);
    }
    for(let d=0;d<4;d++){
      const draw=(d===1||d===2?profile:vertical)(name,d,...rows[d]);
      for(let i=-1;i<N;i++){
        const g=surface(2*CELL,H);
        g.translate(CELL-W/2,0);
        const bob=i<0?0:-2*Math.round(2*Math.sin(i*Math.PI/12)**2);
        const [x,y]=draw(g,i,bob);
        hands.push([+(x/4-18).toFixed(2),+(y/4-51).toFixed(2)]);
        const pose=await sharp(g.canvas.toBuffer('image/png')).resize(CELL,112).png().toBuffer();
        sheet.drawImage(await loadImage(pose),(i+1)*CELL,d*112);
      }
    }
    fs.writeFileSync('../../godot/content/'+name+'-stride.png',sheet.canvas.toBuffer('image/png'));
    if(name==='mio')fs.writeFileSync('../../godot/content/stride-hands.json',JSON.stringify(hands)+'\n');
  }
}
main();
