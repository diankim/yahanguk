import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, hoof, walk, lip } from './horse2.js';

export const PAL_YAK = {
  hi: '#a2866a', base: '#74593f', sh: '#56402c', dk: '#3b2b1d', ln: '#1c140e',
  fhi: '#6e5640', fbase: '#55412f', fsh: '#433324', fdk: '#30241a',
  fur: ['#c9ab86', '#9c7c5a', '#73573c', '#4c3826'], furl: '#e2cba6',
  hoof: ['#4a4038', '#2e2822', '#1c1814'],
  horn: ['#f0e6cc', '#cbbd9b', '#968a6c', '#625a46'], muzzle: '#4a3a2c', nose: '#2a1f17',
  wood: ['#c08a54', '#94643a', '#6c4626', '#4a2e18'], cloth: ['#d6505a', '#b03a44', '#862a32', '#5e1c22'],
  gold: '#f0c868', goldd: '#a8803a', tassel: '#e8d088',
};

function leg(g, x, y, [sx, lift], z, T, P) {
  const f = [x + sx, y + 9 - lift], h = [x + sx + 0.5, y + 11 - lift];
  limb(g, [[x, y, 9], [x + sx * 0.5, y + 5 - lift * 0.5, 7], [f[0], f[1], 5.5], [h[0], h[1], 6]], z, T);
  hoof(g, Math.round(h[0]), Math.round(h[1] + 1), z + 0.05, P);
  rect(g, Math.round(h[0]) - 3, Math.round(h[1] + 1), 7, 1, P.hoof[2], z + 0.06);
}
function fringe(g, x0, x1, ybot, len, z, ramp, sw, seed) {
  for (let x = x0, i = seed; x <= x1; x += 1, i++) {
    const L = len + ((i * 7) % 5) - 1, y0 = ybot(x) - 4, k = i % 4;
    line(g, [[x, y0], [x + sw * 0.4 + ((i % 3) - 1) * 0.6, y0 + L]], ramp[k === 0 ? 0 : k === 3 ? 3 : 1 + (i % 2)], z);
  }
}

export function yak(frame = 0, P = PAL_YAK, o = {}) {
  const g = canvas(122, 82), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  const st = ([a, b]) => [a * 0.7, b * 0.8];
  leg(g, 90, 58, st(W.ff), -2, FT, P);
  leg(g, 28, 58, st(W.hf), -2, FT, P);
  fringe(g, 22, 96, x => 60 - Math.abs(x - 58) * 0.03, 8, -1.5, [P.fur[1], P.fur[2], P.fur[2], P.fur[3]], sw, 3);
  for (let i = 0; i < 9; i++) line(g, [[16, 34 + i], [13 + sw * 0.6, 44 + i], [11 + sw * 1.4 - (i % 3), 56 + i * 0.8], [12 + sw * 2.2 - (i % 2) * 2, 64 + (i % 3)]], P.fur[[1, 2, 1, 3, 2, 1, 3, 2, 1][i]], -1);
  const body = [[84, 25], [74, 28.5], [60, 29.5], [44, 29], [32, 28], [24, 30], [18.5, 35], [16, 42], [17, 50], [22, 56], [34, 59], [50, 60], [66, 60], [80, 59], [92, 56], [97, 50], [100, 45], [104, 43], [109, 45], [113, 47], [115.5, 44], [115, 39], [112, 34], [107, 30], [101, 27.5], [95, 25], [90, 23.5]];
  fillShaded(g, body, 0, NT);
  const head = [[101, 27.5], [107, 30], [112, 34], [115, 39], [115.5, 44], [113, 47], [109, 47.5], [104, 45], [101, 41], [99, 34]];
  fillShaded(g, head, 0.3, NT, -0.1);
  for (let y = 42; y <= 47; y++) for (let x = 108; x <= 116; x++) { const i = y * g.w + x; if (g.c[i] && g.z[i] >= 0.3) put(g, x, y, P.muzzle, 0.35); }
  put(g, 114, 43, P.nose, 0.5); put(g, 115, 44, P.nose, 0.5); line(g, [[110, 46], [113, 46]], P.nose, 0.5);
  line(g, [[106, 35], [108, 35]], P.ln, 0.5); put(g, 107, 36, P.dk, 0.5);
  const hornF = [[103, 30], [100, 24], [101, 19], [104, 17], [103, 21], [104, 26], [106, 29]];
  fillShaded(g, hornF, 0.25, [P.horn[1], P.horn[2], P.horn[2], P.horn[3]]);
  const horn = [[108, 30], [111, 24], [111, 19], [114, 16], [115, 19], [114, 24], [111, 31]];
  fillShaded(g, horn, 0.5, P.horn);
  put(g, 113, 17, P.horn[0], 0.51); put(g, 112, 20, P.horn[0], 0.51);
  for (let i = 0; i < 7; i++) line(g, [[100 + i, 28 + (i % 2)], [101 + i + ((i % 3) - 1), 33 + (i % 3)]], P.fur[i % 3], 0.45);
  fringe(g, 92, 104, x => 46 + (x - 92) * 0.3, 7, 0.4, P.fur, sw * 0.5, 11);
  for (let x = 24; x <= 94; x += 3) line(g, [[x, 46 + ((x * 3) % 5)], [x + 1, 51 + ((x * 3) % 5)]], P.fur[(x % 3) + 1], 0.2);
  for (let x = 30; x <= 88; x += 5) line(g, [[x, 34 + (x % 4)], [x + 1, 38 + (x % 4)]], P.fur[0], 0.2);
  fringe(g, 20, 94, x => 59 - Math.abs(x - 58) * 0.03, 8, 0.6, P.fur, sw, 0);
  leg(g, 86, 60, st(W.fn), 2, NT, P);
  leg(g, 25, 60, st(W.hn), 2, NT, P);
  line(g, [[96, 27], [97, 40], [93, 50]], P.cloth[2], 1.1); line(g, [[95, 27], [96, 40], [92, 50]], P.cloth[1], 1.1);
  for (const [bx, by] of [[96, 41], [93, 49]]) { rect(g, bx - 1, by, 3, 3, P.gold, 1.2); put(g, bx + 1, by, P.goldd, 1.21); put(g, bx, by + 3, P.goldd, 1.21); }
  const blanket = [[30, 28], [86, 25], [89, 44], [28, 47]];
  fillShaded(g, blanket, 1.3, P.cloth);
  line(g, [[28, 46], [89, 43]], P.gold, 1.31); line(g, [[28, 47], [89, 44]], P.goldd, 1.31);
  for (let x = 32; x < 88; x += 6) { put(g, x, 37, P.gold, 1.32); put(g, x + 1, 38, P.gold, 1.32); put(g, x - 1, 38, P.gold, 1.32); put(g, x, 39, P.gold, 1.32); }
  for (const x of [34, 50, 66, 82]) { line(g, [[x, 47], [x, 50]], P.tassel, 1.32); put(g, x, 51, P.goldd, 1.32); }
  const WD = P.wood;
  fillShaded(g, [[36, 26], [84, 22.5], [84, 25], [36, 28.5]], 1.4, WD);
  const far = { y: 17, x0: 41, x1: 84 };
  fillShaded(g, [[far.x0, far.y], [far.x1, far.y - 2.5], [far.x1, 23], [far.x0, 26]], 1.5, [WD[1], WD[2], WD[2], WD[3]]);
  for (let x = far.x0 + 4; x < far.x1; x += 8) line(g, [[x, far.y + 1 - (x - far.x0) * 0.06], [x, 25 - (x - far.x0) * 0.06]], WD[3], 1.51);
  line(g, [[far.x0, far.y], [far.x1, far.y - 2.5]], WD[0], 1.52);
  fillShaded(g, [[far.x0, far.y - 1], [far.x1, far.y - 3.5], [far.x1, far.y - 2], [far.x0, far.y + 0.5]], 1.53, [P.cloth[0], P.cloth[1], P.cloth[1], P.cloth[2]]);
  for (const x of [far.x0 - 1, far.x1]) line(g, [[x, far.y - 9 - (x - far.x0) * 0.06], [x, 26 - (x - far.x0) * 0.06]], WD[2], 1.45);
  line(g, [[far.x0 - 1, far.y - 9], [far.x1, far.y - 11.5]], WD[1], 1.46);
  put(g, far.x0 - 1, far.y - 10, P.gold, 1.47); put(g, far.x1, far.y - 12.5, P.gold, 1.47);
  const near = { y: 25 };
  fillShaded(g, [[36, near.y - 1], [86, near.y - 4.5], [86, near.y - 2.5], [36, near.y + 1]], 1.7, [P.cloth[0], P.cloth[1], P.cloth[1], P.cloth[2]]);
  for (const x of [35, 87]) { line(g, [[x, near.y - 8 - (x - 36) * 0.07], [x, near.y + 3 - (x - 36) * 0.07]], WD[1], 1.75); put(g, x, near.y - 9 - (x - 36) * 0.07, P.gold, 1.76); }
  line(g, [[60, 24], [61, 44]], WD[3], 1.6);
  o.decor?.(g, P, frame, sw);
  outline(g);
  const seats = [{ x: 50, y: far.y - 0.5, row: 1 }, { x: 70, y: far.y - 2, row: 1 }, { x: 45, y: near.y - 0.5, row: 0 }, { x: 65, y: near.y - 2, row: 0 }];
  lip(g, seats, 1.5);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) };
}
