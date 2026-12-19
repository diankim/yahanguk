import { drawScene, sceneTint, sceneLights, landOf } from './scenery.js';
import { TW, TH, PAD, WALLH } from './render.js';
import { FUR } from './furniture.js';
import { lightRoom, ROOM_LIGHT } from './roomlight.js';

const PH = { noon: 'day', day: 'day', dawn: 'dawn', dusk: 'dusk', night: 'night' };
const WX = { bloodmist: 'blood', blood: 'blood', clear: 'clear', cloudy: 'cloudy', rain: 'rain', drizzle: 'drizzle', fog: 'fog', snow: 'snow', wind: 'wind' };
export const yardDefs = N => ({ topPad: Math.max(0, 200 - (WALLH + PAD + 4)), padX: Math.max(0, Math.ceil((440 - N * TW - PAD * 2) / 2)) });
export const yardEnv = env => ({ phase: PH[env?.phase] || 'day', wx: WX[env?.weather] || 'clear', land: landOf(env?.land) });
let bgKey = '', bg = null, bareKey = '', bare = null;
export function paintYard(room, renderA, renderBare, { phase, wx, fence, ground, glows = [], ex = 0, land = '', look = '', level = null }) {
  const gain = level == null ? 1 : Math.min(1.6, Math.max(0, level / ROOM_LIGHT.def));
  const W = room.W, H = room.H, Wt = W + ex * 2, key = [W, H, room.N, phase, wx, fence, ground, ex, land].join('|');
  if (key !== bgKey) { bg = drawScene(phase, wx, { w: Wt, h: H, N: room.N, fence, ground, oy: room.O.y, tile: ex > 0, land }).d; bgKey = key; }
  const bk = [W, H, room.N, room.O.x, room.O.y, fence, ground, look].join('|');
  if (bk !== bareKey) { bare = renderBare().data; bareKey = bk; }
  const A = renderA().data, out = new Uint8ClampedArray(bg), tint = sceneTint(phase, wx, true), dim = sceneTint(phase, wx, false), glow = [], lit = new Map();
  const lamp = id => { if (!lit.has(id)) { const g = FUR[room.itemAt?.(id)?.k]?.glow; lit.set(id, !!g); } return lit.get(id); };
  for (let i = 0; i < A.length; i += 4) {
    if (A[i] === bare[i] && A[i + 1] === bare[i + 1] && A[i + 2] === bare[i + 2]) continue;
    const p = i >> 2, px = p % W + ex, py = (p / W) | 0, j = (py * Wt + px) * 4;
    if (room.ids?.[p] === -1 && !room.folk?.[p]) { for (let k = 0; k < 3; k++) out[j + k] = bg[j + k] + A[i + k] - bare[i + k]; continue; }
    const oc = [A[i], A[i + 1], A[i + 2]], on = gain > 0 && !room.folk?.[p] && lamp(room.ids?.[p] ?? -1), tc = on ? tint(oc) : dim(oc);
    if (on && tc === oc) glow.push([px, py]);
    out[j] = tc[0]; out[j + 1] = tc[1]; out[j + 2] = tc[2]; out[j + 3] = 255;
  }
  const gk = room.gk, gc = room.gc;
  if (gk) for (let p = 0; p < gk.length; p++) {
    const k = Math.min(1, gk[p] * gain); if (!k || room.ids[p] !== -1 || room.folk?.[p]) continue;
    const j = (((p / W) | 0) * Wt + p % W + ex) * 4, c = gc[p];
    out[j] = out[j] * (1 - k) + (c & 255) * k; out[j + 1] = out[j + 1] * (1 - k) + (c >> 8 & 255) * k; out[j + 2] = out[j + 2] * (1 - k) + (c >> 16 & 255) * k;
  }
  const nk = phase === 'night' ? 1 : phase === 'dusk' ? .55 : phase === 'dawn' ? .3 : 0, u = level == null ? 0 : (level - ROOM_LIGHT.def) / (level > ROOM_LIGHT.def ? 100 - ROOM_LIGHT.def : ROOM_LIGHT.def), lift = 1 + nk * (u > 0 ? .55 * u : .25 * u);
  if (lift !== 1) for (let p = 0; p < W * H; p++) {
    const x = p % W, y = (p / W) | 0, a = (x + .5 - room.O.x) / (TW / 2), b = (y + .5 - room.O.y) / (TH / 2), gx = (a + b) / 2, gy = (b - a) / 2;
    if (!(room.ids?.[p] >= 0 || (gx >= 0 && gy >= 0 && gx < room.N && gy < room.N))) continue;
    const j = (y * Wt + x + ex) * 4, w = lift > 1 ? lift - 1 : 0; out[j] = Math.min(255, out[j] * (lift + .25 * w) + 14 * w); out[j + 1] = Math.min(255, out[j + 1] * lift + 6 * w); out[j + 2] = Math.min(255, out[j + 2] * (lift - .35 * w));
  }
  if (gain > 0) for (const [x, y] of glows) for (let n = 0; n < 4; n++) glow.push([x + ex, y]);
  sceneLights(out, Wt, H, glow, phase, wx, [], gain);
  return new ImageData(out, Wt, H);
}
let inKey = '', inBg = null;
export function paintIndoor(W, H, N, oy, renderIn, { phase, wx, ex = 0, land = '', light = null }) {
  const Wt = W + ex * 2, key = [W, H, N, oy, phase, wx, ex, land].join('|');
  if (key !== inKey) { inBg = drawScene(phase, wx, { w: Wt, h: H, N, oy, bare: true, tile: ex > 0, land }).d; inKey = key; }
  const A = renderIn().data, out = new Uint8ClampedArray(inBg);
  if (light) { lightRoom(A, out, W, Wt, ex, light.room, { phase, wx, level: light.level, state: light.state }); return new ImageData(out, Wt, H); }
  for (let i = 0; i < A.length; i += 4) {
    if (A[i] === 1 && A[i + 1] === 2 && A[i + 2] === 3) continue;
    const p = i >> 2, j = ((((p / W) | 0) * Wt) + (p % W) + ex) * 4;
    out[j] = A[i]; out[j + 1] = A[i + 1]; out[j + 2] = A[i + 2]; out[j + 3] = 255;
  }
  return new ImageData(out, Wt, H);
}
