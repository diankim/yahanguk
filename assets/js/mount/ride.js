import { horse2, FRAMES, LIFT } from './horse2.js';
import { mule } from './mule.js';
import { buffalo } from './buffalo.js';
import { yak } from './yak.js';
import { HORSE_KIN, kinFn } from './horsekin.js';
import { MULE_KIN, muleKinFn } from './mulekin.js';
import { OX_KIN, oxKinFn } from './oxkin.js';
import { BEAST_KIN, beastKinFn } from './beastkin.js';
import { BIRD_KIN, birdKinFn } from './birdkin.js';
import { BIG_KIN, bigKinFn } from './bigkin.js';
import { CART_KIN, cartKinFn } from './cartkin.js';
import { BOAT_KIN, boatKinFn } from './boatkin.js';
import { CRAB_KIN, crabKinFn } from './crabkin.js';
import { avatarPixels, fixLook, AW, AH } from '../housing/avatarsprite.js';
import { scrollScene } from './scroll.js';

const KH = 5, KR = 3, TOP = 24, STEP_MS = 140;
const BASE = { pack_mule: mule, night_horse: horse2, hn_reed_buffalo: buffalo, rb_mount_nunmaru: yak };
const KINS = [[HORSE_KIN, kinFn], [MULE_KIN, muleKinFn], [OX_KIN, oxKinFn], [BEAST_KIN, beastKinFn], [BIRD_KIN, birdKinFn], [BIG_KIN, bigKinFn], [CART_KIN, cartKinFn], [BOAT_KIN, boatKinFn], [CRAB_KIN, crabKinFn]];
const TONE = { dawn: [.9, .98, 1.12, 10], day: null, dusk: [1.02, .8, .84, 0], night: [.58, .64, .9, 6] };
const toneCache = new Map();
const tone = (hex, t) => {
  if (!t) return hex;
  const k = hex + t.join();
  let v = toneCache.get(k);
  if (!v) { const n = parseInt(hex.slice(1, 7), 16); v = '#' + [n >> 16, (n >> 8) & 255, n & 255].map((x, i) => Math.min(255, Math.round(x * t[i] + t[3])).toString(16).padStart(2, '0')).join(''); toneCache.set(k, v); }
  return v;
};

const fns = new Map();
function mountFn(id) {
  if (!id) return null;
  if (fns.has(id)) return fns.get(id);
  let fn = BASE[id] || null;
  if (!fn) for (const [T, mk] of KINS) if (T[id]) { fn = mk(id); break; }
  const frames = fn ? Array.from({ length: FRAMES }, (_, f) => fn(f)) : null;
  fns.set(id, frames);
  return frames;
}
const WALK_G = { g: { w: 30, h: 30, oy: 0, c: [], z: [] }, seats: [{ x: 15, y: 29, row: 0, stand: true, k: 4 }] };

function paint(cv, frames, f, looks, toneKey, moving, blink, cssK) {
  const T = TONE[toneKey] || null;
  const R = frames ? frames[f % FRAMES] : WALK_G, { g, seats } = R, bob = moving ? R.bob || 0 : 0;
  const prev = frames && moving ? frames[(f - 1 + FRAMES) % FRAMES].bob || 0 : bob, lag = Math.round((bob - prev) * KH * 0.4);
  const W = g.w, H = g.h + TOP;
  if (cv.width !== W * KH || cv.height !== H * KH) { cv.width = W * KH; cv.height = H * KH; }
  cv.style.width = `${W * KH * cssK}px`;
  const c = cv.getContext('2d'); c.clearRect(0, 0, cv.width, cv.height);
  const Y0 = TOP - bob;
  const layer = (lo, hi) => { for (let i = 0; i < g.c.length; i++) { const col = g.c[i]; if (col && g.z[i] >= lo && g.z[i] < hi) { c.fillStyle = tone(col, T); c.fillRect((i % W) * KH, (Math.floor(i / W) + Y0) * KH, KH, KH); } } };
  const ride = row => seats.forEach((s, j) => {
    if (s.row !== row || !looks[j]) return;
    const a = avatarPixels(looks[j], s.stand && moving ? ['walk', 'stand', 'walk2', 'stand'][Math.floor(f / 2) % 4] : blink === j ? 'blink' : 'stand');
    const K = s.k || KR, ox = s.x * KH - Math.round(AW * K / 2), oy = s.stand ? (s.y + TOP) * KH - AH * K : (s.y + Y0 - LIFT) * KH - 28 * KR - lag;
    for (let i = 0; i < a.length; i++) { const col = a[i]; if (col) { c.fillStyle = tone(col, T); c.fillRect(ox + (i % AW) * K, oy + Math.floor(i / AW) * K, K, K); } }
  });
  layer(-1e10, 5); ride(1); layer(5, 6); ride(0); layer(6, 1e10);
}

export function mountRide(scene, o) {
  const frames = mountFn(o.mount);
  const looks = o.looks.map(x => fixLook(x.look, x.job));
  const cv = document.createElement('canvas');
  cv.className = 'ride-mount';
  cv.setAttribute('aria-hidden', 'true');
  scene.append(cv);
  const phone = matchMedia('(max-width: 640px)');
  const cssK = () => (phone.matches ? 1 : 1.5) / KH;
  let sc = null;
  if (o.moving) {
    const art = scene.querySelector('.scene-fx svg.scene-art');
    if (art) { sc = scrollScene(o.theme || 'wild', o.phase, o.weather, o.territory); art.outerHTML = sc.svg; }
  }
  const draw = (f, blink) => paint(cv, frames, f, looks, o.phase, o.moving, blink, cssK());
  let f = 0, timer = 0, stopped = false;
  const stop = () => { stopped = true; clearInterval(timer); clearTimeout(timer); };
  draw(0, null);
  if (o.moving) {
    timer = setInterval(() => {
      if (!cv.isConnected) { stop(); return; }
      if (document.hidden) return;
      draw(++f, null);
      if (sc) { const fx = scene.querySelector('.scene-fx'); if (fx) sc.move(fx, f * 1.4); }
    }, STEP_MS);
  } else {
    const blinkLoop = () => {
      if (stopped || !cv.isConnected) return;
      timer = setTimeout(() => {
        if (stopped || !cv.isConnected) return;
        if (!document.hidden) { draw(0, Math.floor(Math.random() * looks.length)); setTimeout(() => { if (!stopped && cv.isConnected) draw(0, null); }, 140); }
        blinkLoop();
      }, 2500 + Math.random() * 3500);
    };
    blinkLoop();
  }
  return () => { stop(); cv.remove(); };
}

export function seatsOf(id) { const fr = mountFn(id); return fr ? fr[0].seats.length : 1; }
