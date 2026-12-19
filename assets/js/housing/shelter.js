import { makeRoom, pack, ZU } from './render.js';
import { drawScene, sceneTint, sceneLights, landOf } from './scenery.js';
import { drawAvatar } from './avatarsprite.js';
import { drawPet, drawEffect } from './petsprite.js';
import { SHELTER } from './shelter_furn.js';

export const N = 16, W = 1240, H = 860, OY = 230, CROP = { x: 80, y: 40, w: 1100, h: 760 };
const FUR = {}; for (const [k, v] of Object.entries(SHELTER)) FUR[k] = { grade: 3, layer: 'floor', cat: '쉼터', ...v };
const room = makeRoom(N, { FUR, WALL: {}, PAPER: { p: { name: 'p', c: '#888', l: '#999' } }, GROUND: { g: { name: 'g', a: '#7cb258', b: '#70a650' } }, topPad: 120 });
const L = [['b_trough', 1, 1], ['b_brush', 4, 1], ['b_stall1', 7, 1], ['b_stall2', 9, 1], ['b_stall3', 11, 1], ['b_stall4', 7, 3], ['b_stall5', 9, 3], ['b_stall6', 11, 3],
  ['b_tent1', 13, 1], ['b_tent2', 13, 4], ['b_fire', 3, 4], ['b_log', 5.36, 5.57], ['b_log', 3.50, 6.65], ['b_log', 1.64, 5.57], ['b_log', 1.64, 3.42], ['b_log', 3.50, 2.35], ['b_log', 5.36, 3.42],
  ['b_table', 8, 7], ['b_pyeong', 7, 12], ['b_scope', 15, 13], ['b_onsen', 11, 8], ['b_kinder', 0, 9], ['y_play_tub', 2, 13], ['y_straw_nest', 3, 13], ['y_yak_bed', 4, 12], ['b_ladder', 4, 15]];
const ITEMS = L.map(([k, x, y]) => ({ k, x, y, r: 0 }));
const LIT = { b_stall4: [1, 1, 22], b_table: [1, 1, 14], b_tent1: [1.6, 2.2, 6], b_tent2: [1.6, 2.2, 6] };
export const SPOTS = {
  head: [[2.6, 2.4], [1.4, 2.6], [3.2, 1.4], [2.2, 3.4]],
  brush: [[4.0, 1.05, .14], [4.6, 2.4], [5.6, 1.8], [5.2, 3.2]],
  fire: [[5.36, 5.57], [3.50, 6.65], [1.64, 5.57], [1.64, 3.42], [3.50, 2.35], [5.36, 3.42]],
  table: [[8.4, 8.2], [9.6, 8.2], [8.2, 6.4], [9.6, 6.4]],
  bench: [[7.17, 12.68], [8.24, 12.66]],
  onsen: [[12.5, 9.3], [13.8, 9], [15, 9.4], [12.8, 10.6], [14.1, 10.6], [15.2, 10.8]],
  rail: [[14.4, 13.4], [14.6, 14.6], [13.6, 13.8], [15.2, 15.2]],
  walk: [[9.8, 5.6], [8.4, 9.4], [10.2, 13.4], [2.4, 7.6], [10.4, 5.6], [11, 14.6], [7.4, 9.4], [11.4, 11.6]]
};
const KIDS = [[1.3, 10.3], [2.8, 11], [3.6, 10.2], [1.6, 12.1], [3.3, 12.2], [4.6, 14.6], [2.6, 14.7], [4.8, 11.2]];
let FREE = null;
function freeGrid() {
  if (FREE) return FREE;
  const bad = new Uint8Array(N * N);
  for (const [k, x, y] of L) { const d = SHELTER[k] || {}; for (let cx = Math.floor(x); cx < Math.ceil(x + (d.W || 1)); cx++) for (let cy = Math.floor(y); cy < Math.ceil(y + (d.D || 1)); cy++) if (cx >= 0 && cy >= 0 && cx < N && cy < N) bad[cy * N + cx] = 1; }
  return (FREE = { ok: (x, y) => x >= 0 && y >= 0 && x < N && y < N && !bad[y * N + x], cells: [...Array(N * N).keys()].filter(i => !bad[i]).map(i => [i % N, Math.floor(i / N)]) });
}
function nearFree(x, y) { const g = freeGrid(); let best = null, bd = 1e9; for (const c of g.cells) { const d = (c[0] - x) ** 2 + (c[1] - y) ** 2; if (d < bd) { bd = d; best = c; } } return best || [x, y]; }
function cellPath(sx, sy, tx, ty) {
  const g = freeGrid(), prev = new Map(), key = (x, y) => y * N + x, q = [[sx, sy]]; prev.set(key(sx, sy), null);
  while (q.length) { const [x, y] = q.shift(); if (x === tx && y === ty) break; for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + dx, ny = y + dy, k = key(nx, ny); if (g.ok(nx, ny) && !prev.has(k)) { prev.set(k, key(x, y)); q.push([nx, ny]); } } }
  if (!prev.has(key(tx, ty))) return null;
  const out = []; for (let k = key(tx, ty); k != null && k !== key(sx, sy); k = prev.get(k)) out.unshift([k % N, Math.floor(k / N)]);
  return out;
}
const KID_GO = [[1.3, 10.3], [2.8, 11], [3.6, 10.2], [4.8, 11.2], [1.6, 12.1], [2.2, 11.6], [3.8, 11.4]], KID_BED = [[3.5, 13.5], [4.5, 12.5], [2.5, 13.5]];
export function kidsInit(pets, old = []) {
  return pets.map((p, i) => { const o = old.find(k => k.p.pet === p.pet && k.p.owner === p.owner && !k.used); if (o) { o.used = true; o.p = p; return o; } const [x, y] = KIDS[i % KIDS.length]; return { p, x, y, path: [], st: 'idle', next: 'idle', wait: 8 + Math.random() * 40, f: Math.floor(Math.random() * 60), flip: i % 2 === 1 }; }).map(k => { delete k.used; return k; });
}
export function kidsTick(kids) {
  for (const k of kids) {
    k.f++;
    if (k.path.length) {
      const [tx, ty] = k.path[0], dx = tx - k.x, dy = ty - k.y, d = Math.hypot(dx, dy), sp = 0.045;
      if (d <= sp) { k.x = tx; k.y = ty; k.path.shift(); if (!k.path.length) { k.st = k.next; k.wait = k.st === 'sleep' ? 160 + Math.random() * 200 : 25 + Math.random() * 70; } }
      else { k.x += dx / d * sp; k.y += dy / d * sp; k.flip = (dx - dy) < 0; k.st = 'walk'; }
      continue;
    }
    if (--k.wait > 0) continue;
    const sleep = Math.random() < 0.15, list = sleep ? KID_BED : KID_GO, t = list[Math.floor(Math.random() * list.length)];
    k.path = [[t[0] + (Math.random() - .5) * .4, t[1] + (Math.random() - .5) * .4]]; k.next = sleep ? 'sleep' : 'idle';
  }
}
export function walkSync(spots, st) {
  const ids = new Set();
  for (const s of spots) {
    if (s.seat !== 'walk') continue;
    ids.add(s.f.id); let w = st.get(s.f.id);
    if (!w) { const [fx, fy] = nearFree(Math.round(s.x), Math.round(s.y)); w = { x: fx, y: fy, path: [], wait: 20 + Math.random() * 80, f: Math.floor(Math.random() * 60), flip: false, walking: false }; st.set(s.f.id, w); }
    s.wander = w; s.x = w.x; s.y = w.y; s.flip = w.flip;
  }
  for (const k of [...st.keys()]) if (!ids.has(k)) st.delete(k);
  return spots;
}
export function walkTick(spots, st) {
  let moved = false;
  for (const s of spots) {
    const w = s.wander; if (!w) continue; w.f++;
    if (w.path.length) {
      const [tx, ty] = w.path[0], dx = tx - w.x, dy = ty - w.y, d = Math.hypot(dx, dy), sp = 0.05;
      if (d <= sp) { w.x = tx; w.y = ty; w.path.shift(); if (!w.path.length) { w.walking = false; w.wait = 40 + Math.random() * 120; } }
      else { w.x += dx / d * sp; w.y += dy / d * sp; w.flip = (dx - dy) < 0; w.walking = true; }
      s.x = w.x; s.y = w.y; s.flip = w.flip; moved = true; continue;
    }
    if (--w.wait > 0) continue;
    const g = freeGrid(), cx = Math.round(w.x), cy = Math.round(w.y), near = g.cells.filter(([x, y]) => { const d = Math.abs(x - cx) + Math.abs(y - cy); return d >= 2 && d <= 6; }), t = near[Math.floor(Math.random() * near.length)];
    const path = t && cellPath(cx, cy, t[0], t[1]); if (path) w.path = path; else w.wait = 30;
  }
  return moved;
}
export function paintKids(ctx, phase, wx, kids, walk = []) {
  const tint = sceneTint(phase, wx, false), memo = new Map();
  ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height);
  const put = (x, y, v) => { let c = memo.get(v); if (!c) { const t = tint([v & 255, (v >>> 8) & 255, (v >>> 16) & 255]); c = `rgb(${Math.round(t[0])},${Math.round(t[1])},${Math.round(t[2])})`; memo.set(v, c); } ctx.fillStyle = c; ctx.fillRect(x, y, 1, 1); };
  const all = [...kids.map(k => ({ k, d: k.x + k.y })), ...walk.map(w => ({ w, d: w.x + w.y + 1 }))].sort((a, b) => a.d - b.d);
  for (const { k, w } of all) {
    if (w) { const [sx, sy] = iso(w.x + .5, w.y + .5), m = w.wander; drawAvatar(put, w.f.look, m.walking ? (Math.floor(m.f / 4) % 2 ? 'walk2' : 'walk') : (m.f % 90 < 3 ? 'blink' : 'stand'), Math.round(sx), Math.round(sy) + 4, !!m.flip, w.f.job); continue; }
    const [sx, sy] = iso(k.x, k.y), fr = k.st === 'walk' ? (Math.floor(k.f / 4) % 2 ? 'step' : 'idle') : k.st === 'sleep' ? 'sleep' : (k.f % 70 < 3 ? 'blink' : 'idle');
    drawPet(put, k.p.pet, !!k.p.adult, fr, Math.round(sx), Math.round(sy) + 2, k.flip, k.p.skin);
  }
}
export const iso = (gx, gy) => { const [sx, sy] = room.iso(gx, gy); return [sx + W / 2 - room.O.x - CROP.x, sy + OY - room.O.y - CROP.y]; };

let beastImg = null;
export async function loadBeast(src = 'assets/img/beast.png') {
  if (beastImg) return beastImg;
  beastImg = await new Promise((res, rej) => { const im = new Image(); im.onload = () => { const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const x = c.getContext('2d'); x.drawImage(im, 0, 0); res({ w: im.width, h: im.height, d: x.getImageData(0, 0, im.width, im.height).data, cx: 489, cy: 243 }); }; im.onerror = rej; im.src = src; });
  return beastImg;
}

const bgCache = new Map(); let bare = null;
function background(phase, wx, land = '') {
  const key = phase + '|' + wx + '|' + land; let bg = bgCache.get(key);
  if (!bg) { bg = drawScene(phase, wx, { w: W, h: H, N, ground: 'fur', fence: 'rail', gate: false, beast: true, img: beastImg, oy: OY, land }).d; bgCache.clear(); bgCache.set(key, bg); }
  return bg;
}

export function placeFolks(list, seatOf) {
  const used = {}, out = [];
  for (const f of [...list].sort((a, b) => String(a.id).localeCompare(String(b.id)))) {
    let seat = SPOTS[seatOf(f)] ? seatOf(f) : 'walk';
    if ((used[seat] ?? -1) + 1 >= SPOTS[seat].length && seat !== 'walk') seat = 'walk';
    const arr = SPOTS[seat], i = used[seat] = (used[seat] ?? -1) + 1;
    const [x, y, z = 0] = arr[i % arr.length], ring = Math.floor(i / arr.length), a = ring * 2.1;
    out.push({ f, seat, i, x: x + (ring ? Math.cos(a) * .7 : 0), y: y + (ring ? Math.sin(a) * .7 : 0), z: ring ? 0 : z });
  }
  return out;
}

const WTR = [pack(90, 176, 208), pack(168, 224, 240), pack(236, 246, 250)];
function bathe(put, p, X, Y) {
  const sink = 4, cut = Y + sink - 7, wet = (v, k) => pack(Math.round((v & 255) * (1 - k) + 90 * k), Math.round(((v >>> 8) & 255) * (1 - k) + 176 * k), Math.round(((v >>> 16) & 255) * (1 - k) + 208 * k));
  drawAvatar((x, y, v) => { if (y < cut - 3) put(x, y, v); else if (y < cut) put(x, y, wet(v, (y - cut + 4) * .16)); }, p.f.look, 'stand', X, Y + sink, !!p.flip, p.f.job);
  for (let dx = -12; dx <= 12; dx++) { const e = Math.abs(dx) / 12, dy = Math.round(Math.sqrt(1 - e * e) * 2.6); put(X + dx, cut - dy, dx % 3 === 0 ? WTR[2] : WTR[1]); put(X + dx, cut + dy, WTR[dx % 2 ? 0 : 1]); if (Math.abs(dx) < 10 && dx % 4 === 1) put(X + dx, cut, WTR[1]); }
  for (const dx of [-15, -14, 14, 15]) put(X + dx, cut + 1, WTR[1]);
}

export const LIE = { ang: 1.02, sub: 4, px: 3.6, lift: -12, shadow: [40, 28, 18], alpha: .6, blur: 3 };
let lieShade = null;
const lieCache = new Map();
export function lieSprite(look, job, k = LIE.px) {
  const key = JSON.stringify([look, job, k]);
  if (lieCache.has(key)) return lieCache.get(key);
  const m = new Map();
  let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity;
  drawAvatar((x, y, v) => { m.set(x + ',' + y, v); if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }, look, 'stand', 0, 0, false, job);
  const cu = (x0 + x1 + 1) / 2, cv = (y0 + y1 + 1) / 2, c = Math.cos(LIE.ang), s = Math.sin(LIE.ang), out = [];
  const R = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * k / 2) + 2;
  for (let sy = -R; sy <= R; sy++) for (let sx = -R; sx <= R; sx++) {
    const u = ((sx + .5) * c + (sy + .5) * s) / k, w = (-(sx + .5) * s + (sy + .5) * c) / k;
    const v = m.get(Math.floor(cu + u) + ',' + Math.floor(cv + w));
    if (v !== undefined) out.push([sx, sy, v]);
  }
  if (lieCache.size > 40) lieCache.clear();
  lieCache.set(key, out);
  return out;
}
export function paintLie(ctx, phase, wx, folks) {
  const S = LIE.sub, tint = sceneTint(phase, wx, true), memo = new Map();
  const col = v => { if (!memo.has(v)) { const t = tint([v & 255, (v >>> 8) & 255, (v >>> 16) & 255]); memo.set(v, `rgb(${t[0]},${t[1]},${t[2]})`); } return memo.get(v); };
  ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height);
  const sh = (() => { const t = tint(LIE.shadow); return `rgb(${t[0]},${t[1]},${t[2]})`; })();
  const W2 = ctx.canvas.width, H2 = ctx.canvas.height;
  if (!lieShade || lieShade.width !== W2 || lieShade.height !== H2) { lieShade = document.createElement('canvas'); lieShade.width = W2; lieShade.height = H2; }
  const sc = lieShade.getContext('2d'); sc.clearRect(0, 0, W2, H2); sc.fillStyle = sh;
  const list = folks.filter(f => f.seat === 'bench').sort((a, b) => (a.x + a.y) - (b.x + b.y)).map(p => {
    const [X, Y] = iso(p.x + .5, p.y + .5);
    return { bx: Math.round(X * S), by: Math.round((Y + 4 + LIE.lift) * S), px: lieSprite(p.f.look, p.f.job) };
  });
  for (const { bx, by, px } of list) for (const [x, y] of px) sc.fillRect(bx + x + S, by + y + 2 * S, 1, 1);
  if (list.length) { ctx.save(); ctx.globalAlpha = LIE.alpha; ctx.filter = `blur(${LIE.blur}px)`; ctx.drawImage(lieShade, 0, 0); ctx.restore(); }
  for (const { bx, by, px } of list) for (const [x, y, v] of px) { ctx.fillStyle = col(v); ctx.fillRect(bx + x, by + y, 1, 1); }
  if (!list.length) return;
  const deep = Math.min(...folks.filter(f => f.seat === 'bench').map(f => f.x + f.y));
  for (const f of folks) {
    if (f.seat === 'bench' || f.seat === 'onsen' || f.x + f.y <= deep) continue;
    const [X, Y] = iso(f.x + .5, f.y + .5);
    drawAvatar((x, y) => ctx.clearRect(x * S, y * S, S, S), f.f.look, f.frame || 'stand', Math.round(X), Math.round(Y) + 4, !!f.flip, f.f.job);
  }
}

export function paintShelter(ctx, phase, wx, { folks = [], pets = [], fx = [], land = '' } = {}) {
  const night = phase !== 'day', tint = sceneTint(phase, wx, true), dim = sceneTint(phase, wx, false), ox = W / 2 - room.O.x, oy = OY - room.O.y;
  const data = new Uint8ClampedArray(background(phase, wx, landOf(land)));
  const extra = [
    ...folks.map(p => ({ x: p.x, y: p.y, draw: c => { const [sx, sy] = c.iso(p.x + .5, p.y + .5, (p.z || 0) * ZU), X = Math.round(sx), Y = Math.round(sy) + 4; if (p.seat === 'onsen') return bathe(c.put, p, X, Y); if (p.seat === 'bench') return; drawAvatar(c.put, p.f.look, p.frame || 'stand', X, Y, !!p.flip, p.f.job); } })),
    ...pets.map((p, i) => { const [x, y] = KIDS[i % KIDS.length]; return { x, y, draw: c => { const [sx, sy] = c.iso(x, y); drawPet(c.put, p.pet, !!p.adult, 'idle', sx, sy + 2, i % 2 === 1, p.skin); } }; })];

  const A = room.render({ paper: 'p', ground: 'g', items: ITEMS, wall: [] }, { pets: extra });
  if (!bare) bare = room.render({ paper: 'p', ground: 'g', items: [], wall: [] }).data;
  const glow = [];
  for (let y = 0; y < room.H; y++) for (let x = 0; x < room.W; x++) {
    const i = (y * room.W + x) * 4; if (A.data[i] === bare[i] && A.data[i + 1] === bare[i + 1] && A.data[i + 2] === bare[i + 2]) continue;
    const X = x + ox, Y = y + oy; if (X < 0 || Y < 0 || X >= W || Y >= H) continue;
    const j = (Y * W + X) * 4, oc = [A.data[i], A.data[i + 1], A.data[i + 2]], p = y * room.W + x, on = !room.folk?.[p] && !!SHELTER[room.itemAt?.(room.ids[p])?.k]?.glow, tc = on ? tint(oc) : dim(oc); if (on && tc === oc) glow.push([X, Y]);
    data[j] = tc[0]; data[j + 1] = tc[1]; data[j + 2] = tc[2]; data[j + 3] = 255;
  }
  for (const [k, x, y] of L) { const l = LIT[k]; if (!l) continue; const gx = x + l[0] / 2, gy = y + l[1] / 2, X = W / 2 + (gx - gy) * 16, Y = OY + (gx + gy) * 8 - l[2]; for (let n = 0; n < 4; n++) glow.push([X, Y]); }
  const EX = [], at = (gx, gy) => [W / 2 + (gx - gy) * 16, OY + (gx + gy) * 8];
  const px = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; const j = (y * W + x) * 4; data[j] = c[0]; data[j + 1] = c[1]; data[j + 2] = c[2]; };
  const LCOL = [[[214, 64, 48], [255, 150, 90]], [[232, 150, 52], [255, 222, 140]], [[204, 82, 120], [255, 176, 196]]];
  const lantern = (x, y, k, big) => { const [b, l] = LCOL[k % 3], on = night ? l : b, w = big ? 3 : 2, h = big ? 5 : 3; for (let yy = 0; yy < h; yy++) for (let xx = -w; xx <= w; xx++) { const e = Math.abs(xx) === w || yy === 0 || yy === h - 1; px(x + xx, y + yy, e ? tint(b) : (night && Math.abs(xx) < w - (big ? 1 : 0) ? [255, 238, 190] : tint(on))); } px(x, y - 1, tint([60, 40, 30])); px(x, y + h, tint([60, 40, 30])); if (night) EX.push([x, y + 2, big ? 46 : 26, big ? .7 : .32]); };
  const string = (a0, a1, n, sag, hgt) => { const [x0, y0] = at(...a0), [x1, y1] = at(...a1), pts = []; for (let i = 0; i <= 200; i++) { const t = i / 200, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t - hgt + Math.sin(Math.PI * t) * sag; px(x, y, tint([70, 50, 40])); pts.push([x, y]); } for (let k = 1; k < n; k++) { const [x, y] = pts[Math.round(k / n * 200)]; lantern(x, y + 1, k, false); } };
  const post = (gx, gy, k) => { const [x, y] = at(gx, gy); for (let v = 0; v < 30; v++) { px(x, y - v, tint([74, 50, 36])); px(x + 1, y - v, tint([104, 74, 52])); } for (let d = -4; d <= 5; d++) px(x + d, y - 30, tint([74, 50, 36])); lantern(x + 4, y - 29, k, true); };
  const low = (gx, gy) => { const [x, y] = at(gx, gy); for (let v = 0; v < 9; v++) { px(x, y - v, tint([88, 84, 80])); px(x + 1, y - v, tint([120, 116, 108])); } for (let d = -3; d <= 4; d++) { px(x + d, y - 9, tint([96, 92, 86])); px(x + d, y - 16, tint([96, 92, 86])); } for (let v = 10; v < 16; v++) for (let d = -2; d <= 3; d++) px(x + d, y - v, d === -2 || d === 3 ? tint([96, 92, 86]) : night ? [255, 226, 160] : tint([200, 170, 120])); if (night) EX.push([x, y - 8, 58, .85]); };
  low(5.7, 15.3); low(10.4, 9.6); low(15.6, 12.4);
  string([0, N], [0, 0], 9, 10, 22); string([0, 0], [N, 0], 9, 10, 22); string([0, N * .55], [N * .55, 0], 7, 14, 30);
  post(N + .4, N * .35, 1); post(N * .35, N + .4, 1); post(N + .4, N + .4, 0); post(N * .7, N + .5, 2); post(N + .5, N * .7, 2);
  sceneLights(data, W, H, glow, phase, wx, EX);
  if (fx.length) {
    const put = (x, y, v) => { if (x < 0 || y < 0 || x >= W || y >= H) return; const j = (y * W + x) * 4; data[j] = v & 255; data[j + 1] = (v >>> 8) & 255; data[j + 2] = (v >>> 16) & 255; data[j + 3] = 255; };
    for (const e of fx) { const [sx, sy] = room.iso(e.x + .5, e.y + .5); drawEffect(put, e.key, Math.round(sx + ox), Math.round(sy + oy) - 34); }
  }
  const img = new ImageData(CROP.w, CROP.h);
  for (let y = 0; y < CROP.h; y++) img.data.set(data.subarray(((y + CROP.y) * W + CROP.x) * 4, ((y + CROP.y) * W + CROP.x + CROP.w) * 4), y * CROP.w * 4);
  ctx.putImageData(img, 0, 0);
}

export const HOT_ITEMS = { feed: ['b_trough'], brush: ['b_brush'], stall: ['b_stall1', 'b_stall2', 'b_stall3', 'b_stall4', 'b_stall5', 'b_stall6'], fire: ['b_fire', 'b_log'], table: ['b_table'], onsen: ['b_onsen'], bench: ['b_pyeong'], kinder: ['b_kinder', 'y_play_tub', 'y_straw_nest', 'y_yak_bed'], rail: ['b_scope'] };
const hotCache = new Map();
function hotMask(key) {
  if (hotCache.has(key)) return hotCache.get(key);
  const keys = HOT_ITEMS[key]; if (!keys) return null;
  if (!bare) bare = room.render({ paper: 'p', ground: 'g', items: [], wall: [] }).data;
  const A = room.render({ paper: 'p', ground: 'g', items: ITEMS.filter(i => keys.includes(i.k)), wall: [] }).data;
  const ox = W / 2 - room.O.x - CROP.x, oy = OY - room.O.y - CROP.y, w = room.W, h = room.H, m = new Uint8Array(CROP.w * CROP.h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const j = (y * w + x) * 4; if (A[j] === bare[j] && A[j + 1] === bare[j + 1] && A[j + 2] === bare[j + 2]) continue; const X = x + ox, Y = y + oy; if (X >= 0 && Y >= 0 && X < CROP.w && Y < CROP.h) m[Y * CROP.w + X] = 1; }
  const edge = [], dist = new Map();
  for (let y = 0; y < CROP.h; y++) for (let x = 0; x < CROP.w; x++) {
    if (!m[y * CROP.w + x]) continue;
    for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++) {
      const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= CROP.w || Y >= CROP.h || m[Y * CROP.w + X]) continue;
      const k = Y * CROP.w + X, d = Math.max(Math.abs(dx), Math.abs(dy)), o = dist.get(k); if (o == null || d < o) dist.set(k, d);
    }
  }
  for (const k of [...dist.keys()].sort((a, b) => a - b)) edge.push(k % CROP.w, Math.floor(k / CROP.w), dist.get(k));
  const r = { m, edge }; hotCache.set(key, r); return r;
}
const HOT_ORDER = Object.keys(HOT_ITEMS).sort((a, b) => Math.max(...ITEMS.filter(i => HOT_ITEMS[b].includes(i.k)).map(i => i.x + i.y + (SHELTER[i.k].W || 1) + (SHELTER[i.k].D || 1))) - Math.max(...ITEMS.filter(i => HOT_ITEMS[a].includes(i.k)).map(i => i.x + i.y + (SHELTER[i.k].W || 1) + (SHELTER[i.k].D || 1))));
export function hotWarm() { for (const k of HOT_ORDER) hotMask(k); }
export function hotTop(key, x) {
  const h = hotMask(key); if (!h) return null; x = Math.round(x);
  for (let y = 0; y < CROP.h; y++) for (let dx = -10; dx <= 10; dx++) { const X = x + dx; if (X >= 0 && X < CROP.w && h.m[y * CROP.w + X]) return [x, y]; }
  let best = null;
  for (let i = 0; i < h.m.length; i++) if (h.m[i]) { const X = i % CROP.w, Y = (i - X) / CROP.w; if (!best || Math.abs(X - x) < Math.abs(best[0] - x)) best = [X, Y]; }
  if (!best) return null;
  for (let y = 0; y < CROP.h; y++) if (h.m[y * CROP.w + best[0]]) return [best[0], y];
  return null;
}
export function hotAt(x, y) {
  x = Math.floor(x); y = Math.floor(y); if (x < 0 || y < 0 || x >= CROP.w || y >= CROP.h) return null;
  for (const k of HOT_ORDER) { const h = hotMask(k); if (h && h.m[y * CROP.w + x]) return k; }
  return null;
}
export function paintHot(ctx, key) {
  ctx.clearRect(0, 0, CROP.w, CROP.h);
  const e = key && hotMask(key)?.edge; if (!e) return;
  for (let i = 0; i < e.length; i += 3) { ctx.fillStyle = e[i + 2] === 1 ? '#ffd76a' : 'rgba(120, 80, 20, .55)'; ctx.fillRect(e[i], e[i + 1], 1, 1); }
}

export function paintSteam(ctx, phase, wx, now) {
  const tint = sceneTint(phase, wx, true), [r, g, b] = tint([238, 244, 248]), it = ITEMS.find(i => i.k === 'b_onsen'), src = SHELTER.b_onsen.steam || [];
  const ox = W / 2 - room.O.x - CROP.x, oy = OY - room.O.y - CROP.y, PER = 3600, RISE = 30;
  ctx.clearRect(0, 0, CROP.w, CROP.h);
  src.forEach((s, i) => {
    const [bx, by] = room.iso(it.x + s.x, it.y + s.y, 10);
    for (let k = 0; k < 3; k++) {
      const t = ((now / PER + i * .27 + k / 3) % 1 + 1) % 1, a = .3 * Math.min(1, t / .12) * (1 - t);
      if (a <= .01) continue;
      const cx = Math.round(bx + ox + Math.sin(t * 5 + i * 2 + k) * 2.5), cy = Math.round(by + oy - t * RISE), rx = s.r * (.55 + .65 * t), ry = rx * .7;
      ctx.fillStyle = `rgba(${r},${g},${b},${a.toFixed(3)})`;
      for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) { const dy = (y + .5 - cy) / ry; if (Math.abs(dy) > 1) continue; const dx = Math.round(rx * Math.sqrt(1 - dy * dy)); ctx.fillRect(cx - dx, y, dx * 2, 1); }
    }
  });
}
