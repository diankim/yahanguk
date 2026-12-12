import { drawScene } from '../../assets/js/housing/scenery.js';
import { deflateSync } from 'node:zlib';
import { writeFileSync } from 'node:fs';

const crcT = new Int32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c; });
const crc = b => { let c = -1; for (const x of b) c = crcT[(c ^ x) & 255] ^ (c >>> 8); return (c ^ -1) >>> 0; };
const chunk = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
function png(cv, scale) {
  const W = cv.w * scale, H = cv.h * scale, raw = Buffer.alloc((W * 4 + 1) * H);
  for (let y = 0; y < H; y++) { raw[y * (W * 4 + 1)] = 0; for (let x = 0; x < W; x++) { const s = ((y / scale | 0) * cv.w + (x / scale | 0)) * 4, o = y * (W * 4 + 1) + 1 + x * 4; raw[o] = cv.d[s]; raw[o + 1] = cv.d[s + 1]; raw[o + 2] = cv.d[s + 2]; raw[o + 3] = 255; } }
  const ih = Buffer.alloc(13); ih.writeUInt32BE(W, 0); ih.writeUInt32BE(H, 4); ih[8] = 8; ih[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}
const out = process.argv[2], list = process.argv.slice(3);
for (const pw of list) { const [p, w] = pw.split(':'); writeFileSync(`${out}/yard_${p}_${w}.png`, png(drawScene(p, w), 2)); }
