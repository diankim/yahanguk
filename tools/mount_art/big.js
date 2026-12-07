import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, walk, lip, bench4 } from './horse2.js';
import { benchLong } from './buffalo.js';

const fin = (g, seats) => { outline(g); seats = seats.map(q => ({ ...q, y: q.y + g.oy })); lip(g, seats); return seats; };
const bobOf = W => Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4));
function stump(g, x, y, [sx, lift], z, T, P, L, w) {
  limb(g, [[x, y, w], [x + sx * 0.5, y + L * 0.5 - lift * 0.5, w * 0.9], [x + sx, y + L - lift, w * 0.85]], z, T);
  const fx = Math.round(x + sx), fy = Math.round(y + L - lift);
  rect(g, fx - Math.floor(w / 2), fy, Math.ceil(w), 2, P.foot[0], z + 0.05); rect(g, fx - Math.floor(w / 2), fy + 2, Math.ceil(w), 1, P.foot[1], z + 0.05);
  for (let i = 0; i < 3; i++) put(g, fx - Math.floor(w / 2) + 1 + i * 2, fy + 1, P.nail, z + 0.06);
}

export function turtle(frame = 0, P, o = {}) {
  const g = canvas(112, 72, 10), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const T = [P.hi, P.base, P.sh, P.dk], FT = [P.fhi, P.fbase, P.fsh, P.fdk], st = ([a, b]) => [a * 0.6, b * 0.7];
  stump(g, 78, 38, st(W.ff), -2, FT, P, 12, 8); stump(g, 28, 38, st(W.hf), -2, FT, P, 12, 8);
  fillShaded(g, [[22, 40], [14 + sw * 0.6, 42], [16, 44], [24, 44]], -1, T);
  const nk = [[82, 32], [90, 28], [96, 24], [102, 22.5], [107, 25], [108.5, 30], [106, 34.5], [98, 37], [89, 40], [82, 41]];
  fillShaded(g, nk, -0.5, T, -0.05);
  rect(g, 101, 26, 2, 2, P.eye, -0.4); put(g, 101, 26, '#ffffff', -0.39); line(g, [[100, 32], [108, 31]], P.dk, -0.4); put(g, 99, 25, P.dk, -0.4);
  for (const x of [88, 92, 96]) line(g, [[x, 32], [x - 1, 38]], P.sh, -0.45);
  const shell = [[16, 40], [18, 30], [24, 22], [34, 16], [46, 13], [58, 12.5], [70, 14], [80, 19], [87, 27], [90, 36], [88, 42], [70, 44], [50, 44.5], [30, 44]];
  fillShaded(g, shell, 0, P.shell);
  fillShaded(g, [[16, 40], [30, 42], [50, 42.5], [70, 42], [88, 40], [90, 44], [70, 47], [50, 47.5], [30, 47], [15, 44]], 0.1, P.rim);
  for (const [x0, y0, x1, y1] of [[30, 20, 26, 40], [44, 15, 42, 42], [60, 14, 60, 42], [74, 17, 78, 41], [22, 31, 86, 30]]) line(g, [[x0, y0], [x1, y1]], P.shell[3], 0.15);
  for (let x = 20; x < 88; x += 6) put(g, x, 45.5, P.rim[3], 0.2);
  for (const [x, y] of [[26, 30], [86, 30]]) { for (const [dx, dy, c] of [[0, -2, 0], [-2, 0, 1], [2, 0, 1], [0, 0, 2], [-1, -1, 0], [1, -1, 0]]) put(g, x + dx, y + dy, P.lotus[c], 0.3); line(g, [[x, y + 1], [x, y + 4]], P.stem, 0.3); }
  stump(g, 74, 40, st(W.fn), 2, T, P, 12, 9); stump(g, 25, 40, st(W.hn), 2, T, P, 12, 9);
  const seats = [{ x: 38, y: 15.5, row: 0 }, { x: 54, y: 13.5, row: 0 }, { x: 70, y: 15, row: 0 }];
  for (const s of seats) {
    fillShaded(g, [[s.x - 6, s.y + 1.5], [s.x + 6, s.y + 1], [s.x + 6, s.y - 1.5], [s.x - 6, s.y - 1]], 1.4, P.mat);
    for (const dx of [-7, 7]) { for (const [ddx, dy, c] of [[0, -2, 0], [-1, -1, 1], [1, -1, 1], [0, 0, 2]]) put(g, s.x + dx + ddx, s.y + 1 + dy, P.lotus[c], 1.45); }
  }
  for (let i = 0; i < 4; i++) { const t = (frame + i * 2) % 8; if (t < 5) put(g, 104 - t, 38 + i, P.drop, 2); }
  return { g, seats: fin(g, seats), bob: bobOf(W) };
}

export function elephant(frame = 0, P, o = {}) {
  const g = canvas(122, 88, 14), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const T = [P.hi, P.base, P.sh, P.dk], FT = [P.fhi, P.fbase, P.fsh, P.fdk], st = ([a, b]) => [a * 0.8, b * 0.8];
  stump(g, 80, 44, st(W.ff), -2, FT, P, 18, 10); stump(g, 30, 44, st(W.hf), -2, FT, P, 18, 10);
  line(g, [[18, 26], [14 + sw * 0.6, 34], [13 + sw, 42]], P.dk, -1); line(g, [[12 + sw, 42], [14 + sw, 45]], P.dk, -1);
  const body = [[80, 16], [66, 13], [50, 13], [36, 14], [26, 17], [19, 23], [17, 32], [19, 41], [26, 47], [40, 50], [60, 51], [76, 50], [86, 46], [90, 38], [90, 26], [86, 19]];
  fillShaded(g, body, 0, T);
  const head = [[82, 13], [92, 10], [100, 13], [105, 20], [106, 30], [104, 38], [98, 42], [90, 42], [86, 34], [84, 22]];
  fillShaded(g, head, 0.3, T, -0.1);
  const tx = Math.round(sw * 1.5);
  const trunk = [[100, 34, 7], [103, 42, 6], [104 + tx * 0.4, 52, 5], [103 + tx * 0.8, 60, 4.4], [105 + tx, 65, 4.2], [109 + tx, 64, 3.6]];
  limb(g, trunk.map(([x, y, w]) => [x, y, w]), 0.35, T);
  for (let i = 0; i < 5; i++) { const [x, y] = trunk[i + 1]; line(g, [[x - 2, y], [x + 1, y]], P.dk, 0.36); }
  line(g, [[98, 40], [104, 46], [109, 46]], P.tusk[0], 0.5); line(g, [[98, 41], [104, 47], [108, 47]], P.tusk[1], 0.5);
  const ear = [[84, 14], [92, 15], [96, 22], [95, 32], [90, 40], [82, 38], [79, 28], [80, 18]];
  fillShaded(g, ear, 0.6, [P.ear[0], P.ear[1], P.ear[1], P.ear[2]]);
  line(g, [[86, 20], [88, 30], [85, 36]], P.ear[2], 0.61);
  put(g, 99, 22, P.eye, 0.7); put(g, 100, 22, P.eye, 0.7); line(g, [[98, 21], [101, 20]], P.dk, 0.7);
  for (const x of [36, 48, 62]) line(g, [[x, 18], [x - 2, 30]], P.sh, 0.2);
  stump(g, 76, 46, st(W.fn), 2, T, P, 18, 11); stump(g, 27, 46, st(W.hn), 2, T, P, 18, 11);
  fillShaded(g, [[94, 11], [101, 12], [104, 18], [101, 27], [98, 30], [96, 24]], 0.8, P.headdress);
  for (const [x, y] of [[98, 14], [101, 17], [99, 21], [100, 25]]) put(g, x, y, P.gold, 0.81);
  line(g, [[98, 30], [98, 33]], P.gold, 0.82); put(g, 98, 34, P.goldd, 0.82);
  const seats = benchLong(g, P).map(q => ({ ...q, y: q.y + 1 }));
  for (const x of [36, 50, 64, 78]) { for (const [dx, dy, c] of [[0, -2, 0], [-2, 0, 1], [2, 0, 1], [0, 0, 2], [-1, -1, 0], [1, -1, 0]]) put(g, x + dx, 24 + dy, P.lotus[c], 1.33); }
  return { g, seats: fin(g, seats), bob: bobOf(W) };
}

export function camel(frame = 0, P, o = {}) {
  const g = canvas(100, 84, 14), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const T = [P.hi, P.base, P.sh, P.dk], FT = [P.fhi, P.fbase, P.fsh, P.fdk];
  const leg = (x, y, [sx, lift], z, TT, back) => {
    const k = back ? [x - 2 + sx * 0.4, y + 11 - lift * 0.5] : [x + sx * 0.3, y + 11 - lift * 0.5], f = [x + sx, y + 21 - lift], h = [x + sx + 1, y + 23 - lift];
    limb(g, [[x, y, back ? 8 : 6.5], [k[0], k[1], 3.6], [f[0], f[1], 3], [h[0], h[1], 4.6]], z, TT);
    rect(g, Math.round(h[0]) - 2, Math.round(h[1]) + 1, 6, 1, P.foot[1], z + 0.05);
  };
  leg(62, 34, W.ff, -2, FT); leg(24, 33, W.hf, -2, FT, true);
  line(g, [[16, 24], [12 + sw * 0.6, 30], [11 + sw, 38]], P.dk, -1); for (let i = 0; i < 3; i++) put(g, 10 + i + Math.round(sw), 39, P.dk, -1);
  const body = [[64, 20], [58, 21], [56, 13], [50, 8], [44, 12], [40, 19], [34, 19], [30, 11], [24, 8], [19, 13], [16, 20], [14, 26], [16, 32], [22, 36], [32, 37], [46, 37], [58, 36.5], [64, 34], [67, 28]];
  fillShaded(g, body, 0, T);
  const neck = [[63, 22], [68, 24], [74, 30], [80, 30], [84, 22], [84, 13], [88, 8], [94, 8], [97, 11], [96, 14], [90, 15], [89, 22], [86, 32], [80, 36], [72, 35], [66, 30]];
  fillShaded(g, neck, 0.2, T, -0.06);
  for (const [x, y] of [[96, 13], [97, 13], [95, 14]]) put(g, x, y, P.lip, 0.4);
  put(g, 91, 10, P.eye, 0.5); line(g, [[90, 9], [92, 9]], P.dk, 0.5); fillShaded(g, [[86, 8], [85, 5], [87, 6]], 0.45, T);
  for (const [x0, y0, x1, y1] of [[70, 28], [76, 31], [82, 28], [86, 20]].map(([x, y]) => [x, y, x + 1, y + 3])) line(g, [[x0, y0], [x1, y1]], P.shag, 0.3);
  leg(60, 35, W.fn, 2, T); leg(22, 34, W.hn, 2, T, true);
  for (let i = 0; i < 5; i++) { const x = 60 + i * 0.6; put(g, x, 26 + i * 2, P.gold, 1.2); }
  line(g, [[94, 12], [86, 18], [74, 26], [64, 24]], P.rope, 1.15);
  const seats = bench4(g, P);
  return { g, seats: fin(g, seats), bob: bobOf(W) };
}
