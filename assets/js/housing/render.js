import { palOf, dimsOf } from './drawing.js';
import { portraitPic } from './portraits.js';
import { WALL_PAT, FLOOR_PAT } from './patterns.js';
import { FISH_ART } from './fish_art.js';
function footOneR(f, r) { if (!f?.foot || f.foot.length !== 1) return null; let [x, y] = f.foot[0], w = f.W; for (let i = 0; i < r; i++) { [x, y] = [y, w - x - 1]; w = i % 2 ? f.W : f.D; } return [x, y]; }
export const TW = 32, TH = 16, ZU = 20, WALLH = 78, PAD = 10;
const rgb = h => { const n = parseInt(String(h).slice(1), 16); return [n >> 16 & 255, n >> 8 & 255, n & 255]; };
export const WALL_DEPTH = { 족자: 1, 액자: 1, 초상: 1, 지도: 1, 현판: 1, 부채: 1, 탈: 2, 악기: 2, 조명: 2, 장식: 2, 부엌: 2, 수납: 2, 창문: 0, 문: 0, 발: 1, 들보: 1 };
const ROUND_CATS = new Set(['조명', '탈', '부엌', '장식', '악기', '수납']);
export const pack = (r, g, b) => (255 << 24 | b << 16 | g << 8 | r) >>> 0;
export const sh = (h, k) => { const [r, g, b] = rgb(h); const f = c => Math.max(0, Math.min(255, Math.round(c * k))); return pack(f(r), f(g), f(b)); };
export const P = h => sh(h, 1);
export const OUT = pack(26, 18, 14);
const hash = (x, y) => { let h = x * 374761393 + y * 668265263; h = (h ^ (h >>> 13)) * 1274126177; return ((h ^ (h >>> 16)) >>> 0) / 4294967295; };

const mix = (a, b, k) => { const x = rgb(a), y = rgb(b); return '#' + x.map((c, i) => Math.round(c + (y[i] - c) * k).toString(16).padStart(2, '0')).join(''); };
const SKY = {
  dawn: { sky: ['#5e5486', '#b77c92', '#efb486'], sun: '#fbe3a4', at: [.24, .5, 3.2], far: '#8a7290', near: '#4e3f5e', water: '#c79a98', glint: '#f6d6a6' },
  noon: { sky: ['#5f9ccf', '#7fb4dc', '#a8d0e8'], sun: '#fff6d0', at: [.72, .84, 3.4], far: '#7f9fb4', near: '#4c7864', water: '#5a9cbc', glint: '#d8f0f8' },
  dusk: { sky: ['#3e3266', '#a2506a', '#e98a4a'], sun: '#f4663a', at: [.76, .44, 3.6], far: '#6c4660', near: '#33263c', water: '#9a5a50', glint: '#f8a868' },
  night: { sky: ['#10152e', '#18213f', '#22305a'], sun: '#f2ead0', at: [.7, .8, 3], moon: true, far: '#2c3860', near: '#161c34', water: '#1e2a52', glint: '#c8c8b0' },
};
function viewPix(u, v, X, Y, tw, th, e) {
  const S = SKY[e?.phase] || SKY.night, w = e?.weather || 'clear', h1 = hash(X, Y), sx = (X + .5) / tw * 2.2, cloudy = w === 'cloudy' || w === 'rain' || w === 'fog';
  const far = .5 + .13 * Math.sin(sx * 2.6 + 1.2) + .05 * Math.sin(sx * 7.1), near = .3 + .09 * Math.sin(sx * 1.9 + 3.4) + .04 * Math.sin(sx * 5.3 + 1);
  let c;
  if (v < .13) {
    c = w === 'snow' ? '#c8d8e0' : S.water;
    if ((Y === 1 || Y === 3) && (X + Y * 3) % 5 < 2) c = mix(c, '#ffffff', .25);
    if (!cloudy && w !== 'snow' && Math.abs(u - S.at[0]) < .05 && (X + Y) % 2 === 0) c = S.glint;
    if ((w === 'rain' || w === 'drizzle') && h1 < .12) c = mix(c, '#e8f0f4', .5);
  } else if (v < near) {
    c = S.near; if (v > near - .04 && w === 'snow') c = '#e8eef0';
    if (v < .16) c = mix(S.near, '#000000', .25);
  } else if (v < far) {
    c = S.far; if (w === 'snow' && v > far - .07) c = '#f2f4f2';
    if ((X + Y) % 2 === 0 && v > far - .02) c = mix(S.far, '#ffffff', .15);
  } else {
    const k = v > .78 ? 0 : v > .62 ? 1 : 2, dith = (X + Y) % 2 === 0;
    const kk = (v > .76 && v < .8 && dith) ? 1 : (v > .6 && v < .64 && dith) ? 2 : k;
    c = S.sky[kk];
    const dx = (u - S.at[0]) * tw, dy = (v - S.at[1]) * th, d = Math.hypot(dx, dy), R = S.at[2];
    if (!cloudy && d < R) c = (S.moon && Math.hypot(dx + 1.4, dy + .6) < R - .4) ? S.sky[kk] : (w === 'bloodmist' ? '#e05040' : S.sun);
    else if (!cloudy && !S.moon && d < R + 1.2 && dith) c = mix(c, S.sun, .5);
    if (S.moon && !cloudy && w !== 'bloodmist' && h1 > .985 && d > R + 2) c = '#e8e4d0';
  }
  if (w === 'cloudy' || w === 'rain') {
    c = mix(c, '#7c8088', w === 'rain' ? .5 : .32);
    const cl = Math.sin(sx * 3 + 2) * .06 + .86, cl2 = Math.sin(sx * 4.4) * .05 + .72;
    if (v > cl - .05 && v < cl + .05 && Math.abs(Math.sin(sx * 2.1)) > .25) c = w === 'rain' ? '#9a9ea6' : '#c8ccd0';
    else if (v > cl2 - .035 && v < cl2 + .035 && Math.abs(Math.sin(sx * 1.7 + 1)) > .4) c = w === 'rain' ? '#8a8e96' : '#b4b8c0';
  }
  if (w === 'rain' && (X * 2 + Y) % 6 === 0 && h1 < .7 && v > .13) c = mix(c, '#d8e4ec', .55);
  if (w === 'drizzle') { c = mix(c, '#9aa2aa', .15); if (v > .13 && (X * 3 + Y * 2) % 11 === 0 && h1 < .5) c = '#dce6ec'; }
  if (w === 'fog') { const fb = (v > .2 && v < .48) || (v > .58 && v < .66); if (fb && ((X + Y) % 2 === 0 || (v > .26 && v < .42))) c = mix(c, '#d4d4cc', .7); else c = mix(c, '#b8b8b0', .25); }
  if (w === 'wind') { const ln = Math.round(th * (.68 + .05 * Math.sin(sx * 4))), ln2 = Math.round(th * (.84 + .04 * Math.sin(sx * 3 + 2))); if ((Y === ln && X % 9 < 5) || (Y === ln2 && (X + 4) % 11 < 6)) c = mix(c, '#ffffff', .45); if (v > .2 && h1 > .985) c = '#e0903a'; }
  if (w === 'snow' && v > .13 && h1 > .93) c = '#ffffff';
  if (w === 'bloodmist') { c = mix(c, '#7a1e22', .38); if (v > .2 && v < .44 && (X + Y) % 2 === 0) c = mix(c, '#c84a44', .4); }
  return c;
}

const PAPER_TINT = { dawn: ['#f0a890', .22], noon: null, dusk: ['#e07840', .34], night: ['#1c2448', .76] };
const PAPER_WX = { cloudy: ['#9aa0aa', .12], rain: ['#8a909a', .2], drizzle: ['#a8aeb6', .1], fog: ['#e2e2de', .22], snow: ['#dfe6f0', .1], bloodmist: ['#c04848', .26] };
const PAPER_VEIL = .85;
function paneBox(d, cols) {
  if (d._pbox !== undefined) return d._pbox;
  let a = 1e9, b = 1e9, c = -1e9, z = -1e9;
  for (const [t0, z0, w0, h0, col] of d.rects || []) if (cols.includes(col)) { a = Math.min(a, Math.round(t0 * 16)); b = Math.min(b, Math.round(z0)); c = Math.max(c, Math.round(t0 * 16) + Math.max(1, Math.round(w0 * 16))); z = Math.max(z, Math.round(z0) + Math.max(1, Math.round(h0))); }
  return d._pbox = c > a ? [a, b, c - a, z - b] : null;
}
function panePix(pane, col, X, Z, e, box) {
  const ph = e?.phase || 'noon', w = e?.weather || 'clear';
  if (pane.kind === 'glass') {
    const [u0, z0, bw, bh] = pane.box, u = (X - u0 + .5) / bw, v = (Z - z0 + .5) / bh;
    return (VIEWS[pane.view] || viewPix)(Math.min(1, Math.max(0, u)), Math.min(1, Math.max(0, v)), X - u0, Z - z0, bw, bh, e);
  }
  let c = col; const t = PAPER_TINT[ph], wx = PAPER_WX[w];
  if (t) c = mix(c, t[0], t[1]);
  if (wx) c = mix(c, wx[0], wx[1]);
  if (box) { const [u0, z0, bw, bh] = box, u = (X - u0 + .5) / bw, v = (Z - z0 + .5) / bh; c = mix(viewPix(Math.min(1, Math.max(0, u)), Math.min(1, Math.max(0, v)), X - u0, Z - z0, bw, bh, e), c, PAPER_VEIL); }
  const h = hash(X, Z), dk = ph === 'night' ? '#0c1024' : '#5a5660', k = ph === 'night' ? .5 : .3;
  if (w === 'rain' && (X * 2 + Z) % 9 === 0 && hash(X >> 1, Z >> 2) < .65) c = mix(c, dk, k);
  if (w === 'drizzle' && (X * 2 + Z) % 15 === 0 && hash(X >> 1, Z >> 2) < .4) c = mix(c, dk, k * .7);
  if (w === 'snow' && h > .93) c = mix(c, dk, k * .8);
  if (w === 'wind' && hash(X >> 2, Z >> 1) > .94 && h > .3) c = mix(c, dk, k * 1.1);
  if (w === 'fog' && (Z % 4 === 0)) c = mix(c, '#f0f0ec', .25);
  return c;
}

function skyAt(u, v, X, Y, tw, th, S, w, lo) {
  const h1 = hash(X, Y), dith = (X + Y) % 2 === 0, cloudy = w === 'cloudy' || w === 'rain' || w === 'fog';
  const t = (v - lo) / Math.max(.01, 1 - lo), k = t > .72 ? 0 : t > .4 ? 1 : 2;
  const kk = (t > .69 && t < .75 && dith) ? 1 : (t > .37 && t < .43 && dith) ? 2 : k;
  let c = S.sky[kk];
  const dx = (u - S.at[0]) * tw, dy = (v - S.at[1]) * th, d = Math.hypot(dx, dy), R = S.at[2];
  if (!cloudy && d < R) c = (S.moon && Math.hypot(dx + 1.4, dy + .6) < R - .4) ? S.sky[kk] : (w === 'bloodmist' ? '#e05040' : S.sun);
  else if (!cloudy && !S.moon && d < R + 1.2 && dith) c = mix(c, S.sun, .5);
  if (S.moon && !cloudy && w !== 'bloodmist' && d > R + 2 && h1 > .965) c = h1 > .992 ? '#fff8dc' : '#d8d8e8';
  return c;
}
function weatherAt(c, u, v, X, Y, tw, th, w, lo) {
  const h1 = hash(X, Y), sx = (X + .5) / tw * 2.2;
  if (w === 'cloudy' || w === 'rain') {
    c = mix(c, '#7c8088', w === 'rain' ? .45 : .28);
    const cl = Math.sin(sx * 3 + 2) * .06 + .86, cl2 = Math.sin(sx * 4.4) * .05 + .72;
    if (v > cl - .05 && v < cl + .05 && Math.abs(Math.sin(sx * 2.1)) > .25) c = w === 'rain' ? '#9a9ea6' : '#c8ccd0';
    else if (v > cl2 - .035 && v < cl2 + .035 && Math.abs(Math.sin(sx * 1.7 + 1)) > .4) c = w === 'rain' ? '#8a8e96' : '#b4b8c0';
  }
  if (w === 'rain' && (X * 2 + Y) % 6 === 0 && h1 < .7 && v > lo) c = mix(c, '#d8e4ec', .55);
  if (w === 'drizzle') { c = mix(c, '#9aa2aa', .15); if (v > lo && (X * 3 + Y * 2) % 11 === 0 && h1 < .5) c = '#dce6ec'; }
  if (w === 'fog') { const fb = v > lo - .1 && v < lo + .22; c = mix(c, '#c8c8c0', fb ? .62 : .22); }
  if (w === 'wind') { const ln = Math.round(th * (.7 + .05 * Math.sin(sx * 4))), ln2 = Math.round(th * (.86 + .04 * Math.sin(sx * 3 + 2))); if ((Y === ln && X % 9 < 5) || (Y === ln2 && (X + 4) % 11 < 6)) c = mix(c, '#ffffff', .45); }
  if (w === 'snow' && h1 > .93) c = '#ffffff';
  if (w === 'bloodmist') { c = mix(c, '#7a1e22', .38); if (v > lo && v < lo + .2 && (X + Y) % 2 === 0) c = mix(c, '#c84a44', .4); }
  return c;
}
const HOUR = () => Math.floor(Date.now() / 3600000);
function viewSea(u, v, X, Y, tw, th, e) {
  const S = SKY[e?.phase] || SKY.night, w = e?.weather || 'clear', h1 = hash(X, Y), hz = .46, rough = w === 'wind' || w === 'rain' ? 2 : w === 'cloudy' || w === 'drizzle' ? 1 : 0;
  let c;
  if (v < hz) {
    const depth = v / hz, band = Math.floor(depth * th * hz);
    c = depth > .78 ? mix(S.water, S.far, .35) : depth > .4 ? S.water : mix(S.water, '#000000', .22);
    if ((band + Math.floor(X / (3 - rough))) % (5 - rough) === 0 && (X + band * 2) % 7 < 3 + rough) c = mix(c, '#ffffff', rough ? .45 : .22);
    if (w !== 'snow' && w !== 'fog' && w !== 'cloudy' && w !== 'rain' && Math.abs(u - S.at[0]) < .06 + depth * .03 && depth > .3 && (X + Y) % 2 === 0) c = S.glint;
    if (Y === Math.round(hz * th) - 1) c = mix(c, '#ffffff', .18);
    const bx = ((HOUR() * 7) % 10) / 10 * .7 + .12, onBoat = HOUR() % 3 !== 1;
    if (onBoat) {
      const du = (u - bx) * tw, dv = (v - hz) * th;
      if (dv > -2.2 && dv < -.2 && Math.abs(du) < 3.2 - (-dv - .2) * .6) c = mix(S.near, '#000000', .3);
    }
    if (w === 'snow') c = mix(c, '#c8d8e0', .35);
  } else {
    c = skyAt(u, v, X, Y, tw, th, S, w, hz);
    const bx = ((HOUR() * 7) % 10) / 10 * .7 + .12, du = (u - bx) * tw, dv = (v - hz) * th;
    if (HOUR() % 3 !== 1 && dv >= 0 && dv < 5.5 && Math.abs(du) < (5.5 - dv) * .42 && du > -.6) c = mix(S.near, '#000000', .2);
    if (HOUR() % 3 !== 1 && dv >= 0 && dv < 6.5 && Math.abs(du + .4) < .5) c = mix(S.near, '#000000', .45);
    if (!S.moon && (w === 'clear' || !w) && (X * 5 + Y * 3) % 23 === 0 && v > hz + .25 && v < hz + .4) c = mix(c, '#ffffff', .5);
  }
  return weatherAt(c, u, v, X, Y, tw, th, w, hz);
}
function viewCloud(u, v, X, Y, tw, th, e) {
  const S = SKY[e?.phase] || SKY.night, w = e?.weather || 'clear', h1 = hash(X, Y), sx = (X + .5) / tw * 2.2, lo = .34;
  const top = lo + .05 * Math.sin(sx * 5.2 + 1) + .03 * Math.sin(sx * 11), peak = .58 - .3 * Math.abs(Math.sin(sx * 1.4 + .6)) - .04 * Math.sin(sx * 6);
  const cl = S === SKY.night ? '#3a4470' : S === SKY.dusk ? '#e8a898' : S === SKY.dawn ? '#f2c8c0' : '#f4f6fa', clD = mix(cl, S.near, .35);
  let c;
  if (v < top) {
    const t = v / top, puff = Math.sin(sx * 7 + Math.floor(t * 4)) > .3;
    c = t > .82 ? cl : puff ? mix(cl, clD, .3) : clD;
    if ((X + Y) % 2 === 0 && t > .7 && t < .82) c = mix(cl, '#ffffff', .2);
  } else if (v < peak && u > .08 && u < .92) {
    c = S.far; if (v > peak - .05) c = w === 'snow' || S !== SKY.night ? '#eef2f4' : mix(S.far, '#ffffff', .3);
    if ((X + Y) % 2 === 0 && v > peak - .1 && v <= peak - .05) c = mix(S.far, '#ffffff', .2);
  } else {
    c = skyAt(u, v, X, Y, tw, th, S, w, top);
    if (S.moon && w !== 'cloudy' && w !== 'rain' && w !== 'fog' && h1 > .94 && h1 <= .965) c = '#bcc4e0';
    const bandY = .78 + .04 * Math.sin(sx * 2.4 + HOUR() % 5);
    if (v > bandY - .03 && v < bandY + .03 && Math.sin(sx * 3.1 + 1) > .1) c = mix(c, cl, .55);
  }
  if (w === 'fog') c = mix(c, cl, v < top + .15 ? .55 : .2);
  return weatherAt(c, u, v, X, Y, tw, th, w === 'fog' ? 'clear' : w, top);
}
let VT = 0;
function viewRift(u, v, X, Y, tw, th) {
  const t = VT / 1000, cx = Math.abs(u - .5) * 2, edge = cx > .8 - Math.sin(v * 9) * .12;
  if (edge) return v > .5 ? '#0e1424' : '#141c30';
  for (let k = 0; k < 4; k++) {
    const sx = hash(k, 3) * .7 + .15, sp = .05 + hash(k + 5, 1) * .07, sy = 1 - ((hash(k, 9) + t * sp) % 1);
    const d = Math.hypot((u - sx) * tw, (v - sy) * th);
    if (d < .8) return k % 2 ? '#fff4c8' : '#bff4ea';
    if (d < 1.6) return k % 2 ? '#c8a454' : '#4fb6aa';
  }
  const wv = Math.sin(v * 14 - t * 1.4 + u * 4);
  return wv > .82 ? '#2c4a6a' : v > .62 ? '#16223c' : '#1b2a48';
}
const VIEWS = { window: viewPix, sea: viewSea, cloud: viewCloud, rift: viewRift };

export function makeRoom(N, defs) {
  const PX = PAD + (defs.padX || 0), O = { x: N * TW / 2 + PX, y: WALLH + PAD + 4 + (defs.topPad || 0) };
  const W = N * TW + PX * 2, H = O.y + N * TH + 12;
  let shx = 0, swayT = null, animT = null, wellInfo = null;
  const iso = (gx, gy, z = 0) => [O.x + (gx - gy) * TW / 2 + shx, O.y + (gx + gy) * TH / 2 - z];
  const main = new Uint32Array(W * H), ids = new Int16Array(W * H), layer = new Uint32Array(W * H); const gm = new Uint8Array(W * H); let gPart = 0;
  let bb;
  const { FUR, WALL, PAPER, GROUND } = defs;
  let pics = {}, env = null;
  let alphaK = 0;
  function put(buf, x, y, c) { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= W || y >= H) return; if (alphaK && buf[y * W + x]) { const o = buf[y * W + x], k = alphaK; c = pack(Math.round((o & 255) + ((c & 255) - (o & 255)) * k), Math.round((o >> 8 & 255) + ((c >> 8 & 255) - (o >> 8 & 255)) * k), Math.round((o >> 16 & 255) + ((c >> 16 & 255) - (o >> 16 & 255)) * k)); } buf[y * W + x] = c; if (buf === layer) { gm[y * W + x] = gPart; if (x < bb[0]) bb[0] = x; if (y < bb[1]) bb[1] = y; if (x > bb[2]) bb[2] = x; if (y > bb[3]) bb[3] = y; } }
  function fillPoly(buf, pts, c) {
    const ys = pts.map(p => p[1]); const y0 = Math.max(0, Math.floor(Math.min(...ys))), y1 = Math.min(H - 1, Math.ceil(Math.max(...ys)));
    for (let y = y0; y <= y1; y++) {
      const sy = y + .5, xs = [];
      for (let i = 0; i < pts.length; i++) { const a = pts[i], b = pts[(i + 1) % pts.length]; if ((a[1] <= sy && b[1] > sy) || (b[1] <= sy && a[1] > sy)) xs.push(a[0] + (sy - a[1]) * (b[0] - a[0]) / (b[1] - a[1])); }
      xs.sort((p, q) => p - q);
      for (let i = 0; i + 1 < xs.length; i += 2) for (let x = Math.ceil(xs[i] - .5); x <= Math.floor(xs[i + 1] - .5); x++) put(buf, x, y, c);
    }
  }
  function fillEll(buf, cx, cy, rx, ry, c) {
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) { const dy = (y + .5 - cy) / ry; if (Math.abs(dy) > 1) continue; const dx = rx * Math.sqrt(1 - dy * dy); for (let x = Math.ceil(cx - dx - .5); x <= Math.floor(cx + dx - .5); x++) put(buf, x, y, c); }
  }
  function fillEllDith(buf, cx, cy, rx, ry, c, k) {
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) { const dy = (y + .5 - cy) / ry; if (Math.abs(dy) > 1) continue; const dx = rx * Math.sqrt(1 - dy * dy); for (let x = Math.ceil(cx - dx - .5); x <= Math.floor(cx + dx - .5); x++) if (k === 2 ? (x + y) % 2 === 0 : (x % 2 === 0 && y % 2 === 0)) put(buf, x, y, c); }
  }
  function line(buf, a, b, c, dash) {
    let [x0, y0] = a.map(Math.round), [x1, y1] = b.map(Math.round); const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1; let e = dx + dy, n = 0;
    for (;;) { if (!dash || (n++ % 4) < 2) put(buf, x0, y0, c); if (x0 === x1 && y0 === y1) break; const e2 = 2 * e; if (e2 >= dy) { e += dy; x0 += sx; } if (e2 <= dx) { e += dx; y0 += sy; } }
  }
  function begin() { layer.fill(0); gm.fill(0); bb = [W, H, -1, -1]; }
  function commit(id, outline = true) {
    if (bb[2] < 0) return;
    if (outline) {
      const add = [];
      for (let y = Math.max(0, bb[1] - 1); y <= Math.min(H - 1, bb[3] + 1); y++) for (let x = Math.max(0, bb[0] - 1); x <= Math.min(W - 1, bb[2] + 1); x++) {
        const i = y * W + x; if (layer[i]) continue;
        const on = j => layer[j] && !gm[j];
        if ((x > 0 && on(i - 1)) || (x < W - 1 && on(i + 1)) || (y > 0 && on(i - W)) || (y < H - 1 && on(i + W))) add.push(i);
      }
      for (const i of add) layer[i] = OUT;
      bb = [bb[0] - 1, bb[1] - 1, bb[2] + 1, bb[3] + 1];
    }
    for (let y = Math.max(0, bb[1]); y <= Math.min(H - 1, bb[3]); y++) for (let x = Math.max(0, bb[0]); x <= Math.min(W - 1, bb[2]); x++) { const i = y * W + x; if (layer[i]) { main[i] = layer[i]; ids[i] = id; if (curPos > gsrc[i] && gk[i]) gk[i] = 0; } }
  }

  const dims = it => { const f = FUR[it.k]; if (!f) return [1, 1]; return it.r % 2 ? [f.D, f.W] : [f.W, f.D]; };
  function rotParts(f, r) {
    let Wd = f.W, ps = f.parts.map(p => Object.assign({ z: 0, t: 'box' }, p));
    for (let i = 0; i < r; i++) { ps = ps.map(p => p.t === 'ell' || p.t === 'spr' ? Object.assign({}, p, { x: p.y, y: Wd - p.x }) : Object.assign({}, p, { x: p.y, y: Wd - p.x - p.w, w: p.d, d: p.w })); Wd = i % 2 ? f.W : f.D; }
    const key0 = p => p.o != null ? p.o : Math.round((p.t === 'ell' || p.t === 'spr' ? p.x + p.y : p.x + p.w / 2 + p.y + p.d / 2) * 1e6) / 1e6;
    const bx = ps.filter(p => p.t === 'box' && !p.flat), keys = new Map(ps.map(p => {
      let k = key0(p);
      if (p.t === 'ell' && p.o == null && !p.flat) { const k0 = k; for (const b of bx) if (topOf(b, p) && k0 < key0(b) - 1e-9) k = Math.max(k, key0(b) + .001 + k0 * 1e-4); }
      return [p, k];
    }));
    const key = p => keys.get(p);
    const e = 1e-6, on = (hi, lo) => hi.t !== 'ell' && lo.t !== 'ell' && hi.t !== 'spr' && lo.t !== 'spr' && Math.abs(hi.z - lo.z - lo.h) < .02 && hi.x >= lo.x - e && hi.x + hi.w <= lo.x + lo.w + e && hi.y >= lo.y - e && hi.y + hi.d <= lo.y + lo.d + e;
    const out = ps.sort((a, b) => (key(a) - key(b)) || (a.z - b.z));
    for (let n = 0, moved = true; moved && n < 64; n++) {
      moved = false;
      for (let i = 0; i < out.length && !moved; i++) for (let j = i + 1; j < out.length; j++) if (on(out[i], out[j])) { out.splice(j, 0, out.splice(i, 1)[0]); moved = true; break; }
    }
    if (!f.depth && out.some(p => p.t !== 'box')) return out;
    const memo = DEPTH.get(f.parts) || {}; DEPTH.set(f.parts, memo);
    if (!memo[r]) { const sorted = depthSort(out); memo[r] = sorted.map(p => out.indexOf(p)); }
    return memo[r].map(i => out[i]);
  }
  function drawBox(gx, gy, p, z0) {
    const x = gx + p.x, y = gy + p.y, z = p.z * ZU + z0, h = Math.max(1, p.h * ZU);
    const top = [iso(x, y, z + h), iso(x + p.w, y, z + h), iso(x + p.w, y + p.d, z + h), iso(x, y + p.d, z + h)];
    if (p.flat || (p.h <= .015 && p.w >= .1 && p.d >= .1)) { const zt = z + p.h * ZU; fillPoly(layer, [iso(x, y, zt), iso(x + p.w, y, zt), iso(x + p.w, y + p.d, zt), iso(x, y + p.d, zt)], P(p.c)); return; }
    if (p.d <= .015 && p.w >= .1 && p.h >= .1) { fillPoly(layer, [iso(x, y + p.d, z + h), iso(x + p.w, y + p.d, z + h), iso(x + p.w, y + p.d, z), iso(x, y + p.d, z)], sh(p.c, .8)); return; }
    if (p.w <= .015 && p.d >= .1 && p.h >= .1) { fillPoly(layer, [iso(x + p.w, y, z + h), iso(x + p.w, y + p.d, z + h), iso(x + p.w, y + p.d, z), iso(x + p.w, y, z)], sh(p.c, .62)); return; }
    fillPoly(layer, [iso(x, y + p.d, z + h), iso(x + p.w, y + p.d, z + h), iso(x + p.w, y + p.d, z), iso(x, y + p.d, z)], sh(p.c, .8));
    fillPoly(layer, [iso(x + p.w, y, z + h), iso(x + p.w, y + p.d, z + h), iso(x + p.w, y + p.d, z), iso(x + p.w, y, z)], sh(p.c, .62));
    fillPoly(layer, top, P(p.c));
    if (h >= 3) { const hl = sh(p.c, 1.18); line(layer, top[0], top[1], hl); line(layer, top[0], top[3], hl); }
  }
  function drawSpr(it, f) {
    const r = it.r || 0, v = (r & 2) && f.spr.back ? f.spr.back : f.spr.front, flip = r & 1, [w, d] = dims(it);
    const cw = f.spr.w, ch = f.spr.h, x0 = Math.round(iso(it.x, it.y + d)[0] + (iso(it.x + w, it.y)[0] - iso(it.x, it.y + d)[0] - cw) / 2), y0 = Math.round(iso(it.x + w, it.y + d)[1]) - ch, pal = f.spr.pal.map(P);
    for (let y = 0; y < ch; y++) for (let x = 0; x < cw; x++) { const c = v[y * cw + (flip ? cw - 1 - x : x)]; if (c && c !== '.') put(layer, x0 + x, y0 + y, pal[parseInt(c, 32)]); }
  }
  const FISH_C = ['#f0903a', '#e8e8e0', '#5a8ad0', '#e8c040', '#d85a4a', '#8ac05a', '#b88ad0', '#f0b8c8', '#7a9aa8', '#c8a060'];
  const TANK_SLOT = { 1: [[.42, .5, .34], [.62, .42, .5]], 2: [[.5, .42, .5], [.95, .6, .62], [1.35, .4, .44], [1.58, .6, .7], [.72, .3, .76]] };
  const TANK_SWIM = { 1: { half: 7, z: [.3, .5] }, 2: { half: 15, z: [.42, .74] } };
  const fishSeed = id => { let h = 0; for (const ch of String(id)) h = (h * 31 + ch.charCodeAt(0)) >>> 0; return h; };
  function tankFish(f, fl) {
    const out = [], sw = TANK_SWIM[f.W] || TANK_SWIM[1], slots = TANK_SLOT[f.W] || TANK_SLOT[1], t = performance.now() / 1000, n = fl.length;
    fl.forEach((id, i) => {
      const h = fishSeed(id) + i * 977, a = FISH_ART[id];
      if (!a) {
        if (i >= slots.length) return;
        const c = FISH_C[h % FISH_C.length], [x, y, z] = slots[i], dir = i % 2 ? 1 : -1;
        out.push({ t: 'ell', x: x - dir * .11, y, z, rx: 2, ry: 1.5, c: sh2(c), o: -8.5 }, { t: 'ell', x, y, z, rx: 4.2, ry: 1.9, c, o: -8.4 }, { t: 'ell', x: x + dir * .08, y: y - .02, z: z + .01, rx: .7, ry: .7, c: '#1a1a22', flat: 1, o: -8.3 });
        return;
      }
      const w = a.r[0].length, amp = Math.max(0, sw.half - w / 2), per = 7 + (h % 6), ph = (h % 628) / 100, ang = t * 2 * Math.PI / per + ph;
      const z = sw.z[0] + (sw.z[1] - sw.z[0]) * (n > 1 ? i / (n - 1) : .5) + Math.sin(t * 1.6 + ph) * .05;
      out.push({ t: 'spr', x: f.W / 2, y: f.D / 2, z, dx: amp * Math.sin(ang), flip: Math.cos(ang) > 0, art: a, o: -8.9 + i * .01 });
    });
    return out;
  }
  function drawFish(it, p, z0) {
    const a = p.art, pal = a.pp || (a.pp = Object.fromEntries(Object.entries(a.p).map(([k, v]) => [k, P(v)])));
    const [cx, cy] = iso(it.x + p.x, it.y + p.y, p.z * ZU + z0);
    drawSprite((x, y, c) => put(layer, x, y, c), a.r, pal, Math.round(cx + p.dx - a.r[0].length / 2), Math.round(cy - a.r.length / 2), p.flip);
  }
  const sh2 = h => { const [r, g, b] = rgb(h); return '#' + [r, g, b].map(v => Math.round(v * .72).toString(16).padStart(2, '0')).join(''); };
  const isGround = p => !!p.flat && (p.z || 0) < .05;
  const isHigh = p => p.t === 'ell' || p.t === 'spr' ? !p.flat && (p.z || 0) > .15 : (p.z || 0) + (p.h || 0) > .09;
  const hasHigh = k => FUR[k].layer === 'rug' && (FUR[k]._hi ??= FUR[k].parts.some(isHigh));
  function drawItem(it0, mode) {
    const it = it0.e ? ((it0.r || 0) % 2 ? { ...it0, x: it0.x - .5 } : { ...it0, y: it0.y - .5 }) : it0;
    const z0 = (it.z0 || 0) * ZU;
    if (FUR[it.k].spr) return drawSpr(it, FUR[it.k]);
    const fd = FUR[it.k].tank && !it.demo ? { ...FUR[it.k], parts: [...FUR[it.k].parts.filter(p => p.o !== -15), ...tankFish(FUR[it.k], it.f || [])] } : FUR[it.k].wellParts && wellInfo ? { ...FUR[it.k], parts: FUR[it.k].wellParts(wellInfo) } : FUR[it.k];
    const sw = swayT != null && FUR[it.k].sway, ph = sw ? (it.x * 7 + it.y * 13) % 10 : 0, amp = sw ? (env?.weather === 'wind' ? 1.6 : 1) : 0;
    const an = animT != null && FUR[it.k].anim, at = an ? animT / 1000 / an.per + (it.x * 3 + it.y * 5) / 17 : 0;
    for (const p of rotParts(fd, it.r || 0)) {
      gPart = isGround(p) ? 1 : 0;
      if (mode === 'lo' || mode === 'hi') { if ((mode === 'hi') !== isHigh(p)) continue; } else if (mode && (mode === 'g') !== isGround(p)) continue;
      if (an && p.an) { const s = Math.sin(2 * Math.PI * (at + (p.an[2] || 0))); p.z += p.an[0] * s; if (p.an[1]) p.h = Math.max(.01, p.h + p.an[1] * s); }
      shx = sw && p.z >= sw.from && (sw.to == null || p.z <= sw.to) ? Math.round(amp * (p.z - sw.from >= .6 ? 2 : 1) * Math.sin(swayT / 3000 * 2 * Math.PI + ph)) : 0;
      if (p.t === 'spr') { drawFish(it, p, z0); continue; }
      if (p.t === 'ell') { const [cx, cy] = iso(it.x + p.x, it.y + p.y, p.z * ZU + z0); if (p.dith) fillEllDith(layer, cx, cy, p.rx, p.ry, P(p.c), p.dith); else fillEll(layer, cx, cy, p.rx, p.ry, P(p.c)); if (!p.flat && !p.dith) fillEll(layer, cx - p.rx * .3, cy - p.ry * .35, Math.max(1, p.rx * .35), Math.max(1, p.ry * .3), sh(p.c, 1.14)); }
      else { alphaK = p.a || 0; drawBox(it.x, it.y, p, z0); alphaK = 0; if (p.view) drawView(it.x, it.y, p, z0); }
    }
    gPart = 0;
    shx = 0;
  }
  const DEPTH = new WeakMap();
  const topOf = (b, p) => p.x >= b.x - 1e-6 && p.x <= b.x + b.w + 1e-6 && p.y >= b.y - 1e-6 && p.y <= b.y + b.d + 1e-6 && (p.z || 0) >= b.z + b.h - .03 && (p.z || 0) <= b.z + b.h + .15;
  function depthSort(list) {
    const boxes = [], idx = new Map(); list.forEach((p, i) => { if (p.t === 'box' && !p.flat) { idx.set(p, boxes.length); boxes.push(p); } });
    const n = boxes.length; if (n < 3 || n > 400) return list;
    const groups = boxes.map(b => [b]), lead = [];
    const behind = (b, p) => (p.y < b.y - 1e-6 && p.x >= b.x - 1e-6 && p.x <= b.x + b.w + 1e-6) || (p.x < b.x - 1e-6 && p.y >= b.y - 1e-6 && p.y <= b.y + b.d + 1e-6);
    const holds = (b, p) => p.x >= b.x - .05 && p.x <= b.x + b.w + .05 && p.y >= b.y - .05 && p.y <= b.y + b.d + .05 && (p.z || 0) >= b.z - .05 && (p.z || 0) <= b.z + b.h + .08;
    list.forEach((p, i) => {
      if (idx.has(p)) return;
      let g = -1; const px = p.t === 'box' ? { x: p.x + p.w / 2, y: p.y + p.d / 2, z: p.z } : p;
      for (let k = 0; k < i; k++) if (idx.has(list[k]) && holds(list[k], px)) g = idx.get(list[k]);
      if (g < 0 && p.t !== 'box' && !p.flat) { let tz = -1; for (const b of boxes) if (topOf(b, p) && b.z + b.h > tz) { tz = b.z + b.h; g = idx.get(b); } }
      if (p.t !== 'box' && !p.flat && boxes.some(b => holds(b, px) && behind(b, px))) { lead.push(p); return; }
      if (g < 0) for (let k = i - 1; k >= 0; k--) if (idx.has(list[k])) { g = idx.get(list[k]); break; }
      if (g < 0 && !p.flat) for (let k = list.length - 1; k > i; k--) if (idx.has(list[k]) && holds(list[k], px)) g = idx.get(list[k]);
      if (g < 0) lead.push(p); else groups[g].push(p);
    });
    const hl = boxes.map(boxHull), after = boxes.map(() => []), deg = new Array(n).fill(0);
    const ahead = (b, a) => b.x >= a.x + a.w - 1e-6 || b.y >= a.y + a.d - 1e-6 || b.z >= a.z + a.h - 1e-6;
    for (let i = 0; i < n; i++) for (let j = i + 1; j < n; j++) {
      const fi = ahead(boxes[i], boxes[j]), fj = ahead(boxes[j], boxes[i]); if (fi === fj || !hullsMeet(hl[i], hl[j])) continue;
      if (fi) { after[j].push(i); deg[i]++; } else { after[i].push(j); deg[j]++; }
    }
    const out = [...lead], done = new Array(n).fill(false);
    for (let k = 0; k < n; k++) { let pick = -1; for (let i = 0; i < n; i++) if (!done[i] && deg[i] === 0) { pick = i; break; } if (pick < 0) for (let i = 0; i < n; i++) if (!done[i] && (pick < 0 || deg[i] < deg[pick])) pick = i; done[pick] = true; out.push(...groups[pick]); for (const j of after[pick]) deg[j]--; }
    return out;
  }
  function boxHull(p) {
    const pts = []; for (const dx of [0, p.w]) for (const dy of [0, p.d]) for (const dz of [0, p.h]) { const x = p.x + dx, y = p.y + dy; pts.push([(x - y) * TW / 2, (x + y) * TH / 2 - (p.z + dz) * ZU]); }
    pts.sort((a, b) => a[0] - b[0] || a[1] - b[1]);
    const cr = (o, a, b) => (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]), lo = [], up = [];
    for (const q of pts) { while (lo.length >= 2 && cr(lo[lo.length - 2], lo[lo.length - 1], q) <= 0) lo.pop(); lo.push(q); }
    for (let i = pts.length - 1; i >= 0; i--) { const q = pts[i]; while (up.length >= 2 && cr(up[up.length - 2], up[up.length - 1], q) <= 0) up.pop(); up.push(q); }
    return lo.slice(0, -1).concat(up.slice(0, -1));
  }
  function hullsMeet(a, b) {
    for (const h of [a, b]) for (let i = 0; i < h.length; i++) {
      const p = h[i], q = h[(i + 1) % h.length], nx = q[1] - p[1], ny = p[0] - q[0];
      let a0 = Infinity, a1 = -Infinity, b0 = Infinity, b1 = -Infinity;
      for (const v of a) { const d = v[0] * nx + v[1] * ny; a0 = Math.min(a0, d); a1 = Math.max(a1, d); }
      for (const v of b) { const d = v[0] * nx + v[1] * ny; b0 = Math.min(b0, d); b1 = Math.max(b1, d); }
      if (Math.min(a1, b1) - Math.max(a0, b0) < .1 * (Math.hypot(nx, ny) || 1)) return false;
    }
    return true;
  }
  function drawView(gx, gy, p, z0) {
    const x = gx + p.x, y = gy + p.y, z = p.z * ZU + z0, rows = Math.max(1, Math.round(p.h * ZU)), along = p.w >= p.d, cols = Math.max(1, Math.round((along ? p.w : p.d) * TW / 2));
    const [u0, u1] = p.su || [0, 1], tw = Math.round(cols / Math.max(.01, u1 - u0));
    for (let c = 0; c < cols; c++) {
      const f = (c + .5) / cols, [bx, by] = along ? iso(x + f * p.w, y + p.d, z) : iso(x + p.w, y + (1 - f) * p.d, z), u = u0 + f * (u1 - u0);
      for (let r = 0; r < rows; r++) { const ex = (f - .5) * 2, ey = ((r + .5) / rows - .5) * 2, dd = Math.hypot(ex, ey); if (p.round && dd > 1) continue; const ang = Math.atan2(ey, ex), rv = Math.abs((((ang / (Math.PI / 6)) % 1) + 1) % 1 - .5) < .14; const col = p.ring && dd > p.ringIn ? (rv && dd > (p.ringIn + 1) / 2 ? p.rivet || '#f0c868' : ey > .3 ? mix(p.ring, '#000000', .2) : p.ring) : (VIEWS[p.view] || viewPix)(u, (r + .5) / rows, Math.floor(u * tw), r, tw, rows, env); if (col) put(layer, Math.round(bx - .5), Math.floor(by) - r - 1, along ? P(col) : sh(col, .86)); }
    }
  }
  const wallPoly = (side, t, z, w, h) => side === 'R' ? [iso(t, 0, z), iso(t + w, 0, z), iso(t + w, 0, z + h), iso(t, 0, z + h)] : [iso(0, t, z), iso(0, t + w, z), iso(0, t + w, z + h), iso(0, t, z + h)];
  const glyphCache = {};
  function glyphs(text) {
    if (glyphCache[text]) return glyphCache[text];
    const c = document.createElement('canvas'); c.width = 40; c.height = 14; const g = c.getContext('2d');
    g.fillStyle = '#fff'; g.font = 'bold 11px serif'; g.textBaseline = 'middle'; g.textAlign = 'center'; g.fillText(text, 20, 7.5);
    const d = g.getImageData(0, 0, 40, 14).data, out = []; for (let y = 0; y < 14; y++) for (let x = 0; x < 40; x++) if (d[(y * 40 + x) * 4 + 3] > 140) out.push([x, y]);
    return glyphCache[text] = out;
  }
  function drawWallItem(it) {
    const d = WALL[it.k]; if (!d) return;
    const pane = env && d.pane, cols = pane ? (pane.cols || [pane.col]) : null;
    if (d.lift) {
      const dk = h => '#' + rgb(h).map(v => Math.round(v * .86).toString(16).padStart(2, '0')).join(''), R = it.side === 'R', rs = (d.rects || []).map((r, i) => ({ r, i, dp: d.lift[i]?.[0] || 0, rd: d.lift[i]?.[1] || 0 }));
      const ord = [...rs].sort((a, b) => a.dp - b.dp || a.i - b.i);
      const quad = (T, y, Z, w, h) => R ? [iso(T, y, Z), iso(T + w, y, Z), iso(T + w, y, Z + h), iso(T, y, Z + h)] : [iso(y, T, Z), iso(y, T + w, Z), iso(y, T + w, Z + h), iso(y, T, Z + h)];
      for (const o of ord) if (o.dp > .015) {
        const [t0, z0, w0, h0, col] = o.r, fp = R ? { x: t0, y: 0, w: w0, d: o.dp, z: (it.z + z0) / ZU, h: h0 / ZU, c: dk(col) } : { x: 0, y: t0, w: o.dp, d: w0, z: (it.z + z0) / ZU, h: h0 / ZU, c: dk(col) };
        drawBox(R ? it.t : 0, R ? 0 : it.t, fp, 0);
      }
      for (const o of ord) {
        const [t0, z0, w0, h0, col] = o.r, T = it.t + t0, Z = it.z + z0;
        if (!o.rd || w0 < .1) { fillPoly(layer, quad(T, o.dp, Z, w0, h0), P(col)); continue; }
        const nu = Math.max(2, Math.round(w0 * 16));
        for (let du = 0; du < nu; du++) { const u = (du + .5) / nu, k = .8 + .36 * Math.sin(Math.PI * Math.min(1, u * 1.12)) ** .6 + (Math.abs(u - .34) < .5 / nu + .02 ? .08 : 0); fillPoly(layer, quad(T + du * w0 / nu, o.dp, Z, w0 / nu + .001, h0), sh(col, k)); }
      }
      castShadow(it.side, 2);
      return;
    }
    if (d.parts) {
      for (const q of [...d.parts].sort((a, b) => (a.top || 0) * 1e3 - (b.top || 0) * 1e3 + (a.y || 0) + (a.t === 'ell' ? 0 : (a.d || 0)) / 2 - (b.y || 0) - (b.t === 'ell' ? 0 : (b.d || 0)) / 2)) {
        const R = it.side === 'R', z = (it.z + (q.z || 0)) / ZU;
        if (q.t === 'rev') { revBody(it, q, R); continue; }
        if (q.t === 'flat') { for (const [t0, z0, w0, h0, col] of q.rects) { const T = it.t + t0, Z = it.z + z0, y = q.y; fillPoly(layer, R ? [iso(T, y, Z), iso(T + w0, y, Z), iso(T + w0, y, Z + h0), iso(T, y, Z + h0)] : [iso(y, T, Z), iso(y, T + w0, Z), iso(y, T + w0, Z + h0), iso(y, T, Z + h0)], P(col)); } continue; }
        if (q.t === 'ell') { const [cx, cy] = R ? iso(it.t + q.x, q.y || 0, z * ZU) : iso(q.y || 0, it.t + q.x, z * ZU); fillEll(layer, cx, cy, q.rx, q.ry, P(q.c)); continue; }
        const fp = R ? { x: q.x, y: q.y || 0, w: q.w, d: q.d, h: q.h / ZU, z, c: q.c } : { x: q.y || 0, y: q.x, w: q.d, d: q.w, h: q.h / ZU, z, c: q.c };
        drawBox(R ? it.t : 0, R ? 0 : it.t, fp, 0);
      }
      castShadow(it.side, 2);
      return;
    }
    const round = d.round ?? ROUND_CATS.has(d.cat);
    for (const [t0, z0, w0, h0, col] of d.rects || []) {
      if (round && w0 >= .12 && h0 >= 2 && (!pane || !cols.includes(col))) {
        const nu = Math.max(2, Math.round(w0 * 16));
        for (let du = 0; du < nu; du++) {
          const u = (du + .5) / nu, sx = it.side === 'R' ? u : 1 - u, k = 1.14 - .42 * sx ** 1.6 - (du === 0 || du === nu - 1 ? .06 : 0);
          fillPoly(layer, wallPoly(it.side, it.t + t0 + du * w0 / nu, it.z + z0, w0 / nu + .001, h0), sh(col, k));
        }
        if (h0 >= 4) fillPoly(layer, wallPoly(it.side, it.t + t0 + w0 * .08, it.z + z0 + h0 - 1, w0 * .84, 1), sh(col, 1.18));
        continue;
      }
      if (!pane || !cols.includes(col)) { fillPoly(layer, wallPoly(it.side, it.t + t0, it.z + z0, w0, h0), P(col)); continue; }
      const u0 = Math.round(t0 * 16), nu = Math.max(1, Math.round(w0 * 16)), nz = Math.max(1, Math.round(h0));
      for (let du = 0; du < nu; du++) for (let dz = 0; dz < nz; dz++) {
        const X = u0 + du, Z = Math.round(z0) + dz, c = panePix(pane, col, X, Z, env, pane.kind === 'paper' ? paneBox(d, cols) : null);
        fillPoly(layer, wallPoly(it.side, it.t + X / 16, it.z + Z, 1 / 16, 1), P(c));
      }
    }
    const pic = d.portrait ? portraitPic(d.portrait) : d.frame && it.d != null ? pics[it.d] : null;
    if ((pic?.px || pic?.rgb) && d.paper) {
      const [pw, ph] = pic.rgb ? [pic.w, pic.h] : dimsOf(pic.s), top = it.z + d.paper[1] + ph;
      for (let v = 0; v < ph; v++) for (let u = 0; u < pw; u++) {
        const col = pic.rgb ? pic.rgb[v * pw + u] : (c => !c || c === '.' ? null : palOf(pic)[parseInt(c, 32)] || '#000000')(pic.px[v * pw + u]); if (!col) continue;
        const t = it.t + d.paper[0] + (it.side === 'R' ? u : pw - 1 - u) / 16;
        fillPoly(layer, wallPoly(it.side, t, top - v - 1, 1 / 16, 1), P(col));
      }
    }
    if (d.text) {
      const [ox, oy] = it.side === 'R' ? iso(it.t + d.w / 2, 0, it.z + d.h / 2) : iso(0, it.t + d.w / 2, it.z + d.h / 2); const s = it.side === 'R' ? .5 : -.5;
      for (const [gx, gy] of glyphs(d.text[0])) { const u = gx - 20, v = gy - 7; put(layer, ox + u, oy + v + u * s, P(d.text[1] || '#d8b25a')); }
    }
    castShadow(it.side, d.depth ?? WALL_DEPTH[d.cat] ?? 1);
  }
  function revBody(it, q, R) {
    const pr = q.prof, zA = pr[0][0], zB = pr[pr.length - 1][0];
    const rAt = z => { for (let i = 1; i < pr.length; i++) if (z <= pr[i][0]) { const [z0, r0] = pr[i - 1], [z1, r1] = pr[i], f = (z - z0) / (z1 - z0 || 1); return r0 + (r1 - r0) * (q.ease ? (1 - Math.cos(f * Math.PI)) / 2 : f); } return pr[pr.length - 1][1]; };
    const colAt = z => { let c = q.c; for (const [zb, cb] of q.bands || []) if (z >= zb) c = cb; for (const [zr, cr] of q.ribs || []) if (Math.abs(z - zr) < .5) c = cr; return c; };
    const tone = u => u < -.62 ? .9 : u < -.2 ? 1.12 : u < .3 ? 1 : u < .72 ? .84 : .68;
    for (let z = zA; z <= zB; z += 1) {
      const r = rAt(z); if (r <= .003) continue;
      const Z = it.z + z, [cx, cy] = R ? iso(it.t + q.x, q.y ?? r, Z) : iso(q.y ?? r, it.t + q.x, Z), rx = r * TW * .7071, ry = r * TH * .7071, top = z > zB - 1, c0 = colAt(z);
      for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) { const dy = (y + .5 - cy) / ry; if (Math.abs(dy) > 1) continue; const dx = rx * Math.sqrt(1 - dy * dy);
        for (let x = Math.ceil(cx - dx - .5); x <= Math.floor(cx + dx - .5); x++) {
          const u = (x + .5 - cx) / Math.max(rx, .5); let c = c0;
          if (q.win?.c && z >= q.win.z0 && z <= q.win.z1 && (R ? u > -.6 && u < .3 : u > -.3 && u < .6)) { const w = q.win, mid = (w.z0 + w.z1) / 2, inner = Math.abs(z - mid) < (w.z1 - w.z0) * .3 && Math.abs(u - (R ? -.15 : .15)) < .22; c = inner && w.c2 ? w.c2 : w.c; put(layer, x, y, P(c)); continue; }
          put(layer, x, y, sh(c, top ? 1.12 : tone(u)));
        } }
      if (top && q.hollow && r > .05) { fillEll(layer, cx, cy + .3, rx * .74, ry * .66, P(q.hollow)); fillEll(layer, cx + rx * .12, cy + ry * .25, rx * .4, ry * .3, sh(q.hollow, 1.25)); }
    }
  }
  function castShadow(side, n) {
    if (!n || bb[2] < 0) return;
    const x0 = Math.max(0, bb[0]), y0 = Math.max(0, bb[1]), x1 = Math.min(W - 1, bb[2]), y1 = Math.min(H - 1, bb[3]), dx = side === 'R' ? 1 : -1, add = [];
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (layer[y * W + x]) for (let k = 1; k <= n; k++) {
      const X = x + dx * k, Y = y + k; if (X < 0 || Y < 0 || X >= W || Y >= H) continue; const i = Y * W + X; if (!layer[i]) add.push(i);
    }
    for (const i of new Set(add)) { const c = main[i], f = .8; main[i] = pack(Math.round((c & 255) * f), Math.round((c >> 8 & 255) * f), Math.round((c >> 16 & 255) * f)); }
  }


  function background(st, bgCol) {
    const pp = PAPER[st.paper] || Object.values(PAPER)[0], gg = GROUND[st.ground] || Object.values(GROUND)[0];
    const ga = P(gg.a), gb = P(gg.b), gd = sh(gg.a, .78), gl = sh(gg.a, 1.1);
    const wc = [P(pp.c), sh(pp.c, .84)], wl = [P(pp.l), sh(pp.l, .84)], wd = [sh(pp.c, .7), sh(pp.c, .6)];
    const BG = P(bgCol || '#1b1d24'), dark = '#553420';
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const i = y * W + x, px = x + .5, py = y + .5; ids[i] = -1;
      const a = (px - O.x) / (TW / 2), b = (py - O.y) / (TH / 2), gx = (a + b) / 2, gy = (b - a) / 2;
      if (gx >= 0 && gy >= 0 && gx < N && gy < N) { main[i] = floorPix(gg, gx, gy, ga, gb, gd, gl, x, y); continue; }
      if (gx >= 0 && gy >= 0 && (gx < N + .5 && gy < N + .5) && (gx >= N || gy >= N)) { const e = gx >= N ? iso(N, gy)[1] : iso(gx, N)[1]; if (py - e < 6 && py > e) { main[i] = gx >= N ? sh(gg.a, .42) : sh(gg.a, .55); continue; } }
      let side = -1, t = 0, z = 0;
      if (px < O.x) { t = (O.x - px) / (TW / 2); z = O.y + t * TH / 2 - py; side = 1; } else { t = (px - O.x) / (TW / 2); z = O.y + t * TH / 2 - py; side = 0; }
      if (t >= 0 && t <= N && z >= 0 && z <= WALLH) { main[i] = wallPix(pp, side, t, z, wc, wl, wd, x, y, dark); continue; }
      main[i] = BG;
    }
  }
  function floorPix(gg, gx, gy, ga, gb, gd, gl, x, y) {
    const u = gx % 1, v = gy % 1, tx = Math.floor(gx), ty = Math.floor(gy);
    if (FLOOR_PAT[gg.pat]) return FLOOR_PAT[gg.pat](gg, gx, gy, u, v, x, y, ga, gb, gd, gl);
    switch (gg.pat) {
      case 'plank': { const pl = Math.floor(gy * 3), pv = (gy * 3) % 1; if (pv < .1) return gd; if (((gx + pl * .73) % 2.5) < .05) return gd; return pl % 2 ? gb : (hash(x >> 1, y) < .1 ? gl : ga); }
      case 'mat': { const mat = (tx + ty) % 2, w = mat ? u : v; if (u < .05 || v < .05 || u > .95 || v > .95) return sh(gg.a, .62); return Math.floor(w * 10) % 2 ? gb : ga; }
      case 'stone': if (u < .07 || v < .07) return sh(gg.a, .6); return hash(tx, ty) < .5 ? ga : gb;
      case 'check': if (u < .04 || v < .04) return gd; return ((Math.floor(gx * 2) + Math.floor(gy * 2)) % 2) ? gb : ga;
      case 'herring': { const k = Math.floor(gx * 2 + gy * 2) % 2; if (((gx * 2 - gy * 2) % 1 + 1) % 1 < .08) return gd; return k ? gb : ga; }
      case 'slat': { const sv = (gx * 6) % 1; if (sv < .12) return gd; return Math.floor(gx * 6) % 2 ? gb : (hash(x, y >> 1) < .08 ? gl : ga); }
      case 'cobble': { const cx = Math.floor(gx * 2 + (Math.floor(gy * 2) % 2) * .5), cy = Math.floor(gy * 2), cu = (gx * 2 + (cy % 2) * .5) % 1, cv = (gy * 2) % 1; if (cu < .08 || cv < .08) return sh(gg.a, .58); return hash(cx, cy) < .4 ? gb : hash(cx + 7, cy) < .2 ? gl : ga; }
      case 'wanja': { const qx = Math.floor(gx * 4) % 4, qy = Math.floor(gy * 4) % 4, line = (qy === 0 && qx !== 3) || (qx === 0 && qy !== 0 && qy !== 3) || (qy === 2 && qx >= 1 && qx !== 3) || (qx === 2 && qy === 1); if (u < .04 || v < .04) return gd; return line ? gd : (tx + ty) % 2 ? gb : ga; }
      case 'vortex': { const cx = (gx % 2) - 1, cy = (gy % 2) - 1, r = Math.hypot(cx, cy), f = ((Math.atan2(cy, cx) / (Math.PI * 2) + r * 1.5) % 1 + 1) % 1, ac = gg.c || '#4f9aa6'; if (r < .12) return sh(ac, 1.25); if (r < .86) { if (f < .17) return P(ac); if (f < .24) return sh(ac, .62); return f > .6 ? gb : ga; } if (r < .92) return sh(ac, .5); const pl = Math.floor(gy * 3); if ((gy * 3) % 1 < .1 || ((gx + pl * .73) % 2.5) < .05) return gd; return pl % 2 ? gb : (hash(x >> 1, y) < .08 ? gl : ga); }
      default: if (u < .05 || v < .05) return gd; return (tx + ty) % 2 ? gb : (hash(x, y) < .06 ? gl : ga);
    }
  }
  function wallPix(pp, side, t, z, wc, wl, wd, x, y, dark) {
    if (z < 4) return side ? sh(dark, .85) : P(dark);
    if (z > WALLH - 3) return side ? sh(dark, .7) : sh(dark, .85);
    if (WALL_PAT[pp.pat]) return WALL_PAT[pp.pat](pp, side, t, z, wc, wl, wd, x, y);
    switch (pp.pat) {
      case 'stripe': { const s = (t * 4) % 1; if (s < .14) return wd[side]; if ((z % 19) < 1.2) return wd[side]; return Math.floor(t * 4) % 2 ? wl[side] : wc[side]; }
      case 'dan': if (z > WALLH - 15) { const dot = Math.hypot(((t % 1) - .5) * TW / 2, (z - (WALLH - 9)) * .9); return dot < 3 ? (side ? sh('#9a3326', .84) : P('#9a3326')) : (side ? sh('#3a7c6d', .84) : P('#3a7c6d')); } if (z > WALLH - 17) return P('#d8b25a'); return hash(x, y) < .04 ? wl[side] : wc[side];
      case 'lattice': { const q = ((t * 3) + z / 10) % 2, r = ((t * 3) - z / 10 + 40) % 2; return (q < .08 || r < .08) ? wl[side] : wc[side]; }
      case 'cloud': { const c = Math.hypot(((t * 2) % 1 - .5) * 10, ((z / 14) % 1 - .5) * 6); return c < 1.6 || (c > 2.4 && c < 2.9) ? wl[side] : wc[side]; }
      case 'brick': { const row = Math.floor(z / 7), off = row % 2 ? .25 : 0; if (z % 7 < 1 || ((t * 2 + off) % 1) < .06) return wd[side]; return hash(Math.floor(t * 2 + off), row) < .3 ? wl[side] : wc[side]; }
      case 'plaster': { if (z > WALLH - 8 && z <= WALLH - 6) return wd[side]; const h = hash(Math.floor(t * 9), Math.floor(z / 5)); if (hash(x, y) < .05) return wd[side]; return h < .3 ? wl[side] : wc[side]; }
      case 'saekdong': { const band = Math.floor((z - 4) / 6) % 5, cols = ['#c8382e', '#e8a53a', '#3f8a5a', '#3f6fb5', '#e6d8bc']; if (z < WALLH - 34) return hash(x, y) < .04 ? wl[side] : wc[side]; return side ? sh(cols[band], .84) : P(cols[band]); }
      case 'wave': { const wv = Math.sin(t * Math.PI * 4) * 2.2, r = ((z + wv) % 9 + 9) % 9; return r < 1.4 ? wl[side] : r < 2.2 ? wd[side] : wc[side]; }
      case 'blossom': { const row = Math.floor(z / 14), off = row % 2 ? .5 : 0, fx = (t * 1.2 + off) % 1, fz = (z / 14) % 1, dx = (fx - .5) * 13, dz = (fz - .5) * 14, d = Math.hypot(dx, dz), a = Math.atan2(dz, dx); if (d < 1.3) return side ? sh('#f2d06a', .84) : P('#f2d06a'); if (d < 4.2 && (d < 2.4 || Math.cos(5 * a) > -.2)) return side ? sh('#e58fa8', .84) : P('#e58fa8'); if (Math.abs(dz - dx * .9 - 5) < .7 && d > 4.2 && d < 8) return wd[side]; return hash(x, y) < .03 ? wl[side] : wc[side]; }
      case 'vortex': { if (z < 13) { const wv = Math.sin(t * Math.PI * 3) * 1.6, r = ((z + wv) % 6.5 + 6.5) % 6.5; return r < 1.1 ? wl[side] : r < 1.9 ? wd[side] : wc[side]; } const row = Math.floor((z - 13) / 22), off = row % 2 ? .5 : 0, lx = (((t + off) % 1) - .5) * 16, lz = ((z - 13) % 22) - 11, r = Math.hypot(lx, lz), f = ((Math.atan2(lz, lx) / (Math.PI * 2) + r / 4.6) % 1 + 1) % 1; if (r < 9) { if (r < 1.2) return side ? sh(pp.l, 1.05) : sh(pp.l, 1.25); if (f < .2) return wl[side]; if (f < .27) return wd[side]; } return hash(x, y) < .035 ? wl[side] : wc[side]; }
      case 'changho': { const fc = pp.f || '#8a8274', fr = side ? sh(fc, .84) : P(fc); if ((t % 1) < .07 || ((z - 4) % 27) < 1.6) return side ? sh(fc, .7) : sh(fc, .85); if (((t * 3) % 1) < .09 || ((z - 4) % 9) < .9) return fr; return hash(Math.floor(t * 3), Math.floor((z - 4) / 9)) < .28 ? wl[side] : wc[side]; }
      default: if ((z % 16) < 1) return wl[side]; return hash(x, y) < .05 ? wl[side] : wc[side];
    }
  }
  function glow(it) {
    if (it.side) { const d = WALL[it.k], q = wallPoly(it.side, it.t, it.z, d.w, d.h), at = d.glowAt || [.5, .5]; const wq = wallPoly(it.side, 0, 0, N, WALLH), inW = (x, y) => { let s0 = 0; for (let i = 0; i < 4; i++) { const [ax, ay] = wq[i], [bx, by] = wq[(i + 1) % 4], c = (bx - ax) * (y - ay) - (by - ay) * (x - ax); if (c) { const g = Math.sign(c); if (s0 && g !== s0) return false; s0 = g; } } return true; }; return glowAt(q[3][0] + (q[2][0] - q[3][0]) * at[0], q[3][1] + (q[2][1] - q[3][1]) * at[0] + (q[0][1] - q[3][1]) * at[1], d, 1, 20, 20, inW); }
    const [w, d] = dims(it), [cx, cy] = iso(it.x + w / 2, it.y + d / 2), f = FUR[it.k];
    const pk = animT != null && f.anim?.glow ? .55 + .45 * Math.sin(2 * Math.PI * (animT / 1000 / f.anim.per + (it.x * 3 + it.y * 5) / 17)) : 1;
    glowAt(cx, cy, f, pk, 26, 13);
  }
  function glowAt(cx, cy, f, pk, RX, RY, keep) {
    const [gr, gg, gb] = f.glowC || [255, 196, 110];
    for (let y = Math.floor(cy - RY); y <= cy + RY; y++) for (let x = Math.floor(cx - RX); x <= cx + RX; x++) {
      if (x < 0 || y < 0 || x >= W || y >= H || (keep && !keep(x, y))) continue; const r = Math.hypot((x - cx) / RX, (y - cy) / RY); if (r > 1) continue;
      if (((x + y) & 1) && r > .55) continue; const i = y * W + x, c = main[i], k = (r > .55 ? .22 : .3) * pk;
      if (glowSep) { gsrc[i] = Math.max(gsrc[i], curPos); const a = gk[i], t = a + k - a * k, q = c2 => c2 * a * (1 - k) / t; const o = gc[i]; gc[i] = pack(Math.round(q(o & 255) + gr * k / t), Math.round(q(o >> 8 & 255) + gg * k / t), Math.round(q(o >> 16 & 255) + gb * k / t)); gk[i] = t; continue; }
      main[i] = pack(Math.round((c & 255) * (1 - k) + gr * k), Math.round((c >> 8 & 255) * (1 - k) + gg * k), Math.round((c >> 16 & 255) * (1 - k) + gb * k));
    }
  }
  function depthOrder(items, folk = []) {
    const rugs = items.filter(i => FUR[i.k]?.layer === 'rug'), surf = items.filter(i => FUR[i.k]?.layer === 'surface'), rest = items.filter(i => FUR[i.k] && !['rug', 'surface'].includes(FUR[i.k].layer));
    const box = i => i.draw ? [i.x + .2, i.y + .2, .6, .6] : i.e ? ((i.r || 0) % 2 ? [i.x, i.y, 0, dims(i)[1]] : [i.x, i.y, dims(i)[0], 0]) : [i.x, i.y, ...dims(i)];
    const key = i => { const [x, y, w, d] = box(i); return x + y + (w + d) / 2; };
    const over = i => !i.draw && FUR[i.k]?.over;
    const behind = (a, b) => { const [ax, ay, aw, ad] = box(a), [bx, by, bw, bd] = box(b); const meet = ax < bx + bw && bx < ax + aw && ay < by + bd && by < ay + ad; if (meet && over(b) !== over(a)) return !!over(b); const fa = ax + aw <= bx || ay + ad <= by, fb = bx + bw <= ax || by + bd <= ay; if (fa && !fb) return true; if (fb && !fa) return false; if (!a.draw !== !b.draw) return !a.draw; return key(a) < key(b); };
    const out = [], left = rest.concat(folk).sort((a, b) => key(a) - key(b));
    while (left.length) { const i = left.findIndex(a => !left.some(b => b !== a && behind(b, a))); out.push(left.splice(i < 0 ? 0 : i, 1)[0]); }
    for (const f of out.filter(o => o.draw && o.den)) { const j = out.indexOf(f.den); if (j < 0) continue; out.splice(out.indexOf(f), 1); out.splice(out.indexOf(f.den) + 1, 0, f); }
    for (const f of out.filter(o => o.draw && o.after)) { const j = out.indexOf(f.after); if (j < 0) continue; out.splice(out.indexOf(f), 1); out.splice(out.indexOf(f.after) + 1, 0, f); }
    for (const f of out.filter(o => o.draw && o.before)) { const j = out.indexOf(f.before); if (j < 0) continue; out.splice(out.indexOf(f), 1); out.splice(out.indexOf(f.before), 0, f); }
    for (const g of rugs.filter(i => FUR[i.k].bridge)) { const [gx, gy, gw, gd] = box(g); let j = -1; out.forEach((o, n) => { if (o.draw || !FUR[o.k]?.water) return; const [ox, oy, ow, od] = box(o); if (gx < ox + ow && ox < gx + gw && gy < oy + od && oy < gy + gd) j = n; }); if (j >= 0) { rugs.splice(rugs.indexOf(g), 1); out.splice(j + 1, 0, g); } }
    const res = rugs.slice();
    for (const it of out) { res.push(it); for (const s of surf) if (s.host === it) res.push(s); }
    for (const s of surf) if (!res.includes(s)) res.push(s);
    return res;
  }
  function hostOf(items, s) {
    for (const o of items) {
      const f = FUR[o.k]; if (!f?.top || o === s) continue; const [w, d] = dims(o);
      if (s.x >= o.x && s.y >= o.y && s.x < o.x + w && s.y < o.y + d) return o;
    }
    return null;
  }

  function denClip(den) {
    const f = FUR[den.k], [w, d] = dims(den), door = f && rotParts(f, den.r || 0).find(p => p.door);
    if (!door) return null;
    const cx = door.t === 'ell' ? door.x : door.x + door.w / 2, cy = door.t === 'ell' ? door.y : door.y + door.d / 2;
    if (door.t === 'ell') { if (cx + cy < (w + d) / 2) return null; const [ex, ey] = iso(den.x + door.x, den.y + door.y, door.z * ZU); return (x, y) => ((x - ex) / door.rx) ** 2 + ((y - ey) / door.ry) ** 2 <= 1; }
    const thinX = door.w < door.d;
    if (thinX ? cx < w / 2 : cy < d / 2) return null;
    const X = den.x + door.x, Y = den.y + door.y, z0 = (door.z || 0) * ZU, z1 = z0 + door.h * ZU;
    const q = thinX ? [iso(X + door.w, Y, z1), iso(X + door.w, Y + door.d, z1), iso(X + door.w, Y + door.d, z0), iso(X + door.w, Y, z0)] : [iso(X, Y + door.d, z1), iso(X + door.w, Y + door.d, z1), iso(X + door.w, Y + door.d, z0), iso(X, Y + door.d, z0)];
    return (x, y) => { let s0 = 0; for (let i = 0; i < 4; i++) { const [ax, ay] = q[i], [bx, by] = q[(i + 1) % 4], c = (bx - ax) * (y - ay) - (by - ay) * (x - ax); if (c !== 0) { const sg = Math.sign(c); if (s0 && sg !== s0) return false; s0 = sg; } } return true; };
  }
  let drawn = [];
  const folk = new Uint8Array(W * H), gk = new Float32Array(W * H), gc = new Uint32Array(W * H), gsrc = new Int32Array(W * H);
  let curPos = -1;
  let glowSep = false;
  function render(st, opts = {}) {
    background(st, opts.bg); drawn = []; pics = opts.drawings || {}; env = opts.env || null; wellInfo = opts.well || null; swayT = opts.sway ?? null; animT = opts.anim ?? null; VT = animT || 0;
    glowSep = !!opts.glowSep; gk.fill(0); gsrc.fill(-1); curPos = -1;
    if (opts.glow !== false) for (const w of st.wall || []) if (WALL[w.k]?.glow) glow(w);
    curPos = 0;
    for (const it of st.wall || []) {
      begin(); drawWallItem(it); drawn.push(it); commit(drawn.length - 1);
      if (opts.sel === it) { const d = WALL[it.k]; const p = wallPoly(it.side, it.t, it.z, d.w, d.h); const col = opts.bad ? P('#e05a4c') : P('#d8b25a'); for (let k = 0; k < 4; k++) line(main, p[k], p[(k + 1) % 4], col, true); }
    }
    const items = (st.items || []).filter(i => FUR[i.k]);
    for (const s of items) if (FUR[s.k].layer === 'surface') { s.host = hostOf(items, s); s.z0 = s.host ? FUR[s.host.k].top : 0; }
    const order = depthOrder(items, (opts.pets || []).filter(p => p.draw));
    curPos = -1;
    const isGlow = it => !it.draw && (typeof FUR[it.k].glow === 'function' ? FUR[it.k].glow(wellInfo) : FUR[it.k].glow);
    if (opts.glow !== false) order.forEach((it, n) => { if (isGlow(it)) { curPos = n; glow(it); } });
    curPos = -1;
    folk.fill(0);
    const ctx = { put: (x, y, c) => { put(main, x, y, c); x |= 0; y |= 0; if (x >= 0 && y >= 0 && x < W && y < H) folk[y * W + x] = 1; }, iso, main, W, H };
    for (const it of order) if (!it.draw && FUR[it.k].over && !FUR[it.k].spr) { begin(); drawItem(it, 'g'); commit(-1, false); }
    for (const [n, it] of order.entries()) {
      curPos = isGlow(it) ? -1 : n;
      if (it.draw && it.den) { const inside = denClip(it.den); it.draw(inside ? { ...ctx, free: ctx.put, put: (x, y, c) => { if (inside(x + .5, y + .5)) ctx.put(x, y, c); } } : { ...ctx, free: ctx.put, put: () => {} }); continue; }
      if (it.draw) { it.draw(ctx); if (it.over && FUR[it.over.k]) { begin(); drawItem(it.over); commit(drawn.indexOf(it.over.src)); } continue; }
      const selFoot = opts.sel === it && !it.e && footOneR(FUR[it.k], it.r || 0), selDraw = () => { if (opts.sel === it) { const one = !it.e && footOneR(FUR[it.k], it.r || 0), [w, d] = one ? [1, 1] : dims(it), ox = (it.e && (it.r || 0) % 2 ? -.5 : 0) + (one ? one[0] : 0), oy = (it.e && !((it.r || 0) % 2) ? -.5 : 0) + (one ? one[1] : 0), q = [iso(it.x + ox, it.y + oy), iso(it.x + ox + w, it.y + oy), iso(it.x + ox + w, it.y + oy + d), iso(it.x + ox, it.y + oy + d)], col = opts.bad ? P('#e05a4c') : P('#d8b25a'); for (let k = 0; k < 4; k++) line(main, q[k], q[(k + 1) % 4], col, true); } };
      if (!selFoot) selDraw();
      if (hasHigh(it.k)) { begin(); drawItem(it, 'lo'); drawn.push(it); commit(drawn.length - 1, false); begin(); drawItem(it, 'hi'); commit(drawn.length - 1); }
      else { begin(); drawItem(it, FUR[it.k].over && !FUR[it.k].spr ? 'r' : undefined); drawn.push(it); commit(drawn.length - 1, FUR[it.k].layer !== 'rug'); }
      if (selFoot) selDraw();
    }
    return new ImageData(new Uint8ClampedArray(main.buffer.slice(0)), W, H);
  }
  const hit = (bx, by) => { const i = Math.floor(by) * W + Math.floor(bx); return i >= 0 && i < W * H && ids[i] >= 0 ? drawn[ids[i]] : null; };
  const toGrid = (sx, sy) => { const a = (sx - O.x) / (TW / 2), b = (sy - O.y) / (TH / 2); return [(a + b) / 2, (b - a) / 2]; };
  const thumbs = {};
  function thumb(k, r = 0) {
    const tk = r ? k + '@' + r : k; if (thumbs[tk]) return thumbs[tk];
    const keep = main.slice(), keepIds = ids.slice(), keepEnv = env, keepSw = swayT, keepAn = animT; main.fill(0); env = null; swayT = null; animT = null;
    if (FUR[k] && hasHigh(k)) { begin(); drawItem({ k, x: 1, y: 1, r, demo: 1 }, 'lo'); commit(0, false); const b0 = bb.slice(); begin(); drawItem({ k, x: 1, y: 1, r, demo: 1 }, 'hi'); commit(0); bb = [Math.min(b0[0], bb[0]), Math.min(b0[1], bb[1]), Math.max(b0[2], bb[2]), Math.max(b0[3], bb[3])]; }
    else { begin(); if (FUR[k]) drawItem({ k, x: 1, y: 1, r, demo: 1 }); else drawWallItem({ k, side: 'R', t: 2, z: 20 }); commit(0, FUR[k]?.layer !== 'rug'); }
    const box = bb.slice(), w = box[2] - box[0] + 1, h = box[3] - box[1] + 1, c = document.createElement('canvas'); c.width = Math.max(1, w); c.height = Math.max(1, h);
    const img = new ImageData(c.width, c.height); const v = new Uint32Array(img.data.buffer); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) v[y * w + x] = main[(y + box[1]) * W + x + box[0]];
    c.getContext('2d').putImageData(img, 0, 0); main.set(keep); ids.set(keepIds); env = keepEnv; swayT = keepSw; animT = keepAn;
    return thumbs[tk] = c.toDataURL();
  }
  return { N, W, H, O, iso, dims, render, hit, toGrid, thumb, wallPoly, folk, ids, gk, gc, itemAt: i => (i >= 0 ? drawn[i] || null : null) };
}

export function drawSprite(put, rows, pal, x0, y0, flip = false) {
  const w = rows[0].length;
  for (let y = 0; y < rows.length; y++) for (let x = 0; x < w; x++) { const ch = rows[y][flip ? w - 1 - x : x]; if (ch !== '.' && pal[ch] != null) put(x0 + x, y0 + y, pal[ch]); }
}

const fishIcons = {};
export function fishIcon(id) {
  const a = FISH_ART[id]; if (!a) return '';
  if (!fishIcons[id]) {
    const w = a.r[0].length, h = a.r.length, c = document.createElement('canvas'); c.width = w; c.height = h;
    const g = c.getContext('2d');
    a.r.forEach((row, y) => [...row].forEach((ch, x) => { if (ch !== '.' && a.p[ch]) { g.fillStyle = a.p[ch]; g.fillRect(x, y, 1, 1); } }));
    fishIcons[id] = `<img class="fish-ic" src="${c.toDataURL()}" width="${w * 2}" height="${h * 2}" alt="">`;
  }
  return fishIcons[id];
}
