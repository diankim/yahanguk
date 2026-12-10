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
  const [tx, ty] = iso(0, 0), [bx, by] = iso(N, N), W = cv.w, H = cv.h;
  const cx = tx, cy = (ty + by) / 2, ex = cx - 10, ey = cy + 4, erx = N * TW * .74, ery = N * TH * .78;
  const Rf = a => 1 + .07 * Math.sin(3 * a + .6) + .05 * Math.sin(5 * a + 2.1) + (smooth(a * 3 + 10, 91) - .5) * .1 + .1 * Math.max(0, Math.cos(a + .35)) ** 3;
  const rel = (x, y) => { const dx = (x - ex) / erx, dy = (y - ey) / ery, a = Math.atan2(dy, dx); return Math.hypot(dx, dy) / Rf(a); };
  const gy = Math.min(H - 26, ey + ery + 250);
  const LAY = new Int8Array(W * H).fill(-1), K = new Float32Array(W * H);
  const T_LEGF = 0, T_TAIL = 1, T_NECK = 2, T_FLANK = 3, T_TOP = 4, T_LEGN = 5, T_HEAD = 6;
  const merge = (a, b) => (a === T_LEGN && b === T_FLANK) || (a === T_FLANK && b === T_NECK) || (a === T_HEAD && b === T_NECK) || (a === T_FLANK && b === T_TAIL);
  const mark = (x, y, t, k) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; LAY[y * W + x] = t; K[y * W + x] = k; };
  const TE = new Float32Array(W).fill(NaN); for (let x = 0; x < W; x++) for (let y = H - 1; y >= 0; y--) if (rel(x, y) <= 1) { TE[x] = y; break; }
  const topEdge = x => { x = Math.round(x); return x < 0 || x >= W || isNaN(TE[x]) ? null : TE[x]; };
  let X0 = W, X1 = 0; for (let x = 0; x < W; x++) if (!isNaN(TE[x])) { X0 = Math.min(X0, x); X1 = Math.max(X1, x); } const XM = (X0 + X1) / 2, XH = (X1 - X0) / 2;
  const belly = x => { const t0 = topEdge(x); if (t0 == null) return null; const d = Math.min(1, Math.abs((x - XM) / XH)), s = Math.sqrt(1 - d * d); return t0 + 4 + 112 * Math.pow(s, .75); };
  const tube = (pts, r0, r1, t, kb) => {
    const seg = pts.length - 1, at = f => { const k = Math.min(seg - 1, Math.floor(f * seg)), u = f * seg - k; return [pts[k][0] + (pts[k + 1][0] - pts[k][0]) * u, pts[k][1] + (pts[k + 1][1] - pts[k][1]) * u]; };
    for (let f = 0; f <= 1.0001; f += .004) { const [x0, y0] = at(Math.min(1, f)), r = r0 + (r1 - r0) * Math.pow(f, .9);
      for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) { const q = (x * x + y * y) / (r * r); if (q > 1) continue; mark(x0 + x, y0 + y, t, kb + .3 * (x / r) + .22 * (y / r) - .1 * Math.sqrt(1 - q)); } }
  };
  const shadow = (x0, y0, rx, ry, a) => { for (let y = -ry; y <= ry; y++) for (let x = -rx; x <= rx; x++) { const q = (x / rx) ** 2 + (y / ry) ** 2; if (q > 1) continue; if (bay(x0 + x, y0 + y) < a * (1 - q * .55)) put(cv, x0 + x, y0 + y, lt(mixc(get(cv, x0 + x, y0 + y), [90, 48, 40], .45))); } };
  shadow(ex + 10, gy + 4, erx * 1.08, 40, .8);
  const leg = (x0, r, t, foot) => {
    const top = belly(x0) - (t === T_LEGN ? 34 : 60);
    for (let y = Math.round(top); y <= foot; y++) { const f = (y - top) / (foot - top), rr = r * (f < .2 ? 1.28 - f * 1.4 : f > .9 ? 1 + (f - .9) * 1.2 : 1) , sway = Math.sin(f * 3) * 3;
      for (let x = -rr; x <= rr; x++) { const u = x / rr; mark(x0 + x + sway, y, t, .38 + .36 * u + .2 * Math.max(0, 1 - (y - top) / 70) + (u < -.55 && u > -.8 ? -.12 : 0)); } }
    for (let k = -1; k <= 1; k++) for (let y = 0; y < 5; y++) for (let x = -5; x <= 5; x++) if ((x * x) / 25 + (y * y) / 25 < 1) mark(x0 + k * r * .62 + x, foot - 3 + y, 9, 0);
    shadow(x0, foot + 3, r * 1.5, 7, .95);
  };
  leg(ex - erx * .3, 30, T_LEGF, gy - 12); leg(ex + erx * .52, 30, T_LEGF, gy - 14);
  tube([[ex - erx * .8, ey + 70], [ex - erx * 1.0, ey + 130], [ex - erx * 1.16, ey + 210], [ex - erx * 1.2, ey + 280], [ex - erx * 1.12, ey + 330]], 62, 8, T_TAIL, .42);
  tube([[ex + erx * .62, ey + 80], [ex + erx * .98, ey - 10], [ex + erx * 1.14, ey - 100], [ex + erx * 1.22, ey - 165]], 84, 44, T_NECK, .34);
  const hx = ex + erx * 1.22 + 36, hy = ey - 188;
  for (let y = -40; y <= 34; y++) for (let x = -50; x <= 74; x++) { const q = (x / (x < 0 ? 50 : 74)) ** 2 + (y / (y < 0 ? 40 : 34)) ** 2 - (x > 30 ? (y / 34) * .25 : 0); if (q > 1) continue; mark(hx + x, hy + y, T_HEAD, .22 + .3 * (y / 40) + .18 * (x / 74) + .3 * (1 - Math.sqrt(Math.max(0, 1 - q)))); }
  const bcy = ey + 40, brx = XH * 1.04, bry = ery * .95 + 96;
  for (let y = Math.round(bcy - bry); y <= bcy + bry; y++) for (let x = Math.round(XM - brx); x <= XM + brx; x++) { const dx = (x - XM) / brx, dy = (y - bcy) / (y < bcy ? bcy - (ey - ery * .55) : bry), q = dx * dx + dy * dy; if (q > 1) continue; mark(x, y, T_FLANK, .34 + .5 * Math.max(0, dy) + .16 * dx + .25 * q * Math.max(0, dy)); }
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const q = rel(x, y); if (q <= 1) mark(x, y, T_TOP, q); }
  leg(ex - erx * .55, 38, T_LEGN, gy); leg(ex + erx * .32, 38, T_LEGN, gy - 2);
  const SKIN = [[208, 148, 104], [190, 130, 90], [168, 112, 76], [146, 94, 64], [122, 76, 52], [98, 60, 42], [76, 46, 34]];
  const DIRT = [[204, 150, 104], [188, 134, 92], [168, 118, 80], [146, 100, 68]], GRASS = [[164, 170, 84], [134, 146, 66], [104, 120, 54]], ROCK = [[216, 170, 118], [196, 146, 98], [170, 122, 82], [134, 92, 62], [96, 64, 44]];
  const OL = [52, 32, 24];
  const skin = (x, y, k) => { const f = Math.max(0, Math.min(1, k)) * 6 + (bay(x, y) - .5) * .9 + (noise2(x / 9, y / 9, 71) - .5) * .8; let c = SKIN[Math.max(0, Math.min(6, Math.round(f)))]; if (hash(x, y, 72) > .985) c = mixc(c, [236, 196, 150], .5); return c; };
  const slab = (x, y, s) => { const row = Math.floor(y / 11), off = hash(row, 3, s) * 30, col = Math.floor((x + off) / (22 + hash(row, 4, s) * 10)), cid = col * 31 + row, ly = y - row * 11, lx = x + off - col * (22 + hash(row, 4, s) * 10);
    return { cid, ly, lx, on: hash(cid, 5, s) > .25 }; };
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const i = y * W + x, t = LAY[i]; if (t < 0) continue; const k = K[i];
    let edge = false; for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const X = x + a, Y = y + b; if (X < 0 || Y < 0 || X >= W || Y >= H) { edge = true; break; } const u = LAY[Y * W + X]; if (u < 0 || (u < t && !merge(t, u))) { edge = true; break; } }
    if (t === 9) { put(cv, x, y, lt(edge ? OL : [232, 214, 176])); continue; }
    if (t === T_TOP) {
      if (edge) { put(cv, x, y, lt(LAY[(y + 1) * W + x] === T_FLANK ? [96, 62, 42] : OL)); continue; }
      const lvl = (X, Y) => { const q = rel(X, Y) + (noise2(X / 60, Y / 30, 87) - .5) * .16; return q < .72 ? 0 : 1 + Math.floor((q - .72) / .1); };
      const l0 = lvl(x, y); let rise = 0; for (let d = 1; d <= 13; d++) { if (lvl(x, y - d) < l0) { rise = d; break; } }
      let c;
      if (rise && rise <= 12 && y > ey - ery * .3) { const sw = 16 + Math.floor(hash(Math.floor(x / 18), l0, 92) * 10), cr = (x + l0 * 7) % sw === 0 || (rise === 6 && hash(Math.floor(x / 9), l0, 93) > .6); c = rise <= 2 ? ROCK[0] : rise <= 5 ? ROCK[1] : rise <= 9 ? ROCK[2] : ROCK[3]; if (cr) c = ROCK[4]; if (rise === 12) c = ROCK[4]; }
      else if (rise === 1) c = ROCK[2];
      else { const n = noise2(x / 22, y / 11, 83), g = noise2(x / 18, y / 9, 84 + l0); c = DIRT[n > .62 ? 0 : n < .3 ? 2 : 1]; if (hash(x >> 1, y, 85) > .95) c = DIRT[3]; if (l0 > 0 ? g > .7 : g > .9) c = GRASS[g > .84 ? 0 : 1]; if (l0 > 0 && lvl(x, y + 1) > l0) c = noise2(x / 7, l0, 94) > .45 ? GRASS[0] : ROCK[0]; }
      put(cv, x, y, lt(c)); continue; }
    if (edge) { put(cv, x, y, lt(OL)); continue; }
    if (t === T_FLANK) { const t0 = topEdge(x), v = y - t0;
      if (v >= 0 && v < 26) { const s = slab(x, v + 3, 12); if (s.on && v < 8 + noise2(x / 18, 1, 13) * 22 - hash(s.cid, 7, 12) * 8) { let c = s.ly < 3 ? ROCK[1] : s.lx < 2 || s.ly > 8 ? ROCK[4] : ROCK[2]; if (s.ly < 2 && hash(s.cid, 9, 12) > .5) c = GRASS[1]; c = mixc(c, [70, 40, 30], v / 80 + Math.max(0, (x - ex) / erx) * .2); put(cv, x, y, lt(c)); continue; } } }
    put(cv, x, y, lt(skin(x, y, k))); }
  const ex2 = hx + 34, ey2 = hy - 10;
  for (let a = 0; a < 6; a++) for (let b = 0; b < 4; b++) put(cv, ex2 + a, ey2 + b, lt(b === 0 || a === 0 || a === 5 ? OL : b === 1 && a === 1 ? [255, 240, 200] : [40, 26, 20]));
  for (let x = 48; x <= 70; x++) put(cv, hx + x, hy + 14 + Math.round((x - 48) * .18), lt([96, 56, 40]));
  put(cv, hx + 66, hy + 2, lt(OL)); put(cv, hx + 67, hy + 2, lt(OL));
}

export function drawScene(phase, weather, { w = 420, h = 300, N = 8, ground = 'grass', fence = 'stone', seed = 7, gate = true, beast = false, oy: oyIn = null } = {}) {
  const cv = makeCanvas(w, h), L = lookFor(phase, weather), hz = 150;
  drawSky(cv, L, hz);
  if (phase === 'night' && !L.W.cover && !L.W.fog) drawStars(cv, L, hz, rng(seed + 1));
  if (!L.W.hideSun) drawSun(cv, L, hz);
  drawClouds(cv, L, hz, seed + 2);
  const fog = L.W.fog || 0;
  peaksLayer(cv, L, 128, [[96, 46, 70], [180, 30, 50], [330, 54, 80]], L.far, { jag: 5, to: 160, fog: .32 + fog * .5, mist: 1 });
  peaksLayer(cv, L, 142, [[40, 26, 60], [250, 32, 64], [400, 22, 50]], L.mid, { jag: 4, to: 160, fog: .14 + fog * .45, mist: 1 });
  drawWater(cv, L, 148, 160);
  if (fog) for (let y = 120; y < 165; y++) for (let x = 0; x < w; x++) if (fog * .55 > bay(x, y)) put(cv, x, y, L.fogc, .6);
  peaksLayer(cv, L, 158, [[-20, 22, 90], [70, 14, 60], [360, 18, 70], [450, 26, 90]], L.hill, { jag: 2, to: h, skew: .6, fog: fog * .3 });
  treeline(cv, L, 160, -6, 120, seed + 20, .85, fog * .35);
  treeline(cv, L, 160, 300, w + 8, seed + 21, .85, fog * .35);
  if (beast) sand(cv, L, 162); else meadow(cv, L, 162);
  if (!beast) { treeline(cv, L, 196, -10, 40, seed + 30, 1.5, 0); treeline(cv, L, 192, w - 46, w + 10, seed + 31, 1.4, 0); }
  const ox = w / 2, oy = oyIn ?? h - N * TH - 4, iso = (gx, gy) => [ox + (gx - gy) * TW / 2, oy + (gx + gy) * TH / 2];
  if (beast) drawBeast(cv, L, iso, N);
  if (!beast) yardGround(cv, L, iso, N, ground);
  drawFence(cv, L, iso, N, fence, gate);
  if (gate) drawGate(cv, L, iso, N);
  if (phase === 'night' && !L.W.rain && !L.W.snow) { const fr = rng(seed + 9); for (let k = 0; k < 18; k++) { const x = fr() * w, y = 150 + fr() * 140; put(cv, x, y, [252, 244, 150]); put(cv, x + 1, y, [190, 180, 90], .6); put(cv, x - 1, y, [190, 180, 90], .6); put(cv, x, y - 1, [190, 180, 90], .6); } }
  const r = rng(seed + 5);
  if (L.W.rain) for (let k = 0; k < 520 * L.W.rain; k++) { const x = r() * w, y = r() * h, c = mixc(L.horizon, [236, 240, 252], .55); for (let t = 0; t < 5; t++) put(cv, x - t * .4, y + t, c, .5); }
  if (L.W.snow) for (let k = 0; k < 320; k++) { const x = r() * w, y = r() * h, big = r() > .8; put(cv, x, y, [252, 253, 255]); if (big) { put(cv, x + 1, y, [226, 232, 246]); put(cv, x, y + 1, [226, 232, 246]); } }
  if (L.W.wind) for (let k = 0; k < 30; k++) { const x = r() * w, y = r() * h * .75; for (let t = 0; t < 14; t++) put(cv, x + t, y + Math.sin(t * .5) * 1.5, [244, 248, 252], .4); }
  return cv;
}
