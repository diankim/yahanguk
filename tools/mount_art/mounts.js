const OUT = '#1a120e';

function grid(w, h) { return { w, h, px: new Array(w * h).fill(null) }; }
function set(g, x, y, c) { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < g.w && y < g.h) g.px[y * g.w + x] = c; }
function ell(g, cx, cy, rx, ry, c, shade, light) {
  for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
    const d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
    if (d > 1) continue;
    const t = (y - cy) / ry;
    set(g, x, y, shade && t > 0.35 ? shade : light && t < -0.55 && d < 0.75 ? light : c);
  }
}
function rect(g, x0, y0, w, h, c) { for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) set(g, x, y, c); }
function outline(g) {
  const out = g.px.slice();
  for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) {
    if (g.px[y * g.w + x]) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => { const nx = x + dx, ny = y + dy; return nx >= 0 && ny >= 0 && nx < g.w && ny < g.h && g.px[ny * g.w + nx] && g.px[ny * g.w + nx] !== OUT; })) out[y * g.w + x] = OUT;
  }
  g.px = out;
}
function legs(g, xs, top, len, c, hoof, f) {
  xs.forEach((x, i) => {
    const lift = (i + f) % 2 ? 1 : 0;
    rect(g, x, top, 3, len - lift, c);
    rect(g, x, top + len - lift - 1, 3, 1, hoof);
  });
}

const PAL = {
  mule: { a: '#8a6a52', b: '#6c5040', c: '#a8876c', m: '#3e2c22', h: '#2a1e18', s: '#7a3b2a', t: '#c9a35a', e: '#1a120e' },
  horse: { a: '#2e2a33', b: '#1f1c24', c: '#4a4553', m: '#0f0d12', h: '#0f0d12', s: '#8c2f2a', t: '#d9b45a', e: '#e8e0c8' },
  turtle: { a: '#5f8a62', b: '#456a49', c: '#7fae7f', m: '#c27b9a', h: '#3a5a3e', s: '#e6b3c6', t: '#fff0d0', e: '#1a120e', sh: '#4c7a55', sl: '#8fbf86' },
  ox: { a: '#5b5f66', b: '#44474d', c: '#7b8088', m: '#2a2c30', h: '#1e1f22', s: '#8a5a32', t: '#b07a46', e: '#1a120e', w: '#6b4a2c', wl: '#8c6a44' },
};

function mule(f, p = PAL.mule) {
  const g = grid(58, 40);
  ell(g, 25, 25, 15, 8, p.a, p.b, p.c);
  legs(g, [13, 18, 30, 35], 30, 9, p.a, p.h, f);
  rect(g, 36, 14, 6, 11, p.a);
  ell(g, 44, 14, 6, 4.6, p.a, p.b, p.c);
  ell(g, 49, 16.5, 3.6, 2.6, p.c);
  rect(g, 37, 4, 3, 8, p.a); rect(g, 42, 3, 3, 9, p.a); rect(g, 38, 5, 1, 6, p.c); rect(g, 43, 4, 1, 6, p.c);
  set(g, 45, 13, p.e); set(g, 50, 16, p.m);
  rect(g, 35, 12, 1, 11, p.m);
  rect(g, 8, 22, 2, 7, p.m); rect(g, 7, 28, 2, 2, p.m);
  rect(g, 17, 17, 16, 3, p.s); rect(g, 17, 17, 16, 1, p.t); rect(g, 22, 20, 3, 5, p.s); rect(g, 22, 24, 3, 1, p.t);
  outline(g);
  return { g, seats: [[25, 17, 0]] };
}

function horse(f, p = PAL.horse) {
  const g = grid(72, 44);
  ell(g, 31, 27, 21, 8.5, p.a, p.b, p.c);
  legs(g, [15, 21, 39, 45], 32, 11, p.a, p.h, f);
  rect(g, 46, 13, 7, 13, p.a);
  ell(g, 55, 13, 7, 5, p.a, p.b, p.c);
  ell(g, 61, 15.5, 4, 2.8, p.c);
  rect(g, 48, 4, 3, 5, p.a); rect(g, 52, 4, 3, 5, p.a);
  set(g, 56, 12, p.e); set(g, 63, 15, p.m);
  rect(g, 44, 8, 3, 18, p.m); rect(g, 47, 7, 4, 2, p.m);
  rect(g, 7, 23, 3, 11, p.m); rect(g, 6, 32, 2, 4, p.m);
  rect(g, 14, 19, 32, 3, p.s); rect(g, 14, 19, 32, 1, p.t); rect(g, 30, 22, 3, 6, p.s); rect(g, 30, 27, 3, 1, p.t);
  outline(g);
  return { g, seats: [[22, 19, 0], [38, 19, 0]] };
}

function turtle(f, p = PAL.turtle) {
  const g = grid(84, 40);
  legs(g, [14, 22, 52, 60], 30, 7, p.a, p.h, f);
  ell(g, 39, 23, 29, 10, p.sh, p.b, p.sl);
  for (let x = 18; x <= 62; x += 9) for (let y = 15; y <= 30; y++) if (((x - 39) / 29) ** 2 + ((y - 23) / 10) ** 2 < 0.88) set(g, x + ((y % 4 < 2) ? 0 : 1), y, p.b);
  rect(g, 11, 30, 57, 2, p.c);
  ell(g, 71, 23, 7, 5, p.a, p.b, p.c);
  set(g, 74, 21, p.e); set(g, 76, 25, p.b);
  ell(g, 7, 30, 4, 2, p.a);
  ell(g, 39, 13, 20, 2.6, p.s); rect(g, 20, 13, 39, 1, p.t);
  set(g, 22, 10, p.m); set(g, 56, 10, p.m); set(g, 39, 9, p.m); set(g, 21, 11, p.m); set(g, 57, 11, p.m);
  outline(g);
  return { g, seats: [[23, 13, 0], [39, 13, 0], [55, 13, 0]] };
}

function oxcart(f, p = PAL.ox) {
  const g = grid(100, 44);
  rect(g, 4, 18, 44, 11, p.w); rect(g, 4, 18, 44, 2, p.wl); rect(g, 4, 28, 44, 1, p.m);
  for (let x = 9; x < 48; x += 10) rect(g, x, 20, 1, 8, p.m);
  rect(g, 2, 13, 2, 16, p.w); rect(g, 48, 13, 2, 16, p.w);
  const wheel = (cx) => { ell(g, cx, 31, 7.5, 7.5, p.m); ell(g, cx, 31, 5.5, 5.5, p.w); const k = f % 2; for (let i = -5; i <= 5; i++) { set(g, cx + (k ? i : 0), 31 + (k ? 0 : i), p.m); set(g, cx + (k ? 0 : i), 31 + (k ? i : 0), p.wl); } set(g, cx, 31, p.m); };
  wheel(14); wheel(38);
  rect(g, 48, 25, 14, 2, p.w);
  ell(g, 74, 27, 13, 7.5, p.a, p.b, p.c);
  legs(g, [63, 68, 79, 84], 31, 10, p.a, p.h, f);
  ell(g, 89, 22, 6, 4.8, p.a, p.b, p.c);
  ell(g, 94, 24.5, 3, 2.4, p.c);
  rect(g, 84, 15, 7, 1, p.t); set(g, 83, 14, p.t); set(g, 82, 13, p.t); set(g, 91, 14, p.t); set(g, 92, 13, p.t);
  set(g, 90, 21, p.e);
  rect(g, 68, 19, 4, 3, p.s);
  outline(g);
  return { g, seats: [[11, 5, 1], [29, 5, 1], [21, 18, 0], [39, 18, 0]] };
}

export const MOUNTS = {
  mule: { name: '짐노새 (1인)', make: mule },
  horse: { name: '야행마 (2인)', make: horse },
  turtle: { name: '연화 거북 (3인)', make: turtle },
  oxcart: { name: '물소 달구지 (4인)', make: oxcart },
};
export { OUT };
