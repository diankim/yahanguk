import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, walk, lip, benchAt } from './horse2.js';

const G = 62;

function legChain(g, pts, z, T) { limb(g, pts, z, T); }
function paw(g, x, y, w, z, P) {
  const x0 = Math.round(x - w / 2);
  fillShaded(g, [[x0, y - 2], [x0 + w, y - 2], [x0 + w + 1, y], [x0, y]], z, [P.paw[0], P.paw[0], P.paw[1], P.paw[2]]);
  for (let i = 1; i < w; i += 2) put(g, x0 + i + 1, y, P.paw[2], z + 0.01);
}
function fore(g, [x, y], [sx, lift], z, T, P, w, L) {
  const e = [x - 1 + sx * 0.2, y + L * 0.28], wr = [x + sx * 0.7, y + L * 0.78 - lift], f = [x + sx + 1, y + L - lift];
  legChain(g, [[x, y, w[0]], [e[0], e[1], w[1]], [wr[0], wr[1], w[2]], [f[0], f[1], w[3]]], z, T);
  paw(g, f[0] + 0.5, f[1], w[4], z + 0.05, P);
}
function hind(g, [x, y], [sx, lift], z, T, P, w, L) {
  const k = [x + 2 + sx * 0.3, y + L * 0.36], h = [x - 3 + sx * 0.5, y + L * 0.66 - lift * 0.6], f = [x - 1 + sx, y + L - lift];
  legChain(g, [[x, y, w[0]], [k[0], k[1], w[1]], [h[0], h[1], w[2]], [f[0], f[1], w[3]]], z, T);
  paw(g, f[0] + 0.5, f[1], w[4], z + 0.05, P);
}
function saddle(g, P, xs, top, wide = 6) {
  const C = [P.clothh, P.cloth, P.cloth, P.clothd], x0 = xs[0] - wide - 2, x1 = xs[xs.length - 1] + wide + 2;
  fillShaded(g, [[x0, top + 0.5], [x1, top - 0.5], [x1 + 1, top + 8], [x0 - 1, top + 9]], 1.3, C);
  line(g, [[x0 - 1, top + 7], [x1 + 1, top + 6]], P.gold, 1.31); line(g, [[x0 - 1, top + 8], [x1 + 1, top + 7]], P.goldd, 1.31);
  for (let x = x0 + 3; x < x1; x += 5) { put(g, x, top + 3, P.gold, 1.32); put(g, x + 1, top + 4, P.gold, 1.32); put(g, x - 1, top + 4, P.gold, 1.32); }
  for (let x = x0 + 2; x < x1; x += 6) { line(g, [[x, top + 9], [x, top + 10]], P.gold, 1.32); put(g, x, top + 11, P.goldd, 1.32); }
  const seats = xs.map(x => ({ x, y: top - 1, row: 0 }));
  for (const s of seats) fillShaded(g, [[s.x - 5, s.y + 1], [s.x + 5, s.y + 0.4], [s.x + 5, s.y - 1.6], [s.x - 5, s.y - 1]], 1.4, [P.seath, P.seat, P.seat, P.leatherd]);
  for (let i = 0; i < xs.length - 1; i++) { const x = (xs[i] + xs[i + 1]) / 2; line(g, [[x, top], [x, top + 11]], P.leatherd, 1.42); }
  return seats;
}
const fin = (g, seats, W) => { outline(g); seats = seats.map(q => ({ ...q, y: q.y + g.oy })); lip(g, seats); return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) }; };

function wolf(frame, P) {
  const g = canvas(100, 82, 10), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  const LW = [7, 5, 3.4, 3.2, 4.6], HW = [9.5, 5.4, 3.4, 3.2, 4.6];
  fore(g, [62, 40], W.ff, -2, FT, P, LW, G - 40);
  hind(g, [24, 39], W.hf, -2, FT, P, HW, G - 39);
  const tail = [[18, 29], [13, 32], [11 + sw * 0.4, 38], [10 + sw * 0.8, 45], [11 + sw, 51], [14 + sw, 52.5], [16 + sw * 0.6, 47], [17, 40], [20, 33]];
  fillShaded(g, tail, -1, [P.hi, P.base, P.sh, P.dk]);
  for (let y = 47; y <= 52; y++) for (let x = 9; x <= 17; x++) { const i = (y + g.oy) * g.w + x; if (g.c[i] && g.z[i] === -1) put(g, x, y, y > 50 ? P.tip[1] : P.tip[0], -0.99); }
  const body = [[62, 25.5], [50, 26.5], [36, 27], [24, 26.5], [18, 28], [14.5, 32], [15, 38], [19.5, 42.5], [28, 43.5], [38, 43.5], [48, 44], [58, 46], [64.5, 43.5], [68.5, 36], [69, 30]];
  fillShaded(g, body, 0, NT);
  const neck = [[57, 26], [64, 21], [70, 18], [75.5, 21], [75.5, 29], [72, 35], [66, 37.5], [60, 32]];
  fillShaded(g, neck, 0.1, NT, -0.05);
  for (const [x0, y0] of [[20, 27], [28, 27.5], [36, 27.5], [44, 27.3], [52, 26.8], [58, 25.5], [63, 22.5]]) for (let i = 0; i < 8; i++) { const x = x0 + i, y = y0 + (i % 3 === 0 ? 3 : 2) + (i % 2); line(g, [[x, y0 + 0.5], [x, y]], P.saddle[i % 2], 0.15); }
  for (let x = 22; x < 62; x += 2) put(g, x, 26.5 + (x % 4 === 0 ? 0 : 0.5), P.saddle[1], 0.16);
  line(g, [[24, 42], [34, 42.5], [48, 43], [58, 45]], P.creamd, 0.2); line(g, [[28, 41.5], [36, 41.5], [46, 42]], P.cream, 0.2);
  for (const [x, y] of [[64, 31], [66, 32], [65, 34], [67, 29], [68, 33], [63, 33], [69, 30], [70, 27]]) { put(g, x, y, P.cream, 0.18); put(g, x + 1, y, P.creamd, 0.18); }
  line(g, [[59, 30], [62, 35], [62, 40]], P.sh, 0.2); line(g, [[21, 30], [24, 35], [23, 39]], P.sh, 0.2); line(g, [[20, 31], [22, 35]], P.hi, 0.21);
  for (const [x, y] of [[33, 32], [40, 33], [47, 33], [27, 33]]) line(g, [[x, y], [x - 1, y + 2]], P.tan, 0.2);
  const head = [[69, 18.5], [73, 15.5], [78, 15.5], [81.5, 18], [85, 20.5], [87, 22], [87, 24.5], [85, 26], [81, 27.5], [76, 28], [71.5, 27], [69.5, 23]];
  fillShaded(g, head, 0.3, NT, -0.15);
  for (const [x, y] of [[73, 22], [74, 23], [75, 24], [76, 24], [77, 25], [78, 25], [79, 25], [80, 25], [81, 25], [74, 24], [75, 25], [76, 25], [77, 26], [78, 26], [79, 26], [80, 26], [72, 23], [73, 24]]) put(g, x, y, P.cream, 0.35);
  for (const [x, y] of [[82, 20.5], [83, 21], [84, 21.5], [85, 22]]) put(g, x, y, P.tan, 0.34);
  line(g, [[73, 19], [76, 18], [78, 18.5]], P.saddle[0], 0.36);
  fillShaded(g, [[71, 18], [71, 11.5], [74.5, 16.5]], 0.25, FT, -0.1);
  fillShaded(g, [[74, 16.8], [75.5, 9], [79, 16]], 0.4, NT, -0.3); line(g, [[75.5, 11], [76.5, 15]], P.cream, 0.41); put(g, 75, 10, P.saddle[0], 0.42);
  rect(g, 86, 22, 2, 2, P.nose, 0.5); put(g, 87, 22, P.ln, 0.5);
  line(g, [[81, 26.5], [86, 25.5]], P.ln, 0.5);
  put(g, 79, 19.5, P.eye, 0.56); put(g, 80, 19.5, P.eye, 0.56); put(g, 79, 19.5, P.ln, 0.57); line(g, [[78, 18.5], [81, 19]], P.ln, 0.55); put(g, 81, 20.5, P.ln, 0.55);
  fore(g, [60, 41], W.fn, 2, NT, P, LW, G - 41);
  hind(g, [22, 40], W.hn, 2, NT, P, HW, G - 40);
  for (const [x, y] of [[60, 51], [60, 54], [22, 47], [20, 52]]) { put(g, x, y, P.tan, 2.1); put(g, x + 1, y, P.tan, 2.1); }
  const seats = saddle(g, P, [32, 44, 56], 26, 5.5);
  return fin(g, seats, W);
}

function panther(frame, P) {
  const g = canvas(100, 82, 10), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  const LW = [8, 6, 4.4, 4.6, 6], HW = [11, 6, 4.4, 4.6, 6];
  fore(g, [62, 42], W.ff, -2, FT, P, LW, G - 42);
  hind(g, [24, 40], W.hf, -2, FT, P, HW, G - 40);
  const tp = [[15, 36], [11, 41], [8.5 + sw * 0.3, 48], [8 + sw * 0.5, 55], [7 + sw * 0.6, 59.5], [4.5 + sw * 0.6, 60.5], [2.5 + sw * 0.5, 58.5], [2.8 + sw * 0.4, 56]];
  for (let i = 0; i < tp.length - 1; i++) { const w = i < 2 ? 3.4 : i < 5 ? 2.8 : 2.2; limb(g, [[tp[i][0], tp[i][1], w], [tp[i + 1][0], tp[i + 1][1], w]], -1, [P.hi, P.base, P.sh, P.dk]); }
  const body = [[60, 32], [56, 31], [48, 33], [36, 33.5], [26, 32.5], [21, 31.5], [16.5, 33.5], [14, 38], [15, 43.5], [19, 46.5], [28, 47], [40, 47.5], [52, 47.5], [60, 47], [65.5, 44.5], [68, 39.5], [67, 34]];
  fillShaded(g, body, 0, NT);
  const neck = [[58, 31], [64, 32.5], [70, 35.5], [72, 40], [70, 44.5], [65, 46], [62, 40]];
  fillShaded(g, neck, 0.1, NT, -0.05);
  line(g, [[56, 31], [48, 33], [36, 33.5], [26, 32.5], [21, 31.5]], P.sheen, 0.15);
  line(g, [[59, 33], [62, 38], [63, 44]], P.sh, 0.2); line(g, [[58, 33], [60, 37]], P.sheen, 0.21);
  line(g, [[19, 34], [22, 39], [22, 44]], P.sh, 0.2); line(g, [[18, 35], [20, 39]], P.sheen, 0.21);
  for (const [x, y] of [[30, 37], [36, 36], [42, 38], [48, 37], [33, 41], [39, 42], [45, 41], [51, 42], [27, 40], [55, 39]]) for (const [dx, dy] of [[0, 0], [1, 0], [-1, 1], [2, 1], [0, 2], [1, 2]]) put(g, x + dx, y + dy, P.rosette, 0.22);
  const head = [[67, 35.5], [70, 33], [75, 32.5], [83, 35.5], [84.5, 37], [84.5, 41.5], [82.5, 43], [80.5, 43.5], [80, 45.5], [72, 46], [68, 43]];
  fillShaded(g, head, 0.3, NT, -0.15);
  fillShaded(g, [[70, 34.6], [70.6, 31.6], [73, 34]], 0.25, FT, -0.1);
  fillShaded(g, [[73, 34], [74.4, 31.4], [76.4, 34.2]], 0.4, NT, -0.3); put(g, 74.4, 33, P.ear, 0.41);
  line(g, [[71, 33.5], [75, 33.5], [82, 36]], P.sheen, 0.42); line(g, [[79, 39], [79, 43]], P.sh, 0.42); line(g, [[72, 44], [79, 44.5]], P.sh, 0.42);
  rect(g, 83, 36, 2, 2, P.nose, 0.5);
  line(g, [[80.5, 42.5], [84, 41.5]], P.ln, 0.5);
  line(g, [[75, 36.4], [79, 36.4]], P.ln, 0.55); put(g, 76.5, 37.2, P.eye, 0.56); put(g, 77.5, 37.2, P.eye, 0.56);
  fore(g, [60, 43], W.fn, 2, NT, P, LW, G - 43);
  hind(g, [22, 41], W.hn, 2, NT, P, HW, G - 41);
  const seats = benchAt(g, P, -4, 12);
  return fin(g, seats, W);
}

function haetae(frame, P) {
  const g = canvas(100, 82, 10), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  const LW = [10, 8, 6.4, 6.6, 8], HW = [12, 8, 6.4, 6.6, 8];
  const curl = (x, y, z, C = P.curl) => { for (const [dx, dy, c] of [[0, 0, 1], [1, 0, 1], [2, 1, 2], [2, 2, 2], [1, 3, 2], [0, 3, 1], [-1, 2, 1], [-1, 1, 0], [0, 1, 0], [1, 2, 0]]) put(g, x + dx, y + dy, C[c], z); put(g, x + 1, y + 1, C[3], z + 0.001); };
  fore(g, [58, 47], W.ff, -2, FT, P, LW, G - 47);
  hind(g, [24, 46], W.hf, -2, FT, P, HW, G - 46);
  for (const [x, y] of [[13, 24], [9, 27], [12, 30], [8, 32], [15, 33], [11, 35], [16, 37]]) curl(x + Math.round(sw * (40 - y) / 14), y, -1, [P.hi, P.base, P.sh, P.carve]);
  const body = [[58, 34], [46, 35], [34, 35], [24, 35], [18, 37], [15, 42], [16, 48], [22, 52], [36, 53], [50, 53], [58, 51], [62, 46], [62, 38]];
  fillShaded(g, body, 0, NT);
  for (let r = 0; r < 5; r++) for (let x = 24 + (r % 2) * 2; x < 56; x += 4) {
    const y = 38 + r * 3;
    put(g, x, y, P.carve, 0.2); put(g, x + 1, y, P.carve, 0.2); put(g, x - 1, y + 1, P.carve, 0.2); put(g, x + 2, y + 1, P.carve, 0.2); put(g, x, y + 2, P.carve, 0.2); put(g, x + 1, y + 2, P.carve, 0.2);
    put(g, x, y + 1, P.hi, 0.2); put(g, x + 1, y + 1, P.hi, 0.2);
  }
  const hx = 24, hy = 43;
  for (let t = 0; t < 14; t += 0.25) { const r = 1 + t * 0.45, a = t * 0.9; put(g, hx + Math.cos(a) * r, hy + Math.sin(a) * r * 0.9, P.carve, 0.25); }
  for (let i = 0; i < 4; i++) line(g, [[16 + i * 2, 49 + i], [20 + i * 2, 50 + i]], P.carve, 0.25);
  for (let y = 38; y < 48; y += 5) curl(56 + (y % 2) * 2, y + Math.round(sw * 0.3), 0.28);
  for (const [x, y] of [[57, 22], [55, 27], [57, 32], [55, 37], [59, 26], [59, 36], [61, 21]]) curl(x, y + Math.round(sw * 0.3), 0.29);
  const head = [[61, 25], [63, 21], [68, 19], [75, 19.5], [79, 22], [82, 25.5], [83, 30], [82.5, 34], [79, 37.5], [72, 38.5], [65, 37.5], [61.5, 33]];
  fillShaded(g, head, 0.3, NT, -0.12);
  fillShaded(g, [[78, 24], [81.5, 23.5], [84, 26.5], [83.5, 29.5], [80.5, 30], [78.5, 28]], 0.4, [P.hi, P.base, P.sh, P.sh]);
  put(g, 82, 28, P.dk, 0.45); put(g, 83, 28, P.dk, 0.45);
  for (let a = 0; a < Math.PI * 2; a += 0.15) put(g, 73 + Math.cos(a) * 3, 25.5 + Math.sin(a) * 2.8, P.carve, 0.45);
  fillShaded(g, Array.from({ length: 12 }, (_, i) => [73 + Math.cos(i / 12 * Math.PI * 2) * 2.3, 25.5 + Math.sin(i / 12 * Math.PI * 2) * 2.1]), 0.44, [P.hi, P.hi, P.base, P.sh]);
  rect(g, 74, 25, 2, 2, P.eye, 0.46); put(g, 74, 25, P.hi, 0.47);
  line(g, [[69, 22], [72, 21], [76, 21.5]], P.carve, 0.48); curl(67, 19, 0.49);
  fillShaded(g, [[64.5, 21], [65, 15.5], [67.5, 20.5]], 0.62, P.hornT);
  line(g, [[83, 32], [78, 33], [72, 32.5]], P.carve, 0.55);
  for (let x = 74; x <= 81; x += 2) { put(g, x, 33, P.tooth, 0.56); put(g, x + 1, 33, P.toothd, 0.56); }
  line(g, [[79, 33], [79, 36]], P.tooth, 0.58); put(g, 80, 34, P.toothd, 0.58);
  line(g, [[69, 30], [68, 33]], P.carve, 0.5);
  for (let i = 0; i < 4; i++) { const x = 68 + i * 2; line(g, [[x, 38], [x - 1 + Math.round(sw * 0.4), 42 + (i % 2)]], i % 2 ? P.sh : P.base, 0.6); }
  line(g, [[58, 37], [62, 38.5], [66, 38]], P.cloth, 1.19); line(g, [[58, 38], [62, 39.5], [66, 39]], P.clothd, 1.19);
  fillShaded(g, [[60, 40], [64, 40], [65, 44], [59, 44]], 1.2, [P.gold, P.gold, P.goldd, P.goldd]); put(g, 61, 41, '#fff4c0', 1.21); line(g, [[60, 44], [64, 44]], P.goldd, 1.21);
  fore(g, [56, 48], W.fn, 2, NT, P, LW, G - 48);
  hind(g, [22, 47], W.hn, 2, NT, P, HW, G - 47);
  for (const [x, y] of [[52, 50], [51, 53], [17, 51], [16, 54]]) curl(x, y, 2.2);
  const seats = saddle(g, P, [31, 44], 35, 5.5);
  return fin(g, seats, W);
}

export function beast(frame = 0, P, o = {}) {
  return o.kind === 'cat' ? panther(frame, P) : o.kind === 'haetae' ? haetae(frame, P) : wolf(frame, P);
}
