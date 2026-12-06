import { canvas, put, rect, line, outline } from './paint.js';
import { fillShaded, limb, walk, lip, bench4 } from './horse2.js';

const SHAPE = {
  wolf: {
    fore: [60, 34, 21, [5.6, 3.8, 2.8, 3.2]], hind: [22, 31, 22, [7.5, 3.8, 2.8, 3.2]], paw: [4, 2],
    torso: [[60, 20], [50, 21.5], [38, 22.5], [28, 22.5], [21, 23.5], [16.5, 26], [15.5, 30], [17, 33.5], [21, 35], [28, 33.5], [36, 33], [44, 33.5], [52, 35.5], [59, 37.5], [64.5, 35], [67, 30], [66.5, 24], [64, 20.5]],
    neck: [[60, 21], [66, 18.5], [71, 18.5], [73, 24], [70, 30], [65, 33], [61, 28]],
    head: [[66, 17.5], [71, 14.5], [76, 14.8], [79.5, 17], [86, 20], [89.5, 21.6], [89, 24], [84, 25.5], [77, 26.5], [71, 26.8], [67, 24.6], [65.5, 21]],
  },
  cat: {
    fore: [60, 34, 19, [7, 5, 4, 5]], hind: [23, 32, 20, [9, 5, 4, 5]], paw: [6, 2],
    torso: [[61, 22], [56, 19.5], [50, 21], [40, 22.5], [30, 22.5], [24, 20], [19, 20.5], [15.5, 24], [14.5, 29], [16, 33.5], [21, 36], [30, 37], [42, 37.5], [52, 37], [59, 36.5], [64, 34], [66.5, 29], [65.5, 24.5]],
    neck: [[60, 23], [65, 23], [69, 26], [69, 32], [64, 35], [60, 31]],
    head: [[65.5, 25.5], [70, 23], [76, 23], [80.5, 25.5], [82.8, 28.6], [82.4, 31.6], [79, 33.6], [73, 34.2], [68, 32.8], [65.2, 29.4]],
  },
  haetae: {
    fore: [58, 36, 17, [8.5, 6.5, 5.2, 6.2]], hind: [24, 35, 18, [10, 6.5, 5.2, 6.2]], paw: [7, 2],
    torso: [[60, 21], [50, 22.5], [38, 23], [28, 22.5], [21, 23], [16.5, 26.5], [15.5, 31], [17, 36], [22, 39.5], [32, 40.5], [44, 40.5], [54, 40], [61, 38], [65, 33], [65.5, 27], [63.5, 22.5]],
    neck: [[58, 22], [64, 20], [68, 24], [68, 32], [63, 36], [59, 31]],
  },
};

function paw(g, x, y, z, P, [w]) {
  rect(g, x - Math.floor(w / 2), y - 1, w, 2, P.paw[0], z); rect(g, x - Math.floor(w / 2), y + 1, w + 1, 1, P.paw[1], z);
  for (let i = 1; i < w; i += 2) put(g, x - Math.floor(w / 2) + i, y + 1, P.paw[2], z + 0.01);
}
function leg(g, [x, y, L, w], back, [sx, lift], z, T, P, pw) {
  const k = back ? [x - 4 + sx * 0.4, y + L * 0.45 - lift * 0.5] : [x + sx * 0.3, y + L * 0.45 - lift * 0.5];
  const f = [x + sx + (back ? -0.5 : 0.5), y + L - 2 - lift], h = [x + sx + 1, y + L - lift];
  limb(g, [[x, y, w[0]], [k[0], k[1], w[1]], [f[0], f[1], w[2]], [h[0], h[1], w[3]]], z, T);
  paw(g, Math.round(h[0]), Math.round(h[1] + 1), z + 0.05, P, pw);
}

export function beast(frame = 0, P, o = {}) {
  const kind = o.kind || 'wolf', S = SHAPE[kind];
  const g = canvas(100, 72, 10), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  const off = (a, dx, dy) => [a[0] + dx, a[1] + dy, a[2], a[3]];
  leg(g, off(S.fore, 2, 0), false, W.ff, -2, FT, P, S.paw);
  leg(g, off(S.hind, 2, 0), true, W.hf, -2, FT, P, S.paw);
  if (kind === 'wolf') {
    const t = [[18, 24], [13, 27], [10 + sw * 0.5, 33], [9 + sw, 40], [10.5 + sw * 1.2, 45], [13.5 + sw, 44], [15, 37], [17, 30], [20, 26]];
    fillShaded(g, t, -1, [P.hi, P.base, P.sh, P.dk]);
    for (const [x, y] of [[10, 43], [11, 44], [12, 44], [11, 45]]) put(g, x + Math.round(sw * 1.1), y, P.tailtip, -0.9);
    for (let i = 0; i < 4; i++) line(g, [[14 - i * 0.3 + sw * 0.6, 30 + i * 3], [12 + sw * 0.8, 33 + i * 3]], P.dk, -0.95);
  } else if (kind === 'cat') {
    for (let i = 0; i < 3; i++) line(g, [[16, 25 + i], [11, 30 + i], [8 + sw * 0.6, 38 + i * 0.6], [8 + sw, 45 + i * 0.3], [11 + sw * 1.6, 49], [14 + sw * 2, 47 - i]], [P.sh, P.base, P.dk][i], -1);
  } else {
    for (let i = 0; i < 4; i++) line(g, [[17, 27 + i], [12, 26 + i], [9 + sw * 0.5, 21 + i], [10 + sw, 15 + i], [14 + sw, 13 + i]], [P.base, P.sh, P.base, P.dk][i], -1);
    for (let k = 0; k < 6; k++) { const x = 8 + (k % 3) * 3 + Math.round(sw), y = 8 + Math.floor(k / 3) * 3 + (k % 2); for (const [dx, dy, c] of [[0, 0, 0], [1, 0, 1], [0, 1, 1], [1, 1, 2], [2, 1, 2], [1, 2, 2]]) put(g, x + dx, y + dy, P.curl[c], -0.9); }
  }
  fillShaded(g, S.torso, 0, NT);
  fillShaded(g, S.neck, 0.1, NT, -0.04);
  if (kind === 'wolf') {
    fillShaded(g, S.head, 0.3, NT, -0.12);
    fillShaded(g, [[66, 17], [65.5, 10], [69.5, 15.5]], 0.25, FT, -0.1);
    fillShaded(g, [[69.5, 15.5], [70.5, 7.5], [74.5, 14.8]], 0.4, NT, -0.25);
    line(g, [[71, 10], [72, 14]], P.ear, 0.41);
    for (const [x, y] of [[78, 23], [80, 23], [82, 23.5], [84, 23.5], [86, 23], [79, 24.5], [81, 24.5], [83, 24.5], [76, 25], [73, 25.5], [70, 25.5]]) { put(g, x, y, P.pale, 0.42); put(g, x + 1, y, P.pale, 0.42); }
    for (const [x, y] of [[67, 26], [68, 28], [66, 30], [64, 31], [69, 29]]) { put(g, x, y, P.pale, 0.15); put(g, x, y + 1, P.ruff[1], 0.15); }
    rect(g, 88, 20, 2, 2, P.nose, 0.5); put(g, 88, 20, P.ln, 0.5);
    line(g, [[80, 25.5], [87, 24.5]], P.ln, 0.5);
    line(g, [[76, 18], [79, 18]], P.ln, 0.55); put(g, 77, 19, P.eye, 0.56); put(g, 78, 19, P.eye, 0.56); put(g, 75, 19, P.ln, 0.55);
    line(g, [[79, 17], [84, 19.5]], P.sh, 0.45);
    for (let i = 0; i < 8; i++) line(g, [[62 + i * 1.2, 18 + i * 0.4], [61 + i * 1.2 + Math.round(sw * 0.3), 22 + i * 0.6]], P.ruff[i % 3], 0.2);
    for (let i = 0; i < 6; i++) line(g, [[24 + i * 6, 23], [23 + i * 6, 26]], P.sh, 0.21);
    line(g, [[22, 34], [52, 35]], P.pale, 0.2);
  } else if (kind === 'cat') {
    fillShaded(g, S.head, 0.3, NT, -0.12);
    fillShaded(g, [[68.5, 24], [69, 19.8], [72.5, 23]], 0.25, FT, -0.1);
    fillShaded(g, [[72, 23.2], [73.5, 19.4], [76.5, 23.4]], 0.4, NT, -0.25); put(g, 73.5, 21.5, P.ear, 0.41);
    rect(g, 81.5, 28, 2, 2, P.nose, 0.5);
    line(g, [[78, 32], [81, 31.5]], P.ln, 0.5); put(g, 80, 30.6, P.ln, 0.5);
    line(g, [[75, 26.4], [78, 26.4]], P.ln, 0.55); put(g, 76, 27.2, P.eye, 0.56); put(g, 77, 27.2, P.eye, 0.56);
    for (const y of [30, 31.6]) line(g, [[79, y], [84, y - 0.6 + (y - 30) * 0.4]], P.whisker, 0.6);
    for (const [x, y] of [[26, 25], [32, 24], [38, 26], [44, 25], [50, 26], [29, 30], [35, 29], [41, 31], [47, 30], [53, 31], [23, 28], [57, 27], [20, 32]]) for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [2, 1], [1, 2]]) put(g, x + dx, y + dy, P.rosette, 0.25);
    line(g, [[56, 21], [60, 26], [61, 32]], P.hi, 0.21); line(g, [[23, 21], [26, 26]], P.hi, 0.21);
  } else {
    const hc = [74, 22], R = 10.5;
    const head = Array.from({ length: 20 }, (_, i) => { const a = i / 20 * Math.PI * 2; return [hc[0] + Math.cos(a) * R * 1.05, hc[1] + Math.sin(a) * R * 0.95]; });
    const curl = (x, y, z) => { for (const [dx, dy, c] of [[0, 0, 0], [1, 0, 0], [-1, 1, 1], [0, 1, 1], [1, 1, 2], [2, 1, 1], [0, 2, 2], [1, 2, 2]]) put(g, x + dx, y + dy, P.curl[c], z); };
    for (let i = 0; i < 16; i++) { const a = Math.PI * (0.45 + i * 0.075), r = R + 2.5; curl(Math.round(hc[0] + Math.cos(a) * r), Math.round(hc[1] - Math.sin(a) * r), 0.28); }
    for (let i = 0; i < 6; i++) curl(Math.round(hc[0] - 3 + Math.cos(Math.PI * (0.6 + i * 0.12)) * (R - 3)), Math.round(hc[1] - Math.sin(Math.PI * (0.6 + i * 0.12)) * (R - 3)), 0.27);
    fillShaded(g, head, 0.3, NT, -0.15);
    for (let i = 0; i < 9; i++) { const a = Math.PI * (0.55 + i * 0.1); curl(Math.round(hc[0] - 1 + Math.cos(a) * (R - 1)), Math.round(hc[1] - Math.sin(a) * (R - 1)), 0.35); }
    fillShaded(g, [[78, 21], [85.5, 21], [87.5, 24], [86.5, 28], [80, 29], [77, 26]], 0.4, [P.muzzle[0], P.muzzle[1], P.muzzle[1], P.muzzle[2]]);
    rect(g, 84, 21, 3, 3, P.nose, 0.5); put(g, 84, 21, P.hi, 0.51);
    line(g, [[78, 28], [87, 27]], P.ln, 0.5); for (const x of [79, 81, 83, 85]) put(g, x, 28.6, '#ffffff', 0.51);
    rect(g, 75, 16, 4, 4, '#ffffff', 0.55); rect(g, 76, 17, 3, 3, P.eye, 0.56); put(g, 77, 17, '#ffffff', 0.57); line(g, [[74, 15], [79.5, 14.5]], P.ln, 0.56);
    fillShaded(g, [[71, 12.5], [72, 7], [74, 4.5], [75.5, 6.5], [75, 12]], 0.6, P.hornT);
    fillShaded(g, [[66, 15], [62.5, 11], [64, 9.5], [68, 13]], 0.58, NT, -0.2);
    for (let i = 0; i < 9; i++) curl(24 + i * 4.2, 21.5 - (i % 2), 0.2);
    for (let r = 0; r < 3; r++) for (let x = 22 + r * 3; x < 58; x += 6) { const y = 27 + r * 4; put(g, x, y, P.sh, 0.21); put(g, x + 1, y + 1, P.sh, 0.21); put(g, x + 2, y + 1, P.sh, 0.21); put(g, x + 1, y, P.hi, 0.21); }
    line(g, [[61, 29], [66, 31], [69, 31]], P.cloth, 1.19); line(g, [[61, 30], [66, 32], [69, 32]], P.clothd, 1.19);
    rect(g, 64, 32, 4, 4, P.gold, 1.2); put(g, 65, 32, '#fff2b0', 1.21); line(g, [[64, 35], [67, 35]], P.goldd, 1.21); put(g, 65, 36, P.goldd, 1.21);
  }
  leg(g, S.fore, false, W.fn, 2, NT, P, S.paw);
  leg(g, S.hind, true, W.hn, 2, NT, P, S.paw);
  let seats;
  if (o.seats === 4) seats = bench4(g, P);
  else {
    const n = o.seats || 2, C = [P.clothh, P.cloth, P.cloth, P.clothd];
    const top = kind === 'cat' ? 21 : 22, x0 = n === 3 ? 24 : 29, x1 = n === 3 ? 60 : 55;
    fillShaded(g, [[x0, top + 0.5], [x1, top - 1], [x1 + 1.5, top + 9], [x0 - 1, top + 10]], 1.3, C);
    line(g, [[x0 - 1, top + 8], [x1 + 1.5, top + 7]], P.gold, 1.31); line(g, [[x0 - 1, top + 9], [x1 + 1.5, top + 8]], P.goldd, 1.31);
    for (let x = x0 + 3; x < x1; x += 5) { put(g, x, top + 4, P.gold, 1.32); put(g, x + 1, top + 3, P.gold, 1.32); put(g, x - 1, top + 3, P.gold, 1.32); }
    for (let x = x0 + 2; x < x1; x += 7) { line(g, [[x, top + 10], [x, top + 11]], P.gold, 1.32); put(g, x, top + 12, P.goldd, 1.32); }
    const xs = n === 3 ? [31, 43, 55] : [36, 48];
    seats = xs.map((x, i) => ({ x, y: top - 1 - i * 0.5, row: 0 }));
    for (const s of seats) fillShaded(g, [[s.x - 5, s.y + 1], [s.x + 5, s.y + 0.4], [s.x + 5, s.y - 1.6], [s.x - 5, s.y - 1]], 1.4, [P.seath, P.seat, P.seat, P.leatherd]);
    for (let i = 0; i < xs.length - 1; i++) { const x = (xs[i] + xs[i + 1]) / 2; line(g, [[x, top], [x, top + 11]], P.leatherd, 1.42); }
  }
  o.decor?.(g, P, frame, sw);
  outline(g);
  o.after?.(g, P, frame, sw);
  seats = seats.map(q => ({ ...q, y: q.y + g.oy }));
  lip(g, seats);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) };
}
