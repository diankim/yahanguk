import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, walk, lip, bench4 } from './horse2.js';

function paw(g, x, y, z, P) { rect(g, x - 2, y - 1, 5, 2, P.paw[0], z); rect(g, x - 2, y + 1, 5, 1, P.paw[1], z); put(g, x + 2, y + 1, P.paw[2], z); }
function fore(g, x, y, [sx, lift], z, T, P) {
  const k = [x + sx * 0.3, y + 8 - lift * 0.5], f = [x + sx + 0.5, y + 15 - lift], h = [x + sx + 1, y + 17 - lift];
  limb(g, [[x, y, 7], [k[0], k[1], 4.6], [f[0], f[1], 3.6], [h[0], h[1], 4]], z, T);
  paw(g, Math.round(h[0]), Math.round(h[1] + 1), z + 0.05, P);
}
function hind(g, x, y, [sx, lift], z, T, P) {
  const k = [x - 4 + sx * 0.4, y + 8 - lift * 0.5], f = [x - 1 + sx, y + 15 - lift], h = [x + sx, y + 17 - lift];
  limb(g, [[x, y, 9], [k[0], k[1], 4.6], [f[0], f[1], 3.4], [h[0], h[1], 4]], z, T);
  paw(g, Math.round(h[0]), Math.round(h[1] + 1), z + 0.05, P);
}

const HEADS = {
  wolf: [[63, 15], [69, 11.5], [76, 12], [81, 15], [87, 18], [88, 20.5], [85, 22.5], [79, 23], [72, 24.5], [66, 23.5], [62.5, 19]],
  cat: [[63, 15], [68.5, 10.5], [75, 10], [80.5, 12.5], [83, 16.5], [82.5, 20], [78, 22.5], [70, 23.5], [65, 21.5], [62.5, 18]],
  haetae: [[61, 12], [66, 7], [74, 5.5], [81, 8.5], [85.5, 13.5], [86.5, 19], [84, 23], [76, 25], [67, 24.5], [61, 20]],
};

export function beast(frame = 0, P, o = {}) {
  const kind = o.kind || 'wolf';
  const g = canvas(96, 72, 10), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  fore(g, 57, 37, W.ff, -2, FT, P);
  hind(g, 23, 36, W.hf, -2, FT, P);
  if (kind === 'wolf') { const t = [[17, 24], [11 + sw, 30], [8 + sw * 1.8, 38], [9 + sw * 2.2, 44], [12 + sw * 1.6, 42], [14 + sw, 34], [19, 28]]; fillShaded(g, t, -1, [P.tailtip || P.hi, P.base, P.sh, P.dk]); put(g, 9 + Math.round(sw * 2.2), 44, P.tailtip || P.hi, -0.9); }
  else if (kind === 'cat') { for (let i = 0; i < 3; i++) line(g, [[17, 24 + i], [10, 28 + i], [6 + sw, 22 + i], [5 + sw * 1.5, 14 + i], [8 + sw * 2, 10 + i]], [P.sh, P.base, P.dk][i], -1); }
  else { for (let i = 0; i < 3; i++) line(g, [[17, 23 + i], [12, 21 + i], [10 + sw * 0.6, 16 + i]], P.base, -1); for (const [x, y] of [[8, 10], [11, 8], [6, 14], [10, 13], [13, 12], [8, 18], [11, 17]]) { const xx = x + Math.round(sw); for (const [dx, dy, c] of [[0, 0, 0], [1, 0, 1], [-1, 1, 1], [0, 1, 2], [1, 1, 1], [2, 1, 2], [0, 2, 2], [1, 2, 2]]) put(g, xx + dx, y + dy, P.curl[c], -0.9); } }
  const body = [[60, 19], [52, 21.5], [40, 22.5], [30, 22], [22, 21], [17.5, 23.5], [15.5, 28], [16.5, 33], [20, 36], [28, 36.5], [38, 37.5], [48, 38], [56, 38.5], [62, 36], [65.5, 31], [66, 26], [65, 22]];
  fillShaded(g, body, 0, NT);
  const neck = [[58, 20], [64, 21], [66, 26], [67, 22], [68, 17], [65, 13], [61, 15]];
  fillShaded(g, neck, 0.1, NT, -0.04);
  fillShaded(g, HEADS[kind], 0.3, NT, -0.1);
  if (kind === 'wolf') {
    fillShaded(g, [[66, 13], [66.5, 5], [71, 11]], 0.35, NT, -0.2); fillShaded(g, [[71, 12], [73, 4], [76, 12.5]], 0.36, NT, -0.2);
    put(g, 72, 8, P.ear, 0.37); put(g, 73, 9, P.ear, 0.37); put(g, 67, 9, P.ear, 0.37);
    for (const [x, y] of [[80, 20], [81, 21], [82, 21], [83, 21], [84, 21], [78, 21], [79, 22], [80, 22]]) put(g, x, y, P.pale, 0.4);
    rect(g, 86, 18, 2, 2, P.nose, 0.5); line(g, [[80, 23], [85, 22]], P.ln, 0.5);
    line(g, [[75, 15], [77, 15]], P.ln, 0.55); put(g, 76, 14, P.eye || P.ln, 0.55);
    for (let i = 0; i < 7; i++) line(g, [[61 + i, 16 + i * 0.6], [59 + i + Math.round(sw * 0.4), 22 + i * 0.7]], P.ruff[i % 3], 0.2);
  } else if (kind === 'cat') {
    fillShaded(g, [[66, 12], [66, 6.5], [70.5, 10]], 0.35, NT, -0.2); fillShaded(g, [[72, 10], [74.5, 5], [77, 10.5]], 0.36, NT, -0.2);
    put(g, 67, 9, P.ear, 0.37); put(g, 74, 8, P.ear, 0.37);
    rect(g, 82, 16, 2, 2, P.nose, 0.5); line(g, [[78, 21], [82, 20]], P.ln, 0.5);
    line(g, [[74, 14], [77, 14]], P.ln, 0.55); put(g, 75, 15, P.eye, 0.56); put(g, 76, 15, P.eye, 0.56);
    for (const y of [19, 21]) line(g, [[81, y], [85, y - 0.5 + (y - 19) * 0.5]], P.whisker, 0.6);
    for (const [x, y] of [[28, 26], [34, 24], [40, 27], [46, 25], [52, 27], [31, 31], [43, 31], [24, 29], [56, 30]]) { put(g, x, y, P.rosette, 0.25); put(g, x + 1, y, P.rosette, 0.25); put(g, x, y + 1, P.rosette, 0.25); }
  } else {
    const curl = (x, y, z) => { put(g, x, y, P.curl[0], z); put(g, x + 1, y, P.curl[1], z); put(g, x - 1, y + 1, P.curl[1], z); put(g, x, y + 1, P.curl[2], z); put(g, x + 1, y + 1, P.curl[1], z); put(g, x + 2, y + 1, P.curl[2], z); put(g, x, y + 2, P.curl[2], z); put(g, x + 1, y + 2, P.curl[2], z); };
    for (const [x, y] of [[62, 10], [65, 7], [69, 5], [60, 14], [63, 13], [66, 10], [59, 18], [62, 17], [65, 14], [61, 21], [64, 20], [67, 18], [57, 22], [60, 24], [64, 24], [68, 22], [56, 19], [58, 15]]) curl(x + Math.round(sw * 0.3), y, 0.45);
    for (let i = 0; i < 4; i++) { put(g, 76 + i * 1.5, 13, P.ln, 0.55); }
    rect(g, 75, 12, 4, 4, '#ffffff', 0.55); rect(g, 76, 13, 3, 3, P.eye, 0.56); put(g, 77, 13, '#ffffff', 0.57); line(g, [[74, 11], [79, 10]], P.ln, 0.56);
    rect(g, 84, 15, 3, 3, P.nose, 0.5); line(g, [[74, 21], [85, 20.5]], P.ln, 0.5); for (const x of [76, 79, 82]) put(g, x, 22, '#ffffff', 0.51); put(g, 85, 19, P.ln, 0.51);
    for (const [x, y] of [[28, 26], [38, 25], [48, 26], [33, 31], [44, 31]]) { line(g, [[x, y], [x + 2, y - 1], [x + 3, y + 1]], P.curl[1], 0.25); }
    rect(g, 66, 24, 3, 3, P.gold, 1.2); put(g, 67, 27, P.goldd, 1.21); line(g, [[62, 22], [70, 25]], P.cloth, 1.19);
  }
  line(g, [[55, 23], [58, 28], [58, 34]], P.sh, 0.2); line(g, [[56, 24], [58, 28]], P.hi, 0.21);
  line(g, [[21, 23], [24, 28], [24, 33]], P.sh, 0.2); line(g, [[20, 25], [22, 29]], P.hi, 0.21);
  line(g, [[26, 36], [52, 37]], P.belly || P.sh, 0.2);
  fore(g, 55, 38, W.fn, 2, NT, P);
  hind(g, 21, 37, W.hn, 2, NT, P);
  let seats;
  if (o.seats === 4) seats = bench4(g, P);
  else {
    const n = o.seats || 2, C = [P.clothh, P.cloth, P.cloth, P.clothd];
    const x0 = n === 3 ? 22 : 28, x1 = n === 3 ? 62 : 54;
    fillShaded(g, [[x0, 22.5], [x1, 20.5], [x1 + 1.5, 31], [x0 - 1, 32]], 1.3, C);
    line(g, [[x0 - 1, 30], [x1 + 1.5, 29]], P.gold, 1.31); line(g, [[x0 - 1, 31], [x1 + 1.5, 30]], P.goldd, 1.31);
    for (let x = x0 + 3; x < x1; x += 5) { put(g, x, 26, P.gold, 1.32); put(g, x + 1, 25, P.gold, 1.32); put(g, x - 1, 25, P.gold, 1.32); }
    for (let x = x0 + 2; x < x1; x += 7) { line(g, [[x, 32], [x, 34]], P.gold, 1.32); put(g, x, 35, P.goldd, 1.32); }
    const xs = n === 3 ? [30, 42, 54] : [35, 47];
    seats = xs.map((x, i) => ({ x, y: 20.5 - i * 0.6, row: 0 }));
    for (const s of seats) fillShaded(g, [[s.x - 5, s.y + 1], [s.x + 5, s.y + 0.4], [s.x + 5, s.y - 1.6], [s.x - 5, s.y - 1]], 1.4, [P.seath, P.seat, P.seat, P.leatherd]);
    for (let i = 0; i < xs.length - 1; i++) { const x = (xs[i] + xs[i + 1]) / 2; line(g, [[x, 21], [x, 33]], P.leatherd, 1.42); }
  }
  o.decor?.(g, P, frame, sw);
  outline(g);
  o.after?.(g, P, frame, sw);
  seats = seats.map(q => ({ ...q, y: q.y + g.oy }));
  lip(g, seats);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) };
}
