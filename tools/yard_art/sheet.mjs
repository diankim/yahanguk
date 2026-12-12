import { drawScene } from '../../assets/js/housing/scenery.js';
import { deflateSync } from 'node:zlib';
import { writeFileSync } from 'node:fs';
const crcT = new Int32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c; });
const crc = b => { let c = -1; for (const x of b) c = crcT[(c ^ x) & 255] ^ (c >>> 8); return (c ^ -1) >>> 0; };
const chunk = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const [out, cols, ...specs] = process.argv.slice(2);
const cvs = specs.map(s => { const [p, w, g, f, n, cx, cy, cw, ch] = s.split(':'); const c = drawScene(p, w, { ground: g, fence: f, N: Number(n || 8) });
  if (!cw) return c; const o = { w: +cw, h: +ch, d: new Uint8ClampedArray(+cw * +ch * 4) }; for (let y = 0; y < +ch; y++) for (let x = 0; x < +cw; x++) { const s2 = ((y + +cy) * c.w + x + +cx) * 4, d = (y * +cw + x) * 4; for (let k = 0; k < 4; k++) o.d[d + k] = c.d[s2 + k]; } return o; });
const C = Number(cols), cw = cvs[0].w, ch = cvs[0].h, gap = 4, R = Math.ceil(cvs.length / C), W = C * cw + (C - 1) * gap, H = R * ch + (R - 1) * gap, sc = 2;
const raw = Buffer.alloc((W * sc * 4 + 1) * H * sc);
for (let Y = 0; Y < H * sc; Y++) { raw[Y * (W * sc * 4 + 1)] = 0; for (let X = 0; X < W * sc; X++) { const x = X / sc | 0, y = Y / sc | 0, i = Math.floor(x / (cw + gap)) + Math.floor(y / (ch + gap)) * C, lx = x % (cw + gap), ly = y % (ch + gap), o = Y * (W * sc * 4 + 1) + 1 + X * 4; const c = cvs[i];
  if (!c || lx >= cw || ly >= ch) { raw[o] = 20; raw[o + 1] = 19; raw[o + 2] = 24; raw[o + 3] = 255; continue; } const s = (ly * cw + lx) * 4; raw[o] = c.d[s]; raw[o + 1] = c.d[s + 1]; raw[o + 2] = c.d[s + 2]; raw[o + 3] = 255; } }
const ih = Buffer.alloc(13); ih.writeUInt32BE(W * sc, 0); ih.writeUInt32BE(H * sc, 4); ih[8] = 8; ih[9] = 6;
writeFileSync(out, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));
