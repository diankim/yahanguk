import { canvas, put, rect, line, outline } from './paint.js';

export const PAL2 = {
  hi: '#7c7a9c', base: '#4d4a68', sh: '#35324c', dk: '#232036', ln: '#16131f',
  fhi: '#4a4762', fbase: '#33304a', fsh: '#26233a', fdk: '#1a1829',
  mane: ['#8a7ad0', '#5a4ea0', '#3a3270', '#221e44'],
  hoof: ['#6a5a4c', '#43382e', '#2a221c'],
  muzzle: '#5e5a7a', eye: '#0e0c14', shine: '#ffffff',
  gold: '#e8bf62', goldd: '#a67e38', leather: '#6e4428', leatherd: '#4a2c1a',
  cloth: '#a8323a', clothd: '#7a2129', clothh: '#d05058', seat: '#3c2a22', seath: '#6a4a36',
};

export function inside(pts, x, y) {
  let c = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [xi, yi] = pts[i], [xj, yj] = pts[j];
    if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c;
  }
  return c;
}
export function fillShaded(g, pts, z, T, bias = 0) {
  const xs = pts.map(p => p[0]), ys = pts.map(p => p[1]);
  const x0 = Math.floor(Math.min(...xs)), x1 = Math.ceil(Math.max(...xs)), y0 = Math.floor(Math.min(...ys)), y1 = Math.ceil(Math.max(...ys));
  for (let x = x0; x <= x1; x++) {
    const col = [];
    for (let y = y0; y <= y1; y++) if (inside(pts, x + 0.5, y + 0.5)) col.push(y);
    if (!col.length) continue;
    const top = col[0], bot = col[col.length - 1], h = Math.max(1, bot - top);
    for (const y of col) {
      const t = (y - top) / h + bias;
      put(g, x, y, t < 0.16 ? T[0] : t < 0.55 ? T[1] : t < 0.82 ? T[2] : T[3], z);
    }
  }
}
export function limb(g, segs, z, T) {
  for (let i = 0; i < segs.length - 1; i++) {
    const [ax, ay, aw] = segs[i], [bx, by, bw] = segs[i + 1];
    const dx = bx - ax, dy = by - ay, L = Math.hypot(dx, dy) || 1, nx = -dy / L, ny = dx / L;
    const quad = [[ax + nx * aw / 2, ay + ny * aw / 2], [bx + nx * bw / 2, by + ny * bw / 2], [bx - nx * bw / 2, by - ny * bw / 2], [ax - nx * aw / 2, ay - ny * aw / 2]];
    const xs = quad.map(p => p[0]), ys = quad.map(p => p[1]);
    for (let y = Math.floor(Math.min(...ys)); y <= Math.ceil(Math.max(...ys)); y++) for (let x = Math.floor(Math.min(...xs)); x <= Math.ceil(Math.max(...xs)); x++) {
      if (!inside(quad, x + 0.5, y + 0.5)) continue;
      const s = ((x + 0.5 - ax) * nx + (y + 0.5 - ay) * ny) / (Math.max(aw, bw) / 2);
      put(g, x, y, s > 0.45 ? T[0] : s > -0.2 ? T[1] : s > -0.7 ? T[2] : T[3], z);
    }
  }
}
export function hoof(g, x, y, z, P) {
  rect(g, x - 2, y - 2, 5, 3, P.hoof[1], z); put(g, x - 2, y - 2, P.hoof[0], z + 0.01); put(g, x - 1, y - 2, P.hoof[0], z + 0.01);
  rect(g, x - 2, y + 1, 6, 1, P.hoof[2], z); put(g, x - 1, y - 3, P.ln, z);
}

export const FRAMES = 8;
export function gait(p, off) {
  const t = ((p + off) % 1 + 1) % 1;
  if (t < 0.62) return [3 - 6 * (t / 0.62), 0];
  const u = (t - 0.62) / 0.38;
  return [-3 + 6 * u, 3 * Math.sin(Math.PI * u)];
}
export function walk(frame) {
  const p = (frame % FRAMES) / FRAMES;
  return { hn: gait(p, 0), fn: gait(p, 0.25), hf: gait(p, 0.5), ff: gait(p, 0.75), p };
}

export function foreleg(g, x, y, [sx, lift], z, T, P) {
  const knee = [x + sx * 0.3, y + 9 - lift * 0.5], fet = [x + sx, y + 15 - lift], hf = [x + sx + 0.5, y + 17 - lift];
  limb(g, [[x, y, 6], [knee[0], knee[1], 4.6], [fet[0], fet[1], 3.2], [hf[0], hf[1], 3.6]], z, T);
  hoof(g, Math.round(hf[0]), Math.round(hf[1] + 1), z + 0.05, P);
}
export function hindleg(g, x, y, [sx, lift], z, T, P) {
  const hock = [x - 3 + sx * 0.4, y + 8 - lift * 0.5], fet = [x - 1 + sx, y + 15 - lift], hf = [x - 0.5 + sx, y + 17 - lift];
  limb(g, [[x, y, 8], [hock[0], hock[1], 4.4], [fet[0], fet[1], 3.2], [hf[0], hf[1], 3.6]], z, T);
  hoof(g, Math.round(hf[0]), Math.round(hf[1] + 1), z + 0.05, P);
}

export const LIFT = 3;
export function lip(g, seats, zmin = 1.4) {
  for (const s of seats) for (let y = Math.round(s.y) - LIFT; y <= Math.round(s.y) - LIFT + 1; y++) for (let x = Math.round(s.x) - 4; x <= Math.round(s.x) + 4; x++) {
    const i = y * g.w + x; if (g.c[i] && g.z[i] >= zmin) g.z[i] = s.row ? 5.5 : 6.5;
  }
}
export function horse2(frame = 0, P = PAL2) {
  const g = canvas(92, 64), W = walk(frame), sw = Math.sin(W.p * Math.PI * 2);
  const FT = [P.fhi, P.fbase, P.fsh, P.fdk], NT = [P.hi, P.base, P.sh, P.dk];
  foreleg(g, 57, 40, W.ff, -2, FT, P);
  hindleg(g, 22, 39, W.hf, -2, FT, P);
  for (let i = 0; i < 7; i++) line(g, [[13, 23 + i], [9 - i * 0.4 + sw * 0.6, 32 + i * 2], [7 - (i % 3) + sw * 1.6, 44 + i * 2], [8 - (i % 2) * 2 + sw * 2.6, 54 + (i % 3)]], P.mane[[1, 2, 1, 3, 2, 1, 3][i]], -1);
  const body = [[50, 20], [42, 22.5], [32, 22], [24, 20], [17, 21], [13, 24], [11, 30], [12, 36], [15, 40], [22, 43], [32, 43.5], [44, 43.5], [52, 42.5], [57, 40], [60.5, 36], [61.5, 30], [63, 25.5], [65.5, 21.5], [68.5, 19.5], [72, 22], [76, 24.5], [80, 24.5], [82.5, 21.5], [82.5, 18], [80, 13], [75, 7.5], [70, 5], [66, 6], [60, 9.5], [55, 14], [52, 18]];
  fillShaded(g, body, 0, NT);
  const head = [[66, 6], [70, 5], [75, 7.5], [80, 13], [82.5, 18], [82.5, 21.5], [80, 24.5], [76, 24.5], [72, 22], [68.5, 19.5], [65.5, 21.5]];
  fillShaded(g, head, 0.3, NT, -0.08);
  for (const [x, y] of [[78, 19], [79, 20], [80, 21], [79, 22], [80, 22], [81, 20], [81, 19]]) put(g, x, y, P.muzzle, 0.35);
  line(g, [[66, 4], [65, 0], [67, 1], [68, 5]], P.dk, 0.4); line(g, [[67, 3], [66, 1]], P.hi, 0.41);
  line(g, [[70, 4], [70, 0], [72, 2], [72, 5]], P.base, 0.42); put(g, 71, 2, P.hi, 0.43);
  line(g, [[69, 15], [71, 19], [74, 22]], P.dk, 0.4);
  line(g, [[74, 12], [76, 12]], P.ln, 0.5); put(g, 75, 13, P.dk, 0.5); line(g, [[73, 11], [74, 11]], P.dk, 0.5); line(g, [[76, 11], [77, 11]], P.dk, 0.5);
  put(g, 81, 18, P.ln, 0.5); put(g, 81, 17, P.dk, 0.5); line(g, [[77, 23], [80, 23]], P.dk, 0.5);
  line(g, [[52, 24], [55, 29], [56, 35], [55, 39]], P.sh, 0.2); line(g, [[53, 25], [56, 31]], P.hi, 0.21);
  line(g, [[19, 22], [23, 28], [24, 35], [22, 40]], P.sh, 0.2); line(g, [[18, 24], [21, 29]], P.hi, 0.21);
  line(g, [[30, 42], [46, 42]], P.dk, 0.2);
  foreleg(g, 55, 41, W.fn, 2, NT, P);
  hindleg(g, 20, 40, W.hn, 2, NT, P);
  for (let i = 0; i < 9; i++) { const t = i / 8, x = 66 - t * 15, y = 6 + t * 14; line(g, [[x + 1, y - 1], [x - 3, y + 3 + (i % 2)], [x - 4 - (i % 3) + Math.round(sw * 0.8 * ((i + 1) % 2)), y + 7 + (i % 2)]], P.mane[[0, 1, 2, 1, 0, 2, 1, 3, 2][i]], 1); }
  line(g, [[68, 5], [71, 8], [72, 11]], P.mane[1], 1.01); line(g, [[69, 5], [72, 9]], P.mane[0], 1.02); line(g, [[67, 6], [69, 10]], P.mane[2], 1.01);
  line(g, [[67, 8], [74, 15], [82, 17]], P.leather, 1.1); line(g, [[74, 15], [72, 22], [76, 23]], P.leather, 1.1); line(g, [[74, 7], [70, 18]], P.leather, 1.1);
  put(g, 74, 15, P.gold, 1.2); put(g, 81, 18, P.gold, 1.2); put(g, 72, 22, P.gold, 1.2);
  line(g, [[81, 19], [70, 24], [58, 25], [48, 24]], P.leatherd, 1.15);
  const blanket = [[28, 22.5], [52, 20.5], [54, 32], [27, 33]];
  fillShaded(g, blanket, 1.3, [P.clothh, P.cloth, P.cloth, P.clothd]);
  line(g, [[28, 31], [54, 30]], P.gold, 1.31); line(g, [[28, 32], [54, 31]], P.goldd, 1.31);
  for (let x = 30; x < 53; x += 4) { put(g, x, 26, P.gold, 1.32); put(g, x + 1, 27, P.gold, 1.32); put(g, x - 1, 27, P.gold, 1.32); put(g, x, 28, P.gold, 1.32); }
  for (const x of [31, 39, 47]) { line(g, [[x, 33], [x, 35]], P.gold, 1.32); put(g, x, 36, P.goldd, 1.32); }
  const saddle = [[29, 21], [36, 22], [44, 21.5], [51, 19.5], [52, 17], [50, 18.5], [44, 20], [36, 20.5], [30, 19], [28, 18]];
  fillShaded(g, saddle, 1.4, [P.seath, P.seat, P.seat, P.leatherd]);
  line(g, [[28, 17], [28, 21]], P.goldd, 1.41); line(g, [[52, 16], [52, 19]], P.goldd, 1.41); line(g, [[40, 20], [40, 22]], P.goldd, 1.41);
  line(g, [[35, 22], [35, 34]], P.leatherd, 1.42); rect(g, 33, 34, 4, 2, P.gold, 1.43); put(g, 34, 35, P.goldd, 1.44);
  line(g, [[47, 21], [47, 33]], P.leatherd, 1.42); rect(g, 45, 33, 4, 2, P.gold, 1.43); put(g, 46, 34, P.goldd, 1.44);
  line(g, [[26, 21], [20, 28]], P.leatherd, 1.2); line(g, [[54, 21], [58, 31], [57, 37]], P.leatherd, 1.2);
  outline(g);
  const seats = [{ x: 35, y: 20, row: 0 }, { x: 47, y: 19, row: 0 }];
  lip(g, seats);
  return { g, seats, bob: Math.round(0.5 - 0.5 * Math.cos(W.p * Math.PI * 4)) };
}
