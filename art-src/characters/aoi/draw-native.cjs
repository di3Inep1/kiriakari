// Aoi's standing poses are drawn on the actual 36 x 56 game grid.
// Usage: node draw-native.cjs path/to/aoi-actor-native.png
const fs = require('node:fs');
const zlib = require('node:zlib');

const width = 36;
const height = 56;
const palette = {
  ink: 0x211d30, hair: 0x33334f, hairLight: 0x505574, hairGlint: 0x66688a,
  berryDark: 0x773c55, berry: 0xab5270, berryLight: 0xcd7290,
  goldDark: 0x986231, gold: 0xe5ac48, goldLight: 0xffda76,
  skinDark: 0x9e625b, skinShade: 0xd39379, skin: 0xf2b89a, skinLight: 0xffd2ae,
  eye: 0x2d2440, blush: 0xd78579, white: 0xf0e8df, whiteLight: 0xfff3e6,
  whiteShade: 0xb9aebc, seam: 0x83798e, redDark: 0x70334b, red: 0xae4757,
  redLight: 0xce656c, navy: 0x354363, navyLight: 0x53617e, navyShade: 0x29344e,
  shoe: 0x51323a, shoeLight: 0x825240, sole: 0x352632,
};

function canvas() {
  const data = Buffer.alloc(width * height * 4);
  function dot(x, y, color) {
    if (x < 0 || x >= width || y < 0 || y >= height) throw Error(`Pixel outside frame: ${x},${y}`);
    const rgb = palette[color];
    if (rgb === undefined) throw Error(`Unknown color: ${color}`);
    const at = (y * width + x) * 4;
    data[at] = rgb >> 16;
    data[at + 1] = rgb >> 8;
    data[at + 2] = rgb;
    data[at + 3] = 255;
  }
  function line(color, points) {
    for (let i = 2; i < points.length; i += 2) {
      let x = points[i - 2], y = points[i - 1];
      const endX = points[i], endY = points[i + 1];
      const dx = Math.abs(endX - x), dy = -Math.abs(endY - y);
      const sx = x < endX ? 1 : -1, sy = y < endY ? 1 : -1;
      let error = dx + dy;
      while (true) {
        dot(x, y, color);
        if (x === endX && y === endY) break;
        const twice = 2 * error;
        if (twice >= dy) { error += dy; x += sx; }
        if (twice <= dx) { error += dx; y += sy; }
      }
    }
  }
  function shape(color, points, rim) {
    for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
      let inside = false;
      for (let i = 0, j = points.length - 2; i < points.length; j = i, i += 2) {
        const xi = points[i], yi = points[i + 1], xj = points[j], yj = points[j + 1];
        if ((yi > y + 0.5) !== (yj > y + 0.5) && x + 0.5 < (xj - xi) * (y + 0.5 - yi) / (yj - yi) + xi) inside = !inside;
      }
      if (inside) dot(x, y, color);
    }
    line(color, [...points, points[0], points[1]]);
    if (rim) line(rim, [...points, points[0], points[1]]);
  }
  return {data, dot, line, shape};
}

function legPair({shape, line}, back) {
  const lit = back ? 'skinShade' : 'skin';
  shape(lit, [11,39,17,39,17,47,16,50,11,50,10,47], 'ink');
  shape(lit, [19,39,25,39,25,48,24,50,19,50,18,46], 'ink');
  line('skinDark', [12,42,15,42]);
  line('skinDark', [20,42,23,42]);
  shape('navy', [11,47,16,47,16,52,10,53,10,49], 'ink');
  shape('navy', [19,47,24,47,25,50,25,53,19,53], 'ink');
  line('navyLight', [11,48,14,48]);
  line('navyLight', [20,48,23,48]);
  shape('shoe', [11,51,16,51,17,53,16,55,10,55,9,54,9,52], 'ink');
  shape('shoe', [19,51,24,51,26,53,26,54,25,55,19,55,18,54], 'ink');
  line('shoeLight', back ? [11,53,15,53] : [10,53,15,53]);
  line('shoeLight', [20,53,24,53]);
}

function body({shape, line}, back) {
  shape('skin', [8,28,12,28,11,34,10,38,7,39,5,37,6,33], 'ink');
  shape('skinShade', [24,28,27,28,28,33,30,37,28,39,25,38,24,34], 'ink');
  line('skinLight', [7,35,7,37]);
  shape('navyShade', [13,32,22,32,26,39,26,41,23,42,12,42,9,41,10,38], 'ink');
  shape('navy', [13,35,21,35,24,40,22,41,11,41], 'navy');
  line('navyLight', [13,37,12,39,12,40]);
  line('navyLight', [17,38,16,41]);
  line('navy', [21,38,22,40]);
  shape('whiteShade', [14,20,21,20,26,23,28,27,27,30,24,30,23,27,22,31,23,34,12,34,13,31,12,27,11,30,6,30,7,25,9,23], 'ink');
  shape('white', [10,24,14,22,20,22,23,24,22,27,21,31,22,32,13,32,14,29,12,26,10,28,7,28], 'white');
  line('whiteLight', [9,25,10,24,13,23]);
  line('whiteLight', [7,29,10,29]);
  line('white', [25,29,27,29]);
  if (back) {
    line('seam', [14,24,17,25,20,24]);
    line('whiteShade', [21,26,21,30,19,32]);
  } else {
    line('seam', [13,23,16,26,18,25,21,23]);
    line('whiteLight', [17,28,17,31]);
    shape('redDark', [14,26,17,27,20,26,21,28,20,29,18,28,19,31,17,30,15,31,16,28,14,29]);
    line('red', [15,27,17,28,20,27]);
    line('redLight', [16,27,18,27]);
  }
  shape('navyShade', [11,33,14,32,18,34,22,32,25,34,24,37,20,36,18,37,15,36,12,37,10,36], 'ink');
  line('navyLight', [12,34,15,34,17,35,20,35,23,34]);
  if (!back) {
    line('navy', [17,35,16,38,14,39]);
    line('navyLight', [18,35,20,37]);
    line('navyShade', [19,36,21,39]);
  }
}

function bow({shape, line}, x, y) {
  shape('goldDark', [x,y+2,x+1,y-1,x+4,y,x+5,y+2,x+8,y+1,x+9,y+3,x+8,y+5,x+5,y+4,x+7,y+7,x+5,y+7,x+3,y+4,x+1,y+5], 'ink');
  shape('gold', [x+1,y+1,x+3,y,x+4,y+2,x+3,y+3,x+1,y+4]);
  shape('gold', [x+5,y+2,x+8,y+2,x+8,y+4,x+6,y+3]);
  line('goldLight', [x+1,y+1,x+2,y+1]);
  line('goldLight', [x+4,y+2,x+4,y+3]);
}

function frontal(back) {
  const p = canvas();
  const {shape, line, dot} = p;
  legPair(p, back);
  body(p, back);
  if (!back) {
    shape('hair', [19,5,23,2,28,3,31,7,32,13,31,19,28,23,25,24,25,20,23,16,22,10], 'ink');
    line('hairLight', [25,4,28,6,29,11,29,15]);
    line('berryDark', [28,6,30,11,30,16,28,21]);
    line('berry', [28,7,29,10,30,14,29,18]);
    shape('skinShade', [13,8,22,8,26,12,26,16,24,19,21,22,15,22,11,20,8,17,8,12], 'ink');
    shape('skin', [10,12,13,10,21,10,24,12,24,17,22,20,19,20,18,21,14,20,11,18,10,16]);
    shape('hair', [8,15,6,12,7,7,10,4,15,2,21,2,25,4,28,8,27,15,25,17,24,13,22,12,20,9,19,12,16,14,13,12,10,15,9,19,7,18], 'ink');
    line('hairLight', [8,10,10,7,14,5,18,4,21,4]);
    line('hairGlint', [11,7,14,6,17,5]);
    line('berryDark', [10,8,9,12,8,16,8,18]);
    line('berry', [10,8,9,11,9,14]);
    line('hairLight', [20,6,22,7,24,10]);
    line('eye', [11,15,13,15,13,16]);
    line('eye', [19,15,21,15,21,16]);
    dot(12,16,'hairLight'); dot(20,16,'hairLight');
    dot(17,17,'skinLight'); dot(16,19,'blush'); dot(17,19,'skinDark');
    dot(24,18,'goldLight');
    bow(p,21,3);
  } else {
    shape('hair', [8,17,7,12,8,7,11,4,17,2,24,3,28,6,30,10,30,16,28,21,25,23,22,23,20,21,15,22,12,23,9,21], 'ink');
    line('hairLight', [9,13,10,8,14,5,18,4,22,5]);
    line('berry', [10,10,9,13,10,18,11,20]);
    line('berryDark', [26,8,28,12,28,17,26,21]);
    bow(p,13,3);
    shape('hair', [17,5,22,5,25,8,26,13,25,18,22,22,19,23,14,21,13,18,14,14,14,10], 'ink');
    line('hairLight', [18,6,17,10,17,14,15,18]);
    line('hairGlint', [19,6,19,9,18,12]);
    line('berryDark', [22,8,24,11,24,14,23,18,21,20]);
    line('berry', [22,8,23,10,24,13]);
  }
  return p.data;
}

function side(right) {
  const p = canvas();
  const {shape, line, dot} = p;
  shape('skinShade', [15,39,20,40,20,47,19,50,15,51,14,47], 'ink');
  shape('navyShade', [15,47,19,47,19,52,13,53,12,52,13,50], 'ink');
  shape('shoe', [14,51,19,51,20,54,19,55,11,55,10,54,11,52], 'ink');
  shape('skin', [17,39,22,39,23,45,21,48,21,50,17,50,16,47], 'ink');
  line('skinLight', [18,43,18,46]);
  shape('navy', [17,47,21,47,21,51,19,53,15,52], 'ink');
  line('navyLight', [17,48,20,48]);
  shape('shoe', [17,51,21,51,22,54,21,55,13,55,12,54,13,52], 'ink');
  line('shoeLight', [14,53,19,53]);
  shape('navyShade', [15,33,21,33,24,36,24,40,23,42,15,42,12,40,13,37], 'ink');
  shape('navy', [15,35,19,35,22,38,23,40,15,41,13,40]);
  line('navyLight', [16,37,15,40]);
  line('navyLight', [20,37,20,40]);
  shape('whiteShade', [14,21,19,20,22,23,23,27,22,30,21,32,22,34,13,34,14,32,13,30,12,27,12,24], 'ink');
  shape('white', [14,23,18,22,21,24,21,27,19,30,19,32,14,32,15,30,14,27,13,26]);
  line('whiteLight', [14,24,16,23]);
  line('seam', [13,24,15,25,17,24]);
  shape('redDark', [13,26,16,26,16,28,15,31,14,29,12,29]);
  line('red', [13,27,15,27]);
  shape('navyShade', [14,32,17,33,22,32,24,34,23,37,20,36,18,37,15,36,12,37,12,34], 'ink');
  line('navyLight', [13,34,16,34,18,35,22,34]);
  line('navy', [16,35,15,38,13,39]);
  shape('skin', [19,27,22,27,22,32,21,36,19,38,17,37,17,35,18,32], 'ink');
  shape('whiteShade', [18,22,21,23,23,26,23,30,22,32,17,32,17,27], 'ink');
  line('white', [18,28,18,26,19,24,20,24,21,26,21,29]);
  line('whiteLight', [18,31,21,31]);
  dot(19,36,'skinLight');
  shape('hair', [19,7,22,3,26,2,29,4,31,7,32,12,34,15,33,19,30,22,27,23,24,20,24,17,22,14,20,11], 'ink');
  line('hairLight', [24,4,27,4,29,7,29,11,31,16,30,19]);
  line('hairGlint', [25,4,27,5,28,7]);
  line('berryDark', [26,6,28,9,28,13,30,16,29,20]);
  line('berry', [26,6,27,8,28,12,29,16,28,19]);
  shape('skinShade', [11,10,17,9,21,12,22,16,20,19,18,21,14,22,10,20,8,18,9,16,8,15,9,12], 'ink');
  shape('skin', [10,13,14,11,17,12,19,15,18,18,16,20,13,20,10,18,9,17]);
  dot(10,16,'skinLight');
  line('eye', [11,14,13,14,12,15]);
  dot(10,18,'blush');
  shape('hair', [8,13,7,11,8,8,10,5,14,3,18,3,22,5,25,8,25,13,23,18,20,20,17,20,18,17,18,14,16,12,15,10,13,12,11,12,9,15], 'ink');
  line('hairLight', [9,10,11,7,14,6,17,5,19,6]);
  line('hairGlint', [12,7,15,6]);
  line('hairLight', [18,8,20,11,20,14,19,17]);
  dot(18,17,'skinShade');
  dot(18,18,'goldLight'); dot(19,19,'gold');
  bow(p,20,4);
  if (!right) return p.data;
  const mirrored = Buffer.alloc(p.data.length);
  for (let y=0; y<height; y++) for (let x=0; x<width; x++) {
    const offset = (y * width + x) * 4;
    p.data.copy(mirrored,(y * width + width - 1 - x) * 4,offset,offset + 4);
  }
  return mirrored;
}

function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type), data]);
  let crc = 0xffffffff;
  for (const byte of body) {
    crc ^= byte;
    for (let i = 0; i < 8; i++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
  }
  const length = Buffer.alloc(4), check = Buffer.alloc(4);
  length.writeUInt32BE(data.length);
  check.writeUInt32BE((crc ^ 0xffffffff) >>> 0);
  return Buffer.concat([length, body, check]);
}

const output = process.argv[2];
if (!output) throw Error('Pass an output PNG path.');
const atlas = Buffer.concat([frontal(false), side(false), side(true), frontal(true)]);
const header = Buffer.alloc(13);
header.writeUInt32BE(width, 0);
header.writeUInt32BE(height * 4, 4);
header[8] = 8;
header[9] = 6;
const scanlines = Buffer.alloc((width * 4 + 1) * height * 4);
for (let y = 0; y < height * 4; y++) {
  atlas.copy(scanlines, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
}
fs.writeFileSync(output, Buffer.concat([
  Buffer.from('89504e470d0a1a0a', 'hex'), chunk('IHDR', header),
  chunk('IDAT', zlib.deflateSync(scanlines)), chunk('IEND', Buffer.alloc(0)),
]));
