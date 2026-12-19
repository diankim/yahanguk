const hex = h => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
const mixc = (a, b, t) => [0, 1, 2].map(i => Math.round(a[i] + (b[i] - a[i]) * Math.max(0, Math.min(1, t))));
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map(v => (v + .5) / 16);
const bay = (x, y) => BAYER[((y | 0) & 3) * 4 + ((x | 0) & 3)];
function rng(seed) { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const hash = (x, y, s = 0) => { let h = ((x | 0) * 374761393 + (y | 0) * 668265263 + s * 1442695041) >>> 0; h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
const noise2 = (x, y, s) => { const i = Math.floor(x), j = Math.floor(y), f = x - i, g = y - j, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g); const a = hash(i, j, s), b = hash(i + 1, j, s), c = hash(i, j + 1, s), d = hash(i + 1, j + 1, s); return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v; };
const smooth = (x, s) => { const i = Math.floor(x), f = x - i, a = hash(i, 0, s), b = hash(i + 1, 0, s); return a + (b - a) * f * f * (3 - 2 * f); };

export const PHASES = {
  dawn: { sky: ['#6c6fae', '#a487bd', '#e49cb4', '#f8b3a8', '#ffd2a8'], sun: '#fff2d2', glow: '#ffdcb4', sunX: .66, sunY: .78,
    cloud: ['#ffe6d6', '#f1aeb4', '#a585b4'], far: ['#c99ab8', '#9d80aa'], mid: ['#8a7aa0', '#6a6490'], hill: ['#6a7c74', '#4e6064'], tree: ['#58705c', '#3c5050', '#2a3a40'],
    land: ['#8a9a6c', '#6e8460', '#52684e'], rim: '#ffcfb0', amb: '#f2b4ae', ambK: .22, water: '#e8a8b8' },
  day: { sky: ['#3d7fd0', '#5a9ce2', '#80b8ee', '#a8d0f4', '#d2ecf6'], sun: '#fffbea', glow: '#f2fbff', sunX: .24, sunY: .2,
    cloud: ['#ffffff', '#e2edf8', '#a9bdd8'], far: ['#a9c8dc', '#86aac8'], mid: ['#7ea8a8', '#5f8c8c'], hill: ['#6ea65a', '#4e8648'], tree: ['#5c9a48', '#3e7a3c', '#2a5832'],
    land: ['#9ccc68', '#7cb258', '#5c9248'], rim: '#f0fae0', amb: '#ffffff', ambK: 0, water: '#7cb8e0' },
  dusk: { sky: ['#2a2a5c', '#5c3a78', '#ac4e7c', '#ee7458', '#ffb260'], sun: '#ffd884', glow: '#ff9c5c', sunX: .32, sunY: .86,
    cloud: ['#ffb47c', '#cc6078', '#5c3a6c'], far: ['#a65c80', '#7a4670'], mid: ['#5e3c68', '#48305a'], hill: ['#3e3450', '#302a44'], tree: ['#3e3450', '#2c2640', '#1e1a30'],
    land: ['#6a5a5e', '#544a56', '#3e3648'], rim: '#ffa474', amb: '#e27c68', ambK: .32, water: '#f08a6a' },
  night: { sky: ['#060a22', '#0c1636', '#142450', '#1c3466', '#28467a'], sun: '#f0f5ff', glow: '#5a7cc0', sunX: .74, sunY: .24, moon: true,
    cloud: ['#4c6ca4', '#2e4676', '#1a2a50'], far: ['#2e4672', '#253c64'], mid: ['#1e3458', '#182c4c'], hill: ['#16304a', '#12263e'], tree: ['#1c3a4c', '#132c3c', '#0c1e2c'],
    land: ['#24485a', '#1c3a4c', '#142c3c'], rim: '#8ab0e8', amb: '#3a5aa0', ambK: .5, water: '#3a5a90' },
};
export const WEATHERS = {
  clear: {},
  cloudy: { grey: .5, cover: 1, hideSun: true },
  rain: { grey: .65, cover: 1, hideSun: true, dark: .22, rain: 1 },
  drizzle: { grey: .3, cover: .6, hideSun: true, rain: .3 },
  fog: { grey: .35, fog: 1 },
  snow: { grey: .4, cover: .8, hideSun: true, snow: 1, white: .3 },
  wind: { wind: 1, cover: .5 },
  blood: { tint: '#c23a3a', tintK: .4, fog: .5 },
};

export function makeCanvas(w, h) { return { w, h, d: new Uint8ClampedArray(w * h * 4) }; }
function put(cv, x, y, c, a = 1) {
  x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= cv.w || y >= cv.h) return;
  const i = (y * cv.w + x) * 4;
  if (a >= 1) { cv.d[i] = c[0]; cv.d[i + 1] = c[1]; cv.d[i + 2] = c[2]; cv.d[i + 3] = 255; return; }
  for (let k = 0; k < 3; k++) cv.d[i + k] = cv.d[i + k] + (c[k] - cv.d[i + k]) * a; cv.d[i + 3] = 255;
}
const get = (cv, x, y) => { x = Math.max(0, Math.min(cv.w - 1, x | 0)); y = Math.max(0, Math.min(cv.h - 1, y | 0)); const i = (y * cv.w + x) * 4; return [cv.d[i], cv.d[i + 1], cv.d[i + 2]]; };

function lookFor(phase, weather) {
  const P = PHASES[phase], W = WEATHERS[weather] || {};
  const lum = c => c[0] * .3 + c[1] * .55 + c[2] * .15;
  const fix = c => {
    let r = typeof c === 'string' ? hex(c) : c;
    if (W.grey) { const g = lum(r); r = mixc(r, [g, g, g + 8], W.grey); }
    if (W.dark) r = mixc(r, [22, 26, 38], W.dark);
    if (W.white) r = mixc(r, [226, 232, 242], W.white);
    if (W.tint) r = mixc(r, hex(W.tint), W.tintK);
    return r;
  };
  const L = { W, phase, moon: P.moon, sunX: P.sunX, sunY: P.sunY, ambK: P.ambK, amb: hex(P.amb), sun: hex(P.sun), glow: hex(P.glow) };
  for (const k of ['sky', 'cloud', 'far', 'mid', 'hill', 'tree', 'land']) L[k] = P[k].map(fix);
  L.rim = fix(P.rim); L.water = fix(P.water);
  L.horizon = L.sky[L.sky.length - 1];
  L.fogc = mixc(L.horizon, [214, 218, 226], .4);
  return L;
}

function drawSky(cv, L, hz) {
  const n = L.sky.length - 1;
  for (let y = 0; y < cv.h; y++) {
    const t = Math.min(1, y / hz) * n, i = Math.min(n - 1, Math.floor(t)), f = t - i, g = Math.max(0, (f - .5) / .5);
    for (let x = 0; x < cv.w; x++) put(cv, x, y, g > bay(x, y) ? L.sky[i + 1] : L.sky[i]);
  }
}
function drawStars(cv, L, hz, r) {
  for (let k = 0; k < 160; k++) {
    const x = r() * cv.w, y = r() * hz * .8, b = r();
    put(cv, x, y, b > .85 ? [255, 255, 236] : b > .5 ? [180, 198, 236] : [110, 130, 190]);
    if (b > .97) for (const [dx, dy] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) put(cv, x + dx, y + dy, [130, 150, 210]);
  }
}
function drawSun(cv, L, hz) {
  const cx = L.sunX * cv.w, cy = L.sunY * hz, r = L.moon ? 14 : L.phase === 'day' ? 15 : 24, G = L.moon ? 30 : 34;
  for (let y = Math.floor(cy - r - G); y < cy + r + G; y++) for (let x = Math.floor(cx - r - G); x < cx + r + G; x++) {
    const d = Math.hypot(x - cx, y - cy);
    if (d <= r) {
      let c = L.sun;
      if (L.moon) {
        for (const [ox, oy, rr] of [[-5, -3, 4], [4, 4, 3], [-2, 7, 2], [6, -5, 2.5], [0, 0, 2]]) if (Math.hypot(x - cx - ox, y - cy - oy) < rr) c = mixc(L.sun, [160, 178, 214], .4);
        if (Math.hypot(x - cx + 3, y - cy + 3) > r - 1.5) c = mixc(c, [255, 255, 255], .4);
      } else if (L.phase !== 'day') { const k = (y - (cy - r)) / (2 * r); if (k > .55 && ((y - (cy | 0)) % 3 === 0) && k < .95) c = mixc(L.sun, L.glow, .45); }
      put(cv, x, y, c);
    } else if (d < r + G) {
      const t = 1 - (d - r) / G;
      if (t * t > bay(x, y) * .95) put(cv, x, y, mixc(get(cv, x, y), L.glow, .38 + t * .2));
    }
  }
}
function cumulus(cv, L, cx, base, w, seed, sunDir) {
  const r = rng(seed), bumps = [], nb = 5 + (r() * 4 | 0);
  for (let b = 0; b < nb; b++) { const f = b / (nb - 1), env = Math.sin(f * Math.PI); bumps.push([cx + (f - .5) * w, base - 2 - env * w * .16, w * (.1 + env * .12 + r() * .05)]); }
  const inside = (x, y) => y <= base && bumps.some(([bx, by, rd]) => { const q = rd * (1 + (hash(x >> 1, y >> 1, seed) - .5) * .08); return (x - bx) ** 2 + ((y - by) * 1.25) ** 2 <= q * q; });
  for (let y = Math.floor(base - w * .45); y <= base; y++) for (let x = Math.floor(cx - w * .8); x <= cx + w * .8; x++) {
    if (!inside(x, y)) continue;
    const up = !inside(x - sunDir * 2, y - 2), down = !inside(x, y + 3) || y > base - 3, edge = !inside(x - sunDir, y - 1);
    let c = L.cloud[1];
    if (up) c = L.cloud[0]; else if (down) c = L.cloud[2];
    if (!up && !down && edge && bay(x, y) < .5) c = L.cloud[0];
    put(cv, x, y, c);
  }
}
function streak(cv, L, x0, y, w, seed) {
  for (let k = 0; k < 3; k++) {
    const len = w * (1 - k * .25), xs = x0 + k * w * .12 + (hash(k, 1, seed) - .5) * 10;
    for (let x = 0; x < len; x++) { const taper = Math.min(x, len - x) / (len * .2); if (taper < bay(xs + x, y + k * 2)) continue; put(cv, xs + x, y + k * 2, k === 0 ? L.cloud[0] : L.cloud[1]); if (k === 0) put(cv, xs + x, y + 1, L.cloud[1]); }
  }
}
function drawClouds(cv, L, hz, seed) {
  const r = rng(seed), sunDir = L.sunX < .5 ? -1 : 1, many = L.W.cover ? 1 : 0;
  const n = many ? 9 : 4;
  for (let k = 0; k < n; k++) {
    const cx = (k + .3 + r() * .5) / n * cv.w, w = 46 + r() * 50, base = 26 + r() * (many ? 60 : 50);
    if (!L.W.hideSun && Math.abs(cx - L.sunX * cv.w) < w * .7 && Math.abs(base - L.sunY * hz) < 30) continue;
    cumulus(cv, L, cx, base, w, seed * 13 + k, sunDir);
  }
  for (let k = 0; k < 4; k++) streak(cv, L, r() * cv.w * .9, hz * (.58 + r() * .3), 40 + r() * 60, seed + k);
}
function peaksLayer(cv, L, base, peaks, cols0, opt = {}) {
  const cols = opt.fog ? cols0.map(c => mixc(c, L.fogc, opt.fog)) : cols0;
  const sunLeft = L.sunX < .5, H = new Float32Array(cv.w), own = new Int16Array(cv.w);
  for (let x = 0; x < cv.w; x++) {
    let best = base + 40, bi = -1;
    peaks.forEach(([px, ph, pw], i) => { const j = (smooth(x / 3, i + 5) - .5) * opt.jag; const y = base - ph + Math.abs(x - px) * (ph / pw) + j; if (y < best) { best = y; bi = i; } });
    H[x] = Math.min(best, base + (smooth(x / 14, 77) - .5) * 4); own[x] = bi;
  }
  for (let x = 0; x < cv.w; x++) {
    for (let y = Math.floor(H[x]); y < (opt.to ?? cv.h); y++) {
      const ox = Math.max(0, Math.min(cv.w - 1, Math.round(x + (y - H[x]) * .55 * (sunLeft ? 1 : -1) + (smooth(y / 3, 21) - .5) * 5)));
      const p = H[ox] <= y ? peaks[own[ox]] : peaks[own[x]];
      let lit;
      if (p) { const top = base - p[1], bx = p[0] + (y - top) * (opt.skew ?? .35) * (sunLeft ? -1 : 1) + (smooth(y / 4, own[x] + 9) - .5) * 6; const side = x < bx; lit = sunLeft ? side : !side; const near = Math.abs(x - bx); if (near < 2.5 && bay(x, y) < .5) lit = !lit; }
      else lit = (smooth(x / 9, 3) > .5);
      let c = lit ? cols[0] : cols[1];
      if (y - H[x] < 1) c = lit ? mixc(cols[0], L.rim, .55) : mixc(cols[1], L.rim, .2);
      if (L.W.snow && p && y - (base - p[1]) < p[1] * .35 + (hash(x, 3) - .5) * 4) c = lit ? [240, 244, 252] : [196, 206, 226];
      if (opt.mist && y > (opt.to ?? cv.h) - 10) { const t = (y - ((opt.to ?? cv.h) - 10)) / 10; if (t > bay(x, y)) c = mixc(c, L.fogc, .35); }
      put(cv, x, y, c);
    }
  }
  return H;
}
function drawWater(cv, L, y0, y1) {
  for (let y = y0; y < y1; y++) for (let x = 0; x < cv.w; x++) {
    const my = 2 * y0 - y - 4, src = get(cv, x + (smooth(y * .8, 4) - .5) * 3, Math.max(0, my));
    let c = mixc(src, L.water, .35);
    if (((x + y * 7) % 23) < 6 && (y % 2) === 0) c = mixc(c, [255, 255, 255], .18);
    put(cv, x, y, c);
  }
  const sx = L.sunX * cv.w;
  if (!L.W.hideSun || L.W.fog) for (let y = y0 + 1; y < y1; y += 2) { const w = 4 + (y - y0) * .9 + (hash(y, 2) * 6); for (let x = sx - w; x < sx + w; x++) if (hash(x, y, 3) > .35) put(cv, x, y, mixc(L.sun, L.glow, .3)); }
}
function treeRound(cv, L, x, y, s, cols, seed) {
  const blobs = [[0, -s * .9, s * .62], [-s * .45, -s * .6, s * .5], [s * .45, -s * .62, s * .48], [0, -s * 1.35, s * .45]];
  const sunDir = L.sunX < .5 ? -1 : 1;
  for (let yy = -s * 1.9; yy <= 0; yy++) for (let xx = -s; xx <= s; xx++) {
    let inn = false, lit = false;
    for (const [bx, by, br] of blobs) { const q = br * (1 + (hash(x + xx, y + yy, seed) - .5) * .25); if ((xx - bx) ** 2 + (yy - by) ** 2 <= q * q) { inn = true; if ((xx - bx - sunDir * br * .35) ** 2 + (yy - by + br * .4) ** 2 <= (q * .55) ** 2) lit = true; } }
    if (!inn) continue;
    let c = lit ? cols[0] : cols[1];
    if (!lit && yy > -s * .5 && bay(x + xx, y + yy) < .6) c = cols[2];
    if (L.W.snow && lit) c = mixc([238, 242, 250], c, .25);
    put(cv, x + xx, y + yy, c);
  }
  for (let t = 0; t < s * .35; t++) put(cv, x, y + t, cols[2]);
}
function treePine(cv, L, x, y, s, cols) {
  const sunDir = L.sunX < .5 ? -1 : 1;
  for (let yy = 0; yy < s * 2.2; yy++) {
    const tier = (yy % (s * .55)) / (s * .55), w = (yy / (s * 2.2)) * s * .75 * (.55 + tier * .6);
    for (let xx = -w; xx <= w; xx++) { let c = (xx * sunDir < -w * .2) ? cols[0] : cols[1]; if (tier > .8 && bay(x + xx, y + yy) < .5) c = cols[2]; if (L.W.snow && tier < .25) c = [232, 238, 248]; put(cv, x + xx, y - s * 2.2 + yy, c); }
  }
  for (let t = 0; t < s * .3; t++) put(cv, x, y + t, cols[2]);
}
function treeline(cv, L, y, x0, x1, seed, scale, fade) {
  const r = rng(seed), cols = L.tree.map(c => fade ? mixc(c, L.fogc, fade) : c), xs = [];
  for (let x = x0; x < x1; x += 7 + r() * 8) xs.push(x);
  xs.forEach((x, i) => { const s = (8 + r() * 6) * scale, yy = y + (r() - .5) * 4; if (r() < .45) treePine(cv, L, x, yy, s * .9, cols); else treeRound(cv, L, x, yy, s, cols, seed + i); });
}
function meadow(cv, L, y0) {
  for (let y = y0; y < cv.h; y++) {
    const t = (y - y0) / (cv.h - y0), sy = 1 + t * 3;
    for (let x = 0; x < cv.w; x++) {
      const n = noise2(x / (40 * sy), y / (10 * sy), 31) * .7 + noise2(x / 9, y / 5, 32) * .3;
      const v = n + t * .35 + (bay(x, y) - .5) * .12;
      let c = v < .5 ? L.land[0] : v < .78 ? L.land[1] : L.land[2];
      if (L.W.snow) c = mixc(c, L.phase === 'night' ? [150, 170, 204] : [234, 238, 246], .75 - t * .2);
      put(cv, x, y, c);
    }
  }
  for (let k = 0; k < cv.w * 1.6; k++) {
    const x = hash(k, 1, 41) * cv.w, y = y0 + 3 + hash(k, 2, 41) ** .7 * (cv.h - y0), big = (y - y0) / (cv.h - y0);
    const h = 1 + big * 4, c = L.W.snow ? [210, 218, 232] : mixc(get(cv, x, y), L.rim, .3), dk = mixc(get(cv, x, y), [0, 0, 0], .25);
    for (let t = 0; t < h; t++) put(cv, x, y - t, t === 0 ? dk : c);
    if (big > .4 && hash(k, 3) > .5) for (let t = 0; t < h - 1; t++) put(cv, x + 1 + t * .5, y - t - 1, c);
    if (!L.W.snow && L.phase !== 'night' && hash(k, 4) > .95) put(cv, x, y - h, [[255, 255, 255], [255, 210, 220], [255, 230, 120]][k % 3]);
  }
}

const TW = 32, TH = 16;
export const GROUNDS = {
  grass: { c: ['#a2cc70', '#8ab862', '#729c54'] },
  dirt: { c: ['#c8a878', '#b49068', '#9a7a58'] },
  gravel: { c: ['#c6c0b4', '#aaa498', '#8c8680'] },
  flag: { c: ['#b8b2a6', '#a09a8e', '#7c766e'] },
  fur: { c: ['#b08454', '#8e6440', '#6e4a30'] },
};
function yardGround(cv, L, iso, N, gkey) {
  const G = GROUNDS[gkey].c.map(c => {
    let r = mixc(hex(c), L.amb, L.ambK * .7);
    if (L.W.grey) { const g = r[0] * .3 + r[1] * .55 + r[2] * .15; r = mixc(r, [g, g, g], L.W.grey * .5); }
    if (L.W.dark) r = mixc(r, [30, 34, 46], L.W.dark);
    if (L.phase !== 'day') r = mixc(r, L.land[0], L.phase === 'night' ? .7 : .45);
    if (L.W.snow) r = mixc(r, L.phase === 'night' ? [160, 178, 210] : [236, 240, 248], .82);
    return r;
  });
  const [tx, ty] = iso(0, 0);
  for (let gy = 0; gy < N; gy++) for (let gx = 0; gx < N; gx++) {
    const [x0, y0] = iso(gx, gy);
    for (let yy = 0; yy < TH; yy++) {
      const half = yy < TH / 2 ? yy * 2 : (TH - yy) * 2;
      for (let xx = -half; xx < half; xx++) {
        const X = x0 + xx, Y = y0 + yy;
        let c = G[1];
        if (gkey === 'grass') { const h = hash(X, Y, 5), n = noise2(X / 14, Y / 7, 9); if (n > .62 && bay(X, Y) < .6) c = G[0]; else if (n < .3 && bay(X, Y) < .5) c = G[2]; if (h > .97) c = G[0]; else if (h < .02) c = G[2]; }
        if (gkey === 'dirt') { if (hash(X >> 1, Y, 6) > .93) c = G[2]; else if (hash(X, Y, 7) > .95) c = G[0]; }
        if (gkey === 'gravel') { const h = hash(X, Y, 8); c = h > .7 ? G[0] : h < .3 ? G[2] : G[1]; }
        if (gkey === 'flag') { const u = (X - tx) / TW + (Y - ty) / TH, v = (Y - ty) / TH - (X - tx) / TW; const fu = ((u * 2) % 1 + 1) % 1, fv = ((v * 2 + (Math.floor(u * 2) % 2) * .5) % 1 + 1) % 1; c = fu < .07 || fv < .07 ? G[2] : hash(Math.floor(u * 2), Math.floor(v * 2), 4) > .5 ? G[0] : G[1]; }
        if (gkey === 'fur') { const n = noise2(X / 10, Y / 6, 21), st = (X + Y * 2 + Math.floor(hash(X >> 2, Y >> 1, 22) * 3)) % 6; c = st === 0 ? G[2] : st === 3 && n > .45 ? G[0] : G[1]; if (n < .28) c = mixc(c, G[2], .35); }
        if (L.W.snow && noise2(X / 9, Y / 5, 12) > .6 && bay(X, Y) < .5) c = mixc(c, [255, 255, 255], .4);
        if (L.W.rain && noise2(X / 16, Y / 8, 11) > .74 && hash(X >> 1, Y, 13) > .3) c = mixc(c, mixc(L.horizon, [200, 210, 226], .3), .55);
        put(cv, X, Y, c);
      }
    }
  }
}
const FENCES = {
  stone: { h: 18, cap: 'tile' },
  brush: { h: 16, cap: 'none' },
  earth: { h: 17, cap: 'tile' },
  bamboo: { h: 20, cap: 'none' },
  rail: { h: 15, cap: 'none' },
};
function fenceFace(L, kind, u, v, H, side) {
  if (kind === 'stone' || kind === 'earth') {
    if (kind === 'earth') {
      let c = [184, 150, 112];
      const band = Math.floor(v / 5);
      if (v % 5 === 0) c = [150, 120, 92];
      const sx = u + band * 4, cell = Math.floor(sx / 6);
      if (band % 2 === 1 && (sx % 6) < 4 && (v % 5) > 1) c = hash(cell, band, 2) > .5 ? [140, 134, 124] : [168, 160, 148];
      return c;
    }
    const cu = Math.floor(u / 7), cv_ = Math.floor(v / 5);
    let d1 = 1e9, d2 = 1e9, id = 0;
    for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) {
      const gu = cu + a, gv = cv_ + b, px = gu * 7 + 1 + hash(gu, gv, side + 3) * 5, py = gv * 5 + 1 + hash(gu, gv, side + 4) * 3;
      const d = Math.hypot((u - px) * .8, v - py);
      if (d < d1) { d2 = d1; d1 = d; id = gu * 97 + gv; } else if (d < d2) d2 = d;
    }
    if (d2 - d1 < 1) return [74, 70, 64];
    const h = hash(id, 1, 7);
    let c = h < .33 ? [150, 144, 132] : h < .66 ? [128, 122, 112] : [170, 162, 146];
    if (d2 - d1 < 2.1) c = mixc(c, [90, 86, 80], .5);
    else if (d1 < 1.6) c = mixc(c, [232, 226, 210], .3);
    return c;
  }
  if (kind === 'brush') { const s = u % 3; let c = s === 0 ? [118, 92, 60] : s === 1 ? [158, 128, 84] : [140, 110, 72]; if (v === 4 || v === 11) c = [96, 74, 50]; if (v > H - 3 && hash(u, v, 2) > .5) return null; return c; }
  if (kind === 'rail') { if (u % 12 < 2) return u % 12 === 0 ? [96, 66, 40] : [128, 90, 56]; if (v === 4 || v === 5 || v === 11 || v === 12) return v % 2 ? [150, 108, 66] : [112, 78, 48]; return null; }
  if (kind === 'bamboo') { const s = u % 4; let c = s === 0 ? [74, 96, 52] : s === 3 ? [116, 150, 78] : [96, 128, 64]; if (v % 7 === 0) c = mixc(c, [210, 220, 160], .4); if (v === 6 || v === 14) c = [110, 80, 52]; return c; }
  return [128, 128, 128];
}
function drawFence(cv, L, iso, N, kind, hasGate = true) {
  const F = FENCES[kind], H = F.h, gate = !hasGate ? null : [iso(N / 2 - 1.1, 0)[0] - 1, iso(N / 2 + 1.1, 0)[0] + 1];
  const light = c => { let r = mixc(c, L.amb, L.ambK * .6); if (L.phase === 'night') r = mixc(r, [24, 40, 72], .55); if (L.phase === 'dusk') r = mixc(r, [90, 50, 70], .2); if (L.W.grey) { const g = r[0] * .3 + r[1] * .55 + r[2] * .15; r = mixc(r, [g, g, g], L.W.grey * .4); } if (L.W.dark) r = mixc(r, [26, 30, 42], L.W.dark); return r; };
  const edge = (ax, ay, bx, by, side) => {
    const steps = Math.round(Math.abs(bx - ax));
    for (let s = 0; s <= steps; s++) {
      const t = s / steps, x = Math.round(ax + (bx - ax) * t), yb = Math.round(ay + (by - ay) * t);
      if (side === 1 && gate && x >= gate[0] && x <= gate[1]) continue;
      for (let v = 0; v < H; v++) {
        let c = fenceFace(L, kind, s, H - 1 - v, H, side); if (!c) continue;
        if (side === 1) c = mixc(c, [18, 20, 30], .2);
        if (v < 2) c = mixc(c, [20, 22, 30], .3);
        put(cv, x, yb - v, light(c));
      }
      if (F.cap === 'tile') {
        const top = yb - H;
        for (let v = 0; v < 6; v++) {
          let c = v === 5 ? [104, 112, 128] : v === 0 ? [40, 44, 54] : (s % 4 < 2 ? [70, 76, 90] : [56, 62, 74]);
          if (v === 4) c = [84, 92, 108];
          if (L.W.snow && v >= 3) c = v === 5 ? [252, 253, 255] : [228, 234, 246];
          put(cv, x, top - v + 1, light(c));
        }
        if (s % 4 === 0) put(cv, x, top + 2, light([36, 40, 50]));
      } else if (L.W.snow) put(cv, x, yb - H, [240, 244, 252]);
    }
  };
  const [tx, ty] = iso(0, 0), [lx, ly] = iso(0, N), [rx, ry] = iso(N, 0);
  edge(lx, ly, tx, ty, 0); edge(tx, ty, rx, ry, 1);
  const post = (x, y) => { for (let v = 0; v < H + 9; v++) for (let d = -2; d <= 2; d++) put(cv, x + d, y - v, light(d === -2 ? [70, 66, 60] : d === 2 ? [96, 90, 82] : [122, 116, 106])); for (let d = -4; d <= 4; d++) { put(cv, x + d, y - H - 9, light([52, 58, 70])); put(cv, x + d, y - H - 10, light([88, 96, 112])); } };
  if (F.cap === 'tile') post(tx, ty);
}
function drawGate(cv, L, iso, N) {
  const light = c => { let r = mixc(c, L.amb, L.ambK * .6); if (L.phase === 'night') r = mixc(r, [24, 40, 72], .55); if (L.phase === 'dusk') r = mixc(r, [90, 50, 70], .2); if (L.W.grey) { const g = r[0] * .3 + r[1] * .55 + r[2] * .15; r = mixc(r, [g, g, g], L.W.grey * .4); } if (L.W.dark) r = mixc(r, [26, 30, 42], L.W.dark); return r; };
  const m = N / 2, [ax, ay] = iso(m - 1.1, 0), [bx, by] = iso(m + 1.1, 0), H = 30;
  const along = (t) => [ax + (bx - ax) * t, ay + (by - ay) * t];
  const steps = Math.round(Math.abs(bx - ax));
  for (const t of [0, 1]) { const [x, y] = along(t); for (let v = 0; v < H; v++) for (let d = -1; d <= 1; d++) put(cv, Math.round(x) + d, Math.round(y) - v, light(d === -1 ? [70, 40, 28] : d === 1 ? [128, 74, 48] : [104, 58, 38])); }
  for (let s = 0; s <= steps; s++) { const t = s / steps, [x, y] = along(t), X = Math.round(x), Y = Math.round(y);
    for (let v = H - 6; v < H - 3; v++) put(cv, X, Y - v, light(v === H - 4 ? [150, 92, 58] : [100, 56, 36]));
    if (t > .06 && t < .94) for (let v = 1; v < H - 7; v++) { const leaf = t < .5 ? t / .5 : (1 - t) / .5; if (leaf < .08) continue; let c = (s % 5 === 0) ? [92, 52, 32] : [136, 84, 52]; if (v % 9 === 0) c = [96, 56, 34]; if (Math.abs(t - .5) < .02) c = [60, 34, 22]; put(cv, X, Y - v, light(c)); }
    for (let v = 0; v < 2; v++) put(cv, X, Y - (H - 7) - v, light([196, 64, 48]));
  }
  const ov = 4, [rx0, ry0] = along(-.18), [rx1, ry1] = along(1.18), rs = Math.round(Math.abs(rx1 - rx0));
  for (let s = 0; s <= rs; s++) { const t = s / rs, X = Math.round(rx0 + (rx1 - rx0) * t), Y = Math.round(ry0 + (ry1 - ry0) * t) - H;
    for (let v = 0; v < 9; v++) { let c = v === 8 ? [40, 44, 54] : v === 0 ? [112, 120, 136] : (s % 4 < 2 ? [70, 76, 90] : [56, 62, 74]); if (v === 1) c = [92, 100, 116]; if (L.W.snow && v >= 5) c = v === 8 ? [252, 253, 255] : [228, 234, 246]; put(cv, X + (v > 6 ? 0 : 0), Y - v + 2, light(c)); }
    if (s < ov || s > rs - ov) put(cv, X, Y + 3, light([40, 44, 54]));
  }
  const [mx, my] = along(.5); for (let d = -2; d <= 2; d++) for (let v = 0; v < 3; v++) put(cv, Math.round(mx) + d, Math.round(my) - H - 9 - v, light(v === 2 ? [112, 120, 136] : [60, 66, 80]));
}

function sand(cv, L, y0) {
  const S = [[232, 176, 120], [214, 154, 100], [190, 132, 86], [164, 112, 74]].map(c => { let r = mixc(c, L.amb, L.ambK * .6); if (L.phase === 'night') r = mixc(r, [30, 40, 70], .6); if (L.phase === 'dusk') r = mixc(r, [180, 90, 90], .25); return r; });
  for (let y = y0; y < cv.h; y++) for (let x = 0; x < cv.w; x++) { const dune = Math.sin(x / 60 + y / 18) * .5 + Math.sin(x / 23 - y / 9) * .3 + noise2(x / 50, y / 20, 61), d = (y - y0) / (cv.h - y0); let i = dune > .9 ? 0 : dune > .3 ? 1 : dune > -.2 ? 2 : 3; if (bay(x, y) > .5 + d * .4 && i > 0 && hash(x, y, 62) > .7) i--; let c = S[i]; if (d < .15) c = mixc(c, L.horizon, (.15 - d) * 4); put(cv, x, y, c); }
}
function drawBeast(cv, L, iso, N) {
  const lt = c => { let r = mixc(c, L.amb, L.ambK * .6); if (L.phase === 'night') r = mixc(r, [24, 40, 72], .55); if (L.phase === 'dusk') r = mixc(r, [110, 60, 70], .22); return r; };
  const [tx, ty] = iso(0, 0), [bx, by] = iso(N, N), W = cv.w, H = cv.h, cx = tx, cy = (ty + by) / 2, S = N / 16;
  const OL = [62, 36, 26], SKIN = [[218, 156, 108], [204, 140, 96], [186, 124, 84], [166, 108, 72], [144, 92, 62], [120, 76, 52], [96, 60, 42]];
  const DIRT = [[206, 146, 98], [192, 132, 88], [176, 118, 78], [156, 104, 68]], GRASS = [[178, 182, 90], [146, 156, 70], [110, 124, 56]];
  const RT = [[230, 178, 122], [212, 158, 106], [194, 140, 92], [168, 118, 78]], RF = [[164, 108, 70], [138, 88, 58], [112, 70, 48]];
  const M = new Uint8Array(W * H), LEG = new Int8Array(W * H).fill(-1);
  const at = (x, y) => x >= 0 && y >= 0 && x < W && y < H;
  const fill = (x, y) => { x = Math.round(x); y = Math.round(y); if (at(x, y)) M[y * W + x] = 1; };
  const bx0 = cx - 8 * S, by0 = cy + 74 * S, brx = 463 * S, bup = 250 * S, bdn = 246 * S;
  for (let y = Math.round(by0 - bup); y <= by0 + bdn; y++) for (let x = Math.round(bx0 - brx); x <= bx0 + brx; x++) { const dy = (y - by0) / (y < by0 ? bup : bdn), dx = (x - bx0) / brx; if (dx * dx + dy * dy <= 1) fill(x, y); }
  const tube = (pts, r0, r1, set) => { const seg = pts.length - 1; for (let f = 0; f <= 1.0001; f += .002) { const g = Math.min(1, f), k = Math.min(seg - 1, Math.floor(g * seg)), u = g * seg - k, x0 = pts[k][0] + (pts[k + 1][0] - pts[k][0]) * u, y0 = pts[k][1] + (pts[k + 1][1] - pts[k][1]) * u, r = r0 + (r1 - r0) * Math.pow(g, .85); for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r) set(x0 + x, y0 + y); } };
  const P = (a, b) => [cx + a * S, cy + b * S];
  tube([P(-380, 120), P(-450, 200), P(-505, 300), P(-522, 395), P(-506, 452)], 66 * S, 9 * S, fill);
  const NECK = [P(330, 50), P(420, -20), P(482, -100), P(516, -160)];
  tube(NECK, 104 * S, 46 * S, fill);
  const [hx, hy] = P(550, -176);
  for (let y = -30 * S; y <= 26 * S; y++) for (let x = -40 * S; x <= 56 * S; x++) { const q = (x / (x < 0 ? 40 * S : 56 * S)) ** 2 + (y / (y < 0 ? 30 * S : 26 * S)) ** 2; if (q <= 1) fill(hx + x, hy + y); }
  const BOT = new Float32Array(W).fill(-1); for (let x = 0; x < W; x++) for (let y = H - 1; y >= 0; y--) if (M[y * W + x]) { BOT[x] = y; break; }
  const R = 14, BL = new Float32Array(W * H), tmp = new Float32Array(W * H);
  for (let y = 0; y < H; y++) { let s2 = 0; for (let x = -R; x < W + R; x++) { if (x + R < W && x + R >= 0) s2 += M[y * W + x + R]; if (x - R - 1 >= 0 && x - R - 1 < W) s2 -= M[y * W + x - R - 1]; if (x >= 0 && x < W) tmp[y * W + x] = s2 / (2 * R + 1); } }
  for (let x = 0; x < W; x++) { let s2 = 0; for (let y = -R; y < H + R; y++) { if (y + R < H && y + R >= 0) s2 += tmp[(y + R) * W + x]; if (y - R - 1 >= 0 && y - R - 1 < H) s2 -= tmp[(y - R - 1) * W + x]; if (y >= 0 && y < H) BL[y * W + x] = s2 / (2 * R + 1); } }
  const skin = (x, y, k) => { const f = Math.max(0, Math.min(1, k)) * 6 + (bay(x, y) - .5) * .95 + (noise2(x / 11, y / 11, 71) - .5) * .5; let c = SKIN[Math.max(0, Math.min(6, Math.round(f)))]; if (hash(x, y, 72) > .988) c = mixc(c, [240, 204, 160], .45); return c; };
  const shadeAt = (x, y) => { const i = y * W + x, gx = (BL[i + 1] - BL[i - 1]) * .5, gy = (BL[i + W] - BL[i - W]) * .5, gl = Math.hypot(gx, gy) || 1, e = 1 - BL[i], face = (gx * .55 + gy * .83) / gl; return .34 - face * e * .95 + e * .1 + Math.max(0, (y - by0) / (bdn + 40)) * .5; };
  const leg = (rx, r, near) => { const x0 = cx + rx * S, top = BOT[Math.round(x0)] - (near ? 96 : 80) * S; for (let y = Math.round(top); y < H; y++) { const f = Math.min(1, (y - top) / (H - top)), sway = Math.sin(f * 2.6) * 3 * S; const rr = y < top + r ? r * Math.sqrt(Math.max(0, 1 - ((top + r - y) / r) ** 2)) : r; for (let x = -rr; x <= rr; x++) { const X = Math.round(x0 + x + sway); if (at(X, y)) LEG[y * W + X] = near ? 1 : 0; } }
    return [x0, top]; };
  const far = [leg(-330, 32 * S, false), leg(170, 32 * S, false)];
  const pix = (x, y) => put(cv, x, y, lt(skin(x, y, .3)));
  for (let y = 1; y < H - 1; y++) for (let x = 1; x < W - 1; x++) { const i = y * W + x; if (LEG[i] !== 0 || M[i]) continue; const ed = LEG[i - 1] !== 0 || LEG[i + 1] !== 0 || LEG[i - W] !== 0; const u = ((x - far[0][0]) ** 2 < (x - far[1][0]) ** 2 ? x - far[0][0] : x - far[1][0]) / (32 * S); put(cv, x, y, lt(ed ? OL : skin(x, y, .5 + .3 * u))); }
  const bkx = cx - 34 * S, bky = cy + 38 * S, brx2 = 392 * S, bup2 = 280 * S, bdn2 = 156 * S;
  const backR = (x, y) => { const dx = (x - bkx) / brx2, dy = (y - bky) / (y < bky ? bup2 : bdn2); return Math.hypot(dx, dy) + (noise2(x / 18, y / 9, 41) - .5) * .09; };
  for (let y = 1; y < H - 1; y++) for (let x = 1; x < W - 1; x++) { const i = y * W + x; if (!M[i]) continue;
    if (!M[i - 1] || !M[i + 1] || !M[i - W] || !M[i + W]) { put(cv, x, y, lt(OL)); continue; }
    const r = backR(x, y), wy = Math.min(1, Math.max(0, (y - bky) / 70)), k = shadeAt(x, y) + wy * Math.max(0, r - .72) * .7 + .12 * ((x - cx) / brx) + .1 * ((y - cy) / bdn2);
    if (r < 1 - (bay(x, y) - .5) * .05) { const n = noise2(x / 26, y / 13, 83); let c = DIRT[n > .66 ? 0 : n < .3 ? 2 : 1]; if (hash(x >> 1, y, 85) > .955) c = DIRT[3]; if (hash(x, y, 86) > .985) c = DIRT[0]; c = mixc(c, SKIN[5], Math.max(0, k - .36) * 1.9); c = mixc(c, [232, 184, 132], Math.max(0, .26 - k) * 1.6); put(cv, x, y, lt(c)); }
    else { const t = Math.min(1, Math.max(0, (r - 1) / .45)); put(cv, x, y, lt(skin(x, y, k + wy * t * .34))); } }
  const nearL = [leg(-200, 40 * S, true), leg(300, 40 * S, true)];
  for (let y = 1; y < H - 1; y++) for (let x = 1; x < W - 1; x++) { const i = y * W + x; if (LEG[i] !== 1) continue; const ed = LEG[i - 1] !== 1 || LEG[i + 1] !== 1 || LEG[i - W] !== 1; const lx = Math.abs(x - nearL[0][0]) < Math.abs(x - nearL[1][0]) ? nearL[0][0] : nearL[1][0], u = (x - lx) / (40 * S); put(cv, x, y, lt(ed ? OL : skin(x, y, .3 + .34 * u + (u < -.45 && u > -.72 ? -.1 : 0)))); }
  for (let k = 0; k < 9; k++) { const f = .12 + k * .1, seg = NECK.length - 1, j = Math.min(seg - 1, Math.floor(f * seg)), u = f * seg - j, x0 = NECK[j][0] + (NECK[j + 1][0] - NECK[j][0]) * u, y0 = NECK[j][1] + (NECK[j + 1][1] - NECK[j][1]) * u, r = (104 - 58 * Math.pow(f, .85)) * S, w = (6 - k * .3) * S, h = (5 - k * .2) * S, px = x0 - r * .62, py = y0 - r * .76;
    for (let yy = -h; yy <= h; yy++) for (let xx = -w; xx <= w; xx++) { const q = (xx / w) ** 2 + (yy / h) ** 2; if (q > 1) continue; put(cv, px + xx, py + yy, lt(q > .7 ? [150, 110, 82] : yy < 0 ? [248, 236, 214] : [222, 206, 180])); } }
  for (let a = 0; a < 5; a++) for (let b = 0; b < 4; b++) put(cv, hx + 26 * S + a, hy - 9 * S + b, lt(b === 0 || a === 0 || a === 4 ? OL : b === 1 && a === 1 ? [255, 240, 200] : [40, 26, 20]));
  for (let x = 30; x <= 52; x++) put(cv, hx + x * S, hy + (11 + (x - 30) * .15) * S, lt([110, 66, 46]));
  const diamond = (x, y, m) => Math.abs(x - cx) / (N * TW / 2 + m) + Math.abs(y - cy) / (N * TH / 2 + m / 2) <= 1;
  const SL = [], rnd = rng(301);
  for (const [rr, gap] of [[.8, 34], [.91, 22], [1.01, 26], [1.1, 50]]) { const circ = Math.PI * (brx2 + bdn2) * rr; let a = rnd() * .3; while (a < Math.PI * 2) { const w = (22 + rnd() * 20) * S, sx = bkx + Math.cos(a) * brx2 * rr, sy = bky + Math.sin(a) * (Math.sin(a) < 0 ? bup2 * .62 : bdn2) * rr; a += (w * 2 + gap * S) / circ * Math.PI * 2;
      if (rnd() < .3 || diamond(sx, sy, 26) || !at(Math.round(sx), Math.round(sy)) || !M[Math.round(sy) * W + Math.round(sx)]) continue; if (rr > 1 && Math.sin(a) < .1) continue; SL.push({ sx, sy, w, h: w * (.34 + rnd() * .1), d: (11 + rnd() * 5) * S, grass: rnd() < .45, box: false }); } }
  for (let k = 0; k < 9; k++) { const a = rnd() * Math.PI * 2, rr = .8 + rnd() * .3, sx = bkx + Math.cos(a) * brx2 * rr, sy = bky + Math.sin(a) * (Math.sin(a) < 0 ? bup2 * .6 : bdn2) * rr, w = (11 + rnd() * 6) * S; if (diamond(sx, sy, 26) || !at(Math.round(sx), Math.round(sy)) || !M[Math.round(sy) * W + Math.round(sx)]) continue; SL.push({ sx, sy, w, h: w * .55, d: w * .8, grass: rnd() < .5, box: true }); }
  SL.sort((p, q) => p.sy - q.sy);
  for (const s2 of SL) { const { sx, sy, w, h, d } = s2, inS = (x, y) => { const q = Math.pow(Math.abs(x) / w, 2.6) + Math.pow(Math.abs(y) / h, 2.6); return q <= 1; };
    for (let y = Math.floor(-h - 1); y <= h + d + 1; y++) for (let x = Math.floor(-w - 1); x <= w + 1; x++) { const top = inS(x, y), fr = !top && (inS(x, y - d) || (Math.abs(x) <= w * .98 && y > 0 && y <= d && inS(x, 0))); if (!top && !fr) continue;
      const X = Math.round(sx + x), Y = Math.round(sy + y), nb = [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => { const xx = x + a, yy = y + b; return !(inS(xx, yy) || inS(xx, yy - d) || (Math.abs(xx) <= w * .98 && yy > 0 && yy <= d && inS(xx, 0))); });
      let c; if (nb) c = OL; else if (top) { const e = Math.pow(Math.abs(x) / w, 2.6) + Math.pow(Math.abs(y) / h, 2.6); c = e > .72 && (x < 0 || y < 0) ? RT[0] : e > .72 ? RT[2] : RT[1]; if (hash(X >> 2, Y >> 1, 301) > .9) c = RT[3]; if (s2.grass && y < -h * .45 && noise2(X / 4, Y / 3, 302) > .5) c = GRASS[hash(X, Y, 303) > .5 ? 0 : 1]; }
      else { const v = (y - (Math.sqrt(Math.max(0, 1 - Math.pow(Math.abs(x) / w, 2.6))) * h)) / d; c = RF[v < .34 ? 0 : v < .7 ? 1 : 2]; if ((Math.round(sx + x) + Math.round(sy)) % 17 === 0) c = RF[2]; }
      put(cv, X, Y, lt(c)); } }
  const tuft = (x0, y0) => { for (let b = 0; b < 5; b++) { const x = x0 + b * 2 - 4, hgt = 3 + Math.round(hash(x0 + b, y0, 311) * 4); for (let k = 0; k < hgt; k++) put(cv, x + (k > 2 && b % 2 ? 1 : 0), y0 - k, lt(k === hgt - 1 ? GRASS[0] : GRASS[k < 2 ? 2 : 1])); } };
  for (let k = 0; k < 70; k++) { const a = rnd() * Math.PI * 2, rr = .78 + rnd() * .3, x = Math.round(bkx + Math.cos(a) * brx2 * rr), y = Math.round(bky + Math.sin(a) * (Math.sin(a) < 0 ? bup2 * .66 : bdn2) * rr); if (diamond(x, y, 10) || !at(x, y) || !M[y * W + x] || !M[(y - 8) * W + x]) continue; tuft(x, y); }
}

export function sceneTint(phase, weather, glow = false) {
  const L = lookFor(phase, weather);
  return c => { if (glow && c[0] > 235 && c[1] > 140 && c[2] < 100 && c[1] > c[2]) return c; let r = mixc(c, L.amb, L.ambK * .6); if (L.phase === 'night') r = mixc(r, [24, 40, 72], .55); if (L.phase === 'dusk') r = mixc(r, [110, 60, 70], .22); if (L.W.grey) { const g = r[0] * .3 + r[1] * .55 + r[2] * .15; r = mixc(r, [g, g, g], L.W.grey * .35); } if (L.W.dark) r = mixc(r, [26, 30, 42], L.W.dark); return r; };
}

export function sceneLights(d, W, H, pts, phase, weather, extra = [], gain = 1) {
  const k = phase === 'night' ? 1 : phase === 'dusk' ? .55 : phase === 'dawn' ? .3 : 0, L = lookFor(phase, weather), wk = k * (L.W.dark ? .8 : 1) * gain;
  if (!wk || (!pts.length && !extra.length)) return;
  const cells = new Map(); for (const [x, y] of pts) { const key = (x >> 3) + ',' + (y >> 3); const c = cells.get(key); if (c) { c[0] += x; c[1] += y; c[2]++; } else cells.set(key, [x, y, 1]); }
  const src = []; for (const [sx, sy, n] of cells.values()) { if (n < 4) continue; const x = sx / n, y = sy / n; if (!src.some(s => Math.hypot(s[0] - x, s[1] - y) < 14)) src.push([x, y]); }
  const I = new Float32Array(W * H), all = [...src.map(([x, y]) => [x, y, 95 * Math.sqrt(Math.max(gain, .3)), 1]), ...extra];
  for (const [x0, y0, R, st] of all) { const R2 = R * R; for (let y = Math.max(0, Math.round(y0 - R * .6)); y < Math.min(H, y0 + R * .6); y++) for (let x = Math.max(0, Math.round(x0 - R)); x < Math.min(W, x0 + R); x++) { const dx = x - x0, dy = (y - y0) * 1.8, q = (dx * dx + dy * dy) / R2; if (q >= 1) continue; const i = y * W + x; I[i] = Math.min(1, I[i] + (1 - q) * (1 - q) * st); } }
  for (let i = 0; i < W * H; i++) { const v = I[i] * wk; if (v < .02) continue; const t = Math.min(1, v + (bay(i % W, (i / W) | 0) - .5) * .12), j = i * 4; for (let c = 0; c < 3; c++) d[j + c] = Math.min(255, d[j + c] * (1 + [.75, .45, .12][c] * t) + [46, 20, 0][c] * t); }
}

const LANDS = {
  frontier: { tint: [214, 170, 110], k: .45, far: [[96, 22, 90], [210, 16, 70], [340, 26, 100]], mid: [[40, 12, 80], [250, 16, 90], [400, 10, 70]], water: false, sand: true, trees: .3 },
  north: { tint: [196, 214, 236], k: .35, far: [[30, 40, 70], [96, 72, 78], [128, 54, 44], [196, 48, 70], [262, 62, 60], [318, 82, 86], [356, 58, 50], [410, 44, 70]], mid: [[40, 34, 60], [150, 26, 54], [250, 40, 70], [400, 30, 56]], snow: true, jag: 9 },
  sea: { tint: [130, 186, 220], k: .25, far: [], mid: [], wide: true, trees: 0, sea: true },
  east: { tint: [150, 196, 210], k: .2, far: [[96, 30, 90], [330, 36, 100]], mid: [[40, 16, 70], [400, 14, 60]], wide: true },
  south: { tint: [190, 96, 70], k: .4, far: [[70, 30, 80], [200, 22, 110], [360, 32, 90]], mid: [[40, 20, 70], [300, 24, 70]], smoke: 220 },
  heavenward: { tint: [150, 150, 210], k: .3, far: [[60, 64, 30], [220, 80, 34], [320, 70, 30], [400, 56, 28]], mid: [[30, 30, 40], [270, 36, 44], [410, 28, 40]], tower: 140 },
  underworld: { tint: [110, 90, 130], k: .4, far: [[96, 30, 70], [330, 40, 80]], mid: [[40, 18, 60], [400, 16, 60]], water: false, roofs: true },
};
const LAND_ALIAS = { pado: 'sea', haeoreum: 'east', neoul: 'sea', nunmaru: 'north', pulbaram: 'frontier', bamul: 'frontier', bulssi: 'south', gureum: 'heavenward' };
export const landOf = t => LANDS[t] ? t : LAND_ALIAS[t] || '';
export function drawScene(phase, weather, { w = 420, h = 300, N = 8, ground = 'grass', fence = 'stone', seed = 7, gate = true, beast = false, img = null, oy: oyIn = null, bare = false, tile = false, land = '' } = {}) {
  const cv = makeCanvas(w, h), L0 = lookFor(phase, weather), hz = 150, P = LANDS[land] || null;
  const L = P ? { ...L0, far: L0.far.map(c => mixc(c, P.tint, P.k)), mid: L0.mid.map(c => mixc(c, P.tint, P.k * .8)), hill: L0.hill.map(c => mixc(c, P.tint, P.k * .5)) } : L0;
  drawSky(cv, L, hz);
  if (phase === 'night' && !L.W.cover && !L.W.fog) drawStars(cv, L, hz, rng(seed + 1));
  if (!L.W.hideSun) drawSun(cv, L, hz);
  drawClouds(cv, L, hz, seed + 2);
  const fog = L.W.fog || 0;
  const tl = pts => tile ? [-2, -1, 0, 1, 2].flatMap(k => pts.map(([x, a, b]) => [x + (w - 420) / 2 + k * 420, a, b])) : pts;
  const vx = P?.smoke ? (P.smoke + (w - 420) / 2) | 0 : 0;
  const farH = peaksLayer(cv, L, 128, tl(P?.far || [[96, 46, 70], [180, 30, 50], [330, 54, 80]]), L.far, { jag: P?.jag ?? 5, to: 160, fog: .32 + fog * .5, mist: 1 });
  if (P?.snow) { const sunL = L.sunX < .5, hi = mixc([246, 248, 252], L.sky[L.sky.length - 1], .18), lo = mixc([176, 190, 216], L.far[1], .35), lum = c0 => c0[0] * .3 + c0[1] * .55 + c0[2] * .15;
    for (let x = 0; x < w; x++) { const line = 128 - 44 + (noise2(x / 14, 0, 31) - .5) * 14, top = Math.floor(farH[x]); if (top >= line) continue;
      const streak = hash(x >> 2, 7) > .72 ? 3 + hash(x >> 2, 9) * 7 : 0, mid = (lum(L.far[0]) + lum(L.far[1])) / 2;
      for (let y = top; y < line + streak && y < 128; y++) { const edge = (y - (line - 5)) / (5 + streak); if (edge > 0 && bay(x, y) < edge) continue;
        const c0 = get(cv, x, y), l0 = lum(c0); put(cv, x, y, l0 >= mid ? hi : l0 >= mid - 14 ? mixc(hi, lo, .5) : lo, .92); } } }
  const skyKeep = P?.smoke ? cv.d.slice() : null;
  const midH = peaksLayer(cv, L, 142, tl([...(P?.mid || [[40, 26, 60], [250, 32, 64], [400, 22, 50]]), ...(P?.smoke ? [[P.smoke, 46, 72]] : [])]), L.mid, { jag: 4, to: 160, fog: .14 + fog * .45, mist: 1 });
  if (P?.smoke) { const cap = 105, rim = mixc(L.mid[1], [40, 22, 20], .35), ember = mixc([214, 96, 48], L.mid[1], .35);
    for (let x = vx - 40; x <= vx + 40; x++) if (x >= 0 && x < cv.w && midH[x] < cap) for (let y = Math.max(0, Math.floor(midH[x])); y < cap; y++) { const i = (y * cv.w + x) * 4; for (let k = 0; k < 4; k++) cv.d[i + k] = skyKeep[i + k]; }
    const span = []; for (let x = vx - 40; x <= vx + 40; x++) if (midH[x] <= cap + .5) span.push(x);
    for (const x of span) { put(cv, x, cap, rim); if (hash(x, 3) > .45) put(cv, x, cap - 1, rim, .8); if (hash(x, 8) > .5) put(cv, x, cap + 1, ember, .55); }
    for (let k = 0; k < 4; k++) { let x = span[(span.length * (k + .5) / 4) | 0] ?? vx; for (let y = cap + 2; y < cap + 14 + k * 3; y++) { x += (hash(k, y) - .5) * 1.2; if (bay(x, y) < .55 - (y - cap) * .03) put(cv, x, y, ember, .45); } }
    const smD = mixc(L.mid[1], [76, 68, 70], .4), smL = mixc(L.cloud[0], [160, 150, 146], .3), sd = L.sunX < .5 ? -1 : 1, rs = rng(seed + 77), C = [];
    for (let k = 0; k < 10; k++) { const t = k / 9, cx = vx + 2 + t * t * 26 + Math.sin(k * 1.7) * 2, cy = cap - 2 - k * 3.6, r = 2.5 + t * 7;
      C.push([cx, cy, r, t]); for (let m = 0; m < 2; m++) C.push([cx + (rs() - .5) * r * 1.4, cy + (rs() - .5) * r * .8, r * (.55 + rs() * .3), t]); }
    const inC = (x, y) => { let best = -1; for (const [cx, cy, r, t] of C) { const q = r * (1 + (hash(x >> 1, y >> 1, 91) - .5) * .18); if ((x - cx) ** 2 + ((y - cy) * 1.1) ** 2 <= q * q) best = Math.max(best, t); } return best; };
    for (let y = cap - 70; y < cap; y++) for (let x = vx - 16; x < vx + 56; x++) { const t = inC(x, y); if (t < 0) continue; if (bay(x, y) < t * .55) continue;
      const lit = inC(x - sd * 2, y - 2) < 0, rimDark = inC(x, y + 2) < 0; put(cv, x, y, lit ? smL : rimDark ? mixc(smD, [0, 0, 0], .12) : smD); } }
  if (P?.tower) { const tx = (P.tower + (w - 420) / 2) | 0, sl = L.sunX < .5, F = c0 => mixc(c0, L.fogc, .18 + fog * .45);
    const st = F(mixc(L.mid[0], [176, 168, 150], .45)), sd = F(mixc(L.mid[1], [92, 88, 92], .45)), ln = F(mixc(L.mid[1], [60, 56, 64], .55)), win = F([40, 36, 48]), glow = [255, 222, 150];
    const base = 141, H = 46;
    for (let y = base; y < base + 3; y++) for (let x = -14; x <= 14; x++) put(cv, tx + x, y, (x < 0) === sl ? st : sd);
    for (let y = base - 3; y < base; y++) for (let x = -12; x <= 12; x++) put(cv, tx + x, y, (x < 0) === sl ? st : sd);
    for (let x = -14; x <= 14; x++) put(cv, tx + x, base - 3, ln); for (let x = -12; x <= 12; x++) put(cv, tx + x, base - 4, ln, .6);
    for (let y = base - 4; y > base - 4 - H; y--) { const t = (base - 4 - y) / H, hw = 4.6 + 5.6 * Math.pow(1 - t, 1.9), row = base - 4 - y, sh = ((row / 3) | 0) % 2 ? 2 : 0;
      for (let x = -hw; x <= hw; x++) { const lit = sl ? x < hw * .25 : x > -hw * .25; let col = lit ? st : sd; if (Math.abs(Math.abs(x) - hw * .25) < .6 && bay(tx + x, y) < .5) col = lit ? sd : st; put(cv, tx + x, y, col); }
      if (row % 3 === 0) for (let x = -hw; x <= hw; x++) put(cv, tx + x, y, ln, .4); else for (let x = -hw + 1; x < hw; x++) if ((Math.round(x) + sh) % 4 === 0) put(cv, tx + x, y, ln, .3); }
    const wy = base - 4 - Math.round(H * .48); for (let y = wy; y < wy + 5; y++) for (let x = -2; x <= 2; x++) put(cv, tx + x, y, phase === 'day' ? win : mixc(win, glow, .65));
    const ty = base - 4 - H; for (const dy of [0, 3]) for (let x = -6; x <= 6; x++) { put(cv, tx + x, ty - dy, ln); put(cv, tx + x, ty - dy - 1, st, .9); }
    for (const dx of [-5, 5]) for (let y = ty - 4; y <= ty; y++) put(cv, tx + dx, y, ln); }
  if (P?.roofs) { const sl = L.sunX < .5, F = (c0, k = 0) => mixc(c0, L.fogc, .16 + k + fog * .4);
    const house = (cx, base, hw, far) => { const k = far * .12, tile = F(mixc(L.mid[1], [44, 48, 60], .6), k), tileL = F(mixc(L.mid[0], [92, 98, 114], .5), k), ridge = F(mixc(L.mid[1], [26, 28, 38], .7), k), cap = F([206, 204, 196], k), wall = F(mixc(L.mid[0], [222, 214, 196], .5), k), post = F(mixc(L.mid[1], [70, 50, 40], .6), k), stone = F(mixc(L.mid[1], [120, 116, 110], .45), k), lamp = [250, 196, 104];
      const rh = hw * .7, wh = hw * .46, ey = base - 2 - wh, e = hw + 5;
      for (let y = base - 2; y < base; y++) for (let x = -hw + 1; x <= hw - 1; x++) put(cv, cx + x, y, stone);
      for (let y = ey; y < base - 2; y++) for (let x = -hw + 3; x <= hw - 3; x++) put(cv, cx + x, y, wall);
      for (let x = -hw + 3; x <= hw - 3; x += Math.max(4, (hw / 2) | 0)) for (let y = ey; y < base - 2; y++) put(cv, cx + x, y, post);
      if (phase !== 'day' || L.W.fog) for (let x = -hw + 5; x < hw - 4; x += Math.max(4, (hw / 2) | 0)) { for (let y = ey + 2; y < base - 3; y++) put(cv, cx + x + 1, y, lamp, .75); }
      for (let x = -e; x <= e; x++) { const u = Math.abs(x) / e, bot = ey + 1 - Math.pow(u, 4) * rh * .75, top = ey - rh + Math.max(0, u - .42) * rh * 1.35;
        for (let y = Math.floor(top); y <= bot; y++) { let col = (x < 0) === sl ? tileL : tile; if (Math.abs(x) % 2 === 0 && y > top + 1 && y < bot - 1) col = mixc(col, ridge, .3); put(cv, cx + x, y, col); }
        put(cv, cx + x, Math.round(bot), ridge); if (Math.round(bot) + 1 < base) put(cv, cx + x, Math.round(bot) + 1, ridge, .35); }
      const rw = Math.round(e * .58); for (let x = -rw; x <= rw; x++) { put(cv, cx + x, ey - rh - 1, ridge); put(cv, cx + x, ey - rh, ridge); }
      for (const sx of [-rw, rw]) { put(cv, cx + sx, ey - rh - 2, cap); put(cv, cx + sx + Math.sign(sx), ey - rh - 2, cap); put(cv, cx + sx, ey - rh - 3, cap, .8); } };
    const rr = rng(seed + 61), list = []; for (let x = -6; x < w + 30; x += 50 + rr() * 30) { const far = rr() > .5 ? 1 : 0; list.push([x + rr() * 12, far ? 147 : 152, far ? 13 + rr() * 4 : 17 + rr() * 6, far]); }
    list.sort((p, q) => p[1] - q[1]).forEach(([x, b, hw, far]) => house(x | 0, b, hw | 0, far)); }
  if (P?.water !== false) drawWater(cv, L, P?.wide ? 144 : 148, 160);
  if (fog) for (let y = 120; y < 165; y++) for (let x = 0; x < w; x++) if (fog * .55 > bay(x, y)) put(cv, x, y, L.fogc, .6);
  if (!P?.sea) peaksLayer(cv, L, 158, tl([[-20, 22, 90], [70, 14, 60], [360, 18, 70], [450, 26, 90]]), L.hill, { jag: 2, to: h, skew: .6, fog: fog * .3 });
  if (P?.sea) {}
  else if (!P || (P.trees ?? 1) > .5) { treeline(cv, L, 160, -6, 120, seed + 20, .85, fog * .35); treeline(cv, L, 160, 300, w + 8, seed + 21, .85, fog * .35); }
  else treeline(cv, L, 160, -6, 40, seed + 20, .7, fog * .35);
  if (beast || P?.sand) sand(cv, L, 162); else meadow(cv, L, 162);
  if (!beast && !P?.sand) { treeline(cv, L, 196, -10, 40, seed + 30, 1.5, 0); treeline(cv, L, 192, w - 46, w + 10, seed + 31, 1.4, 0); }
  const ox = w / 2, oy = oyIn ?? h - N * TH - 4, iso = (gx, gy) => [ox + (gx - gy) * TW / 2, oy + (gx + gy) * TH / 2];
  if (beast && !img) drawBeast(cv, L, iso, N);
  if (img) { const lt = sceneTint(phase, weather);
    const [ix, iy] = iso(N / 2, N / 2), x0 = Math.round(ix - img.cx), y0 = Math.round(iy - img.cy);
    for (let y = 0; y < img.h; y++) for (let x = 0; x < img.w; x++) { const i = (y * img.w + x) * 4; if (img.d[i + 3] < 128) continue; put(cv, x0 + x, y0 + y, lt([img.d[i], img.d[i + 1], img.d[i + 2]])); } }
  if (!beast && !bare) yardGround(cv, L, iso, N, ground);
  if (!bare) drawFence(cv, L, iso, N, fence, gate);
  if (gate && !bare) drawGate(cv, L, iso, N);
  if (phase === 'night' && !L.W.rain && !L.W.snow) { const fr = rng(seed + 9); for (let k = 0; k < 18; k++) { const x = fr() * w, y = 150 + fr() * 140; put(cv, x, y, [252, 244, 150]); put(cv, x + 1, y, [190, 180, 90], .6); put(cv, x - 1, y, [190, 180, 90], .6); put(cv, x, y - 1, [190, 180, 90], .6); } }
  const r = rng(seed + 5);
  if (L.W.rain) for (let k = 0; k < 520 * L.W.rain; k++) { const x = r() * w, y = r() * h, c = mixc(L.horizon, [236, 240, 252], .55); for (let t = 0; t < 5; t++) put(cv, x - t * .4, y + t, c, .5); }
  if (L.W.snow) for (let k = 0; k < 320; k++) { const x = r() * w, y = r() * h, big = r() > .8; put(cv, x, y, [252, 253, 255]); if (big) { put(cv, x + 1, y, [226, 232, 246]); put(cv, x, y + 1, [226, 232, 246]); } }
  if (L.W.wind) for (let k = 0; k < 30; k++) { const x = r() * w, y = r() * h * .75; for (let t = 0; t < 14; t++) put(cv, x + t, y + Math.sin(t * .5) * 1.5, [244, 248, 252], .4); }
  return cv;
}
