import { avatarPixels } from '../../assets/js/housing/avatarsprite.js';

const OUT = '#1a120e', W = 30, H = 36;
const art = (x0, y0, rows, pal) => { const out = []; rows.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.' && pal[ch]) out.push([x0 + x, y0 + y, pal[ch]]); })); return out; };
const mirror = pts => pts.map(([x, y, c]) => [W - 1 - x, y, c]);

export const KINDS = {
  bigeum: { name: '비금', look: { skin_c: 'f6e6d2', hair: 'fluffy', hair_c: 'e8e2d6', eyes: 'round', eye_c: 'd89a2a', mouth: 'small', top: 'jeoksam', bottom: 'haengjeon' },
    feats: () => {
      const pal = { w: '#f4f0e8', g: '#c8ccd8', b: '#7a8aa8', d: '#4a5a7a', o: '#e89a3a', O: '#b86a1a', r: '#c84a3a' };
      const crest = art(10, 0, ['...w....w...', '..wgw..wgw.w', '.wgbgwwgbgwg', '.gbdbggbdbgb', '..bdbbbdbdb.'], pal);
      const wing = art(0, 13, ['w...', 'gw..', 'bgw.', 'dbgw', '.dbg', '..db'], pal);
      const beak = [[14, 20, pal.o], [15, 20, pal.o], [14, 21, pal.O], [15, 21, pal.O]];
      const wingArm = art(3, 24, ['..wg', '.wgb', 'wgbd', 'gbd.', 'bd..', 'd...'], pal);
      return [...crest, ...wing, ...mirror(wing), ...beak, ...wingArm, ...mirror(wingArm)];
    }, clearMouth: true },
  sugwi: { name: '수귀', look: { skin_c: 'a8dcd4', hair: 'halfup', hair_c: '2e6a6a', eyes: 'droopy', eye_c: '3a6aa8', mouth: 'small', top: 'galot', bottom: 'ug_kelp_skirt' },
    feats: () => {
      const pal = { f: '#6ac8c0', F: '#3a9a9a', h: '#c8f4ee', s: '#7ac0b8', S: '#4a9a94', g: '#5a9a94' };
      const fin = art(0, 12, ['h...', 'fh..', 'Ffh.', 'FFfh', '.Ffh', '..Ff', '...F'], pal);
      const gill = [[5, 19, pal.g], [5, 20, pal.g], [6, 20, pal.g]];
      const scale = art(9, 26, ['s.', '.S', 's.'], pal);
      const drop = [[13, 0, pal.h], [14, 1, pal.f]];
      return [...fin, ...mirror(fin), ...gill, ...mirror(gill), ...scale, ...mirror(scale)];
    } },
  gapgak: { name: '갑각', look: { skin_c: 'f0c8a0', hair: 'bob', hair_c: '5a2a1a', eyes: 'sharp', eye_c: 'b0742a', mouth: 'grin', top: 'guard', bottom: 'guard' },
    feats: () => {
      const pal = { r: '#d0503a', R: '#9a3222', l: '#f08a5a', k: '#5a1a12', a: '#3a2a22' };
      const shell = art(5, 2, ['.....rrrrrrrrr.....', '...rrlllrrrlllrr...', '..rlllRrlllRrlllr..', '.rRrrRrrrrRrrrRrrr.', 'rRRRRRRRRRRRRRRRRRR'], pal);
      const antL = art(4, 0, ['aa...', '..a..', '...a.'], pal), antR = mirror(antL);
      const pad = art(6, 23, ['rrrr', 'lRRr', '.rR.'], pal);
      const claw = art(1, 25, ['rr..', 'rl.r', 'rllr', 'Rrr.', '.RR.'], pal);
      return [...antL, ...antR, ...shell, ...pad, ...mirror(pad), ...claw];
    } },
  mokryeong: { name: '목령', look: { skin_c: 'c8a078', hair: 'leaf', hair_c: '4a8a3a', eyes: 'sleepy', eye_c: '3f8a6a', mouth: 'smile', top: 'knitvest', bottom: 'emberwrap' },
    feats: () => {
      const pal = { b: '#6a4a2a', B: '#8a6a40', l: '#6ab04a', L: '#9ad06a', m: '#5a8a3a', f: '#e8a0b8' };
      const antler = art(5, 0, ['b.l....', 'Bb.b...', '.Bbb.l.', '..BBb..', '...Bb..'], pal);
      const moss = [[7, 18, pal.m], [8, 19, pal.m], [21, 18, pal.m]];
      const flower = [[17, 4, pal.f], [18, 3, pal.f], [16, 3, pal.L]];
      const bark = [[10, 27, pal.b], [11, 28, pal.b], [19, 26, pal.b]];
      return [...antler, ...mirror(antler), ...moss, ...flower, ...bark];
    } },
};

export function folkPixels(kind) {
  const k = KINDS[kind], px = avatarPixels(k.look).slice(), mine = new Set();
  if (k.clearMouth) for (let y = 20; y <= 21; y++) for (let x = 12; x <= 17; x++) { const c = px[y * W + x]; if (c && c !== OUT && !/^#f/i.test(c)) px[y * W + x] = px[(y - 2) * W + x] || c; }
  for (const [x, y, c] of k.feats()) { if (x < 0 || y < 0 || x >= W || y >= H) continue; px[y * W + x] = c; mine.add(y * W + x); }
  const out = px.slice();
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (px[y * W + x]) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => mine.has((y + dy) * W + x + dx) && x + dx >= 0 && x + dx < W)) out[y * W + x] = OUT;
  }
  return out;
}
export const FW = W, FH = H;
