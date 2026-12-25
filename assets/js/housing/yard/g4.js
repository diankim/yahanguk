const S = { wd: '#9a6a40', wdD: '#74502e', wdL: '#c08a56', soil: '#7a5a3a', soilL: '#94704a', soilD: '#5a402a', leaf: '#5f9a46', leafD: '#467a36', leafL: '#86bc5a', bam: '#8aaa4a', bamD: '#5e7a32', bamL: '#b8d070', bamN: '#4a6228', pot: '#a85a3a', potD: '#7a3e28', potL: '#c87a52', onggi: '#6a4430', onggiL: '#8a6448', onggiD: '#4a2e1e', wa: '#3f7a8a', waL: '#6aa4b0', lotus: '#f09ab4', lotusL: '#fcd0dc', gold: '#e8c040', goldD: '#c09a28', white: '#f6f0e4', purple: '#9a7ac8', purpleL: '#c4aae4', purpleD: '#6a4a98', red: '#d0402a', redL: '#f06a4a', saffron: '#e8a028', st: '#a8a296', st2: '#8a857a' };
const hh = (x, y, s = 0) => { let h = (x * 374761393 + y * 668265263 + s * 2246822519) >>> 0; h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
const rng = seed => { let a = seed; return () => { a = (a * 1103515245 + 12345) & 0x7fffffff; return a / 0x7fffffff; }; };
function canvas(W, H) {
  const g = Array.from({ length: H }, () => Array(W).fill(0));
  const set = (x, y, c, only0) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < W && y < H && (!only0 || !g[y][x])) g[y][x] = c; };
  const thick = (x0, y0, x1, y1, w0, w1) => { const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2); for (let i = 0; i <= n; i++) { const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, w = w0 + (w1 - w0) * t; if (w < 1.3) { set(x, y, 1); continue; } for (let dx = -w / 2; dx <= w / 2; dx += .5) { const sd = dx / (w / 2 + .01); set(x + dx, y, sd < -.35 ? 4 : sd > .4 ? 2 : 3); } } };
  const blob = (cx, cy, r, ry, CX, CY, RX, RY, seed) => { for (let y = Math.floor(cy - ry - 1); y <= cy + ry + 1; y++) for (let x = Math.floor(cx - r - 1); x <= cx + r + 1; x++) {
    if (x < 0 || y < 0 || x >= W || y >= H) continue; const nx = (x - cx) / r, ny = (y - cy) / ry, d = Math.hypot(nx, ny) - hh(x, y, seed) * .3; if (d > 1) continue;
    const lit = -((x - CX) / RX) * .4 - ((y - CY) / RY) * .9 - nx * .3 - ny * .6; g[y][x] = (d > .78 && ny > .25) ? 5 : lit > .75 ? 7 : lit < -.5 ? 5 : 6; } };
  const ground = (cx, cy, rx, ry) => { for (let dx = -rx; dx <= rx; dx++) for (let dy = -ry; dy <= ry; dy++) if (dx * dx / (rx * rx) + dy * dy / (ry * ry) <= 1) set(cx + dx, cy + dy, 9); };
  const out = (pal) => ({ w: W, h: H, pal, front: g.map(r => r.map(c => c ? c.toString(16) : '.').join('')).join('') });
  return { g, set, thick, blob, ground, out };
}
function roundTree(pal, seed, opts = {}) {
  const W = 64, H = 96, c = canvas(W, H), rnd = rng(seed);
  c.ground(32, 90, 9, 2); c.thick(32, 90, 30, 78, 9, 6); c.thick(30, 78, 33, 64, 6, 5); c.thick(26, 91, 30, 86, 3, 2); c.thick(38, 91, 35, 86, 3, 2);
  const CX = 32, CY = opts.cy || 34, RX = opts.rx || 29, RY = opts.ry || 22, inDome = (x, y) => ((x - CX) / RX) ** 2 + ((y - CY) / RY) ** 2 <= 1;
  for (const [tx, ty] of [[8, 34], [16, 18], [27, 12], [40, 13], [50, 20], [57, 33], [22, 40], [45, 40]]) { const mx = (33 + tx) / 2 + (tx < 33 ? -3 : 3), my = (64 + ty) / 2 + 4; c.thick(33, 64, mx, my, 4, 2.6); c.thick(mx, my, tx, ty, 2.6, 1.2); }
  const cl = []; let guard = 0;
  while (cl.length < (opts.n || 46) && guard++ < 4000) { const x = CX + (rnd() * 2 - 1) * RX, y = CY + (rnd() * 2 - 1) * RY; if (!inDome(x, y)) continue; if (y > CY + 12 && Math.abs(x - 33) < 9) continue; cl.push([x, y, 3.4 + rnd() * 2.4]); }
  for (const [cx, cy, r] of cl.sort((a, b) => a[1] - b[1])) c.blob(cx, cy, r, r * .9, CX, CY, RX, RY, seed);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const v = c.g[y][x]; if (v < 5 || v > 7) continue; if (hh(x >> 1, (y >> 1) + 99, seed) < (opts.gap ?? .07)) { c.g[y][x] = 0; continue; } if (v === 6 && hh(x * 7, y * 3, seed) < .16) c.g[y][x] = 7; if (v !== 5 && hh(x * 5, y * 11, seed) < .06) c.g[y][x] = 8; }
  if (opts.fruit) for (let i = 0; i < opts.fruit; i++) { let t = 0; while (t++ < 60) { const x = Math.round(CX + (rnd() * 2 - 1) * RX * .9), y = Math.round(CY + (rnd() * 2 - 1) * RY * .9); if (c.g[y]?.[x] >= 5 && c.g[y][x] <= 8) { c.set(x, y, 10); c.set(x + 1, y, 10); c.set(x, y + 1, 11); c.set(x + 1, y + 1, 11); c.set(x, y - 1, 12); break; } } }
  if (opts.petals) for (let i = 0; i < opts.petals; i++) { const a = rnd() * 6.28, r = 2 + rnd() * 12; c.set(32 + Math.cos(a) * r * 1.6, 90 + Math.sin(a) * r * .45, rnd() < .5 ? 7 : 8); }
  return c.out(pal);
}
function pineTree() {
  const W = 64, H = 96, c = canvas(W, H), rnd = rng(4242);
  c.ground(32, 90, 10, 2);
  c.thick(30, 90, 34, 76, 8, 6); c.thick(34, 76, 27, 60, 6, 5); c.thick(27, 60, 33, 44, 5, 4); c.thick(33, 44, 31, 28, 4, 3);
  c.thick(28, 64, 12, 58, 3.4, 2); c.thick(32, 48, 52, 42, 3, 1.8); c.thick(31, 34, 18, 26, 2.4, 1.4); c.thick(26, 91, 29, 87, 3, 2);
  const pads = [[12, 52, 12, 4.5], [50, 38, 12, 4.5], [18, 22, 10, 4], [36, 16, 11, 4.4], [31, 24, 9, 3.6], [33, 8, 7, 3]];
  for (const [px, py, rx, ry] of pads) { for (let i = 0; i < 16; i++) { const x = px + (rnd() * 2 - 1) * rx * .8, y = py + (rnd() * 2 - 1) * ry * .4; c.blob(x, y, 3 + rnd() * 2.2, 1.9 + rnd() * .8, px, py - 3, rx, ry * 2, 7); } }
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const v = c.g[y][x]; if (v === 6 && hh(x * 3, y * 5, 9) < .18) c.g[y][x] = 7; if (v === 7 && hh(x, y * 7, 3) < .2) c.g[y][x] = 8; }
  return c.out(['#000', '#2e2018', '#3e2a1e', '#5a3c2a', '#7a5638', '#1e4a2e', '#2e6a3e', '#4a8a4a', '#7ab060', '#4a7a3a']);
}
function crownTree(o) {
  const K = o.k || 1, W = Math.round(64 * K), H = Math.round(o.H * K), c = canvas(W, H), rnd = rng(o.seed), B0 = o.H - 6, B = Math.round(B0 * K), S2 = v => v * K;
  const th = (x0, y0, x1, y1, w0, w1) => c.thick(S2(x0), S2(y0), S2(x1), S2(y1), S2(w0), S2(w1));
  c.ground(S2(32), B, Math.round(S2(10)), Math.round(S2(2)));
  for (const t of o.trunk(B0)) th(...t);
  const limbs = o.limbs(B0);
  for (const t of limbs) th(...t);
  const cl = []; let guard = 0;
  while (cl.length < o.n * K * K && guard++ < 40000) { const x = rnd() * W, y = rnd() * H; if (!o.inside(x / K, y / K)) continue; cl.push([x, y, S2(o.r[0] + rnd() * (o.r[1] - o.r[0]))]); }
  const [CX, CY, RX, RY] = o.box.map(S2);
  for (const [cx, cy, r] of cl.sort((a, b) => a[1] - b[1])) c.blob(cx, cy, r, r * .9, CX, CY, RX, RY, o.seed);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const v = c.g[y][x]; if (v < 5 || v > 7) continue; if (v === 6 && hh(x * 7, y * 3, o.seed) < .18) c.g[y][x] = 7; if (v !== 5 && hh(x * 5, y * 11, o.seed) < (o.spark ?? .06)) c.g[y][x] = 8; }
  if (o.showLimbs) { const tmp = canvas(W, H); for (const [x0, y0, x1, y1, w0, w1] of limbs) tmp.thick(S2(x0), S2(y0), S2(x1), S2(y1), Math.max(1, S2(w0) * .7), Math.max(1, S2(w1) * .7)); for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (tmp.g[y][x] && c.g[y][x] >= 5 && o.showLimbs(x / K, y / K)) c.g[y][x] = tmp.g[y][x] === 4 ? 3 : 2; }
  if (o.fruit) for (let i = 0; i < Math.round(o.fruit * K * K); i++) { let t = 0; while (t++ < 80) { const x = Math.round(rnd() * W), y = Math.round(rnd() * H); if (c.g[y]?.[x] >= 5 && c.g[y][x] <= 8 && c.g[y][x + 1] >= 5 && c.g[y + 1]?.[x] >= 5) { c.set(x, y, 10); c.set(x + 1, y, 10); c.set(x, y + 1, 11); c.set(x + 1, y + 1, 11); c.set(x, y - 1, 12); break; } } }
  return c.out(o.pal);
}
function cherryTree() {
  const H = 100;
  return crownTree({ H, k: 1.6, seed: 3131, n: 200, r: [3, 5.4], box: [32, 50, 31, 34],
    inside: (x, y) => { const dx = (x - 32) / 31, dy = (y - 50) / (y < 50 ? 36 : 32); return dx * dx + dy * dy <= 1 && y < 84; },
    trunk: B => [[32, B, 31, 74, 8, 6], [26, B + 1, 30, B - 4, 3, 2], [38, B + 1, 34, B - 4, 3, 2]],
    limbs: () => [[31, 76, 18, 52, 4, 2], [18, 52, 6, 46, 2, 1], [31, 74, 44, 50, 4, 2], [44, 50, 58, 42, 2, 1], [32, 72, 30, 40, 3.4, 2], [30, 40, 24, 22, 2, 1], [30, 44, 40, 24, 2, 1], [20, 54, 14, 64, 1.6, 1], [44, 52, 52, 64, 1.6, 1], [26, 46, 12, 34, 1.6, 1], [40, 48, 54, 32, 1.6, 1]],
    showLimbs: (x, y) => y > 30 && hh(x >> 1, y >> 1, 5) < .55, spark: .1,
    pal: ['#000', '#3e1e1c', '#4e2622', '#6a3430', '#86463e', '#e08aa6', '#f2aec4', '#fbd0dc', '#ffffff', '#5a8a42', '#e9b0c4', '#000', '#000', '#f6c6d4'] });
}
function persimmonTree() {
  const H = 132;
  return crownTree({ H, k: 1.6, seed: 515, n: 300, r: [3.2, 5.4], box: [32, 56, 31, 52],
    inside: (x, y) => { if (y < 4 || y > 104) return false; const t = (y - 4) / 100, half = t < .62 ? 32 * (t / .62) ** .75 : 32 * (1 - (t - .62) / .38 * .45); return Math.abs(x - 32) <= half; },
    trunk: B => [[31, B, 32, 98, 8, 6], [32, 98, 30, 60, 6, 4], [25, B + 1, 29, B - 5, 3, 2], [39, B + 1, 35, B - 5, 3, 2]],
    limbs: () => [[31, 96, 18, 78, 3, 2], [32, 94, 46, 74, 3, 2], [31, 80, 22, 56, 2.4, 1.4], [31, 76, 42, 50, 2.4, 1.4], [30, 62, 32, 24, 2.4, 1.2], [30, 100, 14, 90, 2.4, 1.4], [33, 100, 50, 90, 2.4, 1.4]],
    showLimbs: (x, y) => y > 74 && hh(x >> 1, y >> 1, 9) < .4, spark: .04, fruit: 34,
    pal: ['#000', '#3a2820', '#4a3226', '#6a4a36', '#8a644a', '#2e5a22', '#467a2e', '#66a03e', '#9ac85a', '#5a8a42', '#f0802a', '#c8501a', '#3a3a1a'] });
}
function palmTree() {
  const W = 64, H = 112, c = canvas(W, H), rnd = rng(919), B = H - 6;
  c.ground(30, B, 9, 2);
  const top = [33, 34];
  for (let i = 0; i <= 24; i++) { const t = i / 24, t2 = (i + 1) / 24, x0 = 30 + 3 * t * t, y0 = B - (B - top[1]) * t, x1 = 30 + 3 * t2 * t2, y1 = B - (B - top[1]) * t2; c.thick(x0, y0, x1, y1, 5.2 - t * 1.6, 5.2 - t2 * 1.6); }
  for (let y = top[1] + 4; y < B; y += 3) for (let dx = -2; dx <= 2; dx++) { const x = Math.round(30 + 3 * ((B - y) / (B - top[1])) ** 2 + dx); if (c.g[y]?.[x]) c.g[y][x] = 1; }
  const [tx, ty] = top, fr = [];
  for (const h of [-1, -.78, -.5, -.26, .26, .5, .78, 1]) { const a = Math.abs(h); fr.push([h * 1.1 + Math.sign(h) * .25 * (1 - a), -.2 - .75 * Math.sin(Math.PI * Math.min(1, a * 1.4 + .15)) + (a < .15 ? .35 : 0), (a < .15 ? 22 : 30) + rnd() * 5]); }
  for (const h of [-.9, -.45, .45, .9]) fr.push([h, .15, 18 + rnd() * 4]);
  fr.sort((p, q) => q[1] - p[1]);
  for (const [fx, fy, len] of fr) {
    let px = tx, py = ty, dx = fx, dy = fy;
    for (let s = 0, k = 0; s <= len; s += .5, k++) { const t = s / len; dy += .026; const n = Math.hypot(dx, dy); px += dx / n * .5; py += dy / n * .5;
      const ll = 5.5 * Math.sin(Math.PI * Math.min(1, t * 1.05 + .05)) + .5;
      if (k % 3 === 0) for (const sd of [-1, 1]) { const lx = (dx / n) * .55 + sd * (-dy / n) * .5, ly = (dy / n) * .55 + sd * (dx / n) * .5 + .7, m = Math.hypot(lx, ly); for (let q = .5; q <= ll; q += .5) c.set(px + lx / m * q, py + ly / m * q, q > ll - 1.2 ? 7 : (sd > 0 ? 5 : 6)); }
      c.set(px, py, 8); }
  }
  for (const [dx, dy] of [[-3, 2], [0, 3], [3, 2], [-1, 5], [2, 5]]) { c.set(tx + dx, ty + dy, 10); c.set(tx + dx + 1, ty + dy, 10); c.set(tx + dx, ty + dy + 1, 11); c.set(tx + dx + 1, ty + dy + 1, 11); }
  return c.out(['#000', '#6a5a46', '#8a7a62', '#a89a80', '#c4b89c', '#1e4a22', '#2e6a2e', '#4a8a3a', '#6aa04a', '#7a9a4a', '#8a5a2a', '#5a3a1a']);
}
const bush = (x0, y0, w, d, z, seed, flowers) => { const out = [], r = rng(seed);
  for (let i = 0; i < Math.round(w * d * 60); i++) { const x = x0 + .06 + r() * (w - .12), y = y0 + .06 + r() * (d - .12); out.push({ t: 'ell', x, y, z: z + r() * .16, rx: 4 + r() * 2.6, ry: 3 + r() * 1.6, c: [S.leafD, S.leaf, S.leafL][i % 3], o: 1 + (x + y) * .01 }); }
  for (let i = 0; i < Math.round(w * d * 150); i++) { const x = x0 + .04 + r() * (w - .08), y = y0 + .04 + r() * (d - .08), [c, cL] = flowers[i % flowers.length], zz = z + .2 + r() * .14, oo = 3 + (x + y) * .01; out.push({ t: 'ell', x, y, z: zz, rx: 1.8 + r() * .9, ry: 1.5 + r() * .7, c, flat: 1, o: oo }, { t: 'ell', x: x - .01, y: y - .01, z: zz + .01, rx: .7, ry: .6, c: cL, flat: 1, o: oo + .0001 }); }
  return out; };
const flat = (x, y, z, rx, ry, c) => ({ t: 'ell', x, y, z, rx, ry, c, flat: 1 });
const bed = (x, y, w, d, h) => [{ x, y, w, d, h, c: S.wdD }, { x, y: y + d - .02, w, d: .02, h, c: S.wd }, { x: x + .04, y: y + .04, w: w - .08, d: d - .08, h: .01, z: h, c: S.soil }];
const hidBed = (x, y, w, d) => [{ x, y, w, d, h: .04, c: S.soilD }];
const pot = (x, y, z, s, cTop) => [{ x: x - s / 2, y: y - s / 2, w: s, d: s, h: s * 1.1, z, c: S.potD }, { x: x - s / 2, y: y + s / 2 - .01, w: s, d: .01, h: s * 1.1, z, c: S.pot }, { x: x - s / 2 - .02, y: y - s / 2 - .02, w: s + .04, d: s + .04, h: .04, z: z + s * 1.1, c: S.potL }, { x: x - s / 2 + .02, y: y - s / 2 + .02, w: s - .04, d: s - .04, h: .005, z: z + s * 1.1 + .04, c: cTop || S.soilD }];
const mum = (x, y, z, c, cL) => [{ t: 'ell', x, y, z, rx: 4.4, ry: 3.4, c: S.leafD }, { t: 'ell', x: x - .02, y: y - .02, z: z + .12, rx: 3.6, ry: 3, c }, { t: 'ell', x: x - .04, y: y - .04, z: z + .16, rx: 1.8, ry: 1.4, c: cL }];
export const YARD = {
  y_flower_shelf: { name: '꽃 선반', W: 2, D: 1, top: .62, parts: [
    ...[[.08, .18], [1.84, .18], [.08, .7], [1.84, .7]].map(([x, y]) => ({ x, y, w: .08, d: .08, h: .62, c: S.wdD })),
    { x: .06, y: .16, w: 1.88, d: .64, h: .05, z: .26, c: S.wd }, { x: .06, y: .78, w: 1.88, d: .02, h: .05, z: .26, c: S.wdD },
    { x: .06, y: .16, w: 1.88, d: .64, h: .05, z: .57, c: S.wdL }, { x: .06, y: .78, w: 1.88, d: .02, h: .05, z: .57, c: S.wd },
    ...pot(.4, .48, .62, .18), ...mum(.4, .48, .83, S.red, S.redL), ...pot(1.0, .48, .62, .16), { t: 'ell', x: 1.0, y: .48, z: .86, rx: 3.6, ry: 4, c: S.leaf }, { t: 'ell', x: .98, y: .46, z: .98, rx: 2, ry: 2.4, c: S.leafL }, ...pot(1.58, .48, .62, .18), ...mum(1.58, .48, .83, S.purple, S.purpleL),
    { x: .5, y: .3, w: .3, d: .3, h: .16, z: .31, c: S.st2 }, { x: .5, y: .3, w: .3, d: .3, h: .02, z: .47, c: S.st }, { x: 1.2, y: .32, w: .4, d: .3, h: .1, z: .31, c: S.potD }, { x: 1.2, y: .32, w: .4, d: .3, h: .02, z: .41, c: S.soil }] },
  y_flowerbed: { name: '꽃밭 두둑', W: 2, D: 1, parts: [
    ...hidBed(.16, .26, 1.68, .48),
    ...bush(.04, .1, 1.92, .8, .02, 77, [[S.red, S.redL], [S.gold, '#f8e070'], [S.lotus, S.lotusL], [S.white, '#ffffff'], [S.purple, S.purpleL], [S.lotus, S.lotusL]])] },
  y_bamboo: { name: '대숲 한 무더기', W: 2, D: 1, sway: { from: 1.2 }, parts: [
    { ...flat(1, .5, 0, 24, 8, S.soilD), o: -9 }, { ...flat(1, .5, .01, 20, 6, '#6a7a3a'), o: -8 },
    ...[[.18, .3, 2.1], [.42, .62, 2.5], [.66, .36, 2.3], [.92, .68, 2.7], [1.14, .3, 2.4], [1.38, .64, 2.6], [1.62, .34, 2.2], [1.8, .66, 2.0]].flatMap(([x, y, h], i) => [
      { x, y, w: .07, d: .07, h, c: i % 2 ? S.bam : S.bamD }, { x, y: y + .06, w: .07, d: .01, h, c: S.bamL },
      ...[.4, .8, 1.2, 1.6, 2.0].filter(z => z < h).map(z => ({ x: x - .005, y: y - .005, w: .08, d: .08, h: .02, z, c: S.bamN })),
      { t: 'ell', x: x + .12, y: y, z: h - .1, rx: 5, ry: 2.4, c: S.leafD }, { t: 'ell', x: x - .1, y: y + .04, z: h + .05, rx: 4.6, ry: 2.2, c: S.leaf }, { t: 'ell', x: x + .02, y: y - .02, z: h + .18, rx: 3, ry: 1.6, c: S.leafL },
      { t: 'ell', x: x + .14, y: y + .02, z: h * .6, rx: 3.4, ry: 1.4, c: S.leaf }]),
    { x: .8, y: .44, w: .04, d: .04, h: .16, c: S.bamL }, { x: 1.3, y: .46, w: .05, d: .05, h: .1, c: S.bamL }] },
  y_lotus_jar: { name: '연꽃 큰 독', W: 1, D: 1, parts: [
    { ...flat(.5, .5, 0, 12, 6, '#5a4a3a'), o: -9 },
    { x: .2, y: .2, w: .6, d: .6, h: .5, c: S.onggi, o: 0 }, { x: .2, y: .79, w: .6, d: .01, h: .5, c: S.onggiL, o: .1 }, { x: .79, y: .2, w: .01, d: .6, h: .5, c: S.onggiD, o: .1 },
    { t: 'ell', x: .5, y: .5, z: .5, rx: 12, ry: 6, c: S.onggiL, o: 1 }, { ...flat(.5, .5, .52, 10, 5, S.onggiD), o: 1.1 }, { ...flat(.5, .5, .52, 9, 4.5, S.wa), o: 1.2 }, { ...flat(.44, .46, .53, 3, 1.4, S.waL), o: 1.3 },
    { x: .26, y: .76, w: .48, d: .01, h: .02, z: .36, c: S.onggiD, o: .2 },
    { ...flat(.36, .56, .54, 3.6, 1.8, S.leafD), o: 2 }, { ...flat(.36, .55, .55, 2.6, 1.3, S.leaf), o: 2.1 }, { ...flat(.64, .42, .54, 3, 1.5, S.leaf), o: 2 },
    { x: .55, y: .55, w: .02, d: .02, h: .24, z: .52, c: S.leafD, o: 3 }, { t: 'ell', x: .56, y: .56, z: .8, rx: 2.6, ry: 2.2, c: S.lotus, o: 3.1 }, { t: 'ell', x: .55, y: .55, z: .84, rx: 1.4, ry: 1.4, c: S.lotusL, o: 3.2 }, { t: 'ell', x: .56, y: .56, z: .88, rx: .6, ry: .6, c: S.gold, o: 3.3 }] },
  y_pine: { name: '늙은 소나무', W: 2, D: 2, foot: [[1, 1]], over: 1, spr: pineTree() },
  y_mum_row: { name: '국화 화분 줄', W: 2, D: 1, parts: [
    { x: .04, y: .3, w: 1.92, d: .4, h: .08, c: S.st2 }, { x: .04, y: .68, w: 1.92, d: .02, h: .08, c: '#6e6a62' }, { x: .04, y: .3, w: 1.92, d: .4, h: .01, z: .08, c: S.st },
    ...[[.26, S.gold, '#f8e070'], [.74, S.white, '#ffffff'], [1.22, S.purple, S.purpleL], [1.7, S.saffron, '#f8c860']].flatMap(([x, c, cL]) => [...pot(x, .5, .09, .2), ...mum(x, .5, .32, c, cL), { t: 'ell', x: x + .06, y: .52, z: .46, rx: 1.6, ry: 1.4, c, o: x + 1.2 }])] },
  y_persimmon: { name: '감나무', W: 2, D: 2, foot: [[1, 1]], over: 1, spr: persimmonTree() },
  y_wisteria: { name: '등나무 시렁', W: 3, D: 2, foot: [[0, 0], [2, 0], [0, 1], [2, 1]], over: 1, sway: { from: .9, to: 1.45 }, top: 1.5, pet: 'perch', parts: [
    ...[[.4, .3], [2.6, 1.7]].map(([x, y]) => ({ ...flat(x, y, 0, 6, 3, '#6a5a3a'), o: -9 })),
    ...[[.14, .14], [2.74, .14], [.14, 1.74], [2.74, 1.74]].map(([x, y]) => ({ x, y, w: .12, d: .12, h: 1.4, c: S.wdD })),
    ...[.2, 1.8].map(y => ({ x: .08, y, w: 2.84, d: .06, h: .08, z: 1.4, c: S.wd })), ...[.2, .8, 1.4, 2.0, 2.6].map(x => ({ x, y: .1, w: .06, d: 1.8, h: .06, z: 1.48, c: S.wdL })),
    ...Array.from({ length: 22 }, (_, i) => { const x = .3 + hh(i, 1) * 2.4, y = .3 + hh(i, 2) * 1.4; return [{ t: 'ell', x, y, z: 1.56, rx: 6, ry: 3, c: i % 3 ? S.leaf : S.leafD }]; }).flat(),
    ...Array.from({ length: 26 }, (_, i) => { const x = .26 + hh(i, 5) * 2.5, y = .26 + hh(i, 6) * 1.5; const o = 10 + x + y; return [{ t: 'ell', x, y, z: 1.34, rx: 2.6, ry: 3.4, c: S.purpleD, o }, { t: 'ell', x, y, z: 1.2, rx: 2.2, ry: 3.4, c: S.purple, o: o + .001 }, { t: 'ell', x, y, z: 1.06, rx: 1.6, ry: 2.8, c: S.purpleL, o: o + .002 }, { t: 'ell', x, y, z: .96, rx: .9, ry: 1.6, c: S.purple, o: o + .003 }]; }).flat(),
    { x: .2, y: .16, w: .04, d: .04, h: 1.4, c: '#5a4028' }, { x: 2.76, y: 1.76, w: .04, d: .04, h: 1.4, c: '#5a4028' }] },
  y_cherry: { name: '왕벚나무', W: 2, D: 2, foot: [[1, 1]], over: 1, spr: cherryTree() },
  y_spice_bed: { name: '붉은 향신 꽃밭', W: 2, D: 1, parts: [
    ...hidBed(.16, .26, 1.68, .48),
    ...bush(.04, .1, 1.92, .8, .02, 91, [[S.red, S.redL], [S.red, S.saffron], ['#a82a1e', S.redL], [S.saffron, '#f8c860']]),
    ...[[.4, .4], [1.0, .58], [1.6, .4]].flatMap(([x, y]) => [{ t: 'ell', x: x + .05, y, z: .46, rx: 2, ry: 4.4, c: S.leaf }, { t: 'ell', x: x - .05, y, z: .5, rx: 2, ry: 4.6, c: S.leafL }])] },
  y_palm: { name: '야자 그늘 나무', W: 2, D: 2, foot: [[1, 1]], over: 1, sway: { row: 46 }, spr: palmTree() },
};
