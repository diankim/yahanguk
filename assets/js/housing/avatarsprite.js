import { AV } from './avatar.js';
import { P } from './render.js';
import { GAMEDATA as GD } from '../gamedata.js';

const OUT = '#1a120e';
export const ACC_MOVE = GD.accMove?.move ?? 3;
export const ACCS = ['acc', 'acc2', 'acc3'];
let dustForce = null;
const dustOn = () => { if (dustForce !== null) return dustForce; try { return localStorage.getItem('yh-mess-dust') === '1'; } catch { return false; } };
export const hasPoop = l => ACCS.some(k => l?.[k] === 'hw_poop');
export function withDust(on, fn) { const was = dustForce; dustForce = on; try { return fn(); } finally { dustForce = was; } }
const DUST_ACC = { name: '먼지 뭉치', pal: { b: '#cdcfe6', d: '#a1a5cb', h: '#f0f0fa', k: '#7c80a8' }, part: { x: 8, y: 0, rows: ['............', '....k.k.....', '...kbhbk....', '..kbhhbbk...', '..kbbbbdk...', '...kbddk....', '....kkkkkk..'] } };
export const accOf = k => k === 'hw_poop' && dustOn() ? DUST_ACC : AV.acc[k];
const accPart = (l, k = 'acc') => { const p = accOf(l[k]).part, [dx, dy] = l[k + '_xy'] || [0, 0]; return p && (dx || dy) ? { ...p, x: p.x + dx, y: p.y + dy } : p; };
const SLOTS = [['skin', 'skins'], ['hair', 'hair'], ['hair_color', 'hairColors'], ['eyes', 'eyes'], ['eye_color', 'eyeColors'], ['mouth', 'mouth'], ['top', 'top'], ['bottom', 'bottom']];

export function defaultLook(job) {
  const d = AV.jobDefault[job] || AV.jobDefault.artificer;
  return { skin: 'warm', hair: 'calm', hair_color: 'brown', eyes: 'round', eye_color: 'brown', mouth: 'small', top: d.top, bottom: d.bottom, acc: '' };
}

export const TONE_KEYS = { skin: ['skin_c', 'skins'], hair_color: ['hair_c', 'hairColors'], eye_color: ['eye_c', 'eyeColors'] };

export function fixLook(look, job) {
  const d = defaultLook(job), l = { ...d, ...(look || {}) };
  for (const [k, t] of SLOTS) if (!AV[t][l[k]]) l[k] = d[k];
  for (const k of ACCS) {
    if (l[k] && !AV.acc[l[k]]) l[k] = '';
    const xy = l[k + '_xy'];
    if (!l[k] || !Array.isArray(xy) || xy.length !== 2 || xy.some(v => !Number.isInteger(v) || Math.abs(v) > ACC_MOVE)) delete l[k + '_xy'];
  }
  for (const [c] of Object.values(TONE_KEYS)) if (l[c] != null && !/^[0-9a-f]{6}$/.test(String(l[c]))) delete l[c];
  return l;
}

export function toned(table, hex) {
  const t = AV.tones[table], out = { [t.key]: hex };
  for (const [k, f] of Object.entries(t.f)) out[k] = shade(hex, f);
  return out;
}

function tonePal(l) {
  const pick = (slot, cur) => { const [c, t] = TONE_KEYS[slot]; return l[c] ? toned(t, '#' + l[c]) : AV[t][cur]; };
  return { ...pick('skin', l.skin), ...pick('hair_color', l.hair_color), ...pick('eye_color', l.eye_color) };
}

function put(px, p, pal) {
  if (!p) return;
  p.rows.forEach((r, y) => {
    for (let x = 0; x < r.length; x++) {
      const c = r[x] === '.' ? null : pal[r[x]], tx = p.x + x + 1, ty = p.y + y + 1;
      if (c && tx >= 0 && tx < AW && ty >= 0 && ty < AH) px[ty * AW + tx] = c;
    }
  });
}

export const AW = AV.w + 2, AH = AV.h + 2;
const SIT_CUT = [27, 30];

const pmod = (a, b) => { let r = a % b; if (r !== 0 && (r < 0) !== (b < 0)) r += b; return r; };
function hls(hex) {
  const n = parseInt(hex.slice(1), 16), r = (n >> 16 & 255) / 255, g = (n >> 8 & 255) / 255, b = (n & 255) / 255;
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2;
  if (mn === mx) return [0, l, 0];
  const s = l <= 0.5 ? (mx - mn) / (mx + mn) : (mx - mn) / (2 - mx - mn);
  const rc = (mx - r) / (mx - mn), gc = (mx - g) / (mx - mn), bc = (mx - b) / (mx - mn);
  let h = r === mx ? bc - gc : g === mx ? 2 + rc - bc : 4 + gc - rc;
  h = pmod(h / 6, 1);
  return [h, l, s];
}
function hv(m1, m2, h) {
  h = pmod(h, 1);
  if (h < 1 / 6) return m1 + (m2 - m1) * h * 6;
  if (h < 0.5) return m2;
  if (h < 2 / 3) return m1 + (m2 - m1) * (2 / 3 - h) * 6;
  return m1;
}
export function shade(hex, f) {
  let [h, l, s] = hls(hex);
  l = Math.max(0, Math.min(1, l * f));
  s = Math.min(1, s * (f < 1 ? 1.15 : 0.9));
  let rgb;
  if (s === 0) rgb = [l, l, l];
  else {
    const m2 = l <= 0.5 ? l * (1 + s) : l + s - l * s, m1 = 2 * l - m2;
    rgb = [hv(m1, m2, h + 1 / 3), hv(m1, m2, h), hv(m1, m2, h - 1 / 3)];
  }
  return '#' + rgb.map(v => Math.trunc(v * 255).toString(16).padStart(2, '0')).join('');
}

const designs = new Map();
let designVer = 0;
export function registerDesigns(map) {
  for (const [id, d] of Object.entries(map || {})) if (d && d.px) {
    const k = String(id), o = designs.get(k);
    if (o && (o.px !== d.px || o.pal !== d.pal || (o.deco || '') !== (d.deco || ''))) designVer++;
    designs.set(k, d);
  }
}
export function faceOf(look) {
  const id = look?.face_d, d = id != null && designs.get(String(id));
  const n = AV.face.w * AV.face.h;
  return d && d.slot === 'face' && (d.px?.length === n || d.px?.length === 2 * n) ? d : null;
}
function putFace(px, d, shut = false) {
  const F = AV.face, o = shut && d.px.length === 2 * F.w * F.h ? F.w * F.h : 0;
  for (let j = 0; j < F.h; j++) for (let i = 0; i < F.w; i++) {
    const v = d.px[o + j * F.w + i];
    if (v == null || v === '.') continue;
    const c = d.pal.slice(+v * 6, +v * 6 + 6);
    if (c.length === 6) px[(F.y + j + 1) * AW + F.x + i + 1] = '#' + c;
  }
}
const HB = AV.hairBox;
const HEAD = (() => { const b = AV.body.stand, set = new Set(); b.rows.forEach((r, y) => { for (let x = 0; x < r.length; x++) if (r[x] !== '.' && b.y + y <= 23) set.add((b.y + y) * 100 + b.x + x); }); return set; })();
export function hairOf(look) {
  const id = look?.hair_d, d = id != null && designs.get(String(id));
  return d && d.slot === 'hair' && d.px?.length === HB.w * HB.h ? d : null;
}
function putHair(px, d, layer) {
  for (let j = 0; j < HB.h; j++) for (let i = 0; i < HB.w; i++) {
    const v = d.px[j * HB.w + i];
    if (v == null || v === '.') continue;
    const x = HB.x + i, y = HB.y + j, front = HEAD.has(y * 100 + x);
    if (layer !== 'all' && front !== (layer === 'front')) continue;
    const n = parseInt(v, 32), c = d.pal.slice(n * 6, n * 6 + 6);
    if (c.length === 6) px[(y + 1) * AW + x + 1] = '#' + c;
  }
}
export function hairStart(look) {
  const l = fixLook(look), base = { ...AV.fixed, ...tonePal(l) }, h = AV.hair[l.hair], cell = new Array(HB.w * HB.h).fill(null);
  const lay = (p, back) => p && p.rows.forEach((r, y) => { for (let x = 0; x < r.length; x++) { const c = r[x] === '.' ? null : base[r[x]], i = x + p.x - HB.x, j = y + p.y - HB.y; if (c && i >= 0 && j >= 0 && i < HB.w && j < HB.h && !(back && HEAD.has((p.y + y) * 100 + p.x + x))) cell[j * HB.w + i] = c; } });
  lay(h.back, true); lay(h.front, false);
  const pal = [], rgb = c => [1, 3, 5].map(k => parseInt(c.slice(k, k + 2), 16));
  for (const c of cell) if (c && !pal.includes(c) && pal.length < 16) pal.push(c);
  const near = c => { if (pal.includes(c)) return pal.indexOf(c); const a = rgb(c); let b = 0, bd = 1e9; pal.forEach((p, k) => { const q = rgb(p), dd = Math.abs(q[0] - a[0]) + Math.abs(q[1] - a[1]) + Math.abs(q[2] - a[2]); if (dd < bd) { bd = dd; b = k; } }); return b; };
  return { pal, px: cell.map(c => c ? near(c).toString(32) : '.') };
}
export function faceStart(look) {
  const l = fixLook(look), base = { ...AV.fixed, ...tonePal(l) }, F = AV.face, cell = new Array(F.w * F.h).fill(null);
  const lay = p => p && p.rows.forEach((r, y) => { for (let x = 0; x < r.length; x++) { const c = r[x] === '.' ? null : base[r[x]], i = x + p.x - F.x, j = y + p.y - F.y; if (c && i >= 0 && j >= 0 && i < F.w && j < F.h) cell[j * F.w + i] = c; } });
  lay(AV.eyes[l.eyes].open); lay(AV.mouth[l.mouth].part);
  const pal = [];
  for (const c of cell) if (c && !pal.includes(c) && pal.length < 8) pal.push(c);
  return { pal, px: cell.map(c => c && pal.includes(c) ? String(pal.indexOf(c)) : '.') };
}
export function designOf(look, slot) {
  const id = look?.[slot + '_d'], d = id != null && designs.get(String(id));
  return d && d.slot === slot && d.base === look[slot] && AV[slot][d.base]?.mask ? d : null;
}
function designPal(pal, mask, d) {
  const out = { ...pal };
  (mask.deco || []).forEach((k, j) => {
    const t = (d.deco || '').slice(j * 6, j * 6 + 6);
    if (/^[0-9a-f]{6}$/.test(t)) { out[k] = '#' + t; if (k === 'z') out.u = shade('#' + t, .7); }
  });
  return out;
}
function putDesign(px, p, pal, mask, d, map) {
  let k = 0;
  p.rows.forEach((r, y) => {
    for (let x = 0; x < r.length; x++) {
      const ch = r[x];
      if (ch === '.') continue;
      let c = pal[ch];
      if ('axyb'.includes(ch)) {
        const i = map ? map[k] : k, v = d.px[i];
        k++;
        if (v != null && v !== '.') {
          const base = '#' + d.pal.slice(+v * 6, +v * 6 + 6);
          if (base.length === 7) c = ch === 'a' ? base : shade(base, ch === 'x' ? 1.14 : ch === 'y' ? 0.74 : mask.bf);
        }
      }
      if (c) px[(p.y + y + 1) * AW + p.x + x + 1] = c;
    }
  });
}

export function avatarPixels(look, frame = 'stand', { front } = {}) {
  if (frame === 'sit' || frame === 'sitblink') {
    const a = avatarPixels(look, frame === 'sit' ? 'stand' : 'blink', { front }), out = new Array(AW * AH).fill(null), cut = SIT_CUT[1] - SIT_CUT[0] + 1;
    for (let y = 0; y < AH; y++) { if (y >= SIT_CUT[0] && y <= SIT_CUT[1]) continue; const ny = y < SIT_CUT[0] ? y + cut : y; for (let x = 0; x < AW; x++) out[ny * AW + x] = a[y * AW + x]; }
    return out;
  }
  if (frame === 'walk2') {
    const a = avatarPixels(look, 'stand', { front }), b = avatarPixels(look, 'walk', { front }), out = a.slice();
    for (let y = 0; y < AH; y++) for (let x = 0; x < AW; x++) { const i = y * AW + x; if (a[i] !== b[i]) out[y * AW + (AW - 1 - x)] = b[i]; }
    return out;
  }
  const l = fixLook(look), W = AW, H = AH, px = new Array(W * H).fill(null);
  const off = new Set((Array.isArray(l.off) ? l.off : []).filter(k => k !== front));
  for (const [k, plain] of [['top', 'vest'], ['bottom', 'shorts']]) if (off.has(k) && AV[k][plain]) { l[k] = plain; delete l[k + '_d']; }
  const base = { ...AV.fixed, ...tonePal(l) };
  const step = frame === 'walk' ? 'walk' : 'stand', hair = AV.hair[l.hair], top = AV.top[l.top], bot = AV.bottom[l.bottom];
  const hd = off.has('hair') ? null : hairOf(l);
  if (hd) putHair(px, hd, 'back'); else if (!off.has('hair')) put(px, hair.back, base);
  put(px, AV.body[step], base);
  const bd = designOf(l, 'bottom'), td = designOf(l, 'top'), fd = faceOf(l);
  const wear = {
    hair: () => { const h = hairOf(l); if (h) putHair(px, h, 'all'); else put(px, hair.front, base); },
    face: () => fd && putFace(px, fd, frame === 'blink' || frame === 'sitblink'),
    bottom: () => bd ? putDesign(px, bot[step], designPal({ ...base, ...bot.pal }, bot.mask, bd), bot.mask, bd, step === 'walk' ? bot.mask.walk : null) : put(px, bot[step], { ...base, ...bot.pal }),
    top: () => td ? putDesign(px, top.part, designPal({ ...base, ...top.pal }, top.mask, td), top.mask, td, null) : put(px, top.part, { ...base, ...top.pal }),
  };
  wear.bottom();
  wear.top();
  if (fd) { if (front !== 'face') wear.face(); }
  else { put(px, AV.eyes[l.eyes][frame === 'blink' ? 'closed' : 'open'], base); put(px, AV.mouth[l.mouth].part, base); }
  if (hd) putHair(px, hd, 'front'); else if (!off.has('hair')) put(px, hair.front, base);
  for (const k of ACCS) if (l[k] && !off.has('acc')) put(px, accPart(l, k), { ...base, ...accOf(l[k]).pal });
  for (const k of ACCS) if (front === 'acc' && l[k]) put(px, accPart(l, k), { ...base, ...accOf(l[k]).pal });
  else wear[front]?.();
  for (const [mx, my, mc] of l.marks || []) { const i = my * W + mx; if (px[i] === base.S) px[i] = mc; }
  const out = px.slice();
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (px[y * W + x]) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => { const nx = x + dx, ny = y + dy; return nx >= 0 && ny >= 0 && nx < W && ny < H && px[ny * W + nx]; })) out[y * W + x] = OUT;
  }
  return out;
}

const pxCache = new Map();
export function drawAvatar(putPx, look, frame, x0, y0, flip = false, job) {
  const l = fixLook(look, job), key = JSON.stringify([l, frame, !!designOf(l, 'top'), !!designOf(l, 'bottom'), !!faceOf(l), !!hairOf(l), designVer, dustOn()]);
  if (!pxCache.has(key)) { if (pxCache.size > 64) pxCache.clear(); pxCache.set(key, avatarPixels(l, frame)); }
  const px = pxCache.get(key), W = AW, H = AH, gx = Math.round(x0 - W / 2), gy = Math.round(y0 - H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const c = px[y * W + (flip ? W - 1 - x : x)];
    if (c) putPx(gx + x, gy + y, P(c));
  }
}

const cache = new Map();
export function avatarImage(look, { frame = 'stand', scale = 4, job, crop = null } = {}) {
  const l = fixLook(look, job), key = JSON.stringify([l, frame, scale, crop, !!designOf(l, 'top'), !!designOf(l, 'bottom'), !!faceOf(l), !!hairOf(l), designVer, dustOn()]);
  if (cache.has(key)) return cache.get(key);
  const [cx, cy, cw, ch] = crop || [0, 0, AW, AH];
  const px = avatarPixels(l, frame), c = document.createElement('canvas');
  c.width = cw * scale; c.height = ch * scale;
  const g = c.getContext('2d');
  px.forEach((v, i) => {
    const x = i % AW - cx, y = Math.floor(i / AW) - cy;
    if (v && x >= 0 && y >= 0 && x < cw && y < ch) { g.fillStyle = v; g.fillRect(x * scale, y * scale, scale, scale); }
  });
  const url = c.toDataURL();
  if (cache.size > 400) cache.clear();
  cache.set(key, url);
  return url;
}

export { AV };
